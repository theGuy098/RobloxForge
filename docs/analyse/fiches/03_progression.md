# Fiche lot 03 : progression

Lecteur : lecteur-03. Date : 29 décembre 2026. Périmètre : 35 fichiers du lot 03 (23 sources lues en entier, 12 tests lus par leurs titres, selon `lecture = structure`). Aucun test lancé, aucune commande lourde. `registre.py` ne tourne pas ici (git introuvable dans le PATH) : la liste vient de `docs/analyse/REGISTRE.csv`.

## 1. Une ligne par fichier

### Sources client (4)
| Fichier | Ce qu'il fait | Appelé par | État |
|---|---|---|---|
| `src/client/controllers/DeathController.lua` | Écoute `DeathState`, valide le résumé, notifie les abonnés. Aucune requête. | `client/init.client.lua:260` (`startOptional "death"`) | DORMANT (profil `val_daube` seulement) |
| `src/client/ui/pages/CharacterSheetPage.lua` | Page « Fiche » (touche C). Construit la fiche depuis `State` via `CharacterSheet` et `SheetViewModel`. | `Hud.lua:114-116` (loader `characterSheet`) | DORMANT : `ServerConfig.lua:100` drapeau à `false`, absent de `val_daube` |
| `src/client/ui/pages/ClassesPage.lua` | Page « Classes » (touche K) : catalogue des 63 classes, achat des communes via `BuyClassBook`. | `Hud.lua:19, 58` | PRÊT À BRANCHER (dans `val_daube`, via le socle) |
| `src/client/ui/pages/DestinyPage.lua` | Page « Destin » (touche N) : roue sur PC, liste sur tactile. Lit `State.destiny`. | `Hud.lua:20, 59` | PRÊT À BRANCHER. N'affiche pas la spécialisation |

### Sources serveur (4)
| Fichier | Ce qu'il fait | Appelé par | État |
|---|---|---|---|
| `src/server/services/ProgressionService.lua` | XP, Écus, montée de niveau, points de stats, remotes `GetPlayerState`, `IntroSeen`, `AllocatePoint`, `RespecAll`, `RespecStat`, `Debug*`. Expose `onKill`, `rewardKill`, `damageOf`, `destinyBonus`. | `init.server.lua:227`, `DeathService`, `ClassService`, `DestinyService`, `CombatService`, `CombatActionService` | EN LIGNE dans `val_daube`. Absent de `balade` (`ServerConfig.lua:208-236`) |
| `src/server/services/ClassService.lua` | Achat de livres communes près d'un PNJ (`ClassShop`), équipement d'un livre, remotes `Debug*`. | `init.server.lua:230` | EN LIGNE dans `val_daube` |
| `src/server/services/DestinyService.lua` | XP de branche selon l'action (`award`, `action`), chasse par `onKill`, snapshot avec bonus de spécialisation. | `init.server.lua:242`, `ChestService.lua:20` | EN LIGNE dans `val_daube`. Spécialisation : calculée, jamais affichée ni choisie |
| `src/server/services/DeathService.lua` | Mort : prix (`DeathFlow`), objets tombés (`ObjetsTombes`), réapparition au feu de repos, anti-double-compte. | `init.server.lua:172` (`startFeature "death"`) | DORMANT hors `val_daube` (`death` dans le profil `ServerConfig.lua:250`) |

### Données (4)
| Fichier | Contenu | Consommateurs | État |
|---|---|---|---|
| `src/shared/data/ClassData.lua` | 63 classes (30/20/10/3), tirages, prix du livre 300, cooldown 600 s, max 100 livres | `Classes`, `Books`, `ClassService`, `ClassesPage`, `CharacterSheetPage` | EN LIGNE. Naming `baton_*` différent (voir §4) |
| `src/shared/data/DestinyData.lua` | 22 branches (5 activité, 4 équipement, 13 maîtrise d'arme), XP de branche, gains | `Destiny`, `DestinyService`, `DestinyPage` | EN LIGNE |
| `src/shared/data/DestinyTuning.lua` | Paliers d'activité, plafonds, 5 spécialisations | `DestinyService` (via `DestinyBalance`) | PRÊT, mais inerte (voir §3) |
| `src/shared/data/ProgressionData.lua` | Courbe d'XP, stats (6, plafond 60 %, 3 points/niveau), avancements, économie | presque tous | EN LIGNE. Source censée être `simulations/params.json` (non lu) |

### Logique pure (11)
| Fichier | Rôle | Consommateurs | État |
|---|---|---|---|
| `src/shared/logic/Progression.lua` | XP requise, XP d'un monstre, écart de niveau, `applyXp`, `removeXp`, `fitStatPoints` | `ProgressionService`, `DeathService`, `DeathFlow` | EN LIGNE |
| `src/shared/logic/Stats.lua` | Valeur des stats, plafond, `allocate`, `respec`, avancements tous les 100 niveaux | `ProgressionService`, `CharacterSheetPage`, `ProgressionService.snapshot` | EN LIGNE. Réattribution payante encore active |
| `src/shared/logic/Destiny.lua` | Niveau d'une branche, `add`, `bonus` plafonné, `specializationBonuses` | `DestinyService`, `ProgressionService` | EN LIGNE |
| `src/shared/logic/DestinyBalance.lua` | Calcul borné d'une spécialisation (paliers, plafonds, poids) | `Destiny.specializationBonuses` | INCOMPLET : appelé seulement par `DestinyService.snapshot` |
| `src/shared/logic/Classes.lua` | Tirage de rareté/classe, bonus de stats, affinité, bonus de forge | `ClassService`, `CharacterSheet` | EN LIGNE |
| `src/shared/logic/Books.lua` | Livres : grant, buy, equip (cooldown), take. Un livre équipé ne se retire pas | `ClassService`, `DialogueService.lua:14` | EN LIGNE |
| `src/shared/logic/DeathPenalty.lua` | Prix d'une mort : monstre (-33 % d'un niveau, -10 % d'usure), joueur (20 % par objet), seuils 5 et 100 | `DeathFlow` | PRÊT À BRANCHER (flag `death`) |
| `src/shared/logic/DeathFlow.lua` | Applique la mort au profil : calcule tout, puis écrit. Cooldown 5 s | `DeathService` | PRÊT À BRANCHER (flag `death`) |
| `src/shared/logic/CharacterSheet.lua` | Cinq sections de la fiche (Attributs, Offense, Défense, Résistances, Utilitaire), omissions signalées | `CharacterSheetPage` | PRÊT À BRANCHER (flag `characterSheet`) |
| `src/shared/logic/SheetViewModel.lua` | Formats signés, tri des stats, état de l'équipement, vue de la fiche | `CharacterSheetPage` | PRÊT À BRANCHER |
| `src/shared/logic/Mastery.lua` | Maîtrise de forge et de métier, niveaux 1 à 100, bonus | AUCUN hors tests (grep) | DORMANT |

### Tests (12, lus par titres)
| Fichier | Périmètre | État |
|---|---|---|
| `tests/Books.spec.lua` | achat, attribution, équipement, 10 000 opérations aléatoires | vivant |
| `tests/CharacterSheet.spec.lua` | structure, attributs, offense, défense, résistances | vivant |
| `tests/Classes.spec.lua` | catalogue 63 classes, rareté, affinité, forge | vivant |
| `tests/DeathFlow.spec.lua` | prix monstre et joueur, cooldown, respawn | vivant |
| `tests/DeathPenalty.spec.lua` | règles du PD §14.1 | vivant |
| `tests/Destiny.spec.lua` | niveaux, bonus, fusion avec DestinyBalance | vivant |
| `tests/DestinyBalance.spec.lua` | paliers, plafonds, monotonie | vivant |
| `tests/IntegrationProgression.spec.lua` | création, tutoriel, niveau 1 à 30, succès, récompense quotidienne | vivant (ne ferme rien d'autre) |
| `tests/Mastery.spec.lua` | courbe de forge, gain, bonus | vivant, mais teste un module dormant |
| `tests/Progression.spec.lua` | courbe de temps, XP, écart de niveau, `applyXp` | vivant |
| `tests/SheetViewModel.spec.lua` | formats, tri, équipement, vue | vivant |
| `tests/Stats.spec.lua` | stat, plafond, réattribution, avancements, affinité | vivant |

## 2. Comment ça marche ensemble
1. Un monstre meurt côté combat. `ProgressionService.rewardKill(player, level, factor, species)` (`ProgressionService.lua:164`) calcule l'XP (`Progression.monsterXp`, `Destiny` bonus `xp`) et les Écus (`Stats.hourlyIncome`, `monsterGoldFactor`).
2. `ProgressionService.grant` (`:123`) applique l'XP (`Progression.applyXp`, `:191`), ajoute 3 points par niveau gagné (`:133`), pousse `StateChanged`.
3. Les abonnés `onKill` (`ProgressionService.lua:153`) reçoivent la mort : `DestinyService` (`:105`) donne l'XP de chasse, de l'arme et des pièces portées.
4. Le joueur dépense ses points : remote `AllocatePoint` (`ProgressionService.lua:215`) → `Stats.allocate` (`Stats.lua:87`). Réattribution : `RespecAll` / `RespecStat` (`:231`, `:244`) → `Stats.respec` (`:121`), payée en Écus.
5. Livres de classe : `BuyClassBook` / `UseBook` (`ClassService.lua:112`, `:128`) → `Books.buy` / `Books.equip`. La classe active change `ClassChanged`.
6. Mort : `Humanoid.Died` → `DeathService.settle` (`DeathService.lua:367`) → `causeOf` → `charge` (`:270`) → `DeathFlow.canPenalize` (cooldown 5 s), `DeathFlow.apply` (calcule, puis écrit), lot d'objets tombés (`showBag`, `:213`), remote `DeathState`. Le client reçoit `DeathController`.
7. Sauvegarde : tous les champs passent par le profil `DataService` (non lu dans ce lot).

## 3. État de chaque système (un mot)
- XP, niveaux, Écus, points de stats : **EN LIGNE** (`val_daube`).
- Réattribution payante des stats : **EN LIGNE** (encore présente, à retirer selon le guide §5).
- Livres de classe et classes : **EN LIGNE** pour les communes. Les rares et au-dessus arrivent par quêtes (non lues ici).
- Panneau du destin (branches d'XP, bonus généraux) : **EN LIGNE**.
- Bonus de spécialisation : **INCOMPLET** : pas de choix (aucune écriture de `data.specialization` hors `DataSchema`), pas d'affichage client, pas d'effet en combat. Seuls `CombatService.lua:235` et `CombatActionService.lua:181` lisent le bonus général, pas celui-ci.
- Mort : **PRÊT À BRANCHER** (flag `death` dans `val_daube`, pas dans `balade`).
- Fiche du personnage : **PRÊT À BRANCHER**, flag `characterSheet = false` (`ServerConfig.lua:100`), absent de `val_daube`.
- Maîtrise (`Mastery.lua`) : **DORMANT**. Aucun `require` hors tests. La maîtrise qui vit dans le jeu est celle du destin (`maitrise_*`, `DestinyData.lua:97-205`).
- Donjons : `DeathService.spared` (`:108`) dépend de `dungeons` (`ServerConfig.lua:118`, éteint).

## 4. Pour brancher
- Drapeau `death` : déjà dans `val_daube` (`ServerConfig.lua:250`). Rien d'autre à brancher pour la mort : le code est là.
- Drapeau `characterSheet` : l'allumer (`ServerConfig.lua:100`) **et** l'ajouter à `val_daube` ou à un profil, après un essai en Studio. Le mécanisme exact de chargement du loader (`Hud.lua:114`) n'a pas été lu : à vérifier.
- Remotes déjà déclarées : `GetPlayerState`, `IntroSeen`, `AllocatePoint`, `RespecAll`, `RespecStat`, `BuyClassBook`, `UseBook`, `GetClassState`, `GetDestinyState`, `DeathState`, `StateChanged`, `ClassChanged`, `DestinyChanged`. Les `Debug*` sont réservés à Studio (`RemoteService.lua:28-35, 173-175`).
- Champs du profil : `level`, `xp`, `stats`, `unspentPoints`, `ecus`, `classId`, `books`, `classChangedAt`, `destiny`, `specialization` (défaut `""`, `DataSchema.lua:360`), `lastSafe`, `items`, `equipment`, `equippedWeaponId`, `materials`, `consumables`.
- Objets attendus dans la place : tag `ClassShop` (un PNJ bibliothécaire, `ClassService.lua:29`), tag `FeuDeRepos` (auberge, camp, `DeathService.lua:48`), tag `ObjetsTombes` (créé par le code).
- Textes : clés `class_<id>`, `stat_<nom>`, `ui_destin_*`, `ui_fiche_*`, `crime_objets_tombes`, `crime_ramasser`, `hud_error_<raison>`. Présence non vérifiée (`Strings.lua`, hors lot).

## 5. Pièges et bugs vus
1. **Mauvais nom de catégorie pour les bâtons** : `ClassData.lua:133, 140, 147, 154` écrit `baton_feu`, `baton_givre`, `baton_lumiere`, `baton_damne`. Partout ailleurs : `batons_feu`, `batons_givre`, `batons_lumiere`, `batons_damnes` (`DestinyData.lua:177, 186, 195, 204` ; `LoadoutService.lua:152-155`, `CombatConfig.lua:29-32`). `baton_damne` ne correspond à rien. Aucune lecture de `weaponCategory` trouvée dans ce lot : le risque est pour la suite (classes liées aux armes).
2. **Horloge incohérente dans `DeathService`** : `DeathService.lua:336` compare `os.clock()` alors que le reste du service passe par `currentTime()` (`:83`, qui utilise `deps.now`). En test avec une horloge injectée, `causeOf` ignore l'horloge de test. En jeu, le délai de 10 s dépend de la source de `CombatService.lastBlow` (`blow.at`, non lu) : à vérifier.
3. **Règle de réattribution** : `ProgressionService.lua:244-255` remet des points à la réserve. Ce chemin est encore actif, en contradiction avec le guide §5 (points automatiques). Pas un bug : un écart (voir §6).
4. **Spécialisation sans sortie** : `DestinyService.lua:44-53` calcule un bonus que personne ne lit. Un joueur ne peut pas choisir sa spécialisation (`specialization` reste `""`). C'est dormant, pas faux.
5. **Fiche : clé de section** : `CharacterSheetPage.lua:311` utilise `section.title .. "|" .. lineIndex` pour l'état ouvert/fermé. Deux sections de même titre partageraient l'état. Aucune aujourd'hui.
6. **Types de données** : `DestinyPage.lua:53` annote `DestinyData.Track?`, un type qui n'est pas exporté par la table du module. Effet : erreur de typage seulement, pas à l'exécution.
7. **`ProgressionData.lua:75`** : `pointsPerLevel = 3`. Le plan et le guide parlent de 1,5 point automatique et 1 point de compétence (guide §5.1). Ce chiffre sert à `DeathService.lua:292` (via `PlayerDefaults.lua:31`). Un changement ici déplace aussi la règle de perte de niveau.
8. **Fusion des chiffres** : `Destiny.lua:82-89` (`add`) ne vérifie pas `amount` non fini (il vérifie seulement `<= 0`). `DestinyService.gains` (`DestinyData.lua:208-215`) sont des entiers, donc sans effet aujourd'hui.
9. **Caps différents** : `DestinyData.lua:22` plafonne un type de bonus à 0.5 ; `DestinyTuning.lua:46-51` à 0.35 (degats), 0.2 (defense), 0.3 (xp, ecus). Deux plafonds pour un même bonus : à clarifier avant la spécialisation.
10. **Require relatif** : `DeathFlow.lua:7-10`, `CharacterSheet.lua:10-15`, `SheetViewModel.lua:8`, `Mastery.lua:8-15`. La convention `require("./X")` est partout dans `data/`. `Mastery.lua` ajoute une garde `if game ~= nil`, les autres non. Si le moteur Roblox ne résout pas cette forme, ces modules casseraient au chargement. Non vérifié dans Studio.

## 6. Écarts avec le plan et avec `GUIDE_INTERFACES_ET_JEU.md`
- **Stats automatiques (guide §5)** : le code garde `pointsPerLevel = 3`, la répartition à la main (`AllocatePoint`), la réattribution payante. Le guide demande `autoPointsPerLevel = 1.5` et `skillPointsPerLevel = 1`, et de retirer `AllocatePoint` et `RespecStat`. Aucun de ces champs n'existe. Plan à corriger ou à décider.
- **Maîtrise (guide §6.5)** : le guide dit que la maîtrise d'arme « existe déjà ». Vrai pour le destin (`maitrise_*`). `Mastery.lua` (forge et métier) est dormant. Le guide ne le sait pas.
- **Page du Destin (guide §6.5)** : existe (`DestinyPage.lua`), mais la roue n'est pas la forme décrite par le guide (roue en PC, liste sur tactile, pas d'arbre).
- **Balade (guide §10.2, étapes A à D)** : le profil `balade` n'a ni `ProgressionService`, ni `ClassService`, ni `DestinyService`, ni `death` (`ServerConfig.lua:208-236`). Les étapes A à D ne tournent donc que dans `val_daube`. Le guide suppose une tranche jouable en balade.
- **Fiche (guide §4.3)** : la fiche n'est pas reprise dans le modèle de page unique proposé (`PageListeFiche`). Écart à noter.
- **Plan directeur** : non lu (hors lot). Les commentaires citent PD §11.1 (`Progression.lua:62`, `ProgressionData.lua:62`) et PD §14.1 (`DeathPenalty.lua:2`, `DeathFlow.lua:2`). Vérifié seulement sur les chiffres de ces commentaires, pas sur le texte du plan.
- **`simulations/params.json`** : `ProgressionData.lua:3` dit qu'il en est la source. Non lu : la cohérence n'est pas prouvée ici.

## 7. Non lu ou non vérifié
- Les 12 tests : titres seulement, pas le corps (selon `lecture = structure`).
- `DataService`, `DataSchema`, `DeathDrops`, `PlayerService`, `Strings`, `RemoteDefinitions`, `State`, `Hud` (corps), `Theme`, `PageManager` : hors lot, cités seulement.
- `simulations/params.json` et `PLAN_DIRECTEUR.md` : hors lot.
