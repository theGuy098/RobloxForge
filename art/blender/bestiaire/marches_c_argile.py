"""Argile : sculpture par volumes fondus, pour les monstres `seigneur_a_ramure` et `dryade_sauvageonne`.

Une `Argile` additionne des muscles (ellipsoïdes, fuseaux) qui se fondent les uns dans les autres, puis se creuse (orbites, sillons).
`verser` en tire une peau fermée, taillée en grandes facettes au nombre de triangles voulu, et la dépose dans une `Sculpture` :
chaque facette reçoit son rôle de couleur par `peintre(f)` avec f.p (centre), f.n (normale), f.creux (0 = au fond d'un pli, 1 = libre).
Même repère que sculpture_b : avant -Y, haut +Z, gauche du monstre +X."""
import contextlib
import math
from types import SimpleNamespace as NS

import bpy
import numpy as np
from mathutils import Vector as V


def _v(p):
    return np.array([float(x) for x in p])


def _base(axe, normale):
    a = _v(axe)
    a = a / np.linalg.norm(a)
    n = _v(normale)
    n = n - a * n.dot(a)
    if np.linalg.norm(n) < 1e-6:
        n = np.array([1.0, 0, 0]) - a * a[0]
    n /= np.linalg.norm(n)
    return a, np.cross(n, a), n                              # long, large, épais


def _lisse_min(a, b, k):
    if k <= 0:
        return np.minimum(a, b)
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0, 1)
    return b * (1 - h) + a * h - k * h * (1 - h)


@contextlib.contextmanager
def fil_du_motif(m, points, normale, largeurs):
    """Kit du bestiaire : pendant ce bloc, les faces versées reçoivent leur place le long de la ligne `points` (nervure, fil du bois)."""
    if not hasattr(m, "_place"):
        yield
        return
    C, rep, ab = [V(q) for q in points], [], [0.0]
    for i in range(len(C)):
        _, s_, u_ = _base(C[min(i + 1, len(C) - 1)] - C[max(i - 1, 0)], normale)
        rep.append((V(s_), V(u_)))
        if i:
            ab.append(ab[-1] + (C[i] - C[i - 1]).length)
    m._ligne, m._memo = (C, rep, ab, [float(x) for x in largeurs]), {}
    try:
        yield
    finally:
        m._ligne = None


class Argile:
    def __init__(self, miroir=True):
        self.gestes, self.miroir = [], miroir
        self.boites = []

    # -------------------------------------------------- volumes
    def _pose(self, f, k, signe, c, r):
        self.gestes.append((f, k, signe))
        if signe > 0:
            c = _v(c)
            self.boites.append((c - r, c + r))
            if self.miroir:
                d = c * np.array([-1, 1, 1])
                self.boites.append((d - r, d + r))

    def oeuf(self, c, r, axe=(0, 0, 1), normale=(0, -1, 0), k=0.12, signe=1):
        """Ellipsoïde : r = (demi-long sur `axe`, demi-large, demi-épais sur `normale`)."""
        A = np.stack(_base(axe, normale))
        c0, r0 = _v(c), np.array([float(x) for x in r])

        def f(P):
            q = (P - c0) @ A.T
            k0 = np.linalg.norm(q / r0, axis=1)
            k1 = np.linalg.norm(q / (r0 * r0), axis=1)
            return np.where(k1 > 1e-9, k0 * (k0 - 1) / np.maximum(k1, 1e-9), -r0.min())
        self._pose(f, k, signe, c, max(r))
        return self

    def muscle(self, a, b, l, e, normale=(0, -1, 0), k=0.1, signe=1, deborde=1.12):
        """Muscle tendu de a à b : demi-largeur l, demi-épaisseur e (sur `normale`)."""
        a, b = _v(a), _v(b)
        L = np.linalg.norm(b - a) / 2 * deborde
        return self.oeuf((a + b) / 2, (L, l, e), b - a, normale, k, signe)

    def fuseau(self, a, b, ra, rb, k=0.1, signe=1, plat=None):
        """Cône à bouts ronds de a à b. plat = (direction, facteur) : aplati dans cette direction."""
        a, b = _v(a), _v(b)
        M = np.eye(3)
        if plat:
            d = _v(plat[0])
            d /= np.linalg.norm(d)
            M = np.eye(3) + np.outer(d, d) * (1 / plat[1] - 1)
        o = (a + b) / 2
        ba = M @ (b - a)
        l2 = max(ba.dot(ba), 1e-9)
        ech = min(1.0, plat[1]) if plat else 1.0

        def f(P):
            q = (P - o) @ M.T + ba / 2
            t = np.clip(q @ ba / l2, 0, 1)
            return (np.linalg.norm(q - t[:, None] * ba, axis=1) - (ra + (rb - ra) * t)) * ech
        self._pose(f, k, signe, o, np.linalg.norm(b - a) / 2 + max(ra, rb) * (plat[1] if plat and plat[1] > 1 else 1))
        return self

    def corde(self, pts, r, k=0.08, signe=1, plat=None):
        """Suite de fuseaux. r : rayon ou liste de rayons."""
        r = r if isinstance(r, (list, tuple)) else [r] * len(pts)
        for i in range(len(pts) - 1):
            self.fuseau(pts[i], pts[i + 1], r[i], r[i + 1], k, signe, plat)
        return self

    def sillon(self, pts, r, k=0.05):
        """Entaille le long d'une ligne."""
        return self.corde(pts, r, k, -1)

    def creuse(self, c, r, axe=(0, 0, 1), normale=(0, -1, 0), k=0.05):
        return self.oeuf(c, r, axe, normale, k, -1)

    # -------------------------------------------------- mesure
    def distance(self, P):
        P = np.atleast_2d(np.asarray(P, float)).copy()
        if self.miroir:
            P[:, 0] = np.abs(P[:, 0])
        d = np.full(len(P), 1e3)
        for f, k, s in self.gestes:
            e = f(P)
            d = _lisse_min(d, e, k) if s > 0 else -_lisse_min(-d, e, k)
        return d

    # -------------------------------------------------- peau
    def _filet(self, pas):
        """Filet de surface : un sommet par case traversée, un quadrilatère par arête traversée."""
        mn = np.min([b[0] for b in self.boites], 0) - pas * 3
        mx = np.max([b[1] for b in self.boites], 0) + pas * 3
        if self.miroir:                                      # plan x = 0 au milieu d'une case : coutures symétriques
            n = math.ceil(max(-mn[0], mx[0]) / pas)
            mn[0], mx[0] = -(n - 0.5) * pas, (n - 0.5) * pas
        nb = [int(round((mx[i] - mn[i]) / pas)) + 1 for i in range(3)]
        g = [mn[i] + np.arange(nb[i]) * pas for i in range(3)]
        X, Y, Z = np.meshgrid(*g, indexing="ij")
        P = np.stack([X.ravel(), Y.ravel(), Z.ravel()], 1)
        D = np.concatenate([self.distance(P[i:i + 200000]) for i in range(0, len(P), 200000)]).reshape(nb)
        S = D < 0
        c = [slice(None, -1), slice(1, None)]
        coins = [(i, j, k) for i in (0, 1) for j in (0, 1) for k in (0, 1)]
        nbS = sum(S[c[i], c[j], c[k]].astype(int) for i, j, k in coins)
        actif = (nbS > 0) & (nbS < 8)
        idx = -np.ones(actif.shape, int)
        idx[actif] = np.arange(actif.sum())
        base = np.argwhere(actif)
        somme, compte = np.zeros((len(base), 3)), np.zeros(len(base))
        for a in coins:
            for ax in range(3):
                if a[ax]:
                    continue
                b = list(a)
                b[ax] = 1
                da = D[tuple((base + a).T)]
                db = D[tuple((base + b).T)]
                m = (da < 0) != (db < 0)
                t = np.where(m, da / np.where(m, da - db, 1), 0)
                p = np.tile(np.array(a, float), (len(base), 1))
                p[:, ax] += t
                somme[m] += p[m]
                compte += m
        pts = mn + (base + somme / compte[:, None]) * pas
        faces = []
        for ax in range(3):
            u, w = (ax + 1) % 3, (ax + 2) % 3
            a = [slice(None)] * 3
            b = [slice(None)] * 3
            a[ax], b[ax] = slice(None, -1), slice(1, None)
            ch = S[tuple(a)] != S[tuple(b)]
            q = np.argwhere(ch)
            q = q[(q[:, u] > 0) & (q[:, w] > 0) & (q[:, u] < nb[u] - 1) & (q[:, w] < nb[w] - 1)]
            du, dw = np.eye(3, dtype=int)[u], np.eye(3, dtype=int)[w]
            v = [idx[tuple(r.T)] for r in (q - du - dw, q - dw, q, q - du)]
            f = np.stack(v, 1)
            inv = ~S[tuple(q.T)]
            f[inv] = f[inv][:, ::-1]
            faces.append(f)
        return pts, np.concatenate(faces)

    def peau(self, triangles, pas=None, poids=None, lisse=2):
        """Points et triangles taillés. poids(P) -> 0..1 : où garder plus de facettes (visage)."""
        if pas is None:
            mn, mx = np.min([b[0] for b in self.boites], 0), np.max([b[1] for b in self.boites], 0)
            pas = max(mx - mn) / 64
        pts, faces = self._filet(pas)
        me = bpy.data.meshes.new("argile")
        me.from_pydata(pts.tolist(), [], faces.tolist())
        me.validate()
        o = bpy.data.objects.new("argile", me)
        bpy.context.scene.collection.objects.link(o)
        t = o.modifiers.new("t", "TRIANGULATE")
        t.quad_method = "SHORTEST_DIAGONAL"
        nb = len(faces) * 2
        d = o.modifiers.new("d", "DECIMATE")
        d.ratio = min(1.0, triangles / nb)
        if self.miroir:
            d.use_symmetry, d.symmetry_axis = True, "X"
        if poids is not None:
            g = o.vertex_groups.new(name="g")
            for i, w in enumerate(np.clip(poids(pts), 0, 1)):
                g.add([i], float(w), "REPLACE")
            d.vertex_group, d.vertex_group_factor, d.invert_vertex_group = "g", 1.0, True
        for _ in range(4):                                   # le poids fausse le compte : on corrige
            dep = bpy.context.evaluated_depsgraph_get()
            r = o.evaluated_get(dep).to_mesh()
            r.calc_loop_triangles()
            n = len(r.loop_triangles)
            if abs(n - triangles) <= max(6, triangles * 0.03):
                break
            d.ratio = min(1.0, max(0.0005, d.ratio * triangles / max(n, 1)))
        P = np.array([v.co[:] for v in r.vertices])
        F = [tuple(t.vertices) for t in r.loop_triangles]
        bpy.data.objects.remove(o)
        return P, F

    def verser(self, m, triangles, peintre, pas=None, poids=None, bouge=None, fil=None, lisse=False):
        """Dépose la peau dans la Sculpture `m`, sur l'articulation courante. fil = [points] : ligne que suit le fil du bois ou du poil."""
        P, F = self.peau(triangles, pas, poids)
        F = np.array(F)
        T = P[F]
        n = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0])
        L = np.linalg.norm(n, axis=1)
        bon = L > 1e-9
        T, n = T[bon], n[bon] / L[bon][:, None]
        c = T.mean(1)
        e = 0.14 * float(np.ptp(P, axis=0).max()) / 2.4
        creux = np.clip((self.distance(c + n * e) - self.distance(c)) / e, 0, 1)
        sortie = []
        for t, no, ce, cr in zip(T, n, c, creux):
            f = NS(p=V(ce), n=V(no), creux=float(cr))
            role = peintre(f) if callable(peintre) else peintre
            pts = [V(q) for q in t]
            if bouge:
                pts = [bouge(q) for q in pts]
            sortie.append((m._art, role, pts))
        if fil:
            larg = float(np.ptp(P, axis=0).min()) / 2
            with fil_du_motif(m, fil, (0, -1, 0.001), [larg] * len(fil)):
                m._verser(sortie)
        else:
            m._verser(sortie)
        if lisse:                                            # visage : lumière douce d'une facette à l'autre
            for (art, _), bm in m.groupes.items():
                couche = bm.faces.layers.int.get("serie")
                if art == m._art and couche:
                    for f in bm.faces:
                        if f[couche] // 2 == m._serie:
                            f.smooth = True
        return len(sortie)

    def au_dessus(self, p, h, exact=False):
        """Pousse p hors de la peau jusqu'à la hauteur h (exact : l'y ramène aussi s'il est plus loin)."""
        p = _v(p)
        for _ in range(12):
            d = self.distance(p)[0]
            if (d >= h and not exact) or abs(d - h) < 0.004:
                break
            g = np.array([self.distance(p + e)[0] - self.distance(p - e)[0] for e in np.eye(3) * 0.02])
            p = p + g / max(np.linalg.norm(g), 1e-9) * (h - d) * 0.8
        return V(p)

    def touche(self, origine, direction, portee=6.0):
        """Point de la peau touché par un rayon (marche de sphères), et sa normale."""
        o, d = _v(origine), _v(direction)
        d /= np.linalg.norm(d)
        t = 0.0
        for _ in range(200):
            x = self.distance(o + d * t)[0]
            if x < 0.002:
                break
            t += max(x * 0.7, 0.002)
            if t > portee:
                raise ValueError(f"rayon dans le vide {origine}")
        p = o + d * t
        h = 0.01
        g = np.array([self.distance(p + e)[0] - self.distance(p - e)[0] for e in np.eye(3) * h])
        return V(p), V(g).normalized()
