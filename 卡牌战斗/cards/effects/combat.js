// 所有攻击倍率、格挡、穿甲和闪避输入均为百分数。结算中不提前取整。
const dodgeLimit = 85
function dodgeChance(rates) {
  const miss = rates.reduce((p, rate) => p * (1 - rate / 100), 1)
  return Math.min(dodgeLimit / 100, 1 - miss)
}
function damageValue(u, v, multiplier, type, power = 0, block = 0, pierce = 0) {
  const attack = Math.max(0, u.attack + power)
  const resist = type === 'magic' ? v.magicResist : v.defense
  const remaining = 1 - Math.min(100, u.penetration + pierce) / 100
  const raw = attack * multiplier / (100 + resist * remaining)
  return Math.round(raw * (1 - block * remaining / 100))
}

function hit(u, v, c, multiplier, messages, flip, extra = 0, inheritedPower = 0, pierce = 0) {
  const strike = { block: 0 }
  const power = inheritedPower + u.power
  u.power = 0
  function respond(window) {
    const i = v.rx.findIndex(z => definition(z).response === window)
    if (i < 0) return false
    const z = v.rx.splice(i, 1)[0]
    messages.push(v.n + '·' + name(z))
    CardBook.invoke(z.fn, { u: v, v: u, c: z, m: messages, strike, window })
    if (window !== 'dodge') record(v, z, 23, '防')
    return true
  }

  // 同一次来袭只掷一次闪避。成功后保留陷阱、格挡和反击。
  const dodges = v.rx.filter(z => definition(z).response === 'dodge')
  if (dodges.length) {
    strike.rates = []
    strike.onDodge = []
    for (const z of dodges) respond('dodge')
    const avoided = Math.random() < dodgeChance(strike.rates)
    messages.push(avoided ? '闪避成功' : '闪避失败')
    record(v, dodges[0], avoided ? 23 : 4, '防')
    if (avoided) {
      v.reaction='dodge'
      for (const reward of strike.onDodge) reward()
      record(u, c, 4, '受阻')
      return false
    }
  }
  if (respond('before') && u.hp <= 0) return false
  let blocked = respond('guard')
  if (blocked && flip) {
    multiplier = flip
    blocked = false
    messages.push(name(c) + '翻面！')
  }
  if (blocked) {v.guarded=true;v.reaction='guard'}
  let damage = damageValue(u, v, multiplier + extra, definition(c).damageType,
    power, blocked ? strike.block : 0, pierce)
  if (damage > 0 && Math.random() < Math.max(0, (u.adv - 20) / 80)) {
    damage *= 2
    u.bonus += 3
    messages.push('弱点击破！下回合 +3 AP')
  }
  v.hp -= damage
  messages.push('伤害 ' + damage)
  record(u, c, damage ? Math.min(32, 12 + damage) : 4, blocked ? '受阻' : '攻')
  if (damage && v.hp > 0 && respond('after')) v.reaction='counter'
  return true
}
