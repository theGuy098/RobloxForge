"""Écrit outils_materiaux.rbxmx (scripts de rangement des modèles de matériaux pour Studio).

python3 tools/gen/gen_outils_materiaux.py <dossier des .json de produire.py> <sortie.rbxmx>
"""
import glob
import json
import pathlib
import sys
from xml.sax.saxutils import escape

RACINE = pathlib.Path(__file__).resolve().parents[2]
CODE = {"mat": "m", "satin": "s", "brillant": "b", "metal": "M", "gelee": "g", "verre": "v", "lueur": "l"}


def module(nom, source, ref):
    return (f'<Item class="ModuleScript" referent="{ref}"><Properties><string name="Name">{nom}</string>'
            f'<ProtectedString name="Source">{escape(source)}</ProtectedString></Properties></Item>')


infos = {}
for f in sorted(glob.glob(sys.argv[1] + "/*.json")):
    infos.update({k: v for k, v in json.load(open(f, encoding="utf-8")).items() if isinstance(v, dict)})
lignes = ['\t["%s"] = "%s",' % (i, " ".join(p["partie"] + ":" + CODE[p["fini"]] + "%02X%02X%02X" % tuple(p["rgb"]) for p in v["parties"]))
          for i, v in sorted(infos.items())]
moitie = len(lignes) // 2
sources = ["return {\n" + "\n".join(x) + "\n}\n" for x in (lignes[:moitie], lignes[moitie:])]
assert max(map(len, sources)) < 199_000
corps = (module("Ranger", (RACINE / "tools/studio/ranger_materiaux.luau").read_text(encoding="utf-8"), "R1")
         + module("Finis1", sources[0], "R2") + module("Finis2", sources[1], "R3"))
pathlib.Path(sys.argv[2]).write_text(
    '<roblox version="4"><Item class="Folder" referent="R0"><Properties><string name="Name">OutilsMateriaux</string></Properties>'
    + corps + "</Item></roblox>\n", encoding="utf-8")
print(len(infos), "matériaux,", [len(s) for s in sources], "caractères")
