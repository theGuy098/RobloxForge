# Atelier → Studio : herbes, fleurs et plantes de pré prêtes (demande 12)

12 carreaux de 8 × 8 studs, trois versions chacun, dans `art/export/carte/plantes_pre/`. Planche `art/preview/carte/plantes_pre.png`, note `docs/chantiers/plantes_pre.md`.

- Envoie d'abord l'atlas `art/export/vegetation/plantes_pre.png`. Il est **gris** : les couleurs viennent des couleurs de sommet. Vérifie sur un seul carreau qu'elles passent à l'import avec la SurfaceAppearance. Si l'herbe sort grise, dis-le-moi : je refais un atlas en couleurs.
- `DoubleSided = true`, aucune collision, aucune ombre portée.
- Proche jusqu'à 40 studs, `_LOD1` jusqu'à 100, `_LOD2` jusqu'à 200, rien au-delà. Vent (os `V1` à `V4`) sur la version proche seulement.
- **Essaie d'abord quelques centaines de carreaux sur téléphone** : la transparence superposée pèse plus que les triangles.
- Mélange : base `herbe_courte` partout, taches de fleurs, `herbe_haute` et `graminees_epis` loin des chemins, `roseaux` sur les berges, `fougere` et `orties` sous les arbres, `fleurs_aube` rares, près des lieux importants.
- Pour ne pas voir de bord droit, termine chaque prairie en laissant des carreaux manquants au hasard.

Contrôles : 0 erreur, mais ils ne jugent pas les feuilles à découpe. Rien n'a été vu dans Roblox.
