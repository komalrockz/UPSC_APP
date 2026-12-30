'use client';

import { useCallback, useEffect, useState } from 'react';
import type { FormEvent } from 'react';
import type { SupabaseClient } from '@supabase/supabase-js';
import { useAdminConfirm } from './admin-dialog';
import { useUnsavedChanges } from './admin-navigation';

type Plan = { id: string; name: string; description: string; duration_days: number; price_paise: number; is_active: boolean; sort_order: number };
type Draft = Omit<Plan, 'id'> & { id: string | null };
type Banner = { title: string; message: string };
type Catalog = { plans: Plan[]; banner: Banner; active_users: number; manual_grants: number };
type Grant = { subscription_id: string; plan_name: string; granted_at: string; expires_at: string | null; revoked_at: string | null; active: boolean | null };
type User = { id: string; email: string | null; active_until: string | null; grants: Grant[] };
type Row = { subscription_id: string; user_id: string; email: string | null; starts_at: string; expires_at: string; active: boolean; plan_name: string | null; manual: boolean; revoked_at: string | null };
const blank = (): Draft => ({ id: null, name: '', description: '', duration_days: 30, price_paise: 0, is_active: false, sort_order: 0 });
const message = (e: unknown) => e && typeof e === 'object' && 'message' in e ? String(e.message) : String(e);
const date = (v: string | null) => v ? new Date(v).toLocaleString() : '—';
const money = (p: number) => new Intl.NumberFormat('en-IN', { style: 'currency', currency: 'INR' }).format(p / 100);

export default function SubscriptionManager({ db }: { db: SupabaseClient }) {
  const confirm = useAdminConfirm();
  const [catalog, setCatalog] = useState<Catalog | null>(null);
  const [draft, setDraft] = useState<Draft | null>(null);
  const [banner, setBanner] = useState<Banner>({ title: '', message: '' });
  const [user, setUser] = useState<User | null>(null), [lookup, setLookup] = useState('');
  const [plan, setPlan] = useState(''), [note, setNote] = useState('');
  const [change, setChange] = useState<{ id: string; action: 'extend' | 'revoke'; days: number; reason: string } | null>(null);
  const [busy, setBusy] = useState(false), [loading, setLoading] = useState(true);
  const [error, setError] = useState(''), [notice, setNotice] = useState('');
  const [rows, setRows] = useState<Row[]>([]), [filter, setFilter] = useState('active'), [page, setPage] = useState(0), [listLoading, setListLoading] = useState(true), [listError, setListError] = useState(''), [revision, setRevision] = useState(0);
  const bannerDirty = !!catalog && (banner.title !== catalog.banner.title || banner.message !== catalog.banner.message);
  useUnsavedChanges(!!draft || bannerDirty || !!change || note.trim() !== '', busy);

  const load = useCallback(async () => {
    setLoading(true); setError('');
    try {
      const r = await db.rpc('subscription_admin_catalog_v43');
      if (r.error) throw r.error;
      const data = r.data as Catalog;
      setCatalog(data); setBanner(data.banner);
    } catch (e) { setCatalog(null); setError(message(e)); }
    finally { setLoading(false); }
  }, [db]);
  useEffect(() => { void load(); }, [load]);

  useEffect(() => {
    let current = true;
    setListLoading(true); setRows([]); setListError('');
    void (async () => {
      try {
        const r = await db.rpc('subscription_admin_list_v43', { p_filter: filter, p_offset: page * 25 });
        if (r.error) throw r.error;
        if (current) setRows(r.data as Row[]);
      } catch (e) { if (current) setListError(message(e)); }
      finally { if (current) setListLoading(false); }
    })();
    return () => { current = false; };
  }, [db, filter, page, revision]);

  async function refreshUser(id: string) {
    const r = await db.rpc('subscription_admin_find_user_v43', { p_lookup: id });
    if (r.error) throw r.error;
    setUser(r.data as User | null);
  }
  async function findUser(event: FormEvent) {
    event.preventDefault();
    if (busy || !lookup.trim()) return;
    setBusy(true); setError(''); setNotice(''); setUser(null); setChange(null); setPlan(''); setNote('');
    try {
      const r = await db.rpc('subscription_admin_find_user_v43', { p_lookup: lookup.trim() });
      if (r.error) throw r.error;
      setUser(r.data as User | null);
      if (!r.data) setNotice('No matching registered account.');
    } catch (e) { setError(message(e)); }
    finally { setBusy(false); }
  }

  async function mutation(rpc: string, params: Record<string, unknown>, success: string, after: () => void, refreshId?: string) {
    if (busy) return;
    setBusy(true); setError(''); setNotice('');
    try {
      const r = await db.rpc(rpc, params);
      if (r.error) throw r.error;
      after(); setNotice(success); setRevision(v => v + 1);
      // Do not report a committed mutation as failed if the follow-up read fails.
      if (refreshId) {
        try { await refreshUser(refreshId); }
        catch { setUser(null); setError('Saved successfully, but account refresh failed. Search again.'); }
      }
      if (rpc !== 'subscription_admin_banner_v43') {
        const next = await db.rpc('subscription_admin_catalog_v43');
        if (!next.error) {
          setCatalog(next.data as Catalog);
        } else setError('Saved successfully, but totals could not refresh.');
      }
    } catch (e) { setError(message(e)); }
    finally { setBusy(false); }
  }

  async function savePlan(event: FormEvent) {
    event.preventDefault(); if (!draft || busy) return;
    await mutation('subscription_admin_save_plan_v43', {
      p_id: draft.id, p_name: draft.name.trim(), p_description: draft.description.trim(),
      p_duration: draft.duration_days, p_price_paise: draft.price_paise, p_active: draft.is_active, p_order: draft.sort_order,
    }, 'Plan saved. No payment has been enabled.', () => setDraft(null));
  }
  async function saveBanner(event: FormEvent) {
    event.preventDefault();
    await mutation('subscription_admin_banner_v43', { p_title: banner.title.trim(), p_message: banner.message.trim() },
      'Banner saved.', () => setCatalog(old => old ? { ...old, banner: { title: banner.title.trim(), message: banner.message.trim() } } : old));
  }
  async function grant(event: FormEvent) {
    event.preventDefault(); if (!user || !plan || !note.trim() || busy) return;
    const selected = catalog?.plans.find(p => p.id === plan && p.is_active);
    if (!selected) return;
    if (!(await confirm({ title: 'Grant complimentary premium?', message: 'Grant ' + selected.duration_days + ' days to ' + (user.email ?? user.id) + '. No payment will be collected.', confirmLabel: 'Grant access' }))) return;
    await mutation('subscription_admin_grant_v43', { p_user: user.id, p_plan: plan, p_note: note },
      'Complimentary access granted. Ask the student to refresh.', () => { setPlan(''); setNote(''); }, user.id);
  }
  async function changeGrant(event: FormEvent) {
    event.preventDefault(); if (!user || !change || busy || !change.reason.trim()) return;
    if (!(await confirm({ title: change.action === 'revoke' ? 'Revoke manual access?' : 'Extend manual access?',
      message: change.action === 'revoke' ? 'This expires only the selected manual entitlement. Other subscriptions are not changed.' : 'Add ' + change.days + ' days to the selected active manual entitlement.',
      confirmLabel: change.action === 'revoke' ? 'Revoke' : 'Extend', danger: change.action === 'revoke' }))) return;
    await mutation('subscription_admin_change_v43', { p_subscription: change.id, p_action: change.action, p_days: change.action === 'extend' ? change.days : null, p_note: change.reason },
      'Access updated. Ask the student to refresh.', () => setChange(null), user.id);
  }

  return <section>
    <div className="panel"><h2>Subscription management</h2><p>Complimentary access for APK testing. Online purchases and automatic billing are disabled. Prices are indicative only; future Play Store prices must be managed in Play Console.</p>
      {error && <p className="error" role="alert">{error}</p>}{notice && <p className="notice" role="status">{notice}</p>}
      {loading ? <p>Loading subscription settings…</p> : !catalog ? <button onClick={() => void load()}>Retry</button> : <div className="stats"><div><strong>{catalog.active_users}</strong><p>Users with active access</p></div><div><strong>{catalog.manual_grants}</strong><p>Complimentary grants issued</p></div></div>}
    </div>
    {catalog && <>
      <div className="panel"><div className="workspace-head"><h2>Plans</h2><button disabled={busy || !!draft} onClick={() => setDraft(blank())}>Create plan</button></div>
        <div className="scroll"><table><thead><tr><th>Plan</th><th>Indicative price</th><th>Validity</th><th>Status</th><th>Action</th></tr></thead><tbody>{catalog.plans.map(p => <tr key={p.id}><td>{p.name}</td><td>{money(p.price_paise)}</td><td>{p.duration_days} days</td><td>{p.is_active ? 'Enabled' : 'Disabled'}</td><td><button className="secondary" disabled={busy || !!draft} onClick={() => setDraft({ ...p })}>Edit</button></td></tr>)}</tbody></table></div>
        {!catalog.plans.length && <p>No plans yet. Create and enable a plan before granting access.</p>}
        {draft && <form onSubmit={savePlan}><fieldset disabled={busy}>
          <h3>{draft.id ? 'Edit plan' : 'New plan'}</h3>
          <label>Name<input required maxLength={100} value={draft.name} onChange={e => setDraft({ ...draft, name: e.target.value })}/></label>
          <label>Benefits / description<textarea maxLength={500} value={draft.description} onChange={e => setDraft({ ...draft, description: e.target.value })}/></label>
          <label>Validity (days)<input required type="number" min={1} max={1095} step={1} value={draft.duration_days} onChange={e => setDraft({ ...draft, duration_days: e.target.valueAsNumber })}/></label>
          <label>Indicative price (₹)<input required type="number" min={0} max={100000} step="0.01" value={Number.isFinite(draft.price_paise) ? draft.price_paise / 100 : ''} onChange={e => setDraft({ ...draft, price_paise: Math.round(e.target.valueAsNumber * 100) })}/></label>
          <label>Display order<input required type="number" min={0} max={10000} step={1} value={draft.sort_order} onChange={e => setDraft({ ...draft, sort_order: e.target.valueAsNumber })}/></label>
          <label className="check"><input type="checkbox" checked={draft.is_active} onChange={e => setDraft({ ...draft, is_active: e.target.checked })}/> Show plan in student app</label>
          <div className="actions"><button type="submit">Save plan</button><button type="button" className="secondary" onClick={() => setDraft(null)}>Cancel</button></div>
        </fieldset></form>}
      </div>
      <div className="panel"><h2>Dashboard subscription banner</h2><form onSubmit={saveBanner}><fieldset disabled={busy}>
        <label>Title<input required maxLength={100} value={banner.title} onChange={e => setBanner({ ...banner, title: e.target.value })}/></label>
        <label>Message<input required maxLength={200} value={banner.message} onChange={e => setBanner({ ...banner, message: e.target.value })}/></label>
        <button type="submit" disabled={!bannerDirty}>Save banner</button>
      </fieldset></form></div>
      <div className="panel"><h2>Find a student</h2><form onSubmit={findUser}><label>Exact email or user ID<input required maxLength={320} value={lookup} disabled={busy} onChange={e => setLookup(e.target.value)}/></label><button disabled={busy}>Find user</button></form>
        {user && <><h3>{user.email ?? user.id}</h3><p>{user.id}</p><p>{user.active_until ? 'Premium until ' + date(user.active_until) : 'No active access'}</p>
          {!user.active_until && <form onSubmit={grant}><fieldset disabled={busy}>
            <label>Plan<select required value={plan} onChange={e => setPlan(e.target.value)}><option value="">Select enabled plan</option>{catalog.plans.filter(p => p.is_active).map(p => <option key={p.id} value={p.id}>{p.name} · {p.duration_days} days</option>)}</select></label>
            <label>Reason for complimentary access<input required maxLength={300} value={note} onChange={e => setNote(e.target.value)}/></label><button type="submit" disabled={!plan || !note.trim()}>Grant access (no payment)</button>
          </fieldset></form>}
          <h3>Manual grant history</h3>{!user.grants.length && <p>No manual grants.</p>}
          {user.grants.map(g => <div className="panel" key={g.subscription_id}><strong>{g.plan_name}</strong><p>{g.revoked_at ? 'Revoked' : g.active ? 'Active' : 'Inactive'} · Until {date(g.expires_at)}</p>{g.active && <div className="actions"><button disabled={busy || !!change} onClick={() => setChange({ id: g.subscription_id, action: 'extend', days: 30, reason: '' })}>Extend</button><button className="secondary" disabled={busy || !!change} onClick={() => setChange({ id: g.subscription_id, action: 'revoke', days: 0, reason: '' })}>Revoke</button></div>}</div>)}
          {change && <form onSubmit={changeGrant}><fieldset disabled={busy}><h3>{change.action === 'extend' ? 'Extend access' : 'Revoke access'}</h3>
            {change.action === 'extend' && <label>Additional days<input type="number" required min={1} max={1095} value={change.days} onChange={e => setChange({ ...change, days: e.target.valueAsNumber })}/></label>}
            <label>Reason<input required maxLength={300} value={change.reason} onChange={e => setChange({ ...change, reason: e.target.value })}/></label><button type="submit">Confirm</button> <button type="button" className="secondary" onClick={() => setChange(null)}>Cancel</button></fieldset></form>}
        </>}
      </div>
      <div className="panel"><h2>Existing subscriptions</h2><div className="filters"><label>Access status<select value={filter} onChange={e => { setFilter(e.target.value); setPage(0); }}><option value="active">Active</option><option value="inactive">Inactive / expired / scheduled</option><option value="all">All</option></select></label><button className="secondary" onClick={() => setRevision(v => v + 1)}>Refresh list</button></div>{listError && <p className="error">{listError}</p>}
        {listLoading ? <p>Loading subscriptions…</p> : <><div className="scroll"><table><thead><tr><th>Account</th><th>Access</th><th>Valid until</th><th>Source</th></tr></thead><tbody>{rows.map(r => <tr key={r.subscription_id}><td>{r.email ?? r.user_id}</td><td>{r.active ? 'Active' : 'Inactive'}</td><td>{date(r.expires_at)}</td><td>{r.manual ? 'Manual · ' + r.plan_name : 'Existing entitlement'}</td></tr>)}</tbody></table></div>{!rows.length && <p>No subscriptions on this page.</p>}<div className="actions"><button disabled={page===0} onClick={() => setPage(v=>v-1)}>Previous</button><span>Page {page+1}</span><button disabled={rows.length<25} onClick={() => setPage(v=>v+1)}>Next</button></div></>}
      </div>
      <div className="panel"><h2>Content access</h2><p>Use the existing Free / Premium field when creating or editing individual questions, daily tests and study PDFs. Existing access rules and question mappings remain unchanged. Whole-section automatic restrictions are not enabled by this update.</p></div>
    </>}
  </section>;
}
