# Erreurs déjà rencontrées

| Symptôme | Cause | Remède |
|---|---|---|
| « C'est une copie de… » | référence prise au pied de la lettre | garder l'esprit, inventer une autre silhouette |
| « C'est basique » | grandes surfaces unies, primitives visibles | textures partout, moulures, trois échelles de détail |
| Couleurs fluo | teintes froides saturées | `adoucir`, palettes nuancées, émission faible |
| Étages invisibles derrière le verre | verre trop opaque, intérieur sombre | verre plus clair, lumière et plafonds visibles, structure blanche |
| Bandes noires, scintillement | deux faces confondues | décaler d'au moins 0,05 |
| Mur ou volume qui disparaît | faces à l'envers | recalculer les normales, contrôler |
| Trous noirs dans un vitrail | écoinçons sans verre | fond de verre sombre derrière |
| Chapiteau en masse informe | feuilles trop larges qui se recouvrent | moins de feuilles, plus étroites, deux teintes |
| Filets dorés en pointillé sur les livres | corde droite qui rentre dans le dos arrondi | suivre tous les points de l'arrondi |
| Cuir en peau de crocodile | carreau trop grand | réduire les studs par carreau |
| « N triangles > 10000 » | trop d'ornements d'une même matière | moins de côtés, ou répartir sur une seconde matière |
| GLB énorme | images incluses | `export_image_format="NONE"` |
| Rendu en échec : image introuvable | dossier de textures absent | `textures.py` vers `art/export/batiments/textures`, ou `RF_TEXTURES` |
| Texture ignorée dans Studio | matière de base différente de celle de la variante | l'export écrit la matière de base de la texture |
| Image vide dans Studio | numéro de Decal au lieu de l'image | `InsertService:LoadAsset` |
| Pièces introuvables au rangement | nom de partie supposé d'une lettre | format `partie:fHEX` séparé par des espaces |
| Import en un seul bloc | fusion des meshes activée | réimporter sans fusion |
| On traverse le sol | secteur importé sans l'assembleur | poser avec l'assembleur, qui crée les collisions |
| Joueur bloqué dans l'escalier | marches en collision | une seule rampe de 35° au plus |
| Planche d'aperçu toute noire | mauvais noms de fichiers | vérifier la liste avant de juger l'image |
| Travail perdu à la fermeture | rien de commité | sauvegarder à chaque étape vérifiée |
