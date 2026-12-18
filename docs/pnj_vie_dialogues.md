# Vie des PNJ : dialogues à embranchements, emplois du temps, journal de lore

Tâche W6_T1 (suggestions #54, #56, #58). Trois modules purs et leurs données, testés sous Lune.
Rien de ce qui suit n'est encore branché dans le jeu : les lignes d'intégration sont listées dans
`docs/rapports_agents/W6_T1_pnj_vie.md`.

## 1. Arbres de dialogue

- Logique : `src/shared/logic/DialogueTree.lua`
- Données : `src/shared/data/DialogueTrees.lua`
- Tests : `tests/DialogueTree.spec.lua` (53 tests, dont la validation de tous les arbres livrés)

### Format

Un arbre est `{ npcId, start, nodes }`. Chaque nœud : `{ id, speaker, text, choices, onEnter? }`.
Une réponse : `{ text, next?, requires?, effects? }`. Sans `next`, la réponse termine la conversation.

Conditions (chaînes lues par `DialogueTree.parse`) :

| Forme | Sens |
| --- | --- |
| `level>=N` | niveau du joueur d'au moins N |
| `quest:<id>=none\|active\|done` | état d'une quête de `MainQuestData` (absente = `none`) |
| `reputation:<ville>>=<rang>` | rang de réputation atteint (`inconnu`, `connu`, `apprecie`, `honore`, `allie`) |
| `hasItem:<objet>` ou `hasItem:<objet>>=N` | possession d'un objet (quantité 1 par défaut) |
| `flag:<nom>` | drapeau posé |

Effets (données renvoyées, jamais exécutées par le module) :

| Effet | Champs | Appliqué par |
| --- | --- | --- |
| `giveXp` | `amount` | serveur (progression) |
| `giveItem` | `item`, `count` | serveur (inventaire) |
| `setFlag` | `flag` | serveur (drapeaux du joueur) |
| `reputation` | `city`, `amount` (négatif = perte) | serveur, via `Reputation.gain` / `Reputation.loss` |
| `startQuest` | `quest` | serveur, via `MainQuest` |
| `openShop` | `npc` | client ou serveur (ouverture de la boutique) |

### API

- `DialogueTree.start(tree)` : état initial et effets d'entrée du nœud de départ.
- `DialogueTree.view(state, context)` : locuteur, texte et réponses accessibles (`index`, `text`, `exit`).
- `DialogueTree.choose(state, index, context)` : nouvel état, effets, et motif de refus éventuel.
- `DialogueTree.available(node, context)` : réponses accessibles d'un nœud.
- `DialogueTree.validate(tree)` : défauts triés (nœud de départ, cibles, nœuds inaccessibles, cycles sans
  sortie, texte de plus de 160 caractères, plus de 5 réponses, effets et conditions mal formés).

Une sortie est toujours proposée : si aucune réponse de sortie n'est accessible, « Au revoir. » (index 0)
est ajoutée. Un joueur qui ne remplit aucune condition ne reste donc jamais bloqué.

`start` ne prend que l'arbre : le contexte joueur n'est utile qu'à `view` et `choose`.

### Arbres livrés

| PNJ (`NpcData`) | Nom affiché | Rôle dans le jeu |
| --- | --- | --- |
| `anse_aux_mouettes_maitre_guilde` | Maître Halvard | chef de la guilde, donne « Le port d'Anse-aux-Mouettes » |
| `anse_aux_mouettes_forgeron` | Forgeron Dagur | forgeron du port, donne « La route de Brèchemoulin » |
| `anse_aux_mouettes_marchand` | Marchand Lisk | marchand, ouvre l'étal |
| `brechemoulin_donneur` | Sergent Ulric | garde, donne les quêtes du fer et des lingots |
| `brechemoulin_marchand` | Colporteur Brenn | colporteur, ouvre l'étal, rachète le butin |
| `hautepine_donneur` | Chasseuse Rédan | donne « Les Sillons de sel » |
| `aureval_donneur` | Haut Enclumier Garrick Sol | forgeron d'Auréval |
| `aureval_marchand` | Maître des Halles Paolo Reis | marchand, offres réservées au rang « Honoré » |
| `relais_du_lac_donneur` | Batelière Isaure | donne « Le lac et la route du plateau » |
| `vigile_sur_neige_donneur` | Maréchale Thessa | garde de la garnison |

Chaque arbre a entre 6 et 14 nœuds et au moins deux embranchements aux conséquences distinctes
(réputation, objet, expérience, drapeau d'indice ou quête).

## 2. Emplois du temps des PNJ

- Logique : `src/shared/logic/NpcSchedule.lua`
- Données : `src/shared/data/NpcScheduleData.lua`
- Tests : `tests/NpcSchedule.spec.lua` (24 tests)

Six rôles : forgeron, marchand, garde, aubergiste, villageois, fermier. Chaque rôle découpe la journée
en quatre phases (aube 5 h-8 h, jour 8 h-17 h, crépuscule 17 h-20 h, nuit 20 h-5 h, comme `DayNight.phase`).
Chaque tronçon a une activité, un lieu logique (`home`, `work`, `market`, `tavern`, `patrol`, `sleep`),
une durée et un indicateur `shop`.

Règles :

- Variation : chaque PNJ est décalé de -15 à +15 minutes, tiré de son identifiant (`Seeded`).
  Le décalage est stable d'un serveur à l'autre.
- Transition douce : pendant 10 minutes après un changement d'activité, `blendFrom` garde l'ancienne
  activité et `blendT` monte de 0 à 1 (courbe de Hermite). Hors transition, `blendT` vaut 1.
- Boutiques : fermées la nuit, sauf pour l'aubergiste et le garde (`nightOpen`). Un rôle sans boutique
  (villageois) n'en a jamais.

API :

- `NpcSchedule.at(npcId, role, clockTime)` : `{ activity, place, blendFrom?, blendT }`, ou nil pour un rôle inconnu.
- `NpcSchedule.shopOpen(role, clockTime)` : vrai si l'échoppe du rôle est ouverte à cette heure.
- `NpcSchedule.validate()` : défauts des données (phases complètes, lieux connus, transition plus courte que le
  plus court tronçon).
- `clockTime` est l'heure du jeu en heures (0 à 24), telle que renvoyée par `DayNight.clockTime`.

## 3. Journal de lore

- Logique : `src/shared/logic/LoreJournal.lua`
- Tests : `tests/LoreJournal.spec.lua` (35 tests)

Le catalogue est construit par `LoreJournal.catalog(bestiary, extras)`. Le bestiaire est généré depuis
`Bestiary` : une entrée par espèce et par boss, avec `name`, `habitat` (nom de la zone) et `note`.
La note n'emploie que des champs existants (zone, niveaux, silhouette, traits, taille, variante, niveau
du boss = niveau maximal de la zone + `bossLevelOffset`). Aucun fait n'est inventé.

Les autres catégories (lieux, personnages, objets légendaires, livres) sont fournies par l'appelant
sous forme d'entrées `{ id, category, name, note, habitat?, monster? }`.

API :

- `LoreJournal.unlock(state, entryId, catalog)` : nouvel état, booléen « nouveau », motif de refus.
- `LoreJournal.progress(state, catalog)` : débloqués et total par catégorie.
- `LoreJournal.list(state, catalog, { category?, query?, sort? })` : entrées triées par nom normalisé
  (ou par catégorie). La recherche ne porte que sur les entrées débloquées, pour ne rien révéler.
- `LoreJournal.normalize(text)` : minuscules et accents retirés (« Brèchemoulin » = « brechemoulin »).
- `LoreJournal.entriesFor(monsterId, catalog)` : entrées liées à un monstre.
- `LoreJournal.serialize(state, catalog)` / `LoreJournal.deserialize(text, catalog)` : bitset à six
  entrées par caractère, préfixe `L1:`. Le bestiaire complet débloqué tient en quelques dizaines de
  caractères (test : moins de 3 Ko). Un catalogue plus grand ne casse pas une sauvegarde : les
  nouvelles entrées sont simplement verrouillées.

## 4. Intégration à faire

Aucun de ces modules n'est encore appelé par le jeu. Ordre conseillé :

1. Dialogues. Le serveur (`NpcService`) garde pour chaque joueur l'état `DialogueTree` d'un PNJ, construit
   avec `DialogueTree.start` puis `DialogueTree.view`, et applique les effets renvoyés par `choose`.
   Le panneau (`DialoguePanel`) affiche `view.options` et envoie l'index choisi au lieu d'un identifiant de nœud.
   Il faut un remote dédié (par exemple `NpcChoose`, avec un index entier) dans `RemoteDefinitions`.
   Les arbres de `DialogueTrees` remplacent les nœuds écrits à la main de `NpcData` pour les dix PNJ listés.
2. Emplois du temps. `NpcService` calcule la position et l'activité de chaque PNJ avec
   `NpcSchedule.at(npc.id, npc.role, DayNight.clockTime(serverTime, config))`. Les boutiques sont
   ouvertes ou fermées avec `NpcSchedule.shopOpen`. `NpcData` utilise les rôles `habitant`, `donneur`,
   `marchand`, `passeur`, qui ne correspondent pas à ceux de `NpcScheduleData` (forgeron, marchand, garde,
   aubergiste, villageois, fermier) : une table de correspondance reste à décider dans `NpcService`.
3. Journal de lore. Un écran lit `LoreJournal.list` et `LoreJournal.progress`. Le serveur enregistre
   `LoreJournal.serialize` dans la sauvegarde du joueur et appelle `LoreJournal.unlock` lors des rencontres.

## 5. Limites

- Pas de Studio : le comportement en jeu (panneau, transitions visibles, boutiques) reste à vérifier.
- `hasItem` ne consomme rien : une réponse qui « rend » un objet n'enlève pas l'objet tout seul. Le
  serveur doit gérer ce retrait s'il est voulu.
- Les effets `startQuest` ne vérifient pas l'ordre du prologue : `MainQuest` reste l'arbitre.
- Les emplois du temps sont par rôle, pas par PNJ : seul le décalage de ±15 minutes distingue deux PNJ
  du même rôle.
- Les textes des arbres sont en français, à relire avec le ton du jeu avant publication.
