'use client';
import { useCallback,useEffect,useState } from 'react';
import type { FormEvent } from 'react';
import type { SupabaseClient } from '@supabase/supabase-js';
import { Pencil } from 'lucide-react';
import { AdminModal,useAdminConfirm } from './admin-dialog';
import {useUnsavedChanges} from './admin-navigation';

type Kind='section'|'subject'|'topic'|'exam';
type Category={id:string;name:string;subject_id?:string};
type Exam={id:string;name:string;exam_year:number;is_demo:boolean};
type Item={kind:Kind;key:string;name:string;context?:string};
type Row={kind:Kind;item_key:string;title:string};
const sections:Item[]=[
  {kind:'section',key:'all_questions',name:'All Questions'},
  {kind:'section',key:'year_subject',name:'Year & Subject Wise'},
  {kind:'section',key:'combined_prelims',name:'Combined Prelims'},
  {kind:'section',key:'combined_mains',name:'Combined Mains'},
  {kind:'section',key:'question_papers',name:'All Question Papers'},
  {kind:'section',key:'rajyaseva',name:'Rajyaseva'},
  {kind:'section',key:'daily_test',name:'Daily Test'},
  {kind:'section',key:'study_material',name:'Study Material'},
  {kind:'section',key:'current_affairs',name:'Current Affairs'},
];
const key=(kind:Kind,id:string)=>kind+':'+id;
const message=(e:unknown)=>e instanceof Error?e.message:typeof e==='object'&&e!==null&&'message' in e?String(e.message):String(e);

export default function AppTitleManager({db,subjects,topics}:{db:SupabaseClient;subjects:Category[];topics:Category[]}){
  const confirm=useAdminConfirm();
  const [titles,setTitles]=useState<Record<string,string>>({}),[exams,setExams]=useState<Exam[]>([]);
  const [kind,setKind]=useState<Kind>('section'),[search,setSearch]=useState(''),[page,setPage]=useState(0);
  const [loading,setLoading]=useState(true),[loadFailed,setLoadFailed]=useState(false),[busy,setBusy]=useState(false),[error,setError]=useState(''),[notice,setNotice]=useState('');
  const [edit,setEdit]=useState<Item|null>(null),[value,setValue]=useState(''),[dialogError,setDialogError]=useState('');
  const dirty=!!edit&&value!==(titles[key(edit.kind,edit.key)]??edit.name);
  useUnsavedChanges(dirty,busy);
  const load=useCallback(async()=>{
    setLoading(true);setLoadFailed(false);setError('');
    try{
      const rows:Record<string,string>={},papers:Exam[]=[];
      for(let offset=0;;offset+=100){
        const r=await db.from('app_display_titles').select('kind,item_key,title').order('kind').order('item_key').range(offset,offset+99);
        if(r.error)throw r.error;
        for(const row of r.data as Row[])rows[key(row.kind,row.item_key)]=row.title;
        if(r.data.length<100)break;
      }
      for(let offset=0;;offset+=100){
        const r=await db.from('examinations').select('id,name,exam_year,is_demo').order('id').range(offset,offset+99);
        if(r.error)throw r.error;papers.push(...(r.data as Exam[]));if(r.data.length<100)break;
      }
      setTitles(rows);setExams(papers.sort((a,b)=>b.exam_year-a.exam_year||a.name.localeCompare(b.name)));
    }catch(e){setError(message(e));setLoadFailed(true);}finally{setLoading(false);}
  },[db]);
  useEffect(()=>{void load();},[load]);
  const items:Item[]=kind==='section'?sections:kind==='subject'?subjects.map(s=>({kind:'subject',key:s.id,name:s.name})):kind==='topic'?topics.map(t=>({kind:'topic',key:t.id,name:t.name,context:subjects.find(s=>s.id===t.subject_id)?.name})):exams.map(e=>({kind:'exam',key:e.id,name:e.name,context:String(e.exam_year)+(e.is_demo?' · Demo':'')}));
  const shown=items.filter(item=>[item.name,item.context??'',titles[key(item.kind,item.key)]??''].join(' ').toLowerCase().includes(search.trim().toLowerCase()));
  const maxPage=Math.max(0,Math.ceil(shown.length/25)-1),currentPage=Math.min(page,maxPage);
  function open(item:Item){setEdit(item);setValue(titles[key(item.kind,item.key)]??item.name);setDialogError('');setNotice('');}
  async function save(event:FormEvent<HTMLFormElement>){
    event.preventDefault();if(!edit||busy)return;
    const title=value.trim();
    if(!title||[...title].length>100){setDialogError('Enter a title of 1–100 characters.');return;}
    setBusy(true);setDialogError('');
    try{
      const r=await db.from('app_display_titles').upsert({kind:edit.kind,item_key:edit.key,title},{onConflict:'kind,item_key'}).select('title').single();
      if(r.error)throw r.error;setTitles(prev=>({...prev,[key(edit.kind,edit.key)]:r.data.title}));setEdit(null);setNotice('Title saved. Students see it after refreshing the app.');
    }catch(e){setDialogError(message(e));}finally{setBusy(false);}
  }
  async function reset(item:Item){
    if(!(await confirm({title:'Restore original title?',message:'Only the custom display label will be removed. The underlying subject, paper or section is unchanged.',confirmLabel:'Restore title'})))return;
    setBusy(true);setError('');setNotice('');
    try{const r=await db.from('app_display_titles').delete().eq('kind',item.kind).eq('item_key',item.key).select('item_key').single();if(r.error)throw r.error;setTitles(prev=>{const next={...prev};delete next[key(item.kind,item.key)];return next;});setNotice('Original title restored.');}catch(e){setError(message(e));}finally{setBusy(false);}
  }
  return <section className="panel app-title-manager">
    <h2>Student app titles</h2>
    <p className="muted">Enter English, Marathi, or both together. Only the student-facing label changes; navigation and examination classification keep their original identifiers.</p>
    {error&&<p className="error" role="alert">{error}</p>}{notice&&<p className="notice" role="status">{notice}</p>}
    <div className="filters"><label>Title category<select value={kind} onChange={e=>{setKind(e.target.value as Kind);setPage(0);setSearch('');}}><option value="section">Dashboard sections</option><option value="subject">Subjects</option><option value="topic">Topics</option><option value="exam">Examination papers</option></select></label><label>Search titles<input value={search} onChange={e=>{setSearch(e.target.value);setPage(0);}}/></label></div>
    {loading?<p role="status">Loading titles…</p>:loadFailed?<button className="secondary" onClick={()=>void load()}>Retry loading titles</button>:<><div className="scroll"><table><thead><tr><th>Original title</th><th>Student display title</th><th>Actions</th></tr></thead><tbody>{shown.slice(currentPage*25,currentPage*25+25).map(item=>{
      const override=titles[key(item.kind,item.key)];
      return <tr key={item.key}><td>{item.name}{item.context&&<small className="muted app-title-context">{item.context}</small>}</td><td>{override??item.name}</td><td><div className="app-title-actions"><button className="secondary" disabled={busy} onClick={()=>open(item)}><Pencil size={15}/> Edit title</button>{override!==undefined&&<button className="secondary" disabled={busy} onClick={()=>void reset(item)}>Restore</button>}</div></td></tr>;
    })}</tbody></table></div>{!shown.length&&<p>No matching titles.</p>}<p>{shown.length} titles · Page {currentPage+1} of {maxPage+1}</p><button className="secondary" disabled={currentPage===0} onClick={()=>setPage(currentPage-1)}>Previous</button> <button className="secondary" disabled={currentPage>=maxPage} onClick={()=>setPage(currentPage+1)}>Next</button></>}
    {edit&&<AdminModal title="Edit display title" busy={busy} onCancel={async()=>{if(!dirty||await confirm({title:'Discard title edit?',message:'The new title has not been saved.',confirmLabel:'Discard',danger:true}))setEdit(null);}}><form onSubmit={save}>{dialogError&&<p className="error" role="alert">{dialogError}</p>}<p className="muted">Original: {edit.name}</p><label>Title shown in app<input autoFocus required value={value} maxLength={100} disabled={busy} onChange={e=>setValue(e.target.value)} placeholder="History / इतिहास"/></label><small className="muted">Example: History / इतिहास. No automatic translation.</small><div className="app-title-preview"><small className="muted">Student app preview</small><strong>{value.trim()||edit.name}</strong></div><div className="admin-dialog-actions"><button type="button" className="secondary" disabled={busy} onClick={async()=>{if(!dirty||await confirm({title:'Discard title edit?',message:'The new title has not been saved.',confirmLabel:'Discard',danger:true}))setEdit(null);}}>Cancel</button><button type="submit" disabled={busy}>{busy?'Saving…':'Save title'}</button></div></form></AdminModal>}
  </section>;
}
