/* XEL framework (https://github.com/xel-framework/xel). Copyright (c) the XEL authors. LGPL-3.0-or-later: see LICENSE. */
// xel_farm: jobs made in the game, worked in the game, and the ways to be paid without the work.
// `node tests/farm.test.mjs [part of a name]`
import { mkdirSync, writeFileSync, copyFileSync } from 'node:fs';
import { Server, test, finish, until, sleep, root } from './harness.mjs';

const s = new Server({
  ours: ['xel_core', 'xel_society', 'xel_farm'],
  config: `Config.debug = true
Config.start.money = { cash = 500, bank = 1000, dirty = 0 }
Config.start.items = {}`,
  files: {
    'xel_core/config/places.luau': () => `
Config.places = {
	{ type = "shop", name = "a", label = "Shop A", x = 300, y = 0, z = 10 },
	{ type = "bank", name = "b", label = "Bank B", x = 0, y = 300, z = 10 },
	{ type = "garage", name = "c", label = "Garage C", x = -300, y = 0, z = 10 },
	{ type = "garage", name = "p", label = "Police only", x = 0, y = -300, z = 10, data = { job = "police" } },
}`,
    // Players of a test get anywhere in no time: the test of that sets it back.
    'xel_farm/config.luau': t => t + '\nConfig.maxSpeed, Config.carStays = 100000, 1\n',
    'xel_farm/editor.luau': t => t + '\nregister_command("t_speed", function(_, w) Config.maxSpeed = tonumber(w[1]) print("speed set") end)\n',
  },
});
const probe = s.dir + '/resources/zz_probe';
mkdirSync(probe);
copyFileSync(root + '/resources/xel_core/sdk/xel.luau', probe + '/xel.luau');
writeFileSync(probe + '/resource.toml', 'server_scripts = ["xel.luau", "probe.luau"]\n');
writeFileSync(probe + '/probe.luau', `
on("xel_farm:finished", function(r) print("FINISHED " .. r.job .. " round " .. r.round .. " with " .. #r.members .. (r.test and " test" or "")) end)
provide("farmStep", function(a)
	print("STEP " .. a.kind .. " " .. tostring(a.own.bet) .. " " .. tostring(a.own.lucky))
	if a.own.bet == 13 then return false, "Not today." end
	return true
end)
register_command("t_kind", function()
	print("kind: " .. tostring(call("xel_farm", "addStepKind", { resource = "zz_probe", name = "deal", label = "Deal cards", fields = {
		{ name = "bet", label = "Bet", type = "number", min = 0, max = 100, default = 5 }, { name = "lucky", label = "Lucky", type = "check" } } })))
end)
register_command("t_about", function(_, w)
	local r = call("xel_farm", "round", XEL.getPlayer(tonumber(w[1])).citizenid)
	print("about: " .. (r and r.job .. " " .. r.step or "nothing"))
end)
local function go(name, fn)
	register_command(name, function(_, w) XEL.thread(function() print(name .. ": " .. fn(w)) end) end)
end
go("t_give", function(w) return tostring(XEL.getPlayer(tonumber(w[1])):addItem(w[2], tonumber(w[3]))) end)
go("t_society", function(w) return tostring(XEL.society.balance(w[1])) end)
go("t_job", function(w) return tostring(XEL.getPlayer(tonumber(w[1])):setJob(w[2], tonumber(w[3]) or 0)) end)
go("t_duty", function(w) return tostring(XEL.getPlayer(tonumber(w[1])):setDuty(w[2] == "on")) end)
go("t_deal", function(w)
	local ok, why = XEL.getPlayer(tonumber(w[1])):exchange(json.decode(table.concat(w, " ", 2)), "Test")
	return tostring(ok) .. " " .. tostring(why)
end)
`);
await s.start();
await s.line(/XEL .* ready/);

const START = [0, 0, 10];
const same = (a, b, what) => { if (JSON.stringify(a) !== JSON.stringify(b)) throw new Error(`${what}: ${JSON.stringify(a)} instead of ${JSON.stringify(b)}`); };
const cash = p => p.data.money.cash, has = (p, item) => p.data.items[item] ?? 0;
const state = p => p.events.filter(e => e.name === 'xel_farm:state').at(-1)?.args[0] || null;
const spotsOf = p => Object.values(state(p)?.spots ?? {});
const points = p => spotsOf(p).map(x => x.slice(0, 3));
const play = async (name, at = START) => {
  const p = await s.join(name, at);
  await p.hello();
  return p.create(name[0].toUpperCase() + name.slice(1), 'Dale');
};
// Pastes a job as the server's window does, and switches it on. Gives its id.
const make = async (job, on = true) => {
  const id = (await s.run('farm import XELFARM1:' + JSON.stringify({ start: [START], ...job }), /(\w+): .* is here, switched off/))[1];
  if (on) {
    await s.run(`farm on ${id}`, /is on:/);
    await sleep(400);
  }
  return id;
};
const use = async (p, label) => {
  const place = await until(`${p.name} to know of ${label}`, () => p.places?.find(x => x.type === 'farm' && x.label === label));
  await sleep(750);
  p.ui = {};
  p.emit('xel:place:use', place.id);
};
const quit = async p => {
  if (!state(p)) return;
  p.ui = {};
  p.say('/work');
  await p.choose('^End the round|^Leave the crew');
  await until('no work', () => !state(p));
};
const begin = async (p, label) => {
  // What a test that failed left behind. Asked of the server: after a restart of the resource, the last state is stale.
  if ((await s.run(`t_about ${p.id}`, /about: (.*)/))[1].trim() !== 'nothing') await quit(p);
  p.move(START); await sleep(150);
  await use(p, label);
  const from = p.events.length;
  await p.choose('^Start$');
  await p.next('xel_farm:state', a => a[0] && a[0].spots, 8000, from);
};
// The key at the point they stand at, and the bar to its end. `early`: says it is full before.
const act = async (p, { early = false, answer = true } = {}) => {
  await sleep(450);
  const from = p.events.length;
  p.emit('xel_farm:use');
  const b = await p.next('xel:ui:progress', () => true, 4000, from);
  await sleep(early ? 50 : b.args[1].ms + 60);
  p.emit('xel:ui:result', b.args[0], answer);
  return from;
};
const work = async (p, spot, how) => { p.move([spot[0] + 1, spot[1], spot[2]]); await sleep(150); return act(p, how); };
const carOf = p => [...p.objects.values()].find(o => o.owner === p.id);

let ann = await play('ann'), bob = await play('bob');
await s.run(`setgroup ${ann.id} admin`, /group admin/);

await test('everything starts without a word of complaint', async () => {
  if (s.errors().length) throw new Error(s.errors().join('\n'));
});

await test('exchange: all of a deal or nothing of it', async () => {
  const deal = async d => (await s.run(`t_deal ${bob.id} ${JSON.stringify(d)}`, /t_deal: (.*)/))[1].trim();
  same(await deal({ give: [{ name: 'fish', count: 2 }], money: -100, meta: { zz: 1 } }), 'true nil', 'a purchase');
  await until('it', () => has(bob, 'fish') === 2 && cash(bob) === 400 && bob.data.metadata.zz === 1);
  for (const [d, why] of [
    [{ take: [{ name: 'fish', count: 3 }], money: 50 }, 'not_enough_items'],
    [{ take: [{ name: 'fish', count: 2 }], money: -5000 }, 'not_enough_money'],
    [{ take: [{ name: 'fish', count: 2 }], give: [{ name: 'fish', count: 500 }] }, 'too_heavy'],
    [{ take: [{ name: 'fish', count: 2 }], give: [{ name: 'nothing_like_it', count: 1 }], money: 10 }, 'unknown_item'],
    [{ take: [{ name: 'fish', count: -2 }], money: 10 }, 'invalid_amount'],
    [{ take: [{ name: 'fish', count: 1 }], money: 1.5 }, 'invalid_amount'],
    [{ take: [{ name: 'fish', count: 1 }], society: { name: 'no_such!', amount: 5 } }, 'unknown_society'],
  ]) same(await deal(d), 'nil ' + why, JSON.stringify(d));
  same([has(bob, 'fish'), cash(bob)], [2, 400], 'fish and cash');
  same(await deal({ take: [{ name: 'fish', count: 2 }], money: 100, society: { name: 'taxi', amount: 7 }, meta: { zz: 2 } }), 'true nil', 'a sale');
  await until('it', () => has(bob, 'fish') === 0 && cash(bob) === 500);
  await s.run('t_society taxi', /t_society: 7/);
});

await test('only staff open /farm', async () => {
  const from = bob.events.length;
  bob.say('/farm');
  await bob.told(/not allowed/, from);
  if (bob.ui.id) throw new Error('bob has the menu');
});

await test('a job from nothing, all of it in the game: name, start, a step, its points, on', async () => {
  ann.move(START); ann.ui = {};
  ann.say('/farm');
  await ann.choose('^New job');
  await ann.choose('^From nothing');
  await ann.fill({ label: 'Night watch', about: 'Look at the doors.' });
  await ann.choose('^The start');
  await ann.told(/^Saved/);
  await ann.choose('^Steps'); await ann.choose('^Add a step'); await ann.choose('^Do something');
  let from = ann.events.length;
  await ann.choose('^Points'); await ann.choose('^Add several');
  await ann.next('xel_farm:placing', a => /point 1 here/.test(a[0]), 4000, from);
  for (const [n, x] of [[2, 20], [3, 40]]) {
    ann.move([x, 0, 10]); await sleep(350);
    from = ann.events.length;
    ann.emit('xel_farm:spot', 90);
    await ann.next('xel_farm:placing', a => new RegExp(`point ${n} here`).test(a[0]), 4000, from);
  }
  await sleep(350);
  ann.emit('xel_farm:spot', 'next');
  await ann.back('Do something: 2 points.');
  await ann.choose('^Name, time, gesture');
  const form = await ann.fill({ label: 'Check the door', prompt: 'Try the handle', seconds: 1, gesture: 'inspect', tool: '', wear: 0 });
  if (!form.def.fields.some(f => f.name === 'gesture' && f.options.length > 10)) throw new Error('no gestures');
  await ann.choose('^Pay and limits'); await ann.fill({ pay: 15, perKm: 0, level: 0, xp: 1 });
  await ann.back('1. Check the door'); await ann.back('Steps');
  await ann.choose('^Crew, rounds'); await ann.fill({ crew: 1, loops: 1, minutes: 0, cooldown: 0, levelXp: 0, levelMax: 10, levelPay: 5 });
  await ann.choose('^Switch it on');
  await ann.told(/Night watch is on/);
  await ann.shut();
  await until('bob to see it', () => bob.places?.some(p => p.type === 'farm' && p.label === 'Night watch'));
});

await test('a round of it: where, the gesture, the pay, the end', async () => {
  await begin(bob, 'Night watch');
  const st = state(bob);
  same([st.title, st.text, st.prompt, st.done, st.count], ['Night watch', 'Check the door', 'Try the handle', 0, 2], 'the state');
  same(points(bob), [[20, 0, 10]], 'the first point');
  const from = await work(bob, [20, 0, 10]);
  if (!bob.events.slice(from).some(e => e.name === 'xel_farm:gesture' && /stand@inspect@male/.test(e.args[0]))) throw new Error('no gesture');
  await until('$15', () => cash(bob) === 515);
  await until('the next point', () => points(bob)[0]?.[0] === 40);
  await work(bob, [40, 0, 10]);
  await until('$30', () => cash(bob) === 530);
  await bob.told(/That was all/);
  same(state(bob), null, 'the state');
  await s.line(/FINISHED night_watch round 1 with 1/);
});

await test('ground markers: the job\'s, a step\'s own, sent with the work and with the points staff see', async () => {
  ann.move(START); ann.ui = {};
  ann.say('/farm');
  await ann.choose('^Night watch');
  await ann.choose('^Ground markers');
  const form = await ann.fill({ marker: 'chevron', markerColour: 'red', markerSize: '' });
  const kinds = form.def.fields.find(f => f.name === 'marker').options.map(o => o.label);
  same(kinds, ['As at the server\'s places', 'Column', 'Arrow', 'Pink column (not seen in game yet)', 'None'], 'the kinds');
  await ann.told(/^Saved/);
  let from = ann.events.length;
  await ann.choose('^Show its points');
  const plan = (await ann.next('xel_farm:plan', a => a[0], 4000, from)).args[0];
  // The start has the mark of its place on the map: none of the job's on top of it.
  same(Object.values(plan)[0][4], false, 'the start');
  const mark = Object.values(plan).find(p => p[3] === '1. Check the door 1')[4];
  same([mark.kind, mark.colour, mark.size], ['chevron', 'red', undefined], 'a point, as the job');
  await ann.choose('^Hide its points');
  await ann.choose('^Steps'); await ann.choose('^1\\. Check the door'); await ann.choose('^Ground marker');
  const own = await ann.fill({ marker: '', markerColour: '', markerSize: 'large' });
  same(own.def.fields.find(f => f.name === 'marker').options[0].label, 'As the job\'s', 'a step\'s usual');
  from = ann.events.length;
  await ann.shut();
  await ann.next('xel_farm:plan', a => !a[0], 4000, from); // the points of a job go with /farm
  const others = ann.events.length;
  await begin(bob, 'Night watch');
  const st = state(bob).mark;
  same([st.kind, st.colour, st.size], ['chevron', 'red', 'large'], 'the step, over the job');
  await sleep(500);
  if (ann.events.slice(others).some(e => /^xel_farm:(state|plan)$/.test(e.name))) throw new Error('someone not in the round got its points');
  await quit(bob);
  // Back as it was for the tests after this one.
  ann.ui = {}; ann.say('/farm'); await ann.choose('^Night watch'); await ann.choose('^Ground markers');
  await ann.fill({ marker: '', markerColour: '', markerSize: '' });
  await ann.told(/^Saved/);
  await ann.shut();
});

await test('one mark a point: none of the job\'s where its place on the map has one', async () => {
  await make({ label: 'Stand here', steps: [{ kind: 'do', label: 'Wait', prompt: 'Wait', seconds: 1 }] });
  await begin(bob, 'Stand here');
  const spots = spotsOf(bob);
  same(spots.length, 1, 'points');
  same([spots[0].slice(0, 3), spots[0][4]], [START, false], 'the start, marked by its place');
  await quit(bob);
  // Put down beside a place rather than on it: a metre from the start, from another job's start, from the start of a
  // job of the police (which others don't see marked), and well away.
  const other = await make({ label: 'Elsewhere', start: [[50, 50, 10]], steps: [{ kind: 'do', seconds: 1 }] });
  const police = await make({ label: 'Police only', job: 'police', start: [[-50, -50, 10]], steps: [{ kind: 'do', seconds: 1 }] });
  const id = await make({ label: 'Beside', steps: [{ kind: 'do', label: 'Look', pick: 'free', seconds: 1,
    spots: [[1.2, 0.8, 10], [50.9, 51, 10.5], [-50, -51, 10], [4, 0, 10]] }] });
  await begin(bob, 'Beside');
  const marks = Object.fromEntries(spotsOf(bob).map(p => [p.slice(0, 2).join(), p[4] ?? null]));
  same(marks, { '1.2,0.8': false, '50.9,51': false, '-50,-51': null, '4,0': null }, 'marks of the job');
  await quit(bob);
  for (const job of [other, police, id]) await s.run(`farm off ${job}`, /is off/);
});

await test('too far, too early, walked off, in a row, with no round: nothing', async () => {
  bob.emit('xel_farm:use'); await sleep(300);
  await begin(bob, 'Night watch');
  let from = bob.events.length;
  bob.move([60, 0, 10]); await sleep(500);
  bob.emit('xel_farm:use'); bob.emit('xel_farm:use', 1, [20, 0, 10]); await sleep(400);
  if (bob.events.slice(from).some(e => e.name === 'xel:ui:progress')) throw new Error('worked from afar');
  from = await work(bob, [20, 0, 10], { early: true });
  await bob.told(/You stop/, from);
  await sleep(450);
  from = bob.events.length;
  bob.emit('xel_farm:use');
  const b = await bob.next('xel:ui:progress', () => true, 4000, from);
  for (let i = 0; i < 30; i++) bob.emit('xel_farm:use');
  bob.move([26, 0, 10]);
  await bob.told(/walked away/, from);
  bob.emit('xel:ui:result', b.args[0], true);
  await sleep(300);
  same(cash(bob), 530, 'cash');
  same(bob.events.slice(from).filter(e => e.name === 'xel:ui:progress').length, 1, 'bars');
  // The same bar answered again and again pays once.
  await sleep(1500);
  await work(bob, [20, 0, 10]);
  const last = bob.events.filter(e => e.name === 'xel:ui:progress').at(-1).args[0];
  for (let i = 0; i < 5; i++) bob.emit('xel:ui:result', last, true);
  await sleep(600);
  same(cash(bob), 545, 'cash');
  await quit(bob);
});

await test('there in no time: it counts and brings nothing', async () => {
  await s.run('t_speed 70', /speed set/);
  const id = await make({ label: 'Far', loops: 1, steps: [{ kind: 'do', seconds: 1, pay: 100, spots: [[2000, 0, 10], [2010, 0, 10]] }] });
  await begin(bob, 'Far');
  await sleep(700);
  const had = cash(bob);
  bob.move([2000, 0, 10]); await sleep(700);
  const from = await act(bob);
  await bob.told(/Nobody gets here that fast/, from);
  await until('the next point', () => points(bob)[0]?.[0] === 2010);
  same(cash(bob), had, 'cash');
  await work(bob, [2010, 0, 10]); // ten metres on: honest
  await until('the pay', () => cash(bob) === had + 100);
  await s.run('t_speed 100000', /speed set/);
  await s.run(`farm off ${id}`, /is off/);
});

await test('the pickaxe is bought, wears and breaks; rock empties', async () => {
  await make({ label: 'Rock', loops: 1, shop: [{ name: 'pickaxe', price: 50 }], steps: [
    { kind: 'gather', spots: [[5, 0, 10], [12, 0, 10]], count: 4, seconds: 1, tool: 'pickaxe', wear: 50, stock: 2, back: 5, draw: [{ name: 'iron_ore', weight: 5 }] }] });
  await begin(bob, 'Rock');
  let from = bob.events.length;
  bob.move([5, 0, 10]); await sleep(500); bob.emit('xel_farm:use');
  await bob.told(/You need this: Pickaxe/, from);
  await quit(bob);
  const had = cash(bob);
  bob.move(START); await sleep(150); await use(bob, 'Rock');
  for (let n = 1; n <= 2; n++) {
    await bob.choose('^Buy: Pickaxe');
    await until('a pickaxe', () => has(bob, 'pickaxe') === n);
    await sleep(750);
  }
  same(cash(bob), had - 100, 'cash');
  await bob.choose('^Start$');
  await until('the rock', () => spotsOf(bob).length === 2);
  await work(bob, [5, 0, 10]);
  await until('ore', () => has(bob, 'iron_ore') === 1);
  await bob.told(/You find: Iron ore/); // what is found is said, not only put in the pockets
  same(has(bob, 'pickaxe'), 2, 'pickaxes');
  from = await work(bob, [5, 0, 10]);
  await bob.told(/It is broken/, from);
  await until('one broken', () => has(bob, 'pickaxe') === 1 && has(bob, 'iron_ore') === 2);
  await until('the empty rock to be gone from the map', () => spotsOf(bob).length === 1);
  await sleep(450);
  from = bob.events.length;
  bob.emit('xel_farm:use');
  await bob.told(/nothing left here/, from);
  await work(bob, [12, 0, 10]);
  await until('three', () => has(bob, 'iron_ore') === 3);
  await quit(bob);
});

await test('the furnace and the buyer: things in, things out, a price that falls', async () => {
  await make({ label: 'Melt', loops: 1, steps: [
    { kind: 'turn', seconds: 1, batch: 2, spots: [[20, 0, 10]], recipes: [{ take: [{ name: 'iron_ore', count: 2 }, { name: 'coal_ore', count: 1 }], give: [{ name: 'ironbar', count: 1 }] }] },
    { kind: 'sell', spots: [[30, 0, 10]], prices: [{ name: 'ironbar', min: 10, max: 100, drop: 50, back: 0 }, { name: 'stone', min: 1, max: 1, drop: 0 }] }] });
  for (const [item, n] of [['iron_ore', 4], ['coal_ore', 3], ['stone', 2]]) await s.run(`t_give ${bob.id} ${item} ${n}`, /t_give: true/);
  await until('the ore', () => has(bob, 'iron_ore') === 7);
  await begin(bob, 'Melt');
  await work(bob, [20, 0, 10]);
  await until('two bars', () => has(bob, 'ironbar') === 2 && has(bob, 'iron_ore') === 3 && has(bob, 'coal_ore') === 1);
  await work(bob, [20, 0, 10]);
  await until('three bars', () => has(bob, 'ironbar') === 3 && has(bob, 'iron_ore') === 1 && has(bob, 'coal_ore') === 0);
  await until('the sale', () => state(bob)?.text === 'Sell items');
  const had = cash(bob);
  bob.move([30, 0, 10]); await sleep(500); bob.ui = {};
  bob.emit('xel_farm:use');
  const menu = await until('the prices', () => bob.ui.kind === 'menu' && bob.ui.def);
  same(menu.items.map(i => [i.label, i.right]), [['Sell everything', '$162'], ['3 x Iron bar', '$160'], ['2 x Stone', '$2']], 'the prices');
  await bob.choose('Iron bar');
  await until('the money', () => cash(bob) === had + 160 && has(bob, 'ironbar') === 0);
  await sleep(600); bob.ui = {};
  bob.emit('xel_farm:use');
  await bob.choose('Stone');
  await until('the rest', () => cash(bob) === had + 162);
  await until('the end', () => !state(bob));
});

await test('a vehicle, its deposit, cargo, a crew that shares, a company on top', async () => {
  const id = await make({ label: 'Haul', loops: 1, crew: 2, car: '3d45e1e69ec09232', carLabel: 'Tulip', deposit: 200, company: 'taxi', percent: 10, steps: [
    { kind: 'load', cargo: 'Crates', per: 2, count: 1, seconds: 1, into: 'car', spots: [[60, 0, 10]] },
    { kind: 'deliver', cargo: 'Crates', seconds: 1, pay: 50, tip: 20, limit: 1000, map: true, count: 2, pick: 'random' }] });
  ann.move(START); bob.move(START); await sleep(200);
  const before = [cash(ann), cash(bob)];
  await use(bob, 'Haul'); await bob.choose('^Start with others');
  await ann.told(/Bob Dale is starting a crew for Haul: to join, press E at Haul and choose Join Bob Dale/);
  await use(ann, 'Haul'); await ann.choose('^Join Bob Dale');
  await bob.told(/Ann Dale joins/);
  await sleep(300);
  await bob.choose("^Let's go");
  await until('the round', () => state(bob) && state(ann));
  await until('the deposit', () => cash(bob) === before[1] - 200);
  const car = await until('the vehicle', () => carOf(bob));
  // On the map of the crew, and nobody else's: it is sent to them only.
  for (const p of [bob, ann]) await until(`the vehicle on ${p.name}'s map`, () => p.events.some(e => e.name === 'xel_farm:carAt' && typeof e.args[0]?.x === 'number'));
  same(state(bob).carLabel, 'Tulip', 'its name on the map');
  // The server can't see where an object is: the vehicle is where someone sat in it last.
  const sit = (p, on) => p.order({ do: 'seat', object: on ? car.id : 0, seat: -1, model: car.model });
  sit(bob, true);
  ann.move([60, 0, 10]); await sleep(500);
  const from = ann.events.length;
  ann.emit('xel_farm:use');
  await ann.told(/Bring the work vehicle closer/, from);
  bob.move([62, 0, 10]); bob.order({ do: 'object', id: car.id }); await sleep(700); sit(bob, false); await sleep(200);
  await work(ann, [60, 0, 10]);
  await until('the crates', () => state(bob)?.note === 'Crates: 2');
  const where = spotsOf(bob);
  same(where.length, 2, 'two doors');
  if (where.some(w => w[3] === 'Police only')) throw new Error('a place not open to all');
  await work(bob, where[0]);
  // 50 and nearly all of the tip, in two.
  await until('both paid', () => cash(bob) > before[1] - 200 + 30 && cash(ann) > before[0] + 30);
  const each = cash(ann) - before[0];
  if (each > 35 || Math.abs(cash(bob) - (before[1] - 200) - each) > 1) throw new Error(`${each} and ${cash(bob) - before[1] + 200}`);
  // The one who came along leaves; the last door is for one.
  await quit(ann);
  await work(bob, where[1]);
  await until('paid, and the deposit back', () => cash(bob) > before[1] + 30 + 60);
  const all = cash(bob) - before[1] + each;
  if (all > 140) throw new Error('paid ' + all);
  const society = Number((await s.run('t_society taxi', /t_society: (\d+)/))[1]);
  if (society < 7 + 12 || society > 7 + 14) throw new Error('the company has ' + society);
  await until('the vehicle to be gone', () => !bob.objects.has(car.id), 4000);
  await s.run(`farm off ${id}`, /is off/);
});

await test('a crew, as the one called sees it: told what to do, the line in a menu open before, the round and the pay', async () => {
  const id = await make({ label: 'Pair', crew: 3, loops: 1, steps: [{ kind: 'do', seconds: 1, pay: 40, spots: [[7, 0, 10]] }] });
  ann.move(START); bob.move(START); await sleep(200);
  // Bob opened the place's menu first: there was no crew to join then.
  await use(bob, 'Pair');
  const first = await until("bob's menu", () => bob.ui.kind === 'menu' && bob.ui.def.title === 'Pair' && bob.ui);
  if (first.def.items.some(i => /^Join/.test(i.label))) throw new Error('a crew before there is one');
  const from = bob.events.length;
  await use(ann, 'Pair'); await ann.choose('^Start with others');
  await bob.told(/^Ann Dale is starting a crew for Pair: to join, press E at Pair and choose Join Ann Dale\. 3:00 left\.$/, from);
  // His menu is shown again as it is now, the line to join first.
  const ui = await until('the line to join', () => bob.ui.kind === 'menu' && bob.ui.def.items[0]?.label === 'Join Ann Dale' && bob.ui);
  same([ui.def.items[0].right, ui.def.items[0].disabled ?? false], ['1 of 3', false], 'the line');
  if (!/^In it: Ann Dale\. Open for 3:00 more$/.test(ui.def.items[0].description)) throw new Error(ui.def.items[0].description);
  await bob.choose('^Join Ann Dale');
  await bob.told(/You are in Ann Dale's crew for Pair\. Stay near: you go when Ann Dale says so/);
  await ann.told(/Bob Dale joins the crew \(2 of 3\)/);
  const lobby = await until('the crew as Ann sees it', () => ann.ui.kind === 'menu' && ann.ui.def.items.some(i => i.label === 'Bob Dale') && ann.ui);
  same([lobby.def.title, lobby.def.items[0].label, lobby.def.items[0].right], ['Your crew: Pair', "Let's go", '2 of 3'], 'the crew');
  if (!/^The others press E here and choose Join Ann Dale\. 3:00 left/.test(lobby.def.subtitle)) throw new Error(lobby.def.subtitle);
  // While they wait, /work says what for.
  bob.ui = {}; bob.say('/work');
  const shown = await until('/work', () => bob.ui.kind === 'menu' && bob.ui);
  same(shown.def.subtitle, "Waiting for Ann Dale to say Let's go", '/work');
  bob.ui = {}; bob.emit('xel:ui:result', shown.id, false);
  const before = [cash(ann), cash(bob)];
  await ann.choose("^Let's go");
  await until('the round for both', () => state(ann)?.spots && state(bob)?.spots);
  await work(bob, [7, 0, 10]);
  await until('the pay, shared', () => cash(ann) === before[0] + 20 && cash(bob) === before[1] + 20);
  await until('the end', () => !state(ann) && !state(bob));
  await s.run(`farm off ${id}`, /is off/);
});

await test('the work vehicle: a spot with someone or a vehicle on it is skipped; all taken, nothing starts and nothing is lost', async () => {
  const id = await make({ label: 'Van', car: '3d45e1e69ec09232', deposit: 50, steps: [{ kind: 'do', seconds: 1, pay: 10, spots: [[5, 0, 10]] }],
    garage: [[20, 0, 10, 90], [40, 0, 10, 90]] });
  const cat = await play('cat');
  const near = (o, at) => Math.hypot(o.pos[0] - at[0], o.pos[1] - at[1]) < 1;
  // Someone on the first spot: the second.
  cat.move([20, 0, 10]); await sleep(300);
  const had = cash(bob);
  await begin(bob, 'Van');
  const car = await until('the vehicle', () => carOf(bob));
  if (!near(car, [40, 0, 10])) throw new Error('at ' + car.pos);
  await until('the deposit', () => cash(bob) === had - 50);
  // Bob's van on the second, Cat on the first: none for Ann, who keeps her money and can try again.
  const hers = cash(ann);
  ann.move(START); await sleep(200);
  let from = ann.events.length;
  await use(ann, 'Van'); await ann.choose('^Start$');
  await ann.told(/The work vehicle has nowhere to come out.*Nothing was taken from you/, from);
  await sleep(500);
  same([cash(ann), state(ann), carOf(ann) ?? null], [hers, null, null], 'money, round and vehicle');
  // Cat goes: the first spot for her.
  cat.move([0, 60, 10]); await sleep(300);
  await begin(ann, 'Van');
  const van = await until('her vehicle', () => carOf(ann));
  if (!near(van, [20, 0, 10])) throw new Error('at ' + van.pos);
  await quit(ann); await quit(bob);
  await until('both deposits back', () => cash(ann) === hers && cash(bob) === had);
  // A crew waits through it, and goes once a spot is free.
  await s.run(`farm off ${id}`, /is off/);
  await make({ label: 'Van crew', car: '3d45e1e69ec09232', crew: 2, steps: [{ kind: 'do', seconds: 1, spots: [[5, 0, 10]] }], garage: [[20, 0, 10, 90]] });
  await sleep(1500); // the vans before are gone
  cat.move([20, 0, 10]); await sleep(300);
  await use(ann, 'Van crew'); await ann.choose('^Start with others');
  await use(bob, 'Van crew'); await bob.choose('^Join Ann Dale');
  await until('the crew', () => ann.ui.kind === 'menu' && ann.ui.def.items.some(i => i.label === 'Bob Dale'));
  from = bob.events.length;
  await ann.choose("^Let's go");
  await bob.told(/The work vehicle has nowhere to come out/, from);
  const again = await until('the crew again', () => ann.ui.kind === 'menu' && ann.ui.def.items[0]?.label === "Let's go" && ann.ui);
  same(again.def.items[0].right, '2 of 2', 'still together');
  cat.move([0, 60, 10]); await sleep(300);
  await ann.choose("^Let's go");
  await until('the round for both', () => state(ann)?.spots && state(bob)?.spots);
  const crewVan = await until('the vehicle', () => carOf(ann));
  if (!near(crewVan, [20, 0, 10])) throw new Error('at ' + crewVan.pos);
  await quit(ann);
  await until('no round', () => !state(bob));
  await cat.leave();
});

await test('on foot, in a vehicle: as each step says, the server checks it; old jobs keep what each kind did', async () => {
  const id = await make({ label: 'Drive-in', loops: 1, car: '3d45e1e69ec09232', steps: [
    { kind: 'do', label: 'On foot', seconds: 1, pay: 1, spots: [[5, 0, 10]] },
    { kind: 'do', label: 'At the wheel', by: 'vehicle', seconds: 1, pay: 1, spots: [[9, 0, 10]] },
    { kind: 'go', label: 'Anyhow', radius: 3, spots: [[30, 0, 10]] }] });
  // Nothing said of it in the text: a job exported before. Each kind as before: going somewhere both ways, the rest on foot.
  const code = JSON.parse((await s.run(`farm export ${id}`, /XELFARM1:(\{.*\})/))[1]);
  same(code.steps.map(x => x.by), ['foot', 'vehicle', 'both'], 'the ways');
  const had = cash(bob);
  await begin(bob, 'Drive-in');
  const car = await until('the vehicle', () => carOf(bob));
  const sit = on => bob.order({ do: 'seat', object: on ? car.id : 0, seat: -1, model: car.model });
  // In a vehicle where it is done on foot.
  sit(true); bob.move([6, 0, 10]); await sleep(500);
  let from = bob.events.length;
  bob.emit('xel_farm:use');
  await bob.told(/Get out of the vehicle first/, from);
  sit(false); await sleep(300);
  await work(bob, [5, 0, 10]);
  await until('the next step', () => state(bob)?.text === 'At the wheel');
  same(state(bob).carReach, 4.5, 'a little further from a vehicle');
  // On foot where it is done from a vehicle.
  bob.move([10, 0, 10]); await sleep(500);
  from = bob.events.length;
  bob.emit('xel_farm:use');
  await bob.told(/This is done from a vehicle/, from);
  // At the wheel, 3 metres off: done.
  sit(true); bob.move([12, 0, 10]); bob.order({ do: 'object', id: car.id }); await sleep(500);
  await act(bob);
  await until('the pay for both', () => cash(bob) === had + 2);
  await until('the last step', () => state(bob)?.text === 'Anyhow');
  // Going somewhere: driving will do.
  bob.move([30, 0, 10]); bob.order({ do: 'object', id: car.id });
  await until('the end', () => !state(bob));
  sit(false);
  await s.run(`farm off ${id}`, /is off/);
});

await test('levels: points, more pay, steps that open', async () => {
  await make({ label: 'Rise', levelXp: 2, levelMax: 3, levelPay: 50, loops: 0, steps: [
    { kind: 'do', seconds: 1, pay: 10, spots: [[5, 0, 10]], xp: 1 },
    { kind: 'do', label: 'For the best', level: 2, seconds: 1, pay: 10, spots: [[9, 0, 10]], xp: 1 }] });
  await begin(bob, 'Rise');
  const had = cash(bob);
  let from = await work(bob, [5, 0, 10]);
  await until('$10', () => cash(bob) === had + 10);
  await bob.told(/Round 2 begins/, from);
  await work(bob, [5, 0, 10]);
  await bob.told(/you are level 2/);
  await until('$20', () => cash(bob) === had + 20);
  await quit(bob);
  await begin(bob, 'Rise');
  await work(bob, [5, 0, 10]);
  await until('half more', () => cash(bob) === had + 35);
  await until('the second step', () => state(bob)?.text === 'For the best');
  same(bob.data.metadata.xel_farm.xp.rise, 3, 'points');
  // Another job's place, in the middle of this round: told why, and shown the round they are in.
  from = bob.events.length;
  bob.move(START); await sleep(150); await use(bob, 'Night watch');
  await bob.told(/You are in a round of Rise\. End it first/, from);
  const ui = await until('the round', () => bob.ui.kind === 'menu' && bob.ui.def.title === 'Rise' && /End it first/.test(bob.ui.def.subtitle) && bob.ui);
  bob.ui = {}; bob.emit('xel:ui:result', ui.id, false);
  await quit(bob);
});

await test('changed in the middle: told, deposit back, over', async () => {
  const id = await make({ label: 'Moving', car: '3d45e1e69ec09232', deposit: 100, steps: [{ kind: 'do', seconds: 1, pay: 10, spots: [[5, 0, 10]] }] });
  const had = cash(bob);
  await begin(bob, 'Moving');
  await until('the deposit', () => cash(bob) === had - 100);
  await s.run(`farm off ${id}`, /is off/);
  await bob.told(/has just been changed by the staff/);
  await until('it back', () => cash(bob) === had);
  same(state(bob), null, 'the state');
  await until('its place to be gone', () => !bob.places.some(p => p.label === 'Moving'));
  await s.run(`farm on ${id}`, /is on:/);
  await until('its place to be back', () => bob.places.some(p => p.label === 'Moving'));
});

await test('a job of a company: off duty or out of it, out of its round; deposit back, vehicle gone', async () => {
  const id = await make({ label: 'Patrol', job: 'police', car: '3d45e1e69ec09232', deposit: 100, steps: [{ kind: 'do', seconds: 1, pay: 10, spots: [[5, 0, 10]] }] });
  await s.run(`t_job ${bob.id} police 0`, /t_job: true/);
  await s.run(`t_duty ${bob.id} on`, /t_duty: true/);
  for (const [why, how] of [['off duty', `t_duty ${bob.id} off`], ['another job', `t_job ${bob.id} unemployed 0`]]) {
    const had = cash(bob);
    await begin(bob, 'Patrol');
    await until('the deposit', () => cash(bob) === had - 100);
    const car = await until('the vehicle', () => carOf(bob));
    const from = bob.events.length;
    await s.run(how, /: true/);
    await bob.told(/Not on duty for it any more/, from);
    await until(`${why}: no round`, () => state(bob) === null);
    await until(`${why}: the deposit back`, () => cash(bob) === had);
    await until(`${why}: the vehicle gone`, () => !bob.objects.has(car.id), 10000);
    await s.run(`t_job ${bob.id} police 0`, /t_job: true/);
    await s.run(`t_duty ${bob.id} on`, /t_duty: true/);
  }
  await s.run(`t_job ${bob.id} unemployed 0`, /t_job: true/);
  await s.run(`farm off ${id}`, /is off/);
});

await test('gone in the middle, and a killed server: the deposit comes back, once', async () => {
  const had = cash(bob);
  await begin(bob, 'Moving');
  await until('the deposit', () => cash(bob) === had - 100);
  await bob.leave();
  await sleep(500);
  bob = await s.join('bob', START);
  await bob.hello();
  if (!bob.data) await bob.select();
  await until('it back', () => cash(bob) === had);
  // The resource starts again in the middle of a round.
  await begin(bob, 'Moving');
  await until('the deposit', () => cash(bob) === had - 100);
  await s.run('restart xel_farm');
  await until('it back', () => cash(bob) === had, 12000);
  await sleep(800);
  same(cash(bob), had, 'cash');
  await begin(bob, 'Moving');
  await until('the deposit', () => cash(bob) === had - 100);
  await sleep(700); // on the disk
  await s.crash();
  await s.start();
  await s.line(/XEL .* ready/);
  bob = await s.join('bob', START);
  await bob.hello(); await bob.select();
  await until('it back', () => cash(bob) === had);
  await sleep(500);
  same([cash(bob), bob.data.metadata.xel_farm.due ?? null], [had, null], 'cash and the note');
  ann = await s.join('ann', START);
  await ann.hello(); await ann.select();
  await until('the jobs to be there still', () => bob.places?.some(p => p.label === 'Night watch'));
});

await test('no deposit without the money, and none given back to who could not pay', async () => {
  await make({ label: 'Dear', car: '3d45e1e69ec09232', deposit: 90000, steps: [{ kind: 'do', seconds: 1 }] });
  const had = [cash(bob), bob.data.money.bank];
  bob.move(START); await sleep(150);
  const from = bob.events.length;
  await use(bob, 'Dear'); await bob.choose('^Start$');
  await bob.told(/No vehicle without its deposit/, from);
  // Leaving at that very moment.
  await use(bob, 'Dear'); await bob.choose('^Start$');
  bob.say('/logout');
  await until('the list', () => !bob.data && bob.characters, 8000);
  await bob.select();
  await sleep(600);
  same([cash(bob), bob.data.money.bank], had, 'money');
});

await test('a pasted job is looked at like anything from outside', async () => {
  const bad = async text => (await s.run('farm import ' + text, /That is not a job \((.*?)\)\./))[1];
  for (const text of ['hello', 'XELFARM1:', 'XELFARM1:{', 'XELFARM1:' + '['.repeat(5000)]) same(await bad(text), '?', text.slice(0, 30));
  const step = { kind: 'do' }, full = { label: 'X', start: [START], steps: [step] };
  for (const [change, where] of [
    [{ label: '' }, 'label'], [{ label: 5 }, 'label'], [{ crew: 99 }, 'crew'], [{ crew: 1.5 }, 'crew'], [{ deposit: -5 }, 'deposit'], [{ account: 'gold' }, 'account'],
    [{ start: [[1, 2]] }, 'start'], [{ start: [[1, 2, 1e9]] }, 'start'], [{ icon: '<img>' }, 'icon'], [{ car: 'zz' }, 'car'], [{ start: [[0, 0, 0], [1, 1, 1]] }, 'start'],
    [{ steps: [{ kind: 'nothing' }] }, 'steps.1.kind'], [{ steps: [{ ...step, pay: -1 }] }, 'steps.1.pay'], [{ steps: [{ ...step, pay: 1e12 }] }, 'steps.1.pay'],
    [{ steps: [{ ...step, gesture: 'a b' }] }, 'steps.1.gesture'], [{ steps: Array(21).fill(step) }, 'steps'], [{ shop: [{ name: 'fish', price: -1 }] }, 'shop'],
    [{ steps: [{ kind: 'sell', prices: [{ name: 'fish', min: 'x' }] }] }, 'steps.1.prices'], [{ outfit: { m: { items: ['hello'] } } }, 'outfit'],
    [{ marker: 'beam' }, 'marker'], [{ markerColour: 'gold' }, 'markerColour'], [{ steps: [{ ...step, markerSize: 'huge' }] }, 'steps.1.markerSize'],
    [{ steps: [{ ...step, by: 'swimming' }] }, 'steps.1.by'],
  ]) same(await bad('XELFARM1:' + JSON.stringify({ ...full, ...change })), where, JSON.stringify(change).slice(0, 80));
  // And what makes something out of nothing can't be switched on.
  const id = await make({ label: 'Free gold', steps: [{ kind: 'turn', recipes: [{ take: [], give: [{ name: 'goldbar', count: 1 }] }] }] }, false);
  await s.run(`farm on ${id}`, /No item is set/);
});

await test('export and import bring the same job', async () => {
  const code = (await s.run('farm export rock', /(XELFARM1:\{.*\})/))[1];
  const id = (await s.run('farm import ' + code, /(rock_\d+): Rock is here/))[1];
  const again = (await s.run(`farm export ${id}`, /(XELFARM1:\{.*\})/))[1];
  const sorted = v => Array.isArray(v) ? v.map(sorted) : v && typeof v === 'object' ? Object.fromEntries(Object.keys(v).sort().map(k => [k, sorted(v[k])])) : v;
  same(sorted(JSON.parse(again.slice(9))), sorted(JSON.parse(code.slice(9))), 'the job');
});

await test('a step of another resource', async () => {
  await s.run('t_kind', /kind: true/);
  const own = bet => ({ kind: 'zz_probe:deal', seconds: 1, pay: 10, spots: [[6, 0, 10]], own: { bet, lucky: true } });
  await make({ label: 'Cards', loops: 1, steps: [own(7)] });
  await begin(bob, 'Cards');
  await s.run(`t_about ${bob.id}`, /about: cards 1/);
  const had = cash(bob);
  await work(bob, [6, 0, 10]);
  await s.line(/STEP deal 7 true/);
  await until('the pay', () => cash(bob) === had + 10);
  await make({ label: 'Unlucky', loops: 1, steps: [own(13)] });
  await begin(bob, 'Unlucky');
  const from = await work(bob, [6, 0, 10]);
  await bob.told(/Not today/, from);
  same(cash(bob), had + 10, 'cash');
  await quit(bob);
});

// Every template, placed with the walk of /farm as staff would, then worked to the end of a round.
for (const name of ['Postal round', 'Pizza delivery', 'Miner', 'County Water and Sewage', 'Baggage handler']) {
  await test(`the template "${name}": placed while walking, then a round of it`, async () => {
    ann.move([0, 50, 10]); ann.ui = {}; await sleep(200);
    ann.say('/farm');
    await ann.choose('^New job');
    await ann.choose('^' + name);
    let from = ann.events.length, quiet = 0;
    await ann.choose('^Place its points');
    for (let i = 0; quiet < 20; ) {
      const e = ann.events.slice(from).find(x => x.name === 'xel_farm:placing');
      if (!e) { quiet++; await sleep(25); continue; }
      quiet = 0;
      from = ann.events.indexOf(e) + 1;
      if (e.args[0] === false) continue;
      ann.move([i++ * 6, 50, 10]); await sleep(350);
      ann.emit('xel_farm:spot', /point 5 here/.test(e.args[0]) ? 'next' : 0);
    }
    await ann.choose('^Switch it on');
    await ann.shut();
    const place = await until('its place', () => ann.places.find(p => p.type === 'farm' && p.label.startsWith(name)));
    await s.run(`setmoney ${ann.id} cash 2000`);
    await until('money', () => cash(ann) === 2000);
    ann.move([place.x, place.y, place.z]); await sleep(800); ann.ui = {};
    ann.emit('xel:place:use', place.id);
    if (name === 'Miner') {
      await ann.choose('^Buy: Pickaxe');
      await until('it', () => has(ann, 'pickaxe') > 0);
      await sleep(700);
    }
    from = ann.events.length;
    await ann.choose('^Start$');
    await until('the round', () => state(ann));
    const car = name === 'Miner' ? null : await until('the vehicle', () => carOf(ann));
    const round = () => ann.notices(from).some(t => /Round 2 begins/.test(t));
    for (let i = 0; i < 60 && !round(); i++) {
      const st = state(ann);
      if (!st) throw new Error('over: ' + ann.notices(from).slice(-3).join(' / '));
      const spot = spotsOf(ann)[0].slice(0, 3);
      // Driven there: the vehicle is where someone sat in it last.
      if (car) { ann.order({ do: 'seat', object: car.id, seat: -1, model: car.model }); await sleep(300); }
      ann.move(spot);
      if (car) ann.order({ do: 'object', id: car.id }); // the driver's game moves the vehicle too
      if (car) { await sleep(1100); if (st.prompt) ann.order({ do: 'seat', object: 0 }); }
      if (!st.prompt) { await sleep(700); continue; }
      await sleep(400); ann.ui = {};
      const mark = ann.events.length;
      ann.emit('xel_farm:use');
      const e = await until(`something to happen at "${st.text}"`, () => ann.events.slice(mark).find(x => /^xel:ui:(progress|menu|notify)$/.test(x.name)), 4000);
      if (e.name === 'xel:ui:notify') throw new Error(`${st.text}: ${e.args[0].text}`);
      if (e.name === 'xel:ui:menu') {
        if (e.args[1].items[0].label !== 'Sell everything') throw new Error('no Sell everything: ' + e.args[1].items.map(i => i.label));
        await ann.choose('^Sell everything'); await sleep(400); continue;
      }
      await sleep(e.args[1].ms + 60);
      ann.emit('xel:ui:result', e.args[0], true);
      await until('it to count', () => ann.events.slice(mark).some(x => x.name === 'xel_farm:state'), 8000)
        .catch(() => { throw new Error(`${st.text}: nothing counted. ${ann.notices(mark).join(' / ')}`); });
    }
    if (car) ann.order({ do: 'seat', object: 0 });
    if (!round()) throw new Error('no end: ' + JSON.stringify(state(ann)));
    if (name === 'Miner') {
      // As in the game: a fresh player, ten blows. What is found is said; a furnace they have nothing for is said too.
      const told = ann.notices(from);
      if (!told.some(t => /You find: /.test(t))) throw new Error('nothing said of what was found: ' + told.join(' / '));
      const melted = ann.events.slice(from).some(x => x.name === 'xel_farm:state' && x.args[0]?.text === 'Melt the ore in the furnace');
      if (!melted && !told.some(t => /Melt the ore in the furnace: you have nothing for it/.test(t))) throw new Error('the furnace went without a word');
    }
    console.log(`      ${cash(ann) - 2000} in cash, with the deposit out; in the pockets: ${JSON.stringify(ann.data.items)}`);
    await quit(ann);
    await sleep(1300);
  });
}

await test('a try of a job by staff: no money, no deposit', async () => {
  const had = cash(ann), items = JSON.stringify(ann.data.items);
  ann.move(START); ann.ui = {}; await sleep(200);
  ann.say('/farm'); await ann.choose('^Moving'); await ann.choose('^Try it now');
  await until('the round', () => state(ann));
  if (!/\(test\)/.test(state(ann).title)) throw new Error(state(ann).title);
  const from = await work(ann, [5, 0, 10]);
  await ann.told(/Round 2 begins/, from);
  same([cash(ann), JSON.stringify(ann.data.items)], [had, items], 'money and items');
  await quit(ann);
});

await test('deleted: gone from the map; and nothing went wrong on the way', async () => {
  ann.ui = {}; ann.say('/farm'); await ann.choose('^Moving'); await ann.choose('^Delete'); await ann.fill({});
  await ann.told(/Moving is deleted/);
  await until('its place to be gone', () => !ann.places.some(p => p.label === 'Moving'));
  const wrong = s.lines.filter(l => /owed:|can't be read|not saved|not given back/.test(l));
  if (wrong.length || s.errors().length) throw new Error([...wrong, ...s.errors()].join('\n'));
});

await s.remove();
finish();
