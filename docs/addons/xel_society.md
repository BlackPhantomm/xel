# xel_society

The boss's side of a company: its money, its staff, hiring. For anyone whose grade has `isBoss = true` in
[`config/jobs.luau`](../xel_core/configuration/jobs.md).

- See the company account, pay in, take out (jobs with `society = true`).
- List the staff, connected or not. Change a grade, dismiss someone.
- Offer a job to someone standing close. They are asked, and can say no.

A boss acts only on people **below** their own grade, and can only give grades below their own. To name another
boss, use [`/setjob`](../xel_core/commands.md#setjob).

## Commands

### /company

```text
/company
```

Opens the menu from anywhere.

**Who may:** bosses

## Places

| Type | What players do there |
|---|---|
| `office` | The boss opens the menu |

| Setting | What it does |
|---|---|
| `job` | Whose office it is. Without it, any boss can use it for their own company |

```text
/place add office police Police office
/place set 5 job police
```

More on putting places down: [Places](../xel_core/places.md).

## Configuration

`resources/xel_society/config.luau`. After a change: `restart xel_society`.

| Setting | Type | Default | What it does |
|---|---|---|---|
| `locale` | string | `"en"` | `"en"`, `"fr"`, or one you add to `Config.text` |
| `command` | string | `"company"` | The name of the command. `nil`: only in an office |
| `reach` | number | `5` | Metres. A boss who walks further from the office is done |
| `hireDistance` | number | `5` | Metres: how close someone must be to get a job offer |
| `accounts` | list | `{ "bank", "cash" }` | The boss's own accounts that money goes to and comes from |
| `jobless` | table | `unemployed`, grade 0 | What someone dismissed becomes |
| `hireGrade` | number | `0` | The grade a new member starts at |
| `pause` | number | `1` | Seconds between two operations |
| `offerPause` | number | `10` | Seconds between two job offers |
| `Config.text` | table | | Every text players read, by language |

## For scripts

The company account is a [shared account](../xel_core/server/functions.md#shared-accounts) with the name of the
job:

```lua
XEL.registerUsableItem("repairkit", function(player)
	if player:hasJob("mechanic") and player:removeItem("repairkit", 1) then
		XEL.society.add("mechanic", 120, "Repair by " .. player.fullname)
	end
end)
```
