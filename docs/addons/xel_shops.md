# xel_shops

Shops that sell items, and dealerships that sell vehicles.

## Places

| Type | What players do there |
|---|---|
| `shop` | Buy items, in cash or by bank |
| `dealership` | Buy vehicles |

| Setting | For | What it does |
|---|---|---|
| `stock` | `shop` | Which list of `Config.stock` it sells: `general` (without this setting), `hardware`, `clinic` or `guns` |
| `category` | `dealership` | Sells only that category of `vehicles.luau`. Without it, all of them |
| `garage` | `dealership` | The garage its vehicles are stored in. The menu of the place offers the garages there are |

```text
/place add shop harbour Harbour tools
/place set 12 stock hardware
```

A bought vehicle is stored in the garage the place names. Without that setting, or if that garage is gone: in
the nearest `garage` without a `job`. The buyer is told which. With no garage on the map, nothing is sold.
With `dealership.handOver`, it also stands at the dealership for them to drive away, when it can.

More on putting places down: [Places](../xel_core/places.md).

## Configuration

`resources/xel_shops/config.luau`. After a change: `restart xel_shops`.

| Setting | Type | Default | What it does |
|---|---|---|---|
| `locale` | string | `"en"` | `"en"`, `"fr"`, or one you add to `Config.text` |
| `reach` | number | `5` | Metres. Someone who walks further away is done |
| `accounts` | list | `{ "cash", "bank" }` | How one may pay, in the order shown |
| `maxCount` | number | `20` | Most of one item in one purchase |
| `pause` | number | `1` | Seconds between two purchases |
| `dealership.share` | number | `10` | Percent of each vehicle sale paid to a company. `0`: none |
| `dealership.society` | string | `"cardealer"` | That company |
| `dealership.handOver` | boolean | `true` | The vehicle stands there once it is paid: at a `vehiclespawn` place with the name of the dealership, else in front of the buyer. `false`, or no room: it waits in the garage |
| `Config.stock` | table | 4 lists | What each kind of shop sells (below) |
| `Config.vehicles` | list | 8 categories | What dealerships sell (below) |
| `Config.text` | table | | Every text players read, by language. The names of shops, of vehicle categories and of licences are there too |

### Config.stock

Lists of items, by name. Add one, and shops can use it:

```lua
Config.stock.bait = {
	items = {
		{ name = "fishingrod", price = 95, max = 1 },
		{ name = "rope", price = 35 },
	},
}
Config.text.en.stock.bait = "Bait and tackle"
```

Put this at the end of `config.luau`, after `Config.text`.

| In an item | Type | What it does |
|---|---|---|
| `name` | string | An item of [`xel_core`](../xel_core/configuration/items.md). One that doesn't exist isn't shown |
| `price` | number | For one |
| `max` | number | Most in one purchase, instead of `maxCount` |
| `licence` | string | A licence the buyer needs, such as `"weapon"`. Can also be put next to `items`, for the whole shop |

### Config.vehicles

In `resources/xel_shops/vehicles.luau`: a list of categories, each with an `id` and its `vehicles`.

| In a vehicle | Type | What it does |
|---|---|---|
| `label` | string | What players read |
| `model` | string | The 64-bit hash of the model, in hex |
| `price` | number | |

The name of a category for players is in `Config.text`, under `categories`. The hashes come from
[Kerosene](https://github.com/ACDevkit/Kerosene)'s list (MIT licence).

## Good to know

- An item with `licence = "weapon"` is sold only to someone with that licence. The police give it with
  [`/licence`](xel_jobs.md#licence). With the default setup, pistols and rifles need it.
- What people pay in shops goes to nobody. Only vehicle sales give a share to a company.
- There are no commands.

## For scripts

Licences are the metadata `licences`, such as `{weapon = true}`:

```lua
XEL.registerCommand("shootingtest", { playersOnly = true }, function(ctx)
	local licences = table.clone(ctx.player:getMeta("licences") or {})
	licences.weapon = true
	ctx.player:setMeta("licences", licences)
end)
```

To sell something yourself: [`player:buy`](../xel_core/server/player.md#buy) and
[`player:buyVehicle`](../xel_core/server/player.md#buyvehicle).
