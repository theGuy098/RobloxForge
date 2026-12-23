"""Chaîne bestiaire_b, lot 1. Une fonction par monstre ; description dans descriptions/<id>.md."""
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


def lamproie_des_marees(m):
    teintes(m, corps=(58, 124, 172), dos=(38, 56, 112), ventre=(250, 220, 164), corail=(240, 78, 74), gencive=(255, 150, 130), gorge=(116, 24, 56),
            oeil=(255, 214, 60))
    ligne = [((0, -0.75, 2.62), 0.95, 0.88), ((0, -0.05, 2.5), 0.76, 0.74), ((0, 0.52, 1.75), 0.66, 0.64), ((0.05, 0.42, 0.98), 0.72, 0.64),
             ((0.6, 0.75, 0.62), 0.68, 0.6), ((1.35, 1.45, 0.54), 0.6, 0.54), ((1.05, 2.4, 0.48), 0.54, 0.48), ((-0.05, 2.85, 0.42), 0.46, 0.42),
             ((-0.95, 3.35, 0.4), 0.38, 0.36), ((-0.85, 4.15, 0.75), 0.27, 0.28), ((-0.45, 4.55, 1.5), 0.13, 0.18)]
    sec = courbe(ligne, 2)
    arts = ["Tete"] * 3 + ["S1"] * 3 + ["S2"] * 3 + ["S3"] * 3 + ["S4"] * 2 + ["S5"] * 2 + ["S6"] * 2 + ["S7"] * 2

    def peau(f):
        if f.h < -0.52:
            return "ventre"
        if arts[f.i] == "S7":
            return "corps"
        return "dos" if f.h > (-0.2 if f.i % 2 else 0.62) else "corps"          # bandes nettes qui descendent un anneau sur deux
    m.loft(sec, peau, n=10, phase=0.0, arts=arts, debut="plat", fin="rond", bruit=0.04)
    for a, i in (("Tete", 2), ("S1", 3), ("S2", 6), ("S3", 9), ("S4", 12), ("S5", 14), ("S6", 16), ("S7", 18)):
        m.pivot(a, sec[i][0])
    # voile dorsale : lames sable qui se recouvrent, de plus en plus petites
    for a, i, h in (("Tete", 2, 0.75), ("S1", 3, 0.95), ("S1", 4, 0.9), ("S2", 6, 0.7), ("S3", 9, 0.75), ("S3", 11, 0.75), ("S4", 13, 0.7), ("S5", 15, 0.62), ("S6", 17, 0.5)):
        t = (sec[i + 1][0] - sec[i - 1][0]).normalized()
        u = V((1, 0, 0)).cross(t) if abs(t.x) < 0.5 else V((0, 0, 1)) - t * t.z
        if u.z < -0.05 or (abs(u.z) < 0.4 and u.y < 0):
            u = -u
        if i > 6:
            u = (V((0, 0, 1)) - t * t.z)
        u.normalize()
        b = sec[i][0] + u * sec[i][2] * 0.8
        with m.art(a):
            m.loft([(b - t * 0.1, 0.42, 0.1), (b + u * h * 0.45 + t * 0.12, 0.34, 0.08), (b + u * h + t * 0.55, 0, 0)], lambda f: "corail" if f.i and a in ("Tete", "S1") else "ventre", n=4, debut="rien", fin="pointe", cote=t)
    with m.art("S7"):                                                           # nageoire caudale en faux
        b = sec[-1][0]
        for d, L in ((V((0.1, 0.75, 1.0)), 1.35), (V((0.0, -0.75, 0.75)), 1.0)):
            d.normalize()
            m.loft([(b - V((0, 0, 0.3)), 0.12, 0.08), (b + d * L * 0.5, 0.4, 0.1), (b + d * L + V((0, 0.0, 0.25)), 0, 0)], "ventre", n=4, debut="rien", fin="pointe", cote=(0, d.z, -d.y))
    av = V((0, -1, -0.12)).normalized()
    c = V((0, -0.8, 2.6))
    x = V((1, 0, 0))
    z = x.cross(av)
    with m.art("Tete"):
        # la ventouse : lèvre épaisse et ronde, gencive claire, puis entonnoir qui rentre dans la gorge
        prof = [(-0.3, 0.86), (0.2, 1.02), (0.5, 1.26), (0.85, 1.3), (1.02, 1.14), (0.92, 0.94), (0.62, 0.78), (0.3, 0.52), (-0.1, 0)]
        m.loft([(c + av * d, r, r * 0.96) for d, r in prof],
               lambda f: "corps" if f.i < 1 and f.h > -0.4 else "ventre" if f.i < 1 else "corail" if f.i < 4 else "gencive" if f.i < 5 else "gorge",
               n=12, debut="plat", fin="pointe", plans={i: av for i in range(9)}, bruit=0.035)
        for nb, d, r, L, g, dec in ((11, 0.9, 0.98, 0.52, 0.15, 0.0), (9, 0.6, 0.74, 0.4, 0.12, 0.5), (6, 0.32, 0.48, 0.28, 0.1, 0.0)):
            for k in range(nb):
                t = (k + 0.25 + dec) / nb * math.tau
                o = x * math.cos(t) + z * math.sin(t)
                m.crocs("ivoire", [c + av * d + o * r], av * 0.6 - o * 0.8, L, g)
        m.loft([(c + av * 0.0 - z * 0.25, 0.26, 0.16), (c + av * 0.4 - z * 0.3, 0.24, 0.14), (c + av * 0.78 - z * 0.12, 0.1, 0.06)], "corail", n=6, debut="rien", fin="rond")
        with m.miroir():
            # arcade lourde en deux couches et grand oeil jaune, juste au-dessus de la lèvre
            m.loft([(V((0.14, -1.3, 3.72)), 0.13, 0.1), (V((0.55, -1.1, 4.05)), 0.3, 0.17), (V((1.08, -0.7, 4.16)), 0.24, 0.14), (V((1.5, 0.0, 4.5)), 0, 0)],
                   "dos", n=6, debut="rond", fin="pointe", cote=(0, 1, 0))
            m.bloc("corps", (0.62, -0.7, 3.6), (0.52, 0.62, 0.5), n=8)
            m.oeil(V((0.68, -1.33, 3.76)), (0.35, -0.9, 0.2), 0.4, 0.4, incl=0.36, fente=True)
            # collerette de nageoires derrière la bouche
            for ang, L in ((0.3, 1.0), (-0.25, 0.8)):
                o = V((math.cos(ang), 0, math.sin(ang)))
                b = V((0, -0.55, 2.6)) + o * 0.82
                m.loft([(b - o * 0.15, 0.34, 0.1), (b + o * L * 0.5 + V((0, 0.35, 0)), 0.36, 0.08), (b + o * L + V((0, 0.95, 0.1)), 0, 0)], lambda f: "corail" if f.i else "ventre", n=4, debut="rien", fin="pointe",
                       cote=(-o.z, 0, o.x))
    with m.art("S1"), m.miroir():                                               # les sept ouïes : quatre visibles par côté sur le cou
        for k in range(4):
            q = 3.1 + k * 0.6
            i = int(q)
            p = sec[i][0].lerp(sec[i + 1][0], q - i)
            h, nrm = m.surface(p + V((3, -0.9, 0)), (-1, 0.2, 0))
            m.dome("corail", [h + V((0, math.cos(a) * 0.15, math.sin(a) * 0.11)) for a in [j / 6 * math.tau for j in range(6)]], (1, -0.2, 0), releve=0.04, fond=0.2)
    return m


def ours_brumeux(m):
    from anatomie_b import collerette, gueule, jambe_arriere, jambe_avant, meche, pivots_quadrupede
    teintes(m, corps=(246, 166, 98), dos=(192, 94, 62), ventre=(255, 220, 202), brume=(222, 235, 255), bleu=(62, 92, 250), bouche=(214, 62, 88), oeil=(96, 200, 255))
    pivots_quadrupede(m, (0, 1.15, 1.75), (0, 0.5, 1.95), (0, -0.35, 2.0), (0, -0.95, 2.15), (0, -1.25, 2.2), (0, -1.6, 1.85), (0, 2.0, 1.95), (0, 2.25, 1.95))
    # tronc : croupe ronde, taille, bosse d'épaule
    m.loft([((0, 2.0, 1.72), 0.55, 0.5), ((0, 1.45, 1.75), 0.98, 0.85), ((0, 0.6, 1.72), 1.0, 0.82), ((0, -0.25, 1.88), 1.12, 1.02), ((0, -0.95, 1.95), 0.98, 0.92), ((0, -1.4, 2.0), 0.7, 0.7)],
           lambda f: "dos" if f.h > 0.35 and f.i < 2 else "ventre" if f.h < -0.6 and f.i >= 2 else "corps",
           n=10, arts=["Bassin", "Bassin", "Poitrine", "Poitrine", "Poitrine"], bruit=0.04)
    with m.art("Bassin"):
        m.bloc("dos", (0, 2.18, 1.95), (0.3, 0.3, 0.28), n=6)
    jambe_avant(m, (0.92, -0.55, 1.75), (1.12, -0.5, 0.98), (1.14, -0.72, 0.4), (0.56, 0.42, 0.4), ("corps", "dos", "dos"), (0.52, 0.95, 0.5, 0.42))
    jambe_arriere(m, (0.8, 1.35, 1.5), (0.98, 0.98, 0.9), (0.98, 1.4, 0.55), (0.98, 1.28, 0.32), (0.66, 0.42, 0.34, 0.32), ("corps", "dos", "dos"), (0.46, 0.85, 0.42, 0.36))
    # cape de brume : trois rangs de volutes qui se recouvrent
    with m.art("Poitrine"):
        for y, z, rx, rz, nb, L, l, ouv in ((0.1, 2.05, 0.98, 0.95, 6, 1.0, 0.44, 0.35), (-0.4, 2.1, 1.02, 0.98, 7, 0.95, 0.42, 0.5), (-0.92, 2.15, 0.92, 0.92, 8, 0.85, 0.4, 0.75)):
            collerette(m, "brume", (0, y, z), (0, 1, 0.05), rx, rz, nb, L, l, 0.17, debut=-0.25, fin=math.pi + 0.25, ouverture=ouv, leve=0.28)
        for x, z in ((0, 1.25), (0.42, 1.4), (-0.42, 1.4)):                    # poitrail
            meche(m, "ventre", (x, -1.1, z + 0.25), (x * 0.4, -0.35, -1), 0.75, 0.32, 0.18)
    # tête énorme, museau court et large
    haut = [((0, -0.95, 2.42), 0.72, 0.7), ((0, -1.45, 2.5), 1.08, 0.88, 0.62), ((0, -1.95, 2.42), 0.95, 0.74, 0.45), ((0, -2.3, 2.22), 0.6, 0.46, 0.24), ((0, -2.85, 2.12), 0.52, 0.36, 0.22)]
    bas = [((0, -1.45, 1.9), 0.72, 0.2, 0.34), ((0, -1.95, 1.84), 0.68, 0.14, 0.3), ((0, -2.4, 1.86), 0.5, 0.12, 0.24), ((0, -2.75, 1.88), 0.36, 0.1, 0.18)]
    gueule(m, haut, bas, (0, -1.5, 1.95), 0.42,
           lambda f: "sombre" if f.h < -0.62 and f.i >= 2 else "ventre" if f.i >= 3 or (f.i == 2 and f.h < 0.1) else "corps",
           lambda f: "bouche" if f.h > 0.62 else "ventre",
           dents_haut=((0.97, 0.72, 0.42), (0.88, 0.95, 0.22), (0.78, 0.95, 0.2), (1.0, 0.28, 0.2)), dents_bas=((0.92, 0.72, 0.36), (0.72, 0.85, 0.2), (0.55, 0.88, 0.18)), r_dent=0.1)
    with m.art("Tete"):
        m.loft([((0, -2.78, 2.42), 0.3, 0.16), ((0, -3.02, 2.36), 0.26, 0.17)], "sombre", n=6, debut="rond", fin="rond")                  # truffe
        with m.miroir():
            m.oeil((0.58, -2.24, 2.62), (0.42, -0.95, 0.25), 0.32, 0.31, incl=0.3)
            m.loft([((0.1, -2.38, 2.72), 0.12, 0.1), ((0.5, -2.32, 2.9), 0.24, 0.15), ((0.98, -1.85, 3.02), 0.12, 0.1)], "corps", n=6, cote=(0, 1, 0))      # arcade
            # oreille ronde
            m.loft([((0.72, -1.3, 3.0), 0.26, 0.13), ((0.86, -1.28, 3.3), 0.32, 0.15), ((0.94, -1.26, 3.52), 0.2, 0.1)], lambda f: "corps", n=7)
            # cornes bleues en vague
            c = courbe([((0.42, -1.75, 3.1), 0.24, 0.24), ((0.62, -1.75, 3.62), 0.2, 0.2), ((1.08, -1.85, 3.88), 0.14, 0.14), ((1.42, -2.1, 3.72), 0.0, 0.0)], 2)
            m.loft(c, lambda f: "bleu", n=6, debut="rien", fin="pointe")
            # joues : plaques de fourrure couchées
            for z, L in ((2.6, 0.6), (2.25, 0.7), (1.98, 0.55)):
                meche(m, "corps", (0.92, -1.55, z), (0.75, 0.55, -0.3), L, 0.26, 0.14, cote=(0, 0.3, 1))
    return m


def serpent_cotier(m):
    from anatomie_b import gueule, meche
    teintes(m, corps=(30, 178, 200), dos=(20, 94, 134), ventre=(196, 216, 252), feu=(250, 84, 44), bouche=(206, 48, 84), oeil=(255, 170, 40))
    ligne = [((0, -1.05, 3.35), 0.42, 0.4), ((0, -0.5, 3.12), 0.46, 0.44), ((0, -0.12, 2.5), 0.52, 0.48), ((0, -0.12, 1.75), 0.58, 0.54), ((0.12, 0.3, 1.1), 0.62, 0.56),
             ((0.85, 0.75, 0.9), 0.62, 0.54), ((0.62, 1.55, 0.72), 0.62, 0.54), ((-0.4, 1.8, 0.58), 0.6, 0.54), ((-1.25, 1.1, 0.52), 0.58, 0.52), ((-1.1, -0.05, 0.5), 0.55, 0.5),
             ((-0.05, -0.55, 0.46), 0.5, 0.46), ((1.15, -0.3, 0.42), 0.44, 0.42), ((1.85, 0.5, 0.42), 0.36, 0.36), ((2.0, 1.15, 0.95), 0.27, 0.27), ((1.85, 1.2, 1.75), 0.2, 0.2)]
    sec = courbe(ligne, 2)
    arts = ["S1"] * 4 + ["S2"] * 4 + ["S3"] * 4 + ["S4"] * 4 + ["S5"] * 4 + ["S6"] * 4 + ["S7"] * 4

    def peau(f):
        if f.h < -0.5:
            return "ventre"
        return "dos" if f.h > (0.1 if f.i % 3 == 0 else 0.68) else "corps"
    m.loft(sec, peau, n=10, arts=arts, debut="plat", fin="rond", bruit=0.03)
    for a, i in (("S1", 1), ("S2", 4), ("S3", 8), ("S4", 12), ("S5", 16), ("S6", 20), ("S7", 24)):
        m.pivot(a, sec[i][0])
    # capuche : cinq lames par côté qui se recouvrent, feu et canard en alternance
    with m.art("S1"), m.miroir():
        for k, (z, y, L, l, leve) in enumerate(((3.42, -0.55, 1.35, 0.34, 0.75), (3.1, -0.32, 1.6, 0.38, 0.34), (2.7, -0.16, 1.55, 0.38, 0.0), (2.3, -0.1, 1.2, 0.34, -0.3))):
            meche(m, "feu" if k % 2 == 0 else "dos", (0.25, y + 0.05 * k, z), (1, 0.18, leve), L, l, 0.12, cote=(0, -0.25, 1), n=4)
        meche(m, "feu", (0.05, -0.55, 3.55), (0.38, 0.35, 1), 1.05, 0.3, 0.12, cote=(1, 0, -0.35), n=4)
    with m.art("S7"):                                                              # sonnette : coquille de bulot
        b, d = sec[-1][0], V((-0.12, -0.05, 1)).normalized()
        r = 0.5
        pts = [(0.0, 0.2), (0.14, 0.36), (0.42, 0.46), (0.5, 0.33), (0.74, 0.37), (0.82, 0.25), (1.02, 0.27), (1.1, 0.15), (1.5, 0)]
        m.loft([(b + d * a, q, q) for a, q in pts], "ivoire", n=8, debut="plat", fin="pointe", bruit=0.05)
    # tête de vipère : triangulaire, plate, joues larges
    haut = [((0, -0.7, 3.42), 0.5, 0.42), ((0, -1.15, 3.58), 1.0, 0.56, 0.42), ((0, -1.65, 3.58), 0.92, 0.5, 0.34), ((0, -2.2, 3.46), 0.62, 0.38, 0.26), ((0, -2.72, 3.36), 0.44, 0.28, 0.2)]
    bas = [((0, -1.15, 3.12), 0.8, 0.16, 0.26), ((0, -1.7, 3.1), 0.76, 0.12, 0.24), ((0, -2.2, 3.12), 0.54, 0.1, 0.2), ((0, -2.62, 3.14), 0.34, 0.1, 0.14)]
    gueule(m, haut, bas, (0, -1.15, 3.2), 0.62,
           lambda f: "sombre" if f.h < -0.62 and f.i >= 1 else "dos" if f.h > 0.62 and f.i >= 1 else "corps",
           lambda f: "bouche" if f.h > 0.62 else "ventre",
           dents_haut=((0.93, 0.7, 0.95), (0.8, 0.9, 0.24), (0.68, 0.92, 0.22)), dents_bas=((0.93, 0.6, 0.38), (0.75, 0.84, 0.22), (0.55, 0.88, 0.2)), r_dent=0.12, art_bas="Tete")
    m.pivot("Tete", (0, -0.8, 3.35))
    with m.art("Tete"), m.miroir():
        m.oeil((0.66, -1.95, 3.7), (0.62, -0.7, 0.32), 0.34, 0.3, incl=0.38)
        m.loft([((0.2, -2.32, 3.86), 0.12, 0.09), ((0.66, -2.0, 4.0), 0.24, 0.12), ((1.06, -1.35, 4.0), 0.12, 0.1)], "dos", n=6, cote=(0.4, 1, 0))
        c = courbe([((0.5, -1.25, 3.95), 0.2, 0.2), ((0.72, -0.95, 4.4), 0.17, 0.17), ((1.0, -0.4, 4.62), 0.11, 0.11), ((1.12, 0.2, 4.55), 0, 0)], 2)
        m.loft(c, "ivoire", n=6, debut="rien", fin="pointe")
        meche(m, "corps", (0.78, -1.05, 3.4), (0.7, 0.7, -0.1), 0.6, 0.26, 0.12, cote=(0, 0.2, 1))
        m.loft([((0.16, -2.6, 3.52), 0.07, 0.05), ((0.19, -2.78, 3.48), 0.06, 0.05)], "sombre", n=4)                 # narine
        m.loft([((0.0, -2.2, 2.68), 0.1, 0.05), ((0.06, -2.85, 2.5), 0.08, 0.045), ((0.22, -3.3, 2.62), 0, 0)], "bouche", n=4, debut="rien", fin="pointe")   # langue fourchue
    return m


def ours_de_l_ecume(m):
    from anatomie_b import gueule, jambe_arriere, jambe_avant, meche, pivots_quadrupede
    teintes(m, neon=("vert",), corps=(98, 50, 204), fonce=(58, 34, 138), vague=(146, 154, 240), ecume=(238, 245, 255), vert=(96, 250, 74), bouche=(224, 66, 128))
    pivots_quadrupede(m, (0, 1.25, 1.75), (0, 0.6, 1.9), (0, -0.3, 2.0), (0, -0.95, 2.1), (0, -1.75, 2.15), (0, -2.1, 1.9), (0, 1.95, 1.85), (0, 2.2, 1.8))
    # tronc : croupe haute, dos long, cou qui s'étire vers l'avant (ours polaire)
    m.loft([((0, 2.1, 1.62), 0.42, 0.42), ((0, 1.6, 1.72), 0.84, 0.8), ((0, 0.7, 1.7), 0.86, 0.76), ((0, -0.3, 1.86), 0.98, 0.92), ((0, -0.95, 1.98), 0.8, 0.78), ((0, -1.7, 2.12), 0.62, 0.62)],
           lambda f: "fonce" if f.h > 0.3 and f.i < 2 else "vague" if f.h < -0.55 and f.i >= 2 else "corps",
           n=10, arts=["Bassin", "Bassin", "Poitrine", "Poitrine", "Poitrine"], bruit=0.04)
    jambe_avant(m, (0.76, -0.45, 1.75), (0.92, -0.5, 1.0), (0.94, -0.85, 0.36), (0.5, 0.36, 0.34), ("corps", "fonce", "ecume"), (0.46, 0.95, 0.42, 0.36), "vert")
    jambe_arriere(m, (0.68, 1.4, 1.55), (0.84, 0.95, 0.95), (0.84, 1.5, 0.55), (0.84, 1.35, 0.3), (0.6, 0.38, 0.3, 0.29), ("corps", "fonce", "ecume"), (0.4, 0.82, 0.38, 0.32), "vert")

    # trois rouleaux : une nappe large qui monte et se recourbe vers l'avant, doigts d'écume au bout
    def rouleau(y, z, h, l, av, ourlet):
        b = V((0, y, z))
        p = [((0, 0.42, -0.3), 1.05, 0.85), ((0, 0.42, 0.28), 1.05, 0.56), ((0, 0.24, 0.76), 0.95, 0.32), ((0, -0.42 * av, 1.02), 0.76, 0.15)]
        m.loft([(b + V(q) * h, l * r, e * h) for q, r, e in p], lambda f: ourlet if f.i == 2 or (f.i == 1 and f.h < 0) else "vague", n=8, debut="rien", fin="rond", bruit=0.05,
               plans={0: (0, 0, 1), 1: (0, -0.1, 1)})
        nb = 3 if ourlet == "vague" else 5
        for k in range(nb):
            x = (k - (nb - 1) / 2) / ((nb - 1) / 2)
            d = V((x * 0.35, -1, -0.55 - 0.25 * (k % 2)))
            o = b + V((x * l * 0.6 / h, -0.5 * av, 1.05)) * h
            m.corne(ourlet, [o - d * 0.12, o + d * 0.24 * h + V((0, 0, 0.05)), o + d * (0.42 + 0.14 * (k % 2)) * h + V((0, 0.05, -0.12)) * h], 0.17 * h, n=4, renfle=1.15)
    with m.art("Bassin"):
        rouleau(1.25, 2.3, 0.72, 0.5, 0.9, "vague")
    with m.art("Poitrine"):
        rouleau(0.15, 2.45, 1.0, 0.68, 1.0, "ecume")
        rouleau(-0.95, 2.55, 1.3, 0.8, 1.0, "ecume")
        with m.miroir():                                                             # crinière : plaques couchées sur l'épaule
            for y, z, L in ((-0.35, 2.4, 0.95), (-0.95, 2.35, 0.9), (-0.7, 1.95, 0.85), (-1.3, 2.0, 0.7)):
                meche(m, "vague", (0.72, y, z), (0.42, 0.75, -0.55), L, 0.32, 0.15, cote=(0, 0.5, 1), n=4)
    # tête en coin, long museau
    haut = [((0, -1.45, 2.2), 0.62, 0.6), ((0, -2.0, 2.3), 0.86, 0.68, 0.45), ((0, -2.5, 2.22), 0.72, 0.52, 0.32), ((0, -2.95, 2.05), 0.46, 0.34, 0.2), ((0, -3.6, 1.95), 0.38, 0.28, 0.17)]
    bas = [((0, -2.0, 1.8), 0.6, 0.16, 0.28), ((0, -2.55, 1.76), 0.54, 0.12, 0.24), ((0, -3.05, 1.76), 0.38, 0.1, 0.18), ((0, -3.45, 1.78), 0.27, 0.1, 0.14)]
    gueule(m, haut, bas, (0, -2.05, 1.88), 0.44,
           lambda f: "fonce" if f.h < -0.62 and f.i >= 1 else "vague" if f.i >= 3 or (f.i == 2 and f.h < 0.1) else "corps",
           lambda f: "bouche" if f.h > 0.62 else "vague",
           dents_haut=((0.97, 0.7, 0.38), (0.86, 0.92, 0.2), (0.75, 0.92, 0.18)), dents_bas=((0.94, 0.66, 0.32), (0.75, 0.84, 0.18)), r_dent=0.085)
    with m.art("Tete"):
        m.loft([((0, -3.45, 2.2), 0.24, 0.13), ((0, -3.76, 2.14), 0.2, 0.14)], "fonce", n=5)
        with m.miroir():
            m.oeil((0.5, -2.7, 2.42), (0.55, -0.85, 0.3), 0.29, 0.27, incl=0.36, iris="vert", contour="fonce", pupille="fonce")
            m.loft([((0.1, -2.95, 2.5), 0.1, 0.08), ((0.46, -2.72, 2.72), 0.2, 0.12), ((0.86, -2.2, 2.8), 0.1, 0.09)], "corps", n=6, cote=(0.3, 1, 0))
            m.loft([((0.66, -1.75, 2.7), 0.2, 0.11), ((0.84, -1.6, 2.92), 0.25, 0.12), ((0.95, -1.5, 3.08), 0.14, 0.08)], "corps", n=6)            # petite oreille d'ours polaire
            # bois de corail
            t = [V((0.4, -2.1, 2.82)), V((0.75, -2.15, 3.3)), V((1.3, -2.05, 3.7)), V((1.55, -2.1, 4.25))]
            m.loft([(t[0], 0.15, 0.15), (t[1], 0.14, 0.14), (t[2], 0.12, 0.12), (t[3], 0.1, 0.1)], "vert", n=5, debut="rien", fin="rond", bruit=0.1)
            for a, d, L in ((t[1], V((0.15, -0.75, 0.6)), 0.55), (t[2], V((0.9, -0.2, 0.25)), 0.6), (t[1].lerp(t[2], 0.6), V((-0.1, -0.1, 1)), 0.6)):
                d.normalize()
                m.loft([(a, 0.11, 0.11), (a + d * L, 0.09, 0.09)], "vert", n=4, debut="rien", fin="rond")
    return m


def flamant_des_falaises(m):
    from anatomie_b import gueule, meche, plume
    teintes(m, corps=(42, 172, 166), dos=(22, 92, 114), clair=(196, 220, 230), rouge=(248, 58, 58), bouche=(150, 26, 60), oeil=(255, 214, 60))
    m.pivot("Corps", (0, 0.1, 2.75))
    m.pivot("Tete", (0, -0.7, 2.95))
    with m.art("Corps"):
        m.loft([((0, 1.35, 2.85), 0.26, 0.24), ((0, 0.8, 2.78), 0.62, 0.56), ((0, 0.1, 2.72), 0.82, 0.74), ((0, -0.5, 2.8), 0.74, 0.7), ((0, -0.95, 3.0), 0.42, 0.44)],
               lambda f: "dos" if f.h > 0.35 else "clair" if f.h < -0.45 else "corps", n=10, bruit=0.05)
        for k in range(5):                                                               # queue en éventail, bouts rouges
            x = (k - 2) / 2
            plume(m, lambda f: "rouge" if f.i == 2 else "dos", (x * 0.22, 1.15, 2.88 - abs(x) * 0.1), (x * 0.55, 1, 0.12), 1.25 - abs(x) * 0.2, 0.24, 0.07, (1, 0, -x * 0.4), tombe=0.25)
        with m.miroir():
            for x, z, L in ((0.0, 2.72, 0.7), (0.42, 2.85, 0.75), (0.28, 2.42, 0.6)):    # plastron de plumes
                meche(m, "clair", (x, -0.82 + x * 0.35, z), (x * 0.5, 0.1, -1), L, 0.27, 0.14, cote=(1, x * 0.6, 0), n=4)
    # cou en S rayé de strates
    ligne = courbe([((0, -0.6, 2.85), 0.42, 0.44), ((0, -1.15, 3.2), 0.3, 0.32), ((0, -1.2, 3.75), 0.25, 0.27), ((0, -0.85, 4.25), 0.25, 0.27), ((0, -0.8, 4.8), 0.32, 0.32)], 3)
    with m.art("Tete"):
        m.loft(ligne, lambda f: ("corps", "dos", "corps", "clair")[f.i % 4], n=8, debut="rond", fin="rond", bruit=0.05)
        haut = [((0, -0.45, 4.98), 0.42, 0.4), ((0, -0.9, 5.08), 0.6, 0.5, 0.36), ((0, -1.38, 5.05), 0.5, 0.42, 0.26), ((0, -1.85, 4.98), 0.38, 0.34, 0.2), ((0, -2.35, 4.72), 0.31, 0.28, 0.18),
                ((0, -2.62, 4.25), 0.2, 0.2, 0.16), ((0, -2.6, 3.8), 0, 0)]
        bas = [((0, -1.2, 4.62), 0.38, 0.12, 0.26), ((0, -1.65, 4.56), 0.34, 0.1, 0.28), ((0, -2.05, 4.42), 0.26, 0.09, 0.24), ((0, -2.3, 4.2), 0.16, 0.07, 0.14)]
        gueule(m, haut, bas, (0, -1.2, 4.68), 0.42,
               lambda f: "bouche" if f.h < -0.62 and 1 <= f.i <= 4 else "sombre" if f.i >= 4 else "rouge" if f.i == 3 else "clair" if f.i == 2 else "corps",
               lambda f: "bouche" if f.h > 0.62 else "sombre" if f.i >= 2 else "rouge",
               dents_haut=((0.36, 0.86, 0.2), (0.46, 0.86, 0.2), (0.55, 0.86, 0.2), (0.64, 0.86, 0.18)), dents_bas=((0.4, 0.8, 0.17), (0.62, 0.8, 0.17), (0.84, 0.8, 0.15)), r_dent=0.075,
               art_bas="Tete", fin="pointe", langue=None)
        m.pivot("Tete", (0, -0.7, 2.95))
        m.pivots.pop("Machoire", None)
        for k, (x, L, z) in enumerate(((0, 1.25, 1.0), (0.24, 1.1, 0.75), (-0.24, 1.1, 0.75))):       # aigrettes
            plume(m, lambda f: "rouge" if f.i else "dos", (x, -0.75, 5.45), (x * 1.6, 0.95, z), L, 0.2, 0.09, (0.3, 0, 0) if k == 0 else (0.6, 0.6, 0), tombe=0.3)
        with m.miroir():
            m.oeil((0.44, -1.22, 5.2), (0.75, -0.62, 0.15), 0.25, 0.25, incl=0.35)
            m.loft([((0.14, -1.55, 5.38), 0.09, 0.07), ((0.48, -1.3, 5.5), 0.17, 0.1), ((0.72, -0.85, 5.56), 0.15, 0.1), ((1.05, -0.2, 5.85), 0, 0)], "dos", n=5, fin="pointe", cote=(0.4, 1, 0))
    # ailes à demi ouvertes : couvertures, rémiges, bouts rouges
    with m.miroir():
        e, c, b = V((0.62, -0.35, 3.05)), V((1.65, -0.35, 3.72)), V((2.55, -0.05, 3.9))
        m.pivot2("Aile", e)
        m.pivot2("BoutAile", c)
        with m.art("AileG"):
            m.loft([(e - V((0.25, 0, 0.1)), 0.3, 0.26), (e.lerp(c, 0.4), 0.3, 0.24), (c, 0.24, 0.2)], "corps", n=6, cote=(0, 1, 0), bruit=0.05)
            for k in range(4):
                p = e.lerp(c, 0.12 + k * 0.27) + V((0, 0.12, -0.05))
                plume(m, "dos", p, (0.12 + 0.12 * k, 0.8, -0.72 + 0.06 * k), 1.35 + 0.05 * k, 0.27, 0.07, (1, 0, 0.5))
                plume(m, "clair" if k % 2 else "corps", p + V((0, 0.0, 0.1)), (0.1 + 0.12 * k, 0.8, -0.55), 0.72, 0.25, 0.09, (1, 0, 0.5))
        with m.art("BoutAileG"):
            m.loft([(c - (b - c) * 0.1, 0.23, 0.2), (b, 0.13, 0.12)], "corps", n=6, cote=(0, 1, 0))
            for k in range(5):
                p = c.lerp(b, 0.1 + k * 0.22) + V((0, 0.08, 0))
                plume(m, lambda f: "rouge" if f.i == 2 else "dos", p, (0.35 + 0.28 * k, 0.75 - 0.08 * k, -0.6 + 0.16 * k), 1.45 + 0.08 * k, 0.24, 0.06, (0.8, -0.3, 0.6))
            for k in range(3):
                plume(m, "corps", c.lerp(b, 0.15 + k * 0.35) + V((0, 0.02, 0.1)), (0.4 + 0.3 * k, 0.75, -0.4 + 0.12 * k), 0.7, 0.22, 0.08, (0.8, -0.3, 0.6))
    # pattes : une droite, une levée

    def patte_oiseau(art, h, a, p, bas, avance):
        m.pivot(art, h)
        with m.art(art):
            m.loft([(h + V((0, 0, 0.3)), 0.24, 0.32), (h, 0.27, 0.34), (h.lerp(a, 0.42), 0.13, 0.14)], "corps", n=6, fin="rond", bruit=0.05)
            m.loft([(h.lerp(a, 0.3), 0.1, 0.1), (a + (h - a) * 0.12, 0.09, 0.09), (a, 0.15, 0.15), (a + (p - a) * 0.15, 0.09, 0.09), (p, 0.1, 0.1)], "rouge", n=6, debut="rien", fin="rond")
            for k in (-1, 0, 1):                                                          # trois doigts et palmure
                d = (V(avance) + V((k * 0.55, 0, 0))).normalized()
                m.loft([(p, 0.09, 0.08), (p + d * 0.4, 0.1, 0.07), (p + d * 0.62, 0.07, 0.06)], "rouge", n=5, debut="rien", fin="rond")
                m.griffe("sombre", p + d * 0.58, d, 0.28, 0.085, n=4, chute=0.2)
            d1, d2 = [(V(avance) + V((k * 0.5, 0, 0))).normalized() * 0.55 for k in (-1, 1)]
            m.plaque("rouge", [p, p + d1, p + V(avance).normalized() * 0.42, p + d2], 0.05, normale=V(avance).cross(V((1, 0, 0))))
            m.griffe("sombre", p + V((0, 0.05, 0)), -V(avance), 0.3, 0.08, n=4, chute=0.15)
    patte_oiseau("SerreG", V((0.3, 0.05, 2.15)), V((0.26, 0.22, 1.15)), V((0.22, 0.05, 0.09)), 0, (0.05, -1, 0))
    patte_oiseau("SerreD", V((-0.34, -0.1, 2.15)), V((-0.42, 0.1, 1.4)), V((-0.42, -0.72, 1.25)), 0, (-0.05, -0.65, -0.75))
    return m


def homard_du_phare(m):
    from anatomie_b import gueule
    teintes(m, neon=("vert",), corps=(214, 62, 200), dos=(122, 40, 156), clair=(254, 198, 222), vert=(16, 190, 70), bouche=(150, 24, 76))
    m.pivot("Corps", (0, 0, 1.05))
    m.pivot("Tete", (0, -1.05, 1.2))
    crustace = m.morphotype == "Crustace"      # fiche du catalogue : pinces articulées ; sinon Hexapode (mandibules)
    peau = lambda f: "clair" if f.h < -0.45 else "dos" if f.h > 0.72 else "corps"  # noqa: E731
    with m.art("Corps"):
        m.loft([((0, 0.75, 1.0), 0.72, 0.58), ((0, 0.3, 1.05), 0.98, 0.78, 0.6), ((0, -0.4, 1.08), 1.02, 0.82, 0.62), ((0, -1.05, 1.1), 0.84, 0.64, 0.5)], peau, n=10, phase=0.5, bruit=0.03)
        # queue : anneaux qui se recouvrent, puis éventail relevé
        ligne = [(0.85, 1.0), (1.3, 0.98), (1.75, 0.92), (2.2, 0.92), (2.6, 1.08), (2.92, 1.4)]
        for k in range(5):
            (y0, z0), (y1, z1) = ligne[k], ligne[k + 1]
            r = 0.78 - 0.09 * k
            m.loft([((0, y0 - 0.18, z0), r * 0.84, r * 0.62), ((0, (y0 + y1) / 2, (z0 + z1) / 2), r * 1.0, r * 0.76), ((0, y1, z1), r * 1.06, r * 0.82, r * 0.7)],
                   lambda f, k=k: "clair" if f.h < -0.5 else "dos" if f.i == 1 and f.h > -0.1 else "corps", n=8, phase=0.5, debut="rien", fin="plat")
        for x in (-2, -1, 0, 1, 2):
            d = V((x * 0.42, 0.75 - abs(x) * 0.12, 0.85)).normalized()
            b = V((x * 0.14, 2.88, 1.35))
            m.loft([(b, 0.16, 0.09), (b + d * 0.6, 0.32, 0.1), (b + d * 1.05, 0.3, 0.07), (b + d * 1.25, 0.12, 0.04)], lambda f: "dos" if f.i == 0 else "corps" if f.i == 1 else "clair", n=6,
                   debut="rien", fin="plat", cote=(1, 0, -x * 0.35))
        # le phare
        o, u = V((0, 0.12, 1.62)), V((0, 0.12, 1)).normalized()
        m.loft([(o + u * z, r, r) for z, r in ((-0.1, 0.72), (0.16, 0.6), (0.52, 0.52), (0.88, 0.47), (1.24, 0.43), (1.52, 0.41))],
               lambda f: "dos" if f.i == 0 else "clair" if f.i % 2 else "corps", n=8, debut="rien", fin="plat")
        m.loft([(o + u * 1.5, 0.42, 0.42), (o + u * 1.58, 0.62, 0.62), (o + u * 1.7, 0.62, 0.62)], "dos", n=8, debut="plat", fin="plat")
        m.loft([(o + u * 1.66, 0.27, 0.27), (o + u * 1.9, 0.38, 0.38), (o + u * 2.2, 0.3, 0.3)], "vert", n=6, debut="rien", fin="plat")
        m.loft([(o + u * 2.14, 0.5, 0.5), (o + u * 2.26, 0.5, 0.5), (o + u * 2.72, 0, 0)], "dos", n=8, debut="plat", fin="pointe")
        for k in range(4):
            a = k * math.tau / 4 + 0.78
            q = V((math.cos(a) * 0.4, math.sin(a) * 0.4, 0))
            m.loft([(o + u * 1.66 + q, 0.05, 0.05), (o + u * 2.2 + q, 0.05, 0.05)], "dos", n=4, debut="rien", fin="rien")
        m.dome("dos", [o + V((-0.14, -0.62, 0.1)), o + V((0.14, -0.62, 0.1)), o + V((0.14, -0.58, 0.4)), o + V((0, -0.56, 0.52)), o + V((-0.14, -0.58, 0.4))], (0, -1, 0.1), releve=0.03, fond=0.2)
        # cristaux et balanes au pied de la tour
        for x, y, h, r in ((0.62, 0.35, 0.75, 0.17), (0.82, -0.02, 0.5, 0.14), (-0.66, 0.42, 0.62, 0.16), (-0.82, 0.02, 0.8, 0.17)):
            d = V((x * 0.7, 0.15, 1)).normalized()
            b = V((x, y, 1.62 - abs(x) * 0.15))
            m.loft([(b - d * 0.15, r * 0.8, r * 0.8), (b + d * h * 0.6, r, r), (b + d * h, 0, 0)], "vert", n=5, debut="rien", fin="pointe")
        for x, y, r in ((0.5, -0.55, 0.2), (-0.42, -0.62, 0.23), (-0.72, -0.4, 0.16), (0.78, -0.42, 0.15)):
            p, nrm = m.surface((x, y, 5), (0, 0, -1))
            m.loft([(p - nrm * 0.08, r, r), (p + nrm * r * 0.8, r * 0.55, r * 0.55)], "clair", n=6, debut="rien", fin="plat")
    # tête : rostre, arcades, gueule à mandibules
    haut = [((0, -0.95, 1.32), 0.74, 0.46), ((0, -1.4, 1.36), 0.72, 0.44, 0.24), ((0, -1.85, 1.3), 0.52, 0.34, 0.2), ((0, -2.15, 1.24), 0.36, 0.24, 0.16)]
    bas = [((0, -1.2, 0.98), 0.62, 0.12, 0.24), ((0, -1.65, 0.96), 0.52, 0.1, 0.22), ((0, -2.05, 0.98), 0.34, 0.08, 0.16)]
    gueule(m, haut, bas, (0, -1.2, 1.05), 0.42, lambda f: "bouche" if f.h < -0.62 and f.i else "dos" if f.h > 0.62 else "corps", lambda f: "bouche" if f.h > 0.62 else "corps",
           dents_haut=((0.95, 0.75, 0.24), (0.78, 0.9, 0.2), (0.6, 0.92, 0.18)), dents_bas=((0.95, 0.65, 0.24), (0.7, 0.85, 0.18)), r_dent=0.09, art_bas="Tete" if crustace else "Mandibules", langue=None)
    m.pivot("Tete", (0, -1.05, 1.2))
    with m.art("Tete"):
        m.corne("dos", [(0, -1.5, 1.72), (0, -2.1, 1.78), (0, -2.65, 2.05)], 0.2, n=5)
        with m.miroir():
            m.loft([((0.42, -1.5, 1.55), 0.2, 0.2), ((0.56, -1.68, 1.9), 0.24, 0.24), ((0.58, -1.72, 2.02), 0.3, 0.3)], "corps", n=7, debut="rien", fin="rond")
            m.oeil((0.6, -1.95, 2.02), (0.3, -0.95, 0.12), 0.3, 0.31, incl=0.34, iris="vert")
            m.loft([((0.24, -1.98, 2.16), 0.1, 0.08), ((0.6, -1.88, 2.34), 0.22, 0.12), ((1.0, -1.5, 2.4), 0.09, 0.08)], "dos", n=6, cote=(0, 1, 0))
            m.loft([(p, r, r) for p, r in (((0.34, -1.9, 1.5), 0.1), ((0.75, -2.35, 1.9), 0.08), ((1.35, -2.2, 2.75), 0.065), ((2.05, -1.35, 3.3), 0.05), ((2.7, -0.1, 3.35), 0.0))],
                   "dos", n=5, debut="rien", fin="pointe")                                      # longues antennes
            m.corne("dos" if crustace else "clair", [(0.18, -2.1, 1.4), (0.34, -2.6, 1.55), (0.62, -2.85, 1.85)], 0.06, n=4)

    # pinces : G broyeuse, D cisaille
    def pince(c, s, k, long):
        # Hexapode : pas d'articulation de pince, elles suivent la tête et frappent avec elle
        bras, main = ("PinceBras" + c, "PinceMain" + c) if crustace else ("Tete", "Tete")
        base = "corps" if crustace else "dos"
        ep, co, po = V((s * 0.7, -0.95, 1.1)), V((s * 1.6, -1.2, 1.2)), V((s * 2.0, -1.65, 1.5))
        if crustace:
            m.pivot(bras, ep)
            m.pivot(main, po)
        with m.art(bras):
            m.loft([(ep - V((s * 0.2, 0, 0)), 0.24, 0.24), (ep.lerp(co, 0.55), 0.32, 0.32), (co, 0.27, 0.27)], "corps", n=7, cote=(0, 1, 0), bruit=0.04)
            m.loft([(co, 0.25, 0.25), (co.lerp(po, 0.5), 0.36, 0.36), (po, 0.26, 0.26)], "corps", n=7, bruit=0.04)
            m.corne("corps", [co + V((s * 0.15, 0.1, 0.1)), co + V((s * 0.5, 0.2, 0.3))], 0.16, n=4)
        with m.art(main):
            d = V((s * 0.12, -0.92, 0.4)).normalized()
            lat = V((s, 0, 0))
            z = V((0, 0.4, 0.92)).normalized()

            def q(a, b, h):
                return po + (d * a * long + lat * b + z * h) * k
            m.loft([(q(-0.1, 0, 0), 0.24 * k, 0.24 * k), (q(0.35, 0, 0), 0.4 * k, 0.55 * k), (q(0.85, 0, -0.05), 0.42 * k, 0.66 * k), (q(1.15, 0, -0.2), 0.32 * k, 0.44 * k)],
                   lambda f: "clair" if f.h < -0.6 else "corps", n=8, phase=0.5, bruit=0.04)
            m.loft([(q(0.95, 0, -0.32), 0.3 * k, 0.32 * k), (q(1.45, 0, -0.42), 0.26 * k, 0.27 * k), (q(1.95, 0, -0.18), 0.15 * k, 0.16 * k), (q(2.2, 0, 0.12), 0, 0)],
                   lambda f: "clair" if f.i >= 1 else base, n=7, debut="rien", fin="pointe", bruit=0.03)       # doigt fixe
            m.loft([(q(0.85, 0, 0.42), 0.27 * k, 0.26 * k), (q(1.25, 0, 0.88), 0.27 * k, 0.26 * k), (q(1.75, 0, 0.92), 0.16 * k, 0.17 * k), (q(2.1, 0, 0.55), 0, 0)],
                   lambda f: "clair" if f.i >= 1 else base, n=7, debut="rien", fin="pointe", bruit=0.03)       # doigt mobile
            for a, h, sens, L in ((1.25, -0.2, 1, 0.24), (1.55, -0.16, 1, 0.2), (1.35, 0.64, -1, 0.22), (1.65, 0.72, -1, 0.18)):
                m.crocs("ivoire", [q(a, 0, h)], z * sens, L * k, 0.12 * k)
    pince("G", 1, 1.25, 0.95)
    pince("D", -1, 0.92, 1.3)
    with m.miroir():
        for n, y, dy in zip(("P1", "P2", "P3") if crustace else ("Av", "Mi", "Ar"), (-0.35, 0.1, 0.5), (-0.55, 0.0, 0.6)):
            h, g, p = V((0.75, y, 0.8)), V((1.5, y + dy * 0.5, 1.12)), V((2.05, y + dy * 1.15, 0.0))
            m.pivot2(n + "Cuisse", h)
            m.pivot2(n + "Tarse", g)
            with m.art(n + "CuisseG"):
                m.loft([(h - V((0.15, 0, 0)), 0.2, 0.2), (h.lerp(g, 0.5), 0.25, 0.25), (g, 0.18, 0.18)], "corps", n=6, cote=(0, 1, 0), bruit=0.04)
            with m.art(n + "TarseG"):
                m.loft([(g + (g - p) * 0.08, 0.17, 0.17), (g.lerp(p, 0.4), 0.19, 0.19), (p, 0, 0)], "dos", n=6, fin="pointe", cote=(0, 1, 0))
    return m
