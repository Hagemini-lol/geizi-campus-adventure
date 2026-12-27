CardBook.register({
  name:'落雷术', description:'先攻 · 穿甲<br>造成魔法伤害', icon:4, quality:2,
  aura:'#b4a3ff', damageType:'magic', ai:32, deriveFrom:['攻','蓄','察']
}, function schoolBolt(use) {
  use('initiative', 1000)
  use('pierce', 45)
  use('attack', 119)
})
