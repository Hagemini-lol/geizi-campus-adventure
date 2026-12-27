// 只继承同一行动队列里紧邻的攻击。响应牌在生成队列时已分离。
const attackChain = (() => {
  function source(actor, index) {
    const previous = actor.q[index - 1]
    const current = actor.q[index]
    if (!previous || !current || actor.lastStrike?.card !== previous) return null
    return cardCost(current, previous) > 1 ? actor.lastStrike : null
  }

  function priority(actor, index) {
    const card = actor.q[index]
    if (!card) return 0
    const inherited = source(actor, index)?.priority ?? 0
    return CardBook.invoke(card.fn, { window: 'priority', priority: actor.lv + inherited }).priority
  }

  // 保留附加效果相对攻击的执行顺序，不复制基础伤害、行动费用或连携入口。
  function snapshot(card, link, power) {
    const before = [...(link?.before ?? [])]
    const after = []
    let phase = before
    for (const [block, value] of Object.entries(definition(card).effects)) {
      if (block === 'attack') phase = after
      else if (block !== 'combo' && !effectWindows[block]) phase.push([block, value])
    }
    if (link) after.push(...link.after)
    const priority = CardBook.invoke(card.fn, { window: 'priority', priority: link?.priority ?? 0 }).priority
    return { card, before, after, priority, power: (link?.power ?? 0) + power }
  }

  function resolve(u, v, c, index, m) {
    const link = source(u, index)
    const strike = atk(c) ? snapshot(c, link, u.power) : null
    const context = { u, v, c, m, extra: 0, chained: chained(u.q[index - 1]), link }
    if (link) {
      m.push('继承「' + name(link.card) + '」')
      for (const [block, value] of link.before) cardEffects[block](context, value)
    }
    CardBook.invoke(c.fn, context)
    if (link) {
      for (const [block, value] of link.after) cardEffects[block](context, value)
    }
    u.lastStrike = strike
  }

  return { priority, resolve }
})()
