# Gestures

The file `resources/xel_core/config/anims.luau`, `Config.anims`. What a character does while eating, drinking or lying on the
ground, and what is in their hand. For a menu of gestures players choose from, see [`xel_emotes`](../../addons/xel_emotes.md).

```lua
Config.anims = {
	burger = {
		dict = "ambient@iteminteraction@eat@multibite@sandwich@righthand@male",
		clip = "bite_a",
		ms = 3500,
		prop = { model = "b1878daf5ddee55a", bone = 371 },
	},
}
```

An item names one with [`use.anim`](items.md): `use = { anim = "burger", hunger = 45 }`. Without it, food takes `eat` and a
drink takes `drink`. `down` is for people on the ground.

## Settings

| In a gesture | Type | What it does |
|---|---|---|
| `dict`, `clip` | string | The game's own names for it. `{sex}` becomes `male` or `female` |
| `ms` | number | How long it lasts, in milliseconds. Without it, until something ends it |
| `prop` | table | What is in the hand: `model`, the 64-bit hash in hex, and `bone`, `371` for the right hand |

Walking ends a gesture that has `ms`. To change the food or the pose, put other names here, then `restart xel_core`. One that
doesn't exist does nothing: people eat without moving.
