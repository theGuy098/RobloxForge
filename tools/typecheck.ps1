# Vérification de types stricte (luau-lsp). Télécharge les définitions Roblox si besoin.
# Usage : powershell -File tools/typecheck.ps1
$ErrorActionPreference = "Stop"
$defs = "tools/luau/globalTypes.d.luau"
if (-not (Test-Path $defs)) {
    New-Item -ItemType Directory -Force "tools/luau" | Out-Null
    Invoke-WebRequest "https://raw.githubusercontent.com/JohnnyMorganz/luau-lsp/main/scripts/globalTypes.d.luau" -OutFile $defs
}
rojo sourcemap default.project.json -o sourcemap.json
luau-lsp analyze --definitions=$defs --sourcemap=sourcemap.json --base-luaurc=.luaurc src
exit $LASTEXITCODE
