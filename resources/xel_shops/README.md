# xel_shops

Shops that sell items, and dealerships that sell vehicles.

## Places

Stand there and type `/place add shop harbour`, or list them in `xel_core/config/places.luau`.
Settings are given with the number it answers: `/place set <number> stock hardware`.

| Type | Settings | What it does |
|---|---|---|
| `shop` | `stock`: a list of `Config.stock` (`general`, `hardware`, `clinic`, `guns`). Without it: `general` | Sells items, for cash or by bank |
| `dealership` | `category`: sell only that category of `vehicles.luau`. `garage`: where vehicles are delivered. Both optional | Sells vehicles |

A bought vehicle waits at the garage the place names, else at the nearest `dealerdelivery`, else at
the nearest `garage` (both from `xel_garage`). With none on the map, nothing is sold.

## Settings

`config.luau`:

| Setting | Meaning |
|---|---|
| `locale` | `"en"` or `"fr"`, or a table you add to `Config.text` |
| `stock` | What each kind of shop sells, and for how much |
| `accounts` | `"cash"`, `"bank"` |
| `maxCount` | Most of one item per purchase; `max` on an item overrides it |
| `dealership.share`, `dealership.society` | Percent of each vehicle paid to that job's shared account. 0 turns it off |

`vehicles.luau`: the vehicles, by category, with their price. The models come from
[Kerosene](https://github.com/ACDevkit/Kerosene)'s list (MIT licence).

## Licences

An item with `licence = "weapon"` is sold only to a character whose metadata has
`licences = { weapon = true }`. The police give and take licences with `/licence` (`xel_jobs`). Another
script can do it with `player:setMeta("licences", {...})`.

No commands.
