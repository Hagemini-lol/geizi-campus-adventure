CardBook.register({
  name:'凝霜术', description:'造成魔法伤害<br>削弱下次攻击', icon:1, quality:2,
  aura:'#8bdfff', damageType:'magic', ai:32, deriveFrom:['攻','蓄','察']
}, function schoolFrost(use) {
  use('attack', 112)
  use('weaken', 8)
})
