"""46 · Sylvanis, archidruide ancien (boss). Image : assets_src/monstres/bestiaire/archidruide_ancien/reference.jpg.
Avant -Y, gauche du monstre +X ; le bâton est dans sa main droite (-X)."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "archidruide_ancien", "Bipede", 13, 11500, "boss"
ARTICULATIONS_EN_PLUS = {}
MATIERES = {
    "ecorce": {"hex": "#8D6650", "matiere": "ecorce"},
    "ecorce_c": {"hex": "#A98268", "matiere": "ecorce"},
    "ecorce_s": {"hex": "#5C3F30", "matiere": "ecorce"},
    "barbe": {"hex": "#A5825C", "matiere": "poil"},
    "barbe_c": {"hex": "#BD9B70", "matiere": "poil"},
    "mousse": {"hex": "#4F7A35", "matiere": "mousse"},
    "feuille": {"hex": "#4CAF50", "matiere": "feuille"},
    "feuille_s": {"hex": "#35803C", "matiere": "feuille"},
    "pagne": {"hex": "#5E8B3A", "matiere": "feuille"},
    "sombre": {"hex": "#24160F", "matiere": "peau"},
    "ivoire": {"hex": "#EFFFE8", "matiere": "os"},
    "oeil": {"hex": "#9CFF8A", "matiere": "lueur"},
    "rune": {"hex": "#7BF59A", "matiere": "lueur"},
    "gemme": {"hex": "#A5F5B0", "matiere": "lueur"},
}
V3 = V


def feuilles(m, c, nb, r, L, graine=0, roles=("feuille", "feuille_s")):
    """Touffe de feuilles autour d'un point."""
    c = V(c)
    for k in range(nb):
        a = k * 2.4 + graine
        h = 1 - 2 * (k + 0.5) / nb
        o = V((math.cos(a) * math.sqrt(1 - h * h), math.sin(a) * math.sqrt(1 - h * h), h * 0.7 + 0.25))
        meche(m, roles[k % 2], c + o * r, o + V((0, 0, 0.1)), L, L * 0.36, L * 0.09, cote=(-o.y, o.x, 0.2), n=4)


def rune(m, centre, normale, t, sens=1):
    """Spirale carrée lumineuse posée à plat."""
    c, n = V(centre), V(normale).normalized()
    x = V((0, 0, 1)).cross(n).normalized()
    y = n.cross(x)
    pts = [(-0.9, -0.3), (0, -1), (0.95, -0.1), (0.05, 0.95), (-0.55, 0.3), (0, -0.25), (0.35, 0.1)]
    tube(m, "rune", [c + x * (u * t * sens) + y * (v * t) for u, v in pts], t * 0.17, n=4, debut="plat", fin="plat")


def plaque_bois(m, c, n, l, h, role="ecorce_c", ep=0.22, avec_rune=True, sens=1):
    """Écaille d'écorce en écusson, liseré sombre, rune au centre."""
    c, n = V(c), V(n).normalized()
    x = V((0, 0, 1)).cross(n).normalized()
    y = n.cross(x)
    contour = [(-1, 0.55), (-0.45, 1), (0.55, 0.95), (1, 0.45), (0.75, -0.45), (0, -1), (-0.8, -0.45)]
    m.plaque("ecorce_s", [c + x * (u * l * 1.14) + y * (v * h * 1.14) - n * ep * 0.3 for u, v in contour], ep, normale=n)
    m.plaque(role, [c + x * (u * l) + y * (v * h) for u, v in contour], ep, normale=n, releve=ep * 0.5)
    if avec_rune:
        rune(m, c + n * (ep * 1.15), n, min(l, h) * 0.5, sens)


def corps(m):
    m.pivot("Racine", (0, 0, 0))
    m.pivot("Bassin", (0, 0, 3.5))
    m.pivot("Poitrine", (0, 0, 4.3))
    m.pivot("Cou", (0, -0.25, 6.6))
    m.pivot("Tete", (0, -0.35, 6.85))
    with m.art("Bassin"):
        L(m, [((0, 0, 3.1), 0.95, 0.7), ((0, 0, 3.7), 1.12, 0.85), ((0, 0, 4.4), 0.9, 0.7)], "ecorce_s", n=10, haut=(0, 1, 0))
        for k in range(14):                                    # ceinture de feuilles
            a = k / 14 * math.tau
            o = V((math.cos(a), math.sin(a), 0))
            meche(m, "pagne" if k % 2 else "feuille_s", V((o.x * 1.08, o.y * 0.82, 4.05)), o * 0.25 + V((0, 0, -1)), 1.0, 0.33, 0.1, cote=(-o.y, o.x, 0))
        for x, lg, l in ((0, 1.9, 0.55), (-0.45, 1.25, 0.34), (0.45, 1.25, 0.34)):   # pans du pagne
            for s in (-1, 1):
                meche(m, "pagne", (x, s * 0.92, 3.9), (x * 0.1, s * 0.12, -1), lg, l, 0.11, cote=(1, 0, 0), n=6)
        m.bloc("ecorce", (0, -0.9, 4.1), (0.42, 0.18, 0.34), n=8)
        rune(m, (0, -1.11, 4.1), (0, -1, 0), 0.22)
    with m.art("Poitrine"):
        L(m, [((0, 0.05, 4.15), 0.85, 0.65), ((0, 0.0, 4.9), 1.15, 0.85), ((0, 0.0, 5.85), 1.85, 1.1), ((0, 0.1, 6.55), 1.7, 0.95), ((0, 0.15, 6.95), 0.8, 0.6)],
          lambda f: "ecorce" if f.i else "ecorce_s", n=12, haut=(0, 1, 0), bruit=0.04)
        with m.miroir():
            plaque_bois(m, (0.72, -1.02, 5.95), (0.22, -1, 0.08), 0.7, 0.55)
            # abdominaux de racines
            for i, z in enumerate((5.05, 4.62)):
                m.bloc("ecorce_c" if i == 0 else "ecorce", (0.34, -0.8 + 0.06 * i, z), (0.34, 0.2, 0.23), n=8, bruit=0.05)
            tube(m, "ecorce_s", [(1.0, -0.5, 4.2), (0.9, -0.82, 4.9), (1.35, -0.85, 5.45), (1.75, -0.45, 6.1)], [0.14, 0.17, 0.16, 0.1])
            tube(m, "ecorce_c", [(0.12, -1.05, 5.25), (0.5, -1.1, 5.4), (1.1, -1.0, 5.32), (1.6, -0.65, 5.55)], [0.09, 0.14, 0.13, 0.07])
        plaque_bois(m, (0, -1.08, 5.32), (0, -1, -0.05), 0.42, 0.48, "ecorce")
        # manteau de mousse dans le dos
        m.bloc("mousse", (0, 0.85, 6.25), (1.55, 0.6, 0.85), n=12, bruit=0.12, k=4)
        for rang, (z, nb, w) in enumerate(((6.7, 8, 1.55), (6.15, 9, 1.65), (5.55, 8, 1.35), (5.0, 6, 1.0))):
            for k in range(nb):
                x = -w + 2 * w * k / (nb - 1)
                meche(m, ("mousse", "feuille_s", "pagne")[(k + rang) % 3], (x, 1.3 - 0.12 * rang - 0.18 * (x / w) ** 2, z), (x * 0.15, 0.3, -1), 0.95, 0.27, 0.11, cote=(1, 0, 0))


def jambes(m):
    for c, s in (("G", 1), ("D", -1)):
        hanche, genou, cheville = (s * 0.72, 0.05, 3.5), (s * 1.12, -0.2, 2.0), (s * 1.35, -0.05, 0.6)
        jambe(m, c, hanche, genou, cheville, (0.64, 0.52, 0.5), ("ecorce", "ecorce", "ecorce_s"), (0.52, 1.15, 0.7), pointe=(s * 0.2, -1, 0))
        with m.art("Hanche" + c):
            tube(m, "ecorce_c", [(s * 0.45, -0.5, 3.5), (s * 1.05, -0.72, 2.85), (s * 1.0, -0.7, 2.1)], [0.14, 0.18, 0.09])
            tube(m, "ecorce_s", [(s * 1.25, -0.3, 3.4), (s * 1.6, -0.3, 2.6), (s * 1.45, -0.35, 2.0)], [0.12, 0.16, 0.08])
            m.bloc("mousse", (s * 1.2, -0.2, 3.0), (0.45, 0.55, 0.3), n=8, bruit=0.15)
        with m.art("Genou" + c):
            plaque_bois(m, (s * 1.13, -0.82, 1.95), (s * 0.15, -1, 0.15), 0.4, 0.46, "ecorce_c", avec_rune=False)
            for dx, dy in ((0.35, -0.3), (-0.3, -0.35), (0.45, 0.2), (-0.1, 0.45)):
                tube(m, "ecorce_c" if dy < 0 else "ecorce_s", [(s * (1.12 + dx * 0.4), -0.2 + dy, 2.0), (s * (1.3 + dx), -0.1 + dy * 1.25, 1.2), (s * (1.35 + dx * 1.5), -0.05 + dy * 1.7, 0.25)], [0.14, 0.2, 0.17])
            feuilles(m, (s * 1.2, -0.6, 2.35), 6, 0.2, 0.45, s, ("mousse", "pagne"))
        with m.art("Pied" + c):
            for a in (-1.15, -0.5, 0.15, 0.85, 1.8, -2.2):      # racines-orteils
                d = V((math.sin(a) * 1.0 + s * 0.15, -math.cos(a), 0))
                b = V((s * 1.35, -0.1, 0.6))
                tube(m, "ecorce", [b + d * 0.2, b + d * 0.75 + V((0, 0, -0.2)), b + d * 1.25 + V((0, 0, -0.48)), b + d * 1.6 + V((0, 0, -0.56))], [0.3, 0.23, 0.14, 0.03], n=6)


def bras_tout(m):
    for c, s in (("G", 1), ("D", -1)):
        ep = (s * 1.85, 0.05, 6.25)
        co = (s * 2.55, 0.0, 4.9) if s > 0 else (-2.65, -0.15, 5.0)
        po = (s * 2.85, -0.35, 3.55) if s > 0 else (-2.9, -1.15, 4.65)
        bras(m, c, ep, co, po, (0.55, 0.42, 0.55), ("ecorce", "ecorce_c"))
        with m.art("Epaule" + c):
            plaque_bois(m, (s * 2.2, -0.62, 6.55), (s * 0.45, -1, 0.35), 0.72, 0.62, sens=s)
            m.bloc("ecorce", (s * 2.1, 0.1, 6.75), (0.82, 0.72, 0.52), n=10, bruit=0.06)
            plaque_bois(m, (s * 2.35, 0.1, 7.25), (s * 0.45, -0.1, 1), 0.62, 0.55, "ecorce_c", sens=s)
            plaque_bois(m, (s * 2.75, 0.0, 6.4), (s, -0.25, 0.2), 0.55, 0.5, "ecorce", avec_rune=False)
            for dx, dz in ((0.0, 0.0), (0.45, -0.25), (-0.4, 0.1)):
                m.corne("ecorce_s", [(s * (2.45 + dx), 0.45, 6.95 + dz), (s * (2.75 + dx), 0.6, 7.35 + dz), (s * (2.95 + dx), 0.55, 7.8 + dz)], 0.18)
            feuilles(m, (s * 2.3, 0.7, 6.8), 10, 0.35, 0.6, s)
            m.bloc("mousse", (s * 1.95, 0.55, 6.85), (0.6, 0.45, 0.35), n=8, bruit=0.15)
        with m.art("Coude" + c):
            k, p = V(co), V(po)
            d = (p - k).normalized()
            L(m, [(k.lerp(p, 0.18), 0.5, 0.5), (k.lerp(p, 0.5), 0.67, 0.67), (k.lerp(p, 0.92), 0.6, 0.6)], "ecorce", n=9, debut="plat", fin="plat", bruit=0.05, cote=d.orthogonal())
            for t, r in ((0.2, 0.55), (0.9, 0.64)):
                L(m, [(k.lerp(p, t - 0.05), r, r), (k.lerp(p, t + 0.06), r * 1.06, r * 1.06)], "ecorce_s", n=9, debut="plat", fin="plat", cote=d.orthogonal())
            n = V((s * 0.45, -1, 0))
            n = (n - d * n.dot(d)).normalized()
            plaque_bois(m, k.lerp(p, 0.55) + n * 0.68, n, 0.34, 0.45, "ecorce_c", sens=s)
            for a in range(5):
                o = d.orthogonal().normalized()
                o.rotate(__import__("mathutils").Quaternion(d, a * math.tau / 5 + 0.6))
                meche(m, "ecorce_c" if a % 2 else "ecorce_s", k.lerp(p, 0.3) + o * 0.55, d + o * 0.25, 0.95, 0.24, 0.12, cote=d.cross(o))
            feuilles(m, k + V((s * 0.3, 0.3, 0)), 6, 0.2, 0.45, s * 2, ("mousse", "pagne"))
    # main gauche : grands doigts de bois
    with m.art("MainG"):
        main_ouverte(m, "ecorce", (2.85, -0.35, 3.55), (0.05, -0.2, -1), (1, -0.15, 0), 0.62, ongles="ecorce_s", ecart=0.6, plie=0.3)
    with m.art("MainD"):
        baton(m)


def baton(m):
    x, y = -2.95, -1.45
    poing(m, "ecorce", (x, y, 4.62), (0, 0, 1), (-0.05, -0.3, 0), 0.55)
    L(m, [((-2.9, -1.15, 4.65), 0.45, 0.45), ((x + 0.05, y + 0.12, 4.62), 0.36, 0.36)], "ecorce", n=7, cote=(1, 0, 0))
    tube(m, "ecorce_s", [(x + 0.2, y, 0.05), (x - 0.02, y - 0.05, 1.6), (x + 0.06, y, 3.2), (x, y, 4.6), (x - 0.1, y, 6.0), (x + 0.02, y, 7.2), (x, y, 7.75)], [0.13, 0.17, 0.19, 0.21, 0.19, 0.22, 0.3], n=7)
    tube(m, "ecorce_c", [(x + 0.17, y - 0.1, 2.2), (x - 0.2, y - 0.1, 3.0), (x + 0.1, y + 0.2, 3.8), (x + 0.2, y - 0.12, 5.3), (x - 0.25, y - 0.1, 6.2), (x, y - 0.22, 7.0)], 0.08, n=5)
    # fourche en crochet autour de la gemme
    tube(m, "ecorce", [(x, y, 7.6), (x - 0.62, y, 7.95), (x - 0.82, y, 8.7), (x - 0.55, y, 9.45), (x + 0.05, y, 9.75), (x + 0.45, y, 9.5)], [0.27, 0.23, 0.2, 0.17, 0.12, 0.04], n=7)
    tube(m, "ecorce", [(x, y, 7.6), (x + 0.55, y, 8.0), (x + 0.68, y, 8.55), (x + 0.5, y, 8.95)], [0.24, 0.17, 0.12, 0.03], n=6)
    for h, r in ((8.0, 0.02), (8.3, 0.34), (9.0, 0.34), (9.35, 0.0)):
        pass
    revolution(m, "gemme", [(0.0, 7.95), (0.38, 8.35), (0.38, 8.95), (0.0, 9.4)], n=6, centre=(x, y, 0))
    feuilles(m, (x - 0.75, y, 8.3), 7, 0.12, 0.45, 1)
    feuilles(m, (x + 0.25, y, 7.7), 5, 0.15, 0.4, 2)


def tete(m):
    with m.art("Cou"):
        L(m, [((0, -0.1, 6.55), 0.75, 0.6), ((0, -0.35, 7.0), 0.55, 0.5)], "ecorce_s", n=9, haut=(0, 1, 0))
    with m.art("Tete"):
        L(m, [((0, -0.5, 6.75), 0.6, 0.55), ((0, -0.6, 7.3), 0.93, 0.8), ((0, -0.55, 7.95), 0.86, 0.76), ((0, -0.45, 8.4), 0.55, 0.5)], "ecorce", n=12, haut=(0, 1, 0))
        with m.miroir():
            m.oeil((0.38, -1.42, 7.62), (0.2, -1, 0), 0.26, 0.21, incl=0.3, iris="oeil", pupille="ivoire", reflet="ivoire")
            tube(m, "ecorce_c", [(0.06, -1.48, 7.72), (0.4, -1.55, 7.96), (0.82, -1.22, 8.12), (1.05, -0.9, 8.4)], [0.17, 0.2, 0.15, 0.03])   # sourcils froncés
            m.corne("ecorce", [(0.82, -0.55, 7.45), (1.35, -0.4, 7.75), (1.8, -0.2, 8.2)], 0.28, plat=0.5)    # oreilles
            m.bloc("ecorce_c", (0.5, -1.2, 7.25), (0.3, 0.22, 0.2), n=8)
            # moustache
            tube(m, "barbe_c", [(0.05, -1.62, 7.2), (0.45, -1.62, 7.05), (0.75, -1.45, 6.6), (0.98, -1.3, 6.35)], [0.14, 0.19, 0.13, 0.02])
        L(m, [((0, -1.3, 7.85), 0.14, 0.1), ((0, -1.62, 7.38), 0.21, 0.16), ((0, -1.5, 7.2), 0.14, 0.09)], "ecorce_c", n=7, haut=(0, 1, 0))
        # barbe : bloc puis rangs de mèches
        L(m, [((0, -1.0, 7.0), 0.72, 0.42), ((0, -1.22, 6.35), 0.68, 0.38), ((0, -1.3, 5.6), 0.3, 0.2)], "barbe", n=10, haut=(0, 1, 0))
        for rang, (z, nb, w, lg) in enumerate(((7.0, 6, 0.75, 0.85), (6.6, 5, 0.65, 0.95), (6.15, 4, 0.42, 0.95))):
            for k in range(nb):
                x = -w + 2 * w * k / (nb - 1)
                meche(m, "barbe_c" if (k + rang) % 2 else "barbe", (x, -1.5 - 0.04 * rang + 0.3 * (x / w) ** 2 * (1 - rang * 0.2), z), (x * 0.18, -0.08, -1), lg, 0.21, 0.11, cote=(1, 0, 0))
        meche(m, "barbe_c", (0, -1.6, 5.9), (0, 0, -1), 0.95, 0.24, 0.12, cote=(1, 0, 0))
        for k in range(9):                                     # chevelure d'écorce hérissée
            a = -1.2 + 0.3 * k
            meche(m, "ecorce_c" if k % 2 else "ecorce_s", (math.sin(a) * 0.7, -1.0 + 0.2 * abs(a), 7.95 + 0.4 * math.cos(a)), (math.sin(a) * 0.8, -0.05, 0.6 + 0.6 * math.cos(a)), 0.75, 0.2, 0.12)
        # ramures
        for s in (1, -1):
            tronc = [(s * 0.45, -0.45, 8.3), (s * 1.15, -0.3, 8.8), (s * 2.0, -0.2, 9.2), (s * 2.7, -0.2, 9.95)]
            tube(m, "ecorce", tronc, [0.34, 0.27, 0.2, 0.05], n=7)
            for pts, r in (([(s * 0.95, -0.35, 8.7), (s * 0.8, -0.35, 9.45), (s * 1.0, -0.4, 10.05)], 0.19),
                           ([(s * 1.55, -0.25, 9.0), (s * 1.55, -0.25, 9.65), (s * 1.9, -0.25, 10.15)], 0.16),
                           ([(s * 2.05, -0.2, 9.22), (s * 2.75, -0.25, 9.3), (s * 3.3, -0.25, 9.65)], 0.15),
                           ([(s * 2.45, -0.2, 9.65), (s * 2.35, -0.2, 10.1), (s * 2.5, -0.2, 10.4)], 0.1)):
                tube(m, "ecorce", pts, [r, r * 0.65, 0.03], n=6)
            for i, c in enumerate(((1.0, -0.4, 10.0), (1.9, -0.25, 10.15), (2.7, -0.2, 9.95), (3.3, -0.25, 9.65), (2.45, -0.2, 10.35), (1.3, -0.2, 9.3), (2.4, -0.1, 9.2), (0.75, -0.3, 9.2))):
                feuilles(m, (s * c[0], c[1], c[2]), 6, 0.1, 0.46, i * 1.3 + s)


def modele(m):
    corps(m)
    jambes(m)
    bras_tout(m)
    tete(m)


THEME = "nature"
JEU = {"m1": "lame", "allure": "lourd", "cone": {"variante": "onde", "effet": "etourdit"}, "charge": {"variante": "ruee"}}
