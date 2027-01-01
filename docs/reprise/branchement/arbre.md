# Branchement : arbre de la marque

**Drapeau** : `arbreMarque` (éteint). Tout est branché ; **rien à ajouter** dans les fichiers réservés. La conversion
du profil est **définitive** (voir `sauvegarde.md`). Chiffres : `ProgressionData.arbre`.

**Techniques** (`logic/ArbreTechniques`, anneaux 1 à 20, quatre par branche) : la première prise dans une branche donne
une compétence commune utilisable sans classe, les trois suivantes l'améliorent. Branches 1 à 12 : Cogne, Secousse,
Flèche vive, Coup bas, Trait de braise, Éclat de givre, Garde haute, Carapace de glace (Endurance), Baume, Cantique,
Carreau, Carreau d'entrave. Sans la classe : dégâts à 60 %, soins et boucliers à 12 %, garde à 40 %, recharge x3.
Avec la classe : la sienne, améliorée. Le serveur relit le profil ; **aucun champ de sauvegarde neuf**.

**Barre** : classe d'abord, arbre dans les cases libres ; « Mettre dans la barre » (fiche du nœud) prend la dernière
case. Ce choix dure la partie seulement. Pour le garder, l'agent `sauvegarde` ajouterait `arbre.barre` (liste
facultative, 4 identifiants au plus) et un remote.

**Effets sans classe** (`logic/ArbreEffets`, 2 % par point) : Endurance, coups reçus en moins (12 % au plus) ;
Agilité, esquive (15 %) ; Esprit, vie rendue hors combat (15 %).

**Clefs à règle** (9 sur 12) : 1, 3, 7, 9 comme avant ; 4 recharge des techniques -15 %, coût +20 % ; 5 force +15 %,
coût +25 % ; 8 coups reçus -8 %, esquive 25 % plus lente ; 10 durées +30 %, recharge +15 % ; 11 portée +25 %, garde
-15 points. **Sans règle** : 2, 6, 12 (métiers). Les brancher demande une ligne chez `forge` (ex. qualité lue dans un
attribut posé par `ArbreEffets`, `ForgeGestesService`).

**Simulation** (`ArbreTechniques.spec`, niveaux 10 / 20 / 50, combat de 30 s, face à l'équilibré qui n'atteint
aucune technique) : de 80 % à 120 % ; « tout techniques » 104 / 111 / 120 %. Modèle, pas une mesure en jeu ; les
classes et les niveaux au-delà de 50 ne sont pas simulés.

**Aucune ligne** à demander à l'agent `combat`.

**Tests** : ArbreTechniques (~2 min), ArbreEffets, ArbreService, ArbreMarque, Skills ;
`lune run tools/interface/controler_arbre tout`.

**Studio, à regarder** : acheter la première technique (anneau 6) sans classe : le bouton apparaît au combat et se
lance au doigt ; la fiche et la barre ; les soins paraissent-ils trop faibles (≈ 4 % de la vie) ; glisser sans
acheter ; son `arbre.noeud` ; pastille et trois lignes de niveau.

**Non testé** : Studio, les effets visuels des compétences sans classe, la garde des clefs en jeu.
