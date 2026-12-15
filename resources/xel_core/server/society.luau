-- Shared accounts: a company's, a gang's, the city's. Made on first use; all of
-- them are in memory from the start, so their calls never wait.

local Society = {}
Core.society = Society

local balances = {} -- name -> whole amount

function Society.load(): boolean
	local rows = Core.db.all("SELECT name, balance FROM xel_societies")
	if not rows then
		return false
	end
	for _, row in rows do
		balances[row.name] = tonumber(row.balance)
	end
	return true
end

local function name_ok(name: any): boolean
	return type(name) == "string" and #name <= 40 and name:match("^[%w_-]+$") ~= nil
end

local function put(name: string, delta: number, reason: any, source: string)
	local balance = (balances[name] or 0) + delta
	balances[name] = balance
	Core.db.atomic(function()
		Core.db.touch("society:" .. name, function()
			return "INSERT INTO xel_societies(name, balance) VALUES(?, ?) ON CONFLICT(name) DO UPDATE SET balance = excluded.balance",
				{ name, balance }
		end)
		Core.money.journal("society:" .. name, "society", delta, balance, Core.cleanText(reason, 1, 100) or "unspecified", source)
	end)
end

local function check(name: any, delta: number)
	if not name_ok(name) then
		return nil, "unknown_society"
	end
	local balance = (balances[name] or 0) + delta
	if balance < 0 then
		return nil, "not_enough_money"
	end
	if balance > Config.money.max then
		return nil, "account_full"
	end
	return true
end

function Society.balance(name: any)
	if not name_ok(name) then
		return nil, "unknown_society"
	end
	return balances[name] or 0
end

function Society.change(name: any, amount: any, sign: number, reason: any, source: string)
	local n = Core.amount(amount)
	if not n then
		return nil, "invalid_amount"
	end
	local ok, why = check(name, n * sign)
	if not ok then
		return nil, why
	end
	put(name, n * sign, reason, source)
	return true
end

-- Between a character and the account. into_society true: they pay in.
function Society.exchange(name: any, c, account: any, amount: any, into_society: boolean, reason: any, source: string)
	local n = Core.amount(amount)
	if not n then
		return nil, "invalid_amount"
	end
	local sign = into_society and 1 or -1
	local ok, why = check(name, n * sign)
	if ok then
		ok, why = Core.money.check(c, account, -n * sign)
	end
	if not ok then
		return nil, why
	end
	Core.db.atomic(function()
		put(name, n * sign, `{Core.cleanText(reason, 1, 60) or "transfer"} ({c.fullname})`, source)
		Core.money.put(c, account, -n * sign, Core.cleanText(reason, 1, 100) or "company account", source)
	end)
	return true
end
