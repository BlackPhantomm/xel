// Writes docs/xel_core/map-icons.md from tools/map-icons.json and the pictures of docs/images/map-icons.
// `colours`: "game" when the pictures show the game's own places, "ours" when they show icons a script put there.
// `--check`: only says if the page is old. An icon without its picture gets an empty frame until
// docs/images/map-icons/<name>.webp (or 0x<hash>.webp) is there: 64 x 64, a few kilobytes at most.
import { existsSync, readFileSync, readdirSync, statSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = join(dirname(fileURLToPath(import.meta.url)), '..');
const read = f => readFileSync(join(root, f), 'utf8').replaceAll('\r\n', '\n');
const { colours, groups, styles, icons } = JSON.parse(read('tools/map-icons.json'));
const folder = 'docs/images/map-icons';

// The game finds a name by this hash of it (joaat).
const hash = text => {
  let h = 0;
  for (const c of text) { h = (h + c.charCodeAt(0)) | 0; h = (h + (h << 10)) | 0; h ^= h >>> 6; }
  h = (h + (h << 3)) | 0; h ^= h >>> 11;
  return ((h + (h << 15)) >>> 0).toString(16).toUpperCase().padStart(8, '0');
};
const id = i => i.name ?? `0x${i.hash}`;
const wrong = [];
for (const i of icons) {
  if (i.name && hash(i.name) !== i.hash) wrong.push(`${i.name} is ${hash(i.name)}, not ${i.hash}`);
  if (!groups[i.group]) wrong.push(`${id(i)}: no group "${i.group}"`);
  if (icons.filter(o => o.hash === i.hash).length > 1) wrong.push(`${i.hash} is there twice`);
}
for (const f of readdirSync(join(root, folder))) {
  if (f === 'none.svg') continue;
  if (!icons.some(i => `${id(i)}.webp` === f)) wrong.push(`${folder}/${f}: no such icon in tools/map-icons.json`);
  if (statSync(join(root, folder, f)).size > 8192) wrong.push(`${folder}/${f} is over 8 KB`);
}
if (wrong.length) { console.error(wrong.join('\n')); process.exit(1); }

const pictured = i => existsSync(join(root, folder, `${id(i)}.webp`));
const picture = i => `<img src="../images/map-icons/${pictured(i) ? `${id(i)}.webp` : 'none.svg'}" width="40" height="40" loading="lazy" alt="${pictured(i) ? i.what || id(i) : 'No picture yet'}">`;
const far = { picture: 'Picture', square: 'Small square' };
const seen = i => far[i.far ?? styles[i.style]] ?? '?';
const table = list => `| | Name | What it marks | The game's own, zoomed out |
|---|---|---|---|
${list.map(i => `| ${picture(i)} | \`${id(i)}\` | ${i.what || 'Not known'} | ${seen(i)} |`).join('\n')}`;

const missing = icons.filter(i => !pictured(i)).length;
const file = 'docs/xel_core/map-icons.md';
const page = `# Map icons

The game's own icons, by the names it knows them by. Give one to a kind of place in a script, or to a single place:

\`\`\`lua
XEL.registerPlaceType("tattoos", {
	label = "Tattoo shop",
	prompt = "Get a tattoo",
	icon = "blip_store_tattoo",
}, function(player, place)
	player:notify(place.label)
end)
\`\`\`

\`\`\`text
/place set 12 icon blip_store_gun
\`\`\`

::: warning Not on build 192
Scripts choose icons since build 193 of FasterMP. Before that, places are plain points.
:::

The ${icons.length} icons below were read off the game's own map. The game has more: they are added as they are found.${missing ? `
An empty frame means that the picture hasn't been taken yet.` : ''}
${Object.entries(groups).filter(([g]) => icons.some(i => i.group === g)).map(([g, title]) => `
## ${title}

${table(icons.filter(i => i.group === g))}
`).join('')}
${colours === 'game' ? `The colours are those of the game's own places. On yours the background is white, and an icon without a background, such as
the cash machine, is black.` : 'The pictures are as your places look. The colours of the game\'s own places vary.'}

Where the name isn't known, give what is in the table instead: \`0x\` and the hash. In the last column, \`?\` means that nobody
has looked yet.

## Zooming out

On the big map, some icons are still pictures when you zoom out, and others shrink to a small square until you zoom in.
It isn't the icon that decides. Each mark has a **style** too, which gives its colour and what it becomes from afar:

| Style | Zoomed out | The game uses it for |
|---|---|---|
| \`blip_style_store_priority\` | Picture | Barbers, clothes, tattoos, electronics |
| \`blip_style_store\` | Small square | Bars, petrol stations |
| \`blip_style_store_robbable\` | Small square | Food, convenience stores |
| \`blip_style_activity\` | Small square | Races |

FasterMP puts every icon of a script on \`blip_style_store\`. So **all of your places are small squares zoomed out**, whatever
their icon, and a script can't choose another style today.

## Find more

1. In the game, open the console (\`F9\`) near an icon and type \`blipstyle list 40\`: the game's blips around you, the
   nearest first, each with its \`style\` and its \`sprite\`, the icon.
2. To see what a name or a hash looks like, type a style, \`:\` and the icon, for instance
   \`blipstyle blip_style_store:blip_store_gun\`: it puts one on the map ahead of you. Try \`blip_style_store_priority\` to
   compare them zoomed out. \`blipstyle clear\` removes them.

[Tell us](https://github.com/xel-framework/xel/issues) what you find, and it goes in the table.

<!-- Made by tools/map-icons.mjs: change tools/map-icons.json or the pictures, then run it. -->
`;
if (process.argv.includes('--check')) {
  const same = existsSync(join(root, file)) && read(file) === page;
  console.log(same ? 'the page of map icons is up to date' : 'the page of map icons is old\nRun: node tools/map-icons.mjs');
  process.exit(same ? 0 : 1);
}
writeFileSync(join(root, file), page);
console.log(`${icons.length} icons written to ${file}: ${icons.filter(i => i.name).length} named, ${icons.length - missing} with a picture`);
