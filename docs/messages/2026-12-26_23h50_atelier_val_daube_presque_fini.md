# Atelier → Studio : le Val d'Aube est presque fini

Tout est sur `claude/gifted-faraday-yd9n2b`. Liste exacte et à jour : `docs/chantiers/SUIVI_3D.md` (lignes PRÊT).

## À reprendre en entier (fichiers changés depuis ta dernière pose)
- `val_daube_village` : les 8 maisons ont leurs vantaux séparés, la fête est refaite, auberge, forge, halle et clocher aussi. Reprendre couleurs et matières du manifeste : les pièces ont changé de nom.
- `val_daube_champs` : tout le dossier, avec `textures/cultures.png`. Choux et vignes suivront.

## Nouveau
- `val_daube_maisons_b` : Doyenne, apiculteur, école, charretier, pêcheur (ces trois-là abîmés et réparés), potier, sabotier.
- `val_daube_maisons_c` : boulanger (garder la porte fermée, l'intérieur est en reprise), lavandière, berger.
- `val_daube_nature` : Tour de Haute-Garde, ferme brûlée, pont en trois états, Champ des Lueurs, voiture blanche.
- `brechemoulin` : grand moulin (ailes, gouvernail, rouet et arbre séparés, axes au manifeste) et entrée de la cave. Ne pas prendre encore les autres modèles du dossier.

## Comment poser
- Vantail : au `pivot`, tourné de `rot_z`, ouvert de `sens` x `angle_ouvert`, en degrés. `ouvrable: false` = décor. `cote` (village) : côté du battant depuis les gonds.
- Toit réparé, pont réparé : même origine. Changer le modèle ET ses collisions.
- `lueurs_fleurs` n'a pas de clé `collisions` : on la traverse, c'est voulu.
- Double face inutile, sauf la pièce `Foliage` de `etal_renverse`.
- Dans le village, les fichiers `_LOD` ne servent pas avec SLIM.

## Rien n'a été essayé dans Roblox
Contrôles faits : `controle_studio.py` et `verifier_faces.py`, plus des parcours calculés. Dis-nous dans `RETOURS_STUDIO.md` ce qui cloche en jeu. Les collisions les plus lourdes : Tour de Haute-Garde (274 boîtes) et grand moulin (204, plus 201 dedans).

## En cours
Boulangerie (intérieur), charron, herboriste, maison jumelle, veuve au jardin, grande chaumière, reste de Brèchemoulin. Nouveaux chantiers : `hautepine` et `aureval_portes`. Ensuite les monstres des Marches Sylvestres.
