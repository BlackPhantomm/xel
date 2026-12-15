// Writes the table of vehicles in docs/xel_core/configuration/vehicles.md from config/vehicles.luau.
//   node tools/names.mjs           writes it
//   node tools/names.mjs --check   only says whether it is up to date
import { readFileSync, writeFileSync } from 'node:fs';

const at = path => new URL(`../${path}`, import.meta.url);
const read = path => readFileSync(at(path), 'utf8').replaceAll('\r\n', '\n');
const page = 'docs/xel_core/configuration/vehicles.md', mark = '<!-- Below: written by tools/names.mjs -->\n';

let table = '';
for (const line of read('resources/xel_core/config/vehicles.luau').split('\n')) {
  const kind = line.match(/^\t-- (.+)$/);
  const one = line.match(/^\t(?:\["([^"]+)"\]|(\w+)) = \{ model = "(\w+)", label = "([^"]+)" \}/);
  if (kind) table += `\n### ${kind[1]}\n\n| Name | What it is | Hash |\n|---|---|---|\n`;
  if (one) table += `| \`${one[1] ?? one[2]}\` | ${one[4]} | \`${one[3]}\` |\n`;
}
const before = read(page);
const after = before.slice(0, before.indexOf(mark) + mark.length) + table;
if (!before.includes(mark)) throw new Error(`${page} has lost its mark`);
if (before === after) console.log('the table of vehicles is up to date');
else if (process.argv.includes('--check')) { console.error('the table of vehicles is out of date: node tools/names.mjs'); process.exit(1); }
else { writeFileSync(at(page), after); console.log('table of vehicles written'); }
