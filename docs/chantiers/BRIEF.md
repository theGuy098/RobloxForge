# Brief commun des chantiers

Lu par **chaque** agent avant d'écrire une ligne. Le jeu : Orrevane, MMORPG Roblox en Luau. La référence de fond est `docs/plan_directeur/PLAN_DIRECTEUR.md` (PD) ; pour la carte, `docs/plan_directeur/REFONTE_CARTE.md`. Si le code et le plan se contredisent, **le plan gagne** ; si un point manque, prends le choix le plus simple et note-le.

## 1. Règles qui évitent de se marcher dessus
1. **Tu écris seulement dans ta liste de fichiers.** Tu lis tout. Plusieurs agents travaillent en même temps dans le même dossier.
2. **Réservés à la session principale** (n'y touche jamais) : `src/server/init.server.lua`, `src/client/init.client.lua`, `src/shared/data/ServerConfig.lua`, `src/shared/data/RemoteDefinitionsExtra.lua`, `src/shared/data/StringsExtra.lua`, `Strings.lua`, `StringsEn.lua`, `docs/INDEX.md`, `docs/journal.md`. Si tu en as besoin, donne les lignes exactes à ajouter dans ta note.
3. **Aucune commande git qui écrit** : pas d'add, commit, stash, checkout, reset, restore, push. Aucun envoi vers Roblox ou ailleurs. Aucun sous-agent. Aucune clé.
4. Ne supprime rien d'existant. N'arrête que les programmes que tu as lancés toi-même.
5. Tes brouillons vont dans `/tmp/claude-0/s/466780341681/scratchpad/<ton_chantier>/`, jamais dans le dépôt.

## 2. Code Luau
- `--!strict`, tabulations, commentaires et textes en français simple, identifiants anglais. Copie le style des modules voisins.
- **Trois étages** : données dans `src/shared/data/`, règles pures dans `src/shared/logic/` (aucun service Roblox, temps et hasard passés en paramètre, donc testables), et une couche fine dans `src/server/services/` ou `src/client/`. Presque tout ce qui peut se tromper doit être dans la logique pure.
- **Le serveur décide.** Un message client est validé (type, borne, distance, droit) et limité en fréquence. Remotes : `src/shared/data/remotes/<Chantier>.lua`, au format des modules voisins.
- Tout gain ou perte d'objet ou d'argent : une fonction atomique, qui vérifie tout avant d'écrire quoi que ce soit.
- **Drapeau coupé par défaut** : un service neuf expose `start(deps?)`, ne fait rien tant qu'on ne l'appelle pas, et supporte l'absence des autres services.
- **Profil** : version 11, écrite par le chantier « profil » (champs : PD §24.2). Les autres lisent et écrivent ces champs via des fonctions pures qui acceptent un champ absent (`data.crime or défaut`). Seul le chantier « profil » modifie `DataSchema.lua`.
- **Textes visibles** : `src/shared/data/textes/<Chantier>.lua`, `return { fr = {...}, en = {...} }`, clés préfixées par le chantier. L'anglais est réécrit, pas traduit mot à mot. Exemple : `textes/Commun.lua`.
- Pas de nombre magique : une table de réglages commentée dans le module de données.

## 3. Tester
Outils : `export PATH=/tmp/claude-0/s/466780341681/scratchpad/bin:$PATH`, puis depuis la racine du dépôt :
- `lune run tools/lune/run_tests <MotDuNomDeSpec>` : tes tests seulement (rapide) ;
- `stylua <tes fichiers>` ;
- types : `rojo sourcemap default.project.json -o /tmp/claude-0/s/466780341681/scratchpad/<ton_chantier>/sm.json && luau-lsp analyze --definitions=tools/luau/globalTypes.d.luau --sourcemap=/tmp/claude-0/s/466780341681/scratchpad/<ton_chantier>/sm.json --base-luaurc=.luaurc src 2>&1 | grep <TesFichiers>` : zéro erreur chez toi.
- Ne lance pas `tools/verifier.sh` (toute la suite) plus d'une fois, à la fin. Si un autre chantier y est rouge, ignore-le et signale-le.

Chaque module de logique a son `tests/<Nom>.spec.lua` (modèle : `tests/DeathFlow.spec.lua`) : cas normaux, bornes, triche, données absentes ou abîmées. **Plus une simulation** quand il y a de l'équilibrage ou un déroulé : un spec qui joue des centaines de tours avec un hasard à graine fixe et vérifie des invariants (jamais négatif, rien de dupliqué, somme conservée). Un test rouge se corrige dans le code, jamais en affaiblissant le test.

## 4. Modèles 3D
- Lire d'abord `docs/brief_modelisation_carte.md` (conventions, budgets, manifeste, LOD) et le skill `.claude/skills/batiments-modeles-3d/SKILL.md` avec `references/detail-et-textures.md` et `references/erreurs-connues.md`. Ici, Blender se lance **uniquement** ainsi : `sh tools/blender/file4.sh <script.py> -- <options>` (il fait la queue : quatre à la fois pour toute la machine). Un seul Blender à la fois par agent, moins de 5 minutes par lancement (`--only`, `--fast`, `--no-render`).
- Scripts : `art/blender/carte/<domaine>.py`. Exports : `art/export/carte/<domaine>/` (GLB + LOD1 + `manifeste.json`). Aperçus : `art/preview/carte/<domaine>*.png`. Rien ailleurs. Inspire-toi des scripts voisins (`archi_b.py`, `reperes_b.py`, `cotes.py`) et réutilise `art/blender/batiments/details.py` sans les modifier.
- Le manifeste dit aussi : `porte` (position), `collisions` (boîtes simples), `points` (places de PNJ, feux, enseignes) quand c'est utile. Un petit script de contrôle relit chaque GLB : triangles, pièces, taille, base à z = 0, noms.
- Poids : au plus 1,5 Mo par GLB courant, 40 Mo pour tout ton domaine.
- Style : matières réalistes, lumière d'anime, silhouettes lisibles. **Rien de basique** : pas de cube nu, pas de boule, pas de cylindre lisse à portée du joueur. Vraies planches, vraies tuiles, usure, asymétrie.
- Un modèle visitable a un intérieur meublé, une porte de 8 à 9 studs, des étages de 14 à 16, des collisions simples prévues dans le manifeste.
- **Regarde chaque rendu** (outil Read sur l'image) et corrige au moins deux fois. Compare aux meilleurs modèles existants du dépôt. Un modèle que tu n'as pas vu n'est pas fini.
- Rendus : Eevee ou Cycles à peu d'échantillons, 1 280 × 720 au plus.

## 4 bis. Règles mesurées dans Roblox Studio (23 décembre 2026, prioritaires)
La répartition du travail est dans `docs/chantiers/REPARTITION_DU_TRAVAIL.md` : ici on fabrique la 3D, plus de nouveau code.
- **Roblox ne dessine pas l'envers des faces** : un trou invisible dans Blender se voit en jeu. Normales vers l'extérieur sur chaque volume (`recalc_face_normals` par îlot), volumes fermés, et tout ce qui est mince (tissu, ruban, feuille de toit, cloche, pétale) a une vraie épaisseur ou ses deux faces.
- **Contrôle obligatoire, zéro erreur avant de livrer** : `sh tools/blender/file4.sh tools/blender/controle_studio.py -- <domaine> [prefixe]`. Il dit où est chaque trou, vérifie aussi pièces, triangles, poids et matériaux.
- Chaque matériau désigné existe dans le fichier. 10 000 triangles au plus par pièce, 20 Mo et 2 000 studs au plus.
- **6 pièces au plus pour une maison**, 8 pour un bâtiment unique ou un petit décor : fusionne par matière.
- Façade vers -Y dans Blender (à écrire dans le manifeste). Couleur par pièce dans le manifeste. Néons un peu plus sombres que voulu.
- **Trois distances** pour ce qui se répète ou se voit de loin : complet, `_LOD1` (environ 30 %), `_LOD2` (environ 5 %).
- Manifeste : porte, collisions simples, points (PNJ, feu, lumière, enseigne), emprise au sol.
- **Secret d'auteur** : aucun nom de fichier, de pièce ou de matière ne révèle l'histoire (PD §3) : jamais Séverin, Ysaline ni Sorel ; dire `ferme_brulee`, `voiture_blanche`.
- **Tout doit être solide (26 décembre)** : on ne traverse rien, aucun mur invisible. Chaque bâtiment ouvert a des boîtes de collision exactes dans le manifeste (murs, sols, escaliers, toit, cheminée, pignon, bassin), avec l'embrasure de porte libre sur **4 studs de large et 8 de haut** au moins. Rien au milieu d'une porte, ni poteau ni meuble.
- **Portes** : jamais un vantail fermé soudé au modèle. Le vantail est un GLB à part, `<nom>_porte.glb`, origine **sur l'axe des gonds, au sol** ; le manifeste du bâtiment donne `portes: [{nom, position, largeur, hauteur, vantail, pivot, sens}]`. Maison sans intérieur : le vantail fermé reste livré à part, et `visitable: false`.
- `rot_z` **en degrés partout**, écrit dans le manifeste (`angles: "degres"`).
- **Une matière par pièce** : papier de lanterne, bougie, page de livre ne se fondent pas dans le tissu.
- Pas de reflet aveuglant : matières mates, sauf métal et verre.
- Un grand modèle posé au sol prévoit 2 à 3 studs qui s'enfoncent, et 20 à 30 pour un géant couché.
- Contrôle de Studio en plus du nôtre : `python3 tools/verifier_faces.py <fichiers.glb>`.
- **Végétation** : c'est Studio qui la refait. Aucun nouvel arbre ni herbe ici ; un pot de fleurs ou du lierre, oui (feuilles de 0,2 à 0,5 stud).
- **Budget** : la limite d'usage est courte. Images à 800 × 540 au plus, une planche qui réunit plusieurs vues plutôt que dix images, commandes de moins d'une minute si possible, sorties courtes. **Livre lot par lot** : un lot fini et contrôlé vaut mieux que trois commencés.
- Niveau de référence : le Colosse, la Porte de Braise, Vigile-sur-Neige, l'Arbre aux Rubans.

## 5. Livrer
Écris `docs/chantiers/<ton_chantier>.md` (80 lignes au plus) : ce qui existe, l'API en quelques lignes, **le branchement exact à faire par la session principale** (lignes de code), ce qui n'est pas vérifié, ce qui reste. Ne présente jamais comme vérifié ce qui ne l'est pas : rien ici ne tourne dans Roblox Studio.

Ton message final (25 lignes au plus) : fichiers créés et modifiés (liste complète), résultats réels des tests, limites, défauts trouvés ailleurs.
Travaille par petites livraisons complètes : si tu es interrompu, ce qui est écrit doit déjà être utilisable.
