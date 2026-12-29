# Orrevane : le jeu tel qu'il est

Première version, 29 décembre 2026. Branche `claude/orrevane-relance-1229`, commit `f68fdeb8`, avec des fichiers en cours de modification au moment de la lecture : des numéros de ligne peuvent bouger.

**Vérifié** = lu dans le code. **Supposé** = non prouvé. Rien n'a été lancé : ni Studio ni tests. En cas de désaccord avec une fiche, `fiches/00_controle_pilote.md` gagne. Les fiches et `SYSTEMES.csv` datent d'avant plusieurs branchements : pour savoir ce qui démarre, seuls `ServerConfig.lua` et les deux `init` font foi.

## 1. Ce qui se joue aujourd'hui

Le profil par défaut est `balade` (`ServerConfig.lua`). L'attribut `Profil` sur `ReplicatedStorage.Shared` peut le changer. **Vérifié.**

### `balade` : la version par défaut
Une promenade. Aucune sauvegarde n'est lue ni écrite.

| Moment | Ce que fait le joueur |
|---|---|
| 0 min | Il apparaît directement : pas de menu, pas de sac, pas de combat |
| Ensuite | Il marche dans le monde : cycle de 6 min de jour et 2 min de nuit, eau, rayons, horizon, sons d'ambiance |
| À tout moment | Il ouvre la carte et se téléporte (voyage libre, réservé aux essais) |

### `val_daube` : le jeu en construction (jamais joué en entier)
Parcours **théorique**, lu dans le code. Les minutes sont des ordres de grandeur.

| Minutes | Ce qui se passe |
|---|---|
| 0 à 1 | Menu d'arrivée. Pas de scène d'ouverture (`ouverture` éteint) |
| 1 à 3 | Tutoriel : marcher, regarder, attaquer dans le vide, esquiver, sac, carte. Aucun bandeau d'indice (`tutorialHints` éteint) |
| 3 | Le tutoriel attend « récolter » et « ramasser un butin » : ni récolte ni monstre ne tournent. On ne passe que par le journal |
| 3 à 13 | Prologue : la fête, parler à des habitants, voir le forgeron, ramasser des éclats. **Supposé** : ces habitants et ces objets sont bien posés dans la place |
| 13 | **Blocage** : « chasser 5 petites bêtes ». Aucun monstre (`monstresVal` éteint) et le remplaçant prévu ne s'active pas (voir risque 1) |

Ensuite, même sans ce blocage : récolte, forge dans le nouveau monde (`postesValDAube` éteint) et donjon (`dungeons` éteint) manquent. Le joueur ne peut ni mourir au combat ni se battre.

## 2. La carte des systèmes

```
ServerConfig (profil) -> init.server / init.client
RemoteService <-> écrans et contrôleurs            (le serveur décide)
PlayerService -> DataService -> profil v11         (tous lisent et écrivent ce profil)

ReperesMonstres -> MonsterService -> CombatService <- CombatActionService <- CombatController
      |                                   |-> SkillService, FinisherService, VfxService
      v
 mort d'un monstre -> ProgressionService (XP, écus) -> Destiny
                   -> LootService -> ForgeService (sac) -> pages, marché, échanges
                   -> GameEvents -> QuestService, StoryService, RewardService, Reputation
NpcService -> conversation, arrivée dans un lieu -> GameEvents
DialogueService <- StoryService (histoire et choix)
DeathService <- CombatService (dernier coup) -> DeathPenalty, objets tombés
Matériaux (récolte, butin) -> CraftingService / ForgeService -> objets -> défense, dégâts
```

Trois points à retenir :
- `GameEvents` est le carrefour : un système qui n'y émet rien ne fait avancer aucune quête.
- Les monstres du Val d'Aube vivent dans `Workspace.Greybox`, le dossier que le client regarde. Le nom en dur n'est donc pas un bug.
- `MonsterModelService` (allumé dans `val_daube`) attend `ReperesMonstresService` pour charger un modèle. Sans `monstresVal`, il ne charge rien.

## 3. Branché, prêt, incomplet, à créer, dépassé

| État | Systèmes |
|---|---|
| **Branché dans `balade`** | lumière, météo, eau, rayons, horizon, terrain du continent, carte, voyage libre, son d'ambiance, pas, mouvement, anti-triche (observation seule), rapport d'erreurs |
| **Branché dans `val_daube`** | sauvegarde v11, progression, classes, destin, forge ancienne et artisanat, arsenal, combat, compétences, finitions, PNJ, boutique, quêtes, dialogue, histoire, guidage, mort, gestes d'interface, roue des gestes, chargement de modèles. **Jamais vu dans Studio pour une bonne partie** |
| **Prêt : initialisé, drapeau éteint** | `monstresVal`, `postesValDAube`, `habitantsVal`, `statuts`, `verrouillage`, `ouverture`, `dungeons`, `guilde`, `reputation`, `coffres`, `passeurs`, `pvp`, `crime`, `prison`, `trade`, `social`, `bossEchelle`, `atelier`, `hazards`, `rewards`, `cinematics`, `characterSheet`, `training`, `leaderboards`, `mounts`, `house`, `worldState`, `worldEvents`, `bossTelegraph`, `music`, `monetisation`, `liveOps`, `admin` |
| **Écrit mais absent des deux `init`** | `ForgeGestesService` et `ForgeController` (forge en cinq gestes), `GatherRegionService` et `RecolteController`, `PecheService`, `RepasService`, `RiftService`, `VegetationContinent`, `FauneAmbianceController`, `NpcIdleController`, arbres et villes en niveaux de détail, `HitFeelController`, `MusicDuck`. Des agents y travaillent peut-être : revérifier |
| **Incomplet** | prologue (voir §1) ; remplacement des anciennes espèces (`remplacements.lua` : liste des prêts vide, **fiche 11**) ; spécialisation du destin (jamais choisissable) ; classes non communes (rien ne les donne en jeu) ; pitié du butin (aucun appel serveur) ; `settingsScreen` (allumé mais aucun démarrage client à ce nom) ; `keyBindings`, `rifts` |
| **À créer** | barres de vie à côté des cibles, marque sur l'avant-bras et caméra à la première personne, expérience qui vole vers la marque, stats automatiques et arbre de nœuds, page unique liste et fiche, profil d'essai `tranche`, qualité des objets, matières du terrain posées par le code hors ancien monde (**supposé** nécessaire) |
| **Dépassé** | ancien monde (`AncienMonde`, `WorldService`, `GreyboxService`, `CaveService`, profil `ancien`), `GatherService`, `ChestService`, slime d'accueil, `Cooking.lua`, `Durability.efficiency` |

## 4. Doublons, et lequel garder

Ce sont des **propositions**, à confirmer avant de supprimer.

| Doublon | Garder | Condition |
|---|---|---|
| `ForgeService` / `ForgeGestesService` | `ForgeGestesService` pour créer une arme ; `ForgeService` pour le sac, équiper, vendre | Un seul écrit un objet neuf. Couper `ForgeFree` avant de brancher |
| `GatherService` / `GatherRegionService` | `GatherRegionService` | drapeau `recolte` à déclarer (**fiche 15**) |
| `NpcService` / `NpcValDAubeService` | les deux : le second complète le premier | vérifier qu'aucun habitant n'est posé deux fois (**supposé**) |
| Prologue ancien (`MainQuest`) / `histoire/Prologue` | `histoire/Prologue` | relire le tutoriel, qui vise encore un PNJ de l'ancien |
| `Craft` / `CraftRecipe` | un seul chemin (`CraftingService`) | |
| `BuyWeapon` (forgeron) / `ShopBuy` | `ShopBuy` | |
| `CookingData`, `Cooking` / `CuisineData`, `Cuisine` | `Cuisine` | `RepasService` à brancher, drapeau à déclarer |
| `HitFeelController` / `CombatController` et `VfxPlayer` | les deux derniers | ne pas brancher les trois : secousses doublées |
| `StatusEffects` / `combat/Statuts` et `Skills` | `Statuts` et `Skills` | |
| `Mastery` / maîtrise du destin | destin | |
| `SettingsPage` / `SettingsScreen` | `SettingsScreen` | |
| `Accessibility.rebind` / `KeyBindings.assign` | `KeyBindings` | |

## 5. Les dix risques les plus graves

1. **Le prologue s'arrête** (vérifié dans le code, non reproduit). `StoryService` ne fournit jamais `context.ready`. Or sans lui, `StoryFlow.effective` (`StoryFlow.lua:135-138`) garde l'objectif écrit, et `progressFor` n'accepte le remplaçant que pour un donjon (`:310-372`). Le commentaire `:134` dit le contraire. Les objectifs liés sans remplaçant sont sautés (`:221`), même si le service tourne. Correction : passer `ready` (même vide), avec un test.
2. **Aucun monstre dans aucun profil** : le cœur des dix minutes parfaites manque.
3. **Rien ou presque n'a été vu dans Studio** : écrans, services récents, chemins `require("./...")`, terrain et lumière portés par la place.
4. **Dépôt public** : un enregistrement de conversation à la racine contient une donnée personnelle (`PROGRES.md`, question 1). Le créateur doit trancher.
5. **Fuite de l'histoire** : des fichiers reçus par le joueur nomment une faction cachée (`PROGRES.md`, question 3).
6. **Sauvegarde sans plafonds** : écus sans borne haute, objets tombés non validés, sac qui peut dépasser 2 000 objets puis ne plus se sauvegarder (dernier point **supposé**).
7. **Deux forges** : brancher la nouvelle sans couper l'ancienne risque des objets en double.
8. **Téléphone** : parcours complet de `Greybox` à chaque image (barre de boss), liste entière de la carte d'un coup (lumières du soir), aperçus 3D par icône. **Supposé**, à mesurer.
9. **Anti-triche en observation** (`AntiCheatService.lua:23`, `ENFORCE = false`) : à décider avant toute sortie ou échange entre joueurs.
10. **Plusieurs agents sur les mêmes fichiers**, documents vite périmés (`SYSTEMES.csv`, fiches) : on réécrit ce qui existe ou on croit mort ce qui tourne.

## 6. Les dix défauts du plan directeur (§24.1)

| N° | Défaut | État | Preuve |
|---|---|---|---|
| 1 | Prologue impossible à finir | **Encore là**, autre cause | les faits partent (`NpcService.lua:1121`, `StoryService.lua:261`, `ReperesMonstresService.lua:186`) ; blocage : risques 1 et 2 |
| 2 | `talk` pas émis à l'ouverture d'un dialogue | Corrigé, à voir dans Studio | `NpcService.lua:463-465`, `GameEventMap.lua:232-242` |
| 3 | Dialogues : seul `giveXp` marche | Corrigé, à voir dans Studio | `DialogueFlow.lua:455-548`, `DialogueService.lua:121-159` |
| 4 | Chapitres d'histoire non utilisés | Corrigé, à voir dans Studio | `StoryService.lua:509-514`, `StoryFlow.lua` (un seul service, avec choix) |
| 5 | La mort n'a aucun prix | Corrigé, à voir dans Studio | `init.server.lua:196-197`, drapeau `death` de `val_daube` |
| 6 | Pas de combat entre joueurs | Code présent, **éteint** | `PvpService.lua:597`, drapeau `pvp` |
| 7 | Donjons, boss de monde et phases sans combat | Code présent, **éteint** ; phases à voir | `DungeonService.lua`, drapeaux `dungeons`, `worldEvents`, `bossTelegraph` |
| 8 | Objet équipé vendable | Corrigé | `MarketLedger.lua:29-39` |
| 9 | Boss revenus en 6 s, dernier coup seul payé | Corrigé, à voir dans Studio | `ReperesMonstresService.lua:193-236` (partage et délai) |
| 10 | Esquive et armure sans effet | Corrigé, à voir dans Studio | `CombatService.lua:223-245`, `CombatActionService.lua:666-676` |

## 7. Bugs encore présents (code rouvert)

### Combat
- Effets d'une couche détruits à 2,5 s au plus, même s'ils doivent durer plus (`VfxPlayer.lua:1074`). Effet visible **supposé**.
- Le client mémorise le dossier des modèles au chargement (`MonsterVisuals.lua:34-35`) : un dossier créé après est ignoré (**supposé** rare).
- `BossBar` parcourt les monstres à chaque image (`BossBar.lua:93-96`).

### Monstres
- Aucun dans le jeu (état, pas bug) : `monstresVal` est absent de tous les profils.
- L'heure du serveur ignore le cycle court du profil (`GameClock.lua:28`). Sans effet tant que `balade` n'a pas de monstres ni de PNJ.

### Objets et quêtes
- Prix du forgeron : arguments douteux, niveau fixé à 10 et niveau de l'arme passé comme numéro de modèle (`Smithing.lua:229`). Intention **supposée**.
- Sac plein : l'équipement gagné est perdu, le joueur est seulement prévenu (`LootService.lua:80-85`).
- `ClassService.grantBook` (`:90`) n'est appelé que par des commandes d'essai.
- La garantie de rareté (`LootPity`) n'est appelée par aucun fichier serveur.
- Tutoriel : « récolter » sans service dans `val_daube` (`TutorialData.lua:36`) ; l'étape PNJ vise `anse_aux_mouettes_forgeron` (`:135`).

### Interface
- Textes de cuisine non chargés (`StringsExtra.lua` ne cite pas `Cuisine`) : les clés s'afficheraient brutes. Sans effet tant que la cuisine n'est pas branchée.
- Le texte français est formaté sans protection, l'anglais oui (`Strings.lua`, fin de `Localizer.get`).
- Réglages gardés sur la machine seulement, perdus à la reconnexion (`SettingsScreen.lua:234-269`).
- Menu d'arrivée : attentes sans délai (`MainMenu.lua:114, 135, 236`) ; risque d'écran noir **supposé**.

### Sauvegarde
- Aucun plafond sur les écus (`DataSchema.lua:1141`), ni, d'après le nuage, sur matériaux et consommables.
- `crime` ne valide que l'état, la prime et la peine (`DataSchema.lua:748-755`), pas les lots d'objets tombés.
- Les lots rendus ne vérifient pas la taille du sac (`DeathDrops.lua`, limite `MAX_LOTS` seulement).

### Écartés après vérification
Réparation qui invalidait le profil et bâtons mal nommés (corrigés, commit `1ac51ae3`) ; horloge de `DeathService` (même source que `CombatService`) ; dossier `Greybox` « en dur » ; quête anglaise manquante ; villes comptées deux fois. **Supposé faux** : l'import `./classes/groupe1` (règle des `init.lua`).

## 8. Ce qui change dans `08_PLAN.md`

1. **Avant l'étape A** : corriger `ready` dans `StoryService`. C'est petit et cela débloque le prologue avec ses remplaçants. Le test doit partir du vrai `Prologue`.
2. **Créer le profil `tranche` maintenant** : `val_daube` plus `monstresVal`, `postesValDAube`, `habitantsVal`, avec une sauvegarde à part (`storeName`). Sans lui, rien de neuf ne peut être essayé.
3. **Étape C** : ne pas réécrire. `ReperesMonstresService` est initialisé, relié à `MonsterService`, à la récompense et au butin : il reste à l'allumer et à le regarder.
4. **Première génération de monstres** : le verrou reste à faire avant d'allumer (**supposé** : non revérifié dans le catalogue actuel).
5. **Défauts §24.1** : ne plus les traiter comme ouverts, sauf le 1. Les vérifier en jeu (2 à 5, 9, 10).
6. **Étape E** : la règle « un seul écrit » reste. Ajouter la suppression des chemins en double du §4.
7. **Étape D** : la sauvegarde actuelle est la **version 11** ; la suivante est la 12 (le plan directeur dit encore 11). Ajouter les plafonds et la validation des objets tombés dans la même migration.
8. **Priorité Studio** : une séance qui allume `tranche` et capture vaut plus qu'un nouveau système. Aucun front n'est au niveau « vu dans Studio », sauf la carte.
9. **Demander au créateur** : la donnée personnelle du dépôt public (risque 4).
