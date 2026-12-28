"""Contrôle des livraisons de mareval_ville, sans Blender : python3 -I art/blender/carte/mareval_ville_controle.py

Pièces, triangles, fondations, vantaux, portes libres (4 x 8 studs, matière et collisions) et marche simulée (celle de cote_port)
de la rue jusqu'aux points « marche » et « pnj » des modèles visitables. Code 1 s'il reste une erreur.
"""
import json
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import cote_port_controle as C  # noqa: E402

DOS = os.path.join(C.ART, "export", "carte", "mareval_ville")


def pleine(c, p):
    a, q = math.radians(c["rot_z"]), math.radians(c["pente"])
    d = [p[i] - c["centre"][i] for i in range(3)]
    x, y = d[0] * math.cos(a) + d[1] * math.sin(a), -d[0] * math.sin(a) + d[1] * math.cos(a)
    y, z = y * math.cos(q) + d[2] * math.sin(q), -y * math.sin(q) + d[2] * math.cos(q)
    return all(abs(v) < t / 2 - 0.02 for v, t in zip((x, y, z), c["taille"]))


def dans_porte(G, p, rng):
    """Nombre de points de matière dans le volume 4 x 8 de l'embrasure (échantillonnage des triangles)."""
    n = 0
    for nom, (v, ix) in G.items():
        for i in range(0, len(ix), 3):
            A, B_, C_ = v[ix[i]], v[ix[i + 1]], v[ix[i + 2]]
            for _ in range(int(C.aire(A, B_, C_) / 0.09) + 1):
                s, t = rng.random(), rng.random()
                if s + t > 1:
                    s, t = 1 - s, 1 - t
                q = [A[k] + s * (B_[k] - A[k]) + t * (C_[k] - A[k]) - p[k] for k in range(3)]
                n += abs(q[0]) < 2 and -2 < q[1] < 3 and 0.6 < q[2] < 8
    return n


def main():
    d = json.load(open(os.path.join(DOS, "manifeste.json"), encoding="utf-8"))["modeles"]
    tous = {m["nom"]: m for m in d}
    err, rng, sens, tot, lod = [], random.Random(1), [], 0, 0
    for m in d:
        nom = m["nom"]
        G = C.lire(os.path.join(DOS, m["fichier"]))
        tr = {k: len(i) // 3 for k, (_, i) in G.items()}
        tot += sum(tr.values())
        if max(tr.values()) > 10000 or len(tr) > (6 if m["categorie"] == "maison" else 8):
            err.append(f"{nom} : {len(tr)} pièces {tr}")
        for q in m.get("lod", []):
            if not os.path.exists(os.path.join(DOS, q["fichier"])):
                err.append(f"{q['fichier']} absent")
        if m["categorie"] in ("maison", "lieu"):
            if m["emprise"]["z"][0] > -2.9:
                err.append(f"{nom} : fondation à {m['emprise']['z'][0]}")
            if m["categorie"] == "maison" and not m.get("lod"):
                err.append(f"{nom} : sans LOD")
        for p in m.get("portes", []):
            if not os.path.exists(os.path.join(DOS, p["vantail"])):
                err.append(f"{nom} : vantail absent")
            if p["largeur"] < 6 or p["hauteur"] < 9:
                err.append(f"{nom} : porte {p['largeur']} x {p['hauteur']}")
        if m["categorie"] == "interieur" or not m.get("visitable"):
            continue
        i = tous.get(m.get("interieur"), {})
        boites = m["collisions"] + i.get("collisions", [])
        G2 = C.lire(os.path.join(DOS, i["fichier"])) if i else {}
        for p in m.get("portes", []):
            x, y, z = p["position"]
            bouche = [(dx, dy, dz) for dx in (-1.9, -1, 0, 1, 1.9) for dy in (-2, -1, 0, 0.5, 1, 2, 3) for dz in (0.6, 2, 4, 6, 7.9)
                      if any(pleine(c, (x + dx, y + dy, z + dz)) for c in boites)]
            if bouche:
                err.append(f"{nom} : porte bouchée vers {bouche[0]}")
            k = dans_porte(G, p["position"], rng) + dans_porte(G2, p["position"], rng)
            if k:
                err.append(f"{nom} : porte encombrée ({k} points)")
        v = dict(m, collisions=[dict(c, rz=c["rot_z"]) for c in m["collisions"]], porte={"pos": [m["porte"][0], m["porte"][1] - 3, 0]} if "porte" in m else m.get("entree"))
        t = {}
        if i:
            t[m["interieur"]] = dict(i, collisions=[dict(c, rz=c["rot_z"]) for c in i["collisions"]])
        r = C.marche(v, err, t)
        sens.append(f"{nom.replace('mareval_', '')} {r}")
        if not r:
            err.append(f"{nom} : visitable sans point de marche")
    o = sum(os.path.getsize(os.path.join(DOS, f)) for f in os.listdir(DOS)) / 1e6
    print(f"{len(d)} modèles, {tot} triangles (complets), {o:.1f} Mo")
    print("marche :", ", ".join(sens))
    print("\n".join(err) or "aucune erreur")
    sys.exit(bool(err))


main()
