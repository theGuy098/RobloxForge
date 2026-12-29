# Tout le contexte

État vérifié le 28 décembre 2026 au commit `1f9634e` de `phase-0/setup`. La branche d'Atelier est au commit `22be954`.

## 1. L'objectif final

**Orrevane** : un MMO RPG médiéval-fantastique sur Roblox, en français et en anglais, joué surtout sur **téléphone en paysage**, pour 13 ans et plus, sans sang ni horreur.

La promesse (plan directeur §1.1) : *« Tu vis dans un anime, et tout ce qui compte y a été fait de la main de quelqu'un. »* Trois piliers :
1. **Vivre de ses mains** : armes, armures et potions viennent des joueurs, et l'artisan reste nommé sur l'objet.
2. **Vivre dans un anime** : un grand monde lumineux, des combats qui claquent, une histoire forte.
3. **Des secrets rien qu'à toi** : des quêtes et des classes que presque personne ne trouvera.

Le centre de tout est **la marque d'or** : elle ouvre le menu, réagit aux secrets, montre la progression.

**Terminé veut dire** : le premier continent se joue du début à la fin. Dix régions, 14 villes, 18 routes, un prologue et 8 chapitres (environ 237 heures jusqu'au niveau 200), un donjon par région, 104 espèces de monstres, 15 classes au lancement, une économie tenue par les joueurs, des guildes. Fluide sur un téléphone modeste. Puis une sortie publique, **décidée par le créateur seul**. D'autres continents viendront après : on n'y touche pas.

**La première cible** est bien plus petite : les deux premières heures, au Val d'Aube, parfaites (plan directeur §23). Et avant elles, dix minutes parfaites (`08_PLAN.md`).

## 2. Comment on en est arrivé là

| Dates (2026) | Ce qui s'est passé |
|---|---|
| 9 et 10 décembre | Fondations : documents de design, simulations d'économie en Python, sauvegarde, progression, 63 classes, équipement, forge, artisanat. Premier essai réel dans Studio. Un continent généré par le code, 762 habitants, premiers modèles Blender |
| 11 au 15 | Refonte du combat, des animations et des effets. Première refonte de la carte |
| 16 au 19 | Dépôt GitHub. Des vagues de sous-agents écrivent des dizaines de systèmes : donjons, guildes, échanges, montures, maison, succès. **Presque tous restent éteints par un drapeau** |
| 20 au 22 | Grands monstres dans Blender, 2 294 matériaux en 3D, trois bâtiments géants (Tour, Bibliothèque, cathédrale) |
| **23** | **Le tournant.** Le créateur répond à 116 questions. Il en sort `PLAN_DIRECTEUR.md` : nouvelle histoire, nouvelle carte, nouvelle interface ivoire et or. La place est vidée ; l'ancien jeu reste dans la version 251. Le travail est partagé entre Studio (jeu) et Atelier (3D) |
| 23 au 26 | Terrain réel du Val d'Aube, eau, lumière, végétation, contrôle automatique de l'interface. En parallèle, code des deux premières heures : histoire, forge en cinq gestes, cuisine, pêche, monstres, donjon |
| 27 | Le créateur demande **la carte d'abord**. Village du Val d'Aube, premières versions de Mareval |
| 28 | Port-de-Mareval refait et en ligne (onzième version privée). Atelier livre presque toute la 3D, puis se met en pause. L'ancienne session Studio s'arrête. Le créateur demande que **tout le jeu** avance |

Conséquence : il existe **beaucoup de code jamais vu en jeu**, et trois couches qui se recouvrent (ancien monde généré, ancienne histoire, refonte). Le danger principal est de croire fini ce qui est seulement écrit, ou de réécrire ce qui existe.

## 3. Comment c'est fait

| Domaine | Méthode |
|---|---|
| Code | Luau strict. Règles pures dans `src/shared/logic`, contenu dans `src/shared/data`, décisions dans `src/server`, affichage dans `src/client` |
| Tests | Lune, hors de Roblox : `lune run tools/lune/run_tests <Nom>`. Environ 6 480 passent |
| Chiffres | `simulations/params.json` et des simulations Python ; un test impose l'accord avec le code |
| Démarrage | `ServerConfig.lua` : un **profil** allume des drapeaux et une liste de services. `init.server.lua` et `init.client.lua` ne lancent rien d'autre |
| 3D | Scripts Python dans Blender, export GLB dans `art/export`, avec versions lointaines et collisions |
| Passage dans Roblox | `lots_village.py` prépare, envoi privé sur le compte du créateur, puis scripts de pose dans Studio |
| Terrain | relief calculé (`simulations/carte`, `src/shared/data/carte`), écrit par morceaux autour des joueurs |
| Code vers la place | `envoyer_code.py <profil>` fait un seul fichier. **Pas de Rojo** |
| Coordination | messages dans `docs/messages`, un territoire de fichiers par agent (`docs/refonte/TERRITOIRES.md`) |

## 4. Ce qui tourne vraiment

897 fichiers Luau dans `src`. D'après l'outil du dépôt :

| État | Fichiers | Ce que cela veut dire |
|---|---|---|
| **En ligne** (profil `balade`) | 224 | se promener : lumière, eau, carte, voyage, terrain, menu de la marque réduit |
| **Préparé** (profil `val_daube`) | 336 de plus | quêtes, combat, forge, dialogues, histoire. Jamais envoyé dans la place |
| Ancien jeu seulement | 61 | interdit dans la place Orrevane |
| **Chargé par aucun profil** | 276 | écrit, souvent testé, mais **endormi** |

### Le constat le plus important
Même dans le profil `val_daube`, **aucun monstre n'apparaît** : le service qui les pose, `ReperesMonstresService`, n'est lancé par personne. Même chose pour :

| Écrit, mais lancé par personne | Rôle |
|---|---|
| `ReperesMonstresService` | les monstres du Val d'Aube, leurs repaires et leurs traces |
| `NpcValDAubeService` | les 43 habitants du village |
| `ForgeGestesService`, `ForgeController` | la forge en cinq gestes |
| `HitFeelController`, `GoldWindow` | la sensation des coups, les messages de la marque |
| `GatherRegionService`, `PecheService`, `RecolteController` | récolte et pêche |
| `RepasService`, `CuisineController`, `CuisinePage` | cuisine et repas partagé |
| `OuvertureService`, `OuvertureEcran`, `CielFenduController` | les quatre minutes d'ouverture |
| `VegetationContinent`, `ArbresLodController`, `VilleLodController` | végétation du continent, versions lointaines |
| `TradeService`, `TradeController`, `RiftService` | échanges, Fêlure ouverte |

Vérifié en cherchant chaque nom dans tout `src`. **Aucun de leurs drapeaux n'est déclaré dans `ServerConfig`**, sauf `trade` et `rifts`. Et `src/shared/data/remotes/Ouverture.lua` n'est déclaré nulle part : c'est l'un des dix tests rouges. Réveiller ces systèmes rapportera plus que d'en écrire de nouveaux.

## 5. La place Roblox (selon le journal, à vérifier)
- Place `137621574860810`, univers `10783870364`, créateur `3490173567` (identifiant public). Expérience **privée**.
- `Workspace.Carte.ValDAube` : 27 bâtiments, Colosse, 3 038 arbres, rivière, sols, ponts. `Workspace.Carte.Cote` : Port-de-Mareval v2, 400 poses.
- Code du profil `balade` : 224 modules, 3 588 194 octets. L'ancien code est dans `ServerStorage._Code_avant`.
- Outils : `ServerStorage._Outils_carte` (`Fabrique`, `Poseur`, `Verif`, `Monde`).
- À garder dans `ServerStorage` : `_Test_pose`, `Sauvegarde_Sols`, `_Anciens_arbres`, `ArbresPetitesFeuilles`, `ModelesVillage`, `ArbresDeplaces`, `_Code_avant`.
- **La place est la seule source** du terrain, de `Workspace.Carte` et des bibliothèques de modèles : ils ne sont pas dans GitHub. L'ancien jeu est dans la version 251 : ne jamais l'effacer.

## 6. Qui fait quoi
| Session | Où | Rôle | Branche |
|---|---|---|---|
| **Studio (toi)** | PC du créateur | tout le jeu, plus de petits assets rapides | `phase-0/setup` et `studio`, gardées identiques |
| **Atelier** | nuage | les modèles 3D : monstres, bâtiments, armes, décors | `claude/gifted-faraday-yd9n2b`, 11 commits à fusionner |

Atelier est **en pause** depuis le 28 décembre. Ne l'attends pas.

## 7. Tests déjà rouges
Dix échecs connus, qui ne viennent pas de toi : HistoireRecit (2), InterfaceMobile (3), DialogueEffets, WiringStatic, RemotesCroises, AmbientParticles, NpcLocal (1 chacun). Dans le clone allégé, trois de plus parce que leurs fichiers 3D n'y sont pas : ArmorModelLoader, BudgetCreatures, VfxTexture.

## 8. Quel document croire
En cas de contradiction, dans cet ordre :
1. ce que le créateur dit dans le chat, puis `GUIDE_INTERFACES_ET_JEU.md` pour ses demandes du 28 décembre ;
2. `docs/refonte/QUESTIONS_REPONSES.md` (ses mots exacts) ;
3. `docs/refonte/PLAN_DIRECTEUR.md` et `REFONTE_CARTE.md` ;
4. `docs/refonte/FEUILLE_DE_ROUTE.md` (états arrêtés vers le 24 décembre), puis `docs/boucle_agents.md` (journal, la fin est la plus récente) ;
5. le reste de `docs/`, souvent antérieur au 23 décembre.

Dépassés : `docs/REPRISE_SESSION_LOCALE.md`, `docs/prochaine_session.md`, `docs/feuille_de_route.md`, `docs/PLAN_AUTONOME.md`, `docs/sync_studio.md`, `docs/histoire_principale.md`, le début de `boucle_agents.md`. `docs/refonte/TRI_CODE.md` annonce 506 modules pour `val_daube` : l'outil en compte 539 aujourd'hui. `docs/plan_directeur/` est une copie de `docs/refonte/`.

**Quand un document et le code se contredisent, le code dit ce qui est, le document dit ce qui est voulu.** Note l'écart.
