# Objets du prologue

32 modèles dans `art/export/carte/objets_histoire/`, script `art/blender/carte/objets_histoire.py`, planche `art/preview/carte/objets_histoire.png`. Branchement et import : `docs/reprise/branchement/objets3d.md`.

- Origine au sol, façade vers +Z dans Roblox, 2 500 triangles au plus, noms neutres. Pièce `Lueur` en Neon.
- Posés chez le joueur seulement, au point que l'histoire lui montre (`ObjetsTenusData.histoire`). La quête ne change pas : l'invite, la distance et la validation restent celles du serveur.
- Un objet ramassé ou déblayé (éclats, herbes, gravats, bardeaux) part avec son point. Le poulailler, le panier, l'ardoise et les fleurs restent jusqu'à la fin de la partie.
- Livrés mais pas encore posés : voir la note de branchement.

Contrôles : `verifier_faces.py` 0 objet au-dessus de 0,4 % ; `controle_studio.py` 0 erreur.
Jamais vus dans Roblox Studio ; places à vérifier sur le vrai village.
