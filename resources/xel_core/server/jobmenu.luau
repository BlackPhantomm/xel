-- The job menu: one key (Config.keys.jobmenu) shows what someone's job can do, instead of commands with player
-- numbers. Other resources give the lines (XEL.registerJobAction); here they are shown, and the chosen one is handed
-- back to its resource with the nearest person, as the server sees them. That resource then checks everything again,
-- as its command does: this menu is a way in, never a permission.

local Jobmenu = { actions = {} }
Core.jobmenu = Jobmenu

local REACH = 3 -- metres, when an action names none
local MOST = 15 -- metres: further than that is no longer "next to you"

local function names(value: any): { string }?
	if type(value) == "string" then
		value = { value }
	end
	if type(value) ~= "table" then
		return nil
	end
	local list = {}
	for _, v in value do
		if type(v) == "string" and #v <= 40 then
			table.insert(list, v)
		end
	end
	return #list > 0 and list or nil
end

local function text(value: any, most: number): string?
	return type(value) == "string" and value ~= "" and utf8.len(value) ~= nil and utf8.len(value) <= most and value or nil
end

-- A line of another resource. Registered again with the same name, it replaces the one before (a restart).
function Jobmenu.register(resource: string, name: any, def: any)
	if type(name) ~= "string" or not name:match("^[%w_%-]+$") or #name > 40 or type(def) ~= "table" then
		return nil, "a job action needs a plain name and a description"
	end
	local jobs, types = names(def.jobs), names(def.types)
	local label = text(def.label, 60)
	if not label or not (jobs or types) then
		return nil, "a job action needs a label, and jobs or types"
	end
	Jobmenu.actions[resource .. "/" .. name] = {
		resource = resource,
		name = name,
		label = label,
		description = text(def.description, 120),
		icon = text(def.icon, 30),
		jobs = jobs or {},
		types = types or {},
		grade = XEL.int(def.grade, 0) or 0,
		target = def.target == true,
		reach = math.clamp(tonumber(def.reach) or REACH, 1, MOST),
		order = tonumber(def.order) or 100,
	}
	return true
end

-- What this character's job may do, in the order of the menu.
function Jobmenu.lines(c)
	local list = {}
	for id, a in Jobmenu.actions do
		local mine = table.find(a.jobs, c.job.name) or (c.job.type and table.find(a.types, c.job.type))
		if mine and c.job.grade.level >= a.grade then
			table.insert(list, { id = id, action = a })
		end
	end
	table.sort(list, function(x, y)
		if x.action.order ~= y.action.order then
			return x.action.order < y.action.order
		end
		return x.id < y.id
	end)
	return list
end

-- The nearest other character within `reach` metres, from where the server sees everyone. Nil: nobody.
function Jobmenu.nearest(source: number, reach: number)
	local here = player(source)
	local best, least = nil, math.huge
	if not here or not here.pos then
		return nil
	end
	for _, p in XEL.nearbyPlayers(source, reach) do
		local other = player(p.source)
		local d = other and other.pos and XEL.distance(here.pos, other.pos) or math.huge
		if d < least then
			best, least = p, d
		end
	end
	return best
end

local function able(c): boolean
	return c.metadata.isDead ~= true and not c.metadata.cuffed
end

-- Their game said the key was pressed. Nothing else comes from it: which line, and who, are the server's.
local function open(source: number)
	local s = Core.sessions[source]
	local c = s and s.character
	if not c or not XEL.cooldown(source, "jobmenu", 0.5) then
		return
	end
	local lines = Jobmenu.lines(c)
	if #lines == 0 or not able(c) then
		return -- a job without actions: the key is someone else's to use
	end
	if not c.job.onDuty then
		return Core.tell(source, "jobmenu.off_duty", nil, "error")
	end
	local p = XEL.getPlayer(source)
	if not p then
		return
	end
	local items = {}
	for i, line in lines do
		local a = line.action
		items[i] = { label = a.label, description = a.description, icon = a.icon, value = line.id }
	end
	local id = p:menu({ title = c.job.label, subtitle = c.job.grade.label, items = items, back = false })
	-- The menu may have stayed open a while: same character, same job, on duty, and the line still theirs.
	local now_c = s.character
	if not id or Core.sessions[source] ~= s or now_c ~= c or not now_c.job.onDuty or not able(now_c) then
		return
	end
	local a = Jobmenu.actions[id]
	local still = false
	for _, line in Jobmenu.lines(now_c) do
		still = still or line.id == id
	end
	if not a or not still then
		return
	end
	local target = nil
	if a.target then
		target = Jobmenu.nearest(source, a.reach)
		if not target then
			return Core.tell(source, "jobmenu.nobody", nil, "warning")
		end
	end
	emit("xel:jobAction", source, a.resource, a.name, target and target.source or nil)
end

net.on("xel:jobmenu", function(source)
	XEL.thread(open, source)
end)
