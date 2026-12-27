"""Raccourcit le poteau planté au milieu de la porte de l'auberge (pièce Wood de auberge_lueur_salle) : il devient un
potelet posé sur le linteau. Le fichier d'origine n'est pas touché ; la copie va dans art/export/envoi/pose/.

    python tools/carte/degager_porte.py
"""
import json
import pathlib
import struct

import numpy as np

RACINE = pathlib.Path(__file__).resolve().parents[2]
SOURCE = RACINE / "art/export/carte/val_daube_village/auberge_lueur_salle.glb"
SORTIE = RACINE / "art/export/envoi/pose/auberge_lueur_salle.glb"
PIECE = "Wood"
BAS, HAUT = np.array([-0.6, 0.4, 11.9]), np.array([0.5, 14.1, 13.0])  # studs : boîte qui contient tout le poteau
LINTEAU = 9.6  # stud : nouveau pied


def main():
    d = bytearray(SOURCE.read_bytes())
    n = struct.unpack("<I", d[12:16])[0]
    g, base = json.loads(d[20:20 + n]), 28 + n

    def vue(i, k):
        a = g["accessors"][i]
        v = g["bufferViews"][a["bufferView"]]
        pas = v.get("byteStride", 0) or 4 * k
        assert a["componentType"] == 5126
        return np.ndarray((a["count"], k), "<f4", d, base + v.get("byteOffset", 0) + a.get("byteOffset", 0), (pas, 4))

    noeud = next(x for x in g["nodes"] if x.get("name") == PIECE)
    prim = g["meshes"][noeud["mesh"]]["primitives"][0]
    pos, nor = vue(prim["attributes"]["POSITION"], 3), vue(prim["attributes"]["NORMAL"], 3)
    uv = vue(prim["attributes"]["TEXCOORD_0"], 2) if "TEXCOORD_0" in prim["attributes"] else None
    dedans = np.flatnonzero(((pos > BAS) & (pos < HAUT)).all(1))
    bas = [i for i in dedans if pos[i][1] < 2]
    hauts = [i for i in dedans if pos[i][1] > 12]
    neuf = []
    for i in bas:
        memes = [j for j in hauts if nor[i] @ nor[j] > 0.9]
        j = min(memes or hauts, key=lambda j: np.hypot(*(pos[i] - pos[j])[[0, 2]]))
        t = (LINTEAU - pos[i][1]) / (pos[j][1] - pos[i][1])
        neuf.append((i, pos[i] + (pos[j] - pos[i]) * t, uv[i] + (uv[j] - uv[i]) * t if uv is not None and memes else None))
    for i, p, u in neuf:
        pos[i] = p
        if u is not None:
            uv[i] = u
    SORTIE.parent.mkdir(parents=True, exist_ok=True)
    SORTIE.write_bytes(d)
    print(len(dedans), "sommets,", len(bas), "remontés ->", SORTIE.relative_to(RACINE))


if __name__ == "__main__":
    main()
