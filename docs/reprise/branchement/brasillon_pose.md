# Brasillon : prête à poser en une séance

**Posé** : 85 maisons, les 3 lieux (forge de Kolven, bains, halle aux enclumes), 28 modules de canaux de lave, 7 ponts, 9 murailles, décor et wagonnets, mobilier, 70 rochers, troncs et arbres brûlés autour, socles et marches, rues peintes en pavés, repères invisibles (services, portes, habitants, histoire). La forme du terrain ne bouge pas : la ville s'assied sur le relief actuel (les terrasses de `braise_plan.py` et la mare de lave ne sont pas faites). Pas de drapeau : rien ne change dans le jeu tant que la ville n'est pas posée.

**Écarts avec le plan**
- Les chutes de lave deviennent des canaux droits en pente (pas de terrasses).
- 2 canaux non posés, trop près de l'eau : brs_22 (13710, 8200), brs_23 (13718, 8178).
- Murailles brs_53 et brs_54 glissées de 61 et 38 studs, hors de l'eau et de la lave : regarder le raccord dans Studio.
- Seuils de pierre ajoutés aux bains, à la forge et à la maison du forgeron (vide entre l'entrée et le plancher).
- 3 meubles de rue omis faute de place.

**Manque** : pas de modèle de chute utilisable sans terrasses (`canal_chute` non utilisé), ni de mare de lave ; personnages 3D des habitants. La Porte de Braise n'est pas dans cette ville.

## Avant (créateur)
La pose repeint la matière du sol des rues (réversible). Si le terrain autour de Brasillon n'est pas encore écrit dans la place, l'écrire d'abord (`docs/refonte/RELIEF_VILLES.md`, x 12160 à 15232, z 6784 à 9984) : **lui demander son accord** et copier la place.

## Pose (PC, sous verrou ; `tools/studio/LISEZMOI_POSE.md`)
1. Envoyer les 6 `art/export/envoi/pose/brs_{1..6}_maillages.glb` (0,5 à 6,4 Mo) ; noter un à la fois : `python tools/carte/lots_village.py noter brs_1_maillages <numéro>`.
2. `python tools/carte/brs_lots.py tous` écrit les `.rbxm` ; les envoyer, les noter (`noter brs_1 <numéro>`).
3. Fabrique, pour chaque numéro, jusqu'à « 0 restent » : `(NUMERO, { secondes = 100, bib = "ModelesBrasillon" })`.
4. Lancer `docs/plans_villes/brasillon/poser.luau` ; relancer tant que la réponse commence par « à suivre ». Tout retirer : `VIDER = true` en tête (rues remises comme avant). Seul `Workspace.Carte.Brasillon` est touché.
5. Verif sur `workspace.Carte.Brasillon`, puis à pied.

## À regarder dans Studio
- Canaux en pente et ponts : raccords, passage sur les ponts. Rien n'est prévu ici pour que la lave des modèles blesse.
- Maison du forgeron : monter à l'étage (rampe étroite).
- Avis « À RELIRE » de `brs_lots.py` : des morceaux de pierre sans collision (maisons forgeron et tablée, forge, bains).
- Socles sous les bâtiments en pente, marches devant les entrées.
- Lumières le soir (ligne pilote ci-dessous).

## Lignes pour le pilote
`src/shared/data/NightLightsData.lua`, fin de `ROOTS` : `{ path = { "Carte", "Brasillon" }, map = true },`

`src/shared/data/ServicesVilleData.lua`, `brasillon`, une fois la ville posée :
- `coffre = { 13751, 607.7, 8425.1 },` (l'actuel tombe dans un mur de la halle)
- `passeur = { 13765, 610.7, 8271 },` (hauteur)
- `poste = { 13808.3, 609, 8270.3 },` (hauteur)

Points d'histoire et habitants, **rien à changer** : foyer_de_kolven (13720, 8330), brasillon_donneur (13700, 8340), habitant_Cendrier_Yuu (13734, 8345), marchand_Cyra (13727, 8392), passeur_Brasc (13770, 8286).

## Refaire et contrôler
`python3 tools/carte/brasillon_ville.py` (environ 3 min) : **0 faute, 0 avis**. Contrôlés : rien dans l'eau ni la lave naturelle ; murs qui ne se traversent pas ; portes dégagées et atteintes à pied ; chemin à pied entre les lieux ; 63 places debout des modèles sur 63 ; rues à 0,42 stud par stud au plus ; 361 000 triangles vus au pire pour 500 000. Environ 980 maillages et 1 460 boîtes.

Fichiers : `tools/carte/brasillon_ville.py`, `brs_poser.gabarit.luau`, `brs_lots.py` ; `docs/plans_villes/brasillon/{pose.json,poser.luau}` ; `art/preview/carte/brasillon_plan.png` ; `art/export/envoi/pose/brs_*` ; cette note.

**Non prouvé** : rien vu dans Studio, sol et collisions calculés, `poser.luau` n'a jamais tourné.
