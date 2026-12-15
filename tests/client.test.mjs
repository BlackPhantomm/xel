// The core's client scripts, run by the plain Luau program with a stand-in for the
// game: what they show, send and survive. `LUAU=path/to/luau node tests/client.test.mjs`
import { readFileSync, writeFileSync, mkdtempSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';
import { spawnSync } from 'node:child_process';

const root = join(dirname(fileURLToPath(import.meta.url)), '..');
const luau = process.env.LUAU;
if (!luau) { console.error('Set LUAU to the luau program (github.com/luau-lang/luau/releases).'); process.exit(2); }
const core = join(root, 'resources/xel_core');
const manifest = readFileSync(join(core, 'resource.toml'), 'utf8');
const scripts = manifest.match(/client_scripts = \[([^\]]*)\]/)[1].match(/"[^"]+"/g).map(s => s.slice(1, -1));
// Each file is a function of its own: their locals stay apart, their globals don't.
const load = scripts.map(f => `do local run = function(...)\n${readFileSync(join(core, f), 'utf8')}\nend run() end`).join('\n');
const dir = mkdtempSync(join(tmpdir(), 'xelclient-'));
let bad = 0;
for (const [head, cases] of [['', 'client_cases.luau'], ['NO_PAGE = true', 'client_text_cases.luau']]) {
  const file = join(dir, cases);
  writeFileSync(file, [head, readFileSync(join(root, 'tests/client_host.luau'), 'utf8'), 'function LOAD()', load, 'end', readFileSync(join(root, 'tests', cases), 'utf8')].join('\n'));
  const r = spawnSync(luau, [file], { encoding: 'utf8' });
  process.stdout.write(r.stdout);
  process.stderr.write(r.stderr);
  if (r.status || !/ 0 failed/.test(r.stdout)) bad++;
}
rmSync(dir, { recursive: true, force: true });
process.exit(bad ? 1 : 0);
