/* XEL framework (https://github.com/xel-framework/xel). Copyright (c) the XEL authors. LGPL-3.0-or-later: see LICENSE. */
// Writes resources/xel_clothing/clothes.luau from a list of names, one to a line:
//   node tools/clothes.mjs names.txt
// A name is garment_s01_<type>_<mr1|fr1>_<style>_<colour>. Its hash is the game's own for it (joaat).
import { readFileSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

// Where each type is worn. What isn't here is left out: underwear, armour, nails, piercings, diving gear.
const SLOTS = {
  top: ['tshirtcrewneck', 'tshirtcrop', 'tshirthenley', 'tshirtpolo', 'tshirtraglan', 'tshirtsports', 'tanktopcasual',
    'tanktopcropped', 'tanktopsports', 'shirtcasual', 'shirtcrop', 'shirtcuban', 'shirtdress', 'sweatshirtcrewneck',
    'sweatshirtvneck', 'sweatshirtzipneck', 'hoodiepullover', 'hoodiezip'],
  jacket: ['jacketbaseball', 'jacketbiker', 'jacketblazer', 'jacketblouson', 'jacketbomber', 'jacketcardigan', 'jacketchore',
    'jacketdenim', 'jacketfield', 'jacketfur', 'jacketharrington', 'jacketracer', 'jacketshacket', 'jacketsuit', 'jackettrack', 'giletcasual'],
  whole: ['dresscocktail', 'dressmini', 'dresssun', 'dresstunic', 'dressjumpsuit', 'fullbodyromper', 'fullbodyboilersuit'],
  legs: ['pantsjeans', 'pantscargo', 'pantschinos', 'pantsdress', 'pantsleggings', 'pantstrack', 'pantswork', 'shortscargo',
    'shortscasual', 'shortschinos', 'shortsjeans', 'shortssports', 'shortstrack', 'shortswork', 'shortsboard', 'shortsswim', 'skirtpencil', 'skirttube'],
  shoes: ['shoessneakers', 'shoescanvas', 'shoesbrogues', 'shoesloafers', 'shoesmoccasin', 'shoesoxford', 'shoesmonk', 'shoescourts',
    'shoessandals', 'shoesflipflops', 'shoesclogs', 'bootsankle', 'bootscasual', 'bootscombat', 'bootscowboy', 'bootshiking',
    'bootskneehigh', 'bootslogger', 'bootswork'],
  hat: ['hatcapcasual', 'hatbeanie', 'hatbucket', 'hatcowboy', 'hatfedora', 'hatsun', 'hatvisor', 'hatcaparmy', 'bandanaheadband', 'bandanapirate', 'helmetmotor', 'helmetcycle'],
  eyes: ['shadesaviators', 'shadesbutterfly', 'shadescateye', 'shadesnovelty', 'shadesrectangle', 'shadesround', 'shadessports',
    'shadessquare', 'shadeswrap', 'specsrectangle', 'specssquare', 'specssafety'],
  face: ['wrapbandana', 'wrapbalaclava', 'wrapneckgaiter', 'masksnovelty', 'maskssurgical', 'masksrespirator'],
  wrist: ['watchcasual', 'watchdress', 'watchsports', 'watchblancgiroux', 'watchcrowex', 'watchnovak', 'braceletbangle', 'braceletbeaded', 'braceletchain', 'braceletwoven'],
  neck: ['necklacechain', 'necklacependant', 'necklacebead', 'necklacebeaded'],
};
const ORDER = ['top', 'jacket', 'whole', 'legs', 'shoes', 'hat', 'eyes', 'face', 'wrist', 'neck'];

function joaat(text) {
  let h = 0;
  for (const c of Buffer.from(text)) { h = (h + c) >>> 0; h = (h + (h << 10)) >>> 0; h = (h ^ (h >>> 6)) >>> 0; }
  h = (h + (h << 3)) >>> 0; h = (h ^ (h >>> 11)) >>> 0;
  return ((h + (h << 15)) >>> 0).toString(16).padStart(8, '0');
}

const names = [...new Set(readFileSync(process.argv[2], 'utf8').match(/garment_s01_[a-z]+_[mf]r1_[a-z0-9_]+/g))].sort();
const found = { m: {}, f: {} };
let kept = 0;
for (const name of names) {
  const [, type, sex, style] = name.match(/^garment_s01_([a-z]+)_([mf])r1_([a-z0-9]+)/);
  const slot = ORDER.find(s => SLOTS[s].includes(type));
  if (!slot) continue;
  (((found[sex][slot] ??= {})[type] ??= {})[style] ??= []).push(joaat(name));
  kept++;
}
let out = `-- XEL framework (https://github.com/xel-framework/xel). Copyright (c) the XEL authors. LGPL-3.0-or-later: see LICENSE.
-- What can be worn, by sex and by where it is worn: {type, then for each style its colours}.
-- Written by tools/clothes.mjs: change that, not this. The names behind the hashes come from
-- the community hash database of NotHGM (MIT licence), checked there against real saves.

Clothes = {
`;
for (const sex of ['m', 'f']) {
  out += `\t${sex} = {\n`;
  for (const slot of ORDER) {
    if (!found[sex][slot]) continue;
    out += `\t\t${slot} = {\n`;
    for (const type of SLOTS[slot]) {
      const styles = found[sex][slot][type];
      if (styles) out += `\t\t\t{ "${type}",\n${Object.keys(styles).sort().map(s => `\t\t\t\t"${styles[s].join(' ')}",\n`).join('')}\t\t\t},\n`;
    }
    out += '\t\t},\n';
  }
  out += '\t},\n';
}
out += '}\n';
writeFileSync(join(dirname(fileURLToPath(import.meta.url)), '../resources/xel_clothing/clothes.luau'), out);
console.log(`${kept} of ${names.length} written`);
