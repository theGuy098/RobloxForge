# Index de la documentation (`docs/`)

Date : 2026-12-18. Table de tous les fichiers `docs/*.md` (75), classés par thème. Les sous-dossiers
(`docs/carte/`, `docs/monstres/`, `docs/rapports_agents/`, `docs/audit/`, etc.) ne sont pas listés ici sauf mention.
Les fichiers marqués *(généré)* sont produits par un script : ne pas les éditer à la main.

## 1. Pilotage, méthode et suivi

| Fichier | Description |
|---|---|
| `plan_directeur/PLAN_DIRECTEUR.md` | **À lire en premier.** Identité, histoire, villes, personnages, systèmes et leurs liens, ordre du travail. |
| `plan_directeur/REFONTE_CARTE.md` | Refonte du premier continent : régions, villes, routes, technique, contrôle. |
| `plan_directeur/QUESTIONS_REPONSES.md` | Les 116 réponses du créateur, source des décisions [R…]. |
| `plan_directeur/donnees/carte_orrevane.json` | Positions officielles de tous les lieux (script `simulations/carte/lieux.py`). |
| `regles_de_travail.md` | Règles de travail à lire avant toute tâche (méthode, ordre de lecture). |
| `feuille_de_route.md` | Tout ce qui reste à faire, à la date du 10/12/2026. |
| `prochaine_session.md` | Reprise de la session suivante (mise à jour du 13/12/2026). |
| `journal.md` | Journal chronologique des sessions et décisions. |
| `questions_ouvertes.md` | Questions ouvertes du créateur, avec proposition et statut. |
| `suggestions_version_finale.md` | Suggestions classées P0 à P3 pour une version finale jouable. |
| `plan_ajouts.md` | Ajouts au plan décidés avec le créateur (phase G : prototype gris). |
| `glossaire.md` | Glossaire des termes du jeu et de la méthode. |
| `installation.md` | Installation des outils (versions, vérification, statut). |
| `point_assistant_roblox.md` | Point complet pour l'Assistant Roblox : prompts à copier dans Studio, dans l'ordre. |
| `guide_validation_studio.md` | Checklist de validation dans Roblox Studio (drapeaux, mobile, points à valider). |
| `INDEX.md` | Ce fichier. |

## 2. Vision, monde et direction artistique

| Fichier | Description |
|---|---|
| `06_plan_artistique_et_monde.md` | Plan artistique et construction du monde, pour la session qui construit le jeu. |
| `07_rapport_p0.md` | Rapport de la phase P0 : audit technique et prototypes (chiffres non revérifiés). |
| `bible_monde.md` | Bible du monde d'Orrevane : lieux, ton, chiffres de distance (propositions). |
| `zones.md` | Zones de la région de départ et échelle retenue (1 stud = 1 mètre). |
| `histoire_principale.md` | Histoire principale, chapitres 1 à 6 (proposition à valider). |
| `references_visuelles.md` | Références visuelles d'un autre jeu, pour l'ambiance et l'interface (non affilié). |
| `direction_artistique.md` | Direction artistique provisoire : couleurs, matériaux, ambiance côtière. |
| `direction_audio.md` | Direction audio : pistes par état et par région, règles de transition, mixage. |
| `voix_pnj.md` | Répliques parlées des PNJ générées (315 répliques, types de voix). |
| `arbres.md` | Arbres et buissons générés par script (modèles Blender). |
| `brief_modelisation_carte.md` | Brief commun à tous les agents de modélisation Blender de la refonte de la carte. |
| `carte` | *(sous-dossier, non listé)* rapports d'échelle, de biomes et de plan. |

## 3. Design des systèmes et équilibrage

| Fichier | Description |
|---|---|
| `design_systemes.md` | Règles chiffrées des systèmes, à figer avant le code (source des nombres : `simulations/params.json`). |
| `bible_ui.md` | Bible de l'interface, décrite à partir du code (`Theme`, `PageManager`) avec contrastes WCAG. |
| `progression.md` | Niveaux, XP et statistiques (phase 4) : où est quoi et comment vérifier. |
| `classes.md` | Classes et livres (63 classes, tirage de rareté). |
| `profil_joueur.md` | Profil joueur sauvegardé, schéma version 7 (`DataSchema.lua`). |
| `serveurs.md` | Serveurs, sessions et persistance (phase 3). |
| `economie.md` | Économie : monnaie (l'Écu), sources et puits, taxes, points **[À VALIDER]**. |
| `simulation_economie.md` | *(généré)* Simulation économique sur 1 000 joueurs et 30 jours. |
| `equilibrage.md` | *(généré)* Simulation d'équilibrage du combat (`BalanceSim`). |
| `equilibrage_correction.md` | Table de correction d'équilibrage (`BalanceTuning.lua`), généré par script. |
| `audit_butin.md` | *(généré + analyse manuelle)* Audit du butin : pitié, monstres de haut niveau sans matériaux. |
| `gameplay_divers.md` | Verrouillage de cible, montures, planeur, outils d'administration (logique pure). |
| `metiers_enchantements.md` | Métiers : enchantements, cuisine et alchimie, maîtrise de forge. |
| `succes_classements_reputation.md` | Succès, classements et réputation (logique pure, tests Lune). |
| `maison_atelier_poi.md` | Maison personnelle, coffre et points d'intérêt supplémentaires. |
| `personnage_interface.md` | Création, comparaison, tableau de bord, mannequin et spectateur du personnage. |
| `systeme_social.md` | Système social : groupes, guildes et chat (logique et réglages, non branché). |
| `donjons_evenements.md` | Donjons instanciés, boss mondiaux planifiés, événements saisonniers (logique pure). |
| `boss_phases.md` | Boss multi-phases, télégraphie et mise à l'échelle au nombre de joueurs. |
| `falaises_et_grottes.md` | Parois de falaise et ambiance des grottes (suggestions 42 et 43). |
| `monde_cycle_meteo.md` | Cycle jour/nuit, météo par région et zones de danger. |
| `pnj_vie_dialogues.md` | Vie des PNJ : dialogues à embranchements, emplois du temps, journal de lore. |
| `tutoriel_et_quete_principale.md` | Tutoriel guidé, quête principale (prologue) et journal de quêtes. |
| `cinematiques.md` | Cinématiques légères à caméra scriptée (4 villes, 12 boss). |
| `monetisation_ethique.md` | Principes de monétisation éthique (proposition, rien n'est en vente). |

## 4. Monstres, armures et art (pipeline)

| Fichier | Description |
|---|---|
| `art_pipeline.md` | Pipeline artistique (phase A) : état des outils, méthode, plan. |
| `armures_meshpart.md` | Armures : utiliser les maillages `.glb` (chemin MeshPart) et son dépannage. |
| `monstres_modeles.md` | Modèles 3D des monstres : chargement par zone (suggestion 88). |
| `quadrupedes_decoupage.md` | Découpe de `quadrupedes.glb` en fichiers envoyables (moins de 8 Mo). |
| `quadrupedes_integration.md` | Intégration des quadrupèdes découpés dans le chargeur de modèles. |
| `assets_registre.md` | *(généré)* Registre des identifiants d'assets et anomalies, sans aucune clé. |

## 5. Intégration (lots à brancher par l'orchestrateur)

Ces documents décrivent des modules écrits et testés sous Lune, **non branchés** ou branchés derrière un drapeau.

| Fichier | Description |
|---|---|
| `anticheat_integration.md` | Plafond de vitesse par joueur et administration (détecteur en observation, `ENFORCE = false`). |
| `boss_integration.md` | Phases et télégraphes de boss, désactivés par défaut (drapeau `bossTelegraph`). |
| `cinematiques_integration.md` | Branchement des cinématiques (drapeau `cinematics`). |
| `dialogues_integration.md` | Conversations à embranchements (drapeau `dialogue`). |
| `ecrans_integration.md` | Écrans client : panneau de réglages et écran de chargement (drapeaux `settingsScreen`, `loadingScreen`). |
| `evenements_jeu.md` | Hub `GameEvents` qui relaie les faits de jeu vers quêtes et succès. |
| `monetisation_integration.md` | `PurchaseService`, profil et passe de saison : branché, désactivé (drapeau `monetisation`). |
| `quetes_integration.md` | Couche serveur, client et branchements du tutoriel et de la quête principale (drapeau `quests`). |
| `recompenses_integration.md` | Récompense quotidienne, succès et réputation (drapeau `rewards`). |
| `social_integration.md` | Groupes et chat filtré (drapeau `social`). |
| `ui_quetes_integration.md` | Panneaux de quêtes, de succès et de récompense (client). |
| `tests_integration.md` | Tests d'intégration « simulation de joueur » (modules purs sur vraies données). |
| `persistance_flush.md` | `DataService.flush(player)` : sauvegarde immédiate d'un profil (achats). |

## 6. Studio, publication, performance et exploitation

| Fichier | Description |
|---|---|
| `sync_studio.md` | Comparaison de la place Studio avec le dépôt, risques et marche à suivre avant Rojo. |
| `publication_mobile.md` | Publier le jeu et l'essayer sur téléphone (option A ordinateur, option B sans ordinateur). |
| `diagnostic_mobile.md` | Overlay de diagnostic sur téléphone : ouverture, lecture, limites. |
| `performance_mobile.md` | Cibles de performance, budgets par préréglage de qualité, mesures à faire dans Studio. |
| `localisation.md` | Localisation FR et EN : routage de `Strings.get`, langue par défaut. |
| `audit_remotes.md` | Audit en lecture seule des 60 remotes et de leurs gardes. |
| `open_cloud.md` | Guide pas à pas pour connecter Roblox Open Cloud (sans jamais exposer de clé). |
| `live_ops.md` | Exploitation après la sortie : calendrier, procédure de publication, indicateurs, ce qui n'est pas branché. |

## 7. Conformité, légal et sécurité

| Fichier | Description |
|---|---|
| `conformite_roblox.md` | Checklist de conformité Roblox (âge, achats, voix IA, mineurs). Aide de travail, pas un avis juridique. |
| `mentions_legales.md` | Crédits, outils utilisés, liste de contrôle des licences et texte type. Aide de travail. |

## 8. Journal de rapports

Les rapports détaillés de chaque tâche d'agent sont dans `docs/rapports_agents/` (un fichier par tâche, par exemple
`W5_T2_butin.md`, `W11_T5_anticheat.md`). Ils listent les fichiers touchés, les lignes de branchement et les limites.
