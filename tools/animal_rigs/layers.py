"""Rebuild aligned cutout layers from the approved flattened illustrations."""
import argparse
import hashlib
import json
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from concealed_body import restore_body, refine_body
from concealed_parts import complete_parts


HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
DEST = ROOT / "temp/qa/animal-rig/layers"
HOPS = [(0, -1), (0, 1), (-1, 0), (1, 0), (-1, -1), (1, 1), (1, -1), (-1, 1)]


def shifted(values, dx, dy):
    result = np.roll(values, (dy, dx), axis=(0, 1))
    if dy > 0:
        result[:dy] = 0
    elif dy < 0:
        result[dy:] = 0
    if dx > 0:
        result[:, :dx] = 0
    elif dx < 0:
        result[:, dx:] = 0
    return result


def cutmask(part, image):
    size = image.size
    mask = Image.new("L", size)
    draw = ImageDraw.Draw(mask)
    for polygon in [part['outline'], *part.get('outlines', [])]:
        draw.polygon([tuple(round(n * d / 100) for n, d in zip(p, size)) for p in polygon], fill=255)
    if part.get('ink', True) and 'hidden' not in part:
        pixels = np.asarray(image)
        ink = np.max(pixels[..., :3], axis=2) < 62
        expanded = np.asarray(mask.filter(ImageFilter.MaxFilter(5))) > 0
        return (np.asarray(mask) > 0) | (expanded & ink)
    return np.asarray(mask) > 0


def underpaint(remaining, selection, original):
    """Continue adjoining base colours under the opaque foreground near its hinge."""
    rgba = np.asarray(remaining).copy()
    rgba[selection] = 0
    donors = rgba[..., 3] >= 245
    enabled = selection & (np.asarray(original)[..., 3] >= 249)
    # Keep each rim crisp. Advancing the nearest paint colour by one pixel per
    # step avoids smearing colour across disconnected pieces of the artwork.
    for step in range(max(3, round(min(remaining.size) * .065))):
        unknown = enabled & ~donors
        added = np.zeros_like(donors)
        for dx, dy in HOPS:
            cand = shifted(donors, dx, dy) & unknown & ~added
            if cand.any():
                sample = shifted(rgba, dx, dy)
                rgba[cand] = sample[cand]
                rgba[cand, 3] = 255
                added |= cand
        if not added.any():
            break
        donors |= added
    return Image.fromarray(rgba), int((enabled & donors).sum())


def paint_hidden(part, original, clip):
    spec = part['hidden']
    w, h = original.size
    def color(key, default):
        if key in spec:
            return tuple(spec[key]) + (255,)
        if key + 'At' in spec:
            x, y = spec[key + 'At']
            return original.getpixel((min(w-1, max(0, round(w*x/100))), min(h-1, max(0, round(h*y/100)))))[:3] + (255,)
        return default
    # Supersample the small, newly painted paw edge. The original paint
    # completely occludes these pixels in the neutral authored pose.
    ss = 3
    out = Image.new('RGBA', (w*ss, h*ss))
    draw = ImageDraw.Draw(out)
    points = [(round(x*w*ss/100), round(y*h*ss/100)) for x, y in part['outline']]
    draw.polygon(points, fill=color('fill', (129,86,61,255)))
    draw.line(points + points[:1], fill=color('ink', (42,31,32,255)),
              width=max(1, round(min(w,h)*ss*spec.get('outlineWidth', 1.7)/100)), joint='curve')
    rgba = np.asarray(out.resize((w,h),Image.Resampling.LANCZOS)).copy()
    rgba[~clip] = 0
    return Image.fromarray(rgba)


def author(id, spec, parts):
    source = (ROOT / spec['source'].removeprefix('res://')).read_bytes()
    assert hashlib.sha256(source).hexdigest() == spec['source_sha256'], id
    x, y, w, h = spec['visible_bbox_px']
    with Image.open(ROOT / spec['source'].removeprefix('res://')) as im:
        orig = im.convert('RGBA').crop((x,y,x+w,y+h))
    folder = DEST / id
    folder.mkdir(exist_ok=True, parents=True)
    names = [part['name'] for part in parts]
    assert len(names) == len(set(names)), id
    if any(n not in spec and n not in ('body','head') and n not in names for n in [p['bind'] for p in parts]):
        raise ValueError(f"{id}: unknown parent reference in {[(p['name'], p['bind']) for p in parts]}")
    rest = orig.copy()
    drawn = {}
    claimed = np.zeros((h,w),bool)
    manifest = []
    for part in reversed(parts):
        name = part['name']
        mask = cutmask(part, orig)
        reconstruction = 'source cutout'
        if 'hidden' in part:
            clip = np.asarray(orig)[...,3] >= 249
            if not part.get('behindBody'):
                clip &= claimed
            layer = paint_hidden(part, orig, clip)
            under = 0
            reconstruction = 'hand-painted concealed joint'
        else:
            current = np.asarray(rest).copy()
            # Only keep original coverage plus genuine underpaint from parts
            # above this one, so multiple adjacent parts never double the ink.
            current[~mask] = 0
            layer = Image.fromarray(current)
            claimed |= mask & (np.asarray(orig)[...,3] >= 249)
            if part.get('behindBody'):
                survivor = np.asarray(rest).copy()
                survivor[mask] = 0
                rest, under = Image.fromarray(survivor), 0
            else:
                rest, under = underpaint(rest, mask, orig)
        if not layer.getbbox():
            raise ValueError(f'{id}/{name}: empty cutout')
        filename = name + '.png'
        drawn[name] = layer
        row = {'name':name, 'file':filename, 'bind':part['bind'], 'reconstruction':reconstruction,
               'repaired_pixels_behind_part':under}
        if 'axis' in part:
            row['axis'] = [v/100 for v in part['axis']]
        if 'kind' in part:
            row['kind'] = part['kind']
        if part.get('behindBody'):
            row['behindBody'] = True
        manifest.append(row)
    rest = restore_body(id, rest, orig, parts, drawn)
    cut_art = dict(drawn)
    complete_parts(id, parts, drawn, orig)
    if id in ('mouse', 'sparrow', 'frog', 'chicken', 'pigeon', 'hamster', 'cat', 'dog'):
        original = np.asarray(orig)
        for part in parts:
            name = part['name']
            paint = np.array(drawn[name])
            # The tips of the bird feathers and the hamster's paw are fully
            # present in the reference. Retain their original edge and shading,
            # blending into the new closed shoulder only at the hinge.
            if id in ('sparrow','chicken','pigeon','cat') and name.startswith('hand'):
                ax, ay, bx, by = part['axis']
                vx, vy = bx-ax, by-ay
                along = ((np.arange(w)[None,:]*100/w-ax)*vx
                         + (np.arange(h)[:,None]*100/h-ay)*vy) / max(1,np.hypot(vx,vy))
                original_paint = np.asarray(cut_art[name])
                extended = np.asarray(cutmask(part, orig)) & (original[...,3] > 0)
                original_paint = np.where(extended[...,None], original, original_paint)
                # Along that axis only the free, external tips are already complete.
                # Retain the newly drawn shoulder and exclude the adjacent neck
                # line or lower hem on the proximal side of the old cut.
                # Background pixels outside the painted shoulder belong to the
                # coat or adjacent prop. The visible tip may follow the original
                # contour up to one normal ink width beyond the authored curve.
                support = np.asarray(Image.fromarray(paint[...,3]).filter(ImageFilter.MaxFilter(9))) > 48
                weight = (np.clip((along-5.0)/5,0,1)*support)[...,None]
                paint = np.round(paint*(1-weight)+original_paint*weight).astype('uint8')
            drawn[name] = Image.fromarray(paint)
    for part in manifest:
        drawn[part['name']].save(folder / part['file'])
    rest = refine_body(id, rest, orig)
    rest.save(folder / 'base.png')
    drawn['body'] = rest
    manifest.reverse()
    manifest = ([p for p in manifest if p.get('behindBody')]
                + [{'name':'body','file':'base.png','reconstruction':'source body with seam underpaint'}]
                + [p for p in manifest if not p.get('behindBody')])
    merged = Image.new('RGBA', (w,h))
    for part in manifest:
        merged.alpha_composite(drawn[part['name']])
    # RGB under zero alpha is deliberately immaterial.
    lhs, rhs = np.asarray(merged), np.asarray(orig)
    diff = np.any(lhs != rhs, axis=-1) & ((lhs[...,3] > 0) | (rhs[...,3] > 0))
    # Approved portraits contain 249–254 alpha even in the middle of solid
    # ink. Repair paint behind these pixels can raise coverage by <= 6/255.
    # Measure the composite on light and dark backdrops including the alpha.
    peak = 0
    mean_error = 0.0
    for bg in [22,235]:
        panel=Image.new('RGBA',(w,h),(bg,bg,bg,255))
        a=np.asarray(Image.alpha_composite(panel, orig)).astype('int16')
        b=np.asarray(Image.alpha_composite(panel, merged)).astype('int16')
        err=np.abs(a[...,:3]-b[...,:3])
        peak=max(peak,int(err.max()))
        mean_error=max(mean_error,float(err.mean()))
    # Corrected anatomy intentionally changes pixels where a joint previously
    # ended in an open seam. Record the actual difference for visual inspection.
    (folder/'manifest.json').write_text(json.dumps({'id':id,'source':spec['source'],'size':[w,h],
        'neutral_changed_pixels':int(diff.sum()),'neutral_composite_max_u8':peak,
        'neutral_composite_mean_u8':round(mean_error,4),'layers':manifest}, ensure_ascii=False, indent=2)+'\n',encoding='utf-8')
    tw, th = 140, 166
    all_images = [('rest',merged)] + [(p['name'],drawn[p['name']]) for p in manifest]
    sheet = Image.new('RGB',(tw*min(5,len(all_images)),th*((len(all_images)+4)//5)),'#bcbab5')
    labels = ImageDraw.Draw(sheet)
    for i,(label,pic) in enumerate(all_images):
        xx=i%5*tw; yy=i//5*th
        pic=pic.copy(); pic.thumbnail((tw-8, th-28))
        sheet.paste(pic,(xx+(tw-pic.width)//2,yy+20),pic)
        labels.text((xx+5,yy+3),label, fill='#182030')
    sheet.save(folder/'inspect.png')
    print(id, len(manifest), f'layers neutral max={peak}, mean={mean_error:.4f}/255', flush=True)


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('ids', nargs='*')
    args=parser.parse_args()
    roster=json.loads((HERE/'landmarks.json').read_bytes())['animals']
    outlines=json.loads((HERE/'part_outlines.json').read_bytes())
    for id in args.ids or outlines:
        author(id,roster[id],outlines[id])


if __name__ == '__main__':
    main()
