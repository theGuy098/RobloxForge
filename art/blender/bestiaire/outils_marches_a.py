"""Outils de sculpture des marches (sylvain_ronceux, tronc_grincheux, cerf_lunaire) : par-dessus sculpture_b.Sculpture.

- Peau : photo de la surface déjà construite, pour coller des lames dessus.
- lame : lame de bois, muscle ou mèche qui épouse la peau (dos bombé, bords plantés dans la matière).
- grille : peau modelée point par point (visage), quadrilatères pliés à la diagonale la plus courte.
- coque : enveloppe convexe (planche brisée, phalange, arcade).
- feuille, tube, epine : petits détails.
Même repère que Sculpture : avant -Y, haut +Z, gauche du monstre +X. Ce fichier n'est pas un monstre."""
import contextlib
import math

import bmesh
from mathutils import Vector as V
from mathutils.bvhtree import BVHTree

from sculpture_b import courbe, hasard  # noqa: F401 (repris par les monstres)


def cyl(a, z, r=6.0, cy=0.0, cx=0.0):
    """Point autour d'un axe vertical : angle a en degrés, 0 = devant, 90 = gauche du monstre, 180 = dos."""
    t = math.radians(a)
    return V((cx + math.sin(t) * r, cy - math.cos(t) * r, z))


class Peau:
    def __init__(self, m, arts=None, sauf=()):
        vs, ps = [], []
        for (art, role), bm in m.groupes.items():
            if (arts and art not in arts) or role in sauf:
                continue
            for f in bm.faces:
                ps.append(list(range(len(vs), len(vs) + len(f.verts))))
                vs += [v.co.copy() for v in f.verts]
        self.arbre = BVHTree.FromPolygons(vs, ps)

    def tir(self, o, d):
        p, n, _, _ = self.arbre.ray_cast(V(o), V(d).normalized())
        if p is None:
            return None
        return p, (n if n.dot(V(d)) < 0 else -n)

    def pres(self, p):
        q, n, _, _ = self.arbre.find_nearest(V(p))
        return q, n


def _quad(m, role, pts, dehors):
    pts = [V(p) for p in pts]
    n = V()
    for i in range(1, len(pts) - 1):
        n += (pts[i] - pts[0]).cross(pts[i + 1] - pts[0])
    if n.dot(dehors) < 0:
        pts.reverse()
    return (m._art, role, pts)


@contextlib.contextmanager
def ligne(m, pts, larg, cote):
    """Donne au kit la ligne et le côté de la pièce en cours : le fil du bois, la nervure et les mèches suivent alors cette ligne."""
    pts = [V(p) for p in pts]
    L = larg if isinstance(larg, (list, tuple)) else [larg] * len(pts)
    F, ab, k = [], [0.0], len(pts)
    for i in range(k):
        t = (pts[min(i + 1, k - 1)] - pts[max(i - 1, 0)]).normalized()
        s = V(cote) - t * V(cote).dot(t)
        if s.length < 0.05:
            s = V((0, 1, 0)) - t * t.y
        s.normalize()
        F.append((s, t.cross(s).normalized()))
        if i:
            ab.append(ab[-1] + (pts[i] - pts[i - 1]).length)
    m._ligne, m._memo = (pts, F, ab, [max(0.02, float(x)) for x in L]), {}
    try:
        yield
    finally:
        m._ligne = None


def lame(m, peau, role, pts, larg, ep, axe=None, bouts=("pointe", "pointe"), enfonce=0.04, crete=0.0, bord=None, arete=0.3):
    """Lame bombée posée sur `peau` le long de `pts` (points près de la surface). larg, ep : nombre ou liste (demi-largeur, relief).
    axe : None = projection au plus près ; sinon (point, direction) d'un axe : projection vers cet axe.
    arete : lame à deux pans, arête vive décalée vers un bord ; None = dessus plat à trois pans.
    bouts : pointe (se ferme en pointe plantée) ou coupe (bout franc). crete : arête centrale relevée. bord : rôle des flancs."""
    k = len(pts)
    L = larg if isinstance(larg, (list, tuple)) else [larg * (0.55 if i in (0, k - 1) else 1.0) for i in range(k)]
    H = ep if isinstance(ep, (list, tuple)) else [ep * (0.7 if i in (0, k - 1) else 1.0) for i in range(k)]
    P = []
    for p in pts:
        p = V(p)
        if axe:
            a, d = V(axe[0]), V(axe[1]).normalized()
            c = a + d * (p - a).dot(d)
            u = (p - c).normalized()
            r = peau.tir(c + u * 4, -u) or peau.pres(p)
        else:
            r = peau.pres(p)
        P.append((V(r[0]), V(r[1]).normalized()))
    anneaux = []
    for i, (p, n) in enumerate(P):
        t = (P[min(i + 1, k - 1)][0] - P[max(i - 1, 0)][0]).normalized()
        n = (n - t * n.dot(t)).normalized()
        s = t.cross(n).normalized()
        w, h = L[i], H[i]

        def bordure(q):
            r = peau.tir(q + n * w * 1.2, -n)
            if r and (r[0] - q).length < w * 1.6:
                q = r[0]
            return q - n * enfonce
        g, d = bordure(p - s * w), bordure(p + s * w)
        hg, hd = p - s * w * 0.62 + n * h, p + s * w * 0.62 + n * h
        if arete is not None:                                # deux pans : arête vive décalée de `arete` (-1..1)
            a = [g, p + s * w * arete + n * h * 1.15, d]
        else:
            a = [g, hg, hd, d] if not crete else [g, hg, p + n * (h + crete), hd, d]
        anneaux.append((a, p, n, t))
    F = []
    for i in range(k - 1):
        A, _, n1, _ = anneaux[i]
        B, _, n2, _ = anneaux[i + 1]
        nb = len(A)
        for j in range(nb - 1):
            r = role(i / max(1, k - 2)) if callable(role) else role
            if bord and j in (0, nb - 2):
                r = bord
            milieu = (A[j] + A[j + 1] + B[j] + B[j + 1]) / 4 - (P[i][0] + P[i + 1][0]) / 2
            F.append(_quad(m, r, [A[j], A[j + 1], B[j + 1], B[j]], milieu + (n1 + n2) * 0.02))
        F.append(_quad(m, role if isinstance(role, str) else role(0), [A[0], A[-1], B[-1], B[0]], -(n1 + n2)))     # dessous : gardé par elaguer s'il se voit
    for i, sens in ((0, -1), (k - 1, 1)):
        A, p, n, t = anneaux[i]
        mode = bouts[0 if i == 0 else 1]
        r = role(0 if i == 0 else 1) if callable(role) else role
        if mode == "pointe":
            q = p + t * sens * L[i] * 1.3
            s = peau.tir(q + n * 0.5, -n)
            if s and (s[0] - q).length < L[i] * 2:
                q = s[0]
            q = q - n * enfonce
            for j in range(len(A) - 1):
                F.append(_quad(m, r, [A[j], A[j + 1], q], n * 0.6 + t * sens))
            F.append(_quad(m, r, [A[0], A[-1], q], -n))
        else:
            F.append(_quad(m, r, A, t * sens))
    with ligne(m, [p for p, _ in P], L, P[0][1].cross(P[-1][0] - P[0][0])):
        m._verser(F)


def grille(m, role, lignes, dehors=(0, -1, 0), fil=None):
    """Peau faite de lignes de points (toutes de même longueur). role : nom ou fonction(i, j, centre). dehors : direction de l'extérieur.
    fil : (bas, haut, demi-largeur) = sens des fibres."""
    F, d = [], V(dehors)
    for i in range(len(lignes) - 1):
        for j in range(len(lignes[0]) - 1):
            q = [V(lignes[i][j]), V(lignes[i][j + 1]), V(lignes[i + 1][j + 1]), V(lignes[i + 1][j])]
            c = sum(q, V()) / 4
            r = role(i, j, c) if callable(role) else role
            if r is None:
                continue
            u = []
            for p in q:
                if all((p - o).length > 1e-4 for o in u):
                    u.append(p)
            if len(u) < 3:
                continue
            if len(u) == 3:
                F.append(_quad(m, r, u, d))
            elif (q[0] - q[2]).length <= (q[1] - q[3]).length:
                F += [_quad(m, r, [q[0], q[1], q[2]], d), _quad(m, r, [q[0], q[2], q[3]], d)]
            else:
                F += [_quad(m, r, [q[0], q[1], q[3]], d), _quad(m, r, [q[1], q[2], q[3]], d)]
    if fil:
        with ligne(m, fil[:2], fil[2], (1, 0, 0)):
            m._verser(F)
    else:
        m._verser(F)


def coque(m, role, pts, sans=None, fil=None):
    """Enveloppe convexe. role : nom ou fonction(normale, centre). sans : direction dont les faces (cachées) sont retirées.
    fil : (début, fin, demi-largeur, côté) = sens des fibres."""
    bm = bmesh.new()
    vs = [bm.verts.new(V(p)) for p in pts]
    bmesh.ops.convex_hull(bm, input=vs)
    bmesh.ops.dissolve_limit(bm, angle_limit=0.06, verts=bm.verts[:], edges=bm.edges[:])
    c = sum((V(p) for p in pts), V()) / len(pts)
    F = []
    for f in bm.faces:
        n = f.normal.copy()
        o = f.calc_center_median()
        p = [v.co.copy() for v in f.verts]
        if n.dot(o - c) < 0:
            n, p = -n, p[::-1]
        if sans is not None and n.dot(V(sans).normalized()) > 0.8:
            continue
        F.append((m._art, role(n, o) if callable(role) else role, p))
    bm.free()
    if fil:
        with ligne(m, fil[:2], fil[2], fil[3]):
            m._verser(F)
    else:
        m._verser(F)


def planche(m, role, base, bout, l, ep, normale, l2=None, pointe=0.35, biais=0.0, vrille=0.0, arete=0.25):
    """Planche de bois taillée : bas et haut de largeurs l et l2, sommet cassé en biais (`biais`) ou en pointe (`pointe`)."""
    a, b, n = V(base), V(bout), V(normale).normalized()
    t = (b - a).normalized()
    n = (n - t * n.dot(t)).normalized()
    s = t.cross(n)
    l2 = l if l2 is None else l2
    H = (b - a).length
    s2 = (s + n * vrille).normalized()
    pts = []
    for c, w, q, e in ((a, l, s, ep), (a + t * H * (1 - pointe), l2, s2, ep * 0.9)):
        pts += [c - q * w - n * ep * 0.4, c + q * w - n * ep * 0.4, c + q * w * arete + n * e]
    pts += [b + s2 * l2 * biais]
    coque(m, role, pts, fil=(a, b, max(l, l2), s))


def feuille(m, role, base, direction, normale, L, l, pli=0.25, dessous=None, creux=0.12):
    """Feuille pointue pliée sur sa nervure, à deux faces, bout un peu tombant."""
    b, d, n = V(base), V(direction).normalized(), V(normale)
    n = (n - d * n.dot(d)).normalized()
    s = d.cross(n)
    q = [b, b + d * L * 0.42 + s * l - n * l * pli, b + d * L - n * L * creux, b + d * L * 0.42 - s * l - n * l * pli]
    c = b + d * L * 0.45 + n * l * 0.12
    F = []
    for i in range(4):
        F.append(_quad(m, role, [q[i], q[(i + 1) % 4], c], n))
    r = dessous or role                                      # dessous plié le long de la nervure : six triangles par feuille
    F += [_quad(m, r, [q[0], q[1], q[2]], -n), _quad(m, r, [q[0], q[2], q[3]], -n)]
    with ligne(m, [b, b + d * L * 0.42, b + d * L], [l * 0.6, l, l * 0.4], s):
        m._verser(F)


def epine(m, role, base, direction, L, r, n=3, courbure=0.0, vers=(0, 0, 1)):
    """Épine plantée : base ouverte dans la matière."""
    b, d = V(base), V(direction).normalized()
    if courbure:
        m.loft([(b - d * r, r, r), (b + d * L * 0.5 + V(vers) * L * courbure * 0.25, r * 0.62, r * 0.62), (b + d * L + V(vers) * L * courbure, 0, 0)],
               role, n=n, debut="rien", fin="pointe")
    else:
        m.loft([(b - d * r, r, r), (b + d * L, 0, 0)], role, n=n, debut="rien", fin="pointe")


def tube(m, role, pts, r, n=5, k=2, debut="rien", fin="rond", arts=None, phase=0.0):
    """Tube souple : points lissés, rayon nombre ou liste. arts : une articulation par tronçon de `pts`."""
    R = r if isinstance(r, (list, tuple)) else [r] * len(pts)
    S = courbe([(p, q, q) for p, q in zip(pts, R)], k)
    A = [a for a in arts for _ in range(k)] if arts else None
    m.loft(S, role, n=n, debut=debut, fin=fin, arts=A, phase=phase, joint=0.4)
    return [s[0] for s in S]


def elaguer(m, nb=56, seuil=3, ensemble=()):
    """Retire les triangles qu'on ne peut voir d'aucun côté, cachés par leur PROPRE articulation (rigide : ils le restent toujours).
    ensemble : groupes d'articulations qui ne bougent presque pas l'une par rapport à l'autre (feuilles sur le crâne)."""
    m.fermer()
    dirs = []
    for i in range(nb):
        z = 1 - 2 * (i + 0.5) / nb
        r, a = math.sqrt(1 - z * z), i * 2.39996
        dirs.append(V((r * math.cos(a), r * math.sin(a), z)))
    par = {}
    for (art, role), bm in m.groupes.items():
        cle = next((e for e in ensemble if art in e), art)
        par.setdefault(cle, []).append(bm)
    ote = 0
    for bms in par.values():
        vs, ps = [], []
        for bm in bms:
            bmesh.ops.triangulate(bm, faces=bm.faces)
            for f in bm.faces:
                ps.append((len(vs), len(vs) + 1, len(vs) + 2))
                vs += [v.co.copy() for v in f.verts]
        arbre = BVHTree.FromPolygons(vs, ps)
        for bm in bms:
            morts = []
            for f in bm.faces:
                a, b, c = (v.co for v in f.verts)
                n = f.normal
                if n.length < 0.5:
                    morts.append(f)
                    continue
                vu = 0
                for u, v in ((1 / 3, 1 / 3), (0.06, 0.06), (0.88, 0.06), (0.06, 0.88), (0.47, 0.47), (0.47, 0.06), (0.06, 0.47)):
                    p = a * (1 - u - v) + b * u + c * v + n * 0.002
                    vu += sum(1 for d in dirs if d.dot(n) > 0.03 and arbre.ray_cast(p, d)[0] is None)
                    if vu >= seuil:
                        break
                if vu < seuil:
                    morts.append(f)
            ote += len(morts)
            bmesh.ops.delete(bm, geom=morts, context="FACES")
    return ote


def orteils(rx, y=-0.41, z=-1.0):
    """Cible « @Pied » pour un pied qui bascule autour du bout de ses orteils, sans qu'ils bougent (repère du jeu, rx < 0 : talon levé).
    y, z : bout des orteils par rapport à la cheville. La hauteur est réglée par le kit, qui garde la semelle au ras du sol."""
    a = math.radians(rx)
    return (0, -1.0, z - (z * math.cos(a) + y * math.sin(a)), rx, 0, 0)
