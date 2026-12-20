# xel_drugs (Phantom Drugs)

Buy, sell and use drugs: dealer and buyer spots, effects,
toxicity and overdose. Created by BlckPhantom.

Five drugs: weed, cocaine, meth, heroin, pills. In XEL mode
drugs are real pocket items (weed and cocaine use XEL's own
`weed` and `coke` items; the rest are registered here),
dealer buys are atomic, buyer sales pay dirty money by
default, toxicity rides on the character, and death takes
half of each drug in your pockets. It also runs standalone
with its own cash and inventory when `xel_core` is not
running (`framework = "auto"` in config).

Spots ship empty, no invented coordinates. Stand where a
dealer or buyer should be and run
`/drugspot add dealer <name>` or `/drugspot add buyer <name>`.
Press E at a spot for the menu, `/drugs` for your stash,
`/usedrug` to use, `/cash` for balances.

The `xel.luau` file is XEL's SDK, copied unedited.
