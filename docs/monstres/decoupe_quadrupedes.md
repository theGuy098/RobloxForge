# Découpe des quadrupèdes par membre

Commande (Blender 5.3, aucune dépendance nouvelle) :

```
"C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" --background --python art/blender/monsters.py -- --decoupe
```

L'option `--decoupe` n'écrit que dans `art/export/monstres_quadrupedes/`. Le mode par défaut du script
écrit aussi `src/.../rigs.lua` et `tools/studio/installer_rigs.luau` : ne pas l'utiliser pour cette découpe.

## Sortie (par espèce `<id>`)

- `<id>.glb` : un noeud (empty) par articulation, nommé exactement comme `squelettes.lua`
  (`Tete`, `Poitrine`, `Colonne`, `Cou`, `Machoire`, `Queue1`, `Queue2`, `PatteAvG`, `PatteAvD`, `PatteArG`, `PatteArD`, `EpauleAv*`, `CoudeAv*`, `HancheAr*`, `GenouAr*`, `Racine` pour le décor de boss).
  L'origine du noeud est le pivot de l'articulation ; ses maillages (un par couleur, `<Articulation>__<rôle>`) sont relatifs à ce pivot.
- `<id>.json` : manifeste. Champs : `pivots`, `pieces[art]` (`origine`, `origine_roblox`, `bbox_min`, `bbox_max`, `taille`, `tris`, `maillages`), `sans_maillage`, `avertissements`, `echecs`, `ordre_squelette`.
- `index.json` : espèces traitées et en échec avec leur cause.

Repères : coordonnées Blender (Z haut, avant -Y, gauche +X, origine `Racine` au sol au centre) ; `origine_roblox` = (-x, z, y) (avant -Z, haut +Y, gauche -X). Le GLB suit la convention glTF (Y haut).

## Validation (faite par le script)

- Pièces obligatoires : `Tete`, `PatteAvG`, `PatteAvD`, `PatteArG`, `PatteArD`.
- Aucune pièce vide ; aucune pièce flottante (sa boîte englobante doit être à moins de 0,3 stud d'une autre, `Racine` exclue car décor de boss posé au sol).
- Budget : moins de 3 000 triangles par espèce (`MAX_TRIS` du script ; `art_pipeline.md` §9 n'a pas encore de budget chiffré).

## Résultat

11 espèces traitées, 0 en échec (toutes les espèces de silhouette `bete`, identiques aux 11 `Quadrupede` du catalogue).

| Espèce | Pièces | Triangles |
|---|---|---|
| bouquetin_ferreux | 18 | 1200 |
| cerf_blanc_des_brumes | 19 | 2276 |
| cerf_spectre | 18 | 1376 |
| chacal_vitreux | 19 | 1500 |
| limier_de_marbre | 19 | 1376 |
| loup_blanc | 19 | 1540 |
| loup_gris | 19 | 1540 |
| mulot_meunier | 19 | 1348 |
| rat_des_cales | 19 | 1284 |
| salamandre | 19 | 1328 |
| sanglier_cuirasse | 18 | 1560 |

## Reste à faire

- `Bassin` n'a de maillage pour aucune espèce (le tronc est porté par `Colonne` et `Poitrine`) ; `Queue2` est vide pour bouquetin, cerf (x2) et sanglier (queue en moignon). Les poses doivent tolérer ces noeuds absents ; ils figurent dans `sans_maillage`.
- Les pièces du `Corps` ne sont pas soudées entre elles : une rotation de patte ou de tête peut laisser un léger vide à l'articulation (une rotule comble déjà les plis de membre).
- Pas encore importé dans Studio ni relié à `Quadrupede.lua` (hors périmètre, aucun envoi Roblox).
