# Branchement : étage de guilde (PD §17.3, réponses 82 et 83)

Drapeau `etageGuilde` (éteint). Il demande `guildeJoueurs` : sans lui, le service ne démarre pas. Pas de maison
individuelle. Fichiers neufs : `data/EtageData`, `logic/Etage`, `data/remotes/Etage`, `data/textes/Etage`,
`services/EtageService`, `services/EtagePiece`, `client/ui/pages/EtagePage`, `tests/Etage.spec`.

## Lignes à ajouter
- `ServerConfig.features` : `etageGuilde = false,` (pour essayer : dans un profil, avec `guildeJoueurs`).
- `RemoteDefinitionsExtra` : `require("./remotes/Etage") :: any,` (`EtageAvis` y est déjà déclaré).
- `StringsExtra.packs` : `Etage = optional("Etage", "etageGuilde"),`
- `init.server.lua`, après `guildeJoueurs` : `startFeature("etageGuilde", "EtageService", function() return require(script.services.EtageService) end)`
- `Hud.lua`, table `PLACE_PAGES` : `{ name = "EtagePage", flag = "etageGuilde", load = function() return require(script.Parent.pages.EtagePage) end },`
  Pas d'entrée de menu : la page s'ouvre à l'ascenseur.
- `logic/Pvp.zoneAt`, au début : `if x > 50000 then return "sure" end` (sinon on peut s'attaquer dans l'étage).

## Où et comment c'est gardé
Dans le document de la guilde `g/<id>`, champ `etage = { plan, box }` : rien dans les profils, aucune migration. Les
écritures de `GuildeJoueursService` gardent ce champ (essai). Chaque pose ou retrait est un seul `UpdateAsync` qui
juge rang, place, carton et argent sur le document frais.

**Qui paie : le coffre de la guilde.** Écus et matériaux partent et le meuble apparaît dans la même écriture. Faire
payer le joueur demandait deux écritures et un journal de reprise. Les joueurs remplissent le coffre à la Tour.

## Choix faits, à valider
- Étage gratuit (le plan le cite parmi les dépenses sans donner de prix). 28 × 28 cases, 40 meubles, 16 proposés.
- Chef et officier : poser, retirer, acheter, inviter. Membre : poser du carton. Recrue : visiter.
- Retirer range au carton de la guilde. Le carton sert avant tout achat.
- Invités : présents sur le serveur ; invitation perdue si l'invitant perd son droit.
- Ascenseur à (-3800, 51.3, -5368), au sud de la Tour qui n'est pas posée : point inventé.
- Entrée refusée : arme sortie, coup reçu depuis 10 s, combat entre joueurs, prison.
- Exclu ou guilde dissoute : raccompagné en 10 s au plus (relecture du document).

## Repères de l'étage
| Repère | État |
|---|---|
| Atelier (étiquette `Forge`) | la forge doit marcher telle quelle |
| Grande table (`TableRepas`) | le repas doit marcher si `cuisine` est allumé |
| Tableau des projets (`TableauDesProjets`) | invite vers la page des projets (`projets_guilde.md`) |
| Porte du boss (`PorteBossGuilde`) | invite vers la page des projets (`projets_guilde.md`) |
Les deux premiers : lu dans le code, jamais essayé en jeu. Le coffre partagé reste à Auréval, il n'est pas à l'étage.

## Limites connues
- Dernier départ : meubles posés ou au carton = refus (`etage_non_vide`, drapeau `etageGuilde`). Pour dissoudre :
  ranger au carton, « Rendre au coffre » (`EtageRendre`, rend exactement le coût, chef ou officier), vider le coffre.
- Une guilde très active partage une seule clé de magasin : les écritures peuvent attendre.

## Modèles à importer (à envoyer)
`art/export/carte/<dossier>/<nom>.glb` (noms dans `EtageData`), à ranger en Model dans
`ReplicatedStorage.CarteVisuals.<dossier>.<nom>`. Absent : une boîte prend sa place.

## Tests
`lune run tools/lune/run_tests --seulement Etage` (9 verts). Après la ligne des remotes : `WiringStatic`,
`RemotesCroises`, `RemotesAudit`, puis `FeatureFlags PagesStrings TextesEnDur`.

## Studio, jamais vu
Ascenseur (hauteur), arrivée, lumière, taille et sens des modèles, plan à 640x360, deux joueurs, deux serveurs avec
le vrai magasin, forge et repas à l'étage.
