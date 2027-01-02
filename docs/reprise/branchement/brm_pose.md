# Brèche-Moulin sans toucher au terrain (préfixe brm_)

**Déjà posée ?** Non d'après le dépôt (la place ne porte que Val d'Aube et Mareval). Pas vérifié dans Studio.

L'ancien `docs/plans_villes/brechemoulin/poser.luau` **aplanit le terrain** et n'a pas d'annulation : utiliser `brm_poser.luau` (l'ancien pourrait être retiré). 27 bâtiments sur 27 en `sol=garder`, socles et marches, rues en terre battue, `VIDER = true` pour tout retirer. `python3 tools/carte/brm_ville.py` : **0 faute**. Image : `art/preview/carte/brm_plan.png`. Rien vu dans Studio.

## Écarts avec le plan
- Déplacés pour tenir sur la pente : maison haute 46 studs, moulin réparé 42, maison des girouettes 26, halle au grain 17, sept autres de 2 à 8.
- La cave est glissée à (-2870, 5008) et son rocher remonté à 73,1 : sans cela le terrain bouchait le couloir.
- Portes d'étage (grand moulin, maison des toiles) non contrôlées ; devant quelques portes, un élément du modèle lui-même est à moins de 4,6 studs (on passe au calcul).

## Lots
Envoyer `brm_2`, `brm_3`, `brm_4`, `brm_6`, `brm_10` `_maillages.glb`, les noter, puis `python tools/carte/brm_lots.py tous` (liste identique à `brechemoulin.md`).

## Lignes pour le pilote (après la pose)
- `Gens.postes` : `brechemoulin_habitant = { x = -2880, z = 5023, nom = "jorna" },`
- `ServicesVilleData.brechemoulin` : `poste = { -2893, 68.6, 5051 },` (coffre 74,7 et passeur 72,7 : bons)
- `NightLightsData.ROOTS` : `{ path = { "Carte", "Brechemoulin" }, map = true },`
