# Plan directeur d'Orrevane

Ce document transforme Orrevane, aujourd'hui un ensemble de modèles 3D, d'interfaces et de systèmes séparés, en un vrai MMORPG avec une identité, une histoire et des systèmes qui se répondent.

Il vient de **116 réponses du créateur** ([`QUESTIONS_REPONSES.md`](QUESTIONS_REPONSES.md)). Il est écrit pour la session principale, celle qui a accès à Roblox Studio.

| Document | Rôle |
|---|---|
| **`PLAN_DIRECTEUR.md`** (ici) | Le quoi et le pourquoi : identité, histoire, systèmes, liens, ordre du travail |
| [`REFONTE_CARTE.md`](REFONTE_CARTE.md) | Le monde : régions, villes, routes, terrain, technique, contrôle qualité |
| [`donnees/carte_orrevane.json`](donnees/carte_orrevane.json) | Positions calculées de tout ce qui est cité ici (villes, routes, donjons, lieux, fissure) |
| [`images/carte_orrevane.png`](images/carte_orrevane.png), [`images/carte_lieux.png`](images/carte_lieux.png) | Les deux cartes |
| [`QUESTIONS_REPONSES.md`](QUESTIONS_REPONSES.md) | Les mots exacts du créateur : ils gagnent toujours en cas de doute |

---

## Sommaire

0. [À lire d'abord](#0-à-lire-dabord) · 1. [L'âme du jeu](#1-lâme-du-jeu) · 2. [Ce qui est remplacé](#2-ce-qui-est-remplacé) · 3. [La vérité du monde](#3-la-vérité-du-monde) · 4. [L'ouverture](#4-louverture--4-minutes) · 5. [L'histoire](#5-lhistoire-du-premier-continent) · 6. [Les factions et les devises](#6-les-factions-et-les-devises) · 7. [Les villes](#7-les-villes) · 8. [Les trois bâtiments géants](#8-les-trois-bâtiments-géants) · 9. [Les 40 grands rôles](#9-les-40-grands-rôles) · 10. [La marque, les voies, les classes](#10-la-marque-les-voies-les-classes) · 11. [La progression](#11-la-progression--le-corps-la-main-le-nom-r57) · 12. [Les secrets](#12-les-secrets-et-les-quêtes-rares) · 13. [Combat, monstres, donjons](#13-combat-monstres-boss-donjons) · 14. [Mort, PvP, crime](#14-mort-combat-entre-joueurs-crime) · 15. [Objets et artisanat](#15-objets-et-artisanat) · 16. [Économie](#16-économie) · 17. [Vivre ensemble](#17-vivre-ensemble) · 18. [Quêtes et habitants](#18-quêtes-guidage-et-habitants) · 19. [Les grands moments](#19-les-grands-moments-du-monde) · 20. [Style, interface, son, textes](#20-style-interface-son-textes) · 21. [Argent réel et règles Roblox](#21-argent-réel-et-règles-roblox) · 22. [La matrice des liens](#22-la-matrice-des-liens) · 23. [Les deux premières heures](#23-les-deux-premières-heures-minute-par-minute) · 24. [L'architecture technique](#24-larchitecture-technique) · 25. [Le travail dans l'ordre](#25-le-travail-dans-lordre) · 26. [Risques et garde-fous](#26-risques-et-garde-fous) · 27. [Lexique](#27-lexique-français--anglais)

---

## 0. À lire d'abord

### 0.1 Deux marques dans le texte
- **[R21]** : décision du créateur, réponse n° 21 du questionnaire. On ne la change pas sans lui demander.
- **[P3]** : proposition n° 3, faite pour relier ses réponses entre elles. Elle est appliquée **par défaut** ; le créateur peut la changer. La liste est juste en dessous.

### 0.2 Les propositions à valider par le créateur

| N° | Proposition par défaut | Où |
|---|---|---|
| **P1** | Un thème central, « **réparer ou laisser partir** », et une loi du monde : « tout peut se réparer, mais quelqu'un paie » | §1 |
| **P2** | Dans l'ouverture, le joueur allume une lanterne **pour quelqu'un qui lui manque** ; son choix revient à la toute fin | §3, §4, §5 |
| **P3** | **Le Tour des Feux** : comme les apprentis d'autrefois, le joueur va de ville en ville apprendre neuf façons de tremper le métal. C'est la colonne vertébrale de l'histoire et de l'artisanat | §5, §15 |
| **P4** | **Les Apaisés** : des marqués revenus de la cathédrale, main bandée, sourire calme, souvenirs en moins. Ils sont de plus en plus nombreux dans les rues | §3 |
| **P5** | Pourquoi on revient après la mort : le sceau refuse de perdre ses morceaux. **Ceux qui n'ont plus de marque meurent pour de vrai** (d'où la mort définitive de Haldren) | §3, §14 |
| **P6** | Les noms nouveaux : le Primat **Séverin**, sa fille **Ysaline**, la Commandante **Brune Estoc**, la Khane **Ouldane**, les villes **Selvent** (steppe) et **Feuillancre** (jungle), le camp **Dernier-Feu**, et « **la Fêlure** » comme nom de la fissure d'or | partout |
| **P7** | Les devises 4 à 7, et la septième gravée dans la main fermée du colosse tombé, au village de départ | §6 |
| **P8** | L'ordre des chapitres et ce que chacun ouvre. Deux régions pour le chapitre 7, car il y a dix régions pour huit chapitres et un prologue | §5 |
| **P9** | Le carnet d'Ysaline : sept pages cachées, une par région, qui enrichissent la scène finale | §3, §5 |
| **P10** | Mort : aucune perte avant le niveau 5 ; en PvP pas de perte d'expérience, 10 % d'usure sur ce qui reste, une pile compte pour un objet | §14 |
| **P11** | Sept rangs à la Tour : bois, fer, bronze, argent, ivoire, azur, or | §8 |
| **P12** | La Tour a **plus d'étages dedans que dehors** : les étages loués aux guildes sont des lieux privés qui s'ajoutent aux treize étages publics | §8, §17 |
| **P13** | La liste des 15 classes de départ, leur voie, et le nom de leurs deux évolutions | §10 |
| **P14** | Quêtes rares : un « actif régulier » joue au moins 3 jours différents sur 14 ; sous 50 actifs, une quête par semaine reste possible | §12 |
| **P15** | Livre de classe dans une quête rare : 1 chance sur 20, dont 90 % rare, 9 % épique, 1 % légendaire (à simuler) | §12 |
| **P16** | Les chiffres du chemin du Revenant | §12 |
| **P17** | Renommer les serveurs : « Reflets » au lieu d'« Éclats », car un éclat est maintenant un morceau du sceau | §2 |
| **P18** | Un joueur sans guilde dort au dortoir de la Tour ou à l'auberge, et garde un coffre par ville | §17 |
| **P19** | Les événements de ville et les chantiers ont **un seul résultat pour tous les serveurs** : le monde est vraiment commun | §19 |
| **P20** | Le premier grand chantier des joueurs est le **Pas des Roseaux**, la route directe entre le Val d'Aube et le marais | §17 |
| **P21** | Livre rare acheté en Robux : choisi (jamais au hasard), lié au joueur, et trouvable aussi en jouant | §21 |
| **P22** | Les animations d'ouverture ont une version longue et une version courte ; en combat, toujours la courte | §20 |
| **P23** | La refonte garde la mémoire : une arme faite avec une arme fondue hérite d'une ligne de son histoire | §15 |
| **P24** | Les trois bâtiments géants et les donjons sont des lieux Roblox séparés, reliés par des portes ; le continent n'a que leur extérieur allégé | §8, carte |
| **P25** | Avant la fin du continent : pas de test public, mais le créateur valide chaque étape lui-même, et peut inviter jusqu'à 10 amis (permis par Roblox) | §25 |
| **P26** | Le choix final le plus fréquent chez les joueurs devient l'histoire officielle du continent 2 | §5 |
| **P27** | **Pourquoi le sceau a été brisé** : ce qu'il réparait ne changeait plus jamais (le Village arrêté) | §3, §5 |
| **P28** | Ysaline est morte en suivant les conseils de la voix ; le colosse du début voulait **protéger**, pas écraser | §3, §4 |
| **P29** | Le soupçon et le joueur démasqué ; la septième devise demande la confiance de deux autres joueurs | §6 |
| **P30** | Le nombre affiché à la fin de l'ouverture est le vrai nombre de joueurs | §4 |
| **P31** | Garde-fous du combat entre joueurs : écart de niveau, protection à l'arrivée, déconnexion ; mourir ne coûte plus d'écus | §14 |
| **P32** | Cinq continents en tout, et ce que chacun révèle | §3 |
| **P33** | Les chiffres de l'atelier : amélioration sûre jusqu'à +5 puis risquée, un PNJ ne répare pas au-delà de 70 %, une fonte rend 30 à 50 % | §15 |
| **P34** | Les limites sociales : deux apprentis par maître, deux lieux tenus par guilde, événement mondial réussi si 60 % des serveurs réussissent | §17, §19 |

### 0.3 Règles pour la session principale
1. Lis `docs/regles_de_travail.md`, `docs/REPRISE_SESSION_LOCALE.md`, ce document, puis `REFONTE_CARTE.md`, avant de modifier quoi que ce soit.
2. Travaille sur une **copie de la place**. « Ne publie aucune modification en production sans autorisation. » « Ne supprime pas les lieux, assets et systèmes existants sans justification. » (mots du créateur)
3. **Les données avant le code** (`src/shared/data`), les chiffres d'équilibrage dans `simulations/params.json`, les textes dans `Strings.lua` et `StringsEn.lua`, jamais dans un script.
4. Une fonction nouvelle = un drapeau dans `ServerConfig.features`, coupé par défaut, allumé après validation dans Studio.
5. **Aucune fonction isolée.** Avant de coder, remplis sa ligne dans la matrice (§22) : au moins trois liens avec d'autres systèmes. Après, le test `tests/Liens.spec.lua` (§22.3) doit passer.
6. Montre une capture après chaque étape visible. Dis ce qui n'a pas été vérifié.
7. **La vérité du monde (§3) est un secret d'auteur.** Aucun texte de jeu, succès, notes de mise à jour ou identifiant visible ne doit la révéler avant l'heure.
8. Travaille région par région, avec la même qualité, dans l'ordre du §25. Une petite zone parfaite vaut mieux que dix moyennes.
9. Quand un ancien document contredit celui-ci, le nouveau gagne, et tu ajoutes « remplacé par le plan directeur » en tête de l'ancien.
10. Tiens `docs/journal.md` à jour et enregistre souvent.

---

## 1. L'âme du jeu

### 1.1 La promesse
> **Tu vis dans un anime, et tout ce qui compte y a été fait de la main de quelqu'un.**

Trois piliers [R1, R2] :
1. **Vivre de ses mains** : les armes, armures et potions viennent des joueurs, et le nom de l'artisan reste sur l'objet pour toujours.
2. **Vivre dans un anime** : un grand monde lumineux, des combats qui claquent, une histoire qui serre le cœur.
3. **Des secrets rien qu'à toi** : des quêtes et des classes que presque personne ne trouvera, et que personne ne pourra copier sur une vidéo.

Pour 13 ans et plus, sérieux, **sans sang ni horreur** [R4]. L'esprit vient de Sword Art Online, Overgeared, Solo Leveling, Albion Online, Frieren et Zelda ; aucun nom, lieu ou personnage n'est copié [R3].

### 1.2 Le ton : beau dehors, triste dessous [R5]
Le monde est doré, paisible, accueillant. On découvre peu à peu ce que cette beauté coûte. Règle d'écriture : **une scène triste se passe toujours dans un bel endroit**, et on ne montre jamais la violence, on montre ce qu'elle a laissé (une chaise vide, une bougie de trop, une main bandée).

### 1.3 Le thème : réparer ou laisser partir [P1]
Toutes les réponses du créateur racontent la même chose : un sceau brisé qui veut redevenir entier, un père qui veut réparer la mort de sa fille, un maître qui a fini par l'accepter, un équipement qu'on répare sans fin, un joueur qui choisira de réparer ou non. Ce thème est la clé de chaque décision :

- **Une seule question** traverse le jeu : *qu'est-ce que tu refuses de perdre ?* Elle est posée à la minute 1 (la lanterne), elle est reposée à la fin.
- **Une loi du monde** : *tout peut se réparer, mais quelqu'un paie.*

| La loi « quelqu'un paie » | Dans l'histoire | Dans les systèmes |
|---|---|---|
| La mort | le sceau te ramène, à son prix | 33 % d'un niveau d'expérience et 10 % d'usure |
| L'objet cassé | Haldren répare, il ne remplace jamais | une réparation coûte des écus et le travail d'un artisan |
| Le puits à sec | l'eau rendue à la steppe manque au désert | un prix baisse ici, il monte ailleurs |
| La grande amélioration | on peut trop vouloir | le pari de forge peut échouer |
| Le pont effondré | personne ne le refera à ta place | les grands chantiers demandent l'effort de tous |
| La fille du Primat | des milliers de gens paieraient pour elle | le choix final |

### 1.4 Le centre de tout : la marque d'or
Un éclat du sceau est planté dans la paume du joueur [R14]. Cette marque est le point où tout se rejoint. **Si une fonction ne passe pas par la marque, c'est qu'il lui manque un lien.**

```text
                         HISTOIRE  (un morceau du sceau, une voix)
                             |
   SECRETS (elle s'éclaire)  |   MORT (elle te ramène)
                        \    |    /
   VOIES (elle voit) ---  LA MARQUE  --- MENU (elle ouvre les interfaces)
                        /    |    \
   CORPS, MAIN, NOM         |     REGARD DES GENS (ville par ville)
   (elle grandit)           |
                    FACTIONS (tout le monde la veut)
```

### 1.5 L'identité visuelle : la fêlure d'or [R6, R8, R11]
Matières réalistes, lumière d'anime, **ivoire et or**. L'image qui résume tout : une chose claire et belle, fêlée, dont la fêlure brille. Le ciel est fêlé, la cloche du village est fêlée, le sceau est fêlé, les gens aussi. **L'or a un seul sens dans tout le jeu : « le sceau est passé par ici ».** On ne le voit donc que sur la Fêlure, les marques, les messages de la voix, les secrets et les objets légendaires. Partout ailleurs : ivoire, pierre, bois, encre (voir §20).

### 1.6 Le test d'une bonne idée
Avant d'ajouter quoi que ce soit, trois questions. Deux « oui » au minimum :
1. Est-ce qu'un joueur en a besoin d'un **autre joueur** ?
2. Est-ce que ça donne envie **d'aller quelque part** ?
3. Est-ce que ça parle de **réparer ou laisser partir** ?

---

## 2. Ce qui est remplacé

| Avant (code ou documents) | Maintenant | Fichiers à reprendre |
|---|---|---|
| Le joueur est un Revenant, comme tout le monde | Un simple habitant [R13] ; Revenant devient un chemin secret [R19] | `bible_monde.md`, `StoryChapters`, `MainQuestData`, `DialogueTrees`, `NpcLines`, espèces dont le nom contient « revenant » (changer le nom affiché, garder l'identifiant) |
| Départ à Anse-aux-Mouettes, cinématique avec le slime Gélatin | Départ au **Val d'Aube**, ouverture du ciel brisé [R17, R21, R49] | `CinematicData`, `TutorialData`, `MainQuestData`, champ `introSeen` |
| 6 à 8 chapitres sur la Rupture (Brume-Noire, Col Noir, Sablerune…) | 8 chapitres réécrits autour du Primat et des marques [R26] | `StoryChapters`, `docs/histoire_principale.md` ; les boss et les lieux sont recyclés (§13) |
| 9 régions, continent de 60 km de **rayon** | 10 régions dessinées, continent de 60 km de **large** [R45, R46, R53] | voir `REFONTE_CARTE.md` |
| Devise « Ce qui est forgé reste » pour tous | Une devise par faction [R10, R111] | `docs/batiments/cathedrale.md`, textes |
| Factions : six, dont les Compagnies Libres | Trois au jour, trois cachées [R31] ; les Compagnies Libres rejoignent les **Lames d'Azur** | `bible_monde.md` §4 |
| Mort douce : ni objet ni niveau perdu, 2 % d'écus | 33 % / 10 % / 20 %, niveau perdable dès 100 [R16, R105] | `DeathPenalty`, `DeathFlow`, `DeathService` |
| PvP seulement par duel accepté | PvP selon la zone [R77] ; les duels restent pour l'arène de la Tour | `DuelRules`, `ArenaConfig`, `pvp_optionnel.md` |
| Les monstres ordinaires ne lâchent pas d'équipement | Moitié joueurs, moitié monstres, les pièces d'artisans étant meilleures [R69] | `Loot`, `LootTuning`, `butin_correction.md` |
| Une quête rare par semaine pour 50 joueurs | Trois au maximum [R36] | `simulations/params.json`, `docs/classes.md` |
| Palier tous les 100 niveaux : bonus de stats | Un choix d'évolution de classe [R60] | `ProgressionData`, `Stats` |
| Maison personnelle | Étage de guilde à la Tour [R82] ; le code et les 33 meubles sont réutilisés | `HouseData`, `HousePlan`, `HouseService` |
| Forge en un bouton | Des choix en cinq gestes, avec de grandes animations [R71] | `ForgeService`, `Smithing`, `ForgePage` |
| Public 16 ans et plus | 13 ans et plus [R4] | documents, questionnaire Roblox (§21) |
| « Aucune classe à vendre contre des Robux » | Un livre de classe **rare** peut s'acheter, très cher [R114] | `monetisation_ethique.md`, `MonetisationData`, `design_systemes.md` §11.1 |
| Serveurs appelés « Éclats » | « Reflets » [P17] | `bible_monde.md` §2.1, textes |
| Parchemin et cuir | Ivoire et or [R8, R97] | `Theme.lua`, `bible_ui.md` |
| Arbre-Monde et Épée du Titan sur la carte | Réservés aux continents suivants [R48] | `docs/carte/`, repères 3D gardés de côté |
| Limite de terrain de ±32 000 studs, monde coupé en 8 lieux | Limite officielle ±128 000 studs : **un seul lieu suffit** pour le continent | `docs/carte/rapport_echelle.md` (erreur d'unité : ce sont des cases de 4 studs) |

**Ce qu'on garde tel quel** : les règles de sauvegarde, l'anti-triche, le marché par ville et ses taxes, les 63 classes en réserve, les 285 espèces en réserve, les 12 boss, les 16 quêtes secondaires, les voix, les 2 294 matériaux, les gemmes et runes, les montures, le hub `GameEvents`, les 645 modèles de décor, les trois bâtiments géants.

---

## 3. La vérité du monde

> **Secret d'auteur.** Rien de cette partie n'apparaît dans un texte de jeu avant le moment prévu en §3.7. Même les noms de fichiers visibles par le client (sons, images, identifiants de scène) restent neutres.

### 3.1 Ce que tout le monde croit
Il y a mille ans, à l'Âge des Sceaux, les Premiers Forgerons gardaient trois Sceaux : la Forge, le Pacte et la Vie. Une guerre les a perdus. C'est ce qu'enseignent les livres de la Bibliothèque et les prêcheurs de la cathédrale.

### 3.2 Ce qui s'est vraiment passé
1. **Il n'y a jamais eu qu'un seul sceau, à trois faces.** Il réparait tout : les ponts, les corps, les villes.
2. **Ce qui était réparé ne changeait plus.** Plus de mort, mais plus de naissance, plus d'enfant qui grandit. Le *Village arrêté* des Confins est resté figé à cet instant.
3. **Le Premier Forgeron a brisé le sceau exprès** et a caché les morceaux dans des familles ordinaires, pour que personne ne tienne jamais tout [R18].
4. **Le sceau est vivant.** Il veut redevenir entier. C'est lui, la voix [R92].

### 3.3 Trois personnes et une cloche fêlée
- **Séverin** était veilleur du Val d'Aube : il gardait le feu du village et parlait aux enterrements. Son meilleur ami était **Maître Haldren**, le forgeron.
- **Ysaline**, la fille de Séverin, 17 ans, était l'apprentie de Haldren. Vive, drôle, gauchère, incapable de laisser une chose cassée.
- Haldren portait un éclat éveillé depuis longtemps. À force de travailler près de lui, Ysaline s'est mise à entendre la voix.
- **Il y a douze ans, la nuit de la Fête des Lueurs**, la cloche du village était fêlée. Ysaline a voulu la refondre seule, en cachette, pour faire une surprise. La voix lui disait comment faire. Le feu a pris. Haldren est arrivé trop tard.
- Séverin a demandé à la voix de la lui rendre. Elle a répondu : « *Rends-nous entiers.* »
- Alors, dans sa propre maison (la *Ferme brûlée des Sorel*, son nom de famille, jamais prononcé avant le chapitre 6), il a **arraché la marque de son ami** pour commencer. La main de Haldren est restée brûlée [R91]. Ils ne se sont plus jamais parlé.
- Séverin est devenu prêtre, puis **Primat**. Un vrai bon Primat : il a fait ouvrir des hospices, creuser des puits, nourrir des villes. Tout le monde l'aime, et tout le monde a raison [R35].

**Le jeu ne doit jamais le présenter comme un méchant.** C'est un père qui n'a pas su éteindre la lumière.

### 3.4 La nuit où le ciel s'est fêlé
Douze ans plus tard, jour pour jour, Séverin réveille le **Cœur**, le plus gros morceau du sceau, enchaîné sous la cathédrale (Fosse du Silence). Il appelle tous les autres. Le ciel se fend depuis l'endroit où Ysaline est morte, au-dessus du Val d'Aube, jusqu'à la cathédrale, au nord.

> **Un indice sous les yeux de tous, dès la première minute** : sur la carte, la **Fêlure** est une ligne qui relie le village de départ au dernier donjon. Personne ne demande pourquoi elle commence là.

- Les éclats semblent tomber au hasard. En fait, ils rejoignent ceux qui en portaient déjà un, endormi depuis mille ans : tous les joueurs [R18, R21].
- Le **colosse** qui tombe n'attaque pas. C'est un gardien des porteurs, envoyé par le Premier Forgeron. Il tombe **les bras ouverts**, pour couvrir les gens. Le joueur le frappe parce qu'il ne peut pas le savoir. Au *Jardin des Idoles* (jungle), les mêmes colosses sont encore debout, bras ouverts.

### 3.5 Les Apaisés [P4]
La cathédrale propose aux marqués un **pèlerinage**, dans de belles voitures blanches. Ils en reviennent reposés, souriants, la main bandée. Ils ont oublié la nuit de la fête. Ils n'ont plus d'éclat, et il leur manque quelque chose qu'ils ne savent pas nommer.

- Ce sont des habitants ordinaires, connus du joueur, qui changent un par un.
- Ils ne sont **pas** inquiétants : pas d'yeux blancs, pas de voix étrange. Ils sont gentils et un peu vides. C'est ce qui serre le cœur.
- Leur nombre grandit avec l'histoire : quelques-uns au chapitre 2, une rue entière au chapitre 6. Affichage propre à chaque joueur (§24.3).

### 3.6 Trois lois du monde qui expliquent trois règles du jeu

| Règle du jeu | Pourquoi, dans le monde |
|---|---|
| **On revient après la mort** | Le sceau refuse de perdre un morceau de lui-même. Il ramène le porteur et prend son prix. **Ceux qui n'ont pas ou plus de marque meurent pour toujours** [P5] : Ysaline, Haldren |
| **Seul un artisan joueur répare entièrement un bel objet** [R113] | Parce qu'il est marqué. Sa réparation laisse un mince **fil d'or mat** dans l'objet. Un PNJ répare à l'étain, et la fissure reste |
| **L'or est rare et précieux** [R100] | L'or qui brille n'est pas du métal, c'est du sceau |

**Le détail à ne pas rater** : tout ce que Haldren répare porte des coutures **d'étain, grises**. Il refuse l'or. Dans son atelier, une seule chose est réparée à l'or, posée haut, sans explication : une petite tasse d'enfant.

### 3.7 L'échelle des révélations

| Quand | Ce que le joueur apprend | Ce qu'il ne doit pas encore savoir |
|---|---|---|
| Ouverture | Une voix l'a sauvé | À qui elle est |
| Prologue | D'autres gens sont marqués, la marque attire des gens importants | Pourquoi Haldren évite d'en parler |
| Ch. 1 | Des marqués ont peur des voitures blanches, sans savoir dire pourquoi | Ce qu'on fait aux marqués là-haut |
| Ch. 2 | Ils reviennent changés | Comment on retire une marque |
| Ch. 3 | Une morte nommée **Ysaline** ; la brûlure des Apaisés est celle de Haldren | Qui elle était |
| Ch. 4 | Le Primat fait vraiment le bien | Ce que ce bien coûte ailleurs |
| Ch. 5 | Son propre nom est écrit dans un registre de mille ans : la marque était déjà en lui | Qui a écrit ce registre |
| Ch. 6 | **Haldren raconte tout** : Ysaline, la cloche, l'ami perdu | Que la voix a promis de la rendre |
| Ch. 7 | La voix ment par silence ; Haldren meurt à la place du joueur | Que la voix **est** le sceau |
| Ch. 8 | La voix a parlé au Primat aussi ; ils ont été utilisés tous les deux | D'où vient le sceau et pourquoi il a été brisé |
| Continents 2 à 5 | 2 : qui a caché les morceaux. 3 : ce que faisait le sceau entier. 4 : le Premier Forgeron l'a brisé exprès. 5 : le dernier choix [R23] | |

À la fin du continent 1, le joueur **soupçonne** ce qu'est la voix. Elle ne le dira qu'au dernier continent [R12].

### 3.8 Comment écrire la voix
Règles : elle **ne ment jamais**, elle **ne dit jamais tout**, elle n'explique rien, elle ne se nomme pas, elle ne prononce **jamais** le mot « sceau ». Phrases courtes. Elle dit « tu » dans l'ouverture, puis « **nous** » à partir du chapitre 2, sans que personne le fasse remarquer.

| Moment | Ligne |
|---|---|
| Ouverture | « Pas toi. Pas maintenant. Ferme la main. » |
| Première mort | « Reviens. Tu ne peux pas finir ici. » |
| Ch. 1, près des enfants cachés | « Ils sont plusieurs, ici. Approche-toi d'eux. » |
| Ch. 2 | « Une lumière s'est éteinte. Elle nous manque. » |
| Ch. 3 | « Ne les écoute pas. Les morts ne savent pas ce qu'ils veulent. » |
| Ch. 4 | « Prends la corne. Elle est à nous depuis longtemps. » |
| Ch. 5, devant le registre | « Ton nom était là avant toi. C'est bien. » |
| Ch. 6, quand Haldren parle | « Il ne t'a pas tout dit. » (c'est vrai) |
| Ch. 7, à la forge | « Mets tout. Plus il y en a, moins ça fait mal. » |
| Ch. 8 | « Laisse-nous redevenir un. » |
| Dernière tentation | « Pour qui, cette lanterne ? Nous pouvons. » selon le ruban choisi à la première minute |

**Le symbole du jeu suit le même plan** [R11] : le sceau brisé en trois se referme un peu à chaque chapitre, sur l'écran titre et dans le journal. Le joueur y voit sa progression. Au dernier choix, il comprend que c'était celle de la voix.

---

## 4. L'ouverture : 4 minutes

Objectif : à la fin, le joueur sait bouger, courir, esquiver et frapper, il a peur, il a souri, et il veut savoir à qui est la voix [R17, R21, R22].

| Temps | On voit | On joue | On apprend | Son |
|---|---|---|---|---|
| 0:00 | Noir. Une phrase en ivoire : « *Pour qui allumes-tu ta lueur, cette année ?* » | rien | | le feu, des rires au loin |
| 0:10 | Le Val d'Aube au crépuscule. Guirlandes, tables, enfants. La cloche fêlée domine la place | on marche vers la forge | se déplacer, regarder | thème du village, vielle et flûte |
| 0:40 | **Haldren** répare une lanterne, couture grise. Il te la tend sans lever les yeux : « Elle éclaire. C'est tout ce qu'on lui demande. » | on prend la lanterne | interagir | marteau, braise |
| 1:00 | Quatre rubans (aucun nom à taper) : *quelqu'un de ma famille · un ami · un animal · quelqu'un que je n'ai pas encore perdu* | **on choisit** [P2] | choisir une réponse | |
| 1:20 | On l'allume, elle monte avec des centaines d'autres. Nils, 11 ans, court autour de toi | on lâche la lanterne | | chœur d'enfants, puis la cloche fêlée : une note fausse et belle |
| 1:45 | *(filmé)* Le silence. Toutes les lanternes s'éteignent d'un coup. **Une ligne d'or traverse le ciel**, du village vers le nord | | | plus un son, puis un craquement très grave |
| 2:00 | Les éclats pleuvent. Les gens courent | on court, on se glisse, on esquive | courir, esquiver | percussions, thème principal inquiet |
| 2:30 | Nils est coincé sous un étal | on soulève, on le pousse à l'abri | action maintenue | |
| 2:50 | *(filmé)* Une ombre couvre la place. **Le colosse tombe**, immense, bras ouverts | | | souffle, tout tremble |
| 3:05 | **Le temps s'arrête.** Gris partout, sauf l'or. Une main géante est à deux mètres. Un éclat flotte, tourne, et **traverse ta paume** | on peut encore tourner la tête | | un seul battement de cœur |
| 3:20 | La voix : « *Pas toi. Pas maintenant. Ferme la main.* » | **on maintient pour fermer la main** | la marque | la voix, tout près |
| 3:30 | La marque s'allume. Le temps repart | **on frappe** | attaquer | le thème éclate |
| 3:40 | *(filmé)* Le colosse est rejeté sur la colline. Sa main se referme en touchant le sol | | | |
| 3:50 | Silence. Des points d'or s'allument partout dans la vallée, puis au loin. Texte : « *Cette nuit-là, 12 408 personnes furent marquées. Tu es la 12 409ᵉ.* » (**le vrai nombre de joueurs**) | | | |
| 4:05 | Titre **ORREVANE**, le sceau brisé en trois | | | dernière note de la cloche |
| 4:15 | Le matin. De la cendre dorée. Haldren bande ta main. Il regarde la marque une seconde de trop | on se lève | l'histoire commence | oiseaux |

### Règles de fabrication
- La scène se joue **dans le vrai village**, sans changement de lieu, et **chez le joueur seulement** : les autres ne voient rien, le serveur le protège pendant ce temps (`playerInvulnerable`, déjà prévu dans `CinematicData`).
- Le joueur garde la main sauf pendant trois moments filmés de 15 secondes au plus. Aucun texte de tutoriel plein écran : une petite icône de geste, puis elle disparaît.
- **Le compteur est réel** : un nombre partagé entre tous les serveurs (`WorldStateService`, §24). S'il ne répond pas, on affiche la phrase sans nombre.
- On peut passer la scène seulement si on l'a déjà vue (`introSeen`). Le choix de la lanterne reste obligatoire : il sert à la fin.
- Version calme pour les joueurs sensibles (`AccessibilityData`) : pas de secousse, pas d'éclair, même histoire.
- Si le joueur quitte au milieu, il reprend au début de la scène.
- Le colosse est **`golem_livre_rose`, `golem_pierre_bleu` ou un modèle dédié** : mêmes proportions que les statues du Jardin des Idoles. Il reste couché sur la colline pour toujours (Colosse tombé, −100, 7 450) ; c'est le premier repère du jeu.
- L'ouverture remplace l'arrivée avec Gélatin. Le slime garde un rôle : c'est la première créature qu'on combat, le lendemain matin.

---

## 5. L'histoire du premier continent

### 5.1 La colonne vertébrale : le Tour des Feux [P3]
Autrefois, un apprenti partait de ville en ville apprendre, chez chaque maître, une nouvelle façon de tremper le métal. On appelait ça **le Tour des Feux** : neuf feux. Haldren donne au joueur un vieux **livret de compagnon** où chaque maître met sa trace. La première page, arrachée, portait un nom.

Le joueur avance donc pour deux raisons à la fois : il **apprend un métier** (jeu) et il **enquête sur les marques** (histoire).

> **Ce qu'il découvre au chapitre 6 : ce livret était celui d'Ysaline.** Elle avait fait sept feux sur neuf. Depuis le début, il marche dans ses pas. À partir du chapitre 7, il va là où elle n'est jamais allée.

| Feu | Bain de trempe | Où | Qui l'enseigne | Ysaline y est passée |
|---|---|---|---|---|
| 1 | Eau de source | Val d'Aube | Maître Haldren | oui |
| 2 | Sève | Hautépine | Bûcheron Maëlis | oui |
| 3 | Eau de mer | Anse-aux-Mouettes | Forgeron Dagur | oui |
| 4 | Vase noire | Croquevase | Apothicaire Ysmé | oui |
| 5 | Vent | Selvent | Khane Ouldane | oui |
| 6 | Sable | Cantelame | Archiviste Mina | oui |
| 7 | Neige | Refuge des Trois-Feux | Haldren | oui, son préféré |
| 8 | Feu vivant | Brasillon | Forge-maître Kolven | **non** |
| 9 | Le vide | Enclume Fendue | **personne** : Haldren est mort, on est seul | non |

**Lien avec le jeu** : chaque feu est une vraie technique de forge (§15.4), utilisable aussitôt, et enseignable plus tard à un apprenti joueur (§17).

**Les sept pages du carnet [P9]** : la coutume veut que l'apprenti laisse une page dessinée à chaque maître. Ysaline en a laissé sept, une par feu appris. Celles de Haldren (eau et neige) restent trouvables dans sa forge après sa mort. Elles ne sont jamais dans les quêtes : il faut **devenir ami** avec chaque maître (§18.4). Chaque page est drôle, vivante, un peu mal dessinée. Le joueur s'attache à elle avant de savoir qu'elle est morte. Celui qui a les sept vit une scène finale plus longue.

### 5.2 Règles communes à tous les chapitres
1. Une région, un donjon, un choix, un feu, une chose qui s'ouvre [R25, R26, R28, R94] ; et une page cachée tant qu'Ysaline est passée par là.
2. **L'histoire se joue seul** ; un ami peut aider dans les combats [R24]. Aucune quête d'histoire ne demande un groupe.
3. Une quête d'histoire dure 10 à 25 minutes et mélange au moins deux gestes différents. **Jamais deux quêtes « tue 10 » à la suite.**
4. Entre deux chapitres, on repasse chez Haldren, dans sa forge : même table, même feu, une petite chose qui a changé. Au chapitre 6, la forge est froide. Après le chapitre 7, c'est la tienne.
5. L'histoire ne donne qu'une partie de l'expérience (réglage de départ proposé : un quart, à simuler). Le reste vient de la vie dans le monde [R59]. Entre deux chapitres, une phrase de Haldren donne envie d'aller vivre : « Reviens quand tes mains sauront. »
6. Un choix n'est **jamais** « gentil ou méchant ». Les deux options coûtent quelque chose à quelqu'un. Le jeu ne dit pas laquelle est la bonne.
7. Quand un chapitre finit, une **branche** de la Fêlure se referme dans le ciel du joueur, et le symbole du jeu se répare un peu (8 branches dans le JSON, clé `fissure`). **Le tronc reste ouvert** jusqu'au choix final. Ensuite, les événements du §19 rouvrent la Fêlure pour tout le monde, le temps de l'événement.

**Format** : garder `StoryChapters` (mêmes champs, répliques de 160 caractères au plus). Ajouter les types d'objectif `choice`, `interact`, `escort`, `clue`, `dungeon`, `project`. Identifiants proposés : `c0_01` à `c8_12`. Les anciens `ch1` à `ch8` sont archivés, pas effacés.

### 5.3 Vue d'ensemble

| Ch. | Titre | Région, ville | Niveaux | Heures de jeu cumulées | Donjon et boss | Ce qui s'ouvre |
|---|---|---|---|---|---|---|
| 0 | La nuit où le ciel s'est fêlé | Val d'Aube, Brèchemoulin | 1 à 20 | 0 à 2 h 30 | La Cave qui respire, *le Dormeur* | forge, cuisine, marché, classe, mule |
| 1 | Ce que la brume garde | Marches Sylvestres, Hautépine | 20 à 30 | à 5 h | Souterrains de la Sylve, *Cerf Blanc des Brumes* | la Tour, la carte de guilde, les contrats, l'équipe, les factions publiques |
| 2 | La marée ne rend pas tout | Côte des Brisants, Port-de-Mareval | 30 à 42 | à 11 h | Galeries du Phare, *Vieux Crabe-Roi* | passeurs, boutiques à louer, contrats entre joueurs, pêche en mer |
| 3 | Ceux qu'on n'a pas enterrés | Basses-Fanges, Croquevase | 42 à 58 | à 20 h | Marais des Noyés, *Mère des Noyés* | faction secrète, enquêtes, marché des informations, haute alchimie |
| 4 | Le serment du vent | Steppes d'Ocre, Selvent | 58 à 75 | à 34 h | Kourgane du Premier Khan, *Le Porte-Soleil* | étage de guilde, lieux à tenir, grands chantiers, montures rapides |
| 5 | Le désert n'oublie rien | Mer de Sable, Cantelame, Bibliothèque | 75 à 100 | à 59 h | Archives Ensablées, *Archiviste Desséché* | Réserve interdite, gravure, **évolution de classe** (niveau 100) |
| 6 | La main brûlée | Couronne Blanche, Vigile-sur-Neige | 100 à 125 | à 91 h | Col Gelé, *Gardien du Col Glacé* | hospice et cloître de la cathédrale, runes, grande réparation des objets rares |
| 7 | L'atelier sous la montagne | Verte Démesure puis Terres de Braise | 125 à 165 | à 160 h | Temple-Colosse, *Le Dernier Colosse* ; Faille d'Ardent, *Cendrier Premier* | maître forgeron, chefs-d'œuvre, paris risqués, Porte de Braise |
| 8 | Ce qui tombe a droit au repos | Confins Brisés puis cathédrale | 165 à 200 | à 237 h | Enclume Fendue, *Souvenir du Premier Forgeron* ; crypte, *Le Garde aux trois couronnes* | nef, prison, crypte, **fin du continent**, évolution du niveau 200 |

(Heures calculées avec la courbe actuelle, accélérée au début : niveau 20 en 2 h 30 [R58].)

### 5.4 Prologue : La nuit où le ciel s'est fêlé
**La question** : qu'est-ce qu'on fait le lendemain ? **Réponse du jeu** : on répare, ensemble, avec ses mains.

| Quête | Ce qu'on fait | Objectifs | Ce que ça apprend |
|---|---|---|---|
| `c0_01` La main bandée | Haldren soigne ta main. Aider trois voisins. 31 marqués dans le village, dont Nils et toi | talk, interact | parler, regarder, la marque |
| `c0_02` Le métal du colosse | Ramasser des éclats du géant, chasser les slimes attirés, **forger ta première arme et lui donner un nom** | gather, kill, craft | premier feu : l'eau |
| `c0_03` Le pain d'abord | Cuisiner la soupe avec Doyenne Odile et **la manger à table avec tout le village** | gather, craft, interact | cuisine, repas partagé |
| `c0_04` Trois toits | Réparer trois maisons : donner du bois, de la pierre ou du travail | project | un petit chantier, le monde change |
| `c0_05` La charrette de Nell | Escorter la farine sur la Route du Festival, vendre à Brèchemoulin | escort, deliver | marché, prix, route |
| `c0_06` La cave qui respire | Meunière Jorna entend respirer sous son moulin | reach, dungeon | premier donjon |
| `c0_07` Le Dormeur | Une bête énorme, tranquille, réveillée par les éclats | choice | **premier choix** |
| `c0_08` Le premier livre | Après avoir tout essayé, choisir son livre de classe. Haldren donne le livret du Tour des Feux | talk, choice | classe, voie, marque |
| `c0_09` La lumière dans ta main | La marque chauffe la nuit. **Un petit secret rien qu'à toi** (six variantes, tirées de l'identité du joueur) | clue | les secrets existent |
| `c0_10` La route de la capitale | Mule de Nell, Tour de Haute-Garde, première vue sur Auréval, la Tour et la Fêlure. À la porte, on **inscrit les marqués** | reach, interact | montures, capitale |

- **Choix, le Dormeur** : *le tuer* (le moulin tourne dès ce soir, bon butin) ou *le laisser partir* (Jorna perd sa cave et une semaine de farine).
- **Fin du prologue** : dans une belle avenue d'Auréval, un immense portrait du Primat, des fleurs dessous. Une voiture blanche passe. À l'intérieur, la boulangère du village te fait un signe de la main, contente.

### 5.5 Chapitre 1 : Ce que la brume garde
**La question** : protéger quelqu'un, est-ce le cacher ?

| Quête | Ce qu'on fait |
|---|---|
| `c1_01` Une carte de bois | S'inscrire à la Tour auprès de Greffière Pélagie. Rencontrer la Commandante Brune Estoc. Premier contrat. **La Tour s'ouvre** |
| `c1_02` Les cloches à brume | La Route de la Sylve : dans le brouillard, la carte devient blanche, on suit le son des cloches |
| `c1_03` Dix lits vides | À Hautépine, dix marqués ont disparu. Chasseuse Rédan : des traces entrent en forêt, aucune ne ressort |
| `c1_04` Le feu de sève | Maëlis enseigne le **deuxième feu**. Fabriquer une lanterne à brume |
| `c1_05` Le cerf qu'on ne chasse pas | Suivre de nuit une bête blanche qui attend qu'on la suive |
| `c1_06` Les Souterrains de la Sylve | Donjon. Le Cerf Blanc défend l'entrée. Derrière lui, les dix disparus, vivants : ils ont peur des voitures blanches, sans preuve |
| `c1_07` La dame en blanc | Prévôt Morvane, polie, fatiguée, sincère, cherche « des gens perdus qui ont besoin de soins » |
| `c1_08` La souche | Dans une vieille souche, une petite lame d'apprentie, gravée « **Y.** ». Haldren la reconnaît, pâlit, et sort « chercher du charbon ». Il ne rentre qu'à l'aube |

- **Choix, la cachette** : *la dire* (Hautépine retrouve ses gens, la brume se lève, Morvane te doit un service : au chapitre 6, elle te laisse partir une fois ; au chapitre 3 les dix reviennent **apaisés**) ou *la taire* (le village te croit menteur, prix plus hauts ; au chapitre 8, les dix viennent se battre avec toi).

### 5.6 Chapitre 2 : La marée ne rend pas tout
**La question** : que doit-on à ceux qui sont partis ?

| Quête | Ce qu'on fait |
|---|---|
| `c2_01` Le convoi du Couchant | Prendre le contrat à la Tour. Traverser la steppe avec une caravane, tableau des escortes à la Borne du Couchant |
| `c2_02` Le prix du sel | Acheter ici, revendre là : comprendre que chaque ville a son prix. Capitaine Orsa Venn : **les passeurs s'ouvrent** |
| `c2_03` Le feu de mer | Forgeron Dagur, troisième feu. Il demande des nouvelles de « la petite gauchère qui parlait tout le temps » |
| `c2_04` À marée basse | Cimetière des Nefs : une heure pour entrer dans les épaves avant que l'eau revienne |
| `c2_05` Le phare éteint | Enquête : le gardien, mari de Tilda, a éteint le phare sur ordre, puis a disparu |
| `c2_06` Les Galeries du Phare | Donjon, Vieux Crabe-Roi. Au fond, un registre de livraisons : **une bougie par jour, depuis douze ans**, « chapelle de Y. » |
| `c2_07` Rallumer | Le choix, en haut du phare, la nuit |
| `c2_08` L'homme qui revient | Le mari de Tilda rentre par la voiture blanche, main bandée. Il sourit. Il ne se souvient plus de leur chanson |

- **Choix, le phare** : *le rallumer* (les pêcheurs rentrent vivants ce soir ; les navires blancs aussi voient la route) ou *le laisser noir* (les Passeurs cachent un bateau de marqués ; deux barques de pêche ne rentrent pas).
- **À retenir** : c'est ici que le joueur reconnaît le premier Apaisé (Morvane l'est aussi, mais rien ne doit le laisser voir avant le chapitre 8 : elle garde ses gants). **La scène de Tilda qui chante seule est la plus importante du chapitre** : pas de musique, pas de mouvement de caméra.

### 5.7 Chapitre 3 : Ceux qu'on n'a pas enterrés
**La question** : est-ce qu'on garde ses morts pour eux, ou pour soi ?

| Quête | Ce qu'on fait |
|---|---|
| `c3_01` La gorge | Le Pas des Roseaux : un sentier à pied existe toujours ; la vraie route dépend du **grand chantier des joueurs** [P20] |
| `c3_02` La ville dans la souche | Croquevase, bâtie dans un arbre mort géant. Mère Corvane te laisse entrer sans te regarder |
| `c3_03` Le feu de vase | Apothicaire Ysmé, quatrième feu. Fabriquer un masque contre les vapeurs. **Haute alchimie** |
| `c3_04` Des noms sur l'eau | Poser des lanternes sur le marais pour des morts sans tombe. Tous les morts disent le même prénom : **Ysaline** |
| `c3_05` Le prix d'un secret | À la Ville Basse d'Auréval, « Personne » vend des informations. **Une faction de l'ombre te propose de travailler pour elle** |
| `c3_06` Le Marais des Noyés | Donjon. La Mère des Noyés retient des centaines de morts parce qu'elle ne supporte pas d'en perdre un. **C'est le portrait du Primat, avant qu'on le connaisse** |
| `c3_07` Prêter l'oreille | Les Murmurants veulent écouter à travers ta marque |
| `c3_08` La même brûlure | Sous le bandage d'un Apaisé (un des dix de Hautépine si tu les as livrés, sinon le mari de Tilda), la même cicatrice que sur la main de Haldren. Il répond : « Pas encore. Je te le dirai. Pas encore. » |

- **Choix, l'oreille** : *accepter* (tu apprends tout de suite qu'Ysaline est « une fille que quelqu'un garde » ; au chapitre 6, la cathédrale détruit leur sanctuaire en suivant ta trace) ou *refuser* (tu restes dans le noir, eux restent en vie, et leur boutique secrète t'est ouverte).

### 5.8 Chapitre 4 : Le serment du vent
**La question** : peut-on refuser un cadeau qui sauve des vies ?

| Quête | Ce qu'on fait |
|---|---|
| `c4_01` La ville qui marche | Selvent, tentes et chariots. Le puits est à sec depuis trois saisons |
| `c4_02` Le feu du vent | Chez eux, la Khane est celle qui forge les fers de tous. Cinquième feu, sur une colline, dos au vent |
| `c4_03` Un cheval sans nom | Approcher et apprivoiser sa monture avec Dresseur Baïrek. Pas de combat : de la patience |
| `c4_04` Dix mille lances | Retrouver, dans l'ancien champ de bataille, la lance de l'ancêtre d'un enfant du clan |
| `c4_05` L'eau du Primat | L'envoyé de la cathédrale fait vraiment revenir l'eau. Le clan danse. **Le joueur aussi**. Brune Estoc, invitée, propose un étage de la Tour |
| `c4_06` Le Kourgane | Donjon, tombe du Premier Khan. Le Porte-Soleil, gardien à corne d'or. La voix veut la corne |
| `c4_07` Le serment | Le choix, devant tout le clan |
| `c4_08` L'Arbre aux Rubans | Chacun y noue une promesse. Un vieux ruban, écriture d'enfant : « *Revenir ici avec papa.* » |

- **Choix, le serment** : *signer le pacte du Primat* (la cathédrale nourrit et soigne le clan ; ses marqués partent en pèlerinage) ou *jurer avec le clan* (les caravanes blanches s'en vont, année dure, prix doublés à Selvent ; le clan devient ta famille). **Dans les deux cas, l'eau reste** : « Gardez-la. C'était un cadeau. » C'est ce qui rend le Primat impossible à haïr, et c'est ce qui prépare le chapitre 5.
- **Mensonge à démonter au chapitre suivant** : personne ne dit d'où vient l'eau.

### 5.9 Chapitre 5 : Le désert n'oublie rien
**La question** : si réparer ici casse là-bas, est-ce encore réparer ?

| Quête | Ce qu'on fait |
|---|---|
| `c5_01` La dernière fontaine | Porte du Midi. Une stèle liste ceux qui ne sont pas revenus ; un nom est frais |
| `c5_02` L'oasis qui baisse | À Cantelame, l'eau descend chaque semaine. Depuis quand ? **Depuis la fête de Selvent** |
| `c5_03` Le feu de sable | Archiviste Mina, sixième feu, et **la gravure** : écrire dans le métal |
| `c5_04` La Réserve interdite | Épisode dans la Grande Bibliothèque : Verane ouvre une porte qu'elle n'a jamais ouverte. Énigme, passage, Gardien de la Réserve |
| `c5_05` L'ombre de midi | Vallée des Obélisques : à une heure précise, l'ombre montre l'entrée |
| `c5_06` Les Archives Ensablées | Donjon. L'Archiviste Desséché a promis de garder un livre, il y a mille ans. Il a tenu parole |
| `c5_07` Ton nom | **Le registre des porteurs. Ton nom y est déjà écrit**, encre de mille ans. Une page est arrachée. Au bord, il reste la fin d'un nom : « *…dren* » |
| `c5_08` La clé de l'eau | Le choix |

- **Le vrai nom du joueur** est affiché dans le registre, avec les noms de vrais joueurs du serveur autour. C'est la scène la plus personnelle du continent.
- **Choix, la clé** : *rendre l'eau à l'oasis* · *la laisser à la steppe* · *tenter le canal* : un grand chantier commun, cher et long, possible seulement avec une bonne réputation dans les deux villes. Les deux premiers changent les prix et les habitants des deux villes pour ce joueur.

### 5.10 Chapitre 6 : La main brûlée
**La question** : à qui a-t-on le droit de ne pas pardonner ?

| Quête | Ce qu'on fait |
|---|---|
| `c6_01` La forge froide | La forge de Haldren est éteinte. Il est parti seul vers le nord. Sur l'établi, une lanterne réparée, avec ton nom |
| `c6_02` Le Col Gelé | Donjon. Fourrures, feux, soupes : sans préparation d'artisan, on ne passe pas. Gardien du Col Glacé |
| `c6_03` Les mains bandées | Guérisseuse Lunne soigne une rue entière d'Apaisés. Maréchale Thessa, des Veilleurs, commence à douter. Si tu as prêté l'oreille : des Murmurants arrivent, leur sanctuaire a brûlé |
| `c6_04` Une place réservée | Lettre d'Odile : **Nils** est sur la liste du prochain pèlerinage. Il est fier |
| `c6_05` Trois feux dans la neige | Refuge des Trois-Feux, la nuit. Haldren allume une forge dans la neige, enseigne le septième feu, demande enfin pour qui était ta lanterne, et **raconte tout** |
| `c6_06` La Montée des Pèlerins | Le choix |
| `c6_07` Le Grand Cloître | Le parvis est ouvert à tous depuis toujours ; **on entre ici pour la première fois plus loin**, dans l'Hospice et le cloître. C'est la plus belle chose du jeu. Des gens guérissent vraiment. On n'arrive pas à la détester |
| `c6_08` Son livret | Haldren regarde ton livret de compagnon : « C'était le sien. Il restait deux pages. » Il te rend la première, arrachée le jour où il te l'a donné : *Ysaline, apprentie* |

- **Choix, le pèlerinage** : *l'arrêter* (Nils et douze marqués sont sauvés ; les Veilleurs te recherchent, l'hospice te refuse ses soins ; Thessa te fait entrer de nuit pour la suite) ou *y entrer déguisé* (tu vois où vont les marques, tu connais le chemin de la crypte ; **Nils rentre apaisé** et t'appelle « monsieur » ou « madame »).
- **Le récit de Haldren** tient en douze répliques. Il ne pleure pas. Il parle du bruit qu'elle faisait en travaillant.

### 5.11 Chapitre 7 : L'atelier sous la montagne
**La question** : quand faut-il s'arrêter ?

| Quête | Ce qu'on fait |
|---|---|
| `c7_01` La Grande Haie | Préparer l'expédition au Cabinet des cartes de la Tour, entrer dans la jungle avec les Lames d'Azur. Cruxmont, Fondeuse Oda, la Galerie murée qui sonne sous les pioches |
| `c7_02` L'encre vivante | Feuillancre, ville suspendue. Encrière Ombeline garde un dessin : des géants, bras ouverts, devant des enfants |
| `c7_03` Le Jardin des Idoles | Les colosses, debout. **Comprendre que celui du village ne t'attaquait pas** |
| `c7_04` Le Temple-Colosse | Donjon. Le Dernier Colosse combat, voit ta marque, s'arrête, et **s'agenouille**. Il te donne son métal |
| `c7_05` Le feu vivant | Brasillon, Kolven, huitième feu. « Le difficile, ce n'est pas d'allumer. » |
| `c7_06` La Faille d'Ardent | Donjon. Le Cendrier Premier : un forgeron qui n'a pas su s'arrêter, et qui forge encore, en cendre |
| `c7_07` La Lame Sans Nom | **Le chef-d'œuvre** : les huit feux dans une seule arme. Le choix |
| `c7_08` Le visiteur | Le Primat entre dans l'atelier, seul, sans garde. Il est doux. Il connaît ton nom. Il demande ta marque, poliment. Il regarde Haldren : « Tu as gardé son tablier. » |
| `c7_09` À ma place | On vient te prendre. **Haldren tend sa main brûlée à la place de la tienne.** Il n'a plus de marque : il ne reviendra pas |
| `c7_10` Allumer le feu | Rentrer au Val d'Aube par la Porte de Braise, qui s'ouvre. Rallumer la forge soi-même. Prendre le marteau |

- **Choix, la lame** : y fondre *des éclats du sceau* (plus puissante ; au chapitre 8, elle obéit à la voix au pire moment) ou *la petite lame de l'apprentie* (moins puissante ; elle seule résiste à la voix).
- **Après** : la forge du Val d'Aube devient un lieu de souvenir [R104]. Le feu ne s'éteint plus. Tout joueur arrivé là peut y laisser une phrase choisie. Personne d'autre ne tient la forge : **c'est le joueur, maintenant, le maître**, et le système maître-apprenti prend tout son sens (§17).

### 5.12 Chapitre 8 : Ce qui tombe a droit au repos
**La question** : celle de la première minute. *Qu'est-ce que tu refuses de perdre ?*

**Acte 1, les Confins**

| Quête | Ce qu'on fait |
|---|---|
| `c8_01` Le dernier camp | Dernier-Feu. Veuve Tarn ne répare plus rien : « Ici, on regarde ce que ça donne. » |
| `c8_02` Le Village arrêté | Un village réparé il y a mille ans. Une fille court après un cerceau, immobile, depuis mille ans. **Voilà ce que veut dire tout réparer** |
| `c8_03` Marcher à l'envers | Forêt renversée, Champ des Géants : la règle de la région, gravité et temps brisés |
| `c8_04` L'Enclume Fendue | Donjon. Le Souvenir du Premier Forgeron : dans cette salle, chaque réparation coûte une part de ta vie. Le neuvième feu, seul. Il dit : « Enfin quelqu'un qui hésite. » |

**Acte 2, la prison et la crypte**

| Quête | Ce qu'on fait |
|---|---|
| `c8_05` Trois portes | Réunir ses alliés à la Salle des serments de la Tour. Entrer sous la cathédrale **selon tes choix** : le tunnel du Dormeur jusqu'à l'Égout, la porte de Thessa, ou comme prisonnier |
| `c8_06` Trente-quatre cellules | La prison. Libérer, ou non. Le Sonneur aide en silence |
| `c8_07` Le Garde aux trois couronnes | Combat dans la crypte. Les alliés gagnés depuis le début sont là, ou manquent |

**Acte 3, la fin**

| Quête | Ce qu'on fait |
|---|---|
| `c8_08` La nef | Séverin t'attend. Le Cœur s'ouvre. **Le temps s'arrête, le même gris que la première nuit**, mais cette fois tu peux marcher dedans. [R102] Séverin murmure la phrase que tu croyais à toi seul : « *Pas toi. Pas maintenant. Ferme la main.* » **Il l'entend aussi, depuis douze ans** |
| `c8_09` La forge du Primat | La *Grande Forge sacrée* est **la copie exacte de la forge de Haldren**. Même table, même tablier, un petit marteau de gauchère. Il a tout préparé pour son retour. Combat, sans rage |
| `c8_10` Le dernier adieu | Le sort de Séverin |
| `c8_11` Pour qui, cette lanterne ? | Le sort des marques |
| `c8_12` La cloche | Une année a passé. La Fête des Lueurs. **La cloche refondue sonne juste.** Haldren et Ysaline ont leurs lanternes. On t'en tend une : « Pour qui, cette année ? » |

**Le sort de Séverin** [R103]
- *L'achever* : il ne se défend pas. Titre redouté. Le peuple pleure un saint et te hait.
- *Le livrer* : procès public. Les Veilleurs se brisent en deux camps.
- *Un dernier adieu* : tu laisses la voix lui montrer sa fille, une minute. Elle a dix-sept ans, des mains noires de charbon. « *Tu peux éteindre la lumière, papa.* » **Il l'éteint lui-même.** Avec les sept pages, il lit la dernière à voix haute.

**Le sort des marques** [R103]
- *Les rendre* : les Apaisés retrouvent tout, douleur comprise. Certains te remercient. Certains t'en veulent.
- *Les garder* : un grand pouvoir. Tu sais exactement à qui il appartient.
- *Laisser le sceau se réparer* : la voix parle de **la personne de ta lanterne**, et tu sens une présence derrière toi, jamais montrée. Le ciel se referme. C'est magnifique. Le Village arrêté aussi était magnifique.

### 5.13 Ce que les choix changent (mémoire de l'histoire)

| Drapeau de profil | Valeurs | Quand ça revient |
|---|---|---|
| `lanterne` | famille, ami, animal, personne | chapitre 6 (Haldren), chapitre 8 (dernière tentation, épilogue) |
| `dormeur` | tue, libre | chapitre 8 : le Dormeur a creusé le tunnel |
| `cachette` | dite, tue | chapitre 3 (Apaisés à Hautépine) ou chapitre 8 (dix alliés) |
| `phare` | rallume, noir | prix du port ; aide d'Orsa Venn ou des pêcheurs au chapitre 8 |
| `oreille` | pretee, refusee | chapitre 6 (sanctuaire détruit) ou boutique des Murmurants |
| `serment` | pacte, clan | cavaliers de Selvent au chapitre 8, ou crédit auprès de la cathédrale |
| `eau` | oasis, steppe, canal | habitants, prix et musique des deux villes |
| `pelerinage` | arrete, infiltre | Nils ; porte d'entrée du chapitre 8 |
| `lame` | eclats, enfant | combat final : la lame obéit ou résiste |
| `severin` | acheve, livre, adieu | titre, Veilleurs du continent 2 |
| `marques` | rendues, gardees, sceau | ennemis, ciel et pouvoirs du continent 2 |

- Ces drapeaux vont dans le profil, champ `storyFlags` (§24.2). Les conditions de `DialogueTrees` (`flag:<nom>`) savent déjà les lire.
- **Le monde commun ne change pas** à cause du choix d'un seul joueur : ce sont ses personnages, ses décors et ses prix à lui (§24.3). Seuls les événements et les chantiers changent le monde pour tous.
- Le choix final est compté pour tous les joueurs. **Le plus fréquent devient l'histoire officielle du continent 2** [P26]. Les autres gardent leurs traces personnelles.

---

## 6. Les factions et les devises

### 6.1 Trois au grand jour, trois dans l'ombre [R31]

| Faction | Siège | Visage | Ce qu'elle croit | Ce qu'elle donne | Voie proche |
|---|---|---|---|---|---|
| **Guilde des Enclumes** | Quartier des Enclumes, Auréval | Haut Enclumier Garrick Sol | un savoir qui n'est pas transmis est mort | plans, techniques, grandes forges, commandes de ville | Forge |
| **Lames d'Azur** | Tour de la Guilde | Commandante Brune Estoc | personne ne viendra, donc on y va | contrats, primes, équipe, montures de guerre | Pacte |
| **Veilleurs d'Aube** | Colline des Veilleurs (Auréval) et Vigile-sur-Neige | Maréchale Thessa, Prévôt Morvane | on ne laisse personne seul, ni malade ni mort | soins, protections, bénédictions, chasse aux criminels et aux Revenants | Vie |
| *Murmurants* | Sanctuaire des Murmurants (marais) | Mère Corvane | les morts ont encore des choses à dire | écouter les tombes, alchimie interdite, malédictions | Vie |
| *Sans-Sceau* | Ville Basse d'Auréval | « Personne » | tout a un prix, même la vérité | rumeurs, faux papiers, recel, **vol de quêtes rares** | Pacte |
| *Passeurs* | les quais, sans adresse | Capitaine Orsa Venn | il faut toujours laisser une porte ouverte | routes cachées, marchandises sans taxe, cachettes | Forge |

Les Compagnies Libres du premier texte rejoignent les Lames d'Azur. Les Passeurs ont deux visages : le jour, un métier de transport que tout le monde utilise ; la nuit, un réseau qui cache des marqués.

**Les Veilleurs ne sont pas les méchants.** Ils soignent, ils enterrent, ils servent un homme bon. C'est ce qui rend l'histoire triste.

### 6.2 Une au grand jour, une en secret [R32]
- On rejoint une faction publique au chapitre 1, une faction cachée au chapitre 3. On peut quitter, avec un délai et une perte de rang.
- **Cinq rangs** par faction. Ils comptent dans l'axe *Nom* (§11), ce n'est pas une progression de plus.
- **Le soupçon** : jauge cachée de 0 à 100 dans la faction publique. Elle monte quand on aide l'ombre, elle baisse en travaillant au grand jour. Le jeu ne montre pas de chiffre : ce sont les PNJ qui changent de ton, un garde qui te suit, une question de trop.
- **La mission double** : une fois par semaine, les deux factions demandent le contraire à propos du même événement. On ne peut satisfaire que l'une, ou mentir aux deux.
- **Démasqué** (100) : procès, amende, rang perdu. On peut avouer, corrompre, ou changer de camp.
- Un joueur de la voie du Pacte sent les mensonges : **il peut démasquer un autre joueur**, contre une prime.
- Données : `FactionData.lua` (à créer), `Reputation` étendu, champ de profil `factions`.

### 6.3 La chaîne des devises [R10, R111, P7]
Chaque devise commence là où la précédente finit. Les six se lisent sur les murs, sur les pièces, dans les chansons, jamais ensemble.

1. Enclumes : « *Ce qui est forgé reste.* »
2. Lames : « *Ce qui reste se défend.* »
3. Veilleurs : « *Ce qui tombe a droit au repos.* »
4. Murmurants : « *Ce qui repose parle encore.* »
5. Sans-Sceau : « *Ce qui parle se vend.* »
6. Passeurs : « *Ce qui se vend doit passer.* »
7. **?** : « *Ce qui passe se reforge.* » (elle ramène à la première : le cercle est fermé)

**Le secret** : la septième est gravée dans la main fermée du **colosse tombé**, au village de départ, sous les yeux de tous depuis la première minute. La main s'ouvre si l'on dit les six autres dans l'ordre.

**Pourquoi c'est un secret de MMORPG** : la marque n'accepte une devise que si **un membre de la faction te l'a dite en face**. Or on ne peut appartenir qu'à une seule faction cachée. Il faut donc trouver deux autres joueurs prêts à **avouer leur double jeu**. Une vidéo ne suffit pas : il faut de la confiance.

**Dans la main** : une technique (*l'acier de mémoire*, §15.6), un titre, et une phrase du Premier Forgeron qui annonce le continent 2.

**Fausse piste assumée** : la *Jetée des Sept Cloches* (marais) a sept cloches, dont une muette. Elle donne l'ordre des devises à qui écoute la marée.

---

## 7. Les villes

### 7.1 Une raison de venir, une raison de revenir [R54, R55]
Positions, taille et plan : `REFONTE_CARTE.md`. Tout ce qui est en italique est à créer.

| Ville | Ce qu'on dit d'elle en une phrase | Ce qu'elle fait le mieux | Matière introuvable ailleurs | Le maître | Sa fête, son événement |
|---|---|---|---|---|---|
| **Auréval**, capitale | tout s'y vend, sauf le temps | enchantement, orfèvrerie | *Éclat d'or du ciel* (halle seulement) | Garrick Sol | Grande Vente chaque semaine ; Nuit des Noms |
| **Val d'Aube**, grand village | le village qui a vu tomber le ciel | premières lames, lanternes | *Fer du colosse, cire de lueur* | Haldren, puis **le joueur** | **Fête des Lueurs** |
| **Brèchemoulin**, village | on y mange mieux qu'à la capitale | farine, cuisine | *Blé d'aube* | Jorna | Moisson |
| **Hautépine**, forêt | parle bas, elle écoute | bois, arcs, fourrures | *Sève-brume, bois-cerf* | Maëlis | Grande Chasse |
| **Port-de-Mareval**, port | tout arrive ici, tout en repart | bateaux, voiles, sel | *Nacre de marée basse* | Oreline | Basse-Mer, chaque semaine |
| **Anse-aux-Mouettes**, village de pêche | la mer rend ce qu'elle veut | harpons, poisson séché | *Corde d'écume* | Dagur | Retour des bateaux |
| **Croquevase**, dans une souche géante | on n'y meurt pas tout à fait | alchimie, poisons, remèdes | *Lotus murmurant, tourbe lente* | Ysmé | Nuit des Murmures |
| **Selvent**, ville de tentes | elle n'est jamais au même endroit | selles, montures, tentes | *Crin de vent, corne solaire* | Khane Ouldane | Course des Mille |
| **Cantelame**, désert | on y grave ce qu'on ne veut pas oublier | verre, lentilles, gravure | *Verre de foudre, sable-horloge* | Mina | Nuit des Mirages |
| **Vigile-sur-Neige**, montagne | la dernière maison chaude | médecine, armures chaudes | *Glace-mémoire, laine de nuage* | Lunne | Solstice de glace |
| **Feuillancre**, ville suspendue | on y écrit avec ce qui pousse | encres, teintures, soie, cordes | *Encre-feuille, liane d'acier* | Ombeline | Grande Floraison |
| **Cruxmont**, dans la mine | la montagne y chante la nuit | métaux, fonderie | *Fer chantant, géode sonnante* | Oda | La Coulée |
| **Brasillon**, au pied du volcan | on y vit vite, on y rit fort | armes lourdes, trempe extrême | *Cœur de braise, obsidienne vive* | Kolven | Nuit de l'Éruption |
| **Dernier-Feu**, camp | ici, on ne répare pas | reliques, objets instables | *Pierre sans poids* | Tarn | Veillée |

(Si une matière équivalente existe déjà dans les 2 294, on garde l'existante et on change seulement son rang et sa fiche.)

### 7.2 Chaque ville a son avis sur toi [R15]

| Ville | Regard de départ sur les marqués | Ce qui le change |
|---|---|---|
| Val d'Aube | « l'un des nôtres » | rien ne l'abîme, sauf devenir Revenant |
| Auréval | curieuse, intéressée | richesse, métier, rang |
| Hautépine | méfiante | ton choix sur la cachette |
| Port-de-Mareval | tu es un client | commerce, transport livré à l'heure |
| Croquevase | elle te plaint | respect des morts |
| Selvent | elle attend de voir | courage, parole tenue |
| Cantelame | elle veut t'écrire | savoir, découvertes |
| Vigile | elle veut te soigner | aide aux malades, criminalité |
| Feuillancre | elle te trouve bruyant | lenteur, cadeaux, récolte propre |
| Cruxmont et Brasillon | montre tes mains | qualité de ce que tu fabriques |
| Dernier-Feu | elle s'en moque | partager ton feu |

La réputation (`ReputationData`, déjà prête) change **quatre choses visibles** : la façon de saluer, les prix, les quêtes, et ce qu'on te laisse voir.

### 7.3 Une ville vivante
Un jour de jeu dure 40 minutes réelles (`DayNight`, `cycleSeconds = 2400`) : marché le matin, repas à midi, taverne le soir, gardes et secrets la nuit. Une ville sous la pluie n'est pas la même qu'au soleil : étals couverts, enfants dehors, ragots sous les porches [R87].

---

## 8. Les trois bâtiments géants

Ils sont déjà modélisés (`nouveautés à intégrer/batiments/`). Chacun est un **lieu séparé** relié par une porte [P24] ; le continent porte leur extérieur allégé, visible de très loin.

### 8.1 La Tour de la Guilde : la maison des aventuriers [R30, R33]
Sur une île du Lac Miroir [R51]. Tout joueur peut s'inscrire. **La carte de guilde** porte son nom, son visage, son rang et ses plus beaux contrats.

| Rang [P11] | Étages ouverts | Salles réelles du modèle | À quoi ça sert |
|---|---|---|---|
| **Bois** | 0, 1, 8 | Hall des quêtes, Salle des contrats, Salle des trophées, Ménagerie des vaincus, Taverne du Lustre, Cuisines, Salon, Banquet, Dortoirs | contrats, trouver une équipe, manger ensemble, dormir |
| **Fer** | 2 | Armurerie, Galerie des boucliers, Grande forge, Atelier des runes | boutique de la guilde, forge partagée |
| **Bronze** | 3, 4 | Arène, Vestiaire, Stand de tir, Dojo, Laboratoire, Réserve, Infirmerie, Serre | duels, entraînement, alchimie |
| **Argent** | 5, 7 | Bibliothèque tactique, Cabinet des cartes, Observatoire, Scriptorium, Bains | points faibles des monstres, indices du ciel, bonus de repos |
| **Ivoire** | 6, 9 | Salle de guerre, Poste de veille, Conseil, Serments, Suites | guerres de guildes, alliances, chasse aux boss de monde |
| **Azur** | 10, 11 | Coffre-fort, Lingots, Reliques, Banque, Bureau du maître, Galerie des maîtres | grands contrats, portraits des meilleurs |
| **Or** | 12 | Hangar des griffons, Jardin céleste | expéditions lointaines, départ vers le continent 2 |

- **L'histoire y passe** : inscription (ch. 1), convois (ch. 2), étage de guilde (ch. 4), expédition de jungle (ch. 7), alliance avant la crypte (ch. 8).
- **Contrats** : chasse, récolte, livraison, escorte, enquête, plus les **contrats entre joueurs** [R76]. Trois actifs au maximum.
- **Les étages loués** [P12] : « la Tour a plus d'étages dedans que dehors ». L'ascenseur mène à l'étage privé de ta guilde (§17.3).

### 8.2 La Grande Bibliothèque : la mémoire et les secrets [R30, R36]
Au Quartier des Savoirs, à Auréval. Une seule fois dans l'histoire (chapitre 5), mais **on y revient toute sa vie**.

| Lieu réel du modèle | Usage |
|---|---|
| Rotonde, salles publiques | livres de classe communs, cours, étude (bonus de concentration) |
| **Salle des Chroniques** | **la salle d'honneur** : noms gravés pour toujours [R95] |
| Salle des Registres | généalogies, registre des marqués, enquêtes |
| Réserve interdite | épisode du chapitre 5, puis quêtes rares |
| Horlogerie | *L'Horloger* (créature légendaire), énigmes de temps |
| Atelier de Reliure | le Relieur : pages perdues, livre de collection |
| Planétaire, Observatoire | lire le ciel : fissure, éclipse, événements à venir |
| Salle du Léviathan, Grotte des Cristaux, cours | quêtes cachées, passages, rencontres de nuit |
| Dortoir des Copistes | Copiste Anatole, vie des PNJ |

**Quatre façons d'y trouver un secret** [R36] : un livre qui chauffe la marque ; un passage qui s'ouvre après une énigme ; un bibliothécaire devenu ami ; une page perdue ramenée au Relieur.

### 8.3 La cathédrale : le lieu qu'on voit dès le début et où l'on entre à la fin [R34]
Dans les montagnes, au-dessus des nuages, exactement là où finit la Fêlure.

| Étape | Accès | Lieux réels du modèle |
|---|---|---|
| Dès le début | on la voit | silhouette et flèche (visible depuis Hautépine, Cruxmont, Vigile) |
| Dès qu'on sait y monter | parvis, ouvert à tous | façade, narthex, Parvis des Forgerons |
| Chapitre 6 | hospice et cloître | Hospice des Pèlerins, Grand Cloître |
| Niveau 125 et plus | nef, offices, trésor | grande nef, Trésor, Oratoire privé, Jardin des Cendres (tombeau vide : celui d'Ysaline) |
| Criminel | **prison** | 34 cellules : travail ou évasion, on y entend des choses |
| Chapitre 8 | crypte et combat final | Égout, Fosse du Silence, Chambre du Puits, Cabinet du Primat, **Grande Forge sacrée** |

- **La prison dit la vérité trop tôt** [R79] : un joueur criminel peut y croiser un Apaisé qui répète un prénom, des caisses de bandages, une chanson. Il ne comprendra que plus tard. C'est voulu.
- Après la fin, la cathédrale change **pour ce joueur** selon son choix : temple en deuil, tribunal, ou hospice sans Primat.

---

## 9. Les 40 grands rôles

Chaque grand rôle a : un métier, un désir, une blessure, un secret d'ami, une journée, dix répliques selon l'heure, le temps et l'actualité, et un rôle dans un chapitre [R85, R86, R87]. **Identifiant existant** quand il est écrit normalement, *(à créer)* sinon.

| N° | Nom | Identifiant | Ce qu'il veut | Ce qu'il cache (se découvre par l'amitié) |
|---|---|---|---|---|
| | **Val d'Aube** | | | |
| 1 | Maître Haldren, forgeron | *`val_daube_forgeron`* | que tu saches t'arrêter | sa marque arrachée, Ysaline |
| 2 | Doyenne Odile | *`val_daube_doyenne`* | garder le village ensemble | elle sait depuis douze ans et n'a rien dit |
| 3 | Nils, 11 ans, marqué | *`val_daube_nils`* | devenir forgeron comme toi | il a peur la nuit, il ne l'avoue qu'à toi |
| | **Brèchemoulin** | | | |
| 4 | Meunière Jorna | `brechemoulin_habitant` | dormir une nuit entière | elle nourrissait la bête de la cave |
| 5 | Sergent Ulric, Veilleur | `brechemoulin_donneur` | une vraie relève | il a conduit une voiture blanche, une fois |
| 6 | Charretière Nell | `brechemoulin_passeur` | la plus belle mule du continent | elle ne sait pas lire, elle a honte |
| | **Auréval** | | | |
| 7 | Grande Archiviste Verane | `aureval_habitant` | que rien ne se perde | elle a arraché elle-même la page du registre |
| 8 | Haut Enclumier Garrick Sol | `aureval_donneur` | un successeur | son chef-d'œuvre a été forgé par Haldren |
| 9 | Maître des Halles Paolo Reis | `aureval_marchand` | un marché juste | il est ruiné |
| 10 | Maîtresse de poste Ilda | `aureval_passeur` | des nouvelles de son frère | son frère est Apaisé et livre ses lettres |
| 11 | le Relieur | *`aureval_relieur`* | finir un livre | c'est lui, le meilleur vendeur de secrets |
| 12 | Copiste Anatole | *`aureval_copiste`* | être lu | il invente des passages dans les livres d'histoire |
| 13 | « Personne », Sans-Sceau | *`aureval_personne`* | ne rien devoir | ce n'est pas une personne, mais trois |
| | **Tour de la Guilde** | | | |
| 14 | Commandante Brune Estoc | *`tour_commandante`* | ramener tout le monde | la liste de ceux qu'elle n'a pas ramenés |
| 15 | Greffière Pélagie | *`tour_greffiere`* | des dossiers complets | elle a perdu un dossier exprès |
| 16 | Cuisinier Gaspard | *`tour_cuisinier`* | nourrir les tristes d'abord | ancien champion d'arène |
| | **Hautépine** | | | |
| 17 | Bûcheron Maëlis | `hautepine_habitant` | ne plus couper le vieux chêne | son fils est parmi les dix disparus |
| 18 | Chasseuse Rédan | `hautepine_donneur` | prouver qu'elle n'est pas folle | elle parle au Cerf Blanc |
| 19 | Fourreur Osvin | `hautepine_marchand` | partir au soleil | il vend des informations à Morvane |
| | **Port-de-Mareval et Anse-aux-Mouettes** | | | |
| 20 | Marchande Oreline | `port_de_mareval_marchand` | racheter le bateau de son père | elle sait ce que portent les navires blancs |
| 21 | Capitaine Orsa Venn | *`port_de_mareval_passeur`* | un nouvel horizon | chef des Passeurs du continent |
| 22 | Tilda la Pêcheuse | *`port_de_mareval_pecheuse`* | que son mari se souvienne de la chanson | elle la chante chaque soir sur la jetée |
| 23 | Forgeron Dagur | `anse_aux_mouettes_forgeron` | un harpon parfait | il n'a jamais osé ouvrir la dernière lettre de Haldren : elle annonce la mort d'Ysaline |
| 24 | Maître Halvard | `anse_aux_mouettes_maitre_guilde` | une guilde pour les petits | il a fui un combat, jadis, à la Tour |
| | **Croquevase** | | | |
| 25 | Mère Corvane | `croquevase_habitant` | que les morts se taisent enfin | elle dirige les Murmurants |
| 26 | Apothicaire Ysmé | `croquevase_donneur` | un remède contre l'oubli | elle l'essaie sur elle-même |
| | **Selvent** | | | |
| 27 | Khane Ouldane | *`selvent_khane`* | qu'aucun enfant n'ait soif | elle ne croit plus aux serments |
| 28 | Dresseur Baïrek | *`selvent_dresseur`* | rattraper une jument jamais rattrapée | il est aveugle, personne ne l'a remarqué |
| 29 | Conteuse Soliya | *`selvent_conteuse`* | finir l'histoire du Premier Khan | elle en connaît la vraie fin, honteuse |
| | **Cantelame** | | | |
| 30 | Archiviste Mina | `cantelame_habitant` | sauver la ville de l'oubli | elle grave un prénom chaque nuit |
| 31 | Négociant Sef Alir | `cantelame_donneur` | vendre de l'eau, jamais en acheter | il paie les puits des pauvres, en secret |
| | **Vigile-sur-Neige et la cathédrale** | | | |
| 32 | Guérisseuse Lunne | `vigile_sur_neige_habitant` | rendre un souvenir, un seul | elle entend le chant sous la glace |
| 33 | Maréchale Thessa | `vigile_sur_neige_donneur` | servir quelqu'un de bien | elle doute, et elle t'ouvrira la porte |
| 34 | Primat Séverin | *`cathedrale_primat`* | sa fille | tout |
| 35 | Prévôt Morvane | *`cathedrale_prevot`* | que ça finisse bien | elle est Apaisée, elle ne le sait pas |
| 36 | le Sonneur | *`cathedrale_sonneur`* | sonner une cloche juste | il n'a pas parlé depuis douze ans ; il était au village cette nuit-là |
| | **L'est et le nord-ouest** | | | |
| 37 | Fondeuse Oda, Cruxmont | `cruxmont_habitant` | rouvrir la galerie murée | son mari est derrière le mur |
| 38 | Encrière Ombeline, Feuillancre | *`feuillancre_encriere`* | l'encre qui ne s'efface pas | elle dessine l'avenir sans le vouloir |
| 39 | Forge-maître Kolven, Brasillon | `brasillon_donneur` | un feu qui obéisse | il est devenu sourd et lit sur les lèvres |
| 40 | Veuve Tarn, Dernier-Feu | *`dernier_feu_veuve`* | rien, et c'est reposant | elle a eu le choix de réparer, elle a refusé |

- **Un détail qui relie tout** : quatre personnes savent ce qui est arrivé à Ysaline (Odile, Verane, le Sonneur, Haldren). Aucune n'a menti ; chacune a préféré se taire. **Leurs secrets d'ami sur ce sujet ne s'ouvrent qu'après `c6_05`**, pour ne pas gâcher le récit de Haldren.
- Les **200 seconds rôles** reçoivent un métier, un trait, trois répliques et un horaire (`NpcRoster`, `NpcScheduleData`). Les autres PNJ font vivre les rues.
- **À corriger** : retirer *Ysaline*, *Séverin*, *Brune*, *Odile*, *Ombeline*, *Anatole* et *Gaspard* des prénoms tirés au hasard (`src/shared/data/NpcLines.lua`). Un simple passant ne doit pas s'appeler Ysaline.
- Voix : les 315 répliques anglaises sont des **salutations**, sans lien avec le texte [R109]. Les nouveaux rôles en reçoivent 3 à 5 chacun par le même outil (`tools/audio/gen_npc_voices.py`).

---

## 10. La marque, les voies, les classes

### 10.1 Ce que fait la marque [R14]

| Fonction | Comment |
|---|---|
| **Menu** | elle s'allume, les boutons s'ouvrent en rond autour de la main [R98] |
| **Secrets** | elle est *froide, tiède, chaude, brûlante* près d'un secret. **Jamais de flèche, jamais de distance** |
| **Regard** | un geste pour voir ce que voit ta voie (ci-dessous) |
| **Progression** | son dessin montre les trois axes (§11) : cœur pour le Corps, doigts pour la Main, contour pour le Nom |
| **Mort** | elle s'éteint, tire, se rallume |
| **Voix** | les fenêtres d'or viennent d'elle, jamais du décor |
| **Regard des autres** | gant ou main nue : on peut la cacher. Certains PNJ réagissent si on la montre |

**Elle grandit** : six dessins (niveaux 1, 20, 60, 100, 150, 200) sur un même modèle, plus un éclat gagné à chaque chapitre.

### 10.2 Les trois voies [R29, R63]
La voie vient de la **classe équipée**. Changer de classe change la couleur du regard et la forme de la marque. Le même endroit ne montre pas la même chose :

| | Forge | Pacte | Vie |
|---|---|---|---|
| Voit | la vraie valeur et le passé d'un objet | les mensonges, les dettes, les bonnes affaires | les dangers, les traces des vivants et des morts |
| Devant une vieille épée | qui l'a faite, ce qui manque pour la refaire | à qui elle a été volée | comment son dernier porteur est mort |
| Devant un PNJ | la qualité de ce qu'il porte | ce qu'il ne dit pas | qu'il est malade, ou qu'il pleure quelqu'un |
| Devant un mur | une porte murée | un signe des Sans-Sceau | un courant d'air |

**Certains secrets demandent trois voies au même endroit** : trois joueurs, trois morceaux de la même énigme. C'est la meilleure raison de jouer à plusieurs sans l'imposer.

### 10.3 Les 15 classes du lancement [R61, R62, P13]

| Voie | Classe | Identifiant | Genre | Évolutions au niveau 100 (choix définitif pour cette classe) |
|---|---|---|---|---|
| Forge | Épéiste | `epeiste` | combat | *Lame-serment* (tenir) / *Tranche-ciel* (ouvrir) |
| Forge | Pyromancien | `pyromancien` | combat | *Cœur de forge* (chauffe les alliés et les métaux) / *Colère d'Ardent* |
| Forge | Forgeron | `forgeron` | métier | *Armurier de légende* / *Forge-bataille* (répare et combat) |
| Forge | Mineur | `mineur` | métier | *Chercheur de filons* / *Sapeur* |
| Forge | Rempart | `rempart` | mixte | *Muraille vivante* / *Bélier* |
| Pacte | Assassin | `assassin` | combat | *Main invisible* (**vole les quêtes rares**) / *Fil de minuit* |
| Pacte | Lancier | `lancier` | combat | *Lance de convoi* / *Perce-nuage* |
| Pacte | Marchand | `marchand` | métier | *Prince des halles* / *Maître de caravane* |
| Pacte | Tailleur | `tailleur` | métier | *Couturier de cour* / *Tisse-fils* (pièges) |
| Pacte | Danseur de lames | `danseur_de_lames` | rare | *Étoile filante* / *Ronde de minuit* |
| Vie | Archer | `archer` | combat | *Œil du héron* / *Vent des steppes* |
| Vie | Clerc | `clerc` | combat | *Main de l'aube* / *Veilleur armé* |
| Vie | Alchimiste | `alchimiste` | métier | *Apothicaire royal* / *Souffleur de brumes* |
| Vie | Éclaireur | `eclaireur` | mixte | *Cartographe* (révèle les régions) / *Chasseur de fauves* |
| Vie | Mage d'archives | `mage_d_archives` | rare | *Gardien des pages* / *Voleur de mémoires* |

- **Première classe après 1 à 2 heures**, quand on a goûté à tout. Haldren commente ce que tu as fait de tes mains : la proposition vient de ce que tu as aimé.
- **On change librement** en ville [R64], chaque classe garde sa maîtrise. Le livre équipé ne tombe jamais.
- Les 48 autres classes de `ClassData` restent en réserve, coupées, pour les mises à jour. Une classe nouvelle sort toujours **avec** sa région, son maître et une quête.
- Chaque classe a trois liens obligatoires : un artisan qui l'équipe, un lieu où elle brille, un secret qu'elle seule voit.

---

## 11. La progression : le Corps, la Main, le Nom [R57]

| Axe | Ce qu'il contient (existant) | Ce que ça change | Où on le voit |
|---|---|---|---|
| **Le Corps** | niveau, 6 statistiques, équipement, reliques | ce qu'on peut affronter | cœur de la marque, page Personnage |
| **La Main** | classe, maîtrises d'armes, 12 métiers, neuf feux | ce qu'on sait faire | doigts de la marque, page Métiers |
| **Le Nom** | rang de la Tour, réputation par ville, factions, titres, succès, honneurs | ce qu'on te laisse voir et faire | contour de la marque, carte de guilde |

`DestinyPage` devient **la page de la marque** : un seul écran, trois axes, rien d'autre. Les spécialisations du Destin (`DestinyTuning`) s'y fondent comme « talent du Corps ».

### 11.1 La vitesse [R58]

| Niveau | 5 | 10 | 15 | 20 | 30 | 40 | 60 | 80 | 100 | 150 | 200 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| Heures cumulées | 0,4 | 1,0 | 1,7 | 2,5 | 5 | 10 | 22 | 38 | 59 | 131 | 237 |

Formule : temps actuel par niveau × 0,56 jusqu'au niveau 20, puis retour progressif à × 1 au niveau 30. À régler dans `simulations/params.json`, puis `run_all.py`.

### 11.2 Toutes les vies se valent [R59]
Une heure de combat, de forge, de récolte, de commerce, d'exploration, de soin ou d'enquête donne **la même expérience**, à 10 % près. Chaque activité a son frein naturel (matériaux, trajet, commandes, lieux nouveaux) pour qu'aucune ne se fasse les yeux fermés. Le simulateur (`simulations/`) reçoit une ligne par activité ; le test échoue si l'écart dépasse 10 %.

### 11.3 Les grands paliers
- **Niveau 20** : on quitte la région de départ. **Niveau 100, puis 200** : *l'Évolution* [R60], une scène avec la marque, un choix entre deux chemins, une tenue, une compétence qui change la façon de jouer.
- **À partir du niveau 100, on peut perdre un niveau** en mourant [R105]. Haldren prévient le joueur ; la fenêtre d'or aussi. Le livre d'évolution n'est jamais perdu.

---

## 12. Les secrets et les quêtes rares

C'est ce qui rend le jeu unique [R2]. Quatre étages de secrets :

| Étage | Pour qui | Exemple |
|---|---|---|
| **Petits** | tout le monde, tout le temps | une tombe où poser une lanterne, un chat qui mène à une cave |
| **Personnels** | chaque joueur a les siens | six variantes tirées de son identité ; à la première heure, déjà un |
| **De région** | ceux qui comprennent | Toits de Verre découverts par une grande tempête, Hameau sous la marée |
| **Rares** | quelques joueurs par semaine | fenêtre d'or, une seule personne, parfois une classe |

### 12.1 Les quêtes rares [R36, R37, R38, R39, R40]
- **Budget** : 3 par semaine pour 50 joueurs actifs réguliers, **au maximum**. *Actif régulier* : au moins 3 jours différents sur 14. Sous 50 joueurs, une par semaine reste possible [P14].
- **Déclenchement** : un hasard très fort **et** des conditions très particulières, propres à chacun, qui changent chaque semaine. Conditions tirées de : voie, métier, lieu, heure, météo, objet porté, ami PNJ, choix d'histoire, deuil de la lanterne.
- **Signal** : le temps ralentit, le son se coupe, **une grande fenêtre d'or** s'ouvre : titre, rareté, récompenses possibles, durée, conditions d'échec [R42].
- **Une seule chance** : temps limité, une façon claire d'échouer.
- **Rumeur sans nom** : dans l'heure, les PNJ de la région murmurent qu'une porte s'est ouverte.
- **Récompenses** : beaucoup d'or, d'expérience et de butin à coup sûr ; parfois un plan perdu, un lieu secret, un objet unique ; **très rarement un livre de classe** : 1 chance sur 20, dont 90 % rare, 9 % épique, 1 % légendaire [P15]. Tant qu'aucune classe épique ou légendaire n'est finie, ces 10 % donnent un livre rare. **Objectif de lancement : deux classes épiques et une légendaire, cachées**, en plus des 15 annoncées.
- **Contre les vidéos** : conditions personnelles, secret trouvé qui disparaît, conditions renouvelées chaque semaine.

Calcul de contrôle pour 1 000 joueurs réguliers : 60 quêtes par semaine, soit 3 120 par an ; 156 livres ; 1 ou 2 légendaires par an. En plus, **un plafond par classe légendaire** : jamais plus de 1 porteur pour 1 000 joueurs réguliers [R44]. Au plafond, le tirage donne un livre épique.

**Voler une quête rare** [R37, R41] : jamais par la force.
- *Main invisible* (évolution d'Assassin) ou un service des Sans-Sceau : un seul essai par voleur et par quête, après les 10 premières minutes.
- Le voleur prend la quête **avec le temps qui reste**. La victime reçoit une trace (un gant, un nom à moitié effacé) : début d'une petite enquête pour se venger.
- On se protège en se cachant, en changeant de ville, en payant des gardes, ou en ne disant rien.

**Graines à écrire en premier** : *La lettre jamais envoyée* (Ilda), *L'heure qui manque* (Horlogerie), *Le client de minuit* (boutique du joueur), *La cloche sous la glace* (Fjord des Âmes claires), *Le cirque sans maître* (Bouffon à la boîte), *Le nom rayé* (Salle des Registres), *La marée d'en dessous* (Hameau sous la marée), *Le marteau gauche* (un outil de gauchère ; Ysaline sans la nommer), *Le quatrième passager* (bateau d'Orsa), *L'ombre qui vend* (Sans-Sceau), *Ce qui passe se reforge* (Nid du Phénix).

### 12.2 Les indices [R88]

| Source | Fiabilité | Lien |
|---|---|---|
| Rumeurs des PNJ | une vraie, une fausse, une déformée | amitié, heure, réputation |
| La marque | toujours vraie, jamais précise | voie, niveau |
| Marché des informations | vraie si on paie bien | Sans-Sceau, écus |
| Le ciel et la météo | vraie pour qui sait lire | Observatoire, éclaireurs |

Les rumeurs existantes des 8 villes et des 4 relais (`NpcData`) deviennent les premiers fils : « la vieille cave respire », « des lanternes que personne ne tient », « une couronne de pierre au fond du lac », « des toits de verre après les tempêtes ». **Chacune mène désormais à un vrai lieu de la carte.**

### 12.3 Le chemin du Revenant [R19, R43]
Une quête très cachée : mourir d'une certaine façon et **refuser la main que tend la voix**. On revient quand même, sans elle.

| On gagne | On perd |
|---|---|
| 5 % d'un niveau au lieu de 33 % en mourant, 3 % d'usure | les Veilleurs te traquent, même en ville |
| trois pouvoirs interdits, dont *voir les morts* | prix majorés de 40 %, plus de passeur officiel, pas d'hospice |
| la voix ne peut plus te mentir par silence : **elle se tait** | tu joues le chapitre 8 sans son aide |

Chiffres proposés [P16], à simuler. Le chemin se referme : on peut redevenir vivant, au prix de tout ce qu'il a donné.

### 12.4 Technique
`RareQuestData` (graines, conditions, récompenses) et `RareQuestService` : budget hebdomadaire partagé entre serveurs (`MemoryStore` + `DataStore`), tirage **toujours côté serveur**, conditions = fonction de `hash(joueur, quête, semaine)`. Rien n'est envoyé au client avant l'ouverture : ni titre, ni condition, ni liste. Toute attribution est notée dans un journal d'audit (`AuditLog`).

---

## 13. Combat, monstres, boss, donjons

### 13.1 Le combat [R65, R66]
- **L'adresse compte autant que le niveau** : chaque attaque ennemie s'annonce (geste, son, zone au sol) et peut s'esquiver ou se parer. Un joueur doué peut vaincre plus fort que lui ; un gros niveau ne sauve pas celui qui joue mal.
- **Aucune équipe bloquée** : pas de trio obligatoire. Un artisan est utile en combat : pièges, réparation sur place, potions lancées, ouverture d'un point faible dans une armure.
- La cuisine, la météo, le froid ou la vase comptent autant que l'arme : c'est la règle de région qui force la préparation.

### 13.2 Les monstres : moins d'espèces, bien mieux faites [R67, R68]
Ils ont toujours été là : une nature sauvage. Les éclats les rendent nerveux, ils ne les ont pas créés.

**104 espèces retenues** sur le catalogue (`tools/gen/contenu/especes.json`). Les autres restent en réserve, jamais supprimées.

| Région | Espèces (identifiants) |
|---|---|
| Val d'Aube (8) | `gelatin`, `mulot_meunier`, `corbeau_des_moulins`, `loup_gris`, `epouvantail_cendre`, `herisson_des_digues`, `rainette_perlee`, `faucon_des_digues` |
| Marches Sylvestres (10) | `sanglier_cuirasse`, `araignee_de_bruine`, `cerf_spectre`, `souche_marcheuse`, `chouette_grise`, `spore_errante`, `mage_des_brumes`, `panthere_des_chenes`, `ours_des_fougeres`, `bucheron_moussu` |
| Côte des Brisants (10) | `crabe_de_roche`, `mouette_charognarde`, `lamproie_des_marees`, `naufrage_errant`, `brigand_du_phare`, `harpie_de_sable`, `homard_du_phare`, `menhir_des_recifs`, `esprit_des_falaises`, `sorciere_des_dunes` |
| Basses-Fanges (10) | `crapaud_de_tourbe`, `noye`, `feu_follet`, `sangsue_geante`, `libellule_des_vases`, `tortue_de_fange`, `basilic_des_brumes`, `chevalier_luisant`, `naga_nocturne`, `colosse_egare` |
| Steppes d'Ocre (9) | `buffle_des_canyons`, `antilope_de_l_ergs`, `pillard_des_salines`, `saunier_creux`, `croute_vive`, `heron_de_sel`, `paon_de_cristal`, `mouflon_des_bassins`, `lancier_des_canyons` |
| Mer de Sable (10) | `scorpion_de_verre`, `momie_de_sel`, `ver_des_dunes`, `chacal_vitreux`, `vautour_des_ruines`, `mirage`, `lezard_des_canyons`, `gardien_des_sables`, `mante_solaire`, `spectre_lanterne_des_sables` |
| Couronne Blanche (10) | `loup_blanc`, `yeti_de_crete`, `revenant_gele` (nom affiché : *Gelé errant*), `gelee_de_givre`, `harfang_tranchant`, `tique_des_neiges`, `lion_de_cristal`, `statue_des_igloos`, `ame_des_congeres`, `lynx_des_congeres` |
| Verte Démesure, jungle (9, à recolorer) | `singe_runique`, `lemur_des_tourbieres`, `tigre_du_magma`, `coleoptere_des_fougeres`, `papillon_des_lanternes`, `anguille_des_clairieres`, `pangolin_enchante`, `perroquet_des_dunes`, `colosse_des_chenes` |
| Verte Démesure, monts de Cruxmont (8) | `gobelin_mineur`, `golem_de_schiste`, `chauve_souris_de_fosse`, `scolopendre_de_veine`, `bouquetin_ferreux`, `cloporte_de_minerai`, `pillard_des_cretes`, `colosse_des_gorges` |
| Terres de Braise (10) | `salamandre`, `elementaire_de_lave`, `forgeron_calcine`, `scarabee_braise`, `phalene_de_cendre`, `scorie_bouillante`, `garde_ardent`, `lion_de_braise`, `serpent_des_fumerolles`, `gargouille_incandescente` |
| Confins Brisés (10) | `sentinelle_de_pierre`, `ombre_des_archives`, `gargouille_ebrechee`, `limier_de_marbre`, `scribe_mecanique`, `encre_vivante`, `chevalier_azur`, `wyverne_antique`, `naga_royal`, `gladiateur_des_ruines` |

**Chaque espèce a six choses, sinon elle n'est pas finie** : un repaire, une heure, une proie ou un prédateur, un comportement qui la distingue (elle fuit, elle vole, elle appelle, elle se cache), une matière que quelqu'un achète, une réaction à la règle de sa région.

### 13.3 Les 38 grandes créatures

| Rôle | Créatures (identifiants des fiches) |
|---|---|
| **Boss de donjon** | `rongeur_gris_creme` Le Dormeur · `cerf_celeste` Cerf Blanc des Brumes · `rhinoceros_corne_or` Le Porte-Soleil · `ours_polaire_lune` L'Ours de lune (Col Gelé) · `golem_pierre_bleu` Le Dernier Colosse · `cerbere_couronne` Le Garde aux trois couronnes |
| **Galerie murée** (facultative) | `golem_duo_noir_blanc` Les Jumeaux de la Fonte · `chauve_souris_geode` Matriarche des galeries |
| **Bibliothèque** | `golem_livre_rose` Gardien de la Réserve · `mage_horloge` L'Horloger |
| **Boss de monde** | `djinn_soleil_noir` Le Soleil Noir (désert, tempête) · `dragon_lune_orange` (steppe, pleine lune) · `baleine_navire_squelette` L'Épave qui nage (côte, marée basse) · `oni_tambours` Le Tambour d'Ardent (volcan) · `dragon_sakura_blanc` Le Dragon des pétales (jungle) · `trex_rouge_flamme` Le Roi des braises · `baleine_navire_etoile` La Nef des étoiles (sort de la Fêlure) |
| **Bêtes légendaires** (rares, pistées) | marais `dino_champignon`, `crocodile_violet_herbe` · forêt `fee_etoile_violette` · jungle `fleur_carnivore`, `ptero_jaune_blanc` · côte `baleine_harpe` (paisible, on ne la combat pas) · volcan `orque_dino_magma`, `dragonnet_rouge_ailes_beige` · steppe `smilodon_rose` · neige `loup_cristal_violet`, `loup_etoile_bleu` · Cruxmont `mante_geode_bouche`, `taupe_geode_violette` · Confins `requin_violet_planete` · désert `dino_noir_croissants` · partout `corbeau_turquoise`, messager des secrets |
| **Quêtes rares et fêtes** | `bouffon_boite` et `elephant_cirque` (Cirque sans maître) · `kitsune_trois_queues` La Renarde aux trois vœux · `phenix_eventails` (Nid du Phénix) · `pegase_mecanique` (monture unique) |

**Les 12 anciens boss sont tous gardés** : `vieux_crabe_roi`, `cerf_blanc_des_brumes` (sous l'apparence de `cerf_celeste`), `mere_des_noyes`, `archiviste_desseche`, `gardien_du_col_glace`, `cendrier_premier`, `souvenir_du_premier_forgeron` dans les chapitres ; `meunier_fendu` aux Moulins de la Digue, `contremaitre_de_fer` et `matriarche_des_galeries` dans la Galerie murée ; `wyrm_de_la_faille` en boss de monde du volcan ; `statue_veilleuse` dans la nécropole de la cathédrale.

### 13.4 Les donjons [R94]
- **Un par région, lié à son chapitre**, en version privée, de 1 à 5 joueurs. La version d'histoire se termine seul.
- **La première fois, il raconte.** Ensuite il se refait en plus dur, avec des salles qui changent (`DungeonGen` : combat, élite, énigme, trésor, repos, boss).
- Trois difficultés : *Histoire*, *Normale*, *Héroïque*. L'héroïque demande de la préparation d'artisan et donne les matières de chef-d'œuvre.
- **Une salle de chaque donjon ne s'ouvre qu'à une voie** : Forge, Pacte ou Vie.
- Pénalité dans un donjon : la même que dehors, une seule fois par tentative de groupe, pour ne pas punir l'apprentissage.

---

## 14. Mort, combat entre joueurs, crime

### 14.1 Mourir [R16, R105, P5, P10]

| | Tué par un monstre ou le décor | Tué par un joueur |
|---|---|---|
| Expérience | **−33 % d'un niveau** | aucune perte |
| Usure | **−10 %** sur tout ce qui est équipé ou porté | −10 % sur ce qui reste |
| Objets | rien ne tombe | **chaque objet équipé ou porté a 20 % de chance de tomber** (une pile = un objet) |
| Avant le niveau 5 | aucune perte | impossible (région protégée) |
| Du niveau 5 au niveau 99 | la barre s'arrête à zéro | |
| Dès le niveau 100 | **on peut perdre un niveau** | |

- **Ne tombent jamais** [R78] : le livre de classe actif, les objets d'histoire, tout ce qui a été payé en Robux.
- À 0 % de durabilité, un objet ne disparaît pas : il devient *brisé*, faible, et se répare toujours [R106].
- **La scène de la mort** : le monde devient gris, seul l'or garde sa couleur, la marque tire une fois. On revient au dernier feu où l'on s'est reposé (auberge, camp, village).
- La tombe à récupérer (`graveSeconds`) disparaît : ses écus ne sont plus une pénalité.

### 14.2 Où peut-on être attaqué ? [R77]

| Zone | Règle | Contenu |
|---|---|---|
| **Sûre** : villes, villages, région de départ | aucun combat entre joueurs | débutants, commerce |
| **Gardée** : grandes routes, abords des villes | possible, mais l'agresseur devient **criminel** | convois, livraisons |
| **Sauvage** : tout le reste | tout est permis | **les meilleures ressources**, boss, lieux à tenir |

Le passage d'une zone à l'autre se sent **dans le décor avant l'interface** : pavé, puis terre ; lanternes, puis plus rien. La marque pique une fois. Aucun joueur ne doit pouvoir dire « je ne savais pas ».

**Garde-fous** : pas de perte pour la victime si l'agresseur a plus de 30 niveaux d'écart ; 60 secondes de protection en arrivant ; tuer dix fois la même personne ne rapporte rien ; la déconnexion pendant un combat laisse le corps 20 secondes.

### 14.3 Le crime et la prison [R79]

| Étape | Ce qui se passe |
|---|---|
| Première agression | *suspect* : les gardes te regardent |
| Meurtre sur une route gardée | *criminel* : prime sur la tête, prix refusés, gardes hostiles |
| Capturé ou tué par un chasseur | **prison de la cathédrale** |
| En prison | **travailler** (casser des pierres, coudre des bandages) ou **s'évader** (passage par l'Égout, à plusieurs) |
| Dehors | la prime baisse avec le temps **en jeu** et les réparations faites aux victimes |

Les chasseurs de primes prennent leurs contrats au tableau de la Tour ; la prime vient de la victime et de la ville. Les Sans-Sceau effacent une prime contre paiement ou service. **En prison, on voit des choses que personne ne devrait voir avant la fin** (§8.3).

---

## 15. Objets et artisanat

### 15.1 D'où viennent les objets [R69]
Moitié joueurs, moitié monstres. Ceux des monstres dépannent ; **ceux des artisans sont meilleurs, à niveau et rareté égaux**, et eux seuls dépassent l'amélioration +5.

### 15.2 Quatre raretés, une seule en or [R100]
Commun gris, rare bleu, épique violet, **légendaire en or vivant** : l'or bouge lentement, comme sous la surface. Rien d'autre dans l'inventaire ne bouge.

### 15.3 Les matériaux [R70]
- 2 294 matériaux, mais **une trentaine à connaître par région**, rangés par famille, dont trois « signatures » introuvables ailleurs (§7.1).
- Chaque fiche dit **à quoi ça sert et qui en veut**. Un matériau sans recette ni acheteur est mis en réserve.
- **Le livre de collection** : une page par région, chaque matériau en 3D que l'on tourne ; une page complète ouvre une recette. Le Relieur rend les pages perdues.
- Les plus rares ne servent qu'aux chefs-d'œuvre et aux secrets.

### 15.4 Fabriquer : des choix, pas des réflexes [R71]
Un joueur peut tous les apprendre, avec du temps [R107]. Le même déroulé pour tous, avec **une grande animation par étape** :

| Étape | Forge | Couture, tannerie | Alchimie | Cuisine |
|---|---|---|---|---|
| 1. **Choisir** | métal, cœur, manche | tissu, doublure, fil | base, réactif, liant | produit, herbe, feu |
| 2. **Préparer** | chauffe : rouge sombre, vif, blanc | coupe : droite, biais, ample | broyer : gros, fin, à froid | taille, marinade |
| 3. **Façonner** | plier, étirer, torsader | assembler, matelasser | chauffer, distiller, laisser reposer | griller, mijoter, fumer |
| 4. **Fixer** | **tremper : un des neuf feux** | cirer, teindre, givrer | sceller, refroidir | assaisonner |
| 5. **Finir** | polir, graver, gainer, **nommer** | broder, doubler | doser, étiqueter | dresser, partager |

- À chaque étape, l'interface montre une **fourchette** du résultat, qui se resserre. On ne rate pas par maladresse : on se trompe de choix, ou on apprend.
- La maîtrise ouvre **de nouveaux choix**, pas seulement de meilleurs chiffres.
- **Les animations** : le personnage fait vraiment les gestes ; le métal change de couleur et de forme ; la vapeur dépend du bain ; chaque région a son atelier. Vue complète la première fois, version courte ensuite, ou en série.
- Mêmes étapes pour la menuiserie et la joaillerie. Neuf techniques de trempe, une par feu, chacune avec un avantage et un défaut (sève : souple, brûle bien ; mer : dure, rouille ; neige : tranchante, cassante…).

### 15.5 Un objet se souvient [R72]

| L'objet garde | Exemple |
|---|---|
| **le nom de l'artisan** | « Forgée par Kaïn, à Hautépine » |
| **son histoire** (12 lignes au plus, les plus marquantes) | « A vaincu la Mère des Noyés, avec trois personnes » · « A changé de main sur la Route du Sel » |
| **le nom qu'on lui a donné** | *Dernière Lueur* |

Les noms donnés passent par le filtre de texte de Roblox. Un objet célèbre prend de la valeur : on achète une histoire. Au survol, la voie de la Forge en lit une ligne de plus que les autres.

### 15.6 Donner toujours du travail aux artisans [R113]

| Besoin | Règle par défaut |
|---|---|
| **Améliorer** | +1 à +5 toujours réussi ; +6 à +10 est un **pari** : un échec consomme les matériaux et fêle l'objet, il ne le détruit pas |
| **Réparer** | un PNJ rend 100 % à un objet commun, **70 % au plus** à un objet rare ou mieux ; un artisan joueur rend 100 % et laisse son fil d'or mat |
| **Fondre** | rend 30 à 50 % des matériaux. Avec *l'acier de mémoire*, la nouvelle arme **hérite d'une ligne de l'histoire** de l'ancienne [P23] |
| **Parier** | *le Tout pour le Tout* : l'artisan pousse un objet au-delà du plan ; il propose, le propriétaire accepte, les deux risquent quelque chose |

Les chances sont **toujours affichées**. Aucune ne s'achète, ni directement ni indirectement, en Robux (§21).

---

## 16. Économie

### 16.1 Le principe : la distance fait le prix
Une ville produit bien trois choses et manque du reste. **Transporter est un métier** [R47].

- **Un marché par ville** [R74], prix libres. À Auréval, la **Halle des Échos** relie tous les serveurs : plus cher en taxe, livré à Auréval seulement.
- **Un coffre par ville** [R108] : ce qu'on laisse au port reste au port.
- **Monture** : gratuite, on porte tout sur soi, on risque tout. **Passeur** : payé au poids et à la distance, rien ne se perd, mais le trajet prend du temps.
- **PNJ marchands** [R73] : un peu de tout, 2 à 3 fois plus cher que le marché. Un filet de sécurité, jamais la bonne affaire.

### 16.2 Les prix de référence
Tout prix se compare à **ce qu'un joueur gagne en une heure**, pas à un chiffre inventé.

| Niveau | 10 | 30 | 60 | 100 | 150 | 200 |
|---|---|---|---|---|---|---|
| Écus par heure (cible) | 450 | 750 | 1 200 | 1 800 | 2 550 | 3 300 |

Un objet commun de son niveau : une heure et demie. Une réparation après une mort : dix minutes. À simuler (`EconomySim`, `simulation_economie.luau`) avant tout réglage en jeu.

### 16.3 Ce qui fait entrer et sortir l'argent

| Entrées | Sorties |
|---|---|
| contrats, vente aux PNJ, coffres, primes | taxe de marché (12 %, 6 % en VIP), réparations, passeurs, loyers de boutique, matériaux de pari, amendes, chantiers, étage de guilde |

### 16.4 Boutiques et contrats entre joueurs [R75, R76]
- **Boutique louée** : à la semaine, dans une vraie maison de la ville, à décorer. Un vendeur PNJ tient le comptoir quand le joueur est absent. Les meilleurs emplacements passent aux enchères. Loyer impayé : les objets vont au coffre de la ville, rien n'est perdu.
- **Contrats entre joueurs** : « 200 fers à Selvent avant dimanche ». **Le jeu bloque l'argent** jusqu'à la livraison, puis paie. Affichés à la Tour et dans les auberges. Modèles à remplir, sans texte libre : cela marche aussi pour les joueurs qui n'ont pas accès au chat.
- Livré en retard : l'argent revient, la réputation de commerce baisse. Cette réputation se lit avant de signer.

### 16.5 Une chaîne complète, pour vérifier que tout est lié
> Une guilde veut tenir la Mine du Fer-Chantant. Il lui faut des armes. Un forgeron de Brasillon accepte, mais le bain de sève vient de Hautépine. Un marchand du Pacte y achète la sève et la confie à une escorte. Sur la Route du Fer, en zone sauvage, des pillards prennent un tonneau. La victime met une prime au tableau de la Tour. Un chasseur capture le pillard : prison. Là-bas, le pillard coud des bandages, et voit un prénom écrit sur une caisse.

Combat, forge, région, transport, crime, guilde, contrat, histoire : **huit systèmes, une seule soirée, aucun texte imposé.**

---

## 17. Vivre ensemble

### 17.1 Le groupe
Cinq joueurs au plus (`SocialConfig.party`), bonus de groupe existant. Le groupe se forme au Hall des quêtes, à l'auberge, ou par la roue de phrases (§21.4). Chacun garde son histoire ; aider un ami dans un chapitre déjà fini rapporte.

### 17.2 Maître et apprenti [R81]
- Un maître (métier au rang élevé, neuf feux conseillés) prend **deux apprentis au plus**. Le contrat se signe à la Salle des serments de la Tour.
- Il transmet **une technique** que l'apprenti ne peut pas trouver seul au même niveau : un feu, un geste, une recette. L'apprenti aide sur les grandes commandes.
- Les deux gagnent de l'expérience, un titre, et **leurs deux noms** sur les objets faits ensemble.
- C'est la suite de l'histoire : Haldren t'a appris, il n'est plus là, à toi. La première fois qu'on prend un apprenti après le chapitre 7, la forge du village dit une phrase.

### 17.3 La guilde de joueurs et son étage [R82, R83]
> **Changé par le créateur le 1er janvier 2027** : chaque joueur a AUSSI sa chambre, dans une place à part, améliorable en maison ; chaque ville a sa faction avec son étage (`docs/reprise/02_REGLES.md`).

On n'a pas de maison à soi : **on vit avec les siens**, à la Tour. Un joueur sans guilde dort aux dortoirs du niveau 8 ou à l'auberge [P18].

| Dans l'étage | Effet | Déjà dans le code |
|---|---|---|
| Aménagement libre (murs, meubles, trophées, bannières) | fierté, visites | `HousePlan`, 33 meubles, à agrandir |
| Atelier partagé | métiers, commandes de guilde | `CraftingData` |
| Coffre partagé, avec droits par rang | entraide | `Guild`, `ranks` |
| Grande table | repas de guilde, bonus de groupe | `Cooking` |
| Tableau des projets | but de la semaine | à créer |
| Porte du boss | **boss de guilde hebdomadaire** | `BossScaling` |

### 17.4 Les lieux à tenir [R80]
Huit lieux sur la carte (positions dans le JSON, catégorie `a_tenir`) : Scierie noire, Cimetière des Nefs, Salines hautes, Oasis des Trois-Palmes, Tourbière aux Lanternes, Forge ancienne d'Ardent, Fonderie de givre, Mine du Fer-Chantant.

- Bataille **à heure annoncée**, une ou deux fois par semaine. La guilde qui tient le lieu gagne une matière rare et une petite part des ventes locales.
- **Tout le monde peut encore récolter** : la guilde prélève une part, elle ne ferme pas la porte. Trop taxer fait fuir les clients.
- Une guilde tient deux lieux au plus. Les artisans comptent : réparer les portes, nourrir, soigner donnent des points comme combattre.

### 17.5 Les grands chantiers [R96]
Pont, port, route, col : le monde change **pour tous les serveurs** [P19]. Chaque métier apporte sa part : matériaux, travail, transport, protection, repas. Une plaque garde les noms des plus généreux et de tous les autres.

1. **Pas des Roseaux** [P20] : la route directe entre le Val d'Aube et le marais. Aujourd'hui, le détour fait environ 44 km ; la nouvelle route en fait 26.
2. **Pont du Couchant** : relie la steppe et la côte.
3. **Canal des deux eaux** : la troisième voie du chapitre 5.
4. **Refonte de la cloche** du Val d'Aube : l'épilogue. Chaque joueur y verse un peu de métal.

### 17.6 Les gestes de tous les jours [R84]
- **Cuisiner et manger ensemble** : un repas pris à table à plusieurs donne un bonus plus long. Plus il y a de plats de régions différentes, mieux c'est.
- **Pêcher** : selon l'heure, la météo, la marée. Poissons pour la cuisine, l'alchimie, le livre de collection. Certains ne mordent que sous la Fêlure ouverte.

---

## 18. Quêtes, guidage et habitants

### 18.1 Quatre sortes de quêtes [R89]

| Sorte | Longueur | Règle d'écriture | Où |
|---|---|---|---|
| **Petites histoires** | 3 à 6 étapes | quelqu'un veut quelque chose de simple, et il y a une raison qu'on découvre | villes, routes |
| **Contrats de guilde** | 5 à 15 minutes | toujours utile à une ville, à un chantier ou à un joueur | Tour, auberges |
| **Quêtes de métier** | selon le métier | on apprend une technique, on livre une vraie commande | maîtres |
| **Enquêtes** | libre | des indices, pas de marqueur ; on peut se tromper de coupable | dès le chapitre 3 |

Les 16 quêtes secondaires existantes (`SideQuestData`) sont réécrites sur ce modèle : même lieu, même personnage, une raison en plus.

**La règle des trois** : une quête donne quelque chose au joueur, change quelque chose pour un habitant, et montre un bout du monde.

### 18.2 Le guidage [R90]
Le monde guide d'abord : lumière, route, fumée, oiseaux, son. La carte **entoure une zone** ; elle ne montre pas un point. La flèche n'existe que pendant la première heure. Une option d'aide, désactivée par défaut, la garde pour ceux qui en ont besoin.

### 18.3 Une journée, une mémoire [R87]
- Chaque PNJ important a un lieu de travail, un repas, un sommeil, un abri quand il pleut (`NpcSchedule`).
- Les villes se souviennent de **vrais événements** : « La guilde des Sept a repris la mine », « Trois jours sans forge, depuis l'attaque ». Phrases à trous, remplies par les faits de `GameEvents` et de `WorldStateService`.
- Ils parlent aussi de **toi** : ton rang, ton dernier boss, ta prime.

### 18.4 L'amitié [R86]
Cinq paliers : *inconnu, visage, habitué, ami, proche*. Elle monte en parlant (une fois par jour), en aidant, en offrant **le bon cadeau** (deviné par l'observation, jamais donné par une liste). Un ami livre un indice, une recette, une quête cachée, une page du carnet, ou **vient aider** une fois dans un combat difficile. Données : `FriendshipData` (à créer), pour les 40 grands rôles seulement.

---

## 19. Les grands moments du monde

### 19.1 Quatre sortes d'événements [R93]

| Événement | Rythme | Ce qui se passe | Rôle des non-combattants | Conséquence |
|---|---|---|---|---|
| **La Fêlure s'ouvre** | 3 fois par semaine | des éclats tombent dans une région, les monstres se déchaînent | récolter, forger avant que l'éclat refroidisse | matières introuvables autrement |
| **Une ville attaquée** | 1 fois par semaine, signes 24 h avant | trois vagues, portes, incendies | réparer, cuisiner, soigner, évacuer | échec : **forge, coffre ou marché fermés 3 jours** |
| **Boss de monde** | annoncé la veille (`WorldBossSchedule`) | une des 38 créatures | pièges, potions, points faibles | butin selon la participation |
| **Fêtes de saison** | calendrier (`SeasonEventData`) | moisson, nuit des cendres, solstice, **anniversaire du ciel brisé** | recettes, décors, concours | objets de fête |

- **L'anniversaire du ciel brisé** : une fois par an, tous les joueurs reviennent au Val d'Aube et rallument une lanterne. Le nombre total de lanternes s'affiche dans le ciel.
- Les signes sont dans le monde avant d'être dans l'interface : oiseaux qui partent, cloches, réfugiés sur la route, prix du pain qui monte.
- **Un seul résultat pour tous les serveurs** [P19] : chaque serveur joue sa part, le total décide. Si 60 % des serveurs tiennent, la ville tient.

### 19.2 Entrer dans l'histoire [R95]
La **Salle des Chroniques** garde pour toujours : le premier vainqueur de chaque boss, le premier à finir chaque chapitre, le plus grand forgeron de chaque saison, la guilde la plus puissante, les fondateurs de chaque chantier, **et une page pour l'objet le plus célèbre du serveur**. Des livres que l'on feuillette, pas un tableau de scores.

---

## 20. Style, interface, son, textes

### 20.1 Les règles de style

| Règle | Détail |
|---|---|
| **Matières réalistes, lumière d'anime** [R6] | pierre, bois, métal détaillés ; ciel peint, contre-jours chauds, couleurs vives mais jamais plates |
| **Ivoire partout, or nulle part** (sauf le sceau) [R8, R100] | l'or brillant est réservé à : Fêlure, marques, voix, secrets, légendaires. Les filets de l'interface sont en or **mat** |
| **La fêlure** | motif commun : bord d'un cadre, vitrail, fenêtre d'or, bouclier. Une seule par écran |
| **Merveilles perdues** [R7] | cristal et machines = Âge des Sceaux ; toujours usées, rarement en marche ; jamais une ampoule dans une chaumière |
| **Chaque région a sa couleur** | dominante, ombre et accent dans `REFONTE_CARTE.md` ; l'interface ne change pas, le monde oui |

### 20.2 La palette de l'interface
Contrastes calculés sur l'ivoire `244,237,222` (ou, pour la seconde colonne, sur la nuit `28,23,19`). Le minimum lisible est 4,5.

| Usage | Sur ivoire (R,V,B) | Contraste | Sur nuit (R,V,B) | Contraste |
|---|---|---|---|---|
| Texte | 43,33,24 | 13,5 | 251,247,238 | 16,6 |
| Texte doux | 104,88,70 | 5,9 | 190,186,178 | 9,2 |
| Bien | 62,104,58 | 5,6 | | |
| Mal | 158,52,42 | 6,1 | | |
| Alerte cuivre | 150,78,30 | 5,3 | | |
| Commun | 98,98,98 | 5,2 | 190,186,178 | 9,2 |
| Rare | 38,92,168 | 5,7 | 122,176,240 | 7,9 |
| Épique | 122,60,172 | 5,9 | 198,150,240 | 7,6 |
| Légendaire | encre sur or vivant | | 240,190,72 | 10,3 |
| Filets (décor seulement, jamais du texte) | 201,162,75 | | 201,162,75 | |

Ces valeurs vont dans `Theme.lua`, sous des noms d'usage. **Aucune page n'écrit une couleur en direct.** Une rareté se reconnaît aussi par la forme du cadre, pour les joueurs daltoniens.

### 20.3 Deux familles de fenêtres [R97]
- **Le livre d'ivoire** : tout ce que le joueur possède. Page claire, tranche dorée mate, onglets en ruban.
- **La fenêtre d'or** : seulement quand la marque parle. Elle flotte, elle arrive d'elle-même, elle est rare. Si un joueur en voit plus de trois dans une soirée ordinaire, il y en a trop.

### 20.4 Chaque interface s'ouvre par un geste [R97, P22]
Le personnage fait le geste, **puis** l'interface prend exactement la place de l'objet.

| Interface | Le geste | Page du code |
|---|---|---|
| **Menu** | la main se lève, la marque s'allume, les boutons s'ouvrent en rond [R98] | `MainMenu`, `MenuView` |
| **Carte** | il sort un rouleau, le déroule ; le parchemin devient l'écran | `Minimap`, `MapRender` |
| **Inventaire** | il pose son sac, défait la boucle, l'ouvre | `InventoryPage` |
| **Journal** | il ouvre un carnet, cherche la page du doigt | `QuestJournalPage` |
| **Personnage, marque** | il regarde sa paume ; les trois axes apparaissent | `CharacterPage`, `DestinyPage` |
| **Classes** | un livre s'ouvre seul, les pages tournent | `ClassesPage` |
| **Forge, atelier** | il pose les mains sur l'établi, l'outil s'allume | `ForgePage`, `WorkshopPage` |
| **Marché, boutique** | le vendeur ouvre un registre ou soulève une toile | `MarketPage`, `ShopPage` |
| **Contrats** | il décroche une feuille du tableau | à créer |
| **Réglages** | rien : ouverture immédiate | `SettingsPage` |

- **Version longue** : 0,9 seconde au plus. **Version courte** : 0,2 seconde, en combat, en mode mouvements réduits, et **automatiquement dès la troisième ouverture rapprochée**.
- Le geste ne bloque jamais : l'interface répond dès la première touche. Un joueur attaqué range tout d'un coup.
- Les autres joueurs voient le geste. Une place de ville pleine de gens qui lisent une carte, c'est ça, un monde vivant.

### 20.5 À l'écran en jeu [R99]
En exploration : rien, ou presque. La vie et l'énergie apparaissent quand elles changent. Les compétences n'apparaissent qu'en combat. Pas de quête affichée en permanence. Sur téléphone : cibles tactiles de 44 pixels au moins, menu en rond au pouce.

### 20.6 Son et musique [R110]
Un thème par région, tous construits sur **la même petite mélodie** : la chanson de Tilda, cinq notes. On la reconnaît sans le savoir ; elle est complète seulement à la fin, quand la cloche refondue sonne juste.

| Région | Instruments | Le son qu'on n'oublie pas |
|---|---|---|
| Val d'Aube | vielle, flûte, cordes douces | la cloche fêlée |
| Sylvestres | harpe, bois graves | les cloches à brume |
| Côte | accordéon, cordes | la chaîne du port |
| Fanges | voix sans paroles, bois soufflés | des gouttes, puis un prénom |
| Steppes | cordes frottées, percussions de peau | le vent dans les rubans |
| Désert | cithare, verre frotté | le sable qui chante |
| Couronne | chœur lointain, cordes seules | la glace qui craque |
| Jungle | percussions de bois, flûtes | la pluie sur les feuilles, à trois hauteurs |
| Braise | cuivres, enclumes | la montagne qui respire |
| Confins | la même mélodie, à l'envers | rien, longtemps |

**Le silence est un instrument** : ouverture, Tilda, neige, mort de Haldren.

### 20.7 Textes et langues [R109, R112]
Français et anglais dès la sortie. Tous les textes passent par `Strings.lua` et `StringsEn.lua`. Les voix anglaises sont des salutations, sans sous-titres. Chaque personnage a **une façon de parler** en une ligne (Haldren : phrases de cinq mots ; Nell : jamais de point ; Morvane : toujours polie), tenue dans les deux langues. L'anglais est **réécrit**, pas traduit mot à mot.

---

## 21. Argent réel et règles Roblox

### 21.1 Ce qui se vend [R114]

| Produit | Règle |
|---|---|
| Tenues, teintures, auras, traces de pas | apparence seulement |
| Décoration de l'étage de guilde | apparence seulement |
| Passe de saison | la piste gratuite contient tout ce qui sert à jouer |
| VIP | taxe de marché 12 → 6 % ; aucun avantage en combat |
| **Livre de classe rare** (environ 1 999 Robux) | jamais épique ni légendaire ; **choisi, jamais tiré au hasard** ; lié au joueur, ni vendable ni volable ; le même livre s'obtient aussi en jouant [P21] |
| *Plus tard* : l'Analyste | dit où et comment obtenir un objet ; **ne révèle jamais un secret ni une quête rare** |
| *Plus tard* : montures plus rapides | vitesse plafonnée à celle de la meilleure monture obtenue en jeu |

> **À savoir** : `docs/monetisation_ethique.md` disait « aucune classe à vendre ». La réponse 114 change cette règle. Pour rester juste, la classe vendue doit être *différente*, pas *plus forte*. Il faut le dire clairement aux joueurs.

### 21.2 Ce qui ne se vend jamais
Écus, matériaux, réparations, chances de réussite, protections contre la perte, quêtes rares, informations sur les secrets.
**Raison** : les règles Roblox sur les objets aléatoires payants s'appliquent aussi quand de la chance est payée *indirectement*. Tant qu'aucun Robux ne touche la forge ni les tirages, on reste simple et honnête. Tout tirage affiche ses chances. Le code vérifie quand même `PolicyService` avant toute vente.

### 21.3 Publier
- Les règles de Roblox changent : **à relire sur la documentation officielle au moment de publier.**
- D'après la documentation lue pour ce plan : il faut un compte créateur vérifié, un questionnaire de contenu rempli honnêtement (combats sans sang, thème du deuil), et une première période ouverte aux 16 ans et plus avant d'atteindre les plus jeunes. C'est aussi **le bon moment pour les premiers vrais tests**.
- Avant cela, jusqu'à 10 amis d'âge proche peuvent essayer un jeu non publié [P25].

### 21.4 Le jeu doit marcher sans discuter par écrit
Une partie des joueurs n'a pas accès au chat. Donc : contrats à modèles, **roue de phrases traduites** (« Besoin d'un soigneur », « Je vends », « Suis-moi »), gestes, tableaux, échanges à deux validations. Rien d'essentiel ne passe par le texte libre. Tout nom choisi par un joueur est filtré par `TextService`.

---

## 22. La matrice des liens

C'est la réponse directe à « des game systems qui ont un rapport entre eux ».

### 22.1 Qui nourrit qui

| Système | Reçoit de | Donne à | Lieu et visage | Chapitre |
|---|---|---|---|---|
| **Combat** | armes et potions des artisans, règle de région, voie | matières, expérience, histoire des objets | Dojo de la Tour, Brune Estoc | 0 |
| **Récolte** | météo, carte, outils | artisans, marché, chantiers | régions, maîtres | 0 |
| **Forge et métiers** | récolte, monstres, neuf feux, plans rares | combat, marché, guerres, chantiers | villes, Haldren | 0 |
| **Cuisine et pêche** | récolte, marée, heure | groupe, expéditions, événements | Odile, Gaspard, Jorna | 0 |
| **Classe et voie** | livres, secrets, évolution | façon de voir le monde, énigmes à trois | Bibliothèque, marque | 0 |
| **La Tour** | rang, contrats, réputation | groupe, primes, étage de guilde | Pélagie | 1 |
| **Marché et transport** | artisans, prix par ville | écus, routes vivantes, crime | halles, Orsa Venn | 0, 2 |
| **Boutiques et contrats** | artisans, réputation de commerce | travail, livraisons | auberges, Paolo Reis | 2 |
| **Crime et prison** | transport, guerres | primes, secrets de la cathédrale | Thessa, 34 cellules | 2 |
| **Factions** | quêtes, choix, réputation | prix, accès, vol de quêtes, devises | six sièges | 1, 3 |
| **Mort** | combat, région, crime | réparation, cuisine, prudence | la voix | 0 |
| **Réparation** | mort, combat, événements | travail des artisans, fil d'or | artisans joueurs | 0 |
| **Maître et apprenti** | métiers, neuf feux | techniques, titres, noms sur les objets | Salle des serments | 7 (possible avant) |
| **Guilde et étage** | contrats, coffre, chantiers | guerres, boss, repas | Tour | 4 |
| **Lieux à tenir** | guildes, artisans | matières rares, prix, taxes | huit lieux | 4 |
| **Grands chantiers** | tous les métiers | routes, prix, accès, noms gravés | Pas des Roseaux | 3 |
| **Événements** | Fêlure, calendrier | matières, services des villes, mémoire des PNJ | villes | 1 |
| **Amitié** | dialogues, cadeaux, aide | indices, recettes, pages du carnet | 40 rôles | 0 |
| **Secrets et quêtes rares** | marque, voie, ciel, rumeurs, amitié | classes, plans, objets uniques, rumeurs | Bibliothèque, partout | 0 |
| **Donjons** | chapitre, artisans | matières de chef-d'œuvre, boss | un par région | tous |
| **Honneurs** | boss, chantiers, forge, guerres | nom gravé, fierté | Salle des Chroniques | 1 |
| **Histoire** | tout ce qui précède | ouvre chaque système | Haldren | tous |

### 22.2 Trois boucles
- **5 minutes** : voir quelque chose, y aller, récolter ou combattre, rapporter.
- **Une soirée** : préparer (cuisiner, réparer, s'équiper), partir en région, revenir plus riche, vendre ou fabriquer, laisser une trace.
- **Un mois** : un chapitre, un rang, un chantier, un lieu tenu, un secret.

Si un système n'entre dans aucune des trois, il est de trop.

### 22.3 Le test automatique : `tests/Liens.spec.lua` (à créer)
Il échoue si :
1. une ville n'a pas : un artisanat, une matière signature, un maître, une fête, un lieu à voir ;
2. un matériau actif n'a ni source, ni recette, ni acheteur ;
3. une espèce active n'a ni repaire, ni matière utile ;
4. un grand rôle n'a ni quête, ni horaire, ni secret d'ami ;
5. un choix d'histoire n'est jamais relu plus tard ;
6. une quête vise un lieu, un PNJ ou une créature qui n'existe pas ;
7. un système de `SystemLinks` (petite table à créer, une ligne par système) a moins de trois liens ;
8. un texte manque dans une des deux langues.

---

## 23. Les deux premières heures, minute par minute

C'est **la première chose à construire, et elle doit être parfaite** [R115].

| Minutes | Ce qu'on vit | Systèmes | Ce qu'on ressent |
|---|---|---|---|
| 0 à 4 | L'ouverture (§4) | bouger, esquiver, frapper | émerveillement, peur |
| 4 à 12 | La main bandée. Le village au matin. Trois voisins | dialogue, marque, premier regard | douceur |
| 12 à 25 | Ramasser le métal du géant, premier slime, **première arme, on lui donne un nom** | récolte, combat, forge en cinq gestes | fierté |
| 25 à 35 | La soupe, mangée à table avec les autres joueurs présents | cuisine, repas partagé | chaleur |
| 35 à 47 | Trois toits à réparer : on choisit comment aider | chantier, métiers | « le monde a changé » |
| 47 à 62 | La charrette de Nell, le chemin, une embuscade, Brèchemoulin, première vente | route, escorte, marché, mule | aventure |
| 62 à 70 | Première nuit. La marque chauffe. **Un secret rien qu'à soi** | secret personnel, voie | frisson |
| 70 à 95 | La cave qui respire, le Dormeur, le choix | donjon, équipe possible, conséquence | tension |
| 95 à 110 | Haldren pose des livres sur la table. Première classe. Le vieux livret | classe, voie, Tour des Feux | « c'est moi » |
| 110 à 125 | La Route de la Farine, la Tour de Haute-Garde, **Auréval au coucher du soleil** | mule, carte, panorama | l'immensité |
| 125 à 150 | Les portes, l'inscription des marqués, le portrait, la voiture blanche. On est libre d'aller où l'on veut | capitale, liberté | curiosité, un léger froid |

**Critères de réussite, vérifiés par le créateur en jouant** :
- aucune minute sans rien à faire ou à voir ; aucun texte de plus de 160 caractères ; aucun panneau de tutoriel plein écran ;
- le joueur a donné un nom à une arme, mangé avec quelqu'un, changé quelque chose dans le village, trouvé un secret, fait un choix ;
- à la fin, il peut dire en une phrase ce qu'il veut faire ensuite ;
- fluide sur un téléphone modeste (budget dans `REFONTE_CARTE.md`).

## 24. L'architecture technique

État du code relevé par lecture le 23 décembre 2026. Rien n'a été lancé dans Studio pour ce relevé.

### 24.1 Ce qui bloque aujourd'hui, à réparer en premier

| N° | Constat | Où | À faire |
|---|---|---|---|
| 1 | **Le prologue ne peut pas être fini** : personne n'émet `reach` ni `deliver`, et un monstre ordinaire est émis sans dire lequel | `GameEventMap.lua`, `WorldService.lua:563` | émettre `placeReached`, `deliveryDone`, et `monsterKilled` avec espèce et région |
| 2 | L'ouverture d'un dialogue n'émet peut-être pas `talk` (à vérifier en jeu) | `NpcService.lua:353`, `:694` | un seul point d'émission, à l'ouverture réelle |
| 3 | Dans les dialogues, **seul `giveXp` marche** ; objets et réputation sont notés comme donnés puis perdus ; les conditions `flag`, `quest`, `reputation` ne voient jamais rien ; aucune fenêtre n'affiche les arbres | `DialogueService.lua:73-105`, `DialogueFlow.lua` | fournir `contextOf`, appliquer tous les effets, brancher `DialoguePanel` |
| 4 | `StoryChapters` et `StoryProgress` ne sont utilisés par aucun service, et la chaîne refuse les embranchements | | `StoryService` nouveau, avec choix |
| 5 | **La mort n'a aucun prix** : `DeathService` n'est jamais démarré, même avec le drapeau | `init.server.lua` | §14, après la durabilité par objet |
| 6 | Un joueur ne peut pas en blesser un autre | `CombatService` | ajouter les zones **avant** les dégâts |
| 7 | Donjons, boss de monde et phases de boss sont des données sans combat réel | `DungeonData`, `WorldEventService`, `BossPhaseService` | `DungeonService`, puis vrais effets de phase |
| 8 | **Un objet équipé semble pouvoir être mis en vente** (lu dans le code, non reproduit) | `MarketLedger.lua:35` | refuser si équipé, avec un test |
| 9 | Boss qui réapparaissent en 6 secondes ; seul le dernier coup est récompensé | `WorldData.lua:18`, `WorldService.lua:550` | délai propre aux boss, brancher `LootShare` et `BossScaling` |
| 10 | L'esquive ne protège pas des attaques de base, et l'armure ne réduit pas les dégâts | `MonsterService.lua:401`, `CombatService.lua:182` | contraire à [R65] : esquive et armure doivent compter |

### 24.2 Le profil du joueur : version 11
Le schéma est **déjà en version 10** (`DataSchema.lua:134` ; `docs/profil_joueur.md` dit 9, à mettre à jour). La prochaine migration est la 11.

| Champ | Contenu |
|---|---|
| `storyFlags` | drapeaux du §5.13 |
| `mark` | dessin, éclats gagnés, cachée ou non |
| `factions` | publique, cachée, rangs, soupçon |
| `friendship` | identifiant de PNJ → palier (40 au plus) |
| `townStorage` | un coffre par ville ; remplace `storage` |
| `crime` | état, prime, peine restante |
| `mentor` | maître, apprentis, techniques transmises |
| `guildId`, `lastSafe`, `pages`, `collection` | courts |
| dans chaque objet | `durability`, `smithName`, `givenName`, `history` (12 lignes codées, bornées), `upgrade`, `storyItem` |

- `house` n'est pas effacé : ses meubles passent dans l'étage de guilde ou un carton à récupérer.
- **Piège de la perte de niveau** : `validate` exige que les points de statistiques correspondent au niveau. Perdre un niveau doit retirer 3 points et revérifier le plafond, sinon le profil devient illisible.
- Les piles d'inventaire et de marché doivent distinguer un objet signé ou nommé.
- Migration testée sur des profils des versions 1, 5, 9 et 10, plus un profil abîmé. Trois tests attendent « 10 » et sont à mettre à jour.

### 24.3 Trois niveaux de réalité

| Niveau | Exemples | Où c'est gardé |
|---|---|---|
| **À moi** | Apaisés, branches de la Fêlure, forge de Haldren éteinte, prix liés à un choix | profil, affiché chez le joueur (`StoryPhase`) |
| **À ce serveur** | monstres, combats, météo, étals | mémoire du serveur |
| **À tous** | chantiers, villes attaquées, lieux tenus, Salle des Chroniques, compteur de marqués, quêtes rares | **`WorldStateService`** (à créer) |

`WorldStateService` : `MemoryStore` pour ce qui bouge vite, `DataStore` pour ce qui reste, `MessagingService` pour prévenir. Aucun code n'utilise encore `MessagingService`. Chaque serveur garde une copie et **continue de marcher si le service tombe**. Le marché actuel vit dans la mémoire d'un serveur : la Halle des Échos et les boutiques louées en dépendent aussi.

Pour les PNJ propres à un joueur, le serveur garde un seul PNJ ; le client change son apparence et ses répliques selon les drapeaux. Rien de secret n'est envoyé à l'avance.

### 24.4 Modules à créer

| Module | Rôle | S'appuie sur |
|---|---|---|
| `StoryService`, `StoryPhase` | chapitres, choix, affichage personnel | `StoryProgress`, `QuestFlow` |
| `WorldStateService` | état commun à tous les serveurs | `ServerCategoryService`, `LeaderboardService` |
| `MarkService`, `MarkData` | regard, chaleur, menu | `RelicFlow` pour la forme |
| `FactionService`, `FactionData` | rangs, soupçon, missions doubles | `Reputation` |
| `RareQuestService`, `RareQuestData` | budget, tirage, vol | `AuditLog` |
| `HazardService`, `HazardData` | règle de chaque région | `Weather`, `StatusEffects` |
| `DungeonService` | versions privées, 1 à 5 joueurs (le code impose 3 aujourd'hui) | `DungeonGen` |
| `PvpZoneService`, `CrimeService` | zones, criminels, prison | `DuelRules` |
| `RepairService`, `ItemHistory` | durabilité, réparation, mémoire | `Durability`, `Smithing` |
| `GuildService` | guildes, étage, lieux à tenir | `Guild`, `HousePlan` |
| `ContractService` | argent bloqué, contrats entre joueurs | `Transaction`, `Auction` |
| `ShopRentalService` | boutiques louées | `Market`, `HousePlan` |
| `ChantierService` | grands chantiers | `WorldStateService` |
| `FriendshipService`, `MentorService`, `HonourHall` | amitié, apprentis, honneurs | `NpcSchedule`, `Leaderboard` |
| `SkyRiftController`, `InterfaceGestures` | ciel, gestes d'ouverture (client) | `PageManager` |

Faits de jeu à ajouter à `GameEvents` : `placeReached`, `deliveryDone`, `itemRepaired`, `itemMelted`, `itemNamed`, `playerDied`, `playerKilled`, `levelReached`, `contractDone`, `friendshipUp`, `projectGiven`, `secretFound`, `choiceMade`, `mealShared`, `guildJoined`. Une trentaine de succès attendent des faits que personne n'émet encore.

### 24.5 Les drapeaux, dans l'ordre d'allumage

| Phase (§25) | Drapeaux de `ServerConfig.features` |
|---|---|
| 1 | `settingsScreen`, `loadingScreen`, `keyBindings`, `preload`, `audioMix` |
| 2 | `dayNightWeather`, `footsteps`, `monsterModels` |
| 3 | `quests`, `tutorialHints`, `guide`, `dialogue`, `cinematics`, `characterSheet`, `mounts` |
| 4 | `social`, `rewards`, `death`, `bossTelegraph`, `training`, `lootTuning` |
| 5 | `trade`, `leaderboards`, `worldEvents` |
| 10 | `monetisation`, `liveOps`, `admin` |

- `house` reste coupé : son code sert à l'étage de guilde.
- **Allumer un drapeau ne suffit pas toujours** : `death`, `trade` et `settingsScreen` n'ont pas de démarrage écrit ; `mounts` attend un champ de profil ; `music` est allumé mais les 17 pistes n'ont aucun son.
- Chaque système nouveau ajoute son drapeau, coupé par défaut.

### 24.6 Les règles qui ne bougent pas
Le serveur décide de tout. Chaque message du client est vérifié et limité en fréquence. Un gain d'objet ou d'argent passe par une transaction. Aucun secret dans le client. Les noms choisis par les joueurs sont filtrés. Aucune clé dans un fichier.

### 24.7 Langues
539 textes existent dans les deux langues, mais **les dialogues, quêtes, noms de PNJ, succès, monstres et matériaux sont en français seulement**, écrits dans les fichiers de données. Avant d'écrire l'histoire, passer ces données à des clés de texte : cela évite de tout reprendre à la fin.

---

## 25. Le travail dans l'ordre

Chaque phase se termine par : tests verts, captures, essai du créateur, `docs/journal.md` à jour. **On ne commence pas la suivante avant son accord.**

| Phase | Ce qu'on fait | Terminé quand |
|---|---|---|
| **0. Préparer** | copie de la place, `nouveautés à intégrer/INTEGRATION.md`, premiers essais de la carte et des trois bâtiments dans Studio, mesures sur téléphone | les bâtiments s'ouvrent, les chiffres de performance sont connus |
| **1. Fondations** | palette ivoire et or, menu en rond, deux gestes d'ouverture (carte, sac), profil v11, état du monde partagé, types d'objectifs nouveaux, test des liens | on ouvre le menu par la marque ; les anciennes sauvegardes se chargent |
| **2. Terrain pilote** | cinq zones d'essai de `REFONTE_CARTE.md` | le créateur valide le style de chaque zone |
| **3. La tranche parfaite** | les deux premières heures (§23) : ouverture, Val d'Aube, Brèchemoulin, cave, route, arrivée | tous les critères du §23 |
| **4. La vie commune** | Auréval (premiers quartiers), Tour, contrats, factions publiques, marché, mort nouvelle, réparation, **chapitre 1** | dix joueurs trouvent quoi faire sans l'histoire |
| **5. Le monde s'ouvre** | chapitres 2 et 3, passeurs, boutiques, contrats entre joueurs, zones de combat, crime, faction secrète, premier chantier, premières quêtes rares | la chaîne du §16.5 fonctionne en vrai |
| **6. Les guildes** | chapitres 4 et 5, étage de guilde, lieux à tenir, Bibliothèque, évolution au niveau 100 | une guilde tient un lieu et le perd |
| **7. L'hiver** | chapitre 6, parvis et cloître, prison, amitié complète, événements de ville | |
| **8. Le feu** | chapitre 7, chefs-d'œuvre, maître et apprenti, forge-souvenir | |
| **9. La fin** | chapitre 8, combat final, épilogue, chemin du Revenant, septième devise | on peut finir le continent |
| **10. Finition** | équilibrage par simulation, performances, deux langues, publication | tout le §21.3 |

- Les tests avec de vrais joueurs viennent quand le continent est fini [R116]. D'ici là, chaque phase est essayée par le créateur, et par quelques amis s'il le veut [P25].
- Une région n'est « finie » qu'avec : ville, donjon, chapitre, espèces, règle, musique, secrets, deux langues.
- **À ne pas faire** : commencer dix régions à la fois ; ajouter une classe hors liste ; créer un système sans sa ligne au §22.

---

## 26. Risques et garde-fous

| Risque | Signe | Réponse |
|---|---|---|
| Continent trop grand, trop vide | plus d'une minute à cheval sans rien voir | densifier la route d'abord, le reste ensuite ; réduire si besoin |
| Performances sur téléphone | moins de 30 images par seconde | budgets par zone, modèles lointains, lieux séparés |
| Trop de systèmes à la fois | le joueur ne sait plus quoi faire | chaque chapitre n'en ouvre qu'un ou deux |
| La mort décourage | des joueurs partent juste après une mort | mesurer (`Funnel`), adoucir avant le niveau 20, jamais en silence |
| Le combat entre joueurs fait fuir | routes vides | plus de gardes, plus de détours sûrs, prime plus forte |
| Le secret central fuite | noms visibles dans les fichiers du client | noms neutres, textes envoyés au dernier moment par le serveur |
| L'histoire devient trop sombre | un joueur de 13 ans mal à l'aise | toujours un beau lieu, un geste tendre, jamais de violence montrée |
| La classe en Robux fâche | critiques | différente, pas plus forte ; obtenue aussi en jouant ; dit clairement |
| Perte de progression | anciennes sauvegardes illisibles | migration v11 testée sur de vraies copies avant tout |
| Le créateur est seul à valider | fatigue, retard | petites étapes visibles, une décision à la fois |

---

## 27. Lexique français / anglais

| Français | Anglais | Français | Anglais |
|---|---|---|---|
| la Fêlure | the Rift | la marque | the Mark |
| les marqués | the Marked | les Apaisés | the Stilled |
| la Fête des Lueurs | the Festival of Glows | le Tour des Feux | the Round of Fires |
| Guilde des Enclumes | the Anvil Guild | Lames d'Azur | the Azure Blades |
| Veilleurs d'Aube | the Dawn Wardens | Murmurants | the Whisperers |
| Sans-Sceau | the Sealless | Passeurs | the Ferrymen |
| le Primat | the High Prelate | la Tour de la Guilde | the Guild Tower |
| voie de la Forge / du Pacte / de la Vie | Path of Forge / Pact / Life | le Corps, la Main, le Nom | Body, Hand, Name |
| l'or vivant | living gold | acier de mémoire | memory steel |
| les Reflets (serveurs) | Reflections | un grand chantier | a Great Work |
| Revenant | Revenant | Halle des Échos | Hall of Echoes |

Les noms propres de villes et de personnes ne se traduisent pas.

*« Primate » veut aussi dire « singe » en anglais, d'où « High Prelate ».*

---

**En une phrase, pour ne jamais se perdre :** *un monde fêlé que des milliers de mains réparent, pendant qu'une voix très douce leur demande de tout réparer.*
