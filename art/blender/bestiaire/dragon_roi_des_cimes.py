"""Orageon, roi des cimes (fiche 84, boss) : immense dragon bipède, cornes-paratonnerres reliées d'arcs, ailes en volutes d'orage,
tambours dorsaux, queue-marteau de cristal."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "dragon_roi_des_cimes", "BipedeBestial", 15, 13000, "boss"
ARTICULATIONS_EN_PLUS = {"AileG": "Poitrine", "AileD": "Poitrine", "Queue1": "Bassin", "Queue2": "Queue1"}
MATIERES = {
    "nuit": {"hex": "#2C2F5B", "matiere": "ecaille"},
    "indigo": {"hex": "#4B4F8F", "matiere": "ecaille"},
    "lavande": {"hex": "#8A8FD1", "matiere": "ecaille"},
    "nuee": {"hex": "#4B4F8F", "matiere": "peau"},
    "nuee_claire": {"hex": "#8A8FD1", "matiere": "peau"},
    "blanc": {"hex": "#E9E6FF", "matiere": "os"},
    "or": {"hex": "#FFD84D", "matiere": "metal"},
    "cristal": {"hex": "#66E8FF", "matiere": "cristal"},
    "eclair": {"hex": "#66E8FF", "matiere": "lueur"},
    "gueule": {"hex": "#241C3C", "matiere": "peau"},
    "reflet": {"hex": "#FFFFFF", "matiere": "lueur"},
}
Z = V((0, 0, 1))


def cristal(m, role, base, direction, L, r, n=5):
    b, d = V(base), V(direction).normalized()
    m.loft([(b - d * L * .12, r * .8, r * .8), (b + d * L * .4, r, r), (b + d * L, 0, 0)], role, n=n, debut="rien", fin="pointe", cote=d.orthogonal().normalized())


def zigzag(m, a, b, r, amp, n=5, dec=0):
    a, b = V(a), V(b)
    d = (b - a).normalized()
    u = d.orthogonal().normalized()
    v = d.cross(u)
    pts = [a] + [a.lerp(b, i / n) + (u if (i + dec) % 4 < 2 else v) * amp * (1 if i % 2 else -1) for i in range(1, n)] + [b]
    tube(m, "eclair", pts, r, n=4)


def chevron(m, role, z, y, w, h, ep, bord="or"):
    m.plaque(role, [(-w, y + .45, z + h), (0, y, z + h * .35), (w, y + .45, z + h), (w * .85, y + .35, z), (0, y - .08, z - h * .8), (-w * .85, y + .35, z)], ep)
    if bord:
        tube(m, bord, [(-w * .85, y + .3, z - .02), (0, y - .15, z - h * .82), (w * .85, y + .3, z - .02)], .1, n=4)


def torse(m):
    with m.art("Bassin"):
        L(m, [((0, .35, 4.4), 1.4, 1.2), ((0, .25, 5.3), 1.95, 1.45), ((0, .15, 6.3), 1.6, 1.25)], "indigo", n=14)
        for i, (z, y, w) in enumerate(((5.9, -1.45, 1.05), (5.15, -1.5, .9), (4.45, -1.2, .65))):
            chevron(m, "lavande", z, y, w, .45, .22, "or" if i == 0 else None)
        chevron(m, "nuit", 4.0, -1.25, .55, .5, .2)
    with m.art("Poitrine"):
        L(m, courbe([((0, .15, 6.0), 1.55, 1.2), ((0, 0, 7.3), 2.15, 1.6), ((0, -.1, 8.6), 2.55, 1.75), ((0, .1, 9.6), 2.0, 1.45), ((0, .1, 10.1), 1.0, .9)], 2), "indigo", n=16, cote=(1, 0, 0))
        for z, y, w, h in ((8.9, -2.02, 1.95, .6), (7.95, -2.05, 1.85, .5), (7.15, -1.82, 1.6, .5), (6.45, -1.62, 1.35, .45)):
            chevron(m, "lavande", z, y, w, h, .28)
        # cœur d'orage : orbe électrique sertie d'or, éclairs rayonnants
        c = V((0, -2.2, 8.6))
        revolution(m, "or", [(0, -.1), (1.0, 0), (.95, .3), (.7, .32), (.66, .12), (0, .12)], n=14, axe=(0, -1, 0), centre=c)
        m.bloc("eclair", c + V((0, -.25, 0)), (.62, .4, .62), n=10)
        tube(m, "reflet", [c + V(p) for p in ((.2, -.68, .45), (-.12, -.7, .05), (.12, -.7, -.02), (-.2, -.68, -.45))], .075, n=4)
        for k in range(6):
            a = (k + .5) / 6 * math.tau
            o = V((math.sin(a), 0, math.cos(a)))
            cristal(m, "or", c + o * .9 + V((0, -.15, 0)), o + V((0, -.15, 0)), .55, .17, n=4)
        with m.miroir():
            zigzag(m, c + V((.85, -.1, .2)), (2.1, -1.35, 9.2), .08, .18)
            zigzag(m, c + V((.7, -.1, -.5)), (1.75, -1.55, 7.4), .07, .16)
            for i, (y, z) in enumerate(((-.8, 9.3), (.1, 9.0), (-.7, 8.3), (.2, 8.0), (-.55, 7.3), (.35, 6.9))):
                meche(m, "lavande" if i % 2 else "nuit", (2.25 - abs(z - 8.6) * .28, y - .4, z), (.3, 1, -.25), 1.2, .45, .16, n=5)
    with m.art("Cou"):
        cou = courbe([((0, .05, 9.7), 1.15, 1.1), ((0, -.55, 10.5), .92, .9), ((0, -1.05, 11.1), .85, .82)], 2)
        L(m, cou, "indigo", n=12)
        for i, (y, z, w) in enumerate(((-1.3, 9.95, .95), (-1.65, 10.45, .78), (-1.82, 10.9, .65))):
            chevron(m, "lavande", z, y, w, .28, .16, None)
        for p, w, _ in [(c[0], c[1], 0) for c in cou[1:]]:
            cristal(m, "blanc", p + V((0, w * .75, w * .35)), (0, .8, .6), .8, .22)
        with m.miroir():
            for k in range(3):
                meche(m, "nuit", (.8, -.2 - k * .35, 10.0 + k * .4), (.55, 1, .05), 1.25, .33, .12, n=4)


def tete(m):
    gueule(m, [((0, -.55, 11.45), .85, .75), ((0, -1.4, 11.7), 1.22, .9), ((0, -2.3, 11.45), .95, .62), ((0, -3.2, 11.25), .78, .46), ((0, -3.85, 11.22), .6, .38)],
           [((0, -1.0, 10.72), .92, .4), ((0, -2.0, 10.55), .88, .36), ((0, -2.95, 10.55), .72, .3), ((0, -3.6, 10.62), .5, .24)], (0, -1.15, 10.9), .3,
           lambda f: "nuit" if f.h > .55 else "indigo", lambda f: "lavande",
           dents_haut=[(.55, .88, .35), (.68, .88, .28), (.8, .88, .3), (.94, .82, .6)], dents_bas=[(.52, .9, .28), (.68, .9, .24), (.9, .85, .55)], r_dent=.14,
           role_dent="blanc", langue="gueule")
    with m.art("Tete"):
        tube(m, "lavande", [(0, -2.0, 12.45), (0, -2.8, 11.82), (0, -3.6, 11.65), (0, -4.0, 11.5)], [.32, .3, .24, .12], n=6)
        cristal(m, "or", (0, -3.75, 11.65), (0, -.45, 1), .7, .2)
        with m.miroir():
            m.bloc("nuit", (.33, -3.88, 11.45), (.17, .2, .13), n=6)
            # yeux électriques sous une arcade lourde
            m.plaque("gueule", [(.45, -2.72, 11.7), (1.0, -2.25, 11.62), (1.24, -1.6, 12.02), (1.05, -1.75, 12.3), (.62, -2.4, 12.05)], .22)
            m.plaque("eclair", [(.6, -2.68, 11.79), (1.08, -2.25, 11.76), (1.27, -1.75, 12.04), (.86, -2.28, 12.04)], .2)
            m.plaque("reflet", [(.95, -2.44, 11.84), (1.04, -2.35, 11.9), (.99, -2.39, 12.02), (.91, -2.47, 11.95)], .12)
            tube(m, "nuit", [(.22, -2.85, 11.98), (.75, -2.45, 12.22), (1.28, -1.7, 12.45), (1.45, -1.1, 12.55)], [.18, .3, .25, .08], n=6)
            tube(m, "blanc", [(.5, -2.55, 12.3), (1.05, -2.0, 12.55), (1.42, -1.35, 12.7)], [.06, .11, .03], n=4)
            # collerette de joue et défenses
            for k, (z, d, l) in enumerate(((11.7, (.85, .8, .25), 1.7), (11.15, (.85, .85, -.15), 1.55), (10.6, (.65, .85, -.45), 1.2))):
                meche(m, "lavande" if k == 1 else "nuit", (1.0, -1.2, z), d, l, .36, .15, n=4)
            cristal(m, "blanc", (.82, -1.7, 10.4), (.45, -.1, -1), .8, .18)
            # quatre cornes-paratonnerres : tiges d'or baguées, pointes pâles
            for base, bout, r in (((.55, -1.45, 12.35), (.95, -1.15, 15.2), .28), ((1.0, -.95, 12.15), (2.3, -.55, 14.5), .25)):
                b, t = V(base), V(bout)
                m.loft([(b, r * 1.5, r * 1.5), (b.lerp(t, .22), r, r), (b.lerp(t, .72), r * .7, r * .7)], "or", n=8, debut="rien", fin="plat")
                for q in (.24, .46, .68):
                    d = (t - b).normalized()
                    m.loft([(b.lerp(t, q) - d * .09, r * 1.3, r * 1.3), (b.lerp(t, q) + d * .09, r * 1.3, r * 1.3)], "nuit", n=8, debut="plat", fin="plat")
                m.bloc("or", b.lerp(t, .76), (r * 1.25, r * 1.25, r * 1.25), n=8)
                cristal(m, "blanc", b.lerp(t, .8), t - b, (t - b).length * .22, r * .75, n=6)
        for x, h in ((0, .95), ):
            cristal(m, "blanc", (x, -.9, 12.4), (0, .45, 1), h, .26)
        # arcs permanents entre les quatre pointes
        P = [(-2.14, -.62, 14.1), (-.89, -1.2, 14.75), (.89, -1.2, 14.75), (2.14, -.62, 14.1)]
        for i in range(3):
            zigzag(m, P[i], P[i + 1], .075, .26, n=6, dec=i)
        for s in (-1, 1):
            zigzag(m, (s * .78, -1.28, 13.9), (s * 1.8, -.75, 13.35), .06, .18, n=5)
        zigzag(m, (-.7, -1.32, 13.5), (.7, -1.32, 13.5), .055, .2, n=6, dec=1)
    with m.art("Machoire"):
        for x, y, L_ in ((0, -3.0, 1.0), (.5, -2.4, .9), (-.5, -2.4, .9), (.75, -1.6, .8), (-.75, -1.6, .8)):
            cristal(m, "lavande", (x, y, 10.3), (x * .35, .25, -1), L_, .2, n=4)


def bras_et_jambes(m):
    for c, s in (("G", 1), ("D", -1)):
        e, k, p = V((2.6 * s, .0, 9.0)), V((3.6 * s, .15, 7.0)), V((3.65 * s, -1.2, 5.75))
        bras(m, c, e, k, p, (.82, .55, .5), ("indigo", "indigo"))
        with m.art("Epaule" + c):
            m.bloc("nuit", e + V((.15 * s, 0, .25)), (1.0, 1.05, .85), n=10)
            for d, h in (((.6, 0, .8), 1.2), ((1, .3, .35), 1.0), ((.3, .5, .8), .9)):
                cristal(m, "blanc", e + V((.4 * s, 0, .45)), (d[0] * s, d[1], d[2]), h, .28)
            tube(m, "or", [e + V((s * .5, -1.0, .15)), e + V((s * 1.12, 0, .05)), e + V((s * .5, 1.0, .15))], .12, n=5, cote=(1, 0, 0))
        with m.art("Coude" + c):
            d = (p - k).normalized()
            m.loft([(k.lerp(p, .15), .65, .65), (k.lerp(p, .6), .74, .74), (p, .55, .55)], "nuit", n=10, debut="plat", fin="plat")
            for q in (.2, .95):
                m.loft([(k.lerp(p, q) - d * .11, .76, .76), (k.lerp(p, q) + d * .11, .76, .76)], "or", n=10, debut="plat", fin="plat")
            cristal(m, "lavande", k, (s * .4, 1, -.1), 1.4, .3)
        with m.art("Main" + c):
            main_ouverte(m, "lavande", p, (.1 * s, -.8, -.6), (s * .5, -.4, .8), .65, ongles="blanc", ecart=1.0, plie=.55, doigts=3, longueur=1.15)
        h, g, a = V((1.45 * s, .4, 5.0)), V((2.25 * s, -.75, 3.1)), V((2.25 * s, .65, 1.35))
        for n, q in (("Hanche", h), ("Genou", g), ("Pied", a)):
            m.pivot(n + c, q)
        with m.art("Hanche" + c):
            m.loft([(h + V((0, 0, .5)), .75, .8), (h.lerp(g, .4), 1.2, 1.35), (g, .7, .7)], "indigo", n=12)
            for i in range(3):
                meche(m, "lavande" if i % 2 else "nuit", h.lerp(g, .1 + i * .25) + V((s * .9, .1, .25)), (s * .15, .75, -.65), 1.25, .42, .14, n=4)
        with m.art("Genou" + c):
            tube(m, "indigo", [g, g.lerp(a, .5), a], [.7, .62, .48], n=10)
            tube(m, "indigo", [a, V((2.3 * s, -.05, .5))], [.48, .55], n=10)
            # cuirasse dorée au genou
            m.plaque("or", [g + V((-.72, -.55, .25)), g + V((0, -.85, .95)), g + V((.72, -.55, .25)), g + V((.42, -.75, -.5)), g + V((0, -.8, -.95)), g + V((-.42, -.75, -.5))], .26)
            m.bloc("eclair", g + V((0, -1.0, 0)), (.22, .15, .3), n=6)
            for q in (.6, .95):
                d = (a - g).normalized()
                m.loft([(g.lerp(a, q) - d * .1, .68, .68), (g.lerp(a, q) + d * .1, .68, .68)], "or", n=10, debut="plat", fin="plat")
        with m.art("Pied" + c):
            L(m, [((2.3 * s, .35, .55), .65, .5), ((2.33 * s, -.55, .45), .85, .45), ((2.35 * s, -1.1, .35), .7, .32)], "nuit", n=10)
            for dx in (-.55, 0, .55):
                x = 2.35 * s + dx
                tube(m, "indigo", [(x, -.9, .42), (x + dx * .35, -1.65, .34)], [.32, .25], n=7)
                m.griffe("blanc", (x + dx * .38, -1.7, .38), (dx * .25, -1, -.3), .8, .22)
            m.griffe("blanc", (2.3 * s, .7, .4), (0, 1, -.3), .65, .2)


def ailes(m):
    """Ailes en volutes d'orage : trois doigts, voile festonnée en lobes ronds, bourrelets de nuages sur le bord d'attaque."""
    with m.miroir():
        e, k, w = V((1.5, 1.2, 9.4)), V((4.4, 1.7, 12.2)), V((6.2, 1.8, 13.0))
        m.pivot2("Aile", e)
        T = [V((10.6, 1.9, 12.6)), V((10.0, 2.2, 9.3)), V((7.6, 2.4, 6.9)), V((4.3, 2.2, 5.9)), V((1.6, 1.6, 6.8))]
        with m.art("AileG"):
            tube(m, "indigo", [e, k, w], [.6, .42, .32], n=9)
            for t in T[:3]:
                tube(m, "lavande", [w, w.lerp(t, .5) + V((0, -.05, .3)), t], [.24, .15, .06], n=6)
            m.griffe("blanc", w + V((0, -.1, .2)), (-.15, -.4, 1), 1.0, .24)
            hub = [w, w, w, k, k]
            for i in range(4):
                a, b, c = T[i], T[i + 1], hub[i + 1]
                c0 = w if i < 3 else k
                bord = [a]
                mil = (a + b) / 2
                dehors = (mil - c0).normalized()
                for j in range(1, 6):
                    q = j / 6
                    lobe = .38 * abs(math.sin(q * math.pi * 2)) - (.5 if j == 3 else 0) + .12
                    bord.append(a.lerp(b, q) + dehors * lobe)
                bord.append(b)
                m.plaque("nuee" if i % 2 == 0 else "nuee_claire", [c0] + bord, .12)
                tube(m, "nuee_claire" if i % 2 == 0 else "lavande", bord, .16, n=5)
                # volute gravée dans la voile
                o = c0.lerp(mil, .66) + V((0, -.16, 0))
                u = (mil - c0).normalized()
                v = V((-u.z, 0, u.x)).normalized()
                sp = [o + (u * math.cos(t * .8) + v * math.sin(t * .8)) * (.9 - t * .08) for t in range(10)]
                for dy in (0, .3):
                    tube(m, "nuee_claire" if i % 2 == 0 else "nuee", [q + V((0, dy, 0)) for q in sp], [.13] * 9 + [.04], n=4, cote=(0, 1, 0))
            m.plaque("nuee", [w, k, e, T[4]], .12)
            zigzag(m, k + V((.3, -.22, -.5)), (6.4, 1.95, 8.9), .08, .28, n=6)
            zigzag(m, k + V((.3, .5, -.5)), (6.4, 2.6, 8.9), .08, .28, n=6)
            for i, (p, r) in enumerate((((2.4, 1.4, 10.5), .62), ((3.5, 1.6, 11.6), .75), ((4.7, 1.8, 12.6), .9), ((6.1, 1.9, 13.3), .78), ((7.5, 1.9, 13.25), .66), ((8.8, 1.9, 13.0), .52), ((9.8, 1.9, 12.8), .4))):
                m.bloc("nuee_claire" if i % 2 else "nuee", p, (r, r * .55, r * .75), n=9, bruit=.06)


def dos(m):
    """Tambours dorsaux : cinq disques d'or en arc derrière la nuque."""
    with m.art("Poitrine"):
        C = V((0, 2.35, 8.9))
        arc = [C + V((math.sin(a) * 3.0, .1, math.cos(a) * 2.5)) for a in (-1.7, -.85, 0, .85, 1.7)]
        tube(m, "or", arc, .17, n=6, cote=(0, 1, 0))
        for i, p in enumerate(arc):
            revolution(m, ["or", "or", "blanc", "blanc"], [(0, -.2), (.85, -.18), (.9, .2), (.65, .26), (0, .28)], n=12, axe=(0, 1, 0), centre=p)
            m.bloc("eclair", p + V((0, .32, 0)), (.22, .14, .22), n=6)
            for k in range(3):
                a = k / 3 * math.tau
                m.bloc("nuit", p + V((math.sin(a) * .45, .28, math.cos(a) * .45)), (.13, .08, .13), n=4)
        tube(m, "nuit", [(0, 1.3, 8.9), arc[2]], .35, n=8)
        for a, b in zip(arc, arc[1:]):
            zigzag(m, a + V((0, .25, .55)), b + V((0, .25, .55)), .06, .2, n=5)
        for z, y, h in ((9.9, 1.3, 1.1), (7.6, 1.75, 1.1), (6.6, 1.55, .9)):
            cristal(m, "blanc", (0, y - .2, z), (0, 1, .5), h, .32)


def queue(m):
    m.pivot("Queue1", (0, 1.3, 4.9))
    m.pivot("Queue2", (0, 4.3, 2.3))
    q = courbe([((0, 1.0, 5.0), 1.25, 1.15), ((0, 2.8, 3.4), .95, .95), ((0, 4.3, 2.3), .7, .7), ((.9, 5.8, 1.85), .52, .52), ((2.3, 6.6, 1.9), .42, .42)], 3)
    n = len(q)
    with m.art("Queue1"):
        L(m, q[:7], lambda f: "lavande" if f.h < -.45 else "indigo", n=12)
    with m.art("Queue2"):
        L(m, q[6:], lambda f: "lavande" if f.h < -.45 else "indigo", n=12)
    for i in range(1, n - 1):
        p, w = q[i][0], q[i][1]
        with m.art("Queue1" if i < 7 else "Queue2"):
            cristal(m, "blanc", p + V((0, 0, w * .75)), (0, .6, .8), .4 + w * .7, .1 + w * .2, n=4)
            for s in (-1, 1):
                meche(m, "nuit", p + V((s * w * .85, 0, .1)), (s * .25, 1, 0), .4 + w * .8, .12 + w * .25, .08, n=4)
    with m.art("Queue2"):
        # marteau de cristal
        c = V((3.25, 7.0, 2.0))
        d = V((.85, .45, .05)).normalized()
        lat = V((-d.y, d.x, 0)).normalized()
        m.loft([(c - d * 1.0, .62, .62), (c - d * .7, .85, .85)], "or", n=10, debut="rond", fin="plat", cote=lat)
        boite(m, "nuit", c + d * .1, (2.6, 1.6, 1.7), avant=tuple(d), biseau=.28)
        for s in (-1, 1):
            o = c + d * .1 + lat * s * 1.2
            m.loft([(o, .95, .95), (o + lat * s * .3, .95, .95)], "or", n=8, debut="plat", fin="plat", cote=d)
            cristal(m, "cristal", o + lat * s * .2, lat * s, 1.4, .72, n=6)
            for dz, dd in ((1, .5), (1, -.5), (-.4, .9)):
                cristal(m, "cristal", o, lat * s * .8 + Z * dz + d * dd, .9, .3, n=5)
        cristal(m, "cristal", c + d * .7, d + Z * .15, 1.35, .5, n=6)
        cristal(m, "cristal", c + Z * .6, Z + d * .2, 1.2, .42, n=5)
        m.bloc("eclair", c + d * .1 + Z * .9, (.35, .35, .2), n=6)
        zigzag(m, c + lat * 1.0 + Z * .95, c - lat * 1.0 + Z * .95, .07, .25, n=6)


def modele(m):
    for n, p in (("Racine", (0, 0, 0)), ("Bassin", (0, .3, 5.0)), ("Poitrine", (0, .15, 6.3)), ("Cou", (0, 0, 9.8)), ("Tete", (0, -1.0, 11.1))):
        m.pivot(n, p)
    torse(m)
    tete(m)
    bras_et_jambes(m)
    ailes(m)
    dos(m)
    queue(m)
    m.fermer()


THEME = "foudre"
JEU = {"m1": "griffes", "allure": "lourd", "cone": {"variante": "souffle", "effet": "etourdit"}, "charge": {"variante": "bond", "effet": "etourdit"}}
