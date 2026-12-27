const colors = ['#838889', '#388861', '#3778bb', '#8854b1', '#c49125', '#cb322c', '#ab92ff']
const name = (c) => definition(c).name
const react = (c) => !!definition(c).response
const atk = (c) => !!definition(c).effects.attack
const chained = (previous) => !!previous && atk(previous)
function line(cards) {
  return cards.filter((c) => !react(c))
}
function cardCost(c, previous) {
  return CardBook.invoke(c.fn, { window: 'cost', cost: 1, chained: chained(previous) }).cost
}
function cost(cards) {
  return line(cards).reduce((n, c, i, a) => n + cardCost(c, a[i - 1]), cards.filter(react).length)
}
function tip(c) {
  return definition(c).description
}
let P,
  E,
  turn,
  selected,
  auto = false,
  over,
  busy = false,
  seen,
  log,
  focus,
  epoch = 0,
  mute = false,
  ac,
  speed = 1,
  timer,
  paused = false,
  toastTimer
function shuffle(a) {
  for (let i = a.length - 1; i > 0; i--) {
    let j = Math.floor(Math.random() * (i + 1))
    ;[a[i], a[j]] = [a[j], a[i]]
  }
  return a
}
function fighter(me) {
  const pack = CardBook.available(me ? defaultDecks.player : defaultDecks.enemy)
  const known = me ? CardBook.keys() : CardBook.available(defaultDecks.enemyKnown)
  const max = me ? 132 : 158
  return {
    me,
    n: me ? '我方' : '敌方',
    lv: me ? 6 : 5,
    hp: max,
    max,
    deck: [],
    hand: [],
    attack: 24,
    defense: 20,
    magicResist: 20,
    penetration: 0,
    ap: 3,
    bonus: 0,
    power: 0,
    adv: 0,
    score: 0,
    results: [],
    rx: [],
    plan: [],
    base: pack,
    known,
    revealed: [],
  }
}
function init() {
  detailView.reset()
  ending.reset()
  handInput.cancel()
  epoch++
  clearTimeout(timer)
  clearTimeout(toastTimer)
  $('notice').innerHTML = ''
  paused = auto = over = busy = false
  $('overlay').hidden = true
  P = battleModule.configure(fighter(true))
  E = battleModule.configure(fighter(false))
  shuffle(P.deck)
  shuffle(E.deck)
  seen = new Set()
  turn = 1
  selected = []
  focus = (P.hand.length - 1) / 2
  log = [battleModule.title ? '第 1 回合 · ' + battleModule.title : '第 1 回合']
  E.plan = ai(E)
  stage(battleModule.title, '按顺序选牌，点击右下角剑徽<br>响应牌将在受击时自动触发')
  render()
  actionHint.reset()
}
function legal(a, c, u) {
  const group = definition(c).group
  return cost([...a, c]) <= u.ap && (!group || !a.some((x) => definition(x).group === group))
}
function ai(u) {
  let a = [],
    score = (c) => {
      const { effects, ai } = definition(c)
      return effects.heal && u.max - u.hp < effects.heal - 1 ? 0 : ai
    }
  let order = shuffle([...u.hand])
    .map((c) => [c, score(c) + Math.random() * 10])
    .sort((a, b) => b[1] - a[1])
  for (let [c] of order) if (legal(a, c, u)) a.push(c)
  return a
}
function record(u, c, points, kind) {
  u.score += points
  u.results.push({ fn: c.fn, kind })
  if (!u.me) seen.add(name(c))
}
function action(u, v, c, i) {
  const m = []
  if (!u.me) seen.add(name(c))
  attackChain.resolve(u, v, c, i, m)
  u.done++
  let t = u.n + ' · ' + name(c),
    d = m.join('　')
  log.push(t + '　' + d)
  const feedback = m.filter(Boolean)
  stage(t, feedback.join('　'))
  hud()
}
// Only persistent copies circulate. Responses are already part of the plan.
function recycle(u, cards) {
  const returned = cards.filter(c => !c.temp).map(c => c.fn)
  if (!returned.length) return
  u.deck.push(...returned)
  shuffle(u.deck)
  u.empty = false
}
function refresh(u, v, adv) {
  const award = Math.min(3, Math.floor(u.score / 35))
  u.adv = adv
  u.bonus += award
  u.ap = u.baseAP + u.bonus
  u.bonus = 0
  u.hand = u.hand.filter((c) => !c.temp && !u.plan.includes(c))
  recycle(u, u.plan)
  let first = u.deck.length
  for (let i = 0; i < u.draw && u.deck.length; i++) u.hand.push({ fn: u.deck.pop() })
  if (u.me && !u.deck.length) {
    let msg = '全部常规牌已在手中，暂停抽牌'
    if (first || !u.empty) toast(msg)
    log.push(msg)
    u.empty = true
  }
  let quality = Math.min(u.score, 100) / 100
  for (let r of shuffle(u.results).slice(0, 3)) {
    let pool = CardBook.derived(r.kind).filter((k) => u.known.includes(k)),
      w = pool.map((k) => Math.exp((quality * 1.5 - 0.95) * CardBook.get(k).quality)),
      z = Math.random() * w.reduce((a, b) => a + b, 0)
    if (!pool.length) continue
    let k = pool.find((x, j) => (z -= w[j]) <= 0) ?? pool[0]
    u.hand.push({ fn: k, temp: true })
  }
  u.results = []
  u.plan = []
  u.score = 0
  u.rx = []
}
function next() {
  let a = Math.min(100, Math.max(0, P.adv * 0.65 + P.score - 0.45 * E.score)),
    b = Math.min(100, Math.max(0, E.adv * 0.65 + E.score - 0.45 * P.score))
  refresh(P, E, a)
  refresh(E, P, b)
  selected = []
  busy = false
  turn++
  focus = (P.hand.length - 1) / 2
  E.plan = ai(E)
  log.push('第 ' + turn + ' 回合 · 我方 ' + P.ap + ' AP')
  stage(
    '第 ' + turn + ' 回合',
    (P.deck.length ? '随机补牌完毕' : '全部常规牌已在手中，暂停抽牌') +
      '　·　派生 ' +
      P.hand.filter((c) => c.temp).length +
      ' 张',
  )
  render()
  schedule()
}
function end(t, d) {
  ending.finish(t, d)
}
function schedule() {
  clearTimeout(timer)
  if (auto && !busy && !paused && !over)
    timer = setTimeout(() => {
      selected = ai(P)
      run()
    }, 800 / speed)
}
async function run() {
  if (over || busy || paused) return
  let token = epoch
  busy = true
  P.plan = [...selected]
  for (let u of [P, E]) {
    u.lastStrike = null
    u.q = line(u.plan)
    u.rx = u.plan.filter(react)
    u.done = 0
  }
  handInput.cancel()
  $('game').style.setProperty('--retreat', 450 / speed + 'ms')
  render()
  stage('双方亮牌', P.rx.length ? '布置响应牌' : '行动即将开始')
  tone()
  async function wait(ms,frame) {
    const total=ms
    let last=performance.now()
    frame?.(0)
    while ((ms > 0 || paused) && epoch === token) {
      const now=await new Promise(requestAnimationFrame)
      if (!paused && epoch===token) {
        ms-=Math.min(100,Math.max(0,now-last))*speed
        frame?.(Math.min(1,1-ms/total))
      }
      last=now
    }
    return epoch === token
  }
  if (!(await wait(460))) return
  for (const c of P.rx) {
    stage('布置 · ' + name(c), '准备响应')
    if (!(await tableAction(P, c, wait)) || epoch !== token) return
  }
  for (const c of E.rx) {
    stage(E.n, '敌方出牌')
    if (!(await tableAction(E, c, wait)) || epoch !== token) return
  }
  for (let i = 0; i < Math.max(P.q.length, E.q.length); i++) {
    const priority = (u) => attackChain.priority(u, i)
    for (let u of [P, E].sort(
      (a, b) => priority(b) - priority(a) || (turn % 2 ? 1 : -1) * (a.me ? -1 : 1),
    )) {
      if (!u.q[i]) continue
      const v = u === P ? E : P,
        c = u.q[i]
      stage(u.me ? u.n + ' · ' + name(c) : u.n, u.me ? '我方行动' : '敌方出牌')
      if (!(await tableAction(u, c, wait, () => action(u, v, c, i))) || epoch !== token) return
      if (P.hp <= 0 || E.hp <= 0)
        return end(P.hp > 0 ? '胜利' : '败北', '生命耗尽 · 第 ' + turn + ' 回合')
    }
  }
  for (let u of [P, E])
    if (u.rx.length)
      log.push(u.n + ' · 未触发响应 ' + u.rx.map(name).join('、') + '（普通牌归堆，派生牌消失）')
  if (token !== epoch) return
  next()
}