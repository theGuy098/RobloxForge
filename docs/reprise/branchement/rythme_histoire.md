# Rythme de l'histoire, chapitres 4 à 8 (drapeau `rythmeHistoire`)

## Ce qui a été vérifié
Le problème est réel. Même en comptant les quêtes secondaires, un joueur normal attend environ **197 heures** qu'un
niveau monte entre deux quêtes (jusqu'à 10 heures d'affilée). Le chiffre de 270 heures ne comptait que le récit.

Mais la **durée totale** du jeu actuel (environ 217 h) est presque celle du plan (237 h). Le plan compte donc sur
ces heures : ce qui manque, c'est quoi faire pendant ce temps.

Sources d'expérience réellement branchées : monstres, donjons, quêtes du récit, quêtes secondaires, contrats,
récolte, pêche, cuisine. **La forge, le commerce, l'exploration et les soins n'en donnent aucune**, alors que le plan
(11.2) dit que toutes les vies se valent. Les fêtes et les succès ne donnent que des écus.

## Trois réglages (heures par chapitre ; entre parenthèses : attente imposée)
| Chapitre | Plan | Aujourd'hui : normal / pressé | Niveaux plus bas | Quêtes généreuses | Mélange |
|---|---|---|---|---|---|
| 4 | 14 | 13 (11) / 9 (7) | 7 (5) / 6 (3) | 3 (1) / 3 (1) | 5 (2) / 3 (1) |
| 5 | 25 | 22 (20) / 16 (14) | 8 (6) / 6 (4) | 6 (4) / 5 (3) | 7 (5) / 6 (4) |
| 6 | 32 | 32 (30) / 23 (21) | 11 (9) / 9 (6) | 9 (6) / 7 (5) | 11 (8) / 9 (6) |
| 7 | 69 | 61 (59) / 42 (40) | 19 (17) / 14 (12) | 17 (15) / 13 (11) | 21 (19) / 16 (13) |
| 8 | 77 | 80 (77) / 55 (53) | 22 (20) / 16 (13) | 22 (19) / 16 (14) | 25 (23) / 19 (16) |
| **Tout le récit** | 237 | 217 / 155 | 78 / 60 | 67 / 54 | 78 / 61 |
| Plus longue attente (normal) | | 9 h 40 | 3 h 25 | 2 h 45 | 3 h 15 |

Dans chaque case : « normal / pressé ». Chapitres 0 à 3 : inchangés.

- **Niveaux plus bas** (niveaux demandés de moitié au-dessus de 58) : à déconseiller. Le joueur finit au niveau 128
  face à des monstres jusqu'à 70 niveaux au-dessus. Les donjons trop hauts sont alors remplacés par un geste simple.
- **Quêtes généreuses** (chaque quête paie 70 % du chemin jusqu'à la suivante) : mêmes niveaux, mêmes combats.
- **Mélange** (niveaux un peu plus bas, jusqu'à 10 ; 60 %) : entre les deux, sans avantage net.

## Recommandation : « quêtes généreuses »
C'est le réglage mis par défaut. À savoir avant de choisir :
- il reste de l'attente (environ 46 h en jeu normal) : aucun réglage ne la supprime sans tout raccourcir ;
- le niveau 198 arrive vers **67 h au lieu de 237 h** : le jeu monte beaucoup plus vite que le plan.

Pour rester près du plan, on peut payer moins (même réglage) : 50 % donne 109 h de récit, 40 % donne 131 h,
30 % donne 152 h, avec des attentes plus longues (jusqu'à 5 h, 6 h, 7 h d'affilée). L'autre voie est de ne rien
changer et d'ajouter des choses à faire entre les quêtes.

## Lignes du pilote
- `ServerConfig.lua`, features : `rythmeHistoire = false,` (avec `story` et `chapitre4`).
- `tests/FeatureFlags.spec.lua` : `"rythmeHistoire"` dans les listes de drapeaux.
- `simulations/params.json` : **rien à changer**.
- Choix du créateur : une ligne, `Rythme.choisi` dans `src/server/histoire/Rythme.lua` (`"genereux"`, `"mixte"`, `"bas"`).

Branchement déjà fait dans `StoryService` (sous le drapeau). Éteint : le récit est le même qu'avant.

## Comment c'est calculé, et ses limites
`lune run simulations/rythme_histoire`. Suppositions, jamais mesurées en jeu : 4 minutes par objectif, 6 monstres par
minute, premier donjon = 60 monstres, quête secondaire = son geste + 3 minutes. « Normal » fait des quêtes
secondaires quand un niveau le bloque puis chasse ; « pressé » les saute et chasse 1,5 fois plus vite.
Non essayé dans Studio. Le niveau montre le calcul, pas la difficulté ressentie des combats.

**Non compté :** les quêtes secondaires de région (`quetesRegions`), en cours d'écriture par ailleurs au moment du
calcul. Elles réduiraient l'attente : à recompter une fois livrées, avant de choisir le pourcentage.
