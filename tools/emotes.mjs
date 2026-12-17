// Writes the list of gestures of docs/addons/xel_emotes-list.md from resources/xel_emotes. `--check`: only says if it is old.
import { readFileSync, writeFileSync, existsSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = join(dirname(fileURLToPath(import.meta.url)), '..');
const read = f => readFileSync(join(root, f), 'utf8').replaceAll('\r\n', '\n');
const source = read('resources/xel_emotes/emotes.luau'), config = read('resources/xel_emotes/config.luau');

const emotes = [...source.matchAll(/^\t\{ "([^"]+)", "([^"]+)", "[^"]+", "([^"]*)"(?:, "([mf])")? \},$/gm)]
  .map(([, name, group, words, sex]) => ({ name, group, words, sex }));
const part = (text, lang) => new RegExp(`^\\t${lang} = \\{\\n([\\s\\S]*?)^\\t\\},`, 'm').exec(text)[1];
const pairs = text => Object.fromEntries([...text.matchAll(/^\t+\[?"?([\w@]+)"?\]? = "((?:[^"\\]|\\.)*)",$/gm)].map(([, k, v]) => [k, v.replace(/\\(.)/g, '$1')]));
const words = source.slice(source.indexOf('EmoteWords'));
const dictionary = { en: pairs(part(words, 'en')), fr: pairs(part(words, 'fr')) };
const texts = { en: pairs(part(config, 'en')), fr: pairs(part(config, 'fr')) };

// As label() of server.luau makes it.
const label = (e, lang) => {
  const list = e.words.split(/\s+/).filter(Boolean).map(w => dictionary[lang][w] ?? dictionary.en[w] ?? w);
  const s = list.length ? list.join(', ') : texts[lang].plain;
  return s[0].toUpperCase() + s.slice(1);
};

const groups = [...new Set(emotes.map(e => e.group))];
const anchor = g => texts.en[g].toLowerCase().replace(/[^a-z0-9]+/g, '-');
const file = 'docs/addons/xel_emotes-list.md';
const page = `# The ${emotes.length} gestures

Every gesture of [\`xel_emotes\`](xel_emotes.md), by the groups of its menu. Type the command in the chat, or pick the label in
\`/emotes\`. Walking ends one, and so does \`/e stop\`.

The game has some of them for men or for women only: **M** or **F**. Everyone can play them all.

| Group | In French | How many |
|---|---|---|
${groups.map(g => `| [${texts.en[g]}](#${anchor(g)}) | ${texts.fr[g]} | ${emotes.filter(e => e.group === g).length} |`).join('\n')}
${groups.map(g => `
## ${texts.en[g]}

| Command | In the menu | In French | |
|---|---|---|---|
${emotes.filter(e => e.group === g).map(e => `| \`/e ${e.name}\` | ${label(e, 'en')} | ${label(e, 'fr')} | ${e.sex ? e.sex.toUpperCase() : ''} |`).join('\n')}
`).join('')}
<!-- Made by tools/emotes.mjs: change resources/xel_emotes/emotes.luau, then run it. -->
`;
const total = (source.slice(0, source.indexOf('EmoteWords')).match(/^\t\{ "/gm) || []).length;
if (total !== emotes.length) { console.error(`${total} rows in emotes.luau, ${emotes.length} understood`); process.exit(1); }
if (process.argv.includes('--check')) {
  const same = existsSync(join(root, file)) && read(file) === page;
  console.log(same ? 'the list of gestures is up to date' : 'the list of gestures is old\nRun: node tools/emotes.mjs');
  process.exit(same ? 0 : 1);
}
writeFileSync(join(root, file), page);
console.log(`${emotes.length} gestures written to ${file}`);
