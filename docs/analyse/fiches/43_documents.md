# Fiche 43 : documents

Lot : 59 entrées de `docs/analyse/REGISTRE.csv` (lignes 1228 à 1286). Lu en entier : les 44 notes de `docs/chantiers/`, `suivi_3d.json`, les 13 notes de `docs/` racine. Inventaires JSON : structure seulement.

Règle de conflit appliquée : `docs/refonte/` gagne. Aucun fichier de `docs/refonte/` n'a encore été lu dans ce lot.

## 1. Documents lus, état (encore valable / dépassé / contredit)

### docs/chantiers (3D, par script Blender ; rien testé dans Roblox Studio sauf mention)
- `SUIVI_3D.md` (généré depuis `suivi_3d.json`, ne pas éditer) : suivi des lots. Valable, mais contredit par les notes de lot (voir section 4).
- `suivi_3d.json` : valable comme état machine. Contredit sur 4 lots (section 4).
- `arbres_cote_givre.md`, `arbres_regions.md`, `arbres_villes.md`, `buissons_pre.md`, `coniferes.md`, `plantes_pre.md` : valables, « terminé côté Blender, rien vu dans Roblox ».
- `archives_ensablees.md` : valable. Dit « fait le 27 décembre », reste l'essai Studio. Absent de SUIVI_3D.
- `aureval_portes.md` : valable. Porte sud, muraille, lot 4 faits. La halle reste à faire. Problème de route (section 3).
- `bestiaire_marches_a.md`, `bestiaire_marches_b.md` : valables. Sylvain fini, lynx fini, hibou et sanglier pas finis.
- `braise_cruxmont.md` : valable. Lot 1 exporté et regardé. Pas importé.
- `brechemoulin.md` : valable. Lots 1 à 5 livrés, non importés.
- `cantelame.md` : valable (lots 1 et 2). Lots 3 et 4 dans la même note : valables.
- `consommables.md` : valable. Contient un défaut de données non corrigé (section 3).
- `cote_port.md` : valable pour le lot 1 seul. Lots 2 à 6 « en cours / reste » : contredit par SUIVI (section 4).
- `couronne_confins.md` : valable. Lots 1 et 2 livrés. Lots 3 à 6 « en pause ».
- `crime_pvp.md` : valable comme règles pures. Dit « rien ne tourne », pas de service. Dépend de décisions du créateur (section 2).
- `croquevase.md` : valable. 20 GLB, rien vu dans Studio.
- `dernier_feu.md` : valable. Lots 1 et 2 livrés.
- `feuillancre.md` : valable. Lots 1 à 3 livrés. Restent priorités 2 et 3.
- `hautepine.md` : valable mais contradictoire en interne : ligne 52-53 « Reste : lot 3, lot 4 » est périmé ; ligne 61 dit lots 3 et 4 faits le 27/12. Garder la ligne 61.
- `histoire.md` : valable. Contradiction interne (section 4).
- `interfaces.md` : valable. Actif sans drapeau et drapeaux coupés listés. Ne doit pas être branché avant essai.
- `mareval_ville.md` : valable (lots A et B).
- `mobilier_ville.md` : valable, 26 modèles.
- `monde_vivant.md` : valable. Rien branché. Les lignes de branchement sont exactes à lire, avec 5 drapeaux à `false`.
- `navires.md` : valable, 7 modèles.
- `ouvrages.md` : valable, 13 pièces.
- `plans_villes.md` : valable comme feuille de route. Présente 6 plans faits par Atelier et 8 plans attendus de Studio.
- `ponts_route.md` : valable, 20 modèles.
- `profil_objets.md` : valable. Profil v11, mort, atelier, butin. Branchements en attente.
- `reperes_villes.md` : valable.
- `rochers_regions.md` : valable.
- `ruines_champs.md` : valable, 24 modèles.
- `selvent.md` : valable. Ne cite pas les lots 3 et 4 en détail dans la section « Pose » mais les liste en tête.
- `steppe_desert.md` : valable en partie. Contredit par SUIVI (section 4).
- `temple_colosse.md` : valable. Fiche d'intégration complète. Jamais essayé dans Studio.
- `val_daube_champs.md`, `val_daube_maisons_b.md`, `val_daube_maisons_c.md`, `val_daube_nature.md`, `val_daube_village.md` : valables. Contradictions de statut (section 4).
- `interfaces.md`, `monde_vivant.md`, `profil_objets.md`, `histoire.md`, `crime_pvp.md` : systèmes écrits, non branchés (voir section 2 pour leurs décisions).

### docs/ (racine), les 13 notes lues
- `cinematiques.md` : valable comme note de logique (75 tests Lune). Doublon avec `cinematiques_integration.md` (section 4, point 16). Non branché.
- `cinematiques_integration.md` : valable comme plan de branchement, désactivé (`cinematics = false`). Non branché.
- `classements_integration.md` : valable, désactivé (`leaderboards = false`).
- `classes.md` : valable (63 classes, 30 + 20 + 10 + 3, compté : oui). Profil v2 ; `profil_objets.md` annonce le profil v11 : successeur, à mettre à jour.
- `conformite_roblox.md` : checklist, aucune case cochée. Elle se dit « pas un avis juridique ». Valable comme aide.
- `design_systemes.md` : valable comme source de chiffres (249 lignes, décisions du créateur marquées « validée »). Partiellement dépassé : §3 et §11.1 ne sont pas branchés.
- `destin_equilibrage.md` : valable comme proposition. Non branché. Doublon avec `Destiny.lua` (section 4, point 17).
- `diagnostic_mobile.md` : valable. Contradiction avec la règle « nouveauté derrière un drapeau » (section 4, point 18).
- `dialogues_integration.md` : valable. Non branché, drapeau `dialogue = false`. Contient un défaut (section 4, point 19).
- `direction_artistique.md` : PROVISOIRE. Dépassé en partie : dit que les modèles Blender viendront aux phases P3 et P5, alors que les chantiers Blender sont déjà en cours (section 4, point 20).
- `direction_audio.md` : valable. Doublon avec `SfxData.music` (section 4, point 21).
- `donjons_evenements.md` : valable comme logique pure. Non branché. Les identifiants de donjons ne correspondent pas à ceux de `histoire.md` (section 4, point 22).
- `echanges_integration.md` : valable, désactivé (`trade = false`). Bloqué par l'absence d'API atomique d'objets (section 4, point 23).

### Inventaires JSON (structure seulement, jamais le fichier entier)
- `inventaire_decor.json` (1 593 entrées, relevé du 28/12) et `inventaire_creatures_objets.json` : états par domaine (POSÉ, PRÊT, PLANIFIÉ, OUBLIÉ, REMPLACÉ, ÉCARTÉ, RELIÉ, SUR LE DISQUE). Utile, mais contredit `SUIVI_3D.md` pour certains lots (section 4, point 16).

## 2. Décisions du créateur encore valables
Aucune décision du créateur n'est citée en toutes lettres dans les notes lues. Ce qui suit vient de choix écrits, pas d'une validation écrite :
- `crime_pvp.md` L20-28 : mode attaque coupé par défaut, « Région de départ » = Val d'Aube, primes sur témoins. C'est un choix fait « quand le plan se taisait ». À confirmer par le créateur.
- `temple_colosse.md` L39 et `archives_ensablees.md` L54 : l'option `creuser = true` vide le terrain sans retour. Il faut l'accord du créateur avant d'exécuter (la note le dit).
- `plans_villes.md` L16 : Croquevase attend l'accord de Studio pour creuser le marais (5 studs) et le bassin (6 studs).
- `consommables.md` L31 : les identifiants de grillades sont mal écrits (`plat_grille_ardon`, `plat_grille_ruite`). Non corrigé, en attente d'une décision.
- `histoire.md` L13 et L36 : « Jouer » demande les drapeaux `story`, `quests`, `dialogue`, `guide` à `true`. Non fait.

## 3. Règles chiffrées utiles
- Murs et portes : passage libre 4 x 8 studs (`hautepine.md` L43, `brechemoulin.md`, `val_daube_maisons_b.md` L55, `val_daube_maisons_c.md` L49).
- Budgets Roblox écrits : 10 000 triangles par pièce ; 20 000 triangles par modèle de maison (`val_daube_maisons_b` L18, `val_daube_maisons_c` L22 ; l'écurie du passeur dépasse à 21 812, `val_daube_maisons_c` L73). Limite d'Archives : 240 kits, 32 000 MeshParts, 18 M triangles posés, 700 lampes (`archives_ensablees.md` L17-21). Temple : 240 kits, 32 000 MeshParts (`temple_colosse.md` L22).
- Distances LOD : proche jusqu'à 60 studs, moyen jusqu'à 180, loin au-delà (`arbres_cote_givre.md` L27 ; `coniferes.md` L34). Autres : 80 et 260 (`arbres_villes.md` L21), 40, 100, 200 (`plantes_pre.md` L24).
- Collisions : contrôle Studio « envers visible » à 0,4 % (seuil dans `verifier_faces.py`, `hautepine.md` L42). Faux positifs décrits dans `coniferes.md` L39 et `arbres_regions.md` L43-45.
- Vitesse de marche sans glisser : 1,4 stud par seconde (`bestiaire_marches_a.md` L17).
- Embrasure de porte visitable : 4 x 8 studs (`hautepine.md` L43 ; `aureval_portes` : passage 26 x 24 pour la porte sud, L46).
- Quais : dessus à z = 12, niveau d'eau 8,5 haute mer et 3 basse mer (`cote_port.md` L26).
- Taille d'un GLB : 1,5 Mo (budget courant : `hautepine.md` L48 ; `halle_des_echos` 1,9 Mo dépasse, `reperes_villes.md` L32). Domaine 40 Mo (`brechemoulin.md` L59 : 32,7 sur 40).
- DataStore Roblox : 60 + 40 x joueurs (lecture par serveur/min), 4 Mo par clé, 50 caractères (`monde_vivant.md` L56-58). Vérifié par la doc, selon le texte.
- Histoire : 62 quêtes à écrire, chapitres 2 à 8 (`histoire.md` L50-51).

## 4. Contradictions entre documents (avec fichier:ligne)
1. **Cote_port, lot 2 à 6.** `cote_port.md` L8-11 : lots 2 à 6 « en cours / reste » (capitainerie, auberge, chantier naval, sémaphore). `suivi_3d.json` (entrées « Mareval et Anse aux Mouettes ») et `SUIVI_3D.md` L59 : marqué PRÊT. Les modèles ne sont pas livrés selon la note. À trancher : statut faux dans le suivi.
2. **Val d'Aube, écurie du passeur.** `val_daube_maisons_c.md` L72-73 : « reste en ERREUR », 21 812 triangles pour 20 000, emprise en profondeur hors règle. `SUIVI_3D.md` L37 et `suivi_3d.json` (« Val d'Aube : écurie du passeur... ») : PRÊT.
3. **Village du Val d'Aube.** `SUIVI_3D.md` L45 : « Tout le dossier est à reprendre, lieux compris » alors que la même ligne est PRÊT. `val_daube_village.md` L52-53 : une correction de pignons réexportée le 27/12, « 0 au-dessus de 0,4 % ». Le statut PRÊT est donc à contrôler.
4. **Val d'Aube, champs.** `SUIVI_3D.md` L46 : « Tout le dossier est à reprendre », PRÊT. Entrée « Choux et vignes refaits » PRÊT (L42) ; `val_daube_champs.md` L47 : « choux et vignes » non cités en reprise.
5. **Maison au jardin (veuve).** `SUIVI_3D.md` L43 : « refaite », PRÊT, ET L44 : « maison_veuve_au_jardin est en reprise » (même fichier, deux états). `val_daube_maisons_c.md` L60 : livrée sans arbre, arbre à poser par Studio.
6. **Steppe-désert, lot 1.** `steppe_desert.md` L4 : lot 1 (20 modèles) « Fini (envoyable) ». `SUIVI_3D.md` L63 : 20 modèles du même lot « À CORRIGER » (dont `palmier_droit`, `ceiba_mere`, etc.). Les noms ne correspondent pas tout à fait (la note met `acacia_parasol_a`, le suivi « a » seulement dans PRÊT).
7. **Histoire, branchement.** `histoire.md` L15 : étapes 1 à 5 « faites ». L29 : dans la copie, l'étape 2 (`FeatureFlags`) n'a pas été faite. L39 : `Suite.lua` et `Drapeaux.lua` faits. Donc « faites » est exagéré pour l'étape 2.
8. **Hautépine, reste.** `hautepine.md` L52-53 : « Reste : lot 3, lot 4 ». L61-66 : lots 3 et 4 faits le 27/12. Les lignes 52-53 sont périmées.
9. **Archives et Temple : fiche d'intégration.** `archives_ensablees.md` L49-51 et `temple_colosse.md` L40 : même avertissement, `creuser` sans retour. Les deux demandent l'accord du créateur. Aucun des deux ne dit que l'accord existe.
10. **Sol de la jungle et du désert.** `archives_ensablees.md` L59 : « sol du désert à y = 0 ». `temple_colosse.md` L36 : « sol de la jungle à y = 0 ». Deux repères différents selon les notes, à vérifier avant la pose.
11. **Plan des villes et chantier Hautépine.** `plans_villes.md` L3 et L19 : Atelier dessine Hautépine, Croquevase, Selvent, Cantelame, Feuillancre, Dernier-Feu. `hautepine.md` et `croquevase.md` sont des notes de modèles faits par une autre session. Pas une contradiction de statut, mais la répartition est à confirmer.
12. **Brèchemoulin.** `brechemoulin.md` L3 : « rien n'a encore tourné dans Roblox Studio ». `SUIVI_3D.md` L41 : PRÊT. Attendu, mais le statut dit « prêt » sans essai.
13. **Lot 5 de Brèchemoulin.** `brechemoulin.md` L59 : « domaine à 32,7 Mo sur 40 ». `reperes_villes.md` L32 : domaine 13 Mo. Deux chantiers, deux budgets, pas de vue globale.
14. **Cantelame lots.** `cantelame.md` L14-18 décrit 7 maisons et 8 lieux (lot 1 et 2). SUIVI L20 : lot « 7 maisons et 8 lieux » avec `cantelame_maison_double` etc., qui ne sont pas les mêmes noms que la note. À comparer avant envoi.
15. **Lots d'Atelier et de Studio.** `plans_villes.md` L14-21 dit que Studio doit encore dessiner 8 plans. Non vérifiable dans ce lot.
16. **Inventaire contre suivi, arbres.** `inventaire_decor.json` (relevé 28/12) : `arbres_cote_givre` = OUBLIÉ 9, `arbres_regions` = OUBLIÉ 16, `arbres_villes` = PRÊT 4 et PLANIFIÉ 1. `SUIVI_3D.md` L29, L30 et L31 disent PRÊT pour les mêmes lots. Un des deux est faux ; à vérifier avant le pilotage.
17. **Doublon, cinématiques.** `cinematiques.md` L11-14 (`CameraPath`, `CinematicPlan`, `CinematicPlayer`, `CinematicData`) et `cinematiques_integration.md` L10-14 (`CinematicFlow`, `CinematicService`, `CinematicController`) font le même travail avec des noms et des identifiants différents (`ville_aureval` contre `ville_<id>`). Deux systèmes à réduire à un.
18. **Diagnostic contre règle du dépôt.** `diagnostic_mobile.md` L68-70 : la surcouche « n'est pas derrière un drapeau : elle est toujours chargée ». `CLAUDE.md` (racine) demande « toute nouveauté derrière un drapeau éteint ». Écart à signaler au créateur.
19. **Dialogue, récompenses sans effet.** `dialogues_integration.md` L64-71 : `giveItem` et `reputation` sont inscrits comme accordés dès le passage, alors que `applyEffects` ne les applique pas. Une fois inscrits, ils ne sont jamais redonnés. Bloquant avant d'activer le drapeau. Non corrigé.
20. **Direction artistique, dépassée.** `direction_artistique.md` L20 : « Les modèles Blender viendront aux phases P3 et P5 ». Les chantiers Blender (`docs/chantiers/*.md`) sont déjà livrés. Note à mettre à jour.
21. **Musique en double.** `direction_audio.md` L140-141 : `SfxData.music` (menu et exploration) et `MusicController` jouent deux musiques à la fois, sans que l'un soit retiré. Déjà noté par le document lui-même.
22. **Donjons, identifiants.** `histoire.md` L40 cite `cave_qui_respire` et `souterrains_de_la_sylve`. `donjons_evenements.md` L12-16 ne connaît que « Galeries du Phare », « Moulins de la Digue », « Souterrains de la Sylve », « Marais des Noyés », « Col Gelé ». Seul « Souterrains de la Sylve » coïncide ; `cave_qui_respire` n'existe pas dans ce lot.
23. **Dialogue, deux services revendiqués.** `histoire.md` L8 dit que `DialogueService.play` existe déjà. `dialogues_integration.md` L14 et L118-123 crée un `DialogueService` nouveau. Les deux notes ne disent pas lequel est la vraie source. Doublon à trancher.
24. **Destin, deux systèmes.** `destin_equilibrage.md` L51-53 : `Destiny.lua` (branché) et `DestinyBalance.lua` (non branché) coexistent. Le document demande au créateur de choisir.
25. **Monde vivant et donjons, boss mondiaux.** `donjons_evenements.md` L43-65 propose un planning de boss mondiaux et `WorldBossSchedule` ; `monde_vivant.md` L4-8 et L19 déclare `CityAttack`, `Rift` et `worldState`. `echanges_integration.md` L91 et `classements_integration.md` L40 citent aussi un `WorldEventService` existant. Trois notions d'événements mondiaux sans lien écrit entre elles.

## 5. Travaux promis et jamais faits (liste courte)
- Essai dans Roblox Studio : presque toutes les notes disent « rien n'a été importé ». Les plus anciens : `archives_ensablees` (27/12), `temple_colosse` (jamais), `monde_vivant` (branchement non fait), `interfaces` (drapeaux coupés).
- Textures à envoyer : `buissons_pre.png` (`buissons_pre.md` L36, `SUIVI_3D.md` L15), `plantes_pre.png` (`plantes_pre.md`), `rameaux_c.png`, `rameaux_c_clair.png` (`coniferes.md` L11), `rameaux_d.png` (`arbres_cote_givre.md` L10), `rameaux_e.png` (`arbres_regions.md` L10), `cultures.png` et `potager.png` (`val_daube_champs.md` L25), 12 matières neuves pour Archives (`archives_ensablees.md` L51).
- Modèles promis : hibou augure et sanglier chênelame (`bestiaire_marches_b.md` L23-24). Tronc grincheux et cerf lunaire jamais commencés (`bestiaire_marches_a.md` L7-8).
- `Lieux.lua` et `Gens.lua` à reposer sur la nouvelle carte (`histoire.md` L38).
- Passerelles du pavillon Hautépine (`hautepine.md` L27 : trou de 6,8 studs).
- Croquevase : creuser marais et bassin, accord non donné (`plans_villes.md` L16).
- `RETOURS_STUDIO.md` cité dans `SUIVI_3D.md` L4 : pas encore vu dans ce lot (fichier hors du lot).
- Bug de données grillades (`consommables.md` L31) : non corrigé.
- Rifts et `RiftService.start` : à écrire (`monde_vivant.md` L48).
- Durabilité pas branchée aux dégâts (`profil_objets.md` L67-68).
- PvP sans service ni écran (`crime_pvp.md` L3, L30-33).

## 6. Ce qui reste ouvert dans ce lot
- Les 13 notes de `docs/` racine sont lues (section 1). Les deux inventaires JSON sont lus en tête seulement (structure).
- Non lu : `docs/refonte/` (règle de conflit). Le conflit a donc été tranché entre les notes du lot, pas contre `docs/refonte/`. À refaire avec `docs/refonte/` avant de dire qu'un point est tranché.
- Non lu : `RETOURS_STUDIO.md`, `DEMANDES_3D.md`, `docs/plans_villes/ASSETS_MANQUANTS.md`, `docs/batiments/RECONSTRUCTION.md`, `docs/profil_joueur.md`, `docs/pnj_vie_dialogues.md` : cités par le lot, hors de ce lot.
- Pas de commande lancée, aucun fichier du dépôt modifié hors cette fiche.
