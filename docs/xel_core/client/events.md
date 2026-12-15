# Client events

In the player's game, listen with [`XEL.on`](functions.md#on). They are about this player only. The
arguments are not those of the [server's events](../server/events.md) of the same name.

| | |
|---|---|
| Coming and going | [`playerLoaded`](#playerloaded), [`playerUnloaded`](#playerunloaded) |
| Changes | [`playerUpdated`](#playerupdated), [`jobChanged`](#jobchanged), [`gangChanged`](#gangchanged), [`moneyChanged`](#moneychanged) |

### playerLoaded

```luau
XEL.on("playerLoaded", fn: (data: PlayerData) -> ())
```

The character is there, and `XEL.shared` is filled in.

**Parameters**

- `data`: `table`. The same as `XEL.player`

**Example**

```lua
XEL.on("playerLoaded", function(data)
	XEL.notify("Welcome, " .. data.firstname .. ".")
end)
```

### playerUnloaded

```luau
XEL.on("playerUnloaded", fn: (data: PlayerData) -> ())
```

Back to the list of characters. `XEL.player` is already `nil`.

**Parameters**

- `data`: `table`. What it was

**Example**

```lua
XEL.on("playerUnloaded", function(data)
	map.marks(nil)
end)
```

### playerUpdated

```luau
XEL.on("playerUpdated", fn: (key: string, value: any, old: any) -> ())
```

One field changed.

**Parameters**

- `key`: `string`. `job`, `gang`, `group`, `money`, `metadata` or `items`
- `value`: `any`. The whole new field
- `old`: `any`. What it was

**Example**

```lua
XEL.on("playerUpdated", function(key, value)
	if key == "metadata" and value.cuffed then
		XEL.notify("You are in handcuffs.")
	end
end)
```

### jobChanged

```luau
XEL.on("jobChanged", fn: (new: Job, old: Job) -> ())
```

A new job, a new grade, or duty on or off.

**Parameters**

- `new`: `table`. The job now
- `old`: `table`. The job before

**Example**

```lua
XEL.on("jobChanged", function(new, old)
	if new.onDuty ~= old.onDuty then
		XEL.notify(new.onDuty and "On duty" or "Off duty")
	end
end)
```

### gangChanged

```luau
XEL.on("gangChanged", fn: (new: Gang, old: Gang) -> ())
```

A new gang, or a new grade in it.

**Parameters**

- `new`: `table`. The gang now
- `old`: `table`. The gang before

**Example**

```lua
XEL.on("gangChanged", function(new)
	XEL.notify("You are with: " .. new.label)
end)
```

### moneyChanged

```luau
XEL.on("moneyChanged", fn: (new: Accounts, old: Accounts) -> ())
```

Money came or went.

**Parameters**

- `new`: `table`. All three accounts now: `{cash, bank, dirty}`
- `old`: `table`. All three before

**Example**

```lua
XEL.on("moneyChanged", function(new, old)
	if new.cash > old.cash then
		XEL.notify("+" .. XEL.money(new.cash - old.cash))
	end
end)
```
