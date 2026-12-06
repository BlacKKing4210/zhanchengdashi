// node tools/pet_motion_gallery/check_joints.cjs --baseline <old output folder> [--capture <png>]
// To recover the comparison baseline, extract output/pet_motion_gallery and
// output/stage_one_motion from commit 1cca66d into a temporary directory.
// Run against immutable old artwork and the current player. Each image below
// comes from the player's actual canvas after its UI receives a seek event.
const assert = require('node:assert/strict');
const fs = require('node:fs');
const http = require('node:http');
const os = require('node:os');
const path = require('node:path');
const bundled = path.join(os.homedir(),'.cache','codex-runtimes','codex-primary-runtime','dependencies','node','node_modules');
const {chromium} = require(require.resolve('playwright',{paths:[__dirname,process.cwd(),bundled]}));
const repo = path.resolve(__dirname,'../..');
const args = process.argv.slice(2);
const option = key => args.includes(key) ? args[args.indexOf(key)+1] : null;
const baseline = path.resolve(option('--baseline') || path.join(repo,'temp/pet-motion-repair/baseline/output'));
const current = path.join(repo,'output');
const capture = option('--capture');
const actions = ['idle','move','attack','spawn','celebrate','hurt','defeat'];
const examples = [
  ['待机','P009-A',4,'idle',.53],['移动','P021-A',5,'move',.24],['攻击','P027-B',5,'attack',.38],
  ['登场','P008-C',3,'spawn',.26],['庆祝','P003-A',1,'celebrate',.42],
  ['受击','P016-B',3,'hurt',.16],['倒地','P001-A',4,'defeat',.83],
];
const focus = [
  ['四阶角蛙','P051-A',4,'attack',.54],['四阶陆龟','P019-B',4,'attack',.54],
  ['五阶蝙蝠','P041-A',5,'attack',.38],
];
const chicken = [['起势',0],['蓄力',.27],['踢啄',.38],['收势',.78]];

function serve() {
  const roots={before:baseline,after:current};
  return http.createServer((req,res)=>{
    const url=new URL(req.url,'http://localhost');
    const [,group,...rest]=decodeURIComponent(url.pathname).split('/');
    const root=roots[group];
    if(!root){res.writeHead(404).end();return;}
    const file=path.resolve(root,...rest);
    if(!file.startsWith(root+path.sep)||!fs.existsSync(file)||!fs.statSync(file).isFile()){
      res.writeHead(404).end();return;
    }
    const types={'.html':'text/html;charset=utf-8','.js':'text/javascript','.png':'image/png','.css':'text/css'};
    res.writeHead(200,{'content-type':types[path.extname(file)]||'application/octet-stream'});
    fs.createReadStream(file).on('error',()=>res.destroy()).pipe(res);
  });
}

// Connected regions are measured on transparent renders; a CSS or painted stage
// is never segmented by a guessed color. Highlights, yellow eyes and white toes
// remain foreground. The soft contact shadow is below the alpha threshold.
function topology(canvas) {
  const {width:w,height:h}=canvas;
  const p=canvas.getContext('2d').getImageData(0,0,w,h).data;
  const mask=new Uint8Array(w*h),seen=new Uint8Array(w*h),queue=new Int32Array(w*h);
  let area=0;
  for(let i=0;i<mask.length;i++){mask[i]=Number(p[4*i+3]>=105);area+=mask[i];}
  const holes=[],islands=[],holeBounds=[];
  for(let start=0;start<mask.length;start++){
    if(seen[start])continue;
    const fg=mask[start];
    let a=0,b=1,edge=false,l=w,r=-1,top=h,bottom=-1;
    queue[0]=start;seen[start]=1;
    while(a<b){
      const i=queue[a++],x=i%w,y=Math.floor(i/w);
      l=Math.min(l,x);r=Math.max(r,x);top=Math.min(top,y);bottom=Math.max(bottom,y);
      if(!x||!y||x===w-1||y===h-1)edge=true;
      for(let yy=Math.max(0,y-1);yy<=Math.min(h-1,y+1);yy++){
        for(let xx=Math.max(0,x-1);xx<=Math.min(w-1,x+1);xx++){
          if(!fg && xx!==x && yy!==y)continue;
          const j=yy*w+xx;
          if(!seen[j]&&mask[j]===fg){queue[b++]=j;seen[j]=1;}
        }
      }
    }
    if(fg)islands.push(b);
    else if(!edge){
      holes.push(b);
      if(b>=Math.max(9,area*.0015))holeBounds.push({pixels:b,box:[l,top,r+1,bottom+1]});
    }
  }
  const norm=xs=>xs.filter(n=>n>=Math.max(9,area*.0015)).sort((a,b)=>b-a).map(n=>n/area);
  return {area,holes:norm(holes),holeBounds:holeBounds.sort((a,b)=>b.pixels-a.pixels),islands:norm(islands).slice(1)};
}

function increase(frame,rest,key) {
  // The neutral art already includes some true openings such as a curved shell,
  // or intentionally separated droplets. Match by area rank before measuring
  // excess. This is a topology warning, not a claim that every hole is a tear.
  return frame[key].reduce((sum,a,i)=>sum+Math.max(0,a-(rest[key][i]||0)),0);
}

async function visit(page,url) {
  const errors=[];
  page.on('pageerror',e=>errors.push(e.message));
  await page.goto(url);
  await page.waitForFunction(()=>window.PetMotionGallery?.state().ready,null,{timeout:60000});
  await page.addScriptTag({content:'window.jointTopology='+topology.toString()});
  if(await page.evaluate(()=>PetMotionGallery.state().playing))await page.locator('#play').click();
  return errors;
}
async function loadedAction(page,action){
  await page.waitForFunction(key=>window.PetMotionGallery.state().action===key
    && document.getElementById('status').textContent.trim()===''
    && document.querySelector('[data-action="'+key+'"]').getAttribute('aria-pressed')==='true',action,{timeout:60000});
}
async function detail(page,id,stage,action,t,options={}) {
  const cell=page.locator('.pet-cell[data-pet="'+id+'"][data-stage="'+stage+'"]');
  const last=page.jointDetail;
  if(!last||last.id!==id||last.stage!==stage||last.action!==action){
    if(await page.locator('#detail').evaluate(d=>d.open))await page.locator('#close').click();
    if(await page.evaluate(()=>PetMotionGallery.state().action)!==action)
      await page.locator('[data-action="'+action+'"]').click();
    await loadedAction(page,action);
    await cell.click();
    page.jointDetail={id,stage,action};
  }
  return page.evaluate(({id,stage,action,t,options})=>{
    const pet=PetMotionRoster.find(p=>p.id===id),form=pet.forms[stage-1];
    const rig=PetGalleryMotion.describe(pet,form);
    const s=PetMotionGallery.state();
    const clipTime=PetGalleryMotion.duration(rig,action);
    const seek=document.getElementById('seek');
    const globalPhase=action==='idle'||action==='move'?t:t*clipTime/s.period;
    seek.value=String(Math.round(globalPhase*1000));seek.dispatchEvent(new Event('input',{bubbles:true}));
    const canvas=document.getElementById('enlarged');
    let viewBounds=null;
    if(options.image){
      const w=canvas.width,h=canvas.height;
      const data=canvas.getContext('2d').getImageData(0,0,w,h).data;
      let l=w,r=0,top=h,b=0;
      for(let y=0;y<h;y++)for(let x=0;x<w;x++){
        if(data[(y*w+x)*4+3]<26)continue;
        l=Math.min(x,l);r=Math.max(x,r);top=Math.min(y,top);b=Math.max(y,b);
      }
      viewBounds=[l,top,r+1,b+1];
    }
    return {id,stage,action,t,title:form.title,phase:Number(seek.value)/1000,
      ...(options.measure?{shape:jointTopology(canvas)}:{}),
      ...(options.image?{png:canvas.toDataURL('image/png'),viewBounds}:{})};
  },{id,stage,action,t,options});
}

async function checkAll(page) {
  const results={};
  for(const action of actions){
    await page.locator('[data-action="'+action+'"]').click();
    await loadedAction(page,action);
    let visible=0;
    for(const t of [.20,.54]){
      const counts=await page.evaluate(t=>{
        const seek=document.getElementById('seek');seek.value=String(t*1000);
        seek.dispatchEvent(new Event('input',{bubbles:true}));
        return Array.from(document.querySelectorAll('.pet-cell canvas'),canvas=>{
          const d=canvas.getContext('2d').getImageData(0,0,canvas.width,canvas.height).data;
          let count=0;
          for(let i=3;i<d.length;i+=4){if(d[i]>=105)count++;}
          return count;
        });
      },t);
      assert.equal(counts.length,50);
      assert(counts.every(x=>x>60),'空白角色 '+action+' '+t);
      visible+=counts.length;
    }
    results[action]=visible;
  }
  return results;
}

async function collect(page,all) {
  const result={all:all?await checkAll(page):null,chicken:[],focus:[],examples:[],diagnostics:[]};
  const inspect=[['P027-B',5],...focus.map(a=>[a[1],a[2]])];
  for(const [id,stage] of inspect){
    const rest=(await detail(page,id,stage,'attack',0,{measure:true})).shape;
    const frames=[];
    for(const t of [.14,.27,.33,.38,.42,.46,.54,.63,.78]){
      const pose=await detail(page,id,stage,'attack',t,{measure:true});
      assert(pose.shape.area>500,'详情没有可读轮廓 '+id);
      frames.push({t,holes:increase(pose.shape,rest,'holes'),detached:increase(pose.shape,rest,'islands')});
    }
    result.diagnostics.push({id,stage,frames});
    if(id==='P027-B'){
      const coil=await detail(page,id,stage,'attack',.27,{measure:true,image:true});
      result.roosterCoil={rest:rest.holeBounds,coil:coil.shape.holeBounds,image:coil.png};
    }
    if(id==='P051-A'||id==='P019-B'){
      // Also revisit the reported mid-clip contact during every non-attack
      // motion, in case the break is specific to a gait or landing action.
      for(const action of actions.filter(a=>a!=='attack')){
        const key=(await detail(page,id,stage,action,.54,{measure:true})).shape;
        result.diagnostics.push({id,stage,action,frames:[{t:.54,
          holes:increase(key,rest,'holes'),detached:increase(key,rest,'islands')}]});
      }
    }
  }
  for(const [label,t] of chicken){
    result.chicken.push({...await detail(page,'P027-B',5,'attack',t,{image:true}),label});
  }
  for(const [label,id,stage,action,t] of focus){
    result.focus.push({...await detail(page,id,stage,action,t,{image:true}),label});
  }
  if(all)for(const [label,id,stage,action,t] of examples){
    result.examples.push({...await detail(page,id,stage,action,t,{image:true}),label});
  }
  return result;
}

async function sheet(page,before,after,out) {
  // Each comparison keeps its source viewport, background and zoom identical
  // between old and new. A second dark strip tests the edge contrast visually.
  const groups=[[...before.chicken,...after.chicken],...before.focus.map((f,i)=>[f,after.focus[i]])];
  for(const group of groups){
    const mins=group.map(f=>f.viewBounds);
    const l=Math.max(0,Math.min(...mins.map(p=>p[0]))-14),top=Math.max(0,Math.min(...mins.map(p=>p[1]))-14);
    const r=Math.min(420,Math.max(...mins.map(p=>p[2]))+14),b=Math.min(300,Math.max(...mins.map(p=>p[3]))+14);
    for(const frame of group){
      frame.png=await page.evaluate(async({src,l,top,r,b})=>{
        const img=new Image();img.src=src;await img.decode();
        const c=document.createElement('canvas');c.width=r-l;c.height=b-top;
        c.getContext('2d').drawImage(img,l,top,c.width,c.height,0,0,c.width,c.height);
        return c.toDataURL();
      },{src:frame.png,l,top,r,b});
    }
  }
  const wrapImage=(frame,cls='')=>`<div class="shot ${cls}"><img src="${frame.png}" alt=""></div>`;
  const foot=(text,small='')=>`<div class="caption"><b>${text}</b><small>${small}</small></div>`;
  const chickenRow=(label,list)=>`<div class="sequence"><strong>${label}</strong>${list.map(f=>wrapImage(f)).join('')}</div>`;
  const focusCards=after.focus.map((f,i)=>`<article>${foot(f.label,'攻击 '+Math.round(f.t*100)+'%')}<div class="pair">${wrapImage(before.focus[i])}${wrapImage(f)}</div><div class="pair labels"><span>修复前</span><span>修复后</span></div></article>`).join('');
  const actions=after.examples.map(f=>`<article>${wrapImage(f,'dark')}${foot(f.label,f.title)}</article>`).join('');
  const html=`<!doctype html><meta charset="utf-8"><style>
  *{box-sizing:border-box} body{margin:0;background:#f3f1e8;color:#203d34;font:16px 'Microsoft YaHei UI','Microsoft YaHei',sans-serif}
  main{width:1480px;margin:0;padding:38px 48px 31px}header{display:flex;align-items:end;justify-content:space-between;border-bottom:2px solid #819485;padding-bottom:16px}
  h1{font-size:38px;line-height:1.2;margin:0;letter-spacing:2px}header span{color:#536d60;font-size:17px}h2{font-size:21px;margin:21px 0 10px}
  .sequence,.timing{display:grid;grid-template-columns:110px repeat(4,1fr);gap:7px;align-items:center}
  .timing{text-align:center;color:#52685b;font-size:15px;font-weight:600;margin:6px 0}
  .sequence{margin-bottom:6px}.sequence strong{font-size:19px;color:#38574a}
  .shot{height:148px;background:#e2e8da;display:flex;align-items:center;justify-content:center;border-radius:6px;overflow:hidden}
  .shot img{display:block;object-fit:contain;height:100%;width:100%}
  .cases{display:grid;grid-template-columns:repeat(3,1fr);gap:12px}.cases article{background:#29453c;border-radius:8px;padding:10px 12px 6px}
  .cases .shot,.dark{background:#29453c}.cases .shot{height:149px}.cases .caption{color:#fff7df}.cases small,.labels{color:#c8d5c5}
  .pair{display:grid;grid-template-columns:repeat(2,1fr);text-align:center;gap:4px}.pair .shot:first-child{border-right:1px solid #526c5d;border-radius:0}
  .labels{font-size:13px;padding-bottom:4px}.caption{display:flex;align-items:baseline;justify-content:space-between;font-size:16px}.caption small{font-size:13px;font-weight:400}
  .actions{display:grid;grid-template-columns:repeat(7,1fr);gap:8px}.actions .shot{height:111px}.actions .caption{margin:6px 3px 0}.actions small{color:#536d60}
  footer{border-top:1px solid #b7c4b4;padding-top:10px;color:#5d7367;font-size:13px;margin-top:20px}</style><main>
  <header><h1>宠物动作 · 关节对照</h1><span>来自实际浏览器画布</span></header>
  <h2>五阶公鸡 · 攻击</h2><div class="timing"><span></span>${after.chicken.map(f=>`<span>${f.label}　${Math.round(f.t*100)}%</span>`).join('')}</div>
  ${chickenRow('修复前',before.chicken)}${chickenRow('修复后',after.chicken)}
  <h2>关节细看</h2><div class="cases">${focusCards}</div>
  <h2>七个动作</h2><div class="actions">${actions}</div>
  <footer>百分比为各角色的攻击进度。修复前后以相同进度、相同画布取帧。浅底便于看重叠轮廓，深底便于看露白和边缘。</footer></main>`;
  await page.setViewportSize({width:1480,height:1200});
  await page.setContent(html);
  await page.evaluate(()=>Promise.all(Array.from(document.images,img=>img.decode())));
  fs.mkdirSync(path.dirname(out),{recursive:true});
  await page.locator('main').screenshot({path:out});
}

async function main(){
  const old=path.join(baseline,'pet_motion_gallery','index.html');
  assert(fs.existsSync(old),'旧版资料缺失，请通过 --baseline 指定含 pet_motion_gallery 的 output 路径');
  assert.notEqual(fs.realpathSync(baseline),fs.realpathSync(current),'前后两份资料不能是同一目录');
  const server=serve();await new Promise(resolve=>server.listen(0,'127.0.0.1',resolve));
  let browser;
  try {
    const exe=process.env.CHROME_PATH||[process.env.ProgramFiles&&path.join(process.env.ProgramFiles,'Google/Chrome/Application/chrome.exe'),chromium.executablePath()].find(v=>v&&fs.existsSync(v));
    browser=await chromium.launch({executablePath:exe});
    const port=server.address().port;
    const collectGroup=async key=>{
      const page=await browser.newPage({viewport:{width:1320,height:900},deviceScaleFactor:1});
      const errors=await visit(page,'http://127.0.0.1:'+port+'/'+key+'/pet_motion_gallery/index.html');
      const data=await collect(page,key==='after');
      assert.deepEqual(errors,[],key+' 浏览器脚本错误');await page.close();return data;
    };
    const [before,after]=await Promise.all([collectGroup('before'),collectGroup('after')]);
    console.log('rooster 27% transparent components in 420x300 detail',after.roosterCoil.coil);
    if(process.env.PET_JOINT_RAW)fs.writeFileSync(process.env.PET_JOINT_RAW,Buffer.from(after.roosterCoil.image.split(',')[1],'base64'));
    const peak=(d,k)=>Math.max(...d.frames.map(f=>f[k]));
    const peakAt=(d,k)=>d.frames.find(frame=>frame[k]===peak(d,k)).t;
    const pct=v=>+(100*v).toFixed(2);
    for(let i=0;i<after.diagnostics.length;i++){
      const a=after.diagnostics[i],b=before.diagnostics[i];
      console.log(a.id,a.stage,a.action||'attack','new enclosed % old/current',pct(peak(b,'holes')),pct(peak(a,'holes')),
        'peak t',peakAt(a,'holes'),'new detached % old/current',pct(peak(b,'detached')),pct(peak(a,'detached')),
        'peak t',peakAt(a,'detached'));
    }
    console.log('seven action UI samples',after.all);
    if(capture){
      const target=path.resolve(capture);assert.equal(path.extname(target).toLowerCase(),'.png');
      const page=await browser.newPage();await sheet(page,before,after,target);await page.close();
    }
    // Flag a newly exposed large background hole or a complete disconnected limb
    // beyond what exists in that animal's neutral pose and previous movement.
    for(let i=0;i<after.diagnostics.length;i++){
      const a=after.diagnostics[i],b=before.diagnostics[i];
      for(const key of ['holes','detached']){
        assert(peak(a,key)<Math.max(.045,peak(b,key)+.02),
          a.id+' stage '+a.stage+' '+(a.action||'attack')+' '+key+' excess '+pct(peak(a,key))+'%');
      }
    }
  }finally{if(browser)await browser.close();await new Promise(res=>server.close(res));}
}
main().catch(e=>{console.error(e);process.exitCode=1});
