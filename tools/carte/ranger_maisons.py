"""Range les maisons d'Atelier sur les emplacements du plan du Val d'Aube, sans chevauchement ni rue bouchée.

    python tools/carte/ranger_maisons.py            écrit docs/refonte/donnees/poses_val_daube.txt (lignes du Poseur)

Chaque maison garde l'emplacement choisi (raison d'habiter là) ; elle ne bouge que de quelques studs.
"""
import itertools
import json
import math
import pathlib
import sys

from shapely.affinity import rotate, translate
from shapely.geometry import LineString, Polygon, box
from shapely.ops import unary_union

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import importer_modeles as imp

PLAN = imp.RACINE / "docs/refonte/donnees/plan_val_daube.json"
SORTIE = imp.RACINE / "docs/refonte/donnees/poses_val_daube.txt"
A, B, C = "val_daube_village", "val_daube_maisons_b", "val_daube_maisons_c"
# Déjà posés : domaine, modèle, x, z, lacet.
POSES = [(A, "tour_cloche", -192, 7112, 0), (A, "auberge_lueur", -316, 7134, 82), (A, "halle_marche", -122, 7022, -44),
         (A, "forge_haldren", -30, 7008, 0), (A, "maison_colombage", -180.4, 7176.9, 174),
         (A, "maison_perron", -135.6, 7174.9, 177), (A, "maison_ronde", -57.1, 7087.5, -168),
         (A, "maison_longere", -48.2, 7132.9, -26), (A, "maison_tisserands", -6, 7081.4, 166)]
# Maisons neuves : emplacement de départ et raison d'habiter là.
NEUVES = [
    (B, "maison_doyenne", -226.5, 7019.4, 80),  # la plus ancienne, contre la place
    (C, "maison_herboriste", -108.9, 7103.2, -160),  # au centre, près du ruisseau
    (B, "maison_toit_a_abimee", -299.1, 7049.3, 113),  # école, à deux pas de la place
    (C, "maison_boulanger", -320.7, 6999.8, 114),  # sur la route, le pain se sent de loin
    (B, "maison_apiculteur", -356.0, 7052.1, 4),  # côté vergers
    (C, "maison_chaume_haute", -264.9, 6973.3, -62),
    (C, "maison_veuve_au_jardin", -378.3, 7115.9, -174),  # à l'écart, au fond de son jardin
    (C, "maison_lavandiere", -137.2, 6947.6, -108),  # vers la berge
    (B, "maison_sabotier", -54.7, 6924.8, -8),
    (B, "maison_toit_b_abimee", -285.5, 6923.3, -61),  # charretier, sur la grande route
    (C, "maison_jumelle", -417.5, 7054.4, -10),
    (A, "maison_pigeonnier", -1.9, 6936.4, -10),
    (A, "maison_equerre", 63.3, 7025.6, -85),
    (B, "maison_potier", 53.9, 7085.5, 176),  # four à l'écart des chaumes
    (C, "maison_berger", -471.1, 7046.8, -16),  # dernière maison avant les prés
    (B, "maison_toit_c_abimee", -363.1, 6853.7, -52),  # pêcheur, vers la rivière
    (C, "maison_charron", -417.5, 6892.5, 131),  # sur la route, loin du charretier
    (A, "maison_grande_ferme", -545.0, 7122.0, 177),  # hors du village, au bout du chemin
]
JEU, MARGE_RUE, PAS, LOIN = 3, 1.5, 2, 26  # studs


def emprise(domaine, nom, x, z, lacet):
    e = next(m for m in imp.manifeste(domaine)["modeles"] if m["nom"] == nom)["emprise"]
    b = box(e["min"][0], -e["max"][1], e["max"][0], -e["min"][1])  # Roblox : z = -y
    # Tour autour de la verticale : (x, z) -> (x cos + z sin, -x sin + z cos), soit -lacet dans le plan (x, z).
    return translate(rotate(b, -lacet, origin=(0, 0)), x, z)


def main():
    sys.stdout.reconfigure(encoding="utf-8")
    plan = json.loads(PLAN.read_text(encoding="utf-8"))
    rues = unary_union([LineString(r["axe"]).buffer(r["largeur"] / 2 + MARGE_RUE) for r in plan["rues"].values()]
                       + [Polygon(plan["place"]).buffer(1)])
    pris = [emprise(*p) for p in POSES]
    lignes = []
    for domaine, nom, x, z, lacet in NEUVES:
        a = math.radians(lacet)
        devant, cote = (math.sin(a), math.cos(a)), (math.cos(a), -math.sin(a))
        essais = sorted(itertools.product(range(-LOIN, LOIN + 1, PAS), range(-LOIN, LOIN + 1, PAS), (0, -8, 8)),
                        key=lambda t: abs(t[0]) + abs(t[1]) * 1.2 + abs(t[2]))
        for d, c, t in essais:
            px, pz = x + devant[0] * d + cote[0] * c, z + devant[1] * d + cote[1] * c
            e = emprise(domaine, nom, px, pz, lacet + t)
            if not e.intersects(rues) and all(e.distance(q) >= JEU for q in pris):
                pris.append(e)
                lignes.append(f"{nom} {px:.1f} {pz:.1f} {lacet + t}")
                print(f"{nom} : décalée de {math.hypot(d, c):.0f}, tournée de {t}")
                break
        else:
            print("PAS DE PLACE :", nom)
    imp.ecrire(SORTIE, "\n".join(lignes) + "\n")
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt
    f, ax = plt.subplots(figsize=(14, 10))
    for g in getattr(rues, "geoms", [rues]):
        ax.fill(*g.exterior.xy, color="#d8c7a0")
    for i, q in enumerate(pris):
        ax.fill(*q.exterior.xy, color="#8a5a3c" if i < len(POSES) else "#4f7f52", alpha=0.8)
        ax.text(q.centroid.x, q.centroid.y, ([p[1] for p in POSES] + [x.split()[0] for x in lignes])[i].replace("maison_", ""),
                ha="center", fontsize=8)
    ax.set_aspect("equal")
    ax.invert_yaxis()
    f.savefig(imp.RACINE / "docs/captures/pose/plan_maisons_neuves.png", dpi=80, bbox_inches="tight")


if __name__ == "__main__":
    main()
