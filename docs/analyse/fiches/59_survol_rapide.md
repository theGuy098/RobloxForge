# Survol rapide des lots non lus

29 décembre 2026, par le pilote, à la demande du créateur (audit très court). **Seulement les titres et les en-têtes du registre** : rien ici n'est prouvé ligne à ligne. Ouvrir le fichier avant de s'en servir.

| Lot | Contenu | À retenir |
|---|---|---|
| 37 carte (35 fichiers) | réglages du relief, sols, météo, végétation, sons, données de la carte | `data/carte/*` et `SfxCustom` sont **générés** : relancer l'outil, ne jamais éditer. Jamais chargés : `SolsData`, `VegetationContinentData`, `VilleCatalogue`, `VillePlanData`, `monde/biomes`, `ArbresLod` |
| 42 documents (29) | briefs 3D, rapports de carte, chantiers | utiles : `chantiers/A_FAIRE_DANS_STUDIO.md`, `DEMANDES_3D.md`, `LIVRAISONS_ATELIER.md`, `RETOURS_STUDIO.md`. `boucle_agents.md` est un journal ancien |
| 50 (863) | intégration continue, scripts Blender des arbres, bâtiments géants et bestiaire, sons et voix | bâtiments géants déjà faits : Archives Ensablées, Temple-Colosse, Bibliothèque, Cathédrale, Tour de la Guilde |
| 51 (719) | exports du bestiaire : `rig`, `effets`, `jeu` par monstre | 127 monstres prêts en données ; `studio/*.lua` générés par `gen_rigs_bestiaire.py` |
| 52, 53 | outils et exports | fiches commencées, coupées par la limite |
| 54 (77) | génération du monde, rigs des monstres, plans de villes, sons | `tools/monde_gen` vise surtout l'ancien monde ; `tools/plans_villes` et `tools/sfx` servent encore. Ne pas lancer `rojo_miroir` ni `rojo_surveille` (Rojo reste arrêté) |
| 55 (73) | scripts à lancer dans Studio | `envoyer_code.py` et `envoyer_code.luau` : mettre le code dans la place sans Rojo. `installer_*` : monstres, sols, végétation, textures. Beaucoup d'essais ont un script de fin (`*_fin.luau`) à lancer ensuite |
| 56 (52) | contrôles Studio, villes, vérifications | `smoke_test.luau`, `verifier_collisions.luau`, `verifier_destinations.luau`, `verifier_secrets.py`, `verifier_faces.py` |
| 57 divers (53) | diagnostic, caméra, moments forts, aides | dormants utiles : `CameraPath`, `CharacterCreation`, `ContextHelp`, `DuckLogic`, `PreloadController`, `Funnel` |

## Premier passage dans Studio, le jour où il sera relié
1. `smoke_test.luau` et les contrôles en lecture seule.
2. `envoyer_code` avec le profil `tranche`, dans une copie de la place.
3. `installer_*` seulement pour ce que `tranche` utilise.
4. Captures, puis avis du créateur.
