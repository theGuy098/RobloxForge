"""Outils communs aux générateurs d'assets. 1 unité Blender = 1 stud, Z vers le haut."""
import math
import os
import random

import bmesh
import bpy
from mathutils import Matrix, Vector, noise

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
EXPORT = os.path.join(ROOT, "export")
PREVIEW = os.path.join(ROOT, "preview")
TRI_LIMIT = 10000  # par mesh, budget mobile (limite Roblox : 20 000)


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def srgb_to_linear(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def material(name, rgb):
    mat = bpy.data.materials.get(name)
    if mat is None:
        mat = bpy.data.materials.new(name)
        mat.use_nodes = True
        bsdf = mat.node_tree.nodes["Principled BSDF"]
        bsdf.inputs["Base Color"].default_value = (*[srgb_to_linear(v / 255) for v in rgb], 1)
        bsdf.inputs["Roughness"].default_value = 0.85
    return mat


class Builder:
    """Accumule de la géométrie par matériau : un mesh par matériau et par asset."""

    def __init__(self, name):
        self.name = name
        self.groups = {}

    def bm(self, key, rgb):
        if key not in self.groups:
            self.groups[key] = (bmesh.new(), rgb)
        return self.groups[key][0]

    def face(self, key, rgb, points):
        bm = self.bm(key, rgb)
        bm.faces.new([bm.verts.new(p) for p in points])

    def box(self, key, rgb, center, size, rot_z=0.0, tilt=None):
        bm = self.bm(key, rgb)
        m = Matrix.Translation(center) @ Matrix.Rotation(rot_z, 4, "Z")
        if tilt is not None:
            m = m @ tilt
        m = m @ Matrix.Diagonal((*size, 1))
        bmesh.ops.create_cube(bm, size=1, matrix=m)

    def tube(self, key, rgb, a, b, r1, r2, sides=7):
        """Tronc de cône de a vers b."""
        bm = self.bm(key, rgb)
        a, b = Vector(a), Vector(b)
        axis = (b - a).normalized()
        side = axis.orthogonal().normalized()
        other = axis.cross(side)
        rings = []
        for p, r in ((a, r1), (b, r2)):
            rings.append([bm.verts.new(p + (side * math.cos(t) + other * math.sin(t)) * r)
                          for t in (i / sides * math.tau for i in range(sides))])
        for i in range(sides):
            j = (i + 1) % sides
            bm.faces.new((rings[0][i], rings[0][j], rings[1][j], rings[1][i]))
        bm.faces.new(rings[1])
        bm.faces.new(list(reversed(rings[0])))

    def blob(self, key, rgb, center, radius, squash=1.0, rough=0.28, sub=2, seed=0):
        """Boule de feuillage cabossée."""
        bm = self.bm(key, rgb)
        geom = bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=1)
        c = Vector(center)
        offset = Vector((seed * 1.7, seed * 3.1, seed * 0.9))
        for v in geom["verts"]:
            d = v.co.normalized()
            k = 1 + noise.noise(d * 1.9 + offset) * rough * 2
            v.co = c + Vector((d.x * radius * k, d.y * radius * k, d.z * radius * k * squash))

    def leaves(self, key, rgb, center, radius, count, size, squash=1.0):
        """Petites cartes à la surface d'une boule : casse la silhouette."""
        c = Vector(center)
        for _ in range(count):
            d = Vector((random.gauss(0, 1), random.gauss(0, 1), random.gauss(0, 1))).normalized()
            p = c + Vector((d.x, d.y, d.z * squash)) * radius * random.uniform(0.95, 1.18)
            u = d.orthogonal().normalized()
            v = d.cross(u)
            s = size * random.uniform(0.7, 1.3)
            self.face(key, rgb, [p + u * s, p + v * s * 0.55, p - u * s, p - v * s * 0.55])

    def finish(self, offset=(0, 0, 0)):
        root = bpy.data.objects.new(self.name, None)
        bpy.context.scene.collection.objects.link(root)
        root.location = offset
        report = {}
        for key, (bm, rgb) in self.groups.items():
            bmesh.ops.triangulate(bm, faces=bm.faces)
            tris = len(bm.faces)
            assert tris <= TRI_LIMIT, f"{self.name}/{key}: {tris} triangles"
            mesh = bpy.data.meshes.new(f"{self.name}_{key}")
            bm.to_mesh(mesh)
            bm.free()
            if getattr(self, "smooth", False):
                for poly in mesh.polygons:
                    poly.use_smooth = True
            mesh.materials.append(material(f"{self.name}_{key}", rgb))
            obj = bpy.data.objects.new(f"{self.name}_{key}", mesh)
            bpy.context.scene.collection.objects.link(obj)
            obj.parent = root
            report[key] = {"tris": tris, "rgb": list(rgb)}
        return root, report


def export_glb(root, path):
    bpy.ops.object.select_all(action="DESELECT")
    saved = root.location.copy()
    root.location = (0, 0, 0)
    root.select_set(True)
    for child in root.children:
        child.select_set(True)
    bpy.context.view_layer.update()
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True)
    root.location = saved


def render(path, target, distance, height, res=(1600, 900)):
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 24
    scene.render.resolution_x, scene.render.resolution_y = res
    world = bpy.data.worlds.new("ciel")
    world.use_nodes = True
    bg = world.node_tree.nodes["Background"]
    bg.inputs["Color"].default_value = (0.45, 0.6, 0.85, 1)
    bg.inputs["Strength"].default_value = 0.8
    scene.world = world
    sun = bpy.data.objects.new("soleil", bpy.data.lights.new("soleil", "SUN"))
    sun.data.energy = 3.5
    sun.rotation_euler = (math.radians(50), 0, math.radians(35))
    scene.collection.objects.link(sun)
    ground = bpy.data.meshes.new("sol")
    s = 2000
    ground.from_pydata([(-s, -s, 0), (s, -s, 0), (s, s, 0), (-s, s, 0)], [], [(0, 1, 2, 3)])
    ground.materials.append(material("sol", (96, 112, 70)))
    scene.collection.objects.link(bpy.data.objects.new("sol", ground))
    cam = bpy.data.objects.new("camera", bpy.data.cameras.new("camera"))
    cam.data.lens = 50
    cam.data.clip_end = 5000
    cam.location = (target[0], target[1] - distance, height)
    cam.rotation_euler = (Vector(target) - cam.location).to_track_quat("-Z", "Y").to_euler()
    scene.collection.objects.link(cam)
    scene.camera = cam
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
