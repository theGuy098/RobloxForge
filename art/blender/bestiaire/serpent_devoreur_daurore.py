"""Apophis, le dévoreur d'aurore (fiche 100, boss) : serpent dressé, capuchon à yeux, cornes en croissant, soleil noir fissuré dans ses anneaux."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "serpent_devoreur_daurore", "Serpentiforme", 15, 14000, "boss"
ARTICULATIONS_EN_PLUS = {"Machoire": "Tete"}
MATIERES = {
    "nuit": {"hex": "#241022", "matiere": "ecaille"},
    "prune": {"hex": "#5A1E4A", "matiere": "ecaille"},
    "or": {"hex": "#C9972F", "matiere": "metal"},
    "ventre": {"hex": "#C9972F", "matiere": "ecaille"},
    "azur": {"hex": "#1D5E73", "matiere": "ecaille"},
    "ivoire": {"hex": "#EDE0BE", "matiere": "os"},
    "braise": {"hex": "#FF5A1F", "matiere": "lueur"},
    "bouche": {"hex": "#8A1F3C", "matiere": "peau"},
    "noir": {"hex": "#150A14", "matiere": "pierre"},
}


def spline(pts, k):
    """Catmull-Rom : [(point, rayon)] affiné k fois."""
    P = [(V(p), r) for p, r in pts]
    out = []
    for i in range(len(P) - 1):
        a, b, c, d = P[max(i - 1, 0)], P[i], P[i + 1], P[min(i + 2, len(P) - 1)]
        for j in range(k):
            t = j / k
            p = .5 * (2 * b[0] + (c[0] - a[0]) * t + (2 * a[0] - 5 * b[0] + 4 * c[0] - d[0]) * t * t + (3 * b[0] - a[0] - 3 * c[0] + d[0]) * t ** 3)
            out.append((p, b[1] + (c[1] - b[1]) * t))
    out.append(P[-1])
    return out


def anneaux_sol():
    """Deux tours lovés, de la queue (dehors) jusqu'au pied du corps dressé."""
    pts = []
    n = 30
    for i in range(n + 1):
        t = i / n
        a = math.radians(90 - 720 * (1 - t))           # finit à l'arrière, sous le corps
        rx, ry = 4.1 - 2.7 * t ** 3, 3.7 - 2.3 * t ** 3
        r = .18 + 1.0 * min(1, t * 2.2)
        z = r * .9 + 1.15 * max(0, t - .45)
        pts.append((V((rx * math.cos(a), .5 + ry * math.sin(a), z)), r))
    return pts


def troncon(m, pts, art, devant):
    """Tronçon d'écailles : dos nuit à bandes prune, ventre doré à plastrons."""
    for i in range(len(pts) - 1):
        (a, ra), (b, rb) = pts[i], pts[i + 1]
        d = (b - a).normalized()
        v = devant(a.lerp(b, .5))
        v = (v - d * v.dot(d)).normalized()
        lat = d.cross(v).normalized()
        with m.art(art):
            L(m, [(a - d * ra * .18, ra * .98, ra * .98), (a.lerp(b, .5), (ra + rb) * .53, (ra + rb) * .53), (b + d * rb * .14, rb * .95, rb * .95)],
              "prune" if i % 4 == 0 else "nuit", n=10, debut="rien", fin="rien", cote=lat)
            r = (ra + rb) * .53
            c = a.lerp(b, .5)
            tube(m, "ventre", [c + (lat * math.sin(q) + v * math.cos(q)) * r * .98 for q in (-1.0, -.55, 0, .55, 1.0)], [r * .06, r * .19, r * .23, r * .19, r * .06], n=5, cote=d)
            if i % 2 == 0:
                tube(m, "or", [a + (lat * math.sin(q) - v * math.cos(q)) * ra * 1.0 for q in (-1.9, -.95, 0, .95, 1.9)], [.03, ra * .06, ra * .08, ra * .06, .03], n=4, cote=d)


def lame(m, p, d, haut, h, lg):
    """Lame dorsale en aileron doré à cœur azur."""
    p, d, u = V(p), V(d).normalized(), V(haut).normalized()
    lat = d.cross(u).normalized()
    m.plaque("or", [p - d * lg * .5 - u * .2, p + d * lg * .5 - u * .2, p + d * lg * .1 + u * h * .5, p - d * lg * .75 + u * h], .14, normale=lat)
    m.plaque("azur", [p - d * lg * .2, p + d * lg * .22, p - d * lg * .1 + u * h * .5], .22, normale=lat)


# corps dressé en S : (point, rayon), du sol à la nuque
DRESSE = [((0, 1.9, 2.1), 1.2), ((0, 2.35, 3.4), 1.25), ((0, 1.9, 4.8), 1.3), ((0, 1.05, 6.2), 1.28), ((0, .75, 7.7), 1.22),
          ((0, 1.0, 9.2), 1.12), ((0, .9, 10.5), 1.0), ((0, .35, 11.4), .92), ((0, -.2, 11.75), .86)]


def modele(m):
    sol = anneaux_sol()
    corps = spline(DRESSE, 3)                       # 25 points
    m.pivot("Racine", (0, .5, 0))
    m.pivot("Tete", (0, -.1, 11.75))
    for n, p in (("S1", corps[21][0]), ("S2", corps[17][0]), ("S3", corps[12][0]), ("S4", corps[6][0]), ("S5", corps[0][0]), ("S6", sol[20][0]), ("S7", sol[10][0])):
        m.pivot(n, p)
    devant = lambda p: V((0, -1, 0))
    for art, i, j in (("S4", 0, 6), ("S3", 6, 12), ("S2", 12, 17), ("S1", 17, 25)):
        troncon(m, corps[i:j + 1], art, devant)
    dehors = lambda p: V((p.x, p.y - .5, .35))
    for art, i, j in (("S7", 0, 10), ("S6", 10, 20), ("S5", 20, 31)):
        troncon(m, sol[i:j + 1], art, dehors) if j < 31 else troncon(m, sol[i:] + [corps[0]], art, dehors)
    with m.art("S7"):
        m.corne("nuit", [sol[0][0], sol[0][0] + V((-.7, -.1, .05)), sol[0][0] + V((-1.2, -.5, .25))], .2, n=6)
    # lames dorsales, du cou à la queue
    for i in (3, 6, 9, 12, 15, 18, 21):
        p, r = corps[i]
        d = (corps[i + 1][0] - corps[i - 1][0]).normalized()
        u = V((0, 1, 0)) - d * d.y
        u.normalize()
        with m.art("S4" if i < 6 else "S3" if i < 12 else "S2" if i < 17 else "S1"):
            lame(m, p + u * r * .95, d, u, 1.25, 1.0)
    for i in (5, 9, 13, 17, 21, 25, 28):
        p, r = sol[i]
        d = (sol[i + 1][0] - sol[i - 1][0]).normalized()
        u = V((0, 0, 1)) - d * d.z
        u.normalize()
        with m.art("S7" if i < 10 else "S6" if i < 20 else "S5"):
            lame(m, p + u * r * .92, d, u, r * .85, r * .9)
    # capuchon de cobra : membrane azur bordée d'or, côtes, ocelles
    bord = [(1.0, 6.3), (2.2, 7.4), (3.25, 8.7), (3.7, 10.0), (3.45, 11.1), (2.55, 11.9), (1.3, 12.1), (.7, 12.2)]
    axe_z = [6.5, 7.4, 8.4, 9.5, 10.4, 11.0, 11.4, 11.7]
    for s in (1, -1):
        with m.art("S2"):
            E = [V((s * x, 1.15 - .28 * (x / 3.7) ** 2 * 2.2, z)) for x, z in bord]
            C = [V((0, 1.25, z)) for z in axe_z]
            M = [c.lerp(e, .55) + V((0, .25, 0)) for c, e in zip(C, E)]
            for i in range(len(bord) - 1):
                for a, b, role in ((C, M, "prune"), (M, E, "azur")):
                    q = [a[i], b[i], b[i + 1], a[i + 1]]
                    face(m, role, q, (0, -1, 0))
                    face(m, "nuit" if role == "prune" else "prune", [p + V((0, .16, 0)) for p in q], (0, 1, 0))
                face(m, "or", [E[i], E[i + 1], E[i + 1] + V((0, .16, 0)), E[i] + V((0, .16, 0))], (s, 0, 0))
            tube(m, "or", E, [.12, .18, .2, .21, .2, .18, .15, .1], n=6, cote=(0, 1, 0))
            for i in (1, 2, 3, 4, 5):
                tube(m, "or", [C[i] + V((s * .8, -.08, 0)), M[i] + V((0, -.08, .05)), E[i]], [.1, .08, .06], n=4, cote=(0, 1, 0))
            # deux yeux peints par aile du capuchon
            for x, z, k in ((2.35, 10.55, 1.0), (2.15, 8.9, .75)):
                y = M[4].y - .28 if k == 1 else M[2].y - .27
                c = V((s * x, y, z))
                for rx, rz, role, dy in ((.78, .5, "or", 0), (.6, .36, "ivoire", -.06), (.3, .3, "azur", -.12), (.1, .24, "noir", -.18)):
                    pts = [c + V((rx * k * math.cos(a), dy, rz * k * math.sin(a) + s * x * 0 )) for a in [j / 10 * math.tau for j in range(10)]]
                    face(m, role, pts, (0, -1, 0))
                tube(m, "or", [c + V((-.8 * k, -.05, -.05)), c + V((0, -.08, -.75 * k)), c + V((s * .2 * k, -.05, -.9 * k))], [.03, .08, .02], n=4, cote=(0, 1, 0))
    # tête : crâne large en fer de lance, mâchoire déboîtée
    haut = [((0, .4, 12.05), .75, .6), ((0, -.5, 12.35), 1.4, .8), ((0, -1.45, 12.2), 1.18, .62), ((0, -2.3, 11.98), .78, .42), ((0, -2.95, 11.88), .45, .28)]
    bas = [((0, .2, 11.35), .72, .35), ((0, -.6, 11.3), 1.02, .36), ((0, -1.5, 11.35), .82, .28), ((0, -2.25, 11.38), .54, .2), ((0, -2.8, 11.42), .3, .13)]
    gueule(m, haut, bas, (0, -.05, 11.6), .52, lambda f: "nuit" if f.h > -.25 else "bouche", lambda f: "ventre" if f.h < .2 else "bouche",
           dents_haut=[(.62, .8, .32), (.74, .78, .26)], dents_bas=[(.52, .82, .3), (.68, .8, .34), (.9, .75, .5)], r_dent=.1, n=12)
    with m.art("Tete"):
        # quatre grands crocs recourbés
        for s in (1, -1):
            m.corne("ivoire", [(s * .5, -2.6, 11.75), (s * .58, -2.95, 11.1), (s * .5, -2.82, 10.5), (s * .4, -2.55, 10.2)], .2, n=7)
            m.corne("ivoire", [(s * .85, -1.85, 11.8), (s * .95, -2.05, 11.25), (s * .86, -1.9, 10.85)], .14, n=6)
        with m.miroir():
            m.oeil((.84, -2.12, 12.4), (.55, -1, .22), .46, .24, incl=.42, iris="braise", contour="noir", pupille="noir", reflet="ivoire")
        with m.miroir():
            tube(m, "or", [(.2, -2.62, 12.3), (.75, -2.35, 12.75), (1.35, -1.6, 12.8), (1.45, -.7, 12.85)], [.09, .24, .19, .05], n=6)
            m.bloc("noir", (.2, -3.3, 11.98), (.08, .07, .07), n=5)
            for i, (y, z, x) in enumerate(((-.9, 11.85, 1.25), (-.2, 11.9, 1.2), (.35, 12.05, .9))):
                meche(m, "prune", (x, y, z), (.55, .8, -.1 - .1 * i), 1.0, .3, .12, n=4)
            # cornes en croissant : montent en s'écartant puis reviennent l'une vers l'autre
            ch = [(.75, -.4, 12.85), (1.7, -.35, 13.3), (2.3, -.35, 14.1), (2.3, -.45, 14.95), (1.8, -.6, 15.65), (1.1, -.7, 16.0)]
            tube(m, "or", ch, [.4, .38, .32, .24, .15, .02], n=8, cote=(0, 1, 0))
            for i in (1, 2, 3):
                d = (V(ch[i + 1]) - V(ch[i - 1])).normalized()
                r = [.4, .38, .32, .24][i]
                m.loft([(V(ch[i]) - d * .08, r * 1.18, r * 1.18), (V(ch[i]) + d * .08, r * 1.14, r * 1.14)], "ivoire", n=8, debut="plat", fin="plat", cote=(0, 1, 0))
        m.bloc("or", (0, -1.55, 12.82), (.32, .42, .2), n=7)
        m.bloc("braise", (0, -1.75, 13.0), (.16, .18, .13), n=6)
    with m.art("Machoire"):
        tube(m, "braise", [(0, -.6, 11.15), (0, -1.6, 10.6), (0, -2.45, 10.2), (0, -2.95, 10.2)], [.2, .14, .1, .08], n=5)
        for s in (1, -1):
            tube(m, "braise", [(0, -2.9, 10.2), (s * .2, -3.3, 10.15), (s * .4, -3.55, 10.3)], [.08, .06, .01], n=4)
    # le soleil noir, serré dans un anneau du corps
    c, R = V((0, -1.55, 5.5)), 1.5
    with m.art("S4"):
        m.bloc("noir", c, (R, R, R), n=12)
        # fissures : lignes brisées de braise posées sur la sphère
        def sph(a, e, k=1.02):
            return c + V((math.cos(e) * math.sin(a), -math.cos(e) * math.cos(a), math.sin(e))) * R * k
        for trait in ([(-.1, .1), (.2, .45), (.05, .75), (.3, 1.05)], [(-.1, .1), (-.5, .25), (-.65, .65), (-1.0, .7)], [(-.1, .1), (.35, -.12), (.75, .05), (1.15, -.2)],
                      [(-.1, .1), (-.3, -.3), (-.05, -.6), (-.3, -1.0)], [(.35, -.12), (.45, -.55), (.85, -.7)], [(-.5, .25), (-.85, -.1), (-1.25, -.05)]):
            tube(m, "braise", [sph(a, e) for a, e in trait], [.12, .09, .07, .02][:len(trait)], n=4)
        # couronne de rayons dans le plan de face
        for k in range(12):
            a = k / 12 * math.tau + math.pi / 12
            d = V((math.cos(a), 0, math.sin(a)))
            lg = 1.15 if k % 2 else .75
            m.corne("or" if k % 2 else "braise", [c + d * R * .9, c + d * (R + lg * .5), c + d * (R + lg)], .27, n=4, plat=.5, cote=(0, 1, 0))
    # l'anneau qui tient le soleil : part du bas du corps, passe devant et dessous, remonte de l'autre côté
    prise = spline([((-.9, 1.9, 3.3), .75), ((-2.15, .5, 3.6), .68), ((-1.95, -1.4, 3.75), .62), ((-.6, -2.55, 3.95), .56),
                    ((.9, -2.55, 4.45), .5), ((1.95, -1.55, 5.3), .42), ((1.9, -.4, 6.2), .3), ((1.3, .1, 6.5), .1)], 3)
    troncon(m, prise, "S4", lambda p: V((p.x, p.y + 1.55, -.4)))


THEME = "ombre"
COULEURS_EFFET = ((255, 90, 31), (90, 30, 74))
JEU = {"m1": "morsure", "allure": "glissant", "cone": {"variante": "souffle", "effet": "brulure"}, "charge": {"variante": "plongeon"}}
