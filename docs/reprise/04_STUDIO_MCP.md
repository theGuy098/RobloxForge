# Studio, computer use et MCP

## 1. Computer use
Le créateur l'active une fois : application Claude > **Settings > Capabilities > Enable computer use** (ou Settings > System, sous « This computer »). Il faut l'application Windows à jour et un forfait payant. Charge d'abord la compétence `computer-use`.
- À la première action, une carte demande l'accès à Roblox Studio : il choisit « Allow for this session ».
- Navigateurs : regarder seulement. Terminaux : clic seulement, pas de frappe. Passe par le shell ou les outils du navigateur.
- Pas de clic pendant qu'il se sert de la souris. Dis-lui quand tu prends la main et quand tu as fini.

## 2. Ouvrir la bonne place
1. Lance Studio. Si l'écran de connexion apparaît, **arrête-toi** : il se connecte lui-même.
2. Ouvre Orrevane depuis la liste, ou par la commande qu'utilisait l'ancienne session (cherche l'exécutable avec le diagnostic) :
   `RobloxStudioBeta.exe -task EditPlace -placeId 137621574860810 -universeId 10783870364`
3. Vérifie le nom **Orrevane** en haut de la fenêtre. Si le compte ne voit pas la place, ce n'est pas le bon compte : le propriétaire est l'utilisateur 3490173567. Demande-lui, ne crée pas de copie.
4. PC lent : le premier chargement peut durer plusieurs minutes. Baisse la qualité dans File > Studio Settings > Rendering avant de naviguer.

## 3. Copie de sécurité, avant tout changement
File > **Download a Copy** (ou Save to File As), vers `<projet>\place\Orrevane_<date>.rbxl`. Ce dossier est ignoré par git. Les intitulés peuvent changer d'une version à l'autre : lis l'écran.

## 4. Activer le MCP officiel
1. Dans Studio : **Assistant** > **…** > **Manage MCP Servers** > allume **Enable Studio as MCP server**.
2. Relie Claude Code par **une seule** de ces voies, dans cet ordre :
   - **Quick connect**, dans le même panneau : allume **Claude Code** ;
   - sinon `scripts\5_relier_mcp.ps1`, qui écrit la configuration (`cmd.exe /c %LOCALAPPDATA%\Roblox\mcp.bat`) ;
   - sinon le plugin officiel de Roblox : `/plugin`, chercher « Roblox Studio ».
   Deux voies à la fois donneraient deux serveurs identiques.
3. Garde Studio ouvert, puis fais le redémarrage unique (étape 7 du prompt). Un voyant vert dans le panneau confirme la liaison.

### Permissions pour envoyer des modèles
Bouton **MCP** en bas à droite de Studio > **MCP Permissions** (ou Assistant > … > Settings). Niveau **Balanced**, plus `asset:read` et `asset:write`. Approuve le dossier `<projet>\art\export\envoi`, celui d'où partent les lots.
- N'allume pas **Full access**, ni « Money & monetization », « Security & credentials », « Player consequences ». La publication passe par le menu File.
- Montre l'écran final au créateur : un asset envoyé reste sur son compte, l'API ne sait pas l'effacer.
- Ne déplace pas un fichier dans un dossier approuvé pour contourner un refus, sauf une copie de fichier du projet prévue par les outils du projet (`envoyer_code.py`, `lots_village.py`).

## 5. Contrôle sans rien modifier
1. `list_roblox_studios` : note le `studio_id`. Il change à chaque ouverture, relis-le à chaque séance.
2. `execute_luau` en mode Edit :
```lua
local out = { game.Name, game.PlaceId }
local carte = workspace:FindFirstChild("Carte")
if carte then for _, d in carte:GetChildren() do table.insert(out, d.Name .. "=" .. #d:GetDescendants()) end end
for _, d in game.ServerStorage:GetChildren() do table.insert(out, "SS." .. d.Name) end
local n, o = 0, 0
for _, racine in { game.ReplicatedStorage, game.ServerScriptService, game.StarterPlayer } do
	for _, s in racine:GetDescendants() do if s:IsA("LuaSourceContainer") then n += 1; o += #s.Source end end
end
table.insert(out, `scripts={n} octets={o}`)
return table.concat(out, "\n")
```
3. Compare avec `01_CONTEXTE.md`. Un écart ne se corrige pas d'office : signale-le.
4. `screen_capture` : une vue du Val d'Aube, vers (-250, 7150).

## 6. Pannes
| Symptôme | Que faire |
|---|---|
| Aucun outil `Roblox_Studio` | Studio ouvert ? Interrupteur allumé ? Session ouverte **après** la configuration ? Essaie `/mcp`, puis Reconnect. |
| Serveur en échec | Vérifie que `%LOCALAPPDATA%\Roblox\mcp.bat` existe. Mets Studio à jour, relance Studio puis Claude. |
| Liaison coupée après un redémarrage du PC | C'est arrivé à l'ancienne session, qui a perdu une nuit. Le créateur doit taper `/mcp` et reconnecter. |
| `Scope … has not been granted` | MCP Permissions, §4. |
| Fichier refusé à l'envoi | Le dossier n'est pas approuvé. |
| Fenêtre « Faibles ressources du système » | Ferme les autres programmes. N'insiste pas avec Play, Studio se fige. |

**Sans MCP, on peut quand même travailler** (méthode du 28 décembre) : barre de commande de Studio par computer use ; fichiers `.rbxm` par `StudioService:PromptImportFileAsync`, puis `SerializationService:DeserializeInstancesAsync` ; publication par File > Publish. C'est lent : à garder en secours.
