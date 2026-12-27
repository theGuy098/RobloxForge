"""Version lointaine de Yggdrakhan (brief §11) : 3 000 triangles au plus, mêmes pièces, mêmes pivots, même rig.json, même image.
À lancer après kit.py --texture ou --tout ; écrit art/export/bestiaire/dragon_coeur_racine/dragon_coeur_racine_loin.glb et l'aperçu
art/preview/bestiaire/dragon_coeur_racine_loin.png. Chaque triangle réduit reprend le dépliage d'un triangle du modèle complet :
la texture normale et celle de colère marchent donc toutes les deux.
    sh tools/blender/file4.sh art/blender/bestiaire/dragon_coeur_racine_loin.py --"""
import copy
import json
import os
import sys

ICI = os.path.dirname(os.path.abspath(__file__))
RACINE = os.path.normpath(os.path.join(ICI, "..", "..", ".."))
sys.path[:0] = [os.path.normpath(os.path.join(ICI, "..", "monstres_v2")), ICI]
import bpy  # noqa: E402
import numpy as np  # noqa: E402
from PIL import Image  # noqa: E402

bpy.ops.wm.read_factory_settings(use_empty=True)
import dragon_coeur_racine as mod  # noqa: E402
import kit_export  # noqa: E402
import kit_rendu as rendu  # noqa: E402
import kit_sculpture as sculpture  # noqa: E402

MAXI = 3000
FEUILLES = ("feuille_sombre", "feuille", "feuille_claire", "pousse")
PARTS = {                                                          # part de chaque pièce, lueurs comprises ; ramenée au budget
    "Tete": 330, "Machoire": 130, "Poitrine": 430, "Bassin": 95, "Colonne": 50, "Ruine": 210, "Cou": 55, "Cou2": 55, "Cou3": 55, "Barbe": 8,
    "EpauleAv": 46, "CoudeAv": 44, "PatteAv": 74, "HancheAr": 46, "GenouAr": 42, "PatteAr": 74, "Aile": 40, "BoutAile": 38, "RameauMi": 34,
    "RameauBas": 34, "Queue1": 44, "Queue2": 38, "Queue3": 38, "Queue4": 18, "Arbre": 44,
    "Graine": 34, "GraineG": 74, "GraineD": 74, "LuciolesA": 50, "LuciolesB": 50}
GARDEES = {"Barbe": 3, "Arbre": 2, "Cou": 3, "Cou2": 3, "Cou3": 3, "Queue1": 3, "Queue2": 3, "Queue3": 3, "Tete": 3}                                                           # une feuille sur n (2 par défaut), agrandie d'autant
erreurs = []


def dire(genre, texte):
    print(f"  [{genre}] {texte}")
    if genre == "ERREUR":
        erreurs.append(texte)


morphos = json.load(open(os.path.join(RACINE, "tools", "monstres", "squelettes.json"), encoding="utf-8"))
m, S, squelette, _ = sculpture.construire(mod, morphos)
kit_export.relire(mod, S, RACINE, dire)
assert S.texture is not None, "lancer d'abord kit.py dragon_coeur_racine --texture"
base = os.path.join(RACINE, "art", "export", "bestiaire", mod.ID, mod.ID)
rig = json.load(open(os.path.join(os.path.dirname(base), "rig.json"), encoding="utf-8"))
nom_role = np.array(S.roles)[S.role]
est_feuille = np.isin(nom_role, FEUILLES)
P2, R2, A2 = [], [], []                                              # triangles de la version lointaine


def poser(tri, role, art):
    P2.append(np.asarray(tri, float))
    R2.append(role)
    A2.append(art)


# --- feuilles : une sur n, en 4 triangles (deux moitiés pliées, deux dessous), agrandie pour couvrir la même surface
ordre = np.argsort(S.piece, kind="stable")
groupes = np.split(ordre, np.flatnonzero(np.diff(S.piece[ordre])) + 1)
reste, rang = [], {}
for ids in sorted(groupes, key=lambda g: (S.art[g[0]], tuple(np.round(S.P[g].mean((0, 1)), 3)))):
    if not (est_feuille[ids].all() and len(ids) in (6, 10) and (nom_role[ids] != "feuille_sombre").sum() in (4, 6)):
        reste.append(ids)
        continue
    a = int(S.art[ids[0]])
    n = GARDEES.get(S.arts[a], 2)
    rang[a] = rang.get(a, -1) + 1
    if rang[a] % n:
        continue
    haut = ids[nom_role[ids] != "feuille_sombre"]
    X = np.unique(np.round(S.P[ids].reshape(-1, 3), 5), axis=0)
    nrm = (S.nf[haut] * S.aire[haut][:, None]).sum(0)
    D = np.linalg.norm(X[:, None] - X[None], axis=2)
    i, j = np.unravel_index(D.argmax(), D.shape)
    d = (X[j] - X[i]) / D.max()
    nrm = nrm - d * (nrm @ d)
    nrm /= np.linalg.norm(nrm)
    c = np.cross(d, nrm)
    k = 0.98 * np.sqrt(n)
    o = (X[i] + X[j]) / 2
    y = (X - o) @ c
    g, e = X[y.argmax()], X[y.argmin()]
    b, t, g, e = (o + (v - o) * k for v in (X[i], X[j], g, e))
    g, e = (v - nrm * ((v - o) @ nrm + 0.12 * np.linalg.norm(X[y.argmax()] - X[y.argmin()])) for v in (g, e))    # les bords sous la nervure
    r = nom_role[haut]
    tons = sorted(set(r), key=lambda x: FEUILLES.index(x))
    for q, role in (((t, e, b), tons[-1]), ((b, g, t), tons[0]), ((e, g, b), "feuille_sombre"), ((e, t, g), "feuille_sombre")):
        poser(q, S.roles.index(role), a)
feuillage = len(P2)

# --- tout le reste : réduction par effondrement d'arêtes, ensemble, pour que le budget aille où la forme en a besoin
reste = np.concatenate(reste)
aire_piece = np.bincount(S.piece, S.aire)


def reduire(ids, cible):
    """Triangles (P, rôle, articulation) de la pièce réduite à `cible` triangles."""
    _, prem, inv = np.unique(S.som[ids].ravel(), return_index=True, return_inverse=True)
    X = S.P[ids].reshape(-1, 3)[prem]
    me = bpy.data.meshes.new("r")
    me.from_pydata(X.tolist(), [], inv.reshape(-1, 3).tolist())
    me.polygons.foreach_set("material_index", (S.role[ids] + S.art[ids] * len(S.roles)).astype(np.int32))
    ob = bpy.data.objects.new("r", me)
    bpy.context.scene.collection.objects.link(ob)
    md = ob.modifiers.new("d", "DECIMATE")
    lo, hi = 0.0, 1.0
    bon = None
    for _ in range(14):                                              # le compte exact dépend des bords : on cherche le taux
        md.ratio = (lo + hi) / 2
        ev = ob.evaluated_get(bpy.context.evaluated_depsgraph_get())
        x = ev.to_mesh()
        x.calc_loop_triangles()
        n = len(x.loop_triangles)
        if n <= cible:
            co = np.array([v.co for v in x.vertices])
            bon = [(co[list(t.vertices)], x.polygons[t.polygon_index].material_index) for t in x.loop_triangles]
            lo = md.ratio
        else:
            hi = md.ratio
        ev.to_mesh_clear()
    bpy.data.objects.remove(ob)
    if bon is None:                                                  # trop de petits morceaux pour ce budget : le plus petit s'en va
        p = S.piece[ids]
        return reduire(ids[p != min(set(p), key=lambda x: aire_piece[x])], cible) if len(set(p)) > 1 else []
    vus, garde = {}, []                                              # une écharde écrasée en feuille à deux faces ne se voit plus : ôtée
    for p, k in bon:
        cle = tuple(sorted(tuple(np.round(v, 4)) for v in p))
        vus[cle] = vus.get(cle, 0) + 1
        garde.append((p, k, cle))
    return [(p, k % len(S.roles), k // len(S.roles)) for p, k, cle in garde if vus[cle] == 1 and len(set(cle)) == 3]


noms = np.array(S.arts)[S.art[reste]]
# les menues échardes disparaissent d'abord : trop petites pour être vues de loin
menu = aire_piece[S.piece[reste]] < np.where(np.isin(nom_role[reste], ("aubier", "graine")), 0.05, 0.22)
menu |= (nom_role[reste] == "mousse") & (noms == "Ruine")                                       # l'arche garde ses pierres
menu &= ~np.isin(np.array(S.arts)[S.art[reste]], ("Tete", "Machoire", "Graine", "GraineG", "GraineD", "LuciolesA", "LuciolesB"))
print("  échardes ôtées :", int(menu.sum()), "triangles ; feuillage :", feuillage)
reste, noms = reste[~menu], noms[~menu]
part = {a: PARTS.get(a) or PARTS[a[:-1]] for a in sorted(set(noms))}
libre = MAXI - 6 - feuillage
taux = libre / sum(part.values())
for _ in range(4):                                                   # les pièces déjà au plus bas laissent leur reste aux autres
    faits = [(a, reduire(reste[noms == a], int(k * taux))) for a, k in part.items()]
    total = sum(len(x) for _, x in faits)
    if total <= libre:
        bons = faits
    if total > libre * 0.985 and total <= libre:
        break
    taux *= (libre * 0.993 / total) ** 1.2
for a, x in bons:
    # un morceau retourné par l'écrasement (volume négatif) est remis à l'endroit
    X = np.array([t[0] for t in x])
    _, som = np.unique(np.round(X.reshape(-1, 3), 4), axis=0, return_inverse=True)
    som = som.reshape(-1, 3)
    chef = np.arange(som.max() + 1)
    for _ in range(40):
        bas = chef[som].min(1)
        avant = chef.copy()
        np.minimum.at(chef, som.ravel(), np.repeat(bas, 3))
        if (chef == avant).all():
            break
    lot = chef[som[:, 0]]
    for b in set(lot):
        k = lot == b
        o = X[k].mean((0, 1))
        if np.einsum("ij,ij->i", X[k][:, 0] - o, np.cross(X[k][:, 1] - o, X[k][:, 2] - o)).sum() < 0:
            X[k] = X[k][:, ::-1]
    for t, (_, role, art) in zip(X, x):
        poser(t, role, art)

# --- la soupe réduite, lisible par les outils du kit
L = copy.copy(S)
L.P = np.array(P2)
L.role, L.art = np.array(R2), np.array(A2)
n = len(L.P)
c = np.cross(L.P[:, 1] - L.P[:, 0], L.P[:, 2] - L.P[:, 0])
d = np.linalg.norm(c, axis=1)
L.aire, L.nf = d / 2, c / d[:, None]
_, L.som = np.unique(np.concatenate([np.round(L.P.reshape(-1, 3), 5), np.repeat(L.art, 3)[:, None]], 1), axis=0, return_inverse=True)
L.som = L.som.reshape(n, 3)
# normales : lissées seulement entre faces proches (moins de 40 degrés), les plis de l'écorce restent nets
L.N = np.repeat(L.nf[:, None], 3, 1)
autour = {}
for f in range(n):
    for k in range(3):
        autour.setdefault(L.som[f, k], []).append(f)
for f in range(n):
    for k in range(3):
        v = [g for g in autour[L.som[f, k]] if L.nf[g] @ L.nf[f] > 0.77]
        x = c[v].sum(0)
        L.N[f, k] = x / np.linalg.norm(x)
neon = np.array([x["piece"] != "peau" for x in S.mat])
L.est_lueur = neon[L.role]
# dépliage : chaque triangle prend la place d'un vrai triangle voisin, de même matière et de couleur moyenne
G, H = S.P.mean(1), L.P.mean(1)
bary = np.array([[1, 1, 1], [4, 1, 1], [1, 4, 1], [1, 1, 4]], float)
bary /= bary.sum(1, keepdims=True)
teinte = np.mean([rendu.echantillonner(S.texture, np.einsum("j,ijk->ik", b, S.uv)) for b in bary], 0)
u, v = S.uv[:, 1] - S.uv[:, 0], S.uv[:, 2] - S.uv[:, 0]
aire_uv = np.abs(u[:, 0] * v[:, 1] - u[:, 1] * v[:, 0])
L.uv = np.full((n, 3, 2), 0.5)
for f in np.flatnonzero(~L.est_lueur):
    ids = np.flatnonzero((S.art == L.art[f]) & (S.role == L.role[f]))
    if not len(ids):
        ids = np.flatnonzero(S.role == L.role[f])
    s = np.linalg.norm(G[ids] - H[f], axis=1) + 0.7 * (1 - S.nf[ids] @ L.nf[f])
    ids = ids[np.argsort(s)[:10]]
    p = S.aire[ids]
    but = (teinte[ids] * p[:, None]).sum(0) / p.sum()
    k = ids[np.argmin(np.linalg.norm(teinte[ids] - but, axis=1) - 0.10 * aire_uv[ids] / aire_uv[ids].max())]
    X, Y = S.P[k] - G[k], L.P[f] - H[f]
    r = max(range(3), key=lambda r: (np.roll(X, r, 0) * Y).sum())
    q = np.roll(S.uv[k], r, 0)
    L.uv[f] = q.mean(0) + (q - q.mean(0)) * 0.9

# --- GLB : mêmes noms, mêmes pivots que le modèle complet
img = bpy.data.images.load(base + ".png")
img.name = mod.ID
tex = kit_export._materiau(f"{mod.ID}_peau", img)
parent = bpy.data.objects.new(f"Monstre_{mod.ID}", None)
bpy.context.scene.collection.objects.link(parent)
objets, compte, lueurs = [parent], {}, {}
for piece in rig["pieces"]:
    art, role = piece["articulation"], piece["role"]
    roles = [i for i, x in enumerate(S.mat) if x["piece"] == role]
    ids = np.flatnonzero((L.art == S.arts.index(art)) & np.isin(L.role, roles))
    compte[piece["nom"]] = len(ids)
    if not len(ids):
        continue
    X = L.P[ids].reshape(-1, 3) - np.array(m.pivots[art])
    _, prem, inv = np.unique(L.som[ids].ravel(), return_index=True, return_inverse=True)
    me = bpy.data.meshes.new(piece["nom"])
    me.from_pydata(X[prem].tolist(), [], inv.reshape(-1, 3).tolist())
    me.polygons.foreach_set("use_smooth", np.ones(len(ids), bool))
    me.normals_split_custom_set(L.N[ids].reshape(-1, 3).tolist())
    me.uv_layers.new(name="UVMap").data.foreach_set("uv", L.uv[ids].ravel().astype(np.float32))
    if role == "peau":
        me.materials.append(tex)
    else:
        if role not in lueurs:
            lueurs[role] = kit_export._materiau(f"{mod.ID}_{role}", rgb=S.mat[roles[0]]["rgb"])
        me.materials.append(lueurs[role])
    ob = bpy.data.objects.new(piece["nom"], me)
    ob.location = m.pivots[art]
    ob.parent = parent
    bpy.context.scene.collection.objects.link(ob)
    objets.append(ob)
for o in bpy.data.objects:
    o.select_set(o in objets)
import logging  # noqa: E402
logging.disable(logging.INFO)
glb = base + "_loin.glb"
bpy.ops.export_scene.gltf(filepath=glb, export_format="GLB", use_selection=True, export_animations=False, export_yup=True, export_apply=True,
                          export_image_format="AUTO")

# --- contrôles : relecture du fichier écrit
vide = [k for k, v in compte.items() if not v]
dire("ERREUR" if vide else "ok", f"{len(compte) - len(vide)} pièces sur {len(rig['pieces'])} de rig.json" + (f", vides : {vide}" if vide else ""))
dire("ok" if n <= MAXI else "ERREUR", f"triangles {n} (max {MAXI}), modèle complet {len(S)}")
kit_export.verifier_glb(glb, L, m, RACINE, dire)
z = [np.ptp(x[..., k]) for x in (S.P[S.art != S.arts.index("Arbre")], L.P[L.art != S.arts.index("Arbre")]) for k in (0, 1, 2)]
dire("ok" if max(abs(z[k] - z[k + 3]) for k in range(3)) < 0.6 else "ERREUR", "taille complète / lointaine : " + " / ".join(
    "x".join(f"{v:.1f}" for v in z[i:i + 3]) for i in (0, 3)))
print("  par pièce :", ", ".join(f"{k.split('__')[1]}{'*' if 'lueur' in k else ''} {v}" for k, v in compte.items()))

# --- aperçu : complet, lointain, et la taille où il sert vraiment
P = Image.new("RGB", (800, 800))
colere = base + "_colere.png"
rouge = np.asarray(Image.open(colere).convert("RGB"), float) / 255 if os.path.exists(colere) else S.texture
cam = [rendu.cadrer(S, a, e, 400, 400, fov=26, marge=1.02) for a, e in ((32, 8), (215, 20))]
for i, (X, k, t, nom) in enumerate(((S, 0, S.texture, f"COMPLET {len(S)}"), (L, 0, S.texture, f"LOINTAIN {n}"), (L, 1, rouge, "LOINTAIN, COLÈRE, DOS"))):
    v = rendu.image(rendu.dessiner(X, cam[k], texture=t))
    P.paste(rendu.etiqueter(v, nom, 14), ((i % 2) * 400, (i // 2) * 400))
petits = [rendu.cadrer(S, 32, 8, 200, 200, fov=26, marge=1.02 * z) for z in (1.6, 3.2)]
for j, c2 in enumerate(petits):
    for i, X in enumerate((S, L)):
        v = rendu.image(rendu.dessiner(X, c2, texture=S.texture))
        P.paste(rendu.etiqueter(v, ("COMPLET", "LOINTAIN")[i], 11), (400 + i * 200, 400 + j * 200))
P.save(os.path.join(RACINE, "art", "preview", "bestiaire", mod.ID + "_loin.png"))
print(f"== version lointaine : {len(erreurs)} erreur(s)")
sys.exit(1 if erreurs else 0)
