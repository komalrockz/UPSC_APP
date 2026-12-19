'use client';
import { useState } from 'react';
import type { FormEvent } from 'react';
import { AdminModal } from './admin-dialog';
import type { SupabaseClient } from '@supabase/supabase-js';

export type QuestionExam = { id:string; name:string; exam_year:number; is_demo:boolean };
export function examLabel(exam:QuestionExam) { return `${exam.exam_year} · ${exam.name}${exam.is_demo?' · Demo (not PYQ)':''}`; }

export default function QuestionExamPicker({db,exams,selected,original,requiredId,subjectId,disabled,loading,onChange,onCreated,onRemoveOriginal,removeOriginalDisabled}:{
  db:SupabaseClient; exams:QuestionExam[]; selected:string[]; original:string[]; requiredId:string; subjectId:string;
  disabled:boolean; loading:boolean; onChange:(ids:string[])=>void; onCreated:(exam:QuestionExam)=>void; onRemoveOriginal?:(id:string)=>void; removeOriginalDisabled?:boolean;
}) {
  const [year,setYear]=useState(''), [search,setSearch]=useState(''), [pick,setPick]=useState('');
  const [creating,setCreating]=useState(false), [name,setName]=useState(''), [newYear,setNewYear]=useState(String(new Date().getFullYear())), [demo,setDemo]=useState(false);
  const [busy,setBusy]=useState(false), [error,setError]=useState('');
  const unavailable=disabled||loading||busy||!subjectId;
  const filtered=exams.filter(e=>!selected.includes(e.id)&&(!year||String(e.exam_year)===year)&&e.name.toLowerCase().includes(search.trim().toLowerCase()));
  const years=[...new Set(exams.map(e=>e.exam_year))].sort((a,b)=>b-a);
  async function create(event:FormEvent<HTMLFormElement>) {
    event.preventDefault();
    const y=Number(newYear);
    if(!subjectId||!name.trim()||!Number.isInteger(y)||y<1950||y>2100){setError('Select a subject and enter a valid examination name and year.');return;}
    setBusy(true);setError('');
    try {
      const r=await db.rpc('admin_create_test',{p_name:name.trim(),p_year:y,p_demo:demo,p_subject_id:subjectId});
      if(r.error)throw r.error;
      if(typeof r.data!=='string')throw Error('Examination created but no ID returned. Reload the catalogue.');
      onCreated({id:r.data,name:name.trim(),exam_year:y,is_demo:demo});
      onChange([...new Set([...selected,r.data])]);
      setCreating(false);setPick('');
    } catch(e) {setError(e instanceof Error?e.message:typeof e==='object'&&e!==null&&'message' in e?String(e.message):String(e));}
    finally{setBusy(false);}
  }
  return <section className="question-exam-picker">
    <h3>Examination and year</h3>
    <p className="muted">Link the actual papers in which this question appeared. Leave empty for general practice. Combined and Rajyaseva use their existing exam classifications.</p>
    {!subjectId&&<p className="muted">Choose a subject before assigning an examination.</p>}
    {loading&&<p role="status">Loading examination catalogue…</p>}
    <div className="question-exam-filters">
      <label>Year<select disabled={unavailable} value={year} onChange={e=>{setYear(e.target.value);setPick('');}}><option value="">All years</option>{years.map(y=><option key={y} value={y}>{y}</option>)}</select></label>
      <label>Search examination<input disabled={unavailable} value={search} placeholder="Search paper name" onChange={e=>{setSearch(e.target.value);setPick('');}}/></label>
    </div>
    <div className="question-exam-add">
      <label>Examination / paper<select disabled={unavailable} value={pick} onChange={e=>setPick(e.target.value)}><option value="">Choose examination</option>{filtered.map(e=><option key={e.id} value={e.id}>{examLabel(e)}</option>)}</select></label>
      <button type="button" disabled={unavailable||!pick} onClick={()=>{onChange([...new Set([...selected,pick])]);setPick('');}}>Add paper</button>
      <button type="button" className="secondary" disabled={unavailable} onClick={()=>{setName('');setNewYear(year||String(new Date().getFullYear()));setDemo(false);setError('');setCreating(true);}}>Create paper</button>
    </div>
    {selected.length>0?<ul className="question-exam-links">{selected.map(id=>{
      const exam=exams.find(e=>e.id===id);
      return <li key={id}><span>{exam?examLabel(exam):`Linked examination (${id})`}</span>{original.includes(id)||id===requiredId?<><small>{original.includes(id)?'Already linked':'Current paper'}</small>{original.includes(id)&&onRemoveOriginal&&<button type="button" className="danger" disabled={unavailable||removeOriginalDisabled} onClick={()=>onRemoveOriginal(id)}>Remove link</button>}</>:<button type="button" className="secondary" disabled={disabled||busy} onClick={()=>onChange(selected.filter(x=>x!==id))}>Remove</button>}</li>;
    })}</ul>:<p className="muted">No papers selected — subject/topic practice only.</p>}
    {onRemoveOriginal&&removeOriginalDisabled&&<p className="muted">Save or discard edits before removing an existing paper link.</p>}
    {creating&&<AdminModal title="Create examination paper" busy={busy} onCancel={()=>setCreating(false)}>
      <form onSubmit={create}>
        {error&&<p className="error" role="alert">{error}</p>}
        <fieldset className="admin-fields" disabled={busy}>
          <label>Paper name<input autoFocus required value={name} onChange={e=>setName(e.target.value)}/></label>
          <label>Year<input type="number" required min="1950" max="2100" step="1" value={newYear} onChange={e=>setNewYear(e.target.value)}/></label>
          <label className="check"><input type="checkbox" checked={demo} onChange={e=>setDemo(e.target.checked)}/>Demo (not a real PYQ)</label>
          <p className="muted">Creates a catalogue paper now. Its question assignment is saved when you save the question.</p>
          <div className="admin-dialog-actions"><button type="button" className="secondary" onClick={()=>setCreating(false)}>Cancel</button><button type="submit">{busy?'Creating…':'Create and select'}</button></div>
        </fieldset>
      </form>
    </AdminModal>}
  </section>;
}
