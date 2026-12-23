"""Socle commun du chantier couronne_confins : constructeur, murs, toits enneiges, mobilier.

Repere : 1 unite = 1 stud, Z haut, origine au centre de la base, facade vers -Y.
Pieces (6 au plus par modele, une matiere chacune) : Stone, Wood, Trim, Snow, Accent, Glow, Glass.
"""
import math
import os
import random
import sys
from contextlib import contextmanager

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.dirname(HERE))
import bpy  # noqa: E402,F401
import bmesh  # noqa: E402
from mathutils import Matrix, Vector, noise  # noqa: E402
from archi_b import M, barrel, crate  # noqa: E402,F401

TAU = math.tau
MODELS = []

PAL = dict(
    Stone=(86, 82, 90), Wood=(104, 70, 48), Trim=(52, 54, 66), Snow=(218, 230, 246),
    Accent=(158, 52, 44), Glow=(255, 184, 92), Glass=(120, 176, 200),
)


def pal(**kw):
    return dict(PAL, **kw)


def reg(name, lot, fn, notes, pal_=None, biomes=("hauts_pics_enneiges", "toundra", "foret_givree", "taiga"),
        visit=False, budget=20000, typ="batiment"):
    MODELS.append(dict(name=name, lot=lot, fn=fn, notes=notes, pal=pal_ or PAL, biomes=list(biomes),
                       visit=visit, budget=budget, typ=typ))


def islands(bm):
    seen, out = set(), []
    for f in bm.faces:
        if f in seen:
            continue
        stack, isl = [f], []
        seen.add(f)
        while stack:
            g = stack.pop()
            isl.append(g)
            for e in g.edges:
                for h in e.link_faces:
                    if h not in seen:
                        seen.add(h)
                        stack.append(h)
        out.append(isl)
    return out


def signed_volume(isl):
    vol = 0.0
    o = isl[0].verts[0].co
    for f in isl:
        v = [x.co - o for x in f.verts]
        for i in range(1, len(v) - 1):
            vol += v[0].dot(v[i].cross(v[i + 1])) / 6
    return vol


class C(M):
    """Modele avec collisions simples et points d'interet, releves dans le repere courant."""

    def __init__(self, name, palette, q=1.0, lod=False):
        super().__init__(name, palette, q, lod)
        self.cols, self.pts, self.porte = [], [], None
        self.melt, self.smooth_snow = [], True
        self.gros, self.grain = 1.0, 1.0  # taille des pierres, finesse des couches (grands batiments)

    def _world(self, x, y, z):
        return self.T @ Vector((x, y, z))

    def _yaw(self):
        v = self.T.to_3x3() @ Vector((1, 0, 0))
        return math.degrees(math.atan2(v.y, v.x))

    def cylx(self, k, a, b, r0, r1=None, n=6, caps=True):
        super().cylx(k, a, b, r0, r1, n, True)  # Roblox ne dessine pas l'envers : toujours ferme

    def torus(self, k, cx, cy, rows, n, wob=0.0):
        """Anneau ferme : profil [(z, r)] boucle sur lui-meme puis tourne autour de l'axe."""
        bm = self.P(k).bm
        rings = []
        for z, r in rows:
            ring = []
            for i in range(n):
                a = i / n * TAU
                rr = r * (1 + (self.rng.uniform(-wob, wob) if wob else 0.0))
                ring.append(self._v(bm, (cx + math.cos(a) * rr, cy + math.sin(a) * rr, z)))
            rings.append(ring)
        for a, b in zip(rings, rings[1:] + rings[:1]):
            for i in range(n):
                bm.faces.new((a[i], a[(i + 1) % n], b[(i + 1) % n], b[i]))

    def finish(self):
        parts = super().finish()
        for p in parts.values():
            for isl in islands(p.bm):
                if signed_volume(isl) < 0:
                    bmesh.ops.reverse_faces(p.bm, faces=isl)
        if "Snow" in parts and self.smooth_snow:
            parts["Snow"].smooth = True
        return parts

    def col(self, x, y, z, dx, dy, dz, nom="mur"):
        """Boite de collision (coin bas + taille, dans le repere courant)."""
        c = self._world(x + dx / 2, y + dy / 2, z + dz / 2)
        self.cols.append(dict(nom=nom, centre=[round(c.x, 2), round(c.y, 2), round(c.z, 2)],
                              taille=[round(dx, 2), round(dy, 2), round(dz, 2)], rot_z=round(self._yaw(), 1)))

    def ramp(self, x, y, z, dx, dy, dz, nom="rampe"):
        """Rampe de collision montant vers +Y : de (y, z) a (y + dy, z + dz)."""
        c = self._world(x + dx / 2, y + dy / 2, z + dz / 2)
        self.cols.append(dict(nom=nom, type="rampe", centre=[round(c.x, 2), round(c.y, 2), round(c.z, 2)],
                              taille=[round(dx, 2), round(dy, 2), round(dz, 2)], rot_z=round(self._yaw(), 1)))

    def pt(self, typ, x, y, z, nom="", **kw):
        p = self._world(x, y, z)
        self.pts.append(dict(type=typ, nom=nom or typ, position=[round(p.x, 2), round(p.y, 2), round(p.z, 2)], **kw))

    def door_at(self, x, y, z, largeur, hauteur):
        p = self._world(x, y, z)
        self.porte = dict(position=[round(p.x, 2), round(p.y, 2), round(p.z, 2)], largeur=largeur, hauteur=hauteur,
                          rot_z=round(self._yaw(), 1))

    @contextmanager
    def tilt(self, x, y, z, rx=0.0, ry=0.0, rz=0.0):
        with self.at(x, y, z, rz, Matrix.Rotation(ry, 4, "Y") @ Matrix.Rotation(rx, 4, "X")):
            yield

    # -- formes utiles ---------------------------------------------------------------
    def box(self, k, cx, cy, cz, dx, dy, dz, j=0.0):
        """Boite centree, coins legerement deplaces (bois et pierre jamais parfaits)."""
        r = self.rng.uniform
        pts = []
        for sz in (-1, 1):
            for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                pts.append((cx + sx * dx / 2 + r(-j, j), cy + sy * dy / 2 + r(-j, j), cz + sz * dz / 2 + r(-j, j)))
        self.hexa(k, pts[:4], pts[4:])

    def stone(self, k, x0, x1, z0, z1, y0, y1, ch=0.18, j=0.08):
        """Pierre a face avant (y0) chanfreinee : lit la lumiere comme une pierre taillee."""
        r = self.rng.uniform
        front = [(x0 + ch + r(-j, j), y0 - r(0, j * 2), z0 + ch + r(-j, j)), (x1 - ch + r(-j, j), y0 - r(0, j * 2), z0 + ch + r(-j, j)),
                 (x1 - ch + r(-j, j), y0 - r(0, j * 2), z1 - ch + r(-j, j)), (x0 + ch + r(-j, j), y0 - r(0, j * 2), z1 - ch + r(-j, j))]
        back = [(x0, y1, z0), (x1, y1, z0), (x1, y1, z1), (x0, y1, z1)]
        self.hexa(k, back, front)

    def rock(self, k, x, y, z, rx, ry, rz, n=7, rows=3, rot=None):
        """Bloc rocheux a facettes, pose a z."""
        r = self.rng.uniform
        rot = r(0, TAU) if rot is None else rot
        bm = self.P(k).bm
        rings = []
        for j in range(rows + 1):
            t = j / rows
            s = math.sin(math.pi * (0.18 + 0.66 * t)) ** 0.7
            ring = []
            for i in range(n):
                a = rot + i / n * TAU + r(-0.2, 0.2)
                ring.append(self._v(bm, (x + math.cos(a) * rx * s * r(0.82, 1.15), y + math.sin(a) * ry * s * r(0.82, 1.15),
                                         z + rz * t + (r(-0.1, 0.1) * rz if 0 < j < rows else 0))))
            rings.append(ring)
        for a, b in zip(rings, rings[1:]):
            for i in range(n):
                bm.faces.new((a[i], a[(i + 1) % n], b[(i + 1) % n], b[i]))
        bm.faces.new(list(reversed(rings[0])))
        bm.faces.new(rings[-1])

    def pad(self, k, f, nu, nv, th, rough=0.3, round_edge=True, melt=()):
        """Couche epaisse (neige, tissu) sur la surface f(u, v) : bords en bourrelet arrondi, houle douce,
        zones nues (melt = [(x, y, rayon)] dans le repere courant). Volume toujours ferme."""
        bm = self.P(k).bm
        nu, nv = max(2, int(round(nu * self.k * self.grain))), max(2, int(round(nv * self.k * self.grain)))
        R = max(0.7, th * 1.1)

        def params(n, length):
            vals = [i / n for i in range(n + 1)]
            if round_edge and not self.lod and length > R * 3:
                a = min(0.4 / n, R * 0.3 / length)
                vals = [0.0, a] + vals[1:-1] + [1 - a, 1.0]
            return vals
        lu = (Vector(f(1, 0.5)) - Vector(f(0, 0.5))).length or 1.0
        lv = (Vector(f(0.5, 1)) - Vector(f(0.5, 0))).length or 1.0
        us, vs = params(nu, lu), params(nv, lv)
        nu, nv = len(us) - 1, len(vs) - 1
        P, H = [], []
        for v in vs:
            pr, hr = [], []
            for u in us:
                p = Vector(f(u, v))
                e = 1.0
                if round_edge:
                    d = min(min(u, 1 - u) * lu, min(v, 1 - v) * lv)
                    t = min(1.0, d / R)
                    e = 0.12 + 0.88 * math.sqrt(max(0.0, 1 - (1 - t) ** 2))
                for mx, my, mr in melt:
                    t = max(0.0, min(1.0, (math.hypot(p.x - mx, p.y - my) - mr) / 2.2))
                    e *= math.sqrt(t * (2 - t)) if t > 0 else 0.0
                h = th * e * (1 + rough * (noise.noise(p * 0.16) + 0.3 * noise.noise(p * 0.45)))
                pr.append(p)
                hr.append(max(0.0, h))
            P.append(pr)
            H.append(hr)
        keep = {(i, j) for j in range(nv) for i in range(nu)
                if max(H[j][i], H[j][i + 1], H[j + 1][i], H[j + 1][i + 1]) > 0.02}
        top, bot = {}, {}

        def T(i, j):
            if (i, j) not in top:
                top[(i, j)] = self._v(bm, P[j][i] + Vector((0, 0, max(0.04, H[j][i]))))
            return top[(i, j)]

        def B(i, j):
            if (i, j) not in bot:
                bot[(i, j)] = self._v(bm, P[j][i])
            return bot[(i, j)]
        for i, j in sorted(keep):
            c = ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1))
            bm.faces.new([T(*q) for q in c])
            bm.faces.new([B(*q) for q in reversed(c)])
            for n_, (a, b) in zip(((i, j - 1), (i + 1, j), (i, j + 1), (i - 1, j)), ((c[0], c[1]), (c[1], c[2]), (c[2], c[3]), (c[3], c[0]))):
                if n_ not in keep:
                    bm.faces.new((B(*a), B(*b), T(*b), T(*a)))

    def icicle(self, x, y, z, h, r=0.18, k="Snow"):
        bm = self.P(k).bm
        base = [self._v(bm, (x + math.cos(i / 4 * TAU) * r, y + math.sin(i / 4 * TAU) * r, z)) for i in range(4)]
        tip = self._v(bm, (x + self.rng.uniform(-0.08, 0.08), y, z - h))
        bm.faces.new(base)
        for i in range(4):
            bm.faces.new((base[(i + 1) % 4], base[i], tip))

    def icicles(self, x0, x1, y, z, pas=1.0, hmax=2.2):
        if self.lod:
            return
        x = x0 + 0.3
        while x < x1 - 0.2:
            if self.rng.random() < 0.7:
                self.icicle(x, y, z, self.rng.uniform(0.4, hmax), self.rng.uniform(0.12, 0.24))
            x += pas * self.rng.uniform(0.6, 1.3)

    def drift(self, x0, x1, y0, y1, h=1.2, z=0.0):
        """Congere au pied d'un mur."""
        def f(u, v):
            a = min(1.0, abs(y1 - y0) / 3.0)  # congere etroite : moins de bruit, sinon la surface se replie
            return (x0 + (x1 - x0) * u + noise.noise(Vector((u * 7, v * 3, x0))) * 0.7 * a,
                    y0 + (y1 - y0) * v + noise.noise(Vector((u * 5, v * 2, y0))) * 0.9 * a, z)
        nu = max(3, int(abs(x1 - x0) / 2.2))
        self.pad("Snow", f, nu, 3, h, 0.5)

    def flame(self, x, y, z, h, r, n=5):
        """Gerbe de flammes (piece Glow)."""
        rn = self.rng.uniform
        for i in range(self.n(n, 3)):
            a = rn(0, TAU)
            d = rn(0, r * 0.75) if i else 0
            px, py = x + math.cos(a) * d, y + math.sin(a) * d
            hh = h * (1.0 if not i else rn(0.35, 0.75))
            self.lathe("Glow", px, py, [(z, r * 0.22), (z + hh * 0.28, r * 0.42 if not i else r * 0.3),
                                       (z + hh * 0.65, r * 0.16), (z + hh, 0)], 5, wob=0.25)


# ----------------------------------------------------------------------------------------------
# Murs : appareil de pierre ou rondins dehors, lambris dedans, ouvertures, collisions
# ----------------------------------------------------------------------------------------------


def _free(x0, x1, holes):
    """Intervalles de [x0, x1] non couverts par holes = [(a, b)]."""
    out, x = [], x0
    for a, b in sorted(holes):
        if a > x:
            out.append((x, min(a, x1)))
        x = max(x, b)
    if x < x1:
        out.append((x, x1))
    return [(a, b) for a, b in out if b - a > 0.05]


def rects(L, z0, z1, holes):
    """Rectangles pleins (u0, u1, z0, z1) d'un mur troue."""
    us = sorted({0.0, L, *[h[0] for h in holes], *[h[1] for h in holes]})
    out = []
    for a, b in zip(us, us[1:]):
        if b - a < 0.05:
            continue
        cov = [(h[2], h[3]) for h in holes if h[0] < (a + b) / 2 < h[1]]
        out += [(a, b, c, d) for c, d in _free(z0, z1, cov)]
    return out


def wall(m, p0, p1, z0, z1, holes=(), ext="pierre", inner=True, T=1.2, collide=True, stone_k="Stone"):
    """Mur de p0 a p1 (face exterieure a droite du sens de marche). holes : (u0, u1, z_bas, z_haut) absolus.

    Appelle ensuite window()/door() dans le meme repere via le retour (repere, longueur)."""
    dx, dy = p1[0] - p0[0], p1[1] - p0[1]
    L = math.hypot(dx, dy)
    yaw = math.atan2(dy, dx)
    holes = list(holes)
    with m.at(p0[0], p0[1], 0, yaw):
        for a, b, c, d in rects(L, z0, z1, holes):
            m.bx(stone_k if ext == "pierre" else "Wood", a, 0.3, c, b - a, T - 0.45, d - c)
            if collide:
                m.col(a, 0.0, c, b - a, T, d - c)
        if ext == "pierre":
            _stones(m, L, z0, z1, holes, stone_k)
        elif ext == "rondins":
            _logs(m, L, z0, z1, holes)
        elif ext == "planches":
            _boards(m, L, z0, z1, holes, -0.02, 0.3, "Wood")
        if inner and not m.lod:
            _boards(m, L, z0, z1, holes, T - 0.18, T + 0.04, "Wood", w=2.1)
    return (p0[0], p0[1], yaw), L


def _stones(m, L, z0, z1, holes, k):
    r = m.rng.uniform
    cuts = sorted({z0, z1, *[min(max(h[2], z0), z1) for h in holes], *[min(max(h[3], z0), z1) for h in holes]})
    for a, b in zip(cuts, cuts[1:]):
        if b - a < 0.2:
            continue
        rows = max(1, int(round((b - a) / (1.75 * m.gros if not m.lod else 4.0))))
        h = (b - a) / rows
        for i in range(rows):
            za, zb = a + i * h, a + (i + 1) * h
            zc = (za + zb) / 2
            for s0, s1 in _free(0, L, [(q[0], q[1]) for q in holes if q[2] < zc < q[3]]):
                x = s0
                while x < s1 - 0.05:
                    w = r(2.1, 4.4) * m.gros if not m.lod else r(5, 8)
                    if s1 - x - w < 1.2:
                        w = s1 - x
                    m.stone(k, x + 0.07, x + w - 0.07, za + 0.07, zb - 0.07, -0.08, 0.42)
                    x += w


def _logs(m, L, z0, z1, holes, rad=0.68):
    n = max(1, int(round((z1 - z0) / (rad * 1.9))))
    h = (z1 - z0) / n
    for i in range(n):
        zc = z0 + h * (i + 0.5)
        for a, b in _free(0, L, [(q[0], q[1]) for q in holes if q[2] - 0.4 < zc < q[3] + 0.4]):
            ea = a - (0.9 if a < 0.01 and i % 2 else 0)
            eb = b + (0.9 if b > L - 0.01 and i % 2 else 0)
            m.cylx("Wood", (ea, 0.25, zc + m.rng.uniform(-0.05, 0.05)), (eb, 0.25, zc + m.rng.uniform(-0.05, 0.05)),
                   rad * m.rng.uniform(0.94, 1.07), rad * m.rng.uniform(0.92, 1.05), m.n(8, 5))


def _boards(m, L, z0, z1, holes, ya, yb, k, w=1.7):
    """Planches verticales, largeurs inegales."""
    x = 0.0
    while x < L - 0.05:
        bw = w * m.rng.uniform(0.75, 1.25) * (1 if not m.lod else 2.5)
        if L - x - bw < 0.6:
            bw = L - x
        cuts = [(q[2], q[3]) for q in holes if q[0] < x + bw and q[1] > x]
        partial = [q for q in holes if (x < q[0] < x + bw) or (x < q[1] < x + bw)]
        for c, d in _free(z0, z1, cuts):
            m.box(k, x + bw / 2, (ya + yb) / 2 - m.rng.uniform(0, 0.06), (c + d) / 2, bw - 0.1, yb - ya, d - c, 0.02)
        for q in partial:  # chutes a cote de l'ouverture
            a, b = max(x, q[0]), min(x + bw, q[1])
            for s0, s1 in _free(x, x + bw, [(a, b)]):
                m.bx(k, s0 + 0.05, ya, max(q[2], z0), s1 - s0 - 0.1, yb - ya, min(q[3], z1) - max(q[2], z0))
        x += bw


def window(m, u, z, w, h, T=1.2, volets=True, givre=True, accent="Accent"):
    """Fenetre chaude dans le repere d'un mur : vitre Glow, croisillons, appui enneige, volets peints."""
    y = T * 0.5
    m.bx("Glow", u - w / 2, y, z, w, 0.12, h)
    for dx in (-w / 2, w / 2 - 0.28):
        m.bx("Wood", u + dx, -0.22, z, 0.28, y + 0.3, h)
    m.bx("Wood", u - w / 2 - 0.35, -0.35, z + h, w + 0.7, y + 0.45, 0.5)
    m.bx("Wood", u - w / 2 - 0.4, -0.55, z - 0.35, w + 0.8, y + 0.65, 0.35)
    m.bx("Wood", u - 0.09, y - 0.18, z, 0.18, 0.2, h)
    m.bx("Wood", u - w / 2, y - 0.18, z + h * 0.55, w, 0.2, 0.18)
    if m.lod:
        return
    if givre:
        m.pad("Snow", lambda a, b: (u - w / 2 - 0.3 + (w + 0.6) * a, -0.6 + 0.6 * b, z), 4, 2, 0.28, 0.6)
    if volets:
        bw = w / 2
        for s in (-1, 1):
            with m.at(u + s * (w / 2 + 0.28), -0.2, z, -s * m.rng.uniform(0.0, 0.22)):
                x0 = 0 if s > 0 else -bw
                for i in range(3):
                    m.box(accent, x0 + bw * (i + 0.5) / 3, -0.14, h / 2, bw / 3 - 0.06, 0.2, h - m.rng.uniform(0, 0.1), 0.02)
                for zz in (h * 0.18, h * 0.82):
                    m.bx("Trim", x0 + 0.04, -0.32, zz - 0.09, bw - 0.08, 0.1, 0.18)
                m.beam("Wood", (x0 + 0.1, -0.3, h * 0.2), (x0 + bw - 0.1, -0.3, h * 0.8), 0.2, 0.08, (0, 1, 0))
                m.diamond("Trim", x0 + bw / 2, -0.33, h / 2, 0.22, 0.3, 0.06)


def door(m, u, z, w=5.4, h=8.5, T=1.2, ouverte=True, accent="Accent", enseigne=None):
    """Porte : chambranle epais, vantail peint a pentures (ouvert vers l'interieur), seuil et linteau enneiges."""
    for dx in (-w / 2 - 0.45, w / 2 - 0.15):
        m.box("Wood", u + dx + 0.3, 0.15, z + h / 2, 0.75, 0.9, h, 0.04)
    m.box("Wood", u, 0.12, z + h + 0.45, w + 1.9, 1.1, 0.9, 0.06)
    m.stone("Stone", u - w / 2 - 0.6, u + w / 2 + 0.6, z - 0.35, z + 0.08, -1.0, T, 0.08, 0.03)
    ang = math.radians(98) if ouverte else 0.0
    with m.at(u - w / 2 + 0.25, T * 0.75, z, ang):
        bw = w - 0.5
        for i in range(4):
            m.box(accent, bw * (i + 0.5) / 4, 0, h / 2 - 0.1, bw / 4 - 0.07, 0.35, h - 0.3, 0.02)
        for zz in (1.4, h - 1.8):
            m.bx("Trim", 0, -0.3, zz, bw * 0.8, 0.14, 0.34)
            m.bx("Trim", 0, 0.17, zz, bw * 0.8, 0.14, 0.34)
            if not m.lod:
                for i in range(4):
                    m.stud("Trim", 0.3 + i * bw * 0.22, -0.3, zz + 0.17, 0.26)
        m.lathe("Trim", bw - 0.7, -0.35, [(h * 0.45, 0.12), (h * 0.45 + 0.35, 0.28), (h * 0.45 + 0.7, 0.12)], 6)
    m.icicles(u - w / 2 - 0.8, u + w / 2 + 0.8, -0.35, z + h, 0.8, 1.1)


def gable(m, p0, p1, z0, H, T=1.0, hole=True):
    """Pignon de planches verticales sous un toit (p0 -> p1, face exterieure a droite), lucarne ronde."""
    dx, dy = p1[0] - p0[0], p1[1] - p0[1]
    L = math.hypot(dx, dy)
    with m.at(p0[0], p0[1], 0, math.atan2(dy, dx)):
        x = 0.0
        while x < L - 0.05:
            w = min(L - x, m.rng.uniform(1.4, 2.2) if not m.lod else 4.0)
            ha = H * (1 - abs(2 * x / L - 1))
            hb = H * (1 - abs(2 * (x + w) / L - 1))
            y = m.rng.uniform(-0.1, 0.05)
            m.hexa("Wood", [(x + 0.05, y, z0), (x + w - 0.05, y, z0), (x + w - 0.05, T, z0), (x + 0.05, T, z0)],
                   [(x + 0.05, y, z0 + ha + 0.02), (x + w - 0.05, y, z0 + hb + 0.02), (x + w - 0.05, T, z0 + hb + 0.02), (x + 0.05, T, z0 + ha + 0.02)])
            x += w
        m.box("Wood", L / 2, -0.15, z0 + 0.25, L + 0.6, 0.6, 0.7, 0.04)
        if hole and H > 7:
            c = (L / 2, -0.12, z0 + H * 0.34)
            n = 10
            m.cylx("Glow", (c[0], -0.14, c[2]), (c[0], 0.0, c[2]), 1.25, 1.25, n)
            for i in range(n):
                a, b = i / n * TAU, (i + 1) / n * TAU
                m.beam("Trim", (c[0] + math.cos(a) * 1.35, -0.3, c[2] + math.sin(a) * 1.35),
                       (c[0] + math.cos(b) * 1.35, -0.3, c[2] + math.sin(b) * 1.35), 0.34, 0.34, (0, 1, 0))
            m.bx("Wood", c[0] - 0.1, -0.32, c[2] - 1.2, 0.2, 0.15, 2.4)
            m.bx("Wood", c[0] - 1.2, -0.32, c[2] - 0.1, 2.4, 0.15, 0.2)


def _slope(m, A, B, C, D, neige, melt, icic=True, plaques=True):
    """Un versant : A, B = egout (gauche, droite), C, D = faitage (droite, gauche). Ardoises, neige, glacons."""
    A, B, C, D = Vector(A), Vector(B), Vector(C), Vector(D)
    nrm = (B - A).cross(D - A).normalized()
    if nrm.z < 0:
        nrm = -nrm

    def pt(u, t, off=0.0):
        return A.lerp(B, u).lerp(D.lerp(C, u), t) + nrm * off
    W, L = (B - A).length, ((D + C) / 2 - (A + B) / 2).length
    m.hexa("Trim", [pt(0, 0, -0.5), pt(1, 0, -0.5), pt(1, 1, -0.5), pt(0, 1, -0.5)],
           [pt(0, 0, 0.15), pt(1, 0, 0.15), pt(1, 1, 0.15), pt(0, 1, 0.15)])
    for row in range(3):  # ardoises visibles a l'egout
        t0 = row * 1.05 / L
        t1 = t0 + 1.5 / L
        du = 1.0 - (C - D).length / max(W, 0.1)
        ua, ub = du * t1 / 2, 1 - du * t1 / 2
        u = ua + (row % 2) * 0.6 / W
        while u < ub - 0.3 / W:
            w = min(ub - u, m.rng.uniform(1.2, 1.7) / W if not m.lod else 4.0 / W)
            g = 0.05 / W
            m.hexa("Trim", [pt(u + g, t0, 0.15), pt(u + w - g, t0, 0.15), pt(u + w - g, t1, 0.15), pt(u + g, t1, 0.15)],
                   [pt(u + g, t0, 0.45), pt(u + w - g, t0, 0.45), pt(u + w - g, t1, 0.2), pt(u + g, t1, 0.2)])
            u += w
    eg = 0.45 / W
    t_bas = min(0.3, 2.4 / L)
    m.pad("Snow", lambda u, v: pt(eg + (1 - 2 * eg) * u, t_bas + (1.0 - t_bas) * v + 0.06 * noise.noise(Vector((u * W * 0.2, A.y, 0))) * (1 - v), 0.25),
          int(W / 1.9) + 1, int(L / 2.6) + 1, 1.45 * neige, 0.35, melt=melt)
    if plaques and not m.lod:
        for i in range(max(1, int(W / 11))):
            u = m.rng.uniform(0.14, 0.86)
            w = m.rng.uniform(1.8, 4.6) / W
            bas = m.rng.uniform(-0.01, 0.08)
            m.pad("Snow", lambda a, b, u=u, w=w, bas=bas: pt(u + (a - 0.5) * w * 2 * (0.3 + 0.7 * math.sin(0.25 + 1.9 * b)), bas - 0.02 * math.sin(a * math.pi * 2.3) * (1 - b) + (t_bas + 0.08 - bas) * b, 0.5 + 0.35 * b),
                  6, 4, 0.55 * neige, 0.6)
    if icic:
        e0, e1 = pt(0, 0, -0.3), pt(1, 0, -0.3)
        x = 0.5
        while x < W - 0.4 and not m.lod:
            p = e0.lerp(e1, x / W)
            if m.rng.random() < 0.65:
                m.icicle(p.x, p.y, p.z, m.rng.uniform(0.4, 2.0), m.rng.uniform(0.12, 0.24))
            x += 1.1 * m.rng.uniform(0.6, 1.3)
    return pt


def _ridge(m, x0, x1, cy, zt, neige, melt):
    m.beam("Wood", (x0 - 0.3, cy, zt), (x1 + 0.3, cy, zt), 0.8, 0.8)
    m.pad("Snow", lambda u, v: (x0 + 0.1 + (x1 - x0 - 0.2) * u, cy - 1.4 + 2.8 * v, zt + 0.55 - abs(v - 0.5) * 2.6),
          int((x1 - x0) / 2.2) + 1, 4, 1.1 * neige, 0.45, melt=melt)


def roof(m, cx, cy, z0, lx, ly, H, over=2.2, neige=1.0, icic=True):
    """Toit a deux pans tres pentu, faitage selon X : ardoises, neige lourde, chevrons, rives, glacons."""
    half = ly / 2
    slope = H / half
    ye, ze = half + over, z0 - over * slope
    x0, x1 = cx - lx / 2 - over * 0.8, cx + lx / 2 + over * 0.8
    zt = z0 + H
    melt = list(m.melt)
    for s in (-1, 1):
        pt = _slope(m, (x0, cy + s * ye, ze), (x1, cy + s * ye, ze), (x1, cy, zt), (x0, cy, zt), neige, melt, icic)
        W = x1 - x0
        for u in (0.0, 1.0):
            m.beam("Wood", pt(u, -0.02, -0.15), pt(u, 1.04, -0.15), 0.6, 1.1, (1, 0, 0))
        if not m.lod:
            u = 1.2 / W
            while u < 1 - 1.0 / W:
                m.beam("Wood", pt(u, -0.01, -0.85), pt(u, over / (half + over) + 0.05, -0.85), 0.5, 0.6, (1, 0, 0))
                u += 2.8 / W
    _ridge(m, x0, x1, cy, zt, neige, melt)
    for x in (x0, x1):
        for s in (-1, 1):
            m.beam("Wood", (x, cy - s * 0.9, zt - 0.9 * slope), (x, cy + s * 1.3, zt + 1.3 * slope), 0.4, 0.55, (1, 0, 0))


def hip_roof(m, cx, cy, z0, lx, ly, H, over=2.2, neige=1.0):
    """Toit a quatre pans (croupe), faitage selon X."""
    hx, hy = lx / 2 + over, ly / 2 + over
    ze = z0 - over * H / (ly / 2)
    r = max(0.6, (lx - ly) / 2)
    zt = z0 + H
    c = [(cx - hx, cy - hy, ze), (cx + hx, cy - hy, ze), (cx + hx, cy + hy, ze), (cx - hx, cy + hy, ze)]
    top = [(cx - r, cy, zt), (cx + r, cy, zt)]
    melt = list(m.melt)
    _slope(m, c[0], c[1], top[1], top[0], neige, melt)
    _slope(m, c[2], c[3], top[0], top[1], neige, melt)
    _slope(m, c[1], c[2], (cx + r, cy + 0.15, zt), (cx + r, cy - 0.15, zt), neige, melt, plaques=False)
    _slope(m, c[3], c[0], (cx - r, cy - 0.15, zt), (cx - r, cy + 0.15, zt), neige, melt, plaques=False)
    for i, t in ((0, 0), (1, 1), (2, 1), (3, 0)):
        m.beam("Wood", c[i], (top[t][0], top[t][1], zt + 0.2), 0.6, 0.7)
    _ridge(m, cx - r - 0.5, cx + r + 0.5, cy, zt, neige, melt)
    for x in (cx - r, cx + r):
        m.lathe("Wood", x, cy, [(zt + 0.6, 0.3), (zt + 1.8, 0.45), (zt + 2.4, 0.2), (zt + 3.8, 0)], 6)


def dormer(m, x, yf, z, H_toit, half_toit, z0_toit, w=4.0, h=3.6, accent="Accent"):
    """Lucarne sur le versant avant (vers -Y) : facade a yf, petit toit enneige qui rentre dans le grand."""
    slope = H_toit / half_toit
    zr = z0_toit + (half_toit + yf) * slope  # hauteur du grand toit a l'aplomb de la facade
    top = zr + h
    y_in = min(-0.2, (top + w * 0.45 - z0_toit) / slope - half_toit)
    for sx in (-w / 2, w / 2 - 0.4):
        m.bx("Wood", x + sx, yf, zr - 0.5, 0.4, y_in - yf, h + 0.5)
    m.bx("Wood", x - w / 2, yf + 0.4, zr - 0.5, w, 0.5, h + 0.5)
    m.bx("Glow", x - w / 2 + 0.55, yf + 0.3, zr + 0.6, w - 1.1, 0.12, h - 1.3)
    m.bx("Wood", x - 0.1, yf + 0.1, zr + 0.6, 0.2, 0.25, h - 1.3)
    m.bx("Wood", x - w / 2 + 0.3, yf - 0.15, zr + 0.3, w - 0.6, 0.6, 0.35)
    m.bx("Wood", x - w / 2 + 0.3, yf - 0.1, top - 0.75, w - 0.6, 0.55, 0.4)
    for s in (-1, 1):
        with m.at(x + s * (w / 2 - 0.1), yf - 0.15, zr + 0.55, -s * 0.5):
            m.box(accent, s * 0.55, 0, (h - 1.2) / 2, 1.0, 0.18, h - 1.2, 0.02)
    m.prism_y("Wood", yf, yf + 0.5, [(x - w / 2, top), (x + w / 2, top), (x, top + w * 0.55)])
    m.diamond(accent, x, yf, top + w * 0.2, 0.45, 0.6, 0.12)
    for s in (-1, 1):
        a, b = (x + s * (w / 2 + 0.7), top - 0.55), (x, top + w * 0.58 + 0.15)
        pts = [(a[0], yf - 0.8, a[1]), (b[0], yf - 0.8, b[1]), (b[0], y_in, b[1]), (a[0], y_in, a[1])]
        m.hexa("Trim", pts, [(p[0], p[1], p[2] + 0.4) for p in pts])
        m.pad("Snow", lambda u, v, a=a, b=b: (a[0] + (b[0] - a[0]) * v, yf - 0.9 + (y_in - yf + 0.9) * u, a[1] + (b[1] - a[1]) * v + 0.35),
              int((y_in - yf) / 1.6) + 2, 3, 0.75, 0.3)
    m.icicles(x - w / 2 - 0.4, x + w / 2 + 0.4, yf - 0.7, top - 0.6, 1.3, 0.9)


def chimney(m, x, y, z0, z1, s=2.6, fumee=True):
    """Souche de pierre en assises, couronnement, chapeau de neige."""
    h = 1.1 if not m.lod else 4.0
    z, i = z0, 0
    if m.lod:
        m.box("Stone", x, y, (z0 + z1) / 2, s - 0.3, s - 0.3, z1 - z0)
    while z < z1 - 0.05:
        dz = min(h, z1 - z)
        for side in range(4):
            with m.at(x, y, 0, side * math.pi / 2):
                if i % 2:
                    m.stone("Stone", -s / 2, 0.05, z + 0.05, z + dz - 0.05, -s / 2, -s / 2 + 0.5, 0.12, 0.05)
                    m.stone("Stone", 0.12, s / 2 - 0.5, z + 0.05, z + dz - 0.05, -s / 2, -s / 2 + 0.5, 0.12, 0.05)
                else:
                    m.stone("Stone", -s / 2, s / 2 - 0.5, z + 0.05, z + dz - 0.05, -s / 2, -s / 2 + 0.5, 0.12, 0.05)
        z += dz
        i += 1
    m.box("Trim", x, y, z1 + 0.2, s + 0.7, s + 0.7, 0.45, 0.06)
    for sx in (-1, 1):
        for sy in (-1, 1):
            m.box("Stone", x + sx * (s / 2 - 0.35), y + sy * (s / 2 - 0.35), z1 + 0.85, 0.45, 0.45, 0.9, 0.04)
    m.frust("Trim", x, y, z1 + 1.3, s / 2 + 0.3, s / 2 + 0.3, z1 + 1.9, s / 4, s / 4)
    m.pad("Snow", lambda u, v: (x - s / 2 + s * u, y - s / 2 + s * v, z1 + 1.8), 3, 3, 0.35, 0.3)
    if fumee:
        m.pt("fumee", x, y, z1 + 1.2)


# ----------------------------------------------------------------------------------------------
# Mobilier
# ----------------------------------------------------------------------------------------------


def plank_floor(m, x0, x1, y0, y1, z, th=0.4, w=2.0, k="Wood", collide=True):
    y = y0
    while y < y1 - 0.05:
        dy = min(y1 - y, w * m.rng.uniform(0.85, 1.15) * (1 if not m.lod else 3))
        x = x0
        while x < x1 - 0.05:
            L = m.rng.uniform(7, 14)
            if x1 - x - L < 2:
                L = x1 - x
            m.box(k, x + L / 2, y + dy / 2, z - th / 2 - m.rng.uniform(0, 0.03), L - 0.08, dy - 0.09, th)
            x += L
        y += dy
    if collide:
        m.col(x0, y0, z - th, x1 - x0, y1 - y0, th, "plancher")


def table(m, x, y, z, lx=7.0, ly=3.6, yaw=0.0, vaisselle=True):
    with m.at(x, y, z, yaw):
        for i in range(3):
            m.box("Wood", 0, (i - 1) * ly / 3, 3.0, lx, ly / 3 - 0.08, 0.35, 0.03)
        for sx in (-1, 1):
            px = sx * (lx / 2 - 0.8)
            m.beam("Wood", (px, -ly / 2 + 0.4, 0), (px, ly / 2 - 0.4, 2.8), 0.45, 0.35, (1, 0, 0))
            m.beam("Wood", (px, ly / 2 - 0.4, 0), (px, -ly / 2 + 0.4, 2.8), 0.45, 0.35, (1, 0, 0))
        m.beam("Wood", (-lx / 2 + 0.8, 0, 1.3), (lx / 2 - 0.8, 0, 1.3), 0.3, 0.45)
        if vaisselle and not m.lod:
            for i in range(3):
                bx_, by_ = (i - 1) * lx * 0.28 + m.rng.uniform(-0.3, 0.3), m.rng.uniform(-0.8, 0.8)
                m.lathe("Trim", bx_, by_, [(3.18, 0.3), (3.45, 0.55), (3.62, 0.62)], 8)
                m.lathe("Accent", bx_ + 0.9, by_ * 0.5, [(3.18, 0.28), (3.9, 0.3)], 8)
            m.box("Snow", lx * 0.18, -0.2, 3.35, 0.9, 0.5, 0.35, 0.1)
            m.lathe("Trim", -lx * 0.14, 0.4, [(3.18, 0.4), (3.3, 0.12), (3.8, 0.1)], 6)
            m.flame(-lx * 0.14, 0.4, 3.8, 0.6, 0.3, 1)
        m.col(-lx / 2, -ly / 2, 0, lx, ly, 3.2, "table")


def bench(m, x, y, z, L=6.0, yaw=0.0, dossier=False):
    with m.at(x, y, z, yaw):
        m.box("Wood", 0, 0, 1.7, L, 1.5, 0.35, 0.04)
        for sx in (-1, 1):
            for sy in (-0.45, 0.45):
                m.beam("Wood", (sx * (L / 2 - 0.5), sy * 1.4, 0), (sx * (L / 2 - 0.6), sy, 1.55), 0.35)
        if dossier:
            for sx in (-1, 1):
                m.box("Wood", sx * (L / 2 - 0.3), 0.75, 2.8, 0.4, 0.3, 2.4, 0.02)
            m.box("Wood", 0, 0.75, 3.6, L, 0.25, 0.7, 0.03)
            m.box("Accent", 0, -0.02, 1.98, L * 0.9, 1.25, 0.22, 0.05)


def stool(m, x, y, z):
    m.lathe("Wood", x, y, [(z + 1.35, 0.9), (z + 1.75, 0.95)], 9)
    for i in range(3):
        a = i / 3 * TAU + 0.4
        m.beam("Wood", (x + math.cos(a) * 0.9, y + math.sin(a) * 0.9, z), (x + math.cos(a) * 0.45, y + math.sin(a) * 0.45, z + 1.4), 0.28)


def bed(m, x, y, z, yaw=0.0, couleur="Accent", L=7.6, l=4.0):
    """Tete du lit vers +Y."""
    with m.at(x, y, z, yaw):
        for sx in (-1, 1):
            for sy, h in ((-1, 2.6), (1, 4.6)):
                px, py = sx * (l / 2 - 0.2), sy * (L / 2 - 0.2)
                m.box("Wood", px, py, h / 2, 0.45, 0.45, h, 0.04)
                m.lathe("Wood", px, py, [(h, 0.18), (h + 0.25, 0.34), (h + 0.55, 0)], 6)
            m.box("Wood", sx * (l / 2 - 0.2), 0, 1.4, 0.3, L - 0.6, 0.8, 0.03)
        for sy, hz in ((-1, 2.0), (1, 3.4)):
            for i in range(4):
                m.box("Wood", -l / 2 + 0.4 + (l - 0.8) * (i + 0.5) / 4, sy * (L / 2 - 0.2), (1.0 + hz) / 2, (l - 0.8) / 4 - 0.08, 0.22, hz - 1.0, 0.03)
        m.box("Snow", 0, 0.1, 1.9, l - 0.6, L - 0.8, 0.7, 0.08)
        m.pad("Snow", lambda u, v: (-l * 0.34 + l * 0.68 * u, L / 2 - 2.0 + 1.3 * v, 2.2), 4, 3, 0.45, 0.3)
        m.pad(couleur, lambda u, v: (-l / 2 + 0.15 + (l - 0.3) * u, -L / 2 + 0.45 + (L - 2.7) * v, 2.15 - 0.6 * (abs(u - 0.5) * 2) ** 4), 5, 6, 0.35, 0.35)
        m.box("Wood", 0, -L / 2 + 1.4, 2.7, l - 0.1, 0.5, 0.1, 0.02)
        m.col(-l / 2, -L / 2, 0, l, L, 2.8, "lit")


def chest(m, x, y, z, yaw=0.0, s=1.0):
    with m.at(x, y, z, yaw):
        m.box("Wood", 0, 0, 0.9 * s, 3.0 * s, 1.8 * s, 1.7 * s, 0.04)
        m.prism_x("Wood", -1.5 * s, 1.5 * s, [(-0.9 * s, 1.75 * s), (-0.55 * s, 2.3 * s), (0.55 * s, 2.3 * s), (0.9 * s, 1.75 * s)])
        for dx in (-1.05, 1.05):
            m.box("Trim", dx * s, 0, 1.0 * s, 0.25 * s, 1.95 * s, 2.0 * s, 0.01)
        m.box("Trim", 0, -0.95 * s, 1.55 * s, 0.5 * s, 0.15, 0.6 * s)


def shelf(m, x, y, z, L=6.0, etages=3, yaw=0.0, fioles=True):
    """Etagere adossee au mur (dos vers +Y), pots, fioles et livres."""
    r = m.rng
    with m.at(x, y, z, yaw):
        h = etages * 1.8 + 0.3
        for sx in (-1, 1):
            m.box("Wood", sx * L / 2, 0, h / 2, 0.3, 1.3, h, 0.02)
        for i in range(etages + 1):
            zz = 0.2 + i * 1.8
            m.box("Wood", 0, 0, zz, L + 0.3, 1.35, 0.22, 0.02)
            if i == etages or m.lod:
                continue
            px = -L / 2 + 0.5
            while px < L / 2 - 0.6:
                t = r.random()
                k = ("Accent", "Trim", "Snow", "Stone")[r.randrange(4)]
                if t < 0.45:
                    hh = r.uniform(0.6, 1.2)
                    m.lathe(k, px, 0, [(zz + 0.11, 0.3), (zz + 0.11 + hh * 0.6, 0.38), (zz + 0.11 + hh * 0.8, 0.15), (zz + 0.11 + hh, 0.18)], 7)
                    px += 0.85
                elif t < 0.8:
                    w = r.uniform(0.22, 0.4)
                    m.box(k, px, 0, zz + 0.11 + 0.6, w, 0.85, r.uniform(1.0, 1.3), 0.02)
                    px += w + 0.12
                else:
                    px += 0.7
        m.col(-L / 2, -0.65, 0, L, 1.3, h, "etagere")


def hearth(m, x, y, z, yaw=0.0, w=8.0, hotte=13.0, marmite=True, feu=True):
    """Cheminee interieure adossee au mur (dos vers +Y) : atre voute, linteau de bois, hotte, buches, marmite."""
    with m.at(x, y, z, yaw):
        m.stone("Stone", -w / 2 - 0.6, w / 2 + 0.6, 0.0, 0.7, -2.6, 0.2, 0.15)
        zz = 0.7
        while zz < 5.2:
            for sx in (-1, 1):
                x0, x1 = (-w / 2, -w / 2 + 1.7) if sx < 0 else (w / 2 - 1.7, w / 2)
                m.stone("Stone", x0, x1, zz, zz + 1.45, -1.9, 0.2)
            zz += 1.5
        m.box("Wood", 0, -1.0, 5.75, w + 1.0, 2.4, 1.0, 0.08)
        m.frust("Stone", 0, -0.7, 6.25, w / 2 - 0.3, 1.2, 9.5, w / 3.6, 0.8)
        m.box("Stone", 0, -0.6, (9.5 + hotte) / 2, w / 1.8, 1.5, hotte - 9.5, 0.05)
        m.box("Trim", 0, -0.05, 2.9, w - 3.4, 0.3, 4.4)
        for i in range(3):
            m.cylx("Wood", (-1.6 + i * 0.3, -0.7 - i * 0.35, 0.95 + i * 0.25), (1.6 - i * 0.2, -1.3 + i * 0.3, 1.0 + i * 0.3), 0.32, 0.28, 6)
        if feu:
            m.flame(0, -1.0, 1.0, 3.0, 1.5, 7)
            m.pt("feu", 0, -1.2, 2.0)
        if marmite:
            m.cylx("Trim", (-w / 2 + 1.5, -1.0, 4.9), (w / 2 - 1.5, -1.0, 4.9), 0.12, n=5)
            m.cylx("Trim", (1.1, -1.0, 4.9), (1.1, -1.0, 3.9), 0.06, n=4)
            m.lathe("Trim", 1.1, -1.0, [(2.4, 0.4), (2.8, 0.95), (3.5, 1.0), (3.85, 0.7), (3.95, 0.82)], 10)
        for i in range(5):
            px = -w / 2 + 0.8 + i * (w - 1.6) / 4
            m.lathe(("Accent", "Trim", "Stone")[i % 3], px, -1.6, [(6.25, 0.25), (6.8, 0.36), (7.05, 0.16)], 7)
        m.col(-w / 2 - 0.6, -2.6, 0, w + 1.2, 2.8, 6.2, "atre")


def rug(m, x, y, z, lx, ly, k="Accent"):
    m.box(k, x, y, z + 0.06, lx, ly, 0.1, 0.02)
    m.box("Trim", x, y, z + 0.1, lx * 0.82, ly * 0.76, 0.08, 0.02)
    m.box(k, x, y, z + 0.14, lx * 0.62, ly * 0.52, 0.06, 0.02)
    m.diamond("Snow", x, y + ly * 0.02, z + 0.18, 0.01, 0.01)
    if not m.lod:
        for s in (-1, 1):
            i = -ly / 2 + 0.2
            while i < ly / 2:
                m.box("Snow", x + s * (lx / 2 + 0.3), y + i, z + 0.06, 0.55, 0.14, 0.06)
                i += 0.55


def lantern(m, x, y, z, chaine=0.0, k="Trim"):
    """Lanterne a cage, suspendue (chaine = longueur au-dessus)."""
    if chaine > 0:
        m.cylx(k, (x, y, z + 1.5), (x, y, z + 1.5 + chaine), 0.07, n=4)
    m.frust(k, x, y, z + 1.15, 0.6, 0.6, z + 1.55, 0.12, 0.12)
    m.box(k, x, y, z + 0.05, 0.85, 0.85, 0.16)
    m.bx("Glow", x - 0.28, y - 0.28, z + 0.13, 0.56, 0.56, 1.02)
    for sx in (-0.36, 0.36):
        for sy in (-0.36, 0.36):
            m.box(k, x + sx, y + sy, z + 0.62, 0.12, 0.12, 1.1)
    m.pt("lumiere", x, y, z + 0.6)


def banner(m, x, y, z, w=2.6, h=7.0, k="Accent", sigle=True):
    """Etendard suspendu dans le plan XZ, pointe en bas, soleil des Veilleurs."""
    m.cylx("Trim", (x - w / 2 - 0.4, y, z), (x + w / 2 + 0.4, y, z), 0.16, n=6)
    for i in range(3):
        a = x - w / 2 + i * w / 3
        m.box(k, a + w / 6, y - 0.05 - 0.12 * (i % 2), z - h * 0.4, w / 3 - 0.02, 0.14, h * 0.8, 0.03)
    m.prism_y(k, y - 0.1, y, [(x - w / 2, z - h * 0.8), (x, z - h), (x + w / 2, z - h * 0.8)])
    if sigle:
        cz = z - h * 0.38
        m.diamond("Snow", x, y - 0.2, cz, w * 0.2, w * 0.2, 0.1)
        for i in range(8):
            a = i / 8 * TAU
            m.beam("Snow", (x + math.cos(a) * w * 0.24, y - 0.24, cz + math.sin(a) * w * 0.24),
                   (x + math.cos(a) * w * 0.4, y - 0.24, cz + math.sin(a) * w * 0.4), 0.16, 0.08, (0, 1, 0))


def herbs(m, x0, x1, y, z, n=9):
    """Bouquets qui sechent sur une corde."""
    m.cylx("Trim", (x0, y, z), (x1, y, z), 0.06, n=4)
    for i in range(n):
        x = x0 + (i + 0.5) * (x1 - x0) / n
        k = ("Wood", "Accent", "Trim")[i % 3]
        h = m.rng.uniform(1.0, 1.8)
        m.lathe(k, x, y, [(z - h, 0.42), (z - h * 0.55, 0.3), (z - 0.3, 0.08), (z, 0.1)], 6, wob=0.35)


def woodpile(m, x, y, z, L=8.0, rows=4, yaw=0.0, neige=True):
    with m.at(x, y, z, yaw):
        for j in range(rows):
            n = int(L / 0.95)
            for i in range(n - (j % 2)):
                px = -L / 2 + 0.5 + i * 0.95 + (j % 2) * 0.47
                m.cylx("Wood", (px, -1.1 + m.rng.uniform(-0.2, 0.2), 0.45 + j * 0.82), (px, 1.1, 0.45 + j * 0.82), 0.45, 0.42, 6)
        for sx in (-1, 1):
            m.box("Wood", sx * (L / 2 + 0.2), 0, rows * 0.45, 0.4, 0.4, rows * 0.9 + 0.4, 0.05)
        if neige:
            m.pad("Snow", lambda u, v: (-L / 2 + L * u, -1.2 + 2.4 * v, rows * 0.82 + 0.15), int(L / 1.6), 2, 0.55, 0.6)
        m.col(-L / 2, -1.2, 0, L, 2.4, rows * 0.85, "bois")
