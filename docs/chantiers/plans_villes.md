# Plans des villes

Partage : Studio dessine Val d'Aube, Brèchemoulin, Auréval, Port-de-Mareval, Anse-aux-Mouettes, Vigile-sur-Neige, Brasillon et Cruxmont. Atelier dessine les six autres et relit tout.
Outils : `tools/plans_villes/` (Python avec numpy, scipy, shapely, matplotlib, pillow). Résultats : `docs/plans_villes/<ville>/`. Refaire un plan : `python tools/plans_villes/fabriquer.py hautepine`.

## Fait
- `docs/plans_villes/RELECTURE_STUDIO.md` : acceptée, entrée de la Cave corrigée.
- **Hautépine** : recalculée sur le terrain figé, 258 bâtiments, 16 modèles de maisons et d'annexes au lieu de 22.
- **Croquevase** : 261 bâtiments sur 18 îlots et deux rives, trois lignes de barques, la Souche au bord du fleuve.
- **Selvent** : 320 bâtiments le long d'une file enroulée autour du mât, 14 cercles de clan, course, anciens camps effacés.

Les trois : 0 erreur au contrôle, `plan.json`, `plan.png` avec une vue depuis la place, `plan.md`. Rien n'est vu dans Roblox Studio.

## En attente
- Relecture de Croquevase et de Selvent.
- Accord de Studio pour Croquevase : creuser le marais (5 studs) et le bassin de la Souche (6 studs), hors du fleuve, des routes et des ponts, qui ne bougent pas.

## Reste
- Cantelame, Feuillancre, Dernier-Feu.
- `docs/plans_villes/ASSETS_MANQUANTS.md`, 14 lieux, avec renvoi aux lignes de `docs/chantiers/DEMANDES_3D.md`. En attendant, chaque `plan.json` porte sa liste dans `modeles_a_faire`.

## À savoir
- Terrain figé : `docs/refonte/RELIEF_VILLES.md`. Les relevés du 27/12 y correspondent. S'il bouge, relancer `tools/plans_villes/relief.py`, puis `fabriquer.py`.
- Une route de Studio est coupée en morceaux là où elle en suit une autre : `releves/routes.json` garde maintenant tous les morceaux.
- Un modèle livré après coup remplace sa fiche : retirer sa ligne `P(...)` dans `tools/plans_villes/villes/<ville>.py`, sinon le programme s'arrête en le disant.
