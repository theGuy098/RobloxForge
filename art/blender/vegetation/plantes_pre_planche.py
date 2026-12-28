"""Rendus des carreaux de pré : les GLB exportés, relus et rendus avec l'atlas et les couleurs de sommet (Cycles).

    sh tools/blender/file4.sh art/blender/vegetation/plantes_pre_planche.py -- <dossier_sortie> <vue> ...
    vues : familles (les 12, une image chacune) fam:<nom> pre loin
    python3 art/blender/vegetation/plantes_pre_planche.py <dossier> <sortie.png>   (planche finale)
"""
import json
import math
import os
import random
import sys

ICI = os.path.dirname(os.path.abspath(__file__))
ATLAS = os.path.join(ICI, "..", "..", "export", "vegetation", "plantes_pre.png")
DOSSIER = os.path.join(ICI, "..", "..", "export", "carte", "plantes_pre")
MAN = json.load(open(os.path.join(DOSSIER, "manifeste.json")))["modeles"]


def lin(c):
    return tuple(((v / 255) / 12.92 if v / 255 <= 0.04045 else ((v / 255 + 0.055) / 1.055) ** 2.4) for v in c)


def rendre(dossier, vues):
    import bpy
    from mathutils import Vector

    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    image = bpy.data.images.load(ATLAS)

    def mat(nom, lueur=False):
        m = bpy.data.materials.new(nom)
        m.use_nodes = True
        N, L = m.node_tree.nodes, m.node_tree.links
        bsdf, sortie = N["Principled BSDF"], N["Material Output"]
        bsdf.inputs["Roughness"].default_value = 0.92
        bsdf.inputs["Specular IOR Level"].default_value = 0.05
        att = N.new("ShaderNodeAttribute")
        att.attribute_name = "Color"
        gam = N.new("ShaderNodeGamma")
        gam.inputs["Gamma"].default_value = 2.2
        L.new(att.outputs["Color"], gam.inputs["Color"])
        if lueur:
            L.new(gam.outputs["Color"], bsdf.inputs["Base Color"])
            L.new(gam.outputs["Color"], bsdf.inputs["Emission Color"])
            bsdf.inputs["Emission Strength"].default_value = 1.1
            return m
        tex = N.new("ShaderNodeTexImage")
        tex.image = image
        fois = N.new("ShaderNodeMix")
        fois.data_type, fois.blend_type = "RGBA", "MULTIPLY"
        fois.inputs["Factor"].default_value = 1
        L.new(tex.outputs["Color"], fois.inputs[6])
        L.new(gam.outputs["Color"], fois.inputs[7])
        L.new(fois.outputs[2], bsdf.inputs["Base Color"])
        # un peu de lumière à travers les brins, comme un feuillage mince sous Future
        L.new(fois.outputs[2], bsdf.inputs["Emission Color"])
        bsdf.inputs["Emission Strength"].default_value = 0.10
        seuil, mix, tr = N.new("ShaderNodeMath"), N.new("ShaderNodeMixShader"), N.new("ShaderNodeBsdfTransparent")
        seuil.operation = "GREATER_THAN"
        seuil.inputs[1].default_value = 0.5
        L.new(tex.outputs["Alpha"], seuil.inputs[0])
        L.new(seuil.outputs[0], mix.inputs[0])
        L.new(tr.outputs[0], mix.inputs[1])
        L.new(bsdf.outputs[0], mix.inputs[2])
        L.new(mix.outputs[0], sortie.inputs["Surface"])
        return m

    M = dict(feuillage=mat("feuillage"), lueur=mat("lueur", True))
    modeles = {}

    def charger(nom):
        if nom not in modeles:
            avant = set(bpy.data.objects)
            bpy.ops.import_scene.gltf(filepath=os.path.join(DOSSIER, nom + ".glb"))
            neufs = [o for o in bpy.data.objects if o not in avant]
            bpy.context.view_layer.update()
            L = []
            for o in neufs:
                if o.type != "MESH" or "__" not in o.name:
                    continue
                me = o.data.copy()
                me.transform(o.matrix_world)
                me.color_attributes[0].name = "Color"
                me.materials.clear()
                me.materials.append(M[o.name.split("__")[1].split(".")[0]])
                L.append(me)
            for o in neufs:
                bpy.data.objects.remove(o)
            modeles[nom] = L
        return modeles[nom]

    poses = []

    def poser(nom, x, y, quart=0):
        for me in charger(nom):
            o = bpy.data.objects.new(nom, me)
            o.location, o.rotation_euler.z = (x, y, 0), quart * math.pi / 2
            sc.collection.objects.link(o)
            poses.append(o)

    def uni(nom, rgb):
        m = bpy.data.materials.new(nom)
        m.use_nodes = True
        b = m.node_tree.nodes["Principled BSDF"]
        b.inputs["Base Color"].default_value = (*lin(rgb), 1)
        b.inputs["Roughness"].default_value = 1
        return m

    def boite(x, y, z, sx, sy, sz, rgb):
        bpy.ops.mesh.primitive_cube_add(size=1, location=(x, y, z))
        o = bpy.context.object
        o.scale = (sx, sy, sz)
        o.data.materials.append(uni("j", rgb))
        poses.append(o)

    def joueur(x, y):  # personnage de 5,5 studs
        for s in (-0.5, 0.5):
            boite(x + s, y, 1.05, 0.9, 0.95, 2.1, (64, 66, 92))
            boite(x + s * 3, y, 3.1, 0.85, 0.9, 2.0, (232, 190, 150))
        boite(x, y, 3.15, 2, 1, 2.1, (46, 110, 196))
        boite(x, y, 4.85, 1.25, 1.2, 1.3, (236, 198, 160))
        boite(x, y + 0.05, 5.4, 1.35, 1.3, 0.3, (92, 58, 36))

    bpy.ops.mesh.primitive_plane_add(size=3000)
    bpy.context.object.data.materials.append(uni("sol", (86, 112, 46)))
    w = bpy.data.worlds.new("ciel")
    sc.world = w
    w.use_nodes = True
    w.node_tree.nodes["Background"].inputs["Color"].default_value = (*lin((168, 200, 236)), 1)
    w.node_tree.nodes["Background"].inputs["Strength"].default_value = 1.25
    soleil = bpy.data.objects.new("soleil", bpy.data.lights.new("soleil", "SUN"))
    soleil.data.energy, soleil.data.color, soleil.data.angle = 3.8, (1.0, 0.94, 0.82), 0.02
    soleil.rotation_euler = (math.radians(48), 0, math.radians(-34))
    sc.collection.objects.link(soleil)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    sc.collection.objects.link(cam)
    sc.camera = cam
    sc.render.engine = "CYCLES"
    sc.cycles.samples, sc.cycles.use_denoising = 16, True
    sc.cycles.transparent_max_bounces = 64
    sc.view_settings.view_transform = "Standard"

    def vue(nom, oeil, cible, fov, res):
        cam.location = oeil
        cam.rotation_euler = (Vector(cible) - Vector(oeil)).to_track_quat("-Z", "Y").to_euler()
        cam.data.sensor_fit = "VERTICAL"
        cam.data.angle_y = math.radians(fov)
        cam.data.clip_end = 5000
        sc.render.resolution_x, sc.render.resolution_y = res
        sc.render.filepath = os.path.join(dossier, nom + ".png")
        bpy.ops.render.render(write_still=True)
        print("vue", nom, flush=True)

    def vider():
        for o in poses:
            bpy.data.objects.remove(o)
        poses.clear()

    def prairie(distance_lod):
        """12 x 11 carreaux mêlés : un fond d'herbe courte, des taches par famille, des roseaux au bord d'une mare."""
        r = random.Random(12)
        taches = [(-2, 1, 1.3, "marguerites"), (2, 2, 1.4, "coquelicots_bleuets"), (-4, 4, 1.8, "herbe_haute"), (0, 5, 1.6, "graminees_epis"),
                  (4, 5, 1.6, "herbe_seche"), (-2, 7, 1.3, "lavande_sauge"), (3, 0, 1.0, "trefles_pissenlits"), (2, 0, 0.3, "fleurs_aube"),
                  (-5, 8, 2.0, "fougere"), (-3, 9, 1.0, "orties"), (5, 8, 1.6, "roseaux"), (-4, 0, 0.8, "trefles_pissenlits"), (1, 3, 0.6, "fleurs_aube")]
        n = 0
        for j in range(-1, 11):
            for i in range(-6, 7):
                nom = "herbe_courte"
                for tx, ty, rayon, f in taches:
                    if math.hypot(i - tx, j - ty) + r.uniform(-0.45, 0.45) <= rayon:
                        nom = f
                        break
                if nom == "herbe_courte" and r.random() < 0.14:
                    nom = r.choice(("herbe_haute", "marguerites", "trefles_pissenlits", "graminees_epis"))
                x, y = i * 8, j * 8
                d = math.hypot(x, y + 14)
                poser(nom + distance_lod(d), x, y, r.randrange(4))
                n += 1
        print("carreaux", n)

    for v in vues:
        vider()
        genre, _, nom = v.partition(":")
        if genre in ("familles", "fam"):
            for m in (MAN if genre == "familles" else [x for x in MAN if x["nom"] == nom]):
                vider()
                for dx in (-8, 0, 8):
                    for dy in (0, 8):
                        if not (dx == 0 and dy == -8):
                            poser(m["nom"], dx, dy, (dx // 8 + dy // 8) % 4)
                joueur(1.2, -3.0)
                vue("fam_" + m["nom"], (-6.5, -19, 8.0), (0, 0.5, 2.2), 36, (600, 480))
        elif genre == "pre":
            prairie(lambda d: "" if d < 45 else "_LOD1" if d < 90 else "_LOD2")
            joueur(2.5, -2)
            vue("pre", (-1, -19, 6.4), (0.5, 10, 1.6), 46, (1600, 800))
        elif genre == "loin":
            prairie(lambda d: "_LOD1" if d < 100 else "_LOD2")
            joueur(2.5, -2)
            vue("loin", (-6, -105, 34), (0, 30, 0), 30, (1600, 640))


def assembler(dossier, sortie):
    from PIL import Image, ImageDraw

    W, col = 2400, 4
    cw, ch = W // col, int(W // col * 0.8)
    rangs = (len(MAN) + col - 1) // col
    pre, loin = [Image.open(os.path.join(dossier, n + ".png")).convert("RGB") for n in ("pre", "loin")]
    hp, hl = W * pre.height // pre.width, W * loin.height // loin.width
    P = Image.new("RGB", (W, rangs * ch + hp + hl + 16), (24, 24, 28))
    dr = ImageDraw.Draw(P)

    def titre(x, y, t):
        dr.rectangle([x, y, x + 12 + dr.textlength(t, font_size=20), y + 30], fill=(20, 20, 24))
        dr.text((x + 6, y + 4), t, fill=(255, 255, 255), font_size=20)

    for i, m in enumerate(MAN):
        x, y = (i % col) * cw, (i // col) * ch
        P.paste(Image.open(os.path.join(dossier, "fam_" + m["nom"] + ".png")).convert("RGB").resize((cw - 4, ch - 4), Image.LANCZOS), (x, y))
        t = m["triangles"]
        titre(x, y, f"{m['nom']}  {m['hauteur']:.1f} st   {t['proche']['total']} / {t['moyen']['total']} / {t['loin']['total']}")
    y = rangs * ch + 8
    P.paste(pre.resize((W, hp), Image.LANCZOS), (0, y))
    titre(0, y, "Prairie melee (156 carreaux) a hauteur de joueur")
    y += hp + 8
    P.paste(loin.resize((W, hl), Image.LANCZOS), (0, y))
    titre(0, y, "La meme de loin (moyen puis loin)")
    P.save(sortie, optimize=True)


if __name__ == "__main__" and "--" not in sys.argv:
    assembler(sys.argv[1], sys.argv[2])
elif __name__ == "__main__":
    a = sys.argv[sys.argv.index("--") + 1:]
    rendre(a[0], a[1:])
