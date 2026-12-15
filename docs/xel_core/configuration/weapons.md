# Weapons

The file `resources/xel_core/config/weapons.luau`. `Config.weaponHashes` says what can be put in a player's
hand, by the name that [items](items.md) use. What weapons may do is in the
[main settings](main.md#weapons).

```lua
Config.weaponHashes = {
	pistol = { hash = "362c337e", lethal = true },
	molotov = { hash = "517ab3f0", lethal = true, thrown = true },
	flashlight = { hash = "eba4bbde" },
}
```

## Settings

| In a weapon | Type | What it does |
|---|---|---|
| `hash` | string | The weapon's hash, 8 hex digits |
| `lethal` | boolean | `true`: [`weapons.enforce`](main.md#weapons) watches it |
| `thrown` | boolean | `true`: it leaves the pockets when used, and still counts for two minutes |

The list is the platform's. A hash that isn't in the platform's `weapons` resource is refused by players' games,
so there is little reason to add one. To take a weapon away from your server, remove its **item**.
