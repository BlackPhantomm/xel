-- Gestures: /emotes opens the menu, /e <name> plays one. Players never receive this file.

Config = {
	locale = nil, -- nil: the language of xel_core. Or a table of Config.text below: "en", "fr"
	menuKey = "", -- a key that opens the menu, such as "f5"; "": only the command
	stopKey = "x", -- ends the gesture. Walking ends it too
	recent = 6, -- how many of their last ones are at the top of the menu; 0: none
	hidden = {}, -- groups or names left out, such as { "smoke", "lie_passedout" }
}

Config.text = {
	en = {
		title = "Gestures",
		recent = "Last ones",
		search = "Search",
		searchLabel = "A word, such as dance or phone",
		nothing = "No gesture has that in its name.",
		unknown = "No gesture is called {name}. /emotes shows them all.",
		stop = "Stop",
		busy = "Not now.",
		inCar = "Not in a vehicle.",
		old = "Your version of FasterMP can't play gestures.",
		plain = "Simple",
		helpMenu = "The menu of gestures",
		helpPlay = "Play a gesture by its name; stop ends it",
		groups = {
			attitude = "Standing",
			dance = "Dances",
			ground = "Sitting on the ground",
			lying = "Lying down",
			kneel = "Kneeling",
			seat = "Sitting on something",
			lean = "Leaning",
			smoke = "Drinking and smoking",
			phone = "Phone and photos",
			workout = "Working out",
			work = "Working",
		},
	},
	fr = {
		title = "Animations",
		recent = "Les dernières",
		search = "Chercher",
		searchLabel = "Un mot, comme danse ou téléphone",
		nothing = "Aucune animation n'a ça dans son nom.",
		unknown = "Aucune animation ne s'appelle {name}. /emotes les montre toutes.",
		stop = "Arrêter",
		busy = "Pas maintenant.",
		inCar = "Pas dans un véhicule.",
		old = "Votre version de FasterMP ne sait pas jouer d'animations.",
		plain = "Simple",
		helpMenu = "Le menu des animations",
		helpPlay = "Jouer une animation par son nom ; stop l'arrête",
		groups = {
			attitude = "Debout",
			dance = "Danses",
			ground = "Assis par terre",
			lying = "Allongé",
			kneel = "À genoux",
			seat = "Assis sur quelque chose",
			lean = "Appuyé",
			smoke = "Boire et fumer",
			phone = "Téléphone et photos",
			workout = "Sport",
			work = "Travail",
		},
	},
}
