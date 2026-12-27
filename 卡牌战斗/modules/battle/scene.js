// Only counts and revealed cards leave the table. The same clock drives
// clip progress, pause, speed changes and the single authoritative hit.
const clips={
  schoolFire:'flame',schoolBolt:'thrust',schoolFrost:'moon',schoolLight:'moon',
  slash:'slash',quickThrust:'thrust',chainSlash:'slash',feint:'thrust',
  flameBlade:'flame',moonBreak:'moon',corona:'flame',charge:'charge',
  holyHeal:'heal',insight:'scan',guard:'guard',riposte:'guard',
  thornNet:'trap',sidestep:'step',windStep:'step',shadowStep:'step'
}
let remaining
function showHands(){
  remaining=[P.hand.length,E.hand.length]
  battleModule.pose({hands:remaining})
}
async function tableAction(unit,card,wait,resolve){
  if(!unit.me){
    enemyHand.take(card).remove()
    seen.add(name(card))
    stage(unit.n+' · '+name(card),'对方行动')
  }
  const opponent=unit.me?E:P, info=definition(card)
  remaining[unit.me?0:1]--
  const shot={player:unit.me,hands:remaining,kind:clips[card.fn]||(atk(card)?'slash':'charge'),
    color:info.aura||'#ffe197',icon:paths[info.icon],label:info.name,attack:atk(card)}
  const length=resolve?(shot.attack?1120:920):680
  const send=t=>battleModule.pose({...shot,t})
  if(!await wait(length*.52,k=>send(.52*k)))return false
  if(resolve){
    const before=opponent.hp,own=unit.hp
    opponent.reaction=null
    opponent.guarded=false
    resolve()
    shot.reaction=opponent.reaction||(opponent.hp<before?'hurt':'')
    shot.recoil=unit.hp<own
    shot.guarded=opponent.guarded
  }
  if(!await wait(length*.48,k=>send(.52+.48*k)))return false
  battleModule.pose({hands:remaining})
  return true
}