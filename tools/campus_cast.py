"""Convert local PMX and VMD to skinned glTF for personal use. Never pack model/."""
from pathlib import Path
import collections, io, json, struct, zipfile
import numpy as np

root=Path(__file__).resolve().parents[1]/"model"
dest=root/"local"
dest.mkdir(exist_ok=True)
def parse(z,file):
    f=io.BytesIO(z.read(file))
    def read(fmt):return struct.unpack("<"+fmt,f.read(struct.calcsize("<"+fmt)))
    def num():return read("i")[0]
    def string():return f.read(num()).decode(enc,errors="replace")
    assert f.read(4)==b"PMX "
    version=read("f")
    enc,extra,vi,ti,mi,bi,mo,ri=read(str(read('B')[0])+'B')
    enc='utf-8' if enc else 'utf-16-le'
    b={1:'b',2:'h',4:'i'}[bi]
    tx={1:'b',2:'h',4:'i'}[ti]
    for _ in range(4):string()
    n=num()
    v=np.zeros((n,8),np.float32);j=np.zeros((n,4),np.int32);w=np.zeros((n,4),np.float32)
    for i in range(n):
        v[i]=read("8f")
        f.seek(extra*16,1)
        kind=read("B")[0]
        if kind==0:j[i,0]=read(b)[0];w[i,0]=1
        elif kind in (1,3):
            j[i,:2]=read("2"+b)
            a=read("f")[0];w[i,:2]=[a,1-a]
            if kind==3:f.seek(36,1)
        elif kind in (2,4):j[i]=read("4"+b);w[i]=read("4f")
        else:raise ValueError(kind)
        f.seek(4,1)
    count=num()
    indices=np.frombuffer(f.read(count*vi),dtype='<u'+str(vi)).astype('<u4')
    texts=[string().replace('\\','/').removeprefix('./') for _ in range(num())]
    mats=[]
    for _ in range(num()):
        name=string();string()
        diffuse=read('4f')
        f.seek(7*4,1)
        flags=read('B')[0];f.seek(20,1)
        t=read(tx)[0];read(tx);read("B")
        read('B' if read('B')[0] else tx)
        string()
        mats.append((name,texts[t] if t>=0 else '',num(),diffuse[3],flags))
    bones=[]
    for _ in range(num()):
        name=string();string()
        xyz=read("3f");p=read(b)[0];read("i")
        flags=read("H")[0]
        read(b if flags&1 else '3f')
        if flags&768:read(b+'f')
        if flags&1024:read("3f")
        if flags&2048:read("6f")
        if flags&8192:read('i')
        if flags&32:
            read(b+'if')
            for _ in range(num()):
                read(b)
                if read("B")[0]:read("6f")
        bones.append((name,xyz,p))
    return v,j,w,indices,mats,bones

def convert(z,file,actor):
    v,j,w,idx,m,b=parse(z,file)
    # Collapse secondary physics chains to the nearest animated joint.
    keep={'センター','下半身','上半身','上半身2','首','頭'}|{s+k for s in '左右' for k in ['腕','ひじ','手首','足','ひざ','足首']}
    selected=[i for i,(name,_,_) in enumerate(b) if name in keep]
    lookup={k:i+1 for i,k in enumerate(selected)}
    # PMX binds the leg vertices to the auxiliary deform (D) chain.
    names={b[i][0]:lookup[i] for i in selected}
    for i,(name,_,_) in enumerate(b):
        if name.endswith('D') and name[:-1] in names:
            lookup[i]=names[name[:-1]]
    def parent(i):
        seen=set()
        while i>=0 and i not in lookup and i not in seen:
            seen.add(i)
            i=b[i][2]
        return lookup.get(i,0)
    mapping=np.array([parent(i) for i in range(len(b))]+[0],np.int32)
    # Bone orientation is inherited from PMX rest space, Z points toward camera.
    scale=np.array([1,1,-1],np.float32)*(.085 if actor=='fei_yan' else .081)
    bones=[('root',-1,[0.,0.,0.])]
    for i in selected:
        name,pos,p=b[i]
        bones.append((name,parent(p),(np.array(pos)*scale).tolist()))
    j=mapping[j]
    w=np.maximum(w,0)
    w/=np.maximum(w.sum(1,keepdims=True),.00001)
    v[:,:3]*=scale
    v[:,5]*=-1
    faces=collections.defaultdict(list)
    offset=0
    for name,tex,count,alpha,flags in m:
        group=idx[offset:offset+count];offset+=count
        if alpha<.5 or name in ['biaoq','表情','目影'] or not tex:continue
        faces[tex].append(group)
    binary=bytearray()
    surfaces=[]
    for i,(tex,groups) in enumerate(faces.items()):
        source=(Path(file).parent/tex).as_posix()
        data=z.read(source)
        filename=actor+'_'+str(i)+Path(tex).suffix.lower()
        (dest/filename).write_bytes(data)
        # Godot uses clockwise faces when viewed from the front.
        tri=np.concatenate(groups).reshape(-1,3)
        points=v[tri,:3]
        direction=(np.cross(points[:,1]-points[:,0],points[:,2]-points[:,0])*v[tri[:,0],3:6]).sum(1)
        if np.median(direction)>0:tri=tri[:,::-1]
        used,order=np.unique(tri.flatten(),return_inverse=True)
        surfaces.append([filename,len(used),order.size])
        for a in (v[used,:3],v[used,3:6],v[used,6:],j[used],w[used],order.astype('<i4')):
            binary.extend(a.tobytes())
    meta=json.dumps(dict(bones=bones,surfaces=surfaces),ensure_ascii=False).encode('utf8')
    (dest/(actor+'.rig')).write_bytes(struct.pack('<I',len(meta))+meta+binary)
    print(actor,len(bones),len(surfaces),len(binary))

if __name__=='__main__':
    archives=[zipfile.ZipFile(f) for f in root.glob('*.zip')]

    for z in archives:
        for file in z.namelist():
            if file.endswith('.pmx'):
                convert(z,file,'lao_ao' if '妮夏' in file else 'fei_yan')
    import walk_pose
    walk_pose.build()
    (dest/'来源.txt').write_text('仅限本机非商业使用，禁止二次配布。妮夏模型：异环 / 矩阵映画，Hotta Studio。银狼模型：miHoYo，模型编辑：流云景。走路姿势：花尘染雨。普通走路姿势：不是姐姐是阿姨。使用约定见原压缩包。',encoding='utf8')
