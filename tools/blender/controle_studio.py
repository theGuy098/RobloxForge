"""Contrôle d'un lot de GLB avec les règles mesurées dans Roblox Studio (REPARTITION_DU_TRAVAIL.md, §5).

sh tools/blender/file4.sh tools/blender/controle_studio.py -- <domaine> [prefixe,prefixe]

Roblox ne dessine pas l'envers des faces : des rayons partent de 13 directions et des yeux d'un joueur, et chaque rayon qui touche
d'abord l'envers d'une face est un trou visible en jeu. Les cartes de feuilles sont ignorées.
Écrit aussi le résultat dans art/export/carte/<domaine>/controle_studio.json. Code 1 s'il reste une erreur.
"""
import glob, json, math, os, re, struct, sys
import bpy  # noqa: F401  (charge mathutils)
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

RACINE = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
FEUILLES = re.compile(r"foliage|feuill|leaf|leaves|herbe|grass|fleur|flower|fern|liane|mousse|flame|flamme|glow", re.I)
ENVERS_MAX = 0.004  # part des rayons qui touchent l'envers
GRILLE = 72
PIECES_MAX, TRI_PIECE, OCTETS, COTE = 8, 10000, 20e6, 2000
TYPES = {5121: np.uint8, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}


def lire(chemin):
    b = open(chemin, "rb").read()
    n = struct.unpack("<I", b[12:16])[0]
    return json.loads(b[20:20 + n]), b[28 + n:], len(b)


def tableau(j, binaire, i):
    a = j["accessors"][i]; v = j["bufferViews"][a["bufferView"]]
    c = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]; t = np.dtype(TYPES[a["componentType"]])
    d = v.get("byteOffset", 0) + a.get("byteOffset", 0); pas = v.get("byteStride", 0)
    if pas and pas != t.itemsize * c:
        brut = np.frombuffer(binaire, np.uint8, pas * (a["count"] - 1) + t.itemsize * c, d)
        return np.stack([np.frombuffer(brut[k * pas:k * pas + t.itemsize * c].tobytes(), t) for k in range(a["count"])])
    return np.frombuffer(binaire, t, a["count"] * c, d).reshape(-1, c)


def matrice(n):
    if "matrix" in n:
        return np.array(n["matrix"], float).reshape(4, 4).T
    m = np.eye(4); x, y, z, w = n.get("rotation", [0, 0, 0, 1])
    m[:3, :3] = np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
                          [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                          [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]]) @ np.diag(n.get("scale", [1, 1, 1]))
    m[:3, 3] = n.get("translation", [0, 0, 0])
    return m


def controler(chemin, lointain, interieur):
    j, binaire, octets = lire(chemin); erreurs = []
    pts, tris, pieces, base, noms = [], [], [], 0, []
    def visiter(i, m):
        nonlocal base
        n = j["nodes"][i]; m = m @ matrice(n)
        if "mesh" in n:
            total = 0; nom = n.get("name", "") + " " + j["meshes"][n["mesh"]].get("name", "")
            for p in j["meshes"][n["mesh"]]["primitives"]:
                v = tableau(j, binaire, p["attributes"]["POSITION"]).astype(float)
                f = tableau(j, binaire, p["indices"]).reshape(-1, 3).astype(int); total += len(f)
                k = p.get("material")
                if k is not None and k >= len(j.get("materials", [])):
                    erreurs.append(f"matériau {k} absent du fichier")
                v = v @ m[:3, :3].T + m[:3, 3]
                pts.append(v); tris.append(f + base); base += len(v)
                noms.extend([bool(FEUILLES.search(nom + " " + (j["materials"][k].get("name", "") if k is not None and k < len(j.get("materials", [])) else "")))] * len(f))
            pieces.append((n.get("name", "?"), total))
        for c in n.get("children", []):
            visiter(c, m)
    for i in j["scenes"][j.get("scene", 0)]["nodes"]:
        visiter(i, np.eye(4))
    P, T = np.concatenate(pts), np.concatenate(tris); bas, haut = P.min(0), P.max(0); taille = haut - bas
    if octets > OCTETS: erreurs.append("plus de 20 Mo")
    if taille.max() > COTE: erreurs.append("plus de 2 000 studs")
    if len(pieces) > PIECES_MAX: erreurs.append(f"{len(pieces)} pièces")
    for nom, t in pieces:
        if t > TRI_PIECE: erreurs.append(f"{nom} : {t} triangles")
    arbre = BVHTree.FromPolygons(P.tolist(), T.tolist(), epsilon=0.0)
    centre, rayon = (bas + haut) / 2, np.linalg.norm(taille) / 2 + 1
    touches = envers = 0; lieux = []
    dirs = [(math.cos(a), -0.12, math.sin(a)) for a in np.arange(8) * math.pi / 4]
    dirs += [(math.cos(a), -1.0, math.sin(a)) for a in np.arange(4) * math.pi / 2 + 0.4] + [(0.02, -1, 0.01)]
    def tirer(o, dv):
        nonlocal touches, envers
        for _ in range(6):
            q, nn, idx, _dist = arbre.ray_cast(o, dv)
            if idx is None: return
            if noms[idx]: o = q + dv * 0.01; continue
            touches += 1
            if nn.dot(dv) > 0.02:
                envers += 1; lieux.append(np.array(q))
            return
    for d in ([] if interieur else dirs):
        d = np.array(d) / np.linalg.norm(d); u = np.cross(d, [0, 1, 0]); u /= np.linalg.norm(u); w = np.cross(u, d)
        coins = np.array([[(bas, haut)[a][0], (bas, haut)[b][1], (bas, haut)[c][2]] for a in (0, 1) for b in (0, 1) for c in (0, 1)]) - centre
        eu, ew = np.abs(coins @ u).max(), np.abs(coins @ w).max(); dv = Vector(d)
        for a in np.linspace(-eu, eu, GRILLE):
            for b in np.linspace(-ew, ew, GRILLE):
                tirer(Vector(centre - d * rayon * 1.2 + u * a + w * b), dv)
    # Et depuis les yeux d'un joueur (5 studs), tout autour : dessous de toits, d'auvents, de branches.
    r0 = math.hypot(taille[0], taille[2]) / 2 + 6
    for k in ([] if interieur else range(8)):
        c, si = math.cos(k * math.pi / 4 + 0.2), math.sin(k * math.pi / 4 + 0.2)
        oeil = np.array([centre[0] + c * r0, bas[1] + 5, centre[2] + si * r0])
        for a in np.linspace(-r0, r0, 48):
            for h in np.linspace(bas[1] + 1, haut[1], 48):
                dv = np.array([centre[0] - si * a, h, centre[2] + c * a]) - oeil
                tirer(Vector(oeil), Vector(dv / np.linalg.norm(dv)))
    part = envers / max(1, touches)
    if part > ENVERS_MAX * (3 if lointain else 1):
        l = np.median(np.array(lieux), 0); erreurs.append(f"envers visible {part:.1%} vers x={l[0]:.0f} y={-l[2]:.0f} z={l[1]:.0f}")
    return dict(pieces=len(pieces), triangles=len(T), envers=round(part, 4), erreurs=erreurs)


a = sys.argv[sys.argv.index("--") + 1:]
dossier = os.path.join(RACINE, "art/export/carte", a[0]); prefixes = tuple(a[1].split(",")) if len(a) > 1 else ("",)
sortie = os.path.join(dossier, "controle_studio.json")
res = json.load(open(sortie)) if os.path.exists(sortie) else {}; mauvais = 0
for f in sorted(glob.glob(dossier + "/*.glb")):
    nom = os.path.basename(f)[:-4]
    if not nom.startswith(prefixes): continue
    try: r = controler(f, "_LOD" in nom, "interieur" in nom)
    except Exception as e: r = dict(erreurs=[f"illisible : {e}"])
    res[nom] = r; mauvais += bool(r["erreurs"])
    print(f"{'ERREUR' if r['erreurs'] else 'ok    '} {nom:42s} {r.get('pieces')}p {r.get('triangles')}t envers {r.get('envers')} {' ; '.join(r['erreurs'])}", flush=True)
json.dump(dict(sorted(res.items())), open(sortie, "w"), ensure_ascii=False, indent=1)
print("modèles en erreur :", mauvais); sys.exit(1 if mauvais else 0)
