/* Convert the two original, pose-authored actors to self-contained Rigby2D work files.
   Usage: NODE_PATH=<Playwright modules> RIGBY_HOME=<Rigby2D checkout> node export_rigs.cjs
   The frame sampling matches bake.cjs. Each piece gets an anatomical pivot and rotation
   in a parented rig. Local mesh keys preserve the residual bending and squash. */
"use strict";
const path=require("node:path"), fs=require("node:fs/promises");
const {pathToFileURL}=require("node:url");
const {chromium}=require("playwright");
const trial=path.resolve(__dirname,"../../output/tata_motion_trial");
const sdk=process.env.RIGBY_HOME || process.argv[2];
if(!sdk) throw new Error("Set RIGBY_HOME to the Rigby2D installation");
const sdkModule=name=>import(pathToFileURL(path.resolve(sdk,"src",name)).href);

// World frames come from two UV landmarks (pivot and tip) on the painted mesh.
// Parent links are independent of draw order. A rotation of the body moves its children.
const dog={
  order:["hind_far","front_far","tail","hind","front","body","ear_far","head","ear"],
  bones:[
    ["body",null,[.37,.67,.58,.29]],["head","body",[.48,.79,.56,.22]],
    ["tail","body",[.70,.88,.17,.19]],["ear","head",[.82,.72,.13,.24]],
    ["ear_far","head",[.24,.91,.68,.13]],
    ...[["hind_far",.42],["front_far",.40],["hind",.37],["front",.39]].map(([id,u])=>[id,"body",[u,.04,u,.91]])
  ],
  slot:(id)=>id.startsWith("head")?"head":id
};
const bird={
  order:["foot_far","foot_near","tail","back","crest","body","wing"],
  bones:[
    ["body",null,[.49,.97,.51,.20]],["tail","body",[.94,.68,.08,.40]],
    ["back","body",[.66,.2,.15,.85]],["crest","body",[.45,.96,.21,.13]],
    ["wing","body",{
      wing:[.76,.18,.21,.88],blade:[.10,.28,.85,.28]
    }],
    ["foot_near","body",[.38,.05,.52,.94]],
    ["foot_far","body",{foot:[.48,.07,.58,.91],tuck:[.44,.07,.63,.89]}]
  ],
  slot:(id,i)=>i===0?"foot_far":i===1?"foot_near":({shout:"body",core:"body",blade:"wing"})[id]||id
};
const round=v=>Math.round(v*1e5)/1e5;
function locateUV(mesh,u,v) {
  for(let k=0;k<mesh.tris.length;k+=3) {
    const [a,b,c]=mesh.tris.slice(k,k+3).map(i=>2*i), uv=mesh.uv, p=mesh.xy;
    const e=uv[b]-uv[a],f=uv[b+1]-uv[a+1],g=uv[c]-uv[a],h=uv[c+1]-uv[a+1],den=e*h-f*g;
    const bu=((u-uv[a])*h-(v-uv[a+1])*g)/den,cv=(e*(v-uv[a+1])-f*(u-uv[a]))/den;
    if(bu<-.00001||cv<-.00001||bu+cv>1.00001) continue;
    return [0,1].map(j=>p[a+j]+bu*(p[b+j]-p[a+j])+cv*(p[c+j]-p[a+j]));
  }
  throw new Error("Outside mesh UV "+mesh.id);
}
function cleanMesh(mesh) {
  // Rigby uses the ordered perimeter as the first hull vertices.
  const ids=Array.from({length:mesh.uv.length/2},(_,i)=>i);
  function rank(i) {
    const [u,v]=mesh.uv.slice(i*2,i*2+2);
    if(v===0)return u; if(u===1)return 1+v; if(v===1)return 3-u; if(u===0)return 4-v;
    return 5+i;
  }
  ids.sort((i,j)=>rank(i)-rank(j));
  const invert=new Map(ids.map((v,i)=>[v,i]));
  return {
    ...mesh,hull:ids.filter(i=>rank(i)<=4).length,
    uv:ids.flatMap(i=>mesh.uv.slice(i*2,i*2+2)),xy:ids.flatMap(i=>[mesh.xy[i*2]-210,280-mesh.xy[i*2+1]]),
    tris:mesh.tris.map(i=>invert.get(i))
  };
}
function compress(timeline,threshold) {
  // Retain all visible changes whose deviation from a straight segment crosses the bound.
  // Redundant sampled keys on linear or stationary intervals disappear from the editor.
  if(timeline.length<=2)return timeline;
  const keep=new Set([0,timeline.length-1]);
  function divide(lo,hi){
    const a=timeline[lo],b=timeline[hi];let err=threshold,at=-1;
    for(let k=lo+1;k<hi;k++){
      const p=timeline[k],t=(p.time-a.time)/(b.time-a.time);
      const d=Math.max(...p.values.map((v,j)=>Math.abs(v-(a.values[j]+(b.values[j]-a.values[j])*t))));
      if(d>err){err=d;at=k;}
    }
    if(at>=0){keep.add(at);divide(lo,at);divide(at,hi);}
  }
  divide(0,timeline.length-1);
  return timeline.filter((_,i)=>keep.has(i));
}
async function capture(page,id,n) {
  await page.goto("http://trial.test/");
  await page.addScriptTag({url:"mesh.js"});await page.addScriptTag({url:id+"/actor.js"});
  return page.evaluate(async({id,n})=>{
    const a=window.TRIAL_ACTORS[id],ctx=document.createElement("canvas").getContext("2d");
    await a.load();
    return {title:a.title,seconds:a.seconds,beats:a.beats,frames:Array.from({length:n},(_,f)=>
      TrialMesh.capture(a,f/(n-1),ctx).filter(m=>m.alpha>0).map(m=>({
        id:decodeURIComponent(new URL(m.image.src).pathname.split("/").pop()).replace(/\.png$/,""),
        xy:m.points,uv:m.uv,tris:m.triangles,alpha:m.alpha,width:m.image.width,height:m.image.height
      })))};
  },{id,n});
}
async function exportRig(id,source,dest) {
  const {Skeleton,makeBone,makeSlot}=await sdkModule("core/model.js");
  const {transform,toAffine}=await sdkModule("core/math.js");
  const {Animation,makeKey}=await sdkModule("core/animation.js");
  const {zip}=await sdkModule("editor/zip.js");
  const cfg=id==="dog"?dog:bird,doc=new Skeleton(),anim=new Animation("Attack",source.seconds);
  doc.name=source.title;doc.workspace="game";doc.settings={width:420,height:360,fps:30,background:null,frame:{x:0,y:100,scale:1}};doc.settingsInFile=true;
  anim.markers=source.beats.map(b=>({time:b.t*source.seconds,name:b.label}));doc.animations=[anim];
  const frames=source.frames.map(rows=>rows.map((draw,i)=>({...cleanMesh(draw),slot:cfg.slot(draw.id,i)})));
  const bones=new Map(),slots=new Map(),attach=new Map(),parts=new Map();
  for(const row of cfg.bones){
    const [name,parent]=row;
    bones.set(name,doc.bones.length);doc.bones.push(makeBone(name,parent?bones.get(parent):0,transform(),0));
  }
  for(const name of cfg.order){slots.set(name,doc.slots.length);doc.slots.push(makeSlot(name,bones.get(name),null));}
  const boneData=cfg.bones.map(()=>[]),meshData=new Map(),previousAtt=new Map();
  const stash=(name,att)=>name+"/"+att;
  for(const [f,draws] of frames.entries()){
    const time=f/(frames.length-1)*source.seconds;
    if(draws.map(m=>m.slot).join(" ")!==cfg.order.join(" ")) throw new Error("Unexpected layer order at "+id+" "+f);
    const world=new Map();
    cfg.bones.forEach(([name,parent,binding],index)=>{
      const mesh=draws.find(m=>m.slot===name), coords=Array.isArray(binding)?binding:binding[mesh.id];
      const p=locateUV(mesh,...coords.slice(0,2)),q=locateUV(mesh,...coords.slice(2));
      const angle=Math.atan2(q[1]-p[1],q[0]-p[0])*180/Math.PI;
      const w=toAffine(transform(p[0],p[1],angle)),local=(parent?world.get(parent).inverse().mul(w):w).decompose();
      world.set(name,w);
      const bone=doc.bones[bones.get(name)];
      if(f===0){bone.setup=local;bone.length=Math.hypot(q[0]-p[0],q[1]-p[1]);}
      const prior=boneData[index].at(-1)?.values[2]||0;
      let rot=local.rotation-bone.setup.rotation;
      while(rot-prior>180)rot-=360;while(rot-prior<-180)rot+=360;
      boneData[index].push({time,values:[local.x-bone.setup.x,local.y-bone.setup.y,rot]});
    });
    for(const m of draws){
      const slot=doc.slots[slots.get(m.slot)],key=stash(m.slot,m.id),inv=world.get(m.slot).inverse();
      const vertices=[];
      for(let i=0;i<m.xy.length;i+=2)vertices.push(...inv.apply(m.xy.slice(i,i+2)));
      if(!attach.has(key)){
        const att={type:"mesh",name:m.id,image:m.id,width:m.width,height:m.height,uvs:m.uv,vertices:vertices.map(round),triangles:m.tris,hull:m.hull,color:[1,1,1,1]};
        attach.set(key,att);slot.attachments.push(att);meshData.set(key,[]);
      }
      if(!parts.has(m.id))parts.set(m.id,m);
      if(f===0)slot.attachment=m.id;
      if(previousAtt.get(m.slot)!==m.id){
        anim.slotTimelineMut(slots.get(m.slot)).attachment.push(makeKey(time,m.id,"stepped"));previousAtt.set(m.slot,m.id);
      }
      if(m.alpha!==1)throw new Error("New blend needs alpha timeline: "+key);
      const base=attach.get(key);meshData.get(key).push({time,values:vertices.map((v,i)=>v-base.vertices[i])});
    }
  }
  for(const [n,data] of boneData.entries()){
    const bone=n+1,channel=anim.boneTimelineMut(bone);
    const keyChannel=(name,fn)=>{
      const list=data.map(p=>({time:p.time,values:fn(p.values)}));
      if(!list.some(k=>k.values.some(v=>Math.abs(v)>.00001)))return;
      channel[name]=compress(list,.00002).map(p=>makeKey(p.time,name==="rotate"?round(p.values[0]):p.values.map(round)));
    };
    keyChannel("translate",v=>v.slice(0,2));keyChannel("rotate",v=>v.slice(2));
  }
  for(const [key,list] of meshData){
    if(!list.some(p=>p.values.some(v=>Math.abs(v)>.0001)))continue;
    const [slotName,attachment]=key.split("/");
    anim.deform.push({skin:null,slot:slots.get(slotName),attachment,keys:compress(list,.00002).map(p=>makeKey(p.time,{offset:0,vertices:p.values.map(round)}))});
  }
  anim.prune();
  doc.images=[...parts.values()].map(m=>({name:m.id,path:null,width:m.width,height:m.height}));
  if(doc.validate())throw Error(doc.validate());
  const entries=[{path:"project.json",bytes:new TextEncoder().encode(JSON.stringify(doc.toObject()))}];
  for(const m of parts.values())entries.push({path:"images/"+m.id+".png",bytes:await fs.readFile(path.join(trial,id,m.id+".png"))});
  const bytes=zip(entries,new Date(2026,0,1)); await fs.writeFile(dest,bytes);
  return {cfg,frames};
}
async function verify(page,dest,id,original) {
  const {loadProject}=await sdkModule("mcp/tools.js"),{Pose}=await sdkModule("core/pose.js");
  const work=await loadProject(dest), doc=work.doc,clip=doc.animations[0],pose=new Pose(doc);
  let worst=0,vertices=0;
  for(const [f,draws] of original.frames.entries()){
    pose.reset(doc);pose.apply(doc,clip,f/(original.frames.length-1)*clip.duration,1);pose.updateWorld(doc);
    for(const [i,m] of draws.entries()){
      const att=pose.slotAttachment(doc,i);
      if(!att||att.name!==m.id)throw Error("Slot mismatch "+i+" at "+f);
      if(att.uvs.some((v,j)=>v!==m.uv[j])||att.triangles.some((v,j)=>v!==m.tris[j]))throw Error("UV/triangle topology changed");
      const xy=pose.worldVertices(doc,i,att);
      for(let j=0;j<xy.length;j+=2){worst=Math.max(worst,Math.hypot(xy[j]-m.xy[j],xy[j+1]-m.xy[j+1]));vertices++;}
    }
  }
  if(worst>.002)throw Error("Vertex reconstruction exceeded 0.002px at "+worst);
  // Exercise the browser editor's actual file-opening and embedded PNG decoder paths.
  await page.route("http://sdk.test/**",async route=>{
    const rel=decodeURIComponent(new URL(route.request().url()).pathname).slice(1);
    if(!rel)return route.fulfill({contentType:"text/html",body:"<!doctype html>"});
    const file=rel==="actor.rigby"?dest:path.resolve(sdk,"src",rel);
    if(rel!=="actor.rigby"&&!file.startsWith(path.resolve(sdk,"src")+path.sep))return route.abort();
    await route.fulfill({path:file,contentType:rel.endsWith(".js")?"text/javascript":"application/octet-stream"});
  });
  await page.goto("http://sdk.test/");
  const gui=await page.evaluate(async()=>{
    const {openProject}=await import("/editor/io.js"),{Pose}=await import("/core/pose.js");
    const images=new Map(),{doc,warnings}=await openProject("actor.rigby",{readFile:async name=>new Uint8Array(await(await fetch(name)).arrayBuffer())},{clear:()=>images.clear(),insert:(k,v)=>images.set(k,v)});
    const {WebGLRenderer}=await import("/webgl/renderer.js");
    const canvas=document.createElement("canvas");
    canvas.width=doc.settings.width;canvas.height=doc.settings.height;document.body.append(canvas);
    const gl=canvas.getContext("webgl",{alpha:true,preserveDrawingBuffer:true});
    if(!gl)throw Error("Rigby2D needs WebGL for the rendered verification");
    const renderer=new WebGLRenderer(gl),lookup=renderer.imageTextures(images);
    const pose=new Pose(doc),clip=doc.animations[0],areas=[],signatures=new Set();
    let smallest=Infinity;
    for(const t of [0,.16,.34,.53,.78,1]){
      pose.reset(doc);pose.apply(doc,clip,t*clip.duration,1);pose.updateWorld(doc);
      const mesh=pose.quads(doc);
      if(!mesh.every(m=>images.has(m.image)))throw Error("Unloaded image");
      const p=mesh.flatMap(m=>m.positions);areas.push(p.map(v=>v.map(c=>Math.round(c))).flat().join(","));
      gl.viewport(0,0,canvas.width,canvas.height);gl.clearColor(0,0,0,0);gl.clear(gl.COLOR_BUFFER_BIT);
      renderer.begin(canvas.width,canvas.height,{x:0,y:100,zoom:1});renderer.drawSkeleton(doc,pose,lookup);renderer.end();
      const pixels=new Uint8Array(canvas.width*canvas.height*4);
      gl.readPixels(0,0,canvas.width,canvas.height,gl.RGBA,gl.UNSIGNED_BYTE,pixels);
      let count=0,signature=2166136261;
      for(let i=3;i<pixels.length;i+=4)if(pixels[i]>24){
        const px=(i>>>2)%canvas.width,py=Math.floor((i>>>2)/canvas.width);
        if(px===0||py===0||px===canvas.width-1||py===canvas.height-1)throw Error("Clipped Rigby2D output");
        count++;signature=Math.imul(signature^(i+pixels[i-3]+256*pixels[i-1]),16777619);
      }
      smallest=Math.min(smallest,count);signatures.add(signature);
    }
    return {warnings,images:images.size,differentPoses:new Set(areas).size,bones:doc.bones.length,
      slots:doc.slots.length,smallestVisibleArea:smallest,renderedPoseCount:signatures.size};
  });
  if(gui.warnings.length||gui.differentPoses<4||gui.images!==doc.images.length||gui.smallestVisibleArea<500||gui.renderedPoseCount<4)throw Error(JSON.stringify(gui));
  console.log(id,{...gui,frames:original.frames.length,vertices,worstPixels:worst,deformTracks:clip.deform.length,attachmentVariants:doc.images.length});
}
(async()=>{
  const browser=await chromium.launch({executablePath:process.env.CHROME_PATH||undefined,
    args:["--use-gl=angle","--use-angle=swiftshader","--enable-unsafe-swiftshader"]});
  try{
    for(const id of ["dog","bird"]){
      const page=await browser.newPage();await page.route("http://trial.test/**",async r=>{
        const rel=decodeURIComponent(new URL(r.request().url()).pathname).slice(1);
        if(!rel)return r.fulfill({contentType:"text/html",body:"<!doctype html>"});
        const file=path.resolve(trial,rel);
        if(!file.startsWith(trial+path.sep))return r.abort();return r.fulfill({path:file});
      });
      const src=await capture(page,id,id==="dog"?71:27);
      const dest=path.resolve(process.env.RIGBY_TRIAL_OUTPUT||path.join(trial,id),id+".rigby");
      const original=await exportRig(id,src,dest);await verify(page,dest,id,original);await page.close();
    }
  }finally{await browser.close();}
})().catch(e=>{console.error(e);process.exitCode=1});
