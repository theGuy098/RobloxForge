# Selvent : ville de tentes (modèles 3D)

## Livré (`art/export/carte/selvent/`, `manifeste.json`)
- Lot 1 (`art/blender/carte/selvent_lot1.py`, socle commun) : `selvent_yourte_famille` (visitable), `selvent_yourte_aieule`,
  `selvent_yourte_chef` (visitable), `selvent_yourte_double`, `selvent_tente_noire`, `selvent_chariot_maison`, `selvent_chariot_yourte`.
- Lot 2 (`selvent_lot2.py`) : `yourte_du_serment` (visitable), `auberge_des_essieux`, `forge_de_la_khane`, `haras_bairek`,
  `marche_sous_la_voile`, `puits_a_sec`, `tour_de_guet_pliante`, `chariot_cousu`.
- Chaque modèle : LOD1, LOD2, collisions, points, lumières. Vantaux en GLB à part (`<nom>_porte*.glb`), intérieurs en `<nom>_interieur.glb` (même origine).
- Planches : `art/preview/carte/selvent_lot1.png`, `selvent_lot2.png`.
- Lot 4 (`selvent_lot4.py`, planche `selvent_lot4.png`) : `selvent_yourte_auvent`, `selvent_sellier`, `selvent_feutrier`,
  `selvent_tente_perches`, `selvent_tente_longue`, `selvent_yourte_guerrier`, `selvent_sechoir_viande` (fermés ou ouverts, sans intérieur),
  `tente_des_contes` (ouverte) et `yourte_blanche` (visitable, trois lits).
- Lot 3 (`selvent_lot3.py`) : `selvent_enclos_clan`, ovale de branches tressées 43,8 x 33,2 (fiche 42 x 34), entrée de 16 studs en façade ;
  vu dans `art/preview/carte/cantelame_lot3.png`.

## Pose dans Studio
- Façade -Y (GLB : +Z), sol à z = 0, plancher des yourtes à 0,3 ; les pilotis descendent jusqu'à 3 studs sous le sol.
- Portes : `pivot` = axe des gonds, au sol ; le vantail de droite (porte double) est déjà orienté dans son GLB.
- Pièce `Bande` = couleur de clan : appliquer un `habillages[].couleurs.Bande` du manifeste.
- Pièce `Glow` en Neon ; une lumière à chaque entrée de `lumieres`.
- Tour de guet : poser un `TrussPart` selon `echelle` du manifeste, sinon la plateforme n'est pas accessible.

## Contrôles
- `sh tools/blender/file4.sh tools/blender/controle_studio.py -- selvent` ; `python3 tools/verifier_faces.py --sans-dessous --seuil 3`.
- Marche simulée sur les boîtes (fonctions de `hautepine_parcours.py`) : portes libres, points atteints, sauf le haut de la tour (échelle).

## Non vérifié, reste
- Rien n'a été vu dans Roblox Studio.
- Non fait ici : `mat_des_rubans` (autre agent), priorités 2 et 3.
- Cale de yourte et brise-vent : déjà dans `art/export/carte/ouvrages/`.
- La pente du plan (jusqu'à 6,5 studs) dépasse les 3 studs de pilotis : ajouter `cale_de_yourte` sous les yourtes concernées.
