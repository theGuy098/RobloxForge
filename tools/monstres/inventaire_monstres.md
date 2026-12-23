# Inventaire des monstres (2026-12-21)

Source : `tools/monstres/studio/inventaire.luau` (rejouable, mode Edit). Studio avant correction des couleurs.

## Chiffres
- 334 espèces suivies : 285 normales + 12 boss du bestiaire (297, toutes dans `Catalogue`) + 37 faune (`WildlifeData`).
- Gabarit présent dans `ReplicatedStorage.MonsterVisuals` : 297 sur 334. Absents : les **37 `faune_*`** (sanglier, cerf, biche,
  lapin, lièvre, renard, loup, ours, blaireau, chèvre, mouflon, bouquetin, daim, élan, bison, aurochs, mouton, cheval, écureuil,
  lynx, puma, faisan, perdrix, canard, oie, dinde, corbeau, buse, faucon, aigle, hibou, pigeon, héron, mouette, grue, vautour, cigogne).
  `chauve_souris_geode` n'est pas une espèce du bestiaire : c'est le nom du gabarit de la fiche 17, installé sous `paon_des_aurores`.
- Articulés (Motor6D) : 38, les copies des fiches installées sous l'id d'une espèce (`rigs_fiches_attribution.lua`). Les 38 originaux
  des fiches (noms `cerbere_couronne`, `loup_cristal_violet`...) sont aussi dans le dossier mais aucune espèce ne les appelle.
- Statiques : 259 (4 à 7 maillages groupés par couleur, sans articulation) : animés seulement d'un bloc (voir `VieStatique`).
- Le serveur n'affiche jamais un « bloc » à un joueur qui a le client : le Part serveur est caché localement (`MonsterVisuals.create`).

## Anomalies de couleur (données du bestiaire, lecture seule)
- Créatures de pierre rose, mauve, verte ou cyan vif : gardien_des_sables (rose 204,65,112 et runes vertes), gardien_des_bassins,
  eboulis_du_bourbier, totem_des_congeres, gardien_ardent, gargouille_incandescente, statue_des_mosaiques, gardien_des_dunes
  -> corrigées par `data/monstres/correctifs_couleurs.lua` + `tools/monstres/studio/corriger_couleurs.luau`.
- `eboulis_du_col` : rose par fidélité à la fiche 34 (golem livre rose), laissé tel quel.
- 19 teintes néon (saturation > 0,8, valeur > 0,9) sur le rôle corps : ramenées à 0,6 de saturation (même script).
- `gardien_des_falaises` (fiche golem de pierre bleu, 2,9 studs) : échelle 0,60 du bestiaire (4,9) ; non corrigé, c'est un choix de taille.
- Cause de fond du « rose » partout : l'ancienne règle de `MonsterVisuals.restyle` portait toute pièce sombre à saturation 0,45
  et valeur 0,74 sans garder la teinte (yeux et gueules presque noirs devenaient roses, un pelage sombre bleu vif). Remplacée par
  `shared/logic/monstres/Teinte.lua`.

## Matières
Les palettes `apparences/*.lua` citent des matières (Plaster, Leather, Basalt...) qui n'ont pas d'équivalent exact dans `Enum.Material`
et ne sont appliquées nulle part sur les gabarits : `restyle` force `Plastic` mat sur les statiques. Les fiches gardent leurs matières.
