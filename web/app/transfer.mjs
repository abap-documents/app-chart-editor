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
}
