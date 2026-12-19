'use client';
import {createContext,useCallback,useContext,useEffect,useRef} from 'react';
import type {ReactNode} from 'react';
import {useAdminConfirm} from './admin-dialog';
type State={dirty:boolean;busy:boolean};
type Guard={register:(state:State)=>()=>void;allow:()=>Promise<boolean>};
const Context=createContext<Guard|null>(null);

export function AdminNavigationProvider({children}:{children:ReactNode}){
  const confirm=useAdminConfirm();
  const states=useRef(new Set<State>());
  const register=useCallback((state:State)=>{
    states.current.add(state);return()=>{states.current.delete(state);};
  },[]);
  const allow=useCallback(async()=>{
    if([...states.current].some(s=>s.busy)){
      await confirm({title:'Operation in progress',message:'Wait until the current save or upload finishes before leaving this section.',confirmLabel:'OK'});
      return false;
    }
    if(![...states.current].some(s=>s.dirty))return true;
    return confirm({title:'Unsaved changes',message:'Your unsaved changes will be lost if you leave this section.',confirmLabel:'Discard and leave',danger:true});
  },[confirm]);
  return <Context.Provider value={{register,allow}}>{children}</Context.Provider>;
}

export function useAdminNavigation(){
  const ctx=useContext(Context);if(!ctx)throw Error('AdminNavigationProvider missing');return ctx;
}
export function useUnsavedChanges(dirty:boolean,busy=false){
  const {register}=useAdminNavigation();
  useEffect(()=>register({dirty,busy}),[register,dirty,busy]);
  useEffect(()=>{
    if(!dirty&&!busy)return;
    const beforeUnload=(e:BeforeUnloadEvent)=>{e.preventDefault();e.returnValue='';};
    window.addEventListener('beforeunload',beforeUnload);
    return()=>window.removeEventListener('beforeunload',beforeUnload);
  },[dirty,busy]);
}
