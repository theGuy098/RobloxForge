"""Relit chaque GLB du domaine (Python pur, sans Blender) : python3 art/blender/carte/steppe_desert_controle.py

Vérifie triangles (manifeste, 10 000 par pièce), pièces nommées, taille, base à z = 0 (Y en GLB), poids.
"""
import json
import os
import struct
import sys

DOSSIER = os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))), "export", "carte", "steppe_desert")
PIECES = {"Trunk", "Foliage_A", "Foliage_B", "Foliage_C", "Accent", "Glow", "Wall", "Roof", "Wood", "Stone", "Trim", "Glass",
          "Rock", "RockB", "Sand", "Moss"}


def lire(chemin):
    with open(chemin, "rb") as f:
        d = f.read()
    assert d[:4] == b"glTF", "en-tête GLB absent"
    n = struct.unpack_from("<I", d, 12)[0]
    g = json.loads(d[20:20 + n])
    tri, mn, mx = {}, [1e9] * 3, [-1e9] * 3
    for nd in g["nodes"]:
        assert "scale" not in nd and "rotation" not in nd, "transformation de nœud non appliquée"
        if "mesh" not in nd:
            continue
        nom = nd["name"].split(".")[0]
        for p in g["meshes"][nd["mesh"]]["primitives"]:
            tri[nom] = tri.get(nom, 0) + g["accessors"][p["indices"]]["count"] // 3
            a = g["accessors"][p["attributes"]["POSITION"]]
            t = nd.get("translation", [0, 0, 0])
            mn = [min(mn[i], a["min"][i] + t[i]) for i in range(3)]
            mx = [max(mx[i], a["max"][i] + t[i]) for i in range(3)]
    return tri, mn, mx


def main():
    with open(os.path.join(DOSSIER, "manifeste.json"), encoding="utf-8") as f:
        man = json.load(f)
    erreurs, total, vus = [], 0, set()
    pire_poids, pire_tri = (0, ""), (0, "")
    for m in man["modeles"]:
        for cle, ct in (("fichier", "triangles"), ("lod_fichier", "triangles_lod1"), ("lod2_fichier", "triangles_lod2")):
            if cle not in m:
                continue
            nom = m[cle]
            vus.add(nom)
            chemin = os.path.join(DOSSIER, nom)
            try:
                tri, mn, mx = lire(chemin)
                poids = os.path.getsize(chemin)
                total += poids
                pire_poids = max(pire_poids, (poids, nom))
                somme = sum(tri.values())
                pire_tri = max(pire_tri, (somme, nom))
                assert not set(tri) - PIECES, f"pièces inconnues {set(tri) - PIECES}"
                assert len(tri) <= 6, "plus de 6 pièces"
                assert max(tri.values()) <= 10000, f"pièce trop lourde {tri}"
                assert somme == m[ct]["total"], f"triangles {somme} != manifeste {m[ct]['total']}"
                assert poids <= 3.0e6, f"poids {poids}"
                if not m.get("hors_sol"):
                    assert abs(mn[1]) < 0.35, f"base à {mn[1]:.2f}"
                if cle == "fichier":
                    t = [mx[0] - mn[0], mx[2] - mn[2], mx[1] - mn[1]]
                    assert all(abs(t[i] - m["taille"][i]) < 0.6 for i in range(3)), f"taille {t} != {m['taille']}"
            except (AssertionError, OSError, KeyError) as e:
                erreurs.append(f"{nom} : {e}")
    orphelins = {f for f in os.listdir(DOSSIER) if f.endswith(".glb")} - vus
    erreurs += [f"{f} : absent du manifeste" for f in sorted(orphelins)]
    print(f"{len(man['modeles'])} modèles, {len(vus)} GLB, {total / 1e6:.1f} Mo ; plus lourd {pire_poids[1]} "
          f"{pire_poids[0] / 1e6:.2f} Mo ; plus de triangles {pire_tri[1]} {pire_tri[0]}")
    gros = [m["nom"] for m in man["modeles"] if os.path.getsize(os.path.join(DOSSIER, m["fichier"])) > 1.5e6]
    print("GLB au-dessus de 1,5 Mo :", gros or "aucun")
    print("\n".join(erreurs) or "Contrôle : 0 erreur")
    sys.exit(1 if erreurs else 0)


if __name__ == "__main__":
    main()
