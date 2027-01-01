# Branchement : petits objets 3D reliés (agent `petits_objets`), drapeau `petitsObjets3d`

Éteint, ou modèle absent : formes d'aujourd'hui, sans avertissement.

## Lignes à ajouter (pilote)
- `ServerConfig.features` : `petitsObjets3d = false, -- petits objets modelés à la place des formes simples` ; le nom aux deux listes de `tests/FeatureFlags.spec.lua`.
- `init.server.lua`, après le bloc `peche` (avant les joueurs, pour le sac) :
```lua
startFeature("petitsObjets3d", "SacDosService", function()
	return require(script.services.SacDosService)
end)
```
- Rien dans `init.client.lua`, aucun remote, aucun texte.

## Ce qui est relié
| Objet | Modèle attendu | Il faut aussi |
|---|---|---|
| Hache, pioche, faucille, canne (`GatherBuilder.buildTool`) | `ReplicatedStorage.ObjetsTenus` | `recolte` ou `peche` |
| Gisements minerai, arbre, herbe (`GatherBuilder.build`) | `ServerStorage._MobilierPremium.gisement_{minerai,bois,herbe}_{a,b,c}` | service de récolte |
| Sac porté (`SacDosService`, effacé pendant `sac` / `carte_du_sac` par `HeldObjects`) | `ObjetsTenus.sac_dos` | rien |
| Héron posé (`FauneAmbianceController`) | `MonsterVisuals.faune_heron_debout` | `fauneAmbiance` |

Drapeau unique : il ne dépend pas de `objets3D` (contrairement à ce que proposait `petits_objets3d.md`).
Faune : plafonds inchangés ; drapeau allumé, seuls les animaux devant la caméra s'animent (une fuite se termine toujours).
Un gisement « arbre » devient le tas de bûches avec billot du modèle `gisement_bois` : à valider à l'œil.
`ServicesVilleData.croquevase` : hauteurs du passeur (18,9) et du poste (29,0) corrigées, hors drapeau.

## Studio
- Sac et héron : GLB encore **à envoyer** (`art/export/petits_objets/`, puis `installer_petits_objets.luau`).
- Outils : procédure de `objets3d.md`.
- Gisements : gabarits créés par `installer_premium_mobilier.luau` en mode `install`. Pour ne créer qu'eux, sans rien remplacer dans la place (non essayé) : `shared.MP_OPTS = { MODE = "install", ONLY = { gisement = true }, LIMIT = 0 }`.
- À regarder : outils dans le poing et à l'endroit, gisements posés au sol et bien colorés, sac au dos, héron au sol bec en avant.

## Tests
`lune run tools/lune/run_tests PetitsObjets3d` (7), `Recolte`, `FauneClient`, `FauneAmbiance`, `GesteVieClient`, `ServicesVille`, `ObjetsTenus`.
**Non testé** : rien n'a tourné dans Roblox (orientation, échelle, soudure du sac, pose du héron).
