"""76 · CERNUNN, seigneur à ramure (légendaire). Fiche : assets_src/monstres/bestiaire/seigneur_a_ramure/fiche.md.

Chasseur divin : crâne de cervidé, torse d'homme en écorce, pattes de bouc, ramure immense à lanternes d'âmes, cape de 24 feuilles, lance.
Repère de modélisation : avant -Y, haut +Z, gauche du monstre +X. La lance est dans la main droite (-X)."""
import math

from mathutils import Matrix, Vector as V

from anatomie_b import meche
from marches_c_argile import Argile
from sculpture_b import courbe, hasard

ID = "seigneur_a_ramure"
MORPHOTYPE = "BipedeBestial"
HAUTEUR = 10.0
TRIANGLES = 7400
RANG = "legendaire"

ARTICULATIONS_EN_PLUS = {
    "Lance": "MainD",
    "Cape1": "Poitrine", "Cape2": "Cape1",
    "Lanterne1G": "Tete", "Lanterne2G": "Tete", "Lanterne1D": "Tete", "Lanterne2D": "Tete",
    "LoupG": "Poitrine", "LoupD": "Poitrine",
}
CACHEES = ("LoupG", "LoupD")                                                           # la meute spectrale dort dans sa poitrine, elle ne sort qu'à l'appel
MOUS = ("Lance", "Lanterne")                                                           # la lance, les lanternes (et la cape) ne comptent pas comme appui du corps

MATIERES = {
    "ecorce": {"hex": "#7B5A3C", "matiere": "ecorce", "force": 0.55, "echelle": 1.5},
    "ecorce_sombre": {"hex": "#533B28", "matiere": "ecorce", "force": 0.55, "echelle": 1.5},
    "ecorce_claire": {"hex": "#A1815C", "matiere": "ecorce", "force": 0.55, "echelle": 1.5},
    "fente": {"hex": "#2E2118", "matiere": "ecorce"},
    "crane": {"hex": "#E8DCC0", "matiere": "os"},
    "crane_ombre": {"hex": "#BBA582", "matiere": "os"},
    "orbite": {"hex": "#2E2118", "matiere": "os"},
    "bois_cerf": {"hex": "#DCCBA8", "matiere": "os"},
    "bois_base": {"hex": "#8E6C4B", "matiere": "ecorce"},
    "torque": {"hex": "#D3B06C", "matiere": "metal"},
    "poil": {"hex": "#412E21", "matiere": "poil"},
    "poil_sombre": {"hex": "#2E2118", "matiere": "poil"},
    "poil_clair": {"hex": "#604530", "matiere": "poil"},
    "sabot": {"hex": "#2E2118", "matiere": "corne"},
    "cercle": {"hex": "#9A7A54", "matiere": "metal"},
    "corde": {"hex": "#8F7050", "matiere": "tissu"},
    "feuille": {"hex": "#2F6B45", "matiere": "feuille"},
    "feuille_claire": {"hex": "#8FD16A", "matiere": "feuille"},
    "feuille_moyenne": {"hex": "#4F8E52", "matiere": "feuille"},
    "feuille_morte": {"hex": "#6B5F3C", "matiere": "feuille"},
    "hampe": {"hex": "#3B2B1F", "matiere": "bois"},
    "hampe_claire": {"hex": "#6A4D34", "matiere": "bois"},
    "jade": {"hex": "#8FD16A", "matiere": "cristal"},
    "jade_sombre": {"hex": "#5BA35A", "matiere": "cristal"},
    "veine": {"hex": "#5CFFD0", "matiere": "cristal", "force": 0.3, "degrade": 0.0},
    "ame": {"hex": "#5CFFD0", "matiere": "lueur"},
}
MATIERES["sabot"]["matiere"] = "os"

Z = V((0, 0, 1))


def ecorce(f):
    """Quatre tons : fente au fond des plis, dessous sombre, corps, arêtes claires vers le ciel."""
    if f.creux < 0.42:
        return "fente"
    if f.creux < 0.66 or f.n.z < -0.55:
        return "ecorce_sombre"
    if f.creux > 0.84 and f.n.z > 0.2 and f.n.y < 0.75:
        return "ecorce_claire"
    return "ecorce"


# ------------------------------------------------------------------ tronc
def bassin(m):
    m.pivot("Bassin", (0, 0.08, 3.35))
    with m.art("Bassin"):
        a = Argile()
        a.oeuf((0, 0.1, 3.4), (0.55, 0.8, 0.55))
        a.oeuf((0.42, 0.25, 3.15), (0.5, 0.46, 0.5), k=0.2)
        a.oeuf((0, -0.1, 3.05), (0.42, 0.42, 0.42), k=0.2)
        a.verser(m, 90, lambda f: "poil_sombre" if f.creux < 0.6 or f.n.z < -0.4 else "poil")
        # toison de la taille : deux rangs de mèches qui se couchent vers le bas
        for rang, (z, rx, ry, nb, L) in enumerate(((3.45, 0.74, 0.52, 10, 0.72), (3.84, 0.63, 0.45, 10, 0.62))):
            for k in range(nb):
                t = (k + 0.5 * (rang % 2)) / nb * math.tau
                o = V((math.cos(t), math.sin(t), 0))
                b = V((o.x * rx, 0.08 + o.y * ry, z))
                devant = max(0.0, -o.y)
                meche(m, ("poil_clair" if k % 2 else "poil") if rang else ("poil" if k % 2 else "poil_sombre"), b, o * 0.36 - Z, L * (1 + 0.75 * devant ** 3 * (1 - rang)), 0.25, 0.1,
                      leve=0.06, cote=(-o.y, o.x, 0), n=4)


def torse(m):
    m.pivot("Poitrine", (0, 0.08, 3.95))
    with m.art("Poitrine"):
        a = Argile()
        a.oeuf((0, 0.08, 5.15), (1.02, 0.98, 0.62))                                   # cage
        a.oeuf((0, 0.05, 4.15), (0.75, 0.64, 0.45), k=0.25)                           # taille
        a.fuseau((0, 0.12, 5.95), (1.12, 0.1, 5.86), 0.4, 0.36, k=0.2)                # ceinture des épaules
        a.fuseau((0.1, 0.22, 6.42), (0.95, 0.14, 6.08), 0.26, 0.2, k=0.18)            # trapèzes
        a.muscle((0.1, -0.52, 5.42), (1.12, -0.28, 5.78), 0.34, 0.24, (0.25, -1, 0.1), k=0.07)      # pectoral, brin du haut
        a.muscle((0.1, -0.56, 5.18), (1.05, -0.3, 5.45), 0.24, 0.24, (0.25, -1, -0.15), k=0.05)     # pectoral, brin du bas
        for z, x, l in ((4.82, 0.25, 0.2), (4.46, 0.24, 0.19), (4.08, 0.22, 0.2)):                 # abdominaux en chevrons
            a.muscle((0.04, -0.5, z - 0.07), (0.45, -0.42, z + 0.1), l * 0.9, 0.15, (0.1, -1, 0), k=0.045)
        for k, (z, y) in enumerate(((5.0, -0.18), (4.72, -0.14), (4.44, -0.1))):                   # dentelés
            a.muscle((0.95 - k * 0.07, y + 0.12, z + 0.2), (0.55, y - 0.27, z - 0.1), 0.13, 0.12, (0.7, -1, 0), k=0.05)
        a.muscle((0.72, -0.2, 4.4), (0.4, -0.32, 3.72), 0.2, 0.17, (0.5, -1, 0), k=0.07)            # oblique
        a.muscle((1.02, 0.35, 5.65), (0.42, 0.42, 4.2), 0.4, 0.24, (0.4, 1, 0), k=0.1)              # grand dorsal
        a.muscle((0.25, 0.62, 5.95), (0.9, 0.5, 5.4), 0.3, 0.2, (0.2, 1, 0.1), k=0.07)              # omoplate
        a.fuseau((0.17, 0.52, 5.3), (0.16, 0.42, 3.9), 0.17, 0.17, k=0.07)                          # colonne
        a.corde([(0.12, -0.5, 6.02), (0.55, -0.42, 6.13), (1.05, -0.12, 6.2)], 0.085, k=0.05)       # clavicule
        a.sillon([(0, -0.95, 5.75), (0, -0.88, 5.1), (0, -0.7, 4.2), (0, -0.62, 3.7)], [0.1, 0.13, 0.11, 0.08])
        a.sillon([(0, 0.85, 6.1), (0, 0.72, 5.0), (0, 0.6, 3.9)], 0.11)
        # veines du bois : entailles qui suivent les brins
        a.sillon([(0.25, -0.86, 5.5), (0.7, -0.74, 5.62), (1.1, -0.5, 5.72)], 0.05, k=0.03)
        a.sillon([(0.62, 0.86, 5.75), (0.75, 0.75, 5.0), (0.5, 0.68, 4.3)], 0.07, k=0.04)
        a.verser(m, 690, ecorce, fil=[(0, 0, 6.6), (0, 0, 5), (0, 0, 3.4)])
        torque(m, a, 6.46, 0.5, 0.56, 0.1, 0.46, 0.15, 17)
        torque(m, a, 6.4, 0.86, 0.72, 0.1, 0.95, 0.17, 14)
    return a


def torque(m, corps, z, rx, ry, r, chute, bout, ecart):
    """Collier celte ouvert devant, posé sur la peau : jonc torsadé, deux boutons ronds face à face."""
    pts = []
    nb = 13
    for k in range(nb):
        t = math.radians(-90 + ecart) + math.radians(360 - 2 * ecart) * k / (nb - 1)
        av = max(0.0, -math.sin(t))
        w = r * (1.15 if k % 2 else 0.88)
        q = V((math.cos(t) * rx, math.sin(t) * ry - av ** 2 * 0.2 + 0.03, z - chute * (0.5 - 0.5 * math.sin(t)) ** 1.4))
        pts.append((corps.au_dessus(q, r * 0.95), w, w))
    m.loft(pts, "torque", n=4, debut="plat", fin="plat", cote=(0, 0, 1), haut=(0, 1, 0))
    for q, w in ((pts[0][0], pts[1][0]), (pts[-1][0], pts[-2][0])):
        d = (q - w).normalized()
        m.loft([(q - d * bout * 0.7, bout * 0.55, bout * 0.55), (q - d * bout * 0.15, bout, bout), (q + d * bout * 0.35, bout * 0.95, bout * 0.95), (q + d * bout * 0.8, bout * 0.5, bout * 0.5)], "torque", n=6, debut="rien", fin="plat")


# ------------------------------------------------------------------ tête
OEIL, REGARD = V((0.36, -0.52, 7.22)), V((0.62, -0.78, 0.12))


def crane(m):
    m.pivot("Cou", (0, 0.15, 6.2))
    m.pivot("Tete", (0, 0.12, 6.85))
    with m.art("Poitrine"):                                                            # le cou est pris dans la poitrine, le crâne pivote dessus
        a = Argile()
        a.fuseau((0, 0.2, 6.05), (0, 0.1, 6.95), 0.34, 0.3)
        a.corde([(0.3, -0.12, 6.0), (0.2, -0.22, 6.5), (0.24, -0.1, 6.95)], [0.13, 0.1, 0.12], k=0.04)
        a.corde([(0.42, 0.25, 6.0), (0.3, 0.2, 6.5), (0.32, 0.15, 6.95)], [0.15, 0.11, 0.12], k=0.04)
        a.corde([(0, -0.18, 5.95), (0, -0.25, 6.45), (0, -0.15, 6.9)], [0.12, 0.09, 0.1], k=0.04)
        a.verser(m, 110, ecorce, fil=[(0, 0.2, 6), (0, 0.1, 7)])
    with m.art("Tete"):
        a = Argile()
        n = REGARD.normalized()
        a.oeuf((0, 0.12, 7.32), (0.62, 0.46, 0.44), axe=(0, -1, -0.1), normale=Z)                    # boîte crânienne
        a.oeuf((0, -0.22, 7.45), (0.42, 0.3, 0.25), axe=(1, 0, 0), normale=(0, -0.5, 1), k=0.12)      # front
        a.fuseau((0, -0.3, 7.15), (0, -1.12, 6.52), 0.33, 0.2, k=0.12)                                # museau
        a.muscle((0.22, -0.55, 6.9), (0.13, -1.15, 6.5), 0.2, 0.13, (1, -0.2, 0.2), k=0.06)           # maxillaire
        a.fuseau((0.1, -1.1, 6.5), (0.07, -1.42, 6.28), 0.1, 0.07, k=0.05)                            # prémaxillaire
        a.corde([(0.07, -0.42, 7.42), (0.08, -0.85, 7.05), (0.06, -1.15, 6.82)], [0.12, 0.1, 0.06], k=0.05)   # os du nez
        a.corde([(0.3, -0.85, 6.72), (0.5, -0.5, 6.86), (0.6, -0.12, 7.02), (0.5, 0.2, 7.12)], [0.08, 0.1, 0.09, 0.08], k=0.04)   # pommette
        a.fuseau((0.3, 0.02, 7.55), (0.42, 0.08, 7.85), 0.17, 0.15, k=0.08)                           # pivot de la ramure
        ext = Z.cross(n).normalized()
        hau = n.cross(ext)
        if hau.z < 0:
            hau = -hau
        o = OEIL + n * 0.06
        tour = [o + (ext * math.cos(t) * 0.27 + hau * math.sin(t) * 0.24) for t in [k / 10 * math.tau for k in range(11)]]
        a.corde(tour, 0.075, k=0.05)
        a.corde([o + hau * 0.2 - ext * 0.3 + n * 0.08, o + hau * 0.28 + n * 0.06, o + hau * 0.33 + ext * 0.3], [0.07, 0.1, 0.06], k=0.05)   # arcade sévère
        a.creuse(o + n * 0.02, (0.24, 0.2, 0.17), axe=n, normale=hau, k=0.03)
        a.creuse((0, -1.24, 6.63), (0.27, 0.07, 0.12), axe=(0, -1, -0.85), normale=(0, -0.6, 1), k=0.03)                      # fosse nasale
        a.creuse((0.52, 0.12, 7.32), (0.2, 0.12, 0.09), axe=(0, 1, 0), normale=(1, 0, 0), k=0.05)       # tempe
        a.sillon([(0, -0.1, 7.75), (0, -0.5, 7.48)], 0.03, k=0.02)

        def os(f):
            d = (f.p - o) if f.p.x > 0 else V((-f.p.x, f.p.y, f.p.z)) - o
            if (d.length < 0.25 and f.creux < 0.7) or (abs(f.p.x) < 0.1 and f.p.y < -1.0 and f.creux < 0.72 and f.p.z > 6.35):
                return "orbite"
            if f.creux < 0.62 or f.n.z < -0.5 or f.p.y > 0.42:
                return "crane_ombre"
            return "crane"
        a.verser(m, 530, os, pas=0.035, poids=lambda P: ((P[:, 1] < -0.1) & (P[:, 2] > 6.8)) * 0.75)
        with m.miroir():
            # regard : flamme d'âme au fond de l'orbite, coin externe relevé
            c = o - n * 0.05
            e2 = (ext * 0.92 + hau * 0.3).normalized()
            h2 = (hau * 0.92 - ext * 0.3).normalized()
            m.dome("ame", [c - e2 * 0.18 - h2 * 0.05, c - e2 * 0.05 + h2 * 0.06, c + e2 * 0.08 + h2 * 0.12, c + e2 * 0.2 + h2 * 0.13, c + e2 * 0.11 - h2 * 0.06, c - e2 * 0.05 - h2 * 0.11],
                   n, releve=0.08, fond=0.08)
            # molaires du haut
            for k in range(4):
                p = V((0.235 - k * 0.012, -0.62 - k * 0.13, 6.7 - k * 0.088))
                m.loft([(p + V((0, 0.03, 0.05)), 0.055, 0.045), (p + V((0.01, -0.045, -0.09)), 0.04, 0.035)], "crane", n=4, phase=0.5, debut="rien", fin="plat", cote=(0, 1, -0.7))
    # mâchoire
    m.pivot("Machoire", (0, -0.02, 6.86))
    with m.art("Machoire"):
        a = Argile()
        a.corde([(0.36, 0.02, 6.98), (0.33, -0.12, 6.6), (0.2, -0.62, 6.38), (0.06, -1.16, 6.08), (0.03, -1.32, 6.05)], [0.08, 0.12, 0.085, 0.065, 0.05], k=0.06)
        a.fuseau((0, -1.05, 6.12), (0, -1.3, 6.04), 0.06, 0.05, k=0.05)
        a.verser(m, 130, lambda f: "crane_ombre" if f.creux < 0.65 or f.n.z < -0.35 or f.p.y > -0.1 else "crane", pas=0.03)
        with m.miroir():
            for k in range(3):
                p = V((0.2 - k * 0.03, -0.62 - k * 0.14, 6.43 - k * 0.075))
                m.loft([(p, 0.045, 0.04), (p + V((0, -0.03, 0.12)), 0.035, 0.03)], "crane", n=4, phase=0.5, debut="rien", fin="plat", cote=(0, 1, -0.5))
            m.loft([(V((0.04, -1.3, 6.06)), 0.03, 0.03), (V((0.045, -1.42, 6.16)), 0.028, 0.02)], "crane", n=4, debut="rien", fin="plat")


PERCHE = [((0.4, 0.06, 7.72), 0.21), ((0.8, 0.34, 8.25), 0.18), ((1.3, 0.45, 8.78), 0.165), ((1.95, 0.32, 9.02), 0.15), ((2.65, 0.04, 9.12), 0.135), ((3.25, -0.25, 9.45), 0.1), ((3.42, -0.42, 10.0), 0.0)]
# cinq andouillers par côté, plus la pointe de la perche : six pointes
ANDOUILLERS = [
    (0.55, [(0.05, -0.55, 0.05), (0.18, -1.05, 0.42)], 0.115),
    (1.45, [(-0.02, 0.1, 0.62), (-0.22, 0.02, 1.38)], 0.12),
    (2.35, [(0.12, -0.5, 0.18), (0.22, -0.82, 0.72)], 0.105),
    (3.05, [(-0.02, 0.08, 0.5), (-0.12, -0.08, 1.02)], 0.11),
    (4.05, [(0.45, -0.1, -0.05), (0.92, -0.32, 0.22)], 0.09),
]


def sur_perche(t):
    i = min(int(t), len(PERCHE) - 2)
    return V(PERCHE[i][0]).lerp(V(PERCHE[i + 1][0]), t - i), PERCHE[i][1] + (PERCHE[i + 1][1] - PERCHE[i][1]) * (t - i)


def ramure(m):
    with m.art("Tete"), m.miroir():
        teinte = lambda f: "bois_base" if f.t < 0.17 or (f.t < 0.36 and f.h < 0.2) else "crane_ombre" if f.h < -0.45 else "bois_cerf" if f.t < 0.8 else "crane"
        sec = courbe([(p, r, r) for p, r in PERCHE], 2)
        m.loft(sec, teinte, n=6, debut="rien", fin="pointe", bruit=0.09)
        for k in range(5):                                                            # meule : couronne de perles d'os au pied du bois
            t = k / 5 * math.tau
            c = V((0.42, 0.075, 7.82)) + V((math.cos(t) * 0.18, math.sin(t) * 0.18, -math.cos(t) * 0.07))
            m.loft([(c - Z * 0.05, 0.09, 0.09), (c + Z * 0.08, 0.07, 0.07)], "bois_base", n=4, debut="plat", fin="plat")
        for t, pts, r in ANDOUILLERS:
            b, rp = sur_perche(t)
            d = V(pts[0]).normalized()
            sec = [(b, r * 1.25, r * 1.25), (b + V(pts[0]) * 0.8, r * 0.95, r * 0.95), (b + V(pts[0]).lerp(V(pts[1]), 0.55) + d * 0.03, r * 0.55, r * 0.55), (b + V(pts[1]), 0, 0)]
            m.loft(sec, lambda f: "bois_base" if f.i == 0 else "crane" if f.i >= 2 else "bois_cerf", n=5, debut="rien", fin="pointe", bruit=0.07)


def lanternes(m):
    for nom, x, bas in (("Lanterne1", 1.4, 8.3), ("Lanterne2", 2.6, 8.42)):
        i = 2 if x < 2 else 4
        a, b = V(PERCHE[i][0]), V(PERCHE[i + 1][0])
        p = a.lerp(b, (x - a.x) / (b.x - a.x))
        r = 0.14
        m.pivot2(nom, p - Z * r)
        c = V((p.x, p.y, bas))
        with m.art(nom + "G"), m.miroir():
            haut = c.z + 0.36
            # anneau de corde autour du bois, puis le lien
            m.loft([(p + V((0, math.cos(t) * r * 1.25, math.sin(t) * r * 1.25)), 0.03, 0.03) for t in [k / 5 * math.tau for k in range(6)]], "corde", n=3, debut="rien", fin="rien")
            m.loft([(p - Z * r, 0.028, 0.028), (V((c.x, c.y, haut)), 0.028, 0.028)], "corde", n=4, debut="plat", fin="rien")
            # chapeau en feuille pliée, cage à quatre montants, fond
            m.loft([(V((c.x, c.y, haut + 0.05)), 0.03, 0.03), (V((c.x, c.y, haut - 0.03)), 0.12, 0.12), (V((c.x, c.y, haut - 0.17)), 0.29, 0.29), (V((c.x, c.y, haut - 0.22)), 0.22, 0.22)], lambda f: "feuille_claire" if f.i < 2 else "feuille", n=5, debut="plat", fin="plat")
            for k in range(4):
                t = (k + 0.5) / 4 * math.tau
                d = V((math.cos(t), math.sin(t), 0))
                m.loft([(c + d * 0.2 + Z * 0.16, 0.026, 0.026), (c + d * 0.255 - Z * 0.05, 0.03, 0.03), (c + d * 0.17 - Z * 0.27, 0.026, 0.026)], "hampe_claire", n=3, debut="rien", fin="rien", cote=(-d.y, d.x, 0))
            m.loft([(c - Z * 0.24, 0.2, 0.2), (c - Z * 0.31, 0.15, 0.15), (c - Z * 0.42, 0, 0)], "feuille", n=5, debut="plat", fin="pointe")
            # l'âme : une flamme pointue
            m.loft([(c - Z * 0.25, 0.1, 0.1), (c - Z * 0.1, 0.2, 0.2), (c + Z * 0.04, 0.17, 0.17), (c + V((0.02, 0, 0.17)), 0.05, 0.05)], "ame", n=5, debut="plat", fin="plat", bruit=0.05)


# ------------------------------------------------------------------ cape
def feuille(m, base, direction, normale, L, l, roles, courbure=0.18, tors=0.0, corps=None):
    """Feuille de chêne morte : lame lobée, nervure en relief, bout recourbé. Fermée (deux faces)."""
    b, d = V(base), V(direction).normalized()
    n = V(normale)
    n = (n - d * n.dot(d)).normalized()
    x = d.cross(n)
    x = (x * math.cos(tors) + n * math.sin(tors)).normalized()
    n = x.cross(d).normalized()
    if n.dot(V(normale)) < 0:
        n = -n
    prof = [(0.0, 0.16), (0.15, 0.62), (0.25, 0.52), (0.42, 0.96), (0.53, 0.72), (0.69, 0.86), (0.82, 0.46), (1.0, 0.0)]

    def pt(t, u, h=0.0):
        pli = courbure * L * (t * t) - abs(u) * l * 0.22
        q = b + d * (t * L) + x * (u * l) + n * pli
        if corps:                                                     # posée sur le dos : jamais dedans
            q = corps.au_dessus(q, 0.07)
        return q + n * h
    nerv = [pt(t, 0, 0.035) for t, _ in prof]
    dos = [pt(t, 0, -0.045) for t, _ in prof]
    faces = []
    for s in (1, -1):
        bord = [pt(t, s * w) for t, w in prof]
        for i in range(len(prof) - 1):
            r = roles[0] if i < 3 else roles[1] if i < 6 else roles[2]
            if i in (2, 4) and s > 0:
                r = roles[1]
            for A, q, rr in ((nerv, 1, r), (dos, -1, roles[3])):
                quad = [A[i], A[i + 1], bord[i + 1], bord[i]]
                if i == len(prof) - 2:
                    quad = [A[i], bord[i + 1], bord[i]]
                tris = [[quad[0], quad[1], quad[2]]] + ([[quad[0], quad[2], quad[3]]] if len(quad) == 4 else [])
                for t in tris:
                    v = (t[1] - t[0]).cross(t[2] - t[0])
                    faces.append((m._art, rr, t if v.dot(n) * q > 0 else list(reversed(t))))
    # le bout partage la pointe : dessus et dessous se rejoignent
    m._verser(faces)


def cape(m, corps):
    """24 feuilles en 4 rangs (5, 6, 6, 7) : le premier passe sur les épaules comme un mantelet, le dernier descend aux jarrets."""
    m.pivot("Cape1", (0, 0.6, 6.2))
    m.pivot("Cape2", (0, 0.95, 4.35))
    sombre, moyen = ("feuille", "feuille", "feuille_moyenne", "feuille"), ("feuille", "feuille_moyenne", "feuille_claire", "feuille")
    morte = ("feuille", "feuille_moyenne", "feuille_morte", "feuille_morte")
    #        art      nb  z     dx    y     creux L     l     écart recul
    rangs = (("Cape2", 7, 3.12, 1.38, 1.02, 0.5, 1.9, 0.5, 0.12, 0.2), ("Cape2", 6, 4.2, 1.34, 0.93, 0.52, 1.85, 0.52, 0.12, 0.13),
             ("Cape1", 6, 5.22, 1.36, 0.86, 0.6, 1.75, 0.52, 0.14, 0.08), ("Cape1", 5, 6.42, 1.32, 0.66, 0.62, 1.75, 0.58, 0.3, 0.22))
    for r, (art, nb, z, dx, y, creux, L, l, e, recul) in enumerate(rangs):
        with m.art(art):
            for k in range(nb):
                u = k / (nb - 1) * 2 - 1
                h = hasard(r, k)
                b = V((u * dx, y - creux * u * u + 0.05 * (k % 2), z - (0.1 if r < 3 else 0.14) * u * u - 0.05 * (k % 2)))
                tons = (morte, moyen, sombre)[(k * 2 + r) % 3] if r < 2 else (moyen, sombre)[(k + r) % 2]
                feuille(m, b, (u * e, recul + 0.05 * h, -1), (u * 0.75, 1, 0.12 if r < 3 else 0.35), L * (1 + 0.06 * h), l * (1 + 0.05 * hasard(k, r)), tons, courbure=0.07 + 0.04 * h, tors=0.08 * h, corps=corps)


# ------------------------------------------------------------------ bras et mains
def bras(m, c, s, epaule, coude, poignet, avant):
    """Bras d'écorce. s : côté (+1 gauche). avant : direction où regarde le biceps."""
    e, k, p = V(epaule), V(coude), V(poignet)
    m.pivot("Epaule" + c, e)
    m.pivot("Coude" + c, k)
    m.pivot("Main" + c, p)
    ex = V((s, 0, 0))
    av = V(avant).normalized()
    with m.art("Epaule" + c):
        a = Argile(miroir=False)
        a.fuseau(e + V((-s * 0.12, 0, 0.02)), k, 0.32, 0.22)
        a.muscle(e + V((s * 0.1, -0.02, 0.32)), e.lerp(k, 0.58) + ex * 0.17, 0.42, 0.3, ex, k=0.07)                     # deltoïde
        a.muscle(e.lerp(k, 0.25) + av * 0.14, e.lerp(k, 0.93) + av * 0.1, 0.22, 0.2, av, k=0.05)                        # biceps
        a.muscle(e.lerp(k, 0.2) - av * 0.16, e.lerp(k, 0.9) - av * 0.12, 0.23, 0.19, -av, k=0.05)                         # triceps
        a.fuseau(k - av * 0.1, k - av * 0.14, 0.17, 0.12, k=0.06)
        a.verser(m, 125, ecorce, pas=0.045, fil=[e + Z * 0.4, k])
        # plaques d'écorce couchées sur l'épaule, de haut en bas
        for q, (y, x, z, L, w) in enumerate(((0.02, 0.3, 0.12, 0.72, 0.3), (-0.2, 0.2, 0.26, 0.62, 0.25), (0.24, 0.2, 0.24, 0.62, 0.25))):
            meche(m, "ecorce_claire" if q == 0 else "ecorce_sombre", e + V((s * x, y, z)), (s * 0.5, y * 0.5, -1), L, w, 0.11, leve=0.16, cote=(y * -0.8 * s, 1, 0), n=5)
    with m.art("Coude" + c):
        d = (p - k).normalized()
        a = Argile(miroir=False)
        a.fuseau(k, p, 0.22, 0.165)
        lat = d.cross(av).normalized() if abs(d.dot(av)) < 0.95 else ex
        a.muscle(k - d * 0.06 + lat * 0.08, k.lerp(p, 0.68) + lat * 0.05, 0.17, 0.15, lat, k=0.05)
        a.muscle(k - d * 0.03 - lat * 0.08, k.lerp(p, 0.6) - lat * 0.05, 0.16, 0.14, -lat, k=0.05)
        a.verser(m, 80, ecorce, pas=0.035, fil=[k, p])
        # bracelet de corde : trois tours et un bout qui pend
        u = d.orthogonal().normalized()
        w = d.cross(u)
        tours, seg = 2.5, 6
        pts = []
        for q in range(int(tours * seg) + 1):
            t = q / seg * math.tau
            f = q / (tours * seg)
            pts.append((k.lerp(p, 0.55 + 0.3 * f) + (u * math.cos(t) + w * math.sin(t)) * (0.25 - 0.03 * f), 0.06, 0.06))
        m.loft(pts, lambda f: "corde" if f.i % 2 else "ecorce_claire", n=4, debut="plat", fin="plat", cote=d, haut=u)
        q = pts[-1][0]
        m.loft([(q, 0.04, 0.04), (q - Z * 0.18 + av * 0.03, 0.035, 0.035), (q - Z * 0.34, 0.06, 0.05)], "corde", n=4, debut="rien", fin="plat")


def main_libre(m, s, p, d, dos, k):
    """Main gauche ouverte, doigts écartés à trois phalanges, d'un seul volume."""
    p, d, z = V(p), V(d).normalized(), V(dos).normalized()
    z = (z - d * z.dot(d)).normalized()
    x = d.cross(z) * s                                                                # vers le pouce
    if x.y > 0:
        x = -x
    a = Argile(miroir=False)
    a.fuseau(p - d * k * 0.3, p + d * k * 0.3, k * 0.42, k * 0.45)
    a.oeuf(p + d * k * 0.65, (k * 0.62, k * 0.6, k * 0.27), d, z, k=0.05)
    griffes = []
    for i in range(4):
        t = 1 - i / 1.5
        o = p + d * k * (1.04 - 0.1 * abs(t - 0.3)) + x * t * k * 0.5
        L = k * (1.5, 1.7, 1.55, 1.2)[i]
        e = (d + x * t * 0.42 + z * 0.12).normalized()
        plie = (0.15, 0.3, 0.45, 0.6)[i]
        q1 = o + e * L * 0.42
        e2 = (e - z * plie * 0.7).normalized()
        q2 = q1 + e2 * L * 0.33
        e3 = (e2 - z * plie * 0.8).normalized()
        q3 = q2 + e3 * L * 0.22
        a.corde([o - e * k * 0.35, q1, q2, q3], [k * 0.2, k * 0.175, k * 0.155, k * 0.12], k=0.012)
        griffes.append((q3, e3))
    o = p + d * k * 0.25 + x * k * 0.42
    e = (d * 0.55 + x * 0.85 - z * 0.25).normalized()
    q1 = o + e * k * 0.55
    e2 = (d * 0.9 + x * 0.4 - z * 0.35).normalized()
    q2 = q1 + e2 * k * 0.5
    a.corde([p + d * k * 0.1 + x * k * 0.15, o, q1, q2], [k * 0.3, k * 0.26, k * 0.2, k * 0.15], k=0.03)
    griffes.append((q2, e2))
    a.verser(m, 330, lambda f: "ecorce_sombre" if (f.p - p).dot(d) > k * 1.75 else ecorce(f), pas=0.02)
    for q, e in griffes:
        m.loft([(q - e * k * 0.02, k * 0.125, k * 0.125), (q + e * k * 0.42 - z * k * 0.08, 0, 0)], "fente", n=4, debut="rien", fin="pointe", cote=x)


def main_fermee(m, p, axe, avant, k, r_manche):
    """Poing droit serré sur la hampe (axe) : quatre doigts qui font le tour, pouce par-dessus."""
    p, a_, d = V(p), V(axe).normalized(), V(avant)
    d = (d - a_ * d.dot(a_)).normalized()
    x = a_.cross(d)
    a = Argile(miroir=False)
    ext = -x if x.x > 0 else x                                                        # dos de la main vers l'extérieur
    a.fuseau(p - d * k * 1.15 + ext * k * 0.12, p - d * k * 0.45 + ext * k * 0.2, k * 0.42, k * 0.5)
    a.oeuf(p + ext * k * 0.42 - d * k * 0.05, (k * 0.75, k * 0.62, k * 0.3), a_, ext, k=0.05)
    R = r_manche + k * 0.17
    for i in range(4):
        o = p + a_ * k * (0.62 - 0.41 * i)
        pts = [o + ext * R * 1.25 - d * k * 0.15]
        for t in (20, 62, 105, 150, 195):
            q = math.radians(t)
            pts.append(o + (ext * math.cos(q) + d * math.sin(q)) * R)
        a.corde(pts, [k * 0.22, k * 0.225, k * 0.215, k * 0.2, k * 0.19, k * 0.16], k=0.012)
    o = p + a_ * k * 0.7
    a.corde([p - d * k * 0.55 + a_ * k * 0.35, o - d * R * 0.9 - ext * R * 0.3, o - ext * R * 0.95 + d * R * 0.1 + a_ * k * 0.1, o - ext * R * 0.55 + d * R * 0.95 + a_ * k * 0.14], [k * 0.27, k * 0.24, k * 0.21, k * 0.16], k=0.03)
    a.verser(m, 250, ecorce, pas=0.022)


MAIN_LANCE = V((-2.12, -0.86, 4.62))
AXE_LANCE = V((-0.03, 0.02, 1)).normalized()


def membres_hauts(m):
    bras(m, "G", 1, (1.4, 0.06, 5.86), (1.95, 0.32, 4.78), (2.2, -0.32, 3.95), (0.3, -1, 0.1))
    with m.art("MainG"):
        main_libre(m, 1, (2.2, -0.32, 3.95), (0.42, -0.3, -0.78), (0.35, 0.9, 0.0), 0.32)
    bras(m, "D", -1, (-1.4, 0.06, 5.86), (-1.98, 0.42, 4.75), MAIN_LANCE + V((0.03, 0.3, -0.0)), (-0.25, -1, 0.1))
    with m.art("MainD"):
        main_fermee(m, MAIN_LANCE, AXE_LANCE, (0, -1, 0.05), 0.3, 0.115)


def lance(m):
    m.pivot("Lance", MAIN_LANCE)
    bas = MAIN_LANCE - AXE_LANCE * (MAIN_LANCE.z / AXE_LANCE.z)

    def h(z, dx=0.0, dy=0.0):
        return bas + AXE_LANCE * z + V((dx, dy, 0))
    with m.art("Lance"):
        r = [(0.0, 0.05, 0, 0), (0.12, 0.09, 0, 0), (0.7, 0.1, 0.05, 0), (1.25, 0.15, 0.03, 0.03), (1.5, 0.1, -0.02, 0.02), (2.2, 0.095, -0.05, 0), (2.85, 0.14, -0.04, -0.03), (3.1, 0.1, 0, 0), (4.1, 0.1, 0, 0), (5.2, 0.1, 0, 0),
             (5.65, 0.155, 0.04, 0.02), (5.95, 0.105, 0.05, 0.02), (6.4, 0.12, 0.0, 0)]
        m.loft([(h(z, x, y), q, q) for z, q, x, y in r], lambda f: "hampe_claire" if (f.i % 3 == 0 and f.h > -0.2) or f.i in (3, 6, 10) else "hampe", n=6, debut="plat", fin="plat", bruit=0.08)
        for z, d in ((1.3, (0.9, -0.3, 0.6)), (2.9, (-0.6, -0.7, 0.5)), (5.7, (0.5, -0.6, 0.6))):                          # chicots de branches
            d = V(d).normalized()
            m.loft([(h(z), 0.08, 0.08), (h(z) + d * 0.26, 0.05, 0.05)], lambda f: "hampe" if f.t < 0.9 else "hampe_claire", n=5, debut="rien", fin="plat")
        # ligature de corde sous la pointe
        for k in range(4):
            z = 6.05 + k * 0.1
            m.loft([(h(z), 0.13, 0.13), (h(z + 0.05), 0.165, 0.165), (h(z + 0.1), 0.13, 0.13)], "corde" if k % 2 else "ecorce_claire", n=6, debut="plat" if k == 0 else "rien", fin="plat" if k == 3 else "rien")
        # pointe : feuille de jade à nervure, bords découpés
        cote, nrm = V((1, 0, 0)), V((0, -1, 0))
        prof = [(0.0, 0.07), (0.16, 0.26), (0.38, 0.4), (0.5, 0.33), (0.72, 0.31), (0.9, 0.2), (1.0, 0.0)]
        L, z0 = 1.55, 6.42
        faces = []
        for q in (1, -1):
            ner = [h(z0 + t * L) + nrm * q * 0.1 * (1 - t) ** 0.5 for t, _ in prof]
            for s in (1, -1):
                bord = [h(z0 + t * L) + cote * s * w for t, w in prof]
                mil = [a.lerp(b, 0.5) + nrm * q * 0.02 for a, b in zip(ner, bord)]
                for i in range(len(prof) - 1):
                    for A, B, role in ((ner, mil, "jade"), (mil, bord, "jade_sombre")):
                        for t in ([A[i], A[i + 1], B[i + 1]], [A[i], B[i + 1], B[i]]):
                            v = (t[1] - t[0]).cross(t[2] - t[0])
                            if v.length < 1e-7:
                                continue
                            faces.append(("Lance", role, t if v.dot(nrm) * q > 0 else list(reversed(t))))
        m._verser(faces)
        m.loft([(h(z0 - 0.02), 0.08, 0.08), (h(z0 + 0.02), 0.08, 0.08)], "jade_sombre", n=5, debut="plat", fin="plat")
        # nervures d'âme des deux côtés
        for q in (1, -1):
            nq = nrm * q
            m.loft([(h(z0 + 0.05) + nq * 0.09, 0.035, 0.03), (h(z0 + 0.7) + nq * 0.072, 0.03, 0.03), (h(z0 + 1.35) + nq * 0.03, 0, 0)], "veine", n=4, debut="plat", fin="pointe")
            for s in (1, -1):
                for t in (0.3, 0.66):
                    m.loft([(h(z0 + t) + nq * 0.075, 0.022, 0.022), (h(z0 + t + 0.3) + nq * 0.03 + cote * s * 0.25 * (1.1 - t * 0.5), 0, 0)], "veine", n=3, debut="rien", fin="pointe")
        for d, L2 in (((0.8, -0.3, -0.35), 0.5), ((-0.75, -0.35, -0.5), 0.46)):                                               # deux feuilles nouées
            feuille(m, h(6.2) + V((d[0] * 0.15, -0.1, 0)), d, (0, -1, 0.4), L2, 0.16, ("feuille", "feuille_moyenne", "feuille_claire", "feuille"), courbure=-0.1)


# ------------------------------------------------------------------ pattes de bouc
def patte(m, c, s, hanche, genou, jarret, sol):
    h, g, j, f = V(hanche), V(genou), V(jarret), V(sol)
    m.pivot("Hanche" + c, h)
    m.pivot("Genou" + c, g)
    m.pivot("Pied" + c, j)
    ex = V((s, 0, 0))
    ton = lambda q: "poil_sombre" if q.creux < 0.6 or q.n.z < -0.5 else "poil_clair" if q.n.z > 0.35 or q.n.x * s > 0.85 else "poil"
    with m.art("Hanche" + c):
        a = Argile(miroir=False)
        a.fuseau(h, g, 0.5, 0.33)
        a.muscle(h + V((s * 0.08, 0.2, 0.12)), h.lerp(g, 0.75) + V((s * 0.05, 0.22, 0)), 0.42, 0.34, ex, k=0.1)
        a.muscle(h + V((s * 0.05, -0.2, 0.05)), g + V((0, -0.05, 0.05)), 0.36, 0.28, (0, -1, 0), k=0.1)
        a.verser(m, 90, ton, pas=0.06, fil=[h, g])
        for y, z, dx, dy, L, w, r in ((0.42, 0.15, 0.25, 0.7, 0.8, 0.27, 0), (0.44, -0.32, 0.2, 0.65, 0.8, 0.25, 1), (0.02, -0.1, 0.55, 0.15, 0.95, 0.3, 2), (-0.28, -0.35, 0.4, -0.15, 0.9, 0.26, 0), (0.12, -0.55, 0.42, 0.25, 0.8, 0.26, 1),
                                         (-0.4, -0.1, 0.12, -0.3, 0.75, 0.24, 1), (-0.42, -0.6, 0.15, -0.3, 0.7, 0.22, 2)):
            t = min(1, max(0, 0.15 - z * 0.7))
            b = h.lerp(g, t) + V((s * (0.12 if abs(y) > 0.3 else 0.38), y * 0.9, 0))
            meche(m, ("poil", "poil_sombre", "poil_clair")[r], b, V((s * dx, dy, -1)), L, w, 0.12, leve=0.04, cote=(0, 1, 0) if abs(y) <= 0.3 else (1, 0, 0), n=4)
    with m.art("Genou" + c):
        a = Argile(miroir=False)
        a.fuseau(g, j, 0.32, 0.19)
        a.muscle(g + V((s * 0.02, 0.1, 0.05)), g.lerp(j, 0.7) + V((0, 0.08, 0)), 0.27, 0.24, (0, 1, 0), k=0.08)
        a.fuseau(j, j + V((0, 0.12, 0.08)), 0.18, 0.15, k=0.06)
        a.verser(m, 64, ton, pas=0.045, fil=[g, j])
        for b, d, L, w, r in ((g + V((s * 0.18, -0.12, -0.02)), (s * 0.3, -0.1, -1), 0.7, 0.22, 2), (g + V((s * 0.05, 0.24, 0.0)), (s * 0.1, 0.75, -1), 0.72, 0.23, 0), (g.lerp(j, 0.55) + V((0, 0.2, 0)), (0, 0.9, -0.75), 0.6, 0.2, 1), (g + V((-s * 0.15, -0.1, -0.05)), (-s * 0.2, 0.1, -1), 0.6, 0.2, 1)):
            meche(m, ("poil", "poil_sombre", "poil_clair")[r], b, d, L, w, 0.1, cote=(0, 1, 0) if abs(d[0]) > 0.15 else (1, 0, 0), n=4)
    with m.art("Pied" + c):
        b = f + Z * 0.62
        a = Argile(miroir=False)
        a.corde([j, j.lerp(b, 0.5), b], [0.2, 0.155, 0.19], k=0.05)
        a.verser(m, 44, lambda q: "poil_sombre" if q.n.z < 0.1 and q.creux < 0.8 else "poil", pas=0.035)
        # cercle de métal au-dessus du sabot, fanons de poil par-dessus
        for k in range(6):
            t = (k + 0.5) / 6 * math.tau
            o = V((math.cos(t), math.sin(t), 0))
            meche(m, "poil_clair" if k % 2 else "poil", b + o * 0.13 + Z * 0.08, o * 0.42 - Z, 0.4, 0.13, 0.07, cote=(-o.y, o.x, 0), n=4)
        for u in (1, -1):                                                              # sabot fendu : deux onglons
            o = f + V((u * 0.145, 0, 0))
            m.loft([(o + V((0, 0.06, 0.5)), 0.12, 0.2), (o + V((u * 0.01, 0.0, 0.32)), 0.15, 0.27), (o + V((u * 0.03, -0.09, 0.0)), 0.17, 0.4)], "sabot", n=6, phase=0.5, debut="plat", fin="plat", cote=(1, 0, 0), haut=(0, -1, 0), plans={0: (0, 0, -1), 1: (0, 0, -1), 2: (0, 0, -1)})
        m.loft([(f + V((0, 0.045, 0.44)), 0.3, 0.27), (f + V((0, 0.03, 0.4)), 0.335, 0.3), (f + V((0, 0.02, 0.3)), 0.335, 0.31), (f + V((0, 0.0, 0.26)), 0.3, 0.27)], "cercle", n=9, debut="plat", fin="plat", cote=(1, 0, 0), haut=(0, -1, 0), plans={k: (0, 0, -1) for k in range(4)})


# ------------------------------------------------------------------ meute spectrale
LOUP = V((0.4, 0.03, 4.95))                                                            # centre du loup de gauche, museau vers le ciel


def loups(m):
    """Deux loups d'âme bondissants, enfermés debout dans le torse : gueule ouverte, pattes tendues, corps qui finit en flammes."""
    m.pivot2("Loup", LOUP)

    def p(x, av, h):                                                                   # x : côté, av : vers le museau, h : vers le dos du loup
        return LOUP + V((x, h, av))
    with m.miroir(), m.art("LoupG"):
        m.loft([(p(0, -0.62, 0.02), 0.07, 0.08), (p(0, -0.35, 0.03), 0.14, 0.17), (p(0, 0.0, 0.0), 0.15, 0.18), (p(0, 0.3, 0.03), 0.19, 0.25), (p(0, 0.56, 0.14), 0.13, 0.17), (p(0, 0.68, 0.18), 0.1, 0.12)], "ame", n=6, debut="plat", fin="plat", cote=(1, 0, 0), haut=(0, 1, 0), bruit=0.06)
        m.loft([(p(0, 0.6, 0.2), 0.12, 0.12), (p(0, 0.76, 0.22), 0.13, 0.11), (p(0, 0.9, 0.18), 0.075, 0.06), (p(0, 1.1, 0.14), 0.045, 0.035)], "ame", n=5, debut="plat", fin="plat", cote=(1, 0, 0), haut=(0, 1, 0))
        m.loft([(p(0, 0.74, 0.12), 0.07, 0.03), (p(0, 1.0, -0.02), 0.035, 0.02)], "ame", n=4, debut="plat", fin="plat", cote=(1, 0, 0), haut=(0, 1, 0))
        for u in (1, -1):
            m.loft([(p(u * 0.08, 0.68, 0.27), 0.05, 0.035), (p(u * 0.12, 0.62, 0.47), 0, 0)], "ame", n=4, debut="plat", fin="pointe", cote=(1, 0, 0))
            m.loft([(p(u * 0.1, 0.34, -0.12), 0.06, 0.08), (p(u * 0.12, 0.52, -0.28), 0.045, 0.05), (p(u * 0.12, 0.78 - 0.12 * u, -0.34), 0.045, 0.035)], "ame", n=4, debut="plat", fin="plat", cote=(1, 0, 0))
            m.loft([(p(u * 0.09, -0.32, -0.02), 0.07, 0.12), (p(u * 0.1, -0.52, -0.22), 0.045, 0.06), (p(u * 0.1, -0.82 + 0.1 * u, -0.3), 0, 0)], "ame", n=4, debut="plat", fin="pointe", cote=(1, 0, 0))
        for h, L in ((0.06, 1.1),):
            m.loft([(p(0, -0.5, h * 0.4), 0.06, 0.07), (p(0.02, -0.78, h + 0.05), 0.045, 0.06), (p(-0.02, -L, h * 1.6), 0, 0)], "ame", n=4, debut="plat", fin="pointe", cote=(1, 0, 0))
        for av, h in ((0.36, 0.25),):                                      # crinière dressée
            m.loft([(p(0, av, h - 0.06), 0.05, 0.08), (p(0, av - 0.2, h + 0.13), 0, 0)], "ame", n=4, debut="plat", fin="pointe", cote=(1, 0, 0))


def modele(m):
    bassin(m)
    corps = torse(m)
    crane(m)
    ramure(m)
    lanternes(m)
    cape(m, corps)
    membres_hauts(m)
    lance(m)
    patte(m, "G", 1, (0.52, 0.1, 3.1), (0.72, -0.62, 2.12), (0.72, 0.12, 1.22), (0.74, -0.3, 0))
    patte(m, "D", -1, (-0.52, 0.12, 3.1), (-0.76, -0.3, 2.08), (-0.78, 0.48, 1.22), (-0.82, 0.14, 0))
    loups(m)
    m.pivot("Racine", (0, 0, 0))


CENTRE = (0.0, 0.05)
VUE = (30, 6)
ZONE_TETE = ((-1.9, -1.4, 5.6), (1.9, 0.6, 9.4))


# ------------------------------------------------------------------ mouvements (repère du jeu : X droite, Y haut, avant -Z)
LANTERNES = ("Lanterne1G", "Lanterne2G", "Lanterne1D", "Lanterne2D")
TRONC = ("Bassin", "Poitrine", "Cou", "Tete")
LANCE_TALON = 4.58                                                                     # du poing au talon de la lance
DROIT = 0.01                                                                           # main orientée dans le repère du monstre : la lance reste où on la met


def pendre(cles, balance=()):
    """Les lanternes restent pendues à la verticale quoi que fasse le tronc ; `balance` = {temps: (rx, rz)} : élan en plus."""
    balance = dict(balance)
    etat = {j: (0.0, 0.0, 0.0) for j in TRONC}
    sortie = []
    for t, d, *e in cles:
        d = dict(d)
        vide = not d
        for j in TRONC:
            if j in d:
                etat[j] = d[j][:3]
            elif vide:
                etat[j] = (0.0, 0.0, 0.0)
        bx, bz = balance.get(t, (0, 0))
        rx, rz = -sum(etat[j][0] for j in TRONC), -sum(etat[j][2] for j in TRONC)
        if not vide:
            for k, n in enumerate(LANTERNES):
                f = 1 + 0.18 * (k % 2)
                d[n] = (rx + bx * f, 0, rz + bz * f)
        sortie.append((t, d, *e))
    return sortie


FEUX = {n: ("Cou+Tete+Poitrine", 0.1 + 0.05 * k, 0.45) for k, n in enumerate(LANTERNES)}
PIEDS = {"@PiedG": (0, 0, 0), "@PiedD": (0, 0, 0)}


def cle(t, e="doux", main=None, pieds=True, **j):
    d = dict(PIEDS) if pieds else {}
    if main is not None:
        d["@MainD"] = tuple(main) + (DROIT, 0, 0) if len(main) == 3 else tuple(main)
    d.update(j)
    return (t, d, e)


REPOS = pendre([
    cle(0.0, main=(0, 0, 0), Bassin=(0, 0, 0.8), Poitrine=(0, 0, -0.8), Cou=(0, 0, 0), Tete=(-2, 4, 0), Machoire=(0, 0, 0), EpauleG=(2, 0, -3), CoudeG=(4, 0, 0), MainG=(0, 0, 0), Cape1=(-2, 0, 0), Cape2=(-3, 0, 1)),
    cle(1.3, main=(0, 0, 0), Bassin=(0, 1, 0, 0, -0.05, 0), Poitrine=(2.4, 0, 0), Cou=(1, 0, 0), Tete=(1, 9, 1), Machoire=(-3, 0, 0), EpauleG=(5, 0, -6), CoudeG=(9, 0, 0), MainG=(6, 0, 0), Cape1=(-4, 0, 0.5), Cape2=(-6, 0, -1)),
    cle(2.7, main=(0, 0, 0), Bassin=(0, 0, -0.8), Poitrine=(-0.6, 0, 0.8), Cou=(-1, 0, 0), Tete=(-3, -8, -1), Machoire=(0, 0, 0), EpauleG=(1, 0, -3), CoudeG=(3, 0, 0), MainG=(-3, 0, 0), Cape1=(-2, 0, -0.5), Cape2=(-3, 0, 1)),
    cle(3.7, main=(0, 0, 0), Bassin=(0, -1, 0, 0, -0.05, 0), Poitrine=(2.0, 0, 0), Cou=(1, 0, 0), Tete=(0, -5, 0), Machoire=(-3, 0, 0), EpauleG=(5, 0, -6), CoudeG=(9, 0, 0), MainG=(6, 0, 0), Cape1=(-4, 0, 0), Cape2=(-6, 0, -1)),
    cle(5.0, main=(0, 0, 0), Bassin=(0, 0, 0.8), Poitrine=(0, 0, -0.8), Cou=(0, 0, 0), Tete=(-2, 4, 0), Machoire=(0, 0, 0), EpauleG=(2, 0, -3), CoudeG=(4, 0, 0), MainG=(0, 0, 0), Cape1=(-2, 0, 0), Cape2=(-3, 0, 1)),
], {0.0: (0, 3), 1.3: (3, -2), 2.7: (0, -3), 3.7: (-3, 2), 5.0: (0, 3)})

# marche solennelle : un pas lourd, la lance se plante avec le pied gauche comme un bâton de procession
P0, P1 = {"@PiedG": (0, 0, 0.16), "@PiedD": (0, 0, -0.18)}, 2.0


def pas_(t, e="doux", **j):
    return cle(t, e, pieds=False, **P0, **j)


MARCHE = pendre([
    pas_(0.0, main=(0.05, 0.0, -0.55, DROIT, 0, 0), Bassin=(-2, -6, -1, 0, -0.16, 0), Poitrine=(-1, 9, 1), Cou=(1, 0, 0), Tete=(0, -4, 0), EpauleG=(-14, 0, -5), CoudeG=(8, 0, 0), Cape1=(-7, 0, 1), Cape2=(-10, 0, 2)),
    pas_(0.45, "sortie", main=(0.05, 0.0, 0.45, DROIT, 0, 0), Bassin=(-1, 0, -2.5, -0.06, 0.02, 0), Poitrine=(0, 0, 2), Cou=(0, 0, 0), Tete=(1, 0, 0.5), EpauleG=(0, 0, -5), CoudeG=(12, 0, 0), Cape1=(-5, 0, 0), Cape2=(-7, 0, 0)),
    pas_(1.0, main=(0.1, 0.55, 0.25, -5, 0, 0), Bassin=(-2, 6, 1, 0, -0.16, 0), Poitrine=(-1, -8, -1), Cou=(1, 0, 0), Tete=(0, 4, 0), EpauleG=(20, 0, -5), CoudeG=(18, 0, 0), Cape1=(-7, 0, -1), Cape2=(-10, 0, -2)),
    pas_(1.5, main=(0.08, 0.5, -0.55, -7, 0, 0), Bassin=(-1, 0, 2.5, 0.06, 0.02, 0), Poitrine=(0, 0, -2), Cou=(0, 0, 0), Tete=(1, 0, -0.5), EpauleG=(4, 0, -5), CoudeG=(12, 0, 0), Cape1=(-5, 0, 0), Cape2=(-7, 0, 0)),
    pas_(2.0, main=(0.05, 0.0, -0.55, DROIT, 0, 0), Bassin=(-2, -6, -1, 0, -0.16, 0), Poitrine=(-1, 9, 1), Cou=(1, 0, 0), Tete=(0, -4, 0), EpauleG=(-14, 0, -5), CoudeG=(8, 0, 0), Cape1=(-7, 0, 1), Cape2=(-10, 0, 2)),
], {0.0: (6, 0), 0.45: (-3, 3), 1.0: (6, 0), 1.5: (-3, -3), 2.0: (6, 0)})

COURSE = pendre([
    pas_(0.0, main=(0.1, -0.35, 0.35, -72, 6, 0), Lance=(0, 0, 0, 0, 1.2, 0), Bassin=(-10, -9, 0, 0, -0.25, 0), Poitrine=(-10, 13, 0), Cou=(8, 0, 0), Tete=(9, -4, 0), EpauleG=(-38, 0, -10), CoudeG=(42, 0, 0), Cape1=(-26, 0, 2), Cape2=(-16, 0, 3)),
    pas_(0.25, main=(0.1, -0.1, 0.1, -75, 2, 0), Lance=(0, 0, 0, 0, 1.2, 0), Bassin=(-8, 0, -2, 0, 0.05, 0), Poitrine=(-9, 0, 2), Cou=(8, 0, 0), Tete=(7, 0, 0), EpauleG=(4, 0, -10), CoudeG=(55, 0, 0), Cape1=(-20, 0, 0), Cape2=(-10, 0, 0)),
    pas_(0.5, main=(0.1, -0.35, -0.25, -72, -4, 0), Lance=(0, 0, 0, 0, 1.2, 0), Bassin=(-10, 9, 0, 0, -0.25, 0), Poitrine=(-10, -13, 0), Cou=(8, 0, 0), Tete=(9, 4, 0), EpauleG=(46, 0, -10), CoudeG=(62, 0, 0), Cape1=(-26, 0, -2), Cape2=(-16, 0, -3)),
    pas_(0.75, main=(0.1, -0.1, 0.1, -75, 2, 0), Lance=(0, 0, 0, 0, 1.2, 0), Bassin=(-8, 0, 2, 0, 0.05, 0), Poitrine=(-9, 0, -2), Cou=(8, 0, 0), Tete=(7, 0, 0), EpauleG=(4, 0, -10), CoudeG=(55, 0, 0), Cape1=(-20, 0, 0), Cape2=(-10, 0, 0)),
    pas_(1.0, main=(0.1, -0.35, 0.35, -72, 6, 0), Lance=(0, 0, 0, 0, 1.2, 0), Bassin=(-10, -9, 0, 0, -0.25, 0), Poitrine=(-10, 13, 0), Cou=(8, 0, 0), Tete=(9, -4, 0), EpauleG=(-38, 0, -10), CoudeG=(42, 0, 0), Cape1=(-26, 0, 2), Cape2=(-16, 0, 3)),
], {0.0: (-22, 0), 0.25: (-10, 6), 0.5: (-22, 0), 0.75: (-10, -6), 1.0: (-22, 0)})

# balayage : il s'enroule vers sa droite, la lance glisse dans la main, puis fauche tout l'avant d'un pas du pied droit
def cle_g(*a, **k):
    """Comme `cle`, le pied droit à part (il fait un pas)."""
    t, d, e = cle(*a, **k)
    d.pop("@PiedD")
    return (t, d, e)


ATTAQUE = pendre([
    (0.0, {}, "doux"),
    cle_g(0.22, main=(0.15, 0.45, 0.1, -25, -25, 0), Lance=(0, 0, 0, 0, 0.8, 0), Bassin=(0, -8, 0, 0, -0.08, 0.05), Poitrine=(2, -12, -2), Cou=(0, 6, 0), Tete=(0, 9, 0), EpauleG=(10, 0, -8), CoudeG=(20, 0, 0), Cape1=(-3, 6, 0), Cape2=(-5, 6, 0)),
    cle_g(0.62, "tenu", main=(0.55, 0.5, 1.05, -88, -118, 0), Lance=(0, 0, 0, 0, 3.0, 0), Bassin=(2, -20, -2, 0.12, -0.32, 0.18), Poitrine=(4, -30, -5), Cou=(0, 18, 0), Tete=(-3, 26, 0), Machoire=(-6, 0, 0), EpauleG=(38, 0, -12), CoudeG=(48, 0, 0), Cape1=(-8, 14, 0), Cape2=(-8, 14, 0)),
    cle_g(0.72, "entree", main=(0.6, 0.55, 1.1, -88, -122, 0), Lance=(0, 0, 0, 0, 3.0, 0), Bassin=(2, -21, -2, 0.12, -0.34, 0.2), Poitrine=(4, -31, -5), Cou=(0, 18, 0), Tete=(-3, 27, 0), Machoire=(-8, 0, 0), EpauleG=(40, 0, -12), CoudeG=(50, 0, 0), Cape1=(-9, 14, 0), Cape2=(-9, 14, 0)),
    (0.86, {"@PiedG": (0, 0, 0), "@MainD": (-0.9, -0.05, -1.25, -100, -25, 0), "Lance": (0, 0, 0, 0, 3.0, 0), "Bassin": (-6, 0, 0, 0, -0.35, -0.3), "Poitrine": (-10, 0, 2), "Cou": (0, 0, 0), "Tete": (4, 0, 0),
            "Machoire": (-24, 0, 0), "EpauleG": (-20, 0, -30), "CoudeG": (30, 0, 0), "Cape1": (-20, -18, 0), "Cape2": (-14, -20, 0)}, "vif"),
    (1.08, {"@PiedG": (0, 0, 0), "@MainD": (-2.75, 0.05, -1.05, -97, 92, 0), "Lance": (0, 0, 0, 0, 3.0, 0), "Bassin": (-7, 20, 2, -0.05, -0.42, -0.42), "Poitrine": (-9, 34, 5), "Cou": (0, -14, 0), "Tete": (2, -22, 0),
            "Machoire": (-18, 0, 0), "EpauleG": (-46, 0, -34), "CoudeG": (26, 0, 0), "Cape1": (-26, -8, 4), "Cape2": (-16, -12, 5)}, "sortie"),
    (1.3, {"@PiedG": (0, 0, 0), "@MainD": (-2.85, 0.1, -0.95, -96, 100, 0), "Lance": (0, 0, 0, 0, 3.0, 0), "Bassin": (-6, 22, 2, -0.05, -0.4, -0.4), "Poitrine": (-8, 37, 5), "Cou": (0, -15, 0), "Tete": (1, -25, 0),
            "Machoire": (-8, 0, 0), "EpauleG": (-40, 0, -28), "CoudeG": (24, 0, 0), "Cape1": (-8, 6, 0), "Cape2": (-6, 10, 0)}, "doux"),
    (1.62, {"@PiedG": (0, 0, 0), "@MainD": (-1.0, 0.45, -0.9, -40, 30, 0), "Lance": (0, 0, 0, 0, 1.3, 0), "Bassin": (-2, 8, 0, 0, -0.15, -0.15), "Poitrine": (-3, 14, 1), "Cou": (0, -6, 0), "Tete": (0, -9, 0),
            "Machoire": (0, 0, 0), "EpauleG": (-8, 0, -10), "CoudeG": (12, 0, 0), "Cape1": (-4, 0, 0), "Cape2": (-5, 0, 0)}, "doux"),
    (2.0, {}, "doux"),
], {0.62: (0, 14), 0.72: (0, 16), 0.86: (0, -30), 1.08: (0, -26), 1.3: (0, 16), 1.62: (0, -8)})
ATTAQUE = [(t, {"@PiedD": v}, e) for t, v, e in ((0.0, (0, 0, 0), "doux"), (0.7, (0, 0, 0), "lineaire"), (0.76, (0, 0.3, -0.12, -12), "lineaire"), (0.88, (0.04, 0.32, -0.9, 6), "lineaire"), (0.94, (0.05, 0, -1.0), "lineaire"),
                                                (1.38, (0.05, 0, -1.0), "doux"), (1.46, (0.05, 0.26, -0.9, -14), "doux"), (1.72, (0.01, 0.24, -0.12, 4), "doux"), (1.8, (0, 0, 0), "doux"), (2.0, (0, 0, 0), "doux"))] + ATTAQUE

# appel de la meute : la lance se lève, frappe la terre, il renverse le crâne et hurle ; la main libre soulève les âmes
SPECIALE = pendre([
    (0.0, {}, "doux"),
    cle(0.55, main=(-0.1, 1.55, -0.35, 6, 0, 0), Bassin=(3, -4, 0, 0, 0.0, 0.1), Poitrine=(8, -10, -2), Cou=(4, 0, 0), Tete=(4, 6, 0), Machoire=(-6, 0, 0), EpauleG=(20, 0, -26), CoudeG=(50, 0, 0), MainG=(10, 0, 0), Cape1=(-6, 0, 0), Cape2=(-6, 0, 0)),
    cle(0.8, "entree", main=(-0.1, 1.7, -0.35, 7, 0, 0), Bassin=(4, -5, 0, 0, 0.02, 0.12), Poitrine=(9, -11, -2), Cou=(4, 0, 0), Tete=(5, 6, 0), Machoire=(-8, 0, 0), EpauleG=(24, 0, -28), CoudeG=(56, 0, 0), MainG=(12, 0, 0), Cape1=(-7, 0, 0), Cape2=(-7, 0, 0)),
    cle(0.95, "vif", main=(-0.05, 0.0, -0.3, DROIT, 0, 0), Bassin=(-6, 3, 0, 0, -0.4, 0), Poitrine=(-14, 6, 0), Cou=(-6, 0, 0), Tete=(-14, 0, 0), Machoire=(0, 0, 0), EpauleG=(-14, 0, -20), CoudeG=(30, 0, 0), MainG=(0, 0, 0), Cape1=(-20, 0, 0), Cape2=(-16, 0, 0)),
    cle(1.25, main=(-0.05, 0.0, -0.3, DROIT, 0, 0), Bassin=(0, 0, 0, 0, -0.2, 0), Poitrine=(2, 2, 0), Cou=(4, 0, 0), Tete=(6, 0, 0), Machoire=(-10, 0, 0), EpauleG=(30, 0, -40), CoudeG=(34, 0, 0), MainG=(20, 0, 0), Cape1=(-8, 0, 0), Cape2=(-6, 0, 0)),
    cle(1.6, main=(-0.05, 0.0, -0.3, DROIT, 0, 0), Bassin=(4, 0, 0, 0, -0.08, 0.05), Poitrine=(13, 0, 0), Cou=(12, 0, 0), Tete=(22, 0, 0), Machoire=(-30, 0, 0), EpauleG=(74, 0, -62), CoudeG=(28, 0, 0), MainG=(28, 0, 0), Cape1=(-10, 0, 0), Cape2=(-12, 0, 0)),
    cle(1.95, main=(-0.05, 0.0, -0.3, DROIT, 0, 0), Bassin=(4, 2, 0, 0, -0.05, 0.05), Poitrine=(14, 4, 1), Cou=(12, 2, 0), Tete=(24, 5, 0), Machoire=(-24, 0, 0), EpauleG=(80, 0, -66), CoudeG=(24, 0, 0), MainG=(32, 0, 0), Cape1=(-14, 0, 2), Cape2=(-14, 0, 3)),
    cle(2.3, main=(-0.05, 0.0, -0.3, DROIT, 0, 0), Bassin=(4, -2, 0, 0, -0.08, 0.05), Poitrine=(13, -4, -1), Cou=(12, -2, 0), Tete=(22, -5, 0), Machoire=(-32, 0, 0), EpauleG=(76, 0, -62), CoudeG=(28, 0, 0), MainG=(28, 0, 0), Cape1=(-10, 0, -2), Cape2=(-12, 0, -3)),
    (3.1, {}, "doux"),
], {0.55: (6, 0), 0.8: (8, 0), 0.95: (-26, 0), 1.25: (22, 6), 1.6: (-12, -8), 1.95: (10, 8), 2.3: (-8, -6)})



def meute(cles, duree, sortie=1.42, retour=2.72):
    """Trajet des deux loups, calculé dans le repère du monstre puis ramené à la poitrine : ils jaillissent, touchent terre, font le tour du
    seigneur en bondissant, chacun de son côté, et rentrent dans son dos."""
    import numpy as np
    from kit_anim import B2J, _lire, _pistes, euler, rot
    P = _pistes(cles, duree, False, lambda *a: None, "meute")
    lire = lambda j, t: _lire(P[j], t) if j in P else np.zeros(6)
    pb, pp = np.array([0, 3.35, 0.03]), np.array([0, 3.95, 0.03])
    base = np.array(rot(-90, 0, 0)).T                                                  # au repos le museau est vers le ciel : on le couche
    res = []
    for nom, s in (("LoupG", -1), ("LoupD", 1)):
        repos = np.array([s * LOUP.x, LOUP.z, LOUP.y - 0.05])
        prec = None
        res.append((0.0, {nom: (0, 0, 0)}, "lineaire"))
        n0, n1 = round(sortie * 30), round(retour * 30)
        for i in range(n0, n1 + 1):
            t = i / 30
            u = (i - n0) / (n1 - n0)
            vb, vp = lire("Bassin", t), lire("Poitrine", t)
            Wb = rot(*vb[:3])
            Wp = Wb @ rot(*vp[:3])
            Pp = pb + vb[3:] + Wb @ (pp - pb + vp[3:])

            def lieu(u):
                th = s * (0.25 + 1.0 * u) * math.tau * 0.92 - s * 0.25 * math.tau * 0.92    # tour complet, départ devant
                ray = 5.6 * min(1, u / 0.16) ** 0.8 * min(1, (1 - u) / 0.14) ** 0.8
                h = 1.35 + 0.75 * abs(math.sin(u * math.pi * 4.5))
                k = min(1, u / 0.12, (1 - u) / 0.12)
                return np.array([math.sin(th) * ray, repos[1] * (1 - k) + h * k, -math.cos(th) * ray])
            q = lieu(u)
            v = lieu(min(1, u + 0.02)) - lieu(max(0, u - 0.02))
            lacet = math.degrees(math.atan2(-v[0], -v[2]))
            tang = math.degrees(math.atan2(v[1], math.hypot(v[0], v[2]))) * 0.7
            if u in (0, 1):
                a = (0.0, 0.0, 0.0, 0.0, 0.0, 0.0)
            else:
                Wm = rot(tang, lacet, -s * 14) @ rot(-90, 0, 0)
                R = Wp.T @ Wm
                e = euler(R)
                T = Wp.T @ (q - Pp) - (repos - pp)
                if prec:
                    e = [x + 360 * round((y - x) / 360) for x, y in zip(e, prec)]
                a = (*e, *[float(x) for x in T])
                prec = e
            res.append((t, {nom: a}, "tenu" if i in (n0, n1 - 1) else "lineaire"))
        res.append((duree, {nom: (0, 0, 0)}, "lineaire"))
    return res


TOUCHE = pendre([
    (0.0, {}, "vif"),
    cle(0.1, "sortie", main=(0.05, 0.12, 0.25, 6, 0, 0), Bassin=(5, -5, -2, 0.05, -0.1, 0.22), Poitrine=(12, -12, -4), Cou=(-6, 0, 0), Tete=(-10, 8, 5), Machoire=(-14, 0, 0), EpauleG=(26, 0, -22), CoudeG=(34, 0, 0), Cape1=(-10, 0, 0), Cape2=(-14, 0, 0)),
    cle(0.3, main=(0.02, 0.0, 0.05, DROIT, 0, 0), Bassin=(-2, 2, 0, 0, -0.08, 0.02), Poitrine=(-4, 3, 1), Cou=(2, 0, 0), Tete=(3, -2, -1), Machoire=(-3, 0, 0), EpauleG=(-4, 0, -5), CoudeG=(10, 0, 0), Cape1=(-3, 0, 0), Cape2=(-4, 0, 0)),
    (0.6, {}, "doux"),
], {0.1: (-24, 10), 0.3: (18, -8)})

# mort : il chancelle, tombe à genoux appuyé sur la lance, la lâche, s'effondre en avant, la ramure touche terre
def lance_au_sol(t, e, penche, leve=0.0, vers=22.0):
    """Lance posée dans le monde, qui bascule autour de son talon : `penche` degrés vers sa droite et un peu devant, `leve` = hauteur du talon."""
    from kit_anim import rot, euler
    import numpy as np
    pied = np.array([0.0, -LANCE_TALON, 0.0])                                          # du poing au talon
    A = rot(0, vers, 0)
    R = A @ rot(0, 0, -penche) @ A.T
    v = pied - R @ pied
    return (t, {"&Lance": (float(v[0]), float(v[1]) + leve, float(v[2]), *(float(x) for x in euler(R)))}, e)


def chute_de_lance(lache=1.42, sol=2.05, fin=2.7):
    """Elle suit d'abord le poids de l'homme, puis tombe seule, de plus en plus vite, et rebondit une fois."""
    res = [lance_au_sol(0.0, "doux", 0), lance_au_sol(0.25, "doux", -3), lance_au_sol(0.85, "doux", 3)]
    for i in range(round(lache * 30), round(fin * 30) + 1):
        t = i / 30
        if t < sol:
            a = 4 + (COUCHEE - 4) * ((t - lache) / (sol - lache)) ** 2.4 if t > lache else 4
        else:
            u = min(1, (t - sol) / 0.3)
            a = COUCHEE - 7 * 4 * u * (1 - u)
        res.append(lance_au_sol(t, "lineaire", a, 0.16 * min(1, max(0, a) / 60)))
    return res


COUCHEE = 87.5                                                                         # lance couchée : la feuille de jade est plus épaisse que le talon
GENOUX = {"@PiedG": (0, 0.42, 1.05, -72), "@PiedD": (0, 0.42, 0.85, -72)}
COUCHE = {"@PiedG": (-0.1, 0.2, 1.3, -84), "@PiedD": (0.15, 0.2, 1.1, -84)}
MORT = pendre([
    (0.0, {}, "vif"),
    # le coup : il se cabre, mâchoire ouverte, et se rattrape à la lance
    (0.25, {"@PiedG": (0, 0, 0), "@PiedD": (0, 0, 0), "@MainD": (0, 0.1, 0), "Bassin": (6, -4, 2, 0, -0.1, 0.25), "Poitrine": (14, -6, 3), "Cou": (6, 0, 0), "Tete": (14, 4, 4), "Machoire": (-26, 0, 0), "EpauleG": (30, 0, -26),
            "CoudeG": (40, 0, 0), "EpauleD": (30, 0, 14), "CoudeD": (50, 0, 0), "MainD": (0, 0, 0), "Cape1": (-10, 0, 0), "Cape2": (-12, 0, 0)}, "entree"),
    # il tombe à genoux, la main glisse le long du bois
    (0.85, {**GENOUX, "@MainD": (0, -0.95, 0), "Bassin": (-6, 0, 0, 0, -1.8, 0.1), "Poitrine": (-18, 4, 2), "Cou": (-6, 0, 0), "Tete": (-16, 0, 2),
            "Machoire": (-4, 0, 0), "EpauleG": (16, 0, -8), "CoudeG": (30, 0, 0), "EpauleD": (50, 0, 12), "CoudeD": (55, 0, 0), "MainD": (0, 0, 0), "Cape1": (-4, 0, 0), "Cape2": (-44, 0, 0)}, "sortie"),
    # un dernier regard : il relève le crâne
    (1.3, {**GENOUX, "@MainD": (0, -1.0, 0), "Bassin": (-4, 0, 0, 0, -1.74, 0.1), "Poitrine": (-10, 6, 3), "Cou": (2, 0, 0), "Tete": (4, 6, 3),
            "Machoire": (-12, 0, 0), "EpauleG": (14, 0, -10), "CoudeG": (26, 0, 0), "EpauleD": (46, 0, 14), "CoudeD": (50, 0, 0), "MainD": (0, 0, 0), "Cape1": (-12, 0, 0), "Cape2": (-50, 0, 0)}, "entree"),
    # la main lâche, il bascule des genoux et tombe à plat ventre, bras en avant, le menton sur la terre
    (1.62, {**GENOUX, "@MainD": (0, -1.0, 0), "Bassin": (-26, 0, 0, 0, -1.8, -0.35), "Poitrine": (-22, 4, 3), "Cou": (4, 0, 0), "Tete": (12, 6, 4),
            "Machoire": (-10, 0, 0), "EpauleG": (92, 0, -14), "CoudeG": (24, 0, 0), "MainG": (20, 0, 0), "EpauleD": (84, 0, 16), "CoudeD": (34, 0, 0), "MainD": (10, 0, 0), "Cape1": (-6, 0, 0), "Cape2": (-22, 0, 0)}, "entree"),
    (1.98, {**COUCHE, "@MainD": (0, -1.0, 0), "Bassin": (-80, 0, 0, 0, -2.55, -1.15), "Poitrine": (-12, 3, 3), "Cou": (14, 0, 0), "Tete": (86, 8, 5),
            "Machoire": (-10, 0, 0), "EpauleG": (178, 0, -24), "CoudeG": (2, 0, 0), "MainG": (-24, 0, 0), "EpauleD": (176, 0, 28), "CoudeD": (4, 0, 0), "MainD": (-10, 0, 0), "Cape1": (6, 0, 0), "Cape2": (12, 0, 0)}, "rebond"),
    (2.7, {**COUCHE, "@MainD": (0, -1.0, 0), "Bassin": (-82, 0, 0, 0, -2.6, -1.15), "Poitrine": (-10, 3, 4), "Cou": (12, 0, 0), "Tete": (86, 11, 8),
            "Machoire": (0, 0, 0), "EpauleG": (178, 0, -26), "CoudeG": (2, 0, 0), "MainG": (-24, 0, 0), "EpauleD": (176, 0, 32), "CoudeD": (4, 0, 0), "MainD": (-10, 0, 0), "Cape1": (6, 0, 0), "Cape2": (12, 0, 0)}, "doux"),
], {0.25: (-26, 6), 0.85: (24, 0), 1.3: (-14, 4), 1.62: (-10, 0), 1.98: (-26, -10), 2.7: (0, 0)}) + chute_de_lance()

ANIMATIONS = {
    "repos": {"duree": 5.0, "boucle": True, "cles": REPOS, "suite": FEUX},
    "marche": {"duree": P1, "boucle": True, "cles": MARCHE, "pas": {"pieds": {"PiedG": 0.0, "PiedD": 0.5}, "foulee": 2.5, "appui": 0.6, "leve": 0.55, "cheville": 26}},
    "course": {"duree": 1.0, "boucle": True, "cles": COURSE, "pas": {"pieds": {"PiedG": 0.0, "PiedD": 0.5}, "foulee": 3.2, "appui": 0.42, "leve": 0.85, "cheville": 38}},
    "attaque": {"duree": 2.0, "boucle": False, "cles": ATTAQUE, "reperes": {"prepare": 0.0, "impact": 0.88, "fin": 2.0}},
    "speciale": {"duree": 3.1, "boucle": False, "cles": meute(SPECIALE, 3.1) + SPECIALE, "reperes": {"prepare": 0.0, "impact": 0.95, "appel": 1.4, "fin": 3.1}},
    "touche": {"duree": 0.6, "boucle": False, "cles": TOUCHE},
    "mort": {"duree": 2.7, "boucle": False, "cles": MORT, "coller": True, "tient": {"MainD": {"objet": "Lance", "a": 1.5, "fondu": 0.22}}},
}

AME, JADE, SOMBRE = (92, 255, 208), (143, 209, 106), (47, 107, 69)
EFFETS = {
    "attack_seigneur_a_ramure": {
        "motif": {"family": "taille", "variant": "large", "color": AME, "color2": JADE, "tempo": 0.45},
        "layers": [
            {"kind": "trail", "anchor": "weapon", "joint": "Lance", "offset": (0, 3.0, 0), "repere": "prepare", "delay": 0.72, "texture": "spark", "color": AME, "color2": JADE, "size": 1.4, "duration": 0.38, "count": 10, "speed": 4},
            {"kind": "burst", "anchor": "caster", "joint": "Lance", "offset": (0, 3.2, 0), "repere": "impact", "texture": "leaf", "color": JADE, "color2": SOMBRE, "size": 0.7, "duration": 0.6, "count": 14, "speed": 9},
            {"kind": "flash", "anchor": "caster", "joint": "Lance", "offset": (0, 3.0, 0), "repere": "impact", "texture": "spark", "color": AME, "size": 2.2, "duration": 0.18},
        ]},
    "special_seigneur_a_ramure": {
        "motif": {"family": "runes", "variant": "sceau", "color": AME, "color2": JADE, "tempo": 0.7},
        "layers": [
            {"kind": "shockwave", "anchor": "ground", "joint": "Lance", "offset": (0, 0, 0), "repere": "impact", "texture": "rune", "color": AME, "color2": JADE, "size": 16, "duration": 0.7},
            {"kind": "decal", "anchor": "ground", "joint": "Racine", "offset": (0, 0, 0), "repere": "impact", "delay": 0.1, "texture": "rune", "color": SOMBRE, "size": 11, "duration": 2.0},
            {"kind": "orbit", "anchor": "caster", "joint": "Racine", "offset": (0, 1.4, 0), "repere": "appel", "texture": "orb", "color": AME, "color2": JADE, "size": 4.6, "duration": 1.4, "count": 6, "speed": 4},
            {"kind": "burst", "anchor": "caster", "joint": "Racine", "offset": (0, 0.6, 0), "repere": "appel", "texture": "smoke", "color": AME, "color2": SOMBRE, "size": 1.6, "duration": 1.0, "count": 14, "speed": 8},
            {"kind": "burst", "anchor": "caster", "joint": "Tete", "offset": (0, 1.9, 0), "repere": "appel", "texture": "orb", "color": AME, "color2": JADE, "size": 0.6, "duration": 1.0, "count": 10, "speed": 5},
        ]},
    "death_seigneur_a_ramure": {
        "layers": [
            {"kind": "burst", "anchor": "caster", "joint": "Cape1", "offset": (0, 0, 0), "delay": 0.9, "texture": "leaf", "color": SOMBRE, "color2": JADE, "size": 0.9, "duration": 1.3, "count": 26, "speed": 6},
            {"kind": "burst", "anchor": "caster", "joint": "Tete", "offset": (0, 1.8, 0), "delay": 1.9, "texture": "orb", "color": AME, "color2": JADE, "size": 0.8, "duration": 1.4, "count": 12, "speed": 5},
            {"kind": "shockwave", "anchor": "ground", "joint": "Poitrine", "offset": (0, 0, 0), "delay": 1.98, "texture": "smoke", "color": JADE, "size": 9, "duration": 0.6},
        ]},
    "aura_seigneur_a_ramure": {
        "layers": [
            {"kind": "aura", "anchor": "caster", "joint": "Tete", "offset": (0, 1.6, 0), "texture": "orb", "color": AME, "color2": JADE, "size": 0.35, "duration": 1.8, "count": 5, "speed": 1, "loop": True},
        ]},
}

THEME = "nature"
JEU = {"m1": "lame", "allure": "lourd", "cone": {"variante": "onde", "effet": "etourdit"}, "charge": {"variante": "ruee"}}
