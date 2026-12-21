-- XEL framework (https://github.com/xel-framework/xel). Copyright (c) the XEL authors. LGPL-3.0-or-later: see LICENSE.
-- Put after config.luau and games.luau by casino.test.mjs: plays the games and compares what comes back
-- with what players are told.

local wrong = 0
local function check(what: string, got: number, stated: number, within: number)
	local ok = math.abs(got - stated) <= within
	print(string.format("%-40s %7.3f %% back, stated %7.3f %%%s", what, got * 100, stated * 100, ok and "" or "   WRONG"))
	wrong += ok and 0 or 1
end

-- Every bet of the roulette keeps 1/37: counted, not drawn.
for id, spot in Games.spots do
	local back = 0
	for number = 0, 36 do
		back += Games.rouletteBack({ [id] = 1 }, number)
	end
	assert(back == 36, `{id} pays back {back} out of 37`)
	assert(#spot.numbers * (spot.pays + 1) == 36, id)
end
do
	local bets = { red = 10, n17 = 5, c1 = 5, d2 = 10, z12 = 5 }
	local put, back = 0, 0
	for _ = 1, 4000000 do
		put += 35
		back += Games.rouletteBack(bets, math.random(0, 36))
	end
	check("roulette, 4,000,000 rounds", back / put, Games.rouletteReturn, 0.004)
end

do
	local slots = Config.slots
	local odds = Games.slotOdds(slots.reels, slots.pays)
	local back, n = 0, 8000000
	for _ = 1, n do
		local line = {}
		for i = 1, 3 do
			line[i] = slots.reels[i][math.random(#slots.reels[i])]
		end
		back += (Games.slotPays(line, slots.pays))
	end
	check("slots, 8,000,000 turns", back / n, odds.back, 0.01)
	assert(odds.back > 0.9 and odds.back < 1, "the slot machine as it comes")
end

do
	local parts, n, all = Config.wheel.parts, 2000000, 0
	local count = {}
	for i, part in parts do
		count[i] = 0
		all += part.share or 1
	end
	for _ = 1, n do
		count[Games.wheelDraw(parts)] += 1
	end
	for i, part in parts do
		local p = (part.share or 1) / all
		assert(math.abs(count[i] / n - p) < 0.002, `part {i} of the wheel: {count[i] / n} instead of {p}`)
	end
	print("wheel of fortune, 2,000,000 turns: every part as likely as it is wide")
end

-- Blackjack the way the books say, for a dealer who stands on 17 and doubles after a split.
local function best(hand, hands, up: number, rule): string
	local m = Games.moves(hand, hands, rule)
	local t, soft = Games.total(hand.cards)
	if m.split then
		local r = math.min(Games.rank(hand.cards[1]), 10)
		if r == 1 or r == 8 or r == 9 and up ~= 7 and up < 10 or (r == 7 or r == 2 or r == 3) and up <= 7 or r == 6 and up <= 6 or r == 4 and (up == 5 or up == 6) then
			return "split"
		end
	end
	if soft then
		if m.double and up <= 6 and (t <= 14 and up >= 5 or (t == 15 or t == 16) and up >= 4 or (t == 17 or t == 18) and up >= 3) then
			return "double"
		end
		return (t >= 19 or t == 18 and up <= 8) and "stand" or "hit"
	end
	if m.double and (t == 9 and up >= 3 and up <= 6 or t == 10 and up <= 9 or t == 11 and up <= 10) then
		return "double"
	end
	return (t >= 17 or t >= 13 and up <= 6 or t == 12 and up >= 4 and up <= 6) and "stand" or "hit"
end
do
	local rule, n = Config.blackjack, 4000000
	local shoe, net = {}, 0
	local function draw(): number
		return table.remove(shoe) :: number
	end
	for _ = 1, n do
		if #shoe < math.max(rule.decks * 52 * rule.reshuffle, 30) then
			shoe = Games.shoe(rule.decks)
		end
		local first, second = draw(), draw()
		local seat = { hands = { { cards = { first, second }, bet = 10 } } }
		local up, hole = draw(), draw()
		local dealer = { up, hole }
		if (Games.total(dealer)) ~= 21 and not Games.blackjack(seat.hands[1]) then
			local shown = Games.rank(up)
			shown = shown == 1 and 11 or math.min(shown, 10)
			local i, live = 1, false
			while seat.hands[i] do
				local hand = seat.hands[i]
				while not hand.done do
					Games.play(seat, i, best(hand, seat.hands, shown, rule), draw)
				end
				live = live or (Games.total(hand.cards)) <= 21
				i += 1
			end
			while live and Games.dealerHits(dealer, rule) do
				local card = draw()
				table.insert(dealer, card)
			end
		end
		for _, hand in seat.hands do
			net += (Games.handBack(hand, dealer, rule)) - hand.bet
		end
	end
	check("blackjack played well, 4,000,000 hands", 1 + net / n / 10, 1 - Games.blackjackEdge(rule) / 100, 0.002)
end
print(wrong == 0 and "all as stated" or "not as stated")
