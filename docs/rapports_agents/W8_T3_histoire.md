# Rapport W8_T3_histoire : intrigue principale en six chapitres (suggestion #57)

## 1. Fichiers

Créés :
- `/home/user/RobloxForge/src/shared/data/StoryChapters.lua` : 6 chapitres, 48 quêtes (8 par chapitre), ids `ch<N>_q<M>`.
- `/home/user/RobloxForge/src/shared/logic/StoryProgress.lua` : logique pure (`new`, `advance`, `currentObjective`, `chapterStatus`, `serialize`, `validate`).
- `/home/user/RobloxForge/tests/StoryProgress.spec.lua` : 44 tests.
- `/home/user/RobloxForge/docs/histoire_principale.md` : bible narrative, tableaux des quêtes, placeholders, points à valider.
- `/home/user/RobloxForge/docs/rapports_agents/W8_T3_histoire.md` : ce rapport.

Non modifiés : `MainQuestData.lua`, `MainQuest.lua`, `RemoteDefinitions.lua`, `init.client.lua`, `init.server.lua`, `default.project.json`, `docs/journal.md`.

Note : `StoryChapters.lua` a été modifié sur le disque pendant mon travail (sans que je sache par quoi, probablement un reformatage). J'ai gardé la version courante. Les tests la valident contre le catalogue réel, donc elle est cohérente.

## 2. Comportement

- **Intrigue** : prolonge le prologue (`startAfter = "prologue_aureval"`) par six chapitres, un par région de la bible : Brume-Noire, Col Noir, Sablerune, Couronne Blanche, Cendres Vives, Antique Couronne. Chaque chapitre a une zone de farm réelle, un boss final réel (dans sa zone, visé par la dernière quête), une révélation, un épilogue ouvert et une récompense (XP, écus, matériaux existants, titre existant de `AchievementData`).
- **Mystère** : pourquoi les Revenants reviennent, et qui a brisé le premier Sceau. Réponse proposée au chapitre 6, à valider.
- **Progression** (`StoryProgress`) : même mécanique que le prologue (types talk, reach, kill, gather, craft, deliver ; un objectif progresse seulement si le niveau est atteint). Renvoie des changements : `progress`, `objectiveDone`, `questDone`, `questStarted`, `chapterDone`, `storyDone`, `levelUp`, `locked`.
- **Sauvegarde** : `serialize()` produit `v1|quête|objectif|compteur|niveau` (moins de 40 caractères). Une sauvegarde invalide repart du début sans erreur.
- **Validation** (`validate(data, catalog)`) : ids uniques et au format, chaînage linéaire, niveaux croissants avec un écart maximal de 8, 8 à 12 quêtes par chapitre, répliques de 160 caractères au plus (1 à 3 par quête), synopsis de 5 à 8 lignes, références vérifiées contre le catalogue réel sauf pour les quêtes `placeholder`, boss final de chapitre dans la zone du chapitre.

## 3. Lignes de branchement pour l'orchestrateur

Aucune ligne à ajouter dans `init.client.lua`, `init.server.lua` ni `RemoteDefinitions.lua` : la tâche est pure et rien n'est branché.

Quand un service serveur sera créé (hors de ma liste de fichiers) :
1. Charger `StoryProgress` avec `Loader.load("logic", "StoryProgress")` et `StoryChapters` avec `Loader.load("data", "StoryChapters")`.
2. À la connexion et à chaque montée de niveau : `progress:advance({ type = "level", level = n })`.
3. Pour chaque action de jeu : relayer `talk`, `reach`, `kill`, `gather`, `craft`, `deliver` avec `target` (et `item` pour une remise).
4. Convention boss : à la mort d'un boss, émettre `{ type = "kill", target = <id du boss>, amount = 1 }` (en plus du kill de zone).
5. Appliquer les récompenses de `questDone` (`reward`) et `chapterDone` (`reward`, avec le titre) ; `storyDone` porte l'épilogue.
6. Sauvegarder `progress:serialize()` ; restaurer avec `StoryProgress.new(StoryChapters, saved)`.

## 4. Résultats des commandes

- `stylua` sur les trois fichiers : formaté.
- `selene` sur les trois fichiers : 0 erreur, 0 avertissement.
- `luau-lsp analyze` : aucune erreur dans `StoryChapters.lua` ni `StoryProgress.lua`. Pour le spec, seuls des `UnknownGlobal` (`describe`, `it`, `expect`) apparaissent, comme dans les autres specs existants (MainQuest.spec.lua en a 98).
- `lune run tools/lune/run_tests StoryProgress` : **44 passés, 0 échoué**. Dont la validation de toutes les données (structure et catalogue réel), la lecture de bout en bout de l'intrigue (48 quêtes, 6 chapitres, épilogue), et des cas négatifs.
- `rojo sourcemap` : généré. `sourcemap.json` est déjà dans `.gitignore`.

## 5. Limites, points fragiles, à valider en Studio

- **Trou de niveau après le prologue** : le prologue finit au niveau 24, le chapitre 1 commence au niveau 55. Il y a 31 niveaux sans étape. C'est la décision de conception la plus importante. Il faut un chapitre intermédiaire (par exemple Sylve Grise) ou des quêtes de transition. Non vérifié par la validation, car elle ne couvre que l'intrigue elle-même.
- **Niveaux** : les plages de la bible ne correspondent pas aux plages de zones de `Bestiary.lua` (par exemple Brume-Noire : bible 55 à 80, bestiaire 60 à 89). Les chapitres suivent la bible.
- **Placeholders** (7 quêtes, lieux à créer) : `cryptes_de_brume_noire`, `pont_des_noyes`, `trouee_de_cruxmont`, `archives_enfouies_sablerune`, `escalier_des_veilleurs`, `faille_de_brasillon`, `chambre_du_plateau`.
- **Fragments de Sceau** (Pacte, Forge, Vie) : narratifs uniquement, aucun objet du jeu ne les représente.
- **Contenu à valider par le créateur** : la révélation du chapitre 6 (réponse à la question ouverte de la bible), les révélations et épilogues intermédiaires, les noms de lieux ajoutés (pont des noyés, chambre du plateau).
- **Économie** : XP et écus d'ordre de grandeur, sans équilibrage. À confirmer par la simulation économique.
- **Convention boss** : l'objectif `kill` d'un boss vise l'identifiant du boss, pas la zone. Le serveur doit émettre les deux cas (voir §3).
- **Non testé en Studio** : tout est vérifié par les tests Lune. Le réseau, la sauvegarde réelle et l'interface ne le sont pas.
