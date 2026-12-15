// The page's core: strings, theme, the link to the Luau side, input routing, and the small things
// that sit over the game (HUD, notifications, prompt, progress, death). The big screens have their
// own files.
// The contract is docs/dev/contracts.md, section 6.
'use strict';

// Every string the page shows. `init.locale` replaces them by key; {words} are filled in here.
const DEFAULT_STRINGS = {
  "locale_code": "en-US",
  "dob_order": "mdy",

  "unit_g": "{n} g",
  "unit_kg": "{n} kg",

  "key_accept": "Enter",
  "key_back": "Esc",
  "key_secondary": "Space",
  "key_use": "U",
  "key_split": "S",
  "key_give": "G",
  "key_send": "T",
  "key_destroy": "Del",

  "hud_cash": "Cash",
  "hud_bank": "Bank",
  "hud_dirty": "Marked cash",
  "hud_on_duty": "On duty",
  "hud_off_duty": "Off duty",
  "hud_id": "ID {id}",
  "hud_hunger": "Hunger",
  "hud_thirst": "Thirst",

  "progress_cancel": "Cancel",

  "death_title": "You are down",
  "death_wait": "Another player can still revive you.",
  "death_ready": "Wait for help, or go to the hospital.",
  "death_timer": "Time left",
  "death_respawn": "Go to the hospital",
  "death_respawn_fee": "Go to the hospital for {fee}",

  "characters_title": "Choose a character",
  "characters_count": "{used} of {max}",
  "characters_new": "New character",
  "characters_play": "Play",
  "characters_loading": "Loading {name}",
  "characters_delete": "Delete",
  "characters_delete_title": "Delete {name}?",
  "characters_delete_text": "Money, items and job go too. This can't be undone.",
  "characters_delete_confirm": "Delete",
  "characters_delete_keep": "Keep",
  "characters_deleting": "Deleting {name}",
  "characters_last_played": "Last played",
  "characters_never_played": "Never",

  "character_id": "Citizen ID",
  "character_firstname": "First name",
  "character_lastname": "Last name",
  "character_dob": "Date of birth",
  "character_sex": "Sex",
  "character_nationality": "Nationality",
  "character_look": "Look",
  "sex_m": "Male",
  "sex_f": "Female",
  "dob_day": "Day",
  "dob_month": "Month",
  "dob_year": "Year",

  "create_title": "New character",
  "create_submit": "Create character",
  "create_busy": "Creating character",
  "create_back": "Back",
  "create_need_firstname": "Enter a first name.",
  "create_need_lastname": "Enter a last name.",
  "create_need_dob": "Enter a real date of birth, with a four-digit year.",
  "create_need_nationality": "Enter a nationality.",

  "inventory_title": "Inventory",
  "inventory_weight": "{used} of {max}",
  "inventory_pick": "Pick an item to see what you can do with it.",
  "inventory_slot_empty": "Empty slot",
  "inventory_one": "Weight",
  "inventory_each": "Weight each",
  "inventory_total": "Total weight",
  "inventory_count": "Amount",
  "inventory_use": "Use",
  "inventory_move": "Move",
  "inventory_place": "Put down",
  "inventory_moving": "Choose a slot for {label}.",
  "inventory_put_in": "Put in {label}",
  "inventory_take": "Take",
  "inventory_split": "Split",
  "inventory_split_do": "Split off {n}",
  "inventory_put_in_n": "Put {n} in {label}",
  "inventory_take_n": "Take {n}",
  "inventory_give": "Give",
  "inventory_give_to": "Give {n} to",
  "inventory_give_nobody": "Nobody is close enough. Stand next to the player and try again.",
  "inventory_destroy": "Destroy",
  "inventory_destroy_text": "Destroyed items are gone for good.",
  "inventory_destroy_do": "Destroy {n}",
  "inventory_back": "Back",
  "inventory_all": "All",
  "inventory_less": "One less",
  "inventory_more": "One more",
  "meta_name": "Name",
  "meta_dob": "Date of birth",
  "meta_citizenid": "Citizen ID",
  "meta_serial": "Serial number",
  "meta_plate": "Plate",
  "inventory_select": "Actions",
  "inventory_close": "Close",
  "inventory_no_room": "There is no free slot in {label}.",

  "menu_select": "Select",
  "menu_close": "Close",
  "menu_position": "{n} of {max}",
  "menu_empty": "Nothing to choose here.",

  "dialog_confirm": "Confirm",
  "dialog_cancel": "Cancel",
  "dialog_yes": "Yes",
  "dialog_no": "No",
  "dialog_choose": "Choose one",
  "dialog_required": "Fill this in.",
  "dialog_required_choice": "Pick an option to continue.",
  "dialog_required_check": "Tick this to continue.",
  "dialog_not_number": "Enter a number.",
  "dialog_min": "Enter {min} or more.",
  "dialog_max": "Enter {max} or less.",
  "dialog_min_length": "Use at least {min} characters.",
  "dialog_max_length": "Use {max} characters or fewer.",

  "error_generic": "That didn't work. Try again.",
  "error_no_answer": "The server didn't answer. Try again."
};

const UI = (() => {
  let strings = { ...DEFAULT_STRINGS };
  let currency = '$';
  let keys = { inventory: '', interact: '' };

  // ---------------------------------------------------------------- values from Luau

  // Luau can't tell an empty list from an empty table: anything that isn't an array is an empty list.
  const list = (value) => (Array.isArray(value) ? value.filter((v) => v !== null && v !== undefined) : []);
  const number = (value, fallback = 0) => {
    const n = value === null || (typeof value === 'string' && value.trim() === '') ? NaN : Number(value);
    return Number.isFinite(n) ? n : fallback;
  };
  const text = (value) => {
    if (value === null || value === undefined) return '';
    return typeof value === 'object' ? text(value.label ?? value.name) : String(value);
  };

  // ---------------------------------------------------------------- strings

  function t(key, vars) {
    const raw = strings[key] ?? key;
    return vars ? raw.replace(/\{(\w+)\}/g, (all, name) => (Object.hasOwn(vars, name) ? String(vars[name]) : all)) : raw;
  }
  const has = (key) => Object.hasOwn(strings, key);

  function format(make) {
    try { return make(t('locale_code')); } catch { return make('en-US'); }
  }
  const count = (n) => format((code) => new Intl.NumberFormat(code, { maximumFractionDigits: 2 }).format(n));
  const money = (n) => (n < 0 ? '-' : '') + currency + count(Math.abs(Math.round(n)));
  const weight = (grams) => (Math.abs(grams) < 1000
    ? t('unit_g', { n: count(Math.round(grams)) })
    : t('unit_kg', { n: count(Math.round(grams / 10) / 100) }));

  // A date as YYYY-MM-DD, an ISO date and time, or Unix time in seconds or milliseconds.
  function date(value) {
    if (value === null || value === undefined || value === '') return '';
    const plain = /^(\d{4})-(\d\d)-(\d\d)$/.exec(String(value));
    let day;
    if (plain) day = new Date(+plain[1], +plain[2] - 1, +plain[3]);
    else if (Number.isFinite(Number(value))) day = new Date(Number(value) * (Number(value) > 1e11 ? 1 : 1000));
    else day = new Date(String(value).replace(' ', 'T'));
    if (Number.isNaN(day.getTime())) return text(value);
    return format((code) => new Intl.DateTimeFormat(code, { year: 'numeric', month: '2-digit', day: '2-digit' }).format(day));
  }

  // ---------------------------------------------------------------- theme

  // `init.theme` may set accent, surface, text, radius, font, logo and name. What it leaves out comes
  // from the block at the top of main.css. Every value is checked; one that fails is left out.
  // The colours that have to stay readable on others are worked out here, by WCAG contrast.
  const HEX = /^#[0-9a-f]{6}$/i;
  const rgb = (hex) => [1, 3, 5].map((i) => parseInt(hex.slice(i, i + 2), 16));
  const css = (color) => `rgb(${color.map(Math.round).join(' ')})`;
  const mix = (a, b, share) => a.map((v, i) => v + (b[i] - v) * share);
  const DARK = [18, 22, 25];
  const LIGHT = [245, 247, 248];

  function contrast(a, b) {
    const [x, y] = [a, b].map((color) => {
      const [r, g, bl] = color.map((v) => (v / 255 <= 0.04045 ? v / 255 / 12.92 : ((v / 255 + 0.055) / 1.055) ** 2.4));
      return 0.2126 * r + 0.7152 * g + 0.0722 * bl + 0.05;
    });
    return Math.max(x, y) / Math.min(x, y);
  }
  const textOn = (color) => (contrast(LIGHT, color) >= contrast(DARK, color) ? LIGHT : DARK);

  // The colour itself when it reads on the surface, else the closest mix with the text that does.
  function inkOn(surface, ink, color) {
    for (let share = 0; share < 1; share += 0.05) {
      const tried = mix(color, ink, share);
      if (contrast(tried, surface) >= 4.5) return tried;
    }
    return ink;
  }

  let brand = { logo: '', name: '' };

  function applyTheme(given) {
    const theme = given && typeof given === 'object' ? given : {};
    const root = document.documentElement;
    root.removeAttribute('style');
    const sheet = getComputedStyle(root);
    const pick = (name) => [theme[name], sheet.getPropertyValue(`--${name}`).trim(), '#808080'].find((v) => HEX.test(v));
    const set = (name, value) => root.style.setProperty(`--${name}`, value);

    const surface = rgb(pick('surface'));
    let ink = rgb(pick('text'));
    if (contrast(ink, surface) < 4.5) ink = textOn(surface); // also when only the surface was given
    const accent = rgb(pick('accent'));
    set('surface', css(surface));
    set('text', css(ink));
    set('accent', css(accent));
    set('on-accent', css(textOn(accent)));
    set('accent-ink', css(inkOn(surface, ink, accent)));
    for (const name of ['danger', 'warning', 'success']) {
      const color = rgb(pick(name));
      set(`${name}-ink`, css(inkOn(surface, ink, color)));
      if (name === 'danger') set('on-danger', css(textOn(color)));
    }
    root.style.colorScheme = contrast(LIGHT, surface) > contrast(DARK, surface) ? 'dark' : 'light';

    const radius = typeof theme.radius === 'number' ? theme.radius : NaN;
    if (radius >= 0 && radius <= 24) set('radius', `${radius / 16}rem`); // pixels at 1080p; grows with the page
    if (typeof theme.font === 'string' && /^[\p{L}\p{N} ,'"_-]{1,200}$/u.test(theme.font)) {
      set('font', `${theme.font}, ${sheet.getPropertyValue('--font').trim()}`);
    }
    const path = text(theme.logo);
    brand = {
      logo: /^[\w-][\w.-]*(\/[\w-][\w.-]*)*\.(png|jpe?g|webp|gif|svg)$/i.test(path) && !path.includes('..') ? path : '',
      name: text(theme.name).trim().slice(0, 60),
    };
  }

  // ---------------------------------------------------------------- elements

  // h('button', {class, onclick, disabled, 'aria-label'}, children...). Strings become text nodes.
  function h(tag, props = {}, ...children) {
    const el = document.createElement(tag);
    if (tag === 'button') el.type = 'button';
    for (const [key, value] of Object.entries(props)) {
      if (value === undefined || value === null || value === false) continue;
      if (key.startsWith('on')) el.addEventListener(key.slice(2), value);
      else if (key === 'class') el.className = value;
      else if (key === 'value') el.value = value;
      else el.setAttribute(key, value === true ? '' : String(value));
    }
    el.append(...children.flat().filter((c) => c !== null && c !== undefined && c !== false)
      .map((c) => (c instanceof Node ? c : String(c))));
    return el;
  }

  // A key cap that follows the input in use: the keyboard's name, or the controller's letter.
  const PAD = { accept: 'A', back: 'B', secondary: 'X', use: 'Y' };
  const cap = (action) => h('span', { class: 'cap', 'aria-hidden': 'true' },
    h('kbd', { class: 'on-keys' }, t(`key_${action}`)),
    PAD[action] ? h('kbd', { class: 'on-pad' }, PAD[action]) : null);
  const hint = (action, label) => h('span', { class: 'hint' }, cap(action), label);

  // ---------------------------------------------------------------- the Luau side

  async function post(route, body = {}) {
    try {
      const response = await fetch(`/${route}`, {
        method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(body),
      });
      const answer = await response.json();
      return { ok: answer?.ok !== false, error: answer?.error };
    } catch {
      return { ok: false, error: 'no_answer' };
    }
  }

  // `error` is a short code with a string of its own, or already a sentence.
  function errorText(error) {
    const code = text(error);
    if (has(`error_${code}`)) return t(`error_${code}`);
    return /\s/.test(code) ? code : t('error_generic');
  }

  const handlers = {};
  const onInit = [];

  // ---------------------------------------------------------------- layers and input

  // The open layer with the highest z gets the keys; the ones below it are inert.
  const layers = [];
  let front = null;

  function layer(el, z, { key, letter, focus: land }) {
    const self = { el, z, key, letter, land, open: false };
    layers.push(self);
    layers.sort((a, b) => a.z - b.z);
    self.show = () => { el.hidden = false; self.open = true; refresh(); };
    self.hide = () => { el.hidden = true; self.open = false; refresh(); };
    return self;
  }

  function refresh() {
    const next = layers.findLast((l) => l.open) ?? null;
    for (const l of layers) l.el.inert = l.open && l !== next;
    if (next === front) return;
    front = next;
    if (front) front.land?.();
    else document.activeElement?.blur?.();
  }

  function setInput(mode) {
    if (document.documentElement.dataset.input !== mode) document.documentElement.dataset.input = mode;
  }

  const isTyping = (el) => !!el?.matches?.('input, textarea');
  const isUsable = (el) => !el.disabled && !el.closest('[inert], [hidden]') && el.getClientRects().length > 0;
  const stops = (root) => [...root.querySelectorAll('button, input, [tabindex="0"]')]
    .filter((el) => el.tabIndex >= 0 && isUsable(el));

  function focus(el) {
    if (!el) return false;
    el.focus({ preventScroll: true });
    el.scrollIntoView({ block: 'nearest', inline: 'nearest' });
    return true;
  }

  // Moves the focus to the closest control that lies in that direction. What sits straight ahead
  // wins over what is merely close: sideways distance costs three times as much. Between two that are
  // equally near, the one that starts on the same line wins, so a form leads to its main button.
  function step(root, direction) {
    const all = stops(root);
    const from = document.activeElement;
    if (!all.includes(from)) return focus(all[0]);
    const vertical = direction === 'up' || direction === 'down';
    const forward = direction === 'down' || direction === 'right';
    const span = (el) => {
      const r = el.getBoundingClientRect();
      return vertical ? { a: r.top, b: r.bottom, c: r.left, d: r.right } : { a: r.left, b: r.right, c: r.top, d: r.bottom };
    };
    const here = span(from);
    let best = null;
    let bestCost = Infinity;
    for (const el of all) {
      if (el === from) continue;
      const there = span(el);
      const ahead = forward ? there.a - here.b : here.a - there.b;
      if (ahead < -2) continue;
      const aside = Math.max(0, there.c - here.d, here.c - there.d);
      const cost = ahead + aside * 3 + Math.abs(there.c - here.c) * 0.1;
      if (cost < bestCost) { best = el; bestCost = cost; }
    }
    return focus(best);
  }

  // One action from any device. True when something took it.
  function act(action) {
    if (!front) return action === 'back' && cancelProgress();
    const active = document.activeElement;
    const el = active !== front.el && front.el.contains(active) ? active : null;
    if (action === 'accept' && isTyping(el) && document.documentElement.dataset.input === 'pad'
      && window.SixMPad?.openKeyboard) {
      window.SixMPad.openKeyboard(el);
      return true;
    }
    if (el?.onAct?.(action)) return true;
    if (front.key?.(action, el)) return true;
    if (action === 'accept') {
      if (!el) focus(stops(front.el)[0]);
      else if (!isTyping(el)) el.click();
      return true;
    }
    if (['up', 'down', 'left', 'right'].includes(action)) { step(front.el, action); return true; }
    return false;
  }

  const KEYS = {
    ArrowUp: 'up', ArrowDown: 'down', ArrowLeft: 'left', ArrowRight: 'right', Enter: 'accept', Escape: 'back',
    ' ': 'secondary', PageUp: 'page_up', PageDown: 'page_down', Home: 'home', End: 'end', Delete: 'delete',
  };
  const ONCE = ['accept', 'back', 'secondary', 'tertiary', 'delete'];
  const TEXT_KEYS = ['ArrowLeft', 'ArrowRight', ' ', 'Home', 'End', 'Delete'];

  window.addEventListener('keydown', (e) => {
    if (e.defaultPrevented || e.isComposing || e.ctrlKey || e.altKey || e.metaKey) return;
    setInput('keys');
    const el = document.activeElement;
    const typing = isTyping(el);
    const action = Object.hasOwn(KEYS, e.key) ? KEYS[e.key] : null;
    if (!action || (typing && TEXT_KEYS.includes(e.key))) {
      // A field made for one small number turns left and right into steps.
      if (action && el.onAct?.(action)) e.preventDefault();
      else if (!action && !typing && !e.repeat && front?.letter?.(e.key)) e.preventDefault();
      return;
    }
    if (e.repeat && ONCE.includes(action)) { e.preventDefault(); return; }
    if (act(action)) e.preventDefault();
  });
  for (const type of ['pointerdown', 'wheel']) {
    window.addEventListener(type, () => setInput('mouse'), { capture: true, passive: true });
  }

  function fromPad(action, source) {
    if (source !== 'keyboard') setInput('pad');
    act(action);
  }

  // ---------------------------------------------------------------- one choice out of a few

  // Two looks for the same job: side by side when everything fits, otherwise one value with arrows
  // that opens into a list. Left and right change it, Enter opens the list.
  function choice({ options, value, label, onchange }) {
    const all = list(options);
    let index = all.findIndex((o) => o.value === value);
    let draw = () => {};
    const set = (next) => {
      if (next < 0 || next >= all.length || next === index) return;
      index = next;
      draw();
      onchange?.(all[index].value);
    };
    const turn = (by) => { if (all.length) set(index < 0 ? 0 : (index + by + all.length) % all.length); };
    const result = (el, stop) => { draw(); return { el, stop, get value() { return all[index]?.value; } }; };

    if (all.length > 0 && all.length <= 3 && all.reduce((n, o) => n + text(o.label).length, 0) <= 26) {
      const segments = all.map((o, i) => h('span', { class: 'segment', role: 'radio', onclick: () => set(i) }, text(o.label)));
      const el = h('div', { class: 'segments', role: 'radiogroup', tabindex: 0, 'aria-label': label }, segments);
      draw = () => segments.forEach((s, i) => s.setAttribute('aria-checked', String(i === index)));
      el.onAct = (action) => {
        if (action === 'left' && index > 0) set(index - 1);
        else if (action === 'right' && index < all.length - 1) set(index + 1);
        else if (action === 'secondary') turn(1);
        else return false;
        return true;
      };
      return result(el, el);
    }

    const shown = h('span', { class: 'chosen' });
    const arrow = (picture, by) => h('span', { class: 'turn', onclick: (e) => { e.stopPropagation(); turn(by); } }, icon(picture));
    const button = h('div', {
      class: 'choose', role: 'combobox', tabindex: 0, 'aria-label': label, 'aria-haspopup': 'listbox', 'aria-expanded': 'false',
    }, arrow('left', -1), shown, arrow('right', 1));
    const rows = h('div', { class: 'choices', role: 'listbox', hidden: true });
    let mark = 0;
    const point = () => [...rows.children].forEach((row, i) => {
      row.toggleAttribute('data-cur', i === mark);
      if (i === mark) row.scrollIntoView({ block: 'nearest' });
    });
    const open = (yes) => {
      rows.hidden = !yes;
      button.setAttribute('aria-expanded', String(yes));
      if (yes) { mark = Math.max(0, index); point(); }
    };
    rows.append(...all.map((o, i) => h('div', {
      class: 'option',
      role: 'option',
      onmousemove: () => { if (mark !== i) { mark = i; point(); } },
      onclick: () => { set(i); open(false); },
    }, text(o.label))));
    button.addEventListener('click', () => open(rows.hidden));
    button.addEventListener('blur', () => open(false));
    rows.addEventListener('pointerdown', (e) => e.preventDefault()); // keeps the focus on the button
    draw = () => {
      shown.textContent = index < 0 ? t('dialog_choose') : text(all[index].label);
      button.toggleAttribute('data-empty', index < 0);
    };
    button.onAct = (action) => {
      if (rows.hidden) {
        if (action === 'left') turn(-1);
        else if (action === 'right') turn(1);
        else if (action === 'accept' || action === 'secondary') open(true);
        else return false;
        return true;
      }
      if (action === 'up' || action === 'down') {
        mark = Math.max(0, Math.min(all.length - 1, mark + (action === 'up' ? -1 : 1)));
        point();
      } else if (action === 'accept' || action === 'secondary') {
        set(mark);
        open(false);
      } else if (action === 'back') open(false);
      return true;
    };
    return result(h('div', { class: 'choice' }, button, rows), button);
  }

  // ---------------------------------------------------------------- HUD

  const hud = document.getElementById('hud');
  const state = {};
  const parts = {};
  const deltaTimer = {};

  function buildHud() {
    const purse = (key) => {
      parts[key] = h('b');
      parts[`${key}Delta`] = h('span', { class: 'delta' });
      parts[`${key}Row`] = h('div', { class: `purse ${key}` },
        parts[`${key}Delta`], h('span', { class: 'label' }, t(`hud_${key}`)), parts[key]);
      return parts[`${key}Row`];
    };
    const need = (key, picture) => {
      parts[`${key}Bar`] = h('i');
      parts[`${key}Text`] = h('span', { class: 'amount' });
      parts[key] = h('div', { class: 'need', role: 'meter', 'aria-label': t(`hud_${key}`), 'aria-valuemin': 0, 'aria-valuemax': 100 },
        parts[`${key}Text`], icon(picture), h('span', { class: 'bar' }, parts[`${key}Bar`]));
      return parts[key];
    };
    for (const key of ['job', 'duty', 'gang', 'id']) parts[key] = h('span', { class: key });
    hud.replaceChildren(
      h('div', { class: 'purses' }, purse('cash'), purse('bank'), purse('dirty')),
      h('div', { class: 'who' }, parts.job, parts.duty),
      h('div', { class: 'who' }, parts.gang, parts.id, h('div', { class: 'needs' }, need('hunger', 'food'), need('thirst', 'drop'))));
  }

  function drawHud(changed) {
    hud.hidden = !state.visible;
    for (const key of ['cash', 'bank', 'dirty']) {
      parts[key].textContent = money(number(state[key]));
      parts[`${key}Row`].hidden = key === 'dirty' ? number(state.dirty) <= 0 : state[key] === undefined;
      const by = changed[key];
      if (!by) continue;
      const el = parts[`${key}Delta`];
      el.textContent = (by > 0 ? '+' : '') + money(by);
      el.dataset.sign = by > 0 ? 'up' : 'down';
      el.dataset.on = '';
      clearTimeout(deltaTimer[key]);
      deltaTimer[key] = setTimeout(() => { delete el.dataset.on; }, 3000);
    }
    const job = text(state.job);
    const grade = text(state.grade);
    parts.job.textContent = grade && grade !== job ? `${job}, ${grade}` : job;
    parts.duty.textContent = state.onDuty === undefined ? '' : t(state.onDuty ? 'hud_on_duty' : 'hud_off_duty');
    parts.duty.dataset.on = String(!!state.onDuty);
    parts.gang.textContent = text(state.gang);
    parts.id.textContent = state.id === undefined ? '' : t('hud_id', { id: text(state.id) });
    for (const key of ['hunger', 'thirst']) {
      const value = Math.max(0, Math.min(100, Math.round(number(state[key], 100))));
      parts[key].hidden = state[key] === undefined;
      parts[key].dataset.level = value <= 10 ? 'out' : value <= 25 ? 'low' : 'fine';
      parts[key].setAttribute('aria-valuenow', value);
      parts[`${key}Bar`].style.transform = `scaleX(${value / 100})`;
      parts[`${key}Text`].textContent = value <= 25 ? `${value}%` : '';
    }
  }

  handlers.hud = (message) => {
    const changed = {};
    for (const [key, value] of Object.entries(message)) {
      if (key === 'action') continue;
      if (['cash', 'bank', 'dirty'].includes(key) && state.visible && state[key] !== undefined) {
        changed[key] = Math.round(number(value) - number(state[key]));
      }
      state[key] = value;
    }
    drawHud(changed);
  };

  // ---------------------------------------------------------------- notifications

  const notes = document.getElementById('notes');
  const menu = document.getElementById('menu');
  const NOTE_ICONS = { info: 'info', success: 'check', warning: 'alert', error: 'cross' };
  const waiting = [];
  const onScreen = [];

  function notify(message) {
    const note = {
      text: text(message.text),
      title: text(message.title),
      type: Object.hasOwn(NOTE_ICONS, message.type) ? message.type : 'info',
      ms: Math.max(1000, number(message.ms, 5000)),
      times: 1,
    };
    const same = [...onScreen, ...waiting].find((n) => n.text === note.text && n.title === note.title && n.type === note.type);
    if (same) {
      same.times += 1;
      if (same.el) { same.again.textContent = `×${same.times}`; expire(same); }
      return;
    }
    waiting.push(note);
    nextNote();
  }

  // Five at once, three while a menu shares the edge. The rest wait their turn.
  function nextNote() {
    while (waiting.length && onScreen.length < (menu.hidden ? 5 : 3)) {
      const note = waiting.shift();
      note.again = h('span', { class: 'again' }, note.times > 1 ? `×${note.times}` : '');
      note.el = h('div', { class: 'note', 'data-type': note.type },
        icon(NOTE_ICONS[note.type]),
        h('div', { class: 'body' }, note.title ? h('strong', {}, note.title) : null, h('p', {}, note.text)),
        note.again);
      onScreen.push(note);
      notes.append(note.el);
      expire(note);
    }
  }

  function expire(note) {
    clearTimeout(note.timer);
    note.timer = setTimeout(() => {
      onScreen.splice(onScreen.indexOf(note), 1);
      note.el.dataset.leaving = '';
      setTimeout(() => { note.el.remove(); nextNote(); }, 180);
    }, note.ms);
  }

  handlers.notify = notify;

  // ---------------------------------------------------------------- prompt

  const prompt = document.getElementById('prompt');
  handlers.prompt = (message) => {
    prompt.hidden = !message.visible;
    if (!message.visible) return;
    const key = text(message.key) || text(keys.interact);
    prompt.replaceChildren(...[key ? h('kbd', {}, key) : null, h('span', {}, text(message.text))].filter(Boolean));
  };

  // ---------------------------------------------------------------- progress

  const progress = document.getElementById('progress');
  let running = null;

  function endProgress() {
    if (!running) return;
    clearTimeout(running.timer);
    running = null;
    progress.hidden = true;
  }

  function cancelProgress() {
    if (!running?.cancel) return false;
    const { id } = running;
    endProgress();
    post('progressCancel', { id });
    return true;
  }

  handlers.progress = (message) => {
    if (!message.open) {
      if (running && (message.id === undefined || message.id === running.id)) endProgress();
      return;
    }
    endProgress();
    const ms = Math.max(0, number(message.ms));
    const fill = h('i');
    running = { id: message.id, cancel: message.cancel === true };
    progress.setAttribute('aria-label', text(message.label));
    progress.replaceChildren(
      h('div', { class: 'line' }, h('span', {}, text(message.label)),
        running.cancel ? h('button', { class: 'stop', tabindex: -1, onclick: cancelProgress }, cap('back'), t('progress_cancel')) : null),
      h('div', { class: 'track' }, fill));
    progress.hidden = false;
    fill.animate([{ transform: 'scaleX(0)' }, { transform: 'scaleX(1)' }], { duration: ms, fill: 'forwards' });
    // The Luau side closes it. This only covers a close that never comes.
    running.timer = setTimeout(endProgress, ms + 500);
  };

  // ---------------------------------------------------------------- death

  // `seconds` is what is left when the message leaves; the page counts down between messages. The page may
  // not have the mouse here, so the button names the interact key, which works from the game as well.
  const death = document.getElementById('death');
  let down = null;
  const deathLayer = layer(death, 20, {
    key: (action) => action === 'back',
    letter: (key) => key.toLowerCase() === text(keys.interact).toLowerCase() && !down?.button.hidden && (respawn(), true),
    focus: () => focus(down?.button.hidden ? null : down?.button),
  });

  handlers.death = (message) => {
    clearInterval(down?.tick);
    if (!message.visible) { down = null; deathLayer.hide(); return; }
    const fee = number(message.fee);
    down = {
      until: performance.now() + Math.max(0, number(message.seconds)) * 1000,
      allowed: message.canRespawn === true,
      timer: h('b', { role: 'timer' }),
      line: h('p'),
      button: h('button', { class: 'button primary', onclick: respawn, hidden: true },
        text(keys.interact) ? h('kbd', {}, text(keys.interact).toUpperCase()) : null,
        fee > 0 ? t('death_respawn_fee', { fee: money(fee) }) : t('death_respawn')),
    };
    down.clock = h('div', { class: 'clock' }, h('span', {}, t('death_timer')), down.timer);
    death.replaceChildren(h('div', { class: 'downed' },
      h('div', { class: 'words' }, h('h1', {}, t('death_title')), down.line), down.clock, down.button));
    down.tick = setInterval(drawDeath, 250);
    drawDeath();
    deathLayer.show();
  };

  function drawDeath() {
    if (!down) return;
    const left = Math.max(0, Math.ceil((down.until - performance.now()) / 1000));
    const ready = down.allowed && left === 0;
    down.timer.textContent = `${Math.floor(left / 60)}:${String(left % 60).padStart(2, '0')}`;
    down.line.textContent = t(ready ? 'death_ready' : 'death_wait');
    down.clock.hidden = left === 0;
    const appears = ready && down.button.hidden;
    down.button.hidden = !ready;
    if (appears && front === deathLayer) focus(down.button);
  }

  async function respawn() {
    const mine = down;
    if (!mine || mine.button.disabled) return;
    mine.button.disabled = true;
    const answer = await post('respawn');
    if (down !== mine || answer.ok) return;
    mine.button.disabled = false;
    notify({ type: 'error', text: errorText(answer.error) });
    focus(mine.button);
  }

  // ---------------------------------------------------------------- start

  handlers.init = (message) => {
    strings = { ...DEFAULT_STRINGS };
    for (const [key, value] of Object.entries(message.locale ?? {})) if (typeof value === 'string') strings[key] = value;
    if (message.currency !== undefined) currency = text(message.currency);
    if (message.keys && typeof message.keys === 'object') keys = { ...keys, ...message.keys };
    document.documentElement.lang = t('locale_code');
    applyTheme(message.theme);
    buildHud();
    drawHud({});
    for (const redraw of onInit) redraw();
  };

  function start() {
    applyTheme();
    buildHud();
    const pad = window.SixMPad; // the platform's controller helper, with its on-screen keyboard
    if (pad?.bind) pad.bind(document.body, { handle: (action, _el, source) => { fromPad(action, source); return true; } });
    window.addEventListener('message', ({ data }) => {
      if (!data || typeof data !== 'object') return;
      if (data.type === 'sixm-controller') {
        if (!pad?.bind) fromPad(data.action, data.input);
      } else if (typeof data.action === 'string' && Object.hasOwn(handlers, data.action)) handlers[data.action](data);
    });
    post('ready');
  }

  // index.html?demo shows the page in an ordinary browser with made-up data. The game never asks for it.
  document.addEventListener('DOMContentLoaded', () => {
    if (!new URLSearchParams(location.search).has('demo')) start();
    else document.head.append(h('script', { src: 'demo.js', onload: start }));
  });

  return {
    t, has, list, number, text, count, money, weight, date, h, cap, hint, post, errorText, handlers, onInit,
    layer, focus, stops, step, choice, notify,
    isFront: (l) => front === l,
    get keys() { return keys; },
    get brand() { return brand; },
    get input() { return document.documentElement.dataset.input; },
  };
})();
