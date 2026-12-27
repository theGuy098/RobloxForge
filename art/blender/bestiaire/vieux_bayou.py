"""12 · Vieux Bayou (boss) : crocodile long et bas portant une cabane sur pilotis. Image : assets_src/monstres/bestiaire/vieux_bayou/reference.jpg.
Avant -Y, gauche du monstre +X."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "vieux_bayou", "Quadrupede", 8, 9000, "boss"
ARTICULATIONS_EN_PLUS = {}
MATIERES = {
    "dos": {"hex": "#4F6B3A", "matiere": "ecaille"},
    "dos_c": {"hex": "#87995A", "matiere": "ecaille"},
    "ecaille_s": {"hex": "#3C5230", "matiere": "ecaille"},
    "ventre": {"hex": "#D8C98F", "matiere": "ecaille"},
    "bois": {"hex": "#8A613F", "matiere": "bois"},
    "bois_s": {"hex": "#6B4B32", "matiere": "bois"},
    "chaume": {"hex": "#D2B45C", "matiere": "poil"},
    "chaume_c": {"hex": "#E2C876", "matiere": "poil"},
    "metal": {"hex": "#39403C", "matiere": "metal"},
    "fumee": {"hex": "#B9C2CC", "matiere": "tissu"},
    "mousse": {"hex": "#5E7A34", "matiere": "mousse"},
    "sombre": {"hex": "#232B25", "matiere": "peau"},
    "bouche": {"hex": "#8C3B3B", "matiere": "peau"},
    "ivoire": {"hex": "#F2E9CC", "matiere": "os"},
    "oeil": {"hex": "#FFC22E", "matiere": "lueur"},
    "lanterne": {"hex": "#FF9D2E", "matiere": "lueur"},
}


def planche(m, role, c, t):
    """Planche à 12 triangles (la boîte biseautée coûte le quadruple)."""
    x, y, z = c
    a, b, h = (q / 2 for q in t)
    m.plaque(role, [(x - a, y - b, z), (x + a, y - b, z), (x + a, y + b, z), (x - a, y + b, z)], 2 * h, normale=(0, 0, 1))


def peau(f):
    return "ventre" if f.h < -0.35 else "dos"


def scute(m, p, h, l, role="ecaille_s", d=(0, 0.35, 1)):
    m.corne(role, [(p[0], p[1], p[2] - 0.08), (p[0], p[1] + h * 0.25, p[2] + h * 0.6), (p[0], p[1] + h * 0.55, p[2] + h)], l, n=4, plat=1.0)


def corps(m):
    m.pivot("Racine", (0, 0, 0))
    m.pivot("Bassin", (0, 1.6, 1.9))
    m.pivot("Colonne", (0, 0.2, 2.0))
    m.pivot("Poitrine", (0, -1.1, 2.0))
    m.pivot("Cou", (0, -2.6, 2.1))
    m.pivot("Tete", (0, -3.3, 2.2))
    m.pivot("Machoire", (0, -3.5, 1.7))
    m.pivot("Queue1", (0, 3.0, 1.7))
    m.pivot("Queue2", (0, 5.2, 1.2))
    with m.art("Bassin"):
        L(m, [((0, 3.3, 1.65), 1.15, 0.8), ((0, 2.0, 1.85), 1.85, 1.15), ((0, 1.3, 1.9), 1.98, 1.21)], peau, n=12, debut="plat", fin="rien", bruit=0.03)
    with m.art("Colonne"):
        L(m, [((0, 1.3, 1.9), 1.98, 1.21), ((0, 0.3, 1.95), 2.05, 1.25)], peau, n=12, debut="rien", fin="rien")
    with m.art("Poitrine"):
        L(m, [((0, 0.3, 1.95), 2.05, 1.25), ((0, 0.6, 1.95), 2.05, 1.25), ((0, -0.8, 1.95), 1.95, 1.2), ((0, -2.0, 1.95), 1.5, 1.0), ((0, -2.7, 2.05), 1.15, 0.8)], peau, n=12, debut="rien", fin="rond", bruit=0.03)
    with m.art("Cou"):
        L(m, [((0, -2.4, 2.05), 1.2, 0.82), ((0, -3.45, 2.2), 1.12, 0.75)], peau, n=12, debut="rien", fin="rien")
    # plaques du dos et flancs
    for i, y in enumerate((-2.5, -1.9, -1.25, -0.55, 0.15, 0.85, 1.55, 2.25, 2.9)):
        art = "Poitrine" if y < 0.3 else "Colonne" if y < 1.3 else "Bassin"
        k = 1 - 0.3 * (abs(y - 0.2) / 3.0) ** 2
        with m.art(art):
            for x, h in ((0.0, 0.3), (0.55, 0.42), (1.1, 0.34), (1.6, 0.24)):
                for s in ((1,) if x == 0 else (1, -1)):
                    z = 1.95 + 1.18 * k * math.sqrt(max(0, 1 - (x / (2.05 * k)) ** 2))
                    scute(m, (s * x * k, y, z), h, 0.24, "ecaille_s" if x else "dos_c")
            for s in (1, -1):
                m.bloc("dos_c", (s * 1.95 * k, y, 1.85), (0.17, 0.32, 0.28), n=5, k=1)
            # ventre segmenté
            m.bloc("ventre", (0, y, 2.0 - 1.15 * k), (1.35 * k, 0.3, 0.18), n=6, k=1)
    for art, secs in (("Queue1", [((0, 3.15, 1.65), 1.2, 0.82), ((0, 4.2, 1.42), 0.92, 0.7), ((0.15, 5.3, 1.15), 0.68, 0.56)]),
                      ("Queue2", [((0.15, 5.2, 1.15), 0.68, 0.56), ((0.5, 6.4, 0.85), 0.45, 0.42), ((1.1, 7.4, 0.68), 0.27, 0.28), ((2.0, 7.95, 0.66), 0.03, 0.05)])):
        with m.art(art):
            L(m, secs, peau, n=10, debut="rond", fin="rond" if art == "Queue1" else "pointe", bruit=0.03)
            for a, b in zip(secs, secs[1:]):
                for t in (0.12, 0.45, 0.78):
                    p = V(a[0]).lerp(V(b[0]), t)
                    w, h = a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t
                    for s in (1, -1):
                        scute(m, (p.x + s * w * 0.45, p.y, p.z + h * 0.85), max(0.14, h * 0.55), max(0.08, w * 0.22))
                    m.bloc("dos_c", (p.x, p.y, p.z + h * 0.9), (w * 0.3, 0.22, h * 0.18), n=5, k=1)


def tete(m):
    with m.art("Tete"):
        L(m, [((0, -3.1, 2.25), 1.15, 0.72), ((0, -4.0, 2.25), 1.25, 0.66), ((0, -4.7, 2.05), 0.82, 0.42), ((0, -5.8, 1.93), 0.62, 0.34), ((0, -6.6, 1.95), 0.7, 0.36), ((0, -7.0, 1.93), 0.5, 0.26)],
          lambda f: "ventre" if f.h < -0.45 and f.t < 0.9 else "dos", n=12, exposant=0.85, bruit=0.02)
        L(m, [((0, -3.5, 1.7), 0.95, 0.12), ((0, -6.7, 1.68), 0.48, 0.08)], "bouche", n=8, debut="plat", fin="plat")
        with m.miroir():
            m.bloc("dos", (0.68, -3.9, 2.88), (0.42, 0.52, 0.36), n=10)                 # orbites surélevées
            m.oeil((0.8, -4.34, 2.98), (0.4, -1, 0.12), 0.27, 0.2, incl=0.2, iris="oeil", pupille="sombre")
            m.corne("ecaille_s", [(0.35, -4.45, 3.1), (0.75, -4.2, 3.34), (1.05, -3.6, 3.22)], 0.24)
            m.bloc("dos_c", (0.28, -6.72, 2.32), (0.2, 0.24, 0.17), n=8)                    # narines
            m.bloc("sombre", (0.3, -6.88, 2.4), (0.08, 0.09, 0.05), n=6)
            for i, y in enumerate((-4.35, -4.75, -5.15, -5.55, -5.95, -6.35, -6.75)):
                t = (-y - 4.35) / 2.4
                x = 0.92 - 0.38 * min(1, t * 1.7) + (0.08 if i > 4 else 0)
                m.crocs("ivoire", [(x, y, 1.76)], (0.15, 0, -1), 0.36 if i % 2 else 0.24, 0.11)
            for y, z in ((-4.9, 2.42), (-5.4, 2.3), (-5.9, 2.27)):
                scute(m, (0.22, y, z), 0.16, 0.14, "dos_c")
            for y in (-3.3, -3.65):
                scute(m, (0.7, y, 2.82), 0.28, 0.2)
        m.crocs("ivoire", [(0.22, -6.98, 1.82), (-0.22, -6.98, 1.82)], (0, -0.15, -1), 0.3, 0.1)
    with m.art("Machoire"):
        L(m, [((0, -3.2, 1.55), 1.0, 0.36), ((0, -4.4, 1.4), 0.98, 0.3), ((0, -5.6, 1.34), 0.62, 0.24), ((0, -6.55, 1.38), 0.6, 0.24), ((0, -6.9, 1.4), 0.36, 0.17)],
          lambda f: "dos" if f.h > 0.45 else "ventre", n=12, exposant=0.85)
        with m.miroir():
            for i, y in enumerate((-4.55, -4.95, -5.35, -5.75, -6.15, -6.55)):
                x = 0.9 - 0.36 * min(1, i / 3)
                m.crocs("ivoire", [(x, y, 1.55)], (0.1, 0, 1), 0.3 if i % 2 == 0 else 0.2, 0.09)


def pattes(m):
    jambe_avant(m, (1.55, -1.55, 1.75), (2.55, -1.3, 1.15), (2.65, -2.05, 0.45), (0.55, 0.42, 0.34), ("dos", "dos", "dos_c"), (0.55, 1.05, 0.5, 0.4, 4))
    jambe_arriere(m, (1.6, 1.9, 1.75), (2.55, 1.4, 1.15), (2.65, 2.35, 0.75), (2.7, 2.0, 0.4), (0.7, 0.45, 0.36, 0.3), ("dos", "dos", "dos_c"), (0.55, 1.05, 0.5, 0.4, 4))
    with m.miroir():
        for art, c in (("EpauleAvG", (2.15, -1.4, 1.72)), ("HancheArG", (2.2, 1.65, 1.75))):
            with m.art(art):
                for dy, dz in ((-0.25, 0.0), (0.15, 0.1), (0.45, -0.15)):
                    scute(m, (c[0], c[1] + dy, c[2] + dz), 0.26, 0.17, "dos_c")


def lanterne(m, x, y, z):
    tube(m, "metal", [(x, y, z + 0.95), (x, y, z + 0.45)], 0.035, n=4)
    boite(m, "lanterne", (x, y, z), (0.42, 0.42, 0.52))
    for dx in (-0.23, 0.23):
        for dy in (-0.23, 0.23):
            boite(m, "metal", (x + dx, y + dy, z), (0.08, 0.08, 0.6))
    revolution(m, "metal", [(0.0, -0.4), (0.34, -0.33), (0.34, -0.27), (0.0, -0.27)], n=4, centre=(x, y, z))
    revolution(m, "metal", [(0.0, 0.27), (0.4, 0.29), (0.16, 0.5), (0.0, 0.55)], n=4, centre=(x, y, z))


def fenetre(m, c, n):
    c, n = V(c), V(n)
    t = (lambda w, p, h: (p, w, h)) if abs(n.x) > 0.5 else (lambda w, p, h: (w, p, h))
    planche(m, "bois_s", c, t(0.95, 0.1, 0.95))
    planche(m, "lanterne", c + n * 0.07, t(0.7, 0.06, 0.7))
    planche(m, "bois_s", c + n * 0.12, t(0.1, 0.05, 0.72))
    planche(m, "bois_s", c + n * 0.12, t(0.72, 0.05, 0.1))


def cabane(m):
    y0 = 0.35
    with m.art("Poitrine"):
        for sx in (-1.35, 1.35):
            for sy in (-1.25, 1.35):
                tube(m, "bois_s", [(sx * 1.05, y0 + sy, 2.4), (sx, y0 + sy, 4.15)], 0.19, n=6)
                for z in (3.45, 3.62):
                    revolution(m, "chaume", [(0.0, -0.06), (0.25, -0.05), (0.25, 0.05), (0.0, 0.06)], n=7, centre=(sx, y0 + sy, z))
        for sx in (-1.35, 1.35):
            tube(m, "bois", [(sx, y0 - 1.2, 3.2), (sx, y0 + 1.3, 3.95)], 0.09, n=4)
            tube(m, "bois", [(sx, y0 + 1.3, 3.2), (sx, y0 - 1.2, 3.95)], 0.09, n=4)
        for k in range(10):                                              # plancher
            planche(m, "bois" if k % 2 else "bois_s", (-1.62 + 0.36 * k, y0 - 0.12, 4.2), (0.33, 3.45, 0.18))
        # murs de planches
        L(m, [((0, y0, 4.25), 1.28, 1.2), ((0, y0, 6.05), 1.28, 1.2)], "bois_s", n=4, debut="plat", fin="plat", phase=0.5, exposant=0.05, cote=(1, 0, 0), haut=(0, 1, 0))
        for k in range(8):
            u = -1.09 + 0.312 * k
            for s in (-1, 1):
                planche(m, "bois" if k % 3 else "bois_s", (u, y0 + s * 1.23, 5.15), (0.29, 0.1, 1.8))
                planche(m, "bois" if k % 3 != 1 else "bois_s", (s * 1.31, y0 + u * 0.93, 5.15), (0.1, 0.27, 1.8))
        for sx in (-1.3, 1.3):
            for sy in (-1.22, 1.22):
                planche(m, "bois_s", (sx, y0 + sy, 5.15), (0.22, 0.22, 1.9))
        # porte, fenêtres
        planche(m, "bois_s", (-0.45, y0 - 1.32, 4.95), (0.85, 0.12, 1.35))
        planche(m, "bois", (-0.45, y0 - 1.38, 4.92), (0.66, 0.08, 1.2))
        m.boule("metal", (-0.22, y0 - 1.45, 4.9), 0.08)
        fenetre(m, (0.6, y0 - 1.34, 5.25), (0, -1, 0))
        fenetre(m, (1.4, y0 + 0.1, 5.2), (1, 0, 0))
        fenetre(m, (-1.4, y0 + 0.1, 5.2), (-1, 0, 0))
        # garde-corps et échelle
        for sx in (-1.7, -0.85, 0.85, 1.7):
            planche(m, "bois_s", (sx, y0 - 1.75, 4.55), (0.14, 0.14, 0.75))
        for sx in (-1.28, 1.28):
            planche(m, "bois", (sx, y0 - 1.75, 4.85), (1.0, 0.12, 0.12))
        for sx in (-0.38, 0.38):
            tube(m, "bois_s", [(sx, y0 - 1.75, 4.25), (sx, y0 - 2.2, 3.05)], 0.07, n=4)
        for k in range(4):
            planche(m, "bois", (0, y0 - 1.83 - 0.11 * k, 4.0 - 0.3 * k), (0.82, 0.18, 0.09))
        # toit : pignons, deux pans et chaume en rangs (faîte d'avant en arrière)
        for s in (-1, 1):
            m.plaque("bois", [(-1.28, y0 + s * 1.18, 6.0), (1.28, y0 + s * 1.18, 6.0), (0, y0 + s * 1.18, 7.45)], 0.14, normale=(0, s, 0))
            revolution(m, ["bois_s", "sombre"], [(0.34, 0.0), (0.26, 0.08), (0.0, 0.08)], n=10, axe=(0, s, 0), centre=(0, y0 + s * 1.24, 6.55))
        for s in (1, -1):
            n = V((s * 1.55, 0, 1.75)).normalized()
            m.plaque("chaume", [(0, y0 - 1.7, 7.7), (0, y0 + 1.7, 7.7), (s * 1.95, y0 + 1.75, 5.85), (s * 1.95, y0 - 1.75, 5.85)], 0.24, normale=n)
            for rang in range(3):
                t = 0.36 + 0.31 * rang
                for k in range(8):
                    y = y0 - 1.55 + 0.443 * k
                    base = V((s * 1.95 * (t - 0.3), y, 7.7 - 1.85 * (t - 0.3))) + n * (0.24 - 0.02 * rang)
                    meche(m, "chaume_c" if (k + rang) % 2 else "chaume", base, (s * 1.95, 0, -1.85), 0.95 + 0.12 * ((k * 3) % 2), 0.26, 0.07, cote=(0, 1, 0), n=3)
            for y in (y0 - 1.78, y0 + 1.78):                            # chevrons croisés
                tube(m, "bois_s", [(s * 2.05, y, 5.8), (-s * 0.28, y, 8.05)], 0.1, n=5)
        tube(m, "bois_s", [(0, y0 - 1.9, 7.78), (0, y0 + 1.9, 7.78)], 0.14, n=6)
        # cheminée tordue et fumée
        tube(m, "metal", [(0.85, y0 + 0.7, 6.8), (0.9, y0 + 0.7, 7.75), (1.05, y0 + 0.75, 8.2)], [0.24, 0.21, 0.23], n=8)
        for p, r in (((1.15, y0 + 0.85, 8.55), 0.27), ((1.35, y0 + 1.1, 8.85), 0.36), ((1.7, y0 + 1.35, 9.0), 0.28)):
            m.ell("fumee", p, (r, r, r * 0.8), u=6, v=4)
        # lanternes et leurs potences
        for s in (1, -1):
            tube(m, "bois_s", [(s * 1.3, y0 - 1.15, 5.85), (s * 2.35, y0 - 1.3, 5.95)], 0.09, n=5)
            lanterne(m, s * 2.25, y0 - 1.3, 4.95)
        tube(m, "bois_s", [(1.3, y0 + 1.2, 5.5), (1.9, y0 + 1.55, 5.55)], 0.08, n=5)
        lanterne(m, 1.85, y0 + 1.53, 4.6)
        # racines et mousse pendantes
        for x, y, lg in ((-1.75, -1.1, 1.3), (-1.7, 0.3, 1.7), (-1.6, 1.4, 1.1), (1.75, -0.6, 1.5), (1.72, 0.7, 1.2), (-0.9, -1.55, 0.9), (1.0, -1.55, 1.1), (0.5, 1.8, 1.4), (-0.5, 1.82, 1.0)):
            tube(m, "bois_s", [(x, y0 + y, 4.2), (x * 1.08, y0 + y * 1.04, 4.2 - lg * 0.5), (x * 1.02, y0 + y, 4.2 - lg)], [0.07, 0.05, 0.015], n=4)
            for q in range(3):
                meche(m, "mousse", (x * 1.05, y0 + y * 1.02, 4.15 - lg * 0.28 * q), (0, 0, -1), 0.45, 0.14, 0.05, cote=(1, 0, 0) if abs(y) > 1.3 else (0, 1, 0))
        # barque accrochée à l'arrière
    with m.art("Bassin"):
        a, b = V((-1.5, 2.3, 3.25)), V((0.5, 3.85, 3.05))
        d = (b - a).normalized()
        c = V((-d.y, d.x, 0))
        L(m, [(a, 0.04, 0.08), (a.lerp(b, 0.22), 0.45, 0.3), (a.lerp(b, 0.75), 0.48, 0.32), (b, 0.28, 0.25)], "bois", n=8, debut="pointe", fin="plat", cote=c)
        L(m, [(a.lerp(b, 0.2) + V((0, 0, 0.27)), 0.3, 0.07), (a.lerp(b, 0.85) + V((0, 0, 0.29)), 0.32, 0.07)], "sombre", n=8, debut="plat", fin="plat", cote=c)
        for s in (1, -1):
            tube(m, "bois_s", [a + V((0, 0, 0.1)), a.lerp(b, 0.25) + c * s * 0.45 + V((0, 0, 0.3)), a.lerp(b, 0.75) + c * s * 0.48 + V((0, 0, 0.32)), b + c * s * 0.28 + V((0, 0, 0.25))], 0.08, n=5)


def modele(m):
    corps(m)
    tete(m)
    pattes(m)
    cabane(m)


THEME = "eau"
JEU = {"m1": "morsure", "allure": "rampant", "cone": {"variante": "attrape", "effet": "saignement"}, "charge": {"variante": "roulade"}}
