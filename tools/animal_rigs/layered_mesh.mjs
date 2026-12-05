import fs from 'node:fs/promises';
import path from 'node:path';

function visibleRect(image) {
  let left = image.width, top = image.height, right = -1, bottom = -1;
  for (let y = 0; y < image.height; y++) {
    for (let x = 0; x < image.width; x++) {
      if (image.data[(y * image.width + x) * 4 + 3] === 0) continue;
      left = Math.min(left, x); right = Math.max(right, x);
      top = Math.min(top, y); bottom = Math.max(bottom, y);
    }
  }
  if (right < left) throw Error('Empty artwork layer');
  return [left, top, right - left + 1, bottom - top + 1];
}

// Pack the base and cropped moving parts with transparent gutters. Godot
// submits the same ordered triangles in one mesh and one texture draw.
export function packLayers(rows) {
  const gap = 2;
  const width = Math.max(512, ...rows.map(row => row.image.width + 2 * gap));
  let x = gap, y = gap, shelfHeight = 0;
  for (const row of rows) {
    const {width: w, height: h} = row.image;
    if (x + w + gap > width) { x = gap; y += shelfHeight + gap * 2; shelfHeight = 0; }
    row.atlas = [x, y, w, h];
    x += w + gap * 2;
    shelfHeight = Math.max(shelfHeight, h);
  }
  const height = y + shelfHeight + gap;
  const data = new Uint8Array(width * height * 4);
  for (const row of rows) {
    const [left, top, w, h] = row.atlas;
    for (let j = 0; j < h; j++) {
      data.set(row.image.data.subarray(4 * j * w, 4 * (j + 1) * w), 4 * ((top + j) * width + left));
    }
  }
  return {width, height, data};
}

export async function loadLayers(folder, id, image, decodePng, cropImage) {
  const dir = path.join(folder, id);
  const {layers} = JSON.parse(await fs.readFile(path.join(dir, 'manifest.json'), 'utf8'));
  const names = new Set();
  const rows = [];
  for (const layer of layers) {
    if (!/^[A-Za-z_][A-Za-z_0-9-]*$/.test(layer.name) || names.has(layer.name) || path.basename(layer.file) !== layer.file)
      throw Error('Invalid layer declaration for ' + id + ': ' + layer.name);
    names.add(layer.name);
    const pixels = decodePng(await fs.readFile(path.join(dir, layer.file)));
    if (pixels.width !== image.width || pixels.height !== image.height) throw Error(id + ' layer canvas mismatch: ' + layer.name);
    const base = layer.file === 'base.png';
    const rect = base ? [0, 0, image.width, image.height] : visibleRect(pixels);
    rows.push({...layer, base, rect, image: base ? pixels : cropImage(pixels, rect)});
  }
  if (rows.filter(row=>row.base).length !== 1) throw Error(id + ' must have one base layer');
  return rows;
}

export function geometryFor(quads, rows, atlas) {
  if (quads.length !== rows.length) throw Error('Slot and atlas counts differ');
  const uv = [], indices = [];
  for (const [i, q] of quads.entries()) {
    const [x, y, w, h] = rows[i].atlas;
    const start = uv.length / 2;
    for (const [u, v] of q.uvs) uv.push((x + u*w)/atlas.width, (y + v*h)/atlas.height);
    for (const index of (q.triangles ?? [0,1,2,0,2,3])) indices.push(start + index);
  }
  return {uv:uv.map(v=>+v.toFixed(8)), indices};
}
