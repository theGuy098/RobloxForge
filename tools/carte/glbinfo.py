"""Lecture minimale d'un GLB (stdlib seule) : triangles, boîte englobante en studs, pièces, noms de nœuds."""
import json
import struct


def lire_json(donnees):
    if donnees[:4] != b"glTF":
        return None
    longueur, = struct.unpack_from("<I", donnees, 12)
    typ, = struct.unpack_from("<I", donnees, 16)
    if typ != 0x4E4F534A:
        return None
    return json.loads(donnees[20:20 + longueur].decode("utf-8", "replace"))


def _mat(n):
    import numpy as np
    if "matrix" in n:
        return np.array(n["matrix"], dtype=float).reshape(4, 4).T
    t = n.get("translation", [0, 0, 0]); q = n.get("rotation", [0, 0, 0, 1]); s = n.get("scale", [1, 1, 1])
    x, y, z, w = q
    r = np.array([[1-2*(y*y+z*z), 2*(x*y-z*w), 2*(x*z+y*w)],
                  [2*(x*y+z*w), 1-2*(x*x+z*z), 2*(y*z-x*w)],
                  [2*(x*z-y*w), 2*(y*z+x*w), 1-2*(x*x+y*y)]])
    m = np.eye(4); m[:3, :3] = r * np.array(s); m[:3, 3] = t
    return m


def resume(j, studs_par_metre=1.0):
    """Renvoie dict global + 'racines' : une entrée par nœud racine de la scène (un lot = plusieurs modèles)."""
    import numpy as np
    if not j:
        return None
    acc = j.get("accessors", []); meshes = j.get("meshes", []); nodes = j.get("nodes", [])
    scene = j.get("scenes", [{}])[j.get("scene", 0)] if j.get("scenes") else {}
    racines = scene.get("nodes", list(range(len(nodes))))
    vu = set()

    def une(r):
        st = {"tris": 0, "pieces": 0, "mn": np.array([1e18] * 3), "mx": np.array([-1e18] * 3)}

        def descend(i, parent):
            if i in vu:
                return
            vu.add(i)
            n = nodes[i]; m = parent @ _mat(n)
            if "mesh" in n:
                st["pieces"] += 1
                for p in meshes[n["mesh"]].get("primitives", []):
                    if p.get("mode", 4) != 4:
                        continue
                    at = p.get("attributes", {})
                    if "indices" in p:
                        st["tris"] += acc[p["indices"]]["count"] // 3
                    elif "POSITION" in at:
                        st["tris"] += acc[at["POSITION"]]["count"] // 3
                    a = acc[at["POSITION"]] if "POSITION" in at else None
                    if a and "min" in a and "max" in a:
                        lo, hi = a["min"], a["max"]
                        for cx in (lo[0], hi[0]):
                            for cy in (lo[1], hi[1]):
                                for cz in (lo[2], hi[2]):
                                    v = m @ np.array([cx, cy, cz, 1.0])
                                    st["mn"] = np.minimum(st["mn"], v[:3]); st["mx"] = np.maximum(st["mx"], v[:3])
            for c in n.get("children", []):
                descend(c, m)
        descend(r, np.eye(4))
        ok = st["mx"][0] > -1e17
        taille = [round(float(d) * studs_par_metre, 1) for d in (st["mx"] - st["mn"])] if ok else [0, 0, 0]
        return {"nom": nodes[r].get("name", ""), "triangles": int(st["tris"]), "taille": taille, "pieces": st["pieces"]}

    liste = [une(r) for r in racines]
    return {"triangles": sum(x["triangles"] for x in liste), "pieces": sum(x["pieces"] for x in liste),
            "racines": liste, "materiaux": len(j.get("materials", [])), "textures": len(j.get("images", [])),
            "animations": len(j.get("animations", [])), "os": len(j.get("skins", []))}
