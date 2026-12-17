-- Settings of xel_mechanic. `restart xel_mechanic` after a change. What there is to fit, and its price, is in parts.luau.

Config = {
	locale = nil, -- nil: the language of xel_core. Or a table of Config.text below: "en", "fr"
	jobs = "mechanic", -- type of the jobs (xel_core/config/jobs.luau) that do this work
	bay = 12, -- metres around the workshop where a vehicle is in the bay
	distance = 25, -- metres from the workshop: further away, the mechanic or the client has left
	accounts = { "cash", "bank" }, -- how a client may pay, in the order shown
	wait = 90, -- seconds the client has to answer a quote
	ms = 8000, -- how long the mechanic works once the client has said yes

	-- What a repair costs. Each thing that is broken adds to it.
	repair = { base = 100, body = 900, window = 60, door = 120 }, -- body: for a body that is all gone

	labour = { min = 0, max = 2000, usual = 100, step = 50 }, -- what the mechanic asks for the work, on top

	-- Where the client's money goes. Parts and repairs have to be bought: `supplier` percent of their price leaves the
	-- server. Of what is left, labour included, `company` percent go to the company account, the rest to the mechanic.
	money = { supplier = 40, company = 50, account = "bank" },

	-- Parts the job sheet has no name for, in a drawer of their own. Turn it on to find out what they are, then
	-- give them a line in parts.luau.
	unnamed = { enabled = false, price = 250 },

	learn = 20, -- seconds between two looks at the vehicles around, to learn new parts. 0: never
	naming = "mechanic.colours", -- permission to say which colour a paint is. Bosses of the company may too
}

-- The colours a paint can be said to have: name, then how it is drawn.
Config.palette = {
	{ "black", "#0d0e10" }, { "charcoal", "#1f1f1f" }, { "grey", "#6d7276" }, { "silver", "#b9bec2" }, { "white", "#f2f3f1" }, { "cream", "#e6dcbc" },
	{ "yellow", "#f2c019" }, { "orange", "#e8701a" }, { "red", "#c8202a" }, { "burgundy", "#57171e" }, { "pink", "#e58aa8" }, { "purple", "#5d3585" },
	{ "navy", "#16264a" }, { "blue", "#1f5fb8" }, { "sky", "#7fb6dd" }, { "turquoise", "#1f9c9a" }, { "lime", "#93c02c" }, { "green", "#2d7d3f" },
	{ "forest", "#18402a" }, { "gold", "#b3903f" }, { "bronze", "#7b5231" }, { "brown", "#432b1e" },
}

-- What players read. {words in braces} are filled in: keep them as they are.
Config.text = {
	en = {
		empty = "No vehicle in the bay. Its driver has to stop here and stay at the wheel.",
		which = "Which vehicle?",
		busyCar = "Somebody is already working on it.",
		busyClient = "{name} is with another mechanic.",
		slowDown = "One moment.",
		asking = "You offer {name} to look at the vehicle.",
		offerTitle = "{name}, mechanic",
		offer = "offers to look at your vehicle. Nothing is paid before you have seen a total and said yes.",
		declined = "{name} doesn't want to.",
		accepted = "{name} looks at your vehicle. Stay close.",
		noPage = "Your game can't show the job sheet. Please update FasterMP.",
		papers = "Plate {plate}",
		noPapers = "No papers",

		old = "The game at the wheel can't change parts. FasterMP has to be updated.",
		noCar = "Nobody is at the wheel any more.",
		moving = "The vehicle has to stand still.",
		cant = "That can't be done on this vehicle now.",
		other = "Only {name} or you may sit at the wheel during the work.",
		needDriver = "{name} or you must be at the wheel to finish.",
		refusedPart = "This vehicle doesn't take it.",
		again = "Wait until the part is on.",
		nothing = "There is nothing to bill yet.",

		quoteTitle = "{name}: {price}",
		quoteHelp = "Paid once the work is done",
		line = "{part}: {what}",
		labour = "Labour",
		repair = "Repair",
		cash = "Pay in cash",
		bank = "Pay by bank",
		no = "{name} said no.",
		gone = "That quote isn't good any more.",
		agreed = "{name} agreed. Stay close, and leave the vehicle where it is.",
		working = "Working on the vehicle",
		stopped = "The work was stopped. Nobody was paid.",
		failed = "The work couldn't be finished. Nobody was paid.",
		cantPay = "{name} couldn't pay.",
		noMoney = "You couldn't pay. Nothing was taken.",
		unsure = "No answer about the payment. Check your money, and tell the staff if some is missing.",
		paid = "The work is done. You paid {price}.",
		repairBack = "The repair didn't work: you got {price} back.",
		earned = "{amount} for your work.",
		done = "Done, and paid: {price}.",
		reason = "Workshop",
		backReason = "Workshop: money back",
		companyReason = "Work by {name}",

		overSelf = "You have left the workshop. The work is over.",
		overClientSelf = "You went too far from your vehicle: the work is over.",
		overMechanic = "The mechanic has gone. Your vehicle gets its own parts back.",
		overClient = "{name} has gone. The work is over.",
		overCar = "The vehicle has left the bay. The work is over.",
		overCarClient = "Your vehicle left the bay: it gets its own parts back.",
		overEnd = "The mechanic gives you your vehicle back as it was.",
		namedColour = "Noted: {colour}.",

		drawers = { repair = "Repairs", paint = "Paint", wheels = "Wheels", body = "Bodywork", inside = "Interior", unnamed = "Unnamed" },
		parts = {
			primary = "Main paint", secondary = "Second paint", third = "Third paint", accent = "Accent", livery = "Livery", livery2 = "Livery, second layer", liveryRoof = "Roof livery",
			rims = "Rims", rimCenter = "Rim centre", rimLip = "Rim lip", tyres = "Tyres", tread = "Tread", compound = "Compound", calipers = "Calipers", calipersRear = "Rear calipers", caliperSticker = "Caliper lettering", discs = "Brake discs", suspension = "Suspension",
			bonnet = "Bonnet", bumperFront = "Front bumper", bumperFrontDetail = "Front bumper trim", splitter = "Splitter", bumperRear = "Rear bumper", diffuser = "Diffuser", boot = "Boot", doors = "Doors", handles = "Door handles", wings = "Wings", skirts = "Side skirts", skirtDetail = "Skirt trim", mirrors = "Mirrors", mirrorDetail = "Mirror trim", softtop = "Soft top", badge = "Badge", plate = "Plate",
			dashboard = "Dashboard", dashLower = "Lower dashboard", steering = "Steering wheel", steeringCenter = "Wheel centre", steeringDetail = "Wheel trim", seatCenter = "Seat centre", seatInner = "Seat sides", seatBack = "Seat back", doorUpper = "Upper door", doorMiddle = "Middle door", doorLower = "Lower door", doorCard = "Door panel", carpet = "Carpet", mats = "Mats", piping = "Piping", stitching = "Stitching", pedals = "Pedals", speakers = "Speakers", belts = "Seat belts",
			unnamed = "Part {slot}",
		},
		colours = { black = "Black", charcoal = "Charcoal", grey = "Grey", silver = "Silver", white = "White", cream = "Cream", yellow = "Yellow", orange = "Orange", red = "Red", burgundy = "Burgundy", pink = "Pink", purple = "Purple", navy = "Navy", blue = "Blue", sky = "Sky blue", turquoise = "Turquoise", lime = "Lime", green = "Green", forest = "Dark green", gold = "Gold", bronze = "Bronze", brown = "Brown" },
		page = {
			sheet = "Job sheet", client = "Client: {name}", self = "You work for yourself", body = "Body", windows = "Windows broken", doors = "Doors broken",
			repairAll = "Repair everything", whole = "Nothing is broken", unread = "The state can't be read", own = "As it came", option = "No. {n}", unknown = "Colour not noted",
			none = "Nothing to fit here yet. The workshop learns parts from the vehicles that drive around: look again later.", noLooks = "The parts of this kind of vehicle can't be changed. It can be repaired.",
			wheel = "{name} is at the wheel and sees it live. The others see it once nobody sits inside.", wheelYou = "You are at the wheel and see it live. The others see it once nobody sits inside.", wheelNone = "Nobody inside: everyone around sees it.",
			fitting = "Fitting...", labour = "Labour", total = "Total", empty = "Nothing chosen", send = "Show the quote", waiting = "{name} is reading the quote", withdraw = "Take it back",
			fold = "Fold the sheet", ["end"] = "Undo and give back", sure = "Undo everything?", note = "Note its colour", colourTitle = "Which colour is it, on the vehicle?", cancel = "Back",
			hintDrawer = "drawer", hintMove = "line", hintChange = "change", hintSend = "quote", hintFold = "fold",
		},
	},
	fr = {
		empty = "Aucun véhicule dans l'atelier. La personne qui conduit doit s'arrêter ici et rester au volant.",
		which = "Quel véhicule ?",
		busyCar = "Quelqu'un travaille déjà dessus.",
		busyClient = "{name} est avec un autre mécanicien.",
		slowDown = "Un instant.",
		asking = "Vous proposez à {name} de regarder son véhicule.",
		offerTitle = "{name}, mécanique",
		offer = "propose de regarder votre véhicule. Rien n'est payé avant que vous ayez vu un total et dit oui.",
		declined = "{name} ne veut pas.",
		accepted = "{name} s'occupe de votre véhicule. Restez à côté.",
		noPage = "Votre jeu ne peut pas afficher la fiche de travail. Mettez FasterMP à jour.",
		papers = "Plaque {plate}",
		noPapers = "Sans papiers",

		old = "Le jeu de la personne au volant ne sait pas changer les pièces. Il faut mettre FasterMP à jour.",
		noCar = "Il n'y a plus personne au volant.",
		moving = "Le véhicule doit rester à l'arrêt.",
		cant = "C'est impossible sur ce véhicule pour le moment.",
		other = "Pendant le travail, seuls {name} ou vous pouvez être au volant.",
		needDriver = "{name} ou vous devez être au volant pour finir.",
		refusedPart = "Ce véhicule ne la prend pas.",
		again = "Attendez que la pièce soit posée.",
		nothing = "Il n'y a encore rien à facturer.",

		quoteTitle = "{name} : {price}",
		quoteHelp = "À payer une fois le travail fait",
		line = "{part} : {what}",
		labour = "Main-d'œuvre",
		repair = "Réparation",
		cash = "Payer en liquide",
		bank = "Payer par la banque",
		no = "{name} a dit non.",
		gone = "Ce devis n'est plus valable.",
		agreed = "{name} est d'accord. Restez à côté, et laissez le véhicule où il est.",
		working = "Travail sur le véhicule",
		stopped = "Le travail a été arrêté. Personne n'a été payé.",
		failed = "Le travail n'a pas pu être fini. Personne n'a été payé.",
		cantPay = "{name} n'a pas pu payer.",
		noMoney = "Vous n'avez pas pu payer. Rien n'a été pris.",
		unsure = "Pas de réponse pour le paiement. Vérifiez votre argent, et prévenez l'équipe s'il en manque.",
		paid = "Le travail est fini. Vous avez payé {price}.",
		repairBack = "La réparation n'a pas marché : {price} vous ont été rendus.",
		earned = "{amount} pour votre travail.",
		done = "Fini, et payé : {price}.",
		reason = "Atelier",
		backReason = "Atelier : remboursement",
		companyReason = "Travail de {name}",

		overSelf = "Vous avez quitté l'atelier. Le travail est terminé.",
		overClientSelf = "Vous êtes allé trop loin de votre véhicule : le travail est terminé.",
		overMechanic = "Plus de mécanicien à côté. Votre véhicule retrouve ses pièces.",
		overClient = "{name} n'est plus là. Le travail est terminé.",
		overCar = "Le véhicule a quitté l'atelier. Le travail est terminé.",
		overCarClient = "Votre véhicule a quitté l'atelier : il retrouve ses pièces.",
		overEnd = "Votre véhicule vous est rendu comme il était.",
		namedColour = "C'est noté : {colour}.",

		drawers = { repair = "Réparations", paint = "Peinture", wheels = "Roues", body = "Carrosserie", inside = "Intérieur", unnamed = "Sans nom" },
		parts = {
			primary = "Peinture principale", secondary = "Deuxième peinture", third = "Troisième peinture", accent = "Touches", livery = "Décor", livery2 = "Décor, deuxième couche", liveryRoof = "Décor du toit",
			rims = "Jantes", rimCenter = "Centre des jantes", rimLip = "Bord des jantes", tyres = "Pneus", tread = "Sculptures", compound = "Gomme", calipers = "Étriers", calipersRear = "Étriers arrière", caliperSticker = "Inscription des étriers", discs = "Disques de frein", suspension = "Suspension",
			bonnet = "Capot", bumperFront = "Pare-chocs avant", bumperFrontDetail = "Garniture du pare-chocs avant", splitter = "Lame avant", bumperRear = "Pare-chocs arrière", diffuser = "Diffuseur", boot = "Coffre", doors = "Portes", handles = "Poignées", wings = "Ailes", skirts = "Bas de caisse", skirtDetail = "Garniture des bas de caisse", mirrors = "Rétroviseurs", mirrorDetail = "Garniture des rétroviseurs", softtop = "Capote", badge = "Emblème", plate = "Plaque",
			dashboard = "Tableau de bord", dashLower = "Bas du tableau de bord", steering = "Volant", steeringCenter = "Centre du volant", steeringDetail = "Garniture du volant", seatCenter = "Centre des sièges", seatInner = "Côtés des sièges", seatBack = "Dos des sièges", doorUpper = "Haut des portes", doorMiddle = "Milieu des portes", doorLower = "Bas des portes", doorCard = "Panneaux des portes", carpet = "Moquette", mats = "Tapis", piping = "Passepoils", stitching = "Coutures", pedals = "Pédales", speakers = "Haut-parleurs", belts = "Ceintures",
			unnamed = "Pièce {slot}",
		},
		colours = { black = "Noir", charcoal = "Anthracite", grey = "Gris", silver = "Argent", white = "Blanc", cream = "Crème", yellow = "Jaune", orange = "Orange", red = "Rouge", burgundy = "Bordeaux", pink = "Rose", purple = "Violet", navy = "Bleu nuit", blue = "Bleu", sky = "Bleu ciel", turquoise = "Turquoise", lime = "Vert citron", green = "Vert", forest = "Vert foncé", gold = "Or", bronze = "Bronze", brown = "Marron" },
		page = {
			sheet = "Fiche de travail", client = "Client : {name}", self = "Vous travaillez pour vous", body = "Carrosserie", windows = "Vitres cassées", doors = "Portes abîmées",
			repairAll = "Tout réparer", whole = "Rien n'est cassé", unread = "L'état ne peut pas être lu", own = "D'origine", option = "N° {n}", unknown = "Couleur non notée",
			none = "Rien à poser ici pour l'instant. L'atelier apprend les pièces des véhicules qui roulent autour : revenez voir plus tard.", noLooks = "Les pièces de ce genre de véhicule ne se changent pas. Il peut être réparé.",
			wheel = "{name} est au volant et voit le résultat en direct. Les autres le voient quand il n'y a personne à bord.", wheelYou = "Vous êtes au volant et voyez le résultat en direct. Les autres le voient quand il n'y a personne à bord.", wheelNone = "Personne à bord : tout le monde autour voit le résultat.",
			fitting = "Pose en cours...", labour = "Main-d'œuvre", total = "Total", empty = "Rien de choisi", send = "Montrer le devis", waiting = "{name} lit le devis", withdraw = "Reprendre le devis",
			fold = "Replier la fiche", ["end"] = "Tout défaire et rendre", sure = "Tout défaire ?", note = "Noter sa couleur", colourTitle = "Quelle couleur est-ce, sur le véhicule ?", cancel = "Retour",
			hintDrawer = "tiroir", hintMove = "ligne", hintChange = "changer", hintSend = "devis", hintFold = "replier",
		},
	},
}
