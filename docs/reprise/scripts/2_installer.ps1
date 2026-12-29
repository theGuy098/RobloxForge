# Installe seulement ce qui manque. Relancable sans risque.
$ErrorActionPreference = 'Continue'
$echecs = @()
function Actualiser-Path {
    $m = [Environment]::GetEnvironmentVariable('Path', 'Machine')
    $u = [Environment]::GetEnvironmentVariable('Path', 'User')
    $env:Path = "$m;$u;$env:USERPROFILE\.rokit\bin"
}
function Par-Winget($id, $nom) {
    if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
        $script:echecs += "$nom (winget absent : installer depuis le site officiel)"
        return
    }
    "Installation : $nom"
    winget install --id $id --exact --source winget --accept-package-agreements --accept-source-agreements
    if ($LASTEXITCODE -ne 0) { $script:echecs += "$nom (code $LASTEXITCODE)" }
    Actualiser-Path
}
Actualiser-Path
if (Get-Command git -ErrorAction SilentlyContinue) { 'Git : deja la' } else { Par-Winget 'Git.Git' 'Git' }

# Le faux "python" du Microsoft Store ne repond pas a --version.
function Trouver-Python {
    if (Get-Command py -ErrorAction SilentlyContinue) {
        $v = & py -3.11 --version 2>$null
        if ($v -match '3\.11') { return @('py', '-3.11') }
    }
    if (-not (Get-Command python -ErrorAction SilentlyContinue)) { return $null }
    $v = & python --version 2>$null
    if ($v -match 'Python 3\.(1[1-9])') { return @('python') }
    return $null
}
$python = Trouver-Python
if ($python) { 'Python : deja la' } else { Par-Winget 'Python.Python.3.11' 'Python 3.11'; $python = Trouver-Python }
if ($python) {
    $exe = @($python)[0]
    $avant = @(@($python) | Select-Object -Skip 1)
    & $exe @avant -c 'import numpy' 2>$null
    if ($LASTEXITCODE -ne 0) {
        & $exe @avant -m pip install --user numpy
        if ($LASTEXITCODE -ne 0) { $echecs += 'numpy' }
    } else { 'numpy : deja la' }
} else { $echecs += 'Python introuvable apres installation' }

if (Get-Command rokit -ErrorAction SilentlyContinue) { 'Rokit : deja la' } else {
    'Installation : Rokit (script officiel rojo-rbx/rokit)'
    $f = Join-Path $env:TEMP 'installer_rokit.ps1'
    try {
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        Invoke-WebRequest 'https://raw.githubusercontent.com/rojo-rbx/rokit/main/scripts/install.ps1' -OutFile $f -UseBasicParsing -ErrorAction Stop
        powershell -NoProfile -ExecutionPolicy Bypass -File $f
    } catch { "Erreur : $_" }
    Actualiser-Path
    if (-not (Get-Command rokit -ErrorAction SilentlyContinue)) { $echecs += 'Rokit' }
}

$studio = Get-ChildItem "$env:LOCALAPPDATA\Roblox\Versions", "${env:ProgramFiles(x86)}\Roblox\Versions", "$env:ProgramFiles\Roblox\Versions" -Recurse -Filter RobloxStudioBeta.exe -ErrorAction SilentlyContinue | Select-Object -First 1
if ($studio) { 'Roblox Studio : deja la' } else { Par-Winget 'Roblox.RobloxStudio' 'Roblox Studio' }

''
if ($echecs.Count) { 'A REPRENDRE : ' + ($echecs -join ' ; '); exit 1 }
'Tout est installe. Relancer 1_diagnostic.ps1 pour verifier.'
