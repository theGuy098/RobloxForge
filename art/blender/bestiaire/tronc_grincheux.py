"""56 · Tronc grincheux : souche en colère sur quatre racines-pieds, bras de branches, champignons au dos, hache rouillée plantée dans ses cernes.
Mesures prises sur assets_src/monstres/bestiaire/tronc_grincheux/reference.jpg (vue de face 126 px par stud)."""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from mathutils import Vector as V  # noqa: E402

from outils_marches_a import Peau, _quad, coque, cyl, elaguer, feuille, grille, lame, ligne, tube  # noqa: E402

ID = "tronc_grincheux"
MORPHOTYPE = "Massif"
HAUTEUR = 5.0
TRIANGLES = 3900
RANG = "commun"
CENTRE = (0, 0)
VUE = (14, 14)
ZONE_TETE = ((-1.25, -1.6, 0.9), (1.25, -0.4, 3.7))
ARTICULATIONS_EN_PLUS = {"Machoire": "Poitrine", "SourcilG": "Poitrine", "SourcilD": "Poitrine", "Hache": "Poitrine", "RameauG": "CoudeG", "RameauD": "CoudeD",
                         "HancheArG": "Bassin", "GenouArG": "HancheArG", "PatteArG": "GenouArG", "HancheArD": "Bassin", "GenouArD": "HancheArD", "PatteArD": "GenouArD"}
MOUS = ("Rameau",)                   # feuilles : ne comptent pas comme appui
MATIERES = {
    "sombre": {"hex": "#3E2A1D", "matiere": "ecorce", "force": 0.4},
    "ecorce_s": {"hex": "#694930", "matiere": "ecorce", "force": 0.45},
    "ecorce": {"hex": "#825A39", "matiere": "ecorce", "force": 0.45},
    "ecorce_c": {"hex": "#977049", "matiere": "ecorce", "force": 0.45},
    "coupe": {"hex": "#AE8456", "matiere": "bois"},
    "aubier": {"hex": "#C49A6C", "matiere": "bois"},
    "aubier_c": {"hex": "#D3AE80", "matiere": "bois"},
    "cerne": {"hex": "#94693F", "matiere": "bois"},
    "manche": {"hex": "#8C5A34", "matiere": "bois"},
    "metal": {"hex": "#8E939C", "matiere": "metal"},
    "metal_c": {"hex": "#AEB3BB", "matiere": "metal"},
    "rouille": {"hex": "#8C6552", "matiere": "metal"},
    "feuille": {"hex": "#4E8B3A", "matiere": "feuille"},
    "feuille_c": {"hex": "#6BA34C", "matiere": "feuille"},
    "champi": {"hex": "#DA5638", "matiere": "champignon"},
    "champi_c": {"hex": "#E28A68", "matiere": "champignon"},
    "dent": {"hex": "#CDB083", "matiere": "os"},
    "creme": {"hex": "#E0C8A0", "matiere": "champignon"},
    "lueur_braise": {"hex": "#E24A33", "matiere": "lueur"},
    "lueur_orange": {"hex": "#F58A33", "matiere": "lueur"},
    "lueur_jaune": {"hex": "#FFD55A", "matiere": "lueur"},
}
ANIMATIONS = {}
EFFETS = {}

AXE = ((0, 0, 0), (0, 0, 1))
DISQUE = 3.46                        # hauteur de la coupe


def modele(m):
    pivots(m)
    souche(m)
    cernes(m)
    visage(m)
    with m.miroir():
        oeil(m)
        sourcil(m)
        racine(m)
        racine_ar(m)
        bras(m)
    machoire(m)
    champignons(m)
    hache(m)
    print("élagués", elaguer(m))


def pivots(m):
    for n, p in (("Racine", (0, 0, 0)), ("Bassin", (0, 0, 0.75)), ("Poitrine", (0, 0, 1.0)), ("Tete", (0, 0, 2.6)), ("Machoire", (0, -0.55, 1.4)), ("Hache", (0.05, 0.05, 3.46))):
        m.pivot(n, p)
    for n, p in (("Epaule", (1.02, 0.0, 2.16)), ("Coude", (1.82, -0.02, 1.86)), ("Poing", (2.13, -0.12, 1.12)), ("Rameau", (1.78, 0.02, 2.04)), ("Sourcil", (0.52, -1.1, 2.66)),
                 ("Hanche", (0.52, -0.72, 0.84)), ("Genou", (0.8, -1.2, 0.56)), ("Pied", (0.96, -1.58, 0.26)),
                 ("HancheAr", (0.72, 0.6, 0.84)), ("GenouAr", (1.14, 0.96, 0.56)), ("PatteAr", (1.42, 1.18, 0.26))):
        m.pivot2(n, p)


def ray(z):
    """Rayon de la souche : évasée au pied, serrée au milieu, un peu ouverte en haut."""
    t = [(0.0, 1.36), (0.3, 1.29), (0.63, 1.22), (1.2, 1.15), (2.0, 1.13), (2.9, 1.18), (3.5, 1.25), (4.0, 1.29)]
    for (a, ra), (b, rb) in zip(t, t[1:]):
        if z <= b:
            return ra + (rb - ra) * max(0, z - a) / (b - a)
    return t[-1][1]


def hz(i, k=0):
    return ((math.sin(i * 12.9898 + k * 78.233) * 43758.5453) % 1.0) * 2 - 1


# ---------------------------------------------------------------- souche
# lames d'écorce : (angle de début, haut à ses deux bords, bas, ton) ; elles font le tour et s'arrêtent au-dessus du visage devant
LAMES = [(-62, 3.62, 3.58, 2.8, "ecorce"), (-36, 3.5, 3.56, 2.8, "ecorce_c"), (-11, 3.54, 3.5, 2.8, "ecorce"), (12, 3.52, 3.58, 2.8, "ecorce_c"), (37, 3.56, 3.62, 2.8, "ecorce"),
         (62, 3.74, 3.8, 0.1, "ecorce_c"), (86, 3.62, 3.56, 0.1, "ecorce"), (112, 3.6, 3.66, 0.1, "ecorce_c"), (134, 3.86, 3.92, 0.1, "ecorce"), (160, 3.6, 3.52, 0.1, "ecorce_c"),
         (182, 3.5, 3.6, 0.1, "ecorce"), (206, 3.94, 3.9, 0.1, "ecorce_c"), (230, 3.62, 3.7, 0.1, "ecorce"), (254, 3.66, 3.6, 0.1, "ecorce_c"), (276, 3.8, 3.72, 0.1, "ecorce"), (298, 3.62, 3.62, None, "")]


def souche(m):
    with m.art("Bassin"):                                                # pied de la souche, sous le visage et entre les racines
        m.loft([((0, 0, 0.12), 1.0, 1.0), ((0, 0, 0.34), 1.14, 1.12), ((0, 0, 0.8), 1.08, 1.05), ((0, 0, 1.15), 1.0, 0.98)],
               lambda f: "ecorce_s" if f.i else "sombre", n=12, debut="plat", fin="rien", cote=(1, 0, 0), haut=(0, 1, 0), bruit=0.02)
    with m.art("Poitrine"):
        for i, (a0, za, zb, bas, ton) in enumerate(LAMES[:-1]):
            a1 = LAMES[i + 1][0]
            Z = [bas] + [z for z in (0.7, 1.45, 2.25, 3.0) if z > bas + 0.1]
            def bord(k, a, z):                                           # sillon partagé par deux lames : il serpente
                k = k % (len(LAMES) - 1)
                return a + (hz(k, round(z * 10)) * 3.2 if z < 3.2 else hz(k, 5) * 1.5)
            for j in range(len(Z)):
                pass
            rang = []
            for z in Z + [None]:
                za_, zb_ = (z, z) if z is not None else (za, zb)
                zr = z if z is not None else 3.6
                g0, g1 = bord(i, a0, zr), bord(i + 1, a1, zr)
                r = ray(zr) + 0.035 * hz(i, 2) * (1 if bas < 1 else 0.3)
                mid = g0 + (g1 - g0) * (0.42 + 0.2 * hz(i, 3))
                zm = (za_ + zb_) / 2 + (0.03 if z is None else 0)
                rang.append([cyl(g0, za_, r - 0.075), cyl(g0 + 1.7, za_, r), cyl(mid, zm, r + 0.02 + 0.015 * hz(i, zr * 7)), cyl(g1 - 1.7, zb_, r), cyl(g1, zb_, r - 0.075)])
            autre = "ecorce" if ton == "ecorce_c" else "ecorce_s"
            c = cyl((a0 + a1) / 2, 0, 1)
            with_fil = (cyl((a0 + a1) / 2, bas, 1.2), cyl((a0 + a1) / 2, 3.6, 1.2), 0.28)
            for k in range(len(rang) - 1):
                clair = hz(i * 7 + k, 4) > 0
                grille(m, lambda _, j, q: ("sombre" if i % 3 == 0 else "ecorce_s", ton if clair else autre, autre if clair else ton, "ecorce_s")[j], [rang[k], rang[k + 1]], c, fil=with_fil)
            h = rang[-1]                                                 # tranche du haut : biseau clair, puis paroi intérieure
            ch = [p + V((0, 0, 0.045)) - cyl((a0 + a1) / 2, 0, 0.05) for p in h[1:4]]
            dd = [cyl(math.degrees(math.atan2(p.x, -p.y)), p.z - 0.01, 1.03) for p in ch]
            bb = [V((p.x * 0.98, p.y * 0.98, DISQUE - 0.05)) for p in dd]
            grille(m, "coupe", [h[1:4], ch], c + V((0, 0, 0.6)))
            grille(m, "coupe", [ch, dd], (0, 0, 1))
            grille(m, "ecorce_s", [dd, bb], -c)
            for p, q, d, e, s in ((h[0], h[1], dd[0], bb[0], -1), (h[4], h[3], dd[2], bb[2], 1)):   # flancs, vus aux créneaux
                t = cyl((a0 + a1) / 2 + 90, 0, 1) * s
                b = V((p.x, p.y, DISQUE - 0.05))
                m._verser([_quad(m, "ecorce_s", [p, d, e, b], t), _quad(m, "coupe", [q, ch[0 if s < 0 else 2], d, p], t)])
            if bas > 1:                                                  # dessous des lames de devant, au-dessus des sourcils
                b = rang[0]
                grille(m, "sombre", [b, [p * 0.9 + V((0, 0, 0.1 * p.z)) for p in b]], (0, 0, -1))
        # écorce rapportée : plaques qui chevauchent les lames, sur les flancs et le dos
        p = Peau(m, ["Poitrine"])
        for pts, L, role in (([(74, 0.5), (78, 1.0), (75, 1.6)], [0.15, 0.2, 0.09], "ecorce_c"), ([(100, 2.5), (98, 2.95), (101, 3.3)], [0.1, 0.16, 0.12], "ecorce_c"),
                             ([(172, 0.35), (170, 0.85), (174, 1.45)], [0.24, 0.3, 0.12], "ecorce_c"), ([(196, 0.9), (194, 1.6), (197, 2.3)], [0.1, 0.17, 0.08], "ecorce"),
                             ([(147, 1.5), (149, 2.2), (146, 2.9)], [0.09, 0.15, 0.08], "ecorce_c"), ([(288, 0.5), (284, 1.05), (287, 1.7)], [0.16, 0.2, 0.09], "ecorce"),
                             ([(262, 2.4), (264, 2.9), (261, 3.25)], [0.09, 0.15, 0.1], "ecorce"), ([(215, 0.45), (218, 1.0), (214, 1.5)], [0.16, 0.22, 0.1], "ecorce")):
            lame(m, p, role, [cyl(a, z, 1.2) for a, z in pts], L, [0.05, 0.085, 0.045], AXE)


def cernes(m):
    """Détail signature : les anneaux de croissance de la coupe, un peu décentrés, avec deux fentes de séchage."""
    with m.art("Poitrine"):
        n = 16
        c = V((0.04, -0.03, 0))
        R = [(0.0, "cerne"), (0.1, "aubier_c"), (0.25, "cerne"), (0.295, "aubier"), (0.44, "cerne"), (0.485, "aubier_c"), (0.63, "cerne"), (0.675, "aubier"), (0.82, "cerne"), (0.86, "aubier_c"), (1.0, "cerne"), (1.06, None)]
        F = []

        def pt(i, r):
            a = i / n * 360
            q = cyl(a, DISQUE + 0.02 * (1 - r), r * (1 + 0.05 * math.sin(math.radians(a * 2 + 40)) * min(1, 1.6 - r * 1.4)))
            return q + c * (1 - r)
        for (r0, role), (r1, _) in zip(R, R[1:]):
            for i in range(n):
                F.append(_quad(m, role, [pt(i, r0), pt(i + 1, r0), pt(i + 1, r1), pt(i, r1)] if r0 else [pt(i, 0), pt(i, r1), pt(i + 1, r1)], V((0, 0, 1))))
        m._verser(F)
        for a, r0, r1, w in ((24, 0.3, 1.04, 0.035), (208, 0.42, 1.04, 0.03)):
            o, b = cyl(a, DISQUE + 0.022, r0), cyl(a - 4, DISQUE + 0.012, r1)
            s = cyl(a + 90, 0, w)
            m._verser([_quad(m, "sombre", [o, b + s, b - s], V((0, 0, 1)))])


# ---------------------------------------------------------------- visage
def yf(x, z, dy=0.0):
    r = ray(z) + 0.02
    return -math.sqrt(max(0.05, r * r - x * x)) + dy


def rangee(pts, z7, z8):
    """Une ligne du visage : (x, z, décalage vers l'arrière), finie par deux points sous la première lame de côté."""
    L = [V((x, yf(x, z, dy), z)) for x, z, dy in pts]
    return L + [cyl(56, z7, ray(z7) + 0.01), cyl(66, z8, ray(z8) - 0.05)]


def lignes_visage():
    return [
        rangee([(0, 1.86, -.04), (.14, 1.93, -.02), (.26, 1.9, -.03), (.37, 1.74, -.05), (.47, 1.84, -.03), (.6, 1.68, -.05), (.79, 1.3, .0)], 1.3, 1.3),
        rangee([(0, 2.06, -.18), (.14, 2.06, -.12), (.28, 2.02, -.1), (.39, 1.95, -.12), (.52, 1.96, -.1), (.68, 1.83, -.1), (.86, 1.5, -.05)], 1.44, 1.44),
        rangee([(0, 2.16, -.3), (.13, 2.16, -.23), (.24, 2.14, -.08), (.38, 2.06, -.03), (.52, 2.05, -.03), (.69, 2.04, -.03), (.84, 2.02, -.01)], 1.96, 1.9),
        rangee([(0, 2.34, -.22), (.1, 2.34, -.17), (.2, 2.34, -.04), (.27, 2.3, -.05), (.45, 2.14, -.09), (.64, 2.13, -.09), (.8, 2.29, -.03)], 2.3, 2.3),
        rangee([(0, 2.6, -.12), (.09, 2.56, -.1), (.2, 2.47, .02), (.29, 2.4, .0), (.47, 2.5, -.02), (.65, 2.59, -.02), (.79, 2.62, .0)], 2.6, 2.6),
        rangee([(0, 3.0, .06), (.12, 3.0, .06), (.24, 3.0, .06), (.4, 3.0, .06), (.55, 3.0, .06), (.7, 3.0, .06), (.86, 3.0, .06)], 3.0, 3.0),
    ]


def visage(m):
    L = lignes_visage()
    fil = ((0.4, -1.2, 1.2), (0.4, -1.2, 3.0), 0.3)
    with m.art("Poitrine"), m.miroir():
        def ton(i, j, c):
            if i == 3 and 3 <= j <= 5:
                return None                                              # trou de l'œil
            if i == 0:
                return "ecorce_c" if j < 6 else "ecorce"
            if i == 1:
                return "ecorce_c" if j < 2 else "ecorce" if j % 2 else "ecorce_s"
            if i == 2:
                return "ecorce_c" if j < 1 or 3 <= j <= 5 else "ecorce" if j in (1, 6) else "ecorce_s"
            return "ecorce" if j < 1 else "ecorce_s" if j < 7 else "ecorce"
        grille(m, ton, L, (0.25, -1, 0), fil=fil)
        # joue sous les coins de la bouche, jusqu'aux racines
        bas = [L[0][6:]] + [[V((x, yf(x, z, 0.04), z)), cyl(56, z, ray(z) + 0.02), cyl(66, z, ray(z) - 0.05)] for x, z in ((.76, .8), (.78, .25))]
        grille(m, lambda i, j, c: ("ecorce_s", "ecorce")[(i + j) % 2], bas, (0.7, -1, 0), fil=fil)
        # intérieur de la gueule : palais sombre et fond
        dedans = [V((p.x * 0.96, p.y + 0.34, p.z + 0.03)) for p in L[0][:7]]
        grille(m, "sombre", [L[0][:7], dedans], (0, 0, -1))
        fond = [V((p.x, p.y, 0.95)) for p in dedans]
        grille(m, "sombre", [dedans, fond], (0, -1, 0))


def oeil(m):
    """Œil de braise au fond de son orbite : cerne sombre, anneau rouge, orange, cœur jaune."""
    L = lignes_visage()
    tour = [L[3][3], L[3][4], L[3][5], L[3][6], L[4][6], L[4][5], L[4][4], L[4][3]]
    c = sum(tour, V()) / 8
    n = V((c.x * 0.75, c.y, 0)).normalized()

    def anneau(k, fond):
        return [c + (p - c) * k - n * fond for p in tour]
    with m.art("Poitrine"):
        A = [tour, anneau(0.9, 0.13), anneau(0.66, 0.1), anneau(0.36, 0.08)]
        for (u, v, role) in ((A[0], A[1], "sombre"), (A[1], A[2], "lueur_braise"), (A[2], A[3], "lueur_orange")):
            for i in range(8):
                k = (i + 1) % 8
                o = c - (u[i] + u[k]) / 2
                grille(m, role, [[u[i], u[k]], [v[i], v[k]]], o + n * 0.02 if role == "sombre" else n)
        m._verser([_quad(m, "lueur_jaune", [A[3][i], A[3][(i + 1) % 8], c - n * 0.065], n) for i in range(8)])
        # poche sous l'œil
        p = Peau(m, ["Poitrine"], sauf=("lueur_braise", "lueur_orange", "lueur_jaune"))
        lame(m, p, "ecorce_c", [(0.24, -2, 2.24), (0.4, -2, 2.08), (0.64, -2, 2.05), (0.86, -2, 2.2)], [0.04, 0.065, 0.07, 0.04], [0.04, 0.07, 0.07, 0.04], AXE)


def sourcil(m):
    """Arcade : grosse planche d'écorce taillée, en deux morceaux, qui plonge vers le nez."""
    def P(x, z, dy):
        return V((x, yf(x, z, dy), z))
    with m.art("SourcilG"):
        for S, role in (([(0.05, 2.36, 2.6, 0.24), (0.34, 2.45, 2.78, 0.3), (0.56, 2.54, 2.9, 0.3)], "ecorce_c"), ([(0.52, 2.54, 2.86, 0.27), (0.8, 2.62, 2.96, 0.27), (1.0, 2.68, 2.86, 0.18)], "ecorce")):
            pts = []
            for x, z0, z1, e in S:
                pts += [P(x, z0, -e * 0.75), P(x, z0 + 0.07, -e), P(x, z1 - 0.07, -e * 0.9), P(x, z1, -e * 0.55), P(x, z0, 0.06), P(x, z1, 0.06)]
            coque(m, lambda n, o, role=role: "ecorce_s" if n.z < -0.5 else "coupe" if n.z > 0.75 else role, pts, sans=(0.35, 1, 0), fil=(pts[1], pts[13], 0.18, (0, 0, 1)))


def machoire(m):
    """Menton de lattes brisées : lèvre claire, dents carrées au milieu, un croc de chaque côté."""
    with m.art("Machoire"):
        #        x, lèvre, bas : lattes séparées par des sillons
        X = [(0.0, 1.66, 0.34, 0), (0.20, 1.65, 0.45, 0), (0.225, 1.64, 0.47, 1), (0.25, 1.62, 0.52, 0), (0.42, 1.56, 0.62, 0), (0.445, 1.55, 0.64, 1), (0.47, 1.53, 0.7, 0), (0.66, 1.42, 0.86, 0), (0.80, 1.24, 1.06, 0)]

        def col(k, z, e):
            x, _, _, creux = X[k]
            return V((x, -math.sqrt(1.24 ** 2 - x * x) - e + (0.06 if creux else 0), z))
        with m.miroir():
            K = range(len(X))
            def h(k, t):
                return X[k][2] + (X[k][1] - X[k][2]) * t
            R = [[col(k, h(k, 0), -0.02) for k in K], [col(k, h(k, 0.3), 0.04) for k in K], [col(k, h(k, 0.72), 0.1) for k in K], [col(k, X[k][1] - 0.07, 0.15) for k in K], [col(k, X[k][1], 0.1) for k in K]]
            tons = ("ecorce_c", "ecorce_s", "ecorce_s", "ecorce", "ecorce_s", "ecorce_s", "ecorce_c", "ecorce")
            grille(m, lambda i, j, c: "aubier" if i == 3 else tons[j] if i != 1 or tons[j] == "ecorce_s" else ("ecorce" if j % 2 == 0 else "ecorce_c"), R, (0.2, -1, 0), fil=((0.3, -1.3, 0.4), (0.3, -1.3, 1.6), 0.2))
            der = [V((p.x * 0.93, p.y + 0.24, p.z - 0.01)) for p in R[4]]
            grille(m, "coupe", [R[4], der], (0, 0, 1))
            dos = [V((p.x * 0.93, p.y + 0.2, p.z + 0.04)) for p in R[0]]
            grille(m, "sombre", [R[0], dos], (0, 0, -1))
            grille(m, "sombre", [dos, der], (0, 1, 0))
            m._verser([_quad(m, "sombre", [R[0][8], R[2][8], R[4][8], der[8], dos[8]], V((1, 0.3, 0)))])
            for x, w, h_, z in ((0.1, 0.095, 0.11, 1.63), (0.29, 0.085, 0.1, 1.575)):       # dents plates
                y = -math.sqrt(1.24 ** 2 - x * x) - 0.03
                coque(m, "dent", [V((x + sx * w, y + sy * 0.05, z)) for sx in (-1, 1) for sy in (-1, 1)] + [V((x + sx * w * 0.86, y + 0.03 * sy, z + h_)) for sx in (-1, 1) for sy in (-1, 1)], sans=(0, 0, -1))
            b = V((0.585, -math.sqrt(1.24 ** 2 - 0.34) - 0.05, 1.46))    # croc
            m.loft([(b - V((0, 0, 0.05)), 0.085, 0.075), (b + V((0.01, -0.02, 0.11)), 0.06, 0.055), (b + V((-0.03, -0.01, 0.25)), 0, 0)], "dent", n=4, debut="rien", fin="pointe")


# ---------------------------------------------------------------- racines
def bois_racine(f):
    return "ecorce_c" if f.h > 0.5 else "ecorce_s" if f.h < -0.3 else "ecorce"


def racine(m):
    """Racine-pied de devant : départ épais sous l'écorce, genou noueux, deux orteils fourchus."""
    h, g, p = V((0.52, -0.72, 0.84)), V((0.8, -1.2, 0.56)), V((0.96, -1.58, 0.26))
    _racine(m, "Hanche", "Genou", "Pied", h, g, p, ((1.3, -2.12, 0.0), (0.66, -2.06, 0.0)), (1, 0.45, 0))


def racine_ar(m):
    h, g, p = V((0.72, 0.6, 0.84)), V((1.14, 0.96, 0.56)), V((1.42, 1.18, 0.26))
    _racine(m, "HancheAr", "GenouAr", "PatteAr", h, g, p, ((2.0, 1.12, 0.0), (1.42, 1.78, 0.0)), (0.6, -0.8, 0))


def _racine(m, ah, ag, ap, h, g, p, bouts, cote):
    haut = (0, 0, 1)
    d = (p - h)
    d.z = 0
    d.normalize()
    with m.art(ah + "G"):
        m.loft([(h - d * 0.25 + V((0, 0, 0.16)), 0.3, 0.3), (h + d * 0.05, 0.36, 0.42), (h.lerp(g, 0.55), 0.35, 0.36), (g, 0.27, 0.27)], bois_racine, n=7, cote=cote, haut=haut, debut="rien", fin="rond", bruit=0.03)
        q = Peau(m, [ah + "G"])
        s = V(cote).normalized()
        for k, role, w in ((0.0, "ecorce_c", 0.17), (0.24, "ecorce", 0.14), (-0.24, "ecorce", 0.14)):
            lame(m, q, role, [h - d * 0.16 + s * k * 0.7 + V((0, 0, 0.62)), h + d * 0.2 + s * k + V((0, 0, 0.5)), g - d * 0.04 + s * k * 0.75 + V((0, 0, 0.36))], [w * 0.55, w, w * 0.6], 0.07, (h, g - h))
    with m.art(ag + "G"):
        m.loft([(g - d * 0.1 + V((0, 0, 0.03)), 0.22, 0.22), (g + d * 0.04, 0.29, 0.29), (g.lerp(p, 0.6), 0.23, 0.23), (p, 0.19, 0.19)], bois_racine, n=7, cote=cote, haut=haut, debut="rien", fin="rond", bruit=0.03)
    with m.art(ap + "G"):
        for i, b in enumerate(bouts):
            b = V(b)
            u = (b - p)
            u.z = 0
            L = u.length
            u.normalize()
            r = 0.2 if i == 0 else 0.15
            m.loft([(p - u * 0.12 + V((0, 0, 0.03)), r * 0.85, r * 0.9), (p + u * L * 0.22 + V((0, 0, -0.03)), r * 1.05, r), (V((p.x, p.y, 0.115)) + u * L * 0.6, r * 0.66, 0.115), (V((b.x, b.y, 0.02)), 0, 0)],
                   bois_racine, n=5, haut=haut, cote=u.cross(V((0, 0, 1))), debut="rien", fin="pointe", bruit=0.02)


# ---------------------------------------------------------------- bras
def bras(m):
    e, k, w = V((1.02, 0, 2.16)), V((1.82, -0.02, 1.86)), V((2.13, -0.12, 1.12))
    with m.art("EpauleG"):
        m.loft([(V((0.86, 0, 2.2)), 0.3, 0.32), (V((1.18, 0, 2.18)), 0.28, 0.31), (V((1.52, 0, 2.08)), 0.24, 0.26), (k, 0.24, 0.24)], bois_racine, n=7, cote=(0, 1, 0), haut=(0, 0, 1), debut="rien", fin="rond", bruit=0.03)
        q = Peau(m, ["EpauleG"])
        for dy, role in ((-0.3, "ecorce_c"), (0.28, "ecorce")):
            lame(m, q, role, [V((1.06, dy, 2.42)), V((1.4, dy, 2.36)), V((1.76, dy * 0.8, 2.1))], [0.07, 0.115, 0.06], 0.06, (e, k - e))
        m.loft([(V((1.02, 0, 2.2)), 0.36, 0.38), (V((1.2, 0, 2.17)), 0.3, 0.33)], lambda f: "ecorce_s", n=8, cote=(0, 1, 0), haut=(0, 0, 1), debut="rien", fin="plat")       # bourrelet au départ du bras
    with m.art("CoudeG"):
        m.loft([(k + V((-0.06, 0, 0.1)), 0.2, 0.2), (k + V((0.05, -0.01, -0.08)), 0.28, 0.28), (k.lerp(w, 0.55), 0.235, 0.25), (w, 0.2, 0.19)], bois_racine, n=7, cote=(0, 1, 0), haut=(1, 0, 0), debut="rien", fin="rond", bruit=0.04)
        q = Peau(m, ["CoudeG"])
        for a, role in ((V((0.7, -0.7, 0.2)), "ecorce_c"), (V((-0.6, -0.8, 0)), "ecorce"), (V((0.6, 0.8, 0)), "ecorce")):
            lame(m, q, role, [k.lerp(w, t) + a * 0.4 for t in (0.02, 0.45, 0.92)], [0.06, 0.1, 0.055], 0.055, (k, w - k))
    with m.art("RameauG"):
        o = V((1.78, 0.02, 1.98))
        t = V((1.88, 0.06, 2.3))
        m.loft([(o, 0.06, 0.06), (t, 0.035, 0.035), (V((1.84, 0.07, 2.44)), 0.02, 0.02)], "ecorce_s", n=4, debut="rien", fin="rien")
        feuille(m, "feuille_c", (1.86, 0.065, 2.36), (-0.12, -0.05, 1), (0.25, -1, 0.1), 0.5, 0.145, dessous="feuille")
        feuille(m, "feuille", t - V((0, 0, 0.03)), (1, -0.05, 0.28), (-0.1, -0.7, 0.75), 0.5, 0.15, dessous="feuille")
    main(m, w)


def main(m, w):
    with m.art("PoingG"):
        m.loft([(w + V((-0.02, 0.02, 0.12)), 0.16, 0.16), (w + V((0.02, -0.02, -0.06)), 0.25, 0.19), (w + V((0.02, -0.05, -0.26)), 0.29, 0.17)], bois_racine, n=6, cote=(0.8, 0.6, 0), haut=(0.6, -0.8, 0), debut="rien", fin="plat", bruit=0.02)
        for b, c, f, r in (((0.2, -0.0, -0.22), (0.31, -0.06, -0.48), (0.2, -0.14, -0.78), 0.11),          # trois doigts et un pouce, crochus
                           ((0.06, -0.13, -0.25), (0.13, -0.24, -0.52), (0.0, -0.3, -0.82), 0.11),
                           ((-0.1, -0.1, -0.24), (-0.12, -0.25, -0.48), (-0.22, -0.28, -0.74), 0.1),
                           ((-0.16, 0.0, -0.08), (-0.36, -0.06, -0.25), (-0.4, -0.12, -0.54), 0.1)):
            b, c, f = w + V(b), w + V(c), w + V(f)
            m.loft([(b, r, r), (c, r * 1.05, r * 1.05), (f, 0, 0)], lambda g: "ecorce_c" if g.h > 0.2 else "ecorce_s" if g.i else "ecorce", n=5, haut=(0.4, -1, 0), debut="rien", fin="pointe")


# ---------------------------------------------------------------- champignons et hache
def champignons(m):
    """Quatre langues-de-feu en gradins, toutes sur son flanc droit et son dos, comme sur la fiche."""
    with m.art("Poitrine"):
        for a, z, r in ((-84, 2.78, 0.33), (-112, 1.2, 0.33), (-150, 2.42, 0.36), (-166, 1.98, 0.29)):
            d = cyl(a, 0, 1)
            c = cyl(a, z, ray(z) + r * 0.42)
            s = (d.y * -1, d.x, 0)
            m.loft([(c - V((0, 0, 0.3 * r / 0.33)) - d * r * 0.3, r * 0.2, r * 0.2), (c + V((0, 0, 0.0)), r * 0.42, r * 0.42)], "creme", n=6, cote=s, haut=d, debut="plat", fin="rien")
            m.loft([(c - V((0, 0, 0.03)), r * 0.3, r * 0.3), (c - V((0, 0, 0.015)), r, r), (c + V((0, 0, 0.05)), r * 1.02, r * 1.02), (c + V((0, 0, 0.17)), r * 0.62, r * 0.62), (c + V((0, 0, 0.25)), 0, 0)],
                   lambda f: ("creme", "champi_c", "champi", "champi")[f.i], n=9, cote=s, haut=d, debut="rien", fin="pointe", bruit=0.02)


def hache(m):
    """Hache de bûcheron plantée en biais : fer rouillé au tranchant dans les cernes, manche courbe vers l'arrière gauche."""
    u = V((0.69, 0.724, 0)).normalized()
    w = V((u.y, -u.x, 0))
    o = V((-0.02, -0.02, 0))

    def P(a, z, e):
        return o + u * a + V((0, 0, z)) + w * e
    with m.art("Hache"):
        prof = [(4.4, -0.3, 0.22, 0.16), (4.18, -0.29, 0.22, 0.175), (3.92, -0.25, 0.26, 0.14), (3.68, -0.23, 0.46, 0.08), (3.54, -0.22, 0.72, 0.04), (3.4, -0.2, 0.84, 0.004)]
        for s in (1, -1):
            L = [[P(a, z, e * s), P(a + (b - a) * 0.5, z, e * s * 1.12), P(b, z + (0.07 if i > 2 else 0), e * s)] for i, (z, a, b, e) in enumerate(prof)]
            grille(m, lambda i, j, c: ("metal_c", "metal", "rouille", "metal", "metal_c")[i] if j else ("metal", "metal", "metal", "rouille", "metal_c")[i], L, w * s, fil=(P(0, 4.3, 0), P(0, 3.3, 0), 0.3))
        for k in (0, 2):
            d = -u if k == 0 else u
            C = [[P(a if k == 0 else b, z + (0.07 if i > 2 and k else 0), e), P(a if k == 0 else b, z + (0.07 if i > 2 and k else 0), -e)] for i, (z, a, b, e) in enumerate(prof)]
            grille(m, "metal_c" if k == 0 else "metal", C, d)
        z, a, b, e = prof[0]
        t = [P(a, z, e), P((a + b) / 2, z, e * 1.12), P(b, z, e), P(b, z, -e), P((a + b) / 2, z, -e * 1.12), P(a, z, -e)]
        m._verser([_quad(m, "metal_c", t, V((0, 0, 1)))])
        S = [(P(-0.42, 3.94, 0), 0.1, 0.12), (P(-0.2, 4.0, 0), 0.105, 0.125), (P(0.24, 4.1, 0), 0.105, 0.125), (P(0.8, 4.2, 0), 0.1, 0.125), (P(1.35, 4.42, 0), 0.105, 0.13), (P(1.9, 4.72, 0), 0.115, 0.145), (P(2.38, 4.86, 0), 0.13, 0.17)]
        m.loft(S, lambda f: "manche" if f.h < 0.35 else "ecorce_c", n=6, cote=w, haut=(0, 0, 1), debut="plat", fin="plat", bruit=0.02)
THEME = "nature"
JEU = {"m1": "ecrasement", "allure": "lourd", "cone": {"variante": "onde", "effet": "etourdit"}, "charge": {"variante": "ruee"}}
