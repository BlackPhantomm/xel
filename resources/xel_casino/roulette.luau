-- XEL framework (https://github.com/xel-framework/xel). Copyright (c) the XEL authors. LGPL-3.0-or-later: see LICENSE.
-- Roulette. Bets are open until the count reaches zero, everyone who has bet is ready, or the croupier
-- spins. The number is drawn after that, and paid into the book at once: what the wheel shows
-- afterwards is already so.

local say = Casino.say
local R = { croupier = true }
Kinds.casino_roulette = R

-- phase: open, close, spin, paid
function R.open(t)
	t.rule = Tables.rule(t.place, Config.roulette)
	t.phase, t.till, t.number, t.won = "open", nil, nil, nil
	t.bets = {} -- citizen id -> {name, tone, spots, ready}
	t.last = t.last or {}
	t.round = (t.round or 0) + 1
	House.calm(t)
end

function R.idle(t): boolean
	return t.phase == "open"
end

local function tone(t): number
	for i = 1, 8 do
		local free = true
		for _, bet in t.bets do
			free = free and bet.tone ~= i
		end
		if free then
			return i
		end
	end
	return 1
end

function R.view(t, player)
	local others, mine = {}, t.bets[player.citizenid]
	for cid, bet in t.bets do
		if next(bet.spots) ~= nil then
			table.insert(others, { name = bet.name, tone = bet.tone, spots = bet.spots, total = t.stakes[cid] or bet.total, ready = bet.ready, me = cid == player.citizenid, won = t.won and t.won[cid] })
		end
	end
	table.sort(others, function(a, b)
		return a.tone < b.tone
	end)
	local seq = t.seqs and t.seqs[player.citizenid]
	return {
		phase = t.phase,
		round = t.round,
		left = t.till and math.max(0, math.floor((t.till - now()) * 1000)) or nil,
		number = t.phase ~= "open" and t.phase ~= "close" and t.number or nil,
		bets = others,
		spots = mine and mine.spots or {},
		ready = mine and mine.ready or false,
		seq = seq,
		last = t.last,
	}
end

local function spots_of(value: any)
	if type(value) ~= "table" then
		return nil
	end
	local out, total, count = {}, 0, 0
	for id, chips in value do
		count += 1
		if count > 80 or type(id) ~= "string" or not Games.spots[id] or type(chips) ~= "number" or not XEL.int(chips, 1, 10000000) then
			return nil
		end
		out[id] = chips
		total += chips
	end
	return out, total
end

function R.act(t, player, what: string, a: any, b: any)
	local cid = player.citizenid
	if what == "go" then
		if Tables.isCroupier(t, player) and t.phase == "open" and next(t.stakes) ~= nil then
			t.hurry = true
		end
		return
	elseif what == "ready" then
		local bet = t.bets[cid]
		if bet and t.phase == "open" and t.stakes[cid] then
			bet.ready = not bet.ready
			Tables.show(t)
		end
		return
	elseif what ~= "bets" then
		return
	end
	-- All of one's bets at once: spot -> chips. `b` comes back, so that the page knows what was heard.
	local function heard()
		t.seqs = t.seqs or {}
		t.seqs[cid] = XEL.int(b, 0)
		Tables.show(t)
	end
	local function no(key: string, values)
		Tables.say(player, key, values)
		heard()
	end
	if t.phase ~= "open" then
		return no("betsClosed")
	end
	local spots, total = spots_of(a)
	if not spots then
		return no("badBet")
	end
	for _, chips in spots do
		if chips < t.rule.min then
			return no("underMin", { min = t.rule.min })
		end
	end
	if total > 0 then
		local all = { spots }
		for other, bet in t.bets do
			if other ~= cid then
				table.insert(all, bet.spots)
			end
		end
		if not Tables.may(t, player, total, Games.rouletteRisk(all)) or t.phase ~= "open" then
			return heard()
		end
	end
	local name = player.fullname
	Tables.stake(t, cid, total, function(ok)
		heard()
		if not ok then
			return
		end
		local bet = t.bets[cid]
		if total == 0 then
			t.bets[cid] = nil
		elseif bet then
			bet.spots, bet.ready, bet.total = spots, false, total
		else
			t.bets[cid] = { name = name, tone = tone(t), spots = spots, total = total, ready = false }
		end
		if next(t.bets) == nil then
			t.till = nil
		elseif t.till == nil and t.phase == "open" then
			t.till = now() + if t.croupier then Config.company.patience else t.rule.seconds
		end
		-- They left while it was on its way.
		if total > 0 and t.phase == "open" and not XEL.getPlayerByCitizenId(cid) then
			R.left(t, cid)
		end
	end)
end

function R.left(t, cid: string)
	if t.phase == "open" and (t.stakes[cid] or t.staking[cid]) then
		Tables.stake(t, cid, 0, function()
			t.bets[cid] = nil
			if next(t.bets) == nil then
				t.till = nil
			end
		end)
	end
end

local function spin(t)
	t.phase, t.till, t.hurry = "close", nil, nil
	Tables.show(t)
	Tables.settled(t)
	if next(t.stakes) == nil then
		return R.open(t)
	end
	local number = math.random(0, 36)
	local back, bet = {}, 0
	for cid, had in t.stakes do
		back[cid] = Games.rouletteBack(t.bets[cid].spots, number)
		bet += had
	end
	t.back = back
	Tables.payOut(t, back)
	XEL.thread(House.share, t, bet, 1 - Games.rouletteReturn)
	t.number, t.phase, t.till = number, "spin", now() + t.rule.spin
	Tables.show(t)
end

function R.tick(t)
	local late = t.till and now() >= t.till
	if t.phase == "open" then
		if next(t.stakes) == nil then
			return
		end
		local ready = t.croupier == nil
		for _, bet in t.bets do
			ready = ready and bet.ready
		end
		if late or ready or t.hurry then
			Tables.step(t, spin)
		end
	elseif t.phase == "spin" and late then
		table.insert(t.last, 1, t.number)
		t.last[15] = nil
		t.won = t.back
		t.phase, t.till = "paid", now() + t.rule.pause
		Tables.deliver(t.back)
		Tables.show(t)
	elseif t.phase == "paid" and late then
		R.open(t)
		Tables.show(t)
	end
end

local function percent(part: number): string
	return (string.format("%.2f %%", part * 100):gsub("%.?0+ %%", " %%"))
end
Casino.percent = percent

function R.setup(t)
	return { min = t.rule.min, max = t.rule.max, chips = t.rule.chips, spin = t.rule.spin, seconds = t.rule.seconds }
end

function R.odds(_, rows, page)
	local out = { { page.edge, percent(1 - Games.rouletteReturn), true } }
	for _, r in { { "even", 18, 1 }, { "dozen", 12, 2 }, { "six", 6, 5 }, { "four", 4, 8 }, { "three", 3, 11 }, { "two", 2, 17 }, { "one", 1, 35 } } do
		table.insert(out, { rows[r[1]] or r[1], `{r[3]} : 1`, false, percent(r[2] / 37) })
	end
	return out
end
