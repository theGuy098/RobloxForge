# Équilibre des écus (simulation, aucun chiffre du jeu changé)

`lune run simulations/equilibre_ecus` (graine fixe, 20 s). Modules et données du jeu : coffres, revente des matériaux,
fonte, artisanat, quêtes, succès. Les comportements des joueurs (temps de chasse, coffres ouverts par heure, potions)
sont des hypothèses : les ordres de grandeur comptent, pas les unités.

## Sur 30 jours
| Joueur | Gagné | Écus/h | Visé (`hourlyIncome`) | Première source | Dépensé |
|---|---|---|---|---|---|
| 30 min/j (niv. 44) | 38 000 | 2 550 | 315 à 960 | coffres 32 %, cadeau du jour 22 % | 8 400 |
| 2 h/j (niv. 98) | 228 000 | 3 800 | 315 à 1 770 | coffres 53 % | 62 000 |
| groupe 2 h/j | 218 000 | 3 600 | 315 à 1 770 | coffres 42 % | 71 000 |
| commerçant 1 h/j | 76 000 | 2 500 | 315 à 1 300 | quêtes 37 %, coffres 29 % | 38 000 |

## Ce qui crée trop d'argent
1. **Les coffres** : 4 039 sur le continent, écus qui montent avec le niveau du joueur, reviennent en 20 à 96 h. Les seuls
   coffres des villes valent 9 000 écus au niveau 1 (28 h de revenu visé), 50 000 au niveau 100. Le monde entier : 700 000
   au niveau 1. C'est la boucle à exploiter : faire le tour, revenir le lendemain.
2. **Le cadeau du jour** : 100 à 600 écus, soit près d'une heure de revenu visé par jour au niveau 1.
3. Les quêtes : 535 en tout, sans risque de boucle (une seule fois chacune).

## Boucles vérifiées : aucune
Achat puis revente d'un matériau (0,25 écu rendu pour 1), ingrédients puis fabrication (0 recette gagnante), objet de
marchand puis fonte (0 cas, niveaux 1 à 200). Les dons aux factions ne rendent pas d'écus. Les projets de guilde
versent 450 écus par semaine au coffre de guilde : négligeable.

## Hors de prix, ou trop donné
- Rien de hors de prix parmi les services : monture (900 à 1 200) en 1 à 2 jours, manoir (4 000) en 2 à 5 jours,
  grande maison (9 000) en 3 à 10 jours (les matériaux freinent en plus, non simulés).
- Seul l'objet épique au prix de référence du marché reste hors de portée d'un petit joueur : voulu (rareté).
- **Potions** : à haut niveau elles sont de loin la première dépense (4 par heure à 400, hypothèse). Si on joue sans
  potions, l'excédent est encore plus grand.

## Proposé (NON appliqué : ces valeurs ne sont pas marquées INVENTÉ)
- `ChestData` : `ecusMin` / `ecusMax` divisés par 3 (commun 3-10, rare 10-37, épique 37-127, légendaire 127-467).
- `DailyReward.DEFAULT_REWARDS` : 40, 60, 80, 100, 120, 160, 250 au lieu de 100 à 600.
- Effet simulé : 2 550 -> 1 700 écus/h (30 min/j), 3 800 -> 2 400 (2 h/j) ; grande maison au jour 14 / 4.
  C'est encore au-dessus de la cible : si on veut la tenir, il faut aussi allonger le retour des coffres de ville.

## Chiffres marqués INVENTÉ : laissés tels quels (avant = après)
`ProjetsGuildeData`, `ChambreData` (jardin), `HouseData` niveau 4 (9 000), `FactionsVillesData` (solde 5 à 30, 10 écus par
mérite) : aucun ne crée trop d'argent ni ne bloque. `simulations/params.json` non touché.

## Non simulé
Montures et étage (dépenses ponctuelles, non achetés dans la boucle), crime et primes (transferts), marché entre joueurs
(transferts moins taxes), butin d'équipement revendu après fonte. Rien essayé en jeu.
