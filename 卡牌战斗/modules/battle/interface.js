function toast(t) {
  clearTimeout(toastTimer)
  $('notice').innerHTML = t
  toastTimer = setTimeout(() => ($('notice').textContent = ''), 2350)
}
function stage(t, d) {
  $('stage').innerHTML = (t ? '<strong>' + t + '</strong>' : '') + '<p>' + d + '</p>'
}
function hud() {
  hudMotion.update()
  battleIntel.render()
  $('seen').innerHTML =
    [...seen].join(' · ') || E.equipment?.join(' · ') || '暂无情报'
  $('thought').innerHTML =
    E.adv > 65
      ? '对方攻势很强，得留一手防御。'
      : P.adv >= 75
        ? '对方已破绽百出。就趁现在！'
        : P.adv > 30
          ? '我占了上风。'
          : '先摸清对方的招式，再寻找破绽。'
  let n = 0
  const queue = line(selected)
  $('plan').innerHTML =
    selected
      .map((c) => {
        const waiting = react(c)
        const spent = waiting ? 1 : cardCost(c, queue[n - 1])
        const mark = waiting ? '◇ 响应' : ++n + '　'
        const suffix = spent > 1 ? ' ×' + spent + ' AP · 继承' + name(queue[n - 2]) : ''
        return (
          '<div onclick="toggle(' +
          P.hand.indexOf(c) +
          ')"><span class="gold">' +
          mark +
          '</span>　' +
          name(c) +
          suffix +
          '</div>'
        )
      })
      .join('') || '尚未安排'
  $('auto').innerText = auto ? '停止自动' : '自动战斗'
  $('auto').className = auto ? 'on' : ''
  $('go').disabled = $('sort').disabled = busy || auto || over
  $('game').className = busy ? 'busy' : ''
  actionHint.update()
}
function arrange(instant = false) {
  let a = P.hand
  focus = Math.max(0, Math.min(a.length - 1, focus))
  Array.from($('hand').children).forEach((el, i) => {
    let t = i - focus,
      x =
        Math.sign(t) *
        (Math.abs(t) <= 3 ? Math.abs(t) * 119 : 357 + 46 * Math.tanh((Math.abs(t) - 3) * 0.48)),
      r = x / 403
    el.style.transition = instant ? 'none' : ''
    el.style.left = 420 + x + 'px'
    el.style.setProperty(
      '--pose',
      'translateY(' +
        r * r * 34 +
        'px) rotate(' +
        r * 9 +
        'deg) scale(' +
        (1 - Math.abs(r) * 0.035) +
        ')',
    )
    el.style.zIndex = 100 + i
  })
}
function cardFace(c) {
  const { name: title, icon: i, quality: l, face, group } = definition(c)
  return `<div class="card ${selected.includes(c) ? 'marked' : ''}" data-n="${react(c) ? '✧' : line(selected).indexOf(c) + 1}" style="--tone:${colors[l]}">${selected.includes(c) ? '<div class="sealnum">' + (react(c) ? '✧' : line(selected).indexOf(c) + 1) + '</div>' : ''}<div class="art" style="color:#fff0c1"><img width="119" height="119" alt="" src="${face}" onerror="this.outerHTML=icon(${i},119)"></div><div class="gem"></div><div class="tag">${c.temp ? '✧ 派生' : react(c) ? '响应' : group || '行动'}</div><div class="paper"><b>${title}</b><span class="effect-link">${tip(c)}</span></div></div>`
}
function render() {
  if(!busy)showHands()
  hud()
  enemyHand.deal()
  $('hand').innerHTML = P.hand.map(cardFace).join('')
  arrange()
}
function toggle(i) {
  if (busy || over || paused || auto || i < 0) return
  let c = P.hand[i]
  if (selected.includes(c)) {
    selected = selected.filter((x) => x !== c)
    while (cost(selected) > P.ap) selected.pop()
  } else if (legal(selected, c, P)) {
    selected.push(c)
    tone(330 + selected.length * 50)
  } else return toast('行动点不足，或本轮已有同类陷阱／翻面牌')
  render()
  $('plan').scrollTop = 9999
}
$('sort').onclick = () => {
  P.hand.sort((a, b) => (a.fn < b.fn ? -1 : a.fn > b.fn ? 1 : 0) || Number(!!b.temp) - Number(!!a.temp))
  focus = (P.hand.length - 1) / 2
  render()
  $('hand').animate([{ transform: 'scaleX(.38)' }, { transform: 'none' }], 280)
  tone()
}
$('go').onclick = () => {
  actionHint.used()
  if (!selected.length) modal('pass')
  else run()
}
$('auto').onclick = () => {
  auto = !auto
  tone()
  hud()
  schedule()
}
function resume() {
  detailView.reset()
  paused = false
  $('overlay').hidden = true
  actionHint.update()
  schedule()
}
function modal(mode, item) {
  if (over) return
  handInput.cancel()
  paused = true
  actionHint.update()
  clearTimeout(timer)
  if (mode === 'detail' || mode === 'intel') {
    detailView.show(mode, item)
    return
  }
  detailView.reset()
  let box = $('modal'),
    m = {
      pause: ['已暂停', '回合与行动结算已暂停。'],
      quit: [
        '确认认输？',
        "认输将结束本场战斗。<br><button onclick=\"end('已认输','主动结束对局')\">确认认输</button>",
      ],
      pass: [
        '跳过本回合？',
        '未使用的行动点与派生牌会作废。<br><button onclick="resume();run()">跳过</button>',
      ],
      help: [
        '战斗规则',
        '双方暗中规划，按序交锋。同一行动位先攻优先，其次比较角色等级。每张 1 AP，额外消耗 AP 的连携会继承前一击的附加效果，包括增益与减益。陷阱、翻面每轮各限一张。<br>物理伤害受防御力影响，魔法伤害受魔抗影响。闪避优先判定，叠加上限 85%。格挡独立减伤，穿甲会削弱格挡。<br>响应牌满足条件后自动触发一次，未触发的普通响应牌归堆。聚势储存的攻击增幅以 SP 显示，可叠加。表现越好，越容易派生高阶牌并触发双倍暴击。奖励 AP 下轮到账。<br>每轮抽 ' +
          P.draw +
          ' 张，按实际行动最多派生 3 张。随机牌一直保留，派生牌仅当轮有效。常规牌打出后洗回牌堆。全部在手时暂停抽牌，归堆后在下次补给时继续抽取。<br>横拖翻阅手牌。长按手牌后可点选多张，拖到两侧或点击弃牌按钮一并弃置。点击空白处取消。弃牌不耗行动点，常规牌立即洗回牌堆，派生牌消失。<br>点击牌面选中，再点取消。点击带下划线的效果文字查看详情。也可点击情报页的计划撤销。点击右下角剑徽开始行动。<br><button onclick="speed=speed===1?3:1;modal(\'help\')">结算速度 ×' +
          speed +
          '</button><button onclick="init()">重新发牌</button>',
      ],
      deck: [
        P.n + ' · 牌库',
        '按出战卡组起手，余牌随机。<br><div id="log">' +
          CardBook.keys()
            .map((k) =>
              !P.known.includes(k)
                ? ''
                : '<p style="border-left:4px solid ' +
                  colors[CardBook.get(k).quality] +
                  ';padding-left:12px;margin-top:9px">' +
                  CardBook.get(k).name +
                  '　' +
                  (P.base.includes(k)
                    ? '余 ' +
                      P.deck.filter((x) => x === k).length +
                      ' / ' +
                      P.base.filter((x) => x === k).length
                    : '仅派生') +
                  '　' +
                  tip({ fn: k }).replace('<br>', '') +
                  '</p>',
            )
            .join('') +
          '</div>',
      ],
      log: ['交锋记录', '<div id="log">' + log.slice().reverse().join('<br>') + '</div>'],
    }
  box.innerHTML =
    '<small>第 ' +
    turn +
    ' 回合</small><h2>' +
    m[mode][0] +
    '</h2>' +
    m[mode][1] +
    '<br>' +
    '<button class="primary" onclick="resume()">返回牌桌</button>'
  box.scrollTop = 0
  $('overlay').hidden = false
}
onkeydown = (e) => {
  if (e.key === 'Escape' && !over) paused ? resume() : modal('pause')
}
battleModule.start()