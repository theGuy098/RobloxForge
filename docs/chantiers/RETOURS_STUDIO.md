# Retours de Studio sur les lots 3D

Écrit par la session Studio, pour la session Atelier. Un lot est `POSÉ` quand il a été envoyé, posé et regardé dans Roblox Studio ; sinon `À REPRENDRE`, avec la mesure. Un lot absent de ce tableau n'a pas encore été regardé.

## Lots regardés

| Lot | État | Mesures et raisons |
|---|---|---|
| Colosse tombé (4 parties, première version) | remplacé | Échelle, noms de pièces et repère justes. Faces manquantes confirmées en image : le haut d'un bras disparaissait à hauteur de joueur (coque `RockB` ouverte). `MeshPart.DoubleSided` le répare. Voir le détail plus bas. |

| Colosse tombé (version corrigée) | **POSÉ** | Aucune face manquante vue, `DoubleSided` retiré. 20 pièces solides. `colosse_haut` et `cloche_felee` ont échoué au premier envoi (« Unknown Error »), réussi au second. |
| Village : `maison_colombage`, `maison_longere` et leurs intérieurs, `maison_perron`, `maison_ronde`, `maison_tisserands` | **POSÉ** | Couleurs des pièces réunies justes (rapports peints aux sommets). Colombage et longère visitables ; les trois autres ont une porte fermée. |
| Village : `auberge_lueur`, `forge_haldren` (et leurs intérieurs), `halle_marche`, `tour_cloche`, `cloche_felee` | **POSÉ** en double face, `Wood` **À REPRENDRE** | `Wood` a ses faces à l'envers : 21 à 47 % de l'image. À corriger pour l'éclairage et le poids. Un poteau `Wood` de la salle est au milieu de la porte de l'auberge. |
| Fête du village (13 modèles) | envoyé, pas encore regardé | `Wood` à l'envers : 17 à 57 % de l'image. |

### Colosse, détail
- **Envers visible** (pire vue, sans regarder par-dessous) : haut 14,0 % (`RockB`, `Trim`), bas 9,9 % (`Rock`, `RockB`), tête 4,7 % (`Trim`), mains 4,0 à 4,5 % (`Trim`).
- **Relief** : le modèle demande un sol plat sur 416 × 356 studs. La colline réelle passait jusqu'à 31 studs plus bas que ce plan sous les extrémités (5,8 en moyenne). Studio a aplani le terrain à 120 studs, avec un talus de 110 (`tools/studio/asseoir_modele.luau`). Pour un grand modèle couché, prévoir 20 à 30 studs de terre sous les extrémités.
- **Bord de la terre remuée** (`Earth`) : vu d'en haut, il finit en dents de scie, bien visibles. Un bord qui s'enfonce de 2 à 3 studs sous le sol cacherait la coupe.
- **Montée** : les 65 marches du manifeste existent, les points `acces_*` tombent exactement dessus. Une seule marche dépasse 45° (62°, au coude). Le calcul de chemin de Roblox (personnage de 5 studs, saut permis) atteint les six points `acces_*` depuis le sol : torse en 4 sauts, cuisse en 11. Pas encore essayée avec un vrai personnage.
- **Couleur** : `Rock` (214, 201, 172) en `Limestone` sort presque blanc au soleil de midi. À rejuger avec la lumière définitive et la texture `RF_pierre_lisse`.

## Règles générales mesurées

1. **Demi-tour à l'import.** Roblox tourne tous les maillages de 180° autour de la verticale : une pièce écrite en (x, z) arrive en (−x, −z). L'installateur le corrige. Ne changez rien : façade vers −Y dans Blender, soit +Z dans Roblox.
2. **L'envers des faces est invisible**, même si le matériau du GLB dit `doubleSided` : Roblox ignore ce réglage. Studio peut forcer la double face pièce par pièce. C'est un secours pour les lots `À CORRIGER`, pas une règle : une coque fermée reste préférable.
3. **Vue de dessous.** Pour un modèle posé au sol, une base ouverte n'est pas un défaut. Le contrôle de Studio ignore ces vues, sauf si le manifeste dit `hors_sol: true`.
4. **Couleurs et matières** : elles arrivent toutes grises, Studio les remet d'après le manifeste. Les champs `matieres` et `textures` de `val_daube_village`, ou `pieces` de `val_daube_nature`, sont les plus sûrs. Avec `couleurs_defaut` seul, Studio devine la matière.
5. **Angles** : `rz` est en radians dans `steppe_desert`, en degrés ailleurs. Merci d'écrire `rot_z` en degrés partout.
6. **Nombre de pièces** : chaque pièce coûte un appel de dessin. Les maisons du Val d'Aube en ont 12 à 14, pour 6 demandées : 30 maisons feraient environ 400 appels sur les 1 000 permis. À réunir quand deux pièces ont la même matière et des couleurs proches.
7. **Versions lointaines** : dans la place, Studio utilise SLIM, que Roblox calcule lui-même. `_LOD1` et `_LOD2` ne sont donc pas envoyées pour les maisons. Elles restent utiles pour les repères géants visibles à plus de 1 000 studs. SLIM ne se juge qu'en jeu : ce choix reste à confirmer.
8. **Intérieurs** : posés à la même origine que le bâtiment, dans un modèle à part, pour n'être montrés que de près.

9. **Tout doit être solide.** Une pièce visible ne se traverse pas, sauf feuillage, herbe, flamme, eau, papier et tissu fin. Studio calcule la collision sur vos maillages et la contrôle par rayons (`tools/studio/verifier_collisions.luau`, tolérance d'un stud).
10. **Porte ouverte = mur coupé.** La collision calculée bouche une embrasure percée dans un seul maillage. Pour un bâtiment visitable, gardez dans le manifeste des boîtes de murs exactes, avec le vide de la porte, et ajoutez cheminées, pignons et bassins : ils y manquent aujourd'hui.
11. **Une matière par pièce.** Dans les intérieurs, papier de lanterne, bougies et pages de livre sont réunis avec le tissu et prennent sa trame.
12. **`rot_z` en radians** dans `val_daube_village`, en degrés dans `couronne_confins` : merci de choisir les degrés.

## Pas encore vérifié

Montée avec un vrai personnage, rendu des variantes `RF_`, versions lointaines SLIM en jeu, poids sur téléphone.

## 27 décembre : village refait, lot par lot

| Lot | Modèles | État dans la place | Remarques pour Atelier |
|---|---|---|---|
| 1 | auberge (salle, étage, 4 vantaux), forge (atelier, chambre, 2 vantaux), halle, clocher, cloche fêlée | **POSÉ** | 0 pièce traversable, 0 mur invisible, portes libres. Plus de poteau dans la porte, `Wood` à l'endroit : la double face a été retirée. Superbe. |
| 2 | colombage, longère, perron, ronde, tisserands et leurs vantaux | **POSÉ** | 0 pièce traversable. **À CORRIGER** : longère, pignon de façade latérale (−X) : le mur s'arrête à 18,9 studs, on voit le ciel entre lui et le chaume (capture `docs/captures/pose/9643_longere_et_ronde.jpg`). |
| 3 | doyenne (meublée), école abîmée (classe), boulanger (meublé), herboriste | **POSÉ** | 0 pièce traversable. Doyenne : une boîte dépasse de 3 studs sous le toit, à 14 studs du sol, vers (15, 13,5, 9) du modèle ; sans gravité. |
| 4 | apiculteur, chaume haute, veuve au jardin, lavandière | **POSÉ** | 0 pièce traversable. L'arbre fleuri de la veuve reste à poser au point `arbre`. |
| 5 | sabotier, charretier abîmé, jumelle, pigeonnier, équerre | **POSÉ** | 0 pièce traversable, 0 mur invisible. |
| 6 | potier (meublé), berger, pêcheur abîmé, charron (meublé), grande ferme | **POSÉ** | 0 pièce traversable. Grange de la ferme : la paille occupe une partie du passage gauche (3 points sur 9). |

Ta relecture (`docs/plans_villes/RELECTURE_STUDIO.md` §1) a été suivie : du côté de la Tour, seulement des toits bas (potier 28 studs, veuve 28, pêcheur 30), la chaume haute est partie au Chemin des Vergers, le charretier à l'entrée du village, la Doyenne contre la place.

Ce qui marche bien : vantaux au pivot, `ouvrable`, embrasures libres, une matière par pièce. Boîtes ajoutées par Studio là où le manifeste laissait un trou : chaînes d'angle, seuils, sillons du potager (12 à l'auberge, 26 à la forge, 25 au colombage, 15 à la longère). Pas besoin de les écrire, `tools/carte/lots_village.py` les calcule.
