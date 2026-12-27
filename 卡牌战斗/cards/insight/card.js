CardBook.register(
  {
    name: '窥心',
    icon: 2,
    quality: 2,
    aura: '#b1a3ff',
    description: '探明装备或技能<br>下回合获得行动点',
    ai: 8,
    deriveFrom: ['察'],
  },
  function insight(use) {
    use('inspect', 1)
    use('nextAP', 1)
  },
)
