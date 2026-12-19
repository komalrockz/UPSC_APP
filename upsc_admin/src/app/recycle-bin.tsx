'use client';

import { useCallback, useEffect, useState } from 'react';
import type { SupabaseClient } from '@supabase/supabase-js';
import { RotateCcw, Trash2 } from 'lucide-react';
import { useAdminConfirm } from './admin-dialog';
import { useUnsavedChanges } from './admin-navigation';

type Kind='question'|'pdf'|'daily'|'subject'|'topic';
type Row={kind:Kind;id:string;title:string;context:string;state:string};
const labels:Record<Kind,string>={question:'Question',pdf:'Study PDF',daily:'Daily test',subject:'Subject',topic:'Topic'};
const size=25;
const errorText=(e:unknown)=>e instanceof Error?e.message:typeof e==='object'&&e!==null&&'message' in e?String(e.message):String(e);

export default function RecycleBin({db,role,onChanged}:{db:SupabaseClient;role:string;onChanged:()=>Promise<void>}){
  const confirm=useAdminConfirm();
  const [kind,setKind]=useState<Kind|'all'>('all'),[query,setQuery]=useState(''),[page,setPage]=useState(0);
  const [rows,setRows]=useState<Row[]>([]),[total,setTotal]=useState(0),[loading,setLoading]=useState(true),[busy,setBusy]=useState(false);
  const [error,setError]=useState(''),[notice,setNotice]=useState(''),[revision,setRevision]=useState(0);
  useUnsavedChanges(false,busy);
  const reload=useCallback(()=>setRevision(v=>v+1),[]);
  useEffect(()=>{
    let live=true;
    setLoading(true);setRows([]);setError('');
    const timer=window.setTimeout(async()=>{
      try{
        const r=await db.rpc('admin_recycle_bin_v38',{p_kind:kind,p_query:query.trim(),p_offset:page*size});
        if(r.error)throw r.error;
        if(!live)return;
        const data=r.data as {rows:Row[];total:number};
        if(!data.rows.length&&page>0){setPage(Math.max(0,Math.ceil(data.total/size)-1));return;}
        setRows(data.rows);setTotal(data.total);
      }catch(e){if(live){setError(errorText(e));setTotal(0);}}
      finally{if(live)setLoading(false);}
    },180);
    return()=>{live=false;window.clearTimeout(timer);};
  },[db,kind,query,page,revision]);
  async function restore(row:Row,publish=false){
    if(busy||loading)return;
    const category=row.kind==='subject'||row.kind==='topic';
    const action=category?'Reactivate':publish?'Restore and publish':row.kind==='daily'?'Restore unpublished':'Restore as draft';
    if(!await confirm({title:action+'?',message:category?'This reactivates the category. Child items keep their existing statuses.':publish?'This makes the original content available again, subject to its access settings.':'The content returns to its management section without publishing it to students.',confirmLabel:action}))return;
    await mutate('admin_restore_content_v38',{p_kind:row.kind,p_id:row.id,p_publish:publish},action+' completed.');
  }
  async function remove(row:Row){
    if(busy||loading||role!=='super_admin'||!['question','pdf','daily'].includes(row.kind))return;
    if(!await confirm({title:'Permanently delete '+labels[row.kind].toLowerCase()+'?',message:'This cannot be undone. The server will block deletion if linked questions, bookmarks, attempts or other dependent records are detected. Uploaded storage files are retained.',confirmLabel:'Delete permanently',danger:true}))return;
    await mutate('admin_delete_unused_content_v38',{p_kind:row.kind,p_id:row.id},'Unused content permanently deleted.');
  }
  async function mutate(rpc:string,params:Record<string,unknown>,success:string){
    setBusy(true);setError('');setNotice('');
    try{const r=await db.rpc(rpc,params);if(r.error)throw r.error;setNotice(success);reload();try{await onChanged();}catch{setNotice(success+' Refresh the admin dashboard if counts are stale.');}}
    catch(e){setError(errorText(e));}finally{setBusy(false);}
  }
  return <section>
    <div className="workspace-head"><div><h1>Recycle Bin</h1><p>Restore archived content and inactive categories without recreating them.</p></div><button className="secondary" disabled={busy||loading} onClick={reload}>Refresh</button></div>
    <div className="panel recycle-panel">
      <div className="list-toolbar"><input aria-label="Search archived content" placeholder="Search archived content…" maxLength={200} value={query} disabled={busy} onChange={e=>{setQuery(e.target.value);setPage(0);}}/><select aria-label="Content type" value={kind} disabled={busy} onChange={e=>{setKind(e.target.value as Kind|'all');setPage(0);}}><option value="all">All content types</option>{Object.entries(labels).map(([k,v])=><option key={k} value={k}>{v}</option>)}</select></div>
      {error&&<p className="error" role="alert">{error}</p>}
      {notice&&<p className="notice" role="status">{notice}</p>}
      <p className="muted">{loading?'Loading…':total+' matching items · Page '+(page+1)}</p>
      {!loading&&!error&&!rows.length&&<p>No archived or inactive content found.</p>}
      {rows.map(row=><article key={row.kind+':'+row.id} className="recycle-row">
        <div className="recycle-title"><small>{labels[row.kind]} · {row.state}{row.context?' · '+row.context:''}</small><strong>{row.title}</strong></div>
        <div className="actions">
          <button className="secondary" disabled={busy||loading} onClick={()=>void restore(row)}><RotateCcw size={15}/>{row.kind==='subject'||row.kind==='topic'?'Reactivate':row.kind==='daily'?'Restore unpublished':'Restore as draft'}</button>
          {(row.kind==='question'||row.kind==='pdf')&&<button disabled={busy||loading} onClick={()=>void restore(row,true)}>Restore &amp; publish</button>}
          {role==='super_admin'&&['question','pdf','daily'].includes(row.kind)&&<button className="danger" disabled={busy||loading} onClick={()=>void remove(row)}><Trash2 size={15}/> Delete permanently</button>}
        </div>
      </article>)}
      <div className="actions"><button className="secondary" disabled={busy||loading||!page} onClick={()=>setPage(p=>p-1)}>Previous</button><button className="secondary" disabled={busy||loading||(page+1)*size>=total} onClick={()=>setPage(p=>p+1)}>Next</button></div>
      <p className="muted">Inactive categories can be reactivated here. Empty category deletion remains in the category editor. Permanent content deletion is restricted to Super Admins.</p>
    </div>
  </section>;
}
