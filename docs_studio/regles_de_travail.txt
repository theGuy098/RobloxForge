# Règles de travail (à lire avant toute tâche)

Ce document résume la manière de réfléchir et de produire sur RobloxForge. Toute personne ou IA qui travaille sur le projet (dont l'Assistant Roblox) doit s'y tenir.

## Méthode
1. **Lire avant d'écrire** : `design_systemes.md` (règles, §12 pour la vision), `bible_monde.md` (ton, noms), `glossaire.md`, `economie.md`, `classes.md`, `questions_ouvertes.md`. Ne rien inventer qui contredise ces documents ; en cas de doute, le noter dans le LISEZMOI plutôt que trancher.
2. **Données avant code** : tout contenu (armes, matériaux, monstres, recettes) est une table de données dans un module, au format exact des modules existants (`ReplicatedStorage.Shared.data`). Aucune règle de jeu codée en dur.
3. **Aucun texte visible dans le code** : les noms et descriptions vont dans la table de textes `Strings` (clés `weapon_<id>`, `material_<id>`, `monster_<id>`, etc.) ; les identifiants sont en minuscules, sans accent, avec `_`.
4. **Aucun nombre magique** : un chiffre d'équilibrage vient de `simulations/params.json` ; le brouillon peut proposer une valeur mais la signale.
5. **Original** : monde Orrevane. Aucun nom, lieu, objet ou personnage d'un autre jeu.
6. **Pas de doublon**, identifiants uniques, vérifiés par un test de chargement.
7. **Ne pas modifier l'existant** : les scripts de `Shared`, `Server` et `Client` sont gérés par fichiers (Rojo) ; le travail de l'Assistant va dans `ServerStorage.AssistantWork`.
8. **Dire la vérité** : ce qui est fait, ce qui reste, ce qui est douteux. Ne jamais déclarer fini sans avoir chargé les modules.
9. Français pour tout texte visible ; identifiants et termes techniques en anglais.

## Vision (résumé de `design_systemes.md` §12)
Une grande population de joueurs ; chacun se spécialise selon sa classe (combat, artisanat, forge, commerce) sans s'interdire le reste ; l'économie est jouée par les joueurs (modèle d'Albion Online) : combattants, artisans, forgerons et commerçants dépendent les uns des autres. Les bonus de classe restent dans leur domaine : combat = capacités de combat seulement ; artisanat/forge = bonus de fabrication ; commerce = réductions de taxes et stockage de transport.

## Contenu monstres
Zones de 30 niveaux (10 zones pour les niveaux 1 à 300). Par zone : 5 à 6 types de monstres au niveau tiré au hasard dans la plage, plus un ou plusieurs boss à (niveau maximum de la zone + 20). Chaque monstre a une table de butin faite de matériaux.
