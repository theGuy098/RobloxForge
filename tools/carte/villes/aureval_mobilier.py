"""Fusionne le mobilier de rue d'Auréval en un seul GLB (un envoi au lieu de vingt-huit) et écrit sa fiche.
Noeuds nommés « <modèle>__<pièce> ». Sources : art/export/carte/mobilier. Usage : python tools/carte/villes/aureval_mobilier.py"""
import json, pathlib, struct

RACINE = pathlib.Path(__file__).resolve().parents[3]
SOURCE = RACINE / "art/export/carte/mobilier"
SORTIE = RACINE / "art/export/envoi/aureval"
NOMS = ("porte_ville rempart_droit rempart_tour fontaine_statue fontaine_vasque fontaine_bassin_jets statue_cavalier statue_lion "
        "statue_heros etal_fruits etal_poisson etal_tissus etal_armes etal_herbes etal_boulanger lampadaire_fer lampadaire_double "
        "banc_pierre banc_fer charrette charrette_foin tonneaux_pile caisses_pile arbre_pot arbre_pot_topiaire jardiniere "
        "puits_couvert abreuvoir brasero panneau_route kiosque escalier_monumental").split()
ECART = 60.0  # studs entre deux modèles : l'import garde des pièces séparées et lisibles

fiches = {m["nom"]: m for m in json.loads((SOURCE / "manifeste.json").read_text(encoding="utf8"))["modeles"]}
g = {"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": []}], "nodes": [], "meshes": [], "materials": [], "accessors": [],
     "bufferViews": [], "buffers": [{"byteLength": 0}]}
binaire, fiche = b"", {}
for k, nom in enumerate(NOMS):
    d = (SOURCE / fiches[nom]["fichier"]).read_bytes()
    n = struct.unpack("<I", d[12:16])[0]
    s, b = json.loads(d[20:20 + n]), d[28 + n:]
    binaire += b"\0" * (-len(binaire) % 4)
    base, bv, ac, me, ma = len(binaire), len(g["bufferViews"]), len(g["accessors"]), len(g["meshes"]), len(g["materials"])
    binaire += b[:s["buffers"][0]["byteLength"]]
    g["bufferViews"] += [dict(v, buffer=0, byteOffset=v.get("byteOffset", 0) + base) for v in s["bufferViews"]]
    g["accessors"] += [dict(a, bufferView=a["bufferView"] + bv) for a in s["accessors"]]
    g["materials"] += [{"name": f"{nom}__{m.get('name', i)}", "pbrMetallicRoughness": m.get("pbrMetallicRoughness", {})}
                       for i, m in enumerate(s.get("materials", []))]
    pieces = {}
    for noeud in s["nodes"]:
        if "mesh" not in noeud:
            continue
        assert not any(c in noeud for c in ("rotation", "scale", "matrix")), nom
        m = s["meshes"][noeud["mesh"]]
        piece = noeud["name"].split("__")[-1]
        prims, bas, haut = [], [1e9] * 3, [-1e9] * 3
        for p in m["primitives"]:
            q = {"attributes": {c: i + ac for c, i in p["attributes"].items() if not c.startswith("COLOR")}, "indices": p["indices"] + ac}
            if "material" in p:
                q["material"] = p["material"] + ma
            prims.append(q)
            a = s["accessors"][p["attributes"]["POSITION"]]
            bas, haut = [min(x, y) for x, y in zip(bas, a["min"])], [max(x, y) for x, y in zip(haut, a["max"])]
        t = noeud.get("translation", [0, 0, 0])
        g["meshes"].append({"name": f"{nom}__{piece}", "primitives": prims})
        g["nodes"].append({"name": f"{nom}__{piece}", "mesh": len(g["meshes"]) - 1, "translation": [t[0] + (k % 8) * ECART, t[1], t[2] + (k // 8) * ECART]})
        g["scenes"][0]["nodes"].append(len(g["nodes"]) - 1)
        # Centre dans le repère de pose : l'import fait un demi-tour, x et z changent de signe.
        c = [(x + y) / 2 + o for x, y, o in zip(bas, haut, t)]
        pieces[piece] = {"c": [round(-c[0], 3), round(c[1], 3), round(-c[2], 3)], "couleur": fiches[nom]["couleurs_defaut"].get(piece)}
    fiche[nom] = {"pieces": pieces, "taille": fiches[nom]["taille"], "tris": fiches[nom]["triangles"]["total"]}
g["buffers"][0]["byteLength"] = len(binaire)
j = json.dumps(g, separators=(",", ":")).encode()
j += b" " * (-len(j) % 4)
binaire += b"\0" * (-len(binaire) % 4)
SORTIE.mkdir(parents=True, exist_ok=True)
(SORTIE / "mobilier_aureval.glb").write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(j) + len(binaire)) + struct.pack("<I4s", len(j), b"JSON") + j
                                              + struct.pack("<I4s", len(binaire), b"BIN\0") + binaire)
(SORTIE / "mobilier_aureval.json").write_text(json.dumps(fiche, ensure_ascii=False, indent=1), encoding="utf8", newline="\n")
print(len(NOMS), "modèles,", len(g["nodes"]), "pièces,", sum(f["tris"] for f in fiche.values()), "triangles,", round(len(binaire) / 2**20, 1), "Mo")
print(sorted({p for f in fiche.values() for p in f["pieces"]}), [n for n, f in fiche.items() if any(p["couleur"] is None for p in f["pieces"].values())])
