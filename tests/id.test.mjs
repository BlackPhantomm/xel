/* XEL framework (https://github.com/xel-framework/xel). Copyright (c) the XEL authors. LGPL-3.0-or-later: see LICENSE. */
// The ID card: what it says, who can be shown it, and what stops it. `node tests/id.test.mjs [part of a name]`
import { copyFileSync, mkdirSync, writeFileSync } from 'node:fs';
import { Server, test, finish, until, sleep, root } from './harness.mjs';

// xel_jobs isn't here: the licences are put in the metadata as any script would.
const s = new Server({
  ours: ['xel_core', 'xel_id'],
  config: 'Config.debug = true\nConfig.start.items = { { name = "idcard", count = 1 } }',
  files: { 'xel_id/config.luau': t => t.replace('seconds = 20', 'seconds = 3').replace('\tpause = 5', '\tpause = 2').replace('lookPause = 10', 'lookPause = 4') },
});
const probe = s.dir + '/resources/zz_probe';
mkdirSync(probe);
copyFileSync(root + '/resources/xel_core/sdk/xel.luau', probe + '/xel.luau');
writeFileSync(probe + '/resource.toml', 'server_scripts = ["xel.luau", "probe.luau"]\n');
writeFileSync(probe + '/probe.luau', `
XEL.registerCommand("meta", { args = { { name = "player", type = "player" }, { name = "key", type = "string" }, { name = "value", type = "string" } } }, function(ctx, a)
	local value: any = a.value == "true"
	if a.key == "licences" then value = { weapon = true, boat = true, driver = false } end
	print("meta " .. tostring(a.player:setMeta(a.key, value)))
end)`);
await s.start();
await s.line(/XEL .* ready/);

let ann, bob, cat;
const labels = ui => ui.def.items.map(i => i.label);
const menu = (p, title) => until(`${p.name} to see "${title}"`, () => p.ui.kind === 'menu' && p.ui.def.title === title && p.ui);
const pause = () => sleep(600); // /id opens twice a second at most
const show = async (p, to) => { await pause(); p.ui = {}; p.say('/id'); await p.choose('^Show it'); if (to) await p.choose(to); };
// What they are told after `act`.
const told = async (p, pattern, act) => { const from = p.events.length; await act(); return p.told(pattern, from); };
const shown = (p, from) => p.events.slice(from).some(e => e.name === 'xel:ui:menu');

await test('three people, born with a card', async () => {
  ann = await s.join('ann', [0, 0, 10]); bob = await s.join('bob', [1, 0, 10]); cat = await s.join('cat', [50, 0, 10]);
  for (const [p, first, extra] of [[ann, 'Ann', { sex: 'f', nationality: 'Danish' }], [bob, 'Bob', {}], [cat, 'Cat', {}]]) {
    await p.hello();
    await p.create(first, 'Moss', extra);
    if (p.data.items.idcard !== 1) throw new Error(JSON.stringify(p.data.items));
  }
});

await test('/id: what is on one\'s own card', async () => {
  ann.say('/id');
  await ann.choose('^Look at it');
  const got = labels(await until('the card', () => ann.ui.kind === 'menu' && ann.ui.def.items.length === 6 && ann.ui)).join('|');
  const wanted = `Ann Moss|1990-05-17|Female|Danish|${ann.data.citizenid}|None`;
  if (got !== wanted) throw new Error(got);
});

await test('/id: one step back, and all of it closed', async () => {
  ann.ui = {}; await pause(); ann.say('/id'); await ann.choose('^Look at it');
  await ann.back('Ann Moss'); await ann.choose('^Show it'); await ann.back('Show it to whom?');
  await ann.choose('^Show it'); await ann.shut();
});

await test('using the item opens it too, and licences are on it', async () => {
  await s.run(`meta ${ann.id} licences x`, /meta true/);
  await pause();
  ann.ui = {};
  ann.emit('xel:inv:use', 1);
  await ann.choose('^Look at it');
  const card = await until('the card', () => ann.ui.kind === 'menu' && ann.ui.def.items.length === 6 && ann.ui);
  if (labels(card)[5] !== 'boat, weapons') throw new Error(labels(card)[5]);
});

await test('shown to someone close: both are told, and it closes by itself', async () => {
  await show(ann);
  const list = await menu(ann, 'Show it to whom?');
  if (labels(list).join() !== 'Bob Moss') throw new Error('offered: ' + labels(list));
  const a = ann.events.length, b = bob.events.length;
  await ann.choose('Bob');
  await ann.told(/You show your ID card to Bob Moss/, a);
  await bob.told(/Ann Moss shows you their ID card/, b);
  const card = await menu(bob, 'ID card');
  if (labels(card)[0] !== 'Ann Moss' || labels(card)[4] !== ann.data.citizenid) throw new Error(labels(card).join());
  await bob.next('xel:ui:close', x => x[0] === card.id, 6000, b);
});

await test('not twice in a row, nor by two people on the same screen', async () => {
  await sleep(1500);
  await show(ann, 'Bob');
  await menu(bob, 'ID card');
  await told(ann, /One moment/, () => show(ann, 'Bob'));
  cat.move([0, 1, 10]);
  await sleep(200);
  await told(cat, /Bob Moss was just shown a card/, () => show(cat, 'Bob'));
  cat.move([50, 0, 10]);
});

await test('nobody close, and someone who walks away with the list open', async () => {
  await sleep(4000);
  await told(cat, /nobody close/, () => show(cat));
  await show(ann);
  await menu(ann, 'Show it to whom?');
  bob.move([30, 0, 10]);
  await sleep(200);
  const b = bob.events.length;
  await told(ann, /Bob Moss isn't close to you any more/, () => ann.choose('Bob'));
  if (shown(bob, b)) throw new Error('bob saw it from afar');
  bob.move([1, 0, 10]);
  await sleep(200);
});

await test('rubbish as a choice shows nothing', async () => {
  const b = bob.events.length;
  for (const lie of [0, 2, -1, 1.5, 'Bob Moss', { name: 'Someone Else' }, null, true]) {
    await show(ann);
    const list = await menu(ann, 'Show it to whom?');
    ann.emit('xel:ui:result', list.id, lie);
  }
  if (shown(bob, b)) throw new Error('bob saw a card');
});

await test('the card goes while the list is open', async () => {
  await show(ann);
  await menu(ann, 'Show it to whom?');
  await s.run(`removeitem ${ann.id} idcard 1`);
  await until('no card', () => !ann.data.items.idcard);
  const b = bob.events.length;
  await told(ann, /don't have your ID card/, () => ann.choose('Bob'));
  if (shown(bob, b)) throw new Error('shown without a card');
  await pause();
  await told(ann, /don't have your ID card/, () => ann.say('/id'));
});

await test('someone else\'s card is not one\'s own; a blank one is', async () => {
  bob.emit('xel:inv:give', ann.id, 1, 1);
  await until('bob\'s card in ann\'s pockets', () => ann.data.items.idcard === 1);
  await pause();
  await told(ann, /don't have your ID card/, () => ann.say('/id'));
  await pause();
  await told(ann, /This is the ID card of Bob Moss/, () => ann.emit('xel:inv:use', 1));
  await s.run(`giveitem ${ann.id} idcard 1`);
  await until('two cards', () => ann.data.items.idcard === 2);
  await pause();
  ann.ui = {};
  ann.say('/id');
  await menu(ann, 'ID card');
});

await test('in handcuffs, also put on while the list is open', async () => {
  await pause();
  await show(ann);
  await menu(ann, 'Show it to whom?');
  await s.run(`meta ${ann.id} cuffed true`, /meta true/);
  const b = bob.events.length;
  await told(ann, /can't do that in your state/, () => ann.choose('Bob'));
  if (shown(bob, b)) throw new Error('shown in handcuffs');
  await pause();
  await told(ann, /can't do that in your state/, () => ann.say('/id'));
  await s.run(`meta ${ann.id} cuffed false`, /meta true/);
});

await test('either one leaves in the middle', async () => {
  await pause();
  await show(ann);
  await menu(ann, 'Show it to whom?');
  await bob.leave();
  await sleep(1000);
  await told(ann, /Bob Moss isn't close to you any more/, () => ann.choose('Bob'));
  cat.move([0, 1, 10]);
  await pause();
  await show(ann);
  await menu(ann, 'Show it to whom?');
  await ann.leave();
  await sleep(500);
});

await test('with our page: papers instead of a menu, the card and one for each licence', async () => {
  const dan = await s.join('dan', [0, 0, 10]), eve = await s.join('eve', [1, 0, 10]);
  await dan.hello(); await dan.create('Dan', 'Moss'); await eve.hello(); await eve.create('Eve', 'Moss');
  await s.run(`meta ${dan.id} licences x`, /meta true/);
  dan.emit('xel_id:hello'); eve.emit('xel_id:hello');
  await pause();
  let from = dan.events.length;
  dan.ui = {};
  dan.say('/id');
  await dan.choose('^Look at it');
  const { args: [card, own] } = await dan.next('xel_id:card', () => true, 4000, from);
  if (!own || card.papers.map(p => p.kind).join() !== 'id,weapon') throw new Error(JSON.stringify(card));
  if (card.papers[0].fields[4][1] !== dan.data.citizenid || !card.papers[0].code.startsWith('ID<<MOSS<<DAN<<')) throw new Error(JSON.stringify(card.papers[0]));
  from = eve.events.length;
  await show(dan, 'Eve');
  const { args: [his, mine] } = await eve.next('xel_id:card', () => true, 4000, from);
  if (mine || his.papers[0].fields[0][1] !== 'Dan Moss') throw new Error(JSON.stringify(his));
});

await test('no script error', async () => {
  if (s.errors().length) throw new Error(s.errors().join('\n      '));
});
await s.remove();
finish();
