# Inventaire : histoire, quêtes, donjons, boss, PNJ

Lecture seule du dépôt. Sources : `docs/refonte/PLAN_DIRECTEUR.md` §5, 9, 12, 13, `docs/chantiers/histoire.md`, `docs/reprise/branchement/{histoire,parcours,boss}.md`, `src/server/histoire`, `src/server/donjons`, `src/shared/data`, `tests`.
Vérifié : présence des identifiants par `grep` dans `src/` et `tests/`. Non vérifié : rendu en jeu, Studio, équilibrage, contenu des chapitres 4 à 8 en cours d'écriture par d'autres agents.

## Contrat 1 : écrire un nouveau chapitre (modèle `Chapitre3.lua`)

1. Fichier `src/server/histoire/ChapitreN.lua` (côté serveur : c'est le secret d'auteur). En-tête `--!nocheck`, commentaire « SECRET D'AUTEUR ».
2. Le module renvoie une table : `chapter = {id="cN", title={fr,en}}`, `quests`, `scenes`, `noms`, `centres`, `gens`, `points`, `reperes`. `postes` est optionnel.
3. Quête : `{id="cN_MM", title={fr,en}, level, objectives={...}, reward={xp, ecus}}`, dans l'ordre de jeu.
4. Objectif : `{type, target, label={fr,en}, scene?, path?, standIn?, lien?, when?}`. `type` doit appartenir à `StoryFlow.TYPES` : talk, reach, kill, gather, craft, deliver, forge, choose, class, escort, useMark, rest, interact, dungeon. Les types `clue` et `project` proposés au §5.2 du plan n'existent pas encore.
5. Objectif `dungeon` : `target` doit être dans `StoryFlow.DUNGEONS` (`cave_qui_respire`, `souterrains_de_la_sylve`, `galeries_du_phare`). Sinon un `standIn` est obligatoire (`Chapitre3.lua:151-153`), faute de quoi la quête n'est jamais prête (`StoryFlow.lua`, `linked`).
6. Objectif `escort` : `path` obligatoire (liste de repères).
7. Scène : `scenes[id] = {at, who, lines = {a = {fr, en, next? | choices?}, ...}}`. Une réplique ≤ 160 caractères (règle du plan §5.2).
8. Choix : objectif `choose` dont `target` = nom d'un drapeau. Ce drapeau doit être déclaré dans `src/server/histoire/Drapeaux.lua` : `{values, writtenIn, readIn}`. Les `when` relisent `flag:x=valeur` ou `!flag:x=valeur`.
9. Enregistrement : dans `src/server/histoire/Chapitre2Recit.lua`, ajouter `require` dans les deux branches (`game` et CLI), puis ajouter le module à la liste `{ Chapitre2, Chapitre3 }` de `assemble()` (vers la ligne 33).
10. `src/server/histoire/Suite.lua` : `RecitComplet.complete` ignore déjà les chapitres et quêtes écrits. Retirer leur squelette reste la convention (`docs/chantiers/histoire.md`), mais ce n'est pas obligatoire.
11. Personnages : `person(id, place, name, title, x, z, female, fr, en, deplace?)`. `place` doit exister dans `centres` (copiés dans `Lieux.centres` par `Chapitre2Recit`).
12. Secret : aucun titre de la suite ne doit apparaître dans `Histoire.fr` (`tests/HistoireRecit.spec.lua:369`).
13. Tests : `tests/ChapitreN.spec.lua` sur le modèle de `tests/Chapitre3.spec.lua` (structure, monde, textes et secret). Étendre `tests/HistoireSimulation.spec.lua:486`, qui attend encore `"c0,c1,c2,c3"`. Lancer `lune run tools/lune/run_tests --seulement ChapitreN`.
14. Positions : repères de `docs/refonte/donnees/carte_orrevane.json`, jamais vus en place dans Studio.
15. Rien n'est envoyé au client avant l'heure : `Chapitre2Recit.scene` traduit les scènes côté serveur.

## Contrat 2 : ajouter un donjon (modèle `GaleriesDuPhare.lua`)

1. Fichier `src/server/donjons/NomDuDonjon.lua`, table : `id`, `nameKey`, `region`, `place`, `chapter`, `levelMin`, `levelMax`, `theme`, `texts{action,object,enigme,indice}`, `look`, `breath{inspire,retient,expire,repos,push}`, `story` (ordre de la première visite).
2. Salles : `room(id, kind, w, d, h, more?)` et vagues `vague(espèce, effectif)`, `cercle(rayon, ancre, dz, délai)`.
3. Enregistrement serveur : `DungeonService.lua:22-23` (`require`) et `:97-98` (`all`, `defs`).
4. Ouverture histoire : `StoryFlow.DUNGEONS` (id → niveau requis), à tenir égal à `levelMin` (`tests/ParcoursTranche`).
5. Entrée : `src/server/donjons/DungeonEntrees.lua` (`lieu` définitif, `attente` provisoire).
6. Données partagées : `src/shared/data/DungeonData.lua` (nom, fiche client). Le client ne reçoit pas la suite.
7. Fiche de conception : `src/server/donjons/DungeonFiches.lua` (boss, énigme, voie).
8. Tests : `tests/DungeonRegles`, `DungeonSimulation`, `DungeonService`, `ParcoursTranche`.
9. Quand il existe, la quête émet `GameEvents.emit(player, "dungeonCleared", {target=id})` puis retire son `standIn` (`docs/chantiers/histoire.md`, point 4).

## Tableau

| quoi | source | état | preuve | taille |
|---|---|---|---|---|
| Ch. 2, 8 quêtes, 21 scènes | `src/server/histoire/Chapitre2.lua:1` | écrit, branché | `Chapitre2Recit.lua` ; `tests/Chapitre2.spec.lua` | 980 l |
| Ch. 3, 8 quêtes, 15 scènes | `src/server/histoire/Chapitre3.lua:1` | écrit, branché | `tests/Chapitre3.spec.lua` | 793 l |
| Ch. 4, squelette c4_01 à c4_08 | `src/server/histoire/Suite.lua:189-238` | squelette, en cours (autres agents) | `Suite.lua` ; cible `kourgane` ≠ id `kourgane_du_premier_khan` (ligne 228) | 642 l (Suite) |
| Ch. 5, squelette c5_01 à c5_08 | `src/server/histoire/Suite.lua:246` | squelette, en cours | idem | idem |
| Ch. 6, squelette c6_01 à c6_08 | `src/server/histoire/Suite.lua:311` | squelette, en cours | idem | idem |
| Ch. 7, squelette c7_01 à c7_10 | `src/server/histoire/Suite.lua:423` | squelette, en cours | idem | idem |
| Ch. 8, squelette c8_01 à c8_12 | `src/server/histoire/Suite.lua:500` | squelette, en cours | `c8_07` cible `crypte` ≠ id `crypte_des_trois_couronnes` (ligne 565) | idem |
| Ancien récit, 8 chapitres « Brume-Noire, Cruxmont… » | `docs/histoire_principale.md` | périmé, contredit le plan | plan §5.3 remplace ces chapitres | 216 l |
| Donjon Cave qui respire (ch. 0) | `src/shared/data/donjons/CaveQuiRespire.lua` ; `DungeonService.lua:97` | jouable | seul plan partagé | 322 l |
| Donjon Souterrains de la Sylve (ch. 1) | `src/server/donjons/SouterrainsDeLaSylve.lua` | jouable côté serveur | `DungeonService.lua:97` ; `StoryFlow.DUNGEONS` | 312 l |
| Donjon Galeries du Phare (ch. 2) | `src/server/donjons/GaleriesDuPhare.lua` | jouable côté serveur | `DungeonService.lua:97` ; `StoryFlow.DUNGEONS` | 314 l |
| Marais des Noyés (ch. 3) | `DungeonFiches.lua:71` ; `Chapitre3.lua:151` | fiche seule, standIn | absent de `DungeonService` | fiche |
| Kourgane du Premier Khan (ch. 4) | `DungeonFiches.lua:90` ; `Suite.lua:228` | fiche seule, pas de standIn | id d'étape ≠ id de fiche | fiche |
| Archives ensablées (ch. 5) | `DungeonFiches.lua:112` ; `Suite.lua:293` | fiche seule, pas de standIn | ids concordants | fiche |
| Col gelé (ch. 6) | `DungeonFiches.lua:131` ; `Suite.lua:327` | fiche seule, pas de standIn | ids concordants | fiche |
| Temple-Colosse (ch. 7) | `DungeonFiches.lua:154` ; `Suite.lua:451` | fiche seule, pas de standIn | ids concordants | fiche |
| Faille d'Ardent (ch. 7) | `DungeonFiches.lua:173` ; `Suite.lua:465` | fiche seule, pas de standIn | ids concordants | fiche |
| Enclume fendue (ch. 8) | `DungeonFiches.lua:192` ; `Suite.lua:525` | fiche seule, pas de standIn | ids concordants | fiche |
| Crypte des trois couronnes (ch. 8) | `DungeonFiches.lua:214` ; `Suite.lua:565` | fiche seule, pas de standIn | cible ≠ id | fiche |
| Impasse de `StoryFlow.DUNGEONS` | `src/shared/logic/StoryFlow.lua` (`linked`) | risque | un donjon hors des 3 ids, sans standIn, ne se valide jamais | - |
| 12 boss anciens avec phases | `src/shared/data/BossPhaseData.lua:161` | données présentes | ids : vieux_crabe_roi, cerf_blanc_des_brumes, mere_des_noyes, archiviste_desseche, gardien_du_col_glace, cendrier_premier, souvenir_du_premier_forgeron, meunier_fendu, contremaitre_de_fer, matriarche_des_galeries, wyrm_de_la_faille, statue_veilleuse | 457 l |
| Boss de donjon nouveaux, sans phase | `src/shared/data/monstres/rigs_fiches_attribution.lua` | fiche rig seule | rongeur_gris_creme (aussi dans CaveQuiRespire), rhinoceros_corne_or, ours_polaire_lune, golem_pierre_bleu, cerbere_couronne | - |
| Boss de monde (7) et Galerie murée, Bibliothèque (4) | `rigs_fiches_attribution.lua` | fiche rig seule, aucune phase | djinn_soleil_noir, dragon_lune_orange, baleine_navire_squelette, oni_tambours, dragon_sakura_blanc, trex_rouge_flamme, baleine_navire_etoile ; golem_duo_noir_blanc, chauve_souris_geode, golem_livre_rose, mage_horloge | - |
| Gardien de la forge (c8_09) et Gardien de la Réserve (c5_04) | `Suite.lua:587` | aucune donnée | 0 occurrence hors Suite | - |
| 40 rôles, catégorie « écrit » (14) | `Gens.lua:45,60,75,92-94` ; `NpcRolesData.lua:23,49,62` ; `Chapitre2.lua:871,883,924` ; `Chapitre3.lua:692,704` ; `NpcData.lua:381` | donnée et scène | val_daube_forgeron, val_daube_doyenne, val_daube_nils, brechemoulin_habitant, brechemoulin_donneur, brechemoulin_passeur, tour_commandante, aureval_personne, port_de_mareval_marchand, port_de_mareval_passeur, port_de_mareval_pecheuse, anse_aux_mouettes_forgeron, croquevase_habitant, croquevase_donneur | - |
| 40 rôles, « partiel » (9) | `DialogueTrees.lua:547,634,21,802` ; `Chapitre1.lua:27,99,111,242` ; `NpcRolesData.lua:36` | dialogue ou scène seule | aureval_donneur, aureval_marchand, tour_greffiere (cible seule), tour_cuisinier (sans dialogue), hautepine_habitant, hautepine_donneur, anse_aux_mouettes_maitre_guilde, vigile_sur_neige_donneur, cathedrale_prevot | - |
| 40 rôles, « ancien monde seulement » (8) | `NpcData.lua`, `StoryChapters.lua`, `SideQuestData.lua` | ancien système | aureval_habitant (Verane), aureval_passeur (Ilda), hautepine_marchand (Osvin), cantelame_habitant, cantelame_donneur (Sef Alir), vigile_sur_neige_habitant (Lunne), cruxmont_habitant (Oda), brasillon_donneur (Kolven) | - |
| 40 rôles, « aucune donnée » (9) | grep `src/` : 0 occurrence | à écrire | aureval_relieur, aureval_copiste (Anatole), selvent_khane, selvent_dresseur, selvent_conteuse, cathedrale_primat, cathedrale_sonneur, feuillancre_encriere, dernier_feu_veuve | - |
| Prénoms réservés dans les passants (plan §9) | `src/shared/data/NpcLines.lua` | déjà corrigé | 0 occurrence de Ysaline, Séverin, Ombeline | - |
| Quêtes annexes (50) | `src/shared/data/SideQuestData.lua` | ancien monde, non vérifié contre la nouvelle carte | ids par région : breche_*, mareval_*, anse_*, salines_*, cantelame_* | 677 l |

## Points à signaler

- Chapitres 4 à 8 : aucun texte de scène ; seul le squelette de `Suite.lua` existe. Deux cibles de donjon ne correspondent pas à leur fiche (`kourgane`, `crypte`), et sept étapes de donjon des chapitres 4 à 8 n'ont pas de `standIn` : la progression bloquerait à la première tentative.
- Les donjons « fiche seule » (8 sur 10) ne sont ni dans `DungeonService`, ni dans `StoryFlow.DUNGEONS`.
- Les 13 boss nouveaux n'ont aucune phase (`BossPhaseData` ne couvre que 12 anciens boss).
- Les 40 rôles : 14 écrits, 9 partiels, 8 de l'ancien monde, 9 sans aucune donnée.
