"""Meunier Fendu (docs/monstres/boss/meunier_fendu.md) : un moulin qui s'est levé. Son torse est une tour de planches fendue du col à la ceinture,
que trois ferrures retiennent encore ; la roue de ses ailes tourne dans son dos. Il a arraché la quatrième aile pour s'en faire une lame, et
son poing gauche est une meule.

Pas de capture : la fiche du boss fait foi (corps brun, pierre beige, voiles et fissures ambre). Niveau des 38 modèles de référence. Le bras
droit est plié sur l'aile dressée : le geste partagé `lame` la couche vers l'avant."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "meunier_moulin", "Massif", 10.4, 3500, "boss"
ARTICULATIONS_EN_PLUS = {"Rotor": "Poitrine"}
MATIERES = {
    "bois": {"hex": "#8A6240", "matiere": "bois"},
    "poutre": {"hex": "#4E3726", "matiere": "bois", "force": .8},
    "meule": {"hex": "#B9AA8E", "matiere": "pierre", "force": .7},
    "rainure": {"hex": "#7D715D", "matiere": "pierre", "force": .5},
    "toile": {"hex": "#EADFC4", "matiere": "tissu"},
    "voile": {"hex": "#DE9A3C", "matiere": "tissu"},
    "ble": {"hex": "#E3B653", "matiere": "plume", "force": .8},
    "fer": {"hex": "#565B66", "matiere": "metal", "force": .7},
    "noir": {"hex": "#2A1D16", "matiere": "bois", "force": .4},
    "lueur": {"hex": "#FFB23E", "matiere": "lueur"},
}
VUE = (26, 6)
CENTRE = (0, 0)
R2 = math.sqrt(2)


def taille(m, role, c, bas, haut, h, axe=(0, 0, 1), avant=(0, -1, 0), e=.14):
    """Bloc à quatre pans chanfreiné, effilé : `bas` et `haut` = (largeur, profondeur), h = hauteur le long de `axe`. 28 triangles."""
    c, a = V(c), V(axe).normalized()
    x = a.cross(V(avant)).normalized()
    S = []
    for t, r in ((-.5, e), (-.5 + e / h, 0), (.5 - e / h, 0), (.5, e)):
        w, p = (bas[i] + (haut[i] - bas[i]) * (t + .5) for i in (0, 1))
        S.append((c + a * h * t, (w / 2 - r) * R2, (p / 2 - r) * R2))
    L(m, S, role, n=4, phase=.5, debut="plat", fin="plat", cote=x, haut=avant)


def latte(m, role, a, b, l, ep, n):
    """Planche droite de `a` à `b`, large de l, épaisse de ep, tournée vers `n`. 12 triangles."""
    a, b = V(a), V(b)
    c = (b - a).cross(V(n)).normalized() * l / 2
    m.plaque(role, [a - c, b - c, b + c, a + c], ep, normale=n)


def aile(m, base, d, cote, n, lg, dechire=False):
    """Aile de moulin : bras, treillis débordant d'un côté, voile tendue et rongée au bout."""
    b, d, c, n = V(base), V(d).normalized(), V(cote).normalized(), V(n).normalized()
    p = lambda u, v, w=0: b + d * lg * u + c * v + n * w
    tube(m, "poutre", [p(0, 0), p(1, 0)], [.24, .17], n=4, debut="plat", fin="plat", cote=c)
    # voile en deux panneaux, le second déchiré
    m.plaque("voile", [p(.24, .1), p(.58, .1), p(.6, 1.42), p(.24, 1.42)], .1, normale=n)
    bout = [p(.62, .1), p(.97, .1), p(.86, .55), p(.98, .8), p(.84, 1.05), p(.93, 1.42), p(.62, 1.42)] if not dechire else \
           [p(.62, .1), p(.97, .1), p(.98, .5), p(.8, .75), p(.88, 1.0), p(.7, 1.15), p(.74, 1.42), p(.62, 1.42)]
    m.plaque("voile", bout, .1, normale=n)
    latte(m, "poutre", p(.2, 1.42), p(1.0, 1.42), .18, .26, n)
    for u in (.23, .42, .61, .8, .98):
        latte(m, "bois", p(u, -.42), p(u, 1.56), .17, .3, n)
    latte(m, "poutre", p(.2, -.38), p(1.0, -.38), .14, .26, n)


def meule(m, c, axe, r, ep, rayons=8, cote=(0, 0, 1)):
    """Meule de pierre : disque épais, œillard de fer, rainures en étoile sur la face."""
    c, a = V(c), V(axe).normalized()
    L(m, [(c - a * ep / 2, r * .92, r * .92), (c - a * ep * .32, r, r), (c + a * ep * .32, r, r), (c + a * ep / 2, r * .92, r * .92)], "meule", n=12, debut="plat", fin="plat", cote=cote)
    u = V(cote)
    u = (u - a * u.dot(a)).normalized()
    w = a.cross(u)
    for k in range(rayons):
        t = k * math.tau / rayons
        o, q = u * math.cos(t) + w * math.sin(t), w * math.cos(t) - u * math.sin(t)
        f = c + a * ep / 2
        m.plaque("rainure", [f + o * r * .34 - q * .06, f + o * r * .34 + q * .06, f + o * r * .84 + q * r * .22 + q * .05, f + o * r * .84 + q * r * .22 - q * .09], .1, normale=a)
    L(m, [(c + a * ep * .4, r * .34, r * .34), (c + a * (ep / 2 + .14), r * .28, r * .28)], "fer", n=6, debut="plat", fin="plat", cote=cote)


def fissure(m, pts, r=.1, vers=(0, 1, 0)):
    d, suite = V(vers).normalized(), []
    for p in pts:
        t = sur_peau(m, V(p) - d * 8, d)
        if t:
            suite.append(t[0] - d * r * .3)
    if len(suite) > 1:
        tube(m, "lueur", suite, [r * .5] + [r] * (len(suite) - 2) + [r * .3], n=4)


def modele(m):
    for n, p in (("Racine", (0, 0, 0)), ("Bassin", (0, 0, 3.5)), ("Poitrine", (0, 0, 4.3)), ("Tete", (0, -.7, 8.5)), ("Rotor", (0, 2.2, 7.4)),
                 ("EpauleG", (2.75, 0, 7.7)), ("CoudeG", (3.9, 0, 5.8)), ("PoingG", (4.2, -.6, 3.9)),
                 ("EpauleD", (-2.75, 0, 7.7)), ("CoudeD", (-3.95, .2, 6.0)), ("PoingD", (-4.35, -1.8, 5.75))):
        m.pivot(n, p)
    for n, p in (("Hanche", (1.2, 0, 3.4)), ("Genou", (1.45, -.05, 2.0)), ("Pied", (1.5, .1, .8))):
        m.pivot2(n, p)

    # ------------------------------------------------------------------ torse : tour de planches fendue en deux
    with m.art("Poitrine"):
        L(m, [((.1, -.1, 4.4), .6, 1.3), ((.05, -.1, 6.2), .85, 1.72), ((0, -.1, 8.5), 1.1, 1.3)], "lueur", n=6, debut="plat", fin="plat")          # le feu dedans
        # deux moitiés à bord cassé : profils décalés pour une fente en dents de scie
        bords = ((4.2, .1, -.2), (5.0, .5, .12), (5.7, .12, -.5), (6.6, .72, .06), (7.3, .3, -.62), (8.0, .95, -.3), (8.75, .85, -.95))
        ext = ((2.0, 1.55), (2.4, 1.95), (2.6, 2.1), (2.72, 2.15), (2.7, 2.08), (2.5, 1.9), (1.9, 1.45))
        for s in (1, -1):
            prof = {}
            for i, ((_, g, d), (x, y)) in enumerate(zip(bords, ext)):
                b = g if s > 0 else d
                q = [(b, -y - .12), (s * x * .62, -y * .94), (s * x, -y * .42), (s * x, y * .42), (s * x * .62, y * .92), (b * .3, y)]
                prof[i] = q if s > 0 else q[::-1]
            L(m, [((0, 0, z), 1, 1) for z, _, _ in bords], "bois", n=6, debut="plat", fin="plat", cote=(1, 0, 0), haut=(0, 1, 0), profils=prof, plans={i: (0, 0, 1) for i in range(7)})
            # lèvre arrachée, plus sombre, le long de la fente
            for i in range(6):
                (z0, g0, d0), (z1, g1, d1) = bords[i], bords[i + 1]
                b0, b1 = (g0, g1) if s > 0 else (d0, d1)
                y0, y1 = ext[i][1] + .14, ext[i + 1][1] + .14
                m.plaque("noir", [(b0, -y0, z0), (b0 + s * .2, -y0 + .02, z0), (b1 + s * .2, -y1 + .02, z1), (b1, -y1, z1)], .22, normale=(0, -1, 0))
        with m.miroir():
            # poutres d'angle, chaînage de pierre au pied
            for x, y, x2, y2 in ((1.9, -1.55, 1.55, -1.25),):
                m.plaque("poutre", [(x - .2, y - .16, 4.5), (x + .2, y - .1, 4.5), (x + .3, y - .3, 6.8), (x2 + .2, y2 - .1, 8.65), (x2 - .2, y2 - .16, 8.65), (x - .1, y - .36, 6.8)], .4, normale=(.35 if y < -1 else 1, -1 if y < -1 else -.35, 0))
            taille(m, "meule", (1.25, -1.5, 4.75), (1.2, .7), (1.35, .8), .8, avant=(.3, -1, 0), e=.12)
            taille(m, "meule", (2.2, -.85, 4.85), (.8, .9), (.95, 1.0), .75, avant=(.9, -.6, 0), e=.12)
        # ferrures qui retiennent la fente
        for z, y, pen, l in ((7.1, -2.3, -.1, 1.55), (5.35, -2.2, .08, 1.15)):
            latte(m, "fer", (-l, y + .1, z - pen * l), (l, y + .1, z + pen * l), .42, .34, (0, -1, 0))
            for s in (-1, 1):
                m.bloc("meule", (s * (l - .25), y - .1, z + s * pen * l), (.15, .15, .15), n=4, k=1)
        for a in ([(.85, 0, 6.55), (1.3, 0, 6.3), (1.45, 0, 5.75), (2.0, 0, 5.6)], [(-.6, 0, 5.75), (-1.05, 0, 6.0), (-1.2, 0, 6.45), (-1.8, 0, 6.5)]):
            fissure(m, a, .09)
        # essieu du dos
        L(m, [((0, 1.5, 7.4), .95, .95), ((0, 2.25, 7.4), .7, .7)], "poutre", n=8, debut="plat", fin="plat", cote=(1, 0, 0))
        taille(m, "bois", (0, 1.75, 5.6), (1.9, .6), (2.3, .7), 2.0, avant=(0, 1, 0), e=.12)
        for x in (-.55, 0, .55):
            latte(m, "poutre", (x, 2.05, 4.85), (x, 2.12, 6.5), .16, .2, (0, 1, 0))

    # ------------------------------------------------------------------ roue du dos : trois ailes, un moignon
    with m.art("Rotor"):
        L(m, [((0, 2.1, 7.4), .75, .75), ((0, 2.95, 7.4), .75, .75), ((0, 3.25, 7.4), .4, .4)], "fer", n=8, debut="plat", fin="plat", cote=(1, 0, 0))
        m.bloc("lueur", (0, 3.25, 7.4), (.26, .2, .26), n=6, k=1)
        n = V((0, 1, 0))
        for a in (45, 135, 225):                                                          # depuis +X, sens direct vu de face
            t = math.radians(a - 0) if a == 45 else math.radians(-45) if a == 135 else math.radians(225)
            d = V((math.cos(t), 0, math.sin(t)))
            aile(m, V((0, 2.6, 7.4)) + d * .5, d, V((-d.z, 0, d.x)), n, 5.4, dechire=a == 225)
        d = V((-1, 0, 1)).normalized()
        L(m, [(V((0, 2.6, 7.4)) + d * .5, .25, .25), (V((0, 2.6, 7.4)) + d * 1.75, .21, .21), (V((.12, 2.6, 7.6)) + d * 2.3, 0, 0)], "poutre", n=4, debut="plat", fin="pointe", cote=n)
        m.bloc("lueur", V((0, 2.6, 7.4)) + d * 1.75, (.3, .3, .3), n=4, k=1)

    # ------------------------------------------------------------------ tête : bille de bois sous un grand chapeau, barbe d'épis
    with m.art("Tete"):
        taille(m, "bois", (0, -1.05, 9.25), (1.7, 1.5), (2.0, 1.7), 1.9, e=.2)
        with m.miroir():
            m.plaque("noir", [(.14, -1.95, 9.2), (.5, -1.95, 9.0), (.98, -1.88, 9.18), (1.0, -1.86, 9.66), (.2, -1.95, 9.5)], .16, normale=(0, -1, 0))
            m.plaque("lueur", [(.26, -2.05, 9.24), (.52, -2.05, 9.12), (.86, -2.0, 9.26), (.88, -2.0, 9.48), (.3, -2.05, 9.36)], .12, normale=(0, -1, 0))
            # sourcils de farine, en broussaille
            L(m, [((.08, -2.08, 9.42), .2, .22), ((.62, -2.2, 9.72), .27, .26), ((1.3, -1.95, 9.98), .06, .05)], "toile", n=5, debut="plat", fin="plat", cote=(0, 1, 0))
            taille(m, "bois", (.8, -1.75, 8.78), (.6, .5), (.7, .55), .5, axe=(.2, .1, 1), e=.1)                              # pommette
            # barbe : trois gerbes d'épis de chaque côté, bouts vers le bas
            for x, y, z, dx, lg, l in ((.3, -2.0, 8.62, .05, 1.25, .33), (.8, -1.86, 8.7, .3, 1.45, .32), (1.15, -1.4, 8.85, .6, 1.3, .3)):
                b = V((x, y, z))
                L(m, [(b, l * .7, .2), (b + V((dx * .45, -.28, -lg * .45)), l, .26), (b + V((dx * .8, -.16, -lg * .8)), l * .7, .2), (b + V((dx, .02, -lg)), 0, 0)], "ble", n=5, debut="plat", fin="pointe")
            # moustache d'épis
            L(m, [((.03, -2.2, 8.86), .22, .2), ((.65, -2.24, 8.66), .24, .2), ((1.45, -2.0, 8.8), 0, 0)], "ble", n=5, debut="plat", fin="pointe", cote=(0, 1, 0))
        taille(m, "bois", (0, -2.2, 9.12), (.62, .66), (.4, .4), .8, axe=(0, .22, 1), e=.12)                                 # gros nez
        # chapeau : bord large et mou, calotte de toile pliée vers l'arrière, ruban
        L(m, [((0, -.95, 10.0), 2.2, 2.1), ((0, -.95, 10.12), 2.5, 2.35), ((0, -.9, 10.3), 2.3, 2.2), ((0, -.85, 10.38), 1.5, 1.45)], "toile", n=10, phase=.5, debut="plat", fin="plat", cote=(1, 0, 0),
          haut=(0, -1, 0), plans={0: (.05, .16, 1), 1: (.05, .16, 1), 2: (.05, .16, 1), 3: (.05, .16, 1)})
        L(m, [((0, -.85, 10.2), 1.46, 1.42), ((0, -.8, 10.75), 1.4, 1.34)], "voile", n=10, phase=.5, debut="plat", fin="plat", cote=(1, 0, 0), haut=(0, -1, 0))
        L(m, [((0, -.8, 10.6), 1.32, 1.26), ((.05, -.6, 11.5), 1.15, 1.05), ((.3, -.1, 12.2), .7, .62), ((.85, .55, 12.3), .36, .34), ((1.35, 1.0, 11.75), 0, 0)], "toile", n=8, phase=.5, debut="plat", fin="pointe",
          cote=(1, 0, 0), haut=(0, -1, 0))
        taille(m, "voile", (.55, -1.72, 11.2), (.7, .16), (.6, .16), .7, axe=(-.08, .28, 1), avant=(.3, -1, 0), e=.05)           # pièce cousue
        for k in range(3):                                                                    # trois épis au ruban
            b = V((-1.12, -1.55, 10.45))
            e = V((-.45 + k * .28, -.2, 1.5 - .15 * k))
            L(m, [(b, .06, .06), (b + e * .5, .07, .07), (b + e * .75, .19, .14), (b + e * 1.15, 0, 0)], "ble", n=4, debut="plat", fin="pointe")
        fissure(m, [(.75, 0, 9.1), (.95, 0, 8.85), (.7, 0, 8.65), (.9, 0, 8.45)], .07)

    # ------------------------------------------------------------------ bassin : trémie qui verse le grain
    with m.art("Bassin"):
        L(m, [((0, 0, 2.9), 1.3, 1.05), ((0, 0, 3.6), 1.75, 1.4), ((0, 0, 4.45), 1.85, 1.45)], "poutre", n=8, phase=.5, debut="plat", fin="plat")
        L(m, [((0, 0, 3.95), 2.02, 1.62), ((0, 0, 4.35), 2.02, 1.62)], "fer", n=8, phase=.5, debut="plat", fin="plat")
        taille(m, "bois", (0, -1.75, 3.75), (.8, .7), (1.8, 1.25), 1.35, axe=(0, -.16, 1), e=.1)
        taille(m, "poutre", (0, -1.86, 4.36), (1.95, 1.4), (1.95, 1.4), .26, axe=(0, -.16, 1), e=.06)
        m.bloc("ble", (0, -1.9, 4.45), (.75, .5, .3), n=7, k=2, axe=(0, 0, 1))
        L(m, [((0, -1.7, 3.15), .26, .22), ((0, -1.75, 2.4), .2, .16), ((.05, -1.72, 1.75), 0, 0)], "ble", n=5, debut="plat", fin="pointe")
        with m.miroir():
            m.plaque("toile", [(.75, -1.32, 3.95), (1.75, -.9, 3.95), (1.95, -1.05, 2.3), (1.6, -1.3, 2.55), (1.25, -1.35, 2.05), (.85, -1.5, 2.4)], .16, normale=(.4, -1, .1))

    # ------------------------------------------------------------------ bras
    def bras_bois(s, E, C, P):
        c = "G" if s > 0 else "D"
        E, C, P = V(E), V(C), V(P)
        a = (P - C).normalized()
        with m.art("Epaule" + c):
            L(m, [(E - (C - E) * .15, .7, .7), (C, .56, .56)], "poutre", n=6, debut="plat", fin="plat")
            taille(m, "bois", E + V((s * .45, 0, .2)), (1.9, 2.3), (1.4, 1.7), 1.3, axe=(s * .55, 0, 1), e=.22)
            taille(m, "fer", E + V((s * .25, 0, -.38)), (1.98, 2.4), (1.98, 2.4), .28, axe=(s * .55, 0, 1), e=.06)
            taille(m, "toile", E + V((s * .72, -.05, .78)), (1.5, 1.6), (1.0, 1.1), .3, axe=(s * .55, 0, 1), e=.1)            # farine
        with m.art("Coude" + c):
            L(m, [(C - a * .3, .62, .62), (C + a * .5, .95, .95), (P, .8, .8)], "bois", n=8, debut="plat", fin="plat")
            for k, r in ((.45, 1.04), ((P - C).length - .4, .94)):
                L(m, [(C + a * (k - .13), r, r), (C + a * (k + .13), r, r)], "fer", n=8, debut="plat", fin="plat")

    P = V((4.2, -.6, 3.9))
    bras_bois(1, (2.75, 0, 7.7), (3.9, 0, 5.8), P)
    with m.art("PoingG"):                                                                     # la meule, tenue par son œillard
        taille(m, "poutre", P + V((-.1, -.1, -.45)), (1.1, 1.1), (1.2, 1.2), 1.0, e=.14)
        meule(m, P + V((.35, -.25, -1.2)), (1, -.42, .12), 1.85, 1.05)
        for k in range(3):
            taille(m, "bois", P + V((.72 + k * .02, -.95 + k * .5, -.35)), (.42, .4), (.42, .5), 1.0, axe=(-.5, .1, 1), avant=(1, 0, 0), e=.09)

    C, P = V((-3.95, .2, 6.0)), V((-4.35, -1.8, 5.75))
    bras_bois(-1, (-2.75, 0, 7.7), C, P)
    with m.art("PoingD"):                                                                     # l'aile arrachée, tenue comme une lame
        h = V((-.1, -.1, 1)).normalized()
        H = P + V((0, -.55, 0))
        taille(m, "poutre", P + V((0, -.2, 0)), (1.25, 1.1), (1.25, 1.1), 1.35, axe=h, e=.14)
        for k in range(3):
            taille(m, "bois", H + V((0, -.38, 0)) + h * (k - 1) * .46, (1.15, .55), (1.15, .55), .4, axe=h, e=.07)
        L(m, [(H - h * 2.9, .1, .1), (H - h * 2.6, .24, .24), (H + h * .9, .25, .25)], "poutre", n=4, debut="plat", fin="plat")
        L(m, [(H - h * 1.2, .33, .33), (H - h * .85, .33, .33)], "fer", n=6, debut="plat", fin="plat")
        m.bloc("lueur", H - h * 2.95, (.18, .18, .18), n=4, k=1)
        aile(m, H + h * .4, h, V((-1, .25, 0)), V((.25, 1, 0)), 5.6, dechire=True)
        L(m, [(H + h * 5.8, .4, .2), (H + h * 6.2, .5, .16), (H + h * 7.4, 0, 0)], "fer", n=4, debut="plat", fin="pointe", cote=(1, 0, 0))    # fer de lame

    # ------------------------------------------------------------------ jambes de poutres, sabots de pierre
    with m.miroir():
        with m.art("HancheG"):
            L(m, [((1.2, 0, 3.6), .75, .8), ((1.45, -.05, 1.95), .66, .7)], "poutre", n=6, debut="plat", fin="plat")
            taille(m, "bois", (1.6, -.55, 2.75), (1.05, .45), (1.2, .55), 1.1, axe=(-.15, .12, 1), e=.12)
        with m.art("GenouG"):
            L(m, [((1.45, -.05, 2.2), .7, .75), ((1.5, .05, 1.4), .92, .96), ((1.5, .1, .6), .82, .88)], "bois", n=8, debut="plat", fin="plat")
            L(m, [((1.49, .04, 1.3), 1.0, 1.04), ((1.5, .06, 1.02), .98, 1.02)], "fer", n=8, debut="plat", fin="plat")
            taille(m, "meule", (1.5, -.82, 1.95), (.75, .4), (.9, .45), .75, axe=(0, -.12, 1), e=.12)
        with m.art("PiedG"):
            taille(m, "meule", (1.6, -.25, .42), (2.0, 2.7), (1.6, 2.1), .84, axe=(0, .08, 1), e=.16)
            taille(m, "rainure", (1.6, -.3, .12), (2.15, 2.9), (2.05, 2.8), .24, e=.06)


THEME = "sable"
COULEURS_EFFET = ((238, 160, 52), (234, 223, 196))
JEU = {"m1": "lame", "allure": "lourd", "cone": {"variante": "tourbillon", "effet": "repousse"}, "charge": {"variante": "ruee", "effet": "etourdit"}}
