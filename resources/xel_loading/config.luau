-- Settings of xel_loading. `restart xel_loading` after a change: players see it the next
-- time they join.

Config = {
	locale = nil, -- nil: the language of xel_core. Or a table of Config.text below: "en", "fr"

	-- The logo, the clip and the song: files of this folder that resource.toml's `files` lists
	-- too, or "" for none. The logo shows in the middle until the clip plays. Alone, with nothing
	-- to watch or hear, it goes by itself once the game is ready. The clip plays without its own
	-- sound, in a loop. With none of them, and no clip in parts (tools/loading-clip.mjs), there
	-- is no loading screen.
	logo = "ui/logo.svg", -- XEL's. Or yours: "media/logo.png"
	video = "", -- "media/clip.webm"
	music = "", -- "media/song.ogg"

	fit = "cover", -- "cover": the clip fills the screen, its edges cut. "contain": all of it, with bars
	dim = 0.2, -- how much darker the clip is, from 0 to 1, so that the words read on it
	volume = 0.5, -- of the song, from 0 to 1, the first time; each player's own after that
	quiet = 300, -- metres above the street the camera waits while the screen shows, so that the
	-- game's people and cars aren't heard under the song: no script can mute the game. 0: heard
	arrive = 5, -- seconds from Enter to the game, in one shot: the clip dissolves, the music drifts
	-- off, the camera comes down from above. 10 at most; 0: a short fade
	countdown = 0, -- 0: the screen stays, in a loop, until the player presses Enter. More: it goes by
	-- itself that many seconds after the game is ready, and a button lets them keep watching
	most = 120, -- seconds at most before the way in shows, even if the game hasn't said it is ready
}

-- What players read: the words in the corner, and the tooltips of the buttons.
Config.text = {
	en = {
		loading = "Loading",
		ready = "Ready",
		enter = "Enter",
		keep = "Keep watching, in a loop", -- the loop button's tooltip
		play = "Play",
		pause = "Pause",
		mute = "Mute",
		unmute = "Sound on",
		volume = "Volume",
		sound = "Click for sound",
	},
	fr = {
		loading = "Chargement",
		ready = "Prêt",
		enter = "Entrer",
		keep = "Continuer à regarder, en boucle",
		play = "Lecture",
		pause = "Pause",
		mute = "Couper le son",
		unmute = "Remettre le son",
		volume = "Volume",
		sound = "Cliquez pour le son",
	},
}
