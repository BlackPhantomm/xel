# xel_rope

The `rope` item ties someone up. Anyone can do it, and anyone can undo it. Ropes are sold by `xel_shops` with the default setup.

## Tying someone up

Use the item next to them, and choose who.

- Someone who is down is tied without being asked.
- Anyone else reads a question, which closes by itself after 15 seconds. They are tied only if they agree. The server can't see
  raised hands, so it doesn't pretend to.

It takes 5 seconds, close to each other and on foot, and one rope.

## Commands

### /untie

```text
/untie [player]
```

Unties someone close to you. Without a name: the one who is tied, or a list when there are several. It takes 6 seconds, or
1.5 with a knife or a machete in the pockets.

**Who may:** everyone whose own hands are free

**Example:** `/untie 12`

### /struggle

```text
/struggle
```

For the one who is tied: pulls at the rope for 8 seconds, with one chance in four to get free. Possible after one minute, then
every 30 seconds. Those close by are told.

**Who may:** whoever is tied up with a rope

## Configuration

`resources/xel_rope/config.luau`. After a change: `restart xel_rope`. Times called `ms` are in thousandths of a second.

| Setting | Type | Default | What it does |
|---|---|---|---|
| `locale` | string | `nil` | `nil`: the language of `xel_core`. Or one of `Config.text` |
| `item` | string | `"rope"` | The item that ties someone up |
| `comesBack` | boolean | `true` | Untied by hand, the rope goes to who undid it. `false`: it is used up |
| `range` | number | `3` | Metres between the two |
| `ms` | number | `5000` | How long it takes to tie someone up |
| `askSeconds` | number | `15` | How long the question stays |
| `pause` | number | `10` | Seconds between two questions by the same player |
| `askedPause` | number | `20` | Seconds before someone can be asked again, by anyone |
| `untieMs` | number | `6000` | How long it takes to untie someone |
| `cutMs` | number | `1500` | The same with one of `knives` in the pockets |
| `knives` | list | `{ "knife", "machete" }` | Items that cut a rope |
| `struggle.after` | number | `60` | Seconds tied up before the first try |
| `struggle.every` | number | `30` | Seconds between two tries |
| `struggle.ms` | number | `8000` | How long a try takes |
| `struggle.chance` | number | `0.25` | From `0`, never, to `1`, always |
| `Config.text` | table | | Every text players read, by language |

## Ropes and handcuffs

Being tied up is being in [handcuffs](xel_jobs.md#handcuffs), for every script: held still, no pockets, no places, no fighting. The mark
is the same, `cuffed`, with `"rope"` in it instead of `true`.

- The police free someone from a rope with [`/uncuff`](xel_jobs.md#uncuff), and can put handcuffs on over it with `/cuff`.
- `/untie` and `/struggle` never open real handcuffs, and nobody can be tied over them.

```lua
XEL.on("playerUpdated", function(player, key)
	if key == "metadata" and player.metadata.cuffed == "rope" then
		print(player.fullname .. " is tied up")
	end
end)
```

## Good to know

- The mark is saved, as for handcuffs: who leaves is still tied on return, and the minute before the first try starts again.
- A rope that was cut or torn is lost, whatever `comesBack` says. So is one that the police undo.
- A rope holds them still, as handcuffs do: no walking, running or jumping. `/struggle` works all the same. See
  [limits](../limits.md).
- If you stop this resource while someone is tied, only the police can free them.
