# Arbres des villes (Hautepine, Croquevase)

## Avancement : terminé côté Blender (7 modèles), pas vu dans Roblox

Planche : `art/preview/carte/arbres_villes.png`. Modèles et manifeste : `art/export/carte/arbres_villes/`.
Sources : `art/blender/vegetation/villes_gen.py` (`glb [nom...]`), `villes_planche.py`. Atlas existants `rameaux_b`, `_c`, `_e`.

| Modèle | Haut | Triangles proche / moyen / loin | Emprise du plan |
|---|---|---|---|
| `hautepine_grand_arbre_a` | 97 | 4374 / 1074 / 184 | 44 x 44 ; fût nu jusqu'à 45 |
| `hautepine_grand_arbre_b` | 113 | 7658 / 960 / 212 | 38 x 38 ; branches dès 26 |
| `hautepine_grand_arbre_c` | 74 | 4462 / 886 / 248 | 36 x 36 ; deux troncs |
| `vieux_chene_hautepine` | 127 | 8928 / 2080 / 230 | 46 x 46 ; creux, coup de hache, rubans, lanternes |
| `croquevase_aulne_noye` | 54 | 3706 / 708 / 234 | 24 x 24 ; eau à z = 0 ; bois sombre |
| `croquevase_aulne_noye_b` | 52 | 2618 / 600 / 226 | 24 x 24 ; blanchi, penché vers +X, fourche haute |
| `croquevase_aulne_noye_c` | 36 | 2158 / 520 / 208 | 24 x 24 ; blanchi, tronc brisé, racines hautes |

## Branchement

- Façade (creux du chêne) vers -Y Blender. Collisions en boîtes dans le manifeste ; le creux reste libre (9 de large, 7 de fond).
- `Lanternes` en Neon. DoubleSided et découpe alpha à 0,5 sur les feuillages. Proche jusqu'à 80 studs, moyen jusqu'à 260.
- Bois et racines au sol dans les emprises. Les houppiers débordent en hauteur : environ 50 de large pour `a`, 93 pour le chêne.
  À vérifier contre les toits et le clocher voisins.

## Contrôles et réserves

- `verifier_faces.py --sans-dessous --seuil 3` : 0 objet au-dessus du seuil.
- `controle_studio.py` : `hautepine_grand_arbre_b` signalé (0,6 %), rameaux contre des branches fines, même cause que le lot précédent.
- Aulnes : les trois formes du plan sont là ; la première reste sombre, `b` et `c` sont blanchies. Les trois passent `controle_studio`.
- Les 99 aulnes du plan visent `croquevase_aulne_noye` : à répartir entre les trois formes au moment de la pose.
- Au loin : couronnes pleines mais plus lisses et plus claires que de près (chêne surtout), sapin en cônes étagés, sans lanternes.

## Arbres légendaires : Ceiba-Mère et Arbre aux Rubans (terminé côté Blender, pas vu dans Roblox)

Planche : `art/preview/carte/arbres_legendaires.png`. Sources : `legendaires_gen.py`, `legendaires_planche.py`.
Ils remplacent les modèles de même nom de `steppe_desert/` (laissés tels quels) ; offrandes reprises sans changement.

| Ensemble (3 modèles) | Triangles proche / moyen / loin | Avant |
|---|---|---|
| `ceiba_mere`, `_couronne`, `_vie` | 24930 / 9796 / 593 | 90226 |
| `arbre_aux_rubans`, `_couronne`, `_rubans` | 11992 / 4648 / 546 | 69492 |

- Collisions, points et porte recopiés de `steppe_desert`, au même endroit, mais ici les angles `rz` et `pente` sont en degrés.
- Marches, plateaux et racines suivent ces boîtes ; rayons le long des rampes et du passage : pas plus bouchés qu'avant. Distances conseillées : 300 et 1200 studs (champ `distances`).
- `arbre_aux_rubans_couronne` n'était pas demandé : refait pour l'accord des feuillages, mêmes étages que l'ancien.
- Contrôles : `controle_studio` 0 erreur, `verifier_faces` (seuil 3) 0 objet. `controle_studio` ignore le matériau `Feuilles`
  (feuillages, rubans, fleurs, lianes) : les pièces pleines marchables sont nommées `Tronc_*` pour être vues.
- Réserves : au loin les couronnes deviennent des galettes lisses et les rubans presque invisibles ; lianes fines
  et moins feuillues. Arches des contreforts peu lisibles (même géométrie qu'avant). Planche rendue juste avant deux
  petites retouches : cordes des rampes ramenées au bord, une vingtaine de rubans en moins.
