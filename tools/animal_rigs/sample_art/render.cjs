// Render the selected closed SVG paths with libvips/librsvg through Sharp.
const sharp=require('sharp');
const fs=require('node:fs');
const path=require('node:path');
const dir=process.argv[2];
const layers=JSON.parse(fs.readFileSync(path.join(dir,'manifest.json'),'utf8'));
(async()=>{
  for(const layer of layers.layers){
    const art=path.join(dir,layer.file.replace('.png','.svg'));
    const [w,h]=layers.size;
    await sharp(art,{density:288}).resize(w,h,{fit:'fill'}).png().toFile(path.join(dir,layer.file));
    fs.unlinkSync(art);
  }
})().catch(e=>{console.error(e);process.exitCode=1});
