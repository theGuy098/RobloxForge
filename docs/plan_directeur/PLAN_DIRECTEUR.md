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

0. [À lire d'abord](#0-à-lire-dabord) · 1. [L'âme du jeu](#1-lâme-du-jeu) · 2. [Ce qui est remplacé](#2-ce-qui-est-remplacé) · 3. [La vérité du monde](#3-la-vérité-du-monde) · 4. [L'ouverture](#4-louverture--4-minutes) · 5. [L'histoire](#5-lhistoire-du-premier-continent) · 6. [Les factions et les devises](#6-les-factions-et-les-devises) · 7. [Les villes](#7-les-villes) · 8. [Les trois bâtiments géants](#8-les-trois-bâtiments-géants) · 9. [Les 40 grands rôles](#9-les-40-grands-rôles) · 10. [La marque, les voies, les classes](#10-la-marque-les-voies-les-classes) · 11. [La progression](#11-la-progression--le-corps-la-main-le-nom) · 12. [Les secrets](#12-les-secrets-et-les-quêtes-rares) · 13. [Combat, monstres, donjons](#13-combat-monstres-boss-donjons) · 14. [Mort, PvP, crime](#14-mort-combat-entre-joueurs-crime) · 15. [Objets et artisanat](#15-objets-et-artisanat) · 16. [Économie](#16-économie) · 17. [Vivre ensemble](#17-vivre-ensemble) · 18. [Quêtes et habitants](#18-quêtes-guidage-et-habitants) · 19. [Les grands moments](#19-les-grands-moments-du-monde) · 20. [Style, interface, son, textes](#20-style-interface-son-textes) · 21. [Argent réel et règles Roblox](#21-argent-réel-et-règles-roblox) · 22. [La matrice des liens](#22-la-matrice-des-liens) · 23. [Les deux premières heures](#23-les-deux-premières-heures-minute-par-minute) · 24. [L'architecture technique](#24-larchitecture-technique) · 25. [Le travail dans l'ordre](#25-le-travail-dans-lordre) · 26. [Risques et garde-fous](#26-risques-et-garde-fous) · 27. [Lexique](#27-lexique-français--anglais)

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
| 9 régions, continent de 60 km de **rayon** | 10 régions dessinées, continent de 60 km de **large** [R45, R53] | voir `REFONTE_CARTE.md` |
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
- Alors il a **arraché la marque de son ami** pour commencer. La main de Haldren est restée brûlée [R91]. Ils ne se sont plus jamais parlé.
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
| Ch. 1 | Des marqués disparaissent | Que la cathédrale en est la cause |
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
| Dernière tentation | « Dis-nous un nom. » puis le nom donné à la lanterne, la première minute |

**Le symbole du jeu suit le même plan** [R11] : le sceau brisé en trois se referme un peu à chaque chapitre, sur l'écran titre et dans le journal. Le joueur y voit sa progression. Au dernier choix, il comprend que c'était celle de la voix.

---

## 4. L'ouverture : 4 minutes

Objectif : à la fin, le joueur sait bouger, courir, esquiver et frapper, il a peur, il a souri, et il veut savoir à qui est la voix [R17, R21, R22].

| Temps | On voit | On joue | On apprend | Son |
|---|---|---|---|---|
| 0:00 | Noir. Une phrase en ivoire : « *Pour qui allumes-tu ta lueur, cette année ?* » | rien | | le feu, des rires au loin |
| 0:10 | Le Val d'Aube au crépuscule. Guirlandes, tables, enfants. La cloche fêlée domine la place | on marche vers la forge | se déplacer, regarder | thème du village, vielle et flûte |
| 0:40 | **Haldren** répare une lanterne, couture grise. Il te la tend sans lever les yeux : « Elle éclaire. C'est tout ce qu'on lui demande. » | on prend la lanterne | interagir | marteau, braise |
| 1:00 | Quatre rubans : *quelqu'un de ma famille · un ami · un animal · quelqu'un que je n'ai pas encore perdu* | **on choisit** [P2] | choisir une réponse | |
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
