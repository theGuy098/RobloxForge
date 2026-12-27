"""Vulkragor (fiche 114) : colosse quadrupède à tête de dragon, l'échine est un volcan, ailes atrophiées en orgues de basalte."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "montagne_eveillee", "Quadrupede", 11.5, 11200, "boss"
ARTICULATIONS_EN_PLUS = {}
MATIERES = {
    "basalte": {"hex": "#2F2325", "matiere": "pierre"},
    "roc": {"hex": "#4B3636", "matiere": "pierre"},
    "clair": {"hex": "#68504A", "matiere": "pierre"},
    "rouille": {"hex": "#7A2B1D", "matiere": "pierre"},
    "lave": {"hex": "#FF5A0A", "matiere": "lueur"},
    "or": {"hex": "#FFC83D", "matiere": "lueur"},
    "os": {"hex": "#C9B8A0", "matiere": "os"},
    "sombre": {"hex": "#160E0F", "matiere": "peau"},
    "bouche": {"hex": "#E8430A", "matiere": "lueur"},
    "ivoire": {"hex": "#E0D2BA", "matiere": "os"},
}


def coulee(m, pts, r=.22, dirn=None, role="lave"):
    """Lave collée à la peau : chaque point est projeté vers l'axe du volcan (ou le long de dirn)."""
    suite = []
    for a, b in zip(pts, pts[1:]):
        for k in range(4):
            q = V(a).lerp(V(b), k / 4)
            d = V(dirn).normalized() if dirn else V((-q.x, .9 - q.y, 0)).normalized()
            t = sur_peau(m, q - d * 8, d)
            if t:
                suite.append(t[0] - d * r * .25)
    if len(suite) > 1:
        tube(m, role, suite, [r * .6] + [r] * (len(suite) - 2) + [r * .35], n=5)


def plaque_roc(m, c, t, haut, role="roc"):
    boite(m, role, c, t, haut=haut, avant=(0, -1, 0), biseau=.22)


def prisme(m, base, direction, h, r, role="basalte", bout="roc"):
    """Colonne de basalte à six pans, coupée en biseau."""
    b, d = V(base), V(direction).normalized()
    revolution(m, [role, role, bout, bout], [(r * 1.05, 0), (r, h * .8), (r * .98, h), (r * .6, h + r * .35), (0, h + r * .4)], n=6, axe=d, centre=b)


def modele(m):
    for nom, p in (("Racine", (0, 0, 0)), ("Bassin", (0, 2.8, 5.0)), ("Colonne", (0, .8, 5.4)), ("Poitrine", (0, -1.4, 5.4)),
                   ("Cou", (0, -3.3, 5.4)), ("Tete", (0, -4.9, 5.3)), ("Machoire", (0, -4.9, 4.7)), ("Queue1", (0, 4.6, 4.4)), ("Queue2", (0, 7.0, 3.0))):
        m.pivot(nom, p)
    # ---------------------------------------------------------------- corps : dos de montagne
    with m.art("Poitrine"):
        L(m, [((0, -3.5, 5.4), 1.9, 1.5), ((0, -2.4, 5.5), 3.5, 2.3), ((0, -.6, 5.6), 3.7, 2.4), ((0, .6, 5.5), 3.2, 2.1)],
          lambda f: "rouille" if f.h < -.55 else "roc", n=11, debut="plat", fin="rond", bruit=.07)
        with m.miroir():
            plaque_roc(m, (2.3, -2.9, 6.6), (2.2, 2.0, 1.3), (.45, -.15, 1), "basalte")
            plaque_roc(m, (3.2, -1.2, 5.8), (1.4, 2.0, 1.8), (.9, 0, .7), "clair")
            m.bloc("basalte", (1.4, -3.3, 4.5), (1.3, .9, 1.1), n=7, bruit=.1)
    with m.art("Colonne"):
        L(m, [((0, -.4, 5.4), 3.1, 2.0), ((0, 1.2, 5.3), 3.3, 2.15), ((0, 2.8, 5.0), 2.9, 1.9)], lambda f: "rouille" if f.h < -.55 else "roc", n=11, debut="rond", fin="rond", bruit=.07)
        # le volcan : cône creux, lèvre déchiquetée, lac de magma qui enfle
        c = (0, .7, 6.0)
        revolution(m, ["roc", "basalte", "roc", "basalte", "clair", "basalte", "rouille", "lave"],
                   [(4.0, 0), (3.2, 1.35), (2.65, 2.4), (2.15, 3.5), (1.9, 4.45), (1.55, 4.6), (1.25, 4.2), (1.05, 3.7), (0, 3.7)], n=13, centre=c)
        revolution(m, ["lave", "lave", "or"], [(1.3, 0), (1.15, .5), (.7, .9), (0, 1.0)], n=11, centre=(0, .7, 9.9))
        for k, (x, y, z, r) in enumerate(((-.5, .4, 10.95, .42), (.45, 1.0, 10.85, .34), (.1, .5, 11.3, .26))):
            m.bloc("or", (x, y, z), (r, r, r), n=6)
        for k in range(9):
            a = (k + .2) / 9 * math.tau
            h = (.85, .5, .65, .95, .45, .75, .55, .9, .6)[k]
            o = V((math.sin(a), -math.cos(a), 0))
            p = V((0, .7, 10.3)) + o * 1.68
            tube(m, "basalte" if k % 2 else "clair", [p - V((0, 0, .5)), p + o * .1 + V((0, 0, h))], [.55, .12], n=5, debut="rien", fin="plat")
        # six coulées le long du cône
        for a, bas, r in ((0.0, 6.9, .34), (.85, 7.4, .25), (-.95, 6.6, .3), (1.85, 6.9, .28), (-2.0, 7.3, .24), (3.1, 6.8, .3)):
            P = lambda da, ray, z: (ray * math.sin(a + da), .7 - ray * math.cos(a + da), z)
            coulee(m, [P(0, 1.8, 10.5), P(.1, 2.2, 9.4), P(-.07, 2.6, 8.4), P(.12, 3.1, 7.6), P(0, 3.6, bas)], r)
        # rochers au pied du cône
        for a, z, r in ((.45, 7.1, .8), (-.5, 7.2, .75), (1.35, 7.0, .9), (-1.45, 6.9, .85), (2.5, 7.0, .8), (-2.6, 7.1, .85)):
            m.bloc("clair" if a > 0 else "roc", (3.0 * math.sin(a), .7 - 3.0 * math.cos(a), z), (r, r, r * .7), n=6, bruit=.12)
    with m.art("Bassin"):
        L(m, [((0, 2.2, 5.0), 2.9, 1.9), ((0, 3.9, 4.8), 2.5, 1.8), ((0, 5.0, 4.5), 1.4, 1.2)], lambda f: "rouille" if f.h < -.55 else "roc", n=10, debut="rond", fin="rond", bruit=.07)
        with m.miroir():
            plaque_roc(m, (2.3, 3.4, 5.9), (1.8, 2.0, 1.2), (.55, .2, 1), "basalte")
        for y, z in ((3.7, 6.6), (4.7, 5.8)):
            m.bloc("clair", (0, y, z), (.9, .7, .6), n=6, bruit=.12)
    # ---------------------------------------------------------------- éboulis : la cuirasse fissurée
    for art, pts in (("Poitrine", ((2.6, -2.6, 7.0), (1.5, -3.0, 7.4), (3.5, -.4, 5.0), (2.9, -2.9, 4.6), (3.4, -2.2, 6.6), (1.0, -3.7, 6.7))),
                     ("Colonne", ((3.2, .2, 5.6), (3.3, 1.6, 6.0), (3.1, 2.3, 4.6), (2.8, 1.1, 6.9), (3.0, .6, 4.2), (2.5, 2.5, 6.6))),
                     ("Bassin", ((2.6, 3.2, 4.3), (2.1, 4.4, 5.6), (1.0, 4.9, 6.0), (2.2, 4.3, 4.0), (1.6, 3.0, 7.0), (.8, 5.6, 5.0)))):
        with m.art(art):
            with m.miroir():
                for i, q in enumerate(pts):
                    r = .5 + .22 * ((i * 7) % 3)
                    m.bloc(("basalte", "clair", "roc")[i % 3], q, (r * .75, r, r * .8), n=7, bruit=.13)
                    if i % 2 == 0:
                        m.corne("basalte", [V(q), V(q) + V((.4, .2, .45)), V(q) + V((.6, .5, .95))], .28, n=5)
    # ---------------------------------------------------------------- fissures
    with m.art("Poitrine"):
        coulee(m, [(-1.2, 0, 6.5), (-.4, 0, 5.7), (-.7, 0, 4.9), (0, 0, 4.2)], .18, (0, 1, 0))
        coulee(m, [(1.6, 0, 5.8), (.9, 0, 5.0), (1.1, 0, 4.4)], .14, (0, 1, 0))
        for s in (-1, 1):
            coulee(m, [(0, -2.6, 6.4), (0, -1.9, 5.4), (0, -2.3, 4.6), (0, -1.5, 3.9)], .17, (-s, 0, 0))
    with m.art("Colonne"):
        for s in (-1, 1):
            coulee(m, [(0, .3, 6.3), (0, 1.0, 5.4), (0, .4, 4.6), (0, 1.3, 3.9)], .16, (-s, 0, 0))
    # ---------------------------------------------------------------- cou et tête de dragon
    with m.art("Cou"):
        L(m, [((0, -2.9, 5.6), 1.9, 1.65), ((0, -4.0, 5.5), 1.45, 1.35), ((0, -5.0, 5.4), 1.25, 1.15)], lambda f: "rouille" if f.h < -.4 else "roc", n=10, debut="rien", fin="rien", bruit=.05)
        for y, z, h in ((-3.4, 7.0, 1.0), (-4.3, 6.75, .8)):
            m.corne("basalte", [(0, y, z - .3), (0, y + .35, z + h * .6), (0, y + .9, z + h)], .5, n=5)
        coulee(m, [(0, -3.0, 6.0), (0, -3.8, 5.2), (0, -4.3, 5.4)], .14, (-1, 0, 0))
        coulee(m, [(0, -3.0, 6.0), (0, -3.8, 5.2), (0, -4.3, 5.4)], .14, (1, 0, 0))
    haut = [((0, -4.3, 5.8), 1.25, 1.05, .7), ((0, -5.3, 5.95), 1.75, 1.2, .7), ((0, -6.5, 5.6), 1.45, .8, .55), ((0, -7.6, 5.4), 1.1, .6, .42), ((0, -8.3, 5.35), .85, .5, .35)]
    bas = [((0, -4.8, 4.75), 1.3, .55), ((0, -5.9, 4.6), 1.5, .62), ((0, -7.0, 4.6), 1.3, .58), ((0, -8.1, 4.65), 1.05, .52)]
    gueule(m, haut, bas, (0, -4.9, 4.95), math.radians(22), lambda f: "clair" if f.h > .55 else "roc" if f.h > -.45 else "bouche",
           lambda f: "bouche" if f.h > .5 else "roc" if f.h > -.4 else "basalte",
           dents_haut=[(.55, .86, .65), (.68, .85, .45), (.8, .85, .55), (.95, .78, .85)], dents_bas=[(.42, .85, .55), (.62, .86, .45), (.93, .8, .95)], r_dent=.22, bruit=.03)
    with m.art("Tete"):
        m.bloc("or", (0, -5.6, 4.85), (.75, .95, .3), n=8)
        for y, z, s in ((-7.95, 5.95, .4), (-7.2, 6.15, .48), (-6.4, 6.5, .55)):
            boite(m, "basalte", (0, y, z), (s * 2.1, .75, .4), haut=(0, -.25, 1), biseau=.16)
        with m.miroir():
            m.bloc("basalte", (.55, -8.45, 5.75), (.3, .28, .24), n=6)
            m.bloc("lave", (.55, -8.7, 5.75), (.14, .1, .1), n=4, k=1)
            face(m, "sombre", [(.28, -6.83, 6.0), (1.62, -6.0, 6.3), (1.62, -6.0, 7.05), (.28, -6.83, 6.5)], (.5, -1, 0))
            face(m, "or", [(.4, -6.92, 6.12), (.95, -6.62, 6.08), (1.5, -6.18, 6.45), (1.48, -6.2, 6.92), (.42, -6.9, 6.45)], (.5, -1, 0))
            face(m, "sombre", [(.82, -6.84, 6.14), (1.0, -6.72, 6.14), (1.02, -6.71, 6.66), (.84, -6.83, 6.6)], (.5, -1, 0))
            tube(m, "basalte", [(.15, -7.1, 6.45), (.9, -6.7, 6.95), (1.85, -5.8, 7.4)], [.28, .46, .26], n=6)
            # grandes cornes de basalte à la pointe incandescente
            pts = [V((1.2, -5.3, 6.8)), V((2.3, -4.8, 7.6)), V((3.0, -4.6, 8.7)), V((3.0, -5.0, 9.8))]
            tube(m, "basalte", pts[:2], [.68, .55], n=6, debut="rien", fin="rien")
            tube(m, "os", pts[1:3], [.55, .36], n=6, debut="rien", fin="rien")
            tube(m, "os", pts[2:], [.36, 0], n=6, debut="rien", fin="pointe")
            for p, d, h, r in (((1.6, -4.9, 5.9), (1, .7, .15), 1.7, .45), ((1.5, -5.0, 5.0), (1, .6, -.35), 1.4, .4)):
                m.corne("basalte", [p, V(p) + V(d).normalized() * h * .55, V(p) + V(d).normalized() * h + V((0, .15, .2))], r, n=5)
            plaque_roc(m, (1.45, -5.5, 5.35), (.7, 1.6, 1.0), (.2, 0, 1), "clair")
    with m.art("Machoire"):
        # mâchoire en enclume : menton massif taillé, défenses
        boite(m, "basalte", (0, -7.55, 3.0), (2.5, 1.7, .75), haut=(0, -.35, 1), biseau=.2)
        with m.miroir():
            m.corne("basalte", [(1.1, -5.8, 3.9), (1.7, -5.4, 3.2), (1.9, -5.1, 2.7)], .35, n=5)
    # ---------------------------------------------------------------- pattes en colonnes
    for nom, p in (("EpauleAv", (3.2, -2.0, 5.2)), ("CoudeAv", (4.3, -2.2, 2.9)), ("PatteAv", (4.4, -2.3, 1.1)),
                   ("HancheAr", (2.8, 3.3, 4.7)), ("GenouAr", (3.9, 3.0, 2.7)), ("PatteAr", (4.0, 3.4, 1.0))):
        m.pivot2(nom, p)
    with m.miroir():
        for haut_, bas_, pied, e, g, p in (("EpauleAvG", "CoudeAvG", "PatteAvG", V((3.2, -2.0, 5.3)), V((4.3, -2.2, 2.9)), V((4.4, -2.3, 1.0))),
                                           ("HancheArG", "GenouArG", "PatteArG", V((2.8, 3.3, 4.8)), V((3.9, 3.0, 2.7)), V((4.0, 3.4, 1.0)))):
            av = haut_.startswith("Ep")
            with m.art(haut_):
                L(m, [(e + V((-.5, 0, .4)), 1.1, 1.2), (e.lerp(g, .35), 1.45 if av else 1.35, 1.55 if av else 1.45), (g, 1.0, 1.05)], "roc", n=8, bruit=.08)
                plaque_roc(m, e + V((.85, -.1, .1)), (1.3, 2.0, 1.7), (.6, 0, 1), "basalte")
            with m.art(bas_):
                m.bloc("lave", g, (1.05, 1.05, .55), n=9, axe=(0, 0, 1))
                L(m, [(g, .95, .95), (g.lerp(p, .5), 1.3, 1.35), (p, 1.15, 1.2)], "basalte", n=7, bruit=.07)
                plaque_roc(m, g.lerp(p, .45) + V((.15, -1.15, 0)), (1.6, .7, 1.4), (0, -.12, 1), "clair")
                coulee(m, [(g.x + .5, 0, g.z - .35), (g.x + .1, 0, g.z - 1.0), (g.x + .55, 0, g.z - 1.6)], .13, (0, 1, 0))
            with m.art(pied):
                boite(m, "roc", (p.x, p.y - .35, .65), (2.6, 2.7, 1.3), biseau=.25)
                for k in (-1, 0, 1):
                    boite(m, "basalte", (p.x + k * .82, p.y - 1.75, .5), (.72, .9, .9), biseau=.2)
                    m.griffe("os", (p.x + k * .82, p.y - 2.1, .58), (k * .12, -1, 0), 1.0, .34, chute=.55)
        # orgues de basalte : ailes atrophiées en colonnes
        with m.art("Poitrine"):
            base = V((2.9, -.9, 6.3))
            tube(m, "roc", [(2.0, -.9, 6.0), (3.3, -.6, 7.0)], [1.1, .9], n=7)
            for dx, dy, h, r, pench in ((0, -.3, 3.2, .52, .35), (.75, .15, 4.2, .56, .5), (1.45, .75, 3.6, .52, .68), (1.95, 1.45, 2.6, .46, .9), (.4, .95, 3.0, .46, .4), (.05, -1.05, 1.9, .42, .3)):
                prisme(m, base + V((dx, dy, -.2)), (pench, .22, 1), h, r)
                m.bloc("lave", base + V((dx * .8, dy, .55)), (r * .8, r * .8, .2), n=5, k=1)
    # ---------------------------------------------------------------- queue et boule de basalte
    voie = [V(p) for p in ((0, 4.6, 4.5), (0, 5.8, 3.9), (0, 7.0, 3.1), (.2, 8.2, 2.4), (.5, 9.2, 2.2))]
    for i in range(4):
        a, b = voie[i], voie[i + 1]
        r = 1.35 - i * .2
        with m.art("Queue1" if i < 2 else "Queue2"):
            L(m, [(a, r, r), (a.lerp(b, .5), r * .98, r * .98), (b + (b - a) * .05, r * .75, r * .75)], "roc" if i % 2 == 0 else "rouille", n=8, bruit=.07)
            m.corne("basalte", [a.lerp(b, .4) + V((0, 0, r * .6)), a.lerp(b, .6) + V((0, 0, r + .5)), a.lerp(b, .95) + V((0, 0, r + .8))], r * .4, n=5)
    with m.art("Queue2"):
        c = V((.7, 10.0, 2.3))
        m.bloc("basalte", c, (1.5, 1.5, 1.4), n=9, bruit=.1, k=4)
        for d in ((1, 0, .2), (-1, 0, .2), (0, 1, .3), (0, .2, 1), (.6, .6, .6), (-.6, .6, .6), (.7, -.2, -.3), (-.7, -.2, -.3)):
            d = V(d).normalized()
            m.corne("basalte", [c + d * 1.0, c + d * 1.75, c + d * 2.25], .48, n=5)
        for s in (-1, 1):
            coulee(m, [(0, 9.3, 2.8), (0, 10.0, 2.1), (0, 10.6, 2.6)], .13, (-s, 0, 0))


THEME = "feu"
JEU = {"m1": "morsure", "allure": "lourd", "cone": {"variante": "souffle", "effet": "brulure"}, "charge": {"variante": "ruee"}}
