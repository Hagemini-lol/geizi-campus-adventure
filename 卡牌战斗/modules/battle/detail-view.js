// 卡牌详情与窥心情报共用阅读层。读完后关闭，不改变行动队列。
const detailView = (() => {
  const overlay = $('overlay')
  const box = $('modal')
  let press = null
  let tapped = false
  const active = () => !overlay.hidden && overlay.classList.contains('reading')

  function line(tag, text, style) {
    const node = document.createElement(tag)
    if (style) node.className = style
    for (const part of text.split(/([+−-]?\d+(?:\.\d+)?[%％]?)/g)) {
      if (!part) continue
      if (!/\d/.test(part)) node.append(part)
      else {
        const value = document.createElement('strong')
        value.textContent = part
        node.append(value)
      }
    }
    return node
  }

  function reset() {
    press = null
    tapped = false
    overlay.classList.remove('reading')
    overlay.removeAttribute('tabindex')
  }

  function show(mode, item) {
    const intel = mode === 'intel'
    const info = intel
      ? { title: item.name, subtitle: item.kind, rows: [item.effect] }
      : cardDetails(item)
    const page = document.createElement('article')
    page.className = 'card-details'
    page.append(line('h2', info.title), line('p', info.subtitle, 'detail-subtitle'))
    for (const text of info.rows) page.append(line('p', text, intel ? 'intel-effect' : ''))
    box.replaceChildren(page)
    overlay.classList.add('reading')
    overlay.hidden = false
    overlay.tabIndex = -1
    overlay.focus({ preventScroll: true })
    overlay.scrollTop = 0
  }

  // 只有在阅读层内开始的轻点才关闭，打开窗口的那次放手不会再次关闭。
  document.addEventListener('pointerdown', e => {
    tapped = false
    if (!active()) return
    if (!e.isPrimary || e.button !== 0) {
      press = null
      return
    }
    press = { id: e.pointerId, x: e.clientX, y: e.clientY, top: overlay.scrollTop, moved: false }
  }, true)
  document.addEventListener('pointermove', e => {
    if (press?.id !== e.pointerId) return
    const dy = e.clientY - press.y
    if (Math.hypot(e.clientX - press.x, dy) > 7) press.moved = true
    if (press.moved && e.pointerType === 'mouse') {
      const scale = overlay.getBoundingClientRect().height / overlay.offsetHeight
      overlay.scrollTop = press.top - dy / scale
    }
  }, true)
  document.addEventListener('pointerup', e => {
    if (press?.id !== e.pointerId) return
    const start = press
    press = null
    if (!active() || start.moved || start.top !== overlay.scrollTop) return
    tapped = Math.hypot(e.clientX - start.x, e.clientY - start.y) <= 7
  }, true)
  document.addEventListener('click', e => {
    if (!active() || !tapped) return
    e.preventDefault()
    e.stopImmediatePropagation()
    resume()
  }, true)
  const cancel = () => { press = null; tapped = false }
  document.addEventListener('pointercancel', cancel, true)
  document.addEventListener('wheel', cancel, { passive: true, capture: true })
  overlay.addEventListener('scroll', () => {
    if (press && overlay.scrollTop !== press.top) press.moved = true
  })
  window.addEventListener('blur', cancel)
  return { show, reset }
})()
