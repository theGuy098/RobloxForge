"""Chaîne bestiaire_d : oiseaux (Volant). Outils sculpture_b / anatomie_b (lecture seule). Description dans descriptions/<id>.md."""
import math

from mathutils import Vector as V

from sculpture_b import courbe

IVOIRE = (250, 240, 214)
SOMBRE = (46, 38, 58)


def teintes(m, neon=("oeil",), **roles):
    m.couleur("ivoire", IVOIRE, "SmoothPlastic")
    m.couleur("sombre", SOMBRE, "SmoothPlastic")
    for r, c in roles.items():
        m.couleur(r, c, "Neon" if r in neon else "SmoothPlastic")


def hor(d):
    """Largeur d'une plume qui part dans la direction d : horizontale, perpendiculaire à d."""
    return (-d[1], d[0], 0.0) if abs(d[0]) + abs(d[1]) > 0.05 else (1, 0, 0)


def perroquet_des_dunes(m):
    from anatomie_b import collerette, gueule, meche, plume
    teintes(m, corps=(46, 206, 226), azur=(26, 112, 204), clair=(186, 255, 226), rouge=(244, 48, 44), bec=(244, 206, 120), bouche=(150, 26, 60),
            or_=(255, 196, 44), oeil=(255, 214, 40))
    m.pivot("Corps", (0, 0.4, 2.0))
    m.pivot("Tete", (0, -0.55, 3.0))
    # tronc dressé : dos azur, flancs turquoise, ventre menthe
    with m.art("Corps"):
        m.loft([((0, 0.85, 1.3), 0.4, 0.34), ((0, 0.55, 1.75), 0.9, 0.82), ((0, 0.1, 2.4), 1.05, 0.98), ((0, -0.35, 3.0), 0.88, 0.86)],
               lambda f: "clair" if f.h > 0.35 else "azur" if f.h < -0.45 else "corps", n=10, bruit=0.05)
        # plastron : trois rangs de plaques menthe qui se recouvrent
        for z, L, nb in ((2.95, 1.0, 5), (2.55, 0.95, 5), (2.15, 0.85, 4)):
            with m.miroir():
                for k in range(nb // 2 + 1):
                    x = 0.3 * (k + (0.5 if nb % 2 == 0 else 0))
                    meche(m, "clair", (x, -0.82 + 0.1 * (2.95 - z), z), (x * 0.3, -0.25, -1), L, 0.36, 0.14, cote=(1, 0.1 * x, 0), n=4)
        # queue : longues plumes azur à bout rouge
        for k in range(5):
            x = (k - 2) / 2
            d = (x * 0.35, 1.0, -0.62 - abs(x) * 0.08)
            plume(m, lambda f: "rouge" if f.i == 2 else "azur", (x * 0.2, 1.0, 1.4), d, 3.1 - abs(x) * 0.7, 0.4, 0.09, hor(d), tombe=0.05)
        # manteau : plaques azur
        with m.miroir():
            for y, z, L in ((0.75, 2.6, 0.9), (0.95, 2.15, 0.9), (1.0, 1.7, 0.8)):
                meche(m, "azur", (0.35, y, z), (0.25, 0.5, -0.55), L, 0.4, 0.15, cote=(1, 0.2, 0.2), n=4)
    # tête énorme, bec-crochet ouvert
    haut = [((0, -0.5, 3.55), 0.8, 0.8), ((0, -1.05, 3.7), 1.18, 1.0, 0.78), ((0, -1.7, 3.68), 0.95, 0.8, 0.55), ((0, -2.25, 3.58), 0.55, 0.62, 0.5),
            ((0, -2.8, 3.4), 0.44, 0.52, 0.4), ((0, -3.15, 2.95), 0.3, 0.38, 0.3), ((0, -3.0, 2.2), 0, 0)]
    bas = [((0, -1.3, 3.1), 0.62, 0.12, 0.3), ((0, -1.9, 3.02), 0.52, 0.1, 0.3), ((0, -2.45, 3.0), 0.4, 0.09, 0.26), ((0, -2.85, 3.05), 0.2, 0.07, 0.16)]
    with m.art("Tete"):
        gueule(m, haut, bas, (0, -1.25, 3.25), 0.42,
               lambda f: "bouche" if f.h < -0.62 and f.i >= 2 else "bec" if f.i >= 3 else "clair" if f.i == 2 else "corps" if f.h < 0.55 else "azur",
               lambda f: "bouche" if f.h > 0.62 else "sombre" if f.i < 2 else "bec",
               dents_haut=((0.5, 0.8, 0.16), (0.62, 0.8, 0.16)), dents_bas=((0.5, 0.8, 0.14), (0.75, 0.8, 0.12)), r_dent=0.065, art_bas="Tete", fin="pointe", langue="bouche")
        m.pivot("Tete", (0, -0.55, 3.0))
        m.pivots.pop("Machoire", None)
        with m.miroir():
            m.oeil((0.9, -1.55, 3.78), (0.75, -0.62, 0.12), 0.34, 0.34, incl=0.38)
            m.loft([((0.2, -2.2, 4.0), 0.1, 0.09), ((0.55, -1.95, 4.2), 0.26, 0.15), ((1.0, -1.45, 4.22), 0.14, 0.1)], "sombre", n=6, cote=(0, 1, 0))     # sourcil
            for j, (z, L) in enumerate(((3.6, 1.0), (3.3, 1.1))):                            # joues : plaques turquoise qui partent en arrière
                meche(m, "corps", (1.0, -0.9 + 0.3 * j, z), (0.9, 0.9, -0.2), L, 0.34, 0.14, cote=(0, 0.3, 1))
        for k in range(7):                                                                   # crête en flamme
            f = k / 6 - 0.5
            d = (f * 1.5, -0.2 - f * f * 0.6, 1.0)
            plume(m, lambda g: "clair" if g.i == 2 and k in (1, 3, 5) else "rouge", (f * 0.55, -0.9, 4.3), d, 2.1 - abs(f) * 0.8, 0.4, 0.11, (1, 0, 0), tombe=0.2)
    # ailes en éventail : couvertures menthe, secondaires turquoise/azur, primaires azur à bout rouge
    with m.miroir():
        e, c, b = V((0.85, 0.1, 2.9)), V((1.75, 0.4, 3.25)), V((2.65, 0.0, 2.75))
        m.pivot2("Aile", e)
        m.pivot2("BoutAile", b)
        with m.art("AileG"):
            m.loft([(e - V((0.2, 0, 0.1)), 0.42, 0.36), (c, 0.42, 0.36), (b, 0.3, 0.26)], "corps", n=6, cote=(0, 1, 0), bruit=0.05)
            for k in range(7):
                f = (k + 0.3) / 7
                p = (e.lerp(c, f * 2) if f < 0.5 else c.lerp(b, f * 2 - 1)) + V((0, 0.2, -0.05))
                d = (0.15 + 0.25 * f, 1.0, -0.35 - 0.2 * f)
                plume(m, lambda g: "azur" if g.i == 2 else "corps", p, d, 2.2 - 0.4 * abs(f - 0.35), 1.0, 0.14, hor(d), tombe=0.1)
            for k in range(4):
                p = e.lerp(c, 0.1 + 0.25 * k) + V((0, -0.05, 0.25))
                meche(m, "clair", p, (0.4, 0.8, -0.2), 1.0, 0.46, 0.15, cote=(0, 0, 1))
        with m.art("BoutAileG"):
            m.loft([(c.lerp(b, 0.7), 0.3, 0.26), (b + V((0.15, 0, 0)), 0.22, 0.2)], "azur", n=6, cote=(0, 1, 0))
            for k in range(6):
                f = k / 5
                a = -0.1 + 1.45 * f
                d = (math.cos(a), math.sin(a), -0.15 - 0.3 * f)
                plume(m, lambda g: "rouge" if g.i == 2 else "azur", b, d, 2.6 - 0.4 * f, 1.05, 0.14, hor(d), tombe=0.12)
    # pattes : cuissot menthe, tarse crème cerclé d'or, grosse patte à griffes
    with m.miroir():
        h, a, p = V((0.5, 0.1, 1.5)), V((0.55, 0.0, 0.5)), V((0.55, -0.1, 0.0))
        m.pivot2("Serre", h)
        with m.art("SerreG"):
            m.loft([(h + V((0, 0, 0.35)), 0.5, 0.55), (h, 0.55, 0.62), (h.lerp(a, 0.55), 0.3, 0.3)], "clair", n=7, fin="rond", bruit=0.05)
            m.loft([(h.lerp(a, 0.45), 0.2, 0.2), (a, 0.22, 0.22), (p + V((0, 0, 0.15)), 0.2, 0.2)], "ivoire", n=6, debut="rien", fin="rond")
            m.loft([(a + V((0, 0, 0.12)), 0.27, 0.27), (a + V((0, 0, -0.1)), 0.27, 0.27)], "or_", n=6, debut="plat", fin="plat")
            m.patte("ivoire", (p.x, -0.15, 0), 0.42, 1.0, 0.22, griffes="ivoire", doigts=3, gl=0.5)
            m.griffe("ivoire", (p.x, 0.42, 0.08), (0, 1, 0), 0.4, 0.1, chute=0.2)
    return m


def pie_des_marees(m):
    from anatomie_b import collerette, gueule, meche, plume
    teintes(m, corps=(150, 40, 224), dos=(66, 30, 128), clair=(190, 168, 255), vert=(40, 225, 90), bec=(240, 222, 170), bouche=(150, 30, 80), perle=(250, 246, 255),
            oeil=(60, 255, 110))
    m.pivot("Corps", (0, 0.3, 2.1))
    m.pivot("Tete", (0, -1.0, 2.6))
    with m.art("Corps"):
        m.loft([((0, 1.7, 2.0), 0.4, 0.36), ((0, 0.9, 2.05), 0.82, 0.8), ((0, 0.0, 2.15), 1.0, 0.95), ((0, -0.8, 2.4), 0.9, 0.9)],
               lambda f: "dos" if f.h > 0.3 else "clair" if f.h < -0.4 else "corps", n=10, bruit=0.05)
        for y, z, L in ((-0.1, 2.9, 0.9), (0.5, 2.85, 0.95), (1.1, 2.7, 0.9)):                  # manteau : plaques violettes sur le dos indigo
            with m.miroir():
                meche(m, "corps", (0.4, y, z), (0.3, 0.7, -0.25), L, 0.4, 0.15, cote=(1, 0, 0.2), n=4)
        for x, z in ((0, 1.55), (0.4, 1.75)):                                                    # plastron lavande en plaques
            with m.miroir():
                meche(m, "clair", (x, -0.95, z + 0.45), (x * 0.3, -0.2, -1), 0.9, 0.38, 0.15, cote=(1, 0, 0), n=4)
        for k in range(5):                                                                       # queue énorme à bout vert
            x = (k - 2) / 2
            d = (x * 0.3, 1.0, 0.28 - abs(x) * 0.2)
            plume(m, lambda f: "vert" if f.i == 2 else ("dos" if k % 2 == 0 else "corps"), (x * 0.25, 1.6, 2.05), d, 5.4 - abs(x) * 1.6, 0.62, 0.11,
                  (-d[1], d[0], 0.8), tombe=-0.08)
    haut = [((0, -0.6, 2.95), 0.85, 0.85), ((0, -1.15, 3.1), 1.3, 1.15, 0.9), ((0, -1.8, 3.05), 1.05, 0.9, 0.62), ((0, -2.4, 2.95), 0.6, 0.6, 0.48),
            ((0, -3.2, 2.85), 0.46, 0.5, 0.36), ((0, -4.0, 2.55), 0, 0)]
    bas = [((0, -2.0, 2.5), 0.62, 0.1, 0.3), ((0, -2.75, 2.45), 0.5, 0.09, 0.26), ((0, -3.45, 2.42), 0.3, 0.08, 0.2)]
    with m.art("Tete"):
        m.loft([((0, -0.4, 2.55), 0.95, 0.9), ((0, -0.8, 2.75), 0.9, 0.85)], "corps", n=8, debut="rond", fin="rien", bruit=0.04)
        gueule(m, haut, bas, (0, -1.9, 2.72), 0.42,
               lambda f: "bouche" if f.h < -0.62 and f.i >= 2 else "bec" if f.i >= 3 else "clair" if f.i == 2 and f.h < 0.2 else "dos" if f.h > 0.5 else "corps",
               lambda f: "bouche" if f.h > 0.62 else "bec",
               dents_haut=((0.55, 0.8, 0.17), (0.7, 0.8, 0.17)), dents_bas=((0.45, 0.8, 0.15), (0.7, 0.8, 0.13)), r_dent=0.07, art_bas="Tete", fin="pointe", langue="bouche")
        m.pivot("Tete", (0, -1.0, 2.6))
        m.pivots.pop("Machoire", None)
        m.bloc("perle", (0, -3.0, 2.3), (0.3, 0.3, 0.3), n=7, k=2)                              # la perle volée, coincée dans le bec
        with m.miroir():
            m.oeil((0.95, -1.6, 3.2), (0.75, -0.62, 0.15), 0.4, 0.4, incl=0.4)
            m.loft([((0.2, -2.15, 3.5), 0.1, 0.09), ((0.6, -1.95, 3.7), 0.28, 0.15), ((1.1, -1.4, 3.7), 0.14, 0.1)], "sombre", n=6, cote=(0, 1, 0))
            plume(m, lambda f: "vert" if f.i == 2 else "dos", (0.55, -1.2, 3.8), (0.5, 0.3, 1.0), 2.1, 0.55, 0.13, (1, 0, 0), tombe=0.1)          # oreille pointue
            plume(m, "clair", (0.5, -1.25, 3.7), (0.4, 0.25, 1.0), 1.2, 0.3, 0.13, (1, 0, 0))
        for x in (-0.3, 0.0, 0.3):                                                               # aigrettes qui filent sur le dos
            plume(m, lambda f: "vert" if f.i == 2 else "clair", (x, -0.9, 3.7), (x * 0.4, 1.0, 0.25), 2.8, 0.3, 0.09, (1, 0, 0), tombe=0.1)
        for r, (z, L, ro, y) in enumerate(((2.55, 1.2, "clair", -0.75), (2.3, 1.15, "corps", -0.55))):      # collerette : deux rangs de plaques
            collerette(m, ro, (0, y, z), (0, 0.15, -1), 1.1, 0.95, 8, L, 0.45, 0.15, ouverture=0.45 + 0.2 * r)
    with m.miroir():
        e, c, b = V((0.8, 0.1, 2.8)), V((1.5, 0.7, 3.7)), V((2.4, 0.4, 3.3))
        m.pivot2("Aile", e)
        m.pivot2("BoutAile", b)
        with m.art("AileG"):
            m.loft([(e - V((0.2, 0, 0.1)), 0.42, 0.36), (c, 0.4, 0.34), (b, 0.3, 0.26)], "corps", n=6, cote=(0, 1, 0), bruit=0.05)
            for k in range(7):
                f = (k + 0.3) / 7
                p = (e.lerp(c, f * 2) if f < 0.5 else c.lerp(b, f * 2 - 1)) + V((0, 0.2, -0.05))
                d = (0.15 + 0.25 * f, 1.0, -0.2 - 0.15 * f)
                plume(m, lambda g: "dos" if g.i == 2 else "corps", p, d, 2.3 - 0.4 * abs(f - 0.35), 1.0, 0.14, hor(d), tombe=0.1)
            for k in range(3):
                meche(m, "clair", e.lerp(c, 0.15 + 0.35 * k) + V((0, 0, 0.25)), (0.4, 0.8, 0.1), 1.0, 0.46, 0.15, cote=(0, 0, 1))
        with m.art("BoutAileG"):
            m.loft([(c.lerp(b, 0.7), 0.3, 0.26), (b + V((0.15, 0, 0)), 0.22, 0.2)], "dos", n=6, cote=(0, 1, 0))
            for k in range(6):
                f = k / 5
                a = -0.1 + 1.4 * f
                d = (math.cos(a), math.sin(a), 0.4 - 0.45 * f)
                plume(m, lambda g: "vert" if g.i == 2 else "dos", b, d, 2.6 - 0.4 * f, 1.1, 0.14, hor(d), tombe=0.1)
        h, a, p = V((0.55, 0.1, 1.55)), V((0.58, 0.0, 0.55)), V((0.58, -0.1, 0.0))
        m.pivot2("Serre", h)
        with m.art("SerreG"):
            m.loft([(h + V((0, 0, 0.35)), 0.55, 0.6), (h, 0.6, 0.66), (h.lerp(a, 0.6), 0.32, 0.32)], "corps", n=7, fin="rond", bruit=0.05)
            m.loft([(h.lerp(a, 0.5), 0.2, 0.2), (a, 0.23, 0.23), (p + V((0, 0, 0.15)), 0.21, 0.21)], "bec", n=6, debut="rien", fin="rond")
            m.patte("bec", (p.x, -0.15, 0), 0.44, 1.0, 0.24, griffes="ivoire", doigts=3, gl=0.5)
            m.griffe("ivoire", (p.x, 0.45, 0.08), (0, 1, 0), 0.4, 0.1, chute=0.2)
    return m


def paon_de_cristal(m):
    from anatomie_b import gueule, meche, plume
    teintes(m, corps=(200, 70, 190), dos=(110, 30, 120), cristal=(250, 250, 255), or_=(255, 200, 70), bouche=(150, 26, 70), oeil=(255, 214, 60))
    m.pivot("Corps", (0, 0.3, 2.1))
    m.pivot("Tete", (0, -0.7, 3.2))
    with m.art("Corps"):
        m.loft([((0, 1.0, 1.5), 0.42, 0.38), ((0, 0.6, 1.85), 0.9, 0.82), ((0, 0.1, 2.4), 1.05, 0.98), ((0, -0.35, 3.0), 0.82, 0.82)],
               lambda f: "cristal" if f.h > 0.4 else "dos" if f.h < -0.5 else "corps", n=10, bruit=0.05)
        for z, nb in ((2.9, 2), (2.55, 3), (2.2, 2), (1.85, 2)):                                   # plastron d'écailles de cristal qui se recouvrent
            with m.miroir():
                for k in range(nb // 2 + 1):
                    x = 0.33 * (k + (0.5 if nb % 2 == 0 else 0))
                    meche(m, "cristal", (x, -0.85 + 0.1 * (2.9 - z), z + 0.2), (x * 0.3, -0.2, -1), 0.85, 0.4, 0.14, cote=(1, 0, 0), n=4)
        # la roue : deux couches de lames-cristaux en éventail dressé, bouts dorés
        for couche, (nb, L, l, ouv) in enumerate(((13, 4.3, 0.62, 80), (11, 3.2, 0.55, 70))):
            for k in range(nb):
                a = math.radians((k / (nb - 1) - 0.5) * 2 * ouv)
                d = (math.sin(a), 0.22 + 0.12 * couche, math.cos(a))
                plume(m, lambda f: "or_" if f.i == 2 else ("cristal" if couche == 0 else "corps"), (math.sin(a) * 0.3, 1.05 + 0.1 * couche, 1.9), d, L * (1 - 0.18 * abs(math.sin(a))), l, 0.13,
                      (math.cos(a), 0, -math.sin(a)))
    # cou épais en S, tête massive, bec doré ouvert
    ligne = courbe([((0, -0.3, 2.85), 0.62, 0.6), ((0, -0.5, 3.35), 0.5, 0.5), ((0, -0.95, 3.8), 0.5, 0.5)], 3)
    haut = [((0, -0.7, 4.35), 0.9, 0.9), ((0, -1.3, 4.5), 1.25, 1.1, 0.88), ((0, -1.95, 4.4), 1.0, 0.88, 0.6), ((0, -2.5, 4.3), 0.55, 0.58, 0.46),
            ((0, -3.0, 4.0), 0.36, 0.4, 0.3), ((0, -3.1, 3.5), 0, 0)]
    bas = [((0, -1.8, 3.85), 0.6, 0.1, 0.3), ((0, -2.35, 3.78), 0.44, 0.09, 0.26), ((0, -2.9, 3.74), 0.22, 0.07, 0.16)]
    with m.art("Tete"):
        m.loft(ligne, lambda f: "cristal" if f.h > 0.5 else "corps", n=8, debut="rond", fin="rond", bruit=0.04)
        gueule(m, haut, bas, (0, -1.75, 4.0), 0.45,
               lambda f: "bouche" if f.h < -0.62 and f.i >= 2 else "or_" if f.i >= 3 else "cristal" if f.i == 2 and f.h < 0.1 else "dos" if f.h > 0.45 else "corps",
               lambda f: "bouche" if f.h > 0.62 else "or_",
               dents_haut=((0.55, 0.8, 0.15), (0.7, 0.8, 0.15)), dents_bas=((0.5, 0.8, 0.14), (0.75, 0.8, 0.12)), r_dent=0.065, art_bas="Tete", fin="pointe", langue="bouche")
        m.pivot("Tete", (0, -0.7, 3.2))
        m.pivots.pop("Machoire", None)
        with m.miroir():
            m.oeil((0.95, -1.7, 4.55), (0.75, -0.62, 0.1), 0.38, 0.38, incl=0.35)
            m.dome("cristal", [(0.7, -2.15, 4.95), (1.2, -1.8, 4.95), (1.25, -1.5, 4.85), (0.7, -2.0, 4.85)], (0, 0, 1), fond=0.05, releve=0.04) if False else None
            m.loft([((0.2, -2.25, 4.95), 0.1, 0.09), ((0.6, -2.0, 5.1), 0.28, 0.15), ((1.1, -1.5, 5.1), 0.14, 0.1)], "dos", n=6, cote=(0, 1, 0))
            m.loft([((0.55, -2.2, 4.18), 0.1, 0.06), ((0.85, -2.0, 4.2), 0.26, 0.07), ((1.1, -1.65, 4.2), 0.1, 0.05)], "cristal", n=5, cote=(0, 1, 0))     # croissant blanc sous l'oeil
        for k in range(7):                                                                       # crête de cristaux dorés à pointe blanche
            f = k / 6 - 0.5
            plume(m, lambda g: "cristal" if g.i == 2 else "or_", (f * 0.6, -1.2, 5.3), (f * 1.3, -0.1, 1.0), 2.0 - abs(f) * 1.1, 0.42, 0.13, (1, 0, 0), tombe=0.0)
    with m.miroir():
        e, b = V((0.85, 0.15, 2.9)), V((1.2, 0.85, 1.9))
        m.pivot2("Aile", e)
        m.pivot2("BoutAile", b)
        with m.art("AileG"):                                                                     # aile repliée en cape qui pend
            m.loft([(e + V((0, -0.1, 0.1)), 0.5, 0.42), (e.lerp(b, 0.5) + V((0.1, 0, 0)), 0.46, 0.4), (b, 0.36, 0.3)], "dos", n=6, cote=(0, 1, 0), bruit=0.05)
            for k in range(5):
                f = (k + 0.3) / 5
                p = e.lerp(b, f) + V((0.28, 0.05, -0.05))
                plume(m, lambda g: "corps" if g.i == 2 else "dos", p, (0.12, 0.45, -1.0), 2.0 - 0.3 * abs(f - 0.4), 0.78, 0.11, (0, 1, 0), tombe=0.0)
            for k in range(3):
                meche(m, "corps", e.lerp(b, 0.1 + 0.4 * k) + V((0.2, 0, 0.15)), (0.1, 0.6, -0.8), 1.0, 0.46, 0.15, cote=(0, 1, 0))
        with m.art("BoutAileG"):
            m.loft([(b + V((0, 0, 0.1)), 0.34, 0.28), (b + V((0.05, 0.25, -0.1)), 0.26, 0.22)], "dos", n=6, cote=(0, 1, 0))
            for k in range(5):
                f = k / 4
                d = (0.05 + 0.1 * f, 0.7 + 0.5 * f, -0.7 - 0.2 * f)
                plume(m, lambda g: "or_" if g.i == 2 else "dos", b + V((0.1 * f, 0.05, 0)), d, 2.2 - 0.2 * f, 0.7, 0.11, (0, 1, 0))
        h, a, p = V((0.55, 0.1, 1.55)), V((0.58, 0.0, 0.55)), V((0.58, -0.1, 0.0))
        m.pivot2("Serre", h)
        with m.art("SerreG"):
            m.loft([(h + V((0, 0, 0.35)), 0.52, 0.56), (h, 0.56, 0.62), (h.lerp(a, 0.6), 0.3, 0.3)], "corps", n=7, fin="rond", bruit=0.05)
            m.loft([(h.lerp(a, 0.5), 0.2, 0.2), (a, 0.22, 0.22), (p + V((0, 0, 0.15)), 0.2, 0.2)], "or_", n=6, debut="rien", fin="rond")
            m.patte("or_", (p.x, -0.15, 0), 0.44, 1.0, 0.22, griffes="ivoire", doigts=3, gl=0.5)
            m.griffe("ivoire", (p.x, 0.45, 0.08), (0, 1, 0), 0.4, 0.1, chute=0.2)
    return m
