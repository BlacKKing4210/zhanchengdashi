// 火团犬。All angles are in degrees. Time is a fraction of the attack clip.
(() => {
  'use strict';
  const labels = {
    head:'常态脸', head_charge:'闭眼蓄气', head_bark:'张口吠叫', body:'杏色圆身',
    tail:'双瓣火尾', ear:'近侧炭耳', ear_far:'远侧炭耳', front:'近前腿',
    front_far:'远前腿', hind:'近后腿', hind_far:'远后腿',
  };
  const parts = Object.entries(labels).map(([id,label]) => ({id,label,src:'dog/'+id+'.png'}));
  const art = {};
  const radians = degrees => degrees*Math.PI/180;
  const limit = value => Math.max(0, Math.min(1, value));

  // Each block is an editable pose track. Independent overlaps keep the tail and
  // ears from snapping when the body leads with its chest. Ground is fixed at 280.
  const trunk = [
    // t      x   y   angle width depth
    [0,       0,  0,   0, 1,    1],
    [.044,   -4,  5,   4, 1.05, .94],
    [.104,  -14,-11, -12, .95,  1.06],
    [.141,  -16,-13, -14, .94,  1.07],
    [.181,    6,  5,   4, 1.06, .95],
    [.217,   11,  8,   5, 1.09, .92],
    [.26,     8,  6,   3, 1.055,.95],
    [.395,    9,  6,   3, 1.06, .95],
    [.435,   15,  7,   5, 1.09, .93],
    [.52,    10,  5,   3, 1.045,.96],
    [.615,   14,  7,   5, 1.085,.935],
    [.742,    7,  6,   3, 1.045,.96],
    [.797,    3,  7,   3, 1.04, .96],
    [.87,    -4, -4,  -4, .97, 1.025],
    [.942,    1,  1,    1, 1.008,.993],
    [1,       0,  0,    0, 1,     1],
  ];
  const head = [
    // t      side height  relative tilt
    [0,       0,   0,    0], [.055,-3,4,4], [.106,-5,-3,-13],
    [.148,-6,-5,-15], [.182,3,6,8], [.22,8,7,12], [.276,5,5,6],
    [.397,5,4,5], [.435,10,4,2], [.525,5,5,5], [.616,8,6,3],
    [.731,5,5,5], [.796,3,6,8], [.878,-3,-2,-5], [.949,1,0,1], [1,0,0,0],
  ];
  const tail = [
    // t      root rotation   tip bend
    [0,0,0], [.055,8,4], [.13,-25,-13], [.176,-31,-18], [.238,20,14],
    [.30,9,11], [.37,-6,-5], [.448,10,8], [.515,-4,-4], [.62,13,9],
    [.708,0,-2], [.789,-9,-6], [.878,9,8], [.954,-5,-3], [1,0,0],
  ];
  const ears = [
    // t        near-root  near-tip far-root far-tip
    [0,0,0,0,0], [.063,2,5,2,-3], [.132,14,16,-9,8], [.17,22,21,-14,13],
    [.201,-16,-21,15,-14], [.233,-23,-22,21,-17], [.288,7,12,-5,5],
    [.36,-2,-5,4,-4], [.446,-15,-11,11,-8], [.522,2,7,-2,2],
    [.637,-13,-10,9,-6], [.742,0,4,-1,1], [.798,4,8,-3,1],
    [.895,13,11,-7,6], [.946,-6,-7,4,-3], [1,0,0,0,0],
  ];
  function sample(track,t) {
    const i=track.findIndex(key=>key[0]>=t);
    if(i<=0) return (i===0 ? track[0] : track[track.length-1]).slice(1);
    const a=track[i-1], b=track[i];
    let mix=(t-a[0])/(b[0]-a[0]);
    mix=mix*mix*(3-2*mix);
    return b.slice(1).map((hi,k)=>a[k+1]+(hi-a[k+1])*mix);
  }

  function makeGrid(cols,rows) {
    const uv=[],tris=[];
    for(let row=0;row<=rows;row++) for(let col=0;col<=cols;col++) {
      uv.push(col/cols,row/rows);
      if(row<rows && col<cols) {
        const a=row*(cols+1)+col, b=a+1, c=a+cols+1, d=c+1;
        tris.push(a,b,c,b,d,c);
      }
    }
    return {uv,tris};
  }
  const grids={ torso:makeGrid(5,4), ear:makeGrid(3,3), tail:makeGrid(4,5), leg:makeGrid(3,4), jaw:makeGrid(2,12) };
  function deform(ctx,img,grid,point) {
    const xy=[];
    for(let i=0;i<grid.uv.length;i+=2) xy.push(...point(grid.uv[i],grid.uv[i+1]));
    window.TrialMesh.paint(ctx,img,xy,grid.uv,grid.tris);
  }
  const feet = [
    {id:'hind_far',x:-27,y:18,ground:273,width:25,offset:-1,rootU:.42,press:-2},
    {id:'front_far',x:63,y:17,ground:273,width:25,offset:1,rootU:.40,press:4},
    {id:'hind',x:-45,y:15,ground:280,width:30,offset:0,rootU:.37,press:-3},
    {id:'front',x:24,y:16,ground:280,width:29,offset:4,rootU:.39,press:4},
  ];
  const skeleton={
    hip:[0,0], neck:[28,-43], tailRoot:[-76,-3],
    earNear:[-51,-46], earFar:[15,-54], legs:feet,
  };
  function stroke(ctx,from,to) {
    ctx.beginPath();ctx.moveTo(...from);ctx.lineTo(...to);ctx.stroke();
  }
  function draw(ctx,phase,opts={}) {
    if(!art.body) return;
    const t=limit(phase), frame=t*70;
    // Keep the frame-eight intake apex, then put the chest through its release
    // pose on frame eleven. The offset tapers away before the sustained calls.
    const releaseLead=2.8*limit((frame-8)/2.5)*limit((18-frame)/5);
    const acted=(frame+releaseLead)/70;
    const [bodyX,bodyY,bodyAngle,width,depth]=sample(trunk,acted);
    const [chinX,chinY,chinAngle]=sample(head,acted), [tailRoot,tailTip]=sample(tail,t);
    const [nearEar,nearBend,farEar,farBend]=sample(ears,t);
    // Short six-frame breath pulses have a planted silhouette. Flame tips catch
    // up after the chest; only the attack sustain carries the repeated motion.
    const envelope=limit((frame-13)/3)*limit((60-frame)/3);
    const cycle=(frame-14)*Math.PI/3;
    const breath=Math.sin(cycle)*envelope;
    const follow=Math.sin(cycle-.85)*envelope;
    const tipFollow=Math.sin(cycle-1.45)*envelope;
    const brace=limit((frame-10)/4)*limit((59-frame)/4);
    const dx=bodyX*.43+breath*1.2, dy=bodyY*.22+breath*2.3+2.25*brace;
    const ang=bodyAngle*.27+breath*.45;
    const sx=1+(width-1)*.54+breath*.009, sy=1+(depth-1)*.13-breath*.005;
    const hx=chinX*.32+breath*.65, hy=chinY*.11+breath*.55+.75*brace, hr=chinAngle*.24+follow*1.0;
    const tr=tailRoot*.75+follow*12, tw=tailTip*.80+tipFollow*12;
    const en=nearEar*.55+follow*4, et=nearBend*.60+tipFollow*4.5;
    const ef=farEar*.18-follow*2, eft=farBend*.26-tipFollow*2.5;
    const rot=radians(ang), ox=216+dx, oy=217+dy;
    function toWorld(x,y) {
      return [ox+Math.cos(rot)*x*sx-Math.sin(rot)*y*sy,
              oy+Math.sin(rot)*x*sx+Math.cos(rot)*y*sy];
    }
    const load=sample([[0,0],[.113,-.5],[.218,1],[.44,1],[.755,.83],[.88,-.1],[1,0]],t)[0];
    const legLines=[];
    function leg(part) {
      const [jointX,jointY]=toWorld(part.x,part.y);
      // Far forepaw lifts briefly with the chin; the near hind paw remains planted.
      const raised=part.id==='front_far' ? sample([[0,0],[.067,1],[.115,7],[.15,6],[.21,0],[1,0]],t)[0] : 0;
      const groundY=part.ground-raised;
      const toeX=216+part.x+part.offset+Math.max(0,load)*part.press;
      const soft=Math.max(0,load)*(part.id.startsWith('hind')?-4:2);
      deform(ctx,art[part.id],grids.leg,(u,v)=>{
        const skin=v*v*(3-2*v);
        const mid=Math.sin(v*Math.PI);
        const x=jointX+(toeX-jointX)*skin + (u-part.rootU)*part.width + mid*soft;
        const y=jointY+(groundY-jointY)*v;
        return [x,y];
      });
      legLines.push([[jointX,jointY],[toeX,groundY-3]]);
    }
    function bodySpace() {ctx.translate(ox,oy);ctx.rotate(rot);ctx.scale(sx,sy);}
    function ear(id,x,y,w,h,rotation,bend,far) {
      ctx.save();ctx.translate(x,y);ctx.rotate(radians(rotation));
      deform(ctx,art[id],grids.ear,(u,v)=>{
        const influence=far ? Math.pow(1-v,1.5) : Math.pow(1-u,1.5);
        return [(u-(far?.24:.82))*w+bend*.29*influence, (v-(far?.91:.72))*h+bend*.49*influence];
      });
      ctx.restore();
    }
    ctx.save();
    leg(feet[0]);leg(feet[1]);
    ctx.save();bodySpace();
    // Tail root is buried in the hip. Bend is strongest at the tip of its fan.
    ctx.save();ctx.translate(...skeleton.tailRoot);ctx.rotate(radians(tr));
    deform(ctx,art.tail,grids.tail,(u,v)=>{
      const weight=Math.pow(1-v,1.55);
      return [(u-.70)*82+tw*.85*weight,(v-.88)*73+tw*.33*weight*(1-u)];
    });
    ctx.restore();ctx.restore();
    leg(feet[2]);leg(feet[3]);
    ctx.save();bodySpace();
    deform(ctx,art.body,grids.torso,(u,v)=>{
      // Mid-belly carries the breath between chest and anchored hip.
      const belly=Math.sin(u*Math.PI)*v*v;
      const up=(1-v)*(1-v);
      return [-79+u*165+Math.sin(v*Math.PI)*load*(u-.38)*5+hx*up,
              -111+v*151+belly*load*2.8+up*(hy+hr*.75+breath*2.2) ];
    });
    ctx.translate(skeleton.neck[0]+hx,skeleton.neck[1]+hy);ctx.rotate(radians(hr));
    ear('ear_far',...skeleton.earFar,34,42,ef,eft,true);
    const charge=(acted>=.067&&acted<.177)||(acted>=.785&&acted<.848);
    const bark=acted>=.177&&acted<.785;
    // Keep the same slot order through every pose so a VAT bake can encode swaps.
    const faceAlpha={head:!charge&&!bark,head_charge:charge,head_bark:bark};
    // Slide the entire facial plane inward during the inhale. Pin both swaps to
    // the same nose location; only vertices below the upper lip open the jaw.
    const faceX=-38-8*limit((frame-2)/5)*limit((65-frame)/7);
    for(const id of ['head','head_charge','head_bark']) {
      ctx.save();ctx.globalAlpha*=Number(faceAlpha[id]);
      if(id==='head_bark') {
        const jaw=follow*20-3*envelope;
        deform(ctx,art[id],grids.jaw,(u,v)=>[
          faceX+102*u,-31+84*v+jaw*limit((v-.62)/.30)
        ]);
      } else {
        window.TrialMesh.sprite(ctx,art[id],faceX,-31,102,84);
      }
      ctx.restore();
    }
    ear('ear',...skeleton.earNear,45,47,en,et,false);
    ctx.restore();
    if(opts.rig) {
      ctx.save();ctx.strokeStyle='#064760';ctx.fillStyle='#8ef8e2';ctx.lineWidth=2.5;
      const spine=[toWorld(...skeleton.tailRoot),toWorld(...skeleton.hip),
        toWorld(skeleton.neck[0]+hx,skeleton.neck[1]+hy)];
      for(let j=0;j<spine.length-1;j++)stroke(ctx,spine[j],spine[j+1]);
      const tipAngle=radians(tr+ang), tailTip=[spine[0][0]+Math.sin(tipAngle)*60-19,spine[0][1]-Math.cos(tipAngle)*60];
      stroke(ctx,spine[0],tailTip);
      legLines.forEach(([a,b])=>stroke(ctx,a,b));
      const neck=spine[2], tilt=radians(ang+hr);
      for(const [x,y] of [skeleton.earFar,skeleton.earNear]) {
        const attach=[neck[0]+Math.cos(tilt)*x-Math.sin(tilt)*y,neck[1]+Math.sin(tilt)*x+Math.cos(tilt)*y];
        stroke(ctx,neck,attach);ctx.beginPath();ctx.arc(...attach,3.5,0,Math.PI*2);ctx.fill();ctx.stroke();
      }
      for(const [x,y] of [...spine,tailTip,...legLines.flat()]) {
        ctx.beginPath();ctx.arc(x,y,3.5,0,Math.PI*2);ctx.fill();ctx.stroke();
      }
      ctx.restore();
    }
    ctx.restore();
  }
  const actor={title:'火团犬',clip:'Attack',seconds:2.366666793823242,skeleton,
    poses:{trunk,head,tail,ears},
    beats:[{t:0,label:'立定'},{t:.115,label:'仰首吸气'},{t:.215,label:'压身开嗓'},
           {t:.615,label:'蓄足再吼'},{t:.875,label:'收声回弹'}],parts,draw,
    async load() {
      await Promise.all(parts.map(async p=>{
        const image=new Image();image.src=p.src;await image.decode();art[p.id]=image;
      }));
    }
  };
  window.TRIAL_ACTORS=window.TRIAL_ACTORS||{};
  window.TRIAL_ACTORS.dog=actor;
})();
