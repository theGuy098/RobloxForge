"""Quelles pièces et quelles faces d'un bâtiment géant se voient du dehors ? Lancé par Blender (rayons, BVH).
blender --background --factory-startup --python tools/carte/geants/visibles.py -- <nom> <sortie.npz>
Chaque face envoie des rayons vers des spectateurs : au sol, sur une colline, dans le ciel. Rien n'est modifié.
bas = vue par un joueur (12 degrés au plus au-dessus de l'horizon, ou depuis le sol autour) ; haut = vue du ciel seulement."""
import sys, os, time, math
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import lire
from mathutils import Vector
from mathutils.bvhtree import BVHTree
nom, sortie = sys.argv[sys.argv.index("--") + 1:][:2]
T0 = time.time()
DEDANS = { # fichiers jamais vus du dehors (meubles, livres)
    "bibliotheque": {"livres", "mobilier"}, "tour_guilde": {"mobilier"}, "cathedrale": {"prison"} }[nom]
man, plan = lire.kits(nom), lire.plan(nom)
import json, re
dec = {m[1]: [float(v) for v in m[2].split(",")] for m in re.finditer(r'\["(\w+)"\]=\{fichier="\w+",decal=\{([^}]*)\}', plan["base"])}
geo = {} # kit -> [(cle, P (repère Roblox du kit), idx)]
for f in man["fichiers_kit"]:
    if f in DEDANS: continue
    noeuds, _ = lire.glb(os.path.join(lire.BAT, nom, f"kit_{f}.glb"))
    for n, prims in noeuds.items():
        if "__" not in n: continue
        k, cle = n.split("__", 1)
        for P, idx, uv, nr, mat in prims:
            geo.setdefault(k, []).append((cle, P, idx))
        if k not in dec: print("sans décalage", k)
# Repère : le GLB est en Y haut, comme Roblox ; l'assembleur retire `decal`.
for k in geo: geo[k] = [(c, P - np.array(dec[k]), i) for c, P, i in geo[k]]
def cadre(l):
    a = math.radians(l[3]); c, s = math.cos(a), math.sin(a)
    R = np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]]); return R * l[4], np.array(l[:3])
inst = [(k, sec, l) for k, ls in plan["poses"].items() if k in geo for sec, l in ls]
V, F, base, tot = [], [], 0, 0
debut = []
for k, sec, l in inst:
    R, t = cadre(l); debut.append(tot)
    for c, P, i in geo[k]:
        V.append(P @ R.T + t); F.append(i + base); base += len(P); tot += len(i)
V, F = np.concatenate(V).astype(np.float32), np.concatenate(F)
print("faces", len(F), "instances", len(inst), round(time.time() - T0), "s", V.min(0), V.max(0), flush=True)
bvh = BVHTree.FromPolygons(V.tolist(), F.tolist(), all_triangles=True)
print("bvh", round(time.time() - T0), "s", flush=True)
mini, maxi = V.min(0), V.max(0)
CORPS = { "bibliotheque": 1262, "tour_guilde": 0, "cathedrale": 1122 }[nom] # demi-côté des murs
def dirs(elevs, n, dec0=0.0):
    return [Vector((math.cos(e) * math.cos(a), math.sin(e), math.cos(e) * math.sin(a))) for e in map(math.radians, elevs) for a in [dec0 + 2 * math.pi * q / n for q in range(n)]]
BAS = dirs([1.5, 6], 16, 0.1) + dirs([12], 16, 0.05) + dirs([-12, -35, -60], 16, 0.07)
HAUT = dirs([25, 45], 12, 0.13) + dirs([75], 6) + [Vector((0.02, 1, 0.01))]
def libre(p, d):
    if bvh.ray_cast(p, d)[0] is not None: return False
    if d.y < 0: # le spectateur est debout au sol, hors des murs
        t = (p.y - 5) / -d.y
        if t < 0: return False
        x, z = p.x + d.x * t, p.z + d.z * t
        return abs(x) > CORPS + 10 or abs(z) > CORPS + 10
    return True
def tester(tri, double=False):
    a, b, c = V[F[tri]]
    n = np.cross(b - a, c - a); m = np.linalg.norm(n)
    if m < 1e-6: return 0
    n = n / m; r = 0
    pts = [(a + b + c) / 3]
    if m > 60: pts += [(a * 4 + b + c) / 6, (a + b * 4 + c) / 6, (a + b + c * 4) / 6]
    N = Vector(n.tolist())
    for q in pts:
        p = Vector((q + n * 0.06).tolist())
        for d in BAS:
            if N.dot(d) > 0.02 and libre(p, d): return 2
        if r == 0:
            for d in HAUT:
                if N.dot(d) > 0.02 and libre(p, d): r = 1; break
    return r
alea = np.random.default_rng(3)
vi = np.zeros((len(inst), 2)) # part de l'échantillon vue de bas, vue tout court
par = {}
for q, (k, sec, l) in enumerate(inst):
    n = sum(len(g[2]) for g in geo[k])
    e = alea.choice(n, min(60, n), replace=False) + debut[q]
    r = np.array([tester(int(t)) for t in e])
    vi[q] = (r == 2).mean(), (r > 0).mean()
    par.setdefault(k, []).append(q)
print("instances", round(time.time() - T0), "s", flush=True)
faces = {}
for k, qs in par.items():
    qs = sorted(qs, key=lambda q: (-vi[q, 0], -vi[q, 1]))
    qs = [q for q in qs if vi[q, 1] > 0.0]
    n = sum(len(g[2]) for g in geo[k]); r = np.zeros(n, np.int8)
    if not qs: faces[k] = r; continue
    choix = qs[:3] + [qs[i] for i in np.linspace(3, len(qs) - 1, 7).astype(int)] if len(qs) > 10 else qs
    for q in choix:
        for t in np.where(r < 2)[0]:
            r[t] = max(r[t], tester(int(t) + debut[q]))
    faces[k] = r
    print(f"{k:32} poses {len(par[k]):4} vues {sum(vi[q,1]>0 for q in par[k]):4} bas {sum(vi[q,0]>0.02 for q in par[k]):4} faces {n:6} bas {(r==2).sum():6} haut {(r==1).sum():6}", flush=True)
np.savez_compressed(sortie, vi=vi, noms=np.array([i[0] for i in inst]), sec=np.array([i[1] for i in inst]), poses=np.array([i[2] for i in inst]), **{"f_" + k: v for k, v in faces.items()})
print("fini", round(time.time() - T0), "s")
