'use client';
import { useEffect, useState } from 'react';
import { BookOpen, CalendarDays, Folder, ClipboardList, Plus, Pencil, Search, ArrowLeft, Landmark } from 'lucide-react';
import type { SupabaseClient } from '@supabase/supabase-js';
import type { FormEvent } from 'react';
import { AdminModal, useAdminConfirm } from './admin-dialog';
import QuestionExamPicker, { examLabel } from './question-exam-picker';
import GlobalQuestionSearch from './global-question-search';
import {useUnsavedChanges} from './admin-navigation';
import {questionChecks} from './question-quality';
import QuestionMobilePreview from './question-mobile-preview';
import type {PreviewQuestion} from './question-mobile-preview';
type Cat = { id: string; name: string; slug: string; sort_order: number; is_active: boolean; subject_id?: string };
type Exam = { id: string; name: string; exam_year: number; is_demo: boolean };
type Q = { exam_links: {examination_id:string}[]; id: string; subject_id: string; topic_id: string | null; question_text: string; exam_type: string; exam_year: number | null; difficulty: string; source: string | null; language: string; is_premium: boolean; status: string; question_options: { id: string; option_text: string; option_order: number }[]; question_solutions: { correct_option_id: string; explanation: string; reference_url: string | null; image_paths: string[] } | null };
type Duplicate={question_id:string;question_text:string;subject_id:string;topic_id:string|null;status:string};
type Review={matches:Duplicate[];save:{status:string;next:boolean}|null};
const empty = () => ({ id: '', subject_id: '', topic_id: '', question_text: '', exam_type: 'prelims', exam_year: '', difficulty: 'medium', source: '', language: 'en', is_premium: false, status: 'draft', options: ['', '', '', ''], correct_order: 0, explanation: '', reference_url: '', image_paths: [] as string[] });
type Draft=ReturnType<typeof empty>;
function fromQuestion(q:Q):Draft{return {
  id:q.id,subject_id:q.subject_id,topic_id:q.topic_id??'',question_text:q.question_text,exam_type:q.exam_type,
  exam_year:q.exam_year?.toString()??'',difficulty:q.difficulty,source:q.source??'',language:q.language,
  is_premium:q.is_premium,status:q.status,options:[1,2,3,4].map(i=>q.question_options.find(o=>o.option_order===i)?.option_text??''),
  correct_order:q.question_options.find(o=>o.id===q.question_solutions?.correct_option_id)?.option_order??0,
  explanation:q.question_solutions?.explanation??'',reference_url:q.question_solutions?.reference_url??'',image_paths:q.question_solutions?.image_paths??[]
};}
const fingerprint=(draft:Draft,ids:string[])=>JSON.stringify([draft,ids]);
export default function ContentManager({ db, initialMode, onModeChange, subjects, topics, onChanged, role }: { db: SupabaseClient; initialMode: 'all' | 'year'; onModeChange: (mode: 'all' | 'year') => void; subjects: Cat[]; topics: Cat[]; onChanged: () => Promise<void>; role:string }) {
  const mode = initialMode;
  const [sid, S] = useState(''), [tid, T] = useState(''), [year, Y] = useState(0), [eid, E] = useState(''), [exams, X] = useState<Exam[]>([]), [qs, Qset] = useState<Q[]>([]), [search, F] = useState(''), [page, P] = useState(0), [total, N] = useState(0), [error, Err] = useState(''), [notice, Msg] = useState(''), [busy, B] = useState(false), [revision, R] = useState(0), [editing, Ed] = useState(false), [draft, D] = useState(empty), [name, Name] = useState(''), [adding, A] = useState(false), [existing, Existing] = useState(false), [demo, Demo] = useState(false), [preview, Preview] = useState(false);
  const [status, Status] = useState(''), [catalogSearch, CatalogSearch] = useState(''), [counts, Counts] = useState([0, 0, 0]);
  const [selectedExams,setSelectedExams]=useState<string[]>([]), [originalExams,setOriginalExams]=useState<string[]>([]), [catalogLoading,setCatalogLoading]=useState(true);
  const [globalSearch,setGlobalSearch]=useState(false);
  const leaf = !!sid && (mode === 'all' ? !!tid : !!eid); const subject = subjects.find(s => s.id === sid); const exam = exams.find(e => e.id === eid); const topic = topics.find(t => t.id === tid);
  useEffect(() => { let live=true; setCatalogLoading(true);
    const run=async()=>{try{const rows:Exam[]=[];for(let offset=0;;offset+=100){const r=await db.from('examinations').select('id,name,exam_year,is_demo').order('id').range(offset,offset+99);if(r.error)throw r.error;rows.push(...(r.data as Exam[]));if(r.data.length<100)break;}if(live)X(rows.sort((a,b)=>b.exam_year-a.exam_year||a.name.localeCompare(b.name)));}catch(e){if(live)Err(e instanceof Error?e.message:typeof e==='object'&&e!==null&&'message' in e?String(e.message):String(e));}finally{if(live)setCatalogLoading(false);}};void run();return()=>{live=false;};
  },[db,revision]);
  useEffect(() => { let live = true; if (!leaf) return; const run = async () => { let q = db.from('questions').select('*,question_options(id,option_text,option_order),question_solutions(correct_option_id,explanation,reference_url,image_paths),exam_links:question_exam_links(examination_id)' + (mode === 'year' && !existing ? ',question_exam_links!inner(examination_id)' : ''), { count: 'exact' }).eq('subject_id', sid).order('created_at', { ascending: false }).range(page * 25, page * 25 + 24); if (mode === 'all') q = tid === 'none' ? q.is('topic_id', null) : q.eq('topic_id', tid); else if (!existing) q = q.eq('question_exam_links.examination_id', eid); if (status) q = q.eq('status', status); if (search.trim()) q = q.ilike('question_text', `%${search.trim()}%`); const r = await q; if (live) { if (r.error) Err(r.error.message); else { Qset(r.data as unknown as Q[]); N(r.count ?? 0) } } }; void run(); return () => { live = false } }, [db, leaf, mode, sid, tid, eid, existing, search, page, revision, status]);
  useEffect(() => { if (!leaf) return; let live = true; const run = async () => { const results = await Promise.all(['', 'published', 'draft'].map(st => { let q = db.from('questions').select(mode === 'year' ? 'id,question_exam_links!inner(examination_id)' : 'id', { count: 'exact', head: true }).eq('subject_id', sid); if (mode === 'year') q = q.eq('question_exam_links.examination_id', eid); else q = tid === 'none' ? q.is('topic_id', null) : q.eq('topic_id', tid); if (st) q = q.eq('status', st); return q })); if (live && !results.some(r => r.error)) Counts(results.map(r => r.count ?? 0)) }; void run(); return () => { live = false } }, [db, leaf, mode, sid, tid, eid, revision]);
  const confirm = useAdminConfirm();
  const [categoryDraft, setCategoryDraft] = useState<{original:Cat;name:string;order:string;active:boolean}|null>(null);
  const [dialogError, setDialogError] = useState('');
  const [yearDialog, setYearDialog] = useState(false);
  const [yearInput, setYearInput] = useState('2026');
  const [baseline,setBaseline]=useState(''),[review,setReview]=useState<Review|null>(null),[duplicateMessage,setDuplicateMessage]=useState('');
  const [previewData,setPreviewData]=useState<{data:PreviewQuestion;title:string}|null>(null);
  const questionDirty=editing&&fingerprint(draft,selectedExams)!==baseline;
  const categoryDirty=!!categoryDraft&&(categoryDraft.name!==categoryDraft.original.name||categoryDraft.order!==String(categoryDraft.original.sort_order)||categoryDraft.active!==categoryDraft.original.is_active);
  const dirty=questionDirty||categoryDirty||(adding&&(!!name.trim()||demo));
  useUnsavedChanges(dirty,busy);


  function editCategory(c: Cat) {
    if (busy) return;
    setDialogError('');
    setCategoryDraft({ original:c, name:c.name, order:String(c.sort_order), active:c.is_active });
  }

  async function saveCategory(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    if (!categoryDraft || busy) return;
    const order = Number(categoryDraft.order);
    if (!categoryDraft.name.trim() || !categoryDraft.order.trim() || !Number.isInteger(order) || order < -2147483648 || order > 2147483647) {
      setDialogError('Enter a name and a valid whole display order.');
      return;
    }
    B(true); setDialogError(''); Err(''); Msg('');
    try {
      const c = categoryDraft.original;
      const r = await db.from(c.subject_id ? 'topics' : 'subjects')
        .update({ name:categoryDraft.name.trim(), sort_order:order, is_active:categoryDraft.active })
        .eq('id',c.id).select('id').single();
      if (r.error) throw r.error;
      R(v=>v+1);
      setCategoryDraft(null);
      Msg('Category updated');
      try { await onChanged(); } catch { Err('Category saved, but the list could not refresh. Reload the page.'); }
    } catch(e) {
      setDialogError(e instanceof Error ? e.message : typeof e === 'object' && e && 'message' in e ? String(e.message) : String(e));
    } finally { B(false); }
  }

  async function deleteCategory() {
    if(!categoryDraft||busy)return;
    const original=categoryDraft.original;
    const kind=original.subject_id?'topic':'subject';
    const label=kind==='topic'?'Topic':'Subject';
    const params={p_kind:kind,p_id:original.id};
    B(true);setDialogError('');
    try{
      const dependencies=await db.rpc('admin_category_dependencies_v36',params);
      if(dependencies.error)throw dependencies.error;
      const blockers=dependencies.data as string[];
      if(!Array.isArray(blockers))throw Error('Unable to verify category dependencies. Please retry.');
      if(blockers.length){
        const readable=blockers.map(t=>t.replace(/^public\./,'').replaceAll('_',' ')).join(', ');
        setDialogError(`Cannot delete this ${kind}: linked records exist in ${readable}. Deactivate it or remove its dependencies first.`);
        return;
      }
      if(!(await confirm({title:`Delete ${kind} permanently?`,message:`“${original.name}” has no detected linked content. This action permanently removes the ${kind}; it cannot be undone. Unsaved changes in this popup will be discarded.`,confirmLabel:`Delete ${kind}`,danger:true})))return;
      const r=await db.rpc('admin_delete_empty_category_v36',params);
      if(r.error)throw r.error;
      if(r.data!==original.id)throw Error('Deletion could not be verified. Refresh the catalogue before retrying.');
      setCategoryDraft(null);R(v=>v+1);Msg(`${label} deleted.`);
      try{await onChanged();}catch{Err(`${label} deleted, but the catalogue could not refresh. Reload the page.`);}
    }catch(e){setDialogError(e instanceof Error?e.message:typeof e==='object'&&e!==null&&'message' in e?String(e.message):String(e));}
    finally{B(false);}
  }

  function openYearDialog() {
    setYearInput(String(new Date().getFullYear())); setDialogError(''); setYearDialog(true);
  }
  function addYear(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    const y = Number(yearInput);
    if (!Number.isInteger(y) || y < 1950 || y > 2100) { setDialogError('Enter a year from 1950 to 2100.'); return; }
    setYearDialog(false); Y(y); A(true); Name('');
  }

  async function back() {
    if (busy) return;
    if (dirty && !(await confirm({title:'Discard unsaved changes?',message:'Your changes will be lost.',confirmLabel:'Discard changes',danger:true}))) return;
    Ed(false); A(false); Existing(false); F(''); P(0);
    if (editing) return;
    if(globalSearch){setGlobalSearch(false);return;}
    if (eid) E(''); else if (tid) T(''); else if (year) Y(0); else S('');
  }
  async function removeExistingLink(id:string){
    if(busy||questionDirty||!draft.id||!originalExams.includes(id))return;
    if(!await confirm({title:'Remove paper link?',message:'Only this paper occurrence will be removed. The question remains in the Question Bank, other papers and student history.',confirmLabel:'Remove link',danger:true}))return;
    await action(async()=>{const r=await db.rpc('admin_unlink_question_exam_v38',{p_question:draft.id,p_exam:id});if(r.error)throw r.error;Ed(false);Preview(false);Msg('Paper link removed. Question retained.');});
  }
  async function deleteExam(e:Exam){
    if(busy||role!=='super_admin')return;
    if(!await confirm({title:'Delete empty examination?',message:'This permanently removes the paper and its catalogue assignments. The server will refuse deletion if any question or other dependent record is linked.',confirmLabel:'Delete empty paper',danger:true}))return;
    await action(async()=>{const r=await db.rpc('admin_delete_unused_content_v38',{p_kind:'exam',p_id:e.id});if(r.error)throw r.error;Msg('Empty examination deleted.');});
  }
  async function action(fn: () => Promise<void>) { B(true); Err(''); Msg(''); try { await fn(); R(v => v + 1); await onChanged() } catch (e) { Err(e instanceof Error ? e.message : typeof e === 'object' && e && 'message' in e ? String(e.message) : String(e)) } finally { B(false) } }
  function newQuestion() {
    setDuplicateMessage('');
    const data={...empty(),subject_id:sid,topic_id:mode==='all'&&tid!=='none'?tid:''};
    const ids=mode==='year'&&eid?[eid]:[];
    D(data);setSelectedExams(ids);setOriginalExams([]);setBaseline(fingerprint(data,ids));
    A(false);Ed(true);Preview(false);setPreviewData(null);Err('');Msg('');
  }
  function edit(q:Q,additionalIds:string[]=[]){
    setDuplicateMessage('');
    const data=fromQuestion(q);
    const original=[...new Set((q.exam_links??[]).map(x=>x.examination_id))];
    D(data);setOriginalExams(original);setSelectedExams([...new Set([...original,...additionalIds])]);setBaseline(fingerprint(data,original));Ed(true);Preview(false);setPreviewData(null);Err('');Msg('');
  }
  async function openSearchQuestion(id:string){
    if(busy)return;
    B(true);Err('');Msg('');
    try{
      const r=await db.from('questions').select('*,question_options(id,option_text,option_order),question_solutions(correct_option_id,explanation,reference_url,image_paths),exam_links:question_exam_links(examination_id)').eq('id',id).single();
      if(r.error)throw r.error;
      edit(r.data as unknown as Q);
    }catch(e){Err(e instanceof Error?e.message:typeof e==='object'&&e!==null&&'message' in e?String(e.message):String(e));}
    finally{B(false);}
  }
  function field<K extends keyof Draft>(k:K,v:Draft[K]) { D(d=>({...d,[k]:v})); }
  async function checkDuplicates(saveRequest:Review['save']=null){
    if(busy||!draft.question_text.trim())return;
    B(true);Err('');Msg('');setDuplicateMessage('');
    try{
      const r=await db.rpc('admin_question_duplicates_v35',{p_text:draft.question_text,p_exclude:draft.id||null});
      if(r.error)throw r.error;
      const matches=(r.data??[]) as Duplicate[];
      if(matches.length){setReview({matches,save:saveRequest});return;}
      if(saveRequest){await performSave(saveRequest.status,saveRequest.next,false);return;}
      setDuplicateMessage('No exact-text duplicates found.');
    }catch(e){Err(e instanceof Error?e.message:typeof e==='object'&&e!==null&&'message' in e?String(e.message):String(e));}
    finally{B(false);}
  }
  async function performSave(status:string,next:boolean,allowDuplicate:boolean){
    if(!valid)return;
    await action(async()=>{
      const primary=selectedExams.map(id=>exams.find(e=>e.id===id)).find(e=>e&&!e.is_demo);
      const r=await db.rpc('admin_save_checked_question_v35',{p:{...draft,status,exam_year:draft.id?draft.exam_year:primary?String(primary.exam_year):''},p_exam_ids:selectedExams,p_allow_duplicate:allowDuplicate});
      if(r.error)throw r.error;
      Msg(next?'Question saved. Classification and selected papers retained for the next question.':selectedExams.length?'Question saved in all selected papers.':'Question saved in the Question Bank.');
      if(next){setDuplicateMessage('');const data={...empty(),subject_id:draft.subject_id,topic_id:draft.topic_id,exam_type:draft.exam_type,language:draft.language,is_premium:draft.is_premium};D(data);setOriginalExams([]);setBaseline(fingerprint(data,selectedExams));Preview(false);}else Ed(false);
    });
  }
  async function save(status:string,next:boolean){if(valid&&!busy)await checkDuplicates({status,next});}
  async function openDuplicate(match:Duplicate){
    if(busy||match.subject_id!==draft.subject_id||match.status==='archived')return;
    if(!(await confirm({title:'Use existing question?',message:'The unsaved question text and answers will be discarded. Your selected papers will be carried to the existing question, where you can save paper links only.',confirmLabel:'Open existing',danger:true})))return;
    B(true);Err('');try{
      const r=await db.from('questions').select('*,question_options(id,option_text,option_order),question_solutions(correct_option_id,explanation,reference_url,image_paths),exam_links:question_exam_links(examination_id)').eq('id',match.question_id).single();
      if(r.error)throw r.error;
      const q=r.data as unknown as Q;
      if(q.subject_id!==draft.subject_id||q.status==='archived')throw Error('Question changed; run duplicate check again.');
      const ids=selectedExams;setReview(null);edit(q,ids);
      Msg('Existing question opened. Use Save paper links only to add occurrences without changing content.');
    }catch(e){setReview(null);Err(e instanceof Error?e.message:typeof e==='object'&&e!==null&&'message' in e?String(e.message):String(e));}finally{B(false);}
  }
  async function saveLinksOnly(){
    const added=selectedExams.filter(id=>!originalExams.includes(id));
    if(!draft.id||!added.length||busy)return;
    if(!(await confirm({title:'Link existing question?',message:'Only examination links will be saved. Any other edits in this form will be discarded.',confirmLabel:'Save links'})))return;
    await action(async()=>{const r=await db.rpc('admin_add_question_exams',{p_question_id:draft.id,p_exam_ids:added});if(r.error)throw r.error;Msg('Existing question linked without changing its content.');Ed(false);});
  }
  async function add() { await action(async () => { if (!name.trim()) throw Error('Enter a name'); if (mode === 'year' && sid && year) { const r = await db.rpc('admin_create_test', { p_name: name.trim(), p_year: year, p_demo: demo, p_subject_id: sid }); if (r.error) throw r.error } else { const slug = name.trim().toLowerCase().replace(/[^a-z0-9]+/g, '-').replace(/^-|-$/g, '') || crypto.randomUUID(); const r = await db.from(sid ? 'topics' : 'subjects').insert({ name: name.trim(), slug, sort_order: (sid ? topics.filter(t => t.subject_id === sid) : subjects).reduce((m, t) => Math.max(m, t.sort_order), 0) + 1, ...(sid ? { subject_id: sid } : {}) }); if (r.error) throw r.error } A(false); Name(''); Msg('Saved') }) }
  async function upload(files: File[]) { await action(async () => { if (draft.image_paths.length + files.length > 10) throw Error('Maximum 10 images'); const paths: string[] = []; for (const file of files) { if (!['image/jpeg', 'image/png', 'image/webp'].includes(file.type) || file.size > 5242880) throw Error('Use JPG, PNG or WebP up to 5 MB'); const path = crypto.randomUUID() + '/' + crypto.randomUUID(); const r = await db.storage.from('explanation-images').upload(path, file, { contentType: file.type }); if (r.error) throw r.error; paths.push(path) } D(d => ({ ...d, image_paths: [...d.image_paths, ...paths] })) }) }
  const checks=questionChecks(draft,subjects.some(s=>s.id===draft.subject_id),!draft.topic_id||topics.some(t=>t.id===draft.topic_id&&t.subject_id===draft.subject_id));
  const valid=checks.every(check=>check.ok);
  const editorTitle=topics.find(t=>t.id===draft.topic_id)?.name||subjects.find(s=>s.id===draft.subject_id)?.name||'Practice question';
  return <section className="manager"><nav className="crumb">{(sid||editing||globalSearch) && <button className="secondary" onClick={back}><ArrowLeft size={16} /> Back</button>}<span>{mode === 'all' ? 'All Questions' : 'Year & Subject Wise'} {subject && ` / ${subject.name}`} {year > 0 && ` / ${year}`} {topic && ` / ${topic.name}`} {tid === 'none' && ' / Uncategorized'} {exam && ` / ${exam.name}`}</span></nav>{!sid && !editing && !globalSearch && <div className="studio-tabs"><button className={mode === 'all' ? 'chosen' : ''} onClick={() => onModeChange('all')}>All Questions</button><button className={mode === 'year' ? 'chosen' : ''} onClick={() => onModeChange('year')}>Year & Subject Wise</button></div>}{!editing&&error && <p className="error" role="alert">{error}</p>}{!editing&&notice && <p className="notice" role="status">{notice}</p>}
    {!leaf && !editing && !globalSearch && <><div className="workspace-head"><div><h1>{!sid ? 'Manage Subjects' : mode === 'all' ? subject?.name : !year ? 'Select Year' : `Tests — ${year}`}</h1><p>Organise and manage your learning content</p></div><div className="actions">{mode==='all'&&<button onClick={newQuestion}>+ Add Question</button>}{mode==='all'&&!sid&&<button className="secondary" onClick={()=>setGlobalSearch(true)}><Search size={18}/> Search all questions</button>}<button onClick={() => { if (sid && mode === 'year' && !year) { openYearDialog(); } else { A(true); Name('') } }}><Plus size={18} /> Add {!sid ? 'Subject' : mode === 'all' ? 'Topic' : !year ? 'Year' : 'Test'}</button></div></div>{adding && (!sid || mode === 'all' || year > 0) && <div className="panel"><label>Name<input autoFocus value={name} onChange={e => Name(e.target.value)} /></label>{mode === 'year' && sid && <label className="check"><input type="checkbox" checked={demo} onChange={e => Demo(e.target.checked)} />Demo (not PYQ)</label>}<button disabled={busy || !name.trim()} onClick={() => void add()}>Save</button> <button className="secondary" onClick={() => A(false)}>Cancel</button></div>}</>}
    {globalSearch&&<div hidden={editing}><GlobalQuestionSearch db={db} subjects={subjects} topics={topics} exams={exams} revision={revision} busy={busy} onOpen={id=>void openSearchQuestion(id)}/></div>}
    {editing ? <div className="editor-workspace"><div className="panel editor-card"><fieldset className="admin-fields" disabled={busy}><div className="question-editor-heading"><h2>{draft.id ? 'Edit' : 'Create new'} question</h2><span className={questionDirty?'dirty-status':'clean-status'}>{questionDirty?'Unsaved changes':'No unsaved changes'}</span></div><p className="context">One question · shared across linked papers</p><h3>Classification</h3><label>Subject<select required disabled={!!draft.id||!!sid||busy} value={draft.subject_id} onChange={e=>{D(d=>({...d,subject_id:e.target.value,topic_id:''}));}}><option value="">Choose subject</option>{subjects.filter(s=>s.is_active||s.id===draft.subject_id).map(s=><option key={s.id} value={s.id}>{s.name}</option>)}</select></label><label>Topic<select value={draft.topic_id} onChange={e => field('topic_id', e.target.value)}><option value="">Uncategorized</option>{topics.filter(t => t.subject_id === draft.subject_id && (t.is_active||t.id===draft.topic_id)).map(t => <option key={t.id} value={t.id}>{t.name}</option>)}</select></label><QuestionExamPicker db={db} exams={exams} selected={selectedExams} original={originalExams} requiredId={mode==='year'?eid:''} subjectId={draft.subject_id} disabled={busy} loading={catalogLoading} onChange={setSelectedExams} onRemoveOriginal={draft.id?removeExistingLink:undefined} removeOriginalDisabled={questionDirty} onCreated={created=>X(prev=>[...prev.filter(e=>e.id!==created.id),created].sort((a,b)=>b.exam_year-a.exam_year||a.name.localeCompare(b.name)))}/>{draft.id&&selectedExams.some(id=>!originalExams.includes(id))&&<button className="secondary" disabled={busy} onClick={()=>void saveLinksOnly()}>Save paper links only</button>}<h3>Question and answers</h3><label>Question<textarea value={draft.question_text} onChange={e => {field('question_text', e.target.value);setDuplicateMessage('');}} /></label><button type="button" className="secondary" disabled={busy||!draft.question_text.trim()} onClick={()=>void checkDuplicates()} >Check duplicate questions</button>{duplicateMessage&&<p role="status" className="notice">{duplicateMessage}</p>}{draft.options.map((o, i) => <div className={"option-entry " + (draft.correct_order === i + 1 ? "selected-option" : "")} key={i}><label className="check"><input type="radio" name="correct" checked={draft.correct_order === i + 1} onChange={() => field('correct_order', i + 1)} /> {String.fromCharCode(65 + i)}</label><input aria-label={`Option ${i + 1}`} value={o} onChange={e => field('options', draft.options.map((v, j) => j === i ? e.target.value : v))} /></div>)}<h3>Explanation</h3><label>Explanation text (optional with images)<textarea value={draft.explanation} onChange={e => field('explanation', e.target.value)} /></label><div className="upload-zone" tabIndex={0} onDragOver={e => e.preventDefault()} onDrop={e => { e.preventDefault(); if (!busy) void upload(Array.from(e.dataTransfer.files)) }} onPaste={e => { const files = Array.from(e.clipboardData.files); if (files.length && !busy) { e.preventDefault(); void upload(files) } }}><strong>Explanation images</strong><p>Drop images, paste a screenshot here, or choose files. JPG / PNG / WebP · 5 MB each.</p><input type="file" accept="image/jpeg,image/png,image/webp" multiple disabled={busy} onChange={e => { void upload(Array.from(e.target.files ?? [])); e.target.value = '' }} /></div>{draft.image_paths.map((path, i) => <div className="media-row" key={path}><MediaImage db={db} path={path} /><span>Image {i + 1}</span><button disabled={busy || i === 0} onClick={() => field('image_paths', draft.image_paths.map((x, j) => j === i - 1 ? path : j === i ? draft.image_paths[i - 1] : x))}>↑</button><button disabled={busy || i === draft.image_paths.length - 1} onClick={() => field('image_paths', draft.image_paths.map((x, j) => j === i + 1 ? path : j === i ? draft.image_paths[i + 1] : x))}>↓</button><button disabled={busy} onClick={() => field('image_paths', draft.image_paths.filter(x => x !== path))}>Remove</button></div>)}<h3>Access</h3><div className="access-grid">{[false, true].map(v => <label className={"access-card " + (draft.is_premium === v ? "selected" : "")} key={String(v)}><input type="radio" checked={draft.is_premium === v} onChange={() => field("is_premium", v)} /><strong>{v ? "Premium" : "Free"}</strong><small>{v ? "Subscribers only" : "All students"}</small></label>)}</div>{draft.is_premium && <p className="error">Only subscribed students can access this question.</p>}<label>Language<select value={draft.language} onChange={e => field('language', e.target.value)}><option value="en">English</option><option value="mr">Marathi</option><option value="hi">Hindi</option></select></label><button className="secondary" disabled={busy} onClick={()=>{setPreviewData(null);Preview(true);}}>Preview on mobile</button><section className="question-quality">{error&&<p className="error" role="alert">{error}</p>}{notice&&<p className="notice" role="status">{notice}</p>}<h3>Content readiness · {checks.filter(c=>c.ok).length}/{checks.length}</h3><ul>{checks.map(c=><li key={c.label} className={c.ok?'quality-pass':'quality-missing'}><span aria-hidden="true">{c.ok?'✓':'○'}</span>{c.label}</li>)}</ul>{!valid&&<p className="muted">Complete the missing fields to save or publish. Both draft and published questions require the same core fields.</p>}</section><div className="actions"><button disabled={busy || !valid} onClick={() => void save('draft', true)}>Save Draft & Add Next</button><button disabled={busy || !valid} onClick={() => void save('published', false)}>Publish Question</button><button disabled={busy || !valid} onClick={() => void save('published', true)}>Publish & Add Next</button><button disabled={busy || !valid} onClick={() => void save(draft.status, false)}>Save & Close</button></div></fieldset></div></div> : globalSearch ? null : !sid ? <><input className="catalog-search" placeholder="Search subjects…" value={catalogSearch} onChange={e => CatalogSearch(e.target.value)} /><div className="catalog-grid">{subjects.filter(s => s.name.toLowerCase().includes(catalogSearch.toLowerCase())).map(s => <article className="catalog-card" key={s.id}><div className="catalog-heading"><span className="icon-tile"><Landmark size={22} /></span><div><strong>{s.name}</strong><small>{topics.filter(t => t.subject_id === s.id).length} topics · {s.is_active ? 'Active' : 'Inactive'}</small></div></div><footer><button className="text-action" onClick={() => { S(s.id); A(false); CatalogSearch('') }}>{mode === 'all' ? 'Manage Topics' : 'Manage Years'} →</button><button className="secondary" onClick={() => void editCategory(s)}><Pencil size={15} /> Edit</button></footer></article>)}</div></> : mode === 'all' && !tid ? <><input className="catalog-search" placeholder="Search topics…" value={catalogSearch} onChange={e => CatalogSearch(e.target.value)} /><div className="catalog-grid">{topics.filter(t => t.subject_id === sid && t.name.toLowerCase().includes(catalogSearch.toLowerCase())).map(t => <article className="catalog-card" key={t.id}><div className="catalog-heading"><span className="icon-tile"><Folder size={22} /></span><div><strong>{t.name}</strong><small>{t.is_active ? 'Active' : 'Inactive'}</small></div></div><footer><button className="text-action" onClick={() => { T(t.id); A(false) }}>Manage Questions →</button><button className="secondary" onClick={() => void editCategory(t)}><Pencil size={15} /> Edit</button></footer></article>)}<button className="content-tile" onClick={() => { T('none'); A(false) }}>Uncategorized →</button></div></> : mode === 'year' && !year ? <div className="year-grid">{Array.from(new Set([...Array.from({ length: 19 }, (_, i) => 2026 - i), ...exams.map(e => e.exam_year)])).sort((a, b) => b - a).map(y => <button className="catalog-card year-card" key={y} onClick={() => Y(y)}><CalendarDays size={22} /><strong>{y}</strong><small>Manage Tests →</small></button>)}</div> : mode === 'year' && !eid ? <div className="catalog-grid">{exams.filter(e => e.exam_year === year).map(e => <article className="catalog-card" key={e.id}><div className="catalog-heading"><span className="icon-tile"><ClipboardList size={22} /></span><div><strong>{e.name}</strong><small>{e.exam_year}{e.is_demo ? ' · Demo' : ''}</small></div></div><footer><button onClick={() => void action(async () => { const r = await db.rpc('admin_assign_test', { p_exam_id: e.id, p_subject_id: sid }); if (r.error) throw r.error; E(e.id); A(false) })}>Manage Questions →</button>{role==='super_admin'&&<button className="danger" disabled={busy} onClick={()=>void deleteExam(e)}>Delete empty paper</button>}</footer></article>)}</div> : <><div className="workspace-head"><div><h1>{existing ? 'Link existing question' : topic?.name || exam?.name || 'Uncategorized'}</h1><p>{existing?'Search the subject’s Question Bank and link an existing question instead of entering it again.':'Manage questions, answers and explanations.'}</p></div><div className="actions">{!existing&&<button onClick={newQuestion}>+ Add New Question</button>}{mode === 'year' && <button onClick={() => { Existing(!existing); P(0) }}>{existing ? 'Back to test' : 'Add existing question'}</button>}</div></div><div className="stats">{["Total questions", "Published", "Drafts"].map((n, i) => <div className="panel metric" key={n}><small>{n}</small><strong>{counts[i]}</strong></div>)}</div><div className="list-toolbar"><input placeholder="Search questions" value={search} onChange={e => { F(e.target.value); P(0) }} /><select aria-label="Question status" value={status} onChange={e => { Status(e.target.value); P(0) }}><option value="">All statuses</option><option value="published">Published</option><option value="draft">Drafts</option><option value="archived">Archived</option></select></div><p className="muted">{total} matching questions · Page {page + 1}</p>{qs.map((q, i) => <div className="panel question-card" key={q.id}><div className="question-meta"><span>Q. {page * 25 + i + 1}</span><span><span className={"status-pill " + q.status}>{q.status}</span> · {q.is_premium ? "Premium" : "Free"}</span></div><strong>{q.question_text}</strong><p>{q.question_options.length} options · {q.question_solutions?.image_paths?.length ?? 0} explanation images</p><p className="muted">{q.exam_links?.length?q.exam_links.map(l=>{const e=exams.find(x=>x.id===l.examination_id);return e?examLabel(e):'Linked paper';}).join(' · '):'General practice — no paper linked'}</p>{existing ? <button disabled={busy||q.exam_links?.some(l=>l.examination_id===eid)} onClick={() => void action(async () => { const r = await db.rpc('admin_add_question_exams',{p_question_id:q.id,p_exam_ids:[eid]}); if (r.error) throw r.error; Msg('Question linked') })}>{q.exam_links?.some(l=>l.examination_id===eid)?'Already linked':'Link to test'}</button> : <div className="actions"><button className="secondary" onClick={() => edit(q)}><Pencil size={16} /> Edit question</button><button className="secondary" onClick={() => {setPreviewData({data:fromQuestion(q),title:topics.find(t=>t.id===q.topic_id)?.name||subjects.find(s=>s.id===q.subject_id)?.name||'Practice question'});Preview(true);}}>Preview</button><button className="danger" disabled={busy || q.status === 'archived'} onClick={async () => { if (await confirm({title:'Archive question?',message:'This question will be hidden from all app sections. Its existing attempts and exam links are retained.',confirmLabel:'Archive',danger:true})) await action(async () => { const r = await db.rpc('admin_archive_question', { p_id: q.id }); if (r.error) throw r.error; Msg('Archived') }) }}>Archive</button></div>}</div>)}<button disabled={!page} onClick={() => P(page - 1)}>Previous</button> <button disabled={(page + 1) * 25 >= total} onClick={() => P(page + 1)}>Next</button></>}

    {preview&&<QuestionMobilePreview question={previewData?.data??draft} title={previewData?.title??editorTitle} onClose={()=>{Preview(false);setPreviewData(null);}} renderImage={path=><MediaImage db={db} path={path}/>}/>}
    {review&&<AdminModal title="Possible duplicate questions" busy={busy} onCancel={()=>setReview(null)}>
      <p className="muted">Matching question text (ignoring case and whitespace). Review the existing records before entering another copy.</p>
      <div className="duplicate-results">{review.matches.map(match=><article key={match.question_id}><strong>{match.question_text}</strong><small>{subjects.find(s=>s.id===match.subject_id)?.name??'Subject'} · {topics.find(t=>t.id===match.topic_id)?.name??'Uncategorized'} · {match.status}</small>{match.subject_id===draft.subject_id&&match.status!=='archived'&&<button className="secondary" disabled={busy} onClick={()=>void openDuplicate(match)}>Open existing question</button>}</article>)}</div>
      <div className="admin-dialog-actions"><button className="secondary" disabled={busy} onClick={()=>setReview(null)}>Back to editor</button>{review.save&&<button className="admin-dialog-danger" disabled={busy} onClick={()=>{const req=review.save;setReview(null);if(req)void performSave(req.status,req.next,true);}}>Save as separate question</button>}</div>
    </AdminModal>}
    {categoryDraft && <AdminModal title={categoryDraft.original.subject_id ? 'Edit topic' : 'Edit subject'} busy={busy} onCancel={()=>setCategoryDraft(null)}>
      <form onSubmit={saveCategory}>
        {dialogError && <p role="alert" className="error">{dialogError}</p>}
        <fieldset disabled={busy} className="admin-fields">
          <label>Name<input autoFocus required value={categoryDraft.name} onChange={e=>setCategoryDraft({...categoryDraft,name:e.target.value})}/></label>
          <label>Sort order (Admin catalogue)<input type="number" min="-2147483648" max="2147483647" step="1" required value={categoryDraft.order} onChange={e=>setCategoryDraft({...categoryDraft,order:e.target.value})}/><small className="muted">Smaller numbers appear first in the Admin catalogue. Mobile syllabus lists may use their own ordering.</small></label>
          <label className="check"><input type="checkbox" checked={categoryDraft.active} onChange={e=>setCategoryDraft({...categoryDraft,active:e.target.checked})}/>Active — visible to students</label>
          <div className="category-edit-actions">
            <button type="button" className="danger" onClick={()=>void deleteCategory()}>Delete {categoryDraft.original.subject_id?'topic':'subject'}</button>
            <div className="admin-dialog-actions">
              <button type="button" className="secondary" onClick={()=>setCategoryDraft(null)}>Cancel</button>
              <button type="submit">{busy?'Working…':'Save changes'}</button>
            </div>
          </div>
          <small className="muted">Only empty subjects or topics can be permanently deleted. Deactivate items with linked content instead.</small>
        </fieldset>
      </form>
    </AdminModal>}
    {yearDialog && <AdminModal title="Add examination year" onCancel={()=>setYearDialog(false)}>
      <form onSubmit={addYear}>
        {dialogError&&<p role="alert" className="error">{dialogError}</p>}
        <label>Examination year<input autoFocus type="number" min="1950" max="2100" step="1" required value={yearInput} onChange={e=>setYearInput(e.target.value)}/></label>
        <div className="admin-dialog-actions"><button type="button" className="secondary" onClick={()=>setYearDialog(false)}>Cancel</button><button type="submit">Continue</button></div>
      </form>
    </AdminModal>}
  </section>
}

function MediaImage({ db, path }: { db: SupabaseClient; path: string }) { const [url, U] = useState(''), [error, E] = useState(false); useEffect(() => { let live = true; void db.storage.from('explanation-images').createSignedUrl(path, 600).then(r => { if (live) { if (r.error) E(true); else U(r.data.signedUrl) } }); return () => { live = false } }, [db, path]); return error ? <span>Image unavailable</span> : url ? <img className="explanation-image" src={url} alt="Explanation attachment" /> : <span>Loading image…</span> }
