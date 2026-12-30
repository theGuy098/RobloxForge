# Inventaire : animations et effets visuels/sonores (manques et pauvretés)

Périmètre : joueur, armes, compétences, PNJ, monstres, boss, montures, caméra, VFX, SFX.
Lecture seule du dépôt. Chaque ligne a une preuve fichier:ligne vérifiée dans le code ou la doc.
Non vérifié : marqué tel quel, rien n'a été lancé dans Studio.

Priorité : 1 = bloque la tranche ou une promesse du créateur ; 3 = confort.

| # | Quoi | Source (plan / doc) | État | Preuve | Fichiers à toucher | Taille |
|---|---|---|---|---|---|---|
| 1 | Montures : aucun modèle, aucune pose de cavalier, aucun galop, aucun planeur visible (état et touches seulement) | PLAN_DIRECTEUR §20 (montures), §24 (`mounts`) | absent | `src/client/controllers/MountController.lua` (131 lignes, aucun `Instance.new` ni animation) ; `src/server/services/MountService.lua` (déplacement seul) ; `ServerConfig.lua:73` (`mounts = false`), absent du profil `tranche` | MountController, MountService, nouveau module visuel, ModelAnimator | G |
| 2 | Attaques personnalisées des 30 espèces (36 attaques) : seuls M1, charge et cône existent | docs/monstres/attaques_personnalisees.md ; audit tâche 63 | absent | `src/shared/logic/monstres/Attaques.lua:126-162` (zoneCharge, zoneCone, toucheM1 seulement) | Attaques.lua, data/monstres/equilibrage.lua, Poses.lua | G |
| 3 | Attaque propre et compétences C1 à C3 des 12 boss | docs/monstres/boss/*.md §3-4 ; audit 64-65 | absent | `src/shared/data/monstres/types.lua:47` (`attaqueReprise`, `competences` déclarés sans données) ; aucune occurrence dans `src/shared/logic/monstres/poses/` | types.lua, BossPhaseData.lua, Attaques.lua, Poses | G |
| 4 | Pose de mort du joueur : seul l'arrêt de l'action est fait, le corps suit le moteur Roblox | GUIDE §9 (sensations), plan §14 | absent | `src/client/controllers/combat/CombatController.lua:868-870` (`Died` appelle `Performer.cancel` seulement) ; `DeathController.lua` (102 l., résumé d'interface, aucune animation) | CombatController, Performer, AnimPlayer, DeathController | M |
| 5 | Feature `death` absente du profil `tranche` : le contrôleur de mort ne démarre pas en essai | docs/reprise/branchement ; plan §24 l.1439 | non branché | `ServerConfig.lua:300-366` (liste `tranche` sans `death`), `init.client.lua:263` (`startOptional("death")`), `ServerConfig.lua:79` (`death = false`) | ServerConfig.lua (profil tranche) | P |
| 6 | Compétences de classe (115 entrées) : une pose générique par forme, réutilisant les combos M1 de l'arme | GUIDE §9, SkillData | pauvre | `src/shared/data/SkillData.lua:82-130` (10 poses : slash, overhead, sweep, thrust, slam, shoot, aim, cast, raise, guard) ; `src/client/controllers/combat/Performer.lua:650-667` (`POSES` : chaque pose = `combo[1]`, `combo[2]` ou dernier coup de l'arme) ; `src/client/controllers/VfxController.lua:266` | AnimPlayer, Performer, nouveau jeu de poses par compétence, SkillData | G |
| 7 | Effets de compétence : 9 familles d'effet (trail, impact, arc, streak, ring, projectile, rain, glow, aura), couches d'accent communes | SkillVfx.lua, VfxMotifs.lua | pauvre | `src/shared/data/SkillVfx.lua:1-45` (accents par effet : burn, stun, bleed, slow...) ; `SkillData.lua:82-130` (effet par gabarit, 11 gabarits) | SkillVfx.lua, VfxMotifs.lua | M |
| 8 | Effets d'arme : 60 entrées seulement (12 catégories × attaque, critique, 3 auras), aucune par arme (324 armes) | docs/animations/vfx.md ; art/export/armes.json | pauvre | `src/shared/data/WeaponVfx.lua` (clés `attack_<cat>`, `critical_<cat>`, `aura_<cat>_<rarity>`) ; `VfxController.lua:45` | WeaponVfx.lua, WeaponSkins.lua, WeaponColor.lua | M |
| 9 | Textures d'effets dessinées (31 images) : aucune envoyée, tout le jeu reste sur les textures moteur | docs/animations/vfx.md:8-13 ; audit 38 ; Q35 | non branché | `src/shared/data/VfxTextures.lua:6-8` (« aucune n'est encore envoyée ») et `:50` (`id = ""` dans `entry`) ; repli `rbxasset://textures/particles/` | VfxTextures.lua (coller les ids après accord), VfxTexture.lua | G |
| 10 | Pièces mobiles des armes : corde d'arc, chaîne du fléau, levier d'arbalète restent statiques | systeme_animations_combat.md:417 ; audit 35 ; Q34 | absent | `art/blender/weapons.py:1113` (`bowstring`, une seule pièce) ; aucune pièce animée dans `src/client/controllers/combat/` | art/blender/weapons.py, AnimPlayer, Performer | G |
| 11 | Sons de combat : tous les sons viennent de la bibliothèque Roblox, aucun son dédié produit | docs/animations/vfx.md:8-13 ; audit 37 ; Q35 | pauvre | `src/shared/data/SfxData.lua:1-12` (provenance), `:90-204` (`p("slash")`, `p("hit")`, etc.) | SfxData.lua, art/export/audio/ | G |
| 12 | Pistes musicales : 19 identifiants vides (`nil`) | PLAN_DIRECTEUR §24 l.1439 (« 17 pistes sans son ») | absent | `src/shared/data/MusicData.lua:12` (« nil tant que la piste n'est pas fournie ») ; 19 occurrences de `= nil` | MusicData.lua, art/export/audio/ | M |
| 13 | Monstres : effets d'attaque et de mort par espèce, mais seulement 6 familles de motifs | docs/animations/vfx.md ; monstres.md | pauvre | `src/shared/data/MonsterVfx.lua:6-11` (FEU, GLACE, MARAIS, SPECTRE, PIERRE, ANIMAL) ; 297 entrées `attack_` et 297 `death_` par espèce, 12 `special_` | MonsterVfx.lua, Vfx motifs | M |
| 14 | Monstres : poses vivantes (marche, attaque, mort par morphotype) désactivées hors du profil `tranche` | docs/reprise/branchement/animations.md | non branché (hors tranche) | `ServerConfig.lua:336` (`animMonstres` seulement dans `tranche`) ; `src/shared/logic/monstres/Poses.lua:91` (repli `Generique`) | ServerConfig.lua, MonsterVisuals.lua, ModelAnimator.lua | P |
| 15 | Morphotypes Hexapode, Crustace, Octopode (54 espèces) : corps Generique plus pattes, pas de pose propre | catalogue.lua (30 + 18 + 6 entrées) | pauvre | `Poses.lua:134`, `:172-176` (`Arthropode.sampleDe`) | Arthropode.lua, Generique.lua | M |
| 16 | Boss 3D : ailes de la statue jamais animées (dans `Poitrine`) | docs/reprise/branchement/boss3d_statue.md:27 | absent | `boss3d_statue.md:27` (« aucune pose partagée ne bouge d'aile ») | installateur des rigs de boss, Poses | M |
| 17 | Boss 3D : halo et anneau du Souvenir ne tournent jamais | docs/reprise/branchement/boss3d_souvenir.md:7 | absent | `boss3d_souvenir.md:7` (« Aucune pose ne les fait tourner ») | Poses (Flottant), rig Souvenir | P |
| 18 | Boss 3D : mort et écrasement (Contremaître, Souvenir, Statue) à vérifier en Studio | boss3d_*.md « À regarder » | non vérifié | `boss3d_contremaitre.md:25`, `boss3d_souvenir.md:23`, `boss3d_statue.md:28` | Poses, Bipede.lua (`ecrasement`) | P |
| 19 | Caméra du geste d'ouverture (marque, avant-bras) : module présent, branché seulement dans `tranche` | GUIDE §3.2 ; plan §20.4 | pauvre (non vu) | `src/client/controllers/CameraGeste.lua` (402 l.) ; `InterfaceGestures.lua:24,319` ; `ServerConfig.lua:157` (`marqueAvantBras`) ; profil `balade` sans `interfaceGestures` (`ServerConfig.lua:245-275`) | CameraGeste.lua, InterfaceGestures.lua, GestureData.lua | M |
| 20 | Geste « menu » vers l'avant-bras et piste caméra (touche H) | GUIDE §3.2 (« le geste menu existe, à orienter ») | non vérifié | `src/shared/data/GestureData.lua:41` (geste `menu` existe), `:1079` (variante) ; orientation non confirmée | GestureData.lua, MarqueBras.lua | M |
| 21 | Geste « carte » : passer par le sac dans le dos au lieu de la hanche | GUIDE §3.3 | non vérifié | `GestureData.lua:72` et `:1126` (geste `map` existant, sans sac) | GestureData.lua, InterfaceGestures.lua | M |
| 22 | Retour de coup (secousse, éclat, sensation) : `HitFeelController` jamais appelé | GUIDE §9 (« à regarder d'abord ») | non branché | `src/client/controllers/HitFeelController.lua:364` (`onHit`) : aucun appel dans `src/` hors du fichier | HitFeelController, CombatController, init.client.lua | P |
| 23 | Retour de coup : `RetoursCombatController` (drapeau éteint) | docs/reprise/branchement/retours_combat.md | non branché (à allumer) | `ServerConfig.lua:324` (`retoursCombat` dans `tranche`), branchement `init.client.lua` à faire ; `PlayerMomentsController.lua:171` (attend HitFeel) | RetoursCombatController.lua, init.client.lua | P |
| 24 | PNJ : `NpcIdleController` (regard et gestes au repos) jamais démarré | docs/animations/gestes_vie.md | non branché | `src/client/controllers/NpcIdleController.lua:111` (`start`) ; aucune mention dans `init.client.lua` (contrôleurs PNJ : Marche, Detail, Voice seulement, lignes 163-170) | init.client.lua, NpcIdleController.lua | P |
| 25 | PNJ : gestes de métier (forgeron, scribe, boulanger, pêcheur...) : familles présentes | npc/Gestures.lua | pauvre | `src/shared/logic/npc/Gestures.lua:10-53` (`FAMILY_OF`, 5 familles) ; `Gestures.lua:64` ; un métier absent reste immobile | Gestures.lua, NpcMarcheController.lua | M |
| 26 | Gestes de vie (habitants au travail) : 155 entrées, branchées seulement avec `gestesVie` | docs/reprise/branchement/gestes.md | pauvre (non vu) | `src/shared/data/gestes/Habitants.lua` (155 gestes) ; `ServerConfig.lua:354` (`gestesVie` dans `tranche`) ; non testé en Studio | GesteVieController.lua, AnimVieData.lua | M |
| 27 | Animaux d'ambiance : modèles pas encore installés (installateur à lancer dans Studio) | docs/reprise/branchement/gestes.md | absent (dans le jeu) | `tools/studio/installer_faune.luau` (à lancer) ; `FauneModelIds` ; `ServerConfig.lua:355` (`fauneAmbiance`) | installer_faune, FaunaController | M |
| 28 | Héron : modèle sans pose debout (vol seulement) | gestes.md | absent | docs/reprise/branchement/gestes.md (« le héron est retiré du décor ») | modèle, catalogue_faune.lua | P |
| 29 | Animation d'ouverture du sac et des pages (carnet, grimoire, enclume, plan) | docs/point_assistant_roblox.md:159-186 ; audit 92-94 | absent | `src/client/ui/PageManager.lua` et `src/client/ui/pages/` : aucun `TweenService` | PageManager.lua, InventoryPage.lua, nouveau module | M |
| 30 | Animations d'artisanat (forge, couture, alchimie, cuisine) : gestes présents en données | PLAN_DIRECTEUR §15 (« une grande animation par étape ») | pauvre (non vérifié) | `src/shared/data/ForgeAnimData.lua` (469 l.), `ForgeGestesData.lua` (266 l.) ; `ServerConfig.lua:148` (`forgeGestes`) ; audit 71 dit « aucune animation » dans les pages | ForgeAnimData.lua, ForgeController.lua | M |
| 31 | Finisher : effets chiffrés (ralentissement, projection, brûlure) absents ; finition jamais accordée | audit 48 ; retours_combat.md | absent | `Balance.lua:150` (seul `hitstop`) ; `FinisherService` n'accorde rien (retours_combat.md) | FinisherEffects.lua (1029 l.), FinisherService | M |
| 32 | Animation additive (balancement, recul) prévue par le document d'animation | systeme_animations_combat.md:198-200 ; audit 34 | absent | aucune occurrence de « additi » dans `src/` | AnimPlayer.lua | M |
| 33 | Publication des animations en KeyframeSequence (test assetId) | systeme_animations_combat.md:194-196 ; audit 32-33 ; Q33 | non vérifié | `src/server/tools/SequenceGenerator.lua:92-119` ; `AnimDef.lua:30` (`assetId` dans le type seulement) | SequenceGenerator.lua, AnimDef.lua | G |
| 34 | Lisibilité des attaques au ralenti et en vitesse réelle | systeme_animations_combat.md:293 (checklist 11) | non vérifié | aucune trace de test en jeu | Test Play | P |
| 35 | Test « DPS du combo = DPS actuel » | plan combat-animations.md:17, :61 | absent | aucune occurrence de `dps` dans `tests/` | tests/CombatAnim.spec.lua | P |
| 36 | Anticipation avant frappe et phase rapide (checklist §9) | systeme_animations_combat.md:283-284 | non vérifié | aucun test dédié ; seules les trajectoires sont testées (`CombatAnim.spec.lua:306`) | CombatAnim.spec.lua | M |
| 37 | Fenêtre de combo : retour à 0,8 s non testé | audit 11 | non vérifié | `ComboMachine.lua:15-51` (API différente, aucun test du retour) | ComboMachine.lua, tests | P |
| 38 | Feel de la parade et du garde en jeu | audit 20 | non vérifié | `Balance.lua:147` (`parryWindow`, `parryStun`) ; `docs/journal.md:204` | Test Play | P |
| 39 | Budgets d'effet par données (§12.4) | systeme_animations_combat.md:362 ; audit 39 | pauvre | `docs/animations/vfx.md:60-74` (niveaux, pas de budget par effet) | VfxPlayer.lua, data | M |
| 40 | Mesures MicroProfiler téléphone et multi-joueurs | vfx.md:76-91 ; audit 40 | non vérifié | mesures PC seulement | Test | M |
| 41 | Vidéos de référence pour l'analyse image par image | docs/animations/references.md:3 ; Q37 | absent | aucun `.mp4` / `.mov` dans le dépôt ; `docs/animations/videos/` absent | dépôt du créateur | M |
| 42 | Intensité des effets (anime ou sobre) | references.md:19-20 ; Q11 | non vérifié | choix sobre appliqué, décision à valider | VfxPlayer.lua | P |
| 43 | Effets d'états monstre (gel, étourdi, ralenti, brûlure) : présents, sans résistance | audit 70 ; Q42-43 | pauvre | `src/shared/logic/monstres/Attaques.lua:52, 83, 97` ; résistance absente | Attaques.lua | M |
| 44 | Zone de boss : arène (42 studs) et plafond de sprint pendant un marqueur | audit 66, 68 | absent | `src/client/controllers/MovementController.lua:19` (`limit`) non appelé pour les boss ; aucune arène dans `src/` | MovementController.lua, BossTelegraphController.lua | G |
| 45 | Télégraphe de boss (zones au sol) : branché seulement avec `bossTelegraph` | boss.md | non branché (hors tranche) | `ServerConfig.lua:300-366` (`bossTelegraph` dans `tranche`) ; `BossTelegraphController.lua` (354 l.) | BossTelegraphController.lua | P |
| 46 | Pose de la lance et du bâton au dégainage et à la garde : Performer.tip sans arme tenue retombe sur la main | audit 28 | non vérifié | `Performer.lua:70-78` (repli sur la main) | Performer.lua | P |
| 47 | Effet de la garde (aura) : présente dans SkillData, non vue en jeu | SkillData.lua:194 (`posture` / `guard`) | non vérifié | `SkillData.lua:194` (`aura`) | VfxMotifs.lua | P |
| 48 | Lueurs et particules de grotte, brume : absentes | audit 102 | absent | `src/client/controllers/` (aucune grotte) | AmbientParticlesController.lua | M |
| 49 | Clôtures, lanternes, rochers : variété de la zone de départ | audit 90 | pauvre | `MapAnimController.lua` (lanternes seulement) | MapAnimController.lua | P |
| 50 | Effet de « Flashs lumineux » dans les options | audit 96 | absent | `src/client/ui/MenuView.lua` sans case « Flashs » ; `VfxPlayer.lua:873` lit l'attribut seulement | MenuView.lua, VfxPlayer.lua | P |

## Rapport court (12 manques les plus utiles)

1. Montures : aucun modèle, cavalier ni galop (ligne 1).
2. Compétences de classe : pose générique réutilisant les combos M1, 115 compétences (ligne 6).
3. Attaques propres des 36 monstres et des 12 boss, aucune implémentée (lignes 2-3).
4. Textures d'effets dessinées jamais branchées : `id = ""` partout (ligne 9).
5. Sons : bibliothèque Roblox seulement, aucun son dédié (ligne 11).
6. Mort du joueur : aucune pose propre, et `death` absent de `tranche` (lignes 4-5).
7. `HitFeelController` et `RetoursCombatController` jamais branchés (lignes 22-23).
8. `NpcIdleController` jamais démarré : PNJ immobiles au repos (ligne 24).
9. Pièces mobiles des armes (corde, chaîne, levier) statiques (ligne 10).
10. Ailes de la statue et halo du Souvenir : jamais animés (lignes 16-17).
11. Caméra et gestes d'ouverture (menu, carte) : présents, non vus, et la carte ne sort pas du sac (lignes 19-21).
12. Musique : 19 pistes sans identifiant (ligne 12).

## Sources lues

`docs/audit/todo_animations_art.md` (lignes 27-110), `docs/reprise/GUIDE_INTERFACES_ET_JEU.md` (§3, §9, §13.1-13.3), `docs/refonte/PLAN_DIRECTEUR.md` (§13, §17.6, §20.6, §24), `docs/animations/vfx.md`, `docs/reprise/branchement/{animations,gestes,combat,retours_combat,boss,boss3d_*,sons,monstres}.md`, et le code cité.
