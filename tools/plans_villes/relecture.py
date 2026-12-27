"""Mesures des plans déjà faits par la session Studio (docs/plans_villes/RELECTURE_STUDIO.md).

    python tools/plans_villes/relecture.py --source <extrait d'origin/studio>

Lit plan_val_daube.json et poses_val_daube.txt, les quartiers d'Auréval (`lune run tools/carte/villes/aureval_plan <dossier>`,
fait dans l'extrait), mareval_plan.json, et les trois plans de l'ancien monde (art/preview/premium/villes).
Les anciens plans ont leur propre relief : leur dénivelé est celui que Studio a écrit dans chaque lot.
"""
import argparse
import collections
import json
import math
import pathlib

import numpy as np
from shapely import STRtree
from shapely.geometry import LineString, Point, Polygon
from shapely.ops import nearest_points, unary_union

import controle


def rondeur(formes, voirie, centre):
    """(rondeur du contour : 1 = disque parfait, part du tour couverte par une rue en anneau, rayon de cet anneau)"""
    h = unary_union(formes).convex_hull
    q = 4 * math.pi * h.area / h.length ** 2
    lignes, meilleur = unary_union([r.buffer(12) for r in voirie]), (0, 0)
    for R in range(90, 420, 10):
        a = [Point(centre[0] + (R + d) * math.cos(t), centre[1] + (R + d) * math.sin(t)) for t in np.linspace(0, 6.283, 72, endpoint=False) for d in (0,)]
        meilleur = max(meilleur, (sum(lignes.contains(p) for p in a) / 72, R))
    return round(q, 2), round(meilleur[0], 2), meilleur[1]


def ancien(f):
    p = json.loads(f.read_text(encoding="utf-8"))["plan"]
    B = p["batiments"]

    def monde(b, u, v):  # façade vers -z, lacet en radians
        c, s = math.cos(b["yaw"]), math.sin(b["yaw"])
        return b["x"] + u * c + v * s, b["z"] - u * s + v * c
    formes = [Polygon([monde(b, a * b["w"] / 2, k * b["d"] / 2) for a, k in ((-1, -1), (1, -1), (1, 1), (-1, 1))]) for b in B]
    rues = [LineString([(q["x"], q["z"]) for q in r["points"]]).buffer(r["largeur"] / 2) for r in p["rues"]]
    place = Point(p["place"]["x"], p["place"]["z"]).buffer(p["place"]["r"])
    voirie, arbre = unary_union([*rues, place]), STRtree(formes)
    chev, rue, loin, bouche, double = [], [], [], [], []
    for i, b in enumerate(B):
        for j in arbre.query(formes[i]):
            k = formes[i].intersection(formes[j])
            if j > i and not k.buffer(-.25).is_empty:
                chev.append((round(k.area), b["modele"], round(b["x"]), round(b["z"]), B[j]["modele"], round(B[j]["x"]), round(B[j]["z"])))
        k = formes[i].buffer(-.5).intersection(voirie).area
        if k > 1:
            rue.append((round(k), b["modele"], round(b["x"]), round(b["z"])))
        q = Point(monde(b, b["porte"], -b["d"] / 2))
        n = nearest_points(voirie, q)[0]
        c = LineString([q, n])
        if c.length > 26:
            loin.append((round(c.length), b["modele"], round(b["x"]), round(b["z"])))
        g = [j for j in arbre.query(c) if j != i and formes[j].buffer(-.6).intersects(c)]
        if g:
            bouche.append((b["modele"], round(b["x"]), round(b["z"]), "par", B[g[0]]["modele"]))
        for j in arbre.query(formes[i].buffer(30)):
            if j > i and B[j]["modele"] == b["modele"]:
                double.append((b["modele"], round(b["x"]), round(b["z"]), round(B[j]["x"]), round(B[j]["z"])))
    noms = collections.Counter(b["modele"] for b in B)
    print("\n   rondeur, anneau, rayon", rondeur(formes, rues, (p["place"]["x"], p["place"]["z"])), "largeur de la ville",
          [round(v) for v in unary_union(formes).bounds])
    r = np.array([math.hypot(b["x"] - p["place"]["x"], b["z"] - p["place"]["z"]) for b in B])
    print(f"\n== {p['id']} : {len(B)} bâtiments, {len(noms)} modèles, plus répété {noms.most_common(3)}")
    print("   rôles", dict(collections.Counter(b["role"] for b in B)), "familles", dict(collections.Counter(b["famille"] for b in B)))
    print("   dénivelé écrit : max", round(max(b["denivele"] for b in B), 1), " rayon médian/max", round(np.median(r)), round(r.max()))
    print("   largeurs", dict(collections.Counter(q["largeur"] for q in p["rues"])))
    for t, l in (("chevauchements", chev), ("sur la rue", rue), ("porte loin de la rue (> 26)", loin), ("porte bouchée", bouche), ("même modèle à moins de 30", double)):
        print(f"   {t} : {len(l)}", sorted(l, reverse=True)[:6])


def val_daube(f, poses):
    d = json.loads(f.read_text(encoding="utf-8"))
    gardes = [l for l in d["lots"] if l["nom"] in ("tour_cloche", "auberge_lueur", "halle_marche", "forge_haldren")
              or (l["nom"], round(l["x"], 1)) in (("maison_colombage", -180.4), ("maison_perron", -135.6), ("maison_ronde", -57.1),
                                                  ("maison_longere", -48.2), ("maison_tisserands", -6.0))]
    for t in poses.read_text(encoding="utf-8").splitlines():
        if t.strip():
            n, x, z, a = t.split()
            gardes.append({"nom": n, "x": float(x), "z": float(z), "lacet": float(a), "sol": 70, "denivele": 0})
    d["lots"] = [{**l, "n": i + 1} for i, l in enumerate(gardes)]
    p = controle.Plan(d, "val_daube")
    E, A, s = controle.controler(p, services=())
    print("== Val d'Aube posé :", s)
    for g, t in E:
        print("   ", g, ":", t)
    for i, l in enumerate(p.lots):
        m = p.M[l["nom"]]
        q = Point(m.monde(l["x"], l["z"], l["lacet"], m.porte))
        voisin = min((p.formes[i].distance(k), p.lots[j]["nom"]) for j, k in enumerate(p.formes) if j != i)
        print(f"   {l['n']:2} {l['nom']:24} ({l['x']:7.1f}, {l['z']:7.1f}) dénivelé {p.denivele(i):4.1f}  porte-rue {q.distance(p.voirie):5.1f}"
              f"  emprise {m.largeur:.0f} x {m.profondeur:.0f}  voisin {voisin[1]} à {voisin[0]:.0f}")


def mareval(f):
    M = controle.modeles.catalogue()
    P = json.loads(f.read_text(encoding="utf-8"))["poses"]
    B = [q for q in P if q["cle"].split("/")[1] in M and ("maison" in q["cle"] or any(k in q["cle"] for k in ("entrepot", "auberge", "capitainerie", "halle")))
         and "coque" not in q["cle"]]
    formes = [Polygon(M[q["cle"].split("/")[1]].coins(q["x"], q["z"], q["lacet"])) for q in B]
    noms = [q["cle"].split("/")[1] for q in B]
    print(f"\n== port_de_mareval (nouveau) : {len(B)} bâtiments, {collections.Counter(noms).most_common()}")
    arbre = STRtree(formes)
    chev = [(noms[i], round(B[i]["x"]), round(B[i]["z"]), noms[j], round(formes[i].intersection(formes[j]).area)) for i in range(len(B))
            for j in arbre.query(formes[i]) if j > i and abs(B[i]["y"] - B[j]["y"]) < 9 and not formes[i].intersection(formes[j]).buffer(-.6).is_empty]
    double = [(noms[i], round(B[i]["x"]), round(B[i]["z"]), round(B[j]["x"]), round(B[j]["z"])) for i in range(len(B))
              for j in arbre.query(formes[i].buffer(30)) if j > i and noms[i] == noms[j]]
    print("   chevauchements", len(chev), chev[:8])
    print("   même modèle à moins de 30", len(double), double[:8])
    print("   par terrasse", sorted(collections.Counter(round(q["y"]) for q in B).items()))
    C = np.array([(q["x"], q["z"]) for q in B])
    print("   étendue", C.min(0).round(), C.max(0).round())
    d = {"lots": [{"nom": n, "x": q["x"], "z": q["z"], "lacet": q["lacet"], "sol": q["y"]} for n, q in zip(noms, B)], "rues": {},
         "place": [[-27760, 1000], [-27660, 1000], [-27660, 1130], [-27760, 1130]],
         "reperes_locaux": [{"nom": "Sémaphore", "x": -28262, "z": 742, "hauteur": 74}]}
    p = controle.Plan(d, "port_de_mareval")
    p.R.H = np.maximum(p.R.H, 5)
    print("   vues du quai (relief naturel, pas encore l'amphithéâtre)", controle.vues(p))


if __name__ == "__main__":
    q = argparse.ArgumentParser()
    q.add_argument("--source", required=True)
    q.add_argument("--sorties", help="dossier des plan_<quartier>.json d'Auréval et de mareval_plan.json")
    a = q.parse_args()
    s = pathlib.Path(a.source)
    val_daube(s / "docs/refonte/donnees/plan_val_daube.json", s / "docs/refonte/donnees/poses_val_daube.txt")
    if a.sorties:
        for n in ("portes", "grand_marche", "enclumes", "faubourg_sud", "faubourg_nord"):
            ancien(pathlib.Path(a.sorties) / f"plan_{n}.json")
        mareval(pathlib.Path(a.sorties) / "mareval_plan.json")
    for n in ("brechemoulin", "anse_aux_mouettes", "port_de_mareval"):
        ancien(s / f"art/preview/premium/villes/plan_{n}.json")
