# Copie le kit dans le projet et installe les competences. Garde une copie de ce qu'il remplace.
param([string]$Dossier = "$env:USERPROFILE\Documents\RobloxForge")
$ErrorActionPreference = 'Stop'
$kit = Split-Path -Parent $PSScriptRoot
if (-not (Test-Path (Join-Path $Dossier '.git'))) { "ARRET : pas de depot dans $Dossier"; exit 1 }
$date = Get-Date -Format 'yyyyMMdd_HHmmss'
$claude = Join-Path $Dossier '.claude'
$reprise = Join-Path $claude 'reprise'
New-Item -ItemType Directory -Force $reprise | Out-Null
Copy-Item (Join-Path $kit '*.md') $reprise -Force
$scripts = Join-Path $reprise 'scripts'
New-Item -ItemType Directory -Force $scripts | Out-Null
Copy-Item (Join-Path $kit 'scripts/*.ps1') $scripts -Force
Copy-Item (Join-Path $kit 'scripts/*.py') $scripts -Force
# Types de sous-agents : modele et effort regles d'avance.
$agents = Join-Path $claude 'agents'
New-Item -ItemType Directory -Force $agents | Out-Null
Copy-Item (Join-Path $kit 'agents/*.md') $agents -Force
# Registre d'analyse : range dans le depot, sans ecraser des lots deja lus.
$analyse = Join-Path $Dossier 'docs/analyse'
New-Item -ItemType Directory -Force (Join-Path $analyse 'fiches') | Out-Null
Get-ChildItem (Join-Path $kit 'analyse') -Filter '*.csv' | ForEach-Object {
    if (-not (Test-Path (Join-Path $analyse $_.Name))) { Copy-Item $_.FullName $analyse }
}
$progres = Join-Path $reprise 'PROGRES.md'
if (Test-Path $progres) { 'PROGRES.md existe : garde tel quel.' } else { Copy-Item (Join-Path $kit 'projet/PROGRES.md') $progres }
$memoire = Join-Path $claude 'CLAUDE.md'
if (Test-Path $memoire) { Copy-Item $memoire "$memoire.$date.ancien" }
Copy-Item (Join-Path $kit 'projet/CLAUDE.md') $memoire -Force
$cible = Join-Path $env:USERPROFILE '.claude/skills'
New-Item -ItemType Directory -Force $cible | Out-Null
Get-ChildItem (Join-Path $kit 'skills') -Directory | ForEach-Object {
    $d = Join-Path $cible $_.Name
    if (Test-Path $d) {
        $vieux = Join-Path $env:USERPROFILE ".claude/skills_anciens/$date"
        New-Item -ItemType Directory -Force $vieux | Out-Null
        Move-Item $d $vieux
    }
    Copy-Item $_.FullName $d -Recurse
    "Competence : $($_.Name)"
}
New-Item -ItemType Directory -Force (Join-Path $Dossier 'place') | Out-Null
'Etat git (seul docs/analyse doit apparaitre) :'
git -C $Dossier status --short
"Kit range dans $reprise"
