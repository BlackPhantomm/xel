-- XEL framework (https://github.com/xel-framework/xel). Copyright (c) the XEL authors. LGPL-3.0-or-later: see LICENSE.
-- The boss's menu. A menu can stay open for minutes: whoever opened it may have been
-- dismissed or have walked off since, and so may the person they are acting on. So
-- everything is asked again right before anything changes.

local english = Config.text.en
-- The server's language, unless this config names another. Known once the core has
-- answered, so it is looked up each time.
local mine = setmetatable({}, {
	__index = function(_, key)
		return (Config.text[XEL.language(Config.locale)] or english)[key]
	end,
})

-- A line of Config.text, English where the translation lacks it.
local function say(key: string, values): string
	local text = mine[key] or english[key] or key
	if values then
		text = text:gsub("{(%w+)}", values)
	end
	return text
end

-- The core's short reason, in words.
local function why(reason): string
	local code = tostring(reason)
	local list = mine.reasons or english.reasons
	local text = list[code] or english.reasons[code]
	if not text then
		print("refused: " .. code) -- one config.luau has no words for: the owner should see it
		text = list.other or english.reasons.other
	end
	return text
end

-- How far one may be: further when the place itself was made bigger.
local function reach(place): number
	return math.max(Config.reach, (tonumber(place.data.radius) or 0) + 3)
end

-- `office`: {job, place?}, what the menu was opened for. Nil while this player is
-- still the boss of that job and still at the office if it was one; else what to say.
local function objection(player, office): string?
	if player.job.name ~= office.job or not player.job.grade.isBoss then
		return "notBoss"
	end
	if office.place and not player:isNear(office.place, reach(office.place)) then
		return "walkedAway"
	end
	return nil
end

local function still(player, office): boolean
	return player.source ~= nil and XEL.getPlayer(player.source) == player and objection(player, office) == nil
end

-- The same, and tells them what is wrong.
local function in_charge(player, office): boolean
	if still(player, office) then
		return true
	end
	local key = objection(player, office)
	if key then
		player:notify(say(key), "warning")
	end
	return false
end

local function ready(player): boolean
	if XEL.cooldown(player.source, "operation", Config.pause) then
		return true
	end
	player:notify(say("slowDown"), "warning")
	return false
end

---------------------------------------------------------------------------
-- Money
---------------------------------------------------------------------------

local function money(player, office, paying_in: boolean)
	local ways = {}
	for _, account in Config.accounts do
		table.insert(ways, { value = account, label = `{say(account)} ({XEL.money(player:getMoney(account))})` })
	end
	local form = player:input({
		title = say(paying_in and "deposit" or "withdraw"),
		fields = {
			{ name = "amount", label = say("amount"), type = "number", min = 1, required = true },
			{ name = "account", label = say("account"), type = "select", options = ways, default = ways[1].value, required = true },
		},
	})
	if not form or not in_charge(player, office) or not ready(player) then
		return
	end
	local ok, reason
	if paying_in then
		ok, reason = XEL.society.deposit(office.job, player, form.account, form.amount, say("depositReason"))
	else
		ok, reason = XEL.society.withdraw(office.job, player, form.account, form.amount, say("withdrawReason"))
	end
	if not ok then
		return player:notify(why(reason), "error")
	end
	player:notify(say(paying_in and "deposited" or "withdrawn", { amount = XEL.money(form.amount) }), "success")
end

---------------------------------------------------------------------------
-- Staff
---------------------------------------------------------------------------

-- Waits. The person, if the boss may act on them now; nil (and the boss is told)
-- otherwise. Nothing waits between this and the change that follows.
local function subordinate(player, office, citizenid: string)
	local who, reason = XEL.getCharacter(citizenid)
	if not in_charge(player, office) then
		return nil
	end
	if not who then
		player:notify(why(reason), "error")
		return nil
	end
	if who.job.name ~= office.job then
		player:notify(say("gone"), "warning")
		return nil
	end
	if citizenid == player.citizenid or who.job.grade.level >= player.job.grade.level then
		player:notify(say("outranks"), "error")
		return nil
	end
	return who
end

-- To them, if they are connected.
local function tell(citizenid: string, text: string)
	local live = XEL.getPlayerByCitizenId(citizenid)
	if live then
		live:notify(text, "info", 8000)
	end
end

local function change_grade(player, office, member)
	local items = {}
	for _, grade in XEL.shared.jobs[office.job].grades do
		-- Below their own only: a boss can't make an equal. Staff can, with /setjob.
		if grade.level < player.job.grade.level then
			table.insert(items, {
				label = grade.label,
				right = grade.level == member.grade and say("current") or nil,
				disabled = grade.level == member.grade,
				value = grade.level,
			})
		end
	end
	local level, item = player:menu({ title = say("changeGrade"), subtitle = member.fullname, items = items })
	if not level then
		return "back"
	end
	local who = subordinate(player, office, member.citizenid)
	if not who then
		return
	end
	if level >= player.job.grade.level then -- demoted while choosing
		return player:notify(say("outranks"), "error")
	end
	local ok, reason = who:setJob(office.job, level)
	if not ok then
		return player:notify(why(reason), "error")
	end
	player:notify(say("gradeChanged", { name = member.fullname, grade = item.label }), "success")
	tell(member.citizenid, say("yourGrade", { grade = item.label }))
end

local function dismiss(player, office, member)
	if not player:confirm(say("dismiss"), say("confirmDismiss", { name = member.fullname })) then
		return "back"
	end
	local who = subordinate(player, office, member.citizenid)
	if not who then
		return
	end
	local ok, reason = who:setJob(Config.jobless.name, Config.jobless.grade)
	if not ok then
		return player:notify(why(reason), "error")
	end
	player:notify(say("dismissed", { name = member.fullname }), "success")
	tell(member.citizenid, say("youDismissed", { company = XEL.shared.jobs[office.job].label }))
end

local function staff(player, office)
	while still(player, office) do
		local members, reason = XEL.society.members(office.job)
		if not members then
			return player:notify(why(reason), "error")
		end
		local items = {}
		for _, m in members do
			table.insert(items, {
				label = m.fullname,
				description = m.gradeLabel,
				right = say(m.online and "online" or "offline"),
				disabled = m.citizenid == player.citizenid or m.grade >= player.job.grade.level,
				value = m,
			})
		end
		local member = player:menu({ title = say("staff"), subtitle = tostring(#members), items = items })
		if not member or not in_charge(player, office) then
			return
		end
		local action
		repeat -- what can be done with them, until it is done or they step back
			action = player:menu({
				title = member.fullname,
				subtitle = member.gradeLabel,
				items = {
					{ label = say("changeGrade"), value = change_grade },
					{ label = say("dismiss"), value = dismiss },
				},
			})
		until not action or not in_charge(player, office) or action(player, office, member) ~= "back"
	end
end

---------------------------------------------------------------------------
-- Hiring
---------------------------------------------------------------------------

local function offer(player, office, target)
	local job = XEL.shared.jobs[office.job]
	local grade = job.grades[Config.hireGrade + 1]
	local name = target.fullname
	player:notify(say("offerSent", { name = name }), "info")
	local yes = target:confirm(
		say("offerTitle", { company = job.label }),
		say("offer", { name = player.fullname, grade = grade.label })
	)
	if not in_charge(player, office) then
		return
	end
	if not yes then
		return player:notify(say("refused", { name = name }), "warning")
	end
	if not table.find(XEL.nearbyPlayers(player.source, Config.hireDistance), target) then
		return player:notify(say("tooFar", { name = name }), "error")
	end
	-- Saying yes to an old offer must not undo a promotion made since.
	if target.job.name == office.job then
		return
	end
	local ok, reason = target:setJob(office.job, grade.level)
	if not ok then
		return player:notify(why(reason), "error")
	end
	player:notify(say("hired", { name = name }), "success")
	target:notify(say("youHired", { company = job.label }), "success")
end

local function hire(player, office)
	local items = {}
	for _, p in XEL.nearbyPlayers(player.source, Config.hireDistance) do
		local already = p.job.name == office.job
		table.insert(items, {
			label = p.fullname,
			right = already and say("sameCompany") or `#{p.source}`,
			disabled = already,
			value = p,
		})
	end
	if #items == 0 then
		items[1] = { label = say("nobodyNear"), disabled = true }
	end
	local target = player:menu({ title = say("hire"), subtitle = say("hireHelp"), items = items })
	if not target or not in_charge(player, office) then
		return
	end
	if not table.find(XEL.nearbyPlayers(player.source, Config.hireDistance), target) then
		return player:notify(say("tooFar", { name = target.fullname }), "error")
	end
	if not XEL.cooldown(player.source, "offer", Config.offerPause) then
		return player:notify(say("slowDown"), "warning")
	end
	offer(player, office, target)
end

---------------------------------------------------------------------------
-- The menu
---------------------------------------------------------------------------

local function open(player, office)
	if not in_charge(player, office) then
		return
	end
	while still(player, office) do
		local job = XEL.shared.jobs[office.job]
		local items = {}
		local subtitle = say("noAccount")
		if job.society then
			local balance, reason = XEL.society.balance(office.job)
			if not balance then
				return player:notify(why(reason), "error")
			end
			subtitle = say("balance", { amount = XEL.money(balance) })
			table.insert(items, { label = say("deposit"), description = say("depositHelp"), value = "deposit" })
			table.insert(items, { label = say("withdraw"), description = say("withdrawHelp"), value = "withdraw" })
		end
		table.insert(items, { label = say("staff"), description = say("staffHelp"), value = "staff" })
		table.insert(items, { label = say("hire"), description = say("hireHelp"), value = "hire" })

		local choice = player:menu({ title = job.label, subtitle = subtitle, items = items })
		if not choice or not in_charge(player, office) then
			return
		end
		if choice == "deposit" or choice == "withdraw" then
			money(player, office, choice == "deposit")
		elseif choice == "staff" then
			staff(player, office)
		elseif choice == "hire" then
			hire(player, office)
		end
	end
end

XEL.registerPlaceType("office", {
	label = function() return say("office") end,
	prompt = function() return say("officePrompt") end,
	radius = 2,
	jobs = true, -- each company needs one
	fields = { job = "whose office it is (else any boss's, for their own company)" },
}, function(player, place)
	open(player, { job = place.data.job or player.job.name, place = place })
end)

if Config.command then
	XEL.registerCommand(Config.command, { help = function() return say("commandHelp") end, playersOnly = true }, function(ctx)
		open(ctx.player, { job = ctx.player.job.name })
	end)
end
