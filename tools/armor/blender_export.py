"""Exporte les 108 armures en maillages .glb (Blender headless, module bpy) à partir de tools/armor/spec.py,
et rend une planche d'aperçu. Les maillages sont posés sur un mannequin R15 aux proportions standard.

Format des .glb : un objet maillage par couple (os R15, rôle de couleur), nommé « <id>__<Os>__<rôle> » et
dont l'origine est au centre de l'os (la translation du nœud glTF vaut ce centre). Le contrôle `--check`
relit les .glb exportés (JSON glTF seul, sans Blender) et vérifie noms, pivots, couverture et budget.

Géométrie : primitives construites directement en bmesh (pas d'opérateurs), arrondies (bords en quart de
cercle), bombées (plaques, cuirasses), tissu à plis et ourlet déchiqueté, tubes à anneaux de renfort, dômes
icosphériques et pointes effilées à arête centrale. Niveau de détail choisi par pièce pour rester sous
TRI_BUDGET triangles.

Usage : python3 -m tools.armor.blender_export [--only prefixe] [--sheets] [--sets] [--check]
Sorties : art/armor/glb/<id>.glb, art/armor/preview/*.png"""
import json, math, os, struct, sys
import bpy  # bmesh est fourni par le module bpy : l'import doit suivre celui de bpy
import bmesh
from mathutils import Euler, Matrix, Vector
from . import spec

ROOT = os.path.join(os.path.dirname(__file__), "..", "..", "art", "armor")
S = 1.0  # 1 stud = 1 unité Blender
# os : (taille, centre) du mannequin R15 ; Roblox : Y haut, -Z devant -> Blender : Z haut, -Y devant
BONES = {
    "Head": ((1.3, 1.3, 1.3), (0, 4.5, 0)), "UpperTorso": ((2, 1.6, 1), (0, 3.2, 0)), "LowerTorso": ((2, 0.4, 1), (0, 2.2, 0)),
    "LeftUpperArm": ((1, 1.2, 1), (1.5, 3.5, 0)), "RightUpperArm": ((1, 1.2, 1), (-1.5, 3.5, 0)),
    "LeftLowerLeg": ((1, 1.2, 1), (0.5, 0.8, 0)), "RightLowerLeg": ((1, 1.2, 1), (-0.5, 0.8, 0)),
    "LeftFoot": ((1, 0.3, 1), (0.5, 0.05, 0)), "RightFoot": ((1, 0.3, 1), (-0.5, 0.05, 0)),
    "LeftUpperLeg": ((1, 0.8, 1), (0.5, 1.7, 0)), "RightUpperLeg": ((1, 0.8, 1), (-0.5, 1.7, 0)),
    "LeftLowerArm": ((1, 1.1, 1), (1.5, 2.5, 0)), "RightLowerArm": ((1, 1.1, 1), (-1.5, 2.5, 0)),
    "LeftHand": ((1, 0.3, 1), (1.5, 1.85, 0)), "RightHand": ((1, 0.3, 1), (-1.5, 1.85, 0)),
}
ROLES = ("main", "trim", "glow", "dark", "cloth", "gold", "metal")
BASE = {"tissu": (0.78, 0.75, 0.66), "cuir": (0.43, 0.30, 0.20), "plaque": (0.49, 0.52, 0.58)}
PAL = {  # main teinte, accent, lueur (sRGB 0-1)
    "braise": ((.59, .24, .16), (.92, .51, .20), (1, .67, .27)), "givre": ((.47, .63, .78), (.78, .90, .98), (.59, .86, 1)),
    "foudre": ((.43, .43, .59), (.90, .86, .47), (1, .96, .55)), "ombre": ((.24, .20, .31), (.51, .35, .67), (.75, .43, 1)),
    "lumiere": ((.88, .84, .71), (1, .86, .51), (1, .96, .75)), "sang": ((.47, .12, .16), (.75, .20, .24), (1, .27, .31)),
    "vent": ((.59, .75, .67), (.82, .94, .90), (.67, 1, .86)), "nature": ((.31, .43, .24), (.59, .47, .27), (.59, .90, .39)),
    "pierre": ((.51, .47, .43), (.71, .65, .55), (.86, .75, .47)), "acier": ((.59, .61, .66), (.80, .82, .86), (.86, .92, 1)),
    "arcane": ((.27, .27, .55), (.63, .51, .90), (.59, .71, 1)), "venin": ((.27, .35, .20), (.47, .59, .24), (.59, 1, .35)),
}
TRI_BUDGET = 12000  # triangles maximum par pièce d'armure (tous objets confondus)
SMOOTH_ANGLE = math.radians(40)  # arêtes plus vives que 40° gardées nettes, le reste est lissé
REPORT = []  # (pid, triangles, niveau de détail) pour le contrôle de budget


def to_blender(v):  # (x, y, z) Roblox -> Blender
    return Vector((v[0], -v[2], v[1]))


def mat(name, color, glow=False, rough=0.6, metal=0.0, bump=0.0):
    m = bpy.data.materials.get(name)
    if m:
        return m
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    b = nt.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*color, 1)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    if bump > 0:  # grain de cuir / trame de tissu : bruit en relief léger
        noise = nt.nodes.new("ShaderNodeTexNoise")
        noise.inputs["Scale"].default_value = 45.0
        noise.inputs["Detail"].default_value = 6.0
        bnode = nt.nodes.new("ShaderNodeBump")
        bnode.inputs["Strength"].default_value = bump
        bnode.inputs["Distance"].default_value = 0.02
        nt.links.new(noise.outputs["Fac"], bnode.inputs["Height"])
        nt.links.new(bnode.outputs["Normal"], b.inputs["Normal"])
    if glow:
        b.inputs["Emission Color"].default_value = (*color, 1)
        b.inputs["Emission Strength"].default_value = 2.0
    return m


# ---- géométrie locale (axes Blender : X largeur, Y profondeur, Z hauteur ; origine au centre) -------------
def _cos_axis(n):
    return [-math.cos(math.pi * i / (n - 1)) for i in range(n)]


def _block(dims, k, col):
    """Bloc arrondi : grille de la surface d'un cube dont les bords sont des quarts de cercle (rayon r).
    Plaques et cuirasses bombées (chaque face gonfle au centre, bords fixes). Tissu : plis le long de la
    largeur, amplitude croissante vers l'ourlet, et bord bas déchiqueté (dents)."""
    hs = [d / 2 for d in dims]
    dmax = max(dims)
    thin = min(range(3), key=lambda a: dims[a])
    plate = dims[thin] < 0.45 * dmax
    cloth = col == "cloth"
    n = 3 + 2 * k
    ns = [n if d >= 0.5 * dmax else min(n, 5) for d in dims]
    r = min(0.085, 0.42 * min(dims))
    pleat_w = None
    if cloth and thin != 2:  # tissu suspendu : pli le long de l'axe horizontal non épais
        pleat_w = [a for a in range(3) if a not in (thin, 2)][0]
        ns[pleat_w] = n + 4
    grid = [[c * hs[a] for c in _cos_axis(ns[a])] for a in range(3)]
    frac = 0.0 if cloth else (0.22 if plate else 0.1)
    bulge = [min(frac * min(hs[b] for b in range(3) if b != a), 0.6 * hs[a]) for a in range(3)]
    amp = min(0.03, 0.8 * hs[thin])
    npl = max(2, round(2 * hs[pleat_w] / 0.28)) if pleat_w is not None else 0
    teeth = max(3, round(2 * hs[pleat_w] / 0.14)) if pleat_w is not None else 0
    idx, verts = {}, []

    def vert(i, j, kk):
        key = (i, j, kk)
        if key in idx:
            return idx[key]
        v = (grid[0][i], grid[1][j], grid[2][kk])
        inner = [max(-(hs[a] - r), min(hs[a] - r, v[a])) for a in range(3)]
        d = [v[a] - inner[a] for a in range(3)]
        L = math.sqrt(sum(x * x for x in d))
        p = [inner[a] + d[a] * (r / L) for a in range(3)] if L > 1e-9 else list(v)
        q = list(p)
        for a in range(3):  # bombement : déplacement le long de la normale, nul sur les bords
            if bulge[a] > 0 and p[a] != 0:
                w = 1.0
                for b in range(3):
                    if b != a:
                        w *= max(0.0, 1 - (p[b] / hs[b]) ** 2)
                q[a] += (1 if p[a] > 0 else -1) * bulge[a] * w
        if pleat_w is not None:  # plis : sinusoïde le long de la largeur, plus marqués vers le bas
            wv = 0.35 + 0.65 * (hs[2] - p[2]) / (2 * hs[2])
            q[thin] += amp * math.sin(math.pi * npl * p[pleat_w] / hs[pleat_w]) * wv
            if p[2] <= -hs[2] + 1e-6:  # ourlet : dents triangulaires
                x = (p[pleat_w] / (2 * hs[pleat_w]) + 0.5) * teeth
                q[2] -= 0.08 * (1 - abs((x % 1.0) * 2 - 1))
        verts.append(tuple(q))
        idx[key] = len(verts) - 1
        return idx[key]

    faces = []
    for a in range(3):  # six faces du cube d'indices, quad par quad
        b, c = [x for x in range(3) if x != a]
        for side in (0, ns[a] - 1):
            for u in range(ns[b] - 1):
                for w in range(ns[c] - 1):
                    quad = []
                    for du, dw in ((0, 0), (1, 0), (1, 1), (0, 1)):
                        ind = [0, 0, 0]
                        ind[a], ind[b], ind[c] = side, u + du, w + dw
                        quad.append(vert(*ind))
                    faces.append(quad)
    return verts, faces


_ICO = {}


def _icosphere(sub):
    """Icosphère de diamètre 1 (mise en cache)."""
    if sub not in _ICO:
        tmp = bmesh.new()
        bmesh.ops.create_icosphere(tmp, subdivisions=sub, radius=0.5)  # diamètre 1
        ids = {v: i for i, v in enumerate(tmp.verts)}
        _ICO[sub] = ([tuple(v.co) for v in tmp.verts], [tuple(ids[v] for v in f.verts) for f in tmp.faces])
        tmp.free()
    return _ICO[sub]


def _ball(ax, ay, az, sub):
    vs, fs = _icosphere(sub)
    return [(x * ax, y * ay, z * az) for x, y, z in vs], fs


def _tube(length, ry, rz, k):
    """Tube d'axe X à section elliptique fuselée : lèvres biseautées aux extrémités, anneaux de renfort
    (léger renflement en deux cercles rapprochés) à mi-longueur si le tube est assez long."""
    S_ = (8, 12, 16, 20)[k]
    nint = (0, 1, 2, 3)[k]
    dl = 0.12
    rings = [(-1.0, 0.84), (-1 + dl, 0.98), (1 - dl, 0.98), (1.0, 0.84)]
    for i in range(nint):
        rings.append(((-1 + 2 * dl) + (2 - 4 * dl) * (i + 1) / (nint + 1), 1.0))
    if k >= 1 and length >= 0.45:
        for t0 in (-0.5, 0.5):
            rings += [(t0 - 0.04, 1.0), (t0, 1.06), (t0 + 0.04, 1.0)]
    rings.sort()
    verts, faces, rows = [], [], []
    for t, s in rings:
        s *= 1 - 0.05 * t * t
        row = []
        for i in range(S_):
            th = 2 * math.pi * i / S_
            verts.append((t * length / 2, ry * s * math.cos(th), rz * s * math.sin(th)))
            row.append(len(verts) - 1)
        rows.append(row)
    for a, b in zip(rows, rows[1:]):
        for i in range(S_):
            j = (i + 1) % S_
            faces.append((a[i], a[j], b[j], b[i]))
    for t, row in ((rings[0][0], rows[0]), (rings[-1][0], rows[-1])):
        c = len(verts)
        verts.append((t * length / 2, 0.0, 0.0))
        for i in range(S_):
            faces.append((c, row[(i + 1) % S_], row[i]))
    return verts, faces


def _spike(dims, k):
    """Pointe effilée (apex vers +Z) : sections superelliptiques qui se referment, avec une arête centrale
    (renflement au milieu des grandes faces)."""
    ax, ay, az = dims
    S_ = (8, 12, 16, 20)[k]
    J = (3, 4, 6, 8)[k]
    hx, hy, hz = ax / 2, ay / 2, az / 2
    expo = 2.4
    verts, faces, rows = [], [], []
    for j in range(J):
        u = j / J
        s = (1 - u) ** 0.85
        row = []
        for i in range(S_):
            th = 2 * math.pi * i / S_
            c, sn = math.cos(th), math.sin(th)
            cx = math.copysign(abs(c) ** (2 / expo), c)
            cy = math.copysign(abs(sn) ** (2 / expo), sn)
            ridge = 1 + 0.15 * (1 - abs(cy))
            verts.append((hx * s * cx * ridge, hy * s * cy, -hz + az * u))
            row.append(len(verts) - 1)
        rows.append(row)
    base = len(verts)
    verts.append((0.0, 0.0, -hz))
    apex = len(verts)
    verts.append((0.0, 0.0, hz))
    for i in range(S_):
        j = (i + 1) % S_
        faces.append((base, rows[0][j], rows[0][i]))
        faces.append((rows[-1][i], rows[-1][j], apex))
    for a, b in zip(rows, rows[1:]):
        for i in range(S_):
            j = (i + 1) % S_
            faces.append((a[i], a[j], b[j], b[i]))
    return verts, faces


def _dims(p):
    """Dimensions Blender (X, Y profondeur, Z hauteur) d'une primitive, en unités absolues."""
    size, _ = BONES[p["bone"]]
    return (p["size"][0] * size[0], p["size"][2] * size[2], p["size"][1] * size[1])


def _shape(p, dims, k):
    if p["shape"] == "ball":
        return _ball(*dims, sub=(1, 1, 2, 2)[k])
    if p["shape"] == "cylinder":  # axe X, longueur dims[0]
        return _tube(dims[0], dims[1] / 2, dims[2] / 2, k)
    if p["shape"] == "wedge":
        return _spike(dims, k)
    return _block(dims, k, p["col"])


def _rivet_points(dims):
    """Rivets sur la face avant d'une plaque dorée large : 2 à 4 points, en coordonnées locales."""
    thin = min(range(3), key=lambda a: dims[a])
    if dims[thin] >= 0.45 * max(dims):
        return []
    wide = sorted((a for a in range(3) if a != thin), key=lambda a: -dims[a])
    L, W = wide
    if dims[L] < 0.5 or dims[W] < 0.3:
        return []
    hs = [d / 2 for d in dims]
    rr = max(0.025, min(0.04, 0.3 * hs[thin]))
    out = []
    lat = (-0.8, 0.8) if dims[W] >= 0.6 else (0.0,)
    for e in (-0.8, 0.8):
        for q in lat:
            c = [0.0, 0.0, 0.0]
            c[thin], c[L], c[W] = hs[thin], e * hs[L], q * hs[W]
            out.append((c, rr))
    return out


def _placement(p):
    """Matrice locale -> repère de l'os : translation (centre de la primitive relatif au centre de l'os) @ rotation."""
    size, ct = BONES[p["bone"]]
    pos = (ct[0] + p["pos"][0] * size[0], ct[1] + p["pos"][1] * size[1], ct[2] + p["pos"][2] * size[2])
    off = to_blender(pos) - to_blender(ct)
    if any(p["rot"]):
        rx, ry, rz = (math.radians(a) for a in p["rot"])
        R = Euler((rx, -rz, ry), "XYZ").to_matrix().to_4x4()
    else:
        R = Matrix.Identity(4)
    return Matrix.Translation(off) @ R


def _material_spec(material, theme, p):
    pal = PAL[theme]
    col = {"main": tuple(a * 0.5 + b * 0.5 for a, b in zip(BASE[material], pal[0])) if material != "plaque" else tuple(a * 0.78 + b * 0.22 for a, b in zip(BASE[material], pal[0])),
           "trim": pal[1], "glow": pal[2], "dark": tuple(0.13 * 0.75 + c * 0.25 for c in pal[0]),
           "cloth": tuple(c * 0.85 for c in pal[0]), "gold": (0.84, 0.69, 0.31), "metal": BASE["plaque"]}[p["col"]]
    glow = bool(p["glow"])
    metallic = p["col"] in ("gold", "metal") or (material == "plaque" and not glow and p["col"] != "cloth")
    if material == "plaque":
        rough = 0.3 if metallic else 0.5
    elif material == "cuir":
        rough = 0.7
    else:
        rough = 0.88
    bump = 0.0 if glow else {"plaque": 0.03, "cuir": 0.28}.get(material, 0.1)
    name = f"{material}_{theme}_{p['col']}_{int(glow)}"
    return (name, col, glow, rough, 0.9 if metallic else 0.0, bump)


# ---- déformation anatomique (appliquée à tous les sommets, en repère de l'os) -------------------------
EPS = 0.03  # décollement des détails (liserés, rivets, gravures) hors de la surface du corps
FOOT_BONES = ("LeftFoot", "RightFoot")


def _smooth(points, t):
    """Interpolation cosinus entre des points (t, valeur), t borné à [-1, 1]."""
    t = max(-1.0, min(1.0, t))
    for (t0, v0), (t1, v1) in zip(points, points[1:]):
        if t <= t1:
            u = 0.0 if t1 == t0 else (t - t0) / (t1 - t0)
            return v0 + (v1 - v0) * (1 - math.cos(math.pi * u)) / 2
    return points[-1][1]


_ARM_UP = dict(beta=0.9, sx=[(-1, 0.84), (-0.3, 0.9), (0.5, 1.0), (1, 0.96)], sy=[(-1, 0.84), (0, 0.9), (0.6, 0.98), (1, 0.96)],
               fb=[(-1, 0.0), (0.2, 0.04), (0.6, 0.05), (1, 0.01)], bk=[(-1, 0.0), (1, 0.0)])
_ARM_LO = dict(beta=0.9, sx=[(-1, 0.8), (-0.25, 0.86), (0.3, 0.95), (1, 0.9)], sy=[(-1, 0.8), (-0.25, 0.86), (0.3, 0.95), (1, 0.9)],
               fb=[(-1, 0.01), (0.3, 0.03), (1, 0.0)], bk=[(-1, 0.0), (1, 0.0)])
_HAND = dict(beta=0.9, sx=[(-1, 0.8), (1, 0.95)], sy=[(-1, 0.85), (1, 0.95)], fb=[(-1, 0.0), (1, 0.0)], bk=[(-1, 0.0), (1, 0.0)])
_THIGH = dict(beta=0.9, sx=[(-1, 0.84), (-0.2, 0.95), (0.5, 1.02), (1, 1.0)], sy=[(-1, 0.84), (0, 0.95), (1, 1.0)],
              fb=[(-1, 0.01), (0.5, 0.03), (1, 0.0)], bk=[(-1, 0.0), (0.5, 0.01), (1, 0.0)])
_SHIN = dict(beta=0.9, sx=[(-1, 0.8), (-0.4, 0.84), (0.2, 0.95), (0.6, 0.98), (1, 0.9)], sy=[(-1, 0.8), (-0.3, 0.84), (0.3, 0.95), (1, 0.92)],
             fb=[(-1, 0.0), (1, 0.0)], bk=[(-1, 0.0), (-0.2, 0.01), (0.3, 0.05), (0.7, 0.04), (1, 0.0)])
# Profils par os : beta = arrondissement (1 = ellipsoïde, plus petit = plus carré) ; sx/sy = largeur et
# profondeur selon la hauteur normalisée (-1 bas, +1 haut) ; fb/bk = bombement avant (+Y, face) / arrière (-Y).
PROFILE = {
    "Head": dict(beta=0.55, sx=[(-1, 0.84), (-0.3, 0.92), (0.4, 1.02), (1, 0.98)], sy=[(-1, 0.9), (0, 1.0), (1, 0.95)],
                 fb=[(-1, 0.06), (0, 0.04), (1, -0.02)], bk=[(-1, 0.0), (0.2, 0.08), (0.7, 0.14), (1, 0.08)]),
    "UpperTorso": dict(beta=0.7, sx=[(-1, 0.82), (-0.3, 0.9), (0.3, 1.0), (0.75, 1.06), (1, 0.96)],
                       sy=[(-1, 0.8), (0, 0.86), (0.5, 0.98), (1, 0.9)],
                       fb=[(-1, 0.02), (0, 0.1), (0.5, 0.13), (1, 0.03)], bk=[(-1, 0.0), (0, 0.02), (0.4, 0.08), (0.8, 0.06), (1, 0.0)]),
    "LowerTorso": dict(beta=0.7, sx=[(-1, 1.0), (0, 0.92), (1, 0.84)], sy=[(-1, 0.92), (0, 0.86), (1, 0.8)],
                       fb=[(-1, 0.04), (1, 0.0)], bk=[(-1, 0.04), (1, 0.0)]),
}
for _side in ("Left", "Right"):
    PROFILE[_side + "UpperArm"] = _ARM_UP
    PROFILE[_side + "LowerArm"] = _ARM_LO
    PROFILE[_side + "Hand"] = _HAND
    PROFILE[_side + "UpperLeg"] = _THIGH
    PROFILE[_side + "LowerLeg"] = _SHIN


def _warp(bone, p):
    """Déformation anatomique d'un point (repère de l'os, unités absolues) : effilements le long de la hauteur,
    bombements avant/arrière, puis arrondissement superelliptique (p * (Linf/L2)^beta : boîte -> ellipsoïde)."""
    size, _ = BONES[bone]
    H = (size[0] / 2, size[2] / 2, size[1] / 2)
    x, y, z = p.x / H[0], p.y / H[1], p.z / H[2]
    if bone in FOOT_BONES:  # pied : pointe plus étroite vers l'avant (+Y), voûte plantaire, talon arrondi
        x *= _smooth([(-1, 0.94), (0, 1.0), (1, 0.7)], y)
        z += 0.3 * max(0.0, 1 - y * y) * max(0.0, 1 - x * x) * max(0.0, -z)
        beta = 0.6
    else:
        pr = PROFILE[bone]
        x *= _smooth(pr["sx"], z)
        y *= _smooth(pr["sy"], z)
        lat = max(0.0, 1 - x * x)
        front = min(1.0, max(0.0, (1 + y) / 2))
        back = min(1.0, max(0.0, (1 - y) / 2))
        y += (_smooth(pr["fb"], z) * front - _smooth(pr["bk"], z) * back) * lat
        beta = pr["beta"]
    L2 = math.sqrt(x * x + y * y + z * z)
    Li = max(abs(x), abs(y), abs(z))
    if L2 > 1e-9:
        g = (Li / L2) ** beta
        x, y, z = x * g, y * g, z * g
    return Vector((x * H[0], y * H[1], z * H[2]))


def _deform(bone, p, eps):
    """Déforme un point puis, pour les détails (eps > 0), le décolle de la surface le long de sa direction."""
    w = _warp(bone, p)
    if eps:
        size, _ = BONES[bone]
        n = Vector((w.x / (size[0] / 2), w.y / (size[2] / 2), w.z / (size[1] / 2)))
        if n.length > 1e-9:
            w = w + n.normalized() * eps
    return w


def _emit(bm, verts, faces, M, midx, bone, eps=0.0):
    bv = [bm.verts.new(tuple(_deform(bone, M @ Vector(v), eps))) for v in verts]
    new = []
    for f in faces:
        try:
            face = bm.faces.new([bv[i] for i in f])
        except ValueError:
            continue
        face.material_index = midx
        new.append(face)
    if new:
        bmesh.ops.recalc_face_normals(bm, faces=new)


def _extras(pid, parts):
    """Compléments de forme hors spec : protège-nuque et paragnathides du heaume de plaque."""
    _, material, slot, _ = pid.split("_")
    if material == "plaque" and slot == "casque":
        return parts + [spec.O("Head", (0, -0.42, 0.42), (1.0, 0.7, 0.8), "main"),
                        spec.O("Head", (0.5, -0.36, -0.12), (0.42, 0.7, 0.6), "main"),
                        spec.O("Head", (-0.5, -0.36, -0.12), (0.42, 0.7, 0.6), "main")]
    return parts


def _assemble(pid, parts, material, theme, k):
    """Un objet par couple (os, rôle). Renvoie les descriptions d'objets prêtes à créer."""
    parts = _extras(pid, parts)
    groups = {}
    for p in parts:
        groups.setdefault((p["bone"], p["col"]), []).append(p)
    out = []
    for (bone, role), plist in groups.items():
        bm = bmesh.new()
        mats = []
        for p in plist:
            dims = _dims(p)
            kp = min(k, 1) if max(dims) < 0.3 else k  # petites pièces : détail réduit
            spec_m = _material_spec(material, theme, p)
            if spec_m[0] not in [m[0] for m in mats]:
                mats.append(spec_m)
            midx = [m[0] for m in mats].index(spec_m[0])
            M = _placement(p)
            verts, faces = _shape(p, dims, kp)
            eps = 0.0 if p["col"] == "main" else EPS
            _emit(bm, verts, faces, M, midx, p["bone"], eps)
            if p["col"] == "gold" and kp >= 1:
                for c, rr in _rivet_points(dims):
                    rv, rf = _ball(2 * rr, 2 * rr, 2 * rr, 1)
                    rv = [(x + c[0], y + c[1], z + c[2]) for x, y, z in rv]
                    _emit(bm, rv, rf, M, midx, p["bone"], EPS)
        for f in bm.faces:
            f.smooth = True
        bm.normal_update()
        for e in bm.edges:
            fs = e.link_faces
            e.smooth = len(fs) == 2 and fs[0].normal.angle(fs[1].normal) < SMOOTH_ANGLE
        out.append({"name": f"{pid}__{bone}__{role}", "bone": bone, "role": role, "bm": bm, "mats": mats,
                    "loc": to_blender(BONES[bone][1])})
    return out


def _tris(groups):
    return sum(len(f.verts) - 2 for g in groups for f in g["bm"].faces)


def build(pid, parts, clear=True):
    """Crée les objets de la pièce (un par os et par rôle) dans la scène et renvoie la liste."""
    if clear:
        for o in list(bpy.data.objects):
            if o.name not in ("sun", "cam"):
                bpy.data.objects.remove(o, do_unlink=True)
    _, material, _, idx = pid.split("_")
    theme = spec.THEMES[int(idx) - 1]
    for k in (3, 2, 1, 0):  # le plus détaillé qui tient dans le budget
        groups = _assemble(pid, parts, material, theme, k)
        tris = _tris(groups)
        if tris <= TRI_BUDGET or k == 0:
            break
        for g in groups:
            g["bm"].free()
    REPORT.append((pid, tris, k))
    objs = []
    for g in groups:
        me = bpy.data.meshes.new(g["name"])
        g["bm"].to_mesh(me)
        g["bm"].free()
        for m in g["mats"]:
            me.materials.append(mat(*m))
        o = bpy.data.objects.new(g["name"], me)
        o.location = g["loc"]
        bpy.context.scene.collection.objects.link(o)
        objs.append(o)
    return objs


def export(pid, parts, glb_dir):
    objs = build(pid, parts)
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.export_scene.gltf(filepath=os.path.join(glb_dir, pid + ".glb"), export_format="GLB", use_selection=True, export_apply=True)


def sheets():
    os.makedirs(os.path.join(ROOT, "preview"), exist_ok=True)
    for mat_name in spec.MATERIALS:
        for slot in spec.SLOTS:
            ids = [f"armure_{mat_name}_{slot}_{i:02d}" for i in range(1, 13)]
            render_sheet(ids, os.path.join(ROOT, "preview", f"{mat_name}_{slot}.png"), 224)


def render_sets(out_dir, size=520):
    """Rendu d'ensembles complets (casque + plastron + bottes) sur mannequin, vus de trois quarts."""
    from PIL import Image
    os.makedirs(out_dir, exist_ok=True)
    scene = bpy.context.scene
    _setup_render(scene, 32, size)
    allp = spec.pieces()
    tiles = []
    for mat_name in spec.MATERIALS:
        for idx in (1, 2, 5, 11):
            first = True
            for slot in spec.SLOTS:
                pid = f"armure_{mat_name}_{slot}_{idx:02d}"
                build(pid, allp[pid], clear=first)
                first = False
            _mannequin()
            cam = _camera(scene)
            cam.data.ortho_scale = 7.2
            center = Vector((0, 0, 2.6))
            cam.location = center + Vector((-4.5, 8.0, 1.2))  # trois quarts avant
            cam.rotation_euler = (center - cam.location).to_track_quat("-Z", "Y").to_euler()
            scene.camera = cam
            path = os.path.join(out_dir, f"_{mat_name}_{idx}.png")
            scene.render.filepath = path
            bpy.ops.render.render(write_still=True)
            tiles.append(Image.open(path).convert("RGB"))
            os.remove(path)
    cols = 4
    sheet = Image.new("RGB", (cols * size, ((len(tiles) + cols - 1) // cols) * size))
    for i, t in enumerate(tiles):
        sheet.paste(t, ((i % cols) * size, (i // cols) * size))
    sheet.save(os.path.join(out_dir, "ensembles.png"))


def _setup_render(scene, samples, size):
    scene.render.engine = "CYCLES"  # pas de GPU ici : Cycles CPU, peu d'échantillons
    scene.cycles.device = "CPU"
    scene.cycles.samples = samples
    scene.cycles.use_denoising = False
    scene.render.resolution_x = scene.render.resolution_y = size
    scene.render.film_transparent = False
    if scene.world is None:
        scene.world = bpy.data.worlds.new("w")
    scene.world.use_nodes = True
    bg = scene.world.node_tree.nodes["Background"]
    bg.inputs["Color"].default_value = (0.16, 0.17, 0.2, 1)
    bg.inputs["Strength"].default_value = 1.2
    if "sun" not in bpy.data.objects:
        sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
        sun.data.energy = 4
        sun.rotation_euler = (math.radians(50), 0, math.radians(-35))
        scene.collection.objects.link(sun)
    if "key" not in bpy.data.objects:  # studio : lumière clé (avant-gauche), contre-jour et lumière de remplissage
        for nm, loc, energy, sz in (("key", (-4.0, 6.0, 6.0), 900, 5.0), ("rim", (5.0, -5.0, 5.0), 500, 4.0),
                                    ("fill", (0.0, 7.0, 1.0), 250, 8.0)):
            ld = bpy.data.lights.new(nm, "AREA")
            ld.energy, ld.size = energy, sz
            lo = bpy.data.objects.new(nm, ld)
            lo.location = Vector(loc)
            lo.rotation_euler = (-Vector(loc).normalized()).to_track_quat("-Z", "Y").to_euler()
            scene.collection.objects.link(lo)


def _mannequin():
    """Mannequin gris déformé comme les armures (aperçu seulement, hors export)."""
    for name, (sz, ct) in BONES.items():
        verts, faces = _block((sz[0], sz[2], sz[1]), 5, "main")
        bm = bmesh.new()
        _emit(bm, verts, faces, Matrix.Identity(4), 0, name)
        for f in bm.faces:
            f.smooth = True
        for e in bm.edges:
            fs = e.link_faces
            e.smooth = len(fs) == 2 and fs[0].normal.angle(fs[1].normal) < SMOOTH_ANGLE
        me = bpy.data.meshes.new("mannequin_" + name)
        bm.to_mesh(me)
        bm.free()
        me.materials.append(mat("mannequin", (0.35, 0.33, 0.32)))
        o = bpy.data.objects.new("mannequin_" + name, me)
        o.location = to_blender(ct)
        bpy.context.scene.collection.objects.link(o)


def _camera(scene):
    cam = bpy.data.objects.get("cam") or bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    if "cam" not in scene.objects:
        scene.collection.objects.link(cam)
    cam.data.type = "ORTHO"
    return cam


def render_sheet(pids, out_png, size=256):
    """Planche d'aperçu : chaque pièce vue de trois quarts (rendu Cycles CPU)."""
    from PIL import Image
    tmp = os.path.join(ROOT, "preview", "_tmp")
    os.makedirs(tmp, exist_ok=True)
    scene = bpy.context.scene
    _setup_render(scene, 24, size)
    tiles = []
    allp = spec.pieces()
    for pid in pids:
        objs = build(pid, allp[pid])
        _mannequin()
        bpy.context.view_layer.update()
        corners = [o.matrix_world @ Vector(c) for o in objs for c in o.bound_box]
        mn = Vector((min(c.x for c in corners), min(c.y for c in corners), min(c.z for c in corners)))
        mx = Vector((max(c.x for c in corners), max(c.y for c in corners), max(c.z for c in corners)))
        center, dim = (mn + mx) / 2, max((mx - mn).length, 1.0)
        cam = _camera(scene)
        cam.data.ortho_scale = max(dim * 1.6, 3.0)
        cam.location = center + Vector((-dim * 0.9, dim * 2.0, dim * 0.5))  # face avant = +Y (Roblox -Z)
        cam.rotation_euler = (center - cam.location).to_track_quat("-Z", "Y").to_euler()
        scene.camera = cam
        path = os.path.join(tmp, pid + ".png")
        scene.render.filepath = path
        bpy.ops.render.render(write_still=True)
        tiles.append(Image.open(path).convert("RGB"))
    cols = 4
    rows = (len(tiles) + cols - 1) // cols
    sheet = Image.new("RGB", (cols * size, rows * size))
    for i, t in enumerate(tiles):
        sheet.paste(t, ((i % cols) * size, (i // cols) * size))
    sheet.save(out_png)


# ---- contrôle des .glb exportés (lecture du JSON glTF, sans Blender) --------------------------------------
OS_VALIDES = tuple(BONES)


def _read_glb_json(path):
    with open(path, "rb") as f:
        data = f.read()
    magic, _version, _length = struct.unpack_from("<4sII", data, 0)
    if magic != b"glTF":
        raise ValueError("pas un .glb")
    clen, ctype = struct.unpack_from("<II", data, 12)
    if ctype != 0x4E4F534A:  # 'JSON'
        raise ValueError("premier chunk non JSON")
    return json.loads(data[20:20 + clen].decode("utf-8"))


def check_glb(path, pid, parts):
    """Renvoie la liste des erreurs d'un .glb : noms « <id>__<Os>__<rôle> », un objet par couple,
    pivot = centre de l'os, couverture complète des couples de la spec, budget de triangles."""
    errs = []
    g = _read_glb_json(path)
    expected = {(p["bone"], p["col"]) for p in parts}
    seen = set()
    tris = 0
    for node in g.get("nodes", []):
        if "mesh" not in node:
            continue
        name = node.get("name", "")
        pre = pid + "__"
        if not name.startswith(pre):
            errs.append(f"nom sans préfixe « {pre} » : {name}")
            continue
        rest = name[len(pre):].split("__")
        if len(rest) != 2 or rest[0] not in OS_VALIDES or rest[1] not in ROLES:
            errs.append(f"nom invalide : {name}")
            continue
        bone, role = rest
        if (bone, role) in seen:
            errs.append(f"doublon : {name}")
        seen.add((bone, role))
        t = node.get("translation", [0.0, 0.0, 0.0])
        ct = BONES[bone][1]
        if max(abs(t[i] - ct[i]) for i in range(3)) > 1e-4:
            errs.append(f"pivot hors du centre de l'os pour {name} : {t} au lieu de {list(ct)}")
        for prim in g["meshes"][node["mesh"]]["primitives"]:
            acc = prim.get("indices")
            count = g["accessors"][acc]["count"] if acc is not None else g["accessors"][prim["attributes"]["POSITION"]]["count"]
            tris += count // 3
    if seen != expected:
        errs.append(f"couples manquants : {sorted(expected - seen)[:5]} ; en trop : {sorted(seen - expected)[:5]}")
    if tris > TRI_BUDGET:
        errs.append(f"budget dépassé : {tris} triangles > {TRI_BUDGET}")
    return errs, tris


def check_all(only=""):
    glb = os.path.join(ROOT, "glb")
    allp = spec.pieces()
    bad = 0
    worst = 0
    for pid, parts in allp.items():
        if only and not pid.startswith(only):
            continue
        path = os.path.join(glb, pid + ".glb")
        if not os.path.exists(path):
            print("absent :", path)
            bad += 1
            continue
        errs, tris = check_glb(path, pid, parts)
        worst = max(worst, tris)
        for e in errs:
            print(pid, ":", e)
        bad += bool(errs)
    print(f"contrôle : {bad} pièce(s) en erreur ; triangles max par pièce : {worst} (budget {TRI_BUDGET})")
    return bad


def main():
    if "--check" in sys.argv:
        only = sys.argv[sys.argv.index("--only") + 1] if "--only" in sys.argv else ""
        sys.exit(1 if check_all(only) else 0)
    if "--sets" in sys.argv:
        render_sets(os.path.join(ROOT, "preview"))
        return
    if "--sheets" in sys.argv:
        sheets()
        return
    only = sys.argv[sys.argv.index("--only") + 1] if "--only" in sys.argv else ""
    glb = os.path.join(ROOT, "glb")
    os.makedirs(glb, exist_ok=True)
    n = 0
    for pid, parts in spec.pieces().items():
        if only and not pid.startswith(only):
            continue
        export(pid, parts, glb)
        n += 1
    over = [r for r in REPORT if r[1] > TRI_BUDGET]
    print(n, "maillages exportés ; triangles max :", max((r[1] for r in REPORT), default=0),
          "; niveaux réduits :", sum(1 for r in REPORT if r[2] < 3), "; hors budget :", len(over))


if __name__ == "__main__":
    main()
