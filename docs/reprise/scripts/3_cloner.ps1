# Clone allege : tout sauf les modeles 3D. Ne touche jamais a un dossier existant.
param(
    [string]$Dossier = "$env:USERPROFILE\Documents\RobloxForge",
    [string]$Depot = 'https://github.com/theGuy098/RobloxForge.git'
)
$env:Path = "$env:Path;$env:USERPROFILE\.rokit\bin"
function Stop-Si($texte) { if ($LASTEXITCODE -ne 0) { "ECHEC : $texte"; exit 1 } }
if (Test-Path $Dossier) {
    if (Test-Path (Join-Path $Dossier '.git')) {
        "Le dossier existe deja : $Dossier"
        'Rien n''a ete modifie. Voir 03_INSTALLATION.md, paragraphe 2.'
        git -C $Dossier status --short --branch | Select-Object -First 40
        git -C $Dossier log -3 --oneline
        exit 0
    }
    if (Get-ChildItem $Dossier -Force | Select-Object -First 1) {
        "ARRET : $Dossier existe, n'est pas vide et n'est pas un depot git. Choisir un autre -Dossier."
        exit 1
    }
}
git clone --filter=blob:none --no-checkout --branch phase-0/setup $Depot $Dossier
Stop-Si 'clonage'
git -C $Dossier config core.longpaths true
git -C $Dossier config core.quotepath false
git -C $Dossier config core.autocrlf false
git -C $Dossier config user.name 'Claude'
git -C $Dossier config user.email 'noreply@anthropic.com'
git -C $Dossier sparse-checkout init --no-cone
Stop-Si 'preparation du clone allege'
$motifs = @(
    '/*',
    '!/art/', '!/assets_src/', '!/nouveaut*/', '!/docs/captures/', '!/docs/refonte/images/',
    '!/docs/refonte/INVENTAIRE_MODELES.json', '!/session_claude_code_reprise.jsonl',
    '/art/blender/**/*.py', '/art/export/*.json', '/art/export/carte/**/*.json',
    '/art/export/bestiaire/studio/', '/art/export/monstres_v2/*.json', '/nouveaut*/*.md'
)
[IO.File]::WriteAllText((Join-Path $Dossier '.git/info/sparse-checkout'), ($motifs -join "`n") + "`n")
git -C $Dossier checkout phase-0/setup
Stop-Si 'extraction des fichiers'
Push-Location $Dossier
if (Get-Command rokit -ErrorAction SilentlyContinue) {
    # Outils fixes par rokit.toml : rojo, wally, selene, stylua, lune, luau-lsp.
    rokit install --no-trust-check
    if ($LASTEXITCODE -ne 0) { 'A REPRENDRE : rokit install' }
    if (Get-Command wally -ErrorAction SilentlyContinue) {
        wally install
        if ($LASTEXITCODE -ne 0) { 'A REPRENDRE : wally install (utile au profil val_daube seulement)' }
    }
} else { 'Rokit absent : lancer 2_installer.ps1, puis "rokit install" dans le dossier du projet.' }
git status --short --branch
Pop-Location
"Projet pret : $Dossier"
