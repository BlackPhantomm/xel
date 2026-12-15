// The inventory: one window with the details of the chosen item, your slots and, when something is
// open, its slots beside them.
// The page never changes a slot by itself: it asks, and draws the `inventory` message that comes back.
'use strict';

(() => {
  const { t, h, text, list, number } = UI;
  const root = document.getElementById('inventory');
  const dragLayer = document.getElementById('drag');
  const COLUMNS = 5;

  let data = null; // {player, other, nearby}
  const trays = {}; // side -> {el, grid, slots, ...}
  let details = null;
  let at = { side: 'player', slot: 1 }; // the chosen slot
  let panel = ''; // '', split, give, destroy
  let amount = 1;
  let carry = null; // {side, slot, count}: picked up with the keyboard or a controller
  let drag = null;
  let pending = false;
  let error = '';

  const layer = UI.layer(root, 10, { key: onKey, letter: onLetter, focus: () => focusSlot() });

  const inv = (side) => (side === 'other' ? data?.other : data?.player);
  const itemAt = (side, slot) => inv(side)?.items.find((i) => i.slot === slot) ?? null;
  const chosen = () => itemAt(at.side, at.slot);
  const otherSide = (side) => (side === 'player' ? 'other' : 'player');

  // ---------------------------------------------------------------- trays

  function buildTray(side) {
    const tray = {
      title: h('h2'),
      used: h('span', { class: 'used' }),
      fill: h('i'),
      grid: h('div', { class: 'slots', role: 'group' }),
      slots: [],
      drawn: [],
    };
    tray.gauge = h('div', { class: 'gauge', 'aria-hidden': 'true' }, tray.fill);
    tray.el = h('section', { class: 'tray', 'data-side': side },
      h('header', {}, tray.title, tray.used, tray.gauge), tray.grid);
    return tray;
  }

  function buildSlot(side, slot) {
    const button = h('button', { class: 'slot', 'data-side': side, 'data-slot': slot });
    button.addEventListener('focus', () => pick(side, slot));
    button.addEventListener('click', (e) => onSlotClick(e, side, slot));
    button.addEventListener('dblclick', () => { if (side === 'player') use(); });
    button.addEventListener('contextmenu', (e) => { e.preventDefault(); pick(side, slot); focusActions(); });
    button.addEventListener('pointerdown', (e) => onGrab(e, side, slot));
    return button;
  }

  const tag = (item, n) => h('span', { class: 'tag' },
    icon(itemIcon(item.name)),
    n > 1 ? h('b', {}, UI.count(n)) : null,
    h('span', { class: 'name' }, text(item.label) || text(item.name)));

  function drawTray(side) {
    const tray = trays[side];
    const box = inv(side);
    tray.title.textContent = text(box.label) || t('inventory_title');
    tray.used.textContent = t('inventory_weight', { used: UI.weight(box.weight), max: UI.weight(box.maxWeight) });
    const load = box.maxWeight > 0 ? Math.min(1, box.weight / box.maxWeight) : 0;
    tray.fill.style.transform = `scaleX(${load})`;
    tray.gauge.dataset.level = load >= 0.98 ? 'full' : load >= 0.85 ? 'high' : 'fine';
    while (tray.slots.length < box.slots) {
      const button = buildSlot(side, tray.slots.length + 1);
      tray.slots.push(button);
      tray.grid.append(button);
    }
    while (tray.slots.length > box.slots) { tray.slots.pop().remove(); tray.drawn.pop(); }
    tray.slots.forEach((button, i) => {
      const item = itemAt(side, i + 1);
      const left = item && carry?.side === side && carry.slot === i + 1 ? item.count - carry.count : item?.count;
      const key = item ? `${item.name}|${item.label}|${left}|${item.usable}` : '';
      if (tray.drawn[i] === key) return;
      tray.drawn[i] = key;
      button.replaceChildren(...(item ? [tag(item, left)] : []));
      button.setAttribute('aria-label', item ? `${text(item.label)}, ${item.count}` : t('inventory_slot_empty'));
      button.toggleAttribute('data-gone', left === 0);
    });
  }

  function drawMarks() {
    for (const side of Object.keys(trays)) {
      trays[side].slots.forEach((button, i) => {
        const here = at.side === side && at.slot === i + 1;
        button.toggleAttribute('data-cur', here);
        const held = button.querySelector('.held');
        if (here && carry) {
          if (!held) button.append(h('span', { class: 'held' }, tag(itemAt(carry.side, carry.slot), carry.count)));
        } else held?.remove();
      });
    }
  }

  // ---------------------------------------------------------------- details and actions

  const actions = () => {
    const item = chosen();
    if (!item) return [];
    const mine = at.side === 'player';
    const there = data[otherSide(at.side)];
    return [
      mine && item.usable ? ['use', t('inventory_use'), use] : null,
      ['secondary', t('inventory_move'), () => pickUp()],
      there ? ['send', mine ? t('inventory_put_in', { label: text(there.label) }) : t('inventory_take'), () => send(item.count)] : null,
      item.count > 1 ? ['split', t('inventory_split'), () => openPanel('split', Math.floor(item.count / 2))] : null,
      mine ? ['give', t('inventory_give'), () => openPanel('give', 1)] : null,
      mine ? ['destroy', t('inventory_destroy'), () => openPanel('destroy', item.count)] : null,
    ].filter(Boolean);
  };

  function drawDetails() {
    const item = chosen();
    const parts = [];
    const warning = error ? h('p', { class: 'error', role: 'alert' }, error) : null;
    if (carry) {
      const held = itemAt(carry.side, carry.slot);
      parts.push(...describe(held, carry.count), h('p', { class: 'say' }, t('inventory_moving', { label: text(held.label) })), warning,
        h('div', { class: 'actions' }, action('secondary', t('inventory_place'), putDown), action('back', t('inventory_back'), dropCarry)));
    } else if (!item) parts.push(h('p', { class: 'say empty' }, t('inventory_pick')), warning);
    else if (panel) parts.push(...describe(item, item.count), warning, ...drawPanel(item));
    else {
      parts.push(...describe(item, item.count), warning,
        h('div', { class: 'actions' }, actions().map(([key, label, run]) => action(key, label, run))));
    }
    details.replaceChildren(...parts.filter(Boolean));
  }

  const action = (key, label, run) => h('button', { class: 'action', 'data-action': key, onclick: run }, label, UI.cap(key));

  function describe(item, n) {
    const rows = [
      n > 1 ? [t('inventory_count'), UI.count(n)] : null,
      item.weight > 0 ? [t(n > 1 ? 'inventory_each' : 'inventory_one'), UI.weight(item.weight)] : null,
      item.weight > 0 && n > 1 ? [t('inventory_total'), UI.weight(item.weight * n)] : null,
      ...extras(item.metadata),
    ].filter(Boolean);
    return [
      h('div', { class: 'what' }, h('h2', {}, text(item.label) || text(item.name)), icon(itemIcon(item.name))),
      text(item.description) ? h('p', { class: 'about' }, text(item.description)) : null,
      rows.length > 0 && h('dl', {}, rows.map(([name, value]) => h('div', {}, h('dt', {}, name), h('dd', {}, value)))),
    ];
  }

  // Item data a script put there, such as a serial number. Only plain values, and only those with a
  // string `meta_<key>`: the rest is the script's own business.
  function extras(metadata) {
    if (!metadata || typeof metadata !== 'object') return [];
    return Object.entries(metadata)
      .filter(([key, value]) => UI.has(`meta_${key}`) && ['string', 'number'].includes(typeof value))
      .slice(0, 6).map(([key, value]) => [t(`meta_${key}`), String(value)]);
  }

  function drawPanel(item) {
    const there = data[otherSide(at.side)];
    const parts = [];
    if (panel === 'split') {
      const free = freeSlot(at.side);
      parts.push(stepper(item.count - 1), h('div', { class: 'actions' },
        h('button', { class: 'action strong', onclick: () => splitOff(), disabled: !free }, t('inventory_split_do', { n: UI.count(amount) })),
        there ? h('button', { class: 'action', onclick: () => send(amount) }, at.side === 'player'
          ? t('inventory_put_in_n', { n: UI.count(amount), label: text(there.label) }) : t('inventory_take_n', { n: UI.count(amount) })) : null));
      if (!free) parts.push(h('p', { class: 'say' }, t('inventory_no_room', { label: text(inv(at.side).label) })));
    } else if (panel === 'give') {
      if (!data.nearby.length) parts.push(h('p', { class: 'say' }, t('inventory_give_nobody')));
      else {
        if (item.count > 1) parts.push(stepper(item.count));
        parts.push(h('p', { class: 'say' }, t('inventory_give_to', { n: UI.count(amount) })),
          h('div', { class: 'actions people' }, data.nearby.map((person) => h('button', { class: 'action strong', onclick: () => give(person.id) },
            h('span', { class: 'who' }, text(person.name)), h('span', { class: 'id' }, t('hud_id', { id: text(person.id) }))))));
      }
    } else if (panel === 'destroy') {
      if (item.count > 1) parts.push(stepper(item.count));
      parts.push(h('p', { class: 'say' }, t('inventory_destroy_text')),
        h('div', { class: 'actions' }, h('button', { class: 'action danger', onclick: destroy }, t('inventory_destroy_do', { n: UI.count(amount) }))));
    }
    parts.push(h('div', { class: 'actions' }, action('back', t('inventory_back'), closePanel)));
    return parts;
  }

  // An amount from 1 to max. Left and right change it on the field itself, so a controller can too.
  function stepper(max) {
    const set = (n, from) => {
      amount = Math.max(1, Math.min(max, n || 1));
      const label = from?.getAttribute?.('data-step');
      drawDetails();
      UI.focus(details.querySelector(`[data-step="${label ?? 'field'}"]`));
    };
    const field = h('input', {
      type: 'text', inputmode: 'numeric', maxlength: 7, value: String(amount), 'data-step': 'field', 'aria-label': t('inventory_count'),
      onchange: () => set(parseInt(field.value, 10)),
      onfocus: () => field.select(),
    });
    field.onAct = (act) => {
      const typed = Math.max(1, Math.min(max, parseInt(field.value, 10) || 1));
      if (act === 'left') set(typed - 1);
      else if (act === 'right') set(typed + 1);
      else if (act === 'page_up') set(typed + 10);
      else if (act === 'page_down') set(typed - 10);
      else if (act === 'accept' && UI.input !== 'pad') {
        set(typed);
        UI.step(root, 'down');
      } else return false;
      return true;
    };
    const turn = (picture, label, by, key) => h('button', { class: 'turn', 'aria-label': label, 'data-step': key, tabindex: -1, onclick: () => set(amount + by, field) }, picture);
    return h('div', { class: 'stepper' },
      turn('−', t('inventory_less'), -1), field, turn('+', t('inventory_more'), 1),
      h('button', { class: 'all', 'data-step': 'all', onclick: (e) => set(max, e.currentTarget) }, t('inventory_all')));
  }

  // ---------------------------------------------------------------- choosing

  function pick(side, slot) {
    if (at.side === side && at.slot === slot) return;
    at = { side, slot };
    if (!pending) error = '';
    panel = '';
    drawMarks();
    drawDetails();
  }

  function focusSlot() {
    UI.focus(trays[at.side]?.slots[at.slot - 1]);
  }

  function focusActions() {
    if (!UI.focus(details.querySelector('.action'))) focusSlot();
  }

  function openPanel(name, n) {
    if (!chosen()) return;
    error = '';
    panel = name;
    amount = Math.max(1, n);
    drawDetails();
    UI.focus(details.querySelector('[data-step="field"]') ?? details.querySelector('.action'));
  }

  function closePanel() {
    const last = panel;
    panel = '';
    error = '';
    drawDetails();
    UI.focus(details.querySelector(`[data-action="${last}"]`) ?? details.querySelector('.action'));
  }

  // ---------------------------------------------------------------- requests

  async function request(route, body, then) {
    if (pending) return;
    pending = true;
    error = '';
    root.dataset.pending = '';
    const answer = await UI.post(route, body);
    pending = false;
    delete root.dataset.pending;
    if (!layer.open) return;
    if (answer.ok) { panel = ''; then?.(); } else error = UI.errorText(answer.error);
    drawAll();
  }

  function use() {
    const item = chosen();
    if (at.side !== 'player' || !item?.usable) return;
    request('inventoryUse', { slot: item.slot });
  }

  function give(target) {
    request('inventoryGive', { slot: at.slot, count: amount, target });
  }

  function destroy() {
    request('inventoryDestroy', { slot: at.slot, count: amount });
  }

  function move(from, to, n, follow) {
    if (from.side === to.side && from.slot === to.slot) return;
    request('inventoryMove', { from: from.side, fromSlot: from.slot, to: to.side, toSlot: to.slot, count: n },
      () => { if (follow) at = { side: to.side, slot: to.slot }; });
  }

  function freeSlot(side) {
    const box = inv(side);
    const taken = new Set(box.items.map((i) => i.slot));
    for (let slot = 1; slot <= box.slots; slot += 1) if (!taken.has(slot)) return slot;
    return 0;
  }

  // Where an item lands when only the side was chosen: on the same thing if there is some, else in a free slot.
  function landing(side, item) {
    const same = (a, b) => JSON.stringify(list(a).length || !a ? null : a) === JSON.stringify(list(b).length || !b ? null : b);
    return inv(side).items.find((i) => i.name === item.name && same(i.metadata, item.metadata))?.slot || freeSlot(side);
  }

  function send(n, from = at) {
    const item = itemAt(from.side, from.slot);
    const side = otherSide(from.side);
    if (!item || !data[side]) return;
    const slot = landing(side, item);
    if (slot) move({ ...from }, { side, slot }, n, false);
    else { error = t('inventory_no_room', { label: text(inv(side).label) }); drawDetails(); }
  }

  function splitOff() {
    const slot = freeSlot(at.side);
    if (slot) move({ ...at }, { side: at.side, slot }, amount, true);
  }

  // ---------------------------------------------------------------- carrying with the keyboard or a controller

  function pickUp() {
    const item = chosen();
    if (!item || pending) return;
    carry = { ...at, count: item.count };
    panel = '';
    error = '';
    drawAll();
    focusSlot();
  }

  function dropCarry() {
    if (!carry) return;
    at = { side: carry.side, slot: carry.slot };
    carry = null;
    drawAll();
    focusSlot();
  }

  function putDown() {
    const from = carry;
    if (!from) return;
    carry = null;
    const to = { ...at };
    drawAll();
    focusSlot();
    move(from, to, from.count, true);
  }

  // ---------------------------------------------------------------- mouse

  function onSlotClick(e, side, slot) {
    pick(side, slot);
    if (carry) putDown();
    else if (e.shiftKey && itemAt(side, slot)) send(itemAt(side, slot).count);
  }

  // Own drag and drop on pointer events: the browser's is not reliable in a page composed over a game.
  function onGrab(e, side, slot) {
    const item = itemAt(side, slot);
    if (e.button !== 0 || !item || carry || pending) return;
    drag = { side, slot, x: e.clientX, y: e.clientY, count: e.shiftKey ? Math.ceil(item.count / 2) : item.count, live: false, over: null };
  }

  function dropTarget(x, y) {
    const el = document.elementFromPoint(x, y);
    const slot = el?.closest?.('.slot');
    if (slot) return { side: slot.dataset.side, slot: Number(slot.dataset.slot), el: slot };
    const tray = el?.closest?.('.tray');
    return tray ? { side: tray.dataset.side, slot: 0, el: tray } : null;
  }

  function endDrag() {
    drag?.over?.el.removeAttribute('data-over');
    if (drag?.live) trays[drag.side]?.slots[drag.slot - 1]?.removeAttribute('data-dragged');
    dragLayer.replaceChildren();
    drag = null;
  }

  window.addEventListener('pointermove', (e) => {
    if (!drag) return;
    if (!drag.live) {
      if (Math.hypot(e.clientX - drag.x, e.clientY - drag.y) < 6) return;
      const item = itemAt(drag.side, drag.slot);
      if (!item) { endDrag(); return; }
      drag.live = true;
      const from = trays[drag.side].slots[drag.slot - 1];
      from.setAttribute('data-dragged', '');
      pick(drag.side, drag.slot);
      drag.ghost = tag(item, drag.count);
      drag.ghost.style.width = `${from.clientWidth}px`;
      drag.ghost.style.height = `${from.clientHeight}px`;
      dragLayer.replaceChildren(drag.ghost);
    }
    drag.ghost.style.transform = `translate(${e.clientX}px, ${e.clientY}px) translate(-50%, -50%) rotate(-4deg)`;
    const over = dropTarget(e.clientX, e.clientY);
    if (over?.el !== drag.over?.el) {
      drag.over?.el.removeAttribute('data-over');
      over?.el.setAttribute('data-over', '');
      drag.over = over;
    }
    // Near the top or bottom of a long tray: scroll it.
    const grid = over && trays[over.side].grid;
    if (grid) {
      const box = grid.getBoundingClientRect();
      if (e.clientY < box.top + 24) grid.scrollTop -= 12;
      else if (e.clientY > box.bottom - 24) grid.scrollTop += 12;
    }
  });

  window.addEventListener('pointerup', (e) => {
    if (!drag) return;
    const { live, side, slot, count } = drag;
    const over = live ? dropTarget(e.clientX, e.clientY) : null;
    endDrag();
    if (!live) return;
    // A drag that ends where it began is followed by a click at once; don't let it act as well.
    const swallow = (click) => click.stopPropagation();
    window.addEventListener('click', swallow, { capture: true });
    setTimeout(() => window.removeEventListener('click', swallow, { capture: true }), 0);
    if (!over) return;
    if (over.slot) move({ side, slot }, over, count, true);
    else if (over.side !== side) send(count, { side, slot });
  });
  window.addEventListener('pointercancel', endDrag);

  // ---------------------------------------------------------------- keyboard and controller

  function onKey(act, el) {
    if (act === 'back') {
      if (drag) endDrag();
      else if (carry) dropCarry();
      else if (panel) closePanel();
      else if (el?.closest('.details') && UI.input !== 'mouse' && chosen()) focusSlot();
      else close();
      return true;
    }
    const onSlot = !!el?.classList.contains('slot');
    if (act === 'tertiary') { if (onSlot && !carry) use(); return true; }
    if (act === 'secondary') {
      if (!onSlot) return UI.input === 'pad';
      if (carry) putDown(); else pickUp();
      return true;
    }
    if (act === 'delete') { if (onSlot && !carry && at.side === 'player' && chosen()) openPanel('destroy', chosen().count); return true; }
    if (!el) { if (act !== 'accept') focusSlot(); return act !== 'accept'; }
    if (!onSlot) {
      if (act === 'right' && el.closest('.details')) { if (!el.closest('.stepper')) { focusSlot(); return true; } }
      return false;
    }
    if (act === 'accept') {
      if (carry) putDown();
      else if (chosen()) focusActions();
      return true;
    }
    return walk(act);
  }

  // Slots sit in rows of five, and the trays stand side by side.
  function walk(act) {
    const total = inv(at.side).slots;
    const column = (at.slot - 1) % COLUMNS;
    let { side, slot } = at;
    if (act === 'left') {
      if (column > 0) slot -= 1;
      else if (side === 'other') { side = 'player'; slot = across('other', 'player', COLUMNS - 1); } else if (!carry) { focusActions(); return true; }
    } else if (act === 'right') {
      if (column < COLUMNS - 1 && slot < total) slot += 1;
      else if (side === 'player' && data.other) { side = 'other'; slot = across('player', 'other', 0); }
    } else if (act === 'up') slot -= COLUMNS;
    else if (act === 'down') slot += COLUMNS;
    else if (act === 'page_up') slot = Math.max(column + 1, slot - COLUMNS * 5);
    else if (act === 'page_down') slot = Math.min(total, slot + COLUMNS * 5);
    else if (act === 'home') slot = 1;
    else if (act === 'end') slot = total;
    else return false;
    if (slot < 1 || slot > inv(side).slots) return true;
    UI.focus(trays[side].slots[slot - 1]);
    return true;
  }

  // The slot straight across, as seen on screen: either tray may be scrolled.
  function across(from, to, column) {
    const y = trays[from].slots[at.slot - 1].getBoundingClientRect().top;
    let best = 1;
    let off = Infinity;
    trays[to].slots.forEach((el, i) => {
      if (i % COLUMNS !== column) return;
      const d = Math.abs(el.getBoundingClientRect().top - y);
      if (d < off) { off = d; best = i + 1; }
    });
    return best;
  }

  function onLetter(key) {
    const pressed = key.toLowerCase();
    const is = (name) => t(`key_${name}`).toLowerCase() === pressed;
    if (text(UI.keys.inventory).toLowerCase() === pressed) { close(); return true; }
    if (carry || panel) return false;
    const hit = actions().find(([name]) => ['use', 'send', 'split', 'give'].includes(name) && is(name));
    if (!hit) return false;
    hit[2]();
    return true;
  }

  function close() {
    hide();
    UI.post('inventoryClose');
  }

  function hide() {
    endDrag();
    carry = null;
    panel = '';
    error = '';
    data = null;
    layer.hide();
    root.replaceChildren();
    for (const side of Object.keys(trays)) delete trays[side];
  }

  // ---------------------------------------------------------------- messages

  function drawAll() {
    if (!data) return;
    for (const side of Object.keys(trays)) drawTray(side);
    drawMarks();
    const typing = details.contains(document.activeElement);
    const key = document.activeElement?.dataset?.action ?? document.activeElement?.dataset?.step;
    drawDetails();
    // Redrawing the details removes the focused button: put the focus back, or on the slot it was about.
    if (typing && layer.open) UI.focus((key && details.querySelector(`[data-action="${key}"], [data-step="${key}"]`)) || trays[at.side].slots[at.slot - 1]);
    else if (layer.open && UI.isFront(layer) && document.activeElement?.classList.contains('slot')) focusSlot();
  }

  function read(box) {
    if (!box || typeof box !== 'object' || Array.isArray(box)) return null;
    return {
      id: box.id,
      label: box.label,
      slots: Math.max(0, Math.min(500, Math.round(number(box.slots)))),
      weight: number(box.weight),
      maxWeight: number(box.maxWeight),
      items: list(box.items).map((i) => ({ ...i, slot: number(i.slot), count: number(i.count, 1), weight: number(i.weight) })),
    };
  }

  UI.handlers.inventory = (message) => {
    if (!message.open) { if (layer.open) hide(); return; }
    const player = read(message.player);
    if (!player) return;
    const other = read(message.other);
    const fresh = !layer.open || String(data?.other?.id) !== String(other?.id) || !!data?.other !== !!other;
    const before = chosen();
    data = { player, other, nearby: list(message.nearby) };
    if (fresh) {
      endDrag();
      carry = null;
      panel = '';
      error = '';
      at = { side: 'player', slot: Math.min(...player.items.map((i) => i.slot), player.slots) || 1 };
      for (const side of Object.keys(trays)) delete trays[side];
      trays.player = buildTray('player');
      if (other) trays.other = buildTray('other');
      details = h('aside', { class: 'details' });
      root.replaceChildren(
        h('div', { class: 'window' }, details, trays.player.el, trays.other?.el ?? ''),
        h('footer', { class: 'hints' }, UI.hint('accept', t('inventory_select')), UI.hint('secondary', t('inventory_move')), UI.hint('back', t('inventory_close'))));
      root.toggleAttribute('data-two', !!other);
    } else {
      if (carry) {
        const held = itemAt(carry.side, carry.slot);
        if (!held) carry = null;
        else carry.count = Math.min(carry.count, held.count);
      }
      if (drag && !itemAt(drag.side, drag.slot)) endDrag();
      if (!itemAt(at.side, at.slot) || itemAt(at.side, at.slot).name !== before?.name) panel = '';
      if (at.slot > inv(at.side).slots) at.slot = 1;
      if (panel) amount = Math.max(1, Math.min(amount, chosen().count - (panel === 'split' ? 1 : 0)));
      if (panel === 'split' && chosen().count < 2) panel = '';
    }
    drawAll();
    if (fresh) { if (layer.open) focusSlot(); else layer.show(); }
  };
})();
