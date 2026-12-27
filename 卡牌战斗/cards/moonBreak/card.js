CardBook.register(
  {
    name: '断月',
    icon: 0,
    quality: 4,
    aura: '#ffdc65',
    description: '造成大量物理伤害<br>下回合获得行动点',
    ai: 38,
    deriveFrom: ['攻', '防', '受阻', '察', '蓄'],
  },
  function moonBreak(use) {
    use('attack', 150)
    use('nextAP', 1)
  },
)
