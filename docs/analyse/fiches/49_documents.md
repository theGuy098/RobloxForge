# Fiche lot 49 : documents de la refonte et suite

Lot 49, 33 fichiers (REGISTRE.csv lignes 1543 à 1575). Lus en entier : TRI_ET_ORDRE, VEGETATION (318 lignes), VEGETATION_ANALYSE, sources/BRIEF_CARTE_CREATEUR, refonte_carte_plan, regles_de_travail, regles_sous_agents, zones, voix_pnj, plus des extraits de rigs_fiches. Titres seulement (grep des `#`) : les 24 autres. Les deux JSON (`carte_orrevane.json`, `plan_val_daube.json`) ne sont pas ouverts (rôle seul). Aucune révélation d'histoire recopiée.

## 1. Chaque document : sujet, valable ?

| Document | Sujet | État |
|---|---|---|
| refonte/TRI_ET_ORDRE.md | tri de la refonte : garder, changer, ordre | **Valable, le plus récent (23 déc)**. Il commande sur les autres |
| refonte/VEGETATION.md | cahier des charges végétation et vent (créateur) | Valable. Précision du 24 déc prioritaire (feuilles plus petites, plus nombreuses) |
| refonte/VEGETATION_ANALYSE.md | analyse avant refonte de la végétation | Valable, mais contredit VEGETATION.md:6 (voir §3) |
| refonte/sources/BRIEF_CARTE_CREATEUR.md | brief créateur carte ouverte (texte d'origine) | Valable comme source. Taille annoncée 120×120 km |
| refonte_carte_plan.md | plan de finition monde et carte, 18 déc | **Dépassé en partie** par TRI (validations Studio et place reprises) |
| regles_de_travail.md | règles générales (données avant code, textes, original) | Valable en grande partie, mais nomme « Assistant Roblox » et des documents hors lot |
| regles_sous_agents.md | règles des sous-agents | **Partiellement dépassé** : chemins Utilisateur, « aucun commit Git », numéros de place |
| zones.md | zone de départ Valdrenne, 3072 studs | **Dépassé** (TRI §4 : place locale de 3 072 studs archivée ; TRI §6 : nouveau cadre) |
| voix_pnj.md | 315 répliques parlées, en attente d'envoi | Valable, en attente du créateur (envoi mp3, identifiants) |
| rigs_fiches.md | rigs des 38 monstres, outils | Valable ; reste Studio (lignes 41-42) |
| suggestions_version_finale.md | liste P0 à P2 (lignes 6-172) | Valable comme liste, sans statut à jour |
| reliques_endgame, serveurs, simulation_economie, social_integration, systeme_social, streaming_correctifs, succes_classements_reputation, tests_integration, touches_integration, tuto_ui_integration, tutoriel_et_quete_principale, ui_quetes_integration, urbanisme, verification_cablage, sync_studio, vfx_sfx/* (4), superpowers/plans/2026-12-13-combat-animations, docs/serveurs | titres seulement | Non vérifié : statut à donner par la fiche du domaine concerné |
| sync_studio.md | contrôle Studio du 13 déc | **Dépassé** : place et versions citées (61, 92) remplacées par TRI (252) |

## 2. Ce qu'on garde, change, jette

- **Garder** : TRI §4 « on garde tel quel » (lumière, ciel, eau, 80 arbres, 38 créatures, mobilier, 324 armes, 63 classes, matériaux, sauvegardes, anti-triche, tests). TRI_ET_ORDRE.md:39.
- **Garder et déplacer** : immeubles, maisons, chalets, guilde, outil VillePlan (TRI_ET_ORDRE.md:43-49).
- **Mettre en réserve** : 193 espèces, 48 classes, 8 anciens chapitres (TRI_ET_ORDRE.md:54-55).
- **Arrêter** : grande ville de Brèchemoulin, plans d'Anse et de Mareval (TRI_ET_ORDRE.md:58).
- **Changer** : vent (VEGETATION_ANALYSE.md:17 garder Wind.lua, étendre ; :18 piloter GlobalWind ; :24 remplacer VegetationController).
- **Jeter** : boules et cylindres de VegetationController (VEGETATION_ANALYSE.md:13, :24) ; buissons nature_premium (:26).
- **Ne pas jeter** : l'ancienne place (version 251) et sa copie (TRI_ET_ORDRE.md:71, :77).

## 3. Décisions du créateur (datées)

- 23 déc : place Orrevane vidée en version 252, repartir de zéro, enregistrée non publiée (TRI_ET_ORDRE.md:70).
- 23 déc : Rojo reste arrêté tant que le tri n'est pas fait (TRI_ET_ORDRE.md:73).
- 23 déc : rien publié, rien supprimé sans accord (TRI_ET_ORDRE.md:77).
- 23 déc : secret d'auteur, aucun nom ou texte ne révèle la voix avant l'heure (TRI_ET_ORDRE.md:78 ; regles_sous_agents.md:141). Nous ne le recopions pas.
- 24 déc : feuilles plus petites et plus nombreuses, troncs solides (VEGETATION.md:13).
- 27 déc : aucun modèle 3D fabriqué ici, on le prend sur GitHub ou on demande à Atelier (regles_sous_agents.md:144).
- Captures dans `docs/captures/<nom>/`, jpg 1 600 px (regles_sous_agents.md:143).

## 4. Ordre des travaux (TRI_ET_ORDRE.md:61-67)

1. Phase 0 : préparer (place vidée, matériaux, relief, marche aux bords, mesures sur téléphone).
2. Phase 1 : fondations (régions, profil 11, palette, menu, textes FR et EN, `tests/Liens.spec.lua`).
3. Phase 2 : zones d'essai, Val d'Aube d'abord.
4. Phase 3 : deux premières heures.
5. Puis le plan §25, avec accord entre chaque phase.
Parallèle : les 80 monstres restants, dans l'ordre des chapitres.

## 5. Promesses jamais tenues (encore ouvertes)

- TRI_ET_ORDRE.md:24-33 : blocages 3 à 10 du plan (effets de dialogue, StoryService, mort sans prix, PvP, donjons, boss de monde, partage de boss, armure) : **à faire**.
- refonte_carte_plan.md:7 : « Finir la refonte de la carte » n'existe dans aucune liste du dépôt. Le travail n'a pas de liste.
- refonte_carte_plan.md:44-45 : questions 46 et 50 toujours « en attente ».
- refonte_carte_plan.md:52 : validation Studio de falaises, points d'intérêt, minimap, météo, terrain : **jamais faite**.
- VEGETATION.md:25 et :135 : la direction de vent unique par zone n'est pas tenue dans le code (voir §6).
- voix_pnj.md:17 : envoi des mp3 et `assets.json` à faire par le créateur.
- rigs_fiches.md:41-42 : import Studio et Motor6D à faire.
- sync_studio.md:76 : corriger les 2 échecs PNJ connus (à reprendre).
- regles_sous_agents.md:91 : échecs connus (Apparence, Bestiary x2, DataSchema) sans statut.

## 6. Contradictions (fichier:ligne)

1. Taille de la carte : BRIEF_CARTE_CREATEUR.md:15 dit 120×120 km ; regles_sous_agents.md:65 dit « continent de 132 km » ; TRI_ET_ORDRE.md:14 dit ±128 000 studs ; zones.md:4 dit 3 072 studs provisoires.
2. Nom du monde : refonte_carte_plan.md:50 dit que `ContinentData` s'annonce « Valdrenne » alors que le brief et les règles disent Orrevane.
3. Vent : VEGETATION.md:6 dit `Wind.lua` « source unique » ; VEGETATION_ANALYSE.md:6-7 montre trois vents (`Wind.lua` pour Hazard seulement, `GlobalWind` fixe (7,0,3), sinus locaux). VEGETATION.md:135 exige un vent unique par zone : le code ne le fait pas.
4. Nombre d'agents : TRI_ET_ORDRE.md:79 dit « sept au plus » ; regles_sous_agents.md:3 dit « huit » ; regles_sous_agents.md:31 dit « onze ».
5. Longueur du rapport : regles_sous_agents.md:98 dit 60 lignes ; :142 dit 15 lignes. Le CLAUDE du projet demande 10 lignes.
6. Git : regles_sous_agents.md:10 dit « aucun commit Git » ; le dépôt a maintenant GitHub et des PR (CLAUDE.md racine). Chemins `C:\Users\Utilisateur` (regles_sous_agents.md:8, :47-48) : le poste actuel est `C:\Users\33608`.
7. Rojo : sync_studio.md:79 et risque 1 (:64) prévoient de connecter Rojo ; TRI_ET_ORDRE.md:73 dit qu'il reste arrêté. TRI est plus récent : il gagne.
8. Place : sync_studio.md:67 dit version 61 seule copie ; regles_sous_agents.md:49 cite place_v92 ; TRI_ET_ORDRE.md:55 cite 249 ; TRI_ET_ORDRE.md:70 dit 252 vide. Trois numéros pour une place.
9. Esquive : sync_studio.md:49 dit cooldown 1,2 s (Balance.lua:146) ; la feuille de route dit 0,7 s. Écart de 0,5 s, non tranché.
10. Budget téléphone : TRI_ET_ORDRE.md:21 dit que la place locale est déjà à la limite (670 000 à 1 220 000 triangles, budget 1 000 000). VEGETATION.md:10 garde le même budget.
11. Règles du type `regles_de_travail.md:12` : « Ne pas modifier l'existant » contredit la refonte qui remplace des systèmes (TRI). À préciser.

## 7. Risques et bugs vus (fichier:ligne)

- sync_studio.md:57-59 : `WeaponVisuals`, `MonsterVisuals`, `Brechemoulin`, `Workspace.World` n'ont aucune source dans le dépôt. La place est la seule copie. Risque de perte si on écrase la place.
- sync_studio.md:33 et :69 : un nom d'administrateur est codé en dur dans le client et dans l'ancien `NpcService`. Dépôt public : à signaler au pilote, non recopié ici.
- sync_studio.md:36 : deux gestionnaires du même remote `MapTeleport` si les deux versions coexistent.
- sync_studio.md:65 : travail combat, monstres, PNJ, arbres « non vérifié, interrompu ».
- VEGETATION_ANALYSE.md:6 et :13 : `VegetationController` pose une pièce par brin, contraire à VEGETATION.md:182 (pas de boucle par brin).
- VEGETATION_ANALYSE.md:10 : 80 arbres premium sans os, immobiles.
- rigs_fiches.md:37-40 : affectation automatique des pièces ; monstres 12 et 20 en rig minimal.
- touches_integration.md:67 : doublons de touches à arbitrer ; tests_integration.md:76 : bugs trouvés (non lus en détail).

## 8. Écarts avec le plan directeur et GUIDE_INTERFACES_ET_JEU.md

Non vérifié dans ce lot : GUIDE_INTERFACES_ET_JEU.md n'est pas dans le lot 49. Écarts visibles : TRI_ET_ORDRE.md:14 place la carte à ±128 000 studs et refonte_carte_plan.md:9-20 la pose encore sur 9 régions, sans le plan de 10 régions branché.

## 9. Pour le pilote

- Document à traiter en priorité : TRI_ET_ORDRE.md (le plus récent). Les autres valent comme détail, mais zones.md et sync_studio.md sont dépassés.
- À trancher par le créateur : taille exacte de la carte (120 ou 132 km), cooldown d'esquive (1,2 ou 0,7 s), nom de la monde (Orrevane).
- Mettre à jour regles_sous_agents.md (chemins, Git, nombre d'agents, longueur du rapport).
