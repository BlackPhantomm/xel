-- Money. Whole numbers only. Every movement is checked first, applied in memory in
-- one go, and written with a line in the journal that says who, how much and why.

local Money = {}
Core.money = Money

local ACCOUNTS = { cash = true, bank = true, dirty = true }
Money.accounts = { "cash", "bank", "dirty" }

local function reason_text(reason: any): string
	return Core.cleanText(reason, 1, 100) or "unspecified"
end

local function journal(holder: string, account: string, delta: number, balance: number, reason: string, source: string)
	Core.db.append(
		"INSERT OR IGNORE INTO xel_transactions(id, holder, account, delta, balance, reason, source, at) VALUES(?, ?, ?, ?, ?, ?, ?, ?)",
		{ Core.uniqueId(), holder, account, delta, balance, reason, source, os.time() }
	)
end
Money.journal = journal

-- Nothing here fails: the callers have checked.
local function put(c, account: string, delta: number, reason: string, source: string)
	local balance = c.money[account] + delta
	c.money[account] = balance
	Core.db.touch(`money:{c.citizenid}:{account}`, function()
		return "INSERT INTO xel_accounts(citizenid, account, balance) VALUES(?, ?, ?) ON CONFLICT(citizenid, account) DO UPDATE SET balance = excluded.balance",
			{ c.citizenid, account, c.money[account] }
	end)
	journal(c.citizenid, account, delta, balance, reason, source)
	Core.characters.update(c, "money")
	if c.source then
		emit("xel:moneyChanged", c.source, account, balance, delta, reason)
	end
end
Money.put = put

-- Whether `delta` fits in the account: true, or nil and why not.
function Money.check(c, account: any, delta: number)
	if type(account) ~= "string" or not ACCOUNTS[account] then
		return nil, "unknown_account"
	end
	local balance = c.money[account] + delta
	if balance < 0 then
		return nil, "not_enough_money"
	end
	if balance > Config.money.max then
		return nil, "account_full"
	end
	return true
end

function Money.add(c, account, amount, reason, source: string)
	local n = Core.amount(amount)
	if not n then
		return nil, "invalid_amount"
	end
	local ok, why = Money.check(c, account, n)
	if not ok then
		return nil, why
	end
	put(c, account, n, reason_text(reason), source)
	return true
end

function Money.remove(c, account, amount, reason, source: string)
	local n = Core.amount(amount)
	if not n then
		return nil, "invalid_amount"
	end
	local ok, why = Money.check(c, account, -n)
	if not ok then
		return nil, why
	end
	put(c, account, -n, reason_text(reason), source)
	return true
end

function Money.set(c, account, amount, reason, source: string)
	local n = type(amount) == "number" and XEL.int(amount, 0, Config.money.max)
	if not n then
		return nil, "invalid_amount"
	end
	if type(account) ~= "string" or not ACCOUNTS[account] then
		return nil, "unknown_account"
	end
	if n ~= c.money[account] then
		put(c, account, n - c.money[account], reason_text(reason), source)
	end
	return true
end

-- Both sides, or neither.
function Money.transfer(from, to, account, amount, reason, source: string)
	local n = Core.amount(amount)
	if not n then
		return nil, "invalid_amount"
	end
	if from == to then
		return nil, "same_person"
	end
	local ok, why = Money.check(from, account, -n)
	if ok then
		ok, why = Money.check(to, account, n)
	end
	if not ok then
		return nil, why
	end
	local text = reason_text(reason)
	put(from, account, -n, text, source)
	put(to, account, n, text, source)
	return true
end

function Money.move(c, from, to, amount, reason, source: string)
	local n = Core.amount(amount)
	if not n then
		return nil, "invalid_amount"
	end
	if from == to then
		return nil, "unknown_account"
	end
	local ok, why = Money.check(c, from, -n)
	if ok then
		ok, why = Money.check(c, to, n)
	end
	if not ok then
		return nil, why
	end
	local text = reason_text(reason)
	put(c, from, -n, text, source)
	put(c, to, n, text, source)
	return true
end

function Money.history(holder: string, account: any, limit: any)
	local most = XEL.int(limit or 20, 1, 200) or 20
	if account ~= nil and not ACCOUNTS[account] then
		return nil, "unknown_account"
	end
	if account then
		return Core.db.all(
			"SELECT account, delta, balance, reason, at FROM xel_transactions WHERE holder = ? AND account = ? ORDER BY at DESC, rowid DESC LIMIT ?",
			{ holder, account, most }
		)
	end
	return Core.db.all(
		"SELECT account, delta, balance, reason, at FROM xel_transactions WHERE holder = ? ORDER BY at DESC, rowid DESC LIMIT ?",
		{ holder, most }
	)
end

-- Old journal lines go, once at start and once a day.
function Money.prune()
	if Config.money.keepDays > 0 then
		Core.db.append("DELETE FROM xel_transactions WHERE at < ?", { os.time() - Config.money.keepDays * 86400 })
	end
end
