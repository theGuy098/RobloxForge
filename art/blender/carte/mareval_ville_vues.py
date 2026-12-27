"""Vues de contrôle et planches de mareval_ville, rendues depuis les GLB livrés (O.scene de cote_port)."""
import json
import math
import os

import bpy
import numpy as np

import cote_port_outils as O
import mareval_ville_outils as V

D = V.DOMAINE


def fiches():
    return {m["nom"]: m for m in json.load(open(os.path.join(V.SORTIE, "manifeste.json"), encoding="utf-8"))["modeles"]}


def grandir(sc, *_):
    """La silhouette de O.scene fait 5 studs : on la porte à 5,5."""
    for o in sc.collection.objects:
        if o.data and o.data.name.startswith("perso") and o.scale.x == 1.0:
            o.scale = (1.1, 1.1, 1.1)


def poses(nom, x=0.0, y=0.0, z=0.0, d=None, ouvert=True, dedans=False):
    d = d or fiches()
    e = d[nom]
    r = [((D, nom), x, y, z, 0)]
    for p in e.get("portes", []):
        a = p["rot_z"] + (95 if ouvert and e["visitable"] else 0)
        r.append(((D, p["vantail"][:-4]), x + p["pivot"][0], y + p["pivot"][1], z + p["pivot"][2], a))
    if dedans and e.get("interieur"):
        r.append(((D, e["interieur"]), x, y, z, 0))
    return r


def largeur(nom, d):
    if nom in d:
        return d[nom]["largeur"] if "largeur" in d[nom] else d[nom]["emprise"]["x"][1] - d[nom]["emprise"]["x"][0]


def rue(noms, x=0.0, y=0.0, lod=""):
    """noms = [(nom | (domaine, nom), largeur)] posés bord à bord, centrés en x."""
    d, r = fiches(), []
    c = x - sum(l for _, l in noms) / 2
    for n, l in noms:
        if isinstance(n, tuple):
            r.append((n, c + l / 2, y, 0, 0))
        else:
            r += poses(n, c + l / 2, y, d=d, ouvert=False) if not lod else [((D, n + lod), c + l / 2, y, 0, 0)]
        c += l
    return r


def vue(chemin, nom, az=-28.0, res=(640, 432), ech=14, k=1.0, dedans=False):
    d = fiches()
    e = d[nom]["emprise"]
    cx, cy = sum(e["x"]) / 2, sum(e["y"]) / 2
    hz = e["z"][1]
    r = max(e["x"][1] - e["x"][0], hz * 1.15) * 1.55 * k
    a = math.radians(az)
    cible = (cx, cy - 8, hz * 0.45)
    cam = (cx + math.sin(a) * r, e["y"][0] - math.cos(a) * r, 9 + hz * 0.12)
    O.scene(chemin, poses(nom, d=d, ouvert=False, dedans=dedans), cam, cible, 35, res=res, ech=ech, perso=[(e["x"][0] + 2, e["y"][0] - 3, 0)])


def vue_int(chemin, nom, cam, cible, foc=17, res=(640, 432), ech=16):
    O.scene(chemin, poses(nom, dedans=True), cam, cible, foc, ambiance="interieur", res=res, ech=ech)


def composer(cases, sortie, col=3, lw=640, lh=432):
    lig = -(-len(cases) // col)
    T = np.full((lig * lh, col * lw, 4), (.12, .12, .14, 1), "f")
    for i, q in enumerate(cases):
        im = bpy.data.images.load(q)
        a = np.empty(im.size[0] * im.size[1] * 4, "f")
        im.pixels.foreach_get(a)
        y = (lig - 1 - i // col) * lh
        T[y:y + lh, (i % col) * lw:(i % col + 1) * lw] = a.reshape(lh, lw, 4)
        bpy.data.images.remove(im)
    s = bpy.data.images.new("planche", col * lw, lig * lh)
    s.pixels.foreach_set(T.ravel())
    s.filepath_raw, s.file_format = sortie, "PNG"
    s.save()
    print("PLANCHE", sortie)


def vues(noms, planche, cases):
    bpy.app.handlers.render_pre.append(grandir)
    if noms:
        for n in noms.split(","):
            vue(os.path.join(V.BROUILLON, n + ".png"), n, res=(480, 400), ech=8)
        return
    import mareval_ville_planches as P
    L = P.PLANCHES[planche]
    f = [os.path.join(V.BROUILLON, f"case_{planche}_{i}.png") for i in range(len(L))]
    for i in ([int(k) for k in cases.split(",")] if cases else range(len(L))):
        L[i](f[i])
    if all(os.path.exists(q) for q in f):
        composer(f, os.path.join(O.PREVIEW, f"mareval_ville_lot{planche}.png"))
