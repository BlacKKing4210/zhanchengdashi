// node tools/pet_motion_gallery/bake_previews.cjs [--jobs 3]
// Bake the same 230 x 150 CPU skin frames that the live player draws, without
// loading gallery UI, existing previews, a GPU context or an HTTP server.
const assert = require('node:assert/strict');
const fs = require('node:fs/promises');
const {existsSync} = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const {pathToFileURL} = require('node:url');
const {createHash} = require('node:crypto');
const bundled = path.join(os.homedir(),'.cache/codex-runtimes/codex-primary-runtime/dependencies/node/node_modules');
const paths = [__dirname,process.cwd(),bundled];
const {chromium} = require(require.resolve('playwright',{paths}));
const sharp = require(require.resolve('sharp',{paths}));
const output = path.resolve(__dirname,'../../output/pet_motion_gallery');
const sources = ['roster.js','attacks.js','skin-data.js','skin.js','motion.js'];
const chrome = process.env.CHROME_PATH || [
  process.env.ProgramFiles && path.join(process.env.ProgramFiles,'Google/Chrome/Application/chrome.exe'),
  chromium.executablePath()
].find(file=>file && existsSync(file));
const arg = process.argv.indexOf('--jobs');
const jobs = arg>=0 ? Number(process.argv[arg+1]) : 3;
assert(Number.isInteger(jobs) && jobs>0 && jobs<=8,'--jobs accepts 1 through 8');
const digest = data => createHash('sha256').update(data).digest('hex');

async function bakePage(browser) {
  const page=await browser.newPage({viewport:{width:230,height:150},deviceScaleFactor:1});
  const url=pathToFileURL(path.join(output,'index.html')).href;
  // Supply an isolated harness at the real page URL. Relative references keep
  // working and no production HTML, file-security setting or network changes.
  const scripts=sources.map(file=>'<script src="'+file+'"></script>').join('');
  await page.route(url,route=>route.fulfill({status:200,contentType:'text/html',
    body:'<!doctype html><meta charset="utf-8">'+scripts}));
  await page.goto(url,{waitUntil:'load'});
  await page.evaluate(()=>{
    if(!window.PetGalleryMotion || !window.PetSkinData)throw Error('Missing live renderer inputs');
  });
  return page;
}

async function loadForm(page,asset){
  return page.evaluate(async key=>{
    const pet=PetMotionRoster.find(p=>p.forms.some(f=>f.asset===key));
    const form=pet.forms.find(f=>f.asset===key);
    const rig=PetGalleryMotion.describe(pet,form);
    await PetGalleryMotion.load(rig);
    window.bakingRig=rig;
    return PetGalleryMotion.actions.map(([id])=>id);
  },asset);
}

async function rasterise(page,action){
  return page.evaluate(clip=>{
    const width=230,height=150,rig=window.bakingRig;
    const duration=PetGalleryMotion.duration(rig,clip);
    const samples=Math.ceil(duration*24);
    const timeSet=new Set(Array.from({length:samples+1},(_,i)=>Number((i/samples).toFixed(7))));
    if(clip==='attack'){
      for(const t of Object.values(PetAttackPoses.events(rig.pet)).flat())timeSet.add(t);
    }
    const times=[...timeSet].sort((a,b)=>a-b);
    const canvas=document.createElement('canvas');
    canvas.width=width;canvas.height=height;
    const ctx=canvas.getContext('2d',{willReadFrequently:true});
    let xmin=width,ymin=height,xmax=-1,ymax=-1;
    const frames=[];
    for(const time of times){
      PetGalleryMotion.draw(ctx,width,height,rig,clip,time,{uniform:false,joints:false,live:true});
      const frame=ctx.getImageData(0,0,width,height);
      const a=frame.data;
      for(let i=3;i<a.length;i+=4){
        if(a[i]===0)continue;
        const pixel=(i-3)/4,x=pixel%width,y=(pixel/width)|0;
        if(x<xmin)xmin=x;if(x>xmax)xmax=x;if(y<ymin)ymin=y;if(y>ymax)ymax=y;
      }
      frames.push(frame);
    }
    if(xmax<xmin)throw Error('Empty clip: '+rig.form.asset+'/'+clip);
    const x=Math.max(0,xmin-2),y=Math.max(0,ymin-2);
    const w=Math.min(width,xmax+3)-x,h=Math.min(height,ymax+3)-y;
    const cols=Math.min(Math.ceil(Math.sqrt(frames.length*h/w)),Math.floor(4096/w));
    const rows=Math.ceil(frames.length/cols);
    if(cols*w>4096 || rows*h>4096)throw Error('Preview exceeds texture size');
    const sheet=document.createElement('canvas');
    sheet.width=w*cols;sheet.height=h*rows;
    const atlas=sheet.getContext('2d');
    frames.forEach((frame,i)=>atlas.putImageData(frame,(i%cols)*w-x,Math.floor(i/cols)*h-y,x,y,w,h));
    return {x,y,w,h,cols,times,png:sheet.toDataURL('image/png').split(',')[1]};
  },action);
}

async function saveClip(page,asset,action){
  const {png,...clip}=await rasterise(page,action);
  const reference=Buffer.from(png,'base64');
  // Every approximation is tested against the actual source, including the
  // thin coloured contours. Keep a lossless sheet if 4:2:0 filtering damages it.
  const before=await sharp(reference).ensureAlpha().raw().toBuffer();
  let webp=await sharp(reference).webp({quality:92,alphaQuality:100,smartSubsample:true,effort:3}).toBuffer();
  let quality=comparePixels(before,await sharp(webp).ensureAlpha().raw().toBuffer());
  let lossless=false;
  if(quality.alphaError || quality.visibleMean>6 || quality.visibleP95>20 || quality.opaqueP99>28){
    webp=await sharp(reference).webp({lossless:true,effort:3}).toBuffer();
    quality=comparePixels(before,await sharp(webp).ensureAlpha().raw().toBuffer());
    assert(!quality.alphaError && quality.visibleMean===0,'Lossless round trip failed');
    lossless=true;
  }
  const src=asset+'/preview-'+action+'.webp';
  const file=path.join(output,src);
  const temp=file+'.work-'+process.pid;
  await fs.writeFile(temp,webp);
  await fs.rename(temp,file);
  return [asset+'/'+action,{src,...clip},webp.length,quality,lossless];
}

function comparePixels(source,decoded){
  assert.equal(source.length,decoded.length);
  const all=new Uint32Array(256),opaque=new Uint32Array(256);
  let alphaError=0,count=0,opaqueCount=0,sum=0;
  for(let i=0;i<source.length;i+=4){
    const alpha=source[i+3];
    alphaError=Math.max(alphaError,Math.abs(alpha-decoded[i+3]));
    if(!alpha)continue;
    for(let j=0;j<3;j++){
      const error=Math.abs(source[i+j]-decoded[i+j]);
      all[error]++;sum+=error;count++;
      if(alpha>=180){opaque[error]++;opaqueCount++;}
    }
  }
  function percentile(hist,rank){
    let total=0;
    for(let i=0;i<hist.length;i++){total+=hist[i];if(total>=rank)return i;}
  }
  return {alphaError,visibleMean:sum/count,visibleP95:percentile(all,count*.95),
    opaqueP99:percentile(opaque,opaqueCount*.99)};
}

async function main(){
  const snap=await Promise.all(sources.map(async file=>digest(await fs.readFile(path.join(output,file)))));
  const browser=await chromium.launch({executablePath:chrome,headless:true});
  try{
    const pages=await Promise.all(Array.from({length:jobs},()=>bakePage(browser)));
    const queue=await pages[0].evaluate(()=>PetMotionRoster.flatMap(p=>p.forms.filter(f=>!f.existing).map(f=>f.asset)));
    const entries=[];
    let done=0;
    await Promise.all(pages.map(async page=>{
      for(let asset=queue.shift();asset;asset=queue.shift()){
        const actions=await loadForm(page,asset);
        for(const action of actions)entries.push(await saveClip(page,asset,action));
        done++;
        if(done%8===0)console.log('Baked '+done+' forms');
      }
    }));
    for(let i=0;i<sources.length;i++)assert.equal(digest(await fs.readFile(path.join(output,sources[i]))),snap[i],
      'Live renderer changed while baking: '+sources[i]+'. Rerun to bake consistent sheets.');
    entries.sort((a,b)=>a[0].localeCompare(b[0],'en'));
    const manifest=Object.fromEntries(entries.map(([key,value])=>[key,value]));
    const file=path.join(output,'previews.js');
    const result='window.PetPreviewClips='+JSON.stringify(manifest)+';\n';
    await fs.writeFile(file+'.work-'+process.pid,result);
    await fs.rename(file+'.work-'+process.pid,file);
    console.log(JSON.stringify({forms:done,sheets:entries.length,frames:entries.reduce((n,e)=>n+e[1].times.length,0),
      webpBytes:entries.reduce((n,e)=>n+e[2],0),manifestBytes:Buffer.byteLength(result),
      losslessFallbacks:entries.filter(e=>e[4]).length,maxAlphaError:Math.max(...entries.map(e=>e[3].alphaError)),
      worstVisibleMean:Math.max(...entries.map(e=>e[3].visibleMean)),
      worstVisibleP95:Math.max(...entries.map(e=>e[3].visibleP95)),worstOpaqueP99:Math.max(...entries.map(e=>e[3].opaqueP99))}));
  }finally{await browser.close();}
}
main().catch(error=>{console.error(error);process.exitCode=1;});
