"""Portes et enceinte d'Auréval : porte sud, bureau d'inscription, corps de garde, modules de muraille, portes nord et ouest.

Usage (depuis la racine) :
    sh tools/blender/file4.sh art/blender/carte/aureval_portes.py -- --lot 1 [--only a,b] [--sans-lod] [--lod-seul]
    sh tools/blender/file4.sh art/blender/carte/aureval_portes.py -- --vues ensemble --cam "nom:x;y;z;tx;ty;tz;focale[;soir]" [--dedans] [--ferme]
    sh tools/blender/file4.sh art/blender/carte/aureval_portes.py -- --planche 1 [--cases 0,3]
    python3 art/blender/carte/aureval_portes_controle.py          (passages, parcours, collisions, raccords)
    sh tools/blender/file4.sh tools/blender/controle_studio.py -- aureval_portes

Les vues relisent les GLB exportés : ce qu'on regarde est ce qu'on livre.
"""
import importlib
import json
import math
import os
import sys
import time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy  # noqa: E402
import aureval_portes_outils as B  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

O = B.O
ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
REGISTRE, ENSEMBLES = [], {}
for n_lot, mod in ((1, "sud"), (2, "bureau"), (3, "murailles"), (4, "autres")):
    if os.path.exists(os.path.join(B.ICI, f"aureval_portes_{mod}.py")):
        M_ = importlib.import_module(f"aureval_portes_{mod}")
        REGISTRE += [dict(dict(teintes=B.teintes(), lod=False, prof=B.FOND, humide=True, visitable=False, maxi=20000, pieces=6), lot=n_lot, **r_) for r_ in M_.MODELES]
        ENSEMBLES.update(M_.ENSEMBLES)


def opt(n, d=None):
    return ARGS[ARGS.index(n) + 1] if n in ARGS and ARGS.index(n) + 1 < len(ARGS) else d


def arr(v, n=2):
    return [round(float(x), n) for x in v]


def entree(r, m, tri, bornes, fichier):
    mn, mx = bornes
    return dict(nom=os.path.basename(fichier)[:-4], lot=r["lot"], type=r["type"], fichier=os.path.basename(fichier), facade="-Y", visitable=r["visitable"], triangles=dict(total=sum(tri.values()), **tri),
                taille=arr([mx[i] - mn[i] for i in range(3)]), emprise=dict(min=arr(mn), max=arr(mx)), couleurs_defaut={k: list(m.mailles[k][3]) for k in tri}, couleurs_moyennes={k: list(m.mailles[k][4]) for k in tri},
                matieres={k: m.mat_piece[k][0] for k in tri}, textures={k: "RF_" + m.mat_piece[k][1] for k in tri if m.mat_piece[k][1]}, biomes=O.BIOMES, notes=r["notes"],
                collisions=[dict(centre=arr(c), taille=arr(s), rot_z=round(math.degrees(rz), 2), pente=round(math.degrees(p), 2)) for c, s, rz, p in m.collisions],
                points=m.points, lumieres=m.lumieres, **r.get("plus", {}))


def lod(nom, fn, r, couleurs, budget):
    L = []
    for k, plafond in enumerate(budget, 1):
        g = f"{nom}_LOD{k}.glb"
        _, tl, _ = B.exporter(nom, fn, r["teintes"], os.path.join(B.SORTIE, g), k, plafond, couleurs, r["prof"], r["humide"])
        L.append(dict(fichier=g, triangles=sum(tl.values()), pieces=len(tl)))
        print(f"  LOD{k} {nom} {tl}", flush=True)
    return L


def produire(r):
    nom, t = r["nom"], time.time()
    f = os.path.join(B.SORTIE, nom + ".glb")
    m, tri, bo = B.exporter(nom, r["fn"], r["teintes"], f, prof=r["prof"], humide=r["humide"])
    tot = sum(tri.values())
    alerte = [k for k, v in tri.items() if v > O.TRI_PIECE] + (["TOTAL"] if tot > r["maxi"] else []) + (["PIECES"] if len(tri) > r["pieces"] else [])
    e = entree(r, m, tri, bo, f)
    if r["lod"] and "--sans-lod" not in ARGS:
        e["lod"] = lod(nom, r["fn"], r, {p: m.mailles[p][3] for p in tri}, (int(tot * r.get("lod1", .3)), max(260, int(tot * r.get("lod2", .06)))))
    print(f"MODELE {nom:28s} {tot:6d} tri {len(tri)}p {os.path.getsize(f) // 1024} Ko {e['taille']} {len(e['collisions'])} col {time.time() - t:.0f} s {tri} ouverts={m.ouverts} {'ALERTE ' + str(alerte) if alerte else ''}", flush=True)
    return e


def manifeste(entrees, ens=()):
    d = O.lire_manifeste()
    anciens = {x["nom"]: x for x in d.get("modeles", [])}
    vieux = {x["nom"]: x for x in d.get("ensembles", [])}
    for e in entrees:
        v = anciens.get(e["nom"])
        if v and "lod" not in e and v.get("lod"):
            e["lod"] = v["lod"]
        anciens[e["nom"]] = e
    for nom, q in ENSEMBLES.items():
        x = {k: v for k, v in q.items() if k not in ("lointain", "budget_lod")}
        tris = [anciens[p]["triangles"]["total"] for p in [*q["parties"], *([q["interieur"]] if q.get("interieur") else []), *[z["vantail"][:-4] for z in q.get("portes", [])], *[z["fichier"][:-4] for z in q.get("mobiles", [])]] if p in anciens]
        x.update(nom=nom, triangles_total=sum(tris), lod=dict(ens).get(nom) or vieux.get(nom, {}).get("lod", []))
        vieux[nom] = x
    rang = {r["nom"]: i for i, r in enumerate(REGISTRE)}
    d = dict(version=1, domaine=B.DOMAINE, unite="1 unité = 1 stud, Z haut, façade vers -Y (GLB : Y haut, façade vers +Z). Sol à z = 0 ; les fondations descendent à z = -20.",
             angles="degres", rotation="rot_z tourne autour de la verticale ; pente tourne ensuite autour de l'axe X local de la boîte.",
             couleurs="Couleur vue = couleurs_defaut de la pièce x couleur de sommet (COLOR_0, sRGB direct). Sans couleurs de sommet, prendre couleurs_moyennes.",
             portes="Poser `vantail` au `pivot`, tourné de rot_z ; ouvrir = ajouter sens x angle_ouvert.", mobiles="Pièce posée au `pivot` ; `course` = translation le long de `axe`.",
             raccords="Point au sol et rot_z de la normale sortante (0 = +X). Deux raccords de même `profil` se posent l'un contre l'autre : positions égales, normales opposées. Profil unique : `profil_mur`.",
             profil_mur=dict(points_y_z=importlib.import_module("aureval_portes_mur").PROFIL, chemin_de_ronde=48.0, largeur_libre=[-4.9, 6.2]),
             textures_source="art/export/batiments/textures et art/export/carte/val_daube_village/textures",
             ensembles=[vieux[n] for n in ENSEMBLES if n in vieux], modeles=sorted(anciens.values(), key=lambda e: (e["lot"], rang.get(e["nom"], 99), e["nom"])))
    with open(os.path.join(B.SORTIE, "manifeste.json"), "w", encoding="utf-8") as f:
        json.dump(d, f, indent=1, ensure_ascii=False)


# ------------------------------------------------------------------------------------------------- vues, depuis les GLB livrés
class Vue:
    def __init__(self):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        d = O.lire_manifeste()
        self.d = {e["nom"]: e for e in d["modeles"]}
        self.e = {e["nom"]: e for e in d.get("ensembles", [])}
        self.lampes, self.soir = [], False

    def poser(self, nom, x=0, y=0, rz=0, z=0, m=None, lod=0, modele=None):
        e = self.d[modele or nom]
        M = Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.radians(rz), 4, "Z") if m is None else m
        avant = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=os.path.join(B.SORTIE, nom + (f"_LOD{lod}" if lod else "") + ".glb"))
        base = {k: v for q in ([modele] if modele else []) for k, v in self.d[q]["matieres"].items()}
        for o in [o for o in bpy.data.objects if o not in avant]:
            if o.type == "MESH":
                p = o.name.split(".")[0]
                coul = o.data.materials[0].node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value[:]
                o.data.color_attributes[0].name = "Color"
                o.data.color_attributes.active_color = o.data.color_attributes[0]
                o.data.materials.clear()
                mat, tex = B.TEINTES["_matieres"].get(p, ("SmoothPlastic", None))
                mat, tex = e["matieres"].get(p, base.get(p, mat)), (e["textures"].get(p) or ("RF_" + tex if tex else None))
                rgb = tuple(e["couleurs_defaut"][p]) if p in e["couleurs_defaut"] else tuple(int(255 * (1.055 * c ** (1 / 2.4) - .055 if c > .0031308 else 12.92 * c)) for c in coul[:3])
                o.data.materials.append(O.matiere_blender(p, (rgb, mat, tex[3:] if tex else None), self.soir, True))
            if not o.parent:
                o.matrix_world = M @ o.matrix_world
        if not lod:
            self.lampes += [(M @ Vector(q["position"]), q) for q in e["lumieres"]]
        return M

    def ensemble(self, nom, x=0, y=0, rz=0, ouvert=1.0, dedans=False, lod=0):
        q = self.e[nom]
        M = Matrix.Translation((x, y, 0)) @ Matrix.Rotation(math.radians(rz), 4, "Z")
        if lod:
            self.poser(nom, m=M, lod=lod, modele=q["parties"][0])
            return M
        for p in q["parties"] + ([q["interieur"]] if dedans and q.get("interieur") else []):
            self.poser(p, m=M)
        for p in q.get("portes", []):
            self.poser(p["vantail"][:-4], m=M @ Matrix.Translation(p["pivot"]) @ Matrix.Rotation(math.radians(p["rot_z"] + p["sens"] * p["angle_ouvert"] * ouvert), 4, "Z"))
        for p in q.get("mobiles", []):
            self.poser(p["fichier"][:-4], m=M @ Matrix.Translation(Vector(p["pivot"]) + Vector((0, 0, p["course"] * ouvert))))
        return M

    def temoin(self, x, y, z=0.0, rz=0.0):
        """Un joueur de 5 studs."""
        m = O.Modele("temoin", {"_ao": 0})
        with m.a(x, y, z, rz):
            for s in (-1, 1):
                m.bx("AccentB", s * .5 - .45, -.45, 0, .9, .9, 2), m.bx("AccentB", s * 1.45 - .42, -.45, 2, .84, .9, 2)
            m.bx("AccentB", -1, -.5, 2, 2, 1, 2), m.bx("Cloth", -.6, -.6, 4.02, 1.2, 1.2, 1.1)
        m.finir()
        O.poser("temoin", O.vers_meshes(m))

    def rendre(self, chemin, cam, cible, focale=38, res=(800, 540), ech=12, expo=0.0, lampes=0, sol=(150, 158, 104), z=-.05):
        O.ciel(self.soir, .8 if self.soir else None)
        if sol:
            O.sol(rgb=sol, t=3000, z=z)
        if lampes:
            O.lampes(sorted(self.lampes, key=lambda q: (q[0] - Vector(cible)).length), 1.0, lampes)
        O.rendre(chemin, cam, cible, focale, res, ech, expo=expo)


def vues():
    nom = opt("--vues")
    for c in opt("--cam").split("|"):
        etiq, q = c.split(":")
        q = q.split(";")
        v = Vue()
        v.soir = "soir" in q
        q = [float(k) for k in q if k != "soir"]
        L = int(opt("--lod", 0))
        if nom in v.e:
            v.ensemble(nom, ouvert=0.0 if "--ferme" in ARGS else 1.0, dedans="--dedans" in ARGS, lod=L)
        else:
            v.poser(nom, lod=L)
        for t in (opt("--temoins") or "").split("|"):
            if t:
                v.temoin(*[float(k) for k in t.split(";")])
        v.rendre(os.path.join(B.BROUILLON, f"{etiq}.png"), Vector(q[:3]), Vector(q[3:6]), q[6] if len(q) > 6 else 30, ech=int(opt("--ech", 10)), lampes=int(opt("--lampes", 0)), expo=float(opt("--expo", 0)),
                 res=tuple(int(k) for k in opt("--res", "800x540").split("x")))


def main():
    if opt("--vues") and not opt("--lot"):
        return vues()
    if opt("--planche"):
        import aureval_portes_planches as P
        return P.composer(opt("--planche"), Vue, opt)
    seuls = opt("--only").split(",") if opt("--only") else None
    os.makedirs(B.SORTIE, exist_ok=True)
    ent, ens = [], {}
    for r in REGISTRE:
        if (not opt("--lot") or str(r["lot"]) == opt("--lot")) and (not seuls or r["nom"] in seuls) and "--lod-seul" not in ARGS:
            ent.append(produire(r))
            manifeste(ent)
    if "--sans-lod" not in ARGS:
        anciens = {x["nom"]: x for x in O.lire_manifeste().get("modeles", [])}
        for nom, q in ENSEMBLES.items():
            if q.get("lointain") and (not opt("--lot") or str(q["lot"]) == opt("--lot")) and (not seuls or nom in seuls):
                r = next(r for r in REGISTRE if r["nom"] == q["parties"][0])
                # la version lointaine tient en 8 pièces : le fer et le bois rejoignent le bronze
                ens[nom] = lod(nom, q["lointain"], dict(r, nom=nom, teintes=B.teintes(pieces=dict(Metal="Bronze", Wood="Bronze", WoodB="Bronze"))), anciens[q["parties"][0]]["couleurs_defaut"], q["budget_lod"])
    manifeste(ent, ens)
    print(f"== {len(ent)} modèles", flush=True)
    if opt("--vues"):                       # enchaîner export et vues dans le même lancement : une seule attente
        vues()


main()
