# xel_banking

Banks and cash machines. Players deposit, withdraw, send money to another character (also while they are
away), and look at their last movements.

## Places

| Type | What players do there |
|---|---|
| `bank` | Everything |
| `atm` | Deposit and withdraw only, up to `atmLimit` each time |

```text
/place add bank central Central bank
/place add atm harbour
```

More on putting places down: [Places](../xel_core/places.md).

## Configuration

`resources/xel_banking/config.luau`. After a change: `restart xel_banking`.

| Setting | Type | Default | What it does |
|---|---|---|---|
| `locale` | string | `"en"` | `"en"`, `"fr"`, or one you add to `Config.text` |
| `reach` | number | `5` | Metres. Someone who walks further away is done |
| `atmLimit` | number | `2000` | Most per operation at a cash machine. `0`: no limit. Not a daily limit: they can do it again |
| `transferMax` | number | `1000000` | Most per transfer. `0`: no limit |
| `history` | number | `20` | Movements shown, 200 at most |
| `dateFormat` | string | `"%d/%m %H:%M"` | How dates are written. `"%m/%d %I:%M %p"` for month first |
| `pause` | number | `1` | Seconds between two operations |
| `Config.text` | table | | Every text players read, by language |

## Good to know

- A transfer needs the other person's identifier: `/whoami` shows one's own.
- The name behind it is shown before the player confirms. So someone who knows an identifier can learn the name.
- There are no commands.

## For scripts

Banking is [`player:moveMoney`](../xel_core/server/player.md#movemoney),
[`player:transferMoney`](../xel_core/server/player.md#transfermoney) and
[`player:getTransactions`](../xel_core/server/player.md#gettransactions). The reason you give with a payment is
what players read in their movements.
