// node check.cjs [capture directory], with Playwright on NODE_PATH.
const {chromium}=require('playwright');
const assert=require('node:assert/strict');
const fs=require('node:fs');
const path=require('node:path');
const {createHash}=require('node:crypto');
const {pathToFileURL}=require('node:url');
const root=path.resolve(__dirname,'../../output/stage_one_motion');
const snapshots=process.argv[2]&&path.resolve(process.argv[2]);
if(snapshots)fs.mkdirSync(snapshots,{recursive:true});
const actions=['idle','move','attack','spawn','celebrate','hurt','defeat'];
const digest=bytes=>createHash('sha256').update(bytes).digest('hex');

async function review(page,key){
  await page.locator('#'+key).click();
  await page.waitForFunction(k=>document.documentElement.dataset.ready===k,key);
  const parts=await page.locator('#gallery img').evaluateAll(async items=>{
    await Promise.all(items.map(i=>i.decode()));
    return items.map(i=>i.naturalWidth*i.naturalHeight);
  });
  assert(parts.length>=4&&parts.every(n=>n>4));
  const rig=await page.locator('#riglink').getAttribute('href');assert(fs.statSync(path.join(root,rig)).size>500);
  const source=await page.locator('#artlink').getAttribute('href');assert(fs.statSync(path.join(root,source)).size>500);
  const actor=await page.evaluate(k=>{
    const data=window.StageActors[k];
    return {title:data.title,parts:data.parts.length,clips:data.clips};
  },key);
  assert.deepEqual(Object.keys(actor.clips).sort(), [...actions].sort());
  await page.locator('#parts summary').click();
  assert(await page.locator('#gallery img').first().isVisible());
  await page.locator('#parts summary').click();
  const go=async frame=>page.locator('#seek').evaluate((s,n)=>{s.value=n;s.dispatchEvent(new Event('input'));},frame);
  const scene=page.locator('#motion');
  const screenshot=()=>scene.screenshot();
  const save=(name,png)=>{if(snapshots)fs.writeFileSync(path.join(snapshots,key+'-'+name+'.png'),png);};
  save('source',await page.locator('#source').screenshot());
  const report={};
  const extremes=new Set();
  for(const action of actions){
    const button=page.locator(`[data-clip="${action}"]`);
    await page.locator('#speed').selectOption('1');
    await button.click();
    const clip=actor.clips[action];
    assert.equal(await button.getAttribute('aria-pressed'),'true');
    assert.equal(await page.locator('#move').innerText(),clip.move);
    assert.equal(await page.locator('#loop').isChecked(),clip.loop);
    const poses=new Set();
    for(const [i,beat] of clip.beats.entries()){
      await page.locator('#beats button').nth(i).click();
      assert.equal(Number(await page.locator('#seek').inputValue()),Math.round(beat.t*clip.lastFrame));
      const png=await screenshot();
      poses.add(digest(png));
      save(action+'-beat-'+i,png);
    }
    assert(poses.size>=3,key+' '+action+' needs distinct poses');
    await go(0);const first=digest(await screenshot());
    await go(clip.lastFrame);const last=digest(await screenshot());
    if(clip.loop)assert.equal(first,last,key+' '+action+' loop seam');
    if(action==='defeat')assert.notEqual(first,last,key+' defeat must hold a new pose');
    await go(Math.floor(clip.lastFrame/2));extremes.add(digest(await screenshot()));
    if(!clip.loop){
      await go(clip.lastFrame-2);
      await page.locator('#play').click();
      await page.waitForFunction(()=>document.querySelector('#play').textContent==='重播');
      assert.equal(Number(await page.locator('#seek').inputValue()),clip.lastFrame);
      await page.locator('#play').click();
      await page.waitForFunction(()=>Number(document.querySelector('#seek').value)<4);
    }else{
      await go(clip.lastFrame-2);
      await page.locator('#play').click();
      await page.waitForFunction(()=>Number(document.querySelector('#seek').value)<4);
      assert.equal(await page.locator('#play').innerText(),'暂停');
    }
    report[action]={...clip,differentKeyPoses:poses.size};
  }
  assert.equal(extremes.size,actions.length,key+' clips must be distinct');
  await page.locator('[data-clip="attack"]').click();
  const data=actor.clips.attack;
  await go(4);await page.locator('#next').click();assert.equal(await page.locator('#seek').inputValue(),'5');
  await page.locator('#prev').click();assert.equal(await page.locator('#seek').inputValue(),'4');
  for(const speed of ['1','.5']){
    await go(0);await page.locator('#speed').selectOption(speed);
    await page.locator('#play').click();await page.waitForFunction(()=>Number(document.querySelector('#seek').value)>=4);
    await page.locator('#play').click();
  }
  await go(Math.floor(data.lastFrame/2));const normal=await screenshot();
  await page.locator('#rig').check();const overlay=await screenshot();assert(!overlay.equals(normal));
  save('bones',overlay);
  await page.locator('#rig').uncheck();
  for(const width of ['80','64']){
    await page.locator('#size').selectOption(width);
    const small=await screenshot();
    assert(!small.equals(normal));
    save(width+'px',small);
  }
  await page.locator('#size').selectOption('0');
  return {title:actor.title,parts:actor.parts,rig,source,clips:report};
}
(async()=>{
  const browser=await chromium.launch({executablePath:process.env.CHROME_PATH||undefined});
  try{
    const page=await browser.newPage({viewport:{width:1040,height:950},deviceScaleFactor:1});
    const errors=[];page.on('pageerror',e=>errors.push(e.message));
    await page.goto(pathToFileURL(path.join(root,'index.html')).href);
    const report={};
    for(const id of ['gecko','jelly'])report[id]=await review(page,id);
    await page.setViewportSize({width:360,height:780});
    assert(await page.evaluate(()=>document.documentElement.scrollWidth<=innerWidth));
    assert.deepEqual(errors,[]);
    if(snapshots)fs.writeFileSync(path.join(snapshots,'review.json'),JSON.stringify(report,null,2));
    console.log(JSON.stringify(report,null,2));
  }finally{await browser.close();}
})().catch(e=>{console.error(e);process.exitCode=1});
