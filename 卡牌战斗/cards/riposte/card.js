CardBook.register(
  {
    name: '回锋',
    icon: 5,
    quality: 3,
    aura: '#ce99ff',
    description: '受伤后立即反击',
    ai: 15,
    deriveFrom: ['防'],
  },
  function riposte(use) {
    use('counter', 80)
  },
)
