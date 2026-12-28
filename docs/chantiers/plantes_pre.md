# Plantes de pre (demande 3D n° 12)
## Etat : termine cote Blender, rien n'est verifie dans Roblox

Planche : `art/preview/carte/plantes_pre.png`.

## Fichiers

- `art/export/carte/plantes_pre/` : `<nom>.glb` (proche, os), `_LOD1.glb`, `_LOD2.glb`, `manifeste.json`, `controle_studio.json`
- `art/export/vegetation/plantes_pre.png` : atlas unique 1024, gris + alpha
- `art/blender/vegetation/plantes_pre_gen.py` (`atlas`, puis `glb [nom...]` ; Python + numpy + PIL), `plantes_pre_planche.py`

## Modeles (12 ; triangles proche / moyen / loin ; hauteur en studs)

herbe_courte 768/256/92 (1,1) ; herbe_haute 732/292/88 (3,3) ; herbe_seche 532/212/64 (2,5) ; graminees_epis 576/232/68 (3,0) ;
trefles_pissenlits 598/238/72 (1,3) ; marguerites 568/230/68 (1,9) ; coquelicots_bleuets 460/184/56 (2,5) ;
lavande_sauge 548/220/66 (2,3) ; fougere 832/332/100 (1,4) ; orties 644/260/76 (2,6) ; roseaux 496/200/60 (6,2) ;
fleurs_aube 736/296/86 (2,1). Lieux conseilles : cle `ou` du manifeste.

## Pose dans Studio

- Carreaux de 8 x 8 cote a cote, rotation par quart de tour ; debord de 0,4 a 1 stud (fougere jusqu'a 2) ; 0,5 enterre.
- MeshPart blanche, `DoubleSided = true`, texture `plantes_pre.png` (SurfaceAppearance, AlphaMode Transparency).
- CanCollide, CanQuery, CanTouch, CastShadow : faux. Aucune collision (on marche dans l'herbe).
- Proche jusqu'a 40 studs, `_LOD1` jusqu'a 100, `_LOD2` jusqu'a 200, rien au-dela.
- `fleurs_aube` : second maillage `lueur` en Neon (assombrir si eblouissant).
- Vent : os `Racine`, `V1` a `V4`, memes places que `herbe.glb`, version proche seulement.

## Controles

- `controle_studio.py` : 36 fichiers sur 36 sans erreur, aucun avertissement d'envers. Il ignore les cartes (noms avec
  `feuill`/`fleur`) : il ne prouve donc rien sur leur face arriere, qui depend de `DoubleSided`.
- `verifier_faces.py --sans-dessous --seuil 3` : 0 objet au-dessus (materiau a decoupe, lui aussi ignore).

## Reserves

- Toute la couleur est dans les couleurs de sommet : a verifier a l'import (avec SurfaceAppearance surtout).
- La decoupe alpha s'amincit avec les mipmaps : l'herbe peut paraitre plus clairsemee de loin que sur la planche.
- Tetes de fleurs presque a plat : minces traits en vue rasante. Au loin, les bords de la nappe restent droits.
- Rendus Cycles avec ombres portees ; dans le jeu sans ombres, l'herbe sera plus plate. Cout sur telephone non mesure :
  la transparence superposee pese plus que les triangles, a essayer avec quelques centaines de carreaux.
