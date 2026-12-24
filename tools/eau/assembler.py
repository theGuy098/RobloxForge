"""Assemble l'installateur d'eau pour Studio : colle EauData, Eau et le tracé d'une rivière devant installer_eau.luau.

Usage : python tools/eau/assembler.py ruisseau_du_val riviere <x_min> <x_max> <sortie.luau> [--sans-lit]
"""
import re
import sys
from pathlib import Path

R = Path(__file__).resolve().parents[2]
nom, genre, xmin, xmax, sortie = sys.argv[1:6]


def module(var, chemin):
    s = (R / chemin).read_text(encoding="utf-8").replace("export type", "type")
    s = re.sub(r"^--.*\n", "", s, flags=re.M)
    return f"local {var} = (function()\n{s}\nend)()\n"


eaux = (R / "src/shared/data/carte/Eaux.lua").read_text(encoding="utf-8")
trace = re.search(rf'id = "{nom}",\s*points = "([^"]*)"', eaux).group(1)
# Seuls les points utiles (et un voisin de chaque côté).
pts = [p for p in trace.split(";") if p]
ok = [i for i, p in enumerate(pts) if float(xmin) <= float(p.split(",")[0]) <= float(xmax)]
trace = ";".join(pts[max(0, ok[0] - 1): ok[-1] + 2])
# Rayons lancés 60 studs au-dessus du point le plus haut du tracé.
haut = max(float(p.split(",")[2]) for p in trace.split(";") if p) + 60
corps = "".join([
    module("EauData", "src/shared/data/EauData.lua"),
    module("Eau", "src/shared/logic/Eau.lua"),
    f'local NOM, TYPE = "{nom}", "{genre}"\nlocal X_MIN, X_MAX, HAUT = {xmin}, {xmax}, {haut}\n',
    f"local PEINDRE = {'false' if '--sans-lit' in sys.argv else 'true'}\n",
    f'local TRACE = "{trace}"\n',
    (R / "tools/eau/installer_eau.luau").read_text(encoding="utf-8"),
])
# Sans commentaires ni retraits : le texte est collé à la main dans Studio.
corps = "\n".join(l for l in (re.sub(r"\s+-- .*$", "", x).strip() for x in corps.split("\n")) if l and not l.startswith("--"))
Path(sortie).write_text(corps, encoding="utf-8", newline="")
print(len(corps), "octets")
