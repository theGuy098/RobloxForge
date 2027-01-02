# Branchement : expérience des métiers (drapeau `experienceMetiers`, éteint)

Éteint : rien ne change. Allumé : forge, vente aux Halles, lieu découvert et malade aidé donnent de l'expérience de
personnage, avec un petit mot à l'écran (`NpcNotice`, déjà là). NON VÉRIFIÉ EN STUDIO.

## Lignes du pilote

`ServerConfig.features` :

```lua
		experienceMetiers = false, -- forge, commerce, exploration et soins donnent de l'expérience (plafonnée)
```

`GameEvents.lua`, dans `GameEvents.emit`, à côté de l'appel à `FactionsVillesService.receive` :

```lua
	local metiers = serviceNamed("ExperienceMetiersService", "receive", "experienceMetiers")
	if metiers ~= nil then
		local ok, err = pcall(metiers.receive, player, eventName, payload)
		if not ok then
			warn("[GameEvents] expérience des métiers : " .. tostring(err))
		end
	end
```

Rien dans `init.server.lua`, `params.json`, les remotes ni `Strings` (les mots sont dans `data/ExperienceMetiersData`).
Le petit mot s'affiche si `DialoguePanel` est monté (il l'est avec les dialogues).

## Chiffres (`data/ExperienceMetiersData`)

Un geste vaut des minutes de chasse au niveau du joueur (plan 11.2).

| Source | Fait du serveur | Minutes | Par jour | Total | Frein |
|---|---|---|---|---|---|
| forge | `weaponForged` | 2,4 | 6 | 14 min | matériaux consommés |
| commerce | `tradeSold` (Halles) | 2,45 | 6 | 15 min | voir plus bas |
| exploration | `placeDiscovered` | 11,8 | 2 | 24 min | chaque lieu une seule fois (65) |
| soins | `patientHelped` (hospice) | 1,5 | 6 | 9 min | 15 s entre deux |

Total : environ 62 minutes de chasse par jour au maximum, pour environ 1 h de gestes. Jamais plus rentable que la
chasse sur une journée. Simulation : `lune run simulations/experience_metiers`.

## Contre les boucles

- Acheter puis revendre : un objet acheté dans la journée ne paie pas à la revente ; acheter ne paie rien.
- Deux comptes : un acheteur compte une fois par jour, et vendre à quelqu'un à qui on a acheté ne compte pas.
  Au mieux, une vente payée par jour pour une paire de comptes (les taxes des Halles s'appliquent).
- Vente sous 50 écus, vente à soi-même : rien.
- Forger puis fondre : la fonte rend moins que la forge ne prend, et 6 forges payées par jour au plus.
- Lieu déjà trouvé : le serveur ne le signale jamais deux fois.
- Même malade : le plafond du jour et l'attente de 15 s.

Forge libre : payée seulement si au moins 4 matériaux sont dépensés (`forgeMinimale`). Les armures paient comme les
armes (fait `armorForged`, émis par `ForgeService` sous le drapeau). La forge par gestes a une recette fixe.

Limite connue : les boutiques louées, contrats entre joueurs et enchères ne paient pas (seulement les Halles).

## Sauvegarde des champs neufs

`shared/logic/ProfilFacultatif` donne forme, bornes et réparation de : `bossDeMonde`, `marcheInfos`, `chambre`,
`sideQuests` (quêtes de région), `courrier`, `fetes`, `decouvertes`, `chefsOeuvre`, `experienceMetiers`, `eveil`.
`DataSchema` accepte ce qui sort identique de la réparation ; `DataHealth` répare le reste sans toucher aux autres
champs. `item.chef` et `item.serie` sont réparés aussi. `hospice`, `mounts`, `maitriseArmes` (maniement),
`reserveGravure` et `felure` avaient déjà leur règle ; le voyage n'enregistre que `discovered`. Aucun drapeau n'est lu.

Un nouveau champ : ajouter sa règle dans `ProfilFacultatif` et son remplissage dans `tests/ProfilChampsNeufs`.

Taille mesurée (JSON) : profil très avancé avec 500 objets 140 Ko, avec 2000 objets 517 Ko (dont champs neufs
13 Ko). Champs neufs tous au plafond : moins de 300 Ko. Limite Roblox : 4 194 Ko ; le pire cas artificiel déjà testé
(anciens champs) reste à 2 755 Ko. Rien à alléger.

## Rythme de l'histoire (`lune run simulations/rythme_histoire`)

Heures « joueur normal / pressé » (dont attente) :

| Réglage | Aujourd'hui | + quêtes de région | + région et métiers en passant |
|---|---|---|---|
| actuel | 217 / 155 | 218 / 155 | 175 / 133 |
| genereux | 67 / 54 | 68 / 54 | 56 / 46 |

- Les quêtes de région ne raccourcissent presque rien (elles paient comme les petites quêtes d'aujourd'hui).
- Les métiers aident seulement s'ils sont faits en passant (hypothèse optimiste : moitié du plafond pour 2 h de jeu).
  Faits à la place de la chasse, ils ne changent pas la durée : ils rapportent autant, pas plus.
