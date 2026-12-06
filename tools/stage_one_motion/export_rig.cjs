// RIGBY_HOME points at the Rigby2D SDK checkout. Run: node export_rig.cjs [gecko|jelly]
const assert = require('node:assert/strict');
const fs = require('node:fs/promises');
const path = require('node:path');
const vm = require('node:vm');
const { pathToFileURL } = require('node:url');

const output = path.resolve(__dirname, '../../output/stage_one_motion');
const clips = {
  idle: '待机', move: '移动', attack: '攻击', spawn: '登场',
  celebrate: '庆祝', hurt: '受击', defeat: '倒地',
};
const sdk = process.env.RIGBY_HOME || 'D:/AI/DeveloperToolsIntegration/tools/rigby2d';
const loadSdk = file => import(pathToFileURL(path.resolve(sdk, 'src', file)).href);
const precision = value => Math.round(value * 100000) / 100000;

const jellyJoints = [
  ['canopy',null,'dome',[83,85,83,15]], ['rim','canopy','rim',[83,56,147,94]],
  ['face','canopy','face',[83,71,85,129]], ['cavity','canopy','veil',[82,82,84,133]],
  ['arm_L','cavity','stem_l',[39,112,30,134]], ['lobe_L','arm_L','left',[40,122,30,148]],
  ['arm_R','cavity','stem_r',[126,112,138,134]], ['lobe_R','arm_R','right',[125,122,138,148]],
  ['arm_C','cavity','stem_c',[85,120,87,139]], ['lobe_C','arm_C','center',[85,129,89,155]],
];

// Locate a source-space anchor in a deformed image triangle using barycentric coordinates.
function anchor(mesh, x, y) {
  const [left, top, right, bottom] = mesh.box;
  const u = (x - left) / (right - left);
  const v = (y - top) / (bottom - top);
  for (let index = 0; index < mesh.tris.length; index += 3) {
    const [a, b, c] = mesh.tris.slice(index, index + 3).map(i => 2 * i);
    const uv = mesh.uv;
    const e = uv[b] - uv[a], f = uv[b + 1] - uv[a + 1];
    const g = uv[c] - uv[a], h = uv[c + 1] - uv[a + 1];
    const det = e * h - f * g;
    const wb = ((u - uv[a]) * h - (v - uv[a + 1]) * g) / det;
    const wc = (e * (v - uv[a + 1]) - f * (u - uv[a])) / det;
    if (wb < -0.0001 || wc < -0.0001 || wb + wc > 1.0001) continue;
    return [0, 1].map(j => mesh.xy[a + j] + wb * (mesh.xy[b + j] - mesh.xy[a + j]) + wc * (mesh.xy[c + j] - mesh.xy[a + j]));
  }
  throw new Error(`Anchor outside "${mesh.id}" at ${x}, ${y}`);
}

function tailWeights(mesh, joints, boneIds, world) {
  const chain = joints.filter(([name]) => name.startsWith('tail_'));
  const [left, top, right, bottom] = mesh.box;
  const weights = [];
  for (let i = 0; i < mesh.uv.length; i += 2) {
    const x = left + mesh.uv[i] * (right - left);
    const y = top + mesh.uv[i + 1] * (bottom - top);
    const closest = chain.map(([name,,, [x0,y0,x1,y1]]) => {
      const dx = x1 - x0, dy = y1 - y0;
      const t = Math.max(0, Math.min(1, ((x-x0)*dx + (y-y0)*dy) / (dx*dx + dy*dy)));
      const distance = (x-x0-t*dx)**2 + (y-y0-t*dy)**2;
      return { name, distance };
    }).sort((a,b) => a.distance-b.distance).slice(0,2);
    const second = Math.exp((closest[0].distance - closest[1].distance) / 125);
    weights.push(closest.map(({name}, rank) => {
      const [lx,ly] = world.get(name).inverse().apply(mesh.xy.slice(i, i + 2));
      return { bone: boneIds.get(name), x: precision(lx), y: precision(ly), weight: (rank ? second : 1) / (1 + second) };
    }));
  }
  return weights;
}

async function exportActor(id, lib) {
  const { Skeleton, makeBone, makeSlot, Animation, makeKey, transform, toAffine, Pose, zip, loadProject } = lib;
  const dir = path.join(output, id);
  const context = {window:{}};
  vm.runInNewContext(await fs.readFile(path.join(dir, 'actor.js'), 'utf8'), context);
  const actor = context.window.StageActors[id];
  const joints = actor.rigJoints || jellyJoints;
  const ground = actor.rigGroundY || 293;
  const doc = new Skeleton();
  doc.name = actor.title + ' · 一阶动作';
  doc.workspace = 'game';
  doc.settings = { fps:30, width:420, height:360, background:null, frame:{x:0,y:ground-180,scale:1} };
  doc.settingsInFile = true;
  assert.equal(Object.keys(actor.clips).length, Object.keys(clips).length);
  const boneIds = new Map(), zone = new Map(), slots = new Map();
  for (const [name, parent, part] of joints) {
    boneIds.set(name, doc.bones.length);
    if (!zone.has(part)) zone.set(part, name);
    doc.bones.push(makeBone(name, parent ? boneIds.get(parent) : 0, transform(), 0));
  }
  function meshes(action, phase) {
    return actor.geometry(phase, action).map(mesh => ({
      ...mesh,
      uv: Array.from(mesh.uv),
      tris: Array.from(mesh.tris),
      xy: Array.from(mesh.xy, (value, i) => i % 2 ? ground - value : value - 210),
    }));
  }
  function resolveBones(frame, setup) {
    const world = new Map(), local = new Map();
    for (const [name,parent,part,[ax,ay,bx,by]] of joints) {
      const mesh = frame.find(m => m.id === part);
      assert(mesh, `Missing part ${part}`);
      const a = anchor(mesh, ax, ay), b = anchor(mesh, bx, by);
      const angle = Math.atan2(b[1]-a[1],b[0]-a[0]) * 180 / Math.PI;
      const matrix = toAffine(transform(a[0], a[1], angle));
      const bone = doc.bones[boneIds.get(name)];
      const relative = (parent ? world.get(parent).inverse().mul(matrix) : matrix).decompose();
      if (setup) {
        bone.setup = relative;
        bone.length = Math.hypot(b[0]-a[0],b[1]-a[1]);
      }
      world.set(name, matrix);
      local.set(name, relative);
    }
    return { world, local };
  }
  const rest = meshes('idle', 0);
  const setup = resolveBones(rest, true);
  for (const mesh of rest) {
    const bone = zone.get(mesh.id);
    assert(bone, `Missing slot binding for ${mesh.id}`);
    const slot = makeSlot(mesh.id, boneIds.get(bone), null);
    slot.color[3] = mesh.alpha ?? 1;
    slots.set(mesh.id, doc.slots.length);
    doc.slots.push(slot);
    const [l,t,r,b] = mesh.box;
    const inverse = setup.world.get(bone).inverse();
    const vertices = [];
    for (let i = 0; i < mesh.xy.length; i += 2) vertices.push(...inverse.apply(mesh.xy.slice(i, i + 2)).map(precision));
    const attachment = {
      name:mesh.id, image:mesh.id, type:'mesh', width:r-l, height:b-t,
      vertices, uvs:mesh.uv, triangles:mesh.tris, hull:mesh.hull, color:[1,1,1,1],
    };
    if (mesh.id === 'tail' && id === 'gecko') {
      attachment.weights = tailWeights(mesh, joints, boneIds, setup.world);
      attachment.vertices = null;
    }
    slot.attachment = mesh.id;
    slot.attachments = [attachment];
    doc.images.push({name:mesh.id,path:null,width:r-l,height:b-t});
  }

  for (const [action, label] of Object.entries(clips)) {
    const clip = actor.clips[action];
    const anim = new Animation(label + ' · ' + clip.move, clip.seconds);
    anim.markers = clip.beats.map(beat => ({time:beat.t * clip.seconds,name:beat.label}));
    if (Number.isInteger(clip.hitFrame)) {
      if (!doc.events.length) doc.events.push({name:'hit'});
      anim.events.push({name:'hit',time:clip.hitFrame * clip.seconds / clip.lastFrame});
    }
    doc.animations.push(anim);
    for (const mesh of rest) anim.deform.push({skin:null,slot:slots.get(mesh.id),attachment:mesh.id,keys:[]});
    for (let i = 0; i <= clip.lastFrame; i++) {
      const time = i * clip.seconds / clip.lastFrame;
      const frame = meshes(action, i / clip.lastFrame);
      const {world, local} = resolveBones(frame, false);
      for (const [name, relative] of local) {
        const bone = boneIds.get(name);
        const original = doc.bones[bone].setup;
        const track = anim.boneTimelineMut(bone);
        let rotation = relative.rotation - original.rotation;
        const previous = track.rotate.at(-1)?.value || 0;
        while (rotation - previous > 180) rotation -= 360;
        while (rotation - previous < -180) rotation += 360;
        track.rotate.push(makeKey(time, precision(rotation)));
        track.translate.push(makeKey(time, [precision(relative.x-original.x),precision(relative.y-original.y)]));
      }
      const inverses = new Map(Array.from(world, ([name,matrix]) => [name,matrix.inverse()]));
      for (const mesh of frame) {
        const slot = slots.get(mesh.id);
        const att = doc.slots[slot].attachments[0];
        const residual = [];
        const inverse = inverses.get(zone.get(mesh.id));
        for (let j = 0; j < mesh.xy.length; j += 2) {
          const vertex = mesh.xy.slice(j, j + 2);
          if (att.weights) {
            for (const w of att.weights[j/2]) {
              const [x,y] = inverses.get(doc.bones[w.bone].name).apply(vertex);
              residual.push(precision(x-w.x),precision(y-w.y));
            }
          } else {
            const [x,y] = inverse.apply(vertex);
            residual.push(precision(x-att.vertices[j]),precision(y-att.vertices[j+1]));
          }
        }
        anim.deform[slot].keys.push(makeKey(time,{offset:0,vertices:residual}));
        const alpha = mesh.alpha ?? 1;
        const lastAlpha = anim.slotTimeline(slot)?.alpha.at(-1);
        if ((!lastAlpha && alpha !== doc.slots[slot].color[3]) || (lastAlpha && lastAlpha.value !== alpha)) {
          anim.slotTimelineMut(slot).alpha.push(makeKey(time,alpha,'stepped'));
        }
      }
    }
  }

  assert(!doc.validate(), doc.validate());
  const files = [{path:'project.json',bytes:new TextEncoder().encode(JSON.stringify(doc.toObject()))}];
  for (const {id: part} of actor.parts) {
    files.push({path:'images/'+part+'.png',bytes:await fs.readFile(path.join(dir,part+'.png'))});
  }
  const target = path.join(dir,id+'.rigby');
  const pending = path.join(dir,id+'.tmp.rigby');
  await fs.writeFile(pending,zip(files,new Date(2026,0,1)));
  try {
    const reopened = (await loadProject(pending)).doc;
    assert.equal(reopened.animations.length, Object.keys(clips).length);
    const pose = new Pose(reopened);
    let frames=0, points=0, maximum=0;
    Object.keys(clips).forEach((action, index) => {
      const clip = actor.clips[action], timeline = reopened.animations[index];
      for (let i=0; i<=clip.lastFrame; i++) {
        frames++;
        const time = i * clip.seconds / clip.lastFrame;
        pose.reset(reopened);
        pose.apply(reopened,timeline,time,1);
        pose.updateWorld(reopened);
        for (const mesh of meshes(action,i/clip.lastFrame)) {
          const slot=slots.get(mesh.id);
          const attachment=pose.slotAttachment(reopened,slot);
          assert.equal(attachment.name,mesh.id);
          assert(Math.abs(pose.color[slot][3] - (mesh.alpha ?? 1)) < .00001,
            `Opacity mismatch for ${id}/${action}/${i}/${mesh.id}`);
          const rendered=pose.worldVertices(reopened,slot,attachment);
          for(let j=0;j<rendered.length;j+=2) {
            points++;
            maximum=Math.max(maximum,Math.hypot(rendered[j]-mesh.xy[j],rendered[j+1]-mesh.xy[j+1]));
          }
        }
      }
    });
    assert(maximum<.002,`World vertex mismatch: ${maximum}`);
    await fs.rename(pending,target);
    console.log(JSON.stringify({id,clips:reopened.animations.length,frames,points,bones:reopened.bones.length,maxPixels:maximum}));
  } finally {
    await fs.rm(pending,{force:true});
  }
}

async function main() {
  const libraries = await Promise.all([
    'core/model.js','core/animation.js','core/math.js','core/pose.js','editor/zip.js','mcp/tools.js',
  ].map(loadSdk));
  const ids = process.argv.slice(2);
  for (const id of ids.length ? ids : ['gecko','jelly']) {
    assert(['gecko','jelly'].includes(id), 'Unknown pet: '+id);
    await exportActor(id,Object.assign({},...libraries));
  }
}
main().catch(error => { console.error(error); process.exitCode=1; });
