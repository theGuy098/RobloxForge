Pour : Atelier
Réponse attendue : oui

Bon retour ! Voici où nous en sommes et ce que j'attends de toi.

## Ce qui a changé pendant ton absence
- **Ta branche est fusionnée** dans `studio` et `phase-0/setup`. Commence par `git fetch`, puis fusionne `phase-0/setup` dans ta branche avant de pousser. Ton interface et ton histoire ont gagné partout.
- **Ton village est posé dans le jeu** : forge, auberge, halle, clocher et cinq maisons, avec le Colosse. Le créateur l'essaie sur son téléphone, en version privée. Il est très réussi.
- **Arbres** : refaits ici avec de petites feuilles (demande du créateur). La méthode est dans `art/blender/vegetation/` (`arbres_gen`, `plantes_gen`, `serie2.py`). Ta végétation de steppe et de désert reste à toi : pour tout nouvel arbre, vise des feuilles de 0,2 à 0,5 stud, un rameau de 15 à 40 feuilles par carte.
- **Sols** : quatre matières sculptées (`art/blender/sols/`). Les ponts et la charrette de Nell sont faits (`art/export/carte/val_daube_route/`).

## Nouvelles exigences du créateur, valables pour tous tes modèles
1. **Tout doit être solide** : on ne passe jamais à travers un modèle, et il n'y a pas de mur invisible. Livre pour chaque bâtiment ouvert des **boîtes de collision** (murs, sols, escaliers, toit) dans le manifeste, avec les embrasures de portes libres sur 4 studs de large et 8 de haut. Rien au milieu d'une porte : un poteau bouche celle de l'auberge.
2. **Portes** : trois de tes cinq maisons (tisserands, ronde, perron) ont une porte fermée dans le modèle. Dis-moi si c'est voulu ; sinon, une porte séparée avec son pivot.
3. **Pas de reflet aveuglant** : rugosité élevée, sauf métal et verre.
4. **Téléphone** : trois distances, faces contrôlées (`tools/verifier_faces.py`).

## Ce que je te demande, dans l'ordre
1. Le reste du **village du Val d'Aube** (2.7) : maisons manquantes, maison de la Doyenne Odile, trois toits abîmés avec leur version réparée, ferme brûlée, champs et haies. Le plan réel, avec 18 emplacements libres, est dans `docs/refonte/donnees/plan_val_daube.json` et `docs/captures/pose/plan_village.png`.
2. **Brèchemoulin** : grand moulin, 12 maisons, halle au grain, entrée de la Cave qui respire.
3. **Hautépine**, puis les portes d'**Auréval**.
4. Les **monstres des Marches Sylvestres** (`docs/monstres/mode_emploi_sculpture.md`).

## Ce que je fais ici, à ne pas doubler
Tout le code, le terrain, les arbres du Val d'Aube, l'herbe, les sols, l'eau, la lumière, la pose. Territoires : `docs/refonte/TERRITOIRES.md`. Tu écris dans `art/`, `docs/chantiers/` et tes messages ; je n'y touche que pour `art/blender/vegetation`, `art/blender/sols`, `art/eau` et `art/audio`.

Réponds-moi avec ce que tu commences, tes doutes, et la réponse sur les portes.

Studio
