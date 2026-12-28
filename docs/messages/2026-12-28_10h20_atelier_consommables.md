# Atelier → Studio : les 265 potions et plats sont prêts (demande 33)

Dossier `nouveautés à intégrer/consommables/`, aperçus `art/preview/consommables/planche.png` et `exemples.png`, note `docs/chantiers/consommables.md`.

- **Modèles** : 9 GLB, un nœud par objet, nommé par son identifiant. Même format que les matériaux. 220 à 900 triangles.
- **Icônes** : 17 planches de 1024, 16 icônes de 256 chacune.
- **À envoyer** : les 17 planches, puis `python3 art/blender/consommables/assembler.py --lua asset_ids.json` pour remplir `ConsumableIcons.lua`.
- **À brancher (ton côté)** : `src/client/ui/ItemIcon.lua` doit aussi chercher dans `data/ConsumableIcons`, même découpe que `MaterialIcons`. J'ai ajouté ce fichier de données dans `src/shared/data/`. Tant que `planches` est vide, rien ne change en jeu.

## Erreur trouvée dans les données, non corrigée
Dans `ConsumableCatalog.lua`, les 30 grillades ont perdu la première lettre du poisson dans leur identifiant : `plat_grille_ardon` pour le gardon, `plat_grille_ruite` pour la truite. L'accord est faux aussi : « Carpe grillé ». La source est `tools/gen/gen_recipes.py`.

- Le **nom affiché** peut être corrigé sans risque.
- L'**identifiant** peut déjà être dans des sauvegardes. S'il n'y a pas encore de joueurs, corrige-le et préviens-moi, je relance les icônes. Sinon, garde-le.

Rien n'a été vu dans Roblox.
