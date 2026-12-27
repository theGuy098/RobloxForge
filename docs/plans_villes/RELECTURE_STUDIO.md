# Relecture des villes de Studio

27 décembre 2026, Atelier. État lu : `origin/studio`, commit b6b1b8b (6 h 36), sans rien y modifier.

**D'où viennent les mesures.** Mes contrôles (`tools/plans_villes/relecture.py`) partent des positions de Studio, des emprises et portes des manifestes, et du relief de `CarteRelief` relevé tous les 10 studs. Le dénivelé est repris tous les 6 studs sous chaque maison. Les quartiers d'Auréval sont recalculés avec l'outil de Studio (`aureval_plan.luau`) : deux d'entre eux n'ont pas le même nombre de bâtiments que ses planches (361 contre 374, 264 contre 258), ma lecture porte donc sur la version recalculée. Les vues sont des lignes droites, sans arbres ni brume.

**Je n'ai pas vu la place dans Roblox Studio.** Ce qui vient d'une capture de Studio est marqué « capture ».

## En bref
| Lieu | État | Verdict |
|---|---|---|
| Val d'Aube | 9 bâtiments posés et regardés, 18 maisons rangées, tous différents | Très réussi, mais il n'est qu'au quart de sa taille |
| Brèchemoulin | modèles livrés, plan pas encore poussé | Rien à relire ; voir les conseils |
| Auréval | 5 plans faits (1 001 immeubles), 7 quartiers à dessiner | Aucun chevauchement ni porte bouchée ; deux quartiers trop ronds, repères cachés |
| Port-de-Mareval | 77 bâtiments, relief dessiné | Le meilleur dessin des plans de Studio ; trois fois trop petit |
| Anse, Vigile, Brasillon, Cruxmont | pas de plan poussé | À relire dès qu'ils arrivent |
| Anciens plans du monde de 3 072 studs | remplacés | Ne plus s'en servir |

## 1. Val d'Aube
Sources : `plan_val_daube.json`, `poses_val_daube.txt`.

Mesuré sur les 27 ensemble : les 9 notés « POSÉ » dans `RETOURS_STUDIO.md` et les 18 maisons neuves, que ce fichier ne dit pas encore posées.

**À garder.** Aucun chevauchement, aucune maison sur une rue, aucun modèle répété. Rues douces, 11 % au plus. Place pavée, auberge ouverte sans poteau (captures 9640, 9641). Depuis la place : le Colosse à 360 studs et le Mont Ardent.

1. **27 bâtiments pour 90 à 140 demandés.** 1 849 studs de rue en portent 27 : il faut environ 4 000 studs de rue de plus. Prolonger le Chemin des Vergers à l'ouest de (−580, 7084), la Rue du Ruisseau à l'est de (215, 7058), et ouvrir une boucle au nord entre la Ruelle du Lavoir (−150, 6905) et la Ruelle de la Forge (−70, 6950). Les 27 modèles ne peuvent pas être répétés avant 130 studs : chacun peut servir quatre fois avec d'autres teintes.
2. **Quatre services absents** : écurie du passeur, poste de garde, coffre de ville, porte fermée qui intrigue. Emplacements libres et proches d'une rue : écurie vers (−545, 7045), garde vers (−500, 6775), à l'entrée. Coffre : dans la halle. Porte fermée : la ferme brûlée, au bout ouest du Chemin des Vergers.
3. **Deux maisons sur une pente trop forte**, au sud de la Route des Roseaux : `maison_colombage` (−180, 7177), 8,6 studs ; `maison_perron` (−136, 7175), 8,5. Le plan écrivait 7,4 et 7,2, et le socle ne descend que de 3. Tailler une terrasse à la hauteur du lot, talus de 25 studs, muret en bas.
4. **Portes loin d'une rue** : `maison_veuve_au_jardin` (−378, 7116) à 34 studs, `maison_grande_ferme` (−545, 7122) à 34, `halle_marche` (−122, 7022) à 33, `maison_berger` (−471, 7047) à 27, `maison_herboriste` (−109, 7103) à 26. Leur tracer un chemin de terre de 6 studs, ou les avancer de 15.
5. **La Tour de la Guilde a disparu de la vue.** Elle se voyait de 23 % de la place avec le plan de départ ; avec les nouvelles maisons, elle passe sous 20 %. Le relief la laisse voir largement. Dans cet axe se trouvent `maison_doyenne` (−230, 7019), `maison_chaume_haute` (−265, 6973) et `maison_toit_b_abimee` (−286, 6923) : échanger la chaumière haute avec une maison basse, ou la décaler de 30 studs vers l'est.
6. **Rues un peu étroites** : Route du Festival 13, Route des Roseaux 12. Une rue principale demande 18 à 24. Élargir seulement entre (−320, 6930) et (−100, 7150).
7. **La place monte de 9,4 studs** (65,4 à 74,8). Deux paliers et trois marches rendraient la fête plus facile à poser.
8. **Longère à corriger** (défaut vu par Studio) : le pignon ouest s'arrête à 18,9 studs et laisse voir le ciel sous le chaume. C'est à Atelier de le faire.
9. **Trois maisons du nord-ouest sont abîmées** (`toit_a`, `toit_b`, `toit_c`) et l'une touche presque la place. C'est bien pour la quête « Trois toits ». Ne pas répéter ces modèles abîmés ailleurs.

## 2. Auréval
Sources : `aureval_donnees.luau`, `aureval_plan.luau`, planches `ville_aureval/`.

**À garder.** 0 chevauchement, 0 porte bouchée, 0 maison sur la rue sur 1 001 immeubles : mon contrôle confirme celui de Studio. L'entrée des Portes, une route en lacet qui descend devant la ville, est une très belle idée.

1. **Le Grand Marché et les Enclumes se ressemblent trop.** Les deux ont une place ronde au milieu, des rues en étoile, un boulevard planté d'arbres en anneau et un contour rond. Mesuré : l'anneau est complet à 92 % (rayon 272) au Grand Marché, à 91 % (rayon 202) aux Enclumes. Correction : aux Enclumes, casser « Tour des Forges » en deux rues qui suivent la pente, et remplacer la Place du Marteau par une cour longue entre deux rangées de forges. Garder l'anneau au seul Grand Marché.
2. **La porte sud n'est pas dans le plan des Portes** (`fixes = {}`). Réserver `porte_sud_bas` (128 × 63) et `porte_sud_haut` (105 × 37) au bout de la Montée, vers (−850, 1899), avec le mur de chaque côté.
3. **Les repères sont cachés par les maisons.** Le relief laisse voir la Tour de la Guilde, la Bibliothèque et la Cathédrale depuis les places. Avec les immeubles, il reste :
   | Place | Vu d'au moins un cinquième de la place |
   |---|---|
   | Place des Arrivants (−760, 1480) | rien |
   | Grand Marché (−700, −500) | Tour de la Guilde, 24 % |
   | Place du Marteau (−2920, −860) | Mont Ardent, 32 % |
   | Les deux faubourgs | rien |

   Correction : laisser un couloir de 30 studs, ou des toits bas sur 230 studs. Au Grand Marché, cap 34° vers la Bibliothèque : c'est presque l'axe du Cours des Savoirs. Aux Arrivants, cap 336° vers la Tour. Aux Enclumes, cap 349°.
4. **Rues trop raides pour une charrette** : Rue des Lanterniers 82 % en (−701, 1507) ; Rue des Vergers 67 % en (−823, 833) ; Rue des Potiers 57 % en (−707, 866) ; Montée de la Porte 50 % en (−804, 1524), alors que c'est l'entrée de la capitale. La reprendre à 12 % au plus ; pour les autres, un escalier.
5. **Même immeuble à moins de 30 studs**, 7 paires aux Enclumes (`ville_141` en (−3057, −1141) et (−3106, −1186) ; `ville_105` en (−3246, −926) et (−3248, −873)), 2 aux Portes, 1 au Grand Marché, 1 au faubourg sud. 53 modèles pour 264 immeubles aux Enclumes : y ajouter le style marchand à l'est.
6. **Les bords des immeubles `ville_*` restent à refermer** (statut « à corriger » chez Atelier).
7. **Restent à dessiner** : Savoirs, Quais du Miroir, Tisserands, Ville Basse, Lices, Colline des Veilleurs, Vieille Ville. À raison de 70 immeubles chacun, on arrive aux 1 500 prévus. Leur donner sept formes différentes : port en croissant pour les Quais, ruelles tordues sans place pour la Ville Basse, longue piste pour les Lices, terrasses pour la Colline.

## 3. Port-de-Mareval
Sources : `cote_plan.py`, `mareval_plan.json`, planche `plan_mareval_large.jpg`.

**À garder.** Le bassin en fer à cheval, la chaîne, les trois terrasses et le Grand Degré face à la mer : une ville qu'on reconnaît d'un coup d'œil.

1. **77 bâtiments pour 250 à 400.** Les terrasses sont à moitié vides : 14 bâtiments sur le quai, 30, 21 et 12 au-dessus. Remplir chaque terrasse en rangées serrées (mitoyennes de 16 à 24 studs) en donne déjà environ 160, puis ouvrir une Ville Haute derrière la crête et un quartier de pêcheurs sur la rive nord.
2. **Trop peu de modèles** : huit maisons, dont quatre font 58 des 71 maisons. `mareval_maison_1_redents` revient 16 fois, `_2_ardoise` 15. Sept paires identiques à moins de 30 studs, dont (−27721, 1267) et (−27655, 1310). Il faut 12 maisons de plus (liste à venir dans `ASSETS_MANQUANTS.md`) ; en attendant, alterner aussi `_3`, `_4` et `_5`.
3. **Cinq paires de maisons s'interpénètrent** d'environ 40 studs², par les angles des rangées courbes : (−27603, 1040), (−27938, 660), (−27461, 1042), (−27440, 1180), (−27719, 1525). À revoir de près ; c'est peut-être un débord de toit.
4. **Un seul repère depuis le quai** : le sémaphore. Le Phare des Brisants est caché par une colline ; il manque 18 à 52 studs. Relever la colline du phare de 60 studs le rendrait visible de la terrasse et du quai.
5. **Services absents** : forge, écurie, hospice, poste de garde, maison d'Oreline. La halle est celle du Val d'Aube repeinte : à remplacer par une vraie criée.

## 4. Brèchemoulin
Plan de l'agent `pose` pas encore poussé. Trois conseils, mesurés sur le relief figé.
1. **L'entrée de la Cave est tranchée : (−2864, 4992)**, sous le grand moulin (`RELIEF_VILLES.md`). La position (−3150, 5300) de `carte_orrevane.json` est périmée. Le moulin se pose donc au-dessus de cette entrée, et sa porte ne doit pas la boucher.
2. **Quatre repères sont possibles depuis le carrefour** (−2940, 5060) : Tour de la Guilde (cap 355°), Bibliothèque (25°), Cathédrale (30°) et le grand moulin. Ne rien construire de haut dans les 230 studs au nord et au nord-est.
3. **Manquent quatre bâtiments** : auberge, forge, écurie de Nell, poste d'Ulric.

## 5. Anciens plans (`plan_brechemoulin`, `plan_anse_aux_mouettes`, `plan_port_de_mareval`, `VillePlanData.lua`, `30_villes.luau`, `11_port_mareval.luau`)
Bien réglés, mais faits pour l'ancien monde : mauvaises positions, 256 immeubles de capitale pour un village, 179 maisons de séries refusées (`village_*`, `campagne_*`). À ranger comme archives pour que personne ne les repose.

## 6. Avant de poser
- Depuis cette relecture, le terrain des 14 lieux est figé (`docs/refonte/RELIEF_VILLES.md`). J'ai refait les relevés : seul Auréval a encore bougé, de 1,6 stud en moyenne. Les mesures ci-dessus restent valables ; les pentes d'Auréval sont à reprendre sur le sol final.
- `relecture.py` se relance en une minute sur tout nouveau plan.
