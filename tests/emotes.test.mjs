/* XEL framework (https://github.com/xel-framework/xel). Copyright (c) the XEL authors. LGPL-3.0-or-later: see LICENSE. */
// The list of gestures of xel_emotes: every row is well formed, there once, and has its words in both languages.
// `node tests/emotes.test.mjs`
import { readFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const folder = join(dirname(fileURLToPath(import.meta.url)), '..', 'resources/xel_emotes');
const read = f => readFileSync(join(folder, f), 'utf8').replaceAll('\r\n', '\n');
const source = read('emotes.luau'), config = read('config.luau');
const start = source.indexOf('Emotes = {\n') + 'Emotes = {\n'.length;
const lines = source.slice(start, source.indexOf('\n}\n', start)).split('\n');

let passed = 0, failed = 0;
function test(name, wrong) {
  if (wrong.length) { failed++; console.log(`FAIL ${name}\n  ${wrong.slice(0, 10).join('\n  ')}${wrong.length > 10 ? `\n  and ${wrong.length - 10} more` : ''}`); } else { passed++; console.log(`ok   ${name}`); }
}
const twice = list => list.filter((x, i) => list.indexOf(x) !== i);

const ROW = /^\t\{ "([a-z0-9_]+)", "([a-z]+(?:\/[a-z]+)?)", "([^"\s]+)", "([a-z0-9_ ]*)"(?:, "([mf]?)")?(?:, ([1-9]\d?))? \},$/;
const rows = lines.map(l => ROW.exec(l)).filter(Boolean).map(([, name, group, place, words, sex, seconds]) => ({ name, group, place, words: words.split(' ').filter(Boolean), sex, seconds }));
test('every row is well formed', lines.filter(l => !ROW.test(l)));
test('every name is there once', twice(rows.map(r => r.name)));
test('every clip is there once', twice(rows.map(r => r.place)));
test('no name is also a word of the command', rows.filter(r => r.name === 'stop').map(r => r.name));

// What server.luau makes of a place: names the platform takes (printable, 1 to 200 characters).
const clip = (place, s) => {
  const i = place.indexOf(':');
  const [d, c] = i < 0 ? [`ambient@scenarios@${place}@{sex}_a@average@base`, 'base'] : [place.slice(0, i).replace(/^~/, 'ambient@scenarios@'), place.slice(i + 1)];
  return [d, c].map(x => x.replaceAll('{sex}', s === 'f' ? 'female' : 'male').replaceAll('{s}', s));
};
test('every place makes a dictionary and a clip', rows.filter(r => ['m', 'f'].some(s => clip(r.place, s).some(x => !/^[a-z0-9_@+-]{1,200}$/.test(x)))).map(r => `${r.name}: ${r.place}`));
test('nothing sexual, no weapon in use', rows.filter(r => /sexy|twerk|strip|lewd|makeitrain|butt_|bikini|jerk|jack_?off|kiss|@pee(@|:|$)|aiming|combat/.test(r.place)).map(r => r.name));

const block = (text, lang) => new RegExp(`^\\t${lang} = \\{\\n([\\s\\S]*?)^\\t\\},`, 'm').exec(text)[1];
const dictionary = source.slice(source.indexOf('EmoteWords = {'));
for (const lang of ['en', 'fr']) {
  const keys = [...block(dictionary, lang).matchAll(/^\t\t(\w+) = "[^"]+",$/gm)].map(m => m[1]), known = new Set(keys);
  test(`every word is in ${lang}`, [...new Set(rows.flatMap(r => r.words))].filter(w => !known.has(w)));
  test(`no word is twice in ${lang}`, twice(keys));
  const texts = new Set([...block(config, lang).matchAll(/^\t\t\t\[?"?([a-z/]+)"?\]? = "[^"]+",$/gm)].map(m => m[1]));
  test(`every group and part has a name in ${lang}`, [...new Set(rows.flatMap(r => [r.group.split('/')[0], r.group]))].filter(g => !texts.has(g)));
}
const ORDER = read('server.luau').match(/^local ORDER = \{([\s\S]*?)\}/m)[1];
test('every group is in the menu', [...new Set(rows.map(r => r.group.split('/')[0]))].filter(g => !ORDER.includes(`"${g}"`)));

// Players know the names: the 337 of the first version keep meaning the same clips. Add to the list, never take away.
const FIRST = JSON.parse(readFileSync(join(dirname(fileURLToPath(import.meta.url)), 'emotes_first.json'), 'utf8'));
const now = new Map(rows.map(r => [r.name, `${r.place}${r.sex ? ` ${r.sex}` : ''}`]));
test('the first 337 are still the same', Object.entries(FIRST).filter(([name, place]) => now.get(name) !== place).map(([name]) => name));

console.log(`\n${passed} passed, ${failed} failed (${rows.length} gestures)`);
process.exit(failed ? 1 : 0);
