CardBook.register(
  {
    name: '侧步',
    icon: 5,
    quality: 1,
    aura: '#76e3ba',
    description: '轻巧闪避<br>有机会避开攻击',
    ai: 13,
    deriveFrom: ['防', '受阻'],
  },
  function sidestep(use) {
    use('dodge', 35)
  },
)
