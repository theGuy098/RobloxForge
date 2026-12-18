# Notes de patch et retours joueurs : branchement (W14_T3_notes)

Fonction désactivée par défaut (`ServerConfig.features.liveOps = false`). Rien n'est encore validé en Studio.
Ce document liste les lignes à ajouter dans les fichiers protégés, pour l'orchestrateur.

## 1. Fichiers

| Fichier | Rôle |
|---|---|
| `src/shared/logic/LiveOpsFlow.lua` | Logique pure : versions à montrer, version vue, contrôle d'un retour |
| `tests/LiveOpsFlow.spec.lua` | 29 tests (version vue, première connexion, fréquence, catégorie, texte vide ou trop long, lien) |
| `src/shared/data/remotes/LiveOps.lua` | Déclaration des remotes (module « builder ») |
| `src/server/services/LiveOpsService.lua` | Service serveur : lecture du profil, filtrage TextService, journal AuditLog |
| `src/client/controllers/LiveOpsController.lua` | Contrôleur client : réception des notes, signalement de la version lue |
| `src/client/ui/PatchNotesPopup.lua` | Fenêtre « Nouveautés » (liste défilante, bouton « Compris », non modale) |

Données existantes utilisées : `src/shared/data/PatchNotesData.lua`, champ `patchNotesSeen` du profil (schéma 7,
voir `docs/profil_joueur.md`). Aucune migration de schéma n'est nécessaire.

## 2. Lignes de branchement (à faire par l'orchestrateur)

1. `src/shared/data/ServerConfig.lua`, dans `features`, après la ligne `social = false, ...` :
   ```lua
   liveOps = false, -- notes de patch et retours joueurs : filtrage TextService à valider en Studio
   ```
2. `src/shared/data/RemoteDefinitionsExtra.lua`, dans la table `builders`, après `require("./remotes/Dialogue") :: any,` :
   ```lua
   require("./remotes/LiveOps") :: any,
   ```
3. `src/server/init.server.lua`, après le bloc `startFeature("social", "ChatService", ...)` (donc après `RemoteService.start`) :
   ```lua
   startFeature("liveOps", "LiveOpsService", function()
   	return require(script.services.LiveOpsService)
   end)
   ```
4. `src/client/init.client.lua`, après le bloc `startOptional("social", "SocialController", ...)` :
   ```lua
   startOptional("liveOps", "LiveOpsController", function()
   	return require(script.controllers.LiveOpsController)
   end)
   ```
5. `src/shared/data/Strings.lua` (FR) et `src/shared/data/StringsEn.lua` (EN), clés d'interface :
   | Clé | FR | EN |
   |---|---|---|
   | `ui_notes_titre` | Nouveautés | What's new |
   | `ui_notes_compris` | Compris | Got it |
   | `ui_notes_masquees` | Autres versions non affichées : %d | Older versions not shown: %d |
   Sans ces clés, `Strings.get` renvoie la clé elle-même (affichage dégradé, sans erreur).
6. `tests/FeatureFlags.spec.lua` : ajouter `"liveOps"` à `RISKY_FLAGS` et à `EXPECTED_FLAGS`.
7. `tests/ExtraRemotes.spec.lua` : ajouter `"LiveOps"` à `BUILDER_NAMES` et `"PatchNotesRequest"` à `NO_ARGUMENT_REMOTES`
   (ce remote client vers serveur n'a aucun argument, la liste explicite doit le dire).

## 3. Remotes

| Nom | Type | Sens | Arguments | Réponse |
|---|---|---|---|---|
| `PatchNotesRequest` | function | client vers serveur | aucun | `{ versions, hidden }`, ou rien si le profil n'est pas chargé |
| `PatchNotesPending` | serverEvent | serveur vers client | — | `{ versions, hidden }` poussé au chargement du profil |
| `PatchNotesSeen` | event | client vers serveur | version (1 à 32 car.) | — |
| `FeedbackSend` | function | client vers serveur | catégorie (liste fixe), texte (au plus 1200 octets) | `{ ok, reason? }` |

Le client n'envoie jamais d'identifiant ni de contexte : le serveur déduit tout du profil et de la session.
Un remote de notes reçoit au plus `LiveOpsFlow.MAX_NOTES_SENT` (5) versions ; les autres sont seulement comptées.

## 4. Règles appliquées

- **Notes** : une version n'est montrée qu'une fois. Le serveur ne fait jamais reculer `patchNotesSeen` et refuse
  une version qui n'existe pas dans `PatchNotesData`. La fenêtre signale la version la plus récente à la fermeture.
- **Retours** : catégorie parmi `bug`, `idée`, `équilibrage`, `autre` ; texte de 10 à **300** caractères après
  nettoyage ; liens refusés ; un retour toutes les **2 minutes** et 10 par jour UTC (règles de `Feedback`) ;
  un seul envoi en cours par joueur.
- **Filtrage obligatoire** : chaque texte passe par `TextService:FilterStringAsync` avec l'UserId de l'auteur,
  avant d'être journalisé. Si le filtre échoue, le retour est refusé (`filterUnavailable`) et rien n'est gardé.
- **Vie privée** : seuls l'identifiant du joueur et le texte filtré d'un retour sont journalisés (AuditLog),
  avec la catégorie et la version. Aucun autre champ personnel n'est collecté.

## 5. Écarts avec les documents existants (à trancher)

- Longueur d'un retour : `live_ops.md` et `Feedback` disent 500 caractères ; la consigne d'intégration dit 300.
  Le flux applique **300** (la règle la plus stricte). Pour revenir à 500, changer `LiveOpsFlow.MAX_TEXT_CHARS`.
- Fréquence : la consigne d'intégration parle de 1 retour par minute ; `Feedback` impose 2 minutes. Le flux
  applique **2 minutes** (plus stricte).
- Stockage des retours : `live_ops.md` (§6) prévoit un stockage dédié (DataStore). Ce lot ne l'écrit pas : les
  retours ne vivent que dans le journal AuditLog, en mémoire, jusqu'au redémarrage du serveur.
- Contexte joint : seule la version de la dernière note est jointe. Zone, niveau, préréglage graphique et fps ne
  sont pas envoyés (le remote n'en prévoit pas), donc `Feedback.attachContext` n'en reçoit aucun.
- Limitation de fréquence : gardée en mémoire du serveur. Une reconnexion la remet à zéro.

## 6. À valider en Studio avant activation

- `TextService:FilterStringAsync` puis `GetNonChatStringForBroadcastAsync` : vérifier que la forme retenue est
  bien celle attendue pour un texte stocké et lu par l'équipe (et non affiché à d'autres joueurs).
- Ordre d'arrivée : `PatchNotesPending` peut partir avant que le client n'écoute ; `PatchNotesRequest` couvre ce cas
  quand le profil est déjà chargé. Vérifier qu'aucune fenêtre n'est proposée deux fois.
- Affichage : tailles de la fenêtre sur écran tactile et sur petit écran, défilement avec beaucoup de lignes.
- Le contrôleur n'a aucun écran de retour : `LiveOpsController.sendFeedback` existe, mais aucun bouton ne l'appelle.
