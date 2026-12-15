# Platform limits

What sixm doesn't let a script do today, and what XEL does about it. sixm moves fast, and several of these are
being worked on there. This page is about build 192.

| What isn't possible | What XEL does |
|---|---|
| **Exports between resources.** Each resource is alone in its own sandbox; only events go through | Every script carries a copy of the SDK, which talks to the core by events. You call `player:addMoney`, not an export |
| **A call that answers at once across resources** | Calls wait for their answer. After 10 seconds without one, they return `timeout` |
| **Taking a weapon back** from a player's hand | The server cancels the damage of a weapon that isn't in the attacker's pockets. They keep it in hand; it does nothing |
| **Ammunition** | Nothing gives bullets or counts them. A weapon comes as the game has it, sometimes empty |
| **Changing clothes** | Players choose a whole person when they make a character. It can't be changed later |
| **The colour of a car** | The game picks one each time a vehicle comes out. sixm gives scripts no say in it yet |
| **Plates on cars** | Plates are in the papers: menus, `/vehicleinfo`, scripts |
| **Locking a car** | Anyone can get in. `vehicleEntered` tells a script who did |
| **Two vehicles out for one person** | When a script gives a player another car, sixm takes the empty one before away. XEL sends it back to its garage |
| **Reading a player's health on the server** | The server knows "down" and "not down", because the player's game says so. It can ask for full health, not read it |
| **Holding a player still** | Handcuffs are a mark. They stop the inventory and work commands, not walking or driving |
| **Trusting who hurt whom** | The player's own game reports it. XEL passes it on as a hint |
| **More than one page per resource**, or adding to another resource's page | Menus and forms from the server, so that most scripts need no page |
| **An icon on the map** for a bank, a garage, a shop | Every place is the same point, with its name. The [icons](xel_core/map-icons.md) are ready, and show as soon as sixm lets scripts choose them |
| **Being hurt by the people of the game** | sixm stops the blows of passers-by while you are on a server. Falls, crashes and other players do hurt |
| **Taking a weapon back** | A weapon put in the hand stays there, even for another character of the same player. The server cancels the hits of one that isn't in the pockets |
| **Taking away the game's own traffic** | `/dv` finds the vehicles of players and scripts only |
| **More than 20 marks on the map**, for all resources together | XEL shows the nearest places, 12 unless you change `blips.max` |
| **Making people or objects appear** | None. A place is a point with a key, with nobody standing there |
| **Names of characters** over heads and in the player list | Those are sixm's and show the name in sixm. XEL shows the character's name in its chat, menus and messages |

## Limits worth knowing as an author

| | |
|---|---|
| A question from the game (`XEL.callback`) | 15 seconds to answer |
| Events and commands a player may send | 60 at once, then 20 a second. The rest is dropped |
| A message to the page, so a menu | 32 KB |
| One run of a script on the server | Half a second, then it is stopped. Waiting doesn't count |
| What one resource sends to players (scripts, page, pictures) | 6 MB |
| Vehicles and objects made for one player | 16 |

They come from [sixm's reference](https://github.com/traidy2222/sixm/blob/main/docs/modding/reference.md).

## Limits of XEL itself, for now

- Mechanics, taxi drivers and car dealers have a job, but no work to do yet.
- Phones, radios, lockpicks, ropes and repair kits are items without a use. Scripts can give them one.
- There is no housing, no phone, no crafting and no drug trade.
- A place can't be moved or renamed: remove it and put it down again.
