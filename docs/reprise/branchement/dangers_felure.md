# Dangers des régions et Fêlure

Drapeaux (déjà dans ServerConfig, éteints) : `hazards`, `rifts`. Rien à y ajouter.

## Lignes à ajouter

1. `src/shared/data/StringsExtra.lua`, dans `packs` :
   `DangersFelure = require("./textes/DangersFelure"),`
2. `src/server/init.server.lua`, sous le bloc `startFeature("hazards", ...)` :
   ```lua
   startFeature("rifts", "RiftService", function()
   	return require(script.services.RiftService)
   end)
   ```
3. `src/client/init.client.lua`, sous le bloc `startOptional("hazards", ...)` :
   ```lua
   startOptional("rifts", "RiftController", function()
   	return require(script.controllers.RiftController)
   end)
   ```
4. `src/shared/logic/HudLayout.lua`, ajouter `"HazardVisible", "RiftVisible"` à la fin de `HudLayout.BANNER_ATTRIBUTES`
   (sinon le guide reste sous la phrase d'alerte).
5. Au choix du créateur : `"hazards"` et `"rifts"` dans le profil d'essai `tranche` de ServerConfig.

## Tests

`lune run tools/lune/run_tests DangersFelure` (aussi Hazard, Rift, Materials, Catalog, StringsExtra).
`tests/Materials.spec.lua` connaît la provenance `felure` de la matière `eclat_de_felure`.

## Limite d'éclats

4 par joueur et **par ouverture**, comptés dans la sauvegarde (`felure = { id, pris }`) : changer de serveur n'en redonne pas.
Compteur écrit juste avant le don, sans attente entre les deux (`Rift.harvest`). Champ facultatif, jamais refusé :
abîmé, `DataHealth` le retire, ou le compte comme plein si seul `pris` est illisible. Profil non chargé : pas de récolte.
Drapeau `rifts` éteint : rien n'est écrit.

## À regarder dans Studio (rien n'y a été essayé)

- Matières des sols : chemins (Cobblestone, Pavement, Brick ou tracé de `carte/Routes`), pontons (Wood, WoodPlanks),
  lave (CrackedLava). Feu : pièce avec un objet `Fire` ou l'attribut `Feu`.
- Jauge à gauche sous la minicarte, phrase en haut au centre, poussière des poches de fracture aux Confins.
- Fêlure : éclats posés au sol (il faut le continent et son terrain), invite « Ramasser », monstres retirés à la fin.

## Limites connues

- Les objets qui ralentissent les jauges (lanterne, masque, gourde...) ne sont pas lus : `itemsOf` n'est pas branché,
  la parade est aujourd'hui le lieu (chemin, hauteur, ponton, toit, ombre, feu, sortie de la poche).
- `HazardStaminaRegen` est posé sur le joueur mais aucun contrôleur ne le lit ; seule la vitesse change.
- L'éclat « chaud » (`RiftService.hasHotShard`) n'est pas encore lu par la forge.
