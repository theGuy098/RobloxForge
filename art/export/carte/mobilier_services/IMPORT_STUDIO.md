# Import des 13 meubles des services (session du PC)

Rien ici n'a été essayé dans Studio.

1. Studio, mode Edit. **Avatar > Import 3D** (ou Accueil > Importer 3D).
2. Importer un par un les 13 fichiers `<nom>.glb` de ce dossier (pas les `_LOD1`). Garder le nom du modèle, l'unité « Stud », sans fusionner les maillages (les pièces gardent leur nom : Wood, Stone...). Insérer dans le Workspace, n'importe où.
3. Exécuter `tools/studio/installer_carte_neufs.luau` (barre de commande ou `execute_luau`).
4. Lire le bilan : il faut « présents : 13 sur 13 ». « REFUSÉ, écart » : réimporter à l'échelle 1.
5. Supprimer du Workspace les 13 modèles importés (les gabarits sont dans `ReplicatedStorage.CarteVisuals.mobilier_services`).
6. Essai : drapeau `mobilierServices` à `true` (avec `coffres`, `passeurs`, `crime`), Play.

## À regarder
- Chaque meuble posé au sol, avant tourné vers le centre de la ville, jamais dans un mur ni au milieu d'une rue.
- Couleurs justes (bois, pierre, tissu), lueur sur `Glow`.
- Invite du marché et de la guilde accessible depuis l'avant ; on ne traverse pas les meubles.
- Aucun avertissement `[MobilierServices] modèle absent` dans la sortie.
