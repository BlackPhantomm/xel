/* XEL framework (https://github.com/xel-framework/xel). Copyright (c) the XEL authors. LGPL-3.0-or-later: see LICENSE. */
// Bugs: what players report and the errors of the scripts. `node tests/bug.test.mjs [part of a name]`
import { readFileSync, writeFileSync } from 'node:fs';
import { execFileSync } from 'node:child_process';
import { join } from 'node:path';
import { root, Server, test, finish, until, sleep } from './harness.mjs';

const s = await new Server({
  ours: ['xel_core', 'xel_chat', 'xel_dice', 'xel_bug'],
  stocks: [],
  config: 'Config.debug = true',
  files: {
    'xel_bug/config.luau': t => t.replace('pause = 30', 'pause = 2').replace('save = 10', 'save = 0.5').replace('perMinute = 30', 'perMinute = 5').replace('keep = 300', 'keep = 8'),
    // Three ways to fail: in a command, in a timer, in an event of the platform.
    'xel_dice/server.luau': t => t + `
XEL.registerCommand("boom", { playersOnly = true, args = { { name = "n", type = "text" } } }, function(_, args) error("boom number " .. args.n) end)
XEL.registerCommand("later", { playersOnly = true }, function() set_timeout(50, function() local x = nil; return x.y end) end)
net.on("test:event", function() error("in an event") end)`,
  },
}).start();
await s.line(/XEL .* ready/);

const file = () => { try { return JSON.parse(readFileSync(join(s.dir, 'data/xel_bug/store.json'), 'utf8')).bugs; } catch { return JSON.parse(readFileSync(join(s.dir, 'resources/xel_bug/store.json'), 'utf8')).bugs; } };
const saved = (what, check) => until(what, () => { try { const b = file(); return check(b) && b; } catch { return false; } });
const find = (list, pattern) => Object.values(list).find(x => pattern.test(x.text));
let ann, bob;

await test('two players, told that it is a test server', async () => {
  ann = await s.join('ann', [100, 200, 30]); await ann.hello();
  const from = ann.events.length;
  await ann.create('Ann', 'Moss');
  await ann.told(/This is a test server/, from);
  bob = await s.join('bob', [110, 200, 30]); await bob.hello(); await bob.create('Bob', 'Moss');
});

await test('an error in a command, a timer and an event is in the list, and still in the log', async () => {
  ann.say('/boom 12');
  await s.line(/\[xel_dice\] error: .*boom number 12/);
  await s.line(/error E\d+ \[xel_dice, server\] .*boom number 12/);
  ann.say('/later');
  await s.line(/error E\d+ \[xel_dice, server\] .*index nil/);
  ann.emit('test:event');
  await s.line(/error E\d+ \[xel_dice, server\] .*in an event/);
});

await test('the same error with another number is one error, counted', async () => {
  ann.say('/boom 13');
  const b = await saved('two of them', b => find(b.errors, /boom/)?.count === 2);
  const e = find(b.errors, /boom/);
  if (!/^\d+\.\d+\.\d+$/.test(e.version) || e.side !== 'server') throw new Error(JSON.stringify(e));
});

await test('an error of a game is taken, with who had it; nonsense and floods are not', async () => {
  ann.emit('xel:bug:error', 'xel_fuel', 'xel_fuel/client.luau:33: attempt to index nil', '0.4.1');
  bob.emit('xel:bug:error', 'xel_fuel', 'xel_fuel/client.luau:33: attempt to index nil', '0.4.1');
  const b = await saved('both', b => find(b.errors, /client\.luau:33/)?.count === 2);
  const e = find(b.errors, /client\.luau:33/);
  if (e.players.length !== 2 || e.side !== 'game' || e.players.some(p => p.length !== 8)) throw new Error(JSON.stringify(e));
  bob.emit('xel:bug:error', 'other', 'not ours'); bob.emit('xel:bug:error', 12, {}); bob.emit('xel:bug:error', 'xel_fuel', 'x'.repeat(5000)); bob.emit('xel:bug:error');
  for (let i = 0; i < 30; i++) bob.emit('xel:bug:error', 'xel_fuel', 'line ' + String.fromCharCode(97 + i % 26) + ' of a flood');
  await sleep(1200);
  const after = Object.values(file().errors);
  if (after.some(x => /not ours|xxxx/.test(x.text))) throw new Error('nonsense taken');
  if (after.filter(x => /flood/.test(x.text)).length > 4) throw new Error('a flood was taken');
});

await test('a report has the place, the last commands without their words, and their errors', async () => {
  ann.say('/coin'); ann.say('/me has a secret plan'); await sleep(300);
  const from = ann.events.length;
  ann.say('/bug the pump menu stays open');
  await ann.told(/Your report is number B\d+/, from);
  const b = await saved('the report', b => find(b.reports, /pump menu/));
  const r = find(b.reports, /pump menu/), text = JSON.stringify(r);
  if (r.name !== 'Ann Moss' || r.position.x !== 100 || r.near !== 1 || r.money.cash === undefined || !r.version) throw new Error(text);
  if (!r.commands.some(c => /\/coin$/.test(c)) || /secret/.test(text)) throw new Error('commands: ' + text);
  if (!r.errors.length || !b.errors[r.errors[0]]) throw new Error('errors: ' + text);
  if (text.includes(ann.key ?? '\0')) throw new Error('a whole key');
});

await test('the tool for whoever mends it reads the list, and one report in full', async () => {
  const path = join(s.dir, 'list.json'); writeFileSync(path, JSON.stringify({ bugs: file() }));
  const read = (...more) => execFileSync(process.execPath, [join(root, 'tools/bugs.mjs'), path, ...more], { encoding: 'utf8' });
  const all = read(), id = all.match(/^(B\d+) .*pump menu/m)?.[1];
  if (!id || !/^E\d+ .*2x, 0 players .*boom/m.test(all)) throw new Error(all);
  const one = read(id);
  if (!/Place: 100, 200, 30/.test(one) || !/Just before:[^]*\/coin/.test(one) || !/Errors of their game:[^]*client\.luau:33/.test(one)) throw new Error(one);
});

await test('one at a time, and a form when nothing is said', async () => {
  let from = ann.events.length;
  ann.say('/bug again');
  await ann.told(/another report in \d+ seconds/, from);
  await sleep(2100);
  from = ann.events.length; ann.ui = {};
  ann.say('/bug');
  await ann.fill({ kind: 'look', what: 'My hat floats', again: 'yes' });
  await ann.told(/is number B\d+/, from);
  const r = find((await saved('it', b => find(b.reports, /hat floats/))).reports, /hat floats/);
  if (r.kind !== 'look' || r.again !== 'yes') throw new Error(JSON.stringify(r));
});

await test('the staff reads, goes there and closes; a player may not', async () => {
  let from = bob.events.length;
  bob.say('/bugs');
  await bob.told(/not allowed/, from);
  await s.run(`setgroup ${bob.id} admin`, /group admin/);
  bob.ui = {}; bob.say('/bugs');
  await bob.choose('Ann Moss');
  await until('the report', () => bob.ui.kind === 'menu' && /^B\d+$/.test(bob.ui.def.title));
  const id = bob.ui.def.title;
  await bob.back(); await bob.choose('Ann Moss'); await bob.shut();
  bob.say('/bugs'); await bob.choose('Ann Moss');
  from = bob.events.length;
  await bob.choose('Close it');
  await bob.told(new RegExp(id + ' is closed'), from);
  await saved('closed', b => b.reports[id].closed);
});

await test('it is all there after a restart, and a closed error that comes back is open again', async () => {
  const e = find(file().errors, /boom/);
  await s.run('bugs close ' + e.id.toLowerCase(), new RegExp(e.id + ' is closed'));
  await s.run('restart xel_bug', /xel_bug .*started/);
  await sleep(500);
  if (!find(file().reports, /pump menu/)) throw new Error('forgotten');
  // Another script of the server, and so another minute for the same words.
  await s.run('restart xel_dice', /xel_dice .*started/);
  await sleep(1500);
  ann.say('/boom 14');
  await s.line(new RegExp(`error ${e.id} is back`));
});

await test('the list has an end', async () => {
  for (let i = 0; i < 12; i++) { ann.say('/boom ' + 'abcdefghijkl'[i]); await sleep(60); }
  await sleep(1200);
  const n = Object.keys(file().errors).length;
  if (n > 8) throw new Error(`${n} errors kept`);
});

await s.remove();
finish();
