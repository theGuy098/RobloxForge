# Ajouts au plan (décidés avec le créateur)

Le plan d'origine (`02_plan_opus_etapes.md`) n'a aucune phase dédiée à la modélisation 3D. Deux ajouts, sans renuméroter les phases existantes :

## Phase G : prototype gris (en continu, dès la phase 4)
- Une petite zone de test jouable : sol, cubes pour monstres et armes, mannequin d'entraînement, PNJ en blocs.
- Chaque phase suivante y ajoute sa démonstration (niveaux, classes, forge, marché, quêtes) pour jouer le système réellement.
- Aucun asset final : tout est remplaçable par la phase A sans toucher à la logique (les modèles sont référencés par des identifiants dans les données).
- Critère : à chaque point d'arrêt, la démonstration se joue dans Studio.

## Phase A : production artistique (après la phase 8, en parallèle des phases 9 à 11)
- Contenu : 324 armes, 108 pièces d'armure, monstres par région, 5 continents (Valdrenne d'abord), effets visuels, icônes.
- Méthode : modèles faits sous Blender, complétés par des ressources libres du Creator Store après vérification des droits ; textures sous Krita ; budget de polygones et de mémoire mobile fixé avant de commencer.
- Ordre : armes de départ et monstres des premières zones, puis Valdrenne, puis le reste par lots.
- Critères : aucun asset sans licence vérifiée ; budget mobile respecté ; remplacement des cubes sans régression des tests.
- Point d'arrêt : revue visuelle par lot.

## Impact sur la phase 10
Le terrain de Valdrenne (streaming, zones) reste en phase 10 ; la phase A fournit les décors et modèles qui l'habillent.

## Précisions du créateur sur la phase A
- Le créateur ne modélise pas en 3D et préfère **ne pas dépendre du Creator Store** (usage ponctuel par Claude possible après vérification des droits).
- Qualité visée : **premium**, quitte à y passer plusieurs semaines. Bâtiments principaux originaux, grands, tous différents ; petites villes : maisons réutilisées avec variations (couleurs, jardins, arbres). Procédural autorisé en complément, jamais comme excuse pour un résultat pauvre.
- Terrain avec reliefs, herbe et sol détaillés, **végétation animée légère** (buissons, feuillages, herbe), petits effets d'ambiance.
- **Effets visuels** : trait d'arme simple pour les attaques de base ; effets poussés, propres au thème de l'arme (feu, glace…), pour les compétences techniques et les ultimes.
- **Animations** : fabrication d'objets, de consommables, ajout d'une classe (ouverture d'un livre avec séquence complète).
- Le créateur enverra plus tard une **vidéo de référence** pour la construction des bâtiments.
- Modèle prévu pour la phase A : Opus 5.5.
- Pipeline, outils et plan de production : `docs/art_pipeline.md`.
- Nouveau système de maîtrise d'arme (phase 6) : `docs/design_systemes.md`, section 7b.
