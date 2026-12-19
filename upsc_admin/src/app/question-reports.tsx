'use client';
import {useEffect,useState} from 'react';
import type {SupabaseClient} from '@supabase/supabase-js';
import {useUnsavedChanges} from './admin-navigation';
type Report={id:string;question_id:string;message:string;created_at:string;status:string;question_text:string};
export default function QuestionReports({db}:{db:SupabaseClient}){
 const [rows,setRows]=useState<Report[]>([]),[error,setError]=useState(''),[busy,setBusy]=useState(false),[loading,setLoading]=useState(true),[page,setPage]=useState(0),[revision,setRevision]=useState(0),[status,setStatus]=useState('open');
 useUnsavedChanges(false,busy);
 useEffect(()=>{let live=true;setLoading(true);setError('');setRows([]);
 void (async()=>{try{const r=await db.rpc('admin_question_reports_v42',{p_status:status,p_offset:page*25});if(r.error)throw r.error;if(live)setRows(r.data as Report[]);}catch(e){if(live)setError(e&&typeof e==='object'&&'message' in e?String(e.message):String(e));}finally{if(live)setLoading(false);}})();return()=>{live=false;};},[db,status,page,revision]);
 async function resolve(id:string){setBusy(true);setError('');try{const r=await db.rpc('admin_resolve_question_report_v42',{p_id:id});if(r.error)throw r.error;setRevision(v=>v+1);}catch(e){setError(e&&typeof e==='object'&&'message' in e?String(e.message):String(e));}finally{setBusy(false);}}
 return <section className="panel"><h2>Student question reports</h2><p>Review the question and feedback before marking it resolved. This does not edit the question.</p><div className="actions"><button disabled={busy||loading} onClick={()=>{setStatus('open');setPage(0);}}>Open</button><button disabled={busy||loading} onClick={()=>{setStatus('resolved');setPage(0);}}>Resolved</button><button disabled={busy||loading} onClick={()=>setRevision(v=>v+1)}>Refresh</button></div><p>Showing {status} reports</p>{error&&<p className="error">{error}</p>}{loading?<p>Loading…</p>:rows.length===0?<p>No reports on this page.</p>:rows.map(r=><article className="panel" key={r.id}><strong>{r.question_text}</strong><p>Question ID: {r.question_id}</p><p>{r.message}</p><small>{new Date(r.created_at).toLocaleString()}</small>{r.status==='open'&&<div><button disabled={busy} onClick={()=>void resolve(r.id)}>Mark resolved</button></div>}</article>)}<div className="actions"><button disabled={busy||loading||page===0} onClick={()=>setPage(v=>v-1)}>Previous</button><button disabled={busy||loading||rows.length<25} onClick={()=>setPage(v=>v+1)}>Next</button></div></section>;
}
