"""Construit les lots de l'agent bestiaire_b (mêmes sorties que construire.py : GLB + JSON lus par generer_donnees.py).
  bash tools/verrou_blender.sh "<blender.exe>" -b --python art/blender/monstres_v2/construire_b.py -- --ids a,b        (aperçu 3 vues)
  ... -- --lot lot_b_01                                                                                        (GLB, JSON, planche)
Aperçu : art/preview/monstres_v2/b/<id>.png (3/4 avant, face, profil, silhouette)."""
import importlib
import json
import math
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import bpy  # noqa: E402
from mathutils import Vector as V  # noqa: E402

import bestiaire_lu  # noqa: E402
import especes_b  # noqa: E402
import noyau  # noqa: E402
from sculpture_b import Sculpture  # noqa: E402

RACINE = bestiaire_lu.RACINE
EXPORT = os.path.join(RACINE, "art", "export", "monstres_v2")
PREVIEW = os.path.join(RACINE, "art", "preview", "monstres_v2")
MAX_PIECES, MAX_TRIS, MAX_TRIS_BOSS, MIN_TRIS = 30, 3000, 5000, 1300


def catalogue_morphos():
    texte = open(os.path.join(RACINE, "src", "shared", "data", "monstres", "catalogue.lua"), encoding="utf-8").read()
    return dict(re.findall(r'^\t(\w+) = \{.*?morphotype = "(\w+)"', texte, re.S | re.M))


def fiches():
    tout = {}
    for z in bestiaire_lu.lire_zones():
        for genre in ("species", "bosses"):
            for s in z.get(genre) or []:
                tout[s["id"]] = dict(s, boss=genre == "bosses", region=z.get("region"))
    return tout


def fabriquer(spec, morpho, squelettes):
    ident = spec["id"]
    famille, module = especes_b.ESPECES[ident]
    m = Sculpture(ident, morpho, spec["size"], boss=spec["boss"])
    getattr(importlib.import_module(module), ident)(m)
    print(f"[{ident}] {m.fermer()} bouts ouverts bouchés")
    k = m.normaliser()
    manque = [j for j, _ in squelettes[morpho] if j not in m.pivots]
    assert not manque, f"{ident}: pivots manquants {manque}"
    connus = {j for j, _ in squelettes[morpho]}
    arts = {a for a, _ in m.groupes}
    assert arts <= connus, f"{ident}: articulations inconnues {arts - connus}"
    racine, pieces = m.construire_objets()
    tris = sum(p["tris"] for p in pieces.values())
    bas = min(p["centre"][2] - p["taille"][2] / 2 for p in pieces.values())
    haut = max(p["centre"][2] + p["taille"][2] / 2 for p in pieces.values())
    largeur = 2 * max(abs(p["centre"][i]) + p["taille"][i] / 2 for p in pieces.values() for i in (0, 1))
    parties = {}
    for p in pieces.values():
        parties.setdefault(p["articulation"], {})[p["role"]] = p["centre"]
    limite = MAX_TRIS_BOSS if spec["boss"] else MAX_TRIS
    avert = []
    if len(pieces) > MAX_PIECES:
        avert.append(f"{len(pieces)} pièces > {MAX_PIECES}")
    if not MIN_TRIS <= tris <= limite:
        avert.append(f"{tris} triangles hors {MIN_TRIS}-{limite}")
    roles = {r: d for r, d in m.roles.items() if any(p["role"] == r for p in pieces.values())}
    return racine, {
        "id": ident, "nom": spec["name"], "region": spec["region"], "boss": spec["boss"], "sous_famille": famille, "morphotype": morpho,
        "taille_bestiaire": spec["size"], "hauteur": round(haut - bas, 3), "bas": round(bas, 4), "largeur": round(largeur, 3),
        "echelle_appliquee": round(k, 4), "finesse": 1.0, "triangles": tris, "pieces": len(pieces),
        "pivots": {n: [round(x, 4) for x in v] for n, v in sorted(m.pivots.items())}, "roles": roles, "parties": parties,
        "maillages": pieces, "avertissements": avert}


def decor():
    s = bpy.context.scene
    s.render.engine = "CYCLES"
    s.cycles.device = "CPU"
    s.cycles.samples, s.cycles.max_bounces, s.cycles.use_denoising = 24, 3, False
    s.view_settings.view_transform = "Standard"
    w = bpy.data.worlds.new("ciel")
    w.use_nodes = True
    f = w.node_tree.nodes["Background"]
    f.inputs["Color"].default_value, f.inputs["Strength"].default_value = (0.62, 0.74, 0.88, 1), 0.95
    s.world = w
    me = bpy.data.meshes.new("sol")
    me.from_pydata([(-500, -500, 0), (500, -500, 0), (500, 500, 0), (-500, 500, 0)], [], [(0, 1, 2, 3)])
    me.materials.append(noyau.materiau("sol", (112, 118, 142)))
    s.collection.objects.link(bpy.data.objects.new("sol", me))
    soleil = bpy.data.objects.new("soleil", bpy.data.lights.new("soleil", "SUN"))
    soleil.data.energy, soleil.data.angle = 2.9, math.radians(8)
    soleil.rotation_euler = (math.radians(42), 0, math.radians(-38))
    s.collection.objects.link(soleil)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    cam.data.type = "ORTHO"
    cam.data.clip_end = 2000
    s.collection.objects.link(cam)
    s.camera = cam
    return cam


def copie(racine, x, rot, y=0.0):
    r = bpy.data.objects.new("vue", None)
    r.location, r.rotation_euler = (x, y, 0), (0, 0, math.radians(rot))
    bpy.context.scene.collection.objects.link(r)
    for o in racine.children:
        c = o.copy()
        c.parent = r
        c.hide_render = False
        bpy.context.scene.collection.objects.link(c)
    return r


def effacer(r):
    for c in list(r.children):
        bpy.data.objects.remove(c)
    bpy.data.objects.remove(r)


def boite(r):
    bpy.context.view_layer.update()
    pts = [o.matrix_world @ v.co for o in r.children for v in o.data.vertices]
    return [min(p[i] for p in pts) for i in range(3)], [max(p[i] for p in pts) for i in range(3)]


def rendre(cam, racine, chemin, angles, px_haut, marge=1.12, elev=12):
    """Vues côte à côte, cadrage exact, une seule image."""
    vues, x = [], 0.0
    for a in angles:
        r = copie(racine, 0, a)
        mn, mx = boite(r)
        r.location.x = x - mn[0]
        x += mx[0] - mn[0] + 0.12 * (mx[2] - mn[2])
        vues.append(r)
    mn, mx = zip(*[boite(r) for r in vues])
    x0, x1 = min(m[0] for m in mn), max(m[0] for m in mx)
    e = math.radians(elev)
    zs = [c * math.sin(e) + z * math.cos(e) for a, b in zip(mn, mx) for c in (a[1], b[1]) for z in (a[2], b[2])]
    larg, haut = (x1 - x0) * marge, (max(zs) - min(zs)) * marge
    s = bpy.context.scene
    s.render.resolution_y = px_haut
    s.render.resolution_x = min(1900, int(px_haut * larg / haut))
    cam.data.ortho_scale = max(larg, haut)
    milieu = (max(zs) + min(zs)) / 2
    d = 300
    cam.location = ((x0 + x1) / 2, -d * math.cos(e) - milieu * math.sin(e), d * math.sin(e) + milieu * math.cos(e))
    cam.rotation_euler = (math.radians(90 - elev), 0, 0)
    s.render.filepath = chemin
    bpy.ops.render.render(write_still=True)
    for r in vues:
        effacer(r)


def main():
    a = sys.argv[sys.argv.index("--") + 1:]
    lot = a[a.index("--lot") + 1] if "--lot" in a else None
    sans_rendu = "--sans-rendu" in a
    ids = especes_b.LOTS[lot] if lot else a[a.index("--ids") + 1].split(",")
    angles = [float(v) for v in a[a.index("--angles") + 1].split(",")] if "--angles" in a else [32, 0, 90]
    px = int(a[a.index("--px") + 1]) if "--px" in a else 560
    bpy.ops.wm.read_factory_settings(use_empty=True)
    squelettes = json.load(open(os.path.join(RACINE, "tools", "monstres", "squelettes.json"), encoding="utf-8"))
    tout, morphos = fiches(), catalogue_morphos()
    if "--morpho" in a:                                  # essai avant la mise à jour du catalogue
        morphos.update({i: a[a.index("--morpho") + 1] for i in ids})
    racines, entrees = [], []
    for i in ids:
        r, e = fabriquer(tout[i], morphos[i], squelettes)
        racines.append(r)
        entrees.append(e)
        print(f"[{i}] {e['morphotype']} h={e['hauteur']}/{e['taille_bestiaire']} l={e['largeur']} tris={e['triangles']} pièces={e['pieces']} {e['avertissements']}")
    if lot:
        bpy.ops.object.select_all(action="DESELECT")
        for r in racines:
            r.select_set(True)
            for c in r.children:
                c.select_set(True)
        chemin = os.path.join(EXPORT, lot + ".glb")
        bpy.ops.export_scene.gltf(filepath=chemin, export_format="GLB", use_selection=True, export_apply=True)
        with open(os.path.join(EXPORT, lot + ".json"), "w", encoding="utf-8") as f:
            json.dump({"lot": lot, "glb": lot + ".glb", "octets": os.path.getsize(chemin), "especes": entrees}, f, ensure_ascii=False, indent=1)
        print("GLB", os.path.getsize(chemin), "octets")
    if sans_rendu:
        return
    cam = decor()
    for r in racines:
        for c in r.children:
            c.hide_render = True
    os.makedirs(os.path.join(PREVIEW, "b"), exist_ok=True)
    for r, e in zip(racines, entrees):
        if lot:
            rendre(cam, r, os.path.join(PREVIEW, "b", e["id"] + "_34.png"), [32], 480)
        else:
            rendre(cam, r, os.path.join(PREVIEW, "b", e["id"] + ".png"), angles, px)


main()
