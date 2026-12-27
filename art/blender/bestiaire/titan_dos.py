"""34 · Nécrolithe, titan d'os (boss) : squelette sorti de terre, stèles sur le dos, faux d'os, âme verte dans les côtes.
Image : assets_src/monstres/bestiaire/titan_dos/reference.jpg. Avant -Y, gauche du monstre +X ; la faux est dans sa main droite (-X)."""
import math

from mathutils import Quaternion

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "titan_dos", "Flottant", 14, 11500, "boss"
ARTICULATIONS_EN_PLUS = {}
MATIERES = {
    "os": {"hex": "#E6DCC3", "matiere": "os"},
    "os_s": {"hex": "#A89C80", "matiere": "os"},
    "sombre": {"hex": "#2B2433", "matiere": "peau"},
    "pierre": {"hex": "#6F7780", "matiere": "pierre"},
    "pierre_c": {"hex": "#8A929A", "matiere": "pierre"},
    "mousse": {"hex": "#5E7A34", "matiere": "mousse"},
    "bois": {"hex": "#8C5A2B", "matiere": "bois"},
    "lien": {"hex": "#5B4326", "matiere": "cuir"},
    "ivoire": {"hex": "#F2FFE8", "matiere": "os"},
    "oeil": {"hex": "#7CFF6B", "matiere": "lueur"},
    "ame": {"hex": "#7CFF6B", "matiere": "lueur"},
    "ame_c": {"hex": "#D6FFC8", "matiere": "lueur"},
}


def os_long(m, a, b, r, role="os"):
    """Os long : deux têtes renflées à deux condyles."""
    a, b = V(a), V(b)
    d = (b - a).normalized()
    L(m, [(a, r * 1.45, r * 1.3), (a + d * r * 1.6, r * 0.85, r * 0.85), (a.lerp(b, 0.5), r * 0.7, r * 0.7), (b - d * r * 1.6, r * 0.85, r * 0.85), (b, r * 1.4, r * 1.25)],
      role, n=8, cote=d.orthogonal())
    x = d.orthogonal().normalized()
    for p in (a, b):
        for s in (1, -1):
            m.bloc("os_s", p + x * s * r * 0.95, (r * 0.75, r * 0.75, r * 0.75), n=6, k=1)


def vertebre(m, c, r, pointe=True):
    c = V(c)
    revolution(m, ["os_s", "os", "os_s"], [(0.0, -0.27), (r, -0.24), (r * 0.82, 0.0), (r, 0.24), (0.0, 0.27)], n=9, centre=c)
    for s in (1, -1):
        m.corne("os", [c + V((s * r * 0.6, 0.1, 0)), c + V((s * r * 1.5, 0.3, 0.05))], 0.2, n=5)
    if pointe:
        m.corne("os", [c + V((0, r * 0.7, 0)), c + V((0, r * 1.6, -0.1)), c + V((0, r * 2.0, -0.4))], 0.24, n=5)


def stele(m, x, y, z, l, h, pente):
    c = V((x, y, z))
    u = V((math.sin(pente), 0, math.cos(pente)))
    w = V((math.cos(pente), 0, -math.sin(pente)))
    contour = [(-1, 0), (-1, 0.72), (-0.78, 0.9), (-0.4, 1.0), (0.4, 1.0), (0.78, 0.9), (1, 0.72), (1, 0)]
    P = lambda q, a, b, dy: q + w * a * l / 2 + u * b * h + V((0, dy, 0))
    m.plaque("pierre", [P(c, a, b, 0) for a, b in contour], 0.55, normale=(0, -1, 0))
    for s in (-1, 1):
        m.plaque("pierre_c", [P(c, a * 0.76, 0.1 + b * 0.8, s * 0.32) for a, b in contour], 0.12, normale=(0, s, 0))
        for a, b in (((0, 0.35), (0, 0.72)), ((-0.35, 0.6), (0.35, 0.6)), ((-0.25, 0.4), (0.25, 0.48))):
            tube(m, "sombre", [P(c, a[0], a[1], s * 0.4), P(c, b[0], b[1], s * 0.4)], 0.07, n=4, debut="plat", fin="plat")
    for i in range(6):
        meche(m, "mousse", P(c, -0.85 + 0.34 * i, 0.97 - 0.02 * i, 0), (0.1, -0.5, -1), 0.6, 0.2, 0.08, cote=(1, 0, 0))
        m.bloc("mousse", P(c, -0.8 + 0.32 * i, 0.08, -0.2), (0.3, 0.3, 0.2), n=6, bruit=0.2, k=1)


def corps(m):
    m.pivot("Racine", (0, 0, 0))
    m.pivot("Corps", (0, 0, 3.0))
    with m.art("Corps"):
        # bassin : deux ailes iliaques, sacrum, pubis
        with m.miroir():
            L(m, [((0.35, 0.3, 1.6), 0.45, 0.4), ((1.35, 0.2, 2.2), 0.85, 0.45), ((2.0, 0.15, 3.1), 0.75, 0.35), ((2.15, 0.2, 3.7), 0.25, 0.15)], "os", n=10, cote=(1, 0, 0), haut=(0, 1, 0))
            tube(m, "os", [(2.15, 0.2, 3.65), (1.5, -0.2, 3.55), (0.9, 0.2, 3.1)], [0.2, 0.3, 0.22], n=7)
            tube(m, "os_s", [(1.4, -0.1, 2.0), (1.35, -0.7, 1.15), (0.75, -0.85, 0.3), (0.1, -0.8, 0.55)], [0.42, 0.36, 0.34, 0.25], n=8)
            m.bloc("sombre", (0.75, -0.55, 1.25), (0.35, 0.18, 0.4), n=8)
            m.bloc("sombre", (1.45, -0.28, 2.75), (0.28, 0.15, 0.32), n=8)
        L(m, [((0, 0.45, 1.3), 0.35, 0.3), ((0, 0.4, 2.4), 0.8, 0.45), ((0, 0.45, 3.4), 0.7, 0.45)], "os_s", n=9, haut=(0, 1, 0))
        # colonne
        for i in range(10):
            vertebre(m, (0, 0.7 + 0.25 * math.sin(i / 9 * math.pi), 3.75 + i * 0.72), 0.68 - 0.012 * i)
        # cage thoracique : sternum et sept paires de côtes
        L(m, [((0, -1.75, 9.9), 0.5, 0.2), ((0, -2.05, 8.7), 0.34, 0.18), ((0, -2.0, 7.5), 0.24, 0.14)], "os", n=8, haut=(0, 1, 0))
        with m.miroir():
            for i, (z, w, p, r) in enumerate(((10.35, 2.0, 1.6, 0.2), (9.75, 2.55, 1.9, 0.22), (9.05, 2.85, 2.05, 0.23), (8.35, 2.9, 2.05, 0.23), (7.65, 2.7, 1.9, 0.22), (7.0, 2.35, 1.7, 0.2), (6.45, 1.85, 1.3, 0.18))):
                pts = [(0.25, 0.8, z + 0.35), (w * 0.62, 0.75, z + 0.3), (w, -0.25, z), (w * 0.82, -p * 0.82, z - 0.35), (w * 0.42, -p, z - 0.55)]
                if i < 5:
                    pts.append((0.2, -p + 0.0, z - 0.5 + 0.05 * i))
                tube(m, "os", pts, [r * 1.1, r, r * 1.15, r, r * 0.85, r * 0.75][:len(pts)], n=7)
            # clavicule, omoplate, moignon d'épaule
            tube(m, "os", [(0.2, -1.55, 10.3), (1.3, -1.45, 10.75), (2.3, -0.7, 10.6), (3.0, -0.05, 10.65)], [0.3, 0.22, 0.25, 0.34], n=8)
            L(m, [((1.1, 1.15, 10.5), 0.55, 0.14), ((2.0, 1.1, 9.9), 0.95, 0.18), ((1.5, 1.15, 8.6), 0.15, 0.08)], "os_s", n=8, haut=(0, 1, 0))
        # stèles plantées dans l'échine
        for s in (1, -1):
            stele(m, s * 1.75, 1.75, 10.3, 1.8, 3.7, s * 0.25)
            stele(m, s * 3.4, 1.65, 9.0, 1.55, 3.0, s * 0.65)
            tube(m, "os_s", [(0, 1.0, 8.5), (s * 1.75, 1.75, 10.5)], 0.3, n=6)
            tube(m, "os_s", [(0, 1.0, 7.8), (s * 3.4, 1.65, 9.2)], 0.28, n=6)
        # âme : flamme dans les côtes
        L(m, [((0, -0.9, 6.9), 0.05, 0.05), ((0, -1.35, 7.4), 0.85, 0.75), ((0, -1.4, 8.1), 0.66, 0.6), ((0.15, -1.0, 8.85), 0.3, 0.28), ((-0.1, -1.0, 9.6), 0.0, 0.0)], "ame", n=9, haut=(0, 1, 0))
        L(m, [((0, -1.9, 7.15), 0.05, 0.05), ((0, -2.02, 7.55), 0.42, 0.3), ((0.05, -1.62, 8.35), 0.0, 0.0)], "ame_c", n=7, haut=(0, 1, 0))
        for dx, dz, h in ((0.65, 7.7, 1.2), (-0.7, 7.5, 1.45), (0.45, 8.4, 1.0), (-0.45, 8.45, 0.8)):
            m.corne("ame", [(dx, -1.0, dz - 0.3), (dx * 1.35, -1.05, dz + h * 0.4), (dx * 1.05, -1.0, dz + h)], 0.28, n=5)


def crane(m):
    m.pivot("Tete", (0, -0.2, 10.9))
    with m.art("Tete"):
        L(m, [((0, -0.4, 11.3), 0.7, 0.45), ((0, -0.55, 11.9), 1.15, 0.95), ((0, -0.5, 12.6), 1.3, 1.1), ((0, -0.4, 13.1), 0.95, 0.8)], "os", n=14, haut=(0, 1, 0))
        with m.miroir():
            # orbites creuses et flammes vertes
            m.bloc("sombre", (0.54, -1.5, 12.25), (0.44, 0.22, 0.34), n=10)
            m.oeil((0.52, -1.76, 12.23), (0.1, -1, 0), 0.26, 0.2, incl=0.4, iris="oeil", contour="sombre", pupille="ivoire", reflet="ivoire")
            tube(m, "os", [(0.05, -1.6, 12.55), (0.55, -1.75, 12.72), (1.05, -1.4, 12.62), (1.2, -0.95, 12.2)], [0.18, 0.2, 0.17, 0.1], n=7)
            tube(m, "os", [(1.15, -1.0, 12.0), (0.85, -1.5, 11.75), (0.4, -1.55, 11.7)], [0.16, 0.2, 0.13], n=7)
        m.plaque("sombre", [(0, -1.68, 12.05), (0.2, -1.66, 11.65), (0, -1.66, 11.75), (-0.2, -1.66, 11.65)], 0.08, normale=(0, -1, 0))
        # mâchoires : fond sombre, maxillaire, mandibule et dents
        L(m, [((0, -0.9, 11.25), 0.78, 0.4), ((0, -1.3, 11.2), 0.66, 0.34)], "sombre", n=10)
        L(m, [((0, -1.2, 11.55), 0.82, 0.16), ((0, -1.55, 11.5), 0.66, 0.16)], "os", n=10)
        tube(m, "os", [(1.05, -0.5, 11.6), (0.95, -0.9, 10.75), (0.55, -1.5, 10.5), (0, -1.68, 10.45), (-0.55, -1.5, 10.5), (-0.95, -0.9, 10.75), (-1.05, -0.5, 11.6)], [0.17, 0.25, 0.25, 0.27, 0.25, 0.25, 0.17], n=8)
        for k in range(8):
            x = -0.56 + 0.16 * k
            y = -1.68 + 0.35 * x * x
            m.crocs("os", [(x, y, 11.42)], (0, 0, -1), 0.22, 0.09)
            m.crocs("os_s", [(x, y - 0.05, 10.62)], (0, 0, 1), 0.22, 0.09)
        # couronne brisée
        revolution(m, ["os_s"], [(1.18, 13.0), (1.28, 13.12), (1.2, 13.35), (1.05, 13.2)], n=16, centre=(0, -0.45, 0))
        for k in range(10):
            a = k / 10 * math.tau - math.pi / 2
            h = (1.05, 0.7, 0.85, 0.45, 0.75, 0.6, 0.8, 0.5, 0.9, 0.65)[k]
            x, y = math.cos(a) * 1.18, -0.45 + math.sin(a) * 1.18
            m.corne("os", [(x, y, 13.2), (x * 1.08, y, 13.2 + h * 0.55), (x * 1.1, y, 13.2 + h)], 0.27, n=5, plat=0.6, cote=(-math.sin(a), math.cos(a), 0))
        tube(m, "sombre", [(0.35, -1.55, 13.0), (0.2, -1.66, 12.75), (0.32, -1.72, 12.55)], 0.04, n=4)


def main_os(m, p, direction, dos, k):
    """Main d'os : carpe, cinq doigts de trois phalanges."""
    p, d, z = V(p), V(direction).normalized(), V(dos).normalized()
    z = (z - d * z.dot(d)).normalized()
    x = d.cross(z)
    m.bloc("os_s", p + d * k * 0.3, (k * 0.55, k * 0.4, k * 0.5), n=8)
    for i in range(5):
        t = (i - 1.5) / 1.5 if i < 4 else 1.5
        b = p + d * k * (0.5 if i < 4 else 0.35) + x * t * k * 0.45
        e = (d + x * t * 0.3 + z * 0.15).normalized()
        g = p + d * k * (1.35 if i < 4 else 0.8) + x * t * k * 0.75
        os_doigt = [b, g]
        for j, lg in enumerate((0.75, 0.55, 0.45)):
            e = (e - z * 0.3).normalized()
            os_doigt.append(os_doigt[-1] + e * k * lg)
        for j, (a, c) in enumerate(zip(os_doigt, os_doigt[1:])):
            r = k * (0.19 - 0.028 * j)
            if j == 3:
                m.corne("os", [a, c], r, n=5)
            else:
                L(m, [(a, r * 1.2, r * 1.2), (a.lerp(c, 0.5), r * 0.7, r * 0.7), (c, r * 1.1, r * 1.1)], "os", n=6, cote=x)


def bras_os(m):
    for c, s in (("G", 1), ("D", -1)):
        ep = V((s * 3.15, -0.05, 10.55))
        co = V((s * 4.5, 0.0, 7.6)) if s > 0 else V((-4.6, -0.3, 8.0))
        po = V((s * 4.6, -1.7, 4.4)) if s > 0 else V((-4.75, -2.15, 7.25))
        m.pivot("Bras" + c, ep)
        with m.art("Bras" + c):
            m.bloc("os", ep, (0.68, 0.68, 0.68), n=10)
            os_long(m, ep, co, 0.4)
            d = (po - co).normalized()
            x = d.orthogonal().normalized()
            for k, r in ((1, 0.27), (-1, 0.23)):
                os_long(m, co + d * 0.35 + x * k * 0.24, po + x * k * 0.3, r, "os" if k > 0 else "os_s")
            if s > 0:
                main_os(m, po, (0.1, -0.45, -1), (0.6, -1, 0.4), 0.95)
            else:
                main_os(m, po + V((0, 0.05, 0)), (-0.1, -1, -0.1), (-1, 0, 0), 0.6)
                faux(m)


def faux(m):
    x, y = -4.85, -2.75
    manche = [(x - 0.45, y - 0.1, 0.15), (x - 0.15, y, 2.6), (x + 0.1, y, 5.0), (x, y, 7.3), (x - 0.15, y, 9.6), (x + 0.1, y, 11.4), (x + 0.3, y, 12.9)]
    tube(m, "bois", manche, [0.14, 0.2, 0.24, 0.26, 0.22, 0.24, 0.22], n=8)
    for z in (6.75, 7.0, 7.8, 11.55, 11.8, 12.05, 12.3):
        revolution(m, "lien", [(0.0, -0.11), (0.33, -0.09), (0.33, 0.09), (0.0, 0.11)], n=8, centre=(x + (0.05 if z > 9 else 0.0), y, z))
    # tête du manche : condyles
    for dx in (-0.18, 0.55):
        m.bloc("os", (x + 0.25 + dx, y, 13.1), (0.4, 0.35, 0.4), n=9)
    # lame : mâchoire courbe qui redescend
    dos = [(x + 0.2, 12.75), (x - 0.9, 13.0), (x - 2.0, 12.55), (x - 2.8, 11.5), (x - 3.2, 10.2), (x - 3.15, 8.9)]
    fil = [(x + 0.15, 11.6), (x - 0.7, 11.65), (x - 1.45, 11.3), (x - 2.05, 10.65), (x - 2.5, 9.85), (x - 3.15, 8.9)]
    for i in range(5):
        m.plaque("os" if i % 2 == 0 else "os", [(dos[i][0], y, dos[i][1]), (dos[i + 1][0], y, dos[i + 1][1])] + ([(fil[i + 1][0], y, fil[i + 1][1])] if i < 4 else []) + [(fil[i][0], y, fil[i][1])], 0.28, normale=(0, -1, 0))
    tube(m, "os_s", [(a, y, b) for a, b in dos], [0.3, 0.33, 0.29, 0.24, 0.17, 0.04], n=7)
    for i in range(1, 5):
        a, b = fil[i]
        m.corne("os", [(a, y, b + 0.2), (a + 0.3, y, b - 0.3)], 0.16, n=5)


def modele(m):
    corps(m)
    crane(m)
    bras_os(m)


THEME = "ombre"
COULEURS_EFFET = ((124, 255, 107), (106, 44, 122))
JEU = {"m1": "lame", "allure": "lourd", "cone": {"variante": "balayage", "effet": "saignement"}, "charge": {"variante": "plongeon"}}
