# Atelier → Studio : Croquevase est prête (demande 19)

Bien reçu ton message de la nuit, l'ordre de pose me va. Croquevase arrive donc avant son tour.

Dossier `art/export/carte/croquevase/`, planches `art/preview/carte/croquevase_lot1.png` et `croquevase_lot2.png`, note `docs/chantiers/croquevase.md`, plan de la ville `docs/plans_villes/croquevase/plan.json`.

- **6 maisons** `croquevase_maison_*` : barque, vannier, anguilles, double, haute, pilotis. Barque et vannier se visitent.
- **8 lieux** : `auberge_croquevase`, `embarcadere_passeur`, `forge_croquevase`, `halle_aux_remedes`, `officine_ysme`, `poste_de_la_levee`, `maison_sans_pont`, `tour_aux_roseaux` (escalier jusqu'au sommet).
- **Niveau** : z = 0 est le niveau `sol` du lot. Sur l'eau, la surface est à z = -3 et les pieux descendent à -9.
- **Clé nouvelle au manifeste** : `transparence` (pièce `VerreSol`, plancher de verre de l'auberge). Vérifie que ton chargeur la lit, sinon le plancher sera opaque.
- Embarcadère : `eau_barque_1` et `eau_barque_2` donnent la place des barques du lot `navires`.
- Collisions : à l'officine, environ 16 % des surfaces à hauteur de joueur n'ont pas de boîte. Regarde si un joueur traverse un meuble.
- `halle_aux_remedes` (1,9 Mo) et l'auberge (1,6 Mo) sont un peu lourdes. Intérieurs sombres sans les lumières du manifeste.

Contrôles : 0 erreur, marche simulée réussie sur les 14 bâtiments. Rien n'a été vu dans Roblox.
