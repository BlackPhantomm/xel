-- Dealerships. player:buyVehicle takes the money and writes the papers in one step.

local say = Shop.say

-- Where the new vehicle will wait: the garage the place names, else the nearest
-- delivery spot, else the nearest garage. Nil when the map has none.
local function delivery(place)
	local wanted = place.data.garage and tostring(place.data.garage)
	for _, kind in { "dealerdelivery", "garage" } do
		local best, least = nil, math.huge
		for _, p in XEL.getPlaces(kind) or {} do
			if wanted and p.name == wanted then
				return p
			end
			local d = XEL.distance(p, place)
			if d < least and not p.data.job then
				best, least = p, d
			end
		end
		if best and not wanted then
			return best
		end
	end
	if wanted then
		print(`dealership "{place.name}": no garage called "{wanted}"`)
	end
	return nil
end

local function buy(player, place, vehicle, account: string)
	local garage = delivery(place)
	if not garage then
		return player:notify(say("noGarage"), "error")
	end
	if not Shop.here(player, place) or not Shop.ready(player) then
		return
	end
	local bought, reason = player:buyVehicle(vehicle.model, vehicle.price, account, { label = vehicle.label, garage = garage.name })
	if not bought then
		return player:notify(Shop.why(reason), "error")
	end

	local here = false
	if Config.dealership.handOver and player.source then
		local spot
		for _, p in XEL.getPlaces("vehiclespawn") or {} do
			if p.name == place.name then
				spot = p
			end
		end
		-- No room, or another one of theirs in use: then it waits in the garage.
		here = XEL.vehicles.takeOut(player, bought.id, spot and { at = spot, heading = tonumber(spot.data.heading) or spot.heading } or nil) ~= nil
	end
	player:notify(here and say("boughtHere", { label = vehicle.label }) or say("boughtVehicle", { label = vehicle.label, garage = `{garage.label} ({garage.name})` }), "success", 8000)
	local cut = math.floor(vehicle.price * Config.dealership.share / 100)
	if cut > 0 then
		local ok
		ok, reason = XEL.society.add(Config.dealership.society, cut, say("shareReason", { label = vehicle.label }))
		if not ok then
			print(`dealership: {cut} not paid to {Config.dealership.society}: {reason}`)
		end
	end
end

local function confirm(player, place, vehicle)
	local ways = {}
	for _, account in Config.accounts do
		local have = player:getMoney(account)
		table.insert(ways, {
			label = say(account == "bank" and "payBank" or "payCash"),
			right = XEL.money(have),
			disabled = have < vehicle.price,
			value = account,
		})
	end
	local account = player:menu({ title = vehicle.label, subtitle = XEL.money(vehicle.price), items = ways })
	if account and Shop.here(player, place) then
		buy(player, place, vehicle, account)
	end
end

local function browse(player, place, category)
	while Shop.near(player, place) do
		local items = {}
		for i, vehicle in category.vehicles do
			items[i] = { label = vehicle.label, right = XEL.money(vehicle.price), value = i }
		end
		local choice = player:menu({ title = Shop.name("categories", category.id), subtitle = Shop.purse(player), items = items })
		if not choice or not Shop.here(player, place) then
			return
		end
		confirm(player, place, category.vehicles[choice])
	end
end

local function open(player, place)
	-- `category` in the place's data: a dealership that sells only those.
	local only = place.data.category
	local items = {}
	for i, category in Config.vehicles do
		if only == category.id then
			return browse(player, place, category)
		end
		items[i] = { label = Shop.name("categories", category.id), right = tostring(#category.vehicles), value = i }
	end
	if only then
		print(`dealership "{place.name}": no category called "{only}" in vehicles.luau`)
	end
	while Shop.near(player, place) do
		local choice = player:menu({ title = place.label, subtitle = Shop.purse(player), items = items })
		if not choice or not Shop.here(player, place) then
			return
		end
		browse(player, place, Config.vehicles[choice])
	end
end

local ids = {}
for _, category in Config.vehicles do
	table.insert(ids, category.id)
end

XEL.registerPlaceType("dealership", {
	label = function() return say("dealership") end,
	prompt = function() return say("dealershipPrompt") end,
	icon = "blip_tips_car",
	ped = "s_m_x_aa_shopkeepercarsales_00",
	radius = 3,
	group = "garages",
	need = true,
	next = "dealerdelivery",
	jobs = { Config.dealership.society }, -- in the checklist of the job that gets a part of each sale
	public = true, -- yet everyone buys there
	fields = {
		category = "to sell only one: " .. table.concat(ids, ", "),
		garage = "name of the garage vehicles are delivered to (else the nearest)",
	},
}, open)
