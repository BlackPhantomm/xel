// `--check`: the list of blips is sound, and the ones our scripts use are in it.
// The list (docs/.vitepress/theme/blips.json) and its picture (docs/public/blips.webp) are made from photographs of the game's map.
import { readFileSync, readdirSync, statSync } from 'node:fs';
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
const walk = dir => readdirSync(dir).flatMap(f => { const p = join(dir, f); return statSync(p).isDirectory() ? walk(p) : p.endsWith('.luau') ? [p] : []; });
for (const file of walk(join(root, 'resources'))) {
  for (const [, name] of readFileSync(file, 'utf8').matchAll(/icon\s*=\s*"(blip_\w+)"/g)) {
    if (!names.has(name)) wrong.push(`${file.slice(root.length + 1)}: ${name} isn't in the list`);
  }
}
console.log(wrong.length ? wrong.join('\n') : `${blips.length} blips, ${blips.filter(b => b[0].startsWith('blip_')).length} with their name`);
process.exit(wrong.length ? 1 : 0);
