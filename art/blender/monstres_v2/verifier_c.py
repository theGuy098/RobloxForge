"""Contrôle hors Blender d'un lot GLB : normales vers l'extérieur (tous rôles d'une articulation réunis), articulations, budgets.
Usage : python art/blender/monstres_v2/verifier_c.py lot_c_01"""
import json
import os
import struct
import sys

import numpy as np

R = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
nom = sys.argv[1]
d = open(os.path.join(R, "art", "export", "monstres_v2", nom + ".glb"), "rb").read()
n = struct.unpack("<I", d[12:16])[0]
g, b = json.loads(d[20:20 + n]), d[28 + n:]


def acc(i):
    a = g["accessors"][i]
    v = g["bufferViews"][a["bufferView"]]
    t = {5126: "<f4", 5125: "<u4", 5123: "<u2", 5121: "u1"}[a["componentType"]]
    k = {"SCALAR": 1, "VEC3": 3, "VEC2": 2}[a["type"]]
    return np.frombuffer(b, t, a["count"] * k, v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, k)


vol, aretes = {}, {}
for nd in g["nodes"]:
    if "mesh" not in nd:
        continue
    _, _, reste = nd["name"].partition("Monstre_")
    ident, art, role = reste.split("__")
    p = g["meshes"][nd["mesh"]]["primitives"][0]
    P, N, I = acc(p["attributes"]["POSITION"]), acc(p["attributes"]["NORMAL"]), acc(p["indices"]).reshape(-1, 3)
    T = P[I].astype(float)
    nf = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0])
    accord = np.mean(np.einsum("ij,ij->i", nf, N[I[:, 0]]) > 0)
    e = vol.setdefault((ident, art), [0.0, [], 0.0])
    e[0] += np.einsum("ij,ij->i", T[:, 0], np.cross(T[:, 1], T[:, 2])).sum() / 6
    aretes.setdefault((ident, art), []).append(np.round(T, 4))
    e[1].append((role, len(I), round(float(accord), 3)))
mal = [(k, round(v[0], 3)) for k, v in vol.items() if v[0] <= 0]
print("articulations", len(vol), "| volume signé négatif :", mal or "aucun")
print("normales en désaccord :", [(k, r) for k, v in vol.items() for r in v[1] if r[2] < 0.99] or "aucune")

# deux triangles voisins bien orientés parcourent leur arête commune en sens opposés : même sens = face retournée
faux = {}
for k, L in aretes.items():
    vus = {}
    for t in np.concatenate(L):
        q = [tuple(x) for x in t]
        for i in range(3):
            a = (q[i], q[(i + 1) % 3])
            vus[a] = vus.get(a, 0) + 1
    x = sum(1 for (a, b2), c in vus.items() if a != b2 and c > 1 and (b2, a) not in vus)
    if x:
        faux[k] = x
print("arêtes parcourues deux fois dans le même sens :", faux or "aucune")
