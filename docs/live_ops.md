# Exploitation après la sortie (live ops)

> Plan de travail, pas un engagement. Les cadences sont des propositions à valider par le créateur.
> Tout ce qui dépend de Roblox (libellés d'accès, outils de publication) est à vérifier dans le Creator Hub à jour.

## 1. Calendrier type (proposition)

| Rythme | Contenu | Notes |
|---|---|---|
| Hebdomadaire | Correctifs et petits ajustements (une liste, pas de nouveau système) | Publiés sans note détaillée si aucun changement visible |
| Toutes les 2 semaines | Une mise à jour de contenu (zone, quête, boss, cosmétiques) | Une note de patch par version, voir §3 |
| Trimestriel | Événement saisonnier ou grand chapitre | Le calendrier des événements est dans `src/shared/logic/SeasonEvents.lua` et `src/shared/data/` |

Règle : une version = une note de patch. Pas de changement d'équilibrage sans une ligne dans la section « Équilibrage ».

## 2. Procédure de publication par étapes

1. **Privé (équipe)** : la nouvelle version n'est jouée que par le créateur et les testeurs internes. Vérifier le
   tutoriel de bout en bout, la télémétrie d'erreurs (`ErrorTelemetryService`) et les tests Lune.
2. **Amis (testeurs choisis)** : accès limité au cercle d'amis de test, pendant au moins 48 heures. Collecter les
   retours avec la boîte à retours (`Feedback`) et surveiller les indicateurs du §5.
3. **Public** : publication après que l'étape 2 n'a révélé aucun bug bloquant. Garder la version précédente
   sous la main pour un retour arrière rapide.

Libellés exacts des niveaux d'accès et procédure de retour arrière : à vérifier dans le Creator Hub (ce dépôt ne les teste pas).

## 3. Notes de patch

- Données : `src/shared/data/PatchNotesData.lua`, une entrée par version, la plus ancienne en premier.
- Affichage : `PatchNotes.unseen(data, derniereVersionVue)` renvoie les versions non lues, la plus récente en premier ;
  `PatchNotes.format(entry, maxLignes)` produit les lignes à afficher.
- Vérification avant publication : `PatchNotes.validate(PatchNotesData)` doit renvoyer une liste vide.
- Règle : ne lister que ce qui existe réellement dans le jeu. Un système non vérifié en Studio est signalé
  dans le rapport de version, pas dans les notes destinées aux joueurs.
- Le numéro de version suit `M.m.p` : correctif = `p`, contenu = `m`, changement majeur validé par le créateur = `M`.

## 4. Événements et retours

- **Récompense quotidienne** (`DailyReward`) : reste sans punition. Un jour manqué fait reculer la série d'un cran, sans la remettre à zéro.
- **Retours des joueurs** (`Feedback`) : quatre catégories (bug, idée, équilibrage, autre), 10 à 500 caractères,
  pas de liens, un retour toutes les 2 minutes et 10 par jour. Le contexte joint ne contient que la version, la zone,
  le niveau, le préréglage graphique et les fps.
  - **Obligatoire côté serveur** : passer chaque texte par le filtrage officiel de Roblox (TextService) avec
    l'UserId de l'auteur avant de le stocker ou de l'afficher à l'équipe. Sans ce filtrage, ne pas activer la collecte.
  - Relire les retours chaque semaine ; un retour de type « bug » reproductible va dans le suivi, pas dans une liste.
- **Télémétrie d'erreurs** : déjà en place (`ErrorLog`). Elle sert à repérer les erreurs récurrentes après chaque version.

## 5. Indicateurs à suivre (avec `Funnel`)

Le parcours mesuré est celui de `Funnel.defaultSteps(#TutorialData.steps)` :
`joined` → `characterCreated` → `tutorialStep:1` … `tutorialStep:N` → `firstKill` → `firstCraft` → `level5` → `level10`
→ `reachedAureval` → `day2Return`.

| Indicateur | Où le lire | Signal d'alerte |
|---|---|---|
| Création du personnage | passage `joined` → `characterCreated` | Chute supérieure à 35 % (goulot) |
| Tutoriel | passage entre `tutorialStep:n` consécutives | Une étape qui fait tomber plus de 35 % des joueurs : revoir sa consigne ou son indice |
| Premier combat et premier craft | `firstKill`, `firstCraft` | Peu de joueurs atteignent `firstKill` après le tutoriel |
| Progression | `level5` puis `level10` | Délai médian au-delà de « ≤ 1 jour » entre les deux |
| Arrivée à Aureval | `reachedAureval` | Passage faible depuis `level10` |
| Retour | `day2Return` | Taux faible : la première journée est à revoir en priorité |

- Un rapport par version : `Funnel.report(agregat)` produit les lignes en français, goulots compris.
- Fusion des serveurs : `Funnel.merge` ; stockage : `Funnel.serialize` (moins de 4 Ko).
- Confidentialité : la clé de session est un jeton opaque, jamais un UserId (voir `src/shared/logic/Funnel.lua`).
  Aucun parcours individuel n'est conservé.

## 6. Ce qui n'est pas encore branché

- Aucun service ne collecte encore les mesures de `Funnel`, ni ne reçoit les retours de `Feedback`.
  Ces branchements relèvent d'une tâche à part (service serveur, DataStore dédié, filtrage TextService).
- Les seuils (35 %, 5 000 sessions, 2 minutes, 10 par jour) sont des valeurs de départ. À réviser après
  les premières semaines de données réelles.
