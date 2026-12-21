/* XEL framework (https://github.com/xel-framework/xel). Copyright (c) the XEL authors. LGPL-3.0-or-later: see LICENSE. */
// Puts XEL in a FasterMP server's folder, or updates it there.
//   node tools/install.mjs <server folder> [--keep-stock] [--template]
//
// - Files you changed are never written over: the new version is put beside yours
//   as `<file>.new`, and the list is printed at the end.
// - The platform's own resources that fight with a roleplay server (save, car, peds),
//   and its chat, which xel_chat replaces, are switched off (`autostart = false`),
//   unless you say --keep-stock.
// - --template also copies xel_template, the example for script authors.
import { createHash } from 'node:crypto';
import { cpSync, existsSync, lstatSync, mkdirSync, readFileSync, readdirSync, statSync, symlinkSync, writeFileSync } from 'node:fs';
import { dirname, join, relative, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = join(dirname(fileURLToPath(import.meta.url)), '..');
const args = process.argv.slice(2);
const folder = args.find(a => !a.startsWith('--'));
const stop = text => { console.error(text); process.exit(1); };
if (!folder) stop('Say where your server is: node tools/install.mjs C:\\my-server');
const server = resolve(folder);
const target = join(server, 'resources');
if (!existsSync(target)) stop(`No resources folder in ${server}. Run \`sixm-server init\` there first, or give the folder that has server.toml.`);

const STOCK_OFF = {
  save: 'it puts players and their looks back itself, against XEL',
  car: '/car gives anyone a free car',
  peds: 'F3 gives anyone cars and looks',
  chat: 'xel_chat takes its place',
};

const hash = data => createHash('sha256').update(data).digest('hex');
// A text file is the same file with Windows or Unix line ends.
const print = file => { const d = readFileSync(file); return hash(d.includes(0) ? d : d.toString('utf8').replace(/\r\n/g, '\n')); };
const walk = dir => readdirSync(dir).flatMap(n => { const p = join(dir, n); return statSync(p).isDirectory() ? walk(p) : [p]; });

const recordFile = join(server, 'xel-installed.json');
const record = existsSync(recordFile) ? JSON.parse(readFileSync(recordFile, 'utf8')) : { files: {} };
const version = readFileSync(join(root, 'resources/xel_core/resource.toml'), 'utf8').match(/version = "([^"]+)"/)[1];
const names = readdirSync(join(root, 'resources')).filter(n => n.startsWith('xel_') && (n !== 'xel_template' || args.includes('--template')));

let added = 0, updated = 0;
const kept = [], files = {};
for (const name of names) {
  for (const from of walk(join(root, 'resources', name))) {
    const key = relative(join(root, 'resources'), from).replaceAll('\\', '/');
    const to = join(target, key);
    const ours = print(from);
    files[key] = ours;
    if (!existsSync(to)) {
      mkdirSync(dirname(to), { recursive: true });
      cpSync(from, to);
      added++;
      continue;
    }
    const there = print(to);
    if (there === ours) continue;
    if (record.files[key] && there === record.files[key]) {
      cpSync(from, to);
      updated++;
    } else if (record.files[key] === ours) {
      continue; // yours, and nothing new from us
    } else {
      cpSync(from, to + '.new');
      kept.push(key);
    }
  }
}
writeFileSync(recordFile, JSON.stringify({ version, files }, null, 1) + '\n');

// The small resources that bring what lies on the ground to the games are folders of xel_ground, which writes in them. The
// server looks for resources beside it, so each has a link there.
const slots = join(target, 'xel_ground/slots');
for (const n of existsSync(slots) ? readdirSync(slots) : []) {
  const link = join(target, `xel_ground_${n}`);
  try {
    if (!lstatSync(link, { throwIfNoEntry: false })) symlinkSync(resolve(slots, n), link, 'junction');
  } catch (e) {
    console.log(`No link ${link} (${e.code}): what is dropped has no object on the ground.`);
  }
}

const off = [];
if (!args.includes('--keep-stock')) {
  for (const name of Object.keys(STOCK_OFF)) {
    const file = join(target, name, 'resource.toml');
    if (!existsSync(file)) continue;
    const text = readFileSync(file, 'utf8');
    if (/^\s*autostart\s*=\s*false/m.test(text)) continue;
    // Before any [table]: a key after one would belong to it.
    const line = 'autostart = false # switched off by XEL\n';
    const bare = text.replace(/^\s*autostart\s*=.*\r?\n?/m, '');
    const at = bare.search(/^\s*\[/m);
    writeFileSync(file, at < 0 ? bare.replace(/\n?$/, '\n') + line : bare.slice(0, at) + line + bare.slice(at));
    off.push(name);
  }
}

console.log(`XEL ${version} in ${target}: ${added} files added, ${updated} updated.`);
for (const name of off) console.log(`Switched off ${name}: ${STOCK_OFF[name]}.`);
if (!existsSync(join(target, 'weapons'))) console.log('The `weapons` resource of the platform is missing: weapon items won\'t work without it.');
if (kept.length) {
  console.log('\nYou changed these, so yours stay. Compare each with the .new file beside it:');
  for (const key of kept) console.log('  ' + key);
}
const way = join(target, 'waypoint/server.luau');
if (existsSync(way) && /travel="all"|player="all"/.test(readFileSync(way, 'utf8'))) {
  console.log('\nThe platform\'s `waypoint` resource lets EVERY player teleport with /tp. For roleplay, open');
  console.log('resources/waypoint/server.luau and set: local access = {travel="admin", share="off", player="admin"}');
}
console.log('\nNow start the server. If it is running, type in its console: refresh, then');
for (const name of off) console.log('  stop ' + name);
console.log('  ' + names.map(n => 'ensure ' + n).join('\n  '));
console.log('To load a new version of one that runs: restart xel_core (in the server\'s own window, not in the game).');
