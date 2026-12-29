# Combats du Val d'Aube et des repaires (agent `combat`)

**Drapeau `combatsVal`** (éteint = comme avant). Avec `monstresVal`, bêtes des repaires seulement (ni boss ni donjon) :
vie = facteur d'espèce borné à [0,7 ; 1] x 0,58 ; au plus 2 bêtes frappent le même joueur, les autres tournent autour ;
expérience x 0,75. Chiffres : `data/monstres/equilibrage.combatsVal`.

## Lignes à ajouter (pilote)
- `ServerConfig.lua`, `features` : `combatsVal = false,` ; profil `tranche` : `"combatsVal",` (essai).
- `tests/FeatureFlags.spec.lua` : déclarer le drapeau. Rien dans les `init`, ni texte, ni remote.

## Mesures (`lune run simulations/combat_val_meute`, niveaux 1 à 20, identiques)
| Une bête | 9 à 13 s -> 5,6 à 7,2 s (formule continue : 4,5 à 6,5 s) |
|---|---|
| 2 bêtes, sans rien esquiver | mort possible -> 50 à 71 % de vie perdue |
| 4 loups, sans rien esquiver | mort à 5 s -> mort à 13 s |
| 4 loups, charges et cônes esquivés | mort à 25 s pour 27 s de combat ; les autres meutes de 4 sont gagnées (48 à 86 %) |
| Expérience par minute (trajet de 2 / 4 / 8 s) | +8 à +21 % / +1 à +13 % / -8 à +4 % |

Écus : 0 ou 1 par bête, donc non réduits (jusqu'à +40 % à la minute, sur moins d'un écu par bête). Butin : une bête
tuée plus vite donne aussi plus de matières à la minute.

## `statuts` et `verrouillage` : peuvent entrer dans `tranche` après un essai au téléphone
- `statuts` (sans lui, rien ne change) : le gel complet pose maintenant `freeze` (arrêt des attaques, bête figée).
  Seuls les bâtons feu, givre, damnés, les dagues et les haches posent un état : **l'épée n'en pose aucun**.
  Brûlure, poison et saignement ne se voient que sur la barre de vie (ni chiffre ni couleur).
- `verrouillage` : corrigé, le repère de cible (BillboardGui rangé dans un ScreenGui) ne s'affichait pas ; après un
  moment sans cible, un obstacle pouvait faire lâcher aussitôt.
- Lignes : `ServerConfig.lua`, profil `tranche` : `"statuts", "verrouillage",` (déjà déclarés, rien d'autre).

## Tests
`CombatsVal CombatStatuts CombatVisee LockOn StatusEffects MonstresValSimulation ReperesMonstresService
ReperesMonstres ParcoursTranche IntegrationCombat FeatureFlags`.

## Studio, non testé (aucun essai en jeu ; `MonsterService` n'a pas de test d'exécution)
Loups qui tournent (ni dans un mur ni bloqués, marche lisible), bête figée par le gel, bouton viseur au-dessus de la
compétence 2 et anneau sur la cible, combat contre 4 loups avec esquive et garde.
