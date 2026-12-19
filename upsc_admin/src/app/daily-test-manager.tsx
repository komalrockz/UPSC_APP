'use client';
import { useCallback, useEffect, useState } from 'react';
import type { FormEvent } from 'react';
import type { SupabaseClient } from '@supabase/supabase-js';
import { useAdminConfirm } from './admin-dialog';
import {useUnsavedChanges} from './admin-navigation';

type Subject = {id:string; name:string; is_active:boolean};
type Question = {id:string; question_text:string; status:string; is_premium:boolean};
type Test = {
  id:string; test_date:string; subject_id:string; title:string; duration_minutes:number;
  is_demo:boolean; is_premium:boolean; is_published:boolean; pdf_path:string|null;
};
type ListedTest = Test & {
  subject:string; released:boolean; question_count:number; attempt_count:number;
  student_count:number; average_percent:number|null;
};
type Draft = Omit<Test,'id'|'is_published'|'pdf_path'> & {id:string};
const pageSize=25;
const istDate=()=>{
  const parts=new Intl.DateTimeFormat('en-CA',{
    timeZone:'Asia/Kolkata',year:'numeric',month:'2-digit',day:'2-digit',
  }).formatToParts(new Date());
  const pick=(type:string)=>parts.find(p=>p.type===type)?.value??'';
  return [pick('year'),pick('month'),pick('day')].join('-');
};
const blank=():Draft=>({id:'',test_date:istDate(),subject_id:'',title:'',duration_minutes:25,is_demo:false,is_premium:false});
const msg=(e:unknown)=>e instanceof Error?e.message:typeof e==='object'&&e!==null&&'message' in e?String(e.message):String(e);

export default function DailyTestManager({ db, subjects }: {db:SupabaseClient; subjects:Subject[]}) {
  const confirm=useAdminConfirm();
  const [rows,setRows]=useState<ListedTest[]>([]), [total,setTotal]=useState(0), [page,setPage]=useState(0);
  const [draft,setDraft]=useState<Draft|null>(null), [selected,setSelected]=useState<Question[]>([]);
  const [candidates,setCandidates]=useState<Question[]>([]), [candidateCount,setCandidateCount]=useState(0);
  const [search,setSearch]=useState(''), [questionPage,setQuestionPage]=useState(0);
  const [busy,setBusy]=useState(false), [loading,setLoading]=useState(false), [candidateLoading,setCandidateLoading]=useState(false);
  const [error,setError]=useState(''), [notice,setNotice]=useState('');
  const [pdfTarget,setPdfTarget]=useState<ListedTest|null>(null), [file,setFile]=useState<File|null>(null);
  useUnsavedChanges(!!draft||!!file,busy);
  const load=useCallback(async()=>{
    setLoading(true);
    try {
      const r=await db.rpc('admin_daily_catalog_v38',{p_offset:page*pageSize});
      if(r.error) throw r.error;
      setRows(r.data.tests as ListedTest[]); setTotal(Number(r.data.total));
    } catch(e){setError(msg(e));} finally {setLoading(false);}
  },[db,page]);
  useEffect(()=>{void load();},[load]);
  const subjectId=draft?.subject_id??'', allowPremium=draft?.is_premium??false;
  useEffect(()=>{
    let live=true;
    if(!subjectId){setCandidates([]); setCandidateCount(0); setCandidateLoading(false); return;}
    setCandidateLoading(true);
    setCandidates([]);
    const timer=window.setTimeout(async()=>{
      try{
        let q=db.from('questions').select('id,question_text,status,is_premium,question_options(id)',{count:'exact'})
          .eq('subject_id',subjectId).eq('status','published').order('id')
          .range(questionPage*pageSize,questionPage*pageSize+pageSize-1);
        if(!allowPremium) q=q.eq('is_premium',false);
        if(search.trim()) q=q.ilike('question_text',`%${search.trim()}%`);
        const r=await q;
        if(r.error) throw r.error;
        if(live){setCandidates((r.data??[]).filter(q=>q.question_options.length>=2));setCandidateCount(r.count??0);}
      }catch(e){if(live){setError(msg(e));setCandidates([]);setCandidateCount(0);}}
      finally{if(live)setCandidateLoading(false);}
    },200);
    return()=>{live=false;window.clearTimeout(timer);};
  },[db,subjectId,allowPremium,search,questionPage]);
  function resetPicker(){setSearch('');setQuestionPage(0);setCandidates([]);setCandidateCount(0);}
  async function newTest(){if(file&&!(await confirm({title:'Discard selected PDF?',message:'The selected file has not been uploaded.',confirmLabel:'Discard',danger:true})))return;setError('');setNotice('');setPdfTarget(null);setFile(null);setSelected([]);resetPicker();setDraft(blank());}
  async function closeEditor(){if(!(await confirm({title:'Discard test draft?',message:'Unsaved changes will be lost.',confirmLabel:'Discard',danger:true})))return;setDraft(null);setSelected([]);resetPicker();}
  async function edit(row:ListedTest){
    if(file&&!(await confirm({title:'Discard selected PDF?',message:'The selected file has not been uploaded.',confirmLabel:'Discard',danger:true})))return;
    setBusy(true);setError('');setNotice('');
    try{
      const r=await db.rpc('admin_daily_detail_v31',{p_id:row.id});
      if(r.error)throw r.error;
      const t=r.data.test as Test;
      setPdfTarget(null);setFile(null);resetPicker();
      setDraft({id:t.id,test_date:t.test_date,subject_id:t.subject_id,title:t.title,duration_minutes:t.duration_minutes,is_demo:t.is_demo,is_premium:t.is_premium});
      setSelected(r.data.questions as Question[]);
    }catch(e){setError(msg(e));}finally{setBusy(false);}
  }
  function choose(q:Question){
    setSelected(prev=>prev.some(s=>s.id===q.id)?prev.filter(s=>s.id!==q.id):prev.length<25?[...prev,q]:prev);
  }
  function move(i:number,step:number){setSelected(prev=>{
    const j=i+step;if(j<0||j>=prev.length)return prev;
    const next=[...prev];[next[i],next[j]]=[next[j],next[i]];return next;
  });}
  async function changeSubject(value:string){
    if(selected.length&&!(await confirm({title:'Change subject?',message:'Changing the subject clears selected questions.',confirmLabel:'Change subject'})))return;
    if(draft)setDraft({...draft,subject_id:value});
    setSelected([]);resetPicker();
  }
  async function changeAccess(value:boolean){
    if(!value&&selected.some(q=>q.is_premium)&&!(await confirm({title:'Change to free test?',message:'Premium questions will be removed from the selection.',confirmLabel:'Change access'})))return;
    if(draft)setDraft({...draft,is_premium:value});
    if(!value)setSelected(prev=>prev.filter(q=>!q.is_premium));resetPicker();
  }
  const canPublish=!!draft&&(draft.is_demo?selected.length>0:selected.length===25);
  async function save(e:FormEvent<HTMLFormElement>){
    e.preventDefault();if(!draft||busy)return;
    const publish=(e.nativeEvent as SubmitEvent).submitter?.getAttribute('value')==='publish';
    if(publish&&!canPublish){setError('A real test requires exactly 25 questions. A demo requires 1–25.');return;}
    setBusy(true);setError('');setNotice('');
    try{
      const r=await db.rpc('admin_daily_save_v31',{
        p_id:draft.id||null,p_date:draft.test_date,p_subject:draft.subject_id,p_title:draft.title.trim(),
        p_duration:draft.duration_minutes,p_demo:draft.is_demo,p_premium:draft.is_premium,
        p_questions:selected.map(q=>q.id),p_publish:publish,
      });
      if(r.error)throw r.error;
      setNotice(publish?'Test published. It unlocks on its scheduled date at 10 AM IST.':'Draft saved.');
      setDraft(null);setSelected([]);resetPicker();await load();
    }catch(e){setError(msg(e));}finally{setBusy(false);}
  }
  async function changePublish(row:ListedTest){
    const publish=!row.is_published;
    if(!(await confirm({title:publish?'Publish test?':'Unpublish test?',message:publish?'Students can access it after 10 AM IST on its date.':'It will no longer appear in the student catalogue, and students still taking it may be unable to save their result.',confirmLabel:publish?'Publish':'Unpublish',danger:!publish})))return;
    setBusy(true);setError('');setNotice('');
    try{const r=await db.rpc('admin_daily_publish_v31',{p_id:row.id,p_publish:publish});if(r.error)throw r.error;
      setNotice(publish?'Test published.':'Test unpublished.');await load();
    }catch(e){setError(msg(e));}finally{setBusy(false);}
  }
  async function archive(row:ListedTest){
    if(busy||draft||file||row.is_published)return;
    if(!await confirm({title:'Archive daily test?',message:'The unpublished test is moved to the Recycle Bin. Student results and attached PDFs are preserved.',confirmLabel:'Archive test',danger:true}))return;
    setBusy(true);setError('');setNotice('');
    try{const r=await db.rpc('admin_archive_daily_v38',{p_id:row.id});if(r.error)throw r.error;setPdfTarget(null);setNotice('Test archived. Restore it from Recycle Bin.');if(rows.length===1&&page>0)setPage(page-1);else await load();}
    catch(e){setError(msg(e));}finally{setBusy(false);}
  }
  async function upload(e:FormEvent){
    e.preventDefault();if(!pdfTarget||!file||busy)return;
    setBusy(true);setError('');setNotice('');let path='';
    try{
      if(file.size<5||file.size>20*1024*1024||await file.slice(0,5).text()!=='%PDF-')throw Error('Choose a valid PDF up to 20 MiB.');
      path=`${pdfTarget.id}/${crypto.randomUUID()}.pdf`;
      const u=await db.storage.from('daily-test-pdfs').upload(path,file,{contentType:'application/pdf',upsert:false});
      if(u.error){path='';throw u.error;}
      const r=await db.rpc('admin_daily_attach_pdf_v31',{p_id:pdfTarget.id,p_path:path});
      if(r.error)throw r.error;
      path='';setFile(null);setPdfTarget(null);setNotice('PDF attached.');await load();
    }catch(e){setError(msg(e)+(path?` — uploaded file may need manual cleanup: ${path}`:''));}finally{setBusy(false);}
  }
  async function preview(row:ListedTest){
    if(!row.pdf_path)return;
    setBusy(true);setError('');
    // Open synchronously to avoid popup blockers, then navigate to the signed URL.
    const win=window.open('about:blank','_blank');
    if(!win){setError('Allow popups to preview PDF.');setBusy(false);return;}
    win.opener=null;
    try{const r=await db.storage.from('daily-test-pdfs').createSignedUrl(row.pdf_path,120);if(r.error)throw r.error;win.location.replace(r.data.signedUrl);}
    catch(e){win.close();setError(msg(e));}finally{setBusy(false);}
  }
  return <section className="daily-admin">
    {error&&<p role="alert" className="error">{error}</p>}
    {notice&&<p role="status" className="notice">{notice}</p>}
    <div className="workspace-head"><div><h2>Scheduled tests</h2><p>25 questions per real test · Releases at 10:00 AM IST.</p></div>
      <button disabled={busy||!!draft} onClick={newTest}>+ Create Daily Test</button></div>
    {draft&&<div className="panel"><h2>{draft.id?'Edit draft':'Create Daily Test'}</h2>
      <form onSubmit={save}><fieldset disabled={busy} className="admin-fields">
        <label>Title<input required maxLength={200} value={draft.title} onChange={e=>setDraft({...draft,title:e.target.value})}/></label>
        <div className="filters">
          <label>Release date (IST)<input required type="date" value={draft.test_date} onChange={e=>setDraft({...draft,test_date:e.target.value})}/></label>
          <label>Subject<select required value={draft.subject_id} onChange={e=>changeSubject(e.target.value)}><option value="">Select subject</option>{subjects.filter(s=>s.is_active||s.id===draft.subject_id).map(s=><option key={s.id} value={s.id}>{s.name}</option>)}</select></label>
          <label>Duration (minutes)<input required type="number" min={1} max={180} value={draft.duration_minutes||''} onChange={e=>setDraft({...draft,duration_minutes:Number(e.target.value)})}/></label>
          <label>Access<select value={draft.is_premium?'premium':'free'} onChange={e=>changeAccess(e.target.value==='premium')}><option value="free">Free</option><option value="premium">Premium</option></select></label>
        </div>
        <label className="check"><input type="checkbox" checked={draft.is_demo} onChange={e=>setDraft({...draft,is_demo:e.target.checked})}/>Demo test (not a real test)</label>
        <div className="daily-picker">
          <div className="daily-list"><h3>Find existing questions</h3>
            <input aria-label="Search question text" placeholder="Search published questions" value={search} onChange={e=>{setSearch(e.target.value);setQuestionPage(0);}} disabled={!draft.subject_id}/>
            {!draft.subject_id?<p className="muted">Select a subject first.</p>:candidateLoading?<p>Loading…</p>:!candidates.length?<p>No eligible questions on this page.</p>:null}
            {candidates.map(q=><label className="daily-question" key={q.id}><input type="checkbox" checked={selected.some(s=>s.id===q.id)} disabled={selected.length>=25&&!selected.some(s=>s.id===q.id)} onChange={()=>choose(q)}/><span>{q.question_text}<small>{q.is_premium?'Premium':'Free'}</small></span></label>)}
            <div className="actions"><button type="button" className="secondary" disabled={!questionPage||candidateLoading} onClick={()=>setQuestionPage(p=>p-1)}>Previous</button><button type="button" className="secondary" disabled={candidateLoading||(questionPage+1)*pageSize>=candidateCount} onClick={()=>setQuestionPage(p=>p+1)}>Next</button></div>
          </div>
          <div className="daily-list"><h3>Selected questions ({selected.length}/25)</h3>
            {!selected.length&&<p className="muted">Select questions in the order they should appear in the test.</p>}
            <ol className="daily-selected">{selected.map((q,i)=><li key={q.id}><span>{q.question_text}{q.status!=='published'&&<small>Unavailable: {q.status}</small>}</span><div className="actions"><button type="button" className="secondary" aria-label={`Move question ${i+1} up`} disabled={!i} onClick={()=>move(i,-1)}>↑</button><button type="button" className="secondary" aria-label={`Move question ${i+1} down`} disabled={i===selected.length-1} onClick={()=>move(i,1)}>↓</button><button type="button" className="danger" onClick={()=>setSelected(prev=>prev.filter(s=>s.id!==q.id))}>Remove</button></div></li>)}</ol>
          </div>
        </div>
        <div className="actions"><button type="submit" value="draft">Save draft</button><button type="submit" value="publish" disabled={!canPublish}>Save &amp; publish</button><button type="button" className="secondary" onClick={closeEditor}>Cancel</button></div>
      </fieldset></form></div>}
    {pdfTarget&&<div className="panel"><h2>Attach PDF — {pdfTarget.title}</h2><form onSubmit={upload}><label>PDF (20 MiB maximum)<input required type="file" accept="application/pdf,.pdf" disabled={busy} onChange={e=>setFile(e.target.files?.[0]??null)}/></label><button disabled={!file||busy}>Upload &amp; attach</button> <button type="button" className="secondary" disabled={busy} onClick={async()=>{if(file&&!(await confirm({title:'Discard selected PDF?',message:'The selected file has not been uploaded.',confirmLabel:'Discard',danger:true})))return;setPdfTarget(null);setFile(null);}}>Cancel</button></form></div>}
    <div className="panel"><div className="workspace-head"><h2>Test catalogue &amp; participation</h2><button className="secondary" disabled={loading||busy} onClick={()=>void load()}>Refresh</button></div>
      <p className="muted">Practice scores are student-app snapshots, not certified exam scores. Participation is shown as aggregate counts.</p>
      {loading&&<p>Loading tests…</p>}
      {!loading&&!rows.length&&<p>No tests found. Create a draft to begin.</p>}
      <div className="scroll"><table><thead><tr><th>Date / Test</th><th>Questions / Access</th><th>Status</th><th>Participation</th><th>PDF</th><th>Actions</th></tr></thead><tbody>{rows.map(row=><tr key={row.id}>
        <td><strong>{row.title}</strong><br/>{row.test_date} · {row.subject}<br/>{row.duration_minutes} min{row.is_demo?' · Demo':''}</td>
        <td>{row.question_count} / {row.is_demo?'up to 25':'25'}<br/>{row.is_premium?'Premium':'Free'}</td>
        <td><span className={'status-pill '+(row.is_published?'published':'draft')}>{!row.is_published?'Draft':row.released?'Live':'Scheduled'}</span></td>
        <td>{row.student_count} students<br/>{row.attempt_count} attempts<br/>Avg: {row.average_percent===null?'—':`${row.average_percent}%`}</td>
        <td>{row.pdf_path?'Attached':'Not uploaded'}{row.pdf_path&&<><br/><button className="secondary" disabled={busy} onClick={()=>void preview(row)}>Preview</button></>}</td>
        <td><div className="daily-actions"><button className="secondary" disabled={busy||!!draft||row.is_published||row.attempt_count>0} onClick={()=>void edit(row)}>Edit draft</button><button disabled={busy||!!draft} onClick={()=>void changePublish(row)}>{row.is_published?'Unpublish':'Publish'}</button><button className="danger" disabled={busy||!!draft||!!file||row.is_published} title={row.is_published?'Unpublish before archiving':''} onClick={()=>void archive(row)}>Archive</button><button className="secondary" disabled={busy||!!draft} onClick={async()=>{if(file&&!(await confirm({title:'Discard selected PDF?',message:'The selected file has not been uploaded.',confirmLabel:'Discard',danger:true})))return;setPdfTarget(row);setFile(null);}}>{row.pdf_path?'Replace PDF':'Attach PDF'}</button></div></td>
      </tr>)}</tbody></table></div>
      <p>{total} tests · Page {page+1}</p><button className="secondary" disabled={!page||loading||busy} onClick={()=>setPage(p=>p-1)}>Previous</button> <button className="secondary" disabled={(page+1)*pageSize>=total||loading||busy} onClick={()=>setPage(p=>p+1)}>Next</button>
    </div>
  </section>;
}
