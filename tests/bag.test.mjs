// The duffel bag: its own room, on the ground, taken from others; and the weapon wheel that follows the pockets.
// `node tests/bag.test.mjs [part of a name]`. The test player says which way it looks and what it holds
// ({do: 'face'}, {do: 'hold'}).
import { Server, test, finish, until, sleep } from './harness.mjs';

const s = await new Server({
  ours: ['xel_core', 'xel_emotes', 'xel_bag'],
  config: 'Config.debug = true\nConfig.weapons.wheel = true\nConfig.inventory.drop.minutes = 15',
  files: { 'xel_bag/config.luau': t => t.replace('helplessMs = 3000', 'helplessMs = 400').replace('snatchMs = 4000', 'snatchMs = 1200').replace('pause = 15', 'pause = 0.2').replace('spared = 60', 'spared = 1') },
}).start();
await s.line(/XEL .* ready/);
const BARE = '5595784f';
const SMALL = ['362c337e', '6b992eee', 'eba4bbde', '9b1c613c'];
// A player whose game does as it is told: a weapon it is given is in the hand, one taken away leaves it empty.
const wire = (p) => {
  p.holds = BARE; p.given = []; p.wheel = new Set(); p.order({ do: 'hold', weapon: BARE });
  const take = p.take.bind(p);
  p.take = e => {
    take(e);
    const hold = w => { p.holds = w; p.order({ do: 'hold', weapon: w }); };
    if (e.name === 'weapons:apply') { p.given.push(e.args[0]); p.wheel.add(e.args[0]); setTimeout(() => hold(e.args[0]), 60); }
    // As the platform does: a long one goes, a small one only leaves the hand.
    const away = w => { if (!SMALL.includes(w)) p.wheel.delete(w); if (p.holds === w) hold(BARE); };
    if (e.name === 'xel:body:disarm') { p.given.push('-' + e.args[0].join('-')); e.args[0].forEach(away); }
    if (e.name === 'xel:body:putaway' && p.holds === e.args[0]) { p.given.push('v' + e.args[0]); away(e.args[0]); }
    if (e.name === 'xel:ui:progress') setTimeout(() => p.emit('xel:ui:result', e.args[0], true), e.args[1].ms + 20);
  };
  return p;
};
const arrive = async (name, first, at) => { const p = wire(await s.join(name, at)); await p.hello(); await p.create(first, 'Moss'); return p; };
const list = (box) => Object.values(box?.items ?? {}); // an empty one comes as {}
const items = (box) => Object.fromEntries(list(box).map(i => [i.name, i.count]));
const slot = (box, name) => list(box).find(i => i.name === name)?.slot;
const open = async (p, label) => { p.emit('xel:inv:close'); p.inventory = null; await sleep(350); p.emit('xel:inv:open'); await until(`${p.name}'s pockets`, () => p.inventory?.player && (!label || p.inventory.other?.label === label)); return p.inventory; };
// Their games ask for their character again, as they do when the core has been started anew.
const restart = async () => {
  const at = s.lines.length; // the line of this start, not of the one before
  await s.run('restart xel_core'); await s.line(/XEL .* ready/, 10000, at);
  for (const p of [ann, bob]) { p.data = null; p.characters = null; p.ui = {}; await p.hello(); if (!p.data) await p.select(0); }
  await sleep(300);
};
const stand = (p, x, y, heading) => { p.move([x, y, 10]); p.order({ do: 'face', heading }); };
const shows = (p, text) => until(`${p.name} to be offered "${text}"`, () => p.events.findLast(e => e.name === 'xel_bag:offer')?.args[0] === text);
let ann, bob;

await test('two players; a bag opens beside the pockets, with room of its own', async () => {
  ann = await arrive('ann', 'Ann', [0, 0, 10]); bob = await arrive('bob', 'Bob', [50, 0, 10]);
  await open(ann);
  if (ann.inventory.other) throw new Error('something beside the pockets: ' + ann.inventory.other.label);
  await s.run(`giveitem ${ann.id} duffelbag 1`, /duffelbag|Duffel/i);
  await s.run(`giveitem ${ann.id} orange 6`, /orange/i);
  const inv = await open(ann, 'Duffel bag');
  if (inv.other.slots !== 20 || inv.other.maxWeight !== 25000) throw new Error(JSON.stringify(inv.other));
  ann.emit('xel:inv:move', 'player', slot(inv.player, 'orange'), 'other', 0, 4);
  await until('four in the bag', () => items(ann.inventory.other).orange === 4 && items(ann.inventory.player).orange === 2);
  await until('the hand going in', () => ann.events.some(e => e.name === 'xel:body:anim' && e.args[0] === 'bag_in'));
});

await test('one bag for each, none in another, and not thrown away with things in it', async () => {
  await s.run(`giveitem ${ann.id} duffelbag 1`, /already carry a bag/i);
  const inv = await open(ann, 'Duffel bag'); let from = ann.events.length;
  ann.emit('xel:inv:move', 'player', slot(inv.player, 'duffelbag'), 'other', 5, 1); await ann.told(/fit into a bag/, from);
  from = ann.events.length; ann.emit('xel:inv:move', 'player', slot(inv.player, 'duffelbag'), 'other', slot(inv.other, 'orange'), 1); await ann.told(/fit into a bag/, from);
  from = ann.events.length; ann.emit('xel:inv:destroy', slot(inv.player, 'duffelbag'), 1); await ann.told(/Empty it first/, from);
  if (!slot((await open(ann, 'Duffel bag')).player, 'duffelbag')) throw new Error('gone');
});

await test('what is in the bag is kept: leaving, coming back, a restart of the core', async () => {
  await ann.leave(); ann = wire(await s.join('ann', [0, 0, 10])); await ann.hello(); if (!ann.data) await ann.select(0);
  if (items((await open(ann, 'Duffel bag')).other).orange !== 4) throw new Error('after leaving');
  await restart();
  if (items((await open(ann, 'Duffel bag')).other).orange !== 4) throw new Error('after a restart');
});

await test('on the ground: anyone can look into it or take it, and who has it open sees it go', async () => {
  const inv = await open(ann, 'Duffel bag');
  ann.emit('xel:inv:drop', slot(inv.player, 'duffelbag'), 1);
  await until('the pockets stay open without it', () => ann.inventory.player && !ann.inventory.other && !slot(ann.inventory.player, 'duffelbag'));
  bob.move([1, 0, 10]);
  const pile = await until('the bag at their feet', () => bob.events.findLast(e => e.name === 'xel:client:drops')?.args[0][0]);
  bob.emit('xel:drop:take', pile.id); await bob.choose('Open it');
  await until('what is in it', () => items(bob.inventory?.other).orange === 4);
  bob.emit('xel:inv:move', 'other', slot(bob.inventory.other, 'orange'), 'player', 0, 1);
  await until('one for bob', () => items(bob.inventory.player).orange === 1 && items(bob.inventory.other).orange === 3);
  // Ann takes it up while Bob still looks into it.
  ann.emit('xel:drop:take', pile.id); await ann.choose('Take the bag'); await sleep(300);
  const n = slot(bob.inventory.other, 'orange'); for (let i = 0; i < 5; i++) bob.emit('xel:inv:move', 'other', n, 'player', 0, 1); await sleep(1500);
  const a = await open(ann, 'Duffel bag'), b = await open(bob);
  if (items(a.other).orange !== 3 || items(b.player).orange !== 1 || b.other) throw new Error(JSON.stringify([items(a.other), items(b.player)]));
});

await test('a bag on the ground is still there after a restart, with what is in it', async () => {
  const inv = await open(ann, 'Duffel bag'); ann.emit('xel:inv:drop', slot(inv.player, 'duffelbag'), 1); await sleep(700);
  const from = bob.events.length; await restart();
  const pile = await until('the bag again', () => bob.events.slice(from).findLast(e => e.name === 'xel:client:drops' && e.args[0][0])?.args[0][0]);
  bob.move([1, 0, 10]); bob.emit('xel:drop:take', pile.id); await bob.choose('Take the bag'); await sleep(400);
  if (items((await open(bob, 'Duffel bag')).other).orange !== 3) throw new Error(JSON.stringify(items(bob.inventory.other)));
});

const key = async (p) => { p.emit('xel_bag:take'); };
await test('from who has their hands up: bob loses the bag with all that is in it', async () => {
  stand(bob, 0, 0, 0); stand(ann, 0, 1, 180); // face to face
  await sleep(900); if (ann.events.findLast(e => e.name === 'xel_bag:offer')?.args[0]) throw new Error('offered though bob looks at her');
  bob.say('/e handsup');
  await shows(ann, 'Take the bag'); await key(ann);
  await ann.told(/You have the bag/, 0); await bob.told(/Ann Moss took your bag/, 0);
  if (items((await open(ann, 'Duffel bag')).other).orange !== 3 || slot((await open(bob)).player, 'duffelbag')) throw new Error('not whole');
  bob.emit('xel_emotes:ended');
});

await test('from behind: it works while they look away, and not once they turn round or go', async () => {
  await sleep(1200); stand(ann, 0, 0, 0); stand(bob, 0, -1, 0); // bob behind her, both look north
  await shows(bob, 'Pull the bag off'); let from = ann.events.length, mine = bob.events.length;
  await key(bob); await ann.told(/pulling at your bag/, from); await sleep(400); stand(ann, 0, 0, 180);
  await bob.told(/turned round/, mine, 4000);
  await sleep(1300); stand(ann, 0, 0, 0); await shows(bob, 'Pull the bag off'); mine = bob.events.length;
  await key(bob); await sleep(400); stand(ann, 0, 9, 0); await bob.told(/got away/, mine, 4000);
  await sleep(1300); stand(ann, 0, 0, 0); await shows(bob, 'Pull the bag off'); from = ann.events.length;
  await key(bob); await ann.told(/Somebody took your bag/, from, 5000);
  if (items((await open(bob, 'Duffel bag')).other).orange !== 3) throw new Error('not whole');
});

await test('a game that lies: no bag from afar, from the front, or without being offered', async () => {
  stand(ann, 30, 0, 0); stand(bob, 0, 0, 0); await sleep(900); for (let i = 0; i < 5; i++) ann.emit('xel_bag:take'); await sleep(700);
  stand(ann, 0, 1, 180); await sleep(900); for (let i = 0; i < 5; i++) ann.emit('xel_bag:take', bob.id); await sleep(900);
  if (!slot((await open(bob, 'Duffel bag')).player, 'duffelbag')) throw new Error('it is gone');
});

await test('two hands in one bag, hundreds of moves: never one thing more or less', async () => {
  for (const [p, what] of [[ann, 'bread 9'], [bob, 'cola 7'], [bob, 'lockpick 11']]) await s.run(`giveitem ${p.id} ${what}`, /./);
  stand(ann, 0, 0, 0); stand(bob, 1, 0, 0); await sleep(300);
  const inv = await open(bob, 'Duffel bag'); bob.emit('xel:inv:drop', slot(inv.player, 'duffelbag'), 1); await sleep(600);
  const pile = ann.events.findLast(e => e.name === 'xel:client:drops').args[0][0];
  for (const p of [ann, bob]) { p.emit('xel:drop:take', pile.id); await p.choose('Open it'); await until('open', () => p.inventory?.other); }
  const all = () => { const t = {}; for (const box of [ann.inventory.player, bob.inventory.player, ann.inventory.other]) for (const [k, v] of Object.entries(items(box))) t[k] = (t[k] ?? 0) + v; return t; };
  await sleep(300); const sum = {}; const add = box => { for (const i of list(box)) sum[i.name] = (sum[i.name] ?? 0) + i.count; }; add(ann.inventory.player); add(bob.inventory.player); add(ann.inventory.other);
  for (let r = 0; r < 60; r++) { for (const p of [ann, bob]) { const [f, t] = Math.random() < 0.5 ? ['player', 'other'] : ['other', 'player']; p.emit('xel:inv:move', f, 1 + Math.floor(Math.random() * 6), t, Math.floor(Math.random() * 7), 1 + Math.floor(Math.random() * 4)); } await sleep(60); }
  await sleep(900); const after = {}; for (const box of [ann.inventory.player, bob.inventory.player, ann.inventory.other]) for (const i of list(box)) after[i.name] = (after[i.name] ?? 0) + i.count;
  const same = JSON.stringify(Object.entries(sum).sort()) === JSON.stringify(Object.entries(after).sort()); if (!same) throw new Error(JSON.stringify([sum, after]));
  ann.emit('xel:drop:take', pile.id); bob.emit('xel:drop:take', pile.id); await Promise.all([ann.choose('Take the bag'), bob.choose('Take the bag')]); await sleep(800);
  const who = [ann, bob].filter(p => p.events && true); let n = 0; for (const p of who) if (slot((await open(p)).player, 'duffelbag')) n++; if (n !== 1) throw new Error(n + ' bags');
});

await test('the weapon wheel: what is in the pockets is in it, what is in the bag is not', async () => {
  const has = [ann, bob].find(p => slot(p.inventory.player, 'duffelbag')); const p = has; 
  p.given.length = 0;
  await s.run(`giveitem ${p.id} pistol 1`, /./); await s.run(`giveitem ${p.id} knife 1`, /./);
  await until('both, then empty hands', () => p.given.includes('362c337e') && p.given.includes('6b992eee') && p.given.at(-1)?.startsWith('v') && p.holds === BARE);
  if (p.wheel.size !== 2) throw new Error('something else is in the wheel: ' + [...p.wheel]);
  const inv = await open(p, 'Duffel bag'); p.given.length = 0;
  p.emit('xel:inv:move', 'player', slot(inv.player, 'pistol'), 'other', 0, 1); await until('out of the wheel', () => p.given.includes('-362c337e'));
  await sleep(600); if (p.given.includes('362c337e')) throw new Error('and back in');
  p.emit('xel:inv:move', 'other', slot(p.inventory.other, 'pistol'), 'player', 0, 1); await until('in it again', () => p.given.includes('362c337e') && p.holds === BARE);
  // Used from the pockets it is in the hand; used again, the hand is empty and it stays in the wheel.
  p.given.length = 0; await sleep(600); p.emit('xel:inv:use', slot(p.inventory.player, 'pistol')); await until('in the hand', () => p.holds === '362c337e');
  await sleep(600); p.emit('xel:inv:use', slot(p.inventory.player, 'pistol')); await until('put away', () => p.holds === BARE); if (p.given.includes('-362c337e')) throw new Error('it left the wheel');
  // Something new while one is in the hand: that one is there again after.
  await sleep(600); p.emit('xel:inv:use', slot(p.inventory.player, 'pistol')); await until('in the hand', () => p.holds === '362c337e'); p.given.length = 0;
  await s.run(`giveitem ${p.id} crowbar 1`, /./); await until('the pistol again', () => p.given.includes('d39bacd9') && p.given.at(-1) === '362c337e' && p.holds === '362c337e');
});

await test('a small weapon that left the pockets is of no use in the wheel, and nothing else stays in it', async () => {
  const p = [ann, bob].find(p => p.wheel.has('d39bacd9')), KNIFE = '6b992eee', PISTOL = '362c337e';
  await sleep(1200); let inv = await open(p); p.emit('xel:inv:drop', slot(inv.player, 'knife'), 1); await until('taken back', () => p.given.includes('-' + KNIFE));
  if (!p.wheel.has(KNIFE)) throw new Error('the test before the test'); await sleep(1700);
  // Picked in the wheel, twice; and what is in the pockets stays in the hand.
  for (let i = 0; i < 2; i++) { const from = p.events.length; p.holds = KNIFE; p.order({ do: 'hold', weapon: KNIFE }); await until('out of the hand', () => p.holds === BARE); if (i === 0) await p.told(/isn't in your pockets any more/, from); await sleep(1700); }
  p.holds = PISTOL; p.order({ do: 'hold', weapon: PISTOL }); await sleep(1200); if (p.holds !== PISTOL) throw new Error('the pistol is theirs');
  // Only long ones, and the hand empty after: a spare comes and goes for good.
  for (const name of ['pistol', 'crowbar']) { inv = await open(p); const at = slot(inv.player, name); if (at) { p.emit('xel:inv:drop', at, 1); await sleep(700); } }
  await until('the crowbar gone', () => !p.wheel.has('d39bacd9')); p.given.length = 0;
  await s.run(`giveitem ${p.id} machete 1`, /./); await until('the machete, and an empty hand', () => p.given.includes('ed6e6008') && p.given.at(-1)?.startsWith('-') && p.holds === BARE);
  const left = [...p.wheel].filter(w => !SMALL.includes(w)); if (left.join() !== 'ed6e6008') throw new Error('in the wheel: ' + left);
  if (p.given.some(w => ['eba4bbde', '9b1c613c', 'ccca787d'].includes(w))) throw new Error('a flashlight came: ' + p.given);
  // Picked up again it is theirs again.
  await s.run(`giveitem ${p.id} knife 1`, /./); await until('empty', () => p.given.includes(KNIFE) && p.holds === BARE); await sleep(1700);
  p.holds = KNIFE; p.order({ do: 'hold', weapon: KNIFE }); await sleep(1200); if (p.holds !== KNIFE) throw new Error('it was taken though it is in the pockets');
});

await test('another character: the weapons of the one before are taken off, also when the game hands them to the new body', async () => {
  const RIFLE = '13a8dc79', PISTOL = '362c337e';
  const cat = await arrive('cat', 'Cat', [9, 0, 10]); await s.run(`giveitem ${cat.id} rifle 1`, /./); await s.run(`giveitem ${cat.id} pistol 1`, /./);
  await until('both in the wheel', () => cat.wheel.has(RIFLE) && cat.wheel.has(PISTOL) && cat.holds === BARE);
  cat.say('/logout'); await until('the list', () => cat.characters && !cat.data); await sleep(1100);
  await cat.create('Two', 'Moss');
  // The game gives the new body what the old one carried, a moment after it is made.
  await sleep(400); cat.wheel.add(RIFLE); cat.wheel.add(PISTOL);
  await until('the rifle taken off the new character', () => !cat.wheel.has(RIFLE), 8000);
  // The pistol can't be taken out of the wheel by the platform: picked there, it leaves the hand.
  await sleep(1700); const from = cat.events.length; cat.holds = PISTOL; cat.order({ do: 'hold', weapon: PISTOL });
  await until('out of the hand', () => cat.holds === BARE); await cat.told(/isn't in your pockets/, from);
  if (cat.given.slice(-3).includes(RIFLE)) throw new Error('handed out to the new character');
});

await test('no script error in all of this', async () => {
  const bad = s.lines.filter(l => /error:|stack|attempt to/i.test(l)); if (bad.length) throw new Error(bad.slice(0, 5).join('\n'));
});
await s.remove();
finish();
