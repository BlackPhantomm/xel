# Native bridge: the game's own shops, food, ATMs and robbery money in XEL

Status: **plan, help wanted.** This page says what is needed and what is known. Whoever takes a part writes the code in
this branch (or a branch from it) and changes this page to say what was done.

The game has its own economy: shop clerks and counters, food and drinks, vending machines, ATMs, banks, and
robberies with their own registers, safes and loot. A XEL server keeps its own money and items instead (the wallet,
the bank accounts, the pockets). The goal is that what a player does with the game's own things counts in XEL: buying
at a counter takes XEL money and gives a XEL item, eating restores XEL's hunger, an ATM opens the XEL bank, money taken
in a robbery is XEL dirty money. The game's own money is never used.

Planned shape: one resource, `xel_native`, with every part optional in its config, and nothing in it that a server
can't turn off. With `Config.interaction = "menus"` in `xel_core`, each part falls back to a menu at the same place.

## What is known

- **The game's world systems are off on XEL's servers.** XEL's servers run `empty_world = true`, which switches off the
  game's `Shops` world system (`block_shops`, and `block_world_systems`). With it off, the shops, clerks and the game's
  own robberies don't exist at all. Part 1 below finds out what can be switched on alone.
- **The game's own shop robberies are shared since FasterMP PR #1116** (merged 2026-12-20). The parts are the clerk at
  gunpoint, registers, safes, the alarm panel, the camera recorder and a stash bag, and banks with teller cash and a
  safe. A client resource can read `sixm:robbery` (site, robber, place, loot). Server resources don't hear it, and the
  money taken is the game's own (hidden by `hide_cash`).
- **The game's money is hidden, not removed.** `hide_cash` hides it. What the game pays or takes still changes it.
- **XEL already has** the wallet (cash, bank, dirty money), items and their uses (eat, drink), hunger and thirst
  (`xel_vitals`), shops at places (`xel_shops`), and the bank (`xel_banking`). Read
  [architecture](./architecture.md) and the `xel_core` docs first.
- **The robberies themselves are being written in `xel_robbery`** (separate PR). This bridge only gives it the game's
  own parts: the money, the clerk, the register.

## Parts (take one, say so in the PR)

1. **Which of the game's systems can be on.** Find out, with FasterMP's server settings and code, whether shops and
   their clerks can run with `empty_world = true` and no traffic or crowds, and what each `block_*` switch removes. If
   FasterMP has no switch for "shops on, the rest off", write down exactly what is missing: that's a FasterMP PR.
2. **Money: the game's into XEL's.** Watch the game's own money in the player's game. When it goes up (loot, a
   robbery, a pickup), set it back and ask the server to add the same amount to XEL. Dirty money for robbery loot, and
   cash otherwise (config). The server decides. It trusts nothing from the client: it checks the amount against what
   the player could have taken (a robbery in progress at that place, its loot), how fast, and how far. Add cases to
   `tests/attacks.test.mjs`.
3. **Counters and clerks.** Buying from the game's shop counter or a vending machine takes XEL money and gives the XEL
   item. Map the game's goods to XEL items in config, by model or name. If the game's own purchase can't be stopped,
   take it back right after. The server holds prices and stock.
4. **Food and drinks.** When the player eats or drinks with the game's own animation (bought, or from a machine), XEL's
   hunger and thirst go up through `xel_vitals`, the same as XEL's items.
5. **ATMs and bank counters.** Use the game's ATM models and bank tellers as places for `xel_banking`: the game's own
   prompt or aim on them (FasterMP `prop.place` with `interact`, `target`), which opens XEL's bank.
6. **Robbery money for `xel_robbery`.** Give `xel_robbery` the game's loot and clerk events (from `sixm:robbery` on the
   client, sent to the server and checked there), so a robbery at a game shop pays XEL dirty money and alerts the
   police.

## Rules for each part

- Follow [AGENTS.md](https://github.com/xel-framework/xel/blob/main/AGENTS.md) and
  [CONTRIBUTING.md](https://github.com/xel-framework/xel/blob/main/CONTRIBUTING.md): tests, docs, CHANGELOG, player
  texts in English and French.
- The server decides everything about money and items. Every client message is checked (place, rate, amount).
- Off by default if it changes how a server plays. Each part can be turned off alone.
- Say in the PR what was seen in the game and what was not.
