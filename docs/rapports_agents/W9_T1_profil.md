# Rapport W9_T1_profil : profil joueur, schéma version 7

## 1) Fichiers

Créés :
- `tests/DataExtension.spec.lua` (39 tests)
- `docs/profil_joueur.md` (référence du profil v7 : champs, bornes, réparation, branchements)
- `docs/rapports_agents/W9_T1_profil.md` (ce rapport)

Modifiés :
- `src/shared/logic/DataSchema.lua` : `CURRENT_VERSION` passe de 6 à 7 ; `DataSchema.LIMITS` (plafonds) ;
  `extensionDefaults()` (source unique des défauts v7) ; `default` s'en sert ; migration `[7]` qui ajoute
  seulement les champs absents ; validation des 14 nouveaux champs ; exports `DataSchema.extensionDefaults`
  et `DataSchema.isMonetisation`.
- `src/shared/logic/DataHealth.lua` : `require` de `DataSchema` ; inspection et réparation des champs v7.
- `tests/DataSchema.spec.lua` : deux assertions v6 mises à jour (version 7, étapes v6->v7).

Non modifiés, volontairement :
- `src/shared/data/PlayerDefaults.lua` : les défauts v7 vivent dans `DataSchema.extensionDefaults` ; il n'y a
  pas de spec `PlayerDefaults`.
- `src/server/persistence/DataService.lua` : aucune adaptation nécessaire. Il appelle déjà migrate, puis
  repair, puis validate, et les nouveaux champs suivent ce chemin.

## 2) Résumé du comportement

- Profil v7 : 14 nouveaux champs (`dailyReward`, `tutorial`, `mainQuest`, `questJournal`, `achievements`,
  `reputation`, `loreJournal`, `monetisation`, `season`, `settings`, `lootPity`, `mastery`, `cinematicSeen`,
  `patchNotesSeen`). Tous les états sont des nombres, chaînes, booléens ou tables de ces types.
- Migration v6 -> v7 : n'ajoute que les champs absents. Chaîne v1 -> v7 vérifiée de bout en bout.
- Bornes : tables plafonnées (`DataSchema.LIMITS`). Profil par défaut < 8 Ko (estimation JSON, testée).
  Profil au maximum de tous les plafonds < 64 Ko.
- Réparation : une valeur de réglage ou de confort est corrigée. Un champ d'acquis (récompense, étape,
  palier, achat) n'est jamais remis à zéro : il est laissé tel quel et signalé, et `validate` refuse le profil.
  C'est un choix de produit (voir section 5).
- Champs absents : `DataHealth` ne les signale pas (comme les champs facultatifs). `validate` les refuse.

## 3) Lignes de branchement (à faire par l'orchestrateur)

Aucune ligne n'est à ajouter dans `init.server.lua`, `init.client.lua`, `default.project.json` ou
`RemoteDefinitions.lua` pour ce schéma. Les services qui persistent leur état doivent écrire :
- `data.dailyReward = { lastClaimDay = ..., streak = ... }` (DailyReward)
- `data.tutorial = plan:serialize()` ; chargement `TutorialPlan.new(data, data.tutorial, os.clock)`
- `data.mainQuest = state` (MainQuest) ; `data.questJournal = journal:serialize()` (QuestJournal)
- `data.achievements = achievements:serialize()` (Achievements) ; `data.reputation = state` (Reputation)
- `data.loreJournal = LoreJournal.serialize(state, catalog)` ; relecture `LoreJournal.deserialize`
- `data.monetisation = Receipt.serialize(state)` ; relecture `Receipt.deserialize` (inclut Entitlements)
- `data.season` : à écrire, SeasonPass n'a pas de sérialisation. Convertir les paliers en clés `tostring(n)`.
- `data.settings = { accessibility, audioMix, quality }` (Accessibility, AudioMix, QualityProfile)
- `data.lootPity = counters` (table Counters, pas la chaîne `encode`) ; `data.mastery = { [métier] = { level, xp } }`
- `data.cinematicSeen = CinematicPlan.serialize(seen)` ; `data.patchNotesSeen = version vue` (`""` si aucune)

Détail par module : `docs/profil_joueur.md`, section « Branchement des modules ».

## 4) Résultats des commandes

- `lune run tools/lune/run_tests DataExtension` : 39 passés, 0 échoué (nouveaux tests, dont migration v1 à v6,
  validation des bornes, taille, réparation).
- `lune run tools/lune/run_tests DataSchema` : 19 passés, 0 échoué.
- `lune run tools/lune/run_tests DataHealth` : 23 passés, 0 échoué.
- `lune run tools/lune/run_tests SessionRegistry` : 4 passés. `Consistency` : 13 passés.
- `PlayerDefaults` : aucun spec existant (0 fichier exécuté).
- Suites voisines qui ont des profils construits à la main : `IntegrationEconomie` 18 passés,
  `IntegrationProgression` 21, `MarketLedger` 6, `Npc` 75, `RemoteGuard` 12, `ArmorEquip` 3, tous verts.
- `stylua --check` : propre. `selene` : 0 erreur, 0 avertissement sur mes fichiers.
- `luau-lsp analyze` : aucune erreur dans `DataSchema.lua`, `DataHealth.lua`, `PlayerDefaults.lua`.
  Les specs signalent `UnknownGlobal` pour `describe`/`it`/`expect` : c'est aussi le cas des specs existants
  (`DataHealth.spec`, `Npc.spec`), donc c'est la convention du dépôt, non corrigée.

Recherche dans `src/` et `tests/` des endroits qui construisent ou lisent un profil :
- Lecture de `schemaVersion` : uniquement `DataSchema.lua` et `DataSchema.spec.lua`.
- Construction à la main : `IntegrationEconomie.spec.lua` (profil sans champs v7, inspecté par `DataHealth` :
  reste sain), `IntegrationProgression.spec.lua` (profil de départ, non validé par le schéma). Aucun n'est
  à corriger.
- `tools/luau/globalTypes.d.luau` : `PlayerData` y désigne le type Roblox, sans rapport. Rien à changer.

## 5) Limites, points fragiles, décisions à valider

- **Décision de produit** : un profil dont un champ d'acquis est illisible (`dailyReward.lastClaimDay`, `tutorial`,
  `mainQuest`, `achievements`, `season`, `monetisation`) est refusé (`dataInvalid`), sans écriture. Ne pas
  le réparer évite une récompense réclamée deux fois. Le joueur ne peut donc pas entrer tant que la donnée
  n'est pas corrigée à la main. Il faut valider ce compromis.
- Les indicateurs d'acquis illisibles (`done`, `claimedFree`, `claimedPremium`) comptent comme accomplis.
  Une clé non textuelle ou une carte trop longue rend le profil non réparable.
- `season` n'a pas de sérialisation dans `SeasonPass`. Le branchement reste à écrire.
- `DataHealth` requiert désormais `DataSchema` (pas de cycle : `DataSchema` ne requiert rien).
- Les plafonds (`LIMITS`) sont des choix raisonnables, pas des valeurs de jeu. Les valeurs réelles des modules
  (par exemple réputation 0 à 3000, pour `Reputation`) sont plus strictes et restent à la charge des modules.
- La taille du profil est estimée par une fonction de test (JSON approché), car `serde` n'est pas disponible
  dans les specs Studio. Une mesure réelle est à faire dans Studio ou en Lune avec `serde.encode`.
- À valider en Studio : migration d'un vrai profil v6 en DataStore, expulsion d'un profil avec monétisation
  invalide, et sauvegarde `ProfileStore` de la version 7 (ce dépôt n'a pas Studio).
