// node check.cjs [capture directory], with Playwright on NODE_PATH.
const {chromium}=require('playwright');
const assert=require('node:assert/strict');
const fs=require('node:fs');
const path=require('node:path');
const {pathToFileURL}=require('node:url');
const root=path.resolve(__dirname,'../../output/stage_one_motion');
const snapshots=process.argv[2]&&path.resolve(process.argv[2]);
if(snapshots)fs.mkdirSync(snapshots,{recursive:true});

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
  const data=await page.evaluate(k=>{
    const a=window.StageActors[k];
    return {title:a.title,move:a.move,seconds:a.seconds,beats:a.beats,parts:a.parts.length,last:Number(seek.max)};
  },key);
  await page.locator('#parts summary').click();
  assert(await page.locator('#gallery img').first().isVisible());
  await page.locator('#parts summary').click();
  const go=async frame=>page.locator('#seek').evaluate((s,n)=>{s.value=n;s.dispatchEvent(new Event('input'));},frame);
  await go(4);await page.locator('#next').click();assert.equal(await page.locator('#seek').inputValue(),'5');
  await page.locator('#prev').click();assert.equal(await page.locator('#seek').inputValue(),'4');
  for(const speed of ['1','.5']){
    await go(0);await page.locator('#speed').selectOption(speed);
    await page.locator('#play').click();await page.waitForFunction(()=>Number(seek.value)>=4);
    await page.locator('#play').click();
  }
  await go(0);
  if(snapshots)await page.locator('#source').screenshot({path:path.join(snapshots,key+'-source.png')});
  const images=new Set();
  for(const [i,beat] of data.beats.entries()){
    await page.locator('#beats button').nth(i).click();
    assert.equal(Number(await page.locator('#seek').inputValue()),Math.round(beat.t*data.last));
    const png=await page.locator('#motion').screenshot();
    images.add(require('node:crypto').createHash('sha256').update(png).digest('hex'));
    if(snapshots)fs.writeFileSync(path.join(snapshots,key+'-beat-'+i+'.png'),png);
  }
  assert(images.size>=3,'Expected at least three visibly different key poses');
  await go(Math.floor(data.last/2));const normal=await page.locator('#motion').screenshot();
  await page.locator('#rig').check();const overlay=await page.locator('#motion').screenshot();assert(!overlay.equals(normal));
  if(snapshots)fs.writeFileSync(path.join(snapshots,key+'-bones.png'),overlay);
  await page.locator('#rig').uncheck();
  for(const width of ['80','64']){
    await page.locator('#size').selectOption(width);
    const small=await page.locator('#motion').screenshot();
    assert(!small.equals(normal));
    if(snapshots)fs.writeFileSync(path.join(snapshots,key+'-'+width+'px.png'),small);
  }
  await page.locator('#size').selectOption('0');
  return {...data,rig,source,differentKeyPoses:images.size};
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
