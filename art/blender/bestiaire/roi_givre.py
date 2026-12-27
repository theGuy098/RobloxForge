"""Valgrim, roi-givre chevalier (fiche 40, boss) : armure de glace, heaume à visière en T, couronne, loup spectral sur l'épaule, épée de cristal plantée."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "roi_givre", "Bipede", 12, 10000, "boss"
ARTICULATIONS_EN_PLUS = {"Loup": "Poitrine", "Cape": "Poitrine"}
MATIERES = {
    "nuit": {"hex": "#1C2A44", "matiere": "metal"},
    "acier": {"hex": "#5B7FB5", "matiere": "metal"},
    "acier_clair": {"hex": "#8FB0D8", "matiere": "metal"},
    "glace": {"hex": "#BDF1FF", "matiere": "cristal"},
    "glace_vive": {"hex": "#7FD8F5", "matiere": "cristal"},
    "fourrure": {"hex": "#F5F8FF", "matiere": "poil"},
    "or": {"hex": "#C9A24B", "matiere": "metal"},
    "rouge": {"hex": "#7A1F2B", "matiere": "tissu"},
    "cuir": {"hex": "#4A2A26", "matiere": "cuir"},
    "vide": {"hex": "#0E1526", "matiere": "cuir"},
    "neon": {"hex": "#8FF6FF", "matiere": "lueur"},
    "spectre": {"hex": "#8FD8FF", "matiere": "cristal"},
    "spectre_clair": {"hex": "#D8F6FF", "matiere": "cristal"},
}
Z = V((0, 0, 1))


def cristal(m, role, base, direction, L, r, n=5):
    b, d = V(base), V(direction).normalized()
    m.loft([(b - d * L * .12, r * .8, r * .8), (b + d * L * .45, r, r), (b + d * L, 0, 0)], role, n=n, debut="rien", fin="pointe", cote=d.orthogonal().normalized())


def anneau(m, role, z, rx, ry, r, y=0.0, n=12):
    tube(m, role, [(math.sin(t / n * math.tau) * rx, y - math.cos(t / n * math.tau) * ry, z) for t in range(n + 1)], r, n=4, cote=(0, 0, 1), debut="rien", fin="rien")


def disque(m, c, axe, r, gemme=True):
    revolution(m, ["or", "or", "or"], [(0, -.05), (r, 0), (r * .72, .14), (0, .16)], n=10, axe=axe, centre=c)
    if gemme:
        a = V(axe).normalized()
        m.bloc("neon", V(c) + a * .18, (r * .42, r * .3, r * .42), n=6)


def tete(m):
    with m.art("Tete"):
        # heaume : calotte haute, évasée sur la nuque
        L(m, courbe([((0, 0, 7.05), .78, .76), ((0, 0, 7.6), 1.02, .98), ((0, 0, 8.45), 1.06, 1.02), ((0, .02, 9.15), .9, .88), ((0, .03, 9.6), .5, .5), ((0, .03, 9.75), .15, .15)], k=2),
          "acier", n=12, cote=(1, 0, 0))
        # ouverture sombre en T
        m.plaque("vide", [(-.82, -.96, 8.55), (-.3, -1.12, 8.5), (0, -1.16, 8.38), (.3, -1.12, 8.5), (.82, -.96, 8.55), (.74, -1.0, 8.05), (.24, -1.13, 7.92), (-.24, -1.13, 7.92), (-.74, -1.0, 8.05)], .12)
        m.plaque("vide", [(-.22, -1.14, 8.0), (.22, -1.14, 8.0), (.3, -1.06, 7.2), (-.3, -1.06, 7.2)], .12)
        with m.miroir():
            # yeux : deux amandes obliques qui brillent, sourcils froncés
            m.plaque("neon", [(.12, -1.27, 8.08), (.4, -1.27, 8.0), (.68, -1.17, 8.18), (.64, -1.17, 8.36), (.36, -1.26, 8.24)], .08)
            tube(m, "acier_clair", [(0, -1.24, 8.33), (.38, -1.24, 8.5), (.86, -.95, 8.68)], [.1, .14, .07], n=4)
            # joues : deux volets qui ferment le bas de la visière
            m.plaque("acier_clair", [(.26, -1.18, 7.92), (.82, -1.0, 8.02), (.9, -.78, 7.45), (.52, -.92, 7.02), (.34, -1.08, 7.22)], .14)
            tube(m, "or", [(.25, -1.26, 7.94), (.33, -1.18, 7.22), (.52, -1.0, 7.03)], .055, n=4)
            disque(m, (1.04, -.1, 8.3), (1, -.1, 0), .26, gemme=False)
            tube(m, "glace", [(1.02, .1, 8.6), (.9, .4, 9.15), (.5, .55, 9.45)], [.14, .1, .03], n=4)
        tube(m, "acier_clair", [(0, -1.14, 8.45), (0, -1.02, 9.15), (0, -.55, 9.68), (0, .2, 9.78), (0, .8, 9.3), (0, 1.02, 8.5)], [.1, .13, .14, .14, .12, .07], n=4, cote=(1, 0, 0))
        # couronne : bandeau d'or et sept pics de glace
        revolution(m, "or", [(.98, 0), (1.14, .02), (1.18, .36), (1.02, .4)], n=16, centre=(0, 0, 9.0))
        for a, h, r in ((0, 1.15, .27), (-.82, .9, .23), (.82, .9, .23), (-1.65, .75, .21), (1.65, .75, .21), (-2.6, .65, .2), (2.6, .65, .2)):
            o = V((math.sin(a), -math.cos(a), 0))
            b = o * 1.04 + V((0, 0, 9.35))
            cristal(m, "glace", b, o * .16 + Z, h + .4, r, n=6)
            for s in (-.4, .4):
                o2 = V((math.sin(a + s), -math.cos(a + s), 0))
                cristal(m, "glace_vive", o2 * 1.05 + V((0, 0, 9.3)), o2 * .2 + Z, .45, .12, n=4)
                m.bloc("or", o2 * 1.14 + V((0, 0, 9.36)), (.11, .11, .16), n=5)
            m.bloc("neon", o * 1.2 + V((0, 0, 9.2)), (.09, .09, .12), n=5)


def torse(m):
    with m.art("Bassin"):
        L(m, [((0, 0, 4.2), 1.05, .75), ((0, 0, 4.9), 1.2, .85), ((0, 0, 5.35), 1.05, .75)], "nuit", n=12)
        anneau(m, "cuir", 5.0, 1.27, .92, .22, n=16)
        anneau(m, "or", 5.22, 1.27, .92, .07, n=16)
        anneau(m, "or", 4.8, 1.27, .92, .07, n=16)
        boite(m, "or", (0, -1.08, 5.0), (.95, .3, .8), biseau=.3)
        revolution(m, "neon", [(0, 0), (.27, .03), (.16, .14), (0, .17)], n=6, axe=(0, -1, 0), centre=(0, -1.22, 5.0))
        # tabard rouge devant et derrière, liseré d'or
        for y, s in ((-1.0, -1), (.9, 1)):
            m.plaque("rouge", [(-.52, y, 4.8), (.52, y, 4.8), (.66, y + s * .28, 2.55), (0, y + s * .34, 1.95), (-.66, y + s * .28, 2.55)], .12)
            tube(m, "or", [(-.55, y + s * .09, 4.8), (-.69, y + s * .38, 2.55), (0, y + s * .44, 1.93), (.69, y + s * .38, 2.55), (.55, y + s * .09, 4.8)], .06, n=4, cote=(0, 1, 0))
        with m.miroir():
            # tassettes en lames
            for i, (z, x, r) in enumerate(((4.6, 1.0, "acier"), (4.05, 1.18, "acier_clair"), (3.55, 1.34, "acier"))):
                m.plaque(r, [(x - .42, -.92 - i * .05, z + .35), (x + .34, -.62, z + .4), (x + .46, -.66, z - .35), (x, -.96 - i * .06, z - .55), (x - .4, -.98 - i * .06, z - .3)], .14)
                tube(m, "glace", [(x + .46, -.73, z - .35), (x, -1.06 - i * .06, z - .55), (x - .4, -1.07 - i * .06, z - .3)], .06, n=4)
                m.plaque(r, [(x + .34, -.6, z + .4), (x + .28, .65, z + .4), (x + .36, .68, z - .45), (x + .54, 0, z - .65), (x + .46, -.6, z - .35)], .14)

    with m.art("Poitrine"):
        L(m, courbe([((0, 0, 5.15), 1.05, .76), ((0, -.05, 5.95), 1.45, 1.02), ((0, -.05, 6.65), 1.72, 1.1), ((0, 0, 7.15), 1.35, .9), ((0, 0, 7.4), .7, .6)], k=2), "acier", n=14, cote=(1, 0, 0))
        with m.miroir():
            # plastron : deux grandes plaques givrées bombées et leurs lames ventrales
            m.plaque("acier_clair", [(.06, -1.2, 7.0), (.85, -1.08, 7.08), (1.45, -.82, 6.7), (1.2, -1.02, 6.1), (.55, -1.2, 5.9), (.06, -1.3, 6.1)], .18)
            tube(m, "glace", [(.06, -1.38, 6.08), (.56, -1.3, 5.88), (1.22, -1.11, 6.08), (1.48, -.9, 6.7)], .07, n=4)
            for z, x in ((5.72, .95), (5.38, .82)):
                tube(m, "acier_clair", [(0, -1.22 + (5.72 - z) * .3, z - .1), (x * .65, -1.06, z), (x + .2, -.62, z + .1)], .11, n=4)
            disque(m, (1.0, -1.18, 6.95), (.2, -1, .1), .34)
            cristal(m, "glace", (1.0, .75, 6.9), (.5, .7, .6), 1.0, .24)
        m.plaque("glace", [(0, -1.3, 6.95), (.34, -1.34, 6.55), (0, -1.38, 6.05), (-.34, -1.34, 6.55)], .12)
        tube(m, "or", [(0, -1.42, 6.95), (.34, -1.46, 6.55), (0, -1.5, 6.05), (-.34, -1.46, 6.55), (0, -1.42, 6.95)], .06, n=4)
        anneau(m, "or", 7.25, .98, .84, .11)
    with m.art("Cou"):
        L(m, [((0, 0, 7.0), .62, .6), ((0, 0, 7.5), .56, .54)], "nuit", n=10)


def cape(m):
    with m.art("Cape"):
        # drapé à plis : colonnes de panneaux alternés
        xs = [-1, -.66, -.33, 0, .33, .66, 1]
        rangs = [(7.1, 1.75, .95, 0), (5.4, 2.0, 1.45, .14), (3.4, 2.45, 1.85, .24), (1.5, 2.8, 2.15, .32)]
        P = lambda i, j: V((xs[j] * rangs[i][1], rangs[i][2] + (rangs[i][3] if j % 2 else -rangs[i][3]) - abs(xs[j]) ** 2 * .7, rangs[i][0] - (.3 if i == 3 and j % 2 == 0 else 0)))
        for i in range(3):
            for j in range(6):
                for dy, vers, r in ((0, 1, "rouge"), (-.12, -1, "rouge")):
                    o = V((0, dy, 0))
                    face(m, r, [P(i, j) + o, P(i, j + 1) + o, P(i + 1, j + 1) + o], (0, vers, 0))
                    face(m, r, [P(i, j) + o, P(i + 1, j + 1) + o, P(i + 1, j) + o], (0, vers, 0))
        tube(m, "or", [P(3, j) + V((0, -.02, .12)) for j in range(7)], .09, n=4)
        tube(m, "fourrure", [P(3, j) + V((0, -.04, -.04)) for j in range(7)], .17, n=5)
        for j in (0, 6):
            tube(m, "fourrure", [P(i, j) for i in range(4)], [.34, .27, .24, .22], n=6)
        # grand col de fourrure : bourrelet et mèches sur les épaules et le dos
        tube(m, "fourrure", [(-1.35, -.75, 6.95), (-1.6, .15, 7.35), (-.9, .95, 7.45), (0, 1.15, 7.4), (.9, .95, 7.45), (1.6, .15, 7.35), (1.35, -.75, 6.95)], [.25, .46, .55, .6, .55, .46, .25], n=8)
        for k in range(15):
            a = -1.5 + k / 14 * 3.0
            o = V((math.sin(a) * 1.55, math.cos(a) * 1.15 + .1, 7.35))
            meche(m, "fourrure", o, (math.sin(a) * .45, math.cos(a) * .6, -1), 1.05 + .25 * (k % 2), .34, .16, n=5)
        for k in range(9):
            x = (k - 4) * .4
            meche(m, "fourrure", (x, 1.45, 6.75 - .1 * (k % 2)), (x * .08, .25, -1), 1.3 - abs(x) * .15, .3, .13, n=4)


def membres(m):
    for c, s in (("G", 1), ("D", -1)):
        if s > 0:
            epaule, coude, poignet, main = (2.05, 0, 6.75), (2.55, -.05, 5.5), (2.7, -.45, 4.55), (2.74, -.58, 4.15)
        else:
            epaule, coude, poignet, main = (-2.05, 0, 6.75), (-2.75, -.35, 5.55), (-2.65, -1.25, 5.85), (-2.55, -1.68, 5.95)
        bras(m, c, epaule, coude, poignet, (.55, .46, .5), ("nuit", "acier"))
        with m.art("Coude" + c):
            k, p = V(coude), V(poignet)
            d = (p - k).normalized()
            m.loft([(k.lerp(p, .3), .52, .52), (k.lerp(p, .75), .66, .66), (p + d * .08, .56, .56)], "acier_clair", n=8, debut="plat", fin="plat")
            for q, r in ((.3, .55), (1.0, .6)):
                m.loft([(k.lerp(p, q) - d * .08, r, r), (k.lerp(p, q) + d * .08, r, r)], "or", n=8, debut="plat", fin="plat")
            cristal(m, "glace", k, (s, .3, .3), .8, .22)
        with m.art("Main" + c):
            if s > 0:
                poing(m, "acier", main, (0, -1, 0), (0, -.2, -1), .5)
            else:
                poing(m, "acier", main, (0, 0, 1), (.1, -1, 0), .5)
        with m.art("Epaule" + c):
            # épaulière : trois lames empilées et un glacier
            for i, (dx, z, rx, rz, r) in enumerate(((0, 7.25, 1.02, .72, "acier_clair"), (.3, 6.72, .92, .48, "acier"), (.48, 6.3, .78, .36, "acier_clair"))):
                L(m, [(((1.95 + dx) * s - rx * s, 0, z), rx * .4, rz * .6), (((2.0 + dx) * s, 0, z + .08), rz * 1.25, rz), (((1.95 + dx) * s + rx * s, 0, z - .2), rz * .55, rz * .45)],
                  r, n=8, cote=(0, 1, 0), exposant=.8)
                tube(m, "glace", [((2.0 + dx) * s + .72 * rx * s, -rz * .95, z - .3), ((2.0 + dx) * s + .95 * rx * s, 0, z - .4), ((2.0 + dx) * s + .72 * rx * s, rz * .95, z - .3)], .09, n=4, cote=(1, 0, 0))
            for x, y, h, r, d in ((2.35, -.25, 1.55, .36, (.45, -.1, 1)), (2.9, .15, 1.2, .3, (1, .1, .8)), (1.9, .35, 1.1, .28, (.2, .35, 1)), (2.85, -.4, .8, .22, (.9, -.5, .6)), (1.75, -.3, .7, .2, (0, -.3, 1))):
                cristal(m, "glace" if h > 1 else "glace_vive", (x * s, y, 7.55), (d[0] * s, d[1], d[2]), h, r, n=6)
            disque(m, (2.15 * s, -.95, 7.1), (.2 * s, -1, .2), .25)
        hanche, genou, cheville = (.8 * s, 0, 4.35), (1.05 * s, -.1, 2.45), (1.2 * s, .05, .8)
        jambe(m, c, hanche, genou, cheville, (.66, .52, .5), ("nuit", "acier", "acier"), (.72, 1.95, .9))
        with m.art("Genou" + c):
            L(m, [((1.2 * s, .03, .75), .62, .62), ((1.14 * s, -.02, 1.6), .78, .8), ((1.07 * s, -.08, 2.3), .62, .64)], "acier_clair", n=10, debut="plat", fin="plat")
            m.plaque("glace", [(1.06 * s - .42, -.78, 2.5), (1.05 * s, -.92, 2.0), (1.06 * s + .42, -.78, 2.5), (1.05 * s, -.74, 3.05)], .2)
            disque(m, (1.05 * s, -.94, 2.5), (0, -1, 0), .2)
            cristal(m, "glace", (1.6 * s, -.1, 2.5), (s, 0, .7), .75, .2)
            anneau_c = [(1.18 * s + math.sin(t / 10 * math.tau) * .73, -math.cos(t / 10 * math.tau) * .73, 1.0) for t in range(11)]
            tube(m, "or", anneau_c, .08, n=4, cote=(0, 0, 1), debut="rien", fin="rien")
        with m.art("Pied" + c):
            L(m, [((1.22 * s, -.55, .5), .72, .45), ((1.28 * s, -1.35, .32), .55, .3), ((1.3 * s, -1.65, .28), .25, .18)], "acier", n=10, exposant=.8)
            tube(m, "or", [(1.22 * s - .7, -.55, .55), (1.22 * s, -.66, 1.0), (1.22 * s + .7, -.55, .55)], .08, n=4, cote=(0, 1, 0))
            cristal(m, "glace", (1.29 * s, -1.35, .45), (0, -.6, .8), .55, .16)


def epee(m):
    """Épée plantée : pommeau cristal, fusée cuir, garde en ailes d'or, longue lame translucide."""
    x, y = -2.55, -1.72
    with m.art("MainD"):
        cristal(m, "glace_vive", (x, y, 7.25), (0, 0, 1), .75, .3, n=6)
        revolution(m, "or", [(0, -.05), (.34, .05), (.36, .2), (.16, .32), (0, .34)], n=8, centre=(x, y, 6.95))
        tube(m, "cuir", [(x, y, 5.0), (x, y, 7.0)], .19, n=8)
        for z in (5.3, 5.65, 6.35, 6.7):
            tube(m, "rouge", [(x, y, z - .07), (x, y, z + .07)], .23, n=8)
        boite(m, "or", (x, y, 4.85), (.75, .5, .7), biseau=.3)
        m.bloc("neon", (x, y - .28, 4.85), (.2, .12, .24), n=6)
        for s in (-1, 1):
            for i, (dx, dz, ex, ez) in enumerate(((1.6, .5, .3, .22), (1.35, .12, .28, .15), (1.05, -.18, .25, .02))):
                tube(m, "or", [(x + s * .25, y + .02 * i, 4.9 - i * .14), (x + s * dx * .65, y, 4.8 - i * .2 + dz * .4), (x + s * dx, y, 4.85 - i * .28 + dz)], [ex * .8, ex * .55, .02], n=5, cote=(0, 1, 0), fin="pointe")
        m.loft([((x, y, 4.6), .46, .14), ((x, y, 3.4), .62, .17), ((x, y, 1.35), .56, .15), ((x, y, .05), 0, 0)], "glace", n=4, debut="plat", fin="pointe")
        m.loft([((x, y - .17, 4.5), .1, .06), ((x, y - .2, 2.6), .12, .06), ((x, y - .14, .8), 0, 0)], "neon", n=4, debut="plat", fin="pointe")
        for z, s in ((3.7, -1), (2.9, 1), (2.0, -1), (1.3, 1)):
            cristal(m, "glace_vive", (x + s * .48, y, z), (s * .6, 0, .8), .65, .15, n=4)


def loup(m):
    """Loup spectral : tête et encolure dressées sur l'épaule gauche, gueule ouverte vers l'avant."""
    m.pivot("Loup", (2.6, .4, 7.6))
    with m.art("Loup"):
        o = V((2.95, .2, 8.85))
        L(m, courbe([((2.45, .85, 7.4), .42, .42), ((2.8, .75, 8.1), .62, .62), ((2.92, .45, 8.8), .56, .56), (o, .45, .45)], 2), "spectre", n=9)
        gueule(m, [((2.95, .5, 9.0), .42, .42), ((2.98, .05, 9.15), .6, .52), ((3.03, -.4, 9.02), .4, .33), ((3.08, -1.2, 8.92), .18, .17)],
               [((2.96, .2, 8.82), .38, .22), ((3.02, -.35, 8.76), .28, .14), ((3.08, -1.0, 8.74), .12, .08)], (2.96, .1, 8.8), .42,
               lambda f: "spectre", lambda f: "spectre", dents_haut=[(.7, .8, .24), (.88, .8, .16)], dents_bas=[(.75, .8, .18)], r_dent=.07,
               role_dent="spectre_clair", langue="vide", art_haut="Loup", art_bas="Loup")
        m.bloc("nuit", (3.08, -1.25, 9.0), (.13, .1, .11), n=5)
        for s in (-1, 1):
            m.plaque("vide", [(3.02 + s * .2, -.56, 9.32), (3.02 + s * .46, -.34, 9.46), (3.02 + s * .42, -.34, 9.26)], .1)
            m.plaque("spectre_clair", [(3.02 + s * .26, -.62, 9.32), (3.02 + s * .43, -.46, 9.42), (3.02 + s * .4, -.46, 9.32)], .08)
            cristal(m, "spectre", (2.98 + s * .36, .2, 9.45), (s * .3, .2, 1), .85, .24, n=4)
            cristal(m, "spectre_clair", (2.98 + s * .36, .08, 9.5), (s * .3, .05, 1), .55, .13, n=4)
            for q, (b, d, l) in enumerate((((.5, .15, 9.0), (.8, .6, .15), .9), ((.5, .5, 8.55), (.8, .7, -.1), .95), ((.45, .85, 8.0), (.7, .8, -.2), .9))):
                meche(m, "spectre_clair" if q == 1 else "spectre", (2.9 + s * b[0], b[1], b[2]), (s * d[0], d[1], d[2]), l, .25, .11, n=4)
        for z, y in ((9.5, .55), (9.0, .95), (8.3, 1.2)):
            meche(m, "spectre_clair", (2.9, y, z), (.1, 1, .45), 1.0, .28, .13, n=4)


def modele(m):
    for n, p in (("Racine", (0, 0, 0)), ("Bassin", (0, 0, 4.4)), ("Poitrine", (0, 0, 5.3)), ("Cou", (0, 0, 7.1)), ("Tete", (0, 0, 7.4)), ("Cape", (0, .9, 7.2))):
        m.pivot(n, p)
    torse(m)
    tete(m)
    cape(m)
    membres(m)
    epee(m)
    loup(m)
    m.fermer()


THEME = "glace"
JEU = {"m1": "lame", "allure": "lourd", "cone": {"variante": "onde", "effet": "gel"}, "charge": {"variante": "ruee", "effet": "gel"}}
