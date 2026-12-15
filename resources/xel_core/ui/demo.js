// Preview in an ordinary browser: open index.html?demo. Not part of the game (leave it out of resource.toml).
//   ?demo=inventory         one screen (the names are the keys of SCREENS)
//   &theme=light            one of THEMES
//   &accent=ff7a59          any accent colour
//   &bg=day | night | white | black
//   &clean                  hides the switcher, &guides marks what the game and the chat draw
'use strict';

(() => {
  const query = new URLSearchParams(location.search);
  const { h } = UI;
  const send = (message) => window.dispatchEvent(new MessageEvent('message', { data: message }));
  const copy = (value) => JSON.parse(JSON.stringify(value));

  // ---------------------------------------------------------------- made-up data

  const THEMES = {
    default: {},
    light: { surface: '#f7f8f9', text: '#1b2023', accent: '#1f6f9f', name: 'Harbor Roleplay' },
    coral: { surface: '#1d1a24', accent: '#ff7a59', radius: 12, font: 'Segoe UI', name: 'Night Shift' },
    lime: { surface: '#ffffff', accent: '#c6e34a', radius: 0, name: 'Southside' },
  };

  const CATALOG = {
    water: ['Water bottle', 500, 'Takes the edge off a long shift.', true],
    sandwich: ['Cuban sandwich', 350, 'Pressed, still warm.', true],
    coffee: ['Coffee', 250, '', true],
    phone: ['Phone', 180, 'Calls, messages and contacts.', true],
    id_card: ['ID card', 10, 'Show it to someone close by.', true],
    bandage: ['Bandage', 60, 'Stops light bleeding.', true],
    medkit: ['First aid kit', 900, 'Brings a player back on their feet. Medics only.', true],
    lockpick: ['Lockpick', 90, 'Opens a locked car. It can break.', true],
    radio: ['Radio', 320, '', true],
    car_key: ['Car key', 30, 'A key to one vehicle.', true],
    repair_kit: ['Repair kit', 2500, 'Fixes an engine by the road.', true],
    ammo_9mm: ['9 mm rounds', 12, '', false],
    fishing_bait: ['Shrimp bait', 20, '', false],
    scrap_metal: ['Scrap metal', 1000, 'Sell it at the recycling yard.', false],
    marked_bills: ['Marked bills', 5, 'Worth less than it says until somebody washes it.', false],
    rope: ['Rope', 1200, '', false],
    unknown_thing: ['Sealed package', 4000, '', false],
  };
  const item = (slot, name, count, metadata) => {
    const [label, weight, description, usable] = CATALOG[name];
    return { slot, name, label, count, weight, description, usable, metadata };
  };
  const weigh = (inv) => ({ ...inv, weight: inv.items.reduce((sum, i) => sum + i.weight * i.count, 0) });

  let player = { id: 'player', label: 'Pockets', slots: 30, maxWeight: 30000, items: [
    item(1, 'phone', 1), item(2, 'id_card', 1), item(3, 'water', 3), item(4, 'sandwich', 2), item(5, 'bandage', 8),
    item(7, 'medkit', 2), item(8, 'radio', 1), item(9, 'car_key', 1, { plate: '46EEK572' }), item(11, 'lockpick', 4),
    item(12, 'ammo_9mm', 48), item(13, 'marked_bills', 1250), item(18, 'coffee', 1)] };
  let trunk = { id: 'trunk-46EEK572', label: 'Trunk', slots: 40, maxWeight: 60000, items: [
    item(1, 'repair_kit', 1), item(2, 'scrap_metal', 36), item(3, 'rope', 2), item(4, 'fishing_bait', 60),
    item(6, 'water', 12), item(8, 'unknown_thing', 1)] };
  const nearby = [{ id: 14, name: 'Marcus Webb' }, { id: 27, name: '<b>Ines</b> Okafor' }];

  const people = [
    { citizenid: 'KTR48213', fullname: 'Rosa Delgado', dob: '1994-03-14', sex: 'f', job: 'Paramedic', cash: 1240, bank: 18300, lastPlayed: 1797200000 },
    { citizenid: 'BWN90377', fullname: 'Marcus Webb', dob: '1987-11-02', sex: 'm', job: 'Mechanic', cash: 85, bank: 4120, lastPlayed: '2026-11-30 21:14:05' },
    { citizenid: 'QHD11562', fullname: 'Ines Okafor', dob: '2001-06-27', sex: 'f', job: 'Unemployed', cash: 500, bank: 2500 },
  ];
  const models = {
    m: [{ id: 'm_casual', label: 'Casual' }, { id: 'm_work', label: 'Work clothes' }, { id: 'm_beach', label: 'Beach' }, { id: 'm_suit', label: 'Suit' }],
    f: [{ id: 'f_casual', label: 'Casual' }, { id: 'f_work', label: 'Work clothes' }, { id: 'f_beach', label: 'Beach' }, { id: 'f_suit', label: 'Suit' }],
  };

  // ---------------------------------------------------------------- screens

  const hud = () => send({ action: 'hud', visible: true, id: 12, fullname: 'Rosa Delgado', job: 'Paramedic', grade: 'Field supervisor',
    onDuty: true, gang: '', cash: 1240, bank: 18300, dirty: 0, hunger: 72, thirst: 48 });
  const showInventory = (other) => send({ action: 'inventory', open: true, player: weigh(player), ...(other ? { other: weigh(trunk) } : {}), nearby });
  const showCharacters = (list) => send({ action: 'characters', open: true, max: 4, canDelete: true, list, models });

  const SCREENS = {
    hud() {
      send({ action: 'hud', hunger: 22, thirst: 8, dirty: 1250 });
      setTimeout(() => send({ action: 'hud', cash: 1490 }), 200);
    },
    notes() {
      send({ action: 'notify', type: 'info', text: 'Your shift starts at the hospital in five minutes.', ms: 60000 });
      send({ action: 'notify', type: 'success', title: 'Paycheck', text: '$450 went to your bank account.', ms: 60000 });
      send({ action: 'notify', type: 'warning', text: 'This car is low on fuel.', ms: 60000 });
      send({ action: 'notify', type: 'error', text: '<img src=x onerror=alert(1)> is not a place you can enter.', ms: 60000 });
      send({ action: 'notify', type: 'warning', text: 'This car is low on fuel.', ms: 60000 });
    },
    prompt() { send({ action: 'prompt', visible: true, key: 'E', text: 'Open the trunk' }); },
    progress() {
      send({ action: 'progress', open: true, id: 'p1', label: 'Bandaging Marcus Webb', ms: 8000, cancel: true });
      send({ action: 'prompt', visible: true, key: 'E', text: 'Talk to the nurse' });
    },
    characters() { showCharacters(people); },
    create() { showCharacters({}); },
    inventory() { showInventory(true); },
    pockets() { showInventory(false); },
    menu() {
      send({ action: 'menu', open: true, id: 'm1', title: 'Bayside corner store', subtitle: 'Open all night', items: [
        { label: 'Water bottle', right: '$2', icon: 'water' },
        { label: 'Cuban sandwich', right: '$6', icon: 'bread' },
        { label: 'Coffee', right: '$3', icon: 'coffee' },
        { label: 'Bandage', description: 'Stops light bleeding', right: '$15', icon: 'bandage' },
        { label: 'Phone', description: 'You already carry one', right: '$220', icon: 'phone', disabled: true },
        { label: 'Fishing rod', description: 'Comes with ten shrimp', right: '$80', icon: 'fish' },
        { label: 'Talk to the clerk', icon: 'person' },
      ] });
    },
    dialog() {
      send({ action: 'dialog', open: true, id: 'd1', title: 'Register this vehicle', text: 'The plate is checked against the city register.', confirm: 'Register', fields: [
        { name: 'plate', label: 'Plate', type: 'text', required: true, min: 2, max: 8, placeholder: '46EEK572' },
        { name: 'price', label: 'Price', type: 'number', required: true, min: 1, max: 100000, default: 2500 },
        { name: 'class', label: 'Vehicle type', type: 'select', required: true, options: [
          { value: 1, label: 'Car' }, { value: 2, label: 'Motorcycle' }, { value: 3, label: 'Boat' }, { value: 4, label: 'Truck' }, { value: 5, label: 'Trailer' }] },
        { name: 'plan', label: 'Insurance', type: 'select', default: 'basic', options: [{ value: 'none', label: 'None' }, { value: 'basic', label: 'Basic' }, { value: 'full', label: 'Full' }] },
        { name: 'terms', label: 'The car is mine to register', type: 'check', required: true }] });
    },
    confirm() { send({ action: 'dialog', open: true, id: 'd2', title: 'Sell the car to Marcus Webb?', text: 'You get $2,500 and lose the key.' }); },
    death() { send({ action: 'death', visible: true, seconds: 8, fee: 500, canRespawn: true }); },
  };

  function reset() {
    for (const action of ['menu', 'dialog', 'characters', 'inventory', 'progress']) send({ action, open: false });
    for (const action of ['death', 'prompt']) send({ action, visible: false });
    hud();
  }

  // ---------------------------------------------------------------- the Luau side, stubbed

  const posts = [];
  window.demo = { posts, send, people, get player() { return player; }, get trunk() { return trunk; }, refuse: null };

  function moveItem(body) {
    const box = { player, other: trunk };
    const from = box[body.from].items;
    const to = box[body.to].items;
    const source = from.find((i) => i.slot === body.fromSlot);
    if (!source || body.count > source.count) return 'That item has moved.';
    const target = to.find((i) => i.slot === body.toSlot);
    if (body.from !== body.to && weigh(box[body.to]).weight + source.weight * body.count > box[body.to].maxWeight) return 'That is too heavy to fit.';
    if (target && target.name !== source.name) {
      if (body.count < source.count) return 'That slot is taken.';
      from.splice(from.indexOf(source), 1);
      to.splice(to.indexOf(target), 1);
      to.push({ ...source, slot: body.toSlot });
      from.push({ ...target, slot: body.fromSlot });
      return '';
    }
    if (target) target.count += body.count;
    else to.push({ ...source, slot: body.toSlot, count: body.count });
    source.count -= body.count;
    if (source.count === 0) from.splice(from.indexOf(source), 1);
    return '';
  }

  const ANSWERS = {
    inventoryMove(body) { const error = moveItem(body); if (!error) showInventory(current !== 'pockets'); return error; },
    inventoryUse(body) { return take(body.slot, 1); },
    inventoryGive(body) { return take(body.slot, body.count); },
    inventoryDestroy(body) { return take(body.slot, body.count); },
    characterSelect() { setTimeout(() => send({ action: 'characters', open: false }), 900); },
    characterDelete(body) { setTimeout(() => showCharacters(people.filter((p) => p.citizenid !== body.citizenid)), 700); },
    characterCreate(body) {
      if (body.lastname === 'Taken') setTimeout(() => send({ action: 'charactersError', text: 'That name is already in use.' }), 500);
      else setTimeout(() => send({ action: 'characters', open: false }), 900);
    },
    menuSelect() { setTimeout(() => send({ action: 'menu', open: false }), 250); },
    dialogSubmit() { setTimeout(() => send({ action: 'dialog', open: false }), 250); },
    respawn() { setTimeout(() => send({ action: 'death', visible: false }), 300); },
  };
  function take(slot, count) {
    const found = player.items.find((i) => i.slot === slot);
    found.count -= count;
    if (found.count <= 0) player.items.splice(player.items.indexOf(found), 1);
    showInventory(current !== 'pockets');
    return '';
  }

  window.fetch = async (url, options) => {
    const route = String(url).slice(1);
    const body = JSON.parse(options.body);
    posts.push([route, body]);
    console.log(route, options.body);
    const error = window.demo.refuse ?? ANSWERS[route]?.(body);
    return { json: async () => (error ? { ok: false, error } : { ok: true }) };
  };

  // ---------------------------------------------------------------- something to look at behind the page

  function scenery(kind) {
    const canvas = h('canvas', { style: 'position:fixed;inset:0;width:100%;height:100%;z-index:-1' });
    const w = canvas.width = innerWidth;
    const y = canvas.height = innerHeight;
    const g = canvas.getContext('2d');
    const fill = (color, ...box) => { g.fillStyle = color; g.fillRect(...box); };
    const blend = (top, bottom, a, b) => { const s = g.createLinearGradient(0, a, 0, b); s.addColorStop(0, top); s.addColorStop(1, bottom); return s; };
    let seed = 7;
    const random = () => { seed = (seed * 16807) % 2147483647; return seed / 2147483647; };
    if (kind === 'white' || kind === 'black') fill(kind === 'white' ? '#fff' : '#000', 0, 0, w, y);
    else {
      const night = kind === 'night';
      fill(night ? blend('#070b16', '#1c2137', 0, y * .5) : blend('#5fb2e6', '#f3f6ee', 0, y * .52), 0, 0, w, y);
      for (let x = w * .3; x < w; x += y * (.03 + random() * .05)) { // the far shore
        const tall = y * (.03 + random() * .16);
        const wide = y * (.03 + random() * .04);
        fill(night ? '#0b1020' : '#b9cdd6', x, y * .5 - tall, wide, tall);
        if (night) for (let n = 0; n < 14; n += 1) if (random() > .45) fill('#f4cf86', x + random() * wide * .9, y * .5 - random() * tall, y * .0022, y * .0034);
      }
      fill(night ? blend('#101a30', '#0a1120', y * .5, y * .64) : blend('#49a3b8', '#9fd8d3', y * .5, y * .64), 0, y * .5, w, y * .14);
      for (let n = 0; n < 160; n += 1) fill(night ? 'rgb(244 207 134 / .2)' : 'rgb(255 255 255 / .5)', random() * w, y * (.505 + random() * .125), y * .035 * random(), y * .0016);
      fill(night ? blend('#1a1a22', '#0c0c11', y * .63, y) : blend('#fdf3d8', '#ecd5a4', y * .63, y), 0, y * .63, w, y * .37);
      g.fillStyle = night ? '#05070c' : '#3f5d4c';
      for (const [px, size] of [[w * .1, .6], [w * .17, .42], [w * .9, .5]]) { // palms
        const base = y * .74;
        const top = base - y * size;
        const cx = px + y * .035;
        g.beginPath(); g.moveTo(px - y * .007, base); g.quadraticCurveTo(px + y * .03, (base + top) / 2, cx - y * .003, top);
        g.lineTo(cx + y * .003, top); g.quadraticCurveTo(px + y * .042, (base + top) / 2, px + y * .007, base); g.fill();
        for (let leaf = 0; leaf < 13; leaf += 1) {
          const turn = Math.PI * (.94 + leaf / 12 * 1.12);
          const far = y * size * (.3 + random() * .07);
          const [ex, ey] = [cx + Math.cos(turn) * far, top + Math.sin(turn) * far * .55 + far * .42];
          const [mx, my] = [cx + Math.cos(turn) * far * .55, top + Math.sin(turn) * far * .8 - far * .06];
          g.beginPath(); g.moveTo(cx, top); g.quadraticCurveTo(mx, my, ex, ey); g.quadraticCurveTo(mx + far * .03, my + far * .17, cx, top + far * .03); g.fill();
        }
      }
    }
    if (query.has('guides')) {
      g.strokeStyle = '#f0f'; g.lineWidth = 2; g.setLineDash([8, 6]); g.font = '14px sans-serif'; g.fillStyle = '#f0f';
      for (const [name, ...box] of [['minimap', w * .02, y * .78, y * .3, y * .19], ['weapon and money', w - y * .42 - w * .02, y * .03, y * .42, y * .12], ['chat', Math.min(50, w * .03), y * .06, 630, y * .34]]) {
        g.strokeRect(...box); g.fillText(name, box[0] + 6, box[1] + 18);
      }
    }
    return canvas;
  }

  // ---------------------------------------------------------------- switcher

  let current = Object.hasOwn(SCREENS, query.get('demo')) ? query.get('demo') : 'hud';
  const theme = { ...(THEMES[query.get('theme')] ?? {}) };
  if (query.get('accent')) theme.accent = `#${query.get('accent')}`;
  if (query.get('logo')) theme.logo = query.get('logo');

  function show(name) {
    current = name;
    const to = new URLSearchParams(location.search);
    to.set('demo', name);
    history.replaceState(null, '', `?${to}`);
    reset();
    SCREENS[name]();
  }

  const go = (key, value) => { const to = new URLSearchParams(location.search); to.set(key, value); location.search = to; };
  const pick = (label, names, value, change) => {
    const select = document.createElement('select');
    select.setAttribute('aria-label', label);
    select.append(...names.map((name) => new Option(name, name, false, name === value)));
    select.addEventListener('change', () => change(select.value));
    return select;
  };

  let back = scenery(query.get('bg') ?? 'day');
  document.body.prepend(back);
  window.addEventListener('resize', () => { const next = scenery(query.get('bg') ?? 'day'); back.replaceWith(next); back = next; });
  if (!query.has('clean')) {
    document.body.append(h('div', { style: 'position:fixed;top:8px;left:50%;translate:-50% 0;z-index:9;display:flex;gap:6px;font:13px system-ui' },
      pick('Screen', Object.keys(SCREENS), current, show),
      pick('Theme', Object.keys(THEMES), query.get('theme') ?? 'default', (v) => go('theme', v)),
      pick('Background', ['day', 'night', 'white', 'black'], query.get('bg') ?? 'day', (v) => go('bg', v))));
  }

  // main.js starts the page when this file has loaded; the first messages follow.
  setTimeout(() => {
    send({ action: 'init', locale: { meta_plate: 'Plate' }, currency: '$', keys: { inventory: 'F2', interact: 'E' }, theme: copy(theme) });
    show(current);
  }, 0);
})();
