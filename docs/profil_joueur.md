# Profil joueur, schéma version 12

Ce document décrit le profil sauvegardé d'un joueur tel que le définit `src/shared/logic/DataSchema.lua`
(version courante : **12**). Il sert de référence pour brancher les systèmes qui persistent leur état.

## Principes

- Le profil est chargé par `src/server/persistence/DataService.lua`, dans cet ordre :
  1. `DataSchema.migrate` applique les migrations de la version du profil jusqu'à la version 12 ;
  2. `DataHealth.repair` répare les valeurs impossibles, sur une copie ;
  3. `DataSchema.validate` refuse le profil s'il reste incohérent (le joueur est alors expulsé sans écriture).
- Un champ n'est jamais un objet Roblox ni une fonction : nombres, chaînes, booléens et tables de ces types.
- Toutes les tables ont des **plafonds** (`DataSchema.LIMITS`). Un client ne peut donc jamais gonfler le
  profil : la taille est bornée et reste sous 8 Ko à la création d'un joueur.
- Les clés des tables persistées sont **textuelles** : une table JSON n'a pas de clés numériques.
  Les paliers de passe de saison sont donc indexés par leur numéro converti en texte (`"3"`).

## Migrations

| Version | Contenu |
|---|---|
| 0 -> 1 | Prototype d'avant la phase 3 (clés `Level`, `Gold`, `LastSeen`) |
| 1 -> 2 | Livres de classe, date du dernier changement de classe |
| 2 -> 3 | 10 points de départ offerts dans chaque stat |
| 3 -> 4 | Cinématique d'arrivée (`introSeen`) |
| 4 -> 5 | Forge, matériaux et objets fabriqués |
| 5 -> 6 | Artisanat hors forge (`skills`) et consommables |
| 6 -> 7 | Tous les champs « version 7 » ci-dessous, avec leur valeur par défaut |
| 7 -> 8 | Maison personnelle (`house`) et coffre (`storage`), voir « Champs de la version 8 » |
| 8 -> 9 | Récompenses de dialogue déjà accordées (`dialogueRewarded`), voir « Champs de la version 9 » |
| 9 -> 10 | Spécialisation du panneau du destin (`specialization`, `""` = aucune) |
| 10 -> 11 | Champs du PD §24.2 ; l'ancien coffre `storage` passe au coffre du Val d'Aube ; `house` gardé |
| 11 -> 12 | Ajoute `arbre` (non converti), sans autre effet |

La migration 7 n'ajoute que les champs **absents** (`upgraded[key] == nil`) : un champ déjà présent n'est
jamais réécrit. Migrer un profil déjà à jour ne produit aucune étape. Un profil écrit par une version
plus récente est refusé.

Les valeurs par défaut viennent d'une seule fonction, `extensionDefaults()`. `DataSchema.default` et la
migration 7 s'en servent toutes deux, et chaque appel renvoie des tables neuves.

## Champs de la version 7

Chaque champ est **obligatoire** après migration : `validate` le refuse s'il manque. La colonne
« Module » indique l'état qui y est sérialisé.

| Champ | Forme | Défaut | Bornes | Module |
|---|---|---|---|---|
| `dailyReward` | `{ lastClaimDay, streak }` | `{ -1, 0 }` | `lastClaimDay` entier de -1 à 10 000 000 ; `streak` entier 0 à 1 000 000 000 | `DailyReward` |
| `tutorial` | `{ index, done, skipped }` | `{ 0, {}, false }` | `index` entier 0 à 1000 ; `done` au plus 500 clés textuelles, valeurs booléennes | `TutorialPlan` (`:serialize()`) |
| `mainQuest` | `{ current?, index, count, done }` | `{ index 0, count 0, done {} }` | `current` identifiant (64 car. max) ou absent ; `index`, `count` entiers 0 à 1000 ; `done` au plus 500 entrées | `MainQuest` |
| `questJournal` | `{ tracked? }` | `{}` | `tracked` identifiant ou absent | `QuestJournal` (`:serialize()`) |
| `achievements` | tableau d'entiers | `{}` | au plus 500 entrées, chacune entier 0 à 1 000 000 000, sans trou | `Achievements:serialize()` |
| `reputation` | `{ [ville] = { points, day, gained, lost } }` | `{}` | au plus 32 villes ; compteurs entiers 0 à 1 000 000 000 ; `day` 0 à 10 000 000 | `Reputation` |
| `loreJournal` | chaîne | `""` | 1024 caractères max | `LoreJournal.serialize` (`""` = rien débloqué) |
| `monetisation` | chaîne | `""` | 16 384 caractères max ; `p=<ids>|<droits>` avec au plus 200 identifiants d'achat | `Receipt.serialize` (inclut `Entitlements`) |
| `season` | `{ seasonId, xp, day, dayXp, claimedFree, claimedPremium }` | `{ "", 0, 0, {}, {}, {} }` | `seasonId` 64 car. max ; `xp` compteur ; `dayXp` au plus 32 entrées ; paliers réclamés au plus 200 clés textuelles | `SeasonPass` (à brancher) |
| `settings` | `{ accessibility, audioMix, quality }` | voir ci-dessous | voir ci-dessous | `Accessibility`, `AudioMix`, `QualityProfile` |
| `lootPity` | `{ [rareté] = compteur }` | `{}` | au plus 32 entrées ; compteur 0 à 1 000 000 000 | `LootPity` (table `Counters`) |
| `mastery` | `{ [métier] = { level, xp } }` | `{}` | au plus 32 entrées ; `level` entier 1 à 100 ; `xp` compteur | `Mastery` |
| `cinematicSeen` | chaîne | `""` | 2048 caractères max | `CinematicPlan.serialize` |
| `patchNotesSeen` | chaîne | `""` | 32 caractères max (« M.m.p ») | `PatchNotes` |

## Champs de la version 8

| Champ | Forme | Défaut | Bornes | Module |
|---|---|---|---|---|
| `house` | chaîne | `"1"` (maison vide, niveau de base) | 2 048 caractères max ; commence par le niveau (chiffre) | `HousePlan.encode` (relecture `HousePlan.decode`, qui valide les meubles) |
| `storage` | `{ [objet] = quantité }` | `{}` | au plus 200 objets ; clé textuelle de 64 car. max ; quantité entière 0 à 1 000 000 000 | `HouseFlow` (coffre : `Storage`, voir ci-dessous) |

`"1"` est `HousePlan.encode(HousePlan.empty(1))` : un test vérifie que les deux valeurs concordent.

La migration 8 n'ajoute que les champs **absents**, comme la migration 7. Une maison déjà posée n'est jamais réécrite.

`storage` ne contient que le coffre. Le sac reste `materials`. `HouseFlow` relit les deux pour construire un état
plat `sac:<objet>` / `coffre:<objet>` (format de `Storage`) et les sépare à nouveau après chaque transfert.
Ainsi un objet n'apparaît ni ne disparaît entre le sac et le coffre.

`settings` contient :

- `accessibility` : `{ colorblind = "none", textScale = 1, reduceMotion = false, subtitles = false, highContrast = false }`.
  `textScale` est un nombre entre 0,5 et 2 ; `colorblind` un identifiant.
- `audioMix` : table `{ [groupe] = volume }`, volumes entre 0 et 1. Vide par défaut : `AudioMix` applique
  ses volumes par défaut pour chaque groupe absent.
- `quality` : identifiant, `"auto"` par défaut. Un préréglage explicite (par exemple `"tres_bas"`) est gardé
  tel quel par `QualityProfile`.

`Funnel` n'est pas persisté. `Durability` n'est pas un champ global : elle reste par objet.

## Champs de la version 9

| Champ | Forme | Défaut | Bornes | Module |
|---|---|---|---|---|
| `dialogueRewarded` | tableau de chaînes | `{}` | au plus 500 entrées ; chaque entrée est un identifiant (64 car. max) | `DialogueFlow.claimRewards` |

Chaque entrée identifie **un effet de gain** d'une conversation : `npcId/nodeId/emplacement`, où l'emplacement est
`e<i>` (i-ème effet d'entrée du nœud) ou `c<k>.<i>` (i-ème effet de la réponse k). Exemple :
`anse_aux_mouettes_maitre_guilde/start/c1.1`. Les effets de gain sont `giveXp`, `giveItem` et `reputation` ; les
autres effets (drapeaux, quêtes, boutique) ne sont jamais inscrits.

Ces identifiants ne dépendent que des données de l'arbre. Le serveur ne garde plus de mémoire par joueur : une
reconnexion ne peut donc pas redonner une récompense. Si la liste est absente d'un profil ancien, la migration 9
la crée vide et ne touche à aucun autre champ.

Quand le profil n'est pas chargé, aucune récompense n'est accordée ni inscrite ; seuls les autres effets restent renvoyés.
Une récompense absente de l'arbre n'a pas d'identifiant et n'est jamais accordée.

## Champs de la version 11

Source unique : `DataSchema.worldDefaults()`. Les autres modules lisent ces champs en acceptant qu'ils
soient absents (`data.crime or défaut`).

| Champ | Forme | Défaut | Bornes |
|---|---|---|---|
| `storyFlags` | `{ [drapeau] = valeur }` (PD §5.13) | `{}` | 100 drapeaux, valeur 32 car. |
| `mark` | `{ design, shards, hidden }` | `{ 1, 0, false }` | dessin 1 à 6, éclats 0 à 16 |
| `factions` | `{ public, hidden, ranks, suspicion }` | `""`, `""`, `{}`, 0 | rang 0 à 5, soupçon 0 à 100 |
| `friendship` | `{ [pnj] = palier }` | `{}` | 40 PNJ, palier 0 (inconnu) à 4 (proche) |
| `townStorage` | `{ [ville] = { materials, consumables, items } }` | `{}` | 16 villes ; 200 piles de chaque et 100 objets par ville |
| `crime` | `{ state, bounty, sentence }` | `innocent`, 0, 0 | `innocent`, `suspect`, `criminel`, `prison` ; peine en secondes |
| `mentor` | `{ master, apprentices, techniques }` | 0, `{}`, `{}` | UserId ; 2 apprentis ; 64 techniques |
| `guildId` | chaîne | `""` | 64 car. |
| `lastSafe` | `{ x, y, z, place? }`, facultatif | absent | +/- 10 000 000 |
| `pages`, `collection` | `{ [id] = vrai }` | `{}` | 500 pages, 3000 matériaux |
| `settings.options` | `{ [réglage] = booléen, nombre ou texte }` | `{}` | 64 entrées, texte 64 car. |

`storage` reste présent mais vide : `HouseService` (drapeau `house` coupé) le lit encore.

### Champs facultatifs d'un objet

| Champ | Forme | Absent = |
|---|---|---|
| `durability` | entier 0 à 100 (0 = brisé, jamais détruit) | 100 |
| `smithName` | 48 octets ; objet fabriqué | trouvé ou acheté |
| `givenName` | 48 octets ; déjà filtré par Roblox | pas de nom |
| `history` | 12 lignes codées de 64 octets au plus (`ItemHistory`) | vide |
| `upgrade` | entier 0 à 10 | 0 |
| `storyItem` | booléen : ne tombe pas, ne se vend pas | faux |
| `quality` | entier 0 à 100, qualité de fabrication (forge) | inconnue |

Un objet n'est qu'à un endroit : `items` et les coffres de ville ne partagent aucun identifiant, et leur
total ne dépasse pas 2000. Le profil le plus lourd possible reste sous 4 Mo (test `ProfilV11`).

Réparation : un coffre, un drapeau d'histoire, une page ou un matériau de collection illisible n'est jamais
effacé. Une durabilité illisible vaut 0, un nom illisible est retiré, une copie d'objet est retirée.

## Version 12 : arbre, plafonds, objets hors du sac

| Champ | Forme | Défaut | Bornes |
|---|---|---|---|
| `arbre` | `{ converti, noeuds, anciennesStats?, anciensNoeuds? }` | `{ false, {} }` | 3000 nœuds |
| `attente` | `{ items, books }`, facultatif | absent | 100 objets mis en attente par le butin |
| `crime.fallen` | `{ [lot] = { id, killer, at, goods } }` (`DeathDrops`) | absent | 64 lots |

- **Non converti** : `unspentPoints` + stats = 3 x niveau + 60, plafond de 60 %, comme avant.
- **Converti** (`StatsAuto.convertir`, drapeau `arbreMarque`, une seule fois) : chaque stat reste à 10,
  `unspentPoints` à 0, et `ArbreMarque.valider` contrôle les nœuds. Les vraies stats viennent de
  `StatsAuto.stats`. Les anciennes restent dans `anciennesStats`. Un niveau perdu laisse une dette, aucun nœud
  n'est retiré.
- **Plafonds** : `ecus`, `materials`, `consumables` au plus 1 000 000 000.
- **Objets** : sac et coffres de ville au plus 2000 ; lots tombés et attente au plus 2000 de plus. Un identifiant
  n'est qu'à un endroit. Un lot ne rentre pas dans un sac plein.
- **Réparation** : valeur trop haute ramenée au plafond ; objet au-delà du sac déplacé dans `attente` ; second livre
  d'une même classe mis dans `attente` ; arbre refusé vidé dans `anciensNoeuds` (points rendus). Seuls les copies et
  les biens illisibles ou refusés par le schéma (hors du sac) sont retirés, avec une ligne dans la liste des
  réparations. Une qualité illisible vaut 0.
- **Niveau illisible d'un profil converti** : repris de `anciennesStats.level`.
- Un serveur à l'ancien code refuse un profil version 12 : ne pas revenir en arrière après publication.

## Réparation (`DataHealth`)

Règle générale : une réparation ne crée jamais de richesse. Un champ de **réglage ou de confort** se répare
ou revient à sa valeur par défaut. Un champ qui porte un **acquis** n'est jamais remis à zéro, car cela
permettrait de réclamer deux fois une récompense.

| Catégorie | Champs | Traitement |
|---|---|---|
| Réglages et textes de confort | `settings`, `loreJournal`, `cinematicSeen`, `patchNotesSeen`, `questJournal.tracked` | Valeur invalide remplacée par la valeur par défaut (texte trop long vidé) |
| Compteurs | `lootPity`, `mastery`, `reputation`, `season.dayXp`, `streak`, `season.xp`, `season.day` | Ramenés dans les bornes ; une entrée illisible est retirée ; au-delà du plafond, les clés en fin d'ordre alphabétique sont retirées |
| Indicateurs d'acquis | `tutorial.done`, `mainQuest.done`, `season.claimedFree`, `season.claimedPremium` | Valeur illisible comptée comme **accomplie** ; clé non textuelle ou carte trop longue : non réparable |
| Progression | `dailyReward.lastClaimDay`, `tutorial.index`, `mainQuest.index/count/current`, `achievements`, `season` (table, identifiant) | Non réparable : laissé tel quel et signalé ; `validate` refuse le profil |
| Maison | `house` | Non réparable : un plan illisible n'est jamais remplacé par une maison vide, ce qui perdrait des meubles payés |
| Coffre | `storage` | Quantité finie ramenée dans les bornes (arrondi vers le bas, négatif ramené à 0) ; quantité NaN ou infinie, clé trop longue, plus de 200 entrées : non réparable |
| Monétisation | `monetisation` | Non réparable ; jamais remis à vide (cela oublierait les reçus traités) |
| Récompenses de dialogue | `dialogueRewarded` | Entrées illisibles (non textuelles, vides, trop longues) retirées ; doublons fusionnés (première occurrence gardée) ; au-delà de 500, les entrées en fin de liste sont retirées. Liste non table : non réparable |

Un champ **absent** n'est pas signalé par `DataHealth` : `migrate` l'ajoute, et `validate` refuse un profil qui
en manque encore. Cela suit le traitement des champs facultatifs déjà présents (`discovered`, `market`…).

Un profil dont un champ d'acquis est non réparable est **refusé** (`dataInvalid`), sans écriture. C'est un
choix de produit : mieux vaut bloquer un profil rare qu'offrir une récompense en double.

## Branchement des modules

Ces étapes relèvent des services, qui ne font pas partie de ce schéma. Elles sont listées pour l'orchestrateur.

- `DailyReward` : `data.dailyReward = { lastClaimDay = state.lastClaimDay, streak = state.streak }`.
- `TutorialPlan` : `TutorialPlan.new(data, data.tutorial, os.clock)` ; sauvegarde `data.tutorial = plan:serialize()`
  (`{ index, done, skipped }` ; `skipped` vaut `false` si le SavedState ne le donne pas).
- `MainQuest` : état via `MainQuest.newState(data)` puis `data.mainQuest = state` (`current` nil est permis).
- `QuestJournal` : `QuestJournal.new(entries, data.questJournal)` ; `data.questJournal = journal:serialize()`.
- `Achievements` : `Achievements.new(AchievementData, data.achievements)` ; `data.achievements = achievements:serialize()`.
- `Reputation` : `data.reputation = state` (tables `{ points, day, gained, lost }` par ville).
- `LoreJournal` : `data.loreJournal = LoreJournal.serialize(state, catalog)` ; relecture
  `LoreJournal.deserialize(data.loreJournal, catalog)`.
- `Receipt` : `data.monetisation = Receipt.serialize(state)` ; relecture `Receipt.deserialize(data.monetisation)`
  (rend un état neuf pour `""`). Les droits (`Entitlements`) sont inclus dans cette chaîne.
- `SeasonPass` : aucune sérialisation existante. Il faut convertir les paliers entre clés numériques et clés
  textuelles (`tostring(tier)`) avant de les écrire dans `data.season`.
- `Accessibility`, `AudioMix`, `QualityProfile` : `data.settings` ; relire avec `Accessibility.sanitize`,
  `AudioMix.sanitize` et la valeur `quality`.
- `LootPity` : persister directement la table `Counters` (`data.lootPity`). `LootPity.encode` produit une chaîne
  compacte, utile seulement pour un format texte.
- `Mastery` : `data.mastery = { [métier] = { level, xp } }`.
- `DialogueService` : lit et écrit `data.dialogueRewarded` directement (pas de module de sérialisation à brancher).
- `CinematicPlan` : `data.cinematicSeen = CinematicPlan.serialize(seen)` ; relecture `CinematicPlan.deserialize`.
- `PatchNotes` : `data.patchNotesSeen` reçoit la version la plus récente vue (chaîne « M.m.p ») ; `""` = aucune.

## Tests

- `tests/DataExtension.spec.lua` : migration depuis chaque version (v1 à v6), défauts, validation des bornes,
  taille du profil (approximation JSON, car le module `serde` n'est pas disponible hors Lune), réparation.
- `tests/DataExtensionHouse.spec.lua` : migration v7 vers v8 et profil vide, maison et coffre (bornes, réparation).
- `tests/DataExtensionDialogue.spec.lua` : migration v8 vers v9 et profil vide, bornes, réparation des récompenses.
- `tests/ProfilV11.spec.lua` : migration des versions 1, 5, 9, 10 et profil abîmé vers v11, bornes, taille maximale.
- `tests/DialogueFlow.spec.lua` (groupe « récompenses de dialogue ») : récompense unique, reconnexion, identifiants stables.
- `tests/HouseFlow.spec.lua` : pose, retrait, déplacement, coffre (capacité, retrait inexistant, duplication).
- `tests/DataSchema.spec.lua` et `tests/DataHealth.spec.lua` : chaîne complète v0 -> v7.
- Suites liées : `DataSchema`, `DataHealth`, `DataExtension`, `DataExtensionHouse`, `HouseFlow`, `SessionRegistry`,
  `Consistency`, `IntegrationEconomie`.
