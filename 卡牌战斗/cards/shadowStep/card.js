CardBook.register(
  {
    name: '幻影步',
    icon: 2,
    quality: 3,
    aura: '#d5a6ff',
    description: '更易闪避来袭攻击<br>成功后获得行动点',
    ai: 19,
    deriveFrom: ['防', '受阻'],
  },
  function shadowStep(use) {
    use('dodge', 65)
    use('dodgeAP', 1)
  },
)
