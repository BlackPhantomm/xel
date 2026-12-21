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

### The game's own cash machines

With `gameAtms = true`, every cash machine the world has opens the `atm` menu, with no place to put down. The prompt
shows when a player stands at one. It needs a FasterMP game with `atm.near` (build 197 and later): on older games
nothing shows. Switch the game's own machines off in server.toml, so its money can't come out of them:

```toml
block_atms = true
```

The server can't check that a machine is really where a player's game says it is. It only lets them move their own
money there, up to `atmLimit`, standing within `gameAtmReach` of that spot. A player with a changed game could use a
cash machine anywhere they stand. Leave `gameAtms` off if that matters to you, and put `atm` places down instead.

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
| `gameAtms` | boolean | `false` | The game's own cash machines open the `atm` menu. Needs FasterMP build 197 or later |
| `gameAtmReach` | number | `2.5` | Metres a player may stand from the machine their game found |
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
