# Routes : ce qui se pose le long (préfixe rte_)

Les tracés ne sont pas refaits : `routes.py` prend `docs/carte/routes.json` (même trajet que `Routes.lua`, écart vérifié à chaque passage) et le contrôle (eau sans pont, pente, bâtiments des villes prêtes).

Refaire les calculs : `python3 tools/carte/routes.py tous` (environ 40 s). Sorties : `docs/plans_routes/rte_<route>/poser.luau` et `pose.json`, plan en image `art/preview/carte/rte_<route>.png`.

## Poser dans Studio (rien n'a encore été essayé dans Studio)
1. Le terrain le long de la route doit être écrit (couloirs, `data/carte/Couloirs.lua`). Sinon le script s'arrête avec un message. On ne creuse jamais.
2. Envoyer les modèles, une seule fois pour toutes les routes : `python3 tools/carte/rte_lots.py tous`, puis envoyer `art/export/envoi/pose/rte_1_maillages.glb` et `rte_2_maillages.glb` (même marche à suivre que les lots de ville : `lots_village.py noter`, relancer, envoyer `rte_1` et `rte_2`).
3. Coller `poser.luau` dans la barre de commandes. S'il affiche « à suivre », le relancer. Commencer par : `rte_route_du_festival`, `rte_route_de_la_farine`, `rte_porte_sud`, `rte_route_de_l_ouest`, `rte_corniche_des_brisants`.
4. Annuler : `VIDER = true` en haut du script (retire `Carte.Routes.<route>` et remet la végétation déplacée).

## Ce qui est posé
Bornes tous les 500 studs hors des villes, panneaux (ville suivante et distance ; les noms de lieux sont les mêmes en anglais, sauf « La Cathédrale / The Cathedral » et « Sentier de cendre / Ash Trail », écrits dans les deux langues), lanternes près des villes, haltes tous les 1 500 à 2 500 studs (abri ou tente, feu, banc, bois ; relais une fois sur trois ; seulement feu et banc sur les versants raides), ponts d'Atelier, rampes de pierre aux bouts de pont en l'air. Aucune peinture : la route est déjà peinte par le terrain et la végétation automatique l'évite ; seuls les végétaux posés à la main sont écartés.
Un tronçon commun à deux routes n'est meublé qu'une fois, par la première dans l'ordre du script. Les deux ponts du Val d'Aube sont déjà posés.

## Résultat (1er janvier 2027)
- Les 5 routes du début : **0 faute**. Écart le plus long entre deux haltes : 2 184 studs.
- 19 routes : **0 faute** (porte du pont de Cantelame tournée dans le bon sens, yourte `lot_43` de Dernier-Feu écartée du sentier).
- « Dernier-Feu » n'est écrit qu'une fois le sentier dans son paysage ; avant, les panneaux disent « Sentier de cendre ».

## À regarder
- Hautépine : la route de la sylve et la route du gel finissent dans le vieux chêne (à contourner à pied).
- Ponts figés dont un bout s'enfonce dans la rive (3 à 10 studs, à regarder dans Studio) : voir les « avis » de `routes.py tous`.

## Manques et points non prouvés
- Rien vu dans Studio : hauteurs, orientation des modèles, panneaux écrits, passage sur les ponts.
- Pas de gué posé, pas de personnage aux haltes.
- Pentes contrôlées à 0,6 au plus ; piste du mirage (0,51) et route du gel (0,45) sont raides : à essayer à cheval.
- Bâtiments non contrôlés : Mareval (ville déjà dans Studio) et `arbre_pilier_*_consoles` de Feuillancre (pas de manifeste). Les villes sont en cours de travail : relancer `routes.py tous` avant de poser.
