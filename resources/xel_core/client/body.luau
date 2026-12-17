-- The character in the game: putting them where they were, as who they were, and
-- what happens when they go down.

Body = { down = false, placed = false }

local has_health = type(health) == "table" and type(health.revive) == "function"
local respawn_at = nil -- when they may give up waiting

local function wait_for(check, seconds: number): boolean
	local till = now() + seconds
	while now() < till do
		if check() then
			return true
		end
		XEL.wait(250)
	end
	return false
end

local function go_to(at)
	teleport.to(at.x, at.y, at.z)
	XEL.wait(500)
	wait_for(function()
		return not teleport.busy()
	end, 60)
end

-- The platform writes a model as 16 hex digits.
local function full(model: string): string
	return string.rep("0", 16 - #model) .. model:lower()
end

local function hold(on_: boolean)
	local settings = Page.settings
	if has_health and settings and settings.death then
		health.hold(on_)
	end
end

net.on("xel:client:spawn", function(where)
	XEL.thread(function()
		Body.placed = false
		if where.position and teleport then
			go_to(where.position)
		end
		if where.model and skin and skin.current() ~= full(where.model) then
			skin.set(where.model)
			wait_for(function()
				return skin.current() == full(where.model)
			end, 12)
			XEL.wait(1000)
		end
		Body.placed = true
		hold(true)
		net.emit("xel:spawned")
		if where.dead and has_health then
			health.set(0)
		end
	end)
end)

-- The platform lets a death go after a model change or a new character: ask again.
set_interval(3000, function()
	if XEL.player and Body.placed then
		hold(true)
	end
end)

-- The game's own controls, kept from it (sixm after build 192). Unlike HoldKeys, the
-- chat, menus and the rest of the keyboard go on working.
local FIGHT = { "attack", "aim", "punch", "grapple", "wheel", "jump", "enter" }
local WALK = { "INPUT_MOVE_UD", "INPUT_MOVE_LR", "INPUT_MOVE_UP_ONLY" }
local reasons = {} -- control -> {why = true}

function Body.block(why: string, controls, on_: boolean)
	if type(input.block) ~= "function" then
		return
	end
	for _, control in controls do
		local r = reasons[control] or {}
		local before = next(r) ~= nil
		r[why] = on_ or nil
		reasons[control] = r
		if before ~= (next(r) ~= nil) then
			pcall(input.block, control, not before)
		end
	end
end

-- Keeps them on the ground: they can't move, and lie down if a pose for it is known.
local function lie()
	HoldKeys("down", true)
	Body.block("down", WALK, true)
	Body.block("down", FIGHT, true)
	Anim.play("down")
end

local function stand()
	HoldKeys("down", false)
	Body.block("down", WALK, false)
	Body.block("down", FIGHT, false)
	Anim.stop()
end

-- In handcuffs: they walk, and that is all.
local function follow_cuffs()
	local p = XEL.player
	Body.block("cuffs", FIGHT, p ~= nil and p.metadata.cuffed == true)
end
XEL.on("playerLoaded", follow_cuffs)
XEL.on("playerUpdated", follow_cuffs)

-- Weapons that left their pockets. The game refuses in a car or while they are dead, so
-- it is asked again for a while; the server doesn't let such a weapon hurt anyone.
net.on("xel:body:disarm", function(hashes)
	if type(weapon) ~= "table" or type(weapon.remove) ~= "function" or type(hashes) ~= "table" then
		return
	end
	XEL.thread(function()
		for _, hash in hashes do
			for _ = 1, 20 do
				local called, ok, why = pcall(weapon.remove, hash)
				if not called or ok or why == "not carried" or why == "bare hands" then
					break
				end
				XEL.wait(3000)
			end
		end
	end)
end)

net.on("xel:body:clearStreet", function(at, radius, id)
	local count = 0
	if type(car) == "table" and type(car.clear_street) == "function" and type(radius) == "number" then
		XEL.thread(function()
			-- 32 at most each time, and 100 metres.
			for _ = 1, 6 do
				local called, n = pcall(car.clear_street, math.clamp(radius, 1, 100), at)
				if not called or type(n) ~= "number" or n == 0 then
					break
				end
				count += n
				XEL.wait(200)
			end
			if id then
				net.emit("xel:street:cleared", id, count)
			end
		end)
	elseif id then
		net.emit("xel:street:cleared", id, 0)
	end
end)

net.on("xel:body:heading", function(id)
	local self = me()
	local p = self and player(self.id)
	net.emit("xel:heading", id, p and p.heading)
end)

-- They just died: up again before the game does it its own way, and on the ground for us.
net.on("xel:body:lift", function()
	if not has_health then
		return
	end
	XEL.thread(function()
		XEL.wait(1200) -- the fall
		for _ = 1, 14 do
			if health.revive() then
				break
			end
			XEL.wait(400)
		end
		if Body.down then
			lie()
		end
	end)
end)

-- The death screen as last shown: shown again with the other button when the player changes
-- between the keyboard and a controller.
local death_shown = nil

net.on("xel:client:death", function(d)
	if d.visible then
		Body.down = true
		respawn_at = now() + d.seconds
		d.key = Page.keyLabel("interact")
		death_shown = d
		Page.dismiss()
		Page.show("death", d)
		if not Page.works then
			ui.notify("You are down. Wait for help.", 8000)
		end
	else
		Body.down, respawn_at, death_shown = false, nil, nil
		stand()
		Page.hide("death", { visible = false })
	end
end)

Page.onInput(function()
	if death_shown and respawn_at then
		death_shown.key = Page.keyLabel("interact")
		death_shown.seconds = math.max(0, respawn_at - now())
		Page.show("death", death_shown)
	end
end)

on("tick", function()
	if respawn_at and now() >= respawn_at and Page.pressed("interact") then
		respawn_at = now() + 5 -- asked; again in a moment if nothing came of it
		net.emit("xel:respawn")
	end
end)

net.on("xel:body:revive", function(at)
	if not has_health then
		return
	end
	XEL.thread(function()
		-- Still dead for the game: both at once. Else they were only lying there.
		for _ = 1, 4 do
			local ok = if at then health.revive(at.x, at.y, at.z) else health.revive()
			if ok then
				return
			end
			XEL.wait(250)
		end
		health.set(100000)
		if at and teleport then
			teleport.to(at.x, at.y, at.z)
		end
	end)
end)

-- For the staff: another look, until they choose a character or ask for their own.
net.on("xel:body:look", function(model)
	if skin and type(model) == "string" and model:match("^%x+$") then
		skin.set(model)
	end
end)

net.on("xel:body:heal", function()
	if has_health then
		health.set(100000) -- the platform stops at the character's own maximum
	end
end)

net.on("xel:body:kill", function()
	if has_health then
		health.set(0)
	end
end)

net.on("xel:body:teleport", function(at)
	if teleport and type(at) == "table" then
		teleport.to(at.x, at.y, at.z)
	end
end)

-- The car they sit in is being taken away: the platform puts whoever moves by script
-- down on foot, and leaves the car where it is.
net.on("xel:body:getOut", function()
	local self = me()
	local p = self and player(self.id)
	if teleport and p and p.pos then
		teleport.to(p.pos.x + 2.5, p.pos.y, p.pos.z + 0.3)
	end
end)

XEL.on("playerUnloaded", function()
	Body.down, Body.placed, respawn_at = false, false, nil
	stand()
	Body.block("cuffs", FIGHT, false)
	hold(false)
	Page.dismiss()
	Page.hide("death", { visible = false })
end)
