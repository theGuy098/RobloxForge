"""Chaîne bestiaire_d : singes (Quadrupede). Outils sculpture_b / anatomie_b en lecture seule."""
import math

from mathutils import Vector as V

from chaine_d_oiseaux import teintes
from sculpture_b import courbe


def singe_des_recifs(m):
    from anatomie_b import gueule, jambe_arriere, jambe_avant, meche, pivots_quadrupede
    teintes(m, corps=(70, 214, 140), teal=(36, 150, 106), ventre=(186, 255, 191), cristal=(240, 50, 150), bouche=(120, 30, 70), oeil=(255, 226, 70))
    pivots_quadrupede(m, (0, 1.2, 1.9), (0, 0.1, 2.7), (0, -1.0, 3.0), (0, -1.6, 3.0), (0, -1.9, 2.95), (0, -2.35, 2.95), (0, 1.9, 1.9), (0, 2.5, 1.7))
    # tronc : croupe basse, dos voûté, grosse bosse d'épaules
    m.loft([((0, 1.9, 1.85), 0.55, 0.5), ((0, 1.2, 1.9), 0.95, 0.85), ((0, 0.3, 2.45), 1.05, 0.95), ((0, -0.5, 3.0), 1.4, 1.15), ((0, -1.2, 3.05), 1.15, 1.0)],
           lambda f: "ventre" if f.h < -0.55 and f.i >= 2 else "corps", n=10,
           arts=["Bassin", "Colonne", "Colonne", "Poitrine"], bruit=0.05)
    with m.art("Colonne"):
        for k, (x, y, h) in enumerate(((0, -0.9, 1.4), (0.45, -0.35, 1.15), (-0.45, -0.3, 1.1), (0, 0.2, 1.0), (0.35, 0.7, 0.8), (-0.35, 0.8, 0.7))):   # crête de cristaux de récif
            m.corne("cristal", [(x, y, 3.0 - 0.1 * k + (0.35 if y < 0 else 0)), (x * 0.7, y + 0.1, 3.0 + h - 0.1 * k + (0.35 if y < 0 else 0))], 0.24, n=4)
    with m.art("Poitrine"):
        with m.miroir():
            m.bloc("corps", (1.45, -0.95, 3.3), (0.95, 1.0, 0.85), n=7)
            m.bloc("corps", (1.5, -1.1, 2.7), (0.85, 0.9, 0.9), n=7)
    with m.art("Poitrine"):
        with m.miroir():
            for r, z in enumerate((2.75, 2.45, 2.15)):                                            # plastron menthe : plaques qui se recouvrent
                for x in (0.0 if r % 2 == 0 else 0.4, 0.8 if r % 2 == 0 else 1.0):
                    meche(m, "ventre", (x * 0.75, -1.65 - 0.05 * r, z + 0.2), (x * 0.25, -0.2, -1), 0.8, 0.4, 0.15, cote=(1, 0, 0), n=4)
    jambe_avant(m, (1.3, -0.9, 3.1), (2.0, -1.5, 1.7), (1.55, -2.0, 0.45), (0.85, 0.68, 0.55), ("corps", "corps", "ivoire"), (0.52, 0.95, 0.45, 0.45))
    jambe_arriere(m, (0.85, 1.3, 1.95), (1.05, 0.85, 1.15), (1.05, 1.5, 0.65), (1.0, 1.35, 0.3), (0.68, 0.46, 0.36, 0.32), ("corps", "corps", "ivoire"), (0.46, 0.85, 0.38, 0.38))
    # tête énorme : masque menthe, gueule grande ouverte, barbiche, oreilles-disques roses
    def gros(sec, k=1.35, c=V((0, -2.3, 3.2))):
        return [(c + (V(t[0]) - c) * k,) + tuple(x * k for x in t[1:]) for t in sec]
    haut = [((0, -1.75, 3.6), 0.95, 0.95), ((0, -2.3, 3.75), 1.3, 1.1, 0.9), ((0, -2.9, 3.55), 1.05, 0.9, 0.65), ((0, -3.4, 3.25), 0.65, 0.52, 0.42), ((0, -3.8, 3.0), 0.42, 0.3, 0.3)]
    bas = [((0, -2.5, 2.8), 0.75, 0.16, 0.36), ((0, -3.0, 2.7), 0.66, 0.14, 0.32), ((0, -3.5, 2.68), 0.46, 0.1, 0.22)]
    haut, bas = gros(haut), gros(bas)
    def court(sec):
        r = []
        for i, t in enumerate(sec):
            c = V(t[0])
            c.y = -2.3 + (c.y + 2.3) * 0.72
            e = 1.0 + 0.12 * max(0, i - 1)
            r.append((c,) + tuple(x * e for x in t[1:]))
        return r
    haut, bas = court(haut), court(bas)
    gueule(m, haut, bas, (0, -2.45, 3.0), 0.8,
           lambda f: "bouche" if f.h < -0.62 and f.i >= 2 else "ventre" if f.i >= 2 and f.h < 0.35 else "corps",
           lambda f: "bouche" if f.h > 0.62 else "ventre",
           dents_haut=((0.7, 0.85, 0.5), (0.85, 0.7, 0.4), (0.95, 0.4, 0.3)), dents_bas=((0.55, 0.85, 0.42), (0.78, 0.8, 0.34), (0.95, 0.5, 0.26)), r_dent=0.11, langue="bouche")
    with m.art("Tete"):
        m.loft([((0, -3.65, 3.0), 0.5, 0.26), ((0, -3.85, 2.95), 0.44, 0.24)], "sombre", n=6, debut="rond", fin="rond")             # truffe
        with m.miroir():
            m.oeil((0.9, -3.3, 3.9), (0.35, -0.9, 0.2), 0.48, 0.48, incl=0.35)
            m.loft([((0.16, -3.9, 4.28), 0.13, 0.12), ((0.68, -3.78, 4.45), 0.34, 0.2), ((1.35, -3.2, 4.4), 0.18, 0.13)], "sombre", n=6, cote=(0, 1, 0))
            m.bloc("corps", (1.85, -2.3, 4.3), (0.2, 1.15, 1.15), n=8, axe=(1, 0, 0))                    # oreille-disque
            m.bloc("cristal", (2.02, -2.35, 4.3), (0.12, 0.85, 0.85), n=8, axe=(1, 0, 0))
            for z, L in ((3.4, 0.9), (3.1, 1.0)):                                                      # favoris
                meche(m, "ventre", (1.4, -2.7, z + 0.2), (0.8, 0.9, -0.25), L * 1.2, 0.45, 0.14, cote=(0, 0.3, 1))
    with m.art("Machoire"):
        with m.miroir():
            pass
        for k, (x, L) in enumerate(((-0.35, 0.8), (-0.12, 1.1), (0.12, 1.1), (0.35, 0.8))):            # barbiche menthe
            meche(m, "ventre", (x * 1.4, -3.5, 2.3), (x * 0.3, -0.35, -1), L * 1.3, 0.42, 0.15, cote=(1, 0, 0), n=4)
    # queue qui s'enroule et finit en bouquet de cristaux
    with m.art("Queue1"):
        m.loft(courbe([((0, 1.8, 1.9), 0.42, 0.4), ((0, 2.3, 1.85), 0.34, 0.32), ((0, 2.5, 1.7), 0.3, 0.28)], 2), "corps", n=6, debut="rond", fin="rond", bruit=0.04)
    with m.art("Queue2"):
        c = courbe([((0, 2.5, 1.7), 0.3, 0.28), ((0, 3.3, 1.9), 0.26, 0.24), ((0, 3.7, 2.7), 0.24, 0.22), ((0, 3.5, 3.4), 0.2, 0.2)], 2)
        m.loft(c, "corps", n=6, debut="rien", fin="rond", bruit=0.04)
        for dx, h in ((0, 1.1), (0.25, 0.85), (-0.25, 0.85)):
            m.corne("cristal", [(dx * 0.3, 3.5, 3.4), (dx * 1.2, 3.5, 3.4 + h)], 0.2, n=4)
    return m
