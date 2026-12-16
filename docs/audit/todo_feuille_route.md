# Audit : ce qui reste à faire sur Orrevane (RobloxForge)

Date de l'audit : 2026-12-13. Lecture seule : aucun document source ni aucun script n'a été modifié.

## Méthode et légende

- **Sources** : `FDR` = `docs/feuille_de_route.md`, `QO` = `docs/questions_ouvertes.md`, `PS` = `docs/prochaine_session.md`, `J` = `docs/journal.md`. Le chiffre après le préfixe est le numéro de ligne dans ce fichier (y compris pour `QO`, dont la colonne # donne le numéro de question). Lus en entier : FDR, QO, PS, J, `docs/regles_de_travail.md`.
- **Preuves** : chemins dans `src/` et `tests/` (numéro de ligne), depuis le dépôt.
- **État** :
  - *Fait* : présent dans le code et, si le journal le dit, vérifié en Play.
  - *Partiel* : une partie existe dans le code, le reste manque ou n'est pas vérifié.
  - *À faire* : aucune trace dans `src/` (recherche par mot-clé).
  - *Non vérifié* : ne peut pas être confirmé depuis le dépôt (fait dans Studio seulement, ou test à l'écran / tactile).
  - *Décision requise* : bloqué par une décision du créateur.
- **Taille** : P (petit, moins d'une demi-journée), M (quelques jours), G (plus d'une semaine).
- **Limite** : plusieurs scripts n'existent que dans Studio (PS:81, FDR:198). Un item marqué « partiel » peut être plus avancé dans Studio. Le dépôt n'a aucun commit (`git log` vide sur `phase-0/setup`).

## Tableau 1 : chantiers de la feuille de route et de la prochaine session

| # | Item | Source (fichier:ligne) | État | Preuve (src / tests) | Taille |
|---|---|---|---|---|---|
| 1 | Sprint (vitesse de base élevée) | FDR:39 | Partiel | `src/client/controllers/MovementController.lua:2,36,55-58` : sprint sur Ctrl, vitesse de base non vérifiée | P |
| 2 | Dash / esquive, cooldown 0,7 s | FDR:39 ; J:186 ; PS:81 | Partiel | Aucun dash dans `MovementController.lua` (grep vide). Script Studio seulement (PS:81). J:186 : le script règle 1,2 s, pas 0,7 s | P |
| 3 | Auto-attaque en cône devant (épée 5 m / 90°) | FDR:40, 104 ; FDR:156 | Partiel | `src/server/services/CombatActionService.lua:366` (cooldown par arme). Cône non testé en jeu (FDR:156) | M |
| 4 | Fonction « WorldService.onAttack » citée comme faite | FDR:156 | À faire (référence fausse) | Aucune fonction `onAttack` dans `src/server`. La logique est dans `CombatActionService.lua:366` | P |
| 5 | Visée au curseur pour bâtons et arcs | FDR:157 | Partiel | `aimPoint` présent dans `src/client/controllers/combat/CombatController.lua` et `src/server/services/CombatActionService.lua`. Ciblage en combat non testé | M |
| 6 | Couleur de l'arme (teinte moyenne) | FDR:158, 160 | Partiel | `src/shared/logic/WeaponColor.lua` présent. Non vérifié à l'écran | P |
| 7 | Viseur fixe au centre sur mobile | FDR:159 | Partiel | ScreenGui `CombatCrosshair` absent du dépôt (Studio seulement) | P |
| 8 | Bouton d'attaque mobile petit et discret | FDR:41 ; PS:180 | Partiel | `src/client/ui/CombatHud.lua:86` (taille paramétrée). Tactile non testable dans le harnais | P |
| 9 | Touche I (inventaire) ne répond pas | FDR:42 ; PS:173 | Partiel | `src/client/ui/Hud.lua:40` relie I à l'inventaire. Correction non confirmée en jeu | P |
| 10 | Monstres : frappe au sol, charge, cône avec télégraphe | FDR:47, 117-123 | Partiel | Cône : `src/server/services/MonsterService.lua:398-418, 502-503, 564-565`. Télégraphe : marqueur `AttackWarning` (`MonsterService.lua:27`). Genres `m1` et `charge` : `src/shared/logic/monstres/Attaques.lua:344,355`. Frappe au sol : non trouvée | M |
| 11 | Monstres en 3D branchés (66 espèces) | FDR:46 ; PS:33-43 | Fait | `src/client/controllers/MonsterVisuals.lua`, `src/shared/logic/ModelPoses.lua`. Vérifié en Play (PS:38-41). Non vu à l'œil (PS:42) | M |
| 12 | Temps de réapparition des monstres (« à augmenter fortement ») | FDR:48 | À faire | `src/shared/data/WorldData.lua:18` : `monsterRespawnSeconds = 6`, valeur inchangée. Utilisé par `src/server/services/WorldService.lua:438` | P |
| 13 | Boss trop forts : règle 1,5× les PV d'une espèce normale | FDR:49, 128 | À faire | `src/shared/data/Bestiary.lua:133` : `healthFactor = 14` pour le boss. Espèces normales : 0,7 à 1,1 (`Bestiary.lua:34-114`) | M |
| 14 | Boss placés à max de zone + 20 | FDR:49, 128, 241 | Fait | `src/shared/data/Bestiary.lua:10` (`bossLevelOffset = 20`), `src/shared/logic/Spawning.lua:130-131`. 9 zones, 9 blocs de boss | P |
| 15 | Courbe des points de stats : forte au début, stable, dégressive après 20 | FDR:52, 130 | Partiel | `src/shared/logic/Stats.lua:75,181` : gain constant en %. `src/shared/data/ProgressionData.lua:76` : 0,0035 (0,35 %, jugé trop faible en FDR:52). Pas de dégressivité après 20 points | M |
| 16 | Plafond de 60 % par stat | QO:21 (tranchée) | Fait | `src/shared/data/ProgressionData.lua:70` (`maxShare = 0.6`), `src/shared/logic/Stats.lua:104` (`cap_reached`) | P |
| 17 | 10 points de départ par stat | QO:41 (tranchée) | Fait | `src/shared/data/ProgressionData.lua:73` | P |
| 18 | Page Statistiques remplace « Personnage » | FDR:62 ; PS:179 | Partiel | `src/client/ui/Hud.lua:45` (`menu_stats`), `src/client/ui/pages/CharacterPage.lua`. Clic « Attribuer » non vérifié | P |
| 19 | Voyage gratuit (ou quasi) vers les premiers relais | FDR:55 | À faire | `src/shared/data/NpcData.lua:415` : `travel = { baseCost = 10, costPerKm = 3 }`, donc payant. Contredit par QO:10 (en attente) | P |
| 20 | Prix du voyage selon le poids du stockage (équipé exclu) | FDR:56 | À faire | `src/shared/logic/Travel.lua:18` : coût selon la distance seulement. Le poids (`src/shared/logic/Transport.lua:30-58`) n'est utilisé que par `src/server/services/MarketService.lua:39` | M |
| 21 | Banque propre à chaque ville | FDR:57 | À faire | Aucune occurrence de « banque » ou `Bank` dans `src/` | M |
| 22 | Passeur de la ville de départ vers la 2e ville ; villes lointaines verrouillées | FDR:58 | Partiel | Rôle passeur : `src/server/services/NpcService.lua:314,439,559`, `src/shared/data/NpcData.lua:75`. Déblocage des villes non vérifié | M |
| 23 | Inventaire en 4 zones (équipé, consommables, stockage, livres) | FDR:61 ; PS:178 | Partiel | `src/client/ui/pages/InventoryPage.lua` (rendu vérifié, PS:178). Équipement changeable absent côté serveur (PS:178) | G |
| 24 | Poids du stockage affiché en chiffres | PS:178 | À faire | Non affiché (PS:178) | P |
| 25 | Menu latéral à droite avec flèche | FDR:64 ; PS:175 | Partiel | `src/client/ui/Hud.lua:36-86` (liste `MENU`). Flèche vue en capture (PS:175), ouverture non vérifiée | M |
| 26 | HUD : nom, argent, XP sur fond invisible ; barre de vie stylée | FDR:63 ; PS:175 | Partiel | Stats en bas à gauche vérifiées (PS:175). Barre de vie stylée non trouvée | P |
| 27 | Dialogues PNJ : même style, page 1 texte, page 2 boutons | FDR:65 ; PS:176 | Partiel | `src/client/ui/DialoguePanel.lua:136` (deux pages). Page 2 non vérifiée (PS:176) | M |
| 28 | Thème parchemin / cuir, police Fondamento | FDR:66, 213 ; PS:174 | Fait | `src/client/ui/Theme.lua:41-43`. Vérifié en jeu (PS:174). Reste : bordure cuir « travaillée » (FDR:36) | P |
| 29 | Marchands tous identiques ; premier marchand (reste de test) | FDR:69 ; PS:182-183 | Partiel | `src/shared/data/NpcData.lua` (startNpcs). Statiques retirés (PS:182-183). Ouverture de boutique non vérifiée | M |
| 30 | Bibliothécaire ne répond pas au clic | FDR:69 ; PS:184 | Partiel | `src/server/services/GreyboxService.lua:151,163,167` (tag, étiquette, prompt). `src/client/ui/Hud.lua:258` ouvre les classes. Ouverture non vérifiée | P |
| 31 | Achat de classe sur mobile sans effet | FDR:71 | À faire | `src/client/ui/pages/ClassesPage.lua:126` : seul écouteur `buy.Activated`. Cause non identifiée, test tactile absent | M |
| 32 | Marchands ouvrent leur propre commerce (et non l'Atelier) | FDR:70 | Partiel | Tag `PotionShop` : `src/server/services/CraftingService.lua:23`. À vérifier en jeu | P |
| 33 | Marché : onglets Ventes / Achats / Vendre, recherche, filtres imbriqués, tri | FDR:73-80 ; PS:177 | Partiel | `src/client/ui/pages/MarketPage.lua` (52 occurrences onglets et filtres). Ouverture non vérifiée (PS:177) | G |
| 34 | Retirer Marché, Atelier, Forge du menu bas | FDR:74, 86 | Fait | `src/client/ui/Hud.lua:55, 62, 69` (`hidden = true`) | P |
| 35 | Bâtiment de marché identique dans les grandes villes | FDR:75 ; PS:177 | Partiel | `src/server/services/MarketService.lua` (`placeBuildings`, PS:177). Ouverture non vérifiée | M |
| 36 | Recherche visuelle d'interfaces Albion Online | FDR:83 | Hors code | Recherche documentaire, pas de code | P |
| 37 | Recopier les scripts Studio dans `src/` | FDR:198 | Partiel | `MouseLockController.lua`, `TerrainStyle.lua`, `LightQualityController.lua` présents. `MovementController.lua` sans dash (ligne 2) | M |
| 38 | Réparer le Journal Studio (accolade) | FDR:200 | Non vérifié | Journal dans `ServerStorage` (Studio), hors dépôt | P |
| 39 | Premier commit | FDR:201 | À faire | `git log` : aucun commit sur `phase-0/setup` | P |
| 40 | Mouse lock : caméra libre, déverrouillage sur chaque page | FDR:205 ; FDR:26 | Partiel | `src/client/controllers/MouseLockController.lua`. Test Play par agent (FDR:26). Mobile non testé | P |
| 41 | Test mobile complet (joystick, saut, pages, pas de chevauchement) | FDR:206 ; QO:49 | À faire | Non testable dans le harnais (QO:49) | M |
| 42 | Parcours nouveau joueur : intro, combat, quête, achat, forge | FDR:207 | Partiel | Cinématique jouée (J:70). Forge testée (J:81). Parcours complet non vérifié | M |
| 43 | Mort, réapparition, point de retour, pas de blocage | FDR:208 | Non vérifié | `src/server/services/CombatService.lua:125-130` (PV). Aucune logique de point de retour trouvée | M |
| 44 | Sauvegarde réelle (ProfileStore, « API Services ») | FDR:209 ; J:53 | Partiel | `src/server/persistence/DataService.lua:16-27`, `ServerPackages/ProfileStore.lua` présent. Test réel bloqué (J:53) | M |
| 45 | Sons écoutés et volumes réglés | FDR:210 ; J:154 | Partiel | `src/shared/data/SfxData.lua` (43 sons). `src/client/controllers/SfxController.lua:38,64` (volumes). Jamais écoutés | P |
| 46 | Thème en 9-slice (textures parchemin et cuir) | FDR:214 | À faire | Aucune occurrence de `SliceCenter` dans `src/client/ui` | M |
| 47 | Animations d'ouverture appelées par `PageManager` | FDR:215 | À faire | `src/client/ui/PageManager.lua` : aucun `TweenService` | M |
| 48 | Inventaire : sac en cuir qui s'ouvre | FDR:216 | À faire | Pas d'animation (voir 47) | P |
| 49 | Nouvelle carte du monde dépliée (position, lieux, zoom) | FDR:217 | À faire | Aucune occurrence de `WorldMap` ou `MapPage` dans `src/client` | G |
| 50 | Carnet, grimoire, coup de marteau, parchemin déroulé, volet d'étal | FDR:218 | À faire | Pas d'animations (voir 47) | G |
| 51 | Options : secousses, flashs, volumes, qualité, sensibilité caméra | FDR:220 | Partiel | `VfxShake` / `VfxFlash` : `src/client/controllers/VfxPlayer.lua:844-912`, bascule `src/client/ui/MenuView.lua:403-407`. Volumes : `SfxController.lua:38`. Qualité : `LightQualityController`. Sensibilité absente | M |
| 52 | Personnalisation du personnage (bouton « bientôt ») | FDR:263 | À faire | `src/client/ui/MenuView.lua:25,264` : seulement le texte « bientôt » | G |
| 53 | Textures du sol : herbe fleurie, chemin, pavés, roche, neige, sable | FDR:223 | Partiel | `src/shared/data/TerrainStyle.lua` (herbe, FDR:24). Autres matériaux non vérifiés. Accord de l'utilisateur requis (FDR:223) | G |
| 54 | Textures des bâtiments par nom de pièce | FDR:224 | Non vérifié | `src/server/services/CityService.lua:52` (`ShopfrontData`). Textures par nom non trouvées | M |
| 55 | Relief : crêtes, falaises, vallées | FDR:225 | Partiel | `src/shared/logic/Relief.lua`, `tests/Relief.spec.lua`. Formes de relief non vérifiées | M |
| 56 | Détails : rochers, souches, lucioles, oiseaux | FDR:226 | Non vérifié | Non recherché | M |
| 57 | Remplacer les formes provisoires (remparts, arbres, décors, PNJ) | FDR:229-232 | Partiel | Kit de bâtiments importé (J:163, 407 meshes). Monstres 66 et armes 324 (PS:187-192). PNJ : `npc_mesh_missing` (PS:70) | G |
| 58 | Erreur ContentId `203785492` | FDR:235 ; PS:70 | À faire | Signalée, non corrigée (PS:70) | P |
| 59 | Assets refusés par la modération (plusieurs identifiants) | QO:48 | À vérifier | Liste dans QO:48, à contrôler sur le Creator Dashboard | P |
| 60 | Animations d'attaque, de touche et de mort (joueur et monstres) | FDR:238 | Partiel | `src/client/controllers/combat/AnimPlayer.lua`, `WeaponSwing`, `src/shared/logic/ModelPoses.lua`. Mort des monstres : visuel retiré (PS:37). Mort du joueur non trouvée | M |
| 61 | Retour d'impact : chiffres de dégâts, recul, son | FDR:239 | Partiel | Hitstop : `CombatController.lua:299-300, 346`, `AnimPlayer.lua:205`. Chiffres de dégâts et son d'impact non trouvés | M |
| 62 | Zones au sol (vert, orange, rouge) et 8 finitions | FDR:240 | Partiel | `src/shared/logic/VfxZone.lua`, `tests/VfxZone.spec.lua`, `src/shared/data/FinisherData.lua`. Une seule finition vue (J:153) | M |
| 63 | Boss : 5 à 6 espèces par tranche de 30 niveaux | FDR:241 | Fait | `src/shared/data/Bestiary.lua:3,18` (9 zones). Les PV des boss sont traités en 13 | P |
| 64 | Équilibrage à partir de `simulations/` | FDR:242 | Partiel | `simulations/` (J:18-24), `tests/Consistency.spec.lua` | M |
| 65 | Journal de quêtes, suivi à l'écran, repères sur la carte | FDR:245 | À faire | Aucune occurrence de `QuestJournal`, `QuestLog`, `Minimap`, `Waypoint` | M |
| 66 | Tutoriel intégré aux 10 premières minutes | FDR:246 | À faire | Aucune occurrence de `Tutorial` ou `Tutoriel` (seul `TutorialMusic`, `SfxData.lua:72`) | M |
| 67 | Voyage rapide par les passeurs, testé | FDR:247 | Partiel | `src/shared/logic/Travel.lua`, `src/server/services/NpcService.lua:32,43`. Test non réalisé | M |
| 68 | Validation forge et artisanat ; catalogue d'armes complet | FDR:248 | Partiel | `src/shared/data/WeaponCatalog.lua` (324 armes), `tests/Forge.spec.lua`, `tests/Crafting.spec.lua`. J:81, J:86 | M |
| 69 | Marché entre joueurs (vente, achat à deux, taxes) | FDR:249 ; QO:26 | Partiel | `src/server/services/MarketService.lua:371`, `src/shared/logic/MarketLedger.lua`, `tests/Market.spec.lua`. Achat entre deux joueurs non testé (J:133) | G |
| 70 | Quêtes rares, épiques, légendaires | FDR:250 | À faire | `src/shared/data/SideQuestData.lua` : aucune mention de rareté | M |
| 71 | Récompenses de découverte, coffres, lieux secrets | FDR:251 | À faire | Aucune occurrence de coffre, `Chest` ou `Secret` | G |
| 72 | Groupes (Party API) | FDR:254 | À faire | Aucune occurrence de `PartyId` ou `SocialService` | G |
| 73 | Échanges sécurisés entre joueurs | FDR:254 | À faire | Seul le marché existe (`MarketService.lua:371`). Pas d'échange direct | G |
| 74 | Guildes | FDR:254 ; QO:29 | Décision requise | Aucune occurrence. QO:29 : « toujours non décidé » | G |
| 75 | Chat de proximité | FDR:254 | À faire | Aucune occurrence de `TextChatService` | M |
| 76 | PvP en zones dédiées (point d'accroche) | FDR:254 ; QO:29 | Partiel | Point d'accroche : `src/server/services/FinisherService.lua:123` (`onPlayerKill`). Décision QO:29 | M |
| 77 | Classements | FDR:254 | À faire | Aucune occurrence de `Leaderboard` ou `OrderedDataStore` | M |
| 78 | Profilage Brèchemoulin, streaming, niveaux de détail | FDR:257 ; J:165 | Partiel | `StreamingEnabled` actif (PS:43). 50 fps à Brèchemoulin (J:165). Aucun LOD trouvé (`StreamingMesh`, `LevelOfDetail` absents de `src`) | G |
| 79 | Mémoire mobile (3,5 Go à réduire) | FDR:258 ; J:165 | À faire | Non mesuré sur mobile | M |
| 80 | Audit des remotes (validation, limites de fréquence) | FDR:259 | Partiel | `src/shared/logic/RemoteGuard.lua`, `src/shared/logic/RateLimiter.lua`, `tests/RemoteGuard.spec.lua`, `tests/RateLimiter.spec.lua`. Audit complet non fait | M |
| 81 | Sauvegardes : versions, test d'arrêt brutal | FDR:260 | Partiel | `src/shared/logic/DataSchema.lua` (migrations v0 à v6, J:77, J:84). Test d'arrêt non fait | M |
| 82 | Statistiques (`AnalyticsService`) | FDR:265 | À faire | Aucune occurrence de `AnalyticsService` | M |
| 83 | Monétisation cosmétique | FDR:266 ; QO:31 | À faire | Aucune occurrence de `GamePass`, `DeveloperProduct`, `ProcessReceipt`. Décision QO:31 | G |
| 84 | Test fermé puis publication | FDR:267 | À faire | Accord du créateur obligatoire (FDR:267) | G |
| 85 | Autres continents (serveurs par continent) | FDR:268 ; QO:19 | Décision requise | `src/shared/data/ContinentData.lua` : un seul continent. QO:19 en attente | G |
| 86 | PNJ de discussion et quêtes secondaires se déplacent (25 m, 40 max, pause 3-8 s) | FDR:132-136 | Partiel | `src/shared/data/NpcMarcheData.lua:146-151` (portée 10 m habitants, 4 m donneurs et marchands ; pauses 2,5-7 s). `NpcMarcheData.lua:187` : `maxAnimated = 24` (FDR:136 demande 40) | M |
| 87 | Rotation des quêtes secondaires (5 à 20 min, ±5 niveaux) | FDR:141-143 | À faire | Aucune rotation dans `src/shared/logic/SideQuests.lua` ni `src/server/services/NpcService.lua` | M |
| 88 | Au moins 3 fois plus de PNJ (762 aujourd'hui) | FDR:137-139 | Partiel | 762 PNJ (J:131) ; `src/shared/logic/NpcComposer.lua` (762 combinaisons, J:146). Objectif de 2 286 non atteint | M |
| 89 | Taux de critique à 12 % | FDR:276 | Fait | `src/shared/data/CombatConfig.lua:14-15` (`criticalChance = 0.12`, `criticalMultiplier = 1.5`). À valider | P |
| 90 | Table d'auto-attaque par arme (12 catégories) | FDR:155 | Fait | `src/shared/data/CombatConfig.lua` (`autoAttack`), lu par `CombatActionService.lua:366`. Non testé en jeu | P |
| 91 | Butin sur les monstres ordinaires | FDR:273 ; QO:11 | Décision requise (contradiction) | `src/shared/data/Bestiary.lua:39, 55, 71, 87, 103, 119` : matériaux sur les espèces normales, alors que QO:11 prévoit « sans loot d'objets » | P |

**Bilan du tableau 1** : Fait 9 · Partiel 43 · À faire 30 · Non vérifié 4 · Décision requise 3 · Hors code 1 · À vérifier 1 (total 91).

## Tableau 2 : questions ouvertes (`docs/questions_ouvertes.md`)

Le chiffre après `Q` est le numéro de question (colonne #) ; la source donne la ligne du fichier. Les questions déjà tranchées (lignes 9, 20 à 28, 35 et 41) sont appliquées dans le code, sauf indication. Seules les questions non tranchées sont listées.

| # | Question | Source (fichier:ligne) | État | Preuve (src / tests) | Taille |
|---|---|---|---|---|---|
| Q1 | Outil SFX/VFX de la forge (VFX Editor ?) | QO:5 | Décision requise | Hors code | P |
| Q2 | Installation manuelle d'Effect Designer Suite | QO:6 | Décision requise | Hors code | P |
| Q3 | Serveur MCP Studio incompatible | QO:7 | Incohérent | QO:35 (résolue le 2026-12-09) et J:46 (connexion OK). Mettre QO:7 à jour | P |
| Q4 | Dépôt `Documents\RobloxForge`, `git init` | QO:8 | Décision requise | Aucun commit (`git log` vide) | P |
| Q6 | Noms propres du monde | QO:12 | Décision requise | Validation du créateur | P |
| Q7 | Découpage des 5 continents (niveaux 200/400/600/800) | QO:19 | Décision requise | `ContinentData.lua` : un continent | G |
| Q8 | Relais de caravane et montures ×4 | QO:10 | Décision requise | Conflit avec FDR:55 (voyage gratuit) | M |
| Q9 | Monstres normaux : XP et argent, sans loot | QO:11 | Décision requise (contradiction) | `Bestiary.lua:39` etc. (voir 91) | P |
| Q13 | Phase « Combat, animations et VFX » dans le plan | QO:16 | Décision requise | Document reçu (J:179) | P |
| Q14 | Effets de gameplay des finishers | QO:17 | Décision requise | Chiffres à définir dans l'équilibrage | M |
| Q15 | Publication des animations | QO:18 | À confirmer | Animations jouées par le code (QO:18) | P |
| Q19 | PvP et guildes | QO:29 | Décision requise | Voir 74, 76 | M |
| Q20 | Avantage du build spécialisé au-delà du niveau 300 | QO:30 | Décision requise | Simulation : ×9,69 au niveau 500 (J:24) | M |
| Q21 | VIP mensuel (abonnement Roblox) | QO:31 | Décision requise | Voir 83 | P |
| Q22 | Maîtrise et spécialisation d'arme (1 à 100) | QO:32 | Décision requise | Simulé, à valider | M |
| Q23 | Niveaux au-delà de 100 (« éveil ») | QO:33 | Décision requise | Avant la phase 6 | M |
| Q24 | Maîtrise des armures | QO:34 | Décision requise | Armures absentes côté serveur (PS:178) | M |
| Q26 | Droits des outils IA de génération | QO:36 | À vérifier | Conditions Roblox à lire | P |
| Q27 | Compétences actives et passives des 63 classes | QO:37 | Décision requise | Nombres fixés, contenu à définir | G |
| Q28 | Prix des livres rares, épiques, légendaires | QO:38 | Décision requise | Aucun plancher | P |
| Q29 | Noms provisoires des classes | QO:39 | Décision requise | Relire `docs/classes.md` | P |
| Q30 | Style visuel de la zone de départ | QO:40 | Décision requise | Proposition en attente | P |
| Q32 | Effets des classes de commerce | QO:42 | Décision requise | À chiffrer en phase 8 | M |
| Q33 | Animations jouées par le code (sans assets) | QO:43 | À confirmer | `src/client/controllers/combat/AnimPlayer.lua` | P |
| Q34 | Séparer corde, chaîne et levier dans Blender | QO:44 | Décision requise (accord d'envoi d'assets) | Pièces fusionnées (QO:44) | M |
| Q35 | Textures et sons dédiés des effets | QO:45 | Décision requise | Non produits (QO:45) | M |
| Q36 | 312 armes ou 324 | QO:46 | À confirmer | `WeaponCatalog.lua` : 324 (312 + 12) | P |
| Q37 | Vidéos de référence non reçues | QO:47 | Décision requise | Déposer dans `docs/animations/videos/` | P |
| Q38 | Assets refusés par la modération | QO:48 | À vérifier | Voir 59 | P |
| Q39 | Disposition tactile non vérifiée | QO:49 | À tester | Voir 41 | M |
| Q40 | AnimationController pour les monstres | QO:50 | Décision requise | Aucun Humanoid aujourd'hui | P |
| Q41 | Seuil de niveau des attaques personnalisées (100 ?) | QO:51 | Décision requise | 30 espèces sur 54 concernées | M |
| Q42 | Résistance aux contrôles des boss | QO:52 | Décision requise | Règle proposée | M |
| Q43 | Effets de contrôle et valeurs | QO:53 | Décision requise | Valeurs de départ proposées | M |
| Q44 | Morphotypes supplémentaires | QO:54 | Décision requise | Cas limites à confirmer | P |
| Q45 | Monstres à remodéliser (membres) | QO:55 | Décision requise (accord d'envoi d'assets) | Maillages groupés à découper | M |

Questions tranchées et appliquées : plafond de 60 % (QO:21), 10 points de départ (QO:41), taxes 12 % et 2,5 % (QO:26 ; à vérifier dans `MarketData`), livres de classe, barème de rareté, échec de forge (validés). Le taux de critique à 12 % (FDR:276) est en code (`CombatConfig.lua:14`).

## Les 15 chantiers prioritaires sans décision du créateur

1. Achat de classe impossible sur mobile (item 31, `ClassesPage.lua:126`). Bug bloquant.
2. Boss à 14 fois les PV d'une espèce normale au lieu de 1,5 fois (item 13, `Bestiary.lua:133`). Équilibrage prioritaire.
3. Réapparition des monstres à 6 s (item 12, `WorldData.lua:18`). Valeur à augmenter.
4. Dash absent du dépôt et cooldown incohérent (items 2, 37).
5. Recopier les scripts Studio dans `src/`, puis premier commit (items 37, 39). Préalable à tout agent.
6. Test tactile complet : joystick, bouton d'attaque, touche I (items 8, 9, 41).
7. Premier trajet gratuit et prix du voyage selon le poids de stockage (items 19, 20).
8. Banque propre à chaque ville (item 21). Absente.
9. Courbe des points de stats : gain de 0,35 % trop faible, pas de dégressivité après 20 points (item 15).
10. Vérifier en jeu l'ouverture des marchands, du bibliothécaire et du marché (items 29, 30, 33, 35).
11. Animations d'ouverture des pages, carte du monde, habillage parchemin (items 46 à 50). Étape 3 de la feuille.
12. Sauvegarde réelle avec ProfileStore (item 44), test d'arrêt brutal (item 81).
13. Journal de quêtes, tutoriel, quêtes rares et coffres (items 65, 66, 70, 71).
14. Rotation des quêtes secondaires et 3 fois plus de PNJ (items 87, 88).
15. Erreur `ContentId 203785492` et `npc_mesh_missing` (item 58, PS:70).

## Décisions que seul le créateur peut prendre

- Guildes, PvP et chat : QO:29 (items 74, 76 ; Q19).
- Monétisation et abonnement VIP : QO:31 (item 83, Q21).
- Découpage en 5 continents : QO:19 (item 85, Q7).
- Butin sur les monstres ordinaires : QO:11 et FDR:273 (item 91, Q9).
- Relais de caravane et montures : QO:10 (Q8), en conflit avec FDR:55.
- Dépôt et premier commit : QO:8 (Q4, item 39).
- Outils SFX/VFX et Effect Designer : QO:5 et QO:6 (Q1, Q2).
- Noms, classes, zone de départ : QO:12, QO:39, QO:40 (Q6, Q29, Q30).
- Maîtrise, éveil, armures, compétences de classe : QO:32, QO:33, QO:34, QO:37 (Q22 à Q24, Q27).
- Autorisations d'envoi d'assets sur le compte : QO:44, QO:45, QO:55 (Q34, Q35, Q45).
- Mesures de combat : QO:50 à QO:55 (Q40 à Q45).
- Questions de FDR:272-276 : butin, nombre de compétences par rareté, chiffres du marché et du voyage, critique à 12 %.

## Contradictions entre documents

- **Échelle** : J:10 parle de 30 000 studs de rayon. QO:9 et J:101 retiennent 60 km de rayon (120 km de diamètre), soit 60 000 studs à 1 stud = 1 m.
- **Butin** : QO:11 et FDR:273 disent « sans loot d'objets » sur les monstres normaux. `Bestiary.lua` leur donne des matériaux (chance 0,05 à 0,12). Contradiction avec la bible §3.8 (signalée dans FDR:273).
- **Boss** : FDR:128 demande 1,5 fois les PV d'une espèce normale. `Bestiary.lua:133` met 14. Le document et le code divergent.
- **Dash** : FDR:39 donne un cooldown de 0,7 s. J:186 indique que le script règle 1,2 s.
- **Voyage** : FDR:55 demande un premier trajet gratuit. QO:10 le laisse en attente. `NpcData.lua:415` le rend payant.
- **Serveur MCP** : QO:7 le dit incompatible et en attente. QO:35 et J:46 le disent résolu.
- **Numérotation des questions** : les numéros 10 à 13 apparaissent deux fois dans `questions_ouvertes.md` (lignes 13-16 et 20-23). Les renvois par numéro sont ambigus ; ce fichier utilise les lignes.
- **Fonction citée** : FDR:156 cite `WorldService.onAttack`, qui n'existe pas dans `src/`.
- **Dépôt** : FDR:8 indique la branche `phase-0/setup` avec « rien n'est commité ». Le dépôt n'a aucun commit, alors que FDR:201 demande un premier commit.
- **Tests** : le nombre de tests varie d'un journal à l'autre (384, 402, 425). Aucun n'a été relancé pour cet audit.
- **Monstres** : FDR:46 parle de 66 espèces. QO:54 et J:124 parlent de 54 espèces. Les 66 sont 54 espèces de zone plus 12 boss : pas de contradiction réelle, mais le terme est ambigu.

## Les 5 plus gros manques

1. **Social et multijoueur** (étape 8) : aucun Party, guilde, échange entre joueurs, chat de proximité ni classement (items 72 à 77).
2. **Monétisation et statistiques** (étape 10) : ni `AnalyticsService` ni achat (`GamePass`, `DeveloperProduct`) dans le code (items 82, 83).
3. **Boucle de quêtes et de découverte** (étape 7) : pas de journal de quêtes, de tutoriel, de quêtes rares, de coffres ni de lieux secrets (items 65, 66, 70, 71).
4. **Économie de voyage** : banque par ville absente, voyage non lié au poids du stockage, premier trajet payant (items 19 à 21).
5. **Interfaces premium** (étape 3) : aucune animation d'ouverture (`PageManager.lua` sans tween), carte du monde absente, 9-slice absent (items 46 à 50).
