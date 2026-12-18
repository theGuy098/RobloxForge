# Rapport W15_T6_tuto_ui : bandeau d'indice du tutoriel

## 1) Fichiers

Créés :
- `src/shared/logic/TutorialHintModel.lua` : logique pure de décision (apparition, fermeture, plafonds, délai, sauvegarde).
- `src/client/ui/TutorialHint.lua` : bandeau d'interface, lit `QuestController.getState()`, affiche la décision.
- `tests/TutorialHintModel.spec.lua` : 34 tests.
- `docs/tuto_ui_integration.md` : comportement, clés de localisation FR/EN, limites.
- `docs/rapports_agents/W15_T6_tuto_ui.md` : ce rapport.

Modifiés : aucun fichier existant.

Non touchés, volontairement : `Strings.lua`, `StringsEn.lua`, `ServerConfig.lua`, `FeatureFlags.spec.lua`,
`init.client.lua`, `RemoteDefinitions.lua`, `journal.md`, `default.project.json`.

## 2) Résumé du comportement

- Le bandeau affiche l'indice (`tutorial.hint`, palier 1 de `TutorialPlan`) de l'étape en cours, dans un cadre
  parchemin en haut au centre. Il ne bloque ni le jeu ni les boutons tactiles.
- « Fermer » masque l'étape courante pour la session. Le bandeau ne revient pas pour cette étape.
- « Passer l'étape » n'apparaît que si `canSkipStep` est vrai. Il appelle `QuestController.skipTutorial("step")` ;
  le serveur valide.
- Rien ne s'affiche quand le tutoriel est fini ou passé, sans étape, sans indice, ou quand une page/un dialogue est ouvert.
- Plafonds par défaut : 2 apparitions par étape, 10 au total, 30 s minimum entre deux apparitions.
  Une apparition refusée ne consomme rien.
- Ordre de priorité documenté dans `TutorialHintModel.lua` et testé.
- Textes : clés `ui_tuto_*` via `Strings.get`. Si la clé manque (`Strings.get` renvoie la clé), repli :
  texte français intégré pour les libellés, texte d'indice envoyé par le serveur pour l'indice.
  `Strings.get` n'accepte pas de repli en argument : la comparaison « résultat = clé » tient ce rôle.
- Aucun démarrage automatique : le bandeau ne se lance que via `startOptional` derrière un drapeau désactivé.

## 3) LIGNES DE BRANCHEMENT À FAIRE par l'orchestrateur

Ordre recommandé. Le bandeau dépend de `features.quests` : ne jamais activer `tutorialHints` sans `quests`.

1. `src/shared/data/ServerConfig.lua`, dans `features`, après la ligne `quests = false, ...` :
   ```lua
   tutorialHints = false, -- bandeau d'indice du tutoriel : à valider en Studio (dépend de quests)
   ```

2. `src/client/init.client.lua`, après le bloc `startOptional("quests", "QuestController", ...)` (lignes 103 à 105) :
   ```lua
   startOptional("tutorialHints", "TutorialHint", function()
   	return require(script.ui.TutorialHint)
   end)
   ```
   Le module expose `start()` ; `startOptional` appelle `loader().start()`, comme pour les autres.

3. `tests/FeatureFlags.spec.lua` (à faire en même temps que le point 1, sinon le test échoue) :
   - dans `RISKY_FLAGS`, après `"house",` : ajouter `"tutorialHints",`
   - dans `EXPECTED_FLAGS`, après `"characterSheet",` (ou après `"house",`) : ajouter `"tutorialHints",`

4. `src/shared/data/Strings.lua` (clés FR) et `src/shared/data/StringsEn.lua` (clés EN) : ajouter les 17 clés
   listées dans `docs/tuto_ui_integration.md`, section 5. Les clés FR sont `ui_tuto_titre`, `ui_tuto_fermer`,
   `ui_tuto_passer` et 14 clés `ui_tuto_etape_<identifiant>`. Sans elles, les replis français s'affichent.

Aucune autre ligne n'est nécessaire. `TutorialHintModel` et `TutorialHint` sont dans `src/shared` et `src/client/ui`,
donc couverts par Rojo.

## 4) Résultats des commandes

- `lune run tools/lune/run_tests TutorialHintModel` : **34 passés, 0 échoués**.
- `stylua` sur les trois fichiers : formatage appliqué.
- `selene` sur les trois fichiers : **0 erreur, 0 avertissement**.
- `luau-lsp analyze` (sourcemap écrit dans le scratchpad, pas dans le dépôt) sur `TutorialHintModel.lua` et
  `TutorialHint.lua` : **0 erreur**. Les seuls avertissements sont les globales de tests (`describe`, `it`, `expect`)
  du fichier spec, comme dans les autres specs du dépôt.

## 5) Limites, points fragiles, à valider en Studio

- **Placement** : le bandeau est à 150 px du haut, centré, largeur 92 % plafonnée à 420 px. Il est pensé pour
  ne pas recouvrir la barre de vie (bas), les boutons tactiles (bas et coin haut droit) ni le petit titre de zone.
  Il peut passer sous le grand titre de zone pendant 3,2 s à l'entrée d'une ville. À vérifier sur écran tactile étroit,
  avec encoche et en mode gaucher (`TouchLayout` place le menu à gauche).
- **Écrans modaux** : `ui_busy` ne voit que `PageManager.current()` et `DialoguePanel.isOpen()`. Une cinématique
  ou une autre fenêtre modale ne sont pas détectées.
- **Persistance** : les fermetures et les plafonds ne sont pas sauvegardés (aucun champ de profil). Après une
  reconnexion, le bandeau peut réapparaître pour l'étape en cours (après le délai de 90 s).
- **Dépendance** : sans `quests`, `QuestController` ne démarre pas, `getState()` est nil, le bandeau reste masqué.
- **Non testé en Studio** : seule la logique pure est exécutée sous Lune. Le rendu, la position et les clics
  ne sont pas vérifiés. Les valeurs `maxShowsPerStep`, `maxShowsTotal`, `minIntervalSeconds` sont des hypothèses à régler en jeu.
