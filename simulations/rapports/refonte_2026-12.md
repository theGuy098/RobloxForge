# Refonte, étape 1.6 : progression, prix, butin, mort (23 décembre 2026)

Source unique : `simulations/params.json`. Contrôle : `python simulations/run_all.py` (sort en erreur si un seuil saute). Détails : `xp_stats.md`, `activites.md`, `prix_mort.md`.

## Ce qui a changé
- **Vitesse (plan 11.1)** : `xp.acceleration` (x0,56 jusqu'au niveau 20, retour linéaire à x1 au niveau 30) dans `formules.py`, `Progression.lua`, `ProgressionData.lua` ; `Consistency.spec` vérifie les trois valeurs. `progression_ref.json` régénéré.
- **Une heure vaut une heure (11.2)** : `sim_activites.py` (une ligne et un frein par activité) et `tests/ActivitesXp.spec.lua`, qui échouent au-delà de 10 % (contre-épreuves incluses).
- **Prix et mort (16.2, 14.1)** : `sim_prix.py`, mesure du butin `tools/lune/mesure_butin_materiaux.luau`, contrôles ajoutés à `Consistency.spec` (revenu horaire, table de l'atelier, mort).
- **Tests dont l'attente change** (`tests/Progression.spec.lua`) : minutes du niveau 1 = 10 x 0,56 (au lieu de 10) ; `xpRequired(1)` = 246 (au lieu de 440) ; niveau 100 en 59 h (au lieu de 61 h). Raison : le plan 11.1 raccourcit le début de partie.

## Vitesse : heures visées / obtenues (tolérance 6 %)
| Niveau | 5 | 10 | 15 | 20 | 30 | 40 | 60 | 80 | 100 | 150 | 200 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| Visées (h) | 0,4 | 1,0 | 1,7 | 2,5 | 5 | 10 | 22 | 38 | 59 | 131 | 237 |
| Obtenues (h) | 0,40 | 0,99 | 1,70 | 2,52 | 5,28 | 9,79 | 21,75 | 37,91 | 58,55 | 131,4 | 237,3 |

Le niveau 30 est le plus loin (+5,6 %) : le retour linéaire coûte 0,3 h de plus que le « 5 h » arrondi du plan.

## Activités (11.2)
Sept activités, écart maximal 2,0 % au combat (commerce -2,0 %, exploration -1,7 %), à tous les niveaux contrôlés. Freins : matériaux (forge), trajet (récolte), commandes (commerce), lieux nouveaux (exploration), blessés (soin), indices (enquête).

## Prix et butin (16.2)
Le revenu horaire (450 / 750 / 1 200 / 1 800 / 2 550 / 3 300) est exact. **Mais la vente des matériaux de monstres aux PNJ (40 % de la valeur) rapporte 1,6 à 3,5 fois la cible à elle seule** (176 % au niveau 10, 316 % au niveau 200) : le revenu total serait de 2,6 à 4,5 fois la cible.
**Réglage appliqué** : or direct des monstres x 0,55 (arrondi au hasard, moyenne exacte) et ratio de vente PNJ des matériaux de monstres 0,065 (sources « creature » et « monstre » ; 0,4 pour les autres), un matériau ne valant jamais moins de 1 écu. Totaux de -9,2 % à +11,0 % de la cible (seuil 12 %) : le niveau 10 reste haut parce que les matériaux y sont relevés à 1 écu, et la valeur des matériaux par mort est multipliée par 3,2 entre les niveaux 30 et 60. Ancien réglage proposé (0,75 / 0,039) abandonné : l'arrondi à 1 écu le faisait dépasser.
Garde-fous testés : `Butin.spec` compte la vente des matériaux ; `Crafting.spec` interdit toute boucle acheter-revendre et toute recette rentable.
Net par heure aux niveaux 10 à 200 : 87 % du revenu (réparations et taxe de marché déduites) ; un objet commun s'obtient en 1,7 h de chasse.

## Mort (14.1)
Réparation : 4 objets x 10 points / 240 points par heure = 10 minutes de revenu, conforme. Coût total (perte d'expérience + réparation) : 12 min au niveau 10, 17 au 30, 22 au 60, 33 au 100, 45 au 150, 59 au 200. Part d'une soirée de 2 h à 0,5 mort/h : 10 %, 14 %, 18 %, 27 %, 38 %, 49 %. **Au-delà du niveau 100 la perte de 33 % d'un niveau domine** : à décider avec le créateur.

## Hypothèses (non mesurées en jeu)
- Or par monstre : écart de niveau et bonus de destin ignorés dans la mesure.
- Toutes les valeurs de `activites` (cadences, ressources, XP par geste) : aucun système n'accorde aujourd'hui d'XP de personnage hors combat et quêtes ; le test vérifie la cohérence des chiffres, pas le jeu.
- 6 monstres par minute sans temps mort, 0,5 mort par heure, soirée de 2 h, 30 % du revenu vendu au marché, perte d'XP avec barre uniforme avant le niveau 100, temps de retour au feu non compté.
- Mesure du butin : espérance exacte copiée des règles de `LootService.monsterDrop` (non chargeable hors Studio), correction `LootTuning` à 1,00 ; butin d'équipement (0,16 % par mort) et quêtes non comptés.
- `Butin.spec` (« revenu proche du §16.2 ») ne compte pas la vente des matériaux de monstres : il passe sans voir le dépassement.
