// These are the actual shoulder-to-paw and hip-to-boot painted attachments.
// Most swing is keyed at the new attachment pivots. Turning the old forearm
// a long way would lift the painted shoulder clear of the shirt.
function angles(api, tracks) {
  for (const [bone, values] of Object.entries(tracks)) api.rot(bone, values);
}

// Raise the hip enough to keep the lowest boot at its neutral clearance,
// then add the authored flight path. Works with different leg lengths.
function travel(api, xs, jump) {
  const soleY = index => Math.min(api.worldPoint('foot_l',index,1).y, api.worldPoint('foot_r',index,1).y);
  const rest = soleY(0);
  api.worldShift('root', xs, jump.map((y,i) => y + (rest-soleY(i))/api.height));
}

function mouse(api) {
  api.clip(1.52,[0,.09,.19,.25,.33,.40,.48,.55,.62,.70,.77,.86,.94,1]);
  api.label('折影疾步',[
    {t:.19,text:'压低蓄势'},{t:.33,text:'贴地疾行'},{t:.55,text:'抵地急刹'},{t:.70,text:'反蹬折返'}
  ]);
  // The long first stride leads screen-left. The planted lead leg and the
  // reversal of the ears and tail announce the brake before the return.
  angles(api,{
    hip:      [0,-2,-4, 5, 8, 7,  5, -8,-12, -6,  6, -3, 1,0],
    chest:    [0,-5,-9,18,24,20, 15,-15,-18,-11, 15, -7, 3,0],
    head:     [0, 2, 5,-8,-14,-10, -6, 5,  9,  6,-11,  5,-2,0],
    'leg:0':  [0,-4,-6, 5, 5,-4, -5, 3,  6,  3, -3,  3, 1,0],
    'other_leg:0':[0,3,6,-4,-6, 3, 4,-2, -5, -3,  4, -2,-1,0],
    foot_l:   [0,14,26,-39,-58,32, 42,-57,-36, 38, 51,-29, 8,0],
    foot_r:   [0,-10,-17,37,51,-33,-47, 32, 24,-43,-39, 21,-5,0],
    hand_l:   [0, 8,25,-17,-27,20, 25,-38,-47, 25, 35,-16, 5,0],
    hand_r:   [0,-9,-22,32, 53,-26,-43,49, 32,-39,-46, 19,-6,0],
    tail_tip: [0,12,26,-20,-33,-21, -9,-18, 47, 61,  9,-30,14,0],
    ear_l:    [0, 3, 9, -7,-17,-10,  0,  9, 13,  3, -9,  7,-2,0],
    ear_r:    [0, 1, 5, -3,-10,-17, -5,  3, 11, 12, -4, -3, 5,0]
  });
  api.worldShift('chest',Array(14).fill(0),
    [0,-.014,-.035,-.015,.035,.022,.029,.027,.012,.024,.026,.011,0,0]);
  travel(api,[0,.04,.12,.04,-.27,-.49,-.61,-.63,-.58,-.27,.07,.12,-.025,0],
    [0,0,0,.02,.06,.022,.006,0,0,.07,.09,.015,0,0]);
}

function cat(api) {
  api.clip(1.68,[0,.09,.18,.25,.33,.40,.48,.57,.64,.71,.78,.87,.94,1]);
  api.label('月牙双爪',[
    {t:.18,text:'低伏藏爪'},{t:.33,text:'前爪横扫'},{t:.57,text:'跃空反切'},{t:.78,text:'落地收爪'}
  ]);
  angles(api,{
    hip:    [0, 2, 6, 2,-8,-4, 7, 12, 7,-4, -7, 0, 2,0],
    chest:  [0, 9,17,13,32,18,-11,-25,-9,13, 20, 6,-3,0],
    head:   [0,-4,-9,-5,-15,-7,  6, 12, 5,-8,-10,-3, 2,0],
    'arm:0':[0,0, 2, 2,-1,-2, 2, -2,-1, 1,  2, 1, 0,0],
    'other_arm:0':[0,0,2,-1,-4,-2,2,-4,-2,1,1,0,0,0],
    'leg:0':[0,1,5, 5, -4,-3, 4,  6, 4, 0, -3, 3, 0,0],
    'other_leg:0':[0,-1,-5,-5,3,2,-3,-6,-3,0,4,-2,0,0],
    foot_l: [0, 8,30,28,-45,-29,34, 60,30,-7,-24,13,-4,0],
    foot_r: [0,-9,-23,-22,43,22,-25,-51,-34,7, 21,-9,3,0],
    tail_tip:[0,8,22,28,-10,-30,-16,28,46,24,-20,-31,8,0]
  });
  // The two arcs cross in time as well as on screen. One paw retracts as
  // the opposite one comes around. Keep the face counter-rotated for aim.
  api.worldAngle('hand_l',[0,-21,-55,-71,58,84,30,-38,-64,-21,16,10,-3,0]);
  api.worldAngle('hand_r',[0,-12,-36,-42,38,54,93,-59,-81,-35,-12,9,3,0]);
  api.worldShift('chest',Array(14).fill(0),
    [0,-.039,-.094,-.066,-.015,-.011,.012,.015,0,-.025,-.074,-.03,0,0]);
  travel(api,[0,.015,.06,.015,-.33,-.37,-.24,-.10,-.04,-.12,-.20,-.15,-.04,0],
    [0,0,0,.015,.045,.10,.29,.41,.37,.18,0,0,0,0]);
}

function frog(api) {
  api.clip(1.86,[0,.08,.17,.25,.32,.40,.50,.58,.65,.72,.76,.85,.93,1]);
  api.label('震地星杖',[
    {t:.17,text:'压杖蓄力'},{t:.40,text:'蹬地腾空'},{t:.58,text:'高举定势'},{t:.76,text:'落杖震地'}
  ]);
  angles(api,{
    hip:      [0,-1,-3,-6,  3,  5,  5,  4,  3, -4, -6,  1,1,0],
    chest:    [0,-6,-9,-12,10, 16, 11,  6,  1,-14,-18,-10,2,0],
    head:     [0, 3, 6,  8,-5, -9, -8, -4,  1,  8, 11,  4,-2,0],
    'arm:0':  [0,-5,-7, -9,-6,-21,-32,-36,-22,  9, 18,  4,0,0],
    'arm:1':  [0, 0, 3,  2, 0, -3, -5, -5, -2,  4,  8,  2,0,0],
    hand_r:   [0,-5,-15,-18,22,41,61,72,41,-44,-59,-24,5,0],
    'leg:0':  [0, 4, 6,  8,-6, -4,  5,  6,  3, -3, -5,  3,0,0],
    'other_leg:0':[0,-4,-6,-8, 6,4,-5,-6,-3,3,5,-3,0,0],
    foot_l:   [0,-13,-31,-44,27,12,-54,-63,-39,18,-28,-19,5,0],
    foot_r:   [0, 14, 33, 45,-21,-12,53, 64,40,-17,28,18,-5,0]
  });
  // This painted hand and the entire drawn staff share one attachment
  // transform. The high arc opens on the outside of the silhouette; the
  // downstroke rotates back to near vertical and ends on the planted tip.
  api.worldAngle('hand_l',[0,8,19,24,35,51,60,67,52,16,0,0,-3,0]);
  api.worldShift('chest',Array(14).fill(0),
    [0,-.035,-.063,-.083,-.02,.006,.014,.014,0,-.031,-.132,-.065,0,0]);
  travel(api,[0,.01,.025,.032,-.01,-.065,-.12,-.14,-.15,-.18,-.20,-.14,-.05,0],
    [0,0,0,0,.09,.34,.55,.62,.52,.14,0,0,0,0]);
  // At impact the staff extends through the grasping shoulder's reach while
  // the outer shoulder point stays buried under the sleeve.
  api.worldShift('hand_l',Array(14).fill(0),[0,0,0,0,0,0,0,0,0,-.012,-.042,-.024,-.007,0]);
}

export function agile(id,api) {
  const animate = {mouse,cat,frog}[id];
  if (!animate) throw Error('Unknown agile action: '+id);
  animate(api);
}
