"""Trouve les trous que Roblox montrera : faces vues de dos depuis l'extérieur d'un GLB (Roblox ne dessine pas l'envers, Blender si).

Chaque objet est regardé sous 26 angles (tampon de profondeur) : un pixel est « percé » quand la première face rencontrée
est vue de dos. Ce contrôle voit aussi une pièce à moitié retournée, qu'un volume signé laisse passer.

Usage : python tools/verifier_faces.py fichier.glb [autres.glb ...] [--seuil 0.4] [--grille 160] [--detail]
Code de sortie 1 si un objet dépasse le seuil (pourcentage de pixels percés, sur la pire vue).
Objet = racine du nom de nœud : « Monstre_loup__Tete__dos » -> « Monstre_loup » ; sinon nœud racine de la scène.
Les cartes de feuilles (matériau à texture transparente ou nom contenant feuille/Leaf) sont ignorées : elles sont DoubleSided.
"""
import argparse
import json
import struct
import sys
from collections import defaultdict

import numpy as np

TYPES = {5126: "<f4", 5125: "<u4", 5123: "<u2", 5121: "u1"}
TAILLES = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}


def lire(chemin):
    d = open(chemin, "rb").read()
    n = struct.unpack("<I", d[12:16])[0]
    return json.loads(d[20:20 + n]), d[28 + n:]


def tableau(g, b, i):
    a = g["accessors"][i]
    v = g["bufferViews"][a["bufferView"]]
    k, t = TAILLES[a["type"]], np.dtype(TYPES[a["componentType"]])
    debut = v.get("byteOffset", 0) + a.get("byteOffset", 0)
    pas = v.get("byteStride")
    if pas and pas != k * t.itemsize:
        brut = np.frombuffer(b, "u1", pas * (a["count"] - 1) + k * t.itemsize, debut)
        lignes = np.lib.stride_tricks.as_strided(brut, (a["count"], k * t.itemsize), (pas, 1))
        return np.ascontiguousarray(lignes).view(t).reshape(-1, k)
    return np.frombuffer(b, t, a["count"] * k, debut).reshape(-1, k)


def matrice(nd):
    if "matrix" in nd:
        return np.array(nd["matrix"], float).reshape(4, 4).T
    x, y, z, w = nd.get("rotation", [0, 0, 0, 1])
    r = np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
                  [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                  [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])
    m = np.eye(4)
    m[:3, :3] = r * np.array(nd.get("scale", [1, 1, 1]), float)
    m[:3, 3] = nd.get("translation", [0, 0, 0])
    return m


def objets(chemin):
    g, b = lire(chemin)
    sortie = defaultdict(list)

    def feuille(nom, prim):
        mat = g.get("materials", [{}])[prim["material"]] if "material" in prim else {}
        return mat.get("alphaMode", "OPAQUE") != "OPAQUE" or any(x in nom.lower() for x in ("feuille", "leaf"))

    def visiter(i, parent, racine):
        nd = g["nodes"][i]
        m, nom = parent @ matrice(nd), nd.get("name", str(i))
        racine = racine or nom.split("__")[0]
        if "mesh" in nd:
            for p in g["meshes"][nd["mesh"]]["primitives"]:
                if feuille(nom, p):
                    continue
                pos = tableau(g, b, p["attributes"]["POSITION"]).astype(float)
                idx = tableau(g, b, p["indices"]).astype(int).reshape(-1, 3) if "indices" in p else np.arange(len(pos)).reshape(-1, 3)
                t = (pos @ m[:3, :3].T + m[:3, 3])[idx]
                if np.linalg.det(m[:3, :3]) < 0:
                    t = t[:, ::-1]
                sortie[racine].append((nom, t))
        for c in nd.get("children", []):
            visiter(c, m, racine)

    for r in g["scenes"][g.get("scene", 0)]["nodes"]:
        visiter(r, np.eye(4), None)
    return sortie


def vues():
    for x in (-1, 0, 1):
        for y in (-1, 0, 1):
            for z in (-1, 0, 1):
                if (x, y, z) != (0, 0, 0):
                    # Léger décalage : une vue exactement dans l'axe rase les faces planes.
                    d = np.array([x + 0.07, y + 0.05, z + 0.09], float)
                    yield (x, y, z), d / np.linalg.norm(d)


def regarder(tri, piece, d, grille):
    """Rend (percés par pièce, pixels couverts). d va de l'objet vers l'œil."""
    haut = np.array([0, 1, 0.0]) if abs(d[1]) < 0.9 else np.array([1.0, 0, 0])
    u = np.cross(haut, d)
    u /= np.linalg.norm(u)
    v = np.cross(d, u)
    p = np.stack([tri @ u, tri @ v, tri @ d], -1)
    mini = p[..., :2].reshape(-1, 2).min(0)
    ech = (grille - 1) / max((p[..., :2].reshape(-1, 2).max(0) - mini).max(), 1e-6)
    p[..., :2] = (p[..., :2] - mini) * ech
    aire = (p[:, 1, 0] - p[:, 0, 0]) * (p[:, 2, 1] - p[:, 0, 1]) - (p[:, 2, 0] - p[:, 0, 0]) * (p[:, 1, 1] - p[:, 0, 1])
    fond = np.full((grille, grille), -np.inf)
    qui = np.full((grille, grille), -1)
    for i in np.flatnonzero(np.abs(aire) > 1e-6):
        a, b, c = p[i]
        x0, y0 = np.maximum(np.ceil(p[i, :, :2].min(0)), 0).astype(int)
        x1, y1 = np.minimum(np.floor(p[i, :, :2].max(0)), grille - 1).astype(int)
        if x1 < x0 or y1 < y0:
            continue
        X, Y = np.meshgrid(np.arange(x0, x1 + 1), np.arange(y0, y1 + 1))
        w1 = ((X - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (Y - a[1])) / aire[i]
        w2 = ((b[0] - a[0]) * (Y - a[1]) - (X - a[0]) * (b[1] - a[1])) / aire[i]
        dedans = (w1 >= 0) & (w2 >= 0) & (w1 + w2 <= 1)
        prof = a[2] + w1 * (b[2] - a[2]) + w2 * (c[2] - a[2])
        # À égalité de profondeur, la face vue de devant gagne : deux faces dos à dos ne sont pas un trou.
        z = fond[y0:y1 + 1, x0:x1 + 1]
        q = qui[y0:y1 + 1, x0:x1 + 1]
        gagne = dedans & (prof > z + (-1e-4 if aire[i] > 0 else 1e-4))
        z[gagne] = prof[gagne]
        q[gagne] = i
    vus = qui[qui >= 0]
    perces = vus[aire[vus] < 0]
    return np.bincount(piece[perces], minlength=piece.max() + 1), len(vus)


def main():
    getattr(sys.stdout, "reconfigure", lambda **_: None)(encoding="utf-8")
    ap = argparse.ArgumentParser()
    ap.add_argument("fichiers", nargs="+")
    ap.add_argument("--seuil", type=float, default=0.4)
    ap.add_argument("--grille", type=int, default=160)
    ap.add_argument("--detail", action="store_true")
    ap.add_argument("--sans-dessous", action="store_true", help="ignore les vues par en dessous (monstre ou meuble posé au sol)")
    o = ap.parse_args()
    mauvais = 0
    for f in o.fichiers:
        obs = objets(f)
        print(f"== {f} : {len(obs)} objets")
        for nom, pieces in sorted(obs.items()):
            tri = np.concatenate([t for _, t in pieces])
            piece = np.concatenate([np.full(len(t), i) for i, (_, t) in enumerate(pieces)])
            pire, vue, total = 0.0, None, np.zeros(len(pieces))
            for cle, d in vues():
                if o.sans_dessous and cle[1] < 0:
                    continue
                n, vus = regarder(tri, piece, d, o.grille)
                taux = 100 * n.sum() / max(vus, 1)
                total += np.pad(n, (0, len(pieces) - len(n)))
                if taux > pire:
                    pire, vue = taux, cle
            if pire > o.seuil:
                mauvais += 1
                coupables = ", ".join(f"{pieces[i][0].split('__', 1)[-1]} ({int(total[i])})" for i in np.argsort(-total)[:5] if total[i] > 0)
                print(f"  PERCÉ {pire:5.1f} % {nom} (vue {vue}) : {coupables}")
            elif o.detail:
                print(f"  ok    {pire:5.1f} % {nom}")
    print(f"{mauvais} objet(s) au-dessus de {o.seuil} %")
    return 1 if mauvais else 0


if __name__ == "__main__":
    sys.exit(main())
