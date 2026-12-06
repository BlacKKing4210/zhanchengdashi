(() => {
  'use strict';
  const el = id => document.getElementById(id);
  const meta = {
    gecko: {id:'P003-A', species:'卷尾火守', rig:'gecko.rigby'},
    jelly: {id:'P008-C', species:'弹伞蹦母', rig:'jelly.rigby'}
  };
  const assets = new Map();
  let active, id, clipId='idle', clip, frame=0, seconds=0, lastTime=0, playing=false, request=0;
  const actionButtons=[...el('actions').querySelectorAll('button')];
  function context(canvas) {
    const ratio=Math.min(2,devicePixelRatio||1);
    const w=Math.max(1,Math.round(canvas.clientWidth*ratio)), h=Math.max(1,Math.round(canvas.clientHeight*ratio));
    if(canvas.width!==w||canvas.height!==h){canvas.width=w;canvas.height=h;}
    const ctx=canvas.getContext('2d');
    ctx.setTransform(w/420,0,0,h/360,0,0);ctx.clearRect(0,0,420,360);
    const targetWidth=Number(el('size').value);
    if(targetWidth&&active){
      const [left,top,width,height]=active.restBounds;
      const zoom=targetWidth*420/(canvas.clientWidth*width);
      ctx.translate(210,200);
      ctx.scale(zoom,zoom);
      ctx.translate(-left-width/2,-top-height/2);
    }
    return ctx;
  }
  function contactShadow(ctx,phase,action) {
    if(!active.heightAboveGround)return;
    const lift=Math.min(1,active.heightAboveGround(phase,action)/74);
    ctx.save();ctx.translate(210,297);ctx.scale(63-19*lift,7-1.5*lift);
    const shade=ctx.createRadialGradient(0,0,0,0,0,1);
    shade.addColorStop(0,'rgba(69,77,91,'+(.23-.13*lift)+')');shade.addColorStop(1,'rgba(69,77,91,0)');
    ctx.fillStyle=shade;ctx.fillRect(-1,-1,2,2);ctx.restore();
  }
  function draw() {
    if(!active||!clip)return;
    const phase=frame/clip.lastFrame;
    const ctx=context(el('motion'));
    contactShadow(ctx,phase,clipId);
    ctx.save();
    active.draw(ctx,phase,{rig:el('rig').checked,clip:clipId});
    ctx.restore();
    el('counter').value=frame+' / '+clip.lastFrame+' 帧';
    el('seek').value=frame;
    const beat=clip.beats.findLast(b=>Math.round(b.t*clip.lastFrame)<=frame)||clip.beats[0];
    el('beatName').textContent=beat.label;
    [...el('beats').children].forEach((b,i)=>b.setAttribute('aria-current',clip.beats[i]===beat?'step':'false'));
  }
  function original() {
    if(!active)return;
    const ctx=context(el('source')), img=assets.get(id).image;
    contactShadow(ctx,0,'attack');ctx.drawImage(img,...active.restBounds);
  }
  function play(value){
    playing=value;
    lastTime=performance.now();
    el('play').textContent=value?'暂停':clip&&frame===clip.lastFrame?'重播':'播放';
  }
  function seek(n){
    if(!active||!clip)return;
    frame=Math.max(0,Math.min(clip.lastFrame,n));
    seconds=frame/clip.lastFrame*clip.seconds;
    play(false);
    draw();
  }
  function tick(now){
    if(active&&clip&&playing){
      seconds+=Math.max(0,now-lastTime)/1000*Number(el('speed').value);
      const duration=clip.seconds;
      if(el('loop').checked)seconds%=duration;
      else seconds=Math.min(duration,seconds);
      const next=Math.round(seconds/duration*clip.lastFrame);
      if(frame!==next){frame=next;draw();}
      if(seconds===duration)play(false);
    }
    lastTime=now;requestAnimationFrame(tick);
  }
  function selectClip(action){
    clipId=action;
    clip=active.clips[action];
    seconds=0;
    frame=0;
    el('loop').checked=clip.loop;
    el('move').textContent=clip.move;
    el('seek').max=clip.lastFrame;
    el('duration').textContent=clip.seconds.toFixed(2)+' 秒';
    for(const button of actionButtons)button.setAttribute('aria-pressed',String(button.dataset.clip===action));
    el('beats').replaceChildren(...clip.beats.map(beat=>{
      const button=document.createElement('button');
      const number=document.createElement('small');
      const next=Math.round(beat.t*clip.lastFrame);
      number.textContent=String(next).padStart(2,'0');
      button.append(number,beat.label);
      button.onclick=()=>seek(next);
      return button;
    }));
    draw();
    play(true);
  }
  async function select(key) {
    const rev=++request;active=null;play(false);delete document.documentElement.dataset.ready;
    el('status').textContent='正在载入拆件…';
    for(const which of Object.keys(meta))el(which).setAttribute('aria-pressed',String(which===key));
    try{
      const actor=window.StageActors[key];
      if(!assets.has(key)){
        const image=new Image();image.src=key+'/original.png';
        assets.set(key,{image,ready:Promise.all([image.decode(),actor.load()])});
      }
      await assets.get(key).ready;
      if(rev!==request)return;
      active=actor;id=key;
      el('sourceid').textContent=meta[key].id;el('species').textContent=meta[key].species;
      el('count').textContent=actor.parts.length+' 件';el('artlink').href=key+'/original.png';
      el('riglink').href=key+'/'+meta[key].rig;el('riglink').download=meta[key].rig;
      el('gallery').replaceChildren(...actor.parts.map(part=>{
        const f=document.createElement('figure'),image=new Image(),c=document.createElement('figcaption');
        image.src=part.src;image.alt=part.label;c.textContent=part.label;f.append(image,c);return f;
      }));
      original();selectClip(clipId);el('status').textContent='';document.documentElement.dataset.ready=key;
    } catch(e){if(request===rev){assets.delete(key);active=null;el('status').textContent='载入失败 · '+e.message;}}
  }
  for(const key of Object.keys(meta))el(key).onclick=()=>{if(id!==key||!active)select(key);};
  for(const button of actionButtons)button.onclick=()=>{if(active)selectClip(button.dataset.clip);};
  el('play').onclick=()=>{
    if(!active||!clip)return;
    if(!playing&&frame===clip.lastFrame)seek(0);
    play(!playing);
  };
  el('next').onclick=()=>seek(frame+1);el('prev').onclick=()=>seek(frame-1);
  el('seek').oninput=e=>seek(Number(e.target.value));el('rig').onchange=draw;
  el('size').onchange=()=>{original();draw();};
  new ResizeObserver(()=>{original();draw();}).observe(el('motion'));
  select('gecko');requestAnimationFrame(tick);
})();
