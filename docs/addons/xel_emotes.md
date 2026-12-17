# xel_emotes

Gestures: 337 poses the people of the game take in the street, for players. Dancing, sitting, lying down, leaning, phoning,
working out, working.

They play on the whole body, so walking ends them. Everyone around sees them.

**[The list of all of them](xel_emotes-list.md)**, by group, with the command of each.

::: warning New
The names come from a public list of the game's clips. Only a few were tried in the game. If one does nothing, leave it out
with `hidden` and [tell us](https://github.com/xel-framework/xel/issues).
:::

## Commands

### /emotes

```text
/emotes
```

The menu: by group, by a word, or among their last ones. It stays open, so that one can try several in a row.

**Who may:** everyone

### /e

```text
/e [name]
```

Plays one by its name, which the menu shows under each label and the [list](xel_emotes-list.md) gives. `/e stop` ends it. `/e` alone opens the menu.

**Who may:** everyone

**Example:** `/e dance_rock_high`

## Good to know

- Nothing plays in a vehicle, in handcuffs or on the ground.
- Sitting on a chair or a bench, and leaning: stand where the character should be, with the seat or the wall behind. The game
  doesn't look for one.
- What belongs in the hand (a broom, a cigarette) isn't shown.
- Some poses exist for one sex only. Everyone can play them.

## Settings

`resources/xel_emotes/config.luau`. After a change: `restart xel_emotes`.

| Setting | Type | Default | What it does |
|---|---|---|---|
| `locale` | string | `nil` | `nil`: the language of `xel_core`. Or one of `Config.text` |
| `menuKey` | string | `""` | A key that opens the menu, such as `"f5"`. Empty: only the command |
| `stopKey` | string | `"x"` | Ends the gesture |
| `recent` | number | `6` | How many of their last ones are at the top of the menu. `0`: none |
| `hidden` | list | `{}` | Groups or names left out, such as `{ "smoke", "lie_passedout" }` |
| `Config.text` | table | | Every text players read, by language |

## Changing the list

`resources/xel_emotes/emotes.luau`. A row is a name, a group, the place in the game's library, the words of its label, and
`"m"` or `"f"` when the game has it for one sex only:

```lua
Emotes = {
	{ "sit_smoke", "ground", "sit@ground@smoke", "smoke" },
}
```

The words are in `EmoteWords`, at the end of the same file, in each language.

What people do while eating, drinking or lying on the ground is in the core: see
[gestures](../xel_core/configuration/anims.md).
