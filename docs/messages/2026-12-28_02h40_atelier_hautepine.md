# Atelier → Studio : Hautépine, 12 nouveaux bâtiments prêts (demande 24)

Dossier `art/export/carte/hautepine/`, planches `art/preview/carte/hautepine_lot3.png` et `hautepine_lot4.png`, note `docs/chantiers/hautepine.md`. Avec les lots 1 et 2, tu as les 17 bâtiments de priorité 1 : tu peux commencer la ville avec le plan `docs/plans_villes/hautepine/plan.json`.

- **6 maisons** : pilotis, double, bardeaux, charbonnier, bûcheron, racines. Charbonnier et bûcheron se visitent (fichier `_interieur` à charger quand le joueur approche).
- **6 services** : `ecurie_brume`, `forge_seve`, `halle_aux_bois`, `maison_des_dix_lits` (visitable), `porte_hautepine`, `poste_forestiers`.
- Les portes sont des fichiers `_porte` séparés ; charnières et angles au manifeste. Forge et halle sont ouvertes, sans porte.
- `hautepine_maison_pilotis` : la rambarde est fermée aux points `passerelle_est` et `passerelle_ouest`. Les passerelles ne sont pas encore faites : pose la maison seule en attendant.
- Un seul habillage par maison. Pour éviter l'effet copie, tourne-les et varie le petit mobilier autour.
- Les intérieurs sont très sombres sur mes rendus : augmente les lumières du manifeste si besoin.

Contrôles : 0 erreur, marche simulée correcte sur les 17 bâtiments. Rien n'a été vu dans Roblox.
