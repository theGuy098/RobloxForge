"""Voie rapide du bestiaire : tout ce qu'il faut pour sculpter, en une ligne : `from outils_express import *` (docs/chantiers/BRIEF_EXPRESS.md)."""
import math
import os
import sys

from mathutils import Vector as V

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "monstres_v2"))
from anatomie_b import (bras, collerette, gueule, jambe, jambe_arriere, jambe_avant, main_ouverte, meche, pivots_quadrupede, plume, poing)  # noqa: E402,F401
from sculpture_b import courbe, hasard  # noqa: E402,F401


def L(m, pts, peintre, **k):
    """Volume continu : pts = [(centre, demi-largeur, demi-hauteur)]. Raccourci de m.loft, 8 côtés."""
    k.setdefault("n", 8)
    m.loft(pts, peintre, **k)


def tube(m, role, pts, r, n=6, **k):
    """Branche, corde, manche : r = rayon ou liste de rayons."""
    r = r if isinstance(r, (list, tuple)) else [r] * len(pts)
    m.loft([(V(p), a, a) for p, a in zip(pts, r)], role, n=n, **k)


def face(m, role, pts, vers):
    """Une face posée à la main, tournée vers `vers`."""
    pts = [V(p) for p in pts]
    n = sum(((pts[i] - pts[0]).cross(pts[i + 1] - pts[0]) for i in range(1, len(pts) - 1)), V())
    if n.dot(V(vers)) < 0:
        pts.reverse()
    m._verser([(m._art, role, pts)])


def revolution(m, roles, anneaux, n=12, axe=(0, 0, 1), centre=(0, 0, 0)):
    """Forme tournée autour de `axe` (chapeau, bouclier, coquille, roue, fiole) : anneaux [(rayon, hauteur le long de l'axe)] du bas vers le haut,
    un rôle par bande (ou un seul). Fermée si le premier et le dernier rayon valent 0. Anneaux qui repassent dessous : objet creux et épais."""
    axe, c = V(axe).normalized(), V(centre)
    a = axe.orthogonal().normalized()
    b = axe.cross(a)
    A = [[c + axe * h + (a * math.cos(t / n * math.tau) + b * math.sin(t / n * math.tau)) * r for t in range(n)] for r, h in anneaux]
    for i in range(len(A) - 1):
        (r0, h0), (r1, h1) = anneaux[i], anneaux[i + 1]
        role = roles if isinstance(roles, str) else roles[min(i, len(roles) - 1)]
        for k in range(n):
            j = (k + 1) % n
            rad = (a * math.cos((k + .5) / n * math.tau) + b * math.sin((k + .5) / n * math.tau))
            vers = rad * (h1 - h0) - axe * (r1 - r0)
            if r0 > 1e-4:
                face(m, role, [A[i][k], A[i][j], A[i + 1][j]], vers)
            if r1 > 1e-4:
                face(m, role, [A[i][k], A[i + 1][j], A[i + 1][k]], vers)


def boite(m, role, c, t, haut=(0, 0, 1), avant=(0, -1, 0), biseau=0.12):
    """Bloc taillé aux arêtes biseautées (pierre, coffre, livre, planche) : centre, tailles (largeur, profondeur, hauteur)."""
    c, h, y = V(c), V(haut).normalized(), V(avant).normalized()
    x = h.cross(y).normalized()
    w, p, z = (q / 2 for q in t)
    e = biseau * min(w, p, z) * 2
    S8 = lambda dz, k: [c + h * dz + x * sx * (w - k - (e if q else 0)) + y * sy * (p - k - (0 if q else e))
                        for sx, sy, q in ((1, 1, 1), (1, 1, 0), (1, -1, 0), (1, -1, 1), (-1, -1, 1), (-1, -1, 0), (-1, 1, 0), (-1, 1, 1))]
    A = [S8(-z, e), S8(-z + e, 0), S8(z - e, 0), S8(z, e)]
    for i in range(3):
        for k in range(8):
            j = (k + 1) % 8
            q = [A[i][k], A[i][j], A[i + 1][j], A[i + 1][k]]
            face(m, role, q, sum(q, V()) / 4 - c)
    face(m, role, A[0], -h)
    face(m, role, A[3], h)


def sur_peau(m, origine, direction, enfonce=0.0):
    """Point et normale de la peau déjà sculptée (None si le rayon passe à côté) : pour poser œil, écaille, dent, plaque."""
    t = m.surface(V(origine), V(direction).normalized(), strict=False)
    return (t[0] - t[1] * enfonce, t[1]) if t else None
