# Bestiaire, marches A : sylvain_ronceux, tronc_grincheux, cerf_lunaire

## État
| Monstre | État | Triangles | Pièces | Erreurs du kit |
|---|---|---|---|---|
| sylvain_ronceux | fini, à relire par la session principale | 3 906 (fiche 3 400) | 28 | 0 (2 avis) |
| tronc_grincheux | pas commencé en 3D ; mesures prises sur la fiche | | | |
| cerf_lunaire | pas commencé en 3D ; zones de la fiche découpées | | | |

## sylvain_ronceux
- Script : `art/blender/bestiaire/sylvain_ronceux.py`. Aide commune à mes trois monstres : `art/blender/bestiaire/outils_marches_a.py`.
- Fichiers : `art/export/bestiaire/sylvain_ronceux/`, planche et film dans `art/preview/bestiaire/`.
- Mes notes sur 10 : silhouette 9, visage 9, matières 8, couleurs 9, mouvement 8.
- Contrôles : faces à l'envers 0,3 % (limite 0,4), pieds au sol, glissement 0,03 stud à la marche, écart de relecture des articulations 0,028 stud.
- Mort refaite après relecture : le corps semblait flotter parce que le kit posait au sol le point le plus bas, qui était la liane. Les orteils sont maintenant plantés, et la liane n'est plus comptée comme appui. Point le plus bas du corps : entre -0,058 et 0,000 stud sur toute la chute.
- Avis restants : à la spéciale, la main visée est 0,18 stud trop loin ; à la mort, un membre est 0,34 stud trop court pendant l'élan de la chute. Aucun défaut visible à l'image.
- Vitesse de marche sans glisser : 1,4 stud par seconde. Si le jeu va plus vite, il faut accélérer l'animation d'autant.

## À savoir pour le kit
La palette du film est réduite à partir de quatre images : les petites couleurs vives (cœur, rose) viraient au vert. J'ai fait le film avec une palette qui contient les couleurs de `MATIERES`, sans toucher au kit. À ajouter dans `filmer()` de `kit_anim.py` par son auteur ; sinon, relancer le kit refera un film aux couleurs fausses (le modèle et la texture ne changent pas).

## Non vérifié
Rien n'a été essayé dans Roblox Studio.
