# Anse-aux-Mouettes : poser le village (préfixe anm_)

## Déjà posée ?
Non, d'après le dépôt : la place ne porte que Port-de-Mareval v2 (`01_CONTEXTE.md` §5) et `LIVRAISONS_ATELIER.md` classe l'Anse « EN BIBLIOTHÈQUE, seulement à poser ». Pas de relevé direct de la place : vérifier dans Studio que `Workspace.Carte.Cote` ne contient rien vers (-25325, 11962).

## Ce qui est prêt
74 poses : 17 bâtiments (15 maisons, chapelle, fumoir), séchoirs, dunes, jetée de 8 pontons et barques, puits, forge, lanternes, bancs. `python3 tools/carte/anm_ville.py` : **0 faute** (portes et services atteints à pied, habitants du chapitre 2 hors des murs et de l'eau, rien sur les routes, au plus 110 000 triangles vus). Plan : `art/preview/carte/anse_plan.png`.

Le dessin reprend `art/export/envoi/cote/anse_plan.json`, **sans son relief** : il creusait une crique. Ne pas lancer l'ancien `cote_poseur.terrain` de l'Anse. Le vieux plan `art/preview/premium/villes/plan_anse_aux_mouettes.json` (93 maisons de campagne, ancienne carte) n'est pas utilisé.

## Dans Studio (rien n'y a encore été essayé)
1. Le terrain de la Côte à cet endroit doit être écrit. Sinon le script s'arrête avec un message. On ne creuse jamais.
2. `python3 tools/carte/anm_lots.py tous` ; envoyer `art/export/envoi/pose/anm_1_maillages.glb` et `anm_2_maillages.glb` (`lots_village.py noter`, relancer), puis `anm_1` et `anm_2`, puis la Fabrique avec `bib = "ModelesAnse"`.
3. Coller `docs/plans_villes/anse/poser.luau` ; relancer tant qu'il répond « à suivre ».
4. Annuler : `VIDER = true` (retire `Carte.AnseAuxMouettes` et remet les sentiers).

## À regarder
- Jetée : marche d'environ 1 stud depuis la grève ; le tablier a une collision invisible ajoutée (le modèle n'en a pas).
- Barques, caisses, tonneaux, dunes : pas de collision livrée, on les traverse.
- Chapelle : posée au pied de la butte du sud-est (le tertre du vieux plan n'existe pas).
- Pas d'arbres ajoutés ; aucun intérieur pour ces maisons.
