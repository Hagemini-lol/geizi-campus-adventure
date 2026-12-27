function cardDetails(card) {
  const data = definition(card)
  const queue = line(selected)
  const index = queue.indexOf(card)
  const previous = queue[index - 1]
  const spent = cardCost(card, previous)
  const rows = describeEffects(data)
  if (card.temp) rows.push('派生牌仅本回合有效。')
  if (spent > 1) {
    let start = index
    while (start > 0 && cardCost(queue[start], queue[start - 1]) > 1) start--
    const inherited = queue.slice(start, index)
    rows.push('当前连携来源　' + inherited.map(name).join(' → '))
    for (const source of inherited) {
      const effects = { ...definition(source).effects }
      for (const key of ['attack', 'combo', 'extraCost']) delete effects[key]
      rows.push(...describeEffects({ effects }).map(text => name(source) + ' · ' + text))
    }
  }
  if (data.effects.dodge) {
    const chance = dodgeChance(selected.map(c => definition(c).effects.dodge || 0)) * 100
    rows.push('当前合并闪避率　' + Number(chance.toFixed(2)) + '%')
  }
  if (data.effects.attack || data.effects.reflect || data.effects.counter) {
    rows.push('基础攻击力 ' + P.attack + '，当前聚势修正 ' + P.power + '，自身穿甲 ' + P.penetration + '%。')
    rows.push('伤害 = 攻击力 × 倍率 × 100 ÷（100 + 有效抗性），再判定格挡和暴击。')
  }
  const category = react(card) ? '响应' : '主动'
  return { title: data.name, subtitle: category + '　·　当前消耗 ' + spent + ' AP', rows }
}
