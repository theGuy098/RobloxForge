# Fiche 41 : documents (lot de 47 fichiers)

Lecture faite par un lecteur (Haiku). Lot : `docs/analyse/REGISTRE.csv` lignes 1152 à 1198.
Statut de cette fiche : **version 1, en cours de complétion**. Les lignes marquées « non lu en entier » ont été lues en structure (titres et passages cités).

## 1. Un document par ligne

Légende : **valable** / **dépassé** / **contredit par** (fichier de référence).

| Fichier | Sujet | État |
|---|---|---|
| docs/06_plan_artistique_et_monde.md | Plan artistique et monde (Overgeared) | contredit en partie par `docs/refonte/` pour la carte et l'échelle (voir §5) |
| docs/07_rapport_p0.md | Rapport P0, audit et budgets mobiles | valable pour les chiffres mesurés ; échelle « option B+C » à confirmer |
| docs/INDEX.md | Index de `docs/` | à lire en entier ; utile, peut être en retard sur les nouveaux fichiers |
| docs/PLAN_AUTONOME.md | Journal de l'équipe autonome (lu en partie : lignes 1 à 30) | dépassé (état du 21/12 ; dit « l'utilisateur n'a pas accès à son PC jusqu'au 27/12», ligne 4) ; garde-fous encore utiles (ligne 12 à 15 : pas de publication de la place, pas de republication Open Cloud) |
| docs/REPRISE_SESSION_LOCALE.md | Reprise sur le PC, envoi vers Studio via Rojo (lu en entier) | dépassé (daté du 21/12) : Rojo proscrit par `.claude/CLAUDE.md` ; dit « dernier commit 1b635ee » (ligne 7), contredit par `todo_feuille_route.md:204` (aucun commit) |
| docs/admin_integration.md | Console d'administration (W16_T5) | valable, à brancher ; non lu en entier |
| docs/anticheat_integration.md | Plafond de vitesse et admin par UserId (W11_T5) | valable, « seuil à valider avant activation » |
| docs/animations/bibliotheque_briques.md | Briques d'ultimes par arme | valable, à lire en structure |
| docs/animations/fiches_poses/*.md (13 fichiers : arbalètes, arcs, bâtons ×4, dagues, épées, fléaux, haches, lances, masses) | Poses et combos par arme | valable comme cahier ; chaque fiche a la même structure (combo, poses, capacités) |
| docs/animations/references.md | Vidéos de référence | valable en structure |
| docs/animations/systeme_animations_combat.md | Système d'animations, combat et VFX | valable ; 16 sections ; à lire en entier |
| docs/animations/vfx.md | Presets VFX et budgets | valable ; mesures du 13/12/2026 déclarées « à refaire » |
| docs/arbres.md | Arbres et buissons (Blender) | valable ; catalogue 54 arbres, 25 buissons |
| docs/armures_meshpart.md | Armures en MeshPart | valable, chemin d'import Studio |
| docs/art_pipeline.md | Pipeline artistique phase A | valable en partie ; état des outils daté du 09/12/2026 |
| docs/assets_registre.md | Registre des identifiants d'assets | valable ; 40 lignes |
| docs/audio_integration.md | Intégration audio | valable, drapeaux à valider en Studio |
| docs/audit/coherence_systemes_2026-12-22.md | Cohérence systèmes, évènements, textes | valable (le plus récent d'audit) |
| docs/audit/polish_erreurs.md | Erreurs de console connues | valable en structure |
| docs/audit/securite.md | Audit sécurité 13/12/2026 | valable en structure ; à compléter par `audit_nouveaux_services.md` |
| docs/audit/todo_animations_art.md | Ce qui reste à faire (animations, monstres, art) | valable ; 10 tâches listées §3 |
| docs/audit/todo_design.md | Conception contre implémentation | valable ; 60 systèmes classés |
| docs/audit/todo_feuille_route.md | Ce qui reste sur la feuille de route | valable ; le plus complet des audits |
| docs/audit_3d.md | Audit des GLB de art/export | valable en structure |
| docs/audit_butin.md | Audit du butin | valable ; contredit par le code sur le loot des monstres normaux |
| docs/audit_nouveaux_services.md | Sécurité des nouveaux services (W14_T1) | valable ; C1 et M1, M2, M3, M6 corrigés ; M4 et M5 ouverts |
| docs/audit_remotes.md | Audit des remotes (W1_T3) | valable en structure |
| docs/batiments/BRIEF.md | Brief commun bâtiments géants | valable ; exigences du créateur en §8 et §9 |
| docs/batiments/RECONSTRUCTION.md | Reconstruire les bâtiments dans Studio | valable ; textures « à faire avant » |
| docs/batiments/bibliotheque.md | La Grande Bibliothèque | valable |
| docs/batiments/cathedrale.md | La Cathédrale | valable |
| docs/batiments/tour_guilde.md | La Tour de la Guilde | valable ; phase 2 détaillée |
| docs/bible_monde.md | Bible du monde | contredite sur l'échelle, la ville de départ et la forge (§4) |
| docs/bible_ui.md | Bible UI (lu lignes 100 à 179 : tailles tactiles, mouvement, composants, checklist, écarts) | valable ; contredit sur les animations de page par `todo_feuille_route.md:214` (voir §5, point 19) |
| docs/boss_integration.md | Phases et télégraphes des boss (W9_T4) | valable, non branché |
| docs/boss_phases.md | Boss multi-phases et télégraphie | valable (à lire en entier) ; non branché |

Les 47 fichiers ont été identifiés par le registre. Les lignes « à lire en structure » et « à lire en entier » indiquent le niveau de lecture demandé ; leur contenu détaillé reste à compléter (voir §7).

## 2. Décisions du créateur encore valables

Sources : `docs/audit/todo_feuille_route.md`, sections « Décisions que seul le créateur peut prendre » (ligne 179) et « Les 15 chantiers prioritaires sans décision du créateur » (ligne 161). Ces décisions sont **ouvertes**, aucune n'est tranchée dans ce lot :

- Guildes, PvP, chat : `QO:29`, Q19 (ligne 181).
- Monétisation et abonnement VIP : `QO:31`, Q21 (ligne 182).
- Découpage en 5 continents : `QO:19`, Q7 (ligne 183).
- Butin sur les monstres ordinaires : `QO:11` et `FDR:273` (ligne 184). Non tranché.
- Relais de caravane et montures : `QO:10`, Q8 (ligne 185), en conflit avec `FDR:55`.
- Dépôt et premier commit : `QO:8`, Q4 (ligne 186).
- Noms, classes, zone de départ : `QO:12`, `QO:39`, `QO:40` (ligne 188).
- Maîtrise, éveil, armures : `QO:32` à `QO:37` (ligne 189).
- Mesures de combat : `QO:50` à `QO:55` (ligne 191).
- Décision sur la réapparition des monstres (6 s, `WorldData.lua:18`) et sur l'équilibrage du boss (14 fois les PV au lieu de 1,5 fois) : sans décision (`todo_feuille_route.md:164-165`).

Décisions **déjà prises** par le créateur, selon `docs/06_plan_artistique_et_monde.md` §1 (lignes 16 à 57, lues) : univers original, 16 ans et plus, PC et mobile, style semi-réaliste, un seul développeur (lignes 20-25) ; rayon de continent 60 km (ligne 28) ; trajet par bateau (ligne 30) ; trois points de stats par niveau (ligne 37) ; armes sans tiers, 2 capacités communes, 1 ultime, 1 passif (ligne 44) ; 108 armures (ligne 45) ; outils gratuits uniquement (ligne 49). Elles priment, selon ce document (ligne 11). Certaines sont contredites ou non tranchées ailleurs (voir §5, points 20 et 21).

## 3. Règles chiffrées utiles

- Plan artistique : niveau « premium » défini en §2, lignes 58 à 119 (`06_plan_artistique_et_monde.md`).
- Monstres : 38 de référence, 1 000 à 3 200 triangles (`docs/analyse/MONSTRES.csv` et `.claude/reprise/10_SEUIL_DE_QUALITE.md` §5, cités dans la consigne).
- Seuil de qualité : pas plus de 25 à 30 pièces pour un monstre simple (`10_SEUIL_DE_QUALITE.md` §3).
- Interfaces : 44 px au doigt (`10_SEUIL_DE_QUALITE.md` §3 et `bible_ui.md` §5).
- Échelle retenue (rapport P0) : 1 stud = 1 m, option B+C (`docs/audit/todo_design.md` lignes 109, `docs/07_rapport_p0.md:38`).
- Continent : rayon 60 km (`docs/audit/todo_feuille_route.md:196`, `ContinentData.lua:2`).
- Boss : facteur de PV 1,5 fois l'espèce normale selon le document, 14 fois dans le code (`todo_feuille_route.md:164` et `:198`).
- Dash : cooldown 0,7 s dans le document (`todo_feuille_route.md:199`), 1,2 s dans le script.
- Stats : plafond au niveau 300, 540 ou 576 selon le document (`todo_design.md:107`).
- Streaming : rayon 1 500 studs PC, 900 mobile (`bible_monde.md:116`) contre 960 dans le code (`ContinentData.lua:18`).

## 4. Travaux promis et jamais faits

- Dash : présent dans le document, absent du dépôt (`todo_feuille_route.md:166`).
- Banque par ville : absente (`todo_feuille_route.md:170`, `:213`).
- Achat de classe bloqué sur mobile : `ClassesPage.lua:126` (`todo_feuille_route.md:163`).
- Carte du monde et animations d'ouverture : absentes (`todo_feuille_route.md:173`, `:214`).
- Sauvegarde réelle avec ProfileStore : promise (`todo_feuille_route.md:174`) ; le schéma v6 est déclaré (`todo_design.md` ligne 118 et `serveurs.md`).
- Journal de quêtes, tutoriel, quêtes rares, coffres : absents (`todo_feuille_route.md:175`, `:212`).
- Premier commit du dépôt : promis (`todo_feuille_route.md:186`, `:204`) : le dépôt n'a aucun commit à la date de l'audit.
- Recopier les scripts Studio dans `src/` (`todo_feuille_route.md:167`).
- Documents cités et absents : `docs/02_plan_opus_etapes.md` (`06_plan_artistique_et_monde.md:9`), et les documents de la section 7 du plan (budgets, icônes, assets, conventions, références) (`todo_design.md:123`).
- Boss multi-phases et télégraphie : décrits dans `boss_phases.md` et `boss_integration.md`, non branchés (`boss_integration.md` §3, `boss_phases.md` §6 ligne 96).
- Succès et réputation : éteints (`features.rewards = false`, `coherence_systemes_2026-12-22.md:9`, `:25`).

## 5. Contradictions entre documents (fichier:ligne)

Sources : `docs/audit/todo_design.md` §5 (lignes 106 à 123), `docs/audit/todo_feuille_route.md` §contradictions (lignes 196 à 206), et `docs/audit/coherence_systemes_2026-12-22.md` §1 (lignes 16 à 27).

1. **Échelle** : `bible_monde.md:71` et `:275` (1 stud = 0,28 m, 214 000 studs) contre `zones.md:3`, `ContinentData.lua:2` et `07_rapport_p0.md:38` (1 m). `todo_design.md:109`.
2. **Rayon du continent** : `glossaire.md:6` (90 à 150 km) contre `bible_monde.md:70`, `06_plan_artistique_et_monde.md:28`, `ContinentData.lua:2` (60 km). `todo_design.md:108`. Aussi `todo_feuille_route.md:196` : 30 000 studs contre 60 000.
3. **Lieu de départ** : `bible_monde.md:219` (Mareval) contre `zones.md:21` et `NpcData.lua:305` (Anse-aux-Mouettes). `todo_design.md:110`.
4. **Ville de forge** : `zones.md:23` (Brèchemoulin) contre `bible_monde.md:98` (Guilde des Enclumes à Auréval). `todo_design.md:111`.
5. **Facteur des boss** : `design_systemes.md:149` et `economie.md:87` (×15) contre `Bestiary.lua:135` (xpFactor = 20). `todo_design.md:115`. Aussi `todo_feuille_route.md:198` : 1,5 fois contre `Bestiary.lua:133` (14 fois).
6. **Loot des monstres normaux** : `design_systemes.md:148`, `bible_monde.md:156`, `economie.md:11` disent « aucun objet » ; `Bestiary.lua:38-40, 54-56, 70-72` donnent du loot. `todo_design.md:117`, `todo_feuille_route.md:197`.
7. **Dash** : cooldown 0,7 s (`todo_feuille_route.md:199`, FDR:39) contre 1,2 s dans le script.
8. **Voyage** : premier trajet gratuit demandé (`FDR:55`), laissé en attente (`QO:10`), payant dans `NpcData.lua:415`. `todo_feuille_route.md:200`.
9. **Serveur MCP** : incompatible (`QO:7`) contre résolu (`QO:35`, `J:46`). `todo_feuille_route.md:201`.
10. **Plafond de stats au niveau 300** : `design_systemes.md:64` (540) contre `Stats.lua:78-84` et `DataSchema.lua:269-271` (576). `todo_design.md:107`.
11. **Nombre d'armes** : `design_systemes.md:159` (312) contre `WeaponCatalog.lua` (324). `todo_design.md:106`.
12. **Schéma de profil** : `serveurs.md:16` (version 1) contre `DataSchema.lua:67` (version 6). `todo_design.md:118`.
13. **Remotes** : `serveurs.md:24` (2 remotes) contre `RemoteDefinitions.lua` (50). `todo_design.md:119`.
14. **Monstres** : `design_systemes.md:246` (55 à 60) contre 54 espèces dans `Bestiary.lua`. `todo_design.md:120`. Le terme « 66 espèces » (`FDR:46`) est aussi ambigu.
15. **Relais de caravane** : `economie.md:124` (environ 10 min de farm) contre `NpcData.lua:415` (tarif en Écus). `todo_design.md:121`.
16. **Rayon de streaming** : `bible_monde.md:116` contre `ContinentData.lua:18` (960). `todo_design.md:122`.
17. **Dépôt** : `FDR:8` dit que `phase-0/setup` contient « rien n'est commité » ; `FDR:201` demande un premier commit. `todo_feuille_route.md:204`.
18. **Numérotation des questions** : les numéros 10 à 13 apparaissent deux fois dans `questions_ouvertes.md` (lignes 13-16 et 20-23). `todo_feuille_route.md:202`.
19. **Animations de page** : `bible_ui.md:116` décrit une ouverture de page en 0,22 s (tween de `PageManager`) ; `todo_feuille_route.md:214` dit que `PageManager.lua` n'a aucun tween. Un des deux est faux : à vérifier dans le code (non lu dans cette passe).
20. **Guildes et PvP** : `06_plan_artistique_et_monde.md:41` et `:40` les présentent comme acquis (« Guildes présentes », « PvP en monde ouvert ») ; `todo_feuille_route.md:181` et `:179` les donnent comme décisions encore ouvertes (QO:29).
21. **Continents** : `06_plan_artistique_et_monde.md:31` (un continent tous les deux avancements) est présenté comme décidé ; `todo_feuille_route.md:183` (découpage en 5 continents, QO:19) est encore ouvert.
22. **Dépôt et commit** : `REPRISE_SESSION_LOCALE.md:7` dit « dernier commit 1b635ee » ; `PLAN_AUTONOME.md:22` dit « dépôt local sans commit » ; `todo_feuille_route.md:204` dit qu'aucun commit n'existe. Trois versions, à trancher.
24. **Boss et espèces retirées** : `boss_phases.md:69-87` et `:100` s'appuient sur `cerf_spectre`, `contremaitre_de_fer`, `cendrier_premier`, `wyrm_de_la_faille`, `statue_veilleuse`, `souvenir_du_premier_forgeron` comme adds ou boss. Or `10_SEUIL_DE_QUALITE.md` §5 les range dans les 11 espèces sans remplaçant. Le boss dépend donc d'espèces qui ne doivent pas être affichées sans nouveau modèle.
25. **Nombre de fichiers** : `INDEX.md:3` annonce 75 fichiers `docs/*.md` (au 18/12) ; ce lot en compte 47. Le registre ne couvre pas tous les fichiers du dossier. Son § « plan_directeur/ » et `feuille_de_route.md` (INDEX:11-16) n'existent pas dans ce lot : chemins à vérifier.
26. **Version du profil** : `INDEX.md:53` annonce le schéma version 7 ; `todo_design.md:118` dit version 6 (`DataSchema.lua:67`) ; `serveurs.md` dit version 1. Trois versions.
23. **Clé d'accès** : `REPRISE_SESSION_LOCALE.md:41` indique qu'une clé a été collée dans un chat et doit être révoquée par le créateur. Aucune valeur n'est recopiée ici. Point de sécurité, à faire vérifier.

## 6. Systèmes endormis, doublons, bugs cités (fichier:ligne)

- Deux systèmes de récolte actifs sur la même carte : `WorldService.setupHarvest` et `GatherService` (`coherence_systemes_2026-12-22.md:18`).
- Deux systèmes de fabrication : `CraftingService` et `ForgeService`. Cuisine et enchantement sont des modules sans service (`coherence_systemes_2026-12-22.md:19`).
- Dialogues : `DialogueTrees` inertes, `features.dialogue = false` (`coherence_systemes_2026-12-22.md:20`).
- Coffres sans effet dans la place (`coherence_systemes_2026-12-22.md:21`).
- Montures éteintes, palefrenier sans monture (`coherence_systemes_2026-12-22.md:22`).
- Échange sans écran : `TradeService`, `TradeController`, `TradeSession` (`coherence_systemes_2026-12-22.md:24`).
- Fonctions de stats par activité jamais appelées : `Stats.lua:185-193` (`todo_design` / `todo_feuille_route.md:94`).
- Achat de classe bloqué sur mobile : `ClassesPage.lua:126`.
- Tutoriel bloqué au « ramasser un butin » : corrigé dans le lot (`coherence_systemes_2026-12-22.md:8`).
- Risque de triche : `TutorialSignal` accepte un nom d'évènement quelconque du client, qui peut valider d'avance des étapes de tutoriel (525 XP au total) (`coherence_systemes_2026-12-22.md:48`). Non corrigé dans ce lot.
- Remote de montures déclarées nulle part : corrigé (`audit_nouveaux_services.md:104`).
- Position client utilisée pour les portées : ouvert (`audit_nouveaux_services.md:80`, M4).
- Annulation du profil après sauvegarde non confirmée : à valider (`audit_nouveaux_services.md:92`, M5).
- Erreur `ContentId 203785492` et `npc_mesh_missing` : `todo_feuille_route.md:177`.

## 7. Ce qui est lu et ce qui ne l'est pas

- **Lu en entier ou en partie, avec preuve** : `REPRISE_SESSION_LOCALE.md` (entier), `06_plan_artistique_et_monde.md` (lignes 1 à 57), `PLAN_AUTONOME.md` (1 à 30), `bible_ui.md` (100 à 179), `audit/todo_feuille_route.md` (161 à 215), `audit/todo_design.md` (78 à 132), `audit/coherence_systemes_2026-12-22.md` (1 à 50).
- **Titres seulement (grep `^#`)** : tous les autres fichiers du lot. Leur colonne État est donc **présumée** d'après le titre, pas prouvée.
- **Lus en entier dans la passe 2** : `INDEX.md` (130 lignes, daté du 18/12/2026, 75 fichiers), `boss_phases.md` (116 lignes), `bible_ui.md` (179 lignes, entier).
- **À lire en entier, pas fait** : `systeme_animations_combat.md` (546 lignes), `bible_monde.md` (291 lignes), `todo_animations_art.md` (194 lignes), `audit_butin.md`, `audit_nouveaux_services.md`, `coherence_systemes` (lignes 50 à 152), `PLAN_AUTONOME.md` (31 à 92), `06_plan_artistique_et_monde.md` (58 à 400).
- Les fichiers de `batiments/`, `animations/fiches_poses/`, et les autres audits : à lire en structure pour la version 2.

## 8. Ce qu'il ne faut pas faire avec ce lot

- `docs/refonte/` gagne en cas de conflit. Les contradictions du §5 doivent être tranchées par le créateur, pas par cette fiche.
- Ne pas réactiver `REPRISE_SESSION_LOCALE.md` : Rojo est proscrit par `.claude/CLAUDE.md`.
- Ne pas recopier les chiffres de ce lot dans le plan sans les revérifier : les mesures datent de décembre 2026.
