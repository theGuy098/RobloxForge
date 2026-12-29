#!/usr/bin/env bash
# Outils d'une session du nuage, en une minute environ : rojo, selene, stylua, lune, luau-lsp, Blender (module bpy).
# Usage : bash tools/nuage/installer.sh
# roblox.yml : `selene generate-roblox-std` demande un site bloqué ici ; ce dictionnaire court suffit pour les variables
# inutilisées ou masquées. Le contrôle complet reste celui de GitHub.
set -u
cd "$(dirname "$0")/../.." || exit 2
T="$(mktemp -d)"
prendre() { # nom du programme, adresse
	command -v "$1" >/dev/null && return
	mkdir -p "$T/$1" && curl -sSfL --max-time 100 -o "$T/$1.zip" "https://github.com/$2" && unzip -qo "$T/$1.zip" -d "$T/$1" &&
		install -m755 "$(find "$T/$1" -type f -name "$1" | head -1)" /usr/local/bin/ || echo "manque : $1"
}
prendre rojo rojo-rbx/rojo/releases/download/v7.7.1/rojo-7.7.1-linux-x86_64.zip &
prendre selene Kampfkarren/selene/releases/download/0.33.0/selene-0.33.0-linux.zip &
prendre stylua JohnnyMorganz/StyLua/releases/download/v2.6.0/stylua-linux-x86_64.zip &
prendre lune lune-org/lune/releases/download/v0.11.2/lune-0.11.2-linux-x86_64.zip &
prendre luau-lsp JohnnyMorganz/luau-lsp/releases/download/1.70.1/luau-lsp-linux-x86_64.zip &
mkdir -p tools/luau
[ -f tools/luau/globalTypes.d.luau ] || curl -sSfL --max-time 60 -o tools/luau/globalTypes.d.luau \
	https://raw.githubusercontent.com/JohnnyMorganz/luau-lsp/main/scripts/globalTypes.d.luau &
python3 -c "import bpy, scipy, trimesh, PIL, matplotlib" 2>/dev/null || python3 -m pip install -q bpy==5.3.1 numpy scipy trimesh pillow matplotlib 2>&1 | grep -v WARNING &
wait
install -m755 tools/nuage/blender /usr/local/bin/blender
[ -f roblox.yml ] || python3 - <<'P'
libres = """game workspace script Enum Instance Vector3 Vector2 CFrame Color3 UDim UDim2 Rect Ray Region3 Region3int16
Vector3int16 Vector2int16 TweenInfo NumberRange NumberSequence NumberSequenceKeypoint ColorSequence ColorSequenceKeypoint
BrickColor Random RaycastParams OverlapParams PhysicalProperties PathWaypoint DateTime Font task shared plugin settings
UserSettings SharedTable Axes Faces CatalogSearchParams FloatCurveKey RotationCurveKey Content""".split()
lignes = ["---", "base: luau", "name: roblox", "globals:"]
for nom in libres:
    lignes += [f"  {nom}:", "    any: true"]
for nom in "wait spawn delay warn elapsedTime time tick typeof version".split():
    lignes += [f"  {nom}:", "    args:", "      - required: false", "        type: '...'"]
lignes += ["  require:", "    args:", "      - type: any"]
lignes += ["  debug.profilebegin:", "    args:", "      - type: string", "  debug.profileend:", "    args: []"]
open("roblox.yml", "w").write("\n".join(lignes) + "\n")
P
rm -rf "$T"
for o in rojo selene stylua lune luau-lsp blender; do command -v "$o" >/dev/null && echo "prêt : $o" || echo "manque : $o"; done
