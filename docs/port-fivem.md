# Port a FiveM script with exports

FasterMP runs many FiveM Lua scripts as they are. XEL adds the roleplay layer: characters, money, items, jobs. A
script talks to that layer through `exports.xel_core:...`: nothing to copy into the resource, and the rest of the
script stays as its author wrote it. This is the way to reach XEL from a FiveM script.

Today the exports read: who a player is, their money, their job, what they carry. Exports that change things (give
money, take an item, set a job) are not there yet: [what has no export](#what-has-no-export) lists them.

## 1. Run it on FasterMP

The FasterMP part comes first, and is FasterMP's own:
[Porting from FiveM](https://github.com/traidy2222/FasterMP/blob/main/docs/modding/fivem.md). In short:

1. Put the folder in `resources/`. Its `fxmanifest.lua` stays; a `resource.toml` isn't needed.
2. In the server's console: `refresh`, then `start <name>`.
3. Read the console. If the server scripts use something FasterMP doesn't have, one line names all of it:
   `[name] its server scripts use what sixm doesn't have: ...`. The client scripts have such a line in the game's
   `F9` console.
4. Replace what is missing with FasterMP's own functions. That guide has the table, and `examples/fivem_port` and
   `examples/sixm_bridge` in FasterMP's repository show both ways.

## 2. Replace the framework calls

Then remove `ESX = exports['es_extended']:getSharedObject()` or `QBCore = exports['qb-core']:GetCoreObject()`, and
ask XEL instead. Each call answers at once.

```lua
local player = exports.xel_core:getPlayer(source)
if player and player.job.name == "police" and player.job.onDuty then
	print(player.fullname, player.money.cash, player.money.bank)
end
```

`getPlayer` gives a copy of the character, a table with the fields of the
[player object](xel_core/server/player.md#fields): `source`, `citizenid`, `firstname`, `lastname`, `fullname`,
`group`, `job`, `gang`, `money`, `metadata`, and `items`, which here is a count by name (`{bread = 2}`). It is a copy
of that moment: it has no functions, and writing to it changes nothing. Ask again when you need it again. `nil`: that
number plays no character yet.

Exports reach only the same side: a server script reaches the server's `xel_core`. If `xel_core` isn't running, the
call raises an error, as in FiveM.

### ESX and QBCore, and their exports

| ESX | QBCore | `exports.xel_core` |
|---|---|---|
| `ESX.GetPlayerFromId(src)` | `QBCore.Functions.GetPlayer(src)` | `getPlayer(src)`: a copy, or nil |
| `ESX.GetPlayerFromIdentifier(id)` | `QBCore.Functions.GetPlayerByCitizenId(cid)` | `getPlayerByCitizenId(cid)`, only while that character is played |
| `ESX.GetPlayers()` | `QBCore.Functions.GetPlayers()` | `getSources()`: the numbers of everyone who plays a character |
| `ESX.GetExtendedPlayers('job', 'police')` | | `getSources("police")`: numbers, not players |
| | `QBCore.Functions.GetDutyCount('police')` | `#getSources("police", true)` |
| `xPlayer.identifier` | `PlayerData.citizenid` | `getPlayer(src).citizenid` |
| `xPlayer.getName()` | `PlayerData.charinfo.firstname` | `.fullname`, `.firstname`, `.lastname` |
| `xPlayer.getMoney()` | `Player.Functions.GetMoney('cash')` | `.money.cash` |
| `xPlayer.getAccount('bank').money` | `Player.Functions.GetMoney('bank')` | `.money.bank` |
| `xPlayer.getAccount('black_money').money` | | `.money.dirty` |
| `xPlayer.getInventoryItem('bread').count` | `Player.Functions.GetItemByName('bread').amount` | `getItemCount(src, "bread")`: 0 when none |
| `xPlayer.job.name`, `xPlayer.job.grade` | `PlayerData.job.name`, `PlayerData.job.grade.level` | `.job.name`, `.job.grade.level` |
| `grade_name == 'boss'` | `PlayerData.job.isboss` | `.job.grade.isBoss` |
| | `PlayerData.job.onduty` | `.job.onDuty` |
| | `PlayerData.gang.name` | `.gang.name`, `.gang.grade.level` |
| `xPlayer.getMeta('k')` | `PlayerData.metadata['k']` | `.metadata.k` |
| `xPlayer.getGroup()` | `QBCore.Functions.HasPermission(src, 'admin')` | `.group`, or `hasPermission(src, "command.setjob")` |

### What has no export

These have no export yet. Don't look for a way round them through XEL's events: those are the core's own and change
between versions.

| ESX / QBCore | Today |
|---|---|
| `addMoney`, `removeMoney`, `AddMoney`, `RemoveMoney`, `setAccountMoney` | No export yet |
| `addInventoryItem`, `removeInventoryItem`, `AddItem`, `RemoveItem`, `canCarryItem` | No export yet |
| `setJob`, `SetJob`, `SetJobDuty`, `SetGang`, `setMeta`, `SetMetaData` | No export yet |
| `ESX.RegisterUsableItem`, `QBCore.Functions.CreateUseableItem` | No export yet |
| `ESX.ShowNotification`, `QBCore:Notify` | No export yet. FasterMP's `chat:addMessage`, or its notices: see its guide |
| `ESX.GetPlayerData()`, `QBCore.Functions.GetPlayerData()` in the game | No export in the game: ask your server script by event |
| Job menus, `qb-target` actions | No export yet |
| `ESX.RegisterServerCallback`, `QBCore.Functions.CreateCallback` | Not XEL's: FiveM's own `TriggerServerEvent` and `TriggerClientEvent` work on FasterMP |

### Every export of the server

| Export | Answer |
|---|---|
| `getPlayer(source)` | The character they play, as above, or nil |
| `getPlayerByCitizenId(citizenid)` | The same, if that character is being played |
| `getSources(job?, onDuty?)` | The numbers of everyone playing a character, or only those with that job, or only those on duty |
| `getItemCount(source, item)` | How many of an item they carry |
| `hasPermission(source, permission)` | Whether their staff group allows it, such as `"command.setjob"` |
| `getPlaces(type?)` | The [places](xel_core/places.md), or those of one type |
| `weapons()` | XEL's weapon names, with the platform's number of each |
| `vehicleModels()` | Every vehicle of [`config/vehicles.luau`](xel_core/configuration/vehicles.md): name -> `{model, label}` |
| `interaction()` | `"native"` or `"menus"`: [how players reach actions](xel_core/interaction.md) |
| `isReady()`, `version()` | Whether the core has started, and which version it is |
| `gesture(source, name)` | Plays a gesture of [`config/anims.luau`](xel_core/configuration/anims.md), such as `"eat"` |
| `vehicleHud(source, values)` | Fuel, a seatbelt and the like on someone's [speedometer](xel_core/speedometer.md#from-your-own-script) |
| `holdLooks(object, on)` | For a script that tries colours and parts on an owned vehicle: see [Writing a script](getting-started/scripting.md#without-the-sdk) |
| `fillWheel(source)` | Fills their weapon wheel again from their pockets, after their game lost weapons XEL didn't take |

The same names answer `call("xel_core", name, ...)` in a FasterMP resource. In the player's game, `xel_core` has a
few exports for pages and prompts of your own, such as `menuOpen` and `task`: see
[client functions](xel_core/client/functions.md).

## 3. An example, before and after

A QBCore corner-selling script starts a sale only with two police officers on duty and something to sell. Before:

```lua
local QBCore = exports['qb-core']:GetCoreObject()

RegisterCommand('cornersell', function(source)
	local Player = QBCore.Functions.GetPlayer(source)
	if not Player then
		return
	end
	if QBCore.Functions.GetDutyCount('police') < 2 then
		TriggerClientEvent('QBCore:Notify', source, 'Not enough police in town.', 'error')
		return
	end
	local bags = Player.Functions.GetItemByName('weed')
	if not bags or bags.amount < 1 then
		TriggerClientEvent('QBCore:Notify', source, 'You have nothing to sell.', 'error')
		return
	end
	TriggerClientEvent('cornersell:start', source)
end, false)
```

After. The first line is gone, three calls changed, and the messages go through FasterMP's chat:

```lua
local function tell(source, text)
	TriggerClientEvent('chat:addMessage', source, { args = { text } })
end

RegisterCommand('cornersell', function(source)
	if not exports.xel_core:getPlayer(source) then
		return -- no character yet
	end
	if #exports.xel_core:getSources('police', true) < 2 then
		return tell(source, 'Not enough police in town.')
	end
	if exports.xel_core:getItemCount(source, 'weed') < 1 then
		return tell(source, 'You have nothing to sell.')
	end
	TriggerClientEvent('cornersell:start', source)
end, false)
```

The sale itself, the part that takes the weed and pays, needs exports that change things: [not there
yet](#what-has-no-export).

## 4. What won't work yet

From [FasterMP's guide](https://github.com/traidy2222/FasterMP/blob/main/docs/modding/fivem.md), and from XEL:

- **ESX, QBCore and ox_lib themselves** don't run. Their calls have to be replaced, as above.
- **Databases.** `MySQL.*` and `exports.oxmysql` work on the resource's own database, not on a MySQL server. Never on
  XEL's tables: characters, money and items are the core's. Your own data:
  [Database](xel_core/database.md#your-own-data).
- **`stream/`**: the script's own cars, clothes and maps aren't loaded; only texture files are.
- **JavaScript and C# scripts** don't run, only Lua.
- **Natives** that FasterMP hasn't got: its guide has the table of what to use instead.
- **Another game.** Car names, models and coordinates of a FiveM script mean nothing here. Take a car from the list of
  FasterMP's [`car` resource](https://github.com/traidy2222/FasterMP/blob/main/apps/sixm-server/resources/car/server.luau),
  or from XEL's [vehicle names](xel_core/configuration/vehicles.md). Every saved position needs a new one, taken in
  game.
- Changes to money, items and jobs, as said above, and the rest of [what can't be ported yet](from-fivem.md#what-cant-be-ported-yet).

## The SDK

Older resources carry a copy of XEL's SDK, `xel.luau`, which still works: see [Writing a script](getting-started/scripting.md).

Check the licence of a script before you share your port of it, and name its author.
