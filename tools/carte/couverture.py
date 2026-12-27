"""Mesure hors de Studio la solidité d'un modèle : part de ses surfaces visibles que les boîtes du manifeste ne couvrent
pas, pièce par pièce, et obstacles laissés dans l'embrasure des portes.

    python tools/carte/couverture.py <domaine/modele> [...]

Même règle que tools/studio/verifier_collisions.luau : depuis 1,5 stud devant une face, un rayon doit rencontrer une
boîte au plus 1 stud derrière elle.
"""
import pathlib
import struct
import sys

import numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import importer_modeles as imp

RECUL, TOLERANCE = 1.5, 1.0  # studs
POINTS = 12_000  # par pièce
PART_MAX = 0.02
TYPES = {5121: np.uint8, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
# Ce qu'on traverse exprès : feuillage, fleurs, flamme, papier, tissu fin.
LIBRES = {"Foliage", "FoliageB", "Fleur", "Glow", "Cloth", "AccentB", "Papier", "Cire", "MossFeuille", "Fanes_feuille"}


def triangles(p):
    """{pièce: triangles (n, 3, 3)} en studs, axes Roblox."""
    d = p.read_bytes()
    n = struct.unpack("<I", d[12:16])[0]
    g, base = imp.lire_glb(p), 28 + n

    def lire(i, k):
        a = g["accessors"][i]
        v, t = g["bufferViews"][a["bufferView"]], np.dtype(TYPES[a["componentType"]])
        return np.ndarray((a["count"], k), t, d, base + v.get("byteOffset", 0) + a.get("byteOffset", 0),
                          (v.get("byteStride", 0) or t.itemsize * k, t.itemsize))

    sortie = {}
    for nd in g["nodes"]:
        if "mesh" in nd:
            liste = []
            for pr in g["meshes"][nd["mesh"]]["primitives"]:
                s = lire(pr["attributes"]["POSITION"], 3).astype(float)
                liste.append(s[lire(pr["indices"], 1).reshape(-1, 3)] if "indices" in pr else s.reshape(-1, 3, 3))
            sortie[nd["name"]] = np.concatenate(liste)
    return sortie


def morceaux(t):
    """Numéro du morceau d'un seul tenant pour chaque triangle."""
    u, inv = np.unique(np.round(t.reshape(-1, 3), 3), axis=0, return_inverse=True)
    q = inv.reshape(-1, 3)
    m = coo_matrix((np.ones(2 * len(q)), (np.r_[q[:, 0], q[:, 1]], np.r_[q[:, 1], q[:, 2]])), shape=(len(u),) * 2)
    return connected_components(m, directed=False)[1][q[:, 0]]


def semer(t, nb, alea):
    n = np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0])
    aire = np.linalg.norm(n, axis=1) / 2
    i = alea.choice(len(t), nb, p=aire / aire.sum())
    r = alea.random((nb, 2))
    r[r.sum(1) > 1] = 1 - r[r.sum(1) > 1]
    p = t[i, 0] + (t[i, 1] - t[i, 0]) * r[:, :1] + (t[i, 2] - t[i, 0]) * r[:, 1:]
    return i, p, n[i] / (2 * aire[i][:, None]), aire


def couvert(p, n, boites):
    """Vrai pour chaque point arrêté par une boîte [centre, taille, rotation, genre]. Une rampe compte pour son plan."""
    ok = np.zeros(len(p), bool)
    for centre, taille, rot, genre in boites:
        o, d = (p + n * RECUL - centre) @ rot, -(n @ rot) * (RECUL + TOLERANCE)
        ici, h = (p - centre) @ rot, taille / 2
        if genre == "rampe":  # coin : plein sous le plan qui monte vers +Z
            sous = ici[:, 1] <= ici[:, 2] / h[2] * h[1] + 1
            ok |= sous & (np.abs(ici) <= h + 1).all(1)
            continue
        with np.errstate(divide="ignore", invalid="ignore"):
            a, b = (-h - o) / d, (h - o) / d
        a, b = np.where(np.isnan(a), -np.inf, a), np.where(np.isnan(b), np.inf, b)
        lo, hi = np.minimum(a, b).max(1), np.maximum(a, b).min(1)
        ok |= ((lo <= hi) & (hi >= 0) & (lo <= 1)) | (np.abs(ici) <= h + 0.05).all(1)
    return ok


def portes(m):
    x = m.get("portes") or m.get("porte") or []
    return [x] if isinstance(x, dict) else [q for q in x if isinstance(q, dict)]


def volume_porte(domaine, porte):
    """[centre, demi-tailles, rotation] du passage d'un joueur (3 studs de large, 6 de haut) à travers l'embrasure."""
    rot = imp.REPERE @ imp.rot_z(imp.math.radians(porte.get("rot_z", 0))) @ imp.REPERE.T
    x, y, _ = porte["position"]
    px, py, pz = porte["pivot"]
    # Milieu de l'embrasure : le point « devant la porte » ramené sur le plan des gonds.
    axe = imp.rot_z(imp.math.radians(porte.get("rot_z", 0))) @ np.array([1.0, 0, 0])
    milieu = np.array([px, py, 0]) + axe * float(np.dot(np.array([x - px, y - py, 0]), axe))
    return imp.versroblox([*milieu[:2], pz + 1.2 + 3]), np.array([1.5, 3.0, 2.0]), rot


def traverse(boite, volume):
    """Une boîte entre-t-elle dans le volume ? (axes séparateurs des deux repères : suffisant ici)"""
    (c, t, r, _), (vc, vh, vr) = boite, volume
    d = vc - c
    for a in (*r.T, *vr.T):
        if abs(d @ a) > np.abs(a @ r) @ (t / 2) + np.abs(a @ vr) @ vh:
            return False
    return True


def bilan(domaine, m, boites, alea=None):
    """{pièce: (part non couverte, triangles, points découverts, numéro du morceau de chaque point)}."""
    alea, sortie = alea or np.random.default_rng(3), {}
    for k, t in triangles(imp.CARTE / domaine / m["fichier"]).items():
        i, p, n, _ = semer(t, POINTS, alea)
        vus = p[:, 1] > 0  # le reste est enterré
        ok = couvert(p, n, boites) | ~vus
        sortie[k] = ((~ok).sum() / max(vus.sum(), 1), len(t), p[~ok], morceaux(t)[i[~ok]])
    return sortie


def main():
    sys.stdout.reconfigure(encoding="utf-8")
    for domaine, m in imp.modeles(sys.argv[1:]):
        boites = imp.boites(domaine, m)
        for pere in imp.manifeste(domaine)["modeles"]:
            if pere["nom"] == m.get("groupe") != m["nom"]:
                boites += imp.boites(domaine, pere)
        r = bilan(domaine, m, boites)
        print(f"{m['nom']} : {len(boites)} boîtes ; " + ", ".join(
            f"{k} {100 * x[0]:.1f} %" + (" (libre)" if k in LIBRES else "") for k, x in r.items() if x[0] > PART_MAX))
        for q in portes(m):
            if q.get("pivot"):
                v = volume_porte(domaine, q)
                genes = [b[0].round(1).tolist() + b[1].round(1).tolist() for b in boites if traverse(b, v)]
                print(f"   porte {q['nom']} : " + (f"BOUCHÉE par {genes}" if genes else "libre"))


if __name__ == "__main__":
    main()
