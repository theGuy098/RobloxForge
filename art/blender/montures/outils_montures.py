"""Vocabulaire des montures : un tronc que l'on peut habiller (selle, tapis, sangle suivent la peau), des membres d'ongulé, une tête dans son repère.
Repère de Blender : avant -Y, haut +Z, gauche de l'animal +X, 1 unité = 1 stud."""
import math
import os
import sys

from mathutils import Vector as V

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "bestiaire"))
from outils_express import courbe, face, hasard, meche, revolution, sur_peau  # noqa: E402,F401


def L(m, pts, peintre, **k):
    """Volume continu ; bouts plats (enfouis dans la chair) : trois fois moins de triangles que des bouts ronds."""
    k.setdefault("n", 8)
    k.setdefault("debut", "plat")
    k.setdefault("fin", "plat")
    m.loft(pts, peintre, **k)


def tube(m, role, pts, r, n=4, **k):
    r = r if isinstance(r, (list, tuple)) else [r] * len(pts)
    L(m, [(V(p), a, a) for p, a in zip(pts, r)], role, n=n, **k)


def barre(m, role, a, b, l, e, cote=(1, 0, 0)):
    """Pièce de bois équarrie de a à b."""
    L(m, [(V(a), l, e), (V(b), l, e)], role, n=4, phase=.5, cote=cote)


def profil(n, haut=0.0, bas=0.0):
    """Section unitaire : resserrée vers le haut (garrot, échine) et vers le bas (sternum)."""
    r = []
    for k in range(n):
        a = k / n * math.tau
        x, z = math.cos(a), math.sin(a)
        r.append((x * (1 - (haut * z ** 2 if z > 0 else bas * z ** 2)), z))
    return r


class Tronc:
    """Tronc continu en trois articulations. sections = [(y, z, demi-largeur, dessus, dessous, resserré haut, resserré bas)], de l'avant à l'arrière."""

    def __init__(self, sections, n=12):
        self.s, self.n = sections, n

    def pt(self, y, a, ecart=0.0):
        """Point de la peau à l'abscisse y et à l'angle a (degrés : 0 = flanc gauche, 90 = échine, 180 = flanc droit)."""
        S = self.s
        i = 0
        while i < len(S) - 2 and y > S[i + 1][0]:
            i += 1
        f = max(0.0, min(1.0, (y - S[i][0]) / (S[i + 1][0] - S[i][0])))
        q = [u + (v - u) * f for u, v in zip(S[i], S[i + 1])]
        _, z, l, h, b, rh, rb = q
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
        x = c * l * (1 - (rh if s > 0 else rb) * s * s)
        p = V((x, y, z + s * (h if s > 0 else b)))
        n = V((c / l, 0, s / (h if s > 0 else b))).normalized()
        return p + n * ecart

    def poser(self, m, role, avant, arriere):
        """avant / arriere : y où passent les joints Poitrine-Colonne et Colonne-Bassin."""
        arts = []
        for a, b in zip(self.s, self.s[1:]):
            y = (a[0] + b[0]) / 2
            arts.append("Poitrine" if y < avant else "Colonne" if y < arriere else "Bassin")
        L(m, [((0, y, z), l, h, b) for y, z, l, h, b, _, _ in self.s], role, n=self.n, arts=arts, fin="rond", joint=0,
          profils={i: profil(self.n, s[5], s[6]) for i, s in enumerate(self.s)})
        # recouvrement : chaque pièce se prolonge, à peine plus étroite, dans sa voisine ; le dos plie sans montrer de fente
        for i in range(len(arts) - 1):
            if arts[i] != arts[i + 1]:
                y = self.s[i + 1][0]
                for art, sens in ((arts[i], 1), (arts[i + 1], -1)):
                    with m.art(art):
                        self.manchon(m, "joint", [(y - sens * .10, .985), (y + sens * .36, .94)])

    def manchon(self, m, role, pts):
        S, P = [], {}
        for j, (y, k) in enumerate(pts):
            i = 0
            while i < len(self.s) - 2 and y > self.s[i + 1][0]:
                i += 1
            a, b = self.s[i], self.s[i + 1]
            f = max(0.0, min(1.0, (y - a[0]) / (b[0] - a[0])))
            _, z, l, h, d, rh, rb = (u + (v - u) * f for u, v in zip(a, b))
            S.append(((0, y, z), l * k, h * k, d * k))
            P[j] = profil(self.n, rh, rb)
        L(m, S, role, n=self.n, profils=P, debut="rien", fin="rien")


def drap(m, role, tr, ys, a0, a1, ecart=0.08, nb=6, dessous=0.0, bord=None):
    """Étoffe ou cuir posé sur le tronc entre les angles a0 et a1 (nombres ou fonctions de y) ; ecart : nombre ou fonction (y, s) avec s -1..1 en travers."""
    A0 = a0 if callable(a0) else lambda y: a0
    A1 = a1 if callable(a1) else lambda y: a1
    E = ecart if callable(ecart) else lambda y, s: ecart
    G, B = [], []
    for y in ys:
        q = [A0(y) + (A1(y) - A0(y)) * k / nb for k in range(nb + 1)]
        G.append([tr.pt(y, a, E(y, 2 * k / nb - 1)) for k, a in enumerate(q)])
        B.append([tr.pt(y, a, dessous) for a in q])
    F = []

    def pose(r, pts, vers):
        n = (pts[1] - pts[0]).cross(pts[2] - pts[0]) + (pts[2] - pts[0]).cross(pts[-1] - pts[0])
        F.append((m._art, r, pts if n.dot(vers) > 0 else pts[::-1]))
    for i in range(len(ys) - 1):
        for k in range(nb):
            q = [G[i][k], G[i + 1][k], G[i + 1][k + 1], G[i][k + 1]]
            pose(role, q, sum(q, V()) / 4 - (B[i][k] + B[i + 1][k + 1]) / 2)
    b = bord or role
    for i in range(len(ys) - 1):
        for k, j in ((0, 1), (nb, nb - 1)):
            pose(b, [B[i][k], B[i + 1][k], G[i + 1][k], G[i][k]], B[i][k] - B[i][j])
    for i, j in ((0, 1), (len(ys) - 1, len(ys) - 2)):
        for k in range(nb):
            pose(b, [B[i][k], B[i][k + 1], G[i][k + 1], G[i][k]], G[i][k] - G[j][k])
    m._verser(F)
    return G


def ruban(m, role, tr, y, a0, a1, larg, ecart, nb=8):
    """Sangle étroite autour du tronc."""
    drap(m, role, tr, [y - larg / 2, y + larg / 2], a0, a1, ecart, nb=nb)


class Repere:
    """Repère de tête : H(le long, au-dessus, à gauche) à partir de la nuque, axe vers le bout du nez."""

    def __init__(self, nuque, nez):
        self.o = V(nuque)
        self.d = (V(nez) - self.o).normalized()
        self.x = V((1, 0, 0))
        self.u = self.d.cross(self.x)
        if self.u.z < 0:
            self.u = -self.u

    def __call__(self, a, b=0.0, c=0.0):
        return self.o + self.d * a + self.u * b + self.x * c

    def vers(self, a, b, c):
        return (self.d * a + self.u * b + self.x * c).normalized()


def jambes(m, av, ar, r, roles, larg_sabot=1.0, fendu=False, fanon=None, patte=None, limite=2):
    """patte : None (sabot), "coussin" (chameau) ou rôle des griffes (loup, lézard). limite : tronçon du canon où commence la couleur du bas."""
    """Quatre membres d'ongulé, pivots compris (décrits à gauche, posés des deux côtés).
    av = (omoplate, épaule, coude, genou, boulet, pince), ar = (hanche haute, cuisse, grasset, jarret, boulet, pince).
    r : épaisseur générale. roles = (robe, bas, sabot)."""
    robe, bas, corne = roles
    om, ep, co, ge, bo, pi = (V(p) for p in av)
    hh, cu, gr, ja, br, pr = (V(p) for p in ar)
    m.pivot2("EpauleAv", tuple(ep))
    m.pivot2("CoudeAv", tuple(ge))
    m.pivot2("PatteAv", tuple(bo))
    m.pivot2("HancheAr", tuple(cu.lerp(hh, .45)))
    m.pivot2("GenouAr", tuple(gr))
    m.pivot2("PatteAr", tuple(ja))
    h = V((0, 0, 1))
    av_ = V((0, -1, 0))

    def pied(b, p):
        """Boulet, paturon oblique, sabot évasé."""
        L(m, [(b + h * .1, .125 * r, .14 * r), (b, .15 * r, .165 * r, .19 * r), (b.lerp(p, .45) + h * .02, .115 * r, .125 * r), (p + h * .30 - av_ * .10, .15 * r, .16 * r)], bas, n=6, debut="rien", fin="rien")
        k = larg_sabot * r
        if patte == "coussin":
            L(m, [(p + V((0, .06, .24)), .15 * k, .17 * k), (p + V((0, 0, .10)), .25 * k, .30 * k), (p, .27 * k, .33 * k)], corne, n=7)
            for c in (-1, 1):
                L(m, [(p + V((c * .11 * k, -.20 * k, .11)), .07, .06), (p + V((c * .12 * k, -.37 * k, .03)), .05, .035)], "ongle", n=3, cote=(1, 0, 0))
        elif patte:
            L(m, [(p + V((0, .20 * k, .14 * k)), .13 * k, .12 * k), (p + V((0, .02, .17 * k)), .20 * k, .17 * k), (p + V((0, -.20 * k, .12 * k)), .21 * k, .12 * k)], corne, n=7)
            for c in (-1, 0, 1):
                av1 = -.36 * k if c else -.42 * k
                L(m, [(p + V((c * .14 * k, -.12 * k, .11 * k)), .09 * k, .10 * k), (p + V((c * .15 * k, av1, .10 * k)), .08 * k, .085 * k)], corne, n=5)
                L(m, [(p + V((c * .15 * k, av1 - .03 * k, .09 * k)), .035 * k, .05 * k), (p + V((c * .16 * k, av1 - .24 * k, .03 * k)), 0, 0)], patte, n=3, fin="pointe", debut="rien")
        elif not fendu:
            L(m, [(p + h * .33 - av_ * .11, .18 * k, .19 * k), (p, .22 * k, .25 * k, .23 * k)], corne, n=7, debut="plat", fin="plat")
        else:
            for c in (-1, 1):
                L(m, [(p + V((c * .075 * k, .10, .31)), .08 * k, .15 * k), (p + V((c * .10 * k, .02, .12)), .10 * k, .22 * k), (p + V((c * .10 * k, -.03, 0)), .105 * k, .27 * k, .20 * k)], corne, n=5, debut="plat", fin="plat")
        if fanon:
            for c in (-.6, .6):
                meche(m, fanon, b + V((c * .1, .1, .06)), (c * .4, .5, -1), .36, .13, .07, cote=(1, 0, 0), n=4)

    with m.miroir():
        with m.art("EpauleAvG"):
            L(m, [(om, .10 * r, .24 * r), (om.lerp(ep, .55), .21 * r, .42 * r), (ep, .27 * r, .47 * r), (ep.lerp(co, .6), .25 * r, .40 * r), (co, .205 * r, .29 * r), (co.lerp(ge, .55), .165 * r, .20 * r), (ge + h * .1, .13 * r, .15 * r)], robe, n=8)
        with m.art("CoudeAvG"):
            L(m, [(ge + h * .24, .135 * r, .15 * r), (ge + h * .05, .165 * r, .185 * r), (ge - h * .1, .16 * r, .175 * r), (ge - h * .3, .105 * r, .125 * r), (bo + h * .28, .10 * r, .12 * r), (bo + h * .02, .125 * r, .14 * r)],
              lambda f: robe if f.i < limite else bas, n=8)
        with m.art("PatteAvG"):
            pied(bo, pi)
        with m.art("HancheArG"):
            L(m, [(hh, .13 * r, .42 * r), (cu.lerp(hh, .45), .27 * r, .66 * r), (cu, .33 * r, .68 * r), (cu.lerp(gr, .55), .31 * r, .55 * r), (gr + h * .05, .24 * r, .38 * r), (gr + (ja - gr) * .1, .19 * r, .28 * r)], robe, n=8)
        with m.art("GenouArG"):
            L(m, [(gr + h * .2, .20 * r, .27 * r), (gr, .235 * r, .33 * r), (gr.lerp(ja, .4), .195 * r, .26 * r), (gr.lerp(ja, .75), .135 * r, .165 * r), (ja + h * .02, .115 * r, .135 * r)], robe, n=8)
            # corde du jarret : méplat qui rejoint la pointe
            tube(m, robe, [gr.lerp(ja, .35) + V((0, .26 * r, .05)), ja + V((0, .16 * r, .2))], [.08 * r, .07 * r], n=5)
        with m.art("PatteArG"):
            L(m, [(ja + V((0, .15 * r, .26)), .07 * r, .075 * r), (ja + V((0, .06 * r, .1)), .14 * r, .17 * r, .2 * r), (ja - h * .12, .145 * r, .17 * r), (ja.lerp(br, .4), .11 * r, .135 * r), (br + h * .24, .105 * r, .125 * r), (br + h * .02, .125 * r, .14 * r)],
              lambda f: robe if f.i < limite else bas, n=8)
            pied(br, pr)


def oreille(m, base, bout, l, dehors, dedans, avant=(0, -1, 0), creux=.72):
    """Cornet taillé : dos bombé, creux sombre tourné vers `avant`."""
    b, e, a = V(base), V(bout), V(avant).normalized()
    d = e - b
    c = d.cross(a).normalized()
    a = c.cross(d).normalized()
    if a.dot(V(avant)) < 0:
        a = -a
    L(m, [(b - d * .06, l * .55, l * .5), (b + d * .16, l * .8, l * .6), (b + d * .45, l, l * .5), (b + d * .78, l * .62, l * .32), (e, 0, 0)], dehors, n=6, cote=c, haut=tuple(a), fin="pointe")
    p = [b + d * t + a * (l * h + .02) + c * (l * w * creux) for t, w, h in ((.14, .0, .60), (.24, .62, .44), (.48, .78, .34), (.74, .46, .24), (.93, 0, .06), (.74, -.46, .24), (.48, -.78, .34), (.24, -.62, .44))]
    g = b + d * .46 + a * l * .54
    for i in range(8):
        face(m, dedans, [p[i], p[(i + 1) % 8], g], a)


def selle(m, tr, y0, y1, demi, roles, hauteurs=(.40, .20, .50), etriers=None, quartier=(18, 52), tapis=True):
    """Selle taillée d'une seule coque : pommeau, siège creusé, troussequin, quartiers, sangle, étrivières. Rend le point d'assise (dessus du siège).
    roles = dict(cuir, fonce, tapis, liseré, metal)."""
    cuir, fonce, etoffe, lis, metal = (roles[k] for k in ("cuir", "fonce", "tapis", "lisere", "metal"))
    ym, lg = (y0 + y1) / 2, y1 - y0
    if tapis:
        ys = [y0 - .16, y0 + .02, ym, y1 + .06, y1 + .30]
        g = lambda y: 6 + 9 * (abs(y - ym) / lg) ** 2
        drap(m, etoffe, tr, ys, g, lambda y: 180 - g(y), .06, nb=8, bord=lis)
        drap(m, lis, tr, ys, lambda y: g(y) - 3, lambda y: g(y) + 7, .075, nb=1)
        drap(m, lis, tr, ys, lambda y: 173 - g(y), lambda y: 183 - g(y), .075, nb=1)
    hp, hs, ht = hauteurs

    def ecart(y, s):
        t = (y - y0) / lg
        k = hs + (hp - hs) * max(0, 1 - t / .34) ** 1.6 + (ht - hs) * max(0, (t - .56) / .44) ** 1.5
        return .10 + (k - .10) * max(0, 1 - s * s) ** .8
    ouv = lambda y: 90 - demi * (.62 + .38 * min(1, max(0, (y - y0) / lg) * 2.4))
    ys = [y0 + lg * t for t in (0, .12, .3, .48, .66, .84, 1)]
    G = drap(m, cuir, tr, ys, ouv, lambda y: 180 - ouv(y), ecart, nb=8, bord=fonce)
    tube(m, fonce, [p + V((0, 0, .015)) for p in G[-1]], .05, n=4, cote=(0, 1, 0))        # bourrelet du troussequin
    tube(m, fonce, [p + V((0, 0, .01)) for p in G[0][2:-2]], .05, n=4, cote=(0, 1, 0))
    # quartiers : panneaux arrondis sous la cuisse du cavalier
    q0, q1 = quartier
    yq = [y0 + lg * t for t in (.10, .22, .42, .60, .72)]
    c = lambda y: q0 + (q1 - q0) * .85 * abs((y - (y0 + lg * .41)) / (lg * .36)) ** 2.4
    for d in (0, 1):
        a, b = (lambda y: c(y), lambda y: q1 + 14) if not d else (lambda y: 180 - q1 - 14, lambda y: 180 - c(y))
        drap(m, cuir, tr, yq, a, b, .115, nb=3, bord=fonce)
    ruban(m, fonce, tr, y0 + lg * .34, -180, 0, .20, .045, nb=6)
    ruban(m, fonce, tr, y0 + lg * .34, -4, q0 + 8, .20, .085, nb=1)
    ruban(m, fonce, tr, y0 + lg * .34, 172 - q0, 184, .20, .085, nb=1)
    ya = y0 + lg * .47
    p = tr.pt(ya, 90, ecart(ya, 0))
    m.pivot("Assise", tuple(p))
    if etriers:                                                    # planche sous la semelle du cavalier assis (le jeu y pose le pied : Allures.harnais)
        with m.miroir():
            b = p + V((.93, -.42, -2.05))
            m.pivot("Etrier", tuple(b + V((0, 0, .035))))
            h = tr.pt(p.y - .10, q1 - 4, .15)
            o = b + V((0, 0, .50))
            tube(m, fonce, [h, tr.pt(p.y - .16, q0 + 4, .15), (tr.pt(p.y - .2, 6, .14) + o) / 2 + V((.03, 0, 0)), o], .04, n=4, cote=(0, 1, 0))
            for c in (-1, 1):
                tube(m, metal, [o + V((-.03 * c, 0, 0)), b + V((.24 * c, 0, .30)), b + V((.29 * c, 0, 0))], .034, n=3, cote=(0, 1, 0))
            L(m, [(b + V((-.31, 0, 0)), .17, .035), (b + V((.31, 0, 0)), .17, .035)], metal, n=4, phase=.5, cote=(0, 1, 0))
    return p


def poitrail(m, tr, robe, sangle, y, z, avance, r=.05, medaille=None, k=1.0):
    """Deux pectoraux et la bricole : sangle qui part de la selle et passe devant."""
    with m.miroir():
        L(m, [((.20, avance + .22, z + .52 * k), .15, .10), ((.25, avance + .10, z + .10), .24 * k, .17), ((.25, avance + .13, z - .28 * k), .21 * k, .15), ((.22, avance + .30, z - .58 * k), .10, .08)], robe, n=6)
    c = [tr.pt(y, 24, .06), tr.pt((y * 1.6 + avance) / 2.6, 14, .10)]
    f = V((.34 * k, avance - .06, z + .14))
    tube(m, sangle, [*c, f, V((0, avance - .055, z + .08)), *[V((-p.x, p.y, p.z)) for p in (f, *reversed(c))]], r, n=3, cote=(0, 0, 1))
    if medaille:
        revolution(m, medaille, [(.12, -.02), (.12, .03), (0, .06)], n=7, axe=(0, -1, .1), centre=(0, avance - .11, z + .08))
