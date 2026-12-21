/* XEL framework (https://github.com/xel-framework/xel). Copyright (c) the XEL authors. LGPL-3.0-or-later: see LICENSE. */
// The radio: who hears what, and when one goes off. `node tests/radio.test.mjs [part of a name]`
import { Server, test, finish, until, sleep } from './harness.mjs';

const s = await new Server({
  ours: ['xel_core', 'xel_chat', 'xel_jobs', 'xel_radio'],
  stocks: [],
  files: { 'xel_jobs/config.luau': t => t.replace('pause = 10, -- seconds between two changes', 'pause = 1,') },
  config: 'Config.debug = true\nConfig.start.items = { { name = "radio", count = 1 } }',
}).start();
await s.line(/XEL .* ready/);

let ann, bob, cat, cop;
const told = async (p, pattern, act) => { const from = p.events.length; await act(); return p.told(pattern, from); };
const tune = (p, to) => told(p, new RegExp(`radio is on ${to.replace('.', '\\.')}`), () => p.say('/radio ' + to));
// The chat lines a group gets when one of them says `line`: {ann: ['system Radio...: hello'], ...}
const heard = async (p, line) => {
  const all = [ann, bob, cat, cop], from = all.map(x => x.events.length);
  await sleep(1050); // one line a second
  p.say('/rt ' + line);
  await sleep(350);
  return Object.fromEntries(all.map((x, i) => [x.name, x.events.slice(from[i]).filter(e => e.name === 'chat:add').map(e => `${e.args[0].kind} ${e.args[0].author ?? ''} ${e.args[0].text}`)]));
};
const same = (a, b) => { if (JSON.stringify(a) !== JSON.stringify(b)) throw new Error(`${JSON.stringify(a)} instead of ${JSON.stringify(b)}`); };

await test('four people with a radio, two of them side by side', async () => {
  ann = await s.join('ann', [0, 0, 10]); bob = await s.join('bob', [5, 0, 10]); cat = await s.join('cat', [900, 0, 10]); cop = await s.join('cop', [1800, 0, 10]);
  for (const [p, first] of [[ann, 'Ann'], [bob, 'Bob'], [cat, 'Cat'], [cop, 'Carla']]) { await p.hello(); await p.create(first, 'Moss'); }
});

await test('off until it is turned on', async () => {
  await told(ann, /radio is off/, () => ann.say('/rt hello'));
  await told(ann, /radio is off/, () => ann.say('/radio'));
});

await test('what isn\'t a frequency is refused', async () => {
  for (const bad of ['0', '0.9', '1000', '98.55', '-5', 'nan', '1e2', '0x20', '9'.repeat(400), 'x']) {
    await told(ann, /A frequency goes from 1\.0 to 999\.9/, () => ann.say('/radio ' + bad));
  }
  await told(ann, /radio is off/, () => ann.say('/radio'));
});

await test('heard far away on the same frequency, as speech close by, and by nobody else', async () => {
  await tune(ann, '98.5');
  await told(cat, /on 98\.5/, () => cat.say('/radio 98,5'));
  await tune(cop, '98.6');
  same(await heard(ann, 'hello'), { ann: ['system Radio 98.5, Ann Moss: hello'], bob: ['near Ann Moss hello'], cat: ['system Radio 98.5, Ann Moss: hello'], cop: [] });
});

await test('next to each other on the same frequency: once, not twice', async () => {
  await tune(bob, '98.5');
  same((await heard(ann, 'again')).bob, ['system Radio 98.5, Ann Moss: again']);
});

await test('too long, too fast, empty', async () => {
  await sleep(1050);
  await told(ann, /too long/, () => ann.say('/rt ' + 'a'.repeat(201)));
  const from = cat.events.length;
  for (let i = 0; i < 5; i++) ann.say('/rt quick');
  await sleep(400);
  same(cat.notices(from), ['quick']);
});

await test('reserved: by job, on duty, and lost with it', async () => {
  for (const f of ['1', '1.9', '3.5']) await told(ann, /is reserved/, () => ann.say('/radio ' + f));
  await s.run(`setjob ${cop.id} police 1`, /job police/);
  if (cop.data.job.onDuty) throw new Error('on duty by itself');
  await told(cop, /is reserved/, () => cop.say('/radio 1.5'));
  cop.say('/duty');
  await until('duty', () => cop.data.job.onDuty);
  await tune(cop, '1.5');
  await told(cop, /is reserved/, () => cop.say('/radio 2'));
  await tune(cop, '3.0');
  await sleep(300);
  await tune(cop, '1.5');
  await s.run(`setjob ${cat.id} police 1`, /job police/);
  cat.say('/duty');
  await until('duty', () => cat.data.job.onDuty);
  await tune(cat, '1.5');
  same((await heard(cop, 'in position')).cat, ['system Radio 1.5, Carla Moss: in position']);
  await told(cat, /can't listen to 1\.5/, () => s.run(`setjob ${cat.id} unemployed 0`));
  same((await heard(cop, 'still there?')).cat, []);
  await told(cop, /can't listen to 1\.5/, () => cop.say('/duty'));
});

await test('the form of the item does the same, with the same refusals', async () => {
  ann.ui = {};
  ann.emit('xel:inv:use', 1);
  await told(ann, /is reserved/, () => ann.fill({ frequency: '1.5' }));
  await sleep(600);
  ann.emit('xel:inv:use', 1);
  await told(ann, /on 50\.0/, () => ann.fill({ frequency: '50' }));
  for (const lie of [{ frequency: 50 }, { frequency: { x: 1 } }, 'x']) {
    await sleep(600);
    ann.emit('xel:inv:use', 1);
    await ann.fill(lie);
  }
  await told(ann, /on 50\.0/, () => ann.say('/radio'));
  await sleep(600);
  ann.emit('xel:inv:use', 1);
  await told(ann, /radio is off/, () => ann.fill({}));
});

await test('no radio any more: off, and it stays off with another one', async () => {
  await tune(ann, '98.5');
  await told(bob, /can't listen to 98\.5/, () => s.run(`removeitem ${bob.id} radio 1`));
  same((await heard(ann, 'bob?')).bob, ['near Ann Moss bob?']);
  await told(bob, /don't have a radio/, () => bob.say('/radio 98.5'));
  await told(bob, /don't have a radio/, () => bob.say('/rt hello'));
  await s.run(`giveitem ${bob.id} radio 1`);
  await until('the radio', () => bob.data.items.radio === 1);
  await told(bob, /radio is off/, () => bob.say('/rt hello'));
});

await test('handed over with the form open', async () => {
  bob.ui = {};
  bob.emit('xel:inv:use', 1);
  await until('the form', () => bob.ui.kind === 'dialog');
  await s.run(`removeitem ${bob.id} radio 1`);
  await told(bob, /don't have a radio/, () => bob.fill({ frequency: '98.5' }));
});

await test('off after leaving, and after going back to the characters', async () => {
  await tune(ann, '98.5');
  ann.say('/logout');
  await until('the list', () => ann.characters && !ann.data, 15000);
  await ann.select(0);
  await told(ann, /radio is off/, () => ann.say('/radio'));
  await cat.leave();
  await sleep(500);
  cat = await s.join('cat', [900, 0, 10]);
  await cat.hello();
  if (!cat.data) await cat.select(0);
  await told(cat, /radio is off/, () => cat.say('/radio'));
});

await test('no script error', async () => {
  if (s.errors().length) throw new Error(s.errors().join('\n      '));
});
await s.remove();
finish();
