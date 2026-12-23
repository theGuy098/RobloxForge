"""Planches de contrôle : lots de 6 avec un repère humain de 5 studs, en couleur (3/4) et en silhouettes noires (profil).
Rendus Eevee/Workbench de 1200 px au plus (jamais de Cycles : le PC n'a qu'environ 1 Go de mémoire libre)."""
import math

import bpy
from mathutils import Vector as V

from noyau import Modele, materiau

LARGEUR_PX = 1200
HAUTEUR_HUMAIN = 5.0   # repère : un joueur fait 5 studs


def humain():
    """Mannequin de 5 studs (gris) : tête, tronc, bras, jambes, par un Modele jetable."""
    m = Modele("humain", "Bipede", HAUTEUR_HUMAIN)
    m.couleur("c", (150, 150, 158))
    with m.art("Racine"):
        m.ell("c", (0, 0, 4.45), (0.42, 0.42, 0.5))
        m.ell("c", (0, 0, 3.35), (0.75, 0.38, 1.0))
        for s in (1, -1):
            m.tube("c", [(s * 0.95, 0, 4.0), (s * 1.0, 0, 2.5)], [0.2, 0.17])
            m.tube("c", [(s * 0.3, 0, 2.5), (s * 0.3, 0, 0.1)], [0.3, 0.25])
    m.normaliser()
    racine, _ = m.construire_objets()
    for o in racine.children:
        o.data.materials.clear()
        o.data.materials.append(materiau("humain", (150, 150, 158)))
    return racine


def _monde(couleur):
    w = bpy.data.worlds.new("w")
    w.use_nodes = True
    w.node_tree.nodes["Background"].inputs["Color"].default_value = (*couleur, 1)
    w.node_tree.nodes["Background"].inputs["Strength"].default_value = 1.0
    w.color = couleur
    bpy.context.scene.world = w


def _sol(demi, couleur):
    m = bpy.data.meshes.new("sol")
    m.from_pydata([(-demi, -demi, 0), (demi, -demi, 0), (demi, demi, 0), (-demi, demi, 0)], [], [(0, 1, 2, 3)])
    o = bpy.data.objects.new("sol", m)
    m.materials.append(materiau("sol_planche", couleur))
    bpy.context.scene.collection.objects.link(o)
    return o


def _camera(centre, echelle, elevation_deg):
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = echelle
    cam.data.clip_end = 2000
    e = math.radians(elevation_deg)
    d = 300
    cam.location = (centre[0], centre[1] - d * math.cos(e), centre[2] + d * math.sin(e))
    cam.rotation_euler = (math.radians(90 - elevation_deg), 0, 0)
    bpy.context.scene.collection.objects.link(cam)
    bpy.context.scene.camera = cam


def planche(entrees, chemin, mode="couleur", rot_deg=None):
    """entrees : liste de (racine, largeur, hauteur, etiquette). Les modèles regardent -Y ; rot_deg tourne chacun autour de Z
    (défaut : 40 degrés en couleur pour un 3/4, 90 degrés en silhouette pour un profil)."""
    scene = bpy.context.scene
    if rot_deg is None:
        rot_deg = 40 if mode == "couleur" else 90
    ecart = 1.2
    x = 0.0
    h = humain()
    h.location = (0, 0, 0)
    x = 1.6
    posees = [h]
    for racine, largeur, hauteur, _ in entrees:
        racine.rotation_euler = (0, 0, math.radians(rot_deg))
        x += largeur / 2
        racine.location = (x, 0, 0)
        x += largeur / 2 + ecart
        posees.append(racine)
    total = x
    haut = max([e[2] for e in entrees] + [HAUTEUR_HUMAIN]) * 1.12
    total_pre = total
    ratio = min(0.6, max(0.2, haut / total))
    echelle = max(total, haut / ratio)
    scene.render.resolution_x = LARGEUR_PX
    scene.render.resolution_y = int(LARGEUR_PX * ratio)
    centre = (total / 2 - 0.5, 0, echelle * ratio / 2 - 0.35)
    sauve = []
    scene.render.engine = "CYCLES"      # Eevee et Workbench plantent sur ce GPU ancien : Cycles CPU, très court
    scene.cycles.device = "CPU"
    scene.cycles.use_denoising = False
    scene.view_settings.view_transform = "Standard"
    if mode == "couleur":
        scene.cycles.samples = 24
        scene.cycles.max_bounces = 3
        _monde((0.62, 0.66, 0.72))
        _sol(400, (112, 108, 96))
        sun = bpy.data.objects.new("soleil", bpy.data.lights.new("soleil", "SUN"))
        sun.data.energy = 3.2
        sun.data.angle = math.radians(25)
        sun.rotation_euler = (math.radians(48), math.radians(8), math.radians(-35))
        scene.collection.objects.link(sun)
        _camera(centre, echelle, 14)
    else:
        scene.cycles.samples = 8
        scene.cycles.max_bounces = 0
        _monde((1, 1, 1))
        noir = materiau("silhouette_noire", (0, 0, 0))
        noir.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 1.0
        for r in posees:
            for o in r.children:
                sauve.append((o, list(o.data.materials)))
                o.data.materials.clear()
                o.data.materials.append(noir)
        _camera(centre, echelle, 0)
    scene.render.film_transparent = False
    scene.render.filepath = chemin
    bpy.ops.render.render(write_still=True)
    for o, mats in sauve:
        o.data.materials.clear()
        for mt in mats:
            o.data.materials.append(mt)
    # ranger pour une autre vue
    for o in list(scene.collection.objects):
        if o.type in ("CAMERA", "LIGHT") or o.name.startswith("sol"):
            bpy.data.objects.remove(o)
    for racine in posees[1:]:
        racine.rotation_euler = (0, 0, 0)
        racine.location = (0, 0, 0)
    for c in list(h.children):
        bpy.data.objects.remove(c, do_unlink=True)
    bpy.data.objects.remove(h, do_unlink=True)


def gros_plan(racine, largeur, hauteur, chemin, autres=(), rot_deg=40, res=(720, 540)):
    """Rendu d'un seul monstre, cadré serré (contrôle du détail : visage, mains, modules)."""
    scene = bpy.context.scene
    for o in autres:
        for c in o.children:
            c.hide_render = True
    racine.rotation_euler = (0, 0, math.radians(rot_deg))
    racine.location = (0, 0, 0)
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.use_denoising = False
    scene.cycles.samples = 32
    scene.cycles.max_bounces = 3
    scene.view_settings.view_transform = "Standard"
    scene.render.resolution_x, scene.render.resolution_y = res
    _monde((0.62, 0.66, 0.72))
    _sol(400, (112, 108, 96))
    sun = bpy.data.objects.new("soleil", bpy.data.lights.new("soleil", "SUN"))
    sun.data.energy = 3.2
    sun.data.angle = math.radians(25)
    sun.rotation_euler = (math.radians(48), math.radians(8), math.radians(-35))
    scene.collection.objects.link(sun)
    ratio = res[1] / res[0]
    echelle = max(largeur * 1.15, hauteur * 1.3 / ratio)
    _camera((0, 0, hauteur * 0.5 + 0.1 * hauteur), echelle, 14)
    scene.render.film_transparent = False
    scene.render.filepath = chemin
    bpy.ops.render.render(write_still=True)
    for o in list(scene.collection.objects):
        if o.type in ("CAMERA", "LIGHT") or o.name.startswith("sol"):
            bpy.data.objects.remove(o)
    racine.rotation_euler = (0, 0, 0)
    for o in autres:
        for c in o.children:
            c.hide_render = False
