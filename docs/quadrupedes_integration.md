# Intégration des quadrupèdes découpés dans le chargeur de modèles

Suite de `docs/quadrupedes_decoupage.md` (découpe en 9 fichiers) et de `docs/monstres_modeles.md` (chargement par zone).
Cette étape rend chaque espèce quadrupède résolvable vers son fichier envoyé à Roblox. Elle ne charge rien dans le jeu.

## 1. Données

Source : `src/shared/data/MonsterModelIds.lua`, généré par `tools/monstres/gen_model_ids.py` (ne pas modifier à la main).

Le module a désormais deux familles :

- `zones` : une entrée par zone (`assetId`, `monsters`). Contenu inchangé par rapport à la version précédente.
- `quadrupedes` : une entrée par espèce, indexée par l'identifiant sans préfixe (`limier_de_marbre`) :
  `{ assetId, fichier, noeud }`, avec `noeud = "Monstre_<id>"`, le nœud racine de l'espèce dans le fichier découpé.

Les 85 espèces viennent de `art/export/rigs/quadrupedes_split/manifest.json` (qui dit quel fichier contient quelle espèce).
Les numéros d'asset viennent de `art/export/quadrupedes_model_ids.json`. Le générateur vérifie, à partir des octets des
GLB, que chaque nœud `Monstre_<id>` existe dans son fichier, et il refuse d'écrire sinon.

## 2. Chargeur (`MonsterModelLoader`)

- `quadrupedSpecies()` : identifiants des espèces quadrupèdes, triés.
- `quadrupedFor(monsterId)` : `{ assetId, fichier, noeud }` (copie), ou `nil` pour un identifiant inconnu ou une espèce
  d'une autre famille. Accepte le préfixe `Monstre_` et toute casse ; ne lève jamais d'erreur.
- `validate()` (sans argument) contrôle aussi les espèces quadrupèdes : numéro d'asset entier et positif, nœud
  `Monstre_<id>`, et appartenance au Bestiaire.

Les fonctions des zones (`zones`, `assetFor`, `expectedNames`, `zoneOf`, `findMonsterNode`, `plan`) gardent leur comportement.

## 3. Ce qui n'est pas branché

- `MonsterModelService` ne charge que les zones. Les 9 fichiers de quadrupèdes ne sont envoyés vers aucun dossier du jeu.
- Aucun appel réseau ajouté, aucun service démarré, aucune ligne de `init.server.lua` ou de `MonsterVisuals` écrite.
- Le branchement futur consiste à charger chaque fichier découpé (`InsertService:LoadAsset(assetId)`) puis à retrouver
  `noeud` dans le modèle chargé, comme le fait déjà `findMonsterNode` pour les zones.

## 4. Points à valider en Studio

- Le nom `Monstre_<id>` des racines peut changer après import Roblox (renommage, encapsulation). Non testé.
- Deux sources coexistent pour onze espèces : `art/export/monstres_quadrupedes/` (découpe antérieure) et
  `quadrupedes_split/`. Une seule doit être retenue au branchement.
- Les modèles sont statiques (pas de squelette ni de skin dans les GLB découpés).

## 5. Vérification

- `python3 tools/monstres/gen_model_ids.py` : 9 zones, 297 monstres, 85 espèces quadrupèdes, sans erreur.
- `lune run tools/lune/run_tests MonsterModel` : MonsterModelLoader 25 passés, MonsterModelQuadrupedes 16 passés.
- Les 9 zones de `MonsterModelIds.lua` sont identiques à la version précédente (comparaison au commit HEAD).
