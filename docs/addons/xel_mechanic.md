# xel_mechanic

The work of a mechanic. On duty at a workshop, they take charge of the vehicle in the bay, repair it, and try paints and parts on it.
The client sees a total and says yes or no. The company gets its share.

Any vehicle will do: the client's own, somebody else's, a stolen one, one without papers.

Needs [`xel_repair`](xel_repair.md), whose workshops it uses, and FasterMP build 194 or later. Companies have their account
with [`xel_society`](xel_society.md).

## How it goes

There is nothing to put down but the workshop of `xel_repair`: `/place add repair_shop east East workshop`.

1. The client stops in the bay and stays at the wheel.
2. The mechanic, on duty, presses the key of the workshop. With several vehicles there, they say which.
3. The client is asked whether the mechanic may look at it. The job sheet opens for the mechanic.
4. The mechanic ticks the repair, tries paints and parts, and says what they ask for the work. Each choice goes on the vehicle at once.
5. The mechanic shows the quote. The client sees every line and the total, and chooses how to pay, or says no.
6. The mechanic works for a few seconds. Then the client pays, and the vehicle is repaired and keeps its parts.

If it stops before the client has paid, nobody pays and the vehicle gets its own parts back: the mechanic gives it back, one of them
walks off or leaves the server, the vehicle leaves the bay, or it is put away in a garage.

A driver who presses the key of the workshop still asks for a simple repair, as before.

**Alone:** a mechanic at the wheel works on the vehicle themselves and pays the bill like anyone. They get their own part of it back.

## The job sheet

| | Mouse | Keyboard | Controller |
|---|---|---|---|
| Open a drawer | Click it | `Q` `E` | LB RB |
| Choose a line | Click it | Up, down | Up, down |
| Change it | Click a part | Left, right | Left, right |
| Show the quote, or take it back | The blue button | `Enter` | Y |
| Note a colour | The button under the paints | `C` | X |
| Fold the sheet | The button | `Escape` | B |
| Undo all and give the vehicle back | The button, twice | `Delete`, twice | X in the first drawer, twice |

Folded, the work goes on: walk around the vehicle, get in. The key of the workshop opens the sheet again.

**Who sees the parts:** whoever is at the wheel sees them at once, the client or the mechanic. The others see them when nobody sits in
the vehicle. So for both to see: get out, and choose. Somebody has to be at the wheel to finish.

## Which parts there are

FasterMP gives no list of what a model takes. But each vehicle says what it wears, and the game gives vehicles of one model
different parts. So the workshop learns from the vehicles of the server, and remembers: after a few evenings there is much more
to choose from. A model nobody has driven yet has few parts, or none.

- A line of the sheet shows when the vehicle has such a part, and another one is known for its model. Paints are shared by all models.
- A part that the vehicle doesn't take is noticed when it is tried. It is taken off the bill, and the line says so.
- The parts of motorbikes, boats and aircraft can't be read yet. They can be repaired.

**Colours:** FasterMP can't tell a script which colour a paint is. The first time, a paint has a number. A boss of the company, or the
staff, tries it, looks at the vehicle and presses *Note its colour*: from then on everyone sees the colour.

## Where the money goes

With the default settings, for $1,690 of parts and repairs and $210 of labour:

| | |
|---|---|
| The client pays | $1,900 |
| The supplier, 40 % of the parts and repairs. It leaves the server | $676 |
| The company, half of the rest | $612 |
| The mechanic | $612 |

A company without a shared account gets nothing: the mechanic has it all.

## Configuration

`resources/xel_mechanic/config.luau`. After a change: `restart xel_mechanic`. Times called `ms` are in thousandths of a second.

| Setting | Type | Default | What it does |
|---|---|---|---|
| `locale` | string | `nil` | `nil`: the language of `xel_core`. Or one of `Config.text` |
| `jobs` | string | `"mechanic"` | Type of the jobs that do this work |
| `bay` | number | `12` | Metres around the workshop where a vehicle is in the bay |
| `distance` | number | `25` | Metres from the workshop. Further away, the mechanic or the client has left |
| `accounts` | list | `{ "cash", "bank" }` | How a client may pay, in the order shown |
| `wait` | number | `90` | Seconds to answer a quote |
| `ms` | number | `8000` | How long the work takes once the client has said yes |
| `repair.base` | number | `100` | What any repair costs |
| `repair.body` | number | `900` | Added for a body that is all gone; half of it for one at 50 % |
| `repair.window`, `repair.door` | number | `60`, `120` | Added for each broken one |
| `labour.min`, `labour.max` | number | `0`, `2000` | The limits of what a mechanic asks for the work |
| `labour.usual`, `labour.step` | number | `100`, `50` | What is filled in at first, and how it goes up and down |
| `money.supplier` | number | `40` | Percent of the parts and repairs that leaves the server |
| `money.company` | number | `50` | Percent of the rest for the company |
| `money.account` | string | `"bank"` | Where the mechanic's part goes |
| `unnamed.enabled` | boolean | `false` | Shows the parts that have no name yet, in a drawer of their own |
| `unnamed.price` | number | `250` | What one of those costs |
| `learn` | number | `20` | Seconds between two looks at the vehicles around. `0`: never |
| `naming` | string | `"mechanic.colours"` | The permission to note colours, for the [staff](../xel_core/configuration/groups.md). Bosses of the company may too |
| `Config.palette` | list | 22 colours | The colours a paint can be said to have: name, and how it is drawn |
| `Config.text` | table | | Every text players read, by language |

### Parts

`resources/xel_mechanic/parts.luau` has the drawers, and a line for each part:

```lua
Drawers = {
	{ id = "wheels", price = 300, parts = {
		{ id = "rims", slot = "5fbd8e4d", price = 1500 },
	} },
}
```

| In a line | What it does |
|---|---|
| `id` | Its name in `Config.text`, under `parts` |
| `slot` | The game's number for that spot of a vehicle |
| `price` | What one costs. Without it, the price of the drawer |
| `colour` | `true`: a paint, whose colour can be noted |
| `shared` | `true`: the same ones are offered on every model |

A vehicle has some 140 spots, and this file names about fifty of them. To find others, turn `unnamed.enabled` on, try them and
look. Then add a line here and a name in `Config.text`.

## Good to know

- **The game at the wheel does the work**, and says whether it did. Someone who cheats with their game can paint a vehicle without any
  of this, or say that a repair failed and get its price back. They can't get more than they paid, and prices never come from a game.
- An owned vehicle keeps its parts with its papers. One without papers keeps them until it is gone.
- A part can only be changed for another. A spot that is empty on this vehicle isn't shown: the server couldn't empty it again.
- The line `owed:` in the console means that money couldn't be given. It says how much, and to whom.
