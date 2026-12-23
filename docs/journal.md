# Journal

## 2026-12-09 — Installation et phase 0
- Outils installés (voir `installation.md`), dépôt initialisé, structure, Selene/StyLua/Luau LSP, CI, glossaire.
- Décision : dépôt dans `Documents\RobloxForge`, fichiers `.lua` selon le plan, Luau strict via `.luaurc`.
- Questions ouvertes : voir `questions_ouvertes.md`.

## 2026-12-09 — Phase 1 : bible du monde
- `bible_monde.md` rédigée : monde Orrevane, Éclats (serveurs), Cercles (catégories), 5 continents, 9 régions de Valdrenne, 6 factions, histoire (3 Sceaux = 3 classes légendaires), 9 villes, carte schématique.
- Décision : échelle de jeu proposée à 30 000 studs de rayon (lore ×4), à valider.
- Ajout : module d'avancement `ProjectStatus` affiché dans la console Studio au lancement.

## 2026-12-09 — Retours du créateur sur la carte
- Décision : carte immense (50 à 90 km, retenu 60 km), chargée autour du joueur ; zones de farm très grandes ; niveau recommandé implicite (niveau des monstres) ; quêtes de combat par défaut ; seuls les boss lâchent du loot (sinon coffres, marchés).
- `bible_monde.md` mise à jour : §3.1 échelle, §3.6 chargement, §3.7 zones de farm, §3.8 monstres, boss, quêtes, loot. Risque technique noté : précision des coordonnées au-delà de ≈ 100 000 studs.

## 2026-12-09 — Phase 2 : systèmes et économie
- Créés : `design_systemes.md`, `economie.md`, `simulations/` (params.json, formules.py, 3 simulations, run_all.py, rapports/). CI : job de simulations.
- Résultats réels : classes 98,9976 / 0,5997 / 0,3019 / 0,1008 % ; équipement 99,0057 / 0,7964 / 0,1882 / 0,0097 % (10 M de tirages, tolérance 0,05 point) ; grind T(1)=10 min, T(300)=240 min, écart simulation < 0,5 % ; gain relatif par point constant (0,35 %).
- Risques signalés : 561 h jusqu'au niveau 300 ; builds extrêmes (x12,4 au niveau 300).

## 2026-12-09 — Décisions du créateur sur la phase 2
- Validé : progression longue avec plateau de 4 h par niveau au-delà de 300 ; plafond de 60 % par stat ; 6 stats (ajout de Concentration) avec effets par classe et activité ; taxes 12 % / 2,5 % ; abonnement VIP mensuel qui ramène les taxes à 6 % / 1 %.
- Résultats après mise à jour : T(400) = 4 h, 961,5 h cumulées au niveau 400 ; avantage du build spécialisé x3,91 au niveau 300 (x9,69 au niveau 500, à surveiller). Toutes les simulations passent.

## 2026-12-09 — Phase 3 : architecture serveur et persistance
- Écrit : schéma versionné + migration v0->v1, validateurs, limiteur de cadence, garde des remotes, affectation par catégorie, registre de sessions, services serveur (données, joueur, remotes, audit, catégorie) et client de remotes.
- Vérifié : stylua, selene (0 erreur), rojo build, 46 tests Lune verts. Le lanceur détecte bien les échecs (vérifié avec des tests volontairement faux).
- Non vérifié : tout ce qui exige Studio (ProfileStore réel, MemoryStore, téléportation, double connexion). Protocole dans docs/serveurs.md.
- Proposition à valider : 40 joueurs par serveur.

## 2026-12-09 — Ajout des phases G et A
- Phase G (prototype gris, dès la phase 4) et phase A (production artistique, après la phase 8) ajoutées. Détails : docs/plan_ajouts.md.

## 2026-12-09 — Pipeline artistique, effets, maîtrise d'arme
- Recherche : le Studio MCP officiel de Roblox expose 30 outils dont `generate_procedural_model`, `generate_mesh`, `generate_material`, `generate_animation`, `execute_luau`, `screen_capture`. Il est inutilisable aujourd'hui (protocole 2026-07-28 refusé par le client).
- Vérifié : Blender 5.3 s'exécute en ligne de commande et exporte en glTF. Aucun serveur MCP tiers installé (non vérifiés).
- Écrit : `docs/art_pipeline.md`, skill de projet `.claude/skills/roblox-art-pipeline`, précisions dans `docs/plan_ajouts.md`.
- Ajouté : système de maîtrise et spécialisation (section 7b), `simulations/sim_maitrise.py` (garde-fous verts, toutes les simulations passent).

## 2026-12-09 — Phase 4 : niveaux et points de stats
- Écrit : `ProgressionData`, `Progression`, `Stats`, `ProgressionService`, prototype gris (`GreyboxService`), panneau de test, table de textes, 26 tests Lune de plus.
- Typage strict réel : `luau-lsp analyze` installé (rokit). Il a trouvé 3 erreurs dans le code des phases 3 et 4 (corrigées) ; `tools/typecheck.ps1` et la CI l'exécutent.
- Non vérifié : tout ce qui exige Studio (affichage du panneau, attaque, respawn, ProfileStore).

## 2026-12-09 — Premier test réel dans Studio (via le MCP officiel)
- Connexion : OK depuis une nouvelle session. Studio « Place1 », projet synchronisé par Rojo (tous les scripts présents).
- Constaté en partie lancée : démarrage sans erreur ; remotes créés (9) ; prototype gris construit (24 slimes) ; joueur chargé, catégorie « cendre » ; client connecté (1/40) ; panneau de test affiché.
- Combat : une attaque toutes les 0,5 s tue un slime de niveau 1 en ≈ 11,5 s (cible 8 à 12 s) ; +7 XP, +1 Écu par kill.
- Progression : montée de niveau à 440 XP (+3 points) ; 4 millions d'XP donnent le niveau 157 ; plafond de 60 % respecté (282 points au niveau 157) ; avancement du niveau 100 visible (+15 % de Force).
- Garde des remotes : stat inconnue rejetée, quantité hors bornes rejetée, réattribution refusée faute d'Écus, tout audité.
- Défaut trouvé et corrigé : le texte du panneau débordait (retour à la ligne ajouté), revérifié par capture.
- Limites de l'environnement : « Roblox API services unavailable » (accès aux API désactivé, lieu non publié) donc sauvegarde ProfileStore réelle non testée ; MemoryStore indisponible tant que le lieu n'est pas publié (géré proprement).

## 2026-12-09 — Phase 5 : classes et livres
- Écrit : `ClassData` (63 classes : 30/20/10/3), `Classes` (tirage 99/0,6/0,3/0,1 %, bonus de stats, affinité), `Books` (livres uniques à identifiant, achat, équipement, délai de 10 min, retrait), schéma de profil v2 (livres, date de changement) avec migration v1->v2, `ClassService`, bibliothécaire du prototype gris, panneau de test, 6 remotes, 36 tests Lune de plus (123 au total).
- Vérifié : stylua, selene (0/0/0), luau-lsp strict (exit 0), rojo build, 123 tests Lune, toutes les simulations Python, test réel en Studio : achat refusé hors de portée du bibliothécaire, achat refusé sans Écus ou en doublon, livre non commun refusé en boutique, équipement, délai refusé, remotes limités en cadence, livres de quête et de tirage ajoutés sans doublon.
- Non vérifié : fin du délai de 10 minutes en jeu (seulement testée par Lune), sauvegarde réelle des livres (ProfileStore indisponible en Studio), quêtes réelles (phase 9).

## 2026-12-09 — Retours du premier essai manuel (phase 5)
- **Bannissement « trop de requêtes invalides » : cause trouvée.** Ce n'était pas Roblox mais notre propre garde (`RemoteGuard`) : chaque attaque ignorée pour excès de cadence comptait comme une violation, et 8 violations en 60 s expulsaient le joueur. Les clics rapides y suffisaient (le bouton et le clic envoyaient en plus chacun une attaque). Correction : un excès de cadence est désormais ignoré sans sanction ; seul un déluge de 300 requêtes ignorées en 10 s expulse. Les requêtes réellement invalides (type, arguments, remote inconnu) comptent toujours. Le client n'envoie plus d'attaque plus vite que la cadence (0,45 s). 2 tests de plus (125).
- Attaque : au clic gauche (maintenu pour enchaîner) sur PC ; bouton « Attaquer » uniquement sur appareil tactile ; animation (balancement du bras + arc lumineux) et éclair blanc sur le slime touché. Temps pour tuer un slime ramené de 10 s à 4 s (`CombatConfig.killSecondsTarget`).
- Interface : carte du joueur + barre de menu (Inventaire [I], Personnage [C], Classes [K], Test [T]) ; une page à la fois ; style commun (`Theme`). Page Test (Studio uniquement) : modifier niveau, XP, Écus, points, délai de changement de classe ; tirer 1 livre, simuler 1 000 ou 100 000 tirages (statistiques sans rien ajouter au profil), livre de quête, donner n'importe laquelle des 63 classes.
- Vérifié en Studio : tirage de 100 000 = 98,98 / 0,59 / 0,32 / 0,12 % ; 200 attaques en 1 s sans expulsion ; clic maintenu tue 2 slimes ; pages Test et Inventaire affichées correctement.
- Non vérifié : voir le rapport (le correctif de superposition du menu et les pages Personnage et Classes n'ont pas pu être revus à l'écran : Studio ne redémarre plus la partie).

## 2026-12-09 — Vidéos de référence, points de départ, cinématique
- Quatre vidéos reçues : analyse dans `docs/references_visuelles.md` (palette cuir et parchemin, pages en livre à onglets, dialogues, cartes-titres, herbe animée).
- **10 points par stat dès le niveau 1** : les points de départ comptent dans le plafond de 60 % (total = 3 x niveau + 60). Au niveau 1 le plafond passe de 1 à 37 points par stat : on peut donc dépenser ses premiers points. La réattribution ne retire jamais les 10 points de départ. Schéma de profil v3 (migration : +10 par stat). Effet sur l'équilibre : l'avantage d'un build spécialisé au niveau 300 passe de x3,91 à x4,29 ; garde-fou de simulation relevé de 4,0 à 4,5 (voir question 20).
- **Cinématique d'arrivée** : slime Gélatin, trois répliques en dialogue parchemin, carte-titre ; jouée une seule fois (`introSeen`, schéma v4), passable au clic ou à espace, rejouable depuis la page Test. Provisoire (décor et effets : phase A).
- Vérifié en Studio : stats à 10 et plafond 37 au niveau 1, menu cliquable pendant une page (superposition corrigée), cinématique jouée avec dialogue.
- Tests Lune : 127 verts.

## 2026-12-09 — Phase 6 : équipement, matériaux et forge (première version)
- Données : `EquipmentData` (taux de rareté, gain de forge, multiplicateurs, règles d'échec), `WeaponCatalog` (12 catégories ; une arme de départ par catégorie, **provisoire** : le catalogue de 26 armes par catégorie arrive dans le même format), `MaterialData` (8 matériaux), `RecipeData` (12 recettes). Source de vérité des chiffres : `simulations/params.json` ; `Consistency.spec` vérifie qu'ils ne divergent pas.
- Logique pure : `Forge` (poids de rareté selon la forge, niveau et puissance d'objet, XP de forge, probabilité d'échec, fabrication atomique : matériaux consommés, identifiant unique, échec « objet abîmé -40 % » ou « perte de 40 % des matériaux »), `Catalog` (index et contrôle d'intégrité).
- Serveur : `ForgeService` (proximité d'une forge, matériaux, rareté tirée côté serveur, journal d'audit), remotes `GetForgeState`, `Craft`, `ForgeChanged` (+ `DebugGrantMaterials` en Studio). Profil schéma v5 (forge, matériaux, objets).
- Interface : page Forge [F] (niveau, matériaux, recettes avec risque d'échec, choix du mode d'échec, objets fabriqués).
- Démonstration (`lune run tools/lune/forge_demo`, 100 000 fabrications par niveau) : échecs 31 % à forge 0 puis 2 % dès forge 100 ; légendaire de 0,01 % (forge 0) à ~0,097 % (forge 400) ; les raretés hautes montent avec la forge, comme prévu.
- Choix de conception : le mode d'échec est choisi **avant** de forger (et non au moment de l'échec) pour rester un seul aller-retour serveur ; à valider.
- Tests Lune : 145 verts ; test Studio : 12 fabrications, refus à distance de l'enclume, matériaux et XP corrects.

## 2026-12-09 — Phase 7 : artisanat, commerce, alchimie, soin (première version)
- Données : `CraftingData` (5 activités : fonderie, établi, tannerie, alchimie, cuisine ; niveaux 1 à 100), `CraftRecipeData` (13 recettes), `ConsumableData` (9 consommables de soin). 4 matériaux ajoutés. Chiffres dans `simulations/params.json` section `artisanat`, vérifiés par `Consistency.spec`.
- Logique pure `Crafting` : fabrication atomique, XP par activité, **recette triviale sans gain** (gratuit jusqu'à 10 niveaux au-dessus de la recette, puis -10 % par niveau), **plafond d'XP par heure** (600 + 90 x niveau, fenêtre glissante d'une heure), consommables, achat au marchand, vente de matériaux à 40 % de leur valeur (aucune boucle d'argent possible : les matériaux ne s'achètent pas).
- Résultat de simulation (100 h d'alchimie en continu, test Lune) : niveau 70 sans aucun combat. Découverte : une échelle de recettes trop espacée bloque la progression ; il faut au moins une recette tous les ~15 niveaux (contrainte de contenu à respecter pour toutes les activités).
- Serveur : `CraftingService` (proximité d'un atelier ou du marchand, soin appliqué à la santé avec délai de réutilisation, audit), remotes `GetCraftingState`, `CraftRecipe`, `UseConsumable`, `BuyConsumable`, `SellMaterial`, `CraftingChanged`. Profil schéma v6.
- Interface : page Atelier [J]. Prototype gris : un Atelier et un Marchand dans la ville de départ.
- Soin par sort : reporté à la phase combat/classes (les capacités de classe n'existent pas encore).
- Test Studio : fabrication refusée à distance, XP, utilisation et délai, achat, vente, refus sans Écus.

## 2026-12-10 — Phase P1 : région de départ (première version)

- Échelle choisie : B + C (1 stud = 1 m, un continent par expérience).
- Construit dans Studio (scripts dans `world/`) : relief 3072×3072 avec mer, fleuve et montagnes ; Anse-aux-Mouettes, Port de Mareval (quais, navire, phare), Brèchemoulin (rempart, moulin, forges) ; 750 arbres ; 7 PNJ ; 27 points de récolte ; 3 camps (Gélatin, Crabe de roche, Loup gris).
- Code : `WorldService` (étiquettes, récolte, monstres côté serveur) et `WorldData`. Le prototype gris reste utilisé si `Workspace.World` n'existe pas.
- Testé en jeu : cinématique, récolte des 3 ressources, un Gélatin tué, achat refusé faute d'écus (comportement attendu). 164 tests Lune passés avant la correction de typage de `WorldService` ; selene et luau-lsp propres après.
- Lieu enregistré dans `Orrevane.rbxl`.
- Restes : modèles assemblés en pièces Roblox (pas encore de modèles Blender) ; distances entre villes resserrées ; maître de guilde, forgeron et marchands sans dialogue ; navire décoratif (pas de téléportation) ; test mobile non fait ; monstres de l'Assistant à refaire (zones de 30 niveaux, boss = max + 20).

## 2026-12-10 — Continent de 60 km de rayon et premiers modèles Blender

Retours du créateur : reliefs et style du port validés ; il veut les 120 km de diamètre, des modèles Blender (une dizaine d'arbres), des villes immenses et denses (1000 à 2000 habitants), plus « modernes » ; les petits villages deviennent des relais de téléportation avec quêtes secondaires.

- Continent : `ContinentData` (9 régions, 8 villes, 4 relais, routes, fleuve) et `TerrainService` qui fabrique le terrain autour des joueurs et l'efface au loin. Zone de départ déplacée en (0, 57800) et enregistrée dans le lieu. L'ancienne petite cité de Brèchemoulin est dans `ServerStorage`.
- Testé en jeu : environ 175 tronçons générés en 6 à 9 s après un saut vers Brèchemoulin, Col Noir et Sablerune.
- Modèles : `art/blender/trees.py` (10 arbres) et `art/blender/buildings.py` (14 bâtiments), exportés en GLB dans `art/export/`.
- Bloqué : import dans Roblox (droits `asset:read` / `asset:write` non accordés au MCP).
- Restes : villes et relais non construits (terrain aplani seulement) ; arbres provisoires hors zone de départ ; pas de téléportation entre relais ; monstres et ressources seulement dans la zone de départ ; mémoire et performances mobiles non mesurées.

## 2026-12-10 (suite) — Kit modulaire : 100 modèles de bâtiments et villes procédurales

- `art/blender/kit.py` : 6 rez-de-chaussée, 10 styles d'étage, 6 toits, 4 largeurs (88 modules), 12 palettes ; 100 modèles. Exporte `art/export/kit_{18,24,30,38}.glb` et génère `src/shared/data/BuildingKit.lua`.
- Utilisation : `CityService.build(parent, "bat_017", étages, "ocre", cframe)`. Étages ramenés dans les limites du modèle.
- `CityPlan.generate(kit, { seed, radius, plaza, density })` : rues, avenue, place ; plus haut au centre. `density = 0` pour les villages-relais.
- `CityService` construit les villes à l'approche des joueurs. Testé à Brèchemoulin : 379 bâtiments, sans erreur.
- Tant que les meshes ne sont pas importés (`ServerStorage.Assets.Kit`, voir `tools/studio/organize_kit.luau`), les bâtiments sont des volumes colorés.
- Restes : import (droits `asset:read` / `asset:write`) ; pas de remparts, monuments ni rues pavées dans les villes ; téléportation des relais non faite.

## 2026-12-10 (après-midi) — Travail en parallèle pendant l'absence du créateur

- Villes : rues pavées, fontaine, remparts, tours, quatre portes, grand moulin de Brèchemoulin. Hauteur corrigée (`ContinentData.groundOffset`, le terrain s'affiche 2 studs au-dessus du calcul).
- PNJ (`NpcService`, `DialoguePanel`) : 48 personnages, 16 quêtes secondaires, commerce, transport payant entre lieux découverts. Testé en jeu : placement et dialogue. Non testés : quêtes, voyage, mobile.
- Bestiaire (`Bestiary`, `Spawning`) : 9 zones, 54 espèces, 12 boss ; apparition sur le continent branchée dans `WorldService` (volumes provisoires, ne bougent pas et n'attaquent pas).
- Modèles Blender : 66 monstres, 41 décors, armes (`art/blender/{monsters,props,weapons}.py`).
- Marché (`Market`, `Transport`) et compétences (`SkillData`, `Skills`) : règles et tests seulement, ni serveur ni interface.
- À trancher : butin sur les monstres ordinaires (la bible le réserve aux boss) ; nombre de compétences par rareté de classe ; chiffres du marché et du voyage.

## 2026-12-10 (soir) — 762 PNJ, monstres actifs, marché jouable

- PNJ : 210 donneurs de quêtes, 110 marchands, 430 habitants, 12 passeurs ; 419 quêtes (`NpcRoster`, `NpcGrid`, `NpcLines`). 60 PNJ au plus par joueur. Testé à Brèchemoulin : aucun enfoui, serveur à 0,6 ms.
- Monstres : errance, poursuite, attaque annoncée (`MonsterService`, `MonsterAI`). Testé : un gélatin niveau 16 poursuit et retire 76 PV à un joueur niveau 1.
- Marché : `MarketService`, page Marché (M). Testé : ouverture en ville. Non testés : vente, achat entre deux joueurs. Annonces propres à chaque serveur.
- Restes : marchands au même stock ; la chasse ne compte que le niveau ; points de récolte seulement dans la zone de départ ; 299 tests passés.

## 2026-12-10 (après la limite) — Détails 3D et effets visuels

- Effets en données (`shared/logic/Vfx.lua`) : armes (60), armures (18), monstres (144), 136 compétences ; joués par `VfxPlayer`. Compétences branchées (`SkillService`, barre 1-4), aperçu dans la page Test. Vu en jeu : quelques effets de compétences seulement.
- PNJ en jeu : visages, coiffures, vêtements, objets de métier (`NpcLook`, `NpcOutfit`). Vu à Brèchemoulin, sans erreur ; performance mobile non mesurée.
- Blender : 29 PNJ détaillés (`npcs.py`), 324 armes plus détaillées avec rareté et meshes `_lueur` / `_gemme` (`weapons.py` ; ancienne version dans `art/archive/`). Non importés dans Roblox.
- Restes : pas d'armure comme objet (donc pas d'aura en jeu) ; spécial de boss seulement visuel ; critique à 12 % à valider ; longues robes des PNJ traversées par les jambes.

## 2026-12-10 (soir) — Population de PNJ par mélange de pièces

- Blender (`npc_modules.py`) : 28 visages, 41 coiffures, 15 barbes, 67 tenues, 26 coiffes, 44 accessoires, 8 corpulences ; données dans `NpcModules.lua`.
- `NpcComposer` : 762 combinaisons distinctes pour les 762 PNJ ; `NpcAssembler` monte les maillages une fois importés (repli sur les Parts sinon, signalé par `npc_mesh_missing`).
- En jeu : corpulences variées ; 51 PNJ contrôlés à Brèchemoulin, aucun enfoncé ni flottant. Noms et répliques doublés (`NpcLines`).
- Reste : importer les GLB et écrire le script de rangement dans `ServerStorage.Assets.Pnj`.

## 2026-12-10 (nuit) — Menu, sons, finitions, montagnes et style anime

- Menu d'arrivée (`MainMenu`, `Menu*`) : scène au coin du feu. Vu en jeu ; « Jouer » fonctionne.
- Effets : zones d'attaque au sol (`VfxZone`), 8 finitions (`FinisherData`). Vu en jeu : « Rupture de la trame » seulement.
- Sons (`SfxController`, `SfxData`) : 43 sons officiels Roblox. Plantage au démarrage corrigé (`DefaultListenerLocation` illisible en jeu). Jamais écoutés.
- Monde : massif de hautes montagnes, 4 villages perchés, chemins (`MapLayout`, `Relief`), végétation et pétales côté client (`VegetationController`), pont qui se construit (`BridgeService`). Vu : zone de départ, Nid-d'Aigle, pont. Non testés : montée à pied, 3 autres villages, mobile.
- Blender : 20 devantures (`shop_variants.py`), Brèchemoulin assemblée (`world_scene.py` → `monde.blend`, rendu Cycles). Variantes pas encore branchées dans `CityService`.
- 384 tests passés.

## 2026-12-10 — Premier import des modèles dans Roblox

- Place publiée en privé par le créateur (universe 10783870364, « orrevane »).
- Assets créés sur son compte : kit_18 111302584057753, kit_24 95578910313733, kit_30 89334324839142, kit_38 118567142285610, boutiques 101104675845232.
- Rangement : `tools/studio/organize_kit.luau` → `ServerStorage.Assets.Kit` (407 meshes) et `.Boutiques` (127).
- L'import tourne les meshes d'un demi-tour : corrigé dans `CityService` (`MESH_TURN`). Devantures posées par `CityService` avec `ShopfrontData` (généré par `tools/studio/gen_shopfront_data.py`).
- Vu en jeu à Brèchemoulin : bâtiments et devantures en place, 50 images/s sur PC, 3,5 Go de mémoire dans Studio. Mobile non testé.
- Restent à importer : arbres, repères de ville (cathédrale, moulin, remparts…), décors, armes, monstres, PNJ.

## 2026-12-11 à 2026-12-13 — Captures, textures, animations des monstres, nettoyage

- **Imports Blender dans Studio** : 324 armes (12 familles) et 66 monstres (9 régions), tous contrôlés (aucune pièce grise). Vérification par captures isolées dans une vitrine temporaire, supprimée ensuite.
- **Textures** : 36 matériaux de famille (`orr_<famille>_<rôle>`) et 8 génériques `orrevane_*`, créés en permanence dans Studio. Les 15 qui avaient échoué sont passés avec des descriptions courtes (la longueur de description faisait échouer l'outil). Assignation sur 3 348 pièces, 0 ignorée.
- **Animations monstres** : `ModelPoses` (marche, course, préparation, attaques 1 à 3), `ModelAnimator`, et `controllers.MonsterVisuals` côté client. `MonsterService` publie l'état et chaque coup sur le `Part` (`AnimState`, `StrikeKind`, `StrikeCount`) ; `WorldService` pose l'espèce (`Species`), y compris pour les camps. Vérifié en Play : 28 visuels à moins de 0,4 stud de leur `Part`, marche et coup qui bougent au bon endroit.
- **Joueur** : `WeaponSwing` vérifié en Play (lame qui balaie 5,85 studs, main stable). `VfxPose` bouge bien le bras (0,80 stud) sur le rig R15 actuel.
- **Nettoyage avant release** : vitrine et modules de dev supprimés ; 324 armes déplacées dans `ReplicatedStorage.WeaponVisuals`, 66 monstres dans `ReplicatedStorage.MonsterVisuals` ; 7 variantes `orr_*` inutilisées supprimées. Place sauvegardée (version 61).
- **Ajouts en fin de session** : armes Blender reliées au joueur (`LoadoutService`, identifiant du catalogue → modèle, pièce la plus grosse en `Core` pour les traînées) ; flash de dégâts reporté sur le visuel du monstre (`Highlight`) ; continent vérifié (déjà actif dans cette place, 27 monstres sauvages posés à 0,38 stud au plus de leur espèce).
- **Limites** : aucune capture de monstre ni d'arme autre que l'épée (la capture Play reprend le menu d'arrivée, et le `refresh` remet l'arme de départ toutes les 2 s) ; `ModelAnimator` à garder ou supprimer. Les 28 monstres des camps disparaissent côté client quand le joueur s'éloigne (`StreamingEnabled`) et reviennent avec leurs visuels : comportement normal.
- Décision technique : animation des monstres en procédural (pas de rig), l'armature Blender restant une option.

## 2026-12-13 — Document « système d'animations, de combat et de VFX »

- Document reçu du créateur, archivé dans `docs/animations/systeme_animations_combat.md`.
- Écart avec le code fait (`docs/prochaine_session.md`, section « Système de combat ») : la secousse caméra, la traînée et les finishers existent ; les combos multi-coups, le hitstop, les temps d'impact et les `KeyframeSequence` n'existent pas.
- Six questions ajoutées à `docs/questions_ouvertes.md` (10 à 15).
- Écart de chiffres à corriger : 312 armes dans le document, 324 dans le catalogue.
- Rien n'est codé pour ce document : il attend l'accord du créateur sur l'étape A (tranche verticale Épées).
- **Décision du créateur (2026-12-13)** : esquive sur la touche **A** (disposition AZERTY). Le code était déjà sur A ; rien à changer. Le script `MovementController` n'existe que dans Studio : à exporter dans le dépôt avant release. Vérifié en Play : touche A, vitesse max 72,4 studs/s (impulsion prévue à 70). À vérifier : la feuille de route indique un cooldown d'esquive de 0,7 s, le script règle 1,2 s (`DASH_COOLDOWN`).

## 2026-12-13 — Refonte du combat, des animations et des effets (document §1 à §16)

**Fait**
- 12 catégories avec leur combo (§16), garde, esquive, roulade ou barrière, réactions aux coups, dégainer et rengainer, 2 capacités chacune ; briques d'ultimes et un ultime par arme (324), un profil visuel par arme.
- Animations jouées par le code (poses + cinématique inverse), hitstop, secousse de caméra désactivable, arcs, traînées, impacts, effets au sol, 3 niveaux de qualité, réserve d'objets.
- Serveur : intention du client, validation, hitbox, dégâts, recharges, garde et parade.
- Interface de combat (touches et recharges, compteur de coups, nom de l'ultime, boutons tactiles).
- Corrections trouvées en testant : arme de test remise à zéro toutes les 2 s ; esquive sur la mauvaise touche physique (A AZERTY = `KeyCode.Q`, ma vérification précédente injectait `KeyCode.A` et ne le montrait pas) ; grosses volutes qui masquaient le personnage ; noms des 312 armes absents au marché ; test des effets `sweep`.
- Documentation : `docs/animations/` (références, fiches de poses, briques, VFX).

**Vérifié en Play (Studio)**
- Les 12 catégories infligent des dégâts avec leur enchaînement ; capacités et ultime à l'épée ; garde, esquive, réaction aux dégâts ; aucune erreur de script dans la console.
- MicroProfiler : image 25,7 ms au repos, 26,6 ms en combat ; animation 0,53 ms par image en combat.

**Tests** : 402 passés, 2 échoués (PNJ, antérieurs à ce travail).

**Non vérifié** : disposition tactile, téléphone réel, plusieurs joueurs, parade contre une attaque, capacités et ultimes à l'œil hors épée, comparaison avec les vidéos de référence.

**Non fait** : pièces mobiles des armes, textures d'effets peintes, sons dédiés (questions 33 à 39).

## 2026-12-13 — Finition : arsenal, effets, animations

**Fait** (quatre sous-agents Sonnet et Haiku, fichiers séparés, puis intégration)
- Page **Arsenal** (bouton du menu, touche B) : les 324 armes avec aperçu 3D du vrai modèle. Réservée à Studio et au créateur du jeu, contrôlé par le serveur.
- Prise en main corrigée (arbalètes, arcs, fléaux, certaines masses et bâtons).
- Effets : particules intégrées au moteur, arcs effilés, impacts, sol, ultimes. Deux textures quasi invisibles remplacées dans les effets d'armes ; couleur de rareté des traînées réparée.
- Animations : interruption à la mort ou au changement d'arme, esquive pendant la garde, pieds et armes qui traversaient le sol ou le corps.
- Boutons tactiles réduits et replacés ; son « métal » manquant ajouté.
- Modèles d'armes exposés dans `Workspace.ArsenalReserve`, à plus de 25 000 studs du spawn.
- Plugin Rojo déconnecté : le serveur s'était arrêté, relancé avant les essais.

**Vérifié dans Studio**
- Les 324 armes se construisent avec leur modèle 3D ; 12 catégories contrôlées à l'image, en main et dans le dos.
- En Play : page Arsenal, équipement d'une épée et d'un bâton, ultime, capacité, dégâts ; aucune erreur de script.

**Tests** : 425 passés, 2 échoués (PNJ, antérieurs).

**Non vérifié** : téléphone réel, plusieurs joueurs, arsenal dans un serveur publié, performance après les nouveaux effets (arcs : environ 80 pièces au lieu de 55 sur PC).

**Reste** : en début de roulade et sur quelques capacités, l'arme passe brièvement dans le sol ; corde, chaîne et levier immobiles.

## 2026-12-13 — Monstres, PNJ, arbres : arrêt sur limite d usage

**Terminé** : catalogue des 66 monstres, palettes (0 violation), vérificateur, script de la galerie (non exécuté), poses Amorphe, Flottant, Volant et générique, 12 fiches de boss, attaques personnalisées proposées, questions 40 à 45.

**Interrompu, non vérifié** (agents à reprendre) : combat M1/charge/cône, découpe Blender des quadrupèdes, moteur d animation client, marche des PNJ, arbres stylisés. Ne pas relancer Rojo vers Studio avant contrôle (stylua, selene, luau-lsp, tests).

**Fichiers modifiés depuis le lancement** : art/blender/monsters.py src/client/controllers/ModelAnimator.lua src/client/controllers/NpcMarcheController.lua src/client/controllers/monstres/Lecteur.lua src/server/services/CombatService.lua src/server/services/MonsterService.lua src/server/services/NpcService.lua src/shared/data/MonsterAIData.lua src/shared/data/NpcData.lua src/shared/data/NpcMarcheData.lua src/shared/data/monstres/apparence.lua src/shared/data/monstres/apparences/antique_couronne.lua src/shared/data/monstres/apparences/brume_noire.lua src/shared/data/monstres/apparences/cendres_vives.lua src/shared/data/monstres/apparences/champs_de_sel.lua src/shared/data/monstres/apparences/col_noir.lua src/shared/data/monstres/apparences/couronne_blanche.lua src/shared/data/monstres/apparences/rives.lua src/shared/data/monstres/apparences/sablerune.lua src/shared/data/monstres/apparences/sylve_grise.lua src/shared/data/monstres/catalogue.lua src/shared/data/monstres/equilibrage.lua src/shared/data/monstres/performance.lua src/shared/data/monstres/rigs.lua src/shared/data/monstres/squelettes.lua src/shared/logic/MonsterAI.lua src/shared/logic/NpcLook.lua src/shared/logic/NpcRoster.lua src/shared/logic/monstres/Apparence.lua src/shared/logic/monstres/Attaques.lua src/shared/logic/monstres/Poses.lua src/shared/logic/monstres/poses/Amorphe.lua src/shared/logic/monstres/poses/Flottant.lua src/shared/logic/monstres/poses/Generique.lua src/shared/logic/monstres/poses/Quadrupede.lua src/shared/logic/monstres/poses/Volant.lua src/shared/logic/npc/Marche.lua tests/Apparence.spec.lua tests/Catalogue.spec.lua tests/MonsterAI.spec.lua tests/MonsterAttaques.spec.lua tests/PosesAmorpheFlottant.spec.lua tests/PosesVolantGenerique.spec.lua tools/lune/generer_catalogue.luau tools/lune/rapport_apparence.luau tools/lune/run_tests.luau tools/studio/galerie_monstres.luau tools/studio/installer_rigs.luau 

## 2026-12-13 (suite) — Reprise : minimap, téléportation admin, 25 sous-agents

**Fait (vérifié par tests Lune, stylua, selene, luau-lsp)** : minimap réécrite (carte 1024² en EditableImage, repli en Frames) ; clic droit sur une ville puis fenêtre « Se téléporter ? Oui/Non », réservée à l'admin (`MapAdmin`, insensible à la casse) avec contrôle côté serveur (`MapTeleportService`, journal d'audit) ; moteur d'animation des monstres, marche des PNJ, arbres et buissons Blender (79 GLB), découpe des quadrupèdes, passes sécurité et performance, boss à 1,5 de santé au lieu de 14. Audits : `docs/audit/`.

**Contrôles** : 577 tests verts (41 fichiers) ; stylua sans écart ; luau-lsp : plus d'erreur dans les fichiers de cette session, restent `apparence.lua` et `poses/Quadrupede.lua` (antérieures).

**Non vérifié** : tout ce qui touche Studio (minimap, téléportation, arbres, quadrupèdes, animation) n'a jamais été lancé en Play. Rien n'est commité. Ne pas écraser la place Studio en lançant Rojo : voir `docs/sync_studio.md`.

**À confirmer par le créateur** : visée diffusée ; premier cercle de voyage gratuit (`NpcData.travel.free`) ; bonus de forge +60 sur deux classes ; cooldown d'esquive 1,2 s ou 0,7 s ; suppression éventuelle de `ModelPoses.lua`.

## 2026-12-14 — Minimap sans EditableImage

L'API EditableImage exige une vérification d'âge : la carte se rabat sur des cadres de couleur (`MapRender.buildFrames`, 4 bits par canal, construction par tranches). Le monde est tracé en 160 px, le détail autour du joueur et de la vue agrandie aussi en cadres (`frameSize` = 40 % de la taille d'image). Vérifié en Play : minimap (relief, fleuve, côtes, arbres), grande carte (régions, villes, routes, rose des vents) et téléportation serveur. Non vérifié : clic droit admin (compte de test non admin), coût en cadres sur un petit PC. Les scripts ont été poussés dans Studio à la main, pas via Rojo ; place non sauvegardée.

## 2026-12-14 — Refonte de la carte : étapes 1 et 2 (arrêt avant l'étape 3)

Étape 1 : rapport d'échelle (`docs/carte/rapport_echelle.md`) ; le créateur a choisi l'**option A** (lieux séparés, taille réelle). Questions 46 à 50 ajoutées à `docs/questions_ouvertes.md`.
Étape 2 : `simulations/carte/plan.py` (déterministe, graine 20261214) produit `docs/carte/plan_regions.png`, `climat.png`, `plan_regions.json`, `rapport_plan.md` : 10 régions, 5 chaînes avec cols, 5 lacs, 9 cours d'eau, 10 repères géants, 7 lieux de téléportation tous ≤ 64 000 studs de côté. 84 vérifications, 0 échec.
Points à juger sur l'image : les chaînes forment un anneau autour du centre (à l'intérieur des terres, avec cols, donc conforme, mais très régulier) ; Profondeurs et Îles flottantes ne sont pas placées (lieux propres à l'étape 6) ; les noms de régions du doc 05 remplacent ceux de `ContinentData.regions` (question 50). Rien n'est encore généré dans Studio ni Blender.

## 2026-12-14 — Refonte de la carte : étapes 3 et 4 (validées par le créateur « tout valider »)

Étape 3 : `simulations/carte/relief.py` (graine 20261215) → `hauteur.npy`, `eau.npy`, `docs/carte/relief_ombre.png`, `rivieres.json`, `rapport_antiplaine.md`. Quasi plat 5,1 % (limite 30), plus grande zone plate 1,3 min (limite 3), 85 % de la plage d'altitude, côtes non bordées de montagnes, ≥ 4 formes de relief par région, 10 lits de rivière strictement descendants. Le premier jet était trop plat (36 %) : amplitude des collines et micro-relief relevés.
Étape 4 : `simulations/carte/biomes.py` (graine 20261216) → 42 biomes (38 sur la carte, 4 ponctuels : îles flottantes, archipel, grottes cristallines, gouffres), transitions mélangées, `docs/carte/biomes.png`, `rapport_biomes.md`, `biomes_points.json`, données `src/shared/data/monde/biomes.lua` (généré) + `tests/Biomes.spec.lua`. À surveiller : 17 zones de biome font moins de 4 min de diamètre (règle 6.3 non tenue partout, listées dans le rapport).
Modélisation Blender : brief `docs/brief_modelisation_carte.md`, limiteur `tools/blender_run.sh` (3 Blender en parallèle). Le Cockpit a plafonné les sous-agents à 8 (arbres A/B/C, buissons A/B, roches, glace, volcan) ; aride, tropical, côtes, fantastique, ruines, repères A/B, architecture (8 styles) et mobilier restent à lancer ou à faire.

## 2026-12-17 — Refonte VFX/SFX des armes (nuit)

**Fait** : DSL d'effets (`FxSpec`/`FxDsl`/`FxData`) + `FxDirector` branché dans `Performer`/`CombatController` ; mises en scène des 12 catégories d'armes (M1 identiques par catégorie, seule la couleur de l'arme change ; 8 briques × cast/release/impact) dans `src/shared/data/combat/fx/` ; 31 textures (`tools/vfx/tex.py`) et 14 maillages Blender headless (`tools/vfx/meshes.py`) ; 512 sons synthétisés (`tools/sfx/`, dont 90 pour les 136 compétences de classe via `cls.<famille>.<poids>`) ; outil d'envoi Open Cloud `tools/assets/upload.py` (non lancé, clé fournie par le créateur dans l'environnement). Tests : 651 passés (FxSpec impose couverture, couches minimales, règle des 3 tons, son pour chaque phase).
**Non vérifié** : aucun rendu dans Studio (pas de GPU ici) — les valeurs sont à régler à l'œil. Textures/sons personnalisés inactifs tant que non envoyés (`asset_ids.json` vide) : le jeu retombe sur les anciens effets.
**À faire** : créer le dépôt privé GitHub et autoriser l'application Claude (le push est bloqué en 403) ; envoyer les assets ; régler au rendu ; refaire les motifs visuels des 136 compétences de classe si besoin.

## Coffres, boutiques PNJ, armures (obtention)
- Coffres : ~4000 sur le continent (commun/rare/épique/légendaire), placement déterministe (`ChestPlan`), apparition par flux autour des joueurs (`ChestService`), ouverture personnelle avec réapparition (20/36/60/96 h), butin `Loot.chest` (matériaux, écus, équipement selon rareté et niveau du joueur).
- Non vérifié dans Studio : placement réel sur le terrain, rendu des coffres.

## Lieux à explorer (grottes, bosquets enchantés, forteresses, ruines)
- `PoiData` / `PoiPlan` (placement déterministe par case de 1 400 studs, hors villes et routes, plus fréquent en montagne et sylve) / `PoiBuilder` (construction en Parts) / `PoiService` (apparition autour des joueurs, gardes d'élite, boss des forteresses, coffres 2 à 3 par lieu). Non vérifié dans Studio : rendu, collisions, performances.

## Carte : modèles Blender terminés (reprise)
- `fantastique.py` (bug de l'enveloppe convexe Blender 5.3 et 7e pièce corrigés : 13 modèles au lieu de 5), `archi_b.py` (aperçu corrigé, 77 modèles), aperçus produits pour fantastique, archi_b, côtes, mobilier, ruines, tropical. Lancer avec le contournement : importer `bpy` avant le script (`runpy`).
- Ces GLB ne sont pas encore dans le jeu (import Roblox / upload par le créateur nécessaire) ; les lieux à explorer sont construits en Parts par `PoiBuilder`.

## Capacités d'armure
- Serveur : `UseArmorSkill(slot)` dans `SkillService` (instance `Skills` séparée sur `ArmorData.skillData`, énergie et recharges à part, vérifie que la pièce est portée à l'emplacement). Client : `ArmorSkillBar` (touches Z, X, Y). Effets : `ArmorVfx` `skill_<pièce>` (108, thème = couleur/texture, emplacement = mise en scène, matière = taille). Non fait : poses d'animation propres, sons dédiés ; non vérifié en Play.

## Modèles carte : ciel, terres corrompues, souterrain ; sons des capacités d'armure
- Scripts `ciel.py` (11), `terres_corrompues.py` (13), `souterrain.py` (14), écrits par des agents Haiku sur brief précis puis relus (stalactites corrigées à la main). Défauts connus : `cascade_ciel` invisible dans l'aperçu, îles vues du dessus seulement vérifiées.
- Sons des capacités d'armure : `SfxData.armorCue("skill_...")` (socle par emplacement, couche par thème), test `SfxArmor.spec`.

## Bêta jouable : interface, destin, poses, combat à distance, boss
- Interface : `StatusBar` (bas-centre : niveau, classe, écus, XP, vie, énergie), `ZoneTitle` (intitulé sous la minimap + bandeau à l'entrée d'une ville ou zone), ancien cadre de stats masqué, barre de compétences remontée sur mobile. Non vérifié sur téléphone réel ; positions à régler à l'œil.
- Panneau du destin : `DestinyData`/`Destiny` (9 branches : chasse, exploration, forge, artisanat, villageois, arme, casque, plastron, bottes ; niveau max 30 ; bonus dégâts / défense / XP / écus plafonnés à 50 %), `DestinyService` (XP de branche sur kills, coffres, découvertes, craft, forge, quêtes), champ facultatif `destiny` du profil (sans changement de version), page en roue `DestinyPage` (touche N). Bonus appliqués dans `ProgressionService` et `CombatService`.
- Poses d'armure : `ArmorPoses` (cast, raise, slam, guard, thrust), jouées par `VfxController` via `Performer.armorPose`, indépendantes de l'arme. Signes des angles déduits du rig, non vérifiés visuellement.
- Combat à distance (visée, +15 %, surprise ×2, caméra épaule), boss = variante agrandie d'un monstre (barre de vie en haut), correctifs apparition/respawn (bâtiments, arbres).
- Reste : modèles monstres refaits d'après les vidéos (seul le style runtime est appliqué), import des GLB de la carte, audit en Play.

## Contenu massif : matériaux, gibier, oiseaux, monstres, recettes
- 1306 matériaux (28 familles), récolte (mines, arbres, herbes, champs), faune sauvage niv. 10–25 avec oiseaux réels dans le ciel.
- 300 créatures au bestiaire, 5 planches d'aperçu (art/preview/monstres_1..5.png).
- 502 recettes de transformation/cuisine/alchimie, 240 consommables. Générés par tools/gen/*.py.
- Non vérifié dans Studio. Pêche non implémentée.

## Stats d'équipement, niveaux par dizaines, piles, fiches d'objet, rareté des matériaux
- `logic/ItemStats.lua` : le niveau de l'objet (dizaines) fait la puissance ; le modèle (1 à 26) ne donne que +25 % au plus ; équipable à partir de 20 niveaux sous l'objet ; stats bridées au niveau du porteur ; dégâts d'arme = facteur (niveau bridé, rareté, modèle).
- Forge libre : le forgeron choisit le niveau (10 → son niveau) ; la rareté se tire indépendamment du modèle. Butin et boutiques : niveau dans la fourchette du joueur (jusqu'à 14 niveaux sous lui).
- Matériaux : rareté 99 / 0,6 / 0,3 / 0,1 % (clé `id@rare`…), acceptée par les recettes (communs d'abord), vendable plus cher, boost de rareté en forge libre. Boutiques PNJ : communs, quelques objets rares seulement le temps du stock.
- Piles : équipements par 50, le reste par 1000 (affichage groupé ; le stockage compte toujours chaque objet).
- UI : `ItemIcon` (miniature 3D fixe ou pictogramme + contour de rareté `RarityFrame`), `ItemDetail` (fiche, compétences : appui long = page à 80 % d'opacité). Branchés dans inventaire, boutiques, marché, forge, atelier.
- Descriptions : `MaterialLore` (généré par tools/gen/gen_lore.py), `ItemLore` (armes, compétences d'arme).
- Non vérifié dans Studio (icônes 3D, contours, appui long).

## Refonte 3D, animations individuelles et relief

- Modélisation organique des monstres (`art/blender/organic.py` : Skin + Subsurf, un squelette de nœuds donne une surface continue) pour les 8 silhouettes ; budget 16 000 triangles pour les bêtes (rig conservé), 9 000 pour les autres.
- Armures : export par os et par rôle (`<id>__<Os>__<rôle>`), déformation anatomique (arrondi, effilements), chemin MeshPart dans `ArmorBuilder` (`ReplicatedStorage.ArmorVisuals`, voir `docs/armures_meshpart.md`). Rien n'est importé dans Studio : à faire par l'utilisateur.
- Styles individuels (`data/monstres/styles/<zone>.lua`, `logic/monstres/Styles.lua`) : geste du M1, allure, variantes de cône/charge avec effet pour les 297 monstres ; boss : compétences nommées. Les modules de poses (`poses/*`) varient selon style, allure et variante ; marqueurs de zone teintés selon l'effet ; « attire »/« repousse » appliqués côté serveur.
- Relief (`logic/Relief.lua`, `data/ReliefStyle.lua`) : crêtes, plateaux, dunes, caldeira, lacs, côtes ; rendu de contrôle `docs/captures/relief_continent.png`.
- Limites : rien vérifié dans Studio (rendu en jeu, animations, perfs) ; les GLB doivent être importés par l'utilisateur.


## Voix des PNJ, plateau central (grottes, contenu) et guide Open Cloud
- 315 répliques anglaises (ElevenLabs eleven_v4, 9 types de voix, 3 voix françaises à accent), module `NpcVoices.lua`, lecteur client, `docs/voix_pnj.md`.
- Plateau : falaise de 120, 4 rampes en épingles, secteurs, 7 villages, grottes creusées (`CavePlan`, `CaveService`, boss dans la chambre centrale), champs/forêts/prairie/rochers de falaise (`PlateauService`, `CliffLedges`, `PlateauPlan`, `PlateauDensity`). Non vérifié dans Studio.
- `tools/assets/upload.py voix` (envoi des mp3) ; guide `docs/open_cloud.md`.
- Tests : 862 passés, 0 échoué.


## 2026-12-23 — Plan directeur et refonte de la carte
- 116 questions posées au créateur ; réponses dans `plan_directeur/QUESTIONS_REPONSES.md`.
- Écrits : `plan_directeur/PLAN_DIRECTEUR.md` (identité, histoire, systèmes liés, phases) et `plan_directeur/REFONTE_CARTE.md` (10 régions, 14 villes et camps, 42 lieux, technique).
- Données : `simulations/carte/villes_routes.py` et `lieux.py` placent les lieux et vérifient leur région. Identifiants de donjons alignés sur `DungeonData.lua`.
- Cinq relectures (cohérence, identifiants, combat et économie, social et interface, carte). Constats bloquants au §24.1 du plan directeur : le prologue ne peut pas être fini, la mort n'a aucun effet, un objet équipé semble pouvoir être vendu.
- Aucun code du jeu modifié. Non vérifié : tout ce qui demande Studio.
