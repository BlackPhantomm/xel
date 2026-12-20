# xel_drugs

Dealer and buyer spots for buying and selling drugs, with
effects, toxicity and overdose. Created by BlckPhantom.

Drugs are pocket items. Weed and cocaine use the built-in
`weed` and `coke` items; meth, heroin and pills are
registered by this resource. Dealer buys pay cash and are
atomic; buyer sales pay into the dirty account by default.
Use a drug from your pockets or with `/usedrug`. Mixing or
stacking doses raises toxicity and can overdose.

Spots ship empty. An admin places them in game with
`/drugspot add dealer <name>` and `/drugspot add buyer <name>`.
Settings live in `resources/xel_drugs/config.luau`.
