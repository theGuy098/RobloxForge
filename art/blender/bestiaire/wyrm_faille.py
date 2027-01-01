"""Wyrm de la Faille (docs/monstres/boss/wyrm_de_la_faille.md) : un serpent de roche que la faille traverse de part en part. Son dos est un canyon
de braise entre deux rangs de dalles, sa mâchoire s'ouvre aussi en deux dans la largeur, sa queue finit en fourche.

Pas de capture : la fiche du boss fait foi (gris-vert, os pâle, lueur jaune sans rouge). Niveau des 38 modèles de référence. Cou dressé en S et
tête basse en avant : le geste partagé `morsure` la projette ; le corps couché derrière ondule."""
import math

from mathutils import Quaternion

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "wyrm_faille", "Serpentiforme", 10.8, 4500, "boss"
ARTICULATIONS_EN_PLUS = {"Machoire": "Tete"}
MATIERES = {
    "ecaille": {"hex": "#6F8C86", "matiere": "ecaille", "force": .7},
    "dalle": {"hex": "#7F9A92", "matiere": "pierre", "force": .6},
    "ardoise": {"hex": "#42565A", "matiere": "pierre", "force": .6},
    "ventre": {"hex": "#C9B79C", "matiere": "pierre", "force": .4},
    "os": {"hex": "#E3D5B8", "matiere": "os", "force": .6},
    "bouche": {"hex": "#4A2A30", "matiere": "peau"},
    "lueur": {"hex": "#FFD27A", "matiere": "lueur"},
}
VUE = (34, 8)
R2 = math.sqrt(2)
Z = V((0, 0, 1))

# de la nuque au bout de la queue : (point, rayon)
CORPS = [((0, -1.0, 8.05), 1.12), ((0, .4, 7.8), 1.25), ((0, 1.4, 6.75), 1.36), ((0, 1.6, 5.35), 1.5), ((0, 1.0, 3.95), 1.65),
         ((.15, .15, 2.7), 1.75), ((1.1, -.35, 1.8), 1.7), ((2.8, .25, 1.55), 1.55), ((4.1, 2.0, 1.45), 1.45), ((3.1, 4.0, 1.35), 1.35),
         ((.6, 4.7, 1.2), 1.2), ((-2.0, 3.9, 1.05), 1.05), ((-3.9, 2.3, .9), .9), ((-4.7, .3, .75), .75), ((-4.5, -1.6, .85), .55), ((-3.7, -3.1, 1.5), .36)]
COUPES = [("Tete", 0, 2), ("S1", 2, 6), ("S2", 6, 10), ("S3", 10, 14), ("S4", 14, 18), ("S5", 18, 22), ("S6", 22, 26), ("S7", 26, 30)]


def taille(m, role, c, bas, haut, h, axe=(0, 0, 1), avant=(0, -1, 0), e=.14):
    """Bloc à quatre pans chanfreiné, effilé : `bas` et `haut` = (largeur, profondeur), h = hauteur le long de `axe`. 28 triangles."""
    c, a = V(c), V(axe).normalized()
    x = a.cross(V(avant)).normalized()
    S = []
    for t, r in ((-.5, e), (-.5 + e / h, 0), (.5 - e / h, 0), (.5, e)):
        w, p = (bas[i] + (haut[i] - bas[i]) * (t + .5) for i in (0, 1))
        S.append((c + a * h * t, (w / 2 - r) * R2, (p / 2 - r) * R2))
    L(m, S, role, n=4, phase=.5, debut="plat", fin="plat", cote=x, haut=avant)


def spline(pts, k):
    """Catmull-Rom : [(point, rayon)] affiné k fois."""
    P, out = [(V(p), r) for p, r in pts], []
    for i in range(len(P) - 1):
        a, b, c, d = P[max(i - 1, 0)], P[i], P[i + 1], P[min(i + 2, len(P) - 1)]
        for j in range(k):
            t = j / k
            out.append((.5 * (2 * b[0] + (c[0] - a[0]) * t + (2 * a[0] - 5 * b[0] + 4 * c[0] - d[0]) * t * t + (3 * b[0] - a[0] - 3 * c[0] + d[0]) * t ** 3),
                        b[1] + (c[1] - b[1]) * t))
    return out + [P[-1]]


def reperes(C):
    """Par point : direction vers la queue, dos, côté. Le dos part en haut derrière le cou et finit au ciel sur le corps couché."""
    out, dos = [], None
    for i, (p, _) in enumerate(C):
        d = (C[min(i + 1, len(C) - 1)][0] - C[max(i - 1, 0)][0]).normalized()
        vise = Z.lerp(V((0, 1, 0)), max(0, min(1, (p.z - 1.9) / 1.6))) if p.z < 6.8 else V((0, .6, 1))
        u = vise - d * vise.dot(d)
        if dos is not None:                                    # pas de torsion brusque d'un anneau à l'autre
            u = u.normalized().lerp((dos - d * dos.dot(d)).normalized(), .35)
        dos = u.normalized()
        out.append((d, dos, d.cross(dos).normalized()))
    return out


def fissure(m, pts, vers, r=.1):
    """Trait de braise posé sur la roche, projeté le long de `vers`."""
    d, suite = V(vers).normalized(), []
    for p in pts:
        t = sur_peau(m, V(p) - d * 6, d)
        if t:
            suite.append(t[0] - d * r * .3)
    if len(suite) > 1:
        tube(m, "lueur", suite, [r * .5] + [r] * (len(suite) - 2) + [r * .2], n=4)


def modele(m):
    C = spline(CORPS, 2)
    F = reperes(C)
    m.pivot("Racine", (0, .6, 0))
    m.pivot("Tete", (0, -1.0, 7.9))
    m.pivot("Machoire", (0, -1.7, 7.35))
    for a, i, _ in COUPES[1:]:
        m.pivot(a, C[i][0])

    # ------------------------------------------------------------------ corps : peau d'écailles, dalles du dos, plastrons, canyon de braise
    for a, i, j in COUPES:
        with m.art(a):
            S = [(C[k][0], C[k][1], C[k][1]) for k in range(i, j + 1)]
            d0, d1, r0, r1 = F[i][0], F[j][0], C[i][1], C[j][1]
            if a != "Tete":
                S.insert(0, (S[0][0] - d0 * r0 * .4, r0 * .8, r0 * .8))
            if a != "S7":
                S.append((S[-1][0] + d1 * r1 * .4, r1 * .8, r1 * .8))
            L(m, S, "ecaille", n=8, phase=.5, debut="plat", fin="plat", cote=F[i][2], haut=F[i][1])
            # la faille : fond de braise continu d'une articulation à l'autre
            G = [(C[k][0] + F[k][1] * C[k][1] * .93 + F[k][2] * C[k][1] * (.1 if k % 2 else -.1), C[k][1] * (.2 if k % 2 else .13), C[k][1] * .15) for k in range(max(i, 1), min(j, 28) + 1)]
            L(m, G, "lueur", n=4, debut="plat", fin="plat", cote=F[i][2], haut=F[i][1])
            for k in range(max(i, 1), j if a != "S7" else 28):
                p, r = C[k][0].lerp(C[k + 1][0], .5), (C[k][1] + C[k + 1][1]) / 2
                d, u, x = ((F[k][q] + F[k + 1][q]).normalized() for q in range(3))
                lg = (C[k + 1][0] - C[k][0]).length
                grand = 1.2 if k % 2 else .8
                for s in (-1, 1):
                    # dalle dressée au bord du canyon, penchée vers l'arrière et le dehors
                    n = (u * .88 + x * s * .48).normalized()
                    b = p + n * r * .92
                    pt = n * r * (.95 * grand) + d * lg * .45
                    m.plaque("dalle" if (k + s) % 3 else "ardoise", [b - d * lg * .55 - n * .25, b + d * lg * .5 - n * .25, b + d * lg * .55 + pt * .55, b + pt + d * lg * .12, b - d * lg * .3 + pt * .62],
                             r * .36, normale=(x * s + u * -.55))
                if k < 11:                                       # plastrons du poitrail
                    q = [p + (x * math.sin(t) - u * math.cos(t)) * r * .97 for t in (-.95, -.5, 0, .5, .95)]
                    tube(m, "ventre", q, [r * .1, r * .22, r * .27, r * .22, r * .1], n=4, cote=d)
                else:                                 # écailles de flanc sur le corps couché
                    for s in (-1, 1):
                        n = (x * s + u * .1).normalized()
                        b = p + n * r * .95
                        m.plaque("dalle", [b - d * lg * .55 + u * r * .36, b + d * lg * .35 + u * r * .36, b + d * lg * .85 - u * r * .12, b + d * lg * .1 - u * r * .62, b - d * lg * .55 - u * r * .4], r * (.3 if k % 2 else .2), normale=n)
    # collerette de lames brisées, de part et d'autre du cou
    for s in (-1, 1):
        for k, lx, lz, art in ((5, 2.5, 1.7, "S1"), (5, 3.1, .35, "S1"), (7, 3.0, -.55, "S2"), (8, 2.2, -1.1, "S2")):
            p, r = C[k]
            _, u, x = F[k]
            sx = s if x.x > 0 else -s
            b = p + x * sx * r * .8 + u * r * .25
            e = V((s * lx, .75, lz))
            t = V((0, 1, .25)).cross(e).normalized()
            with m.art(art):
                m.plaque("ardoise", [b - t * .5, b + t * .5, b + e * .6 + t * .52, b + e * 1.0 - t * .1, b + e * .72 - t * .5], .3, normale=e.cross(t))
                m.plaque("lueur", [b + e * .3 - t * .07, b + e * .3 + t * .07, b + e * .82 + t * .02], .38, normale=e.cross(t))
    # queue en fourche
    with m.art("S7"):
        p, r = C[30]
        d, u, x = F[30]
        for s in (-1, 1):
            m.corne("dalle", [p - d * .5 + x * s * .12, p + d * .6 + x * s * .6, p + d * 1.5 + x * s * .75 + u * .2, p + d * 2.3 + x * s * .35 + u * .45], .42, n=5, plat=.6, debut="plat")
        L(m, [(p - d * .7 + u * .1, .16, .3), (p + d * .55, .2, .2), (p + d * 1.0, 0, 0)], "lueur", n=4, debut="plat", fin="pointe", cote=x)

    # ------------------------------------------------------------------ tête : coin de roche, front en surplomb
    with m.art("Tete"):
        L(m, [((0, -.7, 8.2), 1.25, 1.05), ((0, -1.9, 8.35), 1.75, 1.15), ((0, -3.1, 8.05), 1.45, .9), ((0, -4.5, 7.65), .95, .62), ((0, -5.25, 7.4), .6, .42)],
          lambda f: "ecaille" if f.h > -.45 else "bouche", n=8, phase=.5, debut="plat", fin="plat", haut=(0, 0, 1))
        # truffe de pierre, narines de braise
        taille(m, "dalle", (0, -5.3, 7.52), (1.0, .4), (.8, .3), .62, axe=(0, .3, 1), e=.1)
        # arête du museau et corne du nez
        taille(m, "dalle", (0, -3.7, 8.5), (.9, 2.6), (.4, 2.0), .75, axe=(0, .28, 1), e=.12)
        m.corne("os", [(0, -4.75, 8.0), (0, -5.15, 8.65), (0, -5.05, 9.35)], .36, n=5, debut="plat")
        m.bloc("bouche", (0, -1.9, 7.35), (1.05, .7, .8), n=6, k=2)
        m.bloc("lueur", (0, -2.35, 7.25), (.72, .6, .55), n=6, k=2)
        with m.miroir():
            # orbite, oeil en fente, arcade massive
            m.plaque("bouche", [(.72, -3.98, 7.95), (1.5, -3.0, 7.95), (1.78, -2.35, 8.3), (1.62, -2.7, 8.75), (.95, -3.85, 8.45)], .5, normale=(.75, -.65, .15))
            m.plaque("lueur", [(1.02, -3.95, 8.06), (1.52, -3.28, 8.08), (1.86, -2.72, 8.42), (1.5, -3.2, 8.5), (1.08, -3.88, 8.32)], .34, normale=(.75, -.65, .15))
            taille(m, "dalle", (1.42, -2.95, 8.82), (.42, .4), (.8, .75), 2.7, axe=(.5, .85, .42), avant=(.8, -.5, 0), e=.14)
            taille(m, "ardoise", (1.5, -1.75, 7.7), (.6, 1.3), (.8, 1.6), 1.2, axe=(.12, .1, 1), avant=(1, -.3, 0), e=.14)      # joue
            # lèvre taillée et crocs du haut
            taille(m, "dalle", (1.02, -4.0, 7.45), (.3, .4), (.45, .75), 2.5, axe=(.36, 1, .22), avant=(1, -.36, 0), e=.1)
            for y, x, z, h, r in ((-5.0, .5, 7.2, 1.35, .24), (-4.25, .88, 7.2, .85, .2), (-3.45, 1.12, 7.35, .95, .2), (-2.75, 1.3, 7.45, .65, .18)):
                m.corne("os", [(x, y, z), (x * 1.04, y - .08, z - h * .55), (x * .95, y + .12, z - h)], r, n=5, debut="plat")
            m.plaque("lueur", [(.1, -5.52, 7.42), (.34, -5.5, 7.5), (.3, -5.46, 7.7)], .1, normale=(0, -1, .2))
            # grandes cornes : partent en arrière, remontent et piquent vers l'avant
            H = [V(p) for p in ((1.0, -1.3, 9.0), (1.9, -.2, 9.7), (2.65, .35, 10.7), (2.8, -.1, 11.8), (2.45, -1.0, 12.6))]
            tube(m, "os", H, [.62, .55, .42, .27, .02], n=6, debut="plat", fin="pointe")
            for k, r in ((0, .74), (1, .63), (2, .49)):
                q, t = H[k].lerp(H[k + 1], .4), (H[k + 1] - H[k]).normalized()
                L(m, [(q - t * .13, r, r), (q + t * .13, r, r)], "ardoise", n=6, debut="plat", fin="plat")
            m.corne("os", [(1.6, -1.2, 8.4), (2.6, -.6, 8.5), (3.3, -.35, 9.0)], .36, n=5, debut="plat")                                       # corne de tempe
            m.corne("ardoise", [(1.55, -1.3, 7.6), (2.35, -.7, 7.3), (2.9, -.3, 7.4)], .32, n=5, debut="plat")
        fissure(m, [(-.1, -.9, 8), (.4, -1.5, 8), (.05, -1.95, 8), (.45, -2.5, 8)], (0, 0, -1), .11)

    # ------------------------------------------------------------------ mâchoire : fendue en deux par la faille
    with m.art("Machoire"):
        L(m, [((0, -1.5, 7.0), .95, .35), ((0, -2.3, 6.55), .8, .3), ((0, -3.0, 6.15), .32, .16)], "bouche", n=6, debut="plat", fin="plat")
        L(m, [((0, -1.9, 7.02), .42, .12), ((0, -2.8, 6.5), .3, .12), ((0, -3.7, 5.95), 0, 0)], "lueur", n=4, debut="plat", fin="pointe")
        with m.miroir():
            L(m, [((.95, -1.35, 7.1), .5, .6), ((1.15, -2.4, 6.55), .5, .52), ((1.12, -3.6, 5.95), .42, .42), ((.85, -4.55, 5.65), .28, .3)], "ecaille", n=6, debut="plat", fin="plat")
            taille(m, "ventre", (1.1, -3.05, 5.95), (.5, .4), (.75, .5), 2.2, axe=(.05, 1, .46), avant=(0, .46, -1), e=.1)
            m.corne("os", [(.85, -4.5, 5.75), (.92, -4.95, 6.35), (.82, -4.95, 7.05)], .32, n=5, debut="plat")
            for y, z, h in ((-3.85, 6.2, .8), (-3.15, 6.55, .65), (-2.55, 6.85, .5)):
                m.corne("os", [(1.1, y, z), (1.12, y - .1, z + h * .55), (1.05, y - .05, z + h)], .19, n=5, debut="plat")
            m.corne("ardoise", [(1.15, -3.4, 5.7), (1.4, -3.5, 5.0), (1.35, -3.0, 4.4)], .28, n=5, debut="plat")
    # gueule grande ouverte : la mâchoire bascule d'un bloc autour de sa charnière
    q, o = Quaternion((1, 0, 0), math.radians(14)), V((0, -1.4, 7.1))
    for (art, _), bm in m.groupes.items():
        if art == "Machoire":
            for v in bm.verts:
                v.co = o + q @ (v.co - o)


THEME = "feu"
COULEURS_EFFET = ((255, 210, 122), (111, 140, 134))
JEU = {"m1": "morsure", "allure": "rampant", "cone": {"variante": "souffle", "effet": "brulure"}, "charge": {"variante": "plongeon", "effet": "repousse"}}
