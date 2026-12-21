# Suivi de la modélisation 3D des monstres (fiches -> Blender fidèle à la capture)

Fichier de reprise : à lire en premier après une pause (limite d'usage, conteneur récupéré).

## Procédure
- Skill : `.claude/skills/monstres-blender/SKILL.md` (à suivre exactement).
- Lanceur Blender : `tools/blender/blender` (installation : `sh tools/blender/setup.sh`).
- Fiches (lecture seule) : `assets_src/monstres/fiches/NN_slug/` (reference.jpg, spec.json, fiche.md).
- Livrables par monstre : `assets_src/monstres/NN_slug/` (script .py, .blend, capture.png, _compare.png, 4 vues).
- Agents : sous-agents Opus, un par monstre ; je relis chaque résultat et je renvoie l'agent si le rendu n'est pas sensiblement similaire à la capture.
- Concurrence limitée à 3 agents à la fois, pour ménager la limite d'usage de l'abonnement.

## Reprise après une limite d'usage (5 h)
1. Lire ce fichier et `ListAgents`.
2. Un agent arrêté par `rate_limit` se reprend avec `SendMessage` (même identifiant) : il continue son travail.
3. Relancer les monstres « en cours » dont l'agent a disparu ; ne jamais en lancer plus de 3 en parallèle.
4. Relire les résultats terminés (capture vs rendu) avant de les marquer « validé ».
5. Réarmer la tâche planifiée suivante (reset + 1 min) à partir de `resetsAt` des événements `rate_limit_event`.

## Étapes suivantes (après les 38 rendus)
- Intégrer chaque monstre dans le jeu : niveau, zone d'apparition, compétences avec animations.
- Refaire la modélisation 3D des monstres déjà présents dans le jeu, avec le même skill.

## État
Statuts : `à faire`, `en cours`, `à valider`, `à retravailler`, `validé`.

| # | Dossier | Nom | Catégorie | Statut | Notes |
|---|---|---|---|---|---|
| 01 | `01_cerbere_couronne` | Cerbère à trois têtes couronnées | quadrupede | validé | rendu proche de la capture ; écarts : tête gauche un peu « boîte », fourrure trop régulière, ~11 000 triangles |
| 02 | `02_golem_duo_noir_blanc` | Golem moitié noir / moitié blanc | bipede | validé | reprise : poing blanc de face, bras noir et gantelet, bottes, yeux ; noirs plus gris, poing non rosé, crête plus carrée, 15 928 triangles (décimés à l'export) |
| 03 | `03_oni_tambours` | Oni rouge aux tambours | flottant | validé | 2 passes ; écarts : tête un peu haute, torse massif, crinière sans masses lavande, ~18 300 triangles |
| 04 | `04_djinn_soleil_noir` | Djinn au soleil noir | volant | validé | 2 passes ; écarts : plumes de l'aile gauche un peu régulières, reflet chaud du bras gauche, ~13 500 triangles |
| 05 | `05_cerf_celeste` | Cerf céleste | quadrupede | validé | très proche de la capture ; écart : volumes un peu aplatis en largeur (vues dessus/face), ombrage plus plat, 3 722 triangles |
| 06 | `06_bouffon_boite` | Bouffon dans sa boîte à surprise | objet | validé | 2 passes ; écarts : masque plus anguleux, dents en traits, bonnet sans ombre marquée, ~11 000 triangles |
| 07 | `07_dino_champignon` | Dinosaure champignon | quadrupede | validé | proche de la capture (dino sur 2 pattes, suit la capture et non le spec) ; écarts : tête un peu trop de face, chapeaux festons réguliers, 5 244 triangles |
| 08 | `08_dragon_lune_orange` | Dragon lune et soleil | volant | validé | proche de la capture (4 bras comme la capture) ; écarts : membranes en aplat sans dégradé, cornes trop droites, masque trop large, 6 498 triangles |
| 09 | `09_mage_horloge` | Mage horloge flottant | flottant | validé | très proche de la capture ; écarts : croissants des cadrans moins courbés, volants du bas de robe, 12 588 triangles |
| 10 | `10_elephant_cirque` | Éléphant de cirque | quadrupede | validé | proche de la capture ; écarts : oreilles anguleuses, trompe plus lisse, pattes nues, ~7 900 triangles |
| 11 | `11_fee_etoile_violette` | Fée étoile violette | flottant | validé | proche de la capture ; écarts : tête plus anguleuse, membres plus « boîte chanfreinée », ~5 100 triangles |
| 12 | `12_fleur_carnivore` | Fleur carnivore | plante | validé | 2 passes ; écarts : museau un peu long, pattes sans griffes crochues, crocs peu entremêlés, ~4 800 triangles |
| 13 | `13_baleine_harpe` | Baleine harpe | volant | validé | 2 passes ; écarts : harpes plus tubulaires que les rubans gonflés de la capture, tête moins facettée, ~8 800 triangles |
| 14 | `14_kitsune_trois_queues` | Kitsune à trois queues | quadrupede | validé | proche de la capture ; écarts : plaques de joue géométriques, museau trop pointu, queue droite +30 px, ~12 800 triangles |
| 15 | `15_orque_dino_magma` | Orque-dino magma | quadrupede | validé (réserves) | reprise : vue 3/4 recalée, nageoire en deux ailes, pattes et bande rouge, masque et œil ; tête trop ronde, pattes en ovoïdes, bosses sphériques au corps |
| 16 | `16_smilodon_rose` | Smilodon rose | quadrupede | validé | proche de la capture ; écarts : tête un peu lisse, pattes en blocs, rayures régulières, ~4 100 triangles |
| 17 | `17_chauve_souris_geode` | Bête géode améthyste | volant | validé | reprise : tête en dragon facetté, cristaux d'aile plus gros, cornes pâles, griffes en bouclier ; cristaux mats, cornes un peu courtes, aile droite étroite |
| 18 | `18_loup_cristal_violet` | Loup cristal violet | quadrupede | validé (réserves) | reprise : torse facetté, plastron en zigzag, fourrure violet sombre, tête inclinée, crinière en 3 touffes, arête dorsale ; torse massif, crinière en plaques nettes, gueule rouge au lieu de rose-blanc |
| 19 | `19_baleine_navire_squelette` | Baleine-navire squelette | flottant | validé | très proche de la capture ; écarts : côtes moins fines, bateau plus propre, crâne plus blanc, ~4 750 triangles |
| 20 | `20_mante_geode_bouche` | Mante turquoise à pot de gemmes | bipede | validé | très proche de la capture ; écarts : casque plus lisse, gemmes sans dégradé, dessous du pot, ~4 400 triangles |
| 21 | `21_rhinoceros_corne_or` | Rhinocéros corne d'or | quadrupede | validé (réserves) | reprise : piliers obliques, sabots, corne en ogive, museau plat, arcades, spirale d'épaule ; pattes en tranches, museau carré sans mâchoire, pattes arrière simplifiées, sabots sous le sol |
| 22 | `22_trex_rouge_flamme` | T-Rex rouge flamme | quadrupede | validé (réserves) | reprise : œil, queue, griffes des pieds et des petits bras, halo ; crâne trop lisse, cuisses en sphères, plastron doré étroit |
| 23 | `23_requin_violet_planete` | Requin violet à planète | volant | validé (réserves fortes) | reprise : œil amande, gencives, branchies en croissants, anneau ; pose de la tête toujours trop de face, gueule en anneau fermé, bloc sombre au museau |
| 24 | `24_loup_etoile_bleu` | Loup étoile bleu | quadrupede | validé | pose et silhouette OK ; tête un peu lisse, pieds en blocs |
| 25 | `25_baleine_navire_etoile` | Baleine-navire étoilée | volant | validé | proche ; tête plus bombée, pont plus aéré, étoiles en volumes |
| 26 | `26_rongeur_gris_creme` | Rongeur gris-crème | quadrupede | validé | proche ; dos en bosses, queue plus petite, moustaches droites |
| 27 | `27_dragon_sakura_blanc` | Dragon sakura blanc | bipede | validé (réserves) | reprise : moyeu rose en arche, bras épais et blancs, tête agrandie, oreilles, pelvis et queue réduits, pieds ; tête anguleuse sans crête, tibias droits, pétales sans dégradé |
| 28 | `28_crocodile_violet_herbe` | Crocodile violet à herbe | quadrupede | validé (réserves) | reprise : tête arrondie, crocs, crinière rose, brins verts, griffures OK ; corps trop anguleux en plaques, plaque du crâne plate, brins droits, tufs raides, 2650 triangles |
| 29 | `29_dino_noir_croissants` | Dino noir à croissants rouges | bipede | validé | proche ; tête plus carrée, plaques de ventre rectangulaires, griffes trop saturées |
| 30 | `30_dragonnet_rouge_ailes_beige` | Dragonnet rouge ailes beige | volant | validé | proche ; ailes en losanges, poings en blocs, tête lisse |
| 31 | `31_corbeau_turquoise` | Corbeau turquoise | bipede | validé (réserves) | reprise : pieds en dégradé, bec et ventre, poitrail dégradé menthe, aile recolorée ; ailes en blocs facettés, écailles trop nettes, scintillements absents |
| 32 | `32_ours_polaire_lune` | Ours polaire croissant de lune | quadrupede | validé | très proche ; griffes trop fines, tête un peu lisse, ~3600 triangles à décimer |
| 33 | `33_phenix_eventails` | Phénix éventails | volant | validé | proche ; motifs en anneaux au lieu de volutes, tête plus arrondie, 7800 triangles à décimer |
| 34 | `34_golem_livre_rose` | Golem livre rose | bipede | validé (réserves) | reprise : losange doré, ventre blanc, brides et sangle, livre ; dos du livre en pente, cadre doré trop régulier, touffe petite, langue en escalier, pied sous le sol |
| 35 | `35_taupe_geode_violette` | Sanglier-taupe aux oreilles géode | quadrupede | validé (réserves) | reprise : caméra recalée, oreilles géode en gradins, dalles d'épaule en V, tête pivotée, museau, pattes ; géodes encore en disques, tête trop ronde, pattes arrière à peine modélisées |
| 36 | `36_pegase_mecanique` | Pégase mécanique | volant | validé | très proche ; panneaux plus blancs, bas du torse massif, ~4250 triangles à décimer |
| 37 | `37_golem_pierre_bleu` | Golem de pierre bleu | bipede | validé | reprise : épaisseur et vues de côté, tête, poings, dalle facettée, ventre ; poings sans vrais doigts, bord de dalle trop régulier |
| 38 | `38_ptero_jaune_blanc` | Ptéro jaune/blanc | volant | validé (réserves fortes) | reprise : crête dressée, ailes jaunes à taches et éclats, gorge en lentille, pattes bouffantes, queue compacte ; tête encore de face (bec de profil dans la capture), ailes en lames, éclats en losanges |

## Limites d'usage
- Limite 5 h : reset à 2026-12-20 01:20 UTC (utilisation 62 % à 21:56 UTC) ; limite 7 j : 2026-12-26 20:00 UTC (9 %).
- Réveils planifiés : 2026-12-20 01:21 UTC et 06:22 UTC (send_later) ; tâche récurrente trig_01VDWuPJiY2BRJZd5T1HUJQW (toutes les 5 h, reprise idempotente).

## Intégration dans le jeu (état)

- **Fait** : export des 38 modèles en GLB allégés (`tools/monstres/export_fiches.py` → `art/export/monstres_fiches/`, ≈ 2 500 triangles, 5,8 Mo au total, manifeste `art/export/monstres_fiches.json`).
- **Fait** : envoi sur Roblox (Open Cloud, `tools/assets/upload.py monstresfiches`) ; numéros d'asset dans `art/export/monstres_fiches_model_ids.json`. La clé n'est écrite nulle part.
- **À faire** (ne se valide qu'en Studio ; le chargement des modèles reste derrière le drapeau `monsterModels`, voir `docs/modeles_monstres_integration.md`) :
  1. famille « fiches » dans `MonsterModelIds` (un asset par monstre, nœud racine `Monstre_<id>`) ;
  2. 38 espèces dans `Bestiary.lua` (niveau, zone d'apparition, facteurs) puis régénération du catalogue ;
  3. compétences et animations par espèce (style de M1, allure, deux attaques) ;
  4. remplacement des modèles des monstres déjà présents par ceux des fiches quand ils existent.

## Rigs et animations (2026-12-21)

Voir `docs/rigs_fiches.md` : rigs des 38 monstres (`rigs_fiches.lua`, `art/export/rigs_fiches/`), module `Bipede.lua`, outils `tools/monstres/`.

## File de reprise des modèles à réserves (3 fenêtres de 5 h, agents Sonnet, 3 en parallèle)

Demande de l'utilisateur : retravailler d'abord les modèles validés avec le plus de réserves. Une passe = lire `reference.jpg` et `_compare.png`, corriger les écarts listés dans la colonne notes, ne garder que ce qui rapproche de la capture, relancer les 4 vues, relire, puis commiter. Après chaque passe : mettre à jour la ligne du monstre (notes) et la case ci-dessous.

- **Fenêtre 1 (21:20 → 02:20 UTC)** : [x] 28 crocodile (tête en boîte) · [x] 37 golem pierre (tête, poings, vues de côté) · [x] 23 requin (yeux, tête massive)
- **Fenêtre 2 (02:20 → 07:20 UTC)** : [x] 38 ptéro (tête, crête, aile) · [x] 35 taupe (géodes, museau) · [x] 34 golem livre (détails)
- **Fenêtre 3 (07:20 → 12:20 UTC)** : [x] 27 dragon sakura (torse, bras, pétales) · [x] 22 T-rex (cuisses, crâne, œil) · [x] 18 loup (torse, tête 3/4)
- **Si du temps reste** : 21 rhinocéros, 31 corbeau, 17 chauve-souris, 15 orque, 02 golem noir/blanc.
- Après les passes : ré-exporter les GLB (`tools/monstres/export_fiches.py <numéros>`), renvoyer les assets modifiés (supprimer leur entrée de `art/export/monstres_fiches_model_ids.json` avant `upload.py monstresfiches`).
