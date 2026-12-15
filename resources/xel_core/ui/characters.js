// Character selection and creation. One panel on the left: the middle of the screen stays free, so a
// server can stand the character there.
'use strict';

(() => {
  const { t, h, text, list, number } = UI;
  const root = document.getElementById('characters');
  const panel = h('div', { class: 'body' });
  const acts = h('div', { class: 'acts' });
  root.append(h('div', { class: 'frame' }, panel, acts));

  let data = { max: 1, canDelete: false, list: [], models: { m: [], f: [] } };
  let view = 'pick'; // pick, delete, create
  let current = 0; // index in the list; list.length is the "new character" row
  let busy = '';
  let error = '';
  let busyTimer = 0;
  let draft = null;

  const layer = UI.layer(root, 50, {
    key(action, el) {
      if (action === 'back') {
        if (view !== 'pick' && !busy) go('pick'); // the first screen has no way out
        return true;
      }
      if (busy) return true;
      if (view === 'pick' && el?.dataset.index !== undefined) {
        if (action === 'accept') { confirmPick(); return true; }
        if (action === 'delete') { askDelete(); return true; }
      }
      if (view === 'create' && action === 'accept' && el && !el.matches('button')) { create(); return true; } // a field, or a list
      return false;
    },
    focus: land,
  });

  // The player's own body shows it, in the free middle of the screen.
  const preview = (model) => { if (text(model)) UI.post('characterLook', { model: text(model) }); };
  const person = () => data.list[current];
  const room = () => data.list.length < data.max;

  // ---------------------------------------------------------------- choosing

  function draw() {
    if (view === 'create') drawCreate();
    else drawPick();
  }

  // The server's own logo and name, when the theme has them.
  function brand() {
    const { logo, name } = UI.brand;
    if (!logo && !name) return null;
    const image = logo ? h('img', { src: logo, alt: '', onerror: () => image.remove() }) : null;
    return h('div', { class: 'brand' }, image, name ? h('span', {}, name) : null);
  }

  function drawPick() {
    const row = (index, ...content) => h('button', {
      class: 'row',
      'data-index': index,
      'aria-pressed': String(index === current),
      disabled: view === 'delete' || !!busy,
      onfocus: () => choose(index),
      onclick: () => { choose(index); if (!person()) go('create'); },
      ondblclick: () => { if (person()) confirmPick(); },
    }, content);

    panel.replaceChildren(...[
      brand(),
      h('header', {}, h('h1', {}, t('characters_title')),
        h('span', { class: 'aside' }, t('characters_count', { used: data.list.length, max: data.max }))),
      h('div', { class: 'rows' },
        data.list.map((p, i) => row(i, h('span', { class: 'name' }, text(p.fullname)), h('span', { class: 'aside' }, text(p.job)))),
        room() ? row(data.list.length, h('span', { class: 'name' }, t('characters_new')), icon('plus')) : null),
      h('div', { class: 'below' })].filter(Boolean));
    drawBelow();
  }

  // Under the list: who the chosen one is, and what can be done.
  function drawBelow() {
    const below = panel.querySelector('.below');
    const p = person();
    const parts = [];
    if (p && view === 'pick') {
      const facts = [
        ['character_dob', UI.date(p.dob)],
        ['character_sex', t(p.sex === 'f' ? 'sex_f' : 'sex_m')],
        ['hud_cash', UI.money(number(p.cash))],
        ['hud_bank', UI.money(number(p.bank))],
        ['characters_last_played', p.lastPlayed ? UI.date(p.lastPlayed) : t('characters_never_played')],
        ['character_id', text(p.citizenid)],
      ];
      parts.push(h('dl', {}, facts.map(([key, value]) => h('div', {}, h('dt', {}, t(key)), h('dd', {}, value)))));
    }
    if (view === 'delete' && p) {
      parts.push(h('div', { class: 'ask' }, h('h2', {}, t('characters_delete_title', { name: text(p.fullname) })),
        h('p', {}, t('characters_delete_text'))));
    }
    if (error) parts.push(h('p', { class: 'error', role: 'alert' }, error));
    if (busy) parts.push(h('p', { class: 'busy' }, busy));
    below.hidden = parts.length === 0;
    below.replaceChildren(...parts);
    const buttons = [];
    if (view === 'delete' && !busy) {
      buttons.push(
        h('button', { class: 'button', 'data-land': '', onclick: () => go('pick') }, UI.cap('back'), t('characters_delete_keep')),
        h('button', { class: 'button danger', onclick: remove }, t('characters_delete_confirm')));
    } else if (p && !busy) {
      buttons.push(h('button', { class: 'button primary', onclick: confirmPick }, UI.cap('accept'), t('characters_play')));
      if (data.canDelete) buttons.push(h('button', { class: 'button', onclick: askDelete }, UI.cap('destroy'), t('characters_delete')));
    } else if (room() && !busy) buttons.push(h('button', { class: 'button primary', onclick: confirmPick }, UI.cap('accept'), t('create_submit')));
    showActs(buttons);
  }

  function showActs(buttons) {
    acts.replaceChildren(...(buttons.length ? [h('div', { class: 'buttons' }, buttons)] : []));
  }

  function choose(index) {
    if (index === current || view !== 'pick' || busy) return;
    current = index;
    preview(person()?.model);
    error = '';
    for (const row of panel.querySelectorAll('.row')) row.setAttribute('aria-pressed', String(Number(row.dataset.index) === current));
    drawBelow();
  }

  function land() {
    if (view === 'pick') UI.focus(panel.querySelector(`[data-index="${current}"]`));
    else if (view === 'delete') UI.focus(acts.querySelector('[data-land]'));
    else UI.focus(draft?.inputs.firstname);
  }

  function go(next) {
    view = next;
    error = '';
    draft = null;
    draw();
    land();
  }

  // ---------------------------------------------------------------- requests

  function setBusy(words) {
    clearTimeout(busyTimer);
    busy = words;
    // The answer is a new `characters` message. If none comes, give the screen back.
    if (words) busyTimer = setTimeout(() => fail(t('error_no_answer')), 20000);
  }

  function fail(words) {
    setBusy('');
    error = words;
    if (view === 'create') drawFoot();
    else { draw(); land(); }
  }

  async function send(route, body, words) {
    if (busy) return;
    error = '';
    setBusy(words);
    if (view === 'create') drawFoot();
    else draw();
    const answer = await UI.post(route, body);
    if (!answer.ok && busy) fail(UI.errorText(answer.error));
  }

  function confirmPick() {
    const p = person();
    if (p) send('characterSelect', { citizenid: p.citizenid }, t('characters_loading', { name: text(p.fullname) }));
    else if (room()) go('create');
  }

  function askDelete() {
    if (data.canDelete && person() && !busy) go('delete');
  }

  function remove() {
    const p = person();
    view = 'pick';
    send('characterDelete', { citizenid: p.citizenid }, t('characters_deleting', { name: text(p.fullname) }));
  }

  // ---------------------------------------------------------------- creating

  function drawCreate() {
    const values = { sex: 'm', model: undefined };
    const inputs = {};
    const input = (name, size, { label, then, ...extra }) => {
      inputs[name] = h('input', {
        type: 'text', maxlength: size, autocomplete: 'off', spellcheck: 'false', 'aria-label': label, ...extra,
        oninput: () => {
          for (const el of Object.values(inputs)) el.removeAttribute('aria-invalid');
          if (error && !busy) { error = ''; drawFoot(); }
          then?.(inputs[name]);
        },
      });
      return inputs[name];
    };
    const field = (key, className, control) => h('div', { class: `field ${className}` }, h('span', { class: 'label' }, t(key)), control);
    const name = (key) => field(`character_${key}`, 'half', input(key, 24, { label: t(`character_${key}`) }));

    // Date of birth: three short fields in the order the locale wants, moving on when one is full.
    const PIECES = { d: ['dob_day', 2], m: ['dob_month', 2], y: ['dob_year', 4] };
    const given = [...t('dob_order')].filter((c) => Object.hasOwn(PIECES, c));
    const order = new Set(given).size === 3 ? given : ['m', 'd', 'y'];
    const dob = h('div', { class: 'dob' }, order.map((c, i) => input(c, PIECES[c][1], {
      label: t(PIECES[c][0]),
      placeholder: t(PIECES[c][0]),
      inputmode: 'numeric',
      class: `dob-${c}`,
      then: (el) => {
        el.value = el.value.replace(/\D/g, '');
        if (el.value.length === PIECES[c][1] && order[i + 1] && UI.input !== 'pad') inputs[order[i + 1]].focus();
      },
    })));

    const look = h('div', { class: 'field wide' });
    const show = () => preview(data.models[values.sex].find((m) => m.id === values.model)?.model);
    const dress = () => {
      const models = data.models[values.sex].map((m) => ({ value: m.id, label: text(m.label) || text(m.id) }));
      values.model = models[0]?.value;
      show();
      look.hidden = models.length < 2;
      look.replaceChildren(h('span', { class: 'label' }, t('character_look')),
        UI.choice({ options: models, value: values.model, label: t('character_look'), onchange: (id) => { values.model = id; show(); } }).el);
    };
    const sex = UI.choice({
      options: ['m', 'f'].map((value) => ({ value, label: t(`sex_${value}`) })),
      value: values.sex,
      label: t('character_sex'),
      onchange: (value) => { values.sex = value; dress(); },
    });
    dress();

    draft = { inputs, values };
    panel.replaceChildren(...[
      brand(),
      h('header', {}, h('h1', {}, t('create_title'))),
      h('div', { class: 'fields' },
        name('firstname'), name('lastname'),
        field('character_dob', 'half', dob), field('character_sex', 'half', sex.el),
        field('character_nationality', 'wide', input('nationality', 32, { label: t('character_nationality') })),
        look),
      h('div', { class: 'below' })].filter(Boolean));
    drawFoot();
  }

  function drawFoot() {
    const below = panel.querySelector('.below');
    below.replaceChildren(...[
      error ? h('p', { class: 'error', role: 'alert' }, error) : null, busy ? h('p', { class: 'busy' }, busy) : null].filter(Boolean));
    below.hidden = !error && !busy;
    showActs(busy ? [] : [
      h('button', { class: 'button primary', onclick: create }, UI.cap('accept'), t('create_submit')),
      h('button', { class: 'button', onclick: () => go('pick') }, UI.cap('back'), t('create_back'))]);
  }

  function create() {
    if (busy) return;
    const { inputs, values } = draft;
    const value = (name) => inputs[name].value.trim().replace(/\s+/g, ' ');
    const bad = (key, ...fields) => {
      for (const f of fields) f.setAttribute('aria-invalid', 'true');
      error = t(`create_need_${key}`);
      drawFoot();
      UI.focus(fields.find((f) => !f.value) ?? fields[0]);
    };
    if (!value('firstname')) { bad('firstname', inputs.firstname); return; }
    if (!value('lastname')) { bad('lastname', inputs.lastname); return; }
    const [y, m, d] = ['y', 'm', 'd'].map((c) => Number(inputs[c].value));
    const day = new Date(y, m - 1, d);
    if (y < 1900 || day.getFullYear() !== y || day.getMonth() !== m - 1 || day.getDate() !== d || day > new Date()) {
      bad('dob', inputs.y, inputs.m, inputs.d);
      return;
    }
    if (!value('nationality')) { bad('nationality', inputs.nationality); return; }
    send('characterCreate', {
      firstname: value('firstname'),
      lastname: value('lastname'),
      dob: `${y}-${String(m).padStart(2, '0')}-${String(d).padStart(2, '0')}`,
      sex: values.sex,
      nationality: value('nationality'),
      model: values.model,
    }, t('create_busy'));
  }

  // ---------------------------------------------------------------- messages

  UI.handlers.characters = (message) => {
    const wasBusy = !!busy;
    setBusy('');
    error = '';
    if (!message.open) {
      layer.hide();
      panel.replaceChildren();
      acts.replaceChildren();
      draft = null;
      view = 'pick';
      return;
    }
    const people = list(message.list);
    data = {
      max: number(message.max, 1),
      canDelete: message.canDelete === true,
      list: people,
      models: { m: list(message.models?.m), f: list(message.models?.f) },
    };
    // A refresh doesn't wipe a half-filled form.
    if (layer.open && view === 'create' && !wasBusy) { drawFoot(); return; }
    view = people.length ? 'pick' : 'create';
    current = Math.max(0, Math.min(current, people.length - 1));
    draw();
    if (layer.open) land();
    else layer.show();
  };

  UI.handlers.charactersError = (message) => {
    if (layer.open) fail(text(message.text) || t('error_generic'));
  };

  UI.onInit.push(() => { if (layer.open && view !== 'create') { draw(); land(); } });
})();
