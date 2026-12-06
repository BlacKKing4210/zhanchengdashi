// P003-A 一阶：热尾点。Source coordinates use the 241 × 149 stage-one crop.
(() => {
  'use strict';
  const restBounds=[59.375,105,301.25,186.25], scale=1.25, lastFrame=50;
  const specs=[
    ['tail','卷焰尾',[145,18,222,113],12,14],['torso','肩背与胯',[37,75,204,132],5,4],
    ['hind','后侧趾掌',[169,98,225,134],5,9],['hand_l','左前趾掌',[14,101,65,142],5,10],
    ['hand_r','右前趾掌',[115,100,173,144],5,10],['head','宽嘴与眼白',[30,49,148,136],4,4],
    ['eyes','同向瞳仁与眼内高光',[45,63,129,94],3,2],
    ['face_rest','闭睑与放松嘴角',[30,49,148,136],4,4],
  ];
  const parts=specs.map(([id,label])=>({id,label,src:'gecko/'+id+'.png'}));
  const images={};let loading;
  function load(base=''){return loading ||= Promise.all(parts.map(async({id,src})=>{
    const im=new Image();im.src=base+src;await im.decode();images[id]=im;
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
  function clip(move,length,loop,markers) {
    return {move,lastFrame:length,seconds:length/30,loop,beats:markers.map(([f,label])=>({t:f/length,label}))};
  }
  const clips={
    idle:clip('伏身巡梢',64,true,[[0,'伏定'],[17,'侧目听风'],[38,'尾尖探动'],[57,'缓缓呼气']]),
    move:clip('贴地交替爬',30,true,[[0,'左前承重'],[7,'右前探出'],[15,'右前接重'],[22,'左前趾张开'],[30,'换步']]),
    attack:{move:'回身尾拍',lastFrame,seconds:lastFrame/30,loop:false,beats,hitFrame:17},
    spawn:clip('窑口跃入',46,false,[[0,'探出窑口'],[7,'收腿蓄力'],[16,'跃入'],[24,'探掌接地'],[27,'压低吸震'],[40,'尾梢回收']]),
    celebrate:clip('尾焰敲拍',56,false,[[0,'得意瞥眼'],[10,'后腿支地'],[18,'双掌离地'],[24,'头一拍'],[33,'抖尾再举'],[38,'第二拍'],[52,'装作无事']]),
    hurt:clip('缩颈卸力',28,false,[[0,'察觉'],[3,'挨击后缩'],[7,'抓地'],[13,'探头看去'],[22,'缓住']]),
    defeat:clip('趴倒垂尾',49,false,[[0,'失衡'],[8,'前掌滑开'],[17,'侧伏落地'],[27,'尾尖垂下'],[38,'泄力停住']]),
  };
  const rigJoints=[
    ['spine',null,'torso',[181,99,139,98]],['head','spine','head',[114,107,82,72]],
    ['gaze','head','eyes',[85,79,111,82]],['fore_near','spine','hand_r',[147,110,142,137]],
    ['fore_left','spine','hand_l',[41,115,27,135]],['hind','spine','hind',[190,107,209,128]],
    ['tail_root','spine','tail',[184,96,203,71]],['tail_mid','tail_root','tail',[203,71,194,44]],
    ['tail_wrist','tail_mid','tail',[194,44,171,30]],['tail_tip','tail_wrist','tail',[171,30,146,48]],
    ['rest_face','head','face_rest',[111,106,85,77]],
  ];
  // Additional shot keys: frame, x, y, pitch, width, height, head counterturn,
  // eye aim, root tail turn, tail tip lag, near/far palm lift, hind lift, landing slide.
  const shots={
    spawn:[
      [0,-43,8,-6,.88,.86,3,-.6,21,10,0,0,0,0],
      [7,-35,12,-9,1.13,.79,5,.2,32,14,0,0,0,0],
      [12,-21,-25,3,.97,1.09,-2,.4,-16,19,9,12,8,0],
      [16,-10,-41,6,.97,1.09,-6,.4,-29,-5,13,16,14,0],
      [21,1,-21,2,1.02,.99,-3,.4,-14,-18,5,9,10,0],
      [24,5,-3,-3,1.03,.96,3,.4,8,-20,0,2,5,0],
      [27,6,8,-4,1.12,.81,3,.3,24,-6,0,0,0,0],
      [33,2,-2,2,.98,1.04,-2,0,-10,15,0,0,0,0],
      [40,0,0,0,1,1,0,0,3,-8,0,0,0,0],[46,0,0,0,1,1,0,0,0,0,0,0,0,0],
    ],
    celebrate:[
      [0,0,0,0,1,1,0,0,0,0,0,0,0,0],[6,1,3,-4,1.04,.94,-2,.5,12,7,0,0,0,0],
      [10,5,1,9,.98,1.03,-8,.5,-13,13,4,6,0,0],[18,7,-3,19,.98,1.04,-11,.6,-28,-12,23,27,0,0],
      [21,4,-1,12,1,1,-7,.6,0,-15,14,17,0,0],[24,-1,6,-4,1.10,.85,4,.4,27,-2,0,0,0,0],
      [28,3,1,8,.98,1.02,-4,.4,13,19,8,11,0,0],[33,6,-4,17,.96,1.06,-8,.5,-29,2,18,23,0,0],
      [38,-2,6,-5,1.09,.87,6,.4,24,-17,0,0,0,0],[43,1,-1,4,.99,1.01,-2,.3,3,15,2,3,0,0],
      [49,0,0,0,1,1,0,0,-6,-4,0,0,0,0],[56,0,0,0,1,1,0,0,0,0,0,0,0,0],
    ],
    hurt:[
      [0,0,0,0,1,1,0,0,0,0,0,0,0,0],[3,9,-7,-7,.89,1.06,12,-.8,23,7,5,4,1,0],
      [6,14,4,-6,1.08,.80,10,-.7,32,12,0,0,0,2],[9,11,5,-4,1.08,.84,7,-.8,33,25,0,0,0,2],
      [13,5,1,3,.99,1.02,-4,-.5,-11,18,0,0,0,0],[19,-1,-2,2,1,1.02,-3,-.2,-14,-9,0,0,0,0],
      [24,0,0,0,1,1,0,0,3,-3,0,0,0,0],[28,0,0,0,1,1,0,0,0,0,0,0,0,0],
    ],
    defeat:[
      [0,0,0,0,1,1,0,0,0,0,0,0,0,0],[5,2,-3,5,.94,1.03,3,-.5,-13,-5,3,6,0,0],
      [8,7,3,-5,1.05,.93,2,-.5,-18,8,0,3,2,5],[13,8,7,-7,1.12,.78,0,-.3,6,-18,0,0,0,8],
      [17,6,4,-7,1.08,.71,-3,-.6,19,4,0,0,0,8],[21,6,2,-6,1.05,.79,-3,-.8,27,12,0,0,0,8],
      [27,6,3,-6,1.06,.75,-3,-.8,54,31,0,0,0,8],[33,6,3,-6,1.06,.75,-3,-.8,56,48,0,0,0,8],
      [38,6,3,-6,1.06,.75,-3,-.8,54,46,0,0,0,8],[49,6,3,-6,1.06,.75,-3,-.8,54,46,0,0,0,8],
    ],
  };
  function keyAt(keys,f) {
    let i=keys.findIndex(k=>k[0]>=f);if(i<=0)return keys[i<0?keys.length-1:0];
    const a=keys[i-1],b=keys[i],v=(f-a[0])/(b[0]-a[0]),u=v*v*(3-2*v);
    return b.map((x,k)=>a[k]+(x-a[k])*u);
  }
  function state(phase,id){
    const t=clips[id].loop && phase>=1 ? 0 : clamp(phase);
    const f=t*clips[id].lastFrame;
    const p=id==='attack'?sample(f):[f,0,0,0,0,0,0,0,0,0,0,1,0];
    // Only new arrays receive additional runtime parameters; authored arrays stay immutable.
    const s={p:p.slice(),x:0,y:0,sx:1,sy:1,tilt:0,feet:{},smear:id==='attack'};
    if(id==='attack'){s.p[5]*=.42;s.p[6]*=.55;return s;}
    const q=s.p,turn=2*Math.PI*t;
    if(id==='idle'){
      const rise=(1-Math.cos(turn))*.5,scan=Math.sin(turn),lag=Math.sin(turn*2);
      s.sy=1+.035*rise;s.p[4]=-2*rise;s.p[5]=1.6*scan;s.p[6]=-.7*rise;
      [q[7],q[8],q[9],q[10]]=[4*scan,6*scan-2*lag,8*scan-3*lag,11*scan-4*lag];return s;
    }
    if(id==='move'){
      const step=(offset,lift,advance)=>{
        const z=(t+offset)%1; if(z<=.52)return [0,0];
        const u=(z-.52)/.48,k=Math.sin(Math.PI*u);return [-advance*k*k,lift*k];
      };
      const rock=Math.sin(turn),speed=Math.sin(2*turn);
      s.p[1]=-4*rock;s.p[2]=2*(1-Math.cos(2*turn));s.p[3]=4*rock;
      s.p[4]=-2.4*rock;s.p[5]=-1.25*(1-Math.cos(turn))*.5;s.sy=1-.055*(1-Math.cos(2*turn))*.5;
      q[7]=-12*rock;q[8]=-18*rock-3*speed;q[9]=-17*rock+2*speed;q[10]=-21*rock+7*speed;
      s.feet={hand_l:step(0,7,13),hand_r:step(.50,8,13),hind:step(.06,6,11)};return s;
    }
    const [,mx,my,tilt,sx,sy,nod,eye,tail,tip,near,far,back,slide]=keyAt(shots[id],f);
    s.x=mx;s.y=my;s.sx=sx;s.sy=sy;s.tilt=tilt;q[4]=nod;q[5]=eye*2;q[6]=id==='defeat'?clamp(f/24)*1.5:-.4*Math.abs(eye);
    q[7]=tail;q[8]=tail*.67+tip*.25;q[9]=tail*.36+tip*.63;q[10]=tip;
    s.feet={hand_l:[-slide,far],hand_r:[-slide*.7,near],hind:[slide*.45,back]};return s;
  }
  const spine=[[184,96],[203,71],[194,44],[171,30],[146,48]];
  function rotate(x,y,r){const c=Math.cos(rad(r)),s=Math.sin(rad(r));return [x*c-y*s,x*s+y*c];}
  function torso(x,y,p){
    const [u,v]=rotate(x-142,y-119,p[3]);return [142+u+p[1],119+v+p[2]];
  }
  function posePoint(id,x,y,p,s){
    if(id==='head'||id==='eyes'||id==='face_rest'){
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
  function tailState(p,smearEnabled){
    const animated=[torso(...spine[0],p)], bases=[];
    for(let i=0;i<4;i++){
      const [x,y]=spine[i],[nx,ny]=spine[i+1],a=p[7+i],l=p[11];
      const smear=(smearEnabled&&p[0]>=16&&p[0]<18)?(i<2?0:.095*(i-1)):0;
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
  function stage([x,y],s,id,local){
    let px=(x-151)*s.sx,py=(y-138)*s.sy;
    if(['head','eyes','face_rest'].includes(id)){
      const skull=posePoint('head',89,92,s.p,s);
      const volume=s.shot==='defeat'?.86:.60;
      px+=(x-skull[0])*(1-s.sx)*volume;
      py+=(y-skull[1])*(1-s.sy)*volume;
    }
    const [tx,ty]=rotate(px,py,s.tilt);
    let wx=151+tx+s.x,wy=138+ty+s.y;
    if(local && s.feet[id]){
      const [lx,ly]=local, toe={hand_l:[42,124],hand_r:[145,126],hind:[198,117]}[id];
      const [stride,lift]=s.feet[id], extension=clamp((ly-toe[1]+16)/16);
      const hold=extension*extension*(3-2*extension);
      // A whole toe pad retains its round printed outline even at the peak of
      // the step. Only the concealed junction interpolates up to the shoulder.
      const airborne=s.shot==='spawn'&&s.y<0;
      const landed=s.shot==='spawn'||s.shot==='defeat';
      const tx=lx+stride+((airborne||landed)?s.x:0);
      const ty=ly-lift+(airborne?s.y:0);
      wx+=(tx-wx)*hold;
      wy+=(ty-wy)*hold;
    }
    return [restBounds[0]+wx*scale,restBounds[1]+wy*scale];
  }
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
  function geometry(phase,id='attack'){
    const s=state(phase,id);s.shot=id;
    const p=s.p,tail=tailState(p,s.smear);
    const facialRest=(id==='defeat'&&p[0]>=13)||(id==='hurt'&&p[0]>=3&&p[0]<=8);
    return meshes.map(m=>{
      const [l,t,r,b]=m.box,xy=[];
      for(let i=0;i<m.uv.length;i+=2){const x=l+m.uv[i]*(r-l),y=t+m.uv[i+1]*(b-t);
        const point=stage(m.id==='tail'?bendTail(x,y,tail.bases):posePoint(m.id,x,y,p,s),s,m.id,[x,y]);
        xy.push(...point);
      }
      const normal=m.id==='head'||m.id==='eyes';
      const alpha=m.id==='face_rest'?Number(facialRest):normal?Number(!facialRest):1;
      return {...m,xy,alpha};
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
  function draw(ctx,phase,{rig=false,clip='attack'}={}){
    if(!images.head)return;
    const s=state(phase,clip);s.shot=clip;const p=s.p;
    for(const m of geometry(phase,clip)){
      if(!m.alpha)continue;
      ctx.save();ctx.globalAlpha*=m.alpha;
      for(let k=0;k<m.tris.length;k+=3)triangle(ctx,images[m.id],m,k);
      ctx.restore();
    }
    if(!rig)return;ctx.save();ctx.strokeStyle='#3a6977';ctx.fillStyle='#aaffd0';ctx.lineWidth=2;
    function chain(points,leg,sole){const projected=points.map((a,i)=>stage(a,s,i?leg:null,i?sole:null));ctx.beginPath();projected.forEach(([x,y],i)=>i?ctx.lineTo(x,y):ctx.moveTo(x,y));ctx.stroke();
      for(const [x,y] of projected){ctx.beginPath();ctx.arc(x,y,3.4,0,Math.PI*2);ctx.fill();ctx.stroke();}}
    chain(tailState(p,s.smear).animated);
    chain([torso(183,96,p),torso(141,102,p),posePoint('head',87,74,p,s)]);
    for(const [id,ax,ay,bx,by] of [['hand_l',39,117,28,136],['hand_r',146,110,144,137],['hind',191,106,210,129]]){
      chain([torso(ax,ay,p),posePoint(id,bx,by,p,s)],id,[bx,by]);
    }
    ctx.restore();
  }
  window.StageActors=window.StageActors||{};
  window.StageActors.gecko={title:'热尾点',move:'回身尾拍',seconds:lastFrame/30,lastFrame,restBounds,
    parts,beats,clips,rigJoints,load,draw,geometry,poses};
})();
