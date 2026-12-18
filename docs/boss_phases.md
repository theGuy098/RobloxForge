# Boss multi-phases, télégraphie et mise à l'échelle

Suggestions 38 (boss multi-phases) et 32 (télégraphie des attaques de boss), plus l'adaptation au nombre
de joueurs et le partage du butin. Logique pure, testée sous Lune. **Rien n'est branché au serveur** :
les points d'intégration sont listés en fin de document. Aucune vérification en Studio.

## 1. Modules

| Fichier | Rôle |
|---|---|
| `src/shared/data/BossPhaseData.lua` | Phases, compétences et signatures des 12 boss du bestiaire. Données seules. |
| `src/shared/logic/BossPhases.lua` | Machine d'état : seuils de PV, enrage, invocations d'adds, transition. |
| `src/shared/logic/Telegraph.lua` | Zones d'alerte au sol (cercle, anneau, cône, ligne), annonce équitable, couleurs et motifs. |
| `src/shared/logic/BossScaling.lua` | Multiplicateurs selon le nombre de joueurs, parts de butin. |
| `tests/BossPhases.spec.lua`, `tests/Telegraph.spec.lua`, `tests/BossScaling.spec.lua` | 42, 53 et 23 tests. |

## 2. Phases

Trois phases pour chaque boss, aux seuils de PV 100 %, 66 % et 33 %.

- **Phase 1 (100 %)** : attaques de base (`m1`, `charge`, `cone`) et la compétence 1. Cadence ×1,0.
- **Phase 2 (66 %)** : compétences 1 et 2, signature du boss. Cadence ×1,15. Invoque 2 adds par vague (plafond 3), une vague toutes les 20 s.
- **Phase 3 (33 %)** : compétences 2 et 3, signature. Cadence ×1,35. Invoque 3 adds par vague (plafond 4), une vague toutes les 15 s. **Enrage** 60 s après l'entrée dans la phase : dégâts infligés ×1,25.

Règles de la machine (`BossPhases`) :

- La phase ne revient jamais en arrière, même après un soin.
- Un saut de deux seuils (ex. 100 % → 20 %) produit **une seule** annonce, celle de la phase atteinte.
- Chaque entrée dans une phase ouvre une **transition de 2 s** : le boss est invulnérable (`damageTaken = 0`).
- Pas de vague d'adds pendant la transition, ni rattrapage des vagues manquées (une seule vague après un long trou).
- Le plafond d'adds vivants est passé à chaque tick (`onTick(now, addsAlive)`).
- Sérialisation : `serialize()` produit un état de nombres et de booléens ; `BossPhases.restore(def, état)` renvoie la machine, ou `nil` et la raison si l'état ne correspond pas à la définition.

## 3. Télégraphie

Chaque compétence est annoncée par une ou plusieurs zones au sol, avec une durée d'annonce (`windup`).

- **Durée minimale** (`Telegraph.minWindup(catégorie, isTouch)`) : 0,6 s pour une attaque légère, 0,9 s pour une lourde, **+0,25 s sur écran tactile**.
- **Validation** (`Telegraph.validate(attaque, isTouch)`) : signale une annonce trop courte, une catégorie inconnue, une attaque sans forme, une forme invalide.
- **Formes** : cercle (`circle`), anneau (`ring`), cône (`cone`, ouverture totale en degrés), ligne (`line`, rectangle qui part de l'origine). Les bords comptent comme « dedans » (`Telegraph.contains`).
- **Avancement** : `Telegraph.progress(zone, now)`, de 0 à 1, borné.
- **Lisibilité** : trois niveaux de danger (jaune, orange, rouge), couleurs de la palette Okabe-Ito et **motif obligatoire** (pointillé, rayé, plein) pour ne jamais reposer sur la couleur seule.
- **Champ `delay`** : décalage de chaque vague après le début de la compétence (ex. 0,35 s entre deux vagues, 1,3 s entre trois cercles, soit plus que la recharge d'esquive de 1,2 s).

Durée d'annonce retenue : **1,2 s** pour toutes les compétences lourdes, soit au-dessus du minimum tactile (1,15 s).
Les fiches de conception (`docs/monstres/boss/*.md`) donnaient des marqueurs de 0,55 à 0,70 s ; ils ne
passent pas la règle et ont été relevés. Les fiches restent à corriger.

## 4. Mise à l'échelle et butin

`BossScaling.factors(nombreDeJoueurs)` renvoie `{ hpMul, damageMul, addsMul }` :

| Joueurs | 1 | 2 | 3 | 5 | 10 (plafond) |
|---|---|---|---|---|---|
| PV × | 1,00 | ≈1,65 | ≈2,21 | 3,20 | ≈5,28 |
| Dégâts × | 1,00 | 1,05 | 1,10 | 1,20 | 1,45 |
| Adds × | 1,00 | 1,15 | 1,30 | 1,60 | 2,35 |

- PV : puissance douce `n ^ (ln 3,2 / ln 5)`, continue et croissante. Au-delà de 10 joueurs, rien ne grossit.
- Entrées non entières ramenées à l'entier inférieur ; nil, zéro, négatif ou NaN valent 1 joueur.
- Adds : le serveur arrondit `count × addsMul` à l'entier voulu.

`BossScaling.lootShare(participants, dégâtsParContributeur)` :

- Éligible : au moins **5 %** des dégâts totaux du boss (tous contributeurs confondus) et présent au combat.
- Si personne n'est éligible, le meilleur contributeur présent reçoit tout (un boss tué donne toujours un butin).
- Parts proportionnelles aux dégâts, somme égale à 1. Ex æquo départagés par l'ordre de la liste : déterministe.

## 5. Tableau des boss

Les identifiants sont ceux de `Bestiary.lua`. Les noms de compétences viennent des fiches. La signature
(en gras) est l'attaque propre au boss, présente dans les phases 2 et 3.

| Boss | Zone | Adds (espèce) | Phase 2 (66 %) : compétences et signature | Phase 3 (33 %) : compétences et signature |
|---|---|---|---|---|
| Vieux Crabe-Roi (`vieux_crabe_roi`) | Grèves de Mareval | `crabe_de_roche` | Claquement de pinces, Balayage de carapace, **Fauchage au crochet** | Balayage de carapace, Croix de couronne, **Fauchage au crochet** |
| Meunier Fendu (`meunier_fendu`) | Sillons de sel | `garde_des_moulins` | Pales du moulin, Trémie, **Bond de farine** | Trémie, Meule, **Bond de farine** |
| Cerf Blanc des Brumes (`cerf_blanc_des_brumes`) | Futaies grises | `cerf_spectre` | Pluie de lueur, Ramure, **Balayage des défenses** | Ramure, Course blanche, **Balayage des défenses** |
| Mère des Noyés (`mere_des_noyes`) | Tourbières noires | `noye` | Chant des noyés, Chaînes croisées, **Traînée de fange** | Chaînes croisées, Vague tentaculaire, **Traînée de fange** |
| Contremaître de Fer (`contremaitre_de_fer`) | Fosses du Col | `golem_de_schiste` | Marteau-pilon, Fissures, **Piétinement fendu** | Fissures, Coulée de vapeur, **Piétinement fendu** |
| Matriarche des galeries (`matriarche_des_galeries`) | Fosses du Col | `chauve_souris_de_fosse` | Rafale de crocs, Toile de cornes, **Piqué de schiste** | Toile de cornes, Vol rasant, **Piqué de schiste** |
| Archiviste Desséché (`archiviste_desseche`) | Dunes de verre | `momie_de_sel` | Cercle de sable, Souffle de parchemin, **Sillon du ver** | Souffle de parchemin, Rangée de livres, **Sillon du ver** |
| Cendrier Premier (`cendrier_premier`) | Coulées de Brasillon | `elementaire_de_lave` | Ligne de fissure, Gerbe de braise, **Onde de magma** | Gerbe de braise, Cercle de braise, **Onde de magma** |
| Wyrm de la Faille (`wyrm_de_la_faille`) | Coulées de Brasillon | `salamandre` | Trois morsures, Passe de la gueule, **Sillage de braise** | Passe de la gueule, Vague de flammes, **Sillage de braise** |
| Gardien du Col Glacé (`gardien_du_col_glace`) | Crêtes gelées | `yeti_de_crete` | Trois cercles de givre, Croix de glace, **Balayage glacé** | Croix de glace, Vague de givre, **Balayage glacé** |
| Statue Veilleuse (`statue_veilleuse`) | Ruines de la Couronne | `sentinelle_de_pierre` | Couronne de runes, Regard de pierre, **Estocade runique** | Regard de pierre, Éclat de pierre, **Estocade runique** |
| Souvenir du Premier Forgeron (`souvenir_du_premier_forgeron`) | Ruines de la Couronne | `ombre_des_archives` | Trois coups de mémoire, Enclume, **Marteau de mémoire** | Enclume, Écho du marteau, **Marteau de mémoire** |

Chaque boss a ses annonces propres (phases 2 et 3), dans `BossPhaseData.lua`. Exemple : « Le colosse
s'enflamme ! » pour le Cendrier Premier.

Les compétences sont décrites par leurs formes (`shapes`) : disques, anneaux, cônes, bandes, croix. Les
formes des compétences de type « cercle puis anneau » reprennent le gabarit commun des fiches
(disque de rayon 11 sur le joueur, puis anneau 16 à 36 sur le boss, 0,35 s plus tard).

## 6. Points d'intégration (non branchés)

À faire par l'orchestrateur ; aucun de ces fichiers n'a été modifié.

1. **`src/server/services/MonsterService.lua`** : à l'apparition d'un boss, `BossPhases.new(BossPhaseData.bosses[id])` ; multiplier les PV par `BossScaling.factors(joueursProches).hpMul`, les dégâts par `damageMul`. Ajouter `serialize` à la sauvegarde si l'état doit survivre à un redémarrage.
2. **Chaque coup reçu par le boss** : `machine:onHealth(PV / PVmax, now)`, puis traiter les événements : `phase` (annonce et transition), `summon` (apparition de `count` adds de l'espèce `species`, près du boss), `enrage`.
3. **Chaque tick serveur** : `machine:onTick(now, nombreAddsVivants)`, avec les mêmes traitements.
4. **Dégâts reçus** : si `machine:modifiers(now).damageTaken == 0`, ignorer le coup (invulnérable). **Dégâts infligés** : multiplier par `damageDealt`. **Cadence** : multiplier les délais d'attaque par `1 / attackSpeed`.
5. **Choix d'attaque** : `machine:currentAttacks()` renvoie des identifiants. `m1`, `charge` et `cone` existent déjà dans `shared/logic/monstres/Attaques.lua`. Les compétences nommées (ex. `claquement_de_pinces`) **n'ont pas encore de logique de frappe** : il faut les exécuter à partir de `BossPhaseData.bosses[id].skills` et de leurs `shapes`.
6. **Télégraphie** : pour chaque forme, `Telegraph.make(forme.kind, { x, z, … }, skill.windup, { startedAt = now + forme.delay (ou now), danger = "rouge" })`, en convertissant les positions relatives (`ancre` = `"joueur"` ou `"boss"`) en coordonnées du monde. Le client dessine la zone avec la couleur et le motif de la zone. Les réglages de danger sont à choisir par compétence.
7. **Butin** : à la mort du boss, `BossScaling.lootShare(idsPresents, dégâtsParJoueur)` ; attribuer le butin selon les parts (le module `Loot.lua` reste à brancher).
8. **Annonce et remote** : envoyer `text` (événement `phase`) au client. Le remote correspondant n'existe pas encore : à déclarer dans `src/shared/data/RemoteDefinitions.lua` (type `serverEvent`), puis à écouter dans `src/client/ui/BossBar.lua`.
9. **Phases et barre de vie** : `BossBar.lua` affiche le PV ; il peut afficher aussi le nom de la phase.

## 7. Limites

- Aucun test en Studio : rendu des zones, précision des positions dans le monde, lisibilité réelle sur mobile, performances.
- Les 12 boss sont écrits comme des gabarits (archétype) expandés en tables ; il n'y a pas de tirage aléatoire. Les valeurs (seuils, cadences, adds, enrage, annonces) sont des propositions à équilibrer, à valider par simulation (`BalanceSim`) et par le créateur.
- Les dimensions des formes viennent des fiches de conception, qui restent à valider. Le décalage `delay` de 0,35 s entre vagues est un choix uniforme, non tiré d'une fiche.
- Les compétences à « cercles qui suivent le joueur » (trois cercles) sont datées au départ de chaque marqueur ; le suivi réel est à implémenter côté serveur.
