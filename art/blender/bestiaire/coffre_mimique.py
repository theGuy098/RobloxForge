"""Coffre mimique (fiche 23) : coffre de donjon béant, yeux cyan dans l'ombre, grosse langue rose, crocs, or, quatre pattes griffues."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "coffre_mimique", "Quadrupede", 5, 5000, "rare"
ARTICULATIONS_EN_PLUS = {}
MATIERES = {
    "bois": {"hex": "#8B4A2B", "matiere": "bois"},
    "bois_fonce": {"hex": "#5E2F1C", "matiere": "bois"},
    "or": {"hex": "#F2C14E", "matiere": "metal"},
    "or_fonce": {"hex": "#B8862F", "matiere": "metal"},
    "fer": {"hex": "#8A8F99", "matiere": "metal"},
    "rose": {"hex": "#D63A5A", "matiere": "peau"},
    "gencive": {"hex": "#8E2A41", "matiere": "peau"},
    "ivoire": {"hex": "#F7F1DC", "matiere": "os"},
    "vide": {"hex": "#1A0F12", "matiere": "cuir"},
    "bave": {"hex": "#CFEFFF", "matiere": "cristal"},
    "cyan": {"hex": "#4FD1FF", "matiere": "lueur"},
    "blanc": {"hex": "#E8FBFF", "matiere": "lueur"},
    "rubis": {"hex": "#E0405A", "matiere": "cristal"},
    "saphir": {"hex": "#4FB6F0", "matiere": "cristal"},
}
A = math.radians(36)
H = V((0, 1.5, 3.0))
F = V((0, -math.cos(A), math.sin(A)))
N = V((0, math.sin(A), math.cos(A)))
PROFIL = [(0, 0), (0, .55), (.35, 1.0), (.95, 1.3), (1.55, 1.38), (2.15, 1.3), (2.75, 1.0), (3.1, .55), (3.1, 0)]


def P(x, d, h):
    return H + V((x, 0, 0)) + F * d + N * h


def coque(m, x0, x1, gonfle, roles, bout=None):
    """Tranche du couvercle bombé entre x0 et x1."""
    c = (1.55, .5)
    pr = [(c[0] + (d - c[0]) * gonfle, c[1] + (h - c[1]) * gonfle) for d, h in PROFIL]
    for i in range(len(pr) - 1):
        (d0, h0), (d1, h1) = pr[i], pr[i + 1]
        milieu = P(0, (d0 + d1) / 2, (h0 + h1) / 2) - P(0, *c)
        face(m, roles[i % len(roles)], [P(x0, d0, h0), P(x1, d0, h0), P(x1, d1, h1), P(x0, d1, h1)], milieu)
    face(m, "vide", [P(x0, pr[0][0], pr[0][1]), P(x1, pr[0][0], pr[0][1]), P(x1, pr[-1][0], pr[-1][1]), P(x0, pr[-1][0], pr[-1][1])], -N)
    for x, s in ((x0, -1), (x1, 1)):
        face(m, bout or roles[0], [P(x, d, h) for d, h in pr], (s, 0, 0))


def clou(m, p, r=.09, role="ivoire"):
    m.bloc("fer" if role == "ivoire" else role, p, (r, r, r), n=4, k=1)


def pave(m, role, c, t):
    c, (l, p, h) = V(c), t
    m.loft([(c - V((0, 0, h / 2)), l / 2 * 1.41, p / 2 * 1.41), (c + V((0, 0, h / 2)), l / 2 * 1.41, p / 2 * 1.41)], role, n=4, phase=.5, debut="plat", fin="plat")


def dent(m, base, d, long, r):
    b, d = V(base), V(d).normalized()
    m.loft([(b, r, r * .7), (b + d * long * .5, r * .75, r * .55), (b + d * long, 0, 0)], "ivoire", n=4, debut="plat", fin="pointe")


def anneau_tube(m, role, centre, u, v, r, ep, n=8):
    c, u, v = V(centre), V(u), V(v)
    tube(m, role, [c + u * math.cos(t / n * math.tau) * r + v * math.sin(t / n * math.tau) * r for t in range(n + 1)], ep, n=4, cote=u.cross(v), debut="rien", fin="rien")


def caisse(m):
    with m.art("Poitrine"):
        # quatre parois de planches, fond sombre
        for i, z in enumerate((1.2, 1.7, 2.2, 2.68)):
            r = "bois" if i % 2 == 0 else "bois_fonce"
            pave(m, r, (0, -1.28, z), (4.3, .35, .5))
            pave(m, "bois", (0, 1.28, z), (4.3, .35, .5))
            for s in (-1, 1):
                pave(m, r, (2.05 * s, 0, z), (.35, 2.5, .5))
        pave(m, "bois_fonce", (0, 0, 1.0), (4.3, 2.9, .3))
        pave(m, "vide", (0, 0, 2.55), (3.9, 2.4, .2))
        # cadre d'or bas et haut, montants d'angle cloutés
        for z, e in ((.98, .28), (2.92, .3)):
            for y in (-1.45, 1.45):
                pave(m, "or", (0, y, z), (4.55, .28, e))
            for x in (-2.2, 2.2):
                pave(m, "or", (x, 0, z), (.28, 3.05, e))
        for x in (-2.2, 2.2):
            for y in (-1.45, 1.45):
                boite(m, "or", (x, y, 1.95), (.42, .42, 2.1), biseau=.2)
                for z in (1.05, 2.85):
                    pave(m, "fer", (x, y, z), (.52, .52, .34))
                    clou(m, (x * 1.03, y + (.3 if y > 0 else -.3), z), .1, "or_fonce")
        for x in (-1.25, 1.25):
            pave(m, "fer", (x, -1.5, 1.95), (.36, .12, 2.0))
            pave(m, "fer", (x, 1.5, 1.95), (.36, .12, 2.0))
            for z in (1.4, 2.5):
                clou(m, (x, -1.6, z))
        # plaque à trou de serrure
        boite(m, "or", (0, -1.58, 2.3), (.9, .2, 1.05), biseau=.3)
        m.bloc("vide", (0, -1.7, 2.45), (.17, .07, .17), n=8)
        pave(m, "vide", (0, -1.7, 2.18), (.14, .09, .4))
        for s in (-1, 1):
            pave(m, "fer", (2.34 * s, 0, 2.35), (.16, .55, .4))
            anneau_tube(m, "fer", (2.47 * s, 0, 1.92), (0, 1, 0), (0, 0, 1), .45, .11)
        # trésor : tas de pièces et gemmes dans les coins
        for s in (-1, 1):
            for i, (x, y, z) in enumerate(((1.75, -.9, 2.8), (1.45, -.95, 2.78), (1.65, -.55, 2.9), (1.75, -.9, 2.98), (1.35, -.55, 2.82), (1.8, -.2, 2.82), (1.5, -.8, 3.1))):
                revolution(m, "or" if i % 2 else "or_fonce", [(0, -.06), (.27, -.05), (.27, .06), (0, .07)], n=6, centre=(x * s, y, z), axe=(.15 * s * (i % 3 - 1), -.3 - .1 * (i % 2), 1))
        for x, y, z, r in ((-1.35, -1.05, 3.05, "saphir"), (1.25, -.95, 2.98, "rubis"), (1.85, -.6, 3.15, "saphir")):
            revolution(m, r, [(0, -.22), (.24, .04), (.14, .18), (0, .19)], n=6, centre=(x, y, z), axe=(0, -.3, 1))
        revolution(m, "or", [(0, -.05), (.32, -.04), (.32, .06), (0, .07)], n=9, centre=(1.55, -1.75, 1.05), axe=(0, -1, .2))
        # ombre du fond de la gueule
        L(m, [((0, 1.4, 3.0), 1.95, .25), ((0, .7, 3.3), 1.95, .55), ((0, .25, 3.45), 1.8, .65)], "vide", n=10, exposant=.6, debut="plat", fin="plat")
        # gencive et crocs du bas
        tube(m, "gencive", [(-1.9, .3, 2.98), (-1.9, -1.12, 3.02), (0, -1.18, 3.02), (1.9, -1.12, 3.02), (1.9, .3, 2.98)], .2, n=6, cote=(0, 0, 1))
        for x, l in ((-1.75, .85), (-1.3, .65), (-.95, .5), (.95, .5), (1.3, .7), (1.75, .9)):
            dent(m, (x, -1.22, 3.05), (x * .03, -.12, 1), l, .2)
        for s in (-1, 1):
            for y, l in ((-.6, .55), (-.05, .4)):
                dent(m, (1.9 * s, y, 3.05), (.1 * s, -.1, 1), l, .16)
        # langue : sort de l'ombre, passe la lèvre et pend
        L(m, courbe([((0, .2, 2.85), .55, .16), ((0, -.7, 3.22), .72, .2), ((0, -1.45, 3.38), .78, .23), ((.05, -1.95, 3.02), .75, .2), ((.1, -2.12, 2.35), .66, .17), ((.14, -2.2, 1.75), .55, .15), ((.18, -2.42, 1.42), .3, .12)], k=2),
          "rose", n=10, cote=(1, 0, 0))
        tube(m, "gencive", [(0, -.6, 3.42), (0, -1.42, 3.62), (.05, -2.08, 3.12), (.1, -2.3, 2.35), (.14, -2.36, 1.8)], [.05, .07, .07, .06, .02], n=4, cote=(1, 0, 0))
        for p, l in (((.45, -2.25, 1.75), .7), ((-.5, -2.15, 2.6), .45), ((1.45, -1.42, 2.95), .55), ((1.62, -1.42, 2.95), .3)):
            b = V(p)
            m.loft([(b, .09, .07), (b - V((0, 0, l * .7)), .045, .04), (b - V((0, 0, l)), .1, .08), (b - V((0, 0, l + .14)), 0, 0)], "bave", n=6, fin="pointe")


def couvercle(m):
    with m.art("Tete"):
        coque(m, -2.1, 2.1, 1.0, ["bois_fonce", "bois", "bois_fonce", "bois", "bois_fonce", "bois", "bois", "bois_fonce"])
        for x0, x1 in ((-2.38, -1.96), (1.96, 2.38)):
            coque(m, x0, x1, 1.1, ["or"], "bois")
            x = x0 if x0 < 0 else x1
            q = [P(x, d * 1.05 - .08, h * 1.08) for d, h in PROFIL]
            for a_, b_ in zip(q, q[1:]):
                tube(m, "or", [a_, b_], .14, n=4, debut="plat", fin="plat")
        for x0 in (-1.35, .99):
            coque(m, x0, x0 + .36, 1.05, ["fer"])
        for x in (-2.17, -1.17, 1.17, 2.17):
            for d, h in ((.3, 1.04), (1.55, 1.52), (2.85, 1.04)):
                clou(m, P(x, d, h), .1, "or_fonce" if abs(x) > 2 else "ivoire")
        # bord d'or de la lèvre haute
        tube(m, "or", [P(-2.2, 3.12, .12), P(2.2, 3.12, .12)], .2, n=6)
        for s in (-1, 1):
            tube(m, "or", [P(2.2 * s, .1, .05), P(2.2 * s, 3.1, .12)], .17, n=6)
        for x in (-1.9, 1.9):
            tube(m, "gencive", [P(x, .9, -.08), P(x, 2.9, -.08)], .17, n=6)
        tube(m, "gencive", [P(-2.0, 2.9, -.09), P(2.0, 2.9, -.09)], .18, n=6)
        for x, l in ((-1.8, .95), (-1.35, .65), (-.9, .9), (-.45, .55), (0, .45), (.45, .55), (.9, .9), (1.35, .65), (1.8, .95)):
            dent(m, P(x, 2.92, -.12), -N * 1 + F * .12, l, .21)
        for s in (-1, 1):
            for d, l in ((2.3, .6), (1.75, .45)):
                dent(m, P(1.95 * s, d, -.1), -N + V((.1 * s, 0, 0)), l, .16)
        # ferrure au visage grimaçant
        o = P(0, 3.3, .78)

        def Q(x, z, y=0.0):
            return o + V((x, -y, z))
        m.loft([(Q(0, 0, -.25), .72, .66), (Q(0, 0, .12), .66, .6)], "or", n=8, debut="plat", fin="plat", cote=(1, 0, 0), exposant=.7)
        for s in (-1, 1):
            m.plaque("vide", [Q(.1 * s, .1, .17), Q(.46 * s, .32, .17), Q(.42 * s, .08, .17), Q(.2 * s, .0, .17)], .07)
            tube(m, "or_fonce", [Q(.04 * s, .16, .2), Q(.3 * s, .34, .24), Q(.58 * s, .46, .17)], [.07, .1, .05], n=4)
        m.bloc("or", Q(0, -.04, .2), (.13, .12, .15), n=6)
        m.plaque("vide", [Q(-.4, -.42, .17), Q(-.22, -.2, .17), Q(.22, -.2, .17), Q(.4, -.42, .17), Q(.2, -.34, .17), Q(-.2, -.34, .17)], .07)
        for x in (-.2, .2):
            dent(m, Q(x, -.2, .2), (0, 0, -1), .14, .06)


def yeux(m):
    with m.art("Machoire"):
        for s in (-1, 1):
            y = -.12
            pts = [(.2, 3.55), (.5, 3.42), (.95, 3.62), (1.12, 3.98), (.62, 3.86)]
            m.plaque("cyan", [V((x * s, y, z)) for x, z in pts], .12)
            m.bloc("blanc", (.66 * s, y - .09, 3.66), (.14, .05, .13), n=8)


def pattes(m):
    for nom, hy, pz in (("Av", -1.15, -1.45), ("Ar", 1.0, 1.15)):
        a, b, c = ("EpauleAv", "CoudeAv", "PatteAv") if nom == "Av" else ("HancheAr", "GenouAr", "PatteAr")
        h, g, p = V((1.6, hy, 1.15)), V((2.0, hy - .1, .72)), V((2.02, pz, .3))
        for n_, q in ((a, h), (b, g), (c, p)):
            m.pivot2(n_, q)
        with m.miroir():
            with m.art(a + "G"):
                L(m, [(h, .5, .5), (g, .42, .42)], "bois_fonce", n=8)
            with m.art(b + "G"):
                L(m, [(g, .43, .43), (p, .34, .34)], "bois_fonce", n=8)
            with m.art(c + "G"):
                L(m, [(p + V((0, .2, -.02)), .4, .26), (p + V((0, -.2, -.05)), .46, .25)], "bois_fonce", n=8)
                for dx in (-.28, .03, .34):
                    tube(m, "bois_fonce", [p + V((dx * .5, -.2, 0)), p + V((dx, -.6, -.14))], [.18, .14], n=6)
                    m.griffe("ivoire", p + V((dx, -.58, -.1)), (dx * .4, -1, -.3), .38, .11)


def modele(m):
    m.pivot("Racine", (0, 0, 0))
    m.pivot("Bassin", (0, .8, 1.5))
    m.pivot("Colonne", (0, 0, 1.8))
    m.pivot("Poitrine", (0, -.3, 1.8))
    m.pivot("Cou", tuple(H))
    m.pivot("Tete", tuple(H))
    m.pivot("Machoire", (0, -.12, 3.65))
    m.pivot("Queue1", (0, 1.6, 2.7))
    m.pivot("Queue2", (0, 1.85, 1.75))
    # corps d'un seul bloc (Poitrine) ; bassin et colonne cachés dedans
    with m.art("Bassin"):
        boite(m, "bois_fonce", (0, .7, 1.35), (1.6, .8, .5))
    with m.art("Colonne"):
        boite(m, "bois_fonce", (0, 0, 1.35), (1.6, .8, .5))
    with m.art("Cou"):
        tube(m, "fer", [(-1.9, 1.5, 3.0), (1.9, 1.5, 3.0)], .13, n=6)
        for x in (-1.25, 1.25):
            tube(m, "fer", [(x - .35, 1.55, 3.0), (x + .35, 1.55, 3.0)], .23, n=8)
    caisse(m)
    couvercle(m)
    yeux(m)
    pattes(m)
    # charnières et chaîne-cadenas derrière (la queue)
    with m.art("Queue1"):
        for i, z in enumerate((2.65, 2.3, 1.98)):
            anneau_tube(m, "fer", (0, 1.7, z), (1, 0, 0) if i % 2 else (0, 1, 0), (0, 0, 1), .2, .07, n=8)
    with m.art("Queue2"):
        anneau_tube(m, "fer", (0, 1.74, 1.68), (0, 1, 0), (0, 0, 1), .2, .07, n=8)
        boite(m, "fer", (0, 1.78, 1.2), (.65, .35, .65), biseau=.25)
        m.bloc("vide", (0, 1.96, 1.2), (.1, .05, .14), n=6)


THEME = "ombre"
COULEURS_EFFET = ((242, 193, 78), (79, 209, 255))
JEU = {"m1": "morsure", "allure": "bondissant", "cone": {"variante": "onde", "effet": "etourdit"}, "charge": {"variante": "bond"}}
