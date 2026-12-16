// The client scripts of the core and of the chat, run by the plain Luau program with a stand-in for the
// game: what they show, send and survive. `LUAU=path/to/luau node tests/client.test.mjs`
import { readFileSync, writeFileSync, mkdtempSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';
import { spawnSync } from 'node:child_process';

const root = join(dirname(fileURLToPath(import.meta.url)), '..');
const luau = process.env.LUAU;
if (!luau) { console.error('Set LUAU to the luau program (github.com/luau-lang/luau/releases).'); process.exit(2); }
// Each file is a function of its own: their locals stay apart, their globals don't.
function load(resource, only) {
  const folder = join(root, 'resources', resource);
  const manifest = readFileSync(join(folder, 'resource.toml'), 'utf8');
  const scripts = only ?? manifest.match(/client_scripts = \[([^\]]*)\]/)[1].match(/"[^"]+"/g).map(s => s.slice(1, -1));
  return scripts.map(f => `do local run = function(...)\n${readFileSync(join(folder, f), 'utf8')}\nend run() end`).join('\n');
}
const dir = mkdtempSync(join(tmpdir(), 'xelclient-'));
let bad = 0;
for (const [head, cases, resource, only] of [
  ['', 'client_cases.luau', 'xel_core'], ['NO_PAGE = true', 'client_text_cases.luau', 'xel_core'],
  ['', 'chat_cases.luau', 'xel_chat'], ['', 'character_cases.luau', 'xel_character', ['looks.luau', 'sheets.luau', 'pieces.luau']],
]) {
  const file = join(dir, cases);
  writeFileSync(file, [head, readFileSync(join(root, 'tests/client_host.luau'), 'utf8'), `resource = ${JSON.stringify(resource)}`, 'function LOAD()', load(resource, only), 'end', readFileSync(join(root, 'tests', cases), 'utf8')].join('\n'));
  const r = spawnSync(luau, [file], { encoding: 'utf8' });
  process.stdout.write(r.stdout);
  process.stderr.write(r.stderr);
  if (r.status || !/ 0 failed/.test(r.stdout)) bad++;
}
rmSync(dir, { recursive: true, force: true });
process.exit(bad ? 1 : 0);
