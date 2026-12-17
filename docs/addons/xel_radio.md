# xel_radio

The radio, in writing. Everyone who carries a `radio` item and is on the same frequency reads what is said on it, wherever
they are. Those next to the speaker hear it as ordinary speech.

With the default setup the radio is sold in the general shop, and the police and the ambulance get theirs at the armoury.

## Commands

### /radio

```text
/radio [frequency]
```

Turns the radio to a frequency. `/radio off` turns it off. `/radio` alone says where it is. Using the `radio` item opens a form
that does the same.

**Who may:** everyone with a radio on them

**Example:** `/radio 98.5`

### /rt

```text
/rt <text>
```

Speaks on the radio.

**Who may:** everyone whose radio is on

**Example:** `/rt On my way`

## Reserved frequencies

At the end of `config.luau`, `Config.reserved`. With the default setup: 1 to 1.9 for the police, 2 to 2.9 for the ambulance,
3 to 3.9 for both. Only people on duty can be on them.

```lua
Config.reserved = {
	{ from = 1, to = 1.9, jobs = { "law" } },
	{ from = 40, to = 40, jobs = { "taxi" } },
}
```

| In a line | Type | What it does |
|---|---|---|
| `from`, `to` | number | The first and the last frequency, both included |
| `jobs` | list | Names of [jobs](../xel_core/configuration/jobs.md), or types such as `"law"` for every police force |

## Configuration

`resources/xel_radio/config.luau`. After a change: `restart xel_radio`. Every radio is off then.

| Setting | Type | Default | What it does |
|---|---|---|---|
| `locale` | string | `nil` | `nil`: the language of `xel_core`. Or one of `Config.text` |
| `item` | string | `"radio"` | The item one needs |
| `min`, `max` | number | `1`, `999.9` | The lowest and the highest frequency |
| `names` | boolean | `true` | The character's name on the radio. `false`: only the frequency |
| `aloud` | number | `10` | Metres around at which the speaker is heard. `0`: not at all |
| `length` | number | `200` | Characters in one line |
| `pause` | number | `1` | Seconds between two lines of the same player |
| `onDuty` | boolean | `true` | Reserved frequencies only for people on duty. `false`: for everyone in the job |
| `log` | boolean | `true` | Writes what is said in the server's console |
| `Config.reserved` | list | | [Reserved frequencies](#reserved-frequencies) |
| `Config.text` | table | | Every text players read, by language |

## Good to know

- The radio goes off when its owner loses the item, leaves, changes character, or may no longer be on a reserved frequency.
- A frequency that isn't reserved is open to all: anyone who guesses it listens in.
- Nobody uses a radio in handcuffs or on the ground. [`/call911`](xel_jobs.md#call911) works on the ground.
- This is text. Voice on the radio isn't part of it.
