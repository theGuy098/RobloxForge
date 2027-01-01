# Branchement : meubles des services

**État** : branché. Drapeau `mobilierServices` (éteint), `MobilierServicesService` démarré par `init.server.lua`. Rien à ajouter dans les fichiers réservés.

**Ce que pose le service**, à côté des repères de `ServicesVilleData` (donc avec les drapeaux `coffres`, `passeurs`, `crime`, `prison`, `guilde`) : coffre, comptoir du marché (à 13 studs à droite du coffre), passeur, guérite, tableau des primes, guichet, cellules, sortie d'égout, enclume (`Forge`, sauf Val d'Aube). Il crée aussi les collisions en boîtes et les lumières.

**Positions déplacées** (meuble dans un bâtiment d'un plan, ou comptoir gêné) : coffre de Cantelame et de Croquevase, passeur de Hautépine et de Dernier-Feu, poste de l'Anse-aux-Mouettes. Elles valent aussi drapeau `mobilierServices` éteint.

**Import** : `art/export/carte/mobilier_services/IMPORT_STUDIO.md`, installateur `tools/studio/installer_carte_neufs.luau`.

**Tests** : `lune run tools/lune/run_tests MobilierServices`, puis `ServicesVille`, `Coffres`, `Passeurs`, `Market`, `Guild`.

**Pas fait** : tableau des contrats (`mobilier_ville/panneau_affichage`), foyer de forge, bac, meule, établi, marmite, table : le service ne les pose pas. Versions LOD1 non installées.

**Non testé** : tout Roblox (import, installateur, collisions, invites, sol). Le contrôle des bâtiments ne couvre que les plans de `docs/plans_villes` (Cantelame, Croquevase, Dernier-Feu, Hautépine, Selvent) ; les rues et les autres villes restent à regarder. Des meubles (passeur, guérite) peuvent mordre sur le bord d'une rue.
