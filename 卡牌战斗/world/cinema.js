// All distances are metres. Each clip has anticipation, contact at .52 and recovery.
function createCinema({T,hero,rival,assemble,camera,scene,renderer}){
  const V=(...args)=>new T.Vector3(...args), pi=Math.PI
  const ease=(t,a,b)=>T.MathUtils.smoothstep(t,a,b)
  const pulse=(t,a,b,c,d)=>ease(t,a,b)*(1-ease(t,c,d))
  let shot={},focus=5
  function attach(parent,name,x,y){
    const pivot=new T.Group(), mesh=assemble([name])
    mesh.position.set(-x,-y,0)
    pivot.add(mesh);parent.add(pivot)
    return pivot
  }
  function rig(actor){
    const {root,body,legs}=actor
    const arms=actor.arms||(legs.length?[-1,1].map(s=>{
      const x=s*.304
      const upper=attach(body,'upper'+s+'_'+actor.id,x,1.39)
      const lower=attach(upper,'lower'+s+'_'+actor.id,x,1.125)
      const grip=attach(lower,'hand'+s+'_'+actor.id,x,.766)
      upper.position.set(x,1.39,0)
      lower.position.y=-.265
      grip.position.y=-.359
      return {upper,lower,grip}
    }):[])
    const fan=new T.Group(),hold=actor===hero?1:0
    fan.visible=false
    fan.scale.setScalar(1.17)
    if(arms.length)arms[hold].grip.add(fan)
    else {body.add(fan);fan.position.set(-.48,1.19,-.42);fan.rotation.y=1.95}
    const cards=Array.from({length:5},()=>{
      const card=assemble(['card'])
      fan.add(card)
      return card
    })
    const base=V()
    function hand(n){
      const count=Math.min(5,n)
      cards.forEach((card,i)=>{
        card.visible=i<count
        const f=i-(count-1)*.5
        card.position.set(f*.025,0,(i-2)*.016)
        card.rotation.z=-f*.285
      })
    }
    function arm(index,lift,bend,spread){
      const {upper,lower,grip}=arms[index]
      upper.rotation.set(-lift,0,spread+(arms[index].roll||0),'ZXY')
      lower.rotation.x=-bend
      grip.rotation.set(lift+bend,-(actor===hero?1:-1)*.92,-spread,'XYZ')
    }
    function reset(){
      fan.visible=false
      for(const {upper,lower,grip} of arms){
        for(const part of [upper,lower,grip])part.rotation.set(0,0,0)
      }
      for(const leg of legs)leg.rotation.x=0
      body.rotation.set(0,0,0);body.position.set(0,0,0)
      root.position.copy(base)
      root.rotation.y=actor===hero?pi:0
    }
    function animate(time){
      const player=actor===hero, sign=player?-1:1, active=shot.player===player
      const t=shot.t||0,k=shot.kind
      const wind=active?pulse(t,.02,.24,.27,.47):0
      const cast=active?pulse(t,.25,.49,.59,.96):0
      const hit=active&&shot.attack?cast:0
      const reaction=active?'':shot.reaction
      const response=pulse(t,.51,.62,.68,.99)
      const guard=active&&k==='guard'?cast:reaction==='guard'?response:0
      const dodge=active&&k==='step'?cast:reaction==='dodge'?response:0
      const hurt=(reaction==='hurt'||(active&&shot.recoil))?response:0
      const counter=reaction==='counter'?pulse(t,.54,.71,.74,.99):0
      const swipe=['slash','moon','flame'].includes(k)?hit:0
      const lift=['heal','charge','scan'].includes(k)?cast:0
      const stride=(k==='thrust' ? 0.78:.53)*hit+.27*counter-.16*hurt-.1*wind
      root.position.copy(base)
      root.position.z+=sign*stride
      root.position.x+=.56*dodge-sign*.38*stride
      root.rotation.y=player?pi+.04:-.28
      const lean=.16*hit-.22*hurt-.11*wind+.13*guard
      body.rotation.set(lean,-sign*(.32*wind-.32*swipe-.16*cast),-.25*dodge)
      body.position.y=Math.sin(time*.0028+(player?0:2))*.007-.1*dodge-.048*hit
      body.position.z=-.83*lean
      body.position.x=-.21*dodge
      if(arms.length){
        arm(hold,.26+.1*guard,1.4+.16*wind+.12*guard,sign*(.17-.28*hit))
        arm(1-hold,.22+.67*wind+1.24*cast+.48*lift+counter,
          .68+.89*wind-.52*cast+.93*guard-.39*counter,sign*(.14+.63*wind-.84*swipe-.45*guard))
        const direction=new T.Quaternion().setFromEuler(new T.Euler(.13,player?1.32:1.81,sign*.08))
        fan.quaternion.copy(arms[hold].grip.getWorldQuaternion(new T.Quaternion()).invert().multiply(direction))
        legs[0].rotation.x=-.11-.42*hit+.18*dodge
        legs[1].rotation.x=.12+.35*hit-.18*dodge
      }
    }
    return {actor,arms,hold,fan,base,hand,reset,animate}
  }
  const A=rig(hero),B=rig(rival)
  // One shared physical card is passed from the fan to the casting hand.
  const played=assemble(['card'])
  const surface=document.createElement('canvas')
  surface.width=256;surface.height=384
  const ink=surface.getContext('2d'),art=new T.CanvasTexture(surface)
  art.encoding=T.sRGBEncoding
  const face=new T.Mesh(new T.PlaneGeometry(.134,.202),new T.MeshBasicMaterial({map:art}))
  face.position.set(0,.111,.01)
  played.add(face)
  function paint(){
    ink.fillStyle='#142b43';ink.fillRect(0,0,256,384)
    ink.strokeStyle=shot.color;ink.lineWidth=5;ink.strokeRect(9,9,238,366)
    ink.save();ink.translate(38,42);ink.scale(1.8,1.8);ink.lineWidth=4
    if(shot.icon)ink.stroke(new Path2D(shot.icon))
    ink.restore()
    ink.fillStyle='#ffdf99';ink.textAlign='center';ink.font='bold 47px SimSun'
    ink.fillText(shot.label,128,309,220)
    art.needsUpdate=true
  }
  const effects=new T.Group()
  scene.add(effects);effects.add(played)
  effects.visible=false
  function glow(geometry){
    const m=new T.Mesh(geometry,new T.MeshBasicMaterial({transparent:true,side:T.DoubleSide,depthWrite:false}))
    effects.add(m)
    return m
  }
  // Tapered, curved slash with a bright cutting edge. Local X follows the duel axis.
  function blade(width){
    const points=[],indices=[]
    for(let i=0;i<=32;i++){
      const u=i/32,h=Math.sin(pi*u)
      for(const side of [-1,1])points.push(u, .28*h+side*width*h, -.12*h)
      const j=2*i
      if(i)indices.push(j-2,j-1,j,j,j-1,j+1)
    }
    const g=new T.BufferGeometry()
    g.setAttribute('position',new T.Float32BufferAttribute(points,3))
    g.setIndex(indices)
    return glow(g)
  }
  const arc=blade(.105),edge=blade(.018)
  const riposte=blade(.065)
  const halo=glow(new T.RingGeometry(.955,1,48))
  const shield=glow(new T.CircleGeometry(1,6))
  const burst=Array.from({length:12},()=>glow(new T.OctahedronGeometry(1)))
  function tint(m,color,opacity){
    m.visible=opacity>.001
    m.material.color.set(color)
    m.material.opacity=opacity
  }
  function action(){
    const t=shot.t||0,k=shot.kind,who=shot.player?A:B,other=shot.player?B:A
    const sign=shot.player?-1:1
    const impact=(shot.attack||k==='scan')?other:who
    const aim=impact.actor.p.clone();aim.y=1.13
    if(shot.reaction==='dodge')aim.x=other.base.x
    const color=k==='flame'?'#ff8a39':k==='heal'?'#6bffc9':shot.color
    const release=ease(t,.37,.54)
    const origin=who.fan.getWorldPosition(V())
    const palm=who.arms[1-who.hold]?.grip.getWorldPosition(V())||origin.clone().add(V(0,.35,0))
    played.position.copy(origin).lerp(palm,ease(t,0,.25))
    played.position.add(V(-.065,.13*Math.sin(pi*ease(t,0,.25)),0))
    if(!shot.attack)played.position.y+=release*.33
    played.rotation.set(-.12,pi/2-pi*ease(t,.01,.21)+.22*sign*Math.sin(pi*t),.24*Math.sin(t*pi*3))
    played.scale.setScalar((1+.9*pulse(t,.03,.23,.32,.47))*(1-release))
    played.visible=t<.56
    const strike=pulse(t,.35,.48,.56,.76)
    const flash=pulse(t,.50,.57,.62,.93)
    const guarded=shot.guarded||k==='guard'
    const evaded=shot.reaction==='dodge'||k==='step'
    const contact=aim.clone()
    if(shot.attack)contact.z-=sign*.39
    const thrust=k==='thrust'
    const src=palm.clone().add(V(-.03,thrust?0:.06,0))
    const end=contact.clone().add(V(-.17,thrust?0:-.19,sign*.29))
    const trace=end.sub(src)
    for(const m of [arc,edge]){
      tint(m,m===arc?color:'#fff9dd',shot.attack?strike*(m===arc ? 0.74:1):0)
      m.position.copy(src)
      m.quaternion.setFromUnitVectors(V(1,0,0),trace.clone().normalize())
      m.scale.set(trace.length()*ease(t,.35,.52),thrust ? 0.18:1,1)
    }
    const backlash=shot.recoil?pulse(t,.57,.69,.75,.91):0
    tint(riposte,'#ffbc67',backlash)
    if(backlash){
      riposte.position.copy(contact)
      const away=who.actor.p.clone().add(V(-.1,1.19,0)).sub(contact)
      riposte.quaternion.setFromUnitVectors(V(1,0,0),away.clone().normalize())
      riposte.scale.set(away.length()*ease(t,.57,.71),-.7,1)
    }
    tint(shield,'#63d9ff',guarded?flash*.51:0)
    shield.position.copy(contact);shield.position.x-=.26
    shield.rotation.set(0,-pi/2+sign*.47,pi/6);shield.scale.setScalar(.59*flash)
    tint(halo,evaded?'#affff7':color,(!shot.attack||evaded||guarded)?flash*.95:0)
    halo.position.copy(contact)
    halo.rotation.set(pi/2,0,0)
    if(guarded||k==='scan')halo.rotation.set(0,-pi/2,0)
    else halo.position.y=evaded ? 0.1:.15+ease(t,.45,.95)*1.48
    halo.scale.setScalar(.26+.43*ease(t,.42,.8))
    burst.forEach((m,i)=>{
      const a=i*2.4,r=(.22+.58*ease(t,.49,.89))*(1-i%3*.19)
      tint(m,i%3?color:'#ffefbe',flash)
      m.position.copy(contact).add(V(-.24,Math.sin(a)*r,Math.cos(a)*r))
      m.rotation.x=pi/2-a
      m.scale.set(.016,(k==='thrust' ? 0.24:.12)*flash,.021)
    })
  }
  const lens=createDepthLens(T,renderer,scene,camera)
  function update(time){
    A.animate(time);B.animate(time)
    const t=shot.t||0, push=pulse(t,0,.29,.6,1), pan=shot.player?1:-1
    const travel=pan*push*(.43-(shot.attack ? 0.82:.32)*ease(t,.27,.63))
    const mid=A.base.clone().lerp(B.base,.5)
    const distance=Math.max(5.36,8.5/camera.aspect)
    camera.position.set(mid.x-distance+.69*push,1.63-.24*push,mid.z-1.02+travel*.42)
    camera.lookAt(mid.x,.91+.18*push,mid.z-1.02+travel)
    focus=distance-.69*push-.93*travel*2
    effects.visible=!!shot.kind
    if(effects.visible)action()
  }
  function pose(event){
    const reveal=event.kind&&(event.label!==shot.label||event.t===0)
    shot=event
    if(reveal)paint()
    A.hand(event.hands[0]);B.hand(event.hands[1])
  }
  return {update,pose,render(){lens.draw(focus)},
    start(){
      A.base.copy(hero.p);B.base.copy(rival.p)
      A.base.x-=.82;B.base.x+=.82
      A.fan.visible=B.fan.visible=true
      pose({hands:[0,0]})
    },
    stop(){
      A.base.x+=.82;B.base.x-=.82
      A.reset();B.reset();effects.visible=false;shot={}
      lens.release()
    }}
}
// Keep the HTML interface sharp. Only the camera colour buffer is sampled.
function createDepthLens(T,renderer,scene,camera){
  const enabled=renderer.capabilities.isWebGL2||renderer.extensions.has('WEBGL_depth_texture')
  const size=new T.Vector2(),quad=new T.Scene(),eye=new T.OrthographicCamera(-1,1,1,-1,0,1)
  let buffer
  const uniforms={image:{value:null},depthMap:{value:null},pixel:{value:new T.Vector2()},
    focus:{value:5},nearPlane:{value:camera.near},farPlane:{value:camera.far}}
  quad.add(new T.Mesh(new T.PlaneGeometry(2,2),new T.ShaderMaterial({
    uniforms,
    vertexShader:`varying vec2 coord;
      void main(){coord=uv;gl_Position=vec4(position.xy,0.,1.);}`,
    fragmentShader:`varying vec2 coord;
      uniform sampler2D image,depthMap;
      uniform vec2 pixel;
      uniform float focus,nearPlane,farPlane;
      void main(){
        float d=texture2D(depthMap,coord).x;
        float z=nearPlane*farPlane/(farPlane-d*(farPlane-nearPlane));
        float radius=smoothstep(.15,.8,abs(1.-focus/z))*3.5;
        vec3 rgb=texture2D(image,coord).rgb;
        if(radius>.08){
          for(int i=1;i<=12;i++){
            float n=float(i),a=n*2.4;
            rgb+=texture2D(image,coord+pixel*radius*sqrt(n/12.)*vec2(cos(a),sin(a))).rgb;
          }
          rgb/=13.;
        }
        gl_FragColor=vec4(rgb,1.);
        #include <encodings_fragment>
      }`
  })))
  function release(){
    if(buffer)buffer.dispose()
    buffer=null
    uniforms.image.value=uniforms.depthMap.value=null
  }
  function draw(focus){
    if(!enabled)return renderer.render(scene,camera)
    renderer.getDrawingBufferSize(size)
    if(size.x>1920)size.multiplyScalar(1920/size.x).floor()
    if(!buffer||buffer.width!==size.x||buffer.height!==size.y){
      release()
      buffer=new T.WebGLRenderTarget(size.x,size.y)
      if(renderer.capabilities.isWebGL2)buffer.samples=2
      buffer.depthTexture=new T.DepthTexture(size.x,size.y)
      uniforms.image.value=buffer.texture
      uniforms.depthMap.value=buffer.depthTexture
      uniforms.pixel.value.set(1/size.x,1/size.y)
    }
    uniforms.focus.value=focus
    renderer.setRenderTarget(buffer)
    renderer.render(scene,camera)
    renderer.setRenderTarget(null)
    renderer.render(quad,eye)
  }
  return {release,draw}
}


