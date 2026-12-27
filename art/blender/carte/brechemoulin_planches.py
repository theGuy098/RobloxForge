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


def petit(V, cam, cible, foc, *noms):
    v = V()
    for nom, x, y in noms:
        v.groupe(nom, x, y)
    v.temoin(noms[0][1] - 5, noms[0][2] - 5.5) if len(noms) < 4 else v.temoin(6.8, -2)
    return v, cam, cible, foc, {}


PLANCHES = {
    "1": [lambda V: vue_moulin(V, (-46, -168, 20), (14, 0, 46), 34), lambda V: vue_moulin(V, (-13, -47, 6), (2, -18, 11), 26, cave=False), lambda V: vue_moulin(V, (96, 88, 60), (4, 0, 40), 34),
          lambda V: seul(V, "grand_moulin", (0, -15, 6.5), (0, 8, 7), 18, True, .9, 12), lambda V: seul(V, "grand_moulin", (13.6, 3, 22), (-7, -5, 21), 16, True, .9, 12), lambda V: seul(V, "grand_moulin", (9.5, 6.5, 53.5), (-3, -5, 64), 17, True, 1.2, 12),
          lambda V: seul(V, "cave_entree", (-20, -46, 7), (1, -4, 13), 28), lambda V: seul(V, "cave_entree", (4, -30, 5.2), (-.5, 0, 7), 24, False, .3), lambda V: seul(V, "grand_moulin", (-58, -34, 13), (-22, -2, 14), 30)],
    "2": [lambda V: seul(V, "halle_au_grain", (-48, -84, 26), (0, 0, 17), 36), lambda V: seul(V, "halle_au_grain", (0, -13, 6.4), (6, 8, 6.4), 17, True, .9, 12), lambda V: seul(V, "halle_au_grain", (-14.5, -12, 22), (10, 6, 21), 17, True, 2.0, 12),
          lambda V: seul(V, "maison_meuniere", (-26, -50, 15), (0, 0, 17), 34), lambda V: seul(V, "maison_meuniere", (5.4, -5.4, 7), (-8, 3, 5.4), 16, True, .9, 12), lambda V: seul(V, "maison_du_four", (26, -46, 14), (2, 0, 13), 34),
          lambda V: seul(V, "maison_ancien_moulin", (-24, -54, 14), (0, 0, 19), 34), lambda V: seul(V, "maison_au_pigeonnier", (18, -50, 17), (0, 0, 15), 34), lambda V: seul(V, "maison_meuniere", (2.6, -5.6, 21), (-7, 5, 18), 16, True, 1.8, 12)],
    "3": [lambda V: seul(V, "maison_charretier", (-34, -50, 17), (-3, 0, 16), 34), lambda V: seul(V, "maison_charretier", (4.6, -5.8, 8.4), (-1.6, 5, 4.6), 15, True, 1.8, 12), lambda V: seul(V, "maison_des_toiles", (-22, -50, 13), (0, 0, 16), 34),
          lambda V: seul(V, "maison_des_girouettes", (30, -54, 18), (3, 0, 15), 33), lambda V: seul(V, "maison_grainetiere", (-24, -52, 16), (0, 0, 19), 32), lambda V: seul(V, "maison_charretier", (7.6, -5.6, 21), (-12, 3, 18), 16, True, 1.8, 12),
          lambda V: petit(V, (-6, -36, 13), (3, 0, 7), 32, ("grenier_sur_pilotis", 12, 0), ("pile_de_sacs", -9, -2)), lambda V: petit(V, (3, -22, 8), (0, 0, 4.6), 30, ("bascule_a_grain", 0, 0)),
          lambda V: petit(V, (0, -34, 7), (0, 0, 8), 30, ("girouette_coq", -10, 0), ("girouette_epi", -3.4, 0), ("girouette_chat", 3.4, 0), ("girouette_moulinet", 10, 0))],
    "4": [lambda V: seul(V, "maison_des_veilleurs", (24, -60, 22), (-2, 0, 22), 31), lambda V: seul(V, "maison_des_veilleurs", (11.6, -5.6, 7), (-4, 5, 5.4), 16, True, .9, 12), lambda V: seul(V, "maison_longue", (-20, -46, 14), (0, 0, 8), 32),
          lambda V: seul(V, "maison_haute", (-26, -62, 18), (0, 0, 24), 31), lambda V: seul(V, "maison_du_tailleur_de_meules", (30, -52, 17), (3, 0, 13), 33), lambda V: seul(V, "maison_haute", (15, -26, 9), (-1, -8, 13), 26)],
    "services": [
          lambda V: seul(V, "auberge_de_la_meule", (-34, -68, 17), (0, -1, 18), 34), lambda V: seul(V, "auberge_de_la_meule", (58, -44, 24), (0, 0, 18), 34), lambda V: seul(V, "auberge_de_la_meule", (9.6, -6.8, 9), (-9, 2.5, 3.6), 16, True, 1.0, 12),
          lambda V: seul(V, "forge_du_rhabilleur", (-36, -56, 15), (0, -1, 17), 34), lambda V: seul(V, "forge_du_rhabilleur", (46, -48, 22), (-1, 0, 17), 34), lambda V: seul(V, "forge_du_rhabilleur", (7.6, -.6, 9), (-8, 9, 3.6), 16, True, 1.0, 12),
          lambda V: seul(V, "ecurie_de_nell", (-36, -62, 15), (-2, 0, 15), 34), lambda V: seul(V, "ecurie_de_nell", (42, -52, 24), (-1, 0, 14), 34), lambda V: seul(V, "ecurie_de_nell", (3.0, -10, 10), (-4, 8, 3.6), 16, True, 1.1, 12),
          lambda V: seul(V, "poste_d_ulric", (-32, -58, 16), (1, -2, 18), 34), lambda V: seul(V, "poste_d_ulric", (48, -46, 26), (1, 0, 16), 34), lambda V: seul(V, "poste_d_ulric", (2.8, 2.6, 10.6), (-8, -2.4, 2.4), 15, True, 1.0, 12)],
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
    nom = f"brechemoulin_lot{cle}.png" if cle.isdigit() else f"brechemoulin_{cle}.png"
    s.scale(800, 180 * lig) if cle.isdigit() else s.scale(1440, 324 * lig)
    s.filepath_raw, s.file_format = os.path.join(B.APERCU, nom), "PNG"
    s.save()
    print("PLANCHE", s.filepath_raw)
