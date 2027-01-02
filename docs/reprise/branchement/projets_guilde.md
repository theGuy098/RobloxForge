# Branchement : projets de guilde (drapeau `projetsGuilde`, avec `guildeJoueurs`)

Lignes à ajouter par le pilote :
- `ServerConfig.features` : `projetsGuilde = false,` ; dans `FeatureFlags.spec` si la liste y est tenue.
- `RemoteDefinitionsExtra` : `require("./remotes/ProjetsGuilde") :: any,`
- `StringsExtra` : `ProjetsGuilde = optional("ProjetsGuilde", "projetsGuilde"),`
- `init.server`, après `guildeJoueurs` : `startFeature("projetsGuilde", "ProjetsGuildeService", function() return require(script.services.ProjetsGuildeService) end)` (même forme que les autres).
- `GameEvents.lua`, liste `QUEST_RECEIVERS` : `{ service = "ProjetsGuildeService", flag = "projetsGuilde" },`
- `init.client` / `Hud` : enregistrer `ui/pages/ProjetsGuildePage` comme `EtagePage` (PageManager.register puis Page.start), et l'ajouter à `PLACE_PAGES`.

Règles (chiffres INVENTÉS, dans `data/ProjetsGuildeData.lua`) : semaine du lundi 0 h UTC. But tournant : 300 matériaux récoltés, 200 monstres, 40 fabrications ; 150 écus au coffre, une fois. Boss tournant : Galeries du Phare, Souterrains de la Sylve ; 300 écus, une fois par semaine et par guilde. Coffre plein : la somme reste due. Avancées écrites toutes les 60 s, au départ du joueur et à la fermeture.

Porte du boss : elle ne téléporte pas et ne crée pas de nouveau combat. Le boss est celui du donjon existant (sa vie suit BossScaling, déjà dans DungeonBoss) ; il faut le drapeau `dungeons` et aller à l'entrée du donjon. N'importe quel membre qui le finit compte, même seul.

Accès au tableau : invites posées par `EtagePiece` sur le tableau et la porte (drapeau `etageGuilde`). Sans l'étage, le but avance mais la page ne s'ouvre nulle part.

Tests : `ProjetsGuilde`, `Etage`, `GuildeJoueurs`, `WiringStatic`, `RemotesCroises`, `TextesEnDur`.

Dans Studio (rien n'y est vérifié) : les deux invites à l'étage, la page au doigt en 640x360 (fr et en), le nom du boss affiché, une récolte qui monte, les écus au coffre.

Limites : un serveur coupé brutalement perd au plus une minute d'avancée ; une écriture réussie dont la réponse se perd peut compter l'avancée deux fois (jamais la récompense) ; une avancée faite avant que le serveur connaisse la guilde du joueur ne compte pas.
