CardBook.register(
  {
    name: '日冕',
    icon: 7,
    quality: 5,
    aura: '#ff583a',
    description: '造成大量魔法伤害<br>下回合获得更多行动点',
    damageType: 'magic',
    ai: 52,
    deriveFrom: ['攻', '受阻', '蓄'],
  },
  function corona(use) {
    use('attack', 220)
    use('nextAP', 2)
  },
)
