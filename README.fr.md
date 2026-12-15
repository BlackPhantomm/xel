# XEL

[English](README.md)

XEL est un framework roleplay pour les serveurs de [sixm](https://github.com/traidy2222/sixm), un mod multijoueur qui
se programme en Luau. Personnages, argent, métiers, objets, véhicules : il fournit la base d'un serveur, et un seul
objet, `XEL`, aux auteurs de scripts. C'est à sixm ce qu'ESX et QBCore sont à FiveM.

![L'inventaire d'un joueur, avec un coffre ouvert à côté](docs/images/inventory.png)

## Ce que vous avez

- **Des personnages.** Plusieurs par joueur, créés en jeu. On revient où l'on était, avec ce qu'on avait.
- **De l'argent** liquide, en banque et sale, avec la liste de tous les mouvements. Salaires et comptes d'entreprise.
- **Des métiers, des gangs et des groupes de staff**, avec grades et permissions.
- **Des objets** avec emplacements et poids. Des coffres. Les armes sont des objets.
- **Des véhicules** avec leurs papiers, des garages, une fourrière, des concessions.
- **La police et l'ambulance** : service, menottes, fouilles, amendes, permis, secours, appels.
- **Aucune coordonnée à chercher** : banques, magasins et garages se posent en jeu, là où vous êtes, avec `/place`.
- **Des menus et des formulaires depuis le serveur** : la plupart des scripts se passent de HTML et de code côté joueur.
- **Rien de perdu, rien en double** : un paiement se fait en entier ou pas du tout, même si le serveur est coupé net.
- En français et en anglais.

## Installer

Il faut un [serveur sixm](https://github.com/traidy2222/sixm/blob/main/apps/sixm-server/HOSTING.md) et
[Node.js](https://nodejs.org) 22. Téléchargez ce dépôt, puis, dans son dossier :

```text
node tools/install.mjs C:\mon-serveur
```

Lancez le serveur, connectez-vous, créez un personnage, et tapez `admin add #1` dans la console du serveur. Allez
ensuite là où vous voulez la banque et tapez `/place add bank centre`. La suite est dans la
[page d'installation](docs/fr/installation.md), y compris la copie à la main et le passage en français.

## Un script

Un lieu qui vend du café. `resource.toml` cite `xel.luau` (le SDK) et ce fichier, et un admin pose la machine sur la
carte avec `/place add coffee gare`.

```lua
XEL.registerPlaceType("coffee", { label = "Machine à café", prompt = "Acheter un café" }, function(player, place)
	if not player:confirm("Machine à café", "Un café coûte 3 $. Le prendre ?") or not player:isNear(place, 5) then
		return
	end
	-- On ne paie que si ça tient dans les poches, et on ne reçoit que si on a payé.
	local ok, reason = player:buy({ { name = "coffee", count = 1, price = 3 } }, "cash", "Machine à café")
	if not ok then
		return player:notify("Pas de café : " .. reason, "error")
	end
	player:notify("Attention, c'est chaud.", "success")
end)

XEL.registerCommand("cafes", { help = "Combien de cafés vous portez", playersOnly = true }, function(ctx)
	ctx.reply(`Vous portez {ctx.player:itemCount("coffee")} cafés.`)
end)
```

Le [guide](docs/getting-started/scripting.md) (en anglais) construit un métier de pêcheur pas à pas.

## Les ressources

| | |
|---|---|
| `xel_core` | Le framework. La seule indispensable |
| `xel_banking` | Banques et distributeurs |
| `xel_garage` | Garages et fourrière |
| `xel_shops` | Magasins et concessions |
| `xel_society` | Entreprises : le compte, le personnel, les embauches |
| `xel_jobs` | Police, ambulance, appels au secours |
| `xel_template` | Un exemple à copier |

| | |
|---|---|
| ![La liste des personnages](docs/images/characters.png) | ![Argent, métier et messages pendant le jeu](docs/images/hud.png) |
| ![Le menu d'un magasin](docs/images/menu.png) | |

Les images montrent l'interface dans un navigateur, avec des noms et des articles inventés.

## Où en est le projet

Version 0.1.0, pour le **build 192** de sixm.

- Testée sur un vrai serveur sixm, avec des joueurs simulés qui se connectent par le réseau, échangent, travaillent, se
  blessent, partent et envoient n'importe quoi.
- **Pas encore essayée dans le vrai jeu.** Ce qui en dépend (l'interface par-dessus l'image, les armes en main, se
  relever, les voitures qui apparaissent) aura peut-être besoin de corrections.
- Ce que la plateforme ne permet pas encore : [limites](docs/limits.md) (en anglais).

## Documentation

En français : [Présentation](docs/fr/index.md) · [Installation](docs/fr/installation.md) ·
[Configuration](docs/fr/configuration.md) · [Commandes](docs/fr/commands.md) · [Lieux](docs/fr/places.md)

En anglais, pour les scripts : [guide](docs/getting-started/scripting.md) ·
[fonctions](docs/xel_core/server/functions.md) · [venir d'ESX ou de QBCore](docs/from-fivem.md)

[Contribuer](CONTRIBUTING.md) · [Sécurité](SECURITY.md) · [Nouveautés](CHANGELOG.md)

## Licence et remerciements

XEL est sous licence [LGPL-3.0-or-later](LICENSE). Les scripts construits dessus peuvent avoir la licence de votre choix.

- Conçu pour [sixm](https://github.com/traidy2222/sixm), de traidy2222 et ses contributeurs (GPL-3.0-or-later). XEL ne
  contient rien de son code. Seul le joueur de test, dans `tests/client`, utilise sa bibliothèque réseau, et il est donc
  sous GPL-3.0-or-later.
- Les codes des véhicules et des personnes viennent de [Kerosene](https://github.com/ACDevkit/Kerosene) (MIT).
- L'interface utilise les polices [Figtree](https://github.com/erikdkennedy/figtree),
  [Bungee](https://github.com/djrrb/Bungee) et [Barlow Condensed](https://github.com/jpt/barlow), sous licence SIL Open
  Font. Leurs licences sont à côté d'elles, dans `resources/xel_core/ui/fonts`.

XEL n'est affilié ni à sixm, ni aux créateurs du jeu.
