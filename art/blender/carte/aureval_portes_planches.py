"""Planches d'aperçu des portes d'Auréval : plusieurs vues réunies en une image (art/preview/carte/aureval_portes_*.png)."""
import os

import bpy
import numpy as np

import aureval_portes_outils as B


def ens(V, nom, cam, cible, foc, temoins=(), dedans=False, ouvert=1.0, soir=False, expo=0.0, lampes=0):
    v = V()
    v.soir = soir
    v.ensemble(nom, ouvert=ouvert, dedans=dedans)
    for t in temoins:
        v.temoin(*t)
    return v, cam, cible, foc, dict(expo=expo, lampes=lampes)


def lods(V, nom, ecart, cam, cible, foc):
    v = V()
    for k in range(3):
        v.ensemble(nom, (k - 1) * ecart, 0, lod=k)
    return v, cam, cible, foc, {}


S = "porte_sud"
PLANCHES = {
    "sud": [lambda V: ens(V, S, (-52, -190, 7), (0, 0, 62), 24, [(-4, -60), (3, -56)]),
            lambda V: ens(V, S, (3, -62, 5), (0, -6, 42), 15, [(-6, -28, .3), (5, -34, .3)]),
            lambda V: ens(V, S, (-90, -230, 14), (0, 0, 64), 27, [(-4, -60)], soir=True, lampes=14),
            lambda V: ens(V, S, (-9, -48, 9), (-21, -18, 23), 24, [(-12, -27, .3)]),
            lambda V: ens(V, S, (6, 92, 7), (0, 0, 52), 17, [(-4, 40), (30, 25)]),
            lambda V: ens(V, S, (15, -12.5, 71), (-2, 1, 79), 15, [(0, 0, 64), (8, -7, 64)]),
            lambda V: ens(V, S, (13.5, 5, 54), (-9, -4, 52.6), 14, [(-3, 2.6, 48)], dedans=True, expo=2.0, lampes=16),
            lambda V: ens(V, S, (34.5, 10.6, 5.6), (33, -6, 20), 13, [(30.5, 4, .3)], dedans=True, expo=2.0, lampes=16),
            lambda V: ens(V, S, (0, -58, 6), (0, 0, 21), 24, [(-3, -22, .3)], ouvert=0.0),
            lambda V: lods(V, S, 135, (0, -330, 60), (0, 0, 45), 30)],
    "muraille": [lambda V: ligne(V, (-20, -330, 120), (100, 0, 35), 34, [(20, -40)]),
                 lambda V: ligne(V, (255, 190, 105), (110, 5, 40), 27),
                 lambda V: ens(V, "muraille_travee", (-42, -80, 30), (0, 0, 32), 30, [(-8, -16), (0, 0, 48)]),
                 lambda V: ens(V, "muraille_angle", (72, -74, 80), (-4, 6, 40), 34, [(-12, 0, 48)]),
                 lambda V: ens(V, "muraille_tour", (-40, -88, 44), (0, 0, 46), 30, [(-6, -20)]),
                 lambda V: ens(V, "muraille_tour", (-22, 1, 55), (0, 0, 51), 24, [(-12, 0, 48)], expo=.5, lampes=4)],
}


def ligne(V, cam, cible, foc, temoins=()):
    """Porte, travée, tour, travée, angle : raccordés bout à bout."""
    v = V()
    v.ensemble(S)
    for nom, x in (("muraille_travee", 88), ("muraille_tour", 136), ("muraille_travee", 184), ("muraille_angle", 240)):
        v.ensemble(nom, x, 0)
    for t in temoins:
        v.temoin(*t)
    return v, cam, cible, foc, {}


def composer(cle, Vue, opt):
    """Rend chaque case dans le brouillon (--cases 0,3 pour n'en refaire que certaines), puis assemble."""
    L, (lw, lh) = PLANCHES[cle], (640, 432)
    choix = [int(k) for k in opt("--cases").split(",")] if opt("--cases") else range(len(L))
    f = [os.path.join(B.BROUILLON, f"case_{cle}_{i}.png") for i in range(len(L))]
    for i in choix:
        v, cam, cible, foc, kw = L[i](Vue)
        v.rendre(f[i], cam, cible, foc, (lw, lh), int(opt("--ech", 14)), **kw)
    if not all(os.path.exists(q) for q in f):
        return
    col, lig = 3, -(-len(L) // 3)
    T = np.full((lig * lh, col * lw, 4), (.12, .12, .14, 1), "f")
    for i, q in enumerate(f):
        im = bpy.data.images.load(q)
        a = np.empty(lw * lh * 4, "f")
        im.pixels.foreach_get(a)
        y = (lig - 1 - i // col) * lh
        T[y:y + lh, (i % col) * lw:(i % col + 1) * lw] = a.reshape(lh, lw, 4)
    s = bpy.data.images.new("planche", col * lw, lig * lh)
    s.pixels.foreach_set(T.ravel())
    s.filepath_raw, s.file_format = os.path.join(B.APERCU, f"aureval_portes_{cle}.png"), "PNG"
    s.save()
    print("PLANCHE", s.filepath_raw)
