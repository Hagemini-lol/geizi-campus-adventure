// Public battle contract. The child receives a snapshot and returns only plain data.
const battleModule = (() => {
  let port,
    config = {},
    done = false
  const text = (s, fallback) => {
    if (s == null) return fallback
    if (typeof s !== 'string' || !s.trim() || s.length > 40 || /[<>&]/.test(s)) throw Error('名称无效')
    return s
  }
  function number(n, fallback, max = 9999) {
    if (n == null) return fallback
    if (!Number.isInteger(n) || n < 1 || n > max) throw Error('战斗数值无效')
    return n
  }
  function cards(items) {
    if (!Array.isArray(items)) throw Error('卡牌列表无效')
    const result = CardBook.available(items)
    if (!result.length) throw Error('牌组中没有可用卡牌')
    return result
  }
  function configure(u) {
    const input = (u.me ? config.player : config.enemy) || {}
    u.id = input.id
    u.n = text(input.name, u.n)
    u.lv = number(input.level, u.lv)
    u.max = number(input.maxHp, u.max)
    u.hp = number(input.hp, u.max, u.max)
    u.ap = u.baseAP = number(input.ap, 3)
    u.draw = number(input.draw, 3)
    for (const key of ['attack','defense','magicResist','penetration']) {
      const value = input[key] ?? u[key]
      if (!Number.isSafeInteger(value) || value < 0 || value > (key === 'penetration' ? 100 : 9999))
        throw Error('战斗属性无效 ' + key)
      u[key] = value
    }
    const source = input.deck ?? u.base
    u.base = cards(source)
    const requested = number(input.opening, u.me ? 7 : 5, source.length)
    const n = Math.min(requested, u.base.length)
    u.hand = u.base.slice(0, n).map((k) => ({ fn: k }))
    u.deck = u.base.slice(n)
    if (input.known) u.known = cards(input.known)
    if (input.deck && !input.known) u.known = [...new Set(u.base)]
    if (u.base.some((k) => !u.known.includes(k))) throw Error('出战卡组包含未掌握的卡牌')
    battleIntel.configure(u, input)
    return u
  }
  function start() {
    if (window === parent) {
      init()
      return
    }
    window.addEventListener('message', function receive(e) {
      if (
        e.source !== parent ||
        e.data?.type !== 'moonkeep:start' ||
        e.data.id !== 'battle' ||
        !e.ports[0]
      )
        return
      window.removeEventListener('message', receive)
      port = e.ports[0]
      try {
        config = e.data.context
        config.title = text(config.title, '')
        init()
        port.postMessage({ type: 'ready' })
      } catch (error) {
        port.postMessage({ type: 'error', message: error.message })
      }
    })
  }
  function finish(result, reason) {
    if (!port) return false
    if (!done) {
      done = true
      const outcome = { 胜利: 'victory', 败北: 'defeat', 已认输: 'surrender', 平局: 'draw' }[result]
      const actor = (u) => ({ id: u.id, name: u.n, hp: Math.max(0, u.hp), maxHp: u.max })
      port.postMessage({
        type: 'complete',
        result: {
          outcome,
          reason,
          turns: turn,
          id: config.id,
          locationId: config.location?.id,
          player: actor(P),
          enemy: actor(E),
        },
      })
    }
    return true
  }
  window.addEventListener(
    'pagehide',
    () => {
      clearTimeout(timer)
      clearTimeout(toastTimer)
      if (ac && ac.state !== 'closed') ac.close()
      port?.close()
    },
    { once: true },
  )
  return {
    start,
    finish,
    configure,
    pose(pose){port?.postMessage({type:'pose',pose})},
    get title() {
      return config.title || ''
    },
  }
})()
