# Installation

De zéro à un serveur où l'on peut jouer. Le plus gros du travail, c'est de parcourir la carte pour y poser les
lieux.

Il vous faut :

- Un serveur sixm, build 192 ou plus récent, sous Windows ou Linux. Il n'a besoin ni du jeu ni d'une carte
  graphique.
- Le jeu avec sixm, sur votre propre PC, pour construire la carte.
- [Node.js](https://nodejs.org) 22 ou plus récent pour l'installateur. On peut aussi [copier les fichiers à la
  main](#à-la-main).

## 1. Un serveur sixm qui tourne

Suivez le [guide de sixm](https://github.com/traidy2222/sixm/blob/main/apps/sixm-server/HOSTING.md) (en anglais) :
téléchargez `sixm-server`, mettez-le dans un dossier à lui, lancez-le une fois, répondez à ses deux questions, et
connectez-vous depuis le jeu. Puis arrêtez-le.

Le dossier contient maintenant `server.toml` et `resources/`. Dans la suite de la page, il s'appelle
`C:\mon-serveur`.

## 2. Ajouter XEL

Téléchargez ce dépôt (bouton vert **Code**, puis **Download ZIP**) et décompressez-le où vous voulez. Ouvrez un
terminal dans ce dossier et tapez :

```text
node tools/install.mjs C:\mon-serveur
```

La commande copie les ressources `xel_...` dans votre serveur et désactive trois ressources de sixm incompatibles
avec un serveur roleplay ([lesquelles et pourquoi](#les-ressources-de-sixm)). Elle sert aussi aux mises à jour : les
fichiers que vous avez modifiés ne sont jamais écrasés.

Ajoutez `--template` pour copier aussi l'exemple destiné aux auteurs de scripts, et `--keep-stock` pour ne pas
toucher aux ressources de sixm.

### À la main

Sans Node.js :

1. Copiez les dossiers `xel_core`, `xel_banking`, `xel_garage`, `xel_shops`, `xel_society` et `xel_jobs` du dossier
   `resources/` de ce dépôt vers `C:\mon-serveur\resources\`. Seul `xel_core` est indispensable ; prenez les autres
   selon vos besoins.
2. Dans `C:\mon-serveur\resources\`, ouvrez le fichier `resource.toml` des dossiers `save`, `car` et `peds`, et
   ajoutez cette ligne à la fin de chacun :

```toml
autostart = false
```

### Les ressources de sixm

| Ressource | Sur un serveur roleplay | Pourquoi |
|---|---|---|
| `save` | **Désactivée** | Elle replace elle-même les joueurs et leur apparence, et se bat avec XEL |
| `car` | **Désactivée** | `/car` donne une voiture gratuite à n'importe qui |
| `peds` | **Désactivée** | `F3` donne des voitures et d'autres apparences à n'importe qui |
| `chat` | À garder | C'est là qu'on tape les commandes et qu'on lit les réponses |
| `weapons` | À garder | Sans elle, les armes de l'inventaire ne marchent pas. Par défaut, seuls les admins peuvent y prendre des armes directement |
| `moderation`, `roster`, `voice`, `world` | À garder | Expulsions et bannissements, liste des joueurs, voix, heure et météo |
| `waypoint` | À garder, mais à modifier | Elle permet à **tout le monde** de se téléporter avec `/tp`. Dans `resources/waypoint/server.luau`, sur la ligne qui commence par `local access`, remplacez chaque `"all"` par `"admin"` |
| `race` | Au choix | Des courses entre joueurs. Leur départ utilise la touche `E`, comme les lieux de XEL |
| `playerblips` | Au choix | Montre les joueurs proches sur la carte de chacun |
| `bug`, `crash`, `flight`, `stats`, `traffic`, `god`, `car-tools` | À garder | Aucun rapport avec XEL. `god` et `car-tools` sont réservées aux admins |

Quand sixm se met à jour, il ne touche pas aux fichiers que vous avez modifiés : la nouvelle version attend dans
`resources/.new/`, et la console le rappelle à chaque démarrage. Préférez `autostart = false` à la suppression du
dossier : sous Docker, sixm remet les dossiers manquants.

## 3. Démarrer

Lancez le serveur. La console doit afficher une ligne de ce genre :

```text
[xel_core] XEL 0.1.0 ready: 0 places
```

Tapez `xel` dans cette console : elle dit combien de personnes jouent, et `Database: working`. Tapez `resources` pour
vérifier que chaque `xel_...` tourne. Sinon, voyez
[When something doesn't work](../getting-started/updating.md#when-something-doesnt-work) (en anglais).

## 4. Devenir propriétaire

1. Connectez-vous à votre serveur depuis le jeu. L'interface s'ouvre : créez un personnage.
2. Dans la console du serveur, tapez `players` pour voir votre numéro, puis :

```text
admin add #1
```

Vous voilà admin de sixm (expulsions, bannissements, météo) et de XEL (droit à tout), jusqu'à `admin remove`. Pour
quelqu'un qui doit gérer XEL sans être admin de sixm, donnez plutôt un groupe, pendant qu'il joue :

```text
setgroup 1 admin
```

Les groupes et leurs droits : [Configuration](configuration.md#groupes-du-staff).

## 5. Passer le serveur en français

Mettez `locale = "fr"` à la place de `locale = "en"` dans six fichiers :

- `resources/xel_core/config/config.luau`
- `config.luau` dans `resources/xel_banking`, `xel_garage`, `xel_shops`, `xel_society` et `xel_jobs`

Vous pouvez aussi changer `currency = "$"` en `"€"` dans le premier. Puis redémarrez le serveur.

Les noms des métiers, des grades et des objets restent en anglais : ce sont les lignes `label` des fichiers de
`resources/xel_core/config/`, à traduire sur place. L'aide des commandes du cœur et la plupart des réponses aux
commandes du staff sont en anglais seulement.

## 6. Construire la carte

XEL arrive sans aucun lieu : c'est à vous de décider où se trouve la banque. Allez-y et dites-le. Chaque ligne a un
effet immédiat, et la réponse donne le numéro à utiliser pour les réglages.

D'abord, là où l'on arrive et là où l'on se réveille :

```text
/setspawn
/place add hospital principal
```

Puis la vie quotidienne :

```text
/place add bank centre Banque du centre
/place add atm port
/place add shop coin Épicerie du coin
/place add garage central Garage central
/place add impound ville Fourrière
/place add dealership nord Concession du nord
/place add shop outils Quincaillerie
/place set <son numéro> stock hardware
```

Ensuite la police, et la même chose pour `ambulance` :

```text
/place add office police Bureau du chef
/place set <son numéro> job police
/place add duty poste Accueil
/place set <son numéro> job police
/place add armoury poste Armurerie
/place set <son numéro> job police
```

Gardez au moins un `garage` sans réglage `job` : sans lui, personne ne peut acheter de véhicule. Appelez-le
`central` : c'est le nom du garage où arrivent les véhicules donnés par le staff. Tous les types et leurs réglages :
[Lieux](places.md).

Donnez son premier métier à quelqu'un avec `/setjob <joueur> police 4` : le grade 4 est celui du chef, qui pourra
embaucher les autres.

## 7. Vérifier

1. Appuyez sur `F2` : l'inventaire s'ouvre. Utilisez le pain.
2. À la banque, appuyez sur `E` et déposez quelque chose.
3. Achetez un véhicule, sortez-le au garage, rangez-le.
4. Quittez et revenez. Vous êtes au même endroit, avec les mêmes affaires.
5. Tapez `xel` dans la console : `Database: working`, 0 given up.

Avant d'ouvrir au public, lisez [Backups and updates](../getting-started/updating.md) et
[Platform limits](../limits.md) (en anglais). L'essentiel pour les sauvegardes : sixm en fait une par jour et en garde
sept, dans `data/backups/`. Pour en faire une tout de suite, tapez `db backup xel_core` dans la console.

## Mettre à jour XEL

Faites une sauvegarde, arrêtez le serveur, téléchargez la nouvelle version du dépôt et relancez la même commande :

```text
node tools/install.mjs C:\mon-serveur
```

Les fichiers que vous n'avez pas touchés sont remplacés. Ceux que vous avez modifiés restent, et la nouvelle version
est posée à côté, avec `.new` à la fin du nom : comparez les deux, reprenez ce qui est nouveau, puis supprimez le
fichier `.new`. N'oubliez pas cette étape : un réglage qui manque dans votre fichier n'est pas ajouté tout seul, et peut
provoquer des erreurs.
