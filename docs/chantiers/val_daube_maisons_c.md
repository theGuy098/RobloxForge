# Maisons du Val d'Aube, troisième série (8 maisons, 2 intérieurs)

Modèles : `art/export/carte/val_daube_maisons_c/` (GLB, `manifeste.json`, `controle_studio.json`, `controle_collisions.json`).
Code : `art/blender/carte/val_daube_maisons_c.py` (lanceur), `_socle.py` (outils), `_lot1.py`, `_lot2.py`, `_lot3.py`, `_interieurs.py`, `_planche.py`.
Bibliothèque importée sans modification : `val_daube_maisons_outils.py` (série B).
Planches : `art/preview/carte/val_daube_maisons_c_{lot1,lot2,lot3,interieurs}.png`.

## Ce qui existe
| Modèle | Triangles | Silhouette et métier | Vantaux |
|---|---|---|---|
| `maison_boulanger` | 19 974 | pignon à épis, étal rayé, four en saillie sur la rue | `_porte` |
| `maison_boulanger_interieur` | 13 999 | boutique, fournil, coin de vie, chambre | |
| `maison_lavandiere` | 19 810 | ardoises bleues, galerie à linge, canal | `_porte` |
| `maison_berger` | 14 323 | lauzes ocre jusqu'au sol, bergerie, cabane ronde à fromages | `_porte` |
| `maison_charron` | 15 572 | grange à toit brisé, roue géante au fronton, charrette | `_porte_g`, `_porte_d` |
| `maison_charron_interieur` | 12 668 | atelier, poêle, roue au palan, mezzanine habitée | |
| `maison_herboriste` | 19 716 | flèche tordue, lucarne-séchoir, serre, carrés de simples | `_porte` |
| `maison_jumelle` | 19 805 | deux pignons, deux familles, une cheminée, corde à panier | `_porte_gauche`, `_porte_droite` |
| `maison_veuve_au_jardin` | 23 944 | petite chaumière à paupière, banc rond, deux chaises | `_porte` |
| `maison_chaume_haute` | 14 662 | meule de chaume à trois rangs, escalier extérieur | `_porte`, `_porte_etage` |

6 pièces au plus (`Wall`, `Stone`, `Roof`, `Wood`, `Glass`, `Divers`), 10 000 triangles au plus par pièce, 40 x 44 studs au plus au sol.
Le soubassement descend à 3 studs sous l'origine.

## Brancher
Mêmes champs que la série B. Repère Blender (Z en haut, façade -Y, sol z = 0), studs et degrés ; Roblox = (x, z, -y).
1. Poser le GLB. L'intérieur (`interieur`) se pose à la **même origine**, à montrer de près seulement.
2. Pour chaque entrée de `portes` : `vantail` au `pivot`, tourné de `rot_z` (fermé) ; ouvert = `rot_z + angle_ouvert`.
   Le charron a **deux** battants : ouvrir `porte_g` et `porte_d` ensemble (angles opposés).
3. `visitable: false` : la porte est un décor, un bloc plein ferme l'embrasure. Visitables : boulanger et charron.
4. Créer les boîtes de `collisions` (`centre`, `taille`, `rot_z`, `pente` ; rotation = Rz(rot_z) x Rx(pente)), celles de la maison et,
   quand l'intérieur est affiché, les siennes (sol, escalier, étage, meubles). Les mailles restent sans collision.
5. `points` : repères de jeu (`boulanger_comptoir`, `client`, `charron_etabli`, `chaise_veuve`, `chaise_vide`, `palier`...).
   `lumieres` : lumières ponctuelles (position, couleur, portée, intensité).
6. `matieres` et `textures` : une par pièce ; les nuances sont dans les couleurs de sommet. `Divers` = SmoothPlastic sans trame.

## Refaire
```
L=art/blender/carte/val_daube_maisons_c.py
sh tools/blender/file4.sh $L -- --lot 2                      # ou --only maison_charron,maison_charron_interieur
sh tools/blender/file4.sh $L -- --vues maison_charron --angles face,haut,arriere2 [--ouvert] [--soir]
sh tools/blender/file4.sh $L -- --vues maison_charron --angles "cam:0;-2;7;9;6;5;16" --suffixe i1   # vue intérieure
sh tools/blender/file4.sh $L -- --collisions                 # boîtes contre maille
```
Ajouter une maison : une fonction décorée par `@modele(nom, notes, teintes, metier, interieur, lot, matieres=)` dans un lot.

## Vérifié ici (hors Studio)
- `controle_studio` : 0 erreur sur les 21 GLB. `verifier_faces.py` : aucun GLB au-dessus de 0,4 %.
- Collisions : 1,8 % au plus de la maille à plus d'un stud d'une boîte ; embrasures du boulanger et du charron libres sur 4 x 8 studs.
- Rendus Blender de toutes les maisons et des deux intérieurs regardés et corrigés.

## Pas vérifié
- Rien n'a été chargé dans Roblox : rendu des matières, lumières, poids à l'écran, marche dans l'escalier, porte qui tourne.
- Passage du joueur entre les meubles : jugé sur plan et sur image, pas mesuré.
- Le battant ouvert contre les meubles du charron n'a été vu qu'en image.

## Reste et remarques
- Pas de versions lointaines (consigne).
- Collision en boîtes des toits de chaume : approchée, un joueur sur le toit flotte ou s'enfonce d'environ un stud par endroits.
- `maison_veuve_au_jardin` est livrée **sans arbre** : Studio le pose au point `arbre` (détails dans `a_poser` du manifeste : 22 studs de haut,
  fleurs roses et blanches, tronc de 1,4 stud de rayon au plus dans le banc rond, houppier de 8 studs de rayon au plus).
- La série B a déjà un charron (`maison_toit_b`, tour carrée et hangar à roues) : à éloigner de celui-ci, ou à renommer d'un côté.

## Lot 4 : écurie du passeur et poste de garde (27/12, hors Studio)
| Modèle | Triangles | Vantaux | Intérieur |
|---|---|---|---|
| `ecurie_passeur` | 21 812 | `_porte_g`, `_porte_d` (demi-battants ouverts) | `ecurie_passeur_interieur` (15 928) |
| `poste_de_garde` | 14 560 | `_porte` | `poste_de_garde_interieur` (3 312) : salle de garde, armurerie, escalier du guet |

- Planche : `art/preview/carte/val_daube_maisons_c_lot4.png`. À poser vers (-545, 7045) et (-500, 6775).
- `controle_studio` : 0 erreur. `verifier_faces` : 0 objet au-dessus de 0,4 %.
- `--collisions` : poste de garde ok. L'écurie reste en « ERREUR » : maille sans boîte 2,3 % et 2,4 % (seuil 2 %), faîte et charpente hors d'atteinte ; portes libres.
- L'écurie dépasse le budget (21 812 pour 20 000) et l'emprise en profondeur (-23 pour -22).
- L'escalier du guet est dans l'intérieur : sans lui, on ne monte pas. Marche dans l'escalier non vérifiée (ni par calcul ni dans Roblox).
