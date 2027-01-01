"""Sac porté au dos et héron debout des rives.

Depuis la racine :
    bash tools/verrou_blender.sh blender -b -t 2 -P art/blender/petits_objets/petits_objets.py            GLB, manifeste, installateur
    bash tools/verrou_blender.sh blender -b -t 2 -P art/blender/petits_objets/petits_objets.py -- --planche

Repère : Blender Z haut, avant -Y, gauche +X ; en jeu (-x, z, y). Un maillage par articulation et par couleur, couleurs unies
(comme la faune) : `Monstre_<id>__<Articulation>__<role>`. Héron : origine au sol, squelette Bipede. Sac : origine au centre de
UpperTorso (R15, 2 x 1,6 x 1).
"""
import json
import math
import os
import sys

import bmesh
import bpy
from mathutils import Vector

RACINE = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
SORTIE = os.path.join(RACINE, "art", "export", "petits_objets")
ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
TAU = math.tau

COULEURS = {
    "faune_heron_debout": dict(dos=(126, 142, 162), aile=(100, 116, 140), noir=(46, 48, 60), blanc=(232, 234, 232),
                               bec=(236, 178, 62), patte=(172, 142, 80), oeil=(250, 214, 70)),
    "sac_dos": dict(cuir=(142, 86, 50), fonce=(94, 58, 36), toile=(206, 186, 146), rouge=(168, 84, 58), laiton=(214, 168, 86)),
}
DX = {"faune_heron_debout": 0.0, "sac_dos": 10.0}
MATIERES = dict(cuir="Leather", fonce="Leather", toile="Fabric", rouge="Fabric", laiton="Metal")


# ------------------------------------------------------------------------------------------------ formes
class Objet:
    def __init__(self):
        self.g = {}

    def loft(self, art, role, rangs):
        """Sections de n points reliées ; une section d'un seul point ferme en pointe, sinon le bout est bouché."""
        bm = self.g.setdefault((art, role), bmesh.new())
        R = [[bm.verts.new(p) for p in r] for r in rangs]
        faces = []
        for a, b in zip(R, R[1:]):
            n = max(len(a), len(b))
            for k in range(n):
                q = []
                for v in (a[k % len(a)], a[(k + 1) % len(a)], b[(k + 1) % len(b)], b[k % len(b)]):
                    if v not in q:
                        q.append(v)
                faces.append(bm.faces.new(q))
        for r in (R[0][::-1], R[-1]):
            if len(r) > 2:
                faces.append(bm.faces.new(r))
        bmesh.ops.recalc_face_normals(bm, faces=faces)

    def tube(self, art, role, S, n=6, aplat=1.0, phase=.5):
        """S = [(point, rayon)] ; rayon 0 = pointe. `aplat` élargit dans l'axe x."""
        P = [Vector(p) for p, _ in S]
        R = []
        for i, (p, r) in enumerate(S):
            d = (P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)]).normalized()
            u = Vector((1, 0, 0)) if abs(d.x) < .9 else Vector((0, 1, 0))
            u = (u - d * u.dot(d)).normalized()
            v = d.cross(u)
            R.append([tuple(P[i])] if r == 0 else
                     [tuple(P[i] + u * (r * aplat * math.cos(TAU * (k + phase) / n)) + v * (r * math.sin(TAU * (k + phase) / n))) for k in range(n)])
        self.loft(art, role, R)


def pave(cx, cy, cz, lx, ly, n=12, carre=.45):
    """Section horizontale à coins ronds."""
    f = lambda a: math.copysign(abs(a) ** carre, a)
    return [(cx + lx / 2 * f(math.cos(TAU * (k + .5) / n)), cy + ly / 2 * f(math.sin(TAU * (k + .5) / n)), cz) for k in range(n)]


def sangle(o, role, pts, w, ep=.07, cote=(1, 0, 0), art="Racine"):
    P, s, R = [Vector(p) for p in pts], Vector(cote), []
    for i, p in enumerate(P):
        d = (P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)]).normalized()
        n = d.cross(s).normalized()
        R.append([tuple(p + s * a * w / 2 + n * b * ep / 2) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))])
    o.loft(art, role, R)


# ------------------------------------------------------------------------------------------------ héron
PIVOTS = dict(Racine=(0, 0, 0), Bassin=(0, .18, 1.66), Poitrine=(0, -.10, 1.84), Cou=(0, -.40, 2.02), Tete=(0, -.50, 3.00))
for _c, _s in (("G", 1), ("D", -1)):
    PIVOTS.update({"Hanche" + _c: (.17 * _s, .14, 1.58), "Genou" + _c: (.18 * _s, .34, .84), "Pied" + _c: (.19 * _s, .12, .09)})


def heron(o):
    # corps en goutte, poitrine haute, queue basse : (y, z, demi-largeur, demi-hauteur dessus, dessous)
    S = [(-.60, 1.98, .10, .12, .12), (-.47, 1.96, .25, .26, .27), (-.20, 1.88, .35, .31, .37), (.14, 1.76, .36, .30, .35),
         (.48, 1.62, .28, .24, .25), (.80, 1.48, .16, .15, .12)]
    n = 12
    dessus, dessous = [], []
    for y, z, w, h, b in S:
        dessus.append([(w * math.cos(math.pi * k / 6), y, z + h * math.sin(math.pi * k / 6) - .02) for k in range(7)])
        dessous.append([(w * math.cos(math.pi + math.pi * k / 6), y, z + b * math.sin(math.pi + math.pi * k / 6) - .02) for k in range(7)])
    o.loft("Bassin", "dos", dessus)
    o.loft("Bassin", "blanc", dessous)
    o.tube("Bassin", "dos", [((0, .72, 1.52), .13), ((0, 1.02, 1.36), .07), ((0, 1.14, 1.28), 0)], 6, 1.6)
    for s in (-1, 1):
        # aile repliée, détachée du flanc, pointe noire qui dépasse la queue
        W = [(-.38, .30, 2.06, .05), (-.16, .39, 2.01, .23), (.18, .41, 1.87, .27), (.52, .32, 1.70, .20), (.84, .19, 1.55, .12)]
        o.loft("Bassin", "aile", [[(s * (x - .07), y, z), (s * (x + .02), y, z + h * .75), (s * (x + .06), y, z - h * .1), (s * (x + .02), y, z - h),
                                   (s * (x - .07), y, z - h * .5)] for y, x, z, h in W])
        o.tube("Bassin", "noir", [((s * .19, .78, 1.54), .10), ((s * .10, 1.08, 1.38), .065), ((s * .03, 1.36, 1.20), 0)], 5, .55)
        # tache noire d'épaule
        o.tube("Bassin", "noir", [((s * .33, -.34, 1.96), 0), ((s * .385, -.22, 1.91), .085), ((s * .425, -.06, 1.83), .05), ((s * .41, .12, 1.74), 0)], 5, .35)
    # cou en S, fin ; raie noire devant
    cou = [((0, -.38, 1.94), .19), ((0, -.60, 2.14), .135), ((0, -.66, 2.34), .105), ((0, -.54, 2.54), .09), ((0, -.40, 2.72), .085),
           ((0, -.40, 2.90), .09), ((0, -.50, 3.04), .10)]
    o.tube("Cou", "blanc", cou, 9)
    devant = [((0, p[1] - r * .93, p[2] - .01), .028) for p, r in cou[1:5]]
    o.tube("Cou", "noir", devant + [((0, -.51, 2.84), 0)], 4, 1.2)
    # plumes du jabot
    for x, z in ((-.09, 1.62), (0, 1.54), (.09, 1.62)):
        o.tube("Cou", "blanc", [((x * .6, -.56, 2.06), .07), ((x, -.66, 1.86), .045), ((x, -.62, z), 0)], 4, .8)
    # tête, bec en dague, sourcil noir et deux plumes en aigrette
    o.tube("Tete", "blanc", [((0, -.36, 3.08), 0), ((0, -.42, 3.08), .11), ((0, -.56, 3.09), .155), ((0, -.72, 3.06), .115), ((0, -.80, 3.04), .075)], 9, .9)
    o.tube("Tete", "bec", [((0, -.77, 3.045), .08), ((0, -1.02, 3.01), .055), ((0, -1.46, 2.935), 0)], 6, .75)
    for s in (-1, 1):
        sangle(o, "noir", [(s * .09, -.76, 3.11), (s * .147, -.62, 3.165), (s * .14, -.48, 3.17), (s * .085, -.36, 3.14)], .065, .03, (0, 0, 1), "Tete")
        o.tube("Tete", "oeil", [((s * .11, -.70, 3.085), 0), ((s * .145, -.70, 3.085), .038), ((s * .165, -.70, 3.085), 0)], 6)
        o.tube("Tete", "noir", [((s * .10, -.45, 3.17), .035), ((s * .10, -.16, 3.14), .022), ((s * .08, .12, 2.98), 0)], 4)
    for c, s in (("G", 1), ("D", -1)):
        h, g, p = (Vector(PIVOTS[a + c]) for a in ("Hanche", "Genou", "Pied"))
        o.tube("Hanche" + c, "blanc", [(h + Vector((0, -.02, .12)), .12), (h.lerp(g, .28), .10), (h.lerp(g, .55), .05)], 6)
        o.tube("Hanche" + c, "patte", [(h.lerp(g, .5), .048), (g, .056)], 5)
        o.tube("Genou" + c, "patte", [(g + Vector((0, .01, .04)), .07), (g.lerp(p, .14), .05), (g.lerp(p, .9), .045), (p, .06)], 5)
        # trois doigts devant, un derrière
        for dx, dy in ((-.21, -.34), (0, -.46), (.21, -.34), (.02 * s, .27)):
            o.tube("Pied" + c, "patte", [((p.x, p.y, .085), .046), ((p.x + dx * .55, p.y + dy * .55, .035), .03), ((p.x + dx, p.y + dy, .012), 0)], 4)


# ------------------------------------------------------------------------------------------------ sac
def sac(o):
    A = "Racine"
    # corps : un peu plus large en bas, épaules arrondies ; dos du joueur à y = +0,5
    o.loft(A, "cuir", [pave(0, y, z, w, d, 10) for y, z, w, d in
                       ((.82, -.82, 1.18, .48), (.86, -.70, 1.46, .68), (.87, -.30, 1.46, .72), (.84, .20, 1.36, .66), (.80, .48, 1.22, .54), (.76, .58, 1.00, .36))])
    o.loft(A, "fonce", [pave(0, .85, z, w, .74, 10) for z, w in ((-.66, 1.49), (-.50, 1.50))])
    # rabat : une peau épaisse qui passe du dessus à la face arrière
    prof = [(.54, .56), (.76, .66), (1.02, .62), (1.18, .50), (1.27, .28), (1.285, .06)]
    larg = [1.06, 1.30, 1.40, 1.42, 1.38, 1.14]
    o.loft(A, "fonce", [[(-w / 2, y, z), (-w * .3, y + .035, z + .02), (w * .3, y + .035, z + .02), (w / 2, y, z),
                         (w * .44, y - .09, z - .05), (-w * .44, y - .09, z - .05)] for (y, z), w in zip(prof, larg)])
    # poche et son petit rabat
    o.loft(A, "cuir", [pave(0, y, z, w, d, 8) for y, z, w, d in ((1.25, -.68, .66, .12), (1.28, -.60, .86, .24), (1.28, -.26, .88, .24), (1.26, -.14, .80, .18))])
    o.loft(A, "fonce", [pave(0, 1.29, z, w, d, 8) for z, w, d in ((-.28, .94, .30), (-.16, .94, .30), (-.10, .74, .20))])
    for x in (-.40, .40):
        sangle(o, "fonce", [(x, 1.22, .42), (x, 1.335, .22), (x, 1.315, -.06), (x, 1.22, -.40), (x, 1.17, -.66)], .13, .05)
        o.loft(A, "laiton", [pave(x, 1.355, .09 + e, .23, .06, 4, .2) for e in (-.09, .09)])
    o.loft(A, "laiton", [pave(0, 1.43, z, .15, .07, 4, .2) for z in (-.26, -.13)])
    # couverture roulée sur le dessus, deux liens ; on voit la spirale aux bouts
    o.tube(A, "rouge", [((x, .84, .83), r) for x, r in ((-.90, .17), (-.84, .24), (.84, .24), (.90, .17))], 8)
    for s in (-1, 1):
        o.tube(A, "toile", [((s * .895, .84, .83), .12), ((s * .93, .84, .83), .10)], 6)
        o.tube(A, "fonce", [((x, .84, .83), .262) for x in (s * .48 - .06, s * .48 + .06)], 8)
    # bretelles : par-dessus l'épaule, sur la poitrine, puis sous le bras jusqu'au bas du sac
    for s in (-1, 1):
        sangle(o, "cuir", [(s * .48, .62, .55), (s * .58, .00, .875), (s * .60, -.45, .85), (s * .62, -.565, .66),
                           (s * .66, -.575, .15), (s * .76, -.565, -.34), (s * .92, -.45, -.50), (s * 1.035, .00, -.60), (s * .62, .66, -.66)], .22, .07)
        o.loft(A, "laiton", [pave(s * .655, -.625, z, .28, .05, 4, .2) for z in (.06, .22)])
    # lanière de poitrine
    sangle(o, "fonce", [(-.60, -.60, .28), (0, -.63, .26), (.60, -.60, .28)], .09, .04, (0, 0, 1))


CONSTRUIRE = dict(faune_heron_debout=heron, sac_dos=sac)


# ------------------------------------------------------------------------------------------------ export
def lineaire(c):
    return [((v / 255) / 12.92 if v <= 10 else (((v / 255) + .055) / 1.055) ** 2.4) for v in c]


def construire(id, dx=0.0):
    o = Objet()
    CONSTRUIRE[id](o)
    objs, pieces = [], {}
    for (art, role), bm in o.g.items():
        nom = "Monstre_%s__%s__%s" % (id, art, role)
        me = bpy.data.meshes.new(nom)
        bmesh.ops.triangulate(bm, faces=bm.faces[:])
        xs, ys, zs = zip(*(v.co for v in bm.verts))
        centre = [round((max(c) + min(c)) / 2, 3) for c in (xs, ys, zs)]
        bmesh.ops.translate(bm, verts=bm.verts, vec=(dx, 0, 0))
        bm.to_mesh(me)
        pieces[(art, role)] = dict(nom=nom, centre=centre, tris=len(me.polygons),
                                   min=[round(min(c), 3) for c in (xs, ys, zs)], max=[round(max(c), 3) for c in (xs, ys, zs)])
        bm.free()
        mat = bpy.data.materials.new(id + "_" + role)
        mat.use_nodes = True
        b = mat.node_tree.nodes["Principled BSDF"]
        b.inputs["Base Color"].default_value = (*lineaire(COULEURS[id][role]), 1)
        b.inputs["Roughness"].default_value = .85
        me.materials.append(mat)
        ob = bpy.data.objects.new(nom, me)
        bpy.context.scene.collection.objects.link(ob)
        objs.append(ob)
    return objs, pieces


def lua(v):
    if isinstance(v, dict):
        return "{ " + ", ".join("%s = %s" % (k, lua(x)) for k, x in v.items()) + " }"
    if isinstance(v, (list, tuple)):
        return "{ " + ", ".join(lua(x) for x in v) + " }"
    return '"%s"' % v if isinstance(v, str) else repr(round(v, 3))


def installateur(donnees):
    """Copie de tools/studio/installer_faune.luau (même contrat) avec nos données ; le sac va dans ObjetsTenus."""
    t = open(os.path.join(RACINE, "tools", "studio", "installer_faune.luau"), encoding="utf-8").read()

    def remplacer(a, b, neuf):
        nonlocal t
        i, j = t.index(a), t.index(b)
        t = t[:i] + neuf + t[j:]

    def un(a, b):
        nonlocal t
        assert t.count(a) >= 1, a
        t = t.replace(a, b)

    entete = """-- Installe le héron debout (ReplicatedStorage.MonsterVisuals.faune_heron_debout) et le sac de dos
-- (ReplicatedStorage.ObjetsTenus.sac_dos). ÉCRIT par art/blender/petits_objets/petits_objets.py d'après installer_faune.luau.
-- Avant : envoyer art/export/petits_objets/petits_objets.glb (3D Importer), laisser le modèle dans Workspace ou
-- ServerStorage, ou noter son numéro dans ASSET. Puis lancer ce script en Edit. Relançable.
local ASSET = "" -- à envoyer

"""
    remplacer("-- Installe les animaux", "local InsertService", entete)
    remplacer("-- >>> donnees", "-- <<< fin des donnees", "local ESPECES: { [string]: any } = {\n" +
              "".join("\t%s = %s,\n" % (k, lua(v)) for k, v in donnees.items()) + "}\n")
    remplacer("local FICHIER_IDS", "local IMPORT", "")
    un('"_FauneImport"', '"_PetitsObjetsImport"')
    a = t.index('\tlocal module = ReplicatedStorage:FindFirstChild("Shared")')
    b = t.index("\tlocal dossier = ServerStorage:FindFirstChild(IMPORT)")
    t = t[:a] + '\tif ASSET == "" then\n\t\treturn nil\n\tend\n\tlocal ids = { petits_objets = ASSET }\n' + t[b:]
    remplacer("do\n\tlocal q = {}", "local function point(", """do
	local b = {}
	chaine(b, "Racine", { "Bassin", "Poitrine", "Cou", "Tete" })
	for _, cote in { "G", "D" } do
		chaine(b, "Bassin", { "Hanche" .. cote, "Genou" .. cote, "Pied" .. cote })
	end
	SQUELETTES.Bipede = b
	SQUELETTES.Objet = {}
end

""")
    un("mesh.Material = Enum.Material.Plastic",
       "mesh.Material = if rig.matieres then (Enum.Material :: any)[rig.matieres[role]] else Enum.Material.Plastic")
    un("if archive:FindFirstChild(ancien.Name) then", "if archive:FindFirstChild(ancien.Name) then")
    un("\tlocal ancien = visuels:FindFirstChild(id)\n", """	if rig.morpho == "Objet" then
		visuels = ReplicatedStorage:FindFirstChild("ObjetsTenus")
		if not visuels then
			visuels = Instance.new("Folder")
			visuels.Name = "ObjetsTenus"
			visuels.Parent = ReplicatedStorage
		end
		modele.WorldPivot = modele.PrimaryPart.CFrame
	end
	local ancien = visuels:FindFirstChild(id)
""")
    un('"Faune installee"', '"Petits objets installes"')
    un('"Faune : %d installees (%d especes connues, %d lots charges)"', '"Petits objets : %d installes (%d connus, %d lots charges)"')
    with open(os.path.join(SORTIE, "installer_petits_objets.luau"), "w", encoding="utf-8") as f:
        f.write(t)


def exporter():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    os.makedirs(SORTIE, exist_ok=True)
    manifeste, donnees = [], {}
    for id in CONSTRUIRE:
        objs, pieces = construire(id, DX[id])
        tris = sum(p["tris"] for p in pieces.values())
        mn = [min(p["min"][i] for p in pieces.values()) for i in range(3)]
        mx = [max(p["max"][i] for p in pieces.values()) for i in range(3)]
        roles = sorted({r for _, r in pieces})
        heros = id == "faune_heron_debout"
        pivots = {a: list(p) for a, p in PIVOTS.items()} if heros else {"Racine": [0, 0, 0]}
        d = dict(morpho="Bipede" if heros else "Objet", dx=DX[id], h=round(mx[2] - mn[2], 3), p=pivots,
                 c={r: list(COULEURS[id][r]) for r in roles}, m={})
        for (art, role), p in pieces.items():
            d["m"].setdefault(art, {})[role] = p["centre"]
        if not heros:
            d["matieres"] = {r: MATIERES[r] for r in roles}
        donnees[id] = d
        manifeste.append(dict(nom=id, fichier="petits_objets.glb", triangles=tris, taille=[round(mx[i] - mn[i], 3) for i in range(3)],
                              emprise=dict(min=mn, max=mx), dx=DX[id], pivots=pivots, pieces=[p["nom"] for p in pieces.values()],
                              asset="à envoyer"))
        print("MODELE", id, tris, "triangles", len(pieces), "maillages", manifeste[-1]["taille"])
    bpy.ops.export_scene.gltf(filepath=os.path.join(SORTIE, "petits_objets.glb"), export_format="GLB", export_yup=True,
                              export_texcoords=False, export_animations=False)
    with open(os.path.join(SORTIE, "manifeste.json"), "w", encoding="utf-8") as f:
        json.dump(dict(version=1, repere="Blender Z haut, avant -Y ; jeu (-x, z, y). Héron : origine au sol. Sac : centre de UpperTorso.",
                       modeles=manifeste), f, indent=1, ensure_ascii=False)
    installateur(donnees)


# ------------------------------------------------------------------------------------------------ vues (depuis le GLB ré-importé)
def boite_monde(o_id, dims, centre, rgb, rz=0.0):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1)
    bmesh.ops.scale(bm, vec=dims, verts=bm.verts)
    bmesh.ops.bevel(bm, geom=bm.edges[:], offset=.06, segments=1, affect="EDGES")
    me = bpy.data.meshes.new(o_id)
    bm.to_mesh(me)
    bm.free()
    mat = bpy.data.materials.new(o_id)
    mat.use_nodes = True
    mat.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (*lineaire(rgb), 1)
    me.materials.append(mat)
    ob = bpy.data.objects.new(o_id, me)
    ob.location = centre
    bpy.context.scene.collection.objects.link(ob)
    return ob


def mannequin():
    """Corps R15 en blocs, centre de UpperTorso à l'origine."""
    for nom, d, c, rgb in (("torse", (2, 1, 1.6), (0, 0, 0), (74, 112, 150)), ("bassin", (2, 1, .4), (0, 0, -1.0), (104, 80, 60)),
                           ("tete", (1.2, 1.2, 1.2), (0, 0, 1.45), (224, 182, 140)), ("cheveux", (1.28, 1.28, .4), (0, .02, 2.0), (70, 52, 46))):
        boite_monde(nom, d, c, rgb)
    for s in (-1, 1):
        boite_monde("bras", (1, 1, 2), (1.5 * s, 0, -.2), (224, 182, 140))
        boite_monde("jambe", (1, 1, 2), (.5 * s, 0, -2.2), (104, 80, 60))


def planche():
    import numpy as np
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    bpy.ops.import_scene.gltf(filepath=os.path.join(SORTIE, "petits_objets.glb"))
    heron_objs = [o for o in sc.objects if o.type == "MESH" and "heron" in o.name]
    sac_objs = [o for o in sc.objects if o.type == "MESH" and "sac_dos" in o.name]
    for o in sac_objs:
        o.location.x -= DX["sac_dos"]
    avant = set(sc.objects)
    mannequin()
    corps = [o for o in sc.objects if o not in avant]
    sol = boite_monde("sol", (60, 60, .2), (0, 0, -3.3), (132, 150, 104))
    sc.render.engine = "CYCLES"
    sc.cycles.samples = 16
    sc.render.threads_mode, sc.render.threads = "FIXED", 2
    sc.view_settings.view_transform = "Standard"
    w = bpy.data.worlds.new("w")
    sc.world = w
    w.use_nodes = True
    w.node_tree.nodes["Background"].inputs[0].default_value = (.55, .65, .8, 1)
    w.node_tree.nodes["Background"].inputs[1].default_value = .75
    sun = bpy.data.objects.new("s", bpy.data.lights.new("s", "SUN"))
    sun.data.energy = 3.0
    sun.data.angle = .1
    sc.collection.objects.link(sun)
    cam = bpy.data.objects.new("c", bpy.data.cameras.new("c"))
    sc.collection.objects.link(cam)
    sc.camera = cam

    def voir(cible, azimut, haut, dist, res, focale=50):
        a, h = math.radians(azimut), math.radians(haut)
        d = Vector((math.sin(a) * math.cos(h), -math.cos(a) * math.cos(h), math.sin(h)))
        cam.location = Vector(cible) + d * dist
        cam.rotation_euler = d.to_track_quat("Z", "Y").to_euler()
        cam.data.lens = focale
        sun.rotation_euler = (math.radians(50), 0, math.radians(azimut - 35))
        sc.render.resolution_x, sc.render.resolution_y = res
        sc.render.filepath = os.path.join(os.environ.get("TMPDIR", "/tmp"), "po.png")
        bpy.ops.render.render(write_still=True)
        im = bpy.data.images.load(sc.render.filepath, check_existing=False)
        px = np.array(im.pixels[:], dtype=np.float32).reshape(res[1], res[0], 4)
        bpy.data.images.remove(im)
        return px

    def montrer(liste):
        for o in heron_objs + sac_objs + corps:
            o.hide_render = o not in liste

    cases = []
    montrer(heron_objs)
    sol.location.z = -.1
    for az in (90, 30, 150):
        cases.append(voir((0, 0, 1.65), az, 8, 7.6, (420, 460)))
    montrer(sac_objs + corps)
    sol.location.z = -3.3
    for az in (180, 110, 25):
        cases.append(voir((0, .2, -.35), az, 14, 10.5, (420, 460)))
    # à 15 studs, comme sur un téléphone (champ de vision de Roblox : 70 degrés)
    montrer(heron_objs)
    sol.location.z = -.1
    loin_h = voir((0, 0, 1.8), 70, 18, 15, (630, 300), 25.7)
    montrer(sac_objs + corps)
    sol.location.z = -3.3
    loin_s = voir((0, 0, -.5), 155, 18, 15, (630, 300), 25.7)
    rangs = [np.concatenate(cases[:3], 1), np.concatenate(cases[3:], 1), np.concatenate([loin_h, loin_s], 1)]
    tout = np.concatenate(rangs[::-1], 0)
    out = bpy.data.images.new("planche", tout.shape[1], tout.shape[0], alpha=True)
    out.pixels = tout.ravel().tolist()
    out.filepath_raw = os.path.join(SORTIE, "planche.png")
    out.file_format = "PNG"
    out.save()


if __name__ == "__main__":
    planche() if "--planche" in ARGS else exporter()
