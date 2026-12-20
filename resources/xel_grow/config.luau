-- Settings of xel_grow. `restart xel_grow` after a change. Plants and stations already in the world stay, and follow
-- the new numbers from then on.

Config = {
	locale = nil, -- nil: the language of xel_core. Or a table of Config.text below: "en", "fr"

	reach = 2, -- metres from a plant or a station to use it
	pause = 1, -- seconds between two actions of the same player
	tick = 15, -- seconds between two looks at every plant: their stage, their prompt
	ahead = 0.7, -- metres in front of the player where a plant or a station is put
	down = 0.92, -- metres from where the server measures a player (the waist) to the ground

	-- Limits. A character may own this many plants and this many stations; no more than `area.most` plants within
	-- `area.radius` metres of a new one, whoever owns them; nothing closer than `spacing` to another (the platform mixes up
	-- two objects of one model nearer than 2 m); and no more than `most` plants and stations on the whole server.
	perPlayer = { plants = 6, stations = 2 },
	area = { radius = 25, most = 15 },
	spacing = 2,
	most = 400,

	-- Who else may harvest a ripe plant or take what a station has made: true, anyone (the owner is told); false, only
	-- the owner.
	steal = true,

	-- The police, and other jobs of these types, seize plants and stations: on their job menu, and in the menu of the
	-- object itself. With `keep`, what was ripe or ready goes into their pockets, as evidence.
	police = { types = { "law" }, grade = 0, ms = 5000, keep = true },

	-- Where the money of a sale goes: "cash", "bank" or "dirty".
	account = "dirty",
	-- What sales take off a price, for everyone, in percent of it, each one sold; how low it can go, in percent; and how
	-- many sold are forgotten each minute.
	market = { drop = 1, lowest = 50, back = 3 },
}

-- What grows. Times are on the server's clock: a plant grows while nobody is near, and while the server is off it
-- doesn't. `minutes` from seed to harvest with water all along; water and feed go down by so much an hour; without
-- water it doesn't grow, and loses `dry` health an hour (it dies at 0); with water it gets back `heal` an hour.
-- Feed makes it grow `boost` times faster. Ripe, it waits `ripeHours` for the harvest, then withers.
-- `yield`: how many come of a plant, from the worst care to the best; `purity` likewise, in percent.
-- `stages`: from which share of its growth it shows which model. Model numbers are 16 hex digits.
Config.plants = {
	weed = {
		seed = "weed_seed", -- the item one plants
		pot = "grow_pot", -- also used up when planting. nil: straight in the ground
		gives = "weed_bud", -- what the harvest is
		minutes = 90,
		water = 50, -- an hour
		feed = 25,
		dry = 30,
		heal = 10,
		boost = 1.25,
		ripeHours = 24,
		yield = { 4, 10 },
		purity = { 30, 95 },
		-- PLACEHOLDERS: names from the game's files, hashed; none seen in the game yet. Check each with the bench.
		stages = {
			{ at = 0, model = "31a71162394a25e5" }, -- prop_am_pot_01a: a pot of earth
			{ at = 0.2, model = "290fe13d5d3a90a4" }, -- veg_pot_cannabis_sml_01
			{ at = 0.55, model = "48e87822aba27a82" }, -- veg_pot_cannabis_int_01
			{ at = 1, model = "8d447cdc266049c5" }, -- veg_pot_cannabis_int_02: ripe
		},
		dead = "af1a209360ae2bce", -- veg_debris_cannabis_01
	},
}

-- What one gives a plant: the item, and how much of the need it fills.
Config.care = {
	water = { item = "grow_water", amount = 100, ms = 3000 },
	feed = { item = "grow_fertiliser", amount = 100, ms = 3000 },
}

-- Stations: an item that is put down where the player stands, and makes one thing out of another in time. `takes` one
-- of an item for `gives` of another, up to `most` at once, in `minutes`. The purity of what comes out is that of what
-- went in. `model`: a PLACEHOLDER as above.
Config.stations = {
	rack = {
		item = "grow_rack",
		takes = "weed_bud",
		gives = "weed",
		per = 2, -- of `gives` for each one of `takes`
		most = 40,
		minutes = 30,
		model = "2466f99dc4a79874", -- prop_am_workbench_wood_01a
	},
}

-- How long the bars are, in thousandths of a second.
Config.ms = { plant = 4000, harvest = 5000, pull = 3000, place = 3000, load = 3000, collect = 3000 }

-- The game's own gestures meanwhile: {dictionary, clip}. nil: none.
Config.gestures = {
	plant = { "ambient@scenarios@kneel@hammer@ground@male_a@average@base", "base" },
	water = { "ambient@scenarios@stand@hose@driveway@male_a@average@base", "base" },
	harvest = { "ambient@scenarios@kneel@hammer@ground@male_a@average@base", "base" },
	station = { "ambient@scenarios@stand@clean@table@male_a@average@base", "base" },
}

-- What the supplier sells (place type grow_supplier), and the account it takes.
Config.supplier = {
	account = "cash",
	items = {
		{ name = "weed_seed", price = 40 },
		{ name = "grow_pot", price = 15 },
		{ name = "grow_water", price = 4 },
		{ name = "grow_fertiliser", price = 12 },
		{ name = "grow_rack", price = 450 },
	},
}

-- What the buyer pays (place type grow_buyer) for one, at 100 % purity. Less pure, less: at 0 % it pays `floor` percent
-- of the price.
Config.buyer = {
	floor = 30,
	prices = { weed = 30 },
}

-- The items this resource makes, with their weight in grams. Their names are in Config.text.
Config.items = {
	weed_seed = { weight = 5 },
	grow_pot = { weight = 1200 },
	grow_water = { weight = 1000 },
	grow_fertiliser = { weight = 500 },
	weed_bud = { weight = 20 },
	grow_rack = { weight = 6000, stack = false },
}

-- What players read. {words in braces} are filled in: keep them as they are.
Config.text = {
	en = {
		-- Prompts on the objects, and their names
		plant = "Cannabis plant",
		rack = "Drying table",
		promptLook = "Look at the plant",
		promptWater = "Water the plant",
		promptHarvest = "Harvest the plant",
		promptDead = "Clear the dead plant",
		promptStation = "Use the drying table",
		promptReady = "Take the dried weed",
		-- The menu of a plant
		status = "Grown {growth}% · Water {water}% · Feed {feed}% · Health {health}%",
		ripe = "Ripe: about {count} to harvest.",
		deadStatus = "Dead.",
		owner = "Yours.",
		notOwner = "Somebody else's.",
		water = "Water it",
		feed = "Feed it",
		harvest = "Harvest it",
		pull = "Pull it out",
		seize = "Seize it",
		remove = "Remove it (staff)",
		needItem = "You need: {item}",
		-- Bars
		planting = "Planting",
		watering = "Watering",
		feeding = "Feeding",
		harvesting = "Harvesting",
		pulling = "Pulling it out",
		seizing = "Seizing",
		setting = "Setting it up",
		loading = "Laying it out",
		collecting = "Taking it",
		packing = "Packing it up",
		-- What they are told
		planted = "Planted. Water it now and then.",
		placed = "Set up.",
		watered = "Watered.",
		fed = "Fed.",
		harvested = "You harvest {count} × {item}.",
		pulled = "Gone.",
		seized = "Seized.",
		seizedGot = "Seized. {count} × {item} as evidence.",
		removed = "Removed.",
		stolen = "Somebody harvested one of your plants.",
		stolenStation = "Somebody emptied one of your drying tables.",
		seizedYours = "The police took one of your plants or tables.",
		notRipe = "It isn't ripe yet.",
		notYours = "That isn't yours.",
		tooMany = "You have {count} already. That's as many as you may have.",
		crowded = "There are too many plants around here.",
		tooClose = "Too close to something else. Move a little.",
		full = "There is no room for more on this server.",
		cantHere = "You can't do that here.",
		unable = "You can't do that like this.",
		busy = "Someone is busy with it.",
		slowDown = "One moment.",
		walkedAway = "You walked away.",
		stopped = "You stopped.",
		pocketsFull = "Your pockets are full. Make room first.",
		gone = "It isn't there any more.",
		failed = "That didn't work. Look before trying again.",
		noProps = "It's there, but this server can't show it yet.",
		-- Stations
		stationStatus = "{count} × {item} drying: ready in {minutes} min.",
		stationReadyStatus = "Ready: {count} × {item}.",
		stationEmpty = "Empty. It takes {item}: {count} at most, for {minutes} min.",
		load = "Lay out {item}",
		loadPick = "Which {item}?",
		purityRow = "Purity {purity}%",
		howMany = "How many",
		collect = "Take {count} × {item}",
		pack = "Pack it up",
		loaded = "Laid out. Ready in {minutes} min.",
		collected = "You take {count} × {item}.",
		packed = "Packed up.",
		notEmpty = "Empty it first.",
		nothingToLoad = "You have no {item}.",
		-- Shops
		supplier = "Garden supplies",
		supplierPrompt = "Buy supplies",
		buyer = "Buyer",
		buyerPrompt = "Sell",
		bought = "Bought for {price}.",
		cantBuy = "Not bought: {reason}",
		sellAll = "Sell everything",
		each = "{price} each",
		sold = "Sold for {price}.",
		nothing = "Come back with something to sell.",
		lower = "The price has just gone down. Look again.",
		saleReason = "A sale",
		-- /grow
		mine = "Your plants and tables",
		none = "You have none.",
		away = "{distance} m away",
		-- The police
		seizeAction = "Seize a plant or a table",
		useAction = "The plant or table here",
		nothingHere = "No plant or table here.",
		nothingNear = "Nothing to seize here.",
		items = {
			weed_seed = { "Cannabis seed", "Plant it, in a pot." },
			grow_pot = { "Plant pot", "With its earth." },
			grow_water = { "Water jug", "Five litres, for plants." },
			grow_fertiliser = { "Fertiliser", "Plants grow faster with it." },
			weed_bud = { "Cannabis buds", "Fresh. Dry them first." },
			grow_rack = { "Drying table", "Put it down, lay buds out on it." },
		},
	},
	fr = {
		plant = "Plant de cannabis",
		rack = "Table de séchage",
		promptLook = "Regarder le plant",
		promptWater = "Arroser le plant",
		promptHarvest = "Récolter le plant",
		promptDead = "Enlever le plant mort",
		promptStation = "Utiliser la table de séchage",
		promptReady = "Prendre l'herbe séchée",
		status = "Pousse {growth} % · Eau {water} % · Engrais {feed} % · Santé {health} %",
		ripe = "Mûr : environ {count} à récolter.",
		deadStatus = "Mort.",
		owner = "À vous.",
		notOwner = "À quelqu'un d'autre.",
		water = "L'arroser",
		feed = "Lui donner de l'engrais",
		harvest = "Le récolter",
		pull = "L'arracher",
		seize = "Le saisir",
		remove = "L'enlever (staff)",
		needItem = "Il vous faut : {item}",
		planting = "Plantation",
		watering = "Arrosage",
		feeding = "Engrais",
		harvesting = "Récolte",
		pulling = "Arrachage",
		seizing = "Saisie",
		setting = "Installation",
		loading = "Vous étalez",
		collecting = "Vous prenez",
		packing = "Vous rangez",
		planted = "Planté. Arrosez-le de temps en temps.",
		placed = "Installée.",
		watered = "Arrosé.",
		fed = "Engrais donné.",
		harvested = "Vous récoltez {count} × {item}.",
		pulled = "Enlevé.",
		seized = "Saisi.",
		seizedGot = "Saisi. {count} × {item} comme pièces à conviction.",
		removed = "Enlevé.",
		stolen = "Quelqu'un a récolté un de vos plants.",
		stolenStation = "Quelqu'un a vidé une de vos tables de séchage.",
		seizedYours = "La police a pris un de vos plants ou une de vos tables.",
		notRipe = "Il n'est pas encore mûr.",
		notYours = "Ce n'est pas à vous.",
		tooMany = "Vous en avez déjà {count}. C'est le maximum.",
		crowded = "Il y a trop de plants par ici.",
		tooClose = "Trop près d'autre chose. Décalez-vous un peu.",
		full = "Plus de place sur ce serveur.",
		cantHere = "Vous ne pouvez pas faire ça ici.",
		unable = "Vous ne pouvez pas faire ça comme ça.",
		busy = "Quelqu'un s'en occupe déjà.",
		slowDown = "Un instant.",
		walkedAway = "Vous vous êtes éloigné.",
		stopped = "Vous arrêtez.",
		pocketsFull = "Vos poches sont pleines. Faites d'abord de la place.",
		gone = "Ce n'est plus là.",
		failed = "Ça n'a pas marché. Vérifiez avant de réessayer.",
		noProps = "C'est là, mais ce serveur ne peut pas encore le montrer.",
		stationStatus = "{count} × {item} en séchage : prêt dans {minutes} min.",
		stationReadyStatus = "Prêt : {count} × {item}.",
		stationEmpty = "Vide. Elle prend {item} : {count} au plus, pour {minutes} min.",
		load = "Étaler : {item}",
		loadPick = "Quel {item} ?",
		purityRow = "Pureté {purity} %",
		howMany = "Combien",
		collect = "Prendre {count} × {item}",
		pack = "La ranger",
		loaded = "Étalé. Prêt dans {minutes} min.",
		collected = "Vous prenez {count} × {item}.",
		packed = "Rangée.",
		notEmpty = "Videz-la d'abord.",
		nothingToLoad = "Vous n'avez pas de {item}.",
		supplier = "Jardinerie",
		supplierPrompt = "Acheter des fournitures",
		buyer = "Acheteur",
		buyerPrompt = "Vendre",
		bought = "Acheté pour {price}.",
		cantBuy = "Pas acheté : {reason}",
		sellAll = "Tout vendre",
		each = "{price} pièce",
		sold = "Vendu pour {price}.",
		nothing = "Revenez avec quelque chose à vendre.",
		lower = "Le prix vient de baisser. Regardez de nouveau.",
		saleReason = "Une vente",
		mine = "Vos plants et vos tables",
		none = "Vous n'en avez aucun.",
		away = "à {distance} m",
		seizeAction = "Saisir un plant ou une table",
		useAction = "Le plant ou la table ici",
		nothingHere = "Pas de plant ni de table ici.",
		nothingNear = "Rien à saisir ici.",
		items = {
			weed_seed = { "Graine de cannabis", "À planter, dans un pot." },
			grow_pot = { "Pot de fleurs", "Avec sa terre." },
			grow_water = { "Bidon d'eau", "Cinq litres, pour les plantes." },
			grow_fertiliser = { "Engrais", "Les plantes poussent plus vite avec." },
			weed_bud = { "Têtes de cannabis", "Fraîches. À faire sécher." },
			grow_rack = { "Table de séchage", "À poser, pour y étaler les têtes." },
		},
	},
}
