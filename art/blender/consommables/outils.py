"""Outils communs aux formes de consommables. S'appuie sur art/blender/materiaux (importé, jamais modifié).

Repère : x = droite de l'icône, z = haut, -y = vers la caméra ; produire.py tourne l'objet face à la caméra.
Parties : A = matière principale, B = secondaire, C = accent. Trois au plus, toutes opaques, tous volumes fermés.
"""
import math
import os
import sys

from mathutils import Matrix, Vector

sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "materiaux"))
import base  # noqa: E402
from base import Objet  # noqa: E402,F401
from formes_organique import oriente, tore  # noqa: E402

TAU = math.tau
V = Vector
FORMES = {}

BOIS, BOIS_SOMBRE, LIEGE, CIRE = (158, 112, 70), (104, 72, 48), (196, 156, 104), (158, 52, 44)
FER, ETAIN, ARGENT, LAITON, OR, CUIVRE = (82, 82, 90), (148, 152, 158), (206, 210, 218), (190, 150, 82), (232, 184, 72), (190, 112, 76)
CROUTE, CROUTE_D, CREME, PATE = (204, 146, 76), (158, 98, 52), (242, 222, 170), (222, 174, 100)
TERRE, CERAMIQUE, EMAIL_BLEU, VERT = (170, 98, 66), (236, 226, 204), (80, 112, 156), (104, 138, 66)


def forme(nom):
    def deco(f):
        assert nom not in FORMES, nom
        FORMES[nom] = f
        return f
    return deco


def teinte(c, k):
    if k <= 1:
        return tuple(int(v * k) for v in c)
    return tuple(int(v + (255 - v) * min(1, k - 1)) for v in c)


class K:
    """Contexte d'un objet : parties A, B, C avec leur couleur et leur fini."""

    def __init__(self, o, p, spec):
        self.o, self.p, self.s = o, p, spec
        self.couleurs = {}

    def part(self, nom, rgb=None, fini="satin", lisse=True):
        if rgb is None:
            return self.o.parties[nom][0]
        return self.o.bm(nom, base.adoucir(rgb), fini, lisse)


# ---------------------------------------------------------------- volumes simples (tous fermés)
FINESSE = [1.0]  # abaissée par produire.py quand un objet dépasse son budget de triangles


def _n(n, mini):
    return max(mini, round(n * FINESSE[0])) if n > mini else n


def tour(bm, profil, cotes=12, centre=(0, 0, 0), echelle=(1, 1, 1)):
    cotes = _n(cotes, 5 if FINESSE[0] > 0.5 else 4)
    vs = Objet.tour(bm, profil, cotes, (0, 0, 0))
    for v in vs:
        v.co = V((v.co.x * echelle[0], v.co.y * echelle[1], v.co.z * echelle[2])) + V(centre)
    return vs


def boule(bm, c, r, sub=1, bosse=0.0, graine=0.0):
    if sub > 1 and FINESSE[0] < 0.9:
        sub = 1
    return Objet.boule(bm, c, r, bosse, sub, graine)


def bille(bm, c, r, cotes=6):
    """Petite boule économe (6 côtés : 36 triangles)."""
    rx = r if isinstance(r, (tuple, list)) else (r, r, r)
    return tour(bm, [(0, -1), (0.8, -0.6), (0.8, 0.6), (0, 1)], cotes, c, rx)


def tube(bm, pts, r, cotes=6, aplat=1.0):
    return Objet.tube(bm, pts, r, _n(cotes, 3), aplat)


def boite(bm, c, t, rot=(0, 0, 0), biseau=0.0):
    return Objet.boite(bm, c, t, biseau, rot)


def anneau(bm, c, R, r, normale=(0, 0, 1), n=14, cotes=5, ry=1.0):
    return tore(bm, c, R, r, normale, _n(n, 7), _n(cotes, 3), ry)


def feuille(bm, pied, direction, long, large, ep=None, face=(0, -1, 0)):
    """Feuille ou pétale : losange épais, 8 triangles, fermé."""
    p, d = V(pied), V(direction).normalized()
    f = V(face) - d * V(face).dot(d)
    f = f.normalized() if f.length > 1e-4 else d.orthogonal().normalized()
    cote = d.cross(f).normalized()
    e = ep if ep is not None else large * 0.28
    m = p + d * long * 0.45
    a, b = bm.verts.new(p), bm.verts.new(p + d * long)
    ring = [bm.verts.new(m + cote * large / 2), bm.verts.new(m + f * e), bm.verts.new(m - cote * large / 2), bm.verts.new(m - f * e)]
    for i in range(4):
        bm.faces.new((a, ring[i], ring[(i + 1) % 4]))
        bm.faces.new((b, ring[(i + 1) % 4], ring[i]))
    return [a, b] + ring


def gemme(bm, c, r, h=None, cotes=6):
    c = V(c)
    return tour(bm, [(0, -r), (r, 0), (r * 0.6, (h or r) * 0.6), (0, h or r)], cotes, c)


def etoile(bm, c, R, r, ep, n=5, axe=(0, -1, 0)):
    pts = [((R if i % 2 == 0 else r) * math.cos(i / (2 * n) * TAU + math.pi / 2),
            (R if i % 2 == 0 else r) * math.sin(i / (2 * n) * TAU + math.pi / 2)) for i in range(2 * n)]
    vs = Objet.plaque(bm, pts, ep)
    return oriente(vs, c, axe)


def perles(bm, n, R, z, r, depart=0.0, ry=1.0):
    for i in range(n):
        a = depart + i / n * TAU
        bille(bm, (R * math.cos(a), R * ry * math.sin(a), z), r, 5)


def bouger(verts, pos=(0, 0, 0), rot=(0, 0, 0), ech=1.0, pivot=(0, 0, 0)):
    Objet.transformer(verts, pos, rot, ech, pivot)
    return verts


def groupe(k):
    """Instantané des sommets, pour déplacer ensuite tout ce qui a été ajouté."""
    return {n: len(bm.verts) for n, (bm, *_) in k.o.parties.items()}


def depuis(k, avant):
    r = []
    for n, (bm, *_) in k.o.parties.items():
        bm.verts.ensure_lookup_table()
        r += list(bm.verts)[avant.get(n, 0):]
    return r
