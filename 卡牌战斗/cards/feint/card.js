CardBook.register(
  {
    name: '佯攻',
    icon: 5,
    quality: 2,
    aura: '#fba4dc',
    description: '造成少量物理伤害<br>遇格挡翻面强攻',
    group: '翻面',
    ai: 22,
    deriveFrom: ['受阻', '察'],
  },
  function feint(use) {
    use('flipOnBlock', 130)
    use('attack', 45)
  },
)
