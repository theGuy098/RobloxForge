"""Grillades de rivière et de mer, et les seize plats du Val d'Aube (vaisselle à huit pans du village)."""
import math

from mathutils import Vector

from formes_plats import (BETES, MATIERE_PLAT, bol, champignon, fruit, legume, pain, plat, pose, repere)
from outils import (BOIS, CERAMIQUE, CREME, EMAIL_BLEU, FER, TAU, V, anneau, bille, boite, bouger, boule, depuis, feuille, forme,
                    gemme, groupe, teinte, tour, tube)

# poisson : (forme, peau, accent)
MER = {
    "ardon": ("fusele", (176, 188, 196), (214, 70, 44)), "arpe": ("fusele", (178, 138, 62), (110, 74, 40)),
    "rochet": ("fusele", (118, 140, 66), (226, 214, 130)), "ruite": ("fusele", (150, 150, 112), (196, 74, 70)),
    "aumon": ("fusele", (238, 138, 104), (96, 100, 112)), "erche": ("fusele", (164, 170, 70), (50, 70, 42)),
    "ardine": ("fusele", (150, 176, 206), (52, 76, 120)), "areng": ("fusele", (182, 198, 204), (58, 104, 100)),
    "aquereau": ("fusele", (88, 150, 160), (28, 40, 60)), "hon": ("fusele", (70, 88, 130), (236, 196, 60)),
    "orue": ("fusele", (182, 162, 120), (96, 82, 56)), "ar": ("fusele", (140, 156, 170), (64, 72, 90)),
    "orade": ("fusele", (196, 196, 188), (232, 180, 50)), "sturgeon": ("fusele", (112, 108, 100), (214, 204, 170)),
    "ilure": ("fusele", (92, 84, 70), (48, 42, 36)), "anche": ("fusele", (116, 122, 56), (60, 56, 30)),
    "ole": ("plat", (190, 150, 100), (104, 74, 48)), "aie": ("raie", (150, 130, 112), (86, 68, 60)),
    "nguille": ("long", (100, 108, 62), (214, 190, 100)), "amproie": ("long", (116, 90, 78), (206, 120, 90)),
    "rabe": ("crabe", (226, 88, 38), (70, 36, 30)), "omard": ("homard", (204, 42, 34), (90, 24, 22)),
    "revette": ("crevette", (248, 142, 108), (156, 62, 48)), "oule": ("moule", (52, 58, 96), (244, 150, 48)),
    "uitre": ("huitre", (158, 152, 136), (232, 214, 178)), "almar": ("calmar", (236, 186, 176), (150, 60, 80)),
    "oulpe": ("poulpe", (190, 78, 104), (244, 176, 170)), "eduse": ("meduse", (170, 150, 230), (236, 170, 220)),
    "lgue": ("algue", (64, 128, 74), (150, 160, 60)), "erle_d_huitre": ("perle", (170, 160, 150), (240, 240, 250)),
}
# long du corps, demi-hauteur, épaisseur relative
GALBE = {"ardon": (1.8, 0.4, 0.5), "arpe": (1.8, 0.54, 0.55), "rochet": (2.3, 0.3, 0.6), "ruite": (2.0, 0.37, 0.55),
         "aumon": (2.2, 0.44, 0.55), "erche": (1.75, 0.5, 0.45), "ardine": (1.7, 0.27, 0.55), "areng": (1.8, 0.34, 0.45),
         "aquereau": (2.0, 0.3, 0.6), "hon": (2.0, 0.55, 0.65), "orue": (2.1, 0.42, 0.6), "ar": (2.0, 0.42, 0.5),
         "orade": (1.65, 0.58, 0.4), "sturgeon": (2.4, 0.3, 0.7), "ilure": (2.2, 0.38, 0.75), "anche": (1.7, 0.46, 0.55)}


def poisson(k, nom, b, c, ech=1.0):
    """Poisson entier, tête à droite, flanc vers -y, axe x, posé autour de z = 0."""
    L, H, E = GALBE[nom]
    L, H = L * ech, H * ech
    prof = [(0.07, -0.5), (0.3, -0.38), (0.82, -0.14), (1.0, 0.08), (0.86, 0.27), (0.55, 0.41), (0.0, 0.5)]
    if nom == "rochet":
        prof = [(0.1, -0.5), (0.4, -0.36), (0.9, -0.1), (0.95, 0.13), (0.62, 0.28), (0.3, 0.36), (0.22, 0.48), (0.0, 0.53)]
    if nom == "ilure":
        prof = [(0.05, -0.5), (0.25, -0.35), (0.6, -0.1), (0.95, 0.15), (1.0, 0.32), (0.72, 0.45), (0.0, 0.49)]
    vs = tour(b, [(r * H, z * L) for r, z in prof], 12, echelle=(1, E, 1))
    bouger(vs, rot=(0, math.pi / 2, 0))

    def haut(x):
        u = x / L
        for (r0, z0), (r1, z1) in zip(prof, prof[1:]):
            if z0 <= u <= z1:
                return (r0 + (r1 - r0) * (u - z0) / (z1 - z0)) * H
        return 0.1 * H
    q = -L / 2
    fourche = nom not in ("ilure", "anche", "orue")
    for s in (-1, 1):
        feuille(c, (q + 0.07, 0, s * 0.02), (-1, 0, s * (0.75 if fourche else 0.35)), 0.48 * ech, 0.26 * ech, 0.035)
    # dorsale et ventrale
    n = {"erche": 7, "ar": 5, "sturgeon": 0, "orade": 7, "orue": 3}.get(nom, 3)
    for i in range(n):
        x = L * (0.12 - i * (0.42 / max(1, n)))
        feuille(c, (x, 0, haut(x) - 0.04), (-0.55, 0, 1), (0.3 if nom != "orue" else 0.25) * ech, 0.14 * ech, 0.03)
    feuille(c, (-L * 0.18, 0, -haut(-L * 0.18) + 0.04), (-0.8, 0, -1), 0.27 * ech, 0.14 * ech, 0.03)
    feuille(c, (L * 0.17, -haut(L * 0.17) * E, -H * 0.25), (-1, -0.35, -0.55), 0.34 * ech, 0.16 * ech, 0.03)
    # œil et ouïe
    x = L * 0.34
    bille(c, (x, -haut(x) * E * 0.93, H * 0.22 * (haut(x) / H)), 0.075 * ech, 7)
    g = L * 0.22
    tube(c, [(g - 0.05, -haut(g) * E * 0.72, haut(g) * 0.65), (g + 0.05, -haut(g) * E * 1.0, 0),
             (g - 0.05, -haut(g) * E * 0.72, -haut(g) * 0.65)], 0.028 * ech, 4)
    # marques de gril, propres à tous
    for i, u in enumerate(() if nom in ("aumon", "ruite", "rochet", "orade") else (-0.2, -0.05, 0.1)):
        x = L * u
        h = haut(x)
        tube(c, [(x - 0.1, -h * E * 0.62, h * 0.74), (x + 0.03, -h * E * 1.0, 0.0), (x + 0.12, -h * E * 0.7, -h * 0.66)],
             0.03 * ech, 4)
    # signes d'espèce
    if nom in ("ilure", "orue", "sturgeon", "arpe", "anche"):
        for s, z in ((-1, -0.05), (-1, -0.16), (-0.3, -0.2)):
            fin = 0.5 if nom == "ilure" else 0.22
            tube(c, [(L * 0.45, s * 0.08, z * H * 2), (L * 0.5 + fin * 0.5, s * 0.14, z - 0.1),
                     (L * 0.45 + fin, s * 0.2, z - 0.24)], lambda u: 0.028 * (1 - u * 0.8), 4)
    if nom == "sturgeon":
        for i in range(9):
            x = L * (-0.32 + i * 0.08)
            gemme(c, (x, 0, haut(x)), 0.075, 0.11, 4)
        tube(b, [(L * 0.42, 0, 0.02), (L * 0.66, 0, -0.02)], lambda u: 0.11 * (1 - u * 0.75), 6)
    if nom in ("hon", "aquereau"):
        for i in range(5):
            x = -L * (0.2 + i * 0.055)
            for s in (-1, 1):
                gemme(c, (x, 0, s * (haut(x) + 0.02)), 0.045, 0.07, 4)
    if nom in ("aumon", "ruite", "rochet", "orade"):
        for i in range(8):
            u = -0.3 + i * 0.07
            x, z = L * u, haut(L * u) * (0.45 if i % 2 else 0.2)
            y = -E * math.sqrt(max(0, haut(x) ** 2 - z * z))
            bille(c, (x, y, z), (0.04, 0.035, 0.04) if nom != "rochet" else (0.075, 0.035, 0.028), 5)
        if nom == "orade":
            anneau(c, (L * 0.3, -haut(L * 0.3) * E * 0.6, H * 0.5), 0.12, 0.028, (0.1, 1, -0.4), 10, 4)


def crustace(k, genre, b, c):
    if genre == "crabe":
        boule(b, (0, 0, 0.3), (0.62, 0.45, 0.3), 2, 0.05, 3)
        for s in (-1, 1):
            for i in range(3):
                y = 0.22 - i * 0.22
                tube(b, [(s * 0.48, y, 0.28), (s * 0.82, y - 0.04, 0.45), (s * 1.02 - s * i * 0.04, y - 0.16, 0.02)],
                     lambda u: 0.075 * (1 - u * 0.75), 5)
            tube(b, [(s * 0.4, -0.3, 0.26), (s * 0.82, -0.52, 0.38), (s * 0.68, -0.82, 0.42)], 0.1, 6)
            boule(b, (s * 0.64, -0.92, 0.45), (0.22, 0.26, 0.17), 1)
            for d, z in ((-0.12, 0.02), (0.1, -0.02)):
                tube(c, [(s * 0.64 + d, -1.1, 0.45 + z), (s * 0.64 + d * 0.15, -1.35, 0.47 + z)], lambda u: 0.07 * (1 - u * 0.8), 5)
            tube(b, [(s * 0.14, -0.36, 0.45), (s * 0.19, -0.44, 0.68)], 0.035, 5)
            bille(c, (s * 0.19, -0.44, 0.72), 0.08, 7)
        for x, y in ((-0.25, 0.1), (0.2, 0.15), (0.0, -0.12)):
            bille(c, (x, y, 0.57), (0.09, 0.07, 0.035), 7)
    elif genre == "homard":
        boule(b, (0.2, 0, 0.3), (0.5, 0.3, 0.27), 2, 0.04, 1)
        for i in range(5):
            x = -0.35 - i * 0.19
            vs = boule(b, (0, 0, 0), (0.17, 0.27 - i * 0.025, 0.22 - i * 0.025), 1)
            bouger(vs, (x, 0, 0.28 - i * 0.03))
        for s in (-1, 0, 1):
            feuille(b, (-1.2, s * 0.05, 0.13), (-1, s * 0.75, 0), 0.4, 0.24, 0.05, face=(0, 0, 1))
        for s in (-1, 1):
            tube(b, [(0.45, s * 0.2, 0.26), (0.78, s * 0.56, 0.3), (1.12, s * 0.46, 0.34)], 0.09, 6)
            boule(b, (1.32, s * 0.43, 0.35), (0.34, 0.2, 0.15), 1)
            for d in (-0.11, 0.12):
                tube(b, [(1.5, s * 0.43 + d, 0.35), (1.86, s * 0.43 + d * 0.25, 0.37)], lambda u: 0.075 * (1 - u * 0.85), 5)
            bille(c, (0.66, s * 0.11, 0.5), 0.07, 6)
            tube(c, [(0.66, s * 0.06, 0.45), (1.1, s * 0.12, 0.85), (0.7, s * 0.5, 1.05), (0.0, s * 0.62, 0.95)], 0.022, 4)
            for i in range(3):
                tube(c, [(0.3 - i * 0.24, s * 0.22, 0.2), (0.25 - i * 0.26, s * 0.55, 0.02)], 0.03, 4)
    else:  # crevettes, en trois
        for n, (dx, dy, dz, rz) in enumerate(((-0.5, 0.25, 0.1, 0.3), (0.35, 0.3, 0.14, -0.4), (0.0, -0.35, 0.18, 0.1))):
            av = groupe(k)
            pts = [(math.cos(a) * 0.45, 0, math.sin(a) * 0.45) for a in (i / 8 * 4.4 - 0.5 for i in range(9))]
            tube(b, pts, lambda u: 0.19 - 0.13 * u, 7, 0.85)
            for i in (3, 6):
                a = i / 8 * 4.4 - 0.5
                anneau(c, pts[i], 0.19 - 0.13 * i / 8, 0.025, (-math.sin(a), 0, math.cos(a)), 8, 4)
            for s in (-1, 0, 1):
                feuille(c, pts[-1], (0.7, s * 0.5, -0.6 + abs(s) * 0.2), 0.25, 0.12, 0.03)
            bille(c, (pts[0][0] - 0.02, -0.17, pts[0][2] + 0.06), 0.055, 6)
            tube(c, [pts[0], (0.75, -0.1, -0.05), (0.55, -0.1, 0.55)], 0.015, 3)
            bouger(depuis(k, av), (dx, dy, dz + 0.45), (-0.35, 0, rz))


def coquillage(k, genre, b, c, z0):
    if genre == "moule":
        for i, (x, y, rz) in enumerate(((-0.6, -0.15, 0.5), (0.0, -0.35, -0.2), (0.6, -0.1, -0.8), (-0.3, 0.35, 1.3), (0.35, 0.35, 0.2))):
            av = groupe(k)
            for s in (0, 1):
                vs = tour(b, [(0, 0), (0.18, 0.12), (0.26, 0.4), (0.2, 0.62), (0, 0.72)], 9, echelle=(1, 0.42, 1))
                bouger(vs, (0, 0.04 + s * 0.02, 0), (0.6 if s else -0.0, 0, 0))
            vs = boule(c, (0, -0.06, 0.34), (0.15, 0.1, 0.22), 1, 0.1, i)
            bouger(depuis(k, av), (x, y, z0 + 0.12), (-1.0, 0, rz))
    else:
        perle = genre == "perle"
        places = ((0, 0, 0, 1.5),) if perle else ((-0.58, 0.05, 0.3, 1.0), (0.55, -0.12, -0.4, 0.95))
        for i, (x, y, rz, s) in enumerate(places):
            av = groupe(k)
            vs = tour(b, [(0.16, 0), (0.48, 0.08), (0.58, 0.24), (0.48, 0.24), (0.3, 0.14), (0, 0.13)], 11, echelle=(1.1, 0.85, 1))
            bouger(vs)
            vs = tour(b, [(0.14, 0), (0.46, 0.06), (0.56, 0.18), (0.42, 0.2), (0, 0.1)], 11, echelle=(1.1, 0.85, 1))
            bouger(vs, (0, 0.55, 0.42), (1.15, 0, 0))
            if perle:
                boule(c, (0, -0.02, 0.36), 0.25, 2)
                for j in range(9):
                    an = j / 9 * TAU
                    bille(c, (math.cos(an) * 0.56, math.sin(an) * 0.43, 0.25), 0.05, 5)
            else:
                boule(c, (0, 0, 0.18), (0.3, 0.22, 0.1), 1, 0.18, i)
            bouger(depuis(k, av), (x, y, z0), (0, 0, rz), s)


def cephalopode(k, genre, b, c):
    if genre == "calmar":
        av = groupe(k)
        tour(b, [(0.27, -0.1), (0.36, 0.2), (0.32, 0.7), (0.14, 1.1), (0, 1.25)], 11)
        for s in (-1, 1):
            feuille(b, (s * 0.1, 0, 0.75), (s, 0, 0.5), 0.62, 0.5, 0.06)
        boule(b, (0, 0, -0.22), (0.27, 0.25, 0.22), 1)
        for s in (-1, 1):
            bille(c, (s * 0.13, -0.22, -0.2), 0.085, 7)
        for i in range(8):
            x = (i - 3.5) * 0.075
            y = -0.08 if i % 2 else 0.08
            lg = 1.0 if i in (1, 6) else 0.65
            tube(b, [(x, y, -0.3), (x * 2.2, y * 1.5, -0.3 - lg * 0.5), (x * 3.0 + 0.1 * math.sin(i), y, -0.3 - lg)],
                 lambda u: 0.055 * (1 - u * 0.75), 5)
        for i in range(4):
            anneau(c, (0, 0, 0.1 + i * 0.22), 0.355 - 0.04 * i, 0.022, n=12, cotes=4)
        bouger(depuis(k, av), (0, 0, 0.72), (0, 1.05, 0))
    elif genre == "poulpe":
        tour(b, [(0.25, 0.25), (0.43, 0.55), (0.46, 0.85), (0.3, 1.12), (0, 1.2)], 12)
        for s in (-1, 1):
            bille(c, (s * 0.17, -0.41, 0.62), 0.12, 8)
            bille(b, (s * 0.17, -0.5, 0.62), 0.05, 6)
        for i in range(8):
            an = i / 8 * TAU + 0.2
            d = V((math.cos(an), math.sin(an), 0))
            p = V((-d.y, d.x, 0))
            pts = [d * 0.2 + V((0, 0, 0.42)), d * 0.6 + V((0, 0, 0.14)), d * 0.98 + V((0, 0, 0.09)), d * 1.15 + p * 0.22 + V((0, 0, 0.17)),
                   d * 0.98 + p * 0.3 + V((0, 0, 0.33))]
            tube(b, pts, lambda u: 0.15 * (1 - u * 0.82), 6)
            bille(c, d * 0.72 + V((0, 0, 0.24)), 0.055, 4)
    else:  # méduse
        tour(b, [(0.7, 0.75), (0.74, 0.9), (0.6, 1.2), (0.32, 1.38), (0, 1.43)], 14)
        tour(c, [(0, 0.7), (0.66, 0.72), (0.66, 0.78), (0, 0.84)], 14)
        for i in range(12):
            an = i / 12 * TAU
            bille(c, (math.cos(an) * 0.72, math.sin(an) * 0.72, 0.8), 0.09, 5)
        for i in range(7):
            an = i / 7 * TAU
            x, y = math.cos(an) * 0.34, math.sin(an) * 0.34
            tube(c if i % 2 else b, [(x, y, 0.78), (x * 1.35, y * 1.35, 0.5), (x * 0.9, y * 0.9, 0.24), (x * 1.3, y * 1.3, 0.0)],
                 lambda u: 0.07 * (1 - u * 0.7), 5)
        for i in range(4):
            an = i / 4 * TAU
            feuille(c, (math.cos(an) * 0.3, math.sin(an) * 0.3, 1.34), (math.cos(an), math.sin(an), -0.6), 0.34, 0.16, 0.04,
                    face=(0, 0, 1))


@forme("grillade")
def grillade(k):
    t = k.s["palier"]  # 0 à 7
    nom = k.s["mer"]
    genre, peau, accent = MER[nom]
    niveau = (0, 0, 1, 1, 2, 3, 4, 4)[t]
    m = k.part("A", *MATIERE_PLAT[niveau])
    lueur = "lueur" if genre == "meduse" else "brillant"
    b = k.part("B", peau, lueur)
    c = k.part("C", accent, "satin")
    z = plat(k, m, niveau, 1.3, 0.88, "A")
    if t % 2:  # second cran du même service : perles de bord
        for i in range(8):
            an = (i + 0.25) / 8 * TAU
            bille(m, (math.cos(an) * 1.22, math.sin(an) * 0.83, z + 0.02), 0.085, 6)
    av = groupe(k)
    if genre == "fusele":
        poisson(k, nom, b, c, 1.12)
        L, H, E = GALBE[nom]
        bouger(depuis(k, av), (0, -0.02, z + H * 0.6 + 0.06), (-0.62, 0, 0))
    elif genre == "plat":
        vs = tour(b, [(0, -0.11), (0.75, -0.08), (0.8, 0), (0.6, 0.11), (0, 0.15)], 16, echelle=(1.3, 0.72, 1))
        for i in range(22):
            an = -2.75 + i * 0.26
            feuille(c, (math.cos(an) * 1.0, math.sin(an) * 0.55, 0), (math.cos(an), math.sin(an), 0), 0.19, 0.16, 0.02, face=(0, 0, 1))
        for s in (-1, 1):
            feuille(c, (-1.0, 0, 0), (-1, s * 0.5, 0), 0.4, 0.22, 0.03, face=(0, 0, 1))
        for y in (0.1, 0.32):
            bille(c, (0.72, y, 0.12), 0.085, 7)
        for x in (-0.5, -0.1, 0.3):
            tube(c, [(x - 0.15, -0.4, 0.1), (x, 0, 0.165), (x + 0.15, 0.38, 0.1)], 0.035, 4)
        bouger(depuis(k, av), (0.05, 0, z + 0.16))
    elif genre == "raie":
        vs = tour(b, [(0, -0.1), (0.75, -0.06), (0.8, 0), (0.45, 0.11), (0, 0.17)], 16, echelle=(1, 1.3, 1))
        for v in vs:
            r = math.hypot(v.co.x, v.co.y)
            a = math.atan2(v.co.y, v.co.x)
            f = 0.72 + 0.5 * abs(math.sin(a)) ** 2 + 0.28 * max(0, math.cos(a)) ** 8
            v.co.x *= f
            v.co.y *= f
        tube(b, [(-0.55, 0, 0.02), (-1.2, 0.05, 0.08), (-1.7, -0.3, 0.25)], lambda u: 0.11 * (1 - u * 0.85), 6)
        for s in (-1, 1):
            bille(c, (0.42, s * 0.17, 0.14), 0.085, 7)
        for i in range(10):
            bille(c, (-0.45 + (i % 5) * 0.2, (-1 if i < 5 else 1) * (0.34 + 0.12 * (i % 3)), 0.1), (0.07, 0.07, 0.035), 6)
        bouger(depuis(k, av), (0.15, 0, z + 0.2), (0, 0, -0.35))
    elif genre == "long":
        pts = [(1.0, -0.35, 0.14), (0.3, -0.52, 0.12), (-0.55, -0.4, 0.14), (-0.9, 0.05, 0.14), (-0.45, 0.45, 0.14),
               (0.35, 0.45, 0.22), (0.55, 0.1, 0.32), (0.15, -0.05, 0.36), (-0.3, 0.05, 0.3)]
        tube(b, list(reversed(pts)), lambda u: 0.04 + 0.15 * min(1, u * 1.6), 9)
        boule(b, (1.08, -0.3, 0.19), (0.27, 0.19, 0.17), 1)
        for s in (-1, 1):
            bille(c, (1.18, -0.3 + s * 0.14, 0.27), 0.065, 6)
        for i in range(8):
            p = V(pts[i])
            if nom == "amproie":
                bille(c, p + V((0, -0.12, 0.12)), 0.065, 6)
            else:
                feuille(c, p + V((0, 0, 0.12)), (0.2, 0.1, 1), 0.26, 0.2, 0.03)
        if nom == "amproie":
            anneau(c, (1.34, -0.26, 0.19), 0.14, 0.05, (1, 0.25, 0), 12, 5)
        bouger(depuis(k, av), (0, 0, z), ech=1.02)
    elif genre in ("crabe", "homard", "crevette"):
        crustace(k, genre, b, c)
        bouger(depuis(k, av), (0 if genre != "homard" else -0.2, 0.05, z), (0, 0, -0.25 if genre == "homard" else 0),
               0.92 if genre == "homard" else (1.12 if genre == "crabe" else 1.15))
    elif genre in ("moule", "huitre", "perle"):
        coquillage(k, genre, b, c, z)
    elif genre in ("calmar", "poulpe", "meduse"):
        cephalopode(k, genre, b, c)
        bouger(depuis(k, av), (0, 0, z + (0.02 if genre != "meduse" else 0.05)))
    else:  # algue : trois bouquets noués
        for i, (x, y) in enumerate(((-0.55, 0.0), (0.1, 0.2), (0.6, -0.1))):
            for j in range(5):
                s = (j - 2) * 0.22
                pts = [(x, y, 0.08), (x + s, y - 0.05 * j, 0.45), (x + s * 1.3 + 0.12 * math.sin(j + i), y, 0.75),
                       (x + s * 1.9, y - 0.1, 0.9 + 0.1 * (j % 2))]
                tube(b if j % 2 else c, pts, lambda u: 0.04 + 0.09 * math.sin(u * math.pi), 5, 0.3)
            anneau(c, (x, y, 0.2), 0.12, 0.045, n=10, cotes=4)
        bouger(depuis(k, av), (0, 0, z))
    # brin d'aromate au bord du plat
    for i in range(3):
        feuille(c, (-1.02 + i * 0.1, -0.45 - i * 0.04, z + 0.05), (0.4 + i * 0.3, -0.5 + i * 0.3, 0.3), 0.3, 0.13, face=(0, 0, 1))


# ================================================================ les seize plats du Val d'Aube
MELISSE, PLEUROTE, POMME, CAROTTE = (112, 170, 76), (186, 170, 160), (204, 52, 44), (240, 124, 34)
GARNITURE = {"herbe": MELISSE, "champignon": (170, 128, 96), "fruit": POMME, "racine": CAROTTE}


def assiette(k, m, orne):
    """Assiette à huit pans du village, liseré assorti à la garniture."""
    tour(m, [(0.74, 0), (0.8, 0.05), (1.18, 0.16), (1.22, 0.23), (1.1, 0.22), (0.9, 0.14), (0, 0.14)], 8)
    anneau(orne, (0, 0, 0.215), 1.0, 0.028, n=8, cotes=4)
    return 0.14


def garnir(k, g, z, c, places):
    for i, (x, y) in enumerate(places):
        if g == "herbe":
            for j in range(3):
                feuille(c, (x, y, z + 0.03), (math.cos(j * 2.1 + i), math.sin(j * 2.1 + i), 0.45), 0.34, 0.19, face=(0, 0, 1))
        elif g == "champignon":
            tour(c, [(0.07, 0), (0.08, 0.1), (0.23, 0.14), (0.16, 0.24), (0, 0.27)], 8, (x, y, z))
        elif g == "fruit":
            tour(c, [(0, 0.03), (0.11, 0), (0.18, 0.12), (0.15, 0.27), (0.04, 0.3), (0, 0.27)], 9, (x, y, z))
            feuille(c, (x, y, z + 0.27), (0.5, -0.2, 1), 0.18, 0.1)
        else:
            tube(c, [(x - 0.28, y + 0.05, z + 0.11), (x + 0.24, y - 0.05, z + 0.09)], lambda u: 0.11 * (1 - u * 0.75), 7)
            for j in (-1, 1):
                feuille(c, (x - 0.27, y + 0.05, z + 0.11), (-1, j * 0.4, 0.5), 0.25, 0.09, face=(0, 0, 1))


@forme("plat_village")
def plat_village(k):
    base_, g = k.s["base"], k.s["garniture"]
    coul = GARNITURE[g]
    ceram = (CERAMIQUE, "satin")
    if base_ == "viande" and g == "champignon":  # ragoût en cocotte
        m = k.part("A", (150, 84, 60), "satin")
        v = k.part("B", (128, 62, 32), "brillant")
        c = k.part("C", (214, 182, 146), "satin")
        tour(m, [(0.6, 0), (0.98, 0.2), (1.02, 0.66), (1.1, 0.72), (1.1, 0.8), (0.92, 0.8), (0.9, 0.6), (0, 0.58)], 8)
        for s in (-1, 1):
            tube(m, [(s * 1.0, -0.25, 0.62), (s * 1.35, -0.14, 0.66), (s * 1.35, 0.14, 0.66), (s * 1.0, 0.25, 0.62)], 0.085, 6)
        tour(v, [(0.92, 0.56), (0.9, 0.68), (0, 0.72)], 16)
        for i, (x, y) in enumerate(((-0.45, -0.2), (0.15, -0.45), (0.5, 0.1), (-0.15, 0.4), (0.0, -0.02))):
            if i % 2:
                boule(v, (x, y, 0.75), (0.24, 0.21, 0.17), 1, 0.2, i)
            else:
                pose(k, lambda: champignon(k, "pleurote", "C", "C"), (x, y, 0.62), 0.8, i * 1.3)
        anneau(c, (0, 0, 0.3), 1.015, 0.035, n=8, cotes=4)
        return
    if base_ == "legumes":
        m = k.part("A", *ceram)
        bouillon = {"herbe": (178, 200, 110), "champignon": (164, 152, 138), "fruit": (214, 140, 70), "racine": (238, 126, 36)}[g]
        v = k.part("B", bouillon, "satin")
        c = k.part("C", coul if g != "racine" else (96, 140, 66), "satin")
        if g == "fruit":  # potée : marmite ventrue
            tour(m, [(0.5, 0), (0.9, 0.22), (1.0, 0.55), (0.82, 0.86), (0.9, 0.96), (0.78, 0.98), (0.74, 0.82), (0, 0.8)], 8)
            z, r = 0.86, 0.75
            anneau(c, (0, 0, 0.55), 1.01, 0.04, n=8, cotes=4)
        else:
            tour(m, [(0.5, 0), (0.58, 0.08), (0.96, 0.42), (1.02, 0.68), (0.9, 0.7), (0.84, 0.55), (0, 0.53)], 8)
            z, r = 0.58, 0.84
            anneau(c, (0, 0, 0.42), 0.975, 0.035, n=8, cotes=4)
        tour(v, [(r, z - 0.05), (r * 0.97, z), (0, z + 0.015)], 16)
        if g == "herbe":
            garnir(k, g, z - 0.01, c, ((-0.3, -0.15), (0.3, 0.2)))
            for x, y in ((0.15, -0.4), (-0.25, 0.3), (0.45, -0.15)):
                anneau(c, (x, y, z + 0.04), 0.12, 0.04, n=9, cotes=4)
            boule(m, (-0.05, -0.05, z + 0.06), (0.2, 0.2, 0.13), 1)
        elif g == "champignon":
            for x, y, s in ((-0.35, -0.2, 1.0), (0.3, -0.3, 0.85), (0.1, 0.3, 1.15), (0.5, 0.15, 0.6)):
                tour(c, [(0.09, -0.05), (0.24, 0.05), (0.17, 0.17), (0, 0.2)], 9, (x, y, z), (s, s, s))
                tour(m, [(0.06, -0.1), (0.07, 0.01), (0, 0.02)], 7, (x + 0.14, y - 0.14, z + 0.05))
        elif g == "fruit":
            garnir(k, g, z - 0.14, c, ((-0.3, -0.1),))
            for x, y in ((0.3, -0.25), (0.25, 0.3), (-0.2, 0.35)):
                boite(m, (x, y, z + 0.03), (0.22, 0.22, 0.14), (0.2, 0.1, x * 5), 0.04)
            tube(m, [(0.4, 0.2, z), (1.05, 0.0, z + 0.55)], 0.06, 6)
        else:
            for x, y in ((-0.35, -0.2), (0.25, -0.35), (0.3, 0.25), (-0.15, 0.3)):
                anneau(v, (x, y, z + 0.04), 0.13, 0.05, n=9, cotes=4)
            av = groupe(k)
            tube(v, [(-0.6, 0, 0), (0.6, 0, 0)], lambda u: 0.17 * (1 - u * 0.82), 8)
            for j in (-0.5, 0.0, 0.5):
                feuille(c, (-0.58, 0, 0), (-1, j, 0.25), 0.4, 0.13, face=(0, 0, 1))
            bouger(depuis(k, av), (0.3, -0.92, 0.17), (0, 0, 0.2))
        return
    if base_ == "farine":
        m = k.part("A", *ceram)
        pate = {"herbe": (210, 160, 82), "champignon": (176, 126, 74), "fruit": (222, 164, 84), "racine": (232, 148, 50)}[g]
        v = k.part("B", pate, "satin")
        c = k.part("C", coul, "satin")
        z = assiette(k, m, c)
        if g in ("herbe", "champignon"):  # galette, et une part relevée contre elle
            vs = tour(v, [(0.82, 0), (0.93, 0.07), (0.88, 0.16), (0.5, 0.2), (0, 0.19)], 18, (0, 0, z))
            for p in vs:
                p.co.x *= 1 + 0.04 * math.sin(p.co.y * 9)
            for i in range(9):
                an = i * 2.4
                r = 0.12 + i * 0.07
                bille(v, (math.cos(an) * r, math.sin(an) * r, z + 0.18), (0.11, 0.1, 0.045), 6)
            garnir(k, g, z + 0.18, c, ((-0.3, -0.2), (0.35, -0.1), (0.0, 0.35)) + (((0.05, -0.45),) if g == "herbe" else ()))
        elif g == "fruit":  # tarte de la rive : pommes en rosace
            tour(v, [(0.8, 0), (0.93, 0.28), (0.82, 0.31), (0.77, 0.18), (0, 0.18)], 18, (0, 0, z))
            for i in range(16):
                an = i / 16 * TAU
                bille(v, (math.cos(an) * 0.88, math.sin(an) * 0.88, z + 0.3), 0.09, 5)
            for n, r, h in ((10, 0.55, 0.23), (6, 0.28, 0.29)):
                for i in range(n):
                    an = i / n * TAU + r * 3
                    d = V((math.cos(an), math.sin(an), 0))
                    feuille(c, d * (r - 0.18) + V((0, 0, z + h - 0.06)), d + V((0, 0, 0.35)), 0.36, 0.2, 0.05, face=(0, 0, 1))
            bille(c, (0, 0, z + 0.33), 0.12, 7)
        else:  # pain doré aux carottes, une tranche coupée
            av = groupe(k)
            vs = boule(v, (0, 0, 0), (0.72, 0.45, 0.42), 2, 0.03, 4)
            for p in vs:
                p.co.x = min(p.co.x, 0.45)
                p.co.z = max(p.co.z, -0.18)
            for x in (-0.35, -0.08, 0.2):
                tube(c, [(x - 0.08, -0.3, 0.29), (x, 0, 0.43), (x + 0.08, 0.3, 0.29)], 0.04, 5)
            bouger(depuis(k, av), (-0.18, 0.12, z + 0.18))
            vs = tour(v, [(0.33, 0), (0.34, 0.14), (0, 0.14)], 14, echelle=(1, 1.1, 1))
            bouger(vs, (0.62, -0.05, z + 0.32), (0, 1.05, 0))
            garnir(k, g, z, c, ((0.05, -0.68),))
        return
    # viande (rôti de lapin) et poisson (truite)
    m = k.part("A", *ceram)
    if base_ == "viande":
        v = k.part("B", (196, 118, 66), "brillant")
        c = k.part("C", coul, "satin")
        z = assiette(k, m, c)
        for x, y, rz, s in ((-0.2, 0.05, 0.35, 1.0), (0.3, 0.28, -0.3, 0.85)):
            av = groupe(k)
            tour(v, [(0, -0.45), (0.25, -0.36), (0.32, -0.1), (0.22, 0.18), (0.1, 0.38), (0, 0.4)], 11)
            tube(m, [(0, 0, 0.3), (0, 0, 0.66)], 0.06, 6)
            for d in (-1, 1):
                bille(m, (d * 0.05, 0, 0.69), 0.075, 6)
            bouger(depuis(k, av), (x, y, z + 0.27), (0, 1.33, rz), s)
        garnir(k, g, z, c, ((-0.5, -0.6), (0.3, -0.58), (0.72, -0.22)) if g != "racine" else ((-0.35, -0.65), (0.45, -0.45)))
    else:
        v = k.part("B", (188, 160, 108), "brillant")
        c = k.part("C", coul, "satin")
        z = assiette(k, m, c)
        av = groupe(k)
        poisson(k, "ruite", v, v, 0.9)
        bouger(depuis(k, av), (0, 0.18, z + 0.24), (-0.8, 0, 0.12))
        garnir(k, g, z, c, ((-0.55, -0.55), (0.1, -0.65), (0.66, -0.42)) if g != "racine" else ((-0.4, -0.66), (0.45, -0.55)))
