// Run with Node: check.cjs [--captures directory]. The HTML is opened via file:.
const assert = require("node:assert/strict");
const fs = require("node:fs");
const os = require("node:os");
const path = require("node:path");
const {pathToFileURL} = require("node:url");

function dependency(name) {
  const bundled = path.join(os.homedir(), ".cache", "codex-runtimes", "codex-primary-runtime",
    "dependencies", "node", "node_modules", name);
  return require(require.resolve(name, {paths:[process.cwd(), __dirname, path.dirname(bundled)]}));
}
const {chromium} = dependency("playwright");
const {PNG} = dependency("pngjs");
const project = path.resolve(__dirname, "../..");
const entry = pathToFileURL(path.join(project,"output/tata_motion_trial/index.html")).href;
const captureFlag = process.argv.indexOf("--captures");
const captureDirectory = captureFlag < 0 ? null : path.resolve(process.argv[captureFlag + 1]);
const specs = [
  {id:"dog", label:"DogElectric", frames:71, keyframes:[0,7,55]},
  {id:"bird", label:"Bird", frames:27, keyframes:[0,8,17]}
];
const chrome = process.env.CHROME_PATH || [
  process.env.ProgramFiles && path.join(process.env.ProgramFiles,"Google/Chrome/Application/chrome.exe"),
  process.env["ProgramFiles(x86)"] && path.join(process.env["ProgramFiles(x86)"],"Microsoft/Edge/Application/msedge.exe"),
  chromium.executablePath()
].find(p => p && fs.existsSync(p));

async function seekTo(page, frame) {
  await page.locator("#seek").evaluate((slider,value) => {
    slider.value = value;
    slider.dispatchEvent(new Event("input",{bubbles:true}));
  }, frame);
  await page.evaluate(() => new Promise(requestAnimationFrame));
}

async function checkControls(page, spec) {
  await page.locator("#" + spec.id).click();
  await page.waitForFunction(max => document.documentElement.dataset.ready === "1" &&
    Number(document.querySelector("#seek").max) === max, spec.frames - 1);
  await seekTo(page, 4);
  const poses = () => page.evaluate(async () => {
    await new Promise(requestAnimationFrame);
    return Promise.all(["original","made"].map(async id => {
      const canvas=document.getElementById(id),gl=canvas.getContext("webgl2");
      const rgba=new Uint8Array(canvas.width*canvas.height*4);
      gl.readPixels(0,0,canvas.width,canvas.height,gl.RGBA,gl.UNSIGNED_BYTE,rgba);
      const digest=new Uint8Array(await crypto.subtle.digest("SHA-256",rgba));
      return Array.from(digest).join(".");
    }));
  });
  const initial=await poses();
  await page.locator("#next").click();
  assert.equal(await page.locator("#seek").inputValue(),"5","下一帧");
  assert((await poses()).every((value,i)=>value!==initial[i]),"下一帧应同时推进两个角色");
  await page.locator("#prev").click();
  assert.equal(await page.locator("#seek").inputValue(),"4","上一帧");
  assert.deepEqual(await poses(),initial,"上一帧应恢复两边的前一姿势");
  const disclosure = page.locator("#parts");
  if (await disclosure.evaluate(node => node.open)) await disclosure.locator("summary").click();
  await disclosure.locator("summary").click();
  assert(await disclosure.evaluate(node => node.open), "部件查看按钮应展开");
  await disclosure.locator("img").first().waitFor({state:"visible"});
  const partNames = await disclosure.locator("img").evaluateAll(async images => {
    await Promise.all(images.map(img => img.decode()));
    return images.filter(img => img.naturalWidth && img.naturalHeight && img.getBoundingClientRect().width)
      .map(img => img.getAttribute("src"));
  });
  assert(new Set(partNames).size >= 4, "部件画册应有多张不同的透明图");
  await disclosure.locator("summary").click();

  const madeFrames = await page.evaluate(async () => {
    const digest = async () => {
      const node = document.getElementById("made"), gl = node.getContext("webgl2");
      const pixels = new Uint8Array(node.width*node.height*4);
      gl.readPixels(0,0,node.width,node.height,gl.RGBA,gl.UNSIGNED_BYTE,pixels);
      return Array.from(new Uint8Array(await crypto.subtle.digest("SHA-256", pixels))).join(".");
    };
    const toggle = document.querySelector("#rig");
    if(toggle.checked) toggle.click();
    await new Promise(requestAnimationFrame);
    const before = await digest();
    toggle.click();
    await new Promise(requestAnimationFrame);
    return {before, after:await digest(), checked:toggle.checked};
  });
  assert(madeFrames.checked, "骨骼叠加开关应响应");
  if (madeFrames.before === madeFrames.after) {
    // A sibling canvas or SVG overlay also meets the visual requirement.
    const isOn = await page.locator("#made").locator("..").screenshot();
    await page.locator("#rig").uncheck();
    const isOff = await page.locator("#made").locator("..").screenshot();
    assert(!isOn.equals(isOff), "骨骼叠加应改变角色所在画面");
  } else await page.locator("#rig").uncheck();
  return partNames.length;
}

async function inspectFrames(page, spec) {
  return page.evaluate(async ({frames,keyframes,capture}) => {
    const canvases = ["original","made"].map(id => document.getElementById(id));
    const contexts = canvases.map(canvas => canvas.getContext("webgl2"));
    if (contexts.some(gl => !gl)) throw Error("比较页缺少 WebGL 2 画布");
    const groups = canvases.map(() => ({hashes:[],minArea:Infinity,edgeFrames:[],bounds:[],ioErrors:[]}));
    const screenshots = [];
    for(let i=0;i<frames;i++) {
      const slider = document.getElementById("seek");
      slider.value = i;
      slider.dispatchEvent(new Event("input",{bubbles:true}));
      await new Promise(requestAnimationFrame);
      if (Number(slider.value) !== i) throw Error("逐帧查看时播放未暂停，帧号 " + i);
      for (let side=0;side<canvases.length;side++) {
        const canvas=canvases[side], gl=contexts[side], result=groups[side];
        const w=canvas.width, h=canvas.height, pixel=new Uint8Array(w*h*4);
        gl.readPixels(0,0,w,h,gl.RGBA,gl.UNSIGNED_BYTE,pixel);
        const error=gl.getError();
        if(error) result.ioErrors.push([i,error]);
        const hash=new Uint8Array(await crypto.subtle.digest("SHA-256",pixel));
        result.hashes.push(Array.from(hash,b=>b.toString(16).padStart(2,"0")).join(""));
        let count=0,x0=w,y0=h,x1=-1,y1=-1;
        for(let y=0;y<h;y++)for(let x=0;x<w;x++) {
          if(!pixel[(y*w+x)*4+3])continue;
          count++; x0=Math.min(x0,x);y0=Math.min(y0,y);x1=Math.max(x1,x);y1=Math.max(y1,y);
        }
        result.minArea=Math.min(result.minArea,count);
        if(count && (!x0||!y0||x1===w-1||y1===h-1))result.edgeFrames.push(i);
        result.bounds.push([x0,y0,x1,y1]);
        if(capture && keyframes.includes(i))screenshots.push({side,frame:i,data:canvas.toDataURL("image/png").split(",")[1]});
      }
    }
    return {groups,screenshots};
  },{frames:spec.frames,keyframes:spec.keyframes,capture:Boolean(captureDirectory)});
}

function writeSheet(spec, images) {
  if (!captureDirectory) return;
  fs.mkdirSync(captureDirectory,{recursive:true});
  const records=images.map(item=>({...item,image:PNG.sync.read(Buffer.from(item.data,"base64"))}));
  const w=Math.max(...records.map(r=>r.image.width)),h=Math.max(...records.map(r=>r.image.height));
  const sheet=new PNG({width:w*spec.keyframes.length,height:h*2});
  for(let p=0;p<sheet.data.length;p+=4)sheet.data.set([226,224,205,255],p);
  for (const {side,frame,image} of records) {
    const dx=spec.keyframes.indexOf(frame)*w+Math.floor((w-image.width)/2),dy=side*h+Math.floor((h-image.height)/2);
    for(let y=0;y<image.height;y++)for(let x=0;x<image.width;x++) {
      const si=(y*image.width+x)*4,di=((dy+y)*sheet.width+dx+x)*4,alpha=image.data[si+3]/255;
      for(let k=0;k<3;k++)sheet.data[di+k]=Math.round(alpha*image.data[si+k]+(1-alpha)*sheet.data[di+k]);
    }
  }
  fs.writeFileSync(path.join(captureDirectory,spec.id+"-paired-keyframes.png"),PNG.sync.write(sheet));
}

async function checkSpeed(page) {
  const intervals={};
  for(const value of ["1","0.5"]) {
    await page.locator("#speed").selectOption({value:await page.locator("#speed").evaluate((select,v)=>
      Array.from(select.options).find(o=>Number(o.value)===Number(v)).value,value)});
    await seekTo(page,0);
    await page.locator("#play").click();
    const sample=await page.evaluate(async () => {
      const initial=performance.now(), slider=document.getElementById("seek"), start=Number(slider.value);
      // Use animation time rather than a fixed sleep: software GPU frame rate can vary.
      return new Promise((resolve,reject) => {
        function poll() {
          if(Number(slider.value)-start>=7)return resolve(performance.now()-initial);
          if(performance.now()-initial>5000)return reject(Error("点击播放后时间轴未推进"));
          requestAnimationFrame(poll);
        }
        requestAnimationFrame(poll);
      });
    });
    await page.locator("#play").click();
    const frozen=await page.locator("#seek").inputValue();
    await page.waitForTimeout(150);
    assert.equal(await page.locator("#seek").inputValue(),frozen,"暂停后保持当前帧");
    intervals[value]=Math.round(sample);
  }
  assert(intervals["0.5"] > intervals["1"] * 1.3,"半速播放的实际帧间隔应更长 "+JSON.stringify(intervals));
  return intervals;
}

async function main() {
  const browser = await chromium.launch({executablePath:chrome,args:["--use-gl=angle","--use-angle=swiftshader","--enable-unsafe-swiftshader"]});
  try {
    const page=await browser.newPage({viewport:{width:1240,height:900},deviceScaleFactor:1});
    const errors=[];page.on("pageerror",error=>errors.push(error.message));
    await page.goto(entry);
    await page.waitForFunction(()=>document.documentElement.dataset.ready==="1",undefined,{timeout:40000});
    const output={entry, browser:browser.version(), samples:[]};
    for(const spec of specs) {
      const parts=await checkControls(page,spec);
      const {groups,screenshots}=await inspectFrames(page,spec);
      const sides=groups.map((group,i)=>{
        const name=i?"试作":"原版";
        assert(group.minArea>20,name+" 有空帧");
        assert.equal(group.edgeFrames.length,0,name+" 有像素到达边缘，第 "+group.edgeFrames.join(",")+" 帧");
        assert.equal(group.ioErrors.length,0,name+" WebGL 错误");
        const unique=new Set(group.hashes).size;
        assert(unique>4,name+" 整段动作的不同画面过少");
        return {name,unique,frames:group.hashes.length,firstLastEqual:group.hashes[0]===group.hashes.at(-1),
          minArea:group.minArea,edgeFrames:group.edgeFrames};
      });
      const distinct=groups[0].hashes.filter((hash,i)=>hash!==groups[1].hashes[i]).length;
      assert(distinct===spec.frames,"试作画面与原版重复");
      writeSheet(spec,screenshots);
      output.samples.push({actor:spec.label,parts,sides,distinct});
    }
    output.playbackMs=await checkSpeed(page);
    for(const width of [390,320,1240]) {
      await page.setViewportSize({width,height:width>400?900:844});
      await page.evaluate(()=>new Promise(requestAnimationFrame));
      const metrics=await page.evaluate(()=>({viewport:innerWidth,width:document.documentElement.scrollWidth,
        canvases:["original","made"].map(id=>{const r=document.getElementById(id).getBoundingClientRect();return [r.width,r.height]})}));
      assert(metrics.width<=metrics.viewport+1,"横向滚动 "+JSON.stringify(metrics));
      for(const size of metrics.canvases)assert(size[0]>60&&size[1]>60,"动画画布尺寸无效");
      if(captureDirectory && width!==320)await page.screenshot({path:path.join(captureDirectory,"viewport-"+width+".png"),fullPage:true});
    }
    assert.deepEqual(errors,[],"浏览器错误");
    console.log(JSON.stringify(output,null,2));
  } finally {await browser.close();}
}
main().catch(error=>{console.error(error);process.exitCode=1;});
