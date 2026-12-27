// 情报仅属于当前战斗。场景提供装备和技能说明，未设置技能时按已掌握的行动牌推导。
const battleIntel = (() => {
  function configure(actor, input) {
    const equipment = input.equipment ?? []
    const skills = input.skills
    if (!Array.isArray(equipment) || (skills !== undefined && !Array.isArray(skills))) {
      throw Error('装备和技能应为列表')
    }
    actor.equipment = []
    actor.intel = []
    function add(kind, item) {
      const gear = kind === '装备'
      const { name, effect, icon: glyph = gear ? 1 : 4 } =
        typeof item === 'string' && gear ? { name: item } : item ?? {}
      if (typeof name !== 'string' || !name.trim() || name.length > 40 || /[<>&]/.test(name)) {
        throw Error(kind + '名称无效')
      }
      if (gear) actor.equipment.push(name)
      // 仅提供名称的装备可见，但没有可供探查的效果。
      if (gear && effect === undefined) return
      if (typeof effect !== 'string' || !effect.trim() || effect.length > 500 || /[<>&]/.test(effect)) {
        throw Error(kind + '效果说明无效')
      }
      if (!Number.isInteger(glyph) || glyph < 0 || glyph > 7) throw Error(kind + '图标无效')
      actor.intel.push({ kind, name, effect, glyph })
    }
    for (const item of equipment) add('装备', item)
    if (skills === undefined) {
      for (const fn of new Set(actor.known)) {
        const card = CardBook.get(fn)
        actor.intel.push({
          kind: '技能', name: card.name, glyph: card.icon,
          effect: describeEffects(card).join(' '),
        })
      }
    } else {
      for (const item of skills) add('技能', item)
    }
  }

  function reveal(observer, target, count) {
    const pool = target.intel.filter(item => !observer.revealed.includes(item))
    const found = []
    while (found.length < count && pool.length) {
      const index = Math.floor(Math.random() * pool.length)
      const [item] = pool.splice(index, 1)
      found.push(item)
      observer.revealed.push(item)
    }
    return found
  }

  function render() {
    const host = $('es')
    let list = $('intel-icons')
    if (!P.revealed.length) return
    if (!list) {
      list = document.createElement('div')
      list.id = 'intel-icons'
      list.setAttribute('role', 'group')
      list.setAttribute('aria-label', '已探明的装备与技能')
      host.append(list)
    }
    for (const item of P.revealed.slice(list.children.length)) {
      const button = document.createElement('button')
      button.dataset.kind = item.kind
      button.title = item.kind + ' · ' + item.name
      button.setAttribute('aria-label', '查看' + button.title)
      button.innerHTML = icon(item.glyph, 29)
      button.onclick = () => modal('intel', item)
      list.append(button)
      list.scrollTop = list.scrollHeight
    }
  }
  return { configure, reveal, render }
})()
