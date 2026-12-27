// The row contains backs only. Use instance identity so duplicates leave the correct slot.
const enemyHand=(()=>{
  const row=document.createElement('div')
  row.id='enemy-hand'
  $('game').insertBefore(row,$('stage'))
  const slots=new Map()
  function back(){
    const el=document.createElement('div')
    el.className='moon-back'
    el.innerHTML=`<svg viewBox="0 0 146 225" width="146" height="225" fill="none" stroke="#f3cb82">
    <rect x="6" y="6" width="134" height="213" rx="7" stroke-width="3"/>
    <path d="M14 36L36 14H110L132 36V189L110 211H36L14 189Z" stroke-width="2"/>
    <path d="M73 20L126 112.5 73 205 20 112.5Z M20 43L126 182 M126 43L20 182" opacity=".6"/>
    <g transform="translate(73 112.5)">
      <circle r="49" fill="#16263b" stroke-width="3"/><circle r="43"/>
      ${seq(12,i=>'<path transform="rotate('+i*30+')" d="M0 -40L3 -33 0 -26 -3 -33Z" fill="#dab474"/>')}
      <path d="M0 -34L7 -7 27 0 7 7 0 34 -7 7 -27 0 -7 -7Z" fill="#ffe5ad"/>
      <path d="M0 -17L5 0 0 17 -5 0Z" fill="#622936"/>
    </g>
    ${seq(2,i=>'<path transform="rotate('+i*180+' 73 112.5)" d="M20 21L36 21 20 37Z M126 21L110 21 126 37Z M73 33L81 49 73 65 65 49Z" fill="#ecc579"/>')}
    </svg>`
    return el
  }
  function fan(){
    let i=0
    const n=slots.size,step=Math.min(43,280/Math.max(1,n-1))
    row.setAttribute('aria-label','敌方手牌 '+n+' 张')
    for(const el of slots.values()){
      const x=(i++-(n-1)/2)*step
      el.style.transform='translate('+x+'px,'+x*x*.001+'px) rotate('+x*.114+'deg) scale(.365)'
    }
  }
  function deal(){
    const current=[...slots.keys()]
    if(current.length===E.hand.length && E.hand.every((c,i)=>c===current[i]))return
    row.replaceChildren();slots.clear()
    for(const c of E.hand){const el=back();row.append(el);slots.set(c,el)}
    fan()
  }
  function take(c){
    const el=slots.get(c)
    if(!el)throw Error('Missing enemy card instance')
    slots.delete(c);fan()
    return el
  }
  return {deal,take}
})()

