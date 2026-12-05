// The torso is the pivot for travel. Use the chest centre as a tracked point
// so the dolphin can actually turn over without orbiting the canvas origin.
function stage(api, duration, beats) {
  const samples = [];
  for (let i = 0; i < beats.length - 1; i++) {
    const a = beats[i], b = beats[i + 1];
    const steps = Math.max(2, Math.ceil((b - a) * duration * 24));
    for (let j = 0; j < steps; j++) samples.push([i, j / steps, a + (b - a) * j / steps]);
  }
  samples.push([beats.length - 2, 1, 1]);
  const phases = samples.map(s => s[2]);
  api.clip(duration, phases);
  const neutral = api.worldPoint('chest', 0, .55);
  function interpolate(values) {
    if (values.length !== beats.length) throw Error('Mismatched performance beats');
    return samples.map(([i, u]) => {
      const e = u * u * (3 - 2 * u);
      return values[i] + e * (values[i + 1] - values[i]);
    });
  }
  return {
    rotate(name, values) { if (api.resolve(name)) api.rot(name, interpolate(values)); },
    travel(xs, ys) {
      const x = interpolate(xs), y = interpolate(ys);
      const torso = phases.map((_, i) => api.worldPoint('chest', i, .55));
      api.worldShift('root', x.map((v,i) => v+(neutral.x-torso[i].x)/api.height),
        y.map((v,i) => v+(neutral.y-torso[i].y)/api.height));
    }
  };
}

function sparrow(api) {
  const s = stage(api,1.72,[0,.11,.20,.30,.43,.53,.61,.68,.78,.89,1]);
  // Climb with a hard downbeat, fold into a descending dart, then snap
  // both fans open at different angles to arrest the dive over its mark.
  s.rotate('hip',[0,-5,-15,-28,-8,25,38,29,-17,-5,0]);
  s.rotate('head',[0,6,9,15,3,-4,-6,-9,12,4,0]);
  s.rotate('arm:0',[0,2,7,-6,-5,-7,-8,4,9,-3,0]);
  s.rotate('hand_l',[0,12,48,-33,-9,-36,-46,8,53,27,0]);
  s.rotate('hand_r',[0,-10,-36,28,12,28,39,-5,-43,-20,0]);
  s.rotate('tail',[0,3,14,-6,-9,-18,-20,-2,19,7,0]);
  s.rotate('leg:0',[0,7,19,25,30,34,28,19,-11,3,0]);
  s.rotate('other_leg:0',[0,6,15,21,22,26,33,16,-18,4,0]);
  s.rotate('foot_l',[0,-7,-19,-24,-21,-15,-15,-8,12,-3,0]);
  s.rotate('foot_r',[0,-6,-17,-19,-15,-15,-20,-8,15,-2,0]);
  s.travel([0,.015,.09,.29,.31,.13,-.22,-.43,-.38,-.16,0],
    [0,-.016,.06,.29,.38,.28,.115,.07,.14,.08,0]);
  api.label('折翼穿云',[{t:.20,text:'振翅拔高'},{t:.43,text:'收翼锁定'},{t:.61,text:'贴地俯冲'},{t:.78,text:'开翼急刹'}]);
}

function chicken(api) {
  const s = stage(api,1.78,[0,.11,.22,.30,.41,.50,.59,.72,.78,.89,1]);
  s.rotate('hip',[0,-6,-10,16,22,9,-17,22,25,-8,0]);
  s.rotate('head',[0,6,8,-8,-9,-4,5,-8,-9,6,0]);
  s.rotate('hand_l',[0,-10,44,-23,-32,55,69,-25,-39,23,0]);
  s.rotate('hand_r',[0,8,-36,26,37,-42,-52,31,42,-15,0]);
  s.rotate('arm:0',[0,-2,8,-6,-5,5,10,-8,-8,5,0]);
  s.rotate('comb',[0,5,13,-18,-9,7,12,-16,-23,16,0]);
  s.rotate('backpack',[0,-3,-10,11,14,4,-11,8,14,-9,0]);
  s.rotate('leg:0',[0,8,15,-20,-30,-30,-16,11,22,-7,0]);
  s.rotate('other_leg:0',[0,6,15,21,33,30,21,16,23,-9,0]);
  s.rotate('foot_l',[0,-8,-18,18,26,31,18,-10,-25,10,0]);
  s.rotate('foot_r',[0,-6,-17,-17,-23,-27,-13,-12,-25,9,0]);
  s.travel([0,.015,.04,-.05,-.19,-.24,-.19,-.11,-.10,-.04,0],
    [0,-.025,-.04,.20,.41,.54,.49,.08,-.025,.07,0]);
  api.label('爆羽破空',[{t:.22,text:'压翅蓄力'},{t:.41,text:'蹬地弹射'},{t:.59,text:'空中展翼'},{t:.78,text:'双翼砸落'}]);
}

function pigeon(api) {
  const s = stage(api,1.74,[0,.13,.24,.37,.48,.56,.66,.76,.87,1]);
  s.rotate('hip',[0,-5,11,32,38,12,-36,-20,-6,0]);
  s.rotate('head',[0,4,-6,-14,-19,6,21,8,3,0]);
  s.rotate('hand_l',[0,21,-34,-46,-52,-29,44,12,-19,0]);
  s.rotate('hand_r',[0,-14,22,-10,-39,-48,21,16,-9,0]);
  s.rotate('other_arm:0',[0,-3,4,-2,-6,-9,5,4,-1,0]);
  s.rotate('tail',[0,-4,12,16,20,12,-19,-12,8,0]);
  s.rotate('mailbag',[0,2,11,17,26,32,19,-19,-14,0]);
  s.rotate('leg:0',[0,4,17,22,24,32,19,9,-8,0]);
  s.rotate('other_leg:0',[0,6,15,20,23,26,11,8,-12,0]);
  s.rotate('foot_l',[0,-4,-10,-16,-19,-24,-14,-6,5,0]);
  s.rotate('foot_r',[0,-5,-13,-18,-16,-19,-9,-7,6,0]);
  s.travel([0,.06,-.03,-.31,-.46,-.49,-.20,.19,.13,0],
    [0,-.012,.11,.25,.26,.20,.13,.25,.14,0]);
  api.label('风切急递',[{t:.24,text:'离地加速'},{t:.48,text:'单翼压弯'},{t:.66,text:'反向切出'},{t:.76,text:'邮袋回摆'}]);
}

function dolphin(api) {
  // Keep angular speed continuous through the upside-down silhouette. The
  // tail leads the launch, catches up overhead, then whips through on landing.
  const s = stage(api,1.98,[0,.13,.23,.32,.42,.52,.62,.72,.80,.88,.95,1]);
  s.rotate('hip',[0,9,19,-11,-74,-154,-231,-306,-348,-369,-356,-360]);
  s.rotate('head',[0,-5,-9,8,10,5,-3,-9,-5,4,-2,0]);
  s.rotate('tail_base',[0,-14,-32,28,35,13,-20,-33,5,31,-12,0]);
  s.rotate('tail_fluke',[0,-5,-20,-25,30,23,-4,-25,-24,22,10,0]);
  s.rotate('hand_l',[0,5,20,-8,-28,-32,-20,16,26,-13,5,0]);
  s.rotate('hand_r',[0,-9,-18,13,30,34,20,-14,-28,11,-4,0]);
  s.rotate('other_arm:0',[0,-2,-5,5,7,6,4,-4,-7,3,-2,0]);
  s.travel([0,.045,.11,.07,-.06,-.19,-.30,-.37,-.39,-.30,-.13,0],
    [0,-.017,-.025,.14,.36,.50,.54,.45,.23,-.02,.045,0]);
  api.label('翻潮摆尾',[{t:.23,text:'卷尾蓄浪'},{t:.42,text:'跃起前翻'},{t:.62,text:'空中回旋'},{t:.88,text:'落势甩尾'}]);
}

const performers = {sparrow,chicken,pigeon,dolphin};
export function wings(id, api) { performers[id](api); }
