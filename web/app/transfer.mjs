// One-use same-tab transfer. No order data is put into a URL or sent to a server.
export function receive(app) {
  const key = "adoc.transfer." + app;
  let input;
  try {
    const raw = sessionStorage.getItem(key);
    if (!raw) return;
    sessionStorage.removeItem(key);
    if(raw.length > 200000) return;
    input = JSON.parse(raw);
    if(input.until < Date.now() || !Number.isFinite(input.until)) return;
  } catch { return }
  const proto = globalThis.abap.Classes[app.toUpperCase()].prototype;
  const example = proto.example;
  const str = x => typeof x === "string" ? x : "";
  proto.example = async function(...args) {
    await example.apply(this,args);
    proto.example = example;
    if(app==="z2ui5_cl_html_editor" || app==="z2ui5_cl_text_editor"){
      this.mv_name.set(str(input.title)); this.mv_language.set(str(input.lang)||"EN");
      this.mv_source.set(str(input.source));this.mv_values.set(str(input.values));
    } else if(app==="z2ui5_cl_chart_editor"){
      this.mv_title.set(str(input.title)); this.mv_rows.set(str(input.rows));
      this.mv_first.set("Net");this.mv_second.clear();
    } else if(app==="z2ui5_cl_label_editor"){
      this.mt_elements.array()[0].get().content.set(str(input.buyer));
      this.mt_elements.array()[1].get().content.set(str(input.title));
      this.mt_elements.array().slice(2).forEach(item=>item.get().content.set(str(input.number)));
    } else if(app==="z2ui5_cl_docx_editor"){
      for(const field of this.mt_fields.array()){
        const row=field.get(),name=row.name.get();
        if(name==="CUSTOMER") row.value.set(str(input.buyer));
        if(name==="ORDER_ID") row.value.set(str(input.number));
      }
      this.mv_customer.set(str(input.buyer));this.mv_rows.set(str(input.rows));this.mv_note.set(str(input.note));
    } else if(app==="z2ui5_cl_einv_viewer" && /^[0-9A-F]+$/.test(input.xml)){
      this.raw.set(input.xml);
    }
  };
  // Only projects explicitly opened by Studio are eligible for a return transfer.
  if(input.project && typeof input.project.name==="string"){
    const main=proto.z2ui5_if_app$main;
    let current;
    proto.z2ui5_if_app$main=async function(...args){
      const response=await main.apply(this,args);
      current=this;
      return response;
    };
    const back=document.createElement("button");
    back.textContent="Return snapshot to Studio";
    back.title="Use Preview first. Returns the most recently processed fields.";
    back.style.cssText="position:fixed;bottom:10px;right:14px;z-index:10000;background:#173f4c;color:white;border:1px solid white;padding:9px 14px;border-radius:20px;cursor:pointer";
    const rendered=document.createElement('button');
    rendered.textContent='Return with rendered file';
    rendered.title='Use Preview first. Transfers the last processed output in this tab only.';
    rendered.style.cssText=back.style.cssText;
    rendered.style.bottom='56px';
    rendered.onclick=()=>send(true);
    back.onclick=()=>send(false);
    function send(include){
      if(!current)return;
      const snapshot={};
      for(const field of ["name","language","source","values","customer","number","company","address","note","rows","title","first","second","kind","color","width","height","dpm","status","header","buyer","due","seller","link","logo"]){
        const value=current["mv_"+field]?.get();
        if(typeof value==="string")snapshot[field]=value;
      }
      if(current.mt_elements)snapshot.elements=current.mt_elements.array().map(row=>{
        const item=row.get();return ["kind","x","y","size","content"].map(k=>item[k].get());
      });
      if(current.mt_fields)snapshot.fields=current.mt_fields.array().map(row=>[row.get().name.get(),row.get().value.get()]);
      const data=JSON.stringify({project:input.project,app,snapshot,until:Date.now()+60000});
      let file;
      if(include){
        const body=current.mv_svg?.get();
        if(typeof body!=='string'||!body||current.mv_type?.get()==='Error'){
          rendered.textContent='Preview first, then retry';return;
        }
        if(body.length>3000000){rendered.textContent='Too large — export here';return}
        file=JSON.stringify({app,name:'chart.svg',body,until:Date.now()+60000});
      }
      if(data.length>180000){back.textContent="Too large — export here";return}
      try{
        sessionStorage.removeItem("adoc.native");
        if(file)sessionStorage.setItem("adoc.native",file);
        sessionStorage.setItem("adoc.return",data);
      }catch{back.textContent="Storage unavailable";return}
      location.assign("/app-document-studio/projects.html");
    };
    return () => document.documentElement.append(back,rendered);
  }
}
