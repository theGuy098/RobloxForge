# Rapport W2_T4_tutoriel : tutoriel guidé, quête principale, journal de quêtes

Suggestions 22, 23 et 25 de `docs/suggestions_version_finale.md`.

## 1. Fichiers créés (tous nouveaux, aucun fichier existant modifié)

- `src/shared/data/TutorialData.lua`
- `src/shared/logic/TutorialPlan.lua`
- `tests/TutorialPlan.spec.lua`
- `src/shared/data/MainQuestData.lua`
- `src/shared/logic/MainQuest.lua`
- `tests/MainQuest.spec.lua`
- `src/shared/logic/QuestJournal.lua`
- `tests/QuestJournal.spec.lua`
- `docs/tutoriel_et_quete_principale.md` (déroulé joueur, événements à émettre, points fragiles)
- `docs/rapports_agents/W2_T4_tutoriel.md` (ce rapport)

`sourcemap.json` a été régénéré (`rojo sourcemap`), comme demandé pour luau-lsp. Aucun autre fichier touché.

## 2. Comportement résumé

- **TutorialData** : 14 étapes (déplacement, caméra, attaque, esquive, compétence optionnelle, récolte, butin,
  inventaire, équiper, PNJ forgeron Dagur, forge optionnelle, potion, carte, entrée à Brèchemoulin). Consignes
  PC et tactile ≤ 120 caractères, vérifiées par test. Récompenses : matériaux et consommables réels
  (`fil_lin`, `bois_cendre`, `fer_brut`, `potion_soin`).
- **TutorialPlan** (pur) : `TutorialPlan.new(data, sauvegarde, horloge)`, `:onEvent(nom, { target })` (valide
  aussi les étapes anticipées, cumule les récompenses), `:skip()`, `:skipStep()`, `:status()` (indice à 90 s,
  bouton « passer » à 180 s), `:serialize()`, `TutorialPlan.validate(data)`.
- **MainQuestData / MainQuest** : prologue de 8 quêtes, d'Anse-aux-Mouettes à Auréval, niveaux 1 à 24, chaînage
  par `prev`. Objectifs `talk`, `reach`, `kill`, `gather`, `craft`, `deliver`. `MainQuest.advance(état, événement)`
  renvoie `(nouvel état, changements)` sans muter l'entrée ; `MainQuest.validate(données, catalogue?)` contrôle
  chaînage (sans cycle, sans embranchement), niveaux croissants, objectifs complets et, avec le catalogue du jeu,
  l'existence de chaque identifiant. Aucun placeholder : tous les identifiants existent dans les données.
- **QuestJournal** (pur) : tri (suivie, puis intrigue, puis niveau), filtres `active` / `done`, `:track`,
  `:trackedLine()` (« Titre : objectif (x/y) »), `:dueResets(now)`, `QuestJournal.resetDue(lastReset, now, période)`
  et `QuestJournal.nextReset`, réinitialisations UTC (quotidienne à minuit, hebdomadaire le lundi à minuit).

## 3. Lignes de branchement pour l'orchestrateur

Rien n'a été branché : aucun des fichiers réservés (`init.client.lua`, `init.server.lua`, `default.project.json`,
`RemoteDefinitions.lua`, `journal.md`) n'a été modifié. Les modules sont purs et ne sont chargés par personne
pour l'instant. Pour les brancher :

1. Côté client (contrôleur de tutoriel à créer, ou `src/client/init.client.lua`) : charger
   `ReplicatedStorage.Shared.logic.TutorialPlan` et `ReplicatedStorage.Shared.data.TutorialData` avec le style
   de require existant, puis `TutorialPlan.new(TutorialData, sauvegarde, os.clock)`. Relayer les événements
   du tableau de `docs/tutoriel_et_quete_principale.md` §3.1.
2. Côté serveur (service de progression à créer) : charger `ReplicatedStorage.Shared.logic.MainQuest` et
   `ReplicatedStorage.Shared.data.MainQuestData`. Appeler `MainQuest.advance(état, événement)` à chaque
   événement de §3.2 et appliquer les récompenses de `questDone`.
3. Un remote n'est nécessaire que si le client doit recevoir la progression du prologue. Son nom et sa
   déclaration relèvent de l'orchestrateur dans `RemoteDefinitions.lua` ; cette tâche n'en déclare aucun.
4. Le journal (`QuestJournal`) se construit côté client à partir de `MainQuest.current(état)`, de
   `SideQuests.forNpc` et des quêtes périodiques (pas encore de données).

## 4. Résultats des contrôles

- Tests Lune : `TutorialPlan` 32 réussis / 0 échec ; `MainQuest` 32 réussis / 0 échec ; `QuestJournal` 29 réussis / 0 échec
  (93 au total, dont la validation des données réelles et une simulation complète du prologue).
- `stylua --check` : OK sur les 8 fichiers Lua créés.
- `selene` : 0 erreur, 0 avertissement sur mes fichiers.
- `luau-lsp analyze` : aucune erreur sur mes modules (seules les erreurs « Catalog.lua » sont ignorées, comme demandé).

## 5. Limites, points fragiles, à valider en Studio

- **Événement `cameraMoved` ajouté** à la liste initiale : l'étape « caméra » ne pouvait pas être validée sans lui.
- **Touche de la carte non vérifiée** : la touche M ouvre le marché (`Hud.lua`), pas la carte. L'étape `carte` a
  un libellé générique et l'événement `mapOpened` reste à relier à l'interface réelle.
- **Touche E** : supposée par défaut des invites de proximité Roblox, non vérifiée en Studio.
- **Libellés** : seul « Équiper » (`inv_equip`) est repris d'une chaîne existante ; les consignes d'emplacement d'écran
  sont volontairement prudentes.
- **Seuils de délai** : 90 s (indice) et 180 s (passer) sont mon interprétation de « 90 s puis un bouton » ; à ajuster.
- **Équilibrage** : niveaux de l'intrigue (20 et 22) choisis pour s'accorder à `zone_champs_de_sel` (21 à 50) ; à valider en jeu.
- **Quêtes périodiques** : la logique existe, mais aucune donnée de quête quotidienne ou hebdomadaire n'est écrite.
- **Remise d'objets (`deliver`)** : `MainQuest` ne débite pas l'inventaire. Le serveur doit le faire avant d'émettre l'événement.
- **Niveau** : un objectif tenté avant le niveau requis est ignoré (changement `locked`) ; le joueur doit recommencer.
- **Aucun test en Studio** : tout est vérifié sous Lune ; l'interface et le réseau ne le sont pas.
