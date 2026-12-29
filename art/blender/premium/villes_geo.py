"""Socle géométrique de la famille `ville` (agent immeubles) : Python pur, sans Blender.

Repère de construction : 1 unité = 1 stud, Z haut, façade vers -Y, X vers la droite vue de la rue, sol à z = 0.
Repère Studio (catalogue) : (x, y, z) devient (-x, z, y), avant = -Z. L'import de Roblox fait un demi-tour : le GLB est donc
écrit avec l'avant à +Z. Les couleurs COLOR_0 sont écrites en sRGB direct (mesuré dans Studio le 22 décembre).
Un bâtiment = 3 pièces (Murs, Toit, Vitres) en couleurs par sommet, plus une version `_loin` d'une seule pièce.
Le même code produit les deux : en mode `lo`, seules les faces qui portent une priorité `pr` sont gardées, les plus
importantes d'abord, jusqu'au plafond de triangles.
"""
import json
import math
import random
import struct

import numpy as np

LOIN_MAX = 120
PARTS = ("Murs", "Toit", "Vitres")


def mul(c, k):
    return tuple(max(0.0, min(255.0, v * k)) for v in c)


def mix(a, b, t):
    return tuple(x + (y - x) * t for x, y in zip(a, b))


def vadd(a, b):
    return (a[0] + b[0], a[1] + b[1], a[2] + b[2])


def vsub(a, b):
    return (a[0] - b[0], a[1] - b[1], a[2] - b[2])


def vmul(a, k):
    return (a[0] * k, a[1] * k, a[2] * k)


def cross(a, b):
    return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])


def dot(a, b):
    return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]


def unit(a):
    n = math.sqrt(dot(a, a)) or 1.0
    return vmul(a, 1 / n)


def lerp(a, b, t):
    return tuple(x + (y - x) * t for x, y in zip(a, b))


class B:
    """Accumulateur de faces. q = niveau d'économie (0 = tout), lo = version lointaine."""

    def __init__(self, seed, q=0, lo=False):
        self.rng = random.Random(seed)
        self.q, self.lo = q, lo
        self.faces = {p: [] for p in PARTS}
        self.far = []

    def poly(self, part, pts, cols, pr=None, dbl=False):
        """Polygone convexe, sens trigonométrique vu de l'extérieur. cols : une couleur ou une par sommet."""
        if self.lo and pr is None:
            return
        if not isinstance(cols[0], (tuple, list)):
            cols = [cols] * len(pts)
        p2, c2 = [], []
        for p, c in zip(pts, cols):
            if p2 and max(abs(p[i] - p2[-1][i]) for i in range(3)) < 1e-4:
                continue
            p2.append(p)
            c2.append(c)
        while len(p2) > 1 and max(abs(p2[0][i] - p2[-1][i]) for i in range(3)) < 1e-4:
            p2.pop()
            c2.pop()
        if len(p2) < 3:
            return
        out = [(p2, c2)]
        if dbl:
            nr = vmul(unit(cross(vsub(p2[1], p2[0]), vsub(p2[2], p2[0]))), -0.04)  # envers décalé : pas de faces confondues
            out.append(([vadd(p, nr) for p in p2[::-1]], [mul(c, 0.72) for c in c2[::-1]]))
        if self.lo:
            self.far.append((pr, len(self.far), out))
        else:
            self.faces[part] += out

    def finish(self):
        if self.lo:
            left, kept = LOIN_MAX, []
            for _, _, out in sorted(self.far, key=lambda e: (e[0], e[1])):
                n = sum(len(p) - 2 for p, _ in out)
                if n <= left:
                    kept += out
                    left -= n
            return {"loin": kept}
        return {k: v for k, v in self.faces.items() if v}


def tris(parts):
    return sum(len(p) - 2 for fs in parts.values() for p, _ in fs)


def _vus_de_dos(tri, grille):
    """Triangles dont Roblox montrerait l'envers : première face rencontrée vue de dos, 8 côtés, à hauteur et d'en haut."""
    dirs = [(x, y, z) for x in (-1, 0, 1) for y in (-1, 0, 1) for z in (-0.12, 0, 1) if x or y or z == 1]
    total = np.zeros(len(tri), int)
    for d in dirs:
        d = np.array(d, float) + (0.07, -0.09, 0.05)  # même léger décalage que tools/verifier_faces.py
        d /= np.linalg.norm(d)
        u = np.cross((0, 0, 1) if abs(d[2]) < 0.9 else (1, 0, 0), d)
        u /= np.linalg.norm(u)
        p = np.stack([tri @ u, tri @ np.cross(d, u), tri @ d], -1)
        mini = p[..., :2].reshape(-1, 2).min(0)
        p[..., :2] = (p[..., :2] - mini) * ((grille - 1) / (p[..., :2].reshape(-1, 2).max(0) - mini).max())
        aire = (p[:, 1, 0] - p[:, 0, 0]) * (p[:, 2, 1] - p[:, 0, 1]) - (p[:, 2, 0] - p[:, 0, 0]) * (p[:, 1, 1] - p[:, 0, 1])
        bas = np.maximum(np.ceil(p[..., :2].min(1)), 0).astype(int)
        haut = np.minimum(np.floor(p[..., :2].max(1)), grille - 1).astype(int)
        fond, qui = np.full((grille, grille), -np.inf), np.full((grille, grille), -1)
        for i in np.flatnonzero((np.abs(aire) > 1e-6) & (haut >= bas).all(1)):
            a, b, c = p[i]
            (x0, y0), (x1, y1) = bas[i], haut[i]
            X, Y = np.arange(x0, x1 + 1)[None, :], np.arange(y0, y1 + 1)[:, None]
            w1 = ((X - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (Y - a[1])) / aire[i]
            w2 = ((b[0] - a[0]) * (Y - a[1]) - (X - a[0]) * (b[1] - a[1])) / aire[i]
            prof = a[2] + w1 * (b[2] - a[2]) + w2 * (c[2] - a[2])
            z, q = fond[y0:y1 + 1, x0:x1 + 1], qui[y0:y1 + 1, x0:x1 + 1]
            gagne = (w1 >= 0) & (w2 >= 0) & (w1 + w2 <= 1) & (prof > z + (-1e-4 if aire[i] > 0 else 1e-4))
            z[gagne] = prof[gagne]
            q[gagne] = i
        vus = qui[qui >= 0]
        total += np.bincount(vus[aire[vus] < 0], minlength=len(tri))
    return total


def fermer(parts, grille=200, passes=2, seuil=4):
    """Referme les bords : toute face vue de dos (seuil = pixels, toutes vues) reçoit son envers, décalé de 0,02.
    Rien n'est retiré ni déplacé ; les nouveaux sommets restent dans l'encombrement d'origine."""
    pts = [p for fs in parts.values() for f, _ in fs for p in f]
    lo, hi = [min(c) for c in zip(*pts)], [max(c) for c in zip(*pts)]
    parts = {k: list(v) for k, v in parts.items()}
    faits = set()
    for _ in range(passes):
        tri, qui = [], []
        for k, fs in parts.items():
            for j, (f, _c) in enumerate(fs):
                for i in range(1, len(f) - 1):
                    tri.append((f[0], f[i], f[i + 1]))
                    qui.append((k, j))
        vus = _vus_de_dos(np.array(tri, float), grille)
        compte = {}
        for i in np.flatnonzero(vus):
            compte[qui[i]] = compte.get(qui[i], 0) + vus[i]
        neufs = [c for c, n in compte.items() if n >= seuil and c not in faits]
        for k, j in neufs:
            f, cols = parts[k][j]
            nr = (0, 0, 0)
            for i in range(len(f)):
                nr = vadd(nr, cross(vsub(f[i], f[0]), vsub(f[(i + 1) % len(f)], f[0])))
            nr = vmul(unit(nr), -0.02)
            q = [tuple(min(h, max(l, v)) for v, l, h in zip(vadd(p, nr), lo, hi)) for p in f[::-1]]
            faits.add((k, j))
            faits.add((k, len(parts[k])))
            parts[k].append((q, [mul(c, 0.8) for c in cols[::-1]]))
    return parts


class Fr:
    """Repère de façade : u vers la droite, v vers le haut, n vers le spectateur."""

    def __init__(self, b, o, u, n):
        self.b, self.o, self.u, self.n = b, o, u, n

    def p(self, u, v, n=0.0):
        o, U, N = self.o, self.u, self.n
        return (o[0] + U[0] * u + N[0] * n, o[1] + U[1] * u + N[1] * n, o[2] + v)

    def at(self, u=0.0, v=0.0, n=0.0):
        return Fr(self.b, self.p(u, v, n), self.u, self.n)

    def quad(self, u0, u1, v0, v1, n, col, part="Murs", pr=None, dbl=False):
        """col : couleur unie ou (bas, haut)."""
        if isinstance(col[0], (tuple, list)):
            col = [col[0], col[0], col[1], col[1]]
        self.b.poly(part, [self.p(u0, v0, n), self.p(u1, v0, n), self.p(u1, v1, n), self.p(u0, v1, n)], col, pr, dbl)

    def shape(self, pts, n, col, part="Murs", pr=None, dbl=False):
        self.b.poly(part, [self.p(u, v, n) for u, v in pts], col, pr, dbl)

    def box(self, u0, u1, v0, v1, n0, n1, col, skip="b", part="Murs", pr=None):
        """Boîte ; faces f(avant) b(arrière) l r t(dessus) d(dessous). Le dessus accroche la lumière, le dessous est sombre."""
        if u1 < u0:
            u0, u1 = u1, u0
        P, b = self.p, self.b
        hi, lo = mul(col, 1.05), mul(col, 0.9)
        if "f" not in skip:
            b.poly(part, [P(u0, v0, n1), P(u1, v0, n1), P(u1, v1, n1), P(u0, v1, n1)], [lo, lo, hi, hi], pr)
        if "b" not in skip:
            b.poly(part, [P(u1, v0, n0), P(u0, v0, n0), P(u0, v1, n0), P(u1, v1, n0)], [lo, lo, hi, hi], pr)
        side = mul(col, 0.94)
        if "l" not in skip:
            b.poly(part, [P(u0, v0, n0), P(u0, v0, n1), P(u0, v1, n1), P(u0, v1, n0)], side, pr)
        if "r" not in skip:
            b.poly(part, [P(u1, v0, n1), P(u1, v0, n0), P(u1, v1, n0), P(u1, v1, n1)], side, pr)
        if "t" not in skip:
            b.poly(part, [P(u0, v1, n1), P(u1, v1, n1), P(u1, v1, n0), P(u0, v1, n0)], mul(col, 1.14), pr)
        if "d" not in skip:
            b.poly(part, [P(u0, v0, n0), P(u1, v0, n0), P(u1, v0, n1), P(u0, v0, n1)], mul(col, 0.66), pr)

    def bar(self, u0, v0, u1, v1, wd, n0, n1, col, pr=None, part="Murs", under=True, dos=False):
        """Pièce de bois inclinée dans le plan de la façade : face avant et deux chants."""
        dx, dy = u1 - u0, v1 - v0
        k = wd / 2 / (math.hypot(dx, dy) or 1)
        nx, ny = -dy * k, dx * k
        c = [(u0 - nx, v0 - ny), (u1 - nx, v1 - ny), (u1 + nx, v1 + ny), (u0 + nx, v0 + ny)]
        b = self.b
        b.poly(part, [self.p(u, v, n1) for u, v in c], [mul(col, 0.96), mul(col, 0.96), mul(col, 1.06), mul(col, 1.06)], pr)
        if dos:
            b.poly(part, [self.p(u, v, n0) for u, v in c[::-1]], mul(col, 0.85))
        if b.q < 3 or under == "force":
            for i in ((0, 1), (2, 3)):
                a, e = c[i[0]], c[i[1]]
                b.poly(part, [self.p(*a, n0), self.p(*e, n0), self.p(*e, n1), self.p(*a, n1)], mul(col, 0.8 if i[0] == 0 else 1.1))


def slope(b, q, col, rows=4, segs=2, lift=0.4, jit=0.09, pr=0, arete=False, egout=True):
    """Pan de toit couvert de rangs qui se chevauchent. arete : les bouts rejoignent un pan voisin, sinon ils sont bouchés. egout : ce pan porte la sous-face du débord. q = égout gauche, égout droit, faîte droit, faîte gauche."""
    if b.lo:
        b.poly("Toit", q, [mul(col, 0.94), mul(col, 0.94), mul(col, 1.06), mul(col, 1.06)], pr)
        return
    if b.q >= 2:
        rows, segs = max(2, rows - b.q + 1), max(1, segs - b.q + 1)
    a, e, c, d = q
    nrm = unit(cross(vsub(e, a), vsub(d if d != a else c, a)))
    up = vmul(nrm, lift)
    if arete:
        segs = max(2, segs)
    for r in range(rows):
        t0, t1 = r / rows, (r + 1) / rows
        l0, r0, l1, r1 = lerp(a, d, t0), lerp(e, c, t0), lerp(a, d, t1), lerp(e, c, t1)
        for s in range(segs):
            s0, s1 = s / segs, (s + 1) / segs
            k = 0.93 + 0.13 * t0 + b.rng.uniform(-jit, jit)
            cc = tuple(v * k * j for v, j in zip(col, (b.rng.uniform(0.97, 1.05), 1.0, b.rng.uniform(0.95, 1.04))))
            p0, p1 = lerp(l0, r0, s0), lerp(l0, r0, s1)
            p2, p3 = lerp(l1, r1, s1), lerp(l1, r1, s0)
            u0, u1 = vadd(p0, up), vadd(p1, up)
            if arete:  # rangs creusés sous la surface : rien ne dépasse de l'arête, le volume reste fermé
                u0, u1 = p0, p1
                if r < rows - 1:
                    p2 = p2 if s == segs - 1 else vadd(p2, vmul(up, -1))
                    p3 = p3 if s == 0 else vadd(p3, vmul(up, -1))
            b.poly("Toit", [u0, u1, p2, p3], [mul(cc, 1.1), mul(cc, 1.1), mul(cc, 0.86), mul(cc, 0.86)])
        if r == 0 and egout:  # sous-face de l'égout, vue de la rue ; assez basse pour ne jamais percer le dessus
            bas = vmul(up, -2.6 if arete else -1)
            b.poly("Toit", [r0, l0, vadd(l1, bas), vadd(r1, bas)], (104, 78, 62))
        if arete:
            if r:
                bas = vmul(up, -1)
                b.poly("Toit", [l0] + [vadd(lerp(l0, r0, s / segs), bas) for s in range(1, segs)] + [r0], mul(col, 0.62))
        else:
            b.poly("Toit", [l0, r0, vadd(r0, up), vadd(l0, up)], mul(col, 0.62))
            b.poly("Toit", [l0, vadd(l0, up), l1], mul(col, 0.8))
            b.poly("Toit", [r0, r1, vadd(r0, up)], mul(col, 0.8))


def ring(cx, cy, z, r, sides, rot=0.0):
    return [(cx + math.cos(rot + i / sides * math.tau) * r, cy + math.sin(rot + i / sides * math.tau) * r, z) for i in range(sides)]


def lathe(b, part, cx, cy, prof, col, sides=8, rot=math.pi / 8, pr=None, jit=0.04, keep=None):
    """Volume de révolution : prof = [(rayon, z), ...] de bas en haut. keep(angle) écarte les faces cachées."""
    for k, ((r0, z0), (r1, z1)) in enumerate(zip(prof, prof[1:])):
        A, C = ring(cx, cy, z0, r0, sides, rot), ring(cx, cy, z1, r1, sides, rot)
        cc = col[k] if isinstance(col[0], (tuple, list)) else col
        for i in range(sides):
            if keep and not keep(rot + (i + 0.5) / sides * math.tau):
                continue
            j = (i + 1) % sides
            t = b.rng.uniform(1 - jit, 1 + jit)
            b.poly(part, [A[i], A[j], C[j], C[i]], [mul(cc, 0.93 * t), mul(cc, 0.93 * t), mul(cc, 1.05 * t), mul(cc, 1.05 * t)], pr)


# ------------------------------------------------------------------------------------------------ écriture GLB
def lin(c):
    c = c / 255
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def rbx(p):
    return (-p[0], p[2], p[1])


def bounds(faces):
    pts = [rbx(p) for f, _ in faces for p in f]
    return [min(c) for c in zip(*pts)], [max(c) for c in zip(*pts)]


def glb(p):
    """Repère du fichier : demi-tour par rapport à Studio."""
    return (p[0], p[2], -p[1])


def write_glb(path, items, srgb=True):
    """items : liste de (nom du noeud, position Roblox, {pièce: faces}). Une pièce = un noeud maillage enfant."""
    buf, views, accs, meshes, nodes, roots = bytearray(), [], [], [], [], []

    def acc(data, ctype, typ, n, target, **kw):
        while len(buf) % 4:
            buf.append(0)
        views.append({"buffer": 0, "byteOffset": len(buf), "byteLength": len(data), "target": target})
        buf.extend(data)
        accs.append(dict(bufferView=len(views) - 1, componentType=ctype, count=n, type=typ, **kw))
        return len(accs) - 1

    for name, pos, parts in items:
        kids = []
        for pname, faces in parts.items():
            P, N, C, I, seen = [], [], [], [], {}
            for pts, cols in faces:
                R = [glb(p) for p in pts]
                n = (0, 0, 0)
                for i in range(len(R)):
                    n = vadd(n, cross(vsub(R[i], R[0]), vsub(R[(i + 1) % len(R)], R[0])))
                n = unit(n)
                idx = []
                for p, c in zip(R, cols):
                    c8 = tuple(int(round((v / 255 if srgb else lin(v)) * 65535)) for v in c)
                    key = (tuple(round(v, 3) for v in p), tuple(round(v, 2) for v in n), tuple(v >> 6 for v in c8))
                    if key not in seen:
                        seen[key] = len(P)
                        P.append(key[0])
                        N.append(n)
                        C.append(c8 + (65535,))
                    idx.append(seen[key])
                for i in range(1, len(idx) - 1):
                    I += [idx[0], idx[i], idx[i + 1]]
            lo, hi = [min(c) for c in zip(*P)], [max(c) for c in zip(*P)]
            a = {
                "POSITION": acc(b"".join(struct.pack("<3f", *p) for p in P), 5126, "VEC3", len(P), 34962, min=lo, max=hi),
                "NORMAL": acc(b"".join(struct.pack("<3f", *p) for p in N), 5126, "VEC3", len(P), 34962),
                "COLOR_0": acc(b"".join(struct.pack("<4H", *p) for p in C), 5123, "VEC4", len(P), 34962, normalized=True),
            }
            ia = acc(struct.pack(f"<{len(I)}H", *I), 5123, "SCALAR", len(I), 34963)
            meshes.append({"name": f"{name}_{pname}", "primitives": [{"attributes": a, "indices": ia, "material": 1 if pname == "Vitres" else 0}]})
            nodes.append({"name": pname if pname != "loin" else name, "mesh": len(meshes) - 1})
            kids.append(len(nodes) - 1)
        if list(parts) == ["loin"]:
            nodes[-1]["translation"] = [-pos[0], pos[1], -pos[2]]
            roots.append(len(nodes) - 1)
        else:
            nodes.append({"name": name, "children": kids, "translation": [-pos[0], pos[1], -pos[2]]})
            roots.append(len(nodes) - 1)
    while len(buf) % 4:
        buf.append(0)

    def mat(n, rough):
        return {"name": n, "pbrMetallicRoughness": {"baseColorFactor": [1, 1, 1, 1], "metallicFactor": 0, "roughnessFactor": rough}}

    doc = {"asset": {"version": "2.0", "generator": "RobloxForge villes_geo"}, "scene": 0, "scenes": [{"nodes": roots}], "nodes": nodes,
           "meshes": meshes, "materials": [mat("Peint", 0.9), mat("Verre", 0.35)], "accessors": accs, "bufferViews": views,
           "buffers": [{"byteLength": len(buf)}]}
    js = json.dumps(doc, separators=(",", ":")).encode()
    js += b" " * (-len(js) % 4)
    with open(path, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, 28 + len(js) + len(buf)))
        f.write(struct.pack("<II", len(js), 0x4E4F534A) + js + struct.pack("<II", len(buf), 0x004E4942) + bytes(buf))
