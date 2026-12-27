"""Kit du domaine val_daube_champs : modèle avec cartes de feuillage, export, manifeste, rendus.

1 unité = 1 stud, Z haut, façade vers -Y. On modélise avec le sol à z = 0 et la partie enterrée en dessous (jusqu'à -3) ;
à l'export tout remonte pour que la base soit à z = 0 et le manifeste note `niveau_sol`.
S'appuie sur val_daube_nature_socle / _batir (importés, jamais modifiés).
"""
import json
import math
import os
import sys

ICI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, ICI)
import val_daube_nature_socle as S  # noqa: E402
from val_daube_nature_batir import *  # noqa: E402,F401,F403

DOMAINE = "val_daube_champs"
SORTIE = os.path.join(S.ART, "export", "carte", DOMAINE)
BROUILLON = "/tmp/claude-0/s/466780341681/scratchpad/val_daube_champs"
S.SORTIE = SORTIE
S.TEXTURES = os.path.join(BROUILLON, "tex")  # liens vers les textures des bâtiments et du village (lecture seule)
S.textures.TEXTURES.update({"poutre": ("Wood", 7, 1.7), "terre": ("Ground", 18, 3.5), "chaume": ("Grass", 9, 7.0)})
RAMEAUX = os.path.join(S.ART, "export", "vegetation", "rameaux.png")
CULTURES = os.path.join(SORTIE, "textures", "cultures.png")
POTAGER = os.path.join(SORTIE, "textures", "potager.png")
FOND = 3.0  # profondeur enterrée

# pièce : (couleur, matière Roblox, texture)
MATS = {
    "Stone": ((170, 160, 142), "Limestone", "pierre_lisse"),
    "StoneB": ((140, 131, 114), "Limestone", "pierre_lisse"),
    "Moss": ((100, 116, 60), "Grass", None),
    "Wood": ((136, 108, 80), "Wood", "poutre"),
    "WoodB": ((200, 164, 114), "Wood", "bois"),
    "Trim": ((72, 68, 64), "Metal", "metal_martele"),
    "Earth": ((112, 86, 60), "Ground", "terre"),
    "Straw": ((214, 178, 100), "Grass", "chaume"),
    "Rope": ((150, 118, 76), "Fabric", None),
    "Canvas": ((192, 178, 142), "Fabric", None),
    "Cloth": ((136, 70, 56), "Fabric", None),
    "ClothB": ((78, 96, 112), "Fabric", None),
    "Water": ((86, 128, 140), "Glass", None),
    "Legume": ((150, 180, 122), "SmoothPlastic", None),
    "Grape": ((106, 62, 108), "SmoothPlastic", None),
    "Fleur_grappe": ((128, 74, 146), "SmoothPlastic", None),
    "Foliage": ((106, 140, 62), "Grass", None),
    "Foliage_B": ((158, 188, 76), "Grass", None),
    "Fleur": ((255, 253, 242), "Grass", None),
    "Herbe": ((242, 204, 104), "Grass", None),
    "Herbe_B": ((226, 178, 80), "Grass", None),
}


def tour(profil, n=16, module=None):
    """Comme le socle ; un profil fermé (dernier point = premier) donne un anneau étanche, sans couture ouverte."""
    if len(profil) < 4 or tuple(profil[0]) != tuple(profil[-1]):
        return S.tour(profil, n, module)
    pr = profil[:-1]
    t = np.arange(n) * TAU / n
    V = [(r * math.cos(a), r * math.sin(a), z) for r, z in pr for a in t]
    k = len(pr)
    F = [(j * n + i, j * n + (i + 1) % n, ((j + 1) % k) * n + (i + 1) % n, ((j + 1) % k) * n + i) for j in range(k) for i in range(n)]
    return Maille(V, F)


def lame(l, w, pli=0.25, courbe=0.3, ep=0.035):
    """Feuille en deux faces décalées (deux faces confondues seraient fusionnées à l'export)."""
    m = feuille(l, w, pli, courbe)
    F = m.F[:len(m.F) // 2]
    n = len(m.V)
    bord = {(a, b) for f in F for a, b in zip(f, f[1:] + f[:1])}
    cotes = [(b, a, a + n, b + n) for a, b in bord if (b, a) not in bord]
    G = F + [tuple(i + n for i in f[::-1]) for f in F] + cotes
    return Maille(np.concatenate([m.V, m.V - np.array((0, 0, ep))]), G)


class Modele(S.Modele):
    def __init__(self, nom):
        super().__init__(nom, dict(MATS), 38)
        self.cartes = {}  # piece -> {"atlas": chemin, "q": [(4 points, 4 uv, normale)]}
        self.collisions, self.raccords = [], []

    def carte(self, piece, atlas, case, grille, base, x, y, L, H, normale=None, miroir=False):
        """Carte d'une case d'atlas : pied au milieu en `base`, largeur L selon x, hauteur H selon y (vecteurs unité)."""
        base, x, y = Vector(base), Vector(x).normalized(), Vector(y).normalized()
        col, lig = case % grille, case // grille
        pas, m = 1 / grille, 0.003
        u0, u1 = col * pas + m, (col + 1) * pas - m
        v0, v1 = 1 - (lig + 1) * pas + m, 1 - lig * pas - m
        if miroir:
            u0, u1 = u1, u0
        P = [base - x * L / 2, base + x * L / 2, base + x * L / 2 + y * H, base - x * L / 2 + y * H]
        n = Vector(normale) if normale else x.cross(y)
        c = self.cartes.setdefault(piece, {"atlas": atlas, "q": []})
        c["q"].append((P, [(u0, v0), (u1, v0), (u1, v1), (u0, v1)], n.normalized()))

    def quad(self, piece, atlas, case, grille, P, st, normale):
        """Quadrilatère quelconque d'une carte pliée : st = (s, t) des quatre coins dans la case (t = 0 au pied)."""
        col, lig = case % grille, case // grille
        pas, m = 1 / grille, 0.003
        uv = [(col * pas + m + s * (pas - 2 * m), 1 - (lig + 1) * pas + m + t * (pas - 2 * m)) for s, t in st]
        c = self.cartes.setdefault(piece, {"atlas": atlas, "q": []})
        n = [Vector(v).normalized() for v in normale] if isinstance(normale, list) else Vector(normale).normalized()
        c["q"].append(([Vector(p) for p in P], uv, n))

    def boite_col(self, x0, x1, y0, y1, z0, z1):
        self.collisions.append(dict(centre=[round((x0 + x1) / 2, 2), round((y0 + y1) / 2, 2), round((z0 + z1) / 2, 2)],
                                    taille=[round(x1 - x0, 2), round(y1 - y0, 2), round(z1 - z0, 2)], rot_z=0))

    def raccord(self, x, y, dx, dy):
        self.raccords.append(dict(position=[x, y, 0.0], direction=[dx, dy, 0]))

    def bornes(self):
        V = [m.V for l in self.g.values() for m in l]
        V += [np.array(P) for c in self.cartes.values() for P, _, _ in c["q"]]
        V = np.concatenate(V)
        return V.min(0), V.max(0)


def objets_cartes(racine, M, dz):
    """Cartes à deux faces (Roblox ne dessine pas l'envers) ; normales arrondies venues de la forme du bouquet."""
    tri = {}
    for piece, c in M.cartes.items():
        V, F, UV, N = [], [], [], []
        for P, uv, n in c["q"]:
            for sens in ((0, 1, 2, 3), (0, 3, 2, 1)):  # même diagonale des deux côtés, même sur une carte vrillée
                k = len(V)
                V += [(P[i][0], P[i][1], P[i][2] + dz) for i in sens]
                UV += [uv[i] for i in sens]
                N += [tuple(n[i]) for i in sens] if isinstance(n, list) else [tuple(n)] * 4
                F.append((k, k + 1, k + 2, k + 3))
        me = bpy.data.meshes.new(piece)
        me.from_pydata(V, [], F)
        lay = me.uv_layers.new(name="UVMap")
        for p in me.polygons:
            for li in p.loop_indices:
                lay.data[li].uv = UV[me.loops[li].vertex_index]
        me.shade_smooth()
        me.normals_split_custom_set_from_vertices(N)
        mat = bpy.data.materials.get(piece) or bpy.data.materials.new(piece)
        me.materials.append(mat)
        o = bpy.data.objects.new(piece, me)
        bpy.context.scene.collection.objects.link(o)
        o.parent = racine
        tri[piece] = 2 * len(F)
    return tri


def ecrire(M, chemin):
    """Écrit le GLB (sol remonté à z = FOND si le modèle est enterré) ; rend les triangles par pièce et le décalage."""
    S.vider()
    bas = float(M.bornes()[0][2])
    dz = -bas
    for l in M.g.values():
        for m in l:
            if not getattr(m, "_monte", False):
                m.V[:, 2] += dz
                m._monte = True
    M.info["niveau_sol"] = round(dz, 2)
    racine, tri = M.objets(1.0)
    tri.update(objets_cartes(racine, M, dz))
    assert len(tri) <= 8, f"{M.nom} : {len(tri)} pièces"
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=chemin, export_format="GLB", use_selection=True, export_yup=True,
                              export_texcoords=True, export_animations=False, export_image_format="NONE")
    tri["total"] = sum(tri.values())
    return tri, dz


def exporter(nom, construire, lot, notes="", lods=(0,), porte=None, **extra):
    """construire(lod) -> Modele. Écrit <nom>.glb et la fiche du manifeste (pas de LOD : Studio utilise SLIM)."""
    os.makedirs(SORTIE, exist_ok=True)
    f = dict(nom=nom, lot=lot, fichier=f"{nom}.glb")
    for lod in lods:
        M = construire(lod)
        suf = ("", "_LOD1", "_LOD2")[lod]
        a, b = M.bornes()
        tri, dz = ecrire(M, os.path.join(SORTIE, f"{nom}{suf}.glb"))
        f["triangles" + suf.lower()] = tri
        if lod:
            f["lod_fichier" if lod == 1 else "lod2_fichier"] = f"{nom}{suf}.glb"
            continue
        f["niveau_sol"] = round(dz, 2)
        f["taille"] = [round(float(v), 1) for v in b - a]
        f["emprise"] = {"min": [round(float(a[0]), 2), round(float(a[1]), 2)], "max": [round(float(b[0]), 2), round(float(b[1]), 2)]}
        f["pieces"] = {}
        for p in tri:
            if p == "total":
                continue
            col, mat, tex = M.mats[p]
            d = dict(couleur=list(col), matiere=S.textures.TEXTURES[tex][0] if tex else mat, variante=f"RF_{tex}" if tex else None)
            if p in M.cartes:
                d.update(atlas=os.path.relpath(M.cartes[p]["atlas"], os.path.dirname(S.ART)), alpha=True, cartes=True)
                d["collision"] = False
            f["pieces"][p] = d
        f["collisions"] = [dict(c, centre=[c["centre"][0], c["centre"][1], round(c["centre"][2] + dz, 2)]) for c in M.collisions]
        assert len(f["collisions"]) <= 4, f"{nom} : {len(f['collisions'])} collisions"
        if M.raccords:
            f["raccords"] = [dict(r, position=[r["position"][0], r["position"][1], round(dz, 2)]) for r in M.raccords]
        if M.points:
            f["points"] = {k: [round(float(v[0]), 2), round(float(v[1]), 2), round(float(v[2]) + dz, 2)] for k, v in M.points.items()}
    f["facade"] = "-Y (Blender) ; Roblox = (x, z, -y)"
    if porte:
        f["portes"] = [dict(porte, position=[porte["position"][0], porte["position"][1], f["niveau_sol"]])]
    f["notes"] = notes
    f.update(extra)
    ecrire_fiche(f)
    print(f"EXPORT {nom:26s} {S.tri_txt(f['triangles'])} | {f['taille']}", flush=True)
    return f


def lire_manifeste():
    chemin = os.path.join(SORTIE, "manifeste.json")
    return json.load(open(chemin, encoding="utf-8")) if os.path.exists(chemin) else {}


def ecrire_fiche(f):
    d = lire_manifeste()
    m = {x["nom"]: x for x in d.get("modeles", [])}
    m[f["nom"]] = f
    d = dict(domaine=DOMAINE, angles="degres",
             unite="1 unité = 1 stud, Z haut dans Blender (GLB : Y haut) ; origine au centre du module, base à z = 0",
             champs=dict(niveau_sol="hauteur, dans le modèle, où doit tomber le sol du terrain : tout ce qui est dessous est enterré",
                         collisions="boîtes invisibles : centre, taille, rot_z en degrés (repère Blender ; Roblox = (x, z, -y))",
                         raccords="bouts qui se raccordent : position et direction sortante ; poser deux modules raccord contre raccord",
                         atlas="pièce de cartes : SurfaceAppearance ou TextureID avec cette image (gris + alpha, teinte = couleur), déjà à deux faces",
                         variante="MaterialVariant RF_ (textures des bâtiments et du village)"),
             modeles=[m[k] for k in sorted(m)])
    with open(os.path.join(SORTIE, "manifeste.json"), "w", encoding="utf-8", newline="\n") as h:
        json.dump(d, h, ensure_ascii=False, indent=1)


# ------------------------------------------------------------------ rendus (depuis les GLB écrits)

def mat_carte(rgb, atlas):
    nom = f"carte_{os.path.basename(atlas)}_{rgb}"
    mat = bpy.data.materials.get(nom)
    if mat:
        return mat
    mat = bpy.data.materials.new(nom)
    mat.use_nodes = True
    n, li = mat.node_tree.nodes, mat.node_tree.links
    b = n["Principled BSDF"]
    b.inputs["Roughness"].default_value = 0.9
    t = n.new("ShaderNodeTexImage")
    t.image = bpy.data.images.load(atlas, check_existing=True)
    mul = n.new("ShaderNodeMix")
    mul.data_type, mul.blend_type = "RGBA", "MULTIPLY"
    mul.inputs["Factor"].default_value = 1
    e = [s for s in mul.inputs if s.type == "RGBA"]
    e[1].default_value = (*[min(1, S.lin(v) * 1.5) for v in rgb], 1)
    li.new(t.outputs["Color"], e[0])
    out = [s for s in mul.outputs if s.type == "RGBA"][0]
    li.new(out, b.inputs["Base Color"])
    li.new(out, b.inputs["Emission Color"])
    b.inputs["Emission Strength"].default_value = 0.18 if min(rgb) > 220 or "cultures" in atlas else 0.12 if "potager" in atlas else 0.0
    seuil = n.new("ShaderNodeMath")
    seuil.operation = "GREATER_THAN"
    seuil.inputs[1].default_value = 0.4
    li.new(t.outputs["Alpha"], seuil.inputs[0])
    li.new(seuil.outputs[0], b.inputs["Alpha"])
    return mat


class Scene:
    def __init__(self):
        S.vider()
        self.fiches = {x["nom"]: x for x in lire_manifeste()["modeles"]}
        self.cache = {}

    def poser(self, nom, x=0.0, y=0.0, rz=0.0, z=0.0, lod=0):
        """Pose un GLB : origine du module en (x, y), sol du module à la hauteur z. rz en degrés."""
        fiche = self.fiches.get(nom) or self.fiches[nom.replace("_porte", "")]
        clef = (nom, lod)
        if clef not in self.cache:
            avant = set(bpy.data.objects)
            bpy.ops.import_scene.gltf(filepath=os.path.join(SORTIE, nom + ("", "_LOD1", "_LOD2")[lod] + ".glb"))
            objs = [o for o in bpy.data.objects if o not in avant]
            mw = [(o, o.matrix_world.copy()) for o in objs if o.type == "MESH"]
            res = []
            for o, m in mw:
                o.data.transform(m)
                p = o.name.split(".")[0]
                info = fiche["pieces"].get(p) or MATS_D(p)
                o.data.materials.clear()
                if info.get("cartes"):
                    mat = mat_carte(tuple(info["couleur"]), os.path.join(os.path.dirname(S.ART), info["atlas"]))
                else:
                    ma, tex = MATS[p][1:]
                    mat = S.matiere(p, tuple(info["couleur"]), ma, tex)
                o.data.materials.append(mat)
                res.append(o.data)
            for o in objs:
                bpy.data.objects.remove(o)
            self.cache[clef] = res
        dz = fiche.get("niveau_sol", 0.0) if not nom.endswith("_porte") else 0.0
        for me in self.cache[clef]:
            o = bpy.data.objects.new(me.name, me)
            bpy.context.scene.collection.objects.link(o)
            o.location = (x, y, z - dz)
            o.rotation_euler = (0, 0, math.radians(rz))

    def joueur(self, x, y, z=0.0):
        for t, p, c in (((1.0, 0.6, 2.0), (-0.0, 0, 1.0), (60, 70, 100)), ((1.8, 0.8, 2.0), (0, 0, 3.0), (190, 70, 60)), ((1.1, 1.1, 1.1), (0, 0, 4.55), (224, 180, 140))):
            self.maille(boite(t, 0.15).place((x + p[0], y + p[1], z + p[2])), c)

    def maille(self, m, rgb):
        me = bpy.data.meshes.new("m")
        me.from_pydata(m.V.tolist(), [], m.F)
        me.materials.append(S.matiere("aide", rgb, "SmoothPlastic", None))
        o = bpy.data.objects.new("m", me)
        bpy.context.scene.collection.objects.link(o)

    def rendre(self, chemin, cam, cible, focale=40, res=(640, 400), sol=True, pente=0.0):
        sc = bpy.context.scene
        if sol:
            R = 600
            m = Maille([(-R, -R, -0.03 - R * pente), (R, -R, -0.03 + R * pente), (R, R, -0.03 + R * pente), (-R, R, -0.03 - R * pente)], [(0, 1, 2, 3)])
            self.maille(m, (100, 128, 60))
        soleil = bpy.data.lights.new("s", "SUN")
        soleil.energy, soleil.color, soleil.angle = 3.6, (1.0, 0.92, 0.80), 0.02
        o = bpy.data.objects.new("s", soleil)
        o.rotation_euler = (math.radians(48), math.radians(12), math.radians(-32))
        sc.collection.objects.link(o)
        w = sc.world
        w.use_nodes = True
        bg = w.node_tree.nodes["Background"]
        bg.inputs[0].default_value, bg.inputs[1].default_value = (0.42, 0.55, 0.78, 1), 0.85
        c = bpy.data.cameras.new("c")
        c.lens, c.clip_end = focale, 3000
        o = bpy.data.objects.new("c", c)
        o.location = cam
        o.rotation_euler = (Vector(cible) - Vector(cam)).to_track_quat("-Z", "Y").to_euler()
        sc.collection.objects.link(o)
        sc.camera = o
        sc.render.engine = "CYCLES"
        sc.cycles.samples, sc.cycles.use_denoising = 20, True
        sc.cycles.transparent_max_bounces = 24
        sc.render.resolution_x, sc.render.resolution_y = res
        sc.view_settings.view_transform = "Standard"
        sc.render.filepath = chemin
        bpy.ops.render.render(write_still=True)


def MATS_D(p):
    return dict(couleur=list(MATS[p][0]))
