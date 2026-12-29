# Fiche lot 29 : histoire, quêtes, habitants

Date : 29 décembre 2026. Périmètre : 30 fichiers du lot 29 (source : `docs/analyse/REGISTRE.csv`, lignes 763 à 792, préfixe `29 histoire et quetes`). Les 30 fichiers sont des tests `tests/*.spec.lua`, en lecture `structure`. Aucune commande lancée : **aucun test n'a été exécuté, rien ne dit s'ils passent**.

Méthode réelle : pour chaque fichier, les titres `describe` et `it` (Grep), et les `Loader.load` (Grep). Le corps des tests n'a **pas** été lu ligne à ligne. Un test est donc décrit par son titre, pas par son code.

Légende : **vu** = ligne lue (fichier:ligne). **supposé** = non prouvé.

## 1. Une ligne par fichier

Tous les fichiers suivent le même en-tête : `Loader` (`tests/*.spec.lua` l.1-3), puis `Loader.load(couche, module)`. Les modules testés sont dans `src/shared/logic` et `src/shared/data` : hors lot, vérifiés seulement par leur présence (Glob).

| Fichier (lignes) | Modules chargés (vu) | Ce que le test vérifie (titres vus) |
|---|---|---|
| `Guide.spec.lua` (137) | Guide (`src/shared/logic/Guide.lua`) | direction, cible de l'objectif, passeur, note de niveau (l.14-130) |
| `HistoireRecit.spec.lua` (535) | StoryFlow, DialogueTree, DialogueFlow ; données matériaux, consommables, classes, continent, PNJ (l.28-35) | structure du récit, 81 quêtes numérotées sans trou (l.131), textes qui tiennent dans le panneau en FR et EN (l.289), drapeaux écrits et relus là où le catalogue le dit (l.418-452) |
| `HistoireSimulation.spec.lua` (650) | StoryFlow, DialogueFlow, GameEventMap, DataSchema, Books, Classes, Progression + données (l.27-41) | joueur simulé sur prologue et chapitre 1, 16 combinaisons de choix et 12 classes (l.478), reprise d'un ancien prologue (l.599), refus de changer un choix (l.628) |
| `IntroScript.spec.lua` (52) | IntroScript, Strings, StringsEn, MainQuestData, NpcData, LocalWorldData (l.7-12) | accueil : textes FR et EN, moins de 60 s sans appui (l.27), plans de caméra dans la carte (l.33), dernière réplique qui nomme le donneur de la première quête (l.43) |
| `LoreJournal.spec.lua` (363) | LoreJournal, Bestiary (l.5-6) | une entrée par espèce et boss (l.31), déblocage, recherche, tri (l.219), sérialisation compacte, moins de 3 Ko (l.307) |
| `MainQuest.spec.lua` (596) | MainQuest, MainQuestData, NpcData, ContinentData, Bestiary, MaterialData (l.5-10) | données du prologue : huit quêtes, niveaux croissants, une à trois répliques (l.81-100) ; progression ; validation négative (cycle, embranchement, cible absente, l.346-486) ; reconcile (l.501) ; boss de fin d'acte (l.571) |
| `MainQuestParcours.spec.lua` (292) | GameEventMap, QuestFlow, MainQuest, TutorialPlan, TutorialData, MainQuestData, ContinentData, Bestiary, Spawning (l.8-16) | prologue joué de bout en bout avec les seuls faits de jeu émis, « aucun évènement écrit à la main » (l.2-4) ; remise du fer (l.182-194) |
| `Npc.spec.lua` (701) | Dialogue, NpcRoster, NpcGrid, NpcLines, CityPlan, Buildings, SideQuests, Travel, RemoteGuard, RateLimiter, Validators, NpcMarcheData… (l.5-26) | données PNJ (l.37-233), affichage et plafond (l.235-272), quêtes secondaires : donneur, compte, paiement une fois (l.285-494), voyage (l.495-571), remotes du serveur (l.573-624), marche (l.625-690) |
| `NpcComposer.spec.lua` (216) | NpcComposer, NpcLook, NpcData | composition déterministe, sexe et métier, au moins 700 combinaisons distinctes (l.88-195) |
| `NpcConversations.spec.lua` (196) | NpcConversations, NpcHabitantsLocaux, NpcData, Strings, StringsEn | scènes à deux membres, une scène à la fois, tour de parole, arrêt quand le joueur s'éloigne (l.51-175) |
| `NpcDetail.spec.lua` (59) | NpcDetail | au-delà de 60 studs un PNJ est allégé ; sur téléphone, 12 PNJ complets au plus (l.18-47) |
| `NpcGestes.spec.lua` (108) | **non trouvé** par ma recherche de chargeurs | gestes de métier (le marteau du forgeron, l.28), regard vers le joueur (l.84-102) |
| `NpcHabitants.spec.lua` (343) | NpcData, NpcHabitantsLocaux, NpcMarcheData, QualityPresets, NpcLook, NpcPresence | 12 à 15 habitants par ville de départ (l.94), métiers accordés au lieu, scènes à deux, rondes (l.213), nuit moins animée (l.260), échange hors de vue (l.314) |
| `NpcLocal.spec.lua` (255) | NpcData, ContinentData, WorldPlaces, Strings, StringsEn, KeyBindingData, NpcMarcheData | quatre services avec un PNJ dans le monde local (l.76), forge, atelier et marché dans une même ville (l.90), la touche de la seconde invite n'est prise par aucune action (l.204) |
| `NpcLook.spec.lua` (176) | NpcLook, NpcData | apparence déterministe, plafond de pièces, métiers, gardes armés et casqués (l.25-148) |
| `NpcReactions.spec.lua` (109) | **non trouvé** par ma recherche de chargeurs | salut une fois, pas de côté, regard vers un combat (l.16-101) |
| `NpcSchedule.spec.lua` (230) | NpcSchedule, NpcScheduleData | emploi du temps validé, journée qui commence à 5 h (l.63), transitions de dix minutes (l.139), boutiques ouvertes ou fermées selon le rôle (l.196-217) |
| `NpcValDAube.spec.lua` (708) | NpcValDAube, NpcValDAubeLieux, NpcLook, NpcLines | 43 habitants du Val d'Aube (l.39), liens de famille, journées sans trajet impossible, pluie et fête, budget téléphone (l.377), voix FR et EN (l.529), « secret d'auteur » (l.615) |
| `NpcVoice.spec.lua` (63) | NpcVoice | voix stable par PNJ, rôle respecté, réplique de la bonne catégorie (l.18-43) |
| `Ouverture.spec.lua` (451) | Ouverture, CameraPath, CarteRelief, OuvertureData, carte, AudioEventsData | données sur le vrai relief (l.74-195), déroulé de 4 min 30 (l.198), version calme (l.309), reprise après coupure (l.328), huit joueurs (l.395) |
| `OuvertureSession.spec.lua` (116) | OuvertureSession, OuvertureData | une partie suivie une seule fois (l.19), scène neuve pour qui recommence, libération du joueur (l.79), de une à douze arrivants (l.99) |
| `QuestFlow.spec.lua` (602) | QuestFlow, TutorialPlan, TutorialData | tutoriel relayé (l.40-150), intrigue du prologue (l.152-300), sauvegarde et vue (l.307-372), journal compact borné à 50 quêtes (l.429), succès bornés à 300 entrées (l.518), cadence d'envoi de 2 s (l.550), isolation des erreurs (l.555) |
| `QuestGuide.spec.lua` (405) | QuestGuide, QuestFlow, QuestJournal, LocalZones, MainQuestData, SideQuestData, SideQuests, WorldData, NpcData | camp conseillé (l.119), quêtes secondaires du menu (l.131), quête liée (l.178), repères de l'intrigue de la place (l.200-272), avis de recherche (l.274-359), chaque quête secondaire de la place a un repère (l.361) |
| `QuestJournal.spec.lua` (278) | QuestJournal, SideQuestData, MainQuestData | réinitialisation UTC des quotidiennes et hebdomadaires (l.37-84), tri et filtres (l.86), quête suivie (l.123), validation (l.192-224), données réelles (l.252) |
| `QuestViewModel.spec.lua` (779) | QuestViewModel, Strings, StringsEn | menu, journal, succès, durées, quotidienne, traduction par clés ; « chaque clé produite existe en FR et en EN » (l.708) |
| `Rift.spec.lua` (68) | RiftData, Rift, Seeded | ouverture trois fois par semaine, jamais au Val d'Aube (l.11), annonce puis ouverture (l.26), un éclat par joueur (l.37), éclat chaud dix minutes (l.62) |
| `StoryFlow.spec.lua` (301) | StoryFlow | objectifs (l.83-135), choix et embranchements (l.137-163), verrous et abus (l.165-212), profil et affichage (l.214-260), contrôle des données (l.262-266) |
| `StoryProgress.spec.lua` (768) | StoryProgress, StoryChapters, MainQuestData, NpcData, ContinentData, Bestiary, MaterialData, AchievementData | données réelles : huit chapitres, 8 à 12 quêtes par chapitre, identifiants `ch<N>_q<M>`, épilogue (l.161-312), validation négative (l.314-396), advance (l.398-526), intermédiaires (l.528-692), sauvegarde (l.694-760) |
| `TutorialHintModel.spec.lua` (315) | TutorialHintModel | configuration (l.32), absence d'indice (l.63), apparition (l.98), fermeture et priorités (l.124), anti-spam et plafonds (l.178-240), sauvegarde (l.242), déterminisme (l.292) |
| `TutorialPlan.spec.lua` (410) | TutorialPlan, TutorialData, MaterialData, ConsumableData | données réelles, 12 à 16 étapes (l.56), validation (l.89), progression (l.113), saut et reprise (l.262), délais de 90 s et 180 s (l.335-399) |

Vérifié par Glob : les modules `logic` cités par ces fichiers existent dans `src/shared/logic/` (Guide, StoryFlow, StoryProgress, MainQuest, QuestFlow, QuestGuide, QuestJournal, QuestViewModel, Dialogue, DialogueFlow, DialogueTree, GameEventMap, LoreJournal, NpcComposer, NpcDetail, NpcGrid, NpcLook, NpcPresence, NpcRoster, NpcSchedule, NpcVoice, Ouverture, OuvertureSession, Rift, Seeded, TutorialHintModel, TutorialPlan). Les données (`src/shared/data/`) ont été vérifiées seulement pour `IntroScript`, `NpcHabitantsLocaux`, `NpcValDAube` (et `remotes/Dialogue`, `remotes/Ouverture`, `textes/Ouverture`, qui ne sont pas des données testées). `OuvertureData`, `RiftData`, `StoryChapters` et les autres n'ont pas été vérifiés.

## 2. Comment ça marche ensemble

Ces tests couvrent trois chaînes, décrites par les noms des modules qu'ils chargent (supposé : l'ordre réel n'a pas été lu dans le code) :
- **Intrigue** : `GameEventMap` (fait de jeu) → `QuestFlow` ou `StoryFlow` / `StoryProgress` (avancement, récompense, quête suivante) → `QuestJournal` et `QuestViewModel` (affichage). `MainQuestParcours.spec.lua` l.2-4 dit que c'est le chemin voulu.
- **Conversations** : `Dialogue`, `DialogueTree`, `DialogueFlow` (arbres) ; `NpcConversations` (échanges entre deux PNJ).
- **Habitants** : `NpcComposer` et `NpcLook` (apparence), `NpcSchedule` (emploi du temps), `NpcHabitants` et `NpcValDAube` (présence, rondes, budget téléphone), `NpcVoice` (voix).

Ouverture et Fêlure (`Rift`) : modules `Ouverture`, `OuvertureSession`, `Rift`, sur les données de `OuvertureData` et `RiftData`.

## 3. État, un seul mot par système

Ce lot ne contient que des tests. Le mot décrit l'état du **test**, pas du jeu. Source : `docs/analyse/SYSTEMES.csv` (vu par grep, non vérifié dans le code du lot).

- Intrigue et quêtes (`StoryFlow`, `QuestFlow`, `MainQuest`, `StoryProgress`) : **PRÊT À BRANCHER** (tests présents, service serveur `StoryService` avec drapeau `story`, `SYSTEMES.csv` l.239).
- Conversations (`DialogueService`, drapeau `dialogue`, l.188) : **EN LIGNE** selon SYSTEMES.csv, supposé.
- PNJ des villes (`NpcService`, profil, l.216) : **EN LIGNE** selon SYSTEMES.csv, supposé.
- Habitants du Val d'Aube (`NpcValDAubeService`, l.217) : **DORMANT**, « personne » lance le service (vu dans SYSTEMES.csv, non vérifié).
- Ouverture (`OuvertureService` l.218, `OuvertureEcran` l.129) : **DORMANT**, « personne » (vu dans SYSTEMES.csv).
- Fêlure (`RiftService` l.232) : **DORMANT**, « personne » (vu dans SYSTEMES.csv).
- Tutoriel (`TutorialService`, l.244) : **EN LIGNE** selon SYSTEMES.csv, supposé.
- Quêtes du menu et journal (`QuestJournal`, `QuestViewModel`) : **non vérifié** (pas dans SYSTEMES.csv, grep non fait).

## 4. Pour brancher

Rien à brancher depuis ce lot : ce sont des tests. Pour les systèmes dormants ci-dessus, il faut voir leurs services (hors lot). Pas de drapeau cité dans ces tests, sauf `story` et `dialogue` côté `SYSTEMES.csv`. Les textes utilisés sont `Strings` et `StringsEn` (FR et EN, les tests vérifient que les clés existent dans les deux langues : `QuestViewModel.spec.lua` l.708, `NpcValDAube.spec.lua` l.534).

## 5. Pièges et bugs vus

Aucun bug prouvé : aucun test n'a été lancé et aucun corps de test n'a été lu. Points à vérifier :
1. **Prologue testé à quatre endroits** : `MainQuest.spec.lua` l.253, `MainQuestParcours.spec.lua` l.159, `HistoireSimulation.spec.lua` l.477, `QuestFlow.spec.lua` l.273. Supposé : redondance, donc un coût de maintenance. Une cassure se verrait à plusieurs endroits.
2. **Budget téléphone à deux endroits** : `NpcDetail.spec.lua` l.28 (12 PNJ complets) et `NpcValDAube.spec.lua` l.377 (plafond d'animés). Supposé : même règle, deux tests.
3. **Passer une étape du tutoriel** : `TutorialPlan.spec.lua` l.355-399, `QuestFlow.spec.lua` l.126-135, `TutorialHintModel.spec.lua` l.106. Trois tests, même règle. Supposé : doublon.
4. **Repères de guidage** : `Guide.spec.lua` l.52 et `QuestGuide.spec.lua` l.202. Supposé : même fonction testée deux fois.
5. **Deux chargeurs non trouvés** : `NpcGestes.spec.lua` et `NpcReactions.spec.lua` n'ont pas de `Loader.load` à la forme cherchée. Ils chargent peut-être autrement. Non vérifié.
6. **Entrée du tutoriel** : les listes de `TutorialPlan.spec.lua` l.335-399 supposent des délais fixes (90 s, 180 s). Non vérifié contre `TutorialData`.

## 6. Écarts avec le plan et le guide

Non vérifiés. `PLAN_DIRECTEUR.md` et `GUIDE_INTERFACES_ET_JEU.md` ne font pas partie de ce lot et n'ont pas été lus. Les titres de tests citent des règles du plan (« plan §3 » dans `NpcValDAube.spec.lua` l.615 ; « PD §3 » dans `HistoireRecit.spec.lua` l.403). Écart non prouvé.

## 7. Non lu ou non vérifié

- Le corps de chacun des 30 tests (lecture par titres seulement).
- Les modules `src/shared/logic` et `src/shared/data` testés : présence vérifiée par Glob, contenu non lu.
- Les fichiers de données : `StoryChapters`, `OuvertureData`, `RiftData`, `TutorialData`, `MainQuestData`, `NpcData` et les autres : non lus.
- `Loader` lui-même (`tests/support`) : non lu.
- Chargeurs de `NpcGestes.spec.lua` et `NpcReactions.spec.lua` : non trouvés.
- `SYSTEMES.csv` : seulement les lignes trouvées par grep ; `QuestService` et les autres services non vérifiés.
- Le secret d'histoire : rien n'est écrit ici au-delà des titres de tests. Le test `NpcValDAube.spec.lua` l.615 et `Ouverture.spec.lua` l.162 le vérifient, leur contenu n'a pas été lu.
