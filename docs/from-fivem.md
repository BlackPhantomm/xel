# Coming from ESX or QBCore

Most of what you know has an equal here, often under nearly the same name. Scripts don't run as they are: they
have to be ported, and this page is the dictionary.

## What is different in kind

- **No `getSharedObject`, no exports.** Put `xel.luau` first in your resource's scripts and you have `XEL`. Nothing
  to fetch, nothing to wait for at the top of the file.
- **Calls answer.** `player:removeMoney(...)` returns `true`, or `nil` and why not. It waits for the answer, so
  it runs inside a thread: [how that works](getting-started/scripting.md#waiting). In ESX and QBCore you look at
  the money and then take it. Here [you take it and see](getting-started/scripting.md#take-dont-check).
- **`player`, not `source`.** Commands, places, items and callbacks hand you the player object. Its number is
  `player.source`.
- **Luau, not Lua 5.4.** Nearly the same language. `for _, v in list do` needs no `pairs`, `+=` works, and
  `<const>` doesn't exist.
- **Another game.** Models, coordinates, animations and weapon names of FiveM scripts mean nothing here. A model is
  a 64-bit hash in hex. Places are put down in game with `/place`, so scripts hold no coordinates.
- **No natives.** There is a [short list of functions](https://github.com/traidy2222/FasterMP/blob/main/docs/modding/reference.md)
  instead, and most of the work is on the server.
- **No database server.** Characters, money and items are the core's business. For your own tables, each resource
  has an SQLite file: [your own data](xel_core/database.md#your-own-data).

## Setup

| ESX / QBCore | XEL |
|---|---|
| `fxmanifest.lua` | `resource.toml` |
| `ESX = exports['es_extended']:getSharedObject()` | `"xel.luau"` first in `server_scripts` |
| `local QBCore = exports['qb-core']:GetCoreObject()` | The same |
| `ensure my_script` in `server.cfg` | Nothing: a resource starts unless it says `autostart = false` |
| `Config.Locale`, `Locales['en']`, `Lang:t` | A table in your `config.luau`: see [`xel_template`](addons/xel_template.md) |

## Players

| ESX | QBCore | XEL |
|---|---|---|
| `ESX.GetPlayerFromId(src)` | `QBCore.Functions.GetPlayer(src)` | `XEL.getPlayer(src)` |
| `ESX.GetPlayerFromIdentifier(id)` | `QBCore.Functions.GetPlayerByCitizenId(cid)` | `XEL.getPlayerByCitizenId(cid)` |
| | `QBCore.Functions.GetOfflinePlayerByCitizenId(cid)` | `XEL.getCharacter(cid)`, connected or not |
| `ESX.GetExtendedPlayers('job', 'police')` | `QBCore.Functions.GetPlayersOnDuty('police')` | `XEL.getPlayersByJob("police", true)` |
| `xPlayer.identifier` | `Player.PlayerData.citizenid` | `player.citizenid` |
| `xPlayer.getName()` | `PlayerData.charinfo.firstname` | `player.fullname`, `player.firstname` |
| `xPlayer.getGroup()` | `QBCore.Functions.HasPermission(src, 'admin')` | `player.group`, `player:isAtLeast("admin")`, `player:can("...")` |
| `xPlayer.kick(reason)` | `QBCore.Functions.Kick(...)` | `player:kick(reason)` |
| `xPlayer.getCoords()` | `GetEntityCoords(GetPlayerPed(src))` | `player:position()` |
| `xPlayer.setCoords(coords)` | `SetEntityCoords(...)` | `player:teleport(point)` |

## Money

| ESX | QBCore | XEL |
|---|---|---|
| `xPlayer.getMoney()` | `Player.Functions.GetMoney('cash')` | `player:getMoney("cash")` |
| `xPlayer.getAccount('bank').money` | `Player.Functions.GetMoney('bank')` | `player:getMoney("bank")` |
| `xPlayer.addMoney(50, reason)` | `Player.Functions.AddMoney('cash', 50, reason)` | `player:addMoney("cash", 50, reason)` |
| `xPlayer.removeAccountMoney('bank', 50)` | `Player.Functions.RemoveMoney('bank', 50, reason)` | `player:removeMoney("bank", 50, reason)` |
| The account `black_money` | | `"dirty"` |
| `esx_addonaccount`, `esx_society` | `qb-management`, `qb-banking` | `XEL.society.add`, `remove`, `deposit`, `withdraw`, `balance` |
| `esx_billing` | | [`xel_bills`](addons/xel_bills.md), with `/bill`. From a script: ask with `player:confirm`, then take |

## Job, gang, data

| ESX | QBCore | XEL |
|---|---|---|
| `xPlayer.job.name`, `xPlayer.job.grade` | `PlayerData.job.name`, `PlayerData.job.grade.level` | `player.job.name`, `player.job.grade.level` |
| `xPlayer.setJob('police', 2)` | `Player.Functions.SetJob('police', 2)` | `player:setJob("police", 2)` |
| `grade_name == 'boss'` | `PlayerData.job.isboss` | `player.job.grade.isBoss` |
| `xPlayer.setDuty(true)` | `Player.Functions.SetJobDuty(true)` | `player:setDuty(true)` |
| | `Player.Functions.SetGang('name', 1)` | `player:setGang("name", 1)` |
| `xPlayer.setMeta('k', v)` | `Player.Functions.SetMetaData('k', v)` | `player:setMeta("k", v)` |
| The table `jobs` in SQL | `QBCore.Shared.Jobs` | `config/jobs.luau`, or `XEL.registerJob` |
| `ESX.GetJobs()` | `QBCore.Shared.Jobs` | `XEL.shared.jobs` |

## Items

| ESX | QBCore | XEL |
|---|---|---|
| `xPlayer.addInventoryItem('bread', 2)` | `Player.Functions.AddItem('bread', 2, slot, info)` | `player:addItem("bread", 2, metadata)` |
| `xPlayer.removeInventoryItem('bread', 1)` | `Player.Functions.RemoveItem('bread', 1, slot)` | `player:removeItem("bread", 1, slot)` |
| `xPlayer.getInventoryItem('bread').count` | `Player.Functions.GetItemByName('bread').amount` | `player:itemCount("bread")` |
| `xPlayer.canCarryItem('bread', 5)` | | `player:canCarry("bread", 5)` |
| `ESX.RegisterUsableItem('bread', cb)` | `QBCore.Functions.CreateUseableItem('bread', cb)` | `XEL.registerUsableItem("bread", fn)` |
| The table `items` in SQL | `QBCore.Shared.Items` | `config/items.luau`, or `XEL.registerItem` |
| `info`, `metadata` of an item | the same | `metadata` |
| A stash of `ox_inventory` or `qb-inventory` | the same | `player:openStash("id", {label, slots, maxWeight})` |

The function of a usable item gets `(player, item)`, not `(source)`.

## Callbacks, events, commands

| ESX | QBCore | XEL |
|---|---|---|
| `ESX.RegisterServerCallback('n', function(src, cb, ...) cb(x) end)` | `QBCore.Functions.CreateCallback('n', ...)` | `XEL.registerCallback("n", function(player, ...) return x end)` |
| `ESX.TriggerServerCallback('n', function(x) end, ...)` | `QBCore.Functions.TriggerCallback('n', ...)` | `local x = XEL.callback("n", ...)` |
| `ESX.RegisterCommand('n', 'admin', fn, ...)` | `QBCore.Commands.Add('n', help, args, req, fn, 'admin')` | `XEL.registerCommand("n", {group = "admin", args = {...}}, fn)` |
| `TriggerClientEvent('e', src, ...)` | the same | `net.emit(src, "e", ...)` (FasterMP's own) |
| `TriggerServerEvent('e', ...)` | the same | `net.emit("e", ...)` |
| `RegisterNetEvent('e', fn)` | the same | `net.on("e", fn)`. On the server, the first argument is the player's number |
| `TriggerEvent`, `AddEventHandler` | the same | `emit`, `on`. `emit` on the server reaches every resource |
| `esx:playerLoaded` | `QBCore:Server:OnPlayerLoaded` | `XEL.on("playerLoaded", fn)` |
| `esx:playerDropped`, `esx:playerLogout` | `QBCore:Server:OnPlayerUnload` | `XEL.on("playerUnloaded", fn)` |
| `esx:setJob` | `QBCore:Server:OnJobUpdate` | `XEL.on("jobChanged", fn)` |
| `esx:addAccountMoney`, `esx:removeAccountMoney` | `QBCore:Server:OnMoneyChange` | `XEL.on("moneyChanged", fn)` |
| `ESX.PlayerData` in the game | `QBCore.Functions.GetPlayerData()` | `XEL.player` |

## Screen and map

| ESX / QBCore / ox_lib | XEL |
|---|---|
| `ESX.ShowNotification`, `QBCore.Functions.Notify`, `lib.notify` | `player:notify(text, type)` from the server |
| `ESX.UI.Menu.Open`, `qb-menu`, `lib.registerContext` | `player:menu({...})`, which returns the choice |
| `esx_menu_dialog`, `qb-input`, `lib.inputDialog` | `player:input({...})` |
| `lib.alertDialog` | `player:confirm(title, text)` |
| `esx_progressbar`, `QBCore.Functions.Progressbar`, `lib.progressBar` | `player:progress({label, ms})` |
| Markers, `lib.zones`, `ox_target`, `qb-target` at a fixed spot | [`XEL.registerPlaceType`](xel_core/places.md#registerplacetype), and `/place` in game |
| `AddBlipForCoord` | Places are marked by themselves. Others: `map.marks` |
| `lib.addKeybind`, `RegisterKeyMapping` | `input.pressed("k")` in the player's game |
| `CreateThread` with `Wait(ms)` | `set_interval(ms, fn)`, or `XEL.thread` and `XEL.wait(ms)` |

## Vehicles

| ESX / QBCore | XEL |
|---|---|
| The tables `owned_vehicles`, `player_vehicles` | `player:getVehicles()`, `XEL.vehicles.byPlate(plate)` |
| `INSERT INTO owned_vehicles ...` | `player:giveVehicle(model, options)`, `player:buyVehicle(...)` |
| `ESX.OneSync.SpawnVehicle`, `QBCore.Functions.SpawnVehicle` | `XEL.vehicles.takeOut(player, id)` for an owned one, `spawn_car` for any other |
| `vehiclekeys` | Nothing: cars can't be locked |

## A command, before and after

```lua
-- ESX, for comparison:
--   RegisterCommand('taxi', function(source)
--       local xPlayer = ESX.GetPlayerFromId(source)
--       if xPlayer.getMoney() >= 20 then
--           xPlayer.removeMoney(20)
--           TriggerClientEvent('esx:showNotification', source, 'Your taxi is coming.')
--       end
--   end)

XEL.registerCommand("taxi", { playersOnly = true }, function(ctx)
	if ctx.player:removeMoney("cash", 20, "Taxi") then
		ctx.player:notify("Your taxi is coming.", "success")
	else
		ctx.player:notify("You can't pay for a taxi.", "error")
	end
end)
```

## What can't be ported yet

- Scripts whose heart is in natives: handling, cameras, particles, scenes, peds that walk and talk, objects in the
  world.
- Clothes, barbers, tattoos: no script can change what someone wears.
- Car locks and keys, number plates on cars, ammunition.
- Exports of another resource that wait (a database, a callback): on FasterMP build 196 and later, resources of one
  side can call each other (`provide` and `call`, or `exports[res]:name()` in a FiveM resource), but such a call
  answers at once and can't wait. Rewrite what waits as events, or put the code in one resource.
- Discord webhooks and other web requests: scripts have no access to the internet.
- Databases of an ESX or QBCore server: XEL has no tool to bring characters over.

FasterMP can run some FiveM resources as they are, with a compatibility layer of its own
([what works](https://github.com/traidy2222/FasterMP/blob/main/docs/modding/fivem.md)). Such a resource can't load
XEL's SDK: to talk to XEL, give it a `resource.toml` and port it.

Check the licence of a script before you share your port of it, and name its author.
