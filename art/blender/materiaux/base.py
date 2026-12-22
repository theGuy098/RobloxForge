"""Socle des modèles 3D de matériaux : outils de forme, export GLB par paquets, icônes et planches.

Un modèle tient dans un cube d'environ 2 studs, centré en x/y, posé sur z = 0, vu de trois quarts par la caméra
(placée vers -Y, +X, en hauteur). Une forme est une fonction f(o, p) enregistrée par @forme("nom").
Voir docs/materiaux/BRIEF.md.
"""
import colorsys
import math
import os
import random
import sys

import bpy  # avant bmesh : le module bpy l'exige
import bmesh
from mathutils import Matrix, Vector, noise

ICI = os.path.dirname(os.path.abspath(__file__))
RACINE = os.path.dirname(os.path.dirname(os.path.dirname(ICI)))
sys.path.insert(0, os.path.dirname(ICI))
import common  # noqa: E402

TRI_MAX = 1800  # triangles par matériau, toutes parties confondues
FORMES = {}
# Rendu d'une partie : (rugosité, métal, transparence, émission)
FINIS = {"mat": (0.85, 0, 0, 0), "satin": (0.5, 0, 0, 0), "brillant": (0.18, 0, 0, 0), "metal": (0.3, 1, 0, 0),
         "gelee": (0.1, 0, 0.35, 0.15), "verre": (0.05, 0, 0.55, 0), "lueur": (0.4, 0, 0, 2.2)}


def forme(nom):
    def deco(f):
        assert nom not in FORMES, f"forme en double : {nom}"
        FORMES[nom] = f
        return f
    return deco


def adoucir(c):
    """Bible du monde : pas de couleurs saturées. Verts, bleus et roses sont tassés plus fort que les tons chauds."""
    h, s, v = colorsys.rgb_to_hsv(*(x / 255 for x in c))
    froid = 0.17 < h < 0.96
    seuil, pente, ombre = (0.28, 0.42, 0.5) if froid else (0.5, 0.5, 0.2)
    if s > seuil:
        v *= 1 - ombre * (s - seuil) * v
        s = seuil + (s - seuil) * pente
    return tuple(round(x * 255) for x in colorsys.hsv_to_rgb(h, s, v))


class Params:
    """Paramètres d'un matériau. c = couleurs (3 au moins), rng = hasard propre à l'identifiant."""

    def __init__(self, id_, couleurs, variante=1, long=1.0, epais=1.0, detail=0.5, lueur=False, fini=None):
        self.id, self.rng = id_, random.Random(id_)
        self.c = [adoucir(c) for c in couleurs]
        while len(self.c) < 3:
            self.c.append(tuple(int(v * 0.6) for v in self.c[-1]))
        self.variante, self.long, self.epais, self.detail = int(variante), float(long), float(epais), float(detail)
        self.lueur, self.fini = bool(lueur), fini

    def u(self, a, b):
        return self.rng.uniform(a, b)


class Objet:
    """Accumule la géométrie par partie. Une partie = un MeshPart = une couleur et un fini (4 parties au plus)."""

    def __init__(self, id_):
        self.id, self.parties = id_, {}

    def bm(self, partie, rgb, fini="mat", lisse=True):
        if partie not in self.parties:
            self.parties[partie] = (bmesh.new(), tuple(int(max(0, min(255, v))) for v in rgb), fini, lisse)
        return self.parties[partie][0]

    # Chaque outil prend d'abord `bm` (rendu par o.bm(...)) et rend la liste des sommets créés.
    @staticmethod
    def tube(bm, points, rayon, cotes=8, aplat=1.0, bouts=True):
        """Tube le long d'une courbe. rayon(t) pour t de 0 à 1 (ou nombre) ; rayon nul = pointe."""
        pts = [Vector(p) for p in points]
        n, verts, anneaux = len(pts), [], []
        ref = None
        for i, p in enumerate(pts):
            t = i / (n - 1)
            axe = (pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]).normalized()
            if ref is None:
                ref = axe.orthogonal().normalized()
            ref = (ref - axe * ref.dot(axe)).normalized()
            autre = axe.cross(ref)
            r = rayon(t) if callable(rayon) else rayon
            if r < 1e-4:
                v = bm.verts.new(p)
                anneaux.append([v])
            else:
                anneaux.append([bm.verts.new(p + (ref * math.cos(a) + autre * math.sin(a) * aplat) * r)
                                for a in (k / cotes * math.tau for k in range(cotes))])
            verts += anneaux[-1]
        for a, b in zip(anneaux, anneaux[1:]):
            for k in range(cotes):
                q = [a[k % len(a)], a[(k + 1) % len(a)], b[(k + 1) % len(b)], b[k % len(b)]]
                q = list(dict.fromkeys(q))
                if len(q) > 2:
                    bm.faces.new(q)
        if bouts:
            for an, inv in ((anneaux[0], True), (anneaux[-1], False)):
                if len(an) > 2:
                    bm.faces.new(list(reversed(an)) if inv else an)
        return verts

    @staticmethod
    def tour(bm, profil, cotes=16, centre=(0, 0, 0)):
        """Solide de révolution autour de Z. profil = [(rayon, z), ...] de bas en haut ; rayon 0 = pôle."""
        c = Vector(centre)
        an, verts = [], []
        for r, z in profil:
            an.append([bm.verts.new(c + Vector((0, 0, z)))] if r < 1e-4 else
                      [bm.verts.new(c + Vector((r * math.cos(a), r * math.sin(a), z)))
                       for a in (k / cotes * math.tau for k in range(cotes))])
            verts += an[-1]
        for a, b in zip(an, an[1:]):
            for k in range(cotes):
                q = list(dict.fromkeys([a[k % len(a)], a[(k + 1) % len(a)], b[(k + 1) % len(b)], b[k % len(b)]]))
                if len(q) > 2:
                    bm.faces.new(q)
        for a, inv in ((an[0], True), (an[-1], False)):
            if len(a) > 2:
                bm.faces.new(list(reversed(a)) if inv else a)
        return verts

    @staticmethod
    def boule(bm, centre, rayon, bosse=0.0, sub=2, graine=0.0, frequence=1.6):
        """Icosphère (sub 1 : 80 triangles, 2 : 320), rayon nombre ou (x, y, z), cabossée par du bruit."""
        r = rayon if isinstance(rayon, (tuple, list)) else (rayon,) * 3
        vs = bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=1)["verts"]
        d0 = Vector((graine * 1.7, graine * 3.1, graine * 0.9))
        for v in vs:
            d = v.co.normalized()
            k = 1 + noise.noise(d * frequence + d0) * bosse * 2
            v.co = Vector(centre) + Vector((d.x * r[0], d.y * r[1], d.z * r[2])) * k
        return vs

    @staticmethod
    def plaque(bm, contour, epaisseur, bombe=None):
        """Contour 2D [(x, y)] (sens trigonométrique, convexe ou non) extrudé en Z. bombe(x, y) = hauteur ajoutée."""
        h = bombe or (lambda x, y: 0)
        haut = [bm.verts.new((x, y, h(x, y) + epaisseur)) for x, y in contour]
        bas = [bm.verts.new((x, y, h(x, y))) for x, y in contour]
        bm.faces.new(haut)
        bm.faces.new(list(reversed(bas)))
        n = len(contour)
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new((bas[i], bas[j], haut[j], haut[i]))
        return haut + bas

    @staticmethod
    def nappe(bm, f, nu, nv, epaisseur=0.05):
        """Surface f(u, v) -> (x, y, z), u et v de 0 à 1, avec épaisseur : peaux, tissus, ailes, feuilles, pétales."""
        def grille(dz):
            return [[bm.verts.new(Vector(f(i / nu, j / nv)) + Vector((0, 0, dz))) for j in range(nv + 1)]
                    for i in range(nu + 1)]
        a, b = grille(epaisseur), grille(0)
        for i in range(nu):
            for j in range(nv):
                bm.faces.new((a[i][j], a[i + 1][j], a[i + 1][j + 1], a[i][j + 1]))
                bm.faces.new((b[i][j + 1], b[i + 1][j + 1], b[i + 1][j], b[i][j]))
        bord = [(i, 0) for i in range(nu)] + [(nu, j) for j in range(nv)] + [(i, nv) for i in range(nu, 0, -1)] + \
               [(0, j) for j in range(nv, 0, -1)]
        for (i, j), (k, m) in zip(bord, bord[1:] + bord[:1]):
            bm.faces.new((b[i][j], b[k][m], a[k][m], a[i][j]))
        return [v for g in (a, b) for ligne in g for v in ligne]

    @staticmethod
    def boite(bm, centre, taille, biseau=0.0, rot=(0, 0, 0)):
        m = Matrix.Translation(centre)
        for axe, a in zip("XYZ", rot):
            m = m @ Matrix.Rotation(a, 4, axe)
        vs = bmesh.ops.create_cube(bm, size=1, matrix=m @ Matrix.Diagonal((*taille, 1)))["verts"]
        if biseau:
            aretes = list({e for v in vs for e in v.link_edges})
            vs = bmesh.ops.bevel(bm, geom=aretes, offset=biseau, segments=1, affect="EDGES")["verts"]
        return vs

    @staticmethod
    def cristal(bm, base, direction, rayon, longueur, cotes=6, pointe=0.3):
        d = Vector(direction).normalized()
        b = Vector(base)
        return Objet.tube(bm, [b, b + d * longueur * (1 - pointe), b + d * longueur],
                          lambda t: rayon if t < 0.3 else (rayon * 1.12 if t < 0.8 else 0), cotes)

    @staticmethod
    def transformer(verts, position=(0, 0, 0), rot=(0, 0, 0), echelle=1.0, pivot=(0, 0, 0)):
        e = echelle if isinstance(echelle, (tuple, list)) else (echelle,) * 3
        m = Matrix.Translation(position)
        for axe, a in zip("ZYX", (rot[2], rot[1], rot[0])):
            m = m @ Matrix.Rotation(a, 4, axe)
        m = m @ Matrix.Diagonal((*e, 1)) @ Matrix.Translation(-Vector(pivot))
        for v in verts:
            v.co = m @ v.co

    @staticmethod
    def bruit(verts, force, frequence=2.0, graine=0.0):
        d = Vector((graine * 1.3, graine * 2.1, graine * 0.7))
        for v in verts:
            v.co += noise.noise_vector(v.co * frequence + d) * force


def fabriquer(m):
    """Construit un matériau (dict : id, forme, couleurs, params facultatifs). Rend [(objet, infos)]."""
    p = Params(m["id"], m["couleurs"], **m.get("params", {}))
    o = Objet(m["id"])
    assert m["forme"] in FORMES, f"{m['id']} : forme inconnue {m['forme']}"
    FORMES[m["forme"]](o, p)
    assert 1 <= len(o.parties) <= 4, f"{m['id']} : {len(o.parties)} parties"
    tous = [v.co for bm, *_ in o.parties.values() for v in bm.verts]
    lo = Vector([min(c[i] for c in tous) for i in range(3)])
    hi = Vector([max(c[i] for c in tous) for i in range(3)])
    k = 2.0 / max(hi - lo)  # taille normalisée : la plus grande dimension vaut 2 studs
    dec = Vector(((lo.x + hi.x) / 2, (lo.y + hi.y) / 2, lo.z))
    r, total = [], 0
    for partie, (bm, rgb, fini, lisse) in o.parties.items():
        for v in bm.verts:
            v.co = (v.co - dec) * k
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bmesh.ops.triangulate(bm, faces=bm.faces)
        total += len(bm.faces)
        me = bpy.data.meshes.new(f"{m['id']}__{partie}")
        bm.to_mesh(me)
        bm.free()
        me.polygons.foreach_set("use_smooth", [lisse] * len(me.polygons))
        if lisse:
            me.set_sharp_from_angle(angle=math.radians(40))
        me.materials.append(_mat(rgb, fini))
        ob = bpy.data.objects.new(me.name, me)
        bpy.context.scene.collection.objects.link(ob)
        r.append((ob, dict(partie=partie, rgb=list(rgb), fini=fini)))
    assert total <= TRI_MAX, f"{m['id']} ({m['forme']}) : {total} triangles > {TRI_MAX}"
    return r


def _mat(rgb, fini):
    nom = f"{fini}_{rgb[0]}_{rgb[1]}_{rgb[2]}"
    neuf = nom not in bpy.data.materials
    mat = common.material(nom, rgb)
    if neuf:
        rug, met, tr, em = FINIS[fini]
        b = mat.node_tree.nodes["Principled BSDF"]
        b.inputs["Roughness"].default_value, b.inputs["Metallic"].default_value = rug, met
        b.inputs["Alpha"].default_value = 1 - tr
        if em:
            b.inputs["Emission Color"].default_value = tuple(b.inputs["Base Color"].default_value)
            b.inputs["Emission Strength"].default_value = em
    return mat


def studio(taille=256, samples=16):
    """Scène d'icône : fond transparent, trois lampes, caméra de trois quarts."""
    sc = bpy.context.scene
    sc.render.engine, sc.cycles.device, sc.cycles.samples = "CYCLES", "CPU", samples
    sc.render.threads_mode, sc.render.threads = "FIXED", 1
    sc.cycles.use_denoising, sc.cycles.max_bounces = True, 3
    sc.render.film_transparent = True
    sc.render.resolution_x = sc.render.resolution_y = taille
    sc.render.image_settings.file_format, sc.render.image_settings.color_mode = "PNG", "RGBA"
    sc.render.use_persistent_data = True
    sc.view_settings.view_transform = "Standard"
    w = bpy.data.worlds.new("ciel")
    w.use_nodes = True
    w.node_tree.nodes["Background"].inputs["Color"].default_value = (0.75, 0.82, 1, 1)
    w.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.55
    sc.world = w
    for nom, pos, e, t, c in (("cle", (3, -4, 5), 330, 2.5, (1, 0.94, 0.85)), ("contre", (-4, 3, 4), 260, 2, (0.75, 0.86, 1)),
                              ("face", (-3, -5, 1.5), 70, 3, (1, 1, 1))):
        d = bpy.data.lights.new(nom, "AREA")
        d.energy, d.size, d.color = e, t, c
        ob = bpy.data.objects.new(nom, d)
        ob.location = pos
        ob.rotation_euler = (Vector((0, 0, 0.7)) - Vector(pos)).to_track_quat("-Z", "Y").to_euler()
        sc.collection.objects.link(ob)
    cam = bpy.data.objects.new("camera", bpy.data.cameras.new("camera"))
    cam.data.type = "ORTHO"
    cam.location = (3.2, -5.2, 3.6)
    cam.rotation_euler = (Vector((0, 0, 0)) - Vector(cam.location)).to_track_quat("-Z", "Y").to_euler()
    sc.collection.objects.link(cam)
    sc.camera = cam
    return cam


def icone(objs, cam, chemin):
    """Cadre l'objet au plus juste et rend l'icône."""
    inv = cam.rotation_euler.to_matrix().transposed()
    pts = [inv @ v.co for ob, _ in objs for v in ob.data.vertices]
    lo = [min(p[i] for p in pts) for i in range(2)]
    hi = [max(p[i] for p in pts) for i in range(2)]
    centre = cam.rotation_euler.to_matrix() @ Vector(((lo[0] + hi[0]) / 2, (lo[1] + hi[1]) / 2, 0))
    recul = cam.rotation_euler.to_matrix() @ Vector((0, 0, 8))
    cam.location = centre + recul
    cam.data.ortho_scale = max(hi[0] - lo[0], hi[1] - lo[1]) * 1.12
    bpy.context.scene.render.filepath = chemin
    bpy.ops.render.render(write_still=True)


def lire_png(chemin):
    import numpy as np
    im = bpy.data.images.load(chemin)
    im.colorspace_settings.name = "Non-Color"
    a = np.empty(im.size[0] * im.size[1] * 4, dtype=np.float32)
    im.pixels.foreach_get(a)
    a = a.reshape(im.size[1], im.size[0], 4)[::-1].copy()
    bpy.data.images.remove(im)
    return a


def ecrire_png(a, chemin):
    im = bpy.data.images.new("planche", a.shape[1], a.shape[0], alpha=True)
    im.colorspace_settings.name = "Non-Color"
    im.pixels.foreach_set(a[::-1].ravel())
    im.filepath_raw, im.file_format = chemin, "PNG"
    im.save()
    bpy.data.images.remove(im)


def planche(chemins, sortie, colonnes, cote, fond=None):
    """Assemble des icônes en une planche ; fond = (r, v, b) 0-1 pour un aperçu, None = transparent."""
    import numpy as np
    lignes = math.ceil(len(chemins) / colonnes)
    p = np.zeros((lignes * cote, colonnes * cote, 4), dtype=np.float32)
    for i, c in enumerate(chemins):
        a = lire_png(c)
        y, x = i // colonnes * cote, i % colonnes * cote
        p[y:y + cote, x:x + cote] = a[:cote, :cote]
    if fond:
        al = p[..., 3:4]
        p[..., :3] = p[..., :3] * al + np.array(fond, dtype=np.float32) * (1 - al)
        p[..., 3] = 1
    ecrire_png(p, sortie)
