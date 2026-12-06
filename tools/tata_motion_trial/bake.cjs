// node bake.cjs [dog|bird]. Set NODE_PATH to a Playwright installation.
// Compile original layered artwork and editable actor.js poses into a scaled
// texture atlas, indexed triangles, and one RGBA-half vertex row per frame.
const fs = require('node:fs');
const path = require('node:path');
const {chromium} = require('playwright');
const root = path.resolve(__dirname, '../../output/tata_motion_trial');
const names = process.argv.slice(2);
const ids = names.length ? names : ['dog','bird'];
if (ids.some(id=>!['dog','bird'].includes(id))) throw Error('Unknown sample');

async function bakeInPage({id, frameCount}) {
  const actor=window.TRIAL_ACTORS[id];
  await actor.load();
  const ctx=document.createElement('canvas').getContext('2d');
  const frames=Array.from({length:frameCount},(_,f)=>TrialMesh.capture(actor,f/(frameCount-1),ctx));
  const textures=new Map(), slots=new Map(), elements=[], drawRanges=[];
  const atlasSize=1024, gutter=3;
  const atlas=document.createElement('canvas'); atlas.width=atlas.height=atlasSize;
  const brush=atlas.getContext('2d');
  brush.imageSmoothingEnabled=true; brush.imageSmoothingQuality='high';
  let left=gutter, top=gutter, shelf=0, vertexCount=0;
  // At 2x the display size these parts retain their painted edge on a Retina screen.
  for (const {image} of frames.flat()) {
    if (textures.has(image.src)) continue;
    const factor=Math.min(1,236/Math.max(image.width,image.height));
    const w=Math.max(1,Math.round(image.width*factor)), h=Math.max(1,Math.round(image.height*factor));
    if (left+w+gutter>atlasSize) {left=gutter;top+=shelf+2*gutter;shelf=0;}
    if (top+h+gutter>atlasSize) throw Error('Atlas overflow');
    brush.drawImage(image,left,top,w,h);
    textures.set(image.src,{x:left,y:top,w,h});
    left+=w+2*gutter;shelf=Math.max(shelf,h);
  }
  const uv=[];
  const rows=frames.map(frame=>{
    const counts=new Map(), entries=[];
    const start=elements.length;
    for (const draw of frame) {
      const src=draw.image.src, sequence=counts.get(src)||0;
      counts.set(src,sequence+1);
      const key=src+'#'+sequence, tex=textures.get(src);
      if (!slots.has(key)) {
        const offset=vertexCount;
        slots.set(key,{offset, uv:Array.from(draw.uv)});
        vertexCount+=draw.uv.length/2;
        for(let i=0;i<draw.uv.length;i+=2) uv.push((tex.x+draw.uv[i]*tex.w)/atlasSize,(tex.y+draw.uv[i+1]*tex.h)/atlasSize);
      }
      const slot=slots.get(key);
      if (slot.uv.length!==draw.points.length || slot.uv.some((v,i)=>v!==draw.uv[i])) throw Error('Animated topology needs a separate slot: '+key);
      if (draw.alpha>0) for(const index of draw.triangles) elements.push(slot.offset+index);
      entries.push({start:slot.offset, xy:draw.points, alpha:draw.alpha});
    }
    drawRanges.push([start,elements.length-start]);
    return entries;
  });
  if(vertexCount>=65536) throw Error('Vertex index overflow');
  const floats=new Float32Array(vertexCount*frameCount*4);
  rows.forEach((row,frame)=>row.forEach(({start,xy,alpha})=>{
    for(let i=0;i<xy.length;i+=2) {
      const dest=(frame*vertexCount+start+i/2)*4;
      floats[dest]=xy[i];floats[dest+1]=xy[i+1];floats[dest+2]=alpha;
    }
  }));
  const half=new Uint16Array(floats.length);
  // All authored values are finite and well inside the binary16 normal range.
  for(let i=0;i<floats.length;i++) {
    const v=Math.abs(floats[i]);if (!Number.isFinite(v)||v>65504) throw Error('Invalid pose');
    let bits;
    if(v<2**-14) bits=Math.round(v*2**24);
    else {const exponent=Math.floor(Math.log2(v));bits=(exponent+15)*1024+Math.round((v/2**exponent-1)*1024);}
    half[i]=bits|(floats[i]<0?0x8000:0);
  }
  // Repeated frame index orders share one span; visibility and draw order can vary per pose.
  const orders=new Map(), compact=[], ranges=[];
  for(const [start,count] of drawRanges) {
    const values=elements.slice(start,start+count), key=values.join(',');
    if(!orders.has(key)) {orders.set(key,[compact.length,count]);compact.push(...values);}
    ranges.push(orders.get(key));
  }
  function base64(view) {
    const bytes=new Uint8Array(view.buffer,view.byteOffset,view.byteLength);
    let str=''; for(let i=0;i<bytes.length;i+=8192) str+=String.fromCharCode(...bytes.subarray(i,i+8192));
    return btoa(str);
  }
  return {frames:frameCount,vertices:vertexCount,slots:slots.size,seconds:actor.seconds,
    atlas:atlas.toDataURL('image/png'), uv:base64(new Float32Array(uv)), indices:base64(new Uint16Array(compact)), ranges,
    vat:base64(half)};
}
async function main() {
  const installed=[process.env.CHROME_PATH,'C:/Program Files/Google/Chrome/Application/chrome.exe'].find(p=>p&&fs.existsSync(p));
  const browser=await chromium.launch(installed?{executablePath:installed}:{});
  try {
    for(const id of ids) {
      const page=await browser.newPage();
      // Intercept all requests inside Playwright; no listener or server is needed.
      await page.route('http://studio.test/**', route=>{
        const name=decodeURIComponent(new URL(route.request().url()).pathname).slice(1);
        if(!name) return route.fulfill({contentType:'text/html',body:'<!doctype html><meta charset=utf-8>'});
        const file=path.resolve(root,name);
        if (!file.startsWith(root+path.sep)) return route.abort();
        return route.fulfill({path:file});
      });
      await page.goto('http://studio.test/');
      await page.addScriptTag({url:'mesh.js'});await page.addScriptTag({url:id+'/actor.js'});
      const data=await page.evaluate(bakeInPage,{id,frameCount:id==='dog'?71:27});
      const zlib=require('node:zlib');
      data.vat=zlib.gzipSync(Buffer.from(data.vat,'base64')).toString('base64');
      fs.writeFileSync(path.join(root,id,'baked.js'),'window.TRIAL_BAKED.'+id+'='+JSON.stringify(data)+';\n');
      console.log(id,data.frames+' frames',data.vertices+' vertices',data.slots+' slots');
      await page.close();
    }
  } finally {await browser.close();}
}
main().catch(e=>{console.error(e);process.exitCode=1});
