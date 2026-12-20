-- The lines of this resource in the job menu (the key of xel_core's Config.keys.jobmenu). Each runs what its command
-- runs, with the nearest person as the one it is done to: every check stays in the command's function.

local say = Jobs.say
local LAW, MEDICAL = { "law" }, { "medical" }

local function line(key: string)
	return function()
		return say(key)
	end
end

-- The lowest grade any licence needs: the line shows from there, and each one checks its own.
local function licence_grade(): number
	local least = math.huge
	for _, rule in Config.licences do
		least = math.min(least, rule.grade or 0)
	end
	return least == math.huge and 0 or least
end

XEL.registerJobAction("cuff", {
	label = line("menuCuff"), icon = "cuffs", types = LAW, grade = Config.cuffs.grade, target = true, reach = Config.reach, order = 10,
}, function(officer, target)
	Jobs.setCuffs(officer, target, true)
end)

XEL.registerJobAction("uncuff", {
	label = line("menuUncuff"), icon = "cuffs", types = LAW, grade = Config.cuffs.grade, target = true, reach = Config.reach, order = 11,
}, function(officer, target)
	Jobs.setCuffs(officer, target, false)
end)

XEL.registerJobAction("search", {
	label = line("menuSearch"), icon = "bag", types = LAW, grade = Config.search.grade, target = true, reach = Config.reach, order = 20,
}, function(officer, target)
	Jobs.search(officer, target)
end)

XEL.registerJobAction("fine", {
	label = line("menuFine"), icon = "paper", types = LAW, grade = Config.fine.grade, target = true, reach = Config.reach, order = 30,
}, function(officer, target)
	-- Asked of the officer before the form: the form would be for nothing.
	if target == officer or not Jobs.can(officer, LAW[1], Config.fine.grade, target) then
		return
	end
	local form = officer:input({
		title = say("menuFine"),
		text = target.fullname,
		fields = {
			{ name = "amount", label = say("fineAmount"), type = "number", min = 1, max = Config.fine.max, required = true },
			{ name = "reason", label = say("fineWhy"), type = "text", max = 40 },
		},
	})
	if form then
		Jobs.fine(officer, target, form.amount, form.reason)
	end
end)

XEL.registerJobAction("licence", {
	label = line("menuLicence"), icon = "id", types = LAW, grade = licence_grade(), target = true, reach = Config.reach, order = 40,
}, function(officer, target)
	if target == officer or not Jobs.can(officer, LAW[1], licence_grade()) then
		return
	end
	local held = target:getMeta("licences")
	held = type(held) == "table" and held or {}
	local items = {}
	for kind, rule in Config.licences do
		local has = held[kind] == true
		table.insert(items, {
			label = Jobs.name("licences", kind),
			right = say(has and "licenceRemove" or "licenceGive"),
			icon = has and "cross" or "plus",
			disabled = officer.job.grade.level < (rule.grade or 0),
			value = kind,
		})
	end
	table.sort(items, function(a, b)
		return a.value < b.value
	end)
	local kind = officer:menu({ title = say("menuLicence"), subtitle = target.fullname, items = items })
	if kind then
		-- Read again: another officer may have changed it meanwhile.
		local now_held = target:getMeta("licences")
		local has = type(now_held) == "table" and now_held[kind] == true
		Jobs.licence(officer, target, has and "remove" or "give", kind)
	end
end)

-- These two choose for themselves: the nearest person they can be done to (in handcuffs or
-- down and on foot; in a vehicle), not whoever stands nearest.
XEL.registerJobAction("putin", {
	label = line("menuPutIn"), icon = "car", types = { "law", "medical" }, grade = Config.seat.grade, order = 50,
}, function(officer)
	Jobs.putInNearest(officer)
end)

XEL.registerJobAction("takeout", {
	label = line("menuTakeOut"), icon = "car", types = { "law", "medical" }, grade = Config.seat.grade, order = 51,
}, function(officer)
	Jobs.takeOutNearest(officer)
end)

-- The nearest one in handcuffs, on foot, and letting go: the server checks it twice a second.
XEL.registerJobAction("escort", {
	label = line("menuEscort"), icon = "cuffs", types = LAW, grade = Config.escort.grade, order = 45,
}, function(officer)
	Jobs.escortNearest(officer)
end)

XEL.registerJobAction("unescort", {
	label = line("menuUnescort"), icon = "cuffs", types = LAW, grade = Config.escort.grade, order = 46,
}, function(officer)
	Jobs.stopEscort(officer)
end)

-- Nobody chosen: the nearest person who is down, as /rescue alone does.
XEL.registerJobAction("rescue", {
	label = line("menuRescue"), icon = "heart", types = MEDICAL, grade = Config.rescue.grade, order = 10,
}, function(medic)
	Jobs.rescue(medic, nil)
end)

XEL.registerJobAction("treat", {
	label = line("menuTreat"), icon = "bandage", types = MEDICAL, grade = Config.treat.grade, target = true, reach = Config.reach,
	order = 20,
}, function(medic, target)
	Jobs.care(medic, target, Config.treat, false)
end)
