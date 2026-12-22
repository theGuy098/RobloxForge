# Passage dans Roblox Studio

Guide complet : `docs/batiments/RECONSTRUCTION.md`.

## Ordre
1. Copie de la place, sauvegarde.
2. Textures : envoi des images, `gen_outils_textures.py`, `Installer.installer()`.
3. Import des `kit_*.glb` **sans fusion des meshes**, sans rien renommer, sans supprimer les cubes `REPERE_*`.
4. `plan_<nom>.rbxmx` dans ServerStorage, un premier secteur, contrôle, puis le reste.
5. Réglages : `StreamingEnabled`, rayon cible vers 1 000, minimum vers 256.
6. Retrait des kits et du plan de ServerStorage une fois tout posé.

## Pourquoi ça marche
- **Cubes repères** : trois petits cubes par fichier donnent l'échelle et l'orientation choisies par l'import. Le résultat n'en dépend pas.
- **Repères** : Blender (x, y, z) devient Roblox (x, z, −y). La façade −Y regarde vers +Z.
- **Variante de matière** : elle ne s'applique que si la pièce porte sa matière de base ; l'export s'en charge.
- **Image ou Decal** : l'envoi rend souvent le numéro d'un Decal. `InsertService:LoadAsset(n)` contient l'image réelle.
- **Pauses** : l'assembleur rend la main tous les 400 objets pour ne pas figer Studio.
- Scripts livrés **désactivés** ; on les active après la pose.

## À contrôler dans le vrai Studio
Taille des carreaux de texture, variante sur le verre, lumière intérieure, collisions des escaliers, fluidité sur un téléphone. Un vitrail ne projette pas de taches colorées au sol dans Roblox : les imiter avec des lumières colorées.
