export const normalizeText=(value:string)=>value.trim().replace(/\s+/g,' ').toLowerCase();
export type QualityDraft={subject_id:string;topic_id:string;question_text:string;options:string[];correct_order:number;explanation:string;image_paths:string[]};
export function questionChecks(draft:QualityDraft,subjectValid:boolean,topicValid:boolean){
  return [
    {label:'Subject selected',ok:subjectValid},
    {label:'Topic belongs to the subject (or Uncategorized)',ok:topicValid},
    {label:'Question text entered',ok:!!normalizeText(draft.question_text)},
    {label:'Four non-empty answer options',ok:draft.options.length===4&&draft.options.every(o=>!!normalizeText(o))},
    {label:'All four options are different',ok:draft.options.length===4&&new Set(draft.options.map(normalizeText)).size===4},
    {label:'One correct answer selected',ok:Number.isInteger(draft.correct_order)&&draft.correct_order>=1&&draft.correct_order<=4},
    {label:'Explanation text or image provided',ok:!!normalizeText(draft.explanation)||draft.image_paths.length>0},
    {label:'No more than 10 explanation images',ok:draft.image_paths.length<=10},
  ];
}
