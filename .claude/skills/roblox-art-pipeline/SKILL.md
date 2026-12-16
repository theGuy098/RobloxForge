---
name: roblox-art-pipeline
description: Production artistique du jeu Roblox RobloxForge (phase A) : bâtiments, terrain, végétation animée, armes, effets visuels, animations. À charger avant toute génération 3D, VFX ou animation dans ce dépôt.
---

# Production artistique RobloxForge

1. Lire `docs/art_pipeline.md` en entier, puis `docs/bible_monde.md` et la bible artistique (`docs/bible_artistique.md` si elle existe ; sinon la créer d'abord et la faire valider).
2. Tester la connexion au Studio MCP officiel (`list_roblox_studios`). S'il est inutilisable, passer par Blender en ligne de commande (`C:\Program Files\Blender Foundation\Blender 5.3\blender.exe --background --python <script>`) ou par des fichiers synchronisés avec Rojo.
3. Toujours boucler : construire, `screen_capture` (ou capture du créateur), comparer à la bible, corriger. Ne jamais déclarer une scène réussie sans l'avoir vue.
4. Règles : chaque bâtiment principal est unique ; kits modulaires avec variations pour les villages ; aucun modèle du Creator Store sans vérification (auteur, licence, scripts cachés) ; effets et animations pilotés par des données, jamais codés en dur dans les compétences ; budgets mobile respectés.
5. Ne jamais saisir de clé d'API : le créateur la fournit via une variable d'environnement.
6. Travailler par lots, avec un point de validation du créateur par lot ; mettre à jour `docs/journal.md`.
