# Staff groups

The file `resources/xel_core/config/permissions.luau`. `Config.groups` is the list of staff groups, lowest
first. A group has its own permissions and those of every group before it.

```lua
Config.groups = {
	{ name = "user", label = "Player", permissions = {} },
	{ name = "mod", label = "Moderator", permissions = { "command.revive", "command.heal", "command.tpto" } },
	{ name = "admin", label = "Admin", permissions = { "command.*" } },
	{ name = "owner", label = "Owner", permissions = { "*" } },
}
```

## Settings

| In a group | Type | What it does |
|---|---|---|
| `name` | string | What commands and scripts use |
| `label` | string | What people read |
| `permissions` | list | What the group adds |

## The default groups

| Group | What it adds |
|---|---|
| `user` | Nothing. Every new player has the first group of the list |
| `helper` | `/playerinfo`, `/revive`, `/heal`, `/tpto` |
| `mod` | `/tphere`, `/broadcast`, `/openinv`, `/vehicleinfo`, `/impound` |
| `admin` | `"command.*"`: every staff command. (`"place.*"` is there too; nothing uses it yet) |
| `owner` | `"*"`: everything |

## Permissions

- The permission of a command is `command.` and its name: `"command.setjob"`.
- `"command.*"` covers every name that starts with `command.`. `"*"` covers everything.
- Scripts may ask for names of their own, with [`player:can("vault.open")`](../server/player.md#can). Give such a
  name to a group here.

## Giving a group

`/setgroup <player> <group>`, in game or in the console. Nobody can give a group above their own.

The server's own admins (`admin add` in the console) may do everything, whatever their group, for as long as they are
admins.
