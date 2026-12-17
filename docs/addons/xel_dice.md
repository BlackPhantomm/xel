# xel_dice

Dice and a coin. The server draws, and those nearby read the result in their chat, as an action of your character.

## Commands

### /roll

```text
/roll [dice]
```

Rolls dice. `2d6` is two dice of six sides, `d20` one of twenty. Alone: one die of six sides. With several dice, each one is
shown, and their sum.

**Who may:** everyone who is up and has their hands free

**Example:** `/roll 2d6`

### /coin

```text
/coin
```

Tosses a coin: heads or tails.

**Who may:** everyone who is up and has their hands free

## Configuration

`resources/xel_dice/config.luau`. After a change: `restart xel_dice`.

| Setting | Type | Default | What it does |
|---|---|---|---|
| `locale` | string | `nil` | `nil`: the language of `xel_core`. Or one of `Config.text` |
| `range` | number | `20` | Metres around that read it |
| `dice` | string | `"1d6"` | What `/roll` alone rolls |
| `maxDice` | number | `10` | Dice at once |
| `maxSides` | number | `100` | Sides of a die |
| `pause` | number | `2` | Seconds between two throws of the same player |
| `color` | list | `{ 98, 92, 190 }` | Behind the word "Dice": red, green and blue, from 0 to 255 |
| `log` | boolean | `true` | Writes each throw in the server's console |
| `Config.text` | table | | Every text players read, by language |

## Good to know

- A real throw has the mark "Dice" or "Coin" in front. Someone who writes a result with [`/me`](xel_chat.md#me) hasn't got it.
- Where the chat's page can't open and the chat is plain text, the mark isn't shown: the server's console has every throw.
