-- Staff groups, lowest first. A group has the permissions of those below it.
-- "command.*" matches every command of the core. Scripts can ask for any name:
-- player:can("police.armoury").
-- The server's own admins (admins.txt) always have the last group.

Config.groups = {
	{ name = "user", label = "Player", permissions = {} },
	{
		name = "helper",
		label = "Helper",
		permissions = { "command.playerinfo", "command.revive", "command.heal", "command.tpto", "command.admin" },
	},
	{
		name = "mod",
		label = "Moderator",
		permissions = { "command.wp", "command.repair", "command.tphere", "command.broadcast", "command.openinv", "command.vehicleinfo", "command.impound", "command.dv" },
	},
	{
		name = "admin",
		label = "Admin",
		permissions = { "command.*" },
	},
	{ name = "owner", label = "Owner", permissions = { "*" } },
}
