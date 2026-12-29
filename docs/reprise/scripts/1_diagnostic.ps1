# Lecture seule : ne modifie rien sur le PC.
$ErrorActionPreference = 'SilentlyContinue'
function Ligne($nom, $valeur) { "{0,-26} {1}" -f $nom, $valeur }
"== PC =="
$os = Get-CimInstance Win32_OperatingSystem
$cs = Get-CimInstance Win32_ComputerSystem
Ligne 'Windows' ("{0} ({1})" -f $os.Caption, $os.Version)
Ligne 'Processeur' ((Get-CimInstance Win32_Processor | Select-Object -First 1).Name)
Ligne 'Memoire totale (Go)' ([math]::Round($cs.TotalPhysicalMemory / 1GB, 1))
Ligne 'Memoire libre (Go)' ([math]::Round($os.FreePhysicalMemory / 1MB, 1))
Ligne 'Carte graphique' ((Get-CimInstance Win32_VideoController | ForEach-Object { $_.Name }) -join ' ; ')
Get-PSDrive -PSProvider FileSystem | Where-Object { $_.Free } | ForEach-Object { Ligne ("Disque {0} libre (Go)" -f $_.Name) ([math]::Round($_.Free / 1GB, 1)) }
""
"== Outils =="
$env:Path = "$env:Path;$env:USERPROFILE\.rokit\bin"
foreach ($o in 'winget', 'git', 'python', 'py', 'rokit', 'lune', 'stylua', 'selene', 'wally', 'claude') {
    $c = Get-Command $o | Select-Object -First 1
    if ($c) { Ligne $o $c.Source } else { Ligne $o 'ABSENT' }
}
$numpy = & py -3.11 -c "import numpy; print(numpy.__version__)" 2>$null
if (-not $numpy) { $numpy = & python -c "import numpy; print(numpy.__version__)" 2>$null }
if (-not $numpy) { $numpy = 'ABSENT' }
Ligne 'numpy' $numpy
""
"== Roblox Studio =="
$studio = Get-ChildItem "$env:LOCALAPPDATA\Roblox\Versions", "${env:ProgramFiles(x86)}\Roblox\Versions", "$env:ProgramFiles\Roblox\Versions" -Recurse -Filter RobloxStudioBeta.exe | Sort-Object LastWriteTime -Descending | Select-Object -First 1
if ($studio) { Ligne 'Studio' $studio.FullName } else { Ligne 'Studio' 'ABSENT' }
Ligne 'Studio ouvert' ([bool](Get-Process RobloxStudioBeta))
$bat = "$env:LOCALAPPDATA\Roblox\mcp.bat"
if (Test-Path $bat) { Ligne 'mcp.bat' $bat } else { Ligne 'mcp.bat' 'ABSENT (lancer Studio une fois)' }
$conf = "$env:USERPROFILE\.claude.json"
$relie = (Test-Path $conf) -and (Select-String -Path $conf -Pattern 'Roblox_Studio' -Quiet)
Ligne 'MCP dans .claude.json' $relie
""
"== Dossiers du projet =="
$vus = @()
foreach ($base in "$env:USERPROFILE\Documents", [Environment]::GetFolderPath('MyDocuments'), $env:USERPROFILE, "$env:USERPROFILE\Desktop") {
    Get-ChildItem $base -Directory -Filter 'RobloxForge*' | ForEach-Object {
        if ($vus -notcontains $_.FullName) {
            $vus += $_.FullName
            Ligne 'Trouve' $_.FullName
            Ligne '  depot git' (Test-Path (Join-Path $_.FullName '.git'))
            Ligne '  etat local (.claude)' (Test-Path (Join-Path $_.FullName '.claude\branchement'))
        }
    }
}
if ($vus.Count -eq 0) { 'Aucun dossier RobloxForge.' }
