# Fiche 42 : documents

Lot 42 : 29 fichiers (`docs/analyse/REGISTRE.csv`, lignes 1199 à 1227).

Ce que j'ai lu :
- **Entier** : `docs/boucle_agents.md` (452 lignes), `docs/chantiers/BRIEF.md`, `BRIEF_BESTIAIRE.md`, `BRIEF_DONJONS_GEANTS.md`, `BRIEF_EXPRESS.md`, `A_FAIRE_DANS_STUDIO.md`, `REPARTITION_DU_TRAVAIL.md`, `RETOURS_STUDIO.md`, `DEMANDES_3D.md`, `LIVRAISONS_ATELIER.md`, `docs/brief_monstres_chaine.md`, `brief_premium_3d.md`, `brief_villes.md`, `brief_modelisation_carte.md`, `butin_correction.md`, `docs/carte/rapport_echelle.md`, `rapport_antiplaine.md`, `rapport_plan.md`, `rapport_biomes.md`, `inventaire_modeles.md`, `etat_chaine.json`, `lacs.json`, `biomes_points.json`, `versant_pelerins.json`.
- **Structure** : `docs/chantiers/INVENTAIRE_CREATURES_OBJETS.md`, `INVENTAIRE_DECOR.md` (titres, tableaux, listes de noms, sections « Non vérifié »).
- **Role seulement** : `docs/carte/plan_regions.json` (seules les clés de premier niveau, par grep), `rivieres.json` et `routes.json` (non ouverts : trop gros, une seule ligne ; je ne décris que ce que le registre montre au début de chaque fichier).

Règle de conflit : `docs/refonte/` gagne. Je n'ai relu dans `docs/refonte/` que `TERRITOIRES.md` ligne 12 (commande Blender `bash tools/verrou_blender.sh`). Les autres conflits sont signalés comme « à trancher par le pilote ».

## 1. Un document, une ligne

Format : état (valable / dépassé / contredit par qui). Lignes en `fichier:ligne` quand c'est utile.

**Pilotage et équipe**
- `docs/boucle_agents.md` : journal de l'équipe d'agents du 22 au 28 décembre. **Partiellement dépassé.** Les identifiants d'agents et les files d'attente d'avant le 23 décembre ne servent plus. La décision de refonte du 23 décembre (ligne 243) remplace les priorités d'avant. Points encore valables : règles de publication et de GitHub (lignes 247-261). Décisions du 28 décembre (lignes 424-452) : état le plus récent du lot.
- `docs/chantiers/REPARTITION_DU_TRAVAIL.md` : répartition Atelier (3D) / Studio (pose, code, essais). **Valable.** Décidé le 23 décembre (ligne 3). Contredit en partie par les chiffres de monstres (voir §4).
- `docs/chantiers/RETOURS_STUDIO.md` : retours de Studio sur les lots 3D, avec règles mesurées. **Valable** (règles 1 à 11 surtout). Arrêté au 27 décembre (`LIVRAISONS_ATELIER.md` ligne 146).
- `docs/chantiers/DEMANDES_3D.md` : 38 demandes de modèles. **Valable comme file**, mais ses états sont contredits par `LIVRAISONS_ATELIER.md` (voir §4).
- `docs/chantiers/LIVRAISONS_ATELIER.md` : bilan du 28 décembre (POSÉ / BIBLIOTHÈQUE / PRÊT / PAS COMMENCÉ). **Valable comme photo du 28 décembre.** Relevé de la place à 10 h 10, pas de Studio ouvert pour le faire.
- `docs/chantiers/A_FAIRE_DANS_STUDIO.md` : ce que Studio fait lui-même (petites pierres, meubles, sols, eau). **Valable.** Les montures et outils de récolte restent à Atelier (`INVENTAIRE_CREATURES_OBJETS.md` ligne 65-66).
- `docs/chantiers/BRIEF.md` : brief commun des chantiers. **Partiellement dépassé.** Règles 2 à 5 et §4 bis (règles Studio mesurées) valables. Commande Blender `sh tools/blender/file4.sh` (ligne 32) et chemins `/tmp/claude-0/...` (lignes 10, 23, 26) dépassés.
- `docs/chantiers/BRIEF_BESTIAIRE.md` : fabrication des monstres des fiches. **Dépassé** pour les 127 nouveaux (`seuil` §5 : « ne pas modéliser, retoucher ni simplifier ») et contredit par `BRIEF_EXPRESS.md` (voir §4).
- `docs/chantiers/BRIEF_EXPRESS.md` : voie rapide pour les monstres des fiches (3 rendus max, pas de fiche de fidélité). **Valable pour les monstres des fiches** ; se dit remplaçant de `BRIEF_BESTIAIRE` (ligne 3).
- `docs/chantiers/BRIEF_DONJONS_GEANTS.md` : deux donjons géants, 2 000 à 2 600 studs (ligne 8). **Valable pour Atelier.** Ne dit pas que les géants de la carte sont déjà faits en partie (voir `INVENTAIRE_DECOR` ligne 176-179).
- `docs/chantiers/INVENTAIRE_CREATURES_OBJETS.md` : 3 952 créatures et objets, états RELIÉ / EN LIGNE / SUR LE DISQUE / REMPLACÉ. **Valable (28 décembre).** Dit ce qui dort : voir §3.
- `docs/chantiers/INVENTAIRE_DECOR.md` : 1 593 décors, états POSÉ / BIBLIOTHÈQUE / PRÊT / PLANIFIÉ / OUBLIÉ / REMPLACÉ / ÉCARTÉ. **Valable (28 décembre).** Relevé de la place, pas de Studio ouvert.
- `docs/brief_monstres_chaine.md` : refonte à la chaîne des 297 monstres de la version 92. **Dépassé.** Remplacé par la décision du 23 décembre (104 espèces retenues, puis 127 nouveaux d'Atelier). Ses règles de contrôle (zones de couleur, gueule, faces à l'envers, lignes 27-43) restent des bonnes références.
- `docs/brief_premium_3d.md` : passe « premium » de 22 décembre. **Dépassé** dans son organisation (les générateurs, les files Blender). Règles de budgets (lignes 16-18) et contrôle des faces (lignes 40-43) valables.
- `docs/brief_villes.md` : villages et villes à grande échelle (22 décembre). **Dépassé** : les villes sont faites par Atelier (`REPARTITION` §2). **Valables** : mesures Studio des couleurs sRGB, orientation et noms (lignes 34-40), confirmées par `RETOURS_STUDIO` règles 1 et 4.
- `docs/brief_modelisation_carte.md` : règles de modélisation de la carte. **Dépassé** : commande `bash tools/blender_run.sh` (ligne 10) différente de la commande actuelle. Liste des 42 biomes (lignes 24-33) et pièces nommées (lignes 37-42) valables.
- `docs/butin_correction.md` : proposition chiffrée pour le butin au niveau 150 et plus. **Proposition, non appliquée** (ligne 3). Drapeau `lootTuning` à `false` (ligne 88). Voir §4 pour le conflit avec `boucle_agents.md` ligne 258.

**Carte (`docs/carte/`)**
- `rapport_echelle.md` : taille réelle du continent, 60 000 studs de rayon (ligne 9). **Valable.** Décision du créateur du 14 décembre : option A, lieux séparés (lignes 30-32). Le terrain Roblox est limité à ±32 000 (ligne 11) : c'est pour cela qu'il y a plusieurs lieux.
- `rapport_plan.md` : plan de régions, 10 régions, 8 lieux de téléportation (lignes 67-74), 10 repères (lignes 75-84), 5 lacs (lignes 85-89). **Valable.**
- `rapport_biomes.md` : 42 biomes présents (ligne 5). **Valable.** Six biomes sont trop petits pour 4 minutes de marche (lignes 14-45 et 73). Les biomes ponctuels (archipel, grottes, gouffres, îles, lignes 35, 46-47, 50) sont posés à l'étape 5-7 selon le texte.
- `rapport_antiplaine.md` : **un ÉCHEC non levé** (ligne 6) : plaine plate de 4,0 min, limite 3 min. Les documents lus ne disent pas comment cet échec a été réglé. `boucle_agents.md` ligne 271 dit « relief accepté », sans lien avec cet échec.
- `inventaire_modeles.md` : 501 modèles de carte, 0 fichier manquant (lignes 29-31). **Dépassé** : généré avant les inventaires du 28 décembre (1 593 décors). Doublon partiel de `INVENTAIRE_DECOR.md`. Dit « ne pas éditer à la main ».
- `etat_chaine.json` : empreintes de fichiers du 27 décembre 16 h 19 (ligne 2). **Dépassé** : à régénérer après les changements de relief et de biomes des 27 et 28 décembre.
- `lacs.json` : 5 lacs, centres, rayons, niveaux (lignes 2-41). **Valable.** Noms cohérents avec `rapport_plan.md`.
- `biomes_points.json` : 3 îles flottantes, 3 îles d'archipel, 3 grottes, 3 gouffres (positions). **Valable**, données de départ.
- `versant_pelerins.json` : bas, haut et demi-largeur de la Montée des Pèlerins (1 ligne). **Valable**, mais `boucle_agents.md` ligne 295 dit que ses lacets sont à reprendre (pente 0,53).
- `plan_regions.json` (729 lignes, non lu en entier) : plan des régions et lieux. **Valable** d'après `rapport_plan.md` ; on voit les 8 lieux (lignes 134-157 de la grep).
- `rivieres.json` : tracés des rivières (points x, y, z). **Non ouvert.** Une ligne de 90 Ko (registre).
- `routes.json` : routes (type, largeur, longueur, ponts, tronçons réduits). **Non ouvert.** Une ligne de 792 Ko (registre).

**Briefs 3D et monstres**
- `docs/chantiers/BRIEF.md`, `BRIEF_EXPRESS.md` et `BRIEF_BESTIAIRE.md` : voir ci-dessus.

## 2. Comment ça tient ensemble (documents)

1. Le créateur décide (`boucle_agents.md`, lignes 243-250 et 275-282).
2. Atelier fabrique la 3D et la pousse (`REPARTITION` §1, `DEMANDES_3D.md` en file).
3. Studio importe, pose, teste, puis écrit dans `RETOURS_STUDIO.md` `POSÉ` ou `À REPRENDRE`.
4. Les inventaires (`INVENTAIRE_DECOR`, `INVENTAIRE_CREATURES_OBJETS`, `LIVRAISONS_ATELIER`) disent où en est chaque modèle.
5. Les rapports carte (`rapport_*`, `lacs.json`, `biomes_points.json`) sont la base du terrain.

## 3. Ce qui dort (systèmes ou modèles présents mais non branchés)

- Monstres : `INVENTAIRE_CREATURES_OBJETS.md` lignes 29 : aucun profil de la refonte ne lance `MonsterService` (seul l'ancien monde le fait). Ligne 29 : `ReperesMonstresService` n'est lancé par aucun init.
- Faune : ligne 30 : `FauneAmbianceController` n'est lancé par aucun init.
- Armes : ligne 32 : `LoadoutService` et `WeaponVisuals` à vérifier dans Studio.
- Armures : ligne 33 : `ArmorModelService` charge ses assets lui-même (à vérifier).
- Montures : ligne 34 : drapeau `mounts` éteint, aucun modèle.
- Icônes de consommables : `INVENTAIRE_CREATURES_OBJETS.md` ligne 53 : `ItemIcon.lua` ne lit que `MaterialIcons` (le fichier `src/client/ui/ItemIcon.lua` n'a pas été ouvert ; la ligne est celle de l'inventaire). `ConsumableIcons.planches` est vide.
- Icônes de matériaux : ligne 55 : `MaterialIcons.planches` vide (2 294 modèles, 144 planches prêtes).
- Lumière : `boucle_agents.md` ligne 223 : `LightShaftsController` écrit mais non branché.
- Butin : `butin_correction.md` lignes 3 et 91 : `LootTuningApply` et la pitié des boss ne sont branchés à aucun service.
- Histoire : `boucle_agents.md` ligne 186 : `Mastery` et `StoryChapters` n'ont aucun service ; l'histoire jouable s'arrête au prologue (niveau 24).
- Code d'Atelier : `boucle_agents.md` ligne 269 : `monde_vivant.md` et `profil_objets.md` à brancher par le pilote.

## 4. Contradictions entre documents (à trancher)

1. **Commande Blender.** `BRIEF.md` ligne 32 et `BRIEF_BESTIAIRE.md` ligne 49 : `sh tools/blender/file4.sh`. `brief_premium_3d.md` ligne 28 : `bash tools/verrou_blender.sh`. `brief_modelisation_carte.md` ligne 10 : `bash tools/blender_run.sh`. **`docs/refonte/TERRITOIRES.md` ligne 12 (gagne) : `bash tools/verrou_blender.sh`.**
2. **Budget des boss.** `BRIEF_BESTIAIRE.md` ligne 66 : 14 000 triangles. `brief_monstres_chaine.md` ligne 21 : 5 000. `REPARTITION_DU_TRAVAIL.md` ligne 126 : 3 000 triangles et 30 pièces. `BRIEF.md` ligne 45 : 10 000 par pièce.
3. **Fiche de fidélité.** `BRIEF_BESTIAIRE.md` ligne 57 exige `fidelite.md` et le « premium » avant de rendre. `BRIEF_EXPRESS.md` ligne 6 : trois rendus, pas de `fidelite.md`.
4. **Nombre de monstres.** `REPARTITION_DU_TRAVAIL.md` ligne 65 : 78 monstres à faire, 26 faits sur 104. Ligne 105 : Studio dit avoir 26 monstres finis, animés. `LIVRAISONS_ATELIER.md` ligne 22 : 127 monstres, 0 installés. `A_FAIRE_DANS_STUDIO.md` ligne 7 : installer les 127. `boucle_agents.md` ligne 187 : 24 monstres v2 installés. `INVENTAIRE_CREATURES_OBJETS.md` ligne 11 : 0 en ligne. Les chiffres ne se recouvrent pas.
5. **Budget de triangles sur téléphone.** `REPARTITION_DU_TRAVAIL.md` ligne 123 : limite de 1 000 000 triangles et 1 000 appels de dessin. `boucle_agents.md` ligne 83 : 350 000 en vue. `brief_premium_3d.md` ligne 16 et `brief_villes.md` ligne 29 : 240 000 pour le décor. `boucle_agents.md` ligne 436 : plafond visé de 500 000 pour Mareval.
6. **Unité de rotation.** `RETOURS_STUDIO.md` ligne 29 : `rz` en radians dans `steppe_desert`, en degrés ailleurs. Ligne 37 : `rot_z` en radians dans `val_daube_village`. `BRIEF.md` ligne 53 : `rot_z` en degrés partout. Les lignes 29 et 37 de `RETOURS_STUDIO` se contredisent elles-mêmes.
7. **Porte sud, Brèchemoulin, écurie du passeur.** `DEMANDES_3D.md` lignes 12, 14, 15 : PRÊT. `LIVRAISONS_ATELIER.md` lignes 31, 32, 89 : PAS COMMENCÉ. `LIVRAISONS_ATELIER.md` ligne 144 dit que la ligne 1 est PRÊT : le bilan se contredit lui-même. Le relevé du 28 décembre (10 h 10) n'a pas vu ces modèles.
8. **Butin.** `butin_correction.md` ligne 16 : plafond de 15 « décision de l'utilisateur ». `boucle_agents.md` ne contient aucune décision de ce type (lu en entier). `boucle_agents.md` ligne 258 : les six fichiers `LootTuning` ont été **remplacés par la version du créateur**. Le document de butin décrit donc peut-être des fichiers remplacés. À trancher.
9. **La place de travail.** `boucle_agents.md` ligne 247 (23 décembre 11 h 15) : refonte dans une **nouvelle** expérience ; l'ancienne place `137621574860810` ne se modifie plus. Ligne 250 (11 h 55) : le créateur garde Orrevane, version 252 vide. Les publications suivantes passent par la même place. Décision finale probable : garder Orrevane. À confirmer.
10. **Taille des géants.** `brief_villes.md` ligne 32 : « 600 × 600 studs ». `boucle_agents.md` ligne 180 : même chiffre. `boucle_agents.md` ligne 227 : Grande Bibliothèque 2 520 × 2 680, Tour 1 120 × 1 500, Cathédrale 2 240 × 2 240. Le chiffre de 600 est faux ou ancien.
11. **Tailles de textures de monstres.** `BRIEF_BESTIAIRE.md` ligne 15 : 512 px commun, 1 024 élite. Ligne 64 : 1 024 maximum. `BRIEF_EXPRESS.md` ne dit rien.
12. **Colosse.** `RETOURS_STUDIO.md` ligne 9 : `DoubleSided` « le répare ». Ligne 11 : `DoubleSided` retiré, version corrigée POSÉE. Le texte de la ligne 9 est dépassé.
13. **Sons.** `boucle_agents.md` ligne 370 : envoi des sons refusé par Roblox (limite de 100 sons par 30 jours), libéré le 29 décembre à 19 h 14, réveil prévu à 19 h 17. Pas de confirmation de l'envoi dans les documents lus.
14. **Relief.** `rapport_antiplaine.md` ligne 6 : ÉCHEC. `boucle_agents.md` ligne 271 et 395 : relief accepté (9/10). Pas de trace de la correction de l'échec.

## 5. Décisions du créateur encore valables

- Lieux séparés, pas un seul continent : option A, 14 décembre (`rapport_echelle.md` ligne 30-32).
- Répartition : Atelier fait toute la 3D, Studio pose, code, teste (`REPARTITION` ligne 3 et 7).
- Aucune publication publique, publication privée seulement (`boucle_agents.md` ligne 247 et 284). Pas de publication sans accord du créateur (ligne 142, 292).
- Tout modèle doit être solide : on ne traverse pas, pas de mur invisible (`RETOURS` règle 9-10, `boucle_agents.md` ligne 306, 343).
- Pas de variante de matière sur le terrain tant que la cause n'est pas prouvée (`boucle_agents.md` ligne 375). Sur les pièces : bon. Pour le terrain : `SetBaseMaterialOverride` valide (ligne 410).
- Saturation de la lumière à 1,18 ; +20 % annulé (`boucle_agents.md` ligne 292).
- Donjons Archives et Temple : creusement du terrain soumis à accord (`LIVRAISONS` ligne 118, `boucle_agents.md` ligne 425).
- Le secret d'auteur : aucun nom de fichier, pièce ou matière ne révèle l'histoire (`REPARTITION` §6, `BRIEF.md` §4 bis).
- Niveau de référence : le Colosse tombé, la Porte de Braise, Vigile-sur-Neige, l'Arbre aux Rubans (`REPARTITION` §7).

## 6. Règles chiffrées utiles (à garder)

- 1 stud = 1 unité, joueur de 5 studs, porte de 8 à 9 studs (`BRIEF.md` §4 ; `brief_villes.md` ligne 12 dit 7,5). Contradiction mineure : portes de 7,5 à 9 studs.
- Porte libre : 4 studs de large, 8 de haut au minimum (`BRIEF.md` ligne 51).
- Par pièce : 10 000 triangles au plus. Par modèle courant : 20 000 (`brief_modelisation_carte.md` ligne 18). Par fichier GLB : 20 Mo, 2 000 studs au plus (`REPARTITION` ligne 120).
- Une maison : 6 pièces au plus (`BRIEF.md` ligne 46 ; `RETOURS` règle 6).
- Trois distances pour les modèles répétés : complet, LOD1 (30 %), LOD2 (5 %) (`BRIEF.md` ligne 48).
- Monstres : 30 pièces au plus, 45 pour un boss (`BRIEF_BESTIAIRE.md` ligne 24) ; 3 000 triangles (`brief_monstres_chaine.md` ligne 21).
- Versions lointaines : 120 triangles au plus pour les maisons (`brief_villes.md` ligne 16).
- Versions lointaines des géants : 60 000 triangles au plus pour l'extérieur allégé (`REPARTITION` ligne 42 ; `DEMANDES_3D.md` ligne 19).
- Une matière par pièce (`RETOURS` règle 11) ; une pièce = un appel de dessin (règle 6).
- Ombres : `CastShadow` coupé sous 1 stud (`A_FAIRE` ligne 4).
- Un grand modèle posé au sol : 2 à 3 studs enfoncés, 20 à 30 pour un géant couché (`BRIEF.md` ligne 56 ; `RETOURS` ligne 18).
- Rapport d'échelle : 1 stud annoncé comme 1 m, 0,28 m par stud en échelle Roblox (`rapport_echelle.md` ligne 22).
- Taille du continent : rayon 60 000, terrain limité à ±32 000 (`rapport_echelle.md` lignes 9, 11).
- Biomes : 42 ; zones de moins de 4 minutes de marche : 12 (`rapport_biomes.md` lignes 73).
- Téléphone de l'utilisateur : 814 × 380 points, bouton de saut de 69 (`boucle_agents.md` ligne 118).
- Quota de la semaine et de 5 heures : rappel de contexte, non une règle du jeu (plusieurs lignes de `boucle_agents.md`).

## 7. Travaux promis et jamais faits (à la date des documents)

- Brèchemoulin au niveau d'Anse (`boucle_agents.md` ligne 112) ; services de Brèchemoulin non commencés (`LIVRAISONS` ligne 31, 87).
- Écran de choix de skin (`boucle_agents.md` ligne 111).
- Streaming et SLIM : essai en jeu jamais fait (`boucle_agents.md` ligne 110).
- Décalage du monde local dans quatre contrôleurs (`boucle_agents.md` ligne 101).
- Textures d'effets : autorisées, mais Studio refuse le dossier (`boucle_agents.md` ligne 179).
- Monstres `lot_e_01` (cinq espèces) jamais envoyés (`INVENTAIRE_CREATURES` ligne 49).
- 127 monstres : aucun installé (`LIVRAISONS` ligne 22 et 115 ; `INVENTAIRE_CREATURES` ligne 41).
- Consommables : 265 modèles et icônes non envoyés ; `ItemIcon` à brancher ; 30 grillades aux identifiants tronqués (`INVENTAIRE_CREATURES` lignes 53, 75).
- Montures : 9 modèles et leurs selles manquent (`INVENTAIRE_CREATURES` ligne 65).
- Outils de récolte : hache, pioche, faucille, canne, assemblés en pièces simples (ligne 66).
- Reliques : 24 sans modèle ni image ; système éteint (ligne 67).
- Ponts de route, champs et haies du Val d'Aube, Fête des Lueurs, passerelles de Hautépine : non posés (`LIVRAISONS` lignes 37-41, 94, 100).
- Donjons géants : 0 posé (`LIVRAISONS` ligne 118, `boucle_agents.md` ligne 425).
- Porte sud et muraille d'Auréval : PAS COMMENCÉ (`LIVRAISONS` ligne 32) ; contredit par `DEMANDES` ligne 12 (voir §4.7).
- Maison de la veuve et son arbre : arbre non posé (`LIVRAISONS` ligne 54).
- Creusement de Croquevase accepté, à appliquer par `terrain_monde` (`boucle_agents.md` ligne 400).
- Fichiers de `lumiere`, `eau` et sons : en attente à la fin des documents (`boucle_agents.md` lignes 305, 367).
- QCM au créateur : 70 questions demandées, réponses dans `docs/qcm_decisions.md` (hors lot) ; les questions sont la condition de reprise de `coherence_systemes` (`boucle_agents.md` ligne 217-220).

## 8. Pièges et bugs vus (avec fichier et ligne)

- `boucle_agents.md` ligne 306 : arbres et pousses posés par script sans `CanCollide` sur le tronc. Piège connu, répété.
- `boucle_agents.md` ligne 343 : murs de l'auberge, de la forge, du colombage et de la longère traversables par endroits (2 à 10 % sur 7 pièces). Poteau au milieu de la porte de l'auberge.
- `boucle_agents.md` ligne 375 et 387 : variantes de matière sur le terrain toutes blanches sur téléphone (dalles 2 à 8). Solution : `SetBaseMaterialOverride`.
- `boucle_agents.md` ligne 294 : `Workspace.Carte.Essai_village` à retirer ou déplacer avant publication (ligne 303 : rangé dans ServerStorage).
- `boucle_agents.md` ligne 192 : ne jamais poser les villes sans relecture du pilote (terrain modifié, ancien décor à garder).
- `boucle_agents.md` ligne 443 : `TerrainContinent` mesuré seulement en édition (63 morceaux), jamais essayé en jeu.
- `boucle_agents.md` ligne 170 : tickets `.claude/studio.file` expirent en 2 min 30 : ne pas les supprimer en bloc.
- `INVENTAIRE_CREATURES_OBJETS.md` ligne 71 : `MonsterModelIdsV2.lua` marque `assetId = 0` pour des lots dont le JSON donne le numéro. Le script suit le JSON, le fichier Lua est faux.
- `INVENTAIRE_CREATURES_OBJETS.md` ligne 75 : `ConsumableCatalog.lua` : 30 identifiants de grillades tronqués.
- `LIVRAISONS_ATELIER.md` ligne 22 : 105 modèles posés, mais l'inventaire décor compte 116 : ce n'est pas le même périmètre.
- `RETOURS_STUDIO.md` ligne 49 : une boîte ajoutée par Studio, la doyenne, dépasse de 3 studs sous le toit (à 14 studs du sol). Sans gravité, selon le texte.
- `butin_correction.md` ligne 16 et 49 : pitié calculée sur les objets d'équipement, pas sur les kills ; la moyenne est dominée par la garantie (ligne 60).

## 9. Ce qui n'a pas été vérifié

- Rien n'a été ouvert dans Roblox Studio pour ce lot : tous les états sont des relevés de documents (le plus récent : 28 décembre 10 h 10).
- `rivieres.json`, `routes.json` : non ouverts ; `plan_regions.json` : clés seulement.
- `docs/refonte/` : seul `TERRITOIRES.md` ligne 12 a été vérifié ; les autres conflits restent à trancher par le pilote.
- Les chemins Windows personnels cités dans les documents (dossier d'envois) n'ont pas été recopiés.
