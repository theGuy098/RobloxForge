# Gestes d'attaque des monstres et des boss (agent `anim_attaques`)

**Drapeau `animAttaques`**, éteint = comme avant. Il n'agit que si `animMonstres` est allumé aussi. Ne touche ni aux dégâts, ni aux zones, ni aux instants du serveur.

**Avant** : charges et cônes gardaient les vieilles poses, et le cône se voyait environ 0,3 s après avoir blessé.
**Maintenant** : chaque attaque a son geste (élan tenu, détente, impact à l'instant du serveur, retour au repos) : ruée, bond, roulade, plongeon, balayage, coup de tête, coup de queue, morsure tenue, coup au sol, piétinement, souffle, tir, rayon, cri, invocation, tournoiement, estocade, piqûre.
Poses propres au Dormeur, au Vieux Crabe-Roi et au Meunier Fendu. Les dix autres boss de `BossPhaseData` et les douze de `data/boss` (joués par `BossMondeCombat`) prennent un geste commun par compétence.

## Lignes à ajouter (pilote)
- `ServerConfig.lua`, `features` : `animAttaques = false, -- un geste par attaque de monstre et de boss (avec animMonstres)` ; profil `tranche` : `"animAttaques",`.
- `tests/FeatureFlags.spec.lua` : déclarer le drapeau aux deux endroits, comme `animMonstres`.
- Rien dans les `init`, ni remote, ni texte. Les gestes de boss écoutent `BossTelegraph`, donc il leur faut `bossTelegraph` (boss ; plus `bossPhasesNouveaux` pour les douze de `data/boss`) ou `dungeons` (Dormeur).

## Fichiers (à commiter ensemble : `MonsterVisuals` et `Poses` exigent les neufs)
Neufs : `src/shared/logic/monstres/poses/Attaque.lua` (moteur), `src/shared/logic/monstres/poses/attaques/*.lua` (poses clés, à retoucher ici), `src/shared/data/monstres/gestes_attaques.lua` (quelle attaque, quel geste), `src/client/controllers/monstres/AnnoncesBoss.lua`, `tests/GestesAttaques.spec.lua`, `docs/animations/apercus/attaques_*.png`.
Modifiés : `src/shared/logic/monstres/Poses.lua`, `src/shared/logic/monstres/poses/Secondaires.lua`, `src/client/controllers/monstres/Lecteur.lua`, `src/client/controllers/MonsterVisuals.lua`, `tools/monstres/planches_anim.py`, `tools/monstres/lua/planches_anim.luau`.

## Tests
`lune run tools/lune/run_tests GestesAttaques`, puis `Poses`, `Monster`, `Monstres`.
Vérifié : drapeau éteint inchangé, impact, départ et retour au repos, valeurs finies, sol et sauts sur les squelettes à pattes des fiches, un geste pour chaque charge et cône du catalogue, chaque compétence de boss et les 36 attaques personnalisées.
Refaire une planche : `bash tools/verrou_blender.sh blender -b -P tools/monstres/planches_anim.py -- loup_gris <dossier> --apres --anims g:cri,g:bond`.

## À regarder dans Studio (rien n'y a été essayé)
1. Val d'Aube : la zone blesse quand le geste frappe.
2. Hérisson et gelée en roulade : ils roulent en l'air, un peu au-dessus du sol.
3. Le Dormeur et le Crabe-Roi : un geste par vague annoncée.
4. Sur téléphone : coût non mesuré.

## Limites
- Les 36 attaques personnalisées ont leur geste, mais le serveur ne les lance pas encore.
- Un boss qui blesse au contact joue cette attaque avant le geste de sa zone annoncée.
- Deux boss de même espèce proches l'un de l'autre feraient le même geste.
- Une ou deux images peuvent mordre le sol : genou de la rainette au départ du bond (20 % de sa hauteur), autres bêtes du Val jusqu'à 13 %, pattes arrière de l'ours assis (25 %, pattes fixes), crocodile (21 %).
- Insectes et araignées : calculés et testés, aucune planche (pas de fiche exportée). Autres régions : un échantillon regardé (serpent, fantôme, gardien).
