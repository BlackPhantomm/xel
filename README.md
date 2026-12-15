# XEL

XEL is a roleplay framework for servers of [sixm](https://github.com/traidy2222/sixm), a multiplayer mod scripted
in Luau. It gives a server characters, money, jobs, items and vehicles, and gives script authors one object, `XEL`,
to build on: what ESX and QBCore are on FiveM.

![A player's inventory, with a stash open beside it](docs/images/inventory.png)

## What you get

- **Characters.** Several per player, made in game. They come back where they left, with what they had.
- **Money** in cash, bank and dirty, with a list of every movement. Salaries, company accounts.
- **Jobs, gangs and staff groups** with grades and permissions.
- **Items** with slots, weight and data of their own. Stashes. Weapons are items.
- **Vehicles** with papers, garages, an impound, dealerships.
- **Police and ambulance**: duty, handcuffs, searches, fines, licences, rescues, calls for help.
- **No coordinates to look for**: banks, shops and garages are put down in game, where you stand, with `/place`.
- **Menus and forms from the server**, so most scripts need no HTML and no client side.
- **Nothing lost, nothing doubled**: payments are whole or don't happen, even if the server is killed in the middle.
- Players can have it in English or French, with one setting.

## Install

You need a [sixm server](https://github.com/traidy2222/sixm/blob/main/apps/sixm-server/HOSTING.md) and
[Node.js](https://nodejs.org) 22. Download this repository, then in its folder:

```text
node tools/install.mjs C:\my-server
```

Start the server, join it, make a character, and type `admin add #1` in the server's console. Then walk to where the
bank should be and type `/place add bank central`. The [installation page](docs/getting-started/installation.md) has
the rest, copying by hand included.

## A script

A place that sells coffee. `resource.toml` lists `xel.luau` (the SDK) and this file, and an admin puts the machine on
the map with `/place add coffee station`.

```lua
XEL.registerPlaceType("coffee", { label = "Coffee machine", prompt = "Buy a coffee" }, function(player, place)
	if not player:confirm("Coffee machine", "One coffee is $3. Buy it?") or not player:isNear(place, 5) then
		return
	end
	-- They pay only if it fits, and get it only if they paid.
	local ok, reason = player:buy({ { name = "coffee", count = 1, price = 3 } }, "cash", "Coffee machine")
	if not ok then
		return player:notify("No coffee: " .. reason, "error")
	end
	player:notify("Careful, it's hot.", "success")
end)

XEL.registerCommand("coffees", { help = "How many coffees you carry", playersOnly = true }, function(ctx)
	ctx.reply(`You carry {ctx.player:itemCount("coffee")} coffees.`)
end)
```

The [scripting guide](docs/getting-started/scripting.md) builds a fishing job step by step.

## Resources

| | |
|---|---|
| [`xel_core`](docs/xel_core/overview.md) | The framework. The only one you need |
| [`xel_banking`](docs/addons/xel_banking.md) | Banks and cash machines |
| [`xel_garage`](docs/addons/xel_garage.md) | Garages and the impound |
| [`xel_shops`](docs/addons/xel_shops.md) | Shops and dealerships |
| [`xel_society`](docs/addons/xel_society.md) | Companies: the account, the staff, hiring |
| [`xel_jobs`](docs/addons/xel_jobs.md) | Police, ambulance, calls for help |
| [`xel_template`](docs/addons/xel_template.md) | An example to copy |

| | |
|---|---|
| ![The list of characters](docs/images/characters.png) | ![Money, job and messages while playing](docs/images/hud.png) |
| ![A shop's menu](docs/images/menu.png) | |

The pictures show the interface in a browser, with made-up names and goods.

## Status

Version 0.1.0, for **build 192** of sixm.

- Tested on a real sixm server, with scripted players who join over the network, trade, work, get hurt, leave, and send
  rubbish.
- **Not yet tested in the real game.** What depends on it (the look of the interface over the game, weapons in hand,
  getting up again, cars appearing) may need fixing.
- What the platform can't do yet is listed in [limits](docs/limits.md).

## Documentation

[Introduction](docs/index.md) · [Installation](docs/getting-started/installation.md) ·
[Configuration](docs/xel_core/configuration/main.md) · [Commands](docs/xel_core/commands.md) ·
[Places](docs/xel_core/places.md) · [Writing a script](docs/getting-started/scripting.md) ·
[Functions](docs/xel_core/server/functions.md) · [Coming from ESX or QBCore](docs/from-fivem.md)

`npm ci` and `npm run docs:dev` show it as a site, with a search.

[Contributing](CONTRIBUTING.md) · [Security](SECURITY.md) · [Changelog](CHANGELOG.md)

## Licence and credits

XEL is under the [LGPL-3.0-or-later](LICENSE). Scripts built on it may have any licence.

- Built for [sixm](https://github.com/traidy2222/sixm) by traidy2222 and contributors (GPL-3.0-or-later). XEL contains
  none of its code. Only the test player in `tests/client` links its network library, and is GPL-3.0-or-later for that
  reason.
- The hashes of vehicles and people come from [Kerosene](https://github.com/ACDevkit/Kerosene) (MIT).
- The interface uses the fonts [Figtree](https://github.com/erikdkennedy/figtree),
  [Bungee](https://github.com/djrrb/Bungee) and [Barlow Condensed](https://github.com/jpt/barlow), under the SIL Open Font
  License. Their licences are next to them, in `resources/xel_core/ui/fonts`.

XEL is not affiliated with sixm, nor with the makers of the game.
