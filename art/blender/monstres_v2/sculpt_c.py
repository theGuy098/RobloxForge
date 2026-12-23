"""Sculpture à volumes fondus et facettes nettes (agent bestiaire_c), au-dessus de noyau.Modele.

Principe : un `Sculpt` additionne et soustrait des volumes (distances signées, raccord adouci k), le maille finement, puis
décime en gros triangles PLATS : volumes fondus, facettes nettes, comme les images de référence. `Piece.peindre` découpe la
surface le long d'une ligne exacte (bandes, ventre, masque) : pas de bord en dents de scie.
Repère : celui de noyau (Z haut, avant -Y, gauche +X). Tout est mis à la bonne échelle par noyau.normaliser.
"""
import math

import bmesh
import bpy
import numpy as np
from mathutils import Euler, Vector
from mathutils.bvhtree import BVHTree

from noyau import repere

REGLAGE = {"finesse": 1.0}      # suivi par `monstre` : construire.py baisse la finesse tant que le budget de triangles est dépassé


def monstre(couleurs):
    """Décorateur d'un builder : déclare les couleurs (rôle -> RVB ou (RVB, matière)) et suit la finesse demandée."""
    def deco(fn):
        def builder(m, region):
            REGLAGE["finesse"] = m.finesse
            for r, c in couleurs.items():
                m.couleur(r, *(c if isinstance(c[0], tuple) else (c, "SmoothPlastic")))
            fn(m)
            garder_normales(m)
            det = {}
            for (a, r), bm in m.groupes.items():
                a = a.rstrip("GD")
                det[a] = det.get(a, 0) + sum(len(f.verts) - 2 for f in bm.faces)
            print("   finesse %.1f : %d tris %s" % (m.finesse, m.compter_tris(), det))
        builder.__name__ = fn.__name__
        return builder
    return deco


A = lambda p: np.asarray(p, dtype=float)  # noqa: E731


def _rot(axe=None, haut=(0, 0, 1), rot=None):
    if axe is not None:
        return np.array(repere(axe, haut))
    if rot is not None:
        return np.array(Euler([math.radians(a) for a in rot], "XYZ").to_matrix())
    return np.eye(3)


# ---------------------------------------------------------------- distances (servent aussi de masques de peinture)
def d_ell(c, r, axe=None, haut=(0, 0, 1), rot=None):
    c, r, R = A(c), A(r), _rot(axe, haut, rot)

    def f(P):
        q = (P - c) @ R
        k0 = np.linalg.norm(q / r, axis=1)
        k1 = np.linalg.norm(q / (r * r), axis=1)
        return np.where(k0 < 1e-6, -r.min(), k0 * (k0 - 1.0) / np.maximum(k1, 1e-9))
    return f


def d_cap(a, b, ra, rb=None, ecrase=None):
    """Segment à rayon variable. ecrase=(axe, facteur) : aplatit la section le long de cet axe."""
    a, b, rb = A(a), A(b), ra if rb is None else rb
    ab = b - a

    def f(P):
        q = P
        aa, bb, d = a, b, ab
        if ecrase is not None:
            n = A(ecrase[0]) / np.linalg.norm(ecrase[0])
            s = 1.0 / ecrase[1] - 1.0
            t0 = np.clip(((P - a) @ ab) / max(ab @ ab, 1e-9), 0, 1)
            off = P - (a + t0[:, None] * ab)
            q = P + (off @ n)[:, None] * n * s
        t = np.clip(((q - aa) @ d) / max(d @ d, 1e-9), 0, 1)
        return np.linalg.norm(q - (aa + t[:, None] * d), axis=1) - (ra + (rb - ra) * t)
    return f


def d_box(c, h, r=0.05, axe=None, haut=(0, 0, 1), rot=None):
    c, h, R = A(c), A(h) - r, _rot(axe, haut, rot)

    def f(P):
        q = np.abs((P - c) @ R) - h
        return np.linalg.norm(np.maximum(q, 0), axis=1) + np.minimum(q.max(axis=1), 0) - r
    return f


def d_plan(p, n):
    """Négatif du côté opposé à n."""
    p, n = A(p), A(n) / np.linalg.norm(n)
    return lambda P: (P - p) @ n


def d_bande(p, n, demi):
    f = d_plan(p, n)
    return lambda P: np.abs(f(P)) - demi


def d_sym(f):
    """Masque répété en miroir sur X."""
    def g(P):
        Q = P.copy()
        Q[:, 0] = np.abs(Q[:, 0])
        return f(Q)
    return g


def d_et(*fs):
    return lambda P: np.max([f(P) for f in fs], axis=0)


def d_ou(*fs):
    return lambda P: np.min([f(P) for f in fs], axis=0)


def d_non(f):
    return lambda P: -f(P)


def d_zigzag(f, axe, pas, amp):
    """Décale un masque en dents : f + onde triangulaire le long de axe."""
    axe = A(axe) / np.linalg.norm(axe)
    return lambda P: f(P) + amp * (2 * np.abs(((P @ axe) / pas) % 1.0 - 0.5) * 2 - 1)


# ---------------------------------------------------------------- pièce maillée
class Piece:
    def __init__(self, v, t, role):
        self.v, self.t, self.roles = np.asarray(v, float), [tuple(x) for x in t], [role] * len(t)
        self._bvh = None

    def bvh(self):
        if self._bvh is None:
            self._bvh = BVHTree.FromPolygons([tuple(p) for p in self.v], self.t)
        return self._bvh

    def peindre(self, role, masque, seulement=None, colle=0.16):
        """Donne `role` à la zone masque < 0, en coupant les triangles sur la ligne. seulement : rôles touchés."""
        f = masque(self.v).astype(float)
        act = [i for i, r in enumerate(self.roles) if seulement is None or r in seulement]
        for i in act:                                   # colle les sommets presque sur la ligne : pas d'éclats
            a = self.t[i]
            for x, y in ((a[0], a[1]), (a[1], a[2]), (a[2], a[0])):
                if f[x] * f[y] < 0:
                    s = f[x] / (f[x] - f[y])
                    if s < colle:
                        f[x] = 0.0
                    elif s > 1 - colle:
                        f[y] = 0.0
        v, coupe = list(self.v), {}

        def point(x, y):
            c = (min(x, y), max(x, y))
            if c not in coupe:
                s = f[x] / (f[x] - f[y])
                v.append(self.v[x] + (self.v[y] - self.v[x]) * s)
                coupe[c] = len(v) - 1
            return coupe[c]
        T, Ro, acts = [], [], set(act)
        for i, a in enumerate(self.t):
            r = self.roles[i]
            if i not in acts:
                T.append(a)
                Ro.append(r)
                continue
            fa = [f[x] for x in a]
            if min(fa) >= 0 or max(fa) <= 0:
                T.append(a)
                Ro.append(role if min(fa) < 0 and role else r)
                continue
            for sens in (-1, 1):
                poly = []
                for k in range(3):
                    x, y = a[k], a[(k + 1) % 3]
                    if f[x] * sens >= 0:
                        poly.append(x)
                    if f[x] * f[y] < 0:
                        poly.append(point(x, y))
                for k in range(1, len(poly) - 1):
                    T.append((poly[0], poly[k], poly[k + 1]))
                    Ro.append(role if sens < 0 and role else r)
        # triangles voisins d'une coupe commune mais non actifs : la géométrie reste coplanaire, aucun trou visible
        self.v, self.t, self.roles, self._bvh = np.array(v), T, Ro, None
        return self


    def bandes(self, role, f, positions, demi, limite=None, seulement=None):
        """Bandes nettes même plus fines que les triangles : f = distance signée (d_plan, d_ell...), une bande |f - t| < demi par position t."""
        for t in positions:
            for e in (-demi, demi):
                self.peindre(None, lambda P, e=e, t=t: f(P) - t - e, seulement)
        c = np.array([self.v[list(x)].mean(0) for x in self.t])
        d, dans = f(c), limite(c) < 0 if limite else np.ones(len(c), bool)
        for i, r in enumerate(self.roles):
            if dans[i] and (seulement is None or r in seulement) and any(abs(d[i] - t) < demi for t in positions):
                self.roles[i] = role
        return self


def oriente(p):
    """Solide fermé d'enroulement cohérent : le retourne si son volume signé est négatif (faces vers l'extérieur)."""
    a, b, c = (p.v[[t[i] for t in p.t]] - p.v.mean(0) for i in range(3))
    if np.einsum("ij,ij->i", a, np.cross(b, c)).sum() < 0:
        p.t = [tuple(reversed(t)) for t in p.t]
    return p


def garder_normales(m):
    """Chaque volume est déjà orienté AVANT la découpe des couleurs : on neutralise la réorientation du noyau pour ce modèle
    (elle devine le sens des morceaux ouverts ou creux, fond de gueule ou ventre peint, et peut se tromper)."""
    assert hasattr(m, "_orienter_par_articulation"), "noyau.py a changé : revoir garder_normales"
    m._orienter_par_articulation = lambda: None


def _surface_nets(f, mn, mx, pas):
    n = np.maximum(np.ceil((mx - mn) / pas).astype(int) + 1, 4)
    axes = [mn[i] + np.arange(n[i]) * pas for i in range(3)]
    G = np.stack(np.meshgrid(*axes, indexing="ij"), -1).reshape(-1, 3)
    D = f(G).reshape(n)
    s = D < 0
    c = [s[(slice(i, n[0] - 1 + i), slice(j, n[1] - 1 + j), slice(k, n[2] - 1 + k))] for i in (0, 1) for j in (0, 1) for k in (0, 1)]
    nb = np.sum(c, axis=0)
    act = (nb > 0) & (nb < 8)
    idx = -np.ones(act.shape, int)
    cel = np.argwhere(act)
    idx[act] = np.arange(len(cel))
    som, poids = np.zeros((len(cel), 3)), np.zeros(len(cel))
    co = [(i, j, k) for i in (0, 1) for j in (0, 1) for k in (0, 1)]
    for a in range(8):
        for ax in range(3):
            if co[a][ax]:
                continue
            b = list(co[a])
            b[ax] = 1
            da = D[tuple((cel + co[a]).T)]
            db = D[tuple((cel + b).T)]
            m = (da < 0) != (db < 0)
            t = np.where(m, da / np.where(m, da - db, 1), 0)
            p = np.array(co[a], float)[None] + np.eye(3)[ax][None] * t[:, None]
            som += p * m[:, None]
            poids += m
    v = mn + (cel + som / poids[:, None]) * pas
    quads = []
    for ax in range(3):
        o1, o2 = (ax + 1) % 3, (ax + 2) % 3
        sl0, sl1 = [slice(None)] * 3, [slice(None)] * 3
        sl0[ax], sl1[ax] = slice(0, -1), slice(1, None)
        ch = s[tuple(sl0)] != s[tuple(sl1)]
        e = np.argwhere(ch)
        e = e[(e[:, o1] > 0) & (e[:, o2] > 0) & (e[:, o1] < n[o1] - 1) & (e[:, o2] < n[o2] - 1)]
        dedans = s[tuple(e.T)]
        d1, d2 = np.eye(3, dtype=int)[o1], np.eye(3, dtype=int)[o2]
        q = np.stack([idx[tuple((e - d1 - d2).T)], idx[tuple((e - d2).T)], idx[tuple(e.T)], idx[tuple((e - d1).T)]], 1)
        q[~dedans] = q[~dedans][:, ::-1]
        quads.append(q)
    return v, np.concatenate(quads)


class Sculpt:
    def __init__(self, k=0.1, sym=True):
        self.k, self.sym, self.ops, self.mn, self.mx = k, sym, [], [], []

    def _add(self, f, k, op, mn, mx):
        self.ops.append((f, self.k if k is None else k, op))
        if op == "+":
            self.mn.append(mn)
            self.mx.append(mx)
        return self

    def ell(self, c, r, axe=None, haut=(0, 0, 1), rot=None, k=None, op="+"):
        R, c, r = _rot(axe, haut, rot), A(c), A(r)
        e = np.sqrt(((R * r) ** 2).sum(1))
        return self._add(d_ell(c, r, axe, haut, rot), k, op, c - e, c + e)

    def cap(self, a, b, ra, rb=None, k=None, op="+", ecrase=None):
        a, b, rb = A(a), A(b), ra if rb is None else rb
        return self._add(d_cap(a, b, ra, rb, ecrase), k, op, np.minimum(a - ra, b - rb), np.maximum(a + ra, b + rb))

    def chaine(self, pts, rayons, k=None, op="+", ecrase=None):
        for i in range(len(pts) - 1):
            self.cap(pts[i], pts[i + 1], rayons[i], rayons[i + 1], k, op, ecrase)
        return self

    def box(self, c, h, r=0.05, axe=None, haut=(0, 0, 1), rot=None, k=None, op="+"):
        R, c, h = _rot(axe, haut, rot), A(c), A(h)
        e = np.sqrt(((R * h) ** 2).sum(1)) * 1.3
        return self._add(d_box(c, h, r, axe, haut, rot), k, op, c - e, c + e)

    def raser(self, p, n, k=0.02):
        """Enlève tout ce qui dépasse du plan (p, n) : pan net."""
        return self._add(d_non(d_plan(p, n)), k, "-", None, None)

    def dist(self, P):
        Q = P
        if self.sym:
            Q = P.copy()
            Q[:, 0] = np.abs(Q[:, 0])
        d = np.full(len(P), 1e3)
        for f, k, op in self.ops:
            g = f(Q)
            if op == "+":
                if k > 0:
                    h = np.maximum(k - np.abs(d - g), 0) / k
                    d = np.minimum(d, g) - h * h * k * 0.25
                else:
                    d = np.minimum(d, g)
            else:
                g = -g
                if k > 0:
                    h = np.maximum(k - np.abs(d - g), 0) / k
                    d = np.maximum(d, g) + h * h * k * 0.25
                else:
                    d = np.maximum(d, g)
        return d

    def mailler(self, role, tris, res=46):
        tris = tris * REGLAGE["finesse"] ** 1.6
        mn, mx = np.min(self.mn, 0), np.max(self.mx, 0)
        if self.sym:
            b = max(abs(mn[0]), abs(mx[0]))
            mn[0], mx[0] = -b, b
        mn, mx = mn - self.k * 0.3, mx + self.k * 0.3
        pas = (mx - mn).max() / res
        mn, mx = mn - pas * 2, mx + pas * 2
        if self.sym:                                    # grille centrée sur x = 0 : maillage symétrique
            nx = int(math.ceil(mx[0] / pas)) + 0.5
            mn[0], mx[0] = -nx * pas, nx * pas
        v, q = _surface_nets(self.dist, mn, mx, pas)
        me = bpy.data.meshes.new("s")
        me.from_pydata(v.tolist(), [], q.tolist())
        ob = bpy.data.objects.new("s", me)
        bpy.context.scene.collection.objects.link(ob)
        nt = 2 * len(q)
        if nt > tris:
            mod = ob.modifiers.new("d", "DECIMATE")
            mod.ratio = tris / nt
            mod.use_symmetry = self.sym
            mod.symmetry_axis = "X"
            mod.use_collapse_triangulate = True
        dg = bpy.context.evaluated_depsgraph_get()
        me2 = bpy.data.meshes.new_from_object(ob.evaluated_get(dg))
        bm = bmesh.new()
        bm.from_mesh(me2)
        bmesh.ops.triangulate(bm, faces=bm.faces)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.verts.index_update()
        p = Piece([tuple(x.co) for x in bm.verts], [[x.index for x in f.verts] for f in bm.faces], role)
        bm.free()
        bpy.data.objects.remove(ob)
        bpy.data.meshes.remove(me)
        bpy.data.meshes.remove(me2)
        return p


# ---------------------------------------------------------------- pose dans le modèle
def poser(m, art, p, mir=False, table=None):
    """Range la pièce dans l'articulation `art` (facettes plates). mir : miroir sur X. table : remplacement de rôles."""
    with m.art(art):
        som = {}
        for t, r in zip(p.t, p.roles):
            r = (table or {}).get(r, r)
            bm = m._bm(r)
            vs = []
            for i in t:
                if (r, i) not in som:
                    x, y, z = p.v[i]
                    som[(r, i)] = bm.verts.new((-x if mir else x, y, z))
                vs.append(som[(r, i)])
            if len(set(vs)) < 3:
                continue
            f = bm.faces.new(list(reversed(vs)) if mir else vs)
            f.smooth = False


def paire(m, art, p, table=None):
    poser(m, art + "G", p)
    poser(m, art + "D", p, mir=True, table=table)


def fusion(*ps):
    v, t, r, n = [], [], [], 0
    for p in ps:
        v.append(p.v)
        t += [tuple(i + n for i in x) for x in p.t]
        r += p.roles
        n += len(p.v)
    q = Piece(np.concatenate(v), t, "x")
    q.roles = r
    return q


def lame(role, pts, larg, ep, lat, cotes=4):
    """Lame ou mèche facettée le long de pts : section en losange (larg vers `lat`, ep perpendiculaire), pointe au dernier point.
    larg/ep : un nombre par point sauf le dernier."""
    pts = [A(p) for p in pts]
    lat = A(lat)
    n = len(pts) - 1
    larg = [larg] * n if np.isscalar(larg) else larg
    ep = [ep] * n if np.isscalar(ep) else ep
    v, t = [], []
    for i in range(n):
        d = pts[min(i + 1, n)] - pts[max(i - 1, 0)]
        d /= np.linalg.norm(d)
        s = lat - d * (lat @ d)
        s /= max(np.linalg.norm(s), 1e-9)
        o = np.cross(d, s)
        for k in range(cotes):
            a = k / cotes * math.tau
            v.append(pts[i] + s * math.cos(a) * larg[i] + o * math.sin(a) * ep[i])
    v.append(pts[-1])
    for i in range(n - 1):
        for k in range(cotes):
            j = (k + 1) % cotes
            a, b, c, d = i * cotes + k, i * cotes + j, (i + 1) * cotes + j, (i + 1) * cotes + k
            t += [(a, b, c), (a, c, d)]
    for k in range(cotes):
        t.append(((n - 1) * cotes + k, (n - 1) * cotes + (k + 1) % cotes, len(v) - 1))
    for k in range(1, cotes - 1):
        t.append((0, k + 1, k))
    return oriente(Piece(v, t, role))


def griffe(role, base, dir_, haut, L, r, courbe=0.35):
    """Griffe claire à 5 pans, bombée puis pointue, qui plonge vers le bas."""
    d, h = A(dir_) / np.linalg.norm(dir_), A(haut) / np.linalg.norm(haut)
    b = A(base)
    lat = np.cross(h, d)
    return lame(role, [b - d * L * 0.15, b + d * L * 0.3 + h * r * 0.25, b + d * L - h * L * courbe], [r * 0.85, r], [r * 0.85, r], lat, cotes=5)


def pic(role, base, pointe, larg, ep, lat, ventre=0.35):
    """Mèche de fourrure ou écaille : losange large au tiers, pointue."""
    b, p = A(base), A(pointe)
    return lame(role, [b, b + (p - b) * ventre, p], [larg * 0.7, larg], [ep * 0.7, ep], lat)


# ---------------------------------------------------------------- oeil et décalques projetés sur une surface
FORMES = {
    # coin intérieur à gauche (-1), coin extérieur à droite (+1), haut = +y
    "amande": [(-1, -0.15), (-0.55, 0.38), (0.1, 0.55), (0.7, 0.42), (1, 0.1), (0.55, -0.38), (-0.05, -0.52), (-0.6, -0.42)],
    "colere": [(-1, -0.28), (-0.35, 0.08), (0.35, 0.42), (1, 0.62), (0.85, 0.0), (0.35, -0.48), (-0.25, -0.6), (-0.75, -0.5)],
    "triste": [(-1, 0.55), (-0.35, 0.4), (0.35, 0.12), (1, -0.25), (0.6, -0.55), (0.05, -0.7), (-0.5, -0.55), (-0.9, 0.0)],
    "rond": [(math.cos(a / 9 * math.tau), math.sin(a / 9 * math.tau)) for a in range(9)],
    "mi_clos": [(-1, 0.05), (-0.4, 0.14), (0.4, 0.16), (1, 0.1), (0.7, -0.42), (0.1, -0.66), (-0.5, -0.5)],
    "fente": [(0, 1), (0.5, 0.35), (0.5, -0.35), (0, -1), (-0.5, -0.35), (-0.5, 0.35)],
}


def decalque(role, surf, c, n, haut, pts, dessus, bombe=0.0, prof=None, simple=False):
    """Polygone 2D (u, v en studs) projeté sur la surface `surf` depuis l'extérieur (n) et décollé de `dessus` ; centre bombé."""
    c, n = Vector(c), Vector(n).normalized()
    u = Vector(haut).cross(n).normalized()
    w = n.cross(u)
    R = prof or 3 * max(max(abs(a), abs(b)) for a, b in pts)
    cx, cy = sum(a for a, _ in pts) / len(pts), sum(b for _, b in pts) / len(pts)
    anneau2 = [((a + cx) / 2, (b + cy) / 2) for a, b in pts]

    def proj(a, b, h):
        o = c + u * a + w * b
        hit = surf.bvh().ray_cast(o + n * R, -n, 2 * R)
        return np.array((hit[0] if hit[0] is not None else o) + n * h)
    k = len(pts)
    fond = 0.35 * R / 3                                 # sommet enfoui : volume fermé, donc normales sûres (Roblox masque les faces arrière)
    if simple:                                          # tache peinte : un éventail, 1 triangle par côté
        return oriente(Piece([proj(a, b, dessus) for a, b in pts] + [proj(cx, cy, dessus + bombe), proj(cx, cy, -fond)],
                     [(i, (i + 1) % k, k) for i in range(k)] + [((i + 1) % k, i, k + 1) for i in range(k)], role))
    v = [proj(a, b, dessus) for a, b in pts] + [proj(a, b, dessus + bombe * 0.75) for a, b in anneau2] + [proj(cx, cy, dessus + bombe), proj(cx, cy, -fond)]
    t = [((i + 1) % k, i, 2 * k + 1) for i in range(k)]
    for i in range(k):
        j = (i + 1) % k
        t += [(i, j, k + j), (i, k + j, k + i), (k + i, k + j, 2 * k)]
    return oriente(Piece(v, t, role))


def oeil(surf, c, n, l, haut=(0, 0, 1), forme="colere", angle=0.0, cerne="sombre", iris="oeil", pupille="sombre", reflet="griffe",
         fente=False, bord=1.28, regard=(0.0, 0.0), taille_pupille=0.42, bombe=0.12, hauteur=1.0, cote=1):
    """Oeil peint en relief du côté gauche (+X) : cerne, iris, pupille, reflet. `l` = demi-largeur. Coin intérieur vers le nez."""
    ca, sa = math.cos(math.radians(angle)), math.sin(math.radians(angle))
    # u = haut x n : pour un oeil gauche regardant -Y, u = +X, donc l'extérieur est à droite
    F = [(a * cote, b * hauteur) for a, b in FORMES[forme]]

    def tr(pts, e, dx=0, dy=0):
        return [((a * e + dx) * ca - (b * e + dy) * sa, (a * e + dx) * sa + (b * e + dy) * ca) for a, b in pts]
    ps = []
    if cerne:
        ps.append(decalque(cerne, surf, c, n, haut, [(a * l, b * l) for a, b in tr(F, bord)], l * 0.05, l * bombe * 0.3, simple=True))
    ps.append(decalque(iris, surf, c, n, haut, [(a * l, b * l) for a, b in tr(F, 1.0)], l * 0.12, l * bombe))
    yc = sum(b for _, b in F) / len(F)
    if pupille:
        P = FORMES["fente"] if fente else FORMES["rond"][:]
        e = taille_pupille
        P = [(a * e * (0.62 if fente else 1), b * e * (1.15 if fente else 1)) for a, b in P]
        ps.append(decalque(pupille, surf, c, n, haut, [(a * l, b * l) for a, b in tr(P, 1.0, regard[0], yc + regard[1])], l * 0.2, l * bombe * 0.8, simple=True))
        if reflet:
            P2 = [(a * e * 0.36, b * e * 0.36) for a, b in FORMES["rond"][::2]]
            ps.append(decalque(reflet, surf, c, n, haut, [(a * l, b * l) for a, b in tr(P2, 1.0, regard[0] + e * 0.35, yc + regard[1] + e * 0.42)],
                               l * 0.32, l * bombe * 0.8, simple=True))
    return fusion(*ps)


def deux(m, art, p):
    poser(m, art, p)
    poser(m, art, p, mir=True)


def dents(role, surf_pts, dirs, tailles, r, lat=(1, 0, 0), courbe=0.0):
    """Rangée de dents : une par point."""
    ps = []
    for p, d, L in zip(surf_pts, dirs, tailles):
        p, d = A(p), A(d) / np.linalg.norm(d)
        rr = r * (0.6 + 0.4 * L / max(tailles))
        ps.append(lame(role, [p - d * L * 0.2, p + d * L * 0.3, p + d * L], [rr * 0.9, rr], [rr * 0.9, rr], lat, cotes=5))
    return fusion(*ps)


def tuyau(role, pts, ray, cotes=6, ferme=True, lat=(1, 0, 0)):
    """Tube facetté bouts plats (corde, bâton, anneau si pts boucle)."""
    p = lame(role, list(pts) + [A(pts[-1]) + (A(pts[-1]) - A(pts[-2])) * 0.01], ray, ray, lat, cotes)
    return p


def anneau(role, c, axe, R, r, haut=(0, 0, 1), n=10, cotes=5, ovale=1.0):
    """Tore facetté autour de `axe` (bracelet, collier)."""
    M = np.array(repere(axe, haut))
    c = A(c)
    v, t = [], []
    for i in range(n):
        a = i / n * math.tau
        d = M[:, 1] * math.cos(a) + M[:, 2] * math.sin(a) * ovale
        dn = d / np.linalg.norm(d)
        for k in range(cotes):
            b = k / cotes * math.tau
            v.append(c + d * R + dn * math.cos(b) * r + M[:, 0] * math.sin(b) * r)
    for i in range(n):
        for k in range(cotes):
            a, b = i * cotes + k, i * cotes + (k + 1) % cotes
            cc, d = ((i + 1) % n) * cotes + (k + 1) % cotes, ((i + 1) % n) * cotes + k
            t += [(a, b, cc), (a, cc, d)]
    return oriente(Piece(v, t, role))


def meche(role, surf, c, dir_, L, W, ep=None, leve=0.12, ventre=0.4):
    """Plaque de fourrure, d'écaille ou de plume couchée sur la surface : base enfoncée, pointe un peu décollée (leve, part de L)."""
    ep = ep or W * 0.35
    q, n, _, _ = surf.bvh().find_nearest(Vector(c))
    q, n, d = np.array(q), np.array(n), A(dir_)
    d = d - n * (d @ n)
    d /= np.linalg.norm(d)
    b = q - n * ep * 0.5
    return lame(role, [b - d * L * 0.12, b + d * L * ventre + n * ep * 0.45, b + d * L + n * L * leve], [W * 0.75, W], [ep * 0.6, ep], np.cross(n, d))


def meches(role, surf, liste, **kw):
    """liste de (centre, direction, longueur, largeur)."""
    return fusion(*[meche(role, surf, c, d, L, W, **kw) for c, d, L, W in liste])


def gueule_bas(m, art, peau, dedans, langue, pts, larg, ep, tris=130, res=40, creux=0.6, pointe_langue=None, larg_langue=None):
    """Mâchoire inférieure en cuillère : dessous `peau`, dessus creusé `dedans`, langue. pts : arrière -> avant. Renvoie la pièce."""
    s = Sculpt(k=min(ep) * 0.8)
    for i in range(len(pts) - 1):
        for x0, x1 in ((larg[i], larg[i + 1]),):
            s.cap((x0 - ep[i], pts[i][1], pts[i][2]), (x1 - ep[i + 1], pts[i + 1][1], pts[i + 1][2]), ep[i], ep[i + 1])
            s.cap((0, pts[i][1], pts[i][2] - ep[i] * 0.4), (0, pts[i + 1][1], pts[i + 1][2] - ep[i + 1] * 0.4), ep[i], ep[i + 1])
    p = s.mailler(peau, tris, res)
    top = lambda P: -(P[:, 2] - np.interp(-P[:, 1], [-q[1] for q in pts], [q[2] for q in pts])) + 0.0  # noqa: E731
    bord = lambda P: np.abs(P[:, 0]) - np.interp(-P[:, 1], [-q[1] for q in pts], [w * creux for w in larg])  # noqa: E731
    p.peindre(dedans, d_et(top, bord, d_plan((0, pts[-1][1] + ep[-1] * 0.2, 0), (0, -1, 0))))
    poser(m, art, p)
    if langue:
        L = [A(q) + A((0, 0, ep[i] * 0.75)) for i, q in enumerate(pts)]
        L[-1] = lerp2(L[-2], L[-1], 0.75)
        w = larg_langue or [x * 0.45 for x in larg]
        poser(m, art, lame(langue, L + [A(pointe_langue) if pointe_langue is not None else L[-1] + A((0, -ep[-1], 0))], w, [e * 0.5 for e in ep],
                           (1, 0, 0), cotes=6))
    return p


def lerp2(a, b, t):
    return A(a) + (A(b) - A(a)) * t


def dard(pied, bout, base, d, L, r, lat=None, cotes=4, part=0.55):
    """Piquant bicolore : fût `pied`, pointe `bout`. La base doit être enfoncée dans le corps."""
    b, d = A(base), A(d) / np.linalg.norm(d)
    if lat is None:
        lat = np.cross(d, (0.3, 0.2, 1) if abs(d[2]) < 0.9 else (1, 0, 0))
    p = lame(pied, [b, b + d * L * part, b + d * L], [r, r * 0.8], [r, r * 0.8], lat, cotes)
    if bout:
        p.roles = [bout if (len(p.v) - 1) in t else pied for t in p.t]
    return p


def dome(n, zmin=-0.1, tour=2.399963):
    """n directions réparties régulièrement sur la calotte z >= zmin (spirale de Fibonacci)."""
    k = np.arange(n) + 0.5
    z = 1 - k / n * (1 - zmin)
    r = np.sqrt(np.maximum(1 - z * z, 0))
    return np.stack([np.sin(k * tour) * r, np.cos(k * tour) * r, z], 1)


def penne(pied, bout, base, d, L, W, ep, lat, part=0.72):
    """Longue plume ou latte plate bicolore : `pied` jusqu'à `part`, pointe `bout`."""
    b, d = A(base), A(d) / np.linalg.norm(d)
    p = lame(pied, [b, b + d * L * part, b + d * L], [W * 0.75, W], [ep, ep], lat)
    if bout:
        p.roles = [bout if (len(p.v) - 1) in t else pied for t in p.t]
    return p
