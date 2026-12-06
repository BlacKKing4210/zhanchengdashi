(() => {
  'use strict';

  const actions = [
    ['idle', '待机'], ['move', '移动'], ['attack', '攻击'], ['spawn', '登场'],
    ['celebrate', '庆祝'], ['hurt', '受击'], ['defeat', '倒地'],
  ];
  const lengths = {idle:2.35, move:.96, attack:1.28, spawn:1.48, celebrate:1.78, hurt:.76, defeat:1.45};
  const tau = 2 * Math.PI;
  const lerp = (a,b,t) => a+(b-a)*t;
  const clamp = n => Math.min(1, Math.max(0,n));
  const clampNeg = n => Math.max(-1,Math.min(n,1));
  const attacking = new Map([
    ['tail', [.07, .23, .35, .57, 4]],
    ['claw', [.03, .20, .30, .55, 3]],
    ['horn', [.12, .36, .48, .67, 3]],
    ['wave', [.13, .29, .40, .64, 4]],
    ['pinch',[.04, .30, .39, .62, 3]],
    ['wing', [.06, .23, .34, .55, 4]],
    ['pounce',[.04, .31, .40, .63, 4]],
    ['shell',[.11, .37, .52, .69, 3]],
    ['peck', [.03, .22, .29, .55, 3]],
    ['screech',[.09, .28, .37, .64, 4]],
  ]);
  const wingRoles = new Set(['wing','wing_l','wing_r','membrane']);
  const feet = new Set(['front','hind','left','right','fore','leg','paw','foot']);
  const headRoles = new Set(['head','horn','ear','crest','beak']);
  const waves = new Set(['canopy','tentacle','stem']);

  function curve(samples, time) {
    if(time<=samples[0][0])return samples[0].slice(1);
    for(let i=1;i<samples.length;i++){
      const a=samples[i-1],b=samples[i];
      if(time<=b[0]){
        const u=clamp((time-a[0])/(b[0]-a[0]));
        const blend=u*u*(3-2*u);
        return a.slice(1).map((value,j)=>lerp(value,b[j+1],blend));
      }
    }
    return samples.at(-1).slice(1);
  }

  function describe(pet, form) {
    const prior=form.existing && window.StageActors[form.existing];
    const mass=form.style.mass ?? (0.80 + form.stage*.095);
    const energy=form.style.energy ?? (1.12 - form.stage*.044);
    const side=form.facing ?? (pet.gait==='side' ? -1 : 1);
    return {prior,mass,energy,side,pet,form};
  }

  function duration(rig,action) {
    if(rig.prior)return rig.prior.clips[action].seconds;
    return lengths[action] * (1+(rig.mass-1)*(action==='idle'?.3:.57));
  }

  function angles(rig, action, t) {
    const {pet,form,side,energy}=rig;
    const fly = pet.gait==='float'||pet.gait==='glide';
    const hop = pet.gait==='hop'||pet.gait==='float';
    const large=form.stage>=4;
    const f=energy;
    const s=t*tau;
    // Horizontal offset and lift are in units of art height. Head and tip lag have
    // independent animation channels, then drive their named pivots below.
    let x=0,lift=0,tilt=0,squash=0,look=0,tip=0,sweep=0,opened=0,strike=0;
    if(action==='idle'){
      const breath=(1-Math.cos(s))*.5;
      lift=(fly?.043:.006)*breath;
      squash=-.025*breath;
      look=Math.sin(s-0.48)*3+1.38;
      tip=Math.sin(s-1.07)*5+4.39;
      opened=fly?Math.sin(s-.4)+.389:0;
    }else if(action==='move'){
      const shift=Math.sin(s), impact=Math.cos(2*s), glide=Math.sin(s-.35)+.343;
      if(fly){
        x=glide*(pet.gait==='float'?.075:.105);
        lift=(1-Math.cos(s))*(pet.gait==='float'?.038:.056);
        opened=Math.sin(s+.43);tilt=shift*6; squash=pet.gait==='float'?impact*.065:impact*.025;
      }else if(hop){
        lift=Math.max(0,Math.sin(s))*.22; x=shift*.075;tilt=-shift*7;
        squash=.08*Math.max(0,Math.cos(s)); opened=shift;
      }else{
        x=shift*(pet.gait==='side'?.1:.039);lift=(1-impact)*.012;
        tilt=shift*(pet.gait==='heavy'?2:4);squash=.034*(1-impact);opened=shift;
      }
      look=-shift*5;tip=Math.sin(s-.85)*13+9.77;
    }else if(action==='attack'){
      const [coil,hit,follow,recover,amplitude]=attacking.get(pet.attack);
      const thrust=pet.attack==='horn'||pet.attack==='pounce'||pet.attack==='peck';
      [x,lift,tilt,squash,look,tip,sweep,opened,strike]=curve([
        [0,0,0,0,0,0,0,0,0,0],
        [coil,-.035,0,4,.10,-4,-11,-.6,-.25,0],
        [hit,thrust?.14:.048,pet.attack==='wave'?.20:pet.attack==='pounce'?.15:.046,-10,-.11,11,18,1,1,1],
        [follow,.045,pet.attack==='wave'?.13:.028,-4,-.018,7,27,.66,.64,.5],
        [recover,-.018,0,2,.046,-3,-7,-.20,-.14,0],
        [1,0,0,0,0,0,0,0,0,0],
      ],t);
      tip*=amplitude/3;
    }else if(action==='spawn'){
      [x,lift,tilt,squash,look,tip,sweep,opened]=curve([
        [0,-.23,.23,-12,.12,-9,-19,-.2,-.58],
        [.24,-.125,.27,-6,-.085,3,13,.15,.54],
        [.49,.02,0,6,.14,-8,17,.61,.72],
        [.67,-.007,.035,-4,-.033,4,-10,-.38,-.29],
        [.89,0,0,0,.005,1,3,.08,.12],[1,0,0,0,0,0,0,0,0],
      ],t);
    }else if(action==='celebrate'){
      [x,lift,tilt,squash,look,tip,sweep,opened]=curve([
        [0,0,0,0,0,0,0,0,0],[.13,-.028,0,5,.093,-7,-13,-.4,-.72],
        [.27,.033,.145,-8,-.07,10,11,.75,1],[.40,.015,0,3,.08,-4,15,.13,-.12],
        [.58,-.037,.19,9,-.10,-11,-20,-.81,1],[.75,.01,0,-4,.10,5,14,.38,-.34],
        [.91,0,.018,1,-.015,0,-4,-.08,.11],[1,0,0,0,0,0,0,0,0],
      ],t);
    }else if(action==='hurt'){
      [x,lift,tilt,squash,look,tip,sweep,opened]=curve([
        [0,0,0,0,0,0,0,0,0],[.12,-.105,.03,-13,.11,14,7,.40,-.56],
        [.27,-.129,.054,-7,-.02,8,-17,-.2,-.85],[.54,.018,0,5,.05,-6,7,.20,.32],
        [.76,-.011,0,-2,.009,3,-3,-.06,-.12],[1,0,0,0,0,0,0,0,0],
      ],t);
    }else{
      [x,lift,tilt,squash,look,tip,sweep,opened]=curve([
        [0,0,0,0,0,0,0,0,0],[.15,.035,.045,8,.05,-9,11,.31,.49],
        [.40,-.065,.01,large?-19:-26,.17,18,-29,-.51,-.45],
        [.61,-.078,-.014,large?-19:-27,.24,21,-37,-.69,-.58],
        [.79,-.080,-.019,large?-20:-29,.25,24,-42,-.72,-.63],
        [1,-.080,-.019,large?-20:-29,.25,24,-42,-.72,-.63],
      ],t);
    }
    if(form.inverted){lift*=.31;tilt*=.54;}
    return {x:x*f*side,lift:lift*f,tilt:tilt*f*side,squash:squash*f,look:look*f,
            tip:tip*f,sweep:sweep*f,opened:opened*f,strike:strike*f,s,side};
  }

  function movePart(part, slot, rig, action, t, pose) {
    const {role}=part;
    const x=part.pivot[0]/rig.form.width;
    const side=part.side??(role==='left'?-1:role==='right'?1:x<.51?-1:1);
    const travel=pose.opened;
    const direction=pose.side;
    const motion=rig.energy;
    let angle=0,dx=0,dy=0,scaleX=1,scaleY=1,counter=0;

    if(role==='body')return {angle,dx,dy,scaleX,scaleY,counter};
    if(role==='tail'){
      angle=pose.tip*side;
      if(action==='attack'&&rig.pet.attack==='tail'){
        angle=pose.tip*.72 + pose.sweep*29;
        scaleX=1+pose.strike*.137;
        scaleY=1-pose.strike*.053;
      }
    }else if(wingRoles.has(role)){
      angle=side*(travel*22 + pose.sweep*7)+(action==='idle'?pose.tip*.58:0);
      scaleY=1+travel*.155;
      scaleX=1+.08*pose.sweep;
    }else if(role==='shell'){
      angle=pose.tip*.23;
      dy=-travel*.009;
      if(action==='attack'&&rig.pet.attack==='shell'){angle=pose.sweep*11; dx=pose.strike*.013;}
    }else if(waves.has(role)){
      angle=side*(pose.tip*.20 + pose.sweep*(role==='canopy'?3:16));
      dy=-travel*(role==='canopy'?.009:.018);
      scaleY=1+travel*(role==='canopy'?.035:.095);
    }else if(role==='claw'){
      counter=.35;
      angle=pose.tip*.24+pose.sweep*(rig.pet.attack==='pinch'?26:19)*side;
      dy=-Math.max(0,pose.opened)*.013;
      dx=side*pose.strike*.012;
    }else if(headRoles.has(role)){
      angle=pose.look*(role==='crest'||role==='ear'?1.28:1);
      if(action==='attack'&&['horn','peck','screech'].includes(rig.pet.attack)){
        dx=-pose.strike*.043*direction;
        dy=(rig.pet.attack==='peck'?.067:-.022)*pose.strike;
        angle+=pose.sweep*(rig.pet.attack==='peck'?20:9);
      }
      if(action==='hurt'||action==='defeat'){scaleY=1+Math.max(0,pose.squash)*.46;}
    }else if(feet.has(role)){
      counter=.74;
      const step=t*2+(side===1?.5:0)+(role==='hind'?.24:0)+slot*.046;
      const circular=(step%1+1)%1;
      const up=Math.sin(Math.PI*clamp((circular-.54)/.46));
      if(action==='move'){
        angle=motion*(up*20-5)*side;
        dy=-up*(rig.pet.gait==='heavy'?.035:.083);
        dx=up*.054*direction;
        if(rig.pet.gait==='glide'||rig.pet.gait==='float')angle=pose.opened*16*side;
      }else{
        const aerial=Math.max(0,pose.lift);
        angle=motion*(pose.sweep*10 + travel*5*side);
        dy=-Math.min(.047,aerial*.27)*(side===1?1:.55);
        dx=pose.strike*.047*direction*(side===1?1:.36);
      }
    }else{
      angle=clampNeg(pose.tip/24)*10;
    }
    if(!rig.form.inverted && ['defeat','hurt'].includes(action)&&feet.has(role)){
      angle=clampNeg(angle/17)*17;
    }
    const foldedFrog=rig.pet.id==='P051-A'&&rig.form.stage===4;
    const flatTortoise=rig.pet.id==='P019-B'&&rig.form.stage===4;
    const gain=foldedFrog&&(headRoles.has(role)||feet.has(role))?.31:
      flatTortoise&&(role==='shell'||feet.has(role))?.46:1;
    return {angle:angle*gain,dx:dx*gain,dy:dy*gain,
      scaleX:lerp(1,scaleX,gain),scaleY:lerp(1,scaleY,gain),counter:counter*gain};
  }

  const radians = x => x*Math.PI/180;
  function loadImage(src) {
    const image = new Image();
    image.src=src;
    return image.decode().then(()=>image);
  }

  async function load(rig) {
    if(rig.prior){
      await rig.prior.load('../stage_one_motion/');
      rig.original=await loadImage('../stage_one_motion/'+rig.form.existing+'/original.png');
      return;
    }
    const {form}=rig;
    const [original, ...images] = await Promise.all([
      loadImage(form.asset+'/original.png'),
      ...form.parts.map(p=>loadImage(form.asset+'/'+p.id+'.png')),
    ]);
    rig.original=original;
    rig.images=images;
  }

  function ground(ctx,x,y,r,lift) {
    const height=clamp(lift);
    ctx.save();ctx.translate(x,y);ctx.scale(r*(1-height*.3),r*.105);
    const shade=ctx.createRadialGradient(0,0,0,0,0,1);
    shade.addColorStop(0,'rgba(59,43,28,'+(0.25-height*.14)+')');
    shade.addColorStop(1,'rgba(59,43,28,0)');
    ctx.fillStyle=shade;ctx.fillRect(-1,-1,2,2);
    ctx.restore();
  }

  function draw(ctx,w,h,rig,action,t,opts={}) {
    ctx.clearRect(0,0,w,h);
    if(!rig.original)return;
    if(rig.prior && !opts.original){
      const prior=rig.prior;
      const [left,top,iw,ih]=prior.restBounds;
      const scale=Math.min(w*(opts.uniform?.66:.61)/iw,h*(opts.uniform?.51:.48)/ih);
      ctx.save();
      ctx.translate(w/2-(left+iw/2)*scale,h*.82-(top+ih)*scale);
      ctx.scale(scale,scale);
      ground(ctx,210,298,70,(prior.heightAboveGround?.(t,action)||0)/128);
      prior.draw(ctx,t,{clip:action,rig:opts.joints});
      ctx.restore();
      return;
    }
    const {form,original}=rig;
    const iw=form.width||original.width,ih=form.height||original.height;
    const stageScale=opts.uniform ? .93 : .79 + form.stage*.037;
    const k=Math.min(w*.73/iw,h*.58/ih)*stageScale;
    const pose=angles(rig,action,t);
    if(!form.inverted)ground(ctx,w/2+pose.x*ih*k*.55,h*.84,Math.min(w*.28,iw*k*.39),pose.lift*3.0);
    if(opts.original){
      ctx.drawImage(original,w/2-iw*k/2,h*.82-ih*k,iw*k,ih*k);
      return;
    }
    const root=[iw*.5,form.inverted?0:ih*.91];
    const baseX=w/2-iw*k/2,baseY=h*.82-ih*k;
    const fixed = form.parts.findIndex(part=>part.role==='anchor');
    if(fixed>=0){
      const {offset}=form.parts[fixed], image=rig.images[fixed];
      ctx.drawImage(image,baseX+offset[0]*k,baseY+offset[1]*k,image.width*k,image.height*k);
    }
    ctx.save();
    ctx.translate(w/2+(pose.x*ih)*(form.inverted?.12:1)*k,baseY+(root[1]-pose.lift*ih)*k);
    ctx.scale(k,k);
    ctx.rotate(radians(pose.tilt));
    ctx.scale(1+pose.squash*.48,1-pose.squash);
    ctx.translate(-root[0],-root[1]);
    const headIndex=form.parts.findIndex(part=>part.role==='head');
    const head=headIndex>=0?form.parts[headIndex]:null;
    const headMove=head?movePart(head,headIndex,rig,action,t,pose):null;
    for(const [index,part] of form.parts.entries()){
      if(part.role==='anchor')continue;
      const child=head&&(['horn','beak'].includes(part.role)||
        (part.role==='crest'&&rig.pet.id==='P051-A'&&form.stage===4));
      const move=child?headMove:movePart(part,index,rig,action,t,pose);
      const [px,py]=(child?head:part).pivot, image=rig.images[index];
      ctx.save();
      ctx.translate(px+move.dx*ih,py+move.dy*ih+pose.lift*ih*move.counter*.15);
      ctx.rotate(radians(move.angle-pose.tilt*move.counter));
      ctx.scale(move.scaleX,move.scaleY);
      ctx.drawImage(image,part.offset[0]-px,part.offset[1]-py);
      if(opts.joints&&part.role!=='body'){
        ctx.lineWidth=2/k;
        ctx.strokeStyle='#ffcb64';
        ctx.beginPath();ctx.arc(0,0,3.1/k,0,tau);ctx.stroke();
      }
      ctx.restore();
    }
    ctx.restore();
  }

  window.PetGalleryMotion={actions,describe,duration,load,draw};
})();
