# Vehicle names

The file `resources/xel_core/config/vehicles.luau`. `Config.vehicleModels` gives each vehicle of the game a name, so that
nobody has to type a hash: `/givevehicle 12 thrax`, or `player:giveVehicle("thrax")` in a script. Capitals, spaces and
underscores don't matter.

```lua
Config.vehicleModels = {
	thrax = { model = "98616824b640027a", label = "Thrax" },
	tulip = { model = "3d45e1e69ec09232", label = "Tulip" },
}
```

## Settings

| In a vehicle | Type | What it does |
|---|---|---|
| its name | string | What people type. Letters and digits |
| `model` | string | The 64-bit hash of the vehicle in the game, in hex |
| `label` | string | What it is called in menus, unless whoever gives it says otherwise |

The file has more than 300 of them, from cars to boats and planes. Add your own lines, or change a label; then
`restart xel_core`. A vehicle that isn't in the list can still be given by its hash.

What dealerships sell, and for how much, is another list: see [`xel_shops`](../../addons/xel_shops.md).

## The list

<!-- Below: written by tools/names.mjs -->

### Super

| Name | What it is | Hash |
|---|---|---|
| `coquettewrapped` | Coquette (Wrapped) | `96f79e5e3405b7e9` |
| `emerus` | Emerus | `9132b1fa6b156c7c` |
| `furia` | Furia | `53a3f4ae497e0c3b` |
| `tempesta` | Tempesta | `c5dfeb180225a12a` |
| `tempestablack` | Tempesta (Black) | `c5dfeb180225a12a` |
| `tempestawrapped` | Tempesta (Wrapped) | `c5dfeb180225a12a` |
| `thrax` | Thrax | `98616824b640027a` |
| `vitello` | Vitello | `b6d4dcd1e5accbe0` |
| `zorrusso` | Zorrusso | `e2db600c92ac9f01` |

### Sports

| Name | What it is | Hash |
|---|---|---|
| `banshee` | Banshee | `4892be1f9e76de37` |
| `carbonizzare` | Carbonizzare | `ab50f48174204e80` |
| `comet7` | Comet 7 | `f061c09618df81f2` |
| `cometretro` | Comet Retro | `d13c87879edbae35` |
| `coquette` | Coquette | `eaaf21f38026627d` |
| `coquette4` | Coquette 4 | `96f79e5e3405b7e9` |
| `elegy` | Elegy | `d3a19cece719c563` |
| `growler` | Growler | `45f41128d3e3cce2` |
| `italirsx` | Italirsx | `fc18ef4cce88602d` |
| `jugular` | Jugular | `910b1f8191b0be04` |
| `neon` | Neon | `e37cf089bdafe9f0` |

### Sports Classics

| Name | What it is | Hash |
|---|---|---|
| `cheetah2` | Cheetah 2 | `a7f6af9f0637077c` |
| `coquette2` | Coquette 2 | `d71b36a1bd18a62c` |
| `devanity` | Devanity | `e0e74980beb45423` |
| `impaler6` | Impaler 6 | `263bed25be0a4afa` |
| `infernus2` | Infernus 2 | `541613f9417c82ba` |
| `lasso` | Lasso | `ebfc100021ce01e2` |
| `mambagt` | Mambagt | `7bc49229355a3150` |
| `manana` | Manana | `3ff96578a9e94cce` |
| `parkland` | Parkland | `b0be6e84d970fc62` |
| `sentinelclassic2` | Sentinelclassic 2 | `4956e53afb9ae09a` |
| `stanier55` | Stanier 55 | `e5735c4129014981` |
| `sungrazer` | Sungrazer | `4491dd0c59ff2889` |
| `woodland` | Woodland | `78bde0055076a5de` |
| `wymankitcar` | Wymankitcar | `4d7d198c1208432d` |

### Muscle

| Name | What it is | Hash |
|---|---|---|
| `buccaneer` | Buccaneer | `5e9e7a5f19dc7a1a` |
| `chino` | Chino | `6b51dde796318472` |
| `deviant` | Deviant | `a6476a758597b199` |
| `dominator` | Dominator | `01a1ae9ab2380f78` |
| `dominator9` | Dominator 9 | `72d7bf7ed381ca0c` |
| `dominatorclassic` | Dominatorclassic | `5c47104599aa0b25` |
| `gauntlet4` | Gauntlet 4 | `1e4c5b339626c217` |
| `gauntlet5` | Gauntlet 5 | `89a0fb6c8537830e` |
| `phoenix` | Phoenix | `7d409a35dad5745b` |
| `ruiner` | Ruiner | `fd7543f31248ca3a` |
| `stallion` | Stallion | `48ae8b3ad2bcf538` |
| `transgressor` | Transgressor | `72439f02ba1a9ac3` |
| `tulip` | Tulip | `3d45e1e69ec09232` |
| `tulip2` | Tulip 2 | `606b327520962239` |
| `vamos` | Vamos | `4d2a4f546914f0a4` |

### Coupes & Sedans

| Name | What it is | Hash |
|---|---|---|
| `akane` | Akane | `81c17fd1616d25f4` |
| `animus` | Animus | `da58f0e6efc40711` |
| `arcturus` | Arcturus | `6ca96923a869ba29` |
| `asterope2` | Asterope 2 | `3e06c57806fdecd2` |
| `blista2` | Blista 2 | `2c2aed8cdc208c27` |
| `bogan` | Bogan | `f2ae22b4ff884488` |
| `buffalo` | Buffalo | `4a107770fe63d53a` |
| `buffalo6` | Buffalo 6 | `006fb8715d528cae` |
| `chavosxs` | Chavosxs | `08b52b6b0c6d8f2c` |
| `cypher` | Cypher | `321b763d05866bad` |
| `dominator7` | Dominator 7 | `c9b18cf6b7ccf553` |
| `drafter` | Drafter | `23c17ee8ed35894a` |
| `emperor` | Emperor | `8db3b5e206eaca67` |
| `feroci` | Feroci | `096412be222f408b` |
| `fr36` | Fr 36 | `d8ad81c94214c243` |
| `futo` | Futo | `4c4015feb328af2c` |
| `greta` | Greta | `1a57dbc37e9f7092` |
| `grouse` | Grouse | `d9b8ece077b55d68` |
| `hermes` | Hermes | `d15b07ba93b816bd` |
| `hustler` | Hustler | `2f81c06cc0a606b0` |
| `impaler5` | Impaler 5 | `a8f68ce7e46e0d83` |
| `intruder` | Intruder | `f859babfba9680c7` |
| `jubilee` | Jubilee | `dfedafe6af0544ca` |
| `lowline` | Lowline | `e72c86983fef4c16` |
| `meritlx` | Meritlx | `d955dff62d34d472` |
| `paragon` | Paragon | `d97cb42a0c5cc67d` |
| `penumbra` | Penumbra | `f213540d1a44a7f7` |
| `penumbraff` | Penumbraff | `ab82b7e169e2278e` |
| `pmp700` | Pmp 700 | `3907b800d6180fb1` |
| `primo` | Primo | `334a71c4c0f2e29e` |
| `raiden` | Raiden | `f2126b1fe8e6e83c` |
| `schafter3` | Schafter 3 | `503d4b6178ed53ff` |
| `schafters` | Schafters | `fc18bb001eeeab2f` |
| `schutzen` | Schutzen | `2334ad44ed971ff4` |
| `slamvan` | Slamvan | `c5101d817a676095` |
| `stanier` | Stanier | `72373068d9e0599e` |
| `stanierg2` | Stanierg 2 | `bf0a70c52349c98f` |
| `sugoi` | Sugoi | `370be17e0b6b7ed5` |
| `sultan` | Sultan | `17e47fd641c94862` |
| `tailgater2` | Tailgater 2 | `973e6181f0d879dd` |
| `vectre` | Vectre | `cad62db35e82d608` |
| `vigero3` | Vigero 3 | `30034415462a23e1` |
| `vstr` | Vstr | `fd47a5ec186f2e11` |
| `willard` | Willard | `b30f87fe30ca5ac0` |
| `windsor2` | Windsor 2 | `e35f4c932b2e9c3f` |
| `zion2` | Zion 2 | `460ae9e4bc7992d1` |

### SUVs & Pickups

| Name | What it is | Hash |
|---|---|---|
| `aleutian` | Aleutian | `96ced66c211414ed` |
| `allander` | Allander | `f6a2671db763f034` |
| `astron` | Astron | `233129ad7f008ccf` |
| `baller2` | Baller 2 | `ac66da55bed1eb5f` |
| `baller8` | Baller 8 | `40992ee4e6b8203d` |
| `bison` | Bison | `81bdc927ee9c8d03` |
| `bison1800` | Bison 1800 | `090032e09079f6fe` |
| `bison3800` | Bison 3800 | `8f3af4a6d6096ae5` |
| `bison900` | Bison 900 | `9f29df31fb88898f` |
| `bobcatxl` | Bobcat XL | `5003005b5d442414` |
| `caracara4x4` | Caracara4x 4 | `72ff33cb56cbafcb` |
| `cavalcade3` | Cavalcade 3 | `e10ec77986103679` |
| `contender` | Contender | `deac79748cd8cb2c` |
| `crawler` | Crawler | `aebbe86dff3fac68` |
| `declasse500` | Declasse 500 | `b9b9435df4f32ce5` |
| `dorado` | Dorado | `109c27150483cb0f` |
| `dubsta` | Dubsta | `2e0b7176d1978a5c` |
| `ganado` | Ganado | `65a46d35b8a9cfad` |
| `granger` | Granger | `1226efafee3cce80` |
| `granger3600lx` | Granger3600lx | `eaa63c6e490a96d5` |
| `gresleyxt` | Gresleyxt | `879e06ecbd2569e2` |
| `hellion` | Hellion | `fdf0d712cd97f52c` |
| `kamacho` | Kamacho | `42dc813eb4c33611` |
| `landstalker2` | Landstalker 2 | `0969e976d376e60b` |
| `montagne` | Montagne | `ab8a9425d879b1c4` |
| `montagnepu` | Montagnepu | `f8725d4d916c3935` |
| `montagnexl` | Montagnexl | `a50f1e0137dd851f` |
| `picador` | Picador | `0bf60e4074345147` |
| `rancher` | Rancher | `fdc2384703533c75` |
| `rebel` | Rebel | `e6d023b848f1a02c` |
| `reblagts` | Reblagts | `98df87f7f6f8963d` |
| `reclaimer` | Reclaimer | `2c53994d504cb073` |
| `reclaimerclassic` | Reclaimerclassic | `272cfea2b47c0a26` |
| `riata` | Riata | `1798b68c10f9c5d6` |
| `riataclassic` | Riataclassic | `fd9fb6022cd2e727` |
| `sandking4dr` | Sandking 4dr | `5414b212485df7c9` |
| `sandkingxt` | Sandkingxt | `0bc314db3e5ff14f` |
| `toros` | Toros | `a01897a6cc17886a` |
| `walton` | Walton | `b74b3dc9ef39491e` |
| `xls` | Xls | `4baa0f622bbab2ad` |
| `yosemite` | Yosemite | `3a3b70bc9faedee9` |
| `yosemite1500` | Yosemite 1500 | `896c98e9e590c2eb` |

### Off-Road

| Name | What it is | Hash |
|---|---|---|
| `bandito` | Bandito | `ae4c6db4025ab2fe` |
| `bfinjection4` | Bfinjection 4 | `e1548070616d0eaa` |
| `bison4` | Bison 4 | `6034e585c058fd02` |
| `blast` | Blast | `fda9bea1d416f987` |
| `blazer4` | Blazer 4 | `f72d33977c9e3bbb` |
| `dominatorbuggy` | Dominatorbuggy | `10b562dec1e138aa` |
| `marshall` | Marshall | `218ed6596df2b209` |
| `mesa` | Mesa | `bfb1b6cf400d352a` |
| `outlaw` | Outlaw | `047f7e807b407545` |
| `swamp` | Swamp | `1064ea864c37f874` |
| `verus` | Verus | `4b82320cc5293143` |
| `wastelander` | Wastelander | `37bbc46694970469` |

### Motorcycles & Bicycles

| Name | What it is | Hash |
|---|---|---|
| `alvinov1` | Alvinov 1 | `303fce14bf767611` |
| `aphid` | Aphid | `64c00b97dcd65192` |
| `avarus` | Avarus | `94a0ad092c470c9d` |
| `bmx` | Bmx | `70d54e4d43616bcb` |
| `carbonrs` | Carbon RS | `736d06980a834213` |
| `cliffhanger` | Cliffhanger | `0664e3ecef2012c2` |
| `cruiser` | Cruiser | `c90b5928e300da7f` |
| `crusher` | Crusher | `475005fa83394e3e` |
| `double` | Double | `bbe573f0b7da49a8` |
| `eboost` | Eboost | `8ea8fc103c513f9a` |
| `enduro` | Enduro | `c63881012176a9d4` |
| `erode` | Erode | `80e3e11fe143afd4` |
| `esskey` | Esskey | `87b6c9b709dd0b2f` |
| `fcr` | Fcr | `c7f646cd87f9a2f4` |
| `lectro` | Lectro | `3e6c5cf47eb6609d` |
| `lombike` | Lombike | `51fe21298ab08763` |
| `manchez` | Manchez | `502184dcceadec47` |
| `mobilityscooter` | Mobilityscooter | `3cbd42c50f146e14` |
| `nightblade2` | Nightblade 2 | `a31effe428b7274c` |
| `nimbe` | Nimbe | `a4e829b7e368ef47` |
| `pulsebike` | Pulsebike | `036fe6fd0a3959a0` |
| `ragno` | Ragno | `5cc62112f58b4e42` |
| `sanchez` | Sanchez | `10d323d555ac74db` |
| `scorcher` | Scorcher | `b8a9409bd69c586c` |
| `sfb1000` | Sfb 1000 | `074c429dde950bc5` |
| `sovereign107` | Sovereign 107 | `9e726dffc8d22dec` |
| `tribike` | Tribike | `c6886898e7aae4af` |
| `wheelchair` | Wheelchair | `7f6580222551992e` |
| `zombieb` | Zombieb | `abc6a0af403d7b74` |

### Emergency & Military

| Name | What it is | Hash |
|---|---|---|
| `ambulance` | Ambulance | `3b0670bea7102573` |
| `ambulance2` | Ambulance 2 | `4987c27afc041e6d` |
| `apc` | Apc | `3e44c05a19e2ebbd` |
| `brigade` | Brigade | `813b4b530e463889` |
| `cargobob` | Cargobob | `27169b29eb40b641` |
| `coastguard` | Coastguard | `12ad0beccb5de87c` |
| `crake` | Crake | `785d0aefe4dfabbb` |
| `firetruk2` | Firetruk 2 | `9f174535f0776a5b` |
| `gruppesechsstockade` | Gruppe Sechs Stockade | `bd6121ad56729dc4` |
| `lazer` | Lazer | `6c0088be0b1440a1` |
| `patriot3` | Patriot 3 | `4f973e5e23201eb3` |
| `polmav` | Polmav | `58fc7079f9a30aba` |
| `rhino` | Rhino | `833f7939ecb6a4e3` |
| `ridgway` | Ridgway | `4f0a932de35a0e73` |
| `riot` | Riot | `0bb9fdefc4bde3db` |
| `stockade` | Stockade | `bd6121ad56729dc4` |
| `valkyrie` | Valkyrie | `8be72b3190f3264e` |

### Helicopters

| Name | What it is | Hash |
|---|---|---|
| `buzzard` | Buzzard | `964e35f77d2e6f77` |
| `maverick` | Maverick | `7261f9eaa39b720e` |
| `seasparrow` | Seasparrow | `a71a14de62abc578` |
| `supervolito` | Supervolito | `1b71d2901009eb57` |
| `swift` | Swift | `82db2b6c2c21a79a` |
| `volatus` | Volatus | `d1ac77f0e14dbc67` |

### Planes

| Name | What it is | Hash |
|---|---|---|
| `216cstreamer` | 216cstreamer | `a10bb1f7eda7d841` |
| `dodo` | Dodo | `afbe251620daf34d` |
| `duster` | Duster | `a44599a225b944ee` |
| `duster2` | Duster 2 | `01707a893e970344` |
| `dzy200` | Dzy 200 | `a63baa8e11cbbcff` |
| `dzy80` | Dzy 80 | `82626dc593d0a997` |
| `jet` | Jet | `719e595bd68e4625` |
| `jet2` | Jet 2 | `c4b9356855245200` |
| `mallard` | Mallard | `f9c61f0e90752bed` |
| `mammatus` | Mammatus | `67a1cbfe0addfd54` |
| `nimbus` | Nimbus | `e083106878133705` |
| `shamal` | Shamal | `a12d0adfb58e0bc1` |

### Boats

| Name | What it is | Hash |
|---|---|---|
| `airgator` | Airgator | `10880fec5b245c35` |
| `azure` | Azure | `56a1339ab42cc155` |
| `blade500` | Blade 500 | `0af5430c4343839e` |
| `bombora` | Bombora | `c82c4abaac7897a2` |
| `calder` | Calder | `7929be798b1d0469` |
| `clarion` | Clarion | `e8c66ff6f335d9c2` |
| `cretacean` | Cretacean | `eb823ea1daee0460` |
| `dibnah` | Dibnah | `253f459366e7dc59` |
| `dinghy` | Dinghy | `ca0d7cd291657c2a` |
| `flatdeck` | Flatdeck | `c5bd523449a93c6f` |
| `fortune` | Fortune | `14b868d41cbf2b96` |
| `hemming` | Hemming | `743d62fabe07d567` |
| `inflatableflamingo` | Inflatableflamingo | `3b2b126772b99471` |
| `inflatabletowring` | Inflatabletowring | `b65a13c589daa389` |
| `kayak` | Kayak | `590417b30b283c70` |
| `lurepredator` | Lurepredator | `4788466d317ac90c` |
| `marquis` | Marquis | `bacefd457e065833` |
| `nepa` | Nepa | `32c29d59d28acf7a` |
| `pontoon` | Pontoon | `786497c08fd081f8` |
| `rhode` | Rhode | `9b5ffa9d722ef2d7` |
| `seacab` | Seacab | `00408eadca42bef4` |
| `seaenchantress` | Seaenchantress | `1d607a69053f1e1d` |
| `seashark` | Seashark | `22e9ae3cd4dc5eff` |
| `sedna` | Sedna | `5c11a6e01395a464` |
| `shasa` | Shasa | `59428f74a4ff74e6` |
| `skivvy` | Skivvy | `af87f68524660d3c` |
| `speeder700gt` | Speeder700gt | `eed924e131e0f119` |
| `squalo` | Squalo | `1894b0c683e7e218` |
| `tao` | Tao | `fa7e8f53297907dc` |
| `torlan` | Torlan | `132aa45ae110fedb` |
| `yakuruna` | Yakuruna | `13be53d008ce965f` |

### Industrial & Utility

| Name | What it is | Hash |
|---|---|---|
| `airtug` | Airtug | `f5ccdb992ca0bfd0` |
| `baletrailer` | Baletrailer | `36a5593334cf0b3a` |
| `benson` | Benson | `b1aabbe379e6c06b` |
| `biff` | Biff | `ddef8843112b2f92` |
| `bulldozer` | Bulldozer | `db4399e43a1c19de` |
| `caddy` | Caddy | `7859cdc26928ce2d` |
| `caddy2` | Caddy 2 | `b961de72c18edf77` |
| `crane` | Crane | `f93024c990fa5bee` |
| `digger` | Digger | `c5d7b9cd1ca9d5de` |
| `dump` | Dump | `14a504b2366c4081` |
| `forklift` | Forklift | `1e24e10baa8f013a` |
| `furrowtc2350` | Furrowtc 2350 | `ef09b242b682b9a9` |
| `golfcarthotrod` | Golfcarthotrod | `b59ffda014cf5c1a` |
| `graintrailer` | Graintrailer | `e629c6719a92536f` |
| `guardiantx2` | Guardiantx 2 | `a3ba78a119b73731` |
| `hauler` | Hauler | `a2d98d0bff75babb` |
| `iota` | Iota | `585d8e38d55ed8b4` |
| `mb210` | Mb 210 | `449a8943a9da8b26` |
| `muckspreader` | Muckspreader | `f3482f1c2bba4f6f` |
| `mule` | Mule | `2e5f37f8732e594f` |
| `packer` | Packer | `d9dfb2a33dcc6cd0` |
| `phantom3` | Phantom 3 | `efa16c1fc306c197` |
| `ripley` | Ripley | `61e7a0a5901b7f5c` |
| `rubble` | Rubble | `a8e5b3b75595f855` |
| `sprayer` | Sprayer | `87b4c6dc5b0f23ae` |
| `spreader` | Spreader | `93081c85322f5e40` |
| `telehandler` | Telehandler | `e335f1738a073feb` |
| `tiptruck` | Tiptruck | `81641535832fbd74` |
| `towtruck` | Towtruck | `3f0d910b190db6fc` |
| `tractor2` | Tractor 2 | `384976e3228fb145` |

### Vans & Buses

| Name | What it is | Hash |
|---|---|---|
| `airbus` | Airbus | `eebae6ad3830e800` |
| `boxville` | Boxville | `efbde46d13a6e565` |
| `burrito` | Burrito | `6d2e53bdc0867be1` |
| `bus2` | Bus 2 | `684a6b97b6b0ac27` |
| `bus2dmg` | Bus2 Dmg | `04183f18c5bb63b7` |
| `bus2frag` | Bus2 Frag | `8b94586263ca99c1` |
| `coach` | Coach | `49bcb0cd2d5cee43` |
| `journey` | Journey | `21d5061307a28edc` |
| `minivan` | Minivan | `afb9906d03f76a66` |
| `moocher` | Moocher | `071f190f26c024cc` |
| `rentalbus` | Rentalbus | `8fdcf2bd589c7ca0` |
| `rumpo` | Rumpo | `f1f7ff01f23fe089` |
| `shifter` | Shifter | `72b512241f9bb986` |
| `shuttle` | Shuttle | `c38702a78b32861b` |
| `speedo` | Speedo | `fbe64412fd712ce6` |
| `spritz` | Spritz | `cece28cc3ed61d3e` |
| `taco` | Taco | `17cbd2686317a450` |
| `trotter` | Trotter | `2559ba9e0e35b891` |
| `vivanite` | Vivanite | `bcaf15c845737bdd` |
| `voyager` | Voyager | `2d3ad15fd56bcbc0` |
| `youga2` | Youga 2 | `9694ffec76339500` |
| `yougaxl` | Yougaxl | `96e180fbd7265f71` |

### Police & Service

| Name | What it is | Hash |
|---|---|---|
| `coastguardgranger3600lx` | Coast Guard Granger 3600LX | `eaa63c6e490a96d5` |
| `militarypatriot` | Military Patriot | `4f973e5e23201eb3` |
| `policeapc` | Police APC | `3e44c05a19e2ebbd` |
| `policebison1800` | Police Bison 1800 | `090032e09079f6fe` |
| `policeblast` | Police Blast | `fda9bea1d416f987` |
| `policebrigade` | Police Brigade | `813b4b530e463889` |
| `policebuffalo` | Police Buffalo | `006fb8715d528cae` |
| `policebuffaloclassic` | Police Buffalo Classic | `4a107770fe63d53a` |
| `policebuzzard` | Police Buzzard | `964e35f77d2e6f77` |
| `policecoquette` | Police Coquette | `96f79e5e3405b7e9` |
| `policegauntlet` | Police Gauntlet | `1e4c5b339626c217` |
| `policegranger` | Police Granger | `1226efafee3cce80` |
| `policelandstalker` | Police Landstalker | `0969e976d376e60b` |
| `policelowline` | Police Lowline | `e72c86983fef4c16` |
| `policelurepredatorboat` | Police Lurepredator (boat) | `4788466d317ac90c` |
| `policemontagne` | Police Montagne | `ab8a9425d879b1c4` |
| `policeriot` | Police Riot | `0bb9fdefc4bde3db` |
| `policestanier` | Police Stanier | `bf0a70c52349c98f` |
| `taximinivan` | Taxi Minivan | `afb9906d03f76a66` |
| `taxistanier` | Taxi Stanier | `bf0a70c52349c98f` |
| `valianttempestapolice` | Valiant Tempesta (Police) | `c5dfeb180225a12a` |
