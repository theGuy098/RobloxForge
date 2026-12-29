"""Souvenir du Premier Forgeron (boss, docs/monstres/boss) : spectre lié à sa première enclume, d'où il sort comme une fumée. Capuche,
couronne rompue, barbe pâle, foyer allumé dans la poitrine, marteau géant et pince tenant un lingot, halo doré à trois orbes."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "souvenir_du_premier_forgeron", "Flottant", 13, 5000, "boss"
ARTICULATIONS_EN_PLUS = {"Halo": "Corps", "AnneauBas": "Corps"}
CENTRE = (0, .2)
VUE = (24, 6)
MATIERES = {
    "indigo": {"hex": "#3A2B66", "matiere": "tissu"},
    "violet": {"hex": "#5E4A9C", "matiere": "tissu"},
    "vide": {"hex": "#181028", "matiere": "cuir"},
    "peau_spectre": {"hex": "#8E7FC6", "matiere": "peau"},
    "barbe": {"hex": "#D9D0F2", "matiere": "poil"},
    "or": {"hex": "#EDB94C", "matiere": "metal"},
    "acier": {"hex": "#565478", "matiere": "metal"},
    "bois": {"hex": "#6B4A3C", "matiere": "bois"},
    "lueur": {"hex": "#FFF6D0", "matiere": "lueur"},
    "lueur_braise": {"hex": "#FFB43C", "matiere": "lueur"},
}


def pan(m, role, haut, bas, larg, normale):
    """Lambeau de brume : large en haut, une seule pointe recourbée en bas."""
    a, b, n = V(haut), V(bas), V(normale).normalized()
    t = (b - a).cross(n).normalized() * larg
    c = a.lerp(b, .55)
    m.plaque(role, [a - t * .8, a + t * .8, c + t, b + t * .25, b, c - t * .7], .12, normale=n)


def anneau(m, role, c, axe, r, large, epais, n=20):
    """Anneau plat à section carrée."""
    revolution(m, role, [(r - large, -epais), (r, -epais), (r, epais), (r - large, epais), (r - large, -epais)], n=n, axe=axe, centre=c)


def doigts(m, p, axe, vers, r, s):
    """Poing fermé autour d'un manche d'axe `axe` ; `vers` = côté où passent les doigts."""
    p, a, d = V(p), V(axe).normalized(), V(vers).normalized()
    q = a.cross(d).normalized() * s
    for i in range(4):
        o = p + a * (i - 1.5) * .27
        L(m, [(o - q * r + d * .02, .15, .15), (o + d * r * .95 - q * r * .35, .16, .16), (o + d * r * .75 + q * r * .75, .13, .13)], "peau_spectre", n=4, phase=.5, cote=a)


def modele(m):
    for n, p in (("Racine", (0, .2, 0)), ("Corps", (0, .2, 3.9)), ("Tete", (0, .1, 6.55)), ("Halo", (0, 1.5, 7.75)), ("AnneauBas", (.12, .3, 2.95))):
        m.pivot(n, p)
    m.pivot2("Bras", (1.6, .1, 6.0))

    with m.art("Corps"):
        # ---------------------------------------------------------- enclume : elle le retient dans ce monde
        boite(m, "acier", (0, .2, .27), (3.0, 1.9, .54), biseau=.2)
        L(m, [((0, .2, .5), 1.15, .72), ((0, .2, .85), .72, .5), ((0, .2, 1.2), 1.05, .66)], "acier", n=8, exposant=.5, phase=.5, debut="rien", fin="rien", cote=(1, 0, 0))
        boite(m, "acier", (-.1, .2, 1.5), (3.1, 1.55, .7), biseau=.14)
        L(m, [((1.35, .2, 1.52), .62, .3), ((2.1, .2, 1.58), .42, .24), ((2.95, .2, 1.72), .06, .06)], "acier", n=8, debut="rien", fin="pointe", cote=(0, 1, 0))
        boite(m, "or", (-.1, .2, 1.72), (3.2, 1.65, .13), biseau=.2)
        for x in (-1.15, 1.15):
            boite(m, "or", (x, .2, .3), (.3, 2.0, .3), biseau=.2)
        m.plaque("lueur_braise", [(-.42, -.62, 1.4), (-.1, -.62, 1.62), (.22, -.62, 1.4), (-.1, -.62, 1.18)], .12, normale=(0, -1, 0))

        # ---------------------------------------------------------- traîne de fumée puis torse massif
        L(m, courbe([((-.35, .25, 1.72), .42, .3), ((.28, .4, 2.35), .5, .42), ((.32, .38, 3.05), .82, .66), ((0, .2, 3.85), 1.12, .86), ((0, .15, 4.35), 1.05, .82),
                     ((0, .15, 5.3), 1.5, 1.05), ((0, .15, 6.05), 1.68, 1.0), ((0, .15, 6.6), .85, .7)], k=2),
          lambda f: "violet" if f.t < .16 else "indigo", n=10, cote=(1, 0, 0), debut="rien")
        for k in range(9):
            a = (k + .5) / 9 * math.tau
            o = V((math.cos(a), math.sin(a), 0))
            pan(m, "violet" if k % 2 else "indigo", (o.x * .98, .2 + o.y * .74, 4.0), (.2 + o.x * 1.55, .3 + o.y * 1.25, 2.55 + .35 * (k % 3)), .5, o)
        # ceinture et boucle
        L(m, [((0, .18, 3.95), 1.22, .98), ((0, .18, 4.25), 1.18, .95)], "or", n=10, debut="plat", fin="plat", cote=(1, 0, 0))
        # tablier de cuir et foyer voûté dans la poitrine
        arche = lambda r, y, z0=4.5: [(-r, y, z0), (r, y, z0), (r, y, 5.05), (r * .72, y, 5.05 + r * .7), (0, y, 5.05 + r), (-r * .72, y, 5.05 + r * .7), (-r, y, 5.05)]
        m.plaque("or", arche(.78, -1.0, 4.36), .5, normale=(0, -1, 0))
        m.plaque("vide", arche(.6, -1.28), .1, normale=(0, -1, 0))
        m.plaque("lueur_braise", [(-.52, -1.36, 4.54), (.52, -1.36, 4.54), (.5, -1.36, 4.8), (.33, -1.36, 5.12), (.18, -1.36, 4.9), (.02, -1.36, 5.42), (-.16, -1.36, 4.95), (-.34, -1.36, 5.2), (-.5, -1.36, 4.78)], .1, normale=(0, -1, 0))
        m.plaque("lueur", [(-.26, -1.43, 4.56), (.28, -1.43, 4.56), (.16, -1.43, 4.76), (.02, -1.43, 5.05), (-.12, -1.43, 4.78)], .08, normale=(0, -1, 0))
        for x in (-.3, 0, .3):
            tube(m, "acier", [(x, -1.47, 4.46), (x, -1.47, 4.82)], .05, n=4)
        # pan de tablier, sous la ceinture
        m.plaque("violet", [(-.62, -.92, 3.98), (.62, -.92, 3.98), (.7, -1.15, 3.2), (0, -1.2, 2.75), (-.7, -1.15, 3.2)], .14, normale=(0, -1, .2))
        m.plaque("or", [(-.3, -1.17, 3.45), (0, -1.12, 3.75), (.3, -1.17, 3.45), (0, -1.2, 3.12)], .16, normale=(0, -1, .2))
        # bretelles du tablier croisées dans le dos, volutes de fumée sur l'enclume
        for s in (-1, 1):
            tube(m, "bois", [(s * 1.0, .95, 4.2), (s * .35, 1.24, 5.0), (s * -.35, 1.24, 5.5)], [.13, .13, .13], n=5)
            m.corne("violet", [(s * .5 - .3, .2, 1.7), (s * 1.05 - .3, .1, 2.05), (s * 1.2 - .3, 0, 2.55), (s * .85 - .3, 0, 2.75)], .26, n=5)
        m.plaque("or", [(-.3, 1.3, 5.22), (0, 1.3, 5.6), (.3, 1.3, 5.22), (0, 1.3, 4.84)], .2, normale=(0, 1, 0))
        # camail de la capuche
        for k in range(8):
            a = (k + .5) / 8 * math.tau
            o = V((math.cos(a), math.sin(a), 0))
            if o.y < -.8:
                continue
            pan(m, "violet", (o.x * .8, .15 + o.y * .65, 6.72), (o.x * 1.75, .15 + o.y * 1.22, 5.3), .62, o + V((0, 0, .5)))

    with m.art("AnneauBas"):
        axe = V((.22, -.2, 1)).normalized()
        anneau(m, "or", (.12, .3, 2.95), axe, 1.95, .17, .09, n=16)

    # -------------------------------------------------------------- halo : grand anneau gradué, trois orbes
    with m.art("Halo"):
        c = V((0, 1.5, 7.75))
        anneau(m, "or", c, (0, 1, 0), 2.1, .22, .1, n=20)
        for k in range(12):
            a = k / 12 * math.tau
            o = V((math.sin(a), 0, math.cos(a)))
            if k % 4:
                t = V((o.z, 0, -o.x)) * .07
                m.plaque("or", [c + o * 1.72 - t, c + o * 1.72 + t, c + o * 1.95 + t, c + o * 1.95 - t], .12, normale=(0, -1, 0))
            else:
                m.bloc("lueur", c + o * 2.0, (.36, .36, .36), n=7)
                anneau(m, "or", c + o * 2.0, (o.x, 0, o.z), .46, .1, .07, n=7)

    # -------------------------------------------------------------- tête : capuche, vieux visage, couronne rompue
    with m.art("Tete"):
        L(m, courbe([((0, -.62, 7.45), .92, 1.0), ((0, .05, 7.55), 1.14, 1.2), ((0, .65, 7.45), .9, .95), ((0, 1.25, 7.0), .22, .26)], k=2), "indigo", n=12, cote=(1, 0, 0), debut="plat")
        ov = [(math.cos(k / 12 * math.tau), math.sin(k / 12 * math.tau)) for k in range(12)]
        m.plaque("vide", [(x * .8, -.66, 7.42 + z * .86) for x, z in ov], .08, normale=(0, -1, 0))
        bord = [V((x * .92, -.72 - max(0, z) * .3, 7.45 + z * 1.0)) for x, z in ov]
        # ourlet d'un seul tenant (anneaux posés à la main : pas de couture)
        cb = V((0, -.72, 7.45))
        S5 = []
        for q in bord:
            e = V((q.x, 0, q.z - cb.z)).normalized()
            S5.append([q + e * .2 * math.cos(t / 5 * math.tau) + V((0, -.2, 0)) * math.sin(t / 5 * math.tau) for t in range(5)])
        for i in range(12):
            j = (i + 1) % 12
            for t in range(5):
                q = [S5[i][t], S5[i][(t + 1) % 5], S5[j][(t + 1) % 5], S5[j][t]]
                o = (bord[i] + bord[j]) / 2
                face(m, "violet", q[:3], sum(q, V()) / 4 - o)
                face(m, "violet", [q[0], q[2], q[3]], sum(q, V()) / 4 - o)
        # visage : front lourd, nez, pommettes
        L(m, [((0, -.6, 7.72), .52, .4), ((0, -.86, 7.5), .42, .42), ((0, -.86, 7.1), .5, .4)], "peau_spectre", n=8, cote=(1, 0, 0))
        L(m, [((0, -1.12, 7.68), .1, .1), ((0, -1.4, 7.22), .19, .16), ((0, -1.2, 7.1), .16, .1)], "peau_spectre", n=6, cote=(1, 0, 0))
        with m.miroir():
            m.plaque("vide", [(.1, -1.16, 7.36), (.14, -1.16, 7.62), (.6, -1.1, 7.66), (.66, -1.08, 7.42), (.4, -1.14, 7.28)], .2, normale=(.12, -1, 0))
            m.plaque("lueur", [(.17, -1.3, 7.42), (.19, -1.3, 7.55), (.55, -1.24, 7.56), (.57, -1.24, 7.46), (.38, -1.27, 7.36)], .08, normale=(.12, -1, 0))
            # sourcils broussailleux, froncés vers le nez
            L(m, [((.08, -1.32, 7.62), .13, .1), ((.42, -1.32, 7.8), .16, .13), ((.86, -1.1, 7.82), .04, .04)], "barbe", n=5, cote=(0, 1, 0))
            # moustache
            L(m, [((.04, -1.38, 7.02), .12, .13), ((.42, -1.36, 6.95), .17, .15), ((.82, -1.18, 6.62), .03, .03)], "barbe", n=6, cote=(0, 1, 0))
            # deux tresses de barbe, cerclées d'or
            L(m, [((.36, -.95, 6.95), .36, .3), ((.42, -1.25, 6.5), .34, .28), ((.4, -1.4, 6.08), .2, .18)], "barbe", n=7, cote=(1, 0, 0))
            L(m, [((.4, -1.4, 6.12), .24, .22), ((.4, -1.42, 5.94), .24, .22)], "or", n=7, debut="plat", fin="plat", cote=(1, 0, 0))
            L(m, [((.4, -1.42, 5.96), .19, .17), ((.44, -1.45, 5.72), .2, .17), ((.5, -1.42, 5.42), .02, .02)], "barbe", n=6, cote=(1, 0, 0))
            L(m, [((.72, -.8, 7.15), .18, .22), ((.78, -1.0, 6.65), .2, .2), ((.72, -1.15, 6.2), .02, .02)], "barbe", n=5, cote=(1, 0, 0))
        # couronne : bandeau ouvert devant, là où siégeait le joyau
        cc, na = V((0, .1, 8.42)), 10
        def pt(a, r, z):
            return cc + V((math.sin(a) * r, -math.cos(a) * r * .96, z + .14 * math.cos(a)))
        a0, a1 = .3, math.tau - .3
        A = [a0 + (a1 - a0) * i / na for i in range(na + 1)]
        coupe = lambda a: [pt(a, 1.02, -.2), pt(a, 1.18, -.2), pt(a, 1.2, .2), pt(a, 1.02, .2)]
        faces = []
        for i in range(na):
            P, Q = coupe(A[i]), coupe(A[i + 1])
            o = pt((A[i] + A[i + 1]) / 2, 1.1, 0)
            for k in range(4):
                q = [P[k], P[(k + 1) % 4], Q[(k + 1) % 4], Q[k]]
                face(m, "or", q, sum(q, V()) / 4 - o)
        for a, s in ((a0, -1), (a1, 1)):
            face(m, "or", coupe(a), V((math.cos(a), math.sin(a), 0)) * s)
        for a, h in ((.52, .95), (1.25, .62), (2.0, .75), (2.75, .55)):
            for b in (a, math.tau - a):
                hh = h if b < math.pi or a != .52 else .38       # pointe gauche cassée
                w = .2
                m.plaque("or", [pt(b - w, 1.12, .12), pt(b + w, 1.12, .12), pt(b + w * .8, 1.2, .12 + hh * .5), pt(b, 1.24, .12 + hh), pt(b - w * .8, 1.2, .12 + hh * .5)], .14, normale=(math.sin(b), -math.cos(b), 0))

    # -------------------------------------------------------------- bras : manches larges, avant-bras de forgeron
    for s, cote, k, p in ((1, "G", V((2.65, .05, 4.95)), V((2.35, -1.3, 4.55))), (-1, "D", V((-2.75, .1, 4.95)), V((-2.95, -1.25, 4.75)))):
        with m.art("Bras" + cote):
            e = V((1.6 * s, .12, 6.0))
            L(m, [(e, .62, .6), (e.lerp(k, .5), .62, .58), (k, .5, .5)], "indigo", n=8)
            # épaulière forgée
            L(m, [(e + V((-.25 * s, 0, .32)), .72, .3), (e + V((.3 * s, 0, .22)), .82, .36), (e + V((.72 * s, 0, -.12)), .6, .26)], "acier", n=8, cote=(0, 1, 0), exposant=.8)
            L(m, [(e + V((.66 * s, 0, -.02)), .72, .33), (e + V((.82 * s, 0, -.2)), .68, .31)], "or", n=8, cote=(0, 1, 0), exposant=.8, debut="plat", fin="plat")
            # manche évasée et déchirée, puis avant-bras
            L(m, [(k, .5, .5), (k.lerp(p, .42), .62, .66)], "violet", n=8, fin="plat")
            pan(m, "violet", k.lerp(p, .2) + V((0, 0, -.3)), k + V((.15 * s, .25, -1.5)), .42, (s, 0, 0))
            L(m, [(k.lerp(p, .35), .36, .36), (k.lerp(p, .8), .32, .32)], "peau_spectre", n=7, debut="rien")
            L(m, [(k.lerp(p, .56), .43, .43), (k.lerp(p, .74), .43, .43)], "or", n=8, debut="plat", fin="plat")

    # -------------------------------------------------------------- marteau (main droite)
    with m.art("BrasD"):
        p = V((-2.95, -1.25, 4.75))
        axe = V((-.13, 0, 1)).normalized()
        m.bloc("peau_spectre", p + V((.12, .12, 0)), (.36, .36, .5), n=7)
        doigts(m, p, axe, (0, -1, 0), .36, 1)
        L(m, [(p + V((.3, .1, .25)), .15, .15), (p + V((.12, -.3, .56)), .14, .14), (p + V((-.15, -.3, .6)), .1, .1)], "peau_spectre", n=5)
        tube(m, "bois", [p - axe * 2.3, p + axe * 3.0], .17, n=7)
        m.bloc("or", p - axe * 2.4, (.29, .29, .26), n=7)
        for z in (-1.1, 1.0):
            tube(m, "or", [p + axe * (z - .1), p + axe * (z + .1)], .24, n=7, debut="plat", fin="plat")
        h, x, y = p + axe * 3.1, V((1, 0, .13)).normalized(), V((0, -1, 0))
        boite(m, "acier", h, (1.5, 1.35, 1.35), haut=axe, avant=y, biseau=.1)
        for sx, r in ((-1, .82), (1, .82)):
            L(m, [(h + x * sx * .7, .56, .56), (h + x * sx * 1.05, r, r), (h + x * sx * 1.42, r, r), (h + x * sx * 1.52, r * .84, r * .84)], "acier", n=8, phase=.5, cote=(0, 1, 0), debut="rien", fin="plat")
            L(m, [(h + x * sx * 1.12, r * 1.06, r * 1.06), (h + x * sx * 1.32, r * 1.06, r * 1.06)], "or", n=8, phase=.5, cote=(0, 1, 0), debut="plat", fin="plat")
        # sceau inachevé, gravé des deux côtés
        for sy in (-1, 1):
            f = h + V((0, sy * .7, 0))
            # un losange ouvert, barré d'un trait qui s'arrête en route
            for a, b in (((-.06, .5), (-.46, 0)), ((-.46, 0), (0, -.5)), ((0, -.5), (.46, 0)), ((-.02, -.18), (-.02, .2))):
                A_, B_ = f + x * a[0] + axe * a[1], f + x * b[0] + axe * b[1]
                t = (B_ - A_).normalized().cross(V((0, 1, 0))) * .07
                m.plaque("lueur_braise", [A_ - t, A_ + t, B_ + t, B_ - t], .1, normale=(0, sy, 0))

    # -------------------------------------------------------------- pince et lingot (main gauche)
    with m.art("BrasG"):
        p = V((2.35, -1.3, 4.55))
        d = V((-.32, -.42, -.85)).normalized()
        m.bloc("peau_spectre", p + V((0, .14, .04)), (.38, .36, .42), n=7)
        doigts(m, p, d, (0, -1, .4), .34, -1)
        L(m, [(p + V((-.28, .1, .2)), .15, .15), (p + V((-.3, -.25, .02)), .14, .14), (p + V((-.05, -.42, -.1)), .1, .1)], "peau_spectre", n=5)
        w = d.cross(V((0, -1, 0))).normalized()
        j = p + d * .85
        for s in (-1, 1):
            tube(m, "acier", [p - d * .75 + w * s * .2, p + w * s * .1, j, j + d * .35 - w * s * .3, j + d * .85 - w * s * .2], [.08, .09, .1, .1, .07], n=5)
        m.bloc("or", j, (.17, .17, .17), n=6)
        boite(m, "lueur_braise", j + d * 1.0, (.42, .42, .95), haut=(d + w * .9).normalized(), avant=(0, -1, 0), biseau=.2)


THEME = "lumiere"
COULEURS_EFFET = ((255, 212, 92), (255, 246, 208))
JEU = {"m1": "ecrasement", "allure": "glissant", "cone": {"variante": "rayon", "effet": "brulure"}, "charge": {"variante": "ruee"}}
