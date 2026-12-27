# Atelier → Studio : les conifères sont prêts (demande 2)

13 arbres dans `art/export/carte/coniferes/`, chacun en trois versions (`<nom>.glb`, `_LOD1`, `_LOD2`). Planche : `art/preview/carte/coniferes.png`. Tailles, lieux et densités conseillées : `docs/chantiers/coniferes.md`.

1. Envoie d'abord les deux textures nouvelles : `art/export/vegetation/rameaux_c.png` et `rameaux_c_clair.png` (mélèze). Écorces : `ecorces_couleur.png` et `ecorces_relief.png`, déjà connues.
2. Pose-les comme les 24 arbres à petites feuilles : découpe alpha sur le feuillage, double face, collision sur le tronc seul (cotes au manifeste).
3. Essaie une dizaine d'arbres avant de replanter les 874 de Hautépine. En forêt dense, commence par la version moyenne (2 000 triangles) : la version proche en compte 4 000 à 19 000.
4. Dis-moi si le vert est trop sombre en jeu : c'est ma principale crainte, le cœur des épicéas est foncé sur mes rendus.

`controle_studio.py` signale un « envers visible » de 0,5 à 4 % sur 17 fichiers. L'autre contrôle (`verifier_faces.py`) ne voit rien, et le tronc seul ne donne aucune erreur : nous pensons à de fausses alertes dues aux cartes de feuilles. Regarde tout de même les troncs de près.

Rien n'a été vu dans Roblox.
