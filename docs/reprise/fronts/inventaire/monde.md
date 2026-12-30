# Inventaire du monde : villes, régions, sons (30 décembre 2026)

Lecture seule. Sources : `docs/reprise/05_CARTE.md`, `docs/plans_villes/`, `docs/refonte/REFONTE_CARTE.md`, `PLAN_DIRECTEUR.md` §7, §16, §19, §20.6, `docs/reprise/branchement/`, `docs/chantiers/A_FAIRE_DANS_STUDIO.md`, puis `tools/`, `art/export/` et `src/shared/data/`.

**Constat qui change la lecture** : `docs/plans_villes/ASSETS_MANQUANTS.md` dit « à faire » pour 28 + 26 + 26 + 27 + 17 modèles (Hautépine, Croquevase, Selvent, Cantelame, Dernier-Feu, Feuillancre). Or chacun de ces noms existe sur disque en GLB, et les six dossiers ont un `controle_studio.json` sans erreur. Le document est périmé, ou les fichiers ne sont pas ce qu'il dit. À trancher avant de lancer des modèles.

## Tableau par ville (14)

Légende : plan = fichier de plan ; pose = script de pose ; modèles = noms planifiés trouvés sur disque ; services = `ServicesVilleData` (coffre, passeur, poste) ; habitants non vérifiés.

| Ville (x, z) | Plan | Script de pose | Modèles | Services | État (preuve) |
|---|---|---|---|---|---|
| Auréval (-1000, -1000) | `envoi/aureval/plan_*.json` (6) | `tools/studio/villes/aureval_pose.luau` | `carte/aureval_portes` 49 GLB, non comparés à une liste | oui, « décalages inventés » | Porte sud à reprendre (y 193), col à tailler, immeubles `ville_*` à réparer (05_CARTE) |
| Val d'Aube (-250, 7150) | `docs/refonte/donnees/plan_val_daube.json` | non vérifié | `carte/val_daube_village` 114 GLB | oui, poste « inventé » | en jeu partiellement (pilote, branchements `monstresVal`, `habitantsVal`) |
| Brèchemoulin (-2950, 5050) | `docs/plans_villes/brechemoulin/poses.txt` (27 poses) | `poser.luau` présent | `carte/brechemoulin`, non compté | oui | prêt à poser ; lots `brm_5` à `brm_10` préparés, envois en attente (brechemoulin.md) |
| Hautépine (-1000, -10750) | `plan.json` (« rien n'est posé ») | `poser.luau` + `pose.json` | 28/28 sur disque (24 dans `carte/hautepine`, 4 dans `arbres_villes`), contrôle 0 erreur | oui | plan accepté, 356 poses ; lots `hautepine_1` à `_7` dans `envoi/pose` ; une autre session y travaille (CONSIGNE_AGENTS) |
| Port-de-Mareval (-27450, 1000) | `envoi/cote/mareval_plan.json` (400 poses, 68 modèles) | `tools/studio/villes/cote_poseur.luau` (partagé avec l'Anse) | 68/68 sur disque | oui | posée en ligne, finitions ouvertes (05_CARTE) ; aucun repère visible (REFONTE) |
| Anse-aux-Mouettes (-25300, 11950) | `envoi/cote/anse_plan.json` (51 poses, 16 modèles) | `cote_poseur.luau` | 16/16 sur disque | oui, coffre et poste « inventés » | modèles à réparer (05_CARTE) |
| Croquevase (17250, 16600) | `plan.json` (rien posé) | aucun | 26/26 sur disque, contrôle 0 erreur | oui | canaux à creuser, terrain figé : prévenir le créateur (05_CARTE) |
| Selvent (-15000, 11750) | `plan.json` | aucun | 26/26 sur disque (`mat_des_rubans` dans `reperes_villes`), contrôle 0 erreur | oui | aucun repère visible (REFONTE) |
| Cantelame (-1500, 20300) | `plan.json` | aucun | 27/27, contrôle 0 erreur | oui | 26 modèles repris (05_CARTE) |
| Vigile-sur-Neige (5850, -21900) | `envoi/nord/vigile_plan.json` (120 poses, 15 modèles) + relief | aucun `.luau` | 15/15 sur disque | oui | plan accepté (05_CARTE) ; lots `nord_1` à `nord_3` dans `envoi/pose` (non posés) |
| Feuillancre (24700, -8250) | `plan.json` | aucun | 28/28, contrôle 0 erreur | oui | halle sur plancher à 52 studs non bâti (`ServicesVilleData`) |
| Cruxmont (16700, -4850) | **aucun plan** (« aucun plan de Cruxmont ») | aucun | 11 GLB préfixés dans `braise_cruxmont` | oui, « inventé » | modèles à réparer ; plan à faire |
| Brasillon (13700, 8350) | `envoi/braise/brasillon_plan.json` (138 poses, 21 modèles) | aucun `.luau` (`braise_plan.py` côté outils) | 21/21 sur disque | oui | plan accepté ; lots `braise_1` à `_4` dans `envoi/pose` (non posés) |
| Dernier-Feu (-9650, -9150) | `plan.json` | aucun | 17/17, contrôle 0 erreur | oui | rien posé |

Lecture : les modèles existent presque partout. Ce qui manque surtout, c'est la pose (scripts), l'envoi des lots vers Roblox, et le plan de Cruxmont.

## Tableau par région (10)

Source : `RegionMap.lua` (ids), `ReperesMonstresData`, `ReperesMonstresRoutes`, `GatherRegions`, `PecheData`, `HazardData`, `MusicData`.

| Région | Repaires | Récolte | Pêche | Règle | Musique |
|---|---|---|---|---|---|
| Val d'Aube (1-20) | oui (`ReperesMonstresData`) | oui | oui | aucune (voulue) | piste `rives` (ancien id), aucun fichier |
| Marches Sylvestres (15-40) | route Hautépine seulement | oui (4 arbres) | non prévue dans la fiche | brume (oui) | `sylve_grise`, aucun fichier |
| Côte des Brisants (20-50) | non (autre session, CONSIGNE_AGENTS) | non | non | marées (oui) | aucune piste (pas d'ancien id) |
| Basses-Fanges (35-65) | non (autre session) | non | non | vase (oui) | `brume_noire`, aucun fichier |
| Steppes d'Ocre (45-80) | non | non | non | vent (oui) | `champs_de_sel`, aucun fichier |
| Mer de Sable (70-105) | non | non | non | chaleur (oui) | `sablerune`, aucun fichier |
| Couronne Blanche (90-135) | non | non | non | froid (oui) | `couronne_blanche`, aucun fichier |
| Verte Démesure (100-140) | non | non | non | hauteur (oui) | `col_noir`, aucun fichier |
| Terres de Braise (120-165) | non | non | non | air brûlant (oui) | `cendres_vives`, aucun fichier |
| Confins Brisés (160-200) | non | non | non | fractures (oui) | `antique_couronne`, aucun fichier |

Constat : les pistes de `MusicData.exploration` portent les anciens identifiants du continent (`ContinentData`, 22 ids), pas les dix régions de la refonte. Seules `Val d'Aube` et `Marches Sylvestres` ont une récolte. Aucune pêche hors du Val.

## Sons

- `AudioAssets.lua` déclare 53 sons (33 fichiers et actions, 20 pas). Les 53 `.ogg` existent dans `art/export/audio/` : **0 sans fichier**. Mais `AudioAssets.ids` est vide : **0 envoyé** à Roblox.
- Bandes : `bande_pas`, `bande_metier`, `bande_cloches` présentes.
- Musique : `musique_jour`, `musique_nuit`, `musique_combat`, `musique_cave` présentes en `.ogg`, toutes sans identifiant. Les 9 pistes d'exploration de `MusicData` n'ont **aucun fichier**.
- `SfxData` : 41 sons Roblox réels (`rbxassetid`) et 4 intégrés, rien à envoyer.

## Liste des manques (triée, ≤ 60 lignes)

| Quoi | Source | État | Preuve | Taille |
|---|---|---|---|---|
| Plan de Cruxmont | `ServicesVilleData` « aucun plan » | absent | pas de `plan.json` ni `envoi` | 1 ville |
| Script de pose Croquevase, Selvent, Cantelame, Feuillancre, Dernier-Feu, Mareval-Anse (déjà `cote_poseur.luau`) | `docs/plans_villes/*` | absent | pas de `poser.luau` | 5 scripts |
| Pose Vigile-sur-Neige et Brasillon | 05_CARTE | lots présents, pose non faite | `nord_1` à `_3`, `braise_1` à `_4` | 7 lots |
| Envoi lots Brèchemoulin `brm_2`, `brm_3`, `brm_4`, `brm_6`, `brm_10` | brechemoulin.md | en attente | pas encore envoyés | 5 lots |
| Envoi lots `brm_5` à `brm_9` (préparés) | brechemoulin.md | prêts, non envoyés | fichiers `.json` seulement | 5 lots |
| Pose Hautépine (356 poses) | 05_CARTE | plan accepté, non posé | `poser.luau` présent | 356 poses |
| Canaux de Croquevase | 05_CARTE | terrain figé, à prévenir | — | 1 chantier |
| Porte sud d'Auréval, col | 05_CARTE | à tailler | — | 2 points |
| Repères visibles Port-de-Mareval, Selvent | REFONTE §5.1 | « aucun », à corriger | — | 2 villes |
| Pistes musicales des 10 régions | `MusicData.exploration` | anciens ids, 0 fichier | liste ci-dessus | 10 pistes |
| Identifiants Roblox des 4 musiques | `MusicData`, musique.md | non envoyés | `AudioAssets.ids` vide | 4 pistes |
| Identifiants Roblox des 53 sons | `AudioAssets.lua` | non envoyés | `ids` vide | 53 sons |
| Repaires Côte et Basses-Fanges | CONSIGNE_AGENTS | en cours par une autre session | — | 2 régions |
| Repaires des 7 autres régions | REFONTE §6 | absents | `ReperesMonstresData` n'a que `val_d_aube` | 7 régions |
| Récolte Côte, Fanges, Steppes, Mer, Couronne, Verte, Braise, Confins | `GatherRegions` | absente | 2 régions seulement | 8 régions |
| Pêche hors Val d'Aube | `PecheData` | absente | 1 région | 9 régions |
| Faune d'ambiance hors Val | `FauneRegionData` | absente | `val_d_aube` seul | 9 régions |
| Modèles Cruxmont à réparer | 05_CARTE | à reprendre | — | 11 GLB |
| Modèles Anse-aux-Mouettes à réparer | 05_CARTE | à reprendre | — | 33 GLB |
| ASSETS_MANQUANTS à corriger | `docs/plans_villes/ASSETS_MANQUANTS.md` | périmé | fichiers présents | 6 listes |

## Non vérifié

- Nombre de modèles planifiés pour Auréval et Brèchemoulin (listes non rapprochées ; Vigile, Brasillon, Anse, Mareval sont vérifiés, voir tableau).
- Habitants et PNJ par ville (`NpcData`, `Gens.lua`) : non comptés.
- Aucun test Studio, aucune écoute des sons.
