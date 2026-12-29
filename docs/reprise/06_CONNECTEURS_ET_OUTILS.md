# Connecteurs, plugins, compétences

| Élément | Verdict | Détail |
|---|---|---|
| **MCP Roblox Studio** (officiel, intégré à Studio) | **indispensable** | `04_STUDIO_MCP.md` |
| **Computer use** | **indispensable au démarrage** | ouvrir Studio, activer le MCP, publier |
| Plugin officiel « Roblox Studio » (`/plugin`) | à la place de Quick connect | même serveur : pas les deux |
| Compétences du kit : `studio-connexion`, `studio-pose`, `studio-code-et-publication`, `atelier-echanges` | installées par `4_ranger_kit.ps1` | dans `%USERPROFILE%\.claude\skills` |
| Compétences du dépôt : `monstres-blender`, `batiments-modeles-3d`, `roblox-art-pipeline` | déjà dans `.claude/skills` | surtout pour Atelier ; leur niveau d'exigence dépasse le tien (`10_SEUIL_DE_QUALITE.md`) |
| Compétences de Roblox, par l'outil `skill` du MCP | à lire au besoin | `rbx-open-cloud-usage`, `rbx-permissions`, `rbx-import-asset`, `rbx-perf-profiling` |
| GitHub | pas de connecteur nécessaire | git suffit |
| Claude in Chrome | facultatif | Creator Hub, si une page est nécessaire |
| Higgsfield (déjà relié à ce compte) | **ne pas utiliser ici** | génération payante, et la 3D vient d'Atelier |
| MCP Roblox tiers (`robloxstudio-mcp`, etc.) | **ne pas installer** | code externe non vérifié, l'officiel suffit |
| `tools/agent_pc.py` | **ne pas utiliser** | ancien pilote du PC par un modèle tiers et une clé |
| Rojo connecté à Studio | **non** | remettrait l'ancien code ; le code part par `envoyer_code.py` |
