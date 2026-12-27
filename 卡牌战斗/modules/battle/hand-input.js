// 单击选牌，横拖翻阅，长按后拖到两侧弃牌。整个手势始终绑定同一张牌的实例。
const handInput = (() => {
  const hand = $('hand')
  const game = $('game')
  const holdMs = 450
  const picks = new Set()
  let gesture = null
  let panel = null
  let swallowClick = false

  function open() {
    panel = document.createElement('div')
    panel.id = 'discard-panel'
    panel.innerHTML = '<div class="discard-guide">点选多张手牌　·　拖向两侧或点击弃牌　·　点空白取消</div>'
    for (const side of ['left', 'right']) {
      const zone = document.createElement('div')
      zone.className = 'discard-zone ' + side
      zone.innerHTML = '<button type="button" class="discard-confirm"></button><small>拖入此区域松开</small>'
      zone.querySelector('button').onclick = discard
      panel.append(zone)
    }
    game.append(panel)
    game.classList.add('discarding')
  }

  function highlight() {
    Array.from(hand.children).forEach((node, index) => {
      node.classList.toggle('discard-pick', picks.has(P.hand[index]))
    })
    for (const button of panel.querySelectorAll('.discard-confirm')) {
      button.textContent = '弃牌 · ' + picks.size
      button.disabled = picks.size === 0
    }
  }

  // 接收区域包含两侧整条边缘，允许拖过设计画布进入屏幕留白。
  function target(x, y) {
    let inside = false
    for (const zone of panel.querySelectorAll('.discard-zone')) {
      const r = zone.getBoundingClientRect()
      const left = zone.classList.contains('left')
      const hit = y >= r.top && (left ? x <= r.right : x >= r.left)
      zone.classList.toggle('ready', hit)
      inside ||= hit
    }
    return inside
  }

  function position(x, y) {
    const rect = game.getBoundingClientRect()
    const scale = rect.width / game.offsetWidth
    const ghost = gesture.ghost
    ghost.style.left = (x - rect.left) / scale + 'px'
    ghost.style.top = (y - rect.top) / scale + 'px'
    const inside = target(x, y)
    ghost.classList.toggle('dropping', inside)
    return inside
  }

  function begin() {
    if (!gesture?.card || gesture.moved || busy || over || auto || paused) return
    open()
    gesture.opened = true
    picks.add(gesture.card)
    highlight()
  }

  function lift() {
    picks.add(gesture.card)
    highlight()
    const ghost = gesture.node.cloneNode(true)
    ghost.classList.remove('marked', 'discard-pick')
    ghost.querySelector('.sealnum')?.remove()
    ghost.id = 'discard-ghost'
    ghost.setAttribute('aria-hidden', 'true')
    gesture.node.classList.add('drag-source')
    gesture.ghost = ghost
    panel.append(ghost)
    position(gesture.x, gesture.y)
  }

  function release() {
    if (!gesture) return
    const current = gesture
    gesture = null
    clearTimeout(current.timer)
    current.node?.classList.remove('drag-source')
    current.ghost?.remove()
    if (hand.hasPointerCapture(current.id)) hand.releasePointerCapture(current.id)
  }

  function cancel() {
    release()
    picks.clear()
    for (const node of hand.querySelectorAll('.discard-pick')) node.classList.remove('discard-pick')
    panel?.remove()
    panel = null
    game.classList.remove('discarding')
  }

  function discard() {
    if (!picks.size || busy || over || auto || paused) return
    const removed = P.hand.filter(card => picks.has(card))
    const before = P.hand.slice(0, Math.floor(focus)).filter(card => picks.has(card)).length
    recycle(P, removed)
    P.hand = P.hand.filter(card => !picks.has(card))
    selected = selected.filter(card => !picks.has(card))
    // 移除中间牌后，新的相邻行动可能触发连携费用。
    while (cost(selected) > P.ap) selected.pop()
    focus -= before
    cancel()
    log.push('我方 · 弃牌 · ' + removed.map(name).join('、'))
    render()
    toast('已弃置 ' + removed.length + ' 张手牌')
    tone(190)
  }

  // 取消的这次点击不应同时发动行动、整理、认输或开启自动战斗。
  document.addEventListener('pointerdown', e => {
    if (!e.isPrimary) return
    swallowClick = false
    if (!panel || e.target.closest('#hand .card, .discard-confirm')) return
    swallowClick = true
    e.preventDefault()
    e.stopImmediatePropagation()
    cancel()
  }, true)
  document.addEventListener('click', e => {
    if (swallowClick && e.detail) {
      swallowClick = false
      e.preventDefault()
      e.stopImmediatePropagation()
    }
  }, true)

  hand.oncontextmenu = hand.ondragstart = e => e.preventDefault()
  hand.onpointerdown = e => {
    if (!e.isPrimary || e.button !== 0 || gesture || busy || over || auto || paused) return
    const node = e.target.closest('.card')
    const index = [...hand.children].indexOf(node)
    gesture = { id:e.pointerId, x:e.clientX, y:e.clientY, start:focus, node, card:P.hand[index], effect:e.target.closest('.effect-link') }
    hand.setPointerCapture(e.pointerId)
    if (!panel && node) gesture.timer = setTimeout(begin, holdMs)
  }
  hand.onpointermove = e => {
    if (e.pointerId !== gesture?.id) return
    if (gesture.ghost) return position(e.clientX, e.clientY)
    const dx = e.clientX - gesture.x
    const dy = e.clientY - gesture.y
    if (Math.hypot(dx, dy) > 7) {
      gesture.moved = true
      clearTimeout(gesture.timer)
    }
    if (gesture.moved && panel) {
      lift()
      return position(e.clientX, e.clientY)
    }
    if (gesture.moved) {
      const scale = game.getBoundingClientRect().width / game.offsetWidth
      focus = gesture.start - dx / (95 * scale)
      arrange(true)
    }
  }
  hand.onpointerup = e => {
    if (e.pointerId !== gesture?.id) return
    const { card, ghost, moved, opened, effect } = gesture
    if (panel) {
      const dragged = ghost || Math.hypot(e.clientX - gesture.x, e.clientY - gesture.y) > 7
      if (dragged && target(e.clientX, e.clientY)) {
        picks.add(card)
        discard()
        return
      }
      if (!dragged && !opened) {
        if (picks.has(card)) picks.delete(card)
        else picks.add(card)
        highlight()
      }
      release()
      return
    }
    release()
    if (moved) {
      focus = Math.round(focus * 2) / 2
      arrange()
    } else if (card) {
      if (effect) modal('detail', card)
      else toggle(P.hand.indexOf(card))
    }
  }
  hand.onpointercancel = hand.onlostpointercapture = e => {
    if (e.pointerId === gesture?.id) cancel()
  }
  window.addEventListener('blur', cancel)
  document.addEventListener('visibilitychange', () => { if (document.hidden) cancel() })
  document.addEventListener('keydown', e => {
    if (e.key === 'Escape' && (panel || gesture)) {
      e.stopImmediatePropagation()
      cancel()
    }
  }, true)
  return { cancel }
})()