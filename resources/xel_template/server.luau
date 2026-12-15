-- A whole script in one page: an item, a place on the map, a command, and a question
-- the player's game can ask. `XEL` comes from xel.luau, `Config` from config.luau.

local text = Config.text[Config.locale] or Config.text.en

-- say("gave", { name = "Ana" }) -> "You gave a flyer to Ana."
local function say(key: string, values): string
	return (text[key]:gsub("{(%w+)}", values or {}))
end

-- The core says why not with a short code, such as "not_enough_money".
local function why(reason): string
	return text.reasons[reason] or text.failed
end

local taken = 0

-- 1. AN ITEM. Weight in grams. Register it and players can carry it, drop it, sell it.
XEL.registerItem("flyer", { label = say("item"), description = say("itemHelp"), weight = 5 })

-- What happens when someone uses it. `item` is {name, slot, count, metadata}.
XEL.registerUsableItem("flyer", function(player, item)
	player:notify(say("read"))
end)

-- 2. A PLACE. An admin stands somewhere and types: /place add flyerstand first
-- Players who walk up see `prompt`; pressing the key runs the function.
XEL.registerPlaceType("flyerstand", {
	label = say("stand"),
	prompt = say("standPrompt"),
	radius = 2,
}, function(player, place)
	-- This line waits for the player: seconds, or minutes. Everything may have changed
	-- when it returns, so look again at whatever matters.
	if not player:confirm(say("stand"), say("question", { price = XEL.money(Config.price) })) then
		return
	end
	if not player:isNear(place, Config.reach) then
		return player:notify(say("tooFar"), "error")
	end
	-- Money and goods in one step: they pay only if it fits, and get it only if they paid.
	-- Don't look at their money first: buy says no by itself, and gives the reason.
	local ok, reason = player:buy({ { name = "flyer", count = 1, price = Config.price } }, "cash", say("item"))
	if not ok then
		return player:notify(why(reason), "error")
	end
	taken += 1
	player:notify(say("took"), "success")
end)

-- 3. A COMMAND. The arguments are checked before your function runs: `args.player` is
-- always a connected character. Add `permission = "command.giveflyer"` for staff only.
XEL.registerCommand("giveflyer", {
	help = say("giveHelp"),
	playersOnly = true, -- not from the server's console
	args = { { name = "player", type = "player" } },
}, function(ctx, args)
	local giver, receiver = ctx.player, args.player
	if giver == receiver or not giver:isNear(receiver, Config.reach) then
		return giver:notify(say("tooFar"), "error")
	end
	-- Take first, give after: the other way round, two quick commands make two flyers
	-- out of one. If the second half fails, undo the first.
	if not giver:removeItem("flyer", 1) then
		return giver:notify(say("noFlyer"), "error")
	end
	local ok, reason = receiver:addItem("flyer", 1)
	if not ok then
		giver:addItem("flyer", 1)
		return giver:notify(why(reason), "error")
	end
	giver:notify(say("gave", { name = receiver.fullname }), "success")
	receiver:notify(say("got", { name = giver.fullname }))
end)

-- 4. A CALLBACK. The player's game asks (client.luau), this answers. `player` is who
-- asked, for sure; anything after it was sent by their game and can be a lie: check it.
XEL.registerCallback("count", function(player)
	return say("count", { count = taken })
end)
