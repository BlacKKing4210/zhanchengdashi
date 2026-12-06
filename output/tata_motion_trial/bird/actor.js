/* 水滴鸟 · 反翼挑击
   Source pose sheet at 30 Hz. Joint coordinates are local to the load-bearing foot.
   Shape weights and joint values are intentionally editable, before VAT baking. */
(() => {
  "use strict";
  const parts = Object.entries({
    core: "躯干 · 凝视", shout: "躯干 · 鸣击", crest: "水滴冠",
    wing: "近翼 · 折叠", blade: "近翼 · 展翅", back: "远翼",
    foot: "承重豆脚", tuck: "收拢豆脚", tail: "短尾"
  }).map(([id, label]) => ({id, label, src: "bird/" + id + ".png"}));

  const beats = [
    {t:0, label:"凝视"}, {t:4/26, label:"沉身蓄力"}, {t:8/26, label:"蹬地拔起"},
    {t:13/26, label:"反翼挑击"}, {t:19/26, label:"沿弧收翼"},
    {t:22/26, label:"落重缓冲"}, {t:1, label:"站稳"}
  ];
  const keys = [
    // frame, bodyX, hipY, width, height, lean, bodyCurve, tailDeg, crestDeg, foldDeg,
    // blade visibility, blade length, blade angle, blade bend, tucked foot lift, beak switch
    [0,    0, 0, 1, 1, 0, 0,  0, -4,  -3, 0, 0.46,  27,  0,  0, 0],
    [2,    1, 1, 1.04,.95,-1,  2, -3, -1, -11, 0, 0.48,  22,  0,  0, 0],
    [4,    3, 2, 1.10,.86,-2,  6, -9, 11, -27, 0, 0.50,  20,  0,  0, 0],
    [6,    2, 0, 1.04,1.01,0,  5, -15,14, -45, 0, 0.56,   7,  6,  2, 0],
    [7,    1,-7, .94,1.13, 1,  3,  -5,13, -46, 0, 0.62, -14,  9,  9, 0],
    [8,    0,-16,.93,1.27, 2, -2,   5, 4, -38, 0, 0.66, -44, 14, 19, 0],
    [9,   -3,-14,.96,1.25, 4, -4,  13,-8, -28, 1, 0.73, -52, 16, 22, 1],
    [10,  -5,-14,.99,1.27, 6, -5,  16,-17,-20,1, 0.83, -41, 11, 22, 1],
    [12,  -5,-12,1.03,1.25, 6,-5,  14,-20, -14,1, 0.98, -26,  1, 21, 1],
    [14,  -4,-10,1.04,1.24, 6,-4,   9,-11, -13,1, 1.00, -19, -6, 20, 1],
    [17,  -5,-8, 1.02,1.17, 7,-3,   5,-4,  -12,1, 0.96, -15, -8, 18, 1],
    [19,  -7,-4, 1.04,1.02, 8,-1,   1, 2,  -17,1, 0.92,  -9, -7, 13, 1],
    [20,  -6,-1, 1.06,.97,  6, 3,  -7,11,   -25,1, 0.78,  -3, -3,  7, 1],
    [21,  -4, 1, 1.10,.88,  4, 5, -11,14,   -27,0, 0.58,   9,  2,  1, 0],
    [22,  -4, 2, 1.11,.85, 3, 4, -10,13,   -24,0, 0.49,  14,  2,  0, 0],
    [24,  -2, 0, 1.02,.98, 1, 1,  -1, 1,   -10,0, 0.46,  23,  0,  0, 0],
    [26,   0, 0, 1, 1, 0, 0,  0, -4, -3,   0, 0.46,  27,  0,  0, 0]
  ];
  const skeleton = {
    hip:[0,0], chest:[0,-79], shoulder:[-35,-72], otherShoulder:[28,-72],
    skull:[2,-128], dropRoot:[-12,-150], tailRoot:[-53,-44], heel:[9,-9]
  };
  const textures = {};
  const grids = new Map();
  const rad = d => d*Math.PI/180;
  let loading;
  function load() {
    if (!loading) loading = Promise.all(parts.map(({id,src}) => new Promise((resolve,reject) => {
      const img = new Image();
      img.onload=()=>{textures[id]=img;resolve()};
      img.onerror=()=>reject(new Error("图件加载失败 " + src)); img.src=src;
    }))).catch(err=>{loading=null;throw err});
    return loading;
  }
  function tangent(a,b,dt0,dt1) {
    if (a*b <= 0) return 0;
    return (dt0+dt1)/(dt0/a+dt1/b);
  }
  function pose(frame) {
    let i=0;
    while (i<keys.length-2 && frame>keys[i+1][0]) i++;
    const a=keys[i], b=keys[i+1], prev=keys[Math.max(0,i-1)], next=keys[Math.min(keys.length-1,i+2)];
    const dt=b[0]-a[0], t=Math.max(0,Math.min(1,(frame-a[0])/dt)), t2=t*t,t3=t2*t;
    return a.map((v,j)=>{
      if(j===0) return frame;
      // Exposure sheet: switch face and wing drawings once at their authored frame.
      if(j===10 || j===15) return t<1?v:b[j];
      const d=(b[j]-v)/dt, dp=a[0]-prev[0], dn=next[0]-b[0];
      const m0=dp?tangent((v-prev[j])/dp,d,dp,dt):0;
      const m1=dn?tangent(d,(next[j]-b[j])/dn,dt,dn):0;
      return (2*t3-3*t2+1)*v+(t3-2*t2+t)*dt*m0+(-2*t3+3*t2)*b[j]+(t3-t2)*dt*m1;
    });
  }
  function grid(cols,rows) {
    const k=cols+"x"+rows;
    if (grids.has(k)) return grids.get(k);
    const uv=[],tris=[];
    for(let r=0;r<=rows;r++) for(let c=0;c<=cols;c++) {
      uv.push(c/cols,r/rows);
      if(c<cols && r<rows) {
        const a=r*(cols+1)+c,b=a+1,d=a+cols+1;
        tris.push(a,b,d,b,d+1,d);
      }
    }
    const shape={uv,tris};grids.set(k,shape);return shape;
  }
  function surface(ctx,id,w,h,anchor,cols,rows,warp,wire) {
    const {uv,tris}=grid(cols,rows),xy=[];
    for(let i=0;i<uv.length;i+=2) {
      const u=uv[i],v=uv[i+1],shift=warp(u,v);
      xy.push((u-anchor[0])*w+shift[0],(v-anchor[1])*h+shift[1]);
    }
    window.TrialMesh.paint(ctx,textures[id],xy,uv,tris);
    if(wire) {
      ctx.save();ctx.lineWidth=.7;ctx.strokeStyle="rgba(73,238,255,.8)";
      ctx.beginPath();
      for(let i=0;i<tris.length;i+=3) {
        const a=tris[i]*2,b=tris[i+1]*2,c=tris[i+2]*2;
        ctx.moveTo(xy[a],xy[a+1]);ctx.lineTo(xy[b],xy[b+1]);ctx.lineTo(xy[c],xy[c+1]);ctx.closePath();
      }
      ctx.stroke();ctx.restore();
    }
  }
  function at(ctx,x,y,r,paint) {
    ctx.save();ctx.translate(x,y);ctx.rotate(rad(r));paint();ctx.restore();
  }
  function limb(ctx,x,y,r,sx,sy,id,w,h,anchor={x:0,y:0}) {
    at(ctx,x,y,r,()=>{
      ctx.scale(sx,sy);
      window.TrialMesh.sprite(ctx,textures[id],-anchor.x*w,-anchor.y*h,w,h);
    });
  }
  function draw(ctx,phase,opts={}) {
    if (!textures.core) return;
    const frame=Math.max(0,Math.min(1,phase))*26;
    const [,dx,dy,sx,sy,lean,curve,tailAngle,crestAngle,foldAngle,open,length,bladeAngle,bend,lift,shout]=pose(frame);
    const baseX=217,baseY=278, rig=!!opts.rig;
    // Reserve headroom for the crest's extreme crest-to-toe line. The foot
    // anchor stays fixed on the same stage coordinate in every frame.
    ctx.save();ctx.translate(baseX,baseY);ctx.scale(.94,.94);ctx.translate(-baseX,-baseY);
    // The orange planted toes stay on the stage through the extension;
    // use the other foot's tucked drawing when its toes are actually off the floor.
    at(ctx,baseX+dx*.5-25-lift*1.3,baseY-1-lift,0,()=>{
      if(lift>4) limb(ctx,-lift*.13,0,4-lift*.95,1,1,"tuck",26,22,{x:.44,y:.91});
      else limb(ctx,0,0,0,1,1,"foot",32,19,{x:.48,y:1});
    });
    // Carry the belly a little longer through the last wing sweep. Grounded
    // toes retain their contact as the leg length compensates above them.
    const liftOut=Math.max(0,Math.min(1,(frame-16)/3,(24-frame)/3));
    const returnHeight=10.5*liftOut*liftOut*(3-2*liftOut);
    const heelOffset=Math.min(0,dy-returnHeight)*.62;
    limb(ctx,baseX+9,baseY,0,1,1,"foot",40,21-heelOffset,{x:.38,y:1});
    at(ctx,baseX+dx,baseY+dy-returnHeight,-lean,()=>{
      ctx.scale(sx,sy);
      const j=skeleton;
      at(ctx,...j.tailRoot,tailAngle,()=>{
        surface(ctx,"tail",48,28,[.94,.68],5,2,(u,v)=>[0,(1-u)*(1-u)*(-.45*tailAngle+2*v)],rig);
      });
      limb(ctx,...j.otherShoulder,18+foldAngle*.5,1,1,"back",45,40,{x:.66,y:.2});
      // The waterdrop crest lags the body, with the tip following a different arc from its base.
      at(ctx,...j.dropRoot,crestAngle,()=>{
        // Secondary upward whip travels from the waterdrop base to its tip a moment
        // after the compression. It lengthens the silhouette without stretching the face.
        const rise=Math.max(0,1-Math.abs(frame-8)/4);
        surface(ctx,"crest",48,55,[.45,.96],3,3,(u,v)=>[(1-v)*(1-v)*crestAngle*.31,
          (1-v)*Math.abs(u-.45)*crestAngle*.12 - (1-v)*(1-v)*14*rise],rig);
      });
      at(ctx,-2,-10,0,()=>{
        surface(ctx,shout?"shout":"core",166,155,[.49,.99],5,5,(u,v)=>{
          const weight=(1-v)*(1-v);
          return [curve*weight,Math.sin(Math.PI*u)*weight*-Math.abs(curve)*.32];
        },rig);
      });
      at(ctx,...j.shoulder,open?-bladeAngle:foldAngle,()=>{
        if(open) {
          // Local U runs from wrist into the paddle tip. Mirroring at the
          // shoulder sends the strike screen-left while the beak keeps its facing.
          ctx.scale(-1,1);
          surface(ctx,"blade",118*length,63*(.72+.28*length),[.10,.57],6,3,(u,v)=>{
            const radius=Math.max(0,(u-.10)/.90),k=radius*radius;
            return [k*(v-.5)*bend*.22,k*bend+(1-v)*k*3];
          },rig);
        } else {
          surface(ctx,"wing",51,52,[.76,.18],3,4,(u,v)=>[v*v*foldAngle*.11,v*(1-u)*foldAngle*.08],rig);
        }
      });
      if(rig) {
        ctx.lineWidth=2;ctx.strokeStyle="#fc5564";ctx.fillStyle="#ffef95";
        [[j.hip,j.chest,j.skull,j.dropRoot],[j.chest,j.shoulder],[j.chest,j.otherShoulder],[j.hip,j.tailRoot],[j.hip,j.heel]].forEach(chain=>{
          ctx.beginPath();chain.forEach(([x,y],i)=>i?ctx.lineTo(x,y):ctx.moveTo(x,y));ctx.stroke();
        });
        Object.values(j).forEach(([x,y])=>{ctx.beginPath();ctx.arc(x,y,2.6,0,Math.PI*2);ctx.fill()});
      }
    });
    ctx.restore();
  }
  window.TRIAL_ACTORS=window.TRIAL_ACTORS||{};
  window.TRIAL_ACTORS.bird={title:"水滴鸟",clip:"Attack",seconds:.9000000357627869,beats,parts,load,draw,skeleton,poses:keys};
})();
