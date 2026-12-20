-- Phantom Drugs client: HUD pill, spot prompt/menu, health apply.
-- Created by BlckPhantom
-- Nothing secret lives here; the server owns inventory, cash,
-- toxicity and prices. This side draws what the server sends,
-- forwards menu choices, and applies health instructions with
-- health.set (client-only). Simulated armor: while the pool is
-- up, health drops are restored from the pool and reported.

local state = nil          -- last state table from the server
local spots_list = {}
local panel_timer = nil
local hud_nui_shown = false
local hud_text_shown = false
local last_hud_key = nil
local prompt_spot = nil
local prompt_nui_shown = false
local prompt_text_shown = false
local last_prompt_key = nil
local menu_open = false
local menu_data = nil      -- server-built menu table
local menu_nui_shown = false
local text_menu = false
local text_options = {}
local last_health = nil    -- armor poll baseline

local function nui_ready()
    if type(SendNUIMessage) ~= "function" then return false end
    if type(IsNuiReady) == "function" then
        local ok, ready = pcall(IsNuiReady)
        if not ok or not ready then return false end
    end
    return true
end

local function cfg_get(key, fallback)
    if state and state[key] ~= nil then return state[key] end
    return fallback
end

local function interaction_enabled()
    return cfg_get("interaction_mode", "both") ~= "commands"
end

local function interact_key()
    local k = string.lower(tostring(cfg_get("interact_key", "e")))
    if k == "" then k = "e" end
    return k
end

-- One web page carries HUD pill, prompt and menu, stacked top
-- right like Phantom Fuel. Rect grows with the biggest thing up.
local function update_page()
    if type(SetNuiRect) == "function" then
        if menu_nui_shown then
            pcall(SetNuiRect, 0.60, 0.02, 0.38, 0.80, true)
        elseif prompt_nui_shown then
            pcall(SetNuiRect, 0.70, 0.02, 0.28, 0.24, true)
        elseif hud_nui_shown then
            pcall(SetNuiRect, 0.80, 0.025, 0.185, 0.075, true)
        end
    end
    if type(SetNuiVisible) == "function" then
        pcall(SetNuiVisible,
            hud_nui_shown or prompt_nui_shown or menu_nui_shown)
    end
end

----------------------------------------------------------------------
-- HUD pill: only while high, toxic, or armored
----------------------------------------------------------------------

local function hud_visible()
    if not state then return false end
    if cfg_get("ui_style", "phantom") == "off" then return false end
    return state.effect ~= nil or (state.tox or 0) > 0
        or (state.armor or 0) > 0
end

local function hide_hud()
    if hud_nui_shown then
        hud_nui_shown = false
        last_hud_key = nil
        if type(SendNUIMessage) == "function" then
            pcall(SendNUIMessage, { action = "hud", visible = false })
        end
        update_page()
    end
    if hud_text_shown then
        hud_text_shown = false
        last_hud_key = nil
        pcall(ui.hide, "hud")
    end
end

local function show_hud()
    if not hud_visible() then
        hide_hud()
        return
    end
    local tox = state.tox or 0
    local key = tostring(state.effect) .. "/"
        .. math.floor(tox) .. "/" .. (state.armor or 0)
    if key == last_hud_key and (hud_nui_shown or hud_text_shown) then
        return
    end
    if cfg_get("ui_style", "phantom") == "phantom" and nui_ready() then
        if hud_text_shown then
            hud_text_shown = false
            pcall(ui.hide, "hud")
        end
        if type(SetNuiPersistent) == "function" then
            pcall(SetNuiPersistent, true)
        end
        local ok = pcall(SendNUIMessage, {
            action = "hud", visible = true,
            effect = state.effect or "Toxic",
            tox = tox, armor = state.armor or 0,
            warn_at = state.warn_at or 60,
            drain_at = state.drain_at or 80,
        })
        if ok then
            hud_nui_shown = true
            last_hud_key = key
            update_page()
            return
        end
    end
    -- Text fallback pill.
    if hud_nui_shown then hide_hud() end
    local color = "good"
    if tox >= (state.drain_at or 80) then color = "red"
    elseif tox >= (state.warn_at or 60) then color = "warn" end
    local text = (state.effect or "Toxic")
        .. "  tox " .. math.floor(tox)
    if (state.armor or 0) > 0 then
        text = text .. "  armor " .. state.armor
    end
    local ok = pcall(ui.show, "hud", 30, {
        { spans = { { 0, text, color } } },
    })
    if ok then
        hud_text_shown = true
        last_hud_key = key
    end
end

----------------------------------------------------------------------
-- Spot prompt (on foot, in range) + server-built menu
----------------------------------------------------------------------

local function own_pos()
    if type(me) ~= "function" or type(player) ~= "function" then
        return nil
    end
    local ok, self_rec = pcall(me)
    if not ok or not self_rec or not self_rec.id then return nil end
    local ok2, rec = pcall(player, self_rec.id)
    if not ok2 or not rec or type(rec.pos) ~= "table" then
        return nil
    end
    local x = rec.pos.x or rec.pos[1]
    local y = rec.pos.y or rec.pos[2]
    if type(x) ~= "number" or type(y) ~= "number" then return nil end
    return x, y
end

local function nearest_prompt_spot()
    if not interaction_enabled() then return nil end
    if state and state.in_vehicle then return nil end
    local x, y = own_pos()
    if not x then return nil end
    local range = cfg_get("spot_range", 6)
    local best, best_d = nil, nil
    for _, st in ipairs(spots_list) do
        local dx, dy = x - st.x, y - st.y
        local d = math.sqrt(dx * dx + dy * dy)
        if d <= range and (not best_d or d < best_d) then
            best, best_d = st, d
        end
    end
    return best
end

local function hide_prompt()
    if prompt_nui_shown then
        prompt_nui_shown = false
        last_prompt_key = nil
        if type(SendNUIMessage) == "function" then
            pcall(SendNUIMessage,
                { action = "prompt", visible = false })
        end
        update_page()
    end
    if prompt_text_shown then
        prompt_text_shown = false
        last_prompt_key = nil
        pcall(ui.hide, "left")
    end
end

local function show_prompt(st)
    local key = st.id .. "/" .. interact_key()
    if nui_ready() then
        if prompt_text_shown then
            prompt_text_shown = false
            pcall(ui.hide, "left")
        end
        if prompt_nui_shown and key == last_prompt_key then return end
        if type(SetNuiPersistent) == "function" then
            pcall(SetNuiPersistent, true)
        end
        local ok = pcall(SendNUIMessage, {
            action = "prompt", visible = true,
            station = st.name, kind = st.kind,
            key = string.upper(interact_key()),
        })
        if ok then
            prompt_nui_shown = true
            last_prompt_key = key
            update_page()
            return
        end
    end
    if prompt_nui_shown then hide_prompt() end
    if panel_timer then return end
    if prompt_text_shown and key == last_prompt_key then return end
    local ok = pcall(ui.show, "left", 44, {
        { spans = {
            { 0, "Press " .. string.upper(interact_key()), "value" },
            { 9, st.name .. " (" .. st.kind .. ")" },
        } },
    })
    if ok then
        prompt_text_shown = true
        last_prompt_key = key
    end
end

local function draw_text_menu()
    if not menu_data then return end
    text_options = {}
    local rows = {
        { spans = { { 0, menu_data.title } } },
        { spans = { { 0, string.rep("-",
            math.min(#menu_data.title, 40)) } } },
        { spans = { { 0, menu_data.subtitle or "", "dim" } } },
    }
    for _, opt in ipairs(menu_data.options or {}) do
        text_options[#text_options + 1] = opt
        local text = #text_options .. ". " .. opt.label
        if opt.hint and opt.hint ~= "" then
            text = text .. "  (" .. opt.hint .. ")"
        end
        rows[#rows + 1] = { spans = { { 0, text,
            opt.enabled and "value" or "dim" } } }
    end
    rows[#rows + 1] = { spans = { { 0,
        "Number keys pick, Esc closes", "dim" } } }
    pcall(ui.show, "left", 48, rows)
end

local function render_menu()
    if not menu_open or not menu_data then return end
    if nui_ready() then
        if text_menu then
            text_menu = false
            text_options = {}
            pcall(ui.hide, "left")
        end
        menu_nui_shown = true
        if type(SetNuiPersistent) == "function" then
            pcall(SetNuiPersistent, true)
        end
        update_page()
        local msg = { action = "menu", visible = true }
        for k, v in pairs(menu_data) do msg[k] = v end
        pcall(SendNUIMessage, msg)
        if type(SetNuiFocusKeepInput) == "function" then
            pcall(SetNuiFocusKeepInput, false)
        end
        if type(SetNuiFocus) == "function" then
            pcall(SetNuiFocus, true, true)
        end
    else
        if menu_nui_shown then
            menu_nui_shown = false
            if type(SendNUIMessage) == "function" then
                pcall(SendNUIMessage,
                    { action = "menu", visible = false })
            end
            update_page()
        end
        text_menu = true
        draw_text_menu()
    end
end

local close_menu -- forward declaration

local function open_menu(data)
    menu_open = true
    menu_data = data
    hide_prompt()
    if input and input.capture then pcall(input.capture, true) end
    render_menu()
end

close_menu = function(tell_server)
    if not menu_open then return end
    menu_open = false
    menu_data = nil
    -- Always release claimed input and page focus, every path.
    if input and input.capture then pcall(input.capture, false) end
    if type(SetNuiFocus) == "function" then
        pcall(SetNuiFocus, false, false)
    end
    if menu_nui_shown then
        menu_nui_shown = false
        if type(SendNUIMessage) == "function" then
            pcall(SendNUIMessage,
                { action = "menu", visible = false })
        end
        update_page()
    end
    if text_menu then
        text_menu = false
        text_options = {}
        pcall(ui.hide, "left")
    end
    if tell_server then
        net.emit("phantomdrugs:menu_action", "close")
    end
end

local function menu_action(action)
    if action == "close" then
        close_menu(true)
        return
    end
    if action == "none" then return end
    net.emit("phantomdrugs:menu_action", action)
end

if type(RegisterNUICallback) == "function" then
    RegisterNUICallback("drugs_menu", function(data, cb)
        if type(data) == "table" and type(data.action) == "string" then
            menu_action(data.action)
        end
        cb({ ok = true })
    end)
end

local function update_prompt()
    local st = nearest_prompt_spot()
    prompt_spot = st
    if menu_open then
        -- Spot menus close when you walk away; the stash menu
        -- (kind inventory) stays until closed.
        if menu_data and menu_data.kind ~= "inventory"
            and not st then
            close_menu(true)
        end
        return
    end
    if st then show_prompt(st) else hide_prompt() end
end

set_interval(250, update_prompt)

on("tick", function()
    if not input then return end
    if menu_open then
        if text_menu then
            local ok, esc = pcall(input.pressed, "escape")
            if ok and esc then close_menu(true) return end
            for i, opt in ipairs(text_options) do
                local ok2, hit = pcall(input.pressed, tostring(i))
                if ok2 and hit then
                    if opt.enabled then menu_action(opt.action) end
                    return
                end
            end
        end
        return
    end
    if input.overlay_busy then
        local ok, busy = pcall(input.overlay_busy)
        if ok and busy then return end
    end
    -- Stash key opens the inventory menu anywhere.
    local use_key = cfg_get("use_key", "")
    if interaction_enabled() and use_key and use_key ~= "" then
        local ok, hit = pcall(input.pressed, use_key)
        if ok and hit then
            net.emit("phantomdrugs:inventory_request")
            return
        end
    end
    if not prompt_spot then return end
    local key = interact_key()
    if input.has_key then
        local ok, known = pcall(input.has_key, key)
        if ok and not known then key = "e" end
    end
    local ok, hit = pcall(input.pressed, key)
    if not (ok and hit) and input.pad_pressed then
        local ok2, pad = pcall(input.pad_pressed, "a")
        hit = ok2 and pad
    end
    if hit then
        net.emit("phantomdrugs:menu_request", prompt_spot.id)
    end
end)

on("nui_ready", function()
    last_hud_key = nil
    last_prompt_key = nil
    show_hud()
    if menu_open then
        render_menu()
    else
        update_prompt()
    end
end)

on("resource_stopping", function()
    close_menu(false)
    hide_prompt()
    hide_hud()
end)

----------------------------------------------------------------------
-- Health: server instructions applied locally. The server can't
-- read health, so heals/drains are deltas clamped here against
-- the real current/maximum health (compat natives, protected).
----------------------------------------------------------------------

local function current_health()
    if type(GetEntityHealth) == "function"
        and type(PlayerPedId) == "function" then
        local ok, h = pcall(function()
            return GetEntityHealth(PlayerPedId())
        end)
        if ok and type(h) == "number" and h >= 0 then return h end
    end
    return nil
end

local function max_health()
    if type(GetEntityMaxHealth) == "function"
        and type(PlayerPedId) == "function" then
        local ok, h = pcall(function()
            return GetEntityMaxHealth(PlayerPedId())
        end)
        if ok and type(h) == "number" and h > 0 then return h end
    end
    return cfg_get("max_health_fallback", 200)
end

local function set_health(n)
    if type(health) ~= "table"
        or type(health.set) ~= "function" then
        return nil
    end
    local ok, left = pcall(health.set, n)
    if ok and type(left) == "number" then return left end
    return nil
end

net.on("phantomdrugs:health_delta", function(delta)
    delta = tonumber(delta) or 0
    if delta == 0 then return end
    local cur = current_health()
    if not cur or cur <= 0 then return end
    local target = cur + delta
    if target > max_health() then target = max_health() end
    -- Drains stop at 1: only an overdose instruction kills.
    if target < 1 then target = 1 end
    local left = set_health(target)
    last_health = left or target
end)

net.on("phantomdrugs:kill", function()
    set_health(0)
    last_health = 0
end)

-- Optional screen effect/filter + use animation. Names come
-- from config and ship empty (off): no effect is guessed for
-- you, and every call is protected so a wrong name on your
-- build cannot break the script.
net.on("phantomdrugs:effect", function(data)
    if type(data) ~= "table" then return end
    local name = ""
    if data.kind == "heat" then
        name = cfg_get("screen_effect_heat", "")
    else
        name = cfg_get("screen_effect_boost", "")
        local dict = cfg_get("use_anim_dict", "")
        local clip = cfg_get("use_anim_clip", "")
        if dict ~= "" and clip ~= "" and type(anim) == "table"
            and type(anim.play) == "function" then
            pcall(anim.play, dict, clip,
                { mode = "once", duration = 2000,
                    cancel_on_move = true })
        end
    end
    if name ~= "" and type(screen) == "table"
        and type(screen.effect) == "function" then
        pcall(screen.effect, name)
    end
    local filter = cfg_get("screen_filter_boost", "")
    if data.kind ~= "heat" and filter ~= ""
        and type(screen) == "table"
        and type(screen.filter) == "function" then
        pcall(screen.filter, filter)
    end
end)

-- Simulated armor poll: a health drop while the pool is up is
-- restored from the pool and reported so the server can debit
-- it. Big hits or death can outrun the poll - documented.
local armor_poll_ticks = 0
set_interval(250, function()
    -- Honor armor_poll_ms from config (state push), in 250ms
    -- ticks, minimum one tick.
    armor_poll_ticks = armor_poll_ticks + 1
    local every = math.max(1, math.floor(
        (cfg_get("armor_poll_ms", 250) / 250) + 0.5))
    if armor_poll_ticks < every then return end
    armor_poll_ticks = 0
    local pool = state and state.armor or 0
    local cur = current_health()
    if not cur then return end
    if pool > 0 and last_health and cur > 0
        and cur < last_health - 0.5 then
        local absorbed = math.min(pool, last_health - cur)
        local target = math.min(max_health(), cur + absorbed)
        local left = set_health(target)
        last_health = left or target
        net.emit("phantomdrugs:armor_used", absorbed)
    else
        last_health = cur
    end
end)

----------------------------------------------------------------------
-- Server pushes
----------------------------------------------------------------------

net.on("phantomdrugs:state", function(new_state)
    state = new_state
    show_hud()
    update_prompt()
end)

net.on("phantomdrugs:spots", function(list)
    spots_list = list or {}
    update_prompt()
end)

net.on("phantomdrugs:markers", function(marks)
    if map and map.marks then
        pcall(map.marks, marks)
    end
end)

net.on("phantomdrugs:menu_open", function(data)
    open_menu(data)
end)

net.on("phantomdrugs:menu_update", function(data)
    if menu_open then
        menu_data = data
        render_menu()
    end
end)

net.on("phantomdrugs:menu_close", function()
    close_menu(false)
end)

net.on("phantomdrugs:panel", function(title, lines, seconds)
    local rows = {}
    rows[#rows + 1] = { spans = { { 0, title } } }
    rows[#rows + 1] = { spans = { { 0,
        string.rep("-", math.min(#title, 44)) } } }
    for _, line in ipairs(lines or {}) do
        rows[#rows + 1] = { spans = { { 0, line } } }
        print("[phantomdrugs] " .. line)
    end
    rows[#rows + 1] = { spans = { { 0,
        "(/drugsclose to hide, F9 to copy)" } } }
    local widest = #title
    for _, line in ipairs(lines or {}) do
        if #line > widest then widest = #line end
    end
    local columns = math.max(24, math.min(72, widest + 2))
    local ok = pcall(ui.show, "left", columns, rows)
    if not ok then
        ui.notify(title .. " - see F9 console", 6000)
        return
    end
    hide_prompt()
    if panel_timer then clear_timer(panel_timer) end
    panel_timer = set_timeout((seconds or 25) * 1000, function()
        panel_timer = nil
        pcall(ui.hide, "left")
        prompt_text_shown = false
        last_prompt_key = nil
        update_prompt()
    end)
end)

register_command("drugsclose", function()
    close_menu(true)
    hide_prompt()
    if panel_timer then
        clear_timer(panel_timer)
        panel_timer = nil
    end
    pcall(ui.hide, "left")
    hide_hud()
end, { help = "Hide the Phantom Drugs panel/HUD" })
