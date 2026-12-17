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
MAX_TRIS = 9000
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
    m.ball("corps", (0, 0, 3.4), (4.6, 4.4, 3.6) if not frog else (4.8, 4.2, 3.2), 3, 0.05)
    m.ball("corps", (0, 0, 1.0), (5.2, 5.0, 1.1), 2, 0.12, 4)
    m.ball("second", (-1.8, -2.7, 5.3), (0.9, 0.7, 0.75), 2)
    m.ball("second", (-0.5, -3.3, 5.9), 0.35, 1)
    eye_z = 6.2 if frog else 4.2
    if frog:
        for s in (-1, 1):
            m.ball("corps", (s * 1.9, -2.0, 6.0), 1.4)
            m.limb("corps", [(s * 3.4, 1.0, 2.6), (s * 6.0, 0.2, 2.8), (s * 5.4, -2.2, 0.4)], [1.4, 0.9, 0.45])
            m.limb("corps", [(s * 2.2, -2.8, 2.0), (s * 3.4, -4.6, 0.4)], [0.9, 0.45])
            for k in (-1, 0, 1):
                m.ball("second", (s * 3.4 + k * 0.7, -5.1, 0.35), 0.4, 1)
        m.eyes((0, -3.15, 6.4), 1.9, 0.85)
        m.cube("sombre", (0, -4.15, 3.5), (3.6, 0.3, 0.28))
        m.ball("second", (0, -3.0, 2.3), (2.6, 1.7, 1.3))
    else:
        m.eyes((0, -4.05, eye_z), 1.35, 0.78)
        m.ball("sombre", (0, -4.35, 2.7), (0.8, 0.25, 0.3), 1)
    if m.has("pousse"):
        m.limb("sombre", [(0, 0, 6.7), (0.3, 0, 8.2)], [0.22, 0.15])
        for s in (-1, 1):
            m.plate("second", [(0.3, 0, 8.1), (0.3 + s * 1.3, -0.5, 9.2), (0.3 + s * 2.4, 0, 8.7), (0.3 + s * 1.3, 0.5, 8.3)])
    if m.has("cristaux"):
        m.crystals([((0, 0.3, 6.5), (0, 0, 1)), ((3.0, 0.5, 5.2), (1, 0, 1)), ((-3.0, 1.5, 4.8), (-1, 0.4, 0.8))], 2.4, "second")
    if m.has("epines"):
        for i in range(9):
            a = i / 9 * math.tau
            d = Vector((math.cos(a), math.sin(a) * 0.8 + 0.35, 0.65)).normalized()
            m.spike("second", Vector((0, 0, 3.4)) + Vector((d.x * 4.1, d.y * 3.9, d.z * 3.2)), d, 2.1, 0.65)
    if m.has("verrues"):
        for i in range(11):
            a = i * 2.4
            z = 0.2 + (i % 4) * 0.2
            d = Vector((math.cos(a), math.sin(a) * 0.6 + 0.5, z)).normalized()
            m.ball("second", Vector((0, 0, 3.4)) + Vector((d.x * 4.5, d.y * 4.3, d.z * 3.5)), 0.5 + (i % 3) * 0.22, 1)
    if m.has("flammes_dos"):
        m.flames([(0, 0.5, 6.4), (2.4, 1.8, 5.2), (-2.4, 1.4, 5.4)], 3.2)
    if m.has("tentacules"):
        for i in range(7):
            a = math.pi * (-0.15 + i / 6 * 1.3)
            d = Vector((math.cos(a), math.sin(a), 0))
            side = Vector((-d.y, d.x, 0))
            m.limb("second", [d * 3.6 + Vector((0, 0, 1.2)), d * 6.4 + side + Vector((0, 0, 0.6)),
                              d * 7.4 - side * 0.4 + Vector((0, 0, 3.2))], [1.0, 0.6, 0.06])
    if m.has("orbes"):
        m.orbs((0, 0, 7.4), 5.0, 5, 0.65)
    return Vector((0, 0, 7.0)), 2.2


def tronc(y):
    """Articulation du tronc qui porte un accessoire posé sur le dos ou le flanc à la profondeur y."""
    return "Poitrine" if y < -0.4 else "Colonne"


def bete(m):
    deer = m.has("long_cou")
    low = m.has("queue_epaisse")  # lézard : bas sur pattes
    z = 3.0 if low else (6.0 if deer else 4.6)
    m.art = "Colonne"
    m.ball("corps", (0, 0.4, z), (2.2, 3.9, 1.9 if low else 2.2))
    m.art = "Poitrine"
    m.ball("corps", (0, -1.8, z + 0.25), (2.35, 2.2, 2.0 if low else 2.4))
    m.art = "Colonne"
    m.ball("second", (0, 0.3, z - 0.9), (1.75, 3.3, 1.3))
    for sx in (-1, 1):
        cote = "G" if sx > 0 else "D"  # le monstre regarde vers -Y : sa gauche est +X
        for y in (-2.4, 2.9):
            noms = ("EpauleAv", "CoudeAv", "PatteAv") if y < 0 else ("HancheAr", "GenouAr", "PatteAr")
            arts = [n + cote for n in noms]
            if low:
                points = [(sx * 1.4, y, z), (sx * 3.3, y - 0.3, z - 0.6), (sx * 3.5, y - 0.8, 0.35)]
                radii = [0.8, 0.6, 0.45]
            else:
                thin = 0.65 if deer or m.has("queue_fine") else 0.95
                points = [(sx * 1.4, y, z - 0.4), (sx * 1.65, y + (0.5 if y > 0 else -0.1), z * 0.45), (sx * 1.65, y - 0.2, 0.4)]
                radii = [thin * 1.3, thin * 0.8, thin * 0.55]
            m.membre("corps", points, radii, arts[:2])
            m.art = arts[2]
            foot = 3.5 if low else 1.65
            m.ball("sombre", (sx * foot, y - (1.0 if low else 0.55), 0.35), (0.65, 0.85, 0.38), 1)
            m.pivots.update(zip(arts, points))  # épaule ou hanche, coude ou genou, poignet ou jarret
    m.art = "Cou"
    if deer:
        head = Vector((0, -5.2, z + 4.0))
        neck = (0, -2.8, z + 0.8)
        skull = (0, -4.6, z + 3.6)
        m.limb("corps", [neck, skull], [1.5, 0.85], 8)
    else:
        head = Vector((0, -4.6, z + (0.3 if low else 1.2)))
        neck = (0, -2.8, z + 0.4)
        skull = (0, head.y + 0.85, head.z - 0.35)
        m.limb("corps", [neck, tuple(head)], [1.7, 1.2], 8)
    m.art = "Tete"
    m.ball("corps", head, (1.65, 1.7, 1.45))
    snout = head + Vector((0, -1.75, -0.35))
    jaw_z = snout.z - 0.2
    if m.rig:  # museau coupé en deux : la moitié basse suit la mâchoire
        m.demi_boule("second", snout, (0.9, 1.25, 0.72), jaw_z, True)
        m.art = "Machoire"
        m.demi_boule("second", snout, (0.9, 1.25, 0.72), jaw_z, False)
        m.art = "Tete"
    else:
        m.ball("second", snout, (0.9, 1.25, 0.72))
    m.ball("sombre", snout + Vector((0, -1.18, 0.15)), (0.42, 0.28, 0.32), 1)
    m.eyes(head + Vector((0, -1.45, 0.45)), 0.82, 0.34, m.has("lueur", "flammes_dos", "cristaux"))

    if m.has("oreilles", "oreilles_pointues", "grandes_oreilles"):
        big = 2.7 if m.has("grandes_oreilles") else 1.6
        for s in (-1, 1):
            base = head + Vector((s * 1.0, 0.2, 0.9))
            if m.has("oreilles") and m.has("queue_fine"):  # rongeur : oreilles rondes
                m.ball("second", base + Vector((s * 0.5, 0, 0.7)), (0.95, 0.3, 0.95))
            else:
                tip = base + Vector((s * big * 0.45, 0.2, big))
                m.plate("corps", [base + Vector((-s * 0.6, 0, 0)), tip, base + Vector((s * 0.75, 0.1, -0.1))])
                m.spike("second", base + Vector((0, -0.12, 0.1)), tip - base, big * 0.7, 0.32, 4)
    tail = Vector((0, 4.0, z + 0.3))
    m.art = "Queue1"
    chain = ("Queue1", "Queue2", "Queue2")
    if m.has("queue_fine"):
        points = [tail, tail + Vector((0.5, 2.4, -1.0)), tail + Vector((1.6, 4.2, 0.2)), tail + Vector((1.2, 5.0, 1.8))]
        m.membre("second", points, [0.45, 0.33, 0.22, 0.06], chain)
        tail2 = points[1]
    elif m.has("queue_touffue"):
        m.limb("corps", [tail, tail + Vector((0, 2.0, 0.9))], [0.7, 1.15])
        m.art = "Queue2"
        m.ball("corps", tail + Vector((0, 2.9, 1.5)), (1.2, 1.7, 1.2), 2, 0.16)
        m.ball("second", tail + Vector((0, 4.2, 2.1)), (0.75, 1.0, 0.75), 2, 0.16)
        tail2 = tail + Vector((0, 1.7, 0.75))
    elif low:
        points = [tail, tail + Vector((1.0, 3.2, -1.3)), tail + Vector((-0.6, 5.8, -1.6)), tail + Vector((0.6, 7.6, -0.4))]
        m.membre("corps", points, [1.35, 0.95, 0.55, 0.1], chain, 7)
        m.flames([tail + Vector((0.6, 7.6, -0.4))], 2.0)
        tail2 = points[1]
    else:
        m.limb("corps", [tail, tail + Vector((0, 1.0, 1.1))], [0.5, 0.1])
        tail2 = tail + Vector((0, 0.5, 0.55))  # moignon : Queue2 reste sans maillage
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
    small = m.has("pioche")  # gobelin : grosse tête, corps court
    hands = []
    robe = m.has("capuche") and m.has("sceptre", "rateau")
    rag = m.has("haillons", "bandelettes", "paille")
    hip = 3.0 if small else 4.0
    chest = hip + 2.3
    hr = 1.75 if small else 1.35
    head = Vector((0, -0.35, chest + 0.8 + hr))
    skin = "second" if m.has("capuche") else "corps"
    sk = Skeleton(subdiv=2)
    pelvis = sk.node((0, 0, hip), (1.15, 0.8), "second")
    waist = sk.node((0, 0, hip + 1.1), (1.0, 0.7), "corps", link=pelvis)
    ribs = sk.node((0, -0.05, chest - 0.2), (1.3, 0.85), "corps", link=waist)
    top = sk.node((0, -0.1, chest + 0.5), (1.5, 0.8), "corps", link=ribs)
    neck = sk.node((0, -0.2, chest + 1.1), 0.5, skin, link=top)
    skull = sk.node(head + Vector((0, 0.1, 0.05)), (hr * 0.9, hr * 0.95), skin, link=neck)
    sk.node(head + Vector((0, -hr * 0.55, -hr * 0.25)), (hr * 0.5, hr * 0.4), skin, link=skull)       # museau / bouche
    sk.node(head + Vector((0, -hr * 0.95, -hr * 0.05)), (hr * 0.17, hr * 0.17), skin, link=skull)      # nez
    sk.node(head + Vector((0, -hr * 0.6, -hr * 0.8)), (hr * 0.38, hr * 0.3), skin, link=skull)         # menton
    sk.node(head + Vector((0, -hr * 0.65, hr * 0.28)), (hr * 0.6, hr * 0.22), skin, link=skull)        # arcade sourcilière
    for s in (-1, 1):
        # jambes : hanche, cuisse, genou, mollet, cheville, pied
        hipn = sk.node((s * 0.75, 0, hip - 0.35), 0.75, "second", link=pelvis)
        knee = sk.node((s * 0.95, -0.25, hip * 0.5), 0.62, "second", link=hipn)
        calf = sk.node((s * 1.05, 0.05, hip * 0.28), 0.52, "second", link=knee)
        ank = sk.node((s * 1.1, 0, 0.45), 0.4, "sombre", link=calf)
        sk.node((s * 1.15, -0.85, 0.3), (0.5, 0.55), "sombre", link=ank)
        sk.node((s * 1.1, 0.35, 0.35), 0.38, "sombre", link=ank)
        # bras : épaule, bras, coude, avant-bras, poignet, main, doigts
        shoulder = sk.node((s * 1.75, -0.05, chest + 0.2), 0.8, "corps", link=top)
        if s == 1:
            hand = Vector((3.4, -1.5, hip + 1.1))
            elbow = Vector((3.0, -0.1, hip + 1.2))
        else:
            hand = Vector((-2.7, -0.7, hip - 0.4))
            elbow = Vector((-2.8, 0.1, hip + 1.1))
        upper = sk.node((Vector((s * 1.75, 0, chest + 0.1)) + elbow) / 2, 0.62, "corps", link=shoulder)
        el = sk.node(elbow, 0.5, "corps", link=upper)
        fore = sk.node((elbow + hand) / 2, 0.46, "corps", link=el)
        wr = sk.node(hand, 0.34, "second", link=fore)
        palm = sk.node(hand + Vector((0, -0.2, -0.3)), (0.45, 0.3), "second", link=wr)
        for k in (-1, 0, 1):
            sk.chain([hand + Vector((k * 0.25, -0.35 - abs(k) * 0.05, -0.65)), hand + Vector((k * 0.3, -0.5, -1.0))],
                     [0.15, 0.1], "second", start=palm)
        sk.node(hand + Vector((-s * 0.4, -0.3, -0.2)), 0.14, "second", link=palm)
        hands.append(hand)
    if robe:
        sk.node((0, 0, 1.2), (2.4, 1.8), "second", link=pelvis)
    m.skin(sk)
    m.eyes(head + Vector((0, -hr * 1.0, 0.1)), hr * 0.42, hr * 0.24, not small)
    if m.has("capuche"):
        m.ball("sombre", head + Vector((0, -hr * 0.2, 0.1)), (hr * 1.02, hr * 0.95, hr * 1.0))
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
        m.ball("corps", head + Vector((0, 0.35, 0.3)), (hr * 1.28, hr * 1.15, hr * 1.28))
        m.eyes(head + Vector((0, -hr * 1.2, 0.0)), hr * 0.38, hr * 0.22, True)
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
    if spider:
        m.ball("corps", (0, 2.6, z + 0.8), (2.9, 3.3, 2.6))
        for i in range(3):
            m.ball("second", (0, 2.2 + i * 1.1, z + 3.1 - i * 0.5), (1.1 - i * 0.2, 0.45, 0.35), 1)
        m.ball("corps", (0, -1.4, z), (1.9, 2.0, 1.4))
    elif seg:
        for i in range(5):
            y = -2.6 + i * 1.5
            r = 3.1 - abs(i - 2) * 0.45
            m.ball("corps" if i % 2 == 0 else "second", (0, y, z), (r, 1.25, r * 0.75))
    elif dome:
        m.ball("second", (0, 0.4, z - 0.6), (4.0, 4.2, 1.2))
        m.ball("corps", (0, 0.5, z + 0.5), (3.7, 3.9, 2.7))
    else:
        m.ball("corps", (0, 0, z), (4.2, 3.0, 1.8))
        m.ball("second", (0, -0.2, z - 0.7), (3.7, 2.7, 1.3))

    pairs = 4 if m.has("huit_pattes") else 3
    for s in (-1, 1):
        for i in range(pairs):
            y = -1.4 + i * (3.8 / (pairs - 1))
            reach = 7.0 if m.has("huit_pattes") else 5.8
            knee = (s * (reach - 1.4), y + (i - 1.3) * 0.7, z + (2.0 if spider else 0.5))
            m.limb("second" if not spider else "corps",
                   [(s * 2.2, y, z - 0.5), knee, (s * reach, y + (i - 1.3) * 1.2, 0.1)], [0.6, 0.45, 0.1], 5)

    front = -3.6 if dome or spider else -2.9
    if m.has("tete_longue"):
        m.limb("second", [(0, -2.8, z - 0.2), (0, -5.0, z + 0.8)], [1.2, 0.9], 8)
        m.ball("second", (0, -5.5, z + 1.1), (1.35, 1.5, 1.15))
        m.eyes((0, -6.8, z + 1.5), 0.65, 0.34)
        face = Vector((0, -6.3, z + 0.8))
    elif spider:
        m.eyes((0, -3.25, z + 0.7), 0.55, 0.42, True)
        m.eyes((0, -3.0, z + 1.25), 1.15, 0.24, True)
        face = Vector((0, -3.2, z - 0.1))
    else:
        if dome:
            m.ball("second", (0, -3.5, z - 0.2), (1.7, 1.2, 1.15))
            front = -4.5
        for s in (-1, 1):  # yeux sur pédoncules
            m.rod("second", (s * 0.9, front + 0.5, z + 0.5), (s * 1.15, front - 0.1, z + 2.0), 0.3, 0.22)
            m.ball("ivoire", (s * 1.15, front - 0.1, z + 2.2), 0.55)
            m.ball("sombre", (s * 1.15, front - 0.58, z + 2.2), 0.28, 1)
        face = Vector((0, front, z - 0.3))
    if m.has("pinces"):
        big = 1.35 if m.boss else 1.0
        for s in (-1, 1):
            k = big * (1.25 if s > 0 else 0.95)
            wrist = Vector((s * 5.2, -3.6, z + 0.4))
            m.limb("corps", [(s * 3.0, -1.6, z - 0.2), (s * 5.4, -2.0, z + 0.1), wrist], [0.75, 0.65, 0.6])
            claw = wrist + Vector((s * 0.1, -1.1 * k, 0.2))
            m.ball("corps", claw, (1.35 * k, 1.5 * k, 1.1 * k))
            m.spike("second", claw + Vector((s * 0.7 * k, -0.9 * k, 0.1)), (-s * 0.35, -1, 0.15), 2.1 * k, 0.6 * k)
            m.spike("second", claw + Vector((-s * 0.7 * k, -0.9 * k, -0.1)), (s * 0.35, -1, -0.1), 1.6 * k, 0.45 * k)
    if m.has("mandibules"):
        for s in (-1, 1):
            a = face + Vector((s * 0.7, 0, -0.4))
            m.limb("detail", [a, a + Vector((s * 0.8, -1.3, -0.4)), a + Vector((-s * 0.3, -2.0, -0.9))], [0.4, 0.3, 0.03], 5)
    if m.has("antennes"):
        for s in (-1, 1):
            a = face + Vector((s * 0.5, 0.2, 1.0))
            tip = a + Vector((s * 2.8, -1.6, 3.2))
            m.limb("sombre", [a, a + Vector((s * 0.9, -1.0, 2.4)), tip], [0.2, 0.15, 0.08], 4)
            m.ball("detail", tip, 0.35, 1)
    top = z + (3.2 if dome else 2.3 if seg else 1.7)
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
            n = 12
            for i in range(n):
                a, b = i / n * math.tau, (i + 1) / n * math.tau
                m.rod("second", (cx + math.cos(a) * r, cy, cz + math.sin(a) * r), (cx + math.cos(b) * r, cy, cz + math.sin(b) * r), 0.22, sides=4)
                if i % 2 == 0:
                    m.cube("second", (cx + math.cos(a) * r * 1.25, cy, cz + math.sin(a) * r * 1.25), (0.45, 0.4, 0.45), (0, -a, 0))
            for i in range(3):
                a = i / 3 * math.pi
                m.rod("second", (cx - math.cos(a) * r, cy, cz - math.sin(a) * r), (cx + math.cos(a) * r, cy, cz + math.sin(a) * r), 0.14, sides=4)
            m.ball("detail", (cx, cy, cz), 0.4, 1)
    return Vector((0, -0.6, top + (0.25 if not m.boss else 0.1))), 1.9


def volant(m):
    insect = m.has("ailes_insecte")
    bat = m.has("ailes_membrane")
    stilts = m.has("echasses")
    z = 7.0 if stilts else 5.0
    if insect:
        m.ball("corps", (0, -0.3, z), (1.3, 1.5, 1.3))
        for i in range(4):
            m.ball("second" if i % 2 else "corps", (0, 1.4 + i * 1.15, z - 0.15 - i * 0.4), 1.15 - i * 0.17)
    else:
        m.ball("corps", (0, 0.2, z), (1.9, 2.4, 2.1))
        m.ball("second", (0, -0.75, z - 0.35), (1.45, 1.6, 1.6))
    long_neck = stilts or m.has("long_cou_nu")
    head = Vector((0, -2.8, z + (3.7 if stilts else 2.7 if long_neck else 1.9)))
    if long_neck:
        m.limb("second" if m.has("long_cou_nu") else "corps", [(0, -1.4, z + 0.9), (0, -3.0, z + 1.7), (0, -2.2, z + 2.8), tuple(head)],
               [0.75, 0.55, 0.45, 0.45], 7)
        hr = 0.95
    else:
        hr = 1.5
    m.ball("second" if m.has("long_cou_nu") else "corps", head, hr)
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
            elbow = Vector((s * 4.2, 0.3, z + 3.2))
            tip = Vector((s * 8.0, 0.8, z + 2.2))
            m.limb("corps" if not bat else "sombre", [root, elbow, tip], [0.55, 0.35, 0.08], 5)
            if bat:
                fingers = [tip, Vector((s * 6.4, 0.7, z - 0.5)), Vector((s * 4.2, 0.6, z - 0.1)), Vector((s * 2.8, 0.5, z - 1.7))]
                chain = [root, elbow] + fingers + [Vector((s * 1.2, 0.5, z - 0.8))]
                for i in range(1, len(chain) - 1):
                    m.plate("second", [chain[0], chain[i], chain[i + 1]])
                for f in fingers[1:]:
                    m.rod("sombre", elbow, f, 0.18, 0.05, 4)
            else:
                m.plate("corps", [root, elbow, tip, Vector((s * 3.0, 0.7, z + 0.2))])
                for i in range(6):
                    t = i / 5
                    base = Vector((s * 1.6, 0.6, z + 0.4)).lerp(elbow, min(1, t * 2)) if t < 0.5 else elbow.lerp(tip, t * 2 - 1)
                    end = base + Vector((s * (0.5 + t * 1.7), 0.5, -2.8 + t * 0.9))
                    m.plate("second" if i > 2 else "corps", [base + Vector((-s * 0.6, 0, 0)), base + Vector((s * 0.65, 0.05, 0)), end])

    # pattes
    for s in (-1, 1):
        if stilts:
            m.limb("detail", [(s * 0.7, 0.3, z - 1.6), (s * 0.9, 1.0, z * 0.45), (s * 0.9, 0, 0.2)], [0.25, 0.2, 0.17], 5)
            for d in ((s * 0.8, -1.2, 0), (-s * 0.4, -1.3, 0), (0, 0.8, 0)):
                m.spike("detail", (s * 0.9, 0, 0.18), d, 1.2, 0.16, 4)
        else:
            foot = Vector((s * 0.85, -0.4, z - 3.4))
            m.limb("sombre" if insect or bat else "detail", [(s * 0.8, 0.2, z - 1.4), foot], [0.3, 0.2], 5)
            for d in ((s * 0.4, -1, -0.5), (-s * 0.4, -1, -0.5)):
                m.spike("sombre" if insect or bat else "detail", foot, d, 0.9, 0.18, 4)
    if m.has("plumes") and not stilts:
        for k in (-1, 0, 1):
            m.plate("second", [(k * 0.5 - 0.5, 2.0, z - 0.3), (k * 0.5 + 0.5, 2.0, z - 0.3), (k * 2.0, 5.2, z - 1.4)])
    if m.has("bec"):
        base = head + Vector((0, -hr * 0.85, -0.2))
        if stilts:
            m.spike("detail", base, (0, -1, -0.3), 3.4, 0.45, 6)
        else:
            m.limb("detail", [base, base + Vector((0, -1.1, -0.15)), base + Vector((0, -1.5, -0.95))], [0.6, 0.38, 0.03], 6)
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
    rough = 0.13 if furry else 0.0

    def rock(key, c, r, seed):
        if furry:
            m.ball(key, c, r, 2, rough, seed)
        else:
            m.ball(key, c, r, 1, 0.09, seed)

    for s in (-1, 1):
        rock("second", (s * 1.8, 0, 1.0), (1.4, 1.7, 1.1), 1)
        rock("corps", (s * 1.6, 0, 3.0), (1.15, 1.15, 1.7), 2)
    if stump:
        m.limb("corps", [(0, 0, 3.0), (0, 0, 8.0)], [2.6, 2.1], 9)
        m.ball("second", (0, 0, 8.2), (2.4, 2.4, 0.9), 2, 0.15)
    else:
        rock("corps", (0, 0, 5.0), (2.2, 1.8, 1.5), 3)
        rock("corps", (0, -0.1, 7.3), (3.5, 2.5, 2.4), 4)
    head = Vector((0, -1.0, 7.2 if stump else 10.0))
    if not stump:
        rock("corps", head, (1.55, 1.45, 1.35), 5)
    face_y = -2.35 if stump else head.y - 1.45
    if furry:
        m.ball("second", head + Vector((0, -1.2, -0.15)), (1.05, 0.65, 0.95))
        face_y = head.y - 1.9
        m.cube("sombre", (0, face_y - 0.02, head.z - 0.5), (1.1, 0.2, 0.3))
        for s in (-1, 1):
            m.spike("ivoire", (s * 0.4, face_y - 0.1, head.z - 0.4), (0, 0, -1), 0.5, 0.15, 4)
    m.eyes((0, face_y, head.z + 0.2), 0.65, 0.38, True)
    hands = []
    for s in (-1, 1):
        shoulder = Vector((s * (3.7 if not stump else 2.5), 0, 8.2 if not stump else 6.4))
        hand = Vector((s * 5.2, -1.4, 3.8))
        elbow = Vector((s * 5.4, 0, 6.0))
        if not stump:
            rock("second", shoulder, (1.7, 1.7, 1.5), 6 + s)
        m.limb("corps", [shoulder, elbow, hand], [0.85, 0.75, 1.0], 7)
        rock("second", hand, (1.4, 1.4, 1.5), 9)
        hands.append(hand)
    m.weapon(hands[1] + Vector((0.3, -0.8, 0.6)), 1.25)

    if stump:
        for s, h in ((-1, 1.0), (1, 0.7), (0.2, 1.3)):
            a = Vector((s * 1.3, 0.3, 8.3))
            b = a + Vector((s * 1.5, 0.2, 2.2 * h))
            m.limb("corps", [a, b, b + Vector((s * 1.4, -0.3, 1.2))], [0.6, 0.35, 0.08], 5)
            m.ball("second", b + Vector((s * 1.4, -0.3, 1.4)), 0.95, 2, 0.2)
        for k in range(5):
            a = k / 5 * math.tau
            m.limb("corps", [(math.cos(a) * 1.6, math.sin(a) * 1.6, 3.4), (math.cos(a) * 3.8, math.sin(a) * 3.4, 0.2)], [0.7, 0.2], 5)
    if m.has("mousse"):
        for i, c in enumerate(((-2.2, -0.6, 8.0), (1.6, -1.6, 5.2), (2.6, 0.6, 7.2), (-1.0, -2.1, 4.0))):
            m.ball("second", c, (1.1, 0.8, 0.7), 2, 0.2, i)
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
    # corps : arrière enroulé au sol, avant dressé
    path = [(1.0, 9.4, 0.5), (-2.6, 7.8, 0.8), (-2.4, 5.0, 1.1), (1.4, 3.6, 1.35), (2.6, 1.2, 1.7),
            (0.8, 0.0, 2.9), (0, 0.2, 4.7), (0, -0.5, 6.2), (0, -2.0, 6.9)]
    radii = [0.25, 0.75, 1.15, 1.45, 1.65, 1.65, 1.5, 1.35, 1.3]
    pts = [Vector(p) for p in path]
    m.limb("corps", pts, radii, 9)
    for i in range(1, len(pts) - 1):
        m.ball("corps", pts[i], radii[i] * 1.02, 1 if centipede else 2)
        if centipede:
            axis = (pts[i + 1] - pts[i - 1]).normalized()
            side = axis.cross(Vector((0, 0, 1)))
            side = Vector((1, 0, 0)) if side.length < 0.3 else side.normalized()
            m.ball("second", pts[i] + Vector((0, 0, 0.35)), radii[i] * 0.9, 1)
            for s in (-1, 1):
                knee = pts[i] + side * s * (radii[i] + 1.4) + Vector((0, -0.2, 0.2))
                m.limb("sombre", [pts[i] + side * s * radii[i] * 0.7, knee, knee + side * s * 0.6 + Vector((0, -0.4, -1.5))], [0.28, 0.2, 0.04], 4)
    # anneaux du ventre
    for i in range(3, 8):
        m.ball("second", pts[i] + Vector((0, -radii[i] * 0.55, -0.1)), (radii[i] * 0.75, radii[i] * 0.65, radii[i] * 0.5), 1)
    head = pts[-1] + Vector((0, -0.8, 0.2))
    m.ball("corps", head, (1.75, 1.95, 1.55))
    if m.has("gueule"):
        mouth = head + Vector((0, -1.75, -0.15))
        m.ball("detail", mouth, (1.2, 0.55, 1.1))
        m.ball("sombre", mouth + Vector((0, -0.35, 0)), (0.7, 0.35, 0.65), 1)
        for i in range(10):
            a = i / 10 * math.tau
            p = mouth + Vector((math.cos(a) * 1.15, -0.2, math.sin(a) * 1.05))
            m.spike("ivoire", p, (-math.cos(a) * 0.45, -1, -math.sin(a) * 0.45), 0.85, 0.22, 4)
        m.eyes(head + Vector((0, -1.15, 1.2)), 0.8, 0.38, True)
    else:
        m.eyes(head + Vector((0, -1.75, 0.45)), 0.8, 0.45, False)
    if m.has("mandibules"):
        for s in (-1, 1):
            a = head + Vector((s * 1.0, -1.4, -0.6))
            m.limb("detail", [a, a + Vector((s * 1.1, -1.3, -0.2)), a + Vector((-s * 0.4, -2.2, -0.5))], [0.45, 0.32, 0.03], 5)
            b = head + Vector((s * 0.6, -0.8, 1.2))
            m.limb("sombre", [b, b + Vector((s * 1.4, -0.9, 1.7)), b + Vector((s * 2.6, -0.5, 1.9))], [0.18, 0.13, 0.04], 4)
    if m.has("nageoires"):
        for s in (-1, 1):
            a = head + Vector((s * 1.4, 0.2, 0.2))
            m.plate("second", [a + Vector((0, -0.4, 0.9)), a + Vector((s * 2.8, 1.0, 1.7)), a + Vector((s * 2.0, 1.2, 0.2)),
                               a + Vector((s * 2.4, 1.3, -1.1)), a + Vector((0, 0.2, -0.7))])
        for i in range(3, 7):
            m.plate("second", [pts[i] + Vector((0, 0.2, radii[i] * 0.8)), pts[i + 1] + Vector((0, 0.2, radii[i + 1] * 0.8)),
                               pts[i] + Vector((0, 1.2, radii[i] + 1.4))])
    if m.has("epines"):
        for i in range(2, 8):
            up = Vector((0, 0.9 if i > 4 else 0, 1 if i < 7 else 1.4)).normalized()
            m.spike("second" if not m.boss else "detail", pts[i] + up * radii[i] * 0.8, up, 1.8, 0.5, 4)
    if m.has("verrues"):
        for i in range(2, 8):
            for s in (-1, 1):
                m.ball("second", pts[i] + Vector((s * radii[i] * 0.85, 0, radii[i] * 0.5)), 0.42, 1)
    if m.has("cornes"):
        for s in (-1, 1):
            a = head + Vector((s * 1.1, 0.1, 1.0))
            m.limb("ivoire", [a, a + Vector((s * 1.4, 0.9, 1.3)), a + Vector((s * 1.5, 2.6, 2.2))], [0.55, 0.38, 0.04], 6)
    return head + Vector((0, 0, 1.55)), 1.1


def spectre(m):
    wisp = m.has("flammes")
    mush = m.has("chapeau_champignon")
    z = 6.0
    if wisp:
        m.ball("corps", (0, 0, z - 0.3), (2.6, 2.4, 2.6), 3, 0.08)
        m.flames([(0, 0.3, z + 1.7), (1.7, 0.4, z + 0.8), (-1.7, 0.4, z + 0.8)], 3.6)
        for i, (x, y, h, r) in enumerate(((0.2, 0.3, 2.4, 1.2), (-0.4, 0.6, 1.1, 0.7), (0.2, 0.9, 0.3, 0.35))):
            m.ball("second", (x, y, h), r, 2, 0.15, i)
        m.eyes((0, -2.35, z), 0.85, 0.52, True)
        m.ball("sombre", (0, -2.4, z - 1.1), (0.65, 0.2, 0.4), 1)
        head, hr = Vector((0, 0, z + 2.4)), 1.4
    else:
        # robe flottante : cône ouvert terminé par des lambeaux
        m.limb("corps", [(0, 0.3, 2.8), (0, 0.1, 5.0), (0, 0, z + 1.2), (0, 0, z + 2.0)], [2.5, 1.6, 1.8, 0.8], 10)
        for i in range(9):
            a = i / 9 * math.tau
            p = Vector((math.cos(a) * 2.2, 0.3 + math.sin(a) * 2.2, 3.0))
            side = Vector((-math.sin(a), math.cos(a), 0)) * 0.75
            m.plate("corps" if i % 2 else "second", [p - side, p + side, p + Vector((math.cos(a) * 0.9, math.sin(a) * 0.9, -1.8 - (i % 3) * 0.6))])
        head, hr = Vector((0, -0.2, z + 3.2)), 1.45
        m.ball("second" if mush else "sombre", head, hr)
        m.eyes(head + Vector((0, -hr * 1.0, 0)), 0.55, 0.36, True)
        for s in (-1, 1):
            hand = Vector((s * 3.9, -1.6, z - 0.4))
            m.limb("corps", [(s * 1.5, 0, z + 1.2), (s * 3.1, 0, z + 0.2), hand], [0.85, 0.55, 0.7], 6)
            for k in (-1, 0, 1):
                m.spike("second", hand + Vector((k * 0.35, 0, 0)), (k * 0.35 + s * 0.15, -0.8, -0.7), 1.4, 0.22, 4)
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
