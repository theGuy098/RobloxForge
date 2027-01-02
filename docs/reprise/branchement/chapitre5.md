# Chapitre 5 « Le désert n'oublie rien » (c5_01 à c5_08)

Fichiers : `src/server/histoire/Chapitre5.lua`, `tests/Chapitre5.spec.lua`, cette note. Aucun remote, aucun texte dans
`shared/`, aucun nouveau drapeau (le chapitre suit `story`).

## Brancher : **après ou avec le chapitre 4** (jamais avant)
Sans `Chapitre4` dans la liste, `RecitComplet` range les quêtes « à venir » du chapitre 4 après le 5 : le contrôle des
niveaux échoue et `StoryService` ne démarre pas.

Dans `src/server/histoire/Chapitre2Recit.lua` :
```lua
local Chapitre5: any                                   -- sous « local Chapitre4: any »
	Chapitre5 = (require :: any)(here.Chapitre5)       -- branche Roblox, sous celle du 4
	Chapitre5 = (require :: any)("./Chapitre5")        -- branche tests, sous celle du 4
for _, chapitre in { Chapitre2, Chapitre3, Chapitre4, Chapitre5 } do
return RecitComplet.complete(Recit.build({ Prologue, Chapitre1, Chapitre2, Chapitre3, Chapitre4, Chapitre5 }))
```
(avec 6, 7, 8 : les ajouter à la suite, dans l'ordre). `Suite.lua`, `RecitComplet.lua`, `Drapeaux.lua` : **rien à
changer** (`eau` est déjà « écrit en c5_08, relu en c6_01 » ; le test lit encore le squelette c5 de `Suite`).

`tests/HistoireSimulation.spec.lua` est à étendre par le pilote : choix `serment` et `eau` dans `combinations()`,
fin attendue (`c4_01`, `c0,c1,c2,c3`), et `requires` de réputation pour le canal.

## Choix faits
- Mêmes quêtes, niveaux, choix et drapeau `eau` que le squelette ; chaque étape du squelette y est, avec des étapes en
  plus. Donjon `archives_ensablees` : pas de service, `standIn` = 14 bêtes (sauté si aucun monstre).
- Canal proposé seulement à « Connu » (100 points) à Cantelame **et** Selvent. Oasis et steppe toujours ouverts.
- Mina, Sef, Ozan et Verane (déjà dans `NpcData`) sont **déplacés** à leur place sur la nouvelle carte, comme au
  chapitre 3. Verane reste à Auréval, sur le parvis, puis la Réserve se joue à la Grande Bibliothèque.
- Récompenses (6 000 à 9 500 XP) : propositions, jamais équilibrées.

## Non prouvé ou manquant
- Rien joué dans Studio : positions, hauteur du sol, étages (Bibliothèque), taille des textes à l'écran.
- « Ton nom » : le texte dit « Ton nom. Le vrai » sans l'afficher (les scènes n'ont pas de variable de nom), et les
  noms d'autres joueurs du serveur ne sont pas montrés (PD §5.9).
- Choix de l'eau : prix, habitants et musique des deux villes ne changent pas ; seuls réputation et texte. Le grand
  chantier du canal n'est pas créé.
- Gravure, évolution de classe (niveau 100), Gardien de la Réserve en 3D, page cachée du sixième feu : non faits.
- Modèles et sons : aucun nouvel identifiant ; décors des points (stèle, registre, lutrin, borne) « à envoyer ».
