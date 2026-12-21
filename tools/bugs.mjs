/* XEL framework (https://github.com/xel-framework/xel). Copyright (c) the XEL authors. LGPL-3.0-or-later: see LICENSE. */
// Reads the list of xel_bug, for whoever mends the scripts.
//   node tools/bugs.mjs <store.json>              what is open, the errors most people had first
//   node tools/bugs.mjs <store.json> --all        the closed ones too
//   node tools/bugs.mjs <store.json> B12          one of them in full, ready to paste into an issue
// The file is data/xel_bug/store.json (or resources/xel_bug/store.json) of the server.
import { readFileSync } from 'node:fs';

const args = process.argv.slice(2), file = args.find(a => !a.startsWith('--') && !/^[BE]\d+$/i.test(a)), id = args.find(a => /^[BE]\d+$/i.test(a))?.toUpperCase();
if (!file) { console.error('Which file? node tools/bugs.mjs <store.json> [B12] [--all]'); process.exit(2); }
const raw = JSON.parse(readFileSync(file, 'utf8')), { reports = {}, errors = {} } = raw.bugs ?? raw;
// An empty list of Luau comes as {}.
const list = v => Array.isArray(v) ? v : [];
const when = t => t ? new Date(t * 1000).toISOString().slice(0, 16).replace('T', ' ') : '?';
const line = e => `${e.id}  ${e.count}x, ${list(e.players).length} players  [${e.resource} ${e.version ?? ''}, ${e.side}]${e.back ? ' BACK' : ''}${e.closed ? ' closed' : ''}  ${e.text}`;

if (id) {
  const r = reports[id], e = errors[id];
  if (!r && !e) { console.error(`No ${id} in this file.`); process.exit(1); }
  if (e) {
    console.log(`## ${e.text}\n\n- Script: ${e.resource}, XEL ${e.version ?? '?'}, ${e.side === 'game' ? "in a player's game" : 'on the server'}\n- ${e.count} times, ${list(e.players).length} players\n- First: ${when(e.at)}, last: ${when(e.last)} (UTC)${e.back ? '\n- It had been closed, and came back' : ''}`);
    const with_it = Object.values(reports).filter(x => list(x.errors).includes(id)).map(x => `${x.id} (${x.text.slice(0, 80)})`);
    if (with_it.length) console.log(`- Reports with it: ${with_it.join(', ')}`);
  } else {
    const p = r.position;
    console.log(`## ${r.text.slice(0, 80)}\n\n${r.text}\n\n- ${r.id}, ${when(r.at)} UTC, XEL ${r.version ?? '?'}, ${Math.round(r.up / 60)} min after the start\n- About: ${r.kind}; again: ${r.again ?? '?'}\n- Place: ${p ? `${p.x}, ${p.y}, ${p.z}` : '?'}, world ${r.zone ?? '?'}, ${r.near ?? '?'} players near\n- Job: ${r.job ?? '?'}, cash ${r.money?.cash ?? '?'}, bank ${r.money?.bank ?? '?'}${r.vehicle ? `\n- In a vehicle: ${r.vehicle.model}${r.vehicle.driver ? ', driving' : ''}` : ''}`);
    if (list(r.commands).length) console.log(`\nJust before:\n${list(r.commands).map(c => '- ' + c).join('\n')}`);
    if (list(r.errors).length) console.log(`\nErrors of their game:\n${list(r.errors).map(x => '- ' + (errors[x] ? line(errors[x]) : x)).join('\n')}`);
  }
  process.exit(0);
}
const shown = all => Object.values(all).filter(x => args.includes('--all') || !x.closed);
const R = shown(reports).sort((a, b) => b.at - a.at), E = shown(errors).sort((a, b) => list(b.players).length - list(a.players).length || b.count - a.count);
console.log(`${R.length} reports`);
for (const r of R) console.log(`${r.id}  ${when(r.at)}  [${r.kind}]${r.closed ? ' closed' : ''}${list(r.errors).length ? ` (${list(r.errors).join(', ')})` : ''}  ${r.text.slice(0, 140)}`);
console.log(`\n${E.length} errors`);
for (const e of E) console.log(line(e).slice(0, 220));
