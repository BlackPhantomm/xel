# xel_casino

An activity, not a job: a cage that sells chips, a roulette, blackjack, slot machines and a wheel of fortune, each on a
screen of its own. Staff put them anywhere with `/place`. Every draw is the server's, and every game says what it keeps.

**Game money only.** Chips are bought with game money and cashed in for game money. Nothing here may ever be tied to real
money, and nothing in it is made for that.

![The roulette after a round: the number, the winning bets lit, the chips paid beside them](../images/casino-roulette-paid.jpg)

## The games

| Type | What players do there | Players at once |
|---|---|---|
| `casino_cage` | Buy chips with cash or the bank, cash them in, take what was kept for them | Each on their own |
| `casino_roulette` | European roulette, one zero. Everyone at the table sees every bet, and the same ball | As many as stand there |
| `casino_blackjack` | Against the dealer, five seats. Hit, stand, double, split | Five seated, others watch |
| `casino_slots` | Three reels, the line in the middle pays | One |
| `casino_wheel` | One free turn a day for each character | One at a time |

```text
/place add casino_cage main Casino
/place add casino_roulette main
/place add casino_blackjack high
/place set 12 min 100
/place set 12 max 5000
/place add casino_slots s1
/place add casino_wheel main
```

| Setting of a place | For | What it does |
|---|---|---|
| `min`, `max` | roulette, blackjack, slots | The table's own limits instead of the configuration's. On a slot machine they keep only the bets between them |
| `company` | all | Whose table it is: a job, or `none` for the server. Without it, `company.job` |

More on putting places down: [Places](../xel_core/places.md).

### The cage

![The cage: an amount made of chips, the account to pay with, and what was kept](../images/casino-cage.jpg)

One chip is worth one dollar, here and nowhere else. Chips are an item (`casinochip`, weightless): they can be given,
dropped and stolen like anything else. Players add chips to an amount, or type it with the digits, and pay with the
accounts of `cage.buyWith`. Cashing in pays into those of `cage.cashInto`.

What didn't fit in someone's pockets, a prize of the wheel or chips won, waits at the cage under *Kept for you*, and comes
by itself the next time they arrive.

### Roulette

![The roulette's odds, open beside the bets of four players](../images/casino-roulette-odds.jpg)

37 numbers, one zero. The page lays chips where one clicks: on a number, between two, at a corner, on a street of three,
on six, the dozens, the columns, red or black, even or odd, low or high. All the bets of the table are seen by all, each
player in a colour. Undo, clear, repeat the last round and double are a key away.

The count starts with the first bet (`roulette.seconds`). The wheel turns when it ends, when everyone who has bet is
ready, or when the croupier spins. The server draws the number then, and pays it into its books at once: what the ball
shows afterwards is already decided.

| Bet | Numbers | Pays | Chance |
|---|---|---|---|
| A number | 1 | 35 to 1 | 2.70 % |
| Two numbers | 2 | 17 to 1 | 5.41 % |
| Three numbers | 3 | 11 to 1 | 8.11 % |
| Four numbers | 4 | 8 to 1 | 10.81 % |
| Six numbers | 6 | 5 to 1 | 16.22 % |
| A dozen, a column | 12 | 2 to 1 | 32.43 % |
| Red, black, even, odd, low, high | 18 | 1 to 1 | 48.65 % |

**The house keeps 2.70 %** (1 in 37) of every bet, whatever it is on.

### Blackjack

![Blackjack after a round: the dealer's 20, a double that won, a split, a blackjack](../images/casino-blackjack-paid.jpg)

Closer to 21 than the dealer without going over. Faces count 10, an ace 1 or 11. Players take a seat, choose a bet with
the chips and say they are ready; the count of `blackjack.seconds` starts with the first bet. Cards are dealt one by one.
The dealer looks for a blackjack before anyone plays: with one, the round ends there and only first bets are lost. One
card on each ace one splits. Without an answer in `blackjack.turn` seconds, or once gone from the table, a hand stands.

The dealer's second card is sent to nobody before it is turned: a changed game can't read it.

**The house keeps about 0.42 %** with the rules as they come (six decks, the dealer stands on every 17, blackjack pays 3
to 2, doubling after a split), from someone who plays every hand the best way. More from anyone else. The table shows
what its own rules give:

| Rule | Changes the house's part by |
|---|---|
| `decks`: 1, 2, 3 to 5, 6 and more | 0, 0.30, 0.38, 0.42 % |
| `pays = { 6, 5 }` instead of `{ 3, 2 }` | + 1.36 % |
| `hitSoft17 = true` | + 0.22 % |
| `doubleAfterSplit = false` | + 0.15 % |

### Slot machines

![A slot machine that has just paid three flamingos, beside its table of what pays](../images/casino-slots-win.jpg)

Three reels of twenty stops. The server draws where each one stops, each stop as likely as another; the machine has no
memory. The table beside the reels says what each line pays and how often it comes.

| Line | Pays | Chance |
|---|---|---|
| Three suns | 500 | 0.013 % |
| Three flamingos | 100 | 0.10 % |
| Three drinks | 40 | 0.34 % |
| Three palms | 15 | 0.80 % |
| Three cherries | 10 | 0.80 % |
| Three shells | 7 | 2.70 % |
| Two cherries, then anything | 3 | 3.20 % |
| A cherry, then anything | 1 | 16.00 % |

**94.25 % comes back to players, the house keeps 5.75 %.** One turn in four (23.9 %) pays something. A change to
`slots.reels` or `slots.pays` changes these: the machine counts them again when it starts, and says so in the console if it
would give back more than is bet.

### The wheel of fortune

![The wheel of fortune stopped on its narrowest part](../images/casino-wheel-paid.jpg)

Free, once a day for each character. A part is as likely as it is wide (`share`). What it gives comes from the server, not
from a company. As it comes:

| Prize | Chance |
|---|---|
| 25 chips | 18.75 % |
| Nothing | 18.75 % |
| 50 chips, 100 chips, $100 | 12.50 % each |
| $250, a burger, two coffees | 6.25 % each |
| 500 chips | 3.13 % |
| A gold watch | 1.88 % |
| $5,000 | 1.25 % |

## Keys and controller

Every screen works with the mouse, the keyboard and a controller, and the line at the bottom says which keys do what.

| | Keyboard | Controller |
|---|---|---|
| Move between buttons and bets | Arrows | D-pad |
| Press | Enter | A |
| The main thing: spin, deal, ready | Space | Y |
| A smaller or larger chip | 1 to 9, Q and E | LB, RB |
| Undo | Backspace | X |
| The odds | I | |
| Leave | Escape | B |

The screen goes from 1280 by 720 to 4K, and keeps still for players whose system asks for less motion.

## Nobody wins or loses by a crash

Chips that are bet leave the pockets and are written in the player's own record (metadata `casino`) in the same step.
What a round gives back is written there first and reaches the pockets afterwards. The core saves both in the order they
happened, so a server killed at any moment has the chips in one or the other, never in both or in neither:

- someone who leaves before the bets close has them back; after, the round is played without them and they are paid;
- a blackjack hand whose player has gone stands;
- after a crash or `restart xel_casino`, whatever was still on a table comes back when its owner is next on, with a word
  to say so.

The tests kill the server ten times in the middle of bets and count the chips.

## Limits

- `min` and `max` of each game, and of each place.
- `dailyLoss`: what a character may lose in a day, winnings taken off. Bets that would go past it are refused, with a
  word to say why. The top of every screen shows how far they are.
- `cage.most`: chips bought or cashed in at once.
- `hours`: opening hours, by the game's clock. The cage never closes.
- A press counts once: more than twelve a second from one player are dropped.

## A company runs it

Until somebody owns it, the casino is the server's: chips that are lost vanish, chips that are won are made. With
`company.job` set (`"events"` as it comes), the first player who pays `company.price` from the bank at the cage becomes
the owner of that company, the top grade of its job. From then on:

- what players lose goes into the company's account, and what they win comes out of it;
- the account never goes below zero. When it can't pay a win, the server lends up to `company.credit`, and the next
  gains pay that back first. Beyond that, a table refuses bets the account couldn't pay, all its other tables counted;
- a croupier on duty (a grade of `company.croupiers`) can run a roulette or blackjack table: they can't bet there, the
  round starts when they say so, and they get `company.croupierShare` percent of what the house can expect from the
  bets, win or lose, paid from the company's account into their bank;
- the boss sees the account and the staff with [`xel_society`](xel_society.md).

Staff can also give the company with [`/setjob`](../xel_core/commands.md#setjob), or set `company.price = nil` so that
nobody can buy it. `/place set <number> company <job>` gives one table to another company, `none` to the server.

The job (`companyJob`) is general on purpose: doormen, bartenders and DJs are in it already, for bars and nightclubs that
other scripts may open. Its grades keep their numbers: add new ones at the end.

## Configuration

`resources/xel_casino/config.luau`. After a change: `restart xel_casino`. Bets on the tables are given back.

| Setting | Type | Default | What it does |
|---|---|---|---|
| `locale` | string | `nil` | `nil`: the core's language. `"en"`, `"fr"`, or one you add to `Config.text` |
| `reach` | number | `4` | Metres beyond the place's radius before someone has left the table |
| `chip` | string | `"casinochip"` | The item. One is worth one dollar |
| `dailyLoss` | number | `10000` | Chips a character may lose in a day, winnings taken off. `0`: no limit |
| `hours` | table | `nil` | `{ from = 18, to = 6 }`: when one can play, by the game's clock. `nil`: always |
| `bigWin` | number | `5000` | A win of this much is a line in the server's console. `0`: none |
| `cage.buyWith` | list | `{ "cash", "bank" }` | Accounts chips are bought with. With `"dirty"` the casino launders money: your choice |
| `cage.cashInto` | list | `{ "cash", "bank" }` | Accounts chips are cashed into |
| `cage.most` | number | `100000` | Chips bought or cashed in at once |
| `roulette.min` | number | `5` | The smallest bet on one spot |
| `roulette.max` | number | `1000` | The most one player may have on the table |
| `roulette.chips` | list | `{ 5, 25, 100, 500, 1000 }` | The chips players bet with |
| `roulette.seconds` | number | `25` | To bet, from the first bet on |
| `roulette.spin` | number | `9` | Seconds the wheel turns |
| `roulette.pause` | number | `5` | Seconds to look at the result |
| `blackjack.min`, `blackjack.max` | number | `10`, `500` | A first bet. Doubles and splits come on top |
| `blackjack.chips` | list | `{ 5, 25, 100, 500 }` | The chips players bet with |
| `blackjack.seats` | number | `5` | 1 to 5 |
| `blackjack.seconds` | number | `15` | To bet, from the first bet on |
| `blackjack.turn` | number | `20` | Seconds to choose; then the hand stands |
| `blackjack.pause` | number | `5` | Seconds to look at the result |
| `blackjack.decks` | number | `6` | Decks in the shoe |
| `blackjack.reshuffle` | number | `0.25` | The shoe is shuffled when less than this part of it is left |
| `blackjack.pays` | list | `{ 3, 2 }` | What a blackjack pays: 3 to 2 |
| `blackjack.hitSoft17` | boolean | `false` | Whether the dealer takes a card on 17 with an ace counted 11 |
| `blackjack.doubleAfterSplit` | boolean | `true` | Whether a hand from a split may double |
| `blackjack.hands` | number | `4` | Hands at most, after splits |
| `slots.bets` | list | `{ 5, 10, 25, 50, 100 }` | The bets a machine offers |
| `slots.spin` | number | `3.2` | Seconds the reels turn |
| `slots.reels` | list | | Three lists of symbols, one per reel: every stop is as likely |
| `slots.pays` | list | | `{ symbol, symbol, symbol, times }`, the first line that fits pays. `"any"`: whatever comes. Symbols with a picture: `sun`, `flamingo`, `drink`, `palm`, `cherry`, `shell` |
| `wheel.spin` | number | `7` | Seconds the wheel turns |
| `wheel.parts` | list | | `{ give = "chips", amount = 50 }`, `"money"` (cash), `"item"` with a `name`, or `"nothing"`. `share`: how wide, 1 without it |
| `company.job` | string | `"events"` | The company the tables belong to. `nil`: never a company |
| `company.price` | number | `500000` | What it costs at the cage while nobody owns it. `nil`: staff only |
| `company.credit` | number | `50000` | How far the server covers wins when the account is empty. `0`: never |
| `company.croupiers` | list | `{ "croupier", "manager", "owner" }` | Grades, by name, that may run a table |
| `company.croupierShare` | number | `25` | Percent of what the house can expect from the bets at their table |
| `company.patience` | number | `60` | Seconds a croupier may keep players who have bet waiting; then the table goes on alone |
| `companyJob` | table | | The job, made here. `nil` if another resource or `config/jobs.luau` makes it |
| `Config.text` | table | | Every text players read, by language |

## Good to know

- Chips are worth what they say only at the cage. Anything else that buys or sells them is the server's choice.
- Odds don't change with the player, the time or what came before. There is no way to make a table pay more for someone.
- Every page shows what the house keeps on its "i" button; the rows come from the same rules the server plays by.
- The tests play millions of rounds against the stated returns: [testing](../dev/testing.md).
- A croupier's part comes out of what the house can expect, not out of what it won, so that a croupier and a friend can't
  live on each other's bets.

## For scripts

Nothing to call. Chips are an ordinary item: `player:itemCount("casinochip")`. What a character has on the tables or is
owed is in their metadata `casino`: read it, never write it.
