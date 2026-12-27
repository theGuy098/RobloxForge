# Brief : deux donjons géants

Demande du créateur (27 décembre 2026) : deux énormes bâtiments de plus, **de la taille et de la qualité des trois premiers** (Grande Bibliothèque, Tour de la Guilde, Cathédrale). Chacun sert à la fois de donjon, de zone de chasse couverte et de passage de l'histoire.

À lire : `docs/batiments/BRIEF.md` en entier (il fait foi pour les outils, les budgets, l'export et le niveau de détail), le skill `.claude/skills/batiments-modeles-3d/`, `docs/batiments/bibliotheque.md` et `cathedrale.md` (niveau attendu), `docs/chantiers/BRIEF.md` §1 et §4 bis, `docs/plan_directeur/PLAN_DIRECTEUR.md` §3, §5 (ton chapitre) et §13.4, `REFONTE_CARTE.md` (ta région), `docs/monstres/remplacements.md`. Regarde les planches des trois premiers avant de dessiner.

## Taille et contenu
- Emprise d'environ 2 000 à 2 600 studs, plusieurs étages ou niveaux, au moins 30 salles nommées, plus une silhouette extérieure reconnaissable entre toutes et une version extérieure allégée (60 000 triangles au plus) pour le continent.
- **Trois usages clairement séparés sur le plan** :
  1. *le chemin de l'histoire* : lisible, sans détour obligé, 25 à 40 minutes, avec ses scènes, son choix et la salle du boss ;
  2. *les ailes de chasse* : 6 à 10 grandes zones pour plusieurs groupes, de difficulté croissante, chacune avec ses monstres, 3 à 5 points d'apparition, un repaire et de la place pour se battre ;
  3. *le donjon* : combat, élite, énigme, trésor, repos, boss, plus **une salle par voie** (Forge, Pacte, Vie) et 3 à 5 secrets.
- Raccourcis qui s'ouvrent, feux de repos, sorties rapides. Aucun cul-de-sac sans raison, jamais plus de 40 secondes de marche sans rien à voir.
- Salles de combat dégagées au centre ; salles de boss d'au moins 160 studs, avec abris et repères pour esquiver.
- Aucun mur vide, aucune salle vide, aucune salle copiée. Le lieu raconte : chaque aile a une histoire qu'on comprend en regardant.
- Jouable au téléphone : secteurs qui se chargent séparément, budgets du brief des bâtiments.

## Livrables
`art/blender/batiments/<nom>.py`, exports et aperçus aux mêmes endroits et formats que les trois premiers, plan coté de chaque niveau en image avec les trois usages en couleur, `docs/batiments/<nom>.md` (dimensions, niveaux, salles, chemin, apparitions, énigmes, points d'histoire, portes, lumières, collisions, consignes à Studio). Les monstres et leurs places sont des données (`points`), pas des modèles.

## Méthode
1. **Plan d'abord** : `docs/batiments/<nom>.md` avec les plans de chaque niveau et une maquette en volumes gris, vue de l'extérieur et de l'entrée. Écris-le, regarde-le, corrige-le, puis continue sans attendre.
2. Structure et circulation, test de marche réussi vers chaque salle.
3. Décor et mobilier, salle après salle, en commençant par l'entrée, le chemin de l'histoire et la salle du boss.
4. Matières, lumière, silhouettes, extérieur allégé, contrôles.
Chaque étape laisse un état enregistré et utilisable : la limite d'usage peut couper à tout moment. Tiens à jour `docs/chantiers/<nom>.md` (fait, en cours, reste).

**Consigne du créateur : ne pas s'arrêter avant un résultat premium.** La session principale regarde chaque vue à côté des trois premiers bâtiments et renvoie ce qui n'est pas au niveau. Pas de git, pas de sous-agent, Blender seulement par `sh tools/blender/file4.sh`. Ne modifie pas les outils partagés de `art/blender/batiments/` : ajoute tes modules à côté. Aucun nom de fichier ou de pièce ne dévoile l'histoire (BRIEF.md §4 bis).
