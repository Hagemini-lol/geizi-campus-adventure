CardBook.register({
  name:'引火术', description:'造成大量魔法伤害', icon:7, quality:2,
  aura:'#ff824c', damageType:'magic', ai:32, deriveFrom:['攻','蓄','察']
}, function schoolFire(use) {
  use('attack', 145)
})
