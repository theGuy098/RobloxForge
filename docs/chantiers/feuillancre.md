# Feuillancre, village suspendu : modèles 3D

Scripts : `art/blender/carte/feuillancre_lot1.py` (formes communes et maisons), `feuillancre_lot2.py`, `feuillancre_lot3.py`, `feuillancre_lot4.py`. Lanceur et manifeste : ceux de `hautepine.py`.
Exports : `art/export/carte/feuillancre/` (GLB, LOD, vantaux, `manifeste.json`). Planches : `art/preview/carte/feuillancre_lot1.png`, `lot2.png`, `lot3.png`, `lot4.png`.

## Livré
- Lot 1 : `feuillancre_maison_` nid, goutte, bambou, racine, teinturier, feuille, etages, soie. Visitables : nid et bambou (`_interieur`).
- Lot 2 : `arbre_pilier_a`, `_b` (réserve au pied, visitable), `_c`, `auberge_feuillancre` (visitable, `_interieur`), `halle_aux_encres` (ouverte),
  `feuillancre_passerelle_18`, `feuillancre_passerelle_6`, `feuillancre_plancher`.
- Lot 3 : `fleur_mere` (+ `_entrouverte`, `_ouverte`, `_epanouie` : même origine, on remplace l'un par l'autre ; la dernière fait 90 de large),
  `atelier_ombeline` (visitable, `_interieur`), `ecurie_des_racines`, `forge_du_sol` (seule maison de pierre), `guet_de_la_tige`, `maison_etreinte`.
- Lot 4 : `feuillancre_appentis` (encres ; `_cordes`, `_paniers`), `feuillancre_maison_` cordier, ruche, cosse, double, serre, champignon (closes),
  `maison_des_baumes` (on y entre, `_interieur`), `tribune_floraison` (on y monte). Vantaux du lot : entrées `type: vantail` au manifeste.
- Feuilles des toits : couleurs de sommet (dégradé pied-pointe, nuance par feuille, nervures plus sombres), sans triangle de plus.

## Raccords (liaisons)
- Tablier à **z = 4** pour les trois pièces ; z = 0 est le bas du filet ou des étais : poser l'origine 4 studs sous le plancher voulu.
- `raccords` du manifeste : milieu du bord, `rot_z` = direction de sortie, `largeur`. Passerelles : 32 de long, bout à bout, sans flèche.
- Plancher : octogone à côtés de 24 (apothème 28,97), trou de 28 pour le tronc, raccords de 18 aux quatre côtés cardinaux, diagonales closes.
- Tout côté cardinal **sans** passerelle reçoit `feuillancre_plancher_bouchon.glb` (sinon on tombe) ; avec un fil de 6, `..._bouchon_6.glb`.
  `mobiles` ne donne qu'une place par bouchon (exemple) ; `usage` et `collisions` (repère du bouchon) disent le reste.
- Arbres : `..._consoles.glb` à part, origine au dessus du tablier, à monter entre 24 et 64 (posé à 40).

## Branchement
- Façade -Y, angles en degrés, portes en GLB à part. Couleur vue = `couleurs_defaut` x couleur de sommet.
- Les maillages des GLB portent le seul nom de la pièce : le contrôle Studio ignore tout nom contenant « feuill », il aurait ignoré le domaine entier.

## Contrôles faits (Blender, rien dans Studio)
- `controle_studio.py -- feuillancre` : 0 erreur. `verifier_faces.py --sans-dessous --seuil 3` : 0 objet au-dessus.
- Marche (`feuillancre_lot3.py -- --marche`) : maisons, arbres, lieux des lots 2 et 3 passent. Les liaisons y échouent parce que l'essai part du sol ;
  relancé depuis un raccord à z = 4, tous leurs points sont atteints (essai hors dépôt).

## Réserves
- Plan : `passerelle`, `plancher` et bouchons ne sont pas dans `modeles_a_faire` ; les planchers irréguliers du plan restent à faire par Studio.
- Emprises dépassées de moins de 1 stud (racine, feuille, halle) ; couronnes des arbres d'environ 130, au-delà des 28 à 34 du tronc.
- Collisions en boîtes approchées sur les formes rondes (le relevé automatique montre des zones traversables et des débords).
- Halle aux encres : coffre en cosse, fermé, sans pièce mobile. Balcon, hamacs : décor, pas de siège ni d'interaction.
- Fleur-Mère : la rampe de la Vrille n'est pas fournie ; collision sur la tige et les racines seulement, on ne marche pas sur les pétales.
- Guet : échelle et vigie en collision de rampe, non essayées. Porte de la maison étreinte : vantail derrière les nœuds, à laisser fermé.
- Lot 4 : dépassements d'environ 1 stud (appentis en profondeur, cosse et double en largeur, tribune) ; verrière de la serre à régler
  en transparence dans Studio ; la console du champignon dépasse de 3 studs sous le plancher (à poser en bord de vide).
- Les vantaux des lots 1 à 3 n'ont pas d'entrée `type: vantail` (entrées existantes laissées telles quelles).
