CardBook.register(
  {
    name: '迅刺',
    icon: 0,
    quality: 1,
    aura: '#abffcd',
    description: '先攻 · 穿甲<br>造成少量物理伤害',
    ai: 18,
    deriveFrom: ['攻', '受阻', '察'],
  },
  function quickThrust(use) {
    use('initiative', 1000)
    use('pierce', 30)
    use('attack', 50)
  },
)
