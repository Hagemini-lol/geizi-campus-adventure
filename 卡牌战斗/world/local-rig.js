// Optional personal PMX conversion. Only loaded by the Windows host.
async function localActor(id) {
  if(!['fei_yan','lao_ao'].includes(id)) return null
  const T=THREE, prefix='https://models.invalid/'
  const bytes=await (await fetch(prefix+id+'.rig')).arrayBuffer()
  const size=new DataView(bytes).getUint32(0,true)
  const data=JSON.parse(new TextDecoder().decode(new Uint8Array(bytes,4,size)))
  let offset=4+size
  function read(type,n) {
    const values=new type(bytes.slice(offset,offset+n*4))
    offset+=n*4
    return values
  }
  const root=new T.Group(), body=new T.Group()
  root.add(body)
  const bones=data.bones.map(([name,p,v])=>{
    const b=new T.Bone()
    b.name=name
    b.position.fromArray(v)
    return b
  })
  bones.forEach((bone,i)=>{
    const parent=bones[data.bones[i][1]]
    if(parent)bone.position.sub(new T.Vector3().fromArray(data.bones[data.bones[i][1]][2]))
    ;(parent||body).add(bone)
  })
  root.updateMatrixWorld(true)
  const skeleton=new T.Skeleton(bones)
  const textures=new T.TextureLoader()
  for(const [file,n,count] of data.surfaces){
    const g=new T.BufferGeometry()
    for(const [attr,width] of [['position',3],['normal',3],['uv',2],['skinIndex',4],['skinWeight',4]]){
      const values=read(attr==='skinIndex'?Uint32Array:Float32Array,n*width)
      g.setAttribute(attr,new T.BufferAttribute(attr==='skinIndex'?new Uint16Array(values):values,width))
    }
    const faces=read(Uint32Array,count)
    for(let i=0;i<count;i+=3){const a=faces[i];faces[i]=faces[i+2];faces[i+2]=a}
    g.setIndex(new T.BufferAttribute(faces,1))
    const map=await textures.loadAsync(prefix+file)
    map.encoding=T.sRGBEncoding
    map.flipY=false
    map.wrapS=map.wrapT=T.RepeatWrapping
    const mesh=new T.SkinnedMesh(g,new T.MeshToonMaterial({map,side:T.DoubleSide,alphaTest:.34}))
    mesh.frustumCulled=false
    mesh.castShadow=true
    mesh.bind(skeleton)
    body.add(mesh)
  }
  const find=name=>bones.find(b=>b.name===name)
  const arms=['右','左'].map((prefix,i)=>({upper:find(prefix+'腕'),lower:find(prefix+'ひじ'),grip:find(prefix+'手首'),roll:(i?-1:1)*(id==='lao_ao' ? .45 : .625)}))
  return {root,body,arms,legs:[find('右足'),find('左足')],id,p:root.position}
}
