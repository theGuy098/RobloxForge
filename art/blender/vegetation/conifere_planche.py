"""Rendus des conifères : les GLB exportés, relus et rendus avec leurs textures et les couleurs du manifeste (Cycles).

    sh tools/blender/file4.sh art/blender/vegetation/conifere_planche.py -- <dossier_sortie> <vue> ...
    vues : pres:<nom> s60:<nom> s200:<nom> niveaux:<nom> bosquet deux_cents
    python3 art/blender/vegetation/conifere_planche.py <dossier> [...] <sortie.png>   (planche finale)
"""
import json
import math
import os
import random
import sys

ICI = os.path.dirname(os.path.abspath(__file__))
VEG = os.path.join(ICI, "..", "..", "export", "vegetation")
def rendre(dossier, vues):
    import bpy
    from mathutils import Vector

    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene

    def lin(c):
        return tuple(((v / 255) / 12.92 if v / 255 <= 0.04045 else ((v / 255 + 0.055) / 1.055) ** 2.4) for v in c)

    images = {}

    def image(nom, data=False):
        if nom not in images:
            images[nom] = bpy.data.images.load(os.path.join(VEG, nom))
            if data:
                images[nom].colorspace_settings.name = "Non-Color"
        return images[nom]

    mats = {}

    def mat(essence, role, atlas, couleur):
        cle = (essence, role, atlas)
        if cle in mats:
            return mats[cle]
        m = bpy.data.materials.new("_".join(cle))
        m.use_nodes = True
        N, L = m.node_tree.nodes, m.node_tree.links
        N.clear()
        sortie, bsdf = N.new("ShaderNodeOutputMaterial"), N.new("ShaderNodeBsdfPrincipled")
        bsdf.inputs["Roughness"].default_value = 0.92
        bsdf.inputs["Specular IOR Level"].default_value = 0.05
        tex = N.new("ShaderNodeTexImage")
        ecorce = role.startswith("Tronc")
        tex.image = image(atlas)
        att = N.new("ShaderNodeAttribute")
        att.attribute_name = "Color"
        gam = N.new("ShaderNodeGamma")
        gam.inputs["Gamma"].default_value = 2.2
        L.new(att.outputs["Color"], gam.inputs["Color"])

        def fois(a, b):
            n = N.new("ShaderNodeMix")
            n.data_type, n.blend_type = "RGBA", "MULTIPLY"
            n.inputs["Factor"].default_value = 1
            L.new(a, n.inputs[6])
            if isinstance(b, tuple):
                n.inputs[7].default_value = (*b, 1)
            else:
                L.new(b, n.inputs[7])
            return n.outputs[2]

        c = fois(fois(tex.outputs["Color"], gam.outputs["Color"]), lin(couleur))
        L.new(c, bsdf.inputs["Base Color"])
        if ecorce:
            tn, nm = N.new("ShaderNodeTexImage"), N.new("ShaderNodeNormalMap")
            tn.image = image("ecorces_relief.png", True)
            L.new(tn.outputs["Color"], nm.inputs["Color"])
            L.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
            L.new(bsdf.outputs[0], sortie.inputs["Surface"])
        else:  # découpe franche à mi-valeur, comme le moteur
            seuil, mix, tr = N.new("ShaderNodeMath"), N.new("ShaderNodeMixShader"), N.new("ShaderNodeBsdfTransparent")
            seuil.operation = "GREATER_THAN"
            seuil.inputs[1].default_value = 0.5
            L.new(tex.outputs["Alpha"], seuil.inputs[0])
            L.new(seuil.outputs[0], mix.inputs[0])
            L.new(tr.outputs[0], mix.inputs[1])
            L.new(bsdf.outputs[0], mix.inputs[2])
            L.new(mix.outputs[0], sortie.inputs["Surface"])
        mats[cle] = m
        return m

    modeles = {}
    D = os.path.join(VEG, "..", "carte", "coniferes")
    man = {m["nom"]: m for m in json.load(open(os.path.join(D, "manifeste.json")))["modeles"]}

    def charger(nom):
        if nom in modeles:
            return
        info = man[nom]
        for fichier in (nom + ".glb", nom + "_LOD1.glb", nom + "_LOD2.glb"):
            avant = set(bpy.data.objects)
            bpy.ops.import_scene.gltf(filepath=os.path.join(D, fichier))
            neufs = [o for o in bpy.data.objects if o not in avant]
            bpy.context.view_layer.update()
            for o in neufs:
                if o.type != "MESH" or "__" not in o.name:
                    continue
                arbre, role = o.name.split("__")
                role = role.split(".")[0]
                me = o.data.copy()
                me.transform(o.matrix_world)
                if me.color_attributes:
                    me.color_attributes[0].name = "Color"
                me.materials.clear()
                me.materials.append(mat(nom, role, info["textures"][role], info["couleurs_defaut"][role]))
                modeles.setdefault(arbre, []).append(me)
            for o in neufs:
                bpy.data.objects.remove(o)
        modeles.setdefault(nom, [])

    poses = []

    def poser(nom, x, y, rot=0.0, k=1.0):
        charger(nom.replace("_LOD1", "").replace("_LOD2", ""))
        for me in modeles[nom]:
            o = bpy.data.objects.new(nom, me)
            o.location, o.rotation_euler.z, o.scale = (x, y, 0), math.radians(rot), (k, k, k)
            sc.collection.objects.link(o)
            poses.append(o)

    def boite(x, y, z, sx, sy, sz, rgb):
        bpy.ops.mesh.primitive_cube_add(size=1, location=(x, y, z))
        o = bpy.context.object
        o.scale = (sx, sy, sz)
        m = bpy.data.materials.new("m")
        m.use_nodes = True
        m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (*lin(rgb), 1)
        o.data.materials.append(m)
        poses.append(o)

    def joueur(x, y):  # repère de 5 studs
        boite(x - 0.5, y, 1, 0.9, 1, 2, (70, 110, 80))
        boite(x + 0.5, y, 1, 0.9, 1, 2, (70, 110, 80))
        boite(x, y, 3, 2, 1, 2, (46, 110, 190))
        boite(x, y, 4.5, 1.1, 1.1, 1, (235, 200, 160))

    bpy.ops.mesh.primitive_plane_add(size=3000)
    sol = bpy.context.object
    m = bpy.data.materials.new("sol")
    m.use_nodes = True
    m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (*lin((112, 112, 92)), 1)
    m.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 1
    sol.data.materials.append(m)
    w = bpy.data.worlds.new("ciel")
    sc.world = w
    w.use_nodes = True
    w.node_tree.nodes["Background"].inputs["Color"].default_value = (*lin((168, 200, 236)), 1)
    w.node_tree.nodes["Background"].inputs["Strength"].default_value = 1.35
    soleil = bpy.data.objects.new("soleil", bpy.data.lights.new("soleil", "SUN"))
    soleil.data.energy, soleil.data.color, soleil.data.angle = 4.2, (1.0, 0.95, 0.86), 0.02
    soleil.rotation_euler = (math.radians(46), 0, math.radians(-38))
    sc.collection.objects.link(soleil)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    sc.collection.objects.link(cam)
    sc.camera = cam
    sc.render.engine = "CYCLES"
    sc.cycles.samples, sc.cycles.use_denoising = 24, True
    sc.cycles.transparent_max_bounces = 48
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

    fov200 = math.degrees(2 * math.atan(math.tan(math.radians(35)) * 270 / 1080))
    noms = list(man)
    for v in vues:
        vider()
        genre, _, nom = v.partition(":")
        h = man[nom]["hauteur"] if nom else 0
        largeur = max(man[nom]["taille"][:2]) if nom else 0
        sortie_ = v.replace(":", "_")
        if genre == "pres":  # joueur au pied : feuillage bas et racines
            poser(nom, 0, 0, 20)
            joueur(5.2, -6.5)
            vue(sortie_, (-3, -17, 5.5), (0.5, 0, 6.8), 66, (800, 900))
        elif genre == "s60":
            poser(nom, 0, 0, 20)
            joueur(9, -4)
            vue(sortie_, (0, -60, 6), (0, 0, h * 0.50), 2 * math.degrees(math.atan(max(h, 16, largeur * 1.5) * 0.60 / 60)), (600, 900))
        elif genre == "s200":  # taille réelle à l'écran (1080 p, 70 degrés) : proche, moyen, loin
            for i, s in enumerate(("", "_LOD1", "_LOD2")):
                poser(nom + s, (i - 1) * 22, 0, 20)
            vue(sortie_, (0, -200, 8), (0, 0, 22), fov200, (480, 270))
        elif genre == "niveaux":
            for i, s in enumerate(("", "_LOD1", "_LOD2")):
                poser(nom + s, (i - 1) * 20, 0, 20)
            vue(sortie_, (0, -120, h * 0.52), (0, 0, h * 0.52), 2 * math.degrees(math.atan(max(h, 30) * 0.56 / 120)), (1200, 900))
        elif genre == "bosquet":
            r = random.Random(4)
            for j in range(5):
                for i in range(7):
                    x = (i - 3) * 15 + r.uniform(-6, 6)
                    y = j * 17 + r.uniform(-6, 6)
                    if abs(x) < 11 and j == 0:
                        continue
                    n = r.choices(noms, [man[m]["poids"] for m in noms])[0]
                    poser(n + ("" if j == 0 else "_LOD1" if j < 3 else "_LOD2"), x, y, r.uniform(0, 360), r.uniform(0.82, 1.12))
            joueur(2, -6)
            vue(sortie_, (0, -80, 11), (0, 12, 17), 50, (2000, 1000))
        elif genre == "deux_cents":
            r = random.Random(9)
            for j in range(4):
                for i in range(9):
                    n = noms[(i + 9 * j) % len(noms)]
                    poser(n + "_LOD2", (i - 4) * 15 + r.uniform(-4, 4), j * 22 + r.uniform(-6, 6), r.uniform(0, 360), r.uniform(0.85, 1.1))
            vue(sortie_, (0, -200, 14), (0, 0, 18), fov200, (960, 270))


def assembler(dossiers, sortie):
    """Planche finale : chaque modèle à 60 studs, le bosquet, la vue à 200 studs. Le dernier dossier qui a la vue gagne."""
    from PIL import Image, ImageDraw

    def vue_(n):
        return Image.open([os.path.join(d, n + ".png") for d in dossiers if os.path.exists(os.path.join(d, n + ".png"))][-1]).convert("RGB")

    man = json.load(open(os.path.join(VEG, "..", "carte", "coniferes", "manifeste.json")))["modeles"]
    W, col = 2400, 5
    cw, ch = W // col, int(W // col * 1.5)
    rangs = (len(man) + col - 1) // col
    bos, loin = vue_("bosquet"), vue_("deux_cents")
    hb, hl = int(W * bos.height / bos.width), int(W * loin.height / loin.width)
    P = Image.new("RGB", (W, rangs * ch + hb + hl + 16), (24, 24, 28))
    dr = ImageDraw.Draw(P)

    def titre(x, y, t):
        dr.rectangle([x, y, x + 12 + dr.textlength(t, font_size=20), y + 30], fill=(20, 20, 24))
        dr.text((x + 6, y + 4), t, fill=(255, 255, 255), font_size=20)

    for i, m in enumerate(man):
        x, y = (i % col) * cw, (i // col) * ch
        P.paste(vue_("s60_" + m["nom"]).resize((cw - 4, ch - 4), Image.LANCZOS), (x, y))
        t = m["triangles"]
        titre(x, y, f"{m['nom']}  {m['hauteur']:.0f} st")
        titre(x, y + 30, f"{t['proche']['total']} / {t['moyen']['total']} / {t['loin']['total']}")
    y = rangs * ch + 8
    P.paste(bos.resize((W, hb), Image.LANCZOS), (0, y))
    titre(0, y, "Bosquet (proche devant, puis moyen et loin)")
    y += hb + 8
    P.paste(loin.resize((W, hl), Image.LANCZOS), (0, y))
    titre(0, y, "Vue à 200 studs, version loin")
    P.save(sortie, optimize=True)


if __name__ == "__main__" and "--" not in sys.argv:
    assembler(sys.argv[1:-1], sys.argv[-1])
elif __name__ == "__main__":
    a = sys.argv[sys.argv.index("--") + 1:]
    rendre(a[0], a[1:])
