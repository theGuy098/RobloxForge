"""Dix-huit maisons de village du Val d'Aube, une par habitant ou par métier, avec leurs versions lointaines et cinq intérieurs.

Usage (depuis la racine) :
    sh tools/blender/file4.sh art/blender/carte/val_daube_maisons.py -- --lot 1 [--only a,b] [--fast]
    sh tools/blender/file4.sh art/blender/carte/val_daube_maisons.py -- --vues a,b [--angles face,arriere,haut,porte,dedans] [--soir]
    sh tools/blender/file4.sh art/blender/carte/val_daube_maisons.py -- --planche 1
    sh tools/blender/file4.sh tools/blender/controle_studio.py -- val_daube_maisons

--fast : sans versions lointaines. Les vues relisent les GLB exportés (ce qu'on regarde est ce qu'on livre) et vont dans le brouillon.
"""
import importlib
import json
import math
import os
import sys
import time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy  # noqa: E402
import val_daube_maisons_outils as O  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

REGISTRE = []
for n_lot in (1, 2, 3):
    if os.path.exists(os.path.join(O.ICI, f"val_daube_maisons_lot{n_lot}.py")):
        for r_ in importlib.import_module(f"val_daube_maisons_lot{n_lot}").MODELES:
            REGISTRE.append(dict(r_, lot=n_lot))
PAR_NOM = {r["nom"]: r for r in REGISTRE}
ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []


def opt(n, d=None):
    return ARGS[ARGS.index(n) + 1] if n in ARGS and ARGS.index(n) + 1 < len(ARGS) else d


def arr(v, n=2):
    return [round(float(x), n) for x in v]


def produire(r):
    nom, t = r["nom"], time.time()
    f = os.path.join(O.SORTIE, nom + ".glb")
    m, tri, (mn, mx) = O.exporter(nom, r["fn"], r["teintes"], f)
    tot = sum(tri.values())
    alerte = [k for k, v in tri.items() if v > O.TRI_PIECE] + (["TOTAL"] if tot > 20000 else []) + (["PIECES"] if len(tri) > 6 else [])
    e = dict(nom=nom, groupe=r["groupe"], lot=r["lot"], fichier=nom + ".glb", facade="-Y", metier=r.get("metier"), triangles=dict(total=tot, **tri),
             taille=arr([mx[i] - mn[i] for i in range(3)]), emprise=dict(min=arr(mn), max=arr(mx)),
             couleurs_defaut={k: list(m.mailles[k][3]) for k in tri}, couleurs_moyennes={k: list(m.mailles[k][4]) for k in tri},
             matieres={k: m.mat_piece[k][0] for k in tri}, textures={k: "RF_" + m.mat_piece[k][1] for k in tri if m.mat_piece[k][1]},
             biomes=O.BIOMES, notes=r["notes"])
    if m.portes:
        e["porte"], e["portes"] = m.portes[0]["position"], m.portes
    if r.get("sol"):
        a, b, c, d = r["sol"]
        e["emprise_sol"] = dict(min=[a, c], max=[b, d], note="murs seuls ; le reste de l'emprise est du jardin ou des dépendances")
    e["collisions"] = [dict(centre=arr(c), taille=arr(s), rot_z=round(rz, 4), pente=round(p, 4)) for c, s, rz, p in m.collisions]
    e["points"], e["lumieres"] = m.points, m.lumieres
    if r["lod"] and "--fast" not in ARGS:
        e["lod"] = []
        for k, part, mini in ((1, .30, 0), (2, .05, 500)):
            g = f"{nom}_LOD{k}.glb"
            _, tl, _ = O.exporter(nom, r["fn"], r["teintes"], os.path.join(O.SORTIE, g), k, max(mini, int(tot * part)), {p: m.mailles[p][3] for p in tri})
            e["lod"].append(dict(fichier=g, triangles=sum(tl.values())))
    print(f"MODELE {nom:32s} {tot:6d} tri {len(tri)}p LOD {[q['triangles'] for q in e.get('lod', [])]} {os.path.getsize(f) // 1024} Ko {e['taille']} "
          f"{time.time() - t:.0f} s {tri} ouverts={m.ouverts} {'ALERTE ' + str(alerte) if alerte else ''}", flush=True)
    return e


def manifeste(entrees):
    d = O.lire_manifeste()
    anciens = {x["nom"]: x for x in d.get("modeles", [])}
    for e in entrees:
        v = anciens.get(e["nom"])
        if v and "lod" not in e and v.get("lod"):
            e["lod"] = v["lod"]
        anciens[e["nom"]] = e
    d = dict(version=1, domaine=O.DOMAINE, unite="1 unité = 1 stud, Z haut, façade vers -Y, base à z = 0 (GLB : Y haut, façade vers +Z)",
             couleurs="Couleur vue = couleurs_defaut de la pièce x couleur de sommet (COLOR_0, sRGB direct). Sans couleurs de sommet, prendre couleurs_moyennes.",
             textures_source="art/export/carte/val_daube_village/textures et art/export/batiments/textures",
             modeles=[anciens[r["nom"]] for r in REGISTRE if r["nom"] in anciens])
    with open(os.path.join(O.SORTIE, "manifeste.json"), "w", encoding="utf-8") as f:
        json.dump(d, f, indent=1, ensure_ascii=False)


# ------------------------------------------------------------------------------------------------- vues, depuis les GLB livrés
def poser_glb(nom, entree, M=None, soir=False, lod=0):
    avant = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(O.SORTIE, nom + (f"_LOD{lod}" if lod else "") + ".glb"))
    objs = [o for o in bpy.data.objects if o not in avant]
    for o in objs:
        if o.type != "MESH":
            if M is not None and not o.parent:
                o.matrix_world = M @ o.matrix_world
            continue
        p = o.name.split(".")[0]
        o.data.color_attributes[0].name = "Color"
        o.data.color_attributes.active_color = o.data.color_attributes[0]
        o.data.materials.clear()
        tex = entree["textures"].get(p)
        o.data.materials.append(O.matiere_blender(p, (tuple(entree["couleurs_defaut"][p]), entree["matieres"][p], tex[3:] if tex else None), soir, True))
        if "--envers" in ARGS:
            _envers(o.data.materials[0])
    if M is not None:
        for o in objs:
            if o.type == "MESH" and not o.parent:
                o.matrix_world = M @ o.matrix_world
    return objs


def _envers(mat):
    if mat.get("envers"):
        return
    mat["envers"] = 1
    n, li = mat.node_tree.nodes, mat.node_tree.links
    out = next(x for x in n if x.type == "OUTPUT_MATERIAL")
    s = out.inputs["Surface"].links[0].from_socket
    g, e, mx = n.new("ShaderNodeNewGeometry"), n.new("ShaderNodeEmission"), n.new("ShaderNodeMixShader")
    e.inputs[0].default_value, e.inputs[1].default_value = (1, 0, 1, 1), 4
    li.new(g.outputs["Backfacing"], mx.inputs[0])
    li.new(s, mx.inputs[1])
    li.new(e.outputs[0], mx.inputs[2])
    li.new(mx.outputs[0], out.inputs["Surface"])


def temoin(x, y, z=0.0):
    """Silhouette de 5 studs pour juger l'échelle."""
    m = O.Modele("temoin", {"_ao": 0})
    m.tour("Accent", [(.5, 0), (.75, 1.6), (.95, 3.4), (.55, 3.9), (.35, 4.0), (.6, 4.3), (.62, 4.8), (.3, 5.2)], 12, x, y, z)
    m.finir()
    O.poser("temoin", O.vers_meshes(m))


ANGLES = dict(face=(-32, 7, 1.05), autre=(38, 9, 1.05), arriere=(152, 14, 1.1), haut=(-28, 42, 1.25), droit=(0, 5, 1.0), loin=(-30, 12, 2.6))


def vues():
    d = {e["nom"]: e for e in O.lire_manifeste()["modeles"]}
    soir = "--soir" in ARGS
    for nom in opt("--vues").split(","):
        e = d[nom]
        for ang in (opt("--angles") or "face,arriere,haut").split(","):
            bpy.ops.wm.read_factory_settings(use_empty=True)
            lod = int(ang[-1]) if ang.startswith("lod") else 0
            poser_glb(nom, e, None, soir, lod)
            O.ciel(soir)
            O.sol()
            mn, mx = Vector(e["emprise"]["min"]), Vector(e["emprise"]["max"])
            c = (mn + mx) / 2
            if ang.startswith("cam:"):                       # cam:x;y;z;tx;ty;tz[;focale]
                v = [float(q) for q in ang[4:].split(";")]
                cam, cible, foc = Vector(v[:3]), Vector(v[3:6]), v[6] if len(v) > 6 else 28
            elif ang == "porte":
                p = Vector(e.get("porte") or (0, mn.y, 0))
                cam, cible, foc = p + Vector((-9, -17, 5.5)), p + Vector((1.5, 2, 6.5)), 30
            else:
                az, el, k = ANGLES.get(ang, ANGLES["face"])
                az, el = math.radians(az), math.radians(el)
                R = max((mx - mn).length * .5, 12)
                cible = Vector((c.x, c.y, (mx.z - mn.z) * .44))
                cam = cible + Vector((math.sin(az) * math.cos(el), -math.cos(az) * math.cos(el), math.sin(el))) * R * 2.45 * k
                if ang in ("face", "droit", "autre"):
                    cam.z = 5.5
                foc = 38
                temoin(e["porte"][0] - 3 if e.get("porte") else mn.x, (e["porte"][1] if e.get("porte") else mn.y) - 2)
            if "interieur" in nom or soir or "--lampes" in ARGS:
                l = [(Vector(q["position"]), q) for q in e["lumieres"]]
                O.lampes(sorted(l, key=lambda q: (q[0] - cam).length), 1.0, 14)
            if "interieur" in nom and e["groupe"] in d:
                poser_glb(e["groupe"], d[e["groupe"]], None, soir)
            O.rendre(os.path.join(O.BROUILLON, f"{nom}_{ang.split(':')[0]}{opt('--suffixe', '')}.png"), cam, cible, foc, (800, 540), 10, expo=.3 if soir else 0)


def planche(lot):
    import val_daube_maisons_planches as P
    P.composer(lot, REGISTRE, poser_glb, opt)


def main():
    if opt("--vues"):
        return vues()
    if opt("--planche"):
        return planche(opt("--planche"))
    seuls = opt("--only").split(",") if opt("--only") else None
    os.makedirs(O.SORTIE, exist_ok=True)
    ent = []
    for r in REGISTRE:
        if (not opt("--lot") or str(r["lot"]) == opt("--lot")) and (not seuls or r["nom"] in seuls or r["groupe"] in seuls):
            ent.append(produire(r))
            manifeste(ent)
    print(f"== {len(ent)} modèles")


main()
