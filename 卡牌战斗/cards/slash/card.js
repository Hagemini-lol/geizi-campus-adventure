CardBook.register(
  {
    name: '斩击',
    icon: 0,
    quality: 0,
    aura: '#95eaff',
    description: '造成物理伤害',
    ai: 20,
    deriveFrom: ['攻'],
  },
  function slash(use) {
    use('attack', 60)
  },
)
