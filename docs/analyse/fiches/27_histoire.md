# Fiche lot 27 : histoire, quêtes, habitants

Date : 29 décembre 2026. Périmètre : 31 fichiers du lot 27 (source : `docs/analyse/REGISTRE.csv`, lignes 706 à 736, préfixe `27 histoire et quetes`). Lecture faite par passes : tout ce qui est marqué « vu » a été ouvert dans ce lot. Aucune commande lancée (PC faible) : les appels hors lot ont été faits par Grep sur des dossiers précis.

Légende : **vu** = ligne lue dans le fichier, cité fichier:ligne ; **supposé** = non prouvé, à vérifier.

Cette fiche s'écrit en plusieurs passes. Les sections 1 et 2 sont complétées à la fin.

## 1. Une ligne par fichier

### Données (`src/shared/data/`)
| Fichier | Ce qu'il fait vraiment | Appelé par | État |
|---|---|---|---|
| `RiftData.lua` | Constantes de « La Fêlure s'ouvre » : 3 ouvertures par semaine (l.8), durée 1800 s (l.9), 24 éclats (l.14), matériau `eclat_de_felure` (l.18), portée 14 studs (l.19), Val d'Aube calme (l.21). Aucune logique. | `RiftService.lua:9, 38, 46` (vu). `RiftService` n'est lancé nulle part (grep `RiftService` dans `init.server.lua` : rien). Drapeau `rifts = false` (`ServerConfig.lua:89`, commentaire l.88 : « pas encore branché »), absent du profil `val_daube` (l.238-260) | DORMANT (vu) |
| `TutorialData.lua` | Tutoriel de 14 étapes (l.46-176) : chaque étape attend un événement (`trigger`), liste des événements fixes (l.30-44), passe-délais 90 s et 180 s (l.182-183). | `TutorialService.lua:14, 27` ; `QuestService.lua:25, 103` (vu) ; `QuestService` démarré par `startFeature("quests")` (`init.server.lua:133-134`) et `quests` est dans `val_daube` (`ServerConfig.lua:246`) | EN LIGNE (vu) |
| `textes/Histoire.lua` | Mots d'interface de l'histoire, FR (l.9-23) et EN (l.24-38), fusionnés avec `Recit.textes` (l.39-42). | Par `Recit`, qui sert `StoryService` | EN LIGNE (chaîne) : voir piège 1 |
| `textes/Ouverture.lua` | Textes de l'ouverture : 33 clés FR et 33 clés EN, mêmes noms (vu l.4-73). Phrase dorée sans auteur (l.2). | `client/ui/OuvertureEcran.lua:17` (vu) ; `OuvertureData` non démarré (voir plus bas) | DORMANT côté place si l'écran n'est pas démarré (à vérifier dans `client/init.client.lua`) |
| `textes/Habitants.lua` | Voix des habitants, FR et EN (1164 lignes, structure). | Non vérifié | À LIRE |
| `remotes/Cinematics.lua` | Remotes `CinematicPlay` (serveur vers client, l.31) et `CinematicSeen` (client vers serveur, l.38-40, validé contre les identifiants de `CinematicData`, l.22-24). | `RemoteDefinitionsExtra.lua:20` (vu) | EN LIGNE si `RemoteService` démarre (vu l.17, 44 de `init.server.lua`) |
| `remotes/Dialogue.lua` | Remotes `DialogueOpen` (l.36-40, PNJ avec arbre), `DialogueChoose` (l.43-47, index 0 à `MAX_CHOICES`), `DialogueNode` (l.50-54). Le client ne reçoit jamais de nœud non accessible (l.5-7). | `RemoteDefinitionsExtra.lua:21` (vu) | EN LIGNE (profil `val_daube`, `ServerConfig.lua:247`) |
| `remotes/Ouverture.lua` | Remotes `OuvertureEtat` (l.20) et `OuvertureGeste` (l.26-32, gestes `pret`, `ruban`, `rejoindre`, `fin`, `passer`, `echec`). | Absent de la liste de `RemoteDefinitionsExtra.lua:16-44` (vu : aucune ligne `remotes/Ouverture`) | DORMANT (vu) |
| `remotes/Quests.lua` | Remotes `QuestState` (l.23), `TutorialSkip` (l.31, « step » ou « tutorial »), `TutorialSignal` (l.40-42, trois gestes), `QuestTrack` (l.47-50, texte 0 à 64). | `RemoteDefinitionsExtra.lua:19` (vu) ; `QuestService.lua` (vu l.25, 103) | EN LIGNE (profil `val_daube`, `ServerConfig.lua:246`) |
| `remotes/Story.lua` | Remotes `StoryState` (l.22) et `StoryInteract` (l.29-31, texte 1 à 64). | `RemoteDefinitionsExtra.lua:39` (vu) ; `StoryService.lua:145` (vu, `startFeature`) | EN LIGNE (profil `val_daube`, `ServerConfig.lua:248`) |
| `NpcValDAubeLieux.lua` | Lieux du Val d'Aube et gabarits de journée des habitants (597 lignes). | Registre : « charge par aucun profil ». Non lu. | À LIRE |
| `NpcVoices.lua` | Données GÉNÉRÉES par `tools/audio/gen_npc_voices.py` (l.1 du registre, ne pas éditer à la main). 2597 lignes. | Registre : « prepare (val_daube) » | À LIRE en structure |
| `OuvertureData.lua` | Données de l'ouverture : temps forts, caméras, lumière, foule, sons, textes (591 lignes). | Registre : « charge par aucun profil » | DORMANT (supposé) |
| `SideQuestData.lua` | Quêtes secondaires, données (678 lignes). | Registre : « en ligne » | À LIRE en structure |
| `StoryChapters.lua` | Intrigue principale après le prologue, données (1754 lignes). | Registre : « charge par aucun profil » | DORMANT (supposé) |
| `histoire/Chapitre1.lua` | « Ce que la brume garde » : Auréval, Route de la Sylve, Hautépine, niveaux 20 à 30 (865 lignes). | Registre : « charge par aucun profil » | DORMANT (supposé) |
| `histoire/Prologue.lua` | « La nuit où le ciel s'est fêlé » : Val d'Aube, Brèchemoulin, niveaux 1 à 20 (1336 lignes). | Registre : « prepare (val_daube) » | À LIRE en structure |
| `histoire/Recit.lua` | Assemble les chapitres (`build` l.31-110) : `Prologue` obligatoire (l.112), `Chapitre1` facultatif par `FindFirstChild` (l.19-25, l.113-116), textes via `Ecriture.put`. | `textes/Histoire.lua:5-7`, `server/histoire/RecitComplet.lua:18` (chemin hors Roblox), `Recit` chargé côté place (`RecitComplet.lua:13`) | EN LIGNE (chaîne `val_daube`, `story`) |
| `histoire/Ecriture.lua` | Atelier d'écriture : `put` (l.87-93) ajoute `fr` et `en` sous `hist_<clé>`, avec `assert` sur les doublons (l.89). `tree` (l.96-129) transforme une scène en arbre de dialogue. | `Recit.lua:27, 32-107` ; `DialogueTree` format | EN LIGNE (indirect) |
| `histoire/Gens.lua` | Personnages du prologue : `noms` FR/EN (l.29-41), `gens` (l.43-88, trois personnages Val d'Aube), `postes` (l.91-95, trois personnages de carte Brèchemoulin). | `Recit.lua:28, 41, 43` | EN LIGNE (indirect) |
| `histoire/Lieux.lua` | Lieux de l'histoire : objets à toucher, étapes, repères (218 lignes). | Registre : « prepare (val_daube) » | À LIRE |

### Logique pure (`src/shared/logic/`)
| Fichier | Ce qu'il fait vraiment | Appelé par | État |
|---|---|---|---|
| `Dialogue.lua` | Arbre de dialogue à choix : `start` (l.12), `node` (l.14), `validate` (l.19-48) qui signale nœud absent, lien vers nœud inconnu, nœud inaccessible. | `NpcService.lua:30` | EN LIGNE |
| `Guide.lua` | Direction, distance et secteur vers une cible (l.50-67), cible d'un objectif (l.72-90), passeur le plus proche gagnant plus de 1500 studs (l.94-110), passage gratuit (l.113), note de niveau à plus de 3 d'écart (l.120-134). | `QuestService.lua:30, 478, 493` ; `GuideHud.lua:16, 240, 246` | EN LIGNE (profil `val_daube`, `guide`, `ServerConfig.lua:249`) |
| `DialogueTree.lua` | Moteur d'arbre : conditions en texte (`parse` l.156-205 : `level>=`, `quest:`, `reputation:`, `hasItem:`, `flag:`, `hasClass`, préfixe `!`), `available` avec sortie de secours « Au revoir. » (l.116-118, 260-274), `start` avec départs conditionnels (l.278-289), `choose` (l.293-331), `validate` (l.388-525 : longueur 160, 5 réponses, cibles, cycles sans sortie). Effets seulement déclarés (`EFFECT_FIELDS` l.122-131). | `DialogueFlow.lua:18`, `remotes/Dialogue.lua:9-16`, `NpcService` (indirect) | EN LIGNE (chaîne `val_daube`) |
| `DialogueFlow.lua` | Session par joueur : `open` (l.136-172), `choose` (l.179-241), portée 22 studs (l.79, égale à `DialoguePanel.lua:21`, vu), inactivité 120 s (l.81), `sweep` (l.259). Réécriture atomique des effets : `applyEffects` (l.493-594) vérifie tout sur des copies, écrit le profil à la fin (l.588-592). Récompenses une seule fois : `claimRewards` (l.334-356), identifiants `npcId/nodeId/...` (l.285-324). | `NpcService.lua:30` (`Dialogue` seul ; la session est dans `DialogueService`, vu `DialogueService.lua:7` désactivé par défaut) | EN LIGNE (indirect) : à vérifier que `DialogueService.start` est appelé (`features.dialogue`, `ServerConfig.lua:247`) |
| `CinematicPlan.lua` | Règles pures : `shouldPlay` (l.99-117 : pas en combat, groupe accepté, ville déjà vue refusée), file bornée avec boss avant ville (l.370-394), minuteur de sécurité (l.357), variantes `reducedVersion` (l.157) et `shortVersion` des boss déjà vus (l.173), contrôle de données `problems` (l.209-281), `dataProblems` (l.284-302). | `CinematicFlow.lua:11-13`, `CinematicData` (hors lot) | PRÊT À BRANCHER (drapeau `cinematics` : non trouvé dans `ServerConfig`, supposé absent) |
| `CinematicFlow.lua` | Décisions serveur : `decideServerPlay` (l.39-55), `markSeenText` (l.60-71, limite `DataSchema.LIMITS.cinematicText`, hors lot), `markPending`/`consumePending` (l.75-89), `playbackSeconds` (l.101-109), `parseContext` (l.120-136, groupe borné à 100). | `CinematicPlan.lua` ; appelants serveur hors lot | PRÊT À BRANCHER (appelants non trouvés) |

## 2. Comment ça marche ensemble (en partie)
- **Conversation** : le client envoie `DialogueOpen` (identifiant de PNJ) puis `DialogueChoose` (index). Le serveur tient l'arbre (`DialogueTrees`, `logic/DialogueTree`, `logic/DialogueFlow`, lot à lire en 2e passe) et renvoie `DialogueNode` : seul le nœud courant et ses réponses accessibles partent au client (`remotes/Dialogue.lua:5-7`).
- **Guidage** : `QuestService` fixe la cible et la liste des lieux découverts ; `GuideHud` recalcule la direction en direct avec `Guide.describe` (`GuideHud.lua:246`). Le passage gratuit (`Guide.freeRide`, `QuestService.lua:493`) ne vaut que pour le trajet proposé (`Guide.lua:112-116`).
- **Tutoriel** : `TutorialService` construit `TutorialPlan` à partir de `TutorialData` (`TutorialService.lua:27`). Le client ne peut que passer l'étape ou le tutoriel et signaler trois gestes (`remotes/Quests.lua:31-42`).
- **Histoire** : `StoryService` charge `histoire/RecitComplet` (`StoryService.lua:20`), qui charge `histoire/Recit`. Le client envoie `StoryInteract` avec un identifiant de point, le serveur vérifie (`remotes/Story.lua:3-4`).

## 3. État, un seul mot par système (vu ou indiqué)
- Quêtes, intrigue, tutoriel (`MainQuest.lua`, `TutorialData.lua`, `remotes/Quests.lua`) : **EN LIGNE** (`QuestService.lua:25-32`, drapeau `quests` dans `val_daube`, `ServerConfig.lua:246`).
- Histoire et récit (`Recit.lua`, `Ecriture.lua`, `Gens.lua`, `RecitComplet.lua`) : **EN LIGNE** (`story` dans `val_daube`, `ServerConfig.lua:248`). La suite côté serveur est volontairement non envoyée (règle écrite `server/histoire/RecitComplet.lua:4-5`, contenu non lu ici). `Chapitre1` est absent de la liste d'envoi : **INCOMPLET** (`RecitComplet.lua:32`, `EN_ATTENTE`).
- Dialogue à choix (`DialogueTree.lua`, `DialogueFlow.lua`, `Dialogue.lua`, `remotes/Dialogue.lua`) : **EN LIGNE** (`dialogue` dans `val_daube`, `ServerConfig.lua:247`).
- Guidage vers l'objectif (`Guide.lua`) : **EN LIGNE** (`guide`, `ServerConfig.lua:249`).
- Cinématiques (`CinematicPlan.lua`, `CinematicFlow.lua`, `remotes/Cinematics.lua`) : **PRÊT À BRANCHER**. Drapeau `cinematics = false` (`ServerConfig.lua:98`), absent du profil `val_daube`. `CinematicController` est en `startOptional` (`client/init.client.lua:288`), `CinematicService` en `startFeature` (`server/init.server.lua:163`).
- Fêlure (`RiftData.lua`) : **DORMANT** (`ServerConfig.lua:88-89`, `RiftService` non lancé).
- Ciel fendu (`CielFendu.lua`) : **DORMANT** (aucun `CielFenduController` dans `init.client.lua`, grep vu).
- Ouverture (`OuvertureData.lua`, `textes/Ouverture.lua`) : **DORMANT** (`Ouverture` absent de `RemoteDefinitionsExtra.lua:16-44`, `OuvertureService` non requis par `init.server.lua`, `OuvertureEcran` non démarré par `init.client.lua`).
- Journal de lore (`LoreJournal.lua`) : **DORMANT** (aucun `require` dans `src`, grep vu).
- Histoire « StoryChapters » : **DORMANT** (aucun `require` trouvé ; seul `StoryProgress.lua`, hors lot et non appelé, le cite).
- Habitants et voix (`NpcVoices.lua`) : **EN LIGNE** (`NpcVoiceController` démarré, `client/init.client.lua:169`, `ServerConfig.lua:187`). `NpcValDAubeLieux.lua` : **DORMANT** (aucun `require` dans `src`, grep vu).
- Quêtes secondaires (`SideQuestData.lua`, 50 quêtes, comptées par `reward =` l.51-660) : **EN LIGNE** (`RemoteService.lua:15, 142`, `NpcService.lua:24, 510`).

## 4. Pour brancher (sans rien faire ici)
- Cinématiques : mettre `cinematics = true` dans le profil `val_daube` (`ServerConfig.lua:98` et liste l.239-254), puis tester en Studio (commentaire `ServerConfig.lua:98` : « à valider en Studio »).
- Fêlure : brancher `RiftService` (non lancé) et le drapeau `rifts` (`ServerConfig.lua:89`) ; attendre la place des éclats (commentaire l.88).
- Ouverture et ciel fendu : `OuvertureService` et `CielFenduController` ne sont démarrés nulle part ; à décider avec le créateur avant tout branchement.
- Chapitre 1 : retirer ou garder `EN_ATTENTE` (`RecitComplet.lua:32`) quand le texte est envoyé au client.

## 5. Pièges et bugs vus (fichier:ligne)
1. **Parité FR/EN non contrôlée à l'exécution** : `histoire/Ecriture.lua:4` promet « une langue ne peut pas oublier une phrase de l'autre », mais `Ecriture.put` (l.87-91) écrit `texts.en[full] = en` sans vérifier que `en` existe, et ne contrôle que les doublons (l.89). Même absence dans `Recit.lua:68-74` (`person.hello.en`) et `Ecriture.lua:116`. Une phrase sans anglais passe sans erreur : la clé anglaise reste vide. Le contrôle, s'il existe, est dans `tests/` (non lu).
2. **Traduction sans garde** : `textes/Histoire.lua:39-42` copie `Recit.textes.fr` dans `fr` et fait `en[key] = Recit.textes.en[key]` (l.41), sans contrôle. Même cause que le point 1 : une clé française sans anglais donne `nil` sans erreur.
2. **Consigne de touche contradictoire** : `TutorialData.lua:8` dit « Z Q S D (AZERTY) », l.50 écrit « Z, Q, S, D », mais l.77 écrit « Appuie sur Q (A sur AZERTY) » pour l'esquive. Sur un clavier AZERTY, la touche marquée « A » n'est pas « Q ». Pour un débutant, le texte est ambigu : à corriger par le créateur ou la relecture.
3. **Étape « passer » sans garde côté client** : `remotes/Quests.lua:28-29` indique que le serveur refuse « step » tant que le bouton n'est pas proposé. Ce contrôle n'est pas dans le fichier de remote : à vérifier dans `TutorialPlan` (hors lot, non lu).
4. **Remote à liste fermée** : `remotes/Cinematics.lua:22-24` construit `knownIds` une seule fois au chargement. Une cinématique ajoutée à `CinematicData` après ce chargement est refusée sans message : comportement voulu (le texte l.6-7 le dit), mais à savoir quand on ajoute une cinématique.

3. **Valeur de tranche non vérifiée** : `logic/NpcComposer.lua:149` teste `face.age == "age"` et `"jeune"`. Ces valeurs doivent exister dans `NpcModules.faces` (hors lot, non lu). Sinon la couleur des cheveux ne change jamais.
4. **Division par zéro possible** : `logic/CielFendu.lua:352` divise par `luminance(light.color) * light.opacity`. Si l'opacité vaut 0, `room` peut valoir inf ou NaN. Cas limite, non reproduit (supposé).
5. **Ordre de contrôle** : `logic/MainQuest.lua:386-388` compare `objective.count < 1` avant de vérifier que `count` est un nombre. Une quantité texte provoque une erreur de comparaison au lieu d'un message.
6. **Garde de type absente** : `logic/DialogueFlow.lua:539-541` compare `held ~= value` sans vérifier le type de `effect.value` avant la comparaison (la validation est faite plus tôt par `DialogueTree.validate`, `DialogueTree.lua:448-450`).

## 6. Écarts avec le plan et le guide
- Non vérifiés : `docs/refonte/PLAN_DIRECTEUR.md` (l'en-tête `RiftData.lua:1` cite « PD §19.1 », `OuvertureData.lua` cite « plan directeur §4 » dans le registre). Écart non prouvé dans cette passe.
- `GUIDE_INTERFACES_ET_JEU.md` : non lu dans cette passe.

## 7. Non lu ou non vérifié (à compléter)
- **Lus en entier** : `RiftData`, `TutorialData`, `remotes/*` (5), `textes/Histoire`, `textes/Ouverture`, `histoire/Recit`, `histoire/Gens`, `histoire/Ecriture`, `logic/Dialogue`, `logic/DialogueTree`, `logic/DialogueFlow`, `logic/CinematicFlow`, `logic/CinematicPlan`, `logic/Guide`, `logic/LoreJournal`, `logic/NpcComposer`, `logic/MainQuest`, `logic/CielFendu`.
- **Structure seulement (grep de titres, sans lecture du contenu)** : `histoire/Prologue` (chapitre c0, quêtes c0_00 à c0_10), `histoire/Chapitre1` (c1, quêtes c1_01 à c1_08), `StoryChapters` (chapitres et quêtes par identifiant), `SideQuestData` (50 quêtes), `NpcVoices` (2597 lignes, généré), `textes/Habitants`, `NpcValDAubeLieux`, `OuvertureData`, `histoire/Lieux`. Le contenu narratif n'a pas été lu : rien n'est affirmé sur le texte.
- Ancienne liste, à titre d'historique : `textes/Ouverture.lua`, `textes/Habitants.lua`, `NpcValDAubeLieux.lua`, `NpcVoices.lua`, `OuvertureData.lua`, `SideQuestData.lua`, `StoryChapters.lua`, `histoire/Chapitre1.lua`, `histoire/Prologue.lua`, `histoire/Recit.lua`, `histoire/Ecriture.lua`, `histoire/Gens.lua`, `histoire/Lieux.lua`, `logic/CielFendu.lua`, `logic/CinematicFlow.lua`, `logic/CinematicPlan.lua`, `logic/DialogueFlow.lua`, `logic/DialogueTree.lua`, `logic/LoreJournal.lua`, `logic/MainQuest.lua`, `logic/NpcComposer.lua`.
- Hors lot, à confirmer par Grep : `RemoteDefinitionsExtra.lua` (quels remotes du lot sont listés), `init.server.lua` et `ServerConfig.lua` (qui démarre `RiftService`, `TutorialService`, `StoryService`, `QuestService`, `NpcService`), `OuvertureSession`.
