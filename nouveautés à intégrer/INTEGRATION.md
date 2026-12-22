# Intégrer les nouveautés au jeu : guide pour la session Claude Code

Tu es la session qui a accès au dépôt et à Roblox Studio. Suis les étapes **dans l'ordre** et coche-les. Ce guide couvre tout ce qui a été produit : 2 294 matériaux et leur code, trois bâtiments géants, leurs textures, les outils et la méthode de production.

## Avant tout : ce qui est sûr, ce qui ne l'est pas
- **Rien n'a encore été ouvert dans Roblox Studio.** Les données et les poses ont été contrôlées par calcul et par les tests du dépôt. Avance donc par petits essais.
- **Aucune animation de personnage ou de monstre n'a été produite.** Seul mouvement livré : un script d'ascenseurs pour la tour, désactivé et jamais lancé.
- L'avancement des textures et des détails de chaque bâtiment est dans `ETAT.md`, à côté de ce guide.

## Règles
1. Travaille dans une **copie de la place** et sur une branche git à part. Demande au créateur avant toute fusion vers la branche principale et avant toute publication.
2. **Clé Roblox** : le créateur définit lui-même `ROBLOX_API_KEY` et `ROBLOX_CREATOR_ID` dans son terminal. Ne la demande pas dans le chat, ne l'écris dans aucun fichier.
3. Ne renomme aucune pièce importée et ne fusionne aucun mesh : les scripts retrouvent tout par nom.
4. Fais une capture après chaque étape visible et montre-la au créateur. Dis ce que tu n'as pas pu vérifier.
5. Lis `docs/regles_de_travail.md` et tiens `docs/journal.md` à jour.

## Étape 0 : récupérer les fichiers
Deux possibilités, au choix :
- **Par les zips** : extrais chaque zip intérieur **à la racine du dépôt**, en acceptant la fusion des dossiers. Les chemins sont déjà les bons. Commence par `01_code_et_donnees.zip`.
- **Par git** : branche `claude/gifted-faraday-yd9n2b`. Elle contient le code, les matériaux, les sources, les kits et les textures des bâtiments. Seuls les fichiers de secours et les aperçus sont uniquement dans les zips.

**Attention** : le zip du code contient des fichiers de jeu complets, dans leur version de cette branche. Si le dépôt a changé depuis le commit `6f753dc`, ne les écrase pas : fusionne la branche avec git et règle les conflits un par un.

| Zip | Contenu | Utile dans Studio |
|---|---|---|
| `01_code_et_donnees` | `src/`, `tests/`, `tools/`, `docs/` : tout le code ajouté ou modifié | oui, par Rojo |
| `02_materiaux_icones_*` | 144 planches d'icônes et `index.json` | oui, à envoyer sur Roblox |
| `03_materiaux_modeles_*` | 55 paquets de modèles 3D | selon la décision de l'étape 4 |
| `04_batiments_textures_*` | textures des bâtiments (couleur, relief, rugosité, métal) | oui, à envoyer |
| `05_bibliotheque_kits_*`, `06_tour_guilde_kits_*`, `07_cathedrale_kits_*` | pièces et plan d'assemblage | **oui, l'essentiel** |
| `..._secours_*` | bâtiment déjà monté par secteurs et fichier Blender | non, secours et retouches |
| `08_sources_blender` | scripts qui fabriquent tout | non |
| `09_apercus_*` | rendus | pour comparer |
| `10_skill` | `.claude/skills/batiments-modeles-3d` | non, sert à produire la suite |

- [ ] Fichiers en place, `git status` relu, copie de la place enregistrée.

## Étape 1 : le code des matériaux
Rojo synchronise `src/`. Rien d'autre à faire pour les données, le butin, les recettes, les boutiques et les fiches.

Contrôle hors Studio (outils de `rokit.toml`), un nom de test à la fois :
```sh
lune run tools/lune/run_tests <NomDuTest>
python3 tools/gen/verifier_contenu.py
```
À la livraison : 5 677 tests réussis, 0 échec. Contrôle en jeu :
- [ ] un monstre ordinaire et un boss lâchent les objets de leur espèce ;
- [ ] les anciens objets des joueurs existent toujours (essaie avec une sauvegarde de test) ;
- [ ] la fiche d'un matériau affiche rareté, stats, usages et provenance ;
- [ ] une recette apparaît à l'atelier quand on possède son ingrédient ;
- [ ] inventaire et marché restent fluides avec beaucoup d'objets.

## Étape 2 : les icônes des matériaux
```sh
python3 tools/assets/upload.py materiaux
python3 art/blender/materiaux/assembler_planches.py --lua "nouveautés à intégrer/materiaux/icones" "nouveautés à intégrer/materiaux/icones/asset_ids.json"
```
La seconde commande écrit `src/shared/data/MaterialIcons.lua`. L'envoi reprend où il s'est arrêté si tu le relances.

**Piège** : l'outil envoie des *Decal*. Contrôle **une** planche dans un `ImageLabel`. Si elle reste vide, remplace chaque numéro par celui de l'image réelle :
```lua
print(game:GetService("InsertService"):LoadAsset(NUMERO):FindFirstChildWhichIsA("Decal", true).Texture)
```
- [ ] Une planche contrôlée, puis `MaterialIcons.lua` rempli, icônes nettes et sans décalage dans l'inventaire.

Tant que ce fichier est vide, l'interface garde ses pictogrammes : rien ne casse.

## Étape 3 : les textures des bâtiments (avant de poser quoi que ce soit)
```sh
python3 tools/assets/upload.py batiments
python3 tools/batiments/gen_outils_textures.py "nouveautés à intégrer/batiments/textures/asset_ids.json" textures_batiments.rbxmx
```
1. Le même piège *Decal* existe ici : si une matière reste unie ou grise, convertis les numéros comme à l'étape 2.
2. Insère `textures_batiments.rbxmx` dans `ServerStorage` (*Insert from File…*), puis dans la barre de commande :
   ```lua
   require(game.ServerStorage.TexturesBatiments.Installer).installer()
   ```
3. Ouvre le *Material Manager* : chacune des 41 matières `RF_...` doit avoir ses quatre cartes.
- [ ] Toutes les matières `RF_...` présentes, un cube d'essai de 20 studs montre une texture nette, à la bonne taille.

Aucun dépliage UV n'est nécessaire : Roblox projette la texture, et la couleur de la pièce la teinte. Sans cette étape les bâtiments se posent quand même, avec les matières simples.

## Étape 4 : les modèles 3D des matériaux
**Demande d'abord au créateur où il veut les voir** : aucun script du jeu ne les affiche encore. Possibilités : butin posé au sol, étals de marché, vue 3D dans la fiche. Si la réponse est « nulle part pour l'instant », passe à l'étape 5.

1. Importe les `.glb` sans fusion ni renommage.
2. Insère `materiaux/outils_materiaux.rbxmx` dans `ServerStorage`, puis :
   ```lua
   require(game.ServerStorage.OutilsMateriaux.Ranger).ranger()
   ```
3. Résultat : `ServerStorage.ModelesMateriaux`, un modèle par matériau. La commande annonce les manquants et peut être relancée.
4. Ne mets **jamais** les 2 294 modèles dans `ReplicatedStorage` : chaque joueur les chargerait. Clone depuis le serveur ceux qui servent, et retire-les ensuite.
- [ ] Un modèle de verre, un de gelée, un de métal et un lumineux contrôlés.

## Étape 5 : choisir l'emplacement des bâtiments
**À décider avec le créateur avant de poser.** Emprises en studs :

| Bâtiment | Largeur × profondeur | Particularité |
|---|---|---|
| Grande Bibliothèque d'Auréval (`bibliotheque`) | environ 2 520 × 2 680 | son nom évoque la capitale |
| Tour de la Guilde des Lames d'Azur (`tour_guilde`) | 1 120 × 1 500, haute de 1 764 | île ronde et pont, au bord de l'eau |
| Cathédrale de la Braise Première (`cathedrale`) | 2 240 × 2 240, plus 130 de parvis | crypte et prison **sous le sol** |

Dimensions exactes : `docs/batiments/<nom>.md`.

### Les pièges de ce jeu
1. **Échelle.** Les données de la carte comptent 1 stud = 1 m, les bâtiments 1 stud = 0,28 m. Raisonne toujours **en studs**. La capitale a un rayon de 900 studs : la bibliothèque est plus large que la ville entière et ne tient pas dedans.
2. **Le terrain se régénère en jeu.** `TerrainService` réécrit le sol autour des joueurs, sauf la zone de départ enregistrée (3 072 × 3 072 studs autour de x = 0, z = 57 800). Ailleurs, aplanir ou creuser dans Studio ne sert à rien : **le sol reviendra dans les salles et la prison**.
3. **Le décor se génère aussi** : villes, lieux à explorer, coffres, arbres, monstres et récolte apparaissent par calcul et peuvent tomber dans un bâtiment.
4. **Hauteur** : le téléporteur de carte cherche le sol depuis le ciel ; il déposerait le joueur sur le toit.

### Deux solutions
- **A. Un lieu séparé par bâtiment (conseillé pour commencer).** Une place dédiée dans la même expérience, sol plat, accès par portail et `TeleportService`. Avantages : aucun conflit avec le terrain, mémoire et performances isolées, essai sans risque. À prévoir : le même code serveur et l'arrivée au bon endroit. La sauvegarde du joueur doit être libérée avant le départ : vérifie le verrou de session de `src/server/persistence`.
- **B. Dans le continent.** Plus immersif, plus de travail. Il faut alors, avant la pose :
  1. créer une donnée unique, par exemple `src/shared/data/LieuxGeants.lua` : `{ id, nom, x, z, y, rayon, profondeur }` ;
  2. dans `shared/logic/Relief.lua`, aplanir à `y` dans ce rayon, avec un raccord doux (le plateau et les villes le font déjà) ;
  3. dans `TerrainService.writeChunk`, vider le volume des sous-sols **après** l'écriture, comme `carveCaves` ;
  4. exclure ce rayon dans `MonsterService.isSafe`, `WorldService` (récolte et décor), `PoiPlan`, `ChestPlan`, `CavePlan` et les routes ;
  5. ajouter un test par exclusion, puis lancer toute la suite.

- [ ] Solution et coordonnées validées par le créateur.

## Étape 6 : poser les bâtiments, un par un
Commence par la **tour** : c'est la plus légère. Détails et dépannage : `docs/batiments/RECONSTRUCTION.md`. Les fichiers sont ici dans `nouveautés à intégrer/batiments/<nom>/`.

1. Importe **tous** les `kit_*.glb` du bâtiment, sans fusion, et range-les dans `ServerStorage`. Garde les petits cubes `REPERE_...` : ils donnent l'échelle et l'orientation.
2. Insère `plan_<nom>.rbxmx` dans `ServerStorage`.
3. Un seul secteur d'abord :
   ```lua
   require(game.ServerStorage.Plan_tour_guilde.Assembleur).construire({ position = Vector3.new(0, 0, 0), secteurs = { "A1" } })
   ```
   Dans la solution B, remplace `position` par le centre choisi, à la hauteur du sol. La façade regarde vers +Z ; `rotation = 90` la tourne.
4. Contrôle : pièces jointives, textures à la bonne échelle, sol solide, murs qui arrêtent, escalier praticable.
5. Pose le reste avec la même commande sans `secteurs`. Garde **les mêmes** `position` et `rotation`.
6. Cathédrale posée sur du terrain : ajoute `creuser = true`. Enregistre avant, c'est irréversible. En solution B cela ne suffit pas (voir le piège 2).
7. Enregistre, puis retire de `ServerStorage` les kits et le plan. Recommence avec le bâtiment suivant.

- [ ] Tour : entrée, atrium, les 13 étages, bouts d'ailes.
- [ ] Bibliothèque : nef, galeries, cloîtres, cours, archives, toits.
- [ ] Cathédrale : nef, chapelles, clochers, cloître, crypte, chaque cellule de la prison.

**Ascenseurs de la tour** : glisse le script `Ascenseurs` du dossier `Scripts` du plan dans `ServerScriptService`, coche `Enabled`, essaie. S'il échoue, corrige-le ou laisse-le désactivé : l'escalier dessert tous les niveaux.

## Étape 7 : lumière et performances
- `Workspace.StreamingEnabled = true`, `StreamingMinRadius = 256`, `StreamingTargetRadius = 1024`. Vérifie que ces valeurs conviennent aussi au continent.
- Réglages d'éclairage par bâtiment : fin de chaque fiche `docs/batiments/<nom>.md`. Applique-les **quand le joueur entre** et rétablis-les à la sortie, pour ne pas changer tout le jeu.
- Laisse `Shadows` désactivé sur les lumières ponctuelles.
- Un vitrail ne projette pas de couleurs au sol dans Roblox : ajoute quelques lumières colorées si le créateur veut cet effet.
- Mesure sur un **vrai téléphone** : images par seconde et mémoire, à l'entrée et au centre. La bibliothèque et la cathédrale approchent 32 000 pièces. Si c'est trop lourd : réduire le rayon de streaming, puis poser avec `lumieres = false`, puis alléger les pièces répétées dans les scripts Blender.
- [ ] Mesures notées dans `docs/journal.md`.

## Étape 8 : faire vivre les bâtiments
Les bâtiments sont livrés **vides de vie** : ni PNJ, ni quête, ni interaction. Propose un plan au créateur, puis branche-les sur les systèmes existants :
- **Zones** : nom affiché à l'entrée (`ZoneTitle`), musique et ambiance (`MusicData`), carte et minicarte, attribut `Indoors` à vrai sur le joueur (les montures le lisent déjà), zone sans monstres.
- **Tour** : comptoir et tableaux de primes (quêtes), taverne, forge, alchimie, banque, entraînement ; siège possible des guildes de joueurs (`Guild`).
- **Bibliothèque** : livres et notes à lire (`Books`, `LoreJournal`), bibliothécaires, archives secrètes.
- **Cathédrale** : clergé, cérémonies, quêtes de la prison, donjon de la crypte.
- Les coordonnées de chaque salle figurent dans les fiches. Conversion depuis Blender, sans rotation : X identique, hauteur = Z, profondeur = −Y, le tout ajouté à `position`.
- Les récompenses, les quêtes et les prix restent décidés par le serveur.

## Étape 9 : contrôle final
- [ ] Toute la suite de tests passe ; `selene` et `stylua --check` sont propres.
- [ ] Partie à deux joueurs : butin, inventaire, entrée et sortie de chaque bâtiment, mort et réapparition.
- [ ] Aucune erreur dans *Output*, côté client et serveur.
- [ ] Captures comparées aux aperçus de `09_apercus_*`.
- [ ] `docs/journal.md` à jour, liste des défauts restants donnée au créateur.
- [ ] Publication seulement après son accord.

## Questions à poser au créateur
1. Lieux séparés ou bâtiments dans le continent, et à quels endroits ?
2. Où les modèles 3D des matériaux doivent-ils apparaître ?
3. Les monstres de camp doivent-ils aussi donner des matériaux ? Ce n'est pas le cas aujourd'hui.
4. Quel bâtiment faire vivre en premier ?

## Produire la suite
Pour créer ou modifier un bâtiment, un meuble ou une série d'objets, utilise le skill `batiments-modeles-3d`. Un bâtiment se retouche dans `art/blender/batiments/<nom>.py`, jamais pièce par pièce dans Studio : une nouvelle pose effacerait les retouches.
