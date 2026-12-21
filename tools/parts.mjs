/* XEL framework (https://github.com/xel-framework/xel). Copyright (c) the XEL authors. LGPL-3.0-or-later: see LICENSE. */
// Writes resources/xel_mechanic/parts.luau from a list of the game's names, one to a line:
//   node tools/parts.mjs names.txt
// A part's number is the game's own for its name (joaat): vehiclemod_comet7_bonnet_01 is the part comet7_bonnet_01. The kit of a
// model is <model>_base_spec. The names come from the community hash database of NotHGM (MIT licence).
import { readFileSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

function joaat(text) {
  let h = 0;
  for (const c of Buffer.from(text)) { h = (h + c) >>> 0; h = (h + (h << 10)) >>> 0; h = (h ^ (h >>> 6)) >>> 0; }
  h = (h + (h << 3)) >>> 0; h = (h ^ (h >>> 11)) >>> 0;
  return ((h + (h << 15)) >>> 0).toString(16);
}
const names = [...new Set(readFileSync(process.argv[2], 'utf8').split(/\s+/).filter(Boolean))].sort();
const parts = names.filter(n => n.startsWith('vehiclemod_')).map(n => n.slice(11));
const models = names.filter(n => n.endsWith('_base_spec')).map(n => n.slice(0, -10)).sort((a, b) => b.length - a.length);

// Which line of the sheet a part of a model belongs to: the first that fits. What fits none is left out: what breaks off in a
// crash, what only motorbikes have (their parts can't be read), loads, the signs of companies.
const LINES = [
  ['', /^(dmg|brand|cargo|pv|remove|bodywork|probuild|stickers|frame|nplate|.*derby|livery_badpaint|livery_.*mudclub|.*_light_)/],
  ['livery2', /^liver(y)?_lyr2/], ['livery', /^livery_/],
  ['bonnet', /^bonnet_/], ['bumperFront', /^bumf_/], ['bumperRear', /^bumr_/], ['splitter', /^splitter_/], ['skirts', /^(skirt|sidestep)/],
  ['diffuser', /^diffuser_/], ['exhaust', /^exhaust_(?!vfx)/], ['spoiler', /^spoiler_/], ['roof', /^roof_/], ['intakes', /^(intakes|induction)_/],
  ['bullbar', /^bullbar_/], ['skidplate', /^skidplate_/], ['towing', /^tow(bar|ing)_/], ['truckbed', /^tb_acc/], ['cage', /^int_cage/], ['mirrors', /^mirrors_/],
];
// Liveries that are a company's sign, known by the game's number for their first letters (a length, then the number), so
// that the sheet leaves them out like the others above without naming the places of the game here.
const SIGNS = [[15, '5a1abbc4']];
const isSign = rest => SIGNS.some(([length, hash]) => rest.length >= length && joaat(rest.slice(0, length)) === hash);
const STYLE = { histr: 'street', offr: 'offroad', retro: 'retro', mu: 'muscle', hr: 'hotrod', hrmu: 'hotrod', lr: 'lowrider', race: 'race', highend: 'highend', hiend: 'highend', street: 'street', donk: 'donk', lrdonk: 'donk', muhr: 'hotrod' };
const styleOf = name => { for (const t of name.split('_')) { const k = STYLE[t.replace(/\d+$/, '')]; if (k) return k; } return 'plain'; };
const add = (to, line, tag, name) => ((to[line] ??= {})[tag] ??= []).push(joaat(name));

const byModel = {};
for (const p of parts) {
  const model = models.find(m => p.startsWith(m + '_'));
  if (!model) continue;
  const rest = p.slice(model.length + 1), line = isSign(rest) ? '' : LINES.find(([, re]) => re.test(rest))?.[0];
  if (line) add(byModel[model] ??= {}, line, styleOf(rest), p);
}

// What fits any car.
const common = {};
const each = (re, fn) => { for (const p of parts) { const m = p.match(re); if (m) fn(p, m); } };
const RIMS = { uni_steel: 'steel', industrial: 'truck', serv911: 'truck' };
each(/^rim_(?:uni_\d+_(\w+?)|(uni_steel|[a-z]+(?:911)?))_\d+$/, (p, m) => { const t = m[1] ?? RIMS[m[2]] ?? m[2]; if (!/quad|motor|spare|misc|bicycle|aero/.test(t)) add(common, 'rims', t, p); });
for (const n of names) {
  const t = n.match(/^tyre_(drag|drift|lowpro|lowrider|monster|mud|muscle|offroad|race|rally|track|vintage|car)_\d+$/);
  if (t) add(common, 'tyres', 'plain', n);
  if (/^caliper_\dpot_\d+$/.test(n)) add(common, 'calipers', 'plain', n);
}
each(/^brakedisc_(?!drum)/, p => add(common, 'discs', 'plain', p));
each(/^cmn_sidewall_sticker_(car|offroad|large|whiteline|redline)/, p => add(common, 'sidewall', 'plain', p));
each(/^cmm_livery_(?!x|bad|a_|brand)([a-z]+)/, (p, m) => add(common, 'livery', { hunt: 'hunter', geometric: 'abstract', offroad: 'graphic', street: 'graphic', smokeflames: 'hotrod', dollabling: 'graphic', wrap: 'graphic' }[m[1]] ?? (/vinyl$/.test(m[1]) ? 'graphic' : m[1]), p));
each(/^cmn_stwheel_/, p => add(common, 'wheel', styleOf(p), p));
each(/^cmn_seats_/, p => add(common, 'seats', styleOf(p), p));
each(/^cmn_int_shifter_head_/, p => add(common, 'shifter', 'plain', p));
each(/^cmn_lights_roof_/, p => add(common, 'roofLights', p.includes('lightbar') ? 'bars' : 'spots', p));

// What parts can be made of: names only, the colours are in colours.luau.
const made = {};
each(/^cmn_respray_(ext_bonnet|ext_bumper_f|ext_bumper_r|ext_mirrors|ext_trim1|ext_spoiler_body|ext_bedliner|eng_exh_tips|brake_caliper)_(.+)$/, (p, m) => { if (!/trn|hardtop|clear_coat/.test(m[2])) (made[m[1]] ??= []).push(m[2]); });
const wraps = {};
each(/^cmm_livery_x_lyr1_fill_(gloss|matte|met|chrome|flip)_(.+)$/, (p, m) => (wraps[m[1]] ??= []).push(m[2]));
const colours = [];
each(/^cmn_respray_ext_roof_colour_([a-z_]+)$/, (p, m) => colours.push(m[1]));
const told = new Set([...readFileSync(join(dirname(fileURLToPath(import.meta.url)), '../resources/xel_mechanic/colours.luau'), 'utf8').matchAll(/\{ "(\w+)",/g)].map(m => m[1]));
for (const c of [...colours, ...Object.values(made).flat()]) if (!told.has(c)) console.log(`colours.luau has no "${c}"`);

const groups = (line, indent) => Object.entries(line).sort((a, b) => (a[0] === 'plain' ? -1 : b[0] === 'plain' ? 1 : 0)).map(([tag, list]) => `${indent}{ "${tag}", "${list.join(' ')}" },\n`).join('');
const lines = (all, indent) => Object.entries(all).map(([line, l]) => {
  const g = Object.entries(l);
  return g.length === 1 ? `${indent}${line} = { { "${g[0][0]}", "${g[0][1].join(' ')}" } },\n` : `${indent}${line} = {\n${groups(l, indent + '\t')}${indent}},\n`;
}).join('');
const words = all => Object.entries(all).map(([k, l]) => `\t${k} = "${l.join(' ')}",\n`).join('');
let count = 0;
for (const m of Object.values(byModel)) for (const l of Object.values(m)) for (const g of Object.values(l)) count += g.length;
const out = `-- XEL framework (https://github.com/xel-framework/xel). Copyright (c) the XEL authors. LGPL-3.0-or-later: see LICENSE.
-- The parts of the game, by model and by line of the job sheet: a style, then the number of each part.
-- Written by tools/parts.mjs: change that, not this. The names behind the numbers come from the community hash database of NotHGM
-- (MIT licence). ${Object.keys(byModel).length} models, ${count} parts of their own.

-- Fits any car, as far as it has the place for it.
Common = {
${lines(common, '\t')}}

-- What those parts can be made of, by the game's name: how each is drawn is in colours.luau.
Made = {
${words(made)}}

-- Wraps over the paint: a finish, then its colours.
Wraps = {
${words(wraps)}}

-- The kit of a model -> its own parts.
Models = {
${Object.keys(byModel).sort().map(m => `\t["${joaat(m + '_base_spec')}"] = { -- ${m}\n${lines(byModel[m], '\t\t')}\t},\n`).join('')}}
`;
writeFileSync(join(dirname(fileURLToPath(import.meta.url)), '../resources/xel_mechanic/parts.luau'), out);
console.log(`${Object.keys(byModel).length} models, ${count} parts; for any car: ${Object.entries(common).map(([k, l]) => `${k} ${Object.values(l).flat().length}`).join(', ')}; ${(out.length / 1024).toFixed(0)} KB`);
