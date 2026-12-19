'use client';
import {useEffect,useState} from 'react';
import type {SupabaseClient} from '@supabase/supabase-js';
import {Pencil,Search} from 'lucide-react';
import {examLabel} from './question-exam-picker';
import type {QuestionExam} from './question-exam-picker';
type Category={id:string;name:string;subject_id?:string};
type SearchRow={id:string;question_text:string;subject_id:string;topic_id:string|null;status:string;is_premium:boolean;exam_ids:string[]};
const blank={query:'',subject:'',topic:'',year:'',exam:'',status:'',access:''};
const msg=(e:unknown)=>e instanceof Error?e.message:typeof e==='object'&&e!==null&&'message' in e?String(e.message):String(e);
export default function GlobalQuestionSearch({db,subjects,topics,exams,onOpen,revision,busy}:{db:SupabaseClient;subjects:Category[];topics:Category[];exams:QuestionExam[];onOpen:(id:string)=>void;revision:number;busy:boolean}){
  const [filters,setFilters]=useState(blank),[page,setPage]=useState(0);
  const [rows,setRows]=useState<SearchRow[]>([]),[total,setTotal]=useState(0),[loading,setLoading]=useState(true),[error,setError]=useState(''),[retry,setRetry]=useState(0);
  const years=[...new Set(exams.map(e=>e.exam_year))].sort((a,b)=>b-a);
  useEffect(()=>{
    let live=true;setLoading(true);setError('');
    const timer=window.setTimeout(async()=>{
      try{
        const r=await db.rpc('admin_search_questions_v37',{
          p_query:filters.query,p_subject:filters.subject||null,p_topic:filters.topic||null,
          p_year:filters.year?Number(filters.year):null,p_exam:filters.exam||null,
          p_status:filters.status||null,p_premium:filters.access?filters.access==='premium':null,p_offset:page*25,
        });
        if(r.error)throw r.error;
        if(live){
          setRows((r.data?.rows??[]) as SearchRow[]);setTotal(Number(r.data?.total??0));
          const last=Math.max(0,Math.ceil(Number(r.data?.total??0)/25)-1);
          if(page>last)setPage(last);
        }
      }catch(e){if(live){setError(msg(e));setRows([]);setTotal(0);}}
      finally{if(live)setLoading(false);}
    },250);
    return()=>{live=false;window.clearTimeout(timer);};
  },[db,filters,page,revision,retry]);
  function field<K extends keyof typeof blank>(key:K,value:string){setFilters(prev=>({...prev,[key]:value,...(key==='subject'?{topic:''}:{}),...(key==='year'?{exam:''}:{})}));setPage(0);}
  return <section className="global-question-search panel">
    <h2>Search all questions</h2><p className="muted">Find questions anywhere in the bank, including drafts and archived records. Year and paper filters use real examination links.</p>
    <label>Question text<div className="global-search-input"><Search size={19}/><input maxLength={200} value={filters.query} placeholder="Search in English or Marathi" onChange={e=>field('query',e.target.value)}/></div></label>
    <div className="global-search-filters">
      <label>Subject<select value={filters.subject} onChange={e=>field('subject',e.target.value)}><option value="">All subjects</option>{subjects.map(s=><option key={s.id} value={s.id}>{s.name}</option>)}</select></label>
      <label>Topic<select disabled={!filters.subject} value={filters.topic} onChange={e=>field('topic',e.target.value)}><option value="">All topics</option>{topics.filter(t=>t.subject_id===filters.subject).map(t=><option key={t.id} value={t.id}>{t.name}</option>)}</select></label>
      <label>Exam year<select value={filters.year} onChange={e=>field('year',e.target.value)}><option value="">All years</option>{years.map(y=><option key={y} value={y}>{y}</option>)}</select></label>
      <label>Examination<select value={filters.exam} onChange={e=>field('exam',e.target.value)}><option value="">All papers</option>{exams.filter(e=>!filters.year||String(e.exam_year)===filters.year).map(e=><option key={e.id} value={e.id}>{examLabel(e)}</option>)}</select></label>
      <label>Status<select value={filters.status} onChange={e=>field('status',e.target.value)}><option value="">All statuses</option><option value="published">Published</option><option value="draft">Draft</option><option value="archived">Archived</option></select></label>
      <label>Access<select value={filters.access} onChange={e=>field('access',e.target.value)}><option value="">All access</option><option value="free">Free</option><option value="premium">Premium</option></select></label>
    </div>
    <button type="button" className="secondary" onClick={()=>{setFilters({...blank});setPage(0);}}>Clear filters</button>
    {error?<><p className="error" role="alert">{error}</p><button className="secondary" onClick={()=>setRetry(v=>v+1)}>Retry search</button></>:loading?<p role="status" className="muted">Searching…</p>:<>
      <p role="status" className="muted">{total} matching questions · Page {page+1}</p>
      {!rows.length&&<p>No matching questions. Try a different search or clear filters.</p>}
      {rows.map(q=><article className="global-search-result" key={q.id}><div className="question-meta"><span>{subjects.find(s=>s.id===q.subject_id)?.name??'Subject'} / {topics.find(t=>t.id===q.topic_id)?.name??'Uncategorized'}</span><span><span className={'status-pill '+q.status}>{q.status}</span> · {q.is_premium?'Premium':'Free'}</span></div><strong>{q.question_text}</strong><p className="muted">{q.exam_ids.length?q.exam_ids.map(id=>{const e=exams.find(x=>x.id===id);return e?examLabel(e):'Linked paper';}).join(' · '):'General practice — no papers linked'}</p><button type="button" className="secondary" disabled={busy} onClick={()=>onOpen(q.id)}><Pencil size={15}/> Open question</button></article>)}
      <div className="actions"><button className="secondary" disabled={page===0} onClick={()=>setPage(p=>p-1)}>Previous</button><button className="secondary" disabled={(page+1)*25>=total} onClick={()=>setPage(p=>p+1)}>Next</button></div>
    </>}
  </section>;
}
