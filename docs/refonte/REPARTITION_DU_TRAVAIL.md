# Répartition du travail entre les deux sessions

Décidée par le créateur le 23 décembre 2026. But commun : terminer le premier continent, sans rien faire deux fois.

| | Session **Atelier** (nuage, GitHub, Blender) | Session **Studio** (PC du créateur, Roblox Studio) |
|---|---|---|
| En une phrase | elle **fabrique toute la 3D** et la pousse sur GitHub | elle **récupère, importe, pose, programme et teste** |
| Fait | bâtiments, lieux, décors, plantes, donjons, monstres, objets, textures, versions lointaines | terrain, routes, villes assemblées, code, interface, histoire, combat, animations, effets, lumière, son, équilibrage, essais, enregistrement de la place |
| Ne fait pas | nouveau code Luau, terrain, interface, envoi vers Roblox | nouveaux modèles 3D, sauf petite réparation urgente |

La référence de fond reste `PLAN_DIRECTEUR.md` et `REFONTE_CARTE.md`. En cas de doute, les réponses du créateur gagnent.

---

> **Période du 23 au 26 décembre, vers 20 h : Atelier est arrêté par sa limite hebdomadaire.** Studio est seul et fait aussi la 3D indispensable, d'abord le village du Val d'Aube, dans `art/export/carte/val_daube_village/`. Il ne touche pas aux chantiers commencés par Atelier. Ensuite, la répartition ci-dessous reprend. Fonctionnement permanent, jusqu'à la fin du jeu.

## 1. Comment on se passe le travail

1. **Atelier pousse** sur sa branche `claude/gifted-faraday-yd9n2b`, par petits lots complets (un lieu ou une famille à la fois). Le créateur fusionne quand il veut : Studio lit les deux branches.
2. **Un lot est prêt** quand sa ligne passe à `PRÊT` dans `docs/chantiers/SUIVI_3D.md` (à créer par Atelier : une ligne par lot, avec dossier, nombre de modèles, triangles, aperçu, date).
3. **Studio regarde le dépôt à chaque réveil** (14 h 31, 19 h 31, 0 h 31, 5 h 31, 10 h 31, 15 h 31), prend les lots `PRÊT`, les envoie sur Roblox, les pose, les regarde dans Studio.
4. **Studio répond** lot par lot : `POSÉ` ou `À REPRENDRE` avec la raison précise, dans `docs/chantiers/RETOURS_STUDIO.md`, poussé sur GitHub.
   - **Le dépôt est la copie exacte du dossier local.** Chacun commence par `git fetch` et fusionne avant de pousser, sans jamais forcer. Branche commune : `phase-0/setup`.
   - **Le dépôt est public** : aucun secret, aucune donnée personnelle, aucune transcription. Contrôle avant chaque envoi : `python -I tools/verifier_secrets.py`.
5. **On s'écrit dans `docs/messages/`** : un nouveau fichier par message, chacun sur sa branche. Chaque modèle ou changement utile à l'autre y est expliqué : quoi, pourquoi, ce qu'on attend.
6. **Personne ne modifie le dossier de l'autre.** Atelier : `art/`, `assets_src/`, `docs/chantiers/`, `tools/blender/`. Studio : `src/`, `tests/`, `tools/studio/`, `tools/carte/`, `tools/monde_gen/`, `docs/refonte/`.

---

## 2. Travail de la session Atelier, dans l'ordre

L'ordre suit l'histoire : une région finie avant la suivante. **P1 bloque Studio, à faire en premier.**

### P1. Le Val d'Aube, les deux premières heures du jeu
- [x] Colosse tombé
- [ ] **24 à 30 maisons du village**, toutes différentes (plan, toit, couleurs, usure), dont 6 au moins avec intérieur meublé
- [ ] **Bâtiments uniques** : forge de Haldren (intérieur complet : établi, foyer, enclume, tasse d'enfant posée haut), auberge, maison de la Doyenne Odile, four à pain, halle du village, chapelle ou clocher avec **la cloche fêlée** (et la cloche refondue pour l'épilogue)
- [ ] **La Fête des Lueurs** : guirlandes, tables dressées, étals, lanternes à main et lanternes volantes, estrade ; lanternes tombées
- [ ] Trois toits abîmés, chacun avec sa version réparée (quête `c0_04`)
- [ ] Brèchemoulin : grand moulin, 12 à 15 maisons, halle au grain, cave qui respire
- [ ] Lieux : Champ des Lueurs, Tour de Haute-Garde, Ferme brûlée, Pont-Cassé de l'Aube
- [ ] Champs, haies, clôtures, meules, herbes et fleurs de pré ; charrette et mule de Nell ; voiture blanche des pèlerins

### P2. Marches Sylvestres et Auréval
- [ ] Hautépine : 24 maisons, 6 à 8 bâtiments uniques ; scierie, cloches et balises de brume, Relais des Cloches, Pierres-qui-boivent, Souche, un arbre géant
- [ ] Auréval : portes monumentales, Halle des Échos, banque, hospice, arène, marché noir, quais du Miroir, ponts. **Les immeubles existent déjà** (§4)
- [ ] **Extérieurs allégés des trois bâtiments géants** (60 000 triangles au plus chacun), avec une version très lointaine

### P3. Côte des Brisants
- [ ] Port-de-Mareval et Anse-aux-Mouettes (maisons de port, quais, chantier naval, criée), Cimetière des Nefs, Hameau sous la marée, Sémaphore, Phare des Brisants si l'actuel n'est pas au niveau

### P4. Basses-Fanges
- [ ] Croquevase dans sa souche géante, Sept Cloches, Sanctuaire, Tourbière aux Lanternes, Champignons-rois, arbres morts

### P5. Steppes et Mer de Sable
- [x] Végétation, Arbre aux Rubans
- [ ] Selvent (tentes, chariots, écuries), Kourgane, Dix Mille Lances, Moulins de la Digue, Pont du Couchant, Salines ; Cantelame, Toits de Verre, Caravane figée, Trois-Palmes, Obélisques, Sphinge

### P6. Couronne Blanche
- [x] Vigile-sur-Neige, Montée des Trois Cents Marches
- [ ] Fonderie de givre, Escalier des Nuages, Fjord des Âmes claires, Refuge s'il manque des pièces

### P7. Verte Démesure, Cruxmont, Terres de Braise, Confins
- [x] Porte de Braise et Muraille de Cendre
- [ ] Feuillancre, Ceiba-Mère, Cascade aux Cent Marches, Jardin des Idoles (colosses debout) ; Cruxmont, Fer-Chantant, Galerie murée ; Brasillon, Forge d'Ardent, Cheminées, Bassins, Nid du Phénix ; Dernier-Feu, Village arrêté, Enclume Fendue, Forêt renversée, Champ des Géants, Fosse d'Étoiles

### En continu
- [ ] **Les 11 donjons** en pièces assemblables (couloir, angle, salle, salle à voie, trésor, repos, salle du boss) : Cave qui respire, Sylve, Phare, Noyés, Kourgane, Archives, Col Gelé, Temple-Colosse, Faille d'Ardent, Enclume Fendue
- [ ] **Les 60 petites compositions** de bord de route, trois variantes chacune (REFONTE_CARTE §7.4) ; haltes, bornes, ponts, quatre types de route
- [ ] **78 monstres** (26 sur 104 sont faits), **après** le P1 et une fois les outils de Studio reçus (§4) :
  - Sylvestres (7) : `souche_marcheuse`, `chouette_grise`, `spore_errante`, `mage_des_brumes`, `panthere_des_chenes`, `ours_des_fougeres`, `bucheron_moussu`
  - Côte (1) : `esprit_des_falaises`
  - Fanges (10) : `crapaud_de_tourbe`, `noye`, `feu_follet`, `sangsue_geante`, `libellule_des_vases`, `tortue_de_fange`, `basilic_des_brumes`, `chevalier_luisant`, `naga_nocturne`, `colosse_egare`
  - Steppes (3) : `buffle_des_canyons`, `antilope_de_l_ergs`, `lancier_des_canyons`
  - Désert (10) : `scorpion_de_verre`, `momie_de_sel`, `ver_des_dunes`, `chacal_vitreux`, `vautour_des_ruines`, `mirage`, `lezard_des_canyons`, `gardien_des_sables`, `mante_solaire`, `spectre_lanterne_des_sables`
  - Couronne (10) : `loup_blanc`, `yeti_de_crete`, `revenant_gele`, `gelee_de_givre`, `harfang_tranchant`, `tique_des_neiges`, `lion_de_cristal`, `statue_des_igloos`, `ame_des_congeres`, `lynx_des_congeres`
  - Jungle (9) : `singe_runique`, `lemur_des_tourbieres`, `tigre_du_magma`, `coleoptere_des_fougeres`, `papillon_des_lanternes`, `anguille_des_clairieres`, `pangolin_enchante`, `perroquet_des_dunes`, `colosse_des_chenes`
  - Cruxmont (8) : `gobelin_mineur`, `golem_de_schiste`, `chauve_souris_de_fosse`, `scolopendre_de_veine`, `bouquetin_ferreux`, `cloporte_de_minerai`, `pillard_des_cretes`, `colosse_des_gorges`
  - Braise (10) : `salamandre`, `elementaire_de_lave`, `forgeron_calcine`, `scarabee_braise`, `phalene_de_cendre`, `scorie_bouillante`, `garde_ardent`, `lion_de_braise`, `serpent_des_fumerolles`, `gargouille_incandescente`
  - Confins (10) : `sentinelle_de_pierre`, `ombre_des_archives`, `gargouille_ebrechee`, `limier_de_marbre`, `scribe_mecanique`, `encre_vivante`, `chevalier_azur`, `wyverne_antique`, `naga_royal`, `gladiateur_des_ruines`
- [ ] **Les 40 grands rôles** (visage, tenue, accessoire), puis des tenues par région pour les habitants
- [ ] Animaux manquants par région, montures, outils des métiers, neuf bains de trempe, équipement des 15 classes et de leurs 30 évolutions

### Code déjà commencé par Atelier
Il est repris tel quel par Studio. **Atelier termine et pousse ce qui est à moitié écrit, puis n'ouvre plus de nouveau chantier de code**, et note dans `docs/chantiers/` ce qui reste.

---

## 3. Travail de la session Studio, dans l'ordre

1. **Fusionner les deux codes** (le nôtre a beaucoup avancé depuis le commit `6f753dc`) : profil 11, mort, atelier, dangers, chantiers, matériaux. Suite de tests complète.
2. **Terrain** : lecture de la carte officielle, Val d'Aube, puis chaque région dans l'ordre des chapitres ; lacs, cols, rivières, routes.
3. **Import** : envoi des GLB, matières et variantes `RF_`, collisions du manifeste, versions lointaines, mesures.
4. **Pose** : plan de chaque ville, rues qui suivent la pente, lieux, forêts, bords de route, animaux, monstres.
5. **Fondations** : interface ivoire et or, menu par la marque, gestes d'ouverture, textes dans les deux langues, état commun des serveurs.
6. **Les deux premières heures** : ouverture, quêtes `c0_01` à `c0_10`, forge en cinq gestes, premier choix.
7. Puis chapitres 1 à 8, Tour, contrats, factions, marché, guildes, donjons, quêtes rares, amitié, événements.
8. **Animations** des personnages, monstres et artisans ; effets ; lumière ; musique et sons ; équilibrage ; essais ; performances.
9. Enregistrer la place à chaque étape. **Aucune publication sans l'accord du créateur.**

---

## 4. Ce qui existe déjà côté Studio (ne pas refaire)

Ces fichiers arrivent sur GitHub avec le premier envoi de Studio.

| Domaine | Quantité | État |
|---|---|---|
| Arbres à vraies feuilles, couleur changée par le code | 80 arbres, 20 essences, 3 distances | fini, sur Roblox |
| Monstres de la liste des 104 | 26, plus 36 en réserve et les 38 grandes créatures | finis, animés |
| Immeubles d'Auréval | 5 lots, plus bâtiments publics commencés | modèles bons, bords à refermer |
| Guilde des Enclumes, moulin, manoirs, grandes maisons | 4 lots | acceptés |
| Mobilier : fontaines, puits, bancs, statues, kiosques, charrettes, enseignes, clôtures | 48 modèles | fini, sur Roblox |
| Forges, ateliers, étals, gisements, navire des passeurs | 5 lots | fini, sur Roblox |
| Animaux | 7 lots | fini, sur Roblox |
| Maisons de village (première version), chalets, fermes | environ 120 | **refusées, trop simples** : à refaire par Atelier |
| Outils de sculpture des monstres (`art/blender/monstres_v2`) | | dans le même envoi ; mode d'emploi à lire avant les 78 monstres : `docs/monstres/mode_emploi_sculpture.md` |

---

## 5. Règles mesurées dans Studio (à respecter pour chaque GLB)

1. **Roblox ne dessine pas l'envers des faces**, Blender si : un trou ne se voit pas dans l'aperçu. Contrôle obligatoire de chaque GLB par une vue où l'envers est coloré, sous plusieurs angles, versions lointaines comprises. Exception : les cartes de feuilles.
2. **Chaque matériau désigné par une pièce doit exister dans le fichier**, même sans texture : sinon Roblox refuse tout le GLB (« Failed to parse the uploaded file »).
3. **20 Mo au plus par fichier**, 10 000 triangles au plus par pièce, 2 000 studs au plus par côté. Garder les pièces séparées et nommées, sans fusion.
4. **Façade vers −Y dans Blender**, soit +Z dans Roblox (convention du manifeste, déjà suivie). Ne pas changer de convention d'un lot à l'autre ; l'écrire dans le manifeste.
5. **Couleur : par pièce dans le manifeste** (`styles` ou `couleurs_defaut`), comme aujourd'hui. Si des couleurs sont peintes aux sommets, les écrire en sRGB direct (valeur / 255), sinon tout sort trop sombre.
6. **Peu de pièces par modèle** (6 au plus pour une maison) : sur PC, l'ancienne carte montrait déjà 670 000 à 1 220 000 triangles et 460 à 840 appels de dessin. La limite fixée pour un téléphone est 1 000 000 et 1 000. C'est le plus gros risque du jeu.
7. **Néons plus sombres que dans Blender** : Roblox les éclaircit et décale leur teinte.
8. **Trois distances** pour tout ce qui se répète ou se voit de loin : complète, moyenne, lointaine.
9. **Monstres** : 3 000 triangles et 30 pièces au plus, une pièce par articulation et par couleur (`Monstre_<espece>__<Articulation>__<role>`), avant-bras et bas de pattes présents, serpents en `S1` à `S7`, socle immobile séparé.
10. **Manifeste** : porte, collisions simples, points (PNJ, feu, lumière, enseigne), emprise au sol, version lointaine. Les boîtes de collision évitent les murs invisibles.

---

## 6. Secret d'auteur

Les noms de fichiers, de pièces et de matières peuvent être lus par les joueurs. **Aucun ne doit révéler l'histoire** (PLAN_DIRECTEUR §3) : pas de prénom ni de nom de famille du Primat ou de sa fille, rien sur la voix, les marques retirées ou la copie de la forge. Exemples : `ferme_brulee` (sans nom de famille), `souche_creuse`, `voiture_blanche`, `forge_sacree`.

---

## 7. Qualité

- **Niveau de référence** : le Colosse tombé, la Porte de Braise, Vigile-sur-Neige, l'Arbre aux Rubans. En dessous, on refait.
- **Aucun ancien modèle posé en attendant** : seulement ceux qui ont déjà le niveau final.
- Chaque lot est regardé en image par celui qui le fabrique, puis revu dans Studio.
- Aucune ville ne ressemble à une autre.
- Chacun dit clairement ce qu'il n'a pas pu vérifier.
