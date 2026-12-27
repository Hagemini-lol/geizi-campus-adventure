// All values from one action share a timeline, even across opposing portraits.
const combatNumbers=(()=>{
  const layer=document.createElement('div')
  layer.id='combat-numbers'
  layer.setAttribute('aria-live','polite')
  $('game').append(layer)
  function pop(unit,kind,text,delay=0){
    const el=document.createElement('div')
    el.className='floating-values '+(unit.me?'player':'enemy')
    const line=document.createElement('div')
    line.className=kind
    line.textContent=text
    el.append(line)
    const lane=Array.from(layer.children).filter(x=>x.className===el.className).length
    el.style.marginTop=lane*53+'px'
    el.style.animationDelay=delay/Math.min(speed,3)+'ms'
    el.style.animationDuration=Math.max(350,970/speed)+'ms'
    el.addEventListener('animationend',()=>el.remove(),{once:true})
    layer.append(el)
  }
  function show(unit,hp,ap,sp=0,offset=0){
    let delay=offset
    if(hp){
      pop(unit,hp<0?'damage':'healing',(hp>0?'+':'')+hp+' HP',delay)
      delay+=235
    }
    if(ap>0){
      pop(unit,'reward','+'+ap+' AP',delay)
      delay+=235
    }
    if(sp>0)pop(unit,'sp-gain','+'+sp+' SP',delay)
    return delay
  }
  function capture(){
    const snapshots=[P,E].map(u=>[u,u.hp,u.bonus,u.power])
    return ()=>{
      const changes=snapshots.map(([u,hp,bonus,power])=>({
        u,hp:Math.max(0,u.hp)-Math.max(0,hp),ap:u.bonus-bonus,sp:u.power-power
      }))
      let delay=0
      for(const c of changes)if(c.hp)delay=show(c.u,c.hp,0,0,delay)
      for(const c of changes)if(c.ap>0||c.sp>0)delay=show(c.u,0,c.ap,c.sp,delay)
    }
  }
  return {capture,show,clear:()=>layer.replaceChildren()}
})()
