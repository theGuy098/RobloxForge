# Végétation et vent : cahier des charges

Texte du créateur, mot pour mot, 23 décembre 2026 au soir. Il commande pour toute la végétation du jeu.

## Ce qui existe déjà (à améliorer, pas à doubler)
- Vent : `src/shared/logic/Wind.lua` (fonctions pures de l'heure, identiques sur tous les serveurs ; règle de la steppe). C'est la source unique de la direction.
- Distribution et niveaux de détail : `PlanVegetation.lua`, `PlanArbres.lua`, `ArbresLod.lua`, `ArbresLodController.lua`, `VegetationController.lua`, `tools/studio/planter_zone.luau`, `installer_arbres.luau`.
- Couleurs par région : `PalettesArbres.lua`, `ColorationArbres.lua`.
- Modèles : 80 arbres à cartes de feuilles (`art/blender/arbres_premium`), buissons (`nature_premium`), végétation de steppe et de désert d'Atelier, herbe du terrain Roblox (décoration), sensible à `Workspace.GlobalWind`.
- Budget téléphone : 1 000 000 de triangles et 1 000 appels de dessin affichés, 30 images par seconde.

## Précision du créateur (24 décembre, 0 h 45), prioritaire
« Les feuilles des arbres sont trop grandes, donc fais des vraies feuilles beaucoup plus petites mais beaucoup plus nombreuses. » Vaut pour toutes les essences, les arbustes et toutes les distances. Les troncs restent solides.

---

REWORK GLOBAL — SYSTÈME DE VÉGÉTATION ET SIMULATION DU VENT

Tu dois effectuer une refonte qualitative complète de l'ensemble de la végétation de mon jeu Roblox.

Je veux atteindre un niveau de qualité visuelle nettement supérieur, avec une végétation dense, organique, détaillée et naturelle. L'objectif est de se rapprocher de la qualité environnementale des grands jeux open-world modernes, notamment Zelda BOTW/TOTK, Red Dead Redemption 2 ou des productions Unreal Engine.

Les captures fournies représentent l'état actuel du jeu. Analyse-les attentivement avant de commencer.

IMPORTANT : Je ne veux pas simplement augmenter la densité de végétation ou modifier les couleurs. Je veux améliorer fondamentalement la qualité géométrique, la diversité des modèles, leur intégration dans le terrain et leur comportement animé.

---

1. REFONTE COMPLÈTE DES MODÈLES VÉGÉTAUX

Passe en revue absolument tous les modèles végétaux existants :

- Arbres.
- Arbustes.
- Buissons.
- Plantes sauvages.
- Fleurs.
- Herbes hautes.
- Herbes basses.
- Petites plantes.
- Végétation aquatique si présente.
- Toute autre forme de végétation utilisée dans les différents biomes.

Remplace ou retravaille les modèles insuffisamment qualitatifs.

Feuillages

C'est l'un des points les plus importants.

Je veux des feuillages beaucoup plus détaillés et naturels :

- Feuilles individuellement reconnaissables, avec des silhouettes irrégulières.
- Variations de taille, d'orientation, de courbure et de couleur.
- Plusieurs couches de feuillage pour créer de la profondeur.
- Branches partiellement visibles à travers le feuillage.
- Silhouettes organiques, jamais parfaitement sphériques ou géométriques.
- Variations de densité au sein d'un même arbre.
- Ombres et éclairages cohérents entre les différentes couches.
- Différenciation visuelle entre les jeunes pousses et les feuilles matures.

Évite absolument les grosses masses de feuilles uniformes qui donnent un aspect artificiel aux arbres.

Chaque espèce doit avoir sa propre identité visuelle.

Architecture des arbres

Les arbres doivent présenter :

- Des troncs aux formes naturelles et irrégulières.
- Des branches de différentes épaisseurs.
- Une ramification crédible.
- Des variations naturelles dans leur inclinaison.
- Des racines visibles lorsque cela est pertinent.
- Une transition progressive entre le tronc, les branches et les feuilles.

Évite les arbres constitués d'un simple tronc cylindrique surmonté d'une masse de feuillage.

---

2. REMPLACER LES TEXTURES D'HERBE PAR DE LA VÉRITABLE GÉOMÉTRIE

C'est une priorité absolue.

Actuellement, certaines zones donnent l'impression que le terrain est simplement recouvert d'une texture ressemblant à de l'herbe.

Je veux une véritable végétation géométrique.

Crée un système de couverture végétale reposant sur de véritables modèles 3D :

- Brins d'herbe individuels ou regroupés en petites touffes.
- Hauteurs et inclinaisons variables.
- Différentes nuances de vert.
- Silhouettes irrégulières.
- Touffes de différentes densités.
- Petites plantes et mauvaises herbes intégrées naturellement.
- Transitions progressives entre les zones d'herbe dense et les zones dégagées.

L'herbe doit avoir du volume et une silhouette identifiable, même lorsque la caméra se rapproche.

Ne place pas simplement des dizaines de modèles identiques côte à côte.

Développe un système de génération permettant de varier les compositions et d'éviter les motifs répétitifs.

Le terrain doit également intégrer des variations naturelles :

- Terre visible entre certaines touffes.
- Petites zones de végétation clairsemée.
- Mélanges d'herbes de différentes espèces.
- Transitions entre herbe, terre, rochers et autres surfaces.
- Végétation plus dense dans certaines zones et plus rare dans d'autres.

Je veux que le joueur ait réellement l'impression de traverser un champ végétalisé et non une surface texturée.

---

3. SYSTÈME GLOBAL DE VENT — ANIMATION DE LA VÉGÉTATION

Je veux intégrer une véritable simulation visuelle du vent dans l'ensemble de la végétation.

Tous les végétaux doivent réagir au vent de manière cohérente.

Direction globale

Crée un système centralisé de gestion du vent.

Il doit définir :

- Une direction globale.
- Une intensité.
- Une vitesse.
- Des variations progressives d'intensité.
- Des rafales occasionnelles.
- Des périodes de vent faible.

RÈGLE ABSOLUE : tous les végétaux d'une même zone doivent être soumis à la même direction de vent.

Il ne faut jamais avoir un arbre qui penche vers la gauche tandis que les herbes voisines sont poussées vers la droite.

Le vent doit être cohérent à l'échelle de l'environnement entier.

Les changements de direction doivent être progressifs, jamais instantanés.

Animation des arbres

Les arbres doivent présenter plusieurs niveaux de mouvement :

- Légère oscillation des branches principales.
- Mouvement plus visible des petites branches.
- Feuilles qui vibrent légèrement.
- Déformation progressive des extrémités des branches.
- Réaction plus importante lors des rafales.

Le tronc ne doit pas se comporter comme un objet rigide qui bascule entièrement.

Les mouvements doivent être subtils, organiques et déphasés entre les différentes parties de l'arbre.

Animation des herbes et arbustes

Les herbes doivent onduler dans la direction du vent.

Je veux observer :

- Une inclinaison progressive des brins.
- Des oscillations naturelles.
- Des variations de mouvement entre les touffes.
- Une propagation visuelle des ondulations dans les grandes surfaces herbeuses.
- Une réaction plus importante pendant les rafales.

Les arbustes doivent également réagir au vent avec des mouvements différenciés entre leurs branches et leurs feuilles.

Contraintes techniques Roblox

Roblox ne permettant pas de modifier librement les sommets des MeshParts avec un shader personnalisé, choisis une architecture compatible avec ses véritables capacités.

Privilégie notamment :

- Les meshes riggés avec Bones pour les végétaux qui nécessitent une déformation.
- Les animations adaptées aux petites branches et aux feuillages.
- Des systèmes de mouvement simplifiés pour les végétaux moins détaillés.
- Une animation collective des touffes d'herbe lorsque cela permet de réduire le coût CPU.

Ne crée surtout pas une boucle RunService coûteuse pour chaque brin d'herbe.

Centralise les calculs dans un contrôleur de vent partagé.

---

4. DIVERSITÉ ET DISTRIBUTION NATURELLE

Je ne veux pas que les végétaux apparaissent comme des objets placés artificiellement sur une grille.

Développe un système de distribution naturelle.

Il doit prendre en compte :

- Le biome.
- L'altitude.
- La pente du terrain.
- La proximité de l'eau.
- Le type de sol.
- La densité végétale locale.
- La proximité d'autres espèces.

Ajoute des variations procédurales pour éviter les répétitions visibles.

Deux arbres d'une même espèce ne doivent pas nécessairement avoir exactement la même silhouette.

Évite les alignements artificiels et les espacements uniformes.

La végétation doit former des ensembles naturels : petits bosquets, groupes d'arbustes, zones d'herbes hautes, clairières et transitions progressives.

Les différents modèles doivent également être répartis intelligemment afin de préserver la lisibilité des paysages.

---

5. OPTIMISATION ET LEVEL OF DETAIL (LOD)

La qualité visuelle ne doit pas détruire les performances.

Mon jeu possède un environnement open-world de très grande dimension. Il est donc impératif de construire un système performant.

Implémente :

- Plusieurs niveaux de détail pour les arbres et les arbustes.
- Des versions simplifiées des végétaux à moyenne distance.
- Des silhouettes optimisées à grande distance.
- Une gestion intelligente de la densité selon la distance de caméra.
- Du streaming et du chargement progressif.
- Une réduction des animations des végétaux éloignés.
- Une désactivation ou simplification des animations hors champ lorsque pertinent.

Pour l'herbe, privilégie des touffes géométriques regroupées plutôt que des milliers de petits objets indépendants.

Évite les scripts qui parcourent continuellement l'intégralité de la végétation.

La simulation du vent doit avoir un coût proportionnel aux éléments réellement visibles et pertinents.

---

6. COHÉRENCE VISUELLE ET INTÉGRATION

Tous les nouveaux modèles doivent être cohérents avec la direction artistique actuelle du jeu.

Je veux conserver :

- Les ambiances lumineuses existantes.
- Les couchers de soleil colorés.
- Les variations atmosphériques.
- Le style général des environnements.

Ne compense pas une mauvaise géométrie par une saturation excessive ou des couleurs artificiellement accentuées.

Travaille plutôt sur :

- La qualité des silhouettes.
- La profondeur des feuillages.
- Les variations naturelles de matériaux.
- Les ombres.
- La diversité des espèces.
- L'intégration entre les modèles et le terrain.

---

7. ARCHITECTURE TECHNIQUE ET INTÉGRATION

Avant toute modification :

1. Analyse l'architecture actuelle du système de végétation.
2. Identifie les générateurs, modèles, scripts, modules et dépendances concernés.
3. Identifie les éventuels systèmes déjà présents pour le vent, les biomes et la distribution.
4. Détermine ce qui doit être conservé, remplacé ou refactorisé.

Je veux une architecture centralisée et réutilisable.

Évite de créer un système indépendant pour chaque espèce.

Le contrôleur de vent doit être partagé par tous les végétaux. Les paramètres des différentes espèces doivent être configurables sans dupliquer la logique.

Ne casse aucune fonctionnalité existante du jeu.

Respecte l'architecture actuelle du projet, Rojo et les conventions déjà utilisées.

Ne crée pas de nouveaux systèmes en parallèle lorsqu'un système existant peut être amélioré.

---

8. CRITÈRES DE VALIDATION

Ne considère pas le travail terminé simplement parce que les nouveaux modèles existent.

Je veux que tu vérifies visuellement et techniquement le résultat.

Effectue des tests dans plusieurs environnements :

- Grande prairie.
- Zone boisée.
- Terrain vallonné.
- Zone proche d'une rivière.
- Paysage avec végétation clairsemée.
- Vue rapprochée sur les feuillages.

Vérifie particulièrement :

1. La qualité des feuilles à courte distance.
2. Le volume réel des herbes.
3. L'absence de répétitions géométriques évidentes.
4. La cohérence de la direction du vent.
5. La fluidité des animations.
6. L'absence de mouvements mécaniques.
7. Les performances avec une forte densité végétale.
8. Les transitions LOD.

Résultat attendu : lorsque le joueur observe une prairie, il doit voir une véritable masse de végétation composée de milliers de brins d'herbe, de plantes et de variations naturelles. Lorsqu'il observe un arbre, il doit distinguer un feuillage complexe, volumétrique et animé.

Je préfère un nombre raisonnable de modèles extrêmement qualitatifs, intelligemment distribués et optimisés, plutôt qu'une quantité massive de végétaux médiocres.

Prends le temps nécessaire pour produire une véritable amélioration qualitative globale. Ne te contente pas d'une modification superficielle.
