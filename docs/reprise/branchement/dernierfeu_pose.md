# Dernier-Feu : prête à poser en une séance

**Posé** : les 77 lots du plan (7 décalés de 8 studs au plus : les lieux 2 à 7 et l'abri 61), 4 petits feux (brasero du dépôt, rondins, lumière), 7 lanternes de la Ronde, 84 arbres et rochers sur 85, pierres de calage et marches, échelle de la Tour de Guet, terre tassée sur les rues et les cinq ronds, repères invisibles (services, portes, habitants, histoire). La Forge bâchée reste fermée. Pas de drapeau : rien ne change dans le jeu tant que la ville n'est pas posée. La forme du terrain ne bouge pas.

**Manque** : aucun modèle. Restent à envoyer les fichiers ci-dessous et les personnages 3D des habitants.

## Avant (créateur)
La pose repeint la matière du sol des rues (réversible). Si le terrain de Dernier-Feu n'est pas encore écrit dans la place, l'écrire d'abord (`docs/refonte/RELIEF_VILLES.md`, `Ecrivain.zone` sur x -10368 à -8960, z -9856 à -8448) : **lui demander son accord** et copier la place.

## Pose (PC, sous verrou ; `tools/studio/LISEZMOI_POSE.md`)
1. Envoyer les 8 `art/export/envoi/pose/dnf_{1..8}_maillages.glb` (0,2 à 2,3 Mo) ; noter un à la fois : `python tools/carte/lots_village.py noter dnf_1_maillages <numéro>`.
2. `python tools/carte/dnf_lots.py tous` écrit les 8 `.rbxm` ; les envoyer, les noter (`noter dnf_1 <numéro>`).
3. Fabrique, pour chaque numéro, jusqu'à « 0 restent » : `(NUMERO, { secondes = 100, bib = "ModelesDernierFeu" })`.
4. Lancer `docs/plans_villes/dernier_feu/poser.luau` ; relancer tant que la réponse commence par « à suivre ». Tout retirer : `VIDER = true` en tête (rues remises comme avant). Seul `Workspace.Carte.DernierFeu` est touché.
5. Verif sur `workspace.Carte.DernierFeu`, puis à pied.

## À regarder dans Studio
- Pierres de calage (24) sous les abris en pente : aspect, marches devant les entrées.
- Échelle de la Tour de Guet : monter jusqu'à la plate-forme.
- Palissade, épée, crâne, bouclier : collision de maillage (le calcul les prend pour des murs, pas Studio).
- Végétation sauvage déjà dans Studio : inconnue du calcul, la dégager si elle traverse les abris.
- Lumières le soir (ligne pilote ci-dessous).

## Lignes pour le pilote
`src/shared/data/NightLightsData.lua`, fin de `ROOTS` : `{ path = { "Carte", "DernierFeu" }, map = true },`

`src/server/histoire/Chapitre8.lua`, `Chapitre8.points`, une fois la ville posée : `table_des_cassures` de `-9632, -9148` à `-9634, -9150` (le point touche un banc du Foyer). Veuve Tarn (-9650, -9160) : bonne ; le plan la mettait devant sa tente (-9659, -9177), au choix.

`ServicesVilleData.dernier_feu` : rien à changer.

## Refaire et contrôler
`python3 tools/carte/dernierfeu_ville.py` (environ 40 s) : **0 faute, 0 avis**. Contrôlés : rien dans l'eau ni la lave ; murs qui ne se traversent pas ; entrées dégagées et atteintes à pied ; 62 places debout des modèles sur 62 ; rues à 0,18 stud par stud au plus ; chemin à pied depuis l'arrivée jusqu'à chaque entrée, feu, habitant, service et point ; 177 000 triangles vus au pire pour 500 000. Environ 410 maillages et 1 870 boîtes.

Fichiers : `tools/carte/dernierfeu_ville.py`, `dnf_poser.gabarit.luau`, `dnf_lots.py` ; `docs/plans_villes/dernier_feu/{pose.json,poser.luau}` ; `art/preview/carte/dernier_feu_plan.png` ; `art/export/envoi/pose/dnf_*` ; cette note.

**Non prouvé** : rien vu dans Studio, sol et collisions calculés, `poser.luau` n'a jamais tourné.
