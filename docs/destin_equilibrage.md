# Panneau du destin : équilibrage des spécialisations

Statut : logique pure et données prêtes, **non branchées** (aucun appel depuis `DestinyService`).
Tous les chiffres sont des **hypothèses de design à valider par le créateur** en test de jeu.

## Principe

Une spécialisation (ex. `guerrier`) choisit :
- les **branches d'activité** qui comptent (ex. `chasse`) ;
- les **emplacements d'équipement** qui comptent (ex. `arme`, `plastron`) ;
- un **poids** par type de bonus (`degats`, `defense`, `xp`, `ecus`).

Le calcul (`src/shared/logic/DestinyBalance.lua`, fonction `compute`) est borné à chaque étape :

1. **Activité** : les points d'une branche passent par des paliers à rendement décroissant
   (200 points à 100 %, 400 suivants à 50 %, 800 suivants à 25 %). Au-delà, les points ne rapportent plus rien.
   Le bonus d'une branche est plafonné (`trackCap`).
2. **Équipement** : chaque pièce portée donne un bonus fixe, multiplié par la rareté
   (commun 1, rare 1,25, épique 1,5, légendaire 2).
3. **Pondération** de la spécialisation par type de bonus.
4. **Plafond par type de bonus** (`bonusCaps`), toutes sources cumulées.

## Valeurs proposées (`src/shared/data/DestinyTuning.lua`)

| Réglage | Valeur | Effet |
|---|---|---|
| Paliers d'activité | 200 / 400 / 800 pts à 1 / 0,5 / 0,25 | ~600 points effectifs au maximum |
| `perEffectivePoint` | 0,0001 | 0,01 % par point effectif |
| `trackCap` | 0,05 | au plus +5 % par branche |
| Arme (dégâts) | 0,03 | ×2 en légendaire |
| Casque / bottes (défense) | 0,01 | |
| Plastron (défense) | 0,02 | |
| Plafonds | dégâts 35 %, défense 20 %, xp 30 %, écus 30 % | |

Le bonus maximal atteignable est donc borné : le test « tout au maximum » vérifie que
chaque spécialisation reste sous ces plafonds.

## Spécialisations proposées

| Spécialisation | Branches d'activité | Emplacements | Poids |
|---|---|---|---|
| guerrier | chasse | arme, plastron | dégâts 1, défense 0,5 |
| gardien | chasse, villageois | casque, plastron, bottes | défense 1, écus 0,5 |
| artisan | forge, artisanat | arme | écus 1, xp 0,5 |
| explorateur | exploration | bottes | xp 1, écus 0,5 |
| marchand | villageois, forge | casque | écus 1 |

## Points à décider par le créateur

- Les valeurs ci-dessus (paliers, plafonds, poids, bonus par pièce) sont des propositions.
- Deux systèmes coexistent : `Destiny.lua` (niveaux XP exponentiels, bonus linéaires par niveau,
  déjà branché) et `DestinyBalance.lua` (points d'activité, paliers, équipement par spécialisation).
  Il faut choisir lequel alimente les bonus réels, ou une combinaison.
- Une spécialisation choisie par le joueur n'existe pas encore dans le profil.
- Le calcul attend une rareté par emplacement : `DestinyService` devra la retrouver à partir de l'identifiant d'objet.

## Erreurs renvoyées par `compute`

| Raison | Cause |
|---|---|
| `unknown_specialization` | identifiant de spécialisation inconnu |
| `negative_points` | un point d'activité est négatif (refus de toute la requête) |
| `invalid_input` | un point d'activité est NaN, infini ou non numérique |
| `unknown_quality` | rareté inconnue sur un emplacement connu |

Un emplacement inconnu est ignoré sans erreur. Une branche ou un emplacement hors spécialisation ne compte pas.
