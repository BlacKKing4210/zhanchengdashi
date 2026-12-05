"""Complete compact paws, wings and boots on the animal review sheet."""
import json
from functools import lru_cache
from pathlib import Path

import numpy as np
from PIL import Image, ImageColor, ImageDraw


@lru_cache(maxsize=1)
def templates():
    return json.loads(Path(__file__).with_name('component_caps.json').read_bytes())


def smooth(points):
    data = np.array(points, dtype=float)
    result = []
    for i in range(len(data)):
        a,b,c,d = (data[j % len(data)] for j in (i-1,i,i+1,i+2))
        for t in np.arange(12)/12:
            v = .5*(2*b+(-a+c)*t+(2*a-5*b+4*c-d)*t*t+(-a+3*b-3*c+d)*t**3)
            result.append(tuple(v))
    return result


def complete_parts(actor, parts, drawn, original):
    w,h = original.size
    for piece in templates().get(actor, []):
        name = piece['part']
        scale = 4
        def color(k):
            if k in piece:
                c=piece[k]
                return ImageColor.getrgb(c) if isinstance(c,str) else tuple(c)
            x,y=piece[k+'At']
            return original.getpixel((round((w-1)*x/100),round((h-1)*y/100)))[:3]
        path=smooth([(x*w*scale/100,y*h*scale/100) for x,y in piece['polygon']])
        high=Image.new('RGBA',(w*scale,h*scale))
        brush=ImageDraw.Draw(high)
        brush.polygon(path,fill=color('fill'))
        width=max(0,round(min(w,h)*scale*piece.get('width',1.4)/100))
        if width:
            brush.line(path+[path[0]], fill=color('stroke'),width=width,joint='curve')
        final=high.resize((w,h),Image.Resampling.LANCZOS)
        mode=piece.get('mode','under')
        if mode=='paint':
            final=Image.alpha_composite(drawn[name],final)
        elif mode=='extent':
            source=np.array(drawn[name])
            source[...,3]=((source[...,3].astype('uint16')*np.asarray(final)[...,3]+127)//255).astype('uint8')
            final=Image.fromarray(source)
        elif mode=='silhouette':
            inset=Image.new('L',high.size)
            painter=ImageDraw.Draw(inset)
            painter.polygon(path,fill=255)
            if width:
                painter.line(path+[path[0]],fill=0,width=width,joint='curve')
            visible=np.array(drawn[name])
            gate=np.asarray(inset.resize((w,h),Image.Resampling.LANCZOS))
            visible[...,3]=((visible[...,3].astype('uint16')*gate+127)//255).astype('uint8')
            final.alpha_composite(Image.fromarray(visible))
        elif mode!='replace':
            final.alpha_composite(drawn[name])
        drawn[name]=final
