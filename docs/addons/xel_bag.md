# xel_bag

Takes somebody's [bag](../xel_core/inventory.md#bags) off them, with everything in it. The bag itself is part of `xel_core`.

| From whom | How |
|---|---|
| Hands up (`/e handsup`), tied up, cuffed or down | Stand next to them, look at them, press the key of places |
| Anyone, from behind | The same, behind their back. They are warned, and keep it when they turn round or get away |
| A bag on the ground | Look into it or take it: `xel_core` does that, without this resource |

Who already carries a bag can't take another. The server works out who stands where and who looks at whom.

## Configuration

`resources/xel_bag/config.luau`. After a change: `restart xel_bag`.

| Setting | Type | Default | What it does |
|---|---|---|---|
| `locale` | string | `nil` | `nil`: the language of `xel_core`. Or one of `Config.text` |
| `helpless` | boolean | `true` | From who can't stop it |
| `snatch` | boolean | `true` | From behind, at any time |
| `reach` | number | `1.8` | Metres |
| `helplessMs` | number | `3000` | How long it takes, in thousandths of a second |
| `snatchMs` | number | `4000` | The same from behind |
| `pause` | number | `15` | Seconds between two tries by the same player |
| `spared` | number | `60` | Seconds nobody can pull at somebody again after it failed |
| `takes`, `searches`, `gives` | table | | The game's gestures for it: standing, from who lies there, and for who loses it |
| `back` | table | | The bag on the back, seen by everyone: `model`, `bone`, `offset`, `rotation`. Needs a FasterMP after p11.201, and does nothing before |
