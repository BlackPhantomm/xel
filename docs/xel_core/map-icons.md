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
Scripts choose icons since build 193 of FasterMP. Before that, places are plain points.
:::

The 22 icons below were read off the game's own map. The game has more: they are added as they are found.
An empty frame means that the picture hasn't been taken yet.

## Shops

| | Name | What it marks | The game's own, zoomed out |
|---|---|---|---|
| <img src="../images/map-icons/none.svg" width="40" height="40" loading="lazy" alt="No picture yet"> | `blip_store_bar` | Bar | Small square |
| <img src="../images/map-icons/none.svg" width="40" height="40" loading="lazy" alt="No picture yet"> | `blip_ambient_bar` | Small bar | ? |
| <img src="../images/map-icons/blip_store_barber.webp" width="40" height="40" loading="lazy" alt="Barber"> | `blip_store_barber` | Barber | Picture |
| <img src="../images/map-icons/blip_store_clothes.webp" width="40" height="40" loading="lazy" alt="Clothes shop"> | `blip_store_clothes` | Clothes shop | Picture |
| <img src="../images/map-icons/blip_store_convenience.webp" width="40" height="40" loading="lazy" alt="Convenience store"> | `blip_store_convenience` | Convenience store | Small square |
| <img src="../images/map-icons/none.svg" width="40" height="40" loading="lazy" alt="No picture yet"> | `blip_store_electronics` | Electronics shop | Picture |
| <img src="../images/map-icons/blip_store_food.webp" width="40" height="40" loading="lazy" alt="Food"> | `blip_store_food` | Food | Small square |
| <img src="../images/map-icons/blip_store_gun.webp" width="40" height="40" loading="lazy" alt="Gun shop"> | `blip_store_gun` | Gun shop | Picture |
| <img src="../images/map-icons/none.svg" width="40" height="40" loading="lazy" alt="No picture yet"> | `blip_ambient_store_kiosk` | Kiosk | ? |
| <img src="../images/map-icons/blip_store_pawn.webp" width="40" height="40" loading="lazy" alt="Pawn shop"> | `blip_store_pawn` | Pawn shop | Picture |
| <img src="../images/map-icons/blip_store_tattoo.webp" width="40" height="40" loading="lazy" alt="Tattoo shop"> | `blip_store_tattoo` | Tattoo shop | Picture |

## Cash and services

| | Name | What it marks | The game's own, zoomed out |
|---|---|---|---|
| <img src="../images/map-icons/blip_ambient_atm.webp" width="40" height="40" loading="lazy" alt="Cash machine"> | `blip_ambient_atm` | Cash machine | Picture |

## Getting around

| | Name | What it marks | The game's own, zoomed out |
|---|---|---|---|
| <img src="../images/map-icons/blip_ambient_bus_stop.webp" width="40" height="40" loading="lazy" alt="Bus stop"> | `blip_ambient_bus_stop` | Bus stop | ? |
| <img src="../images/map-icons/none.svg" width="40" height="40" loading="lazy" alt="No picture yet"> | `blip_car` | Your car | Picture |
| <img src="../images/map-icons/none.svg" width="40" height="40" loading="lazy" alt="No picture yet"> | `blip_ambient_charge_station` | Charging station | ? |
| <img src="../images/map-icons/none.svg" width="40" height="40" loading="lazy" alt="No picture yet"> | `blip_store_gas_station` | Petrol station | Small square |
| <img src="../images/map-icons/none.svg" width="40" height="40" loading="lazy" alt="No picture yet"> | `blip_location_train_station` | Train station | ? |

## Things to do

| | Name | What it marks | The game's own, zoomed out |
|---|---|---|---|
| <img src="../images/map-icons/none.svg" width="40" height="40" loading="lazy" alt="No picture yet"> | `blip_ambient_activity_base_jump` | Base jump | ? |
| <img src="../images/map-icons/none.svg" width="40" height="40" loading="lazy" alt="No picture yet"> | `blip_ambient_activity_knife_flight` | Knife flight | ? |
| <img src="../images/map-icons/none.svg" width="40" height="40" loading="lazy" alt="No picture yet"> | `blip_activity_racing_challenge` | Race (flag and clock) | Small square |
| <img src="../images/map-icons/none.svg" width="40" height="40" loading="lazy" alt="No picture yet"> | `blip_ambient_stunt_jumps` | Stunt jump | ? |

## Not sorted yet

| | Name | What it marks | The game's own, zoomed out |
|---|---|---|---|
| <img src="../images/map-icons/none.svg" width="40" height="40" loading="lazy" alt="No picture yet"> | `0x202EDEDF` | Not known | ? |

The colours are those of the game's own places. On yours the background is white, and an icon without a background, such as
the cash machine, is black.

Where the name isn't known, give what is in the table instead: `0x` and the hash. In the last column, `?` means that nobody
has looked yet.

## Zooming out

On the big map, some icons are still pictures when you zoom out, and others shrink to a small square until you zoom in.
It isn't the icon that decides. Each mark has a **style** too, which gives its colour and what it becomes from afar:

| Style | Zoomed out | The game uses it for |
|---|---|---|
| `blip_style_store_priority` | Picture | Barbers, clothes, tattoos, electronics |
| `blip_style_store` | Small square | Bars, petrol stations |
| `blip_style_store_robbable` | Small square | Food, convenience stores |
| `blip_style_activity` | Small square | Races |

FasterMP puts every icon of a script on `blip_style_store`. So **all of your places are small squares zoomed out**, whatever
their icon, and a script can't choose another style today.

## Find more

1. In the game, open the console (`F9`) near an icon and type `blipstyle list 40`: the game's blips around you, the
   nearest first, each with its `style` and its `sprite`, the icon.
2. To see what a name or a hash looks like, type a style, `:` and the icon, for instance
   `blipstyle blip_style_store:blip_store_gun`: it puts one on the map ahead of you. Try `blip_style_store_priority` to
   compare them zoomed out. `blipstyle clear` removes them.

[Tell us](https://github.com/xel-framework/xel/issues) what you find, and it goes in the table.

<!-- Made by tools/map-icons.mjs: change tools/map-icons.json or the pictures, then run it. -->
