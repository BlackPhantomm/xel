-- XEL framework (https://github.com/xel-framework/xel). Copyright (c) the XEL authors. LGPL-3.0-or-later: see LICENSE.
-- Taking xel_grow's products, in the game: what the server says, applied; and what a lying or older server can't make
-- it do. Ported from #46 by BlackPhantomm (tests/drugs_cases.luau), with the walking pace added.
local passed, failed = 0, 0
local function case(name, fn)
	local ok, why = pcall(fn)
	if ok then passed += 1 HOST.print("ok    grow use: " .. name) else failed += 1 HOST.print("FAIL  grow use: " .. name .. "\n      " .. tostring(why)) end
end
local function eq(a, b, what)
	if a ~= b then error(`{what or "value"}: {tostring(a)} instead of {tostring(b)}`, 2) end
end

-- What 197 and later have. The game takes only the names it knows, as the platform does.
local filter, stamina, armour_set, pace = nil, nil, nil, nil
screen = { filter = function(name, how)
	if name ~= nil and name ~= "POSTFX_DRUG_cokeGOOD" and name ~= "MKU_drugtrip_intro" and name ~= "Drug_Mandy_Spangled" then
		error("unknown filter " .. tostring(name))
	end
	filter = name and { name = name, strength = how and how.strength } or nil
	return true
end }
armour = { set = function(n) armour_set = n return true end, get = function() return armour_set or 0, 100 end }
function SetStaminaDrainMultiplier(n) stamina = n end
ped = { set = function(opts)
	if opts.move < 0.5 or opts.move > 1.15 then error("pace out of range") end
	pace = if opts.move == 1 then nil else opts.move
	return true
end }
function call() return false end

LOAD()

case("a dose: the filter at its strength, the stamina and the pace", function()
	HOST.server("xel_grow:dose", "POSTFX_DRUG_cokeGOOD", 0.5, 0.5, 0.9)
	eq(filter and filter.name, "POSTFX_DRUG_cokeGOOD", "filter")
	eq(filter.strength, 0.5, "strength")
	eq(stamina, 0.5, "stamina")
	eq(pace, 0.9, "pace")
end)

case("over: all of it let go", function()
	HOST.server("xel_grow:dose", false)
	eq(filter, nil, "filter")
	eq(stamina, nil, "stamina")
	eq(pace, nil, "pace")
end)

case("a name the game doesn't take, a strength, a stamina and a pace out of range", function()
	HOST.server("xel_grow:dose", "scuba", 7, false, false)
	eq(filter, nil, "filter")
	HOST.server("xel_grow:dose", "Drug_Mandy_Spangled", 7, -1, 9)
	eq(filter.strength, 1, "strength")
	eq(stamina, nil, "stamina")
	eq(pace, 1.15, "pace")
	HOST.server("xel_grow:dose", "Drug_Mandy_Spangled", 0.5, false, false)
	eq(pace, nil, "pace given back")
	HOST.server("xel_grow:dose", false)
end)

case("health and armour, only within what the platform takes", function()
	HOST.health = nil
	HOST.server("xel_grow:health", 175)
	eq(HOST.health, 175, "health")
	HOST.server("xel_grow:health", 0) -- only an overdose kills
	HOST.server("xel_grow:health", "lots")
	HOST.server("xel_grow:health", 1e9)
	eq(HOST.health, 175, "health after nonsense")
	HOST.server("xel_grow:armour", 35)
	eq(armour_set, 35, "armour")
	HOST.server("xel_grow:armour", -5)
	eq(armour_set, 35, "armour after nonsense")
end)

case("an overdose: down, and the screen, stamina and pace clear", function()
	HOST.server("xel_grow:dose", "MKU_drugtrip_intro", 0.6, 0.3, 0.85)
	HOST.server("xel_grow:overdose")
	eq(HOST.health, 0, "health")
	eq(filter, nil, "filter")
	eq(stamina, nil, "stamina")
	eq(pace, nil, "pace")
end)

case("the gesture of the bar, and its end", function()
	HOST.server("xel_grow:act", "ambient@scenarios@stand@cheer@smoke@male_b@average@base", "base")
	eq(HOST.anim and HOST.anim.clip, "base", "gesture")
	HOST.server("xel_grow:act", false)
	eq(HOST.anim, nil, "after")
end)

HOST.print(`\n{passed} passed, {failed} failed`)
