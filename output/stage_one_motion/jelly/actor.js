/* P008-C, stage one. Coordinates below refer to the unscaled 167 x 165 source crop.
   The same indexed meshes feed Canvas preview and the editable Rigby work file. */
(() => {
  "use strict";
  const sourceScale=1.18, restBounds=[111.47,104,167*sourceScale,165*sourceScale], lastFrame=44;
  const specs=[
    ["stem_l","左触臂 · 隐藏根部",[20,106,48,142],3,5],
    ["stem_r","右触臂 · 隐藏根部",[119,106,145,141],3,5],
    ["stem_c","中触臂 · 隐藏根部",[74,114,100,147],3,5],
    ["veil","伞腔与身后遮盖",[6,36,159,149],6,5],
    ["face","脸 · 原画表情",[26,50,143,145],6,6],
    ["dome","青色伞身与高光",[5,5,161,94],8,5],
    ["rim","奶油色伞沿",[5,45,161,120],10,6],
    ["left","左触臂",[11,116,58,155],4,5],
    ["right","右触臂",[111,116,158,154],4,5],
    ["center","中触臂",[66,123,110,161],4,5]
  ];
  const parts=specs.map(([id,label])=>({id,label,src:"jelly/"+id+".png"}));
  // Frame, vertical travel, width, height, rim flare, rim curl, trailing reach,
  // tentacle spread, asymmetric tentacle curl, whole-body tilt in degrees.
  const poses=[
    [ 0,  0,1,1,0,0,0,0,0,0],
    [ 3,  0,.98,1.035,-.03,-1,-2,-1,0,-1],
    [ 8,  4,1.19,.70,.10,6,-7,7,1,0],
    [10,  4,1.21,.67,.13,8,-9,9,2,1],
    [12, -7,.93,1.04,-.12,-6,10,-5,-1,-2],
    [13,-29,.84,1.17,-.17,-10,18,-10,-2,-3],
    [15,-55,.92,1.06,-.13,-7,24,-13,-3,-2],
    [18,-71,1.02,.99,-.045,0,18,-8,-2,-1],
    [20,-74,1.075,.95,.065,4,10,-2,1,0],
    [23,-69,1.08,.945,.10,5,-7,9,3,2],
    [26,-53,1.00,1.03,.025,1,-12,14,2,3],
    [29,-23,.96,1.085,-.04,-3,-10,7,-1,2],
    [32,  3,1.105,.86,.07,5,-1,4,-2,0],
    [35,  1,1.02,.985,.03,1,9,-5,-1,-1],
    [37,  0,1,1,0,0,7,-4,1,0],
    [40,  0,1,1,0,0,-2,2,.8,0],
    [44,  0,1,1,0,0,0,0,0,0]
  ];
  const beats=[[0,"悬停"],[10,"合伞蓄力"],[13,"喷弹拉长"],[20,"到顶过拍"],[32,"回落缓冲"],[37,"伞稳臂回"],[44,"回到原位"]].map(([frame,label])=>({t:frame/lastFrame,label}));
  const images={};let loading;
  function load(){
    if(!loading)loading=Promise.all(parts.map(({id,src})=>new Promise((resolve,reject)=>{
      const img=new Image();img.onload=()=>{images[id]=img;resolve()};img.onerror=()=>reject(Error("图件加载失败 "+src));img.src=src;
    }))).catch(e=>{loading=null;throw e});
    return loading;
  }
  function sample(frame){
    const hi=poses.findIndex(p=>p[0]>=frame);
    if(hi<=0)return poses[hi<0?poses.length-1:0];
    const a=poses[hi-1],b=poses[hi],t=(frame-a[0])/(b[0]-a[0]),s=t*t*(3-2*t);
    return a.map((v,i)=>v+(b[i]-v)*s);
  }
  const clamp=v=>Math.max(0,Math.min(1,v));
  function point(id,x,y,p){
    const [,travel,sx,sy,flare,curl,reach,spread,sway,tilt]=p;
    const spreadWeight=clamp((y-65)/33), edge=Math.min(1,Math.abs((x-83.5)/73));
    // Deform the whole hood with the same field at the dome/brim seams.
    // The outward bell roll is concentrated near the sides; the painted eyes keep their spacing.
    let xx=(x-83.5)*sx+(x-83.5)*flare*edge*edge*spreadWeight;
    let yy=(y-146)*sy+curl*edge*edge*spreadWeight;
    const lobe=({stem_l:-1,left:-1,stem_r:1,right:1,stem_c:0,center:0})[id];
    if(lobe!==undefined){
      const rootY=lobe===0?120:111;
      const u=clamp((y-rootY)/(lobe===0?38:42));
      const phase=clamp((p[0]-14)/9)*clamp((34-p[0])/8);
      const lag=lobe===0?1.04:lobe<0?.88:1;
      const w=u*u*(3-2*u);
      yy+=reach*lag*w+sway*lobe*w;
      xx+=lobe*spread*lag*w+(sway+phase*lobe*1.8)*u*u;
      // Contract the root with the bell; the soft bulbs retain thickness under load.
      const compression=clamp((1-sy)/.33), middle=lobe===0?143:136;
      const thickness=lobe===0?.36:.52;
      yy+=(y-middle)*thickness*compression;
      xx-=lobe*(y-middle)*compression*.22;
    }
    const angle=tilt*Math.PI/180,c=Math.cos(angle),s=Math.sin(angle);
    return [210+(xx*c-yy*s)*sourceScale,restBounds[1]+146*sourceScale+travel+(xx*s+yy*c)*sourceScale];
  }
  function grid(cols,rows){
    const uv=[],tris=[],points=[];
    for(let x=0;x<=cols;x++)points.push([x,0]);
    for(let y=1;y<=rows;y++)points.push([cols,y]);
    for(let x=cols-1;x>=0;x--)points.push([x,rows]);
    for(let y=rows-1;y>0;y--)points.push([0,y]);
    const hull=points.length;
    for(let y=1;y<rows;y++)for(let x=1;x<cols;x++)points.push([x,y]);
    const index=new Map(points.map(([x,y],i)=>[y*(cols+1)+x,i]));
    points.forEach(([x,y])=>uv.push(x/cols,y/rows));
    for(let y=0;y<rows;y++)for(let x=0;x<cols;x++){
      const a=y*(cols+1)+x;
      tris.push(...[a,a+1,a+cols+1,a+1,a+cols+2,a+cols+1].map(k=>index.get(k)));
    }
    return {hull,uv,tris};
  }
  const meshes=specs.map(([id,,box,cols,rows])=>({id,box,...grid(cols,rows)}));
  function geometry(phase){
    const p=sample(clamp(phase)*lastFrame);
    return meshes.map(m=>{
      const [l,t,r,b]=m.box,xy=[];
      for(let i=0;i<m.uv.length;i+=2)xy.push(...point(m.id,l+(r-l)*m.uv[i],t+(b-t)*m.uv[i+1],p));
      return {...m,xy};
    });
  }
  // Clip in screen space before the UV-to-world transform. The half-pixel inset
  // correction avoids hairline cracks between adjacent bilinear triangles.
  function triangle(ctx,img,xy,uv,tris,k){
    const a=2*tris[k],b=2*tris[k+1],c=2*tris[k+2];
    const x=xy[a],y=xy[a+1],dx=xy[b]-x,dy=xy[b+1]-y,ex=xy[c]-x,ey=xy[c+1]-y;
    const u=uv[a]*img.width,v=uv[a+1]*img.height,du=uv[b]*img.width-u,dv=uv[b+1]*img.height-v,eu=uv[c]*img.width-u,ev=uv[c+1]*img.height-v;
    const d=du*ev-eu*dv,A=(dx*ev-ex*dv)/d,B=(dy*ev-ey*dv)/d,C=(du*ex-eu*dx)/d,D=(du*ey-eu*dy)/d;
    const mx=(x+xy[b]+xy[c])/3,my=(y+xy[b+1]+xy[c+1])/3;
    ctx.save();ctx.beginPath();
    [a,b,c].forEach((j,i)=>{let xx=xy[j],yy=xy[j+1];const vx=xx-mx,vy=yy-my,length=Math.hypot(vx,vy)||1;
      xx+=.65*vx/length;yy+=.65*vy/length;if(i)ctx.lineTo(xx,yy);else ctx.moveTo(xx,yy);});
    ctx.closePath();ctx.clip();ctx.transform(A,B,C,D,x-A*u-C*v,y-B*u-D*v);ctx.drawImage(img,0,0);ctx.restore();
  }
  const joints={
    bell_root:[83,114],dome:[83,8],rim_left:[14,103],rim_right:[152,103],
    face:[85,95],left_root:[39,118],left_tip:[31,148],
    right_root:[126,118],right_tip:[137,148],center_root:[85,120],center_tip:[89,155]
  };
  function draw(ctx,phase,opts={}){
    if(!images.face)return;
    const p=sample(clamp(phase)*lastFrame);
    for(const m of geometry(phase)){
      const img=images[m.id];
      for(let k=0;k<m.tris.length;k+=3)triangle(ctx,img,m.xy,m.uv,m.tris,k);
    }
    if(opts.rig){
      ctx.save();ctx.lineWidth=1.8;ctx.strokeStyle="#e8496c";ctx.fillStyle="#f5f285";
      const joint=(name)=>{
        const type=name.startsWith("left")?"left":name.startsWith("right")?"right":name.startsWith("center")?"center":"dome";
        return point(type,...joints[name],p);
      };
      for(const chain of [["dome","bell_root","face"],["rim_left","bell_root","rim_right"],["bell_root","left_root","left_tip"],["bell_root","center_root","center_tip"],["bell_root","right_root","right_tip"]]){
        ctx.beginPath();chain.forEach((name,i)=>i?ctx.lineTo(...joint(name)):ctx.moveTo(...joint(name)));ctx.stroke();
      }
      Object.keys(joints).forEach(name=>{const [x,y]=joint(name);ctx.beginPath();ctx.arc(x,y,3.2,0,2*Math.PI);ctx.fill();ctx.stroke()});ctx.restore();
    }
  }
  window.StageActors=window.StageActors||{};
  function heightAboveGround(phase) {
    return Math.max(0,-sample(clamp(phase)*lastFrame)[1]);
  }
  window.StageActors.jelly={title:"小蹦母",move:"压扁蹦起",seconds:lastFrame/30,lastFrame,restBounds,parts,beats,load,draw,geometry,joints,poses,heightAboveGround};
})();
