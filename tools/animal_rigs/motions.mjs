// Key times are fractions of each action. Rotations are relative to each
// individually placed joint. Rigby2D stores angles counter-clockwise (Y up).
export function makeActions(character, chains, height) {
  const direction = character.facing === 'right' ? -1 : 1;
  const face = direction * (character.head_influence ?? 1);
  const airborne = /fly|hover|wings|swim|glid|aquatic/.test(character.pose);
  const heavy = /shield|tank|heavy|shell|armor/.test(character.pose);
  const casting = /wand|staff|mage|cast|music|ranged|book|torch/.test(character.pose);
  const archer = /bow_archer|spear/.test(character.pose);
  const boxer = /box|martial|ninja|wrapped/.test(character.pose);
  const finned = /aquatic|octopus|shuffle/.test(character.pose);
  const actions = [];
  let ops, clip, seconds, beats;
  function begin(name, duration, phases) {
    clip = name;
    seconds = duration;
    beats = phases;
    ops = [{op:'add_animation', name, duration}];
    actions.push(ops);
  }
  function angle(bone, values, strength = 1) {
    if (!bone) return;
    values.forEach((value, i) => ops.push({op:'set_bone_key', animation:clip,
      bone, channel:'rotate', value:value * strength,
      time:+(seconds * beats[i]).toFixed(5), curve:'easeInOut'}));
  }
  function chain(part, values, strength, distal = 0.4) {
    (chains[part] ?? []).forEach((bone, i) => angle(bone, values, strength * (i ? distal : 1)));
  }
  function lift(values) {
    values.forEach((value, i) => ops.push({op:'set_bone_key', animation:clip,
      bone:'root', channel:'translate', x:0, y:value * height,
      time:+(seconds * beats[i]).toFixed(5), curve:'easeInOut'}));
  }
  // The body breathes over planted feet. The outer hand and accessories follow
  // the upward breath with a small counter-rotation to keep the grip intact.
  begin('idle', heavy ? 2.25 : 1.9, [0, .28, .61, .84, 1]);
  angle('chest', [0, 1.8, -.9, -.4, 0], direction);
  angle('head', [0, -2.8, 1.5, 1, 0], face);
  chain('arm', [0, 4, -2, -1, 0], direction);
  chain('other_arm', [0, -2.8, 1, .6, 0], direction);
  chain('tail', [0, 5, -2.5, -2, 0], direction);
  chain('tentacle', [0, -4, 2.5, 1, 0], direction);
  if (airborne) lift([0, .012, -.004, -.002, 0]);

  begin('move', airborne ? .82 : heavy ? .76 : .64, [0, .25, .5, .75, 1]);
  const stride = airborne ? 9 : heavy ? 13 : 18;
  chain('leg', [0, stride, 0, -stride, 0], direction * (finned ? .58 : 1), -.40);
  chain('other_leg', [0, -stride, 0, stride, 0], direction * (finned ? .58 : 1), -.40);
  chain('arm', [0, -10, 0, 10, 0], direction);
  chain('other_arm', [0, 11, 0, -11, 0], direction);
  chain('tail', [0, -8, 0, 9, 0], direction);
  chain('tentacle', [0, 12, 0, -10, 0], direction);
  angle('chest', [0, -2.2, 0, 2.2, 0], direction);
  angle('head', [0, 2.4, 0, -2.4, 0], face);
  lift([0, .026, 0, airborne ? -.01 : .023, 0]);

  // Anticipation, contact, recoil, return. Contact occurs early enough for
  // short melee windows, with a stronger forearm accent on casting poses.
  begin('attack', heavy ? .66 : .54, [0, .24, .45, .65, 1]);
  angle('chest', [0, -5, 8, 3, 0], direction);
  angle('head', [0, 3.2, -5.0, -1.2, 0], face);
  chain('arm', archer ? [0, 10, -12, -4, 0] : [0, -14, casting ? 25 : 21, 7, 0], direction, casting ? .55 : .35);
  chain('other_arm', archer ? [0, -13, 18, 5, 0] : boxer ? [0, 12, -15, -4, 0] : [0, 5, -8, -3, 0], direction);
  chain('leg', [0, 4, -4, -2, 0], direction);
  chain('tail', [0, -7, 12, 6, 0], direction);
  chain('tentacle', [0, -11, 16, 4, 0], direction);
  if (!chains.arm) lift([0, -.018, .045, .012, 0]);

  begin('reveal', .84, [0, .18, .45, .72, 1]);
  angle('chest', [0, -3.8, 5.8, -1.8, 0], direction);
  angle('head', [0, 4, -7.2, 2, 0], face);
  chain('arm', [0, -5, 19, 9, 0], direction);
  chain('other_arm', [0, 3, -10, -4, 0], direction);
  chain('tail', [0, -4, 11, -4, 0], direction);
  chain('tentacle', [0, 5, -11, 5, 0], direction);
  lift([0, -.009, .032, 0, 0]);
  return actions;
}
