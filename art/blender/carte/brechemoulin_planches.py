"""Planches d'aperçu de Brèchemoulin : plusieurs vues réunies en une image (art/preview/carte/brechemoulin_*.png)."""
import os

import bpy
import numpy as np

import brechemoulin_outils as B


def vue_moulin(V, cam, cible, foc, dedans=False, expo=0.0, lampes=0, cave=True):
    v = V()
    v.groupe("grand_moulin", dedans=dedans)
    if cave:
        v.groupe("cave_entree", 58, -14, 14)
    v.temoin(-6, -31), v.temoin(40, -40)
    return v, cam, cible, foc, dict(expo=expo, lampes=lampes)


def seul(V, nom, cam, cible, foc, dedans=False, expo=0.0, lampes=0):
    v = V()
    v.groupe(nom, dedans=dedans)
    return v, cam, cible, foc, dict(expo=expo, lampes=lampes)


PLANCHES = {
    "1": [lambda V: vue_moulin(V, (-46, -168, 20), (14, 0, 46), 34), lambda V: vue_moulin(V, (-13, -47, 6), (2, -18, 11), 26, cave=False), lambda V: vue_moulin(V, (96, 88, 60), (4, 0, 40), 34),
          lambda V: seul(V, "grand_moulin", (0, -15, 6.5), (0, 8, 7), 18, True, .9, 12), lambda V: seul(V, "grand_moulin", (13.6, 3, 22), (-7, -5, 21), 16, True, .9, 12), lambda V: seul(V, "grand_moulin", (9.5, 6.5, 53.5), (-3, -5, 64), 17, True, 1.2, 12),
          lambda V: seul(V, "cave_entree", (-20, -46, 7), (1, -4, 13), 28), lambda V: seul(V, "cave_entree", (4, -30, 5.2), (-.5, 0, 7), 24, False, .3), lambda V: seul(V, "grand_moulin", (-58, -34, 13), (-22, -2, 14), 30)],
    "2": [lambda V: seul(V, "halle_au_grain", (-48, -84, 26), (0, 0, 17), 36), lambda V: seul(V, "halle_au_grain", (0, -13, 6.4), (6, 8, 6.4), 17, True, .9, 12), lambda V: seul(V, "halle_au_grain", (-24, -13, 21), (10, 6, 22), 17, True, 1.0, 12),
          lambda V: seul(V, "maison_meuniere", (-26, -50, 15), (0, 0, 17), 34), lambda V: seul(V, "maison_meuniere", (2.6, -5.8, 6.4), (-8, 5, 6), 16, True, .9, 12), lambda V: seul(V, "maison_du_four", (26, -46, 14), (2, 0, 13), 34),
          lambda V: seul(V, "maison_ancien_moulin", (-24, -54, 14), (0, 0, 19), 34), lambda V: seul(V, "maison_au_pigeonnier", (18, -50, 17), (0, 0, 15), 34), lambda V: seul(V, "maison_meuniere", (4.8, -4.8, 21), (-6, 5, 19), 16, True, .9, 12)],
}


def composer(cle, Vue, opt):
    """Rend chaque case dans le brouillon (--cases 0,3 pour n'en refaire que certaines), puis assemble."""
    L = PLANCHES[cle]
    lw, lh = 640, 432
    choix = [int(k) for k in opt("--cases").split(",")] if opt("--cases") else range(len(L))
    f = [os.path.join(B.BROUILLON, f"case_{cle}_{i}.png") for i in range(len(L))]
    for i in choix:
        v, cam, cible, foc, kw = L[i](Vue)
        v.rendre(f[i], cam, cible, foc, (lw, lh), 14, **kw)
    if not all(os.path.exists(q) for q in f):
        return
    col = 3
    lig = -(-len(L) // col)
    T = np.full((lig * lh, col * lw, 4), (.12, .12, .14, 1), "f")
    for i, q in enumerate(f):
        im = bpy.data.images.load(q)
        a = np.empty(lw * lh * 4, "f")
        im.pixels.foreach_get(a)
        y = (lig - 1 - i // col) * lh
        T[y:y + lh, (i % col) * lw:(i % col + 1) * lw] = a.reshape(lh, lw, 4)
    s = bpy.data.images.new("planche", col * lw, lig * lh)
    s.pixels.foreach_set(T.ravel())
    s.filepath_raw, s.file_format = os.path.join(B.BROUILLON, f"planche_{cle}.png"), "PNG"             # grande, pour l'œil de l'atelier
    s.save()
    s.scale(800, 540)
    s.filepath_raw, s.file_format = os.path.join(B.APERCU, f"brechemoulin_lot{cle}.png"), "PNG"
    s.save()
    print("PLANCHE", s.filepath_raw)
