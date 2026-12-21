-- XEL framework (https://github.com/xel-framework/xel). Copyright (c) the XEL authors. LGPL-3.0-or-later: see LICENSE.
local SLOTS, EVERY = 6, 300 -- milliseconds between two looks: things dropped together come together
local me = GetCurrentResourceName()
local piles, dirty = {}, false -- as xel_core last gave them
local slot_of, written, up = {}, {}, {} -- pile -> slot; slot -> its file's text; slot -> it runs
local told = false
local fresh, off = false, false -- one was just started; they aren't there at all

local function number(v)
	return type(v) == 'number' and v == v and v > -100000 and v < 100000
end

-- The object for a pile: the thing itself when there is only one kind of it, else a box. Two objects of one model closer
-- than two metres can be taken for each other by the platform, so a neighbour gets another box.
local function model_for(pile, chosen)
	local wanted = {}
	local model = pile.item and Config.models[pile.item]
	if pile.item and not model then
		for _, like in ipairs(Config.like or {}) do
			if pile.item:sub(1, #like[1]) == like[1] then
				model = Config.models[like[2]]
				break
			end
		end
	end
	wanted[1] = model
	for i = 0, #Config.boxes - 1 do
		wanted[#wanted + 1] = Config.boxes[(pile.id + i) % #Config.boxes + 1]
	end
	for _, model in ipairs(wanted) do
		local free = true
		for _, other in ipairs(chosen) do
			local dx, dy, dz = other.x - pile.x, other.y - pile.y, other.z - pile.z
			if other.model == model and dx * dx + dy * dy + dz * dz < 2.5 * 2.5 then
				free = false
			end
		end
		if free then
			return model
		end
	end
	return wanted[1]
end

-- A slot is made anew as a whole, and what is in it blinks. So a new pile goes where its neighbours aren't.
local function slot_for(pile, all)
	local best, most = 1, -1
	for n = 1, SLOTS do
		local least = 1e9
		for _, other in ipairs(all) do
			if slot_of[other.id] == n then
				local dx, dy = other.x - pile.x, other.y - pile.y
				least = math.min(least, dx * dx + dy * dy)
			end
		end
		if least > most then
			best, most = n, least
		end
	end
	return best
end

local function apply()
	local list, seen = piles, {}
	for _, pile in ipairs(list) do
		seen[pile.id] = true
	end
	for id in pairs(slot_of) do
		if not seen[id] then
			slot_of[id] = nil
		end
	end
	local texts, chosen = {}, {}
	for _, pile in ipairs(list) do
		slot_of[pile.id] = slot_of[pile.id] or slot_for(pile, list)
		local model = model_for(pile, chosen)
		chosen[#chosen + 1] = { x = pile.x, y = pile.y, z = pile.z, model = model }
		local n = slot_of[pile.id]
		texts[n] = texts[n] or {}
		table.insert(texts[n], ('{"model":"0x%s","pos":[%.3f,%.3f,%.3f],"rotation":[0,0,%d],"solid":%s,"frozen":%s,"distance":%d}'):format(
			model, pile.x, pile.y, pile.z - Config.down, (pile.id * 67) % 360, tostring(Config.solid), tostring(Config.frozen), Config.distance))
	end
	for n = 1, SLOTS do
		local text = texts[n] and '{"version":1,"objects":[' .. table.concat(texts[n], ',') .. ']}' or nil
		if text ~= written[n] then
			written[n] = text
			if not text then
				up[n] = nil
				ExecuteCommand('stop ' .. me .. '_' .. n)
			elseif SaveResourceFile(me, 'slots/' .. n .. '/maps/pile.map.json', text) then
				up[n] = true
				ExecuteCommand('restart ' .. me .. '_' .. n)
				if fresh == false then
					fresh = true
				end
			elseif not told then
				told = true
				print("can't write into resources/" .. me .. '/slots: nothing dropped is shown')
			end
		end
	end
end

-- From xel_core, each time something changed: all there is, {{id, x, y, z, item?}}.
exports('show', function(list)
	local clean = {}
	for _, pile in ipairs(type(list) == 'table' and list or {}) do
		if type(pile) == 'table' and number(pile.id) and number(pile.x) and number(pile.y) and number(pile.z) and #clean < 300 then
			clean[#clean + 1] = { id = math.floor(pile.id), x = pile.x + 0.0, y = pile.y + 0.0, z = pile.z + 0.0, item = type(pile.item) == 'string' and pile.item or nil }
		end
	end
	piles, dirty = clean, true
	return true
end)

CreateThread(function()
	-- Started again while xel_core ran on: what lies there already.
	pcall(function()
		exports.xel_core:dropsAgain()
	end)
	while true do
		Wait(EVERY)
		if dirty and not off then
			dirty = false
			apply()
		elseif fresh then
			-- The first time, see that they are there: else the server's window would say so at each drop.
			fresh = nil
			local there = false
			for n in pairs(up) do
				there = there or pcall(function()
					return exports[me .. '_' .. n]:here()
				end)
			end
			if not there then
				off = true
				print('resources/' .. me .. '_1 and the others are missing: what is dropped has no object. See the README of ' .. me .. '.')
			end
		end
	end
end)

AddEventHandler('onResourceStop', function(name)
	if name == me then
		for n in pairs(up) do
			ExecuteCommand('stop ' .. me .. '_' .. n)
		end
	end
end)
