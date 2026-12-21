/* XEL framework (https://github.com/xel-framework/xel). Copyright (c) the XEL authors. LGPL-3.0-or-later: see LICENSE. */
// Reports: from the player to the staff and back. `node tests/report.test.mjs [part of a name]`
import { Server, test, finish, until, sleep } from './harness.mjs';

const PAUSE = 3;
const s = await new Server({
  ours: ['xel_core', 'xel_chat', 'xel_report'],
  stocks: [],
  config: 'Config.debug = true',
  files: { 'xel_report/config.luau': t => t.replace('pause = 60', `pause = ${PAUSE}`).replace('keep = 40', 'keep = 3') },
}).start();
await s.line(/XEL .* ready/);

let ann, bob, mod, help;
const told = async (p, pattern, act) => { const from = p.events.length; await act(); return p.told(pattern, from); };
const menu = (p, title) => until(`${p.name} to see "${title}"`, () => p.ui.kind === 'menu' && p.ui.def.title === title && p.ui);
const rows = ui => ui.def.items.map(i => i.label);
const open = async (p, name) => { p.ui = {}; p.say('/reports'); await menu(p, 'Reports'); await p.choose(name); return until('the report', () => p.ui.kind === 'menu' && /^Report #/.test(p.ui.def.title) && p.ui); };
const report = async (p, text) => { await sleep(PAUSE * 1000 + 50); return told(p, /Your report #\d+|already have|Too many/, () => p.say('/report ' + text)); };
const arrive = async (name, first, at) => {
  const p = await s.join(name, at);
  await p.hello();
  if (!p.data) await (p.characters.list.length ? p.select(0) : p.create(first, 'Moss'));
  return p;
};
const quiet = async (p, pattern, act) => { const from = p.events.length; await act(); await sleep(400); const t = p.notices(from).find(x => pattern.test(x)); if (t) throw new Error(`${p.name} was told: ${t}`); };

await test('two players, a helper and a moderator', async () => {
  ann = await arrive('ann', 'Ann', [0, 0, 10]); bob = await arrive('bob', 'Bob', [10, 0, 10]);
  help = await arrive('help', 'Hal', [500, 0, 10]);
});

await test('nobody of the staff is here: it waits, and who arrives is told', async () => {
  await told(ann, /Nobody of the staff is here/, () => ann.say('/report stuck under the bridge'));
  await s.run(`setgroup ${help.id} helper`, /group helper/);
  mod = await arrive('mod', 'Mia', [700, 0, 10]);
  await s.run(`setgroup ${mod.id} mod`, /group mod/);
  await mod.leave();
  mod = null;
  await sleep(500);
  const p = await s.join('mod', [700, 0, 10]);
  await p.hello();
  const from = p.events.length;
  if (!p.data) await p.select(0);
  await p.told(/Open reports: 1/, Math.max(0, from - 20));
  mod = p;
});

await test('players can\'t see the reports', async () => {
  await told(ann, /not allowed/, () => ann.say('/reports'));
  if (ann.ui.id) throw new Error('a menu');
});

await test('a report reaches the staff and nobody else', async () => {
  const h = help.events.length, m = mod.events.length;
  await quiet(ann, /robbed/, () => report(bob, 'somebody robbed me'));
  for (const [p, from] of [[help, h], [mod, m]]) await p.told(new RegExp(`Report #2 from Bob Moss \\(#${bob.id}\\): somebody robbed me`), from);
});

await test('too soon, too many, too long', async () => {
  await told(bob, /another report in \d+ seconds/, () => bob.say('/report again'));
  await report(bob, 'again');
  if (!/already have 2/.test(await report(bob, 'and again'))) throw new Error('a third one');
  await told(ann, /too long/, () => ann.say('/report ' + 'x'.repeat(301)));
});

await test('the list is full: refused while everyone is here', async () => {
  if (!/Too many/.test(await report(ann, 'one more'))) throw new Error('it went');
});

await test('a helper goes to the player, and can\'t bring them', async () => {
  const ui = await open(help, 'Ann Moss');
  if (rows(ui).some(r => /Bring/.test(r))) throw new Error('a helper is offered to bring');
  const from = help.events.length, a = ann.events.length, m = mod.events.length;
  if ((await help.back()).def.title !== 'Reports') throw new Error('not back to the list');
  await help.choose('Ann Moss'); await help.shut();
  await open(help, 'Ann Moss');
  await help.choose('Go to them');
  const e = await help.next('xel:body:teleport', () => true, 4000, from);
  if (Math.abs(e.args[0].x) > 1) throw new Error(JSON.stringify(e.args));
  await ann.told(/^help is looking at your report #1/, a);
  await mod.told(/Report #1 is with help/, m);
});

await test('a moderator answers, then brings them; it stays with the first one', async () => {
  await open(mod, 'Ann Moss');
  await quiet(ann, /is looking at/, async () => {
    await told(ann, /^mod, about your report #1: on my way/, async () => { await mod.choose('^Answer'); await mod.fill({ text: 'on my way' }); });
  });
  const from = ann.events.length;
  await mod.choose('Bring them');
  const e = await ann.next('xel:body:teleport', () => true, 4000, from);
  if (Math.abs(e.args[0].x - 700) > 1) throw new Error(JSON.stringify(e.args));
});

await test('lies in the menu and in the answer do nothing', async () => {
  for (const lie of [0, 1, 2, 99, 1.5, 'close', { value: 'close' }]) {
    const ui = await open(help, 'Ann Moss');
    help.emit('xel:ui:result', ui.id, lie);
  }
  for (const lie of [{ text: 'y'.repeat(301) }, { text: 5 }, {}, 'x']) {
    await open(help, 'Ann Moss');
    await quiet(ann, /about your report/, async () => { await help.choose('^Answer'); await help.fill(lie); });
  }
});

await test('closed while someone else has it open', async () => {
  await open(help, 'Ann Moss');
  await help.choose('^Answer');
  await until('the form', () => help.ui.kind === 'dialog');
  await open(mod, 'Ann Moss');
  await told(ann, /^mod closed your report #1/, () => mod.choose('Close it'));
  await quiet(ann, /about your report/, () => told(help, /That report is closed/, () => help.fill({ text: 'hello?' })));
});

await test('demoted with the menu open', async () => {
  await open(help, 'Bob Moss');
  await s.run(`setgroup ${help.id} user`, /group user/);
  await quiet(bob, /closed your report/, () => told(help, /not allowed/, () => help.choose('Close it')));
  await told(help, /not allowed/, () => help.say('/reports'));
});

await test('in another world: out of reach', async () => {
  bob.emit('sixm:mode', true);
  await sleep(300);
  await open(mod, 'Bob Moss');
  const from = mod.events.length;
  await told(mod, /in another world/, () => mod.choose('Go to them'));
  if (mod.events.slice(from).some(e => e.name === 'xel:body:teleport')) throw new Error('went all the same');
  bob.emit('sixm:mode', false);
  await sleep(300);
});

await test('gone with the menu open; the oldest of who left makes way, and only that', async () => {
  if (!/went to the staff/.test(await report(ann, 'third one'))) throw new Error('the list was not full');
  await open(mod, 'Bob Moss');
  await bob.leave();
  await sleep(800);
  await told(mod, /not here any more/, () => mod.choose('Go to them'));
  if (!/went to the staff/.test(await report(ann, 'room now'))) throw new Error('no room made');
  mod.ui = {};
  mod.say('/reports');
  const list = rows(await menu(mod, 'Reports')).join();
  if (list !== '#3 Bob Moss,#4 Ann Moss,#5 Ann Moss') throw new Error(list);
});

await test('leaving and coming back doesn\'t shorten the wait', async () => {
  await open(mod, '#4');
  await told(ann, /closed your report #4/, () => mod.choose('Close it'));
  await report(ann, 'quick');
  await ann.leave();
  ann = await arrive('ann', 'Ann', [0, 0, 10]);
  await told(ann, /another report in \d/, () => ann.say('/report quick again'));
});

await test('no script error', async () => {
  if (s.errors().length) throw new Error(s.errors().join('\n      '));
});
await s.remove();
finish();
