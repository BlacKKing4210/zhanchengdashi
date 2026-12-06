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


def underpaint(body, parts_area, visible, radius):
    """Extend body colors into nearby occlusions so pivots stay seated in the body."""
    rows, cols = np.indices(body.shape[:2])
    for _ in range(radius):
        missing = parts_area & (body[:,:,3] == 0)
        for dy, dx in ((-1,0),(0,-1),(0,1),(1,0)):
            neighbor = body[(rows+dy).clip(0, rows.max()),(cols+dx).clip(0, cols.max())]
            fill = missing & (neighbor[:,:,3] > 245) & visible
            body[fill] = neighbor[fill]
            missing[fill] = False
    return body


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


def extract_form(atlas, form, directory):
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
    parts = []
    for i,part in enumerate(form["parts"],1):
        selection = polygon((width,height),part["mask"],left,top,sx,sy)
        labels[selection]=i
    attach_stray_ink(labels,rgba[:,:,3])
    for i,part in enumerate(form["parts"],1):
        pixels = np.where((labels==i)[:,:,None],rgba,0)
        file = f"part-{i}"
        start = save_part(pixels,directory,file)
        if start is None:
            raise ValueError(f"Empty part {directory.name}: {part['name']}")
        x,y = part["pivot"]
        parts.append({"id":file,"name":part["name"],"role":part["role"],
                      "side":part.get("side"),"offset":start,
                      "pivot":[round(x*sx-left,2),round(y*sy-top,2)]})
    occupied = labels>0
    body = np.where(occupied[:,:,None],0,rgba)
    if parts:
        body = underpaint(body,occupied,rgba[:,:,3]>=160,max(2,round(height*.023)))
    start = save_part(body,directory,"body")
    assert start is not None, f"No body remains in {directory}"
    return {"width":width,"height":height,"parts":[{"id":"body","name":"躯干","role":"body",
            "offset":start,"pivot":[width*.5,height*.78]},*parts]}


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
            rigs[rig["id"]]=rig
    if not options.incomplete:
        assert set(rigs)==set(ORDER), sorted(set(ORDER)-set(rigs))
    pets=[]
    for pet_id in (key for key in ORDER if key in rigs):
        rig=rigs[pet_id]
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
                detail=extract_form(atlas,stage,OUTPUT/asset)
            forms.append({"stage":i,"title":title,"asset":asset,"inverted":stage.get("inverted",False),
                          "facing":stage.get("facing",1),
                          "style":stage.get("style",{}),**detail})
        pets.append({"id":pet_id,"name":source["name"],"route":source["route_name"],"element":source["element"],
                     "atlasPath":source["path"],"atlasSha256":hashlib.sha256(file.read_bytes()).hexdigest(),
                     "gait":rig["gait"],"attack":rig["attack"],"forms":forms})
    data=json.dumps(pets,ensure_ascii=False,separators=(",",":"))
    (OUTPUT/"roster.js").write_text("window.PetMotionRoster = "+data+";\n",encoding="utf8")
    print(f"{len(pets)} pets, {sum(len(p['forms']) for p in pets)} forms")


if __name__=="__main__":
    main()
