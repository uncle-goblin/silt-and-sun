const slots = () => expeditionSlots(E, window.localStorage);
const slot = by('slot'), auto = by('autosave');
let previous, observed, timer;
function previewSlot(){
  by('save').disabled = !ready || slot.value==='auto';
  try {
    const raw=slots().read(slot.value);
    if(raw===null){saveStatus('Empty slot.');return;}
    const s=E.decode(raw).state;
    saveStatus(E.current(s).name+' · '+(s.collected?'Treasure recovered':s.opened?'Vault open':Object.values(s.rubbings).filter(Boolean).length+' of 2 rubbings'));
  } catch {saveStatus('Cannot read slot. Export your current expedition to keep it.');}
}
slot.onchange=previewSlot;
by('save').onclick=()=>{
  try {
    const id=slot.value;
    if(id==='auto')return;
    const old=slots().read(id);
    if(old!==null&&!confirm('Replace expedition in slot '+id+'?'))return;
    slots().write(id,state,angle,old);
    saveStatus('Saved in slot '+id+'.');
  } catch(e){saveStatus(e.message+' Use Export code instead.');}
};
by('load').onclick=()=>{
  try {
    const raw=slots().read(slot.value);
    if(raw===null){saveStatus('Empty slot.');return;}
    if(!confirm('Replace current progress with this save?'))return;
    auto.checked=false;
    clearTimeout(timer);
    restore(raw);
    saveStatus('Loaded. Autosave is off.');
  }catch(e){saveStatus('Load failed. '+e.message);}
};
function flushSave(){
  clearTimeout(timer);
  timer=null;
  if(!auto.checked||!ready)return;
  try {
    previous=slots().write('auto',state,angle,previous);
    by('auto-note').textContent='Autosaved';
  } catch(e){
    auto.checked=false;
    by('auto-note').textContent='Autosave stopped. '+e.message;
  }
}
auto.onchange=()=>{
  clearTimeout(timer);
  timer=null;
  by('auto-note').textContent='';
  if(!auto.checked)return;
  try {
    previous=slots().read('auto');
    if(previous!==null&&!confirm('Replace the autosave with this expedition?')){auto.checked=false;return;}
    observed=state;
    flushSave();
  } catch(e){auto.checked=false;by('auto-note').textContent=e.message;}
};
function observeProgress(){
  if(auto.checked && observed!==state){
    observed=state;
    if(!timer)timer=setTimeout(flushSave,450);
  }
}
window.addEventListener('pagehide',()=>{if(timer)flushSave();});
