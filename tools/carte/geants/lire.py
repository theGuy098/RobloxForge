"""Lit un plan de bâtiment géant (rbxmx) et ses kits GLB : gabarits, poses, matières, collisions. Lecture seule."""
import json, re, struct, html, os
import numpy as np
RACINE = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
BAT = os.path.join(RACINE, "nouveautés à intégrer", "batiments")

def lignes(t):
    return [[float(v) for v in l.split(",")] for l in t.split(";")] if t else []

def modules(nom):
    x = open(os.path.join(BAT, nom, f"plan_{nom}.rbxmx"), encoding="utf8").read()
    r = {}
    for m in re.finditer(r'<string name="Name">([^<]*)</string><ProtectedString name="Source">(.*?)</ProtectedString>', x, re.S):
        r[m[1]] = html.unescape(m[2])
    return r

def plan(nom):
    ms = modules(nom); b = ms["Base"]
    mats = {}
    for m in re.finditer(r'\["(\w+)"\]=\{([\d.]+),([\d.]+),([\d.]+),"(\w+)",([\d.]+),([\d.]+)(?:,"(\w+)")?\}', b):
        mats[m[1]] = dict(rgb=[float(m[2]), float(m[3]), float(m[4])], mat=m[5], tr=float(m[6]), refl=float(m[7]), var=m[8])
    poses, coll = {}, {}
    for k, s in ms.items():
        if not k.startswith("Secteur_"): continue
        sec = k.split("_")[1]
        bloc = s[s.index("poses="):s.index("collisions=")] if "collisions=" in s else s
        for m in re.finditer(r'(?:\["(\w+)"\]|\b(\w+))="([-\d.,;]*)"', bloc):
            poses.setdefault(m[1] or m[2], []).extend((sec, l) for l in lignes(m[3]))
        c = re.search(r'collisions="([-\d.,;]*)"', s)
        coll.setdefault(sec, []).extend(lignes(c[1]) if c else [])
    return dict(base=b, mats=mats, poses=poses, coll=coll)

CT = {5120: "i1", 5121: "u1", 5122: "<i2", 5123: "<u2", 5125: "<u4", 5126: "<f4"}
NC = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}

def glb(chemin):
    """nom de noeud -> liste (positions monde, triangles, uv, normales, matière)."""
    d = open(chemin, "rb").read(); n = struct.unpack("<I", d[12:16])[0]
    j = json.loads(d[20:20 + n]); bn = d[28 + n:]
    def acc(i):
        a = j["accessors"][i]; v = j["bufferViews"][a["bufferView"]]; k = NC[a["type"]]; t = np.dtype(CT[a["componentType"]])
        o = v.get("byteOffset", 0) + a.get("byteOffset", 0); s = v.get("byteStride", 0)
        if s and s != t.itemsize * k:
            return np.stack([np.frombuffer(bn, t, k, o + s * q) for q in range(a["count"])])
        return np.frombuffer(bn, t, a["count"] * k, o).reshape(a["count"], k)
    r = {}
    def mat(nd):
        if "matrix" in nd: return np.array(nd["matrix"]).reshape(4, 4).T
        m = np.eye(4); q = nd.get("rotation", [0, 0, 0, 1]); x, y, z, w = q
        R = np.array([[1-2*(y*y+z*z), 2*(x*y-z*w), 2*(x*z+y*w)], [2*(x*y+z*w), 1-2*(x*x+z*z), 2*(y*z-x*w)], [2*(x*z-y*w), 2*(y*z+x*w), 1-2*(x*x+y*y)]])
        m[:3, :3] = R * np.array(nd.get("scale", [1, 1, 1])); m[:3, 3] = nd.get("translation", [0, 0, 0]); return m
    def rec(i, M):
        nd = j["nodes"][i]; M = M @ mat(nd)
        if "mesh" in nd:
            for p in j["meshes"][nd["mesh"]]["primitives"]:
                at = p["attributes"]; P = acc(at["POSITION"]).astype(float) @ M[:3, :3].T + M[:3, 3]
                idx = acc(p["indices"]).reshape(-1, 3).astype(int) if "indices" in p else np.arange(len(P)).reshape(-1, 3)
                uv = acc(at["TEXCOORD_0"]) if "TEXCOORD_0" in at else None
                nr = acc(at["NORMAL"]).astype(float) @ np.linalg.inv(M[:3, :3]) if "NORMAL" in at else None
                r.setdefault(nd.get("name", str(i)), []).append((P, idx, uv, nr, p.get("material")))
        for c in nd.get("children", []): rec(c, M)
    sc = j["scenes"][j.get("scene", 0)]
    for i in sc["nodes"]: rec(i, np.eye(4))
    return r, j

def kits(nom):
    m = json.load(open(os.path.join(BAT, nom, "manifeste.json"), encoding="utf8"))
    return m
