# Histoire principale : chapitres 1 à 6

> Statut : **proposition à valider par le créateur**. Trame écrite pour `src/shared/data/StoryChapters.lua`,
> logique dans `src/shared/logic/StoryProgress.lua`. Sources : `docs_studio/bible_monde.txt` (§3, §5, §6, §7),
> `docs_studio/zones.txt`, `docs_studio/glossaire.txt`, prologue (`MainQuestData.lua`), `Bestiary.lua`,
> `NpcData.lua`, `PlateauData.lua`, `AchievementData.lua`. Tout ce qui n'est pas dans la bible est marqué
> « à valider » dans les données.

## 1. Fil conducteur

Le prologue (huit quêtes, d'Anse-aux-Mouettes à Auréval) présente le monde. L'intrigue principale reprend
là où il s'arrête et pose une seule question, déjà présente dans la bible (§5, « Mystères ») :
**pourquoi les Revenants reviennent-ils, et qui a brisé le premier Sceau ?**

Le joueur suit la trace des trois Sceaux (Forge, Pacte, Vie) dispersés après la Rupture, puis remonte jusqu'à
l'atelier du Premier Forgeron, sous le plateau d'Auréval. Chaque chapitre ajoute une pièce :

| Chapitre | Pièce trouvée | Lien avec la bible |
|---|---|---|
| 7 Champs de Sel (intermédiaire) | Aucune pièce : le moulin tient les digues, le Meunier Fendu garde la meule | Veilleurs, Brèchemoulin (bible §3) |
| 8 Sylve Grise (intermédiaire) | Aucune pièce : le Cerf Blanc des Brumes marque les anciennes routes | Hautépine, Sylve Grise (bible §3) |
| 1 Brume-Noire | Fragment du **Sceau du Pacte**, gardé dans l'eau | Murmurants, « Voix de Brume-Noire » (§5, §7) |
| 2 Col Noir | Trace du **Sceau de la Forge**, refondu dans les lingots | Forge, Cruxmont (§3.3, §6) |
| 3 Sablerune | **Archives** : la Rupture était un choix, pas une guerre | Archives enfouies de Sablerune (§5) |
| 4 Couronne Blanche | **Sceau de Vie** encore vivant dans la glace | Sceau de Vie (§5), Gardien du col (§3.8) |
| 5 Cendres Vives | **Atelier du Premier Forgeron** : sa signature sur chaque lame | Ruines et ateliers (§5) |
| 6 Antique Couronne | **Souvenir du Premier Forgeron** : la révélation | Chambre sous le plateau (`PlateauData.chamber`) |

Les trois Sceaux ne sont pas des objets : ce sont des fragments narratifs. Aucun n'est encore un objet du
jeu, ce qui doit être décidé côté monde (voir §7).

## 2. Les huit chapitres

Les chapitres 7 et 8 sont intermédiaires : ils comblent les niveaux 25 à 54 entre le prologue et le chapitre 1.
Leur numéro est un identifiant stable, pas l'ordre de jeu : l'ordre réel est celui de la liste des chapitres.

| # | Titre | Région (niveaux bible) | Zone de farm | Boss final | Récompense de chapitre |
|---|---|---|---|---|---|
| 1 | Les eaux de Brume-Noire | Brume-Noire (55 à 80) | `zone_brume_noire` | Mère des Noyés | 6 000 XP, 1 500 écus, 4 cuirs tannés, titre « Vainqueur de Mère des Noyés » |
| 2 | Le fer de Cruxmont | Col Noir (75 à 110) | `zone_col_noir` | Contremaître de Fer | 15 000 XP, 3 000 écus, 8 lingots de fer, titre « Vainqueur du Contremaître de Fer » |
| 3 | Les rouleaux de Sablerune | Sablerune (105 à 135) | `zone_sablerune` | Archiviste Desséché | 25 000 XP, 5 000 écus, 6 cristaux de givre, titre « Vainqueur de l'Archiviste Desséché » |
| 4 | Le Sceau dans la glace | Couronne Blanche (130 à 160) | `zone_couronne_blanche` | Gardien du Col Glacé | 35 000 XP, 8 000 écus, 8 cristaux de givre, titre « Vainqueur du Gardien du Col Glacé » |
| 5 | La signature de Brasillon | Cendres Vives (155 à 185) | `zone_cendres_vives` | Cendrier Premier | 45 000 XP, 12 000 écus, 8 braises pures, titre « Vainqueur du Cendrier Premier » |
| 6 | Le Souvenir du Premier Forgeron | Antique Couronne (180 à 199) | `zone_antique_couronne` | Souvenir du Premier Forgeron | 60 000 XP, 20 000 écus, 6 cristaux de givre, 6 braises pures, titre « Vainqueur du Souvenir du Premier Forgeron » |

Les titres de récompense sont les titres de victoire déjà définis dans `AchievementData.lua` (un par boss).

### Chapitre 1, Les eaux de Brume-Noire
Les tourbières gardent sous l'eau des corps non réclamés. Mère Corvane, des Murmurants, reconnaît les mains
du joueur et lui demande de retrouver une part du Sceau du Pacte. La crypte ne s'ouvre qu'à qui porte un
objet maudit. La Mère des Noyés garde le fragment.
**Révélation** : le Sceau du Pacte n'a pas été perdu ; des maîtres l'ont plongé dans l'eau pour le cacher.

### Chapitre 2, Le fer de Cruxmont
Le Col Noir a fondu une part des armes des Revenants. Les coulées de Cruxmont se refroidissent : quelque
chose gêne la galerie. Le Contremaître de Fer garde la fonte, avec des ordres anciens sans maître.
**Révélation** : le Sceau de la Forge a été fondu dans les lingots de la mine ; Cruxmont l'a porté sans le savoir.

### Chapitre 3, Les rouleaux de Sablerune
L'Archiviste Mina, à Cantelame, cherche une copie de la Rupture écrite de la main d'un maître. Elle se trouve
dans les Archives enfouies, gardées par l'Archiviste Desséché.
**Révélation** : la Rupture n'était pas une guerre entre Sceaux, mais un choix fait en silence par les maîtres.

### Chapitre 4, Le Sceau dans la glace
Vigile-sur-Neige tient le col. La Guérisseuse Lunne soigne ceux qui reviennent du plateau : ils ne saignent
plus, ils gèlent. Une lumière sous la glace est celle du Sceau de Vie. Le Gardien du Col Glacé le veille.
**Révélation** : le Sceau de Vie repose dans la glace de la Couronne Blanche, et il respire encore.

### Chapitre 5, La signature de Brasillon
Brasillon forge au bord du cratère avec une braise qui ne s'éteint pas. Le Cendrier Yuu reconnaît sur les
lames une signature ancienne. La faille mène à l'atelier du Premier Forgeron, protégé par le Cendrier Premier,
dernière flamme d'un forgeron qui refusait de mourir.
**Révélation** : le dernier atelier du Premier Forgeron est à Brasillon, et sa signature est sur chaque lame.

### Chapitre 6, Le Souvenir du Premier Forgeron
Grande Archiviste Verane rassemble les marques trouvées dans quatre villes ; elles pointent vers le plateau
d'Auréval. La chambre sous le plateau garde le Souvenir du Premier Forgeron, qui réclame qu'on décide à sa place.
**Révélation** (à valider, réponse à la question « qui a brisé le premier Sceau ? ») : le Premier Forgeron
a brisé le premier Sceau lui-même, pour que nul ne rappelle plus les morts ; les Revenants en sont le reste.
**Épilogue ouvert** : le Sceau de Vie attend une décision, et les Revenants ont un nom à donner au maître
qui les a faits. Aucune suite n'est écrite.

## 3. Personnages

Tous les PNJ ci-dessous existent dans `NpcData.lua` (identifiant `<lieu>_<rôle>`). Le rôle « donneur » donne
les quêtes, « habitant » porte la lore, « marchand » et « passeur » servent aux remises et aux trajets.

| Lieu | Habitant (lore) | Donneur (quêtes) | Marchand | Passeur |
|---|---|---|---|---|
| Croquevase | Mère Corvane (Murmurants) | Apothicaire Ysmé | Marchand Gorse | Perchiste Aldo |
| Cruxmont | Fondeuse Oda | Chef de fosse Barrak | Intendante Moire | Muletier Horn |
| Cantelame | Archiviste Mina | Négociant Sef Alir | Épicière Daria | Caravanier Ozan |
| Vigile-sur-Neige | Guérisseuse Lunne | Maréchale Thessa | Cantinier Ruben | Traîneau Sivi |
| Brasillon | Cendrier Yuu | Forge-maître Kolven | Revendeuse Cyra | Convoyeur Brasc |
| Auréval | Grande Archiviste Verane | Haut Enclumier Garrick Sol | Maître des Halles Paolo Reis | Maîtresse de poste Ilda |

## 4. Quêtes

Les quêtes se suivent dans une seule chaîne, du prologue au chapitre 6 (48 quêtes, 8 par chapitre). Le
niveau est celui du joueur requis pour que l'objectif progresse. Les quêtes marquées « (placeholder) »
désignent un lieu qui n'existe pas encore.

| Id | Niveau | Titre | Donneur |
|---|---|---|---|
| ch1_q1 | 55 | Les mains qui se souviennent | `croquevase_habitant` |
| ch1_q2 | 58 | Les herbes pâles | `croquevase_donneur` |
| ch1_q3 | 62 | Les crapauds de tourbe | `croquevase_donneur` |
| ch1_q4 | 66 | Le murmure | `croquevase_habitant` (placeholder) |
| ch1_q5 | 70 | Des cuirs pour la traversée | `croquevase_marchand` |
| ch1_q6 | 73 | Le pont des noyés | `croquevase_donneur` (placeholder) |
| ch1_q7 | 77 | Les feux-follets | `croquevase_habitant` |
| ch1_q8 | 80 | La Mère des Noyés | `croquevase_donneur` |
| ch2_q1 | 82 | La fonderie froide | `cruxmont_habitant` |
| ch2_q2 | 86 | Le fer de la fosse | `cruxmont_donneur` |
| ch2_q3 | 91 | Les golems de schiste | `cruxmont_donneur` |
| ch2_q4 | 95 | Le moule | `cruxmont_habitant` |
| ch2_q5 | 99 | Le passage du Muletier | `cruxmont_passeur` (placeholder) |
| ch2_q6 | 103 | Les chauves-souris de fosse | `cruxmont_donneur` |
| ch2_q7 | 107 | Le marteau sans maître | `cruxmont_habitant` |
| ch2_q8 | 110 | Le Contremaître de Fer | `cruxmont_donneur` |
| ch3_q1 | 113 | Les rouleaux de Cantelame | `cantelame_habitant` |
| ch3_q2 | 116 | Le grain des caravanes | `cantelame_donneur` |
| ch3_q3 | 119 | Les scorpions de verre | `cantelame_donneur` |
| ch3_q4 | 122 | Le puits des Archives | `cantelame_habitant` (placeholder) |
| ch3_q5 | 125 | Les momies de sel | `cantelame_donneur` |
| ch3_q6 | 128 | La copie de la Rupture | `cantelame_habitant` |
| ch3_q7 | 131 | Les vers des dunes | `cantelame_donneur` |
| ch3_q8 | 135 | L'Archiviste Desséché | `cantelame_habitant` |
| ch4_q1 | 138 | Le col des vents | `vigile_sur_neige_donneur` |
| ch4_q2 | 142 | Les gelés du col | `vigile_sur_neige_habitant` |
| ch4_q3 | 146 | Les loups blancs | `vigile_sur_neige_donneur` |
| ch4_q4 | 150 | Le givre qui respire | `vigile_sur_neige_donneur` |
| ch4_q5 | 154 | Un manteau pour la garnison | `vigile_sur_neige_marchand` |
| ch4_q6 | 157 | Les revenants gelés | `vigile_sur_neige_donneur` |
| ch4_q7 | 159 | L'Escalier des Veilleurs | `vigile_sur_neige_donneur` (placeholder) |
| ch4_q8 | 160 | Le Gardien du Col Glacé | `vigile_sur_neige_donneur` |
| ch5_q1 | 162 | Le dernier atelier | `brasillon_donneur` |
| ch5_q2 | 166 | La braise qui ne s'éteint pas | `brasillon_donneur` |
| ch5_q3 | 170 | Les salamandres | `brasillon_habitant` |
| ch5_q4 | 174 | Les marques | `brasillon_donneur` |
| ch5_q5 | 177 | Les forgerons calcinés | `brasillon_donneur` |
| ch5_q6 | 180 | La faille de Brasillon | `brasillon_habitant` (placeholder) |
| ch5_q7 | 183 | La signature | `brasillon_marchand` |
| ch5_q8 | 185 | Le Cendrier Premier | `brasillon_donneur` |
| ch6_q1 | 188 | Les ruines de la Couronne | `aureval_habitant` |
| ch6_q2 | 190 | Les sentinelles | `aureval_donneur` |
| ch6_q3 | 192 | La chambre du plateau | `aureval_habitant` (placeholder) |
| ch6_q4 | 194 | Les ombres des Archives | `aureval_donneur` |
| ch6_q5 | 195 | Le Sceau rassemblé | `aureval_habitant` |
| ch6_q6 | 196 | Des lingots pour le seuil | `aureval_marchand` |
| ch6_q7 | 198 | Les statues veilleuses | `aureval_donneur` |
| ch6_q8 | 199 | Le Souvenir du Premier Forgeron | `aureval_habitant` |

## 5. Lieux et boss

- **Villes de l'intrigue** (existantes, `ContinentData.cities`) : Croquevase, Cruxmont, Cantelame,
  Vigile-sur-Neige, Brasillon, Auréval. Auréval est le point de départ (prologue, zone sûre).
- **Zones de farm** (existantes, `Bestiary.zones`) : une par chapitre (`zone_brume_noire`, `zone_col_noir`,
  `zone_sablerune`, `zone_couronne_blanche`, `zone_cendres_vives`, `zone_antique_couronne`).
- **Boss finaux** (tous réels, dans la zone de leur chapitre) : `mere_des_noyes`, `contremaitre_de_fer`,
  `archiviste_desseche`, `gardien_du_col_glace`, `cendrier_premier`, `souvenir_du_premier_forgeron`.
- **Boss secondaire** : `statue_veilleuse` (chapitre 6, quête 7), gardienne du seuil.
- **Chambre du plateau** : `PlateauData.chamber` (rayon 90, boss `souvenir_du_premier_forgeron`), à relier
  aux entrées `entree_1` à `entree_8` de `PlateauData.lua`.

## 6. Règles d'événements (pour la couche serveur)

La logique reprend celle du prologue (`MainQuest.lua`). Les types d'objectifs sont les six existants ; la
logique n'en ajoute aucun. Trois conventions doivent être respectées par le serveur :

1. **Boss** : un objectif `kill` vise soit une zone (on compte les créatures), soit un boss réel. Pour un
   boss, le serveur émet `{ type = "kill", target = <id du boss>, amount = 1 }` à sa mort.
2. **Niveau** : le serveur envoie `{ type = "level", level = n }` à la connexion puis à chaque montée de
   niveau. Sans cet événement, toutes les quêtes restent bloquées (changement `locked`).
3. **Récompenses** : `questDone` porte la récompense de la quête ; `chapterDone` porte celle du chapitre
   (écus, XP, matériaux, titre) ; `storyDone` porte le texte de l'épilogue du dernier chapitre.

La sauvegarde est une chaîne compacte (`StoryProgress:serialize()`, de la forme `v1|quête|objectif|compteur|niveau`).

## 7. À créer côté monde

Les quêtes suivantes désignent un lieu ou un objet qui n'existe pas dans les données. Elles sont marquées
`placeholder = true` et ne sont pas vérifiées contre le catalogue.

| Identifiant | Quête | Ce qu'il faut créer | Source |
|---|---|---|---|
| `cryptes_de_brume_noire` | ch1_q4 | Crypte ouverte à qui porte un objet maudit | bible §5, §7 (« Voix de Brume-Noire ») |
| `pont_des_noyes` | ch1_q6 | Vieux pont et grille menant à la crypte | proposition, non présent dans la bible |
| `trouee_de_cruxmont` | ch2_q5 | Tunnel reliant Brume-Noire et Col Noir | bible §3.5 |
| `archives_enfouies_sablerune` | ch3_q4 | Puits des Archives enfouies, sous le sable | bible §5 |
| `escalier_des_veilleurs` | ch4_q7 | Escalier vers la chambre du Gardien | bible §3.5 |
| `faille_de_brasillon` | ch5_q6 | Faille saisonnière vers l'atelier | bible §3.5 |
| `chambre_du_plateau` | ch6_q3 | Seuil de pierre noire, rampe nord | `PlateauData.chamber` (à identifier) |

**Objets narratifs à décider** : les trois fragments de Sceau (Pacte, Forge, Vie) sont cités dans les
synopsis mais n'existent pas comme objets. S'il faut les donner en main, les créer dans `MaterialData` ou
en objets de quête.

**Lieux nommés dans la bible mais absents des données** : Trouée de Cruxmont, Escalier des Veilleurs, Faille
de Brasillon, Archives enfouies de Sablerune, Cryptes de Brume-Noire, Relais de caravane.

## 8. Points à valider et fragilités

- **Trou de niveau après le prologue** : le prologue finit au niveau 24 (`prologue_aureval`). Le chapitre 1
  commence au niveau 55 (région Brume-Noire de la bible). Il y a donc 31 niveaux sans étape de l'histoire.
  Il faut un chapitre intermédiaire (par exemple Sylve Grise, niveaux 35 à 60 dans la bible) ou des quêtes de
  transition. C'est la décision de conception la plus importante à prendre.
- **Niveaux des régions** : la bible donne les plages des régions ; `Bestiary.lua` donne d'autres plages pour
  les zones de farm (par exemple `zone_brume_noire` : 60 à 89 contre 55 à 80 dans la bible). Les chapitres
  suivent la bible. À harmoniser avec le bestiaire.
- **Révélations** : la révélation du chapitre 6 répond à la question ouverte de la bible (§5) et doit être
  validée par le créateur. Les autres révélations et les épilogues sont aussi marqués « à valider ».
- **Économie** : les XP et écus suivent l'ordre de grandeur de la courbe d'XP (`T(n) × (40 + 4n)`), sans
  équilibrage. À confirmer par la simulation économique.
- **Noms** : tous les noms de PNJ, de lieux et de boss viennent des données existantes ou de la bible. Aucun
  nom d'Overgeared n'est utilisé. Les noms propres ajoutés (pont des noyés, chambre du plateau) sont provisoires.
