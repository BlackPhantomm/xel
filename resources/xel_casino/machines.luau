-- XEL framework (https://github.com/xel-framework/xel). Copyright (c) the XEL authors. LGPL-3.0-or-later: see LICENSE.
-- The slot machine, one person at a time, and the wheel of fortune.

local say = Casino.say

---------------------------------------------------------------------------
-- Slots
---------------------------------------------------------------------------

local S = { alone = true }
Kinds.casino_slots = S
local slots = Config.slots
local odds = Games.slotOdds(slots.reels, slots.pays)
if odds.back >= 1 then
	print(string.format("[casino] the slot machine gives back %.1f %% of what is bet: it loses money", odds.back * 100))
end
local top = 0
for _, line in slots.pays do
	top = math.max(top, line[4])
end

-- phase: open, spin
function S.open(t)
	local bets = {}
	local low, high = XEL.int(tonumber(t.place.data.min), 1) or 1, XEL.int(tonumber(t.place.data.max), 1) or 10000000
	for _, n in slots.bets do
		if n >= low and n <= high then
			table.insert(bets, n)
		end
	end
	t.bets = #bets > 0 and bets or slots.bets
	t.rule = { min = t.bets[1], max = t.bets[#t.bets] }
	t.phase = "open"
	t.stops = t.stops or { math.random(#slots.reels[1]), math.random(#slots.reels[2]), math.random(#slots.reels[3]) }
end

function S.idle(t): boolean
	return t.phase == "open"
end

function S.view(t)
	return { phase = t.phase, round = t.round or 0, stops = t.stops, win = t.win, line = t.line, bet = t.bet }
end

local function spin(t, cid: string, bet: number)
	local ok, why = Casino.take(cid, t.key, bet)
	if not ok then
		t.phase = "open"
		local player = XEL.getPlayerByCitizenId(cid)
		if player then
			Tables.say(player, why or "failed")
		end
		return Tables.show(t)
	end
	t.stakes[cid] = bet
	local line = {}
	for i = 1, 3 do
		t.stops[i] = math.random(#slots.reels[i])
		line[i] = slots.reels[i][t.stops[i]]
	end
	local times, which = Games.slotPays(line, slots.pays)
	local back = { [cid] = bet * times }
	Tables.payOut(t, back)
	t.round = (t.round or 0) + 1
	t.bet, t.win, t.line = bet, bet * times, which
	Tables.show(t)
	XEL.wait(slots.spin * 1000)
	Tables.deliver(back)
	t.phase = "open"
	Tables.show(t)
end

function S.act(t, player, what: string, a: any)
	if what ~= "spin" or t.phase ~= "open" then
		return
	elseif type(a) ~= "number" or not table.find(t.bets, a) then
		return Tables.say(player, "badBet")
	elseif not Tables.may(t, player, a, a * top) or t.phase ~= "open" then
		return
	end
	t.phase = "spin"
	Tables.step(t, spin, player.citizenid, a)
end
function S.left() end
function S.tick(t)
	if t.phase == "spin" then
		t.phase = "open" -- a turn that broke
	end
end

function S.setup(t)
	local pays = {}
	for i, line in slots.pays do
		pays[i] = { line[1], line[2], line[3], line[4] }
	end
	return { bets = t.bets, reels = slots.reels, pays = pays, spin = slots.spin, chance = odds.each }
end

function S.odds(_, rows, page)
	return {
		{ page.back, Casino.percent(odds.back), true },
		{ page.edge, Casino.percent(1 - odds.back) },
		{ rows.hits, Casino.percent(odds.hits) },
	}
end

---------------------------------------------------------------------------
-- The wheel of fortune
---------------------------------------------------------------------------

local W = {}
Kinds.casino_wheel = W
local parts = Config.wheel.parts

-- phase: open, spin, paid
function W.open(t)
	t.phase, t.till = "open", nil
	t.rule = {}
end
function W.idle(t): boolean
	return t.phase == "open"
end
function W.view(t, player)
	return { phase = t.phase, round = t.round or 0, part = t.part, who = t.who, me = t.cid == player.citizenid, left = t.till and math.max(0, math.floor((t.till - now()) * 1000)) or nil }
end

local function turn(t, player)
	local cid = player.citizenid
	local part = Games.wheelDraw(parts)
	if not Casino.turn(cid, parts[part]) then
		t.phase = "open"
		Tables.say(player, "spunToday")
		return Tables.show(t)
	end
	t.part, t.cid, t.who = part, cid, player.fullname
	t.round = (t.round or 0) + 1
	t.till = now() + Config.wheel.spin
	Tables.show(t)
	XEL.wait(Config.wheel.spin * 1000)
	t.phase, t.till = "paid", now() + 4
	XEL.thread(Casino.deliver, cid)
	Tables.show(t)
end

function W.act(t, player, what: string)
	if what == "spin" and t.phase == "open" then
		t.phase = "spin"
		Tables.step(t, turn, player)
	end
end
function W.left() end
function W.tick(t)
	if t.phase == "paid" and now() >= t.till or t.phase == "spin" then
		W.open(t)
		Tables.show(t)
	end
end

local function label(part): string
	local amount = XEL.int(part.amount, 1) or 1
	if part.give == "chips" then
		return Casino.count(amount)
	elseif part.give == "money" then
		return XEL.money(amount)
	elseif part.give == "item" then
		local def = XEL.shared.items[part.name]
		return (amount > 1 and amount .. " " or "") .. (def and def.label or part.name)
	end
	return "\u{2013}"
end

function W.setup()
	local out = {}
	for i, part in parts do
		out[i] = { give = part.give, label = label(part), share = part.share or 1 }
	end
	return { parts = out, spin = Config.wheel.spin }
end

-- What there is to win, the same things together.
function W.odds(_, _, page)
	local all, sums, order = 0, {}, {}
	for _, part in parts do
		local name = part.give == "nothing" and page.noPrize or part.give == "chips" and `{label(part)} {say("chip")}` or label(part)
		if not sums[name] then
			sums[name] = 0
			table.insert(order, name)
		end
		sums[name] += part.share or 1
		all += part.share or 1
	end
	table.sort(order, function(a, b)
		return sums[a] > sums[b] or sums[a] == sums[b] and a < b
	end)
	local out = {}
	for i, name in order do
		out[i] = { name, Casino.percent(sums[name] / all) }
	end
	return out
end
