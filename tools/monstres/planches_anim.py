"""Planche avant / après des animations d'un monstre, hors de Roblox, avec ses mesures.

blender -b -P tools/monstres/planches_anim.py -- <id> <dossier_sortie> [--anims marche,course,m1,mort] [--vue trois_quarts]
         [--mesures]   (mesures seules, sans rendu)   [--apres] (sans la ligne « avant »)
Les poses viennent du vrai code Luau (tools/monstres/lua/planches_anim.luau, avec lune) : mêmes appuis, mêmes suiveurs et
même contact au sol que le client. « avant » : poses d'origine ; « apres » : drapeau animMonstres.
"""
import json, math, pathlib, re, subprocess, sys, tempfile
import bpy
import numpy as np
from mathutils import Vector

DEPOT = pathlib.Path(__file__).resolve().parents[2]
args = sys.argv[sys.argv.index("--") + 1:]
ID, OUT = args[0], pathlib.Path(args[1])


def option(nom, defaut):
    return args[args.index(nom) + 1] if nom in args else defaut


ANIMS = option("--anims", "marche,course,m1,mort").split(",")
VUE = option("--vue", "trois_quarts")
W, HAUT = 250, 210
TMP = pathlib.Path(tempfile.mkdtemp())


def jeu(v):  # Blender <-> jeu : (-x, z, y), involutive
    return np.stack([-v[:, 0], v[:, 2], v[:, 1]], axis=1)


# --- Modèle -------------------------------------------------------------------------------------
best = DEPOT / "art/export/bestiaire" / ID
catalogue = {}  # amplitude, posture, vitesse, coups et style du jeu, pour les espèces des lots v2
lot = None
if not best.exists():
    for f in sorted((DEPOT / "art/export/monstres_v2").glob("lot_*.json")):
        for e in json.loads(f.read_text())["especes"]:
            if e["id"] == ID:
                lot, r = f, e
if lot:
    glb = lot.with_suffix(".glb")
    morph, hauteur = r["morphotype"], r["hauteur"]
    sq = json.loads((DEPOT / "tools/monstres/squelettes.json").read_text())[morph]
    pivots = {k: jeu(np.array([p]))[0].tolist() for k, p in r["pivots"].items()}
    parents = {b: p for b, p in sq if b in pivots}
    parents["Racine"] = None
    pivots["Racine"] = [0.0, 0.0, 0.0]  # ModelAnimator tourne le corps autour du point au sol
    fiche = re.search(r"\n\t\t?" + ID + r" = \{(.*?)\n\t\t?\},", (DEPOT / "src/shared/data/monstres/catalogue.lua").read_text(), re.S)
    if fiche:
        for cle, v in re.findall(r"(amplitude|posture|vitesseMarche|coups) = (-?[\d.]+)", fiche.group(1)):
            catalogue[cle] = float(v)
    style = allure = None
    for f in (DEPOT / "src/shared/data/monstres/styles").glob("*.lua"):
        st = re.search(r"\n\t" + ID + r" = \{(.*?)\n\t?\}?", f.read_text() + "\n", re.S)
        if st:
            bloc = f.read_text()[st.start():st.start() + 400]
            style = (re.search(r'm1 = "(\w+)"', bloc) or [None, None])[1]
            allure = (re.search(r'allure = "(\w+)"', bloc) or [None, None])[1]
elif best.exists():
    r = json.loads((best / "rig.json").read_text())
    glb = best / f"{ID}.glb"
    parents = {a["nom"]: a["parent"] for a in r["articulations"]}
    pivots = {a["nom"]: a["pivot"] for a in r["articulations"]}
    morph, hauteur = r["morphotype"], r["hauteur"]
    st = json.loads((best / "jeu.json").read_text()).get("style", {})
    style, allure = st.get("m1"), st.get("allure")
else:
    dossier = DEPOT / "art/export" / ("monstres_quadrupedes" if (DEPOT / "art/export/monstres_quadrupedes" / f"{ID}.json").exists() else "rigs_fiches")
    r = json.loads((dossier / f"{ID}.json").read_text())
    glb = dossier / f"{ID}.glb"
    morph, hauteur = r["morphotype"], r["hauteur"]
    sq = json.loads((DEPOT / "tools/monstres/squelettes.json").read_text())[morph]
    pivots = {k: (jeu(np.array([p]))[0].tolist()) for k, p in r["pivots"].items()}
    parents = {b: p for b, p in sq if b in pivots}
    parents["Racine"] = None
    style, allure = None, None

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(glb))
parts, repos = [], {}
for o in [o for o in bpy.data.objects if o.type == "MESH" and "__" in o.name and (not lot or f"Monstre_{ID}__" in o.name)]:
    m = np.array(o.matrix_world)
    co = np.array([tuple(v.co) for v in o.data.vertices])
    repos[o.name] = jeu((np.c_[co, np.ones(len(co))] @ m.T)[:, :3])
    if o.data.users > 1:
        o.data = o.data.copy()
    parts.append(o)
for o in [o for o in bpy.data.objects if o.type == "MESH" and o not in parts]:
    o.hide_render = True  # autres espèces du lot
for o in parts:
    o.parent = None
    o.matrix_world.identity()


def os_de(nom):
    return nom.split("__")[-2]


def role_de(nom):
    return re.sub(r"\.\d+$", "", nom.split("__")[-1])


pieces, par_os = [], {}
for o in parts:
    v = repos[o.name]
    pieces.append({"articulation": os_de(o.name), "centre": ((v.min(0) + v.max(0)) / 2).tolist(), "taille": np.ptp(v, axis=0).tolist()})
    par_os.setdefault(os_de(o.name), []).append(v)
par_os = {k: np.vstack(v) for k, v in par_os.items()}
tout = np.vstack(list(par_os.values()))
H = float(np.ptp(tout[:, 1]))


def pied(n):
    if n not in par_os:
        return None
    v = par_os[n] - np.array(pivots[n])
    return {"avant": float(v[:, 2].min()), "arriere": float(v[:, 2].max()), "bas": float(v[:, 1].min())}


PIEDS = [n for n in ("PatteAvG", "PatteAvD", "PatteArG", "PatteArD", "PiedG", "PiedD") if n in par_os]
hanche = next((n for n in ("HancheArG", "HancheG") if n in pivots), None)
tronc = [n for n in ("Bassin", "Colonne", "Poitrine", "Corps") if n in par_os]
vt = np.vstack([par_os[n] for n in tronc]) if tronc else tout
corps = par_os.get("Corps", vt)
rig = {
    "id": ID, "morphotype": morph, "hauteur": H, "pivots": pivots,
    "parents": {k: p for k, p in parents.items() if p}, "pieces": pieces,
    "centres": {k: ((v.min(0) + v.max(0)) / 2).tolist() for k, v in par_os.items()},
    "pieds": {n: pied(n) for n in PIEDS},
    # Mêmes définitions que ModelAnimator.mesurer.
    "mesures": {
        "jambe": (pivots[hanche][1] / H) if hanche else 0.36,
        "garde": max(0.0, float(vt[:, 1].min()) / H),
        "envergure": float(np.ptp(tout[:, 0])) / H,
        "couche": bool(np.ptp(corps[:, 2]) > np.ptp(corps[:, 1])),
        "tete": float(np.ptp(par_os["Tete"][:, 0])) / H if "Tete" in par_os else 0,
        "queue": float(max(par_os[n][:, 2].max() for n in ("Queue1", "Queue2") if n in par_os) - pivots["Queue1"][2]) / H if {"Queue1", "Queue2"} & set(par_os) else 0,
    },
    "amplitude": catalogue.get("amplitude", 1.0), "posture": catalogue.get("posture", 0.0),
    "vitesseMarche": catalogue.get("vitesseMarche", 2 + 0.5 * H),
    # Au Val d'Aube chaque attaque s'annonce 0,5 s au moins (MonsterService).
    "prep": 0.7 if hauteur >= 7 else 0.5 if lot else 0.45 if hauteur >= 3.5 else 0.3,
    "coups": int(option("--coups", catalogue.get("coups", 1))),
    "animations": {a: {"marche": 3.0, "course": 2.0, "m1": 1.5, "mort": 2.0, "repos": 3.0}.get(a, 2.2) for a in ANIMS},
}
if style:
    rig["style"] = style
if allure:
    rig["allure"] = allure
(TMP / "rig.json").write_text(json.dumps(rig))
subprocess.run(["lune", "run", str(DEPOT / "tools/monstres/lua/planches_anim.luau"), str(TMP / "rig.json"), str(TMP / "s.json")], check=True, cwd=str(DEPOT))
S = json.loads((TMP / "s.json").read_text())


def place(im, nom, v):
    b = im["os"][os_de(nom) if "__" in nom else nom]
    p = np.array(pivots[os_de(nom) if "__" in nom else nom])
    return ((v - p) * np.array(im["e"])) @ np.array(b["r"]).reshape(3, 3).T + np.array(b["p"])


# --- Mesures ------------------------------------------------------------------------------------
print(f"== {ID} {morph} H={H:.2f} jambe={rig['mesures']['jambe']:.2f} envergure={rig['mesures']['envergure']:.2f} tete={rig['mesures']['tete']:.2f} garde={rig['mesures']['garde']:.2f} style={style} allure={allure}")
mesures = {}
for v in ("avant", "apres"):
    for anim in ANIMS:
        d = S[v][anim]
        ims = d["images"]
        bas, glisse, contact, saut, prec, prec_os, ou = [], 0.0, 0, 0.0, {}, None, ""
        for k, im in enumerate(ims):
            plus_bas = min((float(place(im, o.name, repos[o.name])[:, 1].min()), os_de(o.name)) for o in parts)
            if k >= 15 and plus_bas[0] < min(bas[15:], default=9e9):
                coupable = f"{plus_bas[1]} a {im['t']:.2f} s"
            bas.append(plus_bas[0])
            for n in PIEDS:
                q = place(im, n, par_os[n])
                if anim in ("marche", "course") and n in prec and k > 20:
                    touche = (q[:, 1] < 0.008 * H) & (prec[n][:, 1] < 0.008 * H)
                    if touche.sum() >= 3:
                        dep = q[touche] - prec[n][touche]
                        dz = np.median(dep[:, 2]) - d["vitesse"] / 60
                        glisse += float(np.hypot(dz, np.median(dep[:, 0]))) * 60
                        contact += 1
                prec[n] = q
            if prec_os is not None and k > 15:
                for n, b in im["os"].items():
                    if n not in par_os:
                        continue  # articulation sans pièce : invisible
                    # déplacement d'une articulation d'une image à l'autre, en hauteurs de monstre
                    e = float(np.linalg.norm(np.array(b["p"]) - np.array(prec_os[n]["p"]))) / H
                    if e > saut:
                        saut, ou = e, f"{n} a {im['t']:.2f} s"
            prec_os = im["os"]
        if anim == "mort":
            print(f"{v:6s} mort    corps au repos a {bas[-1]/H*100:+.1f} % H du sol")
        g = 100 * glisse / max(1, contact) / d["vitesse"] if d["vitesse"] else None
        cad = d["vitesse"] / d["foulee"] if d["foulee"] else 0
        print(f"{v:6s} {anim:7s} point le plus bas {min(bas[15:])/H*100:+.1f} a {max(bas[15:])/H*100:+.1f} % H ({coupable})"
              + (f" ; glissement {g:.0f} % de la vitesse ; {cad:.1f} cycles/s" if g is not None else "")
              + f" ; plus grand pas par image {saut*100:.1f} % H ({ou})")
if "--mesures" in args:
    sys.exit(0)

# --- Rendu --------------------------------------------------------------------------------------
sc = bpy.context.scene
for o in parts:
    o["lueur"] = role_de(o.name).startswith("lueur")
bpy.ops.mesh.primitive_plane_add(size=H * 40)
sol = bpy.context.active_object
ms = bpy.data.materials.new("sol")
ms.use_nodes = True
damier = ms.node_tree.nodes.new("ShaderNodeTexChecker")
damier.inputs["Scale"].default_value = 80
damier.inputs["Color1"].default_value = (0.16, 0.19, 0.17, 1)
damier.inputs["Color2"].default_value = (0.22, 0.26, 0.23, 1)
ms.node_tree.links.new(damier.outputs[0], ms.node_tree.nodes["Principled BSDF"].inputs["Base Color"])
sol.data.materials.append(ms)
soleil = bpy.data.lights.new("s", "SUN")
soleil.energy = 3.2
so = bpy.data.objects.new("s", soleil)
so.rotation_euler = (math.radians(42), math.radians(8), math.radians(-35))
sc.collection.objects.link(so)
monde = bpy.data.worlds.new("w")
monde.use_nodes = True
monde.node_tree.nodes["Background"].inputs[0].default_value = (0.45, 0.6, 0.8, 1)
monde.node_tree.nodes["Background"].inputs[1].default_value = 0.8
sc.world = monde
cam = bpy.data.cameras.new("c")
cam.type = "ORTHO"
etendue = max(H * 1.25, float(np.ptp(tout[:, 2])) * 1.15, float(np.ptp(tout[:, 0])) * 1.15)
cam.ortho_scale = etendue * 1.45
co = bpy.data.objects.new("c", cam)
sc.collection.objects.link(co)
sc.camera = co
direction = {"cote": (1, -0.12, 0.18), "face": (0.15, -1, 0.2), "trois_quarts": (0.8, -0.75, 0.42), "arriere": (0.8, 0.75, 0.42)}[VUE]
vise = Vector((0, 0, H * 0.42))
co.location = vise + Vector(direction).normalized() * H * 6
co.rotation_euler = (vise - co.location).to_track_quat("-Z", "Y").to_euler()
cam.clip_end = H * 60
sc.render.engine = "CYCLES"
sc.cycles.samples = 8
sc.cycles.use_denoising = False
sc.cycles.max_bounces = 2
sc.render.threads_mode = "FIXED"
sc.render.threads = 2
sc.render.use_persistent_data = True
sc.render.resolution_x, sc.render.resolution_y = W, HAUT
sc.view_settings.view_transform = "Standard"
sc.render.image_settings.file_format = "PNG"

prep = rig["prep"]


def instants(v, anim):
    d = S[v][anim]
    if anim in ("marche", "course"):
        cycle = d["foulee"] / d["vitesse"]
        return [(1.0 + k / 6 * cycle, f"{k}/6 de foulee") for k in range(6)]
    if anim == "m1":
        return [(prep * 0.4, "elan"), (prep - 0.12, "tendu"), (prep - 0.04, "detente"), (prep, "IMPACT"), (prep + 0.22, "+0,22 s"), (prep + 0.4, "+0,40 s")]
    if anim.startswith("g:"):  # geste d'attaque (poses/Attaque), impact a 0,9 s
        if anim[2:] in ("ruee", "bond", "roulade", "plongeon"):
            return [(0.3, "elan"), (0.75, "tendu"), (1.0, "charge"), (1.13, "charge"), (1.4, "ARRIVEE"), (1.65, "retour")]
        return [(0.3, "elan"), (0.72, "tendu"), (0.85, "detente"), (0.9, "IMPACT"), (1.08, "+0,18 s"), (1.35, "+0,45 s")]
    if anim == "repos":
        return [(0.3 + 0.45 * k, f"{0.3+0.45*k:.1f} s") for k in range(6)]
    return [(x, f"{x:.2f} s") for x in (0.2, 0.42, 0.65, 0.85, 1.1, 1.8)]


tuiles = []
for anim in ANIMS:
    for v in (("apres",) if "--apres" in args else ("avant", "apres")):
        ims = S[v][anim]["images"]
        for j, (t, titre) in enumerate(instants(v, anim)):
            im = ims[min(len(ims) - 1, round(t * 60))]
            for o in parts:
                o.data.vertices.foreach_set("co", jeu(place(im, o.name, repos[o.name])).astype(np.float32).reshape(-1))
                o.data.update()
                o.hide_render = bool(o["lueur"]) and im["vie"] > 0.6
            f = TMP / f"{anim.replace(':', '_')}_{v}_{j}.png"
            sc.render.filepath = str(f)
            bpy.ops.render.render(write_still=True)
            tuiles.append([str(f), f"{'AVANT' if v == 'avant' else 'APRES'}  {anim}  {titre}"])
(TMP / "tuiles.json").write_text(json.dumps(tuiles))
OUT.mkdir(parents=True, exist_ok=True)
code = """
import json,sys
from PIL import Image, ImageDraw
t=json.load(open(sys.argv[1])); W,H=int(sys.argv[3]),int(sys.argv[4])
f=Image.new('RGB',(W*6,H*((len(t)+5)//6)))
for i,(p,n) in enumerate(t):
    im=Image.open(p).convert('RGB'); d=ImageDraw.Draw(im); d.rectangle((0,0,W,14),fill=(20,24,30) if 'AVANT' in n else (30,90,50)); d.text((4,1),n,fill=(255,255,255)); f.paste(im,((i%6)*W,(i//6)*H))
f.save(sys.argv[2],quality=86)
"""
subprocess.run(["python3", "-c", code, str(TMP / "tuiles.json"), str(OUT / f"{ID}.jpg"), str(W), str(HAUT)], check=True)
print("planche", OUT / f"{ID}.jpg")
