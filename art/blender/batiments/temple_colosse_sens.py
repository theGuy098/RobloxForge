"""Temple-Colosse : remet à l'endroit les faces de la peau dont l'avant regarde vers l'intérieur.

Une face est à l'endroit si un rayon parti de son avant traverse la peau un nombre pair de fois.
"""
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

DIR = [Vector(v).normalized() for v in ((1, .13, .21), (-1, .17, -.11), (.19, 1, .07), (-.09, -1, .23), (.11, -.07, 1), (.05, .21, -1),
                                        (1, 1, .9), (-1, .8, -1.1), (.9, -1, -.8), (-.8, -1, 1.1), (1, -.9, .7), (-.7, 1, .9))]


def trianguler(m):
    return [(f[0], f[i], f[i + 1]) for f in m.F for i in range(1, len(f) - 1)]


def votes(m, T, ecart=.15):
    """Un nombre par triangle : positif = à l'endroit, négatif = à l'envers, proche de 0 = incertain."""
    b = BVHTree.FromPolygons([Vector(p) for p in m.V], T)
    out = np.zeros(len(T))
    for i, t in enumerate(T):
        A = m.V[list(t)]
        n = np.cross(A[1] - A[0], A[2] - A[0])
        l = np.linalg.norm(n)
        if l < 1e-4:
            continue
        n, c = Vector(n / l), Vector(A.mean(0))
        s = q = 0
        for d in DIR:
            e = d if d.dot(n) > 0 else -d
            if e.dot(n) < .25:
                continue
            o, k = c + n * ecart, 0
            while k < 60:
                h = b.ray_cast(o, e)
                if h[0] is None:
                    break
                k, o = k + 1, h[0] + e * .01
            s, q = s + (1 if k % 2 == 0 else -1), q + 1
        out[i] = s / max(q, 1)
    return out


def redresser(lots):
    """Les éclats creusés plus profond que la paroi font se croiser ses deux côtés : on retourne les faces inversées."""
    n = 0
    for (_, mat), l in lots.items():
        if mat not in ("Peau", "PeauB"):
            continue
        for m in l:
            T = trianguler(m)
            v = votes(m, T)
            if (v < -.3).any():
                m.F = [t[::-1] if x < -.3 else t for t, x in zip(T, v)]
                n += int((v < -.3).sum())
    print("peau remise à l'endroit :", n, "triangles")
    return lots
