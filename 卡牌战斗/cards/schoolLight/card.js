CardBook.register({
  name:'辉光术', description:'造成魔法伤害<br>下回合获得行动点', icon:4, quality:2,
  aura:'#ffde72', damageType:'magic', ai:32, deriveFrom:['攻','蓄','察']
}, function schoolLight(use) {
  use('attack', 100)
  use('nextAP', 1)
})
