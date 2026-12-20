# xel_landmarks

The game's own shops, petrol stations and the like on the map, for a server whose [empty world](../getting-started/installation.md) hides the game's
icons: these come back without its missions, houses and impounds. They only show where something is. What players can use is
what stands there by [`/place`](../xel_core/commands.md#place).

Every player chooses for themself which kinds they see, with [`/blips`](../xel_core/commands.md#blips). The settings say how it is
until they do: petrol stations, car customs, stores, gun shops and car dealers show, and banks, clothes shops, hospitals,
police stations, barbers, tattoo shops and pawn shops wait in the menu.

| In the menu | What a player sees |
|---|---|
| Off | Nothing of that kind |
| On | One shows when they come close, and the nearest stays at the edge of the small map |
| Always | All of them stay at the edge of the small map, however far away |

What stays at the edge is pink, because the game keeps no other colour there.

## Configuration

`resources/xel_landmarks/config.luau`. After a change: `restart xel_landmarks`.

| Setting | Type | Default | What it does |
|---|---|---|---|
| `locale` | string | `nil` | `nil`: the language of `xel_core`. Or one of `Config.text` |
| `always` | number or `"all"` | `1` | How many of a kind stay at the edge of the small map: the nearest ones. A kind may have an `always` of its own |
| `kinds` | table | 12 kinds | Each has `on` (whether it shows until a player chooses), `icon` ([all of them](../xel_core/blips.md)), `colour` and `at`, where they are |

## How many at once

FasterMP takes 100 marks from one resource. A player who turns everything on sees the 100 nearest, unless `server.toml` says
`map_marks_per_resource = 200`.

## Where the positions come from

From a map its community fills in (CC BY 4.0), by way of [Kerosene](https://github.com/ACDevkit/Kerosene/blob/main/data/locations.txt), whose file
names its authors. They were put there by hand, so a few are some metres off. To correct one, stand there, type
[`/coords`](../xel_core/commands.md#coords), and change it in the configuration.
