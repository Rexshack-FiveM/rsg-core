// Notification toasts and the history/settings panel. Everything is built with the DOM (no innerHTML); text only ever goes in as textContent.
(() => {
  'use strict'
  const NS = 'http://www.w3.org/2000/svg'
  const POSITIONS = ['top-right', 'top-left', 'top', 'bottom-right', 'bottom-left', 'bottom']
  const ICONS = {
    info: [['circle', { cx: 12, cy: 12, r: 9 }], ['path', { d: 'M12 11v5M12 8h.01' }]],
    success: [['circle', { cx: 12, cy: 12, r: 9 }], ['path', { d: 'M8 12.5l3 3 5-6' }]],
    warn: [['path', { d: 'M12 3l10 18H2z' }], ['path', { d: 'M12 10v5M12 18h.01' }]],
    error: [['circle', { cx: 12, cy: 12, r: 9 }], ['path', { d: 'M9 9l6 6M15 9l-6 6' }]],
    close: [['path', { d: 'M6 6l12 12M18 6L6 18' }]],
    bell: [['path', { d: 'M6 16v-5a6 6 0 0112 0v5l2 2H4z' }], ['path', { d: 'M10 21h4' }]],
    money: [['circle', { cx: 12, cy: 12, r: 9 }], ['path', { d: 'M14.5 9.5c-.5-1-1.5-1.5-2.5-1.5-1.4 0-2.5.8-2.5 2s1 1.7 2.5 2 2.5.8 2.5 2-1.1 2-2.5 2c-1 0-2-.5-2.5-1.5M12 6v2M12 16v2' }]],
    car: [['path', { d: 'M5 16v-4l2-5h10l2 5v4M3 16h18M7 19v-3M17 19v-3' }]],
    home: [['path', { d: 'M3 11l9-7 9 7M5.5 9.5V20h13V9.5M10 20v-6h4v6' }]],
    briefcase: [['rect', { x: 3, y: 7, width: 18, height: 13, rx: 2 }], ['path', { d: 'M9 7V5h6v2M3 13h18' }]],
    heart: [['path', { d: 'M12 20s-8-5-8-11a4.5 4.5 0 018-2.8A4.5 4.5 0 0120 9c0 6-8 11-8 11z' }]],
    phone: [['rect', { x: 7, y: 3, width: 10, height: 18, rx: 2 }], ['path', { d: 'M11 18h2' }]],
    mail: [['rect', { x: 3, y: 5, width: 18, height: 14, rx: 2 }], ['path', { d: 'M3 7l9 6 9-6' }]],
    lock: [['rect', { x: 5, y: 11, width: 14, height: 10, rx: 2 }], ['path', { d: 'M8 11V8a4 4 0 018 0v3' }]],
    star: [['path', { d: 'M12 3l2.7 5.6 6.1.9-4.4 4.3 1 6.1L12 17l-5.4 2.9 1-6.1L3.2 9.5l6.1-.9z' }]],
    shield: [['path', { d: 'M12 3l8 3v6c0 5-3.5 8-8 9-4.5-1-8-4-8-9V6z' }]],
  }

  const root = document.getElementById('notify')
  const panel = document.getElementById('nhist')
  const S = { labels: {}, cfg: { position: 'top-right', sound: true, dnd: false }, max: 5, histMax: 50, stack: true, history: [], items: new Map(), uid: 0, open: false }
  const t = key => S.labels[key] ?? key

  function el(tag, props, ...kids) {
    const e = document.createElement(tag)
    for (const [k, v] of Object.entries(props || {})) {
      if (v === undefined || v === null || v === false) continue
      if (k === 'class') e.className = v
      else if (k === 'text') e.textContent = v
      else if (k.startsWith('on')) e.addEventListener(k.slice(2), v)
      else e.setAttribute(k, v === true ? '' : v)
    }
    for (const kid of kids.flat()) if (kid !== null && kid !== undefined && kid !== false) e.append(kid)
    return e
  }

  function icon(name) {
    const svg = document.createElementNS(NS, 'svg')
    for (const [k, v] of Object.entries({ viewBox: '0 0 24 24', fill: 'none', stroke: 'currentColor', 'stroke-width': 1.8, 'stroke-linecap': 'round', 'stroke-linejoin': 'round', 'aria-hidden': 'true' })) svg.setAttribute(k, v)
    for (const [tag, attrs] of ICONS[name] || ICONS.bell) {
      const n = document.createElementNS(NS, tag)
      for (const [k, v] of Object.entries(attrs)) n.setAttribute(k, v)
      svg.append(n)
    }
    return svg
  }

  async function post(name, data = {}) {
    try { await fetch(`https://${GetParentResourceName()}/${name}`, { method: 'POST', body: JSON.stringify(data) }) } catch { /* the game closed the page */ }
  }

  const posOf = n => (POSITIONS.includes(n.position) ? n.position : S.cfg.position)
  const keyOf = n => `${n.type}|${n.title || ''}|${n.description || ''}`
  const stackEl = pos => root.querySelector(`.stack.pos-${pos}`) || root.appendChild(el('div', { class: `stack pos-${pos}` }))

  function remember(n) {
    S.history.unshift({ type: n.type, icon: n.icon, title: n.title, description: n.description, ts: Date.now() })
    if (S.history.length > S.histMax) S.history.length = S.histMax
    if (S.open) renderPanel()
  }

  function fill(it) {
    const n = it.n, p = it.parts
    it.el.className = `n type-${n.type}${it.shown ? ' in' : ''}`
    it.el.setAttribute('role', n.type === 'error' || n.type === 'warn' ? 'alert' : 'status')
    p.ico.replaceChildren(icon(n.icon || n.type))
    p.tag.textContent = t(`notify_type_${n.type}`)
    p.title.textContent = n.title || ''; p.title.hidden = !n.title
    p.desc.textContent = n.description || ''; p.desc.hidden = !n.description
    p.count.textContent = it.count > 1 ? `\u00d7${it.count}` : ''; p.count.hidden = it.count < 2
  }

  function arm(it) {
    clearTimeout(it.timer)
    const n = it.n, b = it.parts.bar
    const det = typeof n.value === 'number'
    b.classList.toggle('det', det)
    b.hidden = !(det || (n.progress && n.duration > 0))
    b.style.animation = 'none'
    void b.offsetWidth
    if (det) b.style.transform = `scaleX(${n.value / 100})`
    else { b.style.transform = ''; if (n.duration > 0) b.style.animation = `nshrink ${n.duration}ms linear forwards` }
    let life = n.duration > 0 ? n.duration : 0
    if (det && n.value >= 100 && !life) life = 2500
    if (life > 0) it.timer = setTimeout(() => close(it), life)
  }

  function close(it) {
    if (!S.items.delete(it.uid)) return
    clearTimeout(it.timer)
    it.el.classList.remove('in')
    it.el.classList.add('out')
    setTimeout(() => it.el.remove(), 220)
  }

  function create(n) {
    const it = { uid: ++S.uid, n, pos: posOf(n), key: keyOf(n), count: 1, shown: false }
    const parts = it.parts = {
      ico: el('span', { class: 'ico' }),
      tag: el('span', { class: 'tag' }),
      count: el('span', { class: 'cnt' }),
      title: el('b', { class: 'ttl' }),
      desc: el('div', { class: 'dsc' }),
      bar: el('i', { class: 'bar' }),
    }
    it.el = el('div', { class: 'n' },
      parts.ico,
      el('div', { class: 'body' }, el('div', { class: 'meta' }, parts.tag, parts.count), parts.title, parts.desc),
      el('button', { class: 'x', type: 'button', title: t('notify_dismiss'), 'aria-label': t('notify_dismiss'), onclick: () => close(it) }, icon('close')),
      el('div', { class: 'track' }, parts.bar))
    S.items.set(it.uid, it)
    fill(it)
    stackEl(it.pos).append(it.el)
    requestAnimationFrame(() => { it.shown = true; it.el.classList.add('in') })
    // Past the limit for this corner the oldest goes.
    const same = [...S.items.values()].filter(x => x.pos === it.pos)
    for (const old of same.slice(0, Math.max(0, same.length - S.max))) close(old)
    arm(it)
  }

  function show(n) {
    remember(n)
    if (n.quiet) return
    let it
    if (n.id) it = [...S.items.values()].find(x => x.n.id === n.id)
    else if (S.stack) it = [...S.items.values()].find(x => !x.n.id && x.key === keyOf(n) && x.pos === posOf(n))
    if (!it) return create(n)
    it.count = n.id ? 1 : it.count + 1
    it.n = n; it.key = keyOf(n)
    fill(it); arm(it)
  }

  function update(id, patch) {
    const it = [...S.items.values()].find(x => x.n.id === id)
    if (!it) {
      if (patch.title || patch.description) show({ type: 'info', duration: 5000, ...patch, id })
      return
    }
    for (const k of ['title', 'description', 'type', 'icon', 'duration', 'progress', 'value']) if (patch[k] !== undefined) it.n[k] = patch[k]
    it.key = keyOf(it.n)
    fill(it); arm(it)
  }

  // ----- history and settings panel -----
  function setting(key, value) { S.cfg[key] = value; post('notifySetting', { key, value }) }

  function renderPanel() {
    const rows = S.history.map(h => el('li', { class: `h type-${h.type}` },
      el('span', { class: 'ico' }, icon(h.icon || h.type)),
      el('div', { class: 'body' },
        el('div', { class: 'meta' }, el('span', { class: 'tag', text: t(`notify_type_${h.type}`) }), el('time', { text: new Date(h.ts).toLocaleTimeString([], { hour: '2-digit', minute: '2-digit' }) })),
        h.title ? el('b', { class: 'ttl', text: h.title }) : null,
        h.description ? el('div', { class: 'dsc', text: h.description }) : null)))
    panel.replaceChildren(el('div', { class: 'box' },
      el('div', { class: 'top' }, el('h2', { text: t('notify_title') }),
        el('button', { class: 'btn', type: 'button', text: t('notify_clear'), onclick: () => { S.history = []; renderPanel() } })),
      el('div', { class: 'opts' },
        el('label', { class: 'row' }, el('span', { text: t('notify_position') }),
          el('select', { onchange: e => setting('position', e.target.value) },
            POSITIONS.map(p => el('option', { value: p, selected: p === S.cfg.position, text: t(`notify_pos_${p.replace('-', '_')}`) })))),
        el('label', { class: 'row chk' }, el('input', { type: 'checkbox', checked: S.cfg.sound, onchange: e => setting('sound', e.target.checked) }), el('span', { text: t('notify_sound') })),
        el('label', { class: 'row chk' }, el('input', { type: 'checkbox', checked: S.cfg.dnd, onchange: e => setting('dnd', e.target.checked) }), el('span', { text: t('notify_dnd') }))),
      rows.length ? el('ul', { class: 'hist' }, rows) : el('p', { class: 'empty', text: t('notify_empty') }),
      el('div', { class: 'foot' }, el('button', { class: 'btn primary', type: 'button', text: t('notify_close'), onclick: () => post('notifyClose') }))))
  }

  function setPanel(open) {
    S.open = open
    panel.hidden = !open
    if (open) renderPanel()
  }

  window.addEventListener('message', e => {
    const m = e.data
    if (!m || typeof m.action !== 'string') return
    switch (m.action) {
      case 'notifyConfig':
        S.labels = m.labels || S.labels
        S.cfg = { ...S.cfg, ...(m.cfg || {}) }
        S.max = m.max || S.max; S.histMax = m.history || S.histMax; S.stack = m.stack !== false
        if (S.open) renderPanel()
        break
      case 'notify': if (m.n && typeof m.n === 'object') show(m.n); break
      case 'notifyUpdate': if (m.n && typeof m.id === 'string') update(m.id, m.n); break
      case 'notifyDismiss': { const it = [...S.items.values()].find(x => x.n.id === m.id); if (it) close(it); break }
      case 'notifyClear': for (const it of [...S.items.values()]) close(it); break
      case 'notifyVisible': root.hidden = m.visible === false; break
      case 'notifyPanel': setPanel(m.open === true); break
    }
  })
  document.addEventListener('keydown', e => { if (e.key === 'Escape' && S.open) post('notifyClose') })
  panel.addEventListener('mousedown', e => { if (e.target === panel) post('notifyClose') })
  post('notifyReady')
})()
