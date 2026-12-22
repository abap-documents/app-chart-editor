// One history per tab for changes to visible text fields. Do not retain file data or passwords.
export function mountTools() {
 const panel=document.createElement('details');
 panel.style.cssText='position:fixed;bottom:10px;left:10px;z-index:10001;background:#163949;color:white;border-radius:12px;padding:8px 12px;font:14px/1.6 system-ui;max-width:min(310px,88vw)';
 const summary=document.createElement('summary');summary.style.cursor='pointer';panel.append(summary);
 const undo=[],redo=[];
 const bar=document.createElement('div'),hint=document.createElement('div');
 const button=fn=>{const b=document.createElement('button');b.type='button';b.onclick=fn;b.style.cssText='margin:.4em .4em .4em 0;cursor:pointer;padding:5px;border-radius:4px';bar.append(b);return b};
 const buttons=[];
 function move(from,to){
   while(from.length){
    const t=from.pop(),field=t.node.deref();
    if(!field?.isConnected||field.disabled||field.readOnly||field.value!==t.end)continue;
    field.focus();field.value=t.start;
    field.dispatchEvent(new Event('input',{bubbles:true}));
    field.dispatchEvent(new Event('change',{bubbles:true}));
    to.push({...t,start:t.end,end:t.start});break;
   }
   update();
 }
 const update=()=>{buttons[0].disabled=!undo.length;buttons[1].disabled=!redo.length};
 let de=false;
 try{de=sessionStorage.getItem('adoc.menu.de')==='1'}catch{}
 buttons.push(button(()=>move(undo,redo)),button(()=>move(redo,undo)),button(()=>{
   de=!de;try{sessionStorage.setItem('adoc.menu.de',de?'1':'0')}catch{}
   translate();
 }));
 const nav=document.createElement('nav');
 for(const [name,path] of [['Studio','app-document-studio/projects.html'],['Brand','app-branding-editor/'],['PDF','app-pdf-form-editor/'],['Word','app-docx-template-editor/'],['HTML','app-html-editor/'],['Text','app-textblock-editor/'],['Chart','app-chart-editor/'],['Label','app-label-editor/'],['Invoice','app-einvoice-viewer/']]){
  const a=document.createElement('a');a.textContent=name;a.href='/'+path;a.target='_blank';a.rel='noopener';a.style.cssText='color:white;display:inline-block;margin-right:10px';nav.append(a);
 }
 function translate(){
  summary.textContent=de?'Werkzeuge · Alt+M':'Tools · Alt+M';
  buttons[0].textContent=de?'Rückgängig':'Undo';buttons[1].textContent=de?'Wiederholen':'Redo';buttons[2].textContent=de?'English':'Deutsch';
  hint.textContent=de?'Textfelder · Alt+Z / Alt+Y. Vor der Rückgabe Vorschau ausführen.':'Text fields · Alt+Z / Alt+Y. Use Preview before returning.';
 }
 panel.append(bar,hint,nav);translate();update();
 document.documentElement.append(panel);
 const old=new WeakMap();
 document.addEventListener('beforeinput',e=>{
   const t=e.target;
   if(e.isTrusted&&t.matches('textarea,input[type=text],input:not([type])')&&!t.readOnly&&t.value.length<=5000)old.set(t,t.value);
 },true);
 document.addEventListener('input',e=>{
   const t=e.target;
   if(!e.isTrusted||!old.has(t))return;
   const start=old.get(t);old.delete(t);
   if(t.value===start||t.value.length>5000)return;
   undo.push({node:new WeakRef(t),start,end:t.value});
   if(undo.length>50)undo.shift();
   redo.length=0;update();
 },true);
 document.addEventListener('keydown',e=>{
  if(!e.altKey||e.ctrlKey||e.metaKey||e.isComposing)return;
  const k=e.key.toLowerCase();
  if(!['m','z','y'].includes(k))return;
  e.preventDefault();
  if(k==='m')panel.open=!panel.open;else buttons[k==='z'?0:1].click();
 });
}
