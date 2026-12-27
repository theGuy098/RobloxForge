"""Épouvantail citrouille (fiche 26) : grande courge à visage allumé, chapeau pointu cassé, habits rapiécés, paille, faux et corbeau."""
from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "epouvantail_citrouille", "Bipede", 8, 4700, "commun"
ARTICULATIONS_EN_PLUS = {}
MATIERES = {
    "courge": {"hex": "#E8761F", "matiere": "champignon"},
    "courge_c": {"hex": "#F08A2B", "matiere": "champignon"},
    "creux": {"hex": "#8C3A10", "matiere": "champignon"},
    "feu": {"hex": "#FFE55C", "matiere": "lueur"},
    "tige": {"hex": "#5A7D2A", "matiere": "ecorce"},
    "brun": {"hex": "#8C6A43", "matiere": "tissu"},
    "brun_s": {"hex": "#6B4D30", "matiere": "tissu"},
    "brun_c": {"hex": "#A8835A", "matiere": "tissu"},
    "bois": {"hex": "#7A5332", "matiere": "ecorce"},
    "paille": {"hex": "#D9B65C", "matiere": "poil"},
    "corde": {"hex": "#C29A55", "matiere": "cuir"},
    "violet": {"hex": "#4B2E5E", "matiere": "tissu"},
    "acier": {"hex": "#B9C0C8", "matiere": "metal"},
    "acier_s": {"hex": "#7E8792", "matiere": "metal"},
    "plume": {"hex": "#2E2A44", "matiere": "plume"},
    "plume_s": {"hex": "#1D1A2C", "matiere": "plume"},
    "bec": {"hex": "#55505F", "matiere": "os"},
}

CT = V((0, 0, 5.95))          # centre de la courge
PROF = ((-1.08, 0.55), (-0.85, 0.98), (-0.45, 1.24), (0.05, 1.30), (0.5, 1.20), (0.85, 0.92), (1.0, 0.55))


def rayon(z):
    z -= CT.z
    for (a, ra), (b, rb) in zip(PROF, PROF[1:]):
        if z <= b:
            return ra + (rb - ra) * max(0, z - a) / (b - a)
    return PROF[-1][1]


def devant(x, z, d=0.05):
    r = rayon(z)
    return V((x, -(max(r * r - x * x, 0.04) ** 0.5) * 1.02 - d, z))


def decoupe(m, role, haut, bas, d):
    """Bande découpée sur le devant de la courge : listes (x, z) du haut et du bas, mêmes x."""
    for (x0, z0), (x1, z1), (_, b0), (_, b1) in zip(haut, haut[1:], [(0, q) for q in bas], [(0, q) for q in bas[1:]]):
        face(m, role, [devant(x0, z0, d), devant(x1, z1, d), devant(x1, b1, d), devant(x0, b0, d)], (0, -1, 0))


def courge(m):
    n = 36
    A = []
    for z, r in PROF:
        A.append([CT + V((math.cos(t / n * math.tau) * r * k, math.sin(t / n * math.tau) * r * k, z))
                  for t in range(n) for k in [(1.06, 1.02, 0.91)[t % 3]]])
    for i in range(len(A) - 1):
        for t in range(n):
            j = (t + 1) % n
            q = [A[i][t], A[i][j], A[i + 1][j], A[i + 1][t]]
            face(m, "courge_c" if t % 6 < 3 else "courge", q, sum(q, V()) / 4 - CT)
    for k, h, v in ((0, -1.12, -1), (-1, 1.02, 1)):
        for t in range(n):
            face(m, "creux", [A[k][t], A[k][(t + 1) % n], CT + V((0, 0, h))], (0, 0, v))
    # yeux en triangle furieux : coin intérieur bas
    for s in (1, -1):
        for role, k, d in (("creux", 1.25, 0.07), ("feu", 1.0, 0.11)):
            c = V((s * 0.50, 0, 6.2))
            pts = [(s * 0.14, 6.08), (s * 0.90, 6.52), (s * 0.82, 6.14), (s * 0.48, 5.96)]
            face(m, role, [devant(c.x + (x - c.x) * k, c.z + (z - c.z) * k, d) for x, z in pts], (0, -1, 0))
    for role, k, d in (("creux", 1.35, 0.07), ("feu", 1.0, 0.11)):
        face(m, role, [devant(x * k, 5.82 + (z - 5.82) * k, d) for x, z in ((-0.18, 5.70), (0.18, 5.70), (0, 5.98))], (0, -1, 0))
    xs = [-0.92, -0.68, -0.48, -0.30, -0.12, 0.12, 0.30, 0.48, 0.68, 0.92]
    haut = [5.78, 5.46, 5.56, 5.32, 5.46, 5.46, 5.32, 5.56, 5.46, 5.78]
    bas = [5.70, 5.28, 5.10, 5.14, 4.98, 4.98, 5.14, 5.10, 5.28, 5.70]
    decoupe(m, "creux", list(zip(xs, [h + 0.08 for h in haut])), [b - 0.08 for b in bas], 0.07)
    decoupe(m, "feu", list(zip(xs, haut)), bas, 0.11)


def chapeau(m):
    revolution(m, "brun", [(1.05, 6.72), (1.80, 6.62), (1.85, 6.76), (1.05, 6.96)], n=16)
    revolution(m, ["violet"], [(1.08, 6.9), (0.95, 7.22)], n=16)
    L(m, [((0, 0, 7.18), .95, .95), ((0.02, 0, 7.6), .66, .66), ((0.1, 0.05, 8.0), .38, .38), ((0.42, 0.1, 8.22), .2, .2), ((0.85, 0.12, 8.02), .02, .02)],
      "brun", n=10, debut="rien", fin="pointe")
    for x, z in ((-0.25, 7.55),):
        face(m, "brun_c", [(x - .25, -.78, z - .22), (x + .24, -.74, z - .25), (x + .22, -.60, z + .22), (x - .2, -.62, z + .24)], (0, -1, .4))


def paille(m, c, axe, r, nb, long_, l=0.13):
    collerette(m, "paille", c, axe, r, r, nb, long_, l, 0.06, ouverture=0.55, n=3)


def corbeau(m):
    c = V((1.55, 0.05, 5.45))
    L(m, [(c + V((0, .75, -.28)), .06, .03), (c + V((0, .35, -.05)), .24, .24), (c + V((0, -.05, .08)), .34, .36), (c + V((0, -.3, .3)), .22, .24)], "plume", n=8)
    m.bloc("plume", c + V((0, -.38, .52)), (.25, .27, .25), n=8, k=2)
    m.corne("bec", [c + V((0, -.56, .52)), c + V((0, -.95, .42))], .11)
    for s in (1, -1):
        m.bloc("feu", c + V((s * .21, -.52, .58)), (.055, .055, .055), n=5, k=1)
        for k in range(3):
            plume(m, "plume_s", c + V((s * .27, -.1 + k * .12, .18 - k * .09)), (s * .1, 1, -.35), .62, .13, .04, (s * .3, 0, 1))
        tube(m, "bec", [c + V((s * .12, 0, -.25)), c + V((s * .12, -.03, -.55))], .045, n=4)


def modele(m):
    m.pivot("Racine", (0, 0, 0))
    m.pivot("Bassin", (0, 0, 2.9))
    m.pivot("Poitrine", (0, 0, 3.7))
    m.pivot("Cou", (0, 0, 4.8))
    m.pivot("Tete", (0, 0, 5.0))
    with m.art("Tete"):
        courge(m)
        chapeau(m)
        L(m, [((0, 0, 6.95), .2, .2), ((-.1, 0, 7.15), .16, .16)], "tige", n=6)
    with m.art("Cou"):
        L(m, [((0, 0, 4.75), .3, .3), ((0, 0, 5.1), .26, .26)], "bois", n=6)
    with m.art("Bassin"):
        L(m, [((0, 0, 2.55), .68, .46), ((0, 0, 3.0), .74, .50), ((0, 0, 3.35), .66, .44)], "brun_s", n=12, cote=(1, 0, 0))
    with m.art("Poitrine"):
        L(m, [((0, 0, 3.15), .98, .66), ((0, 0, 3.55), .76, .52), ((0, 0, 4.2), .82, .56), ((0, 0, 4.8), .90, .52), ((0, 0, 5.05), .4, .34)],
          "brun", n=12, cote=(1, 0, 0), debut="rien")
        for k in range(18):                                              # bas de chemise déchiré
            a = k / 18 * math.tau
            x, y = math.cos(a), math.sin(a)
            face(m, "brun", [(x * .97 - y * .17, y * .66 + x * .12, 3.2), (x * .97 + y * .17, y * .66 - x * .12, 3.2),
                             (x * 1.07, y * .74, 2.72 + .18 * (k % 2))], (x, y, 0))
        for z in (3.55, 3.68):
            revolution_pts = [V((math.cos(k / 12 * math.tau) * .82, math.sin(k / 12 * math.tau) * .57, z)) for k in range(13)]
            tube(m, "corde", revolution_pts, .07, n=4)
        tube(m, "corde", [(.15, -.6, 3.6), (.28, -.72, 3.15), (.34, -.74, 2.8)], .06, n=5)
        for c, x, y, z, w in (("violet", .38, -.585, 4.22, .2), ("brun_c", -.42, -.55, 3.98, .17), ("violet", -.3, .60, 4.1, .24)):
            boite(m, c, (x, y, z), (w * 2, .08, w * 2))
        paille(m, (0, 0, 4.98), (0, 0, -1), .55, 18, .68, .18)
        # cape violette rapiécée, bas en lambeaux
        haut = [(-.95, .42, 4.9), (-.32, .60, 4.95), (.32, .60, 4.95), (.95, .42, 4.9)]
        milieu = [(-1.45, .72, 3.8), (-.5, .92, 3.8), (.5, .92, 3.8), (1.45, .72, 3.8)]
        bas = [(-1.8, .9, 2.55), (-.6, 1.15, 2.8), (.6, 1.15, 2.8), (1.8, .9, 2.55)]
        for a, b in ((haut, milieu), (milieu, bas)):
            for i in range(3):
                m.plaque("violet", [a[i], a[i + 1], b[i + 1], b[i]], .07)
        for i in range(3):
            a, b = V(bas[i]), V(bas[i + 1])
            for k in range(2):
                p, q = a.lerp(b, k / 2), a.lerp(b, (k + 1) / 2)
                m.plaque("violet", [p, q, (p + q) / 2 + V((0, .06, -.45))], .06)
        boite(m, "brun_c", (.45, 1.0, 3.45), (.45, .1, .45))
    for c, s in (("G", 1), ("D", -1)):
        e, k, p = V((s * .82, 0, 4.62)), V((s * 1.75, 0, 4.38)), V((s * 2.55, -.1, 4.25))
        m.pivot("Epaule" + c, e)
        m.pivot("Coude" + c, k)
        m.pivot("Main" + c, p)
        with m.art("Epaule" + c):
            L(m, [(e - V((s * .2, 0, 0)), .34, .34), (e.lerp(k, .5), .28, .28), (k, .24, .24)], "brun", n=8)
        with m.art("Coude" + c):
            L(m, [(k, .24, .24), (k.lerp(p, .6), .30, .30), (p - V((s * .1, 0, 0)), .34, .34)], "brun", n=8)
            paille(m, p - V((s * .15, 0, 0)), (s, 0, 0), .24, 9, .46, .12)
            tube(m, "corde", [p - V((s * .2, 0, -.32)), p + V((-s * .2, -.32, 0)), p - V((s * .2, 0, .32)), p + V((-s * .2, .32, 0)), p - V((s * .2, 0, -.32))], .05, n=4)
    with m.art("MainG"):                                                 # main de brindilles ouverte
        p = V((2.6, -.1, 4.25))
        tube(m, "bois", [p - V((.15, 0, 0)), p + V((.35, -.02, 0))], [.16, .2], n=5)
        for dx, dz in ((.62, .42), (.82, .12), (.76, -.22), (.5, -.46), (.15, .4)):
            a = p + V((.3, -.02, 0))
            b = a + V((dx * .65, -.1, dz * .65))
            tube(m, "bois", [a, b, b + V((dx * .2, -.28, dz * .05 - .14))], [.10, .08, .025], n=4)
    with m.art("MainD"):
        p, x = V((-2.62, -.15, 4.25)), -2.78
        poing(m, "bois", V((x, -.2, 4.25)), (0, 0, 1), (-1, 0, 0), .34)
        tube(m, "bois", [p + V((.12, 0, 0)), (x + .05, -.18, 4.25)], .16, n=7)
        tube(m, "bois", [(x + .05, -.2, .12), (x - .07, -.2, 1.5), (x + .06, -.2, 2.9), (x, -.2, 4.25), (x - .08, -.2, 5.6), (x + .02, -.2, 6.9), (x, -.2, 7.35)],
             [.10, .12, .11, .13, .11, .13, .11], n=6)
        for z in (6.78, 7.0):
            tube(m, "corde", [(x + math.cos(k / 8 * math.tau) * .17, -.2 + math.sin(k / 8 * math.tau) * .17, z + .03 * k / 8) for k in range(9)], .05, n=4)
        # lame : arc qui part du manche vers l'extérieur et retombe
        dos = [(x, 7.35), (x - 1.0, 7.62), (x - 2.15, 7.3), (x - 3.0, 6.35), (x - 3.4, 4.85)]
        fil = [(x, 6.78), (x - .95, 7.05), (x - 1.95, 6.78), (x - 2.75, 5.95), (x - 3.4, 4.85)]
        for i in range(4):
            a, b = dos[i], dos[i + 1]
            c, d = fil[i + 1], fil[i]
            mil = lambda u, v: ((u[0] + v[0]) / 2, -.26, (u[1] + v[1]) / 2)
            m.plaque("acier_s", [(a[0], -.2, a[1]), (b[0], -.2, b[1]), mil(b, c), mil(a, d)], .10, normale=(0, -1, 0))
            pts = [mil(a, d), mil(b, c), (c[0], -.2, c[1]), (d[0], -.2, d[1])]
            m.plaque("acier", pts if i < 3 else pts[:3], .08, normale=(0, -1, 0))
    for c, s in (("G", 1), ("D", -1)):
        h, g, p = V((s * .45, 0, 2.85)), V((s * .80, -.08, 1.7)), V((s * 1.05, 0, .62))
        for n, q in (("Hanche", h), ("Genou", g), ("Pied", p)):
            m.pivot(n + c, q)
        with m.art("Hanche" + c):
            L(m, [(h + V((0, 0, .2)), .34, .34), (h.lerp(g, .5), .39, .39), (g, .32, .32)], "brun_s", n=8)
        with m.art("Genou" + c):
            L(m, [(g, .32, .32), (g.lerp(p, .55), .36, .36), (p, .34, .34)], "brun_s", n=8)
            boite(m, "violet" if s > 0 else "brun_c", g.lerp(p, .2 if s > 0 else .5) + V((0, -.36, 0)), (.34, .08, .36))
            paille(m, p + V((0, 0, .12)), (0, 0, -1), .26, 10, .48, .14)
        with m.art("Pied" + c):
            tube(m, "bois", [p, (s * 1.08, 0, .25)], [.17, .17], n=7)
            L(m, [((s * 1.05, .22, .2), .2, .18), ((s * 1.12, -.2, .22), .34, .22), ((s * 1.2, -.62, .14), .22, .12)], "brun", n=8, cote=(1, 0, 0))
    with m.art("Poitrine"):
        tube(m, "corde", [(.85, -.45, 4.9), (.6, -.6, 4.4), (-.6, -.6, 3.75)], .05, n=4)
    with m.art("EpauleG"):
        corbeau(m)


THEME = "nature"
JEU = {"m1": "lame", "allure": "tremblant", "cone": {"variante": "tourbillon", "effet": "saignement"}, "charge": {"variante": "bond"}}
