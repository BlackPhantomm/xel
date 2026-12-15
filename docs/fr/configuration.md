# Configuration

Tous les réglages, fichier par fichier. Ce sont des fichiers de texte : n'importe quel éditeur les ouvre.

- Après un changement dans `xel_core`, tapez `restart xel_core` dans la console du serveur. Les joueurs continuent avec
  le même personnage, et les autres ressources n'ont pas besoin de redémarrer.
- Après un changement dans une autre ressource, relancez celle-là : `restart xel_shops`, par exemple.

**Comment écrire dedans.** Un texte va entre guillemets : `"Épicerie du coin"`. Un nombre n'a ni guillemets ni
espaces : `15000`. `true` veut dire oui, `false` non, et `nil` « rien ». Chaque ligne à l'intérieur de `{ }` se termine
par une virgule. Ce qui suit `--` est une note pour vous. En cas d'erreur, la ressource ne démarre pas et la console
donne le fichier et la ligne.

**Trouver un réglage.** `death.seconds` désigne la ligne `seconds = ...` à l'intérieur de `death = { ... }`.

| | |
|---|---|
| `xel_core` | [Réglages principaux](#réglages-principaux), [groupes du staff](#groupes-du-staff), [métiers](#métiers), [gangs](#gangs), [objets](#objets), [armes](#armes), [apparences](#apparences), [lieux](#lieux) |
| Les autres | [`xel_banking`](#xel_banking), [`xel_garage`](#xel_garage), [`xel_shops`](#xel_shops), [`xel_society`](#xel_society), [`xel_jobs`](#xel_jobs) |
| Langue | [Passer le serveur en français](installation.md#5-passer-le-serveur-en-français) |

## Réglages principaux

`resources/xel_core/config/config.luau`

### Général

| Réglage | D'origine | Ce qu'il fait |
|---|---|---|
| `locale` | `"en"` | La langue du cœur et de l'interface : `"fr"` ou `"en"`. Les autres ressources ont la leur |
| `currency` | `"$"` | Le signe devant les montants |
| `debug` | `false` | `true` : plus de lignes dans la console |
| `saveSeconds` | `60` | Tous les combien de secondes la position des joueurs est enregistrée, 10 au minimum. L'argent et les objets n'attendent pas : ils sont enregistrés tout de suite |

### L'interface

Dans le fichier, les lignes de `theme` commencent par `--` et n'ont donc pas d'effet : enlevez les deux tirets d'une ligne
pour vous en servir. Le reste garde l'apparence d'origine.

| Réglage | D'origine | Ce qu'il fait |
|---|---|---|
| `theme.accent` | | La couleur principale : ce qui est choisi, le bouton principal. `#` et six chiffres hexadécimaux, comme `"#d9822b"` |
| `theme.surface` | | Le fond des fenêtres. S'il est clair, le texte devient foncé tout seul |
| `theme.text` | | La couleur du texte. Remplacée si elle est illisible sur le fond |
| `theme.style` | `"game"` | `"game"` : des tuiles carrées, comme les menus du jeu. `"glass"` : du verre fumé arrondi |
| `theme.radius` | | L'arrondi des coins, de 0 à 40 |
| `theme.glass` | | L'opacité des fenêtres, de 0 (transparentes) à 1 |
| `theme.font` | | Une police pour les autres textes, installée chez les joueurs, comme `"Segoe UI"` |
| `theme.displayFont` | | Un fichier de police pour les chiffres de l'argent, comme `"fonts/mine.woff2"` |
| `theme.name` | | Le nom du serveur, affiché au choix du personnage. 60 caractères au plus |
| `theme.logo` | | Une image affichée au même endroit : png, jpg, webp, gif ou svg. Mettez le fichier dans `xel_core/ui/`, ajoutez `"ui/logo.png"` à la liste `files` de `xel_core/resource.toml`, et n'écrivez ici que `"logo.png"` |
| `hud` | `"auto"` | Quand l'argent, le métier, la faim et la soif sont à l'écran. `"auto"` : chacun quand il change ou devient bas, et tous tant que la touche `keys.hud` est enfoncée. `"always"` : toujours. `"off"` : jamais |
| `keys.hud` | `"z"` | Maintenue : montre l'argent, le métier, la faim et la soif |
| `hudShift` | `0` | Descend l'argent, en pixels d'un écran de 1080 lignes, si celui du jeu s'affiche au même endroit |
| `keys.cancel` | `"x"` | Arrête une barre de progression qui peut l'être |
| `pad.inventory` | `"rb+down"` | À la manette : ouvre les poches. `""` pour aucun bouton |
| `pad.interact` | `"right"` | À la manette : utilise un lieu. Le jeu garde son propre usage du bouton |
| `keys.inventory` | `"f2"` | La touche de l'inventaire |
| `keys.interact` | `"e"` | La touche des lieux. Elle sert aussi à aller à l'hôpital, une fois l'attente terminée |
| `blips.enabled` | `true` | Les lieux sont marqués sur la carte |
| `blips.max` | `12` | Combien : les plus proches. Le jeu en accepte 20, toutes ressources confondues |

Évitez les touches de sixm : `T`, `F3`, `F8`, `F9`, `F11` et celle sous Échap.

### Les personnages

| Réglage | D'origine | Ce qu'il fait |
|---|---|---|
| `start.money` | 500 en liquide, 2 500 en banque | L'argent d'un nouveau personnage |
| `start.items` | 2 eaux, 2 pains, 1 téléphone | Ce qu'il a en poche. Une carte `idcard` dans cette liste est remplie avec son nom, sa date de naissance et son identifiant |
| `start.job` | `unemployed`, grade 0 | Son métier. C'est aussi celui de quelqu'un dont le métier n'existe pas en ce moment |
| `characters.slots` | `3` | Personnages par joueur, 20 au plus. L'argent et les objets de départ sont donnés ce nombre de fois au plus, personnages supprimés compris |
| `characters.canDelete` | `true` | Les joueurs peuvent supprimer les leurs. Le personnage est caché, pas effacé : il reste dans la base de données |
| `characters.isolate` | `true` | Un joueur qui choisit son personnage est seul dans un monde à part : personne ne le voit |
| `characters.minAge`, `characters.maxAge` | `18`, `90` | Les âges acceptés |
| `characters.spawn` | `nil` | Où commence un nouveau personnage : `{ x = 0, y = 0, z = 0 }`. `/setspawn` en jeu fait la même chose, et l'emporte |

### L'argent

| Réglage | D'origine | Ce qu'il fait |
|---|---|---|
| `money.max` | `1000000000000` | Le maximum d'un compte |
| `money.keepDays` | `60` | Pendant combien de jours la liste des mouvements est gardée. `0` : toujours |
| `money.giveDistance` | `5` | En mètres, pour donner du liquide ou un objet |
| `paycheck.minutes` | `15` | Minutes de jeu entre deux salaires. `0` : pas de salaire |
| `paycheck.account` | `"bank"` | Le compte où ils arrivent |
| `paycheck.fromSociety` | `false` | `true` : les métiers qui ont un compte d'entreprise paient avec. S'il est vide, le joueur est prévenu qu'il n'est pas payé |

Le salaire va à ceux qui sont en service au moment où le temps est écoulé, et dans tous les cas aux métiers qui ont
`offDutyPay`.

### L'inventaire

| Réglage | D'origine | Ce qu'il fait |
|---|---|---|
| `inventory.slots` | `30` | Les emplacements des poches |
| `inventory.maxWeight` | `30000` | Le poids maximum, en grammes |

### La faim et la soif

| Réglage | D'origine | Ce qu'il fait |
|---|---|---|
| `needs.enabled` | `true` | `false` : ni faim, ni soif |
| `needs.hungerMinutes` | `100` | Minutes de jeu pour passer de plein à vide |
| `needs.thirstMinutes` | `70` | La même chose pour la soif |
| `needs.deadly` | `false` | `true` : après 5 minutes à zéro, on s'écroule |

### Les joueurs à terre

| Réglage | D'origine | Ce qu'il fait |
|---|---|---|
| `death.enabled` | `true` | Un joueur qui meurt reste à terre jusqu'à ce qu'on l'aide, ou qu'il renonce. `false` : la réapparition du jeu. Il n'y a alors personne à secourir, ni facture, ni appel à l'ambulance |
| `death.seconds` | `180` | L'attente avant de pouvoir renoncer et aller à l'hôpital. 600 au plus : après 10 minutes, sixm relève les gens tout seul |
| `death.fee` | `500` | Ce que ça coûte. S'il a moins, tout ce qu'il a. Se relever sans aide d'une autre façon coûte la même chose : seuls les secours, `/revive` et les scripts relèvent gratuitement |
| `death.account` | `"bank"` | Le compte qui paie |
| `death.loseItems` | `false` | `true` : renoncer vide les poches. Être secouru, non |
| `death.rejoinDead` | `true` | Quelqu'un qui part à terre revient à terre, et l'attente recommence. `false` : il revient debout |

On se réveille au lieu `hospital` le plus proche. Voyez [Lieux](places.md#les-types).

### Les véhicules

| Réglage | D'origine | Ce qu'il fait |
|---|---|---|
| `vehicles.plate` | `"AAA 000"` | La forme des plaques : chaque `A` devient une lettre, chaque `0` un chiffre. 8 caractères au plus |
| `vehicles.onLeave` | `"garage"` | Où va un véhicule quand la personne qui l'a sorti quitte le serveur, dès que plus personne n'est dedans : `"garage"` ou `"impound"` (la fourrière). Un redémarrage du serveur compte aussi |
| `vehicles.impoundFee` | `500` | Le prix de la fourrière, sauf si un script en fixe un autre |

Chacun peut avoir un seul véhicule dehors à la fois : s'il en sort un autre, le précédent rentre tout seul s'il est
vide. C'est une règle de sixm, pas un réglage.

### Les armes en combat

| Réglage | D'origine | Ce qu'il fait |
|---|---|---|
| `weapons.enforce` | `true` | Un coup porté avec une arme qui n'est pas dans les poches de l'attaquant ne fait rien. Le jeu distribue des armes tout seul, et aucun script ne peut les reprendre : c'est ce qui donne de la valeur aux armes de l'inventaire |
| `weapons.blockUnknown` | `false` | `true` : annule aussi les balles des armes que ce serveur ne connaît pas |

## Groupes du staff

`resources/xel_core/config/permissions.luau`. `Config.groups` est la liste des groupes, du plus bas au plus haut. Chacun
a un nom (`name`), une étiquette (`label`) et des `permissions`, et reçoit en plus celles de tous les groupes
précédents.

| Groupe | Ce qu'il ajoute |
|---|---|
| `user` | Rien. C'est le groupe de tout nouveau joueur |
| `helper` | `/playerinfo`, `/revive`, `/heal`, `/tpto` |
| `mod` | `/tphere`, `/broadcast`, `/openinv`, `/vehicleinfo`, `/impound` |
| `admin` | `"command.*"` : toutes les commandes du staff |
| `owner` | `"*"` : tout |

La permission d'une commande est `command.` suivi de son nom : `"command.setjob"`. On donne un groupe avec
`/setgroup <joueur> <groupe>`. Les admins du serveur (`admin add` dans la console) ont droit à
tout, quel que soit leur groupe.

## Métiers

`resources/xel_core/config/jobs.luau`. `Config.jobs` est la liste des métiers. Le nom (`pecheur`) sert aux commandes et
aux scripts : lettres sans accent, chiffres, `-` et `_`. Ne le changez plus une fois que des gens ont ce métier.

```lua
Config.jobs.pecheur = {
	label = "Pêcheur",
	society = true,
	grades = {
		{ name = "matelot", label = "Matelot", salary = 250 },
		{ name = "capitaine", label = "Capitaine", salary = 500, isBoss = true },
	},
}
```

Mettez ces lignes à la fin du fichier, ou écrivez la même chose à l'intérieur de la liste.

| Réglage | Ce qu'il fait |
|---|---|
| `label` | Ce que les joueurs lisent |
| `type` | `"law"` : les commandes de police de `xel_jobs`. `"medical"` : celles de l'ambulance. Tout autre texte est pour vos scripts |
| `society` | `true` : le métier a un compte d'entreprise |
| `defaultDuty` | `true` : en service dès qu'on reçoit le métier |
| `offDutyPay` | `true` : payé même hors service |
| `grades` | Les grades, du plus bas au plus haut, comptés à partir de 0 |

Dans un grade : `name`, `label`, `salary` (le salaire) et `isBoss` (`true` : ouvre le menu de l'entreprise).

D'origine : `unemployed`, `police`, `ambulance`, `mechanic`, `taxi` et `dealer`. Seules la police et l'ambulance ont du
travail dans cette version. Les autres ont un salaire, un service et une entreprise ; leur travail est à écrire.

Le métier de départ (`start.job`) doit rester dans le fichier. Si vous retirez un métier, ceux qui l'avaient jouent avec
celui de départ, et le retrouvent si vous le remettez.

## Gangs

`resources/xel_core/config/gangs.luau`. `Config.gangs` marche comme les métiers, sans salaire, ni service, ni type. Le
gang `none` doit rester. Deux exemples sont fournis, `causeway` et `saltwater` : renommez-les ou supprimez-les. Un gang
donne accès aux lieux qui ont le réglage `gang` ; rien d'autre ne s'en sert pour l'instant.

## Objets

`resources/xel_core/config/items.luau`. `Config.items` est la liste des objets.

```lua
Config.items.limonade = { label = "Limonade", weight = 400, description = "Bien fraîche.", use = { thirst = 30 } }
```

| Réglage | Sans lui | Ce qu'il fait |
|---|---|---|
| `label` | obligatoire | Ce que les joueurs lisent |
| `weight` | 0 | Le poids d'un seul, en grammes |
| `description` | | Une ligne dans l'inventaire |
| `stack` | `true` | `false` : un par emplacement |
| `use` | | Ce qui se passe quand on l'utilise |

Dans `use` : `hunger` et `thirst` (ajoutés à la faim et à la soif, sur 100), `health = true` (toute la santé), `weapon`
(met une arme en main), `keep = true` (l'objet n'est pas consommé).

Ces objets ne font encore rien quand on les utilise, ils attendent vos scripts : `phone`, `idcard`, `lighter`, `radio`,
`lockpick`, `rope`, `repairkit`, `evidencebag`, `fish`, `scrap`, `weed`, `coke`, `goldwatch`.

Un objet que vous retirez de la liste n'est pas perdu : ceux qui en ont le gardent, sans pouvoir s'en servir, et il
remarche si vous le remettez.

## Armes

`resources/xel_core/config/weapons.luau`. `Config.weaponHashes` dit ce qu'on peut mettre dans la main d'un joueur : `hash`
(le code de l'arme), `lethal` (`true` : surveillée par `weapons.enforce`) et `thrown` (`true` : arme de jet). La liste est
celle de sixm : il y a peu de raisons d'y toucher. Pour retirer une arme du serveur, retirez l'**objet**.

## Apparences

`resources/xel_core/config/models.luau`. `Config.models` contient les apparences proposées à un nouveau personnage : `m`
pour les hommes, `f` pour les femmes. Chaque ligne a un `id`, un `label` et un `model`, le code d'une personne du jeu. Il
y en a d'autres dans `resources/peds/peds.txt`, fourni avec sixm.

## Lieux

`resources/xel_core/config/places.luau`. `Config.places` contient des lieux qui sont toujours là. La plupart des serveurs
le laissent vide et utilisent `/place` en jeu : voyez [Lieux](places.md#dans-un-fichier).

## xel_banking

`resources/xel_banking/config.luau`

| Réglage | D'origine | Ce qu'il fait |
|---|---|---|
| `locale` | `"en"` | `"fr"` ou `"en"` |
| `reach` | `5` | En mètres. Quelqu'un qui s'éloigne davantage doit recommencer |
| `atmLimit` | `2000` | Le maximum par opération à un distributeur. `0` : pas de limite. Ce n'est pas une limite par jour |
| `transferMax` | `1000000` | Le maximum par virement. `0` : pas de limite |
| `history` | `20` | Mouvements affichés, 200 au plus |
| `dateFormat` | `"%d/%m %H:%M"` | L'écriture des dates |
| `pause` | `1` | Secondes entre deux opérations |
| `Config.text` | | Tous les textes, par langue |

## xel_garage

`resources/xel_garage/config.luau`

| Réglage | D'origine | Ce qu'il fait |
|---|---|---|
| `locale` | `"en"` | `"fr"` ou `"en"` |
| `reach` | `10` | En mètres. Quelqu'un qui s'éloigne davantage doit recommencer |
| `anyGarage` | `false` | `true` : chaque garage donne tous les véhicules rangés |
| `accounts` | `{ "cash", "bank" }` | Ce que la fourrière accepte, dans l'ordre affiché |
| `towFee` | `750` | Le prix pour faire chercher un véhicule abandonné, noyé ou détruit. `nil` : la fourrière ne le fait pas |
| `pause` | `3` | Secondes entre deux véhicules |
| `Config.text` | | Tous les textes, par langue |

## xel_shops

`resources/xel_shops/config.luau`, et `vehicles.luau` pour les véhicules.

| Réglage | D'origine | Ce qu'il fait |
|---|---|---|
| `locale` | `"en"` | `"fr"` ou `"en"` |
| `reach` | `5` | En mètres. Quelqu'un qui s'éloigne davantage doit recommencer |
| `accounts` | `{ "cash", "bank" }` | Comment on peut payer, dans l'ordre affiché |
| `maxCount` | `20` | Le maximum d'un objet en un achat |
| `pause` | `1` | Secondes entre deux achats |
| `dealership.share` | `10` | Le pourcentage de chaque vente de véhicule versé à une entreprise. `0` : rien |
| `dealership.society` | `"dealer"` | Cette entreprise |
| `Config.stock` | 4 listes | Ce que vend chaque sorte de magasin. Par objet : `name`, `price`, et au choix `max` (maximum par achat) et `licence` (permis nécessaire) |
| `Config.vehicles` | 8 catégories | Ce que vendent les concessions. Par véhicule : `label`, `model` et `price` |
| `Config.text` | | Tous les textes, par langue, y compris les noms des magasins et des catégories |

Pour ajouter une sorte de magasin, à la fin de `config.luau` :

```lua
Config.stock.peche = {
	items = {
		{ name = "fishingrod", price = 95, max = 1 },
		{ name = "rope", price = 35 },
	},
}
Config.text.fr.stock.peche = "Articles de pêche"
```

Puis, sur un lieu de type `shop` : `/place set <numéro> stock peche`.

## xel_society

`resources/xel_society/config.luau`

| Réglage | D'origine | Ce qu'il fait |
|---|---|---|
| `locale` | `"en"` | `"fr"` ou `"en"` |
| `command` | `"company"` | La commande qui ouvre le menu de partout. `nil` : seulement au bureau |
| `reach` | `5` | En mètres. Un patron qui s'éloigne davantage du bureau doit recommencer |
| `hireDistance` | `5` | En mètres : à quelle distance il faut être pour recevoir une offre d'emploi |
| `accounts` | `{ "bank", "cash" }` | Les comptes du patron d'où vient et où va l'argent |
| `jobless` | `unemployed`, grade 0 | Ce que devient quelqu'un qu'on renvoie |
| `hireGrade` | `0` | Le grade d'un nouveau |
| `pause` | `1` | Secondes entre deux opérations |
| `offerPause` | `10` | Secondes entre deux offres d'emploi |
| `Config.text` | | Tous les textes, par langue |

## xel_jobs

`resources/xel_jobs/config.luau`. Un `grade` est toujours le plus bas autorisé, à partir de 0. Les durées `ms` sont en
millièmes de seconde.

| Réglage | D'origine | Ce qu'il fait |
|---|---|---|
| `locale` | `"en"` | `"fr"` ou `"en"` |
| `reach` | `3` | En mètres, pour tout ce qu'une personne fait à une autre |
| `duty.command` | `true` | `/duty` marche partout. `false` : seulement à un lieu `duty` |
| `duty.never` | `unemployed` | Les métiers sans service |
| `duty.pause` | `10` | Secondes entre deux changements |
| `cuffs.grade`, `cuffs.item`, `cuffs.ms` | `0`, `"handcuffs"`, `2500` | Menotter : qui, avec quel objet, en combien de temps |
| `search.grade`, `search.ms` | `0`, `4000` | Fouiller : qui, en combien de temps |
| `fine.grade` | `0` | Qui peut mettre une amende |
| `fine.max` | `10000` | L'amende la plus élevée |
| `fine.accounts` | `{ "bank", "cash" }` | Où elle est prise, dans cet ordre |
| `fine.pause` | `10` | Secondes entre deux amendes du même agent |
| `licences` | `weapon`, `driver` | Les permis qui existent, et à partir de quel grade on les donne |
| `armouries` | `police`, `ambulance` | Ce que donne une armurerie, gratuitement. Par objet : `name`, `grade`, `max` (combien on peut en porter), `count` (combien à la fois) |
| `rescue.grade`, `rescue.ms`, `rescue.items` | `0`, `8000`, `defib` ou `medkit` | Relever quelqu'un : qui, en combien de temps, avec quoi. `keep = true` : l'objet reste |
| `treat.grade`, `treat.ms`, `treat.items` | `0`, `4000`, `bandage` ou `medkit` | Soigner : la même chose |
| `dispatch.command` | `"call911"` | La commande pour appeler au secours |
| `dispatch.call` | `{ "law", "medical" }` | Les types de métiers qui reçoivent ces appels |
| `dispatch.down` | `{ "medical" }` | Ceux qui sont prévenus quand quelqu'un est à terre. `{}` : personne |
| `dispatch.pause` | `20` | Secondes entre deux appels du même joueur |
| `dispatch.length` | `150` | Longueur d'un appel, en caractères |
| `dispatch.ms` | `12000` | Combien de temps l'avis reste affiché. Il est aussi dans le chat |
| `Config.text` | | Tous les textes, par langue |

## xel_template

L'exemple pour les auteurs de scripts : `locale`, `price` (le prix d'un tract), `reach` (en mètres) et `Config.text`.
