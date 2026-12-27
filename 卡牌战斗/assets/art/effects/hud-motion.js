// Keep counter and bar nodes alive between redraws. A new player means a fresh match.
const hudMotion=(()=>{
  let owner
  function counter(slot,value){
    const text=String(value),old=slot.getAttribute('aria-label')
    if(old===text)return
    slot.setAttribute('aria-label',text)
    const columns=[]
    const count=Math.max(text.length,old?.length||0)
    for(let i=count-1;i>=0;i--){
      const prev=old?.at(-i-1),next=text.at(-i-1)
      if(old==null||prev===next){
        columns.push(moonGlyph(next))
        continue
      }
      const digit=document.createElement('flip-digit')
      digit.setAttribute('aria-hidden','true')
      digit.style.setProperty('--duration',Math.max(125,335/speed)+'ms')
      digit.style.setProperty('--lag',Math.min(i,3)*22/Math.max(1,speed)+'ms')
      // The top half folds away, then the new bottom half unfolds over the old one.
      for(const [kind,n] of [['new-top',next],['old-bottom',prev],['fold',prev],['unfold',next]]){
        const face=document.createElement('flip-face')
        face.className=kind
        if(n)face.append(moonGlyph(n))
        digit.append(face)
      }
      digit.lastChild.addEventListener('animationend',()=>{
        if(next)digit.replaceWith(moonGlyph(next))
        else digit.remove()
      },{once:true})
      columns.push(digit)
    }
    slot.replaceChildren(...columns)
  }
  function build(u){
    const host=$(u.me?'ps':'es')
    host.innerHTML=u.n+' <span>Lv. '+u.lv+'</span>'+
      '<div class="bar"><i></i><b>HP <moon-type class="life"></moon-type> / '+u.max+'</b></div>'+
      '<span class="power">✦ 聚势 <moon-type class="power-count"></moon-type></span>'+
      (u.me || !u.equipment?.length ? '' : '<div class="equip">'+u.equipment.map(item=>'<i>'+item+'</i>').join('')+'</div>')
  }
  function health(u){
    const host=$(u.me?'ps':'es'),bar=host.querySelector('.bar')
    const hp=Math.max(0,u.hp),old=Number(bar.dataset.hp)
    if(hp!==old){
      bar.dataset.hp=hp
      bar.querySelector('i').style.width=100*hp/u.max+'%'
      const life=bar.querySelector('.life')
      counter(life,hp)
      if(hp<old){
        const loss=document.createElement('div')
        loss.className='hp-loss'
        loss.style.left=100*hp/u.max+'%'
        loss.style.width=100*(old-hp)/u.max+'%'
        loss.style.animationDuration=Math.max(345,1030/speed)+'ms'
        loss.addEventListener('animationend',()=>loss.remove(),{once:true})
        bar.insertBefore(loss,bar.querySelector('i'))
        life.style.setProperty('--hurt-time',Math.max(210,530/speed)+'ms')
        life.classList.remove('hurt')
        void life.offsetWidth
        life.classList.add('hurt')
        life.onanimationend=e=>{if(e.target===life)life.classList.remove('hurt')}
      }else{
        bar.querySelectorAll('.hp-loss').forEach(el=>el.remove())
        life.classList.remove('hurt')
      }
    }
    const power=host.querySelector('.power')
    power.hidden=!u.power
    const count=power.querySelector('.power-count')
    if(u.power)counter(count,u.power)
    else if(count.hasAttribute('aria-label')){
      count.removeAttribute('aria-label')
      count.replaceChildren()
    }
  }
  function update(){
    if(owner!==P){
      owner=P
      build(E);build(P)
      $('round').innerHTML='第 <b><moon-type></moon-type></b> 回合'
      $('ap').innerHTML='<small>行动点</small><br><b><moon-type></moon-type></b> AP<br><span class="gold">◆</span> 牌堆 <moon-type id="deck-count"></moon-type><br>手牌 <moon-type id="hand-count"></moon-type> 张<br>派生 <moon-type id="derived-count"></moon-type> 张'
    }
    health(E);health(P)
    counter($('ap').querySelector('b moon-type'),P.ap-cost(selected))
    counter($('deck-count'),P.deck.length)
    counter($('hand-count'),P.hand.length)
    counter($('derived-count'),P.hand.filter(c=>c.temp).length)
    counter($('round').querySelector('b moon-type'),turn)
  }
  return {update}
})()


