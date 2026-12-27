"""Planches d'aperçu : une liste de rendus par lot (art/preview/carte/mareval_ville_lot*.png)."""
import cote_port_outils as O
import mareval_ville_vues as W

A1 = [("mareval_maison_09_voilerie", 24), ("mareval_maison_10_lanternes", 16), ("mareval_maison_11_saleur", 20), ("mareval_maison_12_escalier", 22)]
A2 = [("mareval_maison_13_herboriste", 18), ("mareval_maison_14_boulange", 22), ("mareval_maison_15_tonnelier", 20), ("mareval_maison_16_tourelle", 16)]
A3 = [("mareval_maison_17_galerie", 24), ("mareval_maison_18_mareyeur", 18), ("mareval_maison_19_tisserande", 20), ("mareval_maison_20_pignons_jumeaux", 24)]
C = "cote_port"


def rue(noms, az=-13, dist=112, z=30):
    def fn(f):
        import math
        a = math.radians(az)
        cam = (math.sin(a) * dist, -14 - math.cos(a) * dist, 14)
        O.scene(f, W.rue(noms), cam, (0, -12, z), 33, res=(640, 432), ech=14, perso=[(-24, -21, 0), (13, -23, 0)])
    return fn


MELEE = [((C, "mareval_maison_1_redents"), 20), ("mareval_maison_10_lanternes", 16), ((C, "mareval_maison_3_accastilleur"), 20), ("mareval_maison_09_voilerie", 24),
         ((C, "mareval_maison_2_ardoise"), 16), ("mareval_maison_20_pignons_jumeaux", 24), ((C, "mareval_maison_5_tilda"), 20)]


def inte(nom, cam, cible, foc=17):
    return lambda f: W.vue_int(f, nom, cam, cible, foc)


PLANCHES = {
    "A": [rue(A1), rue(A2), rue(A3),
          rue(MELEE, -34, 150, 26), rue(A1 + A2 + A3[:2], 8, 250, 30), lambda f: W.vue(f, "mareval_maison_12_escalier", -48),
          inte("mareval_maison_14_boulange", (-7, -11.5, 8), (3, 5, 3.5)), inte("mareval_maison_18_mareyeur", (-6.5, -10.5, 9), (1, 5, 3)),
          inte("mareval_maison_19_tisserande", (-6, -11.5, 8), (3, 5, 4))],
}


def ext(nom, az=-28, k=1.0, dedans=False):
    return lambda f: W.vue(f, nom, az, k=k, dedans=dedans)


PLANCHES["B"] = [
    ext("mareval_criee", -30, 0.8), ext("mareval_forge", dedans=True), ext("mareval_ecurie", 26, dedans=True),
    ext("mareval_hospice"), ext("mareval_poste_de_garde", 30), ext("mareval_maison_oreline", -20),
    inte("mareval_forge", (7, -11.5, 8), (-4, 5, 4), 16), inte("mareval_ecurie", (6, -11.5, 8.5), (-2, 6, 3.5), 16), inte("mareval_hospice", (0, -12.2, 9.5), (0, 6, 2.5), 15),
    inte("mareval_poste_de_garde", (6, -11.5, 8), (-3, 5, 3.5), 15), inte("mareval_maison_oreline", (-3, -11.5, 8), (1, 6, 4), 16),
    lambda f: O.scene(f, W.poses("mareval_criee"), (-16, -21, 7), (4, 2, 7), 18, res=(640, 432), ech=14, perso=[(-6, -6, 0.5)]),
]
