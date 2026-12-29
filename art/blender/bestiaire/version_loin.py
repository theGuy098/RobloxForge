"""Version lointaine d'un boss (BRIEF_BESTIAIRE §11) : <id>_loin.glb, 3 000 triangles au plus, mêmes noms de pièces, même rig, même texture.

sh tools/blender/file4.sh art/blender/bestiaire/version_loin.py -- <id> [--max 3000] [--px 460]

Lancer d'abord `kit.py -- <id> --texture` (il lit le dépliage et la texture de la dernière cuisson). Chaque morceau du modèle est simplifié à part,
les détails trop petits pour être vus de loin sont retirés, puis chaque facette reprend dans la texture du monstre un coin de la bonne couleur.
Un module peut donner LOIN = {"Tete": 1.5, ...} : poids par articulation, pour garder plus de facettes là où l'œil se pose. S'il a une variable
LOINTAIN, elle passe à True le temps de reconstruire le modèle : le module peut alors poser lui-même de grosses facettes (une robe rayée, un dessin)."""
import argparse
import importlib
import json
import os
import re
import struct
import subprocess
import sys

ICI = os.path.dirname(os.path.abspath(__file__))
RACINE = os.path.abspath(os.path.join(ICI, "..", "..", ".."))
sys.path[:0] = [os.path.join(RACINE, "art", "blender", "monstres_v2"), ICI]
import bpy  # noqa: E402
import numpy as np  # noqa: E402
from mathutils import Vector  # noqa: E402
from mathutils.kdtree import KDTree  # noqa: E402

import kit_export  # noqa: E402
import kit_rendu as rendu  # noqa: E402
import kit_sculpture as ks  # noqa: E402

BARY = np.array([[1, 1, 1], [4, 1, 1], [1, 4, 1], [1, 1, 4], [2, 2, 1], [1, 2, 2], [2, 1, 2]], float)
BARY /= BARY.sum(1, keepdims=True)


def simplifier(P, som, but):
    """Triangles (n, 3, 3) et leurs sommets -> triangles simplifiés, `but` au plus si la forme le permet."""
    _, prem, inv = np.unique(som.ravel(), return_index=True, return_inverse=True)
    if but >= len(P):
        return P
    me = bpy.data.meshes.new("u")
    me.from_pydata(P.reshape(-1, 3)[prem].tolist(), [], inv.reshape(-1, 3).tolist())
    ob = bpy.data.objects.new("u", me)
    bpy.context.scene.collection.objects.link(ob)
    mod = ob.modifiers.new("d", "DECIMATE")
    mod.ratio = but / len(P)
    mod.use_collapse_triangulate = True
    ev = ob.evaluated_get(bpy.context.evaluated_depsgraph_get())
    m2 = ev.to_mesh()
    m2.calc_loop_triangles()
    v = np.array([tuple(x.co) for x in m2.vertices]).reshape(-1, 3)
    o = P.reshape(-1, 3)[prem]                                   # un sommet parti trop loin revient sur la forme : pas de pointe folle
    d = ((v[:, None] - o[None]) ** 2).sum(2)
    v = np.where(d.min(1)[:, None] > (0.12 * np.ptp(o, axis=0).max()) ** 2, o[d.argmin(1)], v)
    t = np.array([tuple(x.vertices) for x in m2.loop_triangles], int).reshape(-1, 3)
    ev.to_mesh_clear()
    t = t[np.unique(np.sort(t, 1), axis=0, return_index=True)[1]]
    bpy.data.objects.remove(ob)
    bpy.data.meshes.remove(me)
    return v[t]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("id")
    ap.add_argument("--max", type=int, default=3000)
    ap.add_argument("--px", type=int, default=460)
    o = ap.parse_args(sys.argv[sys.argv.index("--") + 1:])
    fautes = []

    def dire(g, t):
        print(f"  [{g}] {t}")
        if g == "ERREUR":
            fautes.append(t)
    mod = importlib.import_module(o.id)
    m, S, sq, _ = ks.construire(mod, json.load(open(os.path.join(RACINE, "tools", "monstres", "squelettes.json"))))
    kit_export.relire(mod, S, RACINE, dire)
    if S.texture is None:
        sys.exit("texture absente ou périmée : lancer kit.py --texture")
    G = S                                                        # forme de départ de la version lointaine
    if hasattr(mod, "LOINTAIN"):
        mod.LOINTAIN = True
        G = ks.construire(mod, json.load(open(os.path.join(RACINE, "tools", "monstres", "squelettes.json"))))[1]
        mod.LOINTAIN = False
        if G.arts != S.arts:
            sys.exit("LOINTAIN change la liste des articulations")
    piece = np.array([S.mat[r]["piece"] for r in S.role])
    g_piece = np.array([G.mat[r]["piece"] for r in G.role])
    poids_art = getattr(mod, "LOIN", {})

    # morceaux : d'un seul tenant, dans une seule pièce Roblox
    cle = {}
    for i, k in enumerate(zip(G.art.tolist(), g_piece.tolist(), G.piece.tolist())):
        cle.setdefault(k, []).append(i)
    morceaux = []
    for (a, p, _), ids in cle.items():
        ids = np.array(ids)
        X = G.P[ids].reshape(-1, 3)
        t = np.sort(X.max(0) - X.min(0))
        morceaux.append({"art": a, "piece": p, "ids": ids, "aire": G.aire[ids].sum(), "long": t[2], "large": t[1]})
    # ce qui ne se voit plus de loin s'en va, sauf si la pièce n'a rien d'autre
    H = mod.HAUTEUR
    par_piece = {}
    for x in morceaux:
        par_piece.setdefault((x["art"], x["piece"]), []).append(x)
    gardes = []
    for L in par_piece.values():
        ok = [x for x in L if x["piece"] != "peau" or min(x["long"] / (0.026 * H), np.sqrt(x["aire"] / (0.00035 * H * H))) > poids_art.get(G.arts[x["art"]], 1.0) ** -0.5]
        gardes += ok or [max(L, key=lambda x: x["aire"])]
    poids = np.array([np.sqrt(len(x["ids"]) * x["aire"]) ** 0.9 * poids_art.get(G.arts[x["art"]], 1.0) * (1.6 if x["piece"] != "peau" else 1) for x in gardes])
    mini = np.array([min(len(x["ids"]), 4) for x in gardes])
    maxi = np.array([len(x["ids"]) for x in gardes])

    def partage(k):
        return np.clip(np.round(poids * k), mini, maxi).astype(int)
    bas, haut = 0.0, 1e4
    for _ in range(60):
        k = (bas + haut) / 2
        bas, haut = (k, haut) if partage(k).sum() <= o.max * 0.985 else (bas, k)
    buts = partage(bas)
    P, A, PI, permis = [], [], [], []
    for x, b in zip(gardes, buts):
        T = simplifier(G.P[x["ids"]], G.som[x["ids"]], int(b))
        aire = np.linalg.norm(np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]), axis=1)
        T = T[aire > 1e-7]
        P.append(T)
        A += [x["art"]] * len(T)
        permis += [np.isin(S.role, [S.roles.index(G.roles[q]) for q in np.unique(G.role[x["ids"]]) if G.roles[q] in S.roles])] * len(T)
        PI += [x["piece"]] * len(T)
    P, A, PI = np.concatenate(P), np.array(A), np.array(PI)

    # couleur : ce que le modèle complet montre à cet endroit, repris dans la même texture
    tx = S.texture
    h, l = tx.shape[:2]
    uvs = np.einsum("bk,nkc->nbc", BARY, S.uv)
    coul = tx[np.clip(((1 - uvs[..., 1]) * h).astype(int), 0, h - 1), np.clip((uvs[..., 0] * l).astype(int), 0, l - 1)]
    moy = coul.mean(1)
    n = np.cross(P[:, 1] - P[:, 0], P[:, 2] - P[:, 0])
    n /= np.linalg.norm(n, axis=1, keepdims=True)
    uv = np.full((len(P), 3, 2), 0.5)
    role = np.zeros(len(P), int)
    for a in np.unique(A):
        for p in np.unique(PI[A == a]):
            la, src = np.flatnonzero((A == a) & (PI == p)), np.flatnonzero((S.art == a) & (piece == p))
            if p != "peau":
                role[la] = S.role[src[0]]
                continue
            tout, arbres = src, {}
            for t in la:
                cle = (permis[t][tout]).tobytes()                # les couleurs permises : celles du morceau d'où vient la facette
                if cle not in arbres:
                    src = tout[permis[t][tout]]
                    src = src if len(src) else tout
                    pts = np.einsum("bk,nkc->nbc", BARY, S.P[src]).reshape(-1, 3)
                    kd = KDTree(len(pts))
                    for i, q in enumerate(pts):
                        kd.insert(Vector(q), i)
                    kd.balance()
                    arbres[cle] = src, kd
                src, kd = arbres[cle]
                vus = []
                for q in BARY @ P[t]:
                    prox = [(d, i) for _, i, d in kd.find_n(Vector(q), 12)]
                    face = [(d, i) for d, i in prox if S.nf[src[i // 7]] @ n[t] > 0.3] or prox
                    vus.append(min(face)[1])
                f = src[np.array(vus) // 7]
                r = np.bincount(S.role[f]).argmax()
                role[t] = r
                c = coul[f, np.array(vus) % 7][S.role[f] == r].mean(0)
                cand = src[S.role[src] == r]
                cand = cand[S.aire[cand] >= np.quantile(S.aire[cand], 0.3)]
                pres = np.linalg.norm(S.P[cand].mean(1) - P[t].mean(0), axis=1) / H
                g = cand[np.argmin(np.abs(moy[cand] - c).sum(1) + 0.15 * pres)]
                uv[t] = S.uv[g].mean(0) + (S.uv[g] - S.uv[g].mean(0)) * 0.55

    dossier = os.path.join(RACINE, "art", "export", "bestiaire", o.id)
    rig = json.load(open(os.path.join(dossier, "rig.json"), encoding="utf-8"))
    img = bpy.data.images.load(os.path.join(dossier, f"{o.id}.png"))
    img.name = o.id
    tex = kit_export._materiau(f"{o.id}_peau", img)
    parent = bpy.data.objects.new(f"Monstre_{o.id}", None)
    bpy.context.scene.collection.objects.link(parent)
    neons, objets = {}, [parent]
    for x in rig["pieces"]:
        ids = np.flatnonzero((A == S.arts.index(x["articulation"])) & (PI == x["role"]))
        X = P[ids].reshape(-1, 3) - np.array(m.pivots[x["articulation"]])
        _, prem, inv = np.unique(np.round(X, 5), axis=0, return_index=True, return_inverse=True)
        me = bpy.data.meshes.new(x["nom"])
        me.from_pydata(X[prem].tolist(), [], inv.reshape(-1, 3).tolist())
        me.polygons.foreach_set("use_smooth", np.zeros(len(me.polygons), bool))
        me.uv_layers.new(name="UVMap").data.foreach_set("uv", uv[ids].ravel().astype(np.float32))
        if x["role"] == "peau":
            me.materials.append(tex)
        else:
            if x["role"] not in neons:
                neons[x["role"]] = kit_export._materiau(f"{o.id}_{x['role']}", rgb=np.array(x["couleur"]) / 255)
            me.materials.append(neons[x["role"]])
        ob = bpy.data.objects.new(x["nom"], me)
        ob.location = m.pivots[x["articulation"]]
        ob.parent = parent
        bpy.context.scene.collection.objects.link(ob)
        objets.append(ob)
    for ob in bpy.data.objects:
        ob.select_set(ob in objets)
    glb = os.path.join(dossier, f"{o.id}_loin.glb")
    bpy.ops.export_scene.gltf(filepath=glb, export_format="GLB", use_selection=True, export_animations=False, export_yup=True, export_apply=True, export_image_format="AUTO")

    # relecture
    d = open(glb, "rb").read()
    j = json.loads(d[20:20 + struct.unpack("<I", d[12:16])[0]])
    noeuds = {x["name"]: x for x in j["nodes"] if "mesh" in x}
    tris = sum(j["accessors"][p["indices"]]["count"] // 3 for x in noeuds.values() for p in j["meshes"][x["mesh"]]["primitives"])
    dire("ok" if tris <= o.max else "ERREUR", f"{o.id}_loin.glb : {tris} triangles (max {o.max}, modèle complet {len(S)}), {len(d) // 1024} Ko")
    dire("ok" if set(noeuds) == {x["nom"] for x in rig["pieces"]} else "ERREUR", f"mêmes noms de pièces que rig.json : {len(noeuds)} sur {len(rig['pieces'])}")
    piv = {x["nom"]: x["pivot"] for x in rig["articulations"]}
    e = max(np.abs(np.array(x.get("translation", [0, 0, 0])) * [-1, 1, -1] - piv[nom.split("__")[1]]).max() for nom, x in noeuds.items())
    dire("ok" if e < 2e-3 else "ERREUR", f"mêmes pivots : écart {e:.4f}")
    bo = P.reshape(-1, 3)
    c0, c1 = S.bornes()
    dire("ok" if max(np.abs(bo.min(0) - c0).max(), np.abs(bo.max(0) - c1).max()) < 0.03 * H else "ERREUR", f"même encombrement : {np.round(bo.max(0) - bo.min(0), 2).tolist()} contre {np.round(c1 - c0, 2).tolist()} studs")
    # seuil plus large que pour le modèle complet (0,4 %) : on ne voit cette version que de loin, jamais par-dessous
    r = subprocess.run([sys.executable, os.path.join(RACINE, "tools", "verifier_faces.py"), glb, "--seuil", "1.5"], capture_output=True, text=True)
    dire("ok" if r.returncode == 0 else "ERREUR", "faces : " + " | ".join(r.stdout.split("\n"))[:300])

    # image de comparaison : complet, lointain, puis les deux à la taille où le jeu les échange
    from PIL import Image
    S2 = type("Loin", (), {})()
    S2.__dict__.update(S.__dict__)
    S2.P, S2.uv, S2.role, S2.art, S2.nf = P, uv, role, A, n
    S2.N = np.repeat(n[:, None], 3, 1)
    S2.est_lueur = np.array([x["lueur"] for x in S.mat])[role]
    S2.lisse = np.zeros(len(P), bool)
    cache = {S.arts.index(a) for a in getattr(mod, "CACHEES", ()) if a in S.arts}
    im = Image.new("RGB", (o.px * 2, o.px + 150), (60, 74, 96))
    lac = getattr(mod, "VUE", (28, 9))
    for c, (s, nom) in enumerate(((S, f"complet, {len(S)}"), (S2, f"lointain, {len(P)}"))):
        cam = rendu.cadrer(S, lac[0], lac[1], o.px, o.px, fov=26, marge=1.02, zone=S.P.reshape(-1, 3))
        im.paste(rendu.etiqueter(rendu.image(rendu.dessiner(s, cam, 2, s.P, s.N, texture=S.texture)), nom, 14), (c * o.px, 0))
        for k, q in enumerate((0, 90, 180)):
            cam = rendu.cadrer(S, q, 9, 150, 150, fov=26, marge=1.02, zone=S.P.reshape(-1, 3))
            im.paste(rendu.image(rendu.dessiner(s, cam, 2, s.P, s.N, texture=S.texture)), (c * o.px + k * 153, o.px))
    f = os.path.join(RACINE, "art", "preview", "bestiaire", f"{o.id}_loin.png")
    im.save(f)
    print("  image :", f)
    par = {}
    for a in A:
        par[S.arts[a]] = par.get(S.arts[a], 0) + 1
    print("  par articulation :", par)
    print(f"== {o.id}_loin : {len(fautes)} erreur(s)")


main()
