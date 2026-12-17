# xel_id

The ID card, drawn as a card. A player looks at theirs, or shows it to someone close, who sees it too, at the bottom right of
their screen and goes on moving. Beside it, a paper for each licence the character holds.

The photo is the face chosen in [`xel_character`](xel_character.md). Other characters have a silhouette. A game without
the page gets the same words as a menu.

On the card: name, date of birth, sex, nationality, identifier, and the licences the character holds. The server fills it in
each time from what it knows of the character, so a card can't lie and is never out of date.

## Commands

### /id

```text
/id
```

Opens a small menu: look at the card, or show it. Using the `idcard` item does the same.

**Who may:** everyone who has their card on them

## Getting a card

New characters are born with one. If you took it out of `start.items`, choose one of these, or several:

- Everyone is born with it: add `{ name = "idcard", count = 1 }` to [`start.items`](../xel_core/configuration/main.md).
- It is sold: add `{ name = "idcard", price = 20, max = 1 }` to a shop of [`xel_shops`](xel_shops.md#configstock).
- Staff hands it out: `/giveitem <player> idcard`.
- No item at all: `needItem = false`, and `/id` works for everyone.

## Configuration

`resources/xel_id/config.luau`. After a change: `restart xel_id`.

| Setting | Type | Default | What it does |
|---|---|---|---|
| `locale` | string | `nil` | `nil`: the language of `xel_core`. Or one of `Config.text` |
| `item` | string | `"idcard"` | The item that opens the card |
| `needItem` | boolean | `true` | `false`: `/id` works without the item |
| `range` | number | `3` | Metres between the one who shows and the one who looks |
| `seconds` | number | `20` | How long the card stays on the other's screen. They can close it before |
| `pause` | number | `5` | Seconds between two cards shown by the same player |
| `lookPause` | number | `10` | Seconds before someone can be shown another card, by anyone |
| `Config.papers` | list | driving, weapon | The papers beside the card: `licences` (one of these is enough), `kind` (how it looks: `driver` or `weapon`), `letters` (the start of its last line) |
| `Config.text` | table | | Every text players read, by language. The names of licences are there too, under `licenceNames` |

## Good to know

- A card made with the character bears their name. Someone else who has it can read whose it is, not show it as theirs. A card
  from a shop or from staff bears no name, and belongs to whoever has it.
- The card opens over what the other has on screen, and takes its place. `lookPause` keeps that from being a nuisance.
- Nobody shows a card in handcuffs or on the ground. The police can [`/search`](xel_jobs.md#search).
- Licences are the metadata `licences`, which [`xel_jobs`](xel_jobs.md#licence) gives. Without `xel_jobs`, the line says none,
  unless another script of yours gives them.
