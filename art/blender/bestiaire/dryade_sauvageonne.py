"""74 · DRYADE SAUVAGEONNE (rare). Fiche : assets_src/monstres/bestiaire/dryade_sauvageonne/fiche.md.

Archère mi-femme mi-arbrisseau : chevelure de saule en sept mèches, corsage de feuilles cousues, jupe de huit pétales, arc vivant plus
grand qu'elle, flèche-bourgeon lumineuse dont les quatre pétales s'ouvrent au tir.
Repère de modélisation : avant -Y, haut +Z, gauche du monstre +X. L'arc est dans la main gauche (+X)."""
import math

from mathutils import Matrix, Vector as V

from anatomie_b import meche
from marches_c_argile import Argile, fil_du_motif
from sculpture_b import courbe, hasard

ID = "dryade_sauvageonne"
MORPHOTYPE = "Bipede"
HAUTEUR = 6.0
TRIANGLES = 5400
RANG = "rare"

ARTICULATIONS_EN_PLUS = {
    "Arc": "MainG", "ArcHaut": "Arc", "ArcBas": "Arc", "CordeHaut": "ArcHaut", "CordeBas": "ArcBas",
    "Fleche": "MainD", "Petale1": "Fleche", "Petale2": "Fleche", "Petale3": "Fleche", "Petale4": "Fleche",
    "Cheveux1": "Tete", "Cheveux2G": "Tete", "Cheveux2D": "Tete",
}

MATIERES = {
    "peau": {"hex": "#D9B48A", "matiere": "peau", "force": 0.6, "arete": 0.12, "variation": 0.0},
    "peau_ombre": {"hex": "#BE946B", "matiere": "peau", "force": 0.6, "arete": 0.12, "variation": 0.0},
    "joue": {"hex": "#DCA483", "matiere": "peau", "force": 0.5, "arete": 0.12, "variation": 0.0},
    "ecorce": {"hex": "#7A5638", "matiere": "ecorce", "force": 0.7},
    "ecorce_sombre": {"hex": "#543A27", "matiere": "ecorce", "force": 0.7},
    "ecorce_claire": {"hex": "#9E7650", "matiere": "ecorce", "force": 0.7},
    "corsage": {"hex": "#2F5F36", "matiere": "feuille"},
    "feuille": {"hex": "#3F7D46", "matiere": "feuille"},
    "feuille_claire": {"hex": "#A8D05A", "matiere": "feuille"},
    "feuille_moyenne": {"hex": "#6BA24E", "matiere": "feuille"},
    "saule": {"hex": "#3F7D46", "matiere": "poil", "hex2": "#6FA64D"},
    "saule_ombre": {"hex": "#2E6038", "matiere": "poil"},
    "saule_clair": {"hex": "#7DB04F", "matiere": "poil"},
    "petale": {"hex": "#E86A8A", "matiere": "plume", "force": 0.6, "hex2": "#F0A3A9", "force2": 0.55},
    "petale_ombre": {"hex": "#C9547A", "matiere": "plume", "force": 0.6, "hex2": "#E07A92", "force2": 0.6},
    "couture": {"hex": "#E2CB92", "matiere": "tissu", "arete": 0.2},
    "sombre": {"hex": "#3A2A20", "matiere": "peau", "force": 0.2, "arete": 0.2},
    "blanc_oeil": {"hex": "#F3E6C4", "matiere": "peau", "force": 0.1, "arete": 0.0},
    "iris": {"hex": "#4E9A4A", "matiere": "peau", "force": 0.2, "arete": 0.0},
    "iris_clair": {"hex": "#A8D05A", "matiere": "peau", "force": 0.1, "arete": 0.0},
    "levre": {"hex": "#D0687A", "matiere": "peau", "force": 0.2, "arete": 0.3},
    "marque": {"hex": "#7FB04E", "matiere": "peau", "force": 0.3, "arete": 0.2},
    "lueur_seve": {"hex": "#FFF0C2", "matiere": "lueur"},
    "lueur_bourgeon": {"hex": "#E86A8A", "matiere": "lueur"},
}

Z = V((0, 0, 1))


def coude_de(a, b, l1, l2, pole):
    """Coude d'un bras de segments l1, l2 tendu de a à b, plié vers `pole`."""
    a, b = V(a), V(b)
    d = b - a
    L = min(d.length, (l1 + l2) * 0.999)
    d.normalize()
    x = (l1 * l1 - l2 * l2 + L * L) / (2 * L)
    h = math.sqrt(max(l1 * l1 - x * x, 0))
    p = V(pole)
    p = (p - d * p.dot(d)).normalized()
    return a + d * x + p * h


def lame(m, base, direction, normale, L, l, prof, roles, courbure=0.1, creux=0.2, ep=0.03, colle=None, h=0.03):
    """Feuille ou pétale : lame à nervure, fermée, deux faces. prof = [(t, demi-largeur 0..1)]. creux > 0 : bords rabattus vers le corps.
    roles = (rôle du dessus par tronçon..., rôle du dessous). colle = Argile sur laquelle la poser à la hauteur h."""
    b, d = V(base), V(direction).normalized()
    n = V(normale)
    n = (n - d * n.dot(d)).normalized()
    x = d.cross(n)

    def pt(t, u):
        q = b + d * (t * L) + x * (u * l) + n * (courbure * L * t * t - abs(u) * l * creux)
        if colle:
            q = colle.au_dessus(q, h, exact=t < 0.99)
        return q
    k = len(prof) - 1
    ner = [pt(t, 0) for t, _ in prof]
    nh, nb = [q + n * ep for q in ner], [q - n * ep * 0.8 for q in ner]
    faces = []
    for s in (1, -1):
        bord = [pt(t, s * w) for t, w in prof]
        for i in range(k):
            r = roles[min(int(i / k * (len(roles) - 1)), len(roles) - 2)]
            for A, q, rr in ((nh, 1, r), (nb, -1, roles[-1])):
                if i == k - 1:
                    tris = [[A[i], bord[i + 1], bord[i]]] + ([[A[i], A[i + 1], bord[i + 1]]] if prof[-1][1] > 0 else [])
                elif i == 0 and prof[0][1] == 0:
                    tris = [[A[0], A[1], bord[1]]]
                else:
                    tris = [[A[i], A[i + 1], bord[i + 1]], [A[i], bord[i + 1], bord[i]]]
                for t in tris:
                    v = (t[1] - t[0]).cross(t[2] - t[0])
                    faces.append((m._art, rr, t if v.dot(n) * q > 0 else list(reversed(t))))
    with fil_du_motif(m, ner, n, [w * l for _, w in prof]):
        m._verser(faces)


LANCEOLEE = [(0.0, 0.25), (0.25, 0.85), (0.5, 1.0), (0.78, 0.6), (1.0, 0.0)]
SAULE = [(0.0, 0.3), (0.35, 1.0), (1.0, 0.0)]


def fleur(m, c, n, r, coeur="couture"):
    """Fleur à cinq pétales, bombée, cœur clair."""
    c, n = V(c), V(n).normalized()
    x = n.orthogonal().normalized()
    y = n.cross(x)
    pts = []
    for k in range(10):
        t = k / 10 * math.tau
        q = r if k % 2 == 0 else r * 0.55
        pts.append(c + (x * math.cos(t) + y * math.sin(t)) * q + n * (0.25 * r if k % 2 == 0 else 0.0))
    m.dome("petale", pts, n, releve=0.05 * r, fond=0.3 * r, centre=c)
    m.loft([(c - n * r * 0.05, r * 0.26, r * 0.26), (c + n * r * 0.3, r * 0.18, r * 0.18)], coeur, n=5, debut="rien", fin="plat", cote=x)


# ------------------------------------------------------------------ corps
def peau_ton(f):
    if f.creux < 0.55 or f.n.z < -0.6:
        return "peau_ombre"
    return "peau"


def corps(m):
    m.pivot("Bassin", (0, 0.02, 2.4))
    m.pivot("Poitrine", (0, 0.03, 2.85))
    with m.art("Bassin"):
        a = Argile()
        a.oeuf((0, 0.03, 2.42), (0.36, 0.46, 0.35))
        a.oeuf((0.22, 0.1, 2.2), (0.3, 0.27, 0.3), k=0.15)
        a.verser(m, 60, "corsage", pas=0.05)
        # jupe : huit pétales qui se recouvrent, sépales verts à la taille
        prof = [(0.0, 0.3), (0.3, 0.74), (0.62, 1.0), (0.86, 0.86), (1.0, 0.36)]
        for rang in (0, 1):
            for k in range(4):
                t = math.radians(45 + 90 * k if rang == 0 else 90 * k) + 0.12
                o = V((math.cos(t), math.sin(t), 0))
                b = V((o.x * 0.38, 0.03 + o.y * 0.32, 2.72 + 0.05 * rang))
                L = 1.2 + 0.08 * hasard(k, rang) - 0.08 * rang
                lame(m, b, o * (0.34 + 0.12 * rang) - Z, o + Z * 0.35, L * (1.06 if rang == 0 else 0.94), 0.53 if rang == 0 else 0.5, prof, ("petale_ombre", "petale_ombre", "petale_ombre", "petale_ombre") if rang == 0 else ("petale", "petale", "petale", "petale_ombre"), courbure=0.3, creux=0.45, ep=0.045)
        for k in range(8):
            t = math.radians(45 * k + 22)
            o = V((math.cos(t), math.sin(t), 0))
            meche(m, "feuille" if k % 2 else "feuille_moyenne", V((o.x * 0.39, 0.03 + o.y * 0.33, 2.8)), o * 0.75 - Z, 0.5, 0.15, 0.05, leve=0.1, cote=(-o.y, o.x, 0), n=4)
    with m.art("Poitrine"):
        a = Argile()
        a.oeuf((0, 0.03, 3.5), (0.62, 0.45, 0.31))
        a.oeuf((0, 0.02, 2.85), (0.42, 0.33, 0.26), k=0.2)
        a.fuseau((0, 0.05, 3.98), (0.5, 0.03, 3.97), 0.19, 0.15, k=0.15)
        a.oeuf((0.19, -0.21, 3.55), (0.22, 0.21, 0.17), axe=(0, 0, 1), normale=(0.2, -1, 0), k=0.09)
        a.corde([(0.05, -0.2, 3.99), (0.28, -0.19, 4.04), (0.52, -0.06, 4.08)], 0.035, k=0.04)
        a.sillon([(0, 0.4, 3.95), (0, 0.33, 3.3), (0, 0.32, 2.8)], 0.05)

        def ton(f):                                                                 # tout le buste sous l'encolure est sous le corsage
            x = abs(f.p.x)
            bord = 3.62 + 0.1 * min(1, x / 0.2) if f.p.y < 0 else 3.5
            return "corsage" if f.p.z < bord else peau_ton(f)
        a.verser(m, 230, ton, pas=0.04, fil=[(0, 0, 4.2), (0, 0, 2.6)])
        # corsage : trois rangs de feuilles qui se chevauchent, pointes vers le bas
        for rang, (z, nb, L, l, dec) in enumerate(((2.98, 7, 0.5, 0.24, 0.5), (3.32, 8, 0.52, 0.24, 0.0), (3.66, 8, 0.55, 0.24, 0.5))):
            for k in range(nb):
                t = (k + dec) / nb * math.tau - math.pi / 2
                o = V((math.cos(t), math.sin(t), 0))
                zz = z + (0.05 * abs(o.x) if o.y < 0 else -0.1)
                b = V((o.x * 0.46, 0.03 + o.y * 0.36, zz))
                b = a.au_dessus(b, 0.05, exact=True)
                r = (("feuille", "feuille_moyenne"), ("feuille_moyenne", "feuille"), ("feuille", "feuille_claire"))[rang]
                lame(m, b, (0, 0, -1), o, L, l, LANCEOLEE, (r[0], r[1], "corsage") if (k + rang) % 2 else (r[0], r[0], "corsage"), courbure=0.05, creux=0.0, ep=0.025, colle=a, h=0.05)
        # points de couture sur le devant
        for z in (3.5, 3.28, 3.06, 2.86):
            for s in (1, -1):
                p = a.au_dessus((s * 0.07, -0.6, z - 0.05), 0.08, exact=True)
                q = a.au_dessus((-s * 0.07, -0.6, z + 0.05), 0.08, exact=True)
                m.loft([(p, 0.018, 0.018), (q, 0.018, 0.018)], "couture", n=3, debut="plat", fin="plat")
        carquois(m)
    return a


def carquois(m):
    """Carquois en écorce roulée, en travers du dos, trois bourgeons qui dépassent, sangle sur la poitrine."""
    bas, haut = V((0.2, 0.66, 2.62)), V((-0.2, 0.78, 4.12))
    d = (haut - bas).normalized()
    x = d.cross(V((0, 1, 0))).normalized()
    y = d.cross(x)
    m.loft([(bas, 0.17, 0.15), (bas.lerp(haut, 0.08), 0.2, 0.18), (bas.lerp(haut, 0.9), 0.24, 0.21), (haut, 0.27, 0.23)], lambda f: "ecorce_claire" if f.i == 2 else "ecorce", n=7, debut="plat", fin="plat", cote=x, bruit=0.05)
    m.loft([(haut + d * 0.005, 0.21, 0.175), (haut + d * 0.01, 0.2, 0.165)], "ecorce_sombre", n=7, debut="rien", fin="plat", cote=x)
    for t in (0.22, 0.74):                                                                  # liens de liane
        c = bas.lerp(haut, t)
        w = 0.205 + 0.04 * t
        m.loft([(c - d * 0.035, w + 0.02, w - 0.01), (c + d * 0.035, w + 0.025, w - 0.005)], "feuille_moyenne", n=7, debut="plat", fin="plat", cote=x)
    # lèvre d'écorce qui s'enroule
    m.loft([(bas + d * 0.12 + y * 0.19 + x * 0.05, 0.06, 0.05), (bas.lerp(haut, 0.55) + y * 0.225 + x * 0.05, 0.08, 0.06), (haut + d * 0.1 + y * 0.23 + x * 0.05, 0.06, 0.05)], "ecorce_claire", n=4, debut="plat", fin="plat", cote=x)
    for u, w, L in ((0.08, 0.02, 0.42), (-0.08, 0.05, 0.33), (0.0, -0.08, 0.5)):
        p = haut + x * u + y * w
        m.loft([(p - d * 0.05, 0.02, 0.02), (p + d * (L - 0.2), 0.02, 0.02)], "feuille", n=3, debut="rien", fin="rien")
        m.loft([(p + d * (L - 0.24), 0.045, 0.045), (p + d * (L - 0.12), 0.085, 0.085), (p + d * (L + 0.1), 0, 0)], lambda f: "feuille" if f.i == 0 else "petale", n=5, debut="plat", fin="pointe")


# ------------------------------------------------------------------ tête
OEIL, REGARD = V((0.265, -0.62, 4.98)), V((0.36, -0.95, 0.02))


def tete(m):
    m.pivot("Cou", (0, 0.05, 4.05))
    m.pivot("Tete", (0, 0.04, 4.42))
    with m.art("Cou"):
        m.loft([((0, 0.06, 3.98), 0.2, 0.17), ((0, 0.05, 4.15), 0.145, 0.14), ((0, 0.03, 4.55), 0.15, 0.15)], lambda f: "peau_ombre" if f.i else "peau", n=8, debut="rien", fin="rien")
    with m.art("Tete"):
        a = Argile()
        a.oeuf((0, 0.04, 5.08), (0.66, 0.63, 0.62))
        a.oeuf((0, -0.16, 4.78), (0.42, 0.47, 0.44), k=0.2)                                # joues et mâchoire
        a.oeuf((0, -0.38, 4.5), (0.15, 0.17, 0.14), k=0.16)                                # menton
        a.oeuf((0.27, -0.42, 4.74), (0.15, 0.17, 0.13), k=0.1)                             # pommettes
        a.oeuf((0, -0.44, 5.3), (0.24, 0.38, 0.16), k=0.15)                                # front
        a.creuse(OEIL + V((0.03, -0.08, 0.0)), (0.15, 0.2, 0.13), normale=REGARD, k=0.1)
        a.corde([(0, -0.6, 5.08), (0, -0.67, 4.87), (0, -0.735, 4.78)], [0.035, 0.05, 0.055], k=0.06)
        a.oeuf((0.045, -0.67, 4.755), (0.035, 0.045, 0.045), k=0.03)
        a.oeuf((0, -0.585, 4.6), (0.05, 0.13, 0.06), k=0.05)                               # relief de la bouche

        def ton(f):
            x = abs(f.p.x)
            if f.n.z < -0.55 and f.p.z < 4.6:
                return "peau_ombre"
            if f.p.y < -0.3 and 0.26 < x < 0.48 and 4.62 < f.p.z < 4.84:
                return "joue"
            return "peau"
        a.verser(m, 300, ton, pas=0.028, poids=lambda P: ((P[:, 1] < -0.35) & (P[:, 2] < 5.2)) * 0.85)
        with m.miroir():
            # oreille en feuille
            m.loft([((0.55, -0.02, 4.9), 0.09, 0.12), ((0.78, 0.08, 5.02), 0.055, 0.14), ((1.08, 0.24, 5.24), 0, 0)], lambda f: "peau" if f.i == 0 else "peau_ombre", n=5, debut="rien", fin="pointe", cote=(0.2, 1, 0))
            yeux(m, a)
            # marques vertes : trois traits de feuille sur la joue
            for z, x, L, l in ((4.77, 0.33, 0.24, 0.034), (4.69, 0.31, 0.2, 0.03), (4.62, 0.29, 0.14, 0.024)):
                pts = [(x, z), (x + L * 0.45, z + 0.035 + l), (x + L, z + 0.09), (x + L * 0.5, z + 0.03 - l)]
                P = [a.touche((px, -1.6, pz), (0, 1, 0)) for px, pz in pts]
                nn = sum((q[1] for q in P), V()).normalized()
                m.dome("marque", [q[0] + nn * 0.02 for q in P], nn, releve=0.012, fond=0.06)
        # bouche : sourire discret, lèvre du haut en arc
        def sur(x, z, h=0.014):
            q, n = a.touche((x, -1.6, z), (0, 1, 0))
            return q + n * h
        m.dome("levre", [sur(-0.12, 4.632), sur(-0.045, 4.645), sur(0, 4.636), sur(0.045, 4.645), sur(0.12, 4.632), sur(0.05, 4.603), sur(-0.05, 4.603)], (0, -1, 0.05), releve=0.014, fond=0.05)
        m.dome("levre", [sur(-0.085, 4.604), sur(0.085, 4.604), sur(0.045, 4.563), sur(-0.045, 4.563)], (0, -1, 0), releve=0.018, fond=0.05)
        m.loft([(sur(-0.155, 4.648, 0.006), 0, 0), (sur(-0.07, 4.612, 0.017), 0.009, 0.009), (sur(0.07, 4.612, 0.017), 0.009, 0.009), (sur(0.155, 4.648, 0.006), 0, 0)], "sombre", n=3, debut="pointe", fin="pointe", cote=(0, 0, 1))
    return a


def yeux(m, a):
    """Grand œil doux : cerne et cils sombres, blanc crème, iris vert à deux tons, pupille ronde, deux reflets, sourcil de feuille."""
    n = REGARD.normalized()
    ext = Z.cross(-n).normalized()
    if ext.x < 0:
        ext = -ext
    hau = n.cross(ext)
    if hau.z < 0:
        hau = -hau
    c, _ = a.touche(OEIL + n * 1.0, -n)
    c = c + n * 0.045

    def P(x, y, h=0.0):
        return c + ext * x + hau * y + n * h
    m.dome("sombre", [P(-0.16, -0.045), P(-0.115, 0.075), P(-0.01, 0.135), P(0.115, 0.118), P(0.215, 0.05), P(0.15, -0.075), P(0.04, -0.13), P(-0.085, -0.115)], n, fond=0.12)
    m.dome("blanc_oeil", [P(-0.138, -0.045, 0.012), P(-0.09, 0.05, 0.012), P(0.0, 0.088, 0.012), P(0.1, 0.07, 0.012), P(0.158, 0.012, 0.012), P(0.11, -0.082, 0.012), P(0.03, -0.112, 0.012), P(-0.07, -0.1, 0.012)], n, releve=0.012, fond=0.03)

    def rond(role, pts, h):
        m.dome(role, [P(x, y, h) for x, y in pts], n, fond=0.02)
    # l'iris est coupé en haut par la paupière : regard calme
    rond("iris", [(-0.094, 0.02), (-0.06, 0.07), (0.005, 0.088), (0.07, 0.076), (0.104, 0.02), (0.096, -0.05), (0.045, -0.104), (-0.03, -0.104), (-0.086, -0.05)], 0.034)
    rond("iris_clair", [(-0.068, -0.03), (0.005, -0.012), (0.08, -0.03), (0.04, -0.092), (-0.028, -0.092)], 0.04)
    rond("sombre", [(-0.042, 0.03), (0.005, 0.075), (0.054, 0.03), (0.046, -0.03), (0.005, -0.052), (-0.036, -0.03)], 0.047)
    rond("blanc_oeil", [(0.03, 0.022), (0.075, 0.018), (0.08, 0.06), (0.036, 0.066)], 0.058)
    rond("blanc_oeil", [(-0.05, -0.062), (-0.026, -0.066), (-0.026, -0.042), (-0.05, -0.038)], 0.05)
    # cils du coin externe
    for x, y, u, w in ((0.17, 0.07, 0.29, 0.13), (0.11, 0.11, 0.2, 0.19)):
        m.loft([(P(x, y, 0.0), 0.018, 0.028), (P(u, w, -0.02), 0, 0)], "sombre", n=4, debut="rien", fin="pointe")
    # sourcil fin, relevé : regard doux et curieux
    q = [a.touche(OEIL + ext * x + Z * z + n * 1.0, -n)[0] + n * 0.02 for x, z in ((-0.13, 0.25), (0.05, 0.285), (0.22, 0.215))]
    m.loft([(q[0], 0.022, 0.02), (q[1], 0.028, 0.024), (q[2], 0, 0)], "saule_ombre", n=4, debut="plat", fin="pointe", cote=(0, 0, 1))


def chevelure(m):
    """Sept mèches de saule étagées, asymétriques : frange balayée, deux mèches devant les épaules, quatre dans le dos."""
    m.pivot("Cheveux1", (0, 0.45, 5.15))
    m.pivot("Cheveux2G", (0.6, -0.05, 5.1))
    m.pivot("Cheveux2D", (-0.62, -0.05, 5.15))
    with m.art("Tete"):
        a = Argile(miroir=False)
        a.oeuf((0, 0.16, 5.2), (0.6, 0.71, 0.64), k=0.1)
        a.oeuf((-0.3, -0.2, 5.52), (0.42, 0.26, 0.2), axe=(1, 0.5, -0.25), normale=(0, -0.6, 1), k=0.1)
        a.muscle((0.18, -0.4, 5.66), (-0.62, -0.34, 5.2), 0.2, 0.13, (-0.2, -1, 0.5), k=0.05)              # frange balayée vers sa droite
        a.muscle((0.16, -0.42, 5.64), (0.6, -0.32, 5.25), 0.17, 0.11, (0.4, -1, 0.5), k=0.05)
        a.muscle((-0.1, -0.52, 5.62), (-0.42, -0.6, 5.24), 0.11, 0.08, (-0.2, -1, 0.3), k=0.04)
        a.oeuf((0, 0.36, 4.86), (0.52, 0.5, 0.36), k=0.15)                                                 # nuque
        a.creuse((0, -0.75, 4.9), (0.47, 0.42, 0.42), k=0.04)
        a.sillon([(0.17, -0.75, 5.6), (0.17, -0.2, 5.88)], 0.03, k=0.05)

        def ton(f):
            return "saule_ombre" if f.creux < 0.62 or f.n.z < -0.35 else "saule_clair" if f.n.z > 0.72 else "saule"
        a.verser(m, 130, ton, pas=0.04, fil=[(0, -0.5, 5.7), (0, 0.6, 5.3)])
        for x0, y0, x1, y1, z1, w, role in ((0.3, -0.05, 0.62, 0.5, 5.12, 0.17, "saule"), (0.1, 0.02, 0.22, 0.74, 5.15, 0.19, "saule_clair"), (-0.12, 0.0, -0.24, 0.72, 5.1, 0.19, "saule"),
                                            (-0.3, -0.08, -0.62, 0.46, 5.08, 0.18, "saule_clair"), (-0.2, -0.35, -0.72, 0.08, 5.15, 0.15, "saule")):      # mèches couchées sur le crâne
            p = [a.au_dessus((x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, 5.95 + (z1 - 5.95) * t * t), 0.03, exact=True) for t in (0, 0.45, 1)]
            nn = (p[1] - V((0, 0.1, 5.1))).normalized()
            m.loft([(p[0], 0.05, 0.03), (p[1], w, 0.055), (p[2], w * 0.5, 0.04)], role, n=4, debut="plat", fin="plat", cote=(p[2] - p[0]).cross(nn), haut=nn)
    # chaque mèche : (articulation, points, épaisseur, feuilles)
    meches = (
        ("Tete", [(0.2, -0.36, 5.72), (-0.28, -0.6, 5.55), (-0.62, -0.52, 5.12), (-0.72, -0.48, 4.6)], 0.13, 3),
        ("Cheveux2G", [(0.52, -0.16, 5.4), (0.74, -0.22, 4.95), (0.72, -0.3, 4.35), (0.66, -0.36, 3.65)], 0.15, 5),
        ("Cheveux2D", [(-0.5, -0.05, 5.42), (-0.82, -0.12, 4.95), (-0.88, -0.2, 4.2), (-0.8, -0.28, 3.1)], 0.18, 6),
        ("Cheveux1", [(0.4, 0.5, 5.35), (0.74, 0.54, 4.75), (0.82, 0.56, 4.05), (0.76, 0.62, 3.35)], 0.19, 5),
        ("Cheveux1", [(0.16, 0.65, 5.45), (0.36, 0.84, 4.8), (0.48, 0.88, 3.9), (0.42, 0.98, 2.95)], 0.19, 6),
        ("Cheveux1", [(-0.2, 0.62, 5.45), (-0.42, 0.84, 4.8), (-0.56, 0.88, 3.7), (-0.56, 1.0, 2.55)], 0.2, 7),
        ("Cheveux1", [(-0.46, 0.42, 5.35), (-0.8, 0.46, 4.7), (-0.94, 0.5, 3.95), (-0.98, 0.58, 3.0)], 0.2, 6),
    )
    for i, (art, pts, r, nb) in enumerate(meches):
        with m.art(art):
            k = len(pts)
            sec = [(p, r * w, r * w * 0.72) for p, w in zip(pts, (0.75, 1.0, 0.72, 0.0))]
            c = courbe(sec, 2)
            axe_ = V((pts[1][0], pts[1][1], 0)).normalized()
            m.loft(c, lambda f: "saule_ombre" if f.h < -0.3 else "saule", n=5, debut="rien", fin="pointe", cote=(-axe_.y, axe_.x, 0), haut=axe_, bruit=0.05)
            lg = [V(p) for p in pts]
            for q in range(nb):                                                          # feuilles de saule qui pendent en cascade
                t0 = 1.75 if i == 0 else 0.55
                t = t0 + (k - 1 - t0) * (q + 0.5) / nb
                j = min(int(t), k - 2)
                p = lg[j].lerp(lg[j + 1], t - j)
                s = 1 if q % 2 else -1
                lat = V((-axe_.y, axe_.x, 0)) * s
                rr = r * (1 - 0.25 * t)
                h = hasard(i, q)
                role = ("feuille_claire", "feuille_moyenne", "feuille")[(q + i) % 3]
                lame(m, p + lat * rr * 0.55 + axe_ * rr * 0.45, lat * (0.5 + 0.15 * h) + axe_ * 0.25 - Z, axe_ + lat * 0.4 + Z * 0.2, 0.52 + 0.08 * h, 0.095, SAULE, (role, role, "feuille"), courbure=-0.1, creux=0.2, ep=0.025)
    with m.art("Tete"):
        for c, n, r in (((0.44, -0.4, 5.5), (0.6, -0.75, 0.6), 0.19), ((0.62, -0.14, 5.42), (0.9, -0.35, 0.45), 0.145), ((0.36, -0.12, 5.74), (0.45, -0.3, 1), 0.13)):
            q = a.au_dessus(c, 0.03, exact=True)
            fleur(m, q, n, r)
        for d, L in (((0.7, -0.5, 0.1), 0.3), ((0.5, 0.2, 0.8), 0.28)):
            lame(m, a.au_dessus((0.5, -0.3, 5.55), 0.02, exact=True), d, (0.4, -0.7, 0.8), L, 0.08, SAULE, ("feuille_claire", "feuille_claire", "feuille"), ep=0.02)


# ------------------------------------------------------------------ arc, corde, flèche
POIGNEE = V((1.12, -1.36, 3.36))
VISEE = V((0.34, -1.0, 0.02)).normalized()                                                # direction de la flèche
HAUT_ARC = (Z - VISEE * Z.dot(VISEE)).normalized()
COTE_ARC = VISEE.cross(HAUT_ARC)
BANDE = 0.78                                                                              # de la poignée à la corde
DEMI = 2.55                                                                               # demi-hauteur de l'arc
ENCOCHE = POIGNEE - VISEE * BANDE


def arc_pt(av, h, c=0.0):
    """av : vers la cible, h : vers le haut, c : de côté."""
    return POIGNEE + VISEE * av + HAUT_ARC * h + COTE_ARC * c


def arc(m):
    m.pivot("Arc", POIGNEE)
    m.pivot("ArcHaut", arc_pt(0.0, 0.42))
    m.pivot("ArcBas", arc_pt(0.0, -0.42))
    m.pivot("CordeHaut", arc_pt(-BANDE, DEMI - 0.1))
    m.pivot("CordeBas", arc_pt(-BANDE, -DEMI + 0.1))
    bois = lambda f: "ecorce_claire" if f.h > 0.45 else "ecorce_sombre" if f.h < -0.5 else "ecorce"
    with m.art("Arc"):
        m.loft([(arc_pt(0.02, -0.55), 0.085, 0.1), (arc_pt(0.0, -0.36), 0.11, 0.13), (arc_pt(0, -0.22), 0.07, 0.085), (arc_pt(0, 0.22), 0.07, 0.085), (arc_pt(0, 0.36), 0.11, 0.13), (arc_pt(0.02, 0.55), 0.085, 0.1)],
               bois, n=6, debut="plat", fin="plat", cote=COTE_ARC, haut=VISEE, bruit=0.06)
        for h in (-0.26, 0.26):
            m.loft([(arc_pt(0, h - 0.05), 0.11, 0.12), (arc_pt(0, h + 0.05), 0.11, 0.12)], "feuille_claire", n=6, debut="plat", fin="plat", cote=COTE_ARC)
    for nom, s in (("ArcHaut", 1), ("ArcBas", -1)):
        with m.art(nom):
            L = [(0.02, 0.4, 0.0, 0.1), (0.16, 0.85, 0.04, 0.095), (0.12, 1.35, -0.02, 0.09), (-0.2, 1.85, 0.03, 0.08), (-0.62, 2.25, 0.0, 0.065), (-0.8, 2.5, 0.0, 0.05), (-0.62, 2.72, 0.0, 0.035), (-0.42, 2.74, 0, 0.0)]
            m.loft([(arc_pt(a_, h * s, c), r, r * 1.15) for a_, h, c, r in L], bois, n=6, debut="rien", fin="pointe", cote=COTE_ARC, haut=VISEE, bruit=0.09)
            # rameaux et feuilles
            for a_, h, c, da, dh, dc in ((0.16, 0.95, 0.04, 0.8, 0.5, 0.25), (0.02, 1.55, 0.0, 0.85, 0.35, -0.5), (-0.35, 2.02, 0.02, 0.9, 0.35, 0.4)):
                if s < 0 and h > 1.9:
                    continue
                p = arc_pt(a_, h * s, c)
                d = (VISEE * da + HAUT_ARC * dh * s + COTE_ARC * dc).normalized()
                m.loft([(p, 0.045, 0.045), (p + d * 0.2, 0.026, 0.026)], "ecorce", n=4, debut="rien", fin="plat")
                for q, (r, e) in enumerate((("feuille_claire", 0.55), ("feuille", -0.6), ("feuille_moyenne", 0.0))):
                    dd = (d + (HAUT_ARC * s * 0.7 + COTE_ARC * 0.3) * e).normalized()
                    lame(m, p + d * (0.1 + 0.05 * q), dd, COTE_ARC * (1 if dc >= 0 else -1) + HAUT_ARC * 0.3, 0.36, 0.1, SAULE, (r, r, "feuille"), courbure=0.12, ep=0.022)
        with m.art("Corde" + nom[3:]):
            m.loft([(arc_pt(-BANDE, (DEMI - 0.04) * s), 0.026, 0.026), (arc_pt(-BANDE, 1.2 * s), 0.02, 0.02), (arc_pt(-BANDE, -0.015 * s), 0.024, 0.024)], "lueur_seve", n=4, debut="plat", fin="plat")
            for h in (1.9, 0.9):                                                           # gouttes de sève
                m.loft([(arc_pt(-BANDE, h * s + 0.08), 0, 0), (arc_pt(-BANDE, h * s - 0.02), 0.045, 0.045), (arc_pt(-BANDE, h * s - 0.09), 0.02, 0.02)], "lueur_seve", n=5, debut="pointe", fin="plat")


BOUTON = 1.92                                                                             # base du bourgeon le long de la flèche


def fleche(m):
    m.pivot("Fleche", ENCOCHE)

    def f_(a_, h=0.0, c=0.0):
        return ENCOCHE + VISEE * a_ + HAUT_ARC * h + COTE_ARC * c
    with m.art("Fleche"):
        m.loft([(f_(-0.04), 0.03, 0.03), (f_(0.7, 0.012), 0.026, 0.026), (f_(1.4, -0.012), 0.026, 0.026), (f_(BOUTON), 0.035, 0.035)], lambda f: "ecorce_claire" if f.i == 1 else "ecorce", n=5, debut="plat", fin="plat")
        for k in range(3):                                                                # empennage de feuilles
            t = k / 3 * math.tau + math.pi / 2
            o = HAUT_ARC * math.sin(t) + COTE_ARC * math.cos(t)
            lame(m, f_(0.46) + o * 0.02, -VISEE + o * 0.42, VISEE.cross(o), 0.4, 0.085, SAULE, ("feuille_claire", "feuille_claire", "feuille"), ep=0.018, creux=0.0)
        m.loft([(f_(BOUTON - 0.12), 0.035, 0.035), (f_(BOUTON + 0.02), 0.125, 0.125), (f_(BOUTON + 0.07), 0.1, 0.1)], "feuille", n=6, debut="rien", fin="plat")
        for k in range(4):                                                                # sépales
            t = (k + 0.5) / 4 * math.tau
            o = HAUT_ARC * math.sin(t) + COTE_ARC * math.cos(t)
            lame(m, f_(BOUTON - 0.02) + o * 0.09, VISEE + o * 0.6, o - VISEE * 0.5, 0.26, 0.075, SAULE, ("feuille_moyenne", "feuille_claire", "feuille"), courbure=0.1, ep=0.02)
        m.loft([(f_(BOUTON + 0.02), 0.07, 0.07), (f_(BOUTON + 0.18), 0.12, 0.12), (f_(BOUTON + 0.34), 0.07, 0.07), (f_(BOUTON + 0.46), 0, 0)], "lueur_seve", n=6, debut="rien", fin="pointe")
    # quatre pétales charnus, fermés en bouton : chacun pivote sur sa base pour éclore
    for k in range(4):
        t = k / 4 * math.tau + math.pi / 4
        o = HAUT_ARC * math.sin(t) + COTE_ARC * math.cos(t)
        lat = VISEE.cross(o)
        m.pivot(f"Petale{k + 1}", f_(BOUTON + 0.03) + o * 0.09)
        with m.art(f"Petale{k + 1}"):
            ligne = [(0.0, 0.085, 0.07), (0.14, 0.165, 0.15), (0.32, 0.16, 0.155), (0.48, 0.085, 0.09), (0.6, 0.012, 0.0)]
            ext, inte = [], []
            for a_, h, l in ligne:
                b = f_(BOUTON + a_)
                ext.append([b + o * h + lat * 0, b + o * h * 0.62 + lat * l, b + o * h * 0.62 - lat * l])
                inte.append(b + o * max(h - 0.045, 0.0))
            faces = []

            def pose(t3, sens):
                v = (t3[1] - t3[0]).cross(t3[2] - t3[0])
                if v.length > 1e-8:
                    faces.append((m._art, "lueur_bourgeon", t3 if v.dot(sens) > 0 else list(reversed(t3))))
            for i in range(len(ligne) - 1):
                A, B = ext[i], ext[i + 1]
                for j in (1, 2):
                    q = lat if j == 1 else -lat
                    pose([A[0], B[0], B[j]], o + q * 0.5)
                    pose([A[0], B[j], A[j]], o + q * 0.5)
                    pose([inte[i], inte[i + 1], B[j]], -o)
                    pose([inte[i], B[j], A[j]], -o)
            pose([ext[0][0], ext[0][1], inte[0]], -VISEE)
            pose([ext[0][0], ext[0][2], inte[0]], -VISEE)
            m._verser(faces)


# ------------------------------------------------------------------ bras, mains, jambes
def bras(m, c, s, epaule, poignet, pole):
    e, p = V(epaule), V(poignet)
    k = coude_de(e, p, 0.86, 0.84, pole)
    m.pivot("Epaule" + c, e)
    m.pivot("Coude" + c, k)
    m.pivot("Main" + c, p)
    d1, d2 = (k - e).normalized(), (p - k).normalized()
    with m.art("Epaule" + c):
        m.loft([(e - d1 * 0.12, 0.1, 0.1), (e + d1 * 0.03, 0.165, 0.165), (e.lerp(k, 0.4), 0.125, 0.125), (k - d1 * 0.08, 0.1, 0.1), (k + d1 * 0.03, 0.098, 0.098)], peau_bras, n=7)
        # rameau qui s'enroule autour du bras
        u = d1.orthogonal().normalized()
        w = d1.cross(u)
        pts = [(e.lerp(k, 0.3 + 0.045 * q) + (u * math.cos(q * 1.05) + w * math.sin(q * 1.05)) * 0.135, 0.022, 0.022) for q in range(8)]
        m.loft(pts, "feuille", n=3, debut="plat", fin="plat", cote=d1, haut=u)
        q = pts[-1][0]
        lame(m, q, d1 * -0.3 + (q - e.lerp(k, 0.6)).normalized(), d1, 0.22, 0.07, SAULE, ("feuille_claire", "feuille_claire", "feuille"), ep=0.018)
    with m.art("Coude" + c):
        m.loft([(k - d2 * 0.02, 0.1, 0.1), (k.lerp(p, 0.25), 0.115, 0.115), (k.lerp(p, 0.75), 0.085, 0.085), (p + d2 * 0.02, 0.075, 0.075)], peau_bras, n=7)
        # brassard : cinq plaques d'écorce qui se chevauchent, deux liens
        u = d2.orthogonal().normalized()
        w = d2.cross(u)
        for q in range(5):
            t = q / 5 * math.tau
            o = u * math.cos(t) + w * math.sin(t)
            b = k.lerp(p, 0.95) + o * 0.095
            m.loft([(b, 0.055, 0.035), (k.lerp(p, 0.6) + o * 0.125, 0.09, 0.045), (k.lerp(p, 0.22 + 0.1 * (q % 2)) + o * 0.17, 0.0, 0.0)], "ecorce" if q % 2 else "ecorce_claire", n=4, debut="plat", fin="pointe", cote=d2.cross(o))
        for t in (0.55, 0.82):
            r = 0.165 - 0.035 * (t - 0.55) / 0.27
            m.loft([(k.lerp(p, t - 0.02), r, r), (k.lerp(p, t + 0.03), r * 0.97, r * 0.97)], "feuille_moyenne", n=6, debut="plat", fin="plat")
    return k


def peau_bras(f):
    return "peau_ombre" if f.h < -0.55 else "peau"


def main_arc(m, p):
    """Main gauche fermée sur la poignée de l'arc."""
    k = 0.155
    g = POIGNEE
    a = Argile(miroir=False)
    d = VISEE
    ext = COTE_ARC if COTE_ARC.x > 0 else -COTE_ARC
    a.fuseau(p, g - d * k * 0.75 + ext * k * 0.1, k * 0.45, k * 0.52)
    a.oeuf(g + ext * k * 0.35 - d * k * 0.45, (k * 0.62, k * 0.6, k * 0.3), HAUT_ARC, ext, k=0.04)
    R = 0.08 + k * 0.17
    for i in range(4):
        o = g + HAUT_ARC * k * (0.55 - 0.38 * i)
        pts = [o + ext * R * 1.15 - d * k * 0.3] + [o + (ext * math.cos(q) + d * math.sin(q)) * R for q in (0.4, 1.1, 1.9, 2.7)]
        a.corde(pts, [k * 0.19, k * 0.2, k * 0.19, k * 0.175, k * 0.15], k=0.006)
    o = g + HAUT_ARC * k * 0.75
    a.corde([g - d * k * 0.7 + HAUT_ARC * k * 0.2, o - ext * R - d * k * 0.1, o - ext * R * 0.9 + d * k * 0.55], [k * 0.24, k * 0.2, k * 0.15], k=0.015)
    a.verser(m, 135, peau_ton, pas=0.014)


def main_corde(m, p):
    """Main droite : trois doigts repliés sur la corde, index tendu le long de la flèche."""
    k = 0.155
    a = Argile(miroir=False)
    d = (ENCOCHE - p).normalized()
    haut = (HAUT_ARC - d * HAUT_ARC.dot(d)).normalized()
    dos = d.cross(haut)
    if dos.y > 0:
        dos = -dos
    a.fuseau(p - d * k * 0.2, p + d * k * 0.4, k * 0.42, k * 0.45)
    a.oeuf(p + d * k * 0.8, (k * 0.6, k * 0.55, k * 0.27), d, dos, k=0.03)
    for i in range(4):
        h = 0.52 - 0.36 * i
        b = p + d * k * 1.25 + haut * k * h
        bout = ENCOCHE + HAUT_ARC * k * (0.42 - 0.36 * i) + VISEE * k * 0.12
        mil = b.lerp(bout, 0.5) + dos * k * 0.28
        a.corde([b - d * k * 0.4, b + dos * k * 0.08, mil, bout, bout - dos * k * 0.32 - d * k * 0.25], [k * 0.2, k * 0.19, k * 0.18, k * 0.165, k * 0.13], k=0.006)
    a.corde([p + d * k * 0.3 + haut * k * 0.3, p + d * k * 1.0 + haut * k * 0.72 - dos * k * 0.3, ENCOCHE + HAUT_ARC * k * 0.35 - dos * k * 0.3], [k * 0.23, k * 0.19, k * 0.14], k=0.015)
    a.verser(m, 135, peau_ton, pas=0.014)


def jambe(m, c, s, hanche, genou, cheville, pointe):
    h, g, p = V(hanche), V(genou), V(cheville)
    m.pivot("Hanche" + c, h)
    m.pivot("Genou" + c, g)
    m.pivot("Pied" + c, p)
    d1, d2 = (g - h).normalized(), (p - g).normalized()
    with m.art("Hanche" + c):
        m.loft([(h - d1 * 0.15, 0.17, 0.17), (h.lerp(g, 0.25), 0.225, 0.225), (h.lerp(g, 0.7), 0.165, 0.17), (g, 0.13, 0.14), (g + d1 * 0.04, 0.12, 0.13)], lambda f: "peau_ombre" if f.i == 0 else "peau", n=7, bruit=0.02)
    with m.art("Genou" + c):
        m.loft([(g - d2 * 0.05, 0.125, 0.135), (g.lerp(p, 0.3) + V((0, 0.03, 0)), 0.15, 0.16), (g.lerp(p, 0.75), 0.1, 0.105), (p, 0.095, 0.1)], lambda f: "peau" if f.i == 0 else "ecorce" if f.c * s > -0.2 else "ecorce_sombre", n=7, bruit=0.04)
        # l'écorce monte sur le mollet en flammes
        for q in range(6):
            t = q / 6 * math.tau
            o = V((math.cos(t), math.sin(t), 0))
            hh = 0.12 + 0.16 * (q % 2)
            m.loft([(g.lerp(p, 0.95) + o * 0.085, 0.06, 0.035), (g.lerp(p, 0.5) + o * 0.135, 0.085, 0.045), (g.lerp(p, hh) + o * 0.16, 0, 0)], ("ecorce", "ecorce_claire")[q % 2], n=4, debut="rien", fin="pointe", cote=(-o.y, o.x, 0))
    with m.art("Pied" + c):
        d = V(pointe).normalized()
        lat = V((-d.y, d.x, 0))
        a = Argile(miroir=False)
        b = V((p.x, p.y, 0))
        a.fuseau(p + Z * 0.02, b + d * 0.1 + Z * 0.13, 0.1, 0.12, k=0.05)
        a.fuseau(b - d * 0.06 + Z * 0.12, b + d * 0.24 + Z * 0.09, 0.11, 0.1, k=0.05)
        for x, L, y in ((-0.14, 0.52, 0.12), (-0.02, 0.62, 0.02), (0.12, 0.5, -0.12)):                  # orteils-racines
            a.corde([b + d * 0.18 + lat * x * 0.5 + Z * 0.09, b + d * (0.18 + L * 0.55) + lat * (x * 1.2) + Z * 0.085, b + d * (0.12 + L) + lat * (x * 1.9 + y * 0.2) + Z * 0.03], [0.075, 0.055, 0.028], k=0.03)
        for x, y in ((0.3, -0.18), (-0.28, -0.2)):                                                       # racines du talon
            a.corde([b + Z * 0.1, b + lat * x * 0.6 + d * y * 0.7 + Z * 0.075, b + lat * x + d * (y * 1.6) + Z * 0.025], [0.08, 0.05, 0.025], k=0.03)
        a.verser(m, 112, lambda f: "ecorce_sombre" if f.creux < 0.6 or f.n.z < -0.2 else "ecorce_claire" if f.n.z > 0.7 else "ecorce", pas=0.02, fil=[b - d * 0.2, b + d * 0.6],
                 bouge=lambda q: V((q.x, q.y, max(q.z, 0.0))))


def modele(m):
    corps(m)
    tete(m)
    chevelure(m)
    arc(m)
    fleche(m)
    eg, ed = V((0.55, 0.03, 3.98)), V((-0.55, 0.03, 3.98))
    pg = POIGNEE - VISEE * 0.22 + V((-0.02, 0.0, -0.03))
    bras(m, "G", 1, eg, pg, (0.7, 0.5, -1))
    with m.art("MainG"):
        main_arc(m, pg)
    pd = ENCOCHE + V((-0.26, 0.06, -0.05))
    bras(m, "D", -1, ed, pd, (-0.7, -0.4, -0.9))
    with m.art("MainD"):
        main_corde(m, pd)
    jambe(m, "G", 1, (0.25, 0.02, 2.22), (0.38, -0.32, 1.28), (0.42, -0.22, 0.3), (0.25, -1, 0))
    jambe(m, "D", -1, (-0.25, 0.04, 2.22), (-0.36, 0.08, 1.27), (-0.5, 0.32, 0.3), (-0.55, -1, 0))
    for (_, role), bm in m.groupes.items():                                                 # la peau est douce, l'écorce et les feuilles restent taillées
        if role in ("peau", "peau_ombre", "joue"):
            for f in bm.faces:
                f.smooth = True
    m.pivot("Racine", (0, 0, 0))


CENTRE = (0.0, 0.05)
VUE = (-30, 8)
ANIMATIONS = {}
EFFETS = {}
THEME = "nature"
JEU = {"m1": "lame", "allure": "standard", "cone": {"variante": "jet", "effet": "saignement"}, "charge": {"variante": "bond"}}
