const root = document.getElementById('jobs')
const S = { labels: {}, data: null, sure: null }

const t = (key, ...args) => {
  let text = S.labels[key] ?? key
  for (const a of args) text = text.replace('%s', a)
  return text
}

function h(tag, props, ...kids) {
  const el = document.createElement(tag)
  for (const [k, v] of Object.entries(props || {})) {
    if (v === undefined || v === null || v === false) continue
    if (k === 'class') el.className = v
    else if (k === 'text') el.textContent = v
    else if (k.startsWith('on')) el.addEventListener(k.slice(2), v)
    else el[k] = v
  }
  for (const kid of kids.flat()) if (kid !== null && kid !== undefined && kid !== false) el.append(kid)
  return el
}

async function post(name, data = {}) {
  try {
    const res = await fetch(`https://${GetParentResourceName()}/${name}`, { method: 'POST', body: JSON.stringify(data) })
    return (await res.json()) || {}
  } catch {
    return { ok: false, err: 'err_generic' }
  }
}

let toastText = ''
function render() {
  const d = S.data
  const list = d.jobs.map(j => h('div', { class: j.active ? 'job on' : 'job' },
    h('div', { class: 'name' }, h('b', { text: j.label }), h('span', { text: j.gradeLabel || '' })),
    j.active ? h('span', { class: 'badge', text: t('jobs_active') }) : h('button', { class: 'btn primary', text: t('jobs_switch'), onclick: () => act('switch', j.name) }),
    d.canQuit && j.name !== d.jobs[0].name ? (S.sure === j.name
      ? h('button', { class: 'btn red sure', text: t('jobs_yes'), title: t('jobs_sure', j.label), onclick: () => act('quit', j.name) })
      : h('button', { class: 'btn red', text: t('jobs_quit'), onclick: () => { S.sure = j.name; render() } })) : null))
  root.replaceChildren(h('div', { class: 'box' },
    h('div', { class: 'top' }, h('h2', { text: t('jobs_title') }), h('span', { class: 'dim', text: t('jobs_slots', d.held, d.max) })),
    toastText ? h('div', { class: 'toast', text: toastText }) : null,
    h('div', { class: 'list' }, list),
    h('div', { class: 'foot' }, h('button', { class: 'btn', text: t('jobs_close'), onclick: () => post('close') }))))
}

async function act(kind, name) {
  S.sure = null
  const res = await post(kind, { name })
  if (res.ok) { S.data = res; toastText = '' }
  else toastText = res.err === 'job_cooldown' ? t('job_cooldown', res.wait) : t(res.err || 'err_generic')
  render()
}

window.addEventListener('message', e => {
  const m = e.data
  if (m.action === 'open') { S.labels = m.labels; S.data = m.data; S.sure = null; toastText = ''; root.hidden = false; render() }
  else if (m.action === 'hide') { root.hidden = true }
})
document.addEventListener('keydown', e => { if (e.key === 'Escape' && !root.hidden) post('close') })
root.addEventListener('mousedown', e => { if (e.target === root) post('close') })
