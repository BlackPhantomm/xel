# Map icons

The game's own icons, by the names it knows them by. Give one to a kind of place in a script, or to a single place:

```lua
XEL.registerPlaceType("tattoos", {
	label = "Tattoo shop",
	prompt = "Get a tattoo",
	icon = "blip_store_tattoo",
}, function(player, place)
	player:notify(place.label)
end)
```

```text
/place set 12 icon blip_store_gun
```

::: warning Not on build 192
sixm doesn't let scripts choose an icon yet. Until it does, places are plain points, and the icons appear by themselves
with the version that has it.
:::

## Seen on the map

Read off the game's own map, and their names recovered from their hashes.

| Name | Hash | What it marks |
|---|---|---|
| `blip_ambient_atm` | `B3A91E6D` | Cash machine |
| `blip_ambient_bar` | `DA590E4C` | Small bar |
| `blip_ambient_bus_stop` | `99514BBE` | Bus stop |
| `blip_ambient_charge_station` | `9E25E68D` | Charging station |
| `blip_car` | `682549AA` | Your car |
| `blip_location_train_station` | `C55BD936` | Train station |
| `blip_store_bar` | `7602FCD1` | Bar |
| `blip_store_barber` | `93B89D7C` | Barber |
| `blip_store_clothes` | `3B82B0C7` | Clothes shop |
| `blip_store_convenience` | `48B01986` | Convenience store |
| `blip_store_electronics` | `51B0943E` | Electronics shop |
| `blip_store_food` | `881D1193` | Food |
| `blip_store_gas_station` | `6A226E4E` | Petrol station |
| `blip_store_gun` | `66DB6F9D` | Gun shop |
| `blip_store_pawn` | `6A1DF6AB` | Pawn shop |
| `blip_store_tattoo` | `B634C66C` | Tattoo shop |

These are on the map too, but nobody knows their names. Give the hash instead, with `0x` before it:
`7FEC961B` (the race flag), `202EDEDF`, `B728736B`, `E0269791`, `FBE40359`, `FD909795`.

## Known by name only

Found in a [public list of the game's names](https://github.com/NotHGM/gta6-hash-database), not seen on the map yet:
`blip_activity_racing_class_offroad`, `blip_activity_racing_class_street`, `blip_cash_bag`, `blip_cop`, `blip_enemy`,
`blip_friend`, `blip_pickup`, `blip_player`, `blip_siren`, `blip_taxi`, `blip_taxi_premium`.

## Find more

1. In the game, open the console (`F9`) near an icon and type `blipstyle list 40`: the game's blips around you, the
   nearest first, each with its `sprite`.
2. To see what a name or a hash looks like, type for instance `blipstyle blip_style_store:blip_store_gun`: it puts one on
   the map ahead of you. `blipstyle clear` removes it.

[Tell us](https://github.com/xel-framework/xel/issues) what you find, and it goes in the table.
