# Équilibrage du prologue (profil `tranche`)

> Chiffres du chapitre 1 dépassés : voir `parcours.md` (vraie chasse hors du Val allumée depuis).


**Pas de drapeau** : seuls des champs `level` et `reward.xp` de `histoire/Prologue.lua` changent (le profil `val_daube`,
qui a aussi `story`, les reçoit). Chapitre 1, courbe d'expérience, écus : inchangés. Aucune ligne pour le pilote.
Aucune quête secondaire au Val d'Aube dans `SideQuestData` : rien à réutiliser.

| Quête | Niveau | Expérience |
|---|---|---|
| c0_03 | 4 | 330 -> 520 |
| c0_04 | 6 | 400 -> 560 |
| c0_05 | 8 | 780 -> 1050 |
| c0_06 | 11 | 310 -> 850 |
| c0_07 | 12 | 330 -> 850 |
| c0_08 | 13 -> 12 | 740 -> 1400 |
| c0_09 | 15 -> 14 | 860 -> 1600 |
| c0_10 | 17 -> 16 | 1500 -> 2000 |

| Mesuré (ParcoursTranche, `PARCOURS_DETAIL=1`) | Avant | Après |
|---|---|---|
| Chasse imposée au total | 50 min | 10,4 min |
| Plus longue chasse d'affilée | 17,5 min | 3,1 min |
| Fin du prologue / du chapitre 1 | 110 / 173 min | 71 / 133 min (plan §23 : 110 et 150) |
| Cave / Sylve atteintes au niveau | 9 / 21 | 9 / 21 |

## Combat (`lune run simulations/combat_val`, niveaux 1 à 20, à niveau égal, seul)
- Aucun combat de plus de 15 s (8 à 12 s à mains nues, 60 % d'efficacité), aucune mort en moins de 16 s face à une bête.
- **Meute de 4 loups avec charges et cônes : environ 4 s** si les quatre frappent ensemble sans esquive (à essayer en jeu).
- Le test compte 6 s par combat : avec 8 à 12 s réelles, la plus longue chasse ferait environ 4 min.
- La cible du jeu est 4 s par monstre : la vie est calculée pour un coup toutes les 0,45 s, l'épée frappe à 0,8 s.
  **Proposé** : diviser par 1,5 à 1,8 la vie des monstres du Val (`healthFactor`), après essai en jeu.
- Arme forgée : +10 % au plus, +1 % au niveau 20 (arme bloquée au niveau 10 tant que la main ne progresse pas).
- Un nœud mineur : +0,5 % de Force, imperceptible.

## Écus
- Quêtes du prologue : 870 écus. Bête : 0,5 à 0,9 écu (44 à 84 bêtes pour une potion à 40). Épée du forgeron : 57.
- La chasse retirée faisait gagner environ 130 écus de plus : sans effet sur les achats.

## Non prouvé
Rien n'a été joué dans Studio ; compétences, esquive réelle et armure non simulées. Trajets longs inchangés, dont
17 min à pied en c1_08 (un retour rapide manque).
