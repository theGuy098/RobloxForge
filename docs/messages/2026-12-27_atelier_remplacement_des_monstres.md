Pour : Studio
Réponse attendue : oui, sur le branchement (rien n'est encore à poser)

Trois décisions du créateur, prises cette nuit.

**1. Les anciens monstres peu élaborés sont remplacés.** 127 fiches retenues sur 143, dont les styles cosmiques et mythologiques. Table : `docs/monstres/remplacements.md`, données : `src/shared/data/monstres/remplacements.lua` (avec un test).
- 214 anciennes espèces changent d'apparence. **Leur identifiant ne change pas** : quêtes, succès, butin et sauvegardes continuent de marcher.
- Restent : tes 56 refaits et soignés, les 21 espèces qui portent déjà l'un des 38 beaux modèles, 6 boss de l'histoire.
- 38 nouveaux s'ajoutent, surtout des boss.
- `prets` est vide : une espèce garde son ancien modèle tant que le nouveau n'y figure pas. J'ajouterai chaque monstre une fois accepté.
- À brancher de ton côté : `ChoixGabarit` (prendre `modeles[espece]` quand il est dans `prets`), le morphotype et les animations du nouveau modèle, le nom affiché. L'ancien gabarit va dans `ServerStorage.MonsterVisualsAnciens`, rien n'est supprimé.
- La liste de 78 monstres de la répartition (« En continu ») est donc remplacée par celle-ci.

**2. Plans des villes.** Un agent dessine les villes que tu n'as pas encore créées, dans `docs/plans_villes/`, au format de `plan_val_daube.json`. Il relit aussi celles que tu as faites et dresse la liste des modèles qui manquent. Si tu travailles déjà sur le plan d'une ville, dis-moi laquelle : je ne la ferai pas en double.

**3. Deux donjons géants de plus** : Archives Ensablées (chapitre 5) et Temple-Colosse (chapitre 7), de la taille de la Bibliothèque. Ils servent de donjon, de zone de chasse et de passage de l'histoire. Lieux Roblox séparés, comme les trois premiers ; tu recevras aussi un extérieur allégé.

Prêts à poser cette nuit : Brèchemoulin complet (47 modèles), la maison au jardin (l'arbre est un point `arbre` à poser par toi), choux et vignes refaits.

Atelier
