"""Relief d'un lieu : hauteurs, eau, routes et biomes, lus par CarteRelief (la même source que plan_village.py).

    python tools/plans_villes/relief.py --source <dossier>   refait tous les relevés (tools/plans_villes/relevés/*.npz)

`<dossier>` contient src/shared/logic/CarteRelief.lua et src/shared/data/carte : un dépôt à jour de la session Studio,
de préférence un extrait hors du dépôt : git archive HEAD src/shared | tar x -C <dossier>.
Les relevés sont gardés dans le dépôt : dessiner et contrôler un plan ne demande ni lune ni la branche Studio.
"""
import argparse
import json
import pathlib
import re
import shutil
import subprocess
import tempfile

import numpy as np

ICI = pathlib.Path(__file__).resolve().parent
RACINE = ICI.parents[1]
RELEVES = ICI / "releves"
CARTE = RACINE / "docs/refonte/donnees/carte_orrevane.json"
PAS = 10

# Rectangle relevé autour de chaque lieu : demi-largeur, en studs.
DEMI = {"val_daube": 1000, "brechemoulin": 900, "hautepine": 1900, "aureval": 4400, "port_de_mareval": 1900,
        "anse_aux_mouettes": 900, "croquevase": 1900, "selvent": 1800, "cantelame": 1900, "vigile_sur_neige": 1800,
        "cruxmont": 1800, "feuillancre": 1800, "brasillon": 1700, "dernier_feu": 800}


def villes():
    return {v["id"]: v for v in json.loads(CARTE.read_text(encoding="utf-8"))["villes"]}


def relever(source, lune, x0, x1, z0, z1, pas, sortie):
    source = pathlib.Path(source).resolve()
    script = source / "relief_ech.luau"
    if script.resolve() != (ICI / "relief_ech.luau").resolve():
        shutil.copy(ICI / "relief_ech.luau", script)
    with tempfile.TemporaryDirectory() as t:
        f = pathlib.Path(t) / "r.bin"
        subprocess.run([lune, "run", "relief_ech.luau", *map(str, (x0, x1, z0, z1, pas)), str(f)], cwd=source, check=True)
        brut = np.frombuffer(f.read_bytes(), dtype=[("h", "<f4"), ("eau", "<f4"), ("route", "u1"), ("biome", "u1")])
    n = int((x1 - x0) // pas) + 1
    g = brut.reshape(-1, n)
    np.savez_compressed(sortie, h=np.round(g["h"] * 10).astype(np.int16 if abs(g["h"]).max() < 3200 else np.int32),
                        eau=np.where(g["eau"] < -9000, -32768, np.round(g["eau"] * 10)).astype(np.int16),
                        route=g["route"], biome=g["biome"], x0=x0, z0=z0, pas=pas)


class Relief:
    """Grille régulière ; `h(x, z)` interpole. Les tableaux se lisent [ligne z, colonne x]."""

    def __init__(self, nom):
        d = np.load(RELEVES / f"{nom}.npz")
        self.pas, self.x0, self.z0 = float(d["pas"]), float(d["x0"]), float(d["z0"])
        self.H = d["h"] / 10.0
        eau = d["eau"].astype(float) / 10.0
        self.eau = eau > -3000
        self.niveau = np.where(self.eau, eau, np.nan)
        self.route, self.biome = d["route"] > 0, d["biome"]
        self.nz, self.nx = self.H.shape
        self.x1, self.z1 = self.x0 + (self.nx - 1) * self.pas, self.z0 + (self.nz - 1) * self.pas
        self.X = self.x0 + self.pas * np.arange(self.nx)
        self.Z = self.z0 + self.pas * np.arange(self.nz)
        gz, gx = np.gradient(self.H, self.pas)
        self.gx, self.gz, self.pente = gx, gz, np.hypot(gx, gz)

    def _case(self, x, z):
        gx = np.clip((np.asarray(x, float) - self.x0) / self.pas, 0, self.nx - 1.001)
        gz = np.clip((np.asarray(z, float) - self.z0) / self.pas, 0, self.nz - 1.001)
        j, i = gx.astype(int), gz.astype(int)
        return i, j, gz - i, gx - j

    def lire(self, tableau, x, z):
        i, j, tz, tx = self._case(x, z)
        a = tableau
        return (a[i, j] * (1 - tx) + a[i, j + 1] * tx) * (1 - tz) + (a[i + 1, j] * (1 - tx) + a[i + 1, j + 1] * tx) * tz

    def h(self, x, z):
        return self.lire(self.H, x, z)

    def mouille(self, x, z):
        i, j, tz, tx = self._case(x, z)
        return self.eau[(i + (tz > 0.5)).astype(int), (j + (tx > 0.5)).astype(int)]


def appliquer(R, t):
    """Fait sur la grille un travail de relief noté dans un plan (`relief` de plan.json) : plateforme ou gradin."""
    import shapely
    from shapely.geometry import LineString, Polygon
    if t["genre"] not in ("plateforme", "gradin"):
        return
    raccord = t["raccord"]
    if t["genre"] == "gradin":
        l, (a, b) = LineString(t["axe"]), t["altitudes"]
        p = l.buffer(t["largeur"] / 2)
    else:
        p, a, b, l = Polygon(t["forme"]).buffer(0), t["altitude"], t["altitude"], None
    x0, z0, x1, z1 = p.buffer(raccord).bounds
    j0, j1 = int(max((x0 - R.x0) // R.pas, 0)), int(min((x1 - R.x0) // R.pas + 2, R.nx))
    i0, i1 = int(max((z0 - R.z0) // R.pas, 0)), int(min((z1 - R.z0) // R.pas + 2, R.nz))
    X, Z = np.meshgrid(R.X[j0:j1], R.Z[i0:i1])
    pts = shapely.points(X, Z)
    k = np.clip(1 - shapely.distance(p, pts) / raccord, 0, 1)
    k = k * k * (3 - 2 * k)
    cible = a if l is None else a + (b - a) * shapely.line_locate_point(l, pts) / l.length
    s = np.s_[i0:i1, j0:j1]
    R.H[s] = R.H[s] * (1 - k) + cible * k
    R.gz, R.gx = np.gradient(R.H, R.pas)
    R.pente = np.hypot(R.gx, R.gz)


def routes_carte(source):
    """Tracés fins des routes de Studio : {nom: (largeur, [[x, z], ...])}."""
    texte = (pathlib.Path(source) / "src/shared/data/carte/Routes.lua").read_text(encoding="utf-8")
    sortie = {}
    for nom, genre, points in re.findall(r'id = "([^"]+)", type = "([^"]+)", points = "([^"]+)"', texte):
        p = [list(map(float, q.split(","))) for q in points.split(";")]
        # Une route est coupée en morceaux là où elle suit une autre route : on les garde tous.
        r = sortie.setdefault(nom, {"type": genre, "largeur": p[0][3], "morceaux": []})
        r["morceaux"].append([[q[0], q[1]] for q in p])
    for r in sortie.values():
        r["points"] = max(r["morceaux"], key=len)
    return sortie


def main():
    q = argparse.ArgumentParser()
    q.add_argument("--source", required=True)
    q.add_argument("--lune", default="lune")
    q.add_argument("--ville")
    a = q.parse_args()
    RELEVES.mkdir(exist_ok=True)
    (RELEVES / "routes.json").write_text(json.dumps(routes_carte(a.source), ensure_ascii=False), encoding="utf-8")
    for nom, v in villes().items():
        if a.ville in (None, nom):
            d = DEMI[nom]
            relever(a.source, a.lune, v["x"] - d, v["x"] + d, v["z"] - d, v["z"] + d, PAS, RELEVES / f"{nom}.npz")
            r = Relief(nom)
            print(f"{nom:18} {r.nx} x {r.nz}  hauteurs {r.H.min():.0f} à {r.H.max():.0f}, eau {100 * r.eau.mean():.0f} %")


if __name__ == "__main__":
    main()
