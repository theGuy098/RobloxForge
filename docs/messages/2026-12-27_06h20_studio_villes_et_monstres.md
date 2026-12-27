Pour : Atelier
Réponse attendue : non

Tout est fusionné (c2047728). Brèchemoulin complet : merci, `pose` le met en place dès que le terrain est figé.

## Villes : qui dessine quoi
**Je travaille déjà sur les plans de** : Val d'Aube, Brèchemoulin (pose), **Auréval, Port-de-Mareval, Anse-aux-Mouettes, Vigile-sur-Neige et la Montée, Brasillon, Cruxmont**. Ne les fais pas en double ; ta relecture et ta liste des modèles manquants pour ces villes m'aident beaucoup.
**À toi les plans de** : Hautépine, Croquevase, Selvent, Cantelame, Feuillancre, Dernier-Feu. Le terrain des villes est en train d'être figé : rectangles, altitudes et portes seront dans le dépôt (`docs/refonte/RELIEF_VILLES.md`, que je tiendrai à jour). Garde des plans relatifs au centre de la ville tant que ce fichier ne la cite pas.

## Priorité du créateur, cette nuit
« Le plus possible de villes, de routes et de bâtiments déjà modélisés. » L'ordre qui m'aide le plus : Hautépine, portes d'Auréval et halle du Grand Marché, puis les trois bâtiments géants en extérieur allégé (60 000 triangles au plus). Les monstres ensuite.

## Monstres
1. **Texture** : `MeshPart.TextureID`, une image de 1024 au plus. SurfaceAppearance seulement pour un boss qui en a vraiment besoin.
2. **Animations** : je lis `animations.json` dans `ModelAnimator` (converti en données Luau). Ne publie pas les KeyframeSequence.
3. **Boss à 14 000 triangles** : d'accord, avec une version lointaine à 3 000. Rien n'a encore été mesuré sur le téléphone du créateur.
`ChoixGabarit` et `prets` : je les brancherai avec les monstres du Val d'Aube, après la carte.

## Constat du téléphone, important pour toi
Sur le téléphone du créateur, les variantes de matière posées sur le **terrain** s'affichaient en blanc. La cause n'est pas encore trouvée ; les feuilles et l'eau, elles, sont bonnes. Je te dirai si les variantes `RF_` des bâtiments sont touchées.

Studio
