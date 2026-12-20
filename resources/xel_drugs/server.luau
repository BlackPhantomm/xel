-- Phantom Drugs v1.1.1 server: inventory, cash, spots, effects,
-- overdose. Standalone, or XEL mode (items in XEL pockets,
-- dirty-money payouts) - see framework in config.luau.
-- Created by BlckPhantom
--
-- The server owns everything that matters: who carries what, cash
-- balances, toxicity, armor pool, spot list, prices rolled, and
-- every buy/sell/use check (distance, spot kind, on foot, stock,
-- rate limit). The client only shows prompts/menus/HUD and applies
-- health instructions, because health.set is client-only and the
-- server cannot read health or armour. Player keys are used only
-- to persist records and are never sent to clients or printed.

local cfg = Config or {}

----------------------------------------------------------------------
-- Framework: standalone or XEL
----------------------------------------------------------------------
-- xel.luau (the XEL SDK, LGPL, copied unedited) loads first and
-- is harmless with no xel_core running: it says hello, gets no
-- answer, XEL.isReady stays false, registrations queue. So one
-- download works both ways; framework in config picks the mode.
local function framework_mode()
    local m = string.lower(tostring(cfg.framework or "auto"))
    if m == "xel" or m == "standalone" then return m end
    return "auto"
end

local xel_decided = nil -- auto: true once core seen, else nil
local function xel_active()
    local m = framework_mode()
    if m == "standalone" then return false end
    if m == "xel" then return true end
    if xel_decided then return true end
    if XEL and XEL.isReady then xel_decided = true return true end
    if type(call) == "function" then
        local ok, ready = pcall(call, "xel_core", "isReady")
        if ok and ready == true then
            xel_decided = true
            return true
        end
    end
    return false
end

-- The XEL character for a player id, or nil (not loaded yet).
local function xplayer(id)
    if not xel_active() or not XEL then return nil end
    local ok, xp = pcall(XEL.getPlayer, id)
    if ok then return xp end
    return nil
end

-- XEL item name for a drug key (cocaine -> XEL's built-in coke).
local function item_name(key)
    local def = (cfg.drugs or {})[key] or {}
    return def.xel_item or key
end

local function buy_account()
    local a = string.lower(tostring(cfg.xel_buy_account or "cash"))
    if a == "bank" or a == "dirty" then return a end
    return "cash"
end

local function sell_account()
    local a = string.lower(tostring(cfg.xel_sell_account or "dirty"))
    if a == "bank" or a == "cash" then return a end
    return "dirty"
end

-- Run fn so XEL calls may wait. Standalone: run it straight.
local function threaded(fn)
    if xel_active() and XEL then
        XEL.thread(fn)
    else
        fn()
    end
end

-- Persisted: spots list, next_spot_id, players (key -> record
-- {inv={drug=n}, cash=n, tox=n, bought_day=n, bought=n}).
local spots = store.get("spots") or {}
local next_spot_id = store.get("next_spot_id") or 1
local records = store.get("players") or {}

-- Session-only state, keyed by player id.
local effects = {}       -- id -> list of {drug,label,ends,crash_ends,carry}
local armor = {}         -- id -> simulated armor pool
local offers = {}        -- id -> {spot_id, prices={drug=n}, expires}
local menu_ctx = {}      -- id -> {kind="buyer"|"dealer"|"inventory", spot_id}
local refusal_until = {} -- id -> now() when buyer deals again
local last_action = {}   -- id -> now() of last buy/sell/use
local last_dose = {}     -- id -> {drug=, at=}
local warned = {}        -- id -> true while above warn threshold
local drain_warned = {}  -- id -> true while above drain threshold
local overdosed = {}     -- id -> true once lethal instruction sent
local tox_carry = {}     -- id -> fractional drain carry
local in_vehicle = {}    -- id -> bool, for prompt suppression
local dirty_records = false
local action_busy = {}   -- id -> true while a buy/sell/use waits on XEL
local tick_count = 0

----------------------------------------------------------------------
-- Helpers
----------------------------------------------------------------------

local function epoch()
    if os and os.time then
        local ok, t = pcall(os.time)
        if ok and type(t) == "number" and t > 1000000000 then
            return math.floor(t)
        end
    end
    return nil
end

local function reply(id, text)
    if id == 0 then
        print("[phantomdrugs] " .. text)
    else
        notice(id, text)
    end
end

local function panel(id, title, lines)
    if id == 0 then
        print("[phantomdrugs] " .. title)
        for _, line in ipairs(lines) do
            print("[phantomdrugs] " .. line)
        end
    else
        net.emit(id, "phantomdrugs:panel", title, lines,
            cfg.panel_seconds or 25)
    end
end

local function xyz(pos)
    if type(pos) ~= "table" then return nil end
    local x = pos.x or pos[1]
    local y = pos.y or pos[2]
    local z = pos.z or pos[3] or 0
    if type(x) ~= "number" or type(y) ~= "number" then return nil end
    return x, y, z
end

local function dist2d(ax, ay, bx, by)
    local dx, dy = ax - bx, ay - by
    return math.sqrt(dx * dx + dy * dy)
end

local function save_spots()
    pcall(store.set, "spots", spots)
    pcall(store.set, "next_spot_id", next_spot_id)
end

local function save_records()
    dirty_records = false
    pcall(store.set, "players", records)
end

local function interaction_mode()
    local m = string.lower(tostring(cfg.interaction_mode or "both"))
    if m == "press_e" or m == "commands" then return m end
    return "both"
end

local function interact_key()
    local k = string.lower(tostring(cfg.interact_key or "e"))
    if k == "" then k = "e" end
    return k
end

local function press_e_notice(source)
    reply(source, "Press " .. string.upper(interact_key())
        .. " at a spot to buy or sell.")
end

-- Enabled drugs in config order: list of {key=, def=}.
local function drug_list()
    local out, seen = {}, {}
    for _, key in ipairs(cfg.drug_order or {}) do
        local def = (cfg.drugs or {})[key]
        if def and def.enabled ~= false and not seen[key] then
            seen[key] = true
            out[#out + 1] = { key = key, def = def }
        end
    end
    for key, def in pairs(cfg.drugs or {}) do
        if def.enabled ~= false and not seen[key] then
            out[#out + 1] = { key = key, def = def }
        end
    end
    return out
end

local function drug_def(key)
    if type(key) ~= "string" then return nil end
    local def = (cfg.drugs or {})[string.lower(key)]
    if not def or def.enabled == false then return nil end
    return def, string.lower(key)
end

local function record_for(id)
    local key
    if xel_active() then
        local xp = xplayer(id)
        if not xp then return nil end -- character not loaded yet
        key = "xel:" .. xp.citizenid
    else
        local p = player(id)
        if not p or not p.key then return nil end
        key = p.key
    end
    local rec = records[key]
    if not rec then
        rec = { inv = {}, cash = cfg.starting_cash or 100, tox = 0,
            bought_day = 0, bought = 0 }
        records[key] = rec
        save_records()
    end
    rec.inv = rec.inv or {}
    if type(rec.cash) ~= "number" then
        rec.cash = cfg.starting_cash or 100
    end
    if type(rec.tox) ~= "number" then rec.tox = 0 end
    return rec
end

local function carried_total(rec)
    local n = 0
    for _, count in pairs(rec.inv) do n = n + (tonumber(count) or 0) end
    return n
end

-- How many of a drug the player carries, either mode.
local function count_of(id, rec, key)
    if xel_active() then
        local xp = xplayer(id)
        if not xp then return 0 end
        return xp:itemCount(item_name(key))
    end
    return rec and (rec.inv[key] or 0) or 0
end

local function carried_total_of(id, rec)
    if not xel_active() then return carried_total(rec) end
    local n = 0
    for _, d in ipairs(drug_list()) do
        n = n + count_of(id, rec, d.key)
    end
    return n
end

-- Cash shown to the player: XEL buy account, or own balance.
local function cash_of(id, rec)
    if xel_active() then
        local xp = xplayer(id)
        if not xp then return 0 end
        return xp:getMoney(buy_account())
    end
    return rec and math.floor(rec.cash) or 0
end

-- Keep toxicity on the XEL character. Waits, so call threaded
-- or from XEL callbacks. Throttled by the tick for decay.
local function sync_tox(id, rec)
    if not xel_active() then return end
    local xp = xplayer(id)
    if xp and rec then
        xp:setMeta("phantomdrugs_toxicity",
            math.floor(rec.tox * 10) / 10)
    end
end

local function on_foot(id)
    local p = player(id)
    if not p then return false end
    return not (type(p.car) == "table" and p.car.object ~= nil)
end

local function nearest_spot(id, want_kind)
    local p = player(id)
    if not p then return nil end
    local x, y = xyz(p.pos)
    if not x then return nil end
    local best, best_d = nil, nil
    for _, st in ipairs(spots) do
        if not want_kind or st.kind == want_kind then
            local d = dist2d(x, y, st.x, st.y)
            if not best_d or d < best_d then
                best, best_d = st, d
            end
        end
    end
    return best, best_d
end

local function spot_by_id(spot_id)
    for _, st in ipairs(spots) do
        if st.id == spot_id then return st end
    end
    return nil
end

-- A spot the player may use right now: exists, right kind, in
-- range, on foot. Returns spot or nil + reason.
local function usable_spot(id, spot_id, want_kind)
    local st = spot_id and spot_by_id(spot_id)
        or nearest_spot(id, want_kind)
    if not st then
        return nil, "No " .. want_kind .. " spot set up here."
    end
    if st.kind ~= want_kind then
        return nil, "That spot is not a " .. want_kind .. "."
    end
    if not on_foot(id) then
        return nil, "Get out of the vehicle first."
    end
    local p = player(id)
    local x, y
    if p then x, y = xyz(p.pos) end
    if not x or dist2d(x, y, st.x, st.y) > (cfg.spot_range or 6) then
        return nil, "You are too far from " .. st.name .. "."
    end
    return st
end

local function rate_ok(id)
    local t = now()
    local gap = cfg.action_cooldown_seconds or 0.5
    if last_action[id] and t - last_action[id] < gap then
        return false
    end
    last_action[id] = t
    return true
end

-- One buy/sell/use at a time per player. XEL calls can wait
-- longer than the rate-limit gap; without this, two overlapping
-- deals could both pass the carry/stock/cash checks.
local function with_action_lock(id, fn)
    if action_busy[id] then
        reply(id, "One deal at a time - try again in a second.")
        return false
    end
    action_busy[id] = true
    local ok, result = pcall(fn)
    action_busy[id] = nil
    if not ok then
        print("[phantomdrugs] action error: " .. tostring(result))
        reply(id, "Something went wrong with that deal.")
        return false
    end
    return result
end

local function roll_price(def)
    local lo = math.floor(def.sell_min or 0)
    local hi = math.floor(def.sell_max or lo)
    if hi < lo then hi = lo end
    if hi == lo then return lo end
    return math.random(lo, hi)
end

local function effect_label(id)
    local list = effects[id]
    if not list or #list == 0 then return nil end
    local t = now()
    for i = #list, 1, -1 do
        local e = list[i]
        if t < e.ends then return e.label end
        if e.crash_ends and t < e.crash_ends then return "Crash" end
    end
    return nil
end

----------------------------------------------------------------------
-- State / menu pushes (own data only, never player keys)
----------------------------------------------------------------------

local function push_state(id)
    if id == 0 then return end
    local rec = record_for(id)
    if not rec then return end
    local inv, info = {}, {}
    for _, d in ipairs(drug_list()) do
        inv[d.key] = count_of(id, rec, d.key)
        info[#info + 1] = {
            key = d.key, label = d.def.label or d.key,
            buy_price = d.def.buy_price or 0,
            sell_min = d.def.sell_min or 0,
            sell_max = d.def.sell_max or 0,
        }
    end
    net.emit(id, "phantomdrugs:state", {
        cash = cash_of(id, rec),
        tox = math.floor(rec.tox * 10) / 10,
        armor = math.floor(armor[id] or 0),
        effect = effect_label(id),
        warn_at = cfg.toxicity_warn_at or 60,
        drain_at = cfg.toxicity_drain_at or 80,
        inventory = inv,
        drugs = info,
        in_vehicle = in_vehicle[id] == true,
        interaction_mode = interaction_mode(),
        interact_key = interact_key(),
        use_key = string.lower(tostring(cfg.use_key or "")),
        ui_style = cfg.ui_style or "phantom",
        spot_range = cfg.spot_range or 6,
        armor_poll_ms = cfg.armor_poll_ms or 250,
        max_health_fallback = cfg.max_health_fallback or 200,
        screen_effect_boost = cfg.screen_effect_boost or "",
        screen_effect_heat = cfg.screen_effect_heat or "",
        screen_filter_boost = cfg.screen_filter_boost or "",
        use_anim_dict = cfg.use_anim_dict or "",
        use_anim_clip = cfg.use_anim_clip or "",
    })
end

local function push_spots(id)
    if id == 0 then return end
    local list = {}
    for _, st in ipairs(spots) do
        list[#list + 1] = { id = st.id, name = st.name,
            kind = st.kind, x = st.x, y = st.y, z = st.z or 0 }
    end
    net.emit(id, "phantomdrugs:spots", list)
end

local function push_all_spots()
    for _, p in ipairs(players() or {}) do push_spots(p.id) end
end

local function push_markers(id)
    if cfg.show_spot_markers ~= true then return end
    local p = player(id)
    local x, y
    if p then x, y = xyz(p.pos) end
    local list = {}
    for _, st in ipairs(spots) do
        local d = x and dist2d(x, y, st.x, st.y) or 0
        list[#list + 1] = { x = st.x, y = st.y, z = st.z or 0,
            label = string.sub(st.name, 1, 32), kind = "place", d = d }
    end
    table.sort(list, function(a, b) return a.d < b.d end)
    while #list > 20 do table.remove(list) end
    for _, m in ipairs(list) do m.d = nil end
    net.emit(id, "phantomdrugs:markers", list)
end

local function push_all_markers()
    if cfg.show_spot_markers ~= true then return end
    for _, p in ipairs(players() or {}) do push_markers(p.id) end
end

-- Server builds the whole menu (labels, prices, enabled), the
-- client just draws it. Options carry an action string the
-- server re-validates when it comes back.
local function menu_data(id)
    local ctx = menu_ctx[id]
    local rec = record_for(id)
    if not ctx or not rec then return nil end
    local options, title, subtitle = {}, "", ""
    if ctx.kind == "buyer" then
        local st = spot_by_id(ctx.spot_id)
        title = st and st.name or "Buyer"
        local off = offers[id]
        if not off or off.spot_id ~= ctx.spot_id
            or now() > off.expires then
            local prices = {}
            for _, d in ipairs(drug_list()) do
                prices[d.key] = roll_price(d.def)
            end
            off = { spot_id = ctx.spot_id, prices = prices,
                expires = now() + 120 }
            offers[id] = off
        end
        local total_value, total_count = 0, 0
        for _, d in ipairs(drug_list()) do
            local have = count_of(id, rec, d.key)
            if have > 0 then
                local price = off.prices[d.key]
                total_value = total_value + price * have
                total_count = total_count + have
                options[#options + 1] = {
                    action = "sell:" .. d.key,
                    label = "Sell " .. (d.def.label or d.key)
                        .. " x" .. have,
                    hint = "$" .. price .. " each",
                    enabled = true,
                }
            end
        end
        if total_count == 0 then
            options[#options + 1] = {
                action = "none", label = "Nothing to sell",
                hint = "", enabled = false,
            }
        else
            options[#options + 1] = {
                action = "sell_all", label = "Sell everything",
                hint = "$" .. total_value, enabled = true,
            }
        end
        subtitle = "Cash $" .. cash_of(id, rec)
            .. " - prices roll each visit"
    elseif ctx.kind == "dealer" then
        local st = spot_by_id(ctx.spot_id)
        title = st and st.name or "Dealer"
        for _, d in ipairs(drug_list()) do
            local have = count_of(id, rec, d.key)
            local price = d.def.buy_price or 0
            local why = nil
            if cash_of(id, rec) < price then why = "need $" .. price
            elseif have >= (cfg.max_carry_per_drug or 20) then
                why = "carry full" end
            options[#options + 1] = {
                action = "buy:" .. d.key,
                label = "Buy " .. (d.def.label or d.key)
                    .. " (have " .. have .. ")",
                hint = why or ("$" .. price),
                enabled = why == nil,
            }
        end
        subtitle = "Cash $" .. cash_of(id, rec)
    else -- inventory
        title = "Your stash"
        for _, d in ipairs(drug_list()) do
            local have = count_of(id, rec, d.key)
            options[#options + 1] = {
                action = "use:" .. d.key,
                label = "Use " .. (d.def.label or d.key)
                    .. " x" .. have,
                hint = have > 0 and ("sells $"
                    .. (d.def.sell_min or 0) .. "-"
                    .. (d.def.sell_max or 0)) or "none",
                enabled = have > 0,
            }
        end
        subtitle = "Cash $" .. cash_of(id, rec)
            .. " - toxicity " .. math.floor(rec.tox)
    end
    options[#options + 1] = { action = "close", label = "Close",
        hint = "Esc", enabled = true }
    return { kind = ctx.kind, title = title, subtitle = subtitle,
        cash = cash_of(id, rec), tox = math.floor(rec.tox),
        options = options, key = string.upper(interact_key()) }
end

local function open_menu(id, kind, spot_id)
    menu_ctx[id] = { kind = kind, spot_id = spot_id }
    local data = menu_data(id)
    if data then net.emit(id, "phantomdrugs:menu_open", data) end
    push_state(id)
end

local function refresh_menu(id)
    if not menu_ctx[id] then return end
    local data = menu_data(id)
    if data then net.emit(id, "phantomdrugs:menu_update", data) end
end

local function close_menu(id)
    menu_ctx[id] = nil
    offers[id] = nil
    if id ~= 0 then net.emit(id, "phantomdrugs:menu_close") end
end

----------------------------------------------------------------------
-- Buy / sell / use (one path for commands and menus)
----------------------------------------------------------------------

local function bought_today(rec)
    local e = epoch()
    if not e then return rec.bought or 0 end
    local day = math.floor(e / 86400)
    if rec.bought_day ~= day then
        rec.bought_day = day
        rec.bought = 0
    end
    return rec.bought or 0
end

local function do_buy(id, key, count, spot_id)
    local def
    def, key = drug_def(key)
    if not def then
        reply(id, "Unknown drug. /drugshelp lists them.")
        return false
    end
    count = math.floor(tonumber(count) or 1)
    if count < 1 then count = 1 end
    if count > (cfg.max_trade_per_command or 10) then
        count = cfg.max_trade_per_command or 10
    end
    local st, why = usable_spot(id, spot_id, "dealer")
    if not st then reply(id, why) return false end
    local rec = record_for(id)
    if not rec then reply(id, "Could not identify your character.") return false end
    local price = (def.buy_price or 0) * count
    local have = count_of(id, rec, key)
    if have + count > (cfg.max_carry_per_drug or 20) then
        reply(id, "You can't carry more " .. (def.label or key) .. ".")
        return false
    end
    if carried_total_of(id, rec) + count
        > (cfg.max_carry_total or 50) then
        reply(id, "Your stash is full.")
        return false
    end
    local stock = cfg.dealer_stock_per_player_per_day or 0
    if stock > 0 and bought_today(rec) + count > stock then
        reply(id, "Dealer is out of stock for you today ("
            .. stock .. "/day).")
        return false
    end
    if xel_active() then
        -- One atomic step: pays only if it fits, gets it only
        -- if paid. Waits, so callers run threaded.
        local xp = xplayer(id)
        if not xp then
            reply(id, "Your character is not loaded yet.")
            return false
        end
        local total, reason = xp:buy({
            { name = item_name(key), count = count,
                price = def.buy_price or 0 },
        }, buy_account(), "Dealer")
        if not total then
            if reason == "timeout" then
                reply(id, "The deal did not answer. Check your "
                    .. "pockets and cash before trying again.")
            elseif reason == "not_enough_money"
                or reason == "no_money" then
                reply(id, "Not enough " .. buy_account()
                    .. ". Need $" .. price .. ".")
            else
                reply(id, "Could not buy: "
                    .. tostring(reason) .. ".")
            end
            return false
        end
        -- The world may have moved during the wait; the buy is
        -- done either way, this only keeps the reply honest.
        if not usable_spot(id, st.id, "dealer") then
            reply(id, "Bought " .. count .. "x "
                .. (def.label or key) .. " for $" .. total .. ".")
            push_state(id)
            return true
        end
        price = total
    else
        if rec.cash < price then
            reply(id, "Not enough cash. Need $" .. price
                .. ", have $" .. math.floor(rec.cash) .. ".")
            return false
        end
        rec.cash = rec.cash - price
        rec.inv[key] = have + count
    end
    rec.bought = bought_today(rec) + count
    save_records()
    reply(id, "Bought " .. count .. "x " .. (def.label or key)
        .. " for $" .. price .. " at " .. st.name
        .. ". Cash $" .. cash_of(id, rec) .. ".")
    push_state(id)
    refresh_menu(id)
    return true
end

-- Returns true if a sale happened. Refusal/heat close the menu.
local function do_sell(id, key, count, spot_id, use_offer)
    local rec = record_for(id)
    if not rec then reply(id, "Could not identify your character.") return false end
    local t = now()
    if refusal_until[id] and t < refusal_until[id] then
        reply(id, "The buyer won't deal with you right now ("
            .. math.ceil(refusal_until[id] - t) .. "s).")
        return false
    end
    local st, why = usable_spot(id, spot_id, "buyer")
    if not st then reply(id, why) return false end

    -- Build the sale list: one drug, or everything carried.
    local sale = {}
    if key == "all" then
        for _, d in ipairs(drug_list()) do
            local have = count_of(id, rec, d.key)
            if have > 0 then
                sale[#sale + 1] = { key = d.key, def = d.def,
                    count = have }
            end
        end
        if #sale == 0 then
            reply(id, "You have nothing to sell.")
            return false
        end
    else
        local def
        def, key = drug_def(key)
        if not def then
            reply(id, "Unknown drug. /drugshelp lists them.")
            return false
        end
        count = math.floor(tonumber(count) or 1)
        if count < 1 then count = 1 end
        -- Menu sells the whole stack; the per-command cap is
        -- for typed commands only.
        if not use_offer
            and count > (cfg.max_trade_per_command or 10) then
            count = cfg.max_trade_per_command or 10
        end
        local have = count_of(id, rec, key)
        if have <= 0 then
            reply(id, "You have no " .. (def.label or key) .. ".")
            return false
        end
        if count > have then count = have end
        sale[1] = { key = key, def = def, count = count }
    end

    if key == "all" and not use_offer then
        -- Typed /selldrug all obeys the per-command cap; the
        -- menu's Sell everything (use_offer) sells the lot.
        local cap = cfg.max_trade_per_command or 10
        local trimmed = {}
        for _, item in ipairs(sale) do
            if cap <= 0 then break end
            local n = math.min(item.count, cap)
            trimmed[#trimmed + 1] = { key = item.key,
                def = item.def, count = n }
            cap = cap - n
        end
        sale = trimmed
    end

    if math.random() < (cfg.buyer_refusal_chance or 0) then
        refusal_until[id] = t + (cfg.refusal_cooldown_seconds or 60)
        reply(id, "The buyer shakes their head. Not today.")
        close_menu(id)
        return false
    end

    local total, parts = 0, {}
    local off = use_offer and offers[id] or nil
    if off and (off.spot_id ~= st.id or t > off.expires) then
        off = nil
    end
    local priced = {}
    for _, item in ipairs(sale) do
        local price = off and off.prices[item.key]
            or roll_price(item.def)
        priced[#priced + 1] = { key = item.key, def = item.def,
            count = item.count, price = price }
    end
    if xel_active() then
        -- Take first, then pay dirty. Only what was actually
        -- taken gets paid for.
        local xp = xplayer(id)
        if not xp then
            reply(id, "Your character is not loaded yet.")
            return false
        end
        local taken = {}
        for _, item in ipairs(priced) do
            local ok, reason = xp:removeItem(
                item_name(item.key), item.count)
            if ok then
                taken[#taken + 1] = item
                total = total + item.price * item.count
                parts[#parts + 1] = item.count .. "x "
                    .. (item.def.label or item.key)
                    .. " @ $" .. item.price
            elseif reason == "timeout" then
                -- The timed-out item is ambiguous, but anything
                -- already confirmed taken goes back, or it would
                -- vanish unpaid.
                local refund_failed = false
                for _, done in ipairs(taken) do
                    if not xp:addItem(item_name(done.key),
                        done.count) then
                        refund_failed = true
                    end
                end
                reply(id, "The deal did not answer. Check your "
                    .. "pockets before trying again."
                    .. (refund_failed
                        and " Ask staff to check your pockets."
                        or ""))
                push_state(id)
                return false
            end
        end
        if #taken == 0 then
            reply(id, "You have nothing to sell.")
            return false
        end
        if total > 0 then
            local ok, reason = xp:addMoney(sell_account(),
                total, "Sold drugs")
            if not ok then
                if reason == "timeout" then
                    -- Do not refund blind: the money may have
                    -- landed. Staff can check transactions.
                    reply(id, "Sold, but the payout did not "
                        .. "answer. Check your " .. sell_account()
                        .. " balance; ask staff if it is missing.")
                    push_state(id)
                    return true
                end
                local refund_failed = false
                for _, item in ipairs(taken) do
                    if not xp:addItem(item_name(item.key),
                        item.count) then
                        refund_failed = true
                    end
                end
                reply(id, refund_failed
                    and "The buyer could not pay and some drugs "
                        .. "did not go back. Ask staff to check."
                    or "The buyer could not pay. "
                        .. "Your drugs are back in your pockets.")
                push_state(id)
                return false
            end
        end
    else
        for _, item in ipairs(priced) do
            total = total + item.price * item.count
            rec.inv[item.key] = (rec.inv[item.key] or 0)
                - item.count
            parts[#parts + 1] = item.count .. "x "
                .. (item.def.label or item.key)
                .. " @ $" .. item.price
        end
        rec.cash = rec.cash + total
        save_records()
    end
    reply(id, "Sold " .. table.concat(parts, ", ") .. " for $"
        .. total .. " at " .. st.name .. ". Cash $"
        .. cash_of(id, rec) .. ".")
    push_state(id)
    if math.random() < (cfg.heat_chance or 0) then
        -- Heat is a notice plus an optional client screen
        -- effect only, by design: Phantom Drugs does not set
        -- wanted stars on players (wanted.set exists on
        -- build 196, but forcing police on a sale is the
        -- server owner's call, not this script's default).
        reply(id, "Heat! Someone saw that deal. Move.")
        net.emit(id, "phantomdrugs:effect", { kind = "heat" })
        close_menu(id)
    else
        refresh_menu(id)
    end
    return true
end

-- One warning per threshold crossing; flags reset below it.
local function check_tox_notices(id, rec)
    if rec.tox >= (cfg.toxicity_warn_at or 60)
        and not warned[id] then
        warned[id] = true
        reply(id, "Toxicity high (" .. math.floor(rec.tox)
            .. "). Lay off the drugs.")
    elseif rec.tox < (cfg.toxicity_warn_at or 60) then
        warned[id] = nil
    end
    if rec.tox >= (cfg.toxicity_drain_at or 80)
        and not drain_warned[id] then
        drain_warned[id] = true
        reply(id, "You're overdosing - health draining!")
    elseif rec.tox < (cfg.toxicity_drain_at or 80) then
        drain_warned[id] = nil
    end
end

local function check_overdose(id, rec)
    if rec.tox >= (cfg.toxicity_lethal_at or 100)
        and not overdosed[id] then
        overdosed[id] = true
        reply(id, "Overdose! You took too much.")
        net.emit(id, "phantomdrugs:kill")
        return true
    end
    return false
end

local apply_dose -- forward declaration, defined below

local function do_use(id, key)
    local def
    def, key = drug_def(key)
    if not def then
        reply(id, "Unknown drug. /drugshelp lists them.")
        return false
    end
    local rec = record_for(id)
    if not rec then reply(id, "Could not identify your character.") return false end
    if xel_active() then
        local xp = xplayer(id)
        if not xp then
            reply(id, "Your character is not loaded yet.")
            return false
        end
        local ok, reason = xp:removeItem(item_name(key), 1)
        if not ok then
            if reason == "timeout" then
                reply(id, "That did not answer. Check your "
                    .. "pockets before using again.")
            else
                reply(id, "You have no "
                    .. (def.label or key) .. ".")
            end
            return false
        end
    else
        local have = rec.inv[key] or 0
        if have <= 0 then
            reply(id, "You have no " .. (def.label or key) .. ".")
            return false
        end
        rec.inv[key] = have - 1
    end
    return apply_dose(id, def, key, rec)
end

-- Effects and toxicity after one dose is taken. Shared by
-- /usedrug, the stash menu, and XEL usable items.
apply_dose = function(id, def, key, rec)

    -- Toxicity, with the mixing multiplier for a different
    -- drug taken inside the window.
    local t = now()
    local added = def.tox or 0
    local last = last_dose[id]
    local mixed = last and last.drug ~= key
        and t - last.at <= (cfg.mixing_window_seconds or 300)
    if mixed then
        added = added * (cfg.mixing_multiplier or 1.5)
    end
    rec.tox = rec.tox + added
    last_dose[id] = { drug = key, at = t }
    save_records()
    sync_tox(id, rec)

    if (def.armor or 0) > 0 then
        armor[id] = math.min(cfg.armor_max or 50,
            (armor[id] or 0) + def.armor)
    end
    effects[id] = effects[id] or {}
    local dur = def.duration_seconds or 0
    effects[id][#effects[id] + 1] = {
        drug = key, label = def.effect_label or def.label or key,
        ends = t + dur,
        crash_ends = (def.crash_seconds or 0) > 0
            and (t + dur + def.crash_seconds) or nil,
        regen = def.regen_per_second or 0,
        crash_drain = def.crash_drain_per_second or 0,
        carry = 0, crash_noticed = false,
    }
    if (def.heal or 0) > 0 then
        net.emit(id, "phantomdrugs:health_delta", def.heal)
    end
    net.emit(id, "phantomdrugs:effect", { kind = "boost" })
    reply(id, "Used " .. (def.label or key) .. "."
        .. (mixed and " Mixing hits harder." or "")
        .. " Toxicity " .. math.floor(rec.tox) .. ".")
    push_state(id)
    refresh_menu(id)
    check_tox_notices(id, rec)
    check_overdose(id, rec)
    return true
end

----------------------------------------------------------------------
-- Tick: effects, toxicity decay/drain, vehicle scan
----------------------------------------------------------------------

local function clear_session(id)
    effects[id] = nil
    armor[id] = nil
    offers[id] = nil
    menu_ctx[id] = nil
    last_dose[id] = nil
    warned[id] = nil
    drain_warned[id] = nil
    overdosed[id] = nil
    tox_carry[id] = nil
    action_busy[id] = nil
end

set_interval(1000, function()
    tick_count = tick_count + 1
    local t = now()
    local decay = (cfg.toxicity_decay_per_minute or 2) / 60
    for _, p in ipairs(players() or {}) do
        local id = p.id
        local veh = type(p.car) == "table" and p.car.object ~= nil
        if in_vehicle[id] ~= veh then
            in_vehicle[id] = veh
            push_state(id)
        end
        local rec = record_for(id)
        if rec then
            local changed = false
            -- Effect regen / crash drain, fractional carry so
            -- small rates still add up to whole health points.
            local list = effects[id]
            if list then
                local delta = 0
                for i = #list, 1, -1 do
                    local e = list[i]
                    if t < e.ends then
                        e.carry = e.carry + (e.regen or 0)
                    elseif e.crash_ends and t < e.crash_ends then
                        if not e.crash_noticed then
                            e.crash_noticed = true
                            reply(id, "The crash is hitting.")
                            push_state(id)
                        end
                        e.carry = e.carry - (e.crash_drain or 0)
                    else
                        table.remove(list, i)
                        changed = true
                    end
                    if e.carry >= 0.999999 or e.carry <= -0.999999 then
                        local whole = e.carry > 0
                            and math.max(1, math.floor(e.carry + 0.000001))
                            or math.min(-1,
                                math.ceil(e.carry - 0.000001))
                        delta = delta + whole
                        e.carry = e.carry - whole
                    end
                end
                if delta ~= 0 then
                    net.emit(id, "phantomdrugs:health_delta", delta)
                end
                if #list == 0 then effects[id] = nil end
            end
            -- Toxicity decay, warnings, drain, overdose.
            if rec.tox > 0 then
                rec.tox = math.max(0, rec.tox - decay)
                dirty_records = true
                changed = true
            end
            check_tox_notices(id, rec)
            if rec.tox >= (cfg.toxicity_drain_at or 80) then
                tox_carry[id] = (tox_carry[id] or 0)
                    + (cfg.toxicity_drain_per_second or 1)
                if tox_carry[id] >= 1 then
                    local whole = math.floor(tox_carry[id])
                    tox_carry[id] = tox_carry[id] - whole
                    net.emit(id, "phantomdrugs:health_delta", -whole)
                end
            else
                drain_warned[id] = nil
                tox_carry[id] = nil
            end
            check_overdose(id, rec)
            if changed then push_state(id) end
        end
    end
    if dirty_records and tick_count % 10 == 0 then
        save_records()
    end
    -- Decay reaches the XEL character about every 30s, not
    -- every second (each sync waits on the core).
    if xel_active() and tick_count % 30 == 0 then
        threaded(function()
            for _, p in ipairs(players() or {}) do
                local rec = record_for(p.id)
                if rec then sync_tox(p.id, rec) end
            end
        end)
    end
end)

if (cfg.marker_refresh_seconds or 10) > 0 then
    set_interval((cfg.marker_refresh_seconds or 10) * 1000,
        push_all_markers)
end

----------------------------------------------------------------------
-- Events
----------------------------------------------------------------------

on("player_joined", function(p)
    record_for(p.id)
    push_state(p.id)
    push_spots(p.id)
    push_markers(p.id)
end)

on("player_left", function(p)
    clear_session(p.id)
    refusal_until[p.id] = nil
    last_action[p.id] = nil
    in_vehicle[p.id] = nil
    if dirty_records then save_records() end
end)

on("player_died", function(p)
    threaded(function()
    local rec = record_for(p.id)
    local lost = {}
    if rec and xel_active() then
        -- Pockets only: drugs in a trunk or stash survive.
        local xp = xplayer(p.id)
        if xp then
            for _, d in ipairs(drug_list()) do
                local count = xp:itemCount(item_name(d.key))
                if count > 0 then
                    local lose = cfg.drop_all_on_death and count
                        or math.floor(count
                            * (cfg.lose_percent_on_death or 50)
                            / 100)
                    if lose > 0 and xp:removeItem(
                        item_name(d.key), lose) then
                        lost[#lost + 1] = lose .. "x " .. d.key
                    end
                end
            end
        end
        rec.tox = 0
        save_records()
        sync_tox(p.id, rec)
    elseif rec then
        for key, count in pairs(rec.inv) do
            count = tonumber(count) or 0
            if count > 0 then
                local lose
                if cfg.drop_all_on_death then
                    lose = count
                else
                    lose = math.floor(count
                        * (cfg.lose_percent_on_death or 50) / 100)
                end
                if lose > 0 then
                    rec.inv[key] = count - lose
                    lost[#lost + 1] = lose .. "x " .. key
                end
            end
        end
        rec.tox = 0
        save_records()
    end
    clear_session(p.id)
    if #lost > 0 then
        reply(p.id, "You lost " .. table.concat(lost, ", ")
            .. " when you died.")
    end
    push_state(p.id)
    end)
end)

if net.on then
    -- Press-E open: roll buyer prices fresh for this visit.
    net.on("phantomdrugs:menu_request", function(source, spot_id)
        if interaction_mode() == "commands" then return end
        local st = spot_by_id(tonumber(spot_id) or -1)
        if not st then return end
        local ok, why = usable_spot(source, st.id, st.kind)
        if not ok then reply(source, why) return end
        if st.kind == "buyer" then
            local prices = {}
            for _, d in ipairs(drug_list()) do
                prices[d.key] = roll_price(d.def)
            end
            offers[source] = { spot_id = st.id, prices = prices,
                expires = now() + 120 }
        end
        open_menu(source, st.kind, st.id)
    end)

    net.on("phantomdrugs:inventory_request", function(source)
        if interaction_mode() == "commands" then return end
        open_menu(source, "inventory", nil)
    end)

    net.on("phantomdrugs:menu_action", function(source, action)
        if type(action) ~= "string" then return end
        if action == "close" then
            menu_ctx[source] = nil
            offers[source] = nil
            return
        end
        if not rate_ok(source) then return end
        local ctx = menu_ctx[source]
        local verb, key = string.match(action, "^(%a+):([%w_]+)$")
        threaded(function()
          with_action_lock(source, function()
            if action == "sell_all" and ctx
                and ctx.kind == "buyer" then
                do_sell(source, "all", nil, ctx.spot_id, true)
            elseif verb == "sell" and ctx
                and ctx.kind == "buyer" then
                do_sell(source, key, 999, ctx.spot_id, true)
            elseif verb == "buy" and ctx
                and ctx.kind == "dealer" then
                do_buy(source, key, 1, ctx.spot_id)
            elseif verb == "use" and ctx
                and ctx.kind == "inventory" then
                do_use(source, key)
            end
          end)
        end)
    end)

    -- Client armor poll reports pool spent absorbing a hit.
    -- Only ever lowers the player's own pool, clamped.
    net.on("phantomdrugs:armor_used", function(source, amount)
        amount = tonumber(amount) or 0
        if amount <= 0 then return end
        local pool = armor[source] or 0
        if pool <= 0 then return end
        armor[source] = math.max(0, pool - math.min(amount, pool))
        push_state(source)
    end)
end

----------------------------------------------------------------------
-- Commands
----------------------------------------------------------------------

local function stash_lines(id)
    local rec = record_for(id)
    local lines = {}
    if not rec then return { "No record yet." } end
    lines[#lines + 1] = "Cash $" .. cash_of(id, rec)
        .. "   Toxicity " .. math.floor(rec.tox)
        .. "   Armor " .. math.floor(armor[id] or 0)
    local eff = effect_label(id)
    if eff then lines[#lines + 1] = "Feeling: " .. eff end
    for _, d in ipairs(drug_list()) do
        lines[#lines + 1] = (d.def.label or d.key) .. " x"
            .. count_of(id, rec, d.key) .. "   buy $"
            .. (d.def.buy_price or 0) .. "   sell $"
            .. (d.def.sell_min or 0) .. "-"
            .. (d.def.sell_max or 0)
    end
    return lines
end

register_command("drugs", function(source)
    if source == 0 then
        panel(0, "Phantom Drugs", {
            #spots .. " spot(s) set up. Players use /drugs in game.",
        })
        return
    end
    if interaction_mode() == "commands" then
        panel(source, "Your stash", stash_lines(source))
    else
        open_menu(source, "inventory", nil)
    end
end, { help = "Your stash: inventory, cash, use drugs" })

register_command("cash", function(source)
    local rec = record_for(source)
    if xel_active() then
        local xp = xplayer(source)
        if xp then
            reply(source, "Cash $" .. xp:getMoney("cash")
                .. ", bank $" .. xp:getMoney("bank")
                .. ", dirty $" .. xp:getMoney("dirty") .. ".")
        else
            reply(source, "Your character is not loaded yet.")
        end
    elseif rec then
        reply(source, "Cash $" .. math.floor(rec.cash) .. ".")
    end
end, { help = "Show your cash" })

register_command("buydrug", function(source, args)
    if interaction_mode() == "press_e" then
        press_e_notice(source)
        return
    end
    if not rate_ok(source) then return end
    threaded(function()
        with_action_lock(source, function()
            do_buy(source, args[1] or "", args[2], nil)
        end)
    end)
end, {
    help = "Buy drugs at a dealer spot",
    usage = "/buydrug <drug> [count]",
})

register_command("selldrug", function(source, args)
    if interaction_mode() == "press_e" then
        press_e_notice(source)
        return
    end
    if not rate_ok(source) then return end
    threaded(function()
        with_action_lock(source, function()
            if string.lower(args[1] or "") == "all" then
                do_sell(source, "all", nil, nil, false)
            else
                do_sell(source, args[1] or "", args[2], nil, false)
            end
        end)
    end)
end, {
    help = "Sell drugs at a buyer spot",
    usage = "/selldrug <drug|all> [count]",
})

register_command("usedrug", function(source, args)
    if not rate_ok(source) then return end
    threaded(function()
        with_action_lock(source, function()
            do_use(source, args[1] or "")
        end)
    end)
end, {
    help = "Use a drug from your stash",
    usage = "/usedrug <drug>",
})

register_command("givedrug", function(source, args)
    local def, key = drug_def(args[2] or "")
    if not def then
        reply(source, "Usage: /givedrug <player id or name> <drug> [count]")
        return
    end
    local target = nil
    local as_id = tonumber(args[1])
    if as_id and player(as_id) then
        target = as_id
    else
        local want = string.lower(args[1] or "")
        for _, p in ipairs(players() or {}) do
            if string.sub(string.lower(p.name or ""), 1, #want)
                == want and want ~= "" then
                target = p.id
                break
            end
        end
    end
    if not target then
        reply(source, "No player matching " .. tostring(args[1]) .. ".")
        return
    end
    local count = math.max(1, math.floor(tonumber(args[3]) or 1))
    local rec = record_for(target)
    if not rec then
        reply(source, "Could not identify that player.")
        return
    end
    if xel_active() then
        threaded(function()
            local xp = xplayer(target)
            local ok, reason = xp and xp:addItem(
                item_name(key), count)
            if not ok then
                reply(source, "Could not give: "
                    .. tostring(reason) .. ".")
                return
            end
            reply(source, "Gave " .. count .. "x "
                .. (def.label or key)
                .. " to player " .. target .. ".")
            if target ~= source then
                reply(target, "You received " .. count .. "x "
                    .. (def.label or key) .. ".")
            end
            push_state(target)
        end)
        return
    end
    rec.inv[key] = (rec.inv[key] or 0) + count
    save_records()
    reply(source, "Gave " .. count .. "x " .. (def.label or key)
        .. " to player " .. target .. ".")
    if target ~= source then
        reply(target, "You received " .. count .. "x "
            .. (def.label or key) .. ".")
    end
    push_state(target)
end, {
    help = "Give drugs to a player (admin)",
    restricted = true,
    usage = "/givedrug <player> <drug> [count]",
})

local function spot_lines(id)
    local p = id ~= 0 and player(id) or nil
    local x, y
    if p then x, y = xyz(p.pos) end
    local sorted = {}
    for _, st in ipairs(spots) do
        sorted[#sorted + 1] = { st = st,
            d = x and dist2d(x, y, st.x, st.y) or 0 }
    end
    table.sort(sorted, function(a, b) return a.d < b.d end)
    local lines = {}
    for i, entry in ipairs(sorted) do
        if i > 15 then break end
        local line = "#" .. entry.st.id .. " " .. entry.st.name
            .. " (" .. entry.st.kind .. ")"
        if x then
            line = line .. " - " .. math.floor(entry.d) .. "m"
        end
        lines[#lines + 1] = line
    end
    if #sorted > 15 then
        lines[#lines + 1] = "...and " .. (#sorted - 15) .. " more"
    end
    return lines
end

register_command("drugspot", function(source, args)
    local sub = string.lower(args[1] or "")
    if sub == "add" then
        local kind = string.lower(args[2] or "")
        if kind ~= "buyer" and kind ~= "dealer" then
            reply(source, "Usage: /drugspot add buyer|dealer [name]")
            return
        end
        local p = player(source)
        local x, y, z
        if p then x, y, z = xyz(p.pos) end
        if not x then
            reply(source, "Stand in game where the spot should be,"
                .. " then run this. (Console has no position.)")
            return
        end
        local parts = {}
        for i = 3, #args do parts[#parts + 1] = args[i] end
        local name = #parts > 0 and table.concat(parts, " ")
            or ((kind == "buyer" and "Buyer " or "Dealer ")
                .. next_spot_id)
        spots[#spots + 1] = { id = next_spot_id, name = name,
            kind = kind, x = x, y = y, z = z }
        next_spot_id = next_spot_id + 1
        save_spots()
        push_all_spots()
        push_all_markers()
        reply(source, "Spot added: #" .. (next_spot_id - 1)
            .. " " .. name .. " (" .. kind .. ").")
    elseif sub == "remove" then
        local want = tonumber(args[2])
        for i, st in ipairs(spots) do
            if st.id == want then
                table.remove(spots, i)
                save_spots()
                push_all_spots()
                push_all_markers()
                reply(source, "Spot #" .. want .. " removed.")
                return
            end
        end
        reply(source, "No spot with id " .. tostring(args[2]) .. ".")
    elseif sub == "reset" then
        spots = {}
        next_spot_id = 1
        save_spots()
        push_all_spots()
        push_all_markers()
        reply(source, "All spots cleared. Add new ones with"
            .. " /drugspot add buyer|dealer.")
    elseif sub == "list" then
        if #spots == 0 then
            reply(source, "No spots yet. Admins add them standing"
                .. " in game: /drugspot add buyer|dealer [name]")
            return
        end
        panel(source, "Drug spots (" .. #spots .. " total)",
            spot_lines(source))
    else
        reply(source, "Usage: /drugspot add|remove|list|reset")
    end
end, {
    help = "Manage buyer/dealer spots (admin)",
    restricted = true,
    usage = "/drugspot add buyer|dealer [name] | remove <id>"
        .. " | list | reset",
})

register_command("drugshelp", function(source)
    local lines = {}
    if interaction_mode() ~= "commands" then
        lines[#lines + 1] = "Press " .. string.upper(interact_key())
            .. " at a spot - buy/sell menu"
    end
    lines[#lines + 1] = "/drugs - your stash, cash, use drugs"
    lines[#lines + 1] = "/cash - your cash"
    if interaction_mode() ~= "press_e" then
        lines[#lines + 1] = "/buydrug <drug> [n] - at a dealer"
        lines[#lines + 1] = "/selldrug <drug|all> [n] - at a buyer"
    end
    lines[#lines + 1] = "/usedrug <drug> - use one"
    local names = {}
    for _, d in ipairs(drug_list()) do names[#names + 1] = d.key end
    lines[#lines + 1] = "Drugs: " .. table.concat(names, ", ")
    lines[#lines + 1] = "Watch toxicity: "
        .. (cfg.toxicity_warn_at or 60) .. " warns, "
        .. (cfg.toxicity_drain_at or 80) .. " drains health, "
        .. (cfg.toxicity_lethal_at or 100) .. " kills."
    lines[#lines + 1] =
        "/drugspot add|remove|list|reset - spots (admin)"
    lines[#lines + 1] = "/givedrug <player> <drug> [n] (admin)"
    lines[#lines + 1] = "/drugsclose - hide the HUD/panel"
    lines[#lines + 1] = "Created by BlckPhantom"
    panel(source, "Phantom Drugs commands", lines)
end, { help = "Phantom Drugs command list" })

----------------------------------------------------------------------
-- Exports for other resources
----------------------------------------------------------------------

provide("drug_count", function(id, drug)
    if type(drug) ~= "string" then return nil end
    local def, key = drug_def(drug)
    if not def then return nil end
    local rec = id and record_for(id)
    if not rec then return nil end
    return count_of(id, rec, key)
end)

provide("toxicity", function(id)
    local rec = id and record_for(id)
    if not rec then return nil end
    return rec.tox
end)

provide("cash", function(id)
    local rec = id and record_for(id)
    if not rec then return nil end
    return cash_of(id, rec)
end)

provide("add_cash", function(id, amount)
    local rec = id and record_for(id)
    amount = tonumber(amount)
    if not rec or not amount then return nil end
    if amount > 1000000 then amount = 1000000 end
    if amount < -1000000 then amount = -1000000 end
    if xel_active() then
        -- XEL changes wait and a provide call cannot, so this
        -- fires with a callback and returns the balance from
        -- before. Use XEL's own money calls for exact work.
        local xp = xplayer(id)
        if not xp then return nil end
        local before = xp:getMoney(buy_account())
        if amount > 0 then
            xp:addMoney(buy_account(), math.floor(amount),
                "Phantom Drugs", function() push_state(id) end)
        elseif amount < 0 then
            xp:removeMoney(buy_account(),
                math.floor(-amount), "Phantom Drugs",
                function() push_state(id) end)
        end
        return before
    end
    rec.cash = math.max(0, rec.cash + amount)
    save_records()
    push_state(id)
    return math.floor(rec.cash)
end)

----------------------------------------------------------------------
-- XEL registration (skipped only in explicit standalone mode;
-- in auto the SDK queues these until a core answers, and they
-- simply never fire if none does)
----------------------------------------------------------------------

if framework_mode() ~= "standalone" and XEL then
    for _, d in ipairs(drug_list()) do
        local item = item_name(d.key)
        -- weed and coke are XEL's own items: never re-register
        -- them, that would fight the owner's item config.
        if item ~= "weed" and item ~= "coke" then
            XEL.registerItem(item, {
                label = d.def.label or d.key,
                weight = d.def.xel_weight or 50,
                description = d.def.xel_description
                    or "Use it and see.",
            })
        end
        local key, def = d.key, d.def
        XEL.registerUsableItem(item, function(xp, used)
            -- Runs inside XEL's thread: waiting is fine here.
            if not rate_ok(xp.source) then return end
            if action_busy[xp.source] then
                reply(xp.source,
                    "One deal at a time - try again in a second.")
                return
            end
            action_busy[xp.source] = true
            local rec = record_for(xp.source)
            if not rec then
                action_busy[xp.source] = nil
                return
            end
            local ok, reason = xp:removeItem(
                used.name, 1, used.slot)
            if not ok then
                action_busy[xp.source] = nil
                if reason == "timeout" then
                    reply(xp.source, "That did not answer. "
                        .. "Check your pockets before using again.")
                end
                return
            end
            apply_dose(xp.source, def, key, rec)
            action_busy[xp.source] = nil
        end)
    end
    XEL.on("ready", function()
        if framework_mode() == "auto" and not xel_decided then
            xel_decided = true
            print("[phantomdrugs] XEL core found: XEL mode on. "
                .. "Drugs live in XEL pockets, sales pay "
                .. sell_account() .. ".")
        end
    end)
    XEL.on("playerLoaded", function(xp)
        local rec = record_for(xp.source)
        if rec then
            local tox = xp:getMeta("phantomdrugs_toxicity")
            if type(tox) == "number" then rec.tox = tox end
            push_state(xp.source)
            push_spots(xp.source)
        end
    end)
    XEL.on("playerUnloaded", function(xp, _, source)
        local rec = source and record_for(source)
        if rec then sync_tox(source, rec) end
    end)
end

local buyers, dealers = 0, 0
for _, st in ipairs(spots) do
    if st.kind == "buyer" then buyers = buyers + 1
    elseif st.kind == "dealer" then dealers = dealers + 1 end
end
print("Phantom Drugs v1.1.1 ready. Created by BlckPhantom. "
    .. "Framework: " .. framework_mode()
    .. (xel_active() and " (XEL mode on)" or "") .. ". "
    .. #spots .. " spot(s) set up (" .. buyers .. " buyer, "
    .. dealers .. " dealer), interaction: " .. interaction_mode()
    .. (#spots == 0
        and ". No spots yet - admins add them with /drugspot add"
            .. " buyer|dealer standing in game." or ""))
