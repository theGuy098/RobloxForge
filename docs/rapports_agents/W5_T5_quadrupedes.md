# Rapport W5_T5_quadrupedes : découpe de quadrupedes.glb

## 1. Fichiers créés (aucun fichier existant modifié)

- `tools/monstres/split_quadrupedes.py` : découpe (bibliothèque standard, `python3 -I`).
- `art/export/rigs/quadrupedes_split/quadrupedes_01.glb` à `quadrupedes_09.glb` (9 fichiers, 4,3 à 7,4 Mo).
- `art/export/rigs/quadrupedes_split/manifest.json` : `files` (name, bytes, species, nodes), `skipped` (vide), `source`.
- `tools/assets/upload_quadrupedes.py` : envoi, **non lancé**. Clé et identifiant via `ROBLOX_API_KEY` / `ROBLOX_CREATOR_ID`.
- `docs/quadrupedes_decoupage.md` : constat, méthode, tableau, vérification, limites.
- `docs/rapports_agents/W5_T5_quadrupedes.md` : ce rapport.

Non touchés : `art/export/rigs/quadrupedes.glb` (lecture seule), `tools/assets/upload.py`, les fichiers interdits.

## 2. Résumé du comportement

- Source : GLB 2.0 de 60 345 360 octets, 85 nœuds racines `Monstre_<id>` (une espèce par racine), 2 974 nœuds,
  2 889 maillages, 388 matériaux. **Aucun skin, animation ou texture** : le squelette est la hiérarchie de nœuds.
  Aucun matériau partagé entre espèces. L'espèce la plus lourde pèse 952 908 octets : aucune réduction n'est nécessaire.
- Découpe : recopie pure Python des vues de tampon, index renumérotés, noms de nœuds, maillages et matériaux conservés,
  alignement absolu des accesseurs préservé. Regroupement glouton (premier ajustement, espèces lourdes d'abord),
  plafond 7 500 000 octets, taille mesurée sur le GLB exact.
- Chaque fichier écrit est relu depuis ses seuls octets et comparé à la source (nœuds, transformations, maillages,
  attributs, index, matériaux, accesseurs, octets de données).
- Choix contre la consigne (Blender préféré) : la recopie pure Python est fidèle à l'octet près, alors qu'un ré-export
  Blender réécrirait l'export. Blender a servi à la vérification indépendante.
- Envoi : 429 réessayé avec attente croissante, erreur signalée sans arrêter la boucle, JSON écrit après chaque succès,
  reprise sans renvoi.

## 3. Lignes de branchement pour l'orchestrateur

Aucune ligne à écrire dans `src/server/init.server.lua`, `src/client/init.client.lua`, `default.project.json`,
`RemoteDefinitions.lua` ou `docs/journal.md` : cette tâche ne branche rien.

Étapes ensuite (détail dans `docs/quadrupedes_decoupage.md`, section 6) :
1. `ROBLOX_API_KEY=... ROBLOX_CREATOR_ID=... python3 tools/assets/upload_quadrupedes.py` (ajouter `--group` si besoin).
   Relancer tant qu'il reste des « À relancer ».
2. Générer les identifiants par espèce depuis `art/export/quadrupedes_model_ids.json` (format `{fichier: "rbxassetid://n"}`),
   distinct du format de `tools/monstres/gen_model_ids.py`.
3. Brancher le chargement (`docs/monstres_modeles.md`, section 4).
4. Choisir entre les 11 espèces déjà découpées dans `art/export/monstres_quadrupedes/` et ces 9 fichiers.

## 4. Résultats des vérifications

- Tests Lune : sans objet (pas de module Luau dans cette tâche). Luau-lsp, stylua, selene : sans objet.
- Compilation Python (`py_compile`) : `split_quadrupedes.py` et `upload_quadrupedes.py` OK. `pyflakes` indisponible.
- Découpe : `python3 -I tools/monstres/split_quadrupedes.py` : 9 fichiers, 85 espèces couvertes, 0 écartée, environ 3 s.
  Relecture interne : OK pour les 9 fichiers.
- Ré-import Blender 5.3 headless (script de contrôle dans le scratchpad, hors dépôt) :
  - chaque fichier s'ouvre ;
  - union : 2 889 maillages, 85 racines, 814 666 triangles, 2 367 907 sommets, identiques à la source ;
  - noms de maillages et de racines identiques (comparaison des listes triées : OK).
- Envoi : `--liste` OK (sans clé). Test simulé avec API factice (sorties redirigées hors dépôt) : 10 POST, 8 GET,
  un 429 réessayé, un 500 signalé puis repris au second passage (1 seul POST supplémentaire). Aucun appel réel à Roblox.

## 5. Limites et points fragiles

- Non vérifié en Studio : import 3D, `InsertService:LoadAsset`, conservation des noms de nœuds après import Roblox,
  échelle et orientation.
- Les 9 fichiers sont statiques (pas de skin). Les poses de `shared/logic/monstres/Poses` ne s'appliquent pas.
- Le surcoût de 0,7 Mo sur l'ensemble (61,05 Mo pour 60,35 Mo) vient des en-têtes JSON répétés ; sans impact sur la limite.
- `docs/monstres_modeles.md` indique 74 espèces à découper : la découpe couvre les 85, dont les 11 déjà traitées.
- Le JSON d'identifiants (`quadrupedes_model_ids.json`) n'est pas lu par `gen_model_ids.py` : sa généralisation reste à faire.
- L'envoi n'a pas été lancé : aucun asset n'a été créé sur Roblox.
- Observation hors périmètre : le commit HEAD `140d9f5` (« Vague 3-4 ») contient une version intermédiaire de
  `tools/monstres/split_quadrupedes.py`. Mes corrections ultérieures ne sont pas committées.
