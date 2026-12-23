"""Chaîne bestiaire_b, lot 2. Une fonction par monstre ; description dans descriptions/<id>.md."""
import math

from mathutils import Matrix, Vector as V

from anatomie_b import collerette, gueule, jambe_arriere, jambe_avant, meche, pivots_quadrupede, plume  # noqa: F401
from chaine_b_01 import teintes
from sculpture_b import courbe


def dalle(m, role, origine, direction, r, ep=0.07, cotes=6, tour=0.0, tasse=1.0):
    """Écaille ou dalle facettée posée sur la peau, touchée depuis `origine`."""
    p, n = m.surface(origine, direction)
    a = n.cross(V((0, 1, 0)) if abs(n.y) < 0.8 else V((1, 0, 0))).normalized()
    b = n.cross(a)
    m.dome(role, [p + n * ep + (a * math.cos(t) * r + b * math.sin(t) * r * tasse) for t in ((k / cotes + tour) * math.tau for k in range(cotes))], n, releve=ep * 0.6, fond=ep * 2.5)
    return p, n


def cristal(m, role, base, direction, L, r, n=5):
    d, b = V(direction).normalized(), V(base)
    m.loft([(b - d * L * 0.2, r * 0.8, r * 0.8), (b + d * L * 0.62, r, r), (b + d * L, 0, 0)], role, n=n, debut="rien", fin="pointe")


def marmotte_blanche(m):
    teintes(m, neon=("cristal",), corps=(236, 168, 250), rose=(246, 74, 184), blanc=(252, 246, 255), cristal=(40, 250, 214), bouche=(168, 30, 96))
    pivots_quadrupede(m, (0, 1.0, 1.25), (0, 0.5, 1.35), (0, -0.3, 1.35), (0, -0.85, 1.45), (0, -1.1, 1.5), (0, -1.45, 1.15), (0, 1.9, 1.3), (0, 2.3, 1.45))
    # boule basse, plus large que haute, croupe ronde
    m.loft([((0, 1.95, 1.1), 0.62, 0.55), ((0, 1.3, 1.25), 1.2, 1.02, 0.85), ((0, 0.4, 1.3), 1.34, 1.08, 0.92), ((0, -0.45, 1.3), 1.16, 0.96, 0.86), ((0, -1.05, 1.4), 0.86, 0.8, 0.7)],
           lambda f: "rose" if f.h > 0.3 or f.h < -0.75 else "corps", n=12, arts=["Bassin", "Bassin", "Poitrine", "Poitrine"], bruit=0.03)
    # croûte de sel : dalles craquelées, le rose vif paraît dans les fentes
    for art, rangs in (("Bassin", ((1.62, (-38, 0, 38), 0.4), (1.02, (-62, -21, 21, 62), 0.45))), ("Poitrine", ((0.36, (-72, -36, 0, 36, 72), 0.44), (-0.28, (-56, -19, 19, 56), 0.42), (-0.76, (-34, 0, 34), 0.31)))):
        for k, (y, angs, r) in enumerate(rangs):
            for j, a in enumerate(angs):
                t = math.radians(a)
                d = V((math.sin(t), 0, math.cos(t)))
                with m.art(art):
                    dalle(m, "blanc", V((0, y, 1.25)) + d * 4, -d, r, 0.08, tour=0.04 * ((k + j) % 3), tasse=0.92)
    with m.art("Poitrine"):
        for x, y, L, r, dx in ((0.06, 0.2, 0.8, 0.18, 0.1), (-0.28, 0.1, 0.55, 0.14, -0.5)):
            cristal(m, "cristal", (x, y, 2.35), (dx, 0.35, 1), L, r)
    jambe_avant(m, (0.92, -0.62, 1.1), (1.12, -0.72, 0.68), (1.14, -0.95, 0.34), (0.42, 0.34, 0.32), ("corps", "corps", "rose"), (0.5, 0.85, 0.42, 0.46, 4))
    jambe_arriere(m, (0.92, 1.15, 0.95), (1.18, 0.8, 0.62), (1.18, 1.15, 0.36), (1.18, 1.02, 0.24), (0.62, 0.36, 0.28, 0.26), ("corps", "corps", "rose"), (0.38, 0.95, 0.36, 0.2), "rose")
    with m.art("Queue1"):                                                          # queue courte et touffue, en trois rangs de mèches
        m.loft([((0, 1.8, 1.25), 0.3, 0.26), ((0, 2.25, 1.38), 0.42, 0.32), ((0, 2.55, 1.5), 0.3, 0.24)], "rose", n=7, bruit=0.05)
        for x, z, L in ((-0.3, 1.35, 0.62), (0.3, 1.35, 0.62), (-0.2, 1.58, 0.75), (0.2, 1.58, 0.75), (0, 1.45, 0.95)):
            meche(m, "rose", (x, 2.3, z), (x * 0.9, 0.85, 0.32), L, 0.26, 0.17)
    # tête large, joues énormes, museau court
    haut = [((0, -0.95, 1.7), 0.8, 0.7), ((0, -1.4, 1.82), 1.12, 0.86, 0.62), ((0, -1.9, 1.76), 0.98, 0.74, 0.44), ((0, -2.25, 1.62), 0.6, 0.46, 0.26), ((0, -2.6, 1.55), 0.46, 0.34, 0.2)]
    bas = [((0, -1.4, 1.14), 0.72, 0.18, 0.32), ((0, -1.9, 1.1), 0.6, 0.13, 0.27), ((0, -2.4, 1.14), 0.38, 0.1, 0.2)]
    gueule(m, haut, bas, (0, -1.4, 1.2), 0.5, lambda f: "sombre" if f.h < -0.62 and f.i >= 1 else "blanc" if f.h > 0.62 or f.i >= 3 else "rose" if f.i == 2 and f.h > -0.2 else "corps",
           lambda f: "bouche" if f.h > 0.62 else "corps", dents_haut=(), dents_bas=())
    with m.art("Tete"):
        m.loft([((0, -2.5, 1.86), 0.24, 0.13), ((0, -2.72, 1.8), 0.19, 0.13)], "sombre", n=5)
        with m.miroir():
            m.oeil((0.62, -2.0, 2.05), (0.5, -0.9, 0.22), 0.3, 0.33, incl=0.14, iris="cristal", fente=False, reflet="blanc")
            m.loft([((0.2, -2.2, 2.3), 0.1, 0.08), ((0.6, -2.08, 2.5), 0.2, 0.12), ((1.0, -1.65, 2.42), 0.1, 0.08)], "blanc", n=5, cote=(0, 1, 0))
            m.loft([((0.19, -2.5, 1.5), 0.17, 0.11), ((0.2, -2.64, 1.05), 0.185, 0.12), ((0.2, -2.6, 0.62), 0.16, 0.06)], "cristal", n=5, debut="rien", fin="plat")     # incisives
            for z, L, l in ((1.95, 0.55, 0.26), (1.58, 0.68, 0.32), (1.22, 0.5, 0.26)):                             # joues gonflées en plaques
                meche(m, "corps", (0.88, -1.72, z), (0.8, 0.5, -0.12), L, l, 0.2, cote=(0, 0.25, 1), n=4)
            # grandes oreilles en feuille, tombantes au bout
            o = [((0.62, -1.25, 2.4), 0.2, 0.13), ((0.92, -1.12, 2.85), 0.36, 0.13), ((1.25, -1.0, 3.12), 0.3, 0.1), ((1.68, -0.95, 3.12), 0, 0)]
            m.loft(o, lambda f: "corps", n=6, debut="rien", fin="pointe", cote=(0.75, 0.1, -0.6))
            m.loft([(V(p) + V((-0.03, -0.12, 0.03)), l * 0.6, e * 0.5) for p, l, e in o], "rose", n=4, debut="rien", fin="pointe", cote=(0.75, 0.1, -0.6))
    with m.art("Machoire"), m.miroir():
        m.loft([((0.14, -2.12, 0.82), 0.13, 0.09), ((0.14, -2.3, 1.12), 0.12, 0.06)], "cristal", n=5, debut="rien", fin="plat")
    return m


def pretre_des_salines(m):
    from anatomie_b import bras, jambe, main_ouverte, poing
    teintes(m, neon=("vert",), robe=(74, 72, 178), nuit=(44, 40, 112), peau=(194, 174, 226), sel=(246, 244, 236), vert=(70, 200, 10))
    for n, p in (("Bassin", (0, 0.18, 1.65)), ("Poitrine", (0, 0.05, 2.2)), ("Cou", (0, -0.3, 3.2)), ("Tete", (0, -0.4, 3.35))):
        m.pivot(n, p)
    for c, s, y in (("G", 1, -0.3), ("D", -1, 0.25)):
        jambe(m, c, (s * 0.32, 0.18, 1.5), (s * 0.38, 0.0 + y * 0.6, 0.85), (s * 0.4, 0.12 + y, 0.25), (0.3, 0.26, 0.22), ("nuit", "nuit", "sel"), (0.25, 0.85, 0.3), (s * 0.15, -1, 0))
    # robe fendue : cloche, puis pans qui se recouvrent
    with m.art("Bassin"):
        m.loft([((0, 0.1, 2.25), 0.52, 0.42), ((0, 0.18, 1.75), 0.68, 0.56), ((0, 0.22, 1.2), 0.86, 0.72)], "robe", n=10, debut="rien", fin="plat", bruit=0.04)
        for k in range(10):
            t = (k + 0.5) / 10 * math.tau
            o = V((math.cos(t) * 0.72, math.sin(t) * 0.6, 0))
            devant = o.y < -0.45
            m.loft([(V((0, 0.2, 1.55)) + o * 0.92, 0.27, 0.08), (V((0, 0.22, 1.0)) + o * 1.18, 0.33, 0.08), (V((0, 0.24, 0.42 + 0.12 * (k % 2))) + o * 1.36, 0.27, 0.06)],
                   lambda f: "nuit" if k % 2 else "robe", n=5, debut="rien", fin="plat", cote=(-math.sin(t), math.cos(t), 0)) if not devant else None
        m.loft([((0, -0.32, 2.2), 0.24, 0.1), ((0, -0.48, 1.5), 0.3, 0.09), ((0, -0.56, 1.12), 0.33, 0.09), ((0, -0.6, 0.92), 0.35, 0.09), ((0, -0.63, 0.75), 0.37, 0.08), ((0, -0.66, 0.42), 0, 0)],
               lambda f: "nuit" if f.i in (2, 4) else "sel", n=6, debut="rien", fin="pointe")      # étole
    with m.art("Poitrine"):
        m.loft([((0, 0.14, 2.05), 0.55, 0.44), ((0, 0.05, 2.5), 0.72, 0.55), ((0, 0.0, 2.95), 0.8, 0.54), ((0, -0.15, 3.25), 0.42, 0.38)], "robe", n=10, bruit=0.04)
        # mozette : deux rangs d'écailles de sel sur les épaules
        for z, rx, ry, nb, L, dec in ((2.95, 0.86, 0.6, 12, 0.72, 0.0), (3.2, 0.58, 0.46, 10, 0.62, 0.3)):
            collerette(m, "sel" if dec else "nuit", (0, -0.05, z), (0, 0, -1), rx, ry, nb, L, 0.27, 0.12, debut=dec, fin=dec + math.tau, ouverture=0.62)
    # tête : visage long, nez crochu, bouche de prêcheur
    haut = [((0, 0.1, 3.75), 0.42, 0.42), ((0, -0.3, 3.82), 0.62, 0.52, 0.5), ((0, -0.72, 3.78), 0.56, 0.46, 0.34), ((0, -1.0, 3.7), 0.42, 0.36, 0.24)]
    bas = [((0, -0.4, 3.32), 0.44, 0.14, 0.2), ((0, -0.75, 3.27), 0.4, 0.12, 0.2), ((0, -1.05, 3.26), 0.28, 0.1, 0.17)]
    gueule(m, haut, bas, (0, -0.35, 3.4), 0.42, lambda f: "sombre" if f.h < -0.62 and f.i >= 1 else "peau", lambda f: "sombre" if f.h > 0.62 else "peau",
           dents_haut=((0.95, 0.75, 0.17), (0.75, 0.9, 0.14)), dents_bas=((0.9, 0.7, 0.2),), r_dent=0.07, art_bas="Tete", langue=None, role_dent="sel")
    m.pivots.pop("Machoire", None)
    m.pivot("Tete", (0, -0.4, 3.35))
    with m.art("Tete"):
        m.loft([((0, 0.05, 2.95), 0.26, 0.26), ((0, -0.15, 3.5), 0.28, 0.28)], "peau", n=6)
        m.loft([((0, -0.95, 4.0), 0.12, 0.1), ((0, -1.25, 3.88), 0.15, 0.14), ((0, -1.48, 3.62), 0.13, 0.13), ((0, -1.42, 3.4), 0, 0)], "peau", n=6, fin="pointe")      # nez crochu
        # barbe en stalactites
        for x, y, L in ((0, -1.1, 1.15), (0.17, -1.02, 0.9), (-0.17, -1.02, 0.95), (0.32, -0.85, 0.65), (-0.32, -0.85, 0.7)):
            m.loft([((x, y + 0.08, 3.2), 0.13, 0.12), ((x * 1.1, y - 0.12, 3.15 - L * 0.4), 0.12, 0.11), ((x * 1.2, y - 0.05, 3.05 - L), 0, 0)], "sel", n=5, debut="rien", fin="pointe")
        # mitre : bandeau de sel, deux pans d'étoffe pointus, gemme
        for y, role, h in ((-0.42, "robe", 1.0), (0.05, "nuit", 0.92)):
            m.loft([((0, y, 4.05), 0.62, 0.34), ((0, y - 0.04, 4.6), 0.82, 0.32), ((0, y - 0.02, 5.05 * h + 0.1), 0.66, 0.24), ((0, y + 0.08, 5.95 * h), 0, 0)], role, n=8, phase=0.5, debut="plat", fin="pointe")
        m.loft([((0, -0.3, 4.02), 0.7, 0.62), ((0, -0.3, 4.3), 0.77, 0.68)], "sel", n=10, debut="plat", fin="plat", bruit=0.03)
        m.dome("vert", [(0, -0.82, 4.52), (0.2, -0.82, 4.85), (0, -0.78, 5.35), (-0.2, -0.82, 4.85)], (0, -1, 0.06), releve=0.12, fond=0.3)
        for s in (1, -1):
            m.dome("sel", [(s * 0.3, -0.8, 4.62), (s * 0.58, -0.72, 4.72), (s * 0.36, -0.74, 4.95)], (s * 0.2, -1, 0.05), releve=0.05, fond=0.2)
        with m.miroir():
            m.oeil((0.33, -0.98, 3.93), (0.35, -0.95, 0.1), 0.19, 0.17, incl=0.34, iris="vert", reflet="sel")
            m.loft([((0.08, -1.08, 4.0), 0.07, 0.06), ((0.34, -1.02, 4.12), 0.13, 0.08), ((0.62, -0.75, 4.18), 0.07, 0.06)], "sel", n=5, cote=(0, 1, 0))          # sourcil de sel
            m.loft([((0.6, -0.2, 4.1), 0.17, 0.06), ((0.72, -0.18, 3.6), 0.2, 0.06), ((0.74, -0.3, 3.05), 0.22, 0.05)], "nuit", n=4, debut="rien", fin="plat", cote=(0, 1, 0))      # fanons
    # bras gauche levé, main griffue ; bras droit sur la crosse
    bras(m, "G", (0.78, 0.0, 3.0), (1.38, -0.25, 2.6), (1.62, -0.95, 3.12), (0.3, 0.26, 0.2), ("robe", "robe"), evase=0.2, bord="sel")
    with m.art("MainG"):
        main_ouverte(m, "peau", (1.62, -0.98, 3.15), (0.1, -0.35, 1), (0.15, 1, 0.3), 0.27, "sel")
    x, y = -1.78, -0.95
    bras(m, "D", (-0.78, 0.0, 3.0), (-1.45, -0.1, 2.5), (x, y + 0.2, 2.72), (0.3, 0.26, 0.2), ("robe", "robe"), evase=0.2, bord="sel")
    with m.art("MainD"):
        poing(m, "peau", (x, y, 2.75), (0, 0, 1), (0, -1, 0), 0.25)
        m.loft([((x, y, 0.02), 0.09, 0.09), ((x, y, 2.6), 0.08, 0.08), ((x, y, 4.1), 0.09, 0.09)], "nuit", n=6)
        o = V((x, y, 4.4))
        m.loft([(o + V((dx, 0, 0)), r, r) for dx, r in ((-0.72, 0.3), (-0.6, 0.4), (-0.2, 0.36), (0.2, 0.36), (0.6, 0.4), (0.72, 0.3))], lambda f: "sel", n=8, phase=0.5, exposant=0.75, debut="plat", fin="plat",
               cote=(0, 1, 0), bruit=0.05)                                                      # la masse : bloc de sel
        m.loft([(o + V((0, 0, -0.45)), 0.2, 0.2), (o + V((0, 0, 0.35)), 0.24, 0.24), (o + V((0, 0, 1.1)), 0, 0)], "vert", n=6, debut="plat", fin="pointe")
        for s in (1, -1):
            cristal(m, "vert", o + V((s * 0.7, 0, 0)), (s, 0, 0.1), 0.4, 0.17)
    return m


def patte_echassier(m, art, h, a, p, avance, cuisse, tige, ongle, r=0.09, doigt=0.6):
    """Patte d'échassier : cuisse emplumée, tibia, cheville en boule, trois doigts devant, un derrière."""
    h, a, p, av = V(h), V(a), V(p), V(avance).normalized()
    m.pivot(art, h)
    with m.art(art):
        m.loft([(h + V((0, 0, 0.25)), r * 2.4, r * 3.2), (h, r * 2.8, r * 3.4), (h.lerp(a, 0.5), r * 1.3, r * 1.4)], cuisse, n=6, bruit=0.05)
        m.loft([(h.lerp(a, 0.35), r, r), (a + (h - a) * 0.12, r * 0.9, r * 0.9), (a, r * 1.6, r * 1.6), (a + (p - a) * 0.14, r * 0.9, r * 0.9), (p, r * 1.1, r * 1.1)], tige, n=6, debut="rien")
        lat = av.cross(V((0, 0, 1))).normalized()
        for k in (-1, 0, 1, None):
            d = (av + lat * k * 0.6).normalized() if k is not None else -av
            L = doigt if k is not None else doigt * 0.5
            m.loft([(p, r, r * 0.9), (p + d * L * 0.6, r * 1.05, r * 0.8), (p + d * L, r * 0.8, r * 0.7)], tige, n=5, debut="rien", cote=lat)
            m.griffe(ongle, p + d * L * 0.95, d, 0.26, r * 0.9, n=4, chute=0.2)


def grue_rose(m):
    teintes(m, neon=("bleu",), rose=(250, 146, 172), framboise=(226, 66, 122), orange=(248, 146, 52), creme=(255, 238, 196), bleu=(56, 160, 255))
    m.pivot("Corps", (0, 0.2, 2.3))
    m.pivot("Tete", (0, -0.55, 2.45))
    degrade = lambda f: ("framboise", "orange", "creme")[min(f.i, 2)]  # noqa: E731
    with m.art("Corps"):
        m.loft([((0, 1.1, 2.62), 0.28, 0.26), ((0, 0.65, 2.5), 0.58, 0.52), ((0, 0.1, 2.32), 0.74, 0.66), ((0, -0.45, 2.3), 0.62, 0.6), ((0, -0.8, 2.42), 0.38, 0.38)],
               lambda f: "framboise" if f.h > 0.5 else "creme" if f.h < -0.45 else "rose", n=10, bruit=0.05)
        for r, (y, z, L, nb) in enumerate(((1.05, 2.75, 1.25, 5), (0.75, 2.86, 0.95, 4))):                       # tournure : plumes qui retombent
            for k in range(nb):
                x = (k - (nb - 1) / 2) / ((nb - 1) / 2)
                plume(m, "framboise" if r else (lambda f: "orange" if f.i == 2 else "rose"), (x * 0.3, y, z - abs(x) * 0.12), (x * 0.75, 1, 0.35), L, 0.26, 0.09, (1, 0, -x * 0.5), tombe=1.0)
        for x, z, y in ((0, 2.35, -0.95), (0.3, 2.42, -0.78), (-0.3, 2.42, -0.78), (0.16, 2.02, -0.75), (-0.16, 2.02, -0.75)):
            meche(m, "creme", (x, y, z), (x * 0.5, 0.1, -1), 0.62, 0.24, 0.14, cote=(1, x * 0.6, 0), n=4)
    with m.art("Tete"):
        cou = courbe([((0, -0.5, 2.5), 0.42, 0.42), ((0, -0.85, 2.95), 0.3, 0.32), ((0, -1.0, 3.45), 0.24, 0.26), ((0, -1.4, 3.75), 0.25, 0.27), ((0, -1.8, 3.6), 0.34, 0.34)], 2)
        m.loft(cou, lambda f: "framboise" if f.h > 0.35 else "rose", n=8, bruit=0.05)
        haut = [((0, -1.6, 3.62), 0.44, 0.42), ((0, -2.0, 3.55), 0.58, 0.5, 0.36), ((0, -2.4, 3.42), 0.44, 0.36, 0.22), ((0, -2.7, 3.3), 0.25, 0.2, 0.12), ((0, -3.5, 3.05), 0.17, 0.13, 0.08), ((0, -4.15, 2.82), 0, 0)]
        bas = [((0, -2.1, 3.2), 0.36, 0.1, 0.18), ((0, -2.55, 3.1), 0.24, 0.08, 0.13), ((0, -3.3, 2.9), 0.14, 0.06, 0.09), ((0, -3.7, 2.78), 0.07, 0.04, 0.05)]
        m.loft(haut, lambda f: "sombre" if f.i >= 4 or (f.h < -0.62 and f.i >= 1) else "orange" if f.i == 3 else "creme" if f.i == 2 else "framboise", n=8, phase=0.5, exposant=0.85, fin="pointe", bruit=0.03)
        ch = V((0, -2.1, 3.25))
        R = Matrix.Rotation(0.24, 3, "X")
        m.loft([(ch + R @ (V(p) - ch), l, h, b) for p, l, h, b in bas], lambda f: "sombre" if f.h > 0.62 else "orange" if f.i else "creme", n=8, phase=0.5, exposant=0.85, bruit=0.03)
        with m.miroir():
            m.oeil((0.42, -2.28, 3.68), (0.7, -0.7, 0.2), 0.24, 0.23, incl=0.36, iris="bleu", reflet="creme")
            m.loft([((0.12, -2.55, 3.78), 0.07, 0.06), ((0.44, -2.38, 3.95), 0.15, 0.09), ((0.72, -1.9, 4.05), 0.12, 0.08), ((0.95, -1.3, 4.3), 0, 0)], "framboise", n=5, fin="pointe", cote=(0.4, 1, 0))
            f = courbe([((0.12, -1.75, 4.0), 0.06, 0.06), ((0.25, -1.45, 4.65), 0.05, 0.05), ((0.55, -0.75, 4.95), 0.045, 0.045), ((0.8, -0.05, 4.7), 0.04, 0.04)], 2)
            m.loft(f, "bleu", n=4, debut="rien")                                                                # aigrettes à goutte
            cristal(m, "bleu", (0.79, -0.08, 4.72), (0.12, 0.35, -1), 0.5, 0.13, n=5)
        for x, L in ((0, 0.85), (0.17, 0.65), (-0.17, 0.65)):                                                    # couronne courte
            plume(m, "bleu", (x, -1.85, 3.98), (x * 1.4, 0.8, 0.9), L, 0.14, 0.08, (1, 0, 0) if x == 0 else (0.7, 0.5, 0), tombe=0.2)
    with m.miroir():
        e, c, b = V((0.5, -0.1, 2.7)), V((1.05, 0.05, 3.5)), V((1.45, 0.15, 4.1))
        m.pivot2("Aile", e)
        m.pivot2("BoutAile", c)
        with m.art("AileG"):
            m.loft([(e - V((0.22, 0, 0.25)), 0.28, 0.24), (e.lerp(c, 0.5), 0.27, 0.2), (c, 0.2, 0.17)], "rose", n=6, cote=(0, 1, 0), bruit=0.05)
            for k in range(4):                                                                                  # couvertures vers l'arrière et le dehors
                p = e.lerp(c, 0.1 + k * 0.28)
                plume(m, lambda f: ("rose", "orange", "creme")[min(f.i, 2)], p + V((0.02, 0.1, 0)), (0.85, 0.45, -0.42 + 0.22 * k), 1.45 + 0.1 * k, 0.27, 0.07, (0, -0.35, 1), n=4)
                plume(m, "rose", p + V((0.05, 0.0, 0.05)), (0.85, 0.3, -0.35 + 0.22 * k), 0.7, 0.24, 0.1, (0, -0.35, 1), n=4)
        with m.art("BoutAileG"):
            m.loft([(c - (b - c) * 0.1, 0.19, 0.17), (b, 0.12, 0.11)], "rose", n=6, cote=(0, 1, 0))
            for k in range(6):                                                                                  # l'éventail
                t = math.radians(28 + k * 17)
                d = V((math.cos(t), 0.28 - 0.03 * k, math.sin(t)))
                p = c.lerp(b, 0.1 + 0.16 * k) + V((0, 0.08 + 0.015 * k, 0))
                plume(m, degrade, p, d, 1.75 + 0.07 * k, 0.29, 0.06, (-d.z, 0, d.x), n=4)
                if k % 2 == 0:
                    plume(m, "rose", p + V((0, -0.07, 0)), d, 0.75, 0.25, 0.09, (-d.z, 0, d.x), n=4)
    patte_echassier(m, "SerreG", (0.3, 0.0, 1.95), (0.36, -0.55, 1.15), (0.36, -0.75, 0.09), (0.1, -1, 0), "rose", "orange", "sombre")
    patte_echassier(m, "SerreD", (-0.3, 0.25, 1.95), (-0.38, 0.95, 1.15), (-0.4, 0.75, 0.09), (-0.25, -1, 0), "rose", "orange", "sombre")
    return m


def jambe_sabot(m, avant, c, a, b, p, r, roles, sabot="sombre", taille=0.26, devant=(0, -1, 0)):
    """Patte à sabot fendu, un côté. a, b, p : épaule/hanche, coude/genou, boulet ; roles (haut, milieu, bas) ; bas de sabot 0,3 sous p."""
    noms = ("EpauleAv", "CoudeAv", "PatteAv") if avant else ("HancheAr", "GenouAr", "PatteAr")
    a, b, p = V(a), [V(q) for q in (b if isinstance(b, list) else [b])], V(p)
    m.pivot(noms[0] + c, a)
    m.pivot(noms[1] + c, b[0])
    m.pivot(noms[2] + c, p)
    with m.art(noms[0] + c):
        m.loft([(a + (a - b[0]) * 0.35, r[0] * 0.55, r[0] * 0.8), (a, r[0] * 0.8, r[0] * 1.25), (a.lerp(b[0], 0.55), r[0] * 0.72, r[0] * 0.95), (b[0], r[1], r[1] * 1.1)], roles[0], n=7, bruit=0.04)
    with m.art(noms[1] + c):
        m.loft([(b[0], r[1] * 0.95, r[1])] + [(q, r[1] * 0.8, r[1] * 0.9) for q in b[1:]] + [(b[-1].lerp(p, 0.5), r[2] * 0.9, r[2] * 0.95), (p, r[2], r[2])], roles[1], n=7, bruit=0.04)
    with m.art(noms[2] + c):
        d = V(devant).normalized()
        bas = V((0, 0, -1)) if abs(d.z) < 0.5 else V((0, 0.75, -0.65))
        t = taille
        m.loft([(p - bas * 0.42, r[2] * 1.15, r[2] * 1.15), (p - bas * 0.05, r[2] * 1.45, r[2] * 1.5), (p + bas * 0.1, r[2] * 1.3, r[2] * 1.35)], roles[2], n=7, bruit=0.05)
        lat = d.cross(bas).normalized()
        for s in (-1, 1):
            o = p + lat * s * t * 0.5
            m.loft([(o + bas * 0.02, t * 0.42, t * 0.62), (o + bas * 0.3 + d * t * 0.35, t * 0.5, t * 1.0)], sabot, n=6, debut="rien", fin="plat", cote=lat, plans={0: bas, 1: bas})


def mouflon_des_bassins(m):
    teintes(m, neon=("bleu",), corps=(222, 148, 44), brun=(124, 66, 40), creme=(248, 236, 200), bleu=(64, 138, 255), bouche=(190, 66, 92))
    pivots_quadrupede(m, (0, 1.2, 2.2), (0, 0.5, 2.25), (0, -0.4, 2.2), (0, -0.95, 2.4), (0, -1.35, 2.6), (0, -1.65, 2.2), (0, 1.75, 2.45), (0, 2.0, 2.4))

    def robe(f):
        if f.h < -0.55:
            return "creme"
        if f.i in (1, 2) and -0.3 < f.h < 0.75 and f.p.y > 0.0:
            return "creme"                                                             # selle claire du mouflon
        return "brun" if f.h > 0.75 and f.i >= 2 else "corps"
    m.loft([((0, 1.72, 2.2), 0.4, 0.42), ((0, 1.35, 2.25), 0.72, 0.7), ((0, 0.65, 2.2), 0.76, 0.68), ((0, -0.05, 2.12), 0.84, 0.8), ((0, -0.65, 2.2), 0.76, 0.8), ((0, -1.2, 2.5), 0.52, 0.56)],
           robe, n=10, arts=["Bassin", "Bassin", "Poitrine", "Poitrine", "Poitrine"], bruit=0.04)
    with m.art("Bassin"):
        meche(m, "corps", (0, 1.7, 2.45), (0, 1, 0.5), 0.6, 0.2, 0.16, cote=(1, 0, 0))
    with m.art("Poitrine"):                                                            # crinière brune du poitrail, trois rangs
        for y, z, rx, rz, nb, L in ((-0.45, 2.2, 0.78, 0.72, 7, 0.75), (-0.8, 2.3, 0.68, 0.68, 7, 0.75), (-1.1, 2.45, 0.54, 0.56, 6, 0.65)):
            for k in range(nb):
                t = math.pi * (1.0 + (k + 0.0) / (nb - 1)) + (0.0 if nb == 6 else 0.0)
                o = V((math.cos(t) * rx, 0, math.sin(t) * rz))
                meche(m, "brun", V((0, y, z)) + o * 0.95, (o.x * 0.5, 0.55, -0.9), L, 0.27, 0.15, cote=(math.sin(t), 0, -math.cos(t)) if abs(o.x) > 0.2 else (1, 0, 0), n=4)
    # pattes hautes : la droite avant gratte le sol
    jambe_sabot(m, True, "G", (0.56, -0.55, 1.95), (0.64, -0.35, 1.15), (0.64, -0.55, 0.34), (0.42, 0.25, 0.18), ("corps", "brun", "creme"))
    jambe_sabot(m, True, "D", (-0.56, -0.55, 1.95), (-0.64, -1.05, 1.4), (-0.64, -0.92, 0.72), (0.42, 0.25, 0.18), ("corps", "brun", "creme"), devant=(0, -0.65, -0.75))
    for c, s, y in (("G", 1, 0.12), ("D", -1, -0.12)):
        jambe_sabot(m, False, c, (s * 0.5, 1.3, 1.95), [(s * 0.62, 1.05 + y, 1.4), (s * 0.62, 1.62 + y, 0.95)], (s * 0.62, 1.45 + y, 0.34), (0.5, 0.29, 0.18), ("corps", "brun", "creme"))
    haut = [((0, -1.2, 2.72), 0.5, 0.46), ((0, -1.62, 2.72), 0.66, 0.5, 0.42), ((0, -2.05, 2.44), 0.54, 0.42, 0.32), ((0, -2.48, 2.1), 0.38, 0.32, 0.2), ((0, -2.8, 1.86), 0.33, 0.26, 0.16)]
    bas = [((0, -1.6, 2.12), 0.44, 0.14, 0.24), ((0, -2.1, 1.82), 0.36, 0.1, 0.2), ((0, -2.52, 1.55), 0.27, 0.09, 0.15)]
    tourne = gueule(m, haut, bas, (0, -1.6, 2.2), 0.36, lambda f: "sombre" if f.h < -0.62 and f.i >= 1 else "creme" if f.i >= 3 else "brun" if f.h > 0.62 and f.i >= 1 else "corps",
                    lambda f: "bouche" if f.h > 0.62 else "creme")
    with m.art("Machoire"):                                                            # incisives plates de ruminant
        for x in (-0.15, -0.05, 0.05, 0.15):
            b = tourne((x, -2.55 + abs(x) * 0.4, 1.6))
            m.loft([(b, 0.055, 0.045), (b + V((x * 0.15, -0.1, 0.2)), 0.06, 0.03)], "creme", n=4, phase=0.5, debut="rien", fin="plat")
    with m.art("Tete"):
        m.loft([((0, -2.76, 2.06), 0.24, 0.1), ((0, -2.98, 1.92), 0.2, 0.1)], "sombre", n=6)
        with m.miroir():
            m.oeil((0.5, -2.05, 2.62), (0.78, -0.6, 0.25), 0.29, 0.29, incl=0.3, iris="bleu", reflet="creme", barre=True)
            m.loft([((0.14, -2.35, 2.62), 0.09, 0.07), ((0.48, -2.12, 2.86), 0.18, 0.12), ((0.72, -1.65, 2.95), 0.1, 0.08)], "brun", n=6, cote=(0.3, 1, 0))
            meche(m, "corps", (0.6, -1.5, 2.5), (1, 0.55, -0.25), 0.8, 0.2, 0.09, cote=(0, -0.3, 1))                       # oreille
            # corne en ammonite : anneaux et sillons bleus
            c, tours = V((0.86, -1.22, 2.72)), 22
            sec = [(V((0.3, -1.72, 2.85)), 0.27, 0.27), (V((0.36, -1.66, 3.12)), 0.34, 0.34)]              # base plantée dans le front
            for k in range(tours + 1):
                f = k / tours
                a = math.radians(102 - 425 * f)
                R = 0.92 * (1 - f) ** 0.7 + 0.12
                creux = k % 3 == 1
                r = (0.37 * (1 - f) + 0.09) * (0.8 if creux else 1.08)
                sec.append((c + V((-0.42 + 0.95 * f, R * math.cos(a), R * math.sin(a))), r, r))
            m.loft(sec, lambda f: "bleu" if f.i % 3 == 2 and f.i < 22 else "creme", n=7, debut="rien", fin="rond", bruit=0.03)
    return m


def chasseur_des_salines(m):
    from anatomie_b import bras, jambe, main_ouverte, poing
    teintes(m, neon=("magenta",), peau=(112, 228, 172), glace=(206, 248, 246), nuit=(28, 92, 104), magenta=(248, 52, 240), bouche=(150, 26, 74))
    for n, p in (("Bassin", (0, 0.2, 1.2)), ("Poitrine", (0, 0.12, 1.6)), ("Cou", (0, -0.35, 2.4)), ("Tete", (0, -0.45, 2.5))):
        m.pivot(n, p)
    for c, s, y in (("G", 1, -0.25), ("D", -1, 0.3)):
        jambe(m, c, (s * 0.42, 0.2, 1.12), (s * 0.72, -0.1 + y, 0.72), (s * 0.7, 0.18 + y, 0.26), (0.38, 0.32, 0.25), ("nuit", "peau", "nuit"), (0.32, 1.0, 0.34), (s * 0.3, -1, 0))
    with m.art("Bassin"):
        m.loft([((0, 0.22, 0.95), 0.6, 0.5), ((0, 0.2, 1.2), 0.78, 0.64), ((0, 0.18, 1.5), 0.82, 0.66)], "nuit", n=10, bruit=0.03)
        for k in range(7):                                                              # basques du manteau en écailles de sel
            t = math.radians(-35 + k * 41)
            o = V((math.cos(t) * 0.8, 0.2 + math.sin(t) * 0.64, 1.42))
            meche(m, "glace", o, (math.cos(t) * 0.45, math.sin(t) * 0.45, -1), 0.85 + 0.12 * (k % 2), 0.32, 0.1, cote=(-math.sin(t), math.cos(t), 0), n=4)
    with m.art("Poitrine"):
        m.loft([((0, 0.2, 1.4), 0.78, 0.62), ((0, 0.12, 1.85), 0.98, 0.78), ((0, 0.02, 2.3), 0.98, 0.7), ((0, -0.15, 2.6), 0.55, 0.45)],
               lambda f: "nuit" if f.i == 0 else "peau" if f.h > 0.8 else "glace", n=10, bruit=0.04)
        for z, rx, ry, nb, L, d in ((2.35, 1.02, 0.68, 9, 0.62, 0.0), (2.58, 0.72, 0.52, 7, 0.55, 0.3)):
            collerette(m, "nuit" if d else "glace", (0, -0.0, z), (0, 0, -1), rx, ry, nb, L, 0.3, 0.13, debut=-0.55 + d * 0.3, fin=math.pi + 0.55 - d * 0.3, ouverture=0.9, n=4)
        m.loft([((-0.62, -0.42, 2.5), 0.13, 0.07), ((0.1, -0.78, 1.95), 0.13, 0.07), ((0.75, -0.42, 1.45), 0.13, 0.07)], "nuit", n=4, debut="plat", fin="plat", cote=(0.6, 0, 0.8))   # baudrier
    # tête large, mâchoire en avant
    haut = [((0, -0.2, 2.85), 0.6, 0.56), ((0, -0.6, 2.95), 0.92, 0.6, 0.46), ((0, -1.1, 2.88), 0.88, 0.5, 0.34), ((0, -1.45, 2.78), 0.66, 0.38, 0.22)]
    bas = [((0, -0.65, 2.42), 0.8, 0.16, 0.3), ((0, -1.15, 2.38), 0.8, 0.14, 0.32), ((0, -1.62, 2.4), 0.58, 0.12, 0.28)]
    gueule(m, haut, bas, (0, -0.65, 2.5), 0.26, lambda f: "sombre" if f.h < -0.62 and f.i >= 1 else "peau", lambda f: "bouche" if f.h > 0.62 else "peau",
           dents_haut=((0.97, 0.3, 0.2), (0.93, 0.75, 0.24), (0.78, 0.92, 0.2)), dents_bas=((0.95, 0.78, 0.5), (0.95, 0.3, 0.2), (0.7, 0.88, 0.22)), r_dent=0.095, art_bas="Tete")
    m.pivots.pop("Machoire", None)
    m.pivot("Tete", (0, -0.45, 2.5))
    with m.art("Tete"):
        m.loft([((0, -1.4, 2.98), 0.2, 0.17), ((0, -1.78, 2.86), 0.27, 0.2), ((0, -1.95, 2.8), 0.2, 0.15)], "peau", n=7, bruit=0.05)          # gros nez
        with m.miroir():
            m.oeil((0.44, -1.38, 3.05), (0.35, -0.95, 0.12), 0.25, 0.22, incl=0.24, iris="magenta")
            m.loft([((0.1, -1.5, 3.12), 0.1, 0.08), ((0.46, -1.42, 3.27), 0.17, 0.1), ((0.82, -1.05, 3.3), 0.08, 0.07)], "nuit", n=5, cote=(0, 1, 0))
            meche(m, "peau", (0.8, -0.65, 2.9), (1, 0.35, 0.12), 1.05, 0.27, 0.12, cote=(0, -0.2, 1), n=4)             # oreille pointue
            m.loft([((0.88, -0.72, 2.92), 0.13, 0.05), ((1.25, -0.6, 2.98), 0.14, 0.05), ((1.6, -0.42, 3.0), 0, 0)], "nuit", n=4, debut="rien", fin="pointe", cote=(0, -0.2, 1))
        # chapeau : bord immense, relevé à gauche du monstre, calotte cabossée
        o, u = V((0, -0.52, 3.5)), V((0.06, 0.16, 1)).normalized()
        nb = 12
        for face in (0, 1):
            anneau, centre = [], []
            for k in range(nb):
                t = k / nb * math.tau
                R = 1.55 + 0.1 * math.cos(2 * t)
                leve = 0.62 * max(0.0, math.cos(t - 0.15)) ** 2 + 0.2 * max(0.0, -math.sin(t)) ** 2 - 0.12 * max(0.0, math.sin(t)) + 0.05 * math.sin(3 * t)
                anneau.append(o + V((math.cos(t) * R, math.sin(t) * R * 0.92, leve)))
                centre.append(o + V((math.cos(t) * 0.7, math.sin(t) * 0.66, 0.02)))
            if face == 0:
                F = []
                e = V((0, 0, 0.07))
                for k in range(nb):
                    j = (k + 1) % nb
                    F += [("Tete", "nuit", [centre[k] + e, anneau[k] + e, anneau[j] + e, centre[j] + e]), ("Tete", "nuit", [centre[j] - e, anneau[j] - e, anneau[k] - e, centre[k] - e]),
                          ("Tete", "glace", [anneau[k] + e, anneau[k] - e, anneau[j] - e, anneau[j] + e])]
                m._verser(F)
        m.loft([(o - u * 0.05, 0.8, 0.76), (o + u * 0.3, 0.78, 0.74), (o + u * 0.62, 0.72, 0.68), (o + u * 1.05 + V((0.05, 0.12, 0)), 0.52, 0.46), (o + u * 1.3 + V((0.12, 0.35, 0)), 0.22, 0.2)],
               lambda f: "glace" if f.i == 0 else "nuit", n=8, bruit=0.05)
        for k in range(6):                                                              # crocs de trophée sur le ruban
            t = math.radians(-160 + k * 28)
            p = o + V((math.cos(t) * 0.8, math.sin(t) * 0.77, 0.3))
            m.loft([(p, 0.09, 0.07), (p + V((math.cos(t) * 0.1, math.sin(t) * 0.1, -0.3)), 0, 0)], "ivoire", n=4, fin="pointe", cote=(-math.sin(t), math.cos(t), 0))
        for a, L in ((0.0, 1.5), (0.35, 1.15)):                                          # plumes magenta
            plume(m, "magenta", o + V((-0.68, 0.1 + a * 0.4, 0.3)), (-0.35 - a * 0.5, 0.75, 0.9 - a * 0.6), L, 0.2, 0.07, (0.5, 0.3, 0), tombe=0.45)
    # bras droit : marteau sur l'épaule
    bras(m, "D", (-0.98, 0.05, 2.3), (-1.42, -0.2, 1.75), (-1.32, -0.82, 2.02), (0.38, 0.34, 0.3), ("glace", "peau"))
    with m.art("MainD"):
        p, q = V((-1.32, -0.95, 2.05)), V((-1.5, 1.25, 3.0))
        a = (q - p).normalized()
        poing(m, "peau", p, a, (0, -0.4, 1), 0.3)
        m.loft([(p - a * 0.5, 0.1, 0.1), (q, 0.1, 0.1)], "nuit", n=6)
        t = a.cross(V((1, 0, 0))).normalized()
        m.loft([(q + t * d, r, r) for d, r in ((-0.85, 0.38), (-0.68, 0.52), (-0.25, 0.44), (0.25, 0.44), (0.68, 0.52), (0.85, 0.38))], "glace", n=8, phase=0.5, exposant=0.7, debut="plat", fin="plat", bruit=0.06)
        for d in (-0.25, 0.25):
            m.loft([(q + t * (d - 0.07), 0.49, 0.49), (q + t * (d + 0.07), 0.49, 0.49)], "nuit", n=8, phase=0.5, exposant=0.7, debut="plat", fin="plat")
        for s in (-1, 1):
            cristal(m, "magenta", q + t * s * 0.8, t * s, 0.5, 0.2)
    # bras gauche : livre de chasse ouvert
    bras(m, "G", (0.98, 0.05, 2.3), (1.4, -0.35, 1.68), (1.3, -1.05, 1.62), (0.38, 0.34, 0.27), ("glace", "peau"))
    with m.art("MainG"):
        main_ouverte(m, "peau", (1.3, -1.1, 1.62), (0, -1, 0.1), (0, 0.1, -1), 0.3, "ivoire", ecart=1.2, plie=0.1, longueur=0.8)
        c, av = V((1.3, -1.45, 1.86)), V((0, -0.72, 0.42)).normalized()
        for s in (-1, 1):
            lat = V((s * 0.96, 0, 0.3)).normalized()
            z = av.cross(lat) * -s
            z = z if z.z > 0 else -z

            def pan(l0, l1, y0, y1, h):
                return [c + lat * l0 + av * y0 + z * h, c + lat * l1 + av * y0 + z * h, c + lat * l1 + av * y1 + z * h, c + lat * l0 + av * y1 + z * h]
            m.plaque("nuit", pan(-0.03, 0.72, -0.52, 0.52, 0.0), 0.07, normale=z)
            m.plaque("ivoire", pan(0.0, 0.64, -0.45, 0.45, 0.09), 0.12, normale=z)
            m.dome("magenta", [c + lat * (0.33 + 0.16 * math.cos(t)) + av * (0.05 + 0.18 * math.sin(t)) + z * 0.17 for t in [k / 6 * math.tau for k in range(6)]], z, releve=0.03, fond=0.03)
            m.dome("magenta", [c + lat * (0.35 + dx) + av * (0.0 + dy) - z * 0.035 for dx, dy in ((0, 0.34), (0.17, 0), (0, -0.34), (-0.17, 0))], -z, releve=0.05, fond=0.03)      # sceau de la couverture
    return m
