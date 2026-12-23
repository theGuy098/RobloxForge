"""Le Colosse : gardien géant de l'Âge des Sceaux, articulé. Poses : `couche` (Val d'Aube) et `debout` (Jardin des Idoles).

Le corps est décrit debout, bras pendants (face vers -Y, sa droite vers -X, semelles à z = 0, environ 300 studs avec
le nimbe). Chaque morceau appartient à un os ; une pose = des rotations d'os. La main droite est un modèle à part,
fermée ou ouverte, parce qu'elle s'ouvrira un jour.
"""
from val_daube_nature_socle import *  # noqa: F401,F403

MATS = {
    "Rock": (IVOIRE, "Limestone", "pierre_lisse"), "RockB": (IVOIRE_B, "Limestone", "pierre_lisse"),
    "Trim": (METAL, "Metal", "metal_martele"), "Accent": (OR_MAT, "Metal", None),
    "Moss": ((150, 148, 96), "Grass", "gazon"), "Earth": (TERRE, "Ground", None),
}
FACE, DOS = -math.pi / 2, math.pi / 2

# os : (parent, articulation)
OS = {
    "racine": (None, (0, 0, 0)), "bassin": ("racine", (0, 0, 140)), "buste": ("bassin", (0, 2, 160)),
    "tete": ("buste", (0, 2, 240)), "nimbe": ("buste", (0, 24, 262)), "nimbe_c": ("racine", (0, 0, 0)),
    "epaule_d": ("buste", (-55, 2, 219)), "epaule_g": ("buste", (55, 2, 219)),
    "bras_d": ("buste", (-55, 2, 219)), "avant_d": ("bras_d", (-58, 2, 160)), "main_d": ("avant_d", (-58, 2, 104)),
    "bras_g": ("buste", (55, 2, 219)), "avant_g": ("bras_g", (58, 2, 160)), "main_g": ("avant_g", (58, 2, 104)),
    "cuisse_d": ("bassin", (-21, 0, 140)), "jambe_d": ("cuisse_d", (-23, 0, 78)), "pied_d": ("jambe_d", (-23, 2, 16)),
    "cuisse_g": ("bassin", (21, 0, 140)), "jambe_g": ("cuisse_g", (23, 0, 78)), "pied_g": ("jambe_g", (23, 2, 16)),
    "tablier": ("bassin", (0, -16, 142)),
}
# pose : os -> (rx, ry, rz) en degrés ; "racine" a aussi une translation ; nimbe_c = (rotation, translation) absolue
POSES = {
    "couche": {
        "racine": ((-90, 0, 0), (0, -150, 21)), "roulis": -7,
        "buste": (4, 2, 3), "tete": (-10, 6, -52),
        "epaule_d": (0, 46, 0), "bras_d": (-3, 86, 0), "avant_d": (3, 12, 0), "main_d": (6, 0, 0),
        "epaule_g": (0, -38, 0), "bras_g": (15, -70, 0), "avant_g": (3, -50, 0), "main_g": (0, -8, 0),
        "cuisse_d": (3, 7, -10), "jambe_d": (3, 0, 0), "pied_d": (22, 0, -16),
        "cuisse_g": (-54, -7, 6), "jambe_g": (110, 0, 0), "pied_g": (32, 0, 0),
        "tablier": (3, -4, 0), "nimbe": (0, 0, 0),
        "nimbe_c": ((8, 28, 28), (92, 92, -4)),
    },
    "debout": {
        "racine": ((0, 0, 0), (0, 0, 0)), "roulis": 0,
        "buste": (0, 0, 0), "tete": (7, 0, 0),
        "epaule_d": (-6, 34, 0), "epaule_g": (-6, -34, 0), "bras_d": (-14, 62, 0), "avant_d": (-10, 8, 0), "main_d": (4, 0, 0),
        "bras_g": (-14, -62, 0), "avant_g": (-10, -8, 0), "main_g": (4, 0, 0),
        "cuisse_d": (0, 4, 0), "jambe_d": (0, -4, 0), "cuisse_g": (0, -4, 0), "jambe_g": (0, 4, 0),
        "tablier": (0, 0, 0), "nimbe": (0, 0, 0), "nimbe_c": None,
    },
}


def matrices(pose):
    p, r = POSES[pose], {}

    def rot(d):
        return Euler([math.radians(a) for a in d]).to_matrix().to_4x4()
    for os_, (parent, j) in OS.items():
        T, Ti = Matrix.Translation(j), Matrix.Translation([-a for a in j])
        if os_ == "racine":
            d, t = p[os_]
            r[os_] = Matrix.Translation(t) @ Matrix.Rotation(math.radians(p["roulis"]), 4, "Y") @ rot(d)
        elif os_ == "nimbe_c":
            r[os_] = r["nimbe"] if p[os_] is None else Matrix.Translation(p[os_][1]) @ rot(p[os_][0]) @ Matrix.Translation([-a for a in OS["nimbe"][1]])
        else:
            r[os_] = r[parent] @ T @ rot(p.get(os_, (0, 0, 0))) @ Ti
    return r


GROUPES = {
    "haut": {"buste", "nimbe", "nimbe_c", "epaule_d", "epaule_g", "bras_d", "bras_g", "avant_d", "avant_g", "main_g"},
    "bas": {"bassin", "tablier", "cuisse_d", "cuisse_g", "jambe_d", "jambe_g", "pied_d", "pied_g"},
    "tete": {"tete"}, "main": {"main_d"},
}


class Corps:
    """Reçoit les morceaux au repos puis les place selon la pose."""

    def __init__(self, M, pose, garde=None):
        self.M, self.mat, self.garde = M, matrices(pose), garde
        self.s = 0

    def met(self, os_, piece, m, budget=None, use=0.0, ech=7.0, eclat=0.0):
        self.s += 1
        if self.garde and os_ not in self.garde:
            return m
        if use:
            m.bruite(use, ech, self.s, 3)
        if eclat:
            m.eclats(eclat, ech * 0.8, self.s + 50)
        if budget:
            m.alleger(budget)
        return self.M.met(piece, m.va(self.mat[os_]))

    def col(self, os_, c, t):
        if self.garde and os_ not in self.garde:
            return
        self.M.colm(self.mat[os_] @ Matrix.Translation(c), t)

    def pt(self, os_, p):
        return self.mat[os_] @ Vector(p)


def anneau(z, rx, ry, cx, cy, e=2.6, r=1.1, n=28):
    """Cercle de métal forgé : bandeau plat à deux bourrelets."""
    pr = [(-1.5, -0.6), (-1.5, 0.55), (-0.9, 0.95), (-0.45, 0.45), (0.45, 0.45), (0.9, 0.95), (1.5, 0.55), (1.5, -0.6)]
    P = np.array([np.concatenate([section(rx + b * r, ry + b * r, e, n)[0] + (cx, cy), np.full((n, 1), z + a * r)], 1) for a, b in pr])
    return grille_maille(P, True)


def filets(prof, traces, e, larg=0.55, haut=0.35, n=20):
    """Incrustations de métal sur un fourreau : traces = fonctions s (0..1) -> (angle, v)."""
    K = interp(prof, 60)
    r = Maille(np.zeros((0, 3)), [])

    def pt(a, v, sup):
        z, rx, ry, cx, cy = (np.interp(v * 59, np.arange(60), K[:, i]) for i in range(5))
        k = (abs(math.cos(a)) ** e + abs(math.sin(a)) ** e) ** (-1 / e)
        return Vector(((rx + sup) * k * math.cos(a) + cx, (ry + sup) * k * math.sin(a) + cy, z))
    for f in traces:
        P = [pt(*f(i / (n - 1)), 0.0) for i in range(n)]
        H = [pt(*f(i / (n - 1)), haut + 0.35) for i in range(n)]
        V, F = [], []
        for i in range(n):
            t = (P[min(i + 1, n - 1)] - P[max(i - 1, 0)]).normalized()
            m = (H[i] - P[i]).normalized()
            c = t.cross(m).normalized() * larg
            V += [P[i] + c - m * 0.5, H[i] + c * 0.4, H[i] - c * 0.4, P[i] - c - m * 0.5]
        for i in range(n - 1):
            F += [(4 * i + k + 4, 4 * i + k + 5, 4 * i + k + 1, 4 * i + k) for k in range(3)]
        r.plus(Maille([tuple(v) for v in V], F))
    return r


def arc_plaque(prof, a0, a1, ep, nu=40, nv=30, e=2.6, relief=None, casse=None, s=0):
    """Plaque d'armure : portion angulaire a0..a1 de sections (z, rx, ry, cx, cy). casse(u, v, bruit) -> vrai = arraché."""
    K = interp(prof, nv)
    A = np.linspace(a0, a1, nu)
    P = np.empty((nv, nu, 3))
    c, si = np.cos(A), np.sin(A)
    k = (np.abs(c) ** e + np.abs(si) ** e) ** (-1 / e)
    for j, (z, rx, ry, cx, cy) in enumerate(K):
        sup = relief(np.linspace(-1, 1, nu), j / (nv - 1)) if relief else 0
        P[j, :, 0], P[j, :, 1], P[j, :, 2] = (rx + sup) * k * c + cx, (ry + sup) * k * si + cy, z
    masque = None
    if casse:
        U, W = np.meshgrid(np.linspace(-1, 1, nu - 1), np.linspace(0, 1, nv - 1))
        b = bruit(np.stack([U.ravel() * 3, W.ravel() * 3, np.full(U.size, s)], 1), 0.8, s).reshape(U.shape)
        masque = casse(U, W, b)
    return coque(P, ep, masque)


# ------------------------------------------------------------------ morceaux

def tete(C):
    cx, cy, cz, H = 0, -1, 262, 21.0
    nu, nv = 150, 190
    u, v = np.meshgrid(np.linspace(-1, 1, nu), np.linspace(-1, 1, nv))
    w = np.interp(v, [-1, -0.86, -0.6, -0.3, 0.1, 0.5, 0.8, 1], [5.2, 8.6, 12.2, 14.6, 16.2, 16.2, 14.6, 11.5])
    d = np.interp(v, [-1, -0.8, -0.45, 0, 0.4, 0.75, 1], [14.5, 16.6, 17.2, 17.4, 17.6, 16.2, 12.5])
    ker = np.hanning(17) / np.hanning(17).sum()
    w = np.apply_along_axis(lambda x: np.convolve(np.pad(x, 8, "edge"), ker, "valid"), 0, w)
    d = np.apply_along_axis(lambda x: np.convolve(np.pad(x, 8, "edge"), ker, "valid"), 0, d)
    a = u * math.radians(86)
    x, y = w * np.sin(a), -d * np.cos(a) ** 0.8
    X = x / 16.2
    aX = np.abs(X)
    dy = np.zeros_like(X)
    sourcil = 0.27 - 0.55 * (aX - 0.42) ** 2                                  # arcade
    dy += 1.7 * lisse(-0.05, 0.02, v - sourcil) * np.exp(-((v - sourcil) / 0.16) ** 2) * lisse(0.95, 0.6, aX)
    dy -= 3.4 * bosse(aX, 0.42, 0.25) * bosse(v, 0.12, 0.13)                  # orbite
    dy += 2.7 * np.clip(1 - ((aX - 0.42) / 0.235) ** 2 - ((v - 0.085) / 0.115) ** 2, 0, 1) ** 0.6  # paupière close
    cil = 0.025 + 0.9 * (aX - 0.42) ** 2
    dy -= 1.1 * bosse(v, cil, 0.013) * lisse(0.24, 0.19, np.abs(aX - 0.42))
    dy += 0.7 * bosse(v, cil + 0.025, 0.013) * lisse(0.25, 0.2, np.abs(aX - 0.42))
    dy -= 0.5 * bosse(v, 0.19 - 0.5 * (aX - 0.42) ** 2, 0.012) * lisse(0.24, 0.18, np.abs(aX - 0.42))
    long_ = np.interp(v, [-0.25, -0.19, -0.12, 0.1, 0.28, 0.42], [0, 5.6, 6.2, 3.8, 1.9, 0])        # nez droit
    lar = np.interp(v, [-0.2, -0.1, 0.1, 0.3], [0.125, 0.11, 0.085, 0.12])
    dy += long_ * np.exp(-(aX / lar) ** 4)
    dy += 1.7 * bosse(aX, 0.135, 0.05) * bosse(v, -0.17, 0.045)
    dy += 1.6 * bosse(X, 0, 0.32) * bosse(v, -0.45, 0.17)                     # bouche calme
    bouche = -0.425 + 0.18 * X ** 2 - 0.03 * bosse(X, 0, 0.05)
    dy += 1.1 * bosse(v, bouche + 0.042, 0.03) * lisse(0.27, 0.1, aX) + 1.4 * bosse(v, bouche - 0.05, 0.035) * lisse(0.22, 0.08, aX)
    dy -= 1.5 * bosse(v, bouche, 0.014) * lisse(0.27, 0.22, aX)
    dy -= 0.6 * bosse(aX, 0.035, 0.03) * bosse(v, -0.31, 0.06) * -1
    dy -= 0.9 * bosse(X, 0, 0.25) * bosse(v, -0.6, 0.05)
    dy += 1.6 * bosse(X, 0, 0.2) * bosse(v, -0.8, 0.14)                       # menton
    dy += 1.5 * bosse(aX, 0.7, 0.2) * bosse(v, -0.02, 0.14) - 1.1 * bosse(aX, 0.62, 0.17) * bosse(v, -0.36, 0.17)
    dy += 0.7 * bosse(aX, 0.0, 0.02) * lisse(0.42, 0.5, v) + 0.5 * bosse(aX, 0.16 + (v - 0.45) * 0.7, 0.02) * lisse(0.42, 0.5, v)  # front gravé
    P = np.stack([x + cx, y - dy + cy, v * H + cz], 2)
    b = bruit(P[:-1, :-1].reshape(-1, 3), 9, 5, 3).reshape(nv - 1, nu - 1)
    U, W = u[:-1, :-1], v[:-1, :-1]
    trou = (U - 0.62) * 1.1 + (W - 0.42) * 0.9 + b * 0.22 > 0.16              # tempe gauche arrachée : le métal dessous
    C.met("tete", "Rock", coque(P, 1.6, trou), 8600, 0.12, 6)
    # noyau de métal et cou
    C.met("tete", "Trim", fourreau([(238, 10, 12, 0, 1), (246, 12, 15, 0, 1), (262, 14.6, 15.6, 0, 1), (278, 13.4, 14.4, 0, 1), (285, 7, 8, 0, 1)], 24, 12), 260)
    for i in range(3):
        C.met("buste", "Trim", anneau(231 + i * 3.6, 13 - i * 0.6, 13.5 - i * 0.6, 0, 1, 2.3, 2.2, 20), 170)
    # heaume : capuche ouverte sur le visage
    nz, na = 46, 70
    zc = np.concatenate([np.linspace(237, 272, 26), 272 + 17 * np.sin(np.linspace(0, math.pi / 2, nz - 26 + 1)[1:])])
    R = np.where(zc <= 272, np.interp(zc, [237, 246, 260, 272], [17.5, 19.6, 20.6, 20.6]), 20.6 * np.sqrt(np.clip(1 - ((zc - 272) / 17.05) ** 2, 0, 1)))
    ouv = np.interp(zc, [237, 243, 250, 262, 272, 277.5, 279.5, 290], [40, 47, 56, 66, 60, 38, 2, 0]) * math.pi / 180
    P = np.empty((nz, na, 3))
    for j in range(nz):
        A = np.linspace(FACE + ouv[j], FACE + TAU - ouv[j], na)
        av = 1 + 0.10 * np.exp(-((np.abs(A - DOS) - math.pi + ouv[j]) / 0.18) ** 2)
        P[j, :, 0], P[j, :, 1], P[j, :, 2] = R[j] * np.cos(A) * av, R[j] * 1.06 * np.sin(A) * av + 2, zc[j]
    m = coque(P, 1.8)
    C.met("tete", "RockB", m, 2200, 0.25, 6, 0.7)
    for cote in (0, -1):
        C.met("tete", "Trim", tube(P[:42, cote] * (1.02, 1.04, 1) + (0, -0.3, 0), 0.95, 8), 640)
    for h_ in (0.10, 0.17):                  # double filet parallèle au bord, puis nervures de la nuque au front
        P2 = np.array([[R[j] * 1.012 * math.cos(FACE + ouv[j] + h_ * 1.6), R[j] * 1.075 * math.sin(FACE + ouv[j] + h_ * 1.6) + 2, zc[j]] for j in range(2, 34)])
        for c_ in (1, -1):
            C.met("tete", "Trim", tube(P2 * (c_, 1, 1), 0.32, 4, False))
    # cimier et trois lames de côté (silhouette du heaume)
    for x0, h, l, ep in ((0, 9.5, 1.0, 3.2), (-9.5, 5.0, 0.78, 2.2), (9.5, 5.0, 0.78, 2.2)):
        t = np.linspace(0.10, 0.93, 26)
        haut = h * np.sin(math.pi * np.linspace(0.06, 1, 26)) ** 0.55 * (1 - 0.16 * ((np.arange(26) % 5) == 4))
        ry, rz = 21.8 * l ** 0.5, 17.5 * l
        base = np.stack([np.full(26, x0), 2 - ry * np.cos(math.pi * t), 271 + rz * np.sin(math.pi * t)], 1)
        nn = np.stack([np.full(26, x0 / 60), -np.cos(math.pi * t), np.sin(math.pi * t)], 1)
        som = base + nn * haut[:, None]
        g = np.stack([base - nn * 2 + (-ep / 2, 0, 0), som + (-ep / 5, 0, 0), som + (ep / 5, 0, 0), base - nn * 2 + (ep / 2, 0, 0)], 1)
        m = grille_maille(g.transpose(1, 0, 2))
        m.F = [f[::-1] for f in m.F]
        C.met("tete", "Trim" if x0 == 0 else "RockB", m, 190 if x0 == 0 else 110)
    # joues du heaume : disque et rayons au niveau de l'oreille
    for s in (-1, 1):
        d = tour([(0.01, 1.6), (2.2, 1.5), (2.6, 0.8), (5.2, 1.0), (6.0, 0.4), (6.2, -1.5)], 14).place((s * 21, 3, 260), ry=s * math.pi / 2)
        C.met("tete", "Trim", d)
    C.col("tete", (0, 0, 262), (38, 40, 48))


def nimbe(C):
    """Cercle brisé en trois (le sceau), dans le dos, derrière la tête."""
    for i, os_ in enumerate(("nimbe", "nimbe", "nimbe_c")):
        a0 = math.radians(-24 + 120 * i + 7)
        a1 = a0 + math.radians(106)
        n = 44
        A = np.linspace(a0, a1, n)
        r0, r1 = 47 + 0.8 * np.sin(A * 9), 58 + 1.6 * (np.arange(n) % 6 < 1)
        g = []
        for rr, yy in ((r0, 21), (r0, 26), (r0 + 2.5, 27.2), (r1 - 2.5, 27.2), (r1, 26), (r1, 21), (r1 - 2.5, 19.6), (r0 + 2.5, 19.6), (r0, 21)):
            g.append(np.stack([rr * np.cos(A), np.full(n, float(yy)), 262 + rr * np.sin(A)], 1))
        m = grille_maille(np.array(g))
        m.F += [tuple(k * n for k in range(8)), tuple(k * n + n - 1 for k in range(8))[::-1]]
        jag = bruit(m.V, 4, 3 + i)
        bout = (np.arange(len(m.V)) % n < 2) | (np.arange(len(m.V)) % n > n - 3)
        m.V[bout] += (jag[bout] * 2.2)[:, None]
        C.met(os_, "RockB", m, 520, 0.15, 6)
        for r in (49.6, 55.4):
            for y in (19.3, 27.5):
                C.met(os_, "Trim", tube(np.stack([r * np.cos(A), np.full(n, y), 262 + r * np.sin(A)], 1), 0.7, 5), 130)
        for k in range(5):   # cabochons de métal
            a = a0 + (a1 - a0) * (k + 0.5) / 5
            for y, s in ((19.4, 1), (27.4, -1)):
                C.met(os_, "Trim", tour([(2.2, 0), (1.9, 0.9), (0.9, 1.4), (0.01, 1.4)], 6).place((52.5 * math.cos(a), y, 262 + 52.5 * math.sin(a)), rx=s * math.pi / 2))
    for s in (-1, 1):
        C.met("buste", "Trim", tube([(s * 20, 18, 226), (s * 30, 23, 236), (s * 38, 24, 246)], [3, 2.4, 2], 8), 60)


def buste(C):
    # masse du torse
    def relief(t, v):
        r = np.zeros_like(t)
        av = np.exp(-((np.angle(np.exp(1j * (t - FACE)))) / 1.0) ** 2)
        for s in (-1, 1):
            r += 4.2 * np.exp(-((np.angle(np.exp(1j * (t - FACE - s * 0.62)))) / 0.5) ** 2) * bosse(v, 0.60, 0.24)
        r -= 2.4 * np.exp(-((np.angle(np.exp(1j * (t - FACE)))) / 0.075) ** 2) * lisse(0.12, 0.22, v)
        r -= 1.5 * av * bosse(v, 0.30, 0.02)
        r -= 1.2 * bosse(v, 0.86, 0.015)
        return r
    m = fourreau([(171, 25, 15.5, 0, 1), (178, 31, 18.5, 0, 1), (192, 38, 21, 0, 0.5), (208, 43, 22.5, 0, 0), (221, 42, 20.5, 0, 1), (229, 30, 16.5, 0, 2), (234, 16, 13, 0, 2)],
                 120, 76, 2.7, relief)
    C.met("buste", "Rock", m, 3600, 0.45, 9, 1.3)
    # sceau creux au sternum, brisé en trois
    ys = -23.2
    k = Matrix.Translation((0, ys, 207)) @ Matrix.Rotation(math.pi / 2, 4, "X")
    C.met("buste", "Trim", tour([(9.5, -3), (11.6, -1), (11.8, 1.2), (10.8, 2.6), (9.4, 2.6), (8.7, 1.4), (8.5, -2.4), (0.01, -2.4)], 40).va(k))
    for i in range(3):
        A = np.linspace(TAU * i / 3 + 0.22 + 0.5, TAU * (i + 1) / 3 - 0.10 + 0.5, 12)
        o = [(0, 0)] if False else []
        o += [(7.6 * math.cos(a), 7.6 * math.sin(a)) for a in A] + [(2.2 * math.cos(a), 2.2 * math.sin(a)) for a in A[::-3]]
        n = len(o)
        dec = i == 1
        V = [(x * 1.0, y, -1.9) for x, y in o] + [(x * 0.95, y * 0.95, 0.4 - 1.6 * dec) for x, y in o]
        m = Maille(V, [tuple(range(n, 2 * n))] + [(a, (a + 1) % n, (a + 1) % n + n, a + n) for a in range(n)])
        C.met("buste", "Rock", m.va(k @ Matrix.Rotation(0.25 * dec, 4, "Z")))
    # nervures de métal rayonnant du sceau
    for s in (-1, 1):
        for dz, z1, x1 in ((3, 222, 30), (-3, 193, 33)):
            P = []
            for t in np.linspace(0, 1, 8):
                x, z = s * (11 + (x1 - 11) * t), 207 + dz * (1 - t) + (z1 - 207) * t ** 1.4
                P.append((x, 0, z))
            C.met("buste", "Trim", surfacer(P, C, 0.75))
    # ceinture articulée : lames qui se recouvrent
    for i in range(5):
        z = 150 + i * 4.8
        rx, ry = 25.5 - abs(i - 3) * 0.9, 16.6 - abs(i - 3) * 0.5
        C.met("bassin" if i < 2 else "buste", "Trim" if i % 2 else "RockB",
              fourreau([(z - 1.2, rx + 1.4, ry + 1.4, 0, 1), (z + 1.5, rx + 1.2, ry + 1.2, 0, 1), (z + 5.2, rx - 0.8, ry - 0.8, 0, 1)], 40, 6, 2.6), 210)
    # gorgerin
    m = arc_plaque([(228, 21, 18, 0, 1), (234, 18.5, 17.5, 0, 0.5), (240, 19.5, 19, 0, 0.5), (243, 21, 20.5, 0, 0.5)], FACE - 2.7, FACE + 2.7, 1.8, 60, 14, 2.3)
    C.met("buste", "RockB", m, 420, 0.2, 5, 0.42)
    A = np.linspace(FACE - 2.7, FACE + 2.7, 34)
    C.met("buste", "Trim", tube(np.stack([21 * np.cos(A), 20.5 * np.sin(A) + 0.5, np.full(34, 243.0)], 1), 1.1, 6), 260)
    # dos : colonne de vertèbres (pose debout) et omoplates
    for i in range(6):
        C.met("buste", "Trim", boite((7, 4, 6), 1).place((0, 21.5 + 1.5 * math.sin(i), 178 + i * 8.6)))
    C.col("buste", (0, 0.5, 207), (80, 44, 44))
    C.col("buste", (0, 1, 176), (54, 34, 24))


_BVH_BUSTE = {}


def surfacer(P, C, r):
    """Baguette posée sur l'avant du torse au repos (projection selon Y)."""
    if "m" not in _BVH_BUSTE:
        def rel(t, v):
            q = np.zeros_like(t)
            for s in (-1, 1):
                q += 4.2 * np.exp(-((np.angle(np.exp(1j * (t - FACE - s * 0.62)))) / 0.5) ** 2) * bosse(v, 0.60, 0.24)
            return q
        _BVH_BUSTE["m"] = fourreau([(171, 25, 15.5, 0, 1), (178, 31, 18.5, 0, 1), (192, 38, 21, 0, 0.5), (208, 43, 22.5, 0, 0), (221, 42, 20.5, 0, 1), (229, 30, 16.5, 0, 2), (234, 16, 13, 0, 2)],
                                   60, 40, 2.7, rel).bvh()
    Q = []
    for p in P:
        h = _BVH_BUSTE["m"].ray_cast(Vector((p[0], -80, p[2])), Vector((0, 1, 0)))[0]
        if h:
            Q.append((h.x, h.y - 0.1, h.z))
    return tube(Q, r, 6)


def bassin(C):
    C.met("bassin", "RockB", fourreau([(128, 19, 12, 0, 1), (134, 27, 16, 0, 1), (143, 28.5, 17, 0, 1), (152, 25, 15.5, 0, 1)], 48, 16, 2.8), 420, 0.3, 7, 0.8)
    C.met("bassin", "Trim", fourreau([(142, 29.5, 18, 0, 1), (143, 30.5, 19, 0, 1), (148.5, 29.6, 18.2, 0, 1), (149.5, 27.5, 16.6, 0, 1)], 44, 6, 2.8), 300)
    k = Matrix.Translation((0, -18.4, 145.5)) @ Matrix.Rotation(math.pi / 2, 4, "X")
    C.met("bassin", "Trim", tour([(5.4, -1), (5.6, 1), (4.4, 1.8), (3.6, 1.0), (0.01, 1.6)], 6).va(k))
    # tablier de pierre, gravé, bas ébréché
    nu, nv = 60, 80
    u, v = np.meshgrid(np.linspace(-1, 1, nu), np.linspace(0, 1, nv))
    larg = 10.5 + 3.5 * v
    y = -18.6 - 3.0 * np.sin(v * 2.2) + 2.2 * u ** 2
    g = 0.7 * (np.maximum(bosse(np.abs(u), 0.80, 0.03), bosse(v, 0.05, 0.012)))
    for q in range(5):
        c = 0.16 + q * 0.16
        g += 0.75 * bosse(v, c + 0.07 * np.abs(u) * (1 if q % 2 else -1), 0.012) * (np.abs(u) < 0.62)
    P = np.stack([u * larg, y + g, 140 - 58 * v], 2)
    b = bruit(P[:-1, :-1].reshape(-1, 3), 7, 9).reshape(nv - 1, nu - 1)
    m = coque(P, 2.4, (v[:-1, :-1] + 0.12 * b + 0.10 * u[:-1, :-1] > 0.93))
    C.met("tablier", "Rock", m, 2000, 0.15, 6)
    C.met("tablier", "Trim", tube([(-11, -20, 139.5), (0, -21.5, 140.2), (11, -20, 139.5)], 1.5, 8))
    for s in (-1, 1):
        for j in range(3):   # tassettes de hanche
            m = arc_plaque([(146 - j * 9, 30 + j, 19 + j, 0, 1), (139 - j * 9, 32 + j, 20.5 + j, 0, 1), (133 - j * 9, 33.5 + j, 21.5 + j, 0, 1)],
                           (0 if s > 0 else math.pi) - 0.85 + 0.05 * j, (0 if s > 0 else math.pi) + 0.85 - 0.05 * j, 1.7, 26, 8, 2.6)
            C.met("cuisse_g" if s > 0 else "cuisse_d", "RockB" if j % 2 else "Rock", m, 190, 0.2, 5, 0.6)
    C.col("bassin", (0, 1, 142), (56, 34, 26))


def bras(C, s):
    c = "g" if s > 0 else "d"
    b, av, ep = f"bras_{c}", f"avant_{c}", f"epaule_{c}"
    X = s * 55
    # épaule : rotule de métal, trois lames bombées
    C.met(b, "Trim", tour([(12 * math.sin(a), 12 * -math.cos(a)) for a in np.linspace(0.3, 2.9, 9)], 16).place((X, 2, 219)))
    for j in range(3):
        n, q = 44, 22
        t = np.linspace(0.06, 1, q)
        R = 21.5 + 1.6 * j
        h = [20.5, 17, 14][j]
        A = np.linspace(-1.95, 1.95, n)
        P = np.empty((q, n, 3))
        for k, tt in enumerate(t):
            ph = tt * [1.22, 1.38, 1.5][j]
            rr, zz = R * math.sin(ph), h * math.cos(ph)
            P[k, :, 0] = X + s * (rr * np.cos(A) * 1.0 - 3)
            P[k, :, 1] = 2 + rr * np.sin(A) * 0.98
            P[k, :, 2] = 219 - j * 8.5 + zz + 1.8 * (j == 0) * bosse(A, 0, 0.12)
        if s < 0:
            P = P[:, ::-1]
        P = P[::-1]
        casse = None
        if s > 0 and j == 0:       # l'épaule gauche est ouverte par le choc
            U, W = np.meshgrid(np.linspace(-1, 1, n - 1), np.linspace(1, 0, q - 1))
            bb = bruit(P[:-1, :-1].reshape(-1, 3), 8, 21).reshape(q - 1, n - 1)
            casse = (U * 1.2 + W * 0.8 + bb * 0.35) > 1.02
        C.met(ep, ("Rock", "RockB", "Rock")[j], coque(P, 1.9, casse), (760, 420, 380)[j], 0.25, 6, 0.8)
        C.met(ep, "Trim", tube(P[0], 0.95, 4, True, 1.6), 170)
    # bras
    C.met(b, "Trim", fourreau([(212, 9.5, 10, X, 2), (190, 10, 10.5, X + s, 2), (166, 9, 9.5, X + s * 2, 2)], 18, 8, 2.2), 180)
    C.met(b, "RockB", fourreau([(203, 13.0, 13.5, X + s * 0.5, 2), (199, 14.2, 14.6, X + s * 0.7, 2), (186, 14.6, 15.2, X + s, 2), (174, 13.0, 13.6, X + s * 1.6, 2), (171, 11.8, 12.4, X + s * 1.8, 2)],
                               64, 40, 2.8, lambda t, v: -1.2 * (bosse(v, 0.14, 0.03) + bosse(v, 0.86, 0.03) + bosse(v, 0.5, 0.02))), 1100, 0.3, 7, 0.9)
    for z, r in ((201.5, 13.8), (172.5, 12.8)):
        C.met(b, "Trim", anneau(z, r, r + 0.5, X + s * 1.2, 2, 2.8, 1.2, 24), 200)
    # coude : axe et cubitière à éventail
    C.met(av, "Trim", tour([(0.01, -14), (6, -14), (7.5, -12.5), (7.5, 12.5), (6, 14), (0.01, 14)], 14).place((s * 58, 2, 160), ry=math.pi / 2))
    for sx in (-1, 1):
        k = Matrix.Translation((s * 58 + sx * 14, 2, 160)) @ Matrix.Rotation(sx * math.pi / 2, 4, "Y")
        C.met(av, "Rock", tour([(9.0, -2.2), (9.4, -0.6), (7.4, 1.4), (4.2, 1.6), (3.6, 0.6), (0.01, 1.2)], 24, lambda t, z: 1 + 0.05 * np.cos(t * 8)).va(k), 300, 0.1, 4)
    # avant-bras : grand canon évasé vers le coude, arête et chevrons
    rel = lambda t, v: 1.8 * np.exp(-(np.angle(np.exp(1j * (t - FACE))) / 0.10) ** 2) - 1.2 * (bosse(v, 0.08, 0.02) + bosse(v, 0.90, 0.02))  # noqa: E731
    prof = [(109, 11.2, 11.0, s * 58, 2), (113, 12.0, 11.8, s * 58, 2), (126, 13.2, 13.2, s * 58, 2), (142, 16.2, 16.0, s * 58, 2), (152, 17.6, 17.2, s * 58, 2), (155.5, 16.2, 15.8, s * 58, 2)]
    C.met(av, "Rock" if s < 0 else "RockB", fourreau(prof, 110, 90, 3.0, rel), 2300 if s < 0 else 1200, 0.3, 7, 1.2)
    C.met(av, "Trim", filets(prof, [lambda q, k=k: (FACE + (2 * q - 1) * 1.3, 0.24 + 0.15 * k + 0.12 * abs(2 * q - 1)) for k in range(4)], 3.0))
    C.met(av, "Trim", filets(prof, [lambda q, k=k: (FACE + k * 1.5, 0.15 + 0.68 * q) for k in (-1, 1)], 3.0, n=8))
    for z, r in ((109.5, 12.2), (155, 17.0)):
        C.met(av, "Trim", anneau(z, r, r, s * 58, 2, 3.0, 1.5, 28), 260)
    C.met(av, "Trim", fourreau([(101, 8.5, 7.8, s * 58, 2), (110, 9, 8.2, s * 58, 2)], 18, 3, 2.4), 70)
    C.col(ep, (X, 1, 222), (34, 28, 26))
    C.col(b, (X + s, 2, 188), (28, 29, 40))
    C.col(av, (s * 58, 2, 146), (30, 28, 28))
    C.col(av, (s * 58, 2, 120), (25, 25, 32))


def main(C, s, ouverte, os_=None):
    """Main : paume vers -Y, doigts vers -Z, pouce côté extérieur."""
    c = os_ or ("main_g" if s > 0 else "main_d")
    x0, y0, z0 = s * 58, 2, 104
    L = Matrix.Translation((x0, y0, z0))

    def met(p, m, b=None, use=0.0, ecl=0.0):
        if s > 0:
            p, b = ("RockB" if p == "Rock" else p), (b and b * 0.62)
        return C.met(c, p, m.va(L), b, use, 5, ecl)

    def creux(t, v):     # la paume est creuse, le dos bombé
        a = np.angle(np.exp(1j * (t - FACE)))
        return -2.0 * np.exp(-(a / 0.75) ** 2) * bosse(v, 0.45, 0.3) + 0.8 * np.exp(-((np.abs(a) - 1.05) / 0.18) ** 2) * lisse(0.0, 0.3, v)
    met("Rock", fourreau([(-24, 12.4, 5.2, 0, 0.6), (-22, 13.4, 6.2, 0, 0.4), (-12, 13.6, 7.2, 0, 0.3), (-3, 11, 7.0, 0, 0), (1, 9.4, 6.4, 0, 0)], 90, 46, 3.2, creux), 950, 0.2, 0.7)
    met("Trim", anneau(0.5, 10.2, 8.4, 0, 0, 2.8, 1.5, 24), 200)
    # plaque du dos de la main
    met("RockB", arc_plaque([(-21, 11.5, 7.0, 0, 1.4), (-12, 12, 8.6, 0, 1.4), (-4, 9.5, 8.6, 0, 1.0)], DOS - 1.15, DOS + 1.15, 1.6, 24, 12, 2.8), 230, 0.15, 0.4)
    # cartouche de la paume : face lisse à graver
    k = Matrix.Translation((0, -4.6, -12.2)) @ Matrix.Rotation(math.pi / 2, 4, "X")
    if ouverte:
        met("RockB", boite((17, 11.5, 1.4), 0.4).va(k))
        for a, b in (((-8.8, -6), (8.8, -6)), ((8.8, -6), (8.8, 6)), ((8.8, 6), (-8.8, 6)), ((-8.8, 6), (-8.8, -6))):
            met("Accent", poutre((*a, 0.5), (*b, 0.5), 0.8, 0.8, 0.25).va(k))
    q = [(-9.4, 11.0, 4.6), (-3.2, 12.4, 4.9), (3.2, 11.6, 4.7), (9.2, 9.4, 4.3)]
    for i, (fx, l1, w) in enumerate(q):
        fx = -s * fx if s > 0 else fx          # index du côté du pouce
        fx = s * abs(fx) * (1 if i < 2 else -1)
        l = (l1, l1 * 0.74, l1 * 0.62)
        an = ((-10 - 3 * i, -13, -12) if ouverte else (-84, -92, -62 - 4 * i))
        ec = s * (0.13, 0.04, -0.05, -0.15)[i] if ouverte else 0.0
        m = Matrix.Translation((fx, 0.6, -23.4)) @ Matrix.Rotation(-ec, 4, "Y")
        for j in range(3):
            m = m @ Matrix.Rotation(math.radians(an[j]), 4, "X")
            r = w / 2 * (1 - 0.09 * j) + 0.25
            met("Trim", tour([(0.01, -r * 1.02), (r * 0.8, -r * 1.02), (r * 0.94, -r * 0.8), (r * 0.94, r * 0.8), (r * 0.8, r * 1.02), (0.01, r * 1.02)], 9).va(m @ Matrix.Rotation(math.pi / 2, 4, "Y")))
            bout = j == 2
            ph = fourreau([(-l[j] + (0.0 if bout else 0.8), r * (0.55 if bout else 0.98), r * (0.6 if bout else 1.0), 0, 0), (-l[j] + 2.0, r * 1.0, r * 1.05, 0, 0.1),
                           (-l[j] * 0.5, r * 1.02, r * 1.1, 0, 0.2), (-1.2, r * 1.06, r * 1.12, 0, 0.2), (-0.4, r * 0.95, r, 0, 0)], 28, 14, 3.4)
            met("Rock" if (i + j) % 3 else "RockB", ph.va(m), 150, 0.1, 0.35)
            m = m @ Matrix.Translation((0, 0, -l[j]))
    # pouce
    m = Matrix.Translation((s * 11.5, -1.5, -7)) @ (Euler((math.radians(-16), math.radians(-s * 46), 0)).to_matrix().to_4x4() if ouverte
                                                  else Euler((math.radians(-50), math.radians(-s * 14), 0)).to_matrix().to_4x4())
    for j, (l, w, a) in enumerate(((10.5, 6.2, 0), (9.0, 5.4, 10 if ouverte else 62), (6.6, 4.8, 12 if ouverte else 34))):
        m = m @ (Matrix.Rotation(math.radians(-a), 4, "X") if ouverte else Matrix.Rotation(math.radians(s * a), 4, "Y"))
        r = w / 2
        met("Trim", tour([(0.01, -r * 1.05), (r * 0.94, -r * 0.9), (r * 0.94, r * 0.9), (0.01, r * 1.05)], 9).va(m @ Matrix.Rotation(math.pi / 2, 4, "Y")))
        ph = fourreau([(-l, r * (0.55 if j == 2 else 0.95), r * 0.7, 0, 0), (-l + 2, r * 1.02, r * 1.05, 0, 0), (-1.0, r * 1.08, r * 1.12, 0, 0), (-0.3, r * 0.95, r, 0, 0)], 28, 12, 3.2)
        met("Rock", ph.va(m), 170, 0.1, 0.35)
        m = m @ Matrix.Translation((0, 0, -l))
    if ouverte:
        C.col(c, (x0, y0 + 2.2, z0 - 12), (27, 9, 25))
        C.col(c, (x0, y0 + 0.5, z0 - 36), (27, 5.5, 24))
    else:
        C.col(c, (x0, y0 - 3.5, z0 - 15), (28, 21, 32))


def jambe(C, s):
    c = "g" if s > 0 else "d"
    cu, ja, pi = f"cuisse_{c}", f"jambe_{c}", f"pied_{c}"
    x = s * 22
    C.met(cu, "Trim", fourreau([(136, 13, 13.5, s * 21, 1), (110, 13, 13.5, x, 1), (82, 10.5, 11, s * 23, 1)], 18, 6, 2.3), 150)
    rel = lambda t, v: 1.4 * np.exp(-(np.angle(np.exp(1j * (t - FACE))) / 0.12) ** 2) - 1.0 * (bosse(v, 0.12, 0.025) + bosse(v, 0.88, 0.025) + bosse(v, 0.5, 0.02))  # noqa: E731
    C.met(cu, "Rock", fourreau([(90, 13.2, 14, s * 23, 1), (94, 14.8, 15.6, s * 23, 1), (108, 16.6, 17.4, s * 22.4, 1), (122, 17.2, 18, x, 1), (130, 15.8, 16.8, s * 21.4, 1)], 84, 60, 2.8, rel), 1900, 0.35, 8, 1.2)
    pc = [(90, 13.2, 14, s * 23, 1), (94, 14.8, 15.6, s * 23, 1), (108, 16.6, 17.4, s * 22.4, 1), (122, 17.2, 18, x, 1), (130, 15.8, 16.8, s * 21.4, 1)]
    C.met(cu, "Trim", filets(pc, [lambda q, a=a, k=k: (FACE + (2 * q - 1) * 1.1, a + k * 0.09 * (1 - (2 * q - 1) ** 2)) for a, k in ((0.62, 1), (0.40, -1), (0.70, 1))], 2.8, n=16))
    C.met(cu, "Trim", anneau(90.5, 14.4, 15.2, s * 23, 1, 2.8, 1.4, 26), 220)
    # genou
    C.met(ja, "Trim", tour([(0.01, -14), (8, -14), (9.5, -12), (9.5, 12), (8, 14), (0.01, 14)], 14).place((s * 23, 1, 78), ry=math.pi / 2))
    n, q = 40, 30
    A, B = np.meshgrid(np.linspace(-1.25, 1.25, n), np.linspace(-1.05, 1.15, q))
    R = 16.5 + 2.2 * np.exp(-(A / 0.16) ** 2) + 1.0 * bosse(np.abs(A), 0.75, 0.08)
    P = np.stack([s * 23 + R * np.sin(A) * np.cos(B * 0.6), 1 - R * 1.06 * np.cos(A) * np.cos(B * 0.8), 78 + 15.5 * np.sin(B)], 2)
    C.met(ja, "Rock", coque(P, 2.0), 900, 0.2, 6, 0.8)
    C.met(ja, "Trim", tube(np.concatenate([P[0], P[1:, -1], P[-1, ::-1], P[::-1, 0]])[::2], 1.0, 5, False), 330)
    # grève : arête de proue, mollet, bandes
    rg = lambda t, v: 3.0 * np.exp(-(np.angle(np.exp(1j * (t - FACE))) / 0.16) ** 2) * lisse(1.0, 0.8, v) - 1.2 * (bosse(v, 0.08, 0.02) + bosse(v, 0.93, 0.02))  # noqa: E731
    greve = [(18, 11.5, 12.2, s * 23, 2), (22, 12.6, 13.4, s * 23, 2), (38, 13.6, 14.8, s * 23, 2.6), (54, 16, 17, s * 23, 3), (64, 15.6, 16.4, s * 23, 2.4), (69, 13.6, 14, s * 23, 1.5)]
    for c0 in (-1, 1):
        C.met(ja, "Trim", filets(greve, [lambda q, k=k: (FACE + c0 * (0.28 + 1.1 * q), 0.26 + 0.17 * k + 0.13 * q) for k in range(4)], 2.7, n=10))
        C.met(ja, "Trim", filets(greve, [lambda q: (FACE + c0 * 1.45, 0.16 + 0.68 * q)], 2.7, n=10))
    C.met(ja, "RockB", fourreau(greve, 100, 90, 2.7, rg), 2600, 0.35, 8, 1.2)
    for z, r in ((18.8, 13), (68, 15)):
        C.met(ja, "Trim", anneau(z, r, r + 0.8, s * 23, 2, 2.7, 1.5, 26), 240)
    C.met(pi, "Trim", tour([(9, 8), (10, 12), (9.5, 18), (8, 21)], 16).place((s * 23, 2, 0)))
    # soleret : lames qui se recouvrent jusqu'à la pointe
    for j, (y0, y1, h0, h1, w) in enumerate(((-28, -20, 5, 8.5, 9.0), (-22, -12, 7.5, 12, 11.0), (-14, -4, 11, 16, 12.2), (-6, 15, 15.5, 13, 12.4))):
        n = 26
        G = []
        for y, h, ww in ((y0 - (3.5 if j == 0 else 0), h0 * 0.55 if j == 0 else h0, w * (0.55 if j == 0 else 0.98)), (y0 + 1.5, h0 + 0.6, w), ((y0 + y1) / 2, (h0 + h1) / 2 + 0.6, w + 0.4), (y1, h1 - 0.8, w - 0.6)):
            t = np.linspace(0, math.pi, n)
            G.append(np.stack([s * 23 + ww * np.sign(np.cos(t)) * np.abs(np.cos(t)) ** 0.7, np.full(n, y), h * np.sin(t) ** 0.6], 1))
        m = grille_maille(np.array(G))
        m.F += [tuple(range(n)), tuple(range(3 * n, 4 * n))[::-1]]
        C.met(pi, "Rock" if j % 2 else "RockB", m, 150, 0.1, 5)
    C.met(pi, "Trim", boite((24, 46, 2.4), 0.8).place((s * 23, -7, 1.2)))
    C.col(cu, (s * 22.5, 1, 110), (33, 34, 48))
    C.col(ja, (s * 23, -2, 78), (32, 32, 28))
    C.col(ja, (s * 23, 2.5, 42), (30, 32, 50))
    C.col(pi, (s * 23, -7, 7), (24, 46, 14))


# ------------------------------------------------------------------ fêlures d'or, mousse, terre

def felures(M, departs, sd=0, larg=1.0, sources=("Rock", "RockB")):
    """Veines d'or mat qui courent sur la pierre : (point, direction, longueur) ; se ramifient."""
    rng = graine(f"{M.nom}-or-{sd}")
    st = Maille(np.zeros((0, 3)), []).plus(*[M.piece(p) for p in sources])
    bvh = st.bvh()
    file = [(Vector(p), Vector(d), l, larg, 0) for p, d, l in departs]
    while file:
        p, d, L, w0, prof = file.pop(0)
        h, n, _, dist = bvh.find_nearest(p)
        if h is None or dist > 14:
            print("fêlure hors surface", tuple(round(a) for a in p), dist)
            continue
        d = (d - n * d.dot(n)).normalized()
        pts, nor, fait, prochain = [h + n * 0.05], [n], 0.0, rng.uniform(0.25, 0.45) * L
        while fait < L:
            pas = rng.uniform(1.6, 3.4)
            dd = (Matrix.Rotation(rng.gauss(0, 0.55), 3, n) @ d).normalized()
            h, n2, _, dist = bvh.find_nearest(pts[-1] + dd * pas + n * 0.15)
            if h is None or dist > 1.7 or n2.dot(n) < 0.1:
                break
            fait += pas
            d = (d * 0.75 + (h - pts[-1]).normalized() * 0.25)
            n = n2
            d = (d - n * d.dot(n)).normalized()
            pts.append(h + n * 0.05)
            nor.append(n)
            if fait > prochain and prof < 2:
                prochain += rng.uniform(0.25, 0.5) * L
                file.append((h, Matrix.Rotation(rng.choice((-1, 1)) * rng.uniform(0.6, 1.1), 3, n) @ d, L * rng.uniform(0.25, 0.45), w0 * 0.62, prof + 1))
        if len(pts) < 3:
            continue
        N, V, F = len(pts), [], []
        for i, (q, m) in enumerate(zip(pts, nor)):
            t = (pts[min(i + 1, N - 1)] - pts[max(i - 1, 0)]).normalized()
            c = t.cross(m).normalized()
            w = w0 * min(1, (N - 1 - i) / (N * 0.55) + 0.12) * rng.uniform(0.65, 1.25) * (0.35 if i == 0 and prof == 0 else 1)
            V += [q + c * w - m * 0.12, q + m * (0.16 + 0.22 * w), q - c * w - m * 0.12]
        for i in range(N - 1):
            for k in range(2):
                F.append((3 * i + k, 3 * i + k + 1, 3 * i + 4 + k, 3 * i + 3 + k))
        m = Maille([tuple(v) for v in V], [f[::-1] for f in F])
        M.met("Accent", m)


def mousse(M, sources, seuil_z=0.72, seuil=0.18, ech=9.0, ep=0.16, budget=2600, zmin=2, sd=0):
    """Peau de mousse et de lichen sur les faces tournées vers le ciel, par taches."""
    st = Maille(np.zeros((0, 3)), []).plus(*[M.piece(p) for p in sources])
    T = np.array([(f[0], f[i], f[i + 1]) for f in st.F for i in range(1, len(f) - 1)])
    V = st.V + st.normales() * ep
    n = np.cross(V[T[:, 1]] - V[T[:, 0]], V[T[:, 2]] - V[T[:, 0]])
    T = T[(n[:, 2] / np.maximum(np.linalg.norm(n, axis=1), 1e-9) > seuil_z)]
    tri = V[T]                                   # (k, 3, 3), coupés en quatre tant qu'ils sont grands
    for _ in range(5):
        cote = np.linalg.norm(tri - np.roll(tri, 1, 1), axis=2).max(1)
        g = tri[cote > ech * 0.2]
        if not len(g):
            break
        a, b, c = g[:, 0], g[:, 1], g[:, 2]
        ab, bc, ca = (a + b) / 2, (b + c) / 2, (c + a) / 2
        tri = np.concatenate([tri[cote <= ech * 0.2]] + [np.stack(q, 1) for q in ((a, ab, ca), (ab, b, bc), (ca, bc, c), (ab, bc, ca))])
    ctr = tri.mean(1)
    tri = tri[(bruit(ctr, ech, 77 + sd) + 0.35 * bruit(ctr, ech * 0.22, 5) > seuil) & (ctr[:, 2] > zmin)]
    if not len(tri):
        return
    P, inv = np.unique(np.round(tri.reshape(-1, 3), 3), axis=0, return_inverse=True)
    m = Maille(P, [t for t in inv.reshape(-1, 3).tolist() if len(set(t)) == 3])
    M.met("Moss", m.alleger(budget))


def terre(M, zsol, empreinte, budget=3600, haut=9.0, large=15.0, sd=0, sillon=None):
    """Bourrelet de terre retournée au pied du corps. empreinte = points (x, y) proches du sol."""
    E = np.asarray(empreinte)
    pas = 2.4
    x0, y0 = E.min(0) - large * 1.5
    x1, y1 = E.max(0) + large * 1.5
    X, Y = np.meshgrid(np.arange(x0, x1, pas), np.arange(y0, y1, pas))
    Q = np.stack([X.ravel(), Y.ravel()], 1)
    from mathutils.kdtree import KDTree
    k = KDTree(len(E))
    for i, p in enumerate(E):
        k.insert((p[0], p[1], 0), i)
    k.balance()
    D = np.array([k.find((q[0], q[1], 0))[2] for q in Q])
    P3 = np.concatenate([Q, np.zeros((len(Q), 1))], 1)
    b = bruit(P3, 16, 40 + sd, 4)
    lar = large * (1 + 0.45 * bruit(P3, 45, 8 + sd))
    b = b + 0.35 * np.abs(bruit(P3, 7, 61 + sd, 2))
    h = haut * (0.75 + 0.6 * b) * np.exp(-(D / (lar * 0.55)) ** 2) - 0.15 - 1.3 * np.clip(D / lar - 0.5, 0, 1)
    nv, nu = X.shape
    P3[:, 2] = zsol + h
    m = grille_maille(P3.reshape(nv, nu, 3))
    garde = (D < lar * 1.15) & (h > -0.9)
    m.F = [f for f in m.F if all(garde[i] for i in f)]
    m = compacter(m)
    m.V[:, :2] += np.stack([bruit(m.V, 5, 3), bruit(m.V, 5, 4)], 1) * 1.1
    M.met("Earth", m.alleger(budget))
    return m


def mottes(M, piece, zsol, bord, nb, rng, r=(0.8, 3.2)):
    for _ in range(nb):
        x, y = rng.choice(bord)
        a, d = rng.uniform(0, TAU), rng.uniform(3, 20)
        q = rng.uniform(*r) * rng.uniform(0.5, 1)
        M.met(piece, roche(rng, q, 0.7, 1, 0.5).place((x + math.cos(a) * d, y + math.sin(a) * d, zsol + q * 0.15), rng.uniform(0, 6), rng.uniform(-0.4, 0.4)))


def plafonner(M, max_=9700):
    for p, l in M.g.items():
        n = sum(m.triangles() for m in l)
        if n > max_:
            gros = [m for m in l if m.triangles() > 60]
            petit = n - sum(m.triangles() for m in gros)
            k = (max_ - petit) / (n - petit)
            for m in gros:
                m.alleger(m.triangles() * k)
            print(f"  allégé {p} : {n} -> {sum(m.triangles() for m in l)}")


def construire(pose="couche", groupe=None):
    """Colosse (sans sol), entier ou un seul groupe d'os (GROUPES)."""
    M = Modele(f"colosse_{pose}", MATS, 32)
    C = Corps(M, pose, GROUPES[groupe] if groupe else None)
    tete(C), nimbe(C), buste(C), bassin(C)
    for s in (-1, 1):
        bras(C, s), jambe(C, s)
    main(C, 1, True)
    main(C, -1, pose == "debout")
    if True:
        w = lambda o, p: C.pt(o, p)  # noqa: E731
        v = lambda o, d: C.mat[o].to_3x3() @ Vector(d)  # noqa: E731
        D = [
            (w("tete", (6, -20, 281)), v("tete", (-0.10, 0, -1)), 40), (w("tete", (8, -20, 262)), v("tete", (0.6, 0, -1)), 16),
            (w("tete", (-4, -19, 280)), v("tete", (-0.3, 0, -1)), 36), (w("tete", (-13, -14, 256)), v("tete", (0.25, 0, -1)), 15),
            (w("buste", (10, -24, 212)), v("buste", (1, 0, 0.55)), 46), (w("buste", (-10, -24, 203)), v("buste", (-1, 0, -0.5)), 44),
            (w("buste", (4, -22, 196)), v("buste", (0.25, 0, -1)), 30), (w("buste", (-9, -24, 214)), v("buste", (-1, 0, 0.8)), 38),
            (w("epaule_d", (-60, -16, 226)), v("epaule_d", (-0.3, 0, -1)), 34), (w("epaule_g", (60, -16, 226)), v("epaule_g", (0.3, 0, -1)), 40),
            (w("bras_d", (-56, -13, 198)), v("bras_d", (0.2, 0, -1)), 28), (w("avant_d", (-54, -16, 152)), v("avant_d", (-0.1, 0, -1)), 60),
            (w("avant_d", (-66, -10, 146)), v("avant_d", (0.3, 0, -1)), 38), (w("avant_g", (56, -14, 150)), v("avant_g", (0.2, 0, -1)), 50),
            (w("tablier", (3, -21, 132)), v("tablier", (-0.25, 0, -1)), 50), (w("cuisse_d", (-20, -17, 126)), v("cuisse_d", (-0.2, 0, -1)), 42),
            (w("cuisse_g", (24, -17, 126)), v("cuisse_g", (-0.1, 0, -1)), 44), (w("jambe_g", (22, -16, 64)), v("jambe_g", (0.25, 0, -1)), 46),
            (w("jambe_d", (-26, -14, 60)), v("jambe_d", (0.2, 0, -1)), 46), (w("jambe_g", (20, -18, 84)), v("jambe_g", (0.4, 0, -1)), 16),
            (w("pied_g", (22, -14, 12)), v("pied_g", (0.3, -1, 0)), 18), (w("tete", (-14, -8, 280)), v("tete", (-0.6, 1, 0)), 24),
        ]
        noms = "tete tete tete tete buste buste buste buste epaule_d epaule_g bras_d avant_d avant_d avant_g tablier cuisse_d cuisse_g jambe_g jambe_d jambe_g pied_g tete".split()
        D = [d for d, n in zip(D, noms) if not C.garde or n in C.garde]
        if D:
            felures(M, [(tuple(a), tuple(b), c) for a, b, c in D], 1, 1.15 if groupe != "tete" else 0.6)
    return M, C


def empreinte(M, z, sources=("Rock", "RockB", "Trim")):
    V = M.piece(sources[0]).plus(*[M.piece(p) for p in sources[1:]]).V
    return V[V[:, 2] < z][:, :2]


def hauteurs(C, pts):
    print("  hauteurs", {o: round(C.pt(o, p).z, 1) for o, p in pts})


def sentier(M, C, etapes, largeur=11.0, pas=5.0, nom=""):
    """Suite de rampes de collision posées sur le dessus réel du corps, le long d'étapes (os, point au repos)."""
    m = Maille(np.zeros((0, 3)), []).plus(*[M.piece(p) for p in ("Rock", "RockB", "Trim")]).bvh()
    G = [C.pt(o, p) for o, p in etapes]
    Q = []
    for a, b in zip(G, G[1:]):
        n = max(1, round((b.xy - a.xy).length / pas))
        Q += [a.lerp(b, i / n) for i in range(n)]
    Q.append(G[-1])
    R = []
    for q in Q:
        # médiane de trois sondages : on ignore un rebord mince
        z = sorted(h.z for d in (-1.5, 0, 1.5) for h in [m.ray_cast(Vector((q.x + d, q.y + d, 120)), Vector((0, 0, -1)))[0]] if h)
        if z:
            R.append(Vector((q.x, q.y, z[len(z) // 2])))
    for a, b in zip(R, R[1:]):
        if (b - a).length > 0.5:
            d = (b - a).normalized() * 1.2
            M.rampe(a - d, b + d, largeur, 3)
    print("  sentier", nom, [round(p.z, 1) for p in R], "pente max", round(max(math.degrees(math.atan2(abs((b - a).z), (b - a).xy.length)) for a, b in zip(R, R[1:]) if (b - a).xy.length > 0.1)))
    return R


def finir(M, dz=5.0):
    """Coupe l'invisible sous le sol, plafonne, met le sol du champ à `dz` studs de la base."""
    M.g = {p: [m for m in (q.couper(-dz) for q in l) if m.F] for p, l in M.g.items()}
    plafonner(M)
    M.decaler(dz)
    M.info["niveau_sol"] = dz
    return M


def modele_tombe(groupe):
    """Un groupe du Colosse tombé : haut (torse, bras, nimbe), bas (bassin, jambes), tete. Tous dans le même repère."""
    M, C = construire("couche", groupe)
    M.nom = f"colosse_{groupe}"
    rng = graine("debris" + groupe)
    if groupe == "haut":      # dos des membres : doit être proche de 0 (sol)
        hauteurs(C, [("bras_d", (-56, 16, 188)), ("avant_d", (-58, 18, 146)), ("main_d", (-58, 9, 88)), ("bras_g", (56, 16, 188)), ("avant_g", (58, 18, 146)), ("main_g", (58, 9, 80)),
                     ("buste", (0, 22, 207)), ("tete", (0, 24, 262))])
    if groupe == "bas":
        hauteurs(C, [("pied_g", (23, -7, 0)), ("pied_d", (-23, 16, 0)), ("jambe_d", (-23, 18, 50)), ("cuisse_d", (-22, 18, 110)), ("bassin", (0, 18, 142))])
    if groupe == "tete":
        return finir(M)
    if groupe == "haut":
        P = C.pt("avant_d", (-58, -13, 124))      # dessus de l'avant-bras, près du poignet
        d0 = Vector((0.30, -1, 0)).normalized()
        haut = Vector((P.x, P.y, P.z - 0.4)) + d0 * 2
        L = haut.z / math.tan(math.radians(31))
        bas = Vector((haut.x + d0.x * L, haut.y + d0.y * L, 0.2))
        d = haut - bas
        r = d.to_track_quat("Y", "Z").to_matrix().to_4x4()
        x, y = np.meshgrid(np.linspace(-9, 9, 40), np.linspace(-d.length / 2 - 5, d.length / 2 + 3, 70))
        g = 0.9 * bosse(np.abs(x), 6.6, 0.4) + 0.7 * bosse((y / 5.2) % 1, 0.5, 0.09) * (np.abs(x) < 6.2)
        p = np.stack([x, y, -0.02 * x ** 2 + g], 2)
        b = bruit(p[:-1, :-1].reshape(-1, 3), 6, 91).reshape(69, 39)
        m = coque(p, 3.0, np.abs(x[:-1, :-1]) + 2.4 * b > 8.4)
        m.bruite(0.4, 8, 92)
        M.met("RockB", m.va(Matrix.Translation((haut + bas) / 2) @ r).alleger(1300))
        M.rampe(bas - d.normalized() * 2, haut + d.normalized() * 2, 15, 3)
        M.info["montee"] = [[round(float(a), 1) for a in q] for q in (bas, haut)]
    ancres = [("buste", (rng.uniform(40, 80), 10, rng.uniform(170, 250))) for _ in range(9)] + [("avant_g", (78, 0, rng.uniform(110, 170))) for _ in range(7)] if groupe == "haut" else \
        [("jambe_d", (-46, 0, rng.uniform(10, 120))) for _ in range(9)] + [("bassin", (-44, 6, rng.uniform(120, 160))) for _ in range(5)]
    for o, q0 in ancres:
        t = C.pt(o, q0)
        q = rng.uniform(1.6, 6)
        x, y = t.x + rng.uniform(-14, 14), t.y + rng.uniform(-14, 14)
        M.met(rng.choice(("Rock", "RockB")), roche(rng, q, 0.5, 2, 0.3, 8, 60 if q < 3 else 110).place((x, y, q * 0.12), rng.uniform(0, 6), rng.uniform(-0.5, 0.5), rng.uniform(-0.5, 0.5)))
    E = empreinte(M, 5.0)
    if groupe == "haut":           # laisser libre le pied de la plaque qui sert de rampe
        b_ = M.info["montee"][0]
        E = E[np.hypot(E[:, 0] - b_[0], E[:, 1] - b_[1]) > 17]
    plafonner(M, 9300)
    t = terre(M, 0.0, E, 5600)
    mottes(M, "Earth", 0.0, E.tolist(), 60, rng)
    mousse(M, ("Rock", "RockB"), 0.6, 0.46, 9, 0.16, 5200)
    for _ in range(170):       # herbe arrachée, accrochée à la terre
        p = t.V[rng.randrange(len(t.V))]
        for k in range(4):
            M.met("Moss", brin(rng.uniform(1.8, 4.2), 0.5, rng.uniform(0.2, 0.7), 1).place(p + (rng.uniform(-.8, .8), rng.uniform(-.8, .8), -0.3), rng.uniform(0, TAU)))
    if groupe == "bas":
        R = sentier(M, C, [("bassin", (0, -17, 158)), ("bassin", (-14, -17, 138)), ("cuisse_d", (-21, -18, 118)), ("cuisse_d", (-23, -16, 95)), ("jambe_d", (-23, -18, 78)), ("jambe_d", (-23, -16, 50)),
                           ("jambe_d", (-23, -13, 24))], nom="bas")
        M.points.update(acces_cuisse=list(min(R, key=lambda t: (t - C.pt("cuisse_d", (-22, -18, 112))).length)), acces_tibia=list(min(R, key=lambda t: (t - C.pt("jambe_d", (-23, -16, 45))).length)))
    if groupe == "haut":
        M.info["prise_main"] = [round(v, 2) for v in C.pt("main_d", (-58, 2, 104))]
        M.info["prise_main"][2] += 5
        b_, h_ = M.info.pop("montee")
        R = sentier(M, C, [("avant_d", (-58, -14, 122)), ("avant_d", (-58, -15, 150)), ("bras_d", (-56, -14, 186)), ("epaule_d", (-50, -19, 224)), ("buste", (-20, -21, 206)),
                           ("buste", (-8, -22, 190)), ("buste", (-3, -17, 168))], nom="haut")
        q = lambda o, p: list(min(R, key=lambda t: (t.xy - C.pt(o, p).xy).length))  # noqa: E731
        M.points.update(depart=[b_[0] + (b_[0] - h_[0]) * 0.4, b_[1] + (b_[1] - h_[1]) * 0.4, 0.0], acces_avant_bras=q("avant_d", (-58, -14.6, 138)),
                        acces_epaule=q("epaule_d", (-50, -19, 224)), acces_torse=q("buste", (-20, -21.5, 206)), acces_ceinture=q("buste", (-3, -17, 168)))
    return finir(M)


def modele_main(ouverte):
    """Main droite, dans le repère du colosse couché : même origine et même orientation que `colosse_tombe`."""
    M = Modele("colosse_main_ouverte" if ouverte else "colosse_main_fermee", MATS, 32)
    C = Corps(M, "couche")
    main(C, -1, ouverte)
    v = lambda d: C.mat["main_d"].to_3x3() @ Vector(d)  # noqa: E731
    D = [(C.pt("main_d", (-58, -5, 100)), v((0.2, 0, -1)), 20), (C.pt("main_d", (-68, -3, 96)), v((0.3, 0, -1)), 16)]
    if not ouverte:
        D += [(C.pt("main_d", (-60, -12, 84)), v((0.4, 0, -1)), 14), (C.pt("main_d", (-52, -12, 88)), v((0.6, 0, 0.4)), 12)]
    felures(M, [(tuple(a), tuple(b), c) for a, b, c in D], 2 + ouverte, 0.7)
    if ouverte:       # cinq groupes de signes anciens autour du cartouche ; le texte viendra du jeu, au bon moment
        rng = graine("signes")
        k = C.mat["main_d"] @ Matrix.Translation((-58, 2 - 5.35, 104 - 12.2)) @ Matrix.Rotation(math.pi / 2, 4, "X")
        for g in range(5):
            for t in range(3):
                x, y = -6.8 + g * 3.1 + t * 0.75, 4.35
                for yy in (y, -y):
                    M.met("Accent", boite((0.22, rng.uniform(0.5, 1.2), 0.3)).va(k @ Matrix.Translation((x, yy + rng.uniform(-.2, .2), 0)) @ Matrix.Rotation(rng.choice((0, 0, 0.6, -0.6)), 4, "Z")))
        c = k @ Vector((0, 0, 0.2))
        n = k.to_3x3() @ Vector((0, 0, 1))
        M.points["devise_centre"] = [c.x, c.y, c.z]
        M.info["devise"] = dict(taille=[15.5, 6.6], normale=[round(a, 3) for a in n], droite=[round(a, 3) for a in (k.to_3x3() @ Vector((1, 0, 0)))],
                                texte="SurfaceGui posé par le serveur au moment prévu ; le modèle ne porte que des signes illisibles (secret, PD §3 et §6.3)")
    return finir(M)


def modele_debout(groupe):
    """Pose debout, bras ouverts (Jardin des Idoles) : même repère pour les quatre groupes, semelles à z = 0."""
    M, _ = construire("debout", groupe)
    M.nom = f"colosse_debout_{groupe}"
    mousse(M, ("Rock", "RockB"), 0.6, 0.42, 9, 0.16, 5200)
    plafonner(M)
    return M
