-- Police work. Each action: may they, the wait, may they still, then the one change.

local say = Jobs.say
local LAW = "law" -- job type

local function can(officer, rule, target): boolean
	if target == officer then
		officer:notify(say("notYourself"), "error")
		return false
	end
	return Jobs.can(officer, LAW, rule.grade, target)
end

---------------------------------------------------------------------------
-- Handcuffs: the `cuffed` metadata, for every script to read. `true` in handcuffs, "rope"
-- when xel_rope tied them: handcuffs may go over a rope, and /uncuff undoes both.
---------------------------------------------------------------------------

local function set_cuffs(officer, target, on: boolean)
	local rule = Config.cuffs
	local name = target.fullname
	local function allowed(): boolean
		if not can(officer, rule, target) then
			return false
		end
		local state = target.metadata.cuffed
		if (on and state == true) or (not on and not state) then
			officer:notify(say(on and "alreadyCuffed" or "notCuffed", { name = name }), "warning")
			return false
		end
		if on and not officer:hasItem(rule.item) then
			officer:notify(say("needItem", { items = Jobs.item(rule.item) }), "error")
			return false
		end
		return true
	end
	if not allowed() then
		return
	end
	local alone = Jobs.once("cuffs:" .. target.citizenid, function()
		if not officer:progress({ label = say(on and "cuffing" or "uncuffing", { name = name }), ms = rule.ms }) then
			return officer:notify(say("stopped"), "warning")
		end
		if not allowed() then
			return
		end
		local rope = target.metadata.cuffed == "rope"
		local ok, reason = target:setMeta("cuffed", on)
		if not ok then
			return officer:notify(Jobs.why(reason), "error")
		end
		officer:notify(say(on and "cuffed" or "uncuffed", { name = name }), "success")
		target:notify(say(on and "youCuffed" or rope and "youUntied" or "youUncuffed", { name = officer.fullname }), on and "warning" or "info")
	end)
	if not alone then
		officer:notify(say("somebodyElse"), "warning")
	end
end

XEL.registerCommand("cuff", {
	help = function() return say("helpCuff") end,
	playersOnly = true,
	args = { { name = "player", type = "player" } },
}, function(ctx, args)
	set_cuffs(ctx.player, args.player, true)
end)

XEL.registerCommand("uncuff", {
	help = function() return say("helpUncuff") end,
	playersOnly = true,
	args = { { name = "player", type = "player" } },
}, function(ctx, args)
	set_cuffs(ctx.player, args.player, false)
end)

---------------------------------------------------------------------------
-- Searching
---------------------------------------------------------------------------

XEL.registerCommand("search", {
	help = function() return say("helpSearch") end,
	playersOnly = true,
	args = { { name = "player", type = "player" } },
}, function(ctx, args)
	local officer, target, rule = ctx.player, args.player, Config.search
	if not can(officer, rule, target) then
		return
	end
	target:notify(say("youSearched", { name = officer.fullname }), "warning")
	if not officer:progress({ label = say("searching", { name = target.fullname }), ms = rule.ms }) then
		return officer:notify(say("stopped"), "warning")
	end
	if not can(officer, rule, target) then
		return
	end
	-- Their real pockets: what the officer takes is gone from them. The core refuses
	-- moves once the two have walked apart.
	local ok, reason = officer:openStash("player:" .. target.citizenid, { label = target.fullname })
	if not ok then
		officer:notify(Jobs.why(reason), "error")
	end
end)

---------------------------------------------------------------------------
-- Fines
---------------------------------------------------------------------------

local REASON = 40 -- characters: the core's journal keeps 60 of "Fine: ..."

-- From one of their accounts to the police's: both, or neither.
local function collect(society: string, target, amount: number, text: string)
	local ok, reason
	for _, account in Config.fine.accounts do
		ok, reason = XEL.society.deposit(society, target, account, amount, text)
		if ok or reason ~= "not_enough_money" then
			break
		end
	end
	return ok, reason
end

XEL.registerCommand("fine", {
	help = function() return say("helpFine") end,
	playersOnly = true,
	args = {
		{ name = "player", type = "player" },
		{ name = "amount", type = "int", min = 1, max = Config.fine.max },
		{ name = "reason", type = "text", optional = true },
	},
}, function(ctx, args)
	local officer, target, rule = ctx.player, args.player, Config.fine
	local why = args.reason and XEL.trim((args.reason:gsub("%c", " "))) or ""
	if (utf8.len(why) or math.huge) > REASON then
		return officer:notify(say("tooLong", { max = REASON }), "error")
	end
	if not can(officer, rule, target) then
		return
	end
	if not XEL.cooldown(officer.source, "fine", rule.pause) then
		return officer:notify(say("slowDown"), "warning")
	end

	local name, amount = target.fullname, XEL.money(args.amount)
	local alone = Jobs.once("fine:" .. target.citizenid, function()
		officer:notify(say("fineAsked", { name = name }), "info")
		local yes = target:confirm(
			say("fineTitle", { amount = amount }),
			say(why ~= "" and "fineTextWhy" or "fineText", { name = officer.fullname, amount = amount, reason = why })
		)
		if not yes then
			return officer:notify(say("fineRefused", { name = name }), "warning")
		end
		if not can(officer, rule, target) then
			return
		end
		local text = say(why ~= "" and "fineReasonWhy" or "fineReason", { reason = why })
		local ok, reason = collect(officer.job.name, target, args.amount, text)
		if not ok then
			return officer:notify(Jobs.why(reason), "error")
		end
		officer:notify(say("finePaid", { name = name, amount = amount }), "success")
		target:notify(say("youPaid", { amount = amount }), "info")
	end)
	if not alone then
		officer:notify(say("somebodyElse"), "warning")
	end
end)

---------------------------------------------------------------------------
-- Licences: the `licences` metadata, {weapon = true}
---------------------------------------------------------------------------

local function licence_list(): string
	local list = {}
	for id in Config.licences do
		table.insert(list, id)
	end
	table.sort(list)
	return table.concat(list, ", ")
end

XEL.registerCommand("licence", {
	help = function() return say("helpLicence") end,
	playersOnly = true,
	args = {
		{ name = "action", type = "string", help = "give or remove" },
		{ name = "player", type = "player" },
		{ name = "type", type = "string", help = licence_list() },
	},
}, function(ctx, args)
	local officer, target = ctx.player, args.player
	local action, kind = args.action:lower(), args.type:lower()
	if action ~= "give" and action ~= "remove" then
		return officer:notify(say("licenceHow"), "error")
	end
	local rule = Config.licences[kind]
	if not rule then
		return officer:notify(say("licenceUnknown", { list = licence_list() }), "error")
	end
	if target == officer then
		return officer:notify(say("notYourself"), "error")
	end
	-- Paperwork: they needn't stand next to each other.
	if not Jobs.can(officer, LAW, rule.grade) then
		return
	end

	local old = target:getMeta("licences")
	-- A copy: what we keep of them changes only when the core says so.
	local held = type(old) == "table" and table.clone(old) or {}
	local give = action == "give"
	if (held[kind] == true) == give then
		return officer:notify(say("licenceSame"), "warning")
	end
	held[kind] = give or nil
	local ok, reason = target:setMeta("licences", held)
	if not ok then
		return officer:notify(Jobs.why(reason), "error")
	end
	local licence = Jobs.name("licences", kind)
	officer:notify(
		say(give and "licenceGiven" or "licenceTaken", { name = target.fullname, licence = licence }),
		"success"
	)
	target:notify(say(give and "youGotLicence" or "youLostLicence", { licence = licence }), give and "success" or "warning")
end)
