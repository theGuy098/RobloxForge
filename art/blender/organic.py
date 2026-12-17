"""Modélisation organique : un squelette de nœuds (position, rayon, couleur, articulation) est transformé
par le modificateur Skin de Blender puis lissé (surface de subdivision) : les membres, le tronc et la tête
forment UNE surface continue, sans coutures de boules et de tubes.

Usage (dans un générateur de monstre) :
    sk = Skeleton()
    a = sk.node((0, 0, 4), (1.2, 0.8), "corps")           # (x, y, z), rayon ou (rx, ry), clé de couleur
    b = sk.node((0, 0, 6), 1.4, "corps", link=a)           # link : relié à un nœud précédent
    sk.chain([(0, 0, 6), (1, 0, 7)], [0.6, 0.4], "corps", start=b)
    m.skin(sk)                                             # injecte les faces dans le Builder du monstre
Les rayons sont en studs (comme le reste du générateur). Axes : Z haut, avant -Y.
"""
import bmesh
import bpy
from mathutils import Vector


class Skeleton:
    def __init__(self, subdiv=2):
        self.pos, self.radius, self.tag, self.art, self.edges = [], [], [], [], []
        self.subdiv = subdiv

    def node(self, pos, r, tag="corps", art=None, link=None):
        """Ajoute un nœud ; renvoie son indice. `r` : rayon, ou (rx, ry) pour une section ovale."""
        if not isinstance(r, (tuple, list)):
            r = (r, r)
        self.pos.append(Vector(pos))
        self.radius.append((max(r[0], 0.04), max(r[1], 0.04)))
        self.tag.append(tag)
        self.art.append(art)
        index = len(self.pos) - 1
        if link is not None:
            self.edges.append((link, index))
        return index

    def chain(self, points, radii, tag="corps", art=None, start=None):
        """Suite de nœuds reliés ; `start` : nœud existant auquel le 1er se rattache. Renvoie les indices."""
        out, prev = [], start
        for i, p in enumerate(points):
            prev = self.node(p, radii[i], tag, art, prev)
            out.append(prev)
        return out

    def link(self, a, b):
        self.edges.append((a, b))

    def mirror_x(self, builder):
        """Appelle builder(sign) pour -1 et +1 (côtés gauche et droit)."""
        for s in (-1, 1):
            builder(s)

    # ------------------------------------------------------------------ construction

    def build(self):
        """Renvoie (sommets, faces, étiquette de nœud par face) de la surface lissée."""
        mesh = bpy.data.meshes.new("skin_tmp")
        parent = list(range(len(self.pos)))

        def find(i):
            while parent[i] != i:
                parent[i] = parent[parent[i]]
                i = parent[i]
            return i

        for a, b in self.edges:
            parent[find(a)] = find(b)
        bm = bmesh.new()
        layer = bm.verts.layers.skin.verify()
        verts = [bm.verts.new(p) for p in self.pos]
        roots = set()
        for i, (rx, ry) in enumerate(self.radius):
            verts[i][layer].radius = (rx, ry)
            r = find(i)
            if r not in roots:
                roots.add(r)
                verts[i][layer].use_root = True
        for a, b in self.edges:
            bm.edges.new((verts[a], verts[b]))
        bm.to_mesh(mesh)
        bm.free()
        obj = bpy.data.objects.new("skin_tmp", mesh)
        bpy.context.scene.collection.objects.link(obj)
        skin = obj.modifiers.new("skin", "SKIN")
        skin.use_smooth_shade = True
        sub = obj.modifiers.new("sub", "SUBSURF")
        sub.levels = self.subdiv
        sub.render_levels = self.subdiv
        depsgraph = bpy.context.evaluated_depsgraph_get()
        evaluated = bpy.data.meshes.new_from_object(obj.evaluated_get(depsgraph))
        verts = [v.co.copy() for v in evaluated.vertices]
        faces = [tuple(p.vertices) for p in evaluated.polygons]
        tags = []
        for p in evaluated.polygons:
            c = Vector(p.center)
            best, best_score = 0, 1e9
            for i, q in enumerate(self.pos):
                r = max(self.radius[i])
                score = (c - q).length / r
                if score < best_score:
                    best, best_score = i, score
            tags.append(best)
        bpy.data.objects.remove(obj, do_unlink=True)
        bpy.data.meshes.remove(mesh)
        bpy.data.meshes.remove(evaluated)
        return verts, faces, tags


def inject(builder, skeleton):
    """Ajoute la surface du squelette au Builder du monstre (un groupe par couleur, et par articulation en rig)."""
    verts, faces, tags = skeleton.build()
    for face, node in zip(faces, tags):
        key = skeleton.tag[node]
        if skeleton.art[node] is not None:
            builder.art = skeleton.art[node]
        bm = builder.bm(key, builder.color(key))
        bm.faces.new([bm.verts.new(verts[i]) for i in face])
