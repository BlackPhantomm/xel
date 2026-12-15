# Internal contracts

How the pieces of XEL talk to each other. Script authors don't need this page: they use the
[SDK](../server-api.md). It is for people changing the core, the page or the SDK itself.

Platform: [sixm](https://github.com/traidy2222/sixm) build 192 or later. A resource is one sandboxed
Luau VM per side. There are no exports between resources, so everything below is events.

- Server `emit(name, ...)` reaches every server resource, in order, after the running handler. Players can't send these.
- Server `net.emit(id, name, ...)` reaches every client resource of that player.
- Client `net.emit(name, ...)` reaches every server resource. It is untrusted.
- Client `emit` stays in its own VM.

## 1. SDK to core (server)

| Event | Arguments | Meaning |
|---|---|---|
| `xel:rpc` | `resource, id, method, ...` | Call a core method. |
| `xel:rpc:<resource>` | `id, ok, ...` | The answer. `ok` false: the next value is the reason (a short code). |
| `xel:hello` | `resource` | A resource started and wants the current state. |
| `xel:sync:<resource>` | `version, players, shared` | The answer: every loaded player, and the shared data. |
| `xel:ready` | `version` | The core (re)started. Resources send `xel:hello` and their registrations again. |

## 2. Core to everyone (server)

`data` is the player mirror (section 4).

| Event | Arguments |
|---|---|
| `xel:playerLoaded` | `src, data` |
| `xel:playerUnloaded` | `src, data, reason` (`left`, `logout`) |
| `xel:playerUpdated` | `src, key, value` (one key of the mirror, whole value) |
| `xel:sharedUpdated` | `key, value` |
| `xel:moneyChanged` | `src, account, balance, delta, reason` |
| `xel:jobChanged` / `xel:gangChanged` | `src, new, old` |
| `xel:itemUsed` | `src, {name, slot, count, metadata}` |
| `xel:placeUsed` | `src, place` |
| `xel:playerDown` / `xel:playerRevived` | `src, {killer?, weapon}` / `src` |
| `xel:vehicleEntered` / `xel:vehicleLeft` | `src, vehicle, isDriver` / `src, vehicle` |
| `xel:weaponBlocked` | `src, target, weaponHash` |

## 3. Core to client

| Event | Arguments |
|---|---|
| `xel:client:load` | `data` (public mirror), `shared` |
| `xel:client:update` | `key, value` |
| `xel:client:shared` | `key, value` (jobs, gangs or items added while running) |
| `xel:client:unload` | |

`xel:client:hello` (client to server) asks for `xel:client:load` again, for a client resource that started late.

## 4. The player mirror

```
source, name, charId, citizenid, firstname, lastname, fullname, dob, sex, nationality,
group,
job  = { name, label, type, onDuty, grade = { level, name, label, salary, isBoss } },
gang = { name, label, grade = { level, name, label, isBoss } },
money = { cash, bank, dirty },
metadata = { hunger, thirst, isDead, ... },
items = { [itemName] = count }
```

## 5. Interface requests (any server resource to the xel_core client)

The SDK wraps these: `player:menu`, `player:input`, `player:confirm`, `player:notify`, `player:progress`.

| Event | Direction | Arguments |
|---|---|---|
| `xel:ui:notify` | to client | `{text, type, title?, ms?}` |
| `xel:ui:menu` | to client | `requestId, def` |
| `xel:ui:dialog` | to client | `requestId, def` |
| `xel:ui:progress` | to client | `requestId, {label, ms, cancel}` |
| `xel:ui:close` | to client | `requestId` |
| `xel:ui:result` | to server | `requestId, value` (nil or false: closed) |

## 6. The page (`resources/xel_core/ui`)

One transparent page over the game, full window. Plain HTML, CSS and JS: no build step, no CDN, no
remote font or image. Opened with `SendNUIMessage(message)`; answers with
`fetch('/route', {method:'POST', body: JSON.stringify(...)})`, which returns JSON `{ok, error?}`.

### Messages to the page (`event.data.action`)

| action | Fields |
|---|---|
| `init` | `locale` (flat string table, keys below), `currency` (`"$"`), `keys = {inventory, interact}` |
| `hud` | A patch: only changed fields. `visible, id, fullname, job, grade, onDuty, gang, cash, bank, dirty, hunger, thirst` |
| `notify` | `text, type` (`info`, `success`, `warning`, `error`), `title?`, `ms` |
| `prompt` | `visible, key, text` |
| `characters` | `open, max, canDelete, list = [{citizenid, fullname, dob, sex, job, cash, bank, lastPlayed}], models = {m:[{id,label}], f:[{id,label}]}` |
| `charactersError` | `text` |
| `inventory` | `open, player = Inv, other = Inv or null, nearby = [{id, name}]`. Sent again on each change. |
| `menu` | `open, id, title, subtitle?, items = [{label, description?, right?, disabled?, icon?}]` |
| `dialog` | `open, id, title, text?, confirm?, cancel?, fields = [Field]` (no field: a yes/no question) |
| `progress` | `open, id, label, ms, cancel` |
| `death` | `visible, seconds, fee, canRespawn` |

`Inv = {id, label, slots, weight, maxWeight, items = [{slot, name, label, count, weight, description, usable, metadata}]}` (weights in grams).
`Field = {name, label, type: "text"|"number"|"select"|"check", required?, min?, max?, placeholder?, default?, options?: [{value, label}]}`.

### Routes from the page

| Route | Body |
|---|---|
| `ready` | `{}` once the listeners are in place |
| `characterSelect`, `characterDelete` | `{citizenid}` |
| `characterCreate` | `{firstname, lastname, dob: "YYYY-MM-DD", sex: "m"|"f", nationality, model}` |
| `inventoryMove` | `{from: "player"|"other", fromSlot, to: "player"|"other", toSlot, count}` |
| `inventoryUse` | `{slot}` |
| `inventoryGive` | `{slot, count, target}` |
| `inventoryDestroy` | `{slot, count}` |
| `inventoryClose` | `{}` |
| `menuSelect` | `{id, index}` (from 1) |
| `menuClose`, `dialogClose`, `progressCancel` | `{id}` |
| `dialogSubmit` | `{id, values}` |
| `respawn` | `{}` |

The page also receives `{type: "sixm-controller", action}` with `up, down, left, right, accept, back,
secondary, tertiary` while it has focus.
