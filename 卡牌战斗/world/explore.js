const ui=id=>document.getElementById(id)

const keys=new Set(),canvas=document.querySelector('canvas')
let world,last=0,busy=false,status='',until=0
function active(){return world&&!busy&&ui('cover').hidden&&ui('map').hidden}
ui('start').onclick=()=>{
  try{
    if(!world)world=createCampus(canvas)
    ui('cover').hidden=true
  }catch(error){ui('start').textContent='无法启动 3D · '+error.message;throw error}
}
const distance=()=>world.hero.p.distanceTo(world.rival.p)
function notice(msg){status=msg;until=performance.now()+3700}
async function duel(){
  if(!active()||distance()>4.5)return
  busy=true
  keys.clear()
  ui('hud').hidden=true
  world.fight(true)
  try{
    const result=await Moonkeep.battle({
      id:'south-gate',location:{id:'campus'},player:{id:'zhao_mugei',name:'赵慕gei',attack:26,maxHp:136},
      enemy:{id:'lao_li',name:'老李',attack:17,maxHp:95,ap:2}
    })
    notice(({victory:'切磋获胜',surrender:'已认输',defeat:'切磋失利',draw:'平局'})[result.outcome]+' · '+result.turns+' 回合')
  }catch(e){notice(e.message);console.error(e)}
  finally{world.fight(false);ui('hud').hidden=false;busy=false;window.focus()}
}
ui('prompt').onclick=duel
ui('map').onclick=()=>ui('map').hidden=true
addEventListener('keydown',e=>{
  if(busy||e.repeat||!world||!ui('cover').hidden)return
  if(e.code==='KeyM'||(!ui('map').hidden&&e.code==='Escape')){
    keys.clear();ui('map').hidden=!ui('map').hidden;return
  }
  if(!active())return
  keys.add(e.code)
  if(e.code==='KeyE')duel()
  if(e.code==='KeyR')world.hero.p.set(188,.015,340)
  if(e.code==='Escape'){keys.clear();ui('cover').hidden=false}
})
addEventListener('keyup',e=>keys.delete(e.code))
addEventListener('blur',()=>keys.clear())
canvas.onpointerdown=e=>canvas.setPointerCapture(e.pointerId)
canvas.onpointermove=e=>{if(active()&&e.buttons)world.orbit(.006*e.movementX,.004*e.movementY)}
canvas.onwheel=e=>{if(active())world.zoomBy(e.deltaY*.004)}
function loop(now){
  requestAnimationFrame(loop)
  const dt=Math.min(.05,(now-last)/1000)
  last=now
  if(active()){
    world.walk(keys.has('KeyD')-keys.has('KeyA'),keys.has('KeyS')-keys.has('KeyW'),dt,keys.has('ShiftLeft')||keys.has('ShiftRight'))
    const {x,z}=world.hero.p
    const area=campusModel.areas.find(([, [a,b,w,h]])=>x>=a&&x<a+w&&z>=b&&z<b+h)
    ui('place').textContent=area?.[0]||'校园'
    ui('prompt').hidden=distance()>4.5
    ui('hint').textContent=now<until?status:'老李　'+Math.round(distance())+' m'
  }
  if(active()||busy)world.draw(now)
}
requestAnimationFrame(loop)
