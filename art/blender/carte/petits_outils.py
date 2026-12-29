"""Outils communs aux petites pièces (cailloux_sols) et aux objets d'histoire (objets_histoire) : roche ébréchée, tubes irréguliers,
peinture des arêtes, export, manifeste, planche. S'appuie sur brechemoulin_outils.py (lu seulement).
"""
import json
import math
import os
import random
import sys

ICI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, ICI)
sys.path.insert(0, os.path.join(os.path.dirname(ICI), "batiments"))
import bpy  # noqa: E402
import bmesh  # noqa: E402
import numpy as np  # noqa: E402
import brechemoulin_outils as B  # noqa: E402
from mathutils import Matrix, Vector, noise  # noqa: E402

O = B.O
RACINE = os.path.dirname(O.ART)
import tempfile  # noqa: E402
import textures as TX2  # noqa: E402
if not os.path.isdir(O.TEX_BATIMENTS):                                  # textures d'aperçu : refabriquées au besoin, hors du dépôt
    O.TEX_BATIMENTS = os.path.join(tempfile.gettempdir(), "rf_textures")
    os.makedirs(O.TEX_BATIMENTS, exist_ok=True)
_matiere = O.matiere_blender


def _matiere_sure(cle, d, soir, sommets=False):
    rgb, rob, tex = d
    if tex and tex not in O.TX.TEXTURES:
        if tex not in TX2.TEXTURES:                                     # texture d'un autre lot : la pierre lisse la remplace à l'image
            tex = "pierre_lisse"
        if not os.path.exists(os.path.join(O.TEX_BATIMENTS, tex + "_hauteur.png")):
            TX2.produire(tex, O.TEX_BATIMENTS)
    return _matiere(cle, (rgb, rob, tex), soir, sommets)


O.matiere_blender = _matiere_sure
lerp, TAU = B.lerp, math.tau
ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []


class Modele(B.Modele):
    """grain = agrandissement pour l'ombre cuite : un objet de 1 stud se calcule comme s'il en faisait `grain`."""
    grain, aretes = 1.0, {}

    def _ombre(self, V, T, ilots):
        return super()._ombre([v * self.grain for v in V], T, ilots)

    def _peindre(self, ilots, couleurs):
        r = super()._peindre(ilots, couleurs)
        for p, (P, F, C, a, b) in list(self.mailles.items()):
            k = usure_aretes(P, F, self.aretes.get(p, .0))
            C = np.clip(C * k[:, None], 0, 1)
            self.mailles[p] = (P, F, C, a, tuple(int(x) for x in (C * np.array(a)).mean(0)))
        return r


def usure_aretes(P, F, force):
    """Arêtes saillantes plus claires, creux plus sombres : courbure lue sur les voisins."""
    P = np.array(P, float)
    if not force or not len(F):
        return np.ones(len(P))
    F = np.array(F)
    S, N, G = np.zeros_like(P), np.zeros(len(P)), np.zeros_like(P)
    n = np.cross(P[F[:, 1]] - P[F[:, 0]], P[F[:, 2]] - P[F[:, 0]])
    for a, b in ((0, 1), (1, 2), (2, 0)):
        for i, j in ((a, b), (b, a)):
            np.add.at(S, F[:, i], P[F[:, j]])
            np.add.at(N, F[:, i], 1)
    for i in range(3):
        np.add.at(G, F[:, i], n)
    G /= np.maximum(np.linalg.norm(G, axis=1), 1e-9)[:, None]
    d = P - S / np.maximum(N, 1)[:, None]
    c = (d * G).sum(1) / np.maximum(np.linalg.norm(P[F[:, 0]] - P[F[:, 1]], axis=1).mean(), 1e-6)
    return np.clip(1 + force * (np.clip(c * 3, -1, 1) - .55), .55, 1.0)


# ------------------------------------------------------------------------------------------------ roche
def eclat(rng, c, t, rz=0.0, cuts=7, carre=.75, sub=3, incl=(0.0, 0.0), k=(.66, .9)):
    """Bloc ébréché fermé : boule carrée, tranchée par des plans au hasard. Rend (sommets, faces)."""
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=1.0)
    V = [Vector([math.copysign(abs(a) ** carre, a) for a in v.co]) for v in bm.verts]
    for _ in range(cuts):
        n = Vector((rng.gauss(0, 1), rng.gauss(0, 1), rng.gauss(0, .6))).normalized()
        d = max(v.dot(n) for v in V) * rng.uniform(*k)
        V = [v - n * (v.dot(n) - d) if v.dot(n) > d else v for v in V]
    M = Matrix.Translation(c) @ Matrix.Rotation(math.radians(rz), 4, "Z") @ Matrix.Rotation(math.radians(incl[0]), 4, "X") @ Matrix.Rotation(math.radians(incl[1]), 4, "Y")
    bm.verts.index_update()
    F = [[v.index for v in f.verts] for f in bm.faces]
    bm.free()
    return [M @ Vector((v.x * t[0] / 2, v.y * t[1] / 2, v.z * t[2] / 2)) for v in V], F


def appliquer(V, F, mod, **reglages):
    me = bpy.data.meshes.new("tmp")
    me.from_pydata([tuple(v) for v in V], [], F)
    ob = bpy.data.objects.new("tmp", me)
    bpy.context.scene.collection.objects.link(ob)
    md = ob.modifiers.new("m", mod)
    for k, v in reglages.items():
        setattr(md, k, v)
    r = bpy.data.meshes.new_from_object(ob.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    V = [v.co.copy() for v in r.vertices]
    F = [list(p.vertices) for p in r.polygons]
    N = [Vector(n.vector) for n in r.vertex_normals]
    bpy.data.objects.remove(ob)
    bpy.data.meshes.remove(me), bpy.data.meshes.remove(r)
    return V, F, N


def fondre(eclats, voxel):
    V, F = [], []
    for v, f in eclats:
        b = len(V)
        V += v
        F += [[b + i for i in q] for q in f]
    return appliquer(V, F, "REMESH", mode="VOXEL", voxel_size=voxel)


def alleger(V, F, cible):
    n = sum(len(f) - 2 for f in F)
    V, F, _ = appliquer(V, F, "DECIMATE", ratio=min(1.0, cible / n), use_collapse_triangulate=True)
    return V, F


def tube_irregulier(m, cle, pts, r, n=6, aplat=1.0, bosse=.18, graine=0.0):
    """Tube fermé à section bosselée (racine, corde, doigt de terre). r = rayon par point."""
    P = [Vector(p) for p in pts]
    V, haut = [], Vector((0, 0, 1))
    s = None
    for i, p in enumerate(P):
        d = (P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)]).normalized()
        if s is None:
            s = d.cross(haut)
            s = s.normalized() if s.length > .05 else Vector((1, 0, 0))
        else:                                                       # repère transporté : la section ne se retourne jamais
            s = (s - d * s.dot(d)).normalized()
        u = s.cross(d).normalized()
        for k in range(n):
            a = TAU * k / n
            q = 1 + bosse * noise.noise(Vector((math.cos(a) * 1.3 + graine, math.sin(a) * 1.3, i * .8)))* 2
            V.append(p + (s * math.cos(a) + u * math.sin(a) * aplat) * r[i] * q)
    F = [(i * n + k, i * n + (k + 1) % n, (i + 1) * n + (k + 1) % n, (i + 1) * n + k) for i in range(len(P) - 1) for k in range(n)]
    F += [tuple(range(n))[::-1], tuple((len(P) - 1) * n + k for k in range(n))]
    m.ajoute(cle, [tuple(v) for v in V], F)


# ------------------------------------------------------------------------------------------------ export
def arr(v, n=2):
    return [round(float(x), n) for x in v]


def exporter(nom, r, teint, chemin, lod=0, couleurs=None):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    m = Modele(nom, dict(teint), lod)
    m.prof, m.grain, m.aretes = r.get("prof", 4.0), r.get("grain", 1.0), r.get("aretes", {})
    r["fn"](m)
    tri = m.finir(None, couleurs)
    _, objs = O.poser(nom, O.vers_meshes(m))
    for o in objs:
        o.data.materials.clear()
        mm = bpy.data.materials.new(o.name)
        mm.use_nodes = True
        mm.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (*[O._lin(v) for v in m.mailles[o.name][3]], 1)
        o.data.materials.append(mm)
    b = O.bornes(objs)
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=chemin, export_format="GLB", use_selection=True, export_yup=True, export_texcoords=False,
                              export_animations=False, export_image_format="NONE", export_vertex_color="ACTIVE", export_all_vertex_colors=False)
    return m, tri, b


def produire(domaine, registre, teintes, entete):
    """registre = [dict(nom, fn, notes, lod=[...], plus)] ; `--only a,b` limite l'export."""
    O.DOMAINE = B.DOMAINE = domaine
    O.SORTIE = B.SORTIE = os.path.join(O.ART, "export", "carte", domaine)
    os.makedirs(O.SORTIE, exist_ok=True)
    seuls = ARGS[ARGS.index("--only") + 1].split(",") if "--only" in ARGS else None
    anciens = {x["nom"]: x for x in O.lire_manifeste().get("modeles", [])}
    dec = 3 if entete.get("petit") else 2
    for r in registre:
        nom = r["nom"]
        if seuls and not any(s in nom for s in seuls):
            continue
        T = dict(teintes, **r.get("teintes", {}))
        T["_matieres"] = dict(teintes.get("_matieres", {}), **r.get("teintes", {}).get("_matieres", {}))
        m, tri, (mn, mx) = exporter(nom, r, T, os.path.join(O.SORTIE, nom + ".glb"))
        e = dict(nom=nom, fichier=nom + ".glb", facade="-Y", visitable=False, triangles=dict(total=sum(tri.values()), **tri),
                 taille=arr([mx[i] - mn[i] for i in range(3)], dec), emprise=dict(min=arr(mn, dec), max=arr(mx, dec)),
                 couleurs_defaut={k: list(m.mailles[k][3]) for k in tri}, couleurs_moyennes={k: list(m.mailles[k][4]) for k in tri},
                 matieres={k: m.mat_piece[k][0] for k in tri}, textures={k: "RF_" + m.mat_piece[k][1] for k in tri if m.mat_piece[k][1]},
                 notes=r["notes"], collisions=[dict(centre=arr(c), taille=arr(s), rot_z=round(math.degrees(rz), 2), pente=round(math.degrees(p), 2))
                                               for c, s, rz, p in m.collisions])
        if m.points:
            e["points"] = m.points
        if m.lumieres:
            e["lumieres"] = m.lumieres
        e.update(r.get("plus", {}))
        e["lod"] = []
        for n in range(1, r.get("lods", 0) + 1):
            g = f"{nom}_LOD{n}.glb"
            _, tl, _ = exporter(nom, r, T, os.path.join(O.SORTIE, g), n, {p: m.mailles[p][3] for p in tri})
            e["lod"].append(dict(fichier=g, triangles=sum(tl.values())))
        anciens[nom] = e
        print(f"MODELE {nom:26s} {sum(tri.values()):5d} {tri} LOD {[x['triangles'] for x in e['lod']]} {e['taille']} {len(m.collisions)}col ouverts={m.ouverts}", flush=True)
    d = dict(version=1, domaine=domaine, **{k: v for k, v in entete.items() if k != "petit"}, modeles=[anciens[r["nom"]] for r in registre if r["nom"] in anciens])
    with open(os.path.join(O.SORTIE, "manifeste.json"), "w", encoding="utf-8") as f:
        json.dump(d, f, indent=1, ensure_ascii=False)


# ------------------------------------------------------------------------------------------------ vues
class Vue:
    """Relit les GLB livrés avec leur manifeste : ce qu'on voit est ce qui est exporté."""
    def __init__(self, domaine):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        self.lots = {}
        self.domaine = domaine
        self.lot(domaine)

    def lot(self, d):
        if d not in self.lots:
            with open(os.path.join(O.ART, "export", "carte", d, "manifeste.json"), encoding="utf-8") as f:
                self.lots[d] = {e["nom"]: e for e in json.load(f)["modeles"]}
        return self.lots[d]

    def poser(self, nom, x=0.0, y=0.0, z=0.0, rz=0.0, e=1.0, domaine=None, rgb=None, m=None, teinte=1.0, soir=False):
        d = domaine or self.domaine
        q = self.lot(d)[nom]
        M = Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.radians(rz), 4, "Z") @ (m or Matrix.Identity(4)) @ Matrix.Scale(e, 4)
        avant = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=os.path.join(O.ART, "export", "carte", d, nom + ".glb"))
        for o in [o for o in bpy.data.objects if o not in avant]:
            if o.type == "MESH":
                p = o.name.split(".")[0]
                o.data.color_attributes[0].name = "Color"
                o.data.materials.clear()
                tex = q["textures"].get(p)
                coul = (rgb or {}).get(p, q["couleurs_defaut"][p])
                o.data.materials.append(O.matiere_blender(p, (tuple(c * teinte for c in coul), q["matieres"][p], tex[3:] if tex else None), soir, True))
            if not o.parent:
                o.matrix_world = M @ o.matrix_world

    def temoin(self, x, y, z=0.0, rz=0.0):
        """Silhouette de 5,5 studs pour l'échelle."""
        m = O.Modele("temoin", {"_ao": 0})
        m.tour("AccentB", [(.5, 0), (.8, 1.7), (1.0, 3.6), (.55, 4.1), (.35, 4.25), (.62, 4.6), (.65, 5.1), (.3, 5.5)], 12, 0, 0, 0)
        m.finir()
        O.poser("temoin", O.vers_meshes(m), Matrix.Translation((x, y, z)))


def planche(domaine, cases, ncol, taille=(620, 400), ech=14, nom=None):
    """cases = [fonction(vue) -> (caméra, cible, focale)] ; `--cases 0,3` ne refait que celles-là."""
    lw, lh = taille
    dos = os.environ.get("BM_BROUILLON", os.path.join(RACINE, ".claude", "brouillon"))
    os.makedirs(dos, exist_ok=True)
    fichiers = [os.path.join(dos, f"{nom or domaine}_{i}.png") for i in range(len(cases))]
    choix = [int(k) for k in ARGS[ARGS.index("--cases") + 1].split(",")] if "--cases" in ARGS else range(len(cases))
    for i in choix:
        v = Vue(domaine)
        cam, cible, foc = cases[i](v)
        O.rendre(fichiers[i], cam, cible, foc, (lw, lh), ech, .02)
    if not all(os.path.exists(q) for q in fichiers):
        return
    lignes = -(-len(cases) // ncol)
    T = np.full((lignes * lh, ncol * lw, 4), 1, "f")
    for i, q in enumerate(fichiers):
        im = bpy.data.images.load(q)
        a = np.empty(lw * lh * 4, "f")
        im.pixels.foreach_get(a)
        y = (lignes - 1 - i // ncol) * lh
        T[y:y + lh, (i % ncol) * lw:(i % ncol + 1) * lw] = a.reshape(lh, lw, 4)
    s = bpy.data.images.new("planche", ncol * lw, lignes * lh)
    s.pixels.foreach_set(T.ravel())
    s.filepath_raw, s.file_format = os.path.join(O.APERCU, (nom or domaine) + ".png"), "PNG"
    s.save()
    print("PLANCHE", s.filepath_raw)
