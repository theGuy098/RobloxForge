"""14 · Scaphandrier noyé (élite) : casque de cuivre à flamme spectrale, ancre rouillée, tentacules à la place des jambes."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "scaphandrier_noye", "Massif", 8, 6700, "elite"
ARTICULATIONS_EN_PLUS = {}
MATIERES = {
    "cuivre": {"hex": "#A8742F", "matiere": "metal"}, "cuivre_sombre": {"hex": "#73491F", "matiere": "metal"},
    "toile": {"hex": "#3E5F5A", "matiere": "tissu"}, "piece": {"hex": "#587A68", "matiere": "tissu"},
    "cuir": {"hex": "#5A4632", "matiere": "cuir"}, "fond": {"hex": "#1C2B33", "matiere": "metal"},
    "fer": {"hex": "#45505A", "matiere": "metal"}, "rouille": {"hex": "#7A4A33", "matiere": "metal"},
    "coquille": {"hex": "#C9D6C4", "matiere": "os"}, "spectre": {"hex": "#59D9B4", "matiere": "cristal"},
    "ventouse": {"hex": "#C9F5E2", "matiere": "peau"}, "flamme": {"hex": "#7CFFD2", "matiere": "lueur"},
    "flamme_claire": {"hex": "#E0FFF4", "matiere": "lueur"},
}
Z = V((0, 0, 1))


def anneau(m, role, c, rx, ry, r, nb=12, n=4):
    tube(m, role, [V(c) + V((math.cos(k / nb * math.tau) * rx, math.sin(k / nb * math.tau) * ry, 0)) for k in range(nb + 1)], r, n=n)


def rivet(m, p, r=.11, role="cuivre"):
    m.bloc(role, p, (r, r, r), n=5, k=1)


def hublot(m, c, a, r, flamme=True):
    c, a = V(c), V(a).normalized()
    u = a.orthogonal().normalized() if abs(a.z) > .9 else Z.cross(a).normalized()
    v = a.cross(u)
    revolution(m, ["cuivre_sombre", "cuivre", "cuivre"], [(r * 1.28, -.3), (r * 1.3, .14), (r * 1.05, .24), (r, .08)], n=10, centre=c, axe=a)
    revolution(m, "fond", [(r, .08), (0, .09)], n=10, centre=c, axe=a)
    for k in range(6):
        t = (k + .5) / 6 * math.tau
        rivet(m, c + (u * math.cos(t) + v * math.sin(t)) * r * 1.17 + a * .2, .07, "cuivre_sombre")
    if flamme:
        for dx, dz, s, role in ((0, -.1, .48, "flamme"), (-.22, -.22, .28, "flamme"), (.24, -.15, .3, "flamme"), (0, -.18, .24, "flamme_claire")):
            p = c + u * dx * r * 2 + v * dz * r + a * (.12 if role == "flamme" else .17)
            tube(m, role, [p - v * s * r, p, p + v * s * r * 1.7 + u * dx * r * .4], [.02, s * r * .7, .01], n=5)
    for d in (-.36, .36):
        q = math.sqrt(1 - d * d) * r
        tube(m, "cuivre", [c + u * d * r - v * q + a * .2, c + u * d * r + a * .32, c + u * d * r + v * q + a * .2], .055, n=4)
        tube(m, "cuivre", [c + v * d * r - u * q + a * .2, c + v * d * r + a * .32, c + v * d * r + u * q + a * .2], .055, n=4)


def tentacule(m, pts, arts, r=.36):
    s = courbe([(p, 0, 0) for p in pts], k=2)
    pts = [V(q[0]) for q in s]
    n = len(pts)
    ray = [r * (1 - i / (n - 1)) ** .7 + .04 for i in range(n)]
    for a, (i0, i1) in zip(arts, ((0, n // 3), (n // 3, 2 * n // 3), (2 * n // 3, n - 1))):
        with m.art(a):
            tube(m, "spectre", pts[i0:i1 + 1], ray[i0:i1 + 1], n=5)
            for i in range(i0, i1, 3):
                o = V((pts[i].x, pts[i].y - .2, 0)).normalized()
                p = pts[i] + o * ray[i] * .92
                revolution(m, "ventouse", [(ray[i] * .42, -.03), (ray[i] * .3, .05), (0, .02)], n=4, centre=p, axe=o)
    with m.art(arts[-1]):
        m.bloc("flamme", pts[-1], (.09, .09, .09))


def modele(m):
    m.pivot("Racine", (0, 0, 2.6))
    m.pivot("Bassin", (0, 0, 2.9))
    m.pivot("Poitrine", (0, 0, 3.6))
    m.pivot("Tete", (0, 0, 5.3))
    m.pivot2("Hanche", (.6, -.1, 2.7))
    m.pivot2("Genou", (.95, -.35, 1.7))
    m.pivot2("Pied", (1.15, -.45, .8))
    with m.miroir():
        tentacule(m, [(.5, -.35, 2.9), (.65, -.7, 2.0), (.45, -.95, 1.15), (.75, -1.15, .5), (1.15, -1.25, .5), (1.2, -1.15, .95)], ("HancheG", "GenouG", "PiedG"), .38)
        tentacule(m, [(.85, 0, 2.9), (1.35, -.15, 2.1), (1.35, -.2, 1.2), (1.7, -.3, .4), (2.15, -.35, .35), (2.2, -.3, .95)], ("HancheG", "GenouG", "PiedG"), .36)
        tentacule(m, [(.45, .5, 2.9), (.8, .85, 2.0), (.6, 1.0, 1.1), (.9, 1.2, .25), (1.4, 1.25, .1), (1.6, 1.2, .55)], ("Bassin", "Bassin", "Bassin"), .34)
    with m.art("Bassin"):
        L(m, [((0, 0, 3.4), 1.12, .82), ((0, 0, 2.9), .98, .74), ((0, 0, 2.55), .7, .55)], "toile", n=12, debut="rien")
        anneau(m, "cuir", (0, 0, 3.15), 1.16, .9, .17, nb=10, n=4)
        boite(m, "cuivre", (0, -.98, 3.15), (.55, .14, .42))
        with m.miroir():
            boite(m, "cuir", (.72, -.83, 2.9), (.45, .32, .55))
            boite(m, "cuivre_sombre", (.72, -1.02, 3.02), (.14, .08, .14))
    with m.art("Poitrine"):
        L(m, [((0, 0, 3.2), 1.08, .8), ((0, 0, 3.75), 1.22, .9), ((0, 0, 4.45), 1.55, 1.05), ((0, 0, 4.95), 1.25, .9)], "toile", n=14, exposant=.85, debut="rien")
        for z, rx, ry in ((3.55, 1.19, .89), (3.95, 1.34, .97)):
            anneau(m, "toile", (0, 0, z), rx, ry, .07, nb=10, n=3)
        with m.miroir():
            tube(m, "cuir", [(.95, -.68, 4.95), (.55, -1.03, 4.45), (-.05, -1.02, 3.75), (-.55, -.9, 3.3)], .13, n=6)
            boite(m, "piece", (.85, -.95, 3.95), (.4, .12, .4))
        boite(m, "cuivre", (0, -1.12, 4.1), (.34, .12, .34))
        # col : plaque de cuivre à dix gros rivets
        revolution(m, ["cuivre_sombre", "cuivre", "cuivre", "cuivre"], [(1.85, 4.6), (1.9, 4.75), (1.45, 5.15), (1.0, 5.4), (.8, 5.35)], n=16)
        for k in range(10):
            t = (k + .5) / 10 * math.tau
            rivet(m, (math.cos(t) * 1.64, math.sin(t) * 1.64, 5.0), .14, "cuivre_sombre")
        # réservoirs de cuivre sanglés de cuir
        with m.miroir():
            revolution(m, ["cuivre_sombre", "cuivre", "cuivre", "cuivre", "cuivre_sombre"], [(0, 3.3), (.42, 3.45), (.45, 3.7), (.45, 5.4), (.36, 5.75), (0, 5.95)], n=9, centre=(.52, 1.55, 0))
            for z in (3.9, 5.0):
                anneau(m, "cuir", (.52, 1.55, z), .48, .48, .08, nb=8, n=4)
            tube(m, "cuivre_sombre", [(.52, 1.55, 5.85), (.52, 1.55, 6.25), (.3, 1.4, 6.45)], .1, n=6)
            m.bloc("cuivre", (.52, 1.55, 6.28), (.18, .18, .12))
            tube(m, "cuir", [(.3, 1.4, 6.45), (.7, 1.0, 6.75), (.8, .5, 6.6)], .12, n=6)
    with m.art("Tete"):
        c = V((0, 0, 6.55))
        revolution(m, ["cuivre"] * 8, [(.95, -1.3), (1.2, -1.05), (1.42, -.45), (1.45, .15), (1.3, .7), (.95, 1.12), (.5, 1.35), (0, 1.42)], n=14, centre=c)
        anneau(m, "cuivre_sombre", (0, 0, 5.45), 1.2, 1.2, .14, nb=14)
        hublot(m, (0, -1.36, 6.55), (0, -1, 0), .68)
        hublot(m, (1.36, -.1, 6.6), (1, -.08, 0), .46)
        hublot(m, (-1.36, -.1, 6.6), (-1, -.08, 0), .46)
        hublot(m, (0, -.12, 7.88), (0, -.1, 1), .34, flamme=False)
        for k in range(8):
            t = (k + .5) / 8 * math.tau
            rivet(m, (math.cos(t) * 1.2, math.sin(t) * 1.2, 5.55), .09)
    # bras à manches gonflées, gros gants
    for s, c_ in ((1, "G"), (-1, "D")):
        e, k, p = (s * 1.55, 0, 4.5), (s * 2.25, -.1, 3.75), (s * 2.4, -.75, 3.25)
        bras(m, c_, e, k, p, (.55, .45, .42), ("toile", "toile"))
        m.pivot("Poing" + c_, p)
        with m.art("Coude" + c_):
            tube(m, "cuir", [V(k).lerp(V(p), .6), V(p)], [.52, .5], n=10)
        with m.art("Epaule" + c_):
            boite(m, "piece", (s * 2.0, -.55, 4.2), (.42, .2, .42))
    with m.art("PoingG"):
        poing(m, "cuir", (2.45, -.95, 3.1), (1, 0, 0), (0, -1, -.3), .5)
    with m.art("PoingD"):
        poing(m, "cuir", (-2.45, -.95, 3.1), (.25, 0, 1), (0, -1, -.3), .5)
        # ancre tenue à droite
        haut, bas = V((-2.0, -.95, 4.3)), V((-3.2, -.95, .75))
        d = (haut - bas).normalized()
        lat = V((d.z, 0, -d.x))
        tube(m, "rouille", [bas, bas.lerp(haut, .5), haut], [.22, .18, .17], n=8)
        revolution(m, "rouille", [(.2, -.08), (.4, 0), (.2, .08), (.2, -.08)], n=12, centre=haut + d * .3, axe=(0, 1, 0))
        tube(m, "rouille", [haut - d * .2 + lat * .85, haut - d * .2 - lat * .85], .14, n=7)
        for s in (-1, 1):
            tube(m, "rouille", [bas, bas + lat * s * .75 + d * .1, bas + lat * s * 1.2 + d * .65], [.24, .2, .14], n=7)
            t = bas + lat * s * 1.2 + d * .65
            m.plaque("rouille", [t + lat * s * .38 - d * .15, t + d * .6, t - lat * s * .32 + d * .05], .18)
        for i, q in enumerate((bas + lat * .2, bas + d * .9, bas - lat * .55 + d * .15, haut - d * 1.1)):
            revolution(m, "coquille", [(.16, -.02), (.11, .1), (0, .16)], n=7, centre=q + V((0, -.2, 0)), axe=(0, -1, .2))
        # chaîne pendante, ancre -> ceinture
        a, b = haut + d * .3, V((-.8, -1.3, 2.75))
        for i in range(7):
            f = i / 6
            p = a.lerp(b, f) - Z * 1.7 * f * (1 - f) + V((0, -.35 * f * (1 - f) * 4, 0))
            av = a.lerp(b, f + .06) - Z * 1.7 * (f + .06) * (.94 - f) - (a.lerp(b, f) - Z * 1.7 * f * (1 - f))
            t = av.normalized()
            u = t.orthogonal().normalized()
            w = t.cross(u)
            q = u if i % 2 else w
            tube(m, "fer", [p + t * math.cos(j / 6 * math.tau) * .27 + q * math.sin(j / 6 * math.tau) * .14 for j in range(7)], .055, n=4)


THEME = "eau"
COULEURS_EFFET = ((124, 255, 210), (220, 255, 244))
JEU = {"m1": "ecrasement", "allure": "glissant", "cone": {"variante": "attrape", "effet": "etourdit"}, "charge": {"variante": "ruee"}}
