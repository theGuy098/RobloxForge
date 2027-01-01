# Objets tenus en main

42 modèles dans `art/export/carte/objets_tenus/`, script `art/blender/carte/objets_tenus.py`, planche `art/preview/carte/objets_tenus.png`. Branchement et import : `docs/reprise/branchement/objets3d.md`.

- Origine du GLB = point de prise, axes de l'objet du jeu (Y en haut). Les stations des gestes ne changent pas.
- 40 à 2 000 triangles, 1 à 5 pièces par modèle. Une pièce `Chaud` suit la couleur du métal chauffé.
- `manifeste.json`, champ `objets` : quel modèle remplace quel objet. Copie lue par le jeu : `src/shared/data/ObjetsTenusData.lua`.
- Ajoutés dans cette passe : `lingot`, `epee_neuve`, `epee_brisee`, `champignon`, `pomme`, `poisson`, `plat_garni`. Corrigés : pages, couvertures et bâton de carte (faces vues de dos sur la tranche).

Refaire un modèle : `sh tools/blender/file4.sh art/blender/carte/objets_tenus.py -- --only pioche`, puis `controle_studio.py -- objets_tenus`, puis relancer `preparer` pour le lot `objets3d_1`.

Contrôles : `verifier_faces.py` 0 objet au-dessus de 0,4 % ; `controle_studio.py` 0 erreur ; `tests/ObjetsTenus.spec.lua` compare la place de chaque modèle à celle de l'objet en pièces.
Jamais vus dans Roblox Studio.
