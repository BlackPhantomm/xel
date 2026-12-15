# xel_template

The smallest complete script: one item, one place, one command, and one question from the player's game to the
server. It is there to be copied. It doesn't start by itself.

## Making your own from it

1. Copy `resources/xel_template` to `resources/my_script`. Letters, digits, `-` and `_` only.
2. In its `resource.toml`, take out the line `autostart = false`.
3. In the server's console: `refresh`, then `start my_script`. After each change: `restart my_script`.
4. Change it piece by piece. The [scripting guide](../getting-started/scripting.md) goes further.

| File | |
|---|---|
| `resource.toml` | Which files run, and where. `xel.luau` comes first in both lists |
| `xel.luau` | The SDK. Don't edit it |
| `config.luau` | Settings, and every text players read |
| `server.luau` | What decides |
| `client.luau` | What runs in each player's game. Without one, take `client_scripts` out too |

## What the example does

| | |
|---|---|
| The item `flyer` | Using it shows what it says |
| The place `flyerstand` | `/place add flyerstand first`, then press the key there to buy a flyer |

## Commands

### /giveflyer

```text
/giveflyer <player>
```

Hands a flyer to someone next to you.

### /flyercount

```text
/flyercount
```

How many were taken: the player's game asks, the server answers.

## Configuration

| Setting | Type | Default | What it does |
|---|---|---|---|
| `locale` | string | `"en"` | `"en"` or `"fr"` |
| `price` | number | `2` | Of one flyer |
| `reach` | number | `5` | Metres |
| `Config.text` | table | | Every text players read, by language |
