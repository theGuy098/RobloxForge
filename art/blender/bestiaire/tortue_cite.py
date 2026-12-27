"""Titanotortue babylone (fiche 42) : tortue colossale, carapace à écussons olive, ziggourat à quatre étages, tourelles à balistes, jardins et cascades."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "tortue_cite", "Quadrupede", 14, 13500, "boss"
ARTICULATIONS_EN_PLUS = {}
MATIERES = {
    "mousse": {"hex": "#5E7A45", "matiere": "pierre"},
    "olive": {"hex": "#8FA35E", "matiere": "pierre"},
    "peau": {"hex": "#7F9054", "matiere": "peau"},
    "sable": {"hex": "#D9B77A", "matiere": "pierre"},
    "brique": {"hex": "#B5562F", "matiere": "pierre"},
    "eau": {"hex": "#3FC1C9", "matiere": "cristal"},
    "creme": {"hex": "#F2E9D0", "matiere": "os"},
    "bois": {"hex": "#7A4A26", "matiere": "bois"},
    "bronze": {"hex": "#A8823C", "matiere": "metal"},
    "feuille": {"hex": "#4F8A34", "matiere": "feuille"},
    "sombre": {"hex": "#232A17", "matiere": "peau"},
    "oeil": {"hex": "#8A5A14", "matiere": "peau"},
}
C = V((0, .85, 4.6))                 # base du dôme
RX, RY, RZ = 5.1, 5.45, 4.1


def dome(a, e, g=0.0):
    """a = azimut (0 = arrière, pi = avant), e = hauteur (0 = bord, pi/2 = sommet)."""
    k = max(0.0, math.cos(e)) ** .8
    return C + V((math.sin(a) * (RX + g) * k, math.cos(a) * (RY + g) * k, math.sin(e) * (RZ + g)))


def ecusson(m, coins, role, ep=.34):
    """Plaque bombée à biseau, posée sur le dôme (coins en (azimut, hauteur))."""
    cm = (sum(a for a, _ in coins) / len(coins), sum(e for _, e in coins) / len(coins))
    bas = [dome(a, e) for a, e in coins]
    haut = [dome(cm[0] + (a - cm[0]) * .74, cm[1] + (e - cm[1]) * .72, ep) for a, e in coins]
    c = dome(*cm, ep + .14)
    n = len(coins)
    for i in range(n):
        j = (i + 1) % n
        q = [bas[i], bas[j], haut[j], haut[i]]
        face(m, role, q, sum(q, V()) / 4 - C)
        face(m, role, [haut[i], haut[j], c], c - C)


def creneaux(m, centre, larg, z, nb=3, h=.34, role="sable"):
    cx, cy = centre
    d = larg / 2 - .14
    for i in range(nb):
        t = -d + 2 * d * i / (nb - 1)
        for x, y in ((t, -d), (t, d), (-d, t), (d, t)):
            boite(m, role, (cx + x, cy + y, z + h / 2), (.3, .3, h), biseau=0)


def arbre(m, p, k=1.0):
    p = V(p)
    tube(m, "bois", [p - V((0, 0, .5)), p + V((.08, 0, .55 * k)), p + V((0, .05, 1.0 * k))], [.2 * k, .15 * k, .09 * k], n=5)
    for d, r in (((0, 0, 1.45), .72), ((.5, .15, 1.1), .48), ((-.48, -.12, 1.15), .5)):
        m.bloc("feuille" if d[0] <= 0 else "mousse", p + V(d) * k, (r * k, r * k, r * .75 * k), n=8, bruit=.14)


def patte(m, art, base, dirn):
    """Griffes de pierre claires au bout d'un pied."""
    for k in (-1, 0, 1):
        x = base.x + k * .72
        m.griffe("creme", (x, base.y - 1.35 + abs(k) * .2, .5), (k * .22 + dirn, -1, -.1), .85, .34, chute=.4)


def ecaille(m, c, n, r, role="olive"):
    c, n = V(c), V(n).normalized()
    revolution(m, role, [(r, -.12), (r * .72, .13), (0, .19)], n=6, axe=n, centre=c)


def baliste(m, p, d):
    p, d = V(p), V(d).normalized()
    s = d.cross(V((0, 0, 1))).normalized()
    for k in (-1, 1):
        boite(m, "bois", p + s * k * .35 + V((0, 0, .25)), (.18, .18, .5), biseau=.1)
        m.loft([(p + s * k * .42 + V((0, 0, .18)), .28, .28), (p + s * k * .6 + V((0, 0, .18)), .28, .28)], "bronze", n=8, debut="plat", fin="plat", cote=d)
    boite(m, "bois", p + V((0, 0, .65)) + d * .15, (.34, 2.0, .28), avant=d)
    arc = [p + d * (.85 - abs(t) * .55) + s * t + V((0, 0, .72)) for t in (-1.25, -.75, 0, .75, 1.25)]
    tube(m, "bronze", arc, [.07, .12, .18, .12, .07], n=5, cote=(0, 0, 1))
    tube(m, "creme", [arc[0], p - d * .5 + V((0, 0, .75)), arc[-1]], .035, n=4, cote=(0, 0, 1))
    tube(m, "bois", [p - d * .7 + V((0, 0, .86)), p + d * 1.6 + V((0, 0, .86))], .07, n=5, cote=s)
    m.corne("creme", [p + d * 1.55 + V((0, 0, .86)), p + d * 2.1 + V((0, 0, .86))], .18, n=4, cote=s)


def cascade(m, pts, larg, cote):
    """Ruban d'eau plat le long de `pts`, avec deux filets d'écume et des éclaboussures au pied."""
    pts, c = [V(p) for p in pts], V(cote).normalized()
    n = len(pts)
    m.loft([(p, larg * (.8 + .4 * i / (n - 1)), .14) for i, p in enumerate(pts)], "eau", n=6, debut="plat", fin="plat", cote=c)
    d = V((pts[-1].x, pts[-1].y - C.y, 0)).normalized()
    for k in (-.5, .45):
        tube(m, "creme", [p + c * larg * k + d * .13 for p in pts[1:]], .08, n=4, cote=c)
    for k, r in ((-1.0, .42), (-.35, .3), (.3, .48), (.95, .34)):
        m.bloc("creme" if r < .4 else "eau", pts[-1] + c * k * larg + d * .15 + V((0, 0, -.05)), (r, r, r * .6), n=6, bruit=.18)


def modele(m):
    for nom, p in (("Racine", (0, 0, 0)), ("Bassin", (0, 3.0, 4.2)), ("Colonne", (0, .8, 4.6)), ("Poitrine", (0, -1.8, 4.4)),
                   ("Cou", (0, -4.3, 4.6)), ("Tete", (0, -6.2, 5.3)), ("Machoire", (0, -6.6, 4.5)), ("Queue1", (0, 5.6, 3.9)), ("Queue2", (0, 7.2, 3.2))):
        m.pivot(nom, p)
    # ---------------------------------------------------------------- ventre (sous la carapace)
    for art, a, b in (("Poitrine", -3.8, -.6), ("Bassin", .9, 4.8)):
        with m.art(art):
            L(m, [((0, a, 4.0), 3.0, 1.2), ((0, (a + b) / 2, 3.8), 3.6, 1.4), ((0, b, 4.0), 3.0, 1.2)], "sable", n=10, debut="rond", fin="rond")
    # ---------------------------------------------------------------- carapace : un seul bloc rigide, avec la cité
    with m.art("Colonne"):
        A = [k / 20 * math.tau for k in range(20)]
        E = [0, .3, .62, .95, 1.25]
        for j in range(4):
            for k in range(20):
                q = [dome(A[k], E[j]), dome(A[(k + 1) % 20], E[j]), dome(A[(k + 1) % 20], E[j + 1]), dome(A[k], E[j + 1])]
                face(m, "mousse", q, sum(q, V()) / 4 - C)
        sommet = dome(0, math.pi / 2)
        for k in range(20):
            face(m, "mousse", [dome(A[k], E[4]), dome(A[(k + 1) % 20], E[4]), sommet], (0, 0, 1))
            face(m, "sable", [dome(A[k], 0), dome(A[(k + 1) % 20], 0), C + V((0, 0, -.7))], (0, 0, -1))
        for j, (e0, e1, nb) in enumerate(((.03, .34, 16), (.34, .68, 13), (.68, 1.02, 10))):
            for k in range(nb):
                a, w = (k + .5 * (j % 2)) / nb * math.tau, math.tau / nb
                ecusson(m, [(a - w * .5, e0 + .07), (a, e0), (a + w * .5, e0 + .07), (a + w * .5, e1 - .03), (a, e1 + .04), (a - w * .5, e1 - .03)],
                        "olive" if (k + j) % 3 else "mousse")
        tube(m, "olive", [dome(k / 24 * math.tau, 0, .22) for k in range(25)], .42, n=6, cote=(0, 0, 1))
        tube(m, "sable", [dome(k / 24 * math.tau, 0, -.1) + V((0, 0, -.45)) for k in range(25)], .34, n=5, cote=(0, 0, 1))
        for k in range(16):
            a = (k + .5) / 16 * math.tau
            m.corne("creme", [dome(a, .02, .4), dome(a, .02, 1.0) + V((0, 0, -.15))], .25, n=4, cote=(0, 0, 1))
        # ------------------------------------------------------ terrasse et ziggourat
        boite(m, "sable", (0, .6, 8.25), (5.9, 5.9, 1.1), biseau=.05)
        boite(m, "brique", (0, .6, 8.85), (6.1, 6.1, .2), biseau=0)
        z = 8.9
        for i, larg in enumerate((4.7, 3.75, 2.85, 2.05)):
            boite(m, "sable", (0, .6, z + .46), (larg, larg, .92), biseau=.05)
            boite(m, "brique", (0, .6, z + .68), (larg + .08, larg + .08, .3), biseau=0)
            boite(m, "creme", (0, .6, z + .94), (larg + .2, larg + .2, .13), biseau=0)
            for x in (-.34, .34):
                for s in (-1, 1):
                    boite(m, "sombre", (s * (larg / 2 + .04), .6 + x * larg, z + .3), (.08, .22, .34), biseau=0)
            z += .92
        # sanctuaire crénelé
        boite(m, "sable", (0, .6, z + .65), (1.55, 1.5, 1.3), biseau=.06)
        boite(m, "sombre", (0, -.18, z + .5), (.55, .14, .9), biseau=0)
        boite(m, "brique", (0, .6, z + 1.34), (1.85, 1.8, .2), biseau=0)
        creneaux(m, (0, .6), 1.85, z + 1.42, 3, .36)
        # grand escalier de façade et de dos
        for s in (-1, 1):
            for i in range(14):
                t = i / 13
                boite(m, "creme" if i % 2 else "sable", (0, .6 + s * (3.05 - t * 1.95), 9.0 + t * 3.5), (1.15, .45, .3), biseau=0)
            for x in (-.72, .72):
                tube(m, "brique", [(x, .6 + s * 3.2, 9.0), (x, .6 + s * 1.1, 12.75)], .17, n=4, cote=(1, 0, 0))
        # ------------------------------------------------------ tourelles et balistes
        for x, y in ((-3.35, -2.35), (3.35, -2.35), (-3.35, 3.55), (3.35, 3.55)):
            boite(m, "sable", (x, y, 7.75), (1.55, 1.55, 2.3), biseau=.07)
            boite(m, "brique", (x, y, 8.65), (1.66, 1.66, .2), biseau=0)
            boite(m, "creme", (x, y, 8.98), (1.85, 1.85, .2), biseau=0)
            creneaux(m, (x, y), 1.85, 9.05, 3, .36)
            boite(m, "sombre", (x, y + (-.79 if y < 0 else .79), 8.0), (.28, .1, .5), biseau=0)
            baliste(m, (x, y, 9.15), (x * .9, -1.6 if y < 0 else 1.6, 0))
        # ------------------------------------------------------ jardins suspendus
        for x, y, z, k in ((-4.0, -.5, 7.2, 1.15), (4.0, 1.7, 7.2, 1.15), (-3.7, 2.1, 7.55, .9), (3.7, -1.0, 7.55, .9), (-1.9, -2.3, 8.85, .8), (1.9, 3.5, 8.85, .9), (-2.0, 3.6, 8.85, .75), (2.0, -2.3, 8.85, .75)):
            if z < 8:
                boite(m, "sable", (x, y, z - .35), (1.45, 1.45, .7), biseau=.1)
                boite(m, "feuille", (x, y, z + .05), (1.55, 1.55, .18), biseau=.1)
            arbre(m, (x, y, z + .2), k)
            d = V((x, y - C.y, 0)).normalized()
            s = d.cross(V((0, 0, 1)))
            for j in (-.45, .4):
                p = V((x, y, z)) + d * .78 + s * j
                tube(m, "feuille", [p, p + d * .2 + V((0, 0, -.6)), p + d * .28 + V((0, 0, -1.2 - j * .5))], [.11, .09, .03], n=4)
        # ------------------------------------------------------ bassins et cascades
        for s in (-1, 1):
            boite(m, "eau", (s * 2.6, -.2, 8.99), (1.3, 1.3, .1), biseau=0)
            cascade(m, [(s * 2.6, -.2, 9.02), (s * 3.9, -.3, 8.35), (s * 5.05, -.45, 6.9), (s * 5.85, -.55, 5.1), (s * 6.05, -.6, 2.8), (s * 6.1, -.6, .3)], .85, (0, 1, 0))
        boite(m, "eau", (0, 4.0, 8.99), (1.2, 1.1, .1), biseau=0)
        cascade(m, [(0, 3.9, 9.02), (0, 5.1, 8.0), (0, 6.25, 6.2), (0, 6.75, 4.5), (0, 6.85, 3.6)], .6, (1, 0, 0))
        boite(m, "eau", (0, -2.55, 8.99), (.8, .7, .1), biseau=0)
    # ---------------------------------------------------------------- cou et grosse tête au bec crochu
    with m.art("Cou"):
        L(m, [((0, -2.7, 4.15), 1.5, 1.3), ((0, -4.0, 4.3), 1.7, 1.45), ((0, -5.0, 4.6), 1.45, 1.3), ((0, -6.4, 5.2), 1.35, 1.25)], "peau", n=12, debut="rond", fin="rond", bruit=.04)
        for y, z, r in ((-4.6, 4.45, 1.52), (-5.4, 4.75, 1.42)):
            tube(m, "olive", [(math.sin(a) * r, y + math.cos(a) * 0, z + math.cos(a) * r * .9) for a in (-2.2, -1.5, -.75, 0, .75, 1.5, 2.2)], .14, n=5, cote=(0, 1, 0))
    with m.art("Tete"):
        L(m, [((0, -5.7, 5.3), 1.35, 1.2), ((0, -6.8, 5.55), 1.85, 1.5), ((0, -7.9, 5.4), 1.65, 1.22), ((0, -8.8, 5.15), 1.12, .82), ((0, -9.3, 5.0), .72, .52)],
          "peau", n=14, debut="rond", fin="rond", bruit=.025, exposant=.9)
        # bec : pointe crochue et lèvre claire
        L(m, [((0, -8.9, 5.12), .86, .55), ((0, -9.55, 4.95), .56, .42), ((0, -9.8, 4.5), .22, .26)], "olive", n=10, debut="rien", fin="rond")
        m.corne("creme", [(0, -9.7, 4.6), (0, -9.82, 4.28), (0, -9.68, 3.98)], .2, n=5)
        for x, y, z, r in ((0, -7.1, 7.0, .55), (0, -8.1, 6.55, .42), (.75, -6.7, 6.95, .45), (-.75, -6.7, 6.95, .45), (0, -6.1, 6.75, .5)):
            p = sur_peau(m, (x, y, 12), (0, 0, -1))
            if p:
                ecaille(m, p[0], p[1], r)
        with m.miroir():
            p = sur_peau(m, (.95, -14, 5.7), (0, 1, 0))
            n = (p[1] + V((.1, -1.0, 0))).normalized()
            m.oeil(p[0] + n * .12, n, .48, .4, incl=.2, iris="oeil", contour="sombre", pupille="sombre", reflet="creme", fente=False)
            # arcade lourde au-dessus de l'oeil
            q = p[0] + n * .12
            tube(m, "olive", [q + V((-.66, -.14, .28)), q + V((-.08, -.22, .6)), q + V((.55, .12, .78)), q + V((.82, .7, .66))], [.15, .29, .27, .12], n=7, cote=(0, 1, 0))
            r = sur_peau(m, (.3, -14, 5.2), (0, 1, 0))
            if r:
                m.bloc("sombre", r[0], (.13, .12, .1), n=6)
            for x, y, z, k in ((1.6, -6.4, 4.9, .42), (1.55, -7.3, 4.85, .38), (1.7, -6.9, 5.7, .36), (1.35, -6.0, 5.95, .4)):
                s = sur_peau(m, (8, y, z), (-1, 0, 0))
                if s:
                    ecaille(m, s[0], s[1], k)
            pts = [(.04, -9.72, 4.52), (.55, -9.28, 4.62), (1.1, -8.55, 4.6), (1.5, -7.75, 4.65), (1.68, -7.0, 5.0)]
            bouche = []
            for q in pts:
                s = sur_peau(m, (q[0] * 6, q[1] * 1 - (6 - q[0] * 3), q[2]), (V(q) - V((q[0] * 6, q[1] - (6 - q[0] * 3), q[2]))).normalized())
                bouche.append(s[0] + s[1] * .05 if s else V(q))
            tube(m, "sombre", bouche, [.09, .1, .1, .09, .05], n=5, cote=(0, 0, 1))
    with m.art("Machoire"):
        L(m, [((0, -6.3, 4.5), 1.25, .52), ((0, -7.6, 4.35), 1.35, .52), ((0, -8.6, 4.4), .92, .4), ((0, -9.25, 4.45), .42, .26)], "sable", n=12, debut="rond", fin="rond", bruit=.025)
    # ---------------------------------------------------------------- pattes en colonnes écaillées
    for nom, p in (("EpauleAv", (3.4, -2.8, 4.4)), ("CoudeAv", (4.9, -3.3, 2.7)), ("PatteAv", (5.0, -3.7, 1.1)),
                   ("HancheAr", (3.3, 3.6, 4.3)), ("GenouAr", (4.7, 3.8, 2.6)), ("PatteAr", (4.8, 4.0, 1.0))):
        m.pivot2(nom, p)
    with m.miroir():
        for h, b, pied, e, g, p in (("EpauleAvG", "CoudeAvG", "PatteAvG", V((3.4, -2.8, 4.4)), V((4.95, -3.35, 2.7)), V((5.0, -3.75, 1.0))),
                                    ("HancheArG", "GenouArG", "PatteArG", V((3.3, 3.6, 4.3)), V((4.7, 3.8, 2.6)), V((4.8, 3.95, 1.0)))):
            with m.art(h):
                L(m, [(e + V((-.7, 0, .1)), 1.1, 1.1), (e.lerp(g, .45), 1.4, 1.4), (g, 1.15, 1.15)], "peau", n=10, debut="rond", fin="rond", bruit=.05)
            with m.art(b):
                L(m, [(g, 1.2, 1.2), (g.lerp(p, .55), 1.15, 1.2), (p, 1.32, 1.36)], "peau", n=10, debut="rond", fin="rond", bruit=.05)
                for dx, dy, dz, r in ((0, -1, .65, .55), (.7, -.75, .2, .48), (-.6, -.85, .05, .44), (1, 0, .55, .55), (.95, .5, -.2, .46), (.2, -1, -.35, .45), (.7, -.7, 1.0, .4)):
                    d = V((dx, dy, 0)).normalized()
                    s = sur_peau(m, g.lerp(p, .5) + V((0, 0, dz)) + d * 4, -d)
                    if s:
                        ecaille(m, s[0], s[1], r)
            with m.art(pied):
                L(m, [((p.x, p.y, 1.3), 1.3, 1.3), ((p.x, p.y - .25, .7), 1.5, 1.6), ((p.x, p.y - .3, .06), 1.48, 1.62)], "peau", n=12, debut="rien", fin="plat", cote=(1, 0, 0))
                patte(m, pied, p, .05)
    # ---------------------------------------------------------------- queue à massue
    with m.art("Queue1"):
        L(m, [((0, 4.9, 4.2), 1.3, 1.1), ((0, 6.3, 3.7), 1.0, .9), ((0, 7.3, 3.2), .82, .76)], "peau", n=10, debut="rond", fin="rond", bruit=.04)
        for y, z in ((6.0, 4.5), (7.0, 3.95)):
            m.corne("creme", [(0, y, z - .2), (0, y + .3, z + .55)], .34, n=5)
    with m.art("Queue2"):
        L(m, [((0, 7.2, 3.2), .8, .74), ((0, 8.3, 2.9), .65, .62)], "peau", n=10, debut="rond", fin="rond")
        c = V((0, 9.2, 2.95))
        m.bloc("olive", c, (1.2, 1.2, 1.1), n=10, k=4, bruit=.06)
        for d in ((1, 0, .1), (-1, 0, .1), (0, 1, .1), (0, .1, 1), (.7, .65, .5), (-.7, .65, .5), (.75, -.1, .7), (-.75, -.1, .7), (.7, .6, -.45), (-.7, .6, -.45)):
            d = V(d).normalized()
            m.corne("creme", [c + d * .9, c + d * 1.85], .36, n=5)


THEME = "nature"
COULEURS_EFFET = ((63, 193, 201), (143, 163, 94))
JEU = {"m1": "morsure", "allure": "lourd", "cone": {"variante": "onde", "effet": "repousse"}, "charge": {"variante": "roulade"}}
