(() => {
  'use strict';

  // Art-space poses for a right-facing actor. Positive pitch pitches the
  // top of the body forward. lift and advance are measured in body heights.
  // Each animal has a separate weight transfer and contact silhouette.
  const profiles = {
    // times: coil, last windup, contact, end of impact hold, follow, catch, rest.
    // Each pose: advance, lift, pitch, compression, head, tail/secondary, appendage drive.
    tail: {
      seconds:1.30, times:[.18,.27,.36,.40,.52,.71,.96],
      coil:[-.084,.018,-11,.10,-12,-31,-1],
      hit:[.095,.046,13,-.065,10,47,1],
      follow:[.050,.014,7,.006,5,59,.69],
      catch:[-.026,.008,-3,.025,-4,-12,-.21],
    },
    claw: {
      seconds:1.14, times:[.11,.20,.30,.34,.44,.70,.97],
      coil:[-.104,-.004,-11,.12,-11,-16,-1],
      hit:[.169,.043,17,-.065,10,10,1],
      follow:[.074,.018,5,.065,-4,21,.28],
      catch:[.114,.018,9,-.015,5,6,.78],
    },
    wave: {
      seconds:1.40, times:[.20,.26,.37,.41,.52,.70,.96],
      coil:[-.040,-.048,-5,.32,-4,-16,-1],
      hit:[.086,.252,9,-.19,5,12,1],
      follow:[.118,.148,13,-.085,6,33,.75],
      catch:[.018,-.018,-5,.16,-6,-8,-.35],
    },
    pinch: {
      seconds:1.15, times:[.13,.27,.33,.39,.47,.69,.95],
      coil:[-.052,.015,-10,.078,-9,-18,-1],
      hit:[.130,.018,12,-.064,9,16,1],
      follow:[.093,.006,9,.041,7,23,.9],
      catch:[.010,.004,-4,.035,-4,-5,-.18],
    },
    wing: {
      seconds:1.22, times:[.13,.23,.34,.37,.50,.73,.98],
      coil:[-.105,.085,-13,.10,-8,-22,-1],
      hit:[.149,.042,15,-.11,12,20,1],
      follow:[.101,.103,3,-.04,4,39,.69],
      catch:[-.026,.028,-6,.052,-6,-10,-.28],
    },
    pounce: {
      seconds:1.32, times:[.21,.30,.42,.46,.57,.72,.96],
      coil:[-.109,-.018,-7,.245,-10,-15,-1],
      hit:[.167,.180,12,-.14,12,13,1],
      follow:[.151,.085,18,-.04,8,27,.75],
      catch:[.010,-.015,6,.19,-8,-9,-.38],
    },
    horn: {
      seconds:1.51, times:[.24,.32,.42,.49,.57,.77,.99],
      coil:[-.11,.007,-6,.125,19,-13,-1],
      hit:[.157,.034,12,-.065,-14,16,1],
      follow:[.130,.058,8,-.025,-22,29,.75],
      catch:[.014,.004,-3,.085,4,-7,-.22],
    },
    shell: {
      seconds:1.49, times:[.16,.35,.45,.50,.56,.73,.99],
      coil:[-.052,.112,-12,-.055,-11,-14,-1],
      hit:[.098,-.026,12,.19,15,15,1],
      follow:[.071,-.010,8,.11,9,22,.70],
      catch:[-.011,.042,-5,-.038,-6,-5,-.19],
    },
    peck: {
      seconds:1.23, times:[.12,.27,.38,.42,.55,.69,.97],
      coil:[-.076,.018,-14,.116,-15,-18,-1],
      hit:[.151,.166,12,-.105,15,12,1],
      follow:[.097,.097,8,-.033,2,32,.72],
      catch:[-.009,-.008,4,.145,-8,-7,-.30],
    },
    screech: {
      seconds:1.35, times:[.17,.28,.38,.44,.55,.75,.98],
      coil:[-.045,.036,-9,.17,-14,-15,-1],
      hit:[.099,.097,8,-.13,11,21,1],
      follow:[.066,.062,4,-.035,5,39,.73],
      catch:[-.025,.024,-5,.071,-5,-13,-.27],
    },
  };

  const neutral = [0,0,0,0,0,0,0];
  for(const profile of Object.values(profiles)){
    profile.keys = [0,...profile.times,1];
    profile.poses = [neutral,profile.coil,profile.coil,profile.hit,profile.hit,
      profile.follow,profile.catch,neutral,neutral];
    // The badger checks its shoulder after the first shove and drives the
    // opposite paw a second time. Keep a distinct load and a brief hit.
    if(profile===profiles.claw){
      profile.keys.splice(6,0,.58,.63);
      profile.poses.splice(6,0,[.053,.011,-2,.075,-4,10,-.19],
        [.132,.024,12,-.032,7,4,.91]);
    }
  }
  function sample(profile, time) {
    const ts=profile.keys, poses=profile.poses;
    let i=1;
    while(i<ts.length-1 && time>ts[i])i++;
    let u=Math.max(0,Math.min(1,(time-ts[i-1])/(ts[i]-ts[i-1])));
    // Fast strikes accelerate into the target, then hold the contact drawing.
    u=i===3?u*u:u*u*(3-2*u);
    return poses[i-1].map((a,j)=>a+(poses[i][j]-a)*u);
  }
  function events(pet) {
    const [coil,windup,contact,hold,follow,catchAt,settle]=profiles[pet.attack].times;
    const contacts=pet.attack==='claw'?[contact,.63]:[contact];
    return {coil,windup,contact,contacts,hold,follow,catch:catchAt,settle};
  }
  function at(rig,t) {
    const profile=profiles[rig.pet.attack], e=rig.energy, side=rig.side;
    const [advance,lift,pitch,compression,look,secondary,drive]=sample(profile,t);
    const lag=t>=1?0:sample(profile,Math.max(0,t-.032))[6], fixed=rig.form.inverted;
    const broadClaw=rig.pet.attack==='claw'&&rig.form.stage>=3;
    const shortBell=rig.pet.attack==='wave'&&rig.form.stage===2;
    return {x:advance*e*side*(broadClaw?.80:1),lift:lift*e*(fixed?.28:shortBell?.72:1),
      tilt:pitch*e*side*(fixed?.39:broadClaw?.86:1),squash:compression*e*(fixed?.52:1),
      look:look*e*side,tip:secondary*e,sweep:drive*e,opened:lag*e,
      strike:Math.max(0,drive)*e,s:t*Math.PI*2,side};
  }

  function reach(part,rig,axis,vertical,limit,slot) {
    // A planted paw can start below, ahead of or behind its shoulder on the
    // different plates. Rotate its actual lever towards the intended contact.
    const image=rig.images?.[slot];
    if(!image)return -rig.side*limit*.75;
    const dx=part.offset[0]+image.width*.50-part.pivot[0];
    const dy=part.offset[1]+image.height*.70-part.pivot[1];
    const desired=Math.atan2(vertical,axis*rig.side);
    const delta=Math.atan2(Math.sin(desired-Math.atan2(dy,dx)),Math.cos(desired-Math.atan2(dy,dx)));
    return Math.max(-limit,Math.min(limit,delta*180/Math.PI));
  }
  function limb(part,slot,rig,pose) {
    const role=part.role, species=rig.pet.attack, dir=rig.side;
    const pivotSide=part.side??(part.pivot[0]>rig.form.width*.5?1:-1);
    const drive=pose.sweep, lag=pose.opened;
    let angle=0,dx=0,dy=0,scaleX=1,scaleY=1,counter=0;
    const wing=role==='wing';
    const leg=['hind','front','left','right'].includes(role);
    const head=role==='head'||role==='horn'||role==='beak';
    if(head){
      angle=pose.look;
      if(['peck','pounce','horn','claw'].includes(species)){
        dx=dir*drive*({peck:.050,pounce:.034,horn:.019,claw:.018})[species];
        dy=species==='peck'?.011*drive:0;
      }
    }else if(role==='crest'||role==='ear'){
      angle=pose.look+dir*(lag-drive)*12;
    }else if(role==='tail'){
      angle=species==='tail'?pose.tip:pose.tip*pivotSide*.53;
      if(species==='tail'){
        scaleX=1+.10*Math.max(0,drive);scaleY=1-.04*Math.max(0,drive);
      }
    }else if(species==='wave'){
      if(role==='canopy'){
        scaleX=1-.09*drive;scaleY=1+.075*drive;dy=-drive*.016;
      }else if(role==='tentacle'){
        angle=(lag*16+(drive-lag)*19)*pivotSide;scaleY=1+.14*lag;dy=.022*lag;
      }
    }else if(species==='pinch'&&(role==='claw'||role==='right')){
      const major=role==='claw';
      angle=reach(part,rig,1,major?-.05:.1,major?26:20,slot)*(major?drive:lag);
      dx=dir*(major?.040:.027)*drive;dy=major?-.018*drive:.006*lag;
      scaleX=1+(major?.068:.034)*drive;
    }else if((species==='wing'&&(wing||['left','right','front'].includes(role)))||
       (species==='screech'&&wing)){
      // Far membrane opens first; the near palm sends the second pressure beat.
      const near=slot===rig.form.parts.findIndex(p=>p.role===role);
      const flap=near?drive:lag;
      angle=-pivotSide*flap*(species==='screech'?26:22);
      scaleX=1+flap*.115;scaleY=1+.068*flap;dy=-flap*.013;
    }else if(species==='peck'&&wing){
      angle=-pivotSide*(drive*22+lag*5);scaleX=1+.061*drive;dy=-.016*drive;
    }else if(species==='shell'&&role==='shell'){
      angle=dir*drive*13;dy=.025*drive;scaleY=1-.048*drive;
    }else if(leg){
      const front=role==='front', hind=role==='hind';
      if(species==='peck'){
        const legs=rig.form.parts.filter(p=>p.role==='hind');
        const fore=rig.form.parts.find(p=>p.role==='front') ||
          (rig.form.stage===5?legs[0]:legs.sort((a,b)=>(b.pivot[0]-a.pivot[0])*dir)[0]);
        const near=part===fore;
        const readyLeg=drive<0?.42:1;
        const kickLimit=rig.form.stage===5?100:66;
        angle=near?reach(part,rig,1,.09,kickLimit,slot)*drive*readyLeg:dir*lag*15;
        dx=dir*drive*(near?.051:-.014);dy=near?-.033*Math.abs(drive):-.026*Math.max(0,lag);
      }else if(species==='claw'&&front){
        angle=reach(part,rig,1,.03,39,slot)*drive*(drive<0?.51:1);
        dx=dir*.037*drive;dy=-.027*drive;
      }else if(species==='pounce'){
        angle=hind?reach(part,rig,-1,.35,32,slot)*drive:reach(part,rig,1,.55,25,slot)*lag;
        dx=dir*(hind?-.023:.031)*drive;dy=(hind?.014:.012)*lag;
      }else if(species==='shell'&&front){
        angle=reach(part,rig,1,.70,27,slot)*drive;dy=.047*drive;dx=dir*.032*drive;
      }else if(species==='horn'){
        angle=dir*(front?-11:13)*lag;dx=dir*drive*(front?.013:-.015);
      }else{
        angle=pivotSide*lag*9;dx=dir*.009*drive;counter=.32;
      }
    }else if(wing){
      angle=pivotSide*lag*13;
    }
    if(rig.form.inverted&&leg)return {angle:0,dx:0,dy:0,scaleX:1,scaleY:1,counter:0};
    return {angle,dx,dy,scaleX,scaleY,counter};
  }
  window.PetAttackPoses={at,limb,events,duration:pet=>profiles[pet.attack].seconds};
})();
