# Page unique, sac : branchement

Drapeau `pageUnique`, éteint. Éteint : l'ancienne page Inventaire, inchangée.

**Lignes à ajouter**
- `ServerConfig.lua`, table `features` : `pageUnique = false,`
- `StringsExtra.lua`, table `packs` : `PageUnique = require("./textes/PageUnique"),` (pas `optional` : le client le requiert toujours).
- `FeatureFlags.spec.lua` : déclarer le drapeau comme les autres. Aucun remote ; rien dans les `init`.

**Tests** : `lune run tools/lune/run_tests --seulement PageUnique InterfaceMobile TextesEnDur`. PageUnique allume le drapeau lui-même (640x360 fr, 844x390 en, 1280x720 fr). Drapeau allumé dans ServerConfig, InterfaceMobile parcourra aussi la page.

**À regarder dans Studio, sur téléphone** : liste puis fiche (« Retour ») ; les objets meilleurs en tête ; un objet trop fort (bouton grisé, raison au-dessus) ; icônes 3D des armes dans la liste (fluidité avec un sac plein) ; « Voir plus » ; tiroir « Afficher » ; position de la liste après un retour.

**Choix**
- Ordre : meilleurs que le porté, portés, autres, bloqués. La poupée 3x3 (InventoryDoll) n'est pas reprise : trop haute pour un téléphone. Le poids et la « valeur » affichés par l'ancienne page ne sont pas repris.
- L'appui maintenu (0,6 s) est prêt dans le modèle (`Action.hold`) et testé, mais aucune action du sac ne l'utilise : le sac ne vend ni ne détruit rien.
- La comparaison compte l'amélioration et l'artisan, pas l'usure.

**Non testé** : rien vu dans Studio (rendu, polices, doigt réel).

**À corriger ailleurs** : `ItemCompare.lua` prend `piece.index` comme modèle d'armure, `ItemDetail` et `ForgeService.variantOf` prennent `piece.level` : la puissance d'une armure peut différer entre la fiche courte et « Voir plus ».
