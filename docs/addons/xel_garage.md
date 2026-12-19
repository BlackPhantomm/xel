# xel_garage

Garages and the impound. A dealership from [`xel_shops`](xel_shops.md) stores what it sells in a garage.

In their own vehicle, at the wheel, the key of a garage asks to put it away: they are put down beside it, and it goes. On foot it
opens the list: store the one parked there, take one out, or see where the others are.

## Places

| Type | What players do there |
|---|---|
| `garage` | Store their vehicle, take one out |
| `impound` | Pay the fee of an impounded vehicle and get it back. Also has a vehicle fetched that is out and lost, for `towFee` |
| `vehiclespawn` | Nothing, players don't see it. Optional: where the vehicles of the place **with the same name** appear, and which way they face. Without one, they appear in front of the player |

| Setting | For | What it does |
|---|---|---|
| `job` | the first two | Only for people with this job |
| `grade` | the first two | With `job`: from this grade up |
| `heading` | `vehiclespawn` | The way vehicles face, in degrees: 0 north, 90 west |

A garage with a proper parking spot, facing west:

```text
/place add garage north North garage
/place add vehiclespawn north
/place set 8 heading 90
```

Stand at the door for the first line, and on the parking spot for the second, less than 150 metres away. `8` is
the number the second line answered.

More on putting places down: [Places](../xel_core/places.md).

## Configuration

`resources/xel_garage/config.luau`. After a change: `restart xel_garage`.

| Setting | Type | Default | What it does |
|---|---|---|---|
| `locale` | string | `"en"` | `"en"`, `"fr"`, or one you add to `Config.text` |
| `reach` | number | `10` | Metres. Someone who goes further away is done |
| `anyGarage` | boolean | `false` | `true`: every garage gives every stored vehicle |
| `accounts` | list | `{ "cash", "bank" }` | What the impound takes, in the order shown |
| `towFee` | number | `750` | What the impound asks to fetch a vehicle left somewhere, sunk or wrecked. `nil`: it doesn't do that |
| `pause` | number | `3` | Seconds between two vehicles |
| `Config.text` | table | | Every text players read, by language |

What the impound asks, and where vehicles go when people leave, are
[settings of the core](../xel_core/configuration/main.md#vehicles).

## Good to know

- Each person can have one vehicle out. When they take out another one, the one before goes home by itself if it is
  empty.
- A vehicle is stored under the **name** of the garage. If you remove or rename a garage, what was in it can be
  taken out at any other one. So can a vehicle left in the garage of a job its owner has lost.
- There is no delivery point any more: a dealership stores what it sells in a garage. The database made the old
  `dealerdelivery` places garages (schema 6); one that had the name of a garage was removed, as it was that garage
  already. Write `garage` for one in `config/places.luau`: the console says when there is one.
- A vehicle that was paid for at the impound comes out there. If it can't (another one is in use, no room), it
  waits at the nearest garage without a `job`.
- There are no commands.

## For scripts

Everything about vehicles is in [Vehicles](../xel_core/vehicles.md). To find a garage:
`XEL.getPlaces("garage")`.
