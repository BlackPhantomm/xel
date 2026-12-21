/* XEL framework (https://github.com/xel-framework/xel). Copyright (c) the XEL authors. LGPL-3.0-or-later: see LICENSE. */
// xel_casino: the odds against what is stated, chips that never appear or vanish, and the ways to cheat.
// `node tests/casino.test.mjs [part of a name]`. The long count of the odds needs LUAU, the luau program.
import { readFileSync, writeFileSync, mkdtempSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { spawnSync } from 'node:child_process';
import { test, finish, until, sleep, root } from './harness.mjs';
import { boot, play, usePlace } from './cars.mjs';

const same = (a, b, what) => { if (JSON.stringify(a) !== JSON.stringify(b)) throw new Error(`${what}: ${JSON.stringify(a)} instead of ${JSON.stringify(b)}`); };
const ok = (v, what) => { if (!v) throw new Error(what); };
const file = name => readFileSync(`${root}/resources/xel_casino/${name}`, 'utf8');

// ---------------------------------------------------------------- the odds, without a server

if (process.env.LUAU) await test('what comes back is what is stated, over millions of rounds', () => {
  const dir = mkdtempSync(join(tmpdir(), 'casino-'));
  writeFileSync(join(dir, 'odds.luau'), file('config.luau') + file('games.luau') + readFileSync(`${root}/tests/casino_odds.luau`, 'utf8'));
  const r = spawnSync(process.env.LUAU, ['--codegen', '-O2', join(dir, 'odds.luau')], { encoding: 'utf8' });
  rmSync(dir, { recursive: true, force: true });
  console.log(r.stdout.trim().replace(/^/gm, '      '));
  ok(r.status === 0 && /all as stated/.test(r.stdout), r.stdout + r.stderr);
});

// ---------------------------------------------------------------- the server

const settings = t => t + `
Config.roulette.seconds, Config.roulette.spin, Config.roulette.pause = 2, 0.6, 0.4
Config.blackjack.seconds, Config.blackjack.turn, Config.blackjack.pause = 1, 3, 0.4
Config.slots.spin, Config.wheel.spin, Config.dailyLoss = 0.2, 0.3, 0
Config.company.patience = 4
`;
const s = await boot({
  ours: ['xel_core', 'xel_casino'],
  settings: { xel_casino: settings },
  config: 'Config.start.money = { cash = 20000, bank = 600000, dirty = 0 }',
  probe: `go("t_place", function(w) return XEL.addPlace({ type = w[1], name = w[2], x = tonumber(w[3]), y = tonumber(w[4]), z = 10 }) ~= nil end)
go("t_chips", function(w) return XEL.getPlayer(tonumber(w[1])):addItem("casinochip", tonumber(w[2])) end)
go("t_less", function(w) return XEL.getPlayer(tonumber(w[1])):removeItem("casinochip", tonumber(w[2])) end)
go("t_fund", function(w) return XEL.society.add(w[1], tonumber(w[2])) end)
`,
});
const chips = p => p.data.items?.casinochip ?? 0;
const place = (type, name, x, y = 0) => s.run(`t_place ${type} ${name} ${x} ${y}`, /t_place: true/);
const pages = (p, from = 0) => p.events.slice(from).filter(e => e.name === 'xel_casino:page').map(e => e.args[0]);
const state = p => pages(p).filter(m => m?.state).at(-1)?.state;
const list = v => (Array.isArray(v) ? v : []);
const told = (p, from) => until(`${p.name} to be told something`, () => pages(p, from).find(m => m?.told)?.told);
const open = async (p, type, x, y = 0) => {
  p.emit('xel_casino:ready'); p.move([x, y, 10]); await sleep(300);
  const from = p.events.length;
  await usePlace(p, type);
  const m = await until(`${p.name} to see ${type}`, () => pages(p, from).find(a => a?.open));
  p.table = m.open.id;
  await until('its state', () => pages(p, from).find(a => a?.state));
  return m.open;
};
const act = (p, what, a, b) => p.emit('xel_casino:do', p.table, what, a ?? null, b ?? null);
const phase = (p, name, ms = 8000) => until(`${p.name} to see ${name}`, () => state(p)?.phase === name && state(p), ms);
// A round of the roulette to its end; what the table said of it.
const round = async (p, ms) => {
  const n = state(p).round;
  const done = await until('the result', () => pages(p).findLast(m => m?.state?.round === n && m.state.phase === 'paid')?.state, ms);
  await until('the next round', () => state(p).round > n);
  await sleep(250);
  return done;
};

for (const [type, x] of [['casino_cage', 0], ['casino_roulette', 100], ['casino_blackjack', 200], ['casino_slots', 300], ['casino_wheel', 400]]) await place(type, 'main', x);
const ann = await play(s, 'ann', [0, 0, 10]), bob = await play(s, 'bob', [1, 0, 10]);

await test('the cage: chips for money and back, to the dollar', async () => {
  const o = await open(ann, 'casino_cage', 0);
  ok(o.words.buy && o.title, 'no words');
  act(ann, 'buy', 12000, 'cash');
  await until('12,000 chips', () => chips(ann) === 12000 && ann.data.money.cash === 8000);
  await sleep(200);
  act(ann, 'cash', 2000, 'bank');
  await until('2,000 back', () => chips(ann) === 10000 && ann.data.money.bank === 602000);
});

await test('the cage: wrong amounts, more than one has, the same chips six times', async () => {
  for (const [what, n, account] of [['buy', -5, 'cash'], ['buy', 0, 'cash'], ['buy', 1.5, 'cash'], ['buy', 'x', 'cash'], ['buy', 1e9, 'cash'], ['buy', 100000, 'cash'], ['buy', 5, 'dirty'], ['buy', 5, 'chips'], ['cash', -100, 'cash'], ['cash', 10001, 'cash'], ['cash', 5, 'held']]) {
    const from = ann.events.length;
    act(ann, what, n, account);
    await told(ann, from); await sleep(90);
  }
  same([chips(ann), ann.data.money.cash, ann.data.money.bank, ann.data.money.dirty], [10000, 8000, 602000, 0], 'after the wrong ones');
  await sleep(1000);
  for (let i = 0; i < 6; i++) act(ann, 'cash', 10000, 'cash');
  await until('the money', () => chips(ann) === 0 && ann.data.money.cash === 18000);
  await sleep(600);
  same([chips(ann), ann.data.money.cash], [0, 18000], 'after six at once');
  act(ann, 'buy', 10000, 'cash');
  await until('chips again', () => chips(ann) === 10000);
});

await test('roulette: both see the same bets, and each is paid what the number says', async () => {
  await s.run(`t_chips ${bob.id} 1000`, /t_chips: true/);
  await open(ann, 'casino_roulette', 100); await open(bob, 'casino_roulette', 101);
  act(ann, 'bets', { red: 100, n17: 10 }, 1); act(bob, 'bets', { black: 100, n0: 5, c17: 20 }, 1);
  const seen = await until('both bets', () => list(state(ann)?.bets).length === 2 && list(state(bob)?.bets).length === 2 && state(bob));
  same(seen.bets.map(b => b.total).sort(), [110, 125], 'bets');
  same([chips(ann), chips(bob)], [9890, 875], 'chips on the table are out of the pockets');
  if ('number' in state(ann)) throw new Error('the number is known while bets are open');
  const n = (await round(ann)).number;
  const RED = [1, 3, 5, 7, 9, 12, 14, 16, 18, 19, 21, 23, 25, 27, 30, 32, 34, 36];
  const a = (RED.includes(n) ? 200 : 0) + (n === 17 ? 360 : 0);
  const b = (n && !RED.includes(n) ? 200 : 0) + (n === 0 ? 180 : 0) + ([17, 18, 20, 21].includes(n) ? 180 : 0);
  await until(`the chips for ${n}`, () => chips(ann) === 9890 + a && chips(bob) === 875 + b);
  await s.run(`t_less ${bob.id} ${chips(bob)}`, /t_less: true/); await s.run(`t_chips ${bob.id} 1000`, /t_chips: true/);
});

await test('roulette: undo gives back; bets that make no sense change nothing', async () => {
  const before = chips(ann);
  act(ann, 'bets', { n5: 50, red: 50 }, 2); await until('out', () => chips(ann) === before - 100);
  act(ann, 'bets', { n5: 50 }, 3); await until('half of it', () => chips(ann) === before - 50);
  act(ann, 'bets', {}, 4); await until('all of it', () => chips(ann) === before);
  for (const bets of [{ n37: 10 }, { red: -10 }, { red: 2 }, { red: 5.5 }, { red: 'x' }, { red: 1001 }, { red: 600, black: 600 }, 'red', 7, { red: 1e300 }]) {
    const from = ann.events.length;
    act(ann, 'bets', bets, 5);
    await told(ann, from); await sleep(100);
  }
  await sleep(300);
  same([chips(ann), list(state(ann).bets).length], [before, 0], 'after them');
});

await test('roulette: after the close nothing more goes on or comes off', async () => {
  act(bob, 'bets', { red: 100 }, 6); await until('out', () => chips(bob) === 900);
  act(bob, 'ready');
  await phase(bob, 'spin');
  const from = bob.events.length, end = round(bob);
  act(bob, 'bets', {}, 7); act(bob, 'bets', { red: 500 }, 8);
  ok(/No more bets/.test(await told(bob, from)), 'not told');
  await end;
  ok([900, 1100].includes(chips(bob)), 'chips ' + chips(bob));
});

await test('roulette: who leaves before the close has it back, who leaves after it is paid all the same', async () => {
  const before = chips(bob);
  act(bob, 'bets', { red: 100 }, 9); await until('out', () => chips(bob) === before - 100);
  act(bob, 'leave'); await until('back', () => chips(bob) === before);
  await open(bob, 'casino_roulette', 101);
  act(bob, 'bets', { red: 100 }, 10); act(bob, 'leave'); // while it is on its way
  await sleep(700); same(chips(bob), before, 'left at once');
  await open(bob, 'casino_roulette', 101);
  act(bob, 'bets', { red: 100, black: 100 }, 11); await until('out', () => chips(bob) === before - 200);
  bob.move([160, 0, 10]); await until('walked away', () => chips(bob) === before);
  await open(bob, 'casino_roulette', 101);
  act(bob, 'bets', { low: 100, high: 100 }, 12); await until('out', () => chips(bob) === before - 200);
  const end = round(ann);
  act(bob, 'ready'); await phase(bob, 'spin'); act(bob, 'leave');
  const n = (await end).number; await sleep(400);
  same(chips(bob), n === 0 ? before - 200 : before, 'after ' + n);
});

await test('roulette: gone from the server in the middle, and back: nothing is lost', async () => {
  const cat = await play(s, 'cat', [100, 0, 10]);
  await s.run(`t_chips ${cat.id} 500`, /t_chips: true/);
  await open(cat, 'casino_roulette', 100);
  act(cat, 'bets', { red: 200 }, 1); await until('out', () => chips(cat) === 300);
  await cat.leave(); await sleep(800);
  const back = await s.join('cat2', [100, 0, 10], 'cat'); await back.hello(); if (!back.data) await back.select();
  await until('all 500', () => chips(back) === 500);
  await back.leave();
  act(ann, 'leave');
});

const total = cards => { let n = 0, ace = false; for (const c of cards) { const r = (c - 1) % 13 + 1; n += Math.min(r, 10); ace ||= r === 1; } return ace && n <= 11 ? n + 10 : n; };
const turn = p => until(`${p.name}'s turn or the end`, () => { const t = state(p); return (t?.phase === 'turn' && t.moves || t?.phase === 'paid') && t; }, 12000);

await test('blackjack: the dealer\'s second card is told to nobody, hands are paid right', async () => {
  await open(ann, 'casino_blackjack', 200); await open(bob, 'casino_blackjack', 201);
  act(ann, 'sit', 2); act(bob, 'sit', 4); await until('seated', () => state(ann)?.seat === 2 && state(bob)?.seat === 4);
  for (let i = 0; i < 6; i++) {
    const before = chips(ann), from = ann.events.length;
    act(ann, 'bet', 100); await until('out', () => chips(ann) === before - 100);
    act(ann, 'ready');
    let staked = 100, end;
    for (;;) {
      const t = await turn(ann);
      if (t.phase === 'paid') { end = t; break; }
      ok(t.dealer[1] === 0, 'the hidden card came: ' + t.dealer);
      const hand = t.seats[1].hands[t.turn.hand - 1];
      ok(!list(t.seats[3].hands).length, 'bob has cards without a bet');
      act(bob, 'stand', t.step); act(bob, 'hit', t.step); // not his hand
      if (t.moves.split && staked < 200) { act(ann, 'split', t.step); staked += hand.bet; }
      else if (t.moves.double && hand.sum >= 9 && hand.sum <= 11) { act(ann, 'double', t.step); staked += hand.bet; }
      else act(ann, hand.sum < 17 ? 'hit' : 'stand', t.step);
      await until('the next step', () => state(ann).step !== t.step, 6000);
    }
    let expected = 0;
    const dealer = total(end.dealer), bank21 = dealer === 21 && end.dealer.length === 2;
    for (const h of end.seats[1].hands) {
      const n = total(h.cards), black = n === 21 && h.cards.length === 2 && end.seats[1].hands.length === 1;
      expected += black ? (bank21 ? h.bet : h.bet * 2.5) : n > 21 || bank21 ? 0 : dealer > 21 || n > dealer ? h.bet * 2 : n === dealer ? h.bet : 0;
    }
    ok(pages(ann, from).every(m => !m?.state || ['paid', 'dealer', 'open'].includes(m.state.phase) || !list(m.state.dealer)[1]), 'the second card was shown too early');
    await until(`${before - staked + expected} chips, not ${chips(ann)}`, () => chips(ann) === before - staked + expected);
    await phase(ann, 'open'); await sleep(250);
  }
});

await test('blackjack: bets out of bounds, a taken seat, moves twice or late', async () => {
  const before = chips(ann);
  for (const n of [-10, 5, 501, 10.5, 'x', 1e12]) { const from = ann.events.length; act(ann, 'bet', n); await told(ann, from); }
  act(bob, 'sit', 2); act(bob, 'sit', 9); act(bob, 'sit', 'x'); await sleep(200);
  same([chips(ann), state(bob).seat], [before, 4], 'after them');
  await sleep(1000);
  // No answer: they stand by themselves. Moves with an old step are for nothing.
  act(ann, 'bet', 50); await until('out', () => chips(ann) === before - 50);
  const t = await turn(ann);
  if (t.phase === 'turn') {
    for (let i = 0; i < 4; i++) act(ann, 'hit', t.step - 1);
    await sleep(300);
    if (state(ann).phase === 'turn') same(state(ann).seats[1].hands[0].cards.length, 2, 'cards');
  }
  await phase(ann, 'paid', 15000); await phase(ann, 'open');
});

await test('blackjack: gone in the middle of a hand: it stands, and is paid', async () => {
  for (let i = 0; i < 3; i++) {
    const before = chips(bob);
    act(bob, 'bet', 100); await until('out', () => chips(bob) === before - 100);
    act(bob, 'ready');
    const t = await turn(bob);
    act(bob, 'leave');
    const end = await phase(ann, 'paid', 12000), h = end.seats[3].hands[0];
    const back = { win: 200, push: 100, blackjack: 250, lose: 0, bust: 0 }[h.result];
    await until(`${back} back`, () => chips(bob) === before - 100 + back);
    if (t.phase === 'turn') same(h.cards.length, 2, 'cards');
    await phase(ann, 'open');
    same(Boolean(state(ann).seats[3]), false, 'the seat is free');
    await open(bob, 'casino_blackjack', 201); act(bob, 'sit', 4); await until('seated', () => state(bob)?.seat === 4);
  }
  act(bob, 'leave'); act(ann, 'leave');
});

await test('slots: the line pays what the table says; one person at a time; a flood of presses is one turn', async () => {
  const o = await open(ann, 'casino_slots', 300);
  bob.move([301, 0, 10]); await sleep(300);
  const from = bob.events.length;
  await usePlace(bob, 'casino_slots'); await bob.told(/Someone is playing/, from);
  for (const n of [7, -5, 0, 1000, '5', null]) { const f = ann.events.length; act(ann, 'spin', n); await told(ann, f); }
  await sleep(1000);
  for (let i = 0; i < 12; i++) {
    const before = chips(ann), r = state(ann).round;
    act(ann, 'spin', 10);
    if (i === 3) for (let k = 0; k < 8; k++) act(ann, 'spin', 100);
    const t = await until('it to stop', () => { const x = state(ann); return x.round > r && x.phase === 'open' && x; });
    const line = t.stops.map((n, k) => o.setup.reels[k][n - 1]);
    const hit = o.setup.pays.find(p => [0, 1, 2].every(k => p[k] === 'any' || p[k] === line[k]));
    same(t.win, hit ? hit[3] * 10 : 0, line.join());
    await until('the chips', () => chips(ann) === before - 10 + t.win);
    await sleep(i === 3 ? 1100 : 150);
  }
  act(ann, 'leave');
});

await test('the wheel: once a day, for what it shows', async () => {
  const o = await open(bob, 'casino_wheel', 400);
  const worth = () => [chips(bob), bob.data.money.cash, JSON.stringify(bob.data.items)];
  const before = worth();
  act(bob, 'spin'); act(bob, 'spin');
  const t = await phase(bob, 'paid'); await sleep(400);
  const part = o.setup.parts[t.part - 1], after = worth();
  if (part.give === 'chips') same(after[0] - before[0], Number(part.label.replace(',', '')), part.label);
  else if (part.give === 'money') same(after[1] - before[1], Number(part.label.replace(/[$,]/g, '')), part.label);
  else if (part.give === 'item') ok(after[2] !== before[2], part.label);
  else same(after, before, 'nothing');
  await phase(bob, 'open', 7000);
  const from = bob.events.length;
  act(bob, 'spin'); ok(/turn today/.test(await told(bob, from)), 'again');
  await sleep(300); same(worth(), after, 'the second time');
  act(bob, 'leave');
});

await test('a casino is bought once; the house then wins and loses with its account, never below zero', async () => {
  await open(ann, 'casino_cage', 0); await open(bob, 'casino_cage', 1);
  ok(state(ann).sale, 'not for sale');
  const money = p => p.data.money.bank, before = [money(ann), money(bob)];
  act(ann, 'own'); act(bob, 'own');
  await until('an owner', () => [ann, bob].some(p => p.data.job.name === 'events'));
  await sleep(700);
  const owner = [ann, bob].filter(p => p.data.job.name === 'events');
  same(owner.length, 1, 'owners');
  same(before[0] + before[1] - money(ann) - money(bob), 500000, 'paid');
  same(owner[0].data.job.grade.isBoss, true, 'boss');
  const player = owner[0] === ann ? bob : ann;
  s.owner = owner[0]; s.guest = player;
  await s.run(`t_chips ${player.id} 5000`, /t_chips: true/);
  await s.run('t_fund events 300', /t_fund: true/);
  await open(player, 'casino_roulette', 100);
  const fund = async () => Number((await s.run('t_money events', /t_money: (-?\d+)/))[1]);
  let account = 300, debt = 0;
  for (let i = 0; i < 8; i++) {
    const had = chips(player);
    act(player, 'bets', { d1: 200, d2: 200 }, 20 + i); await until('out', () => chips(player) === had - 400);
    const end = round(player);
    act(player, 'ready'); await end; await sleep(200);
    const net = had - chips(player);
    if (net > 0) { const p = Math.min(debt, net); debt -= p; account += net - p; } else { const p = Math.min(account, -net); account -= p; debt += -net - p; }
    same(await fund(), account, `the account after ${net}`);
  }
  act(player, 'leave');
});

await test('a croupier on duty runs the table, cannot bet there, and has a part', async () => {
  const { owner, guest } = s;
  await s.run(`t_duty ${owner.id}`, /t_duty/); await sleep(200);
  await open(owner, 'casino_roulette', 100); await open(guest, 'casino_roulette', 101);
  ok(state(owner).mayRun && !state(guest).mayRun, 'who may run it');
  act(guest, 'run'); await sleep(200); ok(!state(guest).croupier, 'anyone can');
  act(owner, 'run'); await until('a croupier', () => state(guest).croupier === owner.data.fullname);
  await s.run('t_fund events 5000', /t_fund: true/);
  const from = owner.events.length;
  act(owner, 'bets', { red: 5 }, 1); await told(owner, from);
  const bank = owner.data.money.bank;
  act(guest, 'bets', { red: 500, black: 500 }, 1); await until('seen', () => list(state(owner).bets).length === 1);
  act(guest, 'go'); act(guest, 'ready'); await sleep(700);
  same(state(guest).phase, 'open', 'only the croupier spins');
  const end = round(guest);
  act(owner, 'go'); await end; await sleep(300);
  same(owner.data.money.bank - bank, 6, 'a quarter of 1/37 of 1000');
  act(owner, 'leave'); act(guest, 'leave');
});

await test('a flood, rubbish, and a table one isn\'t at', async () => {
  const before = [chips(ann), ann.data.money.cash];
  for (let i = 0; i < 60; i++) act(ann, 'buy', 100, 'cash');
  await sleep(3500);
  await open(ann, 'casino_slots', 300);
  const here = ann.table;
  ann.table = '2'; act(ann, 'bets', { red: 100 }, 1); ann.table = here;
  for (const x of [[null], [{}], ['spin', {}], ['__index'], ['act', 1], ['view'], ['x'.repeat(5000)]]) act(ann, ...x);
  await sleep(1200);
  same([chips(ann), ann.data.money.cash], before, 'after it');
  act(ann, 'leave');
});

await test('a limit of loss for each day', async () => {
  await s.change('xel_casino', t => t + '\nConfig.dailyLoss = 300\n');
  const dan = await play(s, 'dan', [100, 0, 10]);
  await s.run(`t_chips ${dan.id} 5000`, /t_chips: true/);
  await open(dan, 'casino_roulette', 100);
  act(dan, 'bets', { red: 300 }, 1); await until('out', () => chips(dan) === 4700);
  const from = dan.events.length;
  act(dan, 'bets', { red: 305 }, 2); ok(/Enough for today/.test(await told(dan, from)), 'more than the limit');
  same(chips(dan), 4700, 'chips');
  act(dan, 'bets', {}, 3); await until('back', () => chips(dan) === 5000);
  await dan.leave();
});

await test('the resource restarts with bets on the table: they come back', async () => {
  await s.change('xel_casino', t => t + '\nConfig.dailyLoss = 0\n');
  const { guest } = s, before = chips(guest);
  await open(guest, 'casino_roulette', 101);
  act(guest, 'bets', { red: 100, n7: 50 }, 1); await until('out', () => chips(guest) === before - 150);
  await s.run('restart xel_casino'); await sleep(1500);
  await until('back', () => chips(guest) === before);
  ok(guest.notices().some(t => /back in your pockets: 150/.test(t)), 'not told');
});

await test('not a word of complaint', async () => { if (s.errors().length) throw new Error(s.errors().join('\n      ')); });

await test('a server killed at any moment: chips in the pockets and on the table are all there', async () => {
  for (let i = 0; i < 10; i++) {
    const name = 'ev' + 'abcdefghij'[i];
    const eve = await play(s, name, [100, 0, 10]);
    await s.run(`t_chips ${eve.id} 1000`, /t_chips: true/);
    await open(eve, 'casino_roulette', 100);
    for (let k = 0; k < 5; k++) { act(eve, 'bets', k % 2 ? { n0: 10 } : { even: 100 + i, odd: 100 + i, n0: 10 }, k); await sleep(7 * i + 3); }
    await s.crash(); await s.start(); await s.line(/XEL .* ready/); await sleep(800);
    const again = await s.join(name, [100, 0, 10]); await again.hello(); if (!again.data) await again.select();
    await sleep(500);
    same(chips(again), 1000, `killed the ${i + 1}th time`);
    await again.leave();
  }
});
await s.remove();
finish();
