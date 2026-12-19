'use client';
import {useCallback,useEffect,useState} from 'react';
import type {SupabaseClient} from '@supabase/supabase-js';
import {ArrowDown,ArrowUp,GripVertical} from 'lucide-react';
import {useUnsavedChanges} from './admin-navigation';
import {useAdminConfirm} from './admin-dialog';
import {defaults,moveSection,normalizeLayout,sectionDefaults} from './dashboard-layout';
import type {DashboardKey,DashboardRow} from './dashboard-layout';
const msg=(e:unknown)=>e instanceof Error?e.message:typeof e==='object'&&e!==null&&'message' in e?String(e.message):String(e);
export default function DashboardLayoutManager({db}:{db:SupabaseClient}){
  const confirm=useAdminConfirm();
  const [rows,setRows]=useState<DashboardRow[]>(defaults),[saved,setSaved]=useState<DashboardRow[]>(defaults),[titles,setTitles]=useState<Record<string,string>>({});
  const [busy,setBusy]=useState(false),[loading,setLoading]=useState(true),[failed,setFailed]=useState(false),[error,setError]=useState(''),[notice,setNotice]=useState('');
  const [drag,setDrag]=useState<DashboardKey|null>(null);
  const dirty=JSON.stringify(rows)!==JSON.stringify(saved);
  useUnsavedChanges(dirty,busy);
  const load=useCallback(async()=>{
    setLoading(true);setFailed(false);setError('');
    try{
      const [r,t]=await Promise.all([db.from('app_dashboard_sections').select('section_key,sort_order,is_visible'),db.from('app_display_titles').select('item_key,title').eq('kind','section')]);
      if(r.error)throw r.error;if(t.error)throw t.error;
      const data=normalizeLayout(r.data);setRows(data);setSaved(data);
      setTitles(Object.fromEntries(t.data.map(x=>[x.item_key,x.title])));
    }catch(e){setError(msg(e));setFailed(true);}finally{setLoading(false);}
  },[db]);
  useEffect(()=>{void load();},[load]);
  function move(from:number,to:number){setRows(prev=>moveSection(prev,from,to));setNotice('');}
  const count=rows.filter(r=>r.is_visible).length;
  async function save(){
    if(!dirty||busy||count===0)return;
    if(!(await confirm({title:'Save dashboard configuration?',message:'The new visibility and display order will appear in the student app after refresh. No questions, tests or documents will be deleted.',confirmLabel:'Save layout'})))return;
    setBusy(true);setError('');setNotice('');
    try{
      const r=await db.rpc('admin_save_dashboard_layout_v37',{p_layout:rows.map(x=>({section_key:x.section_key,is_visible:x.is_visible}))});if(r.error)throw r.error;
      setSaved(rows);setNotice('Dashboard layout saved. Refresh the student app to see the changes.');
    }catch(e){setError(msg(e));}finally{setBusy(false);}
  }
  return <section className="panel dashboard-config">
    <div className="workspace-head"><div><h2>Dashboard layout</h2><p className="muted">Drag rows or use the arrows. Hide unused tiles without deleting their content.</p></div><span className={dirty?'dirty-status':'clean-status'}>{dirty?'Unsaved layout':'Saved layout'}</span></div>
    {error&&<p role="alert" className="error">{error}</p>}{notice&&<p role="status" className="notice">{notice}</p>}
    {loading?<p>Loading dashboard settings…</p>:failed?<button className="secondary" onClick={()=>void load()}>Retry</button>:<>
      <p className="muted">{count} of {rows.length} sections visible · Current Affairs remains a preview until developed.</p>
      <div className="dashboard-config-list">
        {rows.map((row,i)=>{
          const name=sectionDefaults.find(x=>x.section_key===row.section_key)!.name;
          return <div key={row.section_key} className={'dashboard-config-row '+(drag===row.section_key?'is-dragging':'')} draggable={!busy}
            onDragStart={e=>{setDrag(row.section_key);e.dataTransfer.effectAllowed='move';e.dataTransfer.setData('text/plain',row.section_key);}}
            onDragOver={e=>{if(drag){e.preventDefault();e.dataTransfer.dropEffect='move';}}}
            onDrop={e=>{e.preventDefault();if(!busy&&drag){move(rows.findIndex(x=>x.section_key===drag),i);}setDrag(null);}}
            onDragEnd={()=>setDrag(null)}>
            <span className="dashboard-config-grip" aria-hidden="true"><GripVertical size={19}/></span>
            <div className="dashboard-config-name"><strong>{titles[row.section_key]??name}</strong>{titles[row.section_key]&&<small className="muted">{name}</small>}</div>
            <label className="check"><input type="checkbox" aria-label={`Show ${name}`} checked={row.is_visible} disabled={busy} onChange={e=>{const visible=e.target.checked;setRows(prev=>prev.map(x=>x.section_key===row.section_key?{...x,is_visible:visible}:x));setNotice('');}}/>{row.is_visible?'Visible':'Hidden'}</label>
            <div className="dashboard-config-move">
              <button type="button" title={`Move ${name} up`} aria-label={`Move ${name} up`} className="secondary" disabled={busy||i===0} onClick={()=>move(i,i-1)}><ArrowUp size={17}/></button>
              <button type="button" title={`Move ${name} down`} aria-label={`Move ${name} down`} className="secondary" disabled={busy||i===rows.length-1} onClick={()=>move(i,i+1)}><ArrowDown size={17}/></button>
            </div>
          </div>;
        })}
      </div>
      {count===0&&<p role="alert" className="error">At least one dashboard tile must remain visible.</p>}
      <div className="actions"><button disabled={!dirty||busy||count===0} onClick={()=>void save()}>{busy?'Saving…':'Save layout'}</button><button className="secondary" disabled={!dirty||busy} onClick={()=>{setRows(saved);setNotice('Changes discarded.');}}>Discard changes</button><button className="secondary" disabled={busy} onClick={()=>{setRows(defaults());setNotice('Default layout selected. Save to apply it.');}}>Restore default layout</button></div>
    </>}
  </section>;
}
