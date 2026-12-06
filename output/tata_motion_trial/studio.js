(() => {
  'use strict';
  const el=id=>document.getElementById(id);
  const actors=window.TRIAL_ACTORS, baked=window.TRIAL_BAKED;
  const info={
    bird:{source:'Bird',move:'反翼挑击'},
    dog:{source:'DogElectric',move:'仰首雷吼'}
  };
  const library='../../../TataAdventurePC/reconstruction/html/art/pet-model/';
  const prepared=new Map();
  let renderer,reference=null, active=null, ticket=0, refReady=false;
  let frame=0, running=false, time=0, last=0, camera=null;
  const model=()=>baked[active];
  const referenceTask=TataReference.create(el('original'),library).then(p=>({player:p}),e=>({error:e}));
  const guide=el('guides'), pen=guide.getContext('2d');
  function setPlaying(value) {running=value; last=performance.now(); el('play').textContent=value?'暂停':'播放';}
  function lock(value){for(const id of ['play','next','prev','speed','seek','rig']) el(id).disabled=value;}
  function markBeat() {
    let selected=0;
    for(const [i,beat] of actors[active].beats.entries()) if(frame>=Math.round(beat.t*(model().frames-1))) selected=i;
    [...el('beats').children].forEach((node,i)=>{node.classList.toggle('current',i===selected);node.setAttribute('aria-current',i===selected?'step':'false');});
  }
  function render() {
    if(!active || !renderer || !document.documentElement.dataset.ready) return;
    const phase=frame/(model().frames-1);
    if(refReady) reference.draw(phase,camera);
    renderer.draw(frame);
    const w=el('made').width,h=el('made').height;
    if(guide.width!==w || guide.height!==h){guide.width=w;guide.height=h;}
    pen.setTransform(1,0,0,1,0,0);pen.clearRect(0,0,w,h);
    if(el('rig').checked) {
      pen.save();pen.scale(w/420,h/360);pen.translate(210,287);pen.scale(.88,.88);pen.translate(-210,-280);
      actors[active].draw(pen,phase,{rig:true});pen.restore();
    }
    el('seek').value=frame;
    el('counter').value=String(frame).padStart(2,'0')+' / '+(model().frames-1)+' 帧';
    markBeat();
  }
  // Frame zero is calibrated once per viewport, including the ground contact.
  // Keep that camera fixed over the whole clip so anticipation and airtime are visible.
  function inkBox(canvas) {
    const gl=canvas.getContext('webgl2'),w=canvas.width,h=canvas.height,p=new Uint8Array(w*h*4);
    gl.readPixels(0,0,w,h,gl.RGBA,gl.UNSIGNED_BYTE,p);
    let left=w,right=-1,top=h,bottom=-1;
    for(let y=0;y<h;y++) for(let x=0;x<w;x++) {
      if(p[(y*w+x)*4+3]<185) continue;
      left=Math.min(left,x);right=Math.max(right,x);top=Math.min(top,h-1-y);bottom=Math.max(bottom,h-1-y);
    }
    if(right<left||bottom<=top)throw Error('参考姿势缺少可见像素');
    return {center:(left+right+1)/(2*w),bottom:(bottom+1)/h,height:(bottom-top+1)/h};
  }
  function align() {
    if(!refReady) return;
    reference.draw(0);renderer.draw(0);
    const a=inkBox(el('original')),b=inkBox(el('made')),scale=b.height/a.height;
    camera={scale,x:2*(b.center-.5)-scale*2*(a.center-.5),y:2*(.5-b.bottom)-scale*2*(.5-a.bottom)};
  }
  function seek(which) {
    if(!active || !document.documentElement.dataset.ready) return;
    frame=Math.max(0,Math.min(model().frames-1,which));
    time=frame/(model().frames-1)*model().seconds;
    setPlaying(false);render();
  }
  function sections(actor,data,id) {
    el('sourceName').textContent=info[id].source;
    el('move').textContent=info[id].move;el('newName').textContent=actor.title;
    el('timing').textContent=data.seconds.toFixed(2)+' 秒 · '+data.frames+' 帧';
    el('seek').max=data.frames-1;el('partCount').textContent=actor.parts.length+' 件';
    el('editable').href=id+'/actor.js';
    el('rigFile').href=id+'/'+id+'.rigby';el('rigFile').download=id+'.rigby';el('rigFile').hidden=false;
    el('brief').textContent=id==='bird'
      ?'芽鸟的出图约束：三分之四侧视、面朝右，青绿叶羽、金黄胸绒、珊瑚橙短喙。ImageGen 先画透明九宫格，分别放凝视与张喙躯干、双叶冠、折翼、展翼、远翼、承重爪、收拢爪和尾羽。每件画全连接面，两张躯干保持头身比例。'
      :'雷犬的出图约束：三分之四侧视、面朝右，杏金色毛皮、深靛描边、薄荷绿闪电状毛簇。ImageGen 先画无耳头、躯干、尾、近耳和近侧前后腿。再以头图补画鼓颊和长啸两种表情，以近侧附件补画较暗的远耳和远侧两腿。每张保留透明背景和完整接头。';
    el('gallery').replaceChildren(...actor.parts.map(part=>{
      const box=document.createElement('figure'),img=new Image(),caption=document.createElement('figcaption');
      img.src=part.src;img.alt=part.label;caption.textContent=part.label;box.append(img,caption);return box;
    }));
    el('beats').replaceChildren(...actor.beats.map(beat=>{
      const n=Math.round(beat.t*(data.frames-1));
      const button=document.createElement('button'),number=document.createElement('small');
      number.textContent=String(n).padStart(2,'0');button.append(number,beat.label);button.onclick=()=>seek(n);return button;
    }));
  }
  async function select(id) {
    const revision=++ticket,actor=actors[id];
    document.documentElement.removeAttribute('data-ready');active=null;refReady=false;
    lock(true);setPlaying(false);
    for(const k of Object.keys(info)) el(k).setAttribute('aria-pressed',String(k===id));
    el('artStatus').textContent='正在读取动作…';el('refStatus').textContent='正在读取原包…';
    try {
      if(!renderer) renderer=TrialVAT.create(el('made'));
      if(!prepared.has(id)) prepared.set(id,Promise.all([TrialVAT.prepare(baked[id]),actor.load()]).then(([a])=>a));
      const [asset,ref]=await Promise.all([prepared.get(id),referenceTask]);
      if(revision!==ticket)return;
      renderer.set(asset);sections(actor,asset,id);active=id;time=0;frame=0;
      el('artStatus').textContent='';
      try {
        if(ref.error) throw ref.error;
        reference=ref.player;
        const state=await reference.setModel(info[id].source,'Attack');
        if(revision!==ticket)return;
        if(state.frames!==asset.frames || Math.abs(state.seconds-asset.seconds)>.001) throw Error('动作时间不一致');
        refReady=true;align();el('refStatus').textContent='';
      } catch(error) {
        if(revision!==ticket)return;
        refReady=false;el('refStatus').textContent='请从本机原有的 TataAdventurePC 目录打开原版资源。';
        el('refStatus').title=error.message;
      }
      document.documentElement.dataset.ready='1';lock(false);render();setPlaying(true);
    } catch(error) {if(revision===ticket){el('artStatus').textContent='动作加载失败 · '+error.message;el('refStatus').textContent='';}}
  }
  function advance(now) {
    if(active && running && document.documentElement.dataset.ready) {
      time=(time+Math.max(0,now-last)/1000*Number(el('speed').value))%model().seconds;
      const next=Math.round(time/model().seconds*(model().frames-1));
      if(next!==frame) {frame=next;render();}
    }
    last=now;requestAnimationFrame(advance);
  }
  el('play').onclick=()=>{if(!running && frame===model().frames-1){frame=0;time=0;render();}setPlaying(!running);};
  el('seek').oninput=e=>seek(Number(e.target.value));
  el('prev').onclick=()=>seek(frame-1);el('next').onclick=()=>seek(frame+1);
  el('rig').onchange=render;
  el('speed').onchange=()=>{last=performance.now();};
  for(const id of Object.keys(info)) el(id).onclick=()=>{if(id!==active) select(id);};
  new ResizeObserver(()=>{if(active && document.documentElement.dataset.ready){align();render();}}).observe(el('made').parentElement);
  document.addEventListener('keydown',event=>{
    if(el('play').disabled || event.target.matches('input,select,button,summary,a'))return;
    if(event.key==='ArrowLeft'||event.key==='ArrowRight'){event.preventDefault();seek(frame+(event.key==='ArrowLeft'?-1:1));}
    if(event.code==='Space'){event.preventDefault();el('play').click();}
  });
  select('bird');requestAnimationFrame(advance);
})();
