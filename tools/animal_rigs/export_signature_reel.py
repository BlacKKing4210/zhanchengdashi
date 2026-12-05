"""Render the sampled Rigby attachments to an H.264 review reel, two acts at a time."""
import argparse
import base64
import json
import os
import subprocess
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont


ROOT = Path(__file__).resolve().parents[2]
REVIEW = ROOT / 'output/animal_parts_redraw'
SIZE = (1280, 720)
FPS = 30
PAIRS = [('rabbit','dolphin'),('cat','dog'),('sparrow','pigeon'),('frog','hamster'),('mouse','chicken')]
PALETTES = [('ede4f4','724989'),('d8ede8','247769'),('f7e8cb','966430'),('dde9f5','45678e'),('f7e1dc','964c40')]
PAPER = '#f8f6ee'
TIPS = {
    'rabbit':{'carrot':(.55,.04)}, 'dolphin':{'tail_fluke':(.90,.1)},
    'mouse':{'tail':(.9,.23)}, 'cat':{'hand_l':(.06,.30),'hand_r':(.88,.2)},
    'sparrow':{'hand_l':(.95,.25),'hand_r':(.05,.25)},
    'frog':{'staff':(.49,.05)}, 'chicken':{'hand_l':(.8,.9),'hand_r':(.25,.9)},
    'pigeon':{'hand_l':(.8,.12),'hand_r':(.12,.15)},
    'hamster':{'shovel':(.28,.12)}, 'dog':{'shield':(.60,.18),'bone_club':(.10,.08)},
}


def font(size, bold=False):
    return ImageFont.truetype(str(Path(os.environ.get('WINDIR','C:/Windows'))/'Fonts'/('msyhbd.ttc' if bold else 'msyh.ttc')),size)


class Cast:
    def __init__(self, actor):
        self.id = actor['id']
        self.name = actor['name']
        self.signature = actor['signature']
        self.duration = actor['actions']['signature']['duration']
        clip = actor['actions']['signature']
        uv = np.asarray(actor['uv']).reshape(-1,2)
        self.frames = np.frombuffer(base64.b64decode(clip['vertices']),dtype='<i2').reshape(-1,len(uv),2).astype(float)/16
        self.bounds = actor['view_bounds']['signature']
        self.height=actor['draw_size'][1]
        self.paths=[]
        atlas = Image.open(REVIEW/'runtime'/(self.id+'.png')).convert('RGBA')
        texels = uv * np.asarray(atlas.size)
        indices = np.asarray(actor['indices'])
        self.pieces = []
        for part in actor['skeleton']['parts']:
            used = np.unique(indices[part['first']:part['first']+part['count']])
            sample = texels[used]
            # Pick three widely spaced UVs from the actual attachment. The
            # fully painted torso uses a rigid chest binding in the review.
            p=0
            q=int(np.linalg.norm(sample-sample[p],axis=1).argmax())
            sides=sample-sample[p]
            areas=sides[q,0]*sides[:,1]-sides[q,1]*sides[:,0]
            r=int(np.abs(areas).argmax())
            sel=used[[p,q,r]]
            left,top=np.rint(sample.min(axis=0)).astype(int)
            right,bottom=np.rint(sample.max(axis=0)).astype(int)
            tile=atlas.crop((left,top,right,bottom))
            basis=np.column_stack((texels[sel]-[left,top],np.ones(3)))
            inverse=np.linalg.inv(basis)
            maps=inverse @ self.frames[:,sel,:]
            # The exporter must never silently flatten a deforming attachment.
            test=np.column_stack((sample-[left,top],np.ones(len(used)))) @ maps
            if np.max(np.abs(test-self.frames[:,used,:]))>.3:
                raise ValueError(f'Non-rigid slot in review reel: {self.id}/{part["name"]}')
            tip=TIPS[self.id].get(part['name'])
            if tip:
                self.paths.append(np.array([tip[0]*tile.width,tip[1]*tile.height,1.]) @ maps)
            self.pieces.append((tile,maps))

    def draw(self, panel, seconds, area, ink):
        x,y,w,h=area
        bx,by,bw,bh=self.bounds
        scale=min(w/bw,h/bh)
        offset=np.array([x+(w-bw*scale)/2-bx*scale,y+(h-bh*scale)/2-by*scale])
        frame=round(min(1,max(0,seconds/self.duration))*(len(self.frames)-1))
        pen=ImageDraw.Draw(panel,'RGBA')
        rgb=tuple(bytes.fromhex(ink.lstrip('#')))
        for path in self.paths:
            history=max(1,round(len(path)*.085))
            for k in range(max(1,frame-history+1),frame+1):
                speed=np.linalg.norm(path[k]-path[k-1])*(len(path)-1)/self.duration/self.height
                strength=np.clip((speed-.45)/1.6,0,1)*(1-(frame-k)/history)
                if strength>.05:
                    line=(path[k-1:k+1]*scale+offset).flatten().tolist()
                    pen.line(line,fill=rgb+(round(152*strength),),width=max(1,round(6*strength)))
        for tile,maps in self.pieces:
            matrix=maps[frame].copy()*scale
            matrix[2]+=offset
            tw,th=tile.size
            corners=np.array([[0,0,1],[tw,0,1],[tw,th,1],[0,th,1]])@matrix
            lo=np.maximum([0,0],np.floor(corners.min(axis=0)).astype(int)-1)
            hi=np.minimum(panel.size,np.ceil(corners.max(axis=0)).astype(int)+1)
            if np.any(hi<=lo):continue
            matrix[2]-=lo
            inv=np.linalg.inv(np.column_stack((matrix,[0,0,1])))[:,:2].T.flatten()
            transformed=tile.transform(tuple(hi-lo),Image.Transform.AFFINE,tuple(inv),Image.Resampling.BICUBIC)
            panel.paste(transformed,tuple(lo),transformed)


def backdrop(pair, section):
    frame=Image.new('RGB',SIZE,PAPER)
    d=ImageDraw.Draw(frame)
    d.text((44,25),'丛林法则  /  招牌动作',font=font(29,True),fill='#23352e')
    d.text((1234,43),f'{section+1:02d}  /  05',font=font(23),anchor='rm',fill='#516158')
    inks=[]
    for j,actor in enumerate(pair):
        x=38+j*609
        tint,ink=PALETTES[(section+2*j)%len(PALETTES)]
        inks.append('#'+ink)
        d.rounded_rectangle((x,94,x+596,674),22,fill='#'+tint)
        d.text((x+30,115),actor.name,font=font(25),fill='#'+ink)
        d.text((x+28,156),actor.signature['name'],font=font(46,True),fill='#23352e')
        d.line((x+29,579,x+566,579),fill='#'+ink,width=1)
    return frame,inks


def run(encoder):
    doc=(REVIEW/'index.html').read_text(encoding='utf8')
    payload=json.loads(doc.split('<script id="sheet-data" type="application/json">',1)[1].split('</script>',1)[0])
    actors={a['id']:Cast(a) for a in payload['animals']}
    target=REVIEW/'signature-reel.mp4'
    tmp=target.with_suffix('.tmp.mp4')
    args=[encoder,'-loglevel','error','-y','-f','rawvideo','-pix_fmt','rgb24','-s','1280x720','-r',str(FPS),
          '-i','pipe:0','-an','-c:v','libx264','-preset','veryfast','-crf','20','-pix_fmt','yuv420p','-movflags','+faststart',str(tmp)]
    proc=subprocess.Popen(args,stdin=subprocess.PIPE)
    poster=None
    caption=font(24,True)
    try:
        for section,group in enumerate(PAIRS):
            pair=[actors[i] for i in group]
            base,inks=backdrop(pair,section)
            longest=max(a.duration for a in pair)
            length=.18+longest+.24+longest/.70+.34
            for i in range(round(length*FPS)):
                tick=i/FPS-.18
                slow=tick>=longest+.24
                seconds=(tick-longest-.24)*.70 if slow else tick
                frame=base.copy()
                for j,a in enumerate(pair):
                    x=38+j*609
                    a.draw(frame,seconds,(x+31,226,534,330),inks[j])
                    draw=ImageDraw.Draw(frame)
                    phase=min(1,max(0,seconds/a.duration))
                    current=next((cue['text'] for cue in reversed(a.signature['cues']) if cue['t']<=phase),'起势')
                    draw.text((x+29,600),current,font=caption,fill='#23352e')
                    draw.text((x+565,613),'0.7 ×' if slow else '1 ×',anchor='rm',font=caption,fill=inks[j])
                    draw.rounded_rectangle((x+29,647,x+565,651),2,fill='#fffdf5')
                    if phase:draw.rounded_rectangle((x+29,647,x+29+536*phase,651),2,fill=inks[j])
                if section==0 and i==round((.18+pair[0].duration*.48)*FPS):
                    poster=frame.copy()
                proc.stdin.write(frame.tobytes())
        proc.stdin.close()
        if proc.wait()!=0:raise RuntimeError('Video encoding failed')
        tmp.replace(target)
        if poster:poster.save(REVIEW/'signature-poster.jpg',quality=88)
    finally:
        if proc.poll() is None:
            proc.kill();proc.wait()
        tmp.unlink(missing_ok=True)


if __name__=='__main__':
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--ffmpeg',default='ffmpeg')
    run(parser.parse_args().ffmpeg)
