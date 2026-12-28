# Buissons au niveau A (demande 3D n° 15)
## État : terminé côté Blender (16 modèles), rien n'est vérifié dans Roblox

Planche : `art/preview/carte/buissons_pre.png`. `DEMANDES_3D.md` non modifié (ligne 15 à passer à PRÊT).

## Fichiers

- `art/export/carte/buissons_pre/` : `<nom>.glb`, `_LOD1.glb`, `_LOD2.glb`, `manifeste.json`, `controle_studio.json`
- `art/export/vegetation/buissons_pre.png` : atlas unique 1024, gris + alpha
- `art/blender/carte/buissons_pre.py` : `atlas`, `glb [nom...]`, `planche <dossier>` (python3) ; rendus via `file4.sh`

## Modèles (triangles proche / moyen / loin ; hauteur en studs)

buisson_rond_a 928/306/111 (4,7) ; buisson_rond_b 972/322/115 (3,7) ; buisson_haut 1010/339/119 (7,4) ;
noisetier 1179/390/130 (8,9) ; ronces_mures 1188/397/142 (3,9) ; genet 888/300/~100 (5,2) ; hortensia 884/295/99 (4,4) ;
rosier_eglantine 1131/373/126 (4,9) ; fougere_massif_a 876/295/~100 (2,6) ; fougere_massif_b 908/303/107 (3,9) ;
houx_givre 1152/379/127 (6,6) ; buisson_sec_steppe 871/293/102 (3,3) ; epineux_desert 948/301/101 (5,4) ;
massif_jungle 1098/369/127 (4,7) ; buisson_corrompu 1126/363/122 (4,7) ; haie_taillee 889/290/102 (4,5 ; travée de 8).
Chiffres exacts et lieux conseillés (clé `ou`) au manifeste.

## Pose dans Studio

- Pièces `<nom>__ramure` et `<nom>__bois` : MeshPart blanches, texture `buissons_pre.png` (SurfaceAppearance, AlphaMode Transparency).
- Chaque carte a ses deux faces : `DoubleSided` inutile. CanCollide et CanQuery faux (aucune collision, haie comprise).
- `_LOD1` au-delà de 50 studs, `_LOD2` au-delà de 140. Aucun os de vent.
- Haie : bout à bout tous les 8 studs sur X ; ses bouts débordent d'environ 0,7 stud.
- `teintes` du manifeste (dominante, seconde) : repli seulement, la couleur est dans les sommets.

## Contrôles

- `controle_studio.py` : 48 GLB sur 48 sans erreur (aucun maillage ignoré). `verifier_faces.py --sans-dessous --seuil 3` : 0.
- Ce contrôle traite les cartes comme pleines : il ne juge pas la découpe alpha.

## Réserves

- Couleurs de sommet et découpe alpha à vérifier à l'import ; la découpe s'amincit avec les mipmaps.
- Les deux faces d'une carte ne sont écartées que de 0,0004 stud : sans risque si Roblox cache les envers, à voir à l'import.
- Cartes vues par la tranche : traits minces (rosier, fougères). La haie montre un motif de touffes qui se répète.
- Houx : le givre est une teinte claire peinte, sans matière de glace. Buisson corrompu : aucune lueur Neon.
- Emprises larges (jusqu'à 10 studs pour noisetier, fougère_b, jungle, haie). Coût sur téléphone non mesuré.
