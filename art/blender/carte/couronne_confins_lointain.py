"""Version lointaine (_LOD2, environ 5 %) : les plus gros volumes, chacun remplace par son enveloppe convexe.

Chaque volume est ferme et tourne vers l'exterieur par construction : aucun trou possible a l'envers
(une decimation a ce taux en ouvrirait partout). Les lumieres passent en premier (fenetres la nuit)."""
import itertools

import bpy  # noqa: F401
import bmesh
from mathutils import Vector

from couronne_confins_lib import islands
from trees import Part

DIRS26 = [Vector(d).normalized() for d in itertools.product((-1, 0, 1), repeat=3) if any(d)]
DIRS14 = [Vector(d).normalized() for d in itertools.product((-1, 0, 1), repeat=3) if sum(map(abs, d)) in (1, 3)]


def _hull(isl):
    pts = list({v for f in isl for v in f.verts})
    pts = [v.co.copy() for v in pts]
    if len(pts) > 8:
        dirs = DIRS26 if len(pts) <= 16 else DIRS14
        pts = list({max(range(len(pts)), key=lambda i: pts[i].dot(d)) for d in dirs} and
                   {tuple(max(pts, key=lambda p: p.dot(d))) for d in dirs})
        pts = [Vector(p) for p in pts]
    # volume plat (nappe d'eau, fanion) : on lui donne une epaisseur
    o = pts[0]
    n = max(((a - o).cross(b - o) for a in pts for b in pts), key=lambda v: v.length)
    if n.length < 1e-6:
        return None
    n.normalize()
    if max(abs((p - o).dot(n)) for p in pts) < 0.1:
        pts = pts + [p + n * 0.15 for p in pts]
    bm = bmesh.new()
    verts = [bm.verts.new(p) for p in pts]
    bmesh.ops.remove_doubles(bm, verts=verts, dist=0.01)
    bmesh.ops.convex_hull(bm, input=bm.verts[:])
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
    bmesh.ops.triangulate(bm, faces=bm.faces[:])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    tris = [[v.co.copy() for v in f.verts] for f in bm.faces]
    closed = all(len(e.link_faces) == 2 for e in bm.edges)
    bm.free()
    return tris if closed else None


def lointain(parts, budget):
    """parts : pieces de la version LOD ; budget : triangles vises. Renvoie de nouvelles pieces."""
    found = []
    for k, p in parts.items():
        for isl in islands(p.bm):
            area = sum(f.calc_area() for f in isl)
            found.append((k == "Glow" and area > 1.0, area, k, isl))
    found.sort(key=lambda t: (not t[0], -t[1]))
    out, used, glow = {}, 0, 0
    for is_glow, _, k, isl in found:
        tris = _hull(isl)
        if tris is None or used + len(tris) > budget:
            continue
        if is_glow:
            if glow + len(tris) > budget * 0.25:
                continue
            glow += len(tris)
        if k not in out:
            out[k] = Part(k, parts[k].rgb)
        for t in tris:
            out[k].poly(t)
        used += len(tris)
    return out
