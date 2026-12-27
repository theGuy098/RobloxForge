"""Huit maisons du Val d'Aube, série C : boulanger, lavandière, berger, charron, herboriste, jumelle, veuve au jardin, chaume haute.

Usage (depuis la racine) :
    sh tools/blender/file4.sh art/blender/carte/val_daube_maisons_c.py -- [--lot 1] [--only a,b]
    sh tools/blender/file4.sh art/blender/carte/val_daube_maisons_c.py -- --vues a,b [--angles face,arriere,...] [--soir] [--ouvert]
    sh tools/blender/file4.sh art/blender/carte/val_daube_maisons_c.py -- --collisions [a,b]
    sh tools/blender/file4.sh tools/blender/controle_studio.py -- val_daube_maisons_c
Les vues relisent les GLB livrés. Pas de versions lointaines (Studio utilise SLIM).
"""
import importlib
import json
import math
import os
import sys
import time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy  # noqa: E402
import val_daube_maisons_c_socle as S  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

O = S.O
for n_ in (1, 2, 3, 4):
    if os.path.exists(os.path.join(O.ICI, f"val_daube_maisons_c_lot{n_}.py")):
        importlib.import_module(f"val_daube_maisons_c_lot{n_}")
import val_daube_maisons_c_interieurs  # noqa: E402,F401  (s'ajoute aux MODELES)
import val_daube_maisons_c_lot4_interieurs  # noqa: E402,F401
ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []


def opt(n, d=None):
    return ARGS[ARGS.index(n) + 1] if n in ARGS and ARGS.index(n) + 1 < len(ARGS) else d


def arr(v, n=2):
    return [round(float(x), n) for x in v]


def fiche(nom, m, tri, mn, mx):
    return dict(nom=nom, fichier=nom + ".glb", triangles=dict(total=sum(tri.values()), **tri), taille=arr([mx[i] - mn[i] for i in range(3)]),
                emprise=dict(min=arr(mn), max=arr(mx)), couleurs_defaut={k: list(m.mailles[k][3]) for k in tri},
                couleurs_moyennes={k: list(m.mailles[k][4]) for k in tri}, matieres={k: m.mat_piece[k][0] for k in tri},
                textures={k: "RF_" + m.mat_piece[k][1] for k in tri if m.mat_piece[k][1]})


def produire(r):
    nom, t = r["nom"], time.time()
    m, tri, (mn, mx) = S.exporter(nom, r["fn"], r["teintes"])
    e = fiche(nom, m, tri, mn, mx)
    tot = e["triangles"]["total"]
    alerte = [k for k, v in tri.items() if v > O.TRI_PIECE] + ["TOTAL"] * (tot > 20000) + ["PIECES"] * (len(tri) > 6)
    alerte += ["EMPRISE"] * (mn[0] < -20 or mx[0] > 20 or mn[1] < -22 or mx[1] > 22)
    base = nom.replace("_interieur", "")
    e.update(groupe=base, lot=r["lot"], metier=r["metier"], visitable=r["interieur"], facade="-Y", biomes=O.BIOMES, notes=r["notes"])
    if "_interieur" not in nom:
        e["enfoui"] = S.FOND
    if r["interieur"] and nom == base:
        e["interieur"] = nom + "_interieur.glb"
    if m.portes:
        e["porte"], e["portes"] = m.portes[0]["position"], m.portes
    e["collisions"] = [dict(centre=arr(c), taille=arr(s), rot_z=round(math.degrees(rz), 2), pente=round(math.degrees(p), 2)) for c, s, rz, p in m.collisions]
    e["points"], e["lumieres"] = m.points, m.lumieres
    if getattr(m, "a_poser", None):
        e["a_poser"] = m.a_poser                                                 # éléments que Studio pose lui-même
    print(f"MODELE {nom:30s} {tot:6d} tri {len(tri)}p {os.path.getsize(os.path.join(O.SORTIE, nom + '.glb')) // 1024} Ko {arr(mn, 1)} {arr(mx, 1)} "
          f"{time.time() - t:.0f} s {tri} col={len(m.collisions)} ouverts={m.ouverts} {'ALERTE ' + str(alerte) if alerte else ''}", flush=True)
    r_ = [e]
    for v in m.vantaux:
        mv, tv, (a, b) = S.exporter(v["fichier"], lambda q, v=v: S.vantail(q, **v), r["teintes"])
        f = fiche(v["fichier"], mv, tv, a, b)
        f.update(groupe=base, lot=r["lot"], porte_de=nom, notes="Vantail ; origine sur l'axe des gonds, en bas ; fermé tel quel, voir portes[] de la maison.")
        r_.append(f)
        next(p for p in m.portes if p["vantail"] == f["fichier"]).update(couleurs_defaut=f["couleurs_defaut"], matieres=f["matieres"], textures=f["textures"], triangles=sum(tv.values()))
        print(f"   VANTAIL {v['fichier']} {sum(tv.values())} tri {f['taille']} ouverts={mv.ouverts}", flush=True)
    return r_


def manifeste(entrees):
    anciens = {x["nom"]: x for x in O.lire_manifeste().get("modeles", [])}
    anciens.update({e["nom"]: e for e in entrees})
    ordre = [r["nom"] for r in S.MODELES]
    d = dict(version=1, domaine=O.DOMAINE, unite="1 unité = 1 stud, Z haut, façade vers -Y, sol à z = 0 (GLB : Y haut, façade vers +Z)",
             angles="degres", repere="positions en (x, y, z) Blender ; Roblox = (x, z, -y)",
             enfoui="chaque maison descend de 3 studs sous z = 0 : poser z = 0 au niveau moyen du terrain",
             collisions="boîtes exactes : centre, taille, rot_z (autour de Z) puis pente (autour de X local, monte vers +Y local), en degrés ; embrasures libres",
             portes="vantail = GLB à part, posé en `pivot` avec `rot_z` : il est alors fermé ; ouvert = rot_z + angle_ouvert (vers le dedans)",
             couleurs="Couleur vue = couleurs_defaut de la pièce x couleur de sommet (COLOR_0, sRGB direct). Sans couleurs de sommet, prendre couleurs_moyennes.",
             textures_source="art/export/carte/val_daube_village/textures et art/export/batiments/textures",
             modeles=sorted(anciens.values(), key=lambda e: (ordre.index(e["groupe"]) if e["groupe"] in ordre else 99, len(e["nom"]))))
    with open(os.path.join(O.SORTIE, "manifeste.json"), "w", encoding="utf-8") as f:
        json.dump(d, f, indent=1, ensure_ascii=False)


# ------------------------------------------------------------------------------------------------- vues des GLB livrés
def poser_glb(e, M=None, soir=False):
    avant = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(O.SORTIE, e["fichier"]))
    for o in [o for o in bpy.data.objects if o not in avant]:
        if o.type == "MESH":
            p = o.name.split(".")[0]
            o.data.color_attributes[0].name = "Color"
            o.data.color_attributes.active_color = o.data.color_attributes[0]
            o.data.materials.clear()
            tex = e["textures"].get(p)
            o.data.materials.append(O.matiere_blender(p, (tuple(e["couleurs_defaut"][p]), e["matieres"][p], tex[3:] if tex else None), soir, True))
        if M is not None and not o.parent:
            o.matrix_world = M @ o.matrix_world


def scene(e, d, soir=False, ouvert=False, dedans=False):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    poser_glb(e, None, soir)
    if dedans and e.get("interieur"):
        poser_glb(d[e["nom"] + "_interieur"], None, soir)
    for p in e.get("portes", []):
        a = p["rot_z"] + (p["angle_ouvert"] * .85 if ouvert else 0)
        poser_glb(d[p["vantail"][:-4]], Matrix.Translation(p["pivot"]) @ Matrix.Rotation(math.radians(a), 4, "Z"), soir)
    O.ciel(soir)
    O.sol()


def temoin(x, y):
    m = O.Modele("temoin", {"_ao": 0})
    m.tour("Accent", [(.5, 0), (.75, 1.6), (.95, 3.4), (.55, 3.9), (.35, 4.0), (.6, 4.3), (.62, 4.8), (.3, 5.2)], 12, x, y)
    m.finir()
    O.poser("temoin", O.vers_meshes(m))


ANGLES = dict(face=(-30, 1.0), autre=(35, 1.0), droit=(0, 1.0), arriere=(150, 1.05), arriere2=(-140, 1.05), haut=(-30, 1.1), haut2=(140, 1.1))


def vues():
    d = {e["nom"]: e for e in O.lire_manifeste()["modeles"]}
    soir = "--soir" in ARGS
    for nom in opt("--vues").split(","):
        e = d[nom]
        for ang in (opt("--angles") or "face,arriere,haut").split(","):
            suf, ang = ang.split("@", 1) if "@" in ang else (opt("--suffixe"), ang)      # nom@cam:... : plusieurs vues libres par lancement
            cam_ = ang.startswith("cam:")
            scene(e, d, soir, "--ouvert" in ARGS or cam_, cam_)
            mn, mx = Vector(e["emprise"]["min"]), Vector(e["emprise"]["max"])
            if cam_:                                        # cam:x;y;z;tx;ty;tz[;focale]
                v = [float(q) for q in ang[4:].split(";")]
                cam, cible, foc = Vector(v[:3]), Vector(v[3:6]), v[6] if len(v) > 6 else 24
            else:
                az, k = ANGLES[ang]
                az, el = math.radians(az), math.radians(36 if "haut" in ang else 9)
                cible = Vector((0, 0, mx.z * .4))
                cam = cible + Vector((math.sin(az) * math.cos(el), -math.cos(az) * math.cos(el), math.sin(el))) * 70 * k * max(1, mx.z / 32)
                foc = 38
                if "haut" not in ang:
                    cam.z = 7
                q = e["portes"][0]["devant"]
                temoin(q[0] - 3.4, q[1] - 4)
            if soir or cam_:
                l = [(Vector(q["position"]), q) for q in e["lumieres"] + (d.get(nom + "_interieur", {}).get("lumieres", []) if cam_ else [])]
                O.lampes(sorted(l, key=lambda q: (q[0] - cam).length), 1.0, 14)
            O.rendre(os.path.join(O.BROUILLON, f"{nom}_{suf or ang.split(':')[0]}.png"), cam, cible, foc, (640, 432), 8, expo=float(opt('--expo', .3 if soir else 0)))


# ------------------------------------------------------------------------------------------------- contrôle des collisions
def collisions():
    """Écart entre les boîtes du manifeste et la maille livrée, dans les deux sens ; embrasures libres sur 4 x 8 studs."""
    import random
    from mathutils.bvhtree import BVHTree
    d = {e["nom"]: e for e in O.lire_manifeste()["modeles"]}
    noms = [a for a in (opt("--collisions") or "").split(",") if a in d] or [n for n, e in d.items() if e.get("collisions")]
    bilan, mauvais = {}, 0
    for nom in noms:
        e = d[nom]
        B = []
        autres = [d[n]["collisions"] for n in (nom.replace("_interieur", ""), nom + "_interieur") if n != nom and n in d]
        for c in e["collisions"] + sum(autres, []):
            R = Matrix.Rotation(math.radians(c["rot_z"]), 3, "Z") @ Matrix.Rotation(math.radians(c["pente"]), 3, "X")
            B.append((Vector(c["centre"]), R, R.transposed(), Vector(c["taille"]) / 2))

        def ecart(p, sauf=None):
            r = 99.0
            for i, (c, _, Ri, t) in enumerate(B):
                if i != sauf:
                    q = Ri @ (p - c)
                    o = [max(0, abs(q[k]) - t[k]) for k in range(3)]
                    r = min(r, math.sqrt(o[0] ** 2 + o[1] ** 2 + o[2] ** 2))
                    if r == 0:
                        return 0.0
            return r
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.ops.import_scene.gltf(filepath=os.path.join(O.SORTIE, e["fichier"]))
        V, T, P = [], [], []
        for o in bpy.data.objects:
            if o.type == "MESH":
                b = len(V)
                V += [o.matrix_world @ v.co for v in o.data.vertices]
                for f in o.data.polygons:
                    T.append(tuple(b + i for i in f.vertices))
                    P.append(o.name.split(".")[0])
        arbre, rg = BVHTree.FromPolygons(V, T, epsilon=0.0), random.Random(3)
        # 1. la maille (hors Divers et Glass : feuilles, tissus, vitres) est couverte
        solides = [(t, p) for t, p in zip(T, P) if p not in ("Divers", "Glass")]
        A = [((V[t[1]] - V[t[0]]).cross(V[t[2]] - V[t[0]])).length for t, _ in solides]
        nus = {}
        N = 4000
        for t, p in rg.choices(solides, A, k=N):
            a, b = rg.random(), rg.random()
            if a + b > 1:
                a, b = 1 - a, 1 - b
            q = V[t[0]] + (V[t[1]] - V[t[0]]) * a + (V[t[2]] - V[t[0]]) * b
            g = ecart(q)
            if g > 1.0 and q.z > -.5:
                k = (p, round(q.x / 6) * 6, round(q.y / 6) * 6, round(q.z / 6) * 6)
                n, mx = nus.get(k, (0, 0))
                nus[k] = (n + 1, max(mx, g))
        nu = sum(n for n, _ in nus.values()) / N
        # 2. aucune boîte ne dépasse dans le vide (mur invisible)
        vide, tot, ou = 0, 0, {}
        for i, (c, R, _, t) in enumerate(B[:len(e["collisions"])]):
            for _ in range(60):
                k, s = rg.randrange(3), rg.choice((-1, 1))
                q = Vector([rg.uniform(-1, 1) * t[a] for a in range(3)])
                q[k] = s * t[k]
                w = c + R @ q
                if w.z < .3 or ecart(w, i) == 0:
                    continue
                tot += 1
                h = arbre.find_nearest(w, 6)
                g = h[3] if h[0] is not None else 6
                if g > 1.3:
                    vide += 1
                    ou.setdefault(i, []).append(g)
        # 3. embrasures
        bouches = []
        for p in e.get("portes", []):
            if not e["visitable"]:
                continue
            c, a = Vector(p["position"]), math.radians(p["rot_z"])
            ux, uy = Vector((math.cos(a), math.sin(a), 0)), Vector((-math.sin(a), math.cos(a), 0))
            for i in range(9):
                for j in range(-6, 9):
                    for k in range(9):
                        w = c + ux * (-1.95 + 3.9 * i / 8) + uy * (j * .4) + Vector((0, 0, .15 + 7.8 * k / 8))
                        if ecart(w) == 0:
                            bouches.append(arr(w, 1))
        err = nu > .02 or vide / max(1, tot) > .03 or bouches
        mauvais += bool(err)
        bilan[nom] = dict(boites=len(e['collisions']), maille_nue=round(nu, 4), boites_dans_le_vide=round(vide / max(1, tot), 4), portes_libres=not bouches)
        print(f"{'ERREUR' if err else 'ok    '} {nom:30s} {len(e['collisions'])} boîtes, maille nue {nu:.1%}, vide {vide / max(1, tot):.1%}, porte {'bouchée ' + str(bouches[:3]) if bouches else 'libre'}")
        if err or "--detail" in ARGS:
            for k, (n, g) in sorted(nus.items(), key=lambda q: -q[1][0])[:7]:
                print("    nu", k, n, round(g, 1))
            for i, l in sorted(ou.items(), key=lambda q: -len(q[1]))[:6]:
                print("    vide", e["collisions"][i], len(l), round(max(l), 1))
    f = os.path.join(O.SORTIE, "controle_collisions.json")
    v = json.load(open(f)) if os.path.exists(f) else {}
    v.update(bilan)
    json.dump(v, open(f, "w"), ensure_ascii=False, indent=1)
    print("collisions en erreur :", mauvais)


def main():
    if "--vues" in ARGS:
        return vues()
    if "--collisions" in ARGS:
        return collisions()
    seuls = opt("--only").split(",") if opt("--only") else None
    os.makedirs(O.SORTIE, exist_ok=True)
    os.makedirs(O.BROUILLON, exist_ok=True)
    for r in S.MODELES:
        if (not opt("--lot") or str(r["lot"]) == opt("--lot")) and (not seuls or r["nom"] in seuls):
            manifeste(produire(r))


main()
