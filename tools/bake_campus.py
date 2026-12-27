"""Offline material and irradiance baker. Input units are metres."""
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
root=Path(__file__).resolve().parents[1]/"资源"/"校园光照"
root.mkdir(exist_ok=True)
rng=np.random.default_rng(521)
def save(name,channels):
    a=(np.clip(np.stack(channels,-1),0,1)*255).astype('uint8')
    Image.fromarray(a).save(root/(name+'.png'))
def noise(w,h):
    n=Image.fromarray(rng.normal(size=(h,w)).astype('float32'))
    return np.asarray(n.resize((512,512),Image.Resampling.BICUBIC))
# Brush strokes, stone granules, turf fibres and plaster.
for kind in ['lime','grass','stone','wood']:
    coarse=noise(9,9)
    fibre=noise(46,188)
    grit=noise(320,320)
    h=.28*coarse+.32*fibre+.18*grit
    if kind=='wood':h=.14*grit+.55*noise(7,148)
    if kind=='grass':h+=noise(178,47)*.65
    if kind=='stone':h+=.25*noise(80,80)
    gy,gx=np.gradient(h)
    save(kind+'_n',[.5-gx*.28,.5-gy*.28,np.sqrt(np.maximum(.05,1-(gx**2+gy**2)*.28))])
    save(kind+'_orm',[.91+h*.092,(.53 if kind=='wood' else .81)+grit*.078,.61+h*.19])
    tone={'grass':[.33,.49,.22],'stone':[.79,.73,.63],'lime':[.98,.98,.96],'wood':[.89,.73,.45]}[kind]
    save(kind+'_paint',[(.93+.064*h+.025*coarse)*t for t in tone])
# A reusable lightmap per room family. RGBA holds the three rows and the podium.
for suffix,width in [('end',22.25),('std',17.6)]:
    y,x=np.mgrid[0:1:384j,0:1:320j]
    u=x*width
    v=y*10.
    def lamp(a,b):
        return np.exp(-((u-a)**2/10+(v-b)**2/4.8))
    groups=[sum(lamp(width*(.21+i*.29),2.6+row*2.76) for i in range(3)) for row in range(3)]
    groups.append(.81*(lamp(width*.46-1.48,.75)+lamp(width*.46+1.48,.75)))
    save(suffix+'_banks',groups)
    ambient=np.minimum(np.minimum(u,width-u),np.minimum(v,10-v))
    occ=.97-.33*np.exp(-ambient*4)
    for row in range(4):
        for col in range(10):
            a=1.7+col//2*3.07+col%2*.95
            b=2.8+row*1.6
            occ-=.25*np.exp(-((u-a)**2/.24+(v-b-.25)**2/.32))
    for phase,(dx,dy,power) in enumerate([(1.8,.7,.13),(1.3,.56,.85),(-1.9,.85,.78),(-2.8,-.55,.29),(-1.8,-.4,.09),(.3,.22,1.)]):
        shadow=Image.new('L',(320,384),255)
        pen=ImageDraw.Draw(shadow)
        for row in range(4):
            for col in range(10):
                a=1.7+col//2*3.07+col%2*.95
                b=2.8+row*1.6
                for s,t,h,r in [(a,b,.78,.4),(a,b+.67,.48,.22)]:
                    sx=(s+dx*h*.56)*320/width
                    sy=(t+dy*h*.56)*38.4
                    pen.rectangle((sx-r*320/width,sy-8,sx+r*320/width,sy+8),fill=104)
        sun=np.asarray(shadow.filter(ImageFilter.GaussianBlur(2.3)))/255.
        gap=np.mod(v-u*dy*.21,10/3)
        stripes=np.clip(np.minimum(gap,10/3-gap)*4-.3,0,1)
        save(f'{suffix}_{phase}',[occ,power*(.32+.68*stripes)*sun*np.exp(-np.minimum(u,width-u)*.12),sun])
# Campus-wide shadows for distant buildings. Short and long projections by time.
import json
data=json.loads((root.parent/'地图/内景/内外对应.json').read_text(encoding='utf-8-sig'))
for phase,(x,z) in enumerate([(1.7,.42),(1.1,.52),(-1.65,.37),(-2,.4),(-.88,-.72),(.32,.18)]):
    im=Image.new('L',(1280,1440),255)
    draw=ImageDraw.Draw(im)
    for e in data['entrances']:
        a,b,w,d=e['box']
        height=3.65*len(data['buildings'].get(e['id'],{'floors':[1,2]})['floors'])
        for t in np.linspace(0,height,56):draw.rectangle(tuple(round(q*4) for q in (a+t*x,b+t*z,a+w+t*x,b+d+t*z)),fill=162)
    im.filter(ImageFilter.GaussianBlur(3)).save(root/f'campus_{phase}.png')
