"""Écrit textures_batiments.rbxmx : installateur des MaterialVariant, liste des matières et identifiants d'images.

python3 tools/batiments/gen_outils_textures.py <asset_ids.json> <sortie.rbxmx>
"""
import json
import pathlib
import sys
from xml.sax.saxutils import escape

RACINE = pathlib.Path(__file__).resolve().parents[2]
sys.path.insert(0, str(RACINE / "art/blender/batiments"))
from textures import TEXTURES  # noqa: E402
import archives_textures  # noqa: E402,F401  (ajoute les matières des Archives Ensablées)
import temple_colosse_textures  # noqa: E402,F401  (ajoute les matières du Temple-Colosse)

f = pathlib.Path(sys.argv[1])
ids = json.loads(f.read_text(encoding="utf-8")) if f.exists() else {}
sources = {
    "Installer": (RACINE / "tools/studio/installer_textures.luau").read_text(encoding="utf-8"),
    "Matieres": "return {\n" + "".join(f'\t{n} = {{ "{m}", {s} }},\n' for n, (m, s, _) in sorted(TEXTURES.items())) + "}\n",
    "Identifiants": "return {\n" + "".join(f'\t{n} = "{i}",\n' for n, i in sorted(ids.items())) + "}\n",
}
corps = "".join(f'<Item class="ModuleScript" referent="T{i}"><Properties><string name="Name">{n}</string>'
                f'<ProtectedString name="Source">{escape(s)}</ProtectedString></Properties></Item>'
                for i, (n, s) in enumerate(sources.items()))
pathlib.Path(sys.argv[2]).write_text(
    '<roblox version="4"><Item class="Folder" referent="T"><Properties><string name="Name">TexturesBatiments</string>'
    f"</Properties>{corps}</Item></roblox>\n", encoding="utf-8")
print(len(TEXTURES), "matières,", len(ids), "images identifiées sur", 4 * len(TEXTURES))
