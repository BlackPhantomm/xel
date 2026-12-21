/* XEL framework (https://github.com/xel-framework/xel). Copyright (c) the XEL authors. LGPL-3.0-or-later: see LICENSE. */
// What the HUD shows at the wheel: speed, fuel, lights, and whatever else is known of the vehicle. It is part of
// #hud, so it comes and goes with it. The places and the look are in main.css, under "the vehicle".
// The contract is docs/dev/contracts.md, section 6.
'use strict';

(() => {
  const { h, svg, number } = UI;
  const STYLES = ['dial', 'bars'];
  const UNITS = { kmh: [1, 'km/h', 1, 'km'], mph: [0.621371, 'mph', 0.621371, 'mi'], kn: [0.539957, 'kn', 1, 'km'] };
  const FROM = -135; // degrees, clockwise from the top: where the big band begins, and how far it goes
  const SWEEP = 270;
  const RED = 0.85; // of the revs, where the red begins
  const LOW = 15; // percent of fuel
  const HURT = 70; // percent of the body: under it, it is worth showing

  // The glyphs of a dashboard, on the grid of icons.js.
  const GLYPHS = {
    pump: 'M4 3h10v18h1v1.5H3V21h1zM6 5.2v5h6v-5zM15 10.5h1.5a2 2 0 0 1 2 2V17a1 1 0 0 0 2 0V9.8L17.2 6.5 18.4 5.3l3.2 3.2a2 2 0 0 1 .6 1.4V17a2.8 2.8 0 0 1-5.6 0v-4.5H15z',
    low: 'M13 4.5c5 0 9 3 9 7.5s-4 7.5-9 7.5c-1.6-2-2.2-4.6-2.2-7.5S11.4 6.5 13 4.5zM1.5 6.8l7.5-2v2.1l-7.5 2zM1.5 11.8l6.9-1.8v2.1l-6.9 1.8zM1.5 16.8l7.5-2v2.1l-7.5 2z',
    high: 'M13 4.5c5 0 9 3 9 7.5s-4 7.5-9 7.5c-1.6-2-2.2-4.6-2.2-7.5S11.4 6.5 13 4.5zM1.5 5.8h7.5v2.1H1.5zM1.5 10.95h6.9v2.1H1.5zM1.5 16.1h7.5v2.1H1.5z',
    gauge: 'M12 4a10 10 0 0 1 8.2 15.7H3.8A10 10 0 0 1 12 4zM12 7a1.2 1.2 0 1 0 .01 0zM5.8 12.5a1.2 1.2 0 1 0 .01 0zM18.2 12.5a1.2 1.2 0 1 0 .01 0zM16.2 8.2l-5.6 5.2a2.2 2.2 0 1 0 2.8 2.8z',
    turn: 'M10.5 4v5H22v6H10.5v5L2 12z',
    engine: 'M8 5h7v1.8h-2.3V8.5H16l2 2.5h1.5V9H22v9h-2.5v-2H18l-2 3H8.5L6 16.5H4.5V18.5H2v-7.5h2.5v2H6V10l1.8-1.5h2.5V6.8H8z',
    belt: 'M12 2a3 3 0 1 1-.01 0zM8.5 9h7l2 12h-3.2L8.9 12.5 8 21H5.5zM11 10.5l5 8-.8-6z',
  };
  const glyph = (name) => svg('svg', { class: 'glyph', viewBox: '-1 -1 26 26', 'aria-hidden': 'true' },
    svg('path', { d: GLYPHS[name] ?? ICONS[name], 'fill-rule': 'evenodd' }));

  // ---------------------------------------------------------------- the ring

  // A band like the HUD's bars, bent: the same thin dark edge, the same greyed colour where it is empty. `sweep` and
  // `from` are in degrees, clockwise, from the top.
  const C = 100;
  const at = (angle, r) => [C + r * Math.sin(angle * Math.PI / 180), C - r * Math.cos(angle * Math.PI / 180)].map((v) => v.toFixed(2)).join(' ');
  function band(from, sweep, inner, outer) {
    const to = from + sweep;
    const large = Math.abs(sweep) > 180 ? 1 : 0;
    const way = sweep > 0 ? 1 : 0;
    return `M${at(from, outer)}A${outer} ${outer} 0 ${large} ${way} ${at(to, outer)}L${at(to, inner)}A${inner} ${inner} 0 ${large} ${1 - way} ${at(from, inner)}Z`;
  }
  const middle = (from, sweep, r) => `M${at(from, r)}A${r} ${r} 0 ${Math.abs(sweep) > 180 ? 1 : 0} ${sweep > 0 ? 1 : 0} ${at(from + sweep, r)}`;

  function arc(name, from, sweep, inner, outer, marks, red) {
    const g = svg('g', { class: `arc-${name}` });
    const r = (inner + outer) / 2;
        g.append(svg('path', { class: 'empty', d: band(from, sweep, inner, outer) }));
    if (red) g.append(svg('path', { class: 'red', d: band(from + sweep * RED, sweep * (1 - RED), inner, outer) }));
    g.append(svg('path', { class: 'fill', d: middle(from, sweep, r), pathLength: 1, 'stroke-width': outer - inner }));
    for (let i = 1; i < marks; i += 1) {
      const a = from + sweep * i / marks;
      g.append(svg('path', { class: 'notch', d: `M${at(a, inner)}L${at(a, inner + (outer - inner) * 0.42)}` }));
    }
    g.append(svg('path', { class: 'edge', d: band(from, sweep, inner, outer) }));
    return g;
  }

  // ---------------------------------------------------------------- what it is made of

  let root = null;
  let parts = {};
  let style = 'dial';
  let set = {};
  let values = {};

  function build() {
    const digits = [0, 1, 2].map(() => h('i'));
    const bar = (name, picture) => {
      return h('div', { class: `meter ${name}` }, h('span', { class: 'lamp' }, glyph(picture)), h('span', { class: 'gauge-bar' }, h('i')));
    };
    const lamp = (name, picture = name) => h('span', { class: 'lamp', 'data-lamp': name }, glyph(picture));
    const dial = svg('svg', { class: 'dial', viewBox: '0 0 200 200', 'aria-hidden': 'true' });
    const main = arc('speed', FROM, SWEEP, 82, 97, 8, true);
    const needle = svg('g', { class: 'needle' }, svg('path', { d: `M${C} ${C - 99.5}V${C - 78}` }));
    const tank = arc('fuel', -142, -76, 84, 95, 0);
    dial.append(tank, main, needle);
    parts = {
      digits, dial, needle,
      speed: h('b', { class: 'speed outlined' }, digits),
      unit: h('span', { class: 'caps outlined unit' }),
      gear: h('b', { class: 'gear' }),
      way: h('span', { class: 'caps outlined way' }),
      high: h('span', { class: 'caps outlined height' }),
      pace: bar('pace', 'gauge'), fuel: bar('fuel', 'pump'), body: bar('body', 'car'),
      left: lamp('left', 'turn'), right: lamp('right', 'turn'), lights: lamp('lights', 'low'), beams: lamp('beams', 'high'),
      engine: lamp('engine'), lock: lamp('lock', 'key'), belt: lamp('belt'), pump: lamp('pump'),
    };
    const p = parts;
    root = h('div', { id: 'drive', 'data-style': style, 'data-side': set.side === 'right' ? 'right' : 'map' },
      p.dial,
      h('div', { class: 'face' }, p.speed, h('div', { class: 'under' }, p.left, p.unit, p.right)),
      p.pump, p.gear,
      h('div', { class: 'lamps' }, p.lights, p.beams, p.engine, p.lock, p.belt),
      style === 'bars' ? h('div', { class: 'meters' }, p.pace, p.fuel, p.body) : null,
      h('div', { class: 'beside' }, style === 'bars' ? null : p.body, p.high, p.way));
    document.getElementById('hud').append(root);
  }

  const share = (value) => Math.max(0, Math.min(1, value));
  const lit = (el, on) => el.toggleAttribute('data-on', !!on);
  const write = (el, words) => { if (el.textContent !== words) el.textContent = words; };

  // While the player arranges the HUD on foot.
  const SAMPLE = { open: true, kind: 'car', speed: 87, fuel: 62, body: 96, odometer: 187.4 };

  function draw() {
    if (!root) return;
    const v = UI.editing === 'hud' && values.open !== true ? SAMPLE : values;
    root.toggleAttribute('data-open', v.open === true);
    if (v.open !== true) return;
    root.dataset.kind = v.kind ?? 'car';
    const [by, unit, far, length] = UNITS[v.kind === 'boat' || v.kind === 'air' ? 'kn' : set.unit] ?? UNITS.kmh;
    const speed = Math.min(999, Math.round(number(v.speed) * by));
    const shown = String(speed).padStart(3, ' ');
    parts.digits.forEach((el, i) => { write(el, shown[i].trim()); el.toggleAttribute('data-none', shown[i] === ' '); });
    write(parts.unit, unit);

    // The big band is the engine's when something tells us the revs. Without them it is the speed's, and says so by
    // having no red zone.
    const revs = typeof v.rpm === 'number';
    const part = share(revs ? v.rpm : number(v.speed) / number(set.full?.[v.kind ?? 'car'], 260));
    root.toggleAttribute('data-revs', revs);
    root.toggleAttribute('data-red', revs && part >= RED);
    root.style.setProperty('--part', part.toFixed(3));
    parts.needle.style.transform = `rotate(${(FROM + SWEEP * part).toFixed(1)}deg)`;
    const gear = v.gear === undefined || v.gear === false ? '' : typeof v.gear === 'number' ? (v.gear < 0 ? 'R' : v.gear === 0 ? 'N' : String(v.gear)) : UI.text(v.gear).slice(0, 2);
    write(parts.gear, gear);
    lit(parts.gear, gear);

    const fuel = typeof v.fuel === 'number';
    root.toggleAttribute('data-fuel', fuel);
    root.toggleAttribute('data-low', fuel && v.fuel <= LOW);
    root.style.setProperty('--fuel', share(number(v.fuel) / 100).toFixed(3));
    const body = typeof v.body === 'number';
    lit(parts.body, body && (v.body < HURT || v.peek));
    root.style.setProperty('--body', share(number(v.body) / 100).toFixed(3));

    write(parts.way, typeof v.odometer === 'number' ? `${(v.odometer * far).toFixed(1)} ${length}` : '');
    write(parts.high, typeof v.height === 'number' ? `${UI.t('hud_height')} ${Math.round(v.height)} m` : '');
    const turn = v.indicators;
    lit(parts.left, turn === 'left' || turn === 'hazard');
    lit(parts.right, turn === 'right' || turn === 'hazard');
    lit(parts.lights, v.headlights === true && v.beams !== true);
    lit(parts.beams, v.beams === true);
    lit(parts.engine, v.engine === false);
    lit(parts.lock, v.locked === true);
    lit(parts.belt, v.belt === false);
  }

  // A patch, like `hud`: only what changed.
  UI.handlers.drive = (message) => {
    for (const [key, value] of Object.entries(message)) if (key !== 'action') values[key] = value;
    draw();
  };

  UI.redrawDrive = draw;
  UI.drive = (settings) => {
    set = settings && typeof settings === 'object' ? settings : {};
    style = STYLES.includes(set.style) ? set.style : STYLES[0];
    root?.remove();
    root = null;
    if (set.enabled === false) return;
    build();
    draw();
  };
})();
