"""Planche des arbres légendaires : ancienne version (steppe_desert) à gauche, nouvelle à droite, personnage de 5,5 studs.

    sh tools/blender/file4.sh art/blender/vegetation/legendaires_planche.py -- <dossier_vues> [vue ...]
    python3 art/blender/vegetation/legendaires_planche.py <dossier_vues> <sortie.png>
"""
import json
import math
import os
import sys

ICI = os.path.dirname(os.path.abspath(__file__))
EXPORT = os.path.join(ICI, "..", "..", "export")
VEG = os.path.join(EXPORT, "vegetation")
NEUF = os.path.join(EXPORT, "carte", "arbres_villes")
VIEUX = os.path.join(EXPORT, "carte", "steppe_desert")

CEIBA = ["ceiba_mere", "ceiba_mere_couronne", "ceiba_mere_vie"]
ARBRE = ["arbre_aux_rubans", "arbre_aux_rubans_couronne", "arbre_aux_rubans_rubans"]
OFFRANDES = "arbre_aux_rubans_offrandes"  # inchangé : repris de steppe_desert des deux côtés

# vue : (décor, [(source, modèles, niveau, x)], personnages, oeil, cible, angle vertical, résolution)
VUES = {
    "ceiba": ("jungle", [("vieux", CEIBA, "", -270), ("neuf", CEIBA, "", 270)], [(-270, -215), (270, -215), (0, -215)],
              (0, -1330, 300), (0, 0, 218), 26.5, (1600, 800)),
    "rubans": ("steppe", [("vieux", ARBRE + [OFFRANDES], "", -225), ("neuf", ARBRE + [OFFRANDES], "", 225)], [(-205, -130), (245, -130), (0, -130)],
               (0, -880, 190), (0, 0, 100), 21.0, (1600, 650)),
    "ceiba_pied": ("jungle", [("neuf", CEIBA, "", 0)], [(30, -122), (64, -92)], (130, -250, 45), (0, -20, 55), 36, (800, 600)),
    "ceiba_branches": ("jungle", [("neuf", CEIBA, "", 0)], [(52, -68, 180.6), (30, -66, 180.6)], (150, -230, 235), (10, -30, 188), 34, (800, 600)),
    "rubans_pied": ("steppe", [("neuf", ARBRE + [OFFRANDES], "", 0)], [(12, -46), (-2, -30)], (24, -112, 22), (-2, -10, 20), 36, (800, 600)),
    "rubans_chambre": ("steppe", [("neuf", ARBRE + [OFFRANDES], "", 0)], [(3, -6)], (0, -46, 9), (0, 4, 10), 45, (800, 600)),
    "loin": ("jungle", [("neuf", CEIBA, "", -560), ("neuf", CEIBA, "_LOD2", -40), ("neuf", ARBRE, "", 420), ("neuf", ARBRE, "_LOD2", 880)], [],
             (160, -2300, 420), (160, 0, 190), 15.5, (1600, 520)),
}


def rendre(dossier, vues):
    import bpy
    from mathutils import Vector

    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene

    def lin(c):
        return tuple(((v / 255) / 12.92 if v / 255 <= 0.04045 else ((v / 255 + 0.055) / 1.055) ** 2.4) for v in c)

    man = {d: {m["nom"]: m for m in json.load(open(os.path.join(p, "manifeste.json")))["modeles"]} for d, p in (("neuf", NEUF), ("vieux", VIEUX))}
    images, modeles = {}, {}

    def image(nom, data=False):
        if nom not in images:
            images[nom] = bpy.data.images.load(os.path.abspath(os.path.join(VEG, nom)))
            if data:
                images[nom].colorspace_settings.name = "Non-Color"
        return images[nom]

    def aplat(rgb, eclat=0.0):
        m = bpy.data.materials.new("aplat")
        m.use_nodes = True
        b = m.node_tree.nodes["Principled BSDF"]
        b.inputs["Base Color"].default_value = (*lin(rgb), 1)
        b.inputs["Roughness"].default_value = 0.92
        if eclat:
            b.inputs["Emission Color"].default_value = (*lin(rgb), 1)
            b.inputs["Emission Strength"].default_value = eclat
        return m

    def mat(role, atlas, couleur):
        m = bpy.data.materials.new(role)
        m.use_nodes = True
        N, L = m.node_tree.nodes, m.node_tree.links
        N.clear()
        sortie, bsdf = N.new("ShaderNodeOutputMaterial"), N.new("ShaderNodeBsdfPrincipled")
        bsdf.inputs["Roughness"].default_value = 0.92
        bsdf.inputs["Specular IOR Level"].default_value = 0.05
        tex, att, gam = N.new("ShaderNodeTexImage"), N.new("ShaderNodeAttribute"), N.new("ShaderNodeGamma")
        tex.image = image(atlas)
        att.attribute_name = "Color"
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

        col = fois(fois(tex.outputs["Color"], gam.outputs["Color"]), lin(couleur))
        L.new(col, bsdf.inputs["Base Color"])
        if role == "Lueur":
            L.new(col, bsdf.inputs["Emission Color"])
            bsdf.inputs["Emission Strength"].default_value = 1.4
        if role.startswith("Tronc"):
            tn, nm = N.new("ShaderNodeTexImage"), N.new("ShaderNodeNormalMap")
            tn.image = image("ecorces_relief.png", True)
            L.new(tn.outputs["Color"], nm.inputs["Color"])
            L.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
            L.new(bsdf.outputs[0], sortie.inputs["Surface"])
        else:
            seuil, mix, tr = N.new("ShaderNodeMath"), N.new("ShaderNodeMixShader"), N.new("ShaderNodeBsdfTransparent")
            seuil.operation = "GREATER_THAN"
            seuil.inputs[1].default_value = 0.5
            L.new(tex.outputs["Alpha"], seuil.inputs[0])
            L.new(seuil.outputs[0], mix.inputs[0])
            L.new(tr.outputs[0], mix.inputs[1])
            L.new(bsdf.outputs[0], mix.inputs[2])
            L.new(mix.outputs[0], sortie.inputs["Surface"])
        return m

    def charger(source, nom, lod):
        if source == "neuf" and nom == OFFRANDES:
            source = "vieux"
        cle = (source, nom, lod)
        if cle not in modeles:
            dos = NEUF if source == "neuf" else VIEUX
            info = man[source][nom]
            avant = set(bpy.data.objects)
            bpy.ops.import_scene.gltf(filepath=os.path.abspath(os.path.join(dos, nom + lod + ".glb")))
            neufs = [o for o in bpy.data.objects if o not in avant]
            bpy.context.view_layer.update()
            L = modeles[cle] = []
            for o in neufs:
                if o.type != "MESH" or (source == "neuf" and "__" not in o.name):
                    continue
                role = (o.name.split("__")[1] if source == "neuf" else o.name).split(".")[0]
                me = o.data.copy()
                me.transform(o.matrix_world)
                me.materials.clear()
                if source == "neuf":
                    me.color_attributes[0].name = "Color"
                    me.materials.append(mat(role, info["textures"][role], info["couleurs_defaut"][role]))
                else:
                    me.materials.append(aplat(info["couleurs_defaut"][role], 1.4 if role == "Glow" else 0.0))
                L.append(me)
            for o in neufs:
                bpy.data.objects.remove(o)
        return modeles[cle]

    w = bpy.data.worlds.new("ciel")
    sc.world = w
    w.use_nodes = True
    fond = w.node_tree.nodes["Background"]
    soleil = bpy.data.objects.new("soleil", bpy.data.lights.new("soleil", "SUN"))
    soleil.data.energy, soleil.data.color, soleil.data.angle = 4.2, (1.0, 0.95, 0.86), 0.02
    soleil.rotation_euler = (math.radians(48), 0, math.radians(-34))
    sc.collection.objects.link(soleil)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    sc.collection.objects.link(cam)
    sc.camera = cam
    sc.render.engine = "CYCLES"
    sc.cycles.samples, sc.cycles.use_denoising = 16, True
    sc.cycles.transparent_max_bounces = 48
    sc.view_settings.view_transform = "Standard"
    poses = []

    def bloc(x, y, z, sx, sy, sz, matiere):
        bpy.ops.mesh.primitive_cube_add(size=1, location=(x, y, z))
        o = bpy.context.object
        o.scale = (sx, sy, sz)
        o.data.materials.append(matiere)
        poses.append(o)

    def joueur(x, y, z0=0.0):  # 5,5 studs
        for dx, z, sx, sy, sz, rgb in ((-0.5, 1.1, 0.9, 1, 2.2, (70, 110, 80)), (0.5, 1.1, 0.9, 1, 2.2, (70, 110, 80)), (0, 3.3, 2, 1, 2.2, (46, 110, 190)),
                                       (-1.45, 3.3, 0.8, 0.9, 2.2, (235, 200, 160)), (1.45, 3.3, 0.8, 0.9, 2.2, (235, 200, 160)), (0, 4.95, 1.2, 1.2, 1.1, (235, 200, 160))):
            bloc(x + dx, y, z0 + z, sx, sy, sz, aplat(rgb))

    for nom_vue in vues or list(VUES):
        decor, groupes, gens, oeil, cible, fov, res = VUES[nom_vue]
        for o in poses:
            bpy.data.objects.remove(o)
        poses.clear()
        sol, ciel = {"jungle": ((76, 100, 56), (170, 204, 226)), "steppe": ((188, 134, 76), (176, 200, 226))}[decor]
        fond.inputs["Color"].default_value = (*lin(ciel), 1)
        fond.inputs["Strength"].default_value = 1.2
        bloc(0, 0, -0.5, 9000, 9000, 1, aplat(sol))
        for source, noms, lod, x in groupes:
            for nom in noms:
                for me in charger(source, nom, lod):
                    o = bpy.data.objects.new(nom, me)
                    o.location = (x, 0, 0)
                    sc.collection.objects.link(o)
                    poses.append(o)
        for p in gens:
            joueur(*p)
        cam.location = oeil
        cam.rotation_euler = (Vector(cible) - Vector(oeil)).to_track_quat("-Z", "Y").to_euler()
        cam.data.sensor_fit = "VERTICAL"
        cam.data.angle_y = math.radians(fov)
        cam.data.clip_end = 8000
        sc.render.resolution_x, sc.render.resolution_y = res
        sc.render.filepath = os.path.join(dossier, nom_vue + ".png")
        bpy.ops.render.render(write_still=True)
        print("vue", nom_vue, flush=True)


def assembler(dossier, sortie):
    from PIL import Image, ImageDraw, ImageFont

    police = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 15)
    neuf = {m["nom"]: m for m in json.load(open(os.path.join(NEUF, "manifeste.json")))["modeles"]}
    vieux = {m["nom"]: m for m in json.load(open(os.path.join(VIEUX, "manifeste.json")))["modeles"]}

    def total(noms, k):
        return sum(neuf[n]["triangles"][k]["total"] for n in noms)

    lignes = []
    for titre, noms in (("Ceiba-Mère", CEIBA), ("Arbre aux Rubans", ARBRE)):
        a = sum(vieux[n]["triangles"]["total"] for n in noms)
        lignes.append(f"{titre} : ancienne à gauche ({a} triangles), nouvelle à droite ({total(noms, 'proche')} / {total(noms, 'moyen')} / {total(noms, 'loin')})")
    rangs = [(["ceiba"], lignes[0]), (["ceiba_pied", "ceiba_branches"], "Au pied ; étage des branches (z = 180)"),
             (["rubans"], lignes[1] + ". Offrandes inchangées."), (["rubans_pied", "rubans_chambre"], "Devant le passage ; la chambre du tronc"),
             (["loin"], "Proche puis lointain (LOD2), vus de 2 300 studs")]
    W = 1600
    bandes = []
    for noms, titre in rangs:
        ims = [Image.open(os.path.join(dossier, n + ".png")).convert("RGB") for n in noms]
        h = ims[0].height * (W // len(ims)) // ims[0].width
        B = Image.new("RGB", (W, h), (24, 24, 28))
        for i, im in enumerate(ims):
            B.paste(im.resize((W // len(ims) - (2 if len(ims) > 1 else 0), h), Image.LANCZOS), (i * (W // len(ims)), 0))
        d = ImageDraw.Draw(B)
        d.rectangle([0, 0, 12 + d.textlength(titre, font=police), 22], fill=(20, 20, 24))
        d.text((6, 3), titre, fill=(255, 255, 255), font=police)
        bandes.append(B)
    P = Image.new("RGB", (W, sum(b.height + 4 for b in bandes)), (24, 24, 28))
    y = 0
    for b in bandes:
        P.paste(b, (0, y))
        y += b.height + 4
    P.save(sortie, optimize=True)


if __name__ == "__main__":
    if "--" in sys.argv:
        a = sys.argv[sys.argv.index("--") + 1:]
        rendre(a[0], a[1:])
    else:
        assembler(sys.argv[1], sys.argv[2])
