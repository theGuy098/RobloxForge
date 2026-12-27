"""118 · Murène des épaves (rare) : longue murène sortant d'un canon brisé couvert de coraux, seconde mâchoire qui jaillit."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "murene_des_epaves", "Serpentiforme", 6, 5800, "rare"
ARTICULATIONS_EN_PLUS = {"Machoire": "Tete", "Canon": "Racine"}
MATIERES = {
    "peau": {"hex": "#3F5B2A", "matiere": "ecaille"}, "tache": {"hex": "#7B9A3A", "matiere": "ecaille"},
    "jaune": {"hex": "#D6C85A", "matiere": "peau"}, "bois": {"hex": "#5B3B22", "matiere": "bois"},
    "canon": {"hex": "#8A8F94", "matiere": "metal"}, "corail": {"hex": "#FF4747", "matiere": "peau"},
    "oeil": {"hex": "#FF4747", "matiere": "lueur"}, "sombre": {"hex": "#182410", "matiere": "peau"},
    "bouche": {"hex": "#7A2333", "matiere": "peau"}, "ivoire": {"hex": "#F2ECD2", "matiere": "os"},
}

AXE = V((-.62, -.78, .12)).normalized()
CULASSE = V((1.5, 1.9, 1.15))


def chaine(m, art, pts, k=2, ruban=True):
    """Tronçon de murène : dos vert sombre, ventre jaune, taches, nageoire ruban ondulée collée au dos."""
    q = courbe(pts, k=k)
    with m.art(art):
        for i in range(len(q) - 1):
            a, b = V(q[i][0]), V(q[i + 1][0])
            ra, rb = q[i][1], q[i + 1][1]
            d = (b - a).normalized()
            lat = V((1, 0, 0)) - d * d.x
            lat.normalize()
            dos = d.cross(lat).normalized()
            if dos.y + dos.z * .6 < 0:
                dos = -dos
            L(m, [(a - d * ra * .2, ra * .97, ra * .97), (b + d * rb * .2, rb * .97, rb * .97)],
              lambda f, c=a, u=dos: "jaune" if (f.p - c).dot(u) < -ra * .55 else "peau", n=8, debut="rien", fin="rien", cote=lat)
            for j, ang in ((0, 1.1), (1, -1.0), (2, 2.0), (3, -1.9)):
                if (i + j) % 4 == 0:
                    o = dos * math.cos(ang) + lat * math.sin(ang)
                    m.bloc("tache", a.lerp(b, .5) + o * ra * .9, (ra * .27, ra * .27, ra * .27), n=5)
            if ruban:
                h = .55 if i % 2 else .8
                m.plaque("tache", [a + dos * ra * .85, b + dos * rb * .85, b + dos * (rb + h * rb), a.lerp(b, .3) + dos * (ra + (1.3 - h) * ra)], .09, normale=lat)


def corail(m, role, base, h, sens):
    b = V(base)
    s = V(sens).normalized()
    tube(m, role, [b, b + s * h * .55, b + s * h], [h * .16, h * .11, h * .07], n=5)
    for dx, t in ((.5, .35), (-.45, .55)):
        p = b + s * h * t
        tube(m, role, [p, p + V((dx * h * .6, .05, h * .25)), p + V((dx * h * .65, .08, h * .55))], [h * .09, h * .08, h * .05], n=5)


def modele(m):
    m.pivot("Racine", (0, 1, 1.2))
    m.pivot("Canon", (.4, .6, 1.2))
    for n, p in (("Tete", (0, -1.0, 4.95)), ("S1", (0, -.55, 4.55)), ("S2", (0, -.6, 3.8)), ("S3", (0, -1.3, 3.05)), ("S4", (0, -1.35, 2.1)),
                 ("S5", (-.25, -.3, 1.45)), ("S6", (1.6, 2.15, 1.2)), ("S7", (2.55, 1.6, 1.0))):
        m.pivot(n, p)
    chaine(m, "S1", [((0, -1.05, 4.98), .62), ((0, -.55, 4.55), .66), ((0, -.5, 4.15), .68)])
    chaine(m, "S2", [((0, -.5, 4.15), .68), ((0, -.75, 3.6), .7), ((0, -1.2, 3.15), .72)])
    chaine(m, "S3", [((0, -1.2, 3.15), .72), ((0, -1.5, 2.65), .74), ((0, -1.42, 2.1), .76)])
    chaine(m, "S4", [((0, -1.42, 2.1), .76), ((-.1, -1.05, 1.68), .77), ((-.25, -.45, 1.55), .76)])
    chaine(m, "S5", [((-.25, -.45, 1.55), .76), ((.3, .35, 1.4), .72)], ruban=False)
    chaine(m, "Canon", [((1.35, 1.75, 1.2), .5), ((1.95, 2.35, .9), .45), ((2.55, 2.1, .75), .38)])
    chaine(m, "Canon", [((2.55, 2.1, .75), .38), ((2.9, 1.4, .85), .28), ((2.75, .8, 1.4), .15), ((2.45, .6, 1.95), .04)])
    # canon de bronze fendu, gueule évasée, roues
    with m.art("Canon"):
        revolution(m, ["canon", "canon", "bois", "canon", "canon", "canon", "bois", "canon", "canon", "canon", "sombre", "sombre"],
                   [(0, -.35), (.4, -.25), (.95, 0), (1.14, .3), (1.14, .55), (1.0, .65), (.94, 1.9), (1.12, 2.0), (1.02, 2.55), (1.24, 2.75), (1.22, 3.05), (.86, 3.0), (0, 2.6)],
                   n=14, centre=CULASSE, axe=AXE)
        cote = AXE.cross(V((0, 0, 1))).normalized()
        haut = cote.cross(AXE).normalized()
        for a, ec in ((.3, 1), (-1.0, -1)):
            o = haut * math.cos(a) + cote * math.sin(a)
            base = CULASSE + AXE * (1.1 if ec > 0 else 1.6) + o * 1.0
            tube(m, "sombre", [base, base + AXE * .35 + cote * .2 * ec, base + AXE * .5 - cote * .1, base + AXE * .95 + cote * .12 * ec], [.02, .1, .08, .02], n=4)
        for s in (1, -1):
            c = CULASSE + AXE * 1.0 + cote * s * 1.3
            c.z = 1.0
            anneau = [(.0, -.14), (.3, -.18), (.34, -.08), (.75, -.08), (.8, -.18), (1.0, -.16), (1.0, .16), (.8, .18), (.75, .08), (.34, .08), (.3, .18), (0, .14)]
            revolution(m, ["canon", "canon", "bois", "bois", "bois", "canon", "bois", "bois", "bois", "canon", "canon"], anneau, n=14, centre=c, axe=cote * s)
            for k in range(6):
                a = k / 6 * math.tau
                e = AXE * math.cos(a) + V((0, 0, 1)) * math.sin(a)
                tube(m, "canon", [c + cote * s * .1, c + cote * s * .1 + e * .82], .07, n=4)
        tube(m, "bois", [CULASSE + AXE * 1.0 + cote * 1.3 - V((0, 0, .15)), CULASSE + AXE * 1.0 - cote * 1.3 - V((0, 0, .15))], .18, n=6)
        # coraux sur le canon
        for i, (t, a, h, role) in enumerate(((.3, .9, .9, "corail"), (.55, -.6, .7, "tache"), (1.25, 1.2, .8, "corail"), (1.7, -1.15, 1.0, "corail"),
                                             (2.4, 1.0, .65, "tache"), (2.45, -.75, .7, "corail"), (.6, .1, .75, "corail"), (2.1, 1.7, .55, "corail"))):
            o = haut * math.cos(a) + cote * math.sin(a)
            corail(m, role, CULASSE + AXE * t + o * .95, h, o + V((0, 0, .6)))
    # tête à long museau, gueule ouverte
    crane = [((0, -.7, 5.05), .66, .6), ((0, -1.35, 5.35), .84, .68), ((0, -2.05, 5.3), .66, .46), ((0, -2.75, 5.18), .47, .32), ((0, -3.4, 5.08), .25, .2)]
    machoire = [((0, -.8, 4.55), .58, .32), ((0, -1.5, 4.55), .62, .27), ((0, -2.3, 4.62), .46, .2), ((0, -3.1, 4.68), .22, .12)]
    gueule(m, crane, machoire, (0, -1.0, 4.82), .48, lambda f: "bouche" if f.h < -.5 else ("tache" if f.h > .55 and math.sin(f.p.y * 6) > .3 else "peau"),
           lambda f: "bouche" if f.h > .35 else "jaune", dents_haut=[(.45, .9, .24), (.57, .9, .3), (.69, .9, .28), (.8, .88, .34), (.92, .8, .42)],
           dents_bas=[(.45, .9, .22), (.58, .9, .26), (.72, .88, .26), (.86, .85, .36)], r_dent=.09, n=12)
    with m.art("Tete"):
        # seconde mâchoire qui jaillit
        tube(m, "bouche", [(0, -1.2, 4.75), (0, -2.2, 4.65), (0, -3.0, 4.75)], [.24, .2, .2], n=8)
        for dz, pts in ((1, [(0, -2.95, 4.85), (0, -3.45, 4.98), (0, -3.95, 4.88)]), (-1, [(0, -2.95, 4.65), (0, -3.4, 4.45), (0, -3.85, 4.48)])):
            tube(m, "corail", pts, [.22, .19, .07], n=7)
            for x in (-.12, .12):
                for y, k in ((-3.45, .16), (-3.8, .18)):
                    m.crocs("ivoire", [V((x, y, pts[1][2] - dz * .07))], (0, -.15, -dz), k, .065)
        with m.miroir():
            p, n = sur_peau(m, (3, -2.15, 5.58), (-1, .12, -.05))
            nn = (n + V((0, -.7, .1))).normalized()
            m.oeil(p + n * .05, nn, .4, .27, incl=.45, iris="oeil", contour="jaune", pupille="sombre", reflet="ivoire")
            tube(m, "sombre", [(p.x - .28, p.y - .38, p.z + .12), (p.x + .08, p.y, p.z + .34), (p.x - .04, p.y + .55, p.z + .46)], [.07, .15, .05], n=6)
            tube(m, "tache", [(.13, -3.3, 5.22), (.2, -3.45, 5.4), (.25, -3.35, 5.5)], [.09, .07, .04], n=5)
            for i in range(3):
                m.bloc("sombre", (.66 + .02 * i, -1.0 + .22 * i, 4.95 - .05 * i), (.07, .06, .15), n=5)
        for y, z, h in ((-1.55, 5.95, .7), (-1.0, 5.85, .75), (-.55, 5.45, .65)):
            m.plaque("tache", [(0, y - .3, z - .2), (0, y + .35, z - .2), (0, y + .65, z + h)], .09, normale=(1, 0, 0))


THEME = "eau"
COULEURS_EFFET = ((123, 154, 58), (214, 200, 90))
JEU = {"m1": "morsure", "allure": "glissant", "cone": {"variante": "attrape", "effet": "saignement"}, "charge": {"variante": "ruee"}}
