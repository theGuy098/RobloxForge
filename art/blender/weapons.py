"""Armes low-poly paramétriques (12 catégories).

Usage : blender --background --python art/blender/weapons.py

Modèles produits :
- les armes de départ de src/shared/data/WeaponCatalog.lua (ex. epees_001) ;
- les 26 armes nommées de chaque catégorie, annexe A (ex. EPE-01).
La forme et la palette sont déduites du nom (mots-clés), sinon tirées de son numéro.

Le détail suit la rareté (déduite du numéro de l'arme, voir RARITY_STEPS) : gravures et filigranes à
partir de « rare », runes lumineuses et éléments flottants à partir d'« epique ».
Les maillages « <id>_lueur » sont destinés au matériau Neon ; « <id>_gemme » au verre ou au plastique lisse.

Repère : 1 unité = 1 stud ; origine au point de prise en main ; lame ou tête vers +Z ;
plan principal de l'arme = XZ ; épaisseur selon Y. Arbalètes : fût selon Z, arc selon X.
"""
import json
import math
import os
import random
import re
import sys
import unicodedata
import zlib

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bmesh  # noqa: E402
import bpy  # noqa: E402
from common import EXPORT, PREVIEW, ROOT, Builder, material, reset  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

REPO = os.path.dirname(ROOT)
OUT = os.path.join(EXPORT, "armes")
CATALOG = os.path.join(REPO, "src", "shared", "data", "WeaponCatalog.lua")
ANNEX = os.path.join(REPO, "docs_studio", "02_plan_opus_etapes.txt")
MIN_TRIS, MAX_TRIS = 600, 4000
RARITIES = ["commun", "rare", "epique", "legendaire"]
RARITY_STEPS = (11, 18, 23)  # premier numéro rare, épique, légendaire

PREFIXES = {
    "epees": "EPE", "haches": "HAC", "lances": "LAN", "dagues": "DAG", "arcs": "ARC",
    "arbaletes": "ARB", "batons_feu": "BFE", "batons_givre": "BGI", "batons_lumiere": "BLU",
    "batons_damnes": "BDA", "masses": "MAS", "fleaux": "FLE",
}
LABELS = {
    "epees": "Épées", "haches": "Haches", "lances": "Lances", "dagues": "Dagues", "arcs": "Arcs",
    "arbaletes": "Arbalètes", "batons_feu": "Bâtons de feu", "batons_givre": "Bâtons de givre",
    "batons_lumiere": "Bâtons de lumière", "batons_damnes": "Bâtons damnés", "masses": "Masses",
    "fleaux": "Fléaux",
}

# ---------------------------------------------------------------- palettes


def pal(metal, edge, wood, grip, accent, glow):
    return {"metal": metal, "tranchant": edge, "bois": wood, "cuir": grip, "orne": accent, "lueur": glow}


PALETTES = {
    "cendre": pal((128, 133, 140), (196, 202, 208), (168, 146, 118), (84, 58, 42), (112, 104, 94), (226, 170, 90)),
    "acier": pal((142, 152, 166), (218, 226, 234), (98, 70, 48), (52, 46, 52), (176, 140, 72), (120, 190, 235)),
    "fer": pal((84, 86, 92), (156, 160, 168), (104, 74, 48), (62, 42, 30), (124, 104, 82), (232, 146, 62)),
    "noir": pal((50, 50, 60), (126, 126, 148), (46, 38, 38), (30, 26, 30), (112, 76, 150), (170, 100, 235)),
    "sang": pal((96, 88, 90), (186, 170, 168), (80, 44, 36), (122, 32, 30), (166, 40, 36), (245, 70, 50)),
    "or": pal((198, 186, 160), (244, 236, 210), (190, 162, 120), (128, 84, 46), (224, 170, 52), (255, 222, 110)),
    "argent": pal((178, 188, 200), (238, 244, 250), (116, 100, 92), (62, 66, 90), (150, 168, 196), (190, 225, 255)),
    "bronze": pal((162, 108, 62), (222, 172, 112), (96, 64, 42), (56, 74, 62), (84, 134, 110), (130, 225, 180)),
    "givre": pal((148, 190, 216), (228, 246, 255), (96, 112, 130), (48, 66, 96), (104, 160, 206), (130, 220, 255)),
    "brume": pal((136, 152, 156), (206, 220, 222), (120, 116, 108), (72, 86, 94), (156, 178, 180), (176, 226, 224)),
    "foret": pal((116, 122, 108), (188, 196, 172), (92, 74, 42), (62, 78, 40), (110, 140, 58), (172, 230, 90)),
    "os": pal((196, 186, 158), (234, 226, 202), (88, 70, 56), (66, 40, 36), (158, 142, 112), (160, 235, 120)),
    "braise": pal((88, 70, 66), (214, 138, 80), (72, 46, 34), (124, 46, 28), (196, 92, 34), (255, 128, 28)),
    "pierre": pal((128, 124, 116), (168, 164, 154), (110, 84, 58), (70, 52, 38), (92, 88, 82), (180, 210, 140)),
    "azur": pal((156, 172, 196), (226, 234, 246), (104, 88, 74), (38, 58, 110), (56, 104, 188), (90, 170, 255)),
}

# Mots-clés (sans accents) -> palette. Le premier qui correspond gagne.
PALETTE_WORDS = [
    (("sanglant", "sang", "rouge", "carmin", "veine"), "sang"),
    (("noir", "ombre", "nuit", "corbeau", "obsidienne", "minuit", "ebene", "maudit", "damne", "eclipse", "deuil"), "noir"),
    (("bronze",), "bronze"),
    (("argent", "lune", "verre"), "argent"),
    (("or ", "d'or", "dore", "royal", "aube", "aurore", "solaire", "soleil", "ange", "saint", "sacre", "juste"), "or"),
    (("givre", "gel", "glace", "neige", "hiver", "polaire", "frimas", "rime", "verglas", "congere"), "givre"),
    (("azur", "bleu", "mers", "tempete", "tonnerre"), "azur"),
    (("brume", "bleme", "blanc", "vent", "souffle"), "brume"),
    (("braise", "brasier", "forge", "feu", "magma", "ardent", "fournaise", "volcan", "pyre"), "braise"),
    (("os", "crane", "ossuaire", "charogne", "corne", "dent", "croc", "machoire"), "os"),
    (("ronce", "sylv", "foret", "chene", "racine", "marais", "vert", "lierre", "sarment", "viper", "serpent", "acide"), "foret"),
    (("pierre", "carriere", "col ", "mine", "tombe", "stele", "ardoise", "argile"), "pierre"),
    (("cendre", "gris", "plomb", "veuve"), "cendre"),
    (("acier",), "acier"),
    (("fer",), "fer"),
]

# Palettes de repli, quand le nom ne dit rien.
FALLBACK = {
    "batons_feu": ["braise", "braise", "sang", "bronze"],
    "batons_givre": ["givre", "givre", "argent", "azur", "brume"],
    "batons_lumiere": ["or", "or", "argent", "azur", "bronze"],
    "batons_damnes": ["noir", "noir", "os", "sang"],
}
GENERIC = ["acier", "fer", "bronze", "cendre", "argent", "foret", "azur", "pierre"]


# Bâtons : la lueur dit l'élément, quelle que soit la palette. (défaut, {palette: variante})
ELEMENT_GLOW = {
    "batons_feu": ((255, 126, 26), {"sang": (250, 62, 34), "or": (255, 176, 40)}),
    "batons_givre": ((120, 218, 255), {"noir": (112, 140, 255), "brume": (190, 244, 250)}),
    "batons_lumiere": ((255, 218, 96), {"argent": (255, 244, 200), "azur": (180, 226, 255)}),
    "batons_damnes": ((170, 96, 238), {"os": (146, 232, 100), "sang": (232, 52, 70)}),
}


def plain(text):
    text = unicodedata.normalize("NFD", text.lower().replace("’", "'"))
    return "".join(c for c in text if unicodedata.category(c) != "Mn") + " "


def has_word(text, word):
    """Vrai si le mot commence à une frontière de mot (« os » ne matche pas « fosse »)."""
    return re.search(r"(?<![a-z])" + re.escape(word), text) is not None


class Spec:
    """Tous les paramètres d'une arme, déterministes à partir de son id et de son nom."""

    def __init__(self, uid, category, name, index, shapes, shape_words, starter=False):
        self.uid, self.category, self.name, self.index, self.starter = uid, category, name, index, starter
        self.rng = random.Random(zlib.crc32(uid.encode()))
        text = plain(name)
        fallback = FALLBACK.get(category, GENERIC)
        self.palette_name = fallback[index % len(fallback)]
        for words, palette in PALETTE_WORDS:
            if any(has_word(text, w) for w in words):
                self.palette_name = palette
                break
        self.shape = shapes[index % len(shapes)]
        for words, shape in shape_words:
            if any(has_word(text, w) for w in words):
                self.shape = shape
                break
        if starter:
            self.palette_name, self.shape = "cendre", shapes[0]
        self.set_palette(self.palette_name)
        self.length = 1.0 if starter else self.rng.uniform(0.9, 1.12)
        self.width = 1.0 if starter else self.rng.uniform(0.86, 1.18)
        self.guard = 0 if starter else (index * 3 + index // 5) % 5
        self.pommel = 0 if starter else (index + index // 4) % 4
        self.rings = 1 if starter else 1 + (index * 2 + index // 3) % 3
        self.gem = not starter and index % 3 != 1
        self.level = 1 if starter else index + 1
        self.tier = sum(self.level >= step for step in RARITY_STEPS)
        self.broken = any(has_word(text, w) for w in ("bris", "fendu", "ebrech", "rompu", "casse"))


    def set_palette(self, name):
        self.palette_name = name
        self.p = dict(PALETTES[name])
        if self.category in ELEMENT_GLOW:
            default, variants = ELEMENT_GLOW[self.category]
            self.p["lueur"] = variants.get(name, default)
        self.p["gemme"] = self.p["lueur"]


# Palettes voisines, essayées dans l'ordre quand le couple forme + palette est déjà pris.
NEIGHBOURS = {
    "cendre": ["fer", "pierre", "brume", "acier"], "acier": ["argent", "azur", "fer", "brume"],
    "fer": ["cendre", "noir", "acier", "bronze"], "noir": ["fer", "sang", "os", "pierre"],
    "sang": ["braise", "noir", "bronze", "os"], "or": ["bronze", "argent", "os", "azur"],
    "argent": ["acier", "brume", "givre", "or"], "bronze": ["or", "braise", "foret", "fer"],
    "givre": ["azur", "argent", "brume", "acier"], "brume": ["argent", "givre", "cendre", "foret"],
    "foret": ["os", "bronze", "pierre", "brume"], "os": ["cendre", "foret", "pierre", "noir"],
    "braise": ["sang", "bronze", "fer", "or"], "pierre": ["cendre", "fer", "foret", "os"],
    "azur": ["givre", "acier", "argent", "noir"],
}


def dedupe(specs):
    """Chaque arme d'une catégorie reçoit un couple forme + palette unique (la première garde le sien)."""
    used = set()
    for s in specs:
        options = [s.palette_name, *NEIGHBOURS[s.palette_name], *PALETTES]
        name = next((p for p in options if (s.category, s.shape, p) not in used), s.palette_name)
        used.add((s.category, s.shape, name))
        if name != s.palette_name:
            s.set_palette(name)


# ---------------------------------------------------------------- géométrie


class Arme(Builder):
    def __init__(self, spec, lod=1.0):
        super().__init__(spec.uid)
        self.s = spec
        self.engraved = 0
        self.lod = lod  # finesse des pièces rondes, abaissée si l'arme dépasse le budget

    def fine(self, count, floor):
        """Nombre de segments adapté à la finesse, sans passer sous floor."""
        return max(min(count, floor), round(count * self.lod))

    def triangles(self):
        return sum(len(f.verts) - 2 for bm, _ in self.groups.values() for f in bm.faces)

    def col(self, key):
        return self.s.p[key]

    def enlarge(self, before, pivot, k):
        """Agrandit autour de pivot la géométrie ajoutée depuis le relevé before."""
        c = Vector(pivot)
        for key, (bm, _) in self.groups.items():
            bm.verts.ensure_lookup_table()
            for v in list(bm.verts)[before.get(key, 0):]:
                v.co = c + (v.co - c) * k

    def cyl(self, key, a, b, r1, r2=None, sides=8):
        self.tube(key, self.col(key), a, b, r1, r1 if r2 is None else r2, self.fine(sides, 6))

    def cube(self, key, center, size, ry=0.0):
        """Pavé aux arêtes chanfreinées."""
        ch = min(0.045, min(size) * 0.24)
        if ch < 0.012:
            self.box(key, self.col(key), center, size, tilt=Matrix.Rotation(ry, 4, "Y") if ry else None)
            return
        m = Matrix.Translation(center) @ Matrix.Rotation(ry, 4, "Y")
        h = [v / 2 for v in size]
        bm = self.bm(key, self.col(key))
        verts = []
        for sx in (-1, 1):
            for sy in (-1, 1):
                for sz in (-1, 1):
                    sign = (sx, sy, sz)
                    for axis in range(3):
                        p = [sign[i] * (h[i] - (0 if i == axis else ch)) for i in range(3)]
                        verts.append(bm.verts.new(m @ Vector(p)))
        bmesh.ops.convex_hull(bm, input=verts)

    def stroke(self, key, a, b, width, depth=None):
        """Petite barre droite de a vers b : traits de runes et d'incrustations (12 triangles)."""
        a, b = Vector(a), Vector(b)
        d = b - a
        if d.length < 1e-4:
            return
        rot = d.to_track_quat("Z", "Y").to_matrix().to_4x4()
        m = Matrix.Translation((a + b) / 2) @ rot @ Matrix.Diagonal((width, depth or width, d.length, 1))
        bmesh.ops.create_cube(self.bm(key, self.col(key)), size=1, matrix=m)

    def loft(self, key, rings, cap=True):
        """Relie des anneaux de même taille ; un anneau d'un seul point ferme en pointe."""
        bm = self.bm(key, self.col(key))
        vs = [[bm.verts.new(p) for p in ring] for ring in rings]
        for a, b in zip(vs, vs[1:]):
            n = max(len(a), len(b))
            for i in range(n):
                j = (i + 1) % n
                quad = [a[i % len(a)], a[j % len(a)], b[j % len(b)], b[i % len(b)]]
                face = list(dict.fromkeys(quad))
                if len(face) >= 3:
                    bm.faces.new(face)
        if cap:
            if len(vs[0]) > 2:
                bm.faces.new(list(reversed(vs[0])))
            if len(vs[-1]) > 2:
                bm.faces.new(vs[-1])

    # ------------------------------------------------------------ ornements

    def rivet(self, center, normal, r=0.045, key="tranchant"):
        """Clou à tête bombée."""
        c, n = Vector(center), Vector(normal).normalized()
        u = n.orthogonal().normalized()
        v = n.cross(u)

        sides = 6 if self.lod > 0.8 else 4

        def ring(radius, h):
            return [c + n * h + (u * math.cos(k / sides * math.tau) + v * math.sin(k / sides * math.tau)) * radius
                    for k in range(sides)]

        self.loft(key, [ring(r, -r * 0.3), ring(r * 0.75, r * 0.45), [c + n * r * 0.75]], cap=False)

    def jewel(self, center, r, normal=(0, -1, 0), claws=True):
        """Gemme à facettes sertie : chaton, couronne taillée, table, griffes."""
        c, n = Vector(center), Vector(normal).normalized()
        u = n.orthogonal().normalized()
        v = n.cross(u)
        key = "lueur" if self.s.tier >= 2 else "gemme"

        def ring(radius, h, turn=0.0, count=8):
            return [c + n * h + (u * math.cos(a) + v * math.sin(a)) * radius
                    for a in (k / count * math.tau + turn for k in range(count))]

        self.loft(key, [ring(r * 0.95, 0), ring(r * 0.82, r * 0.38, math.pi / 8), ring(r * 0.45, r * 0.68)])
        self.torus("orne", c + n * r * 0.1, r * 1.1, r * 0.2, normal=n, seg=10, sides=4)
        if claws:
            for k in range(4):
                a = k / 4 * math.tau + math.pi / 4
                d = u * math.cos(a) + v * math.sin(a)
                self.spike("tranchant", c + d * r * 1.12 + n * r * 0.1, c + d * r * 0.55 + n * r * 0.62, r * 0.17, 3)

    def helix(self, key, z0, z1, r0, r1, turns, radius, phase=0.0, per_turn=9, sides=3):
        """Fil enroulé autour de l'axe Z."""
        count = max(6, int(abs(turns) * per_turn * self.lod))
        pts = []
        for i in range(count + 1):
            t = i / count
            a = phase + t * turns * math.tau
            r = r0 + (r1 - r0) * t
            pts.append((math.cos(a) * r, math.sin(a) * r, z0 + (z1 - z0) * t))
        self.sweep(key, pts, radius, sides)

    def strap(self, key, z0, z1, r, turns, width, per_turn=10, phase=0.0):
        """Lanière plate enroulée, bords biseautés."""
        count = max(8, int(abs(turns) * max(6.0, per_turn * self.lod)))
        rings = []
        for i in range(count + 1):
            t = i / count
            a = phase + t * turns * math.tau
            d = Vector((math.cos(a), math.sin(a), 0))
            z = z0 + (z1 - z0 - width) * t
            rings.append([d * r * 0.98 + Vector((0, 0, z)),
                          d * r * 1.17 + Vector((0, 0, z + width * 0.22)),
                          d * r * 1.17 + Vector((0, 0, z + width * 0.78)),
                          d * r * 0.98 + Vector((0, 0, z + width))])
        self.loft(key, rings)

    def rune(self, center, size, right=(1, 0, 0), up=(0, 0, 1), key="lueur"):
        """Glyphe en relief : une hampe et deux branches tirées au hasard (déterministe)."""
        c, r, u = Vector(center), Vector(right), Vector(up)
        rng = self.s.rng

        def at(x, y):
            return c + r * (x * size * 0.5) + u * (y * size * 0.5)

        width = size * 0.16
        self.stroke(key, at(0, -1), at(0, 1), width)
        for _ in range(2):
            y = rng.choice((-0.8, -0.25, 0.3, 0.85))
            self.stroke(key, at(0, y), at(rng.choice((-0.8, 0.8)), y + rng.choice((-0.55, 0.0, 0.55))), width)

    def filigree(self, points, normal, amp, radius, waves=2.5, key="orne"):
        """Deux rinceaux entrelacés le long d'une ligne, posés sur une face."""
        pts = [Vector(p) for p in points]
        n = Vector(normal).normalized()
        count = len(pts) - 1
        for sign in (1, -1):
            path = []
            for i, p in enumerate(pts):
                tangent = (pts[min(i + 1, count)] - pts[max(i - 1, 0)]).normalized()
                side = tangent.cross(n).normalized()
                path.append(p + side * (math.sin(i / count * math.pi * waves) * amp * sign))
            self.sweep(key, path, radius, 3)

    def engrave(self, sections, t):
        """Filigrane (rare et plus) et runes (épique et plus) sur les deux faces d'une lame."""
        z0, z1 = sections[0][0], sections[-1][0]
        length = z1 - z0
        if self.engraved >= 1 or length < 0.9:
            return
        self.engraved += 1

        def at(z):
            for (za, la, ra), (zb, lb, rb) in zip(sections, sections[1:]):
                if za <= z <= zb and zb > za:
                    k = (z - za) / (zb - za)
                    return ((la + ra) * (1 - k) + (lb + rb) * k) / 2, ((ra - la) * (1 - k) + (rb - lb) * k) / 2
            return 0.0, 0.1

        tier = self.s.tier
        for side in (-1, 1):
            y = side * t * 0.82
            if tier == 0:
                for k in range(3):
                    z = z0 + length * (0.14 + k * 0.07)
                    self.rivet((at(z)[0], side * t * 0.5, z), (0, side, 0), 0.03, "orne")
                continue
            end = 0.4 if tier >= 2 else 0.58
            pts = []
            for i in range(13):
                z = z0 + length * (0.07 + (end - 0.07) * i / 12)
                pts.append((at(z)[0], y, z))
            half = at(z0 + length * 0.25)[1]
            self.filigree(pts, (0, side, 0), min(0.11, half * 0.38), 0.014)
            if tier >= 2:
                for k in range(3 + (tier == 3)):
                    z = z0 + length * (0.47 + k * 0.095)
                    mid, half = at(z)
                    self.rune((mid, side * t * 0.75, z), min(0.17, max(0.08, half * 0.7)))

    def sheath_edges(self, sections):
        """Liseré lumineux le long des deux fils (légendaires)."""
        for side in (-1, 1):
            pts = [((xl - 0.035) if side < 0 else (xr + 0.035), 0, z) for z, xl, xr in sections]
            self.sweep("lueur", pts[1:], 0.014, 3)

    def sweep(self, key, points, radii, sides=6):
        """Tube continu le long d'une ligne brisée."""
        sides = self.fine(sides, 4 if sides > 3 else 3)
        pts = [Vector(p) for p in points]
        rings = []
        side = None
        for i, p in enumerate(pts):
            tangent = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
            if side is None:
                side = tangent.orthogonal().normalized()
            side = (side - tangent * side.dot(tangent)).normalized()
            other = tangent.cross(side)
            r = radii[i] if isinstance(radii, list) else radii
            if r <= 0:
                rings.append([p])
            else:
                rings.append([p + (side * math.cos(t) + other * math.sin(t)) * r
                              for t in (k / sides * math.tau for k in range(sides))])
        self.loft(key, rings)

    def blade(self, sections, thick, key="metal", edge="tranchant", core=0.55):
        """Lame biseautée à gouttière. sections = [(z, x_gauche, x_droite)] ; la dernière peut être une pointe.
        Plats et gouttière en métal, les deux biseaux du fil en métal clair."""
        t = thick / 2
        k = min(0.78, core + 0.08)
        body, left, right = [], [], []
        for z, xl, xr in sections:
            mid, half = (xl + xr) / 2, (xr - xl) / 2
            if half <= 1e-4:
                for ring in (body, left, right):
                    ring.append([(mid, 0, z)])
                continue
            bl, br, f = mid - half * k, mid + half * k, half * k * 0.46
            body.append([(bl, -t, z), (mid - f, -t, z), (mid - f * 0.55, -t * 0.42, z), (mid + f * 0.55, -t * 0.42, z),
                         (mid + f, -t, z), (br, -t, z), (br, t, z), (mid + f, t, z), (mid + f * 0.55, t * 0.42, z),
                         (mid - f * 0.55, t * 0.42, z), (mid - f, t, z), (bl, t, z)])
            left.append([(xl, 0, z), (bl, -t, z), (bl, t, z)])
            right.append([(xr, 0, z), (br, t, z), (br, -t, z)])
        self.loft(key, body)
        self.loft(edge, left)
        self.loft(edge, right)
        self.engrave(sections, t)
        if self.s.tier == 3 and len(sections) >= 3 and sections[-1][0] - sections[0][0] > 0.9:
            self.sheath_edges(sections)

    def plate(self, key, outline, thick, y=0.0, bevel=0.0):
        """Plaque extrudée à partir d'un contour (x, z), arêtes chanfreinées ; bevel > 0 amincit la tranche."""
        cx = sum(p[0] for p in outline) / len(outline)
        cz = sum(p[1] for p in outline) / len(outline)

        def shrink(amount):
            out = []
            for x, z in outline:
                d = math.hypot(cx - x, cz - z) or 1.0
                k = min(0.4, amount / d)
                out.append((x + (cx - x) * k, z + (cz - z) * k))
            return out

        if bevel:
            inner = [(x + (cx - x) * bevel, z + (cz - z) * bevel) for x, z in outline]
            side = 0.12
        else:
            inner = shrink(min(0.04, thick * 0.3))
            side = 0.22
        layers = [(inner, -thick / 2), (outline, -thick * side), (outline, thick * side), (inner, thick / 2)]
        self.loft(key, [[(x, y + dy, z) for x, z in ring] for ring, dy in layers])

    def strip(self, key, outer, inner, thick):
        """Fil de lame courbe : épais côté inner, nul côté outer."""
        for i in range(len(outer) - 1):
            o0, o1, n0, n1 = outer[i], outer[i + 1], inner[i], inner[i + 1]
            self.loft(key, [
                [(o0[0], 0, o0[1]), (n0[0], -thick / 2, n0[1]), (n0[0], thick / 2, n0[1])],
                [(o1[0], 0, o1[1]), (n1[0], -thick / 2, n1[1]), (n1[0], thick / 2, n1[1])],
            ])

    def spike(self, key, base, tip, radius, sides=4):
        a, b = Vector(base), Vector(tip)
        axis = (b - a).normalized()
        side = axis.orthogonal().normalized()
        other = axis.cross(side)
        ring = [a + (side * math.cos(t) + other * math.sin(t)) * radius
                for t in (k / sides * math.tau for k in range(sides))]
        self.loft(key, [ring, [b]])

    def crystal(self, key, center, radius, height, sides=6, lean=(0, 0, 0)):
        c, lean = Vector(center), Vector(lean)
        ring = [c + Vector((math.cos(k / sides * math.tau) * radius, math.sin(k / sides * math.tau) * radius, 0))
                for k in range(sides)]
        self.loft(key, [[c - Vector((0, 0, height * 0.35)) - lean * 0.35], ring,
                        [c + Vector((0, 0, height * 0.65)) + lean * 0.65]], cap=False)

    def ball(self, key, center, radius, sub=2, squash=1.0):
        self.blob(key, self.col(key), center, radius, squash, rough=0, sub=sub)

    def rock(self, key, center, radius, seed=1):
        self.blob(key, self.col(key), center, radius, 1.0, rough=0.22, sub=2, seed=seed)

    def torus(self, key, center, major, minor, normal=(0, 1, 0), seg=14, sides=5, stretch=1.0,
              along=None, arc=math.tau):
        c, n = Vector(center), Vector(normal).normalized()
        u = Vector(along).normalized() if along else n.orthogonal().normalized()
        u = (u - n * u.dot(n)).normalized()
        v = n.cross(u)
        closed = arc >= math.tau - 1e-3
        seg, sides = self.fine(seg, 7), self.fine(sides, 3)
        count = seg if closed else seg + 1
        rings = []
        for i in range(count):
            a = i / seg * arc
            radial = u * math.cos(a) + v * math.sin(a)
            p = c + u * math.cos(a) * major * stretch + v * math.sin(a) * major
            rings.append([p + radial * math.cos(t) * minor + n * math.sin(t) * minor
                          for t in (k / sides * math.tau for k in range(sides))])
        if closed:
            rings.append(rings[0])
            bm = self.bm(key, self.col(key))
            vs = [[bm.verts.new(p) for p in ring] for ring in rings[:-1]]
            for i in range(count):
                a, b = vs[i], vs[(i + 1) % count]
                for k in range(sides):
                    bm.faces.new((a[k], a[(k + 1) % sides], b[(k + 1) % sides], b[k]))
        else:
            self.loft(key, rings)

    def grip(self, bottom, top, radius, wraps=4, key="cuir"):
        """Poignée : âme, lanière enroulée, viroles, et fil croisé à partir de rare."""
        tier = self.s.tier
        self.cyl(key, (0, 0, bottom), (0, 0, top), radius, radius * 0.94, 10)
        turns = wraps + 1.5
        height = top - bottom
        self.strap(key, bottom + 0.03, top - 0.03, radius, turns, height / turns * 0.74)
        if tier >= 1:
            self.helix("orne", bottom + 0.05, top - 0.05, radius * 1.19, radius * 1.15, -turns * 0.5, 0.017, per_turn=10)
        if tier >= 2 and self.lod >= 0.45:
            self.helix("orne", bottom + 0.05, top - 0.05, radius * 1.19, radius * 1.15, -turns * 0.5, 0.017,
                       math.pi, per_turn=10)
        for z in (bottom, top):
            self.torus("orne", (0, 0, z), radius * 1.15, radius * 0.17, normal=(0, 0, 1), seg=10, sides=4)

    def collar(self, z, radius, h=0.12, key="orne"):
        """Bague à lèvres chanfreinées, cloutée à partir de rare."""
        def ring(r, dz):
            return [(math.cos(k / 10 * math.tau) * r, math.sin(k / 10 * math.tau) * r, z + dz) for k in range(10)]

        self.loft(key, [ring(radius * 0.88, -h * 0.62), ring(radius * 1.08, -h * 0.38), ring(radius * 0.96, -h * 0.2),
                        ring(radius * 0.96, h * 0.2), ring(radius * 1.08, h * 0.38), ring(radius * 0.88, h * 0.62)])
        if self.s.tier >= 1 and h >= 0.12:
            for k in range(4):
                a = k / 4 * math.tau - math.pi / 2
                d = Vector((math.cos(a), math.sin(a), 0))
                self.rivet(d * radius * 0.96 + Vector((0, 0, z)), d, min(0.04, h * 0.28))

    def pommel(self, z, r):
        kind = self.s.pommel
        tier = self.s.tier
        self.collar(z - r * 0.18, r * 0.82, r * 0.42)
        if kind == 0:  # boule côtelée
            c = (0, 0, z - r * 0.95)
            self.ball("orne", c, r * 0.92, 2)
            self.torus("tranchant", c, r * 0.93, r * 0.1, normal=(0, 0, 1), seg=12, sides=4)
            for normal in ((0, 1, 0), (1, 0, 0)):
                self.torus("orne", c, r * 0.94, r * 0.09, normal=normal, seg=12, sides=4)
            self.jewel((0, -r * 0.92, z - r * 0.95), r * 0.38, claws=tier >= 1)
            self.spike("tranchant", (0, 0, z - r * 1.75), (0, 0, z - r * 2.35), r * 0.28, 6)
        elif kind == 1:  # cristal tenu par des griffes
            self.crystal("lueur" if tier >= 2 else "gemme", (0, 0, z - r * 1.15), r * 0.72, r * 1.9, 8)
            for k in range(4):
                a = k / 4 * math.tau + math.pi / 4
                d = Vector((math.cos(a), math.sin(a), 0))
                self.sweep("orne", [d * r * 0.55 + Vector((0, 0, z - r * 0.35)),
                                    d * r * 0.95 + Vector((0, 0, z - r * 0.95)),
                                    d * r * 0.5 + Vector((0, 0, z - r * 1.55))], [r * 0.2, r * 0.15, 0.0], 4)
        elif kind == 2:  # anneau et son goujon
            c = (0, 0, z - r * 1.35)
            self.torus("orne", c, r * 0.95, r * 0.28, seg=14, sides=6)
            self.torus("tranchant", c, r * 0.62, r * 0.1, seg=12, sides=4)
            for dx, dz in ((1, 0), (-1, 0), (0, -1)):
                self.spike("tranchant", (dx * r * 1.15, 0, c[2] + dz * r * 1.15),
                           (dx * r * 1.62, 0, c[2] + dz * r * 1.62), r * 0.18, 4)
            self.jewel((0, -r * 0.12, c[2]), r * 0.36, claws=False)
        else:  # pointe annelée
            self.spike("orne", (0, 0, z - r * 0.3), (0, 0, z - r * 2.5), r * 0.95, 8)
            for k, h in enumerate((0.55, 1.05, 1.5)):
                self.torus("tranchant", (0, 0, z - r * h), r * (0.88 - k * 0.22), r * 0.1, normal=(0, 0, 1),
                           seg=10, sides=4)
            for k in range(4):
                a = k / 4 * math.tau
                d = Vector((math.cos(a), math.sin(a), 0))
                self.spike("tranchant", d * r * 0.75 + Vector((0, 0, z - r * 0.5)),
                           d * r * 1.3 + Vector((0, 0, z - r * 1.15)), r * 0.2, 4)


# ---------------------------------------------------------------- épées et dagues


def guard(b, z, half):
    kind = b.s.guard
    if kind == 0:  # barre droite
        b.cube("orne", (0, 0, z), (half * 2, 0.24, 0.17))
        for sx in (-1, 1):
            b.cube("orne", (sx * half, 0, z), (0.15, 0.3, 0.27))
    elif kind == 1:  # quillons relevés
        for sx in (-1, 1):
            b.sweep("orne", [(0, 0, z), (sx * half * 0.6, 0, z + 0.02), (sx * half, 0, z + 0.22),
                             (sx * half * 1.02, 0, z + 0.45)], [0.13, 0.11, 0.08, 0.0])
    elif kind == 2:  # quillons tombants
        for sx in (-1, 1):
            b.sweep("orne", [(0, 0, z), (sx * half * 0.7, 0, z - 0.03), (sx * half, 0, z - 0.28)], [0.14, 0.11, 0.07])
            b.ball("orne", (sx * half, 0, z - 0.3), 0.1, 1)
    elif kind == 3:  # coquille
        b.cyl("orne", (0, 0, z - 0.07), (0, 0, z + 0.07), half * 0.72, half * 0.62, 10)
        b.torus("orne", (0, 0, z), half * 0.72, 0.06, normal=(0, 0, 1), seg=10, sides=4)
    else:  # ailes
        for sx in (-1, 1):
            b.plate("orne", [(0, z - 0.14), (sx * half * 0.5, z - 0.08), (sx * half * 1.25, z + 0.34),
                             (sx * half * 0.75, z + 0.16), (sx * half * 0.5, z + 0.34), (0, z + 0.18)], 0.18)
    tier = b.s.tier
    # écusson central, bouts travaillés
    b.plate("orne", [(0, z - 0.3), (0.17, z - 0.06), (0.13, z + 0.14), (0, z + 0.34), (-0.13, z + 0.14),
                     (-0.17, z - 0.06)], 0.3)
    for sy in (-1, 1):
        for sx in (-1, 1):
            b.rivet((sx * half * 0.52, sy * (0.13 if kind != 3 else half * 0.66), z), (0, sy, 0), 0.04)
            if tier >= 1:
                b.sweep("tranchant", [(sx * 0.12, sy * 0.155, z - 0.02), (sx * half * 0.42, sy * 0.15, z + 0.05),
                                      (sx * half * 0.68, sy * 0.13, z - 0.02), (sx * half * 0.55, sy * 0.13, z - 0.06)],
                        [0.022, 0.018, 0.014, 0.0], 3)
        if b.s.gem or tier >= 2:
            b.jewel((0, sy * 0.16, z), 0.09 + 0.008 * tier, (0, sy, 0))
        else:
            b.rivet((0, sy * 0.15, z), (0, sy, 0), 0.07)
    if tier >= 2 and kind in (0, 2):
        for sx in (-1, 1):
            b.crystal("lueur", (sx * (half + 0.14), 0, z + (0.0 if kind == 0 else -0.45)), 0.07, 0.26, 5)


def blade_shape(b, shape, base, length, w):
    """Lames communes aux épées et aux dagues. w = demi-largeur à la base."""
    L, top = length, base + length
    if shape == "droite":
        b.blade([(base, -w, w), (base + L * 0.05, -w * 0.94, w * 0.94), (base + L * 0.78, -w * 0.82, w * 0.82),
                 (base + L * 0.9, -w * 0.52, w * 0.52), (top, 0, 0)], w * 0.5)
    elif shape == "feuille":
        b.blade([(base, -w * 0.7, w * 0.7), (base + L * 0.2, -w * 0.55, w * 0.55),
                 (base + L * 0.65, -w * 1.25, w * 1.25), (base + L * 0.84, -w * 0.8, w * 0.8), (top, 0, 0)], w * 0.5)
    elif shape == "sabre":
        sec = []
        for i in range(12):
            t = i / 11
            off = t * t * L * 0.2
            width = w * (0.8 + 0.5 * math.sin(t * math.pi * 0.85))
            sec.append((base + L * t, off - width, off + width * 0.7))
        sec[-1] = (top, L * 0.24, L * 0.24)
        b.blade(sec, w * 0.45)
    elif shape == "couperet":
        b.blade([(base, -w * 0.75, w * 0.75), (base + L * 0.35, -w * 0.9, w * 1.2),
                 (base + L * 0.9, -w * 1.0, w * 1.85), (top, -w * 0.9, w * 0.9)], w * 0.42, core=0.7)
        b.torus("orne", (0, -w * 0.22, base + L * 0.78), w * 0.28, w * 0.08, seg=8, sides=4)
        b.torus("orne", (0, w * 0.22, base + L * 0.78), w * 0.28, w * 0.08, seg=8, sides=4)
    elif shape == "estoc":
        b.blade([(base, -w * 0.5, w * 0.5), (base + L * 0.12, -w * 0.33, w * 0.33),
                 (base + L * 0.85, -w * 0.25, w * 0.25), (top + L * 0.04, 0, 0)], w * 0.55)
        b.torus("orne", (0, 0, base + 0.04), w * 0.9, w * 0.14, seg=10, sides=4, arc=math.pi)
    elif shape == "ondulee":
        sec = []
        for i in range(12):
            t = i / 12
            off = math.sin(t * math.pi * 5) * w * 0.38
            width = w * (0.85 - 0.3 * t)
            sec.append((base + L * t, off - width, off + width))
        sec.append((top, 0, 0))
        b.blade(sec, w * 0.5)
    elif shape == "dentelee":
        sec = [(base, -w, w)]
        for i in range(5):
            z = base + L * (0.1 + i * 0.14)
            sec += [(z, -w * 0.9, w * 1.35), (z + L * 0.02, -w * 0.85, w * 0.6)]
        sec += [(base + L * 0.84, -w * 0.7, w * 0.8), (top, -w * 0.2, -w * 0.2)]
        b.blade(sec, w * 0.45)
        for i in range(4):
            for sy in (-1, 1):
                b.rivet((-w * 0.35, sy * w * 0.22, base + L * (0.17 + i * 0.14)), (0, sy, 0), 0.032, "orne")
    elif shape == "brisee":
        b.blade([(base, -w, w), (base + L * 0.5, -w * 0.9, w * 0.9), (base + L * 0.55, -w * 0.9, w * 0.35),
                 (base + L * 0.62, -w * 0.82, w * 0.82), (base + L * 0.78, -w * 0.78, w * 0.76),
                 (base + L * 0.94, w * 0.62, w * 0.62)], w * 0.5)
        b.crystal("lueur", (-w * 0.3, 0, base + L * 0.93), w * 0.22, L * 0.16, 4)
        b.cube("lueur", (0, 0, base + L * 0.27), (w * 0.12, w * 0.55, L * 0.38))
    elif shape == "large":
        b.blade([(base, -w * 1.45, w * 1.45), (base + L * 0.14, -w * 1.1, w * 1.1),
                 (base + L * 0.72, -w * 1.25, w * 1.25), (top, 0, 0)], w * 0.55)
        for sy in (-1, 1):
            b.plate("orne", [(-w * 0.5, base), (w * 0.5, base), (w * 0.2, base + L * 0.1), (0, base + L * 0.2),
                             (-w * 0.2, base + L * 0.1)], 0.04, y=sy * w * 0.3)
            b.jewel((0, sy * w * 0.28, base + L * 0.68), w * 0.24, (0, sy, 0))
    elif shape == "croc":  # faucille
        outer, inner = [], []
        radius = L * 0.52
        for i in range(10):
            t = i / 9
            a = math.pi * (1.0 - t * 1.12)
            cx, cz = radius * 0.8, base + L * 0.42
            widen = w * 2.3 * (1 - t) ** 0.6 * (0.45 + 0.55 * min(1.0, t * 4))
            outer.append((cx + math.cos(a) * (radius * 0.8 + widen * 0.5), cz + math.sin(a) * (radius + widen * 0.5)))
            inner.append((cx + math.cos(a) * (radius * 0.8 - widen * 0.5), cz + math.sin(a) * (radius - widen * 0.5)))
        mid = [((o[0] + i[0]) / 2, (o[1] + i[1]) / 2) for o, i in zip(outer, inner)]
        b.cyl("metal", (0, 0, base - 0.05), (mid[0][0], 0, mid[0][1]), w * 0.55, w * 0.7)
        b.strip("tranchant", outer, mid, w * 0.45)
        b.strip("metal", inner, mid, w * 0.45)
        for sy in (-1, 1):
            b.sweep("orne", [(x, sy * w * 0.24, z) for x, z in mid[:-1]], 0.022, 3)
            for k in range(1, 8, 2):
                x, z = mid[k]
                if b.s.tier >= 2:
                    b.rune((x, sy * w * 0.28, z), w * 0.65)
                else:
                    b.rivet((x, sy * w * 0.24, z), (0, sy, 0), 0.035)
    elif shape == "aiguille":
        b.cyl("orne", (0, 0, base), (0, 0, base + L * 0.14), w * 0.62, w * 0.45, 8)
        b.sweep("metal", [(0, 0, base + L * 0.12), (0, 0, base + L * 0.8), (0, 0, top)], [w * 0.38, w * 0.22, 0], 4)
        b.collar(base + L * 0.33, w * 0.5, L * 0.07, "tranchant")
        b.helix("orne", base + L * 0.38, base + L * 0.74, w * 0.34, w * 0.23, 3.5, 0.017)
        b.helix("lueur" if b.s.tier >= 2 else "orne", base + L * 0.38, base + L * 0.74, w * 0.34, w * 0.23, 3.5, 0.017,
                math.pi)
        for k in range(4):
            a = k / 4 * math.tau
            d = Vector((math.cos(a), math.sin(a), 0))
            b.spike("tranchant", d * w * 0.5 + Vector((0, 0, base + L * 0.12)),
                    d * w * 1.05 + Vector((0, 0, base + L * 0.24)), w * 0.2)


SWORD_SHAPES = ["droite", "feuille", "sabre", "large", "estoc", "ondulee", "couperet", "dentelee"]
SWORD_WORDS = [
    (("sabre", "faucheuse", "fil de"), "sabre"), (("couperet", "hach"), "couperet"),
    (("brise", "fendu"), "brisee"), (("croc",), "dentelee"), (("rayon", "estoc"), "estoc"),
    (("glaive", "verdict"), "feuille"), (("gardienne", "sceau", "croix"), "large"),
    (("pleureuse", "sans echo"), "ondulee"), (("veuve",), "estoc"),
]


def epees(b):
    s = b.s
    L = 3.15 * s.length
    w = 0.25 * s.width
    b.grip(-0.55, 0.52, 0.14)
    b.pommel(-0.55, 0.2)
    guard(b, 0.62, 0.66 * s.width)
    blade_shape(b, s.shape, 0.66, L, w)


DAGGER_SHAPES = ["droite", "aiguille", "croc", "ondulee", "feuille", "sabre", "dentelee", "estoc"]
DAGGER_WORDS = [
    (("stylet", "clou", "pointe", "fil d"), "aiguille"), (("crochet", "croissant", "griffe", "corne"), "croc"),
    (("serpent",), "ondulee"), (("brisee",), "brisee"), (("jumelles",), "jumelles"),
    (("ronce", "epine", "morsure", "mord", "serrure"), "dentelee"), (("rasoir", "coupure", "tranche", "marchand"), "sabre"),
    (("leche",), "feuille"),
]


def dagues(b):
    s = b.s
    L = 1.35 * s.length
    w = 0.17 * s.width
    b.grip(-0.4, 0.36, 0.12, 3)
    b.pommel(-0.4, 0.15)
    guard(b, 0.45, 0.33 * s.width)
    if s.shape == "jumelles":
        for sx in (-1, 1):
            b.blade([(0.48, sx * 0.17 - 0.1, sx * 0.17 + 0.1), (0.48 + L * 0.7, sx * 0.27 - 0.09, sx * 0.27 + 0.09),
                     (0.48 + L, sx * 0.33, sx * 0.33)], 0.09)
    else:
        blade_shape(b, s.shape, 0.48, L, w)


# ---------------------------------------------------------------- haches


def axe_head(b, z, side, reach, tall, beard=0.0, concave=False):
    """Fer de hache tourné vers side (+1 ou -1)."""
    n = 12
    outer, inner = [], []
    for i in range(n + 1):
        t = i / n
        zz = z - tall * (0.5 + beard) + t * tall * (1 + beard)
        bulge = math.sin(t * math.pi)
        x = reach * (0.82 + 0.22 * bulge)
        if b.s.broken and i in (4, 5, 8):
            x *= 0.82
        outer.append((side * x, zz))
        inner.append((side * (x - reach * 0.28), z + (zz - z) * 0.82))
    neck = 0.12
    top_ctrl = (side * reach * 0.38, z + tall * (0.12 if concave else 0.24))
    low_ctrl = (side * reach * 0.38, z - tall * (0.12 if concave else 0.24))
    body = [(side * neck * 0.3, z - 0.28), low_ctrl, *inner, top_ctrl, (side * neck * 0.3, z + 0.28)]
    b.plate("metal", body, 0.17)
    b.strip("tranchant", outer, inner, 0.17)
    tier = b.s.tier
    lean = b.lod < 0.45  # haches doubles très ornées : la face arrière reste sobre
    for sy in (-1,) if lean else (-1, 1):
        y = sy * 0.092
        # nervure en relief qui suit le fil, rivets au col
        ridge = [(side * (abs(x) - reach * 0.07), y, z + (zz - z) * 0.9) for x, zz in inner[1:-1]]
        b.sweep("orne", ridge, 0.024, 4)
        for dz in (-0.17, 0.17):
            b.rivet((side * reach * 0.27, y, z + dz * min(1.0, tall)), (0, sy, 0), 0.045)
        if tier >= 1:
            b.filigree([(side * (0.22 + (reach * 0.42) * i / 10), y, z) for i in range(11)], (0, sy, 0),
                       tall * 0.11, 0.016, 2.0)
        if tier >= 2:
            for k, dz in enumerate((-0.22, 0.22) if lean else (-0.28, 0.0, 0.28)):
                b.rune((side * reach * (0.64 - 0.04 * abs(k - 1)), y, z + dz * tall), 0.17)
    if tier == 3:
        b.sweep("lueur", [(x + side * 0.035, 0, zz) for x, zz in outer], 0.016, 3)


AXE_SHAPES = ["barbue", "double", "croissant", "pique", "large", "couperet", "hachette", "marteau"]
AXE_WORDS = [
    (("lune",), "croissant"), (("marteau", "fracasse"), "marteau"), (("hachette",), "hachette"),
    (("hachoir", "coupe-gorge"), "couperet"), (("tempete", "tonnerre", "veuve", "gueule"), "double"),
    (("griffe", "dent", "croc"), "pique"), (("cognee", "mordeuse"), "barbue"), (("machoire",), "double"),
    (("faucheur", "tranche"), "croissant"),
]


def haches(b):
    s = b.s
    top = (2.2 if s.shape == "hachette" else 3.05) * s.length
    w = s.width
    b.cyl("bois", (0, 0, -0.9), (0, 0, top + 0.28), 0.13, 0.11, 8)
    b.grip(-0.55, 0.55, 0.15)
    b.collar(-0.92, 0.19, 0.18, "metal")
    z = top - 0.2
    b.cube("metal", (0, 0, z), (0.36, 0.34, 0.62))
    for i in range(s.rings):
        b.collar(z - 0.5 - i * 0.2, 0.17, 0.08)
    if s.shape == "barbue":
        axe_head(b, z, 1, 1.0 * w, 1.05, 0.35)
        b.spike("metal", (-0.15, 0, z), (-0.55, 0, z), 0.16)
    elif s.shape == "double":
        axe_head(b, z, 1, 1.0 * w, 1.2)
        axe_head(b, z, -1, 1.0 * w, 1.2)
        b.spike("tranchant", (0, 0, z + 0.3), (0, 0, z + 1.05), 0.13)
    elif s.shape == "croissant":
        axe_head(b, z, 1, 1.15 * w, 1.75, 0.0, True)
        b.crystal("lueur", (-0.35, 0, z), 0.15, 0.4)
    elif s.shape == "pique":
        axe_head(b, z, 1, 0.95 * w, 1.0, 0.2)
        b.sweep("tranchant", [(-0.15, 0, z), (-0.65, 0, z), (-1.0, 0, z - 0.35)], [0.17, 0.1, 0.0], 4)
        b.spike("tranchant", (0, 0, z + 0.3), (0, 0, z + 0.9), 0.12)
    elif s.shape == "large":
        axe_head(b, z, 1, 1.25 * w, 1.5, 0.15)
        b.plate("orne", [(0.2, z - 0.2), (0.62 * w, z), (0.2, z + 0.2)], 0.23)
        b.ball("orne", (-0.28, 0, z), 0.17, 1)
    elif s.shape == "couperet":
        b.plate("metal", [(0.1, z - 0.62), (0.82 * w, z - 0.7), (0.82 * w, z + 0.5), (0.1, z + 0.3)], 0.17)
        b.strip("tranchant", [(1.08 * w, z - 0.72), (1.12 * w, z + 0.68)], [(0.81 * w, z - 0.7), (0.81 * w, z + 0.5)], 0.17)
        b.torus("orne", (0.55 * w, 0, z + 0.22), 0.13, 0.04, seg=8, sides=4)
        b.spike("metal", (-0.15, 0, z), (-0.5, 0, z + 0.25), 0.13)
    elif s.shape == "hachette":
        axe_head(b, z, 1, 0.72 * w, 0.78, 0.3)
        b.cube("metal", (-0.27, 0, z), (0.24, 0.26, 0.34))
    else:  # marteau
        axe_head(b, z, 1, 0.95 * w, 1.15, 0.1)
        b.cube("metal", (-0.5 * w, 0, z), (0.55, 0.52, 0.62))
        b.cube("tranchant", (-0.83 * w, 0, z), (0.14, 0.62, 0.72))
    # douille cerclée, attelles clouées le long du manche
    for dz in (-0.32, 0.32):
        b.cube("orne", (0, 0, z + dz), (0.44, 0.42, 0.09))
    for sy in (-1, 1):
        b.plate("metal", [(-0.055, z - 1.25), (0, z - 1.42), (0.055, z - 1.25), (0.075, z - 0.3), (-0.075, z - 0.3)],
                0.05, y=sy * 0.125)
        for k in range(3):
            b.rivet((0, sy * 0.15, z - 0.55 - k * 0.3), (0, sy, 0), 0.035)
        if s.gem or s.tier >= 2:
            b.jewel((0, sy * 0.18, z), 0.11, (0, sy, 0))
        else:
            b.rivet((0, sy * 0.17, z), (0, sy, 0), 0.085, "orne")
    if s.tier >= 1:
        b.helix("orne", 0.7, z - 1.4, 0.138, 0.128, 3.0, 0.018)
    b.pommel(-1.0, 0.13)


# ---------------------------------------------------------------- lances


SPEAR_SHAPES = ["feuille", "aiguille", "ailee", "trident", "hallebarde", "harpon", "dentelee", "fourche"]
SPEAR_WORDS = [
    (("trident",), "trident"), (("hallebarde",), "hallebarde"), (("harpon",), "harpon"),
    (("aiguille", "estoc", "fleche"), "aiguille"), (("dentele", "ronce", "croc", "vrille"), "dentelee"),
    (("fendue", "serre"), "fourche"), (("aile", "aigle", "corbeau", "sentinelle", "vigie"), "ailee"),
    (("epieu", "pique"), "feuille"), (("fossoyeur",), "hallebarde"),
]


def lances(b):
    s = b.s
    top = 3.9 * s.length
    w = s.width
    b.cyl("bois", (0, 0, -3.0), (0, 0, top), 0.14, 0.13, 7)
    b.grip(-0.6, 0.6, 0.165)
    b.spike("metal", (0, 0, -2.95), (0, 0, -3.4), 0.15, 6)
    b.collar(-2.85, 0.17, 0.2)
    for i in range(s.rings):
        b.collar(top - 0.25 - i * 0.24, 0.17, 0.09)
    b.cyl("metal", (0, 0, top - 0.12), (0, 0, top + 0.28), 0.17, 0.12, 8)
    for sy in (-1, 1):
        b.plate("metal", [(-0.05, top - 1.0), (0, top - 1.18), (0.05, top - 1.0), (0.07, top - 0.05), (-0.07, top - 0.05)],
                0.05, y=sy * 0.135)
        for k in range(3):
            b.rivet((0, sy * 0.162, top - 0.3 - k * 0.28), (0, sy, 0), 0.036)
        if s.gem or s.tier >= 2:
            b.jewel((0, sy * 0.165, top + 0.08), 0.075, (0, sy, 0))
    b.strap("cuir", -2.55, -2.05, 0.14, 4.0, 0.09)
    b.strap("cuir", top - 1.75, top - 1.3, 0.135, 3.5, 0.09)
    b.helix("orne", 0.75, top - 1.85, 0.15, 0.142, 2.5 + s.tier, 0.017)
    if s.tier >= 1:
        b.helix("orne", 0.75, top - 1.85, 0.15, 0.142, -(2.5 + s.tier), 0.017)
    z = top + 0.22
    before = {key: len(bm.verts) for key, (bm, _) in b.groups.items()}
    if s.shape == "feuille":
        b.blade([(z, -0.1, 0.1), (z + 0.35, -0.34 * w, 0.34 * w), (z + 1.35, 0, 0)], 0.17)
    elif s.shape == "aiguille":
        b.sweep("metal", [(0, 0, z), (0, 0, z + 0.25), (0, 0, z + 1.85)], [0.09, 0.15, 0], 4)
        b.crystal("lueur", (0, 0, z + 0.06), 0.2, 0.34)
    elif s.shape == "ailee":
        b.blade([(z, -0.12, 0.12), (z + 0.3, -0.27 * w, 0.27 * w), (z + 1.4, 0, 0)], 0.16)
        for sx in (-1, 1):
            b.plate("orne", [(0, z - 0.2), (sx * 0.85 * w, z + 0.3), (sx * 0.45, z + 0.12),
                             (sx * 0.55, z - 0.1), (sx * 0.25, z - 0.06), (0, z - 0.4)], 0.09)
    elif s.shape == "trident":
        b.cube("metal", (0, 0, z + 0.08), (1.0 * w, 0.18, 0.2))
        b.blade([(z, -0.13, 0.13), (z + 1.0, -0.12, 0.12), (z + 1.05, -0.24, 0.24), (z + 1.5, 0, 0)], 0.14)
        for sx in (-1, 1):
            x = sx * 0.46 * w
            b.cyl("metal", (x, 0, z + 0.1), (x * 1.08, 0, z + 0.7), 0.09, 0.08, 6)
            b.blade([(z + 0.65, x * 1.08 - 0.15, x * 1.08 + 0.15), (z + 1.2, x * 1.1, x * 1.1)], 0.13)
    elif s.shape == "hallebarde":
        b.blade([(z, -0.1, 0.1), (z + 0.55, -0.18, 0.18), (z + 1.45, 0, 0)], 0.15)
        axe_head(b, z - 0.15, 1, 0.9 * w, 1.0, 0.25, True)
        b.sweep("tranchant", [(-0.1, 0, z - 0.1), (-0.5, 0, z - 0.1), (-0.78, 0, z - 0.45)], [0.14, 0.09, 0.0], 4)
    elif s.shape == "harpon":
        b.blade([(z, -0.1, 0.1), (z + 0.9, -0.1, 0.1), (z + 0.95, -0.2, 0.2), (z + 1.5, 0, 0)], 0.15)
        for sx, dz in ((1, 0.98), (-1, 0.98), (1, 0.4)):
            b.sweep("tranchant", [(sx * 0.08, 0, z + dz), (sx * 0.38 * w, 0, z + dz - 0.12),
                                  (sx * 0.48 * w, 0, z + dz - 0.48)], [0.1, 0.07, 0.0], 4)
        b.torus("orne", (-0.2, 0, z - 0.55), 0.18, 0.045, seg=10, sides=4)
    elif s.shape == "dentelee":
        sec = [(z, -0.12, 0.12)]
        for i in range(4):
            h = z + 0.15 + i * 0.27
            sec += [(h, -0.34 * w, 0.34 * w), (h + 0.05, -0.12, 0.12)]
        sec += [(z + 1.3, -0.2, 0.2), (z + 1.75, 0, 0)]
        b.blade(sec, 0.15)
    else:  # fourche
        b.cube("metal", (0, 0, z + 0.05), (0.5 * w, 0.2, 0.22))
        for sx in (-1, 1):
            b.blade([(z, sx * 0.2 * w - 0.12, sx * 0.2 * w + 0.12), (z + 0.7, sx * 0.34 * w - 0.14, sx * 0.34 * w + 0.14),
                     (z + 1.55, sx * 0.17, sx * 0.17)], 0.13)
        b.crystal("lueur", (0, 0, z + 0.4), 0.13, 0.45)
    b.enlarge(before, (0, 0, z), 1.35)
    if s.gem:
        # fanion sous le fer
        flag = [(0.12, top - 0.35), (0.85, top - 0.62), (0.55, top - 0.75), (0.7, top - 1.05), (0.12, top - 0.82)]
        b.plate("cuir", flag, 0.04)
        for sy in (-1, 1):
            b.sweep("orne", [(x, sy * 0.028, h) for x, h in flag], 0.014, 3)
        b.torus("orne", (0, 0, top - 0.38), 0.17, 0.025, normal=(0, 0, 1), seg=10, sides=4)
        b.torus("orne", (0, 0, top - 0.8), 0.17, 0.025, normal=(0, 0, 1), seg=10, sides=4)


# ---------------------------------------------------------------- arcs et arbalètes


BOW_SHAPES = ["simple", "recourbe", "long", "cornu", "ronce", "lame", "double_courbe", "brise"]
BOW_WORDS = [
    (("brise",), "brise"), (("ronce",), "ronce"), (("corne", "cerf", "sylv"), "cornu"),
    (("longue", "cimes", "veille"), "long"), (("vipe",), "double_courbe"),
    (("faucon", "plume", "corbeau", "vent", "hurleur"), "lame"), (("lune",), "recourbe"),
]


def bows_curve(shape, half, depth):
    """Points d'une branche, du centre vers la pointe. La corde est côté -X."""
    pts = []
    for i in range(11):
        t = i / 10
        x = -depth * t * t
        if shape == "recourbe":
            x = -depth * 1.15 * t * t + max(0.0, t - 0.62) ** 2 * depth * 5.2  # pointes recourbées vers l'avant
        elif shape == "double_courbe":
            x = 0.24 * math.sin(t * math.pi * 2) - depth * t * t
        pts.append(Vector((x, 0, half * t)))
    return pts


def arcs(b):
    s = b.s
    half = (2.75 if s.shape == "long" else 2.25) * s.length
    depth = (0.7 if s.shape == "long" else 0.95) * s.width
    tips, contacts = [], []
    for sz in (1, -1):
        pts = [Vector((p.x, 0, p.z * sz)) for p in bows_curve(s.shape, half, depth)]
        radii = [0.16 - 0.1 * i / 10 for i in range(11)]
        b.sweep("bois", pts, radii, 8)
        # incrustation sur la face, liures de cuir, poupée de corne
        for sy in (-1, 1):
            b.sweep("orne", [pts[k] + Vector((0, sy * radii[k] * 0.96, 0)) for k in range(2, 10)], 0.018, 3)
        for k in (2, 6):
            for j in range(3):
                a, c = pts[k].lerp(pts[k + 1], j * 0.24), pts[k].lerp(pts[k + 1], j * 0.24 + 0.15)
                b.cyl("cuir", a, c, radii[k] * 1.28, radii[k] * 1.24, 8)
        along = (pts[-1] - pts[-2]).normalized()
        b.cyl("tranchant", pts[-1] - along * 0.2, pts[-1], 0.09, 0.1, 8)
        b.spike("tranchant", pts[-1], pts[-1] + along * 0.32 + Vector((0.1, 0, 0)), 0.085, 6)
        for k in (4, 8):
            for sy in (-1, 1):
                if s.tier >= 2:
                    b.rune(pts[k] + Vector((0, sy * (radii[k] + 0.025), 0)), 0.17)
                else:
                    b.rivet(pts[k] + Vector((0, sy * radii[k], 0)), (0, sy, 0), 0.04)
        if s.tier >= 1:
            wire = []
            for i in range(41):
                t = 2 + i / 40 * 7
                k = int(min(t, 9))
                p = pts[k].lerp(pts[k + 1], t - k)
                tangent = (pts[k + 1] - pts[k]).normalized()
                side = tangent.cross(Vector((0, 1, 0))).normalized()
                r = 0.16 - 0.1 * t / 10 + 0.012
                a = t * 3.4
                wire.append(p + side * math.cos(a) * r + Vector((0, math.sin(a) * r, 0)))
            b.sweep("orne", wire, 0.012, 3)
        tips.append(pts[-1])
        contacts.append(min(pts, key=lambda p: p.x))
        b.ball("orne", pts[-1], 0.1, 1)
        for i in range(s.rings):
            k = 3 + i * 2
            b.cyl("orne", pts[k], pts[k].lerp(pts[k + 1], 0.25), radii[k] * 1.35, radii[k] * 1.35, 7)
        if s.shape == "cornu":
            # bois de cerf : un andouiller ramifié au bout de chaque branche
            root = pts[8]
            elbow = root + Vector((0.55, 0, sz * 0.2))
            b.sweep("tranchant", [root, elbow, elbow + Vector((0.3, 0, sz * 0.45)),
                                  elbow + Vector((0.18, 0, sz * 0.85))], [0.13, 0.1, 0.07, 0.0], 5)
            b.sweep("tranchant", [elbow, elbow + Vector((0.45, 0, -sz * 0.02)),
                                  elbow + Vector((0.65, 0, sz * 0.28))], [0.08, 0.055, 0.0], 5)
            b.spike("tranchant", pts[5], pts[5] + Vector((0.42, 0, sz * 0.4)), 0.09)
        elif s.shape == "ronce":
            for k in range(3, 10):
                side = 1 if k % 2 else -1
                b.spike("orne", pts[k], pts[k] + Vector((0.34 * side if side > 0 else -0.28, 0, sz * 0.14)), 0.07)
        elif s.shape == "lame":
            outline = [pts[k] for k in range(3, 11)]
            back = [pts[k] + Vector((0.5 * math.sin((k - 3) / 7 * math.pi) + (0.16 if k % 2 else 0.0), 0, 0))
                    for k in range(10, 2, -1)]
            b.plate("metal", [(p.x, p.z) for p in outline + back], 0.07)
        elif s.shape == "brise" and sz == 1:
            for k in (4, 5):
                b.crystal("lueur", pts[k] + Vector((0.22, 0, 0)), 0.09, 0.4, 4)
    b.grip(-0.42, 0.42, 0.19, 4)
    for sz in (1, -1):
        b.collar(sz * 0.48, 0.2, 0.14)
        b.collar(sz * 0.66, 0.165, 0.07)
    for sy in (-1, 1):
        b.plate("orne", [(0, -0.34), (0.11, 0), (0, 0.34), (-0.11, 0)], 0.05, y=sy * 0.24)
    # arc recourbé : la corde s'appuie sur le ventre des branches avant de rejoindre les pointes
    rest = [c - Vector((0.1, 0, 0)) if (c - t).length > 0.01 else t for c, t in zip(contacts, tips)]
    string = [tips[0], rest[0], Vector((min(r.x for r in rest), 0, 0)), rest[1], tips[1]]
    string = [p for i, p in enumerate(string) if i == 0 or (p - string[i - 1]).length > 0.01]
    b.sweep("lueur" if s.tier >= 2 else "tranchant", string, 0.022, 5)
    # tranchefil à l'encoche et boucles aux poupées
    mid = Vector((min(r.x for r in rest), 0, 0))
    b.cyl("cuir", mid + Vector((0, 0, -0.2)), mid + Vector((0, 0, 0.2)), 0.045, 0.045, 7)
    for tip in tips:
        b.torus("cuir", tip, 0.095, 0.028, normal=(0, 0, 1), seg=10, sides=4)
    # repose-flèche
    b.sweep("tranchant", [(0.0, -0.19, 0.2), (-0.1, -0.34, 0.2), (-0.26, -0.3, 0.24)], [0.045, 0.035, 0.02], 5)
    if s.gem or s.tier >= 2:
        for sy in (-1, 1):
            b.jewel((0, sy * 0.265, 0), 0.085, (0, sy, 0))
    if s.gem:
        b.crystal("lueur" if s.tier >= 2 else "gemme", (0.27, 0, 0), 0.12, 0.46)


XBOW_SHAPES = ["standard", "lourde", "double", "rempart", "rouage", "repetition", "gueule", "fine"]
XBOW_WORDS = [
    (("rempart", "geolier", "gardien", "sentinelle"), "rempart"), (("rouage", "verrou", "cle"), "rouage"),
    (("repetition", "herisson"), "repetition"), (("bouche", "gueule"), "gueule"),
    (("lourde", "marteau", "plomb"), "lourde"), (("aiguille", "verre", "pointe"), "fine"),
    (("tonnerre",), "double"),
]


def prod(b, z, half, bend, radius, curl=0.0, key="metal", y=0.0):
    """Arc de l'arbalète. bend > 0 : branches ramenées vers la crosse ; curl : pointes recourbées vers l'avant.
    Renvoie les deux extrémités."""
    ends = []
    for sx in (1, -1):
        pts = []
        for i in range(9):
            t = i / 8
            pts.append(Vector((sx * half * t, y, z - bend * t * t + curl * max(0.0, t - 0.6) ** 2 * 5)))
        radii = [radius * (1 - 0.45 * i / 8) for i in range(9)]
        b.sweep(key, pts, radii, 8)
        for k in (2, 4, 6):  # ferrures
            b.cyl("orne", pts[k], pts[k].lerp(pts[k + 1], 0.3), radii[k] * 1.25, radii[k] * 1.2, 8)
            b.rivet(pts[k].lerp(pts[k + 1], 0.15) + Vector((0, -radii[k] * 1.2, 0)), (0, -1, 0), 0.035)
        b.sweep("tranchant", [p + Vector((0, -r * 0.95, 0)) for p, r in zip(pts[:8], radii[:8])], 0.018, 3)
        b.ball("orne", pts[-1], radius * 0.78, 1)
        b.torus("cuir", pts[-1], radius * 0.72, 0.028, normal=(1, 0, 0), seg=8, sides=4)
        ends.append(pts[-1])
    return ends


def bowstring(b, ends, nock_z, y):
    key = "lueur" if b.s.tier >= 2 else "tranchant"
    for end in ends:
        b.sweep(key, [end + Vector((0, -0.06, 0)), Vector((0, y, nock_z))], 0.024, 5)
    b.cyl("cuir", (-0.14, y, nock_z), (0.14, y, nock_z), 0.045, 0.045, 6)


def bolt(b, x, y, z0, z1, spread=0.0):
    a, c = Vector((x, y, z0)), Vector((x + spread, y, z1))
    d = (c - a).normalized()
    b.cyl("bois", a, c, 0.042, 0.042, 6)
    b.spike("tranchant", c - d * 0.04, c + d * 0.42, 0.115, 4)
    b.cyl("orne", c - d * 0.1, c, 0.065, 0.065, 6)
    side = Vector((d.z, 0, -d.x))
    for sg in (-1, 1):
        p = a + d * 0.05
        b.loft("cuir", [[p + side * sg * 0.03 + Vector((0, -0.01, 0)), p + side * sg * 0.03 + Vector((0, 0.01, 0)),
                         p + side * sg * 0.16 - d * 0.06], [p + d * 0.3 + side * sg * 0.03]])


def gear(b, c, r, teeth):
    c = Vector(c)
    b.torus("orne", c, r, r * 0.22, seg=teeth * 2, sides=4)
    for k in range(teeth):
        a = k / teeth * math.tau
        d = Vector((math.cos(a), 0, math.sin(a)))
        b.cyl("orne", c + d * r * 1.1, c + d * r * 1.55, r * 0.22, r * 0.14, 4)
    for k in range(3):
        a = k / 3 * math.tau + 0.4
        d = Vector((math.cos(a), 0, math.sin(a)))
        b.stroke("metal", c, c + d * r, r * 0.2)
    b.cyl("tranchant", c - Vector((0, 0.12, 0)), c + Vector((0, 0.12, 0)), r * 0.28, r * 0.28, 8)
    b.rivet(c + Vector((0, -0.14, 0)), (0, -1, 0), r * 0.2)


def arbaletes(b):
    s = b.s
    kind = s.shape
    heavy = {"lourde": 1.45, "rempart": 1.2, "fine": 0.68, "gueule": 1.15}.get(kind, 1.0)
    top = (2.3 if kind == "fine" else 1.7 if kind == "lourde" else 1.95) * s.length
    face = -0.19 * heavy  # face avant du fût
    # crosse (vers -Z) : une silhouette par modèle
    if kind == "fine":  # crosse squelette
        for x0, x1 in ((-0.1, -0.34), (0.1, 0.4)):
            b.sweep("bois", [(x0, 0, 0.1), (x0, 0, -0.7), (x1, 0, -1.55)], [0.1, 0.085, 0.09], 8)
        b.sweep("bois", [(-0.34, 0, -1.55), (0.4, 0, -1.55)], 0.09, 8)
        b.cyl("orne", (-0.17, 0, -0.95), (0.19, 0, -0.95), 0.05, 0.05, 6)
        butt = [(-0.34, -1.55), (0.4, -1.55)]
    elif kind == "lourde":  # bloc massif
        b.plate("bois", [(-0.24, 0.1), (0.24, 0.1), (0.3, -0.7), (0.55, -0.95), (0.55, -1.5), (-0.55, -1.5),
                         (-0.55, -0.95), (-0.3, -0.7)], 0.42)
        butt = [(-0.55, -1.5), (0.55, -1.5)]
    elif kind in ("repetition", "rouage"):  # crosse à poignée pistolet
        b.plate("bois", [(-0.17, 0.1), (0.17, 0.1), (0.17, -0.45), (0.5, -0.9), (0.42, -1.1), (0.14, -0.8),
                         (0.14, -1.55), (-0.34, -1.55), (-0.17, -0.75)], 0.28)
        butt = [(-0.34, -1.55), (0.14, -1.55)]
    else:
        b.plate("bois", [(-0.17, 0.1), (0.17, 0.1), (0.2 * heavy, -0.75), (0.42 * heavy, -1.45),
                         (-0.3 * heavy, -1.5), (-0.17, -0.75)], 0.28 * heavy)
        butt = [(-0.3 * heavy, -1.5), (0.42 * heavy, -1.45)]
    mid = (butt[0][0] + butt[1][0]) / 2
    b.cube("metal", (mid, 0, butt[0][1] - 0.05), (butt[1][0] - butt[0][0] + 0.08, 0.34 * heavy, 0.14))
    for t in (0.18, 0.82):
        x = butt[0][0] + (butt[1][0] - butt[0][0]) * t
        b.rivet((x, -0.18 * heavy, butt[0][1] - 0.05), (0, -1, 0), 0.045)
    # fût, rail, ferrures
    b.cube("bois", (0, 0, (top + 0.1) / 2), (0.3 * heavy, 0.34 * heavy, top - 0.05))
    for sx in (-1, 1):
        b.cube("tranchant", (sx * 0.075 * heavy, face, top * 0.64), (0.035, 0.05, top * 0.7))
    b.grip(-0.32, 0.32, 0.21, 3)
    for i in range(s.rings + 1):
        z = 0.52 + i * (top - 0.9) / (s.rings + 1)
        b.cube("orne", (0, 0, z), (0.37 * heavy, 0.41 * heavy, 0.1))
        for sx in (-1, 1):
            b.rivet((sx * 0.14 * heavy, -0.21 * heavy, z), (0, -1, 0), 0.032)
    # détente, pontet, noix
    b.sweep("metal", [(0.15, -0.1, 0.62), (0.42, -0.12, 0.5), (0.45, -0.12, 0.2), (0.18, -0.1, 0.1)], 0.035, 6)
    b.sweep("tranchant", [(0.17, -0.12, 0.46), (0.3, -0.14, 0.36), (0.26, -0.14, 0.24)], [0.04, 0.03, 0.015], 5)
    b.cyl("metal", (-0.2 * heavy, face * 0.7, top * 0.38), (0.2 * heavy, face * 0.7, top * 0.38), 0.085, 0.085, 10)
    z = top - 0.05
    y = face - 0.08
    w = s.width

    if kind == "lourde":  # arc énorme doublé d'un ressort, treuil à deux manivelles
        span = 1.75 * w
        ends = prod(b, z, span, 0.4, 0.27)
        prod(b, z - 0.32, span * 0.7, 0.34, 0.11, key="tranchant", y=0.1)
        bowstring(b, ends, top * 0.36, y)
        b.cube("metal", (0, 0, z - 0.05), (0.75, 0.62, 0.42))
        for sx in (-0.26, 0.26):
            for dz in (-0.12, 0.12):
                b.rivet((sx, -0.32, z - 0.05 + dz), (0, -1, 0), 0.055)
        b.cyl("metal", (-0.8, 0, -0.62), (0.8, 0, -0.62), 0.09, 0.09, 8)
        for sx in (-1, 1):
            b.torus("orne", (sx * 0.82, 0, -0.62), 0.3, 0.065, normal=(1, 0.7, 0), seg=14, sides=5)
            b.cyl("cuir", (sx * 0.82, 0, -0.32), (sx * 1.1, 0, -0.32), 0.075, 0.075, 7)
            b.sweep("cuir", [(sx * 0.24, y, -0.62), (sx * 0.08, y, top * 0.36)], 0.022, 4)
        bolt(b, 0, y - 0.04, top * 0.38, top + 0.5)
        for sx in (-0.28, 0.28):
            b.torus("metal", (sx, 0, top + 0.38), 0.24, 0.06, seg=12, sides=4)
    elif kind == "double":  # deux arcs superposés reliés par des montants, deux carreaux en V
        span = 1.4 * w
        ends = prod(b, z + 0.15, span, 0.42, 0.15, 0.25)
        low = prod(b, top - 0.95, span * 0.84, 0.5, 0.14, 0.2)
        bowstring(b, ends, top * 0.45, y)
        bowstring(b, low, top * 0.12, y)
        for sx in (-1, 1):
            b.sweep("metal", [(sx * span * 0.38, 0, top - 1.06), (sx * span * 0.42, 0, top + 0.08)], 0.05, 6)
            b.ball("orne", (sx * span * 0.4, 0, top - 0.5), 0.1, 1)
            bolt(b, sx * 0.12, y - 0.04, top * 0.45, top + 0.55, sx * 0.34)
    elif kind == "rempart":  # grand pavois crénelé
        span = 1.25 * w
        ends = prod(b, z + 0.32, span, 0.5, 0.2)
        bowstring(b, ends, top * 0.3, y)
        shield = [(-0.74, top - 1.0), (0, top - 1.6), (0.74, top - 1.0), (0.74, top + 0.2), (0.44, top + 0.2),
                  (0.44, top - 0.02), (0.15, top - 0.02), (0.15, top + 0.2), (-0.15, top + 0.2),
                  (-0.15, top - 0.02), (-0.44, top - 0.02), (-0.44, top + 0.2), (-0.74, top + 0.2)]
        b.plate("metal", shield, 0.13, y=-0.42)
        rim = [(-0.69, top - 0.97), (0, top - 1.52), (0.69, top - 0.97), (0.69, top - 0.1), (-0.69, top - 0.1),
               (-0.69, top - 0.97)]
        b.sweep("orne", [(x, -0.5, h) for x, h in rim], 0.045, 5)
        b.cube("tranchant", (0, -0.51, top - 0.68), (0.13, 0.07, 0.96))
        b.cube("tranchant", (0, -0.51, top - 0.48), (0.72, 0.07, 0.13))
        for x, h in ((-0.55, -0.24), (0.55, -0.24), (-0.55, -0.9), (0.55, -0.9), (0, -1.36)):
            b.rivet((x, -0.49, top + h), (0, -1, 0), 0.07)
        b.jewel((0, -0.55, top - 0.48), 0.13)
        bolt(b, 0, y - 0.04, top * 0.3, top + 0.6)
    elif kind == "rouage":  # engrenages apparents et manivelle
        span = 1.3 * w
        ends = prod(b, z, span, 0.7, 0.16, 0.35)
        bowstring(b, ends, top * 0.38, y)
        gear(b, (0.58, face, 0.85), 0.34, 9)
        gear(b, (-0.46, face + 0.05, 1.3), 0.25, 7)
        gear(b, (-0.38, face + 0.1, 0.58), 0.15, 6)
        b.sweep("metal", [(0.58, face - 0.16, 0.85), (0.98, face - 0.16, 0.52), (1.16, face - 0.16, 0.57)], 0.055, 6)
        b.ball("cuir", (1.2, face - 0.16, 0.57), 0.11, 1)
        bolt(b, 0, y - 0.04, top * 0.38, top + 0.5)
        b.torus("metal", (0, 0, top + 0.28), 0.26, 0.055, seg=12, sides=5)
    elif kind == "repetition":  # chargeur à lattes hérissé de carreaux, levier
        span = 1.15 * w
        ends = prod(b, z, span, 0.18, 0.17)
        bowstring(b, ends, top * 0.34, y)
        b.cube("bois", (0, -0.45, 1.12), (0.66, 0.34, 1.0))
        for dz in (-0.48, 0, 0.48):
            b.cube("orne", (0, -0.46, 1.12 + dz), (0.76, 0.4, 0.09))
            for sx in (-0.28, 0.28):
                b.rivet((sx, -0.67, 1.12 + dz), (0, -1, 0), 0.035)
        for k in range(-3, 4):
            b.cyl("bois", (k * 0.08, -0.48, 1.55), (k * 0.25, -0.48, 2.12 - abs(k) * 0.07), 0.03, 0.03, 5)
            b.spike("tranchant", (k * 0.25, -0.48, 2.1 - abs(k) * 0.07),
                    (k * 0.36, -0.48, 2.52 - abs(k) * 0.12), 0.075)
        b.sweep("metal", [(0.32, -0.5, 1.5), (0.82, -0.55, 0.95), (0.9, -0.55, 0.15)], [0.075, 0.065, 0.065], 7)
        b.cyl("cuir", (0.9, -0.55, 0.15), (0.9, -0.55, -0.25), 0.1, 0.1, 8)
    elif kind == "gueule":  # tête de bête, mâchoires ouvertes, branches dressées comme des cornes
        span = 1.3 * w
        ends = prod(b, top - 0.65, span, -0.5, 0.19, -0.1)
        bowstring(b, ends, top * 0.24, y)
        h = top - 0.05
        b.ball("metal", (0, -0.12, h), 0.4, 2, 1.1)
        for sx in (-1, 1):
            jaw = [(sx * 0.22, -0.16, h + 0.1), (sx * 0.55, -0.18, h + 0.45), (sx * 0.46, -0.2, h + 0.98),
                   (sx * 0.18, -0.22, h + 1.22)]
            b.sweep("metal", jaw, [0.23, 0.18, 0.1, 0.0], 7)
            for x, dz, size in ((0.42, 0.4, 0.3), (0.38, 0.66, 0.25), (0.31, 0.9, 0.18)):
                b.spike("tranchant", (sx * x, -0.3, h + dz), (sx * (x - size), -0.32, h + dz + 0.08), 0.085)
            b.sweep("orne", [(sx * 0.05, -0.5, h + 0.15), (sx * 0.28, -0.48, h + 0.18),
                             (sx * 0.58, -0.3, h + 0.38)], [0.08, 0.07, 0.0], 5)
            b.crystal("lueur", (sx * 0.2, -0.52, h + 0.02), 0.09, 0.18, 6)
            b.spike("orne", (sx * 0.3, -0.1, h - 0.2), (sx * 0.88, -0.1, h - 0.52), 0.13)
        bolt(b, 0, -0.52, top * 0.45, top + 0.75)
    elif kind == "fine":  # longue et élancée, pointes recourbées, haubans et visées
        span = 1.62 * w
        ends = prod(b, z, span, 0.72, 0.105, 0.75)
        bowstring(b, ends, top * 0.34, y)
        for sx in (-1, 1):
            b.sweep("tranchant", [(sx * span * 0.62, 0.05, z - 0.27), (0, 0.05, top + 0.8)], 0.016, 4)
        b.sweep("metal", [(0, 0.05, top), (0, 0.05, top + 0.85)], [0.07, 0.025], 6)
        for dz, r in ((0.62, 0.19), (1.4, 0.13)):
            b.cyl("metal", (0, y, dz), (0, y - 0.28, dz), 0.035, 0.035, 6)
            b.torus("orne", (0, y - 0.38, dz), r, 0.035, normal=(0, 0, 1), seg=12, sides=4)
        b.crystal("lueur" if s.tier >= 2 else "gemme", (0, y - 0.38, 1.4), 0.065, 0.15, 6)
        bolt(b, 0, y - 0.04, top * 0.36, top + 0.9)
    else:  # standard
        span = 1.35 * w
        ends = prod(b, z, span, 0.55, 0.18)
        bowstring(b, ends, top * 0.38, y)
        bolt(b, 0, y - 0.04, top * 0.38, top + 0.5)
        b.torus("metal", (0, 0, top + 0.28), 0.26, 0.055, seg=12, sides=5)
        for sx in (-1, 1):  # étais
            b.sweep("metal", [(sx * 0.12, 0, top - 0.75), (sx * 0.58, 0, top - 0.2)], 0.045, 6)
    # platine centrale
    if kind != "rempart":
        b.plate("orne", [(-0.24 * heavy, z - 0.2), (0, z - 0.42), (0.24 * heavy, z - 0.2), (0.2 * heavy, z + 0.14),
                         (-0.2 * heavy, z + 0.14)], 0.07, y=face - 0.02)
        if kind != "gueule" and (s.gem or s.tier >= 2):
            b.jewel((0, face - 0.08, z - 0.12), 0.095)
    if s.tier >= 1:
        if kind == "fine":
            line = [(0, face, 0.55 + 0.7 * i / 10) for i in range(11)]
        else:
            line = [(mid * 0.6, -0.15 * heavy, -1.3 + 0.8 * i / 10) for i in range(11)]
        b.filigree(line, (0, -1, 0), 0.07, 0.016)
    if s.tier >= 2:
        for k in range(3):
            b.rune((0, face - 0.045, top * 0.5 + k * 0.2), 0.14)
    if s.gem:
        b.jewel((mid * 0.8, -0.17 * heavy, -1.2), 0.11)


# ---------------------------------------------------------------- bâtons


def staff_base(b, top, twisted=False):
    s = b.s
    b.head_pivot = (0, 0, top)
    if twisted:
        pts, radii = [], []
        for i in range(17):
            t = i / 16
            z = -2.6 + (top + 2.6) * t
            sway = math.sin(t * math.pi * 5) * 0.11 * (1 if abs(z) > 0.7 else 0.15)
            pts.append((sway, 0, z))
            radii.append(0.1 + 0.055 * t)
        b.sweep("bois", pts, radii, 8)
    else:
        b.cyl("bois", (0, 0, -2.6), (0, 0, top), 0.11, 0.14, 10)
    b.grip(-0.55, 0.55, 0.15)
    b.spike("metal", (0, 0, -2.5), (0, 0, -3.0), 0.15, 6)
    b.collar(-2.45, 0.17, 0.18)
    for i in range(s.rings):
        b.collar(top - 0.15 - i * 0.26, 0.19, 0.12)
    b.collar(-0.72, 0.175, 0.12)
    b.collar(0.72, 0.175, 0.12)
    # liures, fil d'ornement, calice sculpté sous la tête
    b.strap("cuir", -2.3, -1.85, 0.135, 3.5, 0.095)
    low = 0.2 if twisted else 0.145
    b.helix("orne", 0.85, top - 0.95, low, low, 2.5, 0.018)
    if s.tier >= 1:
        b.helix("orne", 0.85, top - 0.95, low, low, -2.5, 0.018)
    for k in range(6):
        a = k / 6 * math.tau
        d = Vector((math.cos(a), math.sin(a), 0))
        length = 0.36 if k % 2 else 0.24
        b.sweep("orne" if k % 2 == 0 else "metal",
                [d * 0.13 + Vector((0, 0, top - 0.32)), d * 0.24 + Vector((0, 0, top - 0.1)),
                 d * (0.3 + length * 0.25) + Vector((0, 0, top - 0.12 + length))], [0.065, 0.055, 0.0], 4)
    b.torus("tranchant", (0, 0, top - 0.3), 0.17, 0.03, normal=(0, 0, 1), seg=12, sides=4)
    if s.tier >= 2:
        for k in range(3):
            b.rune((0, -0.17, -1.55 + k * 0.28), 0.18)
    b.head_mark = {key: len(bm.verts) for key, (bm, _) in b.groups.items()}


def prongs(b, z, spread, height, count=4, key="metal", hook=True):
    """Griffes qui enserrent un objet au sommet."""
    for k in range(count):
        a = k / count * math.tau
        d = Vector((math.cos(a), math.sin(a), 0))
        base = Vector((0, 0, z))
        pts = [base + d * 0.08, base + d * spread + Vector((0, 0, height * 0.35)),
               base + d * spread * 1.05 + Vector((0, 0, height * 0.7)),
               base + d * spread * (0.45 if hook else 1.5) + Vector((0, 0, height))]
        b.sweep(key, pts, [0.11, 0.09, 0.065, 0.0], 7)
        for i in (1, 2):
            axis = (pts[i + 1] - pts[i - 1]).normalized()
            b.torus("orne", pts[i], 0.1 - i * 0.012, 0.025, normal=axis, seg=8, sides=4)
        b.spike("tranchant", pts[2], pts[2] + d * 0.2 + Vector((0, 0, 0.08)), 0.055, 4)


def tongue(b, key, base, height, radius, twist=1.0, lean=0.0, sides=5):
    """Langue de flamme modelée : fuseau torsadé qui s'effile en ondulant."""
    base = Vector(base)
    rings = []
    for i in range(7):
        t = i / 6
        c = base + Vector((math.sin(t * math.pi * 1.6 + twist) * radius * 0.65 * t + lean * t * t,
                           math.cos(t * math.pi * 1.3 + twist) * radius * 0.25 * t, height * t))
        if i == 6:
            rings.append([c])
            continue
        r = radius * math.sin(math.pi * (0.18 + 0.82 * t))
        rings.append([c + Vector((math.cos(a) * r, math.sin(a) * r, 0))
                      for a in (k / sides * math.tau + t * 1.8 * twist for k in range(sides))])
    b.loft(key, rings)


def flame(b, center, size):
    c = Vector(center)
    foot = c + Vector((0, 0, -size * 0.6))
    tongue(b, "lueur", foot, size * 1.85, size * 0.52, 0.6, size * 0.16, 7)
    tongue(b, "lueur", foot + Vector((size * 0.4, 0.05, 0.02)), size * 1.2, size * 0.25, 2.4, size * 0.28)
    tongue(b, "lueur", foot + Vector((-size * 0.38, -0.05, 0)), size * 1.0, size * 0.23, 4.1, -size * 0.25)
    tongue(b, "lueur", foot + Vector((0.02, -size * 0.38, 0)), size * 0.75, size * 0.17, 1.3, size * 0.05)
    b.ball("orne", c + Vector((0, 0, -size * 0.5)), size * 0.36, 2)
    for k in range(6):
        a = k / 6 * math.tau
        b.crystal("lueur", c + Vector((math.cos(a) * size * 0.33, math.sin(a) * size * 0.33, -size * 0.45)),
                  size * 0.07, size * 0.2, 4)


def candle(b, z, cluster):
    b.cyl("metal", (0, 0, z - 0.1), (0, 0, z + 0.06), 0.45, 0.55, 12)
    b.torus("orne", (0, 0, z + 0.06), 0.55, 0.05, normal=(0, 0, 1), seg=16, sides=5)
    for k in range(8):
        a = k / 8 * math.tau
        b.spike("orne", (math.cos(a) * 0.55, math.sin(a) * 0.55, z + 0.06),
                (math.cos(a) * 0.66, math.sin(a) * 0.66, z + 0.28), 0.05)
    spots = [(0, 0, 0.8)] + ([(0.33, 0, 0.5), (-0.33, 0, 0.35)] if cluster else [])
    for x, y, h in spots:
        b.cyl("tranchant", (x, y, z), (x, y, z + h), 0.13, 0.12, 10)
        b.torus("tranchant", (x, y, z + h), 0.11, 0.035, normal=(0, 0, 1), seg=10, sides=4)
        for k in range(3):  # coulures de cire
            a = k * 2.2 + x * 7 - 1.2
            p = Vector((x + math.cos(a) * 0.125, y + math.sin(a) * 0.125, z + h))
            drop = h * (0.25 + 0.18 * k)
            b.sweep("tranchant", [p, p - Vector((0, 0, drop))], [0.025, 0.038], 5)
            b.ball("tranchant", p - Vector((0, 0, drop)), 0.04, 1)
        tongue(b, "lueur", (x, y, z + h + 0.03), 0.46, 0.11, x * 5 + 1, 0.04)


FIRE_SHAPES = ["brasero", "griffe", "torche", "anneau", "magma", "serpent", "chandelle", "cornes"]
FIRE_WORDS = [
    (("brasero", "pyre", "fournaise"), "brasero"), (("griffe",), "griffe"), (("flambeau", "torchere"), "torche"),
    (("halo", "lune", "aurore"), "anneau"), (("magma", "volcan", "argile"), "magma"),
    (("vipere", "salamandre"), "serpent"), (("chandelle",), "chandelle"), (("tisonnier", "sceptre"), "cornes"),
]


def batons_feu(b):
    s = b.s
    top = 2.35 * s.length
    w = s.width
    staff_base(b, top, s.shape in ("serpent", "magma"))
    z = top
    if s.shape == "brasero":
        b.cyl("metal", (0, 0, z), (0, 0, z + 0.32), 0.18, 0.55 * w, 9)
        b.torus("orne", (0, 0, z + 0.34), 0.55 * w, 0.07, normal=(0, 0, 1), seg=16, sides=5)
        for k in range(8):
            a = k / 8 * math.tau
            d = Vector((math.cos(a), math.sin(a), 0))
            b.spike("metal", d * 0.55 * w + Vector((0, 0, z + 0.36)), d * 0.66 * w + Vector((0, 0, z + 0.68)), 0.07)
            b.rivet(d * 0.42 * w + Vector((0, 0, z + 0.2)), d, 0.05)
        flame(b, (0, 0, z + 0.85), 0.55 * w)
    elif s.shape == "griffe":
        prongs(b, z, 0.55 * w, 1.15)
        b.ball("lueur", (0, 0, z + 0.62), 0.36 * w, 2)
    elif s.shape == "torche":
        b.cyl("cuir", (0, 0, z), (0, 0, z + 0.55), 0.2, 0.34 * w, 8)
        for h in (0.1, 0.4):
            b.torus("metal", (0, 0, z + h), 0.22 + h * 0.22, 0.05, normal=(0, 0, 1), seg=10, sides=4)
        flame(b, (0, 0, z + 1.0), 0.58 * w)
    elif s.shape == "anneau":
        c = (0, 0, z + 0.72)
        b.torus("orne", c, 0.7 * w, 0.1, seg=22, sides=6)
        b.torus("metal", c, 0.53 * w, 0.035, seg=20, sides=4)
        for k in range(12):
            a = k / 12 * math.tau
            b.rivet((math.cos(a) * 0.7 * w, -0.1, c[2] + math.sin(a) * 0.7 * w), (0, -1, 0), 0.04)
        for k in range(7):
            a = -0.5 + k / 6 * (math.pi + 1.0)
            d = Vector((math.cos(a), 0, math.sin(a)))
            b.spike("lueur", Vector(c) + d * 0.76 * w, Vector(c) + d * (1.18 if k % 2 == 0 else 1.0) * w, 0.11)
        flame(b, c, 0.34)
    elif s.shape == "magma":
        prongs(b, z, 0.4, 0.55, 3, "bois")
        b.rock("metal", (0, 0, z + 0.72), 0.45 * w, s.index)
        for k in range(7):
            d = Vector((s.rng.gauss(0, 1), s.rng.gauss(0, 1), s.rng.gauss(0, 1))).normalized()
            b.crystal("lueur", Vector((0, 0, z + 0.72)) + d * 0.43 * w, 0.14, 0.34, 5, d * 0.15)
    elif s.shape == "serpent":
        pts = []
        for i in range(25):
            t = i / 24
            a = t * math.tau * 2
            r = 0.24 + 0.12 * t
            pts.append((math.cos(a) * r, math.sin(a) * r, z - 1.1 + 1.85 * t))
        pts.append((0.5, -0.15, z + 1.05))
        b.sweep("orne", pts, [0.05 + 0.07 * min(1, i / 10) for i in range(26)], 5)
        b.rock("orne", (0.55, -0.17, z + 1.08), 0.17, 2)
        flame(b, (-0.05, 0, z + 1.2), 0.42)
    elif s.shape == "chandelle":
        candle(b, z + 0.1, True)
    else:  # cornes
        for sx in (-1, 1):
            b.sweep("metal", [(0, 0, z), (sx * 0.55 * w, 0, z + 0.25), (sx * 0.72 * w, 0, z + 0.85),
                              (sx * 0.35 * w, 0, z + 1.45)], [0.16, 0.14, 0.1, 0.0], 8)
            for px, pz, r, ax, az in ((0.3, 0.14, 0.155, 1, 0.5), (0.62, 0.45, 0.13, 0.5, 1), (0.69, 0.95, 0.1, -0.2, 1)):
                b.torus("orne", (sx * px * w, 0, z + pz), r, 0.032, normal=(sx * ax, 0, az), seg=10, sides=4)
        flame(b, (0, 0, z + 0.78), 0.45)
    if s.gem:
        b.ball("lueur", (0, -0.2, top - 0.4), 0.11, 1)


FROST_SHAPES = ["amas", "eclat", "couronne", "griffe", "flocon", "cloche", "stalactite", "reliquaire"]
FROST_WORDS = [
    (("couronne",), "couronne"), (("griffe",), "griffe"), (("cloche",), "cloche"), (("reliquaire", "tombe", "sepulture"), "reliquaire"),
    (("stalactite", "aiguille", "pointe"), "stalactite"), (("neige", "frimas", "rime", "polaire"), "flocon"),
    (("cristal", "congere", "fracas"), "amas"), (("eclat", "glace", "verglas", "brise"), "eclat"),
]


def batons_givre(b):
    s = b.s
    top = 2.35 * s.length
    w = s.width
    staff_base(b, top)
    z = top
    if s.shape == "amas":
        b.crystal("lueur", (0, 0, z + 0.65), 0.32 * w, 1.7, 6)
        for x, y, h, lx in ((0.32, 0, 0.95, 0.5), (-0.34, 0.05, 0.8, -0.45), (0.05, -0.3, 0.7, 0.1), (-0.05, 0.3, 0.6, -0.1)):
            b.crystal("tranchant", (x * w, y, z + 0.38), 0.18, h, 5, (lx, y, 0))
    elif s.shape == "eclat":
        prongs(b, z, 0.34, 0.65, 3)
        b.crystal("lueur", (0, 0, z + 0.9), 0.3 * w, 2.1, 5)
        b.torus("orne", (0, 0, z + 0.75), 0.55 * w, 0.045, normal=(0.35, 0, 1), seg=14, sides=4)
    elif s.shape == "couronne":
        b.cyl("metal", (0, 0, z), (0, 0, z + 0.3), 0.2, 0.52 * w, 12)
        b.torus("orne", (0, 0, z + 0.3), 0.52 * w, 0.055, normal=(0, 0, 1), seg=18, sides=5)
        for k in range(7):
            a = k / 7 * math.tau + 0.65
            b.jewel((math.cos(a) * 0.4 * w, math.sin(a) * 0.4 * w, z + 0.16), 0.06,
                    (math.cos(a), math.sin(a), -0.3), claws=False)
        for k in range(7):
            a = k / 7 * math.tau + 0.2
            b.crystal("tranchant", (math.cos(a) * 0.45 * w, math.sin(a) * 0.45 * w, z + 0.55), 0.13,
                      0.75 + 0.25 * (k % 2), 4, (math.cos(a) * 0.22, math.sin(a) * 0.22, 0))
        b.ball("lueur", (0, 0, z + 0.72), 0.28, 1)
    elif s.shape == "griffe":
        prongs(b, z, 0.58 * w, 1.2, 4, "tranchant")
        b.ball("lueur", (0, 0, z + 0.65), 0.37 * w, 1)
    elif s.shape == "flocon":
        c = Vector((0, 0, z + 0.82))
        b.cyl("metal", (0, 0, z), c, 0.09, 0.09)
        for k in range(6):
            a = k / 6 * math.tau + math.pi / 2
            d = Vector((math.cos(a), 0, math.sin(a)))
            side = Vector((-d.z, 0, d.x))
            b.cyl("tranchant", c, c + d * 0.82 * w, 0.075, 0.04, 5)
            for sg in (-1, 1):
                b.cyl("tranchant", c + d * 0.45 * w, c + (d * 0.68 + side * sg * 0.26) * w, 0.05, 0.02, 4)
            b.crystal("lueur", c + d * 0.86 * w, 0.09, 0.22, 4)
            for sg in (-1, 1):
                b.cyl("tranchant", c + d * 0.25 * w, c + (d * 0.4 + side * sg * 0.17) * w, 0.04, 0.015, 4)
        b.torus("orne", c, 0.34 * w, 0.035, seg=18, sides=4)
        b.crystal("lueur", c, 0.25, 0.55)
    elif s.shape == "cloche":
        b.sweep("metal", [(0, 0, z), (0, 0, z + 1.1), (0.4, 0, z + 1.42), (0.8, 0, z + 1.12)], [0.13, 0.11, 0.09, 0.07])
        x = 0.8
        b.cyl("orne", (x, 0, z + 1.0), (x, 0, z + 0.72), 0.12, 0.28, 9)
        b.cyl("orne", (x, 0, z + 0.72), (x, 0, z + 0.45), 0.28, 0.4 * w, 9)
        for h, r in ((1.0, 0.13), (0.72, 0.29), (0.46, 0.4 * w)):
            b.torus("tranchant", (x, 0, z + h), r, 0.035, normal=(0, 0, 1), seg=14, sides=5)
        b.crystal("lueur", (x, 0, z + 0.3), 0.13, 0.4)
        b.crystal("tranchant", (0, 0, z + 1.55), 0.16, 0.6)
    elif s.shape == "stalactite":
        b.cube("metal", (0, 0, z + 0.08), (1.3 * w, 0.22, 0.18))
        b.crystal("lueur", (0, 0, z + 0.85), 0.2, 2.0, 5)
        for x, h in ((-0.58, 0.75), (0.58, 0.75)):
            b.crystal("tranchant", (x * w, 0, z + 0.45), 0.13, h + 0.35, 5)
            b.spike("tranchant", (x * w, 0, z), (x * w, 0, z - 0.65), 0.1)
    else:  # reliquaire
        b.cube("metal", (0, 0, z + 0.08), (0.7 * w, 0.7 * w, 0.16))
        b.cube("metal", (0, 0, z + 1.16), (0.7 * w, 0.7 * w, 0.16))
        for sx in (-1, 1):
            for sy in (-1, 1):
                b.cyl("orne", (sx * 0.28 * w, sy * 0.28 * w, z + 0.1), (sx * 0.28 * w, sy * 0.28 * w, z + 1.14), 0.055, 0.055, 5)
        b.crystal("lueur", (0, 0, z + 0.58), 0.22, 0.9)
        b.spike("tranchant", (0, 0, z + 1.2), (0, 0, z + 1.85), 0.33)
    if s.gem:
        for k in range(3):
            a = k * 2.1
            b.crystal("lueur", (math.cos(a) * 0.17, math.sin(a) * 0.17, top - 0.55), 0.08, 0.42, 4)


LIGHT_SHAPES = ["soleil", "croix", "aureole", "lanterne", "etoile", "ailes", "ostensoir", "cierge"]
LIGHT_WORDS = [
    (("solaire", "ostensoir"), "ostensoir"), (("croix",), "croix"), (("aureole", "halo"), "aureole"),
    (("lanterne", "phare", "tocsin"), "lanterne"), (("etoile",), "etoile"), (("ange", "veilleur", "voix"), "ailes"),
    (("cierge", "flamme", "brulee"), "cierge"), (("aube", "aurore", "matin", "rayon"), "soleil"),
]


def batons_lumiere(b):
    s = b.s
    top = 2.4 * s.length
    w = s.width
    staff_base(b, top)
    z = top
    c = Vector((0, 0, z + 0.85))
    if s.shape in ("soleil", "ostensoir"):
        full = s.shape == "ostensoir"
        b.cyl("orne", (0, 0, z), (0, 0, z + 0.3), 0.14, 0.1)
        b.torus("orne", c, 0.5 * w, 0.1, seg=22, sides=6)
        b.torus("tranchant", c, 0.36 * w, 0.035, seg=18, sides=4)
        b.ball("lueur", c, 0.3 * w, 2)
        for k in range(8):
            a = k / 8 * math.tau + math.pi / 8 + math.pi / 2
            b.rivet((c.x + math.cos(a) * 0.5 * w, -0.1, c.z + math.sin(a) * 0.5 * w), (0, -1, 0), 0.05)
        n = 16 if full else 8
        for k in range(n):
            a = k / n * math.tau + math.pi / 2
            d = Vector((math.cos(a), 0, math.sin(a)))
            reach = (1.0 if k % 2 == 0 else 0.78) * w
            b.spike("orne" if k % 2 else "tranchant", c + d * 0.55 * w, c + d * reach, 0.11)
    elif s.shape == "croix":
        b.plate("orne", [(-0.14, z), (0.14, z), (0.14, z + 0.8), (0.65 * w, z + 0.72), (0.65 * w, z + 1.18),
                         (0.14, z + 1.1), (0.22, z + 1.75), (-0.22, z + 1.75), (-0.14, z + 1.1),
                         (-0.65 * w, z + 1.18), (-0.65 * w, z + 0.72), (-0.14, z + 0.8)], 0.17)
        for sy in (-1, 1):
            for x, h in ((0.52 * w, 0.95), (-0.52 * w, 0.95), (0, 1.58), (0, 0.38)):
                b.jewel((x, sy * 0.1, z + h), 0.07, (0, sy, 0), claws=False)
            b.filigree([(0, sy * 0.1, z + 0.05 + 0.6 * i / 10) for i in range(11)], (0, sy, 0), 0.07, 0.014)
        b.ball("lueur", (0, 0, z + 0.95), 0.2, 2)
        b.torus("tranchant", (0, 0, z + 0.95), 0.42, 0.045, seg=16, sides=4)
    elif s.shape == "aureole":
        prongs(b, z, 0.3, 0.55, 3, "orne")
        b.ball("lueur", (0, 0, z + 0.6), 0.28 * w, 2)
        b.torus("tranchant", (0, 0, z + 1.2), 0.62 * w, 0.075, normal=(0, 0.35, 1), seg=18, sides=5)
        b.torus("orne", (0, 0, z + 0.6), 0.55 * w, 0.045, seg=16, sides=4)
    elif s.shape == "lanterne":
        b.cyl("orne", (0, 0, z + 0.05), (0, 0, z + 0.2), 0.38, 0.38, 6)
        for k in range(6):
            a = k / 6 * math.tau
            x, y = math.cos(a) * 0.35 * w, math.sin(a) * 0.35 * w
            b.cyl("orne", (x, y, z + 0.18), (x, y, z + 1.05), 0.04, 0.04, 4)
        b.crystal("lueur", (0, 0, z + 0.58), 0.25, 0.75)
        b.cyl("orne", (0, 0, z + 1.02), (0, 0, z + 1.14), 0.46, 0.44, 6)
        b.spike("metal", (0, 0, z + 1.12), (0, 0, z + 1.62), 0.42, 6)
        for k in range(6):
            a = k / 6 * math.tau
            x, y = math.cos(a) * 0.46, math.sin(a) * 0.46
            b.spike("orne", (x, y, z + 1.1), (x * 1.22, y * 1.22, z + 1.38), 0.055)
            b.ball("tranchant", (x * 0.82, y * 0.82, z + 0.12), 0.055, 1)
        for h in (0.42, 0.82):
            b.torus("tranchant", (0, 0, z + h), 0.35 * w, 0.022, normal=(0, 0, 1), seg=12, sides=4)
        b.torus("orne", (0, 0, z + 1.7), 0.13, 0.035, seg=8, sides=4)
    elif s.shape == "etoile":
        outline = []
        for k in range(10):
            a = k / 10 * math.tau + math.pi / 2
            r = (0.85 if k % 2 == 0 else 0.34) * w
            outline.append((math.cos(a) * r, c.z + math.sin(a) * r))
        b.plate("tranchant", outline, 0.24, bevel=0.15)
        for y in (-0.14, 0.14):
            for k in range(0, 10, 2):
                x, h = outline[k]
                b.stroke("orne", (0, y, c.z), (x * 0.72, y, c.z + (h - c.z) * 0.72), 0.05)
            b.torus("orne", (0, y, c.z), 0.32 * w, 0.04, seg=16, sides=4)
        b.ball("lueur", c, 0.25, 2)
        b.cyl("orne", (0, 0, z), (0, 0, z + 0.4), 0.13, 0.09)
    elif s.shape == "ailes":
        for sx in (-1, 1):
            b.plate("tranchant", [(sx * 0.08, z + 0.05), (sx * 0.55 * w, z + 0.35), (sx * 1.0 * w, z + 1.5),
                                  (sx * 0.68 * w, z + 1.15), (sx * 0.68 * w, z + 0.9), (sx * 0.45 * w, z + 0.95),
                                  (sx * 0.42 * w, z + 0.62), (sx * 0.1, z + 0.45)], 0.11)
            b.sweep("orne", [(0, 0, z), (sx * 0.55 * w, 0, z + 0.35), (sx * 1.0 * w, 0, z + 1.5)], [0.1, 0.08, 0.0])
            for k in range(4):  # plumes en relief
                for y in (-0.07, 0.07):
                    b.sweep("metal", [(sx * (0.18 + k * 0.13) * w, y, z + 0.2 + k * 0.16),
                                      (sx * (0.45 + k * 0.14) * w, y, z + 0.62 + k * 0.2)], [0.045, 0.0], 4)
        b.crystal("lueur", (0, 0, z + 0.95), 0.27, 0.9)
    else:  # cierge
        b.torus("orne", (0, 0, z + 0.45), 0.55 * w, 0.055, seg=14, sides=4, arc=math.pi, along=(-1, 0, 0), normal=(0, -1, 0))
        candle(b, z + 0.1, True)
    if s.gem:
        for sx in (-1, 1):
            b.plate("cuir", [(sx * 0.1, top - 0.35), (sx * 0.38, top - 0.45), (sx * 0.34, top - 1.2),
                             (sx * 0.24, top - 1.05), (sx * 0.14, top - 1.18)], 0.05)


DAMNED_SHAPES = ["crane", "cornes", "cage", "stele", "faux", "ossements", "cierge", "oeil"]
DAMNED_WORDS = [
    (("crane", "charogne"), "crane"), (("stele", "sanctuaire", "liturgie"), "stele"),
    (("captive", "reliquaire", "ames"), "cage"), (("os", "ossuaire"), "ossements"),
    (("cierge", "brulure"), "cierge"), (("griffe", "demon", "chaos"), "cornes"),
    (("eclipse", "gouffre"), "oeil"), (("vent", "funebre", "pacte"), "faux"),
]


def skull(b, c, r):
    c = Vector(c)
    b.ball("tranchant", c, r, 2, 0.95)
    b.cube("tranchant", c + Vector((0, -r * 0.15, -r * 0.85)), (r * 1.0, r * 1.15, r * 0.6))
    for sx in (-1, 1):  # arcades, pommettes
        b.sweep("tranchant", [c + Vector((sx * r * 0.05, -r * 0.95, r * 0.2)),
                              c + Vector((sx * r * 0.42, -r * 0.98, r * 0.3)),
                              c + Vector((sx * r * 0.78, -r * 0.68, r * 0.12))], [r * 0.1, r * 0.12, r * 0.07], 5)
        b.sweep("tranchant", [c + Vector((sx * r * 0.7, -r * 0.65, -r * 0.35)),
                              c + Vector((sx * r * 0.45, -r * 0.8, -r * 0.62))], r * 0.13, 5)
    b.torus("orne", c + Vector((0, 0, r * 0.45)), r * 0.9, r * 0.08, normal=(0, 0, 1), seg=14, sides=4)
    b.jewel(c + Vector((0, -r * 0.88, r * 0.5)), r * 0.17, claws=False)
    for sx in (-1, 1):
        b.ball("cuir", c + Vector((sx * r * 0.38, -r * 0.84, -r * 0.06)), r * 0.29, 1)
        b.ball("lueur", c + Vector((sx * r * 0.38, -r * 1.06, -r * 0.06)), r * 0.13, 1)
    b.spike("cuir", c + Vector((0, -r * 0.93, -r * 0.35)), c + Vector((0, -r * 0.93, -r * 0.65)), r * 0.15, 3)
    for k in (-2, -1, 0, 1, 2):
        b.cube("cuir", c + Vector((k * r * 0.17, -r * 0.73, -r * 0.98)), (r * 0.05, r * 0.06, r * 0.3))


def batons_damnes(b):
    s = b.s
    top = 2.35 * s.length
    w = s.width
    staff_base(b, top, True)
    z = top
    if s.shape == "crane":
        skull(b, (0, 0, z + 0.6), 0.45 * w)
        for sx in (-1, 1):
            b.sweep("metal", [(sx * 0.3, 0, z + 0.85), (sx * 0.6, 0, z + 0.92), (sx * 0.78, 0, z + 1.07),
                              (sx * 0.84, 0, z + 1.35), (sx * 0.78, 0, z + 1.7)], [0.14, 0.13, 0.11, 0.07, 0.0], 8)
            b.torus("orne", (sx * 0.6, 0, z + 0.92), 0.135, 0.03, normal=(sx, 0, 0.45), seg=10, sides=4)
    elif s.shape == "cornes":
        for sx in (-1, 1):
            b.sweep("metal", [(0, 0, z), (sx * 0.7 * w, 0, z + 0.3), (sx * 0.82 * w, 0, z + 1.05),
                              (sx * 0.2, 0, z + 1.65)], [0.18, 0.15, 0.1, 0.0], 8)
            b.torus("orne", (sx * 0.7 * w, 0, z + 0.3), 0.16, 0.035, normal=(sx, 0, 0.9), seg=10, sides=4)
            for h in (0.5, 0.95):
                b.spike("orne", (sx * 0.75 * w, 0, z + h), (sx * 1.15 * w, 0, z + h + 0.15), 0.08)
        b.crystal("lueur", (0, 0, z + 0.78), 0.27, 0.85)
    elif s.shape == "cage":
        b.ball("lueur", (0, 0, z + 0.72), 0.34 * w, 1)
        for k in range(5):
            a = k / 5 * math.tau
            d = Vector((math.cos(a), math.sin(a), 0))
            b.sweep("metal", [Vector((0, 0, z)), d * 0.56 * w + Vector((0, 0, z + 0.4)),
                              d * 0.56 * w + Vector((0, 0, z + 1.05)), Vector((0, 0, z + 1.45))],
                    [0.09, 0.06, 0.06, 0.08], 4)
        b.spike("metal", (0, 0, z + 1.4), (0, 0, z + 1.95), 0.13)
    elif s.shape == "stele":
        stone = [(-0.48 * w, z), (0.48 * w, z), (0.48 * w, z + 1.15), (0.28 * w, z + 1.45),
                 (0.04, z + 1.55), (-0.1, z + 1.3), (-0.48 * w, z + 1.2)]
        b.plate("metal", stone, 0.28, bevel=0.07)
        for y in (-0.13, 0.13):
            b.sweep("orne", [(x * 0.86, y, z + 0.75 + (h - z - 0.75) * 0.86) for x, h in stone + stone[:1]], 0.035, 4)
            for x, h in ((-0.3, 0.16), (0.3, 0.16), (-0.3, 1.02), (0.3, 1.02)):
                b.rivet((x * w, y, z + h), (0, 1 if y > 0 else -1, 0), 0.055)
        for y in (-0.17, 0.17):
            b.cube("lueur", (0, y, z + 0.7), (0.1, 0.04, 0.8))
            b.cube("lueur", (0, y, z + 0.9), (0.5, 0.04, 0.1))
            b.cube("lueur", (0.1, y, z + 0.5), (0.3, 0.04, 0.08), 0.6)
    elif s.shape == "faux":
        outer = [(-0.1, z + 0.75), (0.45, z + 1.3), (1.05 * w, z + 1.25), (1.45 * w, z + 0.75), (1.55 * w, z + 0.05)]
        inner = [(-0.05, z + 0.25), (0.45, z + 0.72), (0.9 * w, z + 0.72), (1.25 * w, z + 0.47), (1.55 * w, z + 0.05)]
        b.strip("tranchant", inner, outer, 0.17)
        b.sweep("orne", [(x, 0, h) for x, h in outer[:-1]], [0.13, 0.12, 0.1, 0.06])
        skull(b, (-0.05, 0, z + 0.55), 0.27)
    elif s.shape == "ossements":
        skull(b, (0, 0, z + 1.05), 0.3 * w)
        for k, (sx, h) in enumerate(((-1, 0.55), (1, 0.55), (-1, 0.15), (1, 0.15))):
            b.sweep("tranchant", [(0, 0, z + h), (sx * 0.52 * w, 0, z + h + 0.12), (sx * 0.68 * w, 0, z + h + 0.55)],
                    [0.11, 0.08, 0.0], 5)
        for sx in (-1, 1):
            b.cyl("tranchant", (sx * 0.5, 0, z - 0.25), (sx * 0.42, 0, z - 0.85), 0.05, 0.05, 5)
            b.sweep("cuir", [(sx * 0.5, 0, z + 0.6), (sx * 0.5, 0, z - 0.25)], 0.02, 4)
    elif s.shape == "cierge":
        prongs(b, z - 0.1, 0.5, 0.6, 4, "orne", False)
        candle(b, z + 0.15, True)
    else:  # oeil
        c = Vector((0, 0, z + 0.85))
        b.torus("metal", c, 0.65 * w, 0.14, seg=16, sides=5, arc=math.tau * 0.8, along=(0.6, 0, 0.8), normal=(0, 1, 0))
        b.ball("lueur", c, 0.32 * w, 2)
        b.crystal("cuir", c + Vector((0, -0.3 * w, 0)), 0.09, 0.42, 4)
        for k in range(5):
            a = math.pi + k * 0.5 - 1.0
            d = Vector((math.cos(a), 0, math.sin(a)))
            b.spike("orne", c + d * 0.72 * w, c + d * 1.12 * w, 0.1)
        b.cyl("metal", (0, 0, z), (0, 0, z + 0.2), 0.14, 0.12)
    if s.gem:
        b.torus("orne", (0.26, 0, top - 0.55), 0.16, 0.035, seg=8, sides=4)
        b.crystal("lueur", (0.28, 0, top - 0.92), 0.09, 0.34, 4)


# ---------------------------------------------------------------- masses et fléaux


MACE_SHAPES = ["ailettes", "boule", "marteau", "pilon", "pointes", "cloche", "pierre", "gong"]
MACE_WORDS = [
    (("cloche", "tocsin"), "cloche"), (("gong", "echo", "concorde"), "gong"), (("tombale", "tombes"), "tombale"),
    (("marteau", "maillet", "forgeron"), "marteau"), (("pilon", "massif", "chute"), "pilon"),
    (("pierre", "carrieres", "ermite"), "pierre"), (("boulet", "crane"), "boule"),
    (("brise", "ecraseur", "fleau"), "pointes"), (("sainte", "justice", "verdict", "ciel"), "ailettes"),
]


def spiked_ball(b, c, r, count_ring=6, length=0.34):
    c = Vector(c)
    b.ball("metal", c, r, 2)
    dirs = [Vector((0, 0, 1)), Vector((0, 0, -1))]
    for k in range(count_ring):
        a = k / count_ring * math.tau
        dirs.append(Vector((math.cos(a), math.sin(a), 0)))
    for k in range(4):
        a = k / 4 * math.tau
        for h in (0.75, -0.75):
            dirs.append(Vector((math.cos(a) * 0.7, math.sin(a) * 0.7, h)).normalized())
    for d in dirs:
        b.spike("tranchant", c + d * r * 0.85, c + d * (r + length), r * 0.24)
    if r > 0.3:
        for d in dirs:
            b.torus("orne", c + d * r * 1.0, r * 0.24, r * 0.06, normal=d, seg=6, sides=3)


def masses(b):
    s = b.s
    top = 2.25 * s.length
    w = s.width
    b.cyl("bois", (0, 0, -0.75), (0, 0, top), 0.13, 0.13, 10)
    b.grip(-0.6, 0.55, 0.16)
    b.pommel(-0.75, 0.2)
    for i in range(s.rings):
        b.collar(top - 0.2 - i * 0.24, 0.19, 0.12)
    b.collar(0.72, 0.17, 0.12)
    b.helix("orne", 0.85, top - 0.8, 0.14, 0.14, 2.0, 0.018)
    if s.tier >= 1:
        b.helix("orne", 0.85, top - 0.8, 0.14, 0.14, -2.0, 0.018)
    for k in range(4):  # attelles
        a = k / 4 * math.tau - math.pi / 2
        d = Vector((math.cos(a), math.sin(a), 0))
        b.sweep("metal", [d * 0.14 + Vector((0, 0, top - 0.75)), d * 0.17 + Vector((0, 0, top))], [0.02, 0.055], 4)
        b.rivet(d * 0.185 + Vector((0, 0, top - 0.12)), d, 0.035)
    z = top + 0.3
    if s.shape == "ailettes":
        b.cyl("metal", (0, 0, top - 0.1), (0, 0, z + 0.6), 0.24, 0.2, 8)
        for k in range(6):
            a = k / 6 * math.tau
            d = Vector((math.cos(a), math.sin(a), 0))
            side = Vector((-d.y, d.x, 0)) * 0.06
            pts = [(0.18, -0.4), (0.62 * w, -0.08), (0.68 * w, 0.25), (0.18, 0.58)]
            b.loft("metal", [[d * r + side * sg * 0.75 + Vector((0, 0, z + h)) for r, h in pts] for sg in (-1, 1)])
            edge = [d * (r + (0.025 if r > 0.2 else 0)) + Vector((0, 0, z + h)) for r, h in pts]
            b.sweep("tranchant", edge, [0.045, 0.06, 0.06, 0.045], 4)
            b.spike("tranchant", edge[2], edge[2] + d * 0.17 + Vector((0, 0, 0.13)), 0.065)
            for sg in (-1, 1):
                b.rivet(d * 0.4 + side * sg + Vector((0, 0, z + 0.1)), side * sg, 0.05, "orne")
        b.spike("orne", (0, 0, z + 0.55), (0, 0, z + 1.1), 0.17, 6)
    elif s.shape == "boule":
        b.cyl("orne", (0, 0, top - 0.1), (0, 0, top + 0.1), 0.18, 0.28, 8)
        b.ball("metal", (0, 0, z + 0.3), 0.55 * w, 2)
        b.torus("orne", (0, 0, z + 0.3), 0.56 * w, 0.065, normal=(0, 0, 1), seg=16, sides=4)
        b.torus("orne", (0, 0, z + 0.3), 0.56 * w, 0.065, normal=(0, 1, 0), seg=16, sides=4)
        b.crystal("lueur", (0, 0, z + 0.3 + 0.65 * w), 0.13, 0.4)
        c = Vector((0, 0, z + 0.3))
        for k in range(8):
            a = k / 8 * math.tau
            d = Vector((math.cos(a), math.sin(a), 0))
            b.rivet(c + d * 0.61 * w, d, 0.065)
        for dx in (-0.38, 0.38):
            for dz in (-0.38, 0.38):
                d = Vector((dx, -0.84, dz)).normalized()
                b.jewel(c + d * 0.54 * w, 0.09, d, claws=False)
        for k in range(4):
            a = k / 4 * math.tau + math.pi / 4
            d = Vector((math.cos(a), math.sin(a), 0))
            b.spike("orne", d * 0.12 + Vector((0, 0, c.z + 0.52 * w)), d * 0.3 + Vector((0, 0, c.z + 0.82 * w)), 0.07)
    elif s.shape == "marteau":
        c = z + 0.15
        b.cube("metal", (0, 0, c), (1.35 * w, 0.66, 0.74))
        for sx in (-1, 1):
            b.cube("tranchant", (sx * 0.76 * w, 0, c), (0.2, 0.78, 0.86))
        b.cube("orne", (0, 0, c), (0.3, 0.72, 0.8))
        b.spike("tranchant", (0, 0, c + 0.35), (0, 0, c + 0.82), 0.16)
        for sy in (-1, 1):
            b.jewel((0, sy * 0.39, c), 0.13, (0, sy, 0))
            for sx in (-1, 1):
                for dz in (-0.27, 0.27):
                    b.rivet((sx * 0.76 * w, sy * 0.39, c + dz), (0, sy, 0), 0.055, "orne")
                b.filigree([(sx * (0.22 + 0.38 * w * i / 10), sy * 0.34, c) for i in range(11)], (0, sy, 0), 0.17, 0.018, 2.0)
                if s.tier >= 2:
                    b.rune((sx * 0.45 * w, sy * 0.36, c), 0.3)
        for sx in (-1, 1):
            b.spike("tranchant", (sx * 0.84 * w, 0, c), (sx * (0.84 * w + 0.22), 0, c), 0.27, 4)
    elif s.shape == "pilon":
        b.cyl("metal", (0, 0, top - 0.1), (0, 0, z + 0.2), 0.24, 0.46 * w, 8)
        b.cyl("metal", (0, 0, z + 0.2), (0, 0, z + 1.0), 0.46 * w, 0.54 * w, 8)
        for h in (0.25, 0.9):
            b.cyl("orne", (0, 0, z + h), (0, 0, z + h + 0.14), 0.58 * w, 0.58 * w, 8)
        for k in range(8):
            a = (k + 0.5) / 8 * math.tau
            d = Vector((math.cos(a), math.sin(a), 0))
            b.spike("tranchant", d * 0.46 * w + Vector((0, 0, z + 0.64)), d * 0.72 * w + Vector((0, 0, z + 0.64)), 0.11, 6)
            b.torus("orne", d * 0.5 * w + Vector((0, 0, z + 0.64)), 0.13, 0.03, normal=d, seg=8, sides=4)
            for h in (0.32, 0.97):
                b.rivet(d * 0.58 * w + Vector((0, 0, z + h)), d, 0.05)
            b.cube("orne", d * 0.34 + Vector((0, 0, z + 1.04)), (0.12, 0.12, 0.14))
        b.spike("metal", (0, 0, z + 1.0), (0, 0, z + 1.35), 0.24, 8)
        b.jewel((0, -0.52 * w, z + 0.42), 0.1)
    elif s.shape == "pointes":
        b.cyl("orne", (0, 0, top - 0.1), (0, 0, top + 0.12), 0.18, 0.26, 8)
        spiked_ball(b, (0, 0, z + 0.32), 0.47 * w)
    elif s.shape == "cloche":
        b.cyl("metal", (0, 0, z + 1.0), (0, 0, z + 0.65), 0.22, 0.42 * w, 10)
        b.cyl("metal", (0, 0, z + 0.65), (0, 0, z - 0.05), 0.42 * w, 0.52 * w, 10)
        b.cyl("metal", (0, 0, z - 0.05), (0, 0, z - 0.25), 0.52 * w, 0.7 * w, 10)
        b.torus("tranchant", (0, 0, z - 0.25), 0.69 * w, 0.065, normal=(0, 0, 1), seg=12, sides=4)
        b.torus("orne", (0, 0, z + 0.45), 0.47 * w, 0.045, normal=(0, 0, 1), seg=12, sides=4)
        b.torus("orne", (0, 0, z + 1.16), 0.17, 0.065, seg=10, sides=4)
        b.torus("orne", (0, 0, z + 0.65), 0.43 * w, 0.045, normal=(0, 0, 1), seg=18, sides=5)
        b.torus("orne", (0, 0, z - 0.04), 0.54 * w, 0.045, normal=(0, 0, 1), seg=18, sides=5)
        for k in range(10):
            a = k / 10 * math.tau
            d = Vector((math.cos(a), math.sin(a), 0))
            b.rivet(d * 0.5 * w + Vector((0, 0, z + 0.2)), d, 0.055)
            if s.tier >= 2 and k % 2:
                b.rune(d * 0.55 * w + Vector((0, 0, z + 0.2)), 0.22, Vector((-d.y, d.x, 0)))
        b.jewel((0, -0.5 * w, z + 0.22), 0.13)
    elif s.shape == "pierre":
        b.rock("metal", (0, 0, z + 0.32), 0.62 * w, s.index + 3)
        for h, tilt in ((0.1, 0.25), (0.6, -0.2)):
            b.torus("cuir", (0, 0, z + h), 0.6 * w, 0.065, normal=(tilt, 0, 1), seg=12, sides=4)
        b.crystal("lueur", (0.52 * w, -0.2, z + 0.55), 0.13, 0.45, 5, (0.25, 0, 0))
        for k in range(9):
            a = k / 9 * math.tau
            d = Vector((math.cos(a), math.sin(a), 0.25 * math.sin(k * 2.4))).normalized()
            b.rivet(Vector((0, 0, z + 0.34)) + d * 0.64 * w, d, 0.07)
        b.crystal("lueur", (-0.5 * w, -0.28, z + 0.15), 0.09, 0.32, 5, (-0.2, 0, 0))
        for k in range(3):
            b.rune((-0.17 + k * 0.17, -0.65 * w, z + 0.36), 0.2, key="lueur" if s.tier >= 2 else "tranchant")
    elif s.shape == "gong":
        c = Vector((0, 0, z + 0.45))
        b.cyl("metal", c - Vector((0, 0.16, 0)), c + Vector((0, 0.16, 0)), 0.76 * w, 0.76 * w, 14)
        b.torus("orne", c, 0.76 * w, 0.11, seg=16, sides=5)
        for y in (-0.2, 0.2):
            b.ball("tranchant", c + Vector((0, y, 0)), 0.24, 2)
            b.torus("orne", c + Vector((0, y * 0.9, 0)), 0.46 * w, 0.035, seg=14, sides=4)
            for k in range(10):
                a = k / 10 * math.tau
                d = Vector((math.cos(a), 0, math.sin(a)))
                b.rivet(c + d * 0.62 * w + Vector((0, y * 0.85, 0)), (0, y, 0), 0.055)
                if s.tier >= 2 and k % 2 == 0:
                    b.rune(c + d * 0.34 * w + Vector((0, y * 0.88, 0)), 0.13, d.cross(Vector((0, 1, 0))), d)
    else:  # tombale
        b.plate("metal", [(-0.52 * w, z - 0.25), (0.52 * w, z - 0.25), (0.52 * w, z + 0.8), (0.34 * w, z + 1.08),
                          (0, z + 1.2), (-0.34 * w, z + 1.08), (-0.52 * w, z + 0.8)], 0.55, bevel=0.09)
        for y in (-0.31, 0.31):
            b.cube("lueur", (0, y, z + 0.5), (0.12, 0.05, 0.8))
            b.cube("lueur", (0, y, z + 0.66), (0.48, 0.05, 0.12))
            sy = 1 if y > 0 else -1
            rim = [(-0.42, -0.14), (0.42, -0.14), (0.42, 0.77), (0.27, 0.98), (0, 1.07), (-0.27, 0.98), (-0.42, 0.77),
                   (-0.42, -0.14)]
            b.sweep("orne", [(x * w, sy * 0.27, z + h) for x, h in rim], 0.035, 4)
            for x, h in rim[:-1]:
                b.rivet((x * w * 0.85, sy * 0.27, z + 0.42 + (h - 0.42) * 0.86), (0, sy, 0), 0.05)


FLAIL_SHAPES = ["pointes", "boule", "triple", "crochet", "fouet", "encensoir", "scorpion", "ronce"]
FLAIL_WORDS = [
    (("scorpion",), "scorpion"), (("crochet", "griffe", "mors"), "crochet"),
    (("fouet", "serpent", "tresse", "sarment", "lierre"), "fouet"), (("ronce", "epine", "ferraille"), "ronce"),
    (("tocsin", "chapelet", "chant"), "encensoir"), (("vive", "traine"), "boule"), (("veuves", "liens", "harnais"), "triple"),
    (("noeud", "marionnette"), "triple"), (("penitent", "chaine"), "pointes"),
]


def bezier(p0, p1, p2, p3, t):
    u = 1 - t
    return p0 * u ** 3 + p1 * 3 * u * u * t + p2 * 3 * u * t * t + p3 * t ** 3


def chain(b, path, count, r, seg=10):
    pts = [bezier(*path, i / count) for i in range(count + 1)]
    for i in range(count):
        a, c = pts[i], pts[i + 1]
        tangent = (c - a).normalized()
        flat = Vector((0, 1, 0)) if i % 2 == 0 else tangent.cross(Vector((0, 1, 0))).normalized()
        step = (c - a).length
        b.torus("metal", (a + c) / 2, r, r * 0.36, normal=flat, along=tangent, seg=seg, sides=5,
                stretch=max(1.0, step * 0.68 / r))


def flail_path(end_x, end_z, start_z):
    return (Vector((0, 0, start_z)), Vector((0.05, 0, start_z + 0.9)),
            Vector((end_x * 0.9, 0, end_z + 0.9)), Vector((end_x, 0, end_z)))


def fleaux(b):
    s = b.s
    top = 1.35 * s.length
    w = s.width
    b.cyl("bois", (0, 0, -0.75), (0, 0, top), 0.15, 0.14, 10)
    b.collar(0.72, 0.18, 0.12)
    b.helix("orne", 0.82, top - 0.3, 0.158, 0.15, 1.5, 0.018)
    for sy in (-1, 1):
        b.jewel((0, sy * 0.19, top), 0.08, (0, sy, 0))
    b.grip(-0.6, 0.55, 0.17)
    b.pommel(-0.75, 0.2)
    b.cyl("orne", (0, 0, top - 0.15), (0, 0, top + 0.15), 0.21, 0.17, 8)
    for i in range(s.rings - 1):
        b.collar(top - 0.35 - i * 0.22, 0.2, 0.09)
    b.torus("metal", (0, 0, top + 0.26), 0.14, 0.05, seg=8, sides=4)
    start = top + 0.34
    if s.shape == "triple":
        for k, (ex, ez) in enumerate(((0.25, start + 1.5), (1.1, start + 0.75), (1.35, start - 0.25))):
            path = flail_path(ex, ez, start)
            chain(b, path, 5, 0.1, 7)
            b.torus("orne", path[3], 0.235 * w, 0.03, normal=(0, 1, 0), seg=10, sides=3)
            c = path[3]
            b.ball("metal", c, 0.23 * w, 1)
            for d in ((1, 0, 0), (-1, 0, 0), (0, 0, 1), (0, 0, -1), (0, 1, 0), (0, -1, 0)):
                b.spike("tranchant", c + Vector(d) * 0.17, c + Vector(d) * 0.42 * w, 0.07)
    elif s.shape in ("fouet", "ronce"):
        path = (Vector((0, 0, start - 0.1)), Vector((-0.1, 0, start + 2.1)),
                Vector((1.9, 0, start + 1.5)), Vector((1.35, 0, start - 0.2)))
        pts = [bezier(*path, i / 16) for i in range(17)]
        if s.shape == "fouet":
            for i in range(15):
                r = (0.15 - 0.07 * i / 15) * w
                b.cyl("cuir" if i % 2 else "metal", pts[i], pts[i + 1], r * 1.15, r * 0.65, 6)
            tangent = (pts[16] - pts[14]).normalized()
            b.spike("tranchant", pts[15], pts[15] + tangent * 0.6, 0.17)
        else:
            b.sweep("bois", pts, [0.1 - 0.045 * i / 16 for i in range(17)], 5)
            for i in range(2, 17):
                tangent = (pts[min(i + 1, 16)] - pts[i - 1]).normalized()
                normal = Vector((-tangent.z, 0, tangent.x)) * (1 if i % 2 else -1)
                b.spike("tranchant", pts[i], pts[i] + normal * 0.34 + tangent * 0.1, 0.085)
            spiked_ball(b, pts[16], 0.17, 4, 0.2)
    else:
        path = flail_path(1.2, start + 0.55, start)
        c = path[3] + Vector((0.05, 0, -0.25))
        if s.shape == "scorpion":
            pts = [bezier(*flail_path(1.15, start + 0.9, start), i / 9) for i in range(10)]
            b.sweep("cuir", pts, 0.09, 5)
            for i, p in enumerate(pts[1:]):
                b.ball("metal", p, (0.17 + 0.012 * i) * w, 1)
            e = pts[-1]
            b.ball("orne", e + Vector((0.12, 0, -0.28)), 0.31 * w, 2)
            b.sweep("tranchant", [e + Vector((0.2, 0, -0.45)), e + Vector((0.18, 0, -0.85)),
                                  e + Vector((-0.2, 0, -1.02))], [0.17, 0.1, 0.0], 5)
            b.ball("lueur", e + Vector((0.12, -0.29, -0.28)), 0.09, 1)
        else:
            chain(b, path, 8, 0.12)
            if s.shape == "pointes":
                spiked_ball(b, c, 0.4 * w, 6, 0.3)
            elif s.shape == "boule":
                b.ball("metal", c, 0.47 * w, 2)
                for n in ((0, 0, 1), (0.8, 0, 0.6)):
                    b.torus("orne", c, 0.48 * w, 0.055, normal=n, seg=14, sides=4)
                b.ball("lueur", c + Vector((0, -0.47 * w, 0)), 0.11, 1)
            elif s.shape == "crochet":
                b.ball("orne", c + Vector((0, 0, 0.12)), 0.21, 1)
                for sx in (-1, 1):
                    outer = [c + Vector((sx * x * w, 0, h)) for x, h in ((0, 0), (0.52, -0.12), (0.66, -0.6), (0.35, -0.95))]
                    b.sweep("tranchant", outer, [0.16, 0.13, 0.09, 0.0], 5)
                b.spike("metal", c, c + Vector((0, 0, -0.7)), 0.15)
            else:  # encensoir
                b.cyl("orne", c + Vector((0, 0, 0.3)), c + Vector((0, 0, 0.05)), 0.12, 0.42 * w, 8)
                for k in range(8):
                    a = k / 8 * math.tau
                    d = Vector((math.cos(a) * 0.4 * w, math.sin(a) * 0.4 * w, 0))
                    b.cyl("orne", c + d + Vector((0, 0, 0.07)), c + d + Vector((0, 0, -0.4)), 0.045, 0.045, 4)
                b.ball("lueur", c + Vector((0, 0, -0.17)), 0.27 * w, 1)
                b.cyl("metal", c + Vector((0, 0, -0.4)), c + Vector((0, 0, -0.65)), 0.43 * w, 0.18, 8)
                b.spike("tranchant", c + Vector((0, 0, -0.65)), c + Vector((0, 0, -1.0)), 0.13)
    if s.tier >= 2:
        for k in range(2):
            b.rune((0, -0.17, top - 0.5 - k * 0.24), 0.18)


CATEGORIES = {
    "epees": (epees, SWORD_SHAPES, SWORD_WORDS),
    "haches": (haches, AXE_SHAPES, AXE_WORDS),
    "lances": (lances, SPEAR_SHAPES, SPEAR_WORDS),
    "dagues": (dagues, DAGGER_SHAPES, DAGGER_WORDS),
    "arcs": (arcs, BOW_SHAPES, BOW_WORDS),
    "arbaletes": (arbaletes, XBOW_SHAPES, XBOW_WORDS),
    "batons_feu": (batons_feu, FIRE_SHAPES, FIRE_WORDS),
    "batons_givre": (batons_givre, FROST_SHAPES, FROST_WORDS),
    "batons_lumiere": (batons_lumiere, LIGHT_SHAPES, LIGHT_WORDS),
    "batons_damnes": (batons_damnes, DAMNED_SHAPES, DAMNED_WORDS),
    "masses": (masses, MACE_SHAPES, MACE_WORDS),
    "fleaux": (fleaux, FLAIL_SHAPES, FLAIL_WORDS),
}

# ---------------------------------------------------------------- effets flottants (épique, légendaire)

# (centre z, rayon) de la tête de l'arme, autour de laquelle les éléments flottent.
FOCUS = {
    "epees": lambda s: (0.66 + 3.15 * s.length * 0.42, 0.78),
    "haches": lambda s: ((2.2 if s.shape == "hachette" else 3.05) * s.length - 0.2, 1.5),
    "lances": lambda s: (3.9 * s.length + 0.95, 0.95),
    "dagues": lambda s: (0.48 + 1.35 * s.length * 0.55, 0.68),
    "arcs": lambda s: (0.0, 0.9),
    "arbaletes": lambda s: (1.95 * s.length - 0.1, 1.75),
    "batons_feu": lambda s: (2.35 * s.length + 0.8, 1.2),
    "batons_givre": lambda s: (2.35 * s.length + 0.85, 1.2),
    "batons_lumiere": lambda s: (2.4 * s.length + 0.9, 1.25),
    "batons_damnes": lambda s: (2.35 * s.length + 0.85, 1.2),
    "masses": lambda s: (2.25 * s.length + 0.65, 1.1),
    "fleaux": lambda s: (1.35 * s.length + 0.75, 1.55),
}
ELEMENT_BY_CATEGORY = {"batons_feu": "feu", "batons_givre": "givre", "batons_lumiere": "lumiere",
                       "batons_damnes": "ombre"}
ELEMENT_BY_PALETTE = {"braise": "feu", "sang": "ombre", "noir": "ombre", "os": "ombre", "givre": "givre",
                      "brume": "givre", "azur": "foudre", "acier": "foudre", "or": "lumiere", "argent": "lumiere",
                      "foret": "nature", "pierre": "nature", "bronze": "feu", "fer": "feu", "cendre": "ombre"}


def mote(b, p, size, element, angle):
    """Un élément flottant selon la nature de l'arme."""
    p = Vector(p)
    out = Vector((math.cos(angle), 0, math.sin(angle)))
    across = Vector((-out.z, 0, out.x))
    if element == "feu":
        tongue(b, "lueur", p - Vector((0, 0, size)), size * 2.7, size * 0.65, angle * 2, out.x * size)
        b.crystal("lueur", p + Vector((out.x * size, 0, size * 1.9)), size * 0.22, size * 0.6, 4)
    elif element == "givre":
        b.crystal("lueur", p, size * 0.55, size * 2.4, 6, out * size * 0.8)
        for sg in (-1, 1):
            b.crystal("tranchant", p + across * sg * size * 0.75, size * 0.25, size * 1.1, 5, across * sg * size * 0.5)
    elif element == "foudre":
        zig = [(-0.2, 1.6), (0.55, 0.45), (-0.2, 0.1), (0.35, -1.6)]
        b.sweep("lueur", [p + Vector((x * size, 0, h * size)) for x, h in zig],
                [0.0, size * 0.34, size * 0.3, 0.0], 4)
    elif element == "lumiere":
        for d, length in (((0, 0, 1), 2.0), ((0, 0, -1), 2.0), ((1, 0, 0), 1.15), ((-1, 0, 0), 1.15)):
            b.spike("lueur", p, p + Vector(d) * size * length, size * 0.36, 4)
    elif element == "nature":
        b.loft("lueur", [[p - across * size * 1.5],
                         [p + out * size * 0.65, p + Vector((0, size * 0.16, 0)),
                          p - out * size * 0.65, p - Vector((0, size * 0.16, 0))],
                         [p + across * size * 1.5]])
        b.stroke("tranchant", p - across * size, p + across * size, size * 0.14, size * 0.42)
    else:  # ombre : éclat et volute
        b.crystal("lueur", p, size * 0.5, size * 2.0, 4, out * size * 0.9)
        wisp = [p + Vector((math.sin(i / 7 * 5 + angle) * size * 0.7, math.cos(i / 7 * 5) * size * 0.4,
                            -size * (1.0 + i / 7 * 2.4))) for i in range(8)]
        b.sweep("lueur", wisp, [size * 0.24 * (1 - i / 7) for i in range(8)], 4)


def aura(b):
    s = b.s
    if s.tier < 2:
        return
    z, r = FOCUS[s.category](s)
    c = Vector((0.5 if s.category == "fleaux" else 0.0, 0, z))
    element = ELEMENT_BY_CATEGORY.get(s.category) or ELEMENT_BY_PALETTE[s.palette_name]
    legend = s.tier == 3
    count = 6 if legend else 4
    turn = s.rng.uniform(0.25, 0.8)
    for k in range(count):
        a = k / count * math.tau + turn
        d = 1.0 if k % 2 == 0 else 1.14
        p = c + Vector((math.cos(a) * r * d, math.sin(a * 2) * 0.22, math.sin(a) * r * d * 1.15))
        mote(b, p, (0.135 if legend else 0.11) * (1.0 if k % 2 == 0 else 0.75), element, a)
    # anneau incliné, coupé en arcs
    low = c - Vector((0, 0, r * (0.62 if legend else 0.45)))
    tilt = Vector((0.22 if s.index % 2 else -0.22, -0.38, 1)).normalized()
    u = tilt.orthogonal().normalized()
    v = tilt.cross(u)
    ring_r = min(0.9, r * 0.7)
    parts = 3 if legend else 2
    for k in range(parts):
        a = k / parts * math.tau + turn
        b.torus("lueur", low, ring_r, 0.032, normal=tilt, along=u * math.cos(a) + v * math.sin(a), seg=9, sides=4,
                arc=math.tau / parts * 0.72)
        e = a + math.tau / parts * 0.86
        b.crystal("lueur", low + (u * math.cos(e) + v * math.sin(e)) * ring_r, 0.06, 0.18, 4)
    if legend:  # halo brisé dans le plan de l'arme, derrière la tête
        back = c + Vector((0, 0.34, 0))
        halo = r * 0.8
        for k in range(4):
            a = k * math.pi / 2 + 0.28
            b.torus("lueur", back, halo, 0.026, normal=(0, 1, 0), along=(math.cos(a), 0, math.sin(a)), seg=7,
                    sides=4, arc=math.pi / 2 - 0.56)
            m = k * math.pi / 2
            d = Vector((math.cos(m), 0, math.sin(m)))
            b.spike("lueur", back + d * (halo - 0.08), back + d * (halo + 0.2), 0.07, 4)
            b.spike("lueur", back + d * (halo + 0.02), back + d * (halo - 0.22), 0.048, 4)


# ---------------------------------------------------------------- données, export, rendu


def load_weapons():
    """[Spec] : armes du catalogue Lua, puis armes nommées de l'annexe A."""
    with open(CATALOG, encoding="utf-8") as f:
        catalog = re.findall(r'id\s*=\s*"([a-z_0-9]+)",\s*category\s*=\s*"([a-z_]+)"', f.read())
    with open(ANNEX, encoding="utf-8") as f:
        annex = re.findall(r"^\|\s*([A-Z]{3})-(\d\d)\s*\|\s*([^|]+?)\s*\|", f.read(), re.M)
    specs = []
    for uid, category in catalog:
        _, shapes, words = CATEGORIES[category]
        number = int(uid.rsplit("_", 1)[1])
        specs.append(Spec(uid, category, LABELS[category] + " (départ)", number - 1, shapes, words, number == 1))
    for category, prefix in PREFIXES.items():
        _, shapes, words = CATEGORIES[category]
        rows = [(n, name) for p, n, name in annex if p == prefix]
        assert len(rows) == 26, f"{prefix}: {len(rows)} armes lues dans l'annexe A"
        for number, name in rows:
            specs.append(Spec(f"{prefix}-{number}", category, name, int(number) - 1, shapes, words))
    dedupe(specs)
    return specs


def tune_material(mat, key, rgb):
    bsdf = mat.node_tree.nodes["Principled BSDF"]
    if key == "gemme":
        bsdf.inputs["Metallic"].default_value = 0.35
        bsdf.inputs["Roughness"].default_value = 0.12
    elif key in ("metal", "tranchant"):
        bsdf.inputs["Metallic"].default_value = 0.55
        bsdf.inputs["Roughness"].default_value = 0.42 if key == "metal" else 0.3
    elif key == "lueur":
        bsdf.inputs["Emission Color"].default_value = bsdf.inputs["Base Color"].default_value
        bsdf.inputs["Emission Strength"].default_value = 1.15
        bsdf.inputs["Roughness"].default_value = 0.35


def model(spec):
    """Géométrie de l'arme, affinée au mieux dans le budget de triangles."""
    state = spec.rng.getstate()
    for lod in (1.0, 0.85, 0.72, 0.6, 0.5, 0.4):
        spec.rng.setstate(state)
        b = Arme(spec, lod)
        CATEGORIES[spec.category][0](b)
        if spec.category.startswith("batons_"):
            b.enlarge(b.head_mark, b.head_pivot, 1.18)
        aura(b)
        if b.triangles() <= MAX_TRIS or lod == 0.4:
            return b
        for bm, _ in b.groups.values():
            bm.free()


def build(spec):
    b = model(spec)
    for bm, _ in b.groups.values():
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    root, report = b.finish()
    for key, data in report.items():
        tune_material(bpy.data.materials[f"{spec.uid}_{key}"], key, data["rgb"])
    total = sum(v["tris"] for v in report.values())
    entry = {
        "nom": spec.name,
        "categorie": spec.category,
        "forme": spec.shape,
        "palette": spec.palette_name,
        "niveau": spec.level,
        "rarete": RARITIES[spec.tier],
        "effet": "lueur" in report,
        "triangles": total,
        "meshes": {f"{spec.uid}_{k}": {"triangles": v["tris"], "rgb": v["rgb"]} for k, v in report.items()},
    }
    return root, entry


def export_many(roots, path):
    """Un GLB par catégorie ; toutes les armes restent à l'origine (point de prise en main)."""
    bpy.ops.object.select_all(action="DESELECT")
    for root in roots:
        root.select_set(True)
        for child in root.children:
            child.select_set(True)
    bpy.context.view_layer.update()
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True)


def label(text, location, size, rgb, align="CENTER"):
    curve = bpy.data.curves.new("texte", "FONT")
    curve.body, curve.size, curve.align_x = text, size, align
    obj = bpy.data.objects.new("texte", curve)
    obj.location = location
    obj.rotation_euler = (math.radians(90), 0, 0)
    mat = material(f"texte_{rgb}", rgb)
    nodes = mat.node_tree.nodes["Principled BSDF"]
    nodes.inputs["Emission Color"].default_value = nodes.inputs["Base Color"].default_value
    nodes.inputs["Emission Strength"].default_value = 1.0
    curve.materials.append(mat)
    bpy.context.scene.collection.objects.link(obj)


def bounds(root):
    pts = [v.co for child in root.children for v in child.data.vertices]
    return (Vector([min(p[i] for p in pts) for i in range(3)]),
            Vector([max(p[i] for p in pts) for i in range(3)]))


def place(root, center_x, center_z, max_w, max_h):
    """Met une arme à l'échelle de sa case, de trois quarts."""
    low, high = bounds(root)
    size = high - low
    k = min(max_h / size.z, max_w / size.x)
    turn = Matrix.Rotation(math.radians(22), 4, "Z")
    middle = (low + high) / 2
    offset = turn @ (middle * k)
    root.scale = (k, k, k)
    root.rotation_euler = (0, 0, math.radians(22))
    root.location = Vector((center_x, 0, center_z)) - offset


def sheet(path, panels, columns, cell_w, cell_h, per_panel, res_x, names=True, samples=32, bloom=False):
    """Planche orthographique. panels = [(titre, [(root, entry)])]."""
    scene = bpy.context.scene
    for obj in list(scene.collection.objects):
        if obj.type in ("FONT", "LIGHT", "CAMERA"):
            bpy.data.objects.remove(obj)
    panel_w = cell_w * per_panel + 1.0
    per_col = math.ceil(len(panels) / columns)
    panel_h = cell_h + 1.5
    for i, (title, items) in enumerate(panels):
        px = (i % columns) * (panel_w + 0.8)
        pz = -(i // columns) * panel_h
        label(title, (px + 0.4, 0, pz - 0.65), 0.62, (244, 214, 150), "LEFT")
        for j, (root, entry) in enumerate(items):
            x = px + 0.5 + cell_w * (j + 0.5)
            place(root, x, pz - 1.0 - (cell_h - 0.9) / 2, cell_w * 0.9, cell_h - 1.0)
            if names:
                text = entry["nom"] if "(" not in entry["nom"] else "départ"
                label(text, (x, 0, pz - cell_h - 0.25), min(0.3, cell_w * 1.75 / max(8, len(text))), (205, 210, 220))
    width = columns * panel_w + (columns - 1) * 0.8
    height = per_col * panel_h + 0.3
    scene.render.engine = "CYCLES"
    scene.cycles.samples = samples
    scene.render.resolution_x = res_x
    scene.render.resolution_y = round(res_x * height / width)
    scene.view_settings.view_transform = "Standard"
    world = bpy.data.worlds.new("fond")
    world.use_nodes = True
    nodes = world.node_tree.nodes
    links = world.node_tree.links
    ambient = nodes["Background"]
    ambient.inputs["Color"].default_value = (0.55, 0.62, 0.75, 1)
    ambient.inputs["Strength"].default_value = 0.65
    backdrop = nodes.new("ShaderNodeBackground")
    backdrop.inputs["Color"].default_value = (0.022, 0.027, 0.038, 1)
    mix = nodes.new("ShaderNodeMixShader")
    ray = nodes.new("ShaderNodeLightPath")
    links.new(ray.outputs["Is Camera Ray"], mix.inputs["Fac"])
    links.new(ambient.outputs["Background"], mix.inputs[1])
    links.new(backdrop.outputs["Background"], mix.inputs[2])
    links.new(mix.outputs["Shader"], nodes["World Output"].inputs["Surface"])
    scene.world = world
    for name, energy, rot in (("cle", 3.2, (50, 0, -35)), ("contre", 1.6, (65, 0, 70))):
        sun = bpy.data.objects.new(name, bpy.data.lights.new(name, "SUN"))
        sun.data.energy = energy
        sun.rotation_euler = tuple(math.radians(a) for a in rot)
        scene.collection.objects.link(sun)
    cam = bpy.data.objects.new("camera", bpy.data.cameras.new("camera"))
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = max(width, height)
    cam.data.clip_end = 1000
    cam.location = (width / 2, -100, -height / 2 + 0.15)
    cam.rotation_euler = (math.radians(90), 0, 0)
    scene.collection.objects.link(cam)
    scene.camera = cam
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
    if bloom:
        add_bloom(path, (ambient, backdrop))


def add_bloom(path, backgrounds):
    """Halo : second rendu où seules les lueurs émettent, flouté puis ajouté à l'image."""
    import numpy as np

    scene = bpy.context.scene
    for node in backgrounds:
        node.inputs["Strength"].default_value = 0.0
    for obj in scene.collection.objects:
        if obj.type == "LIGHT":
            obj.hide_render = True
    for mat in bpy.data.materials:
        if mat.name.endswith("_lueur") or not mat.use_nodes:
            continue
        bsdf = mat.node_tree.nodes.get("Principled BSDF")
        if bsdf:
            bsdf.inputs["Base Color"].default_value = (0, 0, 0, 1)
            bsdf.inputs["Specular IOR Level"].default_value = 0.0
            bsdf.inputs["Metallic"].default_value = 0.0
            bsdf.inputs["Emission Strength"].default_value = 0.0
    mask = path + ".masque.png"
    scene.render.filepath = mask
    scene.cycles.samples = 16
    bpy.ops.render.render(write_still=True)

    def load(file):
        img = bpy.data.images.load(file, check_existing=False)
        w, h = img.size
        data = np.empty(w * h * 4, dtype=np.float32)
        img.pixels.foreach_get(data)
        bpy.data.images.remove(img)
        return data.reshape(h, w, 4)

    def blur(a, radius):
        for axis in (0, 1):
            for _ in range(3):
                pad = [(radius + 1, radius) if i == axis else (0, 0) for i in range(3)]
                c = np.cumsum(np.pad(a, pad, mode="edge"), axis=axis, dtype=np.float64)
                n = a.shape[axis]
                hi = np.take(c, range(2 * radius + 1, 2 * radius + 1 + n), axis=axis)
                lo = np.take(c, range(0, n), axis=axis)
                a = ((hi - lo) / (2 * radius + 1)).astype(np.float32)
        return a

    base, glow = load(path), load(mask)[:, :, :3]
    w = base.shape[1]
    halo = blur(glow, max(2, w // 330)) * 0.6 + blur(glow, max(4, w // 90)) * 0.9
    base[:, :, :3] = 1 - (1 - base[:, :, :3]) * (1 - np.clip(halo, 0, 1))
    out = bpy.data.images.new("bloom", w, base.shape[0], alpha=True)
    out.pixels.foreach_set(base.ravel())
    out.filepath_raw, out.file_format = path, "PNG"
    out.save()
    os.remove(mask)


# Gros plan : légendaires et épiques de formes et d'éléments variés.
DETAIL = ["EPE-24", "HAC-26", "ARB-23", "BFE-25", "BGI-24", "LAN-19", "ARC-26", "BDA-20"]


# Armes montrées sur la planche : le départ puis six variantes aux formes différentes.
def showcase(items):
    chosen, shapes = [items[0]], {items[0][1]["forme"]}
    for item in items[1:]:
        if item[1]["forme"] not in shapes and len(chosen) < 7:
            chosen.append(item)
            shapes.add(item[1]["forme"])
    return chosen


def main():
    reset()
    os.makedirs(OUT, exist_ok=True)
    os.makedirs(PREVIEW, exist_ok=True)
    specs = load_weapons()
    manifest, by_category = {}, {c: [] for c in CATEGORIES}
    for spec in specs:
        root, entry = build(spec)
        manifest[spec.uid] = entry
        by_category[spec.category].append((root, entry))
    bad = [(u, e["forme"], e["triangles"]) for u, e in manifest.items()
           if not MIN_TRIS <= e["triangles"] <= MAX_TRIS]
    print("HORS BUDGET:", len(bad), bad[:80])
    keys = [(e["categorie"], e["forme"], e["palette"]) for e in manifest.values()]
    print("doublons forme+palette:", len(keys) - len(set(keys)))
    for category, items in by_category.items():
        export_many([r for r, _ in items], os.path.join(OUT, category + ".glb"))
        tris = [e["triangles"] for _, e in items]
        print(f"{category}: {len(items)} armes, {min(tris)}-{max(tris)} triangles")
    with open(os.path.join(EXPORT, "armes.json"), "w", encoding="utf-8") as f:
        json.dump(manifest, f, indent=1, ensure_ascii=False)
    panels, shown = [], set()
    for category, items in by_category.items():
        chosen = showcase(items)
        panels.append((LABELS[category], chosen))
        shown.update(r.name for r, _ in chosen)
    for items in by_category.values():
        for root, _ in items:
            if root.name not in shown:
                for child in root.children:
                    child.hide_render = True
    sheet(os.path.join(PREVIEW, "armes.png"), panels, 2, 2.35, 6.0, 7, 2800)
    roots = {root.name: (root, entry) for items in by_category.values() for root, entry in items}
    for root, _ in roots.values():
        for child in root.children:
            child.hide_render = root.name not in DETAIL
    close = [roots[uid] for uid in DETAIL]
    rows = [("", close[:4]), ("", close[4:])]
    sheet(os.path.join(PREVIEW, "armes_detail.png"), rows, 1, 5.0, 9.0, 4, 2200, samples=40, bloom=True)
    assert not bad, f"{len(bad)} armes hors budget"
    print(f"TOTAL: {len(manifest)} armes")


if __name__ == "__main__":
    main()
