"""32 · Thalassor (boss) : dragon marin dressé sur ses anneaux, collerette de nageoires, bois de corail, perle au front, trident d'or."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "leviathan_couronne", "BipedeBestial", 13, 12500, "boss"
ARTICULATIONS_EN_PLUS = {}
MATIERES = {
    "dos": {"hex": "#0B4D6E", "matiere": "ecaille"}, "peau": {"hex": "#14808E", "matiere": "ecaille"},
    "ventre": {"hex": "#8FD6C4", "matiere": "peau"}, "turquoise": {"hex": "#48D6C2", "matiere": "plume"},
    "corail": {"hex": "#FF6B6B", "matiere": "peau"}, "or": {"hex": "#E0B444", "matiere": "metal"},
    "brassard": {"hex": "#41607C", "matiere": "metal"}, "blanc": {"hex": "#D8F2EA", "matiere": "peau"},
    "perle": {"hex": "#B4C4F4", "matiere": "lueur"}, "oeil": {"hex": "#7CFFE6", "matiere": "lueur"},
    "sombre": {"hex": "#062133", "matiere": "peau"}, "bouche": {"hex": "#8A2F48", "matiere": "peau"},
    "ivoire": {"hex": "#F4F1DE", "matiere": "os"},
}
Z = V((0, 0, 1))


def anneaux(m, pts, art, devant, k=4, plaques=True):
    """Tronçon de corps : écailles sarcelle, plastrons clairs vers `devant`."""
    q = courbe(pts, k=k)
    with m.art(art):
        for i in range(len(q) - 1):
            a, b = V(q[i][0]), V(q[i + 1][0])
            ra, rb = q[i][1], q[i + 1][1]
            d = (b - a).normalized()
            v = devant(a.lerp(b, .5))
            v = (v - d * v.dot(d)).normalized()
            lat = d.cross(v).normalized()
            L(m, [(a - d * ra * .12, ra * .99, ra * .99), (b + d * rb * .12, rb * .98, rb * .98)], "dos" if i % 3 == 0 else "peau", n=12, debut="rien", fin="rien", cote=lat)
            if plaques:
                c, r = a.lerp(b, .5), (ra + rb) * .5
                tube(m, "ventre", [c + (lat * math.sin(t) + v * math.cos(t)) * r * .97 for t in (-1.15, -.6, 0, .6, 1.15)], [r * .06, r * .17, r * .2, r * .17, r * .06], n=6, cote=d)
            if i % 2 == 0:
                for t in (-1.9, 1.9):
                    o = lat * math.sin(t) + v * math.cos(t)
                    meche(m, "dos", a + o * ra * .93, d + o * .2, ra * .6, ra * .25, .08, n=4)


def voile(m, a, b, c, d, role="turquoise"):
    m.plaque(role, [a, b, c, d], .08)


def nageoire(m, racine, pointes, nerf="dos"):
    """Membrane festonnée tendue entre des rayons."""
    o = V(racine)
    P = [V(p) for p in pointes]
    for i in range(len(P) - 1):
        mi = o.lerp(P[i].lerp(P[i + 1], .5), .72)
        m.plaque("turquoise", [o, P[i], mi, P[i + 1]], .09)
    for p in P:
        tube(m, nerf, [o, o.lerp(p, .6), p], [.17, .11, .02], n=5)


def modele(m):
    m.pivot("Racine", (0, .4, 3.2))
    m.pivot("Bassin", (0, .4, 3.4))
    m.pivot("Poitrine", (0, .2, 5.0))
    m.pivot("Cou", (0, .1, 7.5))
    m.pivot("Tete", (0, -.1, 8.3))
    m.pivot("Machoire", (0, -.5, 8.7))
    m.pivot2("Hanche", (.8, .2, 3.0))
    m.pivot2("Genou", (.9, .2, 2.0))
    m.pivot2("Pied", (1.0, .2, .8))
    # anneaux au sol : du buste, un tour complet, puis la queue relevée à gauche du monstre
    anneaux(m, [((0, .1, 4.9), 1.2), ((0, -.35, 3.6), 1.3), ((-.4, -.7, 2.3), 1.3), ((-2.0, -.6, 1.3), 1.25), ((-2.7, .9, 1.05), 1.1)], "Bassin",
            lambda p: V((0, -1, .35)) if p.z > 1.8 else V((p.x, p.y - .5, .5)))
    anneaux(m, [((-2.7, .9, 1.05), 1.1), ((-1.5, 2.3, 1.0), 1.05), ((.6, 2.4, .95), 1.0), ((2.4, 1.2, .95), 1.0), ((2.5, -.8, 1.0), 1.0),
                ((.9, -1.9, .85), .85), ((-1.2, -2.0, .65), .62)], "Bassin", lambda p: V((p.x, p.y - .3, .6)), k=3)
    anneaux(m, [((-1.2, -2.0, .65), .62), ((-2.6, -1.3, .45), .4), ((-3.2, -.1, .4), .2)], "Bassin", lambda p: V((p.x, p.y, .7)), k=3, plaques=False)
    anneaux(m, [((2.0, 1.4, 1.0), .95), ((3.5, 1.2, 1.5), .7), ((4.1, .6, 2.7), .48), ((3.9, .3, 3.7), .3), ((4.2, .2, 4.4), .16)], "Bassin",
            lambda p: V((0, -1, 0)), k=3, plaques=False)
    with m.art("Bassin"):
        nageoire(m, (4.2, .2, 4.3), [(3.7, .2, 6.0), (4.8, .2, 5.9), (5.6, .2, 5.0), (5.5, .2, 3.9)])
        for x, y, z in ((-2.6, 1.1, 2.0), (-1.1, 2.4, 1.85), (.8, 2.4, 1.8), (2.3, 1.3, 1.8)):
            meche(m, "turquoise", (x, y, z), (x * .25, y * .25, 1), 1.1, .42, .12, n=4)
    # buste : pectoraux en plaques
    with m.art("Poitrine"):
        L(m, [((0, .1, 4.6), 1.18, 1.0), ((0, .1, 5.8), 1.3, 1.02), ((0, .05, 6.9), 1.75, 1.15), ((0, .1, 7.6), 1.3, .9), ((0, .05, 8.0), .7, .6)],
          lambda f: "ventre" if f.p.y < -.75 and abs(f.p.x) < .75 else ("dos" if f.p.y > .5 else "peau"), n=14, debut="rien", exposant=.9)
        for i, z in enumerate((4.75, 5.3, 5.85, 6.35)):
            tube(m, "ventre", [(-.95, -.55, z + .08), (-.5, -1.0, z), (0, -1.12, z - .05), (.5, -1.0, z), (.95, -.55, z + .08)], [.07, .24, .28, .24, .07], n=6, cote=(0, 0, 1))
        with m.miroir():
            L(m, [((.05, -.95, 7.05), .1, .38), ((.65, -1.08, 7.05), .16, .55), ((1.35, -.65, 7.2), .1, .3)], "ventre", n=8, cote=(0, 1, 0))
            nageoire(m, (1.3, .2, 7.55), [(2.2, .5, 8.6), (2.6, .6, 8.0), (2.5, .5, 7.3)])
        for z, h in ((7.6, 1.0), (6.6, 1.1), (5.6, .9), (4.7, .7)):
            m.plaque("turquoise", [(0, .9, z - .4), (0, 1.0, z + .35), (0, 1.3 + h, z + .5), (0, 1.1 + h * .5, z - .15)], .13, normale=(1, 0, 0))
    # bras palmés à brassards ; le droit (-X) tient le trident
    for c, e, k, p in (("G", (1.6, 0, 7.05), (2.65, .05, 5.95), (3.05, -.85, 5.35)), ("D", (-1.6, 0, 7.05), (-2.75, -.1, 5.95), (-3.0, -1.2, 6.1))):
        bras(m, c, e, k, p, (.56, .42, .34), ("peau", "peau"))
        with m.art("Coude" + c):
            a, b = V(k).lerp(V(p), .35), V(k).lerp(V(p), .92)
            tube(m, "brassard", [a, a.lerp(b, .5), b], [.52, .48, .46], n=10)
            u = (b - a).normalized()
            for q in (a, b):
                tube(m, "blanc", [q - u * .07, q + u * .07], .55, n=10)
            s = 1 if c == "G" else -1
            m.plaque("turquoise", [V(k), V(k) + V((s * .9, .5, .25)), V(k) + V((s * .6, .35, -.4)), V(k).lerp(V(p), .4)], .08)
        with m.art("Epaule" + c):
            s = 1 if c == "G" else -1
            for dz in (0, -.35):
                meche(m, "dos", (e[0], e[1], e[2] + .25 + dz), (s * .9, .15, .15 + dz), 1.0, .42, .16, n=4)
    with m.art("MainG"):
        main_ouverte(m, "peau", (3.05, -.88, 5.33), (.15, -.7, -.55), (.3, 0, 1), .55, ongles="blanc", ecart=1.1)
    with m.art("MainD"):
        x, y = -3.05, -1.45
        poing(m, "peau", (x, y, 6.15), (0, 0, 1), (0, -1, 0), .5)
        tube(m, "or", [(x, y, .6), (x, y, 6), (x, y, 10.6)], .17, n=8)
        for z in (.9, 4.6, 5.3, 7.1, 9.9, 10.5):
            revolution(m, "or", [(.18, -.14), (.32, 0), (.18, .14)], n=10, centre=(x, y, z))
        m.crocs("or", [V((x, y, .65))], (0, 0, -1), .65, .25)
        tube(m, "or", [(x - 1.0, y, 11.55), (x - .85, y, 10.9), (x, y, 10.65), (x + .85, y, 10.9), (x + 1.0, y, 11.55)], [.13, .18, .24, .18, .13], n=8, cote=(0, 1, 0))
        for dx, h in ((-1.0, 11.5), (0, 10.6), (1.0, 11.5)):
            b = V((x + dx, y, h))
            top = 13.0 if dx == 0 else 12.6
            tube(m, "or", [b, V((b.x, y, top - .55))], [.14, .12], n=7)
            m.plaque("or", [(b.x - .38, y, top - .8), (b.x, y, top), (b.x + .38, y, top - .8), (b.x, y, top - .55)], .18, normale=(0, 1, 0))
        m.bloc("oeil", (x, y - .2, 10.65), (.2, .14, .2), n=7)
    # tête de dragon
    crane = [((0, .45, 9.45), 1.0, .9), ((0, -.35, 9.8), 1.5, 1.08), ((0, -1.2, 9.55), 1.18, .75), ((0, -1.95, 9.15), .86, .52), ((0, -2.55, 9.05), .55, .36)]
    menton = [((0, .1, 8.55), .95, .5), ((0, -.8, 8.45), .95, .4), ((0, -1.65, 8.45), .68, .29), ((0, -2.3, 8.5), .36, .18)]
    gueule(m, crane, menton, (0, -.3, 8.75), .34, lambda f: "bouche" if f.h < -.55 and f.p.y > -2.3 else ("ventre" if f.p.z < 9.0 and f.p.y < -1.3 else ("dos" if f.h > .6 and f.p.y > -.5 else "peau")),
           lambda f: "bouche" if f.h > .35 else "ventre", dents_haut=[(.55, .9, .26), (.68, .9, .24), (.8, .88, .4), (.92, .7, .2)],
           dents_bas=[(.55, .88, .22), (.68, .88, .2), (.82, .86, .36)], r_dent=.1, n=14)
    with m.art("Poitrine"):
        L(m, [((0, .15, 7.8), .85, .75), ((0, .1, 8.6), .7, .65), ((0, .2, 9.3), .65, .6)], lambda f: "ventre" if f.p.y < -.3 else "peau", n=10, debut="rien", fin="rien")
    with m.art("Tete"):
        with m.miroir():
            p, n = sur_peau(m, (4, -1.85, 9.85), (-1, .22, -.05))
            nn = (n + V((0, -1.1, 0))).normalized()
            m.oeil(p + n * .1, nn, .66, .5, incl=.28, iris="oeil", contour="sombre", pupille="sombre", reflet="ivoire")
            # arcade froncée, narine, barbillons
            tube(m, "dos", [(.22, p.y - .42, p.z + .18), (p.x, p.y - .12, p.z + .55), (p.x + .5, p.y + .5, p.z + .75)], [.14, .25, .08], n=7)
            m.bloc("dos", (.34, -2.55, 9.38), (.2, .2, .16), n=7)
            m.bloc("sombre", (.34, -2.73, 9.42), (.08, .06, .07), n=5)
            tube(m, "turquoise", [(.45, -2.45, 9.0), (1.15, -2.55, 8.8), (1.5, -2.1, 8.1), (1.45, -1.9, 7.3), (1.7, -1.8, 6.95)], [.14, .16, .13, .08, .02], n=6)
            for i, (y, z, lg) in enumerate(((-.7, 8.75, 1.0), (-.25, 8.55, .85))):
                meche(m, "turquoise", (1.05, y, z), (.75, .25, -.45), lg, .32, .12, n=4)
            # collerette : grandes nageoires rayonnantes
            nageoire(m, (1.15, .15, 9.8), [(2.3, .5, 11.5), (3.25, .65, 10.7), (3.5, .75, 9.55), (3.0, .7, 8.5), (2.1, .55, 7.95)])
            # bois de corail
            tube(m, "corail", [(.6, -.3, 10.65), (1.0, -.25, 11.45), (1.55, -.15, 12.0), (1.55, -.1, 12.75)], [.3, .25, .2, .12], n=7)
            tube(m, "corail", [(1.05, -.25, 11.45), (.75, -.3, 12.05), (.8, -.3, 12.5)], [.18, .15, .09], n=6)
            tube(m, "corail", [(1.5, -.15, 11.95), (2.15, -.15, 12.2), (2.35, -.15, 12.65)], [.17, .13, .08], n=6)
            tube(m, "corail", [(.9, -.28, 11.2), (1.6, -.45, 11.3), (1.9, -.5, 11.6)], [.16, .12, .07], n=6)
        for y, z, h in ((-.1, 10.7, .7), (.55, 10.35, .9), (1.05, 9.6, .9)):
            m.plaque("turquoise", [(0, y - .45, z - .15), (0, y + .25, z - .15), (0, y + .85, z + h)], .12, normale=(1, 0, 0))
        # perle géante enchâssée dans le front
        c, a = V((0, -1.42, 10.62)), V((0, -.85, .5)).normalized()
        revolution(m, ["dos", "brassard"], [(.68, -.25), (.62, .05), (.48, .15)], n=14, centre=c, axe=a)
        m.bloc("perle", c + a * .32, (.45, .45, .45), n=14, bruit=0)
    with m.art("Machoire"):
        for x, lg in ((-.25, .55), (0, .8), (.25, .55)):
            meche(m, "turquoise", (x, -1.9 + abs(x), 8.0), (x * .5, -.15, -1), lg, .17, .1, n=4)


THEME = "eau"
COULEURS_EFFET = ((92, 242, 214), (184, 216, 255))
JEU = {"m1": "lame", "allure": "glissant", "cone": {"variante": "jet", "effet": "repousse"}, "charge": {"variante": "plongeon"}}
