"""Map hand-placed atlas cuts to transparent, pivoted parts for the motion gallery."""
import argparse
import hashlib
import json
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

PROJECT = Path(__file__).resolve().parents[2]
OUTPUT = PROJECT / "output/pet_motion_gallery"
RIGS = Path(__file__).parent / "rigs"
ROSTER = "evidence/pet-selection/formal/roster.json"
ORDER = ("P003-A", "P001-A", "P008-C", "P009-A", "P021-A", "P051-A",
         "P016-B", "P019-B", "P027-B", "P041-A")
EXISTING = {"P003-A": "gecko", "P008-C": "jelly"}


def polygon(size, coords, left, top, sx, sy):
    raster = Image.new("L", size)
    draw = ImageDraw.Draw(raster)
    draw.polygon([(round(x*sx-left), round(y*sy-top)) for x, y in coords], fill=255)
    return np.array(raster) > 0


def decontaminate(im, shadow_colors, shadow_top):
    """Estimate subpixel coverage on the pale atlas paper from edge darkness."""
    rgb = np.asarray(im.convert("RGB")).astype(np.float32)
    lowest = rgb.min(2)
    saturation = rgb.max(2) - lowest
    ink = (lowest < 215) | ((saturation > 19) & (lowest < 237))
    shadow = np.zeros(ink.shape,bool)
    for color in shadow_colors:
        tint = np.asarray(color,dtype=np.float32)
        vector = tint - 250
        strength = ((rgb-250)*vector).sum(2) / (vector**2).sum()
        on_tint = np.max(np.abs((250 + strength[:,:,None]*vector) - rgb),axis=2) < 5
        shadow[shadow_top:] |= ((strength > .13) & (strength < 1.1) & on_tint)[shadow_top:]
    ink[shadow] = False
    solid = Image.fromarray(np.uint8(ink) * 255).filter(ImageFilter.MinFilter(3))
    near = Image.fromarray(np.uint8(ink) * 255).filter(ImageFilter.MaxFilter(3))
    photo = np.asarray(near) != 0
    # Preserve white highlights enclosed by the illustration. Empty spaces under
    # the torso remain clear when the atlas shadow has been removed.
    flood = Image.fromarray(np.uint8(photo) * 255).copy()
    for edge in ((0, 0), (im.width-1, 0), (0, im.height-1), (im.width-1, im.height-1)):
        ImageDraw.floodfill(flood, edge, 128)
    interior = (np.asarray(flood) == 0) | (np.asarray(solid) > 0)
    coverage = np.where(photo & (lowest < 244), (248-lowest)/175, 0).clip(0, 1)
    coverage[interior] = 1
    coverage[shadow] = 0
    color = np.clip((rgb - 250*(1-coverage[:,:,None])) / coverage[:,:,None].clip(.04), 0, 255)
    return np.dstack((color, 255*coverage)).round().astype(np.uint8)


def save_part(pixels, directory, name):
    image = Image.fromarray(pixels)
    bbox = image.getbbox()
    if bbox is None:
        return None
    image.crop(bbox).save(directory / (name + ".png"), optimize=True)
    return list(bbox[:2])


def distance_from(mask):
    """Exact four-neighbour distance, separable along image columns and rows."""
    d = np.where(mask, 0, 30000).astype(np.int32)
    for axis in (0, 1):
        length = d.shape[axis]
        indices = np.arange(length,dtype=np.int32)
        if axis == 0:
            indices = indices[:,None]
        before = np.minimum.accumulate(d-indices,axis=axis)+indices
        reverse = np.flip(d,axis=axis)
        after = np.flip(np.minimum.accumulate(reverse-indices,axis=axis)+indices,axis=axis)
        d = np.minimum(before,after)
    return d


def backing_colors(rgba, own, hidden, radius):
    """Extrapolate this layer's adjacent interior paint, never the foreground limb."""
    # Blur a positive paint weight and premultiplied channels together. Increasing
    # the kernel only at low coverage avoids pulling the face palette into the feet.
    rgb = rgba[:,:,:3]
    solids = own & (rgba[:,:,3]>200)
    light = rgb.max(2)
    mid = np.median(light[solids])
    ink = light < min(105,max(30,mid*.56))
    # Natural outlines crossing a cut stay on the visible layer. Extruding a
    # single black edge into the hidden socket creates a black blade at the joint.
    weight = np.where(solids,np.where(ink,28,255),0).astype(np.uint8)
    premul = (rgb.astype(np.uint16)*weight[:,:,None]//255).astype(np.uint8)
    field = Image.fromarray(np.dstack((premul,weight)))
    color = np.zeros(rgb.shape,np.uint8)
    pending = hidden.copy()
    for scale in (max(1.6,radius*.09),max(3,radius*.23),max(6,radius*.56),max(9,radius)):
        if not pending.any():
            break
        smooth = np.asarray(field.filter(ImageFilter.GaussianBlur(scale)))
        opacity = smooth[:,:,3]
        valid = pending & (opacity >= 5)
        color[valid] = np.minimum(255,(smooth[valid,:3].astype(np.float32)*255)
                                  /opacity[valid,None]).round().astype(np.uint8)
        pending[valid] = False
    return color,hidden & ~pending


def repaired_layers(rgba, labels, parts):
    """Restore an overlap underneath contacting higher layers, at the actual joint."""
    height,width=labels.shape
    opaque=rgba[:,:,3]==255
    silhouette_depth=distance_from(np.pad(~opaque,1,constant_values=True))[1:-1,1:-1]
    for i in range(len(parts)):
        own=labels==i
        visible=own & (rgba[:,:,3]>0)
        layer=np.where(visible[:,:,None],rgba,0)
        if parts[i]['role']=='anchor' or not (own & opaque).any():
            yield layer
            continue
        near=np.asarray(Image.fromarray(np.uint8(own & opaque)*255)
                        .filter(ImageFilter.MaxFilter(3)))>0
        joins=near & opaque & (labels>i)
        alpha=np.zeros((height,width),dtype=np.float32)
        for other in np.unique(labels[joins]):
            detail=parts[other]
            if detail['role']=='anchor':
                continue
            joint=joins & (labels==other)
            # Distal feathers and free toes may span most of a source image.
            # The new pixels belong only to the socket, fading BEFORE the tip.
            major=detail['role'] in ('shell','head','canopy','body')
            span=min(height,width)
            depth=max(4.,span*(.15 if major else .105))
            radius=max(9.,span*(.39 if major else .26))
            py,px=np.nonzero(joint)
            margin=int(np.ceil(depth))+2
            x0,x1=max(0,int(px.min())-margin),min(width,int(px.max())+margin+1)
            y0,y1=max(0,int(py.min())-margin),min(height,int(py.max())+margin+1)
            view=np.s_[y0:y1,x0:x1]
            radial_y,radial_x=np.ogrid[y0:y1,x0:x1]
            jx,jy=detail['pivot']
            reach=np.hypot(radial_x-jx,radial_y-jy)
            near_socket=np.clip((radius-reach)/max(3.,radius*.32),0,1)
            dist=distance_from(joint[view])
            fade=np.clip((depth-dist)/max(3.,depth*.28),0,1)*near_socket
            # Do not retrace the outside contour of an overlying leg in body
            # paint. The backing is recessed a few pixels from the silhouette.
            edge=np.clip((silhouette_depth[view]-1)/max(2.,span*.013),0,1)
            paint=fade*edge*opaque[view]*(labels[view]==other)
            alpha[view]=np.maximum(alpha[view],paint)
        hidden=alpha>.01
        if hidden.any():
            yy,xx=np.nonzero(hidden)
            radius=max(4.,min(height,width)*.15)
            padding=int(np.ceil(radius*2))
            view=np.s_[max(0,yy.min()-padding):min(height,yy.max()+padding+1),
                        max(0,xx.min()-padding):min(width,xx.max()+padding+1)]
            color,valid=backing_colors(rgba[view],own[view],hidden[view],radius)
            region=layer[view]
            region[valid,:3]=color[valid]
            region[valid,3]=np.uint8(np.rint(255*alpha[view][valid]))
        yield layer


def art_layer(ref_dir, name, size):
    with Image.open(ref_dir/name) as image:
        if image.size!=size:
            raise ValueError(f"{ref_dir/name}: expected original canvas {size}, got {image.size}")
        return image.convert('RGBA')


def apply_artwork(layer, override, ref_dir, occluded):
    size=(layer.shape[1],layer.shape[0])
    if isinstance(override,str):
        override={'replace':override}
    if 'replace' in override:
        return np.asarray(art_layer(ref_dir,override['replace'],size))
    base=art_layer(ref_dir,override['underlay'],size)
    # Keep brushwork only under a FULLY opaque higher layer. Outside this
    # coverage it would change the rest silhouette or stain antialiased edges.
    alpha=np.asarray(base.getchannel('A'))
    base.putalpha(Image.fromarray(np.where(occluded,alpha,0).astype(np.uint8)))
    base.alpha_composite(Image.fromarray(layer))
    return np.asarray(base)


def attach_stray_ink(labels, alpha):
    """Attach tiny pieces of outline isolated by a cut to the nearest drawn part."""
    body = (labels == 0) & (alpha > 105)
    canvas = Image.fromarray(np.uint8(body) * 255)
    remaining = body.copy()
    clusters = []
    while remaining.any():
        pos = int(remaining.argmax())
        point = (pos % body.shape[1], pos // body.shape[1])
        ImageDraw.floodfill(canvas, point, 128)
        flooded = np.asarray(canvas) == 128
        component = flooded & remaining
        remaining[component] = False
        clusters.append((int(component.sum()), component))
        # Thin gray outlines can split into many sub-pixel pieces at thumbnail scale.
        if len(clusters) >= 48:
            break
    if len(clusters) < 2:
        return
    limit = max(8, round(max(area for area, _ in clusters)*.013))
    for area, component in clusters:
        if area > limit:
            continue
        local = Image.fromarray(np.uint8(component) * 255).filter(ImageFilter.MaxFilter(7))
        nearby = labels[(np.asarray(local)>0) & (alpha>105)]
        candidates = nearby[nearby > 0]
        if candidates.size >= 3:
            labels[component] = np.bincount(candidates).argmax()


def extract_form(atlas, form, directory, ref_dir=RIGS):
    x1,y1,x2,y2 = form["box"]
    sx, sy = atlas.width/800, atlas.height/253
    left,top,right,bottom = round(x1*sx),round(y1*sy),round(x2*sx),round(y2*sy)
    crop = atlas.crop((left,top,right,bottom))
    shadow = form.get("shadowRgb",[])
    if shadow and isinstance(shadow[0],(int,float)):
        shadow = [shadow]
    shadow_top=max(0,round(form.get("shadowY",0)*sy)-top)
    rgba = decontaminate(crop,shadow,shadow_top)
    if "isolate" in form:
        rgba[~polygon(crop.size,form["isolate"],left,top,sx,sy)] = 0
    for hole in form.get("holes",[]):
        area = polygon(crop.size,hole,left,top,sx,sy)
        paper = np.asarray(crop.convert("RGB")).min(2) >= 226
        rgba[area & paper] = 0
    bounds = Image.fromarray(rgba).getbbox()
    assert bounds, directory
    rgba = rgba[bounds[1]:bounds[3],bounds[0]:bounds[2]].copy()
    left += bounds[0]
    top += bounds[1]
    height,width = rgba.shape[:2]
    directory.mkdir(parents=True,exist_ok=True)
    save_part(rgba,directory,"original")
    labels = np.zeros((height,width),dtype=np.uint8)
    parts = [{"id":"body","name":"躯干","role":"body","pivot":[width*.5,height*.78]}]
    for i,part in enumerate(form["parts"],1):
        selection = polygon((width,height),part["mask"],left,top,sx,sy)
        labels[selection]=i
        x,y = part["pivot"]
        parts.append({"id":f"part-{i}","name":part["name"],"role":part["role"],
                      "side":part.get("side"),
                      "pivot":[round(x*sx-left,2),round(y*sy-top,2)]})
    if "labelOverride" in form:
        authored=np.asarray(art_layer(ref_dir,form["labelOverride"],(width,height)))
        if np.any((authored[:,:,0]>=len(parts)) & (rgba[:,:,3]>0)):
            raise ValueError(f"{directory.name}: unknown part number in override")
        labels=authored[:,:,0].copy()
    else:
        attach_stray_ink(labels,rgba[:,:,3])
    labels[rgba[:,:,3]==0]=0
    image_labels=np.zeros_like(rgba)
    image_labels[:,:,0]=labels
    # Fully opaque label texels preserve low integer IDs after browser canvas
    # premultiplication. original.png owns the true antialiased coverage.
    image_labels[:,:,3]=np.where(rgba[:,:,3]>0,255,0)
    Image.fromarray(image_labels).save(directory/'labels.png',optimize=True)
    overrides=form.get("skinOverrides",{})
    unknown=set(overrides)-{part["id"] for part in parts}
    if unknown:
        raise ValueError(f"{directory.name}: unknown skin override(s) {sorted(unknown)}")
    for i,(part,pixels) in enumerate(zip(parts,repaired_layers(rgba,labels,parts))):
        if part["id"] in overrides:
            # Artist's hidden colors take precedence over automatic extrapolation.
            visible=np.where((labels==i)[:,:,None],rgba,0)
            occluded=(labels>i) & (rgba[:,:,3]==255)
            pixels=apply_artwork(visible,overrides[part["id"]],ref_dir,occluded)
        start=save_part(pixels,directory,part["id"])
        if start is None:
            raise ValueError(f"Empty part {directory.name}: {part['name']}")
        part["offset"]=start
    return {"width":width,"height":height,"labelMap":"labels.png","parts":parts}


def main():
    cmd=argparse.ArgumentParser()
    cmd.add_argument("--album",type=Path,default=PROJECT.parent/"tatalike")
    cmd.add_argument("--incomplete",action="store_true",help="Build an annotated subset for review")
    options=cmd.parse_args()
    roster={p["id"]:p for p in json.loads((options.album/ROSTER).read_text(encoding="utf8"))["pets"]}
    rigs={}
    for file in sorted(RIGS.glob("*.json")):
        for rig in json.loads(file.read_text(encoding="utf8")):
            assert rig["id"] not in rigs, rig["id"]
            rigs[rig["id"]]=rig,file.parent
    if not options.incomplete:
        assert set(rigs)==set(ORDER), sorted(set(ORDER)-set(rigs))
    pets=[]
    for pet_id in (key for key in ORDER if key in rigs):
        rig,ref_dir=rigs[pet_id]
        source=roster[pet_id]
        file=options.album/source["path"]
        atlas=Image.open(file)
        forms=[]
        assert len(rig["forms"])==5
        for i,(stage,title) in enumerate(zip(rig["forms"],source["stage_names"]),1):
            asset=f"assets/{pet_id.lower()}-{i}"
            old=EXISTING.get(pet_id) if i==1 else None
            if old:
                detail={"existing":old}
            else:
                if len(stage["parts"])<2:
                    raise ValueError(f"Too few separable parts: {pet_id} stage {i}")
                detail=extract_form(atlas,stage,OUTPUT/asset,ref_dir)
            forms.append({"stage":i,"title":title,"asset":asset,"inverted":stage.get("inverted",False),
                          "facing":stage.get("facing",1),
                          "style":stage.get("style",{}),**detail})
        pets.append({"id":pet_id,"name":source["name"],"route":source["route_name"],"element":source["element"],
                     "atlasPath":source["path"],"atlasSha256":hashlib.sha256(file.read_bytes()).hexdigest(),
                     "gait":rig["gait"],"attack":rig["attack"],"forms":forms})
    data=json.dumps(pets,ensure_ascii=False,separators=(",",":"))
    (OUTPUT/"roster.js").write_text("window.PetMotionRoster = "+data+";\n",encoding="utf8")
    if not options.incomplete:
        from bake_skin import bake_gallery
        bake_gallery(OUTPUT,pets)
    print(f"{len(pets)} pets, {sum(len(p['forms']) for p in pets)} forms")


if __name__=="__main__":
    main()
