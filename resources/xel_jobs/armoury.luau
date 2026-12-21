-- XEL framework (https://github.com/xel-framework/xel). Copyright (c) the XEL authors. LGPL-3.0-or-later: see LICENSE.
-- Equipment for people on duty. It is free, so what one may carry is limited, and
-- everything handed out is a line in the console.

local say = Jobs.say
local REACH = 5 -- metres from the counter

local function objection(player, place, stock): string?
	if player.job.name ~= stock.job then
		return "notYourJob"
	elseif not player.job.onDuty then
		return "offDuty"
	elseif player.metadata.cuffed then
		return "unable"
	elseif not player:isNear(place, math.max(REACH, (tonumber(place.data.radius) or 0) + 3)) then
		return "walkedAway"
	end
	return nil
end

local function allowed(player, place, stock): boolean
	if not Jobs.here(player) then
		return false
	end
	local no = objection(player, place, stock)
	if no then
		player:notify(say(no), "error")
	end
	return no == nil
end

local function full(player, line): boolean
	return player:itemCount(line.name) + (line.count or 1) > line.max
end

local function take(player, line)
	if player.job.grade.level < line.grade then
		return player:notify(say("lowGrade"), "error")
	end
	if full(player, line) then
		return player:notify(say("carryEnough"), "warning")
	end
	if not XEL.cooldown(player.source, "armoury", 1) then
		return player:notify(say("slowDown"), "warning")
	end
	local count = line.count or 1
	local ok, reason = player:addItem(line.name, count)
	if not ok then
		return player:notify(Jobs.why(reason), "error")
	end
	print(`armoury: {player.fullname} {player.citizenid} ({player.job.name}) took {count} x {line.name}`)
	player:notify(say("took", { count = count, item = Jobs.item(line.name) }), "success")
end

local function open(player, place)
	local name = place.data.stock or player.job.name
	local stock = Config.armouries[name]
	if not stock then
		return player:notify(say("armouryEmpty"), "warning")
	end
	local job = XEL.shared.jobs[stock.job]
	while allowed(player, place, stock) do
		local items = {}
		for _, line in stock.items do
			if XEL.shared.items[line.name] and not XEL.shared.items[line.name].soon then
				local low = player.job.grade.level < line.grade
				local from = job and job.grades[line.grade + 1] -- grades count from 0
				table.insert(items, {
					label = Jobs.item(line.name),
					description = low and say("fromGrade", { grade = from and from.label or line.grade }) or nil,
					right = `{player:itemCount(line.name)} / {line.max}`,
					disabled = low or full(player, line),
					value = line,
				})
			end
		end
		local line = player:menu({ title = place.label, subtitle = say("armouryHelp"), items = items })
		if not line or not allowed(player, place, stock) then
			return
		end
		take(player, line)
	end
end

-- The jobs that have a list: /place shows each of them still without an armoury.
local armoury_jobs = {}
for _, list in Config.armouries do
	if type(list.job) == "string" and not table.find(armoury_jobs, list.job) then
		table.insert(armoury_jobs, list.job)
	end
end

XEL.registerPlaceType("armoury", {
	label = function() return say("armoury") end,
	prompt = function() return say("armouryPrompt") end,
	radius = 2,
	jobs = armoury_jobs, -- each job that has a list below needs one
	fields = {
		job = "only people with this job see it",
		stock = "which list of config.luau it hands out (else the one of the player's job)",
	},
}, open)
