"""Temple-Colosse : l'intérieur du corps. Les parois sont tirées de la peau du colosse (lancers de rayons) : rien ne dépasse.

Puits des Racines (hélice), cinq chambres du puits, Forge éteinte, Galerie des Côtes, Carrefour des Épaules, Gorge, Tête.
Angles en degrés, 0 = est (+X), -90 = sud (façade). Secteur d'hélice s : centré sur -90 + 45 s.
"""
from temple_colosse_archi import *  # noqa: F401,F403
from temple_colosse_corps import geant, pose_assise
import temple_colosse_plan as plan
from temple_colosse_sens import redresser
from mathutils.geometry import tessellate_polygon

LOTS, COLS = geant()
redresser(LOTS)
OS_POSE = pose_assise()
PUITS, COU = (0.0, 480.0), (-58.0, 355.0)
RI, RE = 58.0, 92.0                      # giron utile de l'hélice


def _bvh(*os_):
    m = Maille(np.zeros((0, 3)), [])
    for (o, _), l in LOTS.items():
        if o in os_:
            for q in l:
                m.plus(q)
    return m.bvh()


TORSE, CRANE = _bvh("buste", "bassin"), _bvh("tete")


def rad(a):
    return math.radians(a)


class Coque:
    """Paroi intérieure : rayon(angle, z) = peau - marge, bornée, lissée."""

    def __init__(self, bvh, axe, z0, z1, marge=14, n=72, dz=12, rmax=400, limite=None):
        self.axe, self.z0, self.z1, self.n = axe, z0, z1, n
        self.Z = np.linspace(z0, z1, max(3, int((z1 - z0) / dz) + 1))
        R = np.zeros((len(self.Z), n))
        for i, z in enumerate(self.Z):
            c = Vector((*axe(z), z))
            for q in range(n):
                a = TAU * q / n
                d = Vector((math.cos(a), math.sin(a), 0))
                h = bvh.ray_cast(c + d * 900, -d)[0]
                r = (h - c).dot(d) if h else 0
                r = r - marge if r > marge + 10 else np.nan
                if limite:
                    r = np.nanmin([r, limite(a, c)])
                R[i, q] = min(r, rmax)
        for i in range(len(R)):                                     # trous de la peau : interpolation
            k = np.isnan(R[i])
            if k.all():
                R[i] = R[i - 1]
            elif k.any():
                x = np.arange(n)
                R[i, k] = np.interp(x[k], x[~k], R[i, ~k], period=n)
        m = np.minimum.reduce([np.roll(R, s, 1) for s in (-1, 0, 1)])
        m = np.minimum(m, np.minimum(np.vstack([m[1:], m[-1:]]), np.vstack([m[:1], m[:-1]])))
        for _ in range(2):
            m = (np.roll(m, 1, 1) + 2 * m + np.roll(m, -1, 1)) / 4
            m[1:-1] = (m[:-2] + 2 * m[1:-1] + m[2:]) / 4
        self.R = m

    def r(self, a, z):
        """a en radians."""
        i = np.clip((z - self.z0) / (self.z1 - self.z0) * (len(self.Z) - 1), 0, len(self.Z) - 1.0001)
        q = (a % TAU) / TAU * self.n
        i0, q0 = int(i), int(q) % self.n
        u, v = i - i0, q - int(q)
        R = self.R
        return ((1 - u) * ((1 - v) * R[i0, q0] + v * R[i0, (q0 + 1) % self.n]) + u * ((1 - v) * R[i0 + 1, q0] + v * R[i0 + 1, (q0 + 1) % self.n]))

    def p(self, a, z, retrait=0.0):
        x, y = self.axe(z)
        r = self.r(a, z) - retrait
        return (x + r * math.cos(a), y + r * math.sin(a), z)

    def contour(self, z, retrait=0.0, n=72):
        return [self.p(TAU * q / n, z, retrait)[:2] for q in range(n)]

    def paroi(self, za, zb, n=72, dz=12, portes=()):
        """Maille vue de l'intérieur. portes = (angle, demi-largeur en studs, z bas, z haut)."""
        nz = max(2, int((zb - za) / dz) + 1)
        G = np.array([[self.p(TAU * q / n, z) for q in range(n)] for z in np.linspace(za, zb, nz)])
        m = grille_maille(G, True)
        # l'intérieur : normale vers l'axe
        f = m.F[0]
        no = np.cross(m.V[f[1]] - m.V[f[0]], m.V[f[2]] - m.V[f[0]])
        c = m.V[list(f)].mean(0)
        x, y = self.axe(c[2])
        if no[0] * (c[0] - x) + no[1] * (c[1] - y) > 0:
            m.F = [g[::-1] for g in m.F]
        if portes:
            C_ = np.array([m.V[list(f)].mean(0) for f in m.F])
            garde = np.ones(len(m.F), bool)
            for a, w, z0, z1 in portes:
                px, py, _ = self.p(a, z0)
                u = (C_[:, 0] - px) * -math.sin(a) + (C_[:, 1] - py) * math.cos(a)
                v = (C_[:, 0] - px) * math.cos(a) + (C_[:, 1] - py) * math.sin(a)
                garde &= ~((np.abs(u) < w) & (C_[:, 2] > z0) & (C_[:, 2] < z1) & (np.abs(v) < 60))
            m.F = [f for f, g in zip(m.F, garde) if g]
        return m

    def murs(self, za, zb, n=32, portes=(), ep=8):
        """Collisions : boîtes tangentes ; portes = (angle, demi-largeur) laissées libres."""
        z = (za + zb) / 2
        for q in range(n):
            a = TAU * (q + .5) / n
            r = min(self.r(TAU * w_ / n, z_) for z_ in (za, z) for w_ in (q, q + .5, q + 1))
            x, y = self.axe(za)
            L = 2 * (r + ep) * math.tan(math.pi / n) + 2
            if any(abs(math.atan2(math.sin(a - b), math.cos(a - b))) * r < w + L / 2 for b, w in portes):
                continue
            bat.col((x + (r + ep / 2) * math.cos(a), y + (r + ep / 2) * math.sin(a), z), (ep, L, zb - za), a)


def plancher(k, mat, boucles, z, haut=True):
    """Dalle plate à trous (premier contour dehors)."""
    B = [[Vector((x, y, 0)) for x, y in b] for b in boucles]
    V = [(x, y, z) for b in boucles for x, y in b]
    F = []
    for t in tessellate_polygon(B):
        a, b, c = (V[i] for i in t)
        s = (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
        if abs(s) > 1e-6:
            F.append(tuple(t) if (s > 0) == haut else tuple(t[::-1]))
    k.met(mat, Maille(V, F))


def dedans(p, poly):
    x, y = p
    r = False
    for (x0, y0), (x1, y1) in zip(poly, poly[1:] + poly[:1]):
        if (y0 > y) != (y1 > y) and x < (x1 - x0) * (y - y0) / (y1 - y0) + x0:
            r = not r
    return r


def sol_col(boucles, z, ep=10, pas=14.0):
    """Collision d'un sol quelconque : bandes de boîtes."""
    c = np.array(boucles[0])
    x0, y0 = c.min(0)
    x1, y1 = c.max(0)
    ny, nx = int((y1 - y0) / pas) + 1, int((x1 - x0) / pas) + 1
    lignes = []
    for j in range(ny):
        y = y0 + (j + .5) * pas
        deb = None
        for i in range(nx + 1):
            x = x0 + (i + .5) * pas
            ok = i < nx and dedans((x, y), boucles[0]) and not any(dedans((x, y), b) for b in boucles[1:])
            if ok and deb is None:
                deb = i
            if not ok and deb is not None:
                lignes.append([deb, i, j, j + 1])
                deb = None
    lignes.sort(key=lambda l: (l[0], l[1], l[2]))
    f = []
    for l in lignes:
        if f and f[-1][:2] == l[:2] and f[-1][3] == l[2]:
            f[-1][3] = l[3]
        else:
            f.append(l)
    for a, b, c_, d in f:
        C(x0 + a * pas, x0 + b * pas, y0 + c_ * pas, y0 + d * pas, z - ep, z)


def cercle(c, r, n=24, a0=0.0):
    return [(c[0] + r * math.cos(a0 + TAU * q / n), c[1] + r * math.sin(a0 + TAU * q / n)) for q in range(n)]


def secteur(c, r0, r1, a0, a1, n=10):
    """Contour d'un secteur d'anneau (degrés)."""
    A = np.radians(np.linspace(a0, a1, n))
    return [(c[0] + r1 * math.cos(a), c[1] + r1 * math.sin(a)) for a in A] + [(c[0] + r0 * math.cos(a), c[1] + r0 * math.sin(a)) for a in A[::-1]]


# ------------------------------------------------------------------ hélice : 1/8 de tour, monte de 18

def arc3(r, a0, a1, z0, z1, n):
    A = np.linspace(a0, a1, n)
    return [(r * math.cos(a), r * math.sin(a), z0 + (z1 - z0) * i / (n - 1)) for i, a in enumerate(A)]


def garde_courbe(k, pts, dehors_=1):
    """Garde-corps le long d'un chemin 3D : lisse, sous-lisse, barreaux en enclume."""
    k.met("Claire", tube([(x, y, z + 4.4) for x, y, z in pts], .72, 6))
    k.met("Bronze", tube([(x, y, z + 1.0) for x, y, z in pts], .4, 6))
    for x, y, z in pts[::1]:
        k.met("Verte", bloc(-.55, .55, -.55, .55, -.4, 4.3, .15).place((x, y, z)))


def helices():
    A0, A1, H = -math.pi / 8, math.pi / 8, 18
    for nom, h in (("helice", H), ("helice_plate", 0)):
        k = kit(nom, "corps")
        n = 18 if h else 1
        for i in range(n):
            a, b = A0 + (A1 - A0) * i / n, A0 + (A1 - A0) * (i + 1) / n
            z = (i + 1) * h / n
            m = 1 if h else 6
            B = np.linspace(a, b, m + 1)
            for u, v in zip(B[:-1], B[1:]):
                V = [(r * math.cos(t), r * math.sin(t), q) for q in (z, z - 1.15) for r, t in ((RI, u), (RE + 1.5, u), (RE + 1.5, v), (RI, v))]
                k.met("Claire" if h and i % 6 == 0 else "Dalles", Maille(V, [(0, 1, 2, 3), (1, 0, 4, 5), (3, 2, 6, 7), (0, 3, 7, 4)]))
        A = np.linspace(A0, A1, 9)
        # sous-face en coque, limon intérieur mouluré
        G = np.array([[(r * math.cos(t), r * math.sin(t), h * j / 8 + d) for r, d in ((RE + 1.5, -5), (RE - 8, -6.4), (75, -7.4), (RI + 8, -6.4), (RI, -5))] for j, t in enumerate(A)])
        m = grille_maille(G)
        f = m.F[0]
        if np.cross(m.V[f[1]] - m.V[f[0]], m.V[f[2]] - m.V[f[0]])[2] > 0:
            m.F = [g[::-1] for g in m.F]
        k.met("Sombre", m)
        q = [(RI - 1.6, -5.6), (RI + 1.0, -5.6), (RI + 1.0, 1.2), (RI - 1.6, 1.2)]
        V = [(r * math.cos(t), r * math.sin(t), h * j / 8 + d) for j, t in enumerate(A) for r, d in q]
        F = [(j * 4 + a, j * 4 + (a + 1) % 4, j * 4 + 4 + (a + 1) % 4, j * 4 + 4 + a) for j in range(8) for a in range(4)]
        k.met("Verte", Maille(V, F))
        k.met("Bronze", tube(arc3(RI - 1.9, A0, A1, -2.4, h - 2.4, 9), .5, 6))
        garde_courbe(k, arc3(RI - .3, A0 + .02, A1 - .02, 1.0, h + 1.0, 8))
        for i in range(2):                      # deux rampes par secteur
            a, b = A0 + (A1 - A0) * i / 2, A0 + (A1 - A0) * (i + 1) / 2
            R = 75.5
            k.col_rampe((R * math.cos(a), R * math.sin(a), h * i / 2 + .3), (R * math.cos(b), R * math.sin(b), h * (i + 1) / 2 + .3), 36, 2)
            c = (a + b) / 2
            k.col(((RI - 1) * math.cos(c), (RI - 1) * math.sin(c), h * (i + .5) / 2 + 4), (2, 26, 14), c)


HELICE = [0] + [1] * 7 + [0] + [1] * 5 + [0] + [1] * 3 + [0] + [1] * 3 + [0] + [1] * 3 + [0] + [1] * 3 + [0] + [1] * 6      # puits : 30 montées
HELICE_COU = [1] * 6 + [0] + [1] * 3 + [0] + [1] * 3


def poser_helice(c, z, suite, s0=0):
    """Rend la liste (secteur, z) des paliers et (secteur, z) de l'arrivée."""
    pal, s = [], s0
    for m in suite:
        P("helice" if m else "helice_plate", c[0], c[1], z, -90 + 45 * s)
        if not m:
            pal.append((s % 8, z))
        z += 18 * m
        s += 1
    return pal, ((s - 1) % 8, z)


def mur_puits():
    """Parois du puits : segments de 45 degrés, face vers l'axe (rayon 93) ; et tambour vu de la galerie (rayon 104)."""
    A = np.linspace(-math.pi / 8, math.pi / 8, 9)

    def arc_mur(k, mat, r, z0, z1, a0=-math.pi / 8, a1=math.pi / 8, dedans_=True, n=9):
        B = np.linspace(a0, a1, n)
        V = [(r * math.cos(t), r * math.sin(t), z) for z in (z0, z1) for t in B]
        F = [(i, i + 1, i + 1 + n, i + n) for i in range(n - 1)]
        k.met(mat, Maille(V, [f[::-1] for f in F] if dedans_ else F))

    def bande(k, mat, r, z0, z1, ep, a0=-math.pi / 8, a1=math.pi / 8, s=-1):
        """Bandeau en relief : s = -1 vers l'axe, +1 vers dehors."""
        B = np.linspace(a0, a1, 9)
        q = [(r, z0), (r + s * ep, z0 + min(.5, ep * .4)), (r + s * ep, z1 - min(.5, ep * .4)), (r, z1)]
        V = [(a * math.cos(t), a * math.sin(t), z) for t in B for a, z in q]
        F = [(j * 4 + i, j * 4 + i + 1, j * 4 + 5 + i, j * 4 + 4 + i) for j in range(8) for i in range(3)]
        F += [(0, 1, 2, 3)[::-1], tuple(32 + i for i in range(4))]
        k.met(mat, Maille(V, F if s > 0 else [f for f in F]))
    for nom, h in (("puits_mur", 54), ("puits_racine", 54), ("puits_bande", 18), ("puits_porte", 54)):
        k = kit(nom, "corps")
        if nom == "puits_porte":
            d = 13.5 / 93
            for a0, a1 in ((-math.pi / 8, -d), (d, math.pi / 8)):
                arc_mur(k, "Verte", 93, 0, 33, a0, a1, n=5)
            arc_mur(k, "Verte", 93, 33, h)
            m = Maille(np.zeros((0, 3)), [])
            tmp = Piece(bat, "tmp", "corps")
            baie(tmp, 12, 10.6, 32, w=4.4, y=-3.0, fond=12)
            for mat, l in tmp.lots.items():       # cadre droit tourné vers l'axe : -Y devient -X
                for q in l:
                    k.met(mat, Maille(np.stack([92.2 + q.V[:, 1], -q.V[:, 0], q.V[:, 2]], 1), q.F))
        else:
            arc_mur(k, "Verte" if h > 18 else "Relief", 93, 0, h)
        if h > 18:
            bande(k, "Claire", 93, h - 3.4, h, 1.6)
            if nom != "puits_porte":
                for s in (-1, 1):
                    k.met("Claire", bloc(-2.6, 0, -4, 4, 0, h - 3, .5).place((93.6 * math.cos(s * .385), 93.6 * math.sin(s * .385), 0), s * .385))
                    k.met("Bronze", bloc(-3.2, -2, -4.3, 4.3, h * .62, h * .62 + 2.4, .3).place((93.6 * math.cos(s * .385), 93.6 * math.sin(s * .385), 0), s * .385))
                bande(k, "Relief", 93, 9, h - 12, .7, -.29, .29)
        if nom == "puits_racine":
            r = alea(nom)
            for i in range(3):
                a = -.3 + i * .27
                k.met("Racine", racine([(91.5 * math.cos(a + d_), 91.5 * math.sin(a + d_), z) for d_, z in ((0, 56), (r.uniform(-.08, .08), 38), (r.uniform(-.1, .1), 18), (r.uniform(-.08, .08), -2))], r.uniform(1.6, 3), r.uniform(1.2, 2), 8, 4, i))
            t_, fe = liane(-86, 0, 50, 8, r, .3, 12, 3, 3)
            k.met("Feuille", fe.place((0, 0, 0), math.pi))
    for nom in ("tambour_mur", "tambour_porte"):                      # face vers la galerie, h 110
        k = kit(nom, "corps")
        d = 13.5 / 104
        if nom == "tambour_porte":
            for a0, a1 in ((-math.pi / 8, -d), (d, math.pi / 8)):
                arc_mur(k, "Grise", 104, 0, 33, a0, a1, False, 5)
            arc_mur(k, "Grise", 104, 33, 110, dedans_=False)
            tmp = Piece(bat, "tmp", "corps")
            baie(tmp, 12, 10.6, 32, w=5, y=-4.0, fond=4)
            for mat, l in tmp.lots.items():       # -Y devient +X
                for q in l:
                    k.met(mat, Maille(np.stack([103.4 - q.V[:, 1], q.V[:, 0], q.V[:, 2]], 1), q.F))
            for m in anneau_brise(12, 9, 1.8):
                k.met("Bronze", Maille(np.stack([104 - m.V[:, 1], m.V[:, 0], m.V[:, 2] + 62], 1), m.F))
        else:
            arc_mur(k, "Grise", 104, 0, 110, dedans_=False)
            bande(k, "Frise", 104, 10, 44, .8, -.27, .27, 1)
            bande(k, "Relief", 104, 58, 94, .8, -.27, .27, 1)
            bande(k, "Claire", 104, 0, 5, 2.2, s=1)
        bande(k, "Claire", 104, 47, 51, 2.0, s=1)
        bande(k, "Bronze", 104, 52, 54, 1.4, s=1)
        bande(k, "Claire", 104, 100, 108, 3.2, s=1)
        for s in (-1, 1):
            a = s * math.pi / 8 * .96
            k.met("Claire", bloc(-1, 3.4, -4.4, 4.4, 0, 101, .6).place((104 * math.cos(a), 104 * math.sin(a), 0), a))


def puits():
    portes = {(0, 66), (4, 66), (0, 192), (6, 282), (2, 336), (6, 390), (2, 444), (6, 498)}
    pal, fin = poser_helice(PUITS, plan.NOBLE, HELICE)
    assert fin == (4, plan.FORGE), fin
    assert {p for p in pal} <= portes, pal
    # anneau de sol complet à 66 (sol_puits) ; parois
    for s in range(8):
        a = -90 + 45 * s
        z = 66
        while z < 598:
            if (s, z) in portes:
                P("puits_porte", *PUITS, z, a)
                z += 54
                continue
            libre = min([q for t, q in portes if t == s and q > z] + [606]) - z
            if libre >= 54:
                P("puits_racine" if (z // 54 + s) % 3 == 0 else "puits_mur", *PUITS, z, a)
                z += 54
            else:
                P("puits_bande", *PUITS, z, a)
                z += 18
        P("tambour_porte" if s in (0, 4) else "tambour_mur", *PUITS, 66, a)
        # collisions : quatre demi-secteurs, portes libres
        for h in (-1, 1):
            b = rad(a + h * 11.25)
            zs = sorted(q for t, q in portes if t == s)
            bas = 66
            for q in zs + [None]:
                haut_ = q if q else 604
                if haut_ > bas:
                    bat.col((99 * math.cos(b), 480 + 99 * math.sin(b), (bas + haut_) / 2), (10, 41, haut_ - bas), b)
                if q:                               # joue de la porte
                    c = rad(a + h * 15.6)
                    bat.col((99 * math.cos(c), 480 + 99 * math.sin(c), q + 17), (10, 24, 34), c)
                    bas = q + 34


CHAMBRES = {"rein_o": (6, 282, 84), "rein_e": (2, 336, 84), "cordages": (6, 390, 84), "soufflet_e": (2, 444, 90), "soufflet_o": (6, 498, 90)}
COQUES = {}


def chambres():
    for cle, (s, z, h) in CHAMBRES.items():
        sg = -1 if s == 6 else 1

        def limite(a, c, sg=sg):
            cx = math.cos(a) * sg
            return 1e9 if cx > -.02 else (abs(c[0]) - 103) / -cx          # plan x = 103 côté puits
        zc = z + h / 2
        ext = [TORSE.ray_cast(Vector((sg * 900, 478 - (zc - 282) * .1, q)), Vector((-sg, 0, 0)))[0].x * sg for q in (z, z + h)]
        xm = sg * (103 + min(ext) - 12) / 2
        co = COQUES[cle] = Coque(TORSE, lambda q, xm=xm, z=z: (xm, 478 - (z - 282) * .1), z, z + h, 11, 48, 10, 400, limite)
        ap = math.pi if sg > 0 else 0.0
        k = kit(f"chambre_{cle}", "corps")
        k.met("Sombre" if cle.startswith("rein") else "Grise", co.paroi(z, z + h, 48, 10, [(ap, 13.5, z - 1, z + 33)]))
        c = co.contour(z, -.5, 48)
        # sol prolongé jusqu'au palier
        plancher(k, "DallesB", [c], z)
        k.met("Claire", bloc(*sorted((sg * 92, sg * 112)), 480 - 12.5, 480 + 12.5, z - 2, z + .1, .2))
        plancher(k, "Sombre", [co.contour(z + h, -.5, 48)], z + h, False)
        for q in range(14):                                          # membrures
            a = TAU * (q + .5) / 14
            if abs(math.atan2(math.sin(a - ap), math.cos(a - ap))) < .35:
                continue
            k.met("Claire", tube([co.p(a, z_, 1.0) for z_ in np.linspace(z, z + h, 6)], 2.1, 6))
        for z_, r in ((z + 3, 1.6), (z + h * .62, 1.1), (z + h - 3, 1.6)):
            pts = [co.p(ap + t, z_, .8) for t in np.linspace(.45 if z_ < z + 40 else 0, TAU - (.45 if z_ < z + 40 else 0), 40)]
            k.met("Bronze", tube(pts, r, 6))
        P(k.name if hasattr(k, "name") else f"chambre_{cle}", 0, 0)
        sol_col([co.contour(z, -7, 48)], z, 10, 7)
        C(*sorted((sg * 88, sg * 118)), 480 - 13, 480 + 13, z - 8, z)
        co.murs(z, z + h, 24, [(ap, 15)])
        bat.point(plan.LIEUX[cle][0], xm, 478, z)


def helico_ouverture(c, secteurs):
    """Trémie de l'hélice : du secteur a au secteur b compris."""
    return secteur(c, RI - 2, RE + 1, -90 + 45 * secteurs[0] - 22.5, -90 + 45 * secteurs[1] + 22.5, 14)


def garde_contour(k, pts, z, ferme_=False, col=True):
    """Garde-corps sur un chemin plan, avec collisions."""
    Q = [(x, y, z) for x, y in pts] + ([(pts[0][0], pts[0][1], z)] if ferme_ else [])
    k.met("Claire", tube([(x, y, z + 4.4) for x, y, _ in Q], .75, 6))
    k.met("Claire", tube([(x, y, z + .5) for x, y, _ in Q], .8, 4))
    for (x0, y0, _), (x1, y1, _) in zip(Q, Q[1:]):
        L = math.hypot(x1 - x0, y1 - y0)
        n = max(1, round(L / 6))
        for i in range(n):
            t = i / n
            k.met("Verte", extrude([(-1.5, .6), (1.5, .6), (.6, 2.3), (1.5, 4), (-1.5, 4), (-.6, 2.3)], -.5, .5, .12).place((x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, z), math.atan2(y1 - y0, x1 - x0)))
        if col:
            bat.col(((x0 + x1) / 2, (y0 + y1) / 2, z + 3), (L + 1, 2, 6), math.atan2(y1 - y0, x1 - x0))


def escalier_paroi(k, co, a0, a1, z0, z1, retrait, larg, mat="Dalles", garde=True):
    """Escalier qui suit la paroi, de l'angle a0 à a1 (degrés). Ruban à `retrait` de la paroi, largeur larg."""
    n = round(z1 - z0)
    A = np.radians(np.linspace(a0, a1, n + 1))

    def bord(i, d):
        z = z0 + (z1 - z0) * min(1, i / n)
        x, y, _ = co.p(A[i], max(co.z0, min(co.z1, z)), (retrait(min(1, i / n)) if callable(retrait) else retrait) + d)
        return x, y
    for i in range(n):
        (ax, ay), (bx, by), (cx, cy), (dx, dy) = bord(i, 0), bord(i, larg), bord(i + 1, larg), bord(i + 1, 0)
        z = z0 + i + 1
        V = [(x, y, q) for q in (z, z - 2.2) for x, y in ((ax, ay), (bx, by), (cx, cy), (dx, dy))]
        m = Maille(V, [(0, 1, 2, 3), (4, 7, 6, 5), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)])
        if volume_(m) < 0:
            m.F = [f[::-1] for f in m.F]
        k.met("Claire" if i % 8 == 0 else mat, m)
    pas = 7
    lim = [(*bord(i, larg), z0 + i) for i in range(0, n + 1, pas)] + [(*bord(n, larg), z1)]
    k.met("Verte", tube([(x, y, z - 1.5) for x, y, z in lim], 1.9, 6))
    k.met("Verte", tube([(*bord(i, 0), z0 + i - 1.5) for i in range(0, n + 1, pas)], 1.9, 6))
    if garde:
        garde_courbe(k, [(x, y, z + .6) for x, y, z in lim])
    for i in range(0, n, 12):
        j = min(n, i + 12)
        m0, m1 = ([(u + v) / 2 for u, v in zip(bord(q, 0), bord(q, larg))] for q in (i, j))
        bat.col_rampe((*m0, z0 + i), (*m1, z0 + j), larg + 1, 2)
        g0, g1 = bord(i, larg), bord(j, larg)
        bat.col(((g0[0] + g1[0]) / 2, (g0[1] + g1[1]) / 2, z0 + (i + j) / 2 + 4), (1.6, math.hypot(g1[0] - g0[0], g1[1] - g0[1]), 15), math.atan2(-(g1[0] - g0[0]), g1[1] - g0[1]))


def raccord(co, a, z, r0, r1, L, ep=4):
    """Collision d'arrivée d'escalier : boîte bien alignée, de l'angle a (degrés) sur L studs (signe = sens)."""
    t = rad(a)
    p0, p1 = np.array(co.p(t, z, r0)), np.array(co.p(t, z, r1))
    q = np.array(co.p(t + math.copysign(.02, L), z, r0))
    d = (q - p0) / np.linalg.norm(q - p0)
    c = (p0 + p1) / 2 + d * abs(L) / 2
    bat.col((c[0], c[1], z - ep / 2), (float(np.linalg.norm(p1 - p0)), abs(L), ep), math.atan2(-d[0], d[1]))


def volume_(m):
    T = np.array([(f[0], f[i], f[i + 1]) for f in m.F for i in range(1, len(f) - 1)])
    W = m.V - m.V.mean(0)
    return float((W[T[:, 0]] * np.cross(W[T[:, 1]], W[T[:, 2]])).sum() / 6)


def ruban(co, a0, a1, z, r0, r1, n=None):
    """Contour d'un balcon le long de la paroi, entre deux retraits (degrés)."""
    n = n or max(3, int(abs(a1 - a0) / 5))
    A = np.radians(np.linspace(a0, a1, n))
    return [co.p(a, z, r0)[:2] for a in A] + [co.p(a, z, r1)[:2] for a in A[::-1]]


def axe_torse(z):
    t = (z - 606) / 209
    return -26 - 24 * t, 424 - 46 * t


def axe_tete(z):
    t = (z - 1031) / 160
    return -73 - 10 * t, 308 - 58 * t


def coques():
    COQUES["torse"] = Coque(TORSE, axe_torse, 604, 800, 15, 72, 12)
    COQUES["epaules"] = Coque(TORSE, lambda z: (-50, 374), 813, 868, 15, 72, 11)
    COQUES["tete"] = Coque(CRANE, axe_tete, 1029, 1205, 13, 72, 11)


# angles des ouvrages de la grande salle
VOLEE1, VOLEE2 = (-42, 8), (168, 232)
LARG_BALCON = 34


def forge_gros_oeuvre():
    """Sol, paroi, balcon, deux volées, plafond : la structure de la grande salle."""
    co = COQUES["torse"]
    z = plan.FORGE
    k = kit("forge_sol", "corps")
    tremie = helico_ouverture(PUITS, (3.6, 4))
    c = co.contour(z, -1)
    plancher(k, "Dalles", [c, tremie], z)
    P("forge_sol", 0, 0)
    sol_col([co.contour(z, -7), tremie], z)
    # garde-corps de la trémie : ouvert du côté de l'arrivée (fin du secteur 4)
    b0, b1 = -90 + 45 * 3.6 - 22.5, -90 + 45 * 4 + 22.5
    A = np.radians(np.linspace(b1, b0, 12))
    int_ = [(PUITS[0] + (RI - 2) * math.cos(a), PUITS[1] + (RI - 2) * math.sin(a)) for a in A]
    ext_ = [(PUITS[0] + (RE + 1) * math.cos(a), PUITS[1] + (RE + 1) * math.sin(a)) for a in A]
    garde_contour(k, int_ + ext_[::-1], z)
    k = kit("forge_paroi", "corps")
    m = co.paroi(z - 1, 800, 72, 12)
    c_ = np.array([m.V[list(f)].mean(0) for f in m.F])
    for mat, test in (("Sombre", c_[:, 2] < 690), ("Verte", c_[:, 2] >= 690)):
        k.met(mat, compacter(Maille(m.V, [f for f, t in zip(m.F, test) if t])))
    P("forge_paroi", 0, 0)
    co.murs(z, 690, 40)
    for u in range(690, 800, 10):                    # la paroi se referme vite sous les épaules
        co.murs(u, u + 10, 40)
    # balcon
    k = kit("forge_balcon", "corps")
    zc = plan.COTES
    a0, a1 = VOLEE1[1] - 1, 360 + VOLEE1[0] - 6
    r = LARG_BALCON
    parts = [(a0, VOLEE2[0] - 8, 0, r), (VOLEE2[0] - 8, VOLEE2[1] + 6, 0, 2 * r - 2), (VOLEE2[1] + 6, a1, 0, r)]
    for a, b, u, v in parts:
        q = ruban(co, a, b, zc, u - 1, v)
        plancher(k, "Dalles", [q], zc)
        plancher(k, "Sombre", [q], zc - 5, False)
        n = len(q) // 2
        k.met("Claire", bandeau_vertical(q[n:], zc - 5, zc + .3))
        col_ruban(co, a + (4 if a == a0 else 0), b, zc, -7, v)
    bord = []
    for a, b, u, v in parts:
        bord += [co.p(rad(t), zc, v - 1.5)[:2] for t in np.linspace(a, b, max(3, int((b - a) / 6)))]
    garde_contour(k, bord, zc)
    b = [co.p(rad(a1), zc, t)[:2] for t in (0, r - 1.5)]
    garde_contour(k, b, zc)
    P("forge_balcon", 0, 0)
    k = kit("forge_volees", "corps")
    escalier_paroi(k, co, *VOLEE1, z, zc, 3, 27)
    escalier_paroi(k, co, *VOLEE2, zc, plan.EPAULES, lambda t: 3 + 15 * t, 27)
    P("forge_volees", 0, 0)
    raccord(co, VOLEE1[1], zc, 0, 33, 26)
    raccord(co, VOLEE2[0], zc, 0, 33, -22)
    bat.point("Forge éteinte", -36, 450, z)
    bat.point("Galerie des Côtes", *co.p(rad(90), zc, 16)[:2], zc)
    bat.point("Galerie des Côtes, côté du cœur", *co.p(rad(270), zc, 16)[:2], zc)


def col_ruban(co, a0, a1, z, r0, r1, ep=5, pas=3.0):
    """Collision d'un balcon courbe : boîtes radiales jointives, sans bord en dents de scie (r0 < 0 : dans la paroi)."""
    n = max(1, int(abs(a1 - a0) / pas))
    A = np.radians(np.linspace(a0, a1, n + 1))
    for u, v in zip(A[:-1], A[1:]):
        m = (u + v) / 2
        p, q = co.p(m, z, r0), co.p(m, z, r1)
        dx, dy = q[0] - p[0], q[1] - p[1]
        larg = math.dist(co.p(u, z, r0)[:2], co.p(v, z, r0)[:2]) + 2.5
        bat.col(((p[0] + q[0]) / 2, (p[1] + q[1]) / 2, z - ep / 2), (larg, math.hypot(dx, dy), ep), math.atan2(-dx, dy))


def bandeau_vertical(pts, z0, z1, ep=2.0):
    """Nez de dalle : petit bandeau suivant une ligne plane (face à droite du chemin)."""
    return profil([(-.5, z0), (ep, z0), (ep, z1), (-.5, z1)], [(x, y, 0) for x, y in pts])


def epaules_gros_oeuvre():
    co, ct = COQUES["epaules"], COQUES["torse"]
    z = plan.EPAULES
    k = kit("epaules_sol", "corps")
    # trémie de la volée 2 : dernier tiers de la montée
    a0, a1 = VOLEE2[1] - 26, VOLEE2[1]
    tremie = [ct.p(rad(a), 800, 16)[:2] for a in np.linspace(a0, a1, 6)] + [ct.p(rad(a), 800, 48)[:2] for a in np.linspace(a1, a0, 6)]
    oculus = cercle(COU, 50, 32)
    c = co.contour(z, -1)
    plancher(k, "DallesB", [c, oculus, tremie], z)
    k.met("Claire", tour([(50, -16), (50, .4), (55, .4), (55, -.2)], 40).place((*COU, z)))
    k.met("Bronze", tour([(49.2, -13), (49.2, -10), (49.9, -10), (49.9, -13)][::-1], 40).place((*COU, z)))
    plancher(k, "Sombre", [ct.contour(800, -2), oculus, tremie], 800, False)
    garde_contour(k, cercle(COU, 51.5, 24), z, True)
    garde_contour(k, tremie[6:][::-1][:6][::-1] + [tremie[0]], z)
    P("epaules_sol", 0, 0)
    large = [ct.p(rad(a), 800, 9)[:2] for a in np.linspace(a0, a1 + 4, 6)] + [ct.p(rad(a), 800, 52)[:2] for a in np.linspace(a1 + 4, a0, 6)]
    sol_col([co.contour(z, -8), oculus, large], z, 12, 8)
    raccord(ct, a1, 800, 14, 48, 24)
    bat.collisions[-1] = ((*bat.collisions[-1][0][:2], z - 2), *bat.collisions[-1][1:])
    k = kit("epaules_paroi", "corps")
    k.met("Verte", co.paroi(z - 1, 868, 72, 11))
    # voûte : de la paroi (868) au col (rayon 98, 905)
    G = []
    for t in np.linspace(0, 1, 6):
        G.append([tuple((1 - t) * np.array(co.p(TAU * q / 72, 868)) + t * np.array((COU[0] + 98 * math.cos(TAU * q / 72), COU[1] + 98 * math.sin(TAU * q / 72), 0)) + np.array((0, 0, 868 * (t) + 40 * math.sin(t * math.pi / 2) - 0))) for q in range(72)])
    m = grille_maille(np.array(G), True)
    f = m.F[0]
    if np.cross(m.V[f[1]] - m.V[f[0]], m.V[f[2]] - m.V[f[0]])[2] > 0:
        m.F = [g[::-1] for g in m.F]
    k.met("Sombre", m)
    P("epaules_paroi", 0, 0)
    co.murs(z, 838, 40)
    bat.point("Carrefour des Épaules", -200, 400, z)
    bat.point("Carrefour des Épaules, est", 110, 380, z)


def cou():
    pal, fin = poser_helice(COU, plan.EPAULES, HELICE_COU)
    k = kit("helice_garde", "corps")                  # côté du vide, tant que l'hélice traverse le carrefour
    garde_courbe(k, arc3(RE + 1, -math.pi / 8, math.pi / 8, 1.0, 19.0, 8))
    for i in range(3):
        a, b = -math.pi / 8 + math.pi / 12 * i, -math.pi / 8 + math.pi / 12 * (i + 1)
        k.col(((RE + 2) * math.cos((a + b) / 2), (RE + 2) * math.sin((a + b) / 2), 6 * i + 7), (2, 27, 14), (a + b) / 2)
    z = plan.EPAULES
    for s, m in enumerate(HELICE_COU):
        if 18 < z - plan.EPAULES < 90 and m:
            P("helice_garde", *COU, z, -90 + 45 * s)
        z += 18 * m
    assert pal == [(6, plan.GORGE), (2, plan.JARDIN)] and fin == (5, plan.TETE), (pal, fin)
    for s in range(8):
        a = -90 + 45 * s
        for z in (908,):
            pass
        z = 908
        while z < 1030:
            if (s, z) == (6, 908):
                P("puits_bande", *COU, 905, a), P("puits_porte", *COU, 923, a)
                z = 977
            elif (s, z) == (2, 962):
                P("puits_bande", *COU, 959, a), P("puits_porte", *COU, 977, a)
                z = 1031
            elif z <= 977:
                P("puits_mur" if s % 2 else "puits_racine", *COU, z, a)
                z += 54
            else:
                P("puits_bande", *COU, z, a)
                z += 18
        for h in (-1, 1):
            b = rad(a + h * 11.25)
            q = {6: 923, 2: 977}.get(s)
            for u, v in ([(900, q), (q + 34, 1022)] if q else [(900, 1022)]):
                bat.col((COU[0] + 99 * math.cos(b), COU[1] + 99 * math.sin(b), (u + v) / 2), (10, 41, v - u), b)
            if q:
                c = rad(a + h * 15.6)
                bat.col((COU[0] + 99 * math.cos(c), COU[1] + 99 * math.sin(c), q + 17), (10, 24, 34), c)
    bat.point("La Gorge", COU[0] - 75, COU[1], plan.GORGE)


VOLEE3 = (-20, 62)


def degager_noyau(co):
    """Le noyau de métal de la tête ne garde que ce qui reste hors de la salle : ailleurs il cachait la lumière aux murs."""
    m = LOTS["tete", "Bronze"][0]
    garde = []
    for f in m.F:
        ok = True
        for p in [*m.V[list(f)], m.V[list(f)].mean(0)]:
            if p[2] > co.z0:
                x, y = co.axe(min(p[2], co.z1))
                a = math.atan2(p[1] - y, p[0] - x)
                ok &= p[2] < co.z1 and math.hypot(p[0] - x, p[1] - y) > co.r(a, p[2]) + 3
        if ok:
            garde.append(f)
    print("noyau de la tête :", len(garde), "faces gardées sur", len(m.F))
    m.F = garde


def tete_gros_oeuvre():
    co = COQUES["tete"]
    degager_noyau(co)
    z = plan.TETE
    k = kit("tete_sol", "corps")
    tremie = helico_ouverture(COU, (4.6, 5))
    c = co.contour(z, -1)
    plancher(k, "DallesB", [c, tremie], z)
    plancher(k, "Sombre", [co.contour(z, 6), cercle(COU, 94, 32)], z - 7, False)
    b0, b1 = -90 + 45 * 4.6 - 22.5, -90 + 45 * 5 + 22.5
    A = np.radians(np.linspace(b1, b0, 12))
    garde_contour(k, [(COU[0] + (RI - 2) * math.cos(a), COU[1] + (RI - 2) * math.sin(a)) for a in A] + [(COU[0] + (RE + 1) * math.cos(a), COU[1] + (RE + 1) * math.sin(a)) for a in A[::-1]], z)
    P("tete_sol", 0, 0)
    sol_col([co.contour(z, -8), tremie], z, 8, 8)
    k = kit("tete_paroi", "corps")
    yeux = []
    for s in (-1, 1):
        e = OS_POSE["tete"] @ Vector((s * .42 * 16.2, -16, 264.4))
        x, y = axe_tete(e.z)
        yeux.append((math.atan2(e.y - y, e.x - x), 27, e.z - 12, e.z + 14))
    paroi = co.paroi(z - 1, 1203, 72, 8, yeux)
    k.met("Sombre", paroi)
    dos = Maille(paroi.V.copy(), [f[::-1] for f in paroi.F])       # dos du mur : vu de dehors par la tempe arrachée
    x, y = np.array([co.axe(q) for q in dos.V[:, 2]]).T
    d = np.stack([dos.V[:, 0] - x, dos.V[:, 1] - y], 1)
    dos.V[:, :2] += d / np.linalg.norm(d, axis=1)[:, None] * 2.5
    k.met("Sombre", dos)
    G = np.array([[tuple((1 - t) * np.array(co.p(TAU * q / 72, 1203)) + t * np.array((*axe_tete(1203), 1203)) + np.array((0, 0, 26 * math.sin(t * math.pi / 2)))) for q in range(72)] for t in np.linspace(0, .98, 7)])
    m = grille_maille(G, True)
    f = m.F[0]
    if np.cross(m.V[f[1]] - m.V[f[0]], m.V[f[2]] - m.V[f[0]])[2] > 0:
        m.F = [g[::-1] for g in m.F]
    k.met("Verte", m)
    P("tete_paroi", 0, 0)
    co.murs(z, 1200, 32)
    # estrade du regard : 15 marches courbes devant les yeux
    k = kit("tete_estrade", "corps")
    zr = plan.REGARD
    A = np.linspace(-138, -42, 25)
    for i in range(15):
        q = ruban(co, -138 + i * .5, -42 - i * .5, z + 1, -1, 26 + (14 - i) * 2.2, 20)
        n = len(q) // 2
        plancher(k, "Claire" if i % 5 == 4 else "Dalles", [q], z + i + 1)
        k.met("Verte", bandeau_vertical(q[n:], z + i - .2, z + i + 1, .05))
        k.met("Verte", bandeau_vertical([q[n - 1], q[n]], z + i - .2, z + i + 1, .05))
        k.met("Verte", bandeau_vertical([q[-1], q[0]], z + i - .2, z + i + 1, .05))
    P("tete_estrade", 0, 0)
    for a in np.arange(-134, -40, 11):
        t = rad(a)
        o, i_ = co.p(t, z + 1, -2), co.p(t, z + 1, 26)
        d = co.p(t, z + 1, 26 + 33)
        r = math.hypot(o[0] - i_[0], o[1] - i_[1])
        bat.col(((o[0] + i_[0]) / 2, (o[1] + i_[1]) / 2, zr - 8), (r, 30, 16), t)
        bat.col_rampe((d[0], d[1], z), (i_[0], i_[1], zr), 30, 2)
    # mezzanine secrète sous la couronne
    k = kit("tete_couronne", "corps")
    zc = plan.COURONNE
    q = ruban(co, VOLEE3[1] - 2, 236, zc, -1, 40)
    plancher(k, "Dalles", [q], zc)
    plancher(k, "Sombre", [q], zc - 5, False)
    n = len(q) // 2
    k.met("Claire", bandeau_vertical(q[n:], zc - 5, zc + .3))
    garde_contour(k, [p for p in ruban(co, VOLEE3[1] - 1, 235, zc, 0, 38.5)[n - 1:]] + [co.p(rad(VOLEE3[1] - 1), zc, 30)[:2]], zc)
    col_ruban(co, VOLEE3[1] + 7, 236, zc, -7, 40)
    escalier_paroi(k, co, *VOLEE3, z, zc, 2, 24)
    raccord(co, VOLEE3[1], zc, 0, 28, 24)
    P("tete_couronne", 0, 0)
    bat.point("Salle du Regard", -74, 250, z)
    bat.point("Les yeux du colosse", *co.p(rad(-100), zr, 12)[:2], zr)
    bat.point("Sous la Couronne", *co.p(rad(130), zc, 18)[:2], zc)


def monter_corps():
    helices()
    mur_puits()
    coques()
    puits()
    chambres()
    forge_gros_oeuvre()
    epaules_gros_oeuvre()
    cou()
    tete_gros_oeuvre()
