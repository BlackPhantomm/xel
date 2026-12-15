# Vehicle names

The file `resources/xel_core/config/vehicles.luau`. `Config.vehicleModels` gives each vehicle of the game a name, so that
nobody has to type a hash: `/givevehicle 12 thrax`, or `player:giveVehicle("thrax")` in a script. Capitals, spaces and
underscores don't matter.

```lua
Config.vehicleModels = {
	thrax = { model = "98616824b640027a", label = "Thrax" },
	tulip = { model = "3d45e1e69ec09232", label = "Tulip" },
}
```

## Settings

| In a vehicle | Type | What it does |
|---|---|---|
| its name | string | What people type. Letters and digits |
| `model` | string | The 64-bit hash of the vehicle in the game, in hex |
| `label` | string | What it is called in menus, unless whoever gives it says otherwise |

The file has more than 300 of them, from cars to boats and planes. Add your own lines, or change a label; then
`restart xel_core`. A vehicle that isn't in the list can still be given by its hash.

What dealerships sell, and for how much, is another list: see [`xel_shops`](../../addons/xel_shops.md).
