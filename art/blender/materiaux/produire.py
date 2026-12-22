"""Produit les modèles et les icônes de tous les matériaux.

Usage (par verrou.sh) : produire.py -- <sortie> [--lot i/n] [--ids a,b] [--sans-icones]
Écrit <sortie>/icones/<id>.png (256 px, fond transparent) et <sortie>/glb/<paquet>.glb (60 matériaux au plus, une
famille ou une zone par paquet ; un nœud vide par matériau, ses parties en dessous). Les fichiers déjà faits sont
gardés : relancer reprend là où le travail s'est arrêté. assembler_planches.py finit le travail.
"""
import glob
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import base
import bpy

C = os.path.join(base.RACINE, "tools/gen/contenu")
PAR_PAQUET, PAS, COLONNES = 60, 4, 10


def materiaux():
    """[(paquet, matériau)] dans un ordre stable."""
    r = []
    lots = {}
    for m in json.load(open(os.path.join(C, "existants.json"), encoding="utf-8")):
        lots.setdefault("famille_" + m["_famille"], []).append(m)
    for f in sorted(glob.glob(os.path.join(C, "monstres/*.json"))):
        lots["creatures_" + os.path.basename(f)[:-5]] = json.load(open(f, encoding="utf-8"))
    for nom, liste in sorted(lots.items()):
        for i, m in enumerate(liste):
            r.append((f"{nom}_{i // PAR_PAQUET + 1:02d}", m))
    return r


def main():
    import formes_mineral, formes_organique, formes_vegetal  # noqa: F401
    a = sys.argv[sys.argv.index("--") + 1:]
    sortie = a[0]
    familles = {e["id"]: e["famille"] for e in json.load(open(os.path.join(C, "inventaire.json"), encoding="utf-8"))}
    charger = json.load

    def avec_famille(f, **k):
        d = charger(f, **k)
        for m in d:
            if isinstance(m, dict) and m.get("id") in familles:
                m["_famille"] = familles[m["id"]]
        return d
    json.load = avec_famille
    tout = materiaux()
    json.load = charger
    paquets = sorted({p for p, _ in tout})
    if "--lot" in a:
        i, n = map(int, a[a.index("--lot") + 1].split("/"))
        paquets = paquets[i - 1::n]
    ids = set(a[a.index("--ids") + 1].split(",")) if "--ids" in a else None
    for d in ("icones", "glb"):
        os.makedirs(os.path.join(sortie, d), exist_ok=True)
    for paquet in paquets:
        liste = [m for p, m in tout if p == paquet and (ids is None or m["id"] in ids)]
        glb = os.path.join(sortie, "glb", paquet + ".glb")
        reste = [m for m in liste if not os.path.exists(os.path.join(sortie, "icones", m["id"] + ".png"))]
        if not liste or (os.path.exists(glb) and not reste):
            continue
        base.common.reset()
        cam = base.studio()
        gardes, infos = [], {}
        for k, m in enumerate(liste):
            objs = base.fabriquer(m)
            if "--sans-icones" not in a and m in reste:
                tmp = os.path.join(sortie, "icones", f".{m['id']}.png")
                base.icone(objs, cam, tmp)
                os.replace(tmp, os.path.join(sortie, "icones", m["id"] + ".png"))
            racine = bpy.data.objects.new(m["id"], None)
            bpy.context.scene.collection.objects.link(racine)
            racine.location = (k % COLONNES * PAS, k // COLONNES * PAS, 0)
            for ob, _ in objs:
                ob.parent = racine
                ob.hide_render = True
            gardes += [racine] + [ob for ob, _ in objs]
            infos[m["id"]] = dict(nom=m["nom"], forme=m["forme"], parties=[i for _, i in objs],
                                  triangles=sum(len(ob.data.polygons) for ob, _ in objs))
        if ids is None:
            bpy.ops.object.select_all(action="DESELECT")
            for ob in gardes:
                ob.hide_render = False
                ob.select_set(True)
            bpy.context.view_layer.update()
            bpy.ops.export_scene.gltf(filepath=glb, export_format="GLB", use_selection=True, export_animations=False,
                                      export_texcoords=False)
            json.dump(infos, open(glb[:-4] + ".json", "w", encoding="utf-8"), ensure_ascii=False)
        print("PAQUET", paquet, len(liste), flush=True)


if __name__ == "__main__":
    main()
