# Installation des outils (protocole section 14)

Date : 2026-12-09. Dépôt : `C:\Users\Utilisateur\Documents\RobloxForge`. Tout est gratuit, source officielle, somme SHA256 vérifiée quand elle est publiée.

| Outil | Version | Vérification | Statut |
|---|---|---|---|
| Git | 2.55.0 | `git --version` | installé (déjà présent) |
| Node.js | 24.22.1 | `node --version` | installé (déjà présent) |
| Python | 3.11.9 | `python --version` | installé (déjà présent) |
| numpy / matplotlib | 2.3.5 / 3.11.2 | `python -c "import numpy, matplotlib"` | installé |
| VS Code | 1.149.0 | `code --version` | installé (winget) |
| Luau LSP (extension) | 1.70.1 | `code --list-extensions --show-versions` | installé |
| StyLua (extension) | 1.7.2 | idem | installé (bonus) |
| Rokit | 1.2.0 | `rokit list` | installé (zip officiel, SHA256 vérifié) |
| Rojo | 7.7.1 | `rojo --version` ; `rojo serve` répond sur :34872 | installé |
| Wally | 0.3.2 | `wally --version` | installé |
| Selene | 0.33.0 | `selene --version` | installé |
| StyLua | 2.6.0 | `stylua --version` | installé |
| Lune | 0.11.2 | `lune --version` | installé |
| Roblox Studio | 1.6.3 (RobloxStudioBeta.exe présent) | fichier présent | installé (déjà présent) |
| Plugin Rojo | 7.7.1 | `%LOCALAPPDATA%\Roblox\Plugins\Rojo.rbxm` (SHA256 vérifié) | installé ; **connexion à tester dans Studio** |
| TestEZ | 0.4.1 | `DevPackages/TestEZ.lua` | installé (Wally) |
| ProfileStore | 1.0.3 (`lm-loleris/profilestore`, Apache-2.0) | `ServerPackages/ProfileStore.lua` | installé (Wally, dépendance serveur) |
| VFX Editor | 1.0.9 | `%LOCALAPPDATA%\Roblox\Plugins\VFXEditor.rbxm` | installé depuis la release GitHub (pas de somme publiée) |
| Blender | 5.3 | `C:\Program Files\Blender Foundation` | installé (winget) |
| Krita | présent | `C:\Program Files\Krita (x64)\bin\krita.exe` | installé (winget) |
| GitHub CLI | 2.106.1 | `gh --version` | installé ; **connexion en attente** |
| Effect Designer Suite | — | — | **en attente d'action humaine** (plugin DevForum/Creator Store, pas de dépôt automatisable trouvé) |
| Serveur MCP Studio | — | — | connecté (outils mcp__Roblox_Studio__ disponibles, 2026-12-13) |

## Écarté
Forge GUI, VFX Forge, Moon Animator 2, Glitchless, addons VFX payants : voir annexe C.2 du plan. Forge GUI consigné dans `questions_ouvertes.md`.

## Actions humaines restantes (liste unique)
1. `gh auth login` dans un vrai terminal (compte GitHub).
2. Ouvrir Roblox Studio, se connecter, vérifier que l'onglet Plugins affiche Rojo et VFX Editor, puis cliquer Connect sur `rojo serve`.
3. Installer Effect Designer Suite depuis le Creator Store (gratuit) ou indiquer le lien du dépôt à utiliser.
4. Serveur MCP Studio : mettre à jour Studio/le client Claude (le serveur annonce un protocole 2026-07-28 non géré), puis réactiver via Assistant > Manage MCP Servers.

## Note technique
Sous PowerShell 5.1, `Set-Content -Encoding utf8` et l'outil d'écriture ajoutent un BOM qui casse le parsing de `default.project.json`/`wally.toml` par Rojo/Wally : BOM retiré. Écrire ces fichiers sans BOM.

## Ajouts du 2026-12-09
| Outil | Version | Rôle |
|---|---|---|
| luau-lsp | 1.70.1 (rokit) | typage strict : `powershell -File tools/typecheck.ps1` (télécharge les définitions Roblox, ignorées par git) |
| Studio MCP officiel | non connecté | voir `docs/art_pipeline.md` §2 |
