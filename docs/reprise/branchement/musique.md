# Branchement `musique`

**Drapeau** : `music` (déjà déclaré et déjà lu par `init.client.lua`). Éteint : rien ne change.
**`tranche`** : `music` **oui**, mais seulement une fois les lignes ci-dessous ajoutées (sans identifiant envoyé, rien ne change à l'oreille). `audioMix` **non** (sa courbe rend la musique environ quatre fois plus basse).

**Lignes à ajouter**
1. `src/client/controllers/SfxController.lua` (indispensable, sinon deux musiques à la fois), dans la boucle d'ambiance, remplacer `updateTrack(entry, if name == current then 1 else 0, musicVolume)` par :
```lua
			local dirigee = name == "exploration" and localPlayer:GetAttribute("MusiqueDirigee") == true
			updateTrack(entry, if name == current and not dirigee then 1 else 0, musicVolume)
```
2. `ServerConfig.lua`, profil `tranche` : ajouter `"music",`.

**Envois à faire par le PC** (`art/export/audio/musique_a_envoyer.txt`), puis dans `src/shared/data/AudioAssets.lua`, table `AudioAssets.ids` : `musique_jour`, `musique_combat`, `musique_nuit`, `musique_cave` = `"rbxassetid://<numéro>"`. Envoyer les quatre ensemble : dès le premier, la boucle d'exploration Roblox se tait et les morceaux manquants restent en silence.

**Ce qui joue** (avec `Workspace.Carte`)
| Moment | Fichier |
|---|---|
| Val d'Aube, Brèchemoulin, route, Auréval, Hautépine, le jour | `musique_jour` (continue sans coupure d'un lieu à l'autre) |
| Nuit dehors | `musique_nuit` |
| Monstre à moins de 40 studs, boss | `musique_combat` |
| La Cave | `musique_cave` |
| Écran d'accueil | inchangé (boucle Roblox de `SfxController`) |

La musique baisse à 30 % quand la fenêtre de dialogue est ouverte. Elle suit « VolumeMusique » et le volume général.

**Tests** : `lune run tools/lune/run_tests MusicDirector` (puis `AudioMix`, `DuckLogic`). Mesures : `art/export/audio/musique_mesures.json` (-22 dBFS efficace ; pic -7,7 à -11,8 ; raccord : saut inférieur à un pas ordinaire, donc pas de clic).

**Dans Studio** : marcher de la place à Brèchemoulin ; attendre la nuit ; approcher un loup puis fuir (retour après 8 s) ; parler à un habitant ; descendre dans la Cave ; couper la musique dans les réglages.

**Pas testé** : rien n'a été entendu (ni les morceaux, ni le raccord dans Roblox) ; aucun essai Studio ; `MusicController` et `MusicDuck` sans test (Roblox).
