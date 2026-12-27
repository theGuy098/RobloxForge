"""Momie archiviste (fiche 95) : prêtre embaumé voûté, demi-masque d'or brisé, un seul œil vert, hotte de rouleaux, grimoire, bandelettes libres."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "momie_archiviste", "Bipede", 5.5, 5700, "rare"
ARTICULATIONS_EN_PLUS = {}
MATIERES = {
    "lin": {"hex": "#D8CBA3", "matiere": "tissu"},
    "vieux": {"hex": "#A8946A", "matiere": "tissu"},
    "clair": {"hex": "#EFE5C2", "matiere": "tissu"},
    "fonce": {"hex": "#76603E", "matiere": "tissu"},
    "sarcelle": {"hex": "#3A6E78", "matiere": "tissu"},
    "or": {"hex": "#C9972F", "matiere": "metal"},
    "sombre": {"hex": "#2C2430", "matiere": "cuir"},
    "oeil": {"hex": "#69F0C4", "matiere": "lueur"},
    "reflet": {"hex": "#FFFFFF", "matiere": "lueur"},
}


def bandes(m, pts, r, k, ry=None, pente=.1, l=.085, premier=0):
    """Tours de bandelettes plates en relief, en biais, claires et foncées ; r = rayons (bas, haut) en X, ry en Y."""
    a, b = V(pts[0]), V(pts[1])
    d = (b - a).normalized()
    u = V((1, 0, 0)) - d * d.x
    u.normalize(); w = d.cross(u)
    ry = ry or r
    for i in range(k):
        t = (i + .5) / k
        c = a.lerp(b, t)
        rx, rz = r[0] + (r[1] - r[0]) * t, ry[0] + (ry[1] - ry[0]) * t
        tour = [c + u * math.cos(j / 7 * math.tau) * rx + w * math.sin(j / 7 * math.tau) * rz
                + d * math.sin(j / 7 * math.tau + i * 2.4) * pente for j in range(8)]
        m.loft([(q, l, .05) for q in tour], "fonce" if (i + premier) % 2 == 0 else "clair", n=4, phase=.5, cote=d, debut="rien", fin="rien")


def pendant(m, haut, axe, long):
    """Bandelette plate et courte, large, collée sous l'avant-bras, au bout effiloché."""
    h, x = V(haut), V(axe).normalized()
    bas = h + V((0, 0, -long))
    m.loft([(h, .17, .04), (bas, .15, .04)], "lin", n=4, phase=.5, cote=x)
    for dx, dz, role in ((-.1, .14, "vieux"), (0, .24, "lin"), (.1, .1, "fonce")):
        q = bas + x * dx
        m.loft([(q, .055, .03), (q + V((0, 0, -dz)), 0, 0)], role, n=4, phase=.5, cote=x, debut="rien", fin="pointe")


def ruban(m, pts, l=.14, role="lin"):
    l *= 1.3
    pts = [V(p) for p in pts]
    for i, (a, b) in enumerate(zip(pts, pts[1:])):
        la = l * (1 - .1 * i)
        m.loft([(a, la, .035), (b, la * .9, .035)], role if i % 2 == 0 else "vieux", n=4, phase=.5, cote=(1, 0, 0))
    a, b = pts[-1], pts[-1] + (pts[-1] - pts[-2]) * .35
    m.loft([(a, l * .5, .03), (b, 0, 0)], "vieux", n=4, phase=.5, debut="rien", fin="pointe", cote=(1, 0, 0))


def rouleau(m, base, d, long, r, role="lin"):
    b, d = V(base), V(d).normalized()
    tube(m, role, [b, b + d * long], r, n=6)
    tube(m, "sarcelle", [b + d * long * .55, b + d * long * .68], r * 1.15, n=6)


def voute(m):
    """Dos voûté : le haut du corps penche en avant, la tête plus bas."""
    def pli(q, art):
        q.y -= .42 * max(0.0, q.z - 2.45)
        if art in ("Tete", "Cou"):
            q.y -= .12
            q.z -= .28
    for (art, _), bm in m.groupes.items():
        if art not in ("Racine", "Bassin"):
            for v in bm.verts:
                pli(v.co, art)
    for (art, _, pts), _ in m.__dict__.get("_ouverts", []):        # bouts à boucher par fermer() : même pli
        if art not in ("Racine", "Bassin"):
            for i, p in enumerate(pts):
                q = V(p).copy()
                pli(q, art)
                pts[i] = q
    for nom in list(m.pivots):
        if nom.startswith(("Cou", "Tete", "Epaule", "Coude", "Main", "Poitrine")):
            q = V(m.pivots[nom]).copy()
            pli(q, "Tete" if nom in ("Tete", "Cou") else nom)
            m.pivots[nom] = q


def modele(m):
    for nom, p in (("Racine", (0, 0, 0)), ("Bassin", (0, .15, 2.0)), ("Poitrine", (0, .15, 2.55)), ("Cou", (0, -.15, 3.85)), ("Tete", (0, -.35, 4.1))):
        m.pivot(nom, p)
    corps = lambda f: "vieux" if f.h < -.5 else "lin"
    with m.art("Bassin"):
        L(m, [((0, .15, 1.75), .55, .42), ((0, .15, 2.2), .62, .46), ((0, .12, 2.65), .54, .4)], "vieux", n=8, cote=(1, 0, 0))
        tube(m, "sarcelle", [(0, .15, 2.18), (0, .14, 2.45)], .66, n=12)
        tube(m, "or", [(0, .14, 2.43), (0, .14, 2.52)], .67, n=12)
        # pan de tissu devant
        m.loft([((0, -.52, 2.35), .3, .06), ((0, -.62, 1.6), .36, .05), ((0, -.6, .95), .26, .04)], "sarcelle", n=4, phase=.5, cote=(1, 0, 0))
        m.loft([((0, -.62, 1.05), .28, .07), ((0, -.6, .9), .2, .06)], "or", n=4, phase=.5, cote=(1, 0, 0))
    with m.art("Poitrine"):
        L(m, [((0, .15, 2.5), .55, .42), ((0, .15, 3.15), .8, .58), ((0, .05, 3.65), .86, .58), ((0, -.1, 4.0), .45, .38)], corps, n=8, cote=(1, 0, 0))
        L(m, [((0, .35, 3.0), .55, .4), ((0, .55, 3.8), .76, .58), ((0, .2, 4.3), .4, .3)], "lin", n=8, cote=(1, 0, 0))
        bandes(m, [(0, .15, 2.55), (0, .12, 3.75)], (.6, .9), 4, ry=(.47, .63), pente=.2, l=.1)
        # large pectoral d'or
        for k in range(7):
            a = math.pi + k / 6 * math.pi
            p = V((math.cos(a) * .72, -.55 - math.sin(a) * -.18, 3.82 + math.sin(a) * .55))
            m.bloc("sarcelle" if k % 2 else "or", p, (.15, .09, .17), n=5)
        tube(m, "or", [(-.66, -.42, 3.9), (-.35, -.68, 3.55), (0, -.74, 3.45), (.35, -.68, 3.55), (.66, -.42, 3.9)], .1, n=6, cote=(0, 1, 0))
        m.bloc("or", (0, -.76, 3.25), (.2, .1, .24), n=8)
        m.bloc("oeil", (0, -.85, 3.25), (.09, .05, .12), n=6)
        # hotte de parchemins : panier rond et huit rouleaux
        revolution(m, ["sombre", "sarcelle", "or", "sarcelle", "sarcelle", "or", "sombre", "sombre"],
                   [(0, 0), (.55, .05), (.7, .5), (.72, .62), (.84, 1.3), (.95, 1.5), (.82, 1.55), (.66, 1.42), (0, 1.36)], n=10, centre=(0, 1.05, 2.55))
        for i, (x, y, dx, dy, h) in enumerate(((0, 1.05, 0, .1, 1.55), (.42, 1.0, .22, .05, 1.35), (-.42, 1.0, -.22, .05, 1.4), (.2, 1.4, .1, .28, 1.3),
                                               (-.22, 1.42, -.12, .3, 1.2), (.55, 1.3, .38, .2, 1.05), (-.55, 1.3, -.4, .18, 1.1), (0, .72, 0, -.02, 1.3))):
            rouleau(m, (x * .8, y, 3.6), (dx, dy, 1), h, .17, "lin" if i % 3 else "vieux")
        with m.miroir():
            tube(m, "sombre", [(.55, .6, 3.9), (.55, -.3, 4.0), (.45, -.55, 3.4), (.5, -.3, 2.7), (.5, .6, 2.75)], .07, n=5, cote=(1, 0, 0))
        ruban(m, [(.45, 1.6, 3.5), (.75, 1.9, 2.8), (.62, 1.75, 2.15)])
        ruban(m, [(-.5, 1.55, 3.3), (-.72, 1.85, 2.55), (-.65, 1.65, 2.0)])
    # tête : grosse, penchée en avant
    with m.art("Cou"):
        L(m, [((0, -.05, 3.8), .34, .32), ((0, -.35, 4.2), .34, .32)], "vieux", n=8, cote=(1, 0, 0))
    with m.art("Tete"):
        L(m, [((0, -.42, 3.95), .42, .42), ((0, -.45, 4.35), .72, .68), ((0, -.42, 4.85), .74, .7), ((0, -.38, 5.25), .45, .45)],
          "lin", n=8, cote=(1, 0, 0))
        bandes(m, [(0, -.45, 4.0), (0, -.43, 4.5)], (.6, .77), 2, ry=(.57, .73), pente=.1, l=.09)
        bandes(m, [(0, -.42, 4.78), (0, -.4, 5.18)], (.82, .52), 2, ry=(.78, .5), pente=.03, l=.08, premier=1)
        # côté droit du monstre (-X) : orbite bandée ; côté gauche (+X) : œil vert dans son trou sombre
        m.bloc("sombre", (.33, -1.1, 4.72), (.27, .12, .24), n=10)
        m.bloc("oeil", (.33, -1.2, 4.72), (.19, .09, .17), n=10)
        m.bloc("sombre", (.32, -1.28, 4.72), (.06, .03, .12), n=6)
        m.bloc("reflet", (.39, -1.29, 4.79), (.045, .02, .045), n=5)
        tube(m, "lin", [(.04, -1.17, 5.02), (.36, -1.22, 4.96), (.68, -.98, 4.86)], .09, n=5, cote=(0, 1, 0))
        tube(m, "vieux", [(.05, -1.15, 4.4), (.38, -1.16, 4.48), (.68, -.93, 4.52)], .09, n=5, cote=(0, 1, 0))
        tube(m, "sombre", [(.05, -1.13, 4.22), (.3, -1.13, 4.19), (.45, -1.04, 4.24)], .04, n=4, cote=(0, 1, 0))
        # demi-masque d'or au bord brisé
        contour = [(-.02, 5.34), (-.4, 5.28), (-.68, 5.0), (-.76, 4.6), (-.62, 4.22), (-.3, 4.02), (-.1, 4.2), (-.2, 4.42),
                   (.02, 4.56), (-.12, 4.82), (.08, 5.02)]
        contour = [(.06 + (x - .06) * 1.16, 4.7 + (z - 4.7) * 1.14) for x, z in contour]
        bord = [V((x, -1.19 + .3 * x * x, z)) for x, z in contour]
        m.plaque("or", bord, .18)
        tube(m, "sombre", [q + V((0, -.08, 0)) for q in bord + bord[:1]], .032, n=3, cote=(0, 1, 0))
        m.bloc("sombre", (-.37, -1.19, 4.72), (.2, .08, .14), n=8)
        tube(m, "sombre", [(-.62, -1.11, 4.9), (-.37, -1.27, 4.87), (-.13, -1.25, 4.74)], .055, n=5, cote=(0, 1, 0))
        tube(m, "sombre", [(-.58, -1.13, 4.63), (-.37, -1.25, 4.6), (-.17, -1.24, 4.66)], .045, n=5, cote=(0, 1, 0))
        tube(m, "sarcelle", [(-.66, -1.0, 5.05), (-.38, -1.2, 5.12), (-.06, -1.25, 5.1)], .065, n=5, cote=(0, 1, 0))
        tube(m, "sombre", [(-.4, -1.19, 4.27), (-.2, -1.22, 4.3)], .035, n=4)
        # coiffe : bandeau d'or, pans rayés, uraeus
        tube(m, "or", [(math.cos(k / 10 * math.tau) * .7, -.41 + math.sin(k / 10 * math.tau) * .68, 5.1) for k in range(11)], .075, n=3, cote=(0, 0, 1))
        m.corne("or", [(-.12, -1.1, 5.15), (-.14, -1.3, 5.4), (-.13, -1.2, 5.65)], .12, n=6)
        with m.miroir():
            for k, z in enumerate((4.82, 4.45, 4.08)):
                m.bloc("sarcelle" if k % 2 == 0 else "or", (.76 + .05 * k, -.25, z), (.11, .34 - .02 * k, .15), n=6)
        ruban(m, [(-.45, .12, 4.9), (-.75, .35, 4.35), (-.95, .3, 3.75)], .12)
    # bras : mains ouvertes en avant
    bras(m, "G", (.85, .05, 3.6), (1.2, -.15, 2.9), (1.0, -.95, 2.7), (.3, .22, .19), ("lin", "lin"))
    bras(m, "D", (-.85, .05, 3.6), (-1.25, -.1, 2.8), (-1.2, -.8, 2.35), (.3, .22, .19), ("lin", "lin"))
    for c, e, k, p in (("G", (.85, .05, 3.6), (1.2, -.15, 2.9), (1.0, -.95, 2.7)), ("D", (-.85, .05, 3.6), (-1.25, -.1, 2.8), (-1.2, -.8, 2.35))):
        with m.art("Epaule" + c):
            bandes(m, [e, k], (.31, .25), 1)
            m.bloc("sarcelle", e, (.36, .36, .3), n=6)
        with m.art("Coude" + c):
            bandes(m, [k, V(k).lerp(V(p), .7)], (.25, .23), 2, pente=.05)
            tube(m, "or", [V(k).lerp(V(p), .72), V(k).lerp(V(p), .92)], .25, n=6)
    for c, sg, k, p in (("G", 1, (1.2, -.15, 2.9), (1.0, -.95, 2.7)), ("D", -1, (-1.25, -.1, 2.8), (-1.2, -.8, 2.35))):
        with m.art("Coude" + c):
            axe = V(p) - V(k)
            for t, long in ((.22, .55), (.66, .42)):
                pendant(m, V(k).lerp(V(p), t) + V((sg * .17, 0, -.1)), axe, long)
    with m.art("MainD"):
        main_ouverte(m, "lin", (-1.2, -.8, 2.35), (0, -1, -.3), (-.4, 0, 1), .27, ongles="sombre", doigts=3)
    with m.art("MainG"):
        main_ouverte(m, "lin", (1.0, -.95, 2.7), (-.35, -1, .05), (0, 0, -1), .27, plie=.15, doigts=3)
        # grimoire-tablette posé sur la paume, glyphes lumineux
        c = V((.92, -1.38, 3.22))
        boite(m, "sarcelle", c, (.95, .22, 1.25))
        boite(m, "sombre", c + V((0, -.11, 0)), (.75, .05, 1.02))
        for dx in (-.45, .45):
            for dz in (-.6, .6):
                m.plaque("or", [c + V((dx + a, -.14, dz + b)) for a, b in ((-.13, 0), (0, -.13), (.13, 0), (0, .13))], .06)
        g = c + V((0, -.16, 0))
        for i, z in enumerate((.32, .1, -.12, -.34)):
            for j, x in enumerate((-.2, .03, .23)):
                w, h = (.08, .025) if (i + j) % 2 else (.03, .065)
                m.plaque("oeil", [g + V((x + a * w, 0, z + b * h)) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))], .05)
    voute(m)
    # jambes serrées
    for c, s in (("G", 1), ("D", -1)):
        h, g, p = (.36 * s, .15, 2.0), (.42 * s, -.05, 1.12), (.44 * s, .1, .32)
        jambe(m, c, h, g, p, (.34, .26, .2), ("vieux", "lin", "lin"), (.3, .85, .38))
        with m.art("Hanche" + c):
            bandes(m, [h, g], (.36, .29), 2, pente=.08)
        with m.art("Genou" + c):
            bandes(m, [g, p], (.3, .24), 2, pente=.08, premier=1)
        with m.art("Pied" + c):
            tube(m, "or", [(.44 * s, .1, .34), (.44 * s, .1, .46)], .27, n=6)


THEME = "sable"
COULEURS_EFFET = ((105, 240, 196), (216, 203, 163))
JEU = {"m1": "tentacule", "allure": "boiteux", "cone": {"variante": "attrape", "effet": "attire"}, "charge": {"variante": "ruee"}}
