// `--check`: the list of blips is sound, and the ones our scripts use are in it. `--write`: writes the copy of the names the server checks.
// The list (docs/.vitepress/theme/blips.json) and its picture (docs/public/blips.webp) are made from photographs of the game's map.
import { readFileSync, readdirSync, statSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = join(dirname(fileURLToPath(import.meta.url)), '..');
const { groups, blips } = JSON.parse(readFileSync(join(root, 'docs/.vitepress/theme/blips.json'), 'utf8'));
const wrong = [];
const names = new Set(blips.map(b => b[0]));
if (names.size !== blips.length) wrong.push('a blip is there twice');
for (const [name, group] of blips) {
  if (!/^(blip_[a-z0-9_]+|0x[0-9A-F]{8})$/.test(name)) wrong.push(`${name} isn't a name`);
  if (!groups[group]) wrong.push(`${name}: no such family`);
}
// The client knows what has no pin by the beginning of its name: it must be right for every name.
const code = readFileSync(join(root, 'resources/xel_core/client/places.luau'), 'utf8');
const starts = [...code.slice(code.indexOf('NO_PIN = {')).split('}')[0].matchAll(/"(\w+)"/g)].map(m => `blip_${m[1]}`);
const after = new Set([...code.slice(code.indexOf('PIN_AFTER_ALL = {')).split('}')[0].matchAll(/(\w+) = true/g)].map(m => `blip_${m[1]}`));
for (const [name, , pin] of blips) {
  if (name.startsWith('blip_') && pin && !after.has(name) && starts.some(s => name.startsWith(s))) wrong.push(`${name} has a pin, but NO_PIN in xel_core/client/places.luau says it hasn't`);
}
const black = blips.filter(([name, , pin]) => name.startsWith('blip_') && !pin && !starts.some(s => name.startsWith(s))).map(b => b[0]);
const walk = dir => readdirSync(dir).flatMap(f => { const p = join(dir, f); return statSync(p).isDirectory() ? walk(p) : p.endsWith('.luau') ? [p] : []; });
for (const file of walk(join(root, 'resources'))) {
  for (const [, name] of readFileSync(file, 'utf8').matchAll(/icon\s*=\s*"(blip_\w+)"/g)) {
    if (!names.has(name)) wrong.push(`${file.slice(root.length + 1)}: ${name} isn't in the list`);
  }
}
// The server checks a name an admin types in /place against this copy of the names.
const listFile = join(root, 'resources/xel_core/server/blips.luau');
const named = blips.map(b => b[0]).filter(n => n.startsWith('blip_')).map(n => n.slice(5));
let lines = [], line = '';
for (const n of named) { if ((line + ' ' + n).length > 110) { lines.push(line.trim()); line = ''; } line += ' ' + n; }
lines.push(line.trim());
const listText = `-- Every named blip of docs/.vitepress/theme/blips.json, for /place to check a name an admin types.
-- Written by \`node tools/blips.mjs --write\`: don't change it by hand.
Core.blips = {}
for name in ([[
${lines.join('\n')}
]]):gmatch("%S+") do
	Core.blips["blip_" .. name] = true
end
`;
let current = '';
try { current = readFileSync(listFile, 'utf8').replaceAll('\r\n', '\n'); } catch {}
if (process.argv.includes('--write')) writeFileSync(listFile, listText);
else if (current !== listText) wrong.push('resources/xel_core/server/blips.luau is out of date: node tools/blips.mjs --write');
if (process.argv.includes('--black')) console.log(`stay black: ${black.join(' ')}`);
console.log(wrong.length ? wrong.join('\n') : `${blips.length} blips, ${blips.filter(b => b[0].startsWith('blip_')).length} with their name`);
process.exit(wrong.length ? 1 : 0);
