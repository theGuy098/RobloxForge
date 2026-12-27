"""Bourg de Hautépine : lanceur commun (production, manifeste, collisions, vues, planches). Copie adaptée de val_daube_maisons.py.

Usage (depuis la racine) :
    sh tools/blender/file4.sh art/blender/carte/hautepine.py -- --lot 1 [--only a,b]
    sh tools/blender/file4.sh art/blender/carte/hautepine.py -- --vues a,b [--angles face,arriere,haut,porte,"cam:x;y;z;tx;ty;tz;focale"] [--soir] [--ouvertes]
    sh tools/blender/file4.sh art/blender/carte/hautepine.py -- --planche 1
    python3 art/blender/carte/hautepine_parcours.py [noms]          (embrasures et parcours à pied, sans Blender)
    sh tools/blender/file4.sh tools/blender/controle_studio.py -- hautepine
Les vues relisent les GLB exportés et vont dans le brouillon.
"""
import importlib
import json
import math
import os
import sys
import time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy  # noqa: E402
import numpy as np  # noqa: E402
import hautepine_outils as H  # noqa: E402
import hautepine_socle as O  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402
from mathutils.bvhtree import BVHTree  # noqa: E402

ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []


def opt(n, d=None):
    return ARGS[ARGS.index(n) + 1] if n in ARGS and ARGS.index(n) + 1 < len(ARGS) else d


MODULES = opt("--modules", "hautepine_lot1,hautepine_lot2,hautepine_lot3,hautepine_lot4").split(",")
REGISTRE = []
for n_lot, mod in enumerate(MODULES, 1):
    if os.path.exists(os.path.join(O.ICI, mod + ".py")):
        for r_ in importlib.import_module(mod).MODELES:
            REGISTRE.append(dict(r_, lot=r_.get("lot") or n_lot))
PAR_NOM = {r["nom"]: r for r in REGISTRE}


def arr(v, n=2):
    return [round(float(x), n) for x in v]


def produire(r):
    nom, t = r["nom"], time.time()
    f = os.path.join(O.SORTIE, nom + ".glb")
    m, tri, (mn, mx) = O.exporter(nom, r["fn"], r["teintes"], f)
    tot = sum(tri.values())
    alerte = [k for k, v in tri.items() if v > O.TRI_PIECE] + (["TOTAL"] if tot > r["tri"] else []) + (["PIECES"] if len(tri) > r["pieces"] else [])
    e = dict(nom=nom, groupe=r["groupe"], lot=r["lot"], fichier=nom + ".glb", facade="-Y", metier=r.get("metier"), triangles=dict(total=tot, **tri),
             taille=arr([mx[i] - mn[i] for i in range(3)]), emprise=dict(min=arr(mn), max=arr(mx)),
             couleurs_defaut={k: list(m.mailles[k][3]) for k in tri}, couleurs_moyennes={k: list(m.mailles[k][4]) for k in tri},
             matieres={k: m.mat_piece[k][0] for k in tri}, textures={k: "RF_" + m.mat_piece[k][1] for k in tri if m.mat_piece[k][1]},
             biomes=O.BIOMES, notes=r["notes"])
    if r.get("etat"):
        e["etat"], e["autre_etat"] = r["etat"], r["autre_etat"]
    e["visitable"] = bool(r.get("visitable"))
    if r.get("interieur"):
        e["interieur"] = r["interieur"]
    if m.portes:
        e["porte"], e["portes"] = m.portes[0]["position"], m.portes
    if r.get("sol"):
        a, b, c, d = r["sol"]
        e["emprise_sol"] = dict(min=[a, c], max=[b, d], note="murs seuls ; le reste de l'emprise est du jardin ou des dépendances")
    e["collisions"] = [dict(centre=arr(c), taille=arr(s), rot_z=round(math.degrees(rz) % 360, 2), pente=round(math.degrees(p), 2)) for c, s, rz, p in m.collisions]
    e["points"], e["lumieres"] = m.points, m.lumieres
    fiche = lambda v: dict(couleurs_defaut={k: list(q[3]) for k, q in v.mailles.items()}, matieres={k: v.mat_piece[k][0] for k in v.mailles},
                           textures={k: "RF_" + v.mat_piece[k][1] for k in v.mailles if v.mat_piece[k][1]}, triangles=sum(len(q[1]) for q in v.mailles.values()))
    if r.get("raccords"):
        e["raccords"] = r["raccords"]
    if getattr(m, "raccords", None):
        e["raccords"] = m.raccords
    if getattr(m, "eau", None):
        e["eau"] = m.eau
    for v, info in getattr(m, "mobiles", []):
        O.exporter(v.nom, None, r["teintes"], os.path.join(O.SORTIE, v.nom + ".glb"), modele=v)
        e.setdefault("mobiles", []).append(dict(info, **fiche(v)))
        print("  mobile", v.nom, e["mobiles"][-1]["triangles"], "ouverts", v.ouverts)
    for i in r["lods"]:
        coul = {k: q[3] for k, q in m.mailles.items()}
        fl = f"{nom}_LOD{i}"
        ml, tl, _ = O.exporter(fl, r["fn"], r["teintes"], os.path.join(O.SORTIE, fl + ".glb"), lod=i, plafond=int(tot * (.3 if i == 1 else .05)), couleurs=coul)
        e.setdefault("lods", []).append(dict(fichier=fl + ".glb", niveau=i, triangles=sum(tl.values())))
        print("  ", fl, sum(tl.values()), "ouverts", ml.ouverts)
    for v in m.vantaux:
        O.exporter(v.nom, None, r["teintes"], os.path.join(O.SORTIE, v.nom + ".glb"), modele=v)
        p = next(q for q in m.portes if q["vantail"] == v.nom + ".glb")
        p.update(fiche(v))
    if e["taille"][0] > r["emprise"][0] or e["taille"][1] > r["emprise"][1]:
        alerte.append("EMPRISE")
    print(f"MODELE {nom:28s} {tot:6d} tri {len(tri)}p {os.path.getsize(f) // 1024} Ko {e['taille']} {e['emprise']['min']} "
          f"{time.time() - t:.0f} s {tri} ouverts={m.ouverts} {controler_collisions(m)} {'ALERTE ' + str(alerte) if alerte else ''}", flush=True)
    return e


def controler_collisions(m, tol=1.0, n=1500):
    """Points tirés sur les faces visibles : distance à la boîte la plus proche (traversable si > tol). Points tirés sur les boîtes : distance
    au maillage (mur invisible si > 1,5). Toile, feuilles, paille et flammes ne comptent pas. Les pires zones (cubes de 6 studs) sont affichées."""
    rng = np.random.default_rng(7)
    B = []
    for c, t, rz, p in m.collisions:
        B.append((np.array(c), np.array(t) / 2, np.array(Matrix.Rotation(rz, 3, "Z") @ Matrix.Rotation(p, 3, "X"))))
    if not B:
        return "SANS COLLISION"
    P, T, sol, base = [], [], [], 0
    for k, (V, F, *_) in m.mailles.items():
        P += V
        T += [(a + base, b + base, c + base) for a, b, c in F]
        sol += m.solides[k]
        base += len(V)
    arbre = BVHTree.FromPolygons(P, T)
    P, T = np.array(P), np.array(T)
    a, b, c = P[T[:, 0]], P[T[:, 1]], P[T[:, 2]]
    w = np.linalg.norm(np.cross(b - a, c - a), axis=1) * np.array(sol)
    idx = rng.choice(len(T), n, p=w / w.sum())
    u = rng.random((n, 2))
    u[u.sum(1) > 1] = 1 - u[u.sum(1) > 1]
    Q = a[idx] + (b[idx] - a[idx]) * u[:, :1] + (c[idx] - a[idx]) * u[:, 1:]
    Q = Q[Q[:, 2] > .3]
    d = np.full(len(Q), 1e9)
    for ce, h, R in B:
        d = np.minimum(d, np.linalg.norm(np.maximum(np.abs((Q - ce) @ R) - h, 0), axis=1))
    mal = Q[d > tol]
    S = []
    for ce, h, R in B:
        for ax in range(3):
            k = [i for i in range(3) if i != ax]
            for s in (-1, 1):
                nb = int(min(40, max(4, h[k[0]] * h[k[1]] / 3)))
                q = np.zeros((nb, 3))
                q[:, ax] = s * h[ax]
                q[:, k] = rng.uniform(-1, 1, (nb, 2)) * h[k]
                S.append(ce + q @ R.T)
    S = np.concatenate(S)
    S = S[S[:, 2] > .5]
    dans = np.zeros(len(S), bool)        # flanc enfoui dans une autre boîte : jamais touché par un joueur
    for ce, h, R in B:
        dans |= (np.abs((S - ce) @ R) < h - .02).all(1)
    S = S[~dans]
    inv = S[np.array([(arbre.find_nearest(Vector(q), 6)[3] or 9) for q in S]) > 1.5]
    out = f"| {len(B)} boîtes, traversable {len(mal) / len(Q):.1%}, invisible {len(inv) / len(S):.1%}"
    for nom, Z in (("trav", mal), ("inv", inv)):
        if len(Z):
            g, nb = np.unique((Z // 6).astype(int), axis=0, return_counts=True)
            out += f" {nom}:" + " ".join(f"{tuple(int(x) * 6 + 3 for x in g[i])}x{nb[i]}" for i in np.argsort(-nb)[:4])
    return out


def manifeste(entrees):
    d = O.lire_manifeste()
    anciens = {x["nom"]: x for x in d.get("modeles", [])}
    for e in entrees:
        anciens[e["nom"]] = e
    d = dict(version=1, domaine=O.DOMAINE, hauteur_passerelles=H.PONT, angles="degres", portes="GLB à part : pivot sur l'axe des gonds, au sol ; fermé = rot_z ; ouvert = rot_z + angle_ouvert",
             collisions="boîtes : rot_z autour de Z, puis pente autour de l'axe X local ; aucune ne bouche une porte ouverte", unite="1 unité = 1 stud, Z haut, façade vers -Y, base à z = 0 (GLB : Y haut, façade vers +Z)",
             couleurs="Couleur vue = couleurs_defaut de la pièce x couleur de sommet (COLOR_0, sRGB direct). Sans couleurs de sommet, prendre couleurs_moyennes.",
             textures_source="art/export/carte/val_daube_village/textures et art/export/batiments/textures",
             mobiles="GLB à part : pivot sur l'axe ; `axe` et `vitesse` (tours par minute) dans le repère du modèle ; raccords : position du milieu du bord, au dessus du plancher, `rot_z` = direction de sortie",
             modeles=[anciens[r["nom"]] for r in REGISTRE if r["nom"] in anciens])
    with open(os.path.join(O.SORTIE, "manifeste.json"), "w", encoding="utf-8") as f:
        json.dump(d, f, indent=1, ensure_ascii=False)


# ------------------------------------------------------------------------------------------------- vues, depuis les GLB livrés
def poser_glb(nom, entree, M=None, soir=False):
    avant = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(O.SORTIE, nom + ".glb"))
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


def poser_portes(e, ouvertes=False, soir=False, M=None):
    for p in e.get("portes", []):
        R = Matrix.Translation(p["pivot"]) @ Matrix.Rotation(math.radians(p["rot_z"] + (p["angle_ouvert"] if ouvertes else 0)), 4, "Z")
        poser_glb(p["vantail"][:-4], p, (M or Matrix.Identity(4)) @ R, soir)
    for p in e.get("mobiles", []):
        poser_glb(p["fichier"][:-4], p, (M or Matrix.Identity(4)) @ Matrix.Translation(p["pivot"]) @ Matrix.Rotation(math.radians(p["rot_z"]), 4, "Z"), soir)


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


def vue(nom, ang, ouvertes=False, chemin=None, res=(800, 540), soir=False):
    """Une image d'un modèle livré. ang = nom d'ANGLES, porte, ou cam:x;y;z;tx;ty;tz[;focale]."""
    d = {e["nom"]: e for e in O.lire_manifeste()["modeles"]}
    e = d[nom]
    bpy.ops.wm.read_factory_settings(use_empty=True)
    dedans = "interieur" in nom
    poser_glb(nom, e, None, soir)
    poser_portes(e, ouvertes, soir)
    O.ciel(soir)
    O.sol(rgb=(78, 84, 58))
    mn, mx = Vector(e["emprise"]["min"]), Vector(e["emprise"]["max"])
    mn.z = 0
    c = (mn + mx) / 2
    if ang.startswith("cam:"):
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
        cam = cible + Vector((math.sin(az) * math.cos(el), -math.cos(az) * math.cos(el), math.sin(el))) * R * 1.95 * k
        if ang in ("face", "droit", "autre"):
            cam.z = 8
        foc = 38
        temoin(e["porte"][0] - 2 if e.get("porte") else mn.x, (e["porte"][1] if e.get("porte") else mn.y) - 4)
    if dedans or soir or "--lampes" in ARGS:
        l = [(Vector(q["position"]), q) for q in e["lumieres"]]
        O.lampes(sorted(l, key=lambda q: (q[0] - cam).length), 2.6 if dedans else 1.0, 14)
    if dedans:
        g = opt("--avec") or next((k for k in (e["groupe"],) if k in d), None)
        poser_glb(g, d[g], None, soir)
        poser_portes(d[g], ouvertes, soir)
    O.rendre(chemin or os.path.join(O.BROUILLON, f"{nom}_{ang.split(':')[0]}{opt('--suffixe', '')}.png"), cam, cible, foc, res, 10,
             expo=.3 if soir else .7 if dedans else 0)


def vues():
    for nom in opt("--vues").split(","):
        for i, ang in enumerate((opt("--angles") or "face,arriere,haut").split(",")):
            f = os.path.join(O.BROUILLON, f"{nom}_{ang if ang[:4] != 'cam:' else f'cam{i}'}{opt('--suffixe', '')}.png")
            vue(nom, ang, "--ouvertes" in ARGS, f, (640, 432) if "--petit" in ARGS else (800, 540), "--soir" in ARGS)


def planche(lot):
    import hautepine_planches as P
    P.composer(lot, vue)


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
