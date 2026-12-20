# xel_grow

Cannabis that players grow themselves. They plant a seed in a pot where they stand, water it and feed it, and watch it
grow through its stages. Then they harvest it, dry the buds on a table of their own, and sell the weed. Plants and tables
are real objects in the world, everyone sees them, and they are saved. A plant grows on the server's clock, also while
nobody is near it.

Other players can harvest someone else's ripe plant. The police seize plants and tables.

## Setting it up

1. Start `xel_grow` after `xel_core`.
2. Put a supplier where players buy what they need: `/place add grow_supplier garden`.
3. Put a buyer somewhere quieter: `/place add grow_buyer docks`. It has no icon on the map: players learn where it is.

## What players do

| Step | How |
|---|---|
| Buy | At the supplier: seeds, pots, water jugs, fertiliser, a drying table |
| Plant | Use a seed from the pockets, with a pot in them. It goes in front of them. A short bar, then it is there |
| Look after it | At the plant, the key. Its menu says how far it has grown, its water, its feed and its health. **Water it** uses a jug, **Feed it** fertiliser |
| Harvest | Ripe, it says **Harvest the plant**. Buds come out, with a purity |
| Dry | Use the drying table from the pockets: it goes down in front of them. At it, **Lay out** buds; some minutes later, **Take** the weed. The weed has the purity of the buds |
| Sell | At the buyer: each stack, or everything. The price goes with the purity |

`/grow` lists their plants and tables, with how each is doing and how far it is.

### How a plant grows

| | |
|---|---|
| Water | Goes down by the hour. Without it, the plant doesn't grow, and loses health. With it, it heals |
| Feed | Goes down by the hour too. With it, the plant grows faster and the harvest is better |
| Health | At 0, the plant dies. Anyone may clear a dead plant |
| Ripe | It waits for the harvest some hours, then withers |
| Stages | Its model changes as it grows: a pot of earth, a small plant, a larger one, a ripe one. Each is a model of the game, in the config |

How much it gives and how pure it is depend on how it was looked after: water all along, feed most of the time, and
health. A plant that went thirsty for a while gives fewer buds, and weaker ones.

The purity shows in the inventory, with the item.

### The prompt

With [`interaction`](../xel_core/configuration/main.md#interaction) at `"native"` and a FasterMP that has prompts on
objects (after build 196), the game's own prompt is on the plant: "Water the plant", "Harvest the plant". With
`"menus"`, or on an older FasterMP, XEL's prompt shows near it instead, with the same words and the key of places. The
job menu (F5) has **The plant or table here** for everyone, too. Each way opens the same menu, and the server decides
everything again.

## The police

Jobs of the types in `police.types` (the police), on duty, seize a plant or a table:

- in their job menu (F5), **Seize a plant or a table**: the nearest one, in reach;
- or in the menu of the object itself, **Seize it**.

With `police.keep`, what was ripe or ready goes into their pockets, as evidence. The owner is told.

## Thieves

With `steal` on (the default), anyone may harvest a ripe plant or take what a table has dried. The owner is told
that somebody did, not who. Only the owner waters, lays out, packs a table up, or pulls a living plant out.

## What the server checks

- Where they stand, at the key and after each bar: in reach, in the same zone, on foot, not down, not in handcuffs.
- Limits: plants and tables each, plants in an area, room between two objects, and a most for the whole server.
- One action at a time for each player, one player at a time on each object, and `pause` seconds between two.
- Items and money move in one step ([`player:exchange`](../xel_core/server/player.md#exchange)). A harvest, a batch laid
  out or taken, a table put down or packed up is marked on the object first, and the exchange carries a receipt into
  the character's data. If the server stops in between, the receipt says at the next start whether it happened: the
  object follows it. Nothing is given twice, and nothing is lost.

## Places

| Type | What players do there |
|---|---|
| `grow_supplier` | Buy seeds, pots, water, fertiliser and drying tables |
| `grow_buyer` | Sell weed. No icon on the map |

## Commands

### /grow

```text
/grow
```

Their plants and drying tables: how each is doing, and how far it is.

**Who may:** everyone. Staff with `command.grow` also see **Remove it (staff)** in the menu of any plant or table.

## Configuration

`resources/xel_grow/config.luau`. After a change: `restart xel_grow`. Plants and tables already there stay, and follow
the new numbers from then on.

| Setting | Type | Default | What it does |
|---|---|---|---|
| `locale` | string | `nil` | `"en"`, `"fr"`, or one you add to `Config.text`. `nil`: xel_core's |
| `reach` | number | `2` | Metres from a plant or a table to use it |
| `pause` | number | `1` | Seconds between two actions of the same player |
| `tick` | number | `15` | Seconds between two looks at every plant: its stage, its prompt |
| `ahead` | number | `0.7` | Metres in front of the player where something is put down |
| `down` | number | `0.92` | Metres from where the server measures a player (the waist) to the ground |
| `perPlayer.plants`, `perPlayer.stations` | number | `6`, `2` | Plants and tables one character may own |
| `area.radius`, `area.most` | number | `25`, `15` | No more than `most` plants within `radius` metres of a new one, whoever owns them |
| `spacing` | number | `2` | Metres between two objects. The platform mixes up two objects of one model nearer than 2 m |
| `most` | number | `400` | Plants and tables on the whole server. The platform keeps 512 objects a resource |
| `steal` | boolean | `true` | Anyone may harvest a ripe plant or empty a ready table. `false`: the owner only |
| `police.types`, `police.grade` | table, number | `{"law"}`, `0` | Who seizes: jobs of these types, from this grade, on duty |
| `police.ms` | number | `5000` | How long a seizure takes |
| `police.keep` | boolean | `true` | What was ripe or ready goes to the officer as evidence |
| `account` | string | `"dirty"` | Where the money of a sale goes: `"cash"`, `"bank"` or `"dirty"` |
| `market.drop`, `market.lowest`, `market.back` | number | `1`, `50`, `3` | Each one sold takes `drop` percent off the price, for everyone, down to `lowest` percent; `back` of them are forgotten each minute |
| `Config.plants` | table | `weed` | What grows. See below |
| `Config.care`: `water`, `feed` | table | | The item, how much of the need it fills, and the bar's length |
| `Config.stations` | table | `rack` | The drying table. See below |
| `Config.ms` | table | | The length of each bar: `plant`, `harvest`, `pull`, `place`, `load`, `collect` |
| `Config.gestures` | table | | The game's gestures meanwhile, `{dictionary, clip}`: `plant`, `water`, `harvest`, `station` |
| `Config.supplier`: `account`, `items` | table | `"cash"` | What the supplier sells, `{name, price}`, and how it is paid |
| `Config.buyer`: `prices`, `floor` | table | `{weed = 30}`, `30` | What the buyer pays for one at 100 % purity. At 0 % it pays `floor` percent of it |
| `Config.items` | table | | The items this resource makes, with their weight in grams |
| `Config.text` | table | | Every text, by language |

### A plant

`Config.plants.weed`:

| Setting | Default | What it does |
|---|---|---|
| `seed`, `pot`, `gives` | `"weed_seed"`, `"grow_pot"`, `"weed_bud"` | The item one plants, the one also used up (`nil`: none), and what the harvest is |
| `minutes` | `90` | From seed to harvest, with water all along |
| `water`, `feed` | `50`, `25` | How much each goes down in an hour, out of 100 |
| `dry`, `heal` | `30`, `10` | Health lost an hour without water, and won back with it |
| `boost` | `1.25` | How much faster it grows with feed |
| `ripeHours` | `24` | Hours it waits, ripe, before it withers |
| `yield`, `purity` | `{4, 10}`, `{30, 95}` | From the worst care to the best |
| `stages` | | `{at, model}`: from which share of its growth it shows which model |
| `dead` | | The model of a dead plant |

### A station

`Config.stations.rack`: `item` (what one puts down), `takes` and `gives` (one `takes` gives `per` of `gives`), `most`
at once, `minutes`, and its `model`.

### The models

The models are numbers of the game: 16 hex digits. **None of those in the config has been seen in the game yet.** They
are the game's own names, turned into numbers: a pot of earth, three cannabis plants from small to ripe, a dead one, and
a wooden workbench for the table. Before you open, put one of each down on a test server and look. A model the game
doesn't have shows nothing: change it in the config.

## Good to know

- The objects need a FasterMP with server props (`prop.place`, after build 196). Before, plants and tables work all the
  same, with XEL's prompt, but nobody sees them: players are told so when they put one down.
- A plant counts the time while the server is on. While it is off, nothing grows, nothing dries out.
- XEL's `weed` item is what the table makes. Weed from elsewhere, without a purity, sells as 0 %.

## For scripts

| | What it does |
|---|---|
| `call("xel_grow", "things")` | Every plant and table now: `{id, kind, type, owner, x, y, z, zone, growth, water, feed, health, dead, ripe, batch, ready, model, words, prop, prompt, pending, claim}` |

| Metadata | What it is |
|---|---|
| `xel_grow` | `{ops = {...}}`: receipts of the last exchanges. Read it, don't change it |
| `purity` on items | A number, 0 to 100. Shown in the inventory |
