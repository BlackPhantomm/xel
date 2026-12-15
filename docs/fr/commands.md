# Commandes

On les tape dans le chat avec une barre oblique : `/whoami`. Dans la console du serveur, sans la barre :
`setgroup 1 owner`.

- `<...>` est obligatoire, `[...]` est facultatif.
- **`<player>`** est le numéro affiché à côté du nom dans la liste des joueurs, l'identifiant du personnage (8 lettres
  et chiffres), ou le début de son prénom si une seule personne correspond. `me` désigne soi-même. Un seul mot : pour
  Ann Moss, tapez `Ann`.
- `/help <commande>` rappelle comment une commande s'écrit.

**Pour qui** donne un [groupe du staff](configuration.md#groupes-du-staff) de la configuration d'origine : ce groupe et
ceux du dessus. C'est modifiable. Les admins du serveur (`admin add` dans la console) et la console elle-même ont
droit à tout.

## Tout le monde

| Commande | Ce qu'elle fait | Exemple |
|---|---|---|
| `/whoami` | Votre nom, identifiant, métier et argent | `/whoami` |
| `/givecash <player> <amount>` | Donne du liquide à quelqu'un à moins de 5 mètres | `/givecash 12 50` |
| `/logout` | Retour à la liste de vos personnages. Pas quand vous êtes à terre | `/logout` |
| `/hudzone <percent>` | Éloigne votre HUD des bords, de 0 à 100, pour suivre la zone de sécurité réglée dans le jeu | `/hudzone 30` |
| `/char [action] [details]` | Choisir un personnage depuis le chat, quand l'interface ne peut pas s'afficher. Seule, elle donne la liste ; avec un numéro, elle joue ce personnage ; avec `new`, elle en crée un | `/char new Ann Moss 1994-03-14 f` |
| `/company` | Le menu de l'entreprise, pour son patron (`xel_society`) | `/company` |
| `/duty` | Prendre ou quitter son service (`xel_jobs`) | `/duty` |
| `/call911 <text>` | Appelle la police et l'ambulance en service. Marche aussi à terre (`xel_jobs`) | `/call911 Accident, deux blessés` |

`/company` et `/call911` peuvent porter un autre nom : voyez la configuration de leur ressource.

## Police

De `xel_jobs`. Pour les métiers de type `law`, en service. L'autre personne doit être à moins de 3 mètres, sauf pour
`/licence`.

| Commande | Ce qu'elle fait | Exemple |
|---|---|---|
| `/cuff <player>` | Menotte quelqu'un. Il faut des menottes ; elles ne s'usent pas | `/cuff 12` |
| `/uncuff <player>` | Enlève les menottes | `/uncuff 12` |
| `/search <player>` | Ouvre ses poches. Ce que vous prenez n'y est plus | `/search 12` |
| `/fine <player> <amount> [reason]` | Lui demande de payer. S'il accepte, l'argent va sur le compte de l'entreprise. Il peut refuser | `/fine 12 250 Garé sur la plage` |
| `/licence give <player> <type>` | Donne un permis (`weapon` à partir du grade 2, `driver` à partir du grade 1). `remove` à la place de `give` pour le retirer | `/licence give 12 weapon` |

## Ambulance

De `xel_jobs`. Pour les métiers de type `medical`, en service, à moins de 3 mètres.

| Commande | Ce qu'elle fait | Exemple |
|---|---|---|
| `/rescue [player]` | Relève quelqu'un qui est à terre ; le plus proche si vous ne nommez personne. Il faut un défibrillateur, qui reste, ou une trousse de secours, qui est consommée | `/rescue` |
| `/treat <player>` | Rend toute sa santé à quelqu'un qui n'est pas à terre, vous compris. Consomme un bandage ou une trousse de secours | `/treat me` |

## Staff : les joueurs

| Commande | Pour qui | Ce qu'elle fait | Exemple |
|---|---|---|---|
| `/playerinfo <player>` | helper | Nom, identifiant, groupe, métier, gang et argent | `/playerinfo 12` |
| `/revive [player]` | helper | Relève quelqu'un ; vous-même si vous ne nommez personne | `/revive 12` |
| `/heal [player]` | helper | Santé complète, plus de faim ni de soif. Pas pour quelqu'un à terre | `/heal 12` |
| `/tpto <player>` | helper | Vous emmène à lui | `/tpto 12` |
| `/tphere <player>` | mod | L'amène à vous | `/tphere 12` |
| `/broadcast <text>` | mod | Une annonce sur l'écran de tous | `/broadcast Redémarrage dans dix minutes` |
| `/openinv <player>` | mod | Ouvre ses poches à côté des vôtres. On peut déplacer des choses | `/openinv 12` |
| `/setgroup <player> <group>` | admin | Donne un groupe. Jamais au-dessus du vôtre, ni à quelqu'un d'un groupe supérieur ou à un admin du serveur | `/setgroup 12 mod` |
| `/setjob <player> <job> [grade]` | admin | Donne un métier. Les grades se comptent à partir de 0 | `/setjob 12 police 2` |
| `/setgang <player> <gang> [grade]` | admin | Met quelqu'un dans un gang. `none` l'en sort | `/setgang 12 causeway 1` |
| `/addmoney <player> <account> <amount>` | admin | Donne de l'argent. Comptes : `cash`, `bank`, `dirty` | `/addmoney 12 bank 1000` |
| `/removemoney <player> <account> <amount>` | admin | Prend de l'argent. Refusé s'il n'en a pas assez | `/removemoney 12 cash 50` |
| `/setmoney <player> <account> <amount>` | admin | Met le compte à ce montant | `/setmoney 12 dirty 0` |

Elles agissent sur des joueurs connectés, avec un personnage.

## Staff : objets et véhicules

| Commande | Pour qui | Ce qu'elle fait | Exemple |
|---|---|---|---|
| `/vehicleinfo [plate]` | mod | Les papiers d'une plaque, ou du véhicule où vous êtes | `/vehicleinfo KTR 482` |
| `/impound [number]` | mod | Met en fourrière un véhicule par son numéro, ou celui où vous êtes | `/impound 7` |
| `/giveitem <player> <item> [count]` | admin | Donne un objet, par son nom dans `config/items.luau` | `/giveitem 12 water 3` |
| `/removeitem <player> <item> [count]` | admin | Retire un objet | `/removeitem 12 pistol` |
| `/clearinventory <player>` | admin | Vide ses poches. C'est définitif | `/clearinventory 12` |
| `/givevehicle <player> <model> [label]` | admin | Un véhicule à son nom, au garage appelé `central`. Le modèle est un code en hexadécimal : il y en a une liste dans `xel_shops/vehicles.luau` | `/givevehicle 12 3d45e1e69ec09232 Berline` |
| `/deletevehicle <number>` | admin | Retire un véhicule à son propriétaire pour de bon. Le numéro est dans `/vehicleinfo` | `/deletevehicle 7` |

## Staff : la carte

| Commande | Pour qui | Ce qu'elle fait | Exemple |
|---|---|---|---|
| `/place add <type> <name> [label]` | admin | Pose un lieu là où vous êtes | `/place add bank centre Banque du centre` |
| `/place set <number> <setting> [value]` | admin | Change un réglage d'un lieu ; sans valeur, l'enlève | `/place set 4 job police` |
| `/place list [type]` | admin | Les lieux et leurs numéros, 40 au plus | `/place list garage` |
| `/place goto <number>` | admin | Vous y emmène | `/place goto 4` |
| `/place remove <number>` | admin | L'enlève | `/place remove 4` |
| `/coords` | admin | Votre position, prête à coller dans un fichier | `/coords` |
| `/setspawn` | admin | Les nouveaux personnages commencent où vous êtes | `/setspawn` |

Tout sur les lieux : [Lieux](places.md).

## Le framework

| Commande | Pour qui | Ce qu'elle fait |
|---|---|---|
| `/xel` | admin | Combien de personnes jouent, si la base de données enregistre bien, les types de lieux |
| `/saveall` | admin | Enregistre tous les personnages maintenant. Inutile au quotidien |

La ressource d'exemple `xel_template`, si vous la lancez, ajoute `/giveflyer <player>` et `/flyercount`.

## Les noms déjà pris

Quand deux ressources ont une commande du même nom, la première dans l'ordre alphabétique l'emporte. Celles de sixm
(`car`, `chat`, `moderation`, ...) viennent avant `xel_...` : **ce sont donc les noms de sixm qui gagnent**. Aucune
commande de XEL n'est dans ce cas aujourd'hui.

`/goto`, `/bring`, `/kick`, `/ban` et `/announce` viennent de la ressource `moderation` de sixm. Elles marchent pour
les admins du serveur, pas pour les groupes de XEL.
