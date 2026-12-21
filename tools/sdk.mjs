/* XEL framework (https://github.com/xel-framework/xel). Copyright (c) the XEL authors. LGPL-3.0-or-later: see LICENSE. */
// Brings every copy of the SDK up to date with the core's.
//   node tools/sdk.mjs            updates resources/*/xel.luau
//   node tools/sdk.mjs --check    only says which are old (exit code 1)
//   node tools/sdk.mjs <folder>   does it in another folder of resources (your server's)
import { readFileSync, writeFileSync, readdirSync, existsSync } from 'node:fs';
import { join, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = join(dirname(fileURLToPath(import.meta.url)), '..');
const args = process.argv.slice(2);
const check = args.includes('--check');
const folder = args.find(a => !a.startsWith('--')) || join(root, 'resources');
const sdk = readFileSync(join(root, 'resources/xel_core/sdk/xel.luau'), 'utf8');

let old = 0;
for (const name of readdirSync(folder)) {
  const copy = join(folder, name, 'xel.luau');
  if (!existsSync(copy) || readFileSync(copy, 'utf8') === sdk) continue;
  old++;
  if (!check) writeFileSync(copy, sdk);
  console.log(`${name}: ${check ? 'old copy' : 'updated'}`);
}
console.log(old ? (check ? 'Run: node tools/sdk.mjs' : `${old} updated`) : 'every copy is up to date');
process.exit(check && old ? 1 : 0);
