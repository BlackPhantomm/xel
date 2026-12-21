/* XEL framework (https://github.com/xel-framework/xel). Copyright (c) the XEL authors. LGPL-3.0-or-later: see LICENSE. */
// Dice: what is rolled, and who reads it. `node tests/dice.test.mjs`
import { test, finish, until, sleep } from './harness.mjs';
import { boot, play } from './cars.mjs';

const s = await boot({
  ours: ['xel_core', 'xel_chat', 'xel_dice'],
  settings: { xel_dice: t => t + '\nConfig.pause = 0.1\n' },
  probe: 'go("t_cuff", function(w) return XEL.getPlayer(tonumber(w[1])):setMeta("cuffed", w[2] == "true") end)\n',
});
const ann = await play(s, 'ann', [0, 0, 10]), bob = await play(s, 'bob', [15, 0, 10]), cat = await play(s, 'cat', [25, 0, 10]);
const lines = (p, from, tag) => p.events.slice(from).filter(e => e.name === 'chat:add' && e.args[0].tag?.text === tag).map(e => e.args[0]);
const throws = async (line, tag = 'Dice') => {
  await sleep(150);
  const from = bob.events.length, far = cat.events.length, own = ann.events.length;
  ann.say(line);
  const l = await until('the throw', () => lines(bob, from, tag)[0]);
  await until('her own line', () => lines(ann, own, tag).length === 1);
  if (lines(cat, far, tag).length) throw new Error('read from afar');
  if (l.kind !== 'me' || l.author !== 'Ann Dale') throw new Error(JSON.stringify(l));
  return l.text;
};

await test('dice: every number possible, the sum right, read by those nearby only', async () => {
  const seen = new Set();
  for (let i = 0; i < 12; i++) {
    const m = (await throws('/roll 10d6')).match(/^rolls 10d6: ([\d +]+) = (\d+)$/);
    const each = m[1].split(' + ').map(Number);
    if (each.length !== 10 || each.some(n => n < 1 || n > 6) || each.reduce((a, b) => a + b) !== Number(m[2])) throw new Error(m[0]);
    each.forEach(n => seen.add(n));
  }
  if (seen.size !== 6) throw new Error([...seen].join());
  if (!/^rolls 1d6: [1-6]$/.test(await throws('/roll'))) throw new Error('/roll alone');
  if (!/^rolls 1d20: \d+$/.test(await throws('/roll D20'))) throw new Error('D20');
});

await test('a coin has two sides', async () => {
  const seen = new Set();
  for (let i = 0; i < 40 && seen.size < 2; i++) seen.add(await throws('/coin', 'Coin'));
  if ([...seen].sort().join() !== 'tosses a coin: heads,tosses a coin: tails') throw new Error([...seen].join());
});

await test('dice that don\'t exist', async () => {
  const from = bob.events.length;
  for (const bad of ['0d6', '11d6', '2d1', '2d101', '-1d6', '2d', '6', 'd', '2d6d6', '1.5d6', '99999999999999999999d6', '2d1e1']) {
    const mine = ann.events.length;
    ann.say('/roll ' + bad);
    await ann.told(/Type \/roll 2d6/, mine);
  }
  if (lines(bob, from, 'Dice').length) throw new Error('rolled');
});

await test('a /me can\'t pass for a throw, and nobody throws in handcuffs or in a flood', async () => {
  let from = bob.events.length;
  ann.say('/me rolls 2d6: 6 + 6 = 12');
  const e = await bob.next('chat:add', a => a[0].kind === 'me', 4000, from);
  if (e.args[0].tag) throw new Error('it has the mark');
  await s.run(`t_cuff ${ann.id} true`, /t_cuff: true/);
  from = ann.events.length;
  ann.say('/roll'); await ann.told(/in your state/, from);
  await s.run(`t_cuff ${ann.id} false`, /t_cuff: true/);
  await sleep(150);
  from = bob.events.length;
  ann.say('/roll'); ann.say('/coin');
  await sleep(400);
  if (lines(bob, from, 'Dice').length !== 1 || lines(bob, from, 'Coin').length) throw new Error('both went');
});

await test('no script error', async () => {
  if (s.errors().length) throw new Error(s.errors().join('\n      '));
});
await s.remove();
finish();
