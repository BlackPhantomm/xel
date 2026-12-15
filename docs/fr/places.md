# Lieux

Un lieu est un point de la carte où l'on appuie sur une touche : une banque, un garage, un magasin. On les pose en
jeu, là où l'on se trouve : pas besoin de connaître de coordonnées. Les joueurs qui ont droit à un lieu le voient sur
leur carte, et voient à quoi sert la touche quand ils en sont proches.

## En poser un

1. Allez à l'endroit voulu.
2. Tapez `/place add <type> <nom> [étiquette]`. Le type est l'un de ceux du tableau ci-dessous. Le nom est à vous, en
   un seul mot. L'étiquette est ce que les joueurs lisent sur la carte ; sans elle, c'est celle du type.
3. La réponse donne le numéro du lieu, et les réglages possibles.
4. Changez un réglage avec `/place set <numéro> <réglage> <valeur>`.

```text
/place add shop port Magasin du port
/place set 3 stock hardware
```

L'effet est immédiat, pour tout le monde, et reste après un redémarrage.

| | |
|---|---|
| `/place list [type]` | Tous les lieux, avec leur numéro |
| `/place goto <numéro>` | Vous y emmène |
| `/place set <numéro> <réglage>` | Sans valeur : enlève le réglage |
| `/place remove <numéro>` | Enlève le lieu |
| `/place` | Les types qui existent sur ce serveur |

Pour déplacer ou renommer un lieu, enlevez-le et posez-le de nouveau. Deux lieux du même type ne peuvent pas porter le
même nom.

## Les types

| Type | Ressource | Ce qu'on y fait |
|---|---|---|
| `bank` | `xel_banking` | Déposer, retirer, faire un virement, voir ses mouvements |
| `atm` | `xel_banking` | Déposer et retirer, jusqu'à une limite |
| `garage` | `xel_garage` | Ranger son véhicule, en sortir un |
| `impound` | `xel_garage` | Payer pour récupérer un véhicule en fourrière, ou en faire chercher un qui est perdu |
| `dealerdelivery` | `xel_garage` | Récupérer un véhicule neuf. Facultatif : sans lui, ils attendent au garage le plus proche |
| `vehiclespawn` | `xel_garage` | Rien : il dit où apparaissent les véhicules du lieu **du même nom**, et dans quel sens |
| `shop` | `xel_shops` | Acheter des objets |
| `dealership` | `xel_shops` | Acheter des véhicules |
| `office` | `xel_society` | Gérer son entreprise |
| `duty` | `xel_jobs` | Prendre ou quitter son service |
| `armoury` | `xel_jobs` | Prendre l'équipement de son métier |
| `hospital` | `xel_core` | Rien : il dit où l'on se réveille après avoir renoncé. Sans lui, on se réveille sur place |

Un type existe dès que sa ressource a démarré. Sans elle, ses lieux restent enregistrés, mais les joueurs ne les voient
pas. Si vous arrêtez la ressource en pleine partie, ils restent sur la carte jusqu'au prochain redémarrage, sans rien
faire.

## Les réglages

Pour tous les lieux :

| Réglage | Ce qu'il fait | Exemple |
|---|---|---|
| `job` | Seules les personnes de ce métier voient et utilisent le lieu | `/place set 4 job police` |
| `gang` | La même chose pour un gang | `/place set 9 gang causeway` |
| `radius` | À quelle distance il faut être, en mètres. Donnez un nombre | `/place set 4 radius 5` |

Pour certains types :

| Réglage | Type | Ce qu'il fait |
|---|---|---|
| `grade` | `garage`, `impound`, `dealerdelivery` | Avec `job` : à partir de ce grade |
| `heading` | `vehiclespawn` | Le sens des véhicules, en degrés : 0 au nord, 90 à l'ouest |
| `stock` | `shop` | Ce qu'il vend : `general` (sans ce réglage), `hardware`, `clinic` ou `guns` |
| `stock` | `armoury` | La liste d'équipement. Sans ce réglage, celle du métier du joueur |
| `category` | `dealership` | Ne vend que cette catégorie de véhicules : `sedans`, `suvs`, `sports`, `classics`, `muscle`, `offroad`, `motorcycles` ou `vans` |
| `garage` | `dealership` | Le nom du garage où les véhicules sont livrés |

## Exemples

Un garage avec une vraie place de parking, voiture tournée vers l'ouest. Tapez la première ligne devant la porte, la
deuxième sur la place de parking, à moins de 150 mètres :

```text
/place add garage nord Garage du nord
/place add vehiclespawn nord
/place set 8 heading 90
```

Un garage réservé à la police, à partir du grade 1 :

```text
/place add garage police Garage de la police
/place set 9 job police
/place set 9 grade 1
```

Un magasin réservé à un gang :

```text
/place add shop planque Planque
/place set 10 stock hardware
/place set 10 gang causeway
```

## Dans un fichier

On peut aussi écrire des lieux dans `resources/xel_core/config/places.luau`, par exemple pour copier une carte d'un
serveur à l'autre. Ceux-là ont un numéro négatif, et `/place` ne peut pas les changer.

```lua
Config.places = {
	{ type = "bank", name = "centre", label = "Banque du centre", x = 12.5, y = -40.2, z = 9.1 },
	{ type = "office", name = "police", x = 80.0, y = 5.5, z = 9.0, data = { job = "police" } },
}
```

`type`, `x`, `y` et `z` sont obligatoires. Pour les coordonnées, allez sur place et tapez `/coords`. `data` contient
les réglages que donnerait `/place set`. `heading` sert aux `vehiclespawn`.
