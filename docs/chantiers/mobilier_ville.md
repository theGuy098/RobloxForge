# mobilier_ville (demandes 29 et 32)

Script `art/blender/carte/mobilier_ville.py` (options `--only`, `--vues lot1|lot2|noms`, `--planche`).
Exports `art/export/carte/mobilier_ville/` : 26 modèles + LOD1, `manifeste.json`. Planche `art/preview/carte/mobilier_ville.png`.
Remplace les modèles équivalents de `art/export/carte/mobilier/` (non supprimés).

## Modèles
- Places et rues (14) : `fontaine_vasques`, `fontaine_murale`, `puits_couvert`, `statue_gardien`, `statue_musicienne`,
  `lampadaire_pierre_fer`, `lanterne_murale`, `lanterne_bois`, `banc_pierre`, `banc_bois`, `etal_fruits`, `etal_etoffes`,
  `etal_poteries`, `panneau_affichage`.
- Bords de route (12 fichiers) : `borne_pierre`, `poteau_indicateur`, `abri_voyageur`, `abreuvoir`, `tas_de_bois`, `charrette`,
  `barriere_champ`, `muret_travee`, `muret_angle`, `muret_bout`, `autel_route`, `tonneaux_caisses`.

## Pose (session principale)
- Avant vers -Y (GLB : +Z), origine au sol ; `enterre` = 1 pour les objets plantés (rien à décaler).
- `fontaine_murale` et `lanterne_murale` : dos au plan y = 0 ; la lanterne se pose à `hauteur_pose` = 6.
- Couleurs : appliquer `habillages.a` ou `habillages.b` pièce par pièce (x couleur de sommet). `textures` = `RF_` par pièce.
- `Glow` en Neon, `Eau` en Glass (transparence 0,35, sans collision).
- `collisions` : boîtes (`rot_z` en degrés). `points` : `assise_1..3`, `vendeur`, `client`, `affiche`, `lecteur`, `priere`,
  `fixation`, `son_eau`. `lumieres` : PointLight (position, couleur, portée).
- Muret : travée x = -8 à 8 ; angle entrée (-4, 0) sortie (0, 4) ; bout raccord (-2, 0), à tourner de 180 à l'autre extrémité.
- `barriere_champ` : travée de 10 ; il manque le poteau au dernier bout droit (ajouter une travée ou le masquer par un muret).
- `poteau_indicateur` : les trois flèches sont fondues dans le modèle (angles notés dans `fleches`, non réglables en jeu).

## Contrôles
`controle_studio.py -- mobilier_ville` : 0 erreur. `verifier_faces.py --sans-dessous --seuil 3` : 0 objet.
Contrôle du script : 0 morceau flottant, 4 matières au plus, budgets tenus (264 à 2 660 triangles).

## Non vérifié et limites
- Rien n'a été essayé dans Roblox Studio ; collisions et assises non testées en marche.
- LOD1 obtenu par simplification des formes, pas à un taux fixe (21 à 83 % du complet) ; non regardé en rendu. Pas de LOD2.
- Habillage b non rendu planche en main (vu seulement sur l'étal d'étoffes de la place).
- Statues : visages volontairement lisses, plis simples ; correctes de loin, sommaires de tout près.
