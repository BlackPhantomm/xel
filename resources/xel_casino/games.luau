-- XEL framework (https://github.com/xel-framework/xel). Copyright (c) the XEL authors. LGPL-3.0-or-later: see LICENSE.
-- The rules of the games and nothing else: no player, no money, no platform. The tests play
-- thousands of rounds with this very file.

Games = {}

---------------------------------------------------------------------------
-- Roulette: one zero
---------------------------------------------------------------------------

-- What one can bet on. id -> {numbers, pays}: `pays` to one. The page has the same names.
--   n17: 17   h17: 17 and 20   v17: 17 and 18   c17: 17, 18, 20, 21   t16: 16 to 18   x16: 16 to 21
--   z2: 0 and 2   z12: 0, 1, 2   z123: 0 to 3   d1: the first dozen   k1: the column of 1
Games.spots = {}
local spots = Games.spots
local RED = {}
for _, n in { 1, 3, 5, 7, 9, 12, 14, 16, 18, 19, 21, 23, 25, 27, 30, 32, 34, 36 } do
	RED[n] = true
end
Games.red = RED
do
	local function spot(id: string, pays: number, ...)
		spots[id] = { pays = pays, numbers = { ... } }
	end
	local function where(id: string, pays: number, check)
		local list = {}
		for n = 1, 36 do
			if check(n) then
				table.insert(list, n)
			end
		end
		spots[id] = { pays = pays, numbers = list }
	end
	for n = 0, 36 do
		spot("n" .. n, 35, n)
	end
	for n = 1, 36 do
		local across, along = n % 3 ~= 0, n <= 33
		if along then
			spot("h" .. n, 17, n, n + 3)
		end
		if across then
			spot("v" .. n, 17, n, n + 1)
		end
		if across and along then
			spot("c" .. n, 8, n, n + 1, n + 3, n + 4)
		end
		if n % 3 == 1 then
			spot("t" .. n, 11, n, n + 1, n + 2)
			if along then
				spot("x" .. n, 5, n, n + 1, n + 2, n + 3, n + 4, n + 5)
			end
		end
	end
	for n = 1, 3 do
		spot("z" .. n, 17, 0, n)
		where("d" .. n, 2, function(k) return math.ceil(k / 12) == n end)
		where("k" .. n, 2, function(k) return (k - 1) % 3 + 1 == n end)
	end
	spot("z12", 11, 0, 1, 2)
	spot("z23", 11, 0, 2, 3)
	spot("z123", 8, 0, 1, 2, 3)
	where("red", 1, function(k) return RED[k] == true end)
	where("black", 1, function(k) return not RED[k] end)
	where("even", 1, function(k) return k % 2 == 0 end)
	where("odd", 1, function(k) return k % 2 == 1 end)
	where("low", 1, function(k) return k <= 18 end)
	where("high", 1, function(k) return k > 18 end)
	for _, s in spots do
		s.has = {}
		for _, n in s.numbers do
			s.has[n] = true
		end
	end
end
Games.rouletteReturn = 36 / 37

-- What comes back for `bets` (spot -> chips) on this number, the winning bets themselves included.
function Games.rouletteBack(bets, number: number): number
	local back = 0
	for id, chips in bets do
		if spots[id].has[number] then
			back += chips * (spots[id].pays + 1)
		end
	end
	return back
end

-- The most the house can lose on all these bets together, over the 37 numbers.
function Games.rouletteRisk(all): number
	local most = 0
	for number = 0, 36 do
		local lost = 0
		for _, bets in all do
			lost += Games.rouletteBack(bets, number)
			for _, chips in bets do
				lost -= chips
			end
		end
		most = math.max(most, lost)
	end
	return most
end

---------------------------------------------------------------------------
-- Blackjack
---------------------------------------------------------------------------

-- A card is a number from 1 to 52: its rank is (card - 1) % 13 + 1, ace first; its suit the rest.
local function rank(card: number): number
	return (card - 1) % 13 + 1
end
Games.rank = rank

-- The best total of some cards, and whether an ace counts for 11 in it.
function Games.total(cards): (number, boolean)
	local sum, ace = 0, false
	for _, card in cards do
		local r = rank(card)
		sum += math.min(r, 10)
		ace = ace or r == 1
	end
	if ace and sum <= 11 then
		return sum + 10, true
	end
	return sum, false
end
local total = Games.total

function Games.shoe(decks: number, random)
	random = random or math.random
	local cards = {}
	for _ = 1, decks do
		for card = 1, 52 do
			table.insert(cards, card)
		end
	end
	for i = #cards, 2, -1 do
		local j = random(i)
		cards[i], cards[j] = cards[j], cards[i]
	end
	return cards
end

-- A hand: {cards, bet, split?, doubled?, done?}.
function Games.blackjack(hand): boolean
	return #hand.cards == 2 and not hand.split and (total(hand.cards)) == 21
end

-- Which moves there are now. `hands`: all those of the seat.
function Games.moves(hand, hands, rule)
	if hand.done then
		return {}
	end
	local two = #hand.cards == 2
	return {
		hit = true,
		stand = true,
		double = two and (not hand.split or rule.doubleAfterSplit),
		split = two and #hands < rule.hands and rank(hand.cards[1]) ~= 1 and math.min(rank(hand.cards[1]), 10) == math.min(rank(hand.cards[2]), 10)
			or two and not hand.split and rank(hand.cards[1]) == 1 and rank(hand.cards[2]) == 1,
	}
end

-- Plays a move that `Games.moves` allows. `draw` gives the next card. The bet of a double or a
-- split has been taken already.
function Games.play(seat, at: number, move: string, draw)
	local hand = seat.hands[at]
	if move == "stand" then
		hand.done = true
	elseif move == "hit" then
		table.insert(hand.cards, draw())
	elseif move == "double" then
		hand.bet *= 2
		hand.doubled = true
		table.insert(hand.cards, draw())
		hand.done = true
	elseif move == "split" then
		local aces = rank(hand.cards[1]) == 1
		local other = { cards = { table.remove(hand.cards) }, bet = hand.bet, split = true }
		hand.split = true
		table.insert(hand.cards, draw())
		table.insert(other.cards, draw())
		table.insert(seat.hands, at + 1, other)
		-- One card on each ace, and no more.
		hand.done, other.done = aces or nil, aces or nil
		if (total(other.cards)) == 21 then
			other.done = true
		end
	end
	if (total(hand.cards)) >= 21 then
		hand.done = true
	end
end

-- Whether the dealer takes one more.
function Games.dealerHits(cards, rule): boolean
	local sum, soft = total(cards)
	return sum < 17 or (sum == 17 and soft and rule.hitSoft17)
end

-- What comes back for a hand, its bet included, and how it went.
function Games.handBack(hand, dealer, rule): (number, string)
	local mine, theirs = total(hand.cards), total(dealer)
	local bank21 = #dealer == 2 and theirs == 21
	if Games.blackjack(hand) then
		if bank21 then
			return hand.bet, "push"
		end
		return hand.bet + math.floor(hand.bet * rule.pays[1] / rule.pays[2]), "blackjack"
	elseif mine > 21 then
		return 0, "bust"
	elseif bank21 then
		return 0, "lose"
	elseif theirs > 21 or mine > theirs then
		return hand.bet * 2, "win"
	elseif mine == theirs then
		return hand.bet, "push"
	end
	return 0, "lose"
end

-- About what the house keeps from someone who plays every hand the best way, in percent of the
-- first bet. Measured over tens of millions of hands (tests/casino.test.mjs does it again, shorter).
function Games.blackjackEdge(rule): number
	local edge = if rule.decks <= 1 then 0.0 elseif rule.decks == 2 then 0.3 elseif rule.decks <= 5 then 0.38 else 0.42
	edge += (1.5 - rule.pays[1] / rule.pays[2]) * 4.53
	if rule.hitSoft17 then
		edge += 0.22
	end
	if not rule.doubleAfterSplit then
		edge += 0.15
	end
	return edge
end

---------------------------------------------------------------------------
-- The slot machine
---------------------------------------------------------------------------

-- What the line pays, times the bet, and which line of the table it was. The first that fits counts.
-- A line: {symbol, symbol, symbol, pays}, "any" for whatever comes.
function Games.slotPays(line, pays): (number, number)
	for i, p in pays do
		local fits = true
		for k = 1, 3 do
			if p[k] ~= "any" and p[k] ~= line[k] then
				fits = false
				break
			end
		end
		if fits then
			return p[4], i
		end
	end
	return 0, 0
end

-- Every way the reels can stop, counted: what comes back of a bet, how often something does, and how
-- often each line of the table comes.
function Games.slotOdds(reels, pays)
	local back, hits, each = 0, 0, {}
	local all = #reels[1] * #reels[2] * #reels[3]
	for _, a in reels[1] do
		for _, b in reels[2] do
			for _, c in reels[3] do
				local times, i = Games.slotPays({ a, b, c }, pays)
				if i > 0 then
					back += times
					hits += 1
					each[i] = (each[i] or 0) + 1
				end
			end
		end
	end
	for i = 1, #pays do
		each[i] = (each[i] or 0) / all
	end
	return { back = back / all, hits = hits / all, each = each }
end

---------------------------------------------------------------------------
-- The wheel of fortune
---------------------------------------------------------------------------

-- The number of the part it stops on. A part is as wide as it is likely: `share`, 1 unless it says.
function Games.wheelDraw(parts, random): number
	random = random or math.random
	local all = 0
	for _, part in parts do
		all += part.share or 1
	end
	local at = random() * all
	for i, part in parts do
		at -= part.share or 1
		if at < 0 then
			return i
		end
	end
	return #parts
end
