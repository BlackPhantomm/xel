-- Where each part sits on a vehicle, in the game's own numbers, and what is known from the start. The rest is
-- learnt while people play: see `learn` in server.luau.

-- The drawers of the job sheet, in order. slot: the game's number for that spot of a vehicle. A line shows when the
-- vehicle in the bay has such a spot and there is something else to put there. price: what one costs, else the
-- drawer's. colour: it can be given a colour to show. shared: the same paints are offered on every model.
-- The name of a line is in Config.text, under `parts`.
Drawers = {
	{ id = "paint", price = 400, parts = {
		{ id = "primary", slot = "fdb508cb", price = 900, colour = true, shared = true },
		{ id = "secondary", slot = "96853611", price = 600, colour = true, shared = true },
		{ id = "third", slot = "5a3d8325", colour = true, shared = true },
		{ id = "accent", slot = "32a87bf6", colour = true, shared = true },
		{ id = "livery", slot = "805d8f10", price = 1200 },
		{ id = "livery2", slot = "46268fee", price = 800 },
		{ id = "liveryRoof", slot = "673756c7", price = 500 },
	} },
	{ id = "wheels", price = 300, parts = {
		{ id = "rims", slot = "5fbd8e4d", price = 1500 },
		{ id = "rimCenter", slot = "ce34fe6b", colour = true },
		{ id = "rimLip", slot = "b3749b39", colour = true },
		{ id = "tyres", slot = "85be39be", price = 600 },
		{ id = "tread", slot = "892f1b11" },
		{ id = "compound", slot = "40665bb5", price = 800 },
		{ id = "calipers", slot = "e2f7859b", price = 500 },
		{ id = "calipersRear", slot = "c98dbea6", price = 500 },
		{ id = "caliperSticker", slot = "ddb76582", price = 100 },
		{ id = "discs", slot = "814a6407", price = 700 },
		{ id = "suspension", slot = "e6de018f", price = 1200 },
	} },
	{ id = "body", price = 350, parts = {
		{ id = "bonnet", slot = "ad04b881", colour = true },
		{ id = "bumperFront", slot = "c11ae5a", colour = true },
		{ id = "bumperFrontDetail", slot = "3c1ec8ff", colour = true },
		{ id = "splitter", slot = "3125cf57", colour = true },
		{ id = "bumperRear", slot = "18ec47fb", colour = true },
		{ id = "diffuser", slot = "40f88895", colour = true },
		{ id = "boot", slot = "8de64860", colour = true },
		{ id = "doors", slot = "e68e11f7", colour = true },
		{ id = "handles", slot = "35c7e31d", colour = true },
		{ id = "wings", slot = "6de8311a", colour = true },
		{ id = "skirts", slot = "52db7bf0", colour = true },
		{ id = "skirtDetail", slot = "77246eea", colour = true },
		{ id = "mirrors", slot = "d18aab9", colour = true },
		{ id = "mirrorDetail", slot = "624e5db0", colour = true },
		{ id = "softtop", slot = "5ea03f6e", colour = true },
		{ id = "badge", slot = "341c88ca", price = 80, colour = true },
		{ id = "plate", slot = "e6190438", price = 120 },
	} },
	{ id = "inside", price = 200, parts = {
		{ id = "dashboard", slot = "72c8fc3a", colour = true },
		{ id = "dashLower", slot = "568c4dc1", colour = true },
		{ id = "steering", slot = "578961cd", colour = true },
		{ id = "steeringCenter", slot = "85bcbeed", colour = true },
		{ id = "steeringDetail", slot = "3e6b7cf0", colour = true },
		{ id = "seatCenter", slot = "36cedde9", colour = true },
		{ id = "seatInner", slot = "59682587", colour = true },
		{ id = "seatBack", slot = "5d32dcec", colour = true },
		{ id = "doorUpper", slot = "4244d62e", colour = true },
		{ id = "doorMiddle", slot = "53a49ce6", colour = true },
		{ id = "doorLower", slot = "384c3aff", colour = true },
		{ id = "doorCard", slot = "34396d26", colour = true },
		{ id = "carpet", slot = "da607094", colour = true },
		{ id = "mats", slot = "7a2acf0", colour = true },
		{ id = "piping", slot = "33aa7c14", colour = true },
		{ id = "stitching", slot = "25a87527", colour = true },
		{ id = "pedals", slot = "2a8f6816", colour = true },
		{ id = "speakers", slot = "cdac6fc5", colour = true },
		{ id = "belts", slot = "d489479d", colour = true },
	} },
}

-- Seen on vehicles already: kit of a model -> slot -> what fits there.
Known = {
	any = { fdb508cb = { "7edeed60", "4d51534e" } }, -- paints seen on another model
	cedc489e = {
		["fdb508cb"] = { "3faff71e", "b65742df", "bf536a49", "ce57bbb", "e40a77de" },
		["96853611"] = { "5fa909bf", "7c979884", "a0789ad9", "b2fca22a", "d3d82152" },
		["5a3d8325"] = { "38e0f8b0", "a73bfcd", "c91cd6b8", "dbd07353", "fdcfc205" },
		["32a87bf6"] = { "493258f7", "68a5bcbc", "beeaae72", "cc64de5b", "ea3bd592", "eb60aa47", "f9fd95f8" },
		["805d8f10"] = { "3b1af5f8", "3c486a36", "53aa5d6b", "7c65e924", "99519785", "b96b3fab", "bfaa7da1" },
		["46268fee"] = { "c7db1db5", "cfc0f74a", "f1e07b5f" },
		["5fbd8e4d"] = { "1c2402be", "45acce15", "97f5bb7", "b2a8a80f", "e34300e9" },
		["85be39be"] = { "8f161808", "a240ea58", "e00aa295" },
		["892f1b11"] = { "8725995c", "96531eff", "be61967d", "d9d34d60" },
		["40665bb5"] = { "899a9b73", "a6231a8b" },
		["ddb76582"] = { "2ef615cb", "33f5a06c" },
		["3c1ec8ff"] = { "335984e0", "cf38e03f", "d4f3da06" },
		["3125cf57"] = { "c8d22fa9", "dc614cce", "f99325a2" },
		["77246eea"] = { "d238666f", "d83df27a", "e1d29a70" },
		["40f88895"] = { "630d6d22", "7469e84c", "f1cf0d89" },
		["d18aab9"] = { "184518a6", "fa62e35f" },
		["624e5db0"] = { "7f7ea21d", "8659f9d" },
		["341c88ca"] = { "a18c8936", "c90f0651" },
		["72c8fc3a"] = { "1f73b2e9", "4f1b49cc" },
		["568c4dc1"] = { "40344d62", "53796e68" },
		["578961cd"] = { "b6f9540b", "d3f3fba7" },
		["3e6b7cf0"] = { "ae515c3b", "b0b2d5dd", "b6b2da5d" },
		["36cedde9"] = { "aacce8a4", "d10fed8f" },
		["59682587"] = { "5d9df3ec", "b50a23fb", "e2463bd1", "f95b2eb3" },
		["4244d62e"] = { "3a9b58ea", "888220fe" },
		["53a49ce6"] = { "b8a8476e", "c5ac62aa" },
		["384c3aff"] = { "310bca53", "9d4bf146" },
		["25a87527"] = { "321f77dd", "4b4db495", "4ddc4470", "76463149", "7eefcfb1", "891a4de3", "ac07f380", "b9d98bc1" },
		["e6190438"] = { "d34c67", "fae7257c" },
		["e6de018f"] = { "1bf8da35", "5aac579b" },
	},
}

-- Paints whose colour is known: paint -> a name of Config.palette. The staff and the bosses add the others.
Colours = {
	["7edeed60"] = "charcoal",
	["4d51534e"] = "burgundy",
}
