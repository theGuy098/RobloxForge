"""Chaîne bestiaire_e : tapir_des_digues, sculpté avec sculpture_b + anatomie_b (utilisés sans modification)."""
import math

from mathutils import Vector as V

from anatomie_b import gueule, jambe_arriere, jambe_avant, meche, pivots_quadrupede
from sculpture_b import courbe


def teintes(m, neon=("oeil",), **roles):
    m.couleur("ivoire", (250, 240, 214), "SmoothPlastic")
    for r, c in roles.items():
        m.couleur(r, c, "Neon" if r in neon else "SmoothPlastic")


def tapir_des_digues(m):
    teintes(m, corps=(70, 232, 208), ventre=(186, 238, 255), sombre=(14, 96, 112), rouge=(250, 37, 72), bouche=(150, 22, 64), oeil=(255, 70, 90))
    pivots_quadrupede(m, (0, 1.2, 1.8), (0, 0.4, 1.95), (0, -0.5, 1.95), (0, -1.1, 1.95), (0, -1.45, 1.98), (0, -1.8, 1.7), (0, 2.0, 1.9), (0, 2.3, 1.75))
    # tronc : bouts turquoise, grande selle claire au milieu, ventre bleu-vert nuit, crête sombre
    m.loft([((0, 2.0, 1.78), 0.5, 0.48), ((0, 1.4, 1.9), 1.02, 0.95), ((0, 0.5, 1.98), 1.1, 0.98), ((0, -0.35, 2.0), 1.1, 0.98), ((0, -1.0, 1.95), 0.95, 0.9), ((0, -1.4, 1.95), 0.72, 0.74)],
           lambda f: "sombre" if f.h < -0.55 else "ventre" if f.i in (1, 2) and f.h < 0.78 else "sombre" if f.h > 0.86 and f.i != 3 else "corps",
           n=10, arts=["Bassin", "Colonne", "Colonne", "Poitrine", "Poitrine"], bruit=0.04)
    with m.art("Bassin"):                                                          # queue fine, bout cramoisi
        m.loft(courbe([((0, 2.0, 1.85), 0.26, 0.24), ((0, 2.55, 2.0), 0.16, 0.15), ((0, 2.95, 2.4), 0.1, 0.1), ((0, 2.95, 2.9), 0.0, 0.0)], 2),
               lambda f: "rouge" if f.t > 0.62 else "corps", n=5, debut="rond", fin="pointe")
    jambe_avant(m, (0.88, -0.6, 1.75), (0.98, -0.55, 1.0), (0.98, -0.7, 0.42), (0.56, 0.46, 0.42), ("corps", "ventre", "sombre"), (0.52, 0.95, 0.46, 0.3), "sombre")
    jambe_arriere(m, (0.8, 1.35, 1.55), (0.98, 0.95, 0.98), (0.98, 1.4, 0.58), (0.98, 1.28, 0.34), (0.64, 0.46, 0.38, 0.36), ("corps", "ventre", "sombre"), (0.5, 0.88, 0.42, 0.3), "sombre")
    # selle : plaques claires qui retombent sur les flancs, épaulières nuit, crête de plaques sombres
    with m.art("Colonne"), m.miroir():
        for k, (y, z, L) in enumerate(((1.15, 1.7, 0.85), (0.5, 1.75, 0.95), (-0.15, 1.78, 0.95))):
            meche(m, "ventre", (1.02, y, z), (0.35, 0.15, -1), L, 0.4, 0.16, cote=(0, 1, 0.1), n=4)
    with m.art("Poitrine"):
        with m.miroir():
            for y, z in ((-0.15, 2.15), (-0.7, 2.1), (-1.15, 1.95)):
                meche(m, "sombre", (0.8, y, z), (0.55, 0.35, -0.7), 0.85, 0.4, 0.17, cote=(0, 0.4, 1), n=4)
        for y, z in ((-0.9, 2.62), (-0.4, 2.72), (0.1, 2.7)):
            meche(m, "sombre", (0, y, z), (0, 0.9, 0.55), 0.75, 0.3, 0.14, cote=(1, 0, 0), n=4)
    # tête : crâne large, trompe lourde qui retombe sur la gueule, mâchoire ouverte, défenses cramoisies
    haut = [((0, -1.1, 2.5), 0.66, 0.64), ((0, -1.7, 2.62), 1.0, 0.8, 0.6), ((0, -2.3, 2.5), 0.8, 0.62, 0.46), ((0, -2.85, 2.38), 0.5, 0.42, 0.4),
            ((0, -3.4, 2.1), 0.4, 0.34, 0.32), ((0, -3.85, 1.65), 0.34, 0.3, 0.28), ((0, -4.0, 1.15), 0.32, 0.29, 0.27)]
    bas = [((0, -1.7, 1.98), 0.74, 0.18, 0.32), ((0, -2.2, 1.92), 0.64, 0.14, 0.27), ((0, -2.7, 1.96), 0.48, 0.12, 0.21), ((0, -3.05, 2.0), 0.33, 0.1, 0.17)]
    tourne = gueule(m, haut, bas, (0, -1.75, 2.05), 0.68,
                    lambda f: "sombre" if f.h < -0.62 and 1 <= f.i <= 2 else "ventre" if f.i >= 5 else "corps",
                    lambda f: "bouche" if f.h > 0.62 else "ventre",
                    dents_haut=((0.42, 0.62, 0.3), (0.34, 0.82, 0.22)), dents_bas=((0.92, 0.7, 0.32), (0.72, 0.86, 0.2), (0.52, 0.88, 0.18)), r_dent=0.1)
    with m.art("Machoire"), m.miroir():                                           # défenses : sortent de la mâchoire, montent de chaque côté de la trompe
        b = tourne(V((0.6, -2.45, 2.0)))
        m.loft(courbe([(b - V((0, 0, 0.1)), 0.21, 0.21), (b + V((0.3, -0.1, 0.45)), 0.2, 0.2), (b + V((0.58, -0.2, 0.95)), 0.15, 0.15), (b + V((0.62, -0.3, 1.4)), 0.0, 0.0)], 2),
               "rouge", n=5, debut="rien", fin="pointe")
    with m.art("Tete"):
        with m.miroir():
            m.oeil((0.66, -2.0, 2.78), (0.5, -0.85, 0.3), 0.36, 0.34, incl=0.32)
            m.loft([((0.12, -2.35, 2.98), 0.13, 0.1), ((0.55, -2.12, 3.12), 0.26, 0.16), ((1.0, -1.7, 3.1), 0.13, 0.1)], "sombre", n=6, cote=(0.3, 1, 0))        # arcade furieuse
            m.loft([((0.78, -1.3, 3.0), 0.3, 0.12), ((0.9, -1.22, 3.3), 0.36, 0.14), ((0.95, -1.16, 3.56), 0.22, 0.1)],
                   lambda f: "ventre" if f.i >= 1 else "corps", n=7)                                                                                         # oreille ronde ourlée de clair
            for z, L in ((2.75, 0.7), (2.38, 0.75), (2.05, 0.6)):                                                                                            # joues claires en plaques
                meche(m, "ventre", (0.95, -1.75, z), (0.7, 0.55, -0.3), L, 0.28, 0.15, cote=(0, 0.3, 1))
            m.loft([((0.15, -3.98, 1.0), 0.07, 0.06), ((0.17, -4.08, 0.98), 0.06, 0.05)], "sombre", n=5)                                                   # narine
    return m
