CardBook.register(
  {
    name: '棘网',
    icon: 3,
    quality: 1,
    aura: '#77ffb3',
    description: '遭袭时布下棘刺<br>先行反伤',
    group: '陷阱',
    ai: 15,
    deriveFrom: ['防', '察'],
  },
  function thornNet(use) {
    use('reflect', 70)
  },
)
