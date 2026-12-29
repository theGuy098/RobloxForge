# Lire et comprendre tout le jeu

Le créateur le demande expressément : **chaque fichier du dépôt est analysé**, une fois, par écrit. L'ancienne session a parfois réécrit des systèmes qui existaient, et laissé dormir des systèmes finis. Cette analyse évite les deux.

## 1. Ce qui est déjà prêt
`docs/analyse/` (rangé par le script 4) contient :
- **`REGISTRE.csv`** : 3 625 fichiers de texte. Pour chacun : lot, déjà lu ou non, taille, comment le lire, état dans le jeu, nombre de tests qui le citent, rôle.
- **`MONSTRES.csv`** : les 435 espèces et modèles, leur groupe et la décision du créateur.
- **`SYSTEMES.csv`** : chaque service, contrôleur et écran, avec **qui le lance** et dans quel profil. « personne » = il dort.

Le registre dit *où regarder*. Il a été calculé par un script : il ne remplace pas la lecture. « personne » a été confirmé à la main pour les modules cités dans `01_CONTEXTE.md` §4 ; les autres sont à vérifier.

```
python .claude/reprise/scripts/registre.py bilan     ce qui reste à lire
python .claude/reprise/scripts/registre.py lot 07    les fichiers du lot 07
python .claude/reprise/scripts/registre.py lu 07     marquer le lot 07, APRÈS avoir écrit sa fiche
python .claude/reprise/scripts/registre.py           remettre à jour après un changement du dépôt
```
Un fichier modifié après lecture repasse à « relire ». Dans le clone allégé, les fichiers 3D absents du disque disparaissent de la liste : c'est normal.

## 2. Les trois façons de lire
| `lecture` | À faire |
|---|---|
| `entier` | tout lire. C'est le cas du code du jeu et des documents qui commandent |
| `structure` | grandes tables, tests, outils, anciens documents : but, format, nombre d'entrées, trois exemples, qui s'en sert, et les titres des tests |
| `role` | scripts Blender et données calculées d'Atelier : à quoi ça sert, qui le produit. Pas le détail |

Les modèles 3D, images et sons ne se lisent pas : utilise `docs/chantiers/INVENTAIRE_DECOR.md` et `INVENTAIRE_CREATURES_OBJETS.md`. N'ouvre jamais `docs/refonte/INVENTAIRE_MODELES.json` ni `session_claude_code_reprise.jsonl`.

## 3. L'ordre, avec trois portes
Tout lire représente environ 13 Mo de texte, soit plusieurs millions de tokens. Lance **tous les lots en parallèle**, un `lecteur` par lot, dans l'ordre du tableau si la limite tombe avant la fin. Rien n'est relu deux fois.

**Porte 1. Avant toute modification du code.** Les documents, toi-même ; les lots, avec des `lecteur` (Haiku 5.5), puis tu lis leurs fiches et tu contrôles. Prends des notes dans `docs/analyse/fiches/` après **chaque** document et chaque lot : ta conversation sera résumée en route, tes fiches non :
1. `docs/refonte/QUESTIONS_REPONSES.md`, `PLAN_DIRECTEUR.md` (par sections, en entier), `FEUILLE_DE_ROUTE.md`, `TERRITOIRES.md`, la fin de `boucle_agents.md`, `GUIDE_INTERFACES_ET_JEU.md` ;
2. les lots **01, 02 et 03** (démarrage, sauvegarde, progression) ;
3. `SYSTEMES.csv` en entier ;
4. tu écris la première version de `docs/analyse/JEU.md` (§5) et tu la résumes au créateur en dix lignes.

**Porte 2. Avant de toucher à un domaine.** Tous ses lots sont lus et leurs fiches écrites :
| Lots | Domaine |
|---|---|
| 04 à 09 | combat |
| 10 à 14 | monstres et boss |
| 15 à 18 | objets et artisanat |
| 19 à 22 | interface |
| 23, 24 | économie |
| 25 à 29 | histoire, quêtes, habitants |
| 30, 31 | social |
| 32 à 34 | donjons, monde vivant, crime |
| 35 à 40 | carte, lumière, son |
| 41 à 49 | documents |
| 50 à 56 | outils et chaîne 3D |
| 57, 58 | divers |

Dans l'ordre du plan : interface, puis monstres et combat, puis objets, puis le reste.

**Porte 3. Avant la première version publiée.** `bilan` affiche tous les lots lus. Ceux d'Atelier (50 à 56) passent en dernier.

## 4. La fiche d'un lot
`docs/analyse/fiches/<numéro>_<domaine>.md`, deux pages au plus :
1. **Une ligne par fichier** : ce qu'il fait vraiment, qui l'appelle, ce qu'il appelle. Aucun fichier oublié.
2. **Comment ça marche ensemble** : du geste du joueur jusqu'à la sauvegarde, avec les noms des fonctions et des remotes.
3. **État** de chaque système, un seul mot : `EN LIGNE`, `PRÊT À BRANCHER`, `INCOMPLET` (dire quoi), `DOUBLON` (dire de qui), `DÉPASSÉ`.
4. **Pour brancher** : drapeau, lignes d'init, remotes, textes, champ de sauvegarde, objets attendus dans la place.
5. **Pièges et bugs vus**, avec fichier et ligne.
6. **Écarts avec le plan directeur** et avec `GUIDE_INTERFACES_ET_JEU.md`.

Interdit : recopier du code, écrire « semble » sans dire ce qui le prouverait, juger un fichier à son nom.
**Contrôle du pilote** : ouvre au hasard trois fichiers du lot. Si la fiche se trompe sur un seul, le lot est relu.

## 5. Le résultat : `docs/analyse/JEU.md`
Quatre pages, la référence de toutes les séances suivantes :
1. le jeu tel qu'il se joue **aujourd'hui**, minute par minute ;
2. la carte des systèmes : qui nourrit qui ;
3. le tableau **branché / prêt / incomplet / à créer / dépassé** ;
4. les doublons, et lequel on garde (par exemple `ForgeService` et `ForgeGestesService`, `GatherService` et `GatherRegionService`, `NpcService` et `NpcValDAubeService`) ;
5. les dix risques les plus graves ;
6. ce qui change dans `08_PLAN.md` à cause de ce que tu as appris. **Tu peux corriger le plan** : dis au créateur quoi et pourquoi.

Les fiches et `JEU.md` partent sur GitHub. Le dépôt est public : pas de révélation de l'histoire au-delà de ce qui y est déjà, pas de donnée personnelle.
