"""Chaîne bestiaire_d : spectres (Flottant : Corps, Tete, BrasG, BrasD). Outils sculpture_b / anatomie_b en lecture seule."""
import math

from mathutils import Vector as V

from chaine_d_oiseaux import teintes
from sculpture_b import courbe


def maillon(m, role, c, plan, l=0.5, h=0.82, r=0.085):
    """Un maillon de chaîne : boucle fermée de 8 segments à section triangulaire, dans le plan XZ (plan 0) ou YZ (plan 1)."""
    sec = []
    for j in range(9):
        a = j / 8 * math.tau
        u, w = math.cos(a) * l / 2, math.sin(a) * h / 2
        sec.append((V(c) + (V((u, 0, w)) if plan == 0 else V((0, u, w))), r, r))
    m.loft(sec, role, n=3, debut="rien", fin="rien")


def esprit_des_falaises(m):
    from anatomie_b import collerette, gueule, meche, plume
    teintes(m, corps=(96, 222, 214), teal=(36, 120, 148), glace=(204, 242, 255), orange=(250, 108, 37), fer=(150, 156, 172), bouche=(30, 44, 72),
            oeil=(255, 176, 40), neon=("oeil", "orange"))
    m.pivot("Corps", (0, 0.0, 2.6))
    m.pivot("Tete", (0, -0.25, 4.0))
    with m.art("Corps"):
        # corps en goutte : dos vert profond, flancs aqua, ventre et queue de brume en glace
        m.loft([((0, 0.9, 0.0), 0, 0), ((0, 0.55, 0.8), 0.4, 0.34), ((0, 0.25, 1.7), 0.85, 0.75), ((0, 0.0, 2.7), 1.2, 1.0), ((0, -0.05, 3.5), 1.25, 1.05), ((0, -0.1, 3.9), 0.95, 0.8)],
               lambda f: "glace" if f.t < 0.3 or (f.h > 0.45 and f.t > 0.35) else "teal" if f.h < -0.4 else "corps", n=10, debut="pointe", bruit=0.05)
        # jupe : trois rangs d'éclats pendants qui se recouvrent, du vert profond à la glace
        for z, rx, rz, nb, L, ro in ((2.5, 1.1, 0.9, 9, 1.3, "teal"), (1.7, 0.85, 0.7, 8, 1.25, "corps"), (0.95, 0.55, 0.45, 6, 1.0, "glace")):
            collerette(m, ro, (0, 0.1, z), (0, 0.15, -1), rx, rz, nb, L, 0.55, 0.14, ouverture=0.3)
        # coeur fendu cerné d'éclats
        m.bloc("orange", (0, -1.05, 3.0), (0.42, 0.3, 0.62), n=6, k=2)
        with m.miroir():
            for dx, dz, dxo, dzo in ((0.5, 0.0, 0.8, 0.0), (0.38, 0.55, 0.5, 0.9), (0.38, -0.55, 0.5, -0.9)):
                meche(m, "glace", (dx, -1.05, 3.0 + dz), (dxo, -0.5, dzo), 0.8, 0.28, 0.12, cote=(0, 1, 0.2), n=4)
        # tiges de spores : bulbes orange
        for x, h in ((-0.55, 5.4), (0.1, 5.9), (0.6, 5.2)):
            m.loft(courbe([((x, 0.8, 3.5), 0.13, 0.13), ((x * 1.5, 1.2, (3.5 + h) / 2), 0.11, 0.11), ((x * 1.8, 1.1, h), 0.1, 0.1)], 2), "teal", n=4, debut="rond", fin="rien")
            m.bloc("orange", (x * 1.8, 1.08, h + 0.25), (0.3, 0.3, 0.38), n=6, k=2)
        with m.miroir():                                                                         # éclats de falaise sur les épaules
            for k, (dx, L) in enumerate(((0.2, 1.6), (0.7, 1.3), (1.1, 1.0))):
                plume(m, lambda f: "glace", (0.95 + dx * 0.4, 0.1, 4.0), (0.5 + dx, 0.15, 1.0), L, 0.45, 0.13, (0, 1, 0), tombe=0.0)
    # tête énorme, gueule béante
    haut = [((0, 0.35, 4.55), 0.85, 0.85), ((0, -0.3, 4.75), 1.2, 1.05, 0.95), ((0, -0.95, 4.6), 1.0, 0.85, 0.7), ((0, -1.45, 4.3), 0.75, 0.55, 0.45), ((0, -1.6, 4.0), 0.5, 0.2, 0.2)]
    bas = [((0, -0.6, 3.6), 0.78, 0.16, 0.34), ((0, -1.1, 3.5), 0.66, 0.14, 0.32), ((0, -1.55, 3.55), 0.44, 0.1, 0.22)]
    with m.art("Tete"):
        gueule(m, haut, bas, (0, -0.4, 4.0), 0.5,
               lambda f: "bouche" if f.h < -0.62 and f.i >= 2 else "glace" if f.i >= 2 and f.h < 0.3 else "teal" if f.h > 0.55 else "corps",
               lambda f: "bouche" if f.h > 0.62 else "corps",
               dents_haut=((0.55, 0.85, 0.5), (0.7, 0.85, 0.45), (0.85, 0.75, 0.38), (0.97, 0.45, 0.3)), dents_bas=((0.45, 0.85, 0.42), (0.68, 0.85, 0.36), (0.9, 0.6, 0.28)),
               r_dent=0.1, art_bas="Tete", fin="rond", langue="orange")
        m.pivot("Tete", (0, -0.25, 4.0))
        m.pivots.pop("Machoire", None)
        with m.miroir():
            m.oeil((0.78, -0.95, 4.75), (0.6, -0.78, 0.1), 0.4, 0.38, incl=0.4)
            m.loft([((0.15, -1.3, 5.05), 0.1, 0.09), ((0.55, -1.15, 5.2), 0.28, 0.16), ((1.05, -0.75, 5.15), 0.14, 0.1)], "sombre", n=6, cote=(0, 1, 0))
        for k in range(7):                                                                       # couronne d'éclats de falaise
            f = k / 6 - 0.5
            plume(m, lambda g: "glace" if k % 2 == 0 else "teal", (f * 1.6, 0.1, 5.2), (f * 1.2, 0.5, 1.0), 1.9 - abs(f) * 1.0, 0.5, 0.13, (1, 0, 0), tombe=0.15)
    # bras massifs, manchettes de fer, mains à griffes de glace, chaînes en maillons
    with m.miroir():
        e, co, po = V((1.35, -0.1, 3.4)), V((1.85, -0.55, 2.55)), V((1.6, -1.0, 1.85))
        m.pivot2("Bras", e)
        with m.art("BrasG"):
            m.bloc("teal", e + V((0, 0, 0.1)), (0.7, 0.65, 0.6), n=7)                            # épaulière
            m.loft([(e, 0.58, 0.55), (co, 0.5, 0.47), (po, 0.42, 0.4)], lambda f: "teal" if f.i == 0 else "corps", n=7, bruit=0.05)
            m.loft([(po + V((0, 0.1, 0.25)), 0.56, 0.56), (po + V((0, -0.05, -0.1)), 0.56, 0.56)], "fer", n=7, debut="plat", fin="plat")      # manchette
            m.bloc("corps", po + V((0, -0.25, -0.35)), (0.5, 0.55, 0.48), n=7)
            for dx in (-0.25, 0.0, 0.25):
                m.griffe("glace", po + V((dx, -0.7, -0.5)), (dx * 0.5, -0.8, -0.6), 0.6, 0.13, chute=0.5)
            m.griffe("glace", po + V((0.4, -0.35, -0.4)), (0.8, -0.5, -0.4), 0.5, 0.12, chute=0.4)
            top = po + V((0.35, 0.25, -0.2))
            for k in range(3):
                maillon(m, "fer", top + V((0, 0, -0.62 * k - 0.3)), k % 2)
            m.bloc("fer", top + V((0, 0, -2.0)), (0.28, 0.28, 0.28), n=6, k=2)                   # boulet brisé au bout
    return m
