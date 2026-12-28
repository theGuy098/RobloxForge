"""Rendus des arbres des régions : les GLB exportés, relus avec leurs textures et les couleurs du manifeste (Cycles).

    sh tools/blender/file4.sh art/blender/vegetation/regions_planche.py -- <dossier_sortie> <vue> ...
    vues : fiche:<nom> bosquet:<sable|steppes|verte|fanges|braise|confins> loin
    python3 art/blender/vegetation/regions_planche.py <dossier_vues> <sortie.png>   (planche finale)
"""
import json
import math
import os
import random
import sys

ICI = os.path.dirname(os.path.abspath(__file__))
VEG = os.path.join(ICI, "..", "..", "export", "vegetation")
D = os.path.join(VEG, "..", "carte", "arbres_regions")

# région -> (titre, sol, ciel, [(modèle, nombre, distance minimale au voisin)])
REGIONS = {
    "sable": ("Mer de Sable", (214, 182, 128), (178, 208, 236), [("palmier_dattier", 5), ("palmier_penche", 3), ("cypres_fin", 4)]),
    "steppes": ("Steppes d'Ocre", (188, 134, 76), (214, 212, 208), [("acacia_parasol", 4), ("acacia_bas", 5)]),
    "verte": ("Verte Démesure", (76, 100, 56), (170, 204, 226), [("arbre_contreforts", 2), ("fromager_lianes", 2), ("bambous_geants", 3), ("bambous_petits", 6)]),
    "fanges": ("Basses-Fanges", (78, 82, 58), (170, 184, 182), [("arbre_marais_mousses", 3), ("paletuvier", 3), ("nenuphars", 9), ("joncs_iris", 7)]),
    "braise": ("Terres de Braise", (78, 62, 58), (176, 120, 104), [("arbre_brule", 6), ("souche_brulee", 5)]),
    "confins": ("Confins Brisés", (92, 82, 108), (122, 108, 158), [("arbre_corrompu", 8)]),
}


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
            images[nom] = bpy.data.images.load(os.path.abspath(os.path.join(VEG, nom)))
            if data:
                images[nom].colorspace_settings.name = "Non-Color"
        return images[nom]

    def mat(nom, role, atlas, couleur):
        m = bpy.data.materials.new(nom + role)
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
        if role in ("Braises", "Lueur"):  # pièces en Neon dans le jeu
            L.new(col, bsdf.inputs["Emission Color"])
            bsdf.inputs["Emission Strength"].default_value = 2.2 if role == "Braises" else 1.2
        if role == "Cristaux":
            bsdf.inputs["Roughness"].default_value = 0.18
            bsdf.inputs["Specular IOR Level"].default_value = 0.6
        if role == "Tronc":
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
        return m

    man = {m["nom"]: m for m in json.load(open(os.path.join(D, "manifeste.json")))["modeles"]}
    modeles, mats, poses = {}, {}, []

    def charger(fichier, nom):
        if fichier in modeles:
            return modeles[fichier]
        info = man[nom]
        avant = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=os.path.abspath(os.path.join(D, fichier + ".glb")))
        neufs = [o for o in bpy.data.objects if o not in avant]
        bpy.context.view_layer.update()
        L = modeles[fichier] = []
        for o in neufs:
            if o.type != "MESH" or "__" not in o.name:
                continue
            role = o.name.split("__")[1].split(".")[0]
            me = o.data.copy()
            me.transform(o.matrix_world)
            if me.color_attributes:
                me.color_attributes[0].name = "Color"
            me.materials.clear()
            if (nom, role) not in mats:
                mats[nom, role] = mat(nom, role, info["textures"][role], info["couleurs_defaut"][role])
            me.materials.append(mats[nom, role])
            L.append(me)
        for o in neufs:
            bpy.data.objects.remove(o)
        return L

    def poser(nom, x, y, rot=0.0, k=1.0, lod=""):
        for me in charger(nom + lod, nom):
            o = bpy.data.objects.new(nom, me)
            o.location, o.rotation_euler.z, o.scale = (x, y, 0), math.radians(rot), (k, k, k)
            sc.collection.objects.link(o)
            poses.append(o)

    def aplat(rgb, rough=1.0, alpha=1.0):
        m = bpy.data.materials.new("aplat")
        m.use_nodes = True
        b = m.node_tree.nodes["Principled BSDF"]
        b.inputs["Base Color"].default_value = (*lin(rgb), 1)
        b.inputs["Roughness"].default_value = rough
        b.inputs["Alpha"].default_value = alpha
        return m

    def joueur(x, y):  # 5,5 studs
        for dx, z, sx, sy, sz, rgb in ((-0.5, 1.1, 0.9, 1, 2.2, (70, 110, 80)), (0.5, 1.1, 0.9, 1, 2.2, (70, 110, 80)), (0, 3.3, 2, 1, 2.2, (46, 110, 190)),
                                       (-1.45, 3.3, 0.8, 0.9, 2.2, (235, 200, 160)), (1.45, 3.3, 0.8, 0.9, 2.2, (235, 200, 160)), (0, 4.95, 1.2, 1.2, 1.1, (235, 200, 160))):
            bpy.ops.mesh.primitive_cube_add(size=1, location=(x + dx, y, z))
            o = bpy.context.object
            o.scale = (sx, sy, sz)
            o.data.materials.append(aplat(rgb))
            poses.append(o)

    def plan(z, rgb, rough=1.0, alpha=1.0):
        bpy.ops.mesh.primitive_plane_add(size=3000, location=(0, 0, z))
        o = bpy.context.object
        o.data.materials.append(aplat(rgb, rough, alpha))
        return o

    w = bpy.data.worlds.new("ciel")
    sc.world = w
    w.use_nodes = True
    fond = w.node_tree.nodes["Background"]
    soleil = bpy.data.objects.new("soleil", bpy.data.lights.new("soleil", "SUN"))
    soleil.data.energy, soleil.data.color, soleil.data.angle = 4.2, (1.0, 0.95, 0.86), 0.02
    soleil.rotation_euler = (math.radians(46), 0, math.radians(-38))
    sc.collection.objects.link(soleil)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    sc.collection.objects.link(cam)
    sc.camera = cam
    sc.render.engine = "CYCLES"
    sc.cycles.samples, sc.cycles.use_denoising = 20, True
    sc.cycles.transparent_max_bounces = 48
    sc.view_settings.view_transform = "Standard"

    def decor(region):
        _, sol, ciel, _ = REGIONS[region]
        fond.inputs["Color"].default_value = (*lin(ciel), 1)
        fond.inputs["Strength"].default_value = 1.25
        if region == "fanges":
            return [plan(-1.6, sol), plan(-0.02, (44, 66, 56), 0.12, 0.82)]
        return [plan(0, sol)]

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

    for v in vues:
        for o in poses:
            bpy.data.objects.remove(o)
        poses.clear()
        genre, _, nom = v.partition(":")
        sortie_ = v.replace(":", "_")
        if genre == "fiche":
            m = man[nom]
            region = next(k for k, r in REGIONS.items() if r[0] == m["region"])
            sols = decor(region)
            h = m["hauteur"]
            larg = max(m["taille"][:2])
            poser(nom, 0, 0, 0 if "penche" in nom else 20)
            if "carreau" in m:
                joueur(-4.2, 5.5)
                vue(sortie_, (0, -15, 11), (0, 0.4, 1.4), 46, (600, 800))
            else:
                px = {"arbre_contreforts": 11, "fromager_lianes": 10, "paletuvier": 8, "arbre_marais_mousses": 8, "souche_brulee": 7,
                      "bambous_geants": 9, "bambous_petits": 3.5, "cypres_fin": 5, "palmier_penche": 8}.get(nom, 5.5)
                joueur(px, -6 if h > 9 else -3)
                lv = (m["emprise"][0][0] + m["emprise"][1][0]) / 2
                haut = max(h, 9.0)
                cadre = max(haut * 1.10, larg * 1.38)
                dist = max(30.0, cadre * 1.7)
                fov = 2 * math.degrees(math.atan(cadre * 0.52 / dist))
                vue(sortie_, (lv, -dist, max(5.5, haut * 0.25)), (lv, 0, haut * 0.49), fov, (600, 800))
        elif genre == "bosquet":
            sols = decor(nom)
            r = random.Random({"sable": 3, "steppes": 8, "verte": 5, "fanges": 12, "braise": 7, "confins": 2}[nom])
            liste = [n for n, q in REGIONS[nom][3] for _ in range(q)]
            r.shuffle(liste)
            H = max(man[n]["hauteur"] for n in liste)
            larg = {"sable": 70, "steppes": 110, "verte": 150, "fanges": 74, "braise": 76, "confins": 80}[nom]
            pris = [(0.0, -larg * 0.30, 5.0)]
            for n in sorted(liste, key=lambda n: -max(man[n]["taille"][:2])):
                ray = max(man[n]["taille"][:2]) * (0.45 if "carreau" in man[n] else 0.27)
                for essai in range(400):
                    x, y = r.uniform(-0.48, 0.48) * larg, r.uniform(-0.30, 0.40) * larg
                    if "carreau" in man[n]:
                        y = r.uniform(-0.34, 0.05) * larg
                    if all((x - a) ** 2 + (y - b) ** 2 > (ray + c_) ** 2 * (1 - essai / 450) for a, b, c_ in pris):
                        break
                pris.append((x, y, ray))
                poser(n, x, y, r.uniform(0, 360), r.uniform(0.85, 1.08))
            joueur(0, -larg * 0.30)
            dist = larg * 0.95
            vue(sortie_, (0, -larg * 0.30 - dist * 0.72, max(10, H * 0.42)), (0, 2, H * 0.36), 40, (1200, 660))
        elif genre == "loin":
            sols = decor("sable")
            fond.inputs["Color"].default_value = (*lin((176, 204, 232)), 1)
            r = random.Random(9)
            noms = list(man)
            for i, n in enumerate(noms):
                poser(n, (i - 7.5) * 13 + (6 if i > 7 else -6), r.uniform(-8, 8) + (25 if i % 2 else 0), r.uniform(0, 360), 1.0, "_LOD2")
            sols += [plan(0.01, (128, 128, 104))]
            vue("loin", (0, -200, 14), (0, 0, 20), math.degrees(2 * math.atan(math.tan(math.radians(35)) * 300 / 1080)), (1200, 300))
        for o in sols:
            bpy.data.objects.remove(o)


def assembler(dossier, sortie):
    from PIL import Image, ImageDraw, ImageFont

    def ouvrir(n):
        return Image.open(os.path.join(dossier, n + ".png")).convert("RGB")

    man = json.load(open(os.path.join(D, "manifeste.json")))["modeles"]
    W, col = 2400, 4
    cw, ch = W // col, W // col * 4 // 3
    rangs = (len(man) + col - 1) // col
    bw, bh = W // 2, W // 2 * 660 // 1200
    loin = ouvrir("loin")
    hl = W * loin.height // loin.width
    P = Image.new("RGB", (W, rangs * ch + 3 * bh + hl + 16), (24, 24, 28))
    dr = ImageDraw.Draw(P)

    police = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 20)

    def titre(x, y, t):
        dr.rectangle([x, y, x + 12 + dr.textlength(t, font=police), y + 30], fill=(20, 20, 24))
        dr.text((x + 6, y + 4), t, fill=(255, 255, 255), font=police)

    for i, m in enumerate(man):
        x, y = (i % col) * cw, (i // col) * ch
        P.paste(ouvrir("fiche_" + m["nom"]).resize((cw - 4, ch - 4), Image.LANCZOS), (x, y))
        t = m["triangles"]
        titre(x, y, f"{m['nom']}  {m['hauteur']:.0f} st")
        titre(x, y + 30, f"{t['proche']['total']} / {t['moyen']['total']} / {t['loin']['total']}")
    y0 = rangs * ch + 8
    for i, k in enumerate(REGIONS):
        x, y = (i % 2) * bw, y0 + (i // 2) * bh
        P.paste(ouvrir("bosquet_" + k).resize((bw - 4, bh - 4), Image.LANCZOS), (x, y))
        titre(x, y, "Bosquet : " + REGIONS[k][0])
    y = y0 + 3 * bh + 8
    P.paste(loin.resize((W, hl), Image.LANCZOS), (0, y))
    titre(0, y, "Vue à 200 studs, version loin (taille réelle à l'écran agrandie 2 fois)")
    P.resize((1600, P.height * 1600 // W), Image.LANCZOS).save(sortie, optimize=True)


if __name__ == "__main__":
    if "--" in sys.argv:
        a = sys.argv[sys.argv.index("--") + 1:]
        rendre(a[0], a[1:])
    else:
        assembler(sys.argv[1], sys.argv[2])
