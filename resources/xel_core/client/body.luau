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

net.on("xel:client:death", function(d)
	if d.visible then
		Body.down = true
		respawn_at = now() + d.seconds
		Page.dismiss()
		Page.show("death", d)
		if not Page.works then
			ui.notify("You are down. Wait for help.", 8000)
		end
	else
		Body.down, respawn_at = false, nil
		Page.hide("death", { visible = false })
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
		for _ = 1, 12 do
			local ok = if at then health.revive(at.x, at.y, at.z) else health.revive()
			if ok then
				return
			end
			XEL.wait(500)
		end
		print("could not be brought back: the game refused")
	end)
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
	hold(false)
	Page.dismiss()
	Page.hide("death", { visible = false })
end)
