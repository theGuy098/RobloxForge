# La Grande Bibliothèque d'Auréval

Une cité-bibliothèque gothique : quatre nefs en croix, une rotonde centrale sous une coupole de vitrail, 36 salles, 16 galeries, 4 cloîtres, 8 cours et des archives souterraines. Aucun symbole religieux réel.

- **Dimensions** : 2 520 × 2 520 studs entre murs extérieurs (705,6 × 705,6 m) ; 2 680 × 2 680 studs avec le parvis (750 m). L'allée d'honneur avance encore d'environ 590 studs vers le sud.
- **Surface couverte et visitable** : **81 %** du carré de 2 520 studs. Les 19 % restants sont les 4 cloîtres et les 8 cours, visitables eux aussi (seule la galerie qui borde les cloîtres y est abritée, et n'est pas comptée).
- **Hauteurs** : 50 studs d'un étage à l'autre, soit environ 47 studs libres (13 m). Nefs 231 studs (65 m), coupole environ 530 studs (148 m).
- **Escalier principal** : au centre exact du bâtiment, sous la coupole. Il monte à la mezzanine (+50), puis une hélice dessert les autres balcons. Un second escalier double, dit d'apparat, accueille le visiteur dans la Nef d'Entrée.
- **Tout est relié à pied**, sans téléportation.

Pour importer et poser le bâtiment : voir [`RECONSTRUCTION.md`](RECONSTRUCTION.md). Les archives sont sous terre : si tu poses la bibliothèque sur du terrain, l'option `creuser = true` est **obligatoire**.

## Chiffres du manifeste

| Kits | Meshes uniques | MeshParts posés | Triangles posés | Collisions | Lumières |
|---|---|---|---|---|---|
| 238 | 967 | 31 972 | 17 990 662 | 13 439 | 531 |

Contrôles réussis hors de Studio : les 235 points de passage sont tous accessibles depuis le bout de l'allée ; les 31 972 pièces posées par l'assembleur correspondent au modèle Blender (écart maximal 0,006 stud).

## Secteurs

Vue de dessus, façade en bas (Y négatif dans Blender). Limites entre secteurs : ±447 studs.

| Secteur | MeshParts | Contenu |
|---|---|---|
| A1 | 3 024 | quartier de l'**histoire**, Cloître des Rois |
| B1 | 4 247 | portail, Nef d'Entrée, escalier d'apparat, accueil, Cour de l'Horloger, Cour du Puits, allée d'honneur |
| C1 | 3 003 | quartier de la **nature et de l'alchimie**, Cloître des Simples |
| A2 | 3 302 | quartier des **cartes et des astres**, Nef des Cartes, Cour des Pilotes, Cour des Étoiles |
| B2 | 4 695 | Rotonde, grand escalier, coupole, quatre salles d'angle, début des nefs, archives souterraines |
| C2 | 3 302 | quartier des **métiers**, Nef des Métiers, Cour des Forgerons, Cour des Tisserands |
| A3 | 2 988 | quartier de la **magie**, Cloître des Songes |
| B3 | 4 213 | Nef des Grimoires, trésors et Réserve interdite, Cour des Ormes, Cour des Vents |
| C3 | 3 198 | quartier de l'**écriture**, Cloître des Poètes |

Pose toujours B1, B2 et B3 ensemble : l'axe principal les traverse. Le détail des salles par secteur est dans les tableaux ci-dessous.

## Coordonnées

En studs, repère Blender : X vers la droite, Y vers le fond, façade vers Y négatif. Dans Roblox, relativement à `position` : X identique, Z = -Y. Les niveaux donnés sont les hauteurs réelles du sol au-dessus du terrain.

| Niveau | Hauteur du sol | Où |
|---|---|---|
| Archives | -40 | sous le Vestibule des Archives et la Salle des Reliques |
| Rez-de-chaussée | +4 | partout |
| Étage 1 | +54 | partout |
| Étage 2 | +104 | nefs, rotonde, huit pavillons à quatre niveaux |
| Étage 3 | +154 | rotonde, huit pavillons à quatre niveaux |
| Étage 4 | +204 | dernier balcon de la rotonde |

## L'axe central et les nefs

| Lieu | Centre X, Y | Contenu |
|---|---|---|
| Allée d'honneur | 0, -1660 | 600 studs de long : bassins, arbres, statues |
| Nef d'Entrée | 0, -720 | portail sculpté, escalier d'apparat, tribune, deux étages de balcons, verrière au plafond |
| Rotonde | 0, 0 | douze pans, 483 studs de large : grand escalier, hélice, quatre anneaux de balcons, livres à tous les étages, coupole de vitrail |
| Nef des Grimoires | 0, 720 | même coupe que la Nef d'Entrée, livres de magie |
| Nef des Cartes | -720, 0 | même coupe, atlas et cartes |
| Nef des Métiers | 720, 0 | même coupe, livres des métiers |

## Les 36 salles

Chaque salle fait 240 × 240 studs, avec galerie haute (+54) et livres jusqu'au plafond. Celles marquées « 4 » ont deux tribunes de plus (+104 et +154).

| Secteur | Salle | Centre X, Y | Niveaux | Contenu |
|---|---|---|---|---|
| A1 | Armurerie des Héros | -1140, -540 | 2 | armures et couronnes sous verre |
| A1 | Salle des Chroniques | -540, -1140 | 2 | table ronde, rayonnages d'histoire |
| A1 | Salle des Rois | -1140, -1140 | 4 | colosse, ronde de six rois, vitrines de couronnes, tables de lecture |
| A1 | Salle du Plan-relief | -540, -540 | 2 | maquette de cité, bancs |
| A2 | Observatoire | -1140, 300 | 2 | télescope géant, astronomes, tables de cartes |
| A2 | Planétaire | -540, 300 | 2 | planétaire monumental, bancs en cercle |
| A2 | Salle des Cartes | -1140, -300 | 2 | neuf tables de cartes, casiers à rouleaux |
| A2 | Salle du Globe | -540, -300 | 2 | globe géant, bancs, casiers |
| A3 | Grotte des Cristaux | -1140, 540 | 2 | bassins de cristaux, lutrins flottants |
| A3 | Salle de Divination | -540, 540 | 2 | neuf boules de divination |
| A3 | Salle des Grimoires flottants | -540, 1140 | 2 | ronde de lutrins flottants, grimoires |
| A3 | Salle du Cercle | -1140, 1140 | 4 | cercle runique, quatre mages |
| B1 | Réfectoire | 300, -540 | 2 | quatre buffets, douze tables dressées |
| B1 | Salle des Registres | -300, -540 | 2 | douze fichiers, table ronde |
| B1 | Salon d'Attente | 300, -1140 | 4 | fontaine, douze salons de fauteuils |
| B1 | Vestiaire et Salle des Gardes | -300, -1140 | 4 | coffres, bancs, armures, casiers |
| B2 | Vestibule des Archives | 300, 300 | 2 | colosse, codex, **escalier vers les archives souterraines** |
| B2 | Étude des Brumes | -300, 300 | 2 | huit tables de lecture, mage |
| B2 | Étude du Couchant | -300, -300 | 2 | box d'étude, tables rondes, lectrice |
| B2 | Étude du Levant | 300, -300 | 2 | box d'étude, tables rondes, astronome |
| B3 | Réserve interdite | -300, 540 | 2 | grilles, livres enchaînés, mages, coffres |
| B3 | Salle des Reliques | 300, 540 | 2 | couronnes et codex sous verre, coffres |
| B3 | Salle du Conseil | 300, 1140 | 4 | grande table, quatre rois, codex |
| B3 | Salon des Lecteurs | -300, 1140 | 4 | fauteuils, vasques |
| C1 | Apothicairerie | 540, -540 | 2 | double comptoir, fichiers, tables d'alchimie, plantes |
| C1 | Herbarium | 1140, -1140 | 4 | fontaine, douze bacs de plantes, vasques |
| C1 | Laboratoire d'Alchimie | 540, -1140 | 2 | chaudron, huit tables d'alchimie, bassins de cristaux |
| C1 | Salle du Léviathan | 1140, -540 | 2 | squelette géant suspendu au-dessus d'un parterre |
| C2 | Atelier de Poterie et de Charpente | 540, 300 | 2 | tours de potier, établis |
| C2 | Grande Forge | 1140, -300 | 2 | double forge, enclumes, établis |
| C2 | Horlogerie | 540, -300 | 2 | horloge géante, établis, codex |
| C2 | Salle des Tisserands | 1140, 300 | 2 | treize métiers à tisser |
| C3 | Atelier de Reliure | 540, 1140 | 2 | cinq presses à relier, tables, séchoirs |
| C3 | Grand Scriptorium | 1140, 1140 | 4 | 36 pupitres de copistes, statue de lectrice |
| C3 | Imprimerie | 1140, 540 | 2 | cinq presses, tables, caisses |
| C3 | Papeterie et Séchoir | 540, 540 | 2 | feuilles à sécher, tables, statue de lectrice |

## Les 16 galeries

Chaque galerie relie deux salles : 360 × 240 studs, deux niveaux (+4 et +54), rayonnages, tables et objets du thème.

| Secteur | Galerie | Centre X, Y |
|---|---|---|
| A1 | Galerie des Batailles | -1140, -840 |
| A1 | Galerie des Dynasties | -840, -1140 |
| A1 | Galerie des Légendes | -540, -840 |
| A1 | Galerie des Traités | -840, -540 |
| A3 | Galerie des Oracles | -1140, 840 |
| A3 | Galerie des Runes | -840, 1140 |
| A3 | Galerie des Songes | -540, 840 |
| A3 | Galerie des Sortilèges | -840, 540 |
| C1 | Galerie des Bêtes | 1140, -840 |
| C1 | Galerie des Plantes | 840, -1140 |
| C1 | Galerie des Remèdes | 840, -540 |
| C1 | Galerie des Saisons | 540, -840 |
| C3 | Cabinets d'Étude | 540, 840 |
| C3 | Dortoir des Copistes | 1140, 840 |
| C3 | Galerie des Copistes | 840, 1140 |
| C3 | Galerie des Poètes | 840, 540 |

## Jardins et cours

| Lieu | Centre X, Y | Taille |
|---|---|---|
| Cloître des Rois | -840, -840 | 360 × 360, galerie couverte autour |
| Cloître des Simples | 840, -840 | 360 × 360, galerie couverte autour |
| Cloître des Songes | -840, 840 | 360 × 360, galerie couverte autour |
| Cloître des Poètes | 840, 840 | 360 × 360, galerie couverte autour |
| Cour de l'Horloger | -300, -840 | 240 × 360 |
| Cour du Puits | 300, -840 | 240 × 360 |
| Cour des Ormes | -300, 840 | 240 × 360 |
| Cour des Vents | 300, 840 | 240 × 360 |
| Cour des Pilotes | -840, -300 | 360 × 240 |
| Cour des Étoiles | -840, 300 | 360 × 240 |
| Cour des Forgerons | 840, -300 | 360 × 240 |
| Cour des Tisserands | 840, 300 | 360 × 240 |

## Archives souterraines (-40)

On y descend par le Vestibule des Archives. Deux salles voûtées : **Archives profondes** (285, 350) et **Réserve profonde enchaînée** (300, 480).

## Réglages conseillés dans Studio

Ce sont des valeurs de départ, non essayées dans Studio.

- **Lighting** : `Technology = Future`, `ClockTime = 14`, `Brightness = 2.5`, `Ambient = (78, 68, 58)`, `OutdoorAmbient = (130, 130, 140)`, `EnvironmentDiffuseScale = 0.5`. Le soleil haut fait descendre la lumière par la coupole et les verrières.
- **Atmosphere** (brume) : `Density = 0.22`, `Haze = 1`, `Color = (214, 205, 190)`. **Bloom** : `Intensity = 0.4`, `Threshold = 1.7`.
- **Archives** : une zone locale plus claire, `Ambient` autour de (95, 82, 68).
- **StreamingEnabled** : à activer obligatoirement. `StreamingMinRadius = 256`, `StreamingTargetRadius = 1024`. Au-delà, la silhouette lointaine demande un modèle simplifié, non fourni.
- Laisse `Shadows` désactivé sur les lumières ponctuelles.

## Limites connues

- **Version 2 : matières texturées et détail fin** sur l'entrée, le portail, les rayonnages, les piliers, les fontaines, les arbres et une partie du mobilier. Restent simples : tables d'atelier, machines, maquettes, tableaux peints, vitrines, hautes toitures.
- Les livres sont modélisés un par un sur les deux tablettes du bas ; au-dessus, ce sont des blocs dont la texture dessine les dos.
- Les textures (`art/export/batiments/textures/`) doivent être importées avec le bâtiment : sans elles, il redevient uni.
- Pose et parcours vérifiés par calcul, jamais dans Studio ; performances non mesurées. Le bâtiment frôle la limite fixée de 32 000 MeshParts : essaie-le tôt sur un téléphone.
- Les portes sont fixes et ouvertes, les livres ne s'ouvrent pas, l'eau et les machines ne bougent pas.
- Les 36 salles partagent le même volume. Elles alternent cinq voûtes (plâtre, fresque, boiserie, ciel étoilé, coupole étoilée) et quatre sols (deux marbres, parquet, mosaïque) ; le bas des murs reste en pierre.
- Les meubles n'ont que des collisions simples ; les petits objets n'en ont pas.
- Les jeux de lumière des vitraux sur le sol visibles dans les aperçus viennent de Blender : Roblox ne colore pas la lumière qui traverse le verre.
