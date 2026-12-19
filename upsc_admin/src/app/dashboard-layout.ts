// Stable identifiers: never use editable display titles for routing.
export const sectionDefaults=[
  {section_key:'all_questions',name:'All Questions'},
  {section_key:'year_subject',name:'Year & Subject Wise'},
  {section_key:'combined_prelims',name:'Combined Prelims'},
  {section_key:'combined_mains',name:'Combined Mains'},
  {section_key:'question_papers',name:'All Question Papers'},
  {section_key:'rajyaseva',name:'Rajyaseva'},
  {section_key:'daily_test',name:'Daily Test'},
  {section_key:'study_material',name:'Study Material'},
  {section_key:'current_affairs',name:'Current Affairs'},
] as const;
export type DashboardKey=typeof sectionDefaults[number]['section_key'];
export type DashboardRow={section_key:DashboardKey;sort_order:number;is_visible:boolean};
export function defaults():DashboardRow[]{return sectionDefaults.map((s,i)=>({section_key:s.section_key,sort_order:i,is_visible:true}));}
export function normalizeLayout(rows:unknown):DashboardRow[]{
  const original=defaults();
  if(!Array.isArray(rows))return original;
  const byKey=new Map<string,DashboardRow>();
  for(const row of rows){
    if(row&&original.some(x=>x.section_key===row.section_key)&&Number.isInteger(row.sort_order)&&typeof row.is_visible==='boolean'){
      byKey.set(row.section_key,row as DashboardRow);
    }
  }
  return original.map(row=>byKey.get(row.section_key)??row).sort((a,b)=>a.sort_order-b.sort_order||original.findIndex(x=>x.section_key===a.section_key)-original.findIndex(x=>x.section_key===b.section_key)).map((r,i)=>({...r,sort_order:i}));
}
export function moveSection(rows:DashboardRow[],from:number,to:number){
  if(from===to||from<0||to<0||from>=rows.length||to>=rows.length)return rows;
  const next=[...rows];const [item]=next.splice(from,1);next.splice(to,0,item);
  return next.map((r,i)=>({...r,sort_order:i}));
}
