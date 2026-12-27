CardBook.register(
  {
    name: '聚势',
    icon: 4,
    quality: 2,
    aura: '#ffd470',
    description: '蓄势待发<br>下次攻击力提升',
    ai: 13,
    deriveFrom: ['受阻', '蓄'],
  },
  function charge(use) {
    use('power', 14)
  },
)
