// The job sheet as the server tells it. {sheet: {...}, state: {...}} opens it, {state} changes it, {colours: {line, list}}
// when a colour was noted, {pad: "a"} a button of the controller, {close: true}. Every word comes with the sheet.
// Nothing is worked out here: what is pressed goes to the server, and what it answers is drawn.
'use strict';
(() => {
  const shop = document.getElementById('shop'), chest = document.getElementById('chest'), card = document.getElementById('card');
  const str = (v) => (typeof v === 'string' || typeof v === 'number' ? String(v) : '');
  const list = (v) => (Array.isArray(v) ? v : []);
  const h = (tag, attrs, ...children) => {
    const el = document.createElement(tag);
    for (const [k, v] of Object.entries(attrs || {})) {
      if (v === null || v === undefined || v === false) continue;
      if (k === 'onclick') el.addEventListener('click', v); else if (k === 'style') el.style.cssText = v; else el.setAttribute(k, v === true ? '' : v);
    }
    el.append(...children.flat().filter((c) => c !== null && c !== undefined && c !== false));
    return el;
  };

  let sheet = null, state = {}, drawer = 'repair', row = 0, naming = -1, sure = false, pad = false, timer = 0, late = null;
  const post = (what, a, b) => {
    if (!sheet || typeof GetParentResourceName !== 'function') return;
    fetch(`https://${GetParentResourceName()}/do`, { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ id: sheet.id, what, a, b }) }).catch(() => {});
  };
  const word = (key) => str(sheet.words?.[key]);
  const fill = (text, n) => text.replace('{n}', () => n);
  const tin = (id) => list(sheet.palette).find((c) => c.id === id);
  // "#rrggbb" or nothing: it goes in a style.
  const hex = (c) => (c && /^#[0-9a-f]{6}$/i.test(c.hex) ? c.hex : '');

  // The rows of the open drawer: the numbers of its lines, or 'repair' and 'labour' in the first one.
  const rows = () => (drawer === 'repair' ? (sheet.repairPrice ? ['repair', 'labour'] : ['labour'])
    : list(sheet.lines).map((l, i) => i).filter((i) => sheet.lines[i].drawer === drawer));
  const here = () => rows()[row];
  const line = (i) => sheet.lines[i];
  const at = (i) => list(state.at)[i] || line(i).own;
  const changes = (id) => (id === 'repair' ? (state.repair ? 1 : 0) : list(sheet.lines).filter((l, i) => l.drawer === id && at(i) !== l.own).length);
  const called = (i, n) => {
    const c = line(i).colours && tin(line(i).colours[n - 1]);
    return (c ? str(c.label) : fill(word('option'), n)) + (n === line(i).own ? ` (${word('own').toLowerCase()})` : '');
  };

  function flush() { clearTimeout(timer); if (late) post('pick', late[0] + 1, late[1]); late = null; }
  function pick(i, n) {
    if (state.waiting || n < 1 || n > line(i).count || n === at(i)) return;
    if (late && late[0] !== i) flush();
    state.at[i] = n; late = [i, n]; draw();
    clearTimeout(timer); timer = setTimeout(flush, 90); // going through a row sends only where it ends
  }
  function labour(by) {
    const rule = sheet.labour || {}, n = Math.max(rule.min, Math.min(rule.max, Number(state.labour) + by * rule.step));
    if (!state.waiting && n !== state.labour) post('labour', n);
  }
  const repair = () => { if (!state.waiting && sheet.repairPrice) post('repair', !state.repair); };
  const fold = () => post('fold');
  const send = () => { flush(); post(state.waiting ? 'withdraw' : 'quote'); };
  function end() { if (sure) post('end'); else { sure = true; draw(); setTimeout(() => { sure = false; if (sheet) draw(); }, 3000); } }
  function open(id) { drawer = id; row = 0; naming = -1; draw(); }
  function note() { const i = here(); if (sheet.naming && typeof i === 'number' && line(i).colours) { naming = 0; draw(); } }
  function noted(n) { post('name', here() + 1, sheet.palette[n].id); naming = -1; draw(); }
  function change(by) {
    const i = here();
    if (i === 'repair') repair(); else if (i === 'labour') labour(by); else if (i !== undefined) pick(i, (at(i) - 1 + by + line(i).count) % line(i).count + 1);
  }

  const item = (i, n) => {
    const l = line(i), c = l.colours && tin(l.colours[n - 1]), paint = hex(c);
    return h('button', { class: ['item', l.colours && 'tin', l.colours && !paint && 'blank', n === l.own && 'own', n === at(i) && 'at'].filter(Boolean).join(' '),
      style: paint && `--c:${paint}`, title: called(i, n), tabindex: -1, onclick: () => pick(i, n) }, String(n));
  };
  function drawLine(i, k) {
    const on = k === row, l = line(i);
    return h('div', { class: `line${on ? ' on' : ''}${at(i) !== l.own ? ' changed' : ''}` },
      h('button', { tabindex: -1, onclick: () => { row = k; draw(); } }, h('span', {}, str(l.label)), h('span', { class: 'now' }, called(i, at(i))), h('span', { class: 'price' }, str(l.price))),
      on && h('div', { class: 'tray' }, Array.from({ length: l.count }, (_, n) => item(i, n + 1))),
      on && l.colours && sheet.naming && h('div', { class: 'foot' }, h('span', {}, tin(l.colours[at(i) - 1]) ? '' : word('unknown')), h('button', { class: 'small', tabindex: -1, onclick: note }, word('note'))));
  }
  function liner() {
    if (naming >= 0) {
      return h('div', { class: 'liner' }, h('div', { class: 'palette' }, h('h2', {}, word('colourTitle')),
        list(sheet.palette).map((c, n) => h('button', { class: n === naming && 'on', tabindex: -1, onclick: () => noted(n) }, h('span', { class: 'item tin', style: `--c:${hex(c)}` }), str(c.label))),
        h('button', { class: 'small', tabindex: -1, onclick: () => { naming = -1; draw(); } }, word('cancel'))));
    }
    if (drawer === 'repair') {
      return h('div', { class: 'liner' }, rows().map((id, k) => h('div', { class: `line${k === row ? ' on' : ''}${id === 'repair' && state.repair ? ' changed' : ''}` },
        id === 'repair'
          ? h('button', { tabindex: -1, onclick: () => { row = k; repair(); draw(); } }, h('span', {}, word('repairAll')), h('span', { class: 'now' }, state.repair ? '✓' : ''), h('span', { class: 'price' }, str(sheet.repairPrice)))
          : [h('button', { tabindex: -1, onclick: () => { row = k; draw(); } }, h('span', {}, word('labour')), h('span'), h('span', { class: 'price' }, str(state.labourText))),
            h('div', { class: 'step' }, h('button', { class: 'small', tabindex: -1, onclick: () => labour(-1) }, '−'), h('button', { class: 'small', tabindex: -1, onclick: () => labour(1) }, '+'))])),
        !sheet.repairPrice && h('p', { class: 'empty' }, word(typeof sheet.body === 'number' ? 'whole' : 'unread')));
    }
    const all = rows();
    return h('div', { class: 'liner' }, all.length ? all.map(drawLine) : h('p', { class: 'empty' }, word(sheet.readable ? 'none' : 'noLooks')));
  }
  function gauge(label, value, bad, share) {
    return h('div', { class: bad ? 'gauge bad' : 'gauge' }, h('strong', {}, value), label, share !== undefined && h('i', {}, h('b', { style: `width:${share}%` })));
  }
  function hints() {
    const key = (k, p, text) => h('span', {}, h('kbd', {}, pad ? p : k), word(text));
    const i = here();
    return h('div', { class: 'keys' }, key('Q E', 'LB RB', 'hintDrawer'), key('↑ ↓', '↑ ↓', 'hintMove'), key('← →', '← →', 'hintChange'),
      sheet.naming && typeof i === 'number' && line(i).colours && key('C', 'X', 'note'), drawer === 'repair' && key('Del', 'X', 'end'),
      key('Enter', 'Y', state.waiting ? 'withdraw' : 'hintSend'), key('Esc', 'B', 'hintFold'));
  }
  function draw() {
    const tray = chest.querySelector('.liner')?.scrollTop || 0;
    row = Math.max(0, Math.min(row, rows().length - 1));
    shop.className = state.waiting ? 'waiting' : '';
    const body = typeof sheet.body === 'number' ? sheet.body : null;
    chest.replaceChildren(
      h('div', { class: 'lid' }, h('h1', {}, str(sheet.vehicle) || word('sheet')), h('p', {}, h('span', {}, str(sheet.client)), sheet.papers && h('span', {}, str(sheet.papers))),
        body !== null && h('div', { class: 'gauges' }, gauge(word('body'), `${body}%`, body < 100, body), gauge(word('windows'), str(sheet.windows), sheet.windows > 0), gauge(word('doors'), str(sheet.doors), sheet.doors > 0))),
      h('div', { class: 'drawers' }, list(sheet.drawers).map((d) => h('div', { class: d.id === drawer ? 'drawer open' : 'drawer' },
        h('button', { class: 'front', tabindex: -1, onclick: () => open(d.id) }, h('span', { class: 'tape' }, str(d.label)), changes(d.id) > 0 && h('em', {}, String(changes(d.id)))),
        d.id === drawer && liner()))),
      hints());
    const now = chest.querySelector('.liner');
    if (now) { now.scrollTop = tray; now.querySelector('.line.on, .palette .on')?.scrollIntoView({ block: 'nearest' }); now.querySelector('.item.at')?.scrollIntoView({ block: 'nearest' }); }
    const bill = list(state.bill);
    card.replaceChildren(
      h('h2', {}, word('sheet')),
      h('ul', {}, bill.length ? bill.map((b) => h('li', {}, h('span', {}, str(b.label)), h('span', {}, str(b.price)))) : h('li', { class: 'none' }, word('empty')),
        bill.length > 0 && h('li', {}, h('span', {}, word('labour')), h('span', {}, str(state.labourText)))),
      h('div', { class: 'total' }, word('total'), h('strong', {}, str(state.total))),
      h('p', { class: state.told ? 'say told' : 'say' }, state.waiting ? word('waiting') : str(state.told) || (state.fitting ? word('fitting') : str(state.wheel))),
      h('button', { class: 'go', tabindex: -1, disabled: !state.waiting && (!state.ready || state.fitting), onclick: send }, word(state.waiting ? 'withdraw' : 'send')),
      h('div', { class: 'two' }, h('button', { tabindex: -1, onclick: fold }, word('fold')), h('button', { class: sure && 'sure', tabindex: -1, onclick: end }, word(sure ? 'sure' : 'end'))));
  }

  function press(k) {
    if (naming >= 0) {
      const n = list(sheet.palette).length, by = { left: -1, right: 1, up: -4, down: 4 }[k];
      if (by) { naming = Math.max(0, Math.min(n - 1, naming + by)); draw(); } else if (k === 'a' || k === 'enter') noted(naming); else if (k === 'b') { naming = -1; draw(); }
      return;
    }
    const ids = list(sheet.drawers).map((d) => d.id), d = ids.indexOf(drawer);
    if (k === 'b') return fold();
    if (k === 'y' || k === 'enter') return send();
    if (state.waiting) return;
    if (k === 'lb' || k === 'rb') open(ids[(d + (k === 'rb' ? 1 : ids.length - 1)) % ids.length]);
    else if (k === 'up' || k === 'down') { row += k === 'down' ? 1 : -1; draw(); }
    else if (k === 'left' || k === 'right') change(k === 'right' ? 1 : -1);
    else if (k === 'a') { if (here() === 'repair') repair(); }
    else if (k === 'x') { if (drawer === 'repair') end(); else note(); }
    else if (k === 'c') note();
    else if (k === 'delete') end();
  }
  const KEYS = { arrowup: 'up', arrowdown: 'down', arrowleft: 'left', arrowright: 'right', q: 'lb', e: 'rb', pageup: 'lb', pagedown: 'rb', enter: 'enter', escape: 'b', ' ': 'a', c: 'c', delete: 'delete' };
  addEventListener('keydown', (e) => {
    const k = KEYS[e.key.toLowerCase()];
    if (!sheet || !k || (e.repeat && !k.match(/up|down|left|right/))) return;
    e.preventDefault(); pad = false; press(k);
  });
  addEventListener('message', (e) => {
    const m = e.data;
    if (!m || typeof m !== 'object') return;
    if (m.close) { flush(); sheet = null; shop.hidden = true; chest.replaceChildren(); card.replaceChildren(); return; }
    if (m.sheet) {
      if (shop.dataset.id !== String(m.sheet.id)) { drawer = 'repair'; row = 0; }
      sheet = m.sheet; sheet.lines = list(sheet.lines); naming = -1; sure = false; shop.dataset.id = sheet.id; shop.hidden = false;
    }
    if (!sheet) return;
    if (m.colours && line(m.colours.line - 1)) line(m.colours.line - 1).colours = list(m.colours.list);
    if (m.state) { state = m.state; state.at = list(state.at); if (late) state.at[late[0]] = late[1]; }
    if (m.pad) { pad = true; press(m.pad); return; }
    draw();
  });
  if (typeof GetParentResourceName === 'function') fetch(`https://${GetParentResourceName()}/ready`, { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: '{}' }).catch(() => {});
})();
