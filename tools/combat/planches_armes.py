"""Planche des poses d'armes du joueur, avant / après le drapeau gestesArmes, hors de Roblox.

blender -b -P tools/combat/planches_armes.py -- <arme> <dossier_sortie> [--vue joueur|cote|face] [--coups 1,2,3,4]
         [--apres] (sans la ligne « avant »)   [--avant] (sans la ligne « apres »)
Les poses viennent du vrai code Luau (tools/combat/poses_armes.luau, avec lune) : même enchaînement et mêmes fondus que
le client. Corps simple à membres : bras armé orange, autre bras bleu. Le repère rouge au sol montre l'avance du coup.
"""
import json, math, pathlib, subprocess, sys, tempfile
import bpy
from mathutils import Matrix, Vector

DEPOT = pathlib.Path(__file__).resolve().parents[2]
args = sys.argv[sys.argv.index("--") + 1:]
ARME, OUT = args[0], pathlib.Path(args[1])


def option(nom, defaut):
    return args[args.index(nom) + 1] if nom in args else defaut


VUE = option("--vue", "joueur")
VARIANTES = ["avant"] if "--avant" in args else ["apres"] if "--apres" in args else ["avant", "apres"]
W, HAUT, COLONNES, SOL = 230, 230, 7, -3.733
TMP = pathlib.Path(tempfile.mkdtemp())
S = {}
for v in VARIANTES:
    subprocess.run(["lune", "run", str(DEPOT / "tools/combat/poses_armes.luau"), v, str(TMP / f"{v}.json"), ARME], check=True, cwd=str(DEPOT), stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL)
    S[v] = json.loads((TMP / f"{v}.json").read_text())[ARME]
COUPS = [int(c) for c in option("--coups", ",".join(str(i + 1) for i in range(len(S[VARIANTES[0]]["coups"])))).split(",")]

bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
VERS = Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0)))  # jeu (x, y, avant = -z) -> Blender


def matiere(nom, c, lueur=0):
    m = bpy.data.materials.new(nom)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*c, 1)
    b.inputs["Roughness"].default_value = 0.7
    if lueur:
        b.inputs["Emission Color"].default_value = (*c, 1)
        b.inputs["Emission Strength"].default_value = lueur
    return m


BUSTE, JAMBES, PEAU = matiere("buste", (0.33, 0.36, 0.42)), matiere("jambes", (0.13, 0.14, 0.2)), matiere("peau", (0.8, 0.55, 0.4))
ARMEE, LIBRE = matiere("armee", (0.9, 0.35, 0.05)), matiere("libre", (0.05, 0.3, 0.85))
ACIER, BOIS, TRANCHANT = matiere("acier", (0.75, 0.8, 0.88)), matiere("bois", (0.3, 0.16, 0.07)), matiere("fil", (1, 0.9, 0.3), 1)
ROUGE = matiere("rouge", (0.8, 0.05, 0.05), 0.6)
PIECES = []  # (objet, pièce du corps, décalage)


def boite(piece, taille, mat, dec=(0, 0, 0), arrondi=0.12):
    x, y, z = (t / 2 for t in taille)
    me = bpy.data.meshes.new("b")
    s = [(i, j, k) for i in (-x, x) for j in (-y, y) for k in (-z, z)]
    me.from_pydata(s, [], [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)])
    o = bpy.data.objects.new("b", me)
    sc.collection.objects.link(o)
    me.materials.append(mat)
    b = o.modifiers.new("b", "BEVEL")
    b.width = min(arrondi, min(taille) * 0.35)
    b.segments = 2
    PIECES.append((o, piece, Vector(dec)))


boite("Head", (1.15, 1.2, 1.15), PEAU, arrondi=0.3)
boite("Head", (0.7, 0.16, 0.1), JAMBES, (0, 0.1, -0.58))
boite("UpperTorso", (1.9, 1.65, 0.95), BUSTE)
boite("LowerTorso", (1.8, 0.55, 0.9), JAMBES)
main = S[VARIANTES[0]]["main"]
for c in ("Right", "Left"):
    m = ARMEE if main.startswith(c) else LIBRE
    boite(c + "UpperArm", (0.75, 1.15, 0.75), m)
    boite(c + "LowerArm", (0.65, 1.15, 0.65), m)
    boite(c + "Hand", (0.6, 0.4, 0.6), PEAU)
    boite(c + "UpperLeg", (0.85, 1.45, 0.85), JAMBES)
    boite(c + "LowerLeg", (0.75, 1.3, 0.75), BUSTE)
    boite(c + "Foot", (0.8, 0.35, 1.25), JAMBES, (0, -0.2, -0.1))
# L'arme part de la main vers -z ; le tranchant suit le +y de la main (WeaponAccess.hold).
FORMES = {
    "epees": [((0.2, 0.2, 0.9), BOIS, (0, 0, 0.1)), ((0.22, 1.1, 0.22), BOIS, (0, 0, -0.45)), ((0.12, 0.42, 3.2), ACIER, (0, 0, -2.1)), ((0.13, 0.1, 3), TRANCHANT, (0, 0.2, -2.0))],
    "dagues": [((0.2, 0.2, 0.7), BOIS, (0, 0, 0.1)), ((0.18, 0.7, 0.18), BOIS, (0, 0, -0.35)), ((0.1, 0.3, 1.4), ACIER, (0, 0, -1.1)), ((0.11, 0.08, 1.4), TRANCHANT, (0, 0.14, -1.1))],
    "haches": [((0.2, 0.2, 3), BOIS, (0, 0, -0.8)), ((0.16, 1.0, 0.9), ACIER, (0, 0.55, -1.95)), ((0.17, 0.12, 1.2), TRANCHANT, (0, 1.1, -1.95))],
    "masses": [((0.2, 0.2, 2.4), BOIS, (0, 0, -0.6)), ((0.95, 0.95, 1), ACIER, (0, 0, -2.1))],
    "lances": [((0.2, 0.2, 5), BOIS, (0, 0, -1.4)), ((0.12, 0.4, 1.1), ACIER, (0, 0, -4.4))],
    "batons": [((0.2, 0.2, 4.2), BOIS, (0, 0, -0.9)), ((0.7, 0.7, 0.7), TRANCHANT, (0, 0, -3.45))],
}
for taille, mat, dec in FORMES[ARME.split("_")[0]]:
    boite(main, taille, mat, dec, 0.05)
for o, p, _ in PIECES:
    o.rotation_mode = "QUATERNION"

bpy.ops.mesh.primitive_plane_add(size=80, location=(0, 0, SOL))
sol = bpy.context.active_object
ms = matiere("sol", (0.2, 0.25, 0.22))
damier = ms.node_tree.nodes.new("ShaderNodeTexChecker")
damier.inputs["Scale"].default_value = 80
damier.inputs["Color1"].default_value = (0.2, 0.25, 0.21, 1)
damier.inputs["Color2"].default_value = (0.27, 0.33, 0.28, 1)
ms.node_tree.links.new(damier.outputs[0], ms.node_tree.nodes["Principled BSDF"].inputs["Base Color"])
sol.data.materials.append(ms)
bpy.ops.mesh.primitive_cube_add(size=1, location=(0, 0, SOL + 0.02))
trait = bpy.context.active_object
trait.scale = (3, 0.08, 0.04)
trait.data.materials.append(ROUGE)
soleil = bpy.data.lights.new("s", "SUN")
soleil.energy = 3
so = bpy.data.objects.new("s", soleil)
so.rotation_euler = (math.radians(38), math.radians(12), math.radians(-30))
sc.collection.objects.link(so)
monde = bpy.data.worlds.new("w")
monde.use_nodes = True
monde.node_tree.nodes["Background"].inputs[0].default_value = (0.6, 0.72, 0.85, 1)
sc.world = monde
cam = bpy.data.cameras.new("c")
cam.type = "ORTHO"
cam.ortho_scale = 10.5
co = bpy.data.objects.new("c", cam)
sc.collection.objects.link(co)
sc.camera = co
direction = {"joueur": (0.3, -1, 0.5), "cote": (1, 0.1, 0.12), "face": (0.5, 1, 0.25)}[VUE]
vise = Vector((0, 0.5, -1.0))
co.location = vise + Vector(direction).normalized() * 40
co.rotation_euler = (vise - co.location).to_track_quat("-Z", "Y").to_euler()
sc.render.engine = "CYCLES"
sc.cycles.samples = 6
sc.cycles.use_denoising = False
sc.cycles.max_bounces = 1
sc.render.threads_mode = "FIXED"
sc.render.threads = 2
sc.render.use_persistent_data = True
sc.render.resolution_x, sc.render.resolution_y = W, HAUT
sc.view_settings.view_transform = "Standard"

tuiles = []
for coup in COUPS:
    for v in VARIANTES:
        d = S[v]
        c = d["coups"][coup - 1]
        h, fin = c["impacts"][0], c["suivant"]
        apres = min(fin, c["impacts"][-1] + 0.05)
        instants = [(0.01, "depart"), (max(0.02, h * 0.45), "elan"), (h - 0.05, "elan max" if h < 0.35 else "suspendu"), (h - 0.018, "frappe"), (h, "IMPACT"), (apres, "suite"), (fin - 0.01, "coup suivant" if coup < len(d["coups"]) else "garde")]
        if len(c["impacts"]) > 1:
            instants[5] = (c["impacts"][1], "IMPACT 2")
        for j, (t, titre) in enumerate(instants):
            im = d["images"][min(c["derniere"], c["premiere"] + round(t * 120)) - 1]
            for o, p, dec in PIECES:
                b = im["pieces"][p]
                r = VERS @ Matrix(b["r"])
                o.rotation_quaternion = r.to_quaternion()
                o.location = VERS @ Vector(b["p"]) + r @ dec
            trait.location.y = -(im["avance"] - d["images"][c["premiere"] - 1]["avance"])
            f = TMP / f"{coup}_{v}_{j}.png"
            sc.render.filepath = str(f)
            bpy.ops.render.render(write_still=True)
            tuiles.append([str(f), f"{'AVANT' if v == 'avant' else 'APRES'} {coup} {titre} {t:.2f}s"])
(TMP / "t.json").write_text(json.dumps(tuiles))
OUT.mkdir(parents=True, exist_ok=True)
nom = OUT / f"{ARME}{'' if VUE == 'joueur' else '_' + VUE}.jpg"
code = """
import json,sys
from PIL import Image, ImageDraw
t=json.load(open(sys.argv[1])); W,H,C=map(int,sys.argv[3:6])
f=Image.new('RGB',(W*C,H*((len(t)+C-1)//C)))
for i,(p,n) in enumerate(t):
    im=Image.open(p).convert('RGB'); d=ImageDraw.Draw(im); d.rectangle((0,0,W,14),fill=(150,30,20) if 'IMPACT' in n else (20,24,30) if 'AVANT' in n else (30,90,50)); d.text((4,1),n,fill=(255,255,255)); f.paste(im,((i%C)*W,(i//C)*H))
f.save(sys.argv[2],quality=86)
"""
subprocess.run(["python3", "-c", code, str(TMP / "t.json"), str(nom), str(W), str(HAUT), str(COLONNES)], check=True)
print("planche", nom)
