# Ready-to-play server

The quickest way to try XEL: a pack with every resource and a city already set up. You unzip it on a FasterMP server,
start it, and play. Nothing to type to install it, no database to create.

::: warning Experimental
XEL 1.0 is the first version for everyone, and it is still experimental. Things will break, some menus will feel rough, and
numbers (prices, pay, timers) are first guesses. That is why the pack exists: play it, and tell us what is wrong or
missing on [Discord](https://discord.gg/hDVnQeczrK) or in the [issues](https://github.com/xel-framework/xel/issues).
Every report helps.
:::

## What is in the pack

- Every XEL resource, set up for a roleplay server.
- A city already placed, 89 points, all of them made in the game with [`/place`](../xel_core/places.md):
  - a bank and an ATM, five garages, an impound and where their vehicles come out, a car dealership;
  - four fuel stations, three shops, a clothes shop, a hospital, a repair shop, a fish market, a parcel depot;
  - the job centre, and for each job (police, ambulance, mechanic, taxi, car dealer, events, fisher, courier) a duty point
    and a company office; armouries and service vehicles for police and ambulance;
  - a jail and its exit, a driving school with its whole route;
  - a casino: a cage for chips, roulette, two blackjack tables, slot machines and a wheel of fortune.
- Two jobs made with [`/farm`](../addons/xel_farm.md): a mine and a postal round.
- No players, no characters, no money. Everyone starts from zero.

The city is saved in `data/db/`, in SQLite files. XEL needs no database server.

## Start it

1. **FasterMP.** Download `sixm-server.exe` and `sixm.dll` from FasterMP's release
   [p11.201 (build 196)](https://github.com/traidy2222/FasterMP/releases/tag/p11.201) or newer. They are not in the pack.
   Put them in an empty folder, start `sixm-server.exe` once, answer its two questions, and stop it.
   [FasterMP's hosting guide](https://github.com/traidy2222/FasterMP/blob/main/apps/sixm-server/HOSTING.md) has the details.
2. **The pack.** Download `xel-serveur.zip` from the [latest XEL release](https://github.com/xel-framework/xel/releases/latest)
   and unzip it **into that same folder**, replacing files. `resources\`, `data\db\` and `server.toml` land beside
   `sixm-server.exe`.
3. **Once:** double-click `preparer.cmd`. It switches off four of FasterMP's own resources that fight with a roleplay server
   ([why](installation.md#fastermps-own-resources)), and links the six small resources that show dropped items on the ground
   ([`xel_ground`](https://github.com/xel-framework/xel/tree/main/resources/xel_ground)).
4. **Start the server.** Its window says `XEL ... ready: 89 places`.
5. **Join it** from the game and make your character.
6. **Become admin.** In the server's window, type `players` to see your number, then `admin add #1` with your number.
   For staff who aren't FasterMP admins: `setgroup 1 admin`.

Who can join is `who` in `server.toml`: `friends` lets in the people you give the code of `invite` to. The language is
`locale` in `resources\xel_core\config\config.luau`, `"en"` or `"fr"`.

On Linux, step 3 is by hand: the commands are in [Installation](installation.md#fastermps-own-resources) and in the
README of `xel_ground`.

## Change everything in the game

The city in the pack is a start, not a rule. Almost all of it is changed in the game, by staff, without restarting
anything.

| Command | What it does |
|---|---|
| [`/place`](../xel_core/commands.md#place) | Every point of the map. A menu by job and by service shows what each one has and what is missing. **Put one here** adds a point where you stand; each one can be moved, renamed, copied elsewhere (**Duplicate here**, for fuel pumps), and get its own map icon, ground marker and someone standing there. |
| [`/farm`](../addons/xel_farm.md) | Jobs made of steps: go there, do this, load, deliver, sell. A vehicle, clothes, levels, a crew, pay. Five templates to start from (post, pizzas, a mine, the water company, baggage); a job can be exported as text and pasted on another server. |
| [`/admin`](../xel_core/commands.md#admin) | The staff menu: players, money, items, vehicles, and the tools of the other resources. |
| [`/ui`](../xel_core/commands.md#ui) | For every player: move, size and restyle their own HUD and inventory. |

What isn't in a menu yet (prices, pay, items, jobs and their grades) is in the `config` files of each resource, with
comments. [Configuration](../xel_core/configuration/main.md) explains them.

## What comes next

The next big part is **illegal activities**: drugs, robberies, stolen cars, a black market, gangs and their turf. It
will use what the game already has, and be made in the game like the rest.

Until then, the most useful thing is your feedback on what is there. Tell us on
[Discord](https://discord.gg/hDVnQeczrK) what you would change first.
