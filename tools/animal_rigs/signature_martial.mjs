// Rigs use Y-up. Each column is one performance pose, with closely spaced
// keys around release, impact and foot plant so the follow-through reads.
function actor(api, duration, beats) {
  const samples = Array.from(new Set([...beats, ...Array.from({length:49}, (_,i)=>i/48)])).sort((a,b)=>a-b);
  api.clip(duration,samples);
  function curve(values) {
    if (values.length!==beats.length) throw Error('Pose count differs from beat count');
    return samples.map(t=>{
      const next=beats.findIndex(b=>b>=t);
      if (next===0) return values[0];
      const u=(t-beats[next-1])/(beats[next]-beats[next-1]);
      const ease=u*u*(3-2*u);
      return values[next-1]*(1-ease)+values[next]*ease;
    });
  }
  return {
    samples, curve,
    rotate:(bone,values)=>api.rot(bone,curve(values)),
    angle:(bone,values)=>api.worldAngle(bone,curve(values)),
    place:(bone,x,y)=>api.worldShift(bone,curve(x),curve(y))
  };
}

function rabbit(api) {
  const beats=[0,.105,.19,.265,.365,.505,.60,.685,.775,.855,.925,1];
  const s=actor(api,1.95,beats);
  s.place('root',[0,-.025,-.025,-.02,.025,.225,.345,.435,.475,.46,.21,0],
    [0,-.025,-.05,.035,-.015,.29,.50,.54,.31,-.035,.04,0]);
  s.rotate('chest',[0,-9,-14,12,5,-12,-19,-11,8,15,-7,0]);
  s.rotate('head',[0,8,13,3,4,15,20,13,-6,-8,6,0]);
  s.rotate('ear_l',[0,5,12,-11,-17,-26,-19,-8,14,26,-10,0]);
  s.rotate('ear_r',[0,3,8,-7,-14,-20,-24,-14,10,21,-6,0]);
  s.rotate('arm:0',[0,-9,-25,39,32,3,16,36,20,-14,-4,0]);
  s.rotate('arm:1',[0,-7,-10,12,6,-7,7,17,8,-5,-4,0]);
  s.angle('hand_l',[0,-12,-21,52,46,22,38,51,35,1,-6,0]);
  s.rotate('other_arm:0',[0,-9,-12,17,-20,-34,-20,-10,13,16,-7,0]);
  s.rotate('other_arm:1',[0,-2,-6,8,-4,-11,-7,-3,10,6,-2,0]);
  s.rotate('hand_r',[0,-1,-5,12,-8,-18,-11,-6,8,14,-4,0]);
  s.rotate('leg:0',[0,10,18,-17,13,30,44,34,5,21,-8,0]);
  s.rotate('leg:1',[0,-10,-18,12,-20,-37,-44,-36,-11,-24,11,0]);
  s.angle('foot_l',[0,6,7,-12,4,-17,-27,-24,2,8,-5,0]);
  s.angle('foot_r',[0,-7,-15,23,-6,26,39,27,9,-16,8,0]);

  // The front arm's axis ends at the carrot grip. Track the centre during
  // free flight, then hand authority back to that exact grip at the catch.
  const launch=.265, catchTime=.685;
  const releaseIndex=s.samples.indexOf(launch), catchIndex=s.samples.indexOf(catchTime);
  api.worldAngle('carrot',s.samples.map(t=>{
    const u=Math.min(1,Math.max(0,(t-launch)/(catchTime-launch)));
    return -360*u*u*(3-2*u);
  }));
  const centres=s.samples.map((_,i)=>api.worldPoint('carrot',i,1));
  const a=centres[releaseIndex],b=centres[catchIndex];
  const offsets=s.samples.map((t,i)=>{
    if (t<=launch || t>=catchTime) return [0,0];
    const u=(t-launch)/(catchTime-launch),arc=4*u*(1-u);
    const x=a.x+(b.x-a.x)*u+.29*api.height*arc;
    const y=a.y+(b.y-a.y)*u+.74*api.height*arc;
    return [(x-centres[i].x)/api.height,(y-centres[i].y)/api.height];
  });
  api.worldShift('carrot',offsets.map(p=>p[0]),offsets.map(p=>p[1]));
  api.label('飞跃摘星',[{t:.19,text:'压低抱稳'},{t:launch,text:'翻掌抛起'},{t:.60,text:'腾空追赶'},{t:catchTime,text:'空中接住'},{t:.855,text:'落地卸力'}]);
}

function hamster(api) {
  const beats=[0,.12,.26,.36,.43,.52,.61,.69,.81,.91,1];
  const s=actor(api,1.58,beats);
  s.place('root',[0,.015,.065,.082,.025,-.15,-.235,-.245,-.18,-.075,0],
    [0,-.015,-.03,-.039,-.025,.012,.075,.048,-.023,.01,0]);
  s.rotate('chest',[0,-7,-15,-17,-6,17,25,20,5,-5,0]);
  s.rotate('head',[0,5,12,17,5,-14,-18,-10,1,4,0]);
  s.rotate('arm:0',[0,12,32,41,31,0,-29,-31,-8,8,0]);
  s.rotate('arm:1',[0,8,16,23,22,6,-12,-20,-12,2,0]);
  s.angle('hand_l',[0,28,60,74,69,38,-10,-25,-12,8,0]);
  s.place('hand_l',[0,-.006,-.012,-.018,-.026,-.048,-.055,-.055,-.032,-.009,0],
    [0,.01,.035,.067,.055,.038,.047,.052,.027,.008,0]);
  s.rotate('other_arm:0',[0,-8,-22,-25,-12,24,38,27,7,-8,0]);
  s.rotate('other_arm:1',[0,-4,-10,-16,-8,12,22,16,3,-4,0]);
  s.rotate('hand_r',[0,-2,-6,-11,-8,12,18,13,5,-4,0]);
  s.rotate('leg:0',[0,8,15,19,9,-19,-25,-13,9,4,0]);
  s.rotate('leg:1',[0,-7,-14,-20,-8,8,14,7,-9,-4,0]);
  s.angle('foot_l',[0,0,2,3,-3,-9,-16,-9,6,2,0]);
  s.rotate('other_leg:0',[0,-6,-14,-15,-2,18,30,22,9,-8,0]);
  s.rotate('other_leg:1',[0,5,11,12,2,-16,-27,-19,-4,6,0]);
  s.angle('foot_r',[0,4,9,12,2,-14,-22,-11,5,-6,0]);
  api.label('旋风大回铲',[{t:.26,text:'转腰蓄劲'},{t:.43,text:'铲尖低扫'},{t:.52,text:'踏步回旋'},{t:.61,text:'反手上挑'},{t:.91,text:'收铲站稳'}]);
}

function dog(api) {
  const beats=[0,.12,.23,.30,.40,.46,.54,.62,.70,.78,.89,1];
  const s=actor(api,1.72,beats);
  s.place('root',[0,-.04,-.085,-.065,.28,.39,.37,.21,-.13,-.17,-.065,0],
    [0,-.016,-.035,-.026,.035,.008,-.028,-.018,.040,.006,-.022,0]);
  s.rotate('chest',[0,6,13,9,-12,-19,-11,-4,22,18,-2,0]);
  s.rotate('head',[0,-6,-11,-6,7,15,12,2,-16,-12,3,0]);
  s.rotate('other_arm:0',[0,13,25,24,26,36,20,9,-12,-17,-7,0]);
  s.rotate('other_arm:1',[0,8,16,15,12,14,10,5,-7,-6,-1,0]);
  s.angle('hand_r',[0,14,31,31,26,18,16,7,-17,-23,-7,0]);
  s.place('hand_r',[0,-.004,-.02,-.018,.022,.044,.016,0,-.008,-.015,-.006,0],
    [0,.028,.075,.072,.064,.048,.041,.021,0,-.01,0,0]);
  s.rotate('arm:0',[0,-7,-17,-21,-28,-37,-53,-45,24,36,6,0]);
  s.rotate('arm:1',[0,-3,-8,-9,-10,-14,-18,-16,12,20,3,0]);
  s.angle('hand_l',[0,-9,-15,-17,-28,-43,-58,-48,32,51,12,0]);
  s.place('hand_l',[0,-.005,-.012,-.011,-.017,-.031,-.052,-.047,-.058,-.048,-.024,0],
    [0,0,.006,.01,.008,.005,.002,0,.021,.025,.009,0]);
  s.rotate('leg:0',[0,9,14,12,-18,-33,-19,6,23,20,3,0]);
  s.rotate('leg:1',[0,-6,-12,-11,13,26,17,-3,-17,-13,0,0]);
  s.angle('foot_l',[0,4,5,3,-12,-19,-9,4,13,10,3,0]);
  s.rotate('other_leg:0',[0,-5,-11,-11,31,17,8,-11,-23,-18,2,0]);
  s.rotate('other_leg:1',[0,3,6,7,-19,-12,-6,6,16,11,-3,0]);
  s.angle('foot_r',[0,-3,-9,-7,14,8,-3,-6,-15,-11,2,0]);
  api.label('盾冲反打',[{t:.23,text:'架盾蓄力'},{t:.46,text:'踏步盾冲'},{t:.54,text:'架棒反拧'},{t:.70,text:'回身挥棒'},{t:.89,text:'落步护身'}]);
}

export function martial(id,api) {
  ({rabbit,hamster,dog})[id](api);
}
