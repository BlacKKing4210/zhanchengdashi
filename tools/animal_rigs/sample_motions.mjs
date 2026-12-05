// Joint rotations are relative to the painted setup pose (Rigby Y-up, degrees).
// Locomotion deliberately distinguishes grounded birds, wing beats, swimmers and hands carrying props.
function locomotion(pose) {
  if (/carrot_hug|boxing_guard/.test(pose)) return 'hop';
  if (/bird_open_wings|messenger_wings|book_wing/.test(pose)) return 'fly';
  if (/aquatic/.test(pose)) return 'swim';
  if (/shuffle|octopus|fan_display|robed_staff_stand/.test(pose)) return 'shuffle';
  if (/insect/.test(pose)) return 'scuttle';
  if (/shield|heavy|armor|armored|guard/.test(pose)) return 'march';
  if (/bird_|avian/.test(pose)) return 'waddle';
  return 'walk';
}
const cycleSeconds = {walk:.76, march:.91, waddle:.64, scuttle:.53, hop:.72, fly:.79, swim:1.08, shuffle:1.02};
const degree = Math.PI / 180;
const zero = {x:0, y:0, angle:0};
const interpolate = (a,b,t) => a+(b-a)*t;
function atPhase(values, t) {
  const phase = ((t % 1) + 1) % 1 * values.length;
  const i = Math.floor(phase);
  return interpolate(values[i],values[(i+1)%values.length],phase-i);
}
function skeletonWorld(bones, rotations) {
  const world = [];
  for (const bone of bones) {
    const p = world[bone.parent] || zero;
    const {x, y, rotation} = bone.setup;
    const cs=Math.cos(p.angle), sn=Math.sin(p.angle);
    world.push({x:p.x+x*cs-y*sn,y:p.y+x*sn+y*cs,angle:p.angle+(rotation+(rotations[bone.name]||0))*degree});
  }
  return world;
}
function endY(i, world, bones) {return world[i].y + Math.sin(world[i].angle)*bones[i].length;}

export function makeActions(character, chains, height, bones = []) {
  const pose = character.pose;
  const gait = locomotion(pose);
  const direction = character.facing === 'right' ? -1 : 1;
  const faceWeight = character.head_influence ?? 1;
  const heavy = gait==='march';
  const hugsCarrot = pose.includes('carrot_hug');
  const carriesShield = pose.includes('bone_shield');
  const hasProp = !!character.prop_tip || /staff|shield|torch|spear|bow|book|dagger|shovel|wrench|spoon|hook|flag|axe|cup|carrot/.test(pose);
  const scenes = [];
  let ops, action, duration, phases, rotations;
  const boneIndex = new Map(bones.map((b,i)=>[b.name,i]));
  function begin(name, seconds, beats) {
    action=name; duration=seconds; phases=beats; rotations=beats.map(()=>({}));
    ops=[{op:'add_animation',name,duration}]; scenes.push(ops);
  }
  function key(bone, channel, i, values, curve) {
    ops.push({op:'set_bone_key',animation:action,bone,channel,time:+(duration*phases[i]).toFixed(5),...values,curve});
  }
  function rot(bone, values, factor=1, curve='easeInOut') {
    if (!bone) return;
    values.forEach((v,i)=>{const value=+(v*factor).toFixed(3); rotations[i][bone]=value; key(bone,'rotate',i,{value},curve);});
  }
  function joint(name, values, factor=1) {rot(chains[name]?.[0],values,factor);}
  function bend(name, upper, lower, factor=1, curve='easeInOut') {
    const [a,b]=chains[name]||[];
    rot(a,upper,factor,curve); rot(b,lower,factor,curve);
  }
  function translate(bone,x,y,curve='easeInOut') {
    if (!bone) return;
    phases.forEach((_,i)=>key(bone,'translate',i,{x:+x[i].toFixed(3),y:+y[i].toFixed(3)},curve));
  }
  function rootPath(x,y) {translate('root',x.map(v=>v*height),y.map(v=>v*height));}
  function ends(left,right) {joint('hand_l',left);joint('hand_r',right);}
  // An FK target delta is measured in world pixels; Rigby translates a joint in its parent's axes.
  function worldOffset(name,dx,dy) {
    const index=boneIndex.get(name);
    if(index===undefined) return;
    const local=phases.map((_,i)=>{
      const parent=skeletonWorld(bones,rotations[i])[bones[index].parent]||zero;
      const c=Math.cos(parent.angle),s=Math.sin(parent.angle);
      return [dx[i]*c+dy[i]*s,dy[i]*c-dx[i]*s];
    });
    translate(name,local.map(p=>p[0]),local.map(p=>p[1]),'linear');
  }
  function feathers(values,factor=1) {
    for(const [name,w] of Object.entries({ear_l:1,ear_r:.68,ear_near:1,ear_far:.68,antenna_l:.95,antenna_r:-.65,comb:.54,crest:.36,plume:.85,wing_fan:1,mane_tail:.8,tail_tip:1,tail_fluke:1,wing_tip_l:1,wing_tip_r:-.85}))
      joint(name,values,factor*w);
  }
  const zeros=()=>phases.map(()=>0);
  const sine=(shift=0,n=1)=>phases.map(t=>Math.sin((t+shift)*2*Math.PI*n));
  const body=(values,f=1)=>rot('chest',values,direction*f);
  const head=(values,f=1)=>rot('head',values,direction*f*faceWeight);

  // A breath expands through the upper torso; hands and ears settle later. Legs keep their rest placement.
  begin('idle',heavy?2.45:gait==='scuttle'?1.52:2.05,[0,.18,.39,.57,.76,.91,1]);
  body([0,.65,1.45,1.15,.4,-.2,0]);head([0,-.32,-1.4,-2.5,-.9,.35,0]);
  bend('arm',[0,.4,1.9,2.4,.9,-.3,0],[0,-.4,-1.35,-1.1,-.1,.2,0],direction);
  bend('other_arm',[0,-.3,-1.35,-1.75,-1.05,.1,0],[0,.1,.65,1.45,.85,-.1,0],direction);
  ends([0,-.1,-1.2,-1.5,-.55,.18,0],[0,.2,.55,1.4,.65,-.2,0]);
  bend('tail',[0,1.2,3.6,2,-1.6,-1.1,0],[0,-.3,.8,3.6,1.6,-.5,0],direction);
  feathers([0,-.35,-1.1,1.8,2.1,-.55,0],direction);
  if(gait==='swim'||gait==='fly') rootPath(zeros(),[0,.003,.008,.006,0,-.002,0]);

  // Walk cycle in normalized stance time. A leg spends 5/8 of the cycle bearing weight.
  // The second leg is half a cycle out of phase. Each ankle corrects independently for leg orientation.
  begin('move',cycleSeconds[gait],Array.from({length:17},(_,i)=>i/16));
  const phase=(values,offset=0)=>phases.map(t=>atPhase(values,t+offset));
  const loop=(name,values,offset=0,factor=1)=>joint(name,phase(values,offset),factor);
  if (['walk','waddle','march','scuttle'].includes(gait)) {
    const stride={walk:1,waddle:1.03,march:.82,scuttle:.83}[gait];
    const hip=[-19,-14,-5,8,17,20,4,-15];
    const knee=[9,6,1,-4,-5,-23,-42,-20];
    for(const [part,offset,side] of [['leg',0,'l'],['other_leg',.5,'r']]){
      const a=phase(hip,offset), b=phase(knee,offset);
      bend(part,a,b,direction*stride,'linear');
      const toe=phase([-8,-1,0,0,8,24,4,-15],offset);
      joint('foot_'+side,toe.map((v,i)=>v-a[i]*.65-b[i]*.7),direction*stride);
    }
    // Opposing arm swing. A hand with a held weapon stays quieter until the shoulder catches up.
    const armSwing=hasProp?5.3:11;
    bend('arm',sine(.08),sine(-.03),direction*armSwing,'linear');
    const offHandSwing=carriesShield?.22:.83;
    bend('other_arm',sine(.58),sine(.44),direction*armSwing*offHandSwing,'linear');
    ends(sine(-.04).map(v=>v*(hasProp?1.4:4)),carriesShield?sine(.13).map(v=>-1.65*direction*v):sine(.44).map(v=>v*(hasProp?1.5:3.8)));
    if(gait==='scuttle'){
      loop('foreleg_l',[-6,-3,3,6,6,1,-5,-7],.18);
      loop('foreleg_r',[6,3,-3,-6,-6,-1,5,7],.18);
    }
    body(sine(.13),gait==='waddle'?3.3:1.85);head(sine(-.055),gait==='waddle'?-4.8:-2.45);
    // Correct the height of the actual contact bone after forward kinematics, not the hip bob of an unrelated sprite.
    if (bones.length && chains.leg && chains.other_leg) {
      const rests=skeletonWorld(bones,{});
      const feet=['l','r'].map((side,i)=>boneIndex.get(chains['foot_'+side]?.[0]??chains[i?'other_leg':'leg'].at(-1)));
      if(feet.every(i=>i!==undefined)) {
        const lifts=phases.map((t,i)=>{const f=feet[(t%1)<.5?0:1],w=skeletonWorld(bones,rotations[i]);return (endY(f,rests,bones)-endY(f,w,bones))/height;});
        // Cross-fade across double support to avoid a discontinuity at the passing pose.
        const blended=lifts.map((v,i)=>.25*lifts[(i+15)%16]+.5*v+.25*lifts[(i+1)%16]);
        rootPath(sine(.0).map(v=>v*(gait==='waddle'?.011:.0025)),blended);
      }
    }
  } else if(gait==='hop') {
    const jump=[0,-.009,-.017,.022,.061,.066,.024,-.004];
    rootPath(zeros(),phase(jump));
    bend('leg',phase([0,9,17,-9,-23,-19,2,7]),phase([0,-17,-29,8,24,21,-9,-12]),direction);
    bend('other_leg',phase([0,7,15,-7,-19,-18,0,5]),phase([0,-14,-24,6,21,22,-8,-10]),direction);
    loop('foot_l',[0,5,11,15,-8,-17,-9,1],0,direction);loop('foot_r',[0,3,8,13,-6,-14,-7,1],0,direction);
    body(phase([0,4,6,3,-4,-5,-1,2]));head(phase([0,-1,-3,1,4,5,2,-1]));
    bend('arm',phase([0,2,4,-2,-7,-6,0,1]),phase([0,-2,-3,1,5,4,1,0]),direction);
    bend('other_arm',phase([0,-1,-2,1,4,4,1,0]),phase([0,1,3,0,-2,-3,-1,0]),direction);
    ends(phase([0,0,1,-1,-2,-1,1,0]),phase([0,0,1,1,-1,-2,0,1]));
  } else if(gait==='fly') {
    // The power stroke is brief; primary feathers trail the wings as they cup air on the return stroke.
    rootPath(zeros(),phase([0,-.012,-.015,.012,.045,.047,.029,.009]));
    const drive=[-8,-18,-22,5,21,18,10,0], tip=[-6,-11,-17,-15,9,18,11,1];
    const sign=character.arm[2] > character.arm[0] ? 1 : -1;
    bend('arm',phase(drive),phase(tip),sign);bend('other_arm',phase(drive,.02),phase(tip,.02),pose.includes('book')?-.24*sign:-sign);
    ends(phase(tip).map(v=>v*.53*sign),phase(tip,.02).map(v=>-v*.4*sign));
    bend('leg',phase([0,-1,-2,3,9,8,5,1]),sine(.15),direction);
    bend('other_leg',phase([0,-1,-2,2,7,7,5,1]),sine(.15),direction);
    loop('foot_l',[0,-2,-5,0,8,9,4,1],0,direction);loop('foot_r',[0,-1,-4,-1,6,8,5,1],0,direction);
    body(sine(-.18),3.4);head(sine(-.20),-3.9);
  } else if(gait==='swim') {
    rootPath(sine().map(v=>.012*v*direction),sine(-.1).map(v=>.018*v));
    body(sine(),3.8);head(sine(-.1),-2.7);
    bend('arm',sine(.10).map(v=>8*v),sine(-.03).map(v=>5*v),direction);
    bend('other_arm',sine(.50).map(v=>6*v),sine(.39).map(v=>3*v),direction);
    ends(sine(-.14).map(v=>7*v),sine(.29).map(v=>-5*v));
    bend('leg',sine(),sine(-.06),4);bend('other_leg',sine(.44),sine(.34),4);
    loop('foot_l',[-3,-6,-3,2,5,6,3,0]);loop('foot_r',[2,5,2,-3,-6,-4,-2,0]);
  } else {
    rootPath(sine().map(v=>v*.009),phase([0,-.006,0,.008,0,-.004,0,.006]));
    body(sine(.12),3.6);head(sine(),-3.2);
    bend('leg',sine(),sine(-.1),6);bend('other_leg',sine(.5),sine(.4),6);
    bend('arm',sine(.05),sine(-.08),3);bend('other_arm',sine(.55),sine(.43),3);
    ends(sine(-.1).map(v=>2*v),sine(.4).map(v=>-2*v));
    loop('foot_l',[-3,-1,0,2,5,4,0,-2]);loop('foot_r',[-3,-1,0,2,5,4,0,-2],.5);
  }
  const tailAmplitude=gait==='swim'?16:gait==='fly'?10:7.5;
  bend('tail',sine(-.11).map(v=>tailAmplitude*v),sine(-.25).map(v=>.6*tailAmplitude*v),direction,'linear');
  bend('tentacle',sine(-.1).map(v=>11*v),sine(-.22).map(v=>6*v),direction);
  feathers(gait==='hop'?phase([0,3,7,9,0,-12,-7,2]):sine(-.20).map(v=>v*(gait==='swim'?14:6)),direction);
  if(chains.tail_base) joint('tail_base',sine(-.05),20);

  // Strike profiles are authored from the illustration's actual weapon/gesture.
  const thrust=/spear|staff|fork|dagger|torch/.test(pose), cast=/book|orb|mage|music|fan_display/.test(pose);
  const swing=/axe|shovel|wrench|hook|spoon|flag/.test(pose), jab=/box|martial|wrapped|ninja|open_paw/.test(pose);
  const brace=/shield|guard|heavy|armored/.test(pose);
  const strength=cast?1.06:heavy?.95:1;
  const sign=character.arm && character.arm[2]>character.arm[0]?1:-1;
  begin('attack',heavy||swing?.68:cast?.74:.55,[0,.13,.29,.40,.50,.64,.82,1]);
  const chestWindup=hugsCarrot?[0,-.8,-2.7,-1.4,3.5,2,.5,0]:[0,-2.5,-7,-3,8,5,1,0];
  body(chestWindup,strength);head([0,1.2,3.8,2,-4,-3.5,-1,0]);
  let upper=[0,-3,-10,-6,14,10,2,0], lower=[0,-1,-5,-5,9,8,3,0];
  if(hugsCarrot){upper=[0,-.2,-1.0,-.2,4.6,3.8,1,0];lower=[0,.4,1.2,.4,-2,-1.7,-.3,0];}
  else if(swing){upper=[0,5,19,14,-21,-14,-2,0];lower=[0,0,8,14,-14,-16,-5,0];}
  else if(pose.includes('bow_archer')){upper=[0,-2,-8,-11,-8,-3,0,0];lower=[0,-1,-3,-3,-2,-1,0,0];}
  else if(thrust||jab){upper=[0,1,7,3,-11,-7,-1,0];lower=[0,4,17,12,-19,-12,0,0];}
  else if(cast){upper=[0,-1,-4,5,17,19,8,0];lower=[0,-2,-6,0,8,11,4,0];}
  bend('arm',upper,lower,sign*strength);
  const off=pose.includes('bow_archer')?[0,3,10,18,-8,-4,0,0]:brace?[0,-1,-3,-1,4,4,1,0]:[0,1,4,2,-8,-6,-1,0];
  bend('other_arm',off,off.map(v=>v*.35),-direction);
  const leadWrist=hugsCarrot?[0,0,.1,0,-.6,-.35,0,0]:[0,-.5,-2,0,4,3,-.5,0];
  const guardWrist=carriesShield?chestWindup.map((v,i)=>-direction*(v*strength-off[i]*1.35)*.68):[0,1,2,.5,-2,-1,0,0];
  ends(leadWrist.map(v=>v*sign),guardWrist);
  bend('leg',[0,2,5,3,-4,-2,0,0],[0,-3,-8,-4,6,2,0,0],direction);
  bend('other_leg',[0,-1,-3,0,3,2,0,0],[0,2,4,0,-4,-2,0,0],direction);
  joint('foot_l',[0,0,1,2,3,1,0,0],direction);joint('foot_r',[0,-1,-2,0,3,2,0,0],direction);
  bend('tail',[0,-2,-5,-3,8,10,3,0],[0,0,-2,-4,0,6,4,0],direction);
  feathers([0,.8,3,4,-3,-7,-2,0],direction);
  rootPath([0,.001,.006,.002,-.022,-.014,-.003,0].map(v=>v*direction),[0,-.001,-.007,-.006,.004,.003,0,0]);

  begin('reveal',.98,[0,.12,.27,.41,.53,.66,.82,1]);
  rootPath(zeros(),[0,-.006,-.017,.012,.029,.012,-.002,0]);
  body([0,1,4,-2,-4.5,-2,.8,0]);head([0,-.4,-2,1,5,2,-1.4,0]);
  bend('arm',[0,-1,-4,5,13,12,4,0],[0,.3,-3,1,8,8,3,0],sign*(hugsCarrot?.3:1));
  bend('other_arm',[0,1,3,-3,-8,-8,-2,0],[0,0,1,-1,-5,-5,-2,0],sign);
  ends([0,0,-1,2,5,5,2,0].map(v=>v*(hugsCarrot?.2:1)),[0,0,1,-1,-3,-3,-1,0]);
  bend('leg',[0,3,8,-4,-6,2,2,0],[0,-5,-12,5,8,-4,-3,0],direction);
  bend('other_leg',[0,2,6,-2,-5,1,2,0],[0,-3,-9,3,6,-2,-3,0],direction);
  joint('foot_l',[0,1,3,5,-3,-5,1,0],direction);joint('foot_r',[0,1,2,4,-2,-4,1,0],direction);
  bend('tail',[0,-2,-4,1,9,7,-2,0],[0,0,-2,-1,4,8,1,0],direction);
  feathers([0,1.2,3,4,-1,-6,-2.2,0],direction);

  // The signature gestures are exclusive to the review cast. Joints move in the
  // direction of the painted arm, so screen-left and screen-right wings rise together.
  const gesture={
    biped_carrot_hug:'toss',biped_wave:'cheer',bird_open_wings:'flutter',
    biped_staff_open_arm:'staff',bird_backpack_stand:'clap',bird_messenger_wings_raised:'salute',
    biped_shovel_open_arm:'shovel',biped_ninja_open_paw:'paws',biped_bone_shield_guard:'shield',
    aquatic_martial_artist:'tail'
  }[pose];
  if(!gesture) return scenes;
  begin('celebrate',1.36,Array.from({length:33},(_,i)=>i/32));
  const peak=(t,start,top,end)=>{
    if(t<=start||t>=end) return 0;
    const z=t<top?(t-start)/(top-start):(end-t)/(end-top);
    return z*z*(3-2*z);
  };
  const beat=(start,top,end)=>phases.map(t=>peak(t,start,top,end));
  const anticipation=beat(0,.13,.27),reach=beat(.13,.34,.80),settle=beat(.70,.84,1);
  const again=beat(.42,.55,.69),twice=beat(.63,.74,.85);
  const mixCurves=(...sets)=>phases.map((_,i)=>sets.reduce((sum,[w,values])=>sum+w*values[i],0));
  const wave=(offset=0,speed=3)=>phases.map(t=>Math.sin((t+offset)*2*Math.PI*speed)*peak(t,.14,.45,.91));
  const table={
    toss:   [30,18,19,7], cheer: [16,7,16,7], flutter:[18,17,34,26],
    staff:  [27,13,21,10],clap: [24,9,28,13],salute:[20,6,15,8],
    shovel: [31,17,16,10],paws: [18,10,19,13],shield:[12,7,22,10],tail:[8,4,9,4]
  };
  const armSide=character.arm[2]>character.arm[0]?1:-1;
  const offSide=character.other_arm[2]>character.other_arm[0]?1:-1;
  const [armAmp,elbowAmp,otherAmp,otherElbowAmp]=table[gesture];
  let main=reach,other=reach,handSwing=6;
  if(gesture==='toss'){
    main=mixCurves([-.14,anticipation],[1,beat(.125,.25,.54)],[.30,beat(.40,.55,.74)],[.85,beat(.60,.77,.95)]);
    other=mixCurves([-.2,anticipation],[1,beat(.18,.38,.72)],[.6,beat(.64,.79,.96)]);
    handSwing=18;
  }
  if(gesture==='flutter'||gesture==='clap'){
    main=mixCurves([-.3,anticipation],[1,reach],[.85,wave(0,gesture==='flutter'?3:2.5)]);
    other=main;handSwing=12;
  }
  if(gesture==='cheer'||gesture==='paws'){
    main=mixCurves([-.16,anticipation],[1,reach],[.9,again],[.45,twice]);
    other=mixCurves([-.12,anticipation],[1,beat(.19,.43,.87)],[.5,twice]);
  }
  if(gesture==='cheer'){
    main=mixCurves([-.24,anticipation],[1,beat(.16,.37,.65)],[.9,beat(.54,.72,.94)]);
    other=mixCurves([-.20,anticipation],[1,beat(.19,.40,.68)],[.8,beat(.57,.76,.96)]);
  }
  if(gesture==='salute'){main=mixCurves([1.4,reach],[.45,twice]);other=mixCurves([.5,reach],[-.35,again]);}
  if(gesture==='staff'||gesture==='shovel'){main=mixCurves([-.5,anticipation],[1.3,reach],[.55,again]);}
  if(gesture==='shield'){other=mixCurves([-.3,anticipation],[1.2,reach],[.75,again]);}
  const lag=(arr)=>arr.map((_,i)=>i===arr.length-1?0:(arr[i]+(arr[i-1]||0))*.5);
  rot(chains.arm?.[0],main,armSide*armAmp,'linear');
  rot(chains.arm?.[1],lag(main),armSide*elbowAmp,'linear');
  rot(chains.other_arm?.[0],other,offSide*otherAmp,'linear');
  rot(chains.other_arm?.[1],lag(other),offSide*otherElbowAmp,'linear');
  ends(main.map(x=>armSide*x*handSwing),other.map(x=>offSide*x*handSwing));
  body(mixCurves([gesture==='toss'?-.7:-2,anticipation],[2.6,reach],[-1.9,settle]));head(mixCurves([2,anticipation],[-5,reach],[2.2,settle]));
  const heightCurve=gesture==='toss'
    ?mixCurves([-.014,anticipation],[.036,beat(.14,.26,.45)],[-.009,settle])
    :mixCurves([-.014,anticipation],[gesture==='flutter'?.072:.014,reach],[-.01,settle]);
  rootPath(zeros(),heightCurve);
  bend('leg',mixCurves([6,anticipation],[-6,reach],[3,settle]),mixCurves([-9,anticipation],[7,reach],[-4,settle]),direction);
  bend('other_leg',mixCurves([5,anticipation],[-5,reach],[3,settle]),mixCurves([-6,anticipation],[6,reach],[-3,settle]),direction);
  joint('foot_l',mixCurves([2,anticipation],[-5,reach],[2,settle]),direction);
  joint('foot_r',mixCurves([2,anticipation],[-4,reach],[3,settle]),direction);
  feathers(mixCurves([4,anticipation],[-6,reach],[4,wave(-.03)]),direction);
  bend('tail',wave(0,2.1),wave(-.065,2.1),gesture==='tail'?9:6,'linear');
  if(gesture==='tail'){
    const sweep=wave(0,2.6),tip=wave(-.06,2.6);
    joint('tail_base',sweep,31);joint('tail_fluke',tip,24);
    const outward=sweep.map((v,i)=>height*(.083*Math.max(0,v)+.032*Math.max(0,tip[i])));
    worldOffset('tail_base',outward,zeros());
  }
  if(gesture==='staff'||gesture==='shovel'){
    // The shoulders lift away from the face; the palm counters the elbow's turn so the pole
    // points up and out. Moving the whole upper arm keeps the gripping hand on the tool.
    const lift=mixCurves([-.14,anticipation],[1,reach],[.45,again]);
    const shoulder=chains.arm[0],wrist=chains.hand_l[0],iWrist=boneIndex.get(wrist);
    worldOffset(shoulder,lift.map(v=>-.064*v*height),lift.map(v=>.084*v*height));
    if(iWrist!==undefined){
      const neutral=skeletonWorld(bones,{})[iWrist].angle;
      const angles=phases.map((_,i)=>{
        const current=rotations[i][wrist]||0;
        const posed=skeletonWorld(bones,rotations[i])[iWrist].angle;
        return current+(neutral-posed)/degree+lift[i]*(gesture==='shovel'?17:9);
      });
      rot(wrist,angles,1,'linear');
    }
  }
  if(gesture==='cheer'){
    // The first beat opens into a V, leaving breathing room around the eyes and cheeks.
    worldOffset(chains.arm[0],main.map(v=>-.065*v*height),main.map(v=>.022*v*height));
    worldOffset(chains.other_arm[0],other.map(v=>.078*v*height),other.map(v=>.038*v*height));
  }
  if(gesture==='toss'&&boneIndex.has('carrot')){
    const offer=mixCurves([1,beat(.13,.25,.55)],[.94,beat(.60,.77,.97)]);
    // Slide the painted forearm a little across the torso as it offers the palm.
    // Its proximal edge stays over the chest during both the throw and catch.
    worldOffset(chains.hand_l[0],offer.map(v=>.059*height*v),offer.map(v=>.007*height*v));
    const index=boneIndex.get('carrot');
    const flight=phases.map(t=>Math.max(0,Math.min(1,(t-.22)/.58)));
    const spin=flight.map(u=>360*u*u*(3-2*u));
    const dx=[],dy=[];
    phases.forEach((_,i)=>{
      const u=flight[i],arc=4*u*(1-u);
      const posed=skeletonWorld(bones,rotations[i])[index],neutral=skeletonWorld(bones,{})[index];
      // Counterturn the wrist beneath the fruit; the character can turn its palm up without
      // rotating the leaves into its eyes. In mid-air, spin about the flesh instead of the grip.
      const carryAngle=.12*(posed.angle-neutral.angle);
      const rest=neutral.angle+carryAngle,rotated=rest+spin[i]*degree;
      spin[i]+=(rest-posed.angle)/degree;
      // A shallow side-arc gives the catch and release clearance from the adjacent eye.
      const outward=height*(.54*arc+.14*arc*(1-arc));
      dx.push(outward+bones[index].length*(Math.cos(rest)-Math.cos(rotated)));
      dy.push(.90*height*arc+bones[index].length*(Math.sin(rest)-Math.sin(rotated)));
    });
    rot('carrot',spin,1,'linear');worldOffset('carrot',dx,dy);
  }
  return scenes;
}
