"""Exporte les 38 monstres modélisés d'après les fiches (assets_src/monstres/NN_slug/*.blend) en GLB allégés.

Lancement (depuis la racine du dépôt) :
  tools/blender/blender --background --python tools/monstres/export_fiches.py -- [budget_triangles] [NN ...]

Pour chaque monstre :
- ne garde que les maillages de la collection « monster_NN_slug » (ni caméra, ni sol, ni lumière) ;
- applique les transformations, fusionne les pièces par matériau (une pièce Roblox par couleur) ;
- décime pour tenir dans le budget de triangles (2 500 par défaut) ;
- pose le monstre au sol (z minimal à 0) et le centre sur x/y, museau vers -Y (comme les modèles de fiche) ;
- crée un nœud racine « Monstre_<id> » (id = slug sans numéro) ;
- écrit art/export/monstres_fiches/<id>.glb et met à jour art/export/monstres_fiches.json
  (triangles, dimensions en mètres, fichier).

Le script ne touche jamais au dossier des fiches ni aux .blend d'origine.
"""
import bpy, bmesh, sys, json, re, pathlib, math

RACINE = pathlib.Path(bpy.data.filepath or ".").resolve()
ARGV = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
BUDGET = 2500
NUMEROS = []
for a in ARGV:
    if re.fullmatch(r"\d{4,}", a):
        BUDGET = int(a)
    elif re.fullmatch(r"\d{1,2}", a):
        NUMEROS.append(int(a))

DEPOT = pathlib.Path(__file__).resolve().parents[2]
SRC = DEPOT / "assets_src" / "monstres"
SORTIE = DEPOT / "art" / "export" / "monstres_fiches"
MANIFESTE = DEPOT / "art" / "export" / "monstres_fiches.json"


def triangles(objs):
    return sum(sum(max(1, len(p.vertices) - 2) for p in o.data.polygons) for o in objs if o.type == "MESH")


def exporter(dossier: pathlib.Path):
    m = re.fullmatch(r"(\d\d)_(.+)", dossier.name)
    num, slug = m.group(1), m.group(2)
    blends = sorted(dossier.glob("*.blend"))
    if not blends:
        return None
    bpy.ops.wm.open_mainfile(filepath=str(blends[0]))
    coll = bpy.data.collections.get(f"monster_{dossier.name}") or next(
        (c for c in bpy.data.collections if c.name.startswith("monster_")), None
    )
    if coll is None:
        raise RuntimeError(f"{dossier.name} : collection monster_* introuvable")
    meshes = [o for o in coll.all_objects if o.type == "MESH"]
    avant = triangles(meshes)

    # 1. Matérialiser toutes les pièces (modificateurs, parentage) en maillages « monde ».
    deps = bpy.context.evaluated_depsgraph_get()
    nouveaux = []
    for o in meshes:
        ev = o.evaluated_get(deps)
        me = bpy.data.meshes.new_from_object(ev, depsgraph=deps)
        me.transform(o.matrix_world)
        n = bpy.data.objects.new(o.name, me)
        bpy.context.scene.collection.objects.link(n)
        nouveaux.append(n)
    for o in list(bpy.data.objects):
        if o not in nouveaux:
            bpy.data.objects.remove(o, do_unlink=True)

    # 2. Fusion par matériau.
    groupes = {}
    for o in nouveaux:
        mats = [s.material for s in o.material_slots if s.material]
        cle = mats[0].name if mats else "sans_materiau"
        groupes.setdefault(cle, []).append(o)
    pieces = []
    for cle, objs in groupes.items():
        bpy.ops.object.select_all(action="DESELECT")
        for o in objs:
            o.select_set(True)
        bpy.context.view_layer.objects.active = objs[0]
        if len(objs) > 1:
            bpy.ops.object.join()
        pieces.append(bpy.context.view_layer.objects.active)

    # 3. Décimation vers le budget (ratio commun, limité pour ne pas détruire les petites pièces).
    total = triangles(pieces)
    ratio = min(1.0, BUDGET / max(1, total))
    if ratio < 1.0:
        for o in pieces:
            tri = triangles([o])
            if tri < 30:
                continue
            bpy.context.view_layer.objects.active = o
            mod = o.modifiers.new("decim", "DECIMATE")
            mod.ratio = max(0.08, ratio)
            bpy.ops.object.modifier_apply(modifier=mod.name)

    # 4. Ombrage plat, sol à z=0, centrage x/y.
    xs, ys, zs = [], [], []
    for o in pieces:
        for p in o.data.polygons:
            p.use_smooth = False
        for v in o.data.vertices:
            w = o.matrix_world @ v.co
            xs.append(w.x); ys.append(w.y); zs.append(w.z)
    cx, cy, cz = (min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2, min(zs)
    for o in pieces:
        o.location.x -= cx
        o.location.y -= cy
        o.location.z -= cz
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

    # 5. Nœud racine « Monstre_<id> » et nom des pièces.
    racine = bpy.data.objects.new(f"Monstre_{slug}", None)
    bpy.context.scene.collection.objects.link(racine)
    for i, o in enumerate(pieces):
        mats = [s.material for s in o.material_slots if s.material]
        o.name = f"Monstre_{slug}_{mats[0].name if mats else i}"
        o.parent = racine

    SORTIE.mkdir(parents=True, exist_ok=True)
    fichier = SORTIE / f"{slug}.glb"
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(
        filepath=str(fichier), export_format="GLB", use_selection=True,
        export_yup=True, export_apply=True, export_cameras=False, export_lights=False,
    )
    dims = (max(xs) - min(xs), max(ys) - min(ys), max(zs) - min(zs))
    return {
        "numero": int(num), "id": slug, "noeud": f"Monstre_{slug}", "fichier": f"monstres_fiches/{slug}.glb",
        "triangles_avant": avant, "triangles": triangles(pieces), "pieces": len(pieces),
        "dimensions_m": [round(d, 3) for d in dims], "octets": fichier.stat().st_size,
    }


def main():
    resultats = {}
    if MANIFESTE.exists():
        resultats = json.loads(MANIFESTE.read_text())
    for d in sorted(SRC.iterdir()):
        if not d.is_dir() or d.name == "fiches" or not re.match(r"\d\d_", d.name):
            continue
        n = int(d.name[:2])
        if NUMEROS and n not in NUMEROS:
            continue
        try:
            r = exporter(d)
        except Exception as e:  # un monstre qui échoue n'arrête pas les autres
            print(f"ECHEC {d.name} : {e}")
            continue
        if r:
            resultats[r["id"]] = r
            print(f"OK {d.name} : {r['triangles_avant']} -> {r['triangles']} triangles, {r['octets']//1024} Ko")
    MANIFESTE.write_text(json.dumps(dict(sorted(resultats.items(), key=lambda kv: kv[1]["numero"])),
                                    ensure_ascii=False, indent=1))


main()
