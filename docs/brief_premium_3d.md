# Brief commun : passe 3D « premium » (demande de l'utilisateur, 22 décembre, 18 h)

But : que chaque modèle encore simple ait l'air d'un jeu de qualité. « Exceptionnel, pas aberrant. »
Lis d'abord `docs/regles_sous_agents.md`. Ce brief passe avant lui en cas de différence.

## Avant de créer
Cherche dans le dépôt (`art/`, `tools/`), dans `.claude/sauvegardes/place_v92.rbxl` et dans Studio. Reprends et améliore l'existant ; ne repars de zéro que si l'existant est faible, et dis pourquoi.

## Qualité attendue
- Style : low poly peint, comme les PNJ (`docs/captures/pnj_3d_2026-12-22.jpg`) et les monstres v2 (`art/preview/monstres_v2`). Couleurs franches, jamais boueuses ni noires.
- La qualité vient de la silhouette, des proportions, des biseaux qui prennent la lumière, de 3 à 5 tons par matière, des détails qui racontent un usage (usure, réparations, enseigne, cordage). Elle ne vient PAS du nombre de triangles.
- Variété : jamais deux voisins identiques. Réutilise des modules, change teinte et accessoires.
- Rien ne flotte, rien ne traverse, avant = -Z, pivot au sol et au centre, échelle : joueur de 5 studs, porte de 7 à 8.

## Budgets (jeu testé sur téléphone)
- La carte est déjà à 238 000 triangles sur 240 000 dans un rayon de 400 studs : chaque remplacement doit coûter autant ou MOINS que ce qu'il remplace, en triangles ET en nombre de pièces. Donne avant/après.
- Grand bâtiment : 2 500 triangles. Maison : 1 500. Mobilier : 150 à 500. Monstre : 3 000 et 30 pièces ; boss 5 000.
- MeshPart : `RenderFidelity` Automatic, `CollisionFidelity` Box ou Hull ; collisions simples et portes praticables. `CastShadow` seulement sur les grands volumes.

## Boucle d'autocritique (obligatoire, sans rien demander)
1. Produis UN modèle pilote. Rends-le de face, de trois quarts et à la distance de jeu (25 studs), avec un humain de 5 studs.
2. Regarde l'image comme un directeur artistique sévère. Note sur 10 : silhouette, couleurs, lisibilité au téléphone, cohérence avec les PNJ, finition. Écris au moins trois défauts précis.
3. Corrige et recommence jusqu'à 8/10 partout, 4 tours au plus. Une note se justifie par ce qui se voit dans l'image.
4. Étends ensuite au reste de ta zone, par lots, avec une planche par lot et le même contrôle.
Ne donne jamais 8 à un modèle que tu n'as pas regardé.

## Outils
- Blender : TOUJOURS par `bash tools/verrou_blender.sh <commande>` (2 places). Rendus en 900 px au plus, 32 échantillons au plus. Aucun Blender laissé ouvert.
- Studio : `bash tools/verrou_studio.sh prendre <ton nom>`, 5 minutes, script préparé avant. Jamais de Play, jamais de publication, jamais d'enregistrement de la place.
- Exports dans `art/export/premium/<ton nom>/` (le dossier `art/export` est le seul autorisé à l'envoi). Planches dans `art/preview/premium/<ton nom>/`.
- Envoi sur Roblox : c'est le pilote qui envoie. Regroupe : 1 GLB par lot, moins de 10 Mo.
- Ne supprime rien : l'ancien modèle est rangé dans `ServerStorage.AnciensModeles.<ton nom>` avant remplacement, et doit pouvoir revenir.
- Ne touche qu'à ta zone. Pas de commit.

## Économie
Le quota de la semaine est presque épuisé (84 %). Va droit au but : peu de lectures, scripts regroupés, pas de longs textes. Livre dès que ton premier lot est à 8/10, sans attendre la zone entière.
Journal : une ligne par étape dans `.claude/agents_journal/<ton nom>.md`.
Rapport : 20 lignes au plus. Chemins des GLB et des planches, avant/après en triangles et pièces, notes, ce qui n'est pas vérifié, étape d'installation prête.

## Contrôle obligatoire : faces à l'envers (23 décembre)
Roblox ne dessine pas l'envers d'une face, Blender si : un défaut reste donc invisible sur tes planches. Avant toute livraison, rends une vue où l'envers des faces est en magenta (nœud Geometry > Backfacing, ou le contrôle de `art/blender/premium/villes_immeubles.py`) et corrige tout magenta visible de l'extérieur, versions lointaines comprises. Exception : les cartes de feuilles, en MeshPart.DoubleSided.
Outil exact et commun, à passer sur chaque GLB avant livraison : `python tools/verifier_faces.py <fichier.glb>` (26 vues, environ 10 s par monstre, tout objet « PERCÉ » est à corriger ; `verifier_c.py` ne voit pas une pièce à moitié retournée).

