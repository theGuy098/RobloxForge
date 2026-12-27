# Brief : les monstres des fiches du créateur

Le créateur a donné 143 fiches ; 83 sont retenues (`docs/monstres/selection_fiches.md`). Chaque monstre se livre **complet** : modèle, texture, articulations sur mesure, animations, effets. Lis d'abord `docs/chantiers/BRIEF.md` (§1, §4, §4 bis), puis `docs/monstres/contrat_modeles.md` et `docs/monstres/mode_emploi_sculpture.md`. Le skill `monstres-blender` donne la méthode de comparaison à la référence.

Le créateur attend un résultat premium. Un monstre fait de boules et de cônes posés les uns sur les autres est refusé.

## 1. Entrées
`assets_src/monstres/bestiaire/<id>/` : `fiche.md` (pièces, tailles, positions, palette, poses) et souvent `reference.jpg`. **Quand l'image existe, c'est elle qui fait foi** pour la forme ; la fiche sert pour l'échelle, la palette et les noms de pièces. Sans image, la fiche fait foi, et le style est celui des autres planches (regarde `chaman_cepe/reference.jpg` et `sylvain_ronceux/reference.jpg`). Ne modifie jamais ce dossier. Une « Consigne du tri » en bas de fiche est prioritaire. Le socle dessiné sous le monstre n'en fait pas partie.

## 2. Ce qu'on livre, par monstre
| Quoi | Où |
|---|---|
| Script | `art/blender/bestiaire/<id>.py` |
| Modèle texturé | `art/export/bestiaire/<id>/<id>.glb` |
| Texture | `art/export/bestiaire/<id>/<id>.png` (512 px commun et rare, 1024 px élite, légendaire et boss) |
| Articulations | `art/export/bestiaire/<id>/rig.json` |
| Animations | `art/export/bestiaire/<id>/animations.json`, et `animations.rbxmx` fait par le kit |
| Effets | `art/export/bestiaire/<id>/effets.json` |
| Planche | `art/preview/bestiaire/<id>.png` (référence à côté du rendu, face, profil, dos, dessus, gros plan de tête) |
| Film | `art/preview/bestiaire/<id>.gif` : chaque animation, 480 px, moins de 4 Mo |

## 3. Le modèle
- Triangles : la cible de la fiche, à 15 % près. Hauteur : celle de la fiche, 1 unité = 1 stud, pieds à z = 0, avant -Y dans Blender (-Z dans le jeu), gauche du monstre +X.
- **Une pièce = une articulation** : `Monstre_<id>__<Articulation>__<role>`, origine de l'objet posée sur le pivot. Rôles : `peau` (tout ce qui est texturé) et `lueur` ou `lueur_<x>` (Neon, sans texture). 30 pièces au plus, 45 pour un boss.
- Coudes, genoux, cou et base des queues se recouvrent : aucune fente quand l'articulation tourne de 40°.
- Volumes fondus et taillés, plaques qui se chevauchent, au moins trois tons par grand volume, vraie gueule avec intérieur sombre, gencive et dents plantées, yeux expressifs cernés de sombre. Tout ce qui est mince a une épaisseur. Rien ne flotte sauf ce que la fiche dit flottant.
- Aucune arme ni couronne « de boss » ajoutée en plus de la fiche.

## 4. La texture
Une seule image par monstre. Elle part de la palette de la fiche, jamais de couleurs plus vives, puis reçoit : dégradés de haut en bas, creux assombris (occlusion cuite), arêtes éclaircies, et un motif peint selon la matière (écorce, mousse, poil, écaille, pierre, métal, tissu, os). Ni noir pur ni blanc pur. Pas de couture visible, pas d'îlot UV écrasé. Vue de loin, la silhouette et les grandes zones de couleur restent lisibles.

## 5. Les articulations
Pars du morphotype le plus proche dans `squelettes.lua` et garde ses noms exacts : les poses du jeu marcheront tout de suite. Ajoute ensuite les articulations propres au monstre (`Chapeau`, `Barbe`, `Lanterne`, `Liane1G`…), sans accent ni espace, avec leur parent. Pivot au vrai point de rotation.

## 6. Les animations
Minimum : `repos` (boucle), `marche` (boucle), `attaque` et `speciale` (celles de la fiche), `touche`, `mort`. Un légendaire ajoute `course` ; un boss ajoute `apparition`, `ultime` et `colere`.
- Écrites à la main en clés, en degrés, dans le repère du jeu (rx positif lève le museau). Anticipation, frappe rapide, retour lent. Les parties souples suivent avec du retard. Le poids se voit.
- Les pieds ne glissent pas et ne traversent pas le sol (écart 0,1 stud au plus). Une boucle se referme exactement.
- Chaque attaque porte des repères : `prepare`, `impact` (0,5 s au moins après le début), `fin`.

## 7. Les effets
Données seulement, au format de `src/shared/logic/Vfx.lua` (voir `src/shared/data/MonsterVfx.lua`) : `attack_<id>`, `special_<id>`, `death_<id>`, `aura_<id>`, plus `ultimate_<id>` pour un boss. Chaque couche dit son articulation d'attache, son décalage et le repère d'animation qui la déclenche. Textures : celles de `art/vfx/textures`. Rester sobre : la zone dangereuse au sol doit rester lisible, et le téléphone suivre (120 particules au plus par effet, 200 pour un boss).

## 8. Contrôles, zéro erreur avant de livrer
Le kit (`art/blender/bestiaire/kit.py`, mode d'emploi `docs/monstres/kit_bestiaire.md`) construit, cuit, exporte, filme et contrôle : triangles, hauteur, noms, parents, contact au sol image par image, boucles fermées, effets valides. En plus : `python3 tools/verifier_faces.py <glb>` à 0,4 % au plus.
Puis **tes yeux** : ouvre la planche et des images du film, note silhouette, visage, matières, couleurs, mouvement sur 10. Sous 8 quelque part, corrige. Compare toujours à la référence, pièce par pièce, nombre de détails compris.

## 9. Travailler
- Un monstre à la fois, fini avant de commencer le suivant. Blender seulement par `sh tools/blender/file4.sh`. Pas de git, pas de sous-agent, pas de suppression chez les autres.
- Le kit est partagé : n'y touche pas si tu n'en es pas l'auteur ; signale ce qui manque.
- Tes essais vont dans `/tmp/claude-0/s/466780341681/scratchpad/bestiaire/<id>/`. Images à 800 px au plus, sorties courtes.
- Message final, 15 lignes au plus : monstres finis, triangles, pièces, résultats réels des contrôles, notes, écarts avec la référence, ce qui n'est pas vérifié. Rien ici n'est essayé dans Roblox Studio : ne dis jamais le contraire.

## 10. Consigne du créateur : ne pas s'arrêter avant le premium
**Tu ne rends pas un monstre tant qu'il n'est pas premium ET fidèle à sa fiche de conception.** Aucun nombre de tours maximum. « C'est correct » ou « le contrôle passe » ne suffit pas.

Avant de rendre, écris `art/export/bestiaire/<id>/fidelite.md` : une ligne par pièce de la fiche (toutes), avec attendu (nombre, forme, couleur, détail signature), fait, et oui ou non. Ajoute une ligne par vue (face, profil, dos, dessus), par pose dessinée, et par animation et effet demandés. **Un seul « non » : tu continues.** Les seuls écarts permis sont ceux de la consigne du tri et ceux que le jeu impose, avec la raison.

Est refusé d'office : silhouette différente de la fiche, détail signature absent ou discret, nombre de pièces faux, visage sans expression, matière qui ressemble à du plastique uni, pièces posées sans se fondre, couleurs hors palette, animation raide ou sans poids, pieds qui glissent, effet qui cache le monstre.

La session principale regarde ensuite chaque planche et chaque film à côté de la fiche. Ce qui n'est pas au niveau est renvoyé, autant de fois qu'il faut. Mieux vaut un monstre parfait que trois moyens. Si le kit n'est pas encore prêt quand ta forme est finie, continue à la perfectionner ou passe à la forme du monstre suivant ; ne rends la main que s'il ne te reste rien à faire sans lui.

## 11. Réponses de Studio (27 décembre, 6 h 20)
- **Texture** : une seule image par monstre, `MeshPart.TextureID`, 1024 × 1024 au plus. Pas de SurfaceAppearance, sauf boss qui en a vraiment besoin.
- **Animations** : Studio lit `animations.json`. `animations.rbxmx` reste une copie de secours, jamais publiée.
- **Boss** : 14 000 triangles acceptés, avec en plus une version lointaine `<id>_loin.glb` de 3 000 triangles au plus (mêmes noms de pièces, même rig).

## 12. Défauts vus à la relecture : à vérifier avant de rendre un monstre
- **Mort** : jamais de corps qui flotte pendant la chute (0,1 stud au plus, sans compter liane, queue ou cape). À la dernière image, tout repose : tête, membres et queue posés, rien de tendu et raide en l'air, ombre collée au corps. Les genoux ou les pattes cèdent d'abord.
- **Lueurs** : elles s'éteignent ou se cachent à la mort ; sinon, le noter pour Studio dans `fidelite.md`.
- **Profil** : aucun élément lumineux ne dépasse comme une plaque collée.
- **Jointures** : aucun cylindre nu visible aux chevilles, poignets et cou.
- **Attaque** : la pose de contact se lit en une image (membre tendu vers la cible, corps engagé).
- **Contrôle maison** : extraire 12 images de la mort et 12 de l'attaque, et les regarder en grand avant de rendre.
