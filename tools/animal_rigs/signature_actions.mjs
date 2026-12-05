// Compose relative Rigby channels. World targets use keyed parent transforms
// including translations, so catching a thrown object also works in mid-air.
export async function makeSignature(id, chains, height, bones) {
  const index = new Map(bones.map((bone, i) => [bone.name, i]));
  const groups = {rabbit:'martial', hamster:'martial', dog:'martial', mouse:'agile', cat:'agile', frog:'agile',
    sparrow:'wings', chicken:'wings', pigeon:'wings', dolphin:'wings'};
  const group=groups[id];
  const compose=(await import('./signature_'+group+'.mjs'))[group];
  const keys = new Map();
  let phases, duration, label;
  const radians = Math.PI / 180;
  function resolve(name) {
    if (index.has(name)) return name;
    const [chain, offset] = name.split(':');
    return chains[chain]?.[Number(offset ?? 0)] ?? null;
  }
  function track(name, channel, values) {
    const bone = resolve(name);
    if (!bone) throw Error(id+' has no joint '+name);
    if (!phases || values.length !== phases.length || values.some(v => !Number.isFinite(v))) throw Error(id+'/'+name+' invalid '+channel+' track');
    const channels = keys.get(bone) ?? {};
    channels[channel] = values;
    keys.set(bone, channels);
  }
  function pose(i, rest=false) {
    const world=[];
    for(const b of bones) {
      const p=world[b.parent] ?? {x:0,y:0,a:0};
      const t=rest ? {} : keys.get(b.name) ?? {};
      const x=b.setup.x+(t.x?.[i] ?? 0), y=b.setup.y+(t.y?.[i] ?? 0);
      const sn=Math.sin(p.a),cs=Math.cos(p.a);
      world.push({x:p.x+cs*x-sn*y,y:p.y+sn*x+cs*y,a:p.a+(b.setup.rotation+(t.angle?.[i] ?? 0))*radians});
    }
    return world;
  }
  const api={
    height, resolve,
    clip(seconds, ticks) {
      if(phases||!(seconds>0)||ticks.length<3||ticks[0]!==0||ticks.at(-1)!==1||ticks.some((t,i)=>i&&t<=ticks[i-1])) throw Error('Invalid signature timing: '+id);
      duration=seconds;phases=ticks;
    },
    rot(name,angles) {track(name,'angle',angles);},
    shift(name,xs,ys) {track(name,'x',xs.map(v=>v*height));track(name,'y',ys.map(v=>v*height));},
    worldShift(name,xs,ys) {
      const b=bones[index.get(resolve(name))];
      const angles=phases.map((_,i)=>pose(i)[b.parent]?.a ?? 0);
      api.shift(name,angles.map((a,i)=>xs[i]*Math.cos(a)+ys[i]*Math.sin(a)),
        angles.map((a,i)=>ys[i]*Math.cos(a)-xs[i]*Math.sin(a)));
    },
    worldAngle(name,angles) {
      const j=index.get(resolve(name)),b=bones[j],neutral=pose(0,true)[j].a;
      api.rot(name,angles.map((a,i)=>a+(neutral-(pose(i)[b.parent]?.a ?? 0))/radians-b.setup.rotation));
    },
    worldPoint(name,i,u=0) {
      const j=index.get(resolve(name)),w=pose(i)[j],len=bones[j].length*u;
      return {x:w.x+Math.cos(w.a)*len,y:w.y+Math.sin(w.a)*len};
    },
    label(name,cues) {label={name,cues};}
  };
  compose(id,api);
  if(!label?.name || !label.cues?.length || !keys.size) throw Error('Incomplete signature '+id);
  const operations=[{op:'add_animation',name:'signature',duration}];
  for(const [bone,channels] of keys){
    for(const [i,phase] of phases.entries()){
      const base={op:'set_bone_key',animation:'signature',bone,time:+(duration*phase).toFixed(5),curve:'linear'};
      if(channels.angle) operations.push({...base,channel:'rotate',value:channels.angle[i]});
      if(channels.x) operations.push({...base,channel:'translate',x:channels.x[i],y:channels.y[i]});
    }
  }
  return {operations,label};
}
