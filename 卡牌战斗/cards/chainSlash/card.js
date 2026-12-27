CardBook.register(
  {
    name: '连斩',
    icon: 0,
    quality: 2,
    aura: '#77d8ff',
    description: '连携增伤 · 继承效果<br>消耗额外行动点',
    ai: 24,
    deriveFrom: ['攻'],
  },
  function chainSlash(use) {
    use('combo', 60)
    use('extraCost', 1)
    use('attack', 80)
  },
)
