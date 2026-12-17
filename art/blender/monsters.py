"""Monstres du bestiaire, par familles de silhouettes.

Usage : blender --background --python art/blender/monsters.py [-- options]
  --sans-planche     n'effectue pas le rendu Cycles de preview/monstres.png
  --rigs-seulement   ne réécrit que les rigs (ni export statique, ni planche)
  --decoupe          découpe seulement les quadrupèdes, une pièce par articulation (origine = pivot),
                     un GLB + un manifeste JSON par espèce dans export/monstres_quadrupedes/.
                     N'écrit RIEN d'autre (ni rigs.lua, ni installeur, ni monstres.json, ni planche).
Lit src/shared/data/Bestiary.lua (source unique : espèces, couleurs, tailles, détails).
Chaque modèle est construit face à -Y puis mis à l'échelle : hauteur = size studs, base en Z = 0.
Un mesh par couleur, nommé <modèle>_<partie>.

Les quadrupèdes (silhouette « bete ») sortent aussi découpés par articulation, pour l'animation :
un mesh par couple (articulation, couleur), nommé <modèle>__<Articulation>__<partie>, dans
export/rigs/quadrupedes.glb ; pivots dans export/rigs.json, src/shared/data/monstres/rigs.lua et
tools/studio/installer_rigs.luau. Repère de ces pivots : celui du modèle ci-dessus (Z vers le haut,
avant -Y, gauche +X), origine = Racine (au sol, au centre de la boîte englobante).
"""
import json
import math
import os
import random
import re
import sys
import zlib

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from organic import Skeleton, inject  # noqa: E402
from common import EXPORT, PREVIEW, ROOT, Builder, material, reset  # noqa: E402
import bmesh  # noqa: E402
import bpy  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402
from mathutils.geometry import area_tri  # noqa: E402

BESTIARY = os.path.join(ROOT, "..", "src", "shared", "data", "Bestiary.lua")
MAX_TRIS = 16000
RIGS_LUA = os.path.join(ROOT, "..", "src", "shared", "data", "monstres", "rigs.lua")
INSTALLEUR = os.path.join(ROOT, "..", "tools", "studio", "installer_rigs.luau")

# Miroir de squelettes.lua (Quadrupede), parents d'abord. « Racine » n'a pas de parent.
QUADRUPEDE = (
    ["Bassin", "Colonne", "Poitrine", "Cou", "Tete", "Machoire", "Queue1", "Queue2"]
    + [n + c for c in "GD" for n in ("EpauleAv", "CoudeAv", "PatteAv", "HancheAr", "GenouAr", "PatteAr")]
)

DARK = (72, 56, 96)
IVORY = (232, 224, 200)
GOLD = (226, 178, 58)
WOOD = (104, 74, 48)
METAL = (150, 154, 162)


# ---------------------------------------------------------------- lecture du Lua

def read_zones():
    """Lit la table littérale `zones = { ... }` de Bestiary.lua."""
    with open(BESTIARY, encoding="utf-8") as f:
        text = "\n".join(line for line in f.read().split("\n") if not line.lstrip().startswith("--"))
    tokens = re.findall(r'"[^"]*"|-?\d+(?:\.\d+)?|\w+|[{}=,]', text[text.index("zones = {") + len("zones = "):])
    pos = 0

    def value():
        nonlocal pos
        tok = tokens[pos]
        pos += 1
        if tok == "{":
            items, fields = [], {}
            while tokens[pos] != "}":
                if tokens[pos + 1] == "=":
                    key = tokens[pos]
                    pos += 2
                    fields[key] = value()
                else:
                    items.append(value())
                if tokens[pos] == ",":
                    pos += 1
            pos += 1
            return fields if fields else items
        if tok.startswith('"'):
            return tok[1:-1]
        return float(tok)

    return value()


# ---------------------------------------------------------------- primitives

class Monster(Builder):
    def __init__(self, spec, boss, rig=False):
        super().__init__(spec["model"])
        self.spec = spec
        self.boss = boss
        self.smooth = True      # ombrage lisse : plus de facettes visibles
        self.rig = rig          # True : un bmesh par (articulation, couleur) au lieu d'un par couleur
        self.art = "Racine"     # articulation des primitives à venir (sans effet hors rig)
        self.pivots = {}
        self.feats = set(spec["features"] or [])
        self.c1, self.c2, self.c3 = [tuple(int(v) for v in c) for c in spec["colors"]]

    def has(self, *names):
        return any(n in self.feats for n in names)

    def bm(self, key, rgb):
        return super().bm((self.art, key) if self.rig else key, rgb)

    def membre(self, key, points, radii, arts, sides=6):
        """Comme limb, le tronçon i appartenant à arts[i]. En rig, une rotule bouche le pli."""
        for i, art in enumerate(arts):
            self.art = art
            if self.rig and i and art != arts[i - 1]:
                self.ball(key, points[i], radii[i], 1)
            self.rod(key, points[i], points[i + 1], radii[i], radii[i + 1], sides)

    def demi_boule(self, key, center, radii, z, haut):
        """Moitié d'ellipsoïde au-dessus (haut) ou au-dessous du plan z, coupe fermée en sombre."""
        c = Vector(center)
        tmp = bmesh.new()
        bmesh.ops.create_icosphere(tmp, subdivisions=2, radius=1)
        for v in tmp.verts:
            v.co = c + Vector((v.co.x * radii[0], v.co.y * radii[1], v.co.z * radii[2]))
        bmesh.ops.bisect_plane(tmp, geom=tmp.verts[:] + tmp.edges[:] + tmp.faces[:], plane_co=(0, 0, z),
                               plane_no=(0, 0, 1), clear_inner=haut, clear_outer=not haut)
        cible = self.bm(key, self.color(key))
        copies = {v: cible.verts.new(v.co) for v in tmp.verts}
        for f in tmp.faces:
            cible.faces.new([copies[v] for v in f.verts])
        bord = sorted((v.co.copy() for v in tmp.verts if abs(v.co.z - z) < 1e-4),
                      key=lambda p: math.atan2(p.y - c.y, p.x - c.x), reverse=haut)
        self.face("sombre", self.color("sombre"), bord)
        tmp.free()

    # parties : corps / second / detail + couleurs fixes
    def ball(self, key, center, radii, sub=2, rough=0.0, seed=0):
        rgb = self.color(key)
        bm = self.bm(key, rgb)
        before = len(bm.verts)
        if isinstance(radii, (int, float)):
            radii = (radii, radii, radii)
        if sub >= 2:
            sub += 1   # sphères plus fines : silhouettes rondes
        self.blob(key, rgb, (0, 0, 0), 1, 1.0, rough, sub, seed)
        bm.verts.ensure_lookup_table()
        c = Vector(center)
        for i in range(before, len(bm.verts)):
            v = bm.verts[i]
            v.co = c + Vector((v.co.x * radii[0], v.co.y * radii[1], v.co.z * radii[2]))

    def skin(self, skeleton):
        """Surface organique continue (voir organic.py)."""
        inject(self, skeleton)

    def color(self, key):
        return {"corps": self.c1, "second": self.c2, "detail": self.c3,
                "sombre": DARK, "ivoire": IVORY, "or": GOLD, "bois": WOOD, "metal": METAL}[key]

    def rod(self, key, a, b, r1, r2=None, sides=6):
        sides = sides + 4 if sides >= 6 else sides + 2   # sections plus rondes
        self.tube(key, self.color(key), a, b, r1, r1 if r2 is None else r2, sides)

    def spike(self, key, base, direction, length, radius, sides=5):
        base = Vector(base)
        self.rod(key, base, base + Vector(direction).normalized() * length, radius, 0.02, sides)

    def limb(self, key, points, radii, sides=6):
        for i in range(len(points) - 1):
            self.rod(key, points[i], points[i + 1], radii[i], radii[i + 1], sides)

    def cube(self, key, center, size, rot=(0, 0, 0)):
        """Bloc aux arêtes adoucies (biseau arrondi) au lieu d'un cube sec."""
        tilt = Matrix.Rotation(rot[1], 4, "Y") @ Matrix.Rotation(rot[0], 4, "X")
        bm = self.bm(key, self.color(key))
        before = set(bm.faces)
        self.box(key, self.color(key), center, size, rot[2], tilt)
        fresh = [f for f in bm.faces if f not in before]
        edges = list({e for f in fresh for e in f.edges})
        offset = min(size) * 0.22
        bmesh.ops.bevel(bm, geom=edges, offset=offset, segments=2, profile=0.62, affect="EDGES")

    def plate(self, key, points):
        """Plaque mince visible des deux côtés."""
        rgb = self.color(key)
        pts = [Vector(p) for p in points]
        self.face(key, rgb, pts)
        normal = (pts[1] - pts[0]).cross(pts[2] - pts[0]).normalized() * 0.03
        self.face(key, rgb, [p - normal for p in reversed(pts)])

    def eyes(self, center, spread, r, glow=False):
        """Deux yeux tournés vers -Y."""
        c = Vector(center)
        for s in (-1, 1):
            p = c + Vector((s * spread, 0, 0))
            if glow:
                self.ball("detail", p, (r, r * 0.6, r * 0.75), 2)
            else:
                self.ball("ivoire", p, (r, r * 0.65, r), 2)
                self.ball("sombre", p + Vector((-s * r * 0.15, -r * 0.55, 0)), (r * 0.52, r * 0.35, r * 0.6), 1)

    # ---------------- décorations communes

    def crown(self, center, radius, key="or"):
        c = Vector(center)
        n = 7
        for i in range(n):
            a = i / n * math.tau
            p = c + Vector((math.cos(a) * radius, math.sin(a) * radius, 0))
            q = c + Vector((math.cos(a + math.tau / n) * radius, math.sin(a + math.tau / n) * radius, 0))
            self.rod(key, p, q, radius * 0.16, sides=5)
            self.spike(key, p, (math.cos(a) * 0.3, math.sin(a) * 0.3, 1), radius * 0.95, radius * 0.22, 4)
            if i % 2 == 0:
                self.ball("detail", p + Vector((0, 0, radius * 0.98)), radius * 0.13, 1)

    def crystals(self, points, size, key="detail", art_de=None):
        for p, d in points:
            p, d = Vector(p), Vector(d).normalized()
            if art_de:
                self.art = art_de(p.y)
            side = d.orthogonal().normalized()
            for k, (off, scale) in enumerate(((0, 1.0), (0.45, 0.65), (-0.4, 0.5))):
                base = p + side * off * size * 0.7
                tilt = (d + side * off * 0.6).normalized()
                mid = base + tilt * size * scale
                self.rod(key, base - tilt * 0.2, mid, size * 0.16 * scale, size * 0.28 * scale, 5)
                self.spike(key, mid, tilt, size * 0.5 * scale, size * 0.28 * scale, 5)

    def flames(self, points, size, art_de=None):
        for i, p in enumerate(points):
            p = Vector(p)
            if art_de:
                self.art = art_de(p.y)
            h = size * (1 - 0.15 * (i % 3))
            self.spike("detail", p, (0.1, 0.25, 1), h, h * 0.28)
            self.spike("detail", p + Vector((h * 0.25, h * 0.1, 0)), (0.5, 0.3, 1), h * 0.6, h * 0.18, 4)
            self.spike("detail", p + Vector((-h * 0.22, h * 0.15, 0)), (-0.5, 0.2, 1), h * 0.7, h * 0.18, 4)

    def orbs(self, center, radius, count, size, key="detail"):
        c = Vector(center)
        for i in range(count):
            a = i / count * math.tau + 0.4
            p = c + Vector((math.cos(a) * radius, math.sin(a) * radius * 0.7, math.sin(a * 2) * 1.1))
            self.ball(key, p, size, 1)

    def books(self, center, radius):
        c = Vector(center)
        for i in range(3):
            a = (-0.3, math.pi + 0.3, math.pi * 0.5)[i]
            p = c + Vector((math.cos(a) * radius, math.sin(a) * radius * 0.5 - 0.6, i * 0.9))
            self.cube("bois", p, (1.5, 0.45, 1.9), (0.2, 0.25 - i * 0.2, a * 0.15))
            self.cube("ivoire", p + Vector((0, -0.12, 0)), (1.25, 0.35, 1.65), (0.2, 0.25 - i * 0.2, a * 0.15))
            self.ball("detail", p + Vector((0, -0.35, 0)), 0.22, 1)

    def chains(self, start, end, links=6):
        a, b = Vector(start), Vector(end)
        for i in range(links):
            p = a.lerp(b, i / (links - 1))
            p.z -= math.sin(i / (links - 1) * math.pi) * 0.9
            self.cube("metal", p, (0.42, 0.2, 0.62) if i % 2 else (0.2, 0.42, 0.62), (0, 0.6, 0))

    def weapon(self, hand, scale=1.0):
        """Arme tenue à la main (hand = point de la poignée)."""
        h = Vector(hand)
        s = scale

        def at(x, y, z):
            return h + Vector((x, y, z)) * s

        def shaft(low, high, key="bois"):
            self.rod(key, at(0, 0, low), at(0, 0, high), 0.22 * s)

        if self.has("faux"):
            shaft(-3.8, 4.6)
            self.plate("metal", [at(0, 0, 4.7), at(-1.9, -0.3, 4.9), at(-3.6, -0.6, 3.4), at(-1.6, -0.3, 4.0), at(0, 0, 3.8)])
        if self.has("rateau"):
            shaft(-3.8, 4.4)
            self.cube("bois", at(0, 0, 4.5), (3 * s, 0.4 * s, 0.4 * s))
            for i in range(5):
                self.spike("bois", at(-1.3 + i * 0.65, 0, 4.5), (0, -0.3, -1), 1.1 * s, 0.18 * s, 4)
        if self.has("pioche"):
            shaft(-1.6, 3.4)
            for d in (-1, 1):
                self.limb("metal", [at(0, 0, 3.3), at(d * 1.1, 0, 3.35), at(d * 2.1, 0, 2.5)], [0.35 * s, 0.28 * s, 0.03], 4)
        if self.has("marteau"):
            shaft(-2.2, 3.8)
            self.cube("metal", at(0, 0, 4.2), (3.0 * s, 1.7 * s, 1.7 * s))
            for d in (-1, 1):
                self.cube("detail", at(d * 1.55, 0, 4.2), (0.25 * s, 1.2 * s, 1.2 * s))
        if self.has("epee"):
            self.rod("bois", at(0, 0, -0.9), at(0, 0, 0.5), 0.22 * s)
            self.cube("metal", at(0, 0, 0.6), (1.8 * s, 0.45 * s, 0.35 * s))
            self.cube("detail", at(0, 0, 2.6), (0.75 * s, 0.2 * s, 3.8 * s))
            self.spike("detail", at(0, 0, 4.5), (0, 0, 1), 1.1 * s, 0.4 * s, 4)
        if self.has("epee_geante"):
            self.rod("or", at(0, 0, -1.2), at(0, 0, 0.7), 0.3 * s)
            self.cube("or", at(0, 0, 0.8), (3.0 * s, 0.6 * s, 0.55 * s))
            self.cube("detail", at(0, 0, 3.8), (1.5 * s, 0.3 * s, 5.6 * s))
            self.spike("detail", at(0, 0, 6.6), (0, 0, 1), 1.8 * s, 0.8 * s, 4)
        if self.has("lance"):
            shaft(-4.5, 5.0)
            self.spike("metal", at(0, 0, 5.0), (0, 0, 1), 2.2 * s, 0.65 * s, 4)
            self.ball("or", at(0, 0, 4.9), 0.45 * s, 1)
        if self.has("crochet"):
            shaft(-0.6, 1.4)
            self.limb("metal", [at(0, 0, 1.4), at(0, -0.1, 2.4), at(-0.9, -0.2, 2.8), at(-1.3, -0.3, 1.9)], [0.24 * s, 0.24 * s, 0.2 * s, 0.03], 5)
        if self.has("sceptre"):
            shaft(-4.2, 4.0, "or")
            self.ball("detail", at(0, 0, 4.7), 0.85 * s, 2)
            for d in (-1, 1):
                self.limb("or", [at(0, 0, 3.9), at(d * 1.2, 0, 4.6), at(d * 0.5, 0, 5.9)], [0.22 * s, 0.18 * s, 0.03], 5)


# ---------------------------------------------------------------- silhouettes
# Chaque fonction renvoie (sommet de la tête, rayon) pour poser la couronne d'un boss.

def slime(m):
    frog = m.has("pattes")
    w = 1.12 if frog else 1.0
    # masse gélatineuse : 5 arêtes seulement (la subdivision 3 est coûteuse), sections elliptiques (rx, ry)
    # qui s'étalent au sol ; l'asymétrie vient des décalages de nœuds (corps penché vers la droite et l'avant)
    sk = Skeleton(subdiv=3)
    rim = sk.node((0.6, 0.3, 0.25), (5.0 * w, 4.1), "second")
    low = sk.node((0.9, 0.1, 1.5), (4.8 * w, 4.0), "corps", link=rim)
    mid = sk.node((0.9, -0.2, 2.8), (4.1 * w, 3.7), "corps", link=low)
    hi = sk.node((0.8, -0.5, 3.9), (3.0 * w, 2.9), "corps", link=mid)
    top = sk.node((0.6, -0.7, 4.9), (1.8, 1.7), "corps", link=hi)
    sk.node((0.5, -0.8, 5.6), (0.9, 0.85), "corps", link=top)
    m.skin(sk)
    # pseudopodes : racines enfoncées dans la masse, bouts arrondis qui touchent le sol ou se relèvent
    app = Skeleton(subdiv=2)
    r1 = app.node((-1.8, -1.6, 1.4), 1.6, "corps")
    app.chain([(-3.9, -3.5, 0.8), (-5.6, -4.6, 0.45)], [1.1, 0.7], "corps", start=r1)
    r2 = app.node((2.0, 1.6, 1.4), 1.5, "corps")
    app.chain([(4.6, 2.8, 1.0), (6.6, 3.8, 2.2)], [0.95, 0.4], "corps", start=r2)
    r3 = app.node((-0.8, 2.2, 1.6), 1.4, "second")
    app.chain([(-1.2, 3.8, 1.0), (-1.6, 5.6, 0.6)], [0.8, 0.35], "second", start=r3)
    m.skin(app)
    if frog:
        # pattes repliées (tubes légers, racines enfoncées dans la masse) et pieds qui s'étalent
        for s in (-1, 1):
            m.limb("corps", [(s * 1.6, 0.6, 2.0), (s * 3.2, 1.2, 1.0), (s * 5.9, 1.6, 0.8), (s * 5.0, -1.9, 0.3),
                             (s * 3.7, -3.2, 0.22)], [1.0, 1.1, 0.7, 0.4, 0.3], sides=6)
            m.limb("corps", [(s * 1.9, -2.6, 1.6), (s * 2.6, -4.4, 0.35)], [0.8, 0.45], sides=6)
            for k in (-1, 0, 1):
                m.ball("second", (s * 3.7 + k * 0.6, -3.7, 0.22), 0.36, 1)
    if m.has("tentacules"):
        for i in range(6):
            a = i / 6 * math.tau + 0.3
            d = Vector((math.cos(a), math.sin(a) * 0.9, 0))
            side = Vector((-d.y, d.x, 0))
            m.limb("second", [d * 3.4 + Vector((0, 0, 1.0)), d * 6.0 + side * 0.8 + Vector((0, 0, 0.5)),
                              d * 7.4 + Vector((0, 0, 2.2))], [0.8, 0.45, 0.07], sides=5)
    if m.has("orbes"):
        # orbes portées par de fines attaches enfoncées dans la gelée : rien ne flotte
        for i in range(5):
            a = i / 5 * math.tau + 0.4
            p = Vector((math.cos(a) * 5.4, math.sin(a) * 4.8, 3.4 + math.sin(a * 2) * 0.9))
            m.rod("second", p * 0.55 + Vector((0, 0, 1.5)), p, 0.2, 0.15, 5)
            m.ball("detail", p, 0.5, 1)
    if frog:
        m.eyes((0, -2.9, 4.1), 1.9, 0.85)
        m.cube("sombre", (0, -3.5, 1.9), (3.2, 0.3, 0.28))
    else:
        m.eyes((0, -3.3, 3.5), 1.25, 0.78)
        m.ball("sombre", (0, -3.4, 2.3), (0.8, 0.22, 0.3), 1)
    # noyau visible au travers de la gelée et bulles emprisonnées près de la surface
    m.ball("detail", (0.8, -2.6, 2.2), (1.5 * w, 1.2, 1.2), 1)
    for p, r in (((-2.4, -2.6, 2.0), 0.36), ((2.1, -2.6, 1.7), 0.33), ((-0.9, -2.4, 4.6), 0.26)):
        m.ball("second", p, r, 1)
    if m.has("pousse"):
        m.limb("sombre", [(0.4, -0.6, 6.1), (0.6, -0.6, 7.5)], [0.22, 0.15])
        for s in (-1, 1):
            m.plate("second", [(0.6, -0.6, 7.4), (0.6 + s * 1.3, -1.1, 8.5), (0.6 + s * 2.4, -0.6, 8.0), (0.6 + s * 1.3, -0.1, 7.6)])
    if m.has("cristaux"):
        m.crystals([((0.5, 0.3, 5.6), (0, 0, 1)), ((3.4, 0.2, 3.6), (1, 0, 1)), ((-3.4, 0.6, 3.0), (-1, 0.4, 0.8))], 2.2, "second")
    if m.has("epines"):
        for i in range(9):
            a = i / 9 * math.tau
            d = Vector((math.cos(a), math.sin(a) * 0.8 + 0.35, 0.5)).normalized()
            m.spike("second", Vector((math.cos(a) * 3.6, math.sin(a) * 3.2, 2.6)), d, 1.9, 0.5)
    if m.has("verrues"):
        for i in range(11):
            a = i * 2.4
            z = 1.4 + (i % 4) * 0.7
            m.ball("second", Vector((math.cos(a) * 4.0, math.sin(a) * 3.6 + 0.3, z)), 0.5 + (i % 3) * 0.2, 1)
    if m.has("flammes_dos"):
        m.flames([(0, 0.2, 5.6), (1.9, 0.1, 4.6), (-1.9, 0.2, 4.6)], 2.8)
    return Vector((0, 0, 7.0)), 2.2


def tronc(y):
    """Articulation du tronc qui porte un accessoire posé sur le dos ou le flanc à la profondeur y."""
    return "Poitrine" if y < -0.4 else "Colonne"


def bete(m):
    deer = m.has("long_cou")
    low = m.has("queue_epaisse")  # lézard : bas sur pattes
    z = 3.0 if low else (6.0 if deer else 4.6)
    k = 0.85 if low else 1.0  # lézard : corps plus plat
    thin = 0.65 if deer or m.has("queue_fine") else 0.95  # finesse des membres
    head = Vector((0, -5.2, z + 4.0)) if deer else Vector((0, -4.6, z + (0.3 if low else 1.2)))
    neck = Vector((0, -2.8, z + (0.8 if deer else 0.4)))
    skull = Vector((0, -4.6, z + 3.6)) if deer else Vector((0, head.y + 0.85, head.z - 0.35))
    snout = head + Vector((0, -1.75, -0.35))
    jaw_z = snout.z - 0.2
    tail = Vector((0, 4.0, z + 0.3))
    sk = Skeleton(subdiv=2)  # tronc, cou, queue
    hd = Skeleton(subdiv=2)  # tête : crâne, museau, mâchoire, oreilles
    mb = Skeleton(subdiv=2)  # pattes

    # tronc : croupe, bassin, reins, garrot avec bosse musculaire, poitrine, poitrail, ventre, flancs
    croupe = sk.node((0, 3.7, z - 0.1), (1.4 * k, 1.5 * k), "corps", art="Bassin")
    bassin = sk.node((0, 2.5, z + 0.05), (1.95 * k, 1.9 * k), "corps", art="Bassin", link=croupe)
    reins = sk.node((0, 1.1, z + 0.3), (2.05 * k, 2.0 * k), "corps", art="Colonne", link=bassin)
    garrot = sk.node((0, -0.4, z + 0.35), (2.15 * k, 2.05 * k), "corps", art="Poitrine", link=reins)
    sk.node((0, -0.9, z + 1.0), (1.5 * k, 1.5 * k), "corps", art="Poitrine", link=garrot)  # bosse d'épaule
    poitrine = sk.node((0, -1.6, z + 0.05), (2.05 * k, 2.1 * k), "corps", art="Poitrine", link=garrot)
    poitrail = sk.node((0, -2.5, z - 0.15), (1.55 * k, 1.6 * k), "corps", art="Poitrine", link=poitrine)
    sk.node((0, 0.6, z - 1.1), (1.7 * k, 1.0 * k), "second", art="Colonne", link=reins)  # ventre
    for s in (-1, 1):
        sk.node((s * 1.75, 0.6, z - 0.2), 0.95 * k, "corps", art="Colonne", link=reins)  # flanc musclé

    # cou musclé (articulation Cou) ; la nuque du crâne (articulation Tete) est un squelette à part
    cou = sk.node(tuple(neck), 1.35 if deer else 1.7, "corps", art="Cou", link=poitrail)
    sk.node(tuple((neck + skull) / 2), 0.95 if deer else 1.35, "corps", art="Cou", link=cou)
    nuque = hd.node(tuple(skull), 0.85 if deer else 1.0, "corps", art="Tete")

    # tête : crâne, sommet, arcades, joues, museau et mufle (second), mâchoire inférieure (Machoire)
    crane = hd.node(tuple(head + Vector((0, 0.1, 0.05))), (1.4, 1.45), "corps", art="Tete", link=nuque)
    hd.node(tuple(head + Vector((0, 0.5, 0.95))), (1.05, 1.1), "corps", art="Tete", link=crane)
    hd.node(tuple(head + Vector((0, -0.65, 0.8))), (0.85, 0.8), "corps", art="Tete", link=crane)
    for s in (-1, 1):
        hd.node(tuple(head + Vector((s * 0.85, -0.7, -0.2))), 0.72, "corps", art="Tete", link=crane)
    museau = hd.node(tuple(snout + Vector((0, 0.85, 0.1))), (0.98, 0.92), "second", art="Tete", link=crane)
    museau2 = hd.node(tuple(snout), (0.9, 0.82), "second", art="Tete", link=museau)
    hd.node(tuple(snout + Vector((0, -0.9, 0))), (0.66, 0.56), "second", art="Tete", link=museau2)  # mufle
    mach = hd.node(tuple(snout + Vector((0, 0.9, -0.35))), (0.85, 0.55), "second", art="Machoire", link=museau)
    hd.node(tuple(snout + Vector((0, 0.05, -0.55))), (0.62, 0.42), "second", art="Machoire", link=mach)

    # oreilles : cartilage en chaîne courbe qui s'affine (ou oreilles rondes de rongeur)
    if m.has("oreilles", "oreilles_pointues", "grandes_oreilles"):
        big = 2.7 if m.has("grandes_oreilles") else 1.6
        for s in (-1, 1):
            base = head + Vector((s * 1.0, 0.2, 0.9))
            if m.has("oreilles") and m.has("queue_fine"):  # rongeur : oreilles rondes
                rond = hd.node(tuple(base + Vector((s * 0.5, 0, 0.7))), (0.95, 0.9), "second", art="Tete", link=crane)
                hd.node(tuple(base + Vector((s * 0.6, 0.15, 0.85))), (0.85, 0.8), "second", art="Tete", link=rond)
            else:
                pts = [base, base + Vector((s * big * 0.3, 0.1, big * 0.6)), base + Vector((s * big * 0.5, 0.25, big))]
                prev = crane
                for i, (p, r) in enumerate(zip(pts, (0.5, 0.36, 0.1))):
                    prev = hd.node(tuple(p), r, "corps" if i < 2 else "second", art="Tete", link=prev)

    # pattes : masse d'épaule ou de cuisse, bras ou cuisse musclé, articulation (coude ou genou),
    # canon fin, poignet ou jarret, pied avec coussinet sombre et griffes
    for sx in (-1, 1):
        cote = "G" if sx > 0 else "D"  # le monstre regarde vers -Y : sa gauche est +X
        for y in (-2.4, 2.9):
            avant = y < 0
            noms = ("EpauleAv", "CoudeAv", "PatteAv") if avant else ("HancheAr", "GenouAr", "PatteAr")
            arts = [n + cote for n in noms]
            if low:
                points = [(sx * 1.4, y, z), (sx * 3.3, y - 0.3, z - 0.6), (sx * 3.5, y - 0.8, 0.35)]
                radii = [0.8, 0.6, 0.45]
            else:
                points = [(sx * 1.4, y, z - 0.4), (sx * 1.65, y + (0.5 if y > 0 else -0.1), z * 0.45), (sx * 1.65, y - 0.2, 0.4)]
                radii = [thin * 1.3, thin * 0.8, thin * 0.55]
            p0, p1, p2 = (Vector(p) for p in points)
            prev = None
            if not low:
                prev = mb.node((sx * 1.6, y, z - 0.7), thin * 1.4, "corps", art=arts[0])  # épaule ou cuisse
            haut = mb.node(tuple(p0), radii[0], "corps", art=arts[0], link=prev)
            # muscle du bras ou du mollet, bombé vers l'extérieur et vers l'arrière
            bombe = 0.0 if low else 0.25 * thin
            muscle = mb.node(tuple(p0.lerp(p1, 0.45) + Vector((sx * 0.2, 0 if avant else 0.25, 0))),
                             (radii[0] + radii[1]) / 2 + bombe, "corps", art=arts[0], link=haut)
            coude = mb.node(tuple(p1), radii[1], "corps", art=arts[1], link=muscle)  # coude ou genou marqué
            canon = mb.node(tuple(p1.lerp(p2, 0.5)), (radii[1] + radii[2]) / 2 * 0.9, "corps", art=arts[1], link=coude)
            poignet = mb.node(tuple(p2), radii[2], "corps", art=arts[2], link=canon)
            pied_x = sx * (3.5 if low else 1.65)
            meta = mb.node((pied_x, y - (0.7 if low else 0.4), 0.22), 0.42, "sombre", art=arts[2], link=poignet)
            mb.node((pied_x, y - (1.0 if low else 0.55), 0.35), (0.55, 0.7), "sombre", art=arts[2], link=meta)  # coussinet
            m.art = arts[2]
            for dx in (-0.22, 0.0, 0.22):  # griffes
                m.spike("ivoire", (pied_x + dx, y - (1.25 if low else 0.8), 0.18), (dx * 0.4, -1, -0.5), 0.38, 0.1, 4)
            m.pivots.update(zip(arts, points))  # épaule ou hanche, coude ou genou, poignet ou jarret

    # queue : une chaîne de nœuds depuis le croupion (Queue1 puis Queue2 pour la pointe)
    if m.has("queue_fine"):
        pts = [tail, tail + Vector((0.5, 2.4, -1.0)), tail + Vector((1.6, 4.2, 0.2)), tail + Vector((1.2, 5.0, 1.8))]
        rayons = [0.45, 0.33, 0.22, 0.06]
        tags = ["second"] * 4
        arts_q = ["Queue1", "Queue2", "Queue2", "Queue2"]
        tail2 = pts[1]
    elif m.has("queue_touffue"):
        pts = [tail, tail + Vector((0, 2.0, 0.9)), tail + Vector((0, 2.9, 1.5)), tail + Vector((0, 4.2, 2.1))]
        rayons = [0.7, 1.15, 1.2, 0.75]
        tags = ["corps", "corps", "corps", "second"]
        arts_q = ["Queue1", "Queue1", "Queue2", "Queue2"]
        tail2 = tail + Vector((0, 1.7, 0.75))
    elif low:
        pts = [tail, tail + Vector((1.0, 3.2, -1.3)), tail + Vector((-0.6, 5.8, -1.6)), tail + Vector((0.6, 7.6, -0.4))]
        rayons = [1.35, 0.95, 0.55, 0.1]
        tags = ["corps"] * 4
        arts_q = ["Queue1", "Queue2", "Queue2", "Queue2"]
        tail2 = pts[1]
    else:
        pts = [tail, tail + Vector((0, 1.0, 1.1))]
        rayons = [0.5, 0.1]
        tags = ["corps"] * 2
        arts_q = ["Queue1", "Queue1"]
        tail2 = tail + Vector((0, 0.5, 0.55))  # moignon : la pièce Queue2 reste sans maillage
    # queue : squelette à part (base cachée dans le croupion), pour que ses faces ne soient attribuées
    # qu'aux articulations Queue1 et Queue2 et non au gros nœud du croupion
    tq = Skeleton(subdiv=2)
    prev = None
    for p, r, t, a in zip(pts, rayons, tags, arts_q):
        prev = tq.node(tuple(p), r, t, art=a, link=prev)

    m.skin(sk)  # surface lisse pour tronc et cou
    m.skin(tq)  # surface lisse pour la queue
    m.skin(hd)  # surface lisse pour la tête et les oreilles
    m.skin(mb)  # surface lisse pour les pattes
    if low:
        m.art = "Queue2"
        m.flames([pts[-1]], 2.0)
    m.art = "Tete"
    m.ball("sombre", snout + Vector((0, -1.18, 0.15)), (0.42, 0.28, 0.32), 1)  # bout du museau
    for s in (-1, 1):
        m.ball("sombre", snout + Vector((s * 0.24, -1.12, 0.42)), (0.12, 0.1, 0.1), 1)  # narines
    m.rod("sombre", snout + Vector((-0.75, 0.3, -0.35)), snout + Vector((0.75, 0.3, -0.35)), 0.07, sides=4)  # bouche
    if m.has("crocs"):  # dents visibles : crocs supérieurs (Tete) et inférieurs (Machoire)
        for s in (-1, 1):
            for dy in (0.1, 0.55):
                m.art = "Tete"
                m.spike("ivoire", snout + Vector((s * 0.55, 0.25 + dy, -0.5)), (0, 0, -1), 0.5, 0.13, 4)
                m.art = "Machoire"
                m.spike("ivoire", snout + Vector((s * 0.5, 0.25 + dy, -0.6)), (0, 0, 1), 0.4, 0.12, 4)
    m.art = "Cou"  # collerette de petites mèches sur le poitrail
    for i in range(5):
        x = (i - 2) * 0.6
        base = neck + Vector((x, -1.7 if not deer else -1.35, -0.6 if not deer else -0.5))
        m.plate("second", [base + Vector((x * 0.2 - 0.2, 0, 0)), base + Vector((x * 0.3, -0.4, -0.5)),
                           base + Vector((x * 0.2 + 0.2, 0, 0))])
    m.art = "Tete"
    m.eyes(head + Vector((0, -1.45, 0.45)), 0.82, 0.34, m.has("lueur", "flammes_dos", "cristaux"))

    if m.has("criniere"):
        for i in range(8):
            t = i / 7
            base = head.lerp(Vector((0, 0.4, z + 1.7)), t) + Vector((0, 0.4, 0.8))
            m.art = "Tete" if base.y < skull[1] else "Cou" if base.y < -2.3 else tronc(base.y)
            for s in (-0.7, 0, 0.7):
                m.spike("second", base + Vector((s, 0, -abs(s) * 0.4)), (s * 0.6, 0.8, 1), 1.7 - t * 0.5, 0.5, 4)
    if m.has("defenses"):
        m.art = "Machoire"
        for s in (-1, 1):
            root = snout + Vector((s * 0.75, -0.3, -0.35))
            m.limb("ivoire", [root, root + Vector((s * 0.6, -0.9, 0.1)), root + Vector((s * 0.7, -0.9, 1.4))], [0.34, 0.25, 0.03], 5)
    if m.has("plaques"):
        key = "second" if not m.has("lueur") else "detail"
        for i, y in enumerate((-2.4, -0.7, 1.0, 2.7)):
            m.art = tronc(y)
            m.cube(key, (0, y, z + 2.2 - abs(i - 1) * 0.12), (3.0, 1.45, 0.55), (-0.14, 0, 0))
            for s in (-1, 1):
                m.cube(key, (s * 1.95, y, z + 1.2), (0.5, 1.4, 1.8), (-0.14, s * 0.4, 0))
    m.art = "Tete"
    if m.has("bois_de_cerf"):
        scale = 1.5 if m.boss else 1.0
        for s in (-1, 1):
            a = head + Vector((s * 0.7, 0.3, 1.0))
            b = a + Vector((s * 1.5, 0.5, 1.7)) * scale
            c = b + Vector((s * 1.5, -0.1, 1.5)) * scale
            d = c + Vector((s * 0.4, -0.5, 1.8)) * scale
            m.limb("second" if not m.boss else "or", [a, b, c, d], [0.42, 0.32, 0.22, 0.04], 5)
            for p, v in ((a.lerp(b, 0.7), (0, -1, 1.1)), (b, (s * 0.2, 0.5, 1.2)), (c, (s, 0.2, 0.5))):
                m.spike("second" if not m.boss else "or", p, v, 1.7 * scale, 0.24, 5)
            if m.has("lueur"):
                m.ball("detail", d, 0.38 * scale, 1)
    if m.has("cornes_courbes"):
        for s in (-1, 1):
            a = head + Vector((s * 0.7, 0, 1.0))
            m.limb("ivoire", [a, a + Vector((s * 0.7, 0.8, 1.9)), a + Vector((s * 1.4, 2.5, 1.8)),
                              a + Vector((s * 1.8, 3.1, 0.4))], [0.55, 0.45, 0.3, 0.04], 6)
    if m.has("barbiche"):
        m.art = "Machoire"
        m.spike("sombre", snout + Vector((0, 0.1, -0.5)), (0, -0.1, -1), 1.8, 0.45)
    if m.has("cristaux"):
        m.crystals([((0, -1.4, z + 2.1), (0, -0.2, 1)), ((0.7, 1.0, z + 1.9), (0.3, 0.3, 1)), ((-0.6, 2.7, z + 1.5), (-0.3, 0.6, 1))], 2.0, art_de=tronc)
    if m.has("epines"):
        for i in range(6):
            m.art = tronc(-2.2 + i * 1.15)
            m.spike("sombre", (0, -2.2 + i * 1.15, z + 1.7), (0, 0.4, 1), 1.4, 0.45, 4)
    if m.has("flammes_dos"):
        m.flames([(0, -1.2, z + 1.8), (0, 0.9, z + 1.9), (0, 2.8, z + 1.5)], 2.3, art_de=tronc)
    if m.has("lueur"):
        for s in (-1, 1):
            for i in range(3):
                m.art = tronc(-1.2 + i * 1.5)
                m.ball("detail", (s * 2.2, -1.2 + i * 1.5, z + 0.3 + (i % 2) * 0.5), (0.18, 0.5, 0.28), 1)
    m.pivots.update({
        "Bassin": (0, 2.9, z - 0.2),
        "Colonne": (0, 1.6, z + 0.2),
        "Poitrine": (0, -0.6, z + 0.25),
        "Cou": neck,
        "Tete": skull,
        "Machoire": (0, snout.y + 0.85, jaw_z),
        "Queue1": tail,
        "Queue2": tail2,
    })
    return head + Vector((0, 0.1, 1.35)), 1.1


def humanoide(m):
    small = m.has("pioche")  # gobelin : grosse tête, corps court, bras longs
    hands = []
    robe = m.has("capuche") and m.has("sceptre", "rateau")
    rag = m.has("haillons", "bandelettes", "paille")
    hip = 3.0 if small else 4.6          # hanche : les jambes font ~45 % de la taille
    chest = hip + (2.0 if small else 2.5)
    hr = 1.5 if small else 1.1           # rayon de la tête
    head = Vector((0, -0.3, chest + 1.05 + hr * 0.9))
    skin = "second" if m.has("capuche") else "corps"

    def P(x, y, z):  # point de la tête en coordonnées normalisées (rayon 1 = hr)
        return head + Vector((x * hr, y * hr, z * hr))

    # tronc, membres, crâne : une surface continue (subdiv 1 seulement pour les personnages très chargés, budget)
    sk = Skeleton(subdiv=1 if len(m.feats) >= 5 else 2)
    fine = Skeleton(subdiv=1)  # mains, pieds, visage, cheveux : détails à faible coût
    pelvis = sk.node((0, 0, hip), (1.2, 0.85), "second")
    waist = sk.node((0, 0, hip + 0.9), (0.95, 0.68), "corps", link=pelvis)
    ribs = sk.node((0, -0.05, chest - 0.3), (1.25, 0.82), "corps", link=waist)
    top = sk.node((0, -0.05, chest + 0.35), (1.42, 0.78), "corps", link=ribs)
    neck = sk.node((0, -0.15, chest + 0.95), 0.46, skin, link=top)
    jaw = sk.node(P(0, 0.05, -0.85), (0.42 * hr, 0.40 * hr), skin, link=neck)
    sk.node(P(0, -0.42, -0.7), (0.30 * hr, 0.26 * hr), skin, link=jaw)                      # menton
    cheek_low = sk.node(P(0, 0.0, -0.5), (0.80 * hr, 0.70 * hr), skin, link=jaw)            # mâchoire
    cheek = sk.node(P(0, 0.0, -0.12), (0.93 * hr, 0.86 * hr), skin, link=cheek_low)         # pommettes
    temple = sk.node(P(0, 0.03, 0.38), (0.90 * hr, 0.86 * hr), skin, link=cheek)
    crown = sk.node(P(0, 0.05, 0.80), (0.60 * hr, 0.62 * hr), skin, link=temple)
    sk.node(P(0, 0.05, 1.0), (0.22 * hr, 0.24 * hr), skin, link=crown)                      # sommet du crâne
    for s in (-1, 1):
        # jambes : hanche, cuisse, genou, mollet, cheville (la botte remonte jusqu'au mollet)
        hipn = sk.node((s * 0.75, 0, hip - 0.2), (0.80, 0.78), "second", link=pelvis)
        thigh = sk.node((s * 0.85, -0.05, hip * 0.74), (0.74, 0.70), "second", link=hipn)
        knee = sk.node((s * 0.88, -0.2, hip * 0.50), (0.48, 0.46), "second", link=thigh)
        calf = sk.node((s * 0.90, 0.12, hip * 0.27), (0.56, 0.52), "second", link=knee)
        sk.node((s * 0.92, 0.02, 0.55), (0.32, 0.30), "sombre", link=calf)
        # bras : épaule, biceps, coude, avant-bras, poignet (main et doigts dans `fine`)
        elbow_p = Vector((s * 2.35, -0.3, hip + 0.75))
        hand_p = Vector((s * 2.95, -0.9, hip - 1.2))
        shoulder = sk.node((s * 1.72, -0.05, chest + 0.1), 0.72, "corps", link=top)
        bicep = sk.node((s * 2.12, -0.08, hip + 1.7), (0.60, 0.55), "corps", link=shoulder)
        elbow = sk.node(elbow_p, 0.42, "corps", link=bicep)
        fore = sk.node(elbow_p + (hand_p - elbow_p) * 0.4 + Vector((0, 0.15, 0)), (0.68, 0.58), "corps", link=elbow)
        sk.node(hand_p + Vector((0, 0, 0.1)), 0.42, "corps", link=fore)
        hands.append(hand_p)
        # pieds : talon, plante, orteils
        heel = fine.node((s * 0.92, 0.30, 0.26), (0.36, 0.26), "sombre")
        ball = fine.node((s * 0.95, -0.50, 0.20), (0.40, 0.22), "sombre", link=heel)
        fine.node((s * 0.95, -0.95, 0.14), (0.22, 0.15), "sombre", link=ball)
        # mains : paume, quatre doigts, pouce
        palm = fine.node(hand_p + Vector((0, -0.12, -0.32)), (0.60, 0.38), "corps")
        for k in (-1.5, -0.5, 0.5, 1.5):
            x = k * 0.2
            fine.chain([hand_p + Vector((x, -0.12, -0.55)), hand_p + Vector((x * 1.15, -0.22, -0.92))],
                       [0.2, 0.14], "corps", start=palm)
        fine.chain([hand_p + Vector((-s * 0.35, -0.25, -0.30)), hand_p + Vector((-s * 0.6, -0.5, -0.55))],
                   [0.21, 0.15], "corps", start=palm)
    # visage : arcade sourcilière, nez, bouche, oreilles
    fine.chain([P(-0.44, -0.86, 0.36), P(0, -0.92, 0.40), P(0.44, -0.86, 0.36)], [0.13 * hr] * 3, skin)
    fine.chain([P(0, -0.90, 0.22), P(0, -1.04, -0.08), P(0, -0.96, -0.20)], [0.11 * hr, 0.13 * hr, 0.10 * hr], skin)
    fine.chain([P(-0.24, -0.90, -0.42), P(0, -0.96, -0.42), P(0.24, -0.90, -0.42)], [0.07 * hr] * 3, skin)
    for s in (-1, 1):
        fine.chain([P(s * 0.92, 0.0, 0.25), P(s * 1.0, 0.1, -0.12)], [0.13 * hr, 0.19 * hr], skin)
    if not (small or m.has("capuche", "casque", "bandelettes")):  # momie : les bandelettes couvrent la tête
        # cheveux : bandeau arrondi qui épouse le crâne (pas de bout plat au sommet), de la frange à la nuque
        hs = Skeleton(subdiv=1)  # mèche fine : petite section, donc pas de boîte même à subdiv 1
        # nœuds posés sur la surface du crâne (rayon ~0.9 hr), petite section : la mèche épouse le crâne
        hs.chain([P(0, -0.66, 0.6), P(0, -0.3, 0.88), P(0, 0.2, 0.95), P(0, 0.6, 0.7), P(0, 0.85, 0.2), P(0, 0.85, -0.3)],
                 [(0.3 * hr, 0.26 * hr), (0.3 * hr, 0.26 * hr), (0.3 * hr, 0.26 * hr),
                  (0.3 * hr, 0.26 * hr), (0.26 * hr, 0.24 * hr), (0.2 * hr, 0.2 * hr)], "sombre")
        m.skin(hs)
    if robe:
        sk.node((0, 0, 1.2), (2.4, 1.8), "second", link=pelvis)
    m.skin(sk)
    m.skin(fine)
    if not robe:
        # ceinture : anneau de cuir autour de la taille
        for i in range(12):
            a, b = i / 12 * math.tau, (i + 1) / 12 * math.tau
            c = Vector((0, 0, hip + 0.9))
            m.rod("sombre", c + Vector((math.cos(a) * 1.0, math.sin(a) * 0.72, 0)),
                  c + Vector((math.cos(b) * 1.0, math.sin(b) * 0.72, 0)), 0.12, sides=4)
    m.eyes(head + Vector((0, -hr * 0.9, 0.14)), hr * 0.36, hr * 0.16, not small or m.has("capuche"))
    m.weapon(hands[1], 0.95)

    if rag:
        for i in range(9):
            a = i / 9 * math.tau
            base = Vector((math.cos(a) * 1.45, math.sin(a) * 1.3, hip + 0.2))
            side = Vector((-math.sin(a), math.cos(a), 0)) * 0.5
            tip = base + Vector((math.cos(a) * 0.6, math.sin(a) * 0.5, -1.5 - (i % 3) * 0.45))
            m.plate("detail" if m.has("paille") and i % 2 else ("bois" if m.has("paille") else "second"),
                    [base - side, base + side, tip])
    if m.has("bandelettes"):
        for i, h in enumerate((hip + 0.9, hip + 1.7, chest - 0.1, head.z + 0.5, head.z - 0.7)):
            r = 1.52 if h < chest else 1.9 if h == chest - 0.1 else hr * 0.99
            c = Vector((0, 0 if h < head.z - 1 else head.y, h))
            n = 10
            for k in range(n):
                a, b = k / n * math.tau, (k + 1) / n * math.tau
                tilt = 0.28 if i % 2 else -0.28
                m.rod("ivoire", c + Vector((math.cos(a) * r, math.sin(a) * r, math.cos(a) * tilt)),
                      c + Vector((math.cos(b) * r, math.sin(b) * r, math.cos(b) * tilt)), 0.17, sides=4)
        m.plate("ivoire", [(-2.8, -1.0, hip - 0.4), (-2.3, -1.0, hip - 0.4), (-2.9, -1.5, 0.8)])
    if m.has("paille"):
        for s in (-1, 1):
            hand = hands[0 if s < 0 else 1]
            for k in (-1, 0, 1):
                m.spike("detail", hand, (s * 0.5, k * 0.5 - 0.3, -1), 1.5, 0.28, 4)
        m.cube("bois", (0, 0.6, chest + 0.4), (7.2, 0.35, 0.35))
    if m.has("capuche"):
        # capuchon : tube de peau autour du crâne, ouvert devant (le visage reste dans l'ombre), pli qui tombe dans le dos
        hd = Skeleton(subdiv=1)
        hd.chain([P(0, -0.3, 0.85), P(0, 0.2, 1.15), P(0, 0.75, 0.8), P(0, 1.0, 0.25), P(0, 0.95, -0.45), P(0, 0.85, -1.0)],
                 [(0.95 * hr, 1.0 * hr), (1.12 * hr, 1.15 * hr), (1.12 * hr, 1.18 * hr),
                  (1.0 * hr, 1.1 * hr), (0.95 * hr, 1.0 * hr), (0.8 * hr, 0.85 * hr)], "corps")
        m.skin(hd)
        m.spike("corps", head + Vector((0, 0.8, 1.2)), (0, 0.8, 0.6), 1.7, 0.8)
        m.plate("corps", [(-1.8, 0.8, chest + 0.6), (1.8, 0.8, chest + 0.6), (2.6, 2.2, 0.8), (-2.6, 2.2, 0.8)])
    if m.has("chapeau"):
        top = head.z + hr * 0.7
        m.rod("bois", (0, head.y, top), (0, head.y, top + 0.3), 2.5, 2.4, 10)
        m.limb("bois", [(0, head.y, top + 0.2), (0.15, head.y, top + 1.5), (1.0, head.y + 0.3, top + 2.5)], [1.4, 0.85, 0.05], 8)
    if m.has("casque"):
        m.ball("metal", head + Vector((0, 0.1, hr * 0.55)), (hr * 1.12, hr * 1.08, hr * 0.75))
        m.ball("detail", head + Vector((0, -hr * 1.0, hr * 0.85)), 0.42, 1)
    if m.has("oreilles_pointues"):
        for s in (-1, 1):
            a = head + Vector((s * hr * 0.9, 0, 0.1))
            m.plate("corps", [a + Vector((0, 0, 0.6)), a + Vector((s * 2.0, 0.5, 0.9)), a + Vector((0, 0, -0.5))])
        m.spike("corps", head + Vector((0, -hr * 0.95, -0.25)), (0, -1, -0.3), 1.1, 0.35)
    if m.has("algues"):
        for i in range(8):
            a = i * 0.9
            p = head + Vector((math.cos(a) * hr * 0.9, math.sin(a) * hr * 0.6 + 0.3, hr * 0.6))
            out = Vector((math.cos(a), abs(math.sin(a)) + 0.2, 0)).normalized()
            m.limb("sombre", [p, p + out * 0.8 + Vector((0, 0, -1.0)), p + out * 0.7 + Vector((0, 0, -3.0 - i % 3 * 0.5))], [0.22, 0.17, 0.03], 4)
    if m.has("tablier"):
        m.cube("second", (0, -1.62, hip + 0.4), (2.4, 0.3, 3.4))
        m.cube("metal", (0, -1.82, hip + 1.1), (2.5, 0.15, 0.35))
    if m.has("fissures"):
        for p, ang in (((0.5, -1.75, chest), 0.6), ((-0.7, -1.65, chest - 0.8), -0.5), ((0.2, -1.72, chest - 1.5), 0.3),
                       ((-1.1, -0.85, 1.6), 0.4), ((1.2, -0.85, 2.4), -0.6)):
            m.cube("detail", p, (0.22, 0.2, 1.3), (0, ang, 0))
    if m.has("cristaux"):
        m.crystals([((1.9, 0.1, chest + 0.7), (0.5, 0, 1)), ((-1.9, 0.1, chest + 0.7), (-0.5, 0, 1))], 1.7)
    if m.has("livres"):
        m.books((0, 0, chest - 0.8), 4.6)
    return head + Vector((0, 0.1, hr * 1.15)), hr * 0.8


def carapace(m):
    dome = m.has("dome")
    seg = m.has("segments")
    spider = m.has("abdomen")
    z = 3.0
    # Carapace : une colonne de sections ovales (station = (y, demi-largeur, hauteur)) reliées par le
    # squelette lissé : un tronc continu de la tête à l'arrière, sans nœuds latéraux (budget de triangles).
    if spider:
        stations = [(-2.8, 1.4, 1.0), (-1.4, 2.2, 1.5), (0.0, 2.6, 2.0), (1.4, 2.7, 2.2), (2.8, 2.4, 1.8), (4.2, 1.5, 1.1)]
    elif seg:
        stations = [(-3.0, 2.0, 1.0), (-1.5, 2.9, 1.5), (0.0, 3.1, 1.5), (1.5, 2.9, 1.4), (3.0, 2.0, 1.0)]
    elif dome:
        stations = [(-3.4, 2.0, 0.8), (-2.0, 3.0, 1.8), (-0.4, 3.5, 2.4), (1.2, 3.5, 2.5), (2.8, 2.8, 1.8), (3.8, 1.8, 0.8)]
    else:
        stations = [(-3.4, 1.8, 0.8), (-2.0, 3.0, 1.6), (-0.4, 3.7, 2.1), (1.2, 3.5, 2.0), (2.6, 2.5, 1.2)]
    top = z + 1.3 * max(h for _, _, h in stations)
    front = stations[0][0] - 0.6
    sk = Skeleton(subdiv=2)  # carapace, pattes, tête : surface lisse
    centres, prev = [], None
    for y, w, h in stations:  # tronc : chaîne de sections ovales (demi-largeur w, demi-hauteur h)
        c = sk.node((0, y, z + 0.5 * h), (w, h * 0.9), "corps", link=prev)
        centres.append(c)
        prev = c

    # pattes : hanche, genou (haut), cheville, tarse (sombre) ; chaque articulation a son propre rayon
    # pattes : squelette à part (subdiv 1 pour le budget de triangles) ; la hanche est enfouie dans le corps
    pairs = 4 if m.has("huit_pattes") else 3
    reach = 7.0 if m.has("huit_pattes") else 5.8
    pat = Skeleton(subdiv=1)
    for s in (-1, 1):
        for i in range(pairs):
            y = -2.2 + i * (3.8 / (pairs - 1))
            d = (i - (pairs - 1) / 2) * 1.0
            lift = 2.2 if spider else 1.8
            pat.chain([(s * 2.4, y, z - 0.2), (s * reach * 0.55, y + d * 0.6, z + lift + 0.5),
                       (s * reach * 0.9, y + d * 1.1, z * 0.4), (s * reach, y + d * 1.4, 0.05)],
                      [0.7, 0.66, 0.36, 0.13], "second")  # genou renflé : articulation visible
    m.skin(pat)

    # tête : sur un cou (tortue) ou collée à l'avant du bouclier
    if m.has("tete_longue"):
        cou = sk.chain([(0, -4.3, z - 0.1), (0, -5.0, z + 0.6)], [1.0, 0.85], "second", start=centres[0])
        head = sk.node((0, -5.6, z + 1.1), (1.25, 1.2), "second", link=cou[-1])
        hy = -5.6
    else:
        head = sk.node((0, front, z - 0.3), (1.3, 1.0), "second", link=centres[0])
        hy = front
    if m.has("pinces"):
        # pinces : squelette à part (subdiv 1, budget de la couleur "corps" déjà pris par la carapace) ;
        # le bras naît à l'intérieur du bord latéral, donc il se fond dans le corps sans le toucher par un nœud.
        big = 1.35 if m.boss else 1.0
        pin = Skeleton(subdiv=1)
        for s in (-1, 1):
            k = big * (1.25 if s > 0 else 0.95)
            bras = pin.chain([(s * 2.8, -2.3, z - 0.1), (s * 4.9, -3.0, z + 0.1), (s * 5.6, -3.5, z + 0.3)],
                             [0.8, 0.6, 0.5], "corps")
            paume = Vector((s * 6.2, -4.2, z + 0.4))
            main = pin.node(paume, (1.25 * k, 1.0 * k), "corps", link=bras[-1])
            pt = lambda dx, dy, dz: paume + Vector((s * dx, dy, dz)) * k
            pin.chain([pt(0.8, -0.5, 0.3), pt(1.5, -1.5, 0.3), pt(1.2, -2.4, 0.1)],
                      [0.5 * k, 0.38 * k, 0.1 * k], "corps", start=main)                 # doigt fixe
            pin.chain([pt(0.1, -0.7, -0.1), pt(0.0, -1.7, 0.0), pt(0.5, -2.2, 0.0)],
                      [0.42 * k, 0.3 * k, 0.07 * k], "corps", start=main)                 # doigt mobile
            m.spike("second", pt(0.2, -0.6, 0.9), (0, -1, 0.3), 1.4 * k, 0.4 * k)
        m.skin(pin)
    if m.has("mandibules"):
        for s in (-1, 1):
            sk.chain([(s * 0.6, hy - 0.6, z - 0.9), (s * 0.9, hy - 1.8, z - 1.2), (s * 0.4, hy - 2.7, z - 1.7)],
                     [0.42, 0.3, 0.05], "detail", start=head)
    if m.has("antennes"):
        for s in (-1, 1):
            pts = [(s * 0.5, hy + 0.2, z + 0.9), (s * 1.4, hy - 0.9, z + 2.1), (s * 2.6, hy - 1.9, z + 3.1)]
            sk.chain(pts, [0.2, 0.14, 0.07], "sombre", start=head)
            m.ball("detail", Vector(pts[-1]), 0.35, 1)
    m.skin(sk)
    if m.has("tete_longue"):
        m.eyes((0, -6.9, z + 1.5), 0.65, 0.34)
    elif spider:
        m.eyes((0, hy + 0.3, z + 0.7), 0.55, 0.42, True)
        m.eyes((0, hy + 0.5, z + 1.25), 1.15, 0.24, True)
    else:
        for s in (-1, 1):  # yeux sur pédoncules
            m.rod("second", (s * 0.9, hy + 0.5, z + 0.5), (s * 1.15, hy - 0.1, z + 2.0), 0.3, 0.22)
            m.ball("ivoire", (s * 1.15, hy - 0.1, z + 2.2), 0.55, 1)
            m.ball("sombre", (s * 1.15, hy - 0.58, z + 2.2), 0.28, 1)
    if seg:  # plaques dorsales sur chaque segment
        for y, w, h in stations[1:-1]:
            m.cube("second", (0, y, z + 1.2 * h), (1.1, 0.9, 0.3))
    if m.has("epines"):
        for x, y in ((-2.2, -0.6), (2.2, -0.6), (-1.5, 1.4), (1.5, 1.4), (0, 2.6), (-3.2, 0.8), (3.2, 0.8)):
            h = top - 0.25 * abs(x) - (0.2 if y > 2 else 0)
            m.spike("second", (x, y, h - 0.4), (x * 0.3, y * 0.2, 1), 1.9, 0.6)
    if m.has("coquillages"):
        for x, y, r in ((-2.9, 1.3, 0.85), (2.4, 1.9, 0.7), (1.1, -1.6, 0.55), (-1.2, 2.4, 0.5)):
            base = Vector((x, y, top - 0.55 - abs(x) * 0.12))
            m.rod("ivoire", base, base + Vector((x * 0.1, 0, r * 1.2)), r, r * 0.55, 7)
            m.rod("sombre", base + Vector((x * 0.1, 0, r * 1.2)), base + Vector((x * 0.1, 0, r * 1.25)), r * 0.35, sides=7)
    if m.has("mousse"):
        for i, (x, y) in enumerate(((0, 0.5), (-1.8, 1.4), (1.7, -0.6), (0.8, 2.4))):
            h = z + 0.5 + 2.7 * math.sqrt(max(0, 1 - (x / 3.7) ** 2 - ((y - 0.5) / 3.9) ** 2))
            m.ball("second", (x, y, h), (1.25, 1.25, 0.5), 2, 0.2, i)
        m.spike("detail", (0.2, 0.8, z + 3.3), (0.1, 0.2, 1), 1.8, 0.18, 4)
    if m.has("cristaux"):
        m.crystals([((0, 0.6, top - 0.3), (0, 0.1, 1)), ((1.9, 0.9, top - 0.8), (0.5, 0.3, 1)), ((-1.9, 0.2, top - 0.8), (-0.5, 0, 1))], 2.1)
    if m.has("dard"):
        pts = [Vector((0, 2.4, z)), Vector((0, 4.8, z + 0.8)), Vector((0, 5.4, z + 3.4)), Vector((0, 3.6, z + 5.3)), Vector((0, 1.7, z + 5.1))]
        m.limb("corps", pts[:4], [0.95, 0.8, 0.65, 0.5], 7)
        for p, r in zip(pts[1:4], (1.0, 0.85, 0.7)):
            m.ball("second", p, r, 1)
        m.ball("detail", pts[3].lerp(pts[4], 0.5), 0.65, 1)
        m.spike("detail", pts[4], (0, -1, -0.8), 1.5, 0.4)
    if m.has("corne"):
        m.limb("detail", [(0, front + 0.3, z + 0.6), (0, front - 1.6, z + 2.0), (0, front - 1.5, z + 3.9)], [0.7, 0.45, 0.04], 6)
    if m.has("rouages"):
        for cx, cy, cz, r in ((0, 0.9, top + 0.7, 1.7), (2.1, -0.4, top + 0.1, 1.0)):
            n = 6
            for i in range(n):
                a, b = i / n * math.tau, (i + 1) / n * math.tau
                m.rod("second", (cx + math.cos(a) * r, cy, cz + math.sin(a) * r), (cx + math.cos(b) * r, cy, cz + math.sin(b) * r), 0.22, sides=4)
                if i == 0:
                    m.cube("second", (cx + math.cos(a) * r * 1.25, cy, cz + math.sin(a) * r * 1.25), (0.45, 0.4, 0.45), (0, -a, 0))
            for i in range(2):
                a = i / 2 * math.pi
                m.rod("second", (cx - math.cos(a) * r, cy, cz - math.sin(a) * r), (cx + math.cos(a) * r, cy, cz + math.sin(a) * r), 0.14, sides=4)
            m.ball("detail", (cx, cy, cz), 0.4, 1)
    return Vector((0, -0.6, top + (0.25 if not m.boss else 0.1))), 1.9


def volant(m):
    insect = m.has("ailes_insecte")
    bat = m.has("ailes_membrane")
    stilts = m.has("echasses")
    z = 7.0 if stilts else 5.0
    sk = Skeleton(subdiv=1)  # corps, cou, tête, ailes, pattes : une seule surface lisse (organic.py)
    long_neck = stilts or m.has("long_cou_nu")
    hr = 0.95 if long_neck else 1.5
    head = Vector((0, -2.8, z + (3.7 if stilts else 2.7 if long_neck else 1.9)))
    cou = "second" if m.has("long_cou_nu") else "corps"
    if insect:
        # thorax étroit et abdomen segmenté qui s'effile vers l'arrière (libellule)
        thorax = sk.node((0, -0.3, z), (1.1, 1.25), "corps")
        prev = thorax
        for i, (y, r) in enumerate(((1.1, 0.95), (2.5, 0.8), (3.8, 0.62), (4.9, 0.36))):
            prev = sk.node((0, y, z - 0.2 - 0.2 * i), (r, r * 0.9), "second" if i % 2 else "corps", link=prev)
        poitrine = bassin = thorax
        cou_noeud = sk.node((0, -1.5, z + 0.75), (0.5, 0.45), cou, link=thorax)
    else:
        # tronc profilé : queue, croupe, ventre, poitrine, puis cou
        queue = sk.node((0, 4.2, z - 0.8), (0.3, 0.26), "second")
        croupe = sk.node((0, 2.4, z - 0.25), (1.25, 1.2), "corps", link=queue)
        ventre = bassin = sk.node((0, 0.4, z - 0.1), (1.9, 2.1), "corps", link=croupe)
        poitrine = sk.node((0, -1.0, z + 0.25), (1.75, 1.7), "second", link=ventre)
        cou_noeud = poitrine
        if long_neck:
            for p, r in (((0, -1.4, z + 0.9), 0.75), ((0, -3.0, z + 1.7), 0.55), ((0, -2.2, z + 2.8), 0.45)):
                cou_noeud = sk.node(p, r, cou, link=cou_noeud)
        else:
            cou_noeud = sk.node((0, -1.9, z + 1.1), (0.85, 0.8), cou, link=poitrine)
    crane = sk.node(head, (hr, hr * 0.95), cou, link=cou_noeud)
    museau = sk.node(head + Vector((0, -hr * 0.8, -0.3)), (hr * 0.55, hr * 0.42), cou, link=crane)
    if m.has("bec"):
        # bec : base large qui s'effile en pointe
        base = head + Vector((0, -hr * 0.9, -0.25))
        longueur = 3.4 if stilts else 1.7
        sk.chain([base + Vector((0, -longueur * 0.5, -0.25)), base + Vector((0, -longueur, -0.6 if stilts else -0.9))],
                 [0.42, 0.04], "detail", start=museau)
    m.eyes(head + Vector((0, -hr * 0.9, 0.2)), hr * 0.46, hr * 0.3, bat or insect or m.has("cornes"))

    for s in (-1, 1):
        root = Vector((s * 1.4, 0.2, z + 0.8))
        if insect:
            big = m.has("antennes")  # phalène : ailes larges
            for k, (tip, w) in enumerate((((7.0, -0.2, 3.4), 2.6 if big else 1.1), ((6.0, 2.6, 0.2 if big else 1.6), 2.2 if big else 0.9))):
                t = Vector((s * tip[0], tip[1], z + tip[2]))
                up = Vector((0, 0.2, w))
                key = "second" if not big or k == 0 else "corps"
                m.plate(key, [root, root.lerp(t, 0.5) + up, t + up * 0.4, t - up * 0.4, root.lerp(t, 0.55) - up])
                if big:
                    m.ball("detail", root.lerp(t, 0.65) + Vector((0, -0.12, 0)), (0.75, 0.12, 0.75), 1)
        else:
            epaule = sk.node((s * 1.2, -0.3, z + 1.0), 0.65, "corps", link=poitrine)
            if bat:
                # membrane tendue entre les doigts et le flanc ; os du bras et des doigts dans le squelette
                coude, poignet = Vector((s * 4.2, 0.3, z + 3.2)), Vector((s * 8.0, 0.8, z + 2.2))
                doigts = [Vector((s * 6.4, 0.7, z - 0.5)), Vector((s * 4.2, 0.6, z - 0.1)), Vector((s * 2.8, 0.5, z - 1.7))]
                bras = sk.chain([coude, poignet], [0.42, 0.12], "sombre", start=epaule)
                for d in doigts:
                    m.rod("sombre", poignet, d, 0.14, 0.05, 4)
                fan = [root, coude, poignet] + doigts + [Vector((s * 1.2, 0.5, z - 0.8))]
                for i in range(1, len(fan) - 1):
                    m.plate("second", [fan[0], fan[i], fan[i + 1]])
            else:
                # aile d'oiseau : humérus, avant-bras, main ; rémiges et couvertures en plaques qui traînent vers l'arrière
                coude, poignet = Vector((s * 3.9, 0.0, z + 2.5)), Vector((s * 6.8, 0.6, z + 2.0))
                bout = Vector((s * 8.1, 1.3, z + 1.3))
                sk.chain([coude, poignet, bout], [0.5, 0.3, 0.1], "corps", start=epaule)
                for i in range(5):
                    base = poignet.lerp(bout, i / 4)
                    m.plate("second" if i % 2 else "corps", [base + Vector((0, 0, 0.15)), base + Vector((0, 0, -0.15)), base + Vector((s * 0.3, 1.8, -0.5))])
                for i in range(3):
                    base = coude.lerp(poignet, i / 2)
                    m.plate("detail" if m.has("plumes") else "second", [base + Vector((0, 0, 0.18)), base + Vector((0, 0, -0.1)), base + Vector((s * 0.5, 1.4, -0.7))])

    # pattes : cuisse, tibia, tarse (articulées, reliées au bassin) ; serres au bout
    for s in (-1, 1):
        if stilts:
            pts, rad, couleur = [(s * 0.7, 0.2, z - 1.0), (s * 0.9, 1.0, z * 0.45), (s * 0.9, 0.0, 0.3)], [0.42, 0.26, 0.17], "detail"
        else:
            pts, rad = [(s * 0.8, 0.3, z - 0.9), (s * 1.5, 0.2, z - 2.2), (s * 0.85, -0.3, z - 3.4)], [0.45, 0.28, 0.18]
            couleur = "sombre" if insect or bat else "detail"
        sk.chain(pts, rad, couleur, start=bassin)
        pied = Vector(pts[-1])
        if stilts:
            for d in ((s * 0.8, -1.2, 0), (-s * 0.4, -1.3, 0), (0, 0.8, 0)):
                m.spike(couleur, pied, d, 1.2, 0.16, 4)
        else:
            for d in ((s * 0.4, -1, -0.5), (-s * 0.4, -1, -0.5), (0, 0.8, -0.6)):
                m.spike(couleur, pied, d, 0.9, 0.18, 4)
    if not insect:
        # queue : éventail de plumes (5 avec "plumes", sinon 3)
        n = 5 if m.has("plumes") else 3
        base = Vector((0, 3.6, z - 0.6))
        for i in range(n):
            k = i - (n - 1) / 2
            tip = Vector((k * 1.1, 5.0 + abs(k) * 0.3, z - 1.1 - abs(k) * 0.25))
            m.plate("second" if i % 2 else "corps", [base + Vector((-0.35, 0, 0)), base + Vector((0.35, 0, 0)), tip])
    m.skin(sk)
    if m.has("crocs"):
        m.ball("second", head + Vector((0, -hr * 0.85, -0.45)), (0.65, 0.6, 0.5), 1)
        for s in (-1, 1):
            m.spike("ivoire", head + Vector((s * 0.35, -hr * 1.18, -0.65)), (0, -0.1, -1), 0.9, 0.2, 4)
    if m.has("oreilles_pointues", "aigrettes"):
        big = 2.4 if m.has("oreilles_pointues") else 1.7
        for s in (-1, 1):
            a = head + Vector((s * hr * 0.65, 0, hr * 0.6))
            m.plate("corps", [a + Vector((-s * 0.55, 0, 0)), a + Vector((s * big * 0.55, 0.2, big)), a + Vector((s * 0.65, 0, -0.35))])
    if m.has("crete"):
        for i in range(3):
            a = head + Vector((0, 0.1 + i * 0.35, hr * 0.8))
            m.spike("detail", a, (0, 0.5 + i * 0.5, 1 - i * 0.2), 2.0 - i * 0.2, 0.25, 4)
    if m.has("cornes"):
        for s in (-1, 1):
            a = head + Vector((s * hr * 0.5, -0.2, hr * 0.75))
            m.limb("ivoire", [a, a + Vector((s * 1.2, 0, 0.9)), a + Vector((s * 1.1, -0.3, 2.3))], [0.38, 0.28, 0.03], 5)
    if m.has("collerette"):
        for i in range(10):
            a = i / 10 * math.tau
            m.ball("ivoire", (math.cos(a) * 0.85, -1.5 + math.sin(a) * 0.25, z + 1.15 + math.sin(a) * 0.7), 0.6, 1)
    if m.has("antennes"):
        for s in (-1, 1):
            a = head + Vector((s * 0.5, -0.3, 1.0))
            tip = a + Vector((s * 1.6, -0.7, 2.4))
            m.rod("sombre", a, tip, 0.16, 0.1, 4)
            m.ball("detail", tip, 0.4, 1)
    if m.has("dard"):
        m.spike("detail", (0, 5.3, z - 1.4), (0, 1, -0.7), 1.9, 0.4)
    return head + Vector((0, 0, hr * 1.05)), hr * 0.75


def golem(m):
    furry = m.has("fourrure")
    stump = m.has("branches")
    head = Vector((0, -0.6, 7.2 if stump else 12.0))
    sk = Skeleton(subdiv=1 if stump else 2)   # souche : racines nombreuses, subdivision 1 pour le budget
    if stump:
        # souche marcheuse : tronc evase, racines qui s'etalent au sol, bras-branches
        base = sk.node((0, 0, 2.2), (2.7, 2.4), "corps")
        top = sk.chain([(0, 0, 4.6), (0, 0, 7.4)], [2.5, 2.3], "corps", start=base)[-1]
        for k in range(5):
            a = k / 5 * math.tau
            sk.chain([(math.cos(a) * 1.6, math.sin(a) * 1.6, 3.4), (math.cos(a) * 3.8, math.sin(a) * 3.4, 0.2)],
                     [0.7, 0.2], "corps", start=base)
        for s, h in ((-1, 1.0), (1, 0.7), (0.2, 1.3)):
            a = Vector((s * 1.3, 0.3, 7.0))
            b = a + Vector((s * 1.5, 0.2, 2.2 * h))
            tip = b + Vector((s * 1.4, -0.3, 1.2))
            ids = sk.chain([a, b, tip], [0.6, 0.35, 0.12], "corps", start=top)
            sk.node(tip + Vector((0, 0, 0.1)), 0.75, "second", link=ids[-1])
    else:
        # colosse humanoide : bassin, taille, poitrine, cou, cranne, machoire, jambes
        pelvis = sk.node((0, 0, 4.2), (2.0, 1.35), "second")
        waist = sk.node((0, 0, 5.8), (2.6, 1.8), "corps", link=pelvis)
        chest = sk.node((0, -0.1, 7.6), (3.5, 2.3), "corps", link=waist)
        top = sk.node((0, -0.1, 9.0), (3.6, 2.4), "corps", link=chest)
        neck = sk.node((0, -0.3, 9.9), (1.35, 1.25), "corps", link=top)                # cou epais
        neck2 = sk.node((0, -0.4, 10.9), (1.1, 1.0), "corps", link=neck)               # cou long
        skull = sk.node(head, (1.9, 1.75), "corps", link=neck2)
        sk.node(head + Vector((0, -1.1, -1.0)), (1.05, 0.8), "second", link=skull)     # machoire
        sk.node(head + Vector((0, -1.45, 0.6)), (1.25, 0.5), "corps", link=skull)      # arcade
        sk.node(head + Vector((0, 0.9, 0.1)), (1.7, 1.5), "corps", link=skull)         # nuque
        for s in (-1, 1):
            hip = sk.node((s * 1.6, 0, 3.6), 1.45, "second", link=pelvis)
            thigh = sk.node((s * 1.85, 0, 2.3), (1.5, 1.35), "corps", link=hip)
            knee = sk.node((s * 1.9, -0.35, 1.1), (1.15, 1.0), "second", link=thigh)
            shin = sk.node((s * 1.85, 0.05, 0.9), (1.2, 1.05), "corps", link=knee)
            sk.node((s * 1.85, -0.8, 0.5), (1.0, 0.6), "second", link=shin)               # pied
    hands = []
    for s in (-1, 1):
        shoulder = Vector((s * (2.5 if stump else 3.6), 0, 6.4 if stump else 8.4))
        hand = Vector((s * 5.3, -1.4, 3.2))
        elbow = Vector((s * 5.1, -0.4, 5.7))
        sh = sk.node(shoulder, 2.0, "second", link=top)
        el = sk.node(elbow, (1.5, 1.4), "corps", link=sh)
        fa = sk.node((elbow + hand) / 2 + Vector((0.1 * s, 0, 0)), (1.45, 1.35), "corps", link=el)   # avant-bras epais
        wr = sk.node(hand + Vector((0, 0, 0.7)), (1.2, 1.1), "corps", link=fa)                       # poignet
        fist = sk.node(hand, (1.8, 1.65), "second", link=wr)                                          # poing massif
        for k in (-1, 0, 1):
            m.cube("second", hand + Vector((k * 0.62, -1.3, -0.35)), (0.62, 0.6, 0.62))               # doigts en blocs
        hands.append(hand)
    m.skin(sk)
    if not stump:
        for s in (-1, 1):
            m.spike("ivoire", (s * 3.9, 0.1, 9.6), (s * 0.6, 0, 1), 1.1, 0.3, 4)     # pointes d'epaules
            m.cube("second", (s * 3.7, -0.2, 9.2), (2.3, 2.3, 1.3), (0, s * 0.3, 0))  # epaulière de pierre
            m.cube("corps", (s * 2.0, -0.6, 3.9), (1.5, 1.5, 1.4), (0, s * 0.25, 0))  # bloc de hanche
            m.cube("corps", (s * 1.85, -0.2, 2.2), (1.9, 1.7, 1.8))                    # bloc de cuisse
            m.cube("second", (s * 1.9, -1.2, 1.5), (1.4, 0.7, 1.0))                    # genou en pierre
            m.cube("second", (s * 1.85, -0.6, 0.9), (1.6, 1.0, 1.0))                   # bloc de tibia
        m.cube("corps", (0, -2.3, 5.9), (3.0, 0.9, 1.5))                               # bloc du ventre
        m.cube("second", (0, 1.7, 6.9), (3.0, 1.0, 2.6))                               # bloc du dos
    face_y = -2.35 if stump else head.y - 1.6
    if furry:
        m.ball("second", head + Vector((0, -1.2, -0.15)), (1.05, 0.65, 0.95), 1)
        face_y = head.y - 1.9
        m.cube("sombre", (0, face_y - 0.02, head.z - 0.5), (1.1, 0.2, 0.3))
        for s in (-1, 1):
            m.spike("ivoire", (s * 0.4, face_y - 0.1, head.z - 0.4), (0, 0, -1), 0.5, 0.15, 4)
    m.eyes((0, face_y, head.z + 0.2), 0.65, 0.38, True)
    m.weapon(hands[1] + Vector((0.3, -0.8, 0.6)), 1.25)

    if m.has("mousse"):
        for i, c in enumerate(((-2.2, -0.6, 8.0), (1.6, -1.6, 5.2), (2.6, 0.6, 7.2), (-1.0, -2.1, 4.0))):
            m.ball("second", c, (1.1, 0.8, 0.7), 1, 0.2, i)
        m.spike("detail", (-2.2, -1.0, 8.5), (-0.3, -0.3, 1), 1.2, 0.2, 4)
    if m.has("plaques"):
        m.cube("second", (0, -2.55, 7.6), (3.6, 0.55, 2.6), (-0.12, 0, 0))
        m.cube("second", (0, -2.05, 5.0), (2.8, 0.45, 1.0))
        m.ball("detail", (0, -2.92, 7.6), (0.75, 0.3, 0.75), 1)
        for s in (-1, 1):
            m.cube("second", (s * 3.8, 0, 9.6), (2.6, 2.8, 0.6), (0, s * 0.35, 0))
            if m.boss:
                m.cube("or", (s * 3.9, 0, 9.98), (2.2, 2.4, 0.25), (0, s * 0.35, 0))
    if m.has("fissures"):
        for p, ang, length in (((0.9, -2.6, 7.7), 0.7, 2.0), ((-1.1, -2.55, 6.9), -0.5, 1.8), ((0.1, -2.6, 6.4), 0.2, 1.4),
                               ((-0.6, -1.9, 4.8), 0.9, 1.3), ((1.7, -1.2, 3.0), -0.3, 1.5), ((-1.7, -1.2, 2.7), 0.4, 1.3)):
            m.cube("detail", p, (0.32, 0.35, length), (0, ang, 0))
            m.cube("detail", (p[0] + 0.45, p[1], p[2] + 0.3), (0.22, 0.3, length * 0.55), (0, -ang, 0))
    if m.has("runes"):
        for x, h, y in ((0, 5.0, -2.35), (-2.0, 8.2, -2.3), (2.0, 8.2, -2.3), (-1.6, 3.0, -1.2), (1.6, 3.0, -1.2)):
            m.cube("detail", (x, y, h), (0.22, 0.2, 1.0))
            m.cube("detail", (x + 0.25, y, h + 0.25), (0.55, 0.2, 0.2), (0, 0.5, 0))
    if m.has("cristaux"):
        m.crystals([((3.8, 0.2, 9.4), (0.5, 0, 1)), ((-3.8, 0.2, 9.4), (-0.5, 0, 1)), ((0, 2.1, 8.6), (0, 0.8, 1))], 3.0)
    if m.has("cornes_courbes"):
        for s in (-1, 1):
            a = head + Vector((s * 1.2, 0.1, 0.7))
            m.limb("ivoire" if not m.boss else "or", [a, a + Vector((s * 1.8, -0.1, 0.5)), a + Vector((s * 2.2, -0.9, 2.1))], [0.65, 0.45, 0.05], 6)
    if m.has("cheminees"):
        for x, h in ((-2.1, 2.6), (2.1, 3.4), (0.3, 2.0)):
            base = Vector((x, 2.0, 8.4))
            m.rod("second", base, base + Vector((x * 0.1, 0.5, h)), 0.7, 0.55, 8)
            m.rod("detail", base + Vector((x * 0.1, 0.5, h)), base + Vector((x * 0.1, 0.5, h + 0.25)), 0.4, sides=8)
            m.ball("metal", base + Vector((x * 0.2, 1.0, h + 1.4)), 0.7, 1, 0.2)
    if m.has("chapeau"):
        m.rod("second", head + Vector((0, 0, 0.9)), head + Vector((0, 0, 1.25)), 2.7, 2.6, 10)
        m.limb("second", [head + Vector((0, 0, 1.2)), head + Vector((0, 0, 2.8))], [1.5, 0.9], 9)
    if m.has("ailes_moulin"):
        hub = Vector((0, 2.9, 8.6))
        m.rod("second", (0, 1.8, 8.4), hub + Vector((0, 0.5, 0)), 0.75, sides=8)
        for i in range(4):
            a = i * math.pi / 2 + 0.7
            d = Vector((math.cos(a), 0, math.sin(a)))
            n = Vector((-d.z, 0, d.x))
            m.rod("second", hub, hub + d * 8.2, 0.28, 0.2, 5)
            m.plate("corps" if i % 2 else "ivoire", [hub + d * 2.2, hub + d * 7.9, hub + d * 7.9 + n * 2.1, hub + d * 2.2 + n * 1.7])
            for k in (3.6, 5.4, 7.0):
                m.rod("second", hub + d * k, hub + d * k + n * 1.9, 0.12, sides=4)
    if m.has("ailes_pierre"):
        for s in (-1, 1):
            root = Vector((s * 1.8, 2.2, 8.4))
            for i in range(5):
                tip = root + Vector((s * (7.5 - i * 0.9), 0.5, 5.2 - i * 2.0))
                m.plate("corps" if i % 2 else "second", [root + Vector((0, 0, 0.6 - i * 0.5)), tip + Vector((0, 0, 0.7)), tip, root + Vector((0, 0, -0.4 - i * 0.5))])
                m.spike("or", tip + Vector((0, 0, 0.35)), (s, 0, 0.3), 0.9, 0.35, 4)
    if m.has("flammes_dos"):
        m.flames([(-3.6, 0.6, 9.4), (3.6, 0.6, 9.4), (0, 1.8, 9.4), (-1.6, 1.7, 9.2), (1.6, 1.7, 9.2)], 3.0)
    return head + Vector((0, 0.1, 1.3 if not m.has("chapeau") else 2.75)), 1.15


def serpent(m):
    centipede = m.has("pattes")
    # corps : UNE chaîne continue de la queue au cou (courbes en S, rayons qui fondent vers la queue)
    spine = [((1.2, 10.0, 0.22), 0.12), ((0.2, 9.3, 0.38), 0.28), ((-1.6, 8.3, 0.6), 0.46),
             ((-2.6, 7.1, 0.85), 0.62), ((-2.3, 5.7, 1.1), 0.86), ((-0.9, 4.6, 1.4), 1.05),
             ((1.2, 3.8, 1.9), 1.22), ((2.3, 2.6, 2.6), 1.36), ((1.6, 1.2, 3.3), 1.42),
             ((0.3, 0.1, 4.0), 1.38), ((-0.1, -0.7, 4.9), 1.28), ((0.0, -1.4, 5.8), 1.1),
             ((0.0, -1.9, 6.6), 0.92)]
    sk = Skeleton(subdiv=2)
    nodes = []
    for p, r in spine:
        nodes.append(sk.node(p, (r * 1.08, r * 0.9), "corps", link=nodes[-1] if nodes else None))
    neck = nodes[-1]
    # tête de reptile : crâne, museau, arcades, mâchoire supérieure et inférieure (bouche entrouverte)
    skull = sk.node((0.0, -2.45, 7.4), (1.36, 1.2), "corps", link=neck)
    snout = sk.node((0.0, -3.55, 7.2), (1.0, 0.8), "corps", link=skull)
    sk.node((0.0, -4.45, 7.05), (0.56, 0.42), "corps", link=snout)
    for s in (-1, 1):
        sk.node((s * 0.95, -2.85, 8.2), 0.42, "corps", link=skull)     # arcade sourcilière
        sk.node((s * 1.0, -1.6, 6.9), 0.55, "corps", link=neck)         # joue / muscle de mâchoire
    jaw1 = sk.node((0.0, -2.1, 6.5), (0.9, 0.5), "second", link=neck)
    jaw2 = sk.node((0.0, -3.3, 6.0), (0.72, 0.34), "second", link=jaw1)
    sk.node((0.0, -4.25, 6.2), (0.42, 0.2), "second", link=jaw2)
    m.skin(sk)
    # ventre plus clair : bande de peau ventrale collée sous la chaîne (même squelette, moins de sommets)
    belly = Skeleton(subdiv=1)
    prev = None
    for p, r in spine[:-1]:
        prev = belly.node((p[0], p[1], p[2] - r * 0.5), (r * 0.8, r * 0.3), "second", link=prev)
    m.skin(belly)
    head = Vector((0.0, -2.45, 7.4))
    mouth = Vector((0.0, -3.6, 6.6))
    if m.has("gueule"):
        m.ball("sombre", mouth, (0.62, 0.7, 0.3), 1)
        for k in range(5):                                       # crocs du haut et du bas
            y = -3.1 - k * 0.3
            for s in (-1, 1):
                m.spike("ivoire", (s * 0.28, y, 7.0), (s * 0.15, 0, -1), 0.5, 0.1, 4)
                m.spike("ivoire", (s * 0.22, y - 0.05, 6.2), (s * 0.1, 0, 1), 0.36, 0.08, 4)
        for s in (-1, 1):
            m.spike("ivoire", (s * 0.38, -4.1, 6.95), (s * 0.2, 0, -1), 0.95, 0.13, 4)   # grands crocs
    for s in (-1, 1):
        m.ball("sombre", (s * 0.36, -4.3, 7.3), 0.11, 1)             # narines
    if m.has("gueule"):
        m.eyes((0.0, -2.95, 7.8), 0.95, 0.36, True)
    else:
        m.eyes((0.0, -2.95, 7.8), 0.92, 0.42, False)
    if m.has("mandibules"):
        for s in (-1, 1):
            a = head + Vector((s * 1.2, -1.5, -0.6))
            m.limb("detail", [a, a + Vector((s * 1.1, -1.3, -0.2)), a + Vector((-s * 0.4, -2.2, -0.5))], [0.45, 0.32, 0.03], 5)
            b = head + Vector((s * 0.7, -0.8, 1.2))
            m.limb("sombre", [b, b + Vector((s * 1.4, -0.9, 1.7)), b + Vector((s * 2.6, -0.5, 1.9))], [0.18, 0.13, 0.04], 4)
    if centipede:
        # pattes segmentées : une paire par anneau, en arc sous le corps
        for i in range(2, 10):
            p, r = Vector(spine[i][0]), spine[i][1]
            for s in (-1, 1):
                root = p + Vector((s * r * 0.7, 0, -r * 0.2))
                knee = p + Vector((s * (r + 1.1), -0.2, 0.2))
                m.limb("sombre", [root, knee, knee + Vector((s * 0.6, -0.4, -1.5))], [0.26, 0.18, 0.03], 4)
    if m.has("nageoires"):
        for s in (-1, 1):
            a = head + Vector((s * 1.3, 0.4, 0.0))
            m.plate("second", [a + Vector((0, -0.4, 0.9)), a + Vector((s * 2.8, 1.0, 1.7)), a + Vector((s * 2.0, 1.2, 0.2)),
                               a + Vector((s * 2.4, 1.3, -1.1)), a + Vector((0, 0.2, -0.7))])
        for i in range(3, 10):
            p, r = Vector(spine[i][0]), spine[i][1]
            q = Vector(spine[i + 1][0])
            m.plate("second", [p + Vector((0, 0.2, r * 0.8)), q + Vector((0, 0.2, spine[i + 1][1] * 0.8)),
                               p + Vector((0, 1.2, r + 1.4))])
    if m.has("epines"):
        for i in range(2, 11):
            p, r = Vector(spine[i][0]), spine[i][1]
            up = Vector((0, 0.5 if i > 5 else 0.1, 1)).normalized()
            m.spike("second" if not m.boss else "detail", p + up * r * 0.8, up, 0.5 + r * 0.6, 0.16 + r * 0.14, 4)
    if m.has("verrues"):
        for i in range(2, 10):
            p, r = Vector(spine[i][0]), spine[i][1]
            for s in (-1, 1):
                m.ball("second", p + Vector((s * r * 0.85, 0, r * 0.5)), 0.3 + r * 0.16, 1)
    if m.has("cornes"):
        for s in (-1, 1):
            a = head + Vector((s * 0.9, 0.1, 1.0))
            m.limb("ivoire", [a, a + Vector((s * 1.2, 0.8, 1.2)), a + Vector((s * 1.3, 2.2, 1.9))], [0.5, 0.34, 0.04], 6)
    return head + Vector((0, 0, 1.35)), 1.1


def spectre(m):
    wisp = m.has("flammes")
    mush = m.has("chapeau_champignon")
    z = 6.0                                   # hanche : centre du corps, les accessoires s'y accrochent
    hr = 1.42
    head = Vector((0, -0.1, z + 5.1))
    sk = Skeleton(subdiv=2)                   # tronc et tête, surface très lisse
    lb = Skeleton(subdiv=1)                   # bras, doigts et traînes : résolution plus faible (budget)
    # torse : bassin, côtes creuses, poitrine large, cou, crâne et mâchoire
    pelvis = sk.node((0, 0.2, z), (1.9, 1.2), "corps")
    waist = sk.node((0, 0.1, z + 1.3), (1.25, 0.8), "corps", link=pelvis)
    ribs = sk.node((0, 0, z + 2.7), (1.6, 0.95), "corps", link=waist)
    chest = sk.node((0, -0.1, z + 3.8), (1.7, 0.9), "corps", link=ribs)
    neck = sk.node((0, -0.2, z + 4.8), 0.45, "corps", link=chest)
    skull = sk.node(head + Vector((0, 0.1, 0.05)), (hr * 0.92, hr * 1.02), "corps", link=neck)
    sk.node(head + Vector((0, -hr * 0.5, -hr * 0.75)), (hr * 0.42, hr * 0.26), "sombre", link=skull)   # bouche
    # bras osseux : épaule, coude, poignet, paume, trois longs doigts crochus et un pouce
    for s in (-1, 1):
        shoulder_p = Vector((s * 1.75, 0, z + 4.3))
        elbow = Vector((s * 2.7, -0.45, z + 2.0))
        wrist = Vector((s * 3.2, -0.95, z + 0.5))
        palm_c = Vector((s * 3.4, -1.35, z + 0.05))
        shoulder = lb.node(shoulder_p, 0.65, "corps")
        el = lb.node(elbow, 0.36, "corps", link=shoulder)
        wr = lb.node(wrist, 0.2, "second", link=el)
        palm = lb.node(palm_c, (0.36, 0.22), "second", link=wr)
        for k in (-1, 0, 1):                  # doigts longs, reliés à la paume
            base = palm_c + Vector((k * 0.2, -0.1, -0.1))
            mid = base + Vector((k * 0.35, -0.45, -0.9))
            tip = mid + Vector((k * 0.3, -0.35, -0.85))
            lb.chain([base, mid, tip], [0.14, 0.09, 0.03], "second", start=palm)
        pouce = palm_c + Vector((s * 0.2, -0.2, 0.05))
        lb.chain([pouce, pouce + Vector((s * 0.35, -0.5, -0.4)), pouce + Vector((s * 0.5, -0.8, -0.8))],
                 [0.13, 0.08, 0.03], "second", start=palm)
    # bas du corps : volutes continues qui s'effilent et se courbent
    tp = lb.node((0, 0.2, z), (1.9, 1.2), "corps")
    if wisp:
        # flamme : deux spirales entrelacées qui se resserrent vers le sol
        for phase in (0.0, math.pi):
            pts, rad = [], []
            n = 5
            for i in range(1, n + 1):
                t = i / n
                a = phase + t * math.tau * 1.1
                r = 1.5 * (1 - t) + 0.3
                pts.append(Vector((math.cos(a) * r, 0.1 + math.sin(a) * r * 0.6, z - 0.4 - t * (z + 0.3))))
                rad.append(1.0 * (1 - t) + 0.06)
            lb.chain(pts, rad, "second", start=tp)
    else:
        # robe effilochée : une traîne centrale et deux lambeaux qui s'ouvrent puis se referment
        lb.chain([(0, 0.2, z - 2.2), (-0.2, 0.2, z - 4.6), (0.2, 0.45, z - 5.8), (0, 0.5, z - 6.5)],
                 [1.2, 0.6, 0.25, 0.05], "second", start=tp)
        for s in (-1, 1):
            lb.chain([(s * 1.4, 0.1, z - 1.2), (s * 2.6, 0, z - 3.2), (s * 2.0, 0.5, z - 5.7), (s * 1.0, 0.6, z - 6.9)],
                     [0.95, 0.6, 0.25, 0.05], "second", start=tp)
    m.skin(sk)
    m.skin(lb)
    if wisp:
        m.flames([(0, 0.2, head.z + 1.0), (1.2, 0.3, head.z + 0.3), (-1.2, 0.3, head.z + 0.3)], 3.2)
        m.eyes(head + Vector((0, -hr * 0.95, 0.1)), 0.5, 0.3, True)
    elif not m.has("capuche"):
        m.eyes(head + Vector((0, -hr * 0.9, 0.1)), 0.46, 0.3, True)
    if m.has("marteau"):
        m.weapon(Vector((4.1, -1.9, z - 0.2)), 1.1)
    if m.has("capuche") and not wisp:
        m.ball("corps", head + Vector((0, 0.45, 0.25)), (hr * 1.32, hr * 1.15, hr * 1.3))
        m.eyes(head + Vector((0, -hr * 1.12, -0.05)), 0.55, 0.34, True)
        m.spike("corps", head + Vector((0, 1.0, 1.2)), (0, 1, 0.5), 2.2, 0.9)
    if mush:
        top = head + Vector((0, 0.2, 1.4))
        m.ball("corps", top, (4.2, 4.2, 1.7))
        m.ball("second", top + Vector((0, 0, -0.75)), (3.4, 3.4, 0.7))
        for i in range(7):
            a = i * 0.9
            r = 2.5 if i else 0
            m.ball("ivoire", top + Vector((math.cos(a) * r, math.sin(a) * r, 1.35 - r * 0.2)), (0.62, 0.62, 0.35), 1)
        head = top + Vector((0, 0, 0.3))
    if m.has("spores"):
        for x, y, h in ((-4.6, -1, 7.5), (4.9, 0, 5.2), (-3.8, 0.5, 3.4), (3.4, -1.5, 9.8), (-2.6, 1, 11.6), (4.2, 1, 2.2)):
            m.ball("detail", (x, y, h), 0.42, 1)
    if m.has("tentacules"):
        for i in range(7):
            a = i / 7 * math.tau + 0.2
            d = Vector((math.cos(a), math.sin(a), 0))
            side = Vector((-d.y, d.x, 0))
            m.limb("second", [d * 1.8 + Vector((0, 0.3, 2.8)), d * 4.2 + side + Vector((0, 0, 0.8)), d * 5.8 - side * 0.5 + Vector((0, 0, 1.8))], [0.75, 0.45, 0.05], 6)
    if m.has("chaines"):
        for s in (-1, 1):
            m.chains((s * 3.9, -1.7, z - 0.7), (s * 1.0, -2.0, 3.6), 7)
            m.ball("metal", (s * 3.9, -1.7, z - 0.4), (0.85, 0.85, 0.45), 1)
    if m.has("anneaux"):
        for center, radius, tilt in (((0, 0, z + 0.3), 4.7, 0.28), ((0, 0.6, z + 2.6), 3.6, -0.4)):
            n = 20
            ring = []
            for i in range(n):
                a = i / n * math.tau
                ring.append(Vector(center) + Vector((math.cos(a) * radius, math.sin(a) * radius, math.cos(a) * radius * tilt)))
            for i in range(n):
                if i % 5 != 4:
                    m.rod("or" if m.boss else "second", ring[i], ring[(i + 1) % n], 0.2, sides=4)
    if m.has("orbes"):
        m.orbs((0, 0, z + 0.8), 5.6, 5, 0.6)
    if m.has("livres"):
        m.books((0, 0, z - 1.0), 4.8)
    return head + Vector((0, 0.15, hr * 1.35)), 1.1


SILHOUETTES = {f.__name__: f for f in (slime, bete, humanoide, carapace, volant, golem, serpent, spectre)}


def ornaments(m, top, radius):
    """Attributs de boss : couronne dorée et éclats dressés autour de lui."""
    m.art = "Tete"
    m.crown(top, radius)
    m.art = "Racine"  # éclats plantés au sol : ils suivent le monstre, jamais sa pose
    for i in range(6):
        a = math.pi * (0.12 + i / 5 * 0.76)  # demi-cercle arrière
        p = Vector((math.cos(a) * 7.6, math.sin(a) * 6.0 + 1.0, 0))
        h = 2.6 + (i % 2) * 1.4
        m.spike("sombre", p, (math.cos(a) * 0.25, 0.1, 1), h, 0.75, 5)
        m.rod("or", p + Vector((0, 0, 0.05)), p + Vector((0, 0, 0.45)), 0.95, 0.85, 6)
        m.ball("detail", p + Vector((math.cos(a) * 0.25 * h, 0.1 * h, h + 0.55)), 0.35, 1)


def modeler(spec, boss, rig=False):
    random.seed(zlib.crc32(spec["id"].encode()))
    m = Monster(spec, boss, rig)
    top, radius = SILHOUETTES[spec["silhouette"]](m)
    # Un boss n'a plus d'ornements : c'est une variante agrandie d'une espèce normale (voir Bestiary.variantOf).
    return m


def surface(mesh):
    """Surface d'un maillage triangulé, en studs²."""
    return sum(area_tri(*(mesh.vertices[i].co for i in p.vertices)) for p in mesh.polygons)


def build(spec, boss):
    root, report = modeler(spec, boss).finish()
    # mise à l'échelle : hauteur = size studs (les décors de boss ne changent pas ce repère), base à Z = 0
    pts = [v.co for child in root.children for v in child.data.vertices]
    low = min(p.z for p in pts)
    k = spec["size"] / (max(p.z for p in pts) - low)
    transform = Matrix.Scale(k, 4) @ Matrix.Translation((0, 0, -low))
    for child in root.children:
        child.data.transform(transform)
    pts = [v.co.copy() for child in root.children for v in child.data.vertices]
    dims = [max(p[i] for p in pts) - min(p[i] for p in pts) for i in range(3)]
    tris = sum(v["tris"] for v in report.values())
    assert tris < MAX_TRIS, f"{spec['id']}: {tris} triangles"
    for child in root.children:
        report[child.name[len(spec["model"]) + 1:]]["area"] = round(surface(child.data), 2)
    # passage du repère de construction à celui du rig (origine au sol, au centre du monstre)
    centre_y = (max(p.y for p in pts) + min(p.y for p in pts)) / 2
    return root, report, dims, tris, Matrix.Translation((0, -centre_y, 0)) @ transform


# ---------------------------------------------------------------- export et planche

def export_zone(roots, path):
    bpy.ops.object.select_all(action="DESELECT")
    for root in roots:
        root.select_set(True)
        for child in root.children:
            child.select_set(True)
    bpy.context.view_layer.update()
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True)


def label(text, location, size, tilt):
    curve = bpy.data.curves.new(text, "FONT")
    curve.body = text
    curve.size = size
    curve.align_x = "CENTER"
    mat = material("texte", (20, 20, 20))
    curve.materials.append(mat)
    obj = bpy.data.objects.new(text, curve)
    obj.location = location
    obj.rotation_euler = (tilt, 0, 0)
    obj.visible_shadow = False
    bpy.context.scene.collection.objects.link(obj)


def render_board(rows, path, pages=5, columns=10):
    """Planches de preview : tous les monstres répartis sur `pages` images (monstres_1.png...), en grille.
    Chaque case porte le nom du monstre et sa zone ; caméra orthographique, monstre ajusté à sa case."""
    cell_x, cell_y, elevation = 13.0, 17.0, math.radians(24)
    tilt = math.radians(90) - elevation
    items = []
    for zone, creatures in rows:
        for spec, root, dims, boss in creatures:
            items.append((zone, spec, root, dims, boss))
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 24
    scene.view_settings.view_transform = "Standard"
    world = bpy.data.worlds.new("ciel")
    world.use_nodes = True
    bg = world.node_tree.nodes["Background"]
    bg.inputs["Color"].default_value = (0.55, 0.65, 0.8, 1)
    bg.inputs["Strength"].default_value = 0.65
    scene.world = world
    sun = bpy.data.objects.new("soleil", bpy.data.lights.new("soleil", "SUN"))
    sun.data.energy = 2.6
    sun.rotation_euler = (math.radians(45), 0, math.radians(30))
    scene.collection.objects.link(sun)
    ground = bpy.data.meshes.new("sol")
    big = 4000
    ground.from_pydata([(-big, -big, -0.05), (big, -big, -0.05), (big, big, -0.05), (-big, big, -0.05)], [], [(0, 1, 2, 3)])
    ground.materials.append(material("sol", (128, 134, 112)))
    scene.collection.objects.link(bpy.data.objects.new("sol", ground))
    cam = bpy.data.objects.new("camera", bpy.data.cameras.new("camera"))
    cam.data.type = "ORTHO"
    cam.data.clip_end = 9000
    cam.rotation_euler = (tilt, 0, 0)
    scene.collection.objects.link(cam)
    scene.camera = cam
    forward = Vector((0, math.cos(elevation), -math.sin(elevation)))
    up = Vector((0, math.sin(elevation), math.cos(elevation)))

    per_page = -(-len(items) // pages)
    base, ext = os.path.splitext(path)
    for page in range(pages):
        chunk = items[page * per_page:(page + 1) * per_page]
        if not chunk:
            break
        rows_n = -(-len(chunk) // columns)
        for root_item in items:
            root_item[2].hide_render = True
            for child in root_item[2].children_recursive:
                child.hide_render = True
        labels_before = set(bpy.data.objects)
        for k, (zone, spec, root, dims, boss) in enumerate(chunk):
            col, row = k % columns, k // columns
            x, y = col * cell_x + (2.0 if boss else 0), (rows_n - 1 - row) * cell_y
            fit = (10.5 if boss else 8.0) / max(dims[2], dims[0] * 0.8, dims[1] * 0.75)
            root.hide_render = False
            for child in root.children_recursive:
                child.hide_render = False
            root.location = (x, y, 0)
            root.scale = (fit, fit, fit)
            root.rotation_euler = (0, 0, math.radians(62 if spec["silhouette"] == "serpent" else 28))
            kind = "BOSS " if boss else ""
            label(kind + spec["name"], (x, y - 5.0, 0.4), 0.8 if len(spec["name"]) < 22 else 0.62, tilt)
            label(zone["name"], (x, y - 6.6, 0.4), 0.5, tilt)
        left, right = -8.0, (columns - 1) * cell_x + 9.0
        width = right - left
        top = (rows_n - 1) * cell_y * math.sin(elevation) + 11.0
        bottom = -8.0
        height = top - bottom
        res_x = 2200
        scene.render.resolution_x = res_x
        scene.render.resolution_y = int(res_x * height / width)
        cam.data.ortho_scale = max(width, height)
        center = Vector(((left + right) / 2, 0, 0)) + up * ((top + bottom) / 2)
        cam.location = center - forward * 600
        scene.render.filepath = "%s_%d%s" % (base, page + 1, ext)
        bpy.ops.render.render(write_still=True)
        for obj in set(bpy.data.objects) - labels_before:
            bpy.data.objects.remove(obj, do_unlink=True)


# ---------------------------------------------------------------- rigs par articulation

def build_rig(spec, boss, transform):
    """Un mesh par (articulation, couleur). Renvoie (racine, pivots, parties)."""
    m = modeler(spec, boss, rig=True)
    order = ["Racine"] + QUADRUPEDE
    assert set(m.pivots) == set(QUADRUPEDE), f"{spec['id']}: pivots {set(QUADRUPEDE) ^ set(m.pivots)}"
    root = bpy.data.objects.new(spec["model"], None)
    bpy.context.scene.collection.objects.link(root)
    parts = {}
    for (art, role), (bm, rgb) in sorted(m.groups.items(), key=lambda g: (order.index(g[0][0]), g[0][1])):
        bmesh.ops.triangulate(bm, faces=bm.faces)
        tris = len(bm.faces)
        name = "%s__%s__%s" % (spec["model"], art, role)
        mesh = bpy.data.meshes.new(name)
        bm.to_mesh(mesh)
        bm.free()
        mesh.transform(transform)
        mesh.materials.append(material("%s_%s" % (spec["model"], role), rgb))
        obj = bpy.data.objects.new(name, mesh)
        bpy.context.scene.collection.objects.link(obj)
        obj.parent = root
        axes = list(zip(*(v.co for v in mesh.vertices)))
        parts[name] = {"art": art, "role": role, "center": [round((max(a) + min(a)) / 2, 3) for a in axes],
                       "tris": tris, "rgb": list(rgb)}
    pivots = {"Racine": [0, 0, 0]}
    for art in QUADRUPEDE:
        pivots[art] = [round(v, 3) for v in transform @ Vector(m.pivots[art])]
    return root, pivots, parts


def lua_number(v):
    v = round(v, 3)
    return "0" if v == 0 else str(int(v)) if v == int(v) else repr(v)


def lua_point(p):
    return "{ %s }" % ", ".join(lua_number(v) for v in p)


def by_joint(rig):
    """articulation -> couleur -> centre."""
    grouped = {}
    for part in rig["parts"].values():
        grouped.setdefault(part["art"], {})[part["role"]] = part["center"]
    return grouped


def write_rigs_lua(rigs):
    out = [
        "--!strict",
        "-- Généré par art/blender/monsters.py : ne pas modifier à la main.",
        "-- Quadrupèdes : pivots des articulations (squelettes.lua) et centres des maillages",
        "-- « Monstre_<id>__<Articulation>__<rôle> ».",
        "--",
        "-- Repère de Blender, propre à chaque modèle : 1 unité = 1 stud, Z vers le haut, le monstre",
        "-- regarde vers -Y, sa gauche est +X, origine = Racine (au sol, au centre du monstre).",
        "-- Vers le repère du jeu (types.lua : avant -Z, haut +Y, gauche -X) : Vector3.new(-x, z, y).",
        "",
        "export type Point = { number } -- { x, y, z }",
        "export type Rig = {",
        "\thauteur: number,",
        "\tpivots: { [string]: Point },",
        "\tparties: { [string]: { [string]: Point } }, -- articulation -> rôle -> centre",
        "}",
        "",
        "local Rigs: { [string]: Rig } = {",
    ]
    for rig in rigs.values():
        out += ["\t%s = {" % rig["id"], "\t\thauteur = %s," % lua_number(rig["height"]), "\t\tpivots = {"]
        out += ["\t\t\t%s = %s," % (art, lua_point(p)) for art, p in rig["pivots"].items()]
        out += ["\t\t},", "\t\tparties = {"]
        for art, roles in by_joint(rig).items():
            out.append("\t\t\t%s = {" % art)
            out += ['\t\t\t\t%s = %s,' % ('["%s"]' % r if r == "or" else r, lua_point(p)) for r, p in roles.items()]
            out.append("\t\t\t},")
        out += ["\t\t},", "\t},"]
    out += ["}", "", "return Rigs", ""]
    with open(RIGS_LUA, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(out))


def write_installer_data(rigs):
    """Remplace le bloc de données de l'installeur Studio, qui reste ainsi autonome."""
    debut, fin = "-- >>> données générées par art/blender/monsters.py\n", "-- <<< fin des données générées\n"
    with open(INSTALLEUR, encoding="utf-8") as f:
        text = f.read()
    lines = ["local RIGS = {"]
    for rig in rigs.values():
        pivots = ", ".join("%s = %s" % (a, lua_point(p)) for a, p in rig["pivots"].items())
        parts = ", ".join(
            "%s = { %s }" % (art, ", ".join('%s = %s' % ('["or"]' if r == "or" else r, lua_point(p)) for r, p in roles.items()))
            for art, roles in by_joint(rig).items())
        lines += ["\t%s = {" % rig["id"], "\t\th = %s," % lua_number(rig["height"]),
                  "\t\tp = { %s }," % pivots, "\t\tm = { %s }," % parts, "\t},"]
    lines += ["}", ""]
    head, rest = text.split(debut)
    with open(INSTALLEUR, "w", encoding="utf-8", newline="\n") as f:
        f.write(head + debut + "\n".join(lines) + fin + rest.split(fin)[1])


def export_rigs(entries):
    reset()
    out = os.path.join(EXPORT, "rigs")
    os.makedirs(out, exist_ok=True)
    rigs, roots, x = {}, [], 0.0
    for region, spec, boss, dims, transform in entries:
        root, pivots, parts = build_rig(spec, boss, transform)
        root.location = (x + dims[0] / 2, 0, 0)
        x += dims[0] + 4
        roots.append(root)
        rigs[spec["model"]] = {
            "id": spec["id"], "region": region, "boss": boss, "file": "rigs/quadrupedes.glb",
            "height": spec["size"], "pivots": pivots, "parts": parts,
        }
        print("rig", spec["id"], len(parts), "maillages")
    export_zone(roots, os.path.join(out, "quadrupedes.glb"))
    with open(os.path.join(EXPORT, "rigs.json"), "w", encoding="utf-8") as f:
        json.dump(rigs, f, indent=1)
    write_rigs_lua(rigs)
    write_installer_data(rigs)
    print("RIGS", len(rigs), "quadrupedes,", sum(len(r["parts"]) for r in rigs.values()), "maillages")


# ---------------------------------------------------------------- découpe par membre (--decoupe)

DECOUPE = os.path.join(EXPORT, "monstres_quadrupedes")
OBLIGATOIRES = ["Tete", "PatteAvG", "PatteAvD", "PatteArG", "PatteArD"]  # sans elles : échec
TOLERANCE_CONTACT = 0.3  # studs : écart max entre la boîte d'une pièce et celle de sa plus proche voisine


def bbox_monde(objs):
    pts = [o.matrix_world @ v.co for o in objs for v in o.data.vertices]
    return [round(min(p[i] for p in pts), 3) for i in range(3)], [round(max(p[i] for p in pts), 3) for i in range(3)]


def ecart_boites(a, b):
    """Distance entre deux boîtes alignées (0 si elles se touchent ou se recouvrent)."""
    return math.sqrt(sum(max(0.0, a[0][i] - b[1][i], b[0][i] - a[1][i]) ** 2 for i in range(3)))


def decouper_espece(region, spec, boss, transform):
    """Construit, découpe, valide et exporte un quadrupède. Renvoie le manifeste (avec ses avertissements)."""
    reset()
    root, pivots, parts = build_rig(spec, boss, transform)
    bpy.context.view_layer.update()
    par_art = {}
    for obj in list(root.children):
        info = parts[obj.name]
        par_art.setdefault(info["art"], []).append((obj, info))
    noeuds, pieces, avertissements = {}, {}, []
    for art, groupe in par_art.items():
        pivot = Vector(pivots[art])
        noeud = bpy.data.objects.new(art, None)  # nom exact de l'articulation (squelettes.lua)
        bpy.context.scene.collection.objects.link(noeud)
        noeud.parent = root
        noeud.location = pivot
        noeuds[art] = noeud
        for obj, info in groupe:
            obj.data.transform(Matrix.Translation(-pivot))  # sommets relatifs au pivot
            obj.parent = noeud
            obj.location = (0, 0, 0)
            obj.name = "%s__%s" % (art, info["role"])
            obj.data.name = obj.name
    bpy.context.view_layer.update()
    for art, groupe in par_art.items():
        objs = [o for o, _ in groupe]
        lo, hi = bbox_monde(objs)
        tris = sum(info["tris"] for _, info in groupe)
        pieces[art] = {
            "origine": pivots[art],
            "origine_roblox": [-pivots[art][0], pivots[art][2], pivots[art][1]],
            "bbox_min": lo, "bbox_max": hi,
            "taille": [round(hi[i] - lo[i], 3) for i in range(3)],
            "tris": tris,
            "maillages": {o.name: {"role": info["role"], "tris": info["tris"], "rgb": info["rgb"]} for o, info in groupe},
        }
    # validation
    echecs = []
    for art in OBLIGATOIRES:
        if art not in pieces:
            echecs.append("pièce obligatoire absente : " + art)
    for art, piece in pieces.items():
        if piece["tris"] <= 0:
            echecs.append("pièce vide : " + art)
        if art == "Racine":
            continue  # décor de boss planté au sol : volontairement détaché du corps
        autres = [(p["bbox_min"], p["bbox_max"]) for a, p in pieces.items() if a not in (art, "Racine")]
        mine = (piece["bbox_min"], piece["bbox_max"])
        if autres and min(ecart_boites(mine, o) for o in autres) > TOLERANCE_CONTACT:
            echecs.append("pièce flottante : " + art)
    for art in QUADRUPEDE:
        if art not in pieces:
            avertissements.append("articulation sans maillage : " + art)
    tris = sum(p["tris"] for p in pieces.values())
    if tris >= MAX_TRIS:
        echecs.append("%d triangles (budget %d)" % (tris, MAX_TRIS))
    manifeste = {
        "id": spec["id"], "model": spec["model"], "region": region, "boss": boss, "morphotype": "Quadrupede",
        "fichier": spec["id"] + ".glb", "hauteur": spec["size"], "tris": tris, "budget_tris": MAX_TRIS,
        "repere": "Blender : Z haut, avant -Y, gauche +X, origine Racine (sol, centre). "
                  "origine_roblox = (-x, z, y) : avant -Z, haut +Y, gauche -X. GLB : Y haut (export glTF standard).",
        "ordre_squelette": ["Racine"] + QUADRUPEDE,
        "pivots": pivots, "pieces": pieces, "sans_maillage": [a for a in QUADRUPEDE if a not in pieces],
        "avertissements": avertissements, "echecs": echecs,
    }
    if not echecs:
        bpy.ops.object.select_all(action="DESELECT")
        for o in bpy.context.scene.objects:
            o.select_set(True)
        bpy.ops.export_scene.gltf(filepath=os.path.join(DECOUPE, spec["id"] + ".glb"), export_format="GLB", use_selection=True)
    with open(os.path.join(DECOUPE, spec["id"] + ".json"), "w", encoding="utf-8") as f:
        json.dump(manifeste, f, indent=1, ensure_ascii=False)
    return manifeste


def decouper_quadrupedes(entries):
    os.makedirs(DECOUPE, exist_ok=True)
    ok, ko = [], {}
    for region, spec, boss, dims, transform in entries:
        try:
            m = decouper_espece(region, spec, boss, transform)
            if m["echecs"]:
                ko[spec["id"]] = m["echecs"]
            else:
                ok.append(spec["id"])
                print("decoupe", spec["id"], len(m["pieces"]), "pieces", m["tris"], "tris")
        except Exception as e:  # une espèce en échec ne bloque pas les autres
            ko[spec["id"]] = ["%s: %s" % (type(e).__name__, e)]
    for esp, causes in ko.items():
        print("ECHEC", esp, causes)
    with open(os.path.join(DECOUPE, "index.json"), "w", encoding="utf-8") as f:
        json.dump({"traitees": ok, "en_echec": ko}, f, indent=1, ensure_ascii=False)
    print("DECOUPE", len(ok), "especes traitees,", len(ko), "en echec")


def main():
    options = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    unknown = set(options) - {"--sans-planche", "--rigs-seulement", "--decoupe"}
    assert not unknown, f"options inconnues : {unknown}"
    rigs_only = "--rigs-seulement" in options
    reset()
    if "--decoupe" in options:
        entries = []
        for zone in read_zones():
            for spec, boss in [(s, False) for s in zone["species"]] + [(s, True) for s in zone["bosses"]]:
                if spec["silhouette"] != "bete":
                    continue
                try:
                    _, _, dims, _, transform = build(spec, boss)
                    entries.append((zone["region"], spec, boss, dims, transform))
                except Exception as e:
                    print("ECHEC", spec["id"], "build :", e)
        decouper_quadrupedes(entries)
        return
    only = os.environ.get("MONSTRES_FILTRE")
    out = os.path.join(EXPORT, "monstres")
    os.makedirs(out, exist_ok=True)
    os.makedirs(PREVIEW, exist_ok=True)
    manifest, rows, quadrupeds = {}, [], []
    for zone in read_zones():
        creatures, x = [], 0.0
        for spec, boss in [(s, False) for s in zone["species"]] + [(s, True) for s in zone["bosses"]]:
            if only and spec["id"] not in only.split(","):
                continue
            root, report, dims, tris, rig_transform = build(spec, boss)
            if spec["silhouette"] == "bete":
                quadrupeds.append((zone["region"], spec, boss, dims, rig_transform))
            # côte à côte dans le GLB, sans chevauchement
            root.location = (x + dims[0] / 2, 0, 0)
            x += dims[0] + 4
            creatures.append((spec, root, dims, boss))
            manifest[spec["model"]] = {
                "id": spec["id"], "region": zone["region"], "boss": boss,
                "silhouette": spec["silhouette"], "file": "monstres/%s.glb" % zone["region"],
                "tris": tris,
                "size_studs": {"width": round(dims[0], 2), "depth": round(dims[1], 2), "height": round(dims[2], 2)},
                "parts": report,
            }
            print(spec["id"], tris)
        if not rigs_only and not only:
            export_zone([c[1] for c in creatures], os.path.join(out, zone["region"] + ".glb"))
        rows.append((zone, creatures))
    if only:   # essai : rien n'est écrit sauf la planche demandée
        render_board(rows, os.environ["MONSTRES_SORTIE"], pages=1, columns=5)
        return
    if not rigs_only:
        with open(os.path.join(EXPORT, "monstres.json"), "w", encoding="utf-8") as f:
            json.dump(manifest, f, indent=1)
        print("TOTAL", len(manifest), "modeles, max", max(v["tris"] for v in manifest.values()), "triangles")
        if "--sans-planche" not in options:
            render_board(rows, os.path.join(PREVIEW, "monstres.png"))
    export_rigs(quadrupeds)


main()
