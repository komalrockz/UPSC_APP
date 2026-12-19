'use client';
import {useCallback,useEffect,useState} from 'react';
import type {SupabaseClient} from '@supabase/supabase-js';
import { useAdminConfirm } from './admin-dialog';
import {useUnsavedChanges} from './admin-navigation';
import type {FormEvent} from 'react';
type Category={id:string;name:string;subject_id?:string;is_active:boolean};
type Exam={id:string;name:string;exam_year:number;is_demo:boolean};
const streams=[['prelims','Combined Prelims'],['mains_paper1','Combined Mains Paper 1'],['mains_paper2','Combined Mains Paper 2']];
const routes:Record<string,readonly string[]>={
  polity:[],panchayat:[],economy:[],environment:[],current_affairs:[],marathi:[],english:[],
  history:['india','maharashtra','reformers'],geography:['world','india','maharashtra'],
  science:['biology','chemistry','physics','health','technology'],
  math_reasoning:['math','reasoning'],rti_rts:['rti','rts'],
};
const label=(s:string)=>s.replaceAll('_',' ').replace(/\b\w/g,c=>c.toUpperCase());
const msg=(e:unknown)=>e instanceof Error?e.message:typeof e==='object'&&e!==null&&'message' in e?String(e.message):String(e);
export default function ExamMappings({db,subjects,topics,initialStream}:{db:SupabaseClient;subjects:Category[];topics:Category[];initialStream:string}){
  const confirm=useAdminConfirm();
  const [exams,setExams]=useState<Exam[]>([]),[mappings,setMappings]=useState<Record<string,string>>({}),[topicRoutes,setTopicRoutes]=useState<Record<string,{section_key:string;branch_key:string|null}>>({});
  const [exam,setExam]=useState(''),[stream,setStream]=useState(initialStream),[year,setYear]=useState(''),[examSearch,setExamSearch]=useState('');
  const [subject,setSubject]=useState(''),[topic,setTopic]=useState(''),[section,setSection]=useState(''),[branch,setBranch]=useState('');
  const [error,setError]=useState(''),[notice,setNotice]=useState(''),[busy,setBusy]=useState(false),[loading,setLoading]=useState(false);
  const examDirty=!!exam&&stream!==(mappings[exam]??initialStream);
  const topicDirty=!!topic&&(section!==(topicRoutes[topic]?.section_key??'')||branch!==(topicRoutes[topic]?.branch_key??''));
  useUnsavedChanges(examDirty||topicDirty,busy);
  const load=useCallback(async()=>{
    setLoading(true);setError('');
    try{
      const es:Exam[]=[],ms:Record<string,string>={},rs:Record<string,{section_key:string;branch_key:string|null}>={};
      for(let i=0;;i+=100){
        const r=await db.from('examinations').select('id,name,exam_year,is_demo').order('id').range(i,i+99);
        if(r.error)throw r.error;es.push(...(r.data as Exam[]));if(r.data.length<100)break;
      }
      for(let i=0;;i+=100){
        const r=await db.from('combined_exam_streams').select('examination_id,stream').order('examination_id').range(i,i+99);
        if(r.error)throw r.error;for(const row of r.data)ms[row.examination_id]=row.stream;if(r.data.length<100)break;
      }
      for(let i=0;;i+=100){
        const r=await db.from('combined_topic_routes').select('topic_id,section_key,branch_key').order('topic_id').range(i,i+99);
        if(r.error)throw r.error;for(const row of r.data)rs[row.topic_id]={section_key:row.section_key,branch_key:row.branch_key};if(r.data.length<100)break;
      }
      setExams(es.sort((a,b)=>b.exam_year-a.exam_year||a.name.localeCompare(b.name)));setMappings(ms);setTopicRoutes(rs);
    }catch(e){setError(msg(e));}finally{setLoading(false);}
  },[db]);
  useEffect(()=>{void load();},[load]);
  async function pickExam(id:string){if(examDirty&&id!==exam&&!(await confirm({title:'Discard exam mapping changes?',message:'The selected stream has not been saved.',confirmLabel:'Discard',danger:true})))return false;setExam(id);setStream(mappings[id]??initialStream);return true;}
  async function pickTopic(id:string){if(topicDirty&&id!==topic&&!(await confirm({title:'Discard topic mapping changes?',message:'The selected route has not been saved.',confirmLabel:'Discard',danger:true})))return false;setTopic(id);setSection(topicRoutes[id]?.section_key??'');setBranch(topicRoutes[id]?.branch_key??'');return true;}
  async function action(fn:()=>Promise<void>,success:string){setBusy(true);setError('');setNotice('');try{await fn();setNotice(success);await load();}catch(e){setError(msg(e));}finally{setBusy(false);}}
  async function saveExam(e:FormEvent){e.preventDefault();if(!exam||!stream)return;
    if(mappings[exam]&&mappings[exam]!==stream&&!(await confirm({title:'Change examination mapping?',message:'This will move the examination from its existing Combined stream.',confirmLabel:'Change mapping'})))return;
    await action(async()=>{const r=await db.from('combined_exam_streams').upsert({examination_id:exam,stream},{onConflict:'examination_id'});if(r.error)throw r.error;},'Exam mapping saved.');
  }
  async function removeExam(){if(!exam||!(await confirm({title:'Remove Combined mapping?',message:'Original exam and question links stay unchanged.',confirmLabel:'Remove mapping',danger:true})))return;
    await action(async()=>{const r=await db.from('combined_exam_streams').delete().eq('examination_id',exam);if(r.error)throw r.error;setStream(initialStream);},'Combined mapping removed.');
  }
  async function saveTopic(e:FormEvent){e.preventDefault();if(!topic||!section)return;
    await action(async()=>{const r=await db.from('combined_topic_routes').upsert({topic_id:topic,section_key:section,branch_key:branch||null},{onConflict:'topic_id'});if(r.error)throw r.error;},'Syllabus route saved.');
  }
  async function removeTopic(){if(!topic||!(await confirm({title:'Restore automatic routing?',message:'The topic override will be removed.',confirmLabel:'Restore routing'})))return;
    await action(async()=>{const r=await db.from('combined_topic_routes').delete().eq('topic_id',topic);if(r.error)throw r.error;setSection('');setBranch('');},'Topic override removed.');
  }
  const visible=exams.filter(e=>(!year||String(e.exam_year)===year)&&e.name.toLowerCase().includes(examSearch.toLowerCase()));
  const picker=exam&&!visible.some(e=>e.id===exam)?[...visible,...exams.filter(e=>e.id===exam)]:visible;
  return <section>
    {error&&<p className="error" role="alert">{error}</p>}{notice&&<p className="notice" role="status">{notice}</p>}
    <div className="panel"><h2>Combined examination assignment</h2><p className="muted">Assign an existing examination to a stream. This does not change the paper's question links or original year. Demo examinations remain labelled as demos.</p>
      <form onSubmit={saveExam}><fieldset disabled={busy||loading} className="admin-fields">
        <div className="filters"><label>Filter exam year<select value={year} onChange={async e=>{const value=e.target.value;if(await pickExam(''))setYear(value);}}><option value="">All years</option>{[...new Set(exams.map(e=>e.exam_year))].sort((a,b)=>b-a).map(y=><option key={y}>{y}</option>)}</select></label>
        <label>Search examination<input value={examSearch} onChange={e=>setExamSearch(e.target.value)} placeholder="Exam name"/></label></div>
        <label>Examination<select required value={exam} onChange={e=>pickExam(e.target.value)}><option value="">Select examination</option>{picker.map(e=><option key={e.id} value={e.id}>{e.exam_year} · {e.name}{e.is_demo?' · Demo':''}</option>)}</select></label>
        <label>Stream<select required value={stream} onChange={e=>setStream(e.target.value)}><option value="">Choose stream</option>{streams.map(([id,name])=><option key={id} value={id}>{name}</option>)}</select></label>
        {exam&&<p>Current mapping: {streams.find(s=>s[0]===mappings[exam])?.[1]??'Not assigned'}</p>}
        <button disabled={!exam||!stream}>Save mapping</button> <button type="button" className="danger" disabled={!exam||!mappings[exam]} onClick={()=>void removeExam()}>Remove mapping</button>
      </fieldset></form>
    </div>
    <div className="panel"><h2>Topic route override</h2><p className="muted">Use only for topics that appear in the wrong syllabus subsection. These routes are shared with Rajyaseva where applicable.</p>
      <form onSubmit={saveTopic}><fieldset disabled={busy||loading} className="admin-fields">
        <div className="filters"><label>Subject<select required value={subject} onChange={async e=>{const value=e.target.value;if(await pickTopic(''))setSubject(value);}}><option value="">Select subject</option>{subjects.filter(s=>s.is_active).map(s=><option key={s.id} value={s.id}>{s.name}</option>)}</select></label>
        <label>Topic<select required value={topic} onChange={e=>pickTopic(e.target.value)}><option value="">Select topic</option>{topics.filter(t=>t.subject_id===subject&&t.is_active).map(t=><option key={t.id} value={t.id}>{t.name}</option>)}</select></label></div>
        <div className="filters"><label>Syllabus section<select required value={section} onChange={e=>{setSection(e.target.value);setBranch('');}}><option value="">Select section</option>{Object.keys(routes).map(s=><option key={s} value={s}>{label(s)}</option>)}</select></label>
        {!!routes[section]?.length&&<label>Subsection<select required value={branch} onChange={e=>setBranch(e.target.value)}><option value="">Select subsection</option>{routes[section].map(b=><option key={b} value={b}>{label(b)}</option>)}</select></label>}</div>
        <button disabled={!topic||!section||!!routes[section]?.length&&!branch}>Save route</button> <button type="button" className="danger" disabled={!topic||!topicRoutes[topic]} onClick={()=>void removeTopic()}>Restore automatic routing</button>
      </fieldset></form>
    </div>
    <div className="panel"><h2>Assigned examinations ({Object.keys(mappings).length})</h2><div className="scroll"><table><thead><tr><th>Year</th><th>Exam</th><th>Stream</th></tr></thead><tbody>{exams.filter(e=>mappings[e.id]).map(e=><tr key={e.id}><td>{e.exam_year}</td><td>{e.name}{e.is_demo?' · Demo':''}</td><td>{streams.find(s=>s[0]===mappings[e.id])?.[1]}</td></tr>)}</tbody></table></div></div>
  </section>;
}
