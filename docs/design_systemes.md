# Design des systèmes

> Phase 2. Règles chiffrées à figer avant tout code. Source unique des nombres : `simulations/params.json` ; formules : `simulations/formules.py` ; vérifications : `simulations/rapports/`. Les points marqués **[À VALIDER]** sont des propositions de ma part, pas des réponses du questionnaire.

---

## 1. Niveaux et XP

- **Aucun niveau maximum.** Les avancements continuent tous les 100 niveaux. Le jeu vise plusieurs mois, voire années, de progression (décision validée) : ≈ 61 h pour le niveau 100, 240 h pour le 200, 561 h pour le 300, puis 4 h par niveau.
- **Temps par niveau** (joueur qui farme à son niveau) : `T(n) = 10 × (1 + (n − 1) / 30)^b` minutes jusqu'au niveau 300, avec `b ≈ 1,327` choisi pour que `T(300) = 240` minutes. **Au-delà du niveau 300 : plateau à 4 h par niveau** (décision validée), pour éviter un enfer de progression ; les niveaux 400, 500, 1000 coûtent toujours 4 h.
  - Justification : courbe douce et régulière (aucun mur), 10 min au tout début, ≈ 14 min au niveau 10, ≈ 69 min au niveau 100, ≈ 2 h 28 au niveau 200, 4 h au niveau 300. Une loi en puissance sans palier évite les à-coups et reste définie à tout niveau.
- **XP requise** pour passer de `n` à `n + 1` : `T(n) × xpParMinute(n)` avec `xpParMinute(n) = 40 + 4n`.
- **XP par monstre** à son niveau : `xpParMinute(n) / 6` (6 monstres par minute de référence).
- **Sources d'XP** : monstres, boss (beaucoup plus), quêtes de combat (×1,5 par rapport aux kills demandés), quêtes de fabrication et d'activité (phase 7).
- **Écart de niveau** : un monstre de niveau inférieur de plus de 10 rapporte un XP décroissant (−10 % par niveau d'écart au-delà de 10, plancher 10 %) ; un monstre supérieur rapporte +5 % par niveau (plafond +50 %). **[À VALIDER]**

Tableau chiffré : `simulations/rapports/xp_stats.md` (voir aussi `economie.md` §2).

---

## 2. Points de stats

### 2.1 Six stats, plusieurs effets selon la classe et l'activité
**Force**, **Agilité**, **Intelligence**, **Endurance**, **Esprit**, **Concentration** (ajout validé : permet des effets de précision, de rendement et de réduction d'échec).

Principe : **une stat n'a pas un seul effet**. Son effet dépend de l'**activité en cours** (combat, forge, artisanat, alchimie, soin, récolte, commerce) et de la **classe** du joueur, qui fixe l'**affinité** avec chaque activité.

| Stat | Combat | Forge | Artisanat | Alchimie | Soin | Récolte | Commerce |
|---|---|---|---|---|---|---|---|
| **Force** | dégâts des armes lourdes | vitesse de forge (jusqu'à −30 % de temps) | — | — | — | vitesse de minage et de bûcheronnage | capacité de transport |
| **Agilité** | dégâts des armes légères, vitesse, esquive | — | vitesse de travail | — | — | pêche et cueillette | — |
| **Intelligence** | dégâts magiques | réduction d'échec (part de 30 %) | accès aux recettes avancées | puissance des potions (jusqu'à +25 %) | — | — | estimation de valeur plus fine |
| **Endurance** | PV, résistance | **puissance de l'objet forgé (jusqu'à +10 %)** | puissance de l'objet (jusqu'à +10 %) | durée des effets | — | résistance à la fatigue | — |
| **Esprit** | mana | — | — | durée des effets | puissance des soins (jusqu'à +30 %) | — | remises PNJ (jusqu'à −10 %) |
| **Concentration** | précision, coups critiques | **réduction d'échec** (jusqu'à −12 points, part de 70 %) | réduction d'échec | économie d'ingrédients (jusqu'à −20 %) | coût de mana réduit | rendement de récolte (jusqu'à +25 %) | — |

**[À VALIDER, calibrage phases 4 et 7]** : les cases et les plafonds sont des propositions.

### 2.2 Affinité de classe
`affinité` multiplie l'effet d'investissement de la stat dans l'activité :

| Situation | Affinité |
|---|---|
| Activité de la spécialité de la classe (épéiste en combat, forgeron en forge) | **1,0** |
| Classe hybride | 0,7 |
| Classe de métier en combat (pour rester viable) | 0,6 |
| Hors domaine (épéiste qui forge, forgeron sans combat dans son métier) | 0,4 |

Les classes légendaires ont une affinité 1,0 en combat **et** dans le domaine de leur Sceau (Forge, Pacte, Vie).

Exemple au niveau 100, avec 180 points investis dans **Endurance** :

| Classe | Activité | Affinité | Effet de l'Endurance |
|---|---|---|---|
| Épéiste | Combat | 1,0 | PV ×1,88 |
| Épéiste | Forge | 0,4 | +2,59 % de puissance sur l'objet forgé |
| Forgeron | Combat | 0,6 | PV ×1,53 |
| Forgeron | Forge | 1,0 | **+4,67 %** de puissance sur l'objet forgé |

Règle de calcul : combat `1 + (r − 1) × affinité` (non plafonné, car les monstres montent) ; activité hors combat `bonusMax × (1 − 1 / r_eff)` (saturant, borné par `bonusMax`), avec `r = 1,0035^points` et `r_eff = 1 + (r − 1) × affinité`. Cela évite qu'un artisan devienne trop fort par les seules stats. **La rareté d'un objet ou d'une classe ne dépend jamais d'une stat.**

### 2.3 Règle chiffrée
- **3 points par niveau.**
- **Plafond : 60 % des points totaux dans une même stat** (décision validée) : 540 points au niveau 300.
- **Valeur d'une stat** : `base(n) × (1 + c)^p`, avec `base(n) = 10 × (1 + 0,05 × (n − 1))`, `c = 0,35 %`, `p` = points investis dans cette stat.
- Un point apporte **+0,35 % de la valeur actuelle** de la stat : **gain relatif constant** à tout niveau ; gain absolu proportionnel à la valeur.

| Niveau | Gain absolu d'un point (stat sans point) | Gain absolu d'un point (stat au plafond) | Gain relatif |
|---|---|---|---|
| 1 | 0,035 | 0,035 | 0,350 % |
| 10 | 0,051 | 0,054 | 0,350 % |
| 50 | 0,121 | 0,165 | 0,350 % |
| 100 | 0,208 | 0,391 | 0,350 % |
| 200 | 0,383 | 1,348 | 0,350 % |
| 300 | 0,558 | 3,683 | 0,350 % |
| 500 | 0,908 | 21,079 | 0,350 % |

Dispersion du gain relatif entre les niveaux 1 et 500 : **0,000 %**.

### 2.4 Avantage d'un build spécialisé (limite connue)
Avec le plafond de 60 %, l'avantage d'un build à une stat principale sur un build réparti sur 6 stats est de **×1,25 (niveau 50), ×1,57 (100), ×2,48 (200), ×3,91 (300)**, contre ×12,4 au niveau 300 sans plafond. **Au-delà du niveau 300, cet avantage continue de croître** (×9,69 au niveau 500), parce que l'écart de points grandit linéairement et que l'effet est exponentiel. **[À SURVEILLER]** Pistes si nécessaire : atténuer `c` au-delà du niveau 300, ou rendre le plafond dégressif. À trancher en phase 4 après essais de jeu.

### 2.5 Réattribution payante
Coût proportionnel au revenu horaire de farm : **2 heures de farm** pour une réattribution complète, **0,6 heure** pour une seule stat (3 600 Écus au niveau 100, 9 600 au niveau 300). Pas de cooldown.

---

## 3. Avancements

Aux niveaux **100, 200, 300, 400…** : avancement n°1, 2, 3…
- Bonus multiplicatif sur **une stat**, en rotation Force → Agilité → Intelligence → Endurance → Esprit → Concentration, puis on recommence.
- Bonus : **+15 %** (n°1), puis +3 points par avancement jusqu'à **+30 %** (n°6), puis +30 % ensuite.
- **Tous les deux avancements, un continent se débloque** : Ysmark (n°2, niveau 200), Sahrane (n°4, niveau 400), Thornavel (n°6, niveau 600), Oryndel (n°8, niveau 800).

Tableau : `simulations/rapports/xp_stats.md` §4.

---

## 4. Classes

### 4.1 Effectifs et raretés
63 classes : **30 communes, 20 rares, 10 épiques, 3 légendaires**. Possession visée : **99 % / 0,6 % / 0,3 % / 0,1 %** des joueurs.

### 4.2 Contenu d'une classe
Chaque classe apporte : compétences actives, compétences passives, bonus de stats, accès à des recettes, accès à des zones. Barème proposé **[À VALIDER]** :

| Rareté | Actives | Passives | Bonus de stats | Recettes / zones | Domaine |
|---|---|---|---|---|---|
| Commune | 1 | 1 | +5 % sur 2 stats | 1 recette ou 1 zone | combat **ou** métier |
| Rare | 2 | 1 | +10 % sur 2 stats | 2 | combat uniquement |
| Épique | 3 | 2 | +15 % sur 3 stats | 3 | combat uniquement |
| Légendaire | 4 | 2 | +25 % sur 3 stats | 5 | combat **et** hors combat (commerce, fabrication, soin, affinité PNJ) |

Les 3 légendaires correspondent aux trois Sceaux (bible du monde §5) : **Forge** (fabrication), **Pacte** (commerce, affinité PNJ), **Vie** (soin).

Composition proposée des 30 communes **[À VALIDER]** : 12 de combat (une par catégorie d'arme), 6 de combat hybride (tank, soutien, éclaireur…), 12 de métier (forgeron, tailleur, tanneur, alchimiste, soigneur, marchand, mineur, bûcheron, pêcheur, cuisinier, enchanteur, éleveur). Les noms seront fixés en phase 5.

### 4.3 Livres et changement de classe
- Une classe s'obtient par un **livre physique** : objet **à identifiant unique** (UUID serveur), échangeable et revendable sur les marchés.
- **Changement de classe** : obtenir le livre de la classe visée, puis l'**utiliser** pour l'équiper.
- **États d'un livre** : `libre` → `équipé` (lié au joueur, ni vendable ni jetable tant que la classe est active) → `libre` quand on change de classe. Aucun livre n'est détruit. **[À VALIDER]**
- **Une seule classe active.** Cumul de classes : **reporté** (exceptionnel, très encadré, comme dans le manga).
- **Un joueur ne peut détenir qu'un exemplaire d'une même classe à la fois** (le second livre est refusé à la prise, ou reste à l'état de proposition de vente). Cooldown de changement : 10 minutes. **[À VALIDER]**
- **Classes communes** : livres vendus sans limite par les PNJ des villes (prix : 300 Écus) ; un PNJ de classe par ville.
- **Classes rares, épiques, légendaires** : jamais en vente PNJ ; elles n'apparaissent que par quêtes, coffres de donjon et boss (voir 4.4), puis circulent sur le marché.

### 4.4 Taux et offre
- **Tirage de classe** : `commune 99 % / rare 0,6 % / épique 0,3 % / légendaire 0,1 %`, uniforme dans la rareté ⇒ probabilité par classe : commune 3,3 %, rare 0,03 %, épique 0,03 %, légendaire 0,0333 %.
- **Offre de livres non communs** : budget de **1 quête rare par semaine pour 50 joueurs actifs** (0,02 par joueur et par semaine) ; une telle quête donne un **livre de classe dans 1 % des cas** (le reste : loot, argent, XP). Le tier du livre suit la répartition 60 / 30 / 10 des non communs.
- **Résultats de simulation** (voir `simulations/rapports/classes.md`) :
  - tirage direct sur 10 000 000 de tirages : commune 98,9976 %, rare 0,5997 %, épique 0,3019 %, légendaire 0,1008 % (écart max 0,0024 point, tolérance 0,05) ;
  - population de 200 000 serveurs de 50 joueurs : 1,024 % de détenteurs non communs (rare 0,614 %, épique 0,310 %, légendaire 0,101 %) avec une détention moyenne de 52 semaines.

---

## 5. Quêtes rares, épiques, légendaires

- **Budget serveur** : `floor(joueursActifs / 50)` quêtes par semaine au maximum (ex. 4 par semaine pour 200 joueurs actifs) ; le reste du budget s'accumule sous forme fractionnaire.
- Types de déclenchement mélangés : **lieu**, **moment** (marée, nuit des Veilles), **aléa fort**, **conditions de combat**.
- La **plupart** des récompenses sont du **loot, de l'argent ou de l'XP**, rarement une classe.
- **Anti-farm** : cooldown par compte et par quête, aucun spot répétable, difficulté très élevée, indices imprécis (bible du monde §7).
- Détails d'implémentation : phase 9.

---

## 6. Monstres, boss, loot

- **Monstres normaux** : XP et un peu d'argent ; **aucun objet** (pas de farm de drop).
- **Boss de zone, de donjon, de monde** : **seuls monstres qui lâchent du loot** ; XP et argent ×15 environ pour un boss de zone.
- **Coffres** (zones, donjons, ruines, coffres épiques à horaires) : loot ; **marchés** : achat.
- **Niveaux et stats de monstres** : chaque espèce a un niveau et des stats propres. Cible : un joueur de même niveau, build équilibré, tue un monstre normal en 8 à 12 secondes et un boss de zone en 60 à 120 secondes. Les stats de monstre suivent la même loi que les joueurs (`base(n) × (1 + c)^(1,2 × n)`, soit ≈ 40 % des points en stat de dégâts). **[À VALIDER, calibrage phase 9]**
- **Distribution** : taux de loot par défaut = taux d'équipement (voir §7.2).

---

## 7. Équipement

### 7.1 Catalogue
- **324 armes** (12 catégories × 27, annexe A) et **108 pièces d'armure** (3 matières × 3 emplacements × 12, annexe B). Armes : 2 capacités communes à la catégorie, 1 ultime propre, 1 passif propre. Armures : 1 capacité propre et 1 passif propre.
- **Pas de tiers** : aucune arme ne domine ; deux armes se distinguent par leur **niveau** et leur **rareté**, ainsi que par leur ultime et leur passif.
- Accessoires, outils, montures : même principe, plus tard.

### 7.2 Rareté d'un objet
- **Taux par défaut** : commun 99 %, rare 0,8 %, épique 0,19 %, légendaire 0,01 %.
- **Modulation par la forge** : avec `F` = niveau de forge effectif du fabricant (niveau de forge + bonus de classe), chaque rareté haute est multipliée par `1 + g × F / (F + 100)` avec `g = 2` (rare), `5` (épique), `10` (légendaire). Le commun reprend le reste. Plafond théorique : rare ×3, épique ×6, légendaire ×11.
- **Bonus de classe** : aucune +0, classe artisan commune +10, classe légendaire Forge +60.

| Forge effective | Commun | Rare | Épique | Légendaire |
|---|---|---|---|---|
| 0 | 99,007 % | 0,794 % | 0,1885 % | 0,0102 % |
| 50 | 98,125 % | 1,331 % | 0,4993 % | 0,0450 % |
| 100 | 97,684 % | 1,598 % | 0,6579 % | 0,0605 % |
| 200 | 97,230 % | 1,869 % | 0,8227 % | 0,0778 % |
| 400 | 96,870 % | 2,085 % | 0,9550 % | 0,0904 % |

Simulation (taux de base, forge 0, 10 000 000 de tirages) : 99,0057 / 0,7964 / 0,1882 / 0,0097 %, écart max 0,0057 point (tolérance 0,05). Détail : `simulations/rapports/equipement.md`.

### 7.3 Niveau et puissance d'un objet
- **Niveau d'objet** : `floor((2 × niveau des matériaux + niveau de forge) / 3)` (matériaux + niveau de forge du fabricant). **[À VALIDER]**
- **Puissance de base** : `20 × (1 + 0,05 × (niveauObjet − 1))`, multipliée par le coefficient de rareté : **commun ×1,0, rare ×1,15, épique ×1,35, légendaire ×1,7**. **[À VALIDER, calibrage phase 6]**

---

## 7b. Maîtrise et spécialisation (ajout du créateur, inspiré du principe d'Albion Online)

Objectif : pousser les joueurs à **se spécialiser** dans une arme plutôt qu'à changer selon la situation. Simulation : `simulations/sim_maitrise.py`, rapport `simulations/rapports/maitrise.md`.

**Deux niveaux de 1 à 100 par arme jouée**
- **Maîtrise de catégorie** (épées, arcs, bâtons…) : partagée par toutes les armes de la catégorie. Débloque les **6 capacités communes** de la catégorie aux niveaux 1, 10, 25, 45, 70 et 100. 40 h de jeu pour le maximum.
- **Spécialisation d'arme** (propre à chaque arme) : débloque le **passif** de l'arme au niveau 30 et son **ultime** au niveau 60, et apporte les bonus de stats. 60 h de jeu pour le maximum.
- Les deux niveaux montent ensemble, par l'usage en combat (jamais en restant inactif).

**Puissance effective** : `puissance = 0,55 + 0,45 × (0,4 × maîtrise + 0,6 × spécialisation) / 100`. Une arme sans progression vaut 0,55 ; au maximum, 1,0 : **x1,8**. Les joueurs non spécialisés n'ont donc aucune chance face à un joueur spécialisé de niveau égal, comme voulu.

**Parcours** : première arme au maximum en 60 h ; une 2e arme de la même catégorie démarre avec la maîtrise acquise (puissance 0,73 au lieu de 0,55) mais demande 60 h de spécialisation ; spécialiser les 324 armes représente 19 440 h : un puits de progression de fin de jeu.

**Récompenses de palier** (à fixer en phase 6) : un petit bonus de stat liée à la catégorie tous les 10 niveaux, une amélioration d'effet visuel de l'arme aux niveaux 50 et 100, un titre au niveau 100. Aucun bonus ne dépasse le plafond de 60 % par stat.

**Spécialisation de craft** : un niveau de 1 à 100 par type d'objet fabriqué (50 h pour le maximum). Elle augmente la qualité de forge : proposition `F_effectif = F × (1 + 0,5 × spécialisation / 100)` dans la formule de rareté, à simuler en phase 6.

**Armures** : même principe proposé (maîtrise par famille d'armure, spécialisation par pièce), à valider.

## 8. Forge

- **Niveau de forge** (propre à chaque joueur, distinct du niveau) : monte avec les **objets réussis**, les **objets rares**, les **quêtes** et la **classe**.
- **XP de forge par objet réussi** : `niveauObjet × coefficientRareté` (1, 5, 25, 125). XP pour monter de `F` à `F + 1` : `40 × (F + 1)^1,2`. **[À VALIDER, calibrage phase 6]**
- **Échec** : probabilité `clamp(0,30 − 0,004 × (F − niveauRecette) − réductionStats, 0,02, 0,60)`, où `réductionStats` vient de **Concentration** (70 %) et d'**Intelligence** (30 %), jusqu'à 12 points, pondérée par l'affinité de classe (§2.2).
- **Conséquence d'un échec** (le joueur choisit au moment de l'échec, couvrant les deux options du questionnaire) : **a)** récupérer le résultat, un objet à **−40 % de stats**, ou **b)** perdre **40 % des matériaux** et ne rien produire. **[À VALIDER]**
- La rareté finale n'est tirée **qu'en cas de réussite**, côté serveur, avec un identifiant unique.

---

## 9. Artisanat, commerce, alchimie, soin (cadre)

Détaillés en phase 7 : recettes cohérentes avec les matériaux, stations de travail, XP par activité (un artisan monte sans combattre), boutique PNJ, consommables, sorts de soin. Garde-fous anti-exploitation : XP par activité plafonné par heure, pas de gain sur les recettes triviales.

---

## 10. Marché entre joueurs (cadre)

Détails et chiffres : `economie.md` §6. Marché **inter-serveurs** ; **taxe de vente 12 %, frais d'annonce 2,5 %** (décision validée), réduits à **6 % et 1 %** pour les abonnés **VIP**. Durée 48 h ; estimation de valeur à partir de la rareté, du niveau et de l'historique.

---

## 11. Hors périmètre de la phase 2 (encore ouvert)

PvP en monde ouvert (protections débutants), guildes, donjons et boss de monde (contenu prioritaire), événements mondiaux : consignés dans `questions_ouvertes.md`.

### 11.1 Abonnement VIP (décision validée, à implémenter plus tard)
- **VIP mensuel** : seul avantage prévu = **taxes de marché réduites** (vente 6 % au lieu de 12 %, annonce 1 % au lieu de 2,5 %). Aucun gain de stats, de loot ni de rareté.
- **Plateforme** : une facturation mensuelle sur Roblox passe par un **abonnement Roblox (Subscriptions)** ; un Game Pass est un achat unique et ne se renouvelle pas. À confirmer lors du lancement de la phase 12.
- **Garde-fous** : aucun objet aléatoire payant (pas de classe, de livre ni de forge à acheter avec des Robux) ; public 16 ans et plus.
- Prévu comme **paramètre `tauxTaxes` selon le statut VIP** dans le service de marché (phase 8) ; achat et vérification du statut en phase 12.

---

## 12. Vision du créateur : rôles et économie jouée par les joueurs (2026-12-09)

Ce n'est **pas** une boucle unique « combattre, forger, vendre » que chacun fait seul. Le jeu vise une **grande population** où chaque joueur, selon sa **classe**, se spécialise (sans s'interdire le reste) et où l'**économie tourne entre joueurs**, sur le modèle d'Albion Online : les combattants rapportent du butin, les artisans le transforment, les forgerons fabriquent l'équipement, les commerçants font circuler les biens, d'une ville à l'autre et d'un continent à l'autre.

Règles de conception qui en découlent :
- **Les bonus de classe restent dans leur domaine.** Une classe de combat donne des capacités de combat, **aucun** bonus de forge ni d'artisanat. Une classe d'artisanat donne des bonus de forge ou de fabrication, pas de capacités de combat. Une classe de commerce donne des **réductions de taxes** et un **stockage de transport plus grand** (items d'une ville ou d'un continent à l'autre). Ces effets sont portés par les classes, en données.
- Rien n'est auto-suffisant : un combattant a intérêt à acheter son équipement, un forgeron à acheter ses matériaux, un commerçant à acheminer l'offre là où manque la demande. Les prix se forment entre joueurs ; le marché est inter-serveurs (§10).
- Le butin des monstres et boss alimente les matériaux ; les PNJ ne servent que de plancher et de plafond de prix (rachat à 40 %).

**Monstres et zones (cible de contenu)** : une zone de farm couvre une plage de **30 niveaux** (par exemple 110 à 140). Elle contient **5 à 6 types de monstres** dont le niveau est **tiré au hasard dans la plage**, et **un ou plusieurs boss** à **20 niveaux au-dessus du niveau maximum de la zone** (160 pour 110-140). Sur 300 niveaux : 10 zones, soit environ 55 à 60 monstres et 10 à 20 boss au minimum.

**Conséquence sur le code existant (à faire)** : aujourd'hui `Forge` applique un bonus de classe métier ; il reste à vérifier que seules les classes d'artisanat en bénéficient (c'est le cas : domaine `metier`), et à ajouter les effets de classe de commerce (taxes, stockage) en phase 8.
