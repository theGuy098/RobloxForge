# Rapport W19_T4_audit_3d : audit lecture seule des modèles 3D

## 1. Fichiers

Créés :
- `/home/user/RobloxForge/tools/assets/audit_3d.py` : audit des GLB de `art/export` (stdlib uniquement, hors ligne).
- `/home/user/RobloxForge/docs/audit_3d.md` : résultats chiffrés.
- `/home/user/RobloxForge/docs/rapports_agents/W19_T4_audit_3d.md` : ce rapport.

Modifiés : aucun. Rien n'a été écrit dans `art/` ni `src/`. `docs/assets_registre.md` n'a pas été réécrit
(`verify_assets.py` n'a pas été lancé).

## 2. Comportement

`python3 -I tools/assets/audit_3d.py` lit les 1 620 GLB de `art/export` (lecture de l'en-tête et du premier chunk
JSON uniquement) et contrôle :
- validité GLB et nombre de maillages (champ `meshes`) ;
- fichiers de plus de 10 Mo ;
- doublons de nom de base ;
- fichiers orphelins (aucun JSON de `art/` ni module Lua de `src/` ne les cite) ;
- identifiants des registres `*model_ids.json` sans fichier, identifiants mal formés ;
- références `file`, `fichier`, `chemin`, `chemin_lod`, `lod_fichier` vers un GLB absent.

Sortie : synthèse, répartition par dossier, erreurs, alertes. Option `--detail` pour la liste complète.
Codes de sortie : 0 sans erreur, 1 avec erreur, 2 si `art/export` est introuvable.

## 3. Lignes de branchement

Aucune. Le script est autonome, en Python : il n'est appelé par aucun module Lua ni aucun remote.

## 4. Résultats des commandes

- `python3 -I tools/assets/audit_3d.py` : sortie 0, 0 erreur, 4 catégories d'alerte (7 fichiers > 10 Mo, 4 doublons
  de nom, 108 orphelins, 1 290 références par nom seul informatives). Durée d'environ 13 s.
- `--detail` : même résultat, listes complètes.
- Aucun test Lune ni outil Luau (luau-lsp, stylua, selene) : aucun module Lua n'a été créé ou modifié.
- Aucun test unitaire : le script n'a pas de suite de tests dédiée.

Constats principaux (détail dans `/home/user/RobloxForge/docs/audit_3d.md`) :
- 1 620 GLB, 563,5 Mo, 18 754 maillages, 0 GLB invalide.
- `rigs/quadrupedes.glb` (57,5 Mo) : source probable du découpage, à exclure de l'envoi si c'est le cas.
- Six monstres à 10,1–10,4 Mo, juste au-dessus du seuil interne de 10 Mo.
- Quatre paires de doublons de nom, contenus différents : `Buisson_genet_01/02` (`arbres/` et `carte/buissons_a/`),
  `cotes_geantes` et `cotes_geantes_LOD1` (`carte/aride/` et `carte/terres_corrompues/`).
- 104 fichiers de `carte/archi_a/` absents de l'inventaire (`carte/inventaire.json` couvre 27 modèles, soit 54 fichiers).
- Les quatre `kit_*.glb` ne sont pas orphelins : cités par `tools/studio/organize_kit.luau`, hors périmètre scanné.

Corrections recommandées, non appliquées (lecture seule) : trancher le sort des 104 pièces `archi_a`, renommer ou
namespacer les doublons, décider du sort de `rigs/quadrupedes.glb`.

## 5. Limites et points fragiles

- Périmètre `art/export` uniquement. Les 108 armures de `art/armor/glb` ne sont pas couvertes : `verify_assets.py`
  les contrôle.
- Références recherchées comme chaînes entre guillemets dans les JSON de `art/` et les Lua de `src/`. Un fichier cité
  seulement dans `tools/` ou `docs/` est signalé à tort comme orphelin (cas des `kit_*`). Étendre le périmètre si
  l'on veut une détection plus fine.
- Maillages comptés par le champ `meshes` du chunk JSON, pas par les primitives.
- Seuil de 10 Mo : interne à l'audit, non une limite Roblox.
- Aucun contrôle en ligne : disponibilité et modération des assets restent à vérifier avec
  `ROBLOX_API_KEY=... python3 tools/assets/verify_assets.py` (hors de ce périmètre).
- Rien à valider en Studio pour cette tâche.
