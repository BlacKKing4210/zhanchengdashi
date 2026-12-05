"""Paint the body hidden beneath the separated artwork, in portrait coordinates."""
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from concealed_parts import smooth


# Per-painting head and torso contours. The last pair selects a colour from
# the exposed material of that portrait. Some heads need no hidden surface.
# Coordinates are percentages of the trimmed original illustration.
SHAPES = {
    'mouse': [(28,66,69,92,47,85), (8,26,68,70,44,56)],
    'sparrow': [(18,48,77,87,48,71), (15,4,78,59,42,46)],
    'frog': [(25,57,83,90,52,84), (19,9,90,64,62,46)],
    'chicken': [(16,52,82,86,49,75), (19,16,73,63,55,53)],
    'pigeon': [(20,49,75,93,45,85), (22,0,64,53,37,37)],
    'hamster': [(25,55,87,93,55,80), (23,21,93,66,56,55)],
    'cat': [(30,56,72,91,55,83), (18,16,87,63,57,42)],
    'dog': [(22,51,75,92,44,84), (0,10,74,57,49,44)],
}

# Where the nearest visible patch is a buckle, eye, belt or ink line, choose
# the colour of the material that continues behind it explicitly.
PAINT = {'frog': {1:(202,200,131)}, 'cat': {0:(92,82,90)}}

# Closed outer silhouette below the face. Above the indicated seam retain the
# actual facial outline and any original ears or hat. This keeps a clean body
# when the wrist, held item, or wing leaves the edge of the shirt.
TORSOS = {
 'mouse': (66, '#b4b9cd', [(29,66),(42,63),(63,65),(68,69),(71,77),(69,86),(63,90),(51,93),(37,93),(29,90),(27,85),(29,77),(31,71)]),
 'sparrow': (47, '#f1d3b2', [(21,45),(33,42),(56,44),(70,45),(76,51),(77,66),(74,80),(68,85),(57,87),(51,85),(44,87),(38,86),(34,84),(27,87),(21,84),(19,76),(19,64)]),
 'frog': (59, '#b5ae58', [(26,59),(36,54),(65,53),(79,58),(83,65),(86,75),(83,83),(74,87),(65,89),(48,90),(34,88),(27,85),(25,78),(27,69)]),
 'chicken': (53, '#efa047', [(23,53),(35,49),(53,48),(66,50),(74,55),(80,65),(82,76),(80,83),(72,87),(60,90),(45,91),(31,89),(22,86),(15,82),(17,74),(20,64)]),
 'pigeon': (47, '#bd9f8e', [(25,46),(36,43),(51,42),(62,47),(65,54),(70,62),(75,71),(75,81),(70,88),(62,92),(46,93),(34,91),(27,87),(22,79),(20,70),(22,58)]),
 'hamster': (63, '#e6cbb7', [(29,60),(45,57),(69,57),(84,62),(86,71),(86,81),(83,88),(72,91),(58,92),(43,91),(31,88),(27,82),(28,74)]),
 'cat': (60, '#615661', [(35,58),(45,55),(62,54),(68,58),(70,68),(71,78),(73,87),(65,90),(53,91),(41,90),(31,88),(33,77),(36,67)]),
 'dog': (51, '#edd8bf', [(29,50),(44,47),(55,47),(61,52),(63,60),(65,70),(69,81),(72,89),(62,91),(47,91),(31,91),(22,90),(23,83),(26,70)]),
}

# The jaw can hang below the neck on one side. Keep the portion of the muzzle
# that crosses the torso cut, following the character-specific jaw line.
JAWS = {
 'dog':[(0,40),(19,30),(43,28),(67,34),(73,42),(71,50),(63,54),(56,55),(48,55),(36,55),(29,51),(22,54),(18,56),(13,56),(7,54),(3,51),(0,47)],
 'frog':[(20,46),(50,39),(78,40),(89,44),(88,52),(83,58),(76,62),(65,64),(50,64),(37,63),(27,59),(21,57)],
 'mouse':[(1,49),(20,41),(53,45),(69,51),(67,60),(63,65),(55,69),(44,71),(32,71),(19,69),(10,65),(3,59)],
 'cat':[(14,45),(35,39),(66,40),(83,47),(80,55),(72,59),(59,63),(48,64),(34,63),(25,60),(18,56)],
 'hamster':[(24,52),(38,46),(70,47),(90,52),(91,57),(88,62),(77,65),(59,66),(44,66),(29,64),(23,60)],
}


def refine_body(actor, body, original):
    cutoff, fill, points = TORSOS[actor]
    w,h=original.size
    ss=4
    xy=smooth([(x*w*ss/100,y*h*ss/100) for x,y in points])
    shape=Image.new('RGBA',(w*ss,h*ss))
    brush=ImageDraw.Draw(shape)
    brush.polygon(xy,fill=fill)
    brush.line(xy+[xy[0]],fill='#2c2224',width=max(2,round(min(w,h)*ss*.018)),joint='curve')
    under=shape.resize((w,h),Image.Resampling.LANCZOS)
    rgba=np.array(body)
    # A head can be wider than its torso. Preserve the original face on its
    # own side of the seam. Fill only true cutouts below it with painted cloth.
    limit=round(cutoff*h/100)
    mask=np.asarray(under)[...,3]
    if actor in JAWS:
        face=Image.new('L',(w*ss,h*ss))
        ImageDraw.Draw(face).polygon(smooth([(x*w*ss/100,y*h*ss/100) for x,y in JAWS[actor]]),fill=255)
        mask=np.maximum(mask,np.asarray(face.resize((w,h),Image.Resampling.LANCZOS)))
    rgba[limit:,:,3]=np.minimum(rgba[limit:,:,3],mask[limit:])
    clean=np.array(under)
    clean[:max(0,limit-round(.025*h)),:,3]=0
    rgba=Image.alpha_composite(Image.fromarray(clean),Image.fromarray(rgba))
    # Neutralize specks entirely detached from the body, preserving face detail.
    gate=rgba.getchannel('A').point(lambda a:255 if a>32 else 0)
    seed=(int(.47*w),int(.73*h))
    if gate.getpixel(seed):
        ImageDraw.floodfill(gate,seed,128)
        connected=gate.point(lambda x:255 if x==128 else 0).filter(ImageFilter.MaxFilter(5))
        buf=np.array(rgba)
        buf[...,3]=np.minimum(buf[...,3],np.asarray(connected))
        rgba=Image.fromarray(buf)
    if actor in ('dog','chicken'):
        # The original top of the chicken's scalp is covered by its comb.
        # On the dog, the held bone sits in front of the chin-to-neck seam.
        # Reconstruct that entire hidden curve so the prop can leave it.
        if actor=='dog':
            region=[(14,50),(19,52),(24,52),(30,50),(34,50),(35,52),(40,54),(52,54),(57,52),(63,49),(70,46),(73,44),(72,48),(64,52),(57,54),(50,56),(39,57),(32,56),(29,54),(24,56),(20,56),(16,54)]
            color='#f4dfc8'
        else:
            region=[(26,28),(29,24),(35,22),(42,21),(51,21),(57,23),(61,27),(58,29),(48,27),(38,27),(31,29)]
            color='#faebd9'
        patch=Image.new('RGBA',(w*ss,h*ss))
        brush=ImageDraw.Draw(patch)
        points=smooth([(x*w*ss/100,y*h*ss/100) for x,y in region])
        brush.polygon(points,fill=color)
        if actor=='chicken':
            brush.line(points[:6*12],fill='#281d18',width=max(2,round(min(w,h)*ss*.019)))
        else:
            brush.line(points[12*12:],fill='#29201b',width=max(2,round(min(w,h)*ss*.012)))
        rgba.alpha_composite(patch.resize((w,h),Image.Resampling.LANCZOS))
    return rgba

def restore_body(actor, body, original, parts, drawn):
    outlines = SHAPES.get(actor)
    if not outlines:
        return body
    # A fully hidden contact pad belongs to the back side. It must never cut
    # a new hole into the front layer. Only opaque front paint hides repairs.
    w, h = body.size
    coverage = np.zeros((h, w), bool)
    for part in parts:
        if not part.get('behindBody') and 'hidden' not in part:
            coverage |= np.asarray(drawn[part['name']])[..., 3] >= 249
    scale = 3
    rebuilt = Image.new('RGBA', (w*scale, h*scale))
    brush = ImageDraw.Draw(rebuilt)
    dark = np.asarray(original)
    candidates = dark[(dark[..., 3] >= 249) & (dark[..., :3].max(axis=2) < 57)]
    ink = tuple(int(v) for v in np.median(candidates[:, :3], axis=0)) + (255,) if len(candidates) else (42,34,36,255)
    for i, (x0, y0, x1, y1, sx, sy) in enumerate(outlines):
        sample = original.getpixel((min(w-1,round(w*sx/100)), min(h-1,round(h*sy/100))))[:3]
        color = PAINT.get(actor, {}).get(i,sample) + (255,)
        box = (round(x0*w*scale/100),round(y0*h*scale/100),round(x1*w*scale/100),round(y1*h*scale/100))
        brush.ellipse(box, fill=color, outline=ink, width=max(2, round(min(w,h)*scale*.017)))
    rebuilt = np.asarray(rebuilt.resize((w,h), Image.Resampling.LANCZOS))
    result = np.asarray(body).copy()
    result[coverage] = rebuilt[coverage]
    return Image.fromarray(result)
