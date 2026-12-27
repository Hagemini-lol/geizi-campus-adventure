"""Retarget the two local walk cycles. No world-space root motion is exported."""
from pathlib import Path
import collections, json, math, struct, subprocess
import numpy as np

ROOT=Path(__file__).resolve().parents[1]/'model'
DEST=ROOT/'local'
I=np.array([0.,0.,0.,1.])
def unit(a):return a/max(np.linalg.norm(a),1e-10)
def inv(q):return q*[-1,-1,-1,1]
def mul(q,r):
    a,b=q[:3],r[:3]
    return np.r_[q[3]*b+r[3]*a+np.cross(a,b),q[3]*r[3]-a@b]
def rotate(q,v):
    t=2*np.cross(q[:3],v)
    return v+q[3]*t+np.cross(q[:3],t)
def swing(a,b):
    a,b=unit(a),unit(b)
    return unit(np.r_[np.cross(a,b),1+a@b])
def read(file):
    d=file.read_bytes()
    assert d.startswith(b'Vocaloid Motion Data 0002')
    rows=collections.defaultdict(list)
    for i in range(struct.unpack_from('<I',d,50)[0]):
        start=54+i*111
        n,f,*v=struct.unpack_from('<15sI7f',d,start)
        name=n.split(b'\0')[0].decode('cp932','replace')
        rows[name].append((f,np.array(v)*[1,1,-1,-1,-1,1,1],np.array(list(d[start+47:start+63])).reshape(4,4)/127.))
    return {k:sorted(r,key=lambda t:t[0]) for k,r in rows.items()}

def ease(t,curve):
    x,y,u,v=curve
    def cubic(s,a,b):return 3*s*(1-s)*((1-s)*a+s*b)+s**3
    lo,hi=0.,1.
    for _ in range(12):
        s=(lo+hi)/2
        if cubic(s,x,u)<t:lo=s
        else:hi=s
    return cubic((lo+hi)/2,y,v)

def sample(rows,t,linear):
    if t<=rows[0][0]:return rows[0][1]
    for (f,a,_),(g,b,c) in zip(rows,rows[1:]):
        if t>g or f==g:continue
        p=(t-f)/(g-f)
        k=[p]*4 if linear else [ease(p,col) for col in c.T]
        q=b[3:] if b[3:]@a[3:]>=0 else -b[3:]
        return np.r_[a[:3]+(b[:3]-a[:3])*k[:3],unit(a[3:]*(1-k[3])+q*k[3])]
    return rows[-1][1]

def solve(bones,side,target,foot,pelvis,lift):
    # Bend the knee forward in the plane of the ankle and hip.
    hip,knee,ankle=[bones[side+k] for k in ('足','ひざ','足首')]
    joint=bones['下半身']
    start=joint+rotate(pelvis,hip-joint)+np.array([0,lift,0])
    upper,lower=knee-hip,ankle-knee
    l,r=np.linalg.norm(upper),np.linalg.norm(lower)
    ray=ankle+target-start
    d=np.clip(np.linalg.norm(ray),abs(l-r)+.001,l+r-.00001)
    along=(l*l-r*r+d*d)/(2*d)
    forward=np.array([0.,0.,1.])
    axis=unit(ray)
    pole=unit(forward-axis*axis[2])
    thigh=along*axis+math.sqrt(max(0,l*l-along**2))*pole
    q=swing(upper,thigh)
    back=swing(lower,d*axis-thigh)
    return mul(inv(pelvis),q),mul(inv(q),back),mul(inv(back),foot)

def bake(rows,rig,plain):
    frames=28 if plain else 30
    start=8 if plain else 5
    tracks=collections.defaultdict(list)
    for j in range(frames):
        def get(k):
            if k not in rows:return np.r_[np.zeros(3),I]
            v=sample(rows[k],start+j,plain)
            # Blend the few mismatched end keys across the cycle seam.
            if j>frames-4:
                end=sample(rows[k],start,plain)
                if v[3:]@end[3:]<0:end=end.copy();end[3:]*=-1
                t=(j-(frames-4))/4
                v=v*(1-t)+end*t
            return v
        center=get('センター')[:3]+get('グルーブ')[:3]
        lift=center[1]*.082
        tracks['height'].append(round(lift,6))
        for bone in ['下半身','上半身','上半身2','首','頭']:
            tracks[bone].append(unit(get(bone)[3:]).tolist())
        for side in ['左','右']:
            for suffix in ['腕','ひじ','手首']:
                name=side+suffix
                q=unit(get(name)[3:])
                if suffix=='腕':
                    q=mul(unit(get(side+'肩P')[3:]),q)
                    if rig is None:
                        # The simple campus rig has relaxed arms in its bind pose.
                        sign=1 if side=='左' else -1
                        q=mul(q,np.array([0.,0.,sign*math.sin(.35),math.cos(.35)]))
                tracks[name].append(q.tolist())
            pos=get(side+('足IK親' if plain else '足ＩＫ'))
            delta=(pos[:3]-center)*[.078,.082,.077]
            delta[1]=pos[1]*.082
            bones=rig
            if bones is None:
                bones={'下半身':np.array([0.,.85,0]),side+'足':np.array([0.,.8,0.]),side+'ひざ':np.array([0.,.438,0.]),side+'足首':np.array([0.,.07,0.])}
                delta[0]=0
            angles=solve(bones,side,delta,unit(pos[3:]),np.array(tracks['下半身'][-1]),lift)
            for k,q in zip(['足','ひざ','足首'],angles):tracks[side+k].append(unit(q).tolist())
    return {k:np.round(v,6).tolist() for k,v in tracks.items()}

def build():
    DEST.mkdir(exist_ok=True)
    folder=ROOT/'.motion'
    folder.mkdir(exist_ok=True)
    archive=next(ROOT.glob('普通走路姿势*.rar'))
    subprocess.run(['tar','-xf',str(archive),'-C',str(folder),'*.vmd'],check=True)
    files=[next(ROOT.glob('走路姿势*.vmd')),next(folder.glob('普通走路姿势*.vmd'))]
    rigs={'campus':None}
    for p in DEST.glob('*.rig'):
        with p.open('rb') as f:meta=json.loads(f.read(int.from_bytes(f.read(4),'little')))
        rigs[p.stem]={k:np.array(x) for k,i,x in meta['bones']}
    result=[]
    for i,p in enumerate(files):
        rows=read(p)
        result.append({k:bake(rows,b,bool(i)) for k,b in rigs.items()})
        print(p.name,len(result[-1]['campus']['height']))
    (DEST/'gaits.json').write_text(json.dumps(result,ensure_ascii=False,allow_nan=False),encoding='utf8')
if __name__=='__main__':build()
