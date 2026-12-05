// node tools/animal_rigs/build.mjs <Rigby2D install directory> [character IDs]
// Run in the game checkout. Only the supplied art IDs may be built.
import fs from 'node:fs/promises';
import path from 'node:path';
import {createHash} from 'node:crypto';
import {spawn} from 'node:child_process';
import {createInterface} from 'node:readline';
import {fileURLToPath, pathToFileURL} from 'node:url';
import {makeActions} from './motions.mjs';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../..');
const sdk = process.argv[2] || process.env.RIGBY_HOME;
if (!sdk) throw Error('Supply the official Rigby2D installation path.');
const moduleAt = name => import(pathToFileURL(path.resolve(sdk, 'src', name)).href);
const {Skeleton, makeSlot, makeAttachment} = await moduleAt('core/model.js');
const {transform, toAffine} = await moduleAt('core/math.js');
const {Pose} = await moduleAt('core/pose.js');
const {decodePng, encodePng} = await moduleAt('mcp/png.js');
const {Workspace, loadProject} = await moduleAt('mcp/tools.js');
const {save} = await moduleAt('mcp/edits.js');
const workspace = await Workspace.open([root]);
const sourceFolder = path.join(root, 'design/animal_rigs');
const runtimeFolder = path.join(root, 'assets/animal_rigs');
const qaFolder = path.join(root, 'temp/qa/animal-rig/build');
for (const dir of [sourceFolder, runtimeFolder, qaFolder]) await fs.mkdir(dir, {recursive:true});
const manifest = JSON.parse(await fs.readFile(path.join(root,'tools/animal_rigs/landmarks.json'),'utf8'));
const ids = process.argv.length > 3 ? process.argv.slice(3) : Object.keys(manifest.animals);
if (!process.argv[3] && ids.length !== manifest.formal_scope.expected_count) throw Error('Landmark set incomplete');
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
function bindPortrait(work, image, parts, report) {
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
  const n=parts[1].keepout ? 24 : 12, grid=[], uvs=[], weights=[], triangles=[];
  // Rigby lists the boundary first, followed by interior vertices.
  for(let i=0;i<=n;i++) grid.push([i,0]);
  for(let j=1;j<=n;j++) grid.push([n,j]);
  for(let i=n-1;i>=0;i--) grid.push([i,n]);
  for(let j=n-1;j>0;j--) grid.push([0,j]);
  const hull=grid.length, byCell=new Map();
  for(let j=1;j<n;j++) for(let i=1;i<n;i++) grid.push([i,j]);
  grid.forEach(([x,y],k)=>byCell.set(y*(n+1)+x,k));
  for(const [x,y] of grid) {
    const p=[x/n,y/n], point=world(p), scores=influences(p,parts), links=[];
    uvs.push(...p);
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
    for (const part of parts.filter(p=>p.outline)) {
      const mask=parts[1].keepout ? outlineWeight(p,part.outline,0,.055) : outlineWeight(p,part.outline);
      if (mask<=0) continue;
      for (const link of links) link.weight*=1-mask;
      const hand=indices.get(chains[part.name].at(-1));
      const existing=links.find(link=>link.bone===hand);
      if (existing) existing.weight+=mask;
      else links.push({bone:hand,weight:mask});
    }
    // A leaf touching the cheek must stay on the prop bone at their seam.
    const propCore=parts.reduce((best,part)=>Math.max(best,outlineWeight(p,part.outline,0,.018)),0);
    const faceMask=outlineWeight(p,parts[1].keepout,.014,.055)*(1-propCore);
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
  for(let y=0;y<n;y++) for(let x=0;x<n;x++) {
    const i=y*(n+1)+x;
    triangles.push(...[i,i+1,i+n+2,i,i+n+2,i+n+1].map(k=>byCell.get(k)));
  }
  const mesh={name:'portrait',image:'portrait',type:'mesh',width:w,height:h,hull,uvs,weights,triangles};
  doc.slots=[makeSlot('portrait',0,mesh)];
  doc.images=[{name:'portrait',path:null,width:w,height:h}];
  work.entries=new Map([['images/portrait.png',encodePng(image)]]);
  return {chains,mesh};
}

async function build(id) {
  const c=manifest.animals[id];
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
  const {chains,mesh}=bindPortrait(work,image,parts,auto);
  await save(workspace,work,{});
  const operations=makeActions(c,chains,image.height).flat();
  // Large palms, abutting weapons and folded wings leave little room for
  // rotation. Keep full motion on every clip that passes the triangle test.
  const amplitudes={};
  for (let attempt=0; ; attempt++) {
    const edits=operations.map(op=>op.channel==='rotate' ?
      {...op,value:op.value*(amplitudes[op.animation] ?? 1)} : op);
    await tool('batch_edit',{path:relative,operations:edits});
    const modified=(await loadProject(scratch)).doc;
    const pose=new Pose(modified), weak=[];
    for (const clip of modified.animations) {
      const n=Math.ceil(clip.duration*48);
      for(let i=0;i<=n;i++) {
        pose.reset(modified); pose.apply(modified,clip,clip.duration*i/n,1); pose.updateWorld(modified);
        if(triangleRatio(pose.quads(modified)[0],mesh,image)<.25) {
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
  let minRatio=1;
  for (const clip of doc.animations) {
    const beats=await tool('sample_pose',{path:relative,animation:clip.name,time:clip.duration*.45});
    if (!beats.bones?.length) throw Error('Pose has no bones: '+id);
    const intervals=Math.max(1,Math.ceil(clip.duration*24));
    const data=Buffer.alloc((intervals+1)*mesh.uvs.length*2);
    for(let i=0;i<=intervals;i++) {
      pose.reset(doc); pose.apply(doc,clip,clip.duration*i/intervals,1); pose.updateWorld(doc);
      const q=pose.quads(doc)[0];
      for(const [k,[x,y]] of q.positions.entries()) {
        const offset=2*(i*mesh.uvs.length+2*k);
        data.writeInt16LE(Math.round(x*16),offset);
        data.writeInt16LE(Math.round((image.height-y)*16),offset+2);
      }
      minRatio=Math.min(minRatio,triangleRatio(q,mesh,image));
    }
    actions[clip.name]={duration:clip.duration,intervals,vertices:data.toString('base64')};
  }
  if(minRatio<=0) throw Error(id+' mesh folded during pose: '+minRatio);
  const payload={texture:c.source,source_size:[full.width,full.height],bounds:c.visible_bbox_px,
    uv:mesh.uvs.map(v=>+v.toFixed(7)),indices:mesh.triangles,actions};
  await fs.writeFile(path.join(runtimeFolder,id+'.json'),JSON.stringify(payload)+'\n');
  await fs.rename(scratch,target);
  const result={id,bones:doc.bones.length,parts:detected.parts.length,actions:Object.keys(actions),
    valid:valid.valid,lint:audit.count,amplitudes,minTriangleAreaRatio:+minRatio.toFixed(3),
    rigBones:rig.bones.map(b=>b.name),artSHA256:c.source_sha256};
  await fs.writeFile(path.join(qaFolder,id+'.json'),JSON.stringify(result,null,2));
  console.log(id,result.bones,'bones',result.actions.length,'clips',result.minTriangleAreaRatio);
}
function triangleRatio(quad, mesh, image) {
  let smallest=Infinity;
  const ratio=mesh.triangles.length/(6*image.width*image.height);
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
