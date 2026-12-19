# xel_shops

Shops that sell items, and dealerships that sell vehicles.

## Places

Stand there and type `/place add shop harbour`, or list them in `xel_core/config/places.luau`.
Settings are given with the number it answers: `/place set <number> stock hardware`.

| Type | Settings | What it does |
|---|---|---|
| `shop` | `stock`: a list of `Config.stock` (`general`, `hardware`, `clinic`, `guns`). Without it: `general` | Sells items, for cash or by bank |
| `dealership` | `category`: sell only that category of `vehicles.luau`. `garage`: the garage its vehicles are stored in. Both optional | Sells vehicles |

A bought vehicle is stored in the garage the place names, else in the nearest `garage` of `xel_garage`
without a `job`; the buyer is told which. With `dealership.handOver` it also stands at the dealership,
ready to go. With no garage on the map, nothing is sold.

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
