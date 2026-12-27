CardBook.register(
  {
    name: '灼刃',
    icon: 7,
    quality: 3,
    aura: '#ff914d',
    description: '造成魔法伤害',
    damageType: 'magic',
    ai: 28,
    deriveFrom: ['攻', '防', '蓄'],
  },
  function flameBlade(use) {
    use('attack', 100)
  },
)
