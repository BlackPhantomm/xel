# xel_jobs

The working side of the police and the ambulance: duty, handcuffs, searches, fines, licences, the armoury,
reviving and treating people, and calls for help.

Commands go by the `type` of a job (`law`, `medical`) in
[`config/jobs.luau`](../xel_core/configuration/jobs.md), not by its name. A second police force with
`type = "law"` has them too. Apart from `/duty` and `/call911`, all of them need the person to be **on duty**.

## Commands

`<player>` is a number, an identifier or the start of a first name: see
[Commands](../xel_core/commands.md).

### /duty

```text
/duty
```

On or off duty. Salaries and the commands below go by it.

**Who may:** anyone with a job, except those in `duty.never`

### /cuff

```text
/cuff <player>
```

Puts someone next to you in handcuffs. You need handcuffs; they aren't used up. What that does is
[below](#handcuffs).

**Who may:** `law`, from grade `cuffs.grade`

**Example:** `/cuff 12`

### /uncuff

```text
/uncuff <player>
```

Takes them off.

**Who may:** `law`, from grade `cuffs.grade`

### /search

```text
/search <player>
```

Opens the pockets of someone next to you. What you take is gone from them.

**Who may:** `law`, from grade `search.grade`

### /fine

```text
/fine <player> <amount> [reason]
```

Asks someone next to you to pay. If they accept, the money goes to the officer's company account. They can
refuse.

**Who may:** `law`, from grade `fine.grade`

**Example:** `/fine 12 250 Parked on the beach`

### /licence

```text
/licence give <player> <type>
/licence remove <player> <type>
```

Gives or takes a licence, from any distance: `weapon`, `driver`, `bike` or `truck`.

**Who may:** `law`, from the grade of the licence (2 for `weapon`, 1 for `driver`)

**Example:** `/licence give 12 weapon`

### /rescue

```text
/rescue [player]
```

Brings back someone who is down, next to you; the closest one if you name nobody. Takes a defibrillator, which
stays, or a first aid kit, which is used up. Using a defibrillator from the inventory does the same.

**Who may:** `medical`, from grade `rescue.grade`

### /treat

```text
/treat <player>
```

Full health for someone next to you who isn't down. `me` works. Uses up a bandage or a first aid kit.

**Who may:** `medical`, from grade `treat.grade`

### /call911

```text
/call911 <text>
```

Reaches the police and the ambulance on duty, with how far you are and in which direction. Works while you are
down too.

**Who may:** everyone

**Example:** `/call911 Car crash, two people hurt`

## Places

| Type | What players do there |
|---|---|
| `duty` | Go on or off duty |
| `armoury` | Take equipment for their job, free, up to what one person may carry |

| Setting | For | What it does |
|---|---|---|
| `job` | both | Only people with this job see it |
| `stock` | `armoury` | Which list of `armouries` it hands out. Without it, the one with the name of the player's job |

```text
/place add duty station Front desk
/place set 6 job police
/place add armoury station Armoury
/place set 7 job police
```

More on putting places down: [Places](../xel_core/places.md).

## Configuration

`resources/xel_jobs/config.luau`. After a change: `restart xel_jobs`. A `grade` is always the lowest grade
allowed, from 0. Times called `ms` are in thousandths of a second.

| Setting | Type | Default | What it does |
|---|---|---|---|
| `locale` | string | `"en"` | `"en"`, `"fr"`, or one you add to `Config.text` |
| `reach` | number | `3` | Metres between two people, for anything one does to the other |
| `duty.command` | boolean | `true` | `/duty` works anywhere. `false`: only at a `duty` place |
| `duty.never` | table | `{ unemployed = true }` | Jobs without duty |
| `duty.pause` | number | `10` | Seconds between two changes |
| `cuffs.grade`, `cuffs.item`, `cuffs.ms` | | `0`, `"handcuffs"`, `2500` | Who may handcuff, what it takes, how long |
| `search.grade`, `search.ms` | number | `0`, `4000` | Who may search, how long |
| `fine.grade` | number | `0` | Who may fine |
| `fine.max` | number | `10000` | The largest fine |
| `fine.accounts` | list | `{ "bank", "cash" }` | Where it is taken, tried in this order |
| `fine.pause` | number | `10` | Seconds between two fines by one officer |
| `licences` | table | `weapon`, `driver`, `bike`, `truck` | The licences that exist, each with the `grade` that may give it. For a new one, add a line here and its name in `Config.text` |
| `armouries` | table | `police`, `ambulance` | What an armoury hands out, by list (below) |
| `rescue.grade`, `rescue.ms` | number | `0`, `8000` | Who may bring someone back, how long |
| `rescue.items` | list | `defib` (kept), `medkit` | What it takes: the first of these they carry. `keep = true`: not used up |
| `treat.grade`, `treat.ms` | number | `0`, `4000` | Who may treat, how long |
| `treat.items` | list | `bandage`, `medkit` | What it takes |
| `dispatch.command` | string | `"call911"` | What one types to call for help |
| `dispatch.call` | list | `{ "law", "medical" }` | Types of jobs that get those calls |
| `dispatch.down` | list | `{ "medical" }` | Types of jobs told when someone goes down. `{}`: nobody |
| `dispatch.pause` | number | `20` | Seconds between two calls by one player |
| `dispatch.length` | number | `150` | Characters in a call |
| `dispatch.ms` | number | `12000` | How long the notice stays. It is in the chat too |
| `Config.text` | table | | Every text players read, by language |

### armouries

```lua
Config.armouries.sheriff = {
	job = "sheriff",
	items = {
		{ name = "handcuffs", grade = 0, max = 2 },
		{ name = "bandage", grade = 0, max = 10, count = 5 },
		{ name = "pistol", grade = 1, max = 1 },
	},
}
```

| In a list | What it does |
|---|---|
| `job` | Who it is for |
| `items` | Each with a `name`, a `grade`, a `max` (how many one person may carry) and a `count` (how many come at a time, 1 if you leave it out) |

Everything handed out is a line in the console.

## Handcuffs

`cuffed` is a mark on the character. It is saved, so leaving and coming back doesn't remove it.

| In handcuffs, someone can't | They still can |
|---|---|
| Open their inventory, use, move or give an item | Walk, drive and fight |
| Use a bank, a shop, a garage or any other place | |
| Hand over cash, use the police and ambulance commands | |

The platform gives a server no way to hold a player still: see [limits](../limits.md). Other scripts can read
the mark and act on it:

```lua
XEL.on("vehicleEntered", function(player, vehicle, isDriver)
	if isDriver and player:getMeta("cuffed") then
		print(player.fullname .. " drives off in handcuffs, plate " .. vehicle.plate)
	end
end)
```

## For scripts

| Metadata | What it is |
|---|---|
| `cuffed` | `true` in handcuffs |
| `licences` | `{weapon = true, driver = true}` |

When someone goes down, the ambulance on duty is told by itself. To call for help from a script, tell the
people on duty yourself:

```lua
for _, medic in XEL.getPlayersByJob("ambulance", true) do
	medic:notify("The alarm of the pharmacy rings.", "warning", 12000)
end
```
