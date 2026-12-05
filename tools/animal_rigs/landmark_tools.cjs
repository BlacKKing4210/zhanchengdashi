/* Read current sources and draw annotation QA only; never rewrites portraits. */
const fs = require('fs');
const path = require('path');
const crypto = require('crypto');
function dependency(name) {
  try { return require(name); }
  catch (error) {
    if (!process.env.ANIMAL_RIG_NODE_MODULES) throw new Error('Install/use existing ' + name + ' or set ANIMAL_RIG_NODE_MODULES to an existing module directory. ' + error.message);
    return require(path.join(process.env.ANIMAL_RIG_NODE_MODULES, name));
  }
}
const sharp = dependency('sharp');
const { createCanvas, loadImage, GlobalFonts } = dependency('@napi-rs/canvas');
const ROOT = path.resolve(__dirname, '../..');
const QA = path.join(ROOT, 'temp/qa/animal-rig/art');
const OUT = path.join(__dirname, 'landmarks.json');
if (process.env.ANIMAL_RIG_FONT_FILE) GlobalFonts.registerFromPath(process.env.ANIMAL_RIG_FONT_FILE, 'Microsoft YaHei');
const sha = p => crypto.createHash('sha256').update(fs.readFileSync(p)).digest('hex');
function csv(file) {
  const rows = []; let row = [], field = '', quoted = false;
  const txt = fs.readFileSync(file, 'utf8').replace(/^\uFEFF/, '');
  for (let i = 0; i < txt.length; i++) {
    const c = txt[i];
    if (c === '"') { if (quoted && txt[i + 1] === '"') { field += '"'; i++; } else quoted = !quoted; }
    else if (!quoted && (c === ',' || c === '\n')) { row.push(field.replace(/\r$/, '')); field = ''; if (c === '\n') { rows.push(row); row = []; } }
    else field += c;
  }
  if (field || row.length) { row.push(field.replace(/\r$/, '')); rows.push(row); }
  const header = rows.shift();
  return rows.filter(r => r.length > 1).map(r => Object.fromEntries(header.map((h, i) => [h, r[i] || ''])));
}
async function inventory() {
  const manifestPath = path.join(ROOT, 'output/qa/F-ZC-ANIMAL-ART-001/source_manifest.csv');
  const cardsPath = path.join(ROOT, 'config/tables/cards.csv');
  const runtimePath = path.join(ROOT, 'runtime/config/cards.json');
  const manifest = csv(manifestPath), cards = csv(cardsPath), runtime = JSON.parse(fs.readFileSync(runtimePath));
  const animals = [];
  for (const row of manifest) {
    const card = cards.find(c => c.id === row.card_id), bound = runtime.find(c => c.id === row.card_id);
    if (!card || !bound || card.art_path !== row.target_path || bound.art_path !== card.art_path) throw Error('Binding mismatch: ' + row.card_id);
    const file = path.join(ROOT, card.art_path.replace('res://', ''));
    const { data, info } = await sharp(file).ensureAlpha().raw().toBuffer({ resolveWithObject: true });
    let x0 = info.width, y0 = info.height, x1 = -1, y1 = -1;
    for (let y = 0; y < info.height; y++) for (let x = 0; x < info.width; x++) if (data[(y * info.width + x) * 4 + 3] > 0) {
      x0 = Math.min(x0, x); y0 = Math.min(y0, y); x1 = Math.max(x1, x); y1 = Math.max(y1, y);
    }
    if (x1 < 0) throw Error('Empty alpha: ' + row.card_id);
    animals.push({ id: row.card_id, name: card.name, source: card.art_path, source_sha256: sha(file), source_size_px: [info.width, info.height], visible_bbox_px: [x0, y0, x1 - x0 + 1, y1 - y0 + 1], historical_source_file: row.source_file, historical_source_sha256: row.sha256, historical_hash_matches: row.sha256.toLowerCase() === sha(file) });
  }
  return { manifest_sha256: sha(manifestPath), cards_sha256: sha(cardsPath), runtime_cards_sha256: sha(runtimePath), count: animals.length, animals };
}
const colors = { head: '#e23854', head_top: '#fb516b', body: '#1945d7', arm: '#e07500', other_arm: '#c143bb', leg: '#008d77', other_leg: '#32a3ce', tail: '#81572e', tentacle: '#6e3fca', prop_tip: '#9a6900', other_prop_tip: '#a52286' };
async function board(inv, start, count, overlay) {
  const cols = 4, cw = 400, ch = 500, rows = Math.ceil(count / cols);
  const canvas = createCanvas(cols * cw, rows * ch), ctx = canvas.getContext('2d');
  ctx.fillStyle = '#fbf5e6'; ctx.fillRect(0, 0, canvas.width, canvas.height);
  const annotations = overlay ? JSON.parse(fs.readFileSync(OUT)).animals : {};
  for (let i = 0; i < count && start + i < inv.animals.length; i++) {
    const a = inv.animals[start + i], ox = (i % cols) * cw, oy = Math.floor(i / cols) * ch;
    const [bx, by, bw, bh] = a.visible_bbox_px;
    const scale = Math.min(348 / bw, 384 / bh), dw = bw * scale, dh = bh * scale;
    const x = ox + (cw - dw) / 2, y = oy + 62 + (384 - dh) / 2;
    ctx.fillStyle = '#10172c'; ctx.font = 'bold 20px "Microsoft YaHei"'; ctx.fillText(a.id + ' · ' + a.name, ox + 12, oy + 26);
    ctx.font = '13px "Microsoft YaHei"'; ctx.fillText('bbox ' + a.visible_bbox_px.join(', '), ox + 12, oy + 46);
    const img = await loadImage(path.join(ROOT, a.source.replace('res://', '')));
    ctx.drawImage(img, bx, by, bw, bh, x, y, dw, dh);
    ctx.strokeStyle = '#4f656455'; ctx.lineWidth = 1;
    for (let g = 0; g <= 4; g++) {
      const t = g / 4; ctx.beginPath(); ctx.moveTo(x + dw * t, y); ctx.lineTo(x + dw * t, y + dh); ctx.stroke();
      ctx.beginPath(); ctx.moveTo(x, y + dh * t); ctx.lineTo(x + dw, y + dh * t); ctx.stroke();
      ctx.fillStyle = '#40514f'; ctx.font = '12px "Microsoft YaHei"'; ctx.fillText(t.toFixed(2), x + dw * t - 10, y + dh + 17); ctx.fillText(t.toFixed(2), x - 30, y + dh * t + 4);
    }
    if (overlay && annotations[a.id]) for (const key of ['prop_outline', 'other_prop_outline', 'head_keepout']) {
      const poly = annotations[a.id][key]; if (!poly) continue;
      ctx.strokeStyle = key === 'head_keepout' ? '#006bd6' : key === 'prop_outline' ? '#e75f00' : '#a52286';
      ctx.fillStyle = key === 'head_keepout' ? '#006bd61c' : key === 'prop_outline' ? '#e75f001c' : '#a522861c'; ctx.lineWidth = 2;
      ctx.beginPath(); poly.forEach((p, j) => { if (j) ctx.lineTo(x + p[0] * dw, y + p[1] * dh); else ctx.moveTo(x + p[0] * dw, y + p[1] * dh); }); ctx.closePath(); ctx.fill(); ctx.stroke();
    }
    if (overlay && annotations[a.id]) for (const [bone, color] of Object.entries(colors)) {
      const pts = annotations[a.id][bone]; if (!pts) continue;
      const px = x + pts[0] * dw, py = y + pts[1] * dh;
      ctx.strokeStyle = color; ctx.fillStyle = color; ctx.lineWidth = 4;
      if (pts.length === 4) { ctx.beginPath(); ctx.moveTo(px, py); ctx.lineTo(x + pts[2] * dw, y + pts[3] * dh); ctx.stroke(); ctx.beginPath(); ctx.arc(x + pts[2] * dw, y + pts[3] * dh, 5, 0, Math.PI * 2); ctx.fill(); }
      ctx.beginPath(); ctx.arc(px, py, 6, 0, Math.PI * 2); ctx.fill();
      ctx.font = 'bold 13px "Microsoft YaHei"'; ctx.fillText(bone, px + 7, py - 5);
    }
  }
  fs.mkdirSync(QA, { recursive: true });
  const file = path.join(QA, (overlay ? 'overlay-' : 'study-') + String(start).padStart(2, '0') + '.png');
  fs.writeFileSync(file, canvas.toBuffer('image/png')); console.log(file);
}
(async () => {
  const command = process.argv[2] || 'inventory', inv = await inventory();
  if (command === 'inventory') { fs.mkdirSync(QA, { recursive: true }); fs.writeFileSync(path.join(QA, 'source-inventory.json'), JSON.stringify(inv, null, 2) + '\n'); console.log(JSON.stringify({ count: inv.count, historical_hash_matches: inv.animals.filter(a => a.historical_hash_matches).length, bindings: 'ALL_MATCH', rabbit: inv.animals.find(a => a.id === 'rabbit') })); }
  else if (command === 'board' || command === 'overlay') await board(inv, Number(process.argv[3] || 0), Number(process.argv[4] || 8), command === 'overlay');
  else if (command === 'validate') {
    const doc = JSON.parse(fs.readFileSync(OUT)), errors = [];
    for (const a of inv.animals) { const v = doc.animals[a.id]; if (!v) { errors.push(a.id + ': missing'); continue; } if (v.source !== a.source || v.source_sha256 !== a.source_sha256 || JSON.stringify(v.source_size_px) !== JSON.stringify(a.source_size_px) || JSON.stringify(v.visible_bbox_px) !== JSON.stringify(a.visible_bbox_px)) errors.push(a.id + ': stale source/bbox');
      if (!v.head || !v.body || !Number.isFinite(v.head_influence) || v.head_influence < 0 || v.head_influence > 1) errors.push(a.id + ': missing core pivot or invalid head influence');
      for (const [key, len] of [['head', 2], ['head_top', 2], ['body', 2], ['arm', 4], ['other_arm', 4], ['leg', 4], ['other_leg', 4], ['tail', 4], ['tentacle', 4], ['prop_tip', 2], ['other_prop_tip', 2]]) if (v[key] && (v[key].length !== len || v[key].some(n => !Number.isFinite(n) || n < 0 || n > 1))) errors.push(a.id + ': invalid ' + key);
      for (const key of ['prop_outline', 'other_prop_outline', 'head_keepout']) if (v[key] && (v[key].length < 3 || v[key].some(p => p.length !== 2 || p.some(n => !Number.isFinite(n) || n < 0 || n > 1)))) errors.push(a.id + ': invalid ' + key);
    }
    console.log(JSON.stringify({ covered: Object.keys(doc.animals).length, expected: inv.count, errors })); if (errors.length) process.exitCode = 1;
  } else throw Error('Unknown command ' + command);
})().catch(e => { console.error(e.stack); process.exitCode = 1; });
