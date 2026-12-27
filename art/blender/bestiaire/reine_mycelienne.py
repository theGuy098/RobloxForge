"""Mycélia, la reine mycélienne (fiche 36, boss) : robe-chapeau d'amanite à dix pétales, corset d'écorce, masque pâle à quatre
yeux verts, bois de cerf à champignons, grappe de chapeaux au dos, souche à huit racines. Cachés sous la robe au repos : la gueule
de la phase 2 (Gueule, Machoire) et les fleurs saines de la mort (Fleurs).

Mesures prises sur reference.jpg (1 stud = 32 px sur la vue principale). Avant -Y, haut +Z, gauche du monstre +X."""
import contextlib
import math
import os
import sys

from mathutils import Vector as V
from mathutils.bvhtree import BVHTree

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "monstres_v2"))
from sculpture_b import courbe, hasard  # noqa: E402

ID = "reine_mycelienne"
MORPHOTYPE = "Bipede"
HAUTEUR = 12.0
TRIANGLES = 11000
RANG = "boss"
CENTRE = (0.0, 0.0)
VUE = (-10, 10)
COTES = (("G", 1), ("D", -1))
ARTICULATIONS_EN_PLUS = {
    "Souche": "Racine",
    **{f"Tentacule{i}": "Souche" for i in range(1, 9)},
    **{f"BoutTentacule{i}": f"Tentacule{i}" for i in range(1, 4)},
    "PiedG": "Tentacule4", "PiedD": "Tentacule5",              # bouts des deux racines latérales : elles servent d'appuis
    "Petale1": "Bassin", "Petale2G": "Bassin", "Petale2D": "Bassin", "Petale3G": "Bassin", "Petale3D": "Bassin",
    "PetaleArG": "Bassin", "PetaleArD": "Bassin",
    "Gueule": "Souche", "Machoire": "Gueule",
    "BoisG": "Tete", "BoisD": "Tete",
    "DoigtsG": "MainG", "DoigtsD": "MainD",
    "DosG": "Poitrine", "DosD": "Poitrine", "DosC": "Poitrine",
    "Fleurs": "Souche", "Spores": "Racine",
}
CACHEES = ("Gueule", "Fleurs")                             # sous la robe jusqu'à la phase 2 et à la mort
MATIERES = {
    "rose": {"hex": "#B4407C", "matiere": "champignon"},
    "rose_clair": {"hex": "#C4578D", "matiere": "champignon"},
    "rose_sombre": {"hex": "#8A2F70", "matiere": "champignon"},
    "prune": {"hex": "#8C367C", "matiere": "champignon"},
    "violet": {"hex": "#6F347F", "matiere": "champignon"},
    "violet_clair": {"hex": "#8C4C95", "matiere": "champignon"},
    "violet_sombre": {"hex": "#4E2261", "matiere": "champignon"},
    "pois": {"hex": "#FF9F43", "matiere": "champignon"},
    "chapeau": {"hex": "#EE8C3A", "matiere": "champignon"},
    "chapeau_clair": {"hex": "#FF9F43", "matiere": "champignon"},
    "chapeau_sombre": {"hex": "#C4662F", "matiere": "champignon"},
    "chapeau_rouge": {"hex": "#A8483E", "matiere": "champignon"},
    "tache": {"hex": "#F9D3A2", "matiere": "champignon"},
    "lamelle": {"hex": "#C49E86", "matiere": "champignon"},
    "creme": {"hex": "#F2D7C0", "matiere": "champignon"},
    "pied": {"hex": "#E6CBB4", "matiere": "champignon"},
    "peau": {"hex": "#E8C8AE", "matiere": "peau"},
    "masque": {"hex": "#EACCB0", "matiere": "bois", "force": 0.42, "echelle": 1.3},
    "masque_ombre": {"hex": "#D3B197", "matiere": "bois", "force": 0.42, "echelle": 1.3},
    "oreille": {"hex": "#B98C78", "matiere": "peau"},
    "ecorce": {"hex": "#75543D", "matiere": "bois", "force": 0.8, "echelle": 1.15},
    "ecorce_claire": {"hex": "#94704F", "matiere": "bois", "force": 0.8, "echelle": 1.15},
    "ecorce_sombre": {"hex": "#523826", "matiere": "bois", "force": 0.8, "echelle": 1.15},
    "fente": {"hex": "#3A261B", "matiere": "bois", "force": 0.8, "echelle": 1.15},
    "cerne": {"hex": "#1E5636", "matiere": "peau"},
    "gorge": {"hex": "#3A1236", "matiere": "peau"},
    "gencive": {"hex": "#B23A7A", "matiere": "peau"},
    "dent": {"hex": "#F2D7C0", "matiere": "os"},
    "feuille": {"hex": "#5E9C58", "matiere": "feuille"},
    "lueur": {"hex": "#7DFF8A", "matiere": "lueur"},
    "lueur_rose": {"hex": "#FF6DB6", "matiere": "lueur"},
}

# version lointaine (version_loin.py) : True le temps de construire la robe en grosses facettes, frontières de couleur gardées ; poids des facettes restantes
LOINTAIN = False
LOIN = {**{f"Petale{k}": 9 for k in ("1", "2G", "2D", "3G", "3D", "ArG", "ArD")}, "Bassin": 9, "Spores": 3, "Souche": 1.3, "Tete": 1.4, "BoisG": 1.35, "BoisD": 1.35, "Fleurs": 0.5, "DoigtsG": 1.5, "DoigtsD": 1.5}

BOUT = {1: "BoutTentacule1", 2: "BoutTentacule2", 3: "BoutTentacule3", 4: "PiedG", 5: "PiedD"}

# ------------------------------------------------------------------------------------------------ outils


def polaire(a, r, z=0.0, cy=0.0):
    """Angle en degrés : 0 = devant, 90 = gauche du monstre (+X), 180 = dos."""
    t = math.radians(a)
    return V((math.sin(t) * r, cy - math.cos(t) * r, z))


def interp(table, x):
    """Table triée [(x, a, b...)] : interpolation adoucie, rend un tuple (ou un nombre)."""
    if x <= table[0][0]:
        v = table[0][1:]
    elif x >= table[-1][0]:
        v = table[-1][1:]
    else:
        for i in range(len(table) - 1):
            if table[i][0] <= x <= table[i + 1][0]:
                t = (x - table[i][0]) / (table[i + 1][0] - table[i][0])
                p, q, r, s = (table[max(i - 1, 0)][1:], table[i][1:], table[i + 1][1:], table[min(i + 2, len(table) - 1)][1:])
                v = tuple(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3) for a, b, c, d in zip(p, q, r, s))
                break
    return v if len(v) > 1 else v[0]


def quad(faces, art, role, a, b, c, d):
    """Quadrilatère plié à la diagonale la plus courte."""
    if (a - c).length <= (b - d).length:
        faces += [(art, role, [a, b, c]), (art, role, [a, c, d])]
    else:
        faces += [(art, role, [a, b, d]), (art, role, [b, c, d])]


def orienter(faces):
    vol = 0.0
    o = sum((p for _, _, pts in faces for p in pts), V()) / sum(len(p) for _, _, p in faces)
    for _, _, pts in faces:
        for q in range(1, len(pts) - 1):
            vol += (pts[0] - o).dot((pts[q] - o).cross(pts[q + 1] - o))
    return faces if vol > 0 else [(a, r, list(reversed(p))) for a, r, p in faces]


def coque(m, art, dehors, dedans, ext, inte, bord):
    """Feuille épaisse fermée : deux grilles de points de même taille (rangs x colonnes) et le bord entre elles.
    ext / inte / bord : rôle ou fonction(rang, colonne)."""
    f, R, C = [], len(dehors), len(dehors[0])

    def role(q, i, j):
        return q(i, j) if callable(q) else q
    for i in range(R - 1):
        for j in range(C - 1):
            quad(f, art, role(ext, i, j), dehors[i][j], dehors[i][j + 1], dehors[i + 1][j + 1], dehors[i + 1][j])
            quad(f, art, role(inte, i, j), dedans[i + 1][j], dedans[i + 1][j + 1], dedans[i][j + 1], dedans[i][j])
    tour = [(0, j) for j in range(C)] + [(i, C - 1) for i in range(1, R)] + [(R - 1, j) for j in range(C - 2, -1, -1)] + [(i, 0) for i in range(R - 2, 0, -1)]
    for k, (i, j) in enumerate(tour):
        p, q = tour[(k + 1) % len(tour)]
        quad(f, art, role(bord, max(i, p) - 1 if i != p else i, min(j, q)), dehors[p][q], dehors[i][j], dedans[i][j], dedans[p][q])
    m._verser(orienter(f))


def tapis(m, art, rangs, role, boucle=True):
    """Peau en anneaux : rangs de points (fermés en boucle). Bouts laissés ouverts : à planter dans un volume."""
    f, C = [], len(rangs[0])
    for i in range(len(rangs) - 1):
        for j in range(C if boucle else C - 1):
            k = (j + 1) % C
            quad(f, art, role(i, j) if callable(role) else role, rangs[i][j], rangs[i][k], rangs[i + 1][k], rangs[i + 1][j])
    m._verser(orienter(f))


@contextlib.contextmanager
def fil(m, a, b, l):
    """Sens du fil du bois pour une peau qui n'est pas un loft : il court de `a` vers `b` (lu par le kit, sans effet ailleurs)."""
    if hasattr(m, "_place"):
        a, b = V(a), V(b)
        rep = (V((1, 0, 0)), V((0, -1, 0)))
        m._ligne, m._memo = ([a, b], [rep, rep], [0.0, (b - a).length], [l, l]), {}
    try:
        yield
    finally:
        if hasattr(m, "_place"):
            m._ligne = None


class Surface:
    """Photo de la peau déjà construite de quelques articulations, pour y poser un détail."""
    def __init__(self, m, arts, sauf=()):
        vs, ps = [], []
        for (art, role), bm in m.groupes.items():
            if art in arts and role not in sauf:
                for f in bm.faces:
                    ps.append(list(range(len(vs), len(vs) + len(f.verts))))
                    vs += [v.co.copy() for v in f.verts]
        self.arbre = BVHTree.FromPolygons(vs, ps)

    def rayon(self, o, d):
        p, n, _, _ = self.arbre.ray_cast(V(o), V(d).normalized())
        if p is None:
            return None
        return p, (n if n.dot(V(d)) < 0 else -n)


def pastille(m, art, role, surf, c, d, contour, releve=0.05, marge=0.012, centre=None, dos=False):
    """Tache collée à la peau : contour [(x, y)] dans le plan face au rayon (origine c, direction d), centre bombé."""
    d = V(d).normalized()
    lat = d.cross(V((0, 0, 1)))
    lat = lat.normalized() if lat.length > 0.05 else V((1, 0, 0))
    if lat.x < -1e-6:
        lat = -lat
    haut = lat.cross(d).normalized()
    if haut.z < 0:
        haut = -haut
    pts, ns = [], []
    for x, y in contour + [centre or (0, 0)]:
        t = surf.rayon(V(c) + lat * x + haut * y, d)
        if t is None:
            return False
        ns.append(t[1])
        pts.append(t[0] + t[1] * marge)
    c0, ray = pts[-1], max(math.hypot(x, y) for x, y in contour)
    if max((p - c0).length for p in pts) > 2.2 * ray:         # à cheval sur un bord : pas de tache
        return False
    n = sum(ns, V()).normalized()
    o = pts.pop() + n * releve
    if sum(((pts[i] - o).cross(pts[(i + 1) % len(pts)] - o)).dot(n) for i in range(len(pts))) < 0:
        pts.reverse()
    m._verser([(art, role, [pts[i], pts[(i + 1) % len(pts)], o]) for i in range(len(pts))] + ([(art, role, [pts[(i + 1) % len(pts)] - n * 0.02, pts[i] - n * 0.02, o - n * 0.02]) for i in range(len(pts))] if dos else []))
    return True


def rond(r, n=8, ry=None, ph=0.3):
    return [(math.cos((k + ph) / n * math.tau) * r, math.sin((k + ph) / n * math.tau) * (ry or r)) for k in range(n)]


def L(m, art, role, sec, k=1, **o):
    o.setdefault("n", 7)
    with m.art(art):
        m.loft(courbe(sec, k) if k > 1 else sec, role, **o)


def ecorce_peinte(f):
    q = hasard(round(f.c, 1), f.i * 0.37, round(f.h, 1))
    if f.h < -0.55:
        return "ecorce_sombre"
    if f.h > 0.45 and q > -0.35:
        return "ecorce_claire"
    return "ecorce_sombre" if q > 0.72 else "ecorce"


# ------------------------------------------------------------------------------------------------ champignons


def champignon(m, art, base, sommet, R, H, r, n=9, axe=None, ventre=None, tons=("chapeau_sombre", "chapeau", "chapeau_clair"), pois=5, k=2, anneau=False):
    """Pied courbe et chapeau en cloche : rebord roulé, lamelles dessous, pois clairs. `sommet` = dessous du chapeau."""
    b, s = V(base), V(sommet)
    ax = V(axe or (0, 0, 1)).normalized()
    mil = V(ventre) if ventre else b.lerp(s, 0.5) + V((b.x - s.x, b.y - s.y, 0)) * -0.12
    L(m, art, lambda f: "lamelle" if f.h < -0.6 and f.t < 0.8 else ("creme" if f.t > 0.62 else "pied"),
      [(b, r * 1.25, r * 1.25), (mil, r, r), (s + ax * H * 0.12, r * 0.8, r * 0.8)], k=k, n=7 if n > 8 else 5, debut="rien", fin="rien")
    lat = ax.cross(V((0, 1, 0)))
    lat = lat.normalized() if lat.length > 0.1 else V((1, 0, 0))

    def ton(f):
        if f.i == 0:
            return "lamelle" if f.t < 0.5 else "creme"
        return tons[min(2, f.i - 1)] if f.i < 4 else tons[2]
    L(m, art, ton, [(s + ax * H * 0.16, r * 0.8, r * 0.8), (s, R * 0.96, R * 0.96), (s + ax * H * 0.17, R * 1.02, R * 1.02), (s + ax * H * 0.55, R * 0.74, R * 0.74),
                    (s + ax * H * 0.86, R * 0.36, R * 0.36), (s + ax * H, 0, 0)], n=n, debut="rien", fin="pointe", cote=lat, bruit=0.03)
    if anneau:                                              # collerette du pied, comme sur la vue principale
        c = b.lerp(s, 0.72)
        L(m, art, "creme", [(c + ax * r * 0.7, r * 0.8, r * 0.8), (c - ax * r * 0.1, r * 1.5, r * 1.5), (c + ax * r * 0.25, r * 0.7, r * 0.7)], n=6, debut="rien", fin="rien")
    if pois:
        surf = Surface(m, {art})
        for i in range(pois):
            a = i * 360 / pois + 25 * hasard(i, R) + (18 if s.x > 0 else -18)
            q = 0.62 if i % 2 else 0.4
            p = s + ax * H * 1.6 + polaire(a, R * q)
            pastille(m, art, "tache", surf, p, -ax, rond(R * (0.10 + 0.045 * hasard(i, 3, R)), 6), releve=0.03, marge=0.008)


# ------------------------------------------------------------------------------------------------ robe

DOME = [(0.0, 0.7, 5.08), (0.13, 1.12, 4.9), (0.3, 1.77, 4.53), (0.48, 2.36, 3.95), (0.66, 2.8, 3.28), (0.84, 3.05, 2.7), (1.0, 3.17, 2.28), (1.12, 3.2, 1.98)]


def dome(a, s, off=0.0):
    r, z = interp(DOME, s)
    r2, z2 = interp(DOME, min(s + 0.03, 1.1))
    r1, z1 = interp(DOME, max(s - 0.03, 0.0))
    t = V((r2 - r1, 0, z2 - z1)).normalized()
    return polaire(a, r - t.z * off, z + t.x * off)


def rayon_dome(z):
    for i in range(80):
        r, q = interp(DOME, i / 80)
        if q <= z:
            return r
    return 3.2


def petale(m, art, a0, graine):
    """Un pétale : coque bombée rose puis violette (frontière en dents), liseré sombre, doublure crème à lamelles qui dépasse."""
    U = [-1, -0.74, -0.46, -0.16, 0.14, 0.44, 0.72, 1]
    S = [0.1, 0.26, 0.43, 0.57, 0.64, 0.79, 0.92, 1.0]
    if LOINTAIN:
        U, S = [-1, -0.36, 0.36, 1], [0.1, 0.34, 0.585, 1.0]
    C = len(U)

    def demi(s):
        return 18.4 if s < 0.3 else 18.4 - 3.0 * ((s - 0.3) / 0.7) ** 1.3

    def pt(i, j, off, bombe=1.0):
        u, s = U[j], S[i]
        if i in ((2,) if LOINTAIN else (3, 4)):               # frontière en gouttes entre le rose et le violet
            s += (0.026 if j % 2 else -0.024) + 0.024 * hasard(j, graine) - (0.012 * hasard(j, 5) if i == 3 else 0)
        if i == len(S) - 1:
            s -= 0.05 * abs(u) ** 6                          # coins arrondis
        b = bombe * 0.15 * (1 - abs(u) ** 2.4) * min(1, s * 1.8)
        return dome(a0 + u * demi(s), s, off + b)
    dehors = [[pt(i, j, 0.04) for j in range(C)] for i in range(len(S))]
    dedans = [[pt(i, j, -0.2, 0.0) for j in range(C)] for i in range(len(S))]

    def ton(i, j):
        if LOINTAIN:
            return ("rose", "rose_clair" if j == 1 else "rose", "violet")[i]
        if i == 0:
            return "rose_sombre"
        if i < 3:
            return "rose_clair" if 2 <= j <= 3 or (i == 1 and j == 4) else "rose"
        if i == 3:
            return "prune"
        if i == 4:
            return "violet_clair" if 2 <= j <= 4 else "violet"
        return "violet" if i == 5 else "violet_sombre"
    f = []
    for i in range(len(S) - 1):
        for j in range(C - 1):
            quad(f, art, ton(i, j), dehors[i][j], dehors[i][j + 1], dehors[i + 1][j + 1], dehors[i + 1][j])
    for i in range(1, len(S) - 1):                          # tranches des fentes et du bas : liseré sombre
        quad(f, art, "violet_sombre", dehors[i][0], dehors[i + 1][0], dedans[i + 1][0], dedans[i][0])
        quad(f, art, "violet_sombre", dehors[i + 1][-1], dehors[i][-1], dedans[i][-1], dedans[i + 1][-1])
    for j in range(C - 1):
        quad(f, art, "violet_sombre", dehors[-1][j], dehors[-1][j + 1], dedans[-1][j + 1], dedans[-1][j])
    ref = sum((p for r in dehors for p in r), V()) / (C * len(S))
    n0 = (dehors[2][3] - V((0, 0, 3))).normalized()
    fa = f[14][2]
    if (fa[1] - fa[0]).cross(fa[2] - fa[0]).dot(n0) < 0:
        f = [(a, r, list(reversed(p))) for a, r, p in f]
    del ref
    m._verser(f)
    # doublure crème : lamelles dessous, lèvre qui dépasse en bas et dans les fentes
    UD = [-1, -0.6, -0.2, 0.2, 0.6, 1]
    SD = [0.05, 0.5, 0.8, 1.035]
    if LOINTAIN:
        UD, SD = [-1, 0, 1], [0.05, 0.6, 1.035]
    ext = [[dome(a0 + u * 18.9, s - (0.012 * abs(u) ** 3 if i == 3 else 0), -0.13) for u in UD] for i, s in enumerate(SD)]
    inte = [[dome(a0 + u * 18.9, s - 0.01, -0.23 - (0.09 if j % 2 else 0)) for j, u in enumerate(UD)] for s in SD]
    coque(m, art, ext, inte, "creme", lambda i, j: "lamelle" if j % 2 else "creme", "creme")


POIS = {   # pétale : (u, s, demi-taille), relevé sur la vue principale (devant) puis varié
    0: [(-0.02, 0.44, 0.2), (-0.62, 0.56, 0.125), (-0.6, 0.82, 0.09), (0.2, 0.87, 0.115)],
    36: [(-0.25, 0.42, 0.14), (0.15, 0.78, 0.215), (0.62, 0.55, 0.1)],
    -36: [(0.3, 0.43, 0.14), (-0.1, 0.77, 0.19), (-0.65, 0.5, 0.1)],
    72: [(-0.1, 0.45, 0.17), (0.3, 0.74, 0.13), (-0.5, 0.86, 0.09)],
    -72: [(0.1, 0.45, 0.16), (-0.35, 0.72, 0.13), (0.5, 0.86, 0.09)],
    108: [(0.2, 0.46, 0.13), (-0.3, 0.8, 0.17)], -108: [(-0.2, 0.44, 0.15), (0.25, 0.79, 0.15)],
    144: [(-0.2, 0.44, 0.16), (0.35, 0.78, 0.13)], -144: [(0.2, 0.46, 0.14), (-0.3, 0.76, 0.17)],
    180: [(-0.3, 0.44, 0.13), (0.3, 0.46, 0.14), (0.45, 0.8, 0.16), (-0.35, 0.82, 0.12)],
}


def robe(m):
    qui = {0: "Petale1", 36: "Petale2G", -36: "Petale2D", 72: "Petale3G", -72: "Petale3D", 108: "PetaleArG", 144: "PetaleArG",
           -108: "PetaleArD", -144: "PetaleArD", 180: "Bassin"}
    for a, art in qui.items():
        petale(m, art, a, a * 0.013)
    for a, art in qui.items():
        s = Surface(m, {art}, sauf=("creme", "lamelle"))
        for u, t, r in POIS[a]:
            o, q = dome(a + u * 16, t, 1.0), dome(a + u * 16, t, 0.0)
            pastille(m, art, "pois", s, o, q - o, rond(r, 5 if LOINTAIN else 8, r * 1.2), releve=0.05)
    # collerette : huit feuilles déchirées, l'une sur l'autre
    bords = [(0.2, 0.27, 0.22, 0.35, 0.24, 0.28, 0.18), (0.19, 0.24, 0.31, 0.23, 0.29, 0.21, 0.17), (0.2, 0.29, 0.24, 0.33, 0.22, 0.26, 0.19)]
    UL = (-1, 0, 1) if LOINTAIN else (-1, -0.66, -0.33, 0, 0.33, 0.66, 1)
    if LOINTAIN:
        bords = [(0.2, 0.34, 0.18), (0.19, 0.31, 0.17), (0.2, 0.33, 0.19)]
    for k in range(8):
        a0 = 22.5 + 45 * k
        bas = bords[k % 3] if a0 < 180 else tuple(reversed(bords[(7 - k) % 3]))
        releve = 0.03 if k % 2 else 0.1

        def grille(off):
            return [[dome(a0 + u * (27 - 3 * t), 0.02 + (bas[j] - 0.02) * t, off + releve * t + 0.06 * (1 - u * u) + (0.03 if j == 3 else 0)) for j, u in enumerate(UL)]
                    for t in ((0, 1) if LOINTAIN else (0, 0.55, 1))]
        coque(m, "Bassin", grille(0.2), grille(0.12), lambda i, j: "violet_clair" if j in (2, 3) and i == 0 else ("violet" if i == 0 or j in (1, 4) else "violet_sombre"),
              "violet_sombre", "violet_sombre")
    # calotte sous la taille : ferme le haut de la robe (et fait un vrai chapeau de champignon à l'apparition)
    haut = [[polaire(a * (45 if LOINTAIN else 22.5), rr, zz) for a in range(8 if LOINTAIN else 16)] for rr, zz in ((0.98, 5.14), (0.72, 5.32), (0.36, 5.4))]
    tapis(m, "Bassin", haut, "violet")
    m._verser([("Bassin", "violet", [p, q, V((0, 0, 5.42))] if (q - p).cross(V((0, 0, 5.42)) - p).z > 0 else [q, p, V((0, 0, 5.42))]) for p, q in zip(haut[2], haut[2][1:] + haut[2][:1])])
    if LOINTAIN:
        return
    s = Surface(m, {"Bassin"}, sauf=("creme", "lamelle", "pois"))
    for a, t, r in ((-31, 0.17, 0.085), (-24, 0.21, 0.06), (-52, 0.19, 0.08), (20, 0.21, 0.1), (27, 0.15, 0.065), (48, 0.18, 0.07), (68, 0.21, 0.09), (-72, 0.2, 0.07),
                    (112, 0.19, 0.09), (155, 0.2, 0.08), (-115, 0.2, 0.08), (-160, 0.19, 0.09)):
        o, q = dome(a, t, 1.0), dome(a, t, 0.0)
        pastille(m, "Bassin", "pois", s, o, q - o, rond(r, 6, r * 1.2), releve=0.035)


# ------------------------------------------------------------------------------------------------ souche et racines

# (angle, articulée en deux, ondulation, longueur, bosse, fourche (sens) ou 0)
RACINES = [(4, True, 0.33, 4.4, 0.04, 1), (47, True, -0.36, 4.5, 0.1, 1), (-43, True, 0.37, 4.45, 0.08, -1), (88, True, 0.33, 4.6, 0.2, 0), (-86, True, -0.34, 4.55, 0.16, 0),
           (132, False, -0.32, 4.3, 0.12, 0), (-130, False, 0.32, 4.2, 0.1, 0), (178, False, 0.3, 4.2, 0.05, 0)]


def souche(m):
    ordre = sorted(r[0] % 360 for r in RACINES)
    cols = []
    for i, a in enumerate(ordre):
        b = ordre[(i + 1) % 8] + (360 if i == 7 else 0)
        cols += [(a - 7, 1.0, i), (a + 8, 0.92, i), ((a + b) / 2, 0.0, i)]
    prof = [(4.75, 0.62, 0.03), (3.7, 0.82, 0.08), (2.75, 1.1, 0.15), (1.95, 1.36, 0.25), (1.2, 1.5, 0.4), (0.5, 1.56, 0.5), (0.0, 1.6, 0.55)]
    rangs = [[polaire(a, r + (amp if q else -amp * 0.75) * (q or 1) + 0.03 * hasard(a, z), z) for a, q, _ in cols] for z, r, amp in prof]
    with fil(m, (0, 0, 4.8), (0, 0, 0), 1.2):
        tapis(m, "Souche", rangs, lambda i, j: ("ecorce_claire", "ecorce", "ecorce_sombre")[j % 3] if i > 1 else ("ecorce", "ecorce_sombre", "fente")[j % 3])
    fond = [(rangs[-1][k], rangs[-1][(k + 1) % len(cols)]) for k in range(len(cols))]
    haut = [(rangs[0][k], rangs[0][(k + 1) % len(cols)]) for k in range(len(cols))]
    m._verser([("Souche", "ecorce", [p, q, V((0, 0, 4.8))] if (q - p).cross(V((0, 0, 4.8)) - p).z > 0 else [q, p, V((0, 0, 4.8))]) for p, q in haut])
    m._verser([("Souche", "fente", [q, p, V((0, 0, 0))] if (q - p).cross(-p).z > 0 else [p, q, V((0, 0, 0))]) for p, q in fond])
    for n, (a, deux, ond, long, bosse, fourche) in enumerate(RACINES, 1):
        ux, lat = polaire(a, 1), polaire(a + 90, 1)
        q = (long - 2.3) / 2.1
        ligne = [(1.15, 0, 2.0, 0.46), (1.58, 0.1, 1.25, 0.45), (1.98, 0.35, 0.72, 0.4), (2.3, 0.35, 0.42, 0.34), (2.3 + 0.42 * q, -0.4, 0.31 + bosse, 0.285),
                 (2.3 + 0.86 * q, -1.15, 0.27 + bosse * 0.6, 0.245), (2.3 + 1.28 * q, -0.55, 0.2, 0.2), (2.3 + 1.7 * q, 0.95, 0.15, 0.145), (long, 1.35, 0.035, 0)]
        sec = [(ux * r + lat * ond * w + V((0, 0, max(z, e * 0.86))), e, e * 0.86) for r, w, z, e in ligne]
        arts = ["Souche"] * 3 + ([f"Tentacule{n}"] * 2 + [BOUT.get(n)] * 3 if deux else [f"Tentacule{n}"] * 5)
        m.pivot(f"Tentacule{n}", sec[3][0])
        if deux:
            m.pivot(BOUT[n], sec[5][0])
        fines = courbe(sec, 2)
        sol = [(c, e, h) if c.z >= h * 0.97 else (V((c.x, c.y, h * 0.97)), e, h) for c, e, h in fines]
        m.loft(sol[2:], lambda f: ecorce_peinte(f), n=6, debut="rien", fin="pointe", arts=[q for q in arts for _ in (0, 1)][2:], bruit=0.04, cote=lat, phase=0.5)
        p, e = sec[3][0], sec[4][0] - sec[3][0]                # rallonge cachée dans la souche : la racine sort comme une lance
        e = V((e.x, e.y, 0)).normalized()
        L(m, f"Tentacule{n}", "ecorce", [(p - ux * 2.6 + V((0, 0, 0.12)), 0.13, 0.12), (p + e * 0.1, 0.29, 0.26)], n=6, debut="rien", fin="rien", cote=lat)
        if fourche:
            b = sec[5][0]
            t = BOUT[n]
            L(m, t, ecorce_peinte, [(b, 0.19, 0.17), (b + ux * 0.45 + lat * 0.34 * fourche + V((0, 0, -0.07)), 0.15, 0.14), (b + ux * 0.72 + lat * 0.8 * fourche + V((0, 0, -0.14)), 0.1, 0.1),
                                    (b + ux * 1.15 + lat * 0.88 * fourche + V((0, 0, -0.24)), 0, 0)], n=5, debut="rien", fin="pointe", cote=lat, bruit=0.04)
    # veines de sève et lueur au creux des racines
    s = Surface(m, {"Souche"})
    for a, z, l, h, inc in ((9, 1.3, 0.07, 0.24, 0.15), (44, 1.15, 0.08, 0.22, 0.5), (52, 1.75, 0.05, 0.16, -0.1), (-39, 1.15, 0.08, 0.24, -0.4), (-47, 1.7, 0.05, 0.16, 0.2),
                            (85, 1.2, 0.07, 0.2, 0.4), (-83, 1.2, 0.07, 0.22, -0.4), (130, 1.2, 0.07, 0.22, 0.3), (-128, 1.2, 0.07, 0.2, -0.3), (180, 1.3, 0.07, 0.22, 0.2)):
        c = [(x * math.cos(inc) - y * math.sin(inc), x * math.sin(inc) + y * math.cos(inc)) for x, y in ((0, h), (l, h * 0.3), (l * 0.8, -h * 0.4), (0, -h), (-l * 0.7, -h * 0.2), (-l, h * 0.45))]
        pastille(m, "Souche", "lueur", s, polaire(a, 4, z + 0.8), polaire(a, -4, -0.8), c, releve=0.02, marge=0.015)
    grottes = [(ordre[i] + (ordre[(i + 1) % 8] + (360 if i == 7 else 0))) / 2 for i in range(8)]
    for i, a in enumerate(grottes):
        k = 0.52 if i in (0, 6, 7) or abs(a - 90) < 30 else 0.4
        pastille(m, "Souche", "lueur", s, polaire(a, 4, 0.34), polaire(a, -1), [(0.02, 0.42 * k), (0.17 * k, 0.3 * k), (0.3 * k, 0.02), (0.36 * k, -0.3), (-0.34 * k, -0.3), (-0.29 * k, 0.04), (-0.15 * k, 0.32 * k)],
                 releve=0.0, marge=0.03, dos=True)


# ------------------------------------------------------------------------------------------------ buste

CORPS = [(4.5, 0.8, 0.72, 0.66), (5.1, 0.62, 0.55, 0.51), (5.6, 0.69, 0.6, 0.53), (6.1, 0.83, 0.66, 0.55), (6.5, 0.93, 0.68, 0.56), (6.85, 0.99, 0.58, 0.54),
         (7.06, 0.84, 0.46, 0.48), (7.22, 0.5, 0.36, 0.38), (7.4, 0.33, 0.31, 0.33)]
YB = -0.12


def tronc_pt(a, z, off=0.0):
    w, av, ar = interp(CORPS, z)
    t = math.radians(a)
    c, s = math.cos(t), math.sin(t)
    p = V((s * (w + off), YB - c * ((av if c > 0 else ar) + off), z))
    return p


def buste(m):
    A = [0, 9, 20, 32, 44, 58, 75, 95, 120, 150]
    haut = [6.36, 6.52, 6.8, 7.0, 6.82, 7.03, 6.68, 6.52, 6.4, 6.3, 6.38]
    bas = [4.72, 4.8, 4.9, 5.02, 5.12, 5.16, 5.16, 5.16, 5.14, 5.1, 5.06]
    cols = [(a, haut[i], bas[i], i) for i, a in enumerate(A)] + [(180, haut[10], bas[10], 10)] + [(-a, haut[i], bas[i], i) for i, a in reversed(list(enumerate(A))) if i]
    R = [0, 0.1, 0.24, 0.42, 0.58, 0.72, 0.86, 1.0]

    def pt(c, t, off):
        a, h, b, i = c
        z = b + (h - b) * t
        gorge = 0.25 * math.exp(-((abs(a) - 31) / 19) ** 2 - ((z - 6.45) / 0.27) ** 2) - 0.05 * math.exp(-(a / 8) ** 2 - ((z - 6.4) / 0.3) ** 2)
        nerf = 0.03 if i % 2 else -0.02
        p = tronc_pt(a, z, off + gorge + nerf + (0.05 if t == 1.0 else 0))
        if z < 5.4 and abs(a) < 40:                         # la pointe du corset, étroite comme la taille, passe par-dessus la collerette
            for k in range(80):
                q = dome(0, k / 80, 0.46 + (off - 0.09))
                if q.z <= z:
                    y = -math.sqrt(max(0.0, q.y ** 2 - p.x ** 2))
                    p.y = min(p.y, y)
                    break
        return p
    ext = [[pt(c, t, 0.09) for c in cols + cols[:1]] for t in R]
    inte = [[pt(c, t, -0.02) for c in cols + cols[:1]] for t in R]
    nb = len(cols)

    def ton(i, j):
        k = min(j, nb - 1 - j)
        q = hasard(k, 7)
        if i == 6:
            return "ecorce_claire"
        if 4 <= i and k in (1, 2, 3):
            return "ecorce_claire" if k == 2 else "ecorce"
        if q > 0.45:
            return "ecorce_sombre"
        return "ecorce_claire" if q < -0.4 else "ecorce"
    f = []
    for i in range(len(R) - 1):
        for j in range(nb):
            quad(f, "Poitrine", ton(i, j), ext[i][j], ext[i][j + 1], ext[i + 1][j + 1], ext[i + 1][j])
    for i in range(3):                                      # dessous de la pointe, visible de bas
        for j in (0, 1, 2, 3, nb - 4, nb - 3, nb - 2, nb - 1):
            quad(f, "Poitrine", "ecorce_sombre", inte[i][j + 1], inte[i][j], inte[i + 1][j], inte[i + 1][j + 1])
    for j in range(nb):
        quad(f, "Poitrine", "ecorce_sombre", ext[-1][j], ext[-1][j + 1], inte[-1][j + 1], inte[-1][j])
        quad(f, "Poitrine", "ecorce_sombre", ext[0][j + 1], ext[0][j], inte[0][j], inte[0][j + 1])
    fa = f[0][2]
    if (fa[1] - fa[0]).cross(fa[2] - fa[0]).dot(V((0, -1, 0))) < 0:
        f = [(a, r, list(reversed(p))) for a, r, p in f]
    with fil(m, (0, YB, 4.4), (0, YB, 7.1), 0.9):
        m._verser(f)
    # nervures du corset : sillons sombres qui convergent vers la taille, arrondi sous la poitrine
    s = Surface(m, {"Poitrine"})
    for c in (1, -1):
        for pts in (((0.07, 6.3), (0.1, 5.7), (0.05, 4.95)), ((0.3, 5.98), (0.26, 5.5), (0.17, 5.0)), ((0.56, 6.05), (0.47, 5.6), (0.36, 5.12)), ((0.42, 6.86), (0.4, 6.5), (0.3, 6.2)),
                    ((0.62, 6.72), (0.62, 6.45), (0.5, 6.16)), ((0.14, 6.24), (0.4, 6.05), (0.74, 6.22))):
            q = [t for x, z in pts for t in [s.rayon((c * x, -4, z), (0, 1, 0))] if t]
            if len(q) == 3:
                p = [a + n * 0.014 for a, n in q]
                e = V((0, 0, 1)).cross(V((0, 1, 0))) if abs(p[0].x - p[2].x) < abs(p[0].z - p[2].z) else V((0, 0, 1))
                e = e * 0.022
                m._verser([("Poitrine", "fente", t if (t[1] - t[0]).cross(t[2] - t[0]).y < 0 else [t[0], t[2], t[1]]) for t in ([p[0], p[1] + e, p[1] - e], [p[2], p[1] + e, p[1] - e])])
    # peau : épaules, décolleté, clavicules
    zs = [6.05, 6.35, 6.62, 6.85, 7.04, 7.2, 7.36]
    CP = [0, 14, 30, 48, 68, 90, 115, 145, 180, -145, -115, -90, -68, -48, -30, -14]

    def chair(a, z):
        g = 0.17 * math.exp(-((abs(a) - 30) / 17) ** 2 - ((z - 6.45) / 0.3) ** 2)
        cl = 0.05 * math.exp(-((z - 7.04) / 0.06) ** 2) if 10 < abs(a) < 80 else 0
        return tronc_pt(a, z, g + cl)
    tapis(m, "Poitrine", [[chair(a, z) for a in CP] for z in zs], "peau")
    # cou
    L(m, "Cou", "peau", [((0, YB + 0.02, 7.16), 0.37, 0.35), ((0, YB - 0.02, 7.4), 0.29, 0.29), ((0, YB - 0.07, 7.72), 0.27, 0.28), ((0, YB - 0.1, 8.25), 0.29, 0.29)], n=9, debut="rien", fin="rien")


# ------------------------------------------------------------------------------------------------ tête

YT = -0.3


def tete(m):
    # calotte : chapeau violet strié qui couvre tout l'arrière du crâne
    def strie(f):
        k = int(math.degrees(math.atan2(f.h, f.c)) % 360 / 22.5)
        if f.p.z < 8.2:
            return "violet_sombre"
        return ("violet_clair", "violet", "rose_sombre", "violet_clair")[k % 4]
    L(m, "Tete", strie, [((0, YT + 0.32, 7.72), 0.3, 0.12, 0.2), ((0, YT + 0.18, 8.05), 0.58, 0.4, 0.55), ((0, YT + 0.08, 8.5), 0.8, 0.7, 0.86), ((0, YT + 0.05, 8.95), 0.87, 0.8, 0.96),
                         ((0, YT + 0.05, 9.38), 0.81, 0.78, 0.9), ((0, YT + 0.05, 9.72), 0.6, 0.62, 0.68), ((0, YT + 0.05, 9.92), 0.31, 0.34, 0.36), ((0, YT + 0.05, 9.98), 0, 0)],
      n=16, debut="plat", fin="pointe")
    # masque : bouclier pâle, encoche au front, menton en pointe
    A = [0, 9, 20, 32, 46, 61, 77]
    cols = [-a for a in reversed(A[1:])] + A
    sommet = {0: 9.34, 9: 9.5, 20: 9.8, 32: 9.7, 46: 9.62, 61: 9.42, 77: 9.12}
    menton = {0: 7.52, 9: 7.55, 20: 7.63, 32: 7.76, 46: 7.95, 61: 8.2, 77: 8.45}
    forme = [(7.5, 0.3, 0.95), (7.65, 0.5, 1.02), (7.9, 0.66, 1.08), (8.25, 0.82, 1.12), (8.7, 0.95, 1.14), (9.1, 0.98, 1.1), (9.45, 0.94, 1.0), (9.8, 0.82, 0.84)]
    T = [0, 0.1, 0.24, 0.38, 0.52, 0.66, 0.8, 0.92, 1]

    def pt(a, t, off):
        z = menton[abs(a)] + (sommet[abs(a)] - menton[abs(a)]) * t
        w, d = interp(forme, z)
        q = math.radians(a)
        nez = 0.05 * math.exp(-(a / 9) ** 2) * math.exp(-((z - 8.35) / 0.5) ** 2)
        arcade = 0.05 * math.exp(-((z - (8.95 + abs(a) * 0.006)) / 0.13) ** 2) if 8 < abs(a) < 60 else 0
        joue = 0.035 * math.exp(-((abs(a) - 40) / 14) ** 2 - ((z - 8.2) / 0.15) ** 2)
        k = off + nez + arcade + joue
        return V((math.sin(q) * (w + k), YT - math.cos(q) * (d + k), z))
    ext = [[pt(a, t, 0.0 if 0 < t < 1 else -0.03) for a in cols] for t in T]
    inte = [[pt(a, t, -0.13) for a in cols] for t in T]
    n = len(cols)

    def ton(i, j):
        k = min(j, n - 2 - j)
        return "masque_ombre" if k == 0 or (i == 0 and k < 4) or (i in (2, 3) and k == 1) else "masque"
    f = []
    for i in range(len(T) - 1):
        for j in range(n - 1):
            quad(f, "Tete", ton(i, j), ext[i][j], ext[i][j + 1], ext[i + 1][j + 1], ext[i + 1][j])
    for j in range(n - 1):
        quad(f, "Tete", "ecorce_sombre", ext[-1][j], ext[-1][j + 1], inte[-1][j + 1], inte[-1][j])
        quad(f, "Tete", "masque_ombre", ext[0][j + 1], ext[0][j], inte[0][j], inte[0][j + 1])
    for i in range(len(T) - 1):
        quad(f, "Tete", "ecorce_sombre", ext[i][0], ext[i + 1][0], inte[i + 1][0], inte[i][0])
        quad(f, "Tete", "ecorce_sombre", ext[i + 1][-1], ext[i][-1], inte[i][-1], inte[i + 1][-1])
    creux = [V((p.x * 0.72, YT + (p.y - YT) * 0.72, p.z - 0.12)) for p in inte[-1]]
    for j in range(n - 1):                                   # et rien d'ouvert entre le haut du masque et le crâne
        quad(f, "Tete", "ecorce_sombre", inte[-1][j], inte[-1][j + 1], creux[j + 1], creux[j])
    gosier = V((0, YT + 0.35, 8.05))                         # dessous du menton : rien d'ouvert sous le masque
    f += [("Tete", "masque_ombre", [inte[0][j + 1], inte[0][j], gosier]) for j in range(n - 1)]
    fa = f[n][2]
    if (fa[1] - fa[0]).cross(fa[2] - fa[0]).dot(V((0, -1, 0))) < 0:
        f = [(a, r, list(reversed(p))) for a, r, p in f]
    with fil(m, (0, YT, 7.5), (0, YT, 9.8), 0.9):
        m._verser(f)
    s = Surface(m, {"Tete"}, sauf=("violet", "violet_clair", "violet_sombre", "rose_sombre"))
    # quatre yeux en amande, coin extérieur relevé, cerne vert sombre
    amande = [(-1, -0.12), (-0.55, 0.42), (0.05, 0.62), (0.6, 0.55), (1, 0.32), (0.62, -0.22), (0.05, -0.52), (-0.55, -0.45)]
    for c, x, z, l, h, inc in ((c, *o) for c in (1, -1) for o in ((0.4, 8.44, 0.285, 0.21, 0.3), (0.385, 8.9, 0.235, 0.165, 0.38))):
        for role, e, rel, marge in (("cerne", 1.32, 0.0, 0.015), ("lueur", 0.92, 0.035, 0.035)):
            pts = [(c * (px * l * e * math.cos(inc) - py * h * e * math.sin(inc)), px * l * e * math.sin(inc) + py * h * e * math.cos(inc)) for px, py in amande]
            d = V((-c * 0.35, 1, 0))
            pastille(m, "Tete", role, s, V((c * x, YT - 1.1, z)) - d * 1.2, d, pts, releve=rel, marge=marge)
    # fentes du bois : front et joues
    for c in (1, -1):
        for x, z, lo, la in (((0.24, 9.5, 0.2, 0.017), (0.47, 9.38, 0.27, 0.018), (0.7, 9.2, 0.15, 0.014)) if c > 0 else ((0.17, 9.36, 0.12, 0.013), (0.38, 9.48, 0.24, 0.018), (0.63, 9.22, 0.2, 0.016))):
            pastille(m, "Tete", "ecorce", s, (c * x, -4, z), (0, 1, 0), [(0, -lo), (la, lo * 0.4), (c * 0.02, lo), (-la, lo * 0.4)], releve=0, marge=0.012)
        pastille(m, "Tete", "fente", s, (c * 0.56, -4, 8.06), (0, 1, 0), [(c * 0.07, 0.15), (c * 0.035, 0.02), (-c * 0.04, -0.15), (-c * 0.005, 0.05), (-c * 0.05, 0.11)], releve=0, marge=0.012)
    pastille(m, "Tete", "masque_ombre", s, (0, -4, 8.0), (0, 1, 0), [(0, 0.5), (0.02, 0.1), (0, -0.25), (-0.02, 0.1)], releve=0.012, marge=0.01)
    # oreilles
    for c in (1, -1):
        b, p = V((c * 0.78, YT + 0.2, 8.72)), V((c * 1.5, YT + 0.42, 9.2))
        bas, hau, mil = V((c * 0.86, YT + 0.12, 8.45)), V((c * 0.86, YT + 0.2, 9.0)), V((c * 1.12, YT + 0.16, 9.06))
        mil2 = V((c * 1.16, YT + 0.2, 8.74))
        tour = [bas, mil2, p, mil, hau, b + V((0, 0.05, 0.1))]
        ep = V((0, 0.13, 0))
        coeur = V((c * 1.0, YT + 0.27, 8.82))
        fr = []
        for i in range(6):
            a, q = tour[i], tour[(i + 1) % 6]
            am, qm = a.lerp(coeur, 0.3), q.lerp(coeur, 0.3)
            quad(fr, "Tete", "peau", a, q, qm, am)
            fr.append(("Tete", "oreille", [am, qm, coeur]))
            fr.append(("Tete", "peau", [q, a, coeur + ep * 1.4]))
        m._verser(orienter(fr))


def reduire_tete(m, k=0.91):
    """Tête un peu plus petite que tracée : proportion mesurée sur la vue principale."""
    c = V((0, YT, 9.93))
    for (art, _), bm in m.groupes.items():
        if art == "Tete":
            for v in bm.verts:
                v.co = c + (v.co - c) * k


def bois(m):
    def ton(f):
        return "ecorce_sombre" if f.h < -0.6 else ("ecorce_claire" if f.h > 0.1 or f.t > 0.8 else "ecorce")
    for c, x in COTES:
        art = "Bois" + c
        g = x > 0

        def P(a, y, z):
            return V((x * a * 0.96, y, z))
        m.pivot(art, P(0.62, -0.35, 9.42))
        merrain = [(P(0.42, -0.3, 9.25), 0.27, 0.27), (P(0.72, -0.36, 9.52), 0.25, 0.25), (P(1.2, -0.3, 9.86), 0.225, 0.22), (P(1.76, -0.08, 10.24), 0.22, 0.21), (P(2.2, 0.12, 10.72), 0.185, 0.18),
                   (P(2.36, 0.28, 11.24), 0.135, 0.13), (P(2.2, 0.4, 11.68), 0.075, 0.075), (P(2.02, 0.46, 12.0), 0, 0)]
        L(m, art, ton, merrain, n=7, k=2, debut="rien", fin="pointe", bruit=0.06, cote=(0, 1, 0))
        # andouillers : extérieur, bas ; intérieur (droite seulement, un champignon le remplace à gauche)
        L(m, art, ton, [(P(2.12, 0.1, 10.55), 0.13, 0.13), (P(2.56, 0.32, 10.68), 0.12, 0.12), (P(2.86, 0.5, 11.0), 0.075, 0.075), (P(2.95, 0.55, 11.34), 0, 0)], n=6, k=2, debut="rien", fin="pointe", cote=(0, 1, 0))
        L(m, art, ton, [(P(1.6, -0.12, 10.06), 0.12, 0.12), (P(2.02, -0.32, 9.84), 0.11, 0.11), (P(2.4, -0.4, 9.86), 0.075, 0.075), (P(2.66, -0.4, 10.08), 0, 0)], n=6, k=2, debut="rien", fin="pointe", cote=(0, 1, 0))
        if not g:
            L(m, art, ton, [(P(1.84, -0.02, 10.4), 0.12, 0.12), (P(1.6, -0.1, 10.78), 0.105, 0.105), (P(1.42, -0.12, 11.08), 0.065, 0.065), (P(1.38, -0.1, 11.36), 0, 0)], n=6, k=2, debut="rien", fin="pointe", cote=(0, 1, 0))
        # champignons posés comme sur la vue principale : 2 à droite, 3 à gauche
        champignon(m, art, P(1.02, -0.32, 9.85), P(0.95, -0.42, 10.34), 0.37 if g else 0.36, 0.4, 0.085, n=8, pois=4, k=1)
        if g:
            champignon(m, art, P(2.1, 0.1, 10.6), P(1.74, -0.05, 11.08), 0.33, 0.36, 0.075, n=8, pois=3, k=2, ventre=P(1.78, 0.0, 10.74))
            champignon(m, art, P(1.62, -0.16, 9.98), P(1.68, -0.42, 9.46), 0.4, 0.22, 0.09, n=8, pois=3, k=1)
        else:
            champignon(m, art, P(1.56, -0.18, 9.96), P(1.56, -0.3, 9.42), 0.24, 0.24, 0.055, n=7, pois=0, k=1)
        # petite fleur de mycélium qui luit sur le merrain
        o = P(1.56, -0.42, 10.2)
        for k in range(5):
            t = k / 5 * math.tau + 0.4
            e = V((math.cos(t), -0.45, math.sin(t))).normalized()
            l = V((-math.sin(t), 0, math.cos(t)))
            with m.art(art):
                m.plaque("chapeau_clair" if not g else "tache", [o + V((0, 0.12, 0)), o + e * 0.12 + l * 0.055, o + e * 0.24, o + e * 0.12 - l * 0.055], 0.03, normale=(0, -1, 0))


# ------------------------------------------------------------------------------------------------ bras


def plume_ecorce(o):
    """Feuille d'écorce : dessus clair, tranche moyenne, dessous sombre ; `o` = centre de l'épaule."""
    def ton(f):
        d = (f.p - o).length
        return "ecorce_claire" if d > 0.52 and f.i % 3 != 2 else ("ecorce" if d > 0.44 else "ecorce_sombre")
    return ton


def bras(m):
    for c, x in COTES:
        def P(a, y, z):
            return V((x * a, y, z))
        ep, co, po = P(0.98, YB - 0.02, 6.84), P(1.66, -0.3, 5.62), P(2.88, -0.72, 4.66)
        m.pivot("Epaule" + c, ep)
        m.pivot("Coude" + c, co)
        m.pivot("Main" + c, po)
        L(m, "Epaule" + c, "peau", [(P(0.8, YB, 6.92), 0.26, 0.27), (P(1.02, YB - 0.02, 6.78), 0.3, 0.3), (P(1.26, -0.2, 6.35), 0.245, 0.25), (P(1.5, -0.26, 5.92), 0.215, 0.22), (co, 0.19, 0.19),
                                    (co.lerp(po, 0.12), 0.15, 0.15)], n=8, debut="rond", fin="rond", cote=(0, 1, 0))
        # épaulière : trois feuilles d'écorce qui se chevauchent, pointe vers le bas et l'extérieur
        for y0, z0, y1, w, ep2, a0, a1 in ((0.0, 0.0, 0.0, 0.44, 0.1, -38, 118), (-0.2, -0.03, -0.3, 0.3, 0.08, -10, 128), (0.2, -0.04, 0.3, 0.3, 0.08, -10, 126), (-0.02, 0.1, -0.04, 0.34, 0.08, -62, 62)):
            sec = []
            for i, l in enumerate((0.55, 1.0, 0.95, 0.62, 0.0)):
                t = i / 4
                q = math.radians(a0 + (a1 - a0) * t)
                e = 0.46 + z0 + 0.06 * t
                sec.append((V((x * (0.98 + math.sin(q) * e), YB + y0 + (y1 - y0) * t, 6.72 + math.cos(q) * e)), w * l, ep2 * (1 - 0.6 * t)))
            L(m, "Epaule" + c, plume_ecorce(V((x * 0.98, YB, 6.72))), sec, k=2 if w > 0.35 else 1, n=6, debut="plat", fin="pointe", cote=(0, 1, 0), haut=(x, 0, 1))
        # gant d'écorce : manchette déchirée, tendons, deux épines
        art = "Coude" + c
        ax = (po - co).normalized()
        L(m, art, ecorce_peinte, [(co - ax * 0.12, 0.27, 0.27), (co + ax * 0.12, 0.275, 0.28), (co.lerp(po, 0.35), 0.235, 0.25), (co.lerp(po, 0.7), 0.19, 0.2), (po, 0.175, 0.17), (po + ax * 0.1, 0.13, 0.13)],
          n=8, debut="plat", fin="rond", bruit=0.07, cote=(0, 1, 0))
        lat = ax.cross(V((0, 1, 0))).normalized()
        if lat.z < 0:
            lat = -lat
        av = V((0, -1, 0))
        for t, lo, le in ((-92, 0.66, 0.25), (0, 0.34, 0.24), (180, 0.36, 0.24), (55, 0.26, 0.2)):
            q = math.radians(t)
            e = lat * math.sin(q) + av * math.cos(q)
            tg = e.cross(ax)
            b = co + ax * 0.32 + e * 0.2
            k0 = b - ax * lo * 0.55 + e * 0.14
            tip = b - ax * (lo + 0.12) + e * (0.1 if lo > 0.5 else 0.08)
            with m.art(art):
                m.loft([(b, le, 0.09), (k0, le * 0.72, 0.075), (tip, 0, 0)], "ecorce" if lo > 0.5 else "ecorce_claire", n=5, debut="rien", fin="pointe", cote=tg, haut=e)
        for t, lo in ((0.06, 0.66), (0.5, 0.5)):
            b = co.lerp(po, t) + lat * 0.12
            L(m, art, "ecorce_claire", [(b, 0.12, 0.12), (b + lat * lo * 0.5 + ax * 0.02, 0.075, 0.075), (b + lat * lo + ax * (-0.1 if t < 0.4 else 0.05), 0, 0)], n=5, debut="rien", fin="pointe", cote=(0, 1, 0))
        # main : paume, pouce, trois longs doigts-racines (décrits poignet en (2.72, -0.68, 4.72), puis agrandis)
        def Q(a, y, z):
            return po + V((x * (a - 2.72), y + 0.68, z - 4.72)) * 1.16
        art = "Main" + c
        L(m, art, ecorce_peinte, [(po - ax * 0.12, 0.15, 0.15), (po + ax * 0.14, 0.21, 0.17), (Q(3.06, -0.76, 4.5), 0.31, 0.19), (Q(3.32, -0.78, 4.36), 0.28, 0.15)], n=7, debut="rond", fin="rond", bruit=0.05, cote=(0, 1, 0))
        L(m, art, ecorce_peinte, [(Q(2.84, -0.86, 4.58), 0.15, 0.14), (Q(2.96, -1.04, 4.22), 0.12, 0.115), (Q(2.9, -1.12, 3.92), 0.11, 0.1), (Q(2.7, -1.12, 3.52), 0, 0)], n=5, debut="rien", fin="pointe", cote=(0, 1, 0))
        art = "Doigts" + c
        m.pivot(art, Q(3.3, -0.77, 4.4))
        for y0, pts in ((-0.94, ((3.24, 4.42), (3.66, 4.36), (3.92, 3.98), (4.08, 3.4))), (-0.77, ((3.26, 4.36), (3.6, 4.18), (3.72, 3.78), (3.66, 3.2))), (-0.58, ((3.2, 4.34), (3.44, 4.06), (3.44, 3.68), (3.28, 3.26)))):
            r = (0.135, 0.13, 0.105, 0)
            L(m, art, ecorce_peinte, [(Q(a, y0 + (0.02 if y0 > -0.7 else -0.02) * i, z), r[i], r[i] * 0.95) for i, (a, z) in enumerate(pts)], n=5, debut="rond", fin="pointe", cote=(0, 1, 0), bruit=0.05)


# ------------------------------------------------------------------------------------------------ dos


def dos(m):
    """Cinq grands chapeaux orange en grappe, et trois jeunes boutons rouges vus de face près du cou."""
    for n, p in (("DosG", (0.35, 0.42, 6.0)), ("DosD", (-0.35, 0.42, 6.0)), ("DosC", (0, 0.45, 5.95))):
        m.pivot(n, p)
    rouge = ("chapeau_rouge", "chapeau_rouge", "chapeau_sombre")
    champignon(m, "DosG", (0.3, 0.3, 5.98), (1.5, 1.25, 7.68), 0.72, 0.74, 0.17, n=11, axe=(0.12, 0.12, 1), ventre=(0.98, 1.02, 6.55), pois=5, k=3, anneau=True)
    champignon(m, "DosG", (0.36, 0.32, 5.86), (1.98, 1.5, 6.72), 0.58, 0.58, 0.14, n=10, axe=(0.3, 0.15, 1), ventre=(1.22, 1.28, 5.95), pois=5, k=3)
    champignon(m, "DosG", (0.36, 0.34, 5.78), (1.72, 1.55, 5.98), 0.3, 0.34, 0.09, n=8, axe=(0.4, 0.2, 1), ventre=(1.02, 1.2, 5.52), pois=3, k=2, tons=rouge)
    champignon(m, "DosG", (0.3, 0.25, 6.3), (0.86, 0.66, 7.42), 0.31, 0.34, 0.09, n=8, axe=(0.1, 0, 1), ventre=(0.7, 0.66, 6.75), pois=3, k=2, tons=rouge)
    champignon(m, "DosD", (-0.3, 0.3, 5.98), (-1.42, 1.25, 7.55), 0.68, 0.7, 0.165, n=11, axe=(-0.12, 0.12, 1), ventre=(-0.95, 1.02, 6.5), pois=5, k=3, anneau=True)
    champignon(m, "DosD", (-0.36, 0.32, 5.86), (-1.82, 1.45, 6.62), 0.53, 0.53, 0.13, n=10, axe=(-0.3, 0.15, 1), ventre=(-1.15, 1.25, 5.92), pois=5, k=3)
    champignon(m, "DosD", (-0.28, 0.25, 6.3), (-0.72, 0.68, 7.32), 0.27, 0.3, 0.085, n=8, axe=(-0.1, 0, 1), ventre=(-0.62, 0.68, 6.7), pois=3, k=2, tons=rouge)
    champignon(m, "DosC", (0.0, 0.32, 5.85), (-0.02, 1.62, 6.95), 0.55, 0.56, 0.15, n=10, axe=(0, 0.2, 1), ventre=(-0.05, 1.3, 6.1), pois=5, k=3)
    with m.miroir():                                        # deux souches pâles d'où partent les pieds
        L(m, "Poitrine", "pied", [((0.12, 0.3, 5.8), 0.2, 0.26), ((0.34, 0.46, 5.9), 0.24, 0.3), ((0.5, 0.4, 6.08), 0.14, 0.18)], n=7, cote=(0, 1, 0), bruit=0.06)


# ------------------------------------------------------------------------------------------------ ce que la robe cache


def gueule(m):
    """Phase 2 : large gueule dressée devant la souche, lèvres roses, deux rangs de crocs, fond de lumière rose."""
    y0, za = -0.08, 1.15
    m.pivot("Gueule", (0, 0.4, 1.7))
    m.pivot("Machoire", (0, 0.45, 1.05))
    for art, s in (("Gueule", 1), ("Machoire", -1)):
        rangs = []
        prof = ((0.75, 1.02, 0.55), (1.0, 1.0, 0.0), (1.12, 1.12, -0.2), (0.98, 0.95, -0.3), (0.82, 0.72, -0.12), (0.52, 0.46, 0.5))
        for kx, kz, dy in prof:
            rg = []
            for j in range(9):
                t = math.pi * j / 8
                rg.append(V((math.cos(t) * 1.16 * kx, y0 + dy + 0.25 * math.cos(t) ** 2, za + s * (math.sin(t) * (0.95 if s > 0 else 0.8) * kz + 0.04))))
            rangs.append(rg)
        f = []
        for i in range(len(rangs) - 1):
            for j in range(8):
                quad(f, art, ("violet_sombre", "violet", "gencive", "gencive", "gorge")[i], rangs[i][j], rangs[i][j + 1], rangs[i + 1][j + 1], rangs[i + 1][j])
        fa = f[2 * 8 * 2 + 8][2]
        if (fa[1] - fa[0]).cross(fa[2] - fa[0]).y > 0:
            f = [(a, r, list(reversed(p))) for a, r, p in f]
        m._verser(f)
        for j in range(7):
            t = math.pi * (j + 0.5 + (0.0 if s > 0 else 0.25)) / 7.4
            o = V((math.cos(t) * 1.16 * 0.9, y0 - 0.24 + 0.25 * math.cos(t) ** 2, za + s * math.sin(t) * (0.8 if s > 0 else 0.68)))
            lo = 0.62 if j in (1, 2, 4, 5) else 0.42
            d = V((-math.cos(t) * 0.45, -0.22, -s)).normalized()
            L(m, art, "dent", [(o - d * 0.12, 0.13, 0.11), (o + d * lo * 0.45, 0.095, 0.085), (o + d * lo, 0, 0)], n=5, debut="rien", fin="pointe")
    # cuvette sombre derrière les deux lèvres : la gueule reste fermée au fond et aux coins quand la mâchoire s'ouvre
    cuve = [[V((math.cos(k / 14 * math.tau) * 1.16 * q, y0 + dy + 0.2 * math.cos(k / 14 * math.tau) ** 2, za + math.sin(k / 14 * math.tau) * 0.88 * q)) for k in range(14)] for q, dy in ((1.0, 0.02), (0.86, 0.5))]
    f = []
    for a, b, c, d in ((cuve[0][k], cuve[0][(k + 1) % 14], cuve[1][(k + 1) % 14], cuve[1][k]) for k in range(14)):
        dedans = V((0, y0, za)) - (a + b + c + d) * 0.25
        if (b - a).cross(c - a).dot(dedans) < 0:
            a, b, c, d = b, a, d, c
        f += [("Gueule", "gorge", [a, b, c]), ("Gueule", "gorge", [a, c, d])]
    fond = V((0, y0 + 0.62, za))
    f += [("Gueule", "gorge", [p, q, fond] if (q - p).cross(fond - p).y < 0 else [q, p, fond]) for p, q in zip(cuve[1], cuve[1][1:] + cuve[1][:1])]
    m._verser(f)
    with m.art("Gueule"):
        c = V((0, y0 + 0.44, za))
        m.dome("lueur_rose", [c + V((math.cos(k / 10 * math.tau) * 0.66, 0.1 * math.cos(k / 10 * math.tau) ** 2, math.sin(k / 10 * math.tau) * 0.42)) for k in range(10)], (0, -1, 0), releve=0.1, fond=0)


def fleurs(m):
    """Fleurs saines : bouquet rangé dans la souche, il pousse par la taille quand la reine s'est affaissée (Fleurs monte de 4)."""
    m.pivot("Fleurs", (0, 0.15, 1.2))
    for i, (a, r, z, R) in enumerate(((20, 0.25, 2.55, 0.52), (150, 0.55, 2.2, 0.46), (-95, 0.62, 2.0, 0.48), (75, 0.8, 1.75, 0.44), (-35, 0.85, 1.5, 0.42), (-160, 0.78, 1.45, 0.4), (118, 0.98, 1.15, 0.4))):
        c = polaire(a, r, z, 0.15)
        n = (V((0, 0, 1)) + polaire(a, 0.75 * r)).normalized()
        R = min(R, 1.32 - r)
        t1 = n.cross(V((0.3, 0.1, 1))).normalized()
        t2 = n.cross(t1)
        L(m, "Fleurs", "feuille", [(polaire(a, r * 0.35, 0.2, 0.15), 0.06, 0.06), (c - n * 0.35, 0.05, 0.05), (c, 0.05, 0.05)], n=4, debut="rien", fin="rien")
        tour = []
        for k in range(10):
            t = k / 10 * math.tau + i
            tour.append(c + (t1 * math.cos(t) + t2 * math.sin(t)) * R * (0.5 if k % 2 else 1) + n * (0.02 if k % 2 else 0.16))
        role = ("creme", "rose_clair", "creme")[i % 3]
        m._verser([("Fleurs", role, [tour[k], tour[(k + 1) % 10], c + n * 0.06]) for k in range(10)] + [("Fleurs", "creme", [tour[(k + 1) % 10], tour[k], c - n * 0.06]) for k in range(10)])
        with m.art("Fleurs"):
            m.dome("pois", [c + (t1 * math.cos(k / 6 * math.tau) + t2 * math.sin(k / 6 * math.tau)) * R * 0.26 + n * 0.1 for k in range(6)], n, releve=0.1, fond=0)
            e = polaire(a, 1).normalized()
            l = V((0, 0, 1)).cross(e)
            q = c - n * 0.5
            m.plaque("feuille", [q, q + e * 0.16 + l * 0.1, q + e * 0.36 + V((0, 0, 0.12)), q + e * 0.16 - l * 0.1], 0.04, normale=V((0, 0, 1)))


def spores(m):
    """Signature : spores lumineuses en anneau autour du buste, comme sur la vue principale."""
    m.pivot("Spores", (0, 0, 6.6))
    for i in range(16):
        a = 34 + i * 19.5 + 7 * hasard(i, 2)
        r = 3.75 + 0.35 * hasard(i, 5)
        z = 6.9 + 1.0 * math.sin(math.radians(a * 2 + 30)) + 0.45 * hasard(i, 9)
        c, e = polaire(a, r, z), (0.15, 0.075, 0.11, 0.06)[i % 4]
        with m.art("Spores"):
            m.loft([(c - V((0, 0, e)), 0, 0), (c - V((0, 0, e * 0.45)), e * 0.85, e * 0.85), (c + V((0, 0, e * 0.45)), e * 0.85, e * 0.85), (c + V((0, 0, e)), 0, 0)] if e > 0.1 else [(c - V((0, 0, e)), 0, 0), (c, e * 0.9, e * 0.9), (c + V((0, 0, e)), 0, 0)], "lueur", n=6, debut="pointe", fin="pointe")


def modele(m):
    m.pivot("Racine", (0, 0, 0))
    m.pivot("Souche", (0, 0, 0))
    m.pivot("Bassin", (0, 0, 2.6))
    m.pivot("Poitrine", (0, -0.08, 5.15))
    m.pivot("Cou", (0, YB, 7.3))
    m.pivot("Tete", (0, YB - 0.1, 7.95))
    for a, n in ((0, "Petale1"), (36, "Petale2G"), (-36, "Petale2D"), (72, "Petale3G"), (-72, "Petale3D"), (126, "PetaleArG"), (-126, "PetaleArD")):
        m.pivot(n, dome(a, 0.12, -0.1))
    m.pivot2("Hanche", (0.5, 0, 2.2))                        # pas de jambes : pivots du morphotype gardés dans la souche
    m.pivot2("Genou", (0.5, 0, 1.2))
    souche(m)
    robe(m)
    buste(m)
    tete(m)
    reduire_tete(m)
    bois(m)
    bras(m)
    dos(m)
    gueule(m)
    fleurs(m)
    spores(m)


# ------------------------------------------------------------------------------------------------ animations
# Repère du jeu. `lever(a, t)` : fait monter de t degrés une pièce qui part du corps dans la direction a (0 devant, 90 sa gauche).

RAC = {i + 1: r[0] for i, r in enumerate(RACINES)}
PET = {"Petale1": 0, "Petale2G": 36, "Petale2D": -36, "Petale3G": 72, "Petale3D": -72, "PetaleArG": 126, "PetaleArD": -126}


def _mul(A, B):
    return [[sum(A[i][k] * B[k][j] for k in range(3)) for j in range(3)] for i in range(3)]


def _tour(axe, d):
    c, s = math.cos(math.radians(d)), math.sin(math.radians(d))
    return {"x": [[1, 0, 0], [0, c, -s], [0, s, c]], "y": [[c, 0, s], [0, 1, 0], [-s, 0, c]]}[axe]


def lever(a, t, pousse=0.0, haut=0.0, lacet=0.0):
    """(rx, ry, rz, tx, ty, tz) : lève de t degrés dans la direction a, pousse vers l'extérieur, monte, tourne autour de la verticale."""
    R = _mul(_mul(_tour("y", a + lacet), _tour("x", t)), _tour("y", -a))
    rx = math.degrees(math.asin(max(-1.0, min(1.0, -R[1][2]))))
    ry, rz = math.degrees(math.atan2(R[0][2], R[2][2])), math.degrees(math.atan2(R[1][0], R[1][1]))
    b = math.radians(a)
    return (rx, ry, rz, -math.sin(b) * pousse, haut, -math.cos(b) * pousse)


def deux(nom, *v):
    """Même geste des deux côtés, décrit pour la gauche."""
    v = tuple(v) + (0,) * (6 - len(v))
    return {nom + "G": v, nom + "D": (v[0], -v[1], -v[2], -v[3], v[4], v[5])}


def petales(t, decal=0.0, **sauf):
    """Tous les pétales levés de t degrés ; `decal` : l'arrière en plus ou en moins ; sauf Petale1=..., etc."""
    return {n: lever(a, sauf.get(n, t + decal * abs(a) / 126)) for n, a in PET.items()}


def racines(t, bout=0.0, pousse=0.0, **k):
    d = {}
    for i, a in RAC.items():
        q = 1 + 0.18 * hasard(i, 4)
        d[f"Tentacule{i}"] = lever(a, t * q, pousse, 1.5 * math.sin(math.radians(max(0, t))), **k)
        if i <= 5:
            d[BOUT[i]] = lever(a, bout * q)
    return d


def lances(t, sort, bout=0.0):
    """Racines-lances : chaque racine sort de la souche dans son axe (`sort` studs) et se dresse de t degrés."""
    d = {}
    for i, a in RAC.items():
        q = t * (1 + 0.16 * hasard(i, 4))
        k = sort * (1 + 0.2 * hasard(i, 8))
        d[f"Tentacule{i}"] = lever(a, q, k * math.cos(math.radians(q)), k * math.sin(math.radians(q)))
        if i in BOUT:
            d[BOUT[i]] = lever(a, bout)
    return d


def cycle(duree, pas, f):
    """Clés d'une boucle : f(phase 0..1) -> pose ; la dernière clé est la première."""
    return [(round(duree * i / pas, 4), f((i % pas) / pas), "lineaire") for i in range(pas + 1)]


def onde(p, dec=0.0):
    return math.sin((p - dec) * math.tau)


def _repos(p):
    s, r = onde(p), onde(p, 0.12)
    d = {"Bassin": (0, 0, 0.9 * onde(p, 0.3), 0, 0.05 * s, 0), "Poitrine": (1.6 * s, 0.8 * onde(p, 0.25), 0, 0, 0.05 * r, 0), "Cou": (-1.2 * s, 0, 0),
         "Tete": (-1.4 * r, 3.0 * onde(p, 0.4), 1.6 * onde(p, 0.2)), "BoisG": (0.8 * onde(p, 0.3), 0, 1.0 * r), "BoisD": (0.8 * onde(p, 0.35), 0, -1.0 * r),
         "DosG": (-2.2 * onde(p, 0.18), 0, 2.4 * onde(p, 0.25)), "DosD": (-2.2 * onde(p, 0.24), 0, -2.4 * onde(p, 0.3)), "DosC": (-3.0 * onde(p, 0.3), 0, 1.5 * onde(p, 0.1)),
         "Spores": (0, 30 * onde(p, 0.1), 0, 0, 0.35 * onde(p, 0.45), 0),
         "EpauleG": (1.5 * r, 0, -2.6 * s - 1), "EpauleD": (1.5 * r, 0, 2.6 * s + 1), "CoudeG": (2.5 * onde(p, 0.2), 0, -2.0 * r), "CoudeD": (2.5 * onde(p, 0.26), 0, 2.0 * r),
         "MainG": (0, 0, -5 * onde(p, 0.3)), "MainD": (0, 0, 5 * onde(p, 0.35)), "DoigtsG": (4 * onde(p, 0.4), 0, -7 * onde(p, 0.4)), "DoigtsD": (4 * onde(p, 0.45), 0, 7 * onde(p, 0.45))}
    for n, a in PET.items():
        d[n] = lever(a, 1.6 + 2.0 * onde(p, 0.08 + abs(a) / 700))
    for i, a in RAC.items():                                # le bout des racines tâte le sol, chacune son tour
        k = max(0.0, onde(p, i * 0.37))
        if i <= 5:
            d[BOUT[i]] = lever(a, 5 * k, lacet=3 * onde(p, i * 0.21))
        else:
            d[f"Tentacule{i}"] = lever(a, 1.5 * k, lacet=1.5 * onde(p, i * 0.21))
    return d


def _marche(p):
    """Elle glisse : les racines rampent en deux groupes alternés, le haut du corps reste royal, la robe suit en retard."""
    d = {"Souche": (0, 0, 0, 0, 0, 0.1 * onde(p * 2)), "Bassin": (1.2 * onde(p * 2, 0.1), 5 * onde(p, 0.05), 2.6 * onde(p), 0, 0.09 * onde(p * 2, 0.2), 0),
         "Poitrine": (-3.5 + 1.4 * onde(p * 2, 0.25), -6 * onde(p, 0.1), -2.2 * onde(p, 0.06)), "Cou": (2.0, 0, 0), "Tete": (1.2 - 1.2 * onde(p * 2, 0.35), 2.0 * onde(p, 0.1), -1.2 * onde(p, 0.15)),
         "BoisG": (1.6 * onde(p * 2, 0.5), 0, 0), "BoisD": (1.6 * onde(p * 2, 0.5), 0, 0), "DosG": (3.5 * onde(p * 2, 0.5), 0, 3 * onde(p, 0.2)), "DosD": (3.5 * onde(p * 2, 0.55), 0, 3 * onde(p, 0.2)),
         "DosC": (4 * onde(p * 2, 0.6), 0, 2 * onde(p, 0.25)), "EpauleG": (13 * onde(p, 0.05), 0, -5), "EpauleD": (-13 * onde(p, 0.05), 0, 5), "CoudeG": (6 + 8 * onde(p, 0.17), 0, 0), "CoudeD": (6 - 8 * onde(p, 0.17), 0, 0),
         "MainG": (-5 * onde(p, 0.27), 0, -4), "MainD": (5 * onde(p, 0.27), 0, 4), "DoigtsG": (0, 0, -6 + 5 * onde(p, 0.3)), "DoigtsD": (0, 0, 6 + 5 * onde(p, 0.3)),
         "Spores": (0, 14 * onde(p, 0.2), 0, 0, 0.2 * onde(p, 0.3), 0.35)}
    for n, a in PET.items():
        d[n] = lever(a, 3.0 + 3.4 * onde(p * 2, 0.3 + abs(a) / 500) + 3.0 * math.sin(math.radians(a)) * onde(p, 0.15) - 2.2 * math.cos(math.radians(a)))
    app = 0.62
    for i, a in RAC.items():
        u = (p + (0.0 if i in (1, 4, 5, 8) else 0.5)) % 1
        if u < app:
            z, h = (u / app - 0.5) * 2, 0.0                  # à l'appui : recule à vitesse constante
        else:
            s = (u - app) / (1 - app)
            z, h = 1 - 2 * s * s * (3 - 2 * s), math.sin(math.pi * s)
        co, si = math.cos(math.radians(a)), math.sin(math.radians(a))
        v = lever(a, 13 * h, lacet=16 * si * z)
        d[f"Tentacule{i}"] = (*v[:3], 0, 0.05 * h, 0.5 * z)
        if i <= 5:
            d[BOUT[i]] = lever(a, 9 * math.sin(math.pi * min(1, h)) - 7 * h, lacet=5 * si * z)
    return d


def fusion(*d):
    r = {}
    for x in d:
        r.update(x)
    return r


BUSTE_ZERO = {k: (0, 0, 0) for k in ("Bassin", "Poitrine", "Cou", "Tete", "BoisG", "BoisD", "DosG", "DosD", "DosC", "EpauleG", "EpauleD", "CoudeG", "CoudeD", "MainG", "MainD", "DoigtsG", "DoigtsD", "Gueule", "Machoire")}
GUEULE_CACHEE = {"Gueule": (0, 0, 0), "Machoire": (0, 0, 0)}


def gueule_ouverte(k, avance=1.0, lent=0.0):
    """La gueule sort de la souche et bâille de k degrés."""
    return {"Gueule": (k * 0.35, 0, 0, 0, 2.05 * avance, -2.2 * avance), "Machoire": (-k * 0.75, 0, 0, 0, -0.1 * avance, -0.05 * avance)}


OUVERTE = fusion(petales(26, 0, Petale1=74, Petale2G=62, Petale2D=62, Petale3G=40, Petale3D=40), gueule_ouverte(16))


def _phase2(p):
    d = _repos(p)
    m = 0.5 - 0.5 * math.cos(p * 2 * math.tau)
    d.update(petales(26 + 3 * onde(p * 2, 0.1), 0, Petale1=74 + 3 * onde(p * 2, 0.05), Petale2G=62 + 4 * onde(p * 2, 0.12), Petale2D=62 + 4 * onde(p * 2, 0.15), Petale3G=40 + 4 * onde(p * 2, 0.2),
                     Petale3D=40 + 4 * onde(p * 2, 0.22)))
    d.update(gueule_ouverte(16 - 12 * m))
    d.update(deux("Epaule", 12 + 2 * onde(p), 0, -16 - 3 * onde(p, 0.1)))
    d.update(deux("Coude", 14, 0, -10 - 3 * onde(p, 0.2)))
    d["Poitrine"] = (-6 + 2 * onde(p * 2), 0, 0)
    d["Tete"] = (5 - 2 * onde(p * 2, 0.1), 3 * onde(p, 0.3), 0)
    return d


# mort : le buste couché sur la pente de la robe, le front et les bois au sol, les bras tombés de chaque côté
MORT_CORPS = {"Bassin": (-7, 4, 4, 0, -1.6, 0), "Poitrine": (-104, 4, -6), "Cou": (-14, 0, 0), "Tete": (-6, 8, -8)}
MORT_FANE = {"DosG": (-38, 0, 34), "DosD": (-38, 0, -34), "DosC": (-44, 0, 0)}
MORT_BRAS = ((74, 0, -26), (10, 0, -6), (4, 0, 6))
MORT_FLEURS = (0, 0, 0, 0, 2.6, -1.0)

ANIMATIONS = {
    "repos": {"duree": 5.0, "boucle": True, "coller": False, "cles": cycle(5.0, 20, _repos)},
    "marche": {"duree": 1.6, "boucle": True, "coller": False, "filmer": 2, "cles": cycle(1.6, 24, _marche)},
    # Racines-lances : elle rentre ses racines, puis les projette en étoile, le bras gauche tendu (pose dessinée)
    "attaque": {"duree": 2.2, "boucle": False, "coller": False, "reperes": {"prepare": 0.0, "impact": 0.9, "fin": 2.2}, "cles": [
        (0, {}, "doux"),
        (0.45, fusion(racines(3, 9, -0.32), petales(-3), {
            "Bassin": (3, 10, 0, 0, -0.16, 0.1), "Poitrine": (7, 16, 3), "Cou": (-3, -8, 0), "Tete": (-5, -14, -4), "EpauleG": (18, 0, -38), "CoudeG": (52, 0, -10), "MainG": (18, 0, 0), "DoigtsG": (22, 0, 14),
            "EpauleD": (-14, 0, 8), "CoudeD": (12, 0, 4), "DoigtsD": (0, 0, -10), "DosG": (6, 0, 3), "DosD": (6, 0, -3), "DosC": (8, 0, 0)}), "sortie"),
        (0.78, fusion(racines(5, 13, -0.4), petales(-5), {
            "Bassin": (4, 13, 0, 0, -0.24, 0.14), "Poitrine": (9, 20, 4), "Tete": (-6, -18, -5), "EpauleG": (20, 0, -46), "CoudeG": (62, 0, -12), "MainG": (24, 0, 0), "DoigtsG": (30, 0, 20)}), "vif"),
        (0.9, fusion(lances(45, 2.6, -5), petales(17, 4), {
            "Bassin": (-6, -10, 3, 0, 0.14, -0.3), "Poitrine": (-14, -17, 7), "Cou": (4, 6, -2), "Tete": (9, 13, -4), "EpauleG": (26, 0, -58), "CoudeG": (-6, 0, 14), "MainG": (-16, 0, 4), "DoigtsG": (8, 0, -16),
            "EpauleD": (-8, 0, 20), "CoudeD": (-6, 0, 4), "MainD": (0, 0, -6), "DoigtsD": (0, 0, 16), "BoisG": (-5, 0, 0), "BoisD": (-5, 0, 0), "DosG": (-14, 0, -4), "DosD": (-14, 0, 4), "DosC": (-16, 0, 0)}), "depasse"),
        (1.12, fusion(lances(48, 2.7, -3), petales(11, 2), {"BoisG": (3, 0, 0), "BoisD": (3, 0, 0), "DosG": (7, 0, 2), "DosD": (7, 0, -2), "DosC": (9, 0, 0)}), "doux"),
        (1.4, fusion(lances(45, 2.6, -4), petales(8), {
            "Bassin": (-5, -9, 2, 0, 0.1, -0.24), "Poitrine": (-12, -16, 6), "Cou": (4, 6, -2), "Tete": (8, 13, -3), "EpauleG": (25, 0, -57), "CoudeG": (-5, 0, 12), "MainG": (-14, 0, 4), "DoigtsG": (10, 0, -10),
            "EpauleD": (-8, 0, 19), "CoudeD": (-6, 0, 4), "DoigtsD": (0, 0, 14), "DosG": (-2, 0, 0), "DosD": (-2, 0, 0), "DosC": (-3, 0, 0)}), "doux"),
        (2.2, {}, "doux")]},
    # Jet de spores en cloche : les chapeaux se tassent, puis crachent ; les deux bras montent (pose dessinée)
    "speciale": {"duree": 2.8, "boucle": False, "coller": False, "reperes": {"prepare": 0.0, "impact": 1.1, "fin": 2.8}, "cles": [
        (0, {}, "doux"),
        (0.55, fusion(petales(-6), racines(0, 5, -0.12), deux("Epaule", 30, 0, 6), deux("Coude", 42, 0, 26), deux("Main", 12, 0, 8), deux("Doigts", 10, 0, 26), {
            "Bassin": (0, 0, 0, 0, -0.22, 0), "Poitrine": (-13, 0, 0), "Cou": (-6, 0, 0), "Tete": (-11, 0, 0), "DosG": (-10, 0, 6, 0, -0.12, 0), "DosD": (-10, 0, -6, 0, -0.12, 0), "DosC": (-12, 0, 0, 0, -0.14, 0)}), "doux"),
        (0.95, fusion(petales(-8), deux("Epaule", 34, 0, 8), deux("Coude", 48, 0, 30), {
            "Bassin": (0, 0, 0, 0, -0.32, 0), "Poitrine": (-17, 0, 0), "Tete": (-14, 0, 0), "DosG": (-14, 0, 9, 0, -0.2, 0), "DosD": (-14, 0, -9, 0, -0.2, 0), "DosC": (-17, 0, 0, 0, -0.22, 0)}), "vif"),
        (1.1, fusion(petales(20, 5), racines(4, -2, 0.1), deux("Epaule", 6, 0, -96), deux("Coude", 8, 0, -17), deux("Main", -6, 0, 4), deux("Doigts", -8, 0, -46), {
            "Bassin": (0, 0, 0, 0, 0.2, 0), "Poitrine": (9, 0, 0), "Cou": (5, 0, 0), "Tete": (11, 0, 0), "BoisG": (-4, 0, -3), "BoisD": (-4, 0, 3), "DosG": (13, 0, -9, 0, 0.16, 0), "DosD": (13, 0, 9, 0, 0.16, 0), "DosC": (17, 0, 0, 0, 0.2, 0)}), "elastique"),
        (1.75, fusion(petales(9), racines(2, 0, 0.05), deux("Epaule", 5, 0, -92), deux("Coude", 6, 0, -14), deux("Main", -4, 0, 6), deux("Doigts", -6, 0, -40), {
            "Bassin": (0, 0, 0, 0, 0.08, 0), "Poitrine": (6, 0, 0), "Cou": (4, 0, 0), "Tete": (8, 0, 0), "BoisG": (1, 0, 0), "BoisD": (1, 0, 0), "DosG": (2, 0, -2), "DosD": (2, 0, 2), "DosC": (3, 0, 0)}), "doux"),
        (2.8, {}, "doux")]},
    "touche": {"duree": 0.6, "boucle": False, "coller": False, "cles": [
        (0, {}, "vif"),
        (0.1, fusion(petales(11, 5), deux("Epaule", -14, 0, -13), deux("Coude", 16, 0, 0), deux("Doigts", 0, 0, -16), {
            "Bassin": (4, 5, -2, 0, -0.06, 0.12), "Poitrine": (11, 9, -4), "Cou": (5, 0, 0), "Tete": (9, 8, -5), "BoisG": (-4, 0, 0), "BoisD": (-4, 0, 0), "DosG": (-10, 0, 5), "DosD": (-10, 0, 5), "DosC": (-12, 0, 0), "Spores": (0, -16, 0, 0, 0.2, 0)}), "doux"),
        (0.28, fusion(petales(-3), {"Bassin": (-1, -2, 1), "Poitrine": (-4, -3, 1), "Tete": (-5, -2, 2), "BoisG": (3, 0, 0), "BoisD": (3, 0, 0), "DosG": (6, 0, -2), "DosD": (6, 0, -2), "DosC": (7, 0, 0)}), "doux"),
        (0.6, {}, "doux")]},
    # Elle se fane, la robe retombe, puis des fleurs saines percent les pétales
    "mort": {"duree": 4.6, "boucle": False, "coller": False, "cles": [
        (0, {}, "sortie"),
        # le coup de grâce la redresse
        (0.3, fusion(petales(14, 6), deux("Epaule", -10, 0, -30), deux("Coude", 10, 0, -14), deux("Doigts", 0, 0, -28), {
            "Bassin": (3, -5, 0, 0, 0.1, 0), "Poitrine": (13, -8, 3), "Cou": (6, 0, 0), "Tete": (15, -8, 5), "DosG": (-9, 0, -4), "DosD": (-9, 0, 4), "DosC": (-10, 0, 0)}), "doux"),
        # la tige cède : la robe se referme et descend sur les racines
        (0.85, fusion(petales(-4), deux("Epaule", 5, 0, -8), deux("Coude", 14, 0, 4), {
            "Bassin": (-2, 0, 0, 0, -0.35, 0), "Poitrine": (-10, 3, -2), "Tete": (-10, 6, -8), "DosG": (4, 0, 8), "DosD": (4, 0, -8), "DosC": (-8, 0, 0), "Spores": (0, 12, 0, 0, -1.0, 0)}), "entree"),
        (1.35, fusion(petales(-8, -3), deux("Epaule", 24, 0, 2), deux("Coude", 14, 0, 10), {
            "Bassin": (-4, 4, 3, 0, -1.3, 0), "Poitrine": (-34, 4, -4), "Cou": (-10, 0, 0), "Tete": (-20, 8, -8), "DosG": (-4, 0, 6), "DosD": (-4, 0, -6), "DosC": (-10, 0, 0), "Spores": (0, 24, 0, 0, -3.4, 0)}), "entree"),
        # le buste bascule et se couche sur la robe, tête la première
        (1.95, fusion(petales(-3, -3), deux("Epaule", *MORT_BRAS[0]), deux("Coude", *MORT_BRAS[1]), deux("Main", *MORT_BRAS[2]), deux("Doigts", 0, 0, 8), MORT_CORPS, {"Spores": (0, 34, 0, 0, -5.2, 0)}), "rebond"),
        (2.5, fusion(petales(-3, -3), MORT_CORPS, MORT_FANE, {"Fleurs": (0, 0, 0)}), "doux"),
        # des fleurs saines percent son dos
        (3.4, {"Fleurs": MORT_FLEURS}, "doux"),
        (3.8, {"Fleurs": (*MORT_FLEURS[:4], MORT_FLEURS[4] - 0.15, MORT_FLEURS[5])}, "doux"),
        (4.6, fusion(petales(-3, -3), MORT_CORPS, MORT_FANE, {"Fleurs": (*MORT_FLEURS[:4], MORT_FLEURS[4] - 0.15, MORT_FLEURS[5]), "Spores": (0, 40, 0, 0, -5.3, 0)}), "doux")]},
    # Un champignon géant (robe fermée sur la souche) s'ouvre et révèle la reine
    "apparition": {"duree": 4.0, "boucle": False, "coller": False, "reperes": {"prepare": 0.0, "impact": 1.6, "fin": 4.0}, "cles": [
        (0, fusion(petales(-5), {"Bassin": (0, 0, 0, 0, 1.9, 0), "Poitrine": (0, 0, 0, 0, -6.3, 0), "Tete": (0, 0, 0), "Spores": (0, -60, 0, 0, -2.5, 0)},
                   deux("Epaule", 0, 0, -150), deux("Coude", 0, 0, 14), deux("Doigts", 0, 0, 20), deux("Bois", 0, 0, 36)), "doux"),
        (0.7, fusion(petales(-7), {"Bassin": (0, 6, 0, 0, 1.72, 0), "Poitrine": (0, 0, 0, 0, -6.12, 0)}), "doux"),
        (1.05, fusion(petales(2), {"Bassin": (0, -6, 0, 0, 2.0, 0), "Poitrine": (0, 0, 0, 0, -6.4, 0)}), "doux"),
        (1.42, fusion(petales(-11), {"Bassin": (0, 10, 0, 0, 1.55, 0), "Poitrine": (0, 0, 0, 0, -5.95, 0), "Spores": (0, -60, 0, 0, -2.5, 0)},
                      deux("Epaule", 0, 0, -150), deux("Bois", 0, 0, 36)), "vif"),
        (1.75, fusion(petales(72, 6), racines(9, 4, 0.2), {"Bassin": (0, -14, 0, 0, 0.9, 0), "Poitrine": (0, 0, 0, 0, -4.2, 0), "Tete": (-16, 0, 0), "Spores": (0, -20, 0, 0, 0.6, 0)}, deux("Epaule", 0, 0, -146), deux("Coude", 0, 0, 10)), "sortie"),
        (2.6, fusion(petales(58, 0), racines(2, 0, 0.05), {"Bassin": (0, 0, 0, 0, 0.12, 0), "Poitrine": (4, 0, 0, 0, 0.1, 0), "Cou": (2, 0, 0), "Tete": (-10, 0, 0), "DosG": (-12, 0, 8), "DosD": (-12, 0, -8), "DosC": (-14, 0, 0)},
                     deux("Epaule", 0, 0, -112), deux("Coude", 0, 0, -14), deux("Doigts", 0, 0, -30), deux("Bois", 0, 0, 14)), "doux"),
        (3.05, fusion(petales(-4, 0), {"Bassin": (0, 0, 0, 0, -0.14, 0), "Poitrine": (8, 0, 0), "Tete": (12, 0, 0), "DosG": (8, 0, -4), "DosD": (8, 0, 4), "DosC": (9, 0, 0), "Spores": (0, 26, 0, 0, 0.3, 0)},
                      deux("Epaule", 6, 0, -46), deux("Coude", 0, 0, -16), deux("Doigts", 0, 0, -26), deux("Bois", 0, 0, -4)), "doux"),
        (3.4, fusion(petales(5), {"Bassin": (0, 0, 0, 0, 0.04, 0), "Poitrine": (3, 0, 0), "Tete": (6, 0, 0)}, deux("Epaule", 3, 0, -20)), "doux"),
        (4.0, {}, "doux")]},
    # Floraison fatale : la robe s'épanouit en fleur, vague après vague, jusqu'à l'éclosion
    "ultime": {"duree": 4.2, "boucle": False, "coller": False, "reperes": {"prepare": 0.0, "impact": 2.4, "fin": 4.2}, "cles": [
        (0, {}, "doux"),
        (0.7, fusion(petales(-9), racines(2, 8, -0.3), deux("Epaule", 40, 0, 10), deux("Coude", 60, 0, 34), deux("Doigts", 10, 0, 30), {
            "Bassin": (0, 0, 0, 0, -0.3, 0), "Poitrine": (-20, 0, 0), "Cou": (-8, 0, 0), "Tete": (-18, 0, 0), "Spores": (0, 40, 0, 0, -1.6, 0), "DosG": (-12, 0, 10), "DosD": (-12, 0, -10), "DosC": (-16, 0, 0)}), "doux"),
        (1.25, fusion(petales(16, 10), {"Bassin": (0, 8, 0, 0, -0.1, 0), "Poitrine": (-10, -8, 0), "Tete": (-8, 0, 0), "Spores": (0, 80, 0, 0, -0.8, 0)}, deux("Epaule", 26, 0, -26), deux("Coude", 40, 0, 10)), "doux"),
        (1.7, fusion(petales(8, 0), {"Bassin": (0, -8, 0, 0, -0.16, 0), "Poitrine": (-13, 8, 0)}), "doux"),
        (2.2, fusion(petales(30, 8), gueule_ouverte(0, 0.3), racines(6, 6, -0.1), {"Bassin": (0, 6, 0, 0, -0.05, 0), "Poitrine": (-8, -4, 0), "Tete": (-6, 0, 0), "Spores": (0, 120, 0, 0, 0, 0)}, deux("Epaule", 20, 0, -50), deux("Coude", 24, 0, -8)), "vif"),
        (2.4, fusion(petales(66, 4), gueule_ouverte(18, 1.0), racines(14, 8, 0.3), deux("Epaule", 0, 0, -72), deux("Coude", -8, 0, -16), deux("Main", 0, 0, -12), deux("Doigts", -6, 0, -42), {
            "Bassin": (0, 0, 0, 0, 0.3, 0), "Poitrine": (13, 0, 0), "Cou": (8, 0, 0), "Tete": (18, 0, 0), "BoisG": (-5, 0, -4), "BoisD": (-5, 0, 4), "DosG": (12, 0, -12), "DosD": (12, 0, 12), "DosC": (16, 0, 0), "Spores": (0, 160, 0, 0, 1.0, 0)}), "elastique"),
        (3.2, fusion(petales(54, 4), gueule_ouverte(12, 0.9), racines(9, 4, 0.2), deux("Epaule", 0, 0, -66), deux("Coude", -4, 0, -14), deux("Main", 0, 0, -8), deux("Doigts", -4, 0, -30), {
            "Bassin": (0, 0, 0, 0, 0.16, 0), "Poitrine": (9, 0, 0), "Cou": (5, 0, 0), "Tete": (12, 0, 0), "BoisG": (0, 0, 0), "BoisD": (0, 0, 0), "DosG": (2, 0, -4), "DosD": (2, 0, 4), "DosC": (3, 0, 0), "Spores": (0, 200, 0, 0, 0.6, 0)}), "doux"),
        (4.2, fusion(petales(0), racines(0), {k: (0, 0, 0) for k in BUSTE_ZERO}, {"Spores": (0, 360, 0)}), "doux")]},
    # Phase 2 : la robe s'ouvre sur la gueule, qui reste ouverte (enchaîner sur repos_colere)
    "colere": {"duree": 3.0, "boucle": False, "coller": False, "reperes": {"prepare": 0.0, "impact": 1.2, "fin": 3.0}, "cles": [
        (0, {}, "doux"),
        (0.4, fusion(petales(-7), deux("Epaule", 26, 0, 4), deux("Coude", 50, 0, 20), deux("Doigts", 0, 0, 24), {"Bassin": (0, 4, 1.5, 0, -0.2, 0), "Poitrine": (-16, 4, 2), "Cou": (-6, 0, 0), "Tete": (-16, 6, 4)}), "lineaire"),
        *[(0.4 + 0.1 * i, {"Bassin": (0, 4 * (-1) ** i, 1.8 * (-1) ** i, 0, -0.2 - 0.02 * i, 0), "Poitrine": (-17 - i * 0.4, 5 * (-1) ** i, 2.5 * (-1) ** i), "Tete": (-17, 7 * (-1) ** i, 4 * (-1) ** i), **petales(-7 + 3 * (i % 2) + i * 0.6)}, "lineaire") for i in range(1, 7)],
        (1.2, fusion(petales(38, 0, Petale1=92, Petale2G=78, Petale2D=78, Petale3G=54, Petale3D=54), gueule_ouverte(30, 1.1), racines(12, 5, 0.2), deux("Epaule", 16, 0, -52), deux("Coude", 26, 0, -20), deux("Main", 0, 0, -6), deux("Doigts", 10, 0, -14), {
            "Bassin": (3, 0, 0, 0, 0.16, 0), "Poitrine": (10, 0, 0), "Cou": (6, 0, 0), "Tete": (16, 0, 0), "BoisG": (-4, 0, 0), "BoisD": (-4, 0, 0), "DosG": (12, 0, -10), "DosD": (12, 0, 10), "DosC": (14, 0, 0)}), "elastique"),
        (1.21, racines(12, 5, 0.2), "doux"),                 # les racines ne rebondissent pas : elles passeraient sous le sol
        (1.75, fusion(petales(30, 0, Petale1=80, Petale2G=68, Petale2D=68, Petale3G=45, Petale3D=45), gueule_ouverte(26, 1.05), {"Tete": (12, 0, 0), "Poitrine": (6, 0, 0), "DosG": (0, 0, 0), "DosD": (0, 0, 0), "DosC": (0, 0, 0)}), "entree"),
        (1.95, gueule_ouverte(-6, 1.1), "doux"),
        (2.2, gueule_ouverte(28, 1.05), "entree"),
        (2.4, fusion(gueule_ouverte(-6, 1.1), {"Poitrine": (-4, 0, 0), "Tete": (4, 0, 0)}), "doux"),
        (3.0, _phase2(0.0), "doux")]},
    "repos_colere": {"duree": 5.0, "boucle": True, "coller": False, "cles": cycle(5.0, 20, _phase2)},
}

# ------------------------------------------------------------------------------------------------ effets
_VERT, _ROSE, _CLAIR, _TERRE = (125, 255, 138), (255, 109, 182), (214, 255, 200), (90, 62, 43)


def couche(kind, anchor, joint, repere, texture, color, size, duration, color2=None, offset=None, **k):
    d = {"kind": kind, "anchor": anchor, "joint": joint, "texture": texture, "color": color, "size": size, "duration": duration, **k}
    if repere:
        d["repere"] = repere
    if color2:
        d["color2"] = color2
    if offset:
        d["offset"] = offset
    return d


EFFETS = {
    f"aura_{ID}": {"layers": [                               # signature : spores luminescentes permanentes
        couche("aura", "caster", "Poitrine", None, "spark", _VERT, 0.4, 3.0, _CLAIR, (0, 1.2, 1.6), count=5, speed=1.8, loop=True),
        couche("orbit", "caster", "Spores", None, "orb", _VERT, 4.0, 4.0, _CLAIR, count=8, speed=1, loop=True),
        couche("aura", "ground", "Souche", None, "spark", _VERT, 0.45, 2.5, _CLAIR, count=6, speed=1.0, loop=True)]},
    f"attack_{ID}": {"layers": [                             # racines-lances en étoile
        couche("decal", "ground", "Souche", "prepare", "rune", _VERT, 14, 0.9),
        couche("burst", "ground", "Souche", "impact", "shard", _TERRE, 1.3, 0.7, (148, 112, 79), count=26, speed=17),
        couche("burst", "ground", "Souche", "impact", "spark", _VERT, 0.9, 0.8, _CLAIR, count=22, speed=13),
        couche("shockwave", "ground", "Souche", "impact", "smoke", _VERT, 15, 0.55),
        couche("shake", "caster", "Souche", "impact", "spark", _VERT, 0.6, 0.3)]},
    f"special_{ID}": {"layers": [                            # jet de spores en cloche, flaques toxiques qui restent
        couche("burst", "caster", "DosG", "impact", "orb", _ROSE, 0.9, 1.3, (178, 58, 122), (-1.6, 4.4, 0.4), count=20, speed=9),
        couche("burst", "caster", "DosD", "impact", "orb", _VERT, 0.9, 1.3, _CLAIR, (1.6, 4.4, 0.4), count=20, speed=9),
        couche("projectile", "caster", "DosC", "impact", "orb", _VERT, 1.6, 1.0, _ROSE, (0, 2.2, 0.5)),
        couche("decal", "target", "Souche", "impact", "drop", _VERT, 8, 6.0, delay=1.0),
        couche("burst", "target", "Souche", "impact", "smoke", (90, 190, 105), 1.8, 1.4, delay=1.0, count=10, speed=4)]},
    f"ultimate_{ID}": {"layers": [                           # huit bulbes au sol autour d'elle, puis l'éclosion
        couche("orbit", "ground", "Souche", "prepare", "orb", _ROSE, 5.6, 2.4, _VERT, (0, 0.8, 0), count=8, speed=0),
        couche("decal", "ground", "Souche", "prepare", "rune", (178, 58, 122), 16, 2.4),
        couche("burst", "caster", "Bassin", "impact", "spark", _ROSE, 1.3, 1.2, _VERT, count=36, speed=18),
        couche("shockwave", "ground", "Souche", "impact", "spark", _ROSE, 26, 0.8),
        couche("shake", "caster", "Souche", "impact", "spark", _ROSE, 1.0, 0.5)]},
    f"death_{ID}": {"layers": [                              # les spores s'éteignent, des pétales sains s'envolent
        couche("burst", "caster", "Poitrine", None, "smoke", (111, 52, 127), 1.8, 1.6, (90, 62, 43), delay=0.9, count=12, speed=3),
        couche("burst", "caster", "Spores", None, "spark", _VERT, 0.7, 1.8, _CLAIR, delay=0.3, count=18, speed=5),
        couche("burst", "caster", "Bassin", None, "spark", (242, 215, 192), 0.6, 1.8, (255, 159, 67), delay=2.6, count=24, speed=5)]},
    f"apparition_{ID}": {"animation": "apparition", "layers": [
        couche("burst", "caster", "Souche", "impact", "smoke", (120, 200, 130), 2.6, 1.8, _CLAIR, (0, 4.5, 0), count=26, speed=9),
        couche("burst", "caster", "Souche", "impact", "spark", _VERT, 0.9, 1.8, _CLAIR, (0, 5, 0), count=34, speed=12),
        couche("shockwave", "ground", "Souche", "impact", "spark", _VERT, 18, 0.8),
        couche("shake", "caster", "Souche", "impact", "spark", _VERT, 0.6, 0.4)]},
    f"colere_{ID}": {"animation": "colere", "layers": [      # la robe s'ouvre : lumière rose
        couche("flash", "caster", "Gueule", "impact", "spark", _ROSE, 5, 0.6, offset=(0, -0.5, -1.0)),
        couche("burst", "caster", "Gueule", "impact", "spark", _ROSE, 0.9, 1.2, (178, 58, 122), (0, -0.5, -1.0), count=30, speed=12),
        couche("shockwave", "ground", "Souche", "impact", "spark", _ROSE, 18, 0.7),
        couche("shake", "caster", "Souche", "impact", "spark", _ROSE, 0.8, 0.5)]},
}

THEME = "poison"
JEU = {"m1": "griffes", "allure": "glissant", "cone": {"variante": "souffle", "effet": "poison"}, "charge": {"variante": "ruee"}}
