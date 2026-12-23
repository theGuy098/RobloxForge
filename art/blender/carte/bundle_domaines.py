"""Fusionne les modeles de decor (hors *_LOD1.glb) de chaque domaine en GLB « lots » (~14 Mo) pour l'upload Roblox.

Usage (Git Bash, depuis la racine du depot) :
    bash tools/blender_run.sh art/blender/carte/bundle_domaines.py -- mobilier
    bash tools/blender_run.sh art/blender/carte/bundle_domaines.py -- tous
    bash tools/blender_run.sh art/blender/carte/bundle_domaines.py -- arbres_a,rochers
Options : --max-mo 14 (taille cible d'un lot, somme des fichiers sources)  --hard-mo 18 (au-dela, le lot est redecoupe).

Sortie : art/export/carte_lots/<domaine>_<NN>.glb, _parts/<domaine>.json et lots.json
(liste de {fichier, domaine, taille_octets, modeles:[noms]}).
Chaque modele est un objet racine `Carte_<nom>` place sur une grille (pas = taille max XY du lot + 5 studs) ;
echelle et orientation inchangees. Materiaux et sous-objets gardent leur nom (suffixes .001 de Blender retires
dans le JSON du GLB) : un mesh par materiau.
"""
import json
import math
import os
import re
import struct
import sys

import bpy

HERE = os.path.dirname(os.path.abspath(__file__))
BLENDER_DIR = os.path.dirname(HERE)
sys.path.insert(0, BLENDER_DIR)
from common import reset  # noqa: E402

ART = os.path.dirname(BLENDER_DIR)
SRC = os.path.join(ART, "export", "carte")
OUT = os.path.join(ART, "export", "carte_lots")
PARTS = os.path.join(OUT, "_parts")
SUFFIX = re.compile(r"\.\d{3}$")


def argv_after_dashes():
    return sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []


def opt(args, name, default):
    if name in args:
        return float(args[args.index(name) + 1])
    return default


def domaines_dispo():
    return sorted(d for d in os.listdir(SRC) if os.path.isfile(os.path.join(SRC, d, "manifeste.json")))


def taille_glb(path):
    """Etendue (x, y, z Blender) d'un GLB via les min/max des accessors POSITION (repli si absent du manifeste)."""
    b = open(path, "rb").read()
    n = struct.unpack("<I", b[12:16])[0]
    g = json.loads(b[20:20 + n])
    lo, hi = [1e9] * 3, [-1e9] * 3
    for me in g.get("meshes", []):
        for pr in me["primitives"]:
            a = g["accessors"][pr["attributes"]["POSITION"]]
            for i in range(3):
                lo[i] = min(lo[i], a["min"][i])
                hi[i] = max(hi[i], a["max"][i])
    ext = [hi[i] - lo[i] for i in range(3)]
    return [ext[0], ext[2], ext[1]]


def lister_modeles(dom):
    man = json.load(open(os.path.join(SRC, dom, "manifeste.json"), encoding="utf-8"))
    tailles = {m["nom"]: m.get("taille") for m in man["modeles"]}
    res = []
    for f in sorted(os.listdir(os.path.join(SRC, dom))):
        if not f.endswith(".glb") or f.endswith("_LOD1.glb"):
            continue
        nom = f[:-4]
        p = os.path.join(SRC, dom, f)
        t = tailles.get(nom)
        if not t:
            t = taille_glb(p)
            print(f"[bundle] {dom}/{nom} absent du manifeste, taille lue dans le GLB")
        res.append({"nom": nom, "path": p, "taille": t, "octets": os.path.getsize(p)})
    return res


def decouper(modeles, max_octets):
    lots, cur, tot = [], [], 0
    for m in modeles:
        if cur and tot + m["octets"] > max_octets:
            lots.append(cur)
            cur, tot = [], 0
        cur.append(m)
        tot += m["octets"]
    if cur:
        lots.append(cur)
    return lots


def importer(m, ox, oy, echecs, dom):
    before = set(bpy.data.objects)
    try:
        bpy.ops.import_scene.gltf(filepath=m["path"])
    except Exception as e:  # noqa: BLE001
        echecs.append({"domaine": dom, "modele": m["nom"], "raison": f"import: {e}"})
        return False
    new = [o for o in bpy.data.objects if o not in before]
    if not new:
        echecs.append({"domaine": dom, "modele": m["nom"], "raison": "aucun objet importe"})
        return False
    tops = [o for o in new if o.parent is None]
    if len(tops) == 1:
        root = tops[0]
    else:
        root = bpy.data.objects.new("tmp_root", None)
        bpy.context.scene.collection.objects.link(root)
        for o in tops:
            o.parent = root
    root.name = f"Carte_{m['nom']}"
    root.location.x += ox
    root.location.y += oy
    return True


def nettoyer_glb(path):
    """Retire les suffixes .001 de Blender sur noeuds, meshes et materiaux (JSON du GLB)."""
    b = bytearray(open(path, "rb").read())
    n = struct.unpack("<I", b[12:16])[0]
    g = json.loads(b[20:20 + n])
    for key in ("nodes", "meshes", "materials"):
        for e in g.get(key, []):
            if "name" in e and not e["name"].startswith("Carte_"):
                e["name"] = SUFFIX.sub("", e["name"])
    js = json.dumps(g, separators=(",", ":")).encode()
    js += b" " * ((4 - len(js) % 4) % 4)
    rest = b[20 + n:]
    out = bytearray(b"glTF") + struct.pack("<II", 2, 12 + 8 + len(js) + len(rest))
    out += struct.pack("<I", len(js)) + b"JSON" + js + rest
    open(path, "wb").write(out)


def ecrire_lot(dom, idx, lot, echecs):
    reset()
    pas = max(max(m["taille"][0], m["taille"][1]) for m in lot) + 5
    cols = max(1, math.ceil(math.sqrt(len(lot))))
    ok = []
    for i, m in enumerate(lot):
        r, c = divmod(i, cols)
        if importer(m, c * pas, -r * pas, echecs, dom):
            ok.append(m["nom"])
    path = os.path.join(OUT, f"{dom}_{idx:02d}.glb")
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_yup=True)
    nettoyer_glb(path)
    return path, ok


def traiter(dom, max_mo, hard_mo):
    modeles = lister_modeles(dom)
    echecs, lots_out = [], []
    file_att = decouper(modeles, int(max_mo * 1048576))
    idx = 1
    while file_att:
        lot = file_att.pop(0)
        path, ok = ecrire_lot(dom, idx, lot, echecs)
        taille = os.path.getsize(path)
        if taille > hard_mo * 1048576 and len(lot) > 1:
            h = len(lot) // 2
            file_att[0:0] = [lot[:h], lot[h:]]
            print(f"[bundle] {dom}_{idx:02d} = {taille/1048576:.1f} Mo > {hard_mo}, redecoupe")
            continue
        lots_out.append({"fichier": os.path.basename(path), "domaine": dom, "taille_octets": taille, "modeles": ok})
        print(f"[bundle] {os.path.basename(path)} {taille/1048576:.1f} Mo, {len(ok)} modeles")
        idx += 1
    os.makedirs(PARTS, exist_ok=True)
    json.dump({"lots": lots_out, "echecs": echecs}, open(os.path.join(PARTS, f"{dom}.json"), "w", encoding="utf-8"), indent=1)


def fusionner():
    lots, echecs = [], []
    for f in sorted(os.listdir(PARTS)):
        d = json.load(open(os.path.join(PARTS, f), encoding="utf-8"))
        lots += d["lots"]
        echecs += d["echecs"]
    json.dump(lots, open(os.path.join(OUT, "lots.json"), "w", encoding="utf-8"), indent=1)
    json.dump(echecs, open(os.path.join(PARTS, "_echecs.json"), "w", encoding="utf-8"), indent=1) if False else None
    print(f"[bundle] lots.json : {len(lots)} lots, {len(echecs)} echecs")


def main():
    args = argv_after_dashes()
    cible = [a for a in args if not a.startswith("--") and not re.fullmatch(r"[\d.]+", a)]
    max_mo, hard_mo = opt(args, "--max-mo", 14), opt(args, "--hard-mo", 18)
    os.makedirs(OUT, exist_ok=True)
    doms = domaines_dispo() if not cible or cible[0] == "tous" else cible[0].split(",")
    for d in doms:
        traiter(d, max_mo, hard_mo)
    fusionner()


main()
