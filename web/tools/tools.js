const el=id=>document.getElementById(id);
function svg(tag,attrs,text){
 const node=document.createElementNS("http://www.w3.org/2000/svg",tag);
 for(const [k,v] of Object.entries(attrs))node.setAttribute(k,v);
 if(text!=null)node.textContent=text;
 return node;
}
function draw(){
 const accent=el("theme").value==="Wine"?"#953849":"#176657";
 const kind=el("kind").value,water=kind==="Waterfall",spark=kind==="Sparkline";
 const rows=el("rows").value.trim().split(/\r?\n/).map(s=>s.split(";"));
 el("view").replaceChildren();
 const bad=rows.length>100||rows.some(r=>r.length!==2||!r[0]||!r[1].trim()||!Number.isFinite(+r[1])||Math.abs(+r[1])>1e12);
 el("open").disabled=el("save").disabled=bad;
 if(bad){el("kpi").textContent="Use 1–100 rows of label;number";return}
 let sum=0;
 const pts=rows.map(([t,v])=>{
  const a=water?sum:0;sum+=+v;return {t,v:+v,a,b:a+(+v)};
 });
 el("kpi").textContent="Sum "+sum.toFixed(2)+" · Average "+(sum/pts.length).toFixed(2)+" · Count "+pts.length;
 const max=Math.max(0,...pts.map(p=>p.b)),min=Math.min(0,...pts.map(p=>p.b));
 const f=v=>(v-min)/(max-min||1),width=650;
 const chart=svg("svg",{xmlns:"http://www.w3.org/2000/svg",viewBox:"0 0 900 "+(spark?220:pts.length*36+20),"font-family":"sans-serif"});
 const xy=i=>[20+i*860/Math.max(1,pts.length-1),200-180*f(pts[i].b)];
 if(spark)chart.append(svg("polyline",{points:pts.map((_,i)=>xy(i).join(",")).join(" "),fill:"none",stroke:accent,"stroke-width":3}));
 pts.forEach(({t,v,a,b},i)=>{
  const y=10+i*36,color=v<0?"#a15e11":accent;
  const mark=spark?svg("circle",{cx:xy(i)[0],cy:xy(i)[1],r:6,fill:color}):svg("rect",{x:150+width*f(Math.min(a,b)),y,width:Math.max(1,width*Math.abs(f(b)-f(a))),height:26,fill:color});
  mark.append(svg("title",{},t+" · "+v+(water?" → "+b:"")));
  chart.append(mark);
  if(!spark)chart.append(svg("text",{x:4,y:y+19},t.slice(0,15)),svg("text",{x:812,y:y+19},v));
 });
 el("view").append(chart);
}
el("theme").onchange=el("kind").onchange=el("rows").oninput=draw;draw();
el("save").onclick=()=>{
 const a=document.createElement("a");a.download="chart.svg";
 a.href=URL.createObjectURL(new Blob([new XMLSerializer().serializeToString(el("view").firstChild)],{type:"image/svg+xml"}));
 a.click();setTimeout(()=>URL.revokeObjectURL(a.href),10000);
};
el("open").onclick=()=>{
 sessionStorage.setItem("adoc.transfer.z2ui5_cl_chart_editor",JSON.stringify({title:"Workbook",rows:el("rows").value,until:Date.now()+60000}));
 location.assign("./");
};
el("file").onchange=async e=>{
 // a dialog closed without a file changes nothing, and the same file can be chosen again
 const file=e.target.files[0];if(!file)return;
 e.target.value="";
 try{
  if(file.size>2000000)throw Error();
  let total=0;
  const files=fflate.unzipSync(new Uint8Array(await file.arrayBuffer()),{filter:f=>{
   if(!["xl/sharedStrings.xml","xl/worksheets/sheet1.xml"].includes(f.name))return false;
   total+=f.originalSize;if(total>5000000)throw Error();
   return true;
  }});
  function nodes(name,tag){
   const xml=fflate.strFromU8(files[name]);
   if(/<!DOCTYPE/i.test(xml))throw Error();
   return Array.from(new DOMParser().parseFromString(xml,"application/xml").getElementsByTagNameNS("*",tag));
  }
  // the phonetic guide of a Japanese text is not part of it
  const plain=s=>Array.from(s.getElementsByTagNameNS("*","t")).filter(t=>t.parentNode.localName!=="rPh").map(t=>t.textContent).join("");
  const shared="xl/sharedStrings.xml",strings=files[shared]?nodes(shared,"si").map(plain):[];
  const rows=nodes("xl/worksheets/sheet1.xml","row").flatMap(row=>{
   // a row that only has a format holds no data
   if(!row.textContent&&!row.querySelector("f"))return [];
   // the letters of the reference in full: A1, not AA1
   const cell=col=>Array.from(row.children).find(c=>c.getAttribute("r")?.replace(/\d+$/,"")===col);
   const a=cell("A"),b=cell("B");
   if(!a||!b||row.querySelector("f"))throw Error();
   // a text cell holds the index of its shared string, in column B as well
   const text=c=>c.getAttribute("t")==="s"?strings[+c.textContent]:c.textContent;
   const label=text(a),value=text(b);
   if(!label||/[;\n\r]/.test(label)||value==null||/[;\n\r]/.test(value))throw Error();
   return [label+";"+value];
  });
  el("rows").value=rows.join("\n");draw();
 }catch{el("kpi").textContent="Cannot import. Use simple values in A and B, no formulas, up to 2 MB. Previous data retained."}
};
