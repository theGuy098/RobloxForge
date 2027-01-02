# Cruxmont : la ville a un plan et peut être posée en une séance

**Rien n'est creusé ni remblayé** : la ville suit la pente. Rien n'est branché au jeu, aucun drapeau. Vue : `art/preview/carte/cruxmont_plan.png`. Plan : `docs/plans_villes/cruxmont/plan.json` (et `plan.md`).

## Pose (PC, sous verrou ; mode d'emploi : `tools/studio/LISEZMOI_POSE.md`)
Avant : copie de sécurité de la place.
1. Envoyer `art/export/envoi/pose/crx_1_maillages.glb` à `crx_6_maillages.glb` (1,1 à 3 Mo). Noter chacun : `python tools/carte/lots_village.py noter crx_1_maillages <numéro>`.
2. `python3 tools/carte/cruxmont_lots.py` (écrit les six `.rbxm`).
3. Envoyer les 6 `.rbxm`, noter chacun (`noter crx_1 <numéro>`).
4. Fabrique, une fois par numéro de lot : `(NUMERO, { secondes = 100, bib = "ModelesCruxmont" })`, jusqu'à « 0 restent ».
5. Lancer `docs/plans_villes/cruxmont/poser.luau` en un seul appel (167 Ko ; sinon en ModuleScript puis `require`). Tout va dans `Workspace.Carte.Cruxmont`.
6. Verif sur quelques bâtiments, puis à pied : carrefour, la Coulée jusqu'à la mine, chaque service, un banc du haut et un du bas.

**Retirer** : détruire `Workspace.Carte.Cruxmont`. Le reste n'est pas touché. Un dossier du même nom venu d'ailleurs est mis dans `ServerStorage.crx_anciens`.

## Posé
193 bâtiments (1 décalé de 6 studs ; 12 remplacés par une autre maison), 238 objets et meubles (18 petits sans place : bois, caisses, rochers, une charrette), 150 arbres, ascenseur de mine, 11 rails, 3 wagonnets, rues, marches et socles.

## À regarder dans Studio
- Triangles vus, au calcul : **234 000 au pire** pour 500 000 (9 points, jusqu'à 768 studs). À mesurer sur téléphone.
- 193 bâtiments : **moins que les 250 à 400** demandés pour une ville. Le budget laisse de la place, mais le script de pose grossirait (limite d'un script Studio proche de 200 Ko).
- Pente forte : 717 marches, 193 socles (3,5 studs en général, 10 au plus). Juger si les maisons paraissent perchées.
- Environ 1 850 maillages et 1 600 boîtes pour les bâtiments, 2 300 pièces simples : streaming actif.
- Aspect des quatre bâtiments venus de Brasillon, repeints aux couleurs de Cruxmont.

## Inventé, à valider par le créateur
- La forme : huit « Bancs » (terrasses le long de la pente), sept ruelles, la Coulée (rampe à rails de la place à la mine).
- Les noms : les Bancs (Fougères, Mousses, Lavoirs, Lampes, Porions, Carillons, Fer-Chantant, Géodes), les ruelles, La Place de la Coulée.
- Les lieux : La mine du Fer-Chantant, Fonderie d'Oda (aussi la forge), Halle aux Lingots, La Tablée du Porion, Les Bains chauffés à la coulée, Tour du Guet, Les Wagons de Horn, Maison du Chef de fosse.
- Les textes (pourquoi la ville, l'arrivée, la place, la porte fermée).
- Quatre habitants de plus : tavernier, baigneuse, guetteur, accordeur de carillons.
- Brasillon prête sa halle, son auberge, ses bains et sa maison haute, faute de modèles propres à Cruxmont.
- L'ascenseur est immobile. La « maison en encorbellement » n'est pas utilisée (porte à 28 studs, inaccessible au calcul).

## Lignes pour le pilote
- `Chapitre7.points.galerie_muree` est à (17900 ; -2610), à 2,5 km de la ville. Position proposée, à côté de la mine : (16299 ; 437,7 ; -4835). Non modifié.
- `cruxmont_habitant` et `ServicesVilleData.cruxmont` : positions bonnes, rien à changer.
- `tools/plans_villes/modeles.py` (ligne ~100) plante (`KeyError 'modeles'`) et `tools/plans_villes/releves/` est absent du dépôt : d'où `tools/carte/cruxmont_plan.py`, à part. Aucun outil partagé modifié.

## Refaire et contrôler
`python3 tools/carte/cruxmont_plan.py` puis `python3 tools/carte/cruxmont_ville.py` : **0 faute** le 1er janvier 2027. `poser.luau` est lu sans erreur par StyLua, jamais exécuté. **Rien n'a été vu dans Studio.** Aucun test de jeu lancé.
