// xel_mechanic: taking charge, trying parts, the quote, who is paid, and the ways round them.
// `node tests/mechanic.test.mjs [part of a name]`
import { test, finish, until, sleep, root } from './harness.mjs';
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { spawnSync } from 'node:child_process';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { boot, play, own, out, sit, getOut, bar, usePlace, close } from './cars.mjs';

const KIT = 'cedc489e', PAINT = 'fdb508cb', RIMS = '5fbd8e4d', STITCH = '25a87527', NO_NAME = '4240f27e';
const FIRST = { [PAINT]: 'bf536a49', [RIMS]: '97f5bb7', [NO_NAME]: 'cca9263b' };
const s = await boot({
  ours: ['xel_core', 'xel_repair', 'xel_mechanic'],
  settings: { xel_mechanic: t => t + '\nConfig.ms, Config.wait, Config.learn = 700, 6, 1\n' },
  config: 'Config.paycheck.minutes = 0',
  probe: `XEL.on("ready", function() XEL.addPlace({ type = "repair_shop", name = "east", label = "East workshop", x = 0, y = 0, z = 10 }) end)
go("t_looks", function(w) return json.encode(car_looks(tonumber(w[1]))) end)
go("t_set", function(w)
	local parts = {}
	for slot, item in w[3]:gmatch("(%x+)=(%x+)") do table.insert(parts, { slot, item }) end
	return set_car_looks(tonumber(w[1]), { kit = w[2], parts = parts })
end)
go("t_loose", function(w) return spawn_car(tonumber(w[1]), "3d45e1e69ec09232", { handoff = true }) end)
`,
});
const same = (a, b, what) => { if (JSON.stringify(a) !== JSON.stringify(b)) throw new Error(`${what}: ${JSON.stringify(a)} instead of ${JSON.stringify(b)}`); };
const total = p => p.data.money.cash + p.data.money.bank;
const balance = async () => Number((await s.run('t_money mechanic', /t_money: (\d+)/))[1]);
// What the server keeps of a vehicle's looks, and what their game would have told it.
const looks = async object => Object.fromEntries(JSON.parse((await s.run(`t_looks ${object}`, /t_looks: (.*)/))[1])?.parts ?? []);
const wear = (object, parts, kit = KIT) => s.run(`t_set ${object} ${kit} ${Object.entries(parts).map(([a, b]) => `${a}=${b}`).join(',')}`, /t_set: true/);

// Their game: the parts of the car it drives, what it refuses, and the page.
const game = p => {
  Object.assign(p, { worn: { ...FIRST }, kit: KIT, body: 0.5, broken: 0b1_0000_0011, refuses: [], fits: 0, repairs: 0, says: 'ok', repairSays: 'ok', sheet: null, state: null });
  const take = p.take.bind(p);
  p.take = e => {
    take(e);
    const [a, b] = e.args ?? [];
    if (e.name === 'xel_mechanic:car') {
      if (p.silent) return;
      if (p.says !== 'ok') return p.emit('xel_mechanic:done', a, p.says);
      if (b.what === 'read') return p.emit('xel_mechanic:done', a, 'ok', { looks: p.kit && { kit: p.kit, parts: Object.entries(p.worn) }, body: p.body, broken: p.broken });
      p.fits++;
      const left = [];
      for (const [slot, item] of b.parts) if (p.refuses.includes(item)) left.push(slot); else p.worn[slot] = item;
      p.emit('xel_mechanic:done', a, 'ok', left);
    } else if (e.name === 'xel_mechanic:back') {
      for (const [slot, item] of a.parts) p.worn[slot] = item;
    } else if (e.name === 'xel_mechanic:page') {
      if (!a) { p.sheet = null; return; }
      if (a.sheet) p.sheet = a.sheet;
      if (a.state) p.state = a.state;
    } else if (e.name === 'xel_repair:do') {
      if (p.repairSays === 'ok') p.repairs++;
      p.emit('xel_repair:done', a, p.repairSays);
    }
  };
  p.emit('xel_mechanic:ready');
  return p;
};
const bob = game(await play(s, 'bob', [0, 0, 10])), meg = game(await play(s, 'meg', [5, 0, 10])), max = game(await play(s, 'max', [6, 0, 10]));
const hire = async p => { await s.run(`setjob ${p.id} mechanic 1`, /job mechanic/); await s.run(`t_duty ${p.id}`); await until('on duty', () => p.data.job.name === 'mechanic' && p.data.job.onDuty); };
await hire(meg); await hire(max);
const car = await own(s, bob);
await out(s, bob, car);
await wear(car.object, FIRST);
sit(bob, car); await sleep(1300);

const press = (p, what, a, b) => p.emit('xel_mechanic:do', p.sheet?.id ?? p.old, what, a, b);
const desk = async p => { await sleep(1400); await usePlace(p, 'repair_shop'); };
const yes = p => p.fill({});
const take = async (m = meg, client = bob) => { await desk(m); if (m !== client) await yes(client); return until('the job sheet', () => m.sheet); };
const lineOf = (p, label) => p.sheet.lines.findIndex(l => l.label === label) + 1;
const settled = (p, what, check) => until(what, () => p.state && !p.state.fitting && check(p.state));
// Chooses another main paint, and gives its line and place.
const repaint = async (m = meg, other = 1) => {
  const i = lineOf(m, 'Main paint'), l = m.sheet.lines[i - 1];
  const n = (l.own - 1 + other) % l.count + 1;
  press(m, 'pick', i, n);
  await settled(m, 'the paint', st => st.at[i - 1] === n);
  return [i, n];
};
const giveBack = async (m = meg) => { press(m, 'end'); await until('the sheet to close', () => !m.sheet); await until('its own paint', async () => (await looks(car.object))[PAINT] === FIRST[PAINT]); await sleep(200); };

await test('nothing without an empty-handed yes: no vehicle, a no, and someone off duty', async () => {
  getOut(bob); await sleep(300);
  let m = meg.events.length;
  await desk(meg); await meg.told(/No vehicle in the bay/, m);
  sit(bob, car); await sleep(300);
  m = meg.events.length;
  await desk(meg); await close(bob); await meg.told(/Bob Dale doesn't want to/, m);
  if (meg.sheet) throw new Error('a sheet all the same');
  // Not a mechanic: the workshop treats them as any driver, and pressing the page's buttons does nothing.
  bob.emit('xel_mechanic:do', 1, 'pick', 1, 1); bob.emit('xel_mechanic:do', 1, 'quote');
});

await test('the sheet: the state of the vehicle, and only parts its model has', async () => {
  const sheet = await take();
  same([sheet.body, sheet.windows, sheet.doors, sheet.repairPrice], [50, 2, 1, '$790'], 'state');
  same([sheet.papers, sheet.client], [`Plate ${car.plate}`, 'Client: Bob Dale'], 'papers');
  same(sheet.lines.map(l => l.label), ['Main paint', 'Rims'], 'lines'); // no stitching: this one has none to change
  if (sheet.lines[1].count !== 5 || sheet.naming) throw new Error(JSON.stringify(sheet.lines));
  same((await looks(car.object))[PAINT], FIRST[PAINT], 'paint');
  await giveBack();
});

await test('tried on the vehicle, paid, kept: the company, the mechanic and the supplier get their part', async () => {
  const before = { bob: total(bob), meg: total(meg), company: await balance() };
  await take();
  const [i] = await repaint();
  const paint = bob.worn[PAINT];
  if (paint === FIRST[PAINT]) throw new Error('not tried on');
  press(meg, 'repair', true); press(meg, 'labour', 210);
  await settled(meg, 'the total', st => st.total === '$1,900'); // 790 + 900 + 210
  const from = bob.events.length, m = meg.events.length;
  press(meg, 'quote');
  const ui = await until('the quote', () => bob.ui.kind === 'menu' && bob.ui.def);
  if (!/Meg Dale: \$1,900/.test(ui.title) || !ui.items[0].disabled || ui.items.length !== 5) throw new Error(JSON.stringify(ui));
  // Nothing changes while it is read.
  press(meg, 'labour', 2000); press(meg, 'pick', i, meg.sheet.lines[i - 1].own); await sleep(300);
  await bob.choose('bank');
  same(total(bob), before.bob, 'paid before the work');
  await bar(meg, m); await bob.told(/You paid \$1,900/, from);
  // 1690 of parts: 676 to the supplier. 1014 + 210 = 1224, half each.
  await meg.told(/\$612 for your work/, m);
  await until('the money', () => total(bob) === before.bob - 1900 && total(meg) === before.meg + 612);
  same(await balance(), before.company + 612, 'company');
  same([bob.repairs, bob.worn[PAINT], (await looks(car.object))[PAINT]], [1, paint, paint], 'kept');
  // The papers have it: put away and taken out, it is the same colour.
  getOut(bob); await sleep(1300);
  await s.run(`t_recall ${car.id}`, /t_recall: in/);
  await out(s, bob, car);
  await until('the same paint', async () => (await looks(car.object))[PAINT] === paint);
  await wear(car.object, FIRST); bob.worn = { ...FIRST }; sit(bob, car); await sleep(1300);
});

await test('a no, a quote taken back, and one that is too dear', async () => {
  const before = { bob: total(bob), meg: total(meg) };
  await take(); await repaint();
  const m = meg.events.length;
  press(meg, 'quote'); await close(bob);
  await settled(meg, 'the no', st => /said no/.test(st.told) && !st.waiting);
  // Taken back, then dearer: a yes to the first one is worth nothing.
  press(meg, 'quote');
  const old = await until('the quote', () => bob.ui.kind === 'menu' && bob.ui);
  press(meg, 'withdraw'); await settled(meg, 'it back', st => !st.waiting);
  press(meg, 'labour', 2000); await settled(meg, 'the labour', st => st.labour === 2000);
  const from = bob.events.length;
  bob.ui = {}; bob.emit('xel:ui:result', old.id, 4); await bob.told(/isn't good any more/, from);
  // A disabled line or one that isn't there is a no.
  for (const answer of [1, 99, 'bank', -1]) {
    await until('room for a quote', () => !meg.state.waiting); press(meg, 'quote');
    const ui = await until('the quote', () => bob.ui.kind === 'menu' && bob.ui);
    bob.ui = {}; bob.emit('xel:ui:result', ui.id, answer);
    await settled(meg, 'the no', st => !st.waiting && /said no/.test(st.told));
  }
  for (const junk of [-5, 2001, 10.5, 'x', null]) press(meg, 'labour', junk);
  await sleep(200); same(meg.state.labour, 2000, 'labour');
  if (meg.events.slice(m).some(e => e.name === 'xel:ui:progress')) throw new Error('worked for nothing');
  same([total(bob), total(meg)], [before.bob, before.meg], 'money');
  await giveBack(); same(bob.worn[PAINT], FIRST[PAINT], 'on the vehicle');
});

await test('two mechanics on one vehicle, and rubbish from the page', async () => {
  await desk(meg); const x = max.events.length;
  await desk(max); await max.told(/already working on it/, x);
  await yes(bob); await until('the job sheet', () => meg.sheet);
  const x2 = max.events.length;
  await desk(max); await max.told(/already working on it/, x2);
  // Somebody else's job, lines that aren't there.
  max.emit('xel_mechanic:do', meg.sheet.id, 'pick', 1, 1); max.emit('xel_mechanic:do', meg.sheet.id, 'end');
  for (const [a, b] of [[0, 1], [99, 1], [1, 99], [1, 0], [1, 1.5], ['x', {}], [null, null]]) press(meg, 'pick', a, b);
  for (const what of ['work', '__index', null, {}]) press(meg, what, 1, 1);
  press(meg, 'name', 1, 'red'); // neither a boss nor of the staff
  press(meg, 'quote');
  await settled(meg, 'nothing to bill', st => /nothing to bill/.test(st.told));
  same([bob.ui.kind ?? null, meg.state.total], [null, '$0'], 'nothing done');
  await giveBack();
});

await test('a part that doesn\'t take is not sold', async () => {
  await take();
  const i = lineOf(meg, 'Rims'), l = meg.sheet.lines[i - 1];
  bob.refuses = ['1c2402be', '45acce15', 'b2a8a80f', 'e34300e9'];
  press(meg, 'pick', i, l.own % l.count + 1);
  await settled(meg, 'its own rims', st => st.at[i - 1] === l.own && /doesn't take it/.test(st.told));
  same([meg.state.total, meg.state.ready], ['$0', false], 'total');
  bob.refuses = [];
  // It took when it was tried, but not at the end: nobody pays.
  await repaint();
  const before = total(bob), m = meg.events.length;
  press(meg, 'quote'); await bob.choose('bank');
  bob.refuses = [bob.worn[PAINT]];
  await bar(meg, m); await meg.told(/couldn't be finished. Nobody was paid/, m);
  bob.refuses = [];
  same(total(bob), before, 'bob');
  await until('the sheet again', () => meg.sheet); await giveBack();
});

await test('leaving in the middle: the parts come off and nobody pays', async () => {
  const before = { bob: total(bob), meg: total(meg), company: await balance() };
  // The mechanic walks off.
  await take(); await repaint(); let from = bob.events.length;
  meg.move([300, 0, 10]); await bob.told(/mechanic has gone/, from);
  await until('its own paint', async () => (await looks(car.object))[PAINT] === FIRST[PAINT]);
  meg.move([5, 0, 10]);
  // The client drives off while the mechanic works.
  await take(); await repaint(); let m = meg.events.length;
  press(meg, 'quote'); await bob.choose('bank'); await meg.next('xel:ui:progress', () => true, 5000, m);
  bob.move([200, 0, 10]); bob.order({ do: 'object', id: car.object });
  await meg.told(/Bob Dale has gone|left the bay/, m);
  await until('its own paint', async () => (await looks(car.object))[PAINT] === FIRST[PAINT]);
  bob.move([0, 0, 10]); bob.order({ do: 'object', id: car.object }); await sleep(800);
  // The bar is stopped, or said to be full too early.
  await take(); await repaint(); m = meg.events.length;
  press(meg, 'quote'); await bob.choose('bank'); await bar(meg, m, { early: true }); await meg.told(/work was stopped/, m);
  await until('the sheet again', () => meg.sheet); await giveBack();
  same([total(bob), total(meg), await balance()], [before.bob, before.meg, before.company], 'money');
});

await test('put away while parts are tried on it: it comes back as it was', async () => {
  await take(); await repaint();
  const tried = bob.worn[PAINT];
  await wear(car.object, { ...FIRST, [PAINT]: tried }); // their game has told the server
  await s.run(`t_recall ${car.id}`, /t_recall: in/);
  const m = meg.events.length;
  await meg.told(/left the bay/, m - 5);
  getOut(bob); bob.worn = { ...FIRST }; await sleep(300);
  await out(s, bob, car);
  await until('its own paint', async () => (await looks(car.object))[PAINT] === FIRST[PAINT]);
  sit(bob, car); await sleep(1300);
});

await test('the money is gone by the time it is paid', async () => {
  await take(); await repaint();
  const m = meg.events.length, from = bob.events.length;
  press(meg, 'quote'); await bob.choose('bank'); await meg.next('xel:ui:progress', () => true, 5000, m);
  const bank = bob.data.money.bank;
  await s.run(`removemoney ${bob.id} bank ${bank}`, /bank/);
  await bar(meg, m); await bob.told(/couldn't pay/, from); await meg.told(/Bob Dale couldn't pay/, m);
  await s.run(`addmoney ${bob.id} bank ${bank}`, /bank/);
  await until('the sheet again', () => meg.sheet); await giveBack();
});

await test('the repair fails after it was paid: that part comes back, and nobody earns on it', async () => {
  const before = { bob: total(bob), meg: total(meg), company: await balance() };
  bob.repairSays = 'cant';
  await take();
  press(meg, 'repair', true); press(meg, 'labour', 100); await settled(meg, 'the total', st => st.total === '$890');
  const m = meg.events.length, from = bob.events.length;
  press(meg, 'quote'); await bob.choose('cash'); await bar(meg, m);
  await bob.told(/got \$790 back/, from); await meg.told(/\$50 for your work/, m);
  await until('the money', () => total(bob) === before.bob - 100 && total(meg) === before.meg + 50);
  same(await balance(), before.company + 50, 'company');
  bob.repairSays = 'ok';
});

await test('nobody inside: the server shows it to everyone, but somebody has to be at the wheel to finish', async () => {
  await take(); getOut(bob); await sleep(300);
  const fits = bob.fits;
  await repaint();
  if (bob.fits !== fits || (await looks(car.object))[PAINT] === FIRST[PAINT]) throw new Error('not shown');
  press(meg, 'quote'); await settled(meg, 'the wheel', st => /must be at the wheel/.test(st.told));
  // The mechanic takes it: their game does the work, the client still pays.
  meg.worn = { ...FIRST }; sit(meg, car); await sleep(300);
  const before = total(bob), m = meg.events.length;
  press(meg, 'quote'); await bob.choose('bank'); await bar(meg, m); await meg.told(/Done, and paid: \$1,000/, m);
  await until('the money', () => total(bob) === before - 1000);
  if (meg.worn[PAINT] === FIRST[PAINT]) throw new Error('not fitted by the mechanic');
  getOut(meg); await wear(car.object, FIRST); sit(bob, car); await sleep(1300);
});

await test('a vehicle nobody owns, worked on by a mechanic alone, who pays like anyone', async () => {
  getOut(bob); bob.move([60, 0, 10]); await sleep(300);
  const loose = { object: Number((await s.run(`t_loose ${max.id}`, /t_loose: (\d+)/))[1]) };
  await wear(loose.object, { ...FIRST, [STITCH]: '321f77dd' });
  max.worn = { ...FIRST, [STITCH]: '321f77dd' };
  sit(max, loose); await sleep(1300);
  const before = total(max), x = max.events.length;
  const sheet = await take(max, max);
  same([sheet.papers, sheet.client], ['No papers', 'You work for yourself'], 'papers');
  same(sheet.lines.map(l => l.label), ['Main paint', 'Rims', 'Stitching'], 'lines');
  const i = lineOf(max, 'Stitching');
  press(max, 'pick', i, sheet.lines[i - 1].own % 8 + 1); await settled(max, 'the stitching', st => st.ready);
  press(max, 'quote'); await max.choose('cash'); await bar(max, x); await max.told(/You paid \$300/, x);
  // 200 of parts, 80 gone; 120 + 100, half to the company.
  await until('the money', () => total(max) === before - 300 + 110);
  getOut(max); bob.move([0, 0, 10]); sit(bob, car); await sleep(1300);
});

await test('a vehicle whose parts can\'t be read: only the repair; a game that says nothing or lies', async () => {
  bob.kit = null;
  let sheet = await take();
  same([sheet.readable, sheet.lines.length ?? 0, sheet.repairPrice], [false, 0, '$790'], 'sheet');
  press(meg, 'end'); await until('closed', () => !meg.sheet); bob.kit = KIT;
  for (const says of ['old', 'moving', { a: 1 }]) {
    bob.says = says; const m = meg.events.length;
    await desk(meg); await yes(bob); await meg.told(/updated|stand still|can't be done/, m);
  }
  bob.says = 'ok';
  // It says the vehicle came with other rims than the server knows: the server is right.
  bob.worn[RIMS] = 'e34300e9';
  sheet = await take(); const l = sheet.lines[lineOf(meg, 'Rims') - 1];
  same(l.own, ['1c2402be', '45acce15', '97f5bb7', 'b2a8a80f', 'e34300e9'].indexOf(FIRST[RIMS]) + 1, 'own rims');
  bob.worn = { ...FIRST };
  await giveBack();
});

await test('parts and paints are learnt from other vehicles, and a boss notes their colour', async () => {
  const far = await play(s, 'far', [500, 0, 10]);
  const other = { object: Number((await s.run(`t_loose ${far.id}`, /t_loose: (\d+)/))[1]) };
  await wear(other.object, { [PAINT]: 'abc1', [RIMS]: 'abc2' });
  const third = { object: Number((await s.run(`t_loose ${max.id}`, /t_loose: (\d+)/))[1]) };
  await wear(third.object, { [PAINT]: 'abc3', [RIMS]: 'abc4' }, 'beef');
  sit(far, other); sit(max, third); await sleep(2500);
  await s.run(`setjob ${meg.id} mechanic 2`, /job mechanic/); await s.run(`t_duty ${meg.id}`); await sleep(300);
  // Two vehicles in the bay: the mechanic says which.
  await desk(meg); await meg.choose('^Bob Dale'); await yes(bob);
  let sheet = await until('the job sheet', () => meg.sheet);
  getOut(max); await sleep(300);
  // The rims of its own kit only; paints of any.
  same([sheet.lines[0].count, sheet.lines[1].count, sheet.naming], [9, 6, true], 'learnt');
  const i = 1, red = sheet.lines[0].colours.length;
  press(meg, 'pick', i, red); await settled(meg, 'the paint', st => st.at[0] === red);
  press(meg, 'name', i, 'nope'); press(meg, 'name', i, 'red');
  await settled(meg, 'its name', st => st.bill[0]?.label === 'Main paint: Red');
  await giveBack();
  await s.run('restart xel_mechanic'); await sleep(1200); meg.emit('xel_mechanic:ready'); await sleep(200);
  sheet = await take();
  same([sheet.lines[0].count, sheet.lines[1].count, sheet.lines[0].colours.filter(c => c === 'red').length], [9, 6, 1], 'kept');
  await giveBack();
});

await test('the script stops, then the client disconnects, with parts on trial', async () => {
  await take(); await repaint();
  await s.run('restart xel_mechanic');
  await until('its own paint', async () => (await looks(car.object))[PAINT] === FIRST[PAINT]);
  await sleep(1200); meg.sheet = null; meg.emit('xel_mechanic:ready'); await sleep(200);
  await take(); await repaint(); const m = meg.events.length, before = total(meg);
  press(meg, 'quote'); await bob.choose('bank'); await meg.next('xel:ui:progress', () => true, 5000, m);
  await bob.leave(); await meg.told(/Bob Dale has gone/, m, 15000);
  same(total(meg), before, 'meg');
  await sleep(4000);
  const disk = await s.disk();
  const kept = JSON.parse(disk.get(`SELECT looks FROM xel_vehicles WHERE id = ${car.id}`).looks); disk.close();
  same(Object.fromEntries(kept.parts)[PAINT], FIRST[PAINT], 'in the papers');
});

await test('the client script: what the car wears is read back, parts come off once it stands, no focus is left', async () => {
  if (!process.env.LUAU) return console.log('      LUAU is not set: the client script was not run.');
  const host = `
local at, waiting = 0, {}
local heard, cbs, hooks, sent, page, focus, worn, speed, refuses = {}, {}, {}, {}, {}, false, { a1 = "1", b2 = "2" }, 0, {}
local function looks() local l = {} for s, i in worn do table.insert(l, { s, i }) end return { kit = "c", parts = l } end
local car = {
	health = function() return { body = 1, parts = 0 } end, looks = looks, model = function() return "m" end,
	fit = function(l) if speed > 0 then return false, "Stop the car first." end for _, p in l.parts do if not refuses[p[2]] then worn[p[1]] = "0" .. p[2] end end return true, #l.parts end,
}
local net = { on = function(e, fn) heard[e] = fn end, emit = function(...) table.insert(sent, { ... }) end }
local function on(e, fn) hooks[e] = fn end
local XEL = { on = function(e, fn) hooks[e] = fn end, thread = function(fn) coroutine.wrap(fn)() end, wait = function(ms) table.insert(waiting, { at + ms, coroutine.running() }) coroutine.yield() end }
local input = { pad_pressed = function() return false end, hide_pad = function() end }
local function SendNUIMessage(m) table.insert(page, m) end
local function SetNuiFocus(k) focus = k end
local function IsNuiFocused() return focus end
local function RegisterNUICallback(n, fn) cbs[n] = fn end
local function set_interval() end
local function run(ms) local till = at + ms while at < till do at += 50 local now_ = waiting waiting = {} for _, w in now_ do if w[1] <= at then coroutine.resume(w[2]) else table.insert(waiting, w) end end end end
`, cases = `
heard["xel_mechanic:car"](1, { what = "fit", kit = "c", parts = { { "a1", "7" }, { "b2", "8" } } }) run(200)
assert(sent[1][3] == "ok" and #sent[1][4] == 0 and worn.a1 == "07")
refuses["9"] = true
heard["xel_mechanic:car"](2, { what = "fit", kit = "c", parts = { { "a1", "9" } } }) run(3000)
assert(sent[2][3] == "ok" and sent[2][4][1] == "a1")
speed = 5
heard["xel_mechanic:car"](3, { what = "fit", kit = "c", parts = { { "a1", "1" } } }) run(100)
assert(sent[3][3] == "moving")
heard["xel_mechanic:back"]({ kit = "c", parts = { { "a1", "1" }, { "b2", "2" } } }) run(5000)
assert(worn.a1 == "07") speed = 0 run(1500)
assert(worn.a1 == "01" and worn.b2 == "02" and #waiting == 0)
heard["xel_mechanic:page"]({ state = {} }) assert(not focus) -- folded stays folded
for _, close in {
	function() heard["xel_mechanic:page"](false) end, function() cbs["do"]({ what = "fold" }, function() end) end,
	function() hooks.playerUnloaded() end, function() hooks.resource_stopping() end,
} do
	heard["xel_mechanic:page"]({ sheet = {}, state = {} }) assert(focus) close() assert(not focus)
end
print("fine")
`;
  const dir = mkdtempSync(join(tmpdir(), 'xelmech-')), file = join(dir, 'client.luau');
  writeFileSync(file, `${host}\ndo\n${readFileSync(root + '/resources/xel_mechanic/client.luau', 'utf8')}\nend\n${cases}`);
  const r = spawnSync(process.env.LUAU, [file], { encoding: 'utf8' });
  rmSync(dir, { recursive: true, force: true });
  if (!/fine/.test(r.stdout)) throw new Error(r.stdout + r.stderr);
});

await test('not a word of complaint', async () => { const bad = [...s.errors(), ...s.lines.filter(l => /owed:|mechanic\] database:/.test(l))]; if (bad.length) throw new Error(bad.join('\n')); });
await s.remove();
finish();
