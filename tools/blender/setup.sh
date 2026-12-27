#!/bin/sh
# Installe Blender sous forme de module Python (bpy 5.3.1) dans ~/.cache/rf-blender, utilisable sans interface.
# Usage : sh tools/blender/setup.sh ; ensuite : tools/blender/blender --background --python script.py -- args
set -e
HOME_DIR="${RF_BLENDER_HOME:-$HOME/.cache/rf-blender}"
mkdir -p "$HOME_DIR"
if [ ! -x "$HOME_DIR/venv/bin/python" ]; then
	python3 -m venv "$HOME_DIR/venv"
fi
if ! "$HOME_DIR/venv/bin/python" -c "import bpy" 2>/dev/null; then
	"$HOME_DIR/venv/bin/pip" install -q "bpy==5.3.1"
fi
# Pillow : textures, planches et films du kit du bestiaire (art/blender/bestiaire/kit.py)
"$HOME_DIR/venv/bin/python" -c "import PIL" 2>/dev/null || "$HOME_DIR/venv/bin/pip" install -q pillow
"$HOME_DIR/venv/bin/python" -c "import bpy; print('bpy', bpy.app.version_string)"
