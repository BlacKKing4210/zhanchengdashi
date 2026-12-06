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
    ["face_resting","闭眼抿嘴 · 受击与倒地",[26,50,143,145],6,6],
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
  // Named controls describe forces on this animal. Positive travel goes down;
  // reach lengthens the three lobes, while each lobe also has its own lift.
  const neutral={travel:0,sx:1,sy:1,flare:0,curl:0,reach:0,spread:0,sway:0,tilt:0,
    x:0,size:1,skew:0,left:0,center:0,right:0,blink:0,mouth:0};
  const definitions={
    idle:{move:"伞息浮游",loop:true,last:78,beats:[[0,"放松悬停"],[23,"伞沿吸水"],[41,"触臂回流"],[64,"轻轻眨眼"]],keys:[
      [0,{}],[12,{travel:-3,sx:1.02,sy:.985,flare:.025,curl:1.4,reach:1,tilt:-1,left:-1}],
      [23,{travel:-7,sx:1.035,sy:.97,flare:.045,curl:2.5,reach:3,spread:1.5,tilt:-1.5,center:1}],
      [41,{travel:-3,sx:.978,sy:1.035,flare:-.035,curl:-1.6,reach:-1,spread:-1.6,right:2,tilt:1.4}],
      [55,{travel:-1,sx:.995,sy:1.01,flare:-.009,center:-1.7,right:-1,tilt:.5}],
      [60,{}],[64,{blink:.92}],[67,{}],[78,{}]]},
    move:{move:"短促蹬游",loop:true,last:27,beats:[[0,"贴地收伞"],[6,"向后蹬水"],[11,"向前滑行"],[19,"前臂接地"]],keys:[
      [0,{tilt:4,skew:3}],[4,{travel:1,sx:1.10,sy:.85,flare:.04,curl:3,reach:-3,spread:4,tilt:-3,x:-8,left:-2,right:1}],
      [6,{travel:-4,sx:.94,sy:1.04,flare:-.09,curl:-3,reach:4,spread:-1,tilt:6,x:-4,skew:5,left:5}],
      [10,{travel:-20,sx:.96,sy:1.035,flare:-.065,reach:7,spread:-4,sway:-6,tilt:10,x:6,skew:7,right:3}],
      [13,{travel:-18,sx:1.025,sy:.96,flare:.055,reach:4,spread:2,sway:-5,tilt:7,x:11,left:2,right:-6}],
      [17,{travel:-7,sx:1.02,sy:.975,curl:3,reach:-2,spread:5,sway:-1,tilt:4,x:9,right:3}],
      [19,{travel:1,sx:1.08,sy:.90,flare:.045,curl:3,reach:-3,spread:7,tilt:1,x:5,right:1,left:-4}],
      [23,{sx:.985,sy:1.02,reach:2,spread:1,tilt:4,x:2,skew:3}],[27,{tilt:4,skew:3}]]},
    spawn:{move:"水滴着陆",loop:false,last:49,beats:[[0,"蜷作水滴"],[12,"展开伞盖"],[19,"落到地面"],[26,"伞沿打开"],[43,"站稳亮相"]],keys:[
      [0,{travel:-145,size:.46,sx:.78,sy:1.18,flare:-.09,reach:-12,spread:-8,tilt:-11,x:-19,blink:.7}],
      [7,{travel:-125,size:.65,sx:.84,sy:1.14,flare:-.09,reach:-13,spread:-8,tilt:-9,x:-14,blink:.55}],
      [12,{travel:-91,size:.83,sx:.93,sy:1.08,flare:-.055,curl:3,reach:-7,spread:-4,tilt:-6,x:-8}],
      [17,{travel:-27,size:.98,sx:.90,sy:1.14,flare:-.045,reach:-11,spread:-1,tilt:-2,x:-2}],
      [19,{travel:3,sx:1.12,sy:.76,flare:.08,curl:5,reach:-4,spread:6,blink:.6}],
      [22,{travel:2,sx:1.18,sy:.76,flare:.13,curl:5,reach:5,spread:10,center:2}],
      [26,{travel:-9,sx:1.03,sy:1.065,flare:.055,curl:-1,reach:7,spread:5,tilt:1}],
      [32,{travel:-3,sx:.98,sy:1.03,flare:-.03,reach:-4,spread:-2,tilt:-1}],
      [37,{sx:1.018,sy:.99,reach:2,curl:1}],[43,{}],[49,{}]]},
    celebrate:{move:"触臂打拍",loop:false,last:63,beats:[[0,"准备打拍"],[12,"左臂领拍"],[24,"右臂应答"],[37,"三臂同拍"],[51,"收拍回摆"]],keys:[
      [0,{}],[5,{travel:1,sx:1.06,sy:.92,flare:.035,reach:-2,spread:3}],
      [12,{travel:-12,sx:.99,sy:1.015,flare:.04,tilt:-12,x:-7,left:-15,right:4,center:2,spread:9,skew:-2}],
      [17,{travel:-3,sx:1.05,sy:.93,flare:.045,tilt:-4,x:-3,left:-4,right:3,center:1}],
      [24,{travel:-14,sx:.99,sy:1.025,flare:.04,tilt:13,x:7,left:4,right:-16,center:2,spread:10,skew:2}],
      [30,{travel:1,sx:1.09,sy:.87,flare:.06,tilt:3,x:2,left:1,right:-4,spread:5}],
      [37,{travel:-31,sx:.97,sy:1.05,flare:.04,tilt:-1,left:-12,right:-12,center:7,spread:11}],
      [43,{travel:-15,sx:1.045,sy:.96,curl:3,reach:5,spread:7,left:1,right:2,center:-3}],
      [47,{travel:2,sx:1.10,sy:.88,flare:.05,reach:-3,spread:6}],
      [51,{travel:-3,sx:.985,sy:1.035,tilt:2,reach:5,spread:-2}],[56,{tilt:-1,reach:-2}],[63,{}]]},
    hurt:{move:"挨撞缩伞",loop:false,last:21,beats:[[0,"遇袭"],[2,"向后弹开"],[5,"腕足追摆"],[11,"反向回弹"],[21,"稳住身体"]],keys:[
      [0,{}],[2,{travel:-6,x:-15,tilt:-12,skew:-6,sx:.93,sy:.93,flare:-.07,curl:2,reach:1,spread:-4,blink:1,mouth:.8}],
      [5,{travel:-4,x:-19,tilt:-14,skew:-8,sx:.965,sy:.93,flare:-.04,reach:4,sway:6,left:5,right:-3,blink:1,mouth:.7}],
      [8,{travel:-2,x:-10,tilt:-6,skew:-3,sx:1.03,sy:.96,reach:-3,sway:2,blink:.65,mouth:.6}],
      [11,{x:3,tilt:4,skew:2,sx:1.04,sy:.96,flare:.03,reach:-1,sway:-3,mouth:.15}],
      [15,{x:-1,tilt:-1,sy:1.012,reach:2,sway:1}],[21,{}]]},
    defeat:{move:"倾伞伏地",loop:false,last:58,beats:[[0,"失力"],[10,"伞边歪斜"],[22,"侧身倒下"],[30,"伞沿触地"],[42,"触臂垂落"],[53,"静止"]],keys:[
      [0,{}],[5,{x:-3,travel:2,tilt:-4,sx:1.025,sy:.965,flare:.025,blink:.45,mouth:.35}],
      [10,{x:1,tilt:9,skew:2,sx:.97,sy:.98,reach:1,spread:-3,blink:.65,mouth:.65}],
      [17,{x:3,tilt:25,skew:5,sx:.96,sy:.98,reach:4,spread:-4,sway:2,blink:.85,mouth:.82}],
      [22,{x:1,tilt:48,skew:4,sx:.96,sy:.99,reach:6,spread:-4,sway:4,blink:1,mouth:.94}],
      [30,{x:-12,tilt:72,skew:6,sx:.91,sy:.86,flare:-.10,curl:4,reach:4,spread:-6,sway:7,blink:1,mouth:1}],
      [35,{x:-11,tilt:65,skew:3,sx:.96,sy:.94,flare:-.035,reach:-3,spread:-4,sway:-2,blink:1,mouth:1}],
      [42,{x:-12,tilt:70,skew:4,sx:.96,sy:.91,flare:-.055,curl:2,reach:3,spread:-5,sway:3,blink:1,mouth:1}],
      [53,{x:-12,tilt:69,skew:4,sx:.96,sy:.91,flare:-.05,curl:2,reach:2,spread:-5,sway:2,blink:1,mouth:1}],
      [58,{x:-12,tilt:69,skew:4,sx:.96,sy:.91,flare:-.05,curl:2,reach:2,spread:-5,sway:2,blink:1,mouth:1}]]}
  };
  const clips={attack:{move:"压扁蹦起",seconds:lastFrame/30,lastFrame,beats,hitFrame:13,loop:false}};
  for(const [id,d] of Object.entries(definitions)){
    clips[id]={move:d.move,seconds:d.last/30,lastFrame:d.last,loop:d.loop,
      beats:d.beats.map(([frame,label])=>({t:frame/d.last,label}))};
  }
  const images={};let loading;
  function load(base=""){
    if(!loading)loading=Promise.all(parts.map(({id,src})=>new Promise((resolve,reject)=>{
      const img=new Image();img.onload=()=>{images[id]=img;resolve()};img.onerror=()=>reject(Error("图件加载失败 "+src));img.src=base+src;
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
  function point(id,x,y,p,extra){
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
      const phase=extra?0:clamp((p[0]-14)/9)*clamp((34-p[0])/8);
      const lag=lobe===0?1.04:lobe<0?.88:1;
      const w=u*u*(3-2*u);
      yy+=reach*lag*w+sway*lobe*w;
      xx+=lobe*spread*lag*w+(sway+phase*lobe*1.8)*u*u;
      // Contract the root with the bell; the soft bulbs retain thickness under load.
      const compression=clamp((1-sy)/.33), middle=lobe===0?143:136;
      const thickness=lobe===0?.36:.52;
      yy+=(y-middle)*thickness*compression;
      xx-=lobe*(y-middle)*compression*.22;
      if(extra){
        const tip=lobe<0?extra.left:lobe>0?extra.right:extra.center;
        // Lift a waving bulb around its shoulder as a rigid lobe. A lifted tip
        // squeezed vertically into its root exposes the hidden teal underpaint.
        const armWeight=id.startsWith("stem")?u:1;
        yy+=tip*armWeight;
        xx-=lobe*tip*.16*armWeight;
        if(tip<0&&lobe!==0){
          const angle=lobe*tip*.7*Math.PI/180,px=lobe<0?37:128,py=128;
          const ax=(x-px)*sx,ay=(y-py)*sy;
          xx+=armWeight*(Math.cos(angle)*ax-Math.sin(angle)*ay-ax);
          yy+=armWeight*(Math.sin(angle)*ax+Math.cos(angle)*ay-ay);
        }
      }
    }
    if(extra){
      xx+=extra.skew*Math.pow(clamp((145-y)/135),1.6);
      xx*=extra.size;yy*=extra.size;
    }
    const angle=tilt*Math.PI/180,c=Math.cos(angle),s=Math.sin(angle);
    let outX=210+(extra?.x||0)+(xx*c-yy*s)*sourceScale;
    let outY=restBounds[1]+146*sourceScale+travel+(extra?.floorOffset||0)+(xx*s+yy*c)*sourceScale;
    if(extra?.cheering&&["veil","face","face_resting"].includes(id)){
      // Pull the occluded underside in with the lifted arm. The exposed skin is
      // painted inside the rim; the motion must not reveal the square image cuts.
      const bottom=clamp((y-116)/17),side=clamp((Math.abs(x-83.5)-18)/22);
      const lift=x<83.5?Math.max(0,-extra.left):Math.max(0,-extra.right);
      const drape=lift*side*bottom;
      const tuck=id==="veil"?2.25:.96;
      outY-=drape*tuck;outX-=Math.sign(x-83.5)*drape*.57;
    }
    return [outX,outY];
  }
  const floorSamples=[
    ["left",23,151],["left",36,153],["center",87,160],["right",143,151],["right",152,145],
    ["rim",156,98],["rim",155,83],["dome",150,65],["dome",141,45],
    ["dome",131,30],["dome",112,15],["dome",85,7]
  ];
  function lowest(p,extra){return Math.max(...floorSamples.map(([part,x,y])=>point(part,x,y,p,extra)[1]));}
  function sampled(phase,id){
    if(id==="attack")return {p:sample(clamp(phase)*lastFrame),extra:null};
    const d=definitions[id],frame=clamp(phase)*d.last,hi=d.keys.findIndex(row=>row[0]>=frame);
    const [f,b]=d.keys[hi<0?d.keys.length-1:hi],[g,a]=d.keys[Math.max(0,hi-1)];
    const t=f>g?(frame-g)/(f-g):0,s=t*t*(3-2*t),e={};
    for(const [key,v] of Object.entries(neutral)){
      const from=a[key]??v,to=b[key]??v;e[key]=from+(to-from)*s;
    }
    e.cheering=id==="celebrate";
    const p=[frame,e.travel,e.sx,e.sy,e.flare,e.curl,e.reach,e.spread,e.sway,e.tilt];
    // Keep the descending side of the bell weighted throughout a fall. The floor
    // samples track the rim and tentacle contacts as the weight moves sideways.
    const floor=restBounds[1]+160*sourceScale,low=lowest(p,e);
    e.floorOffset=id==="defeat"?floor-low:Math.min(0,floor-low);
    return {p,extra:e};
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
  function geometry(phase,clipId="attack"){
    const {p,extra}=sampled(phase,clipId);
    return meshes.map(m=>{
      const [l,t,r,b]=m.box,xy=[];
      for(let i=0;i<m.uv.length;i+=2)xy.push(...point(m.id,l+(r-l)*m.uv[i],t+(b-t)*m.uv[i+1],p,extra));
      const closed=extra&&(extra.blink>.70||
        (clipId==="defeat"&&extra.mouth>=.65));
      const alpha=m.id==="face_resting"?Number(Boolean(closed)):m.id==="face"?Number(!closed):1;
      return {...m,xy,alpha};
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
    const clipId=opts.clip||"attack",{p,extra}=sampled(phase,clipId);
    for(const m of geometry(phase,clipId)){
      if(!m.alpha)continue;
      const img=images[m.id];
      ctx.save();ctx.globalAlpha*=m.alpha;
      for(let k=0;k<m.tris.length;k+=3)triangle(ctx,img,m.xy,m.uv,m.tris,k);
      ctx.restore();
    }
    if(opts.rig){
      ctx.save();ctx.lineWidth=1.8;ctx.strokeStyle="#e8496c";ctx.fillStyle="#f5f285";
      const joint=(name)=>{
        const type=name.startsWith("left")?"left":name.startsWith("right")?"right":name.startsWith("center")?"center":"dome";
        return point(type,...joints[name],p,extra);
      };
      for(const chain of [["dome","bell_root","face"],["rim_left","bell_root","rim_right"],["bell_root","left_root","left_tip"],["bell_root","center_root","center_tip"],["bell_root","right_root","right_tip"]]){
        ctx.beginPath();chain.forEach((name,i)=>i?ctx.lineTo(...joint(name)):ctx.moveTo(...joint(name)));ctx.stroke();
      }
      Object.keys(joints).forEach(name=>{const [x,y]=joint(name);ctx.beginPath();ctx.arc(x,y,3.2,0,2*Math.PI);ctx.fill();ctx.stroke()});ctx.restore();
    }
  }
  window.StageActors=window.StageActors||{};
  function heightAboveGround(phase,clipId="attack") {
    const {p,extra}=sampled(phase,clipId);
    return extra?Math.max(0,restBounds[1]+160*sourceScale-lowest(p,extra)):Math.max(0,-p[1]);
  }
  const rigJoints=[
    ["canopy",null,"dome",[83,85,83,15]],["rim","canopy","rim",[83,56,147,94]],
    ["face","canopy","face",[83,71,85,129]],["expression","face","face_resting",[83,71,85,129]],
    ["cavity","canopy","veil",[82,82,84,133]],
    ["arm_L","cavity","stem_l",[39,112,30,134]],["lobe_L","arm_L","left",[40,122,30,148]],
    ["arm_R","cavity","stem_r",[126,112,138,134]],["lobe_R","arm_R","right",[125,122,138,148]],
    ["arm_C","cavity","stem_c",[85,120,87,139]],["lobe_C","arm_C","center",[85,129,89,155]]
  ];
  window.StageActors.jelly={title:"小蹦母",move:"压扁蹦起",seconds:lastFrame/30,lastFrame,restBounds,parts,beats,load,draw,geometry,joints,rigJoints,poses,clips,heightAboveGround};
})();
