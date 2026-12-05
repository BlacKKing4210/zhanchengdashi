"""Rasterise the complete redrawn pieces in SVG painter's order."""
import json
import subprocess
import sys
from copy import deepcopy
from pathlib import Path
from xml.etree import ElementTree as ET

from PIL import Image,ImageDraw

HERE=Path(__file__).resolve().parent
ROOT=HERE.parents[2]
NS='{http://www.w3.org/2000/svg}'
ET.register_namespace('',NS[1:-1])
roster=json.loads((HERE.parent/'landmarks.json').read_bytes())['animals']
for actor in sys.argv[1:]:
    source=ET.parse(HERE/(actor+'.svg')).getroot()
    w,h=roster[actor]['visible_bbox_px'][2:]
    folder=ROOT/'temp/qa/animal-rig/layers'/actor
    folder.mkdir(parents=True,exist_ok=True)
    rows=[]
    for group in source.findall(NS+'g'):
        name=group.attrib['id']
        base='data-base' in group.attrib
        filename='base.png' if base else name+'.png'
        row={'name':name,'file':filename,'reconstruction':'complete painted silhouette'}
        if not base:
            row['bind']=group.attrib['data-bind']
        if 'data-axis' in group.attrib:
            row['axis']=[float(v)/100 for v in group.attrib['data-axis'].split()]
        rows.append(row)
        canvas=ET.Element(source.tag,dict(source.attrib,width=str(w),height=str(h),preserveAspectRatio='none'))
        canvas.append(deepcopy(source.find(NS+'defs')))
        canvas.append(deepcopy(group))
        ET.ElementTree(canvas).write(folder/filename.replace('.png','.svg'),encoding='UTF-8')
    (folder/'manifest.json').write_text(json.dumps({'id':actor,'size':[w,h],'layers':rows},indent=2),encoding='utf-8')
    subprocess.run(['node',str(HERE/'render.cjs'),str(folder)],check=True)
    merged=Image.new('RGBA',(w,h))
    for row in rows:
        with Image.open(folder/row['file']) as im: merged.alpha_composite(im)
    tiles=[('composite',merged)]+[(r['name'],Image.open(folder/r['file']).convert('RGBA')) for r in rows]
    sheet=Image.new('RGB',(min(5,len(tiles))*156,((len(tiles)+4)//5)*178),'#cfcdc6')
    label=ImageDraw.Draw(sheet)
    for i,(name,im) in enumerate(tiles):
        x=i%5*156;y=i//5*178
        im.thumbnail((143,145),Image.Resampling.LANCZOS)
        sheet.paste(im,(x+(156-im.width)//2,y+24),im)
        label.text((x+7,y+5),name,fill='#22343d')
    sheet.save(folder/'inspect.png')
