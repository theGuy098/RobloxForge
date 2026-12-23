"""Couronne Blanche et Confins Brises : architecture et lieux (chantier couronne_confins).

Usage :
  sh tools/blender/file4.sh art/blender/carte/couronne_confins.py -- --lot vigile
      [--only a,b] [--no-render] [--vue a,b] (gros plans) [--interieur a] [--fast]
Lots : vigile, montee, fonderie, dernier_feu, village. Le manifeste est fusionne a chaque lancement.
"""
import importlib
import json
import math
import os
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.dirname(HERE))
import couronne_confins_lib as L  # noqa: E402
import couronne_confins_rendu as R  # noqa: E402
from common import reset  # noqa: E402
from trees import export_glb, instantiate  # noqa: E402
from archi_b import apply_decimate  # noqa: E402
from couronne_confins_lointain import lointain  # noqa: E402

ART = os.path.dirname(os.path.dirname(HERE))
OUT = os.path.join(ART, "export", "carte", "couronne_confins")
PREV = os.path.join(ART, "preview", "carte")
LOTS = ("vigile", "montee", "fonderie", "dernier_feu", "village")
PART_LIMIT = 10000


COQUES = ("montee_mat_cloches",)


def load(lots):
    for lot in lots:
        if os.path.exists(os.path.join(HERE, f"couronne_confins_{lot}.py")):
            importlib.import_module(f"couronne_confins_{lot}")


def build(d, q=1.0, lod=False):
    m = L.C(d["name"], d["pal"], q, lod)
    d["fn"](m)
    return m, m.finish()


def bbox(parts):
    pts = [v.co for p in parts.values() for v in p.bm.verts]
    return [(min(p[i] for p in pts), max(p[i] for p in pts)) for i in range(3)]


def export(d):
    d.setdefault("lod_coques", d["name"].startswith(COQUES))
    q = 1.0
    while True:
        m, parts = build(d, q)
        tris = {k: p.tris() for k, p in parts.items()}
        if (max(tris.values()) <= PART_LIMIT and sum(tris.values()) <= d["budget"]) or q < 0.55:
            break
        q *= 0.85
        print(f"   budget depasse {sum(tris.values())} {tris} -> q={q:.2f}", flush=True)
    assert len(parts) <= 6, f"{d['name']}: {list(parts)} plus de 6 pieces"
    assert max(tris.values()) <= PART_LIMIT and sum(tris.values()) <= d["budget"], f"{d['name']}: budget {tris}"
    box = bbox(parts)
    colors = {k: list(p.rgb) for k, p in parts.items()}
    total = sum(tris.values())
    reset()
    instantiate(parts, d["name"])
    export_glb(os.path.join(OUT, d["name"] + ".glb"))
    _, lp = build(d, 0.3, lod=True)
    ltot = sum(p.tris() for p in lp.values())
    if d.get("lod_coques"):  # pieces fines : la decimation les trouerait, on prend les enveloppes
        lp = lointain(lp, int(total * 0.3))
        ltris = {k: p.tris() for k, p in lp.items()}
        reset()
        instantiate(lp, d["name"])
    else:
        reset()
        root = instantiate(lp, d["name"])
        ratio = min(1.0, 0.3 * total / max(ltot, 1))
        ltris = apply_decimate(root, ratio) if ratio < 0.97 else {o.name: len(o.data.polygons) for o in root.children}
    export_glb(os.path.join(OUT, d["name"] + "_LOD1.glb"))
    _, lp = build(d, 0.3, lod=True)
    far = lointain(lp, max(int(total * 0.055), 150))
    l2 = {k: p.tris() for k, p in far.items()}
    reset()
    instantiate(far, d["name"])
    export_glb(os.path.join(OUT, d["name"] + "_LOD2.glb"))
    e = dict(nom=d["name"], lot=d["lot"], type=d["typ"], visitable=d["visit"],
             fichier=d["name"] + ".glb", lod_fichier=d["name"] + "_LOD1.glb",
             triangles=dict(total=total, **tris), triangles_lod1=dict(total=sum(ltris.values()), **ltris),
             taille=[round(b - a, 1) for a, b in box], emprise=dict(x=[round(v, 1) for v in box[0]], y=[round(v, 1) for v in box[1]], z=[round(v, 2) for v in box[2]]),
             lod2_fichier=d["name"] + "_LOD2.glb", triangles_lod2=dict(total=sum(l2.values()), **l2), facade="-Y",
             couleurs_defaut=colors, biomes=d["biomes"], notes=d["notes"], budget=d["budget"])
    if m.porte:
        e["porte"] = m.porte
    if m.cols:
        e["collisions"] = m.cols
    if m.pts:
        e["points"] = m.pts
    return e


def manifest(entries):
    path = os.path.join(OUT, "manifeste.json")
    old = {}
    if os.path.exists(path):
        with open(path, encoding="utf-8") as f:
            old = {e["nom"]: e for e in json.load(f)["modeles"]}
    for e in entries:
        old[e["nom"]] = e
    data = dict(version=1, domaine="couronne_confins",
                unite="1 unite = 1 stud, origine au centre de la base (z = 0), Z haut dans Blender (GLB : Y haut). "
                      "Coordonnees de porte, collisions et points en repere Blender : Roblox = (x, z, -y). Facade vers -Y.",
                pieces=dict(Stone="pierre (Slate ou Cobblestone ; Marble au Village arrete)", Wood="bois (WoodPlanks)",
                            Trim="ardoise et fer (Slate)", Snow="neige, linge, os ou toile selon le modele (voir couleurs)",
                            Accent="peinture, tissu, or mat", Glow="lumiere (Neon)", Glass="eau, glace, verre"),
                modeles=[old[k] for k in sorted(old, key=lambda n: (LOTS.index(old[n]["lot"]), n))])
    lines = json.dumps(data, ensure_ascii=False, indent=1)
    with open(path, "w", encoding="utf-8") as f:
        f.write(lines)


def main():
    a = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []

    def val(n, d=None):
        return a[a.index(n) + 1] if n in a else d
    lot = val("--lot")
    fast = "--fast" in a
    load(LOTS if lot is None else [lot])
    os.makedirs(OUT, exist_ok=True)
    sel = [d for d in L.MODELS if lot is None or d["lot"] == lot]
    t0 = time.time()
    if "--oeil" in a:
        for name in val("--oeil").split(","):
            d = next(x for x in L.MODELS if x["name"] == name)
            m, parts = build(d)
            R.eye(parts, os.path.join(os.environ.get("CC_TMP", "/tmp"), f"{name}_oeil.png"), m.porte, m.pts)
        return
    if "--vue" in a or "--interieur" in a:
        for name in val("--vue", val("--interieur", "")).split(","):
            d = next(x for x in L.MODELS if x["name"] == name)
            tmp = os.environ.get("CC_TMP", "/tmp")
            R.closeup(build(d)[1], os.path.join(tmp, f"{name}{'_int' if '--interieur' in a else ''}.png"),
                      interior="--interieur" in a, night="--nuit" in a)
        return
    only = set(val("--only", "").split(",")) - {""}
    entries = []
    if "--no-export" not in a:
        for d in sel:
            if only and d["name"] not in only:
                continue
            e = export(d)
            entries.append(e)
            print(f"{d['name']:30s} {e['triangles']['total']:6d} tris  LOD {e['triangles_lod1']['total']:5d}  {e['taille']}", flush=True)
            manifest([e])
    if "--no-render" not in a and lot:
        items = [(d["name"], build(d)[1]) for d in sel]
        R.sheet(items, os.path.join(PREV, f"couronne_confins_{lot}.png"), fast)
    print(f"== {len(entries)} modeles en {time.time() - t0:.0f}s", flush=True)


if __name__ == "__main__":
    main()
