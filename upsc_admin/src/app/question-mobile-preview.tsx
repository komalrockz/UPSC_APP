'use client';
import {useState} from 'react';
import type {ReactNode} from 'react';
import {AdminModal} from './admin-dialog';
import {ArrowLeft,Bookmark,Home,CheckCircle2,Circle,XCircle} from 'lucide-react';
export type PreviewQuestion={question_text:string;options:string[];correct_order:number;explanation:string;image_paths:string[];difficulty:string};
export default function QuestionMobilePreview({question,title,onClose,renderImage}:{question:PreviewQuestion;title:string;onClose:()=>void;renderImage:(path:string)=>ReactNode}){
  const [dark,setDark]=useState(true),[selected,setSelected]=useState<number|null>(null),[showExplanation,setShowExplanation]=useState(false);
  const answered=selected!==null;
  return <AdminModal title="Student mobile preview" onCancel={onClose}>
    <div className="mobile-preview-toolbar"><span className="muted">Practice mode · simulation only</span><div><button type="button" className={!dark?'':'secondary'} onClick={()=>setDark(false)}>Light</button> <button type="button" className={dark?'':'secondary'} onClick={()=>setDark(true)}>Dark</button></div></div>
    <div className={'mobile-question-preview '+(dark?'preview-dark':'preview-light')}>
      <div className="mobile-preview-header"><ArrowLeft size={20}/><strong>{title}</strong><Bookmark size={18}/><Home size={18}/></div>
      <div className="mobile-preview-content">
        <div className="mobile-preview-meta"><span>QUESTION 1 / 1</span><span>{question.difficulty.toUpperCase()}</span></div>
        <div className="mobile-preview-progress"/>
        <div className="mobile-preview-chip">1</div>
        <p className="mobile-preview-question">{question.question_text||'Question text will appear here.'}</p>
        {question.options.map((option,i)=>{
          const correct=answered&&question.correct_order===i+1;
          const wrong=answered&&selected===i+1&&!correct;
          return <button key={i} disabled={answered||question.correct_order<1||question.correct_order>4||!option.trim()} className={'mobile-preview-option '+(correct?'correct':wrong?'wrong':'')} onClick={()=>setSelected(i+1)}><span className="mobile-preview-letter">{String.fromCharCode(65+i)}</span><span>{option||'Option '+(i+1)}</span>{correct?<CheckCircle2 size={20}/>:wrong?<XCircle size={20}/>:<Circle size={20}/>}</button>;
        })}
        {answered&&<><p className={selected===question.correct_order?'preview-feedback success':'preview-feedback failure'}>{selected===question.correct_order?'Correct answer':'Incorrect answer'}.</p><button type="button" className="mobile-preview-explain" onClick={()=>setShowExplanation(v=>!v)}>{showExplanation?'Hide Explanation':'View Explanation'}</button>{showExplanation&&<div className="mobile-preview-explanation"><p>{question.explanation||'No text explanation.'}</p>{question.image_paths.map(path=><div key={path}>{renderImage(path)}</div>)}</div>}</>}
        {!answered&&<p className="mobile-preview-hint">Select an option to preview answer feedback.</p>}
      </div>
    </div>
    <div className="admin-dialog-actions"><button type="button" className="secondary" onClick={()=>{setSelected(null);setShowExplanation(false);}}>Reset answer</button><button type="button" onClick={onClose}>Close preview</button></div>
  </AdminModal>;
}
