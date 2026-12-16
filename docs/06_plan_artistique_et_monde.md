# Plan artistique et construction du monde : Overgeared Roblox

Ce document s'adresse à la session Claude Code qui construit le jeu. Il complète `02_plan_opus_etapes.md`, qui reste la référence pour les systèmes (niveaux, classes, armes, armures, marché, quêtes). Ici, on décrit ce qui doit être **vu, animé et joué** : le monde, les interfaces, les modèles, les icônes, les animations, et la façon de répartir le monde entre plusieurs expériences.

---

## 0. Comment utiliser ce document

1. **Lis entièrement ce document, puis `02_plan_opus_etapes.md`** (sections 1, 2, 4, 5, 12, 14 et annexes A, B, C).
2. **Audite l'état actuel avant de toucher à quoi que ce soit.** La phase 6 (équipement, forge, nommage) est déjà en cours et des tests ont été faits dans Studio sans carte : monstres placés, premières interfaces de test. Ces prototypes sont des brouillons. Ne les supprime pas sans raison et ne les considère pas comme une base de qualité. Note ce qui est réutilisable dans `docs/audit_etat_actuel.md`.
3. **Utilise la mémoire de la conversation de planification.** Ce prompt a été préparé dans une conversation avec le créateur, qui contient le raisonnement derrière chaque décision. Consulte-la pour retrouver le contexte, les choix faits et les réponses au questionnaire. Les décisions de la section 1 sont les plus importantes : elles priment sur toute autre information. Si la mémoire de conversation n'est pas accessible, appuie-toi sur ce document et sur `docs/`, et pose la question au créateur avant toute décision non écrite.
4. **Les références vidéo** (section 3) seront ajoutées par le créateur. Tant qu'elles ne sont pas là, n'invente pas de direction artistique : utilise la section 2 et signale dans `docs/questions_ouvertes.md` que les références manquent.

---

## 1. Décisions déjà prises

Cette liste vient des réponses données au questionnaire et aux choix faits en cours de projet. Elle prime sur tout le reste.

**Univers et cible**
- Univers original, inspiré des mécaniques d'Overgeared (VRMMO, progression par l'artisanat, puissance par l'équipement). Aucun nom, lieu ou personnage d'Overgeared n'est repris.
- Public visé : 16 ans et plus.
- Plateformes : PC et mobile.
- Style visuel : semi-réaliste.
- Développement : un seul développeur, avec une session IA pour la production.

**Monde**
- Continents : rayon de **60 km** par continent (soit 120 km de diamètre). Ce chiffre remplace l'estimation de 90 à 150 km donnée précédemment.
- Le continent de départ est le premier à construire. Les autres continents suivent les mêmes règles.
- Le passage entre continents se fait **par bateau ou navire**.
- Un nouveau continent se débloque tous les deux avancements (un avancement tous les 100 niveaux).
- Chaque continent est une **expérience Roblox distincte** (voir section 5), comme les îles de Blox Fruits.

**Progression et serveurs**
- Affectation automatique aux serveurs selon un indice de puissance caché.
- Serveurs de taille moyenne ; marchés entre joueurs inter-serveurs.
- Trois points de stats par niveau, réattribution payante.

**Gameplay visible**
- PvP en monde ouvert, avec protections pour les nouveaux joueurs.
- Guildes présentes.
- Contenu prioritaire : donjons, boss de monde, événements mondiaux, exploration.
- MVP : progression et classes d'abord.
- Armes : pas de tiers. Chaque type d'arme est différent, avec 2 capacités communes à sa catégorie, 1 ultime propre et 1 passif propre (annexe A).
- Armures : 108 pièces, chacune avec une capacité et un passif propres (annexe B).
- Les différences entre armes et armures tiennent au **niveau** et à la **rareté**. Aucun système de tiers.

**Contraintes**
- Outils **gratuits uniquement** (annexe C). Aucun achat.
- Forge GUI n'a pas été trouvé. VFX Forge et Moon Animator 2 sont payants et exclus.
- Le protocole d'installation de la section 14 du plan principal est déjà exécuté ou en cours.

**Risques majeurs identifiés**
- Économie cassée, duplication d'objets, monde trop vide.

---

## 2. Définition du niveau attendu : « premium »

Le créateur a demandé un résultat professionnel, premium, sans carrés, ronds ni pages posées au milieu de l'écran. Ce niveau se vérifie par des critères concrets. Un élément qui ne satisfait pas un critère n'est pas terminé.

### 2.1 Monde

- **Aucune primitive visible dans le rendu final** : pas de `Part`, de sphère ou de cube laissé comme décor. Tout le décor vient de `MeshPart`, de Terrain, de modèles ou de décors construits.
- **Terrain** : relief varié (pas de plan plat), transitions naturelles entre biomes, rivières et côtes qui ont une logique (pente, érosion visuelle), sol avec plusieurs matériaux.
- **Végétation et props** : densité variable, éléments groupés en bouquets, pas de répétition visible d'un même modèle sur plusieurs dizaines de mètres.
- **Villes** : plan cohérent (places, rues, quartiers), bâtiments avec silhouettes distinctes, détails aux portes, fenêtres, enseignes, éclairage des rues.
- **Lumière et atmosphère** : une source principale, une lumière d'ambiance, un ciel et un brouillard cohérents avec le biome. Ombres présentes. Post-traitement sobre (couleur, bloom léger). Aucune scène allumée uniformément.
- **Matériaux** : PBR via `SurfaceAppearance` sur les éléments importants (pierre, bois, métal, tissu). Pas de `Plastic` par défaut partout.
- **Palette** : une palette documentée par biome, dans `docs/direction_artistique.md`.

### 2.2 Interfaces

- **Système de design** avant la première interface finale : grille de base, 2 polices maximum, trois niveaux de hiérarchie typographique, palette de couleurs de l'UI, rayons de bordure, ombres, états (normal, survol, pressé, désactivé, sélectionné), durées de transition documentées.
- **Inventaire et équipement** : disposition en silhouette, slots lisibles, niveau et rareté visibles d'un coup d'œil (couleur de liseré, chiffre de niveau). **Pas de tiers, donc pas de chiffres romains I à VIII comme dans la première version de l'annexe A.2 : cette convention est remplacée ici.**
- **Infobulles** riches : nom, niveau, rareté, capacité, passif, comparaison avec l'objet équipé.
- **Transitions** : ouverture et fermeture avec une animation courte et douce, jamais d'apparition brutale.
- **États vides et erreurs** rédigés, avec une action proposée.
- **Pas d'interface par défaut Roblox** laissée en l'état, ni de `TextLabel` avec la police d'origine.

### 2.3 Icônes

- Une **série cohérente** : même angle, même éclairage, même cadre, même taille de source.
- Produites par **rendu depuis Blender** à partir des modèles 3D, pour garantir l'homogénéité. Les icônes de capacités et de passifs peuvent être produites dans Krita.
- Format source : PNG 512 × 512 minimum, fond transparent.
- Une icône par arme (324), par armure (108), par classe, par consommable, par monture et par accessoire.

### 2.4 Modèles 3D

- Modèles produits dans Blender, exportés vers Roblox, avec un budget de triangles documenté (à mesurer en P0, puis à respecter).
- Textures PBR cohérentes avec la direction artistique.
- Pour les armes et armures, des **modèles de base par catégorie** avec des variantes (matériaux, gravures, détails). La création de 324 modèles uniques n'est pas prévue dans un premier temps : c'est une décision à confirmer par le créateur (section 9).

### 2.5 Animations

- Personnage : au repos, marche, course, saut, chute, et animations d'attaque spécifiques par famille d'arme (épée, hache, lance, dague, arc, arbalète, bâton, masse, fléau).
- Capacités : une animation par capacité, avec anticipation, impact et récupération.
- Monstres : au moins repos, déplacement, attaque, dégât reçu, mort.
- Courbes d'animation **douces** (easing), pas de mouvements linéaires. Pas de pose en T.
- Transitions entre animations sans à-coup.

### 2.6 Effets et sons

- Effets de capacités et d'ultimes distincts par arme, pas un même effet recoloré pour toutes les armes d'une catégorie.
- Feedback visuel sur les coups, les dégâts, les soins, les gains d'XP et les raretés obtenues.
- Sons : voir la décision en attente sur les coûts d'import (section 9).

### 2.7 Ce qu'il ne faut jamais livrer

- Un écran qui n'a pas été vérifié visuellement dans Studio.
- Une interface sans états (survol, désactivé) ni transitions.
- Un modèle sans UV propres, avec des normales cassées, ou avec des trous visibles.
- Une icône qui ne suit pas la série.
- Un élément de décor en primitive.
- Une animation sans anticipation ni récupération.
- Un outil payant, un asset sans licence claire.

---

## 3. Références visuelles

**Statut** : quatre vidéos reçues le 9 décembre 2026, analysées dans `07_references_videos.md`. Décisions validées dans `08_decisions_direction_artistique.md` : palette cuir et parchemin, personnages au style réaliste, colonne d'onglets à gauche, panneau en livre au centre, personnage à droite dans le panneau, barre d'accès rapide en bas, suivi de quête en haut à gauche, carte en haut à droite.

Pour chaque vidéo reçue, la session doit produire une fiche dans `docs/references.md` avec :
- **Inventaire** : disposition des slots, lisibilité des niveaux et raretés, infobulles, comparaison.
- **Icônes** : angle, éclairage, cadre, couleurs, cohérence de la série.
- **Interfaces** : hiérarchie, transitions, états, typographie, espacements.
- **Monde** : lumière, palette, densité de décor, transitions entre zones, perception de la taille.
- **Animations** : vitesse, anticipation, effets de capacités.
- **Ce qu'on reprend, ce qu'on évite** : aucune copie de design identifiable, uniquement des principes.

Tant que cette fiche n'existe pas, les décisions de direction artistique restent provisoires et sont marquées comme telles dans `docs/direction_artistique.md`.

---

## 4. Pipeline technique

### 4.1 Organisation

- Le code est synchronisé avec Rojo depuis `src/`. Les assets visuels ne sont jamais stockés dans les scripts.
- Les décors et assets sont organisés dans un dossier de modèles versionné (Roblox `.rbxl` ou `.rbxm` selon le cas), avec une convention de nommage documentée dans `docs/conventions.md`.
- Chaque zone est décrite dans `docs/zones.md` : nom, biome, coordonnées de référence, personnages, ressources, PNJ.

### 4.2 Outils (en plus de l'annexe C du plan principal)

| Outil | Usage | Statut |
|---|---|---|
| Roblox Terrain Editor (intégré) | Terrain, matériaux, rivières, relief | Gratuit, intégré à Studio |
| Roblox Animation Editor (intégré) | Animations de personnage et de monstres | Gratuit, intégré à Studio |
| Roblox MicroProfiler (intégré) | Mesure des performances | Gratuit, intégré à Studio |
| Blender | Modèles 3D, rendus d'icônes, animations d'objets | Gratuit, déjà listé |
| Krita | Textures, icônes de capacités, illustrations | Gratuit, déjà listé |
| VFX Editor et Effect Designer Suite | Effets | Gratuits, déjà listés |
| Audacity (open source) | Édition des sons | Gratuit, à vérifier avant installation |
| Creator Store Roblox | Modèles et sons gratuits, uniquement si la licence est claire | Gratuit sous conditions |

**Interdits** : tout asset dont la licence n'est pas claire, tout modèle copié d'un autre jeu, tout outil payant.

### 4.3 Budgets (à mesurer en P0, puis à respecter)

- Nombre de parts et de MeshParts par zone : à définir en P0 selon les tests sur mobile.
- Triangles par modèle : une valeur cible par catégorie (arme, armure, prop, monstre, bâtiment) documentée dans `docs/budgets.md`.
- Mémoire et chargement : mesurés avec MicroProfiler sur un appareil mobile de référence.

---

## 5. Architecture des expériences

### 5.1 Une expérience par continent

- Un univers Roblox, plusieurs **expériences** (lieux de jeu distincts). Un continent = une expérience.
- Le passage d'un continent à l'autre se fait par **téléportation entre expériences**, comme le passage entre îles de Blox Fruits. Le bateau est l'animation et le lieu de transition.
- Chaque expérience ne charge que ce qui concerne son continent. Cela réduit la mémoire et la charge serveur.

### 5.2 Chargement progressif (ce que demande le créateur)

**Précision technique** : Roblox n'effectue pas de rendu procédural pendant la partie. Le monde est construit à l'avance dans Studio, puis **diffusé** au joueur par le moteur de streaming. Le comportement demandé (le joueur joue pendant que le reste du monde se charge) se réalise donc par :

1. Activer `Workspace.StreamingEnabled` dans chaque expérience.
2. Choisir une **zone de départ** jouable immédiatement, avec le spawn et les premières activités.
3. Précharger les zones suivantes en arrière-plan avec `ContentProvider:PreloadAsync` ou une équivalence, par ordre de proximité.
4. Afficher un indicateur discret de progression du chargement, sans bloquer le joueur.
5. Ne jamais attendre le chargement complet pour autoriser une action de jeu.

Ces points doivent être validés en P0 par un prototype.

### 5.3 Précision et taille du continent : point critique

Un rayon de 60 km correspond à environ **214 000 studs** depuis le centre (sur la base de 1 stud ≈ 0,28 m, à confirmer). Les sources consultées indiquent qu'à partir d'environ **112 000 studs** de l'origine, des problèmes de précision flottante apparaissent (déformation légère des personnages et des bâtiments), et qu'un diamètre de 120 km représente environ 429 000 studs. Ces chiffres ne sont pas confirmés par la documentation officielle.

**La phase P0 doit trancher, par un prototype, entre trois options** :
- **A.** Garder l'échelle réelle et compenser la précision par une stratégie de recentrage des zones. Technique non native, complexe à maintenir.
- **B.** Réduire l'échelle de distance du monde (par exemple 1 stud = 1 mètre), ce qui ramène le rayon à environ 60 000 studs. Impacte la vitesse, les collisions, la taille des personnages et des objets : à tester.
- **C.** Découper chaque continent en plusieurs expériences plus petites (sous-continents ou régions), chacune avec son origine.

**Ne construis aucune zone à grande échelle avant d'avoir choisi une option, validée par le créateur.**

### 5.4 Ordre de construction des continents

1. Continent de départ (premier à construire, dans son intégralité selon les phases de la section 6).
2. Continents suivants, en réutilisant les mêmes conventions, les mêmes biomes adaptés et les mêmes systèmes.
3. Chaque continent doit être **jouable seul** avant de passer au suivant.

---

## 6. Phases de production

Chaque phase suit le même cycle :
1. **Objectif** et étapes détaillées.
2. **Construction**, puis **vérification technique** (performances, erreurs de la console, mesures).
3. **Vérification visuelle** : captures d'écran des zones produites, rangées dans `docs/captures/`, et comparaison avec la section 2.
4. **Itération** jusqu'à ce que tous les critères de la phase soient remplis. Ne passe pas à la phase suivante avec un critère non rempli.
5. **Point de contrôle** : présente le résultat au créateur avec les captures et la liste de ce qui reste à améliorer. Attends sa validation avant la phase suivante.

### Phase P0 : audit et prototypes techniques

**Objectif** : savoir ce qui est réutilisable, et trancher les contraintes techniques avant de construire le monde.

Étapes :
1. Audite le code et les prototypes existants. Consigne dans `docs/audit_etat_actuel.md` ce qui est réutilisable, ce qui doit être refait, ce qui doit être supprimé.
2. Prototype de précision : place un point de test à 60 000, 112 000 et 214 000 studs de l'origine. Observe les déformations visuelles et les problèmes de physique. Consigne les résultats.
3. Prototype de streaming : active `StreamingEnabled` sur une zone test de grande taille. Mesure le temps de chargement et l'empreinte mémoire.
4. Prototype de téléportation entre deux expériences. Vérifie qu'une transition se fait proprement avec une réservation de serveur si nécessaire.
5. Mesure de performance mobile : établis un budget par catégorie (section 4.3).
6. Présente au créateur les options A, B, C (section 5.3) avec les résultats. Attends sa décision.

**Critères** : tous les prototypes sont mesurés et documentés ; une option est choisie et validée ; les budgets sont écrits dans `docs/budgets.md`.

### Phase P1 : continent de départ, version simple

**Objectif** : un continent jouable de bout en bout, sans finition.

Étapes :
1. Définir la **zone de départ** et les zones principales dans `docs/zones.md` (carte schématique avec les distances).
2. Construire le relief de base (Terrain) : forme générale, altitudes, zones plates pour les villes, eau.
3. Définir les **biomes** principaux, avec leur palette dans `docs/direction_artistique.md`.
4. Placer **trois villes minimum** : une ville de départ, une cité de forge, un port (pour le bateau).
5. Tracer les routes principales entre les villes.
6. Placer les PNJ essentiels : forgeron, marchand, maître de guilde, marchand de livres.
7. Placer les **points de départ de l'économie** : ressources de base, points de récolte, premiers monstres.
8. Éclairage de base et ciel adapté au biome dominant.

**Critères** : un joueur peut spawner, aller d'une ville à l'autre, récolter, combattre un monstre et acheter dans une boutique sans erreur ; aucune primitive visible ; captures validées par le créateur.

### Phase P2 : détails du continent

**Objectif** : donner de la vie à l'existant.

Étapes :
1. Végétation par biome : arbres, buissons, herbe, avec densité et variété.
2. Rivières, lacs et côtes avec transitions de matériaux.
3. Props : rochers, barrières, caisses, tonneaux, lanternes, selon la fonction de chaque lieu.
4. Points d'intérêt : ruines, camps, autels, sources, grottes d'entrée des donjons.
5. Sons d'ambiance par biome (si la décision sur les sons est prise, section 9).
6. Ajustement de la lumière et du brouillard par biome.

**Critères** : aucun motif de répétition visible ; chaque biome a une identité lisible ; fps mesurés dans le budget sur mobile.

### Phase P3 : bâtiments, reliefs et villes élaborées

**Objectif** : des villes et des reliefs dignes d'un jeu premium.

Étapes :
1. Plan détaillé de chaque ville : quartiers, places, marchés, rues.
2. Bâtiments avec silhouettes distinctes, par style architectural et par fonction (forge, banque, guilde, auberge).
3. Intérieurs des bâtiments clés (forge, marché, guilde) : au moins les espaces de service.
4. Reliefs élaborés : falaises, crêtes, plateaux, gorges, avec matériaux variés.
5. Éclairage avancé : lumières de rue, intérieurs éclairés, ombres marquées au crépuscule.
6. Post-traitement : couleur, bloom léger, éventuellement profondeur de champ en cinématique uniquement.

**Critères** : chaque ville est reconnaissable en moins de trois secondes ; les bâtiments ont au moins deux niveaux de détail (LOD) si le budget le demande ; captures validées.

### Phase P4 : système d'interface et icônes

**Objectif** : un système d'interface complet et premium, puis toutes les icônes.

Étapes :
1. Définir le **design system** dans `docs/design_system.md` : grille, polices, palette, composants, états, transitions. Produire une page de démonstration de tous les composants.
2. Construire l'**inventaire en silhouette** (annexe A.2 et B), avec niveau et rareté visibles, sans tiers.
3. Construire l'**écran d'équipement**, la **forge**, le **marché** (achat, vente, historique, taxe), l'**arbre de stats** (Force, Agilité, Intelligence, Endurance et autres), le **journal de quêtes**, la **carte** du continent.
4. Construire les **infobulles** : nom, niveau, rareté, capacité, passif, comparaison.
5. Rédiger les états vides, les erreurs et les messages de confirmation.
6. Définir la **série d'icônes** dans `docs/icones.md` : angle, éclairage, cadre, couleurs.
7. Produire les icônes : d'abord les 12 catégories d'armes, puis les 108 armures par matière et emplacement, puis les classes, consommables, montures, accessoires et outils.
8. Intégrer les icônes dans l'inventaire et les infobulles.

**Critères** : aucun écran avec un élément qui dépasse sur mobile (375 px) ou PC (1280 px) ; tous les états (survol, pressé, désactivé) ; aucune icône hors série ; transitions présentes sur toute ouverture de panneau.

### Phase P5 : modèles 3D

**Objectif** : les modèles utilisés par le jeu.

Étapes :
1. Un modèle de base par catégorie d'arme (12), avec ses variantes (matériaux, gravures) et son point d'attache dans la main.
2. Armures modulaires : casque, plastron, bottes, par matière (tissu, cuir, plaque).
3. Monstres : au moins un modèle par zone, avec variantes.
4. Props et bâtiments si non déjà produits en P2 et P3.
5. Export vers Roblox avec les budgets de triangles, les UV propres et les LOD si nécessaire.

**Critères** : chaque modèle a une silhouette lisible, respecte son budget, est correctement attaché au personnage, et a été vérifié en jeu.

### Phase P6 : animations

**Objectif** : une animation de qualité pour chaque action visible.

Étapes :
1. Animations de base du personnage : repos, marche, course, saut, chute.
2. Animations d'attaque par famille d'arme, en respectant le style de l'arme.
3. Animations des capacités : une par capacité, avec anticipation, impact et récupération. Les capacités communes d'une catégorie partagent un style, les ultimes sont uniques.
4. Animations des monstres : repos, déplacement, attaque, dégât, mort.
5. Transitions entre animations et contrôle des courbes (easing).
6. Animations d'interface et de feedback (apparition des dégâts, gains d'XP, obtention d'une rareté).

**Critères** : aucune animation ne saute, toutes ont anticipation et récupération ; aucune pose en T ; les animations se déclenchent correctement avec le serveur autoritaire.

### Phase P7 : effets et sons

**Objectif** : donner du poids aux capacités et aux obtentions.

Étapes :
1. Effets de chaque capacité commune par catégorie.
2. Effets uniques pour chaque ultime et chaque passif visible.
3. Effets de rareté : une obtention rare doit se voir et s'entendre.
4. Sons, si la décision est prise (section 9) : coups, capacités, ambiance, interface.

**Critères** : un joueur peut distinguer deux armes d'une même catégorie par leurs effets ; les effets respectent le budget de particules ; aucune erreur de console.

### Phase P8 : continents suivants

**Objectif** : répliquer le modèle sur les autres continents.

Étapes :
1. Définir pour chaque continent : biomes, villes, donjons, boss, événements, PNJ, zone de départ et point de transition par bateau.
2. Réutiliser les systèmes, la direction artistique et les budgets de la phase P0 et P1.
3. Construire chaque continent comme une expérience à part, avec sa zone de départ, son chargement progressif et sa transition.
4. Vérifier chaque transition : bateau, arrivée, perte de contexte, sauvegarde des données.

**Critères** : chaque continent est jouable seul ; une transition fonctionne sans perte de données ; les budgets sont respectés.

### Phase P9 : performances, sécurité et finition

**Objectif** : une expérience stable, sans perte de données et sans duplication.

Étapes :
1. Mesures de performance sur mobile et PC, avec MicroProfiler, sur chaque zone.
2. Audit de sécurité avec `roblox-dev:roblox-security`, puis avec l'agent `roblox-dev:roblox-reviewer`.
3. Test de duplication et de perte de données, en lien avec la phase 8 du plan principal.
4. Revue visuelle complète, zone par zone, contre la section 2.
5. Nettoyage : suppression des prototypes, des primitives restantes et des scripts de test.

**Critères** : aucune primitive restante ; aucun point important ouvert dans les audits ; budgets respectés ; captures finales validées par le créateur.

---

## 7. Règles de travail

- **Ne passe jamais à la phase suivante avec un critère non rempli.**
- **Ne considère jamais une interface ou un décor comme terminé sans capture et sans vérification en jeu.**
- **Chaque décision visuelle** est écrite dans `docs/direction_artistique.md` avec une justification.
- **Chaque asset** est listé dans `docs/assets.md` avec sa source, sa licence et sa date d'ajout.
- **Les tests existants de la phase 6 doivent continuer à passer** pendant tout le travail visuel.
- **Le serveur reste autoritaire** : aucune logique de gain, de loot ou de transaction n'est déplacée côté client pour des raisons visuelles.
- **Les données restent dans `src/shared/data/`** : aucun nom, prix ou taux n'est codé en dur dans un décor ou une interface.
- **Écris dans `docs/journal.md`** une entrée par session de travail : ce qui a été fait, ce qui reste, les captures produites.

---

## 8. Modèle d'IA et gestion du quota

Recommandation de répartition :

- **Session principale (Opus 5.5)** : direction artistique, architecture des expériences, décisions de monde, design system, revues visuelles, choix entre options techniques. Ce sont les tâches où le jugement compte le plus.
- **Sous-agents (Sonnet 5.5 ou Haiku pour les tâches simples)** : production répétitive. Exemples : générer les 324 + 108 entrées d'interface à partir du design system, produire les icônes par lots, écrire les tests unitaires, mettre en place les conventions de nommage, appliquer les budgets. Le sous-agent reçoit une fiche précise et un exemple de référence.
- **Règle de répartition** : Opus décide, Sonnet exécute. Si un sous-agent produit un résultat qui ne satisfait pas les critères, Opus corrige ou redéfinit la fiche.

Points d'attention :
- Les sessions longues consomment beaucoup de quota. Découpe le travail en phases et en sous-agents pour garder la session principale courte.
- Chaque phase a un point de contrôle : tu peux interrompre le travail sans perdre de progression.
- La qualité de rendu visuel d'un modèle plutôt qu'un autre n'a pas été comparée ici : c'est à valider sur les premiers livrables de P1 et P4.

---

## 9. Questions ouvertes à trancher par le créateur

Ces points doivent être validés avant la phase concernée. Ne pas les trancher silencieusement.

1. **Échelle du monde** (P0) : options A, B ou C de la section 5.3.
2. **Rayon des continents** : 60 km confirmé ? Il remplace l'estimation de 90 à 150 km.
3. **Sons** : les imports audio sont-ils payants en Robux ? Les sources consultées sont contradictoires : certaines indiquent que les frais d'upload audio ont été supprimés, d'autres qu'ils existent encore. À vérifier sur la documentation officielle avant toute utilisation. Si l'import coûte des Robux, décide si tu les acceptes ou si tu te limites à des sons libres sans import.
4. **Modèles d'armes** : une base par catégorie avec variantes (proposé), ou 324 modèles uniques (hors budget à court terme) ?
5. **Forge GUI** : confirme l'outil visé. Si ce n'est pas VFX Forge (payant), indique son nom.
6. **Références vidéo** : reçues et intégrées (section 3). Reste à valider sur capture, en P4, que les placements de menus et de HUD tiennent sur mobile et sur PC.

---

## 10. Ce que l'agent doit produire à la fin

- Un monde jouable, de bout en bout, sur le premier continent, dans la qualité décrite en section 2.
- Un système d'interface complet, avec design system, inventaire, forge, marché, arbre de stats, journal, carte.
- Des icônes cohérentes pour toutes les armes, armures, classes et objets.
- Des modèles 3D et des animations pour les actions essentielles.
- Des continents suivants construits sur le même modèle, chacun jouable seul.
- Des transitions entre continents par bateau, sans perte de données.
- Une documentation complète dans `docs/`, avec captures et journal.

**Le travail n'est pas terminé tant que les critères de la section 2 ne sont pas remplis.** En cas de doute sur une décision visuelle, documente la question dans `docs/questions_ouvertes.md`, propose une option, et attends la validation du créateur.
