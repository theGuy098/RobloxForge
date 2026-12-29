# Secours si Quick connect ne propose pas Claude Code : relie le serveur MCP officiel de Studio.
param([string]$Dossier = "$env:USERPROFILE\Documents\RobloxForge")
$bat = "$env:LOCALAPPDATA\Roblox\mcp.bat"
if (-not (Test-Path $bat)) { "ARRET : $bat absent. Mettre Studio a jour et l'ouvrir une fois."; exit 1 }
$conf = "$env:USERPROFILE\.claude.json"
if ((Test-Path $conf) -and (Select-String -Path $conf -Pattern 'Roblox_Studio' -Quiet)) { 'Deja relie dans .claude.json. Rien a faire.'; exit 0 }
if (Get-Command claude -ErrorAction SilentlyContinue) {
    claude mcp add --transport stdio --scope user Roblox_Studio -- cmd.exe /c $bat
    if ($LASTEXITCODE -eq 0) { 'Relie pour tous les projets. Ouvrir une nouvelle session.'; exit 0 }
}
if (-not (Test-Path (Join-Path $Dossier '.git'))) { "ARRET : pas de depot dans $Dossier"; exit 1 }
$f = Join-Path $Dossier '.mcp.json'
if (Test-Path $f) { "$f existe deja : y ajouter Roblox_Studio a la main, sans effacer le reste."; exit 1 }
$objet = @{ mcpServers = @{ Roblox_Studio = @{ command = 'cmd.exe'; args = @('/c', $bat) } } }
[IO.File]::WriteAllText($f, ($objet | ConvertTo-Json -Depth 6))
$exclu = Join-Path $Dossier '.git/info/exclude'
if (-not ((Test-Path $exclu) -and (Select-String -Path $exclu -Pattern '^/\.mcp\.json$' -Quiet))) { [IO.File]::AppendAllText($exclu, "`n/.mcp.json`n") }
'Relie pour ce projet seulement. A la prochaine session, accepter le serveur Roblox_Studio.'
