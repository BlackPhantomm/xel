# XEL

XEL est un framework roleplay pour les serveurs de [sixm](https://github.com/traidy2222/sixm), un mod
multijoueur qui se programme en Luau. Il apporte à un serveur les personnages, l'argent, les métiers, les objets
et les véhicules, et donne aux auteurs de scripts un seul objet, `XEL`, sur lequel construire. C'est à sixm ce
qu'ESX et QBCore sont à FiveM.

![Un inventaire, avec un coffre à côté](../images/inventory.png)

Les pages utiles pour ouvrir et gérer un serveur sont en français. Le reste de la documentation, surtout ce qui
concerne l'écriture de scripts, est en anglais pour l'instant.

## Par où commencer

| Vous voulez | Lisez |
|---|---|
| Ouvrir un serveur | [Installation](installation.md), puis [Lieux](places.md) |
| Changer un réglage | [Configuration](configuration.md) |
| Gérer un serveur au quotidien | [Commandes](commands.md), [Sauvegardes et mises à jour](../getting-started/updating.md) (en anglais) |
| Écrire un script | [Writing a script](../getting-started/scripting.md) (en anglais) |
| Reprendre quelque chose de FiveM | [Coming from ESX or QBCore](../from-fivem.md) (en anglais) |

## Ce qu'il y a dedans

| Ressource | Ce qu'elle fait |
|---|---|
| `xel_core` | Personnages, argent, métiers, gangs, groupes du staff, objets, véhicules, faim et soif, joueurs à terre, interface |
| `xel_banking` | Banques et distributeurs |
| `xel_garage` | Garages et fourrière |
| `xel_shops` | Magasins et concessions |
| `xel_society` | Entreprises : le compte, le personnel, les embauches |
| `xel_jobs` | Police, ambulance, appels au secours |
| `xel_template` | Un exemple pour commencer son propre script |

Seule `xel_core` est indispensable. Les autres sont des scripts ordinaires.

## Où en est le projet

Version 0.1.0, pour le build 192 de sixm. Elle est testée sur un vrai serveur sixm avec des joueurs simulés, qui se
connectent par le réseau, échangent, travaillent, se blessent et partent au milieu de tout ça. **Elle n'a pas encore
été essayée dans le vrai jeu.** Ce qui dépend du jeu (l'interface par-dessus l'image, les armes en main, se relever,
les voitures qui apparaissent) aura peut-être besoin de corrections.

Ce que la plateforme ne permet pas encore est expliqué dans [Platform limits](../limits.md) (en anglais).

XEL n'est affilié ni à sixm, ni aux créateurs du jeu.
