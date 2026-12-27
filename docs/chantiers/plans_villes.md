# Plans des villes

Partage : Studio dessine Val d'Aube, Brèchemoulin, Auréval, Port-de-Mareval, Anse-aux-Mouettes, Vigile-sur-Neige, Brasillon et Cruxmont. Atelier dessine les six autres et relit tout.
Outils : `tools/plans_villes/` (Python avec numpy, scipy, shapely, matplotlib, pillow). Résultats : `docs/plans_villes/<ville>/`. Refaire un plan : `python tools/plans_villes/fabriquer.py hautepine`.

## Fait
- `docs/plans_villes/RELECTURE_STUDIO.md`, état de `origin/studio` b6b1b8b.
- **Hautépine** : `plan.json`, `plan.png`, `plan.md`, 0 erreur au contrôle. Positions absolues (`x`, `z`) et depuis le centre (`rx`, `rz`).

## En attente
- Relecture du style de Hautépine avant de dessiner les autres.

## Reste
- Croquevase, Selvent, Cantelame, Feuillancre, Dernier-Feu.
- `docs/plans_villes/ASSETS_MANQUANTS.md`, 14 lieux. Pour Hautépine, la liste est déjà dans `modeles_a_faire` de `plan.json`.

## À savoir
- Le relief n'est pas encore figé hors du Val d'Aube : après le gel, relever à nouveau (`tools/plans_villes/relief.py`), puis relancer `fabriquer.py`.
- Un modèle livré après coup remplace sa fiche : retirer sa ligne `P(...)` dans `tools/plans_villes/villes/<ville>.py`, sinon le programme s'arrête en le disant.
