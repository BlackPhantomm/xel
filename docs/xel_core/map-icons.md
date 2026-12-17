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

206 icons, each one photographed on the game's map. 166 have a name. For the others only the game's code for it is known: give that,
`0x` included, in place of a name.

Those on a white pin are the ones to pick for a place. The black ones are the small ones the game puts on things in the street.

- [Shops](#shops)
- [Garages and workshops](#garages-and-workshops)
- [Money and services](#money-and-services)
- [Getting around](#getting-around)
- [Things to do](#things-to-do)
- [Races](#races)
- [Shooting ranges](#shooting-ranges)
- [Crime](#crime)
- [People and missions](#people-and-missions)
- [Vehicles](#vehicles)
- [Map marks](#map-marks)
- [Emojis](#emojis)

## Shops

| | Name | What it shows |
|---|---|---|
| <img src="../images/map-icons/blip_store_bar.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Bar"> | `blip_store_bar` | Bar |
| <img src="../images/map-icons/blip_store_barber.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Barber"> | `blip_store_barber` | Barber |
| <img src="../images/map-icons/blip_store_clothes.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Clothes shop"> | `blip_store_clothes` | Clothes shop |
| <img src="../images/map-icons/blip_store_convenience.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Convenience store"> | `blip_store_convenience` | Convenience store |
| <img src="../images/map-icons/blip_store_electronics.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Electronics shop"> | `blip_store_electronics` | Electronics shop |
| <img src="../images/map-icons/blip_store_food.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Food"> | `blip_store_food` | Food |
| <img src="../images/map-icons/blip_store_clothes_formal.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Formal clothes"> | `blip_store_clothes_formal` | Formal clothes |
| <img src="../images/map-icons/blip_store_gun.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Gun shop"> | `blip_store_gun` | Gun shop |
| <img src="../images/map-icons/blip_store_ice_cream.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Ice cream"> | `blip_store_ice_cream` | Ice cream |
| <img src="../images/map-icons/blip_store_jewelry.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Jeweller"> | `blip_store_jewelry` | Jeweller |
| <img src="../images/map-icons/blip_store_jewelry_high_value.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Jeweller, high value"> | `blip_store_jewelry_high_value` | Jeweller, high value |
| <img src="../images/map-icons/blip_ambient_store_kiosk.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Kiosk"> | `blip_ambient_store_kiosk` | Kiosk |
| <img src="../images/map-icons/blip_store_liquor.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Liquor store"> | `blip_store_liquor` | Liquor store |
| <img src="../images/map-icons/blip_store_pawn.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Pawn shop"> | `blip_store_pawn` | Pawn shop |
| <img src="../images/map-icons/blip_store_clothes_thrift.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Second-hand clothes"> | `blip_store_clothes_thrift` | Second-hand clothes |
| <img src="../images/map-icons/blip_store_shoe.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Shoe shop"> | `blip_store_shoe` | Shoe shop |
| <img src="../images/map-icons/blip_ambient_bar.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Small bar"> | `blip_ambient_bar` | Small bar |
| <img src="../images/map-icons/blip_ambient_store_convenience.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Small convenience store"> | `blip_ambient_store_convenience` | Small convenience store |
| <img src="../images/map-icons/blip_ambient_store_food.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Small food place"> | `blip_ambient_store_food` | Small food place |
| <img src="../images/map-icons/blip_ambient_store_gun.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Small gun shop"> | `blip_ambient_store_gun` | Small gun shop |
| <img src="../images/map-icons/blip_ambient_snack.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Snacks"> | `blip_ambient_snack` | Snacks |
| <img src="../images/map-icons/blip_store_clothes_sports.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Sportswear"> | `blip_store_clothes_sports` | Sportswear |
| <img src="../images/map-icons/blip_store_tattoo.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Tattoo shop"> | `blip_store_tattoo` | Tattoo shop |
| <img src="../images/map-icons/0x944EC65D.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Beer"> | `0x944EC65D` | Beer |
| <img src="../images/map-icons/0x849B1D6F.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Burgers"> | `0x849B1D6F` | Burgers |
| <img src="../images/map-icons/0xB6F0D362.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Open shirt"> | `0xB6F0D362` | Open shirt |
| <img src="../images/map-icons/0xE8780CB6.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Sparkling heart"> | `0xE8780CB6` | Sparkling heart |
| <img src="../images/map-icons/0x40523E2E.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Spray can"> | `0x40523E2E` | Spray can |
| <img src="../images/map-icons/0xE23EAEDC.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="The letter D with horns"> | `0xE23EAEDC` | The letter D with horns |
| <img src="../images/map-icons/0x3E16338A.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="The letter V"> | `0x3E16338A` | The letter V |
| <img src="../images/map-icons/0x202EDEDF.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="The letters N1N"> | `0x202EDEDF` | The letters N1N |

## Garages and workshops

| | Name | What it shows |
|---|---|---|
| <img src="../images/map-icons/blip_store_car_wash.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Car wash"> | `blip_store_car_wash` | Car wash |
| <img src="../images/map-icons/blip_garage.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Garage"> | `blip_garage` | Garage |
| <img src="../images/map-icons/blip_store_paint.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Paint shop"> | `blip_store_paint` | Paint shop |
| <img src="../images/map-icons/blip_store_mod_vehicle.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Workshop"> | `blip_store_mod_vehicle` | Workshop |
| <img src="../images/map-icons/blip_store_mod_bike_american.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Workshop: American bikes"> | `blip_store_mod_bike_american` | Workshop: American bikes |
| <img src="../images/map-icons/blip_store_mod_car_highend.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Workshop: high-end cars"> | `blip_store_mod_car_highend` | Workshop: high-end cars |
| <img src="../images/map-icons/blip_store_mod_car_hotrod.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Workshop: hot rods"> | `blip_store_mod_car_hotrod` | Workshop: hot rods |
| <img src="../images/map-icons/blip_store_mod_car_lowrider.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Workshop: lowriders"> | `blip_store_mod_car_lowrider` | Workshop: lowriders |
| <img src="../images/map-icons/blip_store_mod_car_muscle.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Workshop: muscle cars"> | `blip_store_mod_car_muscle` | Workshop: muscle cars |
| <img src="../images/map-icons/blip_store_mod_bike_offroad.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Workshop: off-road bikes"> | `blip_store_mod_bike_offroad` | Workshop: off-road bikes |
| <img src="../images/map-icons/blip_store_mod_car_offroad.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Workshop: off-road cars"> | `blip_store_mod_car_offroad` | Workshop: off-road cars |
| <img src="../images/map-icons/blip_store_mod_bike_racing.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Workshop: racing bikes"> | `blip_store_mod_bike_racing` | Workshop: racing bikes |
| <img src="../images/map-icons/blip_store_mod_car_race.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Workshop: racing cars"> | `blip_store_mod_car_race` | Workshop: racing cars |
| <img src="../images/map-icons/blip_store_mod_car_street.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Workshop: street cars"> | `blip_store_mod_car_street` | Workshop: street cars |
| <img src="../images/map-icons/blip_store_mod_car_vintage.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Workshop: vintage cars"> | `blip_store_mod_car_vintage` | Workshop: vintage cars |
| <img src="../images/map-icons/0xAE979184.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Boat, in a cog"> | `0xAE979184` | Boat, in a cog |
| <img src="../images/map-icons/0xEA1316FD.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Chevrons, in a cog"> | `0xEA1316FD` | Chevrons, in a cog |
| <img src="../images/map-icons/0x65AC0C8E.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Gauge, in a cog"> | `0x65AC0C8E` | Gauge, in a cog |
| <img src="../images/map-icons/0x306259FB.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Sports car seen from the front, in a cog"> | `0x306259FB` | Sports car seen from the front, in a cog |
| <img src="../images/map-icons/0x6E0C16BB.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Truck, in a cog"> | `0x6E0C16BB` | Truck, in a cog |

## Money and services

| | Name | What it shows |
|---|---|---|
| <img src="../images/map-icons/blip_location_bank.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Bank"> | `blip_location_bank` | Bank |
| <img src="../images/map-icons/blip_location_bank_high_value.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Big bank"> | `blip_location_bank_high_value` | Big bank |
| <img src="../images/map-icons/blip_ambient_cash.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Cash"> | `blip_ambient_cash` | Cash |
| <img src="../images/map-icons/blip_cash.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Cash"> | `blip_cash` | Cash |
| <img src="../images/map-icons/blip_cash_bag.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Cash bag"> | `blip_cash_bag` | Cash bag |
| <img src="../images/map-icons/blip_ambient_atm.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Cash machine"> | `blip_ambient_atm` | Cash machine |
| <img src="../images/map-icons/blip_heat_outfit.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Coat hanger: change of clothes"> | `blip_heat_outfit` | Coat hanger: change of clothes |
| <img src="../images/map-icons/blip_location_hotel.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Hotel"> | `blip_location_hotel` | Hotel |
| <img src="../images/map-icons/blip_house.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="House"> | `blip_house` | House |
| <img src="../images/map-icons/blip_ambient_phone.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Phone"> | `blip_ambient_phone` | Phone |
| <img src="../images/map-icons/blip_location_police_station.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Police station"> | `blip_location_police_station` | Police station |
| <img src="../images/map-icons/blip_location_prison.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Prison"> | `blip_location_prison` | Prison |
| <img src="../images/map-icons/0x7AA85312.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Hand with a dollar"> | `0x7AA85312` | Hand with a dollar |
| <img src="../images/map-icons/0x393423FE.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Laptop"> | `0x393423FE` | Laptop |

## Getting around

| | Name | What it shows |
|---|---|---|
| <img src="../images/map-icons/blip_taxi_premium.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Better taxi"> | `blip_taxi_premium` | Better taxi |
| <img src="../images/map-icons/blip_ambient_bus_stop.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Bus stop"> | `blip_ambient_bus_stop` | Bus stop |
| <img src="../images/map-icons/blip_location_car_rental.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Car rental"> | `blip_location_car_rental` | Car rental |
| <img src="../images/map-icons/blip_ambient_charge_station.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Charging station"> | `blip_ambient_charge_station` | Charging station |
| <img src="../images/map-icons/blip_location_dock.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Dock"> | `blip_location_dock` | Dock |
| <img src="../images/map-icons/blip_ambient_ferry.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Ferry"> | `blip_ambient_ferry` | Ferry |
| <img src="../images/map-icons/blip_location_helipad.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Helipad"> | `blip_location_helipad` | Helipad |
| <img src="../images/map-icons/blip_store_gas_station.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Petrol station"> | `blip_store_gas_station` | Petrol station |
| <img src="../images/map-icons/blip_taxi.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Taxi"> | `blip_taxi` | Taxi |
| <img src="../images/map-icons/blip_location_train_station.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Train station"> | `blip_location_train_station` | Train station |
| <img src="../images/map-icons/0x2ACF9578.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Elevated train"> | `0x2ACF9578` | Elevated train |
| <img src="../images/map-icons/0x5EB74940.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Marina: an anchor"> | `0x5EB74940` | Marina: an anchor |

## Things to do

| | Name | What it shows |
|---|---|---|
| <img src="../images/map-icons/blip_ambient_arcade.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Arcade"> | `blip_ambient_arcade` | Arcade |
| <img src="../images/map-icons/blip_ambient_activity_base_jump.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Base jump"> | `blip_ambient_activity_base_jump` | Base jump |
| <img src="../images/map-icons/blip_activity_base_jump.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Base jump"> | `blip_activity_base_jump` | Base jump |
| <img src="../images/map-icons/blip_activity_basketball.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Basketball"> | `blip_activity_basketball` | Basketball |
| <img src="../images/map-icons/blip_ambient_activity_basketball.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Basketball"> | `blip_ambient_activity_basketball` | Basketball |
| <img src="../images/map-icons/blip_ambient_collectible.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Collectible: a magnifying glass"> | `blip_ambient_collectible` | Collectible: a magnifying glass |
| <img src="../images/map-icons/blip_ambient_drone.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Drone"> | `blip_ambient_drone` | Drone |
| <img src="../images/map-icons/blip_ambient_activity_fishing.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Fishing"> | `blip_ambient_activity_fishing` | Fishing |
| <img src="../images/map-icons/blip_activity_fishing.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Fishing"> | `blip_activity_fishing` | Fishing |
| <img src="../images/map-icons/blip_activity_golf.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Golf"> | `blip_activity_golf` | Golf |
| <img src="../images/map-icons/blip_ambient_activity_golf.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Golf"> | `blip_ambient_activity_golf` | Golf |
| <img src="../images/map-icons/blip_activity_gym.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Gym"> | `blip_activity_gym` | Gym |
| <img src="../images/map-icons/blip_ambient_activity_gym.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Gym"> | `blip_ambient_activity_gym` | Gym |
| <img src="../images/map-icons/blip_activity_hunting.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Hunting"> | `blip_activity_hunting` | Hunting |
| <img src="../images/map-icons/blip_ambient_hunting_area.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Hunting ground"> | `blip_ambient_hunting_area` | Hunting ground |
| <img src="../images/map-icons/blip_activity_kayak.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Kayak"> | `blip_activity_kayak` | Kayak |
| <img src="../images/map-icons/blip_activity_knife_flight.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Knife flight"> | `blip_activity_knife_flight` | Knife flight |
| <img src="../images/map-icons/blip_activity_meditation.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Meditation"> | `blip_activity_meditation` | Meditation |
| <img src="../images/map-icons/blip_location_nightclub.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Nightclub"> | `blip_location_nightclub` | Nightclub |
| <img src="../images/map-icons/blip_ambient_photo.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Photo"> | `blip_ambient_photo` | Photo |
| <img src="../images/map-icons/blip_activity_pool.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Pool"> | `blip_activity_pool` | Pool |
| <img src="../images/map-icons/blip_ambient_activity_pool.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Pool"> | `blip_ambient_activity_pool` | Pool |
| <img src="../images/map-icons/blip_location_strip_club.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Strip club"> | `blip_location_strip_club` | Strip club |
| <img src="../images/map-icons/blip_ambient_treasure_chest.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Treasure chest"> | `blip_ambient_treasure_chest` | Treasure chest |
| <img src="../images/map-icons/0xADFD162A.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Basketball hoop"> | `0xADFD162A` | Basketball hoop |
| <img src="../images/map-icons/0x0EA44FED.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Not known"> | `0x0EA44FED` | Not known |
| <img src="../images/map-icons/0x9BC02FAA.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Trophy, in a cog"> | `0x9BC02FAA` | Trophy, in a cog |

## Races

| | Name | What it shows |
|---|---|---|
| <img src="../images/map-icons/blip_activity_racing_bike.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Bike race"> | `blip_activity_racing_bike` | Bike race |
| <img src="../images/map-icons/blip_activity_racing_demolition.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Demolition race"> | `blip_activity_racing_demolition` | Demolition race |
| <img src="../images/map-icons/blip_activity_racing_drone.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Drone race"> | `blip_activity_racing_drone` | Drone race |
| <img src="../images/map-icons/blip_activity_racing_offroad.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Off-road race"> | `blip_activity_racing_offroad` | Off-road race |
| <img src="../images/map-icons/blip_activity_racing_class_offroad.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Off-road race, without a pin"> | `blip_activity_racing_class_offroad` | Off-road race, without a pin |
| <img src="../images/map-icons/blip_activity_racing.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Race"> | `blip_activity_racing` | Race |
| <img src="../images/map-icons/blip_activity_racing_challenge.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Race: flag and clock"> | `blip_activity_racing_challenge` | Race: flag and clock |
| <img src="../images/map-icons/blip_activity_racing_score.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Race: flag and cup"> | `blip_activity_racing_score` | Race: flag and cup |
| <img src="../images/map-icons/blip_activity_racing_street.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Street race"> | `blip_activity_racing_street` | Street race |
| <img src="../images/map-icons/blip_activity_racing_class_street.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Street race, without a pin"> | `blip_activity_racing_class_street` | Street race, without a pin |
| <img src="../images/map-icons/0x05EAE21E.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Race: flag and helmet"> | `0x05EAE21E` | Race: flag and helmet |

## Shooting ranges

| | Name | What it shows |
|---|---|---|
| <img src="../images/map-icons/blip_store_gun_range.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Gun range: a pistol and a target"> | `blip_store_gun_range` | Gun range: a pistol and a target |
| <img src="../images/map-icons/blip_activity_shooting_range_multi_stall.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Range: a stall"> | `blip_activity_shooting_range_multi_stall` | Range: a stall |
| <img src="../images/map-icons/blip_activity_shooting_range_distance.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Range: distance"> | `blip_activity_shooting_range_distance` | Range: distance |
| <img src="../images/map-icons/blip_activity_shooting_range_free.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Range: free shooting"> | `blip_activity_shooting_range_free` | Range: free shooting |
| <img src="../images/map-icons/blip_activity_shooting_range_mixed.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Range: mixed"> | `blip_activity_shooting_range_mixed` | Range: mixed |
| <img src="../images/map-icons/blip_activity_shooting_range_rapid.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Range: rapid fire"> | `blip_activity_shooting_range_rapid` | Range: rapid fire |
| <img src="../images/map-icons/blip_activity_shooting_range.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Shooting range"> | `blip_activity_shooting_range` | Shooting range |
| <img src="../images/map-icons/0xAC8C2A45.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Range: target and arrow"> | `0xAC8C2A45` | Range: target and arrow |
| <img src="../images/map-icons/0x7A9FBA11.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Range: target and crossed arrows"> | `0x7A9FBA11` | Range: target and crossed arrows |
| <img src="../images/map-icons/0xFAA52CA2.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Range: target and dots"> | `0xFAA52CA2` | Range: target and dots |
| <img src="../images/map-icons/0x34CA6433.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Range: target and gauge"> | `0x34CA6433` | Range: target and gauge |
| <img src="../images/map-icons/0x1FF4DFDE.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Range: target and question mark"> | `0x1FF4DFDE` | Range: target and question mark |
| <img src="../images/map-icons/0xD00E8904.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Range: target and star"> | `0xD00E8904` | Range: target and star |
| <img src="../images/map-icons/0xE6C0D2AA.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Two targets"> | `0xE6C0D2AA` | Two targets |

## Crime

| | Name | What it shows |
|---|---|---|
| <img src="../images/map-icons/blip_drugs_pack.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Drugs: a blister pack"> | `blip_drugs_pack` | Drugs: a blister pack |
| <img src="../images/map-icons/blip_location_gang_hideout.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Gang hideout: a ski mask"> | `blip_location_gang_hideout` | Gang hideout: a ski mask |
| <img src="../images/map-icons/blip_gang_m7.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Gang: M7"> | `blip_gang_m7` | Gang: M7 |
| <img src="../images/map-icons/blip_gang_kingfishers.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Gang: a crocodile with a crown"> | `blip_gang_kingfishers` | Gang: a crocodile with a crown |
| <img src="../images/map-icons/blip_gang_san4san.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Gang: a snake"> | `blip_gang_san4san` | Gang: a snake |
| <img src="../images/map-icons/blip_weapon_pistol.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Pistol"> | `blip_weapon_pistol` | Pistol |
| <img src="../images/map-icons/blip_tips_car.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Tip: a car"> | `blip_tips_car` | Tip: a car |
| <img src="../images/map-icons/blip_tips_drugs.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Tip: drugs"> | `blip_tips_drugs` | Tip: drugs |
| <img src="../images/map-icons/blip_ambient_weapon.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Weapon"> | `blip_ambient_weapon` | Weapon |
| <img src="../images/map-icons/0x41E65AA9.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="A hooded face"> | `0x41E65AA9` | A hooded face |
| <img src="../images/map-icons/0xF31B2A2A.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="A rooster"> | `0xF31B2A2A` | A rooster |
| <img src="../images/map-icons/0xE6AEA634.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="A round badge, in an eight-sided pin"> | `0xE6AEA634` | A round badge, in an eight-sided pin |
| <img src="../images/map-icons/0xD313BF42.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Butterfly"> | `0xD313BF42` | Butterfly |
| <img src="../images/map-icons/0x8FD33D86.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="The letters PTT"> | `0x8FD33D86` | The letters PTT |

## People and missions

| | Name | What it shows |
|---|---|---|
| <img src="../images/map-icons/blip_mission_abe.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Mission giver: AG"> | `blip_mission_abe` | Mission giver: AG |
| <img src="../images/map-icons/blip_mission_hunter.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Mission giver: BV"> | `blip_mission_hunter` | Mission giver: BV |
| <img src="../images/map-icons/blip_mission_randy.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Mission giver: RK"> | `blip_mission_randy` | Mission giver: RK |
| <img src="../images/map-icons/blip_mission_tyrone.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Mission giver: TR"> | `blip_mission_tyrone` | Mission giver: TR |
| <img src="../images/map-icons/blip_mission_jason.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Mission: J"> | `blip_mission_jason` | Mission: J |
| <img src="../images/map-icons/blip_mission_lucia.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Mission: L"> | `blip_mission_lucia` | Mission: L |
| <img src="../images/map-icons/blip_mission_cash_generic.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Mission: a dollar"> | `blip_mission_cash_generic` | Mission: a dollar |
| <img src="../images/map-icons/blip_mission_cash_payment_app.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Mission: payment app"> | `blip_mission_cash_payment_app` | Mission: payment app |
| <img src="../images/map-icons/blip_mission_unknown.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Unknown mission: a question mark"> | `blip_mission_unknown` | Unknown mission: a question mark |
| <img src="../images/map-icons/0xDD81D5A2.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Mission giver: BH"> | `0xDD81D5A2` | Mission giver: BH |
| <img src="../images/map-icons/0x8514E071.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Mission giver: KR"> | `0x8514E071` | Mission giver: KR |
| <img src="../images/map-icons/0x1BB6695D.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Mission giver: MW"> | `0x1BB6695D` | Mission giver: MW |
| <img src="../images/map-icons/0x1D426E55.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Mission giver: SB"> | `0x1D426E55` | Mission giver: SB |
| <img src="../images/map-icons/0x17863F9E.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Mission giver: W"> | `0x17863F9E` | Mission giver: W |
| <img src="../images/map-icons/0x7FF8CC47.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Mission giver: YC"> | `0x7FF8CC47` | Mission giver: YC |

## Vehicles

| | Name | What it shows |
|---|---|---|
| <img src="../images/map-icons/blip_bicycle.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Bicycle"> | `blip_bicycle` | Bicycle |
| <img src="../images/map-icons/blip_boat.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Boat"> | `blip_boat` | Boat |
| <img src="../images/map-icons/blip_car.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Car"> | `blip_car` | Car |
| <img src="../images/map-icons/blip_helicopter.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Helicopter"> | `blip_helicopter` | Helicopter |
| <img src="../images/map-icons/blip_motorcycle.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Motorbike"> | `blip_motorcycle` | Motorbike |
| <img src="../images/map-icons/blip_plane.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Plane"> | `blip_plane` | Plane |
| <img src="../images/map-icons/blip_van.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Van"> | `blip_van` | Van |
| <img src="../images/map-icons/0x620D447D.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Sports car, in a round pin"> | `0x620D447D` | Sports car, in a round pin |

## Map marks

| | Name | What it shows |
|---|---|---|
| <img src="../images/map-icons/blip_compass_east.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="East"> | `blip_compass_east` | East |
| <img src="../images/map-icons/blip_lock.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Lock"> | `blip_lock` | Lock |
| <img src="../images/map-icons/blip_compass_north.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="North"> | `blip_compass_north` | North |
| <img src="../images/map-icons/blip_north.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="North, in a circle"> | `blip_north` | North, in a circle |
| <img src="../images/map-icons/blip_objective.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Objective: a dot"> | `blip_objective` | Objective: a dot |
| <img src="../images/map-icons/blip_compass_south.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="South"> | `blip_compass_south` | South |
| <img src="../images/map-icons/blip_waypoint.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Waypoint"> | `blip_waypoint` | Waypoint |
| <img src="../images/map-icons/blip_compass_west.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="West"> | `blip_compass_west` | West |

## Emojis

They come out black on the map.

| | Name | What it shows |
|---|---|---|
| <img src="../images/map-icons/blip_emoji_cry.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Cry"> | `blip_emoji_cry` | Cry |
| <img src="../images/map-icons/blip_emoji_devil_red.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Devil red"> | `blip_emoji_devil_red` | Devil red |
| <img src="../images/map-icons/blip_emoji_eggplant.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Eggplant"> | `blip_emoji_eggplant` | Eggplant |
| <img src="../images/map-icons/blip_emoji_excited.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Excited"> | `blip_emoji_excited` | Excited |
| <img src="../images/map-icons/blip_emoji_eyes.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Eyes"> | `blip_emoji_eyes` | Eyes |
| <img src="../images/map-icons/blip_emoji_face_hearts.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Face hearts"> | `blip_emoji_face_hearts` | Face hearts |
| <img src="../images/map-icons/blip_emoji_face_kiss.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Face kiss"> | `blip_emoji_face_kiss` | Face kiss |
| <img src="../images/map-icons/blip_emoji_face_tongue.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Face tongue"> | `blip_emoji_face_tongue` | Face tongue |
| <img src="../images/map-icons/blip_emoji_fire.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Fire"> | `blip_emoji_fire` | Fire |
| <img src="../images/map-icons/blip_emoji_flex.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Flex"> | `blip_emoji_flex` | Flex |
| <img src="../images/map-icons/blip_emoji_grimacing.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Grimacing"> | `blip_emoji_grimacing` | Grimacing |
| <img src="../images/map-icons/blip_emoji_grinning.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Grinning"> | `blip_emoji_grinning` | Grinning |
| <img src="../images/map-icons/blip_emoji_happy.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Happy"> | `blip_emoji_happy` | Happy |
| <img src="../images/map-icons/blip_emoji_heart_plus.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Heart plus"> | `blip_emoji_heart_plus` | Heart plus |
| <img src="../images/map-icons/blip_emoji_joy.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Joy"> | `blip_emoji_joy` | Joy |
| <img src="../images/map-icons/blip_emoji_kiss.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Kiss"> | `blip_emoji_kiss` | Kiss |
| <img src="../images/map-icons/blip_emoji_mind_blown.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Mind blown"> | `blip_emoji_mind_blown` | Mind blown |
| <img src="../images/map-icons/blip_emoji_money.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Money"> | `blip_emoji_money` | Money |
| <img src="../images/map-icons/blip_emoji_peach.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Peach"> | `blip_emoji_peach` | Peach |
| <img src="../images/map-icons/blip_emoji_poop.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Poop"> | `blip_emoji_poop` | Poop |
| <img src="../images/map-icons/blip_emoji_shocked.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Shocked"> | `blip_emoji_shocked` | Shocked |
| <img src="../images/map-icons/blip_emoji_silly.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Silly"> | `blip_emoji_silly` | Silly |
| <img src="../images/map-icons/blip_emoji_skull.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Skull"> | `blip_emoji_skull` | Skull |
| <img src="../images/map-icons/blip_emoji_smile.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Smile"> | `blip_emoji_smile` | Smile |
| <img src="../images/map-icons/blip_emoji_smile_wide.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Smile wide"> | `blip_emoji_smile_wide` | Smile wide |
| <img src="../images/map-icons/blip_emoji_sunglasses.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Sunglasses"> | `blip_emoji_sunglasses` | Sunglasses |
| <img src="../images/map-icons/blip_emoji_swearing.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Swearing"> | `blip_emoji_swearing` | Swearing |
| <img src="../images/map-icons/blip_emoji_thumbs_down.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Thumbs down"> | `blip_emoji_thumbs_down` | Thumbs down |
| <img src="../images/map-icons/blip_emoji_thumbs_up.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Thumbs up"> | `blip_emoji_thumbs_up` | Thumbs up |
| <img src="../images/map-icons/blip_emoji_tongue.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Tongue"> | `blip_emoji_tongue` | Tongue |
| <img src="../images/map-icons/blip_emoji_wink.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Wink"> | `blip_emoji_wink` | Wink |
| <img src="../images/map-icons/blip_emoji_worry.webp" width="36" height="36" loading="lazy" style="background:#a9cfee;border-radius:8px;padding:5px;box-sizing:content-box" alt="Worry"> | `blip_emoji_worry` | Worry |

"What it shows" is what we see in the picture, or what the name says: the game doesn't explain its icons. Most names were found
by trying words until their code was the right one.

## Zooming out

On the big map, some icons are still pictures when you zoom out, and others shrink to a small square until you zoom in.
It isn't the icon that decides. Each mark has a **style** too, which gives its colour and what it becomes from afar:

| Style | Zoomed out | The game uses it for |
|---|---|---|
| `blip_style_store_priority` | Picture | Barbers, clothes, tattoos, electronics |
| `blip_style_store` | Small square | Bars, petrol stations |
| `blip_style_store_robbable` | Small square | Food, convenience stores |
| `blip_style_activity` | Small square | Races |
| `blip_style_mission` | Picture, pink | Missions |
| `blip_style_center` | Picture, on black | |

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
