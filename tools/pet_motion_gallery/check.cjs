// Browser acceptance for the 10 species x 5 forms comparison. From the repository
// root: node tools/pet_motion_gallery/check.cjs [--capture <temporary directory>]
const assert = require("node:assert/strict");
const fs = require("node:fs");
const http = require("node:http");
const os = require("node:os");
const path = require("node:path");
const {pathToFileURL} = require("node:url");
const output = path.resolve(__dirname, "../../output");
const gallery = "/pet_motion_gallery/index.html";
const actions = ["idle", "move", "attack", "spawn", "celebrate", "hurt", "defeat"];
const phaseSamples = [0, 0.14, 0.33, 0.46, 0.62, 0.80, 1];
const bundled = path.join(os.homedir(), ".cache", "codex-runtimes", "codex-primary-runtime", "dependencies", "node", "node_modules");
const {chromium} = require(require.resolve("playwright", {paths:[__dirname,process.cwd(),bundled]}));
const chrome = process.env.CHROME_PATH || [process.env.ProgramFiles && path.join(process.env.ProgramFiles,"Google/Chrome/Application/chrome.exe"),chromium.executablePath()].find(p=>p&&fs.existsSync(p));
const captureFlag = process.argv.indexOf("--capture");
const capture = captureFlag >= 0 ? path.resolve(process.argv[captureFlag+1]) : null;

// file: images are origin-opaque to canvas readback. Serve just the local output
// tree over a random loopback port for pixel measurement, then separately exercise
// the ordinary double-click file: path in a browser without file-security flags.
function serveOutput() {
  return http.createServer((req,res) => {
    const url = new URL(req.url, "http://localhost");
    const requested = path.resolve(output,"." + decodeURIComponent(url.pathname));
    if (!requested.startsWith(output+path.sep)) {res.writeHead(403);res.end();return;}
    const mime = {".html":"text/html;charset=utf-8",".css":"text/css",".js":"text/javascript",".png":"image/png",".webp":"image/webp"};
    fs.stat(requested,(err,stat)=>{
      if(err||!stat.isFile()){res.writeHead(404);res.end();return;}
      res.writeHead(200,{"content-type":mime[path.extname(requested)] || "application/octet-stream"});
      const stream=fs.createReadStream(requested);stream.on("error",()=>res.destroy());stream.pipe(res);
    });
  });
}
async function select(page, action) {
  await page.locator('#actions button[data-action="'+action+'"]').click();
  await page.waitForFunction(action=>window.PetMotionGallery.state().action===action,action);
}
async function pause(page) {
  if (await page.evaluate(()=>window.PetMotionGallery.state().playing)) await page.locator("#play").click();
  await page.waitForFunction(()=>!window.PetMotionGallery.state().playing);
}
async function seek(page, phase) {
  await page.locator("#seek").evaluate((element,phase)=>{
    const min = Number(element.min) || 0, max = Number(element.max) || 100;
    element.value=String(min+(max-min)*phase);
    element.dispatchEvent(new Event("input",{bubbles:true}));
  },phase);
  await page.evaluate(()=>new Promise(requestAnimationFrame));
  return page.evaluate(()=>window.PetMotionGallery.state().phase);
}
async function pixelEvidence(page) {
  return page.evaluate(async captureFailures=>{
    const cells = Array.from(document.querySelectorAll("#matrix .pet-cell"));
    return Promise.all(cells.map(async cell => {
      const canvas=cell.querySelector("canvas"),ctx=canvas.getContext("2d");
      const w=canvas.width,h=canvas.height,data=ctx.getImageData(0,0,w,h).data;
      let dark=0,edge=0;let left=w,right=-1,top=h,bottom=-1;
      const sides=[0,0,0,0];
      for(let y=0;y<h;y++)for(let x=0;x<w;x++){
        const pos=4*(y*w+x);
        // Ground shadows have low alpha. Count actual character line/fill ink.
        if(data[pos+3]<110||Math.min(data[pos],data[pos+1],data[pos+2])>170)continue;
        dark++;left=Math.min(left,x);right=Math.max(right,x);top=Math.min(top,y);bottom=Math.max(bottom,y);
        if(!x||!y||x===w-1||y===h-1){edge++;if(!x)sides[0]++;if(!y)sides[1]++;if(x===w-1)sides[2]++;if(y===h-1)sides[3]++;}
      }
      const digest=await crypto.subtle.digest("SHA-256",data);
      return {key:cell.dataset.pet+"/"+cell.dataset.stage,hash:Array.from(new Uint8Array(digest),v=>v.toString(16).padStart(2,"0")).join(""),
        dark,edge,sides,box:[left,top,right,bottom],w,h,preview:edge&&captureFailures?canvas.toDataURL("image/png"):null};
    }));
  },Boolean(capture));
}
async function checkDetails(page, measurePixels) {
  const cells = page.locator("#matrix .pet-cell");
  const keys = [];
  // Exercise both previous bespoke sources and all generated layer sets.
  for (let i = 0; i < await cells.count(); i++) {
    const cell = cells.nth(i);
    keys.push(await cell.getAttribute("aria-label"));
    await cell.click();
    assert(await page.locator("#detail").evaluate(dialog => dialog.open));
    assert((await page.locator("#detail-title").innerText()).trim());
    const panels = page.locator("#parts img");
    const count = await panels.count();
    assert(count >= 3, "缺少拆件 " + keys.at(-1));
    await page.waitForFunction(() => Array.from(document.querySelectorAll("#parts img")).every(img => img.complete && img.naturalWidth));
    if (i === 0 || i === 48) {
      const joints = page.locator("#joints");
      const view = page.locator("#enlarged");
      const before = measurePixels ? await view.evaluate(canvas => canvas.toDataURL()) : null;
      await joints.check();
      if (measurePixels) assert.notEqual(await view.evaluate(canvas => canvas.toDataURL()), before, "关节切换未改变画面");
      await joints.uncheck();
    }
    await page.locator("#close").click();
  }
  return keys.length;
}
async function checkNarrowScreen(page) {
  await page.setViewportSize({width:390,height:790});
  const layout = await page.evaluate(() => {
    const board = document.querySelector(".board");
    return {body:document.documentElement.scrollWidth,width:innerWidth,board:board.clientWidth,scroll:board.scrollWidth};
  });
  assert(layout.body <= layout.width + 1, "窄屏文档横向溢出");
  assert(layout.scroll > layout.board, "窄屏无法横滑查看后面的形态");
  const last = page.locator("#matrix .pet-cell").last();
  await last.click();
  assert(await page.locator("#detail").evaluate(dialog => dialog.open));
  await page.locator("#close").click();
}
async function inspectPage(page, url, pixels) {
  const errors=[],failures=[];
  const pngSuccess=new Set();
  page.on("pageerror",e=>errors.push(e.message));
  page.on("requestfailed",req=>{if(!req.url().endsWith("/favicon.ico"))failures.push(req.url());});
  page.on("response",res=>{
    if(res.url().toLowerCase().endsWith(".png") && res.ok())pngSuccess.add(new URL(res.url()).pathname);
    if(res.status()>=400 && !res.url().endsWith("/favicon.ico"))failures.push(res.url()+" "+res.status());
  });
  await page.addInitScript(()=>{
    const Builtin=window.Image;const registered=new Set();
    window.Image=new Proxy(Builtin,{construct(cls,args){const im=new cls(...args);registered.add(im);return im;}});
    window.inspectLoadedImages=()=>Array.from(registered).map(im=>({src:im.src,w:im.naturalWidth,h:im.naturalHeight,complete:im.complete}));
  });
  await page.goto(url);
  await page.waitForFunction(()=>document.documentElement.dataset.ready==="true",undefined,{timeout:90000});
  const cells=await page.locator("#matrix .pet-cell").evaluateAll(nodes=>nodes.map(n=>[n.dataset.pet,Number(n.dataset.stage),n.querySelectorAll("canvas").length]));
  assert.equal(cells.length,50);
  assert.equal(new Set(cells.map(c=>c.slice(0,2).join("/"))).size,50);
  const species=Array.from(new Set(cells.map(c=>c[0])));
  assert.equal(species.length,10);
  for(const name of species)assert.deepEqual(cells.filter(c=>c[0]===name).map(c=>c[1]).sort(),[1,2,3,4,5]);
  assert(cells.every(c=>c[2]===1));
  const buttonIds=await page.locator("#actions button[data-action]").evaluateAll(nodes=>nodes.map(n=>n.dataset.action));
  assert.deepEqual([...buttonIds].sort(),[...actions].sort());
  const images=await page.evaluate(()=>window.inspectLoadedImages());
  assert(images.length>50,"应加载完整分件图集");
  assert(images.every(im=>im.complete&&im.w>0&&im.h>0),"存在未解码图像");
  const summary={forms:cells.length,species:species.length,decodedImages:images.length,actions:{},devicePixelRatio:await page.evaluate(()=>devicePixelRatio)};
  const actionSets=new Map(cells.map(c=>[c[0]+"/"+c[1],new Set()]));
  for(const action of actions){
    await select(page,action);
    await pause(page);
    if(!pixels)continue;
    const hashes=new Map(),edge=[],empty=[];let minInk=Infinity;
    for(const phase of phaseSamples){
      const actual=await seek(page,phase);assert(Math.abs(actual-phase)<.015,"相位偏差过大 "+action+" "+phase+" "+actual);
      const samples=await pixelEvidence(page);assert.equal(samples.length,50);
      for(const frame of samples){
        if(!hashes.has(frame.key))hashes.set(frame.key,[]);
        hashes.get(frame.key).push(frame.hash);
        if(frame.dark===0)empty.push([frame.key,phase]);
        if(frame.edge>0){
          edge.push([frame.key,phase,frame.sides]);
          if(frame.preview){fs.mkdirSync(capture,{recursive:true});fs.writeFileSync(path.join(capture,`${frame.key.replace("/","-")}-${action}-${phase}.png`),Buffer.from(frame.preview.split(",")[1],"base64"));}
        }
        minInk=Math.min(minInk,frame.dark);
      }
    }
    const frozen=[...hashes].filter(([,values])=>new Set(values).size<3).map(([key])=>key);
    assert.deepEqual(frozen,[],"动作没有改变角色画布 "+action);
    // Spawn may intentionally start fully hidden. Its interior beat must render.
    assert.deepEqual(empty.filter(([,t])=>action!=="spawn"||t!==0),[],"空白角色 "+action);
    for(const [key,values] of hashes)actionSets.get(key).add(values.join("|"));
    summary.actions[action]={forms:hashes.size,samples:phaseSamples.length,minInk,edge,empty};
  }
  if(pixels){
    const indistinguishable=[...actionSets].filter(([,set])=>set.size!==actions.length).map(([key])=>key);
    assert.deepEqual(indistinguishable,[],"同一形态有两个动作的多相位图像完全相同");
  }
  await select(page,"move");await pause(page);
  await seek(page,.45);await page.locator("#restart").click();
  const reset=await page.evaluate(()=>window.PetMotionGallery.state());assert(reset.phase<.22,"重播未回到开头");
  await pause(page);const options=await page.locator("#speed option").evaluateAll(nodes=>nodes.map(o=>o.value));
  const chosen=options.find(v=>Number(v)===.5);assert(chosen!==undefined);await page.selectOption("#speed",chosen);
  await page.locator("#play").click();const start=await page.evaluate(()=>window.PetMotionGallery.state().phase);
  await page.waitForFunction(start=>Math.abs(window.PetMotionGallery.state().phase-start)>.03,start);await pause(page);
  summary.detailViews=await checkDetails(page,pixels);
  if(capture&&pixels){
    await page.selectOption("#speed",options.find(v=>Number(v)===1));await select(page,"attack");await pause(page);await seek(page,.40);
    await page.evaluate(()=>scrollTo(0,0));await page.evaluate(()=>new Promise(requestAnimationFrame));
    fs.mkdirSync(capture,{recursive:true});await page.screenshot({path:path.join(capture,"gallery-attack.png"),fullPage:true});
    await page.locator("#compact").check();
    await page.evaluate(()=>window.scrollTo(0,0));
    const allVisible=await page.locator(".pet-cell").evaluateAll(cells=>cells.every(cell=>{
      const box=cell.getBoundingClientRect();
      return box.top>=0&&box.bottom<=innerHeight&&box.left>=0&&box.right<=innerWidth;
    }));
    assert(allVisible,"桌面全览应显示完整10行");
    await page.screenshot({path:path.join(capture,"gallery-compact.png")});
    await page.locator("#compact").uncheck();
  }
  await checkNarrowScreen(page);
  await select(page,'attack');
  await page.locator('.pet-cell[data-pet="P027-B"][data-stage="5"]').click();
  for(const [label,key] of [['蓄力','windup'],['命中','contact'],['收势','catch']]){
    await page.locator('#attack-beats').getByRole('button',{name:label,exact:true}).click();
    const atBeat=await page.evaluate(key=>{
      const p=PetMotionRoster.find(p=>p.id==='P027-B'),r=PetGalleryMotion.describe(p,p.forms[4]);
      const state=PetMotionGallery.state();
      return !state.playing && Math.abs(state.phase*state.period-
        PetAttackPoses.events(p)[key]*PetGalleryMotion.duration(r,'attack'))<.00001;
    },key);
    assert(atBeat,'关键姿势定位错误 '+label);
  }
  await page.locator('#dark-mat').check();
  assert.equal(await page.locator('#enlarged').evaluate(c=>getComputedStyle(c).backgroundColor),'rgb(41, 69, 61)');
  await page.locator('#close').click();
  // A previous action's late decode must not rewind a later user choice.
  await page.evaluate(()=>['hurt','spawn','celebrate'].forEach(id=>document.querySelector('[data-action="'+id+'"]').click()));
  await page.waitForFunction(()=>PetMotionGallery.state().action==='celebrate' && !document.getElementById('status').textContent);
  assert.deepEqual(errors,[],"浏览器脚本异常");assert.deepEqual(failures,[],"资源读取失败");
  summary.servedPNGs=pngSuccess.size;return summary;
}
async function main(){
  const server=serveOutput();await new Promise(resolve=>server.listen(0,"127.0.0.1",resolve));
  let browser;
  try{
    browser=await chromium.launch({executablePath:chrome});
    const options={viewport:{width:1320,height:900},deviceScaleFactor:1};
    const page=await browser.newPage(options);
    const served=await inspectPage(page,"http://127.0.0.1:"+server.address().port+gallery,true);await page.close();
    const offline=await browser.newPage(options);
    const file=await inspectPage(offline,pathToFileURL(path.join(output,gallery.slice(1))).href,false);await offline.close();
    console.log(JSON.stringify({browser:browser.version(),served,file},null,2));
    const edges=Object.entries(served.actions).flatMap(([action,state])=>state.edge.map(x=>[action,...x]));
    assert.deepEqual(edges,[],"角色触碰画布边缘");
  }finally{if(browser)await browser.close();await new Promise(resolve=>server.close(resolve));}
}
main().catch(error=>{console.error(error);process.exitCode=1});
