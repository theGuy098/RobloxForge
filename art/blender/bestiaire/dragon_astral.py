"""Dragon astral Nyxar (fiche 137, légendaire) : long serpent d'étoiles sans ailes en double boucle, constellation continue sur les flancs, bois dorés, moustaches de comète, griffes tenant des lunes."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "dragon_astral", "Serpentiforme", 9.5, 8100, "legendaire"
ARTICULATIONS_EN_PLUS = {"Machoire": "Tete"}
MATIERES = {
    "nuit": {"hex": "#0E0F2E", "matiere": "ecaille"},
    "indigo": {"hex": "#2A2F7A", "matiere": "ecaille"},
    "violet": {"hex": "#6D5BD0", "matiere": "ecaille"},
    "lilas": {"hex": "#D9CCFF", "matiere": "ecaille"},
    "nebuleuse": {"hex": "#6D5BD0", "matiere": "plume"},
    "or": {"hex": "#FFD86B", "matiere": "metal"},
    "astre": {"hex": "#FFD86B", "matiere": "lueur"},
    "cyan": {"hex": "#5FFFFF", "matiere": "lueur"},
    "voie": {"hex": "#D9CCFF", "matiere": "cristal"},
    "bouche": {"hex": "#3B1E63", "matiere": "peau"},
    "ivoire": {"hex": "#F6F2FF", "matiere": "os"},
}
X, Y, Z = V((1, 0, 0)), V((0, 1, 0)), V((0, 0, 1))
# de la nuque à la queue : grande boucle à gauche, puis à droite (un huit ouvert)
TRACE = [(0, -1.5, 7.3), (0, -.3, 6.5), (.9, .3, 5.4), (2.5, .2, 4.3), (2.7, .4, 2.5), (1.3, .2, 1.4), (-.3, -.1, 2.3), (-1.4, .4, 3.8),
         (-3.0, .9, 4.2), (-3.7, 1.3, 2.7), (-2.6, 1.7, 1.5), (-.9, 2.1, 2.2), (.6, 2.5, 3.5), (1.9, 2.8, 5.0), (1.3, 2.9, 6.3)]
RAYONS = [.62, .76, .82, .82, .78, .75, .7, .66, .6, .53, .45, .37, .28, .19, .07]


def etoile(m, role, p, n, r, tour=0.0):
    """Étoile à cinq branches posée à plat sur la peau."""
    n = V(n).normalized()
    u = n.orthogonal().normalized()
    w = n.cross(u)
    pts = [V(p) + (u * math.cos(a) + w * math.sin(a)) * (r if k % 2 == 0 else r * .45) for k, a in ((k, k / 10 * math.tau + tour) for k in range(10))]
    m.plaque(role, pts, .09)


def corps(m):
    S = courbe([(p, r, r) for p, r in zip(TRACE, RAYONS)], 3)
    P = [s[0] for s in S]
    R = [s[1] for s in S]
    N = len(P)
    art = lambda i: "S%d" % (1 + min(6, i * 7 // (N - 1)))
    for k in range(7):
        i = next(i for i in range(N) if art(i) == "S%d" % (k + 1))
        m.pivot("S%d" % (k + 1), tuple(P[i]))
    # repère transporté le long du tracé : « ventre » toujours tourné vers l'avant et le bas
    T, B, pref, prec = [], [], V((0, -.75, -.66)), V((0, -.75, -.66))
    for i in range(N):
        t = (P[min(i + 1, N - 1)] - P[max(i - 1, 0)]).normalized()
        b = prec - t * prec.dot(t)
        b = (b.normalized() + (pref - t * pref.dot(t)) * .35).normalized()
        T.append(t)
        B.append(b)
        prec = b
    C = [T[i].cross(B[i]).normalized() for i in range(N)]
    pos = lambda i, a, k=1.0: P[i] + (B[i] * math.cos(a) + C[i] * math.sin(a)) * R[i] * k
    n = 10
    for i in range(N - 1):
        with m.art(art(i)):
            for j in range(n):
                a, b = (j - .5) / n * math.tau, (j + .5) / n * math.tau
                q = [pos(i, a), pos(i, b), pos(i + 1, b), pos(i + 1, a)]
                face(m, "nuit" if j in (4, 5, 6) else "indigo", q, sum(q, V()) / 4 - (P[i] + P[i + 1]) / 2)
            # plastron : une plaque claire par anneau, qui chevauche la suivante
            angles = (-.8, -.4, 0, .4, .8)
            haut = [pos(i, a, 1.16) for a in angles]
            bas = [pos(i + 1, a, 1.05) for a in angles]
            for j in range(4):
                q = [haut[j], haut[j + 1], bas[j + 1], bas[j]]
                face(m, "violet" if i % 4 == 3 else "lilas", q, sum(q, V()) / 4 - (P[i] + P[i + 1]) / 2)
                face(m, "violet", [pos(i, angles[j]), pos(i, angles[j + 1]), haut[j + 1], haut[j]], -T[i])
    with m.art(art(N - 2)):
        # panache d'étoiles au bout de la queue
        b, d = P[-1], T[-1]
        for k, (dx, l) in enumerate(((-.8, 1.3), (-.35, 1.8), (.1, 2.1), (.55, 1.5), (.95, 1.1))):
            meche(m, "nebuleuse" if k % 2 == 0 else "voie", b - d * .2, d + X * dx * .6, l, .24, .07, n=5)
        etoile(m, "astre", b + d * 1.5 - Y * .12, -Y, .42)
    # crinière nébuleuse sur l'échine
    for i in range(1, N - 3):
        with m.art(art(i)):
            d = -B[i]
            q = P[i] + d * R[i] * .85
            l = .45 + R[i] * .9
            meche(m, ("nebuleuse", "violet", "nebuleuse")[i % 3], q, d * .8 + T[i] * .9, l * 1.15, R[i] * .34, .08, n=5)
            if i % 3 == 0:
                meche(m, "voie", q + C[i] * R[i] * .25, d * .7 + T[i] + C[i] * .25, l * .8, R[i] * .16, .06, n=4)
    # constellation continue : étoiles en zigzag sur les deux flancs, reliées par un trait de lumière
    for s in (-1, 1):
        chaine = []
        for k, i in enumerate(range(1, N - 3, 2)):
            a = s * (1.42 + (.34 if k % 2 else -.26))
            chaine.append((i, pos(i, a, 1.09)))
            with m.art(art(i)):
                etoile(m, "astre" if k % 3 else "voie", pos(i, a, 1.12), B[i] * math.cos(a) + C[i] * math.sin(a), R[i] * (.4 if k % 3 == 0 else .3), k)
        for (i, p), (j, q) in zip(chaine, chaine[1:]):
            h = (i + j) // 2
            d = (p + q) / 2 - P[h]
            with m.art(art(i)):
                tube(m, "cyan", [p, P[h] + d.normalized() * R[h] * 1.08, q], .035, n=3)
    # quatre pattes griffues tenant des lunes
    for i, long in ((5, 1.0), (19, .82)):
        with m.art(art(i)):
            for s in (-1, 1):
                base = P[i] + X * s * R[i] * .55
                k = base + V((s * .85, -.45, -.45)) * long
                p = k + V((s * .15, -.8, -.45)) * long
                tube(m, "violet", [base, k], [.34 * long, .22 * long], n=8)
                tube(m, "indigo", [k, p], [.22 * long, .17 * long], n=8)
                m.bloc("violet", p, (.25 * long, .25 * long, .22 * long), n=8)
                meche(m, "voie", k, (s * .5, .6, .5), .7 * long, .15, .06, n=4)
                o = p + V((0, -.2, -.5)) * long
                m.bloc("cyan", o, (.36 * long, .36 * long, .36 * long), n=10)
                tube(m, "astre", [o + V((.55 * math.cos(a), .55 * math.sin(a), .16 * math.cos(a))) * long for a in [j / 14 * math.tau for j in range(15)]], .035, n=3, cote=(0, 0, 1))
                for dx, dy in ((-.42, -.1), (.42, -.1), (0, -.45), (0, .36)):
                    a = p + V((dx * .5, dy * .5 - .05, -.08)) * long
                    b = o + V((dx, dy, .05)) * long
                    tube(m, "violet", [a, b], [.1 * long, .08 * long], n=5)
                    m.griffe("or", b, (-dx * .5, -dy * .5, -1), .34 * long, .08 * long)


def tete(m):
    m.pivot("Tete", (0, -1.4, 7.35))
    gueule(m, [((0, -1.15, 7.45), .62, .6), ((0, -1.9, 7.75), .85, .7), ((0, -2.65, 7.62), .6, .45), ((0, -3.45, 7.45), .43, .3), ((0, -4.1, 7.45), .42, .3)],
           [((0, -1.6, 7.05), .55, .28), ((0, -2.5, 6.98), .44, .2), ((0, -3.3, 6.98), .34, .15), ((0, -3.85, 7.02), .24, .11)], (0, -1.75, 7.12), .3,
           lambda f: "indigo" if f.h > -.05 else "lilas", lambda f: "lilas" if f.h < .2 else "violet",
           dents_haut=[(.62, .85, .18), (.78, .85, .16), (.92, .82, .36)], dents_bas=[(.65, .85, .15), (.9, .8, .24)], r_dent=.085)
    with m.art("Tete"):
        # arête du mufle, narines, étoile au front
        tube(m, "violet", [(0, -2.3, 8.36), (0, -3.0, 7.98), (0, -3.7, 7.76), (0, -4.25, 7.8)], [.2, .15, .13, .11], n=6)
        etoile(m, "astre", (0, -2.3, 8.52), (0, -.6, 1), .36, math.pi / 2)
        with m.miroir():
            m.bloc("violet", (.2, -4.15, 7.66), (.17, .17, .13), n=7)
            m.bloc("nuit", (.23, -4.31, 7.69), (.07, .04, .06), n=5)
            # grands yeux d'or sous une arcade violette
            h = sur_peau(m, (3, -2.45, 7.93), (-1, .25, -.05))
            x = h[0].x if h else .7
            m.oeil((x - .01, -2.52, 7.93), (.75, -.66, .08), .48, .34, incl=.28, iris="astre", contour="nuit", pupille="nuit", reflet="ivoire")
            tube(m, "violet", [(.24, -3.05, 8.08), (x * .92, -2.8, 8.4), (x + .14, -2.25, 8.55), (x + .2, -1.8, 8.7)], [.07, .14, .12, .03], n=6)
            # bois dorés ramifiés
            tronc = [(.42, -1.85, 8.3), (.75, -1.4, 9.0), (1.2, -.95, 9.5), (1.5, -.35, 10.05)]
            tube(m, "or", tronc, [.21, .17, .12, .02], n=7)
            tube(m, "or", [tronc[1], (1.45, -1.65, 9.45), (1.65, -1.75, 9.95)], [.13, .09, .02], n=6)
            tube(m, "or", [tronc[2], (1.0, -.75, 10.15), (.95, -.45, 10.5)], [.1, .07, .015], n=5)
            m.bloc("astre", (1.65, -1.75, 10.02), (.1, .1, .12), n=5)
            m.bloc("astre", (1.5, -.33, 10.1), (.1, .1, .12), n=5)
            # moustaches de comète : longues traînées qui ondulent vers l'arrière
            tube(m, "cyan", [(.34, -4.0, 7.4), (1.15, -4.15, 7.0), (1.9, -3.6, 6.6), (2.35, -2.7, 6.65), (2.6, -1.8, 6.15), (2.55, -.9, 6.1)], [.06, .065, .055, .045, .03, .008], n=5)
            m.bloc("cyan", (1.9, -3.6, 6.6), (.13, .13, .13), n=6)
            # oreilles et collerette de nébuleuse
            meche(m, "violet", (.7, -1.6, 8.1), (.8, .6, .35), .95, .25, .1, n=5)
            for k, (z, d, l, role) in enumerate(((8.05, (.65, 1, .45), 1.5, "nebuleuse"), (7.65, (.85, 1, .05), 1.35, "voie"), (7.25, (.7, 1, -.35), 1.25, "nebuleuse"), (6.95, (.35, 1, -.6), 1.0, "violet"))):
                meche(m, role, (.6, -1.6, z), d, l, .3, .09, n=5)
        for y, z, l in ((-1.55, 8.4, 1.3), (-1.0, 8.05, 1.5)):
            meche(m, "nebuleuse", (0, y, z), (0, .8, .65), l, .34, .1, n=5)
    with m.art("Machoire"):
        meche(m, "nebuleuse", (0, -2.7, 6.85), (0, .7, -.75), .9, .2, .08, n=5)
        meche(m, "voie", (0, -2.2, 6.85), (0, .9, -.5), 1.0, .18, .07, n=4)


def modele(m):
    m.pivot("Racine", (0, 0, 0))
    corps(m)
    tete(m)
    m.fermer()
    grossir(m, ("Tete", "Machoire"), V((0, -1.4, 7.35)), 1.2)


def grossir(m, arts, c, k):
    for (a, _), bm in m.groupes.items():
        if a in arts:
            for v in bm.verts:
                v.co = c + (v.co - c) * k
    for a in arts:
        if a in m.pivots:
            m.pivots[a] = c + (m.pivots[a] - c) * k
    m._ouverts = [((a, q, [c + (p - c) * k for p in pts] if a in arts else pts), mir) for (a, q, pts), mir in m.__dict__.get("_ouverts", [])]


THEME = "astral"
COULEURS_EFFET = ((109, 91, 208), (95, 255, 255))
JEU = {"m1": "morsure", "allure": "glissant", "cone": {"variante": "tourbillon", "effet": "attire"}, "charge": {"variante": "plongeon"}}
