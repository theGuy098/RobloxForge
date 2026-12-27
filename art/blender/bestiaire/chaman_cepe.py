"""Chaman cèpe (fiche 08), modèle d'exemple du kit. La capture fait foi : petit corps en poire, chapeau immense basculé vers l'arrière avec huit
fentes et des verrues, 24 lamelles, barbe de mousse à moustache, cape de feuilles en rangs, bâton-crosse avec crâne d'oiseau et fiole."""
import math
import os
import sys

from mathutils import Matrix, Vector as V

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "monstres_v2"))
from sculpture_b import hasard  # noqa: E402

ID = "chaman_cepe"
MORPHOTYPE = "Bipede"
HAUTEUR = 6.5
TRIANGLES = 5400
RANG = "rare"
CENTRE = (0.0, 0.0)                       # l'origine est sous le tronc : le bâton dépasse d'un seul côté
VUE = (24, 5)
ZONE_TETE = ((-1.15, -1.3, 1.7), (1.15, 0.0, 4.4))
ARTICULATIONS_EN_PLUS = {"Chapeau": "Tete", "MiniG": "Chapeau", "MiniD": "Chapeau", "Barbe": "Tete", "Cape": "Poitrine", "CapeBas": "Cape",
                         "Baton": "MainD", "Fiole": "Baton"}
MATIERES = {
    "rouge": {"hex": "#C8452F", "matiere": "champignon", "fibre": 0.15, "facette": 3.0, "degrade": 0.5},
    "rouge_bord": {"hex": "#A93625", "matiere": "champignon", "fibre": 0.15, "facette": 2.0},
    "rouge_mini": {"hex": "#D25B3B", "matiere": "champignon", "fibre": 0.3},
    "verrue": {"hex": "#EED9B4", "matiere": "champignon", "fibre": 0.5, "lisse": True, "ombre": 0.6},
    "chair": {"hex": "#E9D3AC", "matiere": "champignon"},
    "lamelle": {"hex": "#F0DDB6", "matiere": "champignon", "variation": 2.0, "ombre": 0.35},
    "dessous": {"hex": "#A9855C", "matiere": "champignon", "ombre": 0.6},
    "corps": {"hex": "#EBD7B3", "matiere": "bois", "force": 0.55, "echelle": 1.3, "lisse": True, "ombre": 0.4},
    "corps_bas": {"hex": "#C9A67C", "matiere": "bois", "force": 0.6, "echelle": 1.3, "lisse": True, "ombre": 0.8},
    "racine": {"hex": "#8F5F3F", "matiere": "bois", "force": 0.6, "ombre": 0.8},
    "racine_claire": {"hex": "#A87450", "matiere": "bois", "force": 0.6, "ombre": 0.8},
    "barbe": {"hex": "#62883E", "matiere": "poil", "hex2": "#6F9446", "echelle": 0.9, "force": 1.4, "lisse": True, "ombre": 0.8},
    "barbe_claire": {"hex": "#7DA34C", "matiere": "poil", "echelle": 0.8, "force": 1.4, "lisse": True, "ombre": 0.8},
    "barbe_sombre": {"hex": "#4C6E33", "matiere": "poil", "echelle": 0.9, "force": 1.4, "lisse": True, "ombre": 0.8},
    "feuille": {"hex": "#678D41", "matiere": "feuille", "force": 0.7},
    "feuille_claire": {"hex": "#7FA651", "matiere": "feuille", "force": 0.7},
    "feuille_sombre": {"hex": "#4C6E33", "matiere": "feuille", "force": 0.7},
    "baton": {"hex": "#8A5A3B", "matiere": "ecorce", "echelle": 0.9},
    "corde": {"hex": "#5A3826", "matiere": "tissu"},
    "os": {"hex": "#E9DABB", "matiere": "os"},
    "violet": {"hex": "#3E2A3F", "matiere": "peau"},
    "cerne": {"hex": "#3B5A2C", "matiere": "peau", "force": 0.4},
    "verre": {"hex": "#A9C9B4", "matiere": "cristal", "force": 0.6, "lisse": True},
    "bouchon": {"hex": "#A87450", "matiere": "bois"},
    "oeil": {"hex": "#B6FF7A", "matiere": "lueur"},
}

# ------------------------------------------------------------------ chapeau
PC = V((0, 0.12, 4.25))                    # centre du bord du chapeau
RC = 2.5
BASCULE = Matrix.Rotation(math.radians(-14), 3, "X")
PROFIL = ((0.0, 1.93), (0.17, 1.87), (0.34, 1.62), (0.52, 1.24), (0.69, 0.84), (0.85, 0.47), (0.955, 0.17), (1.0, -0.07), (0.965, -0.27))
FENTES = (18, 66, 112, 156, 205, 247, 299, 341)      # degrés ; 270 = devant


def dome(r):
    """Hauteur du dessus du chapeau à la distance r (part du rayon)."""
    for (a, za), (c, zb) in zip(PROFIL[:7], PROFIL[1:8]):
        if r <= c:
            return za + (zb - za) * (r - a) / (c - a)
    return PROFIL[7][1]


def au_chapeau(x, y, z):
    return PC + BASCULE @ V((x, y, z))


def pt(r, a, z, br=0.0):
    k = 1 + br * hasard(round(r, 2), round(a, 2), 1.7)
    return au_chapeau(math.cos(a) * r * RC * k, math.sin(a) * r * RC * k, z + br * 1.6 * hasard(round(a, 2), round(r, 2), 5.1))


def chapeau(m):
    # colonnes : entre deux fentes, deux colonnes ; une fente = une colonne dédoublée qui s'écarte vers le bord
    col = []
    for i, f in enumerate(FENTES):
        g = FENTES[(i + 1) % len(FENTES)] + (360 if i == len(FENTES) - 1 else 0)
        col.append((math.radians(f), i))
        for k in (1, 2):
            col.append((math.radians(f + (g - f) * (k / 3 + 0.05 * hasard(i, k))), None))
    ouvre = (0, 0, 0, 0, 0.0, 0.020, 0.044, 0.056, 0.050)
    faces = []
    n = len(col)

    def sommet(k, j, cote):
        a, f = col[j % n]
        r, z = PROFIL[k]
        d = ouvre[k] * (1.0 + 0.22 * hasard(j % n, 3)) if f is not None else 0.0
        return pt(r, a + cote * d, z, 0.022 if 0 < k < 7 else 0.0)
    dessous = [(0.86, -0.20), (0.30, 0.14)]
    der = len(PROFIL) - 1
    for j in range(n):
        a0, a1 = col[j][0], col[(j + 1) % n][0]
        for k in range(1, der):
            a, b, c, d = sommet(k, j, 1), sommet(k, j + 1, -1), sommet(k + 1, j + 1, -1), sommet(k + 1, j, 1)
            role = "rouge_bord" if k >= 6 else "rouge"
            faces += [("Chapeau", role, t) for t in (([a, d, c], [a, c, b]) if (j + k) % 2 else ([a, d, b], [b, d, c]))]
        faces.append(("Chapeau", "rouge", [au_chapeau(0, 0, PROFIL[0][1]), sommet(1, j, 1), sommet(1, j + 1, -1)]))
        # retour du bord vers les lamelles, puis plafond sombre
        faces.append(("Chapeau", "chair", [sommet(der, j, 1), pt(dessous[0][0], a0, dessous[0][1]), pt(dessous[0][0], a1, dessous[0][1]), sommet(der, j + 1, -1)]))
        for (r1, z1), (r2, z2) in zip(dessous, dessous[1:]):
            faces.append(("Chapeau", "dessous", [pt(r1, a0, z1), pt(r2, a0, z2), pt(r2, a1, z2), pt(r1, a1, z1)]))
        if col[j][1] is not None:                                 # parois des fentes : la chair claire se voit dans la coupure
            fond = [pt(0.70, a0, 0.42), pt(0.78, a0, 0.12), pt(0.86, a0, -0.20)]
            for c in (1, -1):
                L = [sommet(k, j, c) for k in range(4, 9)]
                for t in ((L[0], L[1], fond[0]), (L[1], L[2], fond[0]), (L[2], fond[1], fond[0]), (L[2], L[3], fond[1]), (L[3], L[4], fond[1]), (L[4], fond[2], fond[1])):
                    faces.append(("Chapeau", "chair", list(t) if c < 0 else list(reversed(t))))
    with m.art("Chapeau"), m.rayonnant(PC, BASCULE @ V((0, 0, 1)), RC):
        m._verser(faces)


def verrue(m, a, r, t):
    """Pastille bombée posée sur le dôme ; a en degrés, r part du rayon, t demi-largeur."""
    a = math.radians(a)
    haut = (BASCULE @ V((math.cos(a) * 0.4, math.sin(a) * 0.4, 1))).normalized()
    c, nrm = m.surface(pt(r, a, dome(r)) + haut * 1.5, -haut)
    u = nrm.cross(V((math.cos(a), math.sin(a), 0.3))).normalized()
    v = nrm.cross(u)
    n = 7 if t > 0.26 else 6 if t > 0.16 else 5
    A, B = [], []
    for k in range(n):
        th = k / n * math.tau
        q = (u * math.cos(th) * 1.12 + v * math.sin(th) * 0.92) * t * (1 + 0.10 * hasard(k, a, t))
        A.append(c + q - nrm * 0.05)
        B.append(c + q * 0.74 + nrm * (0.045 + 0.16 * t))
    s = c + nrm * (0.05 + 0.27 * t)
    F = []
    for k in range(n):
        j = (k + 1) % n
        F += [("Chapeau", "verrue", [A[k], A[j], B[j], B[k]]), ("Chapeau", "verrue", [B[k], B[j], s])]
    q = F[1][2]
    if (q[1] - q[0]).cross(q[2] - q[0]).dot(nrm) < 0:
        F = [(x, y, list(reversed(z))) for x, y, z in F]
    with m.rayonnant(c, nrm, t):
        m._verser(F)


def lamelles(m):
    with m.art("Chapeau"):
        for i in range(24):
            a = (i + 0.5) / 24 * math.tau
            p = [au_chapeau(math.cos(a) * r * RC, math.sin(a) * r * RC, z) for r, z in ((0.34, 0.02), (0.60, -0.10), (0.885, -0.17))]
            m.loft([(p[0], 0.045, 0.13), (p[1], 0.10, 0.15), (p[2], 0.17, 0.085)], "lamelle", n=3, phase=0.25, debut="rien", fin="rien",
                   cote=BASCULE @ V((-math.sin(a), math.cos(a), 0)), haut=BASCULE @ V((0, 0, 1)))
        for i, (a, r) in enumerate(((255, .74), (287, .62), (301, .80), (322, .72), (228, .66), (205, .80), (243, .88), (338, .60), (311, .52), (190, .62))):
            m.bloc("oeil", pt(r, math.radians(a + 3), -0.30 + 0.10 * (1 - r)), (0.05 + 0.018 * (i % 3),) * 3, n=4, k=1)


def mini(m, a, r, h, l, penche, art="Chapeau"):
    """Petit champignon à pied courbe, chapeau à pois."""
    a = math.radians(a)
    c, _ = m.surface(pt(r, a, dome(r)) + V((0, 0, 1.0)), V((0, 0, -1)))
    d = V((math.cos(a), math.sin(a), 0))
    bas = c - V((0, 0, 0.08))
    if art != "Chapeau":
        m.pivot(art, c)
    k = bas + d * penche * 0.55 * h + V((0, 0, 0.34 * h))
    t = bas + d * penche * 0.7 * h + V((0, 0, 0.72 * h))
    axe = (t - k).normalized()
    with m.art(art):
        m.loft([(bas, l * 0.30, l * 0.30), (k, l * 0.21, l * 0.21), (t, l * 0.24, l * 0.24)], "verrue", n=5, debut="rien", fin="rien")
        m.loft([(t - axe * 0.02 * h, l * 0.34, l * 0.34), (t - axe * 0.10 * h, l * 0.98, l * 0.98), (t + axe * 0.04 * h, l, l), (t + axe * 0.22 * h, l * 0.66, l * 0.66), (t + axe * 0.36 * h, 0, 0)],
               lambda f: "chair" if f.i == 0 else "rouge_mini", n=7 if l > .2 else 6, debut="rien", fin="pointe", bruit=0.03)
        if l > 0.2:
            for q in range(4):
                u = V((math.cos(q * 1.6 + a), math.sin(q * 1.6 + a), 0))
                o = m.surface(t + axe * 0.17 * h + u * l * 2, -u, strict=False)
                if o:
                    w = o[1].cross(V((0, 0, 1))).normalized()
                    z = w.cross(o[1])
                    s = l * 0.15
                    m.dome("verrue", [o[0] + w * s, o[0] + z * s, o[0] - w * s, o[0] - z * s], o[1], releve=s * 0.5, fond=0)


# ------------------------------------------------------------------ feuilles
def feuille(m, role, base, direction, L, l, dehors, courbure=0.0, ep=0.045, sections=4):
    """Feuille épaisse à nervure : base étroite, ventre large au tiers, pointe ; `dehors` = face visible, `courbure` relève la pointe."""
    p, d, o = V(base), V(direction).normalized(), V(dehors).normalized()
    o = (o - d * o.dot(d)).normalized()
    S = [(p, l * 0.42, ep), (p + d * L * 0.32 + o * L * 0.05, l, ep * 1.5), (p + d * L * 0.66 + o * L * (0.05 + courbure * 0.4), l * 0.72, ep * 1.2), (p + d * L + o * L * courbure, 0, 0)]
    if sections == 3:
        S = [S[0], (p + d * L * 0.42 + o * L * 0.05, l, ep * 1.5), S[3]]
    m.loft(S, role, n=4, debut="rien", fin="pointe", cote=d.cross(o), haut=o)


def cape(m):
    """Cinq rangs de feuilles dans le dos et sur les épaules, posés comme des tuiles sur une doublure sombre."""
    def place(th, z, plus=0.0):
        """th : 0 = dos, + vers sa gauche."""
        k = (2.62 - z) / 2.0
        rx, ry = (1.13 + 0.42 * k) * (1 - 0.07 * abs(math.sin(th))), 1.08 + 0.52 * k
        return V((math.sin(th) * (rx + plus), math.cos(th) * (ry + plus) - 0.05, z)), V((math.sin(th), math.cos(th), 0.25)).normalized()
    # doublure : une coque fine, ouverte devant
    N = 5
    for art, zs in (("Cape", (2.78, 2.30, 1.72)), ("CapeBas", (1.80, 1.35, 0.98))):
        with m.art(art):
            F = []

            def g(i, z, e):
                return place((i / N * 2 - 1) * 1.62, z, -0.06 - e)[0]
            for a, c in zip(zs, zs[1:]):
                for i in range(N):
                    F += [[g(i, a, 0), g(i, c, 0), g(i + 1, c, 0), g(i + 1, a, 0)], [g(i, a, .06), g(i + 1, a, .06), g(i + 1, c, .06), g(i, c, .06)]]
                for i in (0, N):
                    q = [g(i, a, 0), g(i, a, .06), g(i, c, .06), g(i, c, 0)]
                    F.append(q if i == 0 else list(reversed(q)))
            for i in range(N):
                F.append([g(i, zs[-1], 0), g(i, zs[-1], .06), g(i + 1, zs[-1], .06), g(i + 1, zs[-1], 0)])
            nrm = (F[0][1] - F[0][0]).cross(F[0][2] - F[0][0])
            if nrm.dot(V((F[0][0].x, F[0][0].y, 0))) < 0:
                F = [list(reversed(q)) for q in F]
            m._verser([(art, "feuille_sombre", q) for q in F])
    # rangs, du bas vers le haut : (articulation, hauteur, nombre, ouverture, longueur, demi-largeur)
    for r, (art, z, n, ouv, L, l) in enumerate((("CapeBas", 1.36, 7, 1.50, 0.94, 0.27), ("CapeBas", 1.66, 8, 1.56, 0.92, 0.26), ("Cape", 2.02, 7, 1.52, 0.86, 0.25),
                                               ("Cape", 2.36, 8, 1.72, 0.76, 0.24), ("Cape", 2.66, 9, 2.00, 0.64, 0.21))):
        with m.art(art):
            for i in range(n):
                th = ((i + 0.5) / n * 2 - 1) * ouv + 0.04 * hasard(r, i)
                p, o = place(th, z, 0.03 + 0.012 * r)
                d = V((o.x * 0.34, o.y * 0.34, -1)) + V((math.cos(th), -math.sin(th), 0)) * 0.10 * hasard(i, r, 3)
                role = ("feuille_sombre", "feuille", "feuille", "feuille_claire", "feuille_claire")[r] if hasard(i, r) < 0.35 else "feuille"
                feuille(m, role, p, d, L * (1 + 0.10 * hasard(i, r, 9)), l, o, 0.06, sections=4 if r < 3 else 3)
    # épaulettes : deux rangs de feuilles qui retombent sur chaque bras
    with m.art("Cape"), m.miroir():
        for i, (x, y, z, dx, dy, L) in enumerate(((1.02, -0.50, 2.50, .62, -.55, .62), (1.16, -0.20, 2.52, .85, -.22, .74), (1.18, 0.14, 2.54, .9, .12, .74),
                                                  (0.96, -0.62, 2.70, .60, -.62, .52), (1.06, -0.34, 2.74, .85, -.35, .60), (1.10, -0.02, 2.74, .95, -.02, .62))):
            feuille(m, "feuille_claire" if i > 2 else "feuille", (x, y, z), (dx, dy, -1.0), L, 0.23, (dx, dy, 0.9), 0.05, sections=3)
    with m.art("Cape"):                                           # col roulé
        P = [(i / 8 * 2 - 1) * 2.35 for i in range(9)]
        m.loft([(V((math.sin(t) * 1.10, math.cos(t) * 0.98 - 0.02, 2.74 + 0.05 * math.cos(t))), 0.10, 0.11) for t in P], "feuille", n=4)


# ------------------------------------------------------------------ corps
def corps(m):
    with m.art("Bassin"):
        m.loft([((0, 0.04, 0.60), 0.72, 0.62), ((0, 0.03, 0.88), 1.04, 0.90), ((0, 0.02, 1.25), 1.02, 0.9)], "corps_bas", n=10, haut=(0, -1, 0), debut="plat", fin="rien")
        with m.miroir():
            m.loft([((0.50, 0.0, 1.05), 0.44, 0.42), ((0.60, 0.0, 0.70), 0.42, 0.40)], "corps_bas", n=7, haut=(0, -1, 0), debut="rien", fin="plat")
    with m.art("Poitrine"):
        n = 16                                                    # ventre côtelé : une arête sur deux rentre
        ligne = [((0, 0.03, 0.66), .62, .55), ((0, 0.0, 0.86), 1.00, .90), ((0, -0.05, 1.18), 1.19, 1.10), ((0, -0.06, 1.55), 1.215, 1.13), ((0, -0.02, 1.95), 1.08, 1.0),
                 ((0, 0.0, 2.35), .95, .88), ((0, 0.02, 2.75), .90, .84)]
        prof = {i: [((1 - (0.055 if k % 2 else 0) * w) * math.cos((k + .5) / n * math.tau), (1 - (0.055 if k % 2 else 0) * w) * math.sin((k + .5) / n * math.tau)) for k in range(n)]
                for i, w in enumerate((0, .7, 1, 1, .8, .4, 0))}
        m.loft(ligne, lambda f: "corps_bas" if f.t < 0.24 else "corps", n=n, haut=(0, -1, 0), debut="plat", fin="rien", profils=prof)


def tete(m):
    with m.art("Tete"):
        m.loft([((0, 0.05, 2.35), .86, .78), ((0, 0.0, 2.75), 1.00, .93), ((0, -0.02, 3.30), 1.045, .98), ((0, 0.0, 3.85), 1.00, .94), ((0, 0.05, 4.35), .93, .88), ((0, 0.08, 4.62), .92, .86)],
               "corps", n=14, haut=(0, -1, 0), exposant=0.86, bruit=0.012, debut="plat", fin="rien")
        # bouche sombre, cachée derrière la barbe au repos
        c, _ = m.surface((0, -3, 2.98), (0, 1, 0))
        m.dome("violet", [c + V((x, -.03, z)) for x, z in ((-.34, .16), (.34, .16), (.30, -.16), (.13, -.32), (-.13, -.32), (-.30, -.16))], (0, -1, 0), releve=0.0, fond=0.14)
        # yeux ronds : anneau vert sombre, lentille lumineuse bombée
        for s in (1, -1):
            c, nrm = m.surface((s * 0.52, -3, 3.60), (0, 1, 0))
            nrm = (nrm + V((s * 0.10, -0.9, 0))).normalized()
            u = V((0, 0, 1)).cross(nrm).normalized()
            v = nrm.cross(u)
            N = 12

            def anneau(r, h):
                return [c + (u * math.cos(k / N * math.tau) + v * math.sin(k / N * math.tau) * 1.06) * r + nrm * h for k in range(N)]
            for role, L in (("cerne", ((0.285, -0.08), (0.262, 0.055), (0.205, 0.02))), ("oeil", ((0.232, 0.0), (0.215, 0.075)))):
                R = [anneau(*x) for x in L]
                F = [("Tete", role, [A[k], A[(k + 1) % N], B[(k + 1) % N], B[k]]) for A, B in zip(R, R[1:]) for k in range(N)]
                if role == "oeil":
                    F += [("Tete", role, [R[-1][k], R[-1][(k + 1) % N], c + nrm * 0.115]) for k in range(N)]
                m._verser(F)


def barbe(m):
    m.pivot("Barbe", (0, -0.80, 3.10))

    def meche(x, z, L, l, role, sort=0.0, pointe=0.0):
        """Mèche effilée : elle part de la masse, se bombe et finit en pointe. x = place sur le tour du menton."""
        th = x / 1.08
        o = V((math.sin(th), -math.cos(th), 0.1))
        p = V((math.sin(th) * (0.99 + sort) * 0.86, -0.06 - math.cos(th) * (1.0 + sort), z))
        d = V((-x * 0.12 + pointe, -0.02, -1))
        m.loft([(p - o * .05, l * .75, .07), (p + d * L * .40 + o * .07, l, .12), (p + d * L * .74 + o * .02, l * .52, .08), (p + d * L - o * .03, 0, 0)], role, n=4, debut="rien", fin="pointe",
               cote=(math.cos(th), math.sin(th), 0), haut=o)
    with m.art("Barbe"):
        # masse d'un seul tenant, creusée de sillons verticaux, puis deux étages de mèches effilées
        n = 14
        sillon = {i: [((1 - (0.17 if k % 2 else 0) * w) * math.cos((k + .5) / n * math.tau), (1 - (0.17 if k % 2 else 0) * w) * math.sin((k + .5) / n * math.tau)) for k in range(n)]
                  for i, w in enumerate((.4, 1, 1, 1))}
        m.loft([((0, -0.66, 3.16), .80, .44), ((0, -0.76, 2.84), .86, .50), ((0, -0.88, 2.44), .70, .42), ((0, -1.00, 2.04), .38, .26), ((0, -1.06, 1.62), 0, 0)],
               lambda f: "barbe" if f.i < 2 else "barbe_sombre", n=n, haut=(0, -1, 0), debut="plat", fin="pointe", profils=sillon)
        for x, z, L, l, role, sort in ((0, 2.30, .92, .20, "barbe", .15), (.27, 2.40, .78, .17, "barbe_sombre", .12), (.52, 2.54, .70, .18, "barbe", .07), (.78, 2.70, .72, .18, "barbe_sombre", .05),
                                       (1.02, 2.86, .70, .18, "barbe", .05), (1.26, 3.02, .62, .16, "barbe", .04),
                                       (.16, 2.92, .66, .15, "barbe", .16), (.44, 2.96, .60, .15, "barbe_claire", .13), (.74, 3.04, .62, .16, "barbe", .10), (1.06, 3.20, .60, .15, "barbe_claire", .07)):
            for c in ((1, -1) if x else (1,)):
                meche(x * c, z + .04 * hasard(x * c, z), L * (1 + .08 * hasard(z, x * c)), l, role, sort, .05 * hasard(x * c, L))
    with m.art("Tete"), m.miroir():
        # moustache en guidon : deux gros rouleaux qui se touchent au milieu et remontent au bout
        m.loft([((-0.03, -1.16, 3.20), .10, .12), ((0.20, -1.24, 3.24), .15, .17), ((0.46, -1.16, 3.14), .14, .15), ((0.70, -0.99, 3.02), .09, .10), ((0.90, -0.84, 3.08), 0, 0)],
               "barbe_claire", n=7, debut="rond", fin="pointe", cote=(0, -1, 0))


def doigt(m, role, p, d, L, r, plie=0.3):
    p, d = V(p), V(d).normalized()
    k = p + d * L * 0.5
    m.loft([(p - d * r, r, r), (k, r * 1.05, r * 1.05), (k + (d + V((0, 0, -plie))).normalized() * L * 0.5, r * 0.72, r * 0.72)], role, n=5, debut="rien", fin="plat")


AXE = V((-2.14, -1.34, 0))                 # le bâton à la hauteur de la main
VERS = V((-0.88, -0.47, 0)).normalized()     # plan de la crosse : vers sa droite et un peu devant


def bras(m):
    # --- gauche : pend le long du corps
    e, c, p = V((1.06, 0.02, 2.42)), V((1.50, -0.02, 1.84)), V((1.62, -0.14, 1.32))
    for n, q in (("EpauleG", e), ("CoudeG", c), ("MainG", p)):
        m.pivot(n, q)
    with m.art("EpauleG"):
        m.loft([(e + V((-.18, 0, .16)), .20, .20), (e.lerp(c, .3), .26, .25), (c, .25, .24)], "racine_claire", n=7, bruit=0.05)
    with m.art("CoudeG"):
        m.loft([(c + V((-.02, 0, .08)), .24, .23), (c.lerp(p, .45), .275, .26), (p + V((.0, 0, .02)), .21, .20)], "racine", n=7, bruit=0.05)
        m.loft([(c + V((.12, .05, .0)), .10, .09), (c + V((.34, .06, .20)), .06, .05), (c + V((.40, .06, .36)), 0, 0)], "racine_claire", n=5, debut="rien", fin="pointe")
    with m.art("MainG"):
        m.loft([(p + V((0, 0, .10)), .19, .18), (p + V((.03, -.03, -.14)), .27, .21), (p + V((.03, -.05, -.30)), .24, .19)], "racine", n=7, bruit=0.05)
        for x, y, L in ((.17, .06, .30), (.04, -.02, .34), (-.09, -.08, .30)):
            doigt(m, "racine_claire", p + V((x, y - .04, -.32)), (x * .5, -.12, -1), L, .085, plie=.1)
        doigt(m, "racine_claire", p + V((-.14, -.16, -.08)), (-.35, -.6, -.75), .32, .08, plie=.4)
    # --- droite : tendu vers l'avant, le poing ferme le bâton
    e, c, p = V((-1.06, 0.02, 2.42)), V((-1.52, -0.62, 2.10)), V((-1.96, -1.10, 2.24))
    for n, q in (("EpauleD", e), ("CoudeD", c), ("MainD", p)):
        m.pivot(n, q)
    with m.art("EpauleD"):
        m.loft([(e + V((.18, .1, .12)), .20, .20), (e.lerp(c, .35), .25, .25), (c, .24, .24)], "racine_claire", n=7, bruit=0.05)
    with m.art("CoudeD"):
        m.loft([(c + V((.06, .06, .0)), .23, .23), (c.lerp(p, .45), .27, .26), (p, .20, .20)], "racine", n=7, bruit=0.05)
        m.loft([(c + V((-.05, .02, -.12)), .09, .09), (c + V((-.12, .10, -.34)), .05, .05), (c + V((-.16, .10, -.48)), 0, 0)], "racine_claire", n=5, debut="rien", fin="pointe")
    with m.art("MainD"):
        av = AXE - p
        av.z = 0
        av.normalize()
        lat = V((0, 0, 1)).cross(av)
        m.loft([(p - av * .08, .18, .20), (p + av * .08, .20, .26), (V((AXE.x, AXE.y, p.z)) - av * .17, .17, .27)], "racine", n=7, cote=lat, bruit=0.03)
        for z in (.17, .0, -.17):                                  # trois doigts enroulés
            o = V((AXE.x, AXE.y, p.z + z))
            m.loft([(o - av * .12 + lat * .20, .085, .09), (o + av * .10 + lat * .24, .09, .092), (o + av * .25 + lat * .06, .09, .09), (o + av * .20 - lat * .14, .075, .08)], "racine_claire",
                   n=5, cote=(0, 0, 1), debut="rien", fin="plat")
        o = V((AXE.x, AXE.y, p.z + .20))
        m.loft([(o - av * .16 - lat * .12, .085, .09), (o + av * .06 - lat * .25, .09, .09), (o + av * .22 - lat * .10 + V((0, 0, .02)), .07, .07)], "racine_claire", n=5, cote=(0, 0, 1), debut="rien", fin="plat")


def au_baton(s, z, dy=0.0):
    return AXE + VERS * s + V((0, 0, z)) + V((-VERS.y, VERS.x, 0)) * dy


def baton(m):
    b, h = au_baton, V((0, 0, 1))
    m.pivot("Baton", (AXE.x, AXE.y, 2.24))
    with m.art("Baton"):
        L = [(-.24, .03, .15), (-.27, .30, .17), (-.20, .95, .15), (-.10, 1.55, .16), (0, 2.15, .145), (-.02, 2.70, .15), (.06, 3.25, .175), (.30, 3.62, .16), (.34, 4.10, .165),
             (.24, 4.60, .175), (.10, 5.05, .20), (-.04, 5.50, .235), (.10, 5.92, .215), (.42, 6.27, .20), (.84, 6.28, .185), (1.17, 6.00, .175), (1.24, 5.62, .155), (1.02, 5.33, .125),
             (.76, 5.36, .10), (.68, 5.58, .07), (.80, 5.72, .035)]
        n = 7

        def torsade(i):                                          # section à trois bourrelets qui tournent en montant
            q = [(k / n * math.tau, 1 + .13 * math.cos(3 * (k / n * math.tau + i * 0.42))) for k in range(n)]
            return [(r * math.cos(t), r * math.sin(t)) for t, r in q]
        m.loft([(b(s, z, .04 * hasard(i)), r, r) for i, (s, z, r) in enumerate(L)], "baton", n=n, debut="plat", fin="rond", profils={i: torsade(i) for i in range(len(L))},
               cote=(-VERS.y, VERS.x, 0), bruit=0.03)
        for i, z in enumerate((4.44, 4.57, 4.70)):                # ligature : trois tours de corde
            m.loft([(b(.25 + .03 * hasard(i) + math.cos(k / 6 * math.tau) * .21, z + .03 * math.sin(k * 2 + i), math.sin(k / 6 * math.tau) * .21), .055, .062) for k in range(7)],
                   "corde", n=3, debut="rien", fin="rien", haut=h)
        # crâne d'oiseau, tourné vers l'avant et sa droite
        d = V((-1, -0.30, 0)).normalized()
        w = h.cross(d).normalized()
        c = b(.62, 4.72)
        m.loft([(c - d * .34, .15, .16), (c - d * .18 + h * .05, .29, .27, .24), (c + d * .06 + h * .05, .32, .29, .27), (c + d * .27 - h * .02, .24, .20, .22), (c + d * .42 - h * .12, .15, .13, .15)],
               "os", n=10, cote=w, debut="rond", fin="rien", bruit=0.02)
        m.loft([(c + d * .34 - h * .08, .17, .15), (c + d * .54 - h * .22, .125, .12), (c + d * .69 - h * .45, .08, .085), (c + d * .74 - h * .74, 0, 0)], "os", n=7, cote=w, debut="rien", fin="pointe")
        for s in (1, -1):
            o, nn = m.surface(c + d * .10 + w * s * 1.2 + h * .05, -w * s)
            nn = (nn + d * .25).normalized()
            t = nn.cross(h).normalized()
            q = t.cross(nn)
            m.dome("violet", [o + nn * .012 + t * math.cos(k / 8 * math.tau) * .155 + q * math.sin(k / 8 * math.tau) * .165 for k in range(8)], nn, releve=-0.03, fond=.05)
            o, nn = m.surface(c + d * .47 - h * .14 + w * s * .8, -w * s)
            m.dome("violet", [o + nn * .01 + d * .07 - h * .02, o + nn * .01 + h * .045, o + nn * .01 - d * .06 + h * .03, o + nn * .01 - h * .05], nn, fond=.03)
        m.loft([(b(.30, 4.42, .12), .03, .03), (b(.50, 4.22, .06), .03, .03), (b(.66, 4.02), .03, .03)], "corde", n=4, debut="rien", fin="rien")
    f = b(.66, 4.05)
    m.pivot("Fiole", f)
    with m.art("Fiole"):
        def tour(L, role, **k):
            m.loft([(f + h * z, r, r) for z, r in L], role, n=k.pop("n", 8), **k)
        tour(((.04, .03), (-.14, .035)), "corde", n=4, debut="rien", fin="rien")
        tour(((-.10, .10), (-.14, .125), (-.27, .10)), "bouchon", n=7, debut="plat", fin="rien")
        tour(((-.22, .15), (-.28, .155), (-.31, .11), (-.46, .11), (-.56, .22), (-.70, .315)), "verre", debut="plat", fin="rien")
        tour(((-.70, .315), (-.80, .325), (-.97, .25), (-1.06, .12)), "oeil", debut="rien", fin="plat")
        tour(((-.69, .335), (-.73, .335)), "verre", debut="plat", fin="plat")


def jambes(m):
    for n, q in (("Hanche", (.62, 0, .92)), ("Genou", (.66, -.05, .62)), ("Pied", (.70, .02, .32))):
        m.pivot2(n, q)
    with m.miroir():
        with m.art("HancheG"):
            m.loft([((.60, 0, .98), .34, .34), ((.64, -.01, .74), .39, .38), ((.66, -.03, .56), .36, .35)], "racine_claire", n=8, haut=(0, -1, 0), bruit=.03, debut="rien", fin="plat")
        with m.art("GenouG"):
            m.loft([((.66, -.03, .70), .37, .36), ((.68, 0, .48), .35, .35), ((.70, .02, .28), .36, .37)], lambda f: "racine_claire" if f.t < .3 else "racine", n=7, haut=(0, -1, 0), bruit=.04)
        with m.art("PiedG"):
            m.loft([((.70, .34, .17), .26, .15, .17), ((.70, .10, .26), .36, .26, .26), ((.72, -.22, .20), .40, .19, .20), ((.73, -.40, .16), .34, .12, .16)], "racine", n=8, exposant=.9, bruit=.02)
            for x, L in ((-.23, .20), (.01, .27), (.24, .20)):    # trois orteils-racines
                m.loft([((.72 + x, -.26, .16), .14, .15, .16), ((.73 + x * 1.12, -.40 - L * .5, .145), .15, .13, .145), ((.73 + x * 1.15, -.44 - L, .09), .09, .06, .09)], "racine_claire", n=6, debut="rien", fin="plat")


VERRUES = ((268, .50, .27), (243, .70, .17), (293, .72, .22), (281, .34, .15), (300, .50, .30), (322, .66, .33), (340, .80, .17), (225, .52, .34), (205, .74, .24),
           (250, .84, .11), (180, .50, .27), (160, .72, .30), (133, .56, .24), (112, .74, .33), (88, .50, .30), (70, .76, .20), (45, .58, .29), (22, .72, .25), (5, .52, .20))


def modele(m):
    for n, p in (("Bassin", (0, 0, .95)), ("Poitrine", (0, 0, 1.25)), ("Cou", (0, .02, 2.45)), ("Tete", (0, .02, 2.70)), ("Chapeau", (0, .06, 4.10)),
                 ("Cape", (0, .85, 2.70)), ("CapeBas", (0, 1.20, 1.78))):
        m.pivot(n, p)
    chapeau(m)
    with m.art("Chapeau"):
        for v in VERRUES:
            verrue(m, *v)
    lamelles(m)
    mini(m, 322, .42, .86, .36, .62, "MiniG")
    mini(m, 338, .66, .70, .23, .65)
    mini(m, 196, .56, .82, .29, .10, "MiniD")
    mini(m, 60, .62, .55, .19, .35)
    mini(m, 128, .40, .50, .17, .30)
    mini(m, 150, .80, .46, .16, .5)
    corps(m)
    tete(m)
    barbe(m)
    cape(m)
    jambes(m)
    bras(m)
    baton(m)


# ------------------------------------------------------------------ animations (repère du jeu : X = sa droite, avant = -Z)
PLANTE = {"@PiedG": (0, 0, 0), "@PiedD": (0, 0, 0)}                # les deux pieds restent où ils sont
SOUPLE = {"Barbe": ("Tete", 0.10, 0.5), "Cape": ("Poitrine", 0.09, 0.6), "CapeBas": ("Poitrine", 0.18, 0.9), "MiniG": ("Tete+Chapeau", 0.12, 1.1),
          "MiniD": ("Tete+Chapeau", 0.14, 1.1), "Chapeau": ("Tete", 0.07, 0.35)}
PAUME = (-0.02, -0.34, -0.05)

ANIMATIONS = {
    # il respire, le chapeau suit avec retard, la fiole se balance ; le bâton est planté et la main dessus
    "repos": {"duree": 4.0, "boucle": True, "suite": SOUPLE, "tient": {"MainD": {"objet": "Baton"}}, "cles": [
        (0.0, {**PLANTE, "&Baton": (0, 0, 0), "Bassin": (0, 0, 1.5, 0.03, 0, 0), "Poitrine": (0, 0, -1), "Tete": (2, 6, -1.5), "Barbe": (0, 0, 0), "Fiole": (0, 0, 5),
               "EpauleG": (3, 0, -2), "CoudeG": (4, 0, 0), "Cape": (0, 0, 0)}, "doux"),
        (1.0, {**PLANTE, "Bassin": (-1, 0, 0, 0, -0.05, 0), "Poitrine": (-3, 0, 0), "Tete": (-3, 2, 0), "Barbe": (2, 0, 0), "Fiole": (5, 0, 0), "EpauleG": (0, 0, -5), "CoudeG": (8, 0, 0),
               "Cape": (-2, 0, 0)}, "doux"),
        (2.0, {**PLANTE, "Bassin": (0, 0, -1.5, -0.03, 0, 0), "Poitrine": (0, 0, 1), "Tete": (2, -10, 2), "Barbe": (0, 0, 0), "Fiole": (0, 0, -5), "EpauleG": (3, 0, -2), "CoudeG": (4, 0, 0),
               "Cape": (0, 0, 0)}, "doux"),
        (3.0, {**PLANTE, "Bassin": (-1, 0, 0, 0, -0.05, 0), "Poitrine": (-3, 0, 0), "Tete": (-3, -4, 0), "Barbe": (2, 0, 0), "Fiole": (-5, 0, 0), "EpauleG": (0, 0, -5), "CoudeG": (8, 0, 0),
               "Cape": (-2, 0, 0)}, "doux"),
        (4.0, {**PLANTE, "&Baton": (0, 0, 0), "Bassin": (0, 0, 1.5, 0.03, 0, 0), "Poitrine": (0, 0, -1), "Tete": (2, 6, -1.5), "Barbe": (0, 0, 0), "Fiole": (0, 0, 5),
               "EpauleG": (3, 0, -2), "CoudeG": (4, 0, 0), "Cape": (0, 0, 0)}, "doux")]},
    # dandinement : le poids passe d'un pied à l'autre, le chapeau penche à contretemps ; le bâton se plante un pas sur deux
    "marche": {"duree": 1.0, "boucle": True, "suite": SOUPLE, "tient": {"MainD": {"objet": "Baton"}},
               "pas": {"pieds": {"PiedG": 0.0, "PiedD": 0.5, "&Baton": 0.5}, "foulee": 0.72, "leve": 0.30, "appui": 0.58, "cheville": 16}, "cles": [
        (0.0, {"&Baton": (0, 0, 0), "Bassin": (-3, -7, 0, 0, -0.13, 0), "Poitrine": (-2, 9, 0), "Tete": (1, -3, 0), "EpauleG": (-26, 0, -8), "CoudeG": (14, 0, 0), "Fiole": (9, 0, 0), "Barbe": (3, 0, 0),
               "Cape": (-5, 0, 0)}, "doux"),
        (0.27, {"Bassin": (-3, 0, 6, -0.13, -0.04, 0), "Poitrine": (-2, 0, 3), "Tete": (-2, 0, -4), "EpauleG": (0, 0, -14), "CoudeG": (20, 0, 0), "Fiole": (0, 0, 7), "Barbe": (-2, 0, 0), "Cape": (-9, 0, 0)}, "doux"),
        (0.5, {"Bassin": (-3, 7, 0, 0, -0.13, 0), "Poitrine": (-2, -9, 0), "Tete": (1, 3, 0), "EpauleG": (24, 0, -8), "CoudeG": (30, 0, 0), "Fiole": (-9, 0, 0), "Barbe": (3, 0, 0), "Cape": (-5, 0, 0)}, "doux"),
        (0.77, {"Bassin": (-3, 0, -6, 0.13, -0.04, 0), "Poitrine": (-2, 0, -3), "Tete": (-2, 0, 4), "EpauleG": (0, 0, -14), "CoudeG": (20, 0, 0), "Fiole": (0, 0, -7), "Barbe": (-2, 0, 0), "Cape": (-9, 0, 0)}, "doux")]},

    # nuage de spores : il se ramasse sous son chapeau, puis s'ouvre d'un coup, bras écartés, bouche ouverte ; le bâton reste planté
    "attaque": {"duree": 2.1, "boucle": False, "reperes": {"prepare": 0.0, "impact": 0.72, "fin": 2.1}, "suite": SOUPLE,
                "tient": {"MainD": [{"objet": "Baton", "a": 0.34}, {"objet": "Baton", "de": 1.62, "fondu": 0.3}]}, "cles": [
        (0.0, {**PLANTE, "&Baton": (0, 0, 0)}, "doux"),
        (0.52, {**PLANTE, "Bassin": (-6, 0, 0, 0, -0.20, 0.05), "Poitrine": (-14, 0, 0), "Tete": (-12, 0, 0), "Chapeau": (-4, 0, 0, 0, -0.12, 0), "EpauleG": (52, 0, 26), "CoudeG": (62, 0, 0), "MainG": (10, 0, 0),
                "EpauleD": (6, 0, -30), "CoudeD": (20, -30, 0), "MainD": (0, 0, 0), "Barbe": (0, 0, 0), "Cape": (4, 0, 0)}, "vif"),
        (0.80, {**PLANTE, "Bassin": (3, 0, 0, 0, 0.0, 0.0), "Poitrine": (12, 0, 0), "Tete": (14, 0, 0), "Chapeau": (9, 0, 0, 0, 0.14, 0), "EpauleG": (25, 0, -98), "CoudeG": (8, 0, -34), "MainG": (0, 0, -18),
                "EpauleD": (12, -62, 40), "CoudeD": (18, -10, 42), "MainD": (54, -27, -86), "Barbe": (-10, 0, 0, 0, -0.44, -0.06), "Cape": (-18, 0, 0), "CapeBas": (-6, 0, 0)}, "doux"),
        (1.05, {**PLANTE, "Bassin": (5, 0, 3, 0, -0.05, 0), "Poitrine": (11, 6, 0), "Tete": (10, 6, 4), "Chapeau": (6, 0, -3, 0, 0.05, 0), "EpauleG": (25, 0, -90), "CoudeG": (8, 0, -40), "EpauleD": (12, -60, 34),
                "CoudeD": (18, -10, 48), "MainD": (54, -27, -86), "Barbe": (-9, 0, 0, 0, -0.39, -0.06), "Cape": (-16, 0, 0), "CapeBas": (-6, 0, 0)}, "doux"),
        (1.32, {**PLANTE, "Bassin": (5, 0, -3, 0, -0.03, 0), "Poitrine": (10, -6, 0), "Tete": (9, -6, -4), "Chapeau": (6, 0, 3, 0, 0.05, 0), "EpauleG": (25, 0, -96), "CoudeG": (8, 0, -34), "MainG": (0, 0, -18),
                "EpauleD": (12, -62, 40), "CoudeD": (18, -10, 42), "MainD": (54, -27, -86), "Barbe": (-9, 0, 0, 0, -0.41, -0.06), "Cape": (-17, 0, 0), "CapeBas": (-6, 0, 0)}, "doux"),
        (2.1, {**PLANTE, "&Baton": (0, 0, 0)}, "doux")]},

    # plantation du bâton : il l'empoigne à deux mains, le lève, et l'enfonce en biais devant lui ; des racines de lumière en partent
    "speciale": {"duree": 2.8, "boucle": False, "reperes": {"prepare": 0.0, "impact": 1.05, "fin": 2.8}, "suite": SOUPLE,
                 "tient": {"MainD": {"objet": "Baton"}, "MainG": {"objet": "Baton", "de": 0.45, "a": 2.15, "fondu": 0.3, "point": (2.08, 1.95, -1.30), "prise": PAUME}}, "cles": [
        (0.0, {**PLANTE, "&Baton": (0, 0, 0), "@MainD": (0, 0, 0)}, "doux"),
        (0.72, {"@PiedG": (0, 0, 0), "@PiedD": (0, 0, 0), "&Baton": (-1.80, 0.80, 0.0, 10, 0, -26), "@MainD": (0, 0.75, 0), "Bassin": (3, -8, 0, 0, -0.03, 0.03), "Poitrine": (8, -18, 0), "Tete": (4, 18, 0),
                "Chapeau": (5, 0, 0), "Barbe": (0, 0, 0), "Cape": (0, 0, 0), "Fiole": (0, 0, 24)}, "lourd"),
        (1.05, {"@PiedG": (0, 0, 0), "@PiedD": (0, 0, 0), "&Baton": (-2.37, -0.89, -0.2, 28.7, 0, -47.7), "@MainD": (0, 1.02, 0), "Bassin": (-10, -14, 0, 0.0, -0.20, -0.10), "Poitrine": (-20, -18, 4),
                "Tete": (-2, 26, 6), "Chapeau": (-9, 0, 4), "Barbe": (6, 0, 0), "Cape": (-24, 0, 0), "CapeBas": (-12, 0, 0), "Fiole": (0, 0, 47)}, "sortie"),
        (1.22, {"@PiedG": (0, 0, 0), "@PiedD": (0, 0, 0), "&Baton": (-2.37, -0.89, -0.2, 28.7, 0, -47.7), "@MainD": (0, 1.02, 0), "Bassin": (-7, -12, 0, 0, -0.14, -0.08), "Poitrine": (-15, -16, 3),
                "Tete": (3, 24, 5), "Chapeau": (3, 0, 2), "Barbe": (0, 0, 0), "Cape": (-6, 0, 0), "CapeBas": (0, 0, 0), "Fiole": (0, 0, 66)}, "doux"),
        (1.45, {"@PiedG": (0, 0, 0), "@PiedD": (0, 0, 0), "&Baton": (-2.37, -0.89, -0.2, 28.7, 0, -47.7), "@MainD": (0, 1.02, 0), "Bassin": (-9, -13, 0, 0, -0.18, -0.09), "Poitrine": (-18, -17, 4),
                "Tete": (0, 25, 6), "Chapeau": (-2, 0, 0), "Fiole": (0, 0, 40)}, "doux"),
        (2.0, {"@PiedG": (0, 0, 0), "@PiedD": (0, 0, 0), "&Baton": (-2.37, -0.89, -0.2, 28.7, 0, -47.7), "@MainD": (0, 1.02, 0), "Bassin": (-8, -12, 0, 0, -0.16, -0.08), "Poitrine": (-16, -16, 3),
               "Tete": (2, 24, 4), "Chapeau": (0, 0, 0), "Fiole": (0, 0, 49)}, "doux"),
        (2.35, {**PLANTE, "&Baton": (-0.9, 0.25, -0.1, 9, 0, -15), "@MainD": (0, 0.40, 0), "Fiole": (0, 0, 4)}, "doux"),
        (2.8, {**PLANTE, "&Baton": (0, 0, 0), "@MainD": (0, 0, 0)}, "doux")]},

    # touché : le choc part du haut, le chapeau bascule en arrière et revient en se balançant
    "touche": {"duree": 0.6, "boucle": False, "suite": SOUPLE, "tient": {"MainD": {"objet": "Baton"}}, "cles": [
        (0.0, {**PLANTE, "&Baton": (0, 0, 0)}, "vif"),
        (0.10, {**PLANTE, "Bassin": (4, 6, 0, 0, -0.04, 0.12), "Poitrine": (10, 8, -3), "Tete": (14, 6, -6), "Chapeau": (10, 0, -6), "EpauleG": (30, 0, -34), "CoudeG": (34, 0, 0), "Barbe": (-16, 0, 0),
                "Cape": (-28, 0, 0), "CapeBas": (-14, 0, 0), "Fiole": (-26, 0, 0)}, "sortie"),
        (0.30, {**PLANTE, "Bassin": (-2, -2, 0, 0, -0.06, -0.02), "Poitrine": (-6, -3, 1), "Tete": (-7, -2, 2), "Chapeau": (-6, 0, 3), "EpauleG": (4, 0, -10), "CoudeG": (12, 0, 0), "Fiole": (14, 0, 0)}, "doux"),
        (0.6, {**PLANTE, "&Baton": (0, 0, 0)}, "doux")]},

    # mort : il lâche le bâton, chancelle, puis tombe assis et bascule en arrière ; le chapeau roule sur le côté et finit au sol
    "mort": {"duree": 2.6, "boucle": False, "filmer": 1, "suite": SOUPLE, "tient": {"MainD": {"objet": "Baton", "a": 0.26}}, "cles": [
        (0.0, {"&Baton": (0, 0, 0)}, "vif"),
        (0.18, {"Bassin": (5, 0, 0, 0, 0, 0), "Poitrine": (12, 8, 0), "Tete": (16, 0, -6), "Chapeau": (8, 0, 0), "EpauleG": (40, 0, -40), "CoudeG": (30, 0, 0), "Cape": (24, 0, 0), "CapeBas": (8, 0, 0)}, "doux"),
        (0.50, {"&Baton": (0, 0, 0), "Bassin": (-6, 0, 4), "Poitrine": (-18, -6, 5), "Tete": (-20, 0, 8), "Chapeau": (-6, 0, 4), "EpauleG": (18, 0, -12), "CoudeG": (24, 0, 0), "EpauleD": (0, 0, 0), "Cape": (0, 0, 0), "CapeBas": (0, 0, 0)}, "entree"),
        (0.95, {"Racine": (22, 0, 3), "Bassin": (4, 0, 0), "Poitrine": (4, 0, 0), "Tete": (2, 0, 0), "Chapeau": (0, 0, 0), "EpauleG": (70, 0, -50), "EpauleD": (40, 0, 30), "HancheG": (20, 0, -8), "HancheD": (30, 0, 8), "Cape": (18, 0, 0, 0, 0.20, 0), "CapeBas": (10, 0, 0, 0, 0.10, 0)}, "entree"),
        (1.35, {"Racine": (66, 0, 6), "Bassin": (0, 0, 0), "Poitrine": (0, 0, 0), "Tete": (-6, 0, 0), "Chapeau": (-22, 0, 0, 0, 0.10, 0), "EpauleG": (40, 0, -86), "CoudeG": (10, 0, -10), "EpauleD": (10, -50, 60), "CoudeD": (0, 0, 20),
                "HancheG": (24, 0, -10), "HancheD": (18, 0, 12), "Barbe": (0, 0, 0), "Cape": (18, 0, 0, 0, 0.16, 0), "CapeBas": (10, 0, 0, 0, 0.08, 0), "&Baton": (0, 0.0, -0.19, -5, 0, 0), "Fiole": (5, 0, 0)}, "sortie"),
        (1.55, {"Racine": (61, 0, 5), "Tete": (2, 0, 0), "Chapeau": (-18, 0, 0, 0, 0.06, 0), "HancheG": (34, 0, -10), "HancheD": (28, 0, 12), "&Baton": (0, -0.22, -1.10, -30, 0, 0), "Fiole": (30, 0, -10)}, "entree"),
        (1.95, {"Racine": (66, 0, 6), "Tete": (-4, 0, 0), "Chapeau": (-23, 0, 0, 0, 0.08, 0), "HancheG": (16, 0, -14), "HancheD": (12, 0, 16), "&Baton": (0, -1.87, -2.18, -82, 0, 0), "Fiole": (0, 0, -88)}, "rebond"),
        (2.6, {"Racine": (66, 0, 6), "Bassin": (0, 0, 0), "Poitrine": (0, 0, 0), "Tete": (-4, 0, 0), "Chapeau": (-23, 0, 0, 0, 0.08, 0), "EpauleG": (30, 0, -96), "CoudeG": (0, 0, 0), "EpauleD": (0, -50, 74), "CoudeD": (0, 0, 10),
               "HancheG": (14, 0, -14), "HancheD": (10, 0, 16), "Cape": (18, 0, 0, 0, 0.16, 0), "CapeBas": (10, 0, 0, 0, 0.08, 0), "Barbe": (0, 0, 0), "&Baton": (0, -1.87, -2.18, -82, 0, 0), "Fiole": (0, 0, -88)}, "doux")]},
}

VERT, CLAIR, MOUSSE = (182, 255, 122), (226, 255, 190), (91, 127, 58)
PIED_BATON = (0, -2.18, 0)
EFFETS = {
    "attack_chaman_cepe": {"layers": [
        {"kind": "burst", "anchor": "caster", "joint": "Chapeau", "offset": (0, 0.0, -0.6), "repere": "impact", "texture": "spark", "color": VERT, "color2": CLAIR, "size": 0.5, "duration": 1.3, "count": 34, "speed": 5},
        {"kind": "orbit", "anchor": "caster", "joint": "Poitrine", "offset": (0, 0.9, 0), "repere": "impact", "texture": "orb", "color": VERT, "color2": MOUSSE, "size": 3.4, "duration": 1.2, "count": 14, "speed": 4},
        {"kind": "burst", "anchor": "caster", "joint": "Barbe", "offset": (0, 0, -0.5), "repere": "impact", "texture": "smoke", "color": (120, 165, 82), "color2": MOUSSE, "size": 1.3, "duration": 1.0, "count": 8, "speed": 4},
        {"kind": "shockwave", "anchor": "ground", "joint": "Bassin", "repere": "impact", "texture": "smoke", "color": VERT, "size": 9, "duration": 0.5}]},
    "special_chaman_cepe": {"layers": [
        {"kind": "decal", "anchor": "ground", "joint": "Baton", "offset": PIED_BATON, "repere": "impact", "texture": "rune", "color": VERT, "color2": MOUSSE, "size": 5, "duration": 1.3},
        {"kind": "shockwave", "anchor": "ground", "joint": "Baton", "offset": PIED_BATON, "repere": "impact", "texture": "rune", "color": VERT, "size": 8, "duration": 0.5},
        {"kind": "burst", "anchor": "caster", "joint": "Baton", "offset": PIED_BATON, "repere": "impact", "texture": "spark", "color": VERT, "color2": CLAIR, "size": 0.5, "duration": 0.9, "count": 26, "speed": 8},
        {"kind": "column", "anchor": "caster", "joint": "Baton", "offset": PIED_BATON, "repere": "impact", "texture": "flame", "color": VERT, "color2": MOUSSE, "size": 1.6, "duration": 1.0, "delay": 0.1},
        {"kind": "shake", "anchor": "ground", "joint": "Bassin", "repere": "impact", "texture": "smoke", "color": VERT, "size": 1, "duration": 0.25}]},
    "death_chaman_cepe": {"layers": [
        {"kind": "burst", "anchor": "caster", "joint": "Chapeau", "offset": (0, 0.4, 0), "texture": "smoke", "color": (120, 165, 82), "color2": MOUSSE, "size": 1.4, "duration": 1.0, "delay": 1.25, "count": 12, "speed": 4},
        {"kind": "burst", "anchor": "caster", "joint": "Chapeau", "offset": (0, 0.4, 0), "texture": "spark", "color": VERT, "color2": CLAIR, "size": 0.4, "duration": 1.2, "delay": 1.25, "count": 24, "speed": 4}]},
    "aura_chaman_cepe": {"layers": [
        {"kind": "aura", "anchor": "caster", "joint": "Chapeau", "offset": (0, -0.3, 0), "texture": "spark", "color": VERT, "color2": CLAIR, "size": 0.3, "duration": 2.5, "count": 5, "speed": 1, "loop": True}]},
}

THEME = "poison"
JEU = {"m1": "lame", "allure": "standard", "cone": {"variante": "souffle", "effet": "poison"}, "charge": {"variante": "bond"}}
