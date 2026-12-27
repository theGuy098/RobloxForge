"""Matriarche prismatique (fiche 129) : reine-mante de cristal, quatre faux, prisme au thorax, ailes de quartz, abdomen-géode plein d'œufs."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "matriarche_prismatique", "Hexapode", 11.5, 12200, "boss"
ARTICULATIONS_EN_PLUS = {}
MATIERES = {
    "nuit": {"hex": "#1E1638", "matiere": "pierre"},
    "violet": {"hex": "#4B2E83", "matiere": "cristal"},
    "clair": {"hex": "#9B6DFF", "matiere": "cristal"},
    "cyan": {"hex": "#56E6E0", "matiere": "cristal"},
    "rose": {"hex": "#FF7BD5", "matiere": "cristal"},
    "blanc": {"hex": "#F5F0FF", "matiere": "cristal"},
    "oeil": {"hex": "#FF7BD5", "matiere": "lueur"},
    "oeuf": {"hex": "#56E6E0", "matiere": "lueur"},
    "eclat": {"hex": "#F5F0FF", "matiere": "lueur"},
    "sombre": {"hex": "#100B20", "matiere": "cuir"},
}


def prisme(m, base, d, long, r, bas="clair", haut="blanc", n=6):
    b, d = V(base), V(d).normalized()
    m.loft([(b, r * .8, r * .8), (b + d * long * .65, r, r)], bas, n=n, debut="rien", fin="rien")
    m.loft([(b + d * long * .65, r, r), (b + d * long, 0, 0)], haut, n=n, debut="rien", fin="pointe")


def faux(m, dos, tranchant, ep=.22):
    """Lame courbe de face quasi plane : dos (liste de points) épais violet, fil cyan, pointe blanche."""
    D, T = [V(p) for p in dos], [V(p) for p in tranchant]
    for i in range(len(D) - 1):
        a, b, c, d = D[i], D[i + 1], T[i + 1], T[i]
        am, bm_ = a.lerp(d, .55), b.lerp(c, .55)
        for quad, role, e in (((a, b, bm_, am), "clair", ep), ((am, bm_, c, d), "cyan" if i < len(D) - 2 else "blanc", ep * .6)):
            pts = []
            for p in quad:
                if not pts or (p - pts[-1]).length > .02:
                    pts.append(p)
            if len(pts) > 2 and (pts[0] - pts[-1]).length < .02:
                pts.pop()
            m.plaque(role, pts, e)
    tube(m, "violet", D, [ep * 1.15] * (len(D) - 1) + [.04], n=6, cote=(0, 1, 0))


def modele(m):
    m.pivot("Racine", (0, 0, 0))
    m.pivot("Corps", (0, .4, 5.0))
    m.pivot("Tete", (0, -1.3, 8.9))
    m.pivot("Mandibules", (0, -2.0, 9.2))
    with m.art("Corps"):
        # thorax dressé, à facettes obliques
        L(m, [((0, .7, 4.9), .75, .7), ((0, .1, 5.7), .65, .6), ((0, -.45, 6.6), 1.05, .85), ((0, -.7, 7.7), 1.25, .95), ((0, -.85, 8.4), .65, .55),
              ((0, -1.15, 9.0), .42, .4)], lambda f: "clair" if f.h < -.6 else "violet", n=10, cote=(1, 0, 0))
        for z, y, r in ((5.35, .4, .82), (6.05, -.2, .8)):
            tube(m, "nuit", [(0, y + .08, z - .12), (0, y - .08, z + .12)], r, n=10)
        with m.miroir():
            for p, d, h, r in (((.8, -.6, 8.2), (.6, .1, .8), 1.5, .32), ((1.0, -.35, 7.7), (.9, .35, .45), 1.1, .27), ((.45, -.05, 8.2), (.25, .5, .85), 1.2, .26)):
                prisme(m, p, d, h, r, "violet", "clair")
        for z, y, rx, ry in ((6.3, -.3, .88, .7), (7.0, -.6, 1.12, .85), (7.75, -.72, 1.2, .9), (8.35, -.85, .7, .6)):
            for a in (-2.7, -2.15, -1.0, -.45, .35, 1.1, 2.05, 2.8):
                d = V((math.cos(a) * rx, math.sin(a) * ry, 0))
                meche(m, "clair" if a < 0 else "violet", V((0, y, z)) + d * .95, d.normalized() * .25 + V((0, 0, -1)), .7, .24, .12, leve=.1,
                      cote=(-math.sin(a), math.cos(a), 0), n=5)
        # prisme thoracique : octaèdre tricolore serti
        c = V((0, -1.9, 7.35))
        h, l, p = V((0, 0, .95)), V((.68, 0, 0)), V((0, -.48, 0))
        eq = [c + l, c + p, c - l, c - p]
        for i in range(4):
            a, b = eq[i], eq[(i + 1) % 4]
            face(m, ("rose", "eclat", "oeuf", "oeil")[i], [c + h, a, b], (a + b) * .5 - c + h * .3)
            face(m, ("oeuf", "rose", "eclat", "rose")[i], [c - h, a, b], (a + b) * .5 - c - h * .3)
        anneau = [c + V((math.cos(k / 8 * math.tau) * .82, .28, math.sin(k / 8 * math.tau) * 1.08)) for k in range(9)]
        tube(m, "blanc", anneau, .11, n=5, cote=(0, 1, 0))
        for k in (0, 2, 4, 6):
            d = (anneau[k] - c).normalized()
            prisme(m, anneau[k], (d.x, 0, d.z), .65, .15, "cyan", "blanc", n=5)
    # tête triangulaire
    with m.art("Tete"):
        front = [(0, 10.85), (.75, 11.0), (1.6, 10.55), (1.35, 9.95), (.45, 9.05), (0, 8.85)]
        L(m, [((0, -1.0, 10.15), .85, .65), ((0, -1.6, 10.1), 1.35, .85), ((0, -2.0, 10.05), 1.15, .72), ((0, -2.2, 9.9), .55, .45)], "violet", n=8)
        L(m, [((0, -1.75, 9.75), .75, .5), ((0, -2.2, 9.35), .46, .34), ((0, -2.4, 9.0), .18, .18)], "clair", n=6)
        prisme(m, (0, -2.05, 10.45), (0, -.55, .85), .75, .2, "rose", "blanc", n=4)
        prisme(m, (0, -1.55, 10.75), (0, .1, 1), 1.0, .24, "cyan", "blanc")
        with m.miroir():
            # grands yeux à facettes, inclinés, sous une arcade
            n_ = V((.55, -.83, .05)).normalized()
            u = V((0, 0, 1)).cross(n_).normalized(); w = n_.cross(u)
            c = V((.9, -2.05, 10.22))
            for k, (rx, rz, av, role) in enumerate(((.66, .6, 0, "sombre"), (.56, .5, .13, "oeil"))):
                bord = []
                for i in range(7):
                    a = i / 7 * math.tau + .3
                    q = u * math.cos(a) * rx + w * math.sin(a) * rz
                    q += w * q.dot(u) * .35
                    bord.append(c + n_ * av + q)
                som = c + n_ * (av + .26)
                for i in range(7):
                    face(m, "rose" if k and i in (1, 2) else role, [som, bord[i], bord[(i + 1) % 7]], n_)
            m.bloc("sombre", c + n_ * .38 - u * .08, (.09, .07, .22), n=6)
            m.bloc("eclat", c + n_ * .4 + w * .18 + u * .12, (.09, .05, .09), n=5)
            tube(m, "nuit", [(.2, -2.42, 10.35), (.85, -2.45, 10.75), (1.62, -1.85, 11.0)], [.13, .22, .08], n=6)
            prisme(m, (1.25, -1.45, 10.55), (.75, .35, .55), 1.0, .22, "violet", "clair")
            # antennes
            tube(m, "clair", [(.3, -1.9, 10.8), (.75, -2.2, 11.8), (1.5, -2.0, 12.2), (2.1, -1.5, 12.05)], [.11, .09, .07, .04], n=5)
            prisme(m, (2.05, -1.55, 12.05), (.8, .6, -.2), .4, .12, "rose", "blanc", n=5)
    with m.art("Mandibules"), m.miroir():
        m.corne("blanc", [(.35, -2.2, 9.35), (.72, -2.55, 9.0), (.55, -2.75, 8.55), (.14, -2.7, 8.4)], .18, n=6, plat=.6)
        m.corne("cyan", [(.14, -2.3, 9.1), (.24, -2.55, 8.75), (.08, -2.6, 8.55)], .09, n=5)
    # faux supérieures (pattes avant) et faux inférieures
    m.pivot2("AvCuisse", (1.0, -.8, 8.0))
    m.pivot2("AvTarse", (2.9, -.9, 7.4))
    with m.miroir():
        with m.art("AvCuisseG"):
            m.bloc("nuit", (1.1, -.8, 8.0), (.45, .45, .45), n=8)
            L(m, [((1.05, -.8, 8.0), .3, .3), ((2.0, -.9, 7.55), .45, .45), ((2.9, -.9, 7.4), .3, .3)], "violet", n=7)
            prisme(m, (2.0, -.9, 7.85), (.1, .2, 1), .9, .22)
        with m.art("AvTarseG"):
            m.bloc("clair", (2.9, -.9, 7.4), (.45, .45, .45), n=8)
            L(m, [((2.9, -.9, 7.4), .28, .28), ((3.1, -1.85, 8.7), .44, .44), ((3.2, -2.3, 9.6), .28, .28)], "violet", n=9)
            for k in range(4):
                prisme(m, V((2.9, -.9, 7.4)).lerp(V((3.2, -2.3, 9.6)), .2 + .2 * k), (.8, -.2, -.4), .65, .14, "clair", "cyan", n=5)
            dos = [(3.2, -2.3, 9.6), (4.1, -2.6, 10.5), (5.1, -2.9, 9.9), (5.35, -3.3, 8.2), (4.6, -3.7, 6.0)]
            fil = [(3.15, -2.3, 9.1), (3.8, -2.65, 9.45), (4.25, -2.95, 9.05), (4.35, -3.35, 7.85), (4.6, -3.7, 6.0)]
            faux(m, dos, fil)
            for a, b in zip(fil[1:], fil[2:]):
                for t in (.15, .5, .85):
                    q = V(a).lerp(V(b), t)
                    prisme(m, q, (-.9, -.1, -.45), .5 - .1 * t, .1, "cyan", "blanc", n=5)
            for p, d in (((3.55, -2.1, 10.15), (-.1, 0, 1)), ((4.4, -2.35, 10.25), (.55, 0, .85))):
                prisme(m, p, d, .7, .17, "rose", "blanc", n=5)
    with m.art("Corps"), m.miroir():
        m.bloc("nuit", (.75, -.7, 6.35), (.38, .38, .38), n=8)
        L(m, [((.7, -.7, 6.35), .24, .24), ((1.65, -1.0, 5.8), .33, .33), ((2.25, -1.35, 5.45), .22, .22)], "violet", n=7)
        m.bloc("clair", (2.25, -1.35, 5.45), (.32, .32, .32), n=8)
        L(m, [((2.25, -1.35, 5.45), .2, .2), ((2.3, -2.2, 6.2), .28, .28), ((2.3, -2.65, 6.65), .2, .2)], "violet", n=6)
        faux(m, [(2.3, -2.65, 6.65), (2.55, -3.25, 6.55), (2.6, -3.55, 5.6), (2.25, -3.5, 4.35)],
             [(2.2, -2.45, 6.25), (2.25, -2.85, 5.9), (2.25, -3.1, 5.35), (2.25, -3.5, 4.35)], .17)
        for k in range(6):
            prisme(m, V((2.2, -2.5, 6.25)).lerp(V((2.25, -3.25, 4.9)), k / 5), (-.5, .4, -.7), .38, .08, "cyan", "blanc", n=5)
    # ailes en vitraux de quartz
    with m.art("Corps"), m.miroir():
        racine = V((.6, .25, 8.0))
        bords = [V(p) for p in ((2.0, 1.0, 11.35), (4.3, 1.45, 11.8), (6.4, 1.8, 11.0), (6.9, 1.9, 9.3), (5.6, 1.7, 8.1), (3.8, 1.3, 7.2), (2.2, .9, 6.7))]
        for i, (a, b) in enumerate(zip(bords, bords[1:])):
            ma, mb = racine.lerp(a, .55), racine.lerp(b, .55)
            m.plaque("cyan" if i % 2 else "blanc", [ma, a, b, mb], .09)
            m.plaque("blanc" if i % 2 else ("rose" if i in (2, 4) else "cyan"), [racine, ma, mb], .09)
            tube(m, "clair", [ma, mb], .07, n=4)
        tube(m, "violet", [racine] + bords + [racine], .12, n=5, cote=(0, 1, 0))
        for p in bords:
            tube(m, "clair", [racine, p], [.14, .07], n=4)
        for p in bords[1:4]:
            prisme(m, p, p - racine, .6, .18, "cyan", "blanc", n=5)
        for a, b in zip(bords, bords[1:]):
            for t in (.33, .66):
                q = a.lerp(b, t)
                prisme(m, q, q - racine, .34, .1, "clair", "blanc", n=5)
            tube(m, "clair", [racine.lerp(a, .8), racine.lerp(b, .8)], .05, n=4)
    # abdomen-géode : coque ouverte vers le haut, parois hérissées, sept œufs
    with m.art("Corps"):
        axe = V((0, .1, 1)).normalized()
        c = V((0, 3.6, 5.3))
        u = V((1, 0, 0)); w = axe.cross(u)          # w : vers l'avant
        rev = lambda prof, roles: revolution(m, roles, prof, n=16, axe=axe, centre=c)
        rev([(0, -2.0), (1.15, -1.75), (1.95, -.95), (2.25, .05), (2.0, .75), (1.65, .85), (1.45, .05), (.9, -.45), (0, -.65)],
            ["nuit", "violet", "nuit", "violet", "clair", "violet", "nuit", "sombre"])
        L(m, [((0, .6, 4.95), .5, .5), ((0, 1.7, 4.9), .9, .8)], "violet", n=8)
        L(m, [((0, 5.3, 5.0), .85, .7), ((0, 6.2, 5.3), .55, .45), ((0, 7.0, 5.9), 0, 0)], "violet", n=7, fin="pointe")
        for k in range(16):
            a = k / 16 * math.tau
            d = u * math.cos(a) + w * math.sin(a)
            haut = 1.0 + .45 * (k % 2) + (.6 if math.sin(a) < -.5 else 0)
            prisme(m, c + d * 1.82 + axe * .65, d * .3 + axe, haut, .3, "clair" if k % 2 else "violet", "cyan" if k % 4 == 1 else "clair", n=5)
            prisme(m, c + d * 1.25 + axe * -.1, axe - d * .25, .65, .14, "clair", "blanc", n=4)
        for k in range(10):
            a = (k + .5) / 10 * math.tau
            d = u * math.cos(a) + w * math.sin(a)
            prisme(m, c + d * 1.95 + axe * (-.55 + .35 * (k % 2)), d + axe * .3, .8, .28, "clair" if k % 2 else "violet", "rose" if k % 5 == 0 else "clair", n=5)
        for k in range(20):
            a = (k + .25) / 20 * math.tau
            d = u * math.cos(a) + w * math.sin(a)
            prisme(m, c + d * 2.12 + axe * .1, d * .7 + axe * (.7 if k % 2 else -.1), .75, .2, "violet" if k % 2 else "clair", "cyan" if k % 5 == 2 else "clair", n=5)
        for k in range(12):
            a = k / 12 * math.tau
            d = u * math.cos(a) + w * math.sin(a)
            prisme(m, c + d * 1.55 + axe * .55, axe * .7 - d * .55, .6, .13, "clair", "rose" if k % 4 == 0 else "blanc", n=5)
        for k in range(22):
            a = k / 22 * math.tau
            d = u * math.cos(a) + w * math.sin(a)
            prisme(m, c + d * 1.75 + axe * -1.1, d - axe * (.35 + .4 * (k % 2)), .7, .2, "violet" if k % 2 else "clair", "clair", n=5)
        for k in range(5):
            for dx in (-.35, .35):
                prisme(m, (dx, 5.4 + .32 * k, 5.6 + .1 * k), (dx, .5, 1), .7 - .08 * k, .16, "clair", "cyan", n=5)
        for x, y, z, h in ((0, 0, .5, 1.25), (.75, .5, .3, 1.0), (-.75, .5, .3, 1.0), (.8, -.55, .3, .95), (-.8, -.55, .3, .95), (0, .95, .35, .9), (0, -.95, .35, .9)):
            o = c + V((x, y, z))
            d = V((x * .25, y * .25, 1)).normalized()
            m.loft([(o - d * h * .5, .16, .16), (o - d * h * .2, .4, .4), (o + d * h * .2, .36, .36), (o + d * h * .55, .12, .12)], "oeuf", n=12, debut="rond", fin="rond")
    # quatre pattes en pointe (paires Mi et Ar)
    for nom, hanche, genou, chev, pied in (("Mi", (.8, .5, 5.2), (2.7, -.3, 6.0), (3.05, -.8, 2.8), (3.3, -1.6, 0)),
                                          ("Ar", (1.0, 1.9, 4.7), (3.0, 3.0, 5.7), (3.4, 3.8, 2.6), (3.6, 4.7, 0))):
        h, g, k, p = [V(q) for q in (hanche, genou, chev, pied)]
        m.pivot2(f"{nom}Cuisse", h)
        m.pivot2(f"{nom}Tarse", g)
        with m.miroir():
            with m.art(f"{nom}CuisseG"):
                m.loft([(h, .34, .34), (h.lerp(g, .5), .42, .42), (g, .28, .28)], "violet", n=7)
                m.bloc("nuit", h, (.42, .42, .42), n=8)
            with m.art(f"{nom}TarseG"):
                m.bloc("clair", g, (.43, .43, .43), n=8)
                m.loft([(g, .26, .26), (g.lerp(k, .4), .38, .38), (k, .22, .22)], "nuit", n=7)
                m.bloc("cyan", k, (.3, .3, .3), n=8)
                for j in range(3):
                    prisme(m, g.lerp(k, .25 + .22 * j), (g - h).normalized() + V((0, 0, .5)), .65 - .08 * j, .14, "violet", "clair", n=5)
                m.loft([(k, .22, .22), (k.lerp(p, .35), .28, .28), (p, 0, 0)], "violet", n=6, debut="rien", fin="pointe")
                prisme(m, g, (g - h).normalized() + V((0, 0, .7)), .85, .2, "clair", "cyan", n=5)
                for j in range(3):
                    prisme(m, h.lerp(g, .25 + .22 * j), (0, 0, 1), .5, .13, "clair", "blanc", n=5)


THEME = "cristal"
JEU = {"m1": "lame", "allure": "standard", "cone": {"variante": "rayon", "effet": "etourdit"}, "charge": {"variante": "ruee"}}
