(() => {
  'use strict';

  // Rasterise shared vertices once per pose. The same vertex belongs to both
  // sides of a cut, including adjacent triangles on the upper arm and chest.
  // This origin-clean Canvas2D path also works when the HTML is double-clicked.
  async function prepare(rig, loadImage) {
    const entry = window.PetSkinData[rig.form.asset];
    const atlas = await loadImage('data:image/webp;base64,' + entry.texture);
    const {cols, rows} = entry;
    const jointBytes = Uint8Array.from(atob(entry.weights), c => c.charCodeAt(0));
    const vertices = (cols + 1) * (rows + 1);
    if (jointBytes.length !== vertices * 6) throw Error('Invalid weights: ' + rig.form.asset);
    const uv = new Float32Array(vertices * 2);
    const {width, height} = rig.form;
    for (let row=0, i=0; row<=rows; row++) for (let col=0; col<=cols; col++,i++) {
      uv[i*2] = col*width/cols;
      uv[i*2+1] = row*height/rows;
    }
    const levels = [];
    for (const size of [104, 212, 420]) {
      const k = Math.min(1, size / Math.max(atlas.width, atlas.height/2));
      const w = Math.max(1, Math.round(atlas.width*k));
      const h = Math.max(1, Math.round(atlas.height/2*k));
      const canvas = document.createElement('canvas');
      canvas.width=w; canvas.height=h*2;
      const ctx=canvas.getContext('2d', {willReadFrequently:true});
      ctx.imageSmoothingQuality='high';
      ctx.drawImage(atlas,0,0,w,h*2);
      const data=ctx.getImageData(0,0,w,h*2).data;
      // Premultiply before bilinear filtering to keep a dark or saturated
      // silhouette clean on both the dark and light inspection backgrounds.
      for (let i=0; i<data.length; i+=4) {
        const a=data[i+3]/255;
        if (a<1) {data[i]*=a; data[i+1]*=a; data[i+2]*=a;}
      }
      levels.push({data,w,h});
    }
    const {data,w,h} = levels[0];
    const triangles=[];
    for(let row=0;row<rows;row++)for(let col=0;col<cols;col++){
      let visible=false;
      for(let y=Math.max(0,Math.floor(row*h/rows)-1); !visible&&y<Math.min(h,Math.ceil((row+1)*h/rows)+1); y++)
        for(let x=Math.max(0,Math.floor(col*w/cols)-1);x<Math.min(w,Math.ceil((col+1)*w/cols)+1);x++)
          if(data[(y*w+x)*4+3]){visible=true;break;}
      if(!visible)continue;
      const a=row*(cols+1)+col,b=a+1,c=a+cols+1,d=c+1;
      triangles.push(a,b,d,a,d,c);
    }
    rig.skin={uv, atlas, jointBytes, xy:new Float32Array(vertices*2), levels, triangles:new Uint16Array(triangles),
      cols,rows,surfaces:new Map()};
  }

  function surface(skin,w,h){
    const key=w+'x'+h;
    if(!skin.surfaces.has(key)){
      const canvas=document.createElement('canvas');canvas.width=w;canvas.height=h;
      const ctx=canvas.getContext('2d');
      skin.surfaces.set(key,{canvas,ctx,pixels:ctx.createImageData(w,h)});
    }
    return skin.surfaces.get(key);
  }

  function render(ctx,rig,matrices,k,ankle){
    const skin=rig.skin, {uv,xy,jointBytes,triangles}=skin;
    const w=ctx.canvas.width,h=ctx.canvas.height;
    const {width,height}=rig.form;
    const footprint=k*Math.max(width,height);
    const level=skin.levels[footprint<=113?0:footprint<=225?1:2];
    const {data:tex,w:tw,h:th}=level, under=tw*th*4;
    for(let p=0,j=0;p<uv.length;p+=2,j+=6){
      const x=uv[p],y=uv[p+1];let dx=0,dy=0;
      for(let a=0;a<3;a++){
        const weight=jointBytes[j+3+a]/255;
        if(!weight)continue;
        const idx=jointBytes[j+a],m=matrices[idx];
        let xx=x,yy=y;
        if(ankle&&idx===ankle.index&&y>ankle.y){
          const blend=Math.min(1,(y-ankle.y)/(height*.035));
          const ax=x-ankle.x,ay=y-ankle.y;
          xx+=blend*(ankle.cos*ax-ankle.sin*ay-ax);
          yy+=blend*(ankle.sin*ax+ankle.cos*ay-ay);
        }
        dx+=weight*(m.a*xx+m.c*yy+m.e);
        dy+=weight*(m.b*xx+m.d*yy+m.f);
      }
      xy[p]=dx; xy[p+1]=dy;
    }
    const {canvas,ctx:off,pixels}=surface(skin,w,h);
    const dst=pixels.data;
    dst.fill(0);
    const restArea=width*height/(skin.cols*skin.rows);
    const body=matrices[0], projected=Math.abs(body.a*body.d-body.b*body.c)*restArea;
    for(let i=0;i<triangles.length;i+=3){
      const a=triangles[i]*2,b=triangles[i+1]*2,c=triangles[i+2]*2;
      const ax=xy[a],ay=xy[a+1],bx=xy[b],by=xy[b+1],cx=xy[c],cy=xy[c+1];
      const ex=bx-ax,ey=by-ay,fx=cx-ax,fy=cy-ay,det=ex*fy-ey*fx;
      if(Math.abs(det)<.00001)continue;
      const x0=Math.max(0,Math.ceil(Math.min(ax,bx,cx)-.5)),x1=Math.min(w-1,Math.floor(Math.max(ax,bx,cx)-.5));
      const y0=Math.max(0,Math.ceil(Math.min(ay,by,cy)-.5)),y1=Math.min(h-1,Math.floor(Math.max(ay,by,cy)-.5));
      const ua=uv[a]*tw/width-.5, va=uv[a+1]*th/height-.5;
      const ub=(uv[b]-uv[a])*tw/width,vb=(uv[b+1]-uv[a+1])*th/height;
      const uc=(uv[c]-uv[a])*tw/width,vc=(uv[c+1]-uv[a+1])*th/height;
      // Extension reveals the painted socket. UVs outside the authored
      // overlap have identical front/back colour and keep their original ink.
      const reveal=Math.min(.78,Math.max(0,(det/projected-1.12)*.85));
      const du=fy/det,dv=-ey/det;
      for(let y=y0;y<=y1;y++){
        const line=y+.5-ay;
        let u=((x0+.5-ax)*fy-line*fx)/det;
        let v=(line*ex-(x0+.5-ax)*ey)/det;
        for(let x=x0;x<=x1;x++,u+=du,v+=dv){
          if(u<-.00001||v<-.00001||u+v>1.00001)continue;
          const sx=Math.max(0,Math.min(tw-1,ua+u*ub+v*uc)),sy=Math.max(0,Math.min(th-1,va+u*vb+v*vc));
          const ix=sx|0,iy=sy|0,p=(iy*tw+ix)*4;
          const right=ix+1<tw?p+4:p, down=iy+1<th?tw*4:0;
          const tx=sx-ix,ty=sy-iy;
          const q00=(1-tx)*(1-ty),q10=tx*(1-ty),q01=(1-tx)*ty,q11=tx*ty;
          const alpha=tex[p+3]*q00+tex[right+3]*q10+tex[p+down+3]*q01+tex[right+down+3]*q11;
          const out=(y*w+x)*4;
          if(alpha<1||alpha<dst[out+3]-.5)continue;
          for(let ch=0;ch<3;ch++){
            const source=tex[p+ch]*q00+tex[right+ch]*q10+tex[p+down+ch]*q01+tex[right+down+ch]*q11;
            const back=reveal?tex[p+under+ch]*q00+tex[right+under+ch]*q10+
              tex[p+down+under+ch]*q01+tex[right+down+under+ch]*q11:source;
            dst[out+ch]=(source+(back-source)*reveal)*255/alpha;
          }
          dst[out+3]=alpha;
        }
      }
    }
    off.putImageData(pixels,0,0);
    ctx.save();ctx.resetTransform();ctx.drawImage(canvas,0,0);ctx.restore();
  }

  window.PetGallerySkin={prepare,render};
})();
