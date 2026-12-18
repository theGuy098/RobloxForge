# Rapport W14_T3_notes : notes de patch (« Nouveautés ») et retours joueurs

## 1. Fichiers créés (aucun fichier existant modifié)

- `src/shared/logic/LiveOpsFlow.lua` (pur)
- `tests/LiveOpsFlow.spec.lua` (29 tests)
- `src/shared/data/remotes/LiveOps.lua` (builder de remotes)
- `src/server/services/LiveOpsService.lua`
- `src/client/controllers/LiveOpsController.lua`
- `src/client/ui/PatchNotesPopup.lua`
- `docs/liveops_integration.md`
- `docs/rapports_agents/W14_T3_notes.md` (ce fichier)

Fichier généré par la vérification, hors liste : `sourcemap.json` à la racine (créé par `rojo sourcemap`, à ignorer).

## 2. Comportement

**Notes de patch**
- `LiveOpsFlow.pending(entries, lastSeen)` renvoie les versions plus récentes que la version vue, la plus récente
  en premier, au plus 5 (`MAX_NOTES_SENT`), plus le nombre masqué. Sans version vue : tout.
- `LiveOpsFlow.acceptSeen(entries, lastSeen, claimed)` ne fait jamais reculer `patchNotesSeen`, refuse une version
  inconnue ou mal formée.
- Au chargement du profil, le serveur pousse `PatchNotesPending`. Le client peut aussi demander `PatchNotesRequest`.
  Une liste déjà proposée dans la session n'ouvre pas la fenêtre une seconde fois.
- `PatchNotesPopup` : carte non modale à droite de l'écran, liste défilante, titre mis en avant, bouton « Compris »
  qui ferme la fenêtre et signale la version la plus récente (`PatchNotesSeen`).
- Si `PatchNotes.validate(PatchNotesData)` renvoie des erreurs, rien n'est montré et un avertissement est journalisé.

**Retours joueurs**
- `FeedbackSend(catégorie, texte)` : contrôle dans `LiveOpsFlow.prepareFeedback` (fréquence, catégorie, texte vide,
  trop court, trop long, lien), puis filtrage `TextService:FilterStringAsync` avec l'UserId de l'auteur, puis
  journalisation AuditLog (`feedback_received`). Réponse `{ ok, reason? }`.
- Le contexte joint ne contient que la version de la dernière note (le client n'envoie aucun contexte).
- Un seul envoi en cours par joueur. Si le filtre échoue : refus `filterUnavailable`, rien n'est gardé.

**Remotes** (`src/shared/data/remotes/LiveOps.lua`) : `PatchNotesRequest` (function, sans argument),
`PatchNotesPending` (serverEvent), `PatchNotesSeen` (event, version 1 à 32 car.), `FeedbackSend` (function,
catégorie `oneOf` + texte 1 à 1200 octets).

**Drapeau** : `ServerConfig.features.liveOps` doit rester à `false`. Aucun branchement n'est fait dans les fichiers protégés.

## 3. Lignes de branchement à faire par l'orchestrateur

Le détail (avec les blocs à copier) est dans `docs/liveops_integration.md` §2. En résumé :

1. `src/shared/data/ServerConfig.lua`, dans `features`, après `social = false, ...` :
   `liveOps = false, -- notes de patch et retours joueurs : filtrage TextService à valider en Studio`
2. `src/shared/data/RemoteDefinitionsExtra.lua`, table `builders`, après `require("./remotes/Dialogue") :: any,` :
   `require("./remotes/LiveOps") :: any,`
3. `src/server/init.server.lua`, après le bloc `startFeature("social", "ChatService", ...)` :
   `startFeature("liveOps", "LiveOpsService", function() return require(script.services.LiveOpsService) end)` (format multi-lignes du fichier)
4. `src/client/init.client.lua`, après le bloc `startOptional("social", "SocialController", ...)` :
   `startOptional("liveOps", "LiveOpsController", function() return require(script.controllers.LiveOpsController) end)` (format multi-lignes)
5. `src/shared/data/Strings.lua` (FR) et `src/shared/data/StringsEn.lua` (EN), clés :
   - `ui_notes_titre` : FR « Nouveautés », EN « What's new »
   - `ui_notes_compris` : FR « Compris », EN « Got it »
   - `ui_notes_masquees` : FR « Autres versions non affichées : %d », EN « Older versions not shown: %d »
6. `tests/FeatureFlags.spec.lua` : `"liveOps"` dans `RISKY_FLAGS` et dans `EXPECTED_FLAGS`.
7. `tests/ExtraRemotes.spec.lua` : `"LiveOps"` dans `BUILDER_NAMES`, et `"PatchNotesRequest"` dans `NO_ARGUMENT_REMOTES`.
   Sans cela, le test « remote client vers serveur sans argument » échoue sur `PatchNotesRequest`.

## 4. Résultats des commandes

- `lune run tools/lune/run_tests LiveOpsFlow` : **29 passés, 0 échoué**.
- `stylua` : formaté (les fichiers ont aussi été reformatés par un autre passage pendant le travail ; le contenu est resté identique).
- `selene` sur mes 6 fichiers Luau : **0 erreur, 0 avertissement**.
- `luau-lsp analyze` : aucune erreur de type dans mes fichiers source. Dans la spec, seuls les `UnknownGlobal` pour
  `describe`, `it`, `expect` restent, comme dans toutes les specs existantes.
- Suite complète non lancée (consigne).

Remarque : pendant le travail, `tests/LiveOpsFlow.spec.lua` et `src/shared/logic/LiveOpsFlow.lua` ont été modifiés
hors de ma main (reformatage). J'ai relu les versions en place ; les 29 tests passent sur cette version.

## 5. Limites, points fragiles, à valider

- **Rien n'est testé en Studio.** Le filtrage TextService, le remote, la fenêtre et l'ordre d'arrivée
  (`PatchNotesPending` avant l'écoute du client) ne sont vérifiés que par lecture.
- **Écarts avec les documents existants, à trancher par l'orchestrateur** :
  - Longueur d'un retour : la consigne et `live_ops.md` / `Feedback` ne disent pas la même chose (300 contre 500).
    Le flux applique **300** (plus strict). Constante : `LiveOpsFlow.MAX_TEXT_CHARS`.
  - Fréquence : la consigne dit « 1 par minute », `Feedback` impose « 1 toutes les 2 minutes ». Le flux applique
    **2 minutes** (plus strict, règle de `Feedback`).
- **Stockage des retours : absent.** Les retours ne vivent que dans le journal AuditLog, en mémoire, jusqu'au
  redémarrage. `live_ops.md` §6 prévoit une tâche séparée pour un DataStore dédié.
- **Contexte joint réduit** : seule la version est jointe. Zone, niveau, préréglage graphique et fps ne sont pas
  envoyés (le remote ne les prévoit pas). `Feedback.attachContext` ne reçoit donc que la version.
- **Limitation de fréquence** en mémoire du serveur : une reconnexion la remet à zéro (le profil n'a pas de champ prévu).
- **Filtrage** : `FilterStringAsync` puis `GetNonChatStringForBroadcastAsync` est le choix retenu. À vérifier en Studio
  que c'est bien la forme attendue pour un texte stocké et relu par l'équipe.
- **Interface de retour** : aucun écran n'appelle `LiveOpsController.sendFeedback`. Il faudra un bouton ou une fenêtre
  dédiée, hors de ce lot.
- **Données de notes** : le contenu de `PatchNotesData` vient du journal et du rapport W8_T2, pas d'un essai en jeu.
- **Builder non exercé par les tests existants** : `tests/ExtraRemotes.spec.lua` ne charge `LiveOps` qu'après
  l'ajout de la ligne 7 ci-dessus. Le module lui-même n'a pas été chargé dans Lune (il dépend de `Validators`
  passé en paramètre, sans test dédié).
