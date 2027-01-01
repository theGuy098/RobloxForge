# Cruxmont

*La ville en gradins sous la montagne qui chante* Plan : `art/preview/carte/cruxmont_plan.png` ; données : `plan.json`. Proposition, rien n'est posé ni vu dans Roblox Studio.

## Pourquoi une ville ici
Le Col Noir est creux comme un vieux tronc. On a ouvert la mine là où trois chemins passaient déjà, puis chaque équipe a bâti sa maison sur la banquette au-dessus de la précédente.

## L'arrivée
Des trois routes, on voit d'abord la fumée du haut fourneau, puis les lampes étagées sur le mont. On arrive au carrefour : la place, le coffre, et la Coulée qui monte droit vers la gueule de la mine.

## Forme
- **La Coulée** monte droit de la place à la mine, rails au milieu.
- **Les Bancs** suivent les courbes de niveau, quatre au-dessus de la place et quatre au-dessous.
- **Les ruelles** coupent la pente d'un banc à l'autre.
- Couleurs : gris bleu `#66707A`, accent rouille `#B0603A`.

## La porte fermée
La Galerie murée, à droite de l'entrée de la mine. Depuis la Rupture, elle sonne sous les pioches.

## Services
| Service | Lot | Position |
|---|---|---|
| porte_fermee | 1 La mine du Fer-Chantant | 16294, -4800 |
| maitre | 2 Fonderie d'Oda | 16600, -4941 |
| halle | 3 Halle aux Lingots | 16762, -4749 |
| auberge | 4 La Tablée du Porion | 16846, -4757 |
| hospice | 5 Les Bains chauffés à la coulée | 16932, -4708 |
| garde | 6 Tour du Guet | 16624, -4871 |
| ecurie | 7 Les Wagons de Horn | 16760, -4945 |
| coffre | 3 Halle aux Lingots | 16762, -4749 |
| forge | 2 Fonderie d'Oda | 16600, -4941 |

## Contrôle
- 193 bâtiments (moins que les 250 à 400 d'une ville : voir la note de pose), 20 rues, 14904 studs.
- Refaire : `python3 tools/carte/cruxmont_plan.py` puis `python3 tools/carte/cruxmont_ville.py`.
