"""Brèchemoulin, bourg meunier : grand moulin, bouche de la cave, halle au grain, douze maisons et petit décor.

Usage (depuis la racine) :
    sh tools/blender/file4.sh art/blender/carte/brechemoulin.py -- --lot 1 [--only a,b] [--fast]
    sh tools/blender/file4.sh art/blender/carte/brechemoulin.py -- --vues a,b [--angles face,arriere,haut,porte,cam:x;y;z;tx;ty;tz;focale] [--ouvert]
    sh tools/blender/file4.sh art/blender/carte/brechemoulin.py -- --planche 1
    python3 art/blender/carte/brechemoulin_controle.py          (portes libres, collisions, pièces, triangles)
    sh tools/blender/file4.sh tools/blender/controle_studio.py -- brechemoulin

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
import brechemoulin_outils as B  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

O = B.O
ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
REGISTRE = []
for n_lot in (1, 2, 3, 4, 5):
    if os.path.exists(os.path.join(B.ICI, f"brechemoulin_lot{n_lot}.py")):
        for r_ in importlib.import_module(f"brechemoulin_lot{n_lot}").MODELES:
            REGISTRE.append(dict(dict(groupe=r_["nom"], teintes=B.teintes(), lod=False, prof=3.0, visitable=False, maxi=20000, pieces=6), lot=n_lot, **r_))


def opt(n, d=None):
    return ARGS[ARGS.index(n) + 1] if n in ARGS and ARGS.index(n) + 1 < len(ARGS) else d


def arr(v, n=2):
    return [round(float(x), n) for x in v]


def entree(r, m, tri, bornes, fichier):
    mn, mx = bornes
    e = dict(nom=os.path.basename(fichier)[:-4], groupe=r["groupe"], lot=r["lot"], type=r["type"], fichier=os.path.basename(fichier), facade="-Y", visitable=r["visitable"], triangles=dict(total=sum(tri.values()), **tri),
             taille=arr([mx[i] - mn[i] for i in range(3)]), emprise=dict(min=arr(mn), max=arr(mx)), couleurs_defaut={k: list(m.mailles[k][3]) for k in tri},
             couleurs_moyennes={k: list(m.mailles[k][4]) for k in tri}, matieres={k: m.mat_piece[k][0] for k in tri},
             textures={k: "RF_" + m.mat_piece[k][1] for k in tri if m.mat_piece[k][1]}, biomes=B.BIOMES, notes=r["notes"])
    if m.portes:
        e["porte"], e["portes"] = m.portes[0]["position"], m.portes
    e["collisions"] = [dict(centre=arr(c), taille=arr(s), rot_z=round(math.degrees(rz), 2), pente=round(math.degrees(p), 2)) for c, s, rz, p in m.collisions]
    e["points"], e["lumieres"] = m.points, m.lumieres
    e.update(r.get("plus", {}))
    return e


def produire(r):
    nom, t = r["nom"], time.time()
    f = os.path.join(B.SORTIE, nom + ".glb")
    m, tri, bo = B.exporter(nom, r["fn"], r["teintes"], f, prof=r["prof"])
    tot = sum(tri.values())
    alerte = [k for k, v in tri.items() if v > O.TRI_PIECE] + (["TOTAL"] if tot > r["maxi"] else []) + (["PIECES"] if len(tri) > r["pieces"] else [])
    e = entree(r, m, tri, bo, f)
    if r["lod"] and "--fast" not in ARGS:
        e["lod"] = []
        for k, part in ((1, .30), (2, .05)):
            g = f"{nom}_LOD{k}.glb"
            _, tl, _ = B.exporter(nom, r["fn"], r["teintes"], os.path.join(B.SORTIE, g), k, max(600, int(tot * part)), {p: m.mailles[p][3] for p in tri}, prof=r["prof"])
            e["lod"].append(dict(fichier=g, triangles=sum(tl.values())))
    res = [e]
    for nv, (w, h, cle, gond, style) in m.vantaux.items():
        fv = os.path.join(B.SORTIE, nv + ".glb")
        rv = dict(r, type="vantail", visitable=False, plus={}, notes="Vantail : origine sur l'axe des gonds, au sol ; ouvrir vers l'intérieur en tournant autour de Z de sens x angle.")
        mv, tv, bv = B.exporter(nv, lambda q, a=(w, h, cle, gond, style): B.vantail(q, *a), B.teintes(pieces=dict(Trim="Trim")), fv, prof=0)
        res.append(entree(rv, mv, tv, bv, fv))
    print(f"MODELE {nom:32s} {tot:6d} tri {len(tri)}p LOD {[q['triangles'] for q in e.get('lod', [])]} {os.path.getsize(f) // 1024} Ko {e['taille']} {len(e['collisions'])} col {len(m.vantaux)} vantaux "
          f"{time.time() - t:.0f} s {tri} ouverts={m.ouverts} {'ALERTE ' + str(alerte) if alerte else ''}", flush=True)
    return res


def manifeste(entrees):
    anciens = {x["nom"]: x for x in O.lire_manifeste().get("modeles", [])}
    for e in entrees:
        v = anciens.get(e["nom"])
        if v and "lod" not in e and v.get("lod"):
            e["lod"] = v["lod"]
        anciens[e["nom"]] = e
    rang = {r["nom"]: i for i, r in enumerate(REGISTRE)}
    d = dict(version=1, domaine=B.DOMAINE, unite="1 unité = 1 stud, Z haut, façade vers -Y (GLB : Y haut, façade vers +Z). Sol à z = 0 ; les fondations descendent sous le sol (emprise.min[2]).",
             angles="degres", rotation="rot_z tourne autour de la verticale ; pente tourne ensuite autour de l'axe X local de la boîte.",
             couleurs="Couleur vue = couleurs_defaut de la pièce x couleur de sommet (COLOR_0, sRGB direct). Sans couleurs de sommet, prendre couleurs_moyennes.",
             portes="Poser `vantail` au `pivot`, tourné de rot_z. Porte ouverte vers l'intérieur : ajouter sens x 95 degrés.",
             textures_source="art/export/carte/val_daube_village/textures et art/export/batiments/textures",
             modeles=sorted(anciens.values(), key=lambda e: (e["lot"], rang.get(e["groupe"], 99), rang.get(e["nom"], 99), e["nom"])))
    with open(os.path.join(B.SORTIE, "manifeste.json"), "w", encoding="utf-8") as f:
        json.dump(d, f, indent=1, ensure_ascii=False)


# ------------------------------------------------------------------------------------------------- vues, depuis les GLB livrés
class Vue:
    def __init__(self):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        self.d = {e["nom"]: e for e in O.lire_manifeste()["modeles"]}
        self.lampes = []

    def poser(self, nom, x=0, y=0, rz=0, z=0, m=None, lod=0):
        """Pose un modèle ; rend sa matrice."""
        e = self.d[nom]
        M = Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.radians(rz), 4, "Z") if m is None else m
        avant = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=os.path.join(B.SORTIE, nom + (f"_LOD{lod}" if lod else "") + ".glb"))
        for o in [o for o in bpy.data.objects if o not in avant]:
            if o.type == "MESH":
                p = o.name.split(".")[0]
                o.data.color_attributes[0].name = "Color"
                o.data.color_attributes.active_color = o.data.color_attributes[0]
                o.data.materials.clear()
                tex = e["textures"].get(p)
                o.data.materials.append(O.matiere_blender(p, (tuple(e["couleurs_defaut"][p]), e["matieres"][p], tex[3:] if tex else None), False, True))
                if p == "Brume":
                    transparent(o.data.materials[0], .82)
            if not o.parent:
                o.matrix_world = M @ o.matrix_world
        self.lampes += [(M @ Vector(q["position"]), q) for q in e["lumieres"]]
        return M

    def groupe(self, nom, x=0, y=0, rz=0, ouvert=True, angle=95, dedans=False):
        """Un bâtiment avec ses vantaux, ses pièces mobiles et, si demandé, son intérieur."""
        e = self.d[nom]
        M = self.poser(nom, x, y, rz)
        for p in e.get("portes", []):
            a = p["rot_z"] + (p["sens"] * angle if ouvert and e["visitable"] else 0)
            self.poser(p["vantail"][:-4], m=M @ Matrix.Translation(p["pivot"]) @ Matrix.Rotation(math.radians(a), 4, "Z"))
        for q in e.get("mobiles", []):
            self.poser(q["fichier"][:-4], m=M @ Matrix.Translation(q["pivot"]) @ Matrix.Rotation(math.radians(q.get("angle", 0)), 4, q["axe"]))
        if dedans and nom + "_interieur" in self.d:
            self.poser(nom + "_interieur", x, y, rz)
            for q in self.d[nom + "_interieur"].get("mobiles", []):
                self.poser(q["fichier"][:-4], m=M @ Matrix.Translation(q["pivot"]))
        return M

    def temoin(self, x, y, z=0.0):
        m = O.Modele("temoin", {"_ao": 0})
        m.tour("Accent", [(.5, 0), (.75, 1.6), (.95, 3.4), (.55, 3.9), (.35, 4.0), (.6, 4.3), (.62, 4.8), (.3, 5.2)], 12, 0, 0, 0)
        m.finir()
        O.poser("temoin", O.vers_meshes(m), Matrix.Translation((x, y, z)))

    def rendre(self, chemin, cam, cible, focale=38, res=(800, 540), ech=12, expo=0.0, lampes=0, sol=(176, 164, 112)):
        O.ciel(False)
        if sol:
            O.sol(rgb=sol)
        if lampes:
            O.lampes(sorted(self.lampes, key=lambda q: (q[0] - Vector(cible)).length), 1.0, lampes)
        O.rendre(chemin, cam, cible, focale, res, ech, expo=expo)


def transparent(mat, t):
    mat.node_tree.nodes["Principled BSDF"].inputs["Alpha"].default_value = 1 - t


ANGLES = dict(face=(-32, 7, 1.0), autre=(38, 9, 1.0), arriere=(152, 14, 1.05), haut=(-28, 40, 1.15), droit=(0, 5, 1.0), loin=(-30, 12, 2.6), cote=(-80, 8, 1.0), cotee=(80, 8, 1.0))


def vues():
    for nom in opt("--vues").split(","):
        for ang in (opt("--angles") or "face,arriere,haut").split(","):
            v = Vue()
            base = nom.replace("_interieur", "")
            e = v.d[base]
            dedans = nom.endswith("_interieur") or "--dedans" in ARGS
            if ang.startswith("lod"):
                v.poser(nom, lod=int(ang[3]))
                ang_ = "face"
            else:
                v.groupe(base, ouvert="--ferme" not in ARGS, dedans=dedans)
                ang_ = ang
            mn, mx = Vector(e["emprise"]["min"]), Vector(e["emprise"]["max"])
            mn.z = 0
            c = (mn + mx) / 2
            if ang.startswith("cam:"):
                q = [float(k) for k in ang[4:].split(";")]
                cam, cible, foc = Vector(q[:3]), Vector(q[3:6]), q[6] if len(q) > 6 else 24
            elif ang == "porte":
                p = Vector(e.get("porte") or (0, mn.y, 0))
                cam, cible, foc = p + Vector((-10, -19, 6)), p + Vector((1.5, 2, 6.5)), 30
            else:
                az, el, k = ANGLES[ang_]
                az, el = math.radians(az), math.radians(el)
                R = max((mx - mn).length * .5, 6)
                cible = Vector((c.x, c.y, (mx.z - mn.z) * .45))
                cam = cible + Vector((math.sin(az) * math.cos(el), -math.cos(az) * math.cos(el), math.sin(el))) * R * 2.5 * k
                if ang_ != "haut" and ang_ != "arriere":
                    cam.z = 6
                foc = 38
                p = e.get("porte") or (mn.x + 2, mn.y - 2, 0)
                v.temoin(p[0] - 4.5, p[1] - 2.5)
            v.rendre(os.path.join(B.BROUILLON, f"{nom}_{ang.split(':')[0]}{opt('--suffixe', '')}.png"), cam, cible, foc, ech=int(opt("--ech", 10)), lampes=12 if dedans else 0, expo=float(opt("--expo", .9 if dedans else 0)))


def main():
    if opt("--vues"):
        return vues()
    if opt("--planche"):
        import brechemoulin_planches as P
        return P.composer(opt("--planche"), Vue, opt)
    seuls = opt("--only").split(",") if opt("--only") else None
    os.makedirs(B.SORTIE, exist_ok=True)
    ent = []
    for r in REGISTRE:
        if (not opt("--lot") or str(r["lot"]) == opt("--lot")) and (not seuls or r["nom"] in seuls or r["groupe"] in seuls):
            ent += produire(r)
            manifeste(ent)
    print(f"== {len(ent)} modèles")


main()
