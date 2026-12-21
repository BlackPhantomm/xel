-- XEL framework (https://github.com/xel-framework/xel). Copyright (c) the XEL authors. LGPL-3.0-or-later: see LICENSE.
-- The cage: chips for money and back, and what is kept for someone. Also where a casino without an
-- owner is sold.

local say = Casino.say
local C = { always = true }
Kinds.casino_cage = C
local cage, company = Config.cage, Config.company

function C.open(t)
	t.phase, t.rule = "open", {}
end
function C.idle(): boolean
	return true
end

local function for_sale(t): string?
	local job = House.job(t.place)
	local price = company.price and (XEL.int(company.price, 0) or 0)
	return job and price and not House.owned(t.place) and job == company.job and job or nil
end

function C.view(t, player)
	local money = {}
	for _, account in cage.buyWith do
		money[account] = player:getMoney(account)
	end
	local job = for_sale(t)
	return {
		phase = "open",
		money = money,
		sale = job and { company = XEL.shared.jobs[job].label, price = XEL.money(company.price), can = player:getMoney("bank") >= company.price } or nil,
	}
end

local busy = {} -- citizen id -> true

local function buy(player, n: number, account: string)
	-- The core takes ten thousand of one thing at a time.
	local cart = {}
	local left = n
	while left > 0 do
		local count = math.min(left, 10000)
		table.insert(cart, { name = Config.chip, count = count, price = 1 })
		left -= count
	end
	local total, why = player:buy(cart, account, say("reasonBuy"))
	if total then
		return Tables.say(player, "bought", { count = Casino.count(n) }, true)
	end
	Tables.say(player, why == "not_enough_money" and "noMoney" or why == "timeout" and "unsure" or "failed")
end

local function cash_in(player, n: number, account: string)
	local ok, why = Casino.cashIn(player.citizenid, n, account)
	if ok then
		return Tables.say(player, "cashed", { amount = XEL.money(n) }, true)
	end
	Tables.say(player, why or "failed")
end

local function acquire(t, player)
	-- One buyer at a time: the second finds it owned.
	Casino.alone("sale", function()
		local job = House.job(t.place)
		if job then
			House.look(job)
		end
		if not for_sale(t) or not player.source then
			return Tables.say(player, "notForSale")
		end
		local label = XEL.shared.jobs[job].label
		local ok, why = player:removeMoney("bank", company.price, say("reasonCompany", { company = label }))
		if not ok then
			return Tables.say(player, why == "timeout" and "unsure" or "noMoney")
		end
		local top = nil
		for _, grade in XEL.shared.jobs[job].grades do
			top = grade.isBoss and grade.level or top
		end
		local hired = top and player:setJob(job, top)
		if not hired then
			if not player:addMoney("bank", company.price, say("reasonRefund", { company = label })) then
				print(`[casino] owed: {company.price} to {player.fullname} {player.citizenid}: the company wasn't given`)
			end
			return Tables.say(player, "failed")
		end
		House.look(job)
		print(`[casino] {player.fullname} {player.citizenid} bought {label}`)
		Tables.say(player, "ownerNow", { company = label }, true)
	end)
end

function C.act(t, player, what: string, a: any, b: any)
	local cid = player.citizenid
	if busy[cid] then
		return
	end
	local job = nil
	if what == "buy" or what == "cash" then
		local n = type(a) == "number" and XEL.int(a, 1)
		if not n or type(b) ~= "string" or not table.find(what == "buy" and cage.buyWith or cage.cashInto, b) then
			return Tables.say(player, "badBet")
		elseif n > cage.most then
			return Tables.say(player, "tooMuch", { max = Casino.count(cage.most) })
		elseif what == "buy" and player:getMoney(b) < n then
			return Tables.say(player, "noMoney")
		elseif what == "cash" and player:itemCount(Config.chip) < n then
			return Tables.say(player, "noChips")
		end
		job = function()
			(what == "buy" and buy or cash_in)(player, n, b)
		end
	elseif what == "take" then
		job = function() Casino.deliver(cid) end
	elseif what == "own" then
		job = function() acquire(t, player) end
	else
		return
	end
	busy[cid] = true
	local ok, problem = pcall(job)
	busy[cid] = nil
	Tables.show(t)
	if not ok then
		error(problem, 0)
	end
end
function C.left() end
function C.tick() end

function C.setup()
	return { buyWith = cage.buyWith, cashInto = cage.cashInto, most = cage.most, chips = { 5, 25, 100, 500, 1000, 5000 } }
end
function C.odds()
	return {}
end
