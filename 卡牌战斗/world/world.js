// Blender Z-up -> WebGL Y-up. Map coordinates stay in metres, north is -Z.
function createCampus(canvas, opponent='lao_li', personal=null) {
  const T=THREE, data=campusModel
  T.ColorManagement.legacyMode=false
  const renderer=new T.WebGLRenderer({canvas,antialias:true})
  renderer.outputEncoding=T.sRGBEncoding
  renderer.setPixelRatio(Math.min(devicePixelRatio,1.6))
  renderer.shadowMap.enabled=true
  renderer.shadowMap.type=T.PCFSoftShadowMap
  const scene=new T.Scene(), camera=new T.PerspectiveCamera(48,1,.05,320)
  scene.background=new T.Color(0xd4e6ec)
  scene.fog=new T.FogExp2(0xffedd2,.012)
  const sky=new T.HemisphereLight(0xfff6ee,0xe3cdb5,.68)
  const sun=new T.DirectionalLight(0xffe5be,.86)
  sun.castShadow=true
  Object.assign(sun.shadow.camera,{left:-25,right:25,top:25,bottom:-25,near:.5,far:100})
  sun.shadow.mapSize.set(2048,2048)
  sun.shadow.normalBias=.012
  scene.add(sky,sun,sun.target)
  const axes=new T.Matrix4().makeRotationX(-Math.PI/2)
  function assemble(names,variant=false) {
    const root=new T.Group(), batches=new Map()
    for(const name of names) for(const [key,matrix] of data.groups[name]){
      if(!batches.has(key)) batches.set(key,[])
      batches.get(key).push(new T.Matrix4().set(...matrix).premultiply(axes))
    }
    for(const [key,matrices] of batches){
      const points=[],colors=[]
      for(const [hex,xyz] of data.meshes[key]){
        const color=new T.Color('#'+hex)
        points.push(...xyz)
        for(let n=0;n<3;n++) colors.push(color.r,color.g,color.b)
      }
      const g=new T.BufferGeometry()
      g.setAttribute('position',new T.Float32BufferAttribute(points,3))
      g.setAttribute('color',new T.Float32BufferAttribute(colors,3))
      g.computeVertexNormals()
      const mesh=new T.InstancedMesh(g,new T.MeshLambertMaterial({vertexColors:true}),matrices.length)
      matrices.forEach((m,i)=>mesh.setMatrixAt(i,m))
      mesh.castShadow=mesh.receiveShadow=true
      mesh.frustumCulled=false
      root.add(mesh)
    }
    return root
  }
  const outside=assemble(['campus'])
  scene.add(outside)
  function enterRoom({x,z,room}){
    outside.visible=false
    const {width,depth,parts,style}=room
    // Leave a clear sight line between the action and the side camera.
    const px=T.MathUtils.clamp(x,Math.min(5.8,width/2),width-2.7)
    const pz=style==='corridor'?5.39:T.MathUtils.clamp(z,2.4,depth-2.1)
    rival.p.set(px,.015,pz-1.35)
    const boxes=parts.filter(([a,b,c,w,h,d])=>
      b<.1||a-w/2>px+1.35||a<px-5.6||Math.abs(c-pz)>2+d*.5)
    const block=new T.InstancedMesh(new T.BoxGeometry(),new T.MeshLambertMaterial(),boxes.length)
    boxes.forEach(([x,y,z,w,h,d,color],i)=>{
      block.setMatrixAt(i,new T.Matrix4().makeScale(w,h,d).setPosition(x,y,z))
      block.setColorAt(i,new T.Color('#'+color))
    })
    block.receiveShadow=block.castShadow=true
    block.frustumCulled=false
    scene.add(block)
  }
  function actor(variant){
    if(variant&&personal){scene.add(personal.root);return personal}
    let id=variant?opponent:'zhao_mugei'
    if(id==='gou_ga_boss')id='gou_ga'
    const creature=!data.profiles[id]
    const group=id==='ink_slime'?'ink':id
    const root=new T.Group(),body=assemble([creature?(data.groups[group]?group:'ink'):'student_'+id])
    const legs=creature?[]:['leg-1','leg1'].map(name=>{
      const pivot=new T.Group(),leg=assemble([name])
      leg.position.y=-.8
      pivot.position.y=.8
      pivot.add(leg)
      root.add(pivot)
      return pivot
    })
    root.add(body)
    if(creature)root.scale.setScalar(group==="ink"?1.22:.97)
    else root.scale.set(data.profiles[id].width,data.profiles[id].height,data.profiles[id].depth)
    scene.add(root)
    return {root,body,legs,id,p:root.position}
  }
  const hero=actor(false), rival=actor(true)
  const cinema=createCinema({T,hero,rival,assemble,camera,scene,renderer})
  addEventListener('campus-action',event=>{if(fighting)cinema.pose(event.detail)})
  hero.p.set(188,.015,340)
  rival.p.set(186.8,.015,336)
  hero.root.rotation.y=Math.PI
  let yaw=0,zoom=70,tilt=.08,fighting=false,phase=0
  hero.root.visible=false
  const obstacles=data.walls.concat(data.trees.map(([x,z])=>[x-.21,z-.21,.42,.42]))
  function blocked(x,z,r=.33){
    return ((x-264.72)/5.95)**2+((z-139.8)/9.6)**2<1||x<3||x>317||z<4||z>354||obstacles.some(([a,b,w,d])=>x>a-r&&x<a+w+r&&z>b-r&&z<b+d+r)
  }
  function walk(x,z,dt,run){
    const n=Math.hypot(x,z),p=hero.p
    if(n){
      const move=new T.Vector3(x,0,z).applyAxisAngle(new T.Vector3(0,1,0),yaw).normalize()
      hero.root.rotation.y=Math.atan2(move.x,move.z)
      move.multiplyScalar(dt*(run?8:3.8))
      const ok=(a,b)=>!blocked(a,b)&&Math.hypot(a-rival.p.x,b-rival.p.z)>.78
      if(ok(p.x+move.x,p.z))p.x+=move.x
      if(ok(p.x,p.z+move.z))p.z+=move.z
      phase+=dt*(run?14:9)
    }
    const angle=n?Math.sin(phase)*.44:0
    hero.legs[0].rotation.x=angle
    hero.legs[1].rotation.x=-angle
    hero.body.position.y=Math.abs(angle)*.068
    rival.root.rotation.y=Math.atan2(p.x-rival.p.x,p.z-rival.p.z)
  }
  function resize(){
    renderer.setSize(innerWidth,innerHeight,false)
    camera.aspect=innerWidth/innerHeight
    camera.updateProjectionMatrix()
  }
  resize()
  addEventListener('resize',resize)
  function draw(time){
    const p=hero.p
    rival.body.position.y=Math.sin(time*.0027)*.006
    if(fighting){
      cinema.update(time)
    }else{
      camera.position.copy(p);camera.position.y+=1.60+hero.body.position.y
      camera.rotation.set(-tilt,yaw,0,'YXZ')
      if(camera.fov!==zoom){camera.fov=zoom;camera.updateProjectionMatrix()}
    }
    sun.target.position.copy(p)
    sun.position.set(p.x-22,34,p.z+15)
    if(fighting)cinema.render()
    else renderer.render(scene,camera)
  }
  const saved=new T.Vector3()
  function fight(on){
    if(on===fighting)return
    fighting=on
    hero.root.visible=on
    camera.fov=on?48:zoom;camera.updateProjectionMatrix()
    if(on){
      walk(0,0,0)
      saved.copy(hero.p)
      hero.p.copy(rival.p); hero.p.z+=2.7
      cinema.start()
    }else {cinema.stop();hero.p.copy(saved);hero.root.rotation.y=Math.PI}
  }
  return {hero,rival,draw,walk,fight,blocked,enterRoom,
    orbit(dx,dy){yaw-=dx;tilt=Math.max(-1.35,Math.min(1.35,tilt+dy))},
    zoomBy(d){zoom=Math.max(52,Math.min(85,zoom+d*5))}}
}
