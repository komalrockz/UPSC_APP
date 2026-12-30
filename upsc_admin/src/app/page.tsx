'use client';
import { createClient } from '@supabase/supabase-js';
import { useEffect, useState, useCallback } from 'react';
import type { FormEvent } from 'react';
import RecycleBin from './recycle-bin';
import QuestionReports from './question-reports';
import SubscriptionManager from './subscription-manager';
import PdfLibrary from './pdf-library';
import { LayoutDashboard, Library, CalendarDays, ClipboardList, BookOpen, Files, GraduationCap, CalendarCheck, BookMarked, Newspaper, History, LogOut, Settings, Trash2 } from 'lucide-react';
import ContentManager from './content-manager';
import DailyTestManager from './daily-test-manager';
import ExamMappings from './exam-mappings';
import AppTitleManager from './app-title-manager';
import DashboardLayoutManager from './dashboard-layout-manager';
import { AdminDialogProvider } from './admin-dialog';
import { AdminNavigationProvider,useAdminNavigation } from './admin-navigation';
const db = createClient(process.env.NEXT_PUBLIC_SUPABASE_URL!, process.env.NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY!);
type Category = { id: string; name: string; slug: string; sort_order: number; is_active: boolean; subject_id?: string };
type Audit = { id: string; action: string; entity_type: string; entity_id: string; created_at: string; admin_id: string };
export default function Page() {
  return <AdminDialogProvider><AdminNavigationProvider><AdminPage /></AdminNavigationProvider></AdminDialogProvider>;
}
function AdminPage() {
  const [mappingStream, setMappingStream] = useState('prelims'); const [contentMode, setContentMode] = useState<'all' | 'year'>('all'); const [role, setRole] = useState(''); const [ready, setReady] = useState(false); const [email, setEmail] = useState(''); const [password, setPassword] = useState(''); const [error, setError] = useState(''); const [busy, setBusy] = useState(false); const [tab, setTab] = useState('Dashboard'); const [subjects, setSubjects] = useState<Category[]>([]); const [topics, setTopics] = useState<Category[]>([]); const [published, setPublished] = useState(0); const [audit, setAudit] = useState<Audit[]>([]);
  const [configView,setConfigView]=useState<'layout'|'titles'>('layout');
  const {allow}=useAdminNavigation();
  async function go(next:string,mode:'all'|'year'='all',stream='prelims',view:'layout'|'titles'='layout'){
    if(tab===next&&(next!=='Content Manager'||contentMode===mode)&&(next!=='Exam Mappings'||mappingStream===stream)&&(next!=='App Configuration'||configView===view))return;
    if(!(await allow()))return;
    setContentMode(mode);setMappingStream(stream);setConfigView(view);setTab(next);
  }
  async function signOut(){if(await allow())await db.auth.signOut();}
  const verify = useCallback(async () => { const { data: { user } } = await db.auth.getUser(); if (!user) { setRole(''); setReady(true); return; } const { data, error } = await db.from('admin_users').select('role,is_active').eq('user_id', user.id).maybeSingle(); if (error || !data?.is_active) { setRole(''); setError(error?.message || 'Administrator access required'); await db.auth.signOut(); } else setRole(data.role); setReady(true); }, []);
  useEffect(() => { void verify(); const { data: { subscription } } = db.auth.onAuthStateChange((event) => { if (event === 'SIGNED_OUT') { setRole(''); setAudit([]); setSubjects([]); setTopics([]); } }); return () => subscription.unsubscribe(); }, [verify]);
  const load = useCallback(async () => {
    if(!role)return;setError('');
    async function catalogue(table:'subjects'|'topics'){
      const rows:Category[]=[];
      for(let offset=0;;offset+=100){
        const r=await db.from(table).select('*').order('sort_order').order('id').range(offset,offset+99);
        if(r.error)throw r.error;rows.push(...(r.data as Category[]));if(r.data.length<100)return rows;
      }
    }
    try{
      const [ss,ts,q]=await Promise.all([catalogue('subjects'),catalogue('topics'),db.from('questions').select('id',{count:'exact',head:true}).eq('status','published')]);
      if(q.error)throw q.error;setSubjects(ss);setTopics(ts);setPublished(q.count??0);
      if(role==='super_admin'&&tab==='Audit logs'){
        const r=await db.from('admin_audit_logs').select('id,action,entity_type,entity_id,created_at,admin_id').order('created_at',{ascending:false}).limit(100);
        if(r.error)throw r.error;setAudit(r.data as Audit[]);
      }
    }catch(e){setError(e instanceof Error?e.message:typeof e==='object'&&e!==null&&'message' in e?String(e.message):String(e));}
  },[role,tab]);
  useEffect(() => { void load(); }, [load]);
  async function login(e: FormEvent) { e.preventDefault(); setBusy(true); setError(''); try { const r = await db.auth.signInWithPassword({ email, password }); if (r.error) throw r.error; setPassword(''); await verify(); } catch (e) { setError(e instanceof Error ? e.message : String(e)); } finally { setBusy(false); } }
  if (!ready) return <main>Loading session…</main>;
  if (!role) return <div className="login"><form className="panel" onSubmit={login}><h1>MPSC PYQ Mantra</h1><p>Administrator sign in</p>{error && <p className="error">{error}</p>}<label>Email<input type="email" required value={email} onChange={e => setEmail(e.target.value)} /></label><label>Password<input type="password" required value={password} onChange={e => setPassword(e.target.value)} /></label><button disabled={busy}>Sign in</button></form></div>;
  return <div className="shell"><aside className="admin-sidebar"><div className="brand"><GraduationCap size={30} /><div><strong>MPSC PYQ Mantra</strong><small>Admin Studio</small></div></div><p className="nav-label">WORKSPACE</p>{[{ t: 'Dashboard', n: 'Overview', I: LayoutDashboard }, { t: 'Content Manager', n: 'Question Bank', I: Library }, { t: 'Daily Test', n: 'Daily Test', I: CalendarCheck }, { t: 'PDF Library', n: 'Study Material', I: BookOpen }, { t: 'Recycle Bin', n: 'Recycle Bin', I: Trash2 }, { t: 'Question Reports', n: 'Question Reports', I: ClipboardList }].map(({ t, n, I }) => <button className={tab === t && (t !== 'Content Manager' || contentMode === 'all') ? 'active' : ''} key={t} onClick={() => void go(t)}><I size={19} /><span>{n}</span></button>)}<button className={tab === 'Content Manager' && contentMode === 'year' ? 'active' : ''} onClick={() => void go('Content Manager','year')}><CalendarDays size={19}/><span>Tests &amp; Exams</span></button><button className={tab === 'Exam Mappings' ? 'active' : ''} onClick={() => void go('Exam Mappings')}><ClipboardList size={19}/><span>Exam Mappings</span></button><p className="nav-label">ADMINISTRATION</p><button className={tab === 'App Configuration' ? 'active' : ''} onClick={() => void go('App Configuration')}><Settings size={19}/><span>App Configuration</span></button>{role === 'super_admin' && <button className={tab === 'Subscriptions' ? 'active' : ''} onClick={() => void go('Subscriptions')}><Settings size={19}/><span>Subscriptions</span></button>}{role === 'super_admin' && <button className={tab === 'Audit logs' ? 'active' : ''} onClick={() => void go('Audit logs')}><History size={19}/><span>Activity Log</span></button>}<button onClick={() => void signOut()}><LogOut size={19}/><span>Sign out</span></button></aside><main>{tab !== 'Content Manager' && <header><div><h1>{tab === 'Dashboard' ? 'Content overview' : tab}</h1><p className="muted">{tab === 'Dashboard' ? 'Manage your learning application' : ''}</p></div><span className="role-label">{role}</span></header>}{error && <p className="error">{error}</p>}
    {tab === 'Dashboard' && <><div className="stats">{[['Published', published], ['Subjects', subjects.length], ['Topics', topics.length]].map(([k, v]) => <div className="panel" key={k}><p>{k}</p><h1>{v}</h1></div>)}</div><div className="workspace-head app-title-overview"><h2>Application content</h2><div className="actions"><button className="secondary" onClick={()=>void go('App Configuration','all','prelims','layout')}><Settings size={18}/> Dashboard Layout</button><button className="secondary" onClick={()=>void go('App Configuration','all','prelims','titles')}><Settings size={18}/> Edit App Titles</button></div></div><div className="dashboard-grid">{['All Questions', 'Year & Subject Wise', 'Combined Prelims', 'Combined Mains', 'All Question Papers', 'Rajyaseva', 'Daily Test', 'Study Material', 'Current Affairs'].map((t, i) => <button className="content-tile" key={t} disabled={i === 8} onClick={() => { if(i===2||i===3)void go('Exam Mappings','all',i===2?'prelims':'mains_paper1');else if(i===6)void go('Daily Test');else if(i===7)void go('PDF Library');else void go('Content Manager',i===0?'all':'year'); }}><span className="icon-tile">{(() => { const I = [Library, CalendarDays, ClipboardList, BookOpen, Files, GraduationCap, CalendarCheck, BookMarked, Newspaper][i]; return <I size={25} /> })()}</span><strong>{t}</strong><small>{i === 8 ? 'Coming later' : 'Manage content'}</small></button>)}</div></>}
    {tab === 'Content Manager' && <ContentManager key={contentMode} db={db} initialMode={contentMode} onModeChange={mode=>void go('Content Manager',mode)} subjects={subjects} topics={topics} onChanged={load} role={role} />}
    {tab === 'Subscriptions' && role === 'super_admin' && <SubscriptionManager db={db}/> }
    {tab === 'Question Reports' && <QuestionReports db={db} />}
    {tab === 'Recycle Bin' && <RecycleBin db={db} role={role} onChanged={load} />}
    {tab === 'PDF Library' && <PdfLibrary db={db} subjects={subjects} topics={topics} />}
    {tab === 'Daily Test' && <DailyTestManager db={db} subjects={subjects} />}
    {tab === 'Exam Mappings' && <ExamMappings key={mappingStream} db={db} subjects={subjects} topics={topics} initialStream={mappingStream} />}
    {tab === 'App Configuration' && <><div className="studio-tabs"><button className={configView==='layout'?'chosen':''} onClick={()=>void go('App Configuration','all','prelims','layout')}>Dashboard Layout</button><button className={configView==='titles'?'chosen':''} onClick={()=>void go('App Configuration','all','prelims','titles')}>Editable Titles</button></div>{configView==='layout'?<DashboardLayoutManager db={db}/>:<AppTitleManager db={db} subjects={subjects} topics={topics}/>}</>}
    {tab === 'Audit logs' && role === 'super_admin' && <div className="panel scroll"><p>Latest 100 changes</p><table><thead><tr><th>Date</th><th>Action</th><th>Entity</th><th>Admin ID</th></tr></thead><tbody>{audit.map(a => <tr key={a.id}><td>{new Date(a.created_at).toLocaleString()}</td><td>{a.action}</td><td>{a.entity_type}<br />{a.entity_id}</td><td>{a.admin_id}</td></tr>)}</tbody></table></div>}
  </main></div>;
}
