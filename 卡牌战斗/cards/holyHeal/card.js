CardBook.register(
  {
    name: '圣愈',
    icon: 6,
    quality: 1,
    aura: '#60ffdb',
    description: '恢复一定生命',
    ai: 24,
    deriveFrom: ['防'],
  },
  function holyHeal(use) {
    use('heal', 19)
  },
)
