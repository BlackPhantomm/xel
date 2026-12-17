# Interface

What players have on screen, and how a script puts something there without writing any HTML.

XEL has one page over the game. It works with the mouse, the keyboard and a controller.

## What the screens do

| Screen | What it is for |
|---|---|
| Characters | Choosing, making and deleting a character, when they arrive and after `/logout` |
| Status | Carries on the game's own: money, dirty money and job beside the game's money, hunger and thirst with its bars. Like the game's, it shows only what changes or runs low; holding a key shows everything, the player's number included. This is a [setting](configuration/main.md#hud) |
| [Speedometer](speedometer.md) | In a vehicle: speed, fuel, lights, what is wrong |
| Inventory | Pockets, and a [stash](inventory.md#stashes) beside them: use, move, split, give, destroy |
| Prompt | The key to press at a [place](places.md), and what it does |
| Menu and form | What scripts ask, with the functions below |
| Progress bar | Something that takes time |
| Messages | News from the server and from scripts. The same message twice is counted, not repeated |
| Down | How long until they may give up, what it costs, and the button to go to the hospital |

![The list of characters](../images/characters.jpg)

Colours, corners, name and logo are settings: see [theme](configuration/main.md#theme). So are the
[keys](configuration/main.md#keys).

**Without the page.** A player's game may not be able to show it (no WebView2, some Linux setups). Then menus
and forms appear as text, worked with the keys; characters are chosen with
[`/char`](commands.md#char); messages are drawn by the platform. Only the inventory doesn't open.

## Asking something

One menu, form or question is open at a time, and one progress bar. A newer one replaces it, and the script that asked
first gets `nil` (or `false`).

Each of these waits for the player. That can take minutes: they may have walked away, spent their money or
left. **Look again at whatever matters when it returns.** See
[things change while you wait](../getting-started/scripting.md#things-change-while-you-wait).

What comes back was checked on the server: a player can't choose a row you disabled or type a number outside
your limits, even with a modified game.

### menu

```luau
player:menu(def: MenuDef): (any, MenuItem?)
```

Waits. A list to choose from.

**Parameters**

- `def`: `table`. See below

**Returns**

- The `value` of the chosen item, or its place in the list (from 1) when it has none
- The item itself, as you gave it
- `nil` when they close it, when time runs out, or for someone who is away

| In `def` | Type | Meaning |
|---|---|---|
| `title` | string | Needed |
| `subtitle` | string | A line under it |
| `items` | list | Needed |
| `at` | number | The row it opens on, from 1. For a menu you open again after each choice |
| `timeout` | number | Seconds before it closes by itself (900) |

| In an item | Type | Meaning |
|---|---|---|
| `label` | string | Needed |
| `value` | any | What the menu returns |
| `description` | string | A second line |
| `right` | string | At the end of the row: a price, a count |
| `icon` | string | One of the [icons](#icons) |
| `disabled` | boolean | Shown, can't be chosen |
| `onSelect` | function | `function(player, item)`, called first when it is chosen |

Keep a menu under about 200 rows: the platform refuses a message to the page over 32 KB.

**Example**

```lua
XEL.registerCommand("drinks", { playersOnly = true }, function(ctx)
	local choice = ctx.player:menu({
		title = "Drinks",
		items = {
			{ label = "Water", right = XEL.money(4), icon = "water", value = "water" },
			{ label = "Coffee", right = XEL.money(6), icon = "coffee", value = "coffee" },
		},
	})
	if choice then
		ctx.reply("You chose " .. choice)
	end
end)
```

### input

```luau
player:input(def: FormDef): { [string]: any }?
```

Waits. A form with one or more fields.

**Parameters**

- `def`: `table`. See below

**Returns**

- A table of values by field name. A field left empty is missing from it
- `nil` when they cancel, when time runs out, or when a value is wrong

| In `def` | Type | Meaning |
|---|---|---|
| `title` | string | Needed |
| `fields` | list | Needed |
| `text` | string | A line above the fields |
| `confirm`, `cancel` | string | The words on the buttons |
| `timeout` | number | Seconds before it closes by itself (900) |

| In a field | Type | Meaning |
|---|---|---|
| `name` | string | The key in the result. Needed |
| `label` | string | What the player reads |
| `type` | string | `"text"` (the default), `"number"`, `"select"` or `"check"` |
| `required` | boolean | Can't be left empty |
| `min`, `max` | number | A number's limits, or a text's length (200 at most unless you give `max`) |
| `decimals` | boolean | For a number: accepts 1.5. Otherwise whole numbers only |
| `default` | any | What is filled in at first |
| `placeholder` | string | A hint in an empty field |
| `options` | list | For `select`: `{value, label}` each |

A `check` is always `true` or `false` in the result. `required` on it is only looked at by the player's
game: if it matters, test it yourself.

**Example**

```lua
XEL.registerPlaceType("postbox", { label = "Post box", prompt = "Write a letter" }, function(player)
	local form = player:input({
		title = "A letter",
		fields = {
			{ name = "text", label = "Your words", required = true, max = 120 },
			{ name = "speed", label = "Stamp", type = "select", default = "slow", options = {
				{ value = "slow", label = "Slow" },
				{ value = "fast", label = "Fast" },
			} },
		},
	})
	if form then
		print(player.fullname .. " wrote: " .. form.text)
	end
end)
```

### confirm

```luau
player:confirm(title: string, text: string?): boolean
```

Waits. A question with yes and no.

**Parameters**

- `title`: `string`. The question
- `text`: `string?`. More about it

**Returns**

- `true` only for yes. No answer within 60 seconds counts as no

**Example**

```lua
XEL.registerUsableItem("weed", function(player)
	if player:confirm("Throw it away?", "Nobody will know.") then
		player:removeItem("weed", 1)
	end
end)
```

### progress

```luau
player:progress(def: ProgressDef): boolean
```

Waits. A bar that fills while the player does something. They can walk and act meanwhile: check their
position again when it returns.

This one has no version with a function as last argument.

**Parameters**

- `def`: `table`. `label` (what they read), `ms` (how long, in thousandths of a second), `cancel` (`false`:
  without a button to stop it), `stop` (a function, looked at five times a second: the bar goes at once, and gives
  `false`, when it returns `true`, for example when they moved)

**Returns**

- `true` when it reached the end. `false` when it was stopped, when their game said "done" too early, or
  when it said nothing for 5 seconds after the end

**Example**

```lua
XEL.registerPlaceType("orangetree", { label = "Orange tree", prompt = "Pick oranges" }, function(player, place)
	if player:progress({ label = "Picking", ms = 4000 }) and player:isNear(place, 5) then
		player:addItem("orange", math.random(1, 3))
	end
end)
```

## Saying something

### notify

```luau
player:notify(text: string, type: string?, ms: number?)
```

A message. Doesn't wait, and does nothing for someone who is away.

**Parameters**

- `text`: `string`. What they read
- `type`: `string?`. `"info"` (the default), `"success"`, `"warning"` or `"error"`
- `ms`: `number?`. How long it stays (5000)

**Example**

```lua
XEL.on("playerLoaded", function(player)
	player:notify("The market is open until six.", "info", 10000)
end)
```

## Icons

For the `icon` of a menu row: `parcel`, `water`, `drop`, `food`, `bread`, `coffee`, `beer`, `phone`, `radio`,
`card`, `id`, `key`, `cash`, `bank`, `bandage`, `medkit`, `pills`, `pick`, `tool`, `toolbox`, `gun`,
`knife`, `ammo`, `bag`, `paper`, `fuel`, `fish`, `fruit`, `smoke`, `ring`, `shirt`, `leaf`, `ore`, `rope`,
`mask`, `light`, `rifle`, `club`, `bomb`, `flame`, `cuffs`, `binoculars`, `car`, `person`, `people`,
`home`, `shop`, `gear`, `pin`, `star`, `clock`, `lock`, `trash`, `plus`, `check`, `cross`, `info`, `alert`,
`left`, `right`, `wallet`, `work`, `move`, `split`, `send`.

An item in the inventory gets one of these from its name: anything with `fish` in it gets the fish. There is
no setting for it.
