# Boss de monde posés dans le monde — drapeau `bossDeMonde`, éteint

Éteint : rien ne change (trois boss seulement annoncés par `worldEvents`).
Il faut `bossDeMonde`, `bossTelegraph` et `terrainContinent` ; `worldEvents` pour le bandeau et le repère.

## Pilote
`ServerConfig`, `FeatureFlags.spec` et `StringsExtra` : déjà faits. Reste `DataSchema` (`sauvegarde`) : champ
facultatif `bossDeMonde = { [id] = début de l'apparition payée }`. Aucun `init`, aucun remote.

## Les sept boss (`data/BossDeMondeData`, chiffres à régler)
| Boss | Niveau | Région (x, z) | Corps | Son idée |
|---|---|---|---|---|
| Vieux Crabe-Roi | 20 | Val d'Aube (-6170, 5450) | son modèle | pinces, croix, anneau |
| Orque des braises | 150 | Terres de Braise (19400, 3560) | `orque_dino_magma` | trois coulées, geysers, anneau puis centre |
| Meunier Fendu | 60 | Steppes d'Ocre (-13660, 8730) | son modèle | pales en croix, meules |
| Smilodon des cimes | 115 | Couronne Blanche (-170, -19720) | `smilodon_rose` | bonds, griffes, queue, avalanche |
| Cerf Blanc des Brumes | 40 | Marches Sylvestres (240, -13540) | `cerf_du_phare` (ancien modèle interdit) | lueurs, ramure, charge |
| Phénix des sables | 90 | Mer de Sable (380, 18980) | `phenix_eventails` | éventail à trois branches puis tourné |
| Croc des fanges | 50 | Basses-Fanges (17510, 19630) | `crocodile_violet_herbe` | mâchoires, bulles, roulade |

- Allumé : un boss toutes les 30 min, chacun revient toutes les 3 h 30, fenêtre de 25 min. Les trois anciens
  changent donc d'heure (seulement drapeau allumé).
- Récompense : au moins 5 % des dégâts et présent ; 3 fois un monstre du niveau à partager, équipement de boss,
  matériaux (les quatre neufs : `Data.butin`). Une fois par joueur et par apparition.
- Bandeau : nom traduit, région et ville la plus proche (sur téléphone : nom, minutes, ville). L'ancien bandeau
  ne nommait en fait aucune zone, contrairement à ce que j'avais écrit.
- Repère rouge sur la minicarte (collé au bord : il donne la direction), sur la vue agrandie et sur la carte.
  Pas de flèche à l'écran comme pour les quêtes (`GuideHud` inchangé).
- Le marché des informations suit les mêmes horaires et connaît les sept noms.

## Durée simulée (vrai moteur `DungeonBoss`, joueur moyen au niveau du boss, morts de retour après 20 s)
Vie pour un joueur = 330 s de frappe. À 3 : environ 6 min 50 ; à 6 : 5 min 40 ; à 12 : 4 min 10.
Seul : presque jamais gagné (voulu : le seuil demandé est trois).

## Tests
`BossDeMonde` 10/10 (environ 80 s), `BossMondeCombat`, `MarcheInfos`, `WorldEventFlow`, `CarteVue`,
`TextesEnDur` verts. `controler_carte` 640x360 fr : 0 faute.

## À regarder dans Studio, non testé
Les sept lieux (décor, arbres, pente, accès), les modèles affichés et leur taille, les zones au sol, le repère
sur la minicarte (non vu allumé), la durée avec de vrais joueurs (et leurs armes).
