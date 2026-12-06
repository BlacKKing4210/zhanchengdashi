// P003-A 一阶：热尾点。Source coordinates use the 241 × 149 stage-one crop.
(() => {
  'use strict';
  const restBounds=[59.375,105,301.25,186.25], scale=1.25, lastFrame=50;
  const specs=[
    ['tail','卷焰尾',[145,18,222,113],12,14],['torso','肩背与胯',[37,75,204,132],5,4],
    ['hind','后侧趾掌',[169,98,225,134],4,4],['hand_l','左前趾掌',[14,101,65,142],4,4],
    ['hand_r','右前趾掌',[115,100,173,144],4,4],['head','宽嘴与眼白',[30,49,148,136],4,4],
    ['eyes','瞳仁与眼内高光',[57,66,126,89],3,2],
  ];
  const parts=specs.map(([id,label])=>({id,label,src:'gecko/'+id+'.png'}));
  const images={};let loading;
  function load(){return loading ||= Promise.all(parts.map(async({id,src})=>{
    const im=new Image();im.src=src;await im.decode();images[id]=im;
  })).catch(e=>{loading=null;throw e});}
  const clamp=x=>Math.min(1,Math.max(0,x)),rad=x=>x*Math.PI/180;
  // Frame, hip x/y, chest pitch, head pitch, gaze x/y, tail root/mid/wrist/tip
  // world rotations, segment reach and toe spread. The fast sweep gets two
  // drawn local elongations, followed by a separate tip overshoot on frame 21.
  const poses=[
    [0, 0,0,0,0,0,0, 0,0,0,0,1,0],
    [3, 0,0,0,0,-1,0, 0,0,0,0,1,0],
    [6,-.8,-1,-1,-2,-3.2,-.3, 2,1,0,-2,1,0],
    [10,1,1,2,1,-3.2,0, 10,13,9,4,.99,.6],
    [14,4,4,5,-6,-2.6,.3, 32,29,20,10,.97,1.8],
    [15,4,4,5,-6,-2.4,.3, 29,34,30,18,.98,2],
    [16,1,2,2,-3,-2,0, -3,20,37,36,1.04,2.2],
    [17,-2,0,-3,2,-1.8,-.5, -53,-17,16,38,1.11,2.4],
    [18,-4,-1,-5,4,-1.5,-.6, -58,-27,5,49,1.09,2.1],
    [21,-3,-2,-4,4,-1,-.4, -45,-30,0,62,1.07,1.6],
    [24,-2,-1,-2,1,-.8,0, -30,-16,1,43,1.04,1],
    [28,1,0,1,-1,0,0, -5,-6,-1,25,1.01,.3],
    [32,1,1,1,0,0,0, 14,12,7,1,.98,0],
    [36,0,0,0,0,0,0, 5,9,10,-11,1,0],
    [41,0,0,0,0,0,0, -3,-4,-2,6,1,0],
    [46,0,0,0,0,0,0, 1,1,2,1,1,0],[50,0,0,0,0,0,0, 0,0,0,0,1,0],
  ];
  const beats=[[0,'伏地观察'],[6,'偏眼瞄准'],[14,'抓地反拧'],[17,'火尾拍出'],[21,'尾锋过冲'],[32,'回卷'],[46,'若无其事']].map(([f,label])=>({t:f/lastFrame,label}));
  function sample(f){
    const i=poses.findIndex(k=>k[0]>=f);
    if(i<=0)return poses[i<0?poses.length-1:0];
    const a=poses[i-1],b=poses[i],t=(f-a[0])/(b[0]-a[0]),u=t*t*(3-2*t);
    return a.map((v,j)=>v+(b[j]-v)*u);
  }
  const spine=[[184,96],[203,71],[194,44],[171,30],[146,48]];
  function rotate(x,y,r){const c=Math.cos(rad(r)),s=Math.sin(rad(r));return [x*c-y*s,x*s+y*c];}
  function torso(x,y,p){
    const [u,v]=rotate(x-142,y-119,p[3]);return [142+u+p[1],119+v+p[2]];
  }
  function posePoint(id,x,y,p){
    if(id==='head'||id==='eyes'){
      if(id==='eyes'){x+=p[5];y+=p[6];}
      const [u,v]=rotate(x-112,y-111,p[4]);
      const [nx,ny]=torso(112,111,p);
      return [nx+u,ny+v];
    }
    if(['hand_l','hand_r','hind'].includes(id)){
      const [tx,ty]=torso(x,y,p);
      const contact={hand_l:137,hand_r:140,hind:131}[id];
      const support=clamp((contact-y)/22), w=support*support*(3-2*support);
      return [x+(tx-x)*w,y+(ty-y)*w];
    }
    return torso(x,y,p);
  }
  function tailState(p){
    const animated=[torso(...spine[0],p)], bases=[];
    for(let i=0;i<4;i++){
      const [x,y]=spine[i],[nx,ny]=spine[i+1],a=p[7+i],l=p[11];
      const smear=(p[0]>=16&&p[0]<18)?(i<2?0:.095*(i-1)):0;
      const reach=l+smear,[u,v]=rotate(nx-x,ny-y,a),[ax,ay]=animated[i];
      animated.push([ax+u*reach,ay+v*reach]);
      bases.push({x,y,nx,ny,ax,ay,a,reach,smear});
    }
    return {animated,bases};
  }
  function bendTail(x,y,bases){
    let sx=0,sy=0,sum=0;
    for(const b of bases){
      const vx=b.nx-b.x,vy=b.ny-b.y,len=Math.hypot(vx,vy),ux=vx/len,uy=vy/len;
      const dx=x-b.x,dy=y-b.y,along=dx*ux+dy*uy,normal=-dx*uy+dy*ux,t=clamp(along/len);
      const d2=(dx-vx*t)**2+(dy-vy*t)**2;
      const w=Math.exp(-d2/480),thick=1-b.smear*.8;
      const [rx,ry]=rotate(ux*along*b.reach-uy*normal*thick,uy*along*b.reach+ux*normal*thick,b.a);
      sx+=(b.ax+rx)*w;sy+=(b.ay+ry)*w;sum+=w;
    }
    return [sx/sum,sy/sum];
  }
  function stage([x,y]){return [restBounds[0]+x*scale,restBounds[1]+y*scale];}
  function grid(cols,rows){
    const order=[];
    for(let x=0;x<=cols;x++)order.push([x,0]);for(let y=1;y<=rows;y++)order.push([cols,y]);
    for(let x=cols-1;x>=0;x--)order.push([x,rows]);for(let y=rows-1;y>0;y--)order.push([0,y]);
    const hull=order.length;
    for(let y=1;y<rows;y++)for(let x=1;x<cols;x++)order.push([x,y]);
    const ids=new Map(order.map(([x,y],i)=>[y*(cols+1)+x,i])),uv=order.flatMap(([x,y])=>[x/cols,y/rows]),tris=[];
    for(let y=0;y<rows;y++)for(let x=0;x<cols;x++){const a=y*(cols+1)+x;tris.push(...[a,a+1,a+cols+1,a+1,a+cols+2,a+cols+1].map(n=>ids.get(n)));}
    return {uv,tris,hull};
  }
  const meshes=specs.map(([id,,box,c,r])=>({id,box,...grid(c,r)}));
  function geometry(phase){
    const p=sample(clamp(phase)*lastFrame),tail=tailState(p);
    return meshes.map(m=>{
      const [l,t,r,b]=m.box,xy=[];
      for(let i=0;i<m.uv.length;i+=2){const x=l+m.uv[i]*(r-l),y=t+m.uv[i+1]*(b-t);
        xy.push(...stage(m.id==='tail'?bendTail(x,y,tail.bases):posePoint(m.id,x,y,p)));
      }
      return {...m,xy};
    });
  }
  function triangle(ctx,img,m,k){
    const {xy,uv,tris}=m,a=2*tris[k],b=2*tris[k+1],c=2*tris[k+2];
    const x=xy[a],y=xy[a+1],dx=xy[b]-x,dy=xy[b+1]-y,ex=xy[c]-x,ey=xy[c+1]-y;
    const u=uv[a]*img.width,v=uv[a+1]*img.height,du=uv[b]*img.width-u,dv=uv[b+1]*img.height-v,eu=uv[c]*img.width-u,ev=uv[c+1]*img.height-v;
    const den=du*ev-eu*dv,A=(dx*ev-ex*dv)/den,B=(dy*ev-ey*dv)/den,C=(du*ex-eu*dx)/den,D=(du*ey-dy*eu)/den;
    const cx=(x+xy[b]+xy[c])/3,cy=(y+xy[b+1]+xy[c+1])/3;
    ctx.save();ctx.beginPath();
    for(const [n,index] of [a,b,c].entries()){const q=xy[index]-cx,s=xy[index+1]-cy,f=.58/(Math.hypot(q,s)||1);
      if(n)ctx.lineTo(xy[index]+q*f,xy[index+1]+s*f);else ctx.moveTo(xy[index]+q*f,xy[index+1]+s*f);}
    ctx.closePath();ctx.clip();ctx.transform(A,B,C,D,x-A*u-C*v,y-B*u-D*v);ctx.drawImage(img,0,0);ctx.restore();
  }
  function draw(ctx,phase,{rig=false}={}){
    if(!images.head)return;
    const p=sample(clamp(phase)*lastFrame);
    for(const m of geometry(phase))for(let k=0;k<m.tris.length;k+=3)triangle(ctx,images[m.id],m,k);
    if(!rig)return;ctx.save();ctx.strokeStyle='#3a6977';ctx.fillStyle='#aaffd0';ctx.lineWidth=2;
    function chain(points){ctx.beginPath();points.map(stage).forEach(([x,y],i)=>i?ctx.lineTo(x,y):ctx.moveTo(x,y));ctx.stroke();
      for(const [x,y] of points.map(stage)){ctx.beginPath();ctx.arc(x,y,3.4,0,Math.PI*2);ctx.fill();ctx.stroke();}}
    chain(tailState(p).animated);
    chain([torso(183,96,p),torso(141,102,p),posePoint('head',87,74,p)]);
    for(const [id,ax,ay,bx,by] of [['hand_l',39,117,28,136],['hand_r',146,110,144,137],['hind',191,106,210,129]]){
      chain([torso(ax,ay,p),posePoint(id,bx,by,p)]);
    }
    ctx.restore();
  }
  window.StageActors=window.StageActors||{};
  window.StageActors.gecko={title:'热尾点',move:'回身尾拍',seconds:lastFrame/30,lastFrame,restBounds,parts,beats,load,draw,geometry,poses};
})();
