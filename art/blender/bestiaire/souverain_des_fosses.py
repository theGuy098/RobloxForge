"""122 · Abyssarque nérëon (boss) : roi marin titanesque, barbe de tentacules, couronne de corail à perle flottante, trident, monté d'une vague figée."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "souverain_des_fosses", "Bipede", 14.5, 13600, "boss"
ARTICULATIONS_EN_PLUS = {}
MATIERES = {
    "abysse": {"hex": "#0B1B33", "matiere": "tissu"}, "bleu": {"hex": "#17406B", "matiere": "ecaille"},
    "peau": {"hex": "#2E8F9E", "matiere": "peau"}, "violet": {"hex": "#8A5FBF", "matiere": "peau"},
    "or": {"hex": "#E6C36A", "matiere": "metal"}, "nacre": {"hex": "#CBE6E4", "matiere": "os"},
    "ecume": {"hex": "#D9FBF6", "matiere": "peau"}, "eau": {"hex": "#2E8F9E", "matiere": "peau"},
    "lueur": {"hex": "#69FFF0", "matiere": "lueur"}, "sombre": {"hex": "#08142A", "matiere": "peau"},
}
Z = V((0, 0, 1))


def volute(m, a, haut, largeur, sens=1):
    """Crête de vague enroulée : pied en `a` (angle, rayon), monte puis retombe vers l'extérieur, ourlet d'écume."""
    ang, R = a
    o = V((math.cos(ang), math.sin(ang), 0))
    t = V((-math.sin(ang), math.cos(ang), 0)) * sens
    P = [o * R * .8 + Z * .3, o * R + Z * haut * .65, o * (R + .25) + t * .35 + Z * haut, o * (R + 1.0) + t * .6 + Z * haut * .92,
         o * (R + 1.2) + t * .7 + Z * haut * .65, o * (R + .8) + t * .7 + Z * haut * .62]
    q = courbe([(p, largeur * k, largeur * .5 * k) for p, k in zip(P, (1.0, .85, .6, .42, .25, .06))], k=2)
    L(m, q, lambda f: "eau" if f.h > -.2 or f.t > .45 else "bleu", n=8, cote=t)
    tube(m, "ecume", [V(s[0]) + o * s[2] * .8 + Z * s[2] * .5 for s in q[2:]], [.06, .14, .22, .24, .22, .2, .17, .13, .08], n=5)
    for i in (5, 7, 9):
        m.bloc("ecume", V(q[i][0]) + t * q[i][1] * .8 + o * .15, (.2, .2, .2), n=5)


def tentacule(m, pts, r, role="bleu"):
    q = courbe([(p, a) for p, a in zip(pts, r)], k=3)
    L(m, [(c, a, a) for c, a in q], lambda f: role if f.t < .7 else "violet", n=8)
    for i in range(2, len(q) - 2, 2):
        m.bloc("violet", V(q[i][0]) + V((0, -q[i][1] * .9, 0)), (q[i][1] * .38,) * 3, n=5)


def modele(m):
    m.pivot("Racine", (0, 0, 3.0))
    m.pivot("Bassin", (0, 0, 3.4))
    m.pivot("Poitrine", (0, 0, 5.2))
    m.pivot("Cou", (0, 0, 8.6))
    m.pivot("Tete", (0, -.1, 9.2))
    m.pivot2("Hanche", (1.0, 0, 3.0))
    m.pivot2("Genou", (1.1, 0, 2.0))
    m.pivot2("Pied", (1.2, 0, .8))
    # la vague figée : socle d'eau qui porte le roi, volutes à écume tout autour
    with m.art("Bassin"):
        revolution(m, ["abysse", "bleu", "bleu", "eau", "bleu", "bleu"], [(0, 0), (3.6, 0), (3.5, .6), (2.5, 1.3), (2.25, 1.9), (1.8, 3.2), (0, 4.4)], n=20)
        for k in range(9):
            a = -math.pi / 2 + (k + .5) / 9 * math.tau
            devant = math.sin(a) < -.6
            volute(m, (a, 3.0), 2.3 if devant else (3.9 if k % 2 else 3.2), 1.2)
        for k in range(12):
            a = k / 12 * math.tau
            m.bloc("ecume", (math.cos(a) * 3.55, math.sin(a) * 3.55, .25), (.5, .5, .28), n=6)
        for s in (1, -1):
            tube(m, "lueur", [(s * .3, -2.55, 1.0), (s * 1.1, -2.2, 1.7), (s * 1.8, -1.4, 2.1), (s * 2.1, -.3, 2.8)], [.03, .1, .1, .02], n=4)
        L(m, [((0, 0, 3.3), 1.75, 1.25), ((0, 0, 4.4), 1.45, 1.05), ((0, 0, 5.3), 1.55, 1.05)], "bleu", n=14, debut="rien", fin="rien")
        tube(m, "or", [(math.cos(k / 18 * math.tau) * 1.62, math.sin(k / 18 * math.tau) * 1.18, 4.75) for k in range(19)], .24, n=6)
        m.bloc("lueur", (0, -1.33, 4.75), (.34, .2, .34), n=8)
    # torse titanesque, cuirasse de nacre lisérée d'or
    with m.art("Poitrine"):
        L(m, [((0, 0, 5.0), 1.5, 1.02), ((0, 0, 6.2), 1.85, 1.2), ((0, -.05, 7.5), 2.55, 1.45), ((0, 0, 8.4), 2.0, 1.15), ((0, 0, 9.0), 1.0, .8)],
          "peau", n=16, debut="rien", exposant=.9)
        with m.miroir():
            L(m, [((.08, -1.22, 7.45), .18, .55), ((.95, -1.45, 7.45), .3, .85), ((2.0, -.95, 7.7), .2, .5)], "nacre", n=10, cote=(0, 1, 0))
            tube(m, "or", [(.08, -1.45, 6.85), (1.0, -1.72, 6.6), (2.05, -1.05, 7.15), (2.35, -.6, 8.1)], [.1, .13, .12, .08], n=6)
        for i, z in enumerate((5.45, 5.95, 6.45)):
            w = 1.2 + .15 * i
            tube(m, "nacre", [(-w, -.75, z + .12), (-w * .5, -1.2 - .08 * i, z), (0, -1.3 - .08 * i, z - .08), (w * .5, -1.2 - .08 * i, z), (w, -.75, z + .12)], [.08, .24, .27, .24, .08], n=6, cote=(0, 0, 1))
        # manteau d'algues en lanières, dans le dos, au ras du corps
        for k in range(9):
            x = (k - 4) * .55
            bas = 2.9 + .35 * (k % 2)
            P = [(x * .65, 1.05, 8.4), (x * .95, 1.55, 7.0), (x * 1.1, 1.6 + .1 * (k % 2), 5.2), (x * 1.2, 1.9, bas)]
            tube(m, "abysse" if k % 2 else "peau", P, [.26, .3, .26, .05], n=5, cote=(0, 1, 0))
            if k % 3 == 1:
                m.bloc("nacre", (x * 1.05, 1.9, 6.0), (.22, .14, .22), n=6)
    # bras et épaulières de coquillage ; le droit (-X) tient le trident
    for c, e, k, p in (("G", (2.4, 0, 8.0), (3.6, .0, 6.45), (3.75, -.95, 5.3)), ("D", (-2.4, 0, 8.0), (-3.8, -.1, 6.5), (-3.95, -1.25, 6.85))):
        s = 1 if c == "G" else -1
        bras(m, c, e, k, p, (.82, .62, .48), ("peau", "peau"))
        with m.art("Epaule" + c):
            cen = V((s * 2.65, 0, 8.35))
            revolution(m, ["or", "nacre", "nacre"], [(1.15, -.25), (1.1, .05), (.7, .6), (0, .8)], n=10, centre=cen, axe=(s * .5, 0, 1))
            for i in range(3):
                b = cen + V((s * (.2 + .4 * i), 0, .7 - .25 * i))
                tube(m, "violet", [b, b + V((s * .3, 0, .65)), b + V((s * .7, 0, 1.0))], [.2, .13, .03], n=5)
        with m.art("Coude" + c):
            for t in (.45, .68, .9):
                a = V(k).lerp(V(p), t)
                u = (V(p) - V(k)).normalized()
                revolution(m, "or" if t != .68 else "nacre", [(.55, -.18), (.72, 0), (.55, .18)], n=10, centre=a, axe=u)
            m.plaque("violet", [V(k), V(k) + V((s * 1.0, .6, .3)), V(k) + V((s * .55, .4, -.55)), V(k).lerp(V(p), .45)], .12)
    with m.art("MainG"):
        main_ouverte(m, "peau", (3.75, -.98, 5.28), (.15, -.65, -.65), (.4, 0, 1), .78, ongles="nacre", ecart=1.15)
    with m.art("MainD"):
        x, y = -4.0, -1.6
        poing(m, "peau", (x, y, 6.9), (0, 0, 1), (0, -1, 0), .7)
        tube(m, "or", [(x, y, 1.6), (x, y, 7), (x, y, 11.7)], .23, n=8)
        for z in (1.9, 5.9, 8.0, 9.8, 11.5):
            revolution(m, "or", [(.24, -.18), (.44, 0), (.24, .18)], n=10, centre=(x, y, z))
        m.crocs("or", [V((x, y, 1.65))], (0, 0, -1), .8, .32)
        tube(m, "or", [(x - 1.25, y, 12.8), (x - 1.05, y, 12.05), (x, y, 11.75), (x + 1.05, y, 12.05), (x + 1.25, y, 12.8)], [.18, .25, .34, .25, .18], n=8, cote=(0, 1, 0))
        for dx, top in ((-1.25, 14.3), (0, 14.8), (1.25, 14.3)):
            base = 11.75 if dx == 0 else 12.75
            tube(m, "or", [(x + dx, y, base), (x + dx, y, top - .7)], [.2, .17], n=7)
            m.plaque("or", [(x + dx - .48, y, top - 1.0), (x + dx, y, top), (x + dx + .48, y, top - 1.0), (x + dx, y, top - .65)], .24, normale=(0, 1, 0))
        for z in (8.6, 9.2, 10.4, 11.0):
            m.bloc("lueur", (x, y - .23, z), (.11, .07, .2), n=5)
        m.bloc("lueur", (x, y - .3, 12.0), (.28, .2, .28), n=7)
    # tête : visage sévère, yeux de lumière, sourcils de corail
    with m.art("Poitrine"):
        L(m, [((0, 0, 8.6), 1.0, .9), ((0, -.1, 9.6), .85, .8)], "peau", n=10, debut="rien", fin="rien")
    with m.art("Tete"):
        L(m, [((0, .1, 9.2), .95, .85), ((0, -.1, 9.8), 1.45, 1.2), ((0, -.1, 10.6), 1.55, 1.3), ((0, -.05, 11.35), 1.35, 1.15), ((0, 0, 11.75), .8, .7)],
          "peau", n=16, cote=(1, 0, 0), exposant=.85)
        L(m, [((0, -1.28, 10.75), .24, .2), ((0, -1.55, 10.25), .32, .28), ((0, -1.68, 9.98), .38, .24)], "peau", n=8)
        with m.miroir():
            p, n = sur_peau(m, (.66, -4, 10.62), (0, 1, 0))
            nn = (n + V((0, -1.4, 0))).normalized()
            m.oeil(p + n * .08, nn, .48, .27, incl=.34, iris="lueur", contour="sombre", pupille="sombre", reflet="ecume")
            tube(m, "violet", [(.14, -1.52, 10.82), (.6, -1.6, 11.12), (1.15, -1.25, 11.38), (1.65, -.6, 11.6)], [.19, .27, .2, .05], n=7)
            tube(m, "violet", [(.75, -1.45, 11.2), (.95, -1.55, 11.55), (.9, -1.45, 11.8)], [.11, .08, .03], n=5)
            # moustaches et oreilles en nageoires
            tentacule(m, [(.2, -1.7, 9.85), (.85, -1.85, 9.6), (1.35, -1.6, 8.9), (1.5, -1.7, 8.2), (1.85, -1.75, 8.0)], [.26, .3, .22, .14, .05], "violet")
            o = V((1.4, 0, 10.45))
            P = [V((2.6, .3, 11.5)), V((2.85, .35, 10.5)), V((2.5, .3, 9.6))]
            for i in range(2):
                m.plaque("violet", [o, P[i], o.lerp(P[i].lerp(P[i + 1], .5), .75), P[i + 1]], .12)
            for q in P:
                tube(m, "peau", [o, q], [.2, .04], n=5)
        # barbe : neuf tentacules serrés contre le poitrail
        for k, (x, lg, r) in enumerate(((0, 3.6, .42), (.38, 3.0, .36), (-.38, 3.2, .36), (.75, 3.4, .34), (-.75, 2.9, .34), (1.08, 2.3, .3), (-1.08, 2.5, .3), (.2, 2.4, .34), (-.2, 2.2, .34))):
            y0 = -1.45 + abs(x) * .35 - (.12 if k > 6 else 0)
            tentacule(m, [(x * .8, y0 + .25, 9.75), (x, y0 - .35, 9.0), (x * 1.15, y0 - .45, 9.6 - lg * .6), (x * 1.3 + .2 * (-1) ** k, y0 - .4, 9.6 - lg * .88),
                          (x * 1.3 + .55 * (-1) ** k, y0 - .6, 9.6 - lg * .86)], [r, r * 1.05, r * .7, r * .42, r * .12], "bleu" if k % 2 == 0 else "violet")
        # couronne : cercle d'or et branches de corail
        tube(m, "or", [(math.cos(k / 18 * math.tau) * 1.36, -.05 + math.sin(k / 18 * math.tau) * 1.16, 11.6) for k in range(19)], .24, n=6)
        for k in range(8):
            a = -math.pi / 2 + (k + .5) / 8 * math.tau
            o = V((math.cos(a), math.sin(a), 0))
            b = V((o.x * 1.36, -.05 + o.y * 1.16, 11.65))
            h = 1.9 if k in (0, 7) else (1.5 if k in (1, 6) else 1.25)
            role = "or" if k % 2 == 0 else "violet"
            tube(m, role, [b, b + o * .35 + Z * h * .55, b + o * .3 + Z * h], [.25, .17, .06], n=6)
            t = V((-o.y, o.x, 0))
            tube(m, role, [b + o * .3 + Z * h * .45, b + o * .55 + t * .35 + Z * h * .7], [.13, .05], n=5)
        m.bloc("lueur", (0, -1.42, 11.6), (.26, .16, .26), n=8)
        # perle géante flottante qui commande la marée
        m.bloc("lueur", (0, -.15, 13.7), (.72, .72, .72), n=16, bruit=0)


THEME = "eau"
COULEURS_EFFET = ((105, 255, 240), (138, 95, 191))
JEU = {"m1": "lame", "allure": "glissant", "cone": {"variante": "attrape", "effet": "attire"}, "charge": {"variante": "plongeon"}}
