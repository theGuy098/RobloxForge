"""Controle hors Blender des livrables couronne_confins (python3, bibliotheque standard).

  python3 art/blender/carte/couronne_confins_controle.py [lot ...]

1. Relit chaque GLB : noms, 6 pieces au plus, triangles par piece et total, taille, base a z = 0, poids.
2. Simule un joueur (rayon 1,1, hauteur 5) sur les collisions du manifeste : depuis dehors, la porte doit
   se franchir et chaque point utile (PNJ, feu, bain, lit) doit etre atteignable.
"""
import json
import math
import os
import struct
import sys

ART = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ART, "export", "carte", "couronne_confins")
NAMES = {"Stone", "Wood", "Trim", "Snow", "Accent", "Glow", "Glass"}
R, H, STEP = 1.1, 5.0, 0.4
errors = []


def check(cond, msg):
    if not cond:
        errors.append(msg)


def glb(path):
    with open(path, "rb") as f:
        data = f.read()
    assert data[:4] == b"glTF"
    n = struct.unpack("<I", data[12:16])[0]
    j = json.loads(data[20:20 + n])
    tris, lo, hi = {}, [1e9] * 3, [-1e9] * 3
    roots = [j["nodes"][i] for i in j["scenes"][0]["nodes"]]
    for root in roots:
        for c in root.get("children", []):
            node = j["nodes"][c]
            t = node.get("translation", [0, 0, 0])
            for prim in j["meshes"][node["mesh"]]["primitives"]:
                key = node["name"].split(".")[0]
                tris[key] = tris.get(key, 0) + j["accessors"][prim["indices"]]["count"] // 3
                acc = j["accessors"][prim["attributes"]["POSITION"]]
                for i in range(3):
                    lo[i] = min(lo[i], acc["min"][i] + t[i])
                    hi[i] = max(hi[i], acc["max"][i] + t[i])
    return [r["name"] for r in roots], tris, lo, hi, len(data)


def inside(box, x, y, grow):
    cx, cy, _ = box["centre"]
    a = math.radians(box["rot_z"])
    dx, dy = x - cx, y - cy
    u, v = dx * math.cos(a) + dy * math.sin(a), -dx * math.sin(a) + dy * math.cos(a)
    return abs(u) < box["taille"][0] / 2 + grow and abs(v) < box["taille"][1] / 2 + grow


def walk(e):
    """Remplissage par diffusion au niveau du seuil ; renvoie (cellules atteintes, fonction de proximite)."""
    door = e["porte"]
    floor = door["position"][2]
    a = math.radians(door["rot_z"])
    out = (math.sin(a), -math.cos(a))
    px, py = door["position"][0], door["position"][1]
    blockers = []
    for b in e.get("collisions", []):
        if b.get("type") == "rampe" or b["nom"] == "plancher":
            continue
        z0, z1 = b["centre"][2] - b["taille"][2] / 2, b["centre"][2] + b["taille"][2] / 2
        if z1 > floor + 1.0 and z0 < floor + H:
            blockers.append(b)
    ex, ey = e["emprise"]["x"], e["emprise"]["y"]
    x0, x1, y0, y1 = ex[0] - 10, ex[1] + 10, ey[0] - 10, ey[1] + 10
    nx, ny = int((x1 - x0) / STEP) + 1, int((y1 - y0) / STEP) + 1

    def free(i, j):
        x, y = x0 + i * STEP, y0 + j * STEP
        return not any(inside(b, x, y, R) for b in blockers)
    sx, sy = px + out[0] * 7, py + out[1] * 7
    start = (int((sx - x0) / STEP), int((sy - y0) / STEP))
    seen, todo = {start}, [start]
    while todo:
        i, j = todo.pop()
        for di, dj in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            c = (i + di, j + dj)
            if c not in seen and 0 <= c[0] < nx and 0 <= c[1] < ny and free(*c):
                seen.add(c)
                todo.append(c)
    pts = [(x0 + i * STEP, y0 + j * STEP) for i, j in seen]
    return pts, (px - out[0] * 3.0, py - out[1] * 3.0)


def main():
    with open(os.path.join(OUT, "manifeste.json"), encoding="utf-8") as f:
        man = json.load(f)
    lots = sys.argv[1:]
    total_bytes, rows = 0, 0
    for e in man["modeles"]:
        if lots and e["lot"] not in lots:
            continue
        n = e["nom"]
        rows += 1
        for key, fname in (("triangles", e["fichier"]), ("triangles_lod1", e["lod_fichier"]), ("triangles_lod2", e["lod2_fichier"])):
            roots, tris, lo, hi, size = glb(os.path.join(OUT, fname))
            total_bytes += size
            check(roots == [n], f"{fname}: racine {roots}")
            check(len(tris) <= 6 and set(tris) <= NAMES, f"{fname}: pieces {list(tris)}")
            check(max(tris.values()) <= 10000, f"{fname}: piece {tris}")
            check(sum(tris.values()) <= e["budget"], f"{fname}: {sum(tris.values())} > {e['budget']}")
            check(abs(sum(tris.values()) - e[key]["total"]) <= max(3, 0.05 * e[key]["total"]), f"{fname}: triangles differents du manifeste ({sum(tris.values())}/{e[key]['total']})")
            check(size <= (1.5e6 if e["type"] in ("maison", "module", "objet") else 2.8e6), f"{fname}: {size / 1e6:.2f} Mo")
            if key == "triangles":
                if not e.get("flottant"):
                    check(-1.3 < lo[1] < 0.4, f"{fname}: base a z = {lo[1]:.2f}")
                for i, gi in enumerate((0, 2, 1)):
                    check(abs((hi[gi] - lo[gi]) - e["taille"][i]) < 0.3, f"{fname}: taille axe {i}")
            elif key == "triangles_lod2":
                check(sum(tris.values()) <= max(160, 0.065 * e["triangles"]["total"]), f"{fname}: LOD2 a {sum(tris.values())} triangles")
            else:
                check(sum(tris.values()) <= 0.45 * e["triangles"]["total"], f"{fname}: LOD a {sum(tris.values()) / e['triangles']['total']:.0%}")
        if e["visitable"] and "porte" in e:
            check(8 <= e["porte"]["hauteur"] <= 9, f"{n}: porte {e['porte']['hauteur']}")
            pts, inner = walk(e)

            def near(x, y, d):
                return any((a - x) ** 2 + (b - y) ** 2 <= d * d for a, b in pts)
            check(near(inner[0], inner[1], 1.0), f"{n}: porte infranchissable")
            for p in e.get("points", []):
                if p["type"] in ("pnj", "patient", "bain", "feu", "etal", "choix"):
                    check(near(p["position"][0], p["position"][1], 5.5), f"{n}: point inaccessible {p['nom']} {p['position']}")
    check(total_bytes <= 40e6, f"domaine : {total_bytes / 1e6:.1f} Mo > 40")
    print(f"{rows} modeles, {total_bytes / 1e6:.1f} Mo, {len(errors)} erreur(s)")
    for x in errors:
        print("  -", x)
    sys.exit(1 if errors else 0)


if __name__ == "__main__":
    main()
