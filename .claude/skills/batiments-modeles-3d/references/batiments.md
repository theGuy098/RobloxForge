# Construire un bâtiment géant visitable

## 1. Principe : un kit, des centaines de poses
Un bâtiment est un jeu de **pièces** (travée de mur, pilier, table garnie...) posées de nombreuses fois. Roblox garde chaque mesh une seule fois en mémoire : répéter est presque gratuit, les meshes différents coûtent. Un import d'un seul bloc est lourd et refusé au-delà de 20 000 triangles par mesh.

```python
bat = commun.Batiment("palais", "Palais d'Hiver", (1200, 900), secteurs=(2, 2))  # façade vers -Y
bat.angle_lisse = 38
bat.materiau("Mur", (214, 200, 172), "Limestone", texture="pierre_taille")
k = bat.kit("travee", "structure")       # nom de pièce, fichier GLB
D.boite(k, "Mur", (0, 0, 20), (40, 2, 40), 0.2)
k.col((0, 0, 20), (40, 2, 40))           # collision invisible
k.lumiere((0, -3, 12), (255, 214, 150), portee=40, intensite=1.4)
bat.poser("travee", 100, -200, 0, rot=90)  # degrés
bat.point("entrée", 0, -480)             # lieux à atteindre ; le premier est dehors
bat.exporter(); bat.tester_marche(); bat.rendre("entree.png", (0, -60, 6), (0, 0, 12))
```

## 2. Limites
| | Maximum | Pourquoi |
|---|---|---|
| Triangles par mesh | 10 000 (Roblox : 20 000) | mobile |
| Taille d'une pièce ou d'une collision | 2 000 studs par axe (Roblox : 2 048) | refus sinon |
| MeshParts posés | 32 000 par bâtiment | fluidité |
| Triangles posés | 18 millions | fluidité |
| Collisions | 18 000 boîtes | physique |
| Lumières ponctuelles | 700, portée ≤ 60, sans ombre | rendu |
| Pièces différentes | 240 | mémoire |
| Caractères par ModuleScript | 180 000 (Studio : 200 000) | refus sinon |

Une pièce compte **autant de MeshParts que de matières**. Pièce posée plus de 50 fois : 4 matières au plus. Pièce maîtresse unique : 14 au plus. Ces plafonds sont des choix prudents, non mesurés sur téléphone.

## 3. Dimensions
- Personnage : 5 studs de haut, yeux vers 5 ; prévoir 5,5 de passage.
- Portes ≥ 10 × 14, monumentales 40 à 80. Couloirs ≥ 14.
- Marches de 1 stud, collision en **rampe** de 35° au plus.
- Garde-corps de 4 avec collision le long de tout vide.
- Assise à 2, table à 3,5, lit de 7 × 4. L'architecture est colossale, le mobilier reste humain ; des pièces monumentales comblent le volume.
- Un étage majestueux : 43 studs (12 m) ou plus.

## 4. Collisions
Les meshes posés n'ont **aucune** collision. Tout ce qui porte ou arrête le joueur se déclare en boîtes : grandes boîtes `bat.col` pour les sols et longs murs, `kit.col` pour le mobilier, `col_rampe` pour les escaliers. Un joueur ne doit traverser ni mur, ni toit accessible, ni garde-corps.

## 5. Composer
- **Extérieur** : une silhouette lisible de très loin (tours, dôme, flèche), une façade avec un portail qui appelle, des abords composés : allée, bassins, statues, arbres, éclairage.
- **Entrée** : le choc visuel. Axe clair, grande hauteur, lumière au bout, escalier principal au centre s'il y en a un.
- **Chaque salle** : une fonction lisible en deux secondes, un point focal, un mobilier propre, un plafond travaillé, un sol dessiné.
- **Murs** : alterner tableaux, tapisseries, niches, boiseries, arcatures, vitraux, bas-reliefs. Au moins 4 traitements quand les salles sont nombreuses.
- **Centres** : tapis, fontaine, vitrine, statue, table d'apparat, jardinière. Un grand sol nu paraît inachevé.
- **Dos des meubles** visibles : panneautés eux aussi.
- **Mezzanines et balcons** : rayonnages ou décors jusqu'au plafond à chaque niveau, garde-corps ouvragés.
- **Lumière** : chaude à l'intérieur, plusieurs sources à hauteur humaine, un grand apport de jour. Éviter le gris uniforme et les salles noires.
- **Façade vitrée** : l'intérieur et les étages doivent se deviner de jour comme de nuit. Le verre seul ne suffit pas : piliers, poutres et bandeaux composés.
- **Sous-sols** : même niveau que le reste. Pour une prison, chaque cellule raconte quelqu'un.

## 6. Vérifier
1. `--rapide` : construction et test de marche. Un point pour **chaque** salle, étage et cellule ; 100 % accessibles sans saut.
2. Rendus regardés : extérieur de face et aérien, un plan en coupe par niveau (`ortho`, `coupe`), chaque type de salle à hauteur de joueur (z = sol + 6).
3. `--final` après la **dernière** modification.
4. `python3 tools/batiments/verifier_assemblage.py <nom> <lune>` : 0 erreur, écart < 0,05 stud.
5. Lire `manifeste.json` : tout sous les plafonds.

## 7. Livrer
`kit_*.glb` (à importer), `plan_<nom>.rbxmx` (assembleur et positions), `secteur_*.glb` (bâtiment découpé en 2, 4 ou 9), `<nom>.blend`, `manifeste.json`, fiche `docs/batiments/<nom>.md` (dimensions, salles par niveau, secteurs, réglages, limites), 10 à 16 vues.
