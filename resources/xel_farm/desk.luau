-- Where a job begins: what it is, who comes along, and off. And /work, which shows a round and ends it.

-- Staff make and move these places with /farm. Their name is the job's id.
XEL.registerPlaceType("farm", {
	label = function() return Say("place") end,
	prompt = function() return Say("placePrompt") end,
	icon = "blip_ambient_toolbox",
	radius = 2,
	group = "farm",
	need = true,
}, function(player, place)
	Desk.open(player, place)
end)

Desk = {}

local function here(player, place): boolean
	if not Rounds.able(player) then
		player:notify(Say("unable"), "error")
		return false
	elseif not player:isNear(place, 6) then
		player:notify(Say("walkedAway"), "warning")
		return false
	end
	return true
end

-- About what a round brings to one person at level 1. Nil: it can't be told, it depends on what they sell.
local function estimate(job): number?
	local sum, sales = job.bonus, false
	for _, step in job.steps do
		sales = sales or step.kind == "sell"
		local times = step.count > 0 and step.count or math.max(1, #step.spots)
		sum += (step.pay or 0) * times * (step.kind == "deliver" and step.per or 1)
	end
	return not sales and sum > 0 and sum or nil
end

-- What stands between them and a round of it, as a word and its values.
local function refusal(player, job): (string?, any)
	local wait = Rounds.wait(player, job)
	if not Rounds.allowed(player, job) then
		return "notForYou"
	elseif Rounds.of[player.citizenid] then
		return "busyElsewhere"
	elseif wait > 0 then
		return "waitMore", { minutes = math.ceil(wait / 60) }
	end
	return nil
end

---------------------------------------------------------------------------
-- A crew
---------------------------------------------------------------------------

-- The list is shown again each time someone joins: the menu before it then answers nil, and says nothing.
local function lobby(round, place)
	round.view = (round.view or 0) + 1
	local view, leader = round.view, round.members[round.leader].player
	local items = { { label = Say("crewGo"), icon = "check", value = "go" } }
	for _, cid in round.order do
		table.insert(items, { label = round.members[cid].player.fullname, icon = "person", disabled = true })
	end
	local choice = leader:menu({
		title = Say("crewTitle"),
		subtitle = Say("crewHelp"),
		items = items,
		near = place,
		back = false,
		timeout = Config.crewWait,
	})
	if round.view ~= view or round.over or round.started then
		return
	elseif choice == "go" and here(leader, place) then
		return Rounds.begin(round)
	end
	Rounds.dissolve(round)
end

local function start_crew(player, place, job)
	local round = Rounds.gather(player, job)
	if not round then
		return
	end
	for _, other in XEL.nearbyPlayers(player.source, 15) do
		if not Rounds.of[other.citizenid] then
			other:notify(Say("crewCall", { name = player.fullname, job = job.label }), "info", 8000)
		end
	end
	lobby(round, place)
end

local function join_crew(player, place, round)
	if not Rounds.join(player, round) then
		return player:notify(Say("crewGone"), "warning")
	end
	player:notify(Say("crewIn", { name = round.name }), "success", 8000)
	local leader = round.members[round.leader].player
	leader:notify(Say("crewJoined", { name = player.fullname }), "success")
	XEL.thread(lobby, round, place)
end

local function waiting_crews(job)
	local out, seen = {}, {}
	for _, round in Rounds.of do
		if not seen[round] and round.job.id == job.id and not round.started and not round.test then
			seen[round] = true
			table.insert(out, round)
		end
	end
	table.sort(out, function(a, b)
		return a.name < b.name
	end)
	return out
end

---------------------------------------------------------------------------
-- The menu
---------------------------------------------------------------------------

local function rows(player, job)
	local items = { {
		label = Say("start"),
		description = job.car ~= "" and job.deposit > 0 and Say("startHelp", { price = XEL.money(job.deposit) }) or nil,
		icon = "check",
		value = "start",
	} }
	if job.crew > 1 then
		table.insert(items, { label = Say("startCrew"), description = Say("startCrewHelp", { count = job.crew }), icon = "people", value = "crew" })
		for _, round in waiting_crews(job) do
			table.insert(items, {
				label = Say("joinCrew", { name = round.name }),
				right = Say("crewSize", { count = #round.order, most = job.crew }),
				icon = "people",
				disabled = #round.order >= job.crew,
				value = round,
			})
		end
	end
	for i, line in job.shop do
		table.insert(items, { label = Say("buy", { item = ItemLabel(line.name) }), right = XEL.money(line.price), icon = line.name:find("pick") and "pick" or "shop", value = i })
	end
	local pays = estimate(job)
	table.insert(items, { label = Say("pays"), right = pays and Say("paysAbout", { price = XEL.money(pays) }) or Say("paysSales"), icon = "cash", disabled = true })
	if job.levelXp > 0 then
		local level = Rounds.level(player, job)
		local xp = Rounds.book(player).xp[job.id] or 0
		table.insert(items, {
			label = Say("level"),
			right = Say("levelOf", { level = level, most = job.levelMax }),
			description = level >= job.levelMax and Say("levelTop") or Say("levelHelp", { xp = level * job.levelXp - xp, percent = job.levelPay }),
			icon = "star",
			disabled = true,
		})
	end
	return items
end

local function purchase(player, job, line)
	for _, account in { "cash", "bank" } do
		local paid, why = player:buy({ { name = line.name, count = 1, price = line.price } }, account, job.label)
		if paid then
			return player:notify(Say("bought", { item = ItemLabel(line.name), price = XEL.money(line.price) }), "success")
		elseif why ~= "not_enough_money" or account == "bank" then
			return player:notify(Why(why), "error")
		end
	end
end

function Desk.open(player, place)
	local job = Jobs.all[place.name]
	if not job or not job.live then
		return player:notify(Say("jobOff"), "warning")
	elseif not here(player, place) then
		return
	end
	local mine = Rounds.of[player.citizenid]
	if mine then
		local other = mine.job.id ~= job.id and Say("otherRound", { job = mine.job.label }) or nil
		if other then
			player:notify(other, "warning", 8000)
		end
		return Desk.round(player, mine, other)
	end
	while true do
		local choice = player:menu({ title = job.label, subtitle = job.about ~= "" and job.about or nil, items = rows(player, job) })
		if not choice or not here(player, place) then
			return
		end
		job = Jobs.all[place.name] -- staff may have changed it while the menu was open
		if not job or not job.live then
			return player:notify(Say("jobOff"), "warning")
		elseif type(choice) == "number" then
			if job.shop[choice] and XEL.cooldown(player.source, "buy", 0.7) then
				purchase(player, job, job.shop[choice])
			end
			continue -- the menu again: with the tool in hand, they start
		end
		local word, values = refusal(player, job)
		if word then
			return player:notify(Say(word, values), "warning")
		elseif choice == "start" then
			local round = Rounds.gather(player, job)
			return round and Rounds.begin(round)
		elseif choice == "crew" then
			return start_crew(player, place, job)
		end
		return join_crew(player, place, choice)
	end
end

---------------------------------------------------------------------------
-- /work
---------------------------------------------------------------------------

function Desk.round(player, round, why: string?)
	local leads = round.leader == player.citizenid
	local names = {}
	for i, cid in round.order do
		names[i] = round.members[cid].player.fullname
	end
	local step = round.job.steps[round.step]
	local items = { { label = leads and Say("stop") or Say("leaveCrew"), description = round.object and leads and Say("stopHelp") or nil, icon = "cross", value = "stop" } }
	if step then
		table.insert(items, 1, { label = Say("nowTo"), description = StepName(step), icon = "pin", disabled = true })
	end
	if #names > 1 then
		table.insert(items, { label = Say("crewIs"), description = table.concat(names, ", "), icon = "people", disabled = true })
	end
	local choice = player:menu({ title = round.job.label, subtitle = why, items = items, near = false, at = step and 2 or 1 })
	if choice == "stop" and Rounds.of[player.citizenid] == round then
		Rounds.leave(player)
	end
end

XEL.registerCommand("work", { help = function() return Say("workHelp") end, playersOnly = true }, function(ctx)
	local round = Rounds.of[ctx.player.citizenid]
	if not round then
		return ctx.player:notify(Say("noWork"))
	end
	Desk.round(ctx.player, round)
end)
