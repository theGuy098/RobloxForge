"""Hibou augure (fiche 73) : grand hibou debout sur ses serres, disques faciaux en coupelles, bec crochu, troisième oeil au front,
aigrettes en ramure, ailes à demi ouvertes en cape (3 rangs de plumes), queue à 5 plumes, glyphe d'arbre sur le dos."""
import math
import os
import sys

from mathutils import Vector as V

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "monstres_v2"))
from anatomie_b import meche  # noqa: E402
from sculpture_b import courbe, hasard  # noqa: E402

ID = "hibou_augure"
MORPHOTYPE = "Volant"
HAUTEUR = 6.5
TRIANGLES = 4600
RANG = "rare"
ARTICULATIONS_EN_PLUS = {"Queue": "Corps", "Machoire": "Tete", "Paupiere": "Tete", "AigretteG": "Tete", "AigretteD": "Tete"}
MATIERES = {
    "ecorce": {"hex": "#5C4632", "matiere": "plume"},
    "bois": {"hex": "#5C4632", "matiere": "ecorce"},
    "fauve": {"hex": "#B08A5A", "matiere": "plume"},
    "creme": {"hex": "#EFE3C6", "matiere": "plume"},
    "lichen": {"hex": "#3E6B48", "matiere": "plume"},
    "feuille": {"hex": "#3E6B48", "matiere": "feuille"},
    "bec": {"hex": "#E9B23C", "matiere": "os"},
    "corne": {"hex": "#3A2C20", "matiere": "os"},
    "sombre": {"hex": "#2E2318", "matiere": "cuir"},
    "ivoire": {"hex": "#EFE3C6", "matiere": "os"},
    "oeil": {"hex": "#E9B23C", "matiere": "lueur"},
    "rune": {"hex": "#6FE7C8", "matiere": "lueur"},
}


def L(m, pts, peintre, **k):
    k.setdefault("n", 7)
    m.loft(pts, peintre, **k)


def face(m, role, pts, vers):
    """Une face posée à la main, tournée vers `vers`."""
    pts = [V(p) for p in pts]
    n = sum(((pts[i] - pts[0]).cross(pts[i + 1] - pts[0]) for i in range(1, len(pts) - 1)), V())
    if n.dot(V(vers)) < 0:
        pts.reverse()
    m._verser([(m._art, role, pts)])


def cercle(c, n, rx, rz, y, phase=0.0):
    return [V((c[0] + math.cos((k + phase) / n * math.tau) * rx, y, c[1] + math.sin((k + phase) / n * math.tau) * rz)) for k in range(n)]


def couronne(m, roles, anneaux, n=12, centre=None):
    """Surface de révolution face à -Y : anneaux [(cx, cz, rx, rz, y)] de l'extérieur-arrière au centre ; `roles` : un par bande."""
    A = [cercle((cx, cz), n, rx, rz, y) for cx, cz, rx, rz, y in anneaux]
    cx, cz = anneaux[-1][0], anneaux[-1][1]
    for i in range(len(A) - 1):
        for k in range(n):
            j = (k + 1) % n
            mil = (A[i][k] + A[i][j] + A[i + 1][j] + A[i + 1][k]) / 4
            radial = V((mil.x - cx, 0, mil.z - cz)).normalized()
            dy = anneaux[i + 1][4] - anneaux[i][4]
            vers = V((0, -1, 0)) + radial * (0.9 if i == 0 else -0.3 * (1 if dy > 0 else -1))
            face(m, roles[i], [A[i][k], A[i][j], A[i + 1][j]], vers)
            face(m, roles[i], [A[i][k], A[i + 1][j], A[i + 1][k]], vers)
    if centre is not None:
        c = V((cx, centre, cz))
        for k in range(n):
            face(m, roles[-1], [A[-1][k], A[-1][(k + 1) % n], c], (0, -1, 0))


def penne(m, role, base, bout, l, ep=0.08, pointe=None, plat=(0, 1, 0), creux=0.0, n=4):
    """Plume épaisse à bout arrondi en pointe ; `pointe` : rôle du dernier tiers ; `plat` : normale de la plume."""
    b, e = V(base), V(bout)
    d = e - b
    cote = d.cross(V(plat)).normalized()
    nrm = cote.cross(d).normalized()
    if nrm.dot(V(plat)) < 0:
        nrm = -nrm
    L_ = d.length
    sec = [(b, l * 0.55, ep * 0.7), (b + d * 0.35 + nrm * creux * L_, l, ep), (b + d * 0.72 + nrm * creux * L_, l * 0.86, ep * 0.8), (e, 0, 0)]
    m.loft(sec, lambda f: pointe if pointe and f.i == 2 else role, n=n, debut="rien", fin="pointe", cote=cote)


def modele(m):
    for n, p in (("Racine", (0, 0, 0)), ("Corps", (0, 0, 2.2)), ("Tete", (0, -0.05, 3.85)), ("Machoire", (0, -0.95, 4.3)),
                 ("Paupiere", (0, -0.98, 5.55)), ("Queue", (0, 0.65, 1.7))):
        m.pivot(n, p)
    m.pivot2("Aile", (0.95, 0.15, 3.45))
    m.pivot2("BoutAile", (2.35, 0.64, 3.8))
    m.pivot2("Serre", (0.6, -0.05, 1.3))
    m.pivot2("Aigrette", (0.75, -0.3, 5.3))

    # ================= corps : poire debout, plastron clair devant, écorce derrière
    with m.art("Corps"):
        L(m, courbe([((0, 0.3, 1.05), .3, .3), ((0, 0.1, 1.5), .82, .72), ((0, 0, 2.3), 1.17, .98), ((0, -0.02, 3.1), 1.1, .9), ((0, -0.05, 3.75), .85, .72), ((0, -0.08, 4.1), .6, .55)], k=1),
          lambda f: "fauve" if f.h > 0.25 else "ecorce", n=10, decale=True)

    def peau(x, z, devant=True):
        s = -1 if devant else 1
        t = m.surface((x, s * 8, z), (0, -s, 0), strict=False)
        return (t[0], t[1]) if t else None

    # plastron en chevrons : cinq rangs de plumes en V, crème et fauve alternés
    rangs = [(3.62, 4, .34), (3.16, 5, .42), (2.68, 6, .42), (2.2, 5, .42), (1.76, 4, .36)]
    poses = []
    for r, (z, n_, lg) in enumerate(rangs):
        for i in range(n_):
            x = (i - (n_ - 1) / 2) * lg * 0.92
            t = peau(x, z + abs(x) * 0.32)
            if t:
                poses.append((r, x, lg, t))
    with m.art("Corps"):
        for r, x, lg, (p, nrm) in poses:
            role = "creme" if r % 2 == 0 else "fauve"
            base = p + nrm * 0.04 + V((0, 0, 0.14))
            d = V((-x * 0.3, nrm.y * 0.12, -1))
            meche(m, role, base, d + nrm * 0.16, 0.6, lg * 0.55, 0.065, leve=0.0, cote=V((1, 0, x * 0.25)).normalized(), n=4)
        # flancs : grosses plumes qui retombent sur les pattes
        for s in (1, -1):
            for y, z, lg, role in ((-.4, 2.15, .85, "fauve"), (.05, 2.0, .95, "ecorce"), (.45, 2.15, .9, "ecorce"), (-.15, 2.75, .8, "ecorce"), (.35, 2.8, .8, "lichen")):
                t = m.surface((s * 8, y, z), (-s, 0, 0), strict=False)
                if t:
                    penne(m, role, t[0] - V((s * .05, 0, -.1)), t[0] + V((s * .16, .06, -lg)), .24, .08, plat=(s, 0, 0), n=3)

    # dos : plumes en tuiles, puis le glyphe de l'arbre posé dessus
    tuiles = []
    for r, z in enumerate((3.55, 3.05, 2.55, 2.05, 1.6)):
        for i in range(5 - (r % 2)):
            x = (i - (4 - (r % 2)) / 2) * 0.46
            t = peau(x, z, False)
            if t:
                tuiles.append((x, t))
    with m.art("Corps"):
        for x, (p, nrm) in tuiles:
            penne(m, "ecorce", p + nrm * 0.02 + V((0, 0, 0.3)), p + nrm * 0.13 + V((x * 0.06, 0, -0.34)), 0.25, 0.06, plat=nrm, n=3)

    def dos(x, z):
        t = peau(x, z, False)
        return (t[0] + V((0, 0.17, 0))) if t else V((x, 1.0, z))
    branches = [
        [(0, 1.55, .15), (0, 2.1, .12), (0, 2.75, .1), (0, 3.3, .08), (0, 3.72, .035)],
        [(0, 2.2, .08), (.34, 2.42, .07), (.68, 2.72, .045), (.8, 3.0, .02)],
        [(0, 2.8, .07), (.28, 3.08, .055), (.52, 3.42, .035), (.54, 3.66, .015)],
        [(.34, 2.42, .045), (.6, 2.36, .03), (.82, 2.4, .012)],
        [(0, 1.8, .07), (.34, 1.62, .04), (.6, 1.66, .012)],
    ]
    feuilles = [(.82, 3.05), (.56, 3.7), (.86, 2.42), (.62, 1.68), (0, 3.78)]
    traces = []
    for k, br in enumerate(branches):
        for s in ((1,) if k == 0 else (1, -1)):
            traces.append([(dos(s * x, z), r) for x, z, r in br])
    pts = [(s * x, dos(s * x, z)) for x, z in feuilles for s in ((1, -1) if x else (1,))]
    with m.art("Corps"):
        for tr in traces:
            m.loft([(p, r * 1.15, r * 0.8) for p, r in tr], "creme", n=4, debut="rond", fin="pointe", phase=0.5)
        for x, p in pts:
            for dx, dz in ((0, 1), (.85, .3), (-.85, .3)):
                meche(m, "feuille", p, (dx, .05, dz), .28, .09, .045, cote=V((dz, 0, -dx)).normalized(), n=3)

    # ================= tête
    with m.art("Tete"):
        L(m, courbe([((0, -0.05, 3.72), .62, .55), ((0, -0.08, 4.2), 1.1, .86), ((0, -0.1, 4.75), 1.18, .92), ((0, -0.08, 5.25), 1.0, .82), ((0, -0.05, 5.62), .5, .42)], k=1),
          lambda f: "ecorce", n=10, decale=True)
        # disques faciaux : deux coupelles cerclées (écorce, puis fauve), fond crème creusé
        for s in (1, -1):
            couronne(m, ["bois", "bois", "fauve", "creme"], [(s * .53, 4.64, .7, .76, -.68), (s * .53, 4.64, .66, .72, -1.13), (s * .52, 4.64, .56, .62, -1.2),
                                                             (s * .52, 4.64, .47, .52, -1.08), (s * .52, 4.65, .34, .36, -1.04)], n=10, centre=-1.02)
        # grands yeux ronds cerclés, sous une paupière lourde et oblique
        for s in (1, -1):
            cx = s * .5
            couronne(m, ["sombre", "sombre"], [(cx, 4.66, .38, .38, -1.0), (cx, 4.66, .37, .37, -1.17), (cx, 4.66, .29, .29, -1.18)], n=10)
            couronne(m, ["oeil", "oeil"], [(cx, 4.66, .29, .29, -1.16), (cx, 4.66, .21, .21, -1.23), (cx, 4.66, .13, .13, -1.26)], n=10, centre=-1.27)
            couronne(m, ["sombre"], [(cx - s * .03, 4.65, .14, .155, -1.3), (cx - s * .03, 4.65, .09, .1, -1.34)], n=8, centre=-1.35)
            couronne(m, ["ivoire"], [(cx + s * .07, 4.75, .055, .055, -1.35), (cx + s * .07, 4.75, .03, .03, -1.375)], n=6, centre=-1.38)
            # sourcil d'écorce en V qui remonte vers l'aigrette
            L(m, [((s * .07, -1.27, 4.91), .09, .08), ((s * .42, -1.33, 5.0), .14, .1), ((s * .85, -1.15, 5.16), .13, .1), ((s * 1.14, -.72, 5.42), .05, .05)], "bois", n=6, debut="rond", fin="rond")
            # collerette de petites plumes autour du visage
            for k in range(8):
                a = math.radians(-72 + k * 19)
                p = V((s * (.55 + math.cos(a) * .6), -.82, 4.66 + math.sin(a) * .7))
                d = V((s * math.cos(a), .35, math.sin(a)))
                penne(m, "fauve" if k % 2 else "ecorce", p - d * .12, p + d * .34, .14, .06, plat=(0, -1, 0), n=3)
        # arête du front, entre les deux disques
        L(m, [((0, -1.12, 4.98), .09, .07), ((0, -1.22, 4.66), .08, .09), ((0, -1.16, 4.5), .11, .1)], "creme", n=6, debut="rond", fin="rond")
        # bec supérieur crochu
        L(m, courbe([((0, -1.05, 4.52), .2, .19), ((0, -1.34, 4.42), .17, .18), ((0, -1.47, 4.2), .11, .13), ((0, -1.4, 3.98), .03, .03)], k=2),
          "bec", n=7, debut="rien", fin="pointe")
    with m.art("Machoire"):
        L(m, [((0, -.98, 4.3), .15, .09), ((0, -1.2, 4.18), .1, .07), ((0, -1.3, 4.12), .02, .02)], "corne", n=6, debut="rien", fin="pointe")

    with m.art("Tete"):
        for x, z, y in ((0, 5.62, -.3), (-.42, 5.48, -.35), (.42, 5.48, -.35), (0, 5.55, .25), (-.5, 5.2, .5), (.5, 5.2, .5), (0, 4.75, .8), (-.55, 4.45, .65), (.55, 4.45, .65)):
            c = V((0, -.08, 4.7))
            t = m.surface(c + (V((x, y, z)) - c) * 4, c - V((x, y, z)), strict=False)
            if t:
                p, nrm = t
                d = V((x * .25, .75, -.7 if y > 0 else .1))
                d = (d - nrm * nrm.dot(d)).normalized()
                penne(m, "bois" if x else "fauve", p - d * .12 + nrm * .02, p + d * .5 + nrm * .06, .19, .05, plat=nrm, n=3)

    # ================= troisième oeil : losange serti d'écorce, pupille fendue, paupière mobile
    def losange(l, h, y, z=5.26):
        return [V((0, y, z + h)), V((l, y, z)), V((0, y, z - h)), V((-l, y, z))]
    with m.art("Tete"):
        anneaux = [losange(.37, .52, -.82), losange(.33, .47, -1.16), losange(.25, .37, -1.21), losange(.19, .3, -1.17)]
        for i, role in enumerate(("bois", "bec", "sombre")):
            for k in range(4):
                j = (k + 1) % 4
                a, b, c, d = anneaux[i][k], anneaux[i][j], anneaux[i + 1][j], anneaux[i + 1][k]
                vers = V((0, -1, 0)) + (a + b) * .5 - V((0, a.y, 5.26)) if i == 0 else V((0, -1, 0))
                face(m, role, [a, b, c, d], vers)
        A, c = losange(.19, .3, -1.18), V((0, -1.29, 5.26))
        for k in range(4):
            face(m, "rune", [A[k], A[(k + 1) % 4], c], (0, -1, 0))
        face(m, "sombre", [V((0, -1.3, 5.42)), V((.035, -1.31, 5.26)), V((0, -1.3, 5.1)), V((-.035, -1.31, 5.26))], (0, -1, 0))
    with m.art("Paupiere"):
        L(m, [((-.3, -.98, 5.6), .02, .03), ((0, -1.14, 5.72), .1, .09), ((.3, -.98, 5.6), .02, .03)], "bois", n=6, debut="pointe", fin="pointe", cote=(0, 0, 1))

    # ================= aigrettes en ramure
    for c, s in (("G", 1), ("D", -1)):
        with m.art("Aigrette" + c):
            def p(x, y, z, s=s):
                return V((s * x, y, z))
            tronc = [(p(.72, -.3, 5.22), .17, .15), (p(1.0, -.28, 5.6), .12, .11), (p(1.04, -.22, 6.02), .09, .08), (p(1.28, -.18, 6.55), .0, .0)]
            L(m, tronc, "bois", n=6, debut="rien", fin="pointe")
            for a, b, r in ((p(1.0, -.28, 5.62), p(1.52, -.25, 6.0), .09), (p(1.03, -.23, 5.96), p(.72, -.18, 6.4), .075), (p(1.3, -.26, 5.82), p(1.72, -.2, 5.78), .05)):
                L(m, [(a, r, r), (a.lerp(b, .6) + V((0, 0, .06)), r * .65, r * .65), (b, 0, 0)], "bois", n=4, debut="rien", fin="pointe")
            for base, d in ((p(1.48, -.25, 5.97), (s * .7, 0, .7)), (p(.76, -.18, 6.34), (-s * .5, 0, .9)), (p(1.22, -.19, 6.4), (s * .8, 0, .3)),
                            (p(1.66, -.2, 5.78), (s, 0, -.2)), (p(1.05, -.22, 6.0), (s * .9, -.2, .2))):
                for dx in (-.55, .55):
                    d_ = V(d).normalized()
                    lat = d_.cross(V((0, 1, 0))).normalized()
                    meche(m, "feuille", base, d_ + lat * dx, .36, .11, .045, cote=lat, n=3)
            # touffe de plumes au pied de la ramure
            for bout, role in (((1.28, -.35, 5.9), "ecorce"), ((1.4, -.35, 5.6), "fauve"), ((.95, -.4, 5.85), "ecorce")):
                penne(m, role, p(.75, -.42, 5.25), p(*bout), .17, .07, plat=(0, -1, 0))

    # ================= ailes en cape : bras, puis trois rangs de plumes (couvertures, moyennes, rémiges)
    # l'aile décrit un arc vu de dessus : elle part en arrière à l'épaule et revient envelopper vers l'avant au bout
    def arc(x):
        table = ((0.0, .1), (.9, .12), (1.6, .44), (2.4, .66), (2.9, .52), (3.4, .16), (3.8, -.28), (4.4, -.8))
        for (x0, y0), (x1, y1) in zip(table, table[1:]):
            if x <= x1:
                return y0 + (y1 - y0) * (x - x0) / (x1 - x0)
        return table[-1][1]

    def rang(art, role, pointe, liste, dy, l, ep=.085, n=4):
        with m.art(art):
            for bx, bz, ex, ez in liste:
                penne(m, role, (bx, arc(bx) + dy, bz), (ex, arc(ex) + dy, ez), l, ep, pointe=pointe, plat=(-.25 if bx < 2.4 else .25, -1, 0), creux=.02, n=n)
    with m.miroir():
        with m.art("AileG"):
            L(m, [((.8, .12, 3.4), .34, .36), ((1.45, .38, 3.86), .27, .28), ((2.0, .56, 3.93), .23, .23), ((2.45, .66, 3.84), .2, .2)], "bois", n=7, debut="rond", fin="rond", cote=(0, 1, 0))
        with m.art("BoutAileG"):
            L(m, [((2.32, .65, 3.86), .2, .2), ((2.85, .53, 3.72), .15, .16), ((3.4, .16, 3.36), .06, .06)], "bois", n=6, debut="rond", fin="rond", cote=(0, 1, 0))
        # rémiges : longues, pointe lichen
        rang("AileG", "ecorce", "lichen", [(1.05, 3.45, 1.12, 1.55), (1.42, 3.62, 1.55, 1.32), (1.78, 3.72, 2.02, 1.26), (2.12, 3.76, 2.5, 1.32)], .06, .3)
        rang("BoutAileG", "ecorce", "lichen", [(2.42, 3.78, 2.94, 1.48), (2.66, 3.7, 3.32, 1.72), (2.9, 3.62, 3.64, 2.1), (3.08, 3.54, 3.86, 2.6), (3.18, 3.48, 3.96, 3.14)], .06, .27)
        # moyennes : fauves
        rang("AileG", "fauve", None, [(1.0, 3.5, 1.1, 2.38), (1.35, 3.7, 1.5, 2.3), (1.72, 3.82, 1.95, 2.3), (2.1, 3.85, 2.42, 2.37)], -.13, .29)
        rang("BoutAileG", "fauve", None, [(2.45, 3.84, 2.86, 2.46), (2.75, 3.72, 3.26, 2.66), (3.02, 3.6, 3.6, 2.95)], -.12, .27)
        # couvertures : courtes, sombres, liseré lichen
        rang("AileG", "bois", "lichen", [(.95, 3.62, 1.05, 2.96), (1.3, 3.9, 1.46, 3.1), (1.7, 4.02, 1.92, 3.14), (2.12, 4.02, 2.4, 3.18)], -.25, .27, .09, n=3)
        rang("BoutAileG", "bois", "lichen", [(2.45, 3.98, 2.83, 3.2), (2.8, 3.82, 3.22, 3.2)], -.22, .25, .09, n=3)

    # ================= pattes : culotte de plumes, tarse écailleux, trois doigts courbes
    with m.miroir():
        with m.art("SerreG"):
            L(m, [((.55, .02, 1.6), .3, .32), ((.66, -.08, 1.12), .36, .36), ((.68, -.18, .7), .2, .2)], "fauve", n=7, debut="rond", fin="rond")
            for k in range(7):
                a = k / 7 * math.tau + .3
                base = V((.66 + math.cos(a) * .27, -.08 + math.sin(a) * .27, 1.18))
                penne(m, "creme" if k % 2 else "fauve", base, base + V((math.cos(a) * .16, math.sin(a) * .16, -.6)), .15, .06, plat=(math.cos(a), math.sin(a), 0), n=3)
            L(m, [((.68, -.16, .85), .19, .19), ((.69, -.24, .45), .16, .16), ((.7, -.3, .24), .2, .18)], "bec", n=6, debut="rien", fin="rond")
            for dx, dy in ((-.62, -.78), (0, -1), (.62, -.78)):
                d = V((dx, dy, 0)).normalized()
                a = V((.7, -.3, .3))
                L(m, [(a, .15, .14), (a + d * .36 + V((0, 0, .02)), .13, .13), (a + d * .62 - V((0, 0, .13)), .1, .1)], "bec", n=5, debut="rien", fin="rond")
                c = a + d * .66 - V((0, 0, .12))
                L(m, [(c - d * .06, .09, .09), (c + d * .2 + V((0, 0, .01)), .07, .07), (c + d * .32 - V((0, 0, .18)), 0, 0)], "corne", n=5, debut="rond", fin="pointe")

    # ================= queue : éventail de cinq plumes
    with m.art("Queue"):
        for i in range(5):
            t = i - 2
            penne(m, "ecorce" if i % 2 == 0 else "bois", (t * .17, .55 + .02 * abs(t), 1.85), (t * .52, 1.72 - .05 * abs(t), .28 + .08 * abs(t)), .31, .14,
                  pointe="lichen", plat=(0, .7, .7))
    m.fermer()


ANIMATIONS = {}
EFFETS = {}
THEME = "nature"
JEU = {"m1": "bec", "allure": "standard", "cone": {"variante": "cri", "effet": "etourdit"}, "charge": {"variante": "plongeon"}}
