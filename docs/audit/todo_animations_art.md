# Audit : ce qui reste à faire (animations, monstres, art, assistant)

**Date :** 2026-12-13. **Périmètre :** `docs/animations/**`, `docs/monstres/**`, `docs/art_pipeline.md`, `docs/direction_artistique.md`, `docs/references_visuelles.md`, `docs/point_assistant_roblox.md`, `docs/installation.md`, `docs/superpowers/plans/2026-12-13-combat-animations.md`.

**Méthode.** Lecture des documents sources, puis recherche (Grep, lecture ciblée) dans `src/`, `art/`, `tests/` et `tools/`. Une ligne est « Fait » seulement si une preuve de code ou d'export a été trouvée. Sans preuve : « Non vérifié ». Les tests Lune n'ont pas été relancés ici : les résultats cités viennent du journal (`docs/journal.md`). Rien n'a été vérifié dans Studio. Les chiffres « 324 armes » et « 312 armes » sont tous deux présents dans les documents (voir Q36).

**Légende des états.** **Fait** : présent et prouvé. **Partiel** : une partie existe, un écart est noté. **À faire** : absent du code ou des assets. **Non vérifié** : aucune preuve, ou validation humaine / Studio requise.

**Taille.** P = petit (une fonction ou un fichier), M = moyen (plusieurs fichiers, tests), G = grand (système, assets, décision lourde).

---

## 1. Synthèse

| État | Nombre |
|---|---|
| Fait | 31 |
| Partiel | 38 |
| À faire | 24 |
| Non vérifié | 16 |
| **Total** | **109** |

Décompte établi par lecture de la colonne « État » du tableau de la section 2 (109 lignes).

**Les 5 plus gros manques**

1. **Attaques personnalisées** : aucune implémentation. 30 espèces (36 attaques) et 12 boss (une attaque et trois compétences chacun) sont décrits, mais `Attaques.lua` ne contient que M1, charge et cône (`src/shared/logic/monstres/Attaques.lua:126-162`). Bloqué par Q41 et par la validation des 12 fiches.
2. **Interface « phase 11 » et prompts de l'assistant** : pas de sac animé, pas de carte du monde (touche N), pas de journal, pas de mini-carte, pas de barre d'objets, pas de révélation lettre par lettre des dialogues (tâches 92 à 102 du tableau).
3. **Armures** : 108 pièces annoncées (`docs/art_pipeline.md:41`), aucun script Blender ni export d'armures dans `art/`.
4. **Pièces mobiles des armes** (corde d'arc, chaîne du fléau, levier d'arbalète) : statiques. Bloqué par Q34 (envoi d'assets). Les sons dédiés (Q35) et les textures peintes des effets ne sont pas produits.
5. **Vérifications en conditions réelles** : tactile, téléphone, plusieurs joueurs, mesures mobiles, et les tests de cadence (DPS, retour du combo à 0,8 s) n'existent pas encore.

---

## 2. Tableau des tâches

| # | Tâche | Source (fichier:ligne) | État | Preuve | Dépend de (décision / outil) | Taille |
|---|---|---|---|---|---|---|
| 1 | Cinématique directe `Vec.fk` et `Vec.tip` | docs/superpowers/plans/2026-12-13-combat-animations.md:51-53 | Partiel | `fk` et `tip` absents de `src/shared/logic/combat/Vec.lua` (fonctions aux lignes 16 à 101). La cinématique inverse est dans `Ik.lua` (349 lignes). | Aucune | P |
| 2 | `AnimDef.sample`, `AnimDef.mirror`, `AnimDef.validate` | docs/superpowers/plans/2026-12-13-combat-animations.md:52 | Fait | `AnimDef.lua:94` (sample), `:151` (mirror), `:187` (validate) ; `tests/CombatAnim.spec.lua:365` | Aucune | - |
| 3 | Movesets des 12 catégories (idle, walk, run, draw, combo, skill1, skill2, guard) | docs/superpowers/plans/2026-12-13-combat-animations.md:55-57 ; docs/animations/systeme_animations_combat.md:97-108 | Fait | 9 fichiers de catégorie `src/shared/data/combat/moves/*.lua` plus `common.lua` couvrent 12 catégories (`batons.lua` : 4). `epees.lua:7` (guard), `:19` (w1), `:26` (s1), `:34` (f1), `:41` (T1). `common.lua:72` (idle), `:86` (walk), `:105` (run), `:133` (draw), `:147` (sheath), `:175` (roll). | Aucune | - |
| 4 | Tests : durées et temps d'impact du §16 | docs/superpowers/plans/2026-12-13-combat-animations.md:57 ; docs/animations/systeme_animations_combat.md:379-387 | Fait | `tests/CombatAnim.spec.lua:258` (durées et impacts), `:284` (marqueurs Hit), `:306` (trajectoires) | Aucune | - |
| 5 | Fin du coup N égale début du coup N+1 | docs/animations/systeme_animations_combat.md:291 ; :416 | Fait | `tests/CombatAnim.spec.lua:441` (« raccorde chaque coup au suivant ») | Aucune | - |
| 6 | Anticipation avant frappe et phase rapide courte (checklist §9) | docs/animations/systeme_animations_combat.md:283-284 | Non vérifié | Aucun test dédié trouvé ; seules les trajectoires sont testées (`CombatAnim.spec.lua:306`) | Aucune | M |
| 7 | Lisibilité en vitesse réelle et au ralenti ×0,25 (checklist §9, point 11) | docs/animations/systeme_animations_combat.md:293 | Non vérifié | Vérification humaine dans Studio, aucune trace | Test Play et capture | P |
| 8 | `Balance.stepMultiplier`, multiplicateur borné [0,9 ; 1,1] | docs/superpowers/plans/2026-12-13-combat-animations.md:60 ; docs/animations/systeme_animations_combat.md:120 | Partiel | API absente sous ce nom. Le raccourcissement par arme est testé (`tests/CombatProfiles.spec.lua:210`). Les bornes ne sont pas testées. | Aucune | P |
| 9 | Test « DPS du combo = DPS actuel » | docs/superpowers/plans/2026-12-13-combat-animations.md:17 ; :61 | À faire | Aucune occurrence de `dps` dans `tests/` ni `src/shared/data/combat/` | Aucune | P |
| 10 | Hitbox : boîte, sphère, cône, ligne | docs/superpowers/plans/2026-12-13-combat-animations.md:60 ; :61 | Fait | `src/shared/logic/combat/Hitbox.lua:16` (`Hitbox.test`) ; `tests/CombatProfiles.spec.lua:159` (cône), `:168` (ligne), `:176` (sphère) | Aucune | - |
| 11 | Machine à combo : fenêtre, retour au coup 1 après 0,8 s | docs/superpowers/plans/2026-12-13-combat-animations.md:60-61 ; docs/animations/systeme_animations_combat.md:415 | Partiel | `ComboMachine.lua:15` (new), `:20` (peek), `:36` (commit), `:51` (reset) : API différente de `press`. Aucun test du retour à 0,8 s trouvé. | Aucune | P |
| 12 | `Profiles.of`, `Ultimate.of` et `Ultimate.validate` (fichier `Ultimate.lua`) | docs/superpowers/plans/2026-12-13-combat-animations.md:63-64 | Partiel | `Profiles.get` (`Profiles.lua:87`), `Profiles.ultimate` (`:324`). `Ultimate.lua` absent. Validation seulement pour les briques : `Bricks.validate` (`src/shared/data/combat/Bricks.lua:688`). | Aucune | P |
| 13 | 324 profils d'armes complets et bornés | docs/superpowers/plans/2026-12-13-combat-animations.md:65 | Fait | `tests/CombatProfiles.spec.lua:23` ; `art/export/armes.json` (324 entrées) ; `docs/journal.md:220` (324 armes construites dans Studio) | Q36 (312 contre 324) | - |
| 14 | Ultimes valides et distincts | docs/superpowers/plans/2026-12-13-combat-animations.md:65 | Fait | `Profiles.lua:306-319` (contrôle de signature sans doublon) ; `tests/CombatProfiles.spec.lua:69`, `:125` | Aucune | - |
| 15 | Ultime : briques existantes | docs/animations/systeme_animations_combat.md:385 | Fait | `tests/CombatAnim.spec.lua:486` (« n'a que des capacités construites sur des briques valides ») | Aucune | - |
| 16 | Bibliothèque de briques, 6 à 10 par catégorie | docs/animations/systeme_animations_combat.md:206-221 | Fait | `docs/animations/bibliotheque_briques.md:9`, `:22`, `:35`, `:48` (8 briques par famille, généré) | Aucune | - |
| 17 | Format `UltimateDef` (vfxTheme, cooldownKey) | docs/animations/systeme_animations_combat.md:233-239 | Fait | Type `Ultimate` (`Profiles.lua:24-30`) avec `vfxTheme` et `cooldownKey` ; `cooldownKey = "ultimate"` (`:301`) | Aucune | - |
| 18 | Données de ressenti : `Feel.lua` (hitstop, secousses, budgets) | docs/superpowers/plans/2026-12-13-combat-animations.md:40 | Partiel | `Feel.lua` absent. Hitstop dans `src/shared/data/combat/Balance.lua:150`. Budgets de qualité dans `docs/animations/vfx.md:60-74`. | Aucune | P |
| 19 | Données communes (esquive, réactions, dégainer, marche, course) : `Shared.lua` | docs/superpowers/plans/2026-12-13-combat-animations.md:33 | Fait | Présent dans `moves/common.lua` (fichier différent) : `:72` (idle), `:86` (walk), `:105` (run), `:133` (draw), `:147` (sheath), `:175` (roll), `:293` (hit_light), `:306` (hit_heavy), `:326` (knockback) | Aucune | - |
| 20 | Garde et parade (fenêtre de parade, étourdissement) | docs/animations/systeme_animations_combat.md:104 ; :16.1 (lignes 407-418) | Partiel | Données : `Balance.lua:147` (`parryWindow` 0,2 ; `parryStun` 1,2). Parade contre une attaque non vérifiée en jeu (`docs/journal.md:204`). | Test Play | P |
| 21 | Esquive invincible et recharge | docs/animations/systeme_animations_combat.md:250 | Fait | `src/server/services/CombatActionService.lua:513` (`invulnerableUntil`) ; esquive vérifiée en Play (`docs/journal.md`, entrée du 2026-12-13 sur la touche A) | Aucune | - |
| 22 | Serveur `CombatActionService` (intentions, validation, hitbox, dégâts, diffusion) | docs/superpowers/plans/2026-12-13-combat-animations.md:67-68 | Fait | `src/server/services/CombatActionService.lua` (677 lignes) : `:56` (ComboMachine), `:131` et `:136` (CombatEvent), `:292` (Hitbox.test), `:638` (écoute de CombatIntent) | Aucune | - |
| 23 | Remotes `CombatIntent` et `CombatEvent`, validées | docs/superpowers/plans/2026-12-13-combat-animations.md:69 | Fait | `src/shared/data/RemoteDefinitions.lua:248` (CombatIntent), `:270` (CombatEvent) ; `tests/RemoteGuard.spec.lua:122-128` | Aucune | - |
| 24 | Retrait de la remote `Attack` de `WorldService` et `GreyboxService` | docs/superpowers/plans/2026-12-13-combat-animations.md:68 | Fait | Aucune remote `Attack` dans `src/`. `WorldService.lua:220` et `:303`, `GreyboxService.lua:45` ne lisent que `CombatConfig.attackCooldown`. | Aucune | - |
| 25 | Coups programmés aux temps des données, côté serveur (§8.1) | docs/animations/systeme_animations_combat.md:251 | Partiel | `CombatActionService.lua:292` (Hitbox.test), `:318` (task.delay). Relecture détaillée non faite. | Aucune | M |
| 26 | Distance maximale du mouvement de racine vérifiée côté serveur (§8.3) | docs/animations/systeme_animations_combat.md:275 | Partiel | `CombatActionService.lua:323` mesure la distance parcourue. Plafond de validation non trouvé. | Aucune | P |
| 27 | Client : `AnimPlayer` (couches garde et action, hitstop, miroir) | docs/superpowers/plans/2026-12-13-combat-animations.md:71-72 | Fait | `src/client/controllers/combat/AnimPlayer.lua:4` (en-tête), `:53` (freeze), `:205` (hitstop), `:78` (AnimationConstraint ou Motor6D) | Aucune | - |
| 28 | Client : `CombatController` (PC, manette, tactile) | docs/superpowers/plans/2026-12-13-combat-animations.md:72 | Partiel | PC et manette : `CombatController.lua:39` (G, ButtonR1). Tactile non vérifié (`docs/journal.md:204`, Q39). | Téléphone réel (Q39) | M |
| 29 | Dossier `fx/*` (arcs, impacts, projectiles, zones, réserve à 3 niveaux) | docs/superpowers/plans/2026-12-13-combat-animations.md:45, :72 | Partiel | Pas de dossier `fx/`. `CombatFx.lua` (1979 lignes), `FxParticles.lua` (379 lignes), `src/client/controllers/VfxPool.lua` (réserve). Niveaux de qualité : `docs/animations/vfx.md:60-74`. | Aucune (écart de structure) | P |
| 30 | `CombatHud` (capacités, ultime, esquive, combo, mobile) | docs/superpowers/plans/2026-12-13-combat-animations.md:46, :72 | Partiel | `src/client/ui/CombatHud.lua` (326 lignes), décrit dans `docs/journal.md:194`. Disposition mobile non vérifiée (`docs/journal.md:204`). | Téléphone réel (Q39) | M |
| 31 | Suppression de `WeaponSwing`, `VfxPose` et de l'ancien `CombatController` | docs/superpowers/plans/2026-12-13-combat-animations.md:73 | Fait | Aucun fichier `WeaponSwing` ni `VfxPose` dans `src/client/controllers/` ; seul le dossier `combat/` subsiste | Aucune | - |
| 32 | `SequenceGenerator` (KeyframeSequence depuis les `AnimDef`) | docs/animations/systeme_animations_combat.md:186-192 ; docs/superpowers/plans/2026-12-13-combat-animations.md:42 | Partiel | `src/server/tools/SequenceGenerator.lua:92` (build), `:114` (register), `:119` (export). Aucune KeyframeSequence publiée ni utilisée en jeu. | Q33 | M |
| 33 | Publication des animations et renseignement de `assetId` (test §14) | docs/animations/systeme_animations_combat.md:194-196 ; :384 | Non vérifié | `assetId` n'apparaît que dans le type (`AnimDef.lua:30`). Q33 propose de garder l'animation par code, ce qui rend le test sans objet. | Q33 (décision), accord pour publication | G |
| 34 | Animation procédurale additive (balancement, recul) | docs/animations/systeme_animations_combat.md:198-200 | À faire | Aucune occurrence de « additi » dans `src/`. Le document la prévoit après la tranche verticale. | Fin de la tranche verticale | M |
| 35 | Pièces mobiles : corde d'arc, chaîne du fléau, levier d'arbalète | docs/animations/systeme_animations_combat.md:417 ; docs/journal.md:206, :227 ; docs/questions_ouvertes.md:44 (Q34) | À faire | Corde statique (`art/blender/weapons.py:1113`, fonction `bowstring`). Aucune pièce animée dans le client. | Q34 (séparer les meshes et réimporter, envoi d'assets) | G |
| 36 | Roulade et capacités : l'arme ne traverse plus le sol | docs/journal.md:227 | Partiel | Test de roulade : `tests/CombatAnim.spec.lua:193`. Journal : « l'arme passe brièvement dans le sol » en début de roulade. | Test Play | P |
| 37 | Sons dédiés aux coups et capacités | docs/animations/vfx.md:8-13 ; docs/journal.md:206 ; Q35 | Partiel | `src/shared/data/SfxData.lua:144` (`local combat`) : sons de bibliothèque Roblox, jamais écoutés. Sons dédiés non produits. | Q35 (choix des sons), écoute | M |
| 38 | Textures peintes des effets (traînées, étincelles, fumée) | docs/animations/systeme_animations_combat.md:351-353 ; docs/animations/vfx.md:13 ; Q35 | À faire | Effets construits avec les particules intégrées au moteur uniquement (`docs/animations/vfx.md:8-13`). | Q35 (envoi d'images) | G |
| 39 | Budgets chiffrés par effet, en données (§12.4) | docs/animations/systeme_animations_combat.md:362 | Partiel | Niveaux de qualité et plafonds (`docs/animations/vfx.md:60-74`). Pas de budget par effet dans les données. | Aucune | M |
| 40 | Mesures MicroProfiler (PC, téléphone, plusieurs joueurs) | docs/animations/systeme_animations_combat.md:364 ; docs/animations/vfx.md:76-91 | Partiel | Mesures PC seulement, marquées « à refaire » (`docs/animations/vfx.md:76`). Téléphone et multi-joueurs non mesurés (`docs/journal.md:225`). | Téléphone réel, plusieurs joueurs | M |
| 41 | Vidéos de référence : analyse image par image (§3, §10) | docs/animations/references.md:3 ; docs/animations/systeme_animations_combat.md:36 | Non vérifié | `references.md:3` : non reçues. Aucun `.mp4`, `.mov` ni `.webm` dans le dépôt. Q37 demande le dépôt dans `docs/animations/videos/` (dossier absent). | Q37 (dépôt des vidéos par le créateur) | M |
| 42 | Fiches de poses des 12 catégories | docs/animations/systeme_animations_combat.md:306, :394 | Fait | `docs/animations/fiches_poses/*.md` (12 fichiers, généré, ligne 3 de chaque fiche) | Aucune | - |
| 43 | Documentation des presets de traînées, arcs et impacts | docs/animations/systeme_animations_combat.md:396 | Fait | `docs/animations/vfx.md:17-25` (7 presets de traînée), `:29-37` (arcs), `:39-46` (impacts) | Aucune | - |
| 44 | Analyse des références : `docs/animations/references.md` | docs/animations/systeme_animations_combat.md:393 | Partiel | Fiche de correspondance faite (`references.md:8-17`), analyse image par image absente (`:3`). | Q37 | P |
| 45 | Confirmation du rig R15 | docs/animations/systeme_animations_combat.md:69-81 ; docs/prochaine_session.md:62 | Partiel | Le code joue sur R15 (`AnimPlayer.lua:78`). Décision formelle non tracée (« à confirmer », `prochaine_session.md:62`). | Décision du créateur | P |
| 46 | Intensité des VFX (anime ou sobre) | docs/animations/references.md:19-20 ; docs/animations/systeme_animations_combat.md:371 | Partiel | Choix sobre appliqué (`references.md:19-20`). Décision à valider (question 11 citée). | Décision du créateur (Q11) | P |
| 47 | Réglage fin des timings après test en jeu | docs/animations/systeme_animations_combat.md:372 | Non vérifié | Valeurs de départ dans `Balance.lua:150` ; « valider les timings » reste dans `docs/feuille_de_route.md:20` | Tests en Play | M |
| 48 | Effets de gameplay chiffrés des finishers (ralentissement, projection, brûlure) | docs/animations/systeme_animations_combat.md:374 | À faire | Seul `hitstop` existe (`Balance.lua:150`). Effets chiffrés absents. Les états `etourdi`, `gele`, `ralenti` existent pour les monstres (`src/shared/logic/monstres/Attaques.lua:52`). | Décision du créateur | M |
| 49 | Insertion d'une phase « Combat, animations et VFX » dans le plan | docs/animations/systeme_animations_combat.md:335-337 | Non vérifié | `docs/feuille_de_route.md:19-20` parle du combat, mais la phase dédiée n'est pas confirmée. | Décision du créateur | P |
| 50 | Étape A : vidéo de démonstration et point d'arrêt | docs/animations/systeme_animations_combat.md:313-323 | Non vérifié | Aucune vidéo dans le dépôt. Journal : « comparaison avec les vidéos de référence » non faite (`docs/journal.md:204`). | Validation du créateur | M |
| 51 | Étape B : onze autres catégories, un point d'arrêt chacune | docs/animations/systeme_animations_combat.md:325-329 | Partiel | Les 12 catégories ont des données (`src/shared/data/combat/moves/`, `Categories.lua`). La validation par catégorie n'est pas tracée. | Validation du créateur | G |
| 52 | Tests : TestEZ remplacé par Lune (écart assumé) | docs/superpowers/plans/2026-12-13-combat-animations.md:22 | Fait | `tests/CombatAnim.spec.lua`, `tests/CombatProfiles.spec.lua`, lanceur `tools/lune/run_tests.luau`. Exécution non relancée ici. | Aucune | - |
| 53 | Attaques de base des monstres : M1, charge, cône | docs/journal.md:233 | Non vérifié | Fonctions présentes : `Attaques.lua:126` (zoneCharge), `:137` (zoneCone), `:162` (toucheM1). Journal : « interrompu, non vérifié ». | Test Play | M |
| 54 | Découpe Blender des quadrupèdes par articulation | docs/journal.md:233 ; Q45 | Partiel | `art/export/monstres_quadrupedes/` (9 fichiers et `index.json`). Découpe par articulation non vérifiée. | Q45 (autorisation d'envoi d'assets) | M |
| 55 | Moteur d'animation client des monstres | docs/journal.md:233 ; Q40 | Partiel | `src/client/controllers/monstres/Lecteur.lua` présent. Aucun monstre capturé (`docs/prochaine_session.md:42`). | Capture Play, Q40 | M |
| 56 | Marche des PNJ | docs/journal.md:233 | Non vérifié | `src/client/controllers/NpcMarcheController.lua` présent. Journal : « interrompu, non vérifié ». | Test Play | P |
| 57 | Animation du joueur : tous les mouvements jouables depuis les données (écart assumé `AnimDef`) | docs/superpowers/plans/2026-12-13-combat-animations.md:23 | Fait | `AnimPlayer` lit les poses (`AnimPlayer.lua:78`), aucun `assetId` requis | Aucune | - |
| 58 | Catalogue des 66 monstres (54 espèces, 12 boss) | docs/monstres/catalogue.md:5 | Fait | `src/shared/data/monstres/catalogue.lua` ; `tests/Catalogue.spec.lua` ; `art/export/monstres.json` (66 entrées) | Aucune | - |
| 59 | Rapport d'apparence : 0 violation | docs/monstres/rapport_apparence.md:5 | Fait | Résultat « OK (66 créatures, 0 violation) » ; `tests/Apparence.spec.lua` | Aucune | - |
| 60 | Palettes proposées pour 5 boss (Cerf blanc, Contremaître, Matriarche, Mère des noyés, Vieux Crabe-Roi) | docs/monstres/boss/cerf_blanc_des_brumes.md:24 ; contremaitre_de_fer.md:24 ; matriarche_des_galeries.md:104 ; mere_des_noyes.md:102 ; vieux_crabe_roi.md:28 | Non vérifié | Les valeurs proposées (`#CED0CC`, `#464A56`, `#603E54`, bleu nuit, `#782C24` ou `#E0452A`) n'apparaissent pas dans `src/`. Décision en attente. | Validation du créateur | P |
| 61 | Morphotypes à confirmer (8 espèces basse ou moyenne confiance) | docs/monstres/catalogue.md:127-136 | Non vérifié | Le catalogue utilise les morphotypes actuels. Confirmation absente. | Q44, validation du créateur | P |
| 62 | Seuil des attaques personnalisées : niveau 100 | docs/monstres/attaques_personnalisees.md:9-11 ; Q41 | À faire | Aucune logique de seuil trouvée dans `src/shared/logic/monstres/` ni `src/shared/data/monstres/equilibrage.lua`. | Q41 (en attente) | P |
| 63 | Attaques personnalisées des 30 espèces (36 attaques) | docs/monstres/attaques_personnalisees.md:47-374 | À faire | Aucun nom proposé dans `src/`. `Attaques.lua` ne contient que M1, charge et cône. | Q41, validation | G |
| 64 | Une attaque personnalisée par boss (12 boss) | docs/monstres/boss/cendrier_premier.md:35 (et les 11 autres fiches, section 3) | À faire | Aucune attaque de boss dans `src/`. `BossDef` déclare `attaqueReprise` (`src/shared/data/monstres/types.lua:47`) sans données. | Validation des 12 fiches (« À VALIDER » en ligne 3) | G |
| 65 | Compétences C1 à C3 des 12 boss | docs/monstres/boss/cendrier_premier.md:46-78 (et les 11 autres fiches, section 4) | À faire | Aucune compétence de boss dans `src/`. `competences` n'apparaît que dans le type `types.lua:47`. | Validation des 12 fiches | G |
| 66 | Plafond de sprint à 16 studs/s pendant un marqueur de boss | docs/monstres/boss/cendrier_premier.md:87 (et 11 autres fiches, section 6) | À faire | `MovementController.limit` existe (`src/client/controllers/MovementController.lua:19`) mais aucun appel ne vise les boss. Pas de notion d'arène dans `src/`. | Décision du créateur, arène de boss | M |
| 67 | Fenêtre de vulnérabilité : 1,5 s, dégâts ×1,25 | docs/monstres/boss/archiviste_desseche.md:83 (et 9 autres fiches) | À faire | Aucune occurrence de « vulnér » dans `src/` (hors `invulnerableUntil` de l'esquive). | Validation des fiches | P |
| 68 | Rayon d'arène (42 studs) et arènes de boss | docs/monstres/boss/gardien_du_col_glace.md:91 (et autres fiches) | À faire | Aucune arène dans `src/`. | Validation des fiches | M |
| 69 | Charge et cône de base hors règle de marche | docs/monstres/boss/archiviste_desseche.md:86-89 (et autres fiches, section 6) | Non vérifié | Décision à prendre (point à trancher). | Décision du créateur | P |
| 70 | Résistance aux contrôles des boss (Q42) et valeurs des effets (Q43) | docs/questions_ouvertes.md:52-53 | Partiel | États `etourdi`, `gele`, `ralenti` et brûlure existent (`src/shared/logic/monstres/Attaques.lua:52`, `:83`, `:97`). Résistance aux contrôles absente. Valeurs Q43 à régler. | Décision du créateur (Q42, Q43) | M |
| 71 | Animations de l'artisanat : forge, couture, alchimie, cuisine, soin, consommables | docs/art_pipeline.md:82 | À faire | Aucune animation de ce type trouvée dans `src/client/ui/pages/` (recherche « Tween », « ouverture »). | Priorité produit | G |
| 72 | Ouverture animée d'un livre de classe | docs/art_pipeline.md:82 | À faire | Aucune animation d'ouverture de livre dans `src/client/ui/pages/ClassesPage.lua` (recherche sans résultat). | Décision de conception | M |
| 73 | Scripts Blender : bâtiments, armes, monstres, arbres, kit, décors, PNJ | docs/art_pipeline.md:39-45 | Fait | `art/blender/buildings.py`, `weapons.py`, `monsters.py`, `trees.py`, `kit.py`, `props.py`, `npcs.py` | Aucune | - |
| 74 | Armes (324) importées et construites dans Studio | docs/art_pipeline.md:41 ; docs/journal.md:220 | Fait | `art/export/armes.json` (324) ; journal : « 324 armes se construisent avec leur modèle 3D » (vérifié dans Studio) | Aucune | - |
| 75 | Monstres (66) importés dans `ReplicatedStorage.MonsterVisuals` | docs/prochaine_session.md:11 | Fait | `art/export/monstres.json` (66 entrées) ; note Studio dans `docs/prochaine_session.md:11` | Aucune | - |
| 76 | Kit de bâtiments (18, 24, 30, 38) et boutiques importés | docs/point_assistant_roblox.md:224 | Fait | `art/export/kit_18.glb`, `kit_24.glb`, `kit_30.glb`, `kit_38.glb`, `boutiques.glb` ; `tools/studio/organize_kit.luau` | Aucune | - |
| 77 | Arbres : import Studio et arbres stylisés | docs/point_assistant_roblox.md:225 ; docs/journal.md:233 | Partiel | `art/export/arbres.json` (10 entrées), `Arbre_*.glb` et `art/blender/trees.py`. Import Studio non confirmé. Arbres stylisés interrompus (`docs/journal.md:233`). | Action Studio, relance des agents | M |
| 78 | Rangement de `ServerStorage.Assets.Pnj` (script à écrire) | docs/point_assistant_roblox.md:225 | À faire | `src/server/services/NpcAssembler.lua:2` et `src/shared/data/NpcModules.lua:12` attendent `Assets.Pnj`. Aucun script de rangement dans `tools/studio/`. | Aucune | M |
| 79 | Repères de ville, décors, PNJ, modules PNJ (import) | docs/point_assistant_roblox.md:225 | Non vérifié | Exports présents (`art/export/decors.json`, `pnj.json`, `pnj_modules.json`) ; import dans Studio non confirmé. | Action Studio | M |
| 80 | Armures (108 pièces) : modèles Blender et export | docs/art_pipeline.md:41 | À faire | Aucun script d'armure dans `art/blender/` (seules mentions dans `npcs.py` et `npc_modules.py`) ; aucun `armures.json` dans `art/export/`. | Décision de conception, script Blender | G |
| 81 | Bible artistique validée (palette par continent, silhouettes, matériaux) | docs/art_pipeline.md:49 ; docs/direction_artistique.md:1 | Partiel | `docs/direction_artistique.md:1` : « PROVISOIRE, à valider ». | Validation du créateur | M |
| 82 | Palette des toits (départ, port, forge) | docs/direction_artistique.md:13-15 | Partiel | `src/server/services/CityService.lua:130` : toit en RGB (76, 80, 90). Les valeurs du document (128, 60, 44 ; 56, 82, 98 ; 62, 58, 58) sont absentes. | Validation (document provisoire) | P |
| 83 | Terrain : matériaux stylisés (herbe fleurie, chemin, pavés, roche, neige, sable) | docs/point_assistant_roblox.md:99-103 | Partiel | `src/shared/data/TerrainStyle.lua:13` (seule variante : `herbe_stylisee`), `src/server/services/SceneryStyle.lua:39` (avertissement si la variante manque). | Création des MaterialVariant dans Studio | M |
| 84 | Eau : WaterReflectance, WaterTransparency, WaveSize | docs/point_assistant_roblox.md:90 | Fait | `src/server/services/SceneryStyle.lua:45-47` | Aucune | - |
| 85 | Lumière : Atmosphere, Sky, Clouds, ColorCorrection, Bloom, SunRays, EnvironmentDiffuseScale | docs/point_assistant_roblox.md:78-81 | Partiel | `SceneryStyle.lua:66-85` (Sky, Atmosphere, Clouds, ColorCorrection) ; `LightQualityController.lua:24-28` (SunRays, Bloom). `EnvironmentDiffuseScale` et `EnvironmentSpecularScale` absents. | Aucune | P |
| 86 | Fenêtres « vitre » avec reflet, sans coût par pièce | docs/point_assistant_roblox.md:91-93 | À faire | Aucune pièce « vitre » reçoit un matériau dans `CityService.lua:107-112` (seul `finish.material` est appliqué). | Aucune | M |
| 87 | Bâtiments : textures par nom de pièce (mur, toit, pierre, bois) | docs/point_assistant_roblox.md:109-112 | Partiel | `CityService.lua:107-112` applique `finish.material` et utilise les noms de slots (`mur`, `pierre`, `toit`). Aucune MaterialVariant (enduit, tuiles, pierre taillée, planches). | Création des MaterialVariant dans Studio | M |
| 88 | Relief : crêtes, falaises, vallées, collines | docs/point_assistant_roblox.md:118-124 | Partiel | `src/shared/logic/Relief.lua:119-120` et `:225-226` (crêtes). Vérification en jeu non faite. `tests/Relief.spec.lua` existe. | Test en Play (points de contrôle du document) | M |
| 89 | Végétation qui bouge au vent, papillons, lucioles | docs/point_assistant_roblox.md:133-134 | Fait | `src/client/controllers/VegetationController.lua:3` (vent), `src/client/controllers/MapAnimController.lua:3` (papillons, lucioles) | Rendu à juger en jeu | - |
| 90 | Clôtures, lanternes, rochers, souches (variété de la zone de départ) | docs/point_assistant_roblox.md:132 | Partiel | Lanternes (`MapAnimController.lua`, kind `OrreLamp`) et décor de ville (`CityDecor.lua`). Clôtures absentes. | Aucune | P |
| 91 | Thème parchemin et cuir (`Theme.lua`) avec couleurs exactes | docs/point_assistant_roblox.md:147-149 | Partiel | `src/client/ui/Theme.lua:7-9` (PARCHMENT 233, 220, 190 ; LEATHER 110, 72, 44), `:41` (police Fondamento). Aucune 9-slice ni texture (`SliceCenter` absent). | Textures parchemin et cuir (envoi d'images) | M |
| 92 | Ouverture animée du sac d'inventaire (0,45 s ouverture, 0,25 s fermeture) | docs/point_assistant_roblox.md:159-165 | À faire | `src/client/ui/PageManager.lua` sans `Tween` ; `InventoryPage.lua` sans animation d'ouverture | Aucune | M |
| 93 | Carte du monde (touche N) | docs/point_assistant_roblox.md:169-174 | À faire | Aucune touche N liée à une carte (`grep KeyCode.N` sans résultat) ; aucun module de carte dans `src/client/ui/` | Aucune | G |
| 94 | Animations d'ouverture des pages (carnet, grimoire, enclume, plan, volet) | docs/point_assistant_roblox.md:178-186 | À faire | Aucun `TweenService` dans `src/client/ui/pages/` | Module d'animations (tâche 92) | M |
| 95 | HUD et dialogues au style parchemin, texte lettre par lettre | docs/point_assistant_roblox.md:190-194 ; docs/references_visuelles.md:14 | Partiel | `src/client/ui/DialoguePanel.lua:20-23` (couleurs parchemin et cuir). Aucune révélation lettre par lettre (`MaxVisibleGraphemes` absent). | Aucune | M |
| 96 | Options : « Flashs lumineux » (attribut `VfxFlash`) | docs/point_assistant_roblox.md:199 | Partiel | `VfxPlayer.lua:873` lit l'attribut. « Secousses de caméra » existe (`src/client/ui/MenuView.lua:34`, `:403-407`). Aucune case « Flashs ». | Aucune | P |
| 97 | Barre d'objets (6 emplacements) et mini-carte ronde | docs/references_visuelles.md:24 ; :29 | À faire | Aucune mini-carte. `src/client/ui/SkillBar.lua:19` gère seulement 4 touches (compétences). | Décision de conception | M |
| 98 | Journal à onglets (quêtes, collections, statistiques) | docs/references_visuelles.md:16-18 ; :29 | À faire | Aucune page journal parmi `src/client/ui/pages/` (ArsenalPage, CharacterPage, ClassesPage, ForgePage, InventoryPage, MarketPage, TestPage, WorkshopPage) | Décision de conception | G |
| 99 | Inventaire en grille avec pagination et emplacements autour du personnage | docs/references_visuelles.md:21-23 | Partiel | `InventoryPage.lua:2` (quatre zones). Aucune pagination (« 1 / 1 ») ni emplacements autour du personnage. | Aucune | M |
| 100 | Cartes-titres (icône, mot espacé, phrase d'accroche) | docs/references_visuelles.md:8 | Partiel | `src/client/ui/Cinematic.lua:144-147` : titre d'intro en Fondamento. Cartes-titres génériques absentes. | Aucune | P |
| 101 | Fondu au noir à la mort ou en fin de scène | docs/references_visuelles.md:14 | Partiel | `src/client/ui/Cinematic.lua:68-71` (fond noir de la cinématique). Fondu à la mort non trouvé. | Aucune | P |
| 102 | Herbe animée, ciel de fin de journée, brume et particules de grotte | docs/references_visuelles.md:30 | Partiel | Herbe et vent : `VegetationController.lua:3`. Ciel : `SceneryStyle.lua:66-85`. Grotte : absente. | Aucune | M |
| 103 | Mémo de l'assistant : journal dans `ServerStorage.AssistantWork.Journal` | docs/point_assistant_roblox.md:37 | Non vérifié | Vit dans Studio, aucune trace dans le dépôt | Action Studio | P |
| 104 | Mesures fps et mémoire (Brèchemoulin, montagne, village), référence 40 fps | docs/point_assistant_roblox.md:207 | Non vérifié | Aucune mesure de ce protocole dans le dépôt | Action Studio, test sur appareil | M |
| 105 | `gh auth login` (compte GitHub) | docs/installation.md:35 | À faire | `gh auth status` : « You are not logged into any GitHub hosts » (vérifié 2026-12-13) | Action humaine (terminal) | P |
| 106 | Connexion Studio, plugins Rojo et VFX Editor, `rojo serve` | docs/installation.md:36 | Non vérifié | `sync.project.json` et `default.project.json` présents ; connexion Studio non vérifiable depuis le dépôt | Action humaine | P |
| 107 | Effect Designer Suite (Creator Store) | docs/installation.md:37 | À faire | Aucune trace dans le dépôt | Action humaine | P |
| 108 | Serveur MCP Studio : état annoncé comme bloqué | docs/installation.md:29, :38, :47 | Fait | Les outils `mcp__Roblox_Studio__*` sont présents dans cette session. `docs/art_pipeline.md:13` indique « connecté et testé le 2026-12-09 ». La doc d'installation est obsolète. | Mise à jour de la doc | P |
| 109 | Versions Luau LSP et typecheck (`tools/typecheck.ps1`) | docs/installation.md:46 | Fait | `tools/typecheck.ps1` présent | Aucune | - |
---

## 3. 10 tâches lançables tout de suite par des agents

Aucune ne dépend d'une décision du créateur ni d'un envoi d'assets. Chacune est une modification de code ou de test dans le dépôt.

1. **`Balance.stepMultiplier` et bornes [0,9 ; 1,1]** (tâche 8). Fichiers : `src/shared/data/combat/Balance.lua`, `tests/CombatProfiles.spec.lua`.
2. **Test « DPS du combo = DPS actuel »** (tâche 9). Fichiers : `tests/CombatAnim.spec.lua`, `src/shared/data/combat/moves/common.lua`, `src/shared/data/combat/moves/epees.lua`.
3. **Test du retour au coup 1 après 0,8 s et de la fenêtre d'annulation de 40 %** (tâche 11). Fichiers : `src/shared/logic/combat/ComboMachine.lua`, `tests/CombatProfiles.spec.lua`.
4. **`Vec.fk` et `Vec.tip` avec tests** (tâche 1). Fichiers : `src/shared/logic/combat/Vec.lua`, `src/shared/logic/combat/Ik.lua` (réutiliser l'existant), `tests/CombatAnim.spec.lua`.
5. **`Ultimate.validate(def, category)` dans `Profiles.lua`** (tâche 12). Fichiers : `src/shared/logic/combat/Profiles.lua`, `tests/CombatProfiles.spec.lua`.
6. **Case « Flashs lumineux » dans les Options** (tâche 96). Fichiers : `src/client/ui/MenuView.lua`, `src/client/controllers/VfxPlayer.lua`.
7. **Dialogues PNJ : texte qui s'écrit lettre par lettre, clic pour finir** (tâche 95). Fichier : `src/client/ui/DialoguePanel.lua`.
8. **Ouverture animée du sac (0,45 s, fermeture 0,25 s)** (tâche 92). Fichiers : `src/client/ui/PageManager.lua`, `src/client/ui/pages/InventoryPage.lua`, nouveau module d'animations dans `src/client/ui/`.
9. **Script de rangement de `ServerStorage.Assets.Pnj`** (tâche 78). Fichiers : nouveau script dans `tools/studio/`, `src/server/services/NpcAssembler.lua` (lecture du rangement attendu).
10. **Tests de `SequenceGenerator` (build et export sans publication)** (tâche 32). Fichiers : `src/server/tools/SequenceGenerator.lua`, nouveau test dans `tests/`.

---

## 4. Tâches bloquées par le créateur

**Questions de `docs/questions_ouvertes.md` (numérotées dans le dépôt)**

- **Q33** : publication des animations et test `assetId` (`docs/questions_ouvertes.md:43`). Le document de référence demande de publier ; Q33 propose de garder l'animation par code. Décision requise avant toute publication.
- **Q34** : pièces mobiles des armes (corde, chaîne, levier). Il faut envoyer des assets pour séparer les meshes dans Blender. Accord requis.
- **Q35** : textures peintes des effets et sons dédiés. Envoi d'images et choix des sons.
- **Q36** : 312 contre 324 armes. Confirmer le chiffre de référence. Le code construit 324 profils.
- **Q37** : dépôt des deux vidéos de référence dans `docs/animations/videos/`. Le dossier n'existe pas.
- **Q39** : disposition tactile des boutons de combat. Test sur téléphone requis.
- **Q40** : AnimationController plutôt que Humanoid pour les monstres.
- **Q41** : seuil de niveau 100 pour les attaques personnalisées. Déclenche les tâches 62 à 63.
- **Q42** : résistance aux contrôles des boss (division par 2, immunité 8 s). Tâche 70.
- **Q43** : valeurs des effets de contrôle (1,0 s ; 1,5 s ; 2,0 s ; 3,0 s). Tâche 70.
- **Q44** : morphotypes supplémentaires. Tâche 61.
- **Q45** : découpe des monstres par articulation et réimport. Autorisation d'envoi d'assets. Tâche 54.
- **Q11** (cité par `docs/animations/references.md:20`) : intensité des VFX. Tâche 46.

**Décisions non numérotées**

- **Validation des 12 fiches de boss** (chaque fiche porte « À VALIDER par le créateur avant implémentation » en ligne 3). Bloque les tâches 64, 65, 66, 67, 68, 69.
- **Palettes proposées pour cinq boss** (tâche 60).
- **Confirmation du rig R15** (tâche 45) et **insertion de la phase combat** (tâche 49).
- **Effets chiffrés des finishers** (tâche 48) et **étape A : validation par vidéo de démonstration** (tâche 50).
- **Bible artistique et palette provisoire** (tâches 81, 82).
- **Armures** : décision de conception et périmètre (tâche 80).
- **Actions humaines** : `gh auth login` (105), connexion Studio et `rojo serve` (106), Effect Designer Suite (107), relance des mesures de performance (104).
