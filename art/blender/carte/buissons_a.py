"""Buissons tempérés réalistes (lot A) : tiges et rameaux ramifiés + feuilles individuelles (Blender 5.3, bpy).

Usage (depuis la racine du dépôt, Git Bash) :
    bash tools/blender_run.sh art/blender/carte/buissons_a.py -- --fast
    bash tools/blender_run.sh art/blender/carte/buissons_a.py -- --only houx,genet --no-render

Options : --only a,b (types) · --no-render · --fast (rendu basse qualité) · --png <fichier> · --cols N · --no-export.
Sortie : art/export/carte/buissons_a/Buisson_<type>_<NN>.glb + _LOD1.glb + manifeste.json, art/preview/carte/buissons_a.png.

Algorithme : tiges principales (grow + tube) -> rameaux d'ordre 2 puis 3 (récursion) -> quelques rameaux morts nus ->
cartes-feuilles de l'espèce (ovale, dentée, houx, lobée, aiguille, coeur, composée) posées le long des rameaux, surtout vers
les extrémités, orientées vers la lumière (dessus Foliage_B, dessous Foliage_A) -> accents (baies, fleurs, grappes, chatons).
Les feuilles sont simples face : le coeur du buisson reste ouvert et laisse voir tiges et rameaux.
Pièces : Trunk (tiges, rameaux, épines), Foliage_A (sombre), Foliage_B (clair), Accent. 1 unité = 1 stud, pied en z = 0.
"""
import json
import math
import os
import random
import struct
import sys
import time

from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))  # art/blender : trees.py, common.py (importés, jamais modifiés)
import trees  # noqa: E402
from trees import Tree, UP, export_glb, frame, grow, instantiate, pick, render_grid, rot_about, sample, tetra, tube  # noqa: E402
from common import reset  # noqa: E402

ART = os.path.dirname(os.path.dirname(HERE))
OUT = os.path.join(ART, "export", "carte", "buissons_a")
PNG = os.path.join(ART, "preview", "carte", "buissons_a.png")
BUDGET, BUDGET_LOD = 1500, 450
TAU = math.tau
LIGHT = Vector((0.35, -0.3, 1.0)).normalized()

# ---------------------------------------------------------------------------------------------- feuilles
# forme = liste de paires (a, w) : abscisse le long de la nervure (0 base, 1 pointe) et demi-largeur relative.
# Triangles : base (1) + 2 par paire suivante + pointe (1).
SHAPES = {
    "oval2": [(0.32, 0.30), (0.72, 0.24)],
    "oval3": [(0.2, 0.26), (0.5, 0.34), (0.8, 0.22)],
    "dent": [(0.2, 0.32), (0.45, 0.24), (0.7, 0.3)],
    "holly": [(0.2, 0.46), (0.45, 0.18), (0.7, 0.42)],
    "spiky2": [(0.30, 0.46), (0.64, 0.32)],
    "needle": [(0.5, 0.13)],
    "diamond": [(0.5, 0.34)],
    "heart": [(0.18, 0.34), (0.5, 0.42)],
    "lobe3": [(0.2, 0.2), (0.42, 0.46), (0.68, 0.3)],
}
STAGGER = {"dent": 0.07, "holly": 0.12, "lobe3": 0.06}
SHAPE_TRIS = {k: 2 * len(v) for k, v in SHAPES.items()}
SHAPE_TRIS.update({"comp5": 10, "comp3": 6})
ACC_TRIS = {"baie": 4, "fleur5": 5, "chaton": 2, "quad": 2, "grappe": 12}


def leaf(part, base, u, n, size, shape, curl=0.16, droop=0.22):
    """Feuille posée en `base`, nervure vers u, face supérieure vers n. Single face (normale n)."""
    u = Vector(u).normalized()
    n = Vector(n) - u * Vector(n).dot(u)
    n = n.normalized() if n.length > 1e-4 else frame(u)[0]
    w = n.cross(u)
    pairs, st = SHAPES[shape], STAGGER.get(shape, 0.0)

    def P(a, wd):
        return part.v(base + u * (a * size) + w * (wd * size) + n * (curl * abs(wd) * size) - n * (droop * a * a * size * 0.6))

    b = P(0, 0)
    prev = None
    for i, (a, wd) in enumerate(pairs):
        s = st * (1 if i % 2 == 0 else -1)
        r, lft = P(a, -wd), P(a + s, wd)
        if prev is None:
            part.face((b, r, lft))
        else:
            part.face((prev[0], r, lft, prev[1]))
        prev = (r, lft)
    tip = P(1.0, 0)
    part.face((prev[0], tip, prev[1]))


def leaf_any(part, base, u, n, size, shape):
    if shape in ("comp5", "comp3"):
        u = Vector(u).normalized()
        n = Vector(n) - u * Vector(n).dot(u)
        n = n.normalized() if n.length > 1e-4 else frame(u)[0]
        w = n.cross(u)
        leaf(part, base + u * size * 0.52, u, n, size * 0.46, "diamond", 0.1, 0.1)
        pairs = (0.12,) if shape == "comp3" else (0.12, 0.34)
        for k, s in enumerate(pairs):
            for sg in (-1, 1):
                d = (u * math.cos(0.95) + w * sg * math.sin(0.95)).normalized()
                leaf(part, base + u * size * s, d, n, size * (0.42 - 0.05 * k), "diamond", 0.1, 0.1)
    else:
        leaf(part, base, u, n, size, shape)


def pent(part, c, n, r, rng):
    """Fleur à 5 pétales : pentagone en éventail (5 triangles)."""
    n = Vector(n).normalized()
    u, v = frame(n)
    a = rng.uniform(0, TAU)
    ctr = part.v(c + n * r * 0.2)
    vs = [part.v(c + (u * math.cos(a + k * TAU / 5) + v * math.sin(a + k * TAU / 5)) * r) for k in range(5)]
    for k in range(5):
        part.face((ctr, vs[k], vs[(k + 1) % 5]))


# ---------------------------------------------------------------------------------------------- espèces
# Unités : studs. Plages (a, b) tirées par graine (entiers : randint). Voir docstring pour l'algorithme.
SPEC = {
    "noisetier": dict(
        n=(6, 7), h=(5.0, 5.8), elev=(7, 22), trop1=0.03, wig=0.07, r0=(0.17, 0.21), base_r=0.5, sides1=4, nseg1=4,
        n2=(2, 3), r2=0.5, n3=(2, 2), r3=0.45, bang=(35, 62), bup=0.35, bstart=0.28, trunk_cap=440, dead=3,
        leaf="dent", leaf_lod="oval2", lsize=1.1, alpha=(0.65, 1.15), arr="alt", lmin=0.22,
        accent=dict(kind="chaton", n=14, size=0.1, rgb=(206, 190, 110)),
        trunk=(112, 86, 62), a=(52, 100, 42), b=(104, 152, 56),
        biomes=["foret_feuillus", "bocage_agricole", "vallee_fluviale"],
        notes="Plusieurs tiges arquées, grandes feuilles dentées, chatons jaunes en Accent."),
    "buis": dict(
        n=(8, 9), h=(1.9, 2.3), elev=(8, 40), trop1=0.0, wig=0.08, r0=(0.07, 0.09), base_r=0.55, sides1=4, nseg1=3,
        n2=(3, 3), r2=0.55, n3=(1, 1), r3=0.5, bang=(30, 62), bup=0.2, bstart=0.25, trunk_cap=400, dead=2,
        clip=(1.75, 1.15, 1.0), leaf="oval2", leaf_lod="diamond", lsize=0.5, alpha=(0.7, 1.0), arr="alt", lmin=0.05,
        trunk=(104, 82, 58), a=(30, 80, 48), b=(66, 130, 62),
        biomes=["bocage_agricole", "prairie_vallonnee", "falaises_calcaires"],
        notes="Buis taillé en dôme (rameaux et feuilles ramenés sur l'ellipsoïde), petites feuilles opposées."),
    "houx": dict(
        n=(5, 6), h=(3.7, 4.4), elev=(5, 20), trop1=0.03, wig=0.08, r0=(0.14, 0.18), base_r=0.45, sides1=4, nseg1=4,
        n2=(2, 3), r2=0.5, n3=(2, 2), r3=0.5, bang=(35, 62), bup=0.3, bstart=0.25, trunk_cap=440, dead=2,
        leaf="holly", leaf_lod="spiky2", lsize=0.74, alpha=(0.7, 1.15), arr="alt", lmin=0.2,
        accent=dict(kind="baie", n=16, size=0.12, rgb=(212, 40, 44)),
        trunk=(98, 82, 66), a=(22, 72, 40), b=(52, 118, 56),
        biomes=["foret_feuillus", "lande_bruyere", "bocage_agricole"],
        notes="Feuilles à pointes (houx), baies rouges en Accent."),
    "rosier_sauvage": dict(
        n=(8, 9), h=(3.2, 3.8), elev=(12, 34), trop1=-0.09, wig=0.08, r0=(0.07, 0.1), base_r=0.5, sides1=4, nseg1=5,
        n2=(1, 2), r2=0.45, n3=(1, 2), r3=0.45, bang=(35, 62), bup=0.2, bstart=0.3, trunk_cap=440, dead=3,
        thorn=0.5, leaf="comp3", leaf_lod="diamond", lsize=0.95, alpha=(0.6, 1.1), arr="alt", lmin=0.2,
        accent=dict(kind="fleur5", n=14, size=0.32, rgb=(238, 130, 170)),
        trunk=(110, 70, 58), a=(46, 100, 50), b=(92, 150, 64),
        biomes=["prairie_vallonnee", "bocage_agricole", "vallee_fluviale"],
        notes="Cannes arquées épineuses, feuilles composées à 5 folioles, fleurs roses en Accent."),
    "genet": dict(
        n=(13, 15), h=(3.0, 3.7), elev=(8, 30), trop1=0.0, wig=0.05, r0=(0.05, 0.065), base_r=0.35, sides1=3, nseg1=4,
        n2=(1, 1), r2=0.4, bang=(30, 55), bup=0.3, bstart=0.3, trunk_cap=440, dead=3,
        leaf="needle", leaf_lod="needle", lsize=0.62, alpha=(0.35, 0.7), arr="alt", lmin=0.1,
        accent=dict(kind="quad", n=60, size=0.2, rgb=(250, 214, 40)),
        trunk=(92, 130, 56), a=(66, 112, 48), b=(116, 168, 66),
        biomes=["lande_bruyere", "prairie_vallonnee", "falaises_calcaires"],
        notes="Tiges vertes fines en gerbe (Trunk vert), feuilles aiguilles, fleurs jaunes."),
    "framboisier": dict(
        n=(6, 7), h=(4.4, 5.2), elev=(5, 20), trop1=-0.05, wig=0.06, r0=(0.09, 0.12), base_r=0.5, sides1=4, nseg1=4,
        n2=(1, 2), r2=0.45, n3=(1, 2), r3=0.45, bang=(35, 60), bup=0.25, bstart=0.3, trunk_cap=440, dead=3,
        thorn=0.35, leaf="comp3", leaf_lod="diamond", lsize=1.0, alpha=(0.6, 1.1), arr="alt", lmin=0.2,
        accent=dict(kind="baie", n=16, size=0.13, rgb=(200, 34, 64)),
        trunk=(120, 90, 66), a=(52, 104, 46), b=(106, 156, 62),
        biomes=["foret_feuillus", "marais_tempere", "bocage_agricole"],
        notes="Cannes dressées épineuses, feuilles à 3 folioles, framboises en Accent."),
    "lilas": dict(
        n=(7, 8), h=(5.4, 6.4), elev=(5, 20), trop1=0.04, wig=0.07, r0=(0.14, 0.18), base_r=0.5, sides1=4, nseg1=4,
        n2=(2, 2), r2=0.5, n3=(1, 2), r3=0.45, bang=(35, 60), bup=0.35, bstart=0.28, trunk_cap=440, dead=2,
        leaf="heart", leaf_lod="diamond", lsize=0.95, alpha=(0.7, 1.1), arr="opp", lmin=0.22,
        accent=dict(kind="grappe", n=8, size=0.17, rgb=(176, 130, 206)),
        trunk=(110, 92, 74), a=(46, 96, 52), b=(96, 148, 70),
        biomes=["bocage_agricole", "vallee_fluviale", "prairie_vallonnee"],
        notes="Feuilles en coeur opposées, grappes violettes (Accent) en bout de rameaux."),
    "aubepine": dict(
        n=(5, 6), h=(3.8, 4.6), elev=(10, 34), trop1=0.0, wig=0.16, r0=(0.13, 0.17), base_r=0.5, sides1=4, nseg1=4,
        n2=(3, 3), r2=0.5, n3=(2, 2), r3=0.5, bang=(40, 70), bup=0.15, bstart=0.25, trunk_cap=440, dead=3,
        thorn=0.4, leaf="lobe3", leaf_lod="oval2", lsize=0.6, alpha=(0.7, 1.2), arr="alt", lmin=0.2,
        accent=dict(kind="fleur5", n=18, size=0.24, rgb=(250, 246, 236)),
        trunk=(96, 76, 62), a=(44, 92, 44), b=(94, 144, 56),
        biomes=["bocage_agricole", "prairie_vallonnee", "lande_bruyere"],
        notes="Rameaux tortueux épineux, feuilles lobées, fleurs blanches en Accent."),
}
VARIANTS = 3


# ---------------------------------------------------------------------------------------------- buisson
class Twig:
    def __init__(self, pts, radii, order, bare=False):
        self.pts, self.radii, self.order, self.bare = pts, radii, order, bare
        self.length = sum((pts[i + 1] - pts[i]).length for i in range(len(pts) - 1))


class Bush:
    def __init__(self, sid, n, lod):
        self.sid, self.spec, self.lod = sid, SPEC[sid], lod
        sp = self.spec
        base = f"{sid}-{n}"
        mk = lambda s: random.Random(f"{base}-{s}")  # noqa: E731
        self.rng, self.rng3, self.rngd, self.rngl, self.rnga, self.rngt = (mk("o2"), mk("o3"), mk("dead"), mk("leaf"), mk("acc"), mk("thorn"))
        cj = mk("col")
        off = cj.uniform(-9, 9)
        jit = lambda c: tuple(max(0, min(255, int(v + off))) for v in c)  # noqa: E731
        acc = sp.get("accent")
        ts = dict(trunk=jit(sp["trunk"]), a=jit(sp["a"]), b=jit(sp["b"]), accent=dict(rgb=acc["rgb"]) if acc else None)
        self.T = Tree(sid, ts, n)
        self.tr = self.T.parts["Trunk"]
        self.budget = BUDGET_LOD if lod else BUDGET
        self.twigs, self.tips, self.virt, self.k2, self.acc_tris = [], [], 0, 0, 0
        self.thorn_tris = 0

    # ---------- squelette
    def clip(self, p):
        c = self.spec.get("clip")
        if not c:
            return p
        rx, rz, zc = c
        q = Vector((p.x / rx, p.y / rx, (p.z - zc) / rz))
        k = q.length
        return Vector((q.x / k * rx, q.y / k * rx, q.z / k * rz + zc)) if k > 1 else p

    def add_twig(self, rng, start, d, L, r0, order, bare=False):
        sp = self.spec
        nseg = sp.get("nseg1", 4) if order == 1 else (sp.get("nseg2", 2) if order == 2 else sp.get("nseg3", 1))
        sides0 = sp.get("sides1", 4) if order == 1 else 3
        cost = sides0 * 2 * nseg + sides0
        if self.virt + cost > sp["trunk_cap"] and order > 1:
            return None
        self.virt += cost
        trop = sp.get("trop1", 0.0) if order == 1 else sp.get("trop", 0.06)
        wig = sp.get("wig", 0.08) * (1.0 if order == 1 else 1.3)
        pts, radii = grow(rng, start, d, L, r0, max(r0 * 0.3, 0.03), nseg, trop, wig)
        pts = [pts[0]] + [self.clip(p) for p in pts[1:]]
        if order == 2:
            self.k2 += 1
        if self.lod:
            if order == 3 or (order == 2 and self.k2 % 2 == 0):
                return None
            idx = list(range(0, len(pts), 2))
            if idx[-1] != len(pts) - 1:
                idx.append(len(pts) - 1)
            pts, radii = [pts[i] for i in idx], [radii[i] for i in idx]
        tube(self.tr, pts, radii, 3 if (self.lod or order > 1) else sides0)
        tw = Twig(pts, radii, order, bare)
        self.twigs.append(tw)
        if sp.get("thorn") and not bare and order <= 2 and not self.lod:
            for k in range(1, len(pts)):
                if self.rngt.random() < sp["thorn"]:
                    nn = Vector((self.rngt.gauss(0, 1), self.rngt.gauss(0, 1), self.rngt.gauss(0, 1))).normalized()
                    u, _ = frame(nn)
                    r = max(radii[k], 0.03)
                    self.tr.face([self.tr.v(pts[k] + u * r), self.tr.v(pts[k] - u * r), self.tr.v(pts[k] + nn * 0.3)])
                    self.thorn_tris += 1
        return tw

    def children(self, tw, rng_c, order):
        sp = self.spec
        nxt = order + 1
        if f"n{nxt}" not in sp:
            return
        for _ in range(pick(rng_c, sp[f"n{nxt}"])):
            t = rng_c.uniform(sp.get("bstart", 0.3), 0.92)
            pos, tan, rad = sample(tw.pts, tw.radii, t)
            ax = rot_about(tan.orthogonal().normalized(), tan, rng_c.uniform(0, TAU))
            ang = math.radians(rng_c.uniform(*sp.get("bang", (35, 60))))
            d = (tan * math.cos(ang) + ax * math.sin(ang) + UP * sp.get("bup", 0.25)).normalized()
            Lc = tw.length * sp.get(f"r{nxt}", 0.5) * rng_c.uniform(0.8, 1.15)
            c = self.add_twig(rng_c, pos, d, Lc, max(rad * 0.62, 0.03), nxt)
            if c is not None and nxt < 3:
                self.children(c, self.rng3, nxt)

    def skeleton(self):
        sp, rng = self.spec, self.rng
        n = pick(rng, sp["n"])
        az0 = rng.uniform(0, TAU)
        for i in range(n):
            az = az0 + i * 2.39996 + rng.uniform(-0.3, 0.3)
            e = math.radians(pick(rng, sp["elev"]))
            d = Vector((math.sin(e) * math.cos(az), math.sin(e) * math.sin(az), math.cos(e)))
            ba, br = az + rng.uniform(-1, 1), rng.uniform(0, sp.get("base_r", 0.5))
            start = Vector((math.cos(ba) * br, math.sin(ba) * br, -0.15))
            tw = self.add_twig(rng, start, d, pick(rng, sp["h"]) * rng.uniform(0.88, 1.08), pick(rng, sp["r0"]), 1)
            self.children(tw, rng, 1)
        # rameaux morts : bâtons nus qui dépassent des feuilles
        live = [t for t in self.twigs if t.order <= 2 and not t.bare]
        for _ in range(sp.get("dead", 0)):
            tw = self.rngd.choice(live)
            pos, tan, rad = sample(tw.pts, tw.radii, self.rngd.uniform(0.35, 0.8))
            ax = rot_about(tan.orthogonal().normalized(), tan, self.rngd.uniform(0, TAU))
            d = (tan * 0.5 + ax * 0.9 + UP * 0.15).normalized()
            pts, radii = grow(self.rngd, pos, d, tw.length * 0.5, max(rad * 0.5, 0.04), 0.025, 3, -0.02, 0.2)
            pts = [pts[0]] + [self.clip(p) for p in pts[1:]]
            if self.lod:
                pts, radii = [pts[0], pts[2], pts[3]], [radii[0], radii[2], radii[3]]
            if self.virt + 21 <= sp["trunk_cap"] + 60:
                tube(self.tr, pts, radii, 3)
                self.virt += 21
                self.twigs.append(Twig(pts, radii, 3, bare=True))

    # ---------- feuilles
    def leaves(self):
        sp, T = self.spec, self.T
        A, B = T.parts["Foliage_A"], T.parts["Foliage_B"]
        shape = sp["leaf_lod"] if self.lod else sp["leaf"]
        opp = sp["arr"] == "opp"
        cost = SHAPE_TRIS[shape] * (2 if opp else 1)
        free = self.budget - T.tris() - self.acc_tris - 4
        n_slots = max(0, free // cost)
        rng = self.rngl
        live = [t for t in self.twigs if not t.bare]
        zmax = max(p.z for t in self.twigs for p in t.pts)
        reach = max(math.hypot(p.x, p.y) for t in self.twigs for p in t.pts)
        slots = []
        # une feuille terminale par rameau d'ordre >= 2 (et par tige) : le bout est toujours garni
        for t in live:
            if len(slots) < n_slots * 0.4:
                slots.append((t, 1.0))
        weights = []
        for t in live:
            tip = t.pts[-1]
            w = t.length * {1: 0.35, 2: 1.0, 3: 1.5}[t.order] * (0.4 + math.hypot(tip.x, tip.y) / max(reach, 0.1))
            weights.append(w)
        rest = n_slots - len(slots)
        for t in rng.choices(live, weights, k=max(0, rest)):
            tmin = 0.45 if t.order == 1 else sp.get("lmin", 0.25)
            slots.append((t, 1.0 - (1.0 - tmin) * rng.random() ** 1.8))
        lk = 1.5 if self.lod else 1.0
        for idx, (t, tt) in enumerate(slots):
            pos, tan, rad = sample(t.pts, t.radii, tt)
            oc = Vector((pos.x, pos.y, 0.0))
            oc = oc.normalized() if oc.length > 0.05 else Vector((0, 0, 0))
            size = sp["lsize"] * lk * rng.uniform(0.8, 1.2) * (1.1 if tt >= 1.0 else 1.0)
            phi0 = idx * 2.4 + rng.uniform(-0.5, 0.5)
            for side in ((0, math.pi) if opp else (0,)):
                perp = rot_about(tan.orthogonal().normalized(), tan, phi0 + side)
                al = rng.uniform(*sp["alpha"])
                u = tan * math.cos(al) + perp * math.sin(al) + oc * 0.3
                u = Vector((u.x, u.y, u.z - 0.16)).normalized()
                nrm = LIGHT * 0.75 + Vector((oc.x, oc.y, 0)) * 0.45
                nrm = nrm - u * nrm.dot(u)
                if nrm.length < 1e-3:
                    nrm = UP - u * u.z
                nrm = rot_about(nrm.normalized(), u, rng.gauss(0, 0.55))
                if rng.random() < 0.16:
                    nrm = -nrm
                part = B if (nrm.z > 0.2 and pos.z > 0.12 * zmax) else A
                base = pos + perp * max(rad, 0.03)
                leaf_any(part, base, u, nrm, size, shape)
                self.tips.append((base + u * size * 0.85, nrm, t))

    # ---------- accents
    def plan_accent(self):
        acc = self.spec.get("accent")
        if not acc:
            self.n_acc = 0
            return
        self.n_acc = max(2, math.ceil(acc["n"] * (0.35 if self.lod else 1.0)))
        self.acc_tris = self.n_acc * ACC_TRIS[acc["kind"]]

    def accents(self):
        acc = self.spec.get("accent")
        if not acc or not self.tips:
            return
        part, rng, kind, size = self.T.parts["Accent"], self.rnga, acc["kind"], acc["size"]
        if kind == "grappe":
            tops = sorted(self.tips, key=lambda x: -x[0].z)[: max(self.n_acc * 3, 6)]
            picks = rng.sample(tops, min(self.n_acc, len(tops)))
        else:
            picks = [rng.choice(self.tips) for _ in range(self.n_acc)]
        for p, nrm, tw in picks:
            if kind == "baie":
                tetra(part, p + Vector((0, 0, -0.1)), size, rng)
            elif kind == "fleur5":
                pent(part, p + nrm * 0.05, nrm.lerp(UP, 0.3), size, rng)
            elif kind == "quad":
                quad_flat(part, p, nrm, size, rng)
            elif kind == "chaton":
                side = Vector((rng.gauss(0, 1), rng.gauss(0, 1), 0)).normalized() * size * 0.5
                dn = Vector((0, 0, -1))
                part.poly([p, p + side + dn * 0.25, p + dn * 0.75, p - side + dn * 0.25])
            elif kind == "grappe":
                d = (UP + Vector((p.x, p.y, 0)).normalized() * 0.3).normalized()
                for k, f in enumerate((1.0, 0.75, 0.5)):
                    tetra(part, p + d * (0.05 + k * size * 1.7), size * f, rng)

    def build(self):
        self.skeleton()
        self.plan_accent()
        self.leaves()
        self.accents()
        return self


def quad_flat(part, p, n, s, rng):
    trees.quad_card(part, p, n, s, rng)


# ---------------------------------------------------------------------------------------------- export, vérif
def read_glb(path):
    """Relit un GLB : (nom du noeud racine, {pièce: triangles})."""
    with open(path, "rb") as f:
        b = f.read()
    magic, _, _ = struct.unpack("<4sII", b[:12])
    assert magic == b"glTF", path
    clen, _ = struct.unpack("<II", b[12:20])
    js = json.loads(b[20:20 + clen])
    tris = {}
    for node in js["nodes"]:
        if "mesh" in node:
            m = js["meshes"][node["mesh"]]
            tris[node["name"]] = sum(js["accessors"][p["indices"]]["count"] // 3 for p in m["primitives"])
    root = next(n["name"] for n in js["nodes"] if "children" in n and n["name"].startswith("Buisson_"))
    return root, tris


def extents(parts):
    pts = [v.co for p in parts.values() for v in p.bm.verts]
    xs, ys, zs = [q.x for q in pts], [q.y for q in pts], [q.z for q in pts]
    return [round(max(xs) - min(xs), 2), round(max(ys) - min(ys), 2), round(max(zs), 2)], round(min(zs), 2)


def main():
    t0 = time.time()
    only, no_render = trees.args()
    fast = "--fast" in sys.argv
    png = trees.opt("--png", PNG)
    export = "--no-export" not in sys.argv
    os.makedirs(OUT, exist_ok=True)
    os.makedirs(os.path.dirname(png), exist_ok=True)
    manifest, items, worst, worst_lod = [], [], 0, 0
    for sid in SPEC:
        if only and sid not in only:
            continue
        for n in range(1, VARIANTS + 1):
            name = f"Buisson_{sid}_{n:02d}"
            rec = {"nom": name, "fichier": name + ".glb", "lod_fichier": name + "_LOD1.glb"}
            for lod in (0, 1):
                b = Bush(sid, n, lod).build()
                tris = {k: p.tris() for k, p in b.T.parts.items() if not p.empty()}
                total = sum(tris.values())
                lim = BUDGET_LOD if lod else BUDGET
                assert total <= lim, f"{name} LOD{lod} : {total} triangles (> {lim})"
                size, foot = extents(b.T.parts)
                colors = {k: list(p.rgb) for k, p in b.T.parts.items() if not p.empty()}
                key = "triangles_lod1" if lod else "triangles"
                rec[key] = {"total": total, **tris}
                if lod:
                    worst_lod = max(worst_lod, total)
                else:
                    worst = max(worst, total)
                    rec.update({"taille": size, "couleurs_defaut": colors, "biomes": SPEC[sid]["biomes"], "notes": SPEC[sid]["notes"]})
                    rec["pied_z"] = foot
                if export:
                    fn = name + ("_LOD1" if lod else "")
                    reset()
                    instantiate(b.T.parts, fn)
                    export_glb(os.path.join(OUT, fn + ".glb"))
                    root, gt = read_glb(os.path.join(OUT, fn + ".glb"))
                    assert root == fn and gt == tris, f"relecture GLB {fn} : {root} {gt} != {tris}"
                else:
                    for p in b.T.parts.values():
                        p.bm.free()
            manifest.append(rec)
            print(f"{name:28s} {rec['triangles']['total']:5d} (LOD1 {rec['triangles_lod1']['total']:4d})  taille={rec['taille']}  {rec['triangles']}")
            if not no_render:
                items.append((Bush(sid, n, 0).build().T.parts, f"{sid}_{n:02d}"))
    if export and not only:
        with open(os.path.join(OUT, "manifeste.json"), "w", encoding="utf-8") as f:
            json.dump({"version": 1, "domaine": "buissons_a", "unite": "1 unité = 1 stud, pied en z=0 (Blender, Z haut ; GLB Y haut)",
                       "budget": {"modele": BUDGET, "lod1": BUDGET_LOD}, "modeles": manifest}, f, indent=1, ensure_ascii=False)
    print(f"== {len(manifest)} buissons, max {worst} tris (LOD1 max {worst_lod}), {time.time() - t0:.0f}s")
    if items:
        render_grid(png, items, cols=int(trees.opt("--cols", 6)), res=(1600, 900) if not fast else (1100, 620))
        print("aperçu", png, f"{time.time() - t0:.0f}s")


if __name__ == "__main__":
    main()
