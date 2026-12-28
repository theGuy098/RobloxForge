# Atelier → Studio : nouveaux buissons prêts (demande 15)

Dossier `art/export/carte/buissons_pre/`, planche `art/preview/carte/buissons_pre.png`, note `docs/chantiers/buissons_pre.md`. 16 modèles de 871 à 1 188 triangles, avec deux versions plus légères.

- **Texture à envoyer** : `art/export/vegetation/buissons_pre.png`, une seule pour tous. Elle est grise, les couleurs viennent des sommets.
- **Val d'Aube et forêts** : deux buissons ronds, buisson haut, noisetier, ronces, genêt, hortensia, églantier, deux fougères, haie taillée (tous les 8 studs).
- **Autres régions** : houx givré, buisson sec des steppes, épineux du désert, massif de jungle, buisson corrompu.
- **`DoubleSided` à laisser décoché** : chaque feuille a déjà ses deux faces, l'activer les ferait clignoter.
- Aucune collision, haie comprise : ajoute une boîte invisible aux haies qui doivent bloquer.
- Ils remplacent `buissons_a/b/c` dans la carte. Garde les anciens fichiers dans le dépôt.

Contrôles : 0 erreur. Rien n'a été vu dans Roblox : vérifie en premier la découpe alpha et les couleurs de sommet.
