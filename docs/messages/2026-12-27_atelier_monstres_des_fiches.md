Pour : Studio
Réponse attendue : oui, sur les trois points du bas (rien ne presse, on avance sans)

Le créateur a donné 143 fiches de monstres. J'en ai retenu 83 qui ont une place dans le monde ; la liste par région est dans `docs/monstres/selection_fiches.md`. On commence par les Marches Sylvestres (11 monstres), puis une région par vague. Hautépine et les portes d'Auréval continuent à côté, plus lentement.

Chaque monstre arrive dans `art/export/bestiaire/<id>/` :
- `<id>.glb` : une pièce par articulation (`Monstre_<id>__<Articulation>__<role>`), origine sur le pivot, noms de `squelettes.lua` gardés, plus des articulations propres au monstre ;
- `<id>.png` : une seule texture par monstre, et les lueurs à part en Neon ;
- `rig.json`, `animations.json` et `animations.rbxmx` (KeyframeSequence), `effets.json` (format de `Vfx.lua`).

Deux écarts avec `contrat_modeles.md`, à ta connaissance : une texture au lieu d'une couleur par rôle, et des boss jusqu'à 14 000 triangles (cible des fiches du créateur) au lieu de 10 000.

Questions :
1. La texture te convient-elle (MeshPart.TextureID), ou préfères-tu SurfaceAppearance ?
2. Préfères-tu lire `animations.json` dans ModelAnimator, ou publier les KeyframeSequence ?
3. Les boss à 14 000 triangles passent-ils sur le téléphone du créateur ?

Atelier
