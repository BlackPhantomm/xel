-- English. To add a language, copy this file, change the two letters below, add it
-- to `server_scripts` in resource.toml and set Config.locale. A text you leave out
-- falls back to English. {words in braces} are filled in: keep them.
-- The "ui." ones are the interface's (the list is in ui/main.js). A `names` table gives
-- items, jobs and grades their names in your language: see fr.luau.

Locales = Locales or {}

Locales.en = {
	announce = "Announcement",

	["item.gave"] = "You gave {count} {item} to {name}.",
	["item.got"] = "{name} gave you {count} {item}.",
	["cash.gave"] = "You gave {amount} to {name}.",
	["cash.got"] = "{name} gave you {amount}.",

	["need.hunger"] = "You are getting hungry.",
	["need.thirst"] = "You are getting thirsty.",
	["need.empty"] = "You need to eat and drink.",

	["salary.paid"] = "Salary from {job}: {amount}.",
	["salary.unpaid"] = "{job} can't pay your salary.",

	["vehicle.unknown"] = "No vehicle is called \"{name}\". The names are in config/vehicles.luau.",
	["vehicle.close"] = "No vehicle is called \"{name}\". Close to it: {list}.",
	["dv.garage"] = "{label} is back in its garage ({garage}).",
	["dv.gone"] = "The car is taken away.",
	["dv.getOut"] = "It goes when everyone is out.",

	["death.fee"] = "The hospital charged you {amount}.",
	["weapon.blocked"] = "That weapon isn't in your pockets: it does nothing here.",

	["char.not_now"] = "You can't change character now. Use /logout first.",
	["char.help"] = "/char <number> to play one, /char new First Last YYYY-MM-DD m (or f) for a new one.",

	["error.not_enough_money"] = "Not enough money.",
	["error.account_full"] = "That account can't hold more.",
	["error.unknown_account"] = "No such account: cash, bank or dirty.",
	["error.invalid_amount"] = "That isn't a valid amount.",
	["error.same_person"] = "That is you.",
	["error.not_enough_items"] = "There aren't that many.",
	["error.too_heavy"] = "Too heavy.",
	["error.no_room"] = "No room for that.",
	["error.unknown_item"] = "No such item.",
	["error.unknown_job"] = "No such job.",
	["error.unknown_gang"] = "No such gang.",
	["error.unknown_grade"] = "That grade doesn't exist there.",
	["error.unknown_group"] = "No such group.",
	["error.unknown_model"] = "That is neither the name nor the hash of a vehicle.",
	["error.unknown_society"] = "No such company account.",
	["error.unknown_weapon"] = "That weapon can't be used.",
	["error.weapons_off"] = "Weapons are switched off on this server.",
	["error.not_in_car"] = "Not while you are in a vehicle.",
	["error.too_far"] = "Too far away.",
	["error.not_allowed"] = "That isn't for you.",
	["error.not_found"] = "Not found.",
	["error.offline"] = "They aren't here.",
	["error.is_down"] = "Not while down.",
	["error.impounded"] = "That vehicle is impounded.",
	["error.already_out"] = "That vehicle is already out.",
	["error.too_many_out"] = "You already have a vehicle out.",
	["error.no_space"] = "No room to bring it out here. Move a little and try again.",
	["error.not_in_vehicle"] = "Sit in the vehicle first.",
	["error.not_driver"] = "Only the driver can do that.",
	["error.not_owned"] = "That vehicle has no papers.",
	["error.not_impounded"] = "That vehicle isn't impounded.",
	["error.plate_taken"] = "That plate is taken.",
	["error.invalid_plate"] = "A plate is 2 to 8 letters and digits.",
	["error.name_taken"] = "That name is taken for this type.",
	["error.invalid_place"] = "That isn't a valid place.",
	["error.in_config"] = "That one is in config/places.luau: change it there.",
	["error.not_out"] = "That vehicle isn't out.",
	["error.invalid_radius"] = "That radius isn't valid: 0.5 to 50 metres.",
	["error.cuffed"] = "Not with your hands cuffed.",
	["error.occupied"] = "Somebody is in it.",
	["error.no_car"] = "No car here. Sit in it, or stand next to an empty one that has papers.",
	["error.busy"] = "Try again in a moment.",
	["error.database"] = "The server can't reach its database. Try again in a moment.",
	["error.failed"] = "Something went wrong. The server's log says what.",
	["error.timeout"] = "No answer. Try again.",

	["error.story"] = "This server is for free roam. Leave story mode to play here.",
	["error.in_use"] = "That character is already being played.",
	["error.no_slot"] = "You have no free slot for another character.",
	["error.name"] = "A name is 2 to 24 letters, with no digits or symbols.",
	["error.dob"] = "Give a real date of birth, aged {min} to {max}.",
	["error.nationality"] = "Give a nationality.",
	["error.form"] = "Fill in every field.",
	["error.model"] = "Choose a look.",
}
