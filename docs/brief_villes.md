# Brief commun : villages et villes à grande échelle (demande de l'utilisateur, 22 décembre, 18 h 20)

« Les villes sont trop petites et les bâtiments trop peu qualitatifs. Un village = 60 à 120 maisons, avec petits champs, petites boutiques, moulins. Une ville = des centaines d'appartements et de bâtiments différents, avec plusieurs quartiers et des parcs. Des centaines de modèles de maisons de village, d'immeubles, de chalets, d'ermitages, de grandes maisons de campagne. »

Lis aussi `docs/brief_premium_3d.md` (autocritique obligatoire, outils, files d'attente). En cas de différence, ce fichier l'emporte.

## Méthode : des générateurs, pas des modèles un par un
Chaque famille est un programme Blender à graine fixe. Il assemble des volumes, toits, fenêtres, portes, balcons, cheminées, annexes et détails selon des règles, puis exporte des dizaines de bâtiments vraiment différents (silhouette, étages, plan en L ou en T, toiture, façade, teinte). Un changement de couleur seul ne compte pas comme un nouveau modèle.
Autocritique sur 8 modèles pilotes jusqu'à 8/10, puis génération en série, puis contrôle d'une planche de tout le lot : retire les ratés et les doublons.

## Contrat technique (identique pour tous, sinon rien ne s'assemble)
- 1 stud = 1 unité. Joueur de 5 studs, porte de 7,5, étage de 11 à 12. Avant = -Z, pivot au sol, au centre de l'emprise.
- Emprises multiples de 4 studs. Façade de porte sur le bord avant.
- Une maison = 3 MeshPart au plus (mur et décor, toit, vitres), couleurs par sommet ou par matière, aucune texture à envoyer. Les vitres s'appellent `Vitres` (l'éclairage de nuit s'en sert).
- Triangles, modèle proche : maison 900, chalet ou ferme 1 200, immeuble 1 500, bâtiment remarquable 2 500.
- CHAQUE modèle a sa version lointaine : 1 MeshPart, 120 triangles au plus, même silhouette et mêmes teintes, nom + `_loin`.
- Exports : `art/export/premium/villes/<famille>_<nn>.glb`, 30 à 40 bâtiments par fichier, 10 Mo au plus. Catalogue `art/export/premium/villes/<famille>.json` : id, famille, style, emprise [x, z], hauteur, étages, triangles proche et loin, position de la porte, quartiers ou climats conseillés.
- Planches : `art/preview/premium/villes/`.

## Répartition
| Agent | Famille | Objectif |
|---|---|---|
| maisons_cote | `village` : maisons de village, boutiques de village, moulins, granges, puits, lavoirs, clôtures et petits champs | 120 |
| maisons_moulin | `campagne` : chalets, ermitages, fermes, grandes maisons de campagne, manoirs ; plus le moulin et la guilde de Brèchemoulin déjà commencés | 120 |
| immeubles | `ville` : immeubles d'appartements, rez-de-chaussée commerçants, hôtels particuliers, bâtiments publics, plusieurs styles de quartier | 150 |
| urbanisme | plans des villages et de la ville, quartiers, rues, parcs, champs, terrain, distances d'affichage | tout |

## Téléphone
240 000 triangles de décor au plus à la fois. Une ville entière ne tient qu'avec les versions lointaines et le chargement par morceaux : c'est l'agent urbanisme qui fixe la méthode.

## À prévoir
L'utilisateur enverra trois bâtiments immenses de 600 × 600 studs à placer dans des villes.

## MESURÉ PAR LE PILOTE dans Studio (22 décembre, 19 h 15, lot ville_01, asset 81860779987614)
Obligatoire pour les trois familles :
1. **Couleurs par sommet : elles arrivent bien dans Roblox.** Mais Roblox lit COLOR_0 comme du sRGB : écris la valeur sRGB telle quelle (v / 255), SANS conversion linéaire. Avec la conversion, tout est trop sombre et trop saturé (rouge brique devenu rouge vif, crème devenu orange).
2. **Teinte de la pièce :** l'import met Part.Color à gris (163, 162, 165), qui se multiplie avec les sommets. Le script de pose doit mettre `Color = blanc` et `Material = SmoothPlastic`.
3. **Orientation :** un avant à -Z dans le GLB arrive à +Z dans Studio (demi-tour). Écris donc l'avant à +Z dans le GLB pour obtenir -Z dans Studio. Le catalogue JSON décrit le résultat dans Studio.
4. **Noms :** `ville_001_loin` a donné une pièce nommée `ville_001_loin_loin`. Le script de pose cherche la pièce par type, pas par nom exact.
Une porte en retrait sous une arcade ne doit pas être bouchée : collision `Default` ou boîtes simples pour ces modèles.

## Contrôle obligatoire : faces à l'envers (23 décembre)
Roblox ne dessine pas l'envers d'une face, Blender si : un défaut reste donc invisible sur tes planches. Avant toute livraison, rends une vue où l'envers des faces est en magenta (nœud Geometry > Backfacing, ou le contrôle de `art/blender/premium/villes_immeubles.py`) et corrige tout magenta visible de l'extérieur, versions lointaines comprises. Exception : les cartes de feuilles, en MeshPart.DoubleSided.
Outil exact et commun, à passer sur chaque GLB avant livraison : `python tools/verifier_faces.py <fichier.glb>` (26 vues, environ 10 s par monstre, tout objet « PERCÉ » est à corriger ; `verifier_c.py` ne voit pas une pièce à moitié retournée).

