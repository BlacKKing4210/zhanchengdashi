// Build the isolated ten-character preview with the official Rigby2D SDK.
// Set ANIMAL_RIG_PYTHON to a Python with PIL and numpy, and make the sharp
// module available to Node when rendering the two redrawn SVG characters.
import fs from 'node:fs/promises';
import path from 'node:path';
import {createHash} from 'node:crypto';
import {execFileSync, spawn} from 'node:child_process';
import {createInterface} from 'node:readline';
import {fileURLToPath, pathToFileURL} from 'node:url';
import {makeActions} from './sample_motions.mjs';
import {loadLayers, packLayers, geometryFor} from './layered_mesh.mjs';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../..');
const sdk = process.argv[2] || process.env.RIGBY_HOME;
if (!sdk) throw Error('Supply the official Rigby2D installation path.');
const moduleAt = name => import(pathToFileURL(path.resolve(sdk, 'src', name)).href);
const {Skeleton, makeBone, makeSlot, makeAttachment} = await moduleAt('core/model.js');
const {transform, toAffine} = await moduleAt('core/math.js');
const {Pose} = await moduleAt('core/pose.js');
const {decodePng, encodePng} = await moduleAt('mcp/png.js');
const {Workspace, loadProject} = await moduleAt('mcp/tools.js');
const {save} = await moduleAt('mcp/edits.js');
const workspace = await Workspace.open([root]);
const partsFirst = process.argv.includes('--parts-first');
const sampleFolder = path.join(root,'output',partsFirst ? 'animal_parts_redraw' : 'animal_parts_sample');
const sourceFolder = path.join(sampleFolder, 'rigs');
const runtimeFolder = path.join(sampleFolder, 'runtime');
const qaFolder = path.join(root, 'temp/qa',partsFirst ? 'animal-parts-first' : 'animal-rig','build');
for (const dir of [sourceFolder, runtimeFolder, qaFolder]) await fs.mkdir(dir, {recursive:true});
const manifest = JSON.parse(await fs.readFile(path.join(root,'tools/animal_rigs/landmarks.json'),'utf8'));
const sample = ['rabbit','mouse','sparrow','frog','chicken','pigeon','hamster','cat','dog','dolphin'];
const selected=process.argv.slice(3).filter(id=>id!=='--parts-first');
const ids = selected.length ? selected : sample;
if (ids.some(id=>!sample.includes(id))) throw Error('This review is limited to the ten approved examples');
if (partsFirst) execFileSync(process.env.ANIMAL_RIG_PYTHON || 'python',
  [path.join(root,'tools/animal_rigs/assemble_parts_first.py'), ...ids], {cwd:root,stdio:'inherit',windowsHide:true});
const cutouts=partsFirst ? [] : ids.filter(id=>!['rabbit','dolphin'].includes(id));
if (cutouts.length) execFileSync(process.env.ANIMAL_RIG_PYTHON || 'python',
  [path.join(root,'tools/animal_rigs/layers.py'), ...cutouts], {cwd:root,stdio:'inherit',windowsHide:true});
const painted=partsFirst ? [] : ids.filter(id=>['rabbit','dolphin'].includes(id));
if (painted.length) execFileSync(process.env.ANIMAL_RIG_PYTHON || 'python',
  [path.join(root,'tools/animal_rigs/sample_art/render.py'), ...painted], {cwd:root,stdio:'inherit',windowsHide:true});
const sha = data => createHash('sha256').update(data).digest('hex');
const server = spawn(process.execPath,[path.resolve(sdk,'src/mcp/server.js'),'--root',root],
  {stdio:['pipe','pipe','inherit'],windowsHide:true});
let serial = 0;
const requests = new Map();
createInterface({input:server.stdout}).on('line', line => {
  const msg = JSON.parse(line), pending = requests.get(msg.id);
  if (!pending) return;
  requests.delete(msg.id);
  if (msg.error) pending.reject(Error(JSON.stringify(msg.error)));
  else pending.resolve(msg.result);
});
server.on('exit', code => {
  for (const pending of requests.values()) pending.reject(Error('Rigby2D closed: '+code));
});
function rpc(method, params) {
  const id = ++serial;
  return new Promise((resolve,reject) => {
    requests.set(id,{resolve,reject});
    server.stdin.write(JSON.stringify({jsonrpc:'2.0',id,method,params})+'\n');
  });
}
async function tool(name, args) {
  const response = await rpc('tools/call',{name,arguments:args});
  if (response.isError) throw Error(name + ': ' + response.content[0].text);
  return response.structuredContent ?? JSON.parse(response.content[0].text);
}
const mix = (a,b,t) => a.map((v,i) => v+(b[i]-v)*t);
function segmentDistance(p,a,b) {
  const dx=b[0]-a[0], dy=b[1]-a[1];
  const t=Math.max(0,Math.min(1,((p[0]-a[0])*dx+(p[1]-a[1])*dy)/(dx*dx+dy*dy || 1)));
  return Math.hypot(p[0]-a[0]-t*dx,p[1]-a[1]-t*dy);
}
function outlineWeight(point, outline, rim=.035, falloff=.19) {
  if (!outline) return 0;
  let inside=false, edge=Infinity;
  for(let k=0,j=outline.length-1;k<outline.length;j=k++) {
    const a=outline[j], b=outline[k];
    edge=Math.min(edge,segmentDistance(point,a,b));
    if ((a[1]>point[1]) !== (b[1]>point[1]) &&
        point[0] < a[0]+(point[1]-a[1])*(b[0]-a[0])/(b[1]-a[1])) inside=!inside;
  }
  // Give triangles that straddle the outside ink a rigid rim as well.
  if (inside || edge<rim) return 1;
  const t=Math.min(1,(edge-rim)/falloff);
  return 1-t*t*(3-2*t);
}
function influences(p, parts) {
  // Broad head weighting keeps the eyes, muzzle and hat together. Narrower
  // tubular fields run down visible limbs and along held props.
  const scores = parts.map(part => {
    let d = segmentDistance(p,part.a,part.b);
    if (part.prop) d = Math.min(d, segmentDistance(p,part.b,part.prop));
    return part.gain / (1+Math.pow(d/part.radius, 2))**3;
  });
  const sum = scores.reduce((a,b)=>a+b,0);
  return scores.map(score=>score/sum);
}
function partsFor(c) {
  const headTop = c.head_top ?? [c.head[0],.07];
  const parts = [
    {name:'body',role:'torso',a:c.body,b:c.head,radius:.22,gain:1.2},
    {name:'head',role:'head',a:c.head,b:headTop,radius:.30,gain:2.6,keepout:c.head_keepout},
  ];
  for (const name of ['arm','other_arm','leg','other_leg','tail','tentacle']) {
    if (!c[name]) continue;
    const limb = c[name];
    const role = name.includes('leg') ? 'leg' : name === 'tail' || name === 'tentacle' ? 'tail' : 'arm';
    parts.push({name,role,side:name.startsWith('other') ? 'r' : 'l',
      a:limb.slice(0,2),b:limb.slice(2,4),radius:role==='arm' ? .102 : .105,gain:2.5,
      prop:name==='arm'?c.prop_tip:name==='other_arm'?c.other_prop_tip:null,
      outline:name==='arm'?c.prop_outline:name==='other_arm'?c.other_prop_outline:null});
  }
  return parts;
}
function cropImage(full,bbox) {
  const [x,y,w,h] = bbox, data = new Uint8Array(w*h*4);
  for (let row=0;row<h;row++) {
    const start = ((y+row)*full.width+x)*4;
    data.set(full.data.subarray(start,start+w*4),row*w*4);
  }
  return {width:w,height:h,data};
}
function autoRigArtwork(image,parts) {
  // Split the flattened illustration by its manually located anatomy for
  // AutoRig. The final binding uses continuous weights across these boundaries.
  const init = new Skeleton(), entries = new Map();
  const layers = parts.map(()=>new Uint8Array(image.data.length));
  const {width:w,height:h} = image;
  for (let y=0;y<h;y++) for (let x=0;x<w;x++) {
    const offset=(y*w+x)*4;
    if (!image.data[offset+3]) continue;
    const s=influences([(x+.5)/w,(y+.5)/h],parts);
    // Seed fitting with overlapping anatomical masks. In a head-dominant
    // silhouette the torso can be fully occluded, but still moves the head.
    const strongest=Math.max(...s);
    for (const [i,score] of s.entries()) {
      if (score >= strongest*.38) layers[i].set(image.data.subarray(offset,offset+4),offset);
    }
  }
  for (const [i,part] of parts.entries()) {
    // Tangled or completely occluded tips must be removed in the markup.
    if (!layers[i].some((v,k)=>k%4===3 && v)) throw Error('Invisible limb: '+part.name);
    const name=part.name;
    init.images.push({name,path:null,width:w,height:h});
    entries.set('images/'+name+'.png',encodePng({width:w,height:h,data:layers[i]}));
    init.slots.push(makeSlot(name,0,makeAttachment(name,name,transform(w/2,h/2),w,h)));
  }
  return {doc:init,entries};
}
function bindPortrait(work, image, parts, report, layers) {
  const {width:w,height:h}=image, {doc}=work;
  const world=([u,v])=>[u*w,(1-v)*h];
  const frames=new Map([['root',[[0,0],[1,0]]]]);
  const chains={};
  for (const part of parts) {
    const row=report.parts.find(x=>x.name===part.name);
    const chain=part.name==='body'?['hip','chest']:row.bones ?? [row.bone];
    chains[part.name]=chain;
    chain.forEach((name,i)=>frames.set(name,[world(mix(part.a,part.b,i/chain.length)),world(mix(part.a,part.b,(i+1)/chain.length))]));
  }
  const matrices=[], indices=new Map();
  for (const [i,bone] of doc.bones.entries()) {
    const [a,b]=frames.get(bone.name);
    const angle=Math.atan2(b[1]-a[1],b[0]-a[0])*180/Math.PI;
    const matrix=toAffine(transform(...a,angle));
    bone.setup=(i ? matrices[bone.parent].inverse().mul(matrix) : matrix).decompose();
    bone.length=i ? Math.hypot(b[0]-a[0],b[1]-a[1]) : 0;
    matrices.push(matrix);
    indices.set(bone.name,i);
  }
  // A close grip along the cheek needs finer coverage than an open stance.
  // Once a painted prop has its own slot, its hand may move independently of
  // the face or coat behind it. Apply the rigid prop mask on a shared mesh
  // only for artwork that was deliberately kept in the base layer.
  const baseLayer=layers.find(layer=>layer.base);
  const baseParts = parts.map(part => partsFirst || (part.outline && layers.some(layer => !layer.base && layer.bind === part.name))
    ? {...part, prop:null, outline:null} : part);
  // A uniformly bound painted torso needs just two textured triangles.
  // Preserve the finer grid for the earlier, deformable sample.
  const n=partsFirst ? 1 : parts[1].keepout ? 24 : 12, grid=[], uvs=[], weights=[], triangles=[];
  // Rigby lists the boundary first, followed by interior vertices.
  for(let i=0;i<=n;i++) grid.push([i,0]);
  for(let j=1;j<=n;j++) grid.push([n,j]);
  for(let i=n-1;i>=0;i--) grid.push([i,n]);
  for(let j=n-1;j>0;j--) grid.push([0,j]);
  const hull=grid.length, byCell=new Map();
  for(let j=1;j<n;j++) for(let i=1;i<n;i++) grid.push([i,j]);
  grid.forEach(([x,y],k)=>byCell.set(y*(n+1)+x,k));
  for(const [x,y] of grid) {
    const p=[x/n,y/n], point=world(p), links=[];
    uvs.push(...p);
    if(partsFirst){
      // This drawing is the isolated shirt/torso. Keep its ink rigid on the
      // chest while the hip, chest and each separate limb articulate normally.
      const bone=indices.get('chest'), [vx,vy]=matrices[bone].inverse().apply(point);
      weights.push([{bone,x:vx,y:vy,weight:1}]);
      continue;
    }
    const scores=influences(p,baseParts);
    for(const [i,part] of parts.entries()) {
      const chain=chains[part.name];
      const dx=part.b[0]-part.a[0],dy=part.b[1]-part.a[1];
      const along=Math.max(0,Math.min(1,((p[0]-part.a[0])*dx+(p[1]-part.a[1])*dy)/(dx*dx+dy*dy || 1)));
      const at=Math.max(0,Math.min(chain.length-1,along*chain.length-.5));
      for (const [j,name] of chain.entries()) {
        const weight=scores[i]*Math.max(0,1-Math.abs(at-j));
        if(weight>0) links.push({bone:indices.get(name),weight});
      }
    }
    for (const part of baseParts.filter(p=>p.outline)) {
      const mask=parts[1].keepout ? outlineWeight(p,part.outline,0,.055) : outlineWeight(p,part.outline);
      if (mask<=0) continue;
      for (const link of links) link.weight*=1-mask;
      const hand=indices.get(chains[part.name].at(-1));
      const existing=links.find(link=>link.bone===hand);
      if (existing) existing.weight+=mask;
      else links.push({bone:hand,weight:mask});
    }
    // A leaf touching the cheek must stay on the prop bone at their seam.
    const propCore=baseParts.reduce((best,part)=>Math.max(best,outlineWeight(p,part.outline,0,.018)),0);
    const faceMask=partsFirst ? 0 : outlineWeight(p,parts[1].keepout,.014,.055)*(1-propCore);
    if(faceMask>0) {
      for(const link of links) link.weight*=1-faceMask;
      const head=indices.get('head'), existing=links.find(link=>link.bone===head);
      if(existing) existing.weight+=faceMask;
      else links.push({bone:head,weight:faceMask});
    }
    const best=links.filter(link=>link.weight>0).sort((a,b)=>b.weight-a.weight).slice(0,4);
    const total=best.reduce((s,l)=>s+l.weight,0);
    weights.push(best.map(({bone,weight})=>{
      const [x,y]=matrices[bone].inverse().apply(point);
      return {bone,x,y,weight:weight/total};
    }));
  }
  const basePixels=baseLayer.image.data;
  function visibleCell(x,y) {
    // Include a one-texel fringe for bilinear filtering. Empty canvas has no
    // visible silhouette and must not constrain a character's range of motion.
    for(let v=Math.max(0,Math.floor(y*h/n)-1);v<Math.min(h,Math.ceil((y+1)*h/n)+1);v++)
      for(let u=Math.max(0,Math.floor(x*w/n)-1);u<Math.min(w,Math.ceil((x+1)*w/n)+1);u++)
        if(basePixels[(v*w+u)*4+3]) return true;
    return false;
  }
  for(let y=0;y<n;y++) for(let x=0;x<n;x++) {
    if (!visibleCell(x,y)) continue;
    const i=y*(n+1)+x;
    triangles.push(...[i,i+1,i+n+2,i,i+n+2,i+n+1].map(k=>byCell.get(k)));
  }
  const mesh={name:'portrait',image:'portrait',type:'mesh',width:w,height:h,hull,uvs,weights,triangles};
  mesh.name = baseLayer.name;
  mesh.image = mesh.name;
  doc.slots=[];
  doc.images=[];
  work.entries=new Map();
  // Joint order follows the existing skeleton. Separately, slot order follows
  // the painting: a weapon may be drawn behind the fingers that hold it.
  const slotJoint = new Map();
  const pending=layers.filter(row=>row.axis);
  while (pending.length) {
    const next=pending.findIndex(layer=>indices.has(chains[layer.bind]?.at(-1) ?? layer.bind));
    if (next<0) throw Error('Unresolvable joint parents: '+pending.map(row=>row.name+'->'+row.bind).join(', '));
    const [layer]=pending.splice(next,1);
    const parent = indices.get(chains[layer.bind]?.at(-1) ?? layer.bind);
    if (parent === undefined) throw Error('Missing joint parent for ' + layer.name + ': ' + layer.bind);
    const existing = indices.has(layer.name) || !!chains[layer.name];
    const jointName = existing ? layer.name + '_tip' : layer.name;
    if (indices.has(jointName)) throw Error('Duplicate part bone ' + jointName);
    const a = world(layer.axis.slice(0,2)), b = world(layer.axis.slice(2,4));
    const angle = Math.atan2(b[1]-a[1],b[0]-a[0])*180/Math.PI;
    const matrix = toAffine(transform(...a, angle));
    indices.set(jointName, doc.bones.length);
    doc.bones.push(makeBone(jointName,parent,matrices[parent].inverse().mul(matrix).decompose(),Math.hypot(b[0]-a[0],b[1]-a[1])));
    matrices.push(matrix);
    chains[jointName]=[jointName];
    slotJoint.set(layer.name,jointName);
  }
  for (const layer of layers) {
    const {name, rect:[left,top,width,height]} = layer;
    doc.images.push({name,path:null,width,height});
    work.entries.set('images/'+name+'.png',encodePng(layer.image));
    if (layer.base) {
      doc.slots.push(makeSlot(mesh.name,0,mesh));
      continue;
    }
    const wrist = layers.find(row => /^hand_[lr]$/.test(row.name) && row.bind === layer.bind);
    const held = ['carrot','staff','shield','shovel','bone_club'].includes(name);
    const joint = layer.axis ? slotJoint.get(name) : (held && wrist ? wrist.name : layer.bind);
    const bone = indices.get(chains[joint]?.at(-1) ?? joint);
    if (bone === undefined) throw Error('Missing attachment joint for ' + name + ': ' + joint);
    const center=toAffine(transform(left+width/2,h-top-height/2));
    const offset=matrices[bone].inverse().mul(center).decompose();
    doc.slots.push(makeSlot(name,bone,makeAttachment(name,name,offset,width,height)));
  }
  return {chains,mesh};
}

async function build(id) {
  const source=manifest.animals[id];
  const c=id==='mouse' ? {...source,arm:[.37,.69,.275,.755]} : source;
  if (!c) throw Error('Unknown supplied portrait: '+id);
  const bytes=await fs.readFile(path.join(root,c.source.replace('res://','')));
  if (sha(bytes)!==c.source_sha256) throw Error('Portrait changed; recheck landmarks for '+id);
  const full=decodePng(bytes), image=cropImage(full,c.visible_bbox_px), parts=partsFor(c);
  const target=path.join(sourceFolder,id+'.rigby'), scratch=path.join(qaFolder,id+'.rigby');
  const relative=path.relative(root,scratch);
  const initial=autoRigArtwork(image,parts);
  await save(workspace,{...initial,file:scratch,format:'rigby'},{});
  const roles=Object.fromEntries(parts.map(p=>[p.name,p.role]));
  const sides=Object.fromEntries(parts.filter(p=>p.side).map(p=>[p.name,p.side]));
  const detected=await tool('detect_parts',{path:relative,roles,sides});
  const auto=await tool('autorig',{path:relative,roles,sides,meshes:'deforming',ik:false});
  const work=await loadProject(scratch);
  work.doc.name=c.name;
  const layers=await loadLayers(path.join(qaFolder,'../layers'),id,image,decodePng,cropImage);
  const baseIndex=layers.findIndex(layer=>layer.base);
  const {chains,mesh}=bindPortrait(work,image,parts,auto,layers);
  const atlas=packLayers(layers);
  await save(workspace,work,{});
  const operations=makeActions(c,chains,image.height,work.doc.bones).flat();
  let signature;
  if (partsFirst) {
    const {makeSignature} = await import('./signature_actions.mjs');
    signature=await makeSignature(id,chains,image.height,work.doc.bones);
    operations.push(...signature.operations);
  }
  // Large palms, abutting weapons and folded wings leave little room for
  // rotation. Keep full motion on every clip that passes the triangle test.
  const amplitudes={};
  for (let attempt=0; ; attempt++) {
    const independent = new Set(layers.filter(layer=>layer.axis).map(layer=>work.doc.bones[work.doc.slots.find(slot=>slot.name===layer.name).bone].name));
    const edits=operations.map(op=>op.channel==='rotate' && !independent.has(op.bone) ?
      {...op,value:op.value*(amplitudes[op.animation] ?? 1)} : op);
    await tool('batch_edit',{path:relative,operations:edits});
    const modified=(await loadProject(scratch)).doc;
    const pose=new Pose(modified), weak=[];
    for (const clip of modified.animations) {
      const n=Math.ceil(clip.duration*48);
      for(let i=0;i<=n;i++) {
        pose.reset(modified); pose.apply(modified,clip,clip.duration*i/n,1); pose.updateWorld(modified);
        if(triangleRatio(pose.quads(modified)[baseIndex],mesh,image)<.25) {
          weak.push(clip.name); break;
        }
      }
    }
    if(!weak.length) break;
    if(attempt>=10) throw Error(id+' unstable: '+weak.join(', '));
    for(const name of weak) amplitudes[name]=(amplitudes[name] ?? 1)*.82;
    await save(workspace,work,{});
  }
  const valid=await tool('validate_project',{path:relative});
  if (!valid.valid) throw Error(id+' invalid: '+JSON.stringify(valid));
  const rig=await tool('describe_rig',{path:relative});
  const audit=await tool('lint_animations',{path:relative});
  const {doc}=await loadProject(scratch);
  const pose=new Pose(doc), actions={};
  pose.updateWorld(doc);
  const geometry=geometryFor(pose.quads(doc),layers,atlas);
  let minRatio=1;
  for (const clip of doc.animations) {
    const beats=await tool('sample_pose',{path:relative,animation:clip.name,time:clip.duration*.45});
    if (!beats.bones?.length) throw Error('Pose has no bones: '+id);
    const intervals=Math.max(1,Math.ceil(clip.duration*(clip.name==='signature' ? 48 : 24)));
    const data=Buffer.alloc((intervals+1)*geometry.uv.length*2);
    for(let i=0;i<=intervals;i++) {
      pose.reset(doc); pose.apply(doc,clip,clip.duration*i/intervals,1); pose.updateWorld(doc);
      const quads=pose.quads(doc);
      let offset=2*i*geometry.uv.length;
      for (const q of quads) for(const [x,y] of q.positions) {
        data.writeInt16LE(Math.round(x*16),offset);
        data.writeInt16LE(Math.round((image.height-y)*16),offset+2);
        offset+=4;
      }
      minRatio=Math.min(minRatio,triangleRatio(quads[baseIndex],mesh,image));
    }
    actions[clip.name]={duration:clip.duration,intervals,vertices:data.toString('base64')};
  }
  if(minRatio<=0) throw Error(id+' mesh folded during pose: '+minRatio);
  const payload={texture:c.source,source_size:[full.width,full.height],bounds:c.visible_bbox_px,
    atlas_texture:'res://assets/animal_rigs/'+id+'.png',...geometry,actions};
  if(signature) payload.signature=signature.label;
  await fs.writeFile(path.join(runtimeFolder,id+'.png'),encodePng(atlas));
  await fs.writeFile(path.join(runtimeFolder,id+'.json'),JSON.stringify(payload)+'\n');
  await fs.rename(scratch,target);
  const result={id,bones:doc.bones.length,autorig_seed_parts:detected.parts.length,
    parts:doc.slots.length,images:doc.images.length,slot_names:doc.slots.map(s=>s.name),actions:Object.keys(actions),
    valid:valid.valid,lint:audit.count,amplitudes,minTriangleAreaRatio:+minRatio.toFixed(3),
    rigBones:rig.bones.map(b=>b.name),artSHA256:c.source_sha256};
  await fs.writeFile(path.join(qaFolder,id+'.json'),JSON.stringify(result,null,2));
  console.log(id,result.bones,'bones',result.actions.length,'clips',result.minTriangleAreaRatio);
}
function triangleRatio(quad, mesh, image) {
  let smallest=Infinity;
  const cellsPerSide = mesh.hull / 4;
  const ratio=cellsPerSide*cellsPerSide/(image.width*image.height);
  for(let k=0;k<mesh.triangles.length;k+=3) {
    const a=quad.positions[mesh.triangles[k]], b=quad.positions[mesh.triangles[k+1]], d=quad.positions[mesh.triangles[k+2]];
    smallest=Math.min(smallest,((d[0]-a[0])*(b[1]-a[1])-(d[1]-a[1])*(b[0]-a[0]))*ratio);
  }
  return smallest;
}
try {
  await rpc('initialize',{protocolVersion:'2025-03-26',capabilities:{},clientInfo:{name:'jungle-law',version:'1'}});
  server.stdin.write(JSON.stringify({jsonrpc:'2.0',method:'notifications/initialized'})+'\n');
  await rpc('tools/list',{});
  for(const id of ids) await build(id);
} finally { server.stdin.end(); }
