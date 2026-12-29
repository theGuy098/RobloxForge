# Interfaces, systèmes de jeu et sensations : guide pour la session Studio

28 décembre 2026. À lire après `01_CONTEXTE.md` et `02_REGLES.md`.
Référence du créateur : vidéo « Ascendia Online, Official Beginner Guide » (11 min 57). Analysée en entier : 717 images (une par seconde), zooms sur chaque menu, son transcrit. Les temps entre crochets renvoient à la vidéo.

**Comment lire ce guide**
- « **Vu** » : constaté dans la vidéo. « **Demandé** » : dit par le créateur. « **Proposé** » : mon idée, à essayer puis à lui montrer.
- On reprend des **principes**, jamais les noms, images, personnages ou textes du jeu de référence (il emploie des noms d'animes connus). Orrevane garde son monde, sa palette et sa marque.
- Rien de ce qui est proposé ici n'a été essayé dans Roblox Studio. Deux calculs ont été testés hors Studio (annexes A et B).

## 1. L'essentiel en une page

| # | Quoi | D'où | Effet pour le joueur |
|---|---|---|---|
| 1 | **Barres vivantes** : vie et énergie en arcs dans le monde, à côté de chaque personnage et monstre | demandé | on lit un combat sans quitter l'ennemi des yeux |
| 2 | **La marque sur l'avant-bras**, menu ouvert à la première personne | demandé | le menu fait partie du personnage |
| 3 | **La carte sortie du sac** | demandé | ouvrir une page devient un geste |
| 4 | **Stats automatiques par niveau**, plus aucune répartition | demandé | monter de niveau est simple et toujours utile |
| 5 | **Arbre de compétences infini**, le même pour tous | demandé | un choix à chaque niveau, un but à long terme |
| 6 | **Un seul modèle de page** : liste à gauche, fiche à droite, un bouton qui dit pourquoi il est bloqué | vu | tout s'apprend une seule fois |
| 7 | **Retours de combat** : butin, expérience, impact, nom des lieux | vu | chaque action répond |

**Ordre conseillé** : 1, 7, 2, 3, 4, 5, 6. Les barres d'abord : c'est ce que le créateur préfère, c'est petit, et cela se voit tout de suite. Détail au §10.

## 2. Les barres vivantes

### 2.1 Vu
- Deux **rubans courbes** flottent à côté du personnage, à hauteur d'épaule : vert épais au-dessus (vie), bleu plus fin et plus court en dessous (énergie), avec un petit nombre au bout [11:21, 11:44].
- Ils restent **du côté gauche de l'écran**, que le personnage soit vu de dos [9:12] ou de face [11:21, 11:44]. Ils suivent donc la caméra, pas l'orientation du corps.
- C'est de la **vraie 3D** : le bout proche est plus gros, et un arbre placé devant cache la barre [9:14].
- Les autres joueurs ont les deux barres [9:01, 11:20]. Les monstres n'ont que la vie [9:02, 9:14, 11:53].
- **Aucun combat de boss dans cette vidéo.** Les barres multiples des boss viennent de la description du créateur : la règle ci-dessous est à lui faire valider.
- La référence garde aussi des barres plates en bas à gauche. Le créateur, lui, veut que la vie **ne soit pas** sur l'écran.

### 2.2 À construire
**Forme** : un arc d'environ 60° autour du personnage, à gauche, qui commence près de l'épaule et s'éloigne vers la caméra. Vie : 0,45 stud d'épaisseur. Énergie : 0,2, sous la vie. Pour un monstre, multiplier par `largeur du modèle / 4`, entre 0,8 et 6.

**Identité Orrevane** (pour ne pas copier) : contour ivoire fin, fond sombre translucide qui montre la part perdue, et la **fêlure**, motif du jeu : sous 30 % de vie, une fissure claire court dans le ruban.

| État | Couleur | Autre signe, pour les daltoniens |
|---|---|---|
| Vie, au-dessus de 60 % | vert | ruban lisse |
| 30 à 60 % | ambre cuivré | un cran au milieu |
| Sous 30 % | rouge | fêlure et battement lent |
| Énergie | bleu | toujours plus fine, en dessous |
| Bouclier | ivoire, posé par-dessus la vie | bord dentelé |

L'or vivant reste réservé au sceau et aux légendaires : ne pas l'employer ici.

**Mouvement**
- Dégâts : la vie tombe en 0,08 s ; une trace claire reste, puis se vide en 0,45 s. On voit ce que le coup a pris.
- Soin : montée douce en 0,3 s. Coup reçu : l'arc tremble de 0,08 stud pendant 0,12 s. Mort : l'arc se brise en 5 éclats au plus.
- Mouvements réduits : ni tremblement, ni battement.

**Quand les montrer** (proposé, à régler avec lui)
| Cible | Visible si |
|---|---|
| Soi | toujours en combat ou sous 100 % ; sinon fondu après 4 s. Réglage « toujours visible » |
| Monstre | blessé, visé ou à moins de 35 studs ; disparaît à 60 |
| Boss | dès le début du combat, jusqu'à 150 studs |
| Allié du groupe | blessé ; autre joueur : seulement en combat |

### 2.3 Les boss : plusieurs barres
La vie totale **ne change pas**, elle est coupée en arcs superposés. Chaque arc vidé **se brise**, le boss change de phase, le suivant prend sa place.

| Rang | Arcs | Repère |
|---|---|---|
| Commun | 1 | |
| Élite, rare | 2 | |
| Boss de zone ou de donjon | 3 | exactement les phases existantes : 100, 66, 33 % (`BossPhaseData`) |
| Boss de région | 4 | |
| Boss de monde | 6 | |

- Arc en cours : épais, à côté du boss. Arcs restants : fins, empilés au-dessus. On compte la puissance d'un coup d'œil, avant même d'attaquer.
- Pour 4 et 6 arcs, il faut autant de phases dans les données. Le nombre d'arcs se **lit** dans les phases : jamais deux réglages séparés.
- Garder un nom et un petit rappel en haut de l'écran quand le boss sort du champ : sur téléphone, il est souvent hors cadre. `BossBar.lua` sert à cela, en plus discret.
- Un boss géant garde ses arcs à **hauteur du joueur**, sinon ils sortent de l'écran.

### 2.4 Technique proposée
Un `Beam` courbe par ruban (déjà utilisé dans `CielFenduController`, `LightShaftsController`, `FxKit`) : vraie profondeur, caché par le décor, un seul objet au lieu de 20 petites pièces.
- Côté client seulement. Une ancre invisible par cible, replacée à chaque image : position du personnage + décalage vers la **gauche de la caméra**, ramenée à l'horizontale.
- Remplissage : ne pas étirer le ruban, **couper sa courbe**. La formule est en annexe B, testée : aucun écart avec l'arc complet.
- À vérifier d'abord dans Studio, sur un seul mannequin : orientation du ruban avec `FaceCamera = false`, netteté des bords, lisibilité sur ciel clair et de nuit, rendu au niveau graphique 1 à 3 du téléphone.
- Repli si le rendu est mauvais : `MeshPart` courbe découpé en 12 segments, éteints un par un.
- Budget : 12 cibles affichées au plus, les plus proches d'abord ; au-delà, un simple point de couleur. Mise à jour toutes les images à moins de 40 studs, 10 fois par seconde plus loin.

**Fichiers** : `src/shared/logic/BarresVivantes.lua` (pur : arcs, coupe, visibilité, choix des 12 cibles), `src/client/controllers/BarresVivantesController.lua`, `tests/BarresVivantes.spec.lua`, drapeau `barresVivantes`.

**Pièges du code actuel**
- `Health`, `MaxHealth` et `Boss` sont écrits par `WorldService`, donc l'**ancien monde**. Le profil `balade` ne fait apparaître aucun monstre : essayer d'abord sur un mannequin avec ces trois attributs.
- `EnergyRatio` n'existe que chez le joueur lui-même (`SkillBar`). Pour voir l'énergie des autres, le serveur doit la publier, 5 fois par seconde au plus.
- `StatusBar.lua` garde niveau, argent et expérience ; ses jauges de vie et d'énergie s'éteignent quand le drapeau est allumé. Jamais les deux à la fois.
- `HudVisibility.lua` sait déjà quand montrer la vie : réutiliser ses durées.

**Fini quand** : on devine la vie d'un ennemi à 30 studs en moins d'une seconde, sur le téléphone du créateur ; 12 cibles ne coûtent pas plus d'une milliseconde par image ; capture de jour, de nuit, sur la neige et face au soleil.

## 3. La marque et les gestes

### 3.1 La marque passe sur l'avant-bras
**Demandé** : « c'est plus pratique si elle est sur son bras ». Aujourd'hui, l'histoire plante l'éclat **dans la paume** (plan directeur, ligne « 3:05 », `Prologue.lua`, `OuvertureData.lua`).
**Proposé, pour ne rien casser** : l'éclat entre toujours par la paume gauche, puis la fêlure d'or **remonte le long de l'avant-bras** et y dessine la marque. Le menu s'ouvre sur l'avant-bras ; les textes sur la paume restent vrais. Les six dessins prévus (niveaux 1, 20, 60, 100, 150, 200) gagnent vers le coude : la progression se voit sur le corps.

### 3.2 Ouvrir la marque (touche H)
Garder le menu en rond : le créateur le trouve « absolument génial ». On change ce qui se passe avant.

| Temps | Corps | Caméra | Écran |
|---|---|---|---|
| 0 à 0,15 s | l'avant-bras gauche se lève, paume vers soi | glisse vers les yeux | |
| 0,15 à 0,40 s | la tête s'incline vers le bras | **à la première personne**, l'avant-bras remplit la moitié basse | la marque s'allume, le monde s'assombrit de 25 % |
| 0,40 à 0,55 s | l'autre main touche la marque | avance légère vers la marque | la roue **sort de la marque**, entrée après entrée |
| Fermeture, 0,25 s | le bras retombe | retour exact à la caméra d'avant | |

Règles :
- **Rien ne bloque.** Un appui pendant l'animation est retenu et exécuté. La règle du projet est 0,9 s au plus.
- **Version courte** (0,2 s, sans première personne) : en combat, en mouvement rapide, à cheval, en mouvements réduits, et dès la troisième ouverture rapprochée. `GestureTimeline` gère déjà la version courte.
- Un coup reçu referme tout et rend la caméra dans la même image.
- Les autres joueurs voient le geste, pas la caméra.

**Technique** : le geste `menu` existe dans `GestureData.lua` (main gauche déjà levée) ; il faut l'orienter vers l'avant-bras et ajouter une piste caméra. Nouveau `src/client/controllers/CameraGeste.lua` avec un seul propriétaire de la caméra : il cède aux cinématiques, note `CameraType` et `CFrame` avant, les rend toujours, même en cas d'erreur ou de mort. En première personne, Roblox cache le corps : remettre les bras visibles (`LocalTransparencyModifier`), cacher tête, cheveux et chapeau pour ce joueur seulement. Essayer trois avatars : fin, large, avec grand chapeau.
Le module `InterfaceGestures` est écrit mais son drapeau est éteint dans `balade` : il n'a jamais été vu dans Studio. **Commencer par le regarder tel quel.**

### 3.3 La carte
**Demandé** : on voit le personnage sortir la carte de son sac. Le geste `map` existe (0,9 s) : il tire un rouleau d'un fourreau à la hanche. À changer : la main passe **dans le dos, au sac**, en tire le rouleau, le déroule à deux mains ; la caméra descend vers la carte tenue ; le parchemin **devient** la page à la même place et au même angle. Il faut un sac visible : s'il manque, le demander à Atelier.

### 3.4 Un geste par page
Même recette partout : objet réel, puis page à la place de l'objet.
| Page | Geste | Son |
|---|---|---|
| Inventaire | pose le sac, l'ouvre ; les objets rares luisent au fond | boucle, cuir |
| Compétences | le doigt suit une ligne de la marque ; elle s'étend et devient l'arbre | note claire qui monte |
| Journal | carnet, page cherchée du doigt | papier |
| Métiers | trousse à outils déroulée | métal, toile |
| Forge, marché | gestes déjà prévus au plan §20.4 | |
| Réglages | aucun, ouverture immédiate | |

## 4. Ranger les menus

### 4.1 Vu
- Une seule fenêtre centrale (environ 60 % de la largeur), monde **flou mais vivant** derrière. Huit onglets en haut, toujours dans le même ordre : Inventory, Skills, Mastery, Travel, Players, Store, Quests, Settings.
- **L'onglet du lieu** : un neuvième, « Forge », n'apparaît que près du forgeron [3:10], disparaît ailleurs [8:30], et devient « Merchant » au marché [9:23]. Très bonne idée.
- Partout la même page : **liste à gauche, fiche à droite, une seule action dorée**.
- Un bouton bloqué **dit pourquoi** : « No second copy » [3:20], « Unequip it first » [4:05], « Not found yet. On the western beach » [5:51].
- L'action importante demande un **appui maintenu** : « Hold to forge » [3:10].
- La fiche montre **avant et après** : « Damage 320.1 to 384.1 » [3:12].

### 4.2 Pour Orrevane
La roue de la marque remplace la rangée d'onglets : au pouce, c'est meilleur. Huit entrées au plus, places **fixes** pour créer un réflexe.

```
                 Carte
      Journal            Sac
   Compagnons   MARQUE   Compétences
      Réglages          Personnage
                 Métiers
```
- **Neuvième entrée, celle du lieu**, plus grande et animée : Forge, Marché, Coffre, Tableau des contrats. Elle n'existe que sur place : le stockage reste lié à la ville (plan §16.1).
- Une entrée pas encore débloquée ne s'affiche pas. Le menu grandit avec le joueur.
- **Fabrication** : « Métiers » montre recettes et progrès partout ; fabriquer demande l'atelier.
- Sous-pages : 5 au plus, en ruban. Jamais de troisième niveau.

`MarkMenu.addWheel` accepte déjà des entrées calculées et des roues imbriquées, `MenuEntries` les trie. Deux endroits remplissent la roue : `Hud.lua` (jeu complet) et `ExplorationController.lua` (balade).

### 4.3 Le modèle de page unique
À écrire une fois (`src/client/ui/PageListeFiche.lua`), puis à appliquer page par page :
1. Titre, une phrase d'aide, argent en haut à droite.
2. Liste : icône, nom, une ligne d'état (« Prêt », « Il manque 2 fers »). Filtres dans un tiroir sur téléphone.
3. Fiche : grande image, trois chiffres importants, avant et après, puis « Voir plus ».
4. **Une** action principale, en bas à droite, 44 pixels au moins. Bloquée, elle donne la raison **et** le moyen : « Il manque 2 fers. Mine de Brèchemoulin ».
5. Appui maintenu 0,6 s pour ce qui détruit, vend ou dépense beaucoup.

Sur téléphone, la référence serait trop dense : elle empile jusqu'à quatre rangées de texte minuscule. Garder les règles de `INTERFACE_MOBILE.md` : texte de 12 points au moins, liste et fiche en deux temps sous 700 pixels de large. **Palette ivoire et or mat d'Orrevane, pas le noir et or de la référence.**

### 4.4 Page par page
| Page | Vu | À reprendre |
|---|---|---|
| Inventaire [4:36] | silhouette équipée à gauche, grille au centre, fiche à droite ; fond de case coloré par rareté ; poids total ; cadenas et favori | tout, avec nos quatre raretés, une **forme** de cadre par rareté et le personnage réel au lieu d'une silhouette |
| Compétences [5:00] | grille, fiche avec recharge, coût, durée et **origine**, « Bind a key » | tout ; sur téléphone, glisser vers l'emplacement |
| Voyage [5:49] | régions illustrées, balises trouvées, balise inconnue avec un indice de lieu | l'indice. Le voyage reste payant ou à monture (plan §16.1) |
| Joueurs [6:01] | serveur, groupe et amis sur une page ; inviter, échanger, offrir | tout, dans Compagnons |
| Courrier [6:04] | argent et objets invendus arrivent là, même hors ligne | oui |
| Boss [2:54] | panneau montré en incrustation par le vidéaste : niveau, lieu, retour dans 3:22, butin avec chances, « ??? » pour le jamais vu | oui, en **pierre gravée ou tableau de contrats** ; les secrets restent des « ??? » |

## 5. Les niveaux : stats automatiques

**Demandé** : ne plus répartir de stats ; chaque niveau a les siennes ; chaque niveau donne des points de compétence.

### 5.1 Le réglage
Aujourd'hui : 3 points de stat par niveau, répartis à la main, plafond de 60 % par stat. Tout l'équilibrage (monstres, durée des combats) vise le **joueur équilibré**, qui répartit également.

**Proposé** : couper ces 3 points en deux.
- **1,5 point automatique** par niveau, partagé entre les six stats : 0,25 chacune.
- **1 point de compétence** par niveau, qui vaut 1,5 point de stat quand on le met dans une stat.

| Niveau | Équilibré, avant | Équilibré, après | Maximum dans une stat, avant | Après |
|---|---|---|---|---|
| 1 | 10,5 | 10,5 | 37 | 11,75 |
| 50 | 35 | 35 | 126 | 97,5 |
| 100 | 60 | 60 | 216 | 185 |
| 200 | 110 | 110 | 396 | 360 |
| 300 | 160 | 160 | 576 | 535 |
| 500 | 260 | 260 | 936 | 885 |

Le joueur équilibré garde **exactement** la même force : pas besoin de refaire l'équilibrage. L'écart entre un spécialiste et un joueur équilibré baisse un peu (3,71 au lieu de 4,28 au niveau 300), ce qui corrige en partie un défaut noté dans `design_systemes.md` §2.4. Et le plafond de 60 % ne sert plus.
Attention : qui met tous ses points dans des techniques a moins de stats qu'avant. C'est voulu (plus d'outils, moins de force), mais **à simuler** : il doit rester à 80 % au moins de la puissance de l'équilibré.

### 5.2 La montée de niveau
Trois lignes, pas une page : « Niveau 12. Force 10 → 11 … Vie +18. **1 point de compétence** ». La marque pulse jusqu'à ce qu'il soit dépensé. Pas de fenêtre forcée en combat.

### 5.3 Ce qui change dans le code
- `ProgressionData.stats` : `autoPointsPerLevel = 1.5`, `skillPointsPerLevel = 1`. **`simulations/params.json` d'abord** : `Consistency.spec` compare les deux.
- `Stats.lua`, `Progression.fitStatPoints`, `DataSchema.lua` (points égaux au niveau : règle à réécrire), `DeathFlow.lua`, `ProgressionService.lua` : retirer `AllocatePoint` et `RespecStat`.
- Pages `CharacterPage`, `CharacterSheetPage`, `Hud` : enlever les boutons « + ».
- Sauvegarde **version 12** : les anciens points répartis deviennent des points de compétence non dépensés, un par niveau. Sauvegarder l'ancien champ, écrire le test de migration avant le code.
- Perte de niveau après 100 : ne jamais arracher un nœud. Le joueur a une **dette** d'un point ; le prochain gagné la rembourse.
- Tests touchés : Stats, DataSchema, DeathFlow, IntegrationProgression, CharacterSheet, Consistency.

## 6. L'arbre de la marque

### 6.1 Vu
Cinq arbres [5:05 à 5:48] : armes, mouvement, énergie, don, race. À l'ouverture, **les lignes se tracent d'abord, puis les nœuds s'allument** [5:07, 5:12]. On glisse, on zoome, un bouton recadre. Petits bonus chiffrés (« −5 % cooldown »), techniques à grande icône, « keystone » à 30 points. À droite : la fiche du nœud, puis « **This tree gives you** », le total de tout ce que l'arbre apporte. La réinitialisation rend tout.

### 6.2 Demandé
Un arbre **immense ou infini, généré, mais identique pour chaque compte**. C'est possible, et peu coûteux : on ne stocke pas l'arbre, on **calcule** chaque nœud quand on le regarde, à partir de sa position. Même position, même nœud, pour tout le monde et pour toujours.

Essayé hors Studio (annexe A) : 14 400 nœuds, aucune différence selon l'ordre de calcul, aucun nœud isolé, 100 000 nœuds très lointains en 0,27 s sur un serveur Linux.

### 6.3 La forme
L'arbre **est** la marque qui grandit : le centre est sur l'avant-bras, les branches partent en constellations.
- **12 branches**, deux par stat. 3 nœuds côte à côte par anneau, à l'infini.
- Un nœud est accessible si un de ses liens est acquis. Un pont entre branches tous les 5 anneaux.
- Avec 300 points, on atteint environ l'anneau 224 en allant tout droit, ou une petite partie seulement des 10 800 nœuds des 300 premiers anneaux : chaque joueur est différent.

| Genre | Part | Coût | Donne |
|---|---|---|---|
| Mineur | 70 % | 1 | +1,5 point de stat |
| Notable | 18 % | 2 | +3 points de stat, ou l'équivalent (énergie, portée, récolte) |
| Technique | 10 % | 3 | une compétence, ou une amélioration d'une compétence connue |
| Clef | 1 tous les 25 anneaux, par branche | 5 | une règle qui change la façon de jouer, avec un **défaut** |

Exemples de clefs : « Tes esquives coûtent de la vie, pas de l'énergie. » « Tu forges un seul objet à la fois, toujours un cran au-dessus. » Une clef n'est jamais seulement « +15 % ».

### 6.4 Généré, mais pas creux
Un arbre seulement aléatoire ennuie vite. Trois couches :
1. **Anneaux 1 à 20 : écrits à la main.** Tout le monde y passe.
2. **Constellations écrites**, posées à des places fixes et nommées : 30 pour commencer. On les voit de loin, elles donnent un but.
3. **Entre elles, le calcul**, à partir de **familles** d'améliorations : une base (compétence) × une variante (rebond, brûlure, zone, coût, durée). 42 classes de combat avec compétences et une dizaine de variantes donnent des centaines de nœuds sensés sans tout écrire.

Les techniques d'une classe ne marchent qu'avec elle ; changer de classe ne rend pas le nœud, il **dort**. Les métiers comptent autant que le combat (plan §11.2) : au moins un tiers des notables et des clefs leur sert.

### 6.5 Garde-fous
- `VERSION` est **figée** dès le premier vrai joueur. Pour corriger un nœud : une table d'exceptions par identifiant, jamais un nouveau calcul.
- Ne pas employer `Random` du moteur ni `math.noise` : le hachage est écrit dans le module.
- Le serveur vérifie tout : nœud existant, lien acquis, points suffisants. Le client envoie seulement un identifiant, avec limite de fréquence.
- Sauvegarde : la liste des identifiants acquis. 300 nœuds, environ 3 Ko.
- Rendement après le niveau 300 : l'avantage du spécialiste continue de croître (8,88 au niveau 500). À plafonner avant d'ouvrir ces niveaux.
- Réinitialiser : par branche ou en entier, en **écus** seulement, au prix déjà prévu (2 heures de revenu pour tout). Jamais en Robux.
- **La maîtrise d'arme, la page du Destin et les évolutions existent déjà.** L'arbre ne les remplace pas toutes : garder la maîtrise (par l'usage) et les évolutions (niveau 100), **fondre le Destin dans l'arbre**. Sinon, trop de progressions.

### 6.6 L'écran
- Trois zooms : ciel (branches et constellations), région, nœud. Au loin, points et traits seulement.
- Dessiner **uniquement ce qui se voit** : 80 nœuds au plus, réutilisés. C'est ce qui rend l'infini possible sur téléphone.
- Boutons « recentrer », « recherche » et « chemin vers ce nœud » (affiche le coût total). Le total « Ton arbre t'apporte » toujours accessible.
- Acheter : appui maintenu ; la ligne se remplit d'or, le nœud s'allume, **la même ligne s'éclaire sur le bras du personnage**.

**Fichiers** : `src/shared/logic/ArbreMarque.lua` (annexe A), `src/shared/data/ArbreConstellations.lua`, `src/server/services/ArbreService.lua`, `src/client/ui/pages/ArbrePage.lua`, tests, drapeau `arbreMarque`.

## 7. La puissance des objets

### 7.1 Vu
Une arme combine : rareté, niveau, **qualité en %**, amélioration +N, fusion, poids. La fiche écrit « Quality only affects damage », garde le **premier propriétaire** et la date [4:41].
En recoupant trois fiches (68,8 % → +11,3 % ; 91,1 % → +24,7 % ; 93,2 % → +25,9 %), la règle semble être `bonus = 0,6 × (qualité − 50 %)`, soit environ de −30 à +30 %. Fusions : +20 %, puis +60 % au total [3:12, 3:20]. Démonter rend **tous** les cristaux d'amélioration [4:05].

### 7.2 Pour Orrevane
Garder notre formule : `20 × (1 + 0,05 × (niveau − 1)) × rareté` (1 ; 1,15 ; 1,35 ; 1,7). Ajouter **une** idée : la **qualité**, de 0 à 100.
- Effet proposé : `× (0,90 + 0,20 × qualité / 100)`. À 50, rien ne change : l'équilibrage tient. L'écart reste petit, donc la qualité est un plaisir et non un mur.
- Elle vient de la **main de l'artisan** : c'est la fourchette que les cinq gestes de forge resserrent déjà (`ForgeGestes`). Objets trouvés : 20 à 60. Objets forgés : 40 à 100. Cela tient la promesse du plan : les artisans font mieux.
- Un mot avant le chiffre : grossier, honnête, soigné, remarquable, chef-d'œuvre. Barre crantée, comme dans la vidéo.
- Fiche : nom, artisan, une ligne d'histoire, trois chiffres, **comparaison avec l'objet porté**.
- Améliorations : +1 à +5 sûres, +6 à +10 paris (déjà codés dans `AtelierData`).
- **À lui proposer** : fondre un objet rend les pierres d'amélioration **en entier**, et 30 à 50 % des matériaux comme prévu. On ose alors améliorer tôt. Cela retire un puits d'argent : à simuler.
- **Ne pas reprendre la fusion de doublons** : elle pousse à répéter le même boss et fait double emploi avec nos paris.

## 8. L'économie

### 8.1 Vu
Deux monnaies : Marks (jeu) et Crowns (achetables, ou une par boss selon la vidéo). Marché entre serveurs : 6 annonces, 12 heures, recherche et filtres, « From 4,000 », « **Demand : HIGH, 123 sold today** », étiquettes « LIMITED » et « UNOBTAINABLE », origine de l'objet, onglet **Negotiations**. Objets à stock mondial : 500 exemplaires d'une arme, puis plus jamais.

### 8.2 À reprendre
Notre base est déjà plus riche (taxe 12 %, marché par ville, transport, contrats : `economie.md`, plan §16). Il manque surtout de la **lisibilité** :
1. **Demande** en un mot (calme, régulière, forte), ventes du jour, prix médian. `economie.md` §5 calcule déjà la médiane : il faut l'afficher.
2. **D'où ça vient, à quoi ça sert, qui en veut**, sur chaque fiche.
3. Tes annonces toujours visibles à droite, avec temps restant.
4. **Négocier** par boutons (−5, −10, −15 %), sans texte libre : cela marche sans chat.
5. Courrier pour les ventes et les invendus.
6. **Séries numérotées**, version juste : les 100 premières pièces d'un chef-d'œuvre portent un numéro. Le modèle reste faisable ensuite, seul le numéro est unique. Aucun avantage de force.

### 8.3 À ne pas reprendre
La référence vend de la force, directement ou par la chance : tirages de races à 0,05 %, butin, argent et expérience triplés, passe avec un « trésor » qui ne revient jamais, collier à +100 % de dégâts d'une compétence, vendu en Robux seulement [2:33, 6:25, 6:35, 7:44].
Le plan d'Orrevane l'interdit (§21.2, `monetisation_ethique.md`), et c'est un bon choix : la guerre des prix y remplace le jeu, les joueurs arrivés tard ne rattrapent jamais, et Roblox encadre les tirages payants. Reprendre la **présentation** (chances affichées, contenu visible avant l'achat), pas le modèle.

## 9. Les sensations
Ce qui donne l'impression de qualité dans la vidéo tient surtout à cela.

| Moment | Vu | À faire |
|---|---|---|
| Butin et expérience | icônes « XP » qui volent vers le joueur en laissant un ruban [11:37] ; journal discret à gauche [11:53] | 6 icônes au plus, vers la **marque** ; lignes groupées (« +12 expérience ») |
| Gros impact | éclat blanc, silhouettes sombres, une fraction de seconde [9:05, 11:54] | réservé aux coups critiques forts et aux arcs de boss brisés ; **désactivable**, jamais plus de 2 par seconde |
| Dégâts | chiffre rouge penché [9:05] | `HitFeelController` existe : à regarder d'abord |
| Entrée dans un lieu | grand nom fin et une phrase, en haut [9:03, 11:45] | `ZoneTitle` existe ; ajouter une note de musique du lieu |
| S'orienter | fine boussole en haut, repères avec distance | boussole oui ; **jamais** de repère vers un secret |
| Compétence en recharge | icône sombre, secondes en rouge [11:53] | oui, et un éclat quand elle revient |
| Accueil | monde vivant derrière le titre, trois choix [0:03] | oui, avec le personnage de dos face au Val d'Aube |
| Chargement | bande diagonale et emblème de la région [0:44] | une image par région |
| Création | personnage au centre d'un cercle d'étoiles [0:51] | cercle = la marque qui se dessine |

**Règle des trois réponses** : toute action du joueur donne un mouvement, un son et un changement visible en moins de 0,1 s. Passer chaque écran à ce filtre avant de le montrer.

## 10. Obtenir ce niveau de qualité

### 10.1 Diagnostic
Orrevane a déjà plus de systèmes que la référence. Ce qui manque n'est pas une idée de plus : c'est que **presque rien n'est branché ni vu en jeu**. Dans la version en ligne, on se promène. La priorité est donc une tranche courte et complète, pas un nouveau chantier.

### 10.2 La tranche à finir en premier
**Dix minutes au Val d'Aube**, jouables sur téléphone : je marche, un loup m'attaque, je lis sa vie à côté de lui, je le bats, l'expérience file vers mon bras, je monte de niveau, j'ouvre la marque, je choisis mon premier nœud, je sens la différence sur le loup suivant, je forge une arme, je l'équipe. Tout ce qui ne sert pas ces dix minutes attend.

| Étape | Contenu | Le créateur essaie |
|---|---|---|
| A | barres vivantes sur un mannequin et sur soi | « est-ce que je lis la vie d'un coup d'œil ? » |
| B | gestes existants regardés, puis marque à la première personne et carte du sac | « est-ce que j'ai envie de rouvrir le menu ? » |
| C | un seul monstre, un seul combat, avec les sensations du §9 | « est-ce que taper est agréable ? » |
| D | stats automatiques, 20 premiers anneaux de l'arbre | « est-ce que mon choix compte ? » |
| E | page unique : inventaire, puis compétences, puis forge | « est-ce que je trouve sans chercher ? » |
| F | boss à trois arcs (le Dormeur de la Cave) | « est-ce que j'ai peur, puis envie ? » |
| G | arbre infini, constellations, marché lisible | |

Une étape = un drapeau, des tests, une publication privée, un retour du créateur. On ne commence pas la suivante avant son retour.
**La carte continue en parallèle** : il l'a tranché le 28 décembre au soir. Des sous-agents avancent sur la carte pendant que d'autres font ces étapes.

### 10.3 Cinq questions avant de déclarer « fini »
1. Sur un téléphone à bout de bras, qu'est-ce que je comprends en une seconde ?
2. Qu'est-ce qui bouge, qu'est-ce que j'entends ?
3. Pourquoi le joueur voudrait-il recommencer dans dix minutes ? Demain ?
4. Est-ce que cela sert un autre système, ou est-ce seul dans son coin ?
5. Qu'est-ce que je peux **retirer** ?

### 10.4 À trancher avec le créateur
Une question à la fois, au moment utile, avec une capture :
1. Ses barres : toujours visibles, ou seulement en combat et quand elles changent ? (conseillé : le second, avec un réglage)
2. Nombre d'arcs par rang de boss : 3, 4 et 6 ?
3. Les huit places de la roue (§4.2).
4. Le Destin fondu dans l'arbre ?
5. Pierres d'amélioration rendues en entier à la fonte ?

Documents à mettre à jour après son accord : `PLAN_DIRECTEUR.md` §10.1, §11, §15.6, §20.4, §20.5 ; `design_systemes.md` §2 ; `FEUILLE_DE_ROUTE.md`.

## 11. Limites de cette analyse
- Vidéo en 854 × 480 : certains petits textes sont lus avec un doute.
- C'est un guide de menus : presque pas de combat, **aucun boss**, pas de quête, de donjon ni d'interface de téléphone. Le créateur connaît peut-être mieux ces parties : lui demander une courte vidéo d'un combat de boss avant l'étape F.
- Les règles chiffrées du §7.1 sont déduites de l'écran, pas confirmées par les auteurs du jeu.

## Annexe A. L'arbre infini (Luau, testé avec Lune 0.11.2)
```lua
--!strict
-- Arbre de la marque : infini, calculé à la demande, identique pour tous les comptes.
-- Aucun Random du moteur : le hachage est écrit ici, donc il ne changera jamais avec une mise à jour de Roblox.
local Arbre = {}

Arbre.VERSION = 1 -- figée : la changer déplacerait les nœuds déjà achetés
Arbre.SECTEURS = 12 -- branches autour de la marque
Arbre.VOIES = 3 -- nœuds côte à côte par branche et par anneau
Arbre.COUT = { mineur = 1, notable = 2, technique = 3, clef = 5 }

export type Noeud = {
	id: string, anneau: number, secteur: number, voie: number,
	genre: string, cout: number, stat: number, valeur: number,
}

local U32 = 4294967296
local function mul(a: number, b: number): number -- produit exact modulo 2^32
	local ah, al = a // 65536, a % 65536
	return ((ah * b % 65536) * 65536 + al * b) % U32
end
local function melange(h: number): number
	h = bit32.bxor(h, bit32.rshift(h, 16))
	h = mul(h, 0x85ebca6b)
	h = bit32.bxor(h, bit32.rshift(h, 13))
	h = mul(h, 0xc2b2ae35)
	return bit32.bxor(h, bit32.rshift(h, 16))
end
-- Nombre de 0 inclus à 1 exclu, propre à une place et à un usage.
local function tirage(anneau: number, secteur: number, voie: number, usage: number): number
	local h = Arbre.VERSION
	for _, v in { anneau, secteur, voie, usage } do
		h = melange((mul(h, 31) + v + 0x9e3779b9) % U32)
	end
	return h / U32
end

function Arbre.id(anneau: number, secteur: number, voie: number): string
	return `{anneau}.{secteur}.{voie}`
end

function Arbre.noeud(anneau: number, secteur: number, voie: number): Noeud
	local t = tirage(anneau, secteur, voie, 1)
	local genre = "mineur"
	if anneau % 25 == 0 and voie == 2 then
		genre = "clef" -- un grand choix tous les 25 anneaux
	elseif anneau >= 3 and t < 0.10 then
		genre = "technique" -- compétence, ou amélioration d'une compétence connue
	elseif t < 0.28 then
		genre = "notable"
	end
	-- Deux branches par statistique ; un nœud sur quatre porte une autre statistique, pour créer des carrefours.
	local stat = (secteur - 1) // 2 + 1
	if tirage(anneau, secteur, voie, 2) < 0.25 then
		stat = 1 + math.floor(tirage(anneau, secteur, voie, 3) * 6)
	end
	local cout = Arbre.COUT[genre]
	-- 1 point de compétence = 1,5 point de stat. Technique et clef : la valeur est dans l'effet, pas dans la stat.
	local valeur = if genre == "technique" or genre == "clef" then 0 else 1.5 * cout
	return { id = Arbre.id(anneau, secteur, voie), anneau = anneau, secteur = secteur, voie = voie,
		genre = genre, cout = cout, stat = stat, valeur = valeur }
end

-- Liens vers l'anneau précédent : toujours au moins un, donc rien n'est jamais isolé.
function Arbre.parents(anneau: number, secteur: number, voie: number): { string }
	if anneau <= 1 then
		return { "marque" }
	end
	local liste = { Arbre.id(anneau - 1, secteur, voie) }
	local t = tirage(anneau, secteur, voie, 4)
	if t < 0.45 then
		local v = voie + (if t < 0.225 then -1 else 1)
		if v >= 1 and v <= Arbre.VOIES then
			table.insert(liste, Arbre.id(anneau - 1, secteur, v))
		end
	end
	-- Pont entre deux branches voisines, tous les cinq anneaux.
	if anneau % 5 == 0 and voie == Arbre.VOIES then
		table.insert(liste, Arbre.id(anneau - 1, secteur % Arbre.SECTEURS + 1, 1))
	end
	return liste
end

return Arbre
```
Tests à garder : même résultat dans n'importe quel ordre ; aucun nœud isolé sur 400 anneaux ; `valeur <= 1.5 * cout` partout ; joueur équilibré identique à l'ancien aux niveaux 1, 50, 100, 200, 300, 500 ; et une **empreinte** des 1 000 premiers nœuds, qui échoue si quelqu'un modifie le calcul.
Les six stats suivent l'ordre de `ProgressionData.stats.names`. Les couches écrites à la main (§6.4) passent avant ce calcul.

## Annexe B. Couper l'arc au bon endroit (testé)
Un `Beam` suit une courbe de Bézier à quatre points. Pour n'en montrer que la part `r` (0 à 1), on calcule les quatre points de la courbe partielle : la courbure reste exactement celle de l'arc entier.
```lua
local function part(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, r: number)
	local a, b, c = p0:Lerp(p1, r), p1:Lerp(p2, r), p2:Lerp(p3, r)
	local d, e = a:Lerp(b, r), b:Lerp(c, r)
	return p0, a, d, d:Lerp(e, r)
end
```
Écart maximal mesuré avec l'arc complet, à 5, 37, 80 et 100 % : zéro, à l'arrondi près. Reste à traduire ces quatre points pour le `Beam` : `Attachment0` en `q0`, axe X vers `q1`, `CurveSize0 = |q1 − q0|` ; `Attachment1` en `q3`, `CurveSize1 = |q3 − q2|`, axe X de `q2` vers `q3`. **Ce sens des axes est à vérifier dans Studio** sur un ruban avant d'aller plus loin. À `r = 0`, cacher le ruban : les axes n'ont plus de direction.
