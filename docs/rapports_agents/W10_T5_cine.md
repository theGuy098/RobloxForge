# W10_T5_cine : rapport (contrôleur client des cinématiques, activable par drapeau)

## 1. Fichiers créés (aucun fichier existant modifié)

- `src/shared/logic/CinematicFlow.lua` (pur)
- `tests/CinematicFlow.spec.lua`
- `src/shared/data/remotes/Cinematics.lua`
- `src/server/services/CinematicService.lua`
- `src/client/controllers/CinematicController.lua`
- `docs/cinematiques_integration.md`
- `docs/rapports_agents/W10_T5_cine.md`

## 2. Comportement

- **Serveur** : `CinematicService.play(player, id, anchor?, yaw?, context?)` vérifie l'identifiant, lit
  `cinematicSeen` dans le profil (via `DataService.get`) et refuse une ville déjà vue (sauf `replay`), une
  lecture en combat ou en groupe sans accord. Sinon il envoie `CinematicPlay` avec `{ id, anchor, yaw, context }`.
  `CinematicSeen` (client vers serveur, id limité aux cinématiques livrées) ajoute l'id au profil.
- **Client** : `CinematicController.start()` écoute `CinematicPlay`, vérifie l'id, appelle `CinematicPlayer.play`
  sous `pcall`. En cas d'erreur : `CinematicPlayer.skip` puis remise de la caméra en `Custom` si elle est restée
  `Scriptable` sans lecture. À la fin, il envoie `CinematicSeen`.
- **Règles** (`CinematicFlow`) : décision serveur, marquage idempotent et trié, texte limité à la taille du profil,
  durée plafonnée (12 s, 3 s en mouvement réduit), saut autorisé seulement si la donnée le permet, nettoyage du
  contexte reçu (booléens stricts, taille de groupe bornée, NaN écarté).
- Aucun démarrage automatique : les deux services ne sont lancés que par les drapeaux.

## 3. Lignes de branchement à faire par l'orchestrateur

1. `src/shared/data/ServerConfig.lua`, dans `features`, après `social = false,` :
   `cinematics = false, -- cinématiques de ville et de boss : à valider en Studio avant activation`
2. `src/shared/data/RemoteDefinitionsExtra.lua`, dans `builders`, après `require("./remotes/BossPhases") :: any,` :
   `require("./remotes/Cinematics") :: any,`
3. `src/server/init.server.lua`, après le bloc `startFeature("bossTelegraph", "BossPhaseService", ...)` :
   `startFeature("cinematics", "CinematicService", function() return require(script.services.CinematicService) end)`
   (sur plusieurs lignes comme les autres blocs).
4. `src/client/init.client.lua`, dans les `startOptional`, après le bloc `social` :
   `startOptional("cinematics", "CinematicController", function() return require(script.controllers.CinematicController) end)`
5. Déclenchements serveur : `CinematicService.play(player, "ville_<id>", centre, 0, ctx)` sur `enterTown:<id>` et
   `CinematicService.play(player, "boss_<id>", positionBoss, yaw, ctx)` sur `bossAggro:<id>`, avant le combat.

Détail et points à traiter : `docs/cinematiques_integration.md`.

## 4. Résultats des commandes

- `lune run tools/lune/run_tests CinematicFlow` : 31 passés, 0 échoué.
- `stylua` sur les 5 fichiers Lua et le spec : fait.
- `selene` sur ces fichiers : 0 erreur, 0 avertissement.
- `luau-lsp analyze` (sourcemap écrite dans le scratchpad, `sourcemap.json` du dépôt non modifié) : aucune erreur
  dans mes fichiers. Les erreurs restantes concernent `CraftRecipeCatalog.lua`, hors périmètre.
- La suite complète n'a pas été lancée, conformément aux consignes.

## 5. Limites, points fragiles, à valider en Studio

- Rien n'est vérifié en Studio. `CinematicController` et `CinematicService` dépendent de services Roblox et ne sont
  couverts par aucun test Lune ; ils n'ont été contrôlés que par `luau-lsp`, `selene` et relecture.
- `CinematicPlayer.setSeen` n'est appelé par personne : le profil `cinematicSeen` doit être transmis au client.
- Invulnérabilité pendant la lecture : non appliquée (à faire côté serveur).
- Réduction de mouvement : l'attribut `ReducedMotion` n'est posé par aucun code. Le réglage du joueur n'atteint pas la cinématique.
- Pas de tap long : « Passer » est un clic, Espace ou Entrée.
- `onDone` est aussi appelé quand la mise en place échoue, ce qui peut marquer vue une cinématique jamais affichée (cas rare).
- Le marquage « vue » a lieu aussi après un saut (choix de conception, documenté).
- Cadrages et épithètes des boss : hérités de W8_T1, à régler à l'œil.
