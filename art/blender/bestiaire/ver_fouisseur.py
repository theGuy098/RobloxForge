"""Ver fouisseur de sable (fiche 96) : colosse annelé jailli du sable, gueule en fleur à quatre volets et cercles de dents."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "ver_fouisseur", "Serpentiforme", 7, 5200, "rare"
ARTICULATIONS_EN_PLUS = {}
MATIERES = {
    "sable": {"hex": "#C98F4E", "matiere": "peau"},
    "roux": {"hex": "#8F5A2E", "matiere": "ecaille"},
    "creme": {"hex": "#EBD49A", "matiere": "os"},
    "brun": {"hex": "#5B3322", "matiere": "ecaille"},
    "bouche": {"hex": "#7A2430", "matiere": "peau"},
    "lueur": {"hex": "#FFE08A", "matiere": "lueur"},
    "grain": {"hex": "#D9AE6A", "matiere": "pierre"},
}

CHEMIN = [V(p) for p in ((0, 1.0, .1), (0, 1.25, .9), (0, 1.3, 1.8), (0, 1.1, 2.7), (0, .75, 3.5), (0, .3, 4.2), (0, -.1, 4.8), (0, -.45, 5.25))]
RAYONS = [1.5, 1.38, 1.3, 1.24, 1.18, 1.14, 1.1, 1.18]
AXE = V((0, -.82, .57)).normalized()          # la gueule regarde devant et vers le haut
X = V((1, 0, 0))
HAUT = AXE.cross(X).normalized()
if HAUT.z < 0:
    HAUT = -HAUT
C = V((0, -.5, 5.3))                          # centre de la gorge


def pol(a, r, h):
    """Point autour de l'axe de la gueule : angle, rayon, avancée."""
    return C + AXE * h + (X * math.cos(a) + HAUT * math.sin(a)) * r


def modele(m):
    m.pivot("Racine", (0, 1.0, 0))
    m.pivot("Tete", CHEMIN[6])
    for i in range(7):                        # S1 sous la tête ... S7 au fond
        m.pivot("S%d" % (i + 1), CHEMIN[6 - i] if i < 6 else CHEMIN[0])
    # anneaux : chaque segment bombé, liseré brun au creux, ventre crème
    for i in range(6):
        a, b, ra, rb = CHEMIN[i], CHEMIN[i + 1], RAYONS[i], RAYONS[i + 1]
        with m.art("S%d" % (6 - i)):
            L(m, [(a.lerp(b, -.12), ra * .86, ra * .86), (a.lerp(b, .25), ra * 1.06, ra * 1.06), (a.lerp(b, .68), rb * 1.02, rb * 1.02), (a.lerp(b, 1.1), rb * .84, rb * .84)],
              lambda f: "brun" if f.i == 0 else ("creme" if f.h < -.45 and abs(f.c) < .75 else ("sable" if f.i == 1 else "roux")), n=11, debut="plat", fin="rien" if i == 5 else "plat")
            # ventre : bourrelets clairs sur le devant
            d = (b - a).normalized()
            dev = d.cross(X).normalized()
            if dev.y > 0:
                dev = -dev
            for t in (.42,):
                p = a.lerp(b, t)
                r = ra * 1.04
                tube(m, "creme", [p + (X * math.sin(q) + dev * math.cos(q)) * r for q in (-.95, -.5, 0, .5, .95)], [.04, .16, .2, .16, .04], n=6, cote=d)
            # bouclier chitineux dorsal, en tuile, avec sa pointe
            dos = -dev
            r = (ra + rb) / 2 * 1.08
            for q, ech in ((0, 1.0), (1.05, .7), (-1.05, .7)):
                n = dos * math.cos(q) + X * math.sin(q)
                c = a.lerp(b, .55) + n * r
                lat = d.cross(n).normalized()
                L(m, [(c - d * .55 * ech + n * .02, .28 * ech, .1), (c - d * .1 + n * .18, .62 * ech, .2), (c + d * .45 * ech + n * .05, .36 * ech, .13)],
                  "brun", n=7, cote=lat)
                m.corne("creme" if q == 0 else "roux", [c + n * .2, c + n * .55 * ech - d * .15, c + n * .7 * ech - d * .45], .2 * ech, n=5)
    with m.art("Tete"):
        L(m, [(CHEMIN[6] - V((0, -.2, .35)), .95, .95), (CHEMIN[6].lerp(CHEMIN[7], .5), 1.2, 1.2), (C + AXE * .05, 1.34, 1.34)],
          lambda f: "creme" if f.h < -.5 else "sable", n=12, debut="rien", fin="rien")
        # lèvre, gorge en entonnoir rouge, fond lumineux
        anneaux = [(1.34, .05), (1.2, .22), (.95, .1), (.68, -.16), (.42, -.4)]
        for k in range(len(anneaux) - 1):
            (r0, h0), (r1, h1) = anneaux[k], anneaux[k + 1]
            for j in range(12):
                a0, a1 = j / 12 * math.tau, (j + 1) / 12 * math.tau
                face(m, "brun" if k == 0 else "bouche", [pol(a0, r0, h0), pol(a1, r0, h0), pol(a1, r1, h1), pol(a0, r1, h1)], AXE)
        m.loft([(pol(0, 0, -.46), .4, .4), (pol(0, 0, -.38), .26, .26)], "lueur", n=10, debut="plat", fin="plat", cote=X)
        # deux cercles de dents tournées vers le centre
        for k, (nb, r, h, lg, ep) in enumerate(((16, 1.14, .2, .55, .13), (12, .8, 0, .4, .1), (9, .54, -.24, .24, .07))):
            for j in range(nb):
                a = (j + .5 * k) / nb * math.tau
                m.corne("creme", [pol(a, r, h), pol(a, r - lg * .45, h + lg * .5), pol(a, r - lg, h + lg * .55)], ep, n=4)
        # quatre volets en pétales (en croix, en diagonale)
        for q in (math.pi / 4, 3 * math.pi / 4, 5 * math.pi / 4, 7 * math.pi / 4):
            rad = X * math.cos(q) + HAUT * math.sin(q)
            lat = AXE.cross(rad).normalized()
            prof = [(1.18, .0, .72), (1.58, .42, .84), (1.95, .9, .62), (2.12, 1.32, .34), (2.05, 1.7, .03)]
            pts = [(C + AXE * h + rad * r, w) for r, h, w in prof]
            L(m, [(p + rad * .1, w, .2 if w > .1 else .03) for p, w in pts], lambda f: "sable" if f.i < 2 else "roux", n=8, cote=lat, haut=rad)
            L(m, [(p - rad * .08, w * .76, .09 if w > .1 else .02) for p, w in pts], "bouche", n=8, cote=lat, haut=rad)
            for i in (1, 2, 3):
                p, w = pts[i]
                for s in (-1, 1):
                    b = p + lat * s * w * .82 - rad * .12
                    m.corne("creme", [b, b - rad * .2 + AXE * .06, b - rad * .38 + AXE * .02], .09, n=4)
            tube(m, "brun", [p + rad * .29 for p, _ in pts], [.1, .15, .13, .09, .02], n=5, cote=lat)
            m.corne("creme", [pts[3][0], pts[4][0] + AXE * .15, pts[4][0] + AXE * .45 - rad * .25], .14, n=5)
    # remous de sable au pied (bas, sans socle) et blocs projetés posés autour
    with m.art("S7"):
        for k in range(15):
            a = k / 15 * math.tau
            r = 2.0 + .16 * math.sin(k * 2.7)
            m.bloc("grain" if k % 3 else "sable", (r * math.cos(a), 1.05 + r * .92 * math.sin(a), .22 + .06 * math.sin(k * 1.9)), (.55, .52, .3 + .08 * (k % 3)), bruit=.14, n=7)
        for k in range(7):
            a = k / 7 * math.tau + .4
            m.bloc("creme" if k % 2 else "grain", (2.55 * math.cos(a), 1.05 + 2.4 * math.sin(a), .13), (.18, .17, .16), bruit=.2, n=5)


THEME = "sable"
JEU = {"m1": "morsure", "allure": "rampant", "cone": {"variante": "attrape", "effet": "attire"}, "charge": {"variante": "plongeon"}}
