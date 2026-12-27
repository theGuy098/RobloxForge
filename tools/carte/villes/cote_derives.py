"""Modèles dérivés pour la Côte : un GLB existant, moins quelques pièces (butte de sable d'exposition, neige, cordages).

    python tools/carte/villes/cote_derives.py     -> art/export/carte/cote_derives/{*.glb, manifeste.json}

Aucune géométrie nouvelle : les pièces gardées sont recopiées à l'octet près.
"""
import json
import pathlib
import struct
import sys

RACINE = pathlib.Path(__file__).resolve().parents[3]
sys.path.insert(0, str(RACINE / "tools/carte"))
import importer_modeles as imp  # noqa: E402

SORTIE = imp.CARTE / "cote_derives"
BOIS, FER = [168, 150, 126], [62, 64, 68]
# nom : (source, pièces retirées, couleurs, collisions gardées, note)
DERIVES = {
    "barque": ("cotes/barque_pecheur_12", {"Sand", "Glow"}, {"Wood": [150, 126, 98], "Trim": FER, "Accent": [150, 92, 78]}, False,
               "Barque de 12 studs, sans sa butte. À flot : base à 1,5 stud sous l'eau."),
    "tonneaux": ("cotes/tonneaux_port", {"Accent"}, {"Wood": [150, 122, 90], "Trim": FER}, False, "Tonneaux sur leur plancher."),
    "caisses": ("cotes/caisses_port", set(), {"Wood": BOIS, "Trim": FER, "Accent": [120, 142, 140], "Wall": [226, 214, 190]}, False,
                "Caisses, filet et sac."),
    "ponton": ("cotes/ponton_droit_16", {"Glow"}, {"Wood": BOIS, "Trim": FER, "Moss": [96, 118, 70]}, False, "Ponton de 16 studs."),
    "escalier": ("couronne_confins/montee_escalier_volee", {"Snow", "Accent"},
                 {"Stone": [226, 216, 196], "Wood": [150, 134, 112], "Trim": FER}, True, "Volée de 10 de large, +9 sur 14, sans neige."),
    "quai_nu": ("cote_port/quai_droit", {"Rope", "Sail", "Moss"}, {"Stone": [240, 231, 210], "Trim": FER, "Wood": [172, 158, 138]}, True,
                "Quai droit sans cordages : deux modules sur trois."),
}


def filtrer(source, retirees):
    d = source.read_bytes()
    n = struct.unpack("<I", d[12:16])[0]
    g, corps = json.loads(d[20:20 + n]), d[28 + n:]
    noeuds = [x for x in g["nodes"] if "mesh" in x and x["name"] not in retirees]
    acc, vues, mailles, sang = {}, [], [], bytearray()

    def acces(i):
        if i not in acc:
            a = dict(g["accessors"][i])
            v = dict(g["bufferViews"][a["bufferView"]])
            deb = v.get("byteOffset", 0)
            morceau = corps[deb:deb + v["byteLength"]]
            while len(sang) % 4:
                sang.append(0)
            v["byteOffset"], v["buffer"] = len(sang), 0
            sang.extend(morceau)
            vues.append(v)
            a["bufferView"] = len(vues) - 1
            acc[i] = (len(acc), a)
        return acc[i][0]

    for x in noeuds:
        m = json.loads(json.dumps(g["meshes"][x["mesh"]]))
        for p in m["primitives"]:
            p["attributes"] = {k: acces(v) for k, v in p["attributes"].items()}
            if "indices" in p:
                p["indices"] = acces(p["indices"])
        mailles.append(m)
        x["mesh"] = len(mailles) - 1
    while len(sang) % 4:
        sang.append(0)
    neuf = {"asset": g["asset"], "scene": 0, "scenes": [{"nodes": list(range(len(noeuds)))}],
            "nodes": [{"name": x["name"], "mesh": x["mesh"]} for x in noeuds], "meshes": mailles,
            "accessors": [a for _, a in sorted(acc.values(), key=lambda t: t[0])], "bufferViews": vues,
            "buffers": [{"byteLength": len(sang)}], **({"materials": g["materials"]} if "materials" in g else {})}
    texte = json.dumps(neuf, separators=(",", ":")).encode()
    texte += b" " * (-len(texte) % 4)
    return (struct.pack("<4sII", b"glTF", 2, 28 + len(texte) + len(sang)) + struct.pack("<I4s", len(texte), b"JSON") + texte
            + struct.pack("<I4s", len(sang), b"BIN\0") + bytes(sang))


def main():
    SORTIE.mkdir(parents=True, exist_ok=True)
    modeles = []
    for nom, (cle, retirees, couleurs, garder, note) in DERIVES.items():
        d, m = next(iter(imp.modeles([cle])))
        (SORTIE / f"{nom}.glb").write_bytes(filtrer(imp.CARTE / d / m["fichier"], retirees))
        pieces, erreurs = imp.pieces_glb(SORTIE / f"{nom}.glb")
        f = {"nom": nom, "source": cle, "fichier": f"{nom}.glb", "couleurs_defaut": couleurs, "notes": note,
             "triangles": {"total": sum(p["triangles"] for p in pieces.values())}}
        if garder:
            f["collisions"] = m["collisions"]
        modeles.append(f)
        print(nom, f["triangles"]["total"], {k: p["triangles"] for k, p in pieces.items()}, erreurs or "")
    imp.ecrire(SORTIE / "manifeste.json", json.dumps({"version": 1, "domaine": "cote_derives", "modeles": modeles},
                                                     ensure_ascii=False, indent=1) + "\n")


if __name__ == "__main__":
    main()
