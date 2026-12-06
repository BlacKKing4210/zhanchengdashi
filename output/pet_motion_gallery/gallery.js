(() => {
  'use strict';
  const el=id=>document.getElementById(id);
  const {actions,describe,duration,load,draw}=window.PetGalleryMotion;
  const palette={
    火:['#f2dfc8','#f8ead8','#aa5931'],水:['#dbe9e6','#edf3ed','#3c766e'],
    草:['#e4e9cf','#edf0e1','#617d46'],土:['#e9dfcf','#f4ecdb','#926e46'],
    电:['#e7e1ed','#f0eaf3','#766093'],
  };
  const rigs=[];
  const buttons=new Map();
  let action='idle',phase=0,period=1,playing=false,last=0,lastDraw=-1,ready=false,selected=null;
  let request=0;
  let lastPaint=-1;
  let chosen=null, clipSheets=new Map();

  function gridPose(rig,t,uniform){
    const item=clipSheets.get(rig.form.asset);
    const ctx=rig.canvas.getContext('2d'), w=rig.canvas.width,h=rig.canvas.height;
    if(!item){draw(ctx,w,h,rig,action,t,{uniform});return;}
    const {clip,image}=item,{times,cols}=clip;
    let lo=0,hi=times.length-1;
    while(lo<hi){const mid=(lo+hi)>>1;if(times[mid]<t)lo=mid+1;else hi=mid;}
    const frame=lo>0&&t-times[lo-1]<times[lo]-t?lo-1:lo;
    const scale=uniform?.93/(.79+rig.form.stage*.037):1;
    ctx.clearRect(0,0,w,h);
    ctx.drawImage(image,(frame%cols)*clip.w,Math.floor(frame/cols)*clip.h,clip.w,clip.h,
      w*.5+(clip.x-w*.5)*scale,h*.82+(clip.y-h*.82)*scale,clip.w*scale,clip.h*scale);
  }

  function setPlay(run){
    playing=run;
    last=performance.now();
    const text=run?'暂停':phase>=1?'重播':'播放';
    el('play').textContent=text;
    el('play').ariaLabel=text;
    el('detail-play').textContent=text;
  }

  function paint(){
    const elapsed=phase*period;
    const uniform=el('uniform').checked;
    for(const rig of rigs){
      const t=['idle','move'].includes(action)?phase:Math.min(1,elapsed/duration(rig,action));
      gridPose(rig,t,uniform);
    }
    if(selected){
      const canvas=el('enlarged');
      draw(canvas.getContext('2d'),canvas.width,canvas.height,selected,action,
        ['idle','move'].includes(action)?phase:Math.min(1,elapsed/duration(selected,action)),{joints:el('joints').checked});
    }
    el('seek').value=Math.round(phase*1000);
    el('count').value=Math.round(phase*100)+'%';
    lastPaint=phase;
  }

  function animationFrame(now){
    if(playing){
      phase+=Math.max(0,now-last)*Number(el('speed').value)/(period*1000);
      if(phase>=1){
        if(el('loop').checked)phase%=1;
        else {phase=1;setPlay(false);}
      }
      // A single clock drives all shapes, including offscreen rows. Cap rendering
      // work independent of display refresh and keep the stopwatch continuous.
      if(now-lastDraw>=28 || !playing){
        paint();
        lastDraw=now;
      }
    }
    last=now;
    request=requestAnimationFrame(animationFrame);
  }

  async function setAction(next){
    const token=Symbol(next);
    chosen=token;
    setPlay(false);
    if(next!==action||clipSheets.size===0){
      el('status').textContent='正在载入动作…';
      const entries=await Promise.all(rigs.filter(r=>!r.prior).map(async rig=>{
        const clip=window.PetPreviewClips[rig.form.asset+'/'+next];
        try{
          const image=new Image();image.src=clip.src;await image.decode();
          return [rig.form.asset,{image,clip}];
        }catch{return [rig.form.asset,null];} // Use this rig's live joints if the sheet cannot load.
      }));
      if(chosen!==token)return;
      clipSheets=new Map(entries);
    }
    el('status').textContent='';
    action=next;
    period=Math.max(...rigs.map(rig=>duration(rig,action)));
    phase=0;
    el('loop').checked=['idle','move'].includes(action);
    for(const [key,button] of buttons)button.ariaPressed=String(key===action);
    paint();
    setPlay(true);
  }

  function replay(){
    if(!ready)return;
    phase=0;
    paint();
    setPlay(true);
  }

  function toggle(){
    if(!ready)return;
    if(!playing&&phase>=1)replay();
    else setPlay(!playing);
  }

  function openDetail(rig){
    selected=rig;
    const {pet,form,prior}=rig;
    el('detail-title').textContent=pet.name+' · 第 '+form.stage+' 阶 · '+form.title;
    el('detail-action').textContent=buttons.get(action).textContent;
    const beats=el('attack-beats');
    beats.replaceChildren();
    if(action==='attack'){
      const clip=prior?.clips.attack;
      const events=clip?null:window.PetAttackPoses.events(pet);
      const stops=clip?clip.beats.map(beat=>[beat.label,beat.t]):
        [['蓄力',events.windup],...events.contacts.map((v,i)=>[events.contacts.length>1?'命中 '+(i+1):'命中',v]),['收势',events.catch]];
      for(const [name,local] of stops){
        const button=document.createElement('button');button.type='button';button.textContent=name;
        button.onclick=()=>{setPlay(false);phase=local*duration(rig,action)/period;paint();};
        beats.append(button);
      }
    }
    const original=el('reference');
    draw(original.getContext('2d'),original.width,original.height,rig,action,0,{original:true});
    el('parts').replaceChildren(...(prior?prior.parts:form.parts).map(part=>{
      const tile=document.createElement('figure'), image=new Image(), title=document.createElement('figcaption');
      title.textContent=part.label||part.name;
      image.alt=title.textContent;
      image.src=prior?'../stage_one_motion/'+part.src:form.asset+'/'+part.id+'.png';
      tile.append(image,title);
      return tile;
    }));
    el('detail').showModal();
    paint();
  }

  function addRow(pet){
    const [tag,scene,stroke]=palette[pet.element];
    const row=document.createElement('section');
    row.id=pet.id;
    row.className='pet-row';
    row.style.setProperty('--label',tag);
    row.style.setProperty('--scene',scene);
    row.style.setProperty('--accent',stroke);
    const caption=document.createElement('div'),family=document.createElement('small');
    const name=document.createElement('h2'),route=document.createElement('p');
    caption.className='pet-name';
    family.textContent=pet.element+'系';
    name.textContent=pet.name;
    route.textContent=pet.route;
    caption.append(family,name,route);
    row.append(caption);
    for(const form of pet.forms){
      const cell=document.createElement('button'),canvas=document.createElement('canvas'),text=document.createElement('span');
      cell.type='button';
      cell.className='pet-cell';
      cell.dataset.pet=pet.id;
      cell.dataset.stage=form.stage;
      cell.ariaLabel=`${pet.name}第 ${form.stage} 阶，${form.title}`;
      canvas.width=230;
      canvas.height=150;
      text.textContent=form.title;
      const rig=describe(pet,form);
      rig.canvas=canvas;
      cell.onclick=()=>{if(ready)openDetail(rig);};
      rigs.push(rig);
      cell.append(canvas,text);
      row.append(cell);
    }
    el('matrix').append(row);
  }

  async function start(){
    for(const [key,name] of actions){
      const button=document.createElement('button');
      button.type='button';
      button.dataset.action=key;
      button.textContent=name;
      button.disabled=true;
      button.onclick=()=>setAction(key);
      buttons.set(key,button);
      el('actions').append(button);
    }
    const groups=new Set();
    for(const pet of window.PetMotionRoster){
      if(!groups.has(pet.element)){
        const link=document.createElement('a');
        link.href='#'+pet.id;
        link.textContent=pet.element+'系';
        el('pets').append(link);
        groups.add(pet.element);
      }
      addRow(pet);
    }
    await Promise.all(rigs.map(load));
    await setAction('idle');
    ready=true;
    document.documentElement.dataset.ready='true';
    el('status').textContent='';
    for(const button of buttons.values())button.disabled=false;
    el('play').disabled=false;
    el('restart').disabled=false;
    request=requestAnimationFrame(animationFrame);
  }

  el('play').onclick=el('detail-play').onclick=toggle;
  el('restart').onclick=el('detail-replay').onclick=replay;
  el('seek').oninput=event=>{phase=Number(event.target.value)/1000;setPlay(false);paint();};
  el('uniform').onchange=el('joints').onchange=()=>{if(ready)paint();};
  el('dark-mat').onchange=event=>document.querySelector('.detail-views').classList.toggle('dark',event.target.checked);
  el('compact').onchange=event=>document.body.classList.toggle('compact',event.target.checked);
  el('close').onclick=()=>el('detail').close();
  el('detail').addEventListener('close',()=>{selected=null;});
  addEventListener('pagehide',()=>cancelAnimationFrame(request));
  addEventListener('pageshow',event=>{if(event.persisted&&ready){last=performance.now();request=requestAnimationFrame(animationFrame);}});
  window.PetMotionGallery={state:()=>({action,phase,lastPaint,playing,ready,period,count:rigs.length})};
  start().catch(error=>{el('status').textContent='画面载入失败。'+error.message;console.error(error);});
})();
