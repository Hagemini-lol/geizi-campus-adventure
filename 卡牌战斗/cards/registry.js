// 牌名只用作显示。牌组、派生池和调用入口全部以具名函数为准。
const CardBook = (() => {
  const active = new Map()
  const disabled = new Set(disabledCardFunctions)
  const pools = { 攻: [], 防: [], 受阻: [], 察: [], 蓄: [] }

  function register(data, fn) {
    const key = fn.name
    if (!key || active.has(key)) throw Error('卡牌函数名重复或缺失 ' + key)
    if (disabled.has(key)) return
    const effects = Object.create(null)
    fn((key, value) => {
      if (Object.hasOwn(effects, key)) throw Error(fn.name + ' · 效果重复 ' + key)
      effects[key] = value
    })
    data = { ...data, effects }
    const fail = (reason) => {
      throw Error(key + ' · ' + reason)
    }
    const entries = Object.entries(data.effects)
    if (!entries.length) fail('缺少效果')
    const windows = new Set()
    for (const [block, value] of entries) {
      if (!Object.hasOwn(cardEffects, block)) fail('未知效果 ' + block)
      if (!Number.isSafeInteger(value) || value <= 0) fail('无效数值 ' + block)
      const phase = effectWindows[block] || 'action'
      if (block !== 'nextAP' && !['cost', 'priority'].includes(phase)) windows.add(phase)
    }
    if (!windows.size && effects.nextAP) windows.add('action')
    if (windows.size !== 1) fail('一张牌需要一个结算窗口')
    const [phase] = windows
    if ((effects.combo || effects.flipOnBlock) && !effects.attack) fail('攻击修正需要 attack')
    if (effects.extraCost && !effects.attack) fail('额外连携费用需要 attack')
    if (effects.pierce && !effects.attack) fail('穿甲需要攻击')
    if (phase === 'dodge' && !effects.dodge) fail('闪避奖励需要闪避')
    for (const key of ['dodge','block','pierce']) {
      if (effects[key] > 100) fail(key + ' 不能超过 100%')
    }
    if (!['physical','magic'].includes(data.damageType ?? 'physical')) fail('未知伤害类型')
    const order = Object.keys(effects)
    for (const modifier of ['combo', 'flipOnBlock', 'pierce']) {
      if (effects[modifier] && order.indexOf(modifier) > order.indexOf('attack'))
        fail(modifier + ' 应在 attack 之前')
    }
    if (!Number.isInteger(data.quality) || data.quality < 0 || data.quality >= 7) fail('无效品质')
    if (!/^#[a-f0-9]{6}$/i.test(data.aura) || !Number.isFinite(data.ai)) fail('检查光效颜色和 AI 权重')
    const kinds = new Set(data.deriveFrom)
    for (const kind of kinds) {
      if (!Object.hasOwn(pools, kind)) fail('未知派生来源 ' + kind)
    }
    const description = data.description
    if (typeof description !== 'string' || !description.trim() || /[0-9%％{}]/.test(description))
      fail('卡面只写定性描述，数值由详情页读取')
    const metadata = {
      ...data,
      fn: key,
      description,
      response: phase === 'action' ? null : phase,
      face: '../../cards/' + key + '/face.svg',
      hostile: !!(data.effects.attack || data.effects.inspect),
    }
    for (const kind of kinds) pools[kind].push(key)
    active.set(key, { fn, metadata })
  }
  function get(key) {
    if (!active.has(key)) throw Error('卡牌不可调用 ' + key)
    return active.get(key).metadata
  }
  function invoke(key, context) {
    const card = get(key)
    const window = context.window || 'action'
    active.get(key).fn((block, value) => {
      if ((effectWindows[block] || card.response || 'action') === window)
        cardEffects[block](context, value)
    })
    return context
  }
  function available(keys) {
    return keys.filter((key) => {
      if (disabled.has(key)) return false
      get(key)
      return true
    })
  }
  return {
    register,
    get,
    invoke,
    available,
    keys: () => [...active.keys()],
    derived: (kind) => pools[kind].slice(),
  }
})()
const definition = (card) => CardBook.get(card.fn)
