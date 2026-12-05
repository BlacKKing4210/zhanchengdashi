// Sample the editable work files on the same clock and in the same cropped
// pixel coordinates as the game's baked vertices. No inferred joints.
import fs from 'node:fs/promises';
import path from 'node:path';
import {createHash} from 'node:crypto';
import {pathToFileURL} from 'node:url';

const sdk = process.argv[2] || process.env.RIGBY_HOME;
if (!sdk) throw Error('Supply the official Rigby2D installation directory.');
const sample = path.resolve(process.argv[3]);
const ids = process.argv.slice(4);
if (!ids.length) throw Error('Supply the sample directory and the selected animal IDs.');
const core = name => import(pathToFileURL(path.join(path.resolve(sdk), 'src', name)).href);
const {Pose} = await core('core/pose.js');
const {loadProject} = await core('mcp/tools.js');
const result = {};

for (const id of ids) {
  const file = path.join(sample, 'rigs', id + '.rigby');
  const {doc} = await loadProject(file);
  const game = JSON.parse(await fs.readFile(path.join(sample, 'runtime', id + '.json')));
  const height = game.bounds[3];
  const pose = new Pose(doc);
  pose.updateWorld(doc);
  let first = 0;
  let vertexStart = 0;
  const parts = pose.quads(doc).map(quad => {
    const slot = doc.slots[quad.slot];
    const skinned = quad.attachment.weights;
    const bones = skinned
      ? [...new Set(skinned.flatMap(row => row.filter(w => w.weight > 0).map(w => w.bone)))]
      : [slot.bone];
    const triangles = quad.triangles ?? [0, 1, 2, 0, 2, 3];
    if (triangles.some((idx, i) => game.indices[first + i] !== idx + vertexStart))
      throw Error('Triangle order differs from the work file: ' + id + '/' + slot.name);
    const count = triangles.length;
    const part = {name:slot.name, image:quad.image, bones, first, count};
    first += count;
    vertexStart += quad.positions.length;
    return part;
  });
  if (first !== game.indices.length) throw Error('Slot index layout differs from the game: ' + id);
  const bones = doc.bones.map(({name, parent, length}) => ({name, parent, length}));
  const tracks = {};
  for (const clip of doc.animations) {
    const {duration, intervals, vertices} = game.actions[clip.name];
    if (Math.abs(duration - clip.duration) > 0.00001) throw Error('Clip duration mismatch: ' + id);
    const baked = Buffer.from(vertices, 'base64');
    const samples = Buffer.alloc((intervals + 1) * bones.length * 8);
    let sampleOffset = 0;
    let vertexOffset = 0;
    for (let f = 0; f <= intervals; f++) {
      pose.reset(doc); pose.apply(doc, clip, duration * f / intervals, 1); pose.updateWorld(doc);
      for (const [i, bone] of bones.entries()) {
        for (const localX of [0, bone.length]) {
          const [x, y] = pose.world[i].apply([localX, 0]);
          samples.writeInt16LE(Math.round(x * 16), sampleOffset);
          samples.writeInt16LE(Math.round((height - y) * 16), sampleOffset + 2);
          sampleOffset += 4;
        }
      }
      // Prevent a stale work file or a different structural export from being
      // quietly presented as the skeleton driving today's game artwork.
      for (const quad of pose.quads(doc)) {
        for (const [x, y] of quad.positions) {
          if (Math.abs(baked.readInt16LE(vertexOffset) - Math.round(x * 16)) > 1 ||
              Math.abs(baked.readInt16LE(vertexOffset + 2) - Math.round((height - y) * 16)) > 1)
            throw Error(`Work file and game vertices differ: ${id}/${clip.name}/${f}`);
          vertexOffset += 4;
        }
      }
    }
    if (vertexOffset !== baked.length) throw Error('Vertex count mismatch: ' + id);
    tracks[clip.name] = samples.toString('base64');
  }
  const work_sha256 = createHash('sha256').update(await fs.readFile(file)).digest('hex');
  result[id] = {bones, parts, tracks, work_sha256};
}
process.stdout.write(JSON.stringify(result));
