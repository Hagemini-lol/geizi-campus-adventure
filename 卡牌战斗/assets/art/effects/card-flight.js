/* All positions are in game coordinates. No animation consumes battle RNG. */
const flight = (() => {
  const layer = document.createElement('div')
  layer.id = 'spell-layer'
  layer.setAttribute('aria-hidden', 'true')
  const canvas = document.createElement('canvas')
  canvas.width = 1440
  canvas.height = 850
  layer.append(canvas)
  $('game').append(layer)
  const ctx = canvas.getContext('2d'),
    wards = new Map()
  const aura = (k) => CardBook.get(k).aura
  const clamp = (x) => Math.min(1, Math.max(0, x))
  const mix = (a, b, t) => a + (b - a) * t
  const smooth = (x) => x * x * (3 - 2 * x)
  const center = (el) => {
    const r = el.getBoundingClientRect(),
      g = $('game').getBoundingClientRect()
    return [
      ((r.left + r.width / 2 - g.left) * 1440) / g.width,
      ((r.top + r.height / 2 - g.top) * 850) / g.height,
    ]
  }
  let generation = 0
  function clear() {
    generation++
    wards.clear()
    layer.replaceChildren(canvas)
    ctx.clearRect(0, 0, 1440, 850)
    layer.removeAttribute('data-phase')
  }
  function play(phase, duration, frame) {
    let stamp = generation,
      last = performance.now(),
      elapsed = 0
    layer.dataset.phase = phase
    return new Promise((resolve) => {
      function tick(now) {
        if (stamp !== generation) return resolve(false)
        if (!paused) {
          elapsed += Math.min(65, Math.max(0, now - last)) * speed
          ctx.clearRect(0, 0, 1440, 850)
          ctx.save()
          ctx.globalCompositeOperation = 'lighter'
          frame(clamp(elapsed / duration))
          ctx.restore()
          if (elapsed >= duration) {
            ctx.clearRect(0, 0, 1440, 850)
            delete layer.dataset.phase
            return resolve(true)
          }
        }
        last = now
        requestAnimationFrame(tick)
      }
      tick(last)
    })
  }
  function glow(x, y, r, color, power = 1) {
    const g = ctx.createRadialGradient(x, y, 0, x, y, r)
    g.addColorStop(0, '#ffffff')
    g.addColorStop(0.15, color)
    g.addColorStop(1, color + '00')
    ctx.save()
    ctx.globalAlpha *= power
    ctx.fillStyle = g
    ctx.fillRect(x - r, y - r, 2 * r, 2 * r)
    ctx.restore()
  }
  function stroke(a, b, width, color, alpha) {
    ctx.save()
    ctx.globalAlpha *= clamp(alpha)
    ctx.strokeStyle = color
    ctx.lineWidth = width
    ctx.lineCap = 'round'
    ctx.beginPath()
    ctx.moveTo(...a)
    ctx.lineTo(...b)
    ctx.stroke()
    ctx.restore()
  }
  function star(x, y, r, col) {
    glow(x, y, r, col, 0.77)
    for (let a of [0, Math.PI / 2, Math.PI, Math.PI * 1.5]) {
      ctx.save()
      ctx.translate(x, y)
      ctx.rotate(a)
      ctx.fillStyle = '#ffffed'
      ctx.beginPath()
      ctx.moveTo(0, -3)
      ctx.lineTo(r, 0)
      ctx.lineTo(0, 3)
      ctx.fill()
      ctx.restore()
    }
  }
  function trail(from, to, t, col, bend) {
    const path = (q) => [
      mix(from[0], to[0], q) + bend * Math.sin(q * Math.PI),
      mix(from[1], to[1], q) - 60 * Math.sin(q * Math.PI),
    ]
    const [x, y] = path(t)
    for (let j = -1; j <= 1; j++) {
      let prev = [x, y]
      for (let i = 1; i <= 38; i++) {
        let f = i / 38,
          q = Math.max(0, t - f * 0.64),
          [u, v] = path(q)
        let pt = [u + j * 32 * Math.sin(f * 6) * Math.sin(q * 3.14), v + j * 20 * Math.sin(f * 9)]
        if (!j) stroke(prev, pt, 24 * (1 - f) + 0.1, col, 0.18 * (1 - f))
        stroke(prev, pt, (j ? 3 : 8) * (1 - f) + 0.1, j ? col : '#fffbde', 1 - f)
        if (i % 3 === 0)
          glow(
            pt[0] + Math.sin(i * 21) * 22 * f,
            pt[1] + Math.cos(i * 5) * 20 * f,
            5,
            col,
            0.9 * (1 - f),
          )
        prev = pt
        if (!q) break
      }
    }
    star(x, y, 45, col)
  }
  function burst([x, y], t, col, slash = false) {
    ctx.save()
    ctx.globalAlpha *= 1 - t
    let r = 20 + 105 * (1 - (1 - t) ** 3)
    glow(x, y, 115, col, 0.8)
    ctx.strokeStyle = col
    ctx.lineWidth = 3 * (1 - t) + 0.2
    ctx.beginPath()
    ctx.arc(x, y, r, 0, 7)
    ctx.stroke()
    for (let i = 0; i < 32; i++) {
      let a = i * 2.4,
        len = r * (0.58 + (i % 7) * 0.14)
      let point = (d) => [x + Math.cos(a) * d, y + Math.sin(a) * d + 60 * t * t]
      stroke(point(len), point(len + 22 * (1 - t)), (i % 3) + 1, i % 2 ? col : '#ffedaf', 1)
    }
    if (slash) {
      ctx.translate(x, y)
      ctx.rotate(-0.72)
      ctx.beginPath()
      ctx.moveTo(-158, 0)
      ctx.quadraticCurveTo(5, -24, 183, 0)
      ctx.quadraticCurveTo(-35, -5, -158, 0)
      ctx.fillStyle = '#fffada'
      ctx.shadowColor = col
      ctx.shadowBlur = 16
      ctx.fill()
    }
    ctx.restore()
  }
  function place(c, pt, me) {
    const ward = document.createElement('div')
    ward.className = me ? 'field-ward' : 'field-ward hostile'
    ward.style.cssText = 'left:' + pt[0] + 'px;top:' + pt[1] + 'px;--aura:' + aura(c.fn)
    ward.innerHTML = icon(definition(c).icon, 46) + '<b>' + name(c) + '</b>'
    layer.insertBefore(ward, canvas)
    wards.set(c, ward)
  }
  async function revealEnemy(c, point) {
    const back = enemyHand.take(c),
      from = center(back)
    const m = new DOMMatrix(getComputedStyle(back).transform)
    const angle = Math.atan2(m.b, m.a)
    const flip = document.createElement('div')
    flip.className = 'reveal'
    flip.style.setProperty('--aura', aura(c.fn))
    back.style.removeProperty('transform')
    flip.append(back)
    layer.insertBefore(flip, canvas)
    const pose = (x, y, r, yaw, scale) => {
      flip.style.transform =
        'translate(' +
        x +
        'px,' +
        y +
        'px) perspective(740px) rotate(' +
        r +
        'rad) rotateY(' +
        yaw +
        'deg) scale(' +
        scale +
        ')'
    }
    tone(360)
    if (
      !(await play('enemy-draw', 350, (t) => {
        const f = smooth(t)
        pose(
          mix(from[0], point[0], f),
          mix(from[1], point[1], f) - 43 * Math.sin(t * Math.PI),
          angle * (1 - f),
          -18 * f,
          mix(0.365, 180 / 146, f),
        )
      }))
    )
      return false
    let face = false
    if (
      !(await play('enemy-flip', 340, (t) => {
        const yaw = -18 - 162 * smooth(t)
        if (!face && yaw <= -90) {
          face = true
          flip.innerHTML = cardFace(c)
          seen.add(name(c))
          hud()
          stage(E.n + ' · ' + name(c), react(c) ? '敌方布置' : '敌方行动')
          tone(505)
        }
        pose(...point, 0, yaw + (face ? 180 : 0), (face ? 1 : 180 / 146) + 0.07 * Math.sin(t * Math.PI))
        flip.style.setProperty('--shine', 100 * (1 - t) + '%')
      }))
    )
      return false
    if (!(await play('enemy-face', 770, () => {}))) return false
    const ok = await play('enemy-light', 290, (t) => {
      const f = smooth(t)
      pose(...point, 0, 0, 1 - 0.96 * f)
      flip.style.opacity = 1 - f
      flip.style.filter = 'brightness(' + (1 + 4 * f) + ')'
      star(...point, 72 * f, aura(c.fn))
    })
    flip.remove()
    return ok
  }
  async function cast(u, c) {
    const me = u.me,
      field = react(c),
      k = c.fn,
      col = aura(k)
    const origin = center($(me ? 'hero' : 'enemy'))
    const target =
      field && !me
        ? [
            475 + ((E.rx.indexOf(c) % 3) - (Math.min(E.rx.length, 3) - 1) / 2) * 76,
            216 + Math.floor(E.rx.indexOf(c) / 3) * 80,
          ]
        : field
          ? [
              720 +
                (P.rx.indexOf(c) - (P.rx.length - 1) / 2) *
                  Math.min(104, 590 / Math.max(1, P.rx.length - 1)),
              581,
            ]
          : definition(c).hostile
            ? center($(me ? 'enemy' : 'hero'))
            : origin
    let start = origin
    if (me) {
      let source = $('hand').children[P.hand.indexOf(c)]
      const from = center(source),
        angle = Math.atan2(
          new DOMMatrix(getComputedStyle(source).transform).b,
          new DOMMatrix(getComputedStyle(source).transform).a,
        )
      const copy = source.cloneNode(true)
      copy.className = 'card lifted'
      copy.querySelector('.sealnum')?.remove()
      copy.style.cssText = '--tone:' + colors[definition(c).quality] + ';--aura:' + col
      layer.insertBefore(copy, canvas)
      source.style.visibility = 'hidden'
      start = [mix(from[0], 720, 0.42), 500]
      tone(470 + definition(c).quality * 28)
      let ok = await play('lift', field ? 340 : 425, (t) => {
        const f = 1 - (1 - t) ** 3,
          fade = smooth(clamp((t - 0.48) / 0.52))
        const x = mix(from[0], start[0], f),
          y = mix(from[1], start[1], f)
        copy.style.transform =
          'translate(' +
          x +
          'px,' +
          y +
          'px) rotate(' +
          angle * (1 - f) +
          'rad) scale(' +
          (0.97 + 0.06 * Math.sin(t * 3.14) - 0.91 * fade) +
          ')'
        copy.style.opacity = 1 - fade
        copy.style.filter = 'brightness(' + (1 + 3 * fade) + ')'
        if (fade) star(x, y, 66 * fade, col)
      })
      copy.remove()
      if (!ok) return false
    } else {
      start = [961, 280]
      if (!(await revealEnemy(c, start))) return false
    }
    if (
      !(await play(field ? 'deploy' : 'travel', field ? 315 : me ? 420 : 370, (t) =>
        trail(start, target, t, col, field ? 24 : me ? (start[0] < 720 ? -94 : 94) : 95),
      ))
    )
      return false
    if (field) {
      place(c, target, me)
      tone(625)
      return play('seal', 220, (t) => burst(target, t, col))
    }
    return true
  }
  async function impact(u, c, spent) {
    const targetsEnemy = definition(c).hostile ? u.me : !u.me
    const dest = center($(targetsEnemy ? 'enemy' : 'hero'))
    const col = aura(c.fn)
    const echoes = spent.map((z) => {
      const w = wards.get(z),
        from = w ? center(w) : dest
      if (w) {
        w.remove()
        wards.delete(z)
      }
      return { from, fn: z.fn }
    })
    const attacker = center($(u.me ? 'hero' : 'enemy'))
    tone(210 + definition(c).quality * 70)
    return play('impact', echoes.length ? 850 : 570, (t) => {
      if (definition(c).quality >= 4) {
        ctx.save()
        ctx.beginPath()
        ctx.rect(349, 60, 741, 529)
        ctx.clip()
        const pulse = Math.sin(Math.PI * t)
        if (definition(c).quality >= 5) {
          ctx.globalCompositeOperation = 'source-over'
          ctx.fillStyle = 'rgba(133,14,4,' + 0.54 * pulse + ')'
          ctx.fillRect(349, 60, 741, 529)
          ctx.globalCompositeOperation = 'lighter'
        }
        ctx.translate(...dest)
        ctx.rotate(t * 1.4)
        ctx.strokeStyle = col
        ctx.globalAlpha = pulse
        for (let i = 0; i < 3; i++) {
          const r = 75 + i * 25 + 50 * t
          ctx.beginPath()
          ctx.arc(0, 0, r, 0, Math.PI * 2)
          ctx.stroke()
        }
        for (let i = 0; i < 16; i++) {
          ctx.rotate(Math.PI / 8)
          if (definition(c).quality >= 5) stroke([95, 0], [245 + 40 * (i % 2), 0], 3, col, 0.75)
          else star(100 + 50 * t, 0, i % 2 ? 6 : 14, col)
        }
        ctx.restore()
      }
      burst(dest, clamp(t * 1.45), col, atk(c))
      for (const { from, fn: k } of echoes) {
        if (t < 0.4) trail(from, dest, t / 0.4, aura(k), -55)
        else if (['guard','dodge'].includes(CardBook.get(k).response)) burst(dest, (t - 0.4) / 0.6, aura(k))
        else if (t < 0.75) trail(dest, attacker, (t - 0.4) / 0.35, aura(k), -96)
        else burst(attacker, (t - 0.75) / 0.25, aura(k), true)
      }
    })
  }
  function expire() {
    if (!wards.size) return Promise.resolve(true)
    return play('return', 350, (t) => {
      for (let [c, w] of wards) {
        w.style.opacity = 1 - t
        if (!c.temp)
          trail(
            center(w),
            center($(w.classList.contains('hostile') ? 'enemy-hand' : 'ap')),
            t,
            aura(c.fn),
            -46,
          )
      }
    })
  }
  return { cast, impact, expire, clear }
})()
