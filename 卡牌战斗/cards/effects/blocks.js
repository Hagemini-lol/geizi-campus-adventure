// 每个效果接收同一张牌的结算上下文和配置值。响应只在所属窗口执行。
const cardEffects = {
  initiative(x, n) {
    x.priority += n
  },
  extraCost(x, n) {
    if (x.chained) x.cost += n
  },
  combo(x, n) {
    if (x.chained) {
      x.extra += n
      x.m.push('连携')
    }
  },
  flipOnBlock(x, n) {
    x.flip = n
  },
  attack(x, n) {
    x.landed = hit(x.u, x.v, x.c, n, x.m, x.flip, x.extra, x.link?.power, x.pierce)
  },
  nextAP({ u, m }, n) {
    u.bonus += n
    m.push('下回合 +' + n + ' AP')
  },
  power({ u, c, m }, n) {
    u.power += n
    m.push('下次攻击 +' + n)
    record(u, c, 12, '蓄')
  },
  weaken({ v, m, landed }, n) {
    if (landed === false) return
    v.power -= n
    m.push('对方下次攻击 -' + n)
  },
  inspect({ u, v, c, m }, n) {
    const found = battleIntel.reveal(u, v, n)
    if (u.me) found.forEach(item => seen.add(item.name))
    const names = found.map(item => item.name).join('、')
    m.push(names ? '探明 ' + names : '无更多可探查情报')
    record(u, c, found.length ? 18 : 6, '察')
  },
  heal({ u, c, m }, n) {
    const gain = Math.min(n, u.max - u.hp)
    u.hp += gain
    m.push('恢复 ' + gain)
    record(u, c, gain, '防')
  },
  pierce(x, n) {
    x.pierce = (x.pierce || 0) + n
  },
  reflect({ u, v, m }, n) {
    const damage = damageValue(u, v, n, 'physical')
    v.hp -= damage
    m.push('反伤 ' + damage)
  },
  block({ strike }, n) {
    strike.block = n
  },
  dodge({ strike }, n) {
    strike.rates.push(n)
  },
  dodgePower(x, n) {
    x.strike.onDodge.push(() => {
      x.u.power += n
      x.m.push('下次攻击 +' + n)
    })
  },
  dodgeAP(x, n) {
    x.strike.onDodge.push(() => cardEffects.nextAP(x, n))
  },
  counter({ u, v, m }, n) {
    const damage = damageValue(u, v, n, 'physical')
    v.hp -= damage
    m.push('反击 ' + damage)
  },
}
const effectWindows = {
  reflect: 'before',
  block: 'guard',
  dodge: 'dodge',
  dodgeAP: 'dodge',
  dodgePower: 'dodge',
  counter: 'after',
  initiative: 'priority',
  extraCost: 'cost',
}
