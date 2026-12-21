/* XEL framework (https://github.com/xel-framework/xel). Copyright (c) the XEL authors. LGPL-3.0-or-later: see LICENSE. */
// Writes the tables of names in the documentation from the config: vehicles and people.
//   node tools/names.mjs           writes them
//   node tools/names.mjs --check   only says whether they are up to date
import { readFileSync, writeFileSync } from 'node:fs';

const at = path => new URL(`../${path}`, import.meta.url);
const read = path => readFileSync(at(path), 'utf8').replaceAll('\r\n', '\n');
const mark = '<!-- Below: written by tools/names.mjs -->\n';

// A comment in the config begins a group; each line after it is a row.
function table(config, head, row) {
  let out = '';
  for (const line of read(`resources/xel_core/config/${config}`).split('\n')) {
    const kind = line.match(/^\t-- (.+)$/);
    if (kind) out += `\n### ${kind[1]}\n\n${head}\n`;
    else out += row(line) ?? '';
  }
  return out;
}
const PAGES = {
  'docs/xel_core/configuration/vehicles.md': table('vehicles.luau', '| Name | What it is | Hash |\n|---|---|---|', line => {
    const m = line.match(/^\t(?:\["([^"]+)"\]|(\w+)) = \{ model = "(\w+)", label = "([^"]+)" \}/);
    return m && `| \`${m[1] ?? m[2]}\` | ${m[4]} | \`${m[3]}\` |\n`;
  }),
  'docs/xel_core/configuration/peds.md': table('peds.luau', '| Name | Hash |\n|---|---|', line => {
    const m = line.match(/^\t(?:\["([^"]+)"\]|(\w+)) = "(\w+)",(?: -- (.+))?/);
    return m && `| \`${m[1] ?? m[2]}\`${m[4] ? ` ${m[4]}` : ''} | \`${m[3]}\` |\n`;
  }),
};

let late = false;
for (const [page, rows] of Object.entries(PAGES)) {
  const before = read(page);
  if (!before.includes(mark)) throw new Error(`${page} has lost its mark`);
  const after = before.slice(0, before.indexOf(mark) + mark.length) + rows;
  if (before === after) continue;
  late = true;
  if (process.argv.includes('--check')) console.error(`${page} is out of date: node tools/names.mjs`);
  else { writeFileSync(at(page), after); console.log(`${page} written`); }
}
if (!late) console.log('the tables of names are up to date');
else if (process.argv.includes('--check')) process.exit(1);
