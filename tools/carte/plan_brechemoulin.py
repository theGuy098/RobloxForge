"""Plan de Brèchemoulin : le grand moulin sur sa butte, la bouche de la Cave dessous, la halle au carrefour, les maisons
le long des trois routes. Rien n'est posé : écrit les lignes du Poseur et une image.

    python tools/carte/plan_brechemoulin.py <relief.bin>

Relief : lune run tools/plans_villes/relief_ech.luau -3400 -2400 4500 5600 10 <relief.bin>
Sorties : docs/refonte/donnees/poses_brechemoulin.txt, docs/captures/pose/plan_brechemoulin.png
"""
import json
import math
import pathlib
import sys

import numpy as np
from shapely.affinity import rotate, translate
from shapely.geometry import LineString, Point, box
from shapely.ops import unary_union

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import importer_modeles as imp

DOMAINE = "brechemoulin"
SORTIE = imp.RACINE / "docs/refonte/donnees/poses_brechemoulin.txt"
IMAGE = imp.RACINE / "docs/captures/pose/plan_brechemoulin.png"
X0, Z0, PAS = -3400, 4500, 10
CARREFOUR, PLACE = (-2938, 5062), 34  # studs : rond laissé libre
FACE_CAVE = -25  # degrés : la bouche regarde le carrefour, le dos est dans la butte
# Rues neuves : axe, largeur. Les trois routes viennent de docs/carte/routes.json.
RUES = {
    "montee": ([(-2936, 4925), (-2900, 4932), (-2872, 4950), (-2852, 4964)], 8),
    "cave": ([(-2926, 5044), (-2902, 5046), (-2884, 5034)], 9),
    "fleuve": ([(-2966, 5046), (-3000, 5030), (-3040, 5028), (-3085, 5050)], 8),
}
# Posés à la main : modèle, x, z, lacet, options du Poseur.
FIXES = [
    ("cave_entree", -2867.4, 4999.2, FACE_CAVE, ""),
    ("grand_moulin", -2836, 4931, FACE_CAVE, " y=94 raccord=44"),
]
# Le long d'une rue : modèle, rue, distance depuis le carrefour, côté (1 = gauche en s'éloignant), raison.
RANGES = [
    ("halle_au_grain", "route_du_midi", 62, 1, "au carrefour, arcades sur la place"),
    ("maison_du_four", "route_de_la_farine", 52, 1, "basse : la vue vers le nord reste libre"),
    ("maison_meuniere", "route_de_la_farine", 165, -1, "au pied de son moulin"),
    ("maison_longue", "route_de_la_farine", 95, 1, "basse, face au fleuve"),
    ("maison_des_toiles", "route_de_la_farine", 190, 1, "les toiles sèchent au vent du fleuve"),
    ("maison_charretier", "route_du_midi", 130, 1, "sa charrette dort près de la halle"),
    ("maison_grainetiere", "route_du_festival", 50, -1, ""),
    ("maison_haute", "route_du_festival", 80, -1, "le négociant voit arriver les convois"),
    ("maison_des_girouettes", "route_du_festival", 120, 1, "forge ouverte, à l'écart des chaumes"),
    ("maison_du_tailleur_de_meules", "route_du_festival", 170, -1, ""),
    ("maison_des_veilleurs", "fleuve", 35, 1, "sa vigie voit les trois routes et le fleuve"),
    ("maison_au_pigeonnier", "fleuve", 85, -1, ""),
    ("maison_ancien_moulin", "route_du_midi", 130, -1, "la vieille tour, sur la hauteur"),
]
DECORS = [("grenier_sur_pilotis", "route_du_midi", 150, 1), ("bascule_a_grain", "route_du_midi", 40, -1),
          ("pile_de_sacs", "montee", 52, 1), ("girouette_coq", "route_du_festival", 32, 1),
          ("girouette_epi", "route_de_la_farine", 36, -1), ("girouette_chat", "fleuve", 14, -1),
          ("girouette_moulinet", "montee", 12, 1)]
RETRAIT, JEU, GLISSE, DENIVELE_MAX = 3, 4, 90, 7.5  # studs


def emprise(nom, x, z, lacet):
    e = next(m for m in imp.manifeste(DOMAINE)["modeles"] if m["nom"] == nom)["emprise"]
    return translate(rotate(box(e["min"][0], -e["max"][1], e["max"][0], -e["min"][1]), -lacet, origin=(0, 0)), x, z)


def main():
    sys.stdout.reconfigure(encoding="utf-8")
    sys.stderr.reconfigure(encoding="utf-8")
    haut = np.frombuffer(pathlib.Path(sys.argv[1]).read_bytes(),
                         dtype=[("h", "<f4"), ("e", "<f4"), ("a", "u1"), ("b", "u1")]).reshape(111, 101)

    def sol(x, z):
        i, j = (x - X0) / PAS, (z - Z0) / PAS
        a, b = int(i), int(j)
        u, v, h = i - a, j - b, haut["h"]
        return (h[b, a] * (1 - u) + h[b, a + 1] * u) * (1 - v) + (h[b + 1, a] * (1 - u) + h[b + 1, a + 1] * u) * v

    routes = json.loads((imp.RACINE / "docs/carte/routes.json").read_text(encoding="utf-8"))
    axes = {}
    for nom in ("route_de_la_farine", "route_du_festival", "route_du_midi"):
        p = [(q[0], q[1]) for q in routes[nom]["points"] if math.dist(q[:2], CARREFOUR) < 420]
        axes[nom] = (LineString(p if math.dist(p[0], CARREFOUR) < math.dist(p[-1], CARREFOUR) else p[::-1]),
                     routes[nom]["largeur"])
    axes |= {k: (LineString(a), w) for k, (a, w) in RUES.items()}
    voirie = unary_union([a.buffer(w / 2 + 1) for a, w in axes.values()] + [Point(CARREFOUR).buffer(PLACE)])
    poses, pris = [], []

    def garder(nom, x, z, lacet, options=""):
        pris.append(emprise(nom, x, z, lacet))
        poses.append((nom, round(x, 1), round(z, 1), round(lacet, 1), options))

    for f in FIXES:
        garder(*f)
    # La butte du moulin a besoin de sa pente : rien dans les 30 studs derrière la Cave.
    for liste, decor in ((RANGES, False), (DECORS, True)):
        for nom, rue, depart, cote, *_ in liste:
            axe, large = axes[rue]
            e = next(m for m in imp.manifeste(DOMAINE)["modeles"] if m["nom"] == nom)["emprise"]
            devant = -e["min"][1]
            for d in sorted(range(-GLISSE, GLISSE + 1, 3), key=abs):
                s = depart + d
                if not 5 < s < axe.length - 5:
                    continue
                a, b = axe.interpolate(s - 4), axe.interpolate(s + 4)
                n = math.hypot(b.x - a.x, b.y - a.y)
                tx, tz = (b.x - a.x) / n, (b.y - a.y) / n
                nx, nz = (tz, -tx) if cote == 1 else (-tz, tx)  # vers la maison
                r = large / 2 + RETRAIT + devant
                c = axe.interpolate(s)
                x, z = c.x + nx * r, c.y + nz * r
                lacet = math.degrees(math.atan2(-nx, -nz))
                q = emprise(nom, x, z, lacet)
                h = [sol(*p) for p in list(q.exterior.coords)[:4]] + [sol(x, z)]
                if q.intersects(voirie) or max(h) - min(h) > DENIVELE_MAX or any(q.distance(o) < JEU for o in pris):
                    continue
                garder(nom, x, z, lacet)
                print(f"{nom} : {rue} à {s:.0f}, dénivelé {max(h) - min(h):.1f}")
                break
            else:
                print("PAS DE PLACE :", nom)
    imp.ecrire(SORTIE, "\n".join(f"{n} {x} {z} {a}{o}" for n, x, z, a, o in poses) + "\n")
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt
    f, ax = plt.subplots(figsize=(13, 12))
    gx, gz = np.arange(X0, X0 + 1001, PAS), np.arange(Z0, Z0 + 1101, PAS)
    ax.contourf(gx, gz, haut["h"], levels=np.arange(36, 120, 2), cmap="Greens_r")
    ax.contour(gx, gz, haut["h"], levels=np.arange(36, 120, 4), colors="k", linewidths=0.3)
    ax.contourf(gx, gz, (haut["e"] > -9000).astype(float), levels=[0.5, 2], colors=["#3070c0"])
    for g in getattr(voirie, "geoms", [voirie]):
        ax.fill(*g.exterior.xy, color="#d8c7a0")
    for q, p in zip(pris, poses, strict=True):
        ax.fill(*q.exterior.xy, color="#8a3c2c", alpha=0.85)
        ax.text(q.centroid.x, q.centroid.y, p[0].replace("maison_", ""), ha="center", fontsize=8, color="w")
    ax.set_xlim(-3200, -2640)
    ax.set_ylim(5330, 4790)
    ax.set_aspect("equal")
    f.savefig(IMAGE, dpi=75, bbox_inches="tight")


if __name__ == "__main__":
    main()
