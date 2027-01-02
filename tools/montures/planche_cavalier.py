"""Planche des allures avec cavalier : modèles de art/export/montures, poses calculées par le code du jeu.
    bash tools/verrou_blender.sh blender -b -P tools/montures/planche_cavalier.py -- <sortie.jpg> [pixels par case]"""
import json
import math
import os
import subprocess
import sys
import tempfile

import bpy
import numpy as np
from mathutils import Matrix, Vector as V
from PIL import Image, ImageDraw

RACINE = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
sortie, *q = sys.argv[sys.argv.index("--") + 1:]
PX = int(q[0]) if q else 320
def lune(*a):
    return json.loads(subprocess.run(["lune", "run", "tools/montures/planche_cavalier", *a], capture_output=True, text=True, cwd=RACINE, stdin=subprocess.DEVNULL, check=True).stdout)


DONNEES = lune()
POSES = DONNEES["cas"]
B2J = np.array([[-1.0, 0, 0], [0, 0, 1], [0, 1, 0]])


def rot(rx=0, ry=0, rz=0):  # CFrame.fromOrientation : Ry * Rx * Rz
    X = np.array([[1, 0, 0], [0, math.cos(rx), -math.sin(rx)], [0, math.sin(rx), math.cos(rx)]])
    Y = np.array([[math.cos(ry), 0, math.sin(ry)], [0, 1, 0], [-math.sin(ry), 0, math.cos(ry)]])
    Z = np.array([[math.cos(rz), -math.sin(rz), 0], [math.sin(rz), math.cos(rz), 0], [0, 0, 1]])
    return Y @ X @ Z


def cf(p=(0, 0, 0), R=None):
    m = np.eye(4)
    m[:3, 3] = p
    if R is not None:
        m[:3, :3] = R
    return m


def transform(t, unite):
    t = t if isinstance(t, dict) else {}
    return cf([t.get(k, 0) * unite for k in "xyz"], rot(*(t.get(k, 0) for k in ("rx", "ry", "rz"))))


def vers_blender(m):
    C = np.eye(4)
    C[:3, :3] = B2J
    return Matrix((C.T @ m @ C).tolist())


def materiau(nom, c):
    m = bpy.data.materials.new(nom)
    m.use_nodes = True
    n = m.node_tree.nodes["Principled BSDF"]
    n.inputs["Base Color"].default_value = (*c, 1)
    n.inputs["Roughness"].default_value = .8
    return m


def cube(taille_jeu, mat):
    """Bloc centré sur l'origine, dimensions en repère du jeu."""
    bpy.ops.mesh.primitive_cube_add(size=1)
    o = bpy.context.object
    d = np.abs(B2J.T @ np.array(taille_jeu, float))
    for v in o.data.vertices:
        v.co = V((v.co.x * d[0], v.co.y * d[1], v.co.z * d[2]))
    o.data.materials.append(mat)
    return o


# Cavalier R15 : (nom, parent, pivot depuis le parent, centre du bloc depuis le pivot, taille, couleur)
R15 = [("Root", None, (0, 0, 0), (0, 0, 0), (2, .4, 1), "bas"), ("Waist", "Root", (0, .2, 0), (0, .8, 0), (2, 1.6, 1), "haut"),
       ("Neck", "Waist", (0, 1.6, 0), (0, .6, 0), (1.2, 1.2, 1.2), "peau")]
for nom, s in (("Left", -1), ("Right", 1)):
    R15 += [(nom + "Hip", "Root", (s * .5, -.05, 0), (0, -.6, 0), (.95, 1.25, .95), "bas"),
            (nom + "Knee", nom + "Hip", (0, -1.2, 0), (0, -.55, 0), (.9, 1.15, .9), "bas"),
            (nom + "Ankle", nom + "Knee", (0, -1.15, 0), (0, -.15, -.1), (.95, .3, 1.15), "peau"),
            (nom + "Shoulder", "Waist", (s * 1.42, 1.35, 0), (0, -.45, 0), (.8, 1.15, .85), "haut"),
            (nom + "Elbow", nom + "Shoulder", (0, -.95, 0), (0, -.5, 0), (.75, 1.0, .8), "peau")]
LONGUEURS = {"jambe": (1.2, 1.15), "bras": (.95, 1.0)}


def scene(ident, remplacement):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    D = os.path.join(RACINE, "art", "export", "montures", ident)
    rig = json.load(open(os.path.join(D, "rig.json"), encoding="utf-8"))
    A = {a["nom"]: a for a in rig["articulations"]}
    pieces = []
    if not remplacement:
        bpy.ops.import_scene.gltf(filepath=os.path.join(D, f"{ident}.glb"))
        bpy.context.view_layer.update()
        for o in [o for o in bpy.data.objects if o.type == "MESH"]:
            art = o.name.split("__")[1]
            piv = B2J.T @ np.array(A[art]["pivot"])
            P = [o.matrix_world @ v.co for v in o.data.vertices]
            o.parent = None
            o.matrix_world = Matrix()
            for v, p in zip(o.data.vertices, P):
                v.co = p - V(piv.tolist())
            pieces.append((o, art, np.eye(4)))
    else:
        robe, sabot = materiau("robe", (.25, .16, .09)), materiau("sabot", (.03, .025, .02))
        for p in rig["pieces"]:
            art, t = p["articulation"], [x * .9 for x in p["taille"]]
            if art == "Tete":
                t = [min(t[0], 1.3), t[1] * .8, t[2] * .85]
            o = cube(t, sabot if art.startswith("Patte") else robe)
            pieces.append((o, art, cf(np.array(p["centre"]) - np.array(A[art]["pivot"]))))
        o = cube((1.4, .4, 1.7), materiau("cuir", (.1, .03, .015)))
        pieces.append((o, "Colonne", cf(np.array(rig["cavalier"]["assise"]) - [0, .2, 0] - np.array(A["Colonne"]["pivot"]))))
    renes = [cube((.09, .09, 1), materiau("rene", (.06, .02, .01))) for _ in range(2)]
    couleurs = {"peau": materiau("peau", (.72, .43, .28)), "haut": materiau("haut", (.42, .05, .04)), "bas": materiau("bas", (.05, .07, .18))}
    membres = [(cube(t, couleurs[c]), n, cf(centre)) for n, _, _, centre, t, c in R15]
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.samples, sc.cycles.use_denoising = 12, True
    sc.render.threads_mode, sc.render.threads = "FIXED", 2
    sc.render.resolution_x = sc.render.resolution_y = PX
    sc.view_settings.view_transform = "Standard"
    w = bpy.data.worlds.new("ciel")
    sc.world = w
    w.use_nodes = True
    w.node_tree.nodes["Background"].inputs[0].default_value = (.55, .68, .85, 1)
    w.node_tree.nodes["Background"].inputs[1].default_value = .8
    sl = bpy.data.objects.new("soleil", bpy.data.lights.new("soleil", "SUN"))
    sl.data.energy, sl.data.angle = 2.6, .05
    sl.rotation_euler = (math.radians(48), 0, math.radians(-40))
    sc.collection.objects.link(sl)
    bpy.ops.mesh.primitive_plane_add(size=120)
    bpy.context.object.data.materials.append(materiau("sol", (.16, .24, .10)))
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    cam.data.lens = 60
    sc.collection.objects.link(cam)
    sc.camera = cam
    return rig, pieces, membres, cam, renes


def poser(rig, pieces, membres, renes, cas):
    pose, cavalier, H = POSES[cas]["monture"], POSES[cas]["cavalier"], rig["hauteur"]
    M = {}
    for a in rig["articulations"]:
        T = transform(pose.get(a["nom"]), H)
        M[a["nom"]] = M[a["parent"]] @ cf(a["c0"]) @ T if a["parent"] else T
    for o, art, local in pieces:
        o.matrix_world = vers_blender(M[art] @ local)
    bpy.context.view_layer.update()
    bas = min((np.array([list(o.matrix_world @ v.co) for v in o.data.vertices]) @ B2J.T)[:, 1].min() for o, art, _ in pieces if art.startswith("Patte"))
    print(f"SABOT {rig['id']} {cas} {bas:+.2f}", flush=True)
    selle = M["Colonne"] @ cf(rig["cavalier"]["c0"])
    R = {}
    for n, parent, pivot, *_ in R15[:3]:
        t = cavalier.get(n, {})
        if parent is None:
            R[n] = selle @ cf((0, .2 + t.get("y", 0), 0), rot(t.get("rx", 0)))
        else:
            R[n] = R[parent] @ cf(pivot) @ transform(t, 1)
    # Membres : calculés par Allures.membre, dans le repère de la selle, comme dans le jeu.
    H_ = DONNEES["harnais"][rig["id"]]
    assise = np.array(rig["cavalier"]["assise"])
    inv = np.linalg.inv(selle)

    def local_(p):
        return (inv @ np.append(p, 1))[:3]

    def monde(p):
        return (selle @ np.append(p, 1))[:3]

    pivots = {n: (parent, pivot) for n, parent, pivot, *_ in R15}
    demande = {}
    for nom, s in (("Left", -1), ("Right", 1)):
        pied, main = np.array(H_["pied"]) * [s, 1, 1], np.array(H_["main"]) * [s, 1, 1]
        cible = pied + [0, .3, 0] - assise
        demande[nom + "jambe"] = {"depart": list(local_((R["Root"] @ cf(pivots[nom + "Hip"][1]))[:3, 3])), "cible": list(cible),
                                  "a": LONGUEURS["jambe"][0], "b": LONGUEURS["jambe"][1], "pole": [.6 * s, 0, -1], "sens": -1}
        prise = main + [0, 0, cavalier["Mains"]["z"]] - assise
        demande[nom + "bras"] = {"depart": list(local_((R["Waist"] @ cf(pivots[nom + "Shoulder"][1]))[:3, 3])), "cible": list(prise),
                                 "a": LONGUEURS["bras"][0], "b": LONGUEURS["bras"][1], "pole": [s, -.6, .3], "sens": 1}
    f = os.path.join(tempfile.gettempdir(), f"membres_{os.getpid()}.json")
    json.dump(demande, open(f, "w"))
    M2 = lune(f)
    os.remove(f)

    def base(b):
        return selle[:3, :3] @ np.column_stack([b["droite"], b["haut"], b["arriere"]])

    for i, (nom, s) in enumerate((("Left", -1), ("Right", 1))):
        for membre, noms, parent in (("jambe", ("Hip", "Knee", "Ankle"), "Root"), ("bras", ("Shoulder", "Elbow", None), "Waist")):
            d, q, (na, nb, nc) = demande[nom + membre], M2[nom + membre], noms
            depart = monde(d["depart"])
            R[nom + na] = cf(depart, base(q["un"]))
            milieu = depart - base(q["un"])[:, 1] * d["a"]
            R[nom + nb] = cf(milieu, base(q["deux"]))
            if nc:
                R[nom + nc] = cf(milieu - base(q["deux"])[:, 1] * d["b"], selle[:3, :3])
        main = monde(M2[nom + "bras"]["bout"])
        piv = np.array(next(a["pivot"] for a in rig["articulations"] if a["nom"] == "Tete"))
        mors = (M["Tete"] @ np.append(np.array(H_["mors"]) * [s, 1, 1] - piv, 1))[:3]
        v = main - mors
        z = v / np.linalg.norm(v)
        x = np.cross([0, 1, 0], z)
        x /= np.linalg.norm(x)
        renes[i].matrix_world = vers_blender(cf((main + mors) / 2, np.column_stack([x, np.cross(z, x), z])))
        # la longueur est portée par l'axe du jeu Z, soit Y dans Blender
        renes[i].scale = (1, float(np.linalg.norm(v)), 1)
    for o, n, local in membres:
        o.matrix_world = vers_blender(R[n] @ local)


def rendre(rig, cam, lacet, titre):
    h = rig["cavalier"]["assise"][1] + 4.4
    c, a, e = V((0, 0, h * .48)), math.radians(lacet), math.radians(6 if lacet == 90 else 12)
    d = V((math.sin(a) * math.cos(e), -math.cos(a) * math.cos(e), math.sin(e)))
    cam.location = c + d * h * 1.95
    cam.rotation_euler = d.to_track_quat("Z", "Y").to_euler()
    f = os.path.join(tempfile.gettempdir(), f"planche_cavalier_{os.getpid()}.png")
    bpy.context.scene.render.filepath = f
    bpy.ops.render.render(write_still=True)
    im = Image.open(f).convert("RGB")
    ImageDraw.Draw(im).text((8, 6), titre, fill=(255, 255, 255), stroke_width=1, stroke_fill=(20, 20, 20))
    os.remove(f)
    return im


J = "jument_des_plaines"
LIGNES = [(J, False, [("arret", 90), ("arret", 40), ("saut_1", 90)]),
          (J, False, [("pas_1", 90), ("pas_2", 90), ("pas_1", 40)]),
          (J, False, [("trot_1", 90), ("trot_2", 90), ("trot_1", 40)]),
          (J, False, [("galop_1", 90), ("galop_2", 90), ("galop_1", 40)]),
          (J, False, [("saut_1", 40), ("saut_2", 90), ("saut_2", 40)]),
          ("mule_de_bat", False, [("arret", 90), ("galop_2", 90), ("trot_1", 40)]),
          ("cerf_des_sylves", False, [("arret", 90), ("galop_1", 90), ("pas_1", 40)]),
          ("etalon_de_mareval", False, [("arret", 90), ("galop_1", 90), ("trot_1", 40)]),
          ("chameau_des_dunes", False, [("arret", 90), ("galop_1", 90), ("pas_1", 40)]),
          ("loup_des_futaies", False, [("arret", 90), ("galop_1", 90), ("trot_1", 40)]),
          (J, True, [("arret", 90), ("galop_1", 90), ("trot_1", 40)])]
planche = Image.new("RGB", (PX * 3, PX * len(LIGNES)))
courant = None
for j, (ident, rempl, cases) in enumerate(LIGNES):
    if courant != (ident, rempl):
        courant, s = (ident, rempl), scene(ident, rempl)
    rig, pieces, membres, cam, renes = s
    for i, (cas, lacet) in enumerate(cases):
        poser(rig, pieces, membres, renes, cas)
        nom = ident + (" (remplacement)" if rempl else "")
        planche.paste(rendre(rig, cam, lacet, f"{nom} : {cas}, {'profil' if lacet == 90 else '3/4'}"), (PX * i, PX * j))
    planche.save(sortie, quality=85)
