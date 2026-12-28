# Consommables et plats : modèles et icônes (demande n° 33)

## Livré
- `nouveautés à intégrer/consommables/modeles/` : 9 GLB (+ un JSON par GLB), même format que les matériaux : un nœud vide par objet (nom = identifiant du jeu), 3 parties `<id>__A/B/C`, matières `fini_r_v_b`, taille 2 studs, posé sur z = 0.
- `nouveautés à intégrer/consommables/icones/` : 17 planches 1024 px (16 icônes de 256 px, fond transparent, liseré sombre) et `index.json` `{id: [planche, x, y]}`.
- `nouveautés à intégrer/consommables/table.json` : id → nom, modèle, nœud, planche, case, x, y, forme, palier, triangles, parties.
- `src/shared/data/ConsumableIcons.lua` : même forme que `MaterialIcons.lua` ; index rempli, `planches = {}` tant que rien n'est envoyé.
- Aperçus : `art/preview/consommables/planche.png` (les 265) et `exemples.png` (24).
- 265 objets (9 de base, 240 de `ConsumableCatalog.lua`, 16 plats `<base>_<garniture>`), 220 à 900 triangles.

## Formes et paliers
17 fonctions de forme, 57 silhouettes (champ `forme` de la table). Potions : un flacon par palier (8), brin propre à chacune des 30 herbes. Plats : le support change avec le prix (bois, étain, argent, or ; fonte puis cuivre ; bol puis soupière ; galette puis tarte sur pied). Le légume, fruit, champignon, poisson ou repère de la bête (cornes, bois, oreilles, queue, plume) identifie l'objet. Plats du village : vaisselle à huit pans.

## Contrôles
`verifier_faces.py --seuil 3` sur les 9 GLB : 0 objet en défaut. 265 identifiants, sans oubli ni doublon ; 265 icônes toutes différentes, aucune coupée par le bord.

## Refaire
`sh tools/blender/file4.sh art/blender/consommables/produire.py -- <sortie>` puis `python3 art/blender/consommables/assembler.py <sortie>`.
Après envoi des planches : `python3 art/blender/consommables/assembler.py --lua asset_ids.json`.

## Branchement (autre session)
Dans `src/client/ui/ItemIcon.lua`, chercher aussi l'identifiant dans `data/ConsumableIcons` (même découpe que `MaterialIcons`).

## Réserves
- Rien n'a été vu dans Roblox Studio ni envoyé. Le contrôle `controle_studio.py` (volumes fermés) n'a pas été passé : il vise les domaines de la carte.
- À 64 px, les potions se lisent très bien ; les espèces voisines de viande (rôtis, brochettes) ne se distinguent que par leur petit repère : garder le nom affiché.
- Les volumes s'interpénètrent (assemblage de pièces), sans conséquence à cette taille.
- Des icônes de même herbe à des régions différentes changent de flacon, pas de couleur (voulu).

## Défaut trouvé dans les données (non corrigé)
`ConsumableCatalog.lua`, grillades : la première lettre du poisson manque dans les identifiants (`plat_grille_ardon` pour gardon, `plat_grille_ruite` pour truite), et l'accord est faux (« Carpe grillé »). Les identifiants actuels sont repris tels quels ; s'ils changent dans `tools/gen/gen_recipes.py`, adapter les clés de `MER` (`formes_mer.py`) puis relancer.
