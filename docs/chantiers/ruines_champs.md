# Ruines, épaves, armes plantées, vestiges géants (demande 28)

Script : `art/blender/carte/ruines_champs.py` (`--only a,b`, `--planche [--cases 0,3] [--petit]`).
Exports : `art/export/carte/ruines_champs/` (GLB, LOD1, LOD2 si plus de 20 studs, `manifeste.json`).
Planche : `art/preview/carte/ruines_champs.png`. 1 à 4 matières par modèle, usure aux couleurs de sommet
(rouille en coulures, sel sur la côte, poussière en steppe, mousse aux Confins).

## Modèles (24)
- Cimetière des Nefs : `epave_couchee`, `epave_proue`, `epave_membrures`, `mat_brise`, `ancre_geante`, `tas_planches`.
- Dix Mille Lances : `lances_bouquet_a/b/c`, `epee_plantee_a/b`, `etendard_dechire`, `bouclier_plante`,
  `chariot_renverse`, `tumulus_pierre`, `tombe_soldat_a/b`.
- Champ des Géants : `casque_geant`, `gantelet_geant`, `bouclier_geant`, `arche_brisee`, `colonne_tombee`,
  `mur_eboule`, `escalier_perdu`.

## Pose en jeu
- Origine au sol (z = 0) ; les parties enterrées descendent jusqu'à -4 : poser sur sol à peu près plat.
- Façade -Y. Collisions : boîtes du manifeste (`rot_z` en degrés, `pente` pour les inclinaisons).
- `casque_geant` : points `entree` et `interieur`. `epave_couchee` : point `butin`.
- Les buttes de sable ou de terre font partie des modèles (pièce `Sol`) : teinte à accorder au terrain.

## Contrôles
- `controle_studio.py -- ruines_champs` : 0 modèle en erreur.
- `verifier_faces.py --sans-dessous --seuil 3` : 0 objet au-dessus.

## Non vérifié / réserves
- Rien n'a été essayé dans Roblox Studio ; aucune marche d'essai des collisions (casque, escalier).
- Collisions approchées sur les épaves penchées et la voûte du casque (boîtes simples).
- LOD obtenus en retirant les petits morceaux : silhouettes à juger de près de leur distance de bascule.
- Métal martelé très brillant aux aperçus ; lames d'épées un peu marbrées.
- Accrocs de l'étendard encore assez carrés ; l'arche se lit surtout comme deux piles coiffées de claveaux.
