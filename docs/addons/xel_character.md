# xel_character

The character screen: a face, a skin tone, hair, eyebrows, a beard, a body, tattoos and an outfit, chosen with the mouse from pictures. The person stands beside it and changes as one chooses.

::: warning Needs a version of FasterMP that can make people
It uses `skin.make`, `peds.place` with `pieces` and `ped.hide`, which no released build of FasterMP has yet. Until then the look **Your own face** is hidden from players and the rest of XEL works as before.
:::

## How it works

- A new character whose look is **Your own face** starts on this screen. The button at the bottom ends it.
- The player is out of sight meanwhile, and someone stands in for them: made again at each choice, in about a second. The player is made once, at the end.
- Drag to turn the person, use the wheel to zoom. **Before** shows who they were when the screen opened, **Undo** goes one step back, **Random** picks someone.
- The look stays with the character: after a death, after coming back, on every restart.
- Nobody is ever undressed: underwear, a top, trousers and shoes are always there.

## Where it happens

Where the character stands: for a new one, the place of a first arrival, set with [`/setspawn`](../xel_core/commands.md#setspawn). Pick an open spot, with three metres free in front of the player for the camera.

## Commands

### /face

```text
/face [player]
```

Opens the screen for a player, or for oneself. A character with another look gets a new body.

- **Who:** `admin`.

## Settings

`resources/xel_character/config.luau`. After a change: `restart xel_character`.

| Setting | Type | Default | What it does |
|---|---|---|---|
| `locale` | string | `nil` | `nil`: the language of `xel_core`. Or one of `Config.text` |
| `onCreate` | boolean | `true` | The screen opens for a new character. `false`: only staff open it |
| `drop` | table | `{}` | Pieces nobody may choose, by their hash: `{ ["c83bab95"] = true }` |
| `Config.text` | table | | Every text players read, by language |

## For scripts

What someone looks like is in the metadata `look` of their character: each part, and the hash of its piece.

```lua
XEL.registerCommand("bearded", { playersOnly = true }, function(ctx)
	local look = ctx.player:getMeta("look")
	print(look and look.beard and "has a beard" or "has none")
end)
```

The pieces are in `resources/xel_character/looks.luau`.
