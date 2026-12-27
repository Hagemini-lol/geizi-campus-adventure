CardBook.register(
  {
    name: '踏风',
    icon: 4,
    quality: 2,
    aura: '#74d7ff',
    description: '闪避成功时<br>下次攻击力提升',
    ai: 16,
    deriveFrom: ['防', '受阻'],
  },
  function windStep(use) {
    use('dodge', 50)
    use('dodgePower', 6)
  },
)
