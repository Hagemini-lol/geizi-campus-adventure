CardBook.register(
  {
    name: '格挡',
    icon: 1,
    quality: 1,
    aura: '#8ee7ff',
    description: '格挡来袭攻击<br>大幅减免伤害',
    ai: 15,
    deriveFrom: ['防'],
  },
  function guard(use) {
    use('block', 70)
  },
)
