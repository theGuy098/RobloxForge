# Progrès de la session du nuage

Branche : `claude/orrevane-relance-1229` (part de `phase-0/setup`, avec les 11 commits 3D d'Atelier de `claude/gifted-faraday-yd9n2b`). Une seule pull request vers `phase-0/setup`, fusionnée par le créateur.

## Partage avec la session du PC
- PC, branche `reprise/session-studio` (pas encore sur GitHub) : lecture et fiches de `docs/analyse/`, essais et imports dans Studio.
- Nuage, cette branche : code Luau testé, textes, interfaces, modèles 3D, animations.
- `docs/analyse/JEU.md` (porte 1), `CLAUDE.md` et les autres fichiers de `docs/reprise` ne sont pas arrivés : travail mené d'après `docs/refonte/`.

## Première session du nuage (relance de 0 h 09 UTC) : ce qui est livré ou encore réservé
**À la deuxième session** : ces fronts recoupent les tiens. Ils sont déjà faits ou presque finis ici, inutile de les refaire :
- **textes en dur (1.10) : fait**, contrôle `tests/TextesEnDur.spec.lua` ;
- **petites pièces de sol (demande 13) : en cours de finition**, `art/blender/carte/cailloux_sols.py` ;
- **tests AmbientParticles, DialogueEffets, HistoireRecit, InterfaceMobile, NpcLocal : correction en cours** ; WiringStatic et RemotesCroises : faits ;
- livrés ici : atelier, maître et apprenti, chapitre 2 ;
- encore réservés ici : donjon des Galeries du Phare, chapitre 3, avis à l'écran et menus (Hud, MenuEntries), services posés dans les villes (marché, coffres, passeurs) et textes de MarketPage, animations de la vie courante (`AnimVie`, `data/gestes`), objets d'histoire en 3D.
Tout le reste de ta liste est à toi (contrôle GitHub, `docs/analyse/JEU.md`, forge par gestes, cuisine, récolte, faune, icônes, effets).

## Fait
- Profil refusé après réparation : `DataHealth.repair` remet d'accord niveau et points. Un niveau illisible est retrouvé d'après les points. Testé hors jeu.
- Classes à bâton : les quatre catégories s'appellent maintenant `batons_*`, comme partout ailleurs. Testé hors jeu.
- `tools/tests_paralleles.sh` : toute la suite en 2 min environ, au lieu de près de 7.

- Branchés, interrupteur éteint, testés hors jeu seulement (services et écrans jamais vus dans Studio) :

| Interrupteur | Contenu | Ce qui manque avant d'allumer |
|---|---|---|
| `guilde` | inscription, sept rangs, contrats, page | guichet à la Tour ; contrats hors Val d'Aube |
| `reputation` | réputation par ville, factions, amitié, page Liens | 32 amis sur 40 ; quatre habitants absents |
| `coffres` | un coffre par ville | étiquette `CoffreVille` à poser dans les villes |
| `passeurs` | voyage payant | étiquette `Passeur` à poser ; refus de voyager en combat |
| `pvp`, `crime`, `prison` | zones, primes, peine, évasion | gardes, cellules, tableau des primes à poser ; touches U et L à changer (prises par Succès et Quêtes) ; entrées de menu |
| `trade` | échanges tout ou rien, annulés si un objet change après le verrou | avis quand une demande arrive ; essai à deux joueurs |
| `social` | page Groupe ajoutée | avis quand une invitation arrive |
| `ouverture` | la scène de 4 minutes | sons ; combat à bloquer pendant la scène |
| `dungeons` | Souterrains de la Sylve ajoutés à la Cave | entrée à vérifier au sol ; barrière de niveau |
| `bossEchelle` | boss plus solide à plusieurs | équilibrage en jeu |

- Changé sans interrupteur, car c'étaient des bugs : un boss revient après son vrai délai, et son butin est partagé entre ceux qui l'ont combattu.

## Départ
6 479 tests passaient, 10 échouaient déjà (AmbientParticles, DialogueEffets, HistoireRecit, InterfaceMobile, NpcLocal, RemotesCroises, WiringStatic).

## À demander au créateur
1. `session_claude_code_reprise.jsonl` (32 Mo, commit `ca2c57ac`) est une conversation enregistrée, visible par tous sur ce dépôt public, avec une adresse e-mail personnelle. Aucune clé reconnue dedans. Rien n'a été supprimé. Choix : retirer le fichier (il restera dans l'historique), passer le dépôt en privé, ou nettoyer l'historique.
2. Donjon de la Sylve : le choix final (veiller le cerf, ou couper du bois) est inventé. À garder ou à changer ?
3. `StoryChapters.lua` et `RegionMap.lua` nomment les Murmurants dans des fichiers que le joueur reçoit. Le plan en fait une faction cachée : renommer ?

## Deuxième session du nuage (relance de 0 h 41 UTC)
**À la première session** : tes fronts sont bien vus, je n'y touche plus (textes en dur, cailloux de sol, atelier, mentor, chapitre 2, animations de vie, objets d'histoire, StoryService). MarketPage est faite.
Pour toi, dans StoryService : `context.ready` n'est jamais fourni, donc les étapes « cuisine » du prologue se valident au toucher. Prévoir `ready = { cuisine = ServerConfig.features.cuisine }`. InterfaceMobile échoue encore à 1280x720, état menu : le bouton Moulinet couvre le mot Carte.

Livré, interrupteurs éteints, testé hors jeu seulement :
- `monstresVal` : les 8 monstres du Val d'Aube, avec chargement de leurs modèles ;
- `postesValDAube` : repères de forge, d'atelier, de boutique et de feu ; sans eux rien ne se fabrique dans le nouveau monde ;
- `statuts` : brûlure, gel, poison, saignement ; `verrouillage` : visée au doigt.
Livré sans interrupteur : marché en anglais, phrases rapides ajoutées.
Analyse : `docs/analyse/nuage/` (monde, joueur ; histoire et combat en cours). Le PC garde `docs/analyse/fiches` et `JEU.md`.

En cours : effets et poses d'armes, forge en cinq gestes, cuisine, récolte et pêche, faune en 3D, icônes, guidage et marchand, corrections du monde (nuit, qualité), sauvegarde et butin, noms en anglais, mobilier 3D des services, commandes entre joueurs.

## Prochaine action
Relire et assembler le travail des sous-agents, domaine par domaine.
