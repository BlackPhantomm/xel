# Inventory

What a character carries, and what is in shared containers.

## How it works

- Pockets have **slots** (30) and a **weight limit** (30 kg). Both are
  [settings](configuration/main.md#inventory).
- The same items share a slot, unless the item has `stack = false`: a phone or a weapon takes one slot each.
- A stack can carry **metadata**, a small table of its own: a serial number, a note. Two stacks with
  different metadata stay apart.
- Adding and taking is all or nothing. If five don't fit, none is added.
- Everything is decided on the server. The player's game only asks.

A player opens it with the inventory key. There they can use an item, move it, split a stack, give it to
someone within 5 metres, or destroy it. It doesn't open while they are down or in handcuffs.

![An inventory with a stash beside it](../images/inventory.jpg)

Which items exist, and what using one does, is in [items](configuration/items.md).

## In a script

| | |
|---|---|
| Counting | [`player:itemCount`](server/player.md#itemcount), [`player:hasItem`](server/player.md#hasitem), [`player:getInventory`](server/player.md#getinventory) |
| Giving and taking | [`player:addItem`](server/player.md#additem), [`player:removeItem`](server/player.md#removeitem), [`player:canCarry`](server/player.md#cancarry) |
| Selling | [`player:buy`](server/player.md#buy) |
| New items | [`XEL.registerItem`](server/functions.md#registeritem), [`XEL.registerUsableItem`](server/functions.md#registerusableitem) |
| Containers | [`player:openStash`](server/player.md#openstash) |

These metadata keys are shown to the player, with the item: `name`, `dob`, `citizenid`, `serial` and
`plate`. The others stay out of sight, but the player's game receives them.

## Stashes

A stash is a shared container: an evidence locker, a trunk, a wardrobe. It exists as soon as you name it,
and what is inside is saved.

```lua
XEL.registerPlaceType("evidence", { label = "Evidence room", prompt = "Open the locker" }, function(player, place)
	if player:hasJob("police") and player.job.onDuty then
		player:openStash("evidence:" .. place.name, { label = "Evidence", slots = 50, maxWeight = 100000 })
	end
end)
```

- Two players can have the same one open. Each sees what the other does.
- Once someone is more than 8 metres from where they opened it, they can't move anything any more.
- Give ids a prefix of your own (`"evidence:"`), so that two scripts don't share one by accident.
- The id `"player:<citizen id>"` is someone's pockets: that is how a search works.

### Stashes by script

There is no function of its own for these yet. Use [`XEL.call`](server/functions.md#call). They wait, and work
on pockets too (`"player:<citizen id>"`).

| Call | Returns |
|---|---|
| `XEL.call("inventory.get", id)` | As `player:getInventory()` |
| `XEL.call("inventory.add", id, name, count, metadata)` | As `player:addItem`. `count` is needed |
| `XEL.call("inventory.remove", id, name, count, slot)` | As `player:removeItem`. `count` is needed |
| `XEL.call("inventory.setMetadata", id, slot, metadata)` | `true`, or `nil` and `not_enough_items` (an empty slot) or `invalid_metadata` |
| `XEL.call("inventory.clear", id)` | `true`. Everything in it is gone |

```lua
XEL.registerCommand("restock", { permission = "command.restock" }, function(ctx)
	XEL.call("inventory.add", "evidence:north", "evidencebag", 3)
	local locker = XEL.call("inventory.get", "evidence:north")
	ctx.reply(locker and locker.weight .. " g in the locker" or "No answer")
end)
```

## Weapons

A weapon is an item. Using it puts it in the player's hand, through the platform's `weapons` resource, which
must be running.

On FasterMP build 193 or later, a weapon also leaves the hand when its item leaves the pockets, and when the player changes character.

A character comes into the game with empty hands, after a rejoin too: the weapon items stay in the pockets, and using one
takes it out again.

The game hands out weapons by itself too. So the server looks at each hit:
one made with a weapon that isn't in the attacker's pockets is cancelled
([`weapons.enforce`](configuration/main.md#weapons)). A thrown weapon still counts for two minutes after it
left the pockets. There is no ammunition. More in [limits](../limits.md).
