# Métiers : enchantements, cuisine et alchimie, maîtrise de forge

Suggestions traitées : #65 (gemmes et enchantements), #68 (cuisine et alchimie), #67 (maîtrise de forge et de métier).
Rapport d'agent : `docs/rapports_agents/W4_T2_metiers_enchant.md`.

Ce document décrit les règles et les formules. Les tableaux de la fin sont générés à partir des données
(`src/shared/data/EnchantData.lua`, `src/shared/data/CookingData.lua`) ; en cas d'écart, les données font foi.

## 1. Enchantements et gemmes (`Enchanting.lua`, `EnchantData.lua`)

**Emplacements.** Une arme commune ou rare en a 1, une épique ou légendaire 2, +1 à partir du niveau 40 (plafond 3).
Un objet abîmé ne peut être ni serti ni enchanté.

**Gemmes.** Une gemme taillée réelle (`gemme_taillee_*`) se sertit dans un emplacement libre. Une gemme par type et par objet.
Le sertissage consomme la gemme et son coût en matériaux. Le désertissage fait perdre la gemme et rend 50 % du coût
de sertissage (au moins 1 exemplaire par matériau).

**Runes.** Une rune pose un enchantement ; un objet en porte au plus une. Remplacer une rune coûte 1,5 fois le coût
(arrondi au-dessus). Le coût est payé à chaque tentative, réussie ou non.

**Chance et pitié.** Chance de réussite = chance de base de la rune + 5 points par échec consécutif, plafonnée à 95 %.
Un échec ne détruit jamais l'objet, ne change pas l'enchantement existant et ne coûte que les matériaux.

**Qualité (5 tiers).** Le même jet sert à la réussite puis au tier : `jet < chance` réussit, et `jet / chance`
est réparti entre les tiers selon leurs poids.

| Tier | Nom | Poids | Multiplicateur d'effet |
|---|---|---|---|
| 1 | Ébauche | 40 % | x1,00 |
| 2 | Solide | 30 % | x1,20 |
| 3 | Fin | 17 % | x1,45 |
| 4 | Superbe | 9 % | x1,75 |
| 5 | Parfait | 4 % | x2,10 |

**Bonus de stats.** Chaque gemme ou rune donne `amount x multiplicateur du tier` (fraction de la valeur de base de la stat).
Les contributions d'une même stat s'additionnent, puis sont plafonnées à **+30 %** de la valeur de base (`maxStatBonus`).
Les noms de stats sont ceux de `ProgressionData.stats.names` (Force, Agilite, Intelligence, Endurance, Esprit, Concentration).

**Fonctions.** `Enchanting.socket(item, gem, inventory)`, `Enchanting.unsocket(item, slot, inventory)`,
`Enchanting.apply(item, enchantId, rngRoll, inventory)`, `Enchanting.statBonus(item)`, `Enchanting.slotsFor(item)`,
`Enchanting.chanceFor(rune, pity)`. Toutes les opérations renvoient un nouvel objet ; l'inventaire n'est débité
qu'après vérification du stock.

## 2. Cuisine et alchimie (`Cooking.lua`, `CookingData.lua`)

**Catégories.** Nourriture, boisson, potion. **Un seul plat actif par catégorie** : manger un plat remplace le précédent
de la même catégorie (`Cooking.consume`). `Cooking.activeBuffs(list, now)` ne garde que le plus récent encore actif.

**Péremption.** Un plat fabriqué (avec horloge fournie) a une date limite : nourriture 2 h, boisson 1 h, potion 6 h.
Passée cette date, `Cooking.canEat` refuse le plat.

**Durée d'effet.** Entre 5 et 30 minutes (`durationSeconds`).

**Qualité selon le métier.** Qualité = 1 + une tranche par 20 niveaux au-dessus du niveau de la recette, plafonnée à 5 ;
un jet inférieur à 0,15 ajoute encore un cran. Chaque cran au-dessus de 1 ajoute 10 % aux bonus de stat.
Les effets de statut (`protection`, `regeneration`, existants dans `StatusData`) ne changent pas avec la qualité.

**Refus propres.** Niveau trop bas (`skill_too_low`), ingrédients manquants (`missing_ingredients`, avec la liste
de ce qui manque), recette inconnue. Aucun ingrédient n'est débité en cas de refus.

**Ingrédients.** Tous les identifiants sont des matériaux réels de `MaterialCatalog` (vérifiés par test).
Les identifiants de plats commencent par `plat_`, `boi_` ou `alc_` : aucun ne recouvre `ConsumableCatalog`.

## 3. Maîtrise (`Mastery.lua`)

**Niveaux 1 à 100** (`CraftingData.maxLevel`).

**XP requise** pour passer du niveau L au niveau L+1 : `floor(40 x (L+1)^1,2 + 0,5)`, soit la courbe exacte de la forge
(`EquipmentData.forge`). Un test vérifie que les deux courbes restent identiques. Au niveau 100, la progression s'arrête.

**XP d'une action** (`Mastery.gain(level, baseXp, action, itemTier)`) :
- palier de pièce : +10 % par palier au-dessus de 1, palier borné entre 1 et 8 ;
- action de plus de 10 niveaux sous le joueur (écart strictement supérieur à 10) : XP divisée par 10 (rendements décroissants).

**Progression** : `Mastery.advance(level, xp, amount)` renvoie le nouveau niveau, l'XP restante dans le niveau et les niveaux gagnés.

**Bonus** (`Mastery.bonuses(level)`), interpolés linéairement de 0 (niveau 1) à leur maximum (niveau 100) :

| Bonus | Maximum | Usage |
|---|---|---|
| Probabilité de qualité supérieure | +20 points | à brancher sur le tirage de qualité de la cuisine ou de la forge |
| Économie de matériaux | 25 % | `Mastery.materialCount(count, level)`, jamais moins de 1 exemplaire |
| Vitesse de fabrication | durée x 0,6 | `speedFactor` multiplie la durée d'une fabrication |

## 4. Intégration à faire (non branché)

Ces modules sont purs et n'ont été reliés à aucun service, aucun remote ni aucun écran.

- **Service serveur** : tenir l'inventaire, la maîtrise par métier et la liste des plats actifs ; appeler
  `Enchanting.socket/unsocket/apply`, `Cooking.craft/consume` et `Mastery.advance` depuis les remotes validés
  (`RemoteGuard`), avec l'horloge serveur et un générateur aléatoire serveur.
- **Remotes proposés** : `EnchantSocket`, `EnchantUnsocket`, `EnchantApply`, `CookAt` (fabriquer), `CookEat`
  (consommer un plat), `MasteryInfo` (lecture). Ils passent par `RemoteDefinitions.lua`, à déclarer par l'orchestrateur.
- **Lien avec la forge** : `Forge.craft` accepte déjà une spécialisation (0 à 100) ; `Mastery.bonuses` peut
  l'alimenter. Non fait : aucune modification de `Forge.lua`.
- **Statuts** : les effets de type statut ne sont que référencés (`protection`, `regeneration`). Leur application
  passe par `StatusEffects` lorsque le service de combat les branchera.

## 5. Limites

- Les multiplicateurs, poids et chances sont des valeurs de départ : à équilibrer avec `simulations/` avant publication.
- Le désertissage rend au moins 1 exemplaire par matériau : ce minimum rend le désertissage peu coûteux pour les
  gemmes à coût unique. À revoir si l'économie devient trop généreuse.
- `Enchanting.statBonus` plafonne chaque stat, mais ne compte pas les emplacements : c'est `socket` qui les limite.
- Rien n'a été vérifié dans Roblox Studio : seuls les tests Lune, luau-lsp, stylua et selene ont été lancés.

## 6. Tableaux des données

## GEMS
| Identifiant | Élément | Stat | Bonus T1 | Sertissage |
|---|---|---|---|---|
| `gemme_taillee_rubis_taille` | feu | Intelligence | 3.0 % | 1 lingot_lingot_d_acier |
| `gemme_taillee_saphir_taille` | glace | Concentration | 3.0 % | 1 lingot_lingot_d_acier |
| `gemme_taillee_emeraude_taillee` | vie | Endurance | 3.0 % | 1 lingot_lingot_d_acier |
| `gemme_taillee_topaze_taille` | foudre | Agilite | 3.0 % | 1 lingot_lingot_d_acier |
| `gemme_taillee_amethyste_taillee` | vol de vie | Esprit | 2.5 % | 1 lingot_lingot_d_acier |
| `gemme_taillee_opale_taillee` | esquive | Agilite | 2.5 % | 1 lingot_lingot_d_acier |
| `gemme_taillee_jade_taille` | résistance | Endurance | 2.5 % | 1 lingot_lingot_d_acier |
| `gemme_taillee_grenat_taille` | critique | Force | 2.5 % | 1 lingot_lingot_d_acier |
| `gemme_taillee_onyx_taillee` | ténèbres | Esprit | 2.0 % | 1 lingot_lingot_d_acier |
| `gemme_taillee_turquoise_taille` | vent | Agilite | 2.0 % | 1 lingot_lingot_d_acier |
| `gemme_taillee_lapis_lazuli_taille` | sagesse | Intelligence | 2.0 % | 1 lingot_lingot_d_acier |
| `gemme_taillee_citrine_taille` | précision | Concentration | 2.0 % | 1 lingot_lingot_d_acier |
| `gemme_taillee_peridot_taille` | poison | Force | 2.0 % | 1 lingot_lingot_d_acier |
| `gemme_taillee_diamant_taille` | lumière | Concentration | 3.0 % | 1 lingot_lingot_de_or |
| `gemme_taillee_cristal_de_braise_taille` | feu supérieur | Intelligence | 4.0 % | 1 lingot_lingot_de_or |
| `gemme_taillee_cristal_de_givre_taille` | glace supérieure | Concentration | 4.0 % | 1 lingot_lingot_de_or |
| `gemme_taillee_cristal_de_foudre_taille` | foudre supérieure | Agilite | 4.0 % | 1 lingot_lingot_de_or |
| `gemme_taillee_cristal_d_ombre_taille` | ombre | Esprit | 4.0 % | 1 lingot_lingot_de_or |
## RUNES
| Identifiant | Élément | Stat | Bonus T1 | Chance de base | Coût |
|---|---|---|---|---|---|
| `rune_brasier` | feu | Intelligence | 4.0 % | 80 % | 2 essence_essence_mineure_de_feu, 1 lingot_lingot_d_acier |
| `rune_gel` | glace | Concentration | 4.0 % | 75 % | 2 essence_essence_mineure_de_givre, 1 reactif_sel_de_mercure |
| `rune_tempete` | foudre | Agilite | 4.0 % | 70 % | 1 essence_essence_pure_de_foudre, 1 poudre_poudre_de_cuivre |
| `rune_sylve` | vie | Endurance | 5.0 % | 80 % | 2 essence_essence_mineure_de_nature, 2 reactif_resine_de_pin |
| `rune_sangsue` | vol de vie | Esprit | 4.0 % | 60 % | 1 essence_essence_pure_de_sang, 1 reactif_colle_d_os |
| `rune_ombre_furtive` | esquive | Agilite | 4.0 % | 65 % | 1 essence_essence_pure_de_ombre, 1 poudre_poudre_de_argent |
| `rune_tranchant` | critique | Force | 4.0 % | 70 % | 2 lingot_lingot_d_acier_trempe, 1 poudre_poudre_de_cobalt |
| `rune_bastion` | résistance | Endurance | 4.0 % | 75 % | 1 lingot_lingot_de_argent, 1 reactif_argile |
| `rune_oeil_de_faucon` | précision | Concentration | 4.0 % | 75 % | 1 reactif_verre_brut, 1 poudre_poudre_de_argent |
| `rune_marees` | eau | Esprit | 3.0 % | 80 % | 2 essence_essence_mineure_de_eau, 1 reactif_gomme_arabique |
| `rune_vent_leger` | vent | Agilite | 3.0 % | 85 % | 2 essence_essence_mineure_de_vent, 1 reactif_huile_de_lin |
| `rune_fer_ancien` | force | Force | 3.0 % | 85 % | 1 lingot_lingot_d_acier_noir, 2 poudre_poudre_de_fer |
| `rune_savoir` | sagesse | Intelligence | 3.0 % | 85 % | 2 essence_essence_mineure_de_arcane, 1 reactif_soufre |
## RECIPES
| Identifiant | Nom | Catégorie | Niveau | Durée (min) | Ingrédients | Effets |
|---|---|---|---|---|---|---|
| `plat_ragout_de_sanglier` | Ragoût de sanglier | nourriture | 1 | 10 | 2 viande_viande_de_sanglier, 1 legume_carotte, 1 cond_sel_gris | statut regeneration |
| `plat_soupe_de_poireau` | Soupe de poireau | nourriture | 1 | 7 | 2 legume_poireau, 1 legume_navet, 1 cond_sel_gris | Endurance +4 % |
| `plat_truite_grillee` | Truite grillée | nourriture | 1 | 10 | 2 poisson_truite, 1 herbe_melisse_des_rives, 1 cond_sel_gris | Agilite +4 % |
| `plat_brochet_au_thym` | Brochet au thym | nourriture | 2 | 10 | 2 poisson_brochet, 1 herbe_thym_de_la_sylve_grise | Esprit +4 % |
| `plat_saumon_fume` | Saumon fumé | nourriture | 2 | 15 | 2 poisson_saumon, 2 cond_sel_gris | Endurance +5 % |
| `plat_lapin_aux_champignons` | Lapin aux champignons | nourriture | 2 | 15 | 2 viande_viande_de_lapin, 1 champi_cepe, 1 legume_oignon | Force +3 % ; statut protection |
| `plat_gateau_aux_fruits` | Gâteau aux fruits | nourriture | 2 | 5 | 2 fruit_pomme_des_rives, 1 farine_farine_de_ble | Esprit +3 % |
| `plat_tarte_aux_baies` | Tarte aux baies | nourriture | 3 | 20 | 2 fruit_mure_des_brumes, 1 farine_farine_de_avoine, 1 cond_cannelle | Concentration +5 % |
| `plat_pain_de_seigle` | Pain de seigle | nourriture | 4 | 15 | 2 farine_farine_de_seigle, 1 cond_cumin | statut regeneration |
| `plat_potage_de_citrouille` | Potage de citrouille | nourriture | 3 | 10 | 2 legume_potiron, 1 cond_muscade | Intelligence +4 % |
| `plat_salade_de_betterave` | Salade de betterave | nourriture | 2 | 7 | 2 legume_betterave, 1 legume_radis, 1 herbe_achillee_des_rives | Endurance +3 % |
| `plat_civet_de_cerf` | Civet de cerf | nourriture | 3 | 20 | 2 viande_viande_de_cerf, 1 champi_morille, 1 cond_poivre_noir | Force +6 % |
| `plat_brochettes_de_perdrix` | Brochettes de perdrix | nourriture | 2 | 10 | 2 viande_viande_de_perdrix, 1 cond_piment | Agilite +5 % |
| `plat_omelette_aux_herbes` | Omelette aux herbes | nourriture | 1 | 5 | 1 viande_viande_de_faisan, 1 legume_oignon, 1 herbe_melisse_des_rives | Concentration +3 % |
| `plat_ragout_de_lievre` | Ragoût de lièvre | nourriture | 4 | 20 | 3 viande_viande_de_lievre, 1 legume_celeri, 1 cond_clou_de_girofle | statut regeneration |
| `plat_pate_de_sanglier_au_safran` | Pâté de sanglier au safran | nourriture | 4 | 25 | 2 viande_viande_de_sanglier, 1 cond_safran, 1 farine_farine_de_orge | Force +4 % ; statut protection |
| `plat_festin_des_rives` | Festin des rives | nourriture | 5 | 30 | 2 viande_viande_de_cerf, 1 legume_panais, 1 fruit_pomme_des_rives | Endurance +6 % ; Force +3 % |
| `plat_soupe_de_champignons` | Soupe de champignons | nourriture | 2 | 7 | 2 champi_pleurote, 1 legume_oignon | statut regeneration |
| `boi_infusion_de_menthe` | Infusion de menthe | boisson | 1 | 5 | 2 herbe_menthe_des_salines, 1 herbe_melisse_des_rives | Intelligence +3 % |
| `boi_cidre_de_pomme` | Cidre de pomme | boisson | 2 | 15 | 3 fruit_pomme_des_rives, 1 herbe_achillee_des_rives | Endurance +3 % |
| `boi_jus_de_mure_fermente` | Jus de mûre fermenté | boisson | 3 | 15 | 3 fruit_mure_des_brumes, 1 herbe_gentiane_des_brumes | Concentration +4 % |
| `boi_tisane_de_camomille` | Tisane de camomille | boisson | 1 | 10 | 2 herbe_camomille_des_salines, 1 herbe_consoude_des_salines | statut protection |
| `alc_elixir_de_force` | Élixir de force | potion | 1 | 15 | 2 herbe_achillee_des_rives, 1 poudre_poudre_de_fer, 1 reactif_soufre | Force +10 % |
| `alc_philtre_de_givre` | Philtre de givre | potion | 2 | 15 | 2 herbe_menthe_des_salines, 1 essence_essence_mineure_de_givre, 1 reactif_sel_de_mercure | Concentration +8 % |
| `alc_tonique_de_nature` | Tonique de nature | potion | 1 | 15 | 2 herbe_melisse_des_rives, 1 essence_essence_mineure_de_nature | statut regeneration |
| `alc_fiole_de_bastion` | Fiole de bastion | potion | 2 | 15 | 2 herbe_consoude_des_salines, 1 poudre_poudre_de_zinc, 1 reactif_sel_de_mercure | statut protection |
| `alc_potion_de_vivacite` | Potion de vivacité | potion | 1 | 10 | 2 fleur_violette, 1 reactif_soufre, 1 herbe_trefle_des_salines | Agilite +8 % |
| `alc_elixir_de_savoir` | Élixir de savoir | potion | 3 | 15 | 2 champi_pleurote, 1 essence_essence_mineure_de_arcane, 1 reactif_alcool_pur | Intelligence +8 % |
| `alc_fiole_de_concentration` | Fiole de concentration | potion | 3 | 15 | 2 herbe_gentiane_des_brumes, 1 reactif_alcool_pur, 1 poudre_poudre_de_cuivre | Concentration +8 % |
| `alc_draught_d_esprit` | Breuvage d'esprit | potion | 3 | 20 | 2 herbe_pissenlit_des_brumes, 1 essence_essence_mineure_de_lumiere, 1 reactif_cire_d_abeille | Esprit +8 % |
| `alc_philtre_de_foudre` | Philtre de foudre | potion | 1 | 10 | 1 essence_essence_mineure_de_foudre, 1 poudre_poudre_de_cuivre, 1 herbe_melisse_des_rives | Agilite +6 % |
| `alc_baume_de_sang` | Baume de sang | potion | 2 | 15 | 2 herbe_arnica_des_salines, 1 essence_essence_mineure_de_sang | statut regeneration |
| `alc_huile_de_resistance` | Huile de résistance | potion | 6 | 15 | 1 reactif_huile_de_lin, 1 reactif_argile, 2 herbe_consoude_des_salines | Endurance +8 % ; statut protection |
| `alc_essence_de_braise` | Essence de braise | potion | 2 | 15 | 1 essence_essence_mineure_de_feu, 1 poudre_poudre_de_zinc, 1 reactif_resine_de_pin | Intelligence +6 % |
| `alc_elixir_des_ombres` | Élixir des ombres | potion | 2 | 15 | 1 essence_essence_mineure_de_ombre, 1 herbe_belladone_des_salines, 1 reactif_charbon_actif | Esprit +6 % |
