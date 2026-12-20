-- Phantom Drugs configuration. Edit, then `restart phantomdrugs`
-- in the server console.
-- Created by BlckPhantom
--
-- Spots ship EMPTY on purpose: no invented coordinates. An admin
-- stands where a buyer or dealer should be and runs
-- /drugspot add buyer [name]  or  /drugspot add dealer [name].
Config = {
    -- Framework: where drugs and money live.
    -- "auto"       = XEL mode if the XEL framework
    --                (xel_core) is running, standalone
    --                otherwise (default).
    -- "xel"        = always XEL: drugs are real items in
    --                XEL pockets (weed and coke are XEL's
    --                own items), dealer buys pay from
    --                xel_buy_account, buyer sales pay into
    --                xel_sell_account, toxicity rides on
    --                the character. Needs xel_core.
    -- "standalone" = never XEL: own stash and cash balance,
    --                even on an XEL server.
    framework = "auto",
    xel_buy_account = "cash",   -- cash, bank or dirty
    xel_sell_account = "dirty", -- cash, bank or dirty

    -- How players buy and sell at spots. Owner's choice:
    -- "both"     = press-E prompt/menu at spots AND the
    --              /buydrug and /selldrug commands (default).
    -- "press_e"  = press-E menu only. /buydrug and /selldrug
    --              answer with a short "press E" notice.
    --              /drugs, /usedrug and admin commands work.
    -- "commands" = commands only, no prompt or spot menu.
    --              /drugs shows a text panel instead of a menu.
    interaction_mode = "both",

    -- Key that opens a spot menu. Controller players use the
    -- accept action / A button either way.
    interact_key = "e",

    -- Key that opens your /drugs inventory menu anywhere.
    -- Set "" to turn the key off. Ignored in "commands" mode.
    use_key = "u",

    -- "phantom" = small smoked-glass HUD pill (default, falls
    -- back to text if the web page can't run). "text" = plain
    -- text pill. "off" = no HUD pill (notices still show).
    ui_style = "phantom",

    -- Cash, standalone mode only. In XEL mode money is XEL's
    -- (see xel_buy_account / xel_sell_account above).
    -- Other resources can read/add it with the cash/add_cash
    -- exports (see README).
    starting_cash = 100,

    -- How close (meters, flat map distance, height ignored) to
    -- a spot you must be, on foot, to buy or sell there.
    spot_range = 6,

    -- Show buyer/dealer spots as map markers. Off by default:
    -- most servers want spots found by word of mouth.
    show_spot_markers = false,
    marker_refresh_seconds = 10,

    -- Carry limits.
    max_carry_per_drug = 20,
    max_carry_total = 50,

    -- Most units one /buydrug or /selldrug command moves.
    max_trade_per_command = 10,

    -- Dealer stock: most units one player can buy per day
    -- (all drugs combined). 0 = unlimited.
    dealer_stock_per_player_per_day = 20,

    -- Buyer behavior on a sale. Chances are 0 to 1.
    -- Refusal: buyer says no and won't deal with you for
    -- refusal_cooldown_seconds. Heat: a notice plus an
    -- optional screen effect only, by design - Phantom Drugs
    -- does not set wanted stars on players.
    buyer_refusal_chance = 0.15,
    refusal_cooldown_seconds = 60,
    heat_chance = 0.10,

    -- Toxicity 0-100+. Every dose adds the drug's tox.
    -- Mixing a different drug within mixing_window_seconds
    -- multiplies the added tox. Toxicity decays while online.
    toxicity_decay_per_minute = 2,
    mixing_window_seconds = 300,
    mixing_multiplier = 1.5,
    toxicity_warn_at = 60,    -- HUD turns amber, one warning
    toxicity_drain_at = 80,   -- health drains, HUD pulses red
    toxicity_lethal_at = 100, -- overdose death
    toxicity_drain_per_second = 1,

    -- Simulated armor pool cap. FasterMP has no armor API, so
    -- armor here is a server-tracked pool the client uses to
    -- restore health after a hit (see README for the limit).
    armor_max = 50,
    armor_poll_ms = 250,

    -- Death: lose this percent of each drug carried (rounded
    -- down per drug). drop_all_on_death = true loses all.
    -- Cash is kept. Toxicity and effects clear on death.
    lose_percent_on_death = 50,
    drop_all_on_death = false,

    -- Anti-spam: minimum seconds between buy/sell/use actions.
    action_cooldown_seconds = 0.5,

    -- How long help/list panels stay on screen.
    panel_seconds = 25,

    -- Optional screen effect/filter names, passed to
    -- screen.effect(name) / screen.filter(name) on the client
    -- when set. Calls are protected and empty = off (the safe
    -- default). Only set names you have verified work on your
    -- build - a wrong name simply does nothing.
    screen_effect_boost = "",
    screen_effect_heat = "",
    screen_filter_boost = "",

    -- Optional use animation: a verified dict + clip name for
    -- anim.play(dict, clip). Empty = no animation (default;
    -- no clip names are guessed for you).
    use_anim_dict = "",
    use_anim_clip = "",

    -- Fallback maximum health if the client can't read the
    -- real maximum. Only used to clamp heals.
    max_health_fallback = 200,

    -- The drugs. Enable/disable each one, tune every number.
    -- heal: instant health on use. armor: simulated pool added.
    -- regen_per_second: health back per second while the
    -- effect lasts (the "boost" - there is no real speed API,
    -- ped.set move has no effect yet). After duration_seconds,
    -- crash_seconds of crash_drain_per_second health loss.
    drug_order = { "weed", "cocaine", "meth", "heroin", "pills" },
    drugs = {
        weed = {
            label = "Weed", enabled = true,
            xel_item = "weed", -- XEL built-in item
            buy_price = 20, sell_min = 35, sell_max = 55,
            heal = 10, armor = 10, tox = 5,
            duration_seconds = 120, regen_per_second = 0.2,
            crash_seconds = 0, crash_drain_per_second = 0,
            effect_label = "Mellow",
        },
        cocaine = {
            label = "Cocaine", enabled = true,
            xel_item = "coke", -- XEL built-in item
            buy_price = 80, sell_min = 120, sell_max = 180,
            heal = 0, armor = 0, tox = 18,
            duration_seconds = 90, regen_per_second = 0.5,
            crash_seconds = 0, crash_drain_per_second = 0,
            effect_label = "Wired",
        },
        meth = {
            label = "Meth", enabled = true,
            xel_item = "meth", xel_weight = 50, -- grams
            buy_price = 60, sell_min = 150, sell_max = 240,
            heal = 0, armor = 0, tox = 30,
            duration_seconds = 120, regen_per_second = 0.8,
            crash_seconds = 60, crash_drain_per_second = 0.5,
            effect_label = "Tweaking",
        },
        heroin = {
            label = "Heroin", enabled = true,
            xel_item = "heroin", xel_weight = 50, -- grams
            buy_price = 90, sell_min = 140, sell_max = 210,
            heal = 25, armor = 25, tox = 40,
            duration_seconds = 120, regen_per_second = 0.3,
            crash_seconds = 60, crash_drain_per_second = 0.3,
            effect_label = "Nodding",
        },
        pills = {
            label = "Pills", enabled = true,
            xel_item = "pills", xel_weight = 20, -- grams
            buy_price = 15, sell_min = 25, sell_max = 45,
            heal = 15, armor = 0, tox = 8,
            duration_seconds = 60, regen_per_second = 0.1,
            crash_seconds = 0, crash_drain_per_second = 0,
            effect_label = "Loose",
        },
    },
}
