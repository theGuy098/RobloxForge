# Branchement : gestes de métier du joueur (drapeau `animMetiers`)

Éteint : rien ne change. Testé hors Studio, **jamais vu dans le jeu**. Demande `gestesVie` ; les sons au choc demandent `sonsActions`.

## Lignes du pilote
- `ServerConfig.lua`, `features`, sous `gestesVie` : `animMetiers = false, -- boire, manger, mélanger, parler, chute : le corps le fait, le son tombe au choc`
- `tests/FeatureFlags.spec.lua` : `"animMetiers"` aux listes où figure `"gestesVie"` ; plus tard, profil `tranche`.
- `init.client.lua`, juste après le bloc `gestesVie` (obligatoire : sans lui, drapeau allumé, les sons de récolte sont doublés) :
```lua
	startOptional("animMetiers", "GestesMetiers", function()
		return require(script.controllers.GestesMetiers)
	end)
```

## État des lieux (planches récolte, maison, marque regardées ; forge et émotes : données lues seulement)
| Domaine | Avant | Maintenant |
|---|---|---|
| Miner, couper, faucher, cueillir, verger | bons gestes ; un seul son, à l'appui, avant le premier coup | un son à chaque coup, quand l'outil touche |
| Pêche : lancer, attendre, ferrer, tirer, prise | bons ; sons en avance sur le corps | son du lancer au coup de fouet, de la prise à l'arrachement ; **nouveau** : la ligne casse |
| Forge, cuisine, atelier, coffre, ramassage, feu, mort, retour | gestes dédiés déjà là | inchangés |
| Boire une potion, manger hors de table | **rien** (le soin arrivait sans geste ; manger faisait un bruit de gorgée) | `boire_potion`, `manger_pain`, `manger_plat`, bruit de bouche pour la nourriture |
| Fabriquer une potion | **rien** | `melanger` : trois secousses, puis la fiole à la lumière |
| Parler à un habitant | **rien** : corps immobile | `saluer_pnj`, `ecouter` (boucle), `repondre` à chaque réplique |
| Grosse chute | **rien** | `reception` (dès 14 studs environ), `relever_chute` (dès 30 : genou et main à terre) |
| S'asseoir, se relever, saluer à la demande | roue des émotes, geste propre | inchangé |
| Planche, lingot, tissu, cuir | **rien** | `raboter`, `couler`, `tisser`, `tanner`, son au choc |
| Nage, escalade, blessé | générique Roblox | voir `anim_deplacement.md` |

## Fichiers
- Poses : `src/shared/data/gestes/Metiers.lua` ; objets (fiole, pain, bol, canne) dans `Objets.lua`.
- Choix : `src/shared/logic/GesteMetier.lua`. Lancement : `src/client/controllers/GestesMetiers.lua`.
- `SfxController.confier(filtre)` : le geste prend le son et le joue au choc ; corps occupé : le son part tout de suite.
- `RecolteController` : deux appels passent par `GestesMetiers.sonner` si le drapeau est allumé.

## Limites
- Le soin et l'objet fabriqué restent à l'instant du serveur ; la gorgée s'entend 0,46 s après.
- Marcher coupe le geste et son bruit s'il n'est pas encore tombé. En combat ou en marche : version courte, bras seuls, sans objet en main.
- La chute ne joue ni en courant ni en combat : le joueur n'est jamais retenu.
- Matières : reconnues dans le sac (une matière ouvragée de plus, une autre de moins, écus inchangés). Les sons sont empruntés à la forge, à la cuisine et à la récolte.
- La fiole, le pain, le rabot, le creuset, la navette et le racloir sont en pièces simples, sans modèle 3D (ajoutés aux exceptions de `ObjetsTenus.spec`).
- Les voisins voient ces gestes si `emotes` est allumé, comme ceux de `gestesVie`.

## Tests et planches
`lune run tools/lune/run_tests --seulement GestesMetiers` (5 s), `AnimVie` (articulations, sol, sauts, raccords : toutes les familles, 25 s).
Planche : `art/preview/animations/metiers.png`. À regarder dans Studio : goulot et bouche, hauteur du bol, sens vers l'habitant, seuils de chute.
