-- XEL framework (https://github.com/xel-framework/xel). Copyright (c) the XEL authors. LGPL-3.0-or-later: see LICENSE.
-- Reports, from /report until someone of the staff closes them. Only in memory.

local record = player -- the platform's player(id): elsewhere `player` is a character
local english = Config.text.en

local function say(key: string, values): string
	local text = Config.text[XEL.language(Config.locale)] or english
	return (((text[key] or english[key]):gsub("{(%w+)}", values or {})))
end

-- A notice fades; the line in the chat can be read again.
local function tell(player, text: string, kind: string?)
	if player and player.source then
		player:notify(text, kind, Config.ms)
		net.emit(player.source, "chat:add", { kind = "system", text = text })
	end
end

local function log(text: string)
	if Config.log then
		print(text)
	end
end

-- What they typed, ready to send. The length is looked at before anything walks it.
local function clean(player, text: string): string?
	if #text <= Config.length * 4 then
		text = XEL.trim((text:gsub("%c", " ")))
		local length = utf8.len(text)
		if length and length <= Config.length then
			return text ~= "" and text or nil
		end
	end
	player:notify(say("tooLong", { max = Config.length }), "error")
	return nil
end

local function is_staff(player): boolean
	return player:can(Config.permission) or (Config.group ~= nil and player:isAtLeast(Config.group))
end

local function each_staff(fn): number
	local count = 0
	for _, p in XEL.getPlayers() do
		if is_staff(p) then
			count += 1
			fn(p)
		end
	end
	return count
end

-- {id, key, citizenid, name, text, at, by?, byName?}, oldest first. `key` is the person,
-- whatever character they play; `by` the citizen id of who took it.
local reports = {}
local last = {} -- key -> when they may send the next one: kept when they leave and come back
local next_id = 1

local function is_open(r): boolean
	return table.find(reports, r) ~= nil
end

local function owner_of(r)
	return XEL.getPlayerByCitizenId(r.citizenid)
end

---------------------------------------------------------------------------
-- Players
---------------------------------------------------------------------------

-- Room for one more: the oldest of someone who left makes way, never one of someone here.
local function make_room(): boolean
	if #reports < Config.keep then
		return true
	end
	for i, r in reports do
		if not owner_of(r) then
			log(`[report {r.id}] dropped: the list is full and {r.name} left`)
			table.remove(reports, i)
			return true
		end
	end
	return false
end

XEL.registerCommand("report", {
	help = function() return say("helpReport") end,
	playersOnly = true,
	args = { { name = "text", type = "text", max = Config.length * 4 } },
}, function(ctx, args)
	local player = ctx.player
	local them = record(player.source)
	local text = them and clean(player, args.text)
	if not text then
		return
	end
	local t = now()
	for key, till in last do
		if till <= t then
			last[key] = nil
		end
	end
	local key = them.key
	if last[key] then
		return player:notify(say("slowDown", { seconds = math.ceil(last[key] - t) }), "warning")
	end
	local mine = 0
	for _, r in reports do
		if r.key == key then
			mine += 1
		end
	end
	if mine >= Config.open then
		return player:notify(say("tooMany", { count = mine }), "warning")
	elseif not make_room() then
		return player:notify(say("full"), "error")
	end

	last[key] = t + Config.pause
	local r = { id = next_id, key = key, citizenid = player.citizenid, name = player.fullname, text = text, at = t }
	next_id += 1
	table.insert(reports, r)
	log(`[report {r.id}] #{player.source} {r.name}: {text}`)
	local line = say("new", { id = r.id, name = r.name, source = player.source, text = text })
	local heard = each_staff(function(p)
		tell(p, line, "warning")
	end)
	tell(player, say(heard > 0 and "sent" or "nobody", { id = r.id }), heard > 0 and "success" or "info")
end)

---------------------------------------------------------------------------
-- Staff
---------------------------------------------------------------------------

local function name_of(staff): string
	return Config.names and staff.name or say("staff")
end

-- The first one to do something about a report has it, until they leave.
local function take(r, staff)
	if r.by == staff.citizenid or (r.by and XEL.getPlayerByCitizenId(r.by)) then
		return
	end
	r.by, r.byName = staff.citizenid, staff.name
	tell(owner_of(r), say("taken", { staff = name_of(staff), id = r.id }))
	each_staff(function(p)
		if p ~= staff then
			net.emit(p.source, "chat:add", { kind = "system", text = say("takenBy", { id = r.id, name = staff.name }) })
		end
	end)
	log(`[report {r.id}] taken by {staff.name}`)
end

-- Asked before anything is done, and after each wait: they may have been demoted or have
-- left, and someone else may have closed it.
local function may_act(r, staff): boolean
	if not staff.source or XEL.getPlayer(staff.source) ~= staff then
		return false
	end
	local no = not is_staff(staff) and "notAllowed" or not is_open(r) and "already" or nil
	if no then
		staff:notify(say(no), "error")
	end
	return no == nil
end

-- Moves one of the two to the other. The right to is the one of the core's own commands.
local function move(r, staff, permission: string, bring: boolean)
	local owner = owner_of(r)
	if not staff:can(permission) then
		return staff:notify(say("notAllowed"), "error")
	elseif not owner then
		return staff:notify(say("gone"), "error")
	end
	local who, to = bring and owner or staff, bring and staff or owner
	local a, b = record(who.source), record(to.source)
	if not a or not b or not b.pos then
		return staff:notify(say("failed"), "error")
	elseif a.zone ~= b.zone then
		return staff:notify(say("elsewhere"), "error")
	end
	take(r, staff)
	if bring then
		owner:notify(say("broughtYou", { staff = name_of(staff) }))
	end
	local ok = who:teleport(b.pos)
	staff:notify(say(not ok and "failed" or bring and "brought" or "went", { name = r.name }), ok and "success" or "error")
	log(`[report {r.id}] {staff.name} {bring and "brought them" or "went there"}{ok and "" or ": failed"}`)
end

local ACTIONS = {
	goTo = function(r, staff)
		move(r, staff, "command.tpto", false)
	end,
	bring = function(r, staff)
		move(r, staff, "command.tphere", true)
	end,
	answer = function(r, staff)
		local form = staff:input({
			title = say("report", { id = r.id }),
			text = r.text,
			fields = { { name = "text", label = say("answerLabel"), type = "text", max = Config.length, required = true } },
		})
		if not form or not may_act(r, staff) then
			return
		end
		local text, owner = clean(staff, form.text), owner_of(r)
		if not text then
			return
		elseif not owner then
			return staff:notify(say("gone"), "error")
		end
		take(r, staff)
		tell(owner, say("answered", { staff = name_of(staff), id = r.id, text = text }))
		staff:notify(say("answerSent", { name = r.name }), "success")
		log(`[report {r.id}] {staff.name} answers: {text}`)
	end,
	close = function(r, staff)
		table.remove(reports, table.find(reports, r))
		tell(owner_of(r), say("closed", { staff = name_of(staff), id = r.id }))
		staff:notify(say("youClosed", { id = r.id }), "success")
		log(`[report {r.id}] closed by {staff.name}`)
	end,
}

local function age(r): string
	local minutes = (now() - r.at) // 60
	return minutes < 1 and say("justNow") or say("minutes", { count = minutes })
end

-- The beginning of a text, for a list: a menu has a size it can't go over.
local function beginning(text: string): string
	local cut = utf8.offset(text, 61)
	return cut and cut <= #text and text:sub(1, cut - 1) .. "..." or text
end

-- False when they step back to the list.
local function look(r, staff): boolean
	while may_act(r, staff) do
		local owner = owner_of(r)
		local items = {
			{ label = r.name, right = owner and `#{owner.source}` or say("away"), description = r.text, icon = "person", disabled = true },
			{ label = r.by and say("takenBy", { id = r.id, name = r.byName }) or say("free"), right = age(r), icon = "clock", disabled = true },
		}
		if staff:can("command.tpto") then
			table.insert(items, { label = say("goTo"), icon = "pin", value = "goTo", disabled = not owner })
		end
		if staff:can("command.tphere") then
			table.insert(items, { label = say("bring"), icon = "move", value = "bring", disabled = not owner })
		end
		table.insert(items, { label = say("answer"), icon = "send", value = "answer", disabled = not owner })
		table.insert(items, { label = say("close"), icon = "check", value = "close" })
		local choice = staff:menu({ title = say("report", { id = r.id }), items = items })
		if not choice then
			return false
		elseif not may_act(r, staff) then
			return true
		end
		ACTIONS[choice](r, staff)
		if choice ~= "answer" then
			return true -- moved away from the menu, or nothing left to do
		end
	end
	return true
end

XEL.registerCommand("reports", {
	help = function() return say("helpReports") end,
	playersOnly = true,
	permission = Config.permission,
	group = Config.group,
}, function(ctx)
	local staff = ctx.player
	if #reports == 0 then
		return staff:notify(say("none"))
	end
	local chosen
	repeat
		local items = {}
		for _, r in reports do
			table.insert(items, {
				label = `#{r.id} {r.name}`,
				right = r.by and r.byName or age(r),
				description = beginning(r.text),
				icon = r.by and "check" or "alert",
				value = r,
			})
		end
		chosen = staff:menu({ title = say("title"), subtitle = tostring(#reports), items = items })
	until not chosen or look(chosen, staff)
end)

-- Reports sent while no staff was here.
XEL.on("playerLoaded", function(player)
	if #reports > 0 and is_staff(player) then
		tell(player, say("waiting", { count = #reports }), "warning")
	end
end)
