# xel_landmarks

The game's own shops, petrol stations and the like on the map, for a server that [hides the game's
icons](#hide-the-games-own-icons-first): these come back without its missions, houses and impounds. They only show where something is. What players can use is
what stands there by [`/place`](../xel_core/commands.md#place).

Every player chooses for themself which kinds they see, with [`/blips`](../xel_core/commands.md#blips). The settings say how it is
until they do: petrol stations, car customs, stores, gun shops and car dealers show, and banks, clothes shops, hospitals,
police stations, barbers, tattoo shops and pawn shops wait in the menu.

| In the menu | What a player sees |
|---|---|
| Off | Nothing of that kind |
| On | They show when they come close. Nothing stays at the edge of the small map (the default) |
| Always | All of them stay at the edge of the small map, however far away: the player's own choice |

What stays at the edge is pink, because the game keeps no other colour there. By default nothing is: no kind is pinned, so no pink icon sits at the edge of the small map, and the big map shows them as before.

## Hide the game's own icons first

FasterMP hides the game's icons with its empty world, all of them or none. While they still show, the game's shops are on the map
already, and `xel_landmarks` would put them there twice. In `server.toml`, set the line that is there:

```toml
empty_world = true
```

An empty world also switches off other things of the game, such as its shops, its cash machines, its phone and its weapon wheel. Those
you want to keep go at the end of the file:

```toml
[empty_world_parts]
block_phone = false
block_weapon_wheel = false
```

Then type `restart now` in the server's window. [FasterMP's guide](https://github.com/traidy2222/FasterMP/blob/main/docs/hosting/server-toml.md#turning-parts-off)
lists every part, and what else comes with an empty world. XEL's [ready-to-play pack](../getting-started/ready-server.md) has `empty_world` on already.

## Configuration

`resources/xel_landmarks/config.luau`. After a change: `restart xel_landmarks`.

| Setting | Type | Default | What it does |
|---|---|---|---|
| `locale` | string | `nil` | `nil`: the language of `xel_core`. Or one of `Config.text` |
| `always` | number or `"all"` | `0` | How many of a kind stay at the edge of the small map: the nearest ones. `0`: none, icons show only when close. A kind may have an `always` of its own (none does by default) |
| `kinds` | table | 12 kinds | Each has `on` (whether it shows until a player chooses), `icon` ([all of them](../xel_core/blips.md)), `colour` and `at`, where they are |

## How many at once

FasterMP takes 100 marks from one resource. A player who turns everything on sees the 100 nearest, unless `server.toml` says
`map_marks_per_resource = 200`.

## Where the positions come from

From a map its community fills in (CC BY 4.0), by way of [Kerosene](https://github.com/ACDevkit/Kerosene/blob/main/data/locations.txt), whose file
names its authors. They were put there by hand, so a few are some metres off. To correct one, stand there, type
[`/coords`](../xel_core/commands.md#coords), and change it in the configuration.
