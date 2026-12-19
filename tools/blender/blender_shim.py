# Lanceur minimal : exécute un script avec le module bpy, comme `blender --background --python`.
# Les arguments après « -- » sont passés au script dans sys.argv (après un « -- » conservé).
import runpy
import sys

argv = sys.argv[1:]
script = None
extra = []
if "--" in argv:
    i = argv.index("--")
    extra = argv[i + 1:]
    argv = argv[:i]
if "--python" in argv:
    script = argv[argv.index("--python") + 1]
if script is None:
    sys.exit("blender_shim : --python requis")
sys.argv = [script, "--"] + extra
runpy.run_path(script, run_name="__main__")
