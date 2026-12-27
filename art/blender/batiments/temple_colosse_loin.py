"""Temple-Colosse : version lointaine pour le continent (un seul GLB, 60 000 triangles au plus)."""
import os

from temple_colosse_dehors import *  # noqa: F401,F403
import temple_colosse_plan as plan

# pièces reprises telles quelles (puis allégées) ; le reste est remplacé par des volumes
PRISES = ("peau_", "porte_tablier", "terrasses", "main_escalier", "main_place", "voliere_cage", "voliere_sol", "jardin_epaule", "arbre_epaule", "passerelle_")
FAMILLE = {"Peau": "Peau", "PeauB": "Peau", "Mousse": "Feuille", "Feuille": "Feuille", "FeuilleB": "Feuille", "Bronze": "Bronze", "Poli": "Bronze",
           "Racine": "Racine", "Bois": "Racine", "Eau": "Eau", "Cascade": "Eau"}
BUDGET = {"Peau": 17400, "PeauO": 17400, "Bronze": 8000, "Pierre": 7000, "Racine": 3000, "Eau": 200}


def faire():
    """À appeler après construire(). Rend (objets, triangles)."""
    lots = {}
    for nom, x, y, z, rot, e in bat.placements:
        if not nom.startswith(PRISES):
            continue
        M_ = np.array(Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.radians(rot), 4, "Z") @ Matrix.Scale(e, 4))
        for cle, me, _ in bat._meshes[nom]:
            base = cle.split("_")[0]
            f = FAMILLE.get(base, "Pierre")
            if base == "Flamme" or (f == "Feuille" and not nom.startswith("peau_")):
                continue
            V = np.empty(len(me.vertices) * 3)
            me.vertices.foreach_get("co", V)
            V = V.reshape(-1, 3) @ M_[:3, :3].T + M_[:3, 3]
            lots.setdefault(f, []).append(Maille(V, [tuple(p.vertices) for p in me.polygons]))
    tout = lots.pop("Peau")                               # deux moitiés : 20 000 triangles au plus par MeshPart
    lots["Peau"] = [m for m in tout if m.V[:, 0].mean() < -40]
    lots["PeauO"] = [m for m in tout if m.V[:, 0].mean() >= -40]
    ajout = {}
    for s in plan.SALLES.values():
        x0, x1, y0, y1 = plan.rectangle(s["cle"])
        z, h = s["z"], s["h"]
        if z < 0:
            continue
        if s["ouvert"]:
            ajout.setdefault("Pierre", []).append(bloc(x0, x1, y0, y1, z - 6, z + .5, 0))
            continue
        ajout.setdefault("Pierre", []).append(bloc(x0, x1, y0, y1, 0 if z == plan.BAS else z, z + h, 0))
        ajout.setdefault("Feuille", []).append(bloc(x0 + 6, x1 - 6, y0 + 6, y1 - 6, z + h, z + h + 4, 3))
        if h >= 64:
            ajout.setdefault("Claire", []).append(bloc(x0 - 3, x1 + 3, y0 - 3, y1 + 3, z + h - 6, z + h - 1, 0))
    r = alea("loin")
    for i in range(11):                                   # la couronne de l'arbre de l'épaule
        a = i * 2.399
        d = (40 + 62 * r.random()) if i else 0
        p = (352 + d * math.cos(a), 391 + d * math.sin(a), plan.JARDIN + 170 + r.uniform(-20, 46) - d * .25)
        q = pierre(r, (100, 100, 55), 2, .3)
        q.V += np.array(p) - (0, 0, 20)
        ajout.setdefault("Feuille", []).append(q)
    for x0, x1, y0, y1, n in ((-470, -330, -1190, -730, 8), (330, 470, -1190, -730, 8), (-630, -490, -470, 150, 8), (490, 630, -470, 150, 8),
                              (-1180, -660, -520, -120, 6), (660, 1180, -1180, -880, 5), (-1180, -700, -1180, -700, 8)):
        for i in range(n):
            x, y, h = r.uniform(x0, x1), r.uniform(y0, y1), r.uniform(45, 80)
            q = pierre(r, (h * .8, h * .8, h * .45), 1, .3)
            q.V += (x, y, h * .7)
            ajout.setdefault("Feuille", []).append(q)
            ajout.setdefault("Racine", []).append(tube([(x, y, 0), (x, y, h * .8)], 4, 4))
    ajout.setdefault("Eau", []).append(bloc(-474, 474, -712, -84, 0, 2, 0))
    ajout["Dalles"] = [bloc(-84, 84, -1200, -712, -2, .5, 0)]

    def objet(nom, mailles, mat, budget=None):
        V, F, n = [], [], 0
        for m in mailles:
            V.append(m.V)
            F += [tuple(i + n for i in f) for f in m.F]
            n += len(m.V)
        me = bpy.data.meshes.new(nom)
        me.from_pydata(np.concatenate(V).tolist(), [], F)
        me.materials.append(bat._materiau_blender(mat))
        o = bpy.data.objects.new(nom, me)
        bpy.context.scene.collection.objects.link(o)
        tri = sum(len(p.vertices) - 2 for p in me.polygons)
        if budget and tri > budget:
            m = o.modifiers.new("d", "DECIMATE")
            m.ratio = budget / tri
            bpy.context.view_layer.objects.active = o
            o.select_set(True)
            bpy.ops.object.modifier_apply(modifier=m.name)
            o.select_set(False)
        return o
    teinte = {"Peau": "Peau", "PeauO": "Peau", "Bronze": "Bronze", "Pierre": "Verte", "Racine": "Racine", "Eau": "Eau", "Feuille": "Mousse"}
    objs = [objet(f"loin_{f}", l, teinte[f], BUDGET.get(f)) for f, l in lots.items()]
    objs += [objet(f"loin_b_{f}", l, teinte.get(f, f)) for f, l in ajout.items()]
    for o in objs:                                        # 20 000 triangles au plus par MeshPart
        o.data.calc_loop_triangles()
    return objs, {o.name: len(o.data.loop_triangles) for o in objs}


def exporter():
    objs, tri = faire()
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(bat.export, "temple_colosse_loin.glb"), export_format="GLB", use_selection=True,
                              export_animations=False, export_texcoords=False, export_yup=True, export_image_format="NONE")
    print("LOIN", sum(tri.values()), "triangles", tri)
    for o in objs:
        bpy.data.objects.remove(o)


def vue(nom="loin_leger"):
    """Rend la version lointaine seule."""
    objs, tri = faire()
    print("LOIN", sum(tri.values()), "triangles", tri)
    gardes = bat.placements
    bat.placements = []
    cols = [c for c in bpy.context.scene.collection.children if c.name.startswith("Secteur_")]
    for c in cols:
        bpy.context.scene.collection.children.unlink(c)
    bat.rendre(f"{nom}.png", (-1800, -2000, 850), (0, 200, 480), 32, (1280, 720), 12, soleil=3, ambiance=.8, lumieres=0)
    bat.placements = gardes
    for c in cols:
        bpy.context.scene.collection.children.link(c)
    for o in objs:
        bpy.data.objects.remove(o)
