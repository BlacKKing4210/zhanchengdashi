"""Assemble newly painted parts in the approved portrait coordinate space."""
import json
import math
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
REVIEW = ROOT / 'output/animal_parts_redraw'
STAGING = ROOT / 'temp/qa/animal-parts-first/layers'
ROSTER = json.loads((Path(__file__).with_name('landmarks.json')).read_bytes())['animals']


def assemble(actor):
    layout = json.loads((REVIEW / 'layout' / (actor + '.json')).read_text(encoding='utf-8-sig'))
    with Image.open(REVIEW / 'sheets' / (actor + '.png')) as im:
        sheet = im.convert('RGBA')
    if sheet.getchannel('A').getextrema() != (0, 255):
        raise ValueError(f'{actor}: transparent artwork expected')
    w, h = ROSTER[actor]['visible_bbox_px'][2:]
    directory = STAGING / actor
    directory.mkdir(parents=True, exist_ok=True)
    originals = REVIEW / 'pieces' / actor
    originals.mkdir(parents=True,exist_ok=True)
    combined = Image.new('RGBA', (w,h))
    layers = []
    for part in layout['parts']:
        name = part['name']
        if 'crop' in part:
            crop = part['crop']
        else:
            col = part['cell'] % layout['cols']
            row = part['cell'] // layout['cols']
            crop = [round(col * sheet.width / layout['cols']),round(row * sheet.height / layout['rows']),
                    round((col+1)*sheet.width/layout['cols']),round((row+1)*sheet.height/layout['rows'])]
        sprite = sheet.crop(crop)
        # Ignore isolated antialias dust at the extreme edge of a crop when
        # computing its layout bounds. The rest of the alpha remains intact.
        bounds = sprite.getchannel('A').point(lambda v: 255 if v >= 12 else 0).getbbox()
        if not bounds:
            raise ValueError(f'{actor}/{name}: empty sheet region')
        sprite=sprite.crop(bounds)
        if part.get('flip_x'):
            sprite=sprite.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
        if part.get('rotation'):
            sprite=sprite.rotate(part['rotation'],Image.Resampling.BICUBIC,expand=True)
            sprite=sprite.crop(sprite.getbbox())
        sprite.save(originals/(name+'.png'),optimize=True)
        x,y,pw,ph = part['rect']
        if not all(math.isfinite(v) for v in (x,y,pw,ph)) or min(pw,ph)<=0:
            raise ValueError(f'{actor}/{name}: invalid layout')
        size=(max(1,round(pw*w)),max(1,round(ph*h)))
        offset=round(x*w),round(y*h)
        if offset[0]<-1 or offset[1]<-1 or offset[0]+size[0]>w+1 or offset[1]+size[1]>h+1:
            raise ValueError(f'{actor}/{name}: art falls outside the rest frame')
        layer=Image.new('RGBA',(w,h))
        layer.alpha_composite(sprite.resize(size,Image.Resampling.LANCZOS),offset)
        file='base.png' if name=='body' else name+'.png'
        layer.save(directory/file)
        combined.alpha_composite(layer)
        layers.append(dict(name=name,file=file,bind=part['bind'],**({'axis':part['axis']} if 'axis' in part else {})))
    combined.save(directory/'rest.png')
    (directory/'manifest.json').write_text(json.dumps({'layers':layers},indent=2),encoding='utf8')
    print(f'{actor}: {len(layers)} original painted pieces')


def comparison_board():
    ids = 'rabbit mouse sparrow frog chicken pigeon hamster cat dog dolphin'.split()
    w,h=300,276
    board=Image.new('RGB',(w*5,h*2+86),'#f5f2eb')
    draw=ImageDraw.Draw(board)
    def font(size,bold=False):
        family="msyhbd.ttc" if bold else "msyh.ttc"
        return ImageFont.truetype(str(Path('C:/Windows/Fonts')/family),size)
    draw.text((25,16),'部件原画 · 拼合对照',font=font(36,True),fill='#27332f')
    draw.text((board.width-23,38),'10 只动物',font=font(21),anchor='rm',fill='#4c6256')
    for i,actor in enumerate(ids):
        x,y=(i%5)*w,(i//5)*h+78
        draw.rounded_rectangle((x+7,y+2,x+w-7,y+h-5),radius=16,fill='#fffcf6')
        draw.text((x+18,y+10),ROSTER[actor]['name'],font=font(20,True),fill='#27332f')
        source=ROOT/ROSTER[actor]['source'].removeprefix('res://')
        with Image.open(source) as ref, Image.open(STAGING/actor/'rest.png') as rest:
            for k,image in enumerate((ref,rest)):
                image=image.convert('RGBA')
                image=image.crop(image.getchannel('A').point(lambda v:255 if v>12 else 0).getbbox())
                image.thumbnail((124,145),Image.Resampling.LANCZOS)
                center=x+78+k*146
                board.paste(image,(center-image.width//2,y+183-image.height),image)
                draw.text((center,y+202),('原参考','新部件拼合')[k],font=font(15),anchor='mm',fill='#4c6256')
        layout=json.loads((REVIEW/'layout'/(actor+'.json')).read_text(encoding='utf-8-sig'))
        n=len(layout['parts'])
        for j,part in enumerate(layout['parts']):
            with Image.open(REVIEW/'pieces'/actor/(part['name']+'.png')) as original:
                tile=original.convert('RGBA')
                tile.thumbnail((min(29,245//n),31),Image.Resampling.LANCZOS)
                cx=x+w/2+(j-(n-1)/2)*(250/n)
                board.paste(tile,(round(cx-tile.width/2),y+237-tile.height//2),tile)
    board.save(REVIEW/'comparison.png',optimize=True)


if __name__=='__main__':
    for actor_id in sys.argv[1:]:
        if actor_id=='--board':
            comparison_board()
        else:
            assemble(actor_id)
