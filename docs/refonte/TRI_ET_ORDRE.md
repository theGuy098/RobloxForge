# Refonte : ce qu'on garde, ce qu'on change, dans quel ordre

Écrit le 23 décembre 2026 par la session principale, après lecture complète de `PLAN_DIRECTEUR.md` et `REFONTE_CARTE.md` (copiés dans ce dossier). **Ces deux documents commandent** ; celui-ci les applique à l'état réel du jeu, qui a avancé depuis qu'ils ont été écrits (ils partent du commit 6f753dc). Les réponses du créateur gagnent toujours.

## 1. Fichiers cités par le plan et pas encore reçus
- `donnees/carte_orrevane.json` : **fait autorité** (42 lieux, 11 donjons, lieux à tenir, tracé de la Fêlure, vues). Les positions des 14 villes, 18 routes, 7 passages et 10 quartiers sont déjà dans `REFONTE_CARTE.md`, mais pas le reste.
- `QUESTIONS_REPONSES.md` : les 116 réponses mot pour mot.
- `sources/BRIEF_CARTE_CREATEUR.md`, `images/carte_orrevane.png`, `images/carte_lieux.png`.
Aucun dépôt distant n'est relié à ce dossier : impossible de les récupérer par git.

## 2. Vérifié
| Point | Résultat |
|---|---|
| Taille du terrain | `Terrain.MaxExtents` = ±32 000 **cases**, une case fait 4 studs : ±128 000 studs. Le plan a raison, un seul lieu suffit |
| Carte dessinée | mêmes dix régions que `docs/carte/plan_regions.json`, à l'échelle double, comme l'indique le plan. Hauteurs et biomes présents dans `simulations/carte/sortie` |
| Sol aux bords du monde | testé dans Studio (Edit) : terrain et rayons exacts à ±30 000, et jusqu'à 120 000 studs ; erreur de position 0,00005 stud à 30 000. Pas encore marché en jeu |
| Modèles déjà en ligne | se chargent dans la place de travail locale (`InsertService:LoadAsset`) |
| 104 espèces retenues | toutes dans notre catalogue ; **24 déjà refaites, 80 restent** (au lieu de 238) |
| 38 grandes créatures | toutes dans le jeu, avec modèle, niveau et butin |
| 15 classes | toutes dans `ClassData` |
| Performances actuelles | place locale, PC, qualité haute : 670 000 à 1 220 000 triangles, 460 à 840 appels de dessin, 43 à 58 ms par image. **Déjà à la limite du budget téléphone du plan** (1 000 000 et 1 000). C'est le premier risque |

## 3. Blocages du plan (§24.1) : état réel de notre code
| N° | Plan | Chez nous |
|---|---|---|
| 1 | reach, deliver, espèce tuée | **réparé** (QuestService, WorldService, GameEventMap) |
| 2 | talk à l'ouverture d'un dialogue | réparé et testé hors jeu, à confirmer en jeu |
| 3 | effets et conditions des dialogues | **à faire** |
| 4 | StoryChapters sans service | **à faire** (`StoryService`, avec choix) |
| 5 | mort sans prix | **à faire** (nouvelles règles 33 % / 10 % / 20 %) |
| 6 | dégâts entre joueurs | **à faire**, zones d'abord |
| 7 | donjons, boss de monde | **à faire** |
| 8 | objet équipé mis en vente | à reproduire par un test, puis corriger |
| 9 | délai et partage des boss | partiel (90 s pour les rares) ; partage à faire |
| 10 | esquive et armure | l'esquive protège 0,3 s et l'armure réduit les dégâts dans le code ; à vérifier pour les attaques de base des monstres |

## 4. Le tri
### On garde tel quel
Lumière, ciel, eau, cycle jour et nuit · 80 arbres recolorables · monstres refaits et leurs animations (serpents compris) · 38 grandes créatures · mobilier de village (48), forges, ateliers, étals, gisements, navire · faune · équipement, 324 armes, 63 classes (48 en réserve) · 2 294 matériaux, icônes et modèles · trois bâtiments géants · sauvegardes, anti-triche, `GameEvents`, suite de tests · outils (miroir Rojo, contrôle des faces, file des monstres).

### On garde et on déplace
| Travail fait | Nouvel usage |
|---|---|
| Immeubles de ville (5 lots) et bâtiments publics | Auréval |
| Maisons de village, moulin, fermes, manoirs | Val d'Aube, Brèchemoulin, puis hameaux des routes |
| Chalets, ermitages | Couronne Blanche, Marches Sylvestres |
| Guilde des Enclumes | Quartier des Enclumes, Auréval |
| Outil de plan de ville (`VillePlan`, 0 défaut) | les 14 villes, avec rues qui suivent la pente |
| Menu des quêtes, marqueur, suivi | journal du plan ; le marqueur laisse place à une zone entourée après la première heure |

### On modifie
Régions (table `RegionMap`) · relief lu depuis la carte · interface ivoire et or, menu par la marque · mort, PvP par zone · forge en cinq gestes · butin moitié artisans, moitié monstres · profil version 11 · histoire (8 chapitres nouveaux) · progression accélérée jusqu'au niveau 20 · quêtes rares (3 au maximum pour 50 actifs).

### On met en réserve, sans rien supprimer
193 espèces hors liste (dont 36 déjà refaites, utiles en variantes ou en événements) · 48 classes · les huit anciens chapitres · les 13 quêtes locales, l'ouverture avec Gélatin (le slime reste la première créature combattue) · maison personnelle (son code sert à l'étage de guilde) · Arbre-Monde, Épée du Titan · la place locale de 3 072 studs (version 249, archivée comme référence).

### On arrête
La grande ville de 256 bâtiments prévue à Brèchemoulin, qui devient un village · les plans d'Anse et de Mareval aux anciennes positions · les monstres hors des 104.

## 5. Ordre du travail
1. **Phase 0, préparer** : place Orrevane vidée (version 252) ; matériaux fusionnés à la main ; relief de la vraie carte écrit autour d'un point ; marche aux quatre bords ; un secteur de la Tour posé ; mesures sur le téléphone du créateur.
2. **Phase 1, fondations** : table des régions, profil 11, état du monde partagé, palette ivoire et or, menu par la marque, clés de texte dans les deux langues, `tests/Liens.spec.lua`.
3. **Phase 2, zones d'essai**, en commençant par le grand village du Val d'Aube fait à la main.
4. **Phase 3, les deux premières heures** (§23 du plan), à la perfection.
5. Ensuite, le §25 du plan, phase par phase, avec l'accord du créateur entre chaque.

En parallèle, à petit rythme : les 80 monstres restants, dans l'ordre des chapitres (Val d'Aube : les 8 sont faits ; Marches Sylvestres ensuite).

## 6. Place de travail
**L'expérience Orrevane actuelle** (placeId 137621574860810), décision du créateur du 23 décembre : sa version **252 est entièrement vide** (aucun script, modèle, terrain ni réglage), pour repartir de zéro. Enregistrée, pas publiée.
- **Tout l'ancien jeu est dans la version 251** (historique des versions). Ne jamais la perdre de vue : modèles réglés dans Studio (`MonsterVisuals` avec pivots réparés, `ModelesArbres`, `ModelesVilles`, `CarteVisuals`, `World`).
- On ne remet dans la place que ce dont la refonte a besoin, étape par étape, depuis les scripts d'installation et les numéros d'assets (`art/export/monstres_v2/model_ids.json`, `docs/boucle_agents.md`). À rejouer après réinstallation des monstres : `tools/studio/reparer_pivots.luau`, `tools/studio/ancrer_murene.luau`.
- Rojo reste arrêté tant que le tri du code n'est pas fait : le connecter remettrait tout l'ancien code.
- `place/orrevane_refonte.rbxl` (fichier local) ne sert plus.

## 7. Garde-fous
- Rien n'est publié sans accord, rien n'est supprimé. L'ancien jeu reste dans la version 251.
- Secret d'auteur (§3 du plan) : aucun nom d'instance, identifiant, son ou texte envoyé au client ne révèle la voix, Ysaline ou Séverin avant l'heure.
- Sept agents au plus à la fois ; un domaine par agent.
- Lumière : `LUMIERE.md`, valable pour tout le jeu.
