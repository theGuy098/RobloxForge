"""Planches d'aperçu du village (rendus écrits dans art/preview/carte/val_daube_village*.png)."""
import os

import val_daube_village_outils as O


def png(n=""):
    return os.path.join(O.APERCU, "val_daube_village" + n + ".png")


def maisons(Scene):
    s = Scene(False)
    for n, x, y, rz in (("maison_tisserands", -92, 34, 6), ("maison_colombage", -42, 38, -8), ("maison_grande_ferme", 14, 46, 0), ("maison_perron", 84, 34, -4),
                        ("maison_ronde", -78, -32, 10), ("maison_equerre", -28, -26, 8), ("maison_longere", 24, -22, -4), ("maison_pigeonnier", 72, -28, -8)):
        s.poser(n, x, y, rz)
    s.finir(.5)
    O.sol()
    O.rendre(png("_maisons"), (6, -205, 92), (-1, 2, 9), 31, (800, 540), ech=28)


def lieux(Scene):
    s = Scene(False)
    s.groupe("forge_haldren", -62, -18, 10)
    s.groupe("auberge_lueur", 36, 40, -4)
    s.groupe("moulin_brechemoulin", -76, 56, 12)
    s.poser("moulin_brechemoulin_ailes", *(-76 - 14.2 * -.2079, 56 - 14.2 * .978), 12, 46.75)
    s.poser("tour_cloche", -4, -22), s.poser("cloche_felee", -4, -22, 0, 32)
    s.poser("halle_marche", 60, -34, -8)
    s.finir(.5)
    O.sol()
    O.rendre(png("_lieux"), (4, -190, 74), (-6, 4, 19), 38, (800, 540), ech=28)


def fete(Scene):
    s = Scene(True)
    s.poser("mat_lanternes", -2, 24)
    for n, x, y, rz in (("etal_lanternes", -30, 12, 18), ("etal_soupe", -43, -1, 34), ("etal_fruits_village", 28, 14, -14), ("etal_jouets", 42, 2, -30), ("estrade_musiciens", 21, 38, -10),
                        ("puits_village", -20, 34, 10), ("four_a_pain", -46, 34, 24), ("table_fete", -11, -5, 8), ("table_fete", 13, -5, -6), ("banc_fete", -27, -16, 20), ("etal_renverse", 29, -14, -18),
                        ("lanterne_portee_eteinte", -9, -23, 0), ("lanterne_portee_allumee", -3, -23, 0), ("lanterne_posee_eteinte", 3, -23, 0), ("lanterne_posee_allumee", 9, -23, 0)):
        s.poser(n, x, y, rz, 1.4 if "portee" in n else 0)
    s.poser("guirlande_24", -22, 22, 20, 15), s.poser("guirlande_40", 26, 26, -8, 19)
    for x in (-33.3, -10.7):
        pass
    s.finir(1.0, 70)
    O.sol(rgb=(116, 108, 76))
    O.rendre(png("_fete"), (0, -74, 26), (0, 6, 7), 27, (800, 540), ech=36, expo=.55)


PLANCHES = dict(maisons=maisons, lieux=lieux, fete=fete)
