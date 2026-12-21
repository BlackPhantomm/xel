-- XEL framework (https://github.com/xel-framework/xel). Copyright (c) the XEL authors. LGPL-3.0-or-later: see LICENSE.
-- Blackjack, up to five seats against the house. Cards are dealt here and shown as they fall; the
-- dealer's second one is sent to nobody before it is turned.

local say = Casino.say
local B = { croupier = true }
Kinds.casino_blackjack = B

local DEAL = 0.28 -- seconds between two cards

-- phase: open, deal, turn, dealer, paid
function B.open(t)
	t.rule = Tables.rule(t.place, Config.blackjack)
	t.rule.seats = math.clamp(t.rule.seats, 1, 5)
	t.seats = t.seats or {}
	for i, seat in t.seats do
		if seat.gone then
			t.seats[i] = nil
		else
			seat.hands, seat.ready, seat.won, seat.results = nil, false, nil, nil
			seat.before = seat.bet > 0 and seat.bet or seat.before
			seat.bet = 0
		end
	end
	t.phase, t.till, t.dealer, t.turn, t.shown, t.hurry = "open", nil, nil, nil, nil, nil
	t.step = (t.step or 0) + 1
	t.shoe = t.shoe or {}
	House.calm(t)
end

function B.idle(t): boolean
	return t.phase == "open"
end

local function seat_of(t, cid: string)
	for i, seat in t.seats do
		if seat.cid == cid then
			return i, seat
		end
	end
	return nil
end

local function draw(t): number
	if #t.shoe == 0 then
		t.shoe = Games.shoe(t.rule.decks)
	end
	return table.remove(t.shoe)
end

function B.view(t, player)
	local seats = {}
	local mine = seat_of(t, player.citizenid)
	for i = 1, t.rule.seats do
		local seat = t.seats[i]
		if seat then
			local hands = {}
			for k, hand in seat.hands or {} do
				local sum, soft = Games.total(hand.cards)
				hands[k] = { cards = hand.cards, bet = hand.bet, sum = sum, soft = soft and sum < 21 and not hand.done, blackjack = Games.blackjack(hand), result = seat.results and seat.results[k], doubled = hand.doubled }
			end
			seats[i] = { name = seat.name, bet = seat.bet, before = seat.before, ready = seat.ready, hands = hands, won = seat.won, gone = seat.gone, me = i == mine }
		else
			seats[i] = false
		end
	end
	local cards = {}
	for i, card in t.dealer or {} do
		cards[i] = (i ~= 2 or t.shown) and card or 0
	end
	local moves = nil
	if t.turn and t.turn.seat == mine and not t.working then
		local seat = t.seats[mine]
		moves = Games.moves(seat.hands[t.turn.hand], seat.hands, t.rule)
	end
	return {
		phase = t.phase,
		step = t.step,
		left = t.till and math.max(0, math.floor((t.till - now()) * 1000)) or nil,
		whole = t.whole,
		seats = seats,
		seat = mine,
		dealer = cards,
		dealerSum = t.dealer and (t.shown and (Games.total(t.dealer)) or (Games.total({ t.dealer[1] }))) or nil,
		turn = t.turn,
		moves = moves,
		shoe = #t.shoe / (t.rule.decks * 52),
	}
end

local function clock(t, seconds: number?)
	t.till = seconds and now() + seconds or nil
	t.whole = seconds and seconds * 1000 or nil
end

-- The next hand that can still be played, or the dealer.
local function next_hand(t)
	t.step += 1
	for i = 1, t.rule.seats do
		local seat = t.seats[i]
		for k, hand in seat and seat.hands or {} do
			if not hand.done and seat.gone then
				hand.done = true
			elseif not hand.done then
				t.phase, t.turn = "turn", { seat = i, hand = k }
				clock(t, t.rule.turn)
				return Tables.show(t)
			end
		end
	end
	t.turn = nil
	t.phase = "dealer"
	clock(t, nil)
	Tables.show(t)
end

local function finish(t)
	local back, results, bet = {}, {}, 0
	for i, seat in t.seats do
		if seat.hands then
			local sum = 0
			results[i] = {}
			for k, hand in seat.hands do
				local n, how = Games.handBack(hand, t.dealer, t.rule)
				sum += n
				results[i][k] = how
			end
			bet += seat.first
			back[seat.cid] = sum
		end
	end
	Tables.payOut(t, back)
	XEL.thread(House.share, t, bet, math.max(0, Games.blackjackEdge(t.rule)) / 100)
	for i, seat in t.seats do
		if seat.hands then
			seat.results, seat.won = results[i], back[seat.cid]
		end
	end
	t.phase = "paid"
	clock(t, t.rule.pause)
	Tables.deliver(back)
	Tables.show(t)
end

local function deal(t)
	t.phase, t.hurry = "deal", nil
	clock(t, nil)
	Tables.show(t)
	Tables.settled(t)
	if next(t.stakes) == nil then
		return B.open(t)
	end
	if #t.shoe < math.max(t.rule.decks * 52 * t.rule.reshuffle, 22) then
		t.shoe = Games.shoe(t.rule.decks)
	end
	t.dealer, t.shown = {}, false
	local count = 0
	for i = 1, t.rule.seats do
		local seat = t.seats[i]
		if seat and t.stakes[seat.cid] then
			seat.first = t.stakes[seat.cid]
			seat.hands = { { cards = {}, bet = seat.first } }
			count += 1
		end
	end
	for _ = 1, 2 do
		for i = 1, t.rule.seats do
			local seat = t.seats[i]
			if seat and seat.hands then
				table.insert(seat.hands[1].cards, draw(t))
			end
		end
		table.insert(t.dealer, draw(t))
	end
	for _, seat in t.seats do
		if seat.hands and (Games.total(seat.hands[1].cards)) == 21 then
			seat.hands[1].done = true
		end
	end
	-- The page shows them one after the other.
	Tables.show(t)
	XEL.wait((DEAL * (count + 1) * 2 + 0.5) * 1000)
	if (Games.total(t.dealer)) == 21 then
		t.shown = true
		t.phase = "dealer"
		Tables.show(t)
		XEL.wait(1200)
		return finish(t)
	end
	next_hand(t)
end

-- The dealer's cards, one at a time; with a croupier, when they say so.
local function dealer(t)
	local function pause()
		local till = now() + if t.croupier then 8 else 0.8
		t.hurry = nil
		repeat
			XEL.wait(100)
		until now() >= till or t.hurry or not t.croupier and now() >= till
		t.hurry = nil
	end
	local live = false
	for _, seat in t.seats do
		for _, hand in seat.hands or {} do
			live = live or (Games.total(hand.cards)) <= 21 and not Games.blackjack(hand)
		end
	end
	pause()
	t.shown = true
	Tables.show(t)
	while live and Games.dealerHits(t.dealer, t.rule) do
		pause()
		table.insert(t.dealer, draw(t))
		Tables.show(t)
	end
	XEL.wait(900)
	finish(t)
end

-- Waits. A move of the hand whose turn it is. More chips first where it needs them.
local function play(t, move: string)
	local turn = t.turn
	local seat = t.seats[turn.seat]
	local hand = seat.hands[turn.hand]
	if move == "double" or move == "split" then
		local ok, why = Casino.take(seat.cid, t.key, hand.bet)
		if not ok then
			local player = XEL.getPlayerByCitizenId(seat.cid)
			if player then
				Tables.say(player, why or "failed")
			end
			clock(t, math.max(t.till - now(), 5))
			return Tables.show(t)
		end
		t.stakes[seat.cid] += hand.bet
	end
	Games.play(seat, turn.hand, move, function()
		return draw(t)
	end)
	if not hand.done then
		t.step += 1
		clock(t, t.rule.turn)
		return Tables.show(t)
	end
	Tables.show(t)
	if move ~= "stand" then
		XEL.wait(700) -- the card is seen before the next hand's turn
	end
	next_hand(t)
end

function B.act(t, player, what: string, a: any, b: any)
	local cid = player.citizenid
	local i, seat = seat_of(t, cid)
	if what == "go" then
		if Tables.isCroupier(t, player) and (t.phase == "dealer" or t.phase == "open" and next(t.stakes) ~= nil) then
			t.hurry = true
		end
	elseif what == "sit" then
		local n = XEL.int(a, 1, t.rule.seats)
		if not n or type(a) ~= "number" then
			return
		elseif Tables.isCroupier(t, player) then
			return Tables.say(player, "croupierNoBet")
		elseif seat then
			if t.phase ~= "open" or t.stakes[cid] or t.staking[cid] or t.seats[n] then
				return
			end
			t.seats[i] = nil
		elseif t.seats[n] then
			return Tables.say(player, "seatTaken")
		end
		t.seats[n] = { cid = cid, name = player.fullname, bet = 0, ready = false }
		Tables.show(t)
	elseif not seat then
		return
	elseif what == "up" then
		if seat.hands and t.phase ~= "paid" then
			return
		end
		B.left(t, cid)
		Tables.show(t)
	elseif what == "bet" then
		t.seqs = t.seqs or {}
		if t.phase ~= "open" then
			return Tables.say(player, "betsClosed")
		end
		local n = type(a) == "number" and XEL.int(a, 0, 10000000)
		if not n then
			return Tables.say(player, "badBet")
		elseif n > 0 and n < t.rule.min then
			return Tables.say(player, "underMin", { min = t.rule.min })
		end
		-- Twice for a double, and half as much again: what one hand can win.
		local risk = n * 2
		for other, had in t.stakes do
			if other ~= cid then
				risk += had * 2
			end
		end
		if n > 0 and not Tables.may(t, player, n, risk) or t.phase ~= "open" then
			return Tables.show(t)
		end
		Tables.stake(t, cid, n, function(ok)
			if ok then
				seat.bet, seat.ready = n, false
				if next(t.stakes) == nil then
					clock(t, nil)
				elseif t.till == nil and t.phase == "open" then
					clock(t, if t.croupier then Config.company.patience else t.rule.seconds)
				end
				if n > 0 and (t.seats[i] ~= seat or seat.gone) then
					Tables.stake(t, cid, 0, function() end)
				end
			end
		end)
	elseif what == "ready" then
		if t.phase == "open" and t.stakes[cid] then
			seat.ready = not seat.ready
			Tables.show(t)
		end
	elseif what == "hit" or what == "stand" or what == "double" or what == "split" then
		-- `a`: the step they saw. A second press, or one that comes late, is for a hand that is over.
		if t.phase ~= "turn" or t.working or a ~= t.step or t.turn.seat ~= i then
			return
		end
		local hand = seat.hands[t.turn.hand]
		if not Games.moves(hand, seat.hands, t.rule)[what] then
			return
		end
		if what == "double" or what == "split" then
			if hand.bet > player:itemCount(Config.chip) then
				return Tables.say(player, "noChips")
			end
			local risk = hand.bet * 2
			for _, had in t.stakes do
				risk += had * 2
			end
			local step = t.step
			if not House.can(t, risk) then
				return Tables.say(player, "houseShort")
			elseif t.step ~= step or t.working or t.phase ~= "turn" then
				return
			end
		end
		Tables.step(t, play, what)
	end
end

function B.came(t, player)
	local _, seat = seat_of(t, player.citizenid)
	if seat then
		seat.gone = nil
	end
end

-- Before the cards their bet comes back and the seat is free. After, their hand stands.
function B.left(t, cid: string)
	local i, seat = seat_of(t, cid)
	if not seat then
		return
	elseif t.phase == "open" or not seat.hands and t.phase ~= "deal" then
		t.seats[i] = nil
		if t.stakes[cid] or t.staking[cid] then
			Tables.stake(t, cid, 0, function()
				if next(t.stakes) == nil and t.phase == "open" then
					clock(t, nil)
				end
			end)
		end
	else
		seat.gone = true
	end
end

function B.tick(t)
	local late = t.till and now() >= t.till
	if t.phase == "open" then
		if next(t.stakes) == nil then
			return
		end
		local ready = t.croupier == nil
		for _, seat in t.seats do
			ready = ready and (seat.ready or seat.bet == 0)
		end
		if late or ready or t.hurry then
			Tables.step(t, deal)
		end
	elseif t.phase == "turn" and (late or t.seats[t.turn.seat].gone) then
		Tables.step(t, play, "stand")
	elseif t.phase == "dealer" then
		Tables.step(t, dealer)
	elseif t.phase == "paid" and late then
		B.open(t)
		Tables.show(t)
	end
end

function B.setup(t)
	local r = t.rule
	return { min = r.min, max = r.max, chips = r.chips, pays = `{r.pays[1]} : {r.pays[2]}`, soft17 = r.hitSoft17 == true, deal = DEAL * 1000 }
end

function B.odds(t, rows, page)
	local r = t.rule
	return {
		{ page.edgeBest, `~ {string.format("%.1f", math.max(0, Games.blackjackEdge(r)))} %`, true },
		{ rows.blackjack, `{r.pays[1]} : {r.pays[2]}` },
		{ rows.dealer, r.hitSoft17 and rows.soft17 or rows.all17 },
		{ rows.decks, tostring(r.decks) },
		{ rows.split, tostring(r.hands) },
		{ rows.double, r.doubleAfterSplit and rows.yes or rows.no },
	}
end
