"""Kits d'architecture regionaux d'Orrevane, lot B : Steppes d'Ocre, Mer de Sable, Verte Demesure, Basses-Fanges.

Usage (depuis la racine du depot, Git Bash) :
    bash tools/blender_run.sh art/blender/carte/archi_b.py -- --fast
    bash tools/blender_run.sh art/blender/carte/archi_b.py -- --style steppes --no-render
    bash tools/blender_run.sh art/blender/carte/archi_b.py -- --only sable_maison,fanges_halle --prev-out out.png
    bash tools/blender_run.sh art/blender/carte/archi_b.py

Options : --only a,b  --style steppes|sable|verte|fanges (liste possible)  --no-render  --fast  --prev-out <png>  --cols N

Par style : 12 modules (murs, porte, fenetre, angle, toits, escalier, terrasse, pilier, enseigne, cloture ...)
et 4 batiments complets (maison, grande maison, boutique ou atelier, batiment public) assembles avec ces memes modules.

Grille modulaire : 8 studs. Origine = coin bas du premier module (x min, y min, z = 0), le modele occupe
x, y >= 0 (hors petits debords de toit). Facade ou face exterieure vers -Y. Une paroi de 8 x 12 studs fait 1 cellule
de large ; hauteur d'etage = 12 studs ; epaisseur de mur = 1 stud. Les modules se juxtaposent sans trou.
Pieces (une piece = un materiau uniforme, sans texture) : Wall, Roof, Wood, Stone, Trim, Glass, Glow, Accent ;
6 au plus par modele. 1 unite = 1 stud, Z haut (GLB : Y haut), comme les arbres, rochers et armes.
Textures geometriques : planches aboutees, joints de pierre, nattes tressees, bardeaux, chaume, palmes,
clous, ferrures, fissures, mousse, ornements.
LOD1 : reconstruction du meme modele a detail reduit (environ 30 % des triangles), memes noms de pieces.
Graine par modele : random.Random("<nom>-1").
"""
import json
import math
import os
import random
import sys
import time
from contextlib import contextmanager

import bmesh
import bpy
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
BLENDER_DIR = os.path.dirname(HERE)
sys.path.insert(0, BLENDER_DIR)
from common import reset, srgb_to_linear  # noqa: E402
from trees import Part, export_glb, instantiate  # noqa: E402

ART = os.path.dirname(BLENDER_DIR)
OUT = os.path.join(ART, "export", "carte", "archi_b")
PREVIEW = os.path.join(ART, "preview", "carte", "archi_b.png")
TAU = math.tau
CELL = 8.0
WALL_H = 12.0
WT = 1.0
PART_TRI_LIMIT = 10000
MODEL_TRI_LIMIT = 20000
MAX_PARTS = 6

BIOME_SLUGS = set("""prairie_vallonnee bocage_agricole foret_feuillus foret_coniferes vallee_fluviale marais_tempere
lande_bruyere falaises_calcaires taiga toundra glacier hauts_pics_enneiges foret_givree fjords desert_dunes
desert_rocheux canyons_mesas savane steppe oasis salines jungle mangrove foret_bambous archipel_tropical
foret_nuages volcan_actif plaine_cendres champs_geothermiques plateau_foudroye foret_petrifiee cote_rocheuse
plages_dunes_cotieres recifs lacs_altitude grottes_cristallines gouffres_profonds foret_champignons bois_feerique
iles_flottantes terres_corrompues champ_bataille_ancien""".split())

# ----------------------------------------------------------------------------------------------
# Constructeur de modele : primitives solides fermees, pile de transformations, qualite
# ----------------------------------------------------------------------------------------------


class M:
    """Un modele = pieces (Part) + transformation courante. q = qualite (1 = plein detail), lod = version distante."""

    def __init__(self, name, pal, q=1.0, lod=False, alias=None):
        self.name, self.pal, self.q, self.lod = name, dict(pal), q, lod
        self.alias = alias or {}
        self.seen = set()
        self.k = 0.4 + 0.6 * q  # facteur de finesse (pas des planches, nombre de cotes)
        self.parts = {}
        self.T = Matrix.Identity(4)
        self._st = []
        self.rng = random.Random(f"{name}-1")

    # -- gestion ---------------------------------------------------------------------------
    def P(self, k):
        k = self.alias.get(k, k)
        p = self.parts.get(k)
        if p is None:
            p = self.parts[k] = Part(k, self.pal[k])
        return p

    @contextmanager
    def at(self, x=0.0, y=0.0, z=0.0, yaw=0.0, mat=None):
        self._st.append(self.T)
        self.T = self.T @ Matrix.Translation((x, y, z)) @ Matrix.Rotation(yaw, 4, "Z")
        if mat is not None:
            self.T = self.T @ mat
        try:
            yield self
        finally:
            self.T = self._st.pop()

    def first(self, x, y, tag="p"):
        """Vrai la premiere fois qu'un element de ce type est pose a cet endroit (evite les poteaux en double entre modules)."""
        w = self.T @ Vector((x, y, 0.0))
        key = (tag, round(w.x, 1), round(w.y, 1), round(w.z, 1))
        if key in self.seen:
            return False
        self.seen.add(key)
        return True

    def n(self, base, lo=5):
        """Nombre de cotes ou d'elements, reduit avec la qualite."""
        return max(lo, int(round(base * (0.45 + 0.55 * self.q))))

    def _v(self, bm, p):
        return bm.verts.new(self.T @ Vector(p))

    # -- primitives ------------------------------------------------------------------------
    def hexa(self, k, b, t):
        """Hexaedre : b = 4 points du dessous, t = 4 points du dessus (ordre correspondant)."""
        bm = self.P(k).bm
        vb = [self._v(bm, p) for p in b]
        vt = [self._v(bm, p) for p in t]
        bm.faces.new((vb[3], vb[2], vb[1], vb[0]))
        bm.faces.new(vt)
        for i in range(4):
            j = (i + 1) % 4
            bm.faces.new((vb[i], vb[j], vt[j], vt[i]))

    def bx(self, k, x, y, z, dx, dy, dz):
        self.hexa(k, [(x, y, z), (x + dx, y, z), (x + dx, y + dy, z), (x, y + dy, z)],
                  [(x, y, z + dz), (x + dx, y, z + dz), (x + dx, y + dy, z + dz), (x, y + dy, z + dz)])

    def bxc(self, k, cx, cy, cz, dx, dy, dz):
        self.bx(k, cx - dx / 2, cy - dy / 2, cz - dz / 2, dx, dy, dz)

    def frust(self, k, cx, cy, z0, hw0, hd0, z1, hw1, hd1, rot=0.0):
        """Tronc de pyramide rectangulaire centre en (cx, cy)."""
        c, s = math.cos(rot), math.sin(rot)

        def pts(hw, hd, z):
            return [(cx + c * a - s * b, cy + s * a + c * b, z) for a, b in ((-hw, -hd), (hw, -hd), (hw, hd), (-hw, hd))]
        self.hexa(k, pts(hw0, hd0, z0), pts(hw1, hd1, z1))

    def beam(self, k, a, b, w, h=None, up=(0, 0, 1)):
        """Poutre a section rectangulaire de a vers b (w = largeur, h = hauteur de section)."""
        a, b = Vector(a), Vector(b)
        h = w if h is None else h
        d = b - a
        if d.length < 1e-6:
            return
        d.normalize()
        upv = Vector(up)
        if abs(d.dot(upv)) > 0.97:
            upv = Vector((1, 0, 0)) if abs(d.x) < 0.9 else Vector((0, 1, 0))
        s = d.cross(upv).normalized() * (w / 2)
        u = s.cross(d).normalized() * (h / 2)
        def c(o, sx, sy):
            return tuple(o + s * sx + u * sy)
        self.hexa(k, [c(a, -1, -1), c(a, 1, -1), c(a, 1, 1), c(a, -1, 1)],
                  [c(b, -1, -1), c(b, 1, -1), c(b, 1, 1), c(b, -1, 1)])

    def cylx(self, k, a, b, r0, r1=None, n=6, caps=True):
        """Cylindre ou tronc de cone d'axe quelconque de a vers b."""
        r1 = r0 if r1 is None else r1
        a, b = Vector(a), Vector(b)
        d = b - a
        if d.length < 1e-6:
            return
        d.normalize()
        s = d.orthogonal().normalized()
        u = d.cross(s)
        bm = self.P(k).bm
        rings = []
        for o, r in ((a, r0), (b, r1)):
            rings.append([self._v(bm, o + (s * math.cos(i / n * TAU) + u * math.sin(i / n * TAU)) * r) for i in range(n)])
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new((rings[0][i], rings[0][j], rings[1][j], rings[1][i]))
        if caps:
            bm.faces.new(rings[1])
            bm.faces.new(list(reversed(rings[0])))

    def cyl(self, k, cx, cy, z0, z1, r0, r1=None, n=8, ry=1.0, rot=0.0):
        self.lathe(k, cx, cy, [(z0, r0), (z1, r0 if r1 is None else r1)], n, ry=ry, rot=rot)

    def lathe(self, k, cx, cy, rows, n, ry=1.0, rot=0.0, wob=0.0, caps=(True, True)):
        """Surface de revolution fermee : rows = [(z, r)], de bas en haut. r = 0 en haut : sommet unique."""
        bm = self.P(k).bm
        rings = []
        for z, r in rows:
            if r <= 1e-6:
                rings.append(self._v(bm, (cx, cy, z)))
                continue
            ring = []
            for i in range(n):
                a = rot + i / n * TAU
                rr = r * (1 + (self.rng.uniform(-wob, wob) if wob else 0.0))
                ring.append(self._v(bm, (cx + math.cos(a) * rr, cy + math.sin(a) * rr * ry, z)))
            rings.append(ring)
        for a, b in zip(rings, rings[1:]):
            for i in range(n):
                j = (i + 1) % n
                if isinstance(a, list) and isinstance(b, list):
                    bm.faces.new((a[i], a[j], b[j], b[i]))
                elif isinstance(b, list):
                    bm.faces.new((a, b[j], b[i]))
                elif isinstance(a, list):
                    bm.faces.new((a[i], a[j], b))
        if caps[0] and isinstance(rings[0], list):
            bm.faces.new(list(reversed(rings[0])))
        if caps[1] and isinstance(rings[-1], list):
            bm.faces.new(rings[-1])

    def slab(self, k, x0, x1, ya, za, yb, zb, t0, t1=None, off=0.0):
        """Dalle inclinee sur le plan (y, z) de (ya, za) a (yb, zb), epaisseur t0 -> t1, decalee de off suivant la normale haute."""
        t1 = t0 if t1 is None else t1
        dy, dz = yb - ya, zb - za
        L = math.hypot(dy, dz)
        ny, nz = -dz / L, dy / L
        if nz < 0:
            ny, nz = -ny, -nz
        def p(x, y, z, t):
            return (x, y + ny * t, z + nz * t)
        self.hexa(k, [p(x0, ya, za, off), p(x1, ya, za, off), p(x1, yb, zb, off), p(x0, yb, zb, off)],
                  [p(x0, ya, za, off + t0), p(x1, ya, za, off + t0), p(x1, yb, zb, off + t1), p(x0, yb, zb, off + t1)])

    def prism_x(self, k, x0, x1, pts):
        """Prisme triangulaire ou polygonal d'axe X : pts = [(y, z)] (convexe), extrude de x0 a x1."""
        bm = self.P(k).bm
        a = [self._v(bm, (x0, y, z)) for y, z in pts]
        b = [self._v(bm, (x1, y, z)) for y, z in pts]
        bm.faces.new(a)
        bm.faces.new(list(reversed(b)))
        for i in range(len(pts)):
            j = (i + 1) % len(pts)
            bm.faces.new((a[i], a[j], b[j], b[i]))

    def prism_z(self, k, z0, z1, pts):
        """Prisme d'axe Z : pts = [(x, y)] convexe."""
        bm = self.P(k).bm
        a = [self._v(bm, (x, y, z0)) for x, y in pts]
        b = [self._v(bm, (x, y, z1)) for x, y in pts]
        bm.faces.new(list(reversed(a)))
        bm.faces.new(b)
        for i in range(len(pts)):
            j = (i + 1) % len(pts)
            bm.faces.new((a[i], a[j], b[j], b[i]))

    def prism_y(self, k, y0, y1, pts):
        """Prisme d'axe Y : pts = [(x, z)] convexe, extrude de y0 a y1."""
        bm = self.P(k).bm
        a = [self._v(bm, (x, y0, z)) for x, z in pts]
        b = [self._v(bm, (x, y1, z)) for x, z in pts]
        bm.faces.new(a)
        bm.faces.new(list(reversed(b)))
        for i in range(len(pts)):
            j = (i + 1) % len(pts)
            bm.faces.new((a[i], a[j], b[j], b[i]))

    def stud(self, k, x, y, z, s=0.16, d=-1):
        """Clou / rivet : petite pyramide fermee dont la pointe regarde vers d (-1 = vers -Y)."""
        h = s * 0.7 * d
        hs = s / 2
        bm = self.P(k).bm
        base = [self._v(bm, (x - hs, y, z - hs)), self._v(bm, (x + hs, y, z - hs)), self._v(bm, (x + hs, y, z + hs)), self._v(bm, (x - hs, y, z + hs))]
        top = self._v(bm, (x, y + h, z))
        bm.faces.new(list(reversed(base)))
        for i in range(4):
            bm.faces.new((base[i], base[(i + 1) % 4], top))

    def diamond(self, k, x, y, z, sx, sz, th=0.15):
        """Losange (motif) dans le plan XZ, epaisseur th vers -Y a partir de y."""
        pts = [(x, y, z - sz), (x + sx, y, z), (x, y, z + sz), (x - sx, y, z)]
        self.hexa(k, [(p[0], p[1], p[2]) for p in pts], [(p[0], p[1] - th, p[2]) for p in pts])

    def tris(self):
        return {k: p.tris() for k, p in self.parts.items() if not p.empty()}

    def finish(self):
        for p in self.parts.values():
            if not p.empty():
                bmesh.ops.recalc_face_normals(p.bm, faces=p.bm.faces[:])
        return {k: p for k, p in self.parts.items() if not p.empty()}


def jit(m, a=0.1):
    return m.rng.uniform(-a, a)


# ----------------------------------------------------------------------------------------------
# Elements communs : ouvertures de murs, bardeaux, tonneaux, escaliers, assemblage de parois
# ----------------------------------------------------------------------------------------------


def with_opening(m, surf, ox0, ox1, oz0, oz1, zb=0.7, zt=WALL_H - 0.8):
    """Champ de paroi (8 x [zb, zt]) troue d'une ouverture : appelle surf(m, x0, x1, z0, z1) pour chaque morceau."""
    if ox0 > 0.01:
        surf(m, 0, ox0, zb, zt)
    if ox1 < CELL - 0.01:
        surf(m, ox1, CELL, zb, zt)
    if oz0 > zb + 0.01:
        surf(m, ox0, ox1, zb, oz0)
    if oz1 < zt - 0.01:
        surf(m, ox0, ox1, oz1, zt)


def shingle_slope(m, k, x0, x1, ya, za, yb, zb, row_h=0.95, seg_w=1.15, t=0.42, core=0.35, rnd=0.12):
    """Toit en bardeaux : chaque rangee est un coin (bord bas epais), segments decales ; sous-couche pleine."""
    L = math.hypot(yb - ya, zb - za)
    m.slab(k, x0, x1, ya, za, yb, zb, core, core, off=-core * 0.6)
    rows = max(2, int(L / (row_h / m.k * 0.78 + 1e-6)))
    h = L / rows
    for r in range(rows):
        s0, s1 = r * h, (r + 1) * h
        ya0, za0 = ya + (yb - ya) * s0 / L, za + (zb - za) * s0 / L
        ya1, za1 = ya + (yb - ya) * s1 / L, za + (zb - za) * s1 / L
        nseg = max(2, int(round((x1 - x0) / (seg_w / (0.6 + 0.4 * m.q)))))
        w = (x1 - x0) / nseg
        shift = (r % 2) * w * 0.5
        a = x0 - shift
        for i in range(nseg + (1 if shift else 0)):
            xa, xb = max(x0, a + i * w + 0.04), min(x1, a + (i + 1) * w - 0.04)
            if xb - xa < 0.15:
                continue
            tt = t * (1 + jit(m, rnd * 2))
            m.slab(k, xa, xb, ya0, za0, ya1, za1, tt, 0.04)


def barrel(m, cx, cy, z0, r=1.3, h=2.6, wood="Wood", band="Trim", n=10):
    n = m.n(n, 6)
    m.lathe(wood, cx, cy, [(z0, r * 0.82), (z0 + h * 0.5, r), (z0 + h, r * 0.82)], n)
    for f in (0.18, 0.82):
        z = z0 + h * f
        rr = r * (0.82 + 0.18 * (1 - abs(f - 0.5) * 2 * 0.62)) * 1.04
        m.lathe(band, cx, cy, [(z - 0.12, rr), (z + 0.12, rr)], n)


def crate(m, x, y, z, s=1.8, wood="Wood", band="Trim"):
    m.bx(wood, x, y, z, s, s, s)
    m.bx(band, x - 0.05, y - 0.05, z + s * 0.12, s + 0.1, s + 0.1, 0.18)
    m.bx(band, x - 0.05, y - 0.05, z + s * 0.78, s + 0.1, s + 0.1, 0.18)


def steps(m, k, x0, x1, y0, z0, run, rise, n, tread_t=0.45, stone=None):
    """Escalier montant vers +Y : n marches pleines de y0 a y0 + run, hauteur totale rise."""
    d = run / n
    h = rise / n
    for i in range(n):
        m.bx(k, x0, y0 + i * d, z0, x1 - x0, d + (0.0 if i == n - 1 else 0.02), h * (i + 1) - jit(m, 0.03) * 0)
        m.bx(k, x0 - 0.05, y0 + i * d - 0.18, z0 + h * (i + 1) - 0.14, x1 - x0 + 0.1, d + 0.22, 0.16)  # nez de marche


SIDES = {
    "S": lambda W, D, i: (CELL * i, 0.0, 0.0),
    "N": lambda W, D, i: (CELL * (i + 1), CELL * D, math.pi),
    "E": lambda W, D, i: (CELL * W, CELL * i, math.pi / 2),
    "W": lambda W, D, i: (0.0, CELL * (i + 1), -math.pi / 2),
}


def run_walls(m, kit, W, D, spec, z=0.0, corners=True):
    """Pose des parois sur le pourtour d'un plan de W x D cellules. spec[cote] = liste de noms de modules
    (un par cellule ; None = vide). Cote S = y 0, N = y max, E = x max, W = x 0 ; face exterieure vers l'exterieur."""
    for side, mods in spec.items():
        for i, name in enumerate(mods):
            if name is None:
                continue
            x, y, yaw = SIDES[side](W, D, i)
            with m.at(x, y, z, yaw):
                kit[name](m)
    if corners:
        for (x, y, yaw) in ((0, 0, 0), (CELL * W, 0, math.pi / 2), (CELL * W, CELL * D, math.pi), (0, CELL * D, -math.pi / 2)):
            with m.at(x, y, z, yaw):
                kit["angle"](m)


def gable_roof(m, kit, W, D, z, pente="toit_pente", faite="toit_faitage", pignon="pignon", ends=(True, True)):
    """Toit a deux pans (faitage le long de X). D doit valoir 2 cellules."""
    for i in range(W):
        with m.at(CELL * i, 0, z):
            kit[pente](m)
        with m.at(CELL * (i + 1), CELL * D, z, math.pi):
            kit[pente](m)
        with m.at(CELL * i, CELL * D / 2, z):
            kit[faite](m)
    if pignon:
        if ends[0]:
            with m.at(CELL * W, 0, z, math.pi / 2):
                kit[pignon](m)
        if ends[1]:
            with m.at(0, CELL * D, z, -math.pi / 2):
                kit[pignon](m)


# ----------------------------------------------------------------------------------------------
# Registre
# ----------------------------------------------------------------------------------------------

MODELS = []
KIT = {}
STYLES = {}


def reg(name, style, typ, cat, fn, cells, notes, pal=None):
    st = STYLES[style]
    MODELS.append(dict(name=name, style=style, type=typ, cat=cat, fn=fn, cells=cells, notes=notes, pal=pal or st["pal"],
                       biomes=st["biomes"]))


def reg_kit(style, items):
    """items : (cle, categorie, cases (nx, ny), notes)."""
    for key, cat, cells, notes in items:
        reg(f"{style}_{key}", style, "module", cat, KIT[style][key], cells, notes)


# ----------------------------------------------------------------------------------------------
# STYLE 1 : STEPPES D'OCRE - feutre, bois, cuir ; halles sur pilotis bas, yourtes, enclos, etendards
# ----------------------------------------------------------------------------------------------

STYLES["steppes"] = dict(
    nom="Steppes d'Ocre", biomes=["steppe", "savane", "lande_bruyere", "salines", "desert_rocheux"],
    pal=dict(Wall=(206, 178, 128), Roof=(156, 108, 68), Wood=(112, 78, 48), Stone=(142, 130, 110), Trim=(54, 48, 44),
             Accent=(172, 50, 38), Glow=(255, 200, 110), Glass=(150, 170, 180)))
PAL_YURT = dict(STYLES["steppes"]["pal"], Wall=(234, 226, 206), Roof=(222, 212, 188), Wood=(126, 88, 54), Accent=(178, 54, 40))
RISE_ST = 5.0
DECK_ST = 2.4


def st_surf(m, x0, x1, z0, z1):
    """Planches horizontales aboutees (joints decales), fond plein, clous."""
    rng = m.rng
    bh = 0.68 / m.k
    m.bx("Wall", x0, 0.62, z0, x1 - x0, 0.38, z1 - z0)
    rows = max(1, int(round((z1 - z0) / bh)))
    h = (z1 - z0) / rows
    for r in range(rows):
        z = z0 + r * h
        x = x0
        while x < x1 - 0.05:
            L = rng.uniform(2.4, 5.0)
            if x1 - (x + L) < 1.1:
                L = x1 - x
            yf = -rng.uniform(0.0, 0.1)
            m.bx("Wall", x + 0.02, yf, z + 0.03, L - 0.04, 0.78 - yf, h - 0.06)
            if not m.lod and m.q > 0.7 and L > 1.4:
                for sx in (x + 0.3, x + L - 0.3):
                    m.stud("Trim", sx, yf, z + h * 0.5, 0.15)
            x += L


def st_strap(m, x0, x1, z):
    m.bx("Trim", x0, -0.2, z, x1 - x0, 0.22, 0.3)
    if not m.lod:
        x = x0 + 0.6
        while x < x1 - 0.3:
            m.stud("Trim", x, -0.2, z + 0.15, 0.2)
            x += 1.5


def st_sill(m, skip=None):
    segs = [(0, 8)] if not skip else [(0, skip[0]), (skip[1], 8)]
    for a, b in segs:
        m.bx("Wood", a, -0.2, 0, b - a, 1.4, 0.7)


def st_top(m):
    m.bx("Wood", 0, -0.28, WALL_H - 0.8, 8, 1.56, 0.8)
    if not m.lod:
        for x in (1, 3, 5, 7):
            m.cylx("Wood", (x, -0.3, WALL_H - 0.4), (x, -0.75, WALL_H - 0.4), 0.2, 0.2, 6)


def st_mur(m):
    st_sill(m)
    st_top(m)
    st_surf(m, 0, 8, 0.7, WALL_H - 0.8)
    for z in (3.2, 8.2):
        st_strap(m, 0, 8, z)
    m.bx("Wood", 3.75, -0.24, 0.7, 0.5, 0.35, WALL_H - 1.5)


def st_mur_fenetre(m):
    ox0, ox1, oz0, oz1 = 2.4, 5.6, 4.6, 8.0
    st_sill(m)
    st_top(m)
    with_opening(m, st_surf, ox0, ox1, oz0, oz1)
    m.bx("Trim", ox0, 0.55, oz0, ox1 - ox0, 0.3, oz1 - oz0)
    for x in (ox0 + 0.9, ox0 + 2.3):
        m.bx("Wood", x, 0.15, oz0, 0.28, 0.35, oz1 - oz0)
    m.bx("Wood", ox0 - 0.42, -0.3, oz0 - 0.42, 0.42, 1.5, oz1 - oz0 + 0.84)
    m.bx("Wood", ox1, -0.3, oz0 - 0.42, 0.42, 1.5, oz1 - oz0 + 0.84)
    m.bx("Wood", ox0 - 0.42, -0.3, oz1, ox1 - ox0 + 0.84, 1.5, 0.45)
    m.bx("Wood", ox0 - 0.7, -0.75, oz0 - 0.75, ox1 - ox0 + 1.4, 1.1, 0.38)
    m.slab("Accent", ox0 - 0.5, ox1 + 0.5, -0.4, oz1 + 0.55, -2.7, oz1 - 0.55, 0.2)
    m.slab("Trim", ox0 - 0.5, ox1 + 0.5, -2.55, oz1 - 0.5, -2.75, oz1 - 0.6, 0.3)
    for x in (ox0 - 0.2, ox1 + 0.2):
        m.cylx("Wood", (x, -2.55, oz1 - 0.55), (x, -0.45, oz0 + 0.5), 0.13, 0.13, 5)
    st_strap(m, 0, ox0 - 0.45, 8.2)
    st_strap(m, ox1 + 0.45, 8, 8.2)


def st_mur_porte(m):
    ox0, ox1, oz1 = 2.2, 5.8, 8.4
    st_sill(m, (ox0 - 0.4, ox1 + 0.4))
    st_top(m)
    with_opening(m, st_surf, ox0, ox1, 0.7, oz1)
    for x in (ox0 - 0.45, ox1):
        m.bx("Wood", x, -0.3, 0.7, 0.45, 1.5, oz1 - 0.6)
    m.bx("Wood", 1.5, -0.42, oz1, 5.0, 1.55, 0.9)
    for x in (1.35, 6.65):
        m.cylx("Wood", (x, -0.42, oz1 + 0.45), (x, -0.9, oz1 + 0.45), 0.4, 0.3, 6)
    m.bx("Accent", 2.0, -0.18, 9.55, 4.0, 0.3, 1.15)
    for i in range(5):
        m.diamond("Trim", 2.5 + i * 0.75, -0.18, 10.12, 0.34, 0.4, 0.12)
    for i in range(2):
        x0 = ox0 + i * 1.8
        for j in range(4):
            m.bx("Wood", x0 + j * 0.45 + 0.02, 0.28, 0.75, 0.41, 0.42, 7.55 - (0.08 if j % 2 else 0.0))
        for z in (2.0, 4.5, 7.0):
            m.bx("Trim", x0 + 0.05, 0.0, z, 1.7, 0.3, 0.3)
            if not m.lod:
                for k in range(4):
                    m.stud("Trim", x0 + 0.3 + k * 0.45, 0.0, z + 0.15, 0.18)
        hx = ox0 + 1.8 + (-0.45 if i == 0 else 0.45)
        m.cylx("Trim", (hx, -0.05, 4.2), (hx, 0.25, 4.2), 0.3, 0.3, 8)
    m.bx("Stone", 1.6, -1.7, 0, 4.8, 1.8, 0.4)
    m.bx("Stone", 2.0, -1.2, 0.4, 4.0, 1.3, 0.3)


def st_angle(m):
    m.bx("Stone", -0.65, -0.65, 0, 2.7, 2.7, 0.55)
    m.bx("Wood", -0.3, -0.3, 0.55, 2.0, 2.0, WALL_H - 0.55)
    for z in (1.6, 6.0, 10.4):
        m.bx("Trim", -0.4, -0.4, z, 2.2, 2.2, 0.35)
        if not m.lod:
            m.stud("Trim", 0.7, -0.4, z + 0.17, 0.2)
    m.bx("Accent", -0.45, -0.45, WALL_H, 2.3, 2.3, 0.5)
    m.frust("Wood", 0.7, 0.7, WALL_H + 0.5, 1.0, 1.0, WALL_H + 1.3, 0.4, 0.4)


def st_eave(m):
    m.bx("Wood", -0.1, -1.5, -1.1, 8.2, 0.55, 0.65)
    if not m.lod:
        for x in (1, 3, 5, 7):
            m.diamond("Accent", x, -1.5, -0.78, 0.5, 0.27, 0.1)


def st_toit_pente(m):
    shingle_slope(m, "Roof", 0, 8, -1.1, -0.69, 8, RISE_ST)
    st_eave(m)
    if not m.lod:
        for x in (0.9, 2.9, 4.9, 6.9):
            m.bx("Wood", x, -1.2, -1.05, 0.35, 1.7, 0.4)


def st_toit_faitage(m):
    Rz = RISE_ST
    for i in range(4):
        e = (i % 2) * 0.1
        m.prism_x("Roof", i * 2.0, i * 2.0 + 2.05, [(-1.15 - e, Rz - 0.5), (1.15 + e, Rz - 0.5), (0, Rz + 0.78)])
    m.bx("Wood", 0, -0.42, Rz + 0.62, 8, 0.84, 0.5)
    m.bx("Accent", 0, -0.18, Rz + 1.1, 8, 0.36, 0.2)


def st_rake(m, side):
    """Planche de rive sur un pan (local : x = 0 pour side 0, x = 8 pour side 1)."""
    x0 = -0.2 if side == 0 else 8.0
    m.slab("Wood", x0, x0 + 0.2, -1.1, -0.69, 8, RISE_ST, 0.75)


def st_pignon(m):
    Rz = RISE_ST
    m.prism_y("Wall", 0.5, 1.0, [(0, 0), (16, 0), (8, Rz)])
    rows = max(3, int(Rz / (0.68 / m.k)))
    h = Rz / rows
    for r in range(rows):
        z = r * h
        w = 16 * (1 - (z + h) / Rz) + 0.8
        yf = -m.rng.uniform(0, 0.1)
        m.bx("Wall", 8 - w / 2, yf, z + 0.03, w, 0.8 - yf, h - 0.06)
    m.beam("Wood", (-0.5, -0.35, -0.55), (8, -0.35, Rz + 0.4), 0.6, 1.0, up=(0, 1, 0))
    m.beam("Wood", (16.5, -0.35, -0.55), (8, -0.35, Rz + 0.4), 0.6, 1.0, up=(0, 1, 0))
    m.bx("Wood", 0, -0.3, -0.05, 16, 0.9, 0.5)
    m.diamond("Accent", 8, 0.0, 2.2, 1.2, 1.2, 0.22)
    m.diamond("Trim", 8, -0.2, 2.2, 0.72, 0.72, 0.15)


def st_escalier(m):
    steps(m, "Wood", 0, 8, 0.0, 0, 8.0, 3.0, m.n(5, 4))
    for x in (-0.25, 7.75):
        m.slab("Wood", x, x + 0.5, 0, 0.55, 8, 3.55, 0.9)
        for y in (1.2, 6.8):
            zl = 0.55 + y / 8 * 3.0 + 0.9
            m.cyl("Wood", x + 0.25, y, zl - 0.1, zl + 2.7, 0.2, n=6)
        z1 = 0.55 + 1.2 / 8 * 3.0 + 0.9 + 2.5
        z2 = 0.55 + 6.8 / 8 * 3.0 + 0.9 + 2.5
        m.cylx("Trim", (x + 0.25, 1.2, z1), (x + 0.25, 6.8, z2), 0.12, 0.12, 5)
    m.bx("Stone", -0.3, -0.5, 0, 8.6, 1.1, 0.35)


def st_deck(m, rail=False):
    D = DECK_ST
    for y in (0.5, 3.6, 6.7):
        m.bx("Wood", 0, y, D - 1.0, 8, 0.8, 0.6)
    nb = m.n(8, 5)
    w = 8.0 / nb
    for i in range(nb):
        m.bx("Wall", i * w + 0.03, -0.05, D - 0.45, w - 0.06, 8.1, 0.45 + jit(m, 0.02))
    m.bx("Wood", -0.1, -0.2, D - 1.15, 8.2, 0.5, 0.75)
    for (x, y) in ((0, 0), (8, 0), (0, 8), (8, 8), (4, 4)):
        if not m.first(x, y):
            continue
        m.bx("Stone", x - 0.8, y - 0.8, 0, 1.6, 1.6, 0.35)
        m.cyl("Wood", x, y, 0.35, D - 1.0, 0.55, 0.5, n=7)
        m.cyl("Trim", x, y, 0.9, 1.2, 0.62, n=7)
    if rail:
        for x in (0.1, 2.05, 4.0, 5.95, 7.9):
            m.cyl("Wood", x, 0.25, D, D + 3.3, 0.22, n=6)
            m.frust("Accent", x, 0.25, D + 3.3, 0.3, 0.3, D + 3.6, 0.2, 0.2)
        for z in (D + 1.3, D + 2.7):
            m.cylx("Wood", (0, 0.25, z), (8, 0.25, z), 0.16, 0.16, 6)
        if not m.lod:
            for x in (1.0, 3.0, 5.0, 7.0):
                m.cylx("Trim", (x, 0.25, D + 1.3), (x, 0.25, D + 2.7), 0.06, 0.06, 4)


def st_plancher(m):
    st_deck(m, False)


def st_terrasse(m):
    st_deck(m, True)


def st_pilier(m):
    m.bx("Stone", 2.6, 2.6, 0, 2.8, 2.8, 0.7)
    m.bx("Stone", 3.0, 3.0, 0.7, 2.0, 2.0, 0.4)
    nn = m.n(10, 6)
    m.cyl("Wood", 4, 4, 1.1, 11.4, 0.95, 0.82, n=nn)
    for z in (3.0, 5.4, 9.8):
        m.cyl("Accent", 4, 4, z, z + 0.7, 1.0, n=nn)
    for z in (4.4, 8.4):
        m.cyl("Trim", 4, 4, z, z + 0.3, 0.98, n=nn)
    if not m.lod:
        m.diamond("Accent", 4, 3.05, 7.0, 0.5, 0.7, 0.1)
        m.diamond("Accent", 4, 3.05, 2.1, 0.45, 0.6, 0.1)
    cz, R = 13.4, 1.9
    k = m.n(12, 8)
    for i in range(k):
        a0, a1 = i / k * TAU, (i + 1) / k * TAU
        m.beam("Wood", (4 + math.cos(a0) * R, 4, cz + math.sin(a0) * R), (4 + math.cos(a1) * R, 4, cz + math.sin(a1) * R), 0.45, 0.6, up=(0, 1, 0))
    for i in range(4):
        a = i / 4 * TAU + 0.4
        m.beam("Wood", (4, 4, cz), (4 + math.cos(a) * R, 4, cz + math.sin(a) * R), 0.3, 0.4, up=(0, 1, 0))
    m.cyl("Accent", 4, 4, 11.4, 12.0, 0.7, 0.4, n=6)
    m.bx("Wood", 3.3, 3.3, 11.9, 1.4, 1.4, 0.4)
    m.cylx("Trim", (4, 3.3, cz - 0.4), (4, 2.55, cz - 0.4), 0.45, 0.45, 8)
    if not m.lod:
        for i in range(7):
            x = 3.3 + i * 0.23
            m.cylx("Accent", (x, 3.1, 11.8), (x + jit(m, 0.15), 3.0, 9.4 - (i % 3) * 0.5), 0.1, 0.04, 4)
    m.cylx("Trim", (4, 4, cz + R), (4, 4, cz + R + 1.4), 0.3, 0.0, 6)


def st_enseigne(m):
    """Etendard : mat, traverse, deux bannieres, pique, queue de cheval, cairn."""
    cz = 14.0
    m.cyl("Wood", 4, 4, 0.5, 15.8, 0.32, 0.26, n=6)
    for (x, y, s, h) in ((2.9, 3.0, 1.6, 0.9), (4.6, 3.0, 1.8, 1.3), (3.6, 5.0, 1.5, 0.7), (4.6, 5.0, 1.3, 0.6)):
        m.bx("Stone", x, y, 0, s, s, h)
    m.beam("Wood", (1.5, 4, cz), (6.5, 4, cz), 0.3, 0.35)
    for x in (2.6, 5.4):
        m.prism_y("Accent", 4.25, 4.45, [(x - 0.95, cz - 0.2), (x + 0.95, cz - 0.2), (x + 0.95, 8.9), (x, 7.4), (x - 0.95, 8.9)])
        for z in (12.6, 10.9, 9.3):
            m.diamond("Trim", x, 4.25, z, 0.5, 0.55, 0.1)
        m.bx("Trim", x - 0.95, 4.2, cz - 0.55, 1.9, 0.12, 0.3)
    m.cylx("Trim", (4, 4, 15.8), (4, 4, 17.6), 0.42, 0.0, 6)
    m.cyl("Trim", 4, 4, 15.5, 15.8, 0.55, n=8)
    if not m.lod:
        for i in range(6):
            m.cylx("Accent", (4 + (i - 2.5) * 0.12, 4, 15.4), (4 + (i - 2.5) * 0.45, 4.1, 13.5 - (i % 2) * 0.6), 0.12, 0.05, 4)
        for (x, y) in ((0.6, 0.8), (7.4, 0.8), (4, 7.6)):
            m.cylx("Trim", (4, 4, cz - 0.6), (x, y, 0.3), 0.07, 0.07, 4)
            m.cylx("Wood", (x, y, 0.0), (x, y, 0.9), 0.18, 0.12, 5)


def st_cloture(m):
    """Enclos : trois poteaux lies, trois lisses rondes."""
    for x in (0.4, 4.0, 7.6):
        m.cyl("Wood", x, 1.0, 0, 4.7, 0.42, 0.36, n=m.n(7, 5))
        m.cylx("Wood", (x, 1.0, 4.7), (x, 1.0, 5.3), 0.36, 0.0, m.n(7, 5))
        for z in (1.0, 2.4, 3.8):
            m.cyl("Trim", x, 1.0, z + 0.1, z + 0.4, 0.5, n=7)
        m.bx("Stone", x - 0.5, 0.5, 0, 1.0, 1.0, 0.3)
    for z, sag in ((1.2, 0.05), (2.6, 0.08), (4.0, 0.05)):
        m.cylx("Wood", (0.4, 1.7, z), (4.0, 1.7, z - sag), 0.24, 0.24, 6)
        m.cylx("Wood", (4.0, 1.7, z - sag), (7.6, 1.7, z), 0.24, 0.24, 6)
    if not m.lod:
        for x in (1.6, 5.8):
            m.cylx("Accent", (x, 1.3, 4.2), (x + 0.1, 1.3, 2.7), 0.14, 0.05, 4)


def st_tour(m):
    """Tour d'angle de palissade (8 x 8) : fut en planches, plateforme, toit conique."""
    H = 19.0
    m.bx("Stone", 0, 0, 0, 8, 8, 1.2)
    nb = m.n(14, 8)
    for i in range(nb):
        a = i / nb * TAU
        for seg in range(3):
            lo, hi = 1.2 + seg * 5.5, 1.2 + (seg + 1) * 5.5 - 0.06
            r = 3.5 - seg * 0.12
            with m.at(4 + math.cos(a) * r, 4 + math.sin(a) * r, 0, a + math.pi / 2):
                m.bx("Wall", -0.78, -0.2 - jit(m, 0.08), lo + jit(m, 0.1), 1.56, 1.2, hi - lo)
    m.lathe("Wood", 4, 4, [(1.0, 3.2), (H - 1.0, 3.2)], nb)
    for z in (4.0, 10.0, 15.5):
        m.lathe("Trim", 4, 4, [(z, 3.85), (z + 0.35, 3.85)], nb)
    m.lathe("Wood", 4, 4, [(H - 1.5, 4.3), (H - 0.4, 4.3)], nb)
    for i in range(nb):
        a = (i + 0.5) / nb * TAU
        m.bx("Wood", 4 + math.cos(a) * 4.0 - 0.3, 4 + math.sin(a) * 4.0 - 0.3, H - 0.4, 0.6, 0.6, 1.8)
    m.lathe("Roof", 4, 4, [(H + 1.3, 5.2), (H + 2.6, 4.2), (H + 5.0, 2.2), (H + 7.0, 0.0)], nb)
    m.lathe("Accent", 4, 4, [(H + 1.2, 5.25), (H + 1.7, 5.15)], nb)
    m.cylx("Trim", (4, 4, H + 7.0), (4, 4, H + 9.0), 0.2, 0.05, 5)


def st_yurt_felt(m, cx, cy, R, ry, wh, roof_h, crown_r, eave, nrib, nd, door_w=3.2, door_h=5.4, belts=(0.2, 0.45, 0.7)):
    """Corps de yourte : plancher, mur de feutre, ceintures, bande peinte, toit conique a cordes, couronne, porte."""
    n = m.n(36, 14)
    m.lathe("Wood", cx, cy, [(0, R + 0.7), (0.5, R + 0.7)], n, ry=ry)
    m.lathe("Wall", cx, cy, [(0.45, R * 0.985), (1.2, R), (wh * 0.55, R * 1.012), (wh, R)], n, ry=ry, wob=0.01)
    for f in belts:
        z = wh * f
        m.lathe("Trim", cx, cy, [(z - 0.22, R * 1.012 + 0.16), (z + 0.22, R * 1.012 + 0.16)], n, ry=ry)
    m.lathe("Accent", cx, cy, [(wh - 1.25, R + 0.1), (wh - 0.3, R + 0.1)], n, ry=ry)
    if not m.lod:
        for i in range(nd):
            a = (i + 0.5) / nd * TAU
            yaw = math.atan2(math.sin(a) / ry, math.cos(a)) + math.pi / 2
            with m.at(cx + math.cos(a) * (R + 0.1), cy + math.sin(a) * (R + 0.1) * ry, wh - 0.78, yaw):
                m.diamond("Trim", 0, 0, 0, 0.5, 0.42, 0.14)
    z0 = wh - 0.3
    rows = [(z0 + t * (roof_h + 0.3), (R + eave) + (crown_r - (R + eave)) * t) for t in (0.0, 0.3, 0.62, 1.0)]
    m.lathe("Roof", cx, cy, rows, n, ry=ry, wob=0.006)
    m.lathe("Accent", cx, cy, [(rows[0][0] - 0.05, rows[0][1] + 0.03), (rows[0][0] + 0.5, rows[0][1] - 0.12)], n, ry=ry)
    for i in range(nrib):
        a = (i + 0.3) / nrib * TAU
        pts = [(cx + math.cos(a) * (r + 0.1), cy + math.sin(a) * (r + 0.1) * ry, z + 0.1) for z, r in rows]
        for p0, p1 in zip(pts, pts[1:]):
            m.beam("Trim", p0, p1, 0.2, 0.2)
    zt = rows[-1][0]
    m.lathe("Wood", cx, cy, [(zt - 0.1, crown_r + 0.45), (zt + 1.0, crown_r + 0.25)], n, ry=ry)
    m.lathe("Trim", cx, cy, [(zt + 0.95, crown_r - 0.2), (zt + 1.05, crown_r - 0.2)], n, ry=ry)
    m.beam("Wood", (cx - crown_r, cy, zt + 1.05), (cx + crown_r, cy, zt + 1.05), 0.38, 0.3)
    m.beam("Wood", (cx, cy - crown_r * ry, zt + 1.05), (cx, cy + crown_r * ry, zt + 1.05), 0.38, 0.3)
    yf = cy - R * ry * 0.99
    for sx in (-1, 1):
        m.bx("Wood", cx + sx * (door_w / 2 + 0.28) - 0.28, yf - 0.65, 0.5, 0.56, 1.0, door_h + 0.5)
    m.bx("Wood", cx - door_w / 2 - 0.9, yf - 0.7, door_h + 0.5, door_w + 1.8, 1.1, 0.8)
    m.bx("Accent", cx - door_w / 2 - 0.55, yf - 0.78, door_h + 0.62, door_w + 1.1, 0.16, 0.55)
    m.bx("Trim", cx - door_w / 2, yf - 0.2, 0.5, door_w, 0.9, door_h)
    for j in range(5):
        wj = door_w / 5
        m.bx("Wood", cx - door_w / 2 + j * wj + 0.03, yf - 0.4, 0.55, wj - 0.06, 0.45, door_h - 0.1 - (0.1 if j % 2 else 0.0))
    for z in (1.4, 2.9, 4.3):
        m.diamond("Accent", cx, yf - 0.4, z + 0.45, 0.55, 0.5, 0.1)
    m.bx("Wood", cx - door_w / 2 - 0.3, yf - 1.7, 0.0, door_w + 0.6, 1.3, 0.5)
    return rows


def st_tripod(m, x, y):
    for i in range(3):
        a = i / 3 * TAU + 0.5
        m.cylx("Wood", (x + math.cos(a) * 1.4, y + math.sin(a) * 1.4, 0), (x, y, 4.6), 0.16, 0.1, 5)
    m.cylx("Trim", (x, y, 4.4), (x, y, 3.2), 0.05, 0.05, 4)
    m.lathe("Trim", x, y, [(2.0, 0.5), (2.6, 0.85), (3.2, 0.95), (3.4, 0.7)], m.n(8, 6))
    m.cyl("Trim", x, y, 0, 0.35, 0.9, n=6)


def st_yourte(m):
    rows = st_yurt_felt(m, 8, 8, 6.6, 1.0, 6.0, 4.4, 2.0, 1.1, nrib=m.n(16, 8), nd=m.n(22, 10))
    zt = rows[-1][0]
    m.cylx("Trim", (9.3, 8.9, zt - 1.0), (9.3, 8.9, zt + 2.4), 0.32, 0.3, 7)
    m.cylx("Trim", (9.3, 8.9, zt + 2.4), (9.3, 8.9, zt + 3.1), 0.7, 0.0, 7)
    st_tripod(m, 13.8, 2.6)
    barrel(m, 1.6, 2.2, 0, 0.95, 1.9)
    m.bx("Wood", 1.2, 3.6, 0, 1.5, 0.9, 0.5)
    m.bx("Accent", 1.1, 3.5, 0.5, 1.7, 1.1, 0.5)


def st_grande_tente(m):
    cx, cy = 16.0, 15.5
    rows = st_yurt_felt(m, cx, cy, 14.0, 0.52, 7.4, 7.6, 3.6, 1.3, nrib=m.n(34, 12), nd=m.n(56, 16), door_w=4.2, door_h=6.2,
                        belts=(0.18, 0.4, 0.62))
    zt = rows[-1][0]
    m.prism_x("Roof", cx - 3.6, cx + 3.6, [(cy - 1.7, zt + 0.9), (cy + 1.7, zt + 0.9), (cy + 0.9, zt + 3.4), (cy - 0.9, zt + 3.4)])
    m.bx("Wood", cx - 3.9, cy - 2.1, zt + 0.4, 7.8, 0.45, 1.2)
    m.bx("Wood", cx - 3.9, cy + 1.65, zt + 0.4, 7.8, 0.45, 1.2)
    m.cylx("Trim", (cx, cy, zt + 3.4), (cx, cy, zt + 5.6), 0.22, 0.0, 6)
    yf = cy - 14.0 * 0.52 * 0.99
    for sx in (-1, 1):
        px = cx + sx * 5.2
        m.cyl("Wood", px, 3.4, 0, 9.8, 0.62, 0.55, n=m.n(8, 6))
        m.cyl("Trim", px, 3.4, 1.2, 1.55, 0.7, n=8)
        m.cyl("Trim", px, 3.4, 6.2, 6.55, 0.7, n=8)
        m.cyl("Accent", px, 3.4, 8.2, 9.0, 0.72, n=8)
        m.bx("Stone", px - 0.9, 2.5, 0, 1.8, 1.8, 0.4)
    m.bx("Wood", cx - 6.2, 2.8, 9.7, 12.4, 1.2, 1.0)
    m.slab("Roof", cx - 6.8, cx + 6.8, 1.0, 9.2, yf + 0.6, 11.6, 0.5)
    for i in range(7):
        m.slab("Accent", cx - 6.8 + i * 1.95, cx - 6.8 + i * 1.95 + 0.98, 1.0, 9.2, yf + 0.6, 11.6, 0.2, off=0.5)
    m.bx("Accent", cx - 6.8, 0.82, 8.75, 13.6, 0.3, 0.7)
    if not m.lod:
        for i in range(10):
            m.diamond("Trim", cx - 6.0 + i * 1.33, 0.82, 9.1, 0.35, 0.3, 0.1)
    for sx in (-1, 1):
        with m.at(cx + sx * 12.8 - 4, 0.0, 0.0):
            st_enseigne(m)
    for (x, y) in ((4, 5), (28, 5)):
        barrel(m, x, y, 0, 1.0, 2.0)
    m.bx("Wood", 1.5, 9.0, 0, 2.0, 1.2, 0.8)
    m.bx("Accent", 1.4, 8.9, 0.8, 2.2, 1.4, 0.55)


def st_halle(m):
    """Boutique-atelier : halle de bois sur pilotis bas, comptoir sous auvent raye, cheminee de forge, peaux."""
    kit = KIT["steppes"]
    for i in range(3):
        for j in range(2):
            with m.at(CELL * i, CELL * j, 0):
                kit["plancher"](m)
    spec = {"S": ["mur_fenetre", "mur_porte", "mur_fenetre"], "N": ["mur", "mur_fenetre", "mur"],
            "E": ["mur", "mur_fenetre"], "W": ["mur_fenetre", "mur"]}
    z0 = DECK_ST
    run_walls(m, kit, 3, 2, spec, z=z0)
    zr = z0 + WALL_H
    gable_roof(m, kit, 3, 2, zr)
    for (x, y, yaw, side) in ((0, 0, 0, 0), (16, 0, 0, 1), (24, 16, math.pi, 0), (8, 16, math.pi, 1)):
        with m.at(x, y, zr, yaw):
            st_rake(m, side)
    for x in (0.0, 24.0):
        m.beam("Wood", (x - 1.4, 8, zr + RISE_ST + 3.2), (x + 1.4, 8, zr + RISE_ST + 0.4), 0.28, 0.28)
        m.beam("Wood", (x + 1.4, 8, zr + RISE_ST + 3.2), (x - 1.4, 8, zr + RISE_ST + 0.4), 0.28, 0.28)
    with m.at(0, -8, 0):
        kit["terrasse"](m)
    with m.at(16, -8, 0):
        kit["terrasse"](m)
    with m.at(8, -8, 0):
        kit["escalier"](m)
    for px in (0.5, 7.0, 17.0, 23.4):
        m.cyl("Wood", px, -7.4, DECK_ST, DECK_ST + 10.2, 0.48, 0.42, n=m.n(7, 5))
        m.cyl("Trim", px, -7.4, DECK_ST + 1.2, DECK_ST + 1.5, 0.56, n=7)
    m.bx("Wood", -0.4, -7.9, DECK_ST + 10.2, 24.8, 1.0, 0.9)
    m.slab("Roof", -0.8, 24.8, -9.0, DECK_ST + 9.8, 0.2, DECK_ST + 12.2, 0.5)
    for i in range(12):
        m.slab("Accent", -0.8 + i * 2.13, -0.8 + i * 2.13 + 1.07, -9.0, DECK_ST + 9.8, 0.2, DECK_ST + 12.2, 0.2, off=0.5)
    m.bx("Accent", -0.8, -9.15, DECK_ST + 9.25, 25.6, 0.3, 0.75)
    if not m.lod:
        for i in range(20):
            m.diamond("Trim", -0.2 + i * 1.28, -9.15, DECK_ST + 9.6, 0.34, 0.28, 0.1)
    m.bx("Wood", 3.5, -6.2, DECK_ST, 5.5, 1.3, 3.0)
    m.bx("Wall", 3.3, -6.4, DECK_ST + 3.0, 5.9, 1.7, 0.35)
    for i in range(3):
        crate(m, 17.5 + i * 1.9, -6.6, DECK_ST, 1.7)
    barrel(m, 21.2, -4.2, DECK_ST, 1.0, 2.2)
    barrel(m, 22.7, -5.2, DECK_ST, 0.9, 2.0)
    for x in (10.0, 15.0):
        m.cyl("Wood", x, -5.5, DECK_ST, DECK_ST + 7.0, 0.22, n=5)
    m.cylx("Wood", (9.6, -5.5, DECK_ST + 6.6), (15.4, -5.5, DECK_ST + 6.6), 0.2, 0.2, 5)
    for i in range(3):
        x = 10.8 + i * 1.6
        m.prism_y("Accent" if i == 1 else "Wall", -5.75, -5.45,
                  [(x - 0.7, DECK_ST + 6.5), (x + 0.7, DECK_ST + 6.5), (x + 0.8, DECK_ST + 4.4), (x, DECK_ST + 3.4), (x - 0.8, DECK_ST + 4.3)])
    m.frust("Stone", 26.0, 5.0, 0, 1.9, 1.9, 17.0, 1.35, 1.35)
    m.frust("Stone", 26.0, 5.0, 17.0, 1.6, 1.6, 17.8, 1.6, 1.6)
    for z in (4.0, 8.0, 12.0):
        m.bx("Trim", 24.0, 3.1, z, 4.0, 3.8, 0.28)
    m.bx("Stone", 24.4, 8.8, 0, 2.6, 3.2, 1.2)
    m.bx("Trim", 24.7, 9.2, 1.2, 2.0, 1.1, 0.9)
    m.bx("Trim", 24.4, 9.35, 2.1, 2.9, 0.8, 0.5)


def st_portail(m):
    """Portail de caravanserail (cellule de 8) : montants hauts, entrait peint, auvent a bardeaux, vantaux entrouverts."""
    m.bx("Wall", 0, 0.62, 0.7, 8, 0.38, 3.1)
    for r in range(5):
        m.bx("Wall", 0.0, -m.rng.uniform(0, 0.1), 0.7 + r * 0.62, 8, 0.78, 0.56)
    for sx in (0.9, 7.1):
        m.cyl("Wood", sx, 0.35, 0, 15.0, 0.85, 0.7, n=m.n(8, 6))
        for z in (1.5, 5.0, 12.4):
            m.cyl("Trim", sx, 0.35, z, z + 0.4, 0.95, n=8)
        m.cyl("Accent", sx, 0.35, 8.6, 9.8, 0.95, n=8)
        m.frust("Wood", sx, 0.35, 15.0, 1.0, 1.0, 16.2, 0.4, 0.4)
        m.cylx("Trim", (sx, 0.35, 16.2), (sx, 0.35, 18.0), 0.35, 0.0, 6)
        m.bx("Stone", sx - 1.3, -0.95, 0, 2.6, 2.6, 0.6)
    m.bx("Wood", 0.2, -0.15, 10.4, 7.6, 1.0, 1.1)
    m.bx("Accent", 0.9, -0.3, 11.6, 6.2, 0.3, 1.2)
    for i in range(6):
        m.diamond("Trim", 1.6 + i * 1.0, -0.3, 12.2, 0.36, 0.42, 0.12)
    m.prism_y("Wall", 0.1, 0.7, [(0.7, 11.6), (7.3, 11.6), (4, 14.1)])
    m.slab("Roof", -0.4, 8.4, -1.4, 11.3, 4.0, 14.6, 0.5)
    m.bx("Wood", -0.5, -1.6, 11.0, 9.0, 0.5, 0.6)
    for sx, yaw in ((1.7, -0.9), (6.3, 0.9)):
        with m.at(sx, 1.0, 0.7, yaw):
            for j in range(3):
                m.bx("Wood", -0.9 + j * 0.62, 0, 0, 0.58, 0.5, 9.2)
            for z in (2.0, 7.0):
                m.bx("Trim", -0.95, -0.05, z, 1.9, 0.2, 0.3)


def st_caravanserail(m):
    """Batiment public : enceinte de 5 x 5 cellules, quatre tours, portail, ecuries adossees, puits, enclos."""
    kit = KIT["steppes"]
    m.bx("Stone", 0.5, 0.5, 0, 39.0, 39.0, 0.3)
    if not m.lod:
        for i in range(1, 8):
            m.bx("Trim", 0.5 + i * 4.875, 0.5, 0.3, 0.12, 39.0, 0.05)
    spec = {"S": [None, "mur", "porte", "mur_fenetre", None], "N": [None, "mur_fenetre", "mur", "mur", None],
            "E": [None, "mur", "mur_fenetre", "mur", None], "W": [None, "mur", "mur", "mur_fenetre", None]}
    run_walls(m, dict(kit, porte=st_portail), 5, 5, spec, corners=False)
    for (x, y) in ((0, 0), (32, 0), (0, 32), (32, 32)):
        with m.at(x, y, 0):
            st_tour(m)
    for sg, xw in ((1, 1.0), (-1, 39.0)):
        xp = xw + sg * 6.6
        a0, a1 = xw, xp + sg * 0.9
        ylo, yhi = 8.0, 32.0
        m.hexa("Roof", [(a0, ylo, 9.4), (a1, ylo, 7.0), (a1, yhi, 7.0), (a0, yhi, 9.4)],
               [(a0, ylo, 9.9), (a1, ylo, 7.5), (a1, yhi, 7.5), (a0, yhi, 9.9)])
        for j in range(9):
            m.cyl("Wood", xp, ylo + j * 3.0 + 0.2, 0, 7.0, 0.36, n=6)
        for j in range(4):
            yy = ylo + 3 + j * 6.0
            m.bx("Wall", xw + sg * 0.6 - (1.8 if sg < 0 else 0.0), yy, 0.3, 1.8, 3.0, 1.0)
            m.bx("Accent", xw + sg * 2.6 - (1.6 if sg < 0 else 0.0), yy + 0.2, 0.3, 1.6, 2.6, 1.2)
    m.cyl("Stone", 20, 20, 0.3, 2.4, 2.6, 2.4, n=m.n(12, 8))
    m.cyl("Trim", 20, 20, 2.3, 2.5, 1.9, n=m.n(12, 8))
    for sx in (-1, 1):
        m.cyl("Wood", 20 + sx * 2.2, 20, 2.4, 9.0, 0.3, n=6)
    m.beam("Wood", (17.6, 20, 8.6), (22.4, 20, 8.6), 0.4, 0.4)
    m.slab("Roof", 17.0, 23.0, 17.0, 8.6, 20.0, 10.4, 0.35)
    m.slab("Roof", 17.0, 23.0, 23.0, 8.6, 20.0, 10.4, 0.35)
    m.cylx("Trim", (20, 20, 8.5), (20, 20, 4.2), 0.07, 0.07, 4)
    for i in range(2):
        with m.at(10.0 + i * 8, 10.5, 0.3):
            kit["cloture"](m)
    m.bx("Wood", 26, 12, 0.3, 4.4, 1.3, 1.0)
    for i in range(3):
        crate(m, 22.2 + i * 2.1, 28.0, 0.3, 1.8)
    for (x, y) in ((14.0, 29.0), (16.5, 29.5)):
        barrel(m, x, y, 0.3, 1.0, 2.0)
    with m.at(8.0, 33.0, 0.3):
        st_enseigne(m)


KIT["steppes"] = dict(mur=st_mur, mur_porte=st_mur_porte, mur_fenetre=st_mur_fenetre, angle=st_angle, toit_pente=st_toit_pente,
                      toit_faitage=st_toit_faitage, pignon=st_pignon, escalier=st_escalier, plancher=st_plancher,
                      terrasse=st_terrasse, pilier=st_pilier, enseigne=st_enseigne, cloture=st_cloture)
reg_kit("steppes", [
    ("mur", "mur", (1, 1), "Paroi de planches aboutees, joints decales, clous, ferrures et montant central."),
    ("mur_porte", "porte", (1, 1), "Paroi avec porte a deux vantaux ferres, linteau peint de losanges, perron de pierre."),
    ("mur_fenetre", "fenetre", (1, 1), "Paroi avec fenetre a barreaux et volet de feutre releve sur etais."),
    ("angle", "angle", (1, 1), "Poteau d'angle a cerclages de fer, chapiteau peint, semelle de pierre."),
    ("toit_pente", "toit", (1, 1), "Pan de toit en bardeaux a rangees epaisses, avant-toit peint, queues de chevrons."),
    ("toit_faitage", "toit", (1, 1), "Faitage a chapeaux de bardeaux, poutre et liseret peint."),
    ("pignon", "toit", (2, 1), "Pignon de planches (16 studs de large) avec losange peint."),
    ("escalier", "escalier", (1, 1), "Escalier plein de cinq marches, joues, rampes de corde, semelle de pierre."),
    ("plancher", "terrasse", (1, 1), "Plancher sur pilotis bas (hauteur 2,4) : lambourdes, lames, cinq piles a semelle de pierre."),
    ("terrasse", "balcon", (1, 1), "Plancher sur pilotis avec garde-corps a balustres et chapeaux peints."),
    ("pilier", "pilier", (1, 1), "Totem de bois peint : bandeaux, roue solaire, queue de cheval, base de pierre."),
    ("enseigne", "enseigne", (1, 1), "Etendard de clan : deux bannieres a losanges, pique, queue de cheval, cairn et haubans."),
    ("cloture", "cloture", (1, 1), "Enclos : poteaux ligatures a pointe, trois lisses rondes, semelles de pierre."),
])
reg("steppes_yourte", "steppes", "batiment", "maison", st_yourte, (2, 2),
    "Yourte de feutre : mur lie de cordes, bande peinte a losanges, toit conique a cordes, couronne, porte peinte, poele, marmite.", PAL_YURT)
reg("steppes_grande_tente", "steppes", "batiment", "grande_maison", st_grande_tente, (4, 3),
    "Grande tente ovale du chef : lanterneau, porche a auvent raye, etendards, cordes et motifs.", PAL_YURT)
reg("steppes_halle", "steppes", "batiment", "boutique", st_halle, (3, 4),
    "Halle de bois sur pilotis bas : porche, comptoir, peaux, cheminee de forge, enclume, toit de bardeaux.")
reg("steppes_caravanserail", "steppes", "batiment", "public", st_caravanserail, (5, 5),
    "Caravanserail : enceinte de planches, quatre tours coniques, portail, ecuries, puits, enclos.")


# ----------------------------------------------------------------------------------------------
# STYLE 2 : MER DE SABLE - adobe ocre a terrasses, toits plats, auvents de toile, badgirs, souks, cites troglodytes
# ----------------------------------------------------------------------------------------------

STYLES["sable"] = dict(
    nom="Mer de Sable", biomes=["desert_dunes", "desert_rocheux", "canyons_mesas", "oasis", "salines"],
    pal=dict(Wall=(216, 170, 112), Roof=(190, 62, 46), Wood=(104, 68, 42), Stone=(178, 136, 94), Trim=(40, 124, 138),
             Accent=(230, 180, 60), Glow=(255, 196, 96), Glass=(120, 170, 180)))
PAL_SA_CLIFF = dict(STYLES["sable"]["pal"], Stone=(184, 138, 96), Wall=(224, 184, 128))


def sa_surf(m, x0, x1, z0, z1):
    """Crepi d'adobe truelle a la main : cases a profondeur irreguliere, placages tombes laissant voir la brique."""
    rng = m.rng
    cs = 1.7 / m.k
    nx, nz = max(1, round((x1 - x0) / cs)), max(1, round((z1 - z0) / cs))
    w, h = (x1 - x0) / nx, (z1 - z0) / nz
    m.bx("Wall", x0, 0.5, z0, x1 - x0, 0.5, z1 - z0)
    for i in range(nx):
        for j in range(nz):
            xa, za = x0 + i * w, z0 + j * h
            if not m.lod and rng.random() < 0.07:
                m.bx("Stone", xa + 0.05, 0.3, za + 0.05, w - 0.1, 0.4, h - 0.1)
                continue
            d = rng.uniform(0.0, 0.16)
            m.bx("Wall", xa + 0.04, -d, za + 0.04, w - 0.08, 0.62 + d, h - 0.08)


def sa_base(m, skip=None):
    segs = [(0, 8)] if not skip else [(0, skip[0]), (skip[1], 8)]
    for a, b in segs:
        m.bx("Stone", a, -0.35, 0, b - a, 1.6, 0.8)


def sa_top(m):
    m.bx("Wall", -0.05, -0.4, WALL_H - 1.0, 8.1, 1.8, 1.0)
    m.bx("Trim", -0.05, -0.43, WALL_H - 1.45, 8.1, 0.2, 0.4)
    if not m.lod:
        for x in (1, 3, 5, 7):
            m.cylx("Wood", (x, -1.3, WALL_H - 1.9), (x, 0.8, WALL_H - 1.9), 0.3, 0.3, 6)


def sa_mur(m):
    sa_base(m)
    sa_surf(m, 0, 8, 0.8, WALL_H - 1.5)
    sa_top(m)
    m.bx("Trim", 0, -0.12, 6.4, 8, 0.2, 0.3)


def arc_pts(cx, z0, r, n):
    return [(cx + math.cos(math.pi * i / n) * r, z0 + math.sin(math.pi * i / n) * r) for i in range(n + 1)]


def sa_mur_porte(m):
    ox0, ox1, zs = 2.6, 5.4, 6.4
    sa_base(m, (ox0 - 0.2, ox1 + 0.2))
    sa_top(m)
    with_opening(m, sa_surf, ox0, ox1, 0.8, zs, zt=WALL_H - 1.5)
    sa_surf(m, ox0, ox1, zs, WALL_H - 1.5)
    arc = arc_pts(4.0, zs, 1.4, m.n(8, 4))
    m.prism_y("Wood", -0.25, 0.4, [(ox0, 0.8), (ox1, 0.8)] + arc[::-1][:0] + arc[:1] + arc[1:])
    for i in range(3):
        m.bx("Trim", ox0 + 0.55 + i * 0.85, -0.28, 0.8, 0.1, 0.1, zs - 0.8 + 0.0)
    for z in (2.0, 4.6):
        m.bx("Trim", ox0, -0.3, z, 2.8, 0.1, 0.22)
        if not m.lod:
            for k in range(5):
                m.stud("Trim", ox0 + 0.35 + k * 0.52, -0.3, z + 0.11, 0.18)
    m.cylx("Trim", (4.45, -0.3, 3.6), (4.45, -0.55, 3.6), 0.24, 0.24, 8)
    for i in range(len(arc) - 1):
        (xa, za), (xb, zb) = arc[i], arc[i + 1]
        m.beam("Trim", (xa + (xa - 4) * 0.18, -0.3, za + (za - zs) * 0.18), (xb + (xb - 4) * 0.18, -0.3, zb + (zb - zs) * 0.18), 0.42, 0.5, up=(0, 1, 0))
    for sx in (ox0 - 0.45, ox1 + 0.45):
        m.bx("Trim", sx - 0.25, -0.3, 0.8, 0.5, 0.6, zs - 0.8)
    m.bx("Accent", 2.2, -0.2, 8.3, 3.6, 0.2, 0.5)
    for i in range(4):
        m.diamond("Trim", 2.65 + i * 0.9, -0.2, 8.55, 0.3, 0.3, 0.1)
    m.bx("Stone", 1.9, -1.6, 0, 4.2, 1.5, 0.5)
    m.bx("Stone", 2.3, -1.1, 0.5, 3.4, 1.0, 0.3)


def sa_mur_fenetre(m):
    ox0, ox1, oz0, oz1 = 2.8, 5.2, 5.0, 8.4
    sa_base(m)
    sa_top(m)
    with_opening(m, sa_surf, ox0, ox1, oz0, oz1, zb=0.8, zt=WALL_H - 1.5)
    m.bx("Trim", ox0, 0.55, oz0, ox1 - ox0, 0.3, oz1 - oz0)
    for i in range(1, 4):
        m.bx("Wood", ox0 + i * 0.6, 0.0, oz0, 0.15, 0.3, oz1 - oz0)
    for j in range(1, 6):
        m.bx("Wood", ox0, 0.0, oz0 + j * 0.57, ox1 - ox0, 0.3, 0.15)
    for (a, b, c, d) in ((ox0 - 0.4, oz0 - 0.4, 0.4, oz1 - oz0 + 0.8), (ox1, oz0 - 0.4, 0.4, oz1 - oz0 + 0.8)):
        m.bx("Trim", a, -0.25, b, c, 0.9, d)
    m.bx("Trim", ox0 - 0.4, -0.25, oz1, ox1 - ox0 + 0.8, 0.9, 0.4)
    m.bx("Wall", ox0 - 0.7, -0.6, oz0 - 0.7, ox1 - ox0 + 1.4, 1.0, 0.35)
    m.bx("Wall", ox0 - 0.9, -0.3, oz1 + 0.45, ox1 - ox0 + 1.8, 0.8, 0.35)
    m.bx("Trim", 0, -0.12, 6.4, ox0 - 0.45, 0.2, 0.3)
    m.bx("Trim", ox1 + 0.45, -0.12, 6.4, 8 - ox1 - 0.45, 0.2, 0.3)
    m.lathe("Accent", 4.0, -0.9, [(oz0 - 0.35, 0.3), (oz0 + 0.3, 0.5), (oz0 + 0.8, 0.3)], m.n(8, 5))


def sa_angle(m):
    n = m.n(10, 6)
    m.cyl("Stone", 0.5, 0.5, 0, 0.9, 1.5, 1.35, n=n)
    m.cyl("Wall", 0.5, 0.5, 0.9, WALL_H - 1.0, 1.25, 1.1, n=n, rot=0.3)
    m.cyl("Trim", 0.5, 0.5, 6.3, 6.7, 1.3, n=n)
    m.cyl("Wall", 0.5, 0.5, WALL_H - 1.0, WALL_H, 1.5, n=n)


def sa_parapet(m, x0, x1, y, z, hgt=2.2):
    """Parapet a merlons le long de X (face exterieure vers -Y)."""
    m.bx("Wall", x0, y, z, x1 - x0, 0.9, hgt)
    m.bx("Trim", x0, y - 0.05, z + hgt * 0.55, x1 - x0, 0.1, 0.22)
    x = x0 + 0.2
    while x < x1 - 0.8:
        m.bx("Wall", x, y - 0.05, z + hgt, 1.2, 1.0, 0.9)
        x += 2.0


def sa_toit_plat(m):
    m.bx("Wall", 0, 0, 0, 8, 8, 0.9)
    m.bx("Wall", -0.1, -0.2, 0.0, 8.2, 0.4, 0.3)
    sa_parapet(m, 0, 8, -0.3, 0.9)
    m.cylx("Wood", (6.5, -0.3, 1.4), (6.5, -1.6, 1.0), 0.28, 0.2, 6)
    if not m.lod:
        for (x, y, r) in ((1.2, 3.0, 0.7), (2.4, 4.2, 0.55), (6.4, 5.5, 0.65)):
            m.lathe("Accent", x, y, [(0.9, r * 0.6), (0.9 + r * 0.9, r), (0.9 + r * 1.7, r * 0.55), (0.9 + r * 1.9, r * 0.7)], 8)
        m.bx("Wood", 3.6, 5.6, 0.9, 1.6, 1.6, 0.18)
        m.bx("Roof", 4.0, 1.5, 0.9, 2.4, 1.5, 0.06)
        for i in range(6):
            m.bx("Stone", 0.4 + i * 1.3, 0.2, 0.9, 0.05, 7.4, 0.03)


def sa_auvent(m):
    za, zb, yb = 9.4, 7.0, -6.6
    m.slab("Roof", 0, 8, 0, za, yb, zb, 0.2)
    for i in range(0, 8, 2):
        m.slab("Accent", i + 0.02, i + 0.98, 0, za, yb, zb, 0.18, off=0.2)
    m.beam("Wood", (0, 0.1, za), (8, 0.1, za), 0.4, 0.4)
    m.beam("Wood", (0, yb, zb), (8, yb, zb), 0.3, 0.3)
    for sx in (0.3, 7.7):
        m.cyl("Wood", sx, yb + 0.3, 0, zb + 0.2, 0.28, n=6)
        m.cyl("Stone", sx, yb + 0.3, 0, 0.35, 0.55, n=6)
        m.cylx("Trim", (sx, yb + 0.3, zb + 0.1), (sx, 0.1, za), 0.07, 0.07, 4)
    for i in range(8):
        m.prism_y("Trim" if i % 2 == 0 else "Accent", yb - 0.1, yb + 0.1, [(i + 0.05, zb), (i + 0.95, zb), (i + 0.5, zb - 0.95)]) if not m.lod or i % 2 == 0 else None


def sa_badgir(m):
    m.bx("Stone", 1.2, 1.2, 0, 5.6, 5.6, 1.0)
    m.frust("Wall", 4, 4, 1.0, 2.8, 2.8, 17.0, 2.3, 2.3)
    for z, s in ((6.0, 2.62), (12.0, 2.45)):
        m.frust("Trim", 4, 4, z, s + 0.2, s + 0.2, z + 0.35, s + 0.2, s + 0.2)
    m.frust("Wall", 4, 4, 17.0, 2.55, 2.55, 17.6, 2.55, 2.55)
    m.bx("Trim", 2.7, 2.7, 17.5, 2.6, 2.6, 6.6)
    for (px, py) in ((1.45, 1.45), (5.55, 1.45), (1.45, 5.55), (5.55, 5.55)):
        m.bx("Wall", px - 0.55, py - 0.55, 17.4, 1.1, 1.1, 7.2)
    for yaw in (0, math.pi / 2, math.pi, -math.pi / 2):
        with m.at(4, 4, 0, yaw):
            for z in (18.3, 19.8, 21.3, 22.8):
                m.bx("Wall", -1.6, -2.45, z, 3.2, 0.3, 0.55)
            m.bx("Wood", -1.7, -2.5, 24.4, 3.4, 0.5, 0.3)
    m.frust("Wall", 4, 4, 24.6, 2.7, 2.7, 25.4, 3.0, 3.0)
    m.frust("Roof", 4, 4, 25.4, 3.0, 3.0, 27.6, 0.2, 0.2)
    m.cylx("Trim", (4, 4, 27.6), (4, 4, 29.2), 0.18, 0.0, 5)
    if not m.lod:
        for i in range(8):
            a = i / 8 * TAU + 0.4
            m.cylx("Wood", (4 + math.cos(a) * 2.2, 4 + math.sin(a) * 2.2, 16.3), (4 + math.cos(a) * 3.3, 4 + math.sin(a) * 3.3, 16.3), 0.22, 0.22, 5)


def sa_escalier(m):
    n = m.n(12, 6)
    d, h = 12.0 / n, 12.0 / n
    for i in range(n):
        m.bx("Wall", 0, i * d, 0, 8, d + 0.02, h * (i + 1))
        m.bx("Trim", -0.05, i * d - 0.12, h * (i + 1) - 0.1, 8.1, 0.2, 0.2)
    for x in (-0.5, 7.4):
        m.prism_x("Wall", x, x + 1.1, [(0, 0), (12, 0), (12, 13.6), (0, 1.8)])
        m.slab("Trim", x - 0.1, x + 1.2, 0, 1.8, 12, 13.6, 0.3)
    m.bx("Stone", -0.6, -0.8, 0, 9.2, 1.0, 0.4)


def sa_terrasse(m):
    """Balcon de bois : poutres a vigas, plancher, garde-corps tourne, pergola de toile."""
    for x in (1, 3, 5, 7):
        m.cylx("Wood", (x, -4.2, -0.5), (x, 1.2, -0.5), 0.34, 0.34, 6)
    m.bx("Wood", 0, -4.3, -0.2, 8, 0.5, 0.5)
    nb = m.n(10, 6)
    for i in range(nb):
        w = 8.0 / nb
        m.bx("Wall", i * w + 0.03, -4.1, 0, w - 0.06, 4.3, 0.35)
    for x in (0.3, 7.7):
        m.cyl("Wood", x, -3.9, 0.35, 9.0, 0.28, n=6)
        for z in (2.2,):
            m.cylx("Wood", (x, -3.9, z), (x, 0.0, z), 0.12, 0.12, 5)
    for x in (2.3, 4.0, 5.7):
        m.cyl("Wood", x, -3.9, 0.35, 3.0, 0.18, n=6)
    m.beam("Wood", (0, -3.9, 3.0), (8, -3.9, 3.0), 0.3, 0.3)
    for x in (1.3, 3.1, 4.9, 6.7):
        m.lathe("Wood", x, -3.9, [(0.35, 0.12), (1.4, 0.24), (2.2, 0.12), (3.0, 0.14)], 6)
    m.beam("Wood", (0, -4.0, 9.0), (8, -4.0, 9.0), 0.35, 0.35)
    m.beam("Wood", (0, 0.2, 9.0), (8, 0.2, 9.0), 0.35, 0.35)
    for x in (0.3, 2.9, 5.1, 7.7):
        m.beam("Wood", (x, -4.0, 9.1), (x, 0.2, 9.1), 0.25, 0.25)
    m.slab("Roof", 0, 8, 0.0, 9.6, -4.4, 9.3, 0.12)
    for i in range(0, 8, 2):
        m.slab("Accent", i, i + 1, 0.0, 9.6, -4.4, 9.3, 0.1, off=0.12)
    if not m.lod:
        for i in range(8):
            m.prism_y("Accent" if i % 2 else "Roof", -4.5, -4.3, [(i + 0.05, 9.3), (i + 0.95, 9.3), (i + 0.5, 8.4)])
        m.cylx("Glow", (4, -3.9, 8.9), (4, -3.9, 8.2), 0.04, 0.04, 4)
        m.lathe("Glow", 4, -3.9, [(7.5, 0.25), (7.8, 0.4), (8.2, 0.3)], 6)


def sa_pilier(m):
    n = m.n(10, 6)
    m.frust("Stone", 4, 4, 0, 1.9, 1.9, 1.0, 1.4, 1.4)
    m.cyl("Wall", 4, 4, 1.0, 10.6, 1.0, 0.88, n=n)
    for z in (2.6, 9.6):
        m.cyl("Trim", 4, 4, z, z + 0.4, 1.08, n=n)
    if not m.lod:
        for i in range(n):
            a = i / n * TAU
            m.cylx("Wall", (4 + math.cos(a) * 1.0, 4 + math.sin(a) * 1.0, 3.2), (4 + math.cos(a) * 0.98, 4 + math.sin(a) * 0.98, 9.4), 0.1, 0.1, 4)
    m.bx("Accent", 2.8, 2.8, 10.6, 2.4, 2.4, 0.5)
    m.bx("Wood", 2.3, 2.3, 11.1, 3.4, 3.4, 0.7)
    m.bx("Wood", 1.2, 3.2, 11.8, 5.6, 1.6, 0.5)
    for x in (1.8, 4.0, 6.2):
        m.diamond("Trim", x, 3.2, 11.0, 0.3, 0.3, 0.1)
    m.cylx("Trim", (4, 2.9, 10.5), (4, 2.9, 9.4), 0.04, 0.04, 4)
    m.lathe("Glow", 4, 2.9, [(8.4, 0.3), (8.8, 0.46), (9.4, 0.32)], 6)
    m.cyl("Trim", 4, 2.9, 9.4, 9.6, 0.4, n=6)


def sa_enseigne(m):
    m.bx("Stone", 0.2, 0.2, 0, 1.8, 1.8, 0.6)
    m.cyl("Wood", 1.1, 1.1, 0.6, 11.0, 0.42, 0.34, n=m.n(7, 5))
    m.beam("Wood", (1.1, 1.1, 10.0), (7.6, 1.1, 10.0), 0.3, 0.3)
    m.beam("Wood", (1.1, 1.1, 7.8), (3.4, 1.1, 9.9), 0.2, 0.2)
    for x in (3.4, 5.6):
        m.cylx("Trim", (x, 1.1, 9.9), (x, 1.1, 8.6), 0.05, 0.05, 4)
    m.bx("Wood", 3.0, 0.9, 5.6, 3.0, 0.4, 3.0)
    m.bx("Accent", 3.15, 0.74, 5.75, 2.7, 0.16, 2.7)
    m.bx("Trim", 3.3, 0.6, 5.9, 2.4, 0.16, 2.4)
    m.lathe("Accent", 4.5, 0.6, [(7.0, 0.7), (7.0, 0.7)], 10) if False else None
    m.diamond("Accent", 4.5, 0.6, 7.1, 0.85, 0.85, 0.12)
    m.diamond("Wood", 4.5, 0.48, 7.1, 0.4, 0.4, 0.1)
    if not m.lod:
        for (x, z) in ((3.4, 5.9), (5.6, 5.9), (3.4, 8.4), (5.6, 8.4)):
            m.stud("Trim", x, 0.6, z, 0.2)
    m.cylx("Trim", (7.3, 1.1, 10.0), (7.3, 1.1, 8.9), 0.05, 0.05, 4)
    m.lathe("Glow", 7.3, 1.1, [(7.7, 0.3), (8.2, 0.52), (8.9, 0.4)], 6)
    m.cyl("Trim", 7.3, 1.1, 8.9, 9.2, 0.5, 0.3, n=6)
    m.cyl("Trim", 7.3, 1.1, 7.6, 7.75, 0.34, n=6)


def sa_cloture(m):
    m.bx("Stone", -0.1, -0.2, 0, 8.2, 1.6, 0.7)
    sa_surf(m, 0, 8, 0.7, 4.0)
    m.bx("Wall", -0.1, -0.3, 4.0, 8.2, 1.7, 0.4)
    m.bx("Trim", -0.1, -0.33, 3.9, 8.2, 0.12, 0.25)
    for i in range(4):
        m.bx("Wall", 0.2 + i * 2.0, -0.1, 4.4, 1.3, 1.3, 1.0)
        m.frust("Wall", 0.85 + i * 2.0, 0.55, 5.4, 0.65, 0.65, 5.8, 0.3, 0.3)
    m.bx("Trim", 3.0, -0.25, 1.8, 2.0, 0.2, 1.6)
    m.bx("Wood", 3.15, -0.1, 1.95, 1.7, 0.2, 1.3)
    m.lathe("Accent", 4.0, -0.7, [(0.7, 0.4), (1.1, 0.62), (1.6, 0.35)], 7)


def sa_facade(m, door=True):
    """Falaise taillee : strates, portail a colonnes et arc peint, fenetres creusees, eboulis."""
    rng = m.rng
    layers = max(5, int(8 * m.k))
    lh = 16.0 / layers
    for j in range(layers):
        z = j * lh
        cuts = sorted([2.6, 5.4] + [rng.uniform(0.6, 7.4) for _ in range(rng.randint(1, 2))])
        cuts = [0.0] + [c for c in cuts if True] + [8.0]
        for a, b in zip(cuts, cuts[1:]):
            if b - a < 0.35:
                continue
            if door and a >= 2.6 - 0.01 and b <= 5.4 + 0.01 and z < 8.0:
                continue
            m.bx("Stone", a + 0.02, -rng.uniform(0, 0.5) * (0.4 + 0.6 * (j % 2)), z + 0.02, b - a - 0.04, 6.4, lh - 0.04)
    if door:
        m.bx("Stone", 2.6, 2.8, 0, 2.8, 3.6, 8.4)
        m.bx("Trim", 2.7, 2.7, 0.3, 2.6, 0.1, 7.2)
        arc = arc_pts(4.0, 6.6, 1.3, m.n(8, 4))
        m.prism_y("Wood", 2.4, 2.75, [(2.7, 0.3), (5.3, 0.3)] + arc[::-1][:0] + arc)
        for i in range(3):
            m.bx("Trim", 3.3 + i * 0.7, 2.35, 0.3, 0.1, 0.1, 6.3)
        for sx in (2.1, 5.9):
            m.cyl("Wall", sx, 0.4, 0, 8.4, 0.5, 0.46, n=m.n(8, 5))
            m.cyl("Trim", sx, 0.4, 7.9, 8.5, 0.58, n=8)
        m.bx("Wall", 1.4, -0.1, 8.4, 5.2, 1.5, 1.2)
        m.bx("Accent", 1.6, -0.2, 8.85, 4.8, 0.2, 0.45)
        for i in range(5):
            m.diamond("Trim", 2.1 + i * 1.0, -0.2, 9.07, 0.3, 0.3, 0.1)
        m.bx("Stone", 1.8, -1.5, 0, 4.4, 1.6, 0.4)
        m.bx("Stone", 2.3, -1.0, 0.4, 3.4, 1.0, 0.3)
    for x in (1.2, 5.6):
        m.bx("Trim", x, -0.14, 11.6, 1.4, 0.1, 1.9)
        m.bx("Wall", x - 0.3, -0.3, 11.3, 2.0, 0.7, 0.3)
        m.bx("Wall", x - 0.3, -0.3, 13.5, 2.0, 0.7, 0.35)
        for sx in (x - 0.3, x + 1.3):
            m.bx("Wall", sx, -0.3, 11.3, 0.35, 0.7, 2.55)
        m.bx("Wood", x + 0.65, -0.2, 11.6, 0.1, 0.1, 1.9)
    if not m.lod:
        for (x, y, s) in ((0.4, -1.0, 0.9), (6.6, -1.2, 1.2), (7.1, -0.8, 0.7)):
            m.bx("Stone", x, y, 0, s, s, s * 0.6)


def sa_parapets(m, W, D, z, skip=None):
    """Parapets sur le pourtour d'un plan W x D (face exterieure dehors). skip : {cote: (a, b)} intervalle local laisse libre."""
    skip = skip or {}
    for side, (x, y, yaw, L) in (("S", (0, 0, 0, 8 * W)), ("N", (8 * W, 8 * D, math.pi, 8 * W)),
                                 ("E", (8 * W, 0, math.pi / 2, 8 * D)), ("W", (0, 8 * D, -math.pi / 2, 8 * D))):
        if skip.get(side) == "all":
            continue
        segs = [(0.0, float(L))]
        if side in skip:
            a, b = skip[side]
            segs = [s for s in ((0.0, a), (b, float(L))) if s[1] - s[0] > 0.5]
        with m.at(x, y, z, yaw):
            for a, b in segs:
                sa_parapet(m, a, b, -0.3, 0.0)


def sa_terrace_deco(m, x, y, z):
    if m.lod:
        return
    for (dx, dy, r) in ((1.2, 1.5, 0.6), (2.5, 2.6, 0.5)):
        m.lathe("Accent", x + dx, y + dy, [(z, r * 0.6), (z + r * 0.9, r), (z + r * 1.7, r * 0.55), (z + r * 1.9, r * 0.7)], 8)
    m.bx("Roof", x + 4.0, y + 3.0, z, 2.4, 1.5, 0.07)


def sa_maison(m):
    kit = KIT["sable"]
    spec = {"S": ["mur_fenetre", "mur_porte"], "N": ["mur", "mur_fenetre"], "E": ["mur", "mur_fenetre"], "W": ["mur_fenetre", "mur"]}
    run_walls(m, kit, 2, 2, spec)
    m.bx("Wall", 0, 0, WALL_H - 1.0, 16, 16, 0.2)
    for i in range(2):
        with m.at(CELL * i, 0, WALL_H - 0.9):
            kit["toit_plat"](m)
        m.bx("Wall", CELL * i, 8, WALL_H - 1.0, 8, 8, 1.0)
    sa_parapets(m, 2, 2, WALL_H, skip={"S": "all", "E": (0, 8)})
    with m.at(0, 8, WALL_H):
        run_walls(m, kit, 1, 1, {"S": ["mur_fenetre"], "N": ["mur"], "E": ["mur_fenetre"], "W": ["mur"]})
        m.bx("Wall", 0, 0, WALL_H - 1.0, 8, 8, 1.0)
        sa_parapets(m, 1, 1, WALL_H)
    with m.at(8, 8, WALL_H):
        kit["badgir"](m)
    with m.at(8, 0, 0):
        kit["auvent"](m)
    with m.at(28, 0, 0, math.pi / 2):
        kit["escalier"](m)
    sa_terrace_deco(m, 9.0, 1.0, WALL_H)


def sa_grande_maison(m):
    kit = KIT["sable"]
    spec = {"S": ["mur_fenetre", "mur_porte", "mur_fenetre"], "N": ["mur", "mur_fenetre", "mur"],
            "E": ["mur_fenetre", "mur", "mur_fenetre"], "W": ["mur", "mur_fenetre", "mur"]}
    run_walls(m, kit, 3, 3, spec)
    for i in range(3):
        with m.at(CELL * i, 0, WALL_H - 0.9):
            kit["toit_plat"](m)
        for j in (1, 2):
            m.bx("Wall", CELL * i, CELL * j, WALL_H - 1.0, 8, 8, 1.0)
    sa_parapets(m, 3, 3, WALL_H, skip={"S": "all", "N": "all", "E": (0, 8)})
    with m.at(0, 16, WALL_H):
        run_walls(m, kit, 3, 1, {"S": ["mur_fenetre", "mur_porte", "mur_fenetre"], "N": ["mur", "mur_fenetre", "mur"],
                                 "E": ["mur_fenetre"], "W": ["mur_fenetre"]})
        m.bx("Wall", 0, 0, WALL_H - 1.0, 24, 8, 1.0)
        sa_parapets(m, 3, 1, WALL_H)
        with m.at(0, 0, WALL_H):
            kit["badgir"](m)
    with m.at(16, 8, WALL_H):
        kit["badgir"](m)
    with m.at(8, 16, WALL_H - 0.35):
        kit["terrasse"](m)
    for i in (0, 2):
        with m.at(CELL * i, 0, 0):
            kit["auvent"](m)
    with m.at(36, 0, 0, math.pi / 2):
        kit["escalier"](m)
    sa_terrace_deco(m, 1.0, 1.5, WALL_H)
    sa_terrace_deco(m, 17.0, 2.5, WALL_H)


def sa_souk(m):
    kit = KIT["sable"]
    run_walls(m, kit, 3, 2, {"N": ["mur", "mur_fenetre", "mur"], "E": ["mur", "mur"], "W": ["mur", "mur"]})
    for (x, y, yaw) in ((0, 16, -math.pi / 2), (24, 16, math.pi), (0, 0, 0), (24, 0, math.pi / 2)):
        pass
    m.bx("Stone", -1, -4, 0, 26, 4, 0.2)
    m.bx("Wall", 0, 0, WALL_H - 1.0, 24, 16, 1.0)
    for i in range(3):
        for j in range(2):
            with m.at(CELL * i, CELL * j, WALL_H - 0.9):
                kit["toit_plat"](m) if j == 0 else m.bx("Wall", 0, 0, 0, 8, 8, 0.9)
    sa_parapet(m, 0, 24, 15.3, WALL_H)
    for i in range(3):
        with m.at(CELL * i, 0, 3.2):
            kit["auvent"](m)
    # montants et comptoirs
    for px in (0.5, 8.0, 16.0, 23.5):
        m.cyl("Wood", px, -0.6, 0, 11.0, 0.45, 0.4, n=m.n(7, 5))
    m.beam("Wood", (0, -0.6, 10.9), (24, -0.6, 10.9), 0.6, 0.6)
    for i in range(3):
        x0 = 1.2 + i * 7.8
        m.bx("Wall", x0, -2.0, 0, 5.8, 2.2, 3.0)
        m.bx("Wood", x0 - 0.2, -2.2, 3.0, 6.2, 2.6, 0.35)
        m.bx("Trim", x0, -2.04, 1.4, 5.8, 0.1, 0.3)
        for k in range(4):
            r = 0.55 + (k % 2) * 0.1
            m.lathe("Accent" if k % 2 else "Wall", x0 + 0.8 + k * 1.3, -0.9, [(3.35, r * 0.6), (3.35 + r * 0.9, r), (3.35 + r * 1.7, r * 0.5), (3.35 + r * 1.9, r * 0.7)], 8)
        m.slab("Roof", x0 - 0.3, x0 + 6.1, 0.0, 9.2, -0.9, 7.8, 0.2) if False else None
        for k in range(3):
            xx = x0 + 0.5 + k * 2.0
            m.prism_y("Accent" if (i + k) % 2 else "Roof", -0.9, -0.75, [(xx, 9.8), (xx + 1.6, 9.8), (xx + 1.6, 6.2), (xx + 0.8, 5.5), (xx, 6.2)])
            for z in (8.6, 7.4):
                m.bx("Trim", xx + 0.1, -0.95, z, 1.4, 0.1, 0.2)
        m.cylx("Trim", (x0 + 5.6, -2.0, 7.0), (x0 + 5.6, -2.0, 6.2), 0.04, 0.04, 4)
        m.lathe("Glow", x0 + 5.6, -2.0, [(5.4, 0.25), (5.7, 0.42), (6.2, 0.3)], 6)
        m.cyl("Trim", x0 + 5.6, -2.0, 6.2, 6.4, 0.4, 0.2, n=6)
    for (x, y) in ((22.5, -2.6), (2.0, -3.3)):
        barrel(m, x, y, 0, 0.9, 1.9)
    with m.at(0.0, -2.0, 0.0):
        pass


def sa_cite(m):
    kit = KIT["sable"]
    # masse rocheuse arriere et tiers de falaise
    m.bx("Stone", 0, 6.0, 0, 32, 14, 24)
    for t, (n_mod, dy, z0) in enumerate(((4, 0.0, 0.0), (4, 3.5, 16.0), (2, 8.0, 32.0))):
        x_off = (32 - n_mod * 8) / 2
        for i in range(n_mod):
            with m.at(x_off + CELL * i, dy, z0):
                sa_facade(m, door=(t == 0 and i in (1, 2)) or (t == 1 and i == 1))
        m.bx("Stone", x_off, dy + 6.0, z0, n_mod * 8, 14.5 - dy, 16.0 + (2.0 if t == 2 else 0.0))
        if t < 2:
            m.bx("Wall", x_off - 0.3, dy - 0.2, z0 + 15.7, n_mod * 8 + 0.6, 0.6, 0.3)
        if t == 1:
            sa_parapet(m, x_off, x_off + n_mod * 8, dy - 3.4, z0 - 0.0, 2.0)
    # terrasse du premier palier et portique de colonnes
    m.bx("Wall", 0, -6.0, 0, 32, 6.0, 0.8)
    for i in range(4):
        with m.at(CELL * i, -6.0, 0.8):
            kit["pilier"](m)
    m.bx("Wood", -0.4, -6.2, 11.9, 32.8, 6.6, 0.8)
    m.bx("Wall", -0.4, -6.3, 12.7, 32.8, 6.9, 0.7)
    sa_parapet(m, -0.4, 32.4, -6.3, 13.4)
    for i in range(2):
        with m.at(8 + 16 * i, -6.0, 13.4):
            pass
    # grand escalier taille dans la roche
    steps(m, "Wall", 33.0, 37.0, 0.0, 0.0, 14.0, 16.0, m.n(14, 7))
    m.bx("Stone", 32.6, 0, 0, 0.5, 14, 16.0)
    for (x, y) in ((38.0, 2.0), (38.5, 7.0)):
        m.bx("Stone", x, y, 0, 1.6, 1.8, 0.9)
    for tier_z, xs in ((16.0, (3.0, 12.0, 20.0)), (32.0, (11.0, 21.0))):
        for x in xs:
            m.cylx("Trim", (x, 0, tier_z + 9.8), (x, 0, tier_z + 9.0), 0.05, 0.05, 4)
            m.lathe("Glow", x, 0.0, [(tier_z + 8.2, 0.22), (tier_z + 8.5, 0.34), (tier_z + 9.0, 0.24)], 6)
    with m.at(3.5, -3.0, 0.8):
        pass
    for x in (6.0, 26.0):
        with m.at(x - 4, 4.5, 16.0):
            pass


KIT["sable"] = dict(mur=sa_mur, mur_porte=sa_mur_porte, mur_fenetre=sa_mur_fenetre, angle=sa_angle, toit_plat=sa_toit_plat,
                    auvent=sa_auvent, badgir=sa_badgir, escalier=sa_escalier, terrasse=sa_terrasse, pilier=sa_pilier,
                    enseigne=sa_enseigne, cloture=sa_cloture, facade=sa_facade)
reg_kit("sable", [
    ("mur", "mur", (1, 1), "Paroi d'adobe crepi a la truelle, placages tombes laissant voir la brique, vigas, bande turquoise."),
    ("mur_porte", "porte", (1, 1), "Paroi avec porte voutee cloutee, arc turquoise, linteau peint, perron."),
    ("mur_fenetre", "fenetre", (1, 1), "Paroi avec fenetre a moucharabieh de bois, encadrement turquoise, pot d'ocre."),
    ("angle", "angle", (1, 1), "Pilastre rond d'angle d'adobe, socle de pierre, bague turquoise."),
    ("toit_plat", "toit", (1, 1), "Toit-terrasse : dalle, parapet a merlons, gargouille, jarres, natte, joints."),
    ("auvent", "toit", (1, 1), "Auvent de toile raye a lambrequin festonne, poteaux, haubans (face au mur, debord vers -Y)."),
    ("badgir", "tour", (1, 1), "Badgir : tour a vent de 29 studs, quatre ouvertures a lamelles, bagues, toit pyramidal."),
    ("escalier", "escalier", (1, 2), "Escalier exterieur d'adobe (douze marches, rise 12), parapets inclines, nez turquoise."),
    ("terrasse", "balcon", (1, 1), "Balcon de bois a vigas, balustres tournes, pergola de toile et lanterne."),
    ("pilier", "pilier", (1, 1), "Colonne d'adobe a cannelures, bagues, chapiteau de bois peint et lanterne."),
    ("enseigne", "enseigne", (1, 1), "Enseigne de souk sur potence : panneau peint, lanterne, chaines."),
    ("cloture", "cloture", (1, 1), "Mur bas d'adobe a creneaux, niche et jarre, base de pierre."),
    ("facade", "facade", (1, 1), "Falaise taillee : strates, portail a colonnes et arc peint, fenetres creusees, eboulis."),
])
reg("sable_maison", "sable", "batiment", "maison", sa_maison, (2, 2),
    "Maison d'adobe a terrasses etagees : auvent, escalier exterieur, badgir, jarres.")
reg("sable_grande_maison", "sable", "batiment", "grande_maison", sa_grande_maison, (3, 3),
    "Grande maison a deux niveaux : terrasses, deux auvents, badgir, escalier exterieur.")
reg("sable_souk", "sable", "batiment", "boutique", sa_souk, (3, 2),
    "Souk : etals sous auvents rayes, tapis suspendus, jarres, lanternes, toit-terrasse.")
reg("sable_cite_troglodyte", "sable", "batiment", "public", sa_cite, (4, 3),
    "Cite troglodyte : trois paliers de falaise taillee, portique de colonnes, escalier rupestre, lanternes.", PAL_SA_CLIFF)


# ----------------------------------------------------------------------------------------------
# STYLE 3 : VERTE DEMESURE - cites-temples de pierre envahies, pyramides a degres, pilotis de bambou, toits de palmes
# ----------------------------------------------------------------------------------------------

STYLES["verte"] = dict(
    nom="Verte Demesure", biomes=["jungle", "foret_bambous", "foret_nuages", "mangrove", "archipel_tropical"],
    pal=dict(Wall=(150, 154, 130), Roof=(70, 124, 50), Wood=(186, 168, 84), Stone=(108, 112, 100), Trim=(200, 152, 66),
             Accent=(54, 120, 44), Glow=(110, 236, 176), Glass=(120, 190, 170)))
PAL_VE_BAMBOU = dict(STYLES["verte"]["pal"], Wall=(206, 186, 112), Wood=(150, 148, 66), Trim=(92, 64, 40), Accent=(226, 92, 118),
                     Roof=(76, 130, 54), Stone=(118, 114, 100))
RISE_VE = 7.0
DECK_VE = 6.4


def ve_bamboo(m, x, y, z0, z1, r=0.42, node=2.2, part="Wood"):
    n = m.n(6, 5)
    m.cyl(part, x, y, z0, z1, r, r * 0.92, n=n)
    if not m.lod and m.q > 0.75:
        z = z0 + node * 0.7
        while z < z1 - 0.3:
            m.cyl(part, x, y, z, z + 0.16, r * 1.22, n=n)
            z += node


def ve_surf(m, x0, x1, z0, z1):
    """Appareil de pierre taillee : assises decalees, joints creux, mousse en haut des blocs, fissures."""
    rng = m.rng
    h0 = 1.3 / m.k
    rows = max(1, int(round((z1 - z0) / h0)))
    h = (z1 - z0) / rows
    m.bx("Stone", x0, 0.55, z0, x1 - x0, 0.45, z1 - z0)
    for r in range(rows):
        z = z0 + r * h
        x = x0 - (r % 2) * rng.uniform(0.6, 1.6)
        while x < x1 - 0.05:
            L = rng.uniform(2.0, 3.8)
            xa, xb = max(x0, x), min(x1, x + L)
            if xb - xa > 0.3:
                yf = -rng.uniform(0.0, 0.14)
                m.bx("Wall", xa + 0.04, yf, z + 0.04, xb - xa - 0.08, 0.66 - yf, h - 0.08)
                if not m.lod:
                    if rng.random() < 0.3:
                        m.bx("Accent", xa + rng.uniform(0, 0.6), yf - 0.04, z + h - 0.3, min(1.4, xb - xa - 0.5) * rng.uniform(0.5, 1), 0.34, 0.34)
                    if rng.random() < 0.05 and xb - xa > 1.5:
                        m.beam("Stone", (xa + 0.4, yf - 0.02, z + h * 0.8), (xb - 0.4, yf - 0.02, z + h * 0.2), 0.12, 0.1)
            x += L


def ve_vine(m, x, z_top, z_bot, y=-0.15, leaves=3):
    n = m.n(4, 3)
    px = x
    z = z_top
    seg = (z_top - z_bot) / n
    for i in range(n):
        nx = x + math.sin(i * 1.7 + x) * 0.35
        m.cylx("Accent", (px, y, z), (nx, y, z - seg), 0.1, 0.09, 4)
        if not m.lod and i % 2 == 0:
            m.bx("Accent", nx - 0.4, y - 0.1, z - seg - 0.2, 0.8, 0.15, 0.5)
        px, z = nx, z - seg


def ve_plinth(m):
    m.bx("Stone", -0.2, -0.45, 0, 8.4, 1.6, 0.9)
    m.bx("Wall", -0.1, -0.55, 0.9, 8.2, 1.2, 0.5)


def ve_cornice(m):
    m.bx("Stone", -0.15, -0.5, WALL_H - 1.5, 8.3, 1.7, 0.7)
    m.bx("Wall", -0.1, -0.6, WALL_H - 0.8, 8.2, 1.8, 0.8)
    if not m.lod:
        for i in range(8):
            m.bx("Trim", i + 0.3, -0.65, WALL_H - 1.15, 0.4, 0.12, 0.3)


def ve_mur_pierre(m):
    ve_plinth(m)
    ve_surf(m, 0, 8, 1.4, WALL_H - 1.5)
    ve_cornice(m)
    if not m.lod:
        m.bx("Trim", 0, -0.15, 6.0, 8, 0.12, 0.35)
        ve_vine(m, 2.2, WALL_H - 0.5, 4.0)
        ve_vine(m, 6.4, WALL_H - 0.5, 2.5)
    m.bx("Accent", 0.0, -0.58, 1.4, 2.6, 0.5, 0.45)


def ve_pierre_porte(m):
    ox0, ox1, oz1 = 2.2, 5.8, 8.6
    ve_plinth(m)
    ve_cornice(m)
    with_opening(m, ve_surf, ox0, ox1, 1.4, oz1, zb=1.4, zt=WALL_H - 1.5)
    m.bx("Stone", ox0, 0.7, 0, ox1 - ox0, 0.4, oz1)
    for i in range(2):
        m.bx("Wood", ox0 + 0.1 + i * 1.7, 0.4, 1.4, 1.6, 0.3, oz1 - 1.5)
        for z in (3.0, 5.8):
            m.bx("Trim", ox0 + 0.1 + i * 1.7, 0.1, z, 1.6, 0.12, 0.25)
            if not m.lod:
                for k in range(3):
                    m.stud("Trim", ox0 + 0.4 + i * 1.7 + k * 0.5, 0.1, z + 0.12, 0.2)
    for i, (s, hh) in enumerate(((0.0, 0.0), (0.5, 0.45), (1.0, 0.9))):
        m.bx("Wall", ox0 - 0.5 + s * 0.35, -0.5 - 0.1 * i, 1.4, 0.55, 1.4, oz1 - 1.4)
        m.bx("Wall", ox1 - 0.05 - s * 0.35, -0.5 - 0.1 * i, 1.4, 0.55, 1.4, oz1 - 1.4)
    m.bx("Wall", ox0 - 0.9, -0.7, oz1, ox1 - ox0 + 1.8, 1.7, 0.9)
    m.bx("Stone", ox0 - 0.5, -0.8, oz1 + 0.9, ox1 - ox0 + 1.0, 1.7, 0.7)
    m.diamond("Trim", 4.0, -0.7, oz1 + 0.45, 0.5, 0.35, 0.15)
    m.diamond("Glow", 4.0, -0.84, oz1 + 0.45, 0.22, 0.17, 0.08)
    for sx in (3.3, 4.7):
        m.diamond("Glow", sx, -0.84, oz1 + 1.3, 0.14, 0.1, 0.06)
    for i in range(4):
        m.bx("Stone", 1.6 - i * 0.0, -1.6 + i * 0.4, 0, 4.8 + i * 0.0, 0.6, 0.25 * (4 - i) if False else 0.2 * (4 - i))
    if not m.lod:
        ve_vine(m, 1.0, WALL_H - 0.5, 5.0)
        ve_vine(m, 7.1, WALL_H - 0.5, 3.5)


def ve_pierre_fenetre(m):
    ox0, ox1, oz0, oz1 = 2.8, 5.2, 5.0, 8.6
    ve_plinth(m)
    ve_cornice(m)
    with_opening(m, ve_surf, ox0, ox1, oz0, oz1, zb=1.4, zt=WALL_H - 1.5)
    m.bx("Stone", ox0, 0.6, oz0, ox1 - ox0, 0.4, oz1 - oz0)
    m.bx("Glow", ox0 + 0.2, 0.5, oz0 + 0.2, ox1 - ox0 - 0.4, 0.1, oz1 - oz0 - 0.4)
    n = 5
    for i in range(n):
        m.cyl("Wall", ox0 + (i + 0.5) * (ox1 - ox0) / n, 0.2, oz0, oz1, 0.2, n=6)
    for (a, b, c, d) in ((ox0 - 0.5, oz0 - 0.5, 0.5, oz1 - oz0 + 1.0), (ox1, oz0 - 0.5, 0.5, oz1 - oz0 + 1.0)):
        m.bx("Wall", a, -0.5, b, c, 1.0, d)
    m.bx("Wall", ox0 - 0.5, -0.5, oz1, ox1 - ox0 + 1.0, 1.0, 0.55)
    m.bx("Wall", ox0 - 0.7, -0.7, oz0 - 0.55, ox1 - ox0 + 1.4, 1.1, 0.4)
    m.bx("Trim", ox0 - 0.5, -0.56, oz1 + 0.15, ox1 - ox0 + 1.0, 0.1, 0.25)
    m.bx("Accent", ox0 - 0.6, -0.8, oz1 + 0.5, 1.6, 0.6, 0.5)
    if not m.lod:
        ve_vine(m, ox1 + 0.4, oz1 + 0.8, 3.0)


def ve_angle_pierre(m):
    m.bx("Stone", -0.7, -0.7, 0, 2.9, 2.9, 0.9)
    for i, z in enumerate((0.9, 4.0, 7.1)):
        s = 2.1 - 0.0 * i
        m.bx("Wall", -0.45, -0.45, z, s + 0.2, s + 0.2, 3.0)
        m.bx("Trim", -0.52, -0.52, z + 2.9, s + 0.34, s + 0.34, 0.2)
    m.bx("Wall", -0.45, -0.45, 10.1, 2.3, 2.3, 1.6)
    m.bx("Stone", -0.7, -0.7, WALL_H - 0.5, 2.9, 2.9, 0.7)
    m.diamond("Glow", 0.7, -0.45, 8.2, 0.2, 0.28, 0.1)
    if not m.lod:
        ve_vine(m, 0.2, WALL_H, 4.0, -0.5)
        m.bx("Accent", -0.7, -0.7, 0.9, 1.4, 1.2, 0.6)


def ve_nat(m, x0, x1, z0, z1):
    """Natte de bambou tressee : carres de 1,6 a barres alternees horizontales et verticales."""
    cs = 1.6 / m.k
    nx, nz = max(1, round((x1 - x0) / cs)), max(1, round((z1 - z0) / cs))
    w, h = (x1 - x0) / nx, (z1 - z0) / nz
    m.bx("Wall", x0, 0.55, z0, x1 - x0, 0.45, z1 - z0)
    for i in range(nx):
        for j in range(nz):
            xa, za = x0 + i * w, z0 + j * h
            d = m.rng.uniform(0, 0.05)
            if (i + j) % 2 == 0:
                for s in (0, 1):
                    m.bx("Wall", xa + 0.03, -0.1 - d, za + s * h / 2 + 0.03, w - 0.06, 0.7 + d, h / 2 - 0.06)
            else:
                for s in (0, 1):
                    m.bx("Wall", xa + s * w / 2 + 0.03, -0.04 - d, za + 0.03, w / 2 - 0.06, 0.64 + d, h - 0.06)


def ve_nat_frame(m, door=None):
    segs = [(0, 8)] if not door else [(0, door[0]), (door[1], 8)]
    for a, b in segs:
        m.cylx("Wood", (a, 0.1, 0.5), (b, 0.1, 0.5), 0.36, 0.36, 6)
    m.cylx("Wood", (0, 0.1, WALL_H - 0.6), (8, 0.1, WALL_H - 0.6), 0.4, 0.4, 6)
    m.cylx("Wood", (0, 0.1, 6.2), (8, 0.1, 6.2), 0.3, 0.3, 6) if not door else None
    if not m.lod:
        for x in (1.2, 4.0, 6.8):
            m.cyl("Trim", x, 0.1, WALL_H - 0.85, WALL_H - 0.35, 0.46, n=6)


def ve_natte(m):
    ve_nat_frame(m)
    ve_nat(m, 0, 8, 0.9, WALL_H - 1.0)
    ve_bamboo(m, 4.0, -0.15, 0.9, WALL_H - 1.0, 0.3)
    if not m.lod:
        for z in (3.0, 9.0):
            m.cyl("Trim", 4.0, -0.15, z, z + 0.3, 0.4, n=6)


def ve_natte_porte(m):
    ox0, ox1, oz1 = 2.4, 5.6, 8.6
    ve_nat_frame(m, (ox0 - 0.2, ox1 + 0.2))
    with_opening(m, ve_nat, ox0, ox1, 0.9, oz1, zb=0.9, zt=WALL_H - 1.0)
    m.bx("Stone", ox0, 0.7, 0.5, ox1 - ox0, 0.3, oz1)
    ve_bamboo(m, ox0 - 0.3, -0.1, 0.5, oz1 + 0.3, 0.34)
    ve_bamboo(m, ox1 + 0.3, -0.1, 0.5, oz1 + 0.3, 0.34)
    m.cylx("Wood", (ox0 - 0.5, -0.1, oz1 + 0.3), (ox1 + 0.5, -0.1, oz1 + 0.3), 0.36, 0.36, 6)
    n = m.n(12, 6)
    for i in range(n):
        x = ox0 + (i + 0.5) * (ox1 - ox0) / n
        m.cylx("Wood", (x, 0.15, oz1 + 0.1), (x, 0.15, 4.4 + (i % 3) * 0.4), 0.1, 0.1, 4)
    m.cylx("Trim", (ox0, 0.15, 6.4), (ox1, 0.15, 6.4), 0.07, 0.07, 4)
    m.bx("Wood", 1.6, -1.6, 0, 4.8, 1.4, 0.35)
    m.bx("Wood", 2.0, -1.2, 0.35, 4.0, 1.0, 0.3)
    m.slab("Roof", ox0 - 1.0, ox1 + 1.0, -0.2, oz1 + 1.8, -2.4, oz1 - 0.4, 0.3)
    if not m.lod:
        for i in range(7):
            m.cylx("Roof", (ox0 - 0.8 + i * 0.7, -2.2, oz1 - 0.45), (ox0 - 0.8 + i * 0.7 + jit(m, 0.1), -2.6, oz1 - 1.3), 0.12, 0.03, 4)


def ve_natte_fenetre(m):
    ox0, ox1, oz0, oz1 = 2.6, 5.4, 5.2, 8.6
    ve_nat_frame(m)
    with_opening(m, ve_nat, ox0, ox1, oz0, oz1, zb=0.9, zt=WALL_H - 1.0)
    m.bx("Stone", ox0, 0.6, oz0, ox1 - ox0, 0.4, oz1 - oz0)
    for x in (ox0 - 0.25, ox1 + 0.25):
        ve_bamboo(m, x, -0.1, oz0 - 0.4, oz1 + 0.4, 0.26, 1.6)
    m.cylx("Wood", (ox0 - 0.4, -0.1, oz1 + 0.4), (ox1 + 0.4, -0.1, oz1 + 0.4), 0.26, 0.26, 6)
    m.cylx("Wood", (ox0 - 0.4, -0.1, oz0 - 0.4), (ox1 + 0.4, -0.1, oz0 - 0.4), 0.26, 0.26, 6)
    m.slab("Wall", ox0 - 0.2, ox1 + 0.2, -0.3, oz1 + 0.55, -2.4, oz1 - 0.6, 0.18)
    for x in (ox0 - 0.1, ox1 + 0.1):
        m.cylx("Wood", (x, -2.3, oz1 - 0.55), (x, -0.4, oz0 + 0.3), 0.1, 0.1, 4)
    m.bx("Wood", ox0 - 0.3, -1.1, oz0 - 0.95, ox1 - ox0 + 0.6, 0.9, 0.5)
    if not m.lod:
        for i in range(4):
            m.lathe("Accent", ox0 + 0.25 + i * 0.75, -0.7, [(oz0 - 0.45, 0.2), (oz0 + 0.2, 0.42), (oz0 + 0.5, 0.0)], 6)


def ve_angle_bambou(m):
    for (x, y, r) in ((0.1, 0.1, 0.5), (0.85, 0.05, 0.42), (0.35, 0.8, 0.44)):
        ve_bamboo(m, x, y, 0, WALL_H + 0.8, r)
    for z in (2.4, 6.8, 10.6):
        m.cyl("Trim", 0.45, 0.35, z, z + 0.4, 1.0, n=7)
    m.bx("Stone", -0.7, -0.7, 0, 2.2, 2.2, 0.35)


def ve_leaf(m, k, xc, p0, p1, w0, w1, t, droop=0.0):
    """Palme : lame effilee posee sur le plan du toit de p0 (haut) a p1 (bas), (y, z)."""
    (y0, z0), (y1, z1) = p0, p1
    z1 -= droop
    dy, dz = y1 - y0, z1 - z0
    L = math.hypot(dy, dz)
    ny, nz = -dz / L, dy / L
    if nz < 0:
        ny, nz = -ny, -nz
    b = [(xc - w0 / 2, y0, z0), (xc + w0 / 2, y0, z0), (xc + w1 / 2, y1, z1), (xc - w1 / 2, y1, z1)]
    top = [(x, y + ny * t, z + nz * t) for x, y, z in b]
    m.hexa(k, b, top)


def ve_toit_palmes(m):
    """Pan de toit en palmes : rangees de frondes qui se recouvrent, effilees, tombantes ; chevrons de bambou dessous."""
    ya, za, yb, zb = -1.4, -0.95, 8.0, RISE_VE
    L = math.hypot(yb - ya, zb - za)
    m.slab("Roof", 0, 8, ya, za, yb, zb, 0.3, off=-0.2)
    rows = max(4, int(L / (1.15 / m.k)))
    h = L / rows
    fw = 1.1 / (0.55 + 0.45 * m.q)
    nf = max(4, int(round(8 / fw)))
    fw = 8.0 / nf
    for r in range(rows):
        for i in range(nf + (1 if r % 2 else 0)):
            xc = (i + (0.0 if r % 2 else 0.5)) * fw - (fw / 2 if r % 2 else 0)
            xc = max(0.2, min(7.8, xc + jit(m, 0.08)))
            s_hi = L - r * h
            s_lo = max(0.0, s_hi - h * 2.2)
            p_hi = (ya + (yb - ya) * s_hi / L, za + (zb - za) * s_hi / L)
            p_lo = (ya + (yb - ya) * s_lo / L, za + (zb - za) * s_lo / L)
            ve_leaf(m, "Roof", xc, p_hi, p_lo, fw * 1.25, fw * 0.3, 0.1 + 0.035 * r * 0.0, droop=0.25 + jit(m, 0.1))
    for x in (0.3, 2.3, 4.3, 6.3, 7.7):
        m.cylx("Wood", (x, ya + 0.3, za - 0.3), (x, yb, zb - 0.3), 0.2, 0.2, 5)
    m.cylx("Wood", (0, ya + 0.3, za - 0.1), (8, ya + 0.3, za - 0.1), 0.3, 0.3, 6)


def ve_faitage_palmes(m):
    Rz = RISE_VE
    m.cylx("Wood", (0, 0, Rz + 0.55), (8, 0, Rz + 0.55), 0.38, 0.38, 6)
    for i in range(4):
        m.prism_x("Roof", i * 2.0, i * 2.0 + 2.05, [(-1.5, Rz - 0.9), (1.5, Rz - 0.9), (0.9, Rz + 0.1), (0, Rz + 0.55), (-0.9, Rz + 0.1)])
    for i in range(4):
        x = 0.5 + i * 2.0
        m.cylx("Wood", (x, -0.5, Rz + 0.55), (x, 0.5, Rz + 0.55), 0.46, 0.46, 6, caps=True)
        m.cyl("Trim", x, 0.0, Rz + 0.1, Rz + 1.0, 0.0, n=3) if False else None
    if not m.lod:
        for i in range(5):
            m.lathe("Accent", 0.8 + i * 1.6, 0, [(Rz + 0.9, 0.2), (Rz + 1.3, 0.42), (Rz + 1.7, 0.0)], 6)


def ve_pignon(m):
    Rz = RISE_VE
    m.prism_y("Wall", 0.5, 1.0, [(0, 0), (16, 0), (8, Rz)])
    cs = 1.6 / m.k
    rows = max(2, int(Rz / cs))
    h = Rz / rows
    for r in range(rows):
        z = r * h
        w = 16 * (1 - (z + h) / Rz) + 0.6
        nb = max(1, int(w / cs))
        bw = w / nb
        for i in range(nb):
            if (i + r) % 2 == 0:
                for s in (0, 1):
                    m.bx("Wall", 8 - w / 2 + i * bw + 0.03, -0.1, z + s * h / 2 + 0.03, bw - 0.06, 0.8, h / 2 - 0.06)
            else:
                for s in (0, 1):
                    m.bx("Wall", 8 - w / 2 + i * bw + s * bw / 2 + 0.03, -0.04, z + 0.03, bw / 2 - 0.06, 0.74, h - 0.06)
    m.cylx("Wood", (-0.5, -0.4, -0.6), (8, -0.4, Rz + 0.5), 0.4, 0.4, 6)
    m.cylx("Wood", (16.5, -0.4, -0.6), (8, -0.4, Rz + 0.5), 0.4, 0.4, 6)
    m.cylx("Wood", (0, -0.3, 0.0), (16, -0.3, 0.0), 0.36, 0.36, 6)
    m.cyl("Accent", 8, -0.2, 2.0, 2.3, 1.0, n=m.n(10, 6)) if False else None
    m.lathe("Accent", 8, -0.3, [(2.0, 0.0)] , 3) if False else None
    ring = m.n(10, 6)
    for i in range(ring):
        a0, a1 = i / ring * TAU, (i + 1) / ring * TAU
        m.beam("Accent", (8 + math.cos(a0) * 0.95, -0.35, 2.2 + math.sin(a0) * 0.95), (8 + math.cos(a1) * 0.95, -0.35, 2.2 + math.sin(a1) * 0.95), 0.28, 0.3, up=(0, 1, 0))
    m.bx("Stone", 7.2, 0.45, 1.4, 1.6, 0.2, 1.6)


def ve_escalier(m):
    """Escalier de bambou (monte de 6,4) : deux limons, marches de demi-rondins, rampe."""
    n = m.n(8, 5)
    for x in (0.4, 7.6):
        m.cylx("Wood", (x, 0.0, 0.3), (x, 8.0, DECK_VE - 0.4), 0.45, 0.45, 6)
    for i in range(n):
        y = (i + 0.5) * 8.0 / n
        z = (i + 1) * DECK_VE / n - 0.25
        m.cylx("Wood", (0.2, y, z), (7.8, y, z), 0.34, 0.34, 6)
        m.bx("Wood", 0.6, y - 0.35, z - 0.18, 6.8, 0.7, 0.16)
    for x in (0.1, 7.9):
        for y in (1.0, 7.0):
            zz = 0.3 + y / 8.0 * (DECK_VE - 0.7)
            ve_bamboo(m, x, y, zz, zz + 3.6, 0.2, 1.8)
        m.cylx("Wood", (x, 1.0, 0.3 + 1.0 / 8.0 * (DECK_VE - 0.7) + 3.4), (x, 7.0, 0.3 + 7.0 / 8.0 * (DECK_VE - 0.7) + 3.4), 0.2, 0.2, 5)
    m.bx("Stone", 0.0, -0.6, 0, 8.0, 1.0, 0.3)


def ve_deck(m, rail=False):
    D = DECK_VE
    for y in (0.4, 4.0, 7.6):
        m.cylx("Wood", (0, y, D - 0.9), (8, y, D - 0.9), 0.32, 0.32, 6)
    nb = m.n(16, 8)
    w = 8.0 / nb
    for i in range(nb):
        m.bx("Wall", i * w + 0.04, -0.1, D - 0.5, w - 0.08, 8.2, 0.5 + jit(m, 0.02))
    for (x, y) in ((0, 0), (8, 0), (0, 8), (8, 8), (4, 4)):
        if not m.first(x, y):
            continue
        ve_bamboo(m, x, y, 0, D - 0.9, 0.5, 2.0)
        m.bx("Stone", x - 0.75, y - 0.75, 0, 1.5, 1.5, 0.3)
        m.cyl("Trim", x, y, D - 1.3, D - 1.0, 0.6, n=6)
    m.cylx("Wood", (0.3, 0.3, 1.0), (7.7, 0.3, 4.2), 0.16, 0.16, 5)
    m.cylx("Wood", (7.7, 0.3, 1.0), (0.3, 0.3, 4.2), 0.16, 0.16, 5)
    if rail:
        for x in (0.2, 2.1, 4.0, 5.9, 7.8):
            ve_bamboo(m, x, 0.3, D, D + 3.4, 0.2, 1.7)
        for z in (D + 1.4, D + 3.0):
            m.cylx("Wood", (0, 0.3, z), (8, 0.3, z), 0.18, 0.18, 5)
        if not m.lod:
            for i in range(7):
                x = 0.9 + i * 1.0
                m.cylx("Wood", (x - 0.4, 0.3, D + 1.4), (x + 0.4, 0.3, D + 3.0), 0.07, 0.07, 4)


def ve_plancher(m):
    ve_deck(m, False)


def ve_terrasse(m):
    ve_deck(m, True)


def ve_degre(m):
    """Gradin de pyramide (8 x 8 x 4) : quatre faces appareillees, dalle sommitale, acroteres, mousse, lianes."""
    for (x, y, yaw) in ((0, 0, 0), (8, 0, math.pi / 2), (8, 8, math.pi), (0, 8, -math.pi / 2)):
        with m.at(x, y, 0, yaw):
            ve_surf(m, 0, 8, 0.0, 4.0)
    m.bx("Stone", 1.0, 1.0, 0, 6.0, 6.0, 3.7)
    m.bx("Stone", -0.15, -0.15, 3.7, 8.3, 8.3, 0.4)
    m.bx("Wall", 0.2, 0.2, 4.0, 7.6, 7.6, 0.2)
    for (x, y) in ((0, 0), (7.0, 0), (0, 7.0), (7.0, 7.0)):
        m.bx("Trim", x + 0.1, y + 0.1, 4.0, 0.8, 0.8, 0.5)
        m.frust("Trim", x + 0.5, y + 0.5, 4.5, 0.4, 0.4, 5.1, 0.0, 0.0)
    if not m.lod:
        for i in range(8):
            m.bx("Accent", 0.1 + i * 1.0 + jit(m, 0.2), 0.2, 4.0, 0.8, 0.4, 0.28)
        m.lathe("Accent", 6.2, 5.4, [(4.0, 0.5), (4.6, 0.9), (5.2, 0.6), (5.6, 0.0)], 7, wob=0.2)
        ve_vine(m, 5.0, 4.0, 0.5)


def ve_escalier_pierre(m):
    n = m.n(8, 5)
    rng = m.rng
    d, h = 8.0 / n, 4.8 / n
    for i in range(n):
        m.bx("Wall", 0.2 + rng.uniform(0, 0.1), i * d, 0, 7.6 - rng.uniform(0, 0.2), d - 0.03, h * (i + 1))
        if not m.lod and rng.random() < 0.5:
            m.bx("Accent", 0.3 + rng.uniform(0, 5), i * d - 0.05, h * (i + 1) - 0.05, rng.uniform(0.8, 2.0), 0.4, 0.14)
    for x in (-0.6, 7.4):
        m.prism_x("Stone", x, x + 1.2, [(0, 0), (8, 0), (8, 6.4), (0, 1.6)])
        m.slab("Wall", x - 0.1, x + 1.3, 0, 1.6, 8, 6.4, 0.35)
    m.bx("Trim", -0.7, -0.4, 1.6, 1.4, 0.8, 0.3)
    m.bx("Trim", 7.3, -0.4, 1.6, 1.4, 0.8, 0.3)
    m.diamond("Glow", 0.0, -0.4, 2.5, 0.2, 0.25, 0.08) if False else None
    m.bx("Stone", -0.7, -0.5, 0, 9.4, 0.8, 0.3)


def ve_pilier_pierre(m):
    n = m.n(10, 6)
    m.bx("Stone", 2.2, 2.2, 0, 3.6, 3.6, 0.8)
    m.bx("Wall", 2.6, 2.6, 0.8, 2.8, 2.8, 0.7)
    m.cyl("Wall", 4, 4, 1.5, 10.2, 1.05, 0.95, n=n)
    for z in (3.5, 9.4):
        m.cyl("Trim", 4, 4, z, z + 0.35, 1.14, n=n)
    if not m.lod:
        k = 14
        for i in range(k):
            a0, a1 = i / k * TAU * 1.6, (i + 1) / k * TAU * 1.6
            z0, z1 = 1.8 + i * 0.5, 1.8 + (i + 1) * 0.5
            m.cylx("Accent", (4 + math.cos(a0) * 1.08, 4 + math.sin(a0) * 1.08, z0), (4 + math.cos(a1) * 1.08, 4 + math.sin(a1) * 1.08, z1), 0.1, 0.1, 4)
        m.beam("Stone", (3.3, 2.94, 5.0), (4.2, 2.94, 7.4), 0.1, 0.1)
    m.bx("Stone", 2.5, 2.5, 10.2, 3.0, 3.0, 0.9)
    m.bx("Wall", 2.2, 2.2, 11.1, 3.6, 3.6, 0.9)
    m.diamond("Glow", 4.0, 2.2, 10.7, 0.3, 0.4, 0.1)
    m.bx("Trim", 3.3, 2.1, 11.3, 1.4, 0.15, 0.4)


def ve_enseigne(m):
    """Totem-masque : mat, masque a yeux de jade, couronne de plumes, breloques."""
    m.bx("Stone", 2.8, 2.8, 0, 2.4, 2.4, 0.5)
    ve_bamboo(m, 4, 4, 0.5, 11.5, 0.34, 2.0)
    m.bx("Wood", 2.6, 3.3, 6.0, 2.8, 0.5, 3.4)
    m.bx("Accent", 2.8, 3.1, 6.2, 2.4, 0.2, 3.0)
    m.bx("Trim", 3.0, 3.0, 8.5, 2.0, 0.15, 0.4)
    for sx in (3.4, 4.6):
        m.diamond("Glow", sx, 3.05, 8.0, 0.3, 0.22, 0.1)
    m.bx("Trim", 3.45, 3.0, 6.9, 1.1, 0.15, 0.4)
    m.diamond("Trim", 4.0, 3.0, 7.5, 0.2, 0.3, 0.1)
    for i in range(7):
        a = -1.1 + i * 0.37
        m.cylx("Accent", (4 + math.sin(a) * 0.5, 3.6, 9.4), (4 + math.sin(a) * 2.6, 3.6, 9.4 + math.cos(a) * 2.4), 0.16, 0.04, 4)
    if not m.lod:
        for i in range(3):
            m.cylx("Trim", (3.0 + i * 1.0, 3.2, 6.0), (3.0 + i * 1.0, 3.2, 4.9 - (i % 2) * 0.4), 0.05, 0.05, 4)
            m.lathe("Trim", 3.0 + i * 1.0, 3.2, [(4.4 - (i % 2) * 0.4, 0.0), (4.7 - (i % 2) * 0.4, 0.25), (4.95 - (i % 2) * 0.4, 0.1)], 5)


def ve_cloture(m):
    rng = m.rng
    nst = m.n(10, 6)
    for i in range(nst):
        x = 0.35 + i * (7.3 / (nst - 1))
        top = 4.2 + rng.uniform(0, 1.2)
        ve_bamboo(m, x, 1.0, 0, top, 0.3, 2.0)
        m.cylx("Wood", (x, 1.0, top), (x, 1.0, top + 0.9), 0.28, 0.0, 6)
    for z in (1.3, 3.1):
        m.cylx("Wood", (0, 1.6, z), (8, 1.6, z), 0.2, 0.2, 5)
    if not m.lod:
        for i in range(nst):
            x = 0.35 + i * (7.3 / (nst - 1))
            for z in (1.3, 3.1):
                m.cyl("Trim", x, 1.3, z - 0.12, z + 0.12, 0.36, n=5)
    m.bx("Accent", 1.0, 0.0, 0, 6.0, 0.7, 0.5) if False else None


def ve_pont_liane(m):
    """Tablier de pont de lianes (8 x 4) : planches suspendues, deux cables, mains courantes, suspentes, flèche."""
    z0, sag = 4.0, 0.9
    n = m.n(11, 6)
    for i in range(n):
        x = i * 8.0 / n
        zz = z0 - sag * math.sin(math.pi * (i + 0.5) / n)
        m.bx("Wall", x + 0.05, 0.2, zz, 8.0 / n - 0.1, 3.6, 0.3)
    for y in (0.35, 3.65):
        pts = [(8.0 * i / 8, y, z0 - 0.15 - sag * math.sin(math.pi * i / 8)) for i in range(9)]
        for p0, p1 in zip(pts, pts[1:]):
            m.cylx("Wood", p0, p1, 0.14, 0.14, 5)
        hp = [(8.0 * i / 8, y, z0 + 3.2 - sag * 0.5 * math.sin(math.pi * i / 8)) for i in range(9)]
        for p0, p1 in zip(hp, hp[1:]):
            m.cylx("Wood", p0, p1, 0.12, 0.12, 5)
        for i in range(0, 9, 2):
            m.cylx("Trim", (pts[i][0], y, pts[i][2]), (hp[i][0], y, hp[i][2]), 0.06, 0.06, 4)
    for x in (0.0, 8.0):
        for y in (0.35, 3.65):
            ve_bamboo(m, x, y, 0, z0 + 3.6, 0.38, 2.0)
        m.bx("Stone", x - 0.8, -0.2, 0, 1.6, 4.4, 0.4)
    if not m.lod:
        for i in range(n):
            x = i * 8.0 / n + 0.6
            zz = z0 - sag * math.sin(math.pi * (i + 0.5) / n)
            if i % 3 == 0:
                m.bx("Accent", x, 1.2, zz + 0.3, 0.5, 0.3, 0.06)


def ve_bush(m, x, y, z, r, n=7):
    m.lathe("Accent", x, y, [(z, r * 0.5), (z + r * 0.45, r), (z + r * 0.95, r * 0.75), (z + r * 1.3, 0.0)], m.n(n, 5), wob=0.25)


def ve_maison_bambou(m):
    kit = KIT["verte"]
    for i in range(2):
        for j in range(2):
            with m.at(CELL * i, CELL * j, 0):
                kit["plancher"](m)
    spec = {"S": ["fenetre_natte", "porte_natte"], "N": ["mur_natte", "fenetre_natte"], "E": ["mur_natte", "fenetre_natte"],
            "W": ["fenetre_natte", "mur_natte"]}
    run_walls(m, dict(kit, angle=kit["angle_bambou"], mur=kit["mur_natte"]), 2, 2, spec, z=DECK_VE)
    zr = DECK_VE + WALL_H
    gable_roof(m, kit, 2, 2, zr, pente="toit_palmes", faite="faitage_palmes", pignon="pignon_natte")
    with m.at(0, -8, 0):
        kit["escalier"](m)
    for (x, y) in ((1.0, -1.0), (15.0, -1.0)):
        m.cyl("Wood", x, y, DECK_VE, DECK_VE + 0.8, 0.5, 0.4, n=6)
        ve_bush(m, x, y, DECK_VE + 0.7, 0.8)
    for x in (0.0, 16.0):
        m.cylx("Wood", (x - 1.2, 8, zr + RISE_VE + 3.0), (x + 1.2, 8, zr + RISE_VE + 0.3), 0.2, 0.2, 5)
        m.cylx("Wood", (x + 1.2, 8, zr + RISE_VE + 3.0), (x - 1.2, 8, zr + RISE_VE + 0.3), 0.2, 0.2, 5)
    for i in range(3):
        m.cylx("Trim", (3.0 + i * 3.0, -1.3, DECK_VE + 3.4), (3.0 + i * 3.0, -1.3, DECK_VE + 4.0), 0.05, 0.05, 4)
        m.lathe("Accent", 3.0 + i * 3.0, -1.3, [(DECK_VE + 1.8, 0.0), (DECK_VE + 2.4, 0.5), (DECK_VE + 3.4, 0.2)], 6)
    ve_bush(m, 2.0, 18.0, 0.0, 2.2)
    ve_bush(m, 14.0, 17.5, 0.0, 1.8)
    for i in range(3):
        barrel_bamboo(m, 17.5, 3 + i * 1.8, DECK_VE) if False else None


def ve_grande_maison_bambou(m):
    kit = KIT["verte"]
    W = 4
    for i in range(W):
        for j in range(2):
            with m.at(CELL * i, CELL * j, 0):
                kit["plancher"](m)
    spec = {"S": ["fenetre_natte", "mur_natte", "porte_natte", "fenetre_natte"], "N": ["mur_natte", "fenetre_natte", "fenetre_natte", "mur_natte"],
            "E": ["mur_natte", "fenetre_natte"], "W": ["fenetre_natte", "mur_natte"]}
    run_walls(m, dict(kit, angle=kit["angle_bambou"], mur=kit["mur_natte"]), W, 2, spec, z=DECK_VE)
    zr = DECK_VE + WALL_H
    gable_roof(m, kit, W, 2, zr, pente="toit_palmes", faite="faitage_palmes", pignon="pignon_natte")
    for i in (0, 3):
        with m.at(CELL * i, -8, 0):
            kit["terrasse"](m)
    for i in (1, 2):
        with m.at(CELL * i, -8, 0):
            kit["terrasse"](m) if False else kit["plancher"](m)
    with m.at(16, -16, 0):
        kit["escalier"](m)
    # auvent de palmes sur la veranda
    for px in (0.4, 7.6, 15.6, 24.4, 31.6):
        ve_bamboo(m, px, -7.4, DECK_VE, DECK_VE + 9.0, 0.34, 2.2)
    m.cylx("Wood", (0, -7.4, DECK_VE + 9.0), (32, -7.4, DECK_VE + 9.0), 0.34, 0.34, 6)
    m.slab("Roof", 0, 32, -9.2, DECK_VE + 8.4, 0.5, DECK_VE + 11.2, 0.3)
    nf = m.n(32, 12)
    for i in range(nf):
        xc = (i + 0.5) * 32.0 / nf
        ve_leaf(m, "Roof", xc, (0.2, DECK_VE + 11.0), (-9.6, DECK_VE + 8.2), 32.0 / nf * 1.3, 32.0 / nf * 0.35, 0.12, droop=0.3)
    for x in (0.0, 32.0):
        m.cylx("Wood", (x - 1.2, 8, zr + RISE_VE + 3.0), (x + 1.2, 8, zr + RISE_VE + 0.3), 0.2, 0.2, 5)
        m.cylx("Wood", (x + 1.2, 8, zr + RISE_VE + 3.0), (x - 1.2, 8, zr + RISE_VE + 0.3), 0.2, 0.2, 5)
    for i in range(5):
        m.cylx("Trim", (3.0 + i * 6.5, -8.4, DECK_VE + 8.2), (3.0 + i * 6.5, -8.4, DECK_VE + 7.2), 0.05, 0.05, 4)
        m.lathe("Glow", 3.0 + i * 6.5, -8.4, [(DECK_VE + 6.3, 0.2), (DECK_VE + 6.7, 0.34), (DECK_VE + 7.2, 0.24)], 6)
    for (x, r) in ((-1.5, 2.4), (34.0, 2.8), (12.0, 2.0)):
        ve_bush(m, x, 18.5 if x == 12.0 else 4.0, 0.0, r)


def ve_atelier(m):
    """Boutique-atelier de l'herboriste : plate-forme de pierre, pavillon de palmes sur poteaux de bambou, comptoir, herbes."""
    kit = KIT["verte"]
    m.bx("Stone", -1, -1, 0, 26, 18, 1.2)
    m.bx("Wall", -0.5, -0.5, 1.2, 25, 17, 0.5)
    for i in range(6):
        m.bx("Wall", -1.5 + i * 0.0, -3.0 + i * 0.0, 0, 0, 0, 0) if False else None
    steps(m, "Wall", 9, 15, -4.0, 0, 3.4, 1.7, 4)
    run_walls(m, dict(kit, mur=kit["mur_natte"], angle=kit["angle_bambou"]), 3, 2,
              {"N": ["mur_natte", "fenetre_natte", "mur_natte"], "E": ["mur_natte", "mur_natte"], "W": ["mur_natte", "mur_natte"]}, z=1.7)
    zr = 1.7 + WALL_H
    gable_roof(m, kit, 3, 2, zr, pente="toit_palmes", faite="faitage_palmes", pignon="pignon_natte")
    for px in (0.4, 8.0, 16.0, 23.6):
        ve_bamboo(m, px, 0.4, 1.7, 1.7 + WALL_H, 0.4, 2.2)
    m.bx("Wood", 1.0, -2.2, 1.7, 22.0, 1.4, 3.2)
    m.bx("Wall", 0.6, -2.4, 4.9, 22.8, 1.8, 0.3)
    for i in range(7):
        x = 2.0 + i * 3.0
        m.lathe("Accent" if i % 2 else "Wall", x, -1.5, [(4.9, 0.45), (5.3, 0.7), (5.9, 0.5), (6.2, 0.6)], 7)
    for i in range(10):
        x = 1.5 + i * 2.2
        m.cylx("Trim", (x, -0.9, zr - 0.3), (x, -0.9, zr - 1.4), 0.04, 0.04, 4)
        m.lathe("Accent", x, -0.9, [(zr - 3.6, 0.0), (zr - 2.8, 0.45), (zr - 1.4, 0.15)], 5, wob=0.2)
    m.lathe("Stone", 21.0, 5.0, [(1.7, 0.9), (2.4, 1.3), (3.2, 1.0)], 8)
    m.lathe("Glow", 21.0, 5.0, [(3.0, 0.8), (3.05, 0.8)], 8)
    m.cylx("Trim", (21.0, 5.0, 3.1), (21.4, 5.0, 4.4), 0.12, 0.12, 5)
    ve_bush(m, -3.5, 12.0, 0.0, 2.6)
    ve_bush(m, 27.0, 3.0, 0.0, 2.2)
    with m.at(-9, 0, 0):
        pass
    for x in (-0.2, 24.2):
        m.cylx("Wood", (x - 1.2, 8, zr + RISE_VE + 3.0), (x + 1.2, 8, zr + RISE_VE + 0.3), 0.2, 0.2, 5)
        m.cylx("Wood", (x + 1.2, 8, zr + RISE_VE + 3.0), (x - 1.2, 8, zr + RISE_VE + 0.3), 0.2, 0.2, 5)


def ve_temple(m):
    """Batiment public : pyramide a quatre degres de 40 studs, grand escalier, sanctuaire sommital, braseros, vegetation."""
    kit = KIT["verte"]
    z = 0.0
    for (S, h) in ((40, 6), (32, 6), (24, 6), (16, 6)):
        o = (40 - S) / 2
        m.bx("Stone", o + 1, o + 1, z, S - 2, S - 2, h)
        for (x, y, yaw) in ((o, o, 0), (o + S, o, math.pi / 2), (o + S, o + S, math.pi), (o, o + S, -math.pi / 2)):
            with m.at(x, y, z, yaw):
                ve_surf(m, 0, S, 0.0, h)
        m.bx("Wall", o - 0.3, o - 0.4, z + h - 0.35, S + 0.6, 0.7, 0.35)
        z += h
    steps(m, "Wall", 16, 24, -5.0, 0.0, 22.0, 24.0, m.n(24, 10))
    for x in (15.2, 24.0):
        m.prism_x("Stone", x, x + 0.8, [(-5.0, 0.0), (17.0, 0.0), (17.0, 25.5), (-5.0, 1.5)])
        m.bx("Trim", x - 0.2, -5.5, 1.5, 1.2, 1.4, 0.4)
        m.diamond("Glow", x + 0.4, -5.6, 3.2, 0.2, 0.26, 0.08)
    # sanctuaire
    with m.at(16, 16, 24.0):
        run_walls(m, dict(kit, mur=kit["mur_pierre"], angle=kit["angle_pierre"]), 1, 1,
                  {"S": ["pierre_porte"], "N": ["mur_pierre"], "E": ["pierre_fenetre"], "W": ["pierre_fenetre"]})
        for k, (s, zz) in enumerate(((5.2, 12.0), (4.2, 13.4), (3.0, 14.8))):
            m.frust("Stone", 4, 4, zz, s + 0.6, s + 0.6, zz + 1.4, s - 0.4, s - 0.4)
            m.frust("Trim", 4, 4, zz + 1.4, s - 0.35, s - 0.35, zz + 1.55, s - 0.35, s - 0.35) if False else None
        m.frust("Glow", 4, 4, 16.2, 1.0, 1.0, 17.8, 0.0, 0.0)
        m.cyl("Trim", 4, 4, 16.0, 16.3, 1.3, n=6)
    for (x, y) in ((13.0, 13.0), (27.0, 13.0), (13.0, 27.0), (27.0, 27.0)):
        m.cyl("Stone", x, y, 24.0, 25.4, 1.0, 0.8, n=m.n(8, 5))
        m.lathe("Glow", x, y, [(25.3, 0.6), (26.2, 0.5), (26.8, 0.0)], 6)
    for x in (13.4, 26.6):
        with m.at(x - 4, 3.0, 0.0):
            pass
    # lianes, racines et massifs
    rng = m.rng
    for (x, y, z0, r) in ((1.0, 1.0, 6.0, 2.6), (39.0, 1.0, 6.0, 2.4), (5.0, 5.0, 12.0, 2.0), (35.0, 5.0, 12.0, 2.2), (9.0, 9.0, 18.0, 1.6),
                          (31.0, 9.0, 18.0, 1.8), (13.0, 13.0, 24.0, 1.8), (27.0, 28.0, 24.0, 1.4), (-2.0, 20.0, 0.0, 3.0), (42.0, 22.0, 0.0, 3.2),
                          (20.0, -9.0, 0.0, 2.0)):
        ve_bush(m, x, y, z0 - 0.3, r, 8)
    if not m.lod:
        for i in range(10):
            x = rng.uniform(2, 38)
            m.cylx("Accent", (x, -0.3, 6.0), (x + rng.uniform(-1, 1), -0.3, rng.uniform(0.5, 2.5)), 0.14, 0.06, 4)
        for i in range(8):
            a = rng.uniform(0, TAU)
            m.bx("Wall", 20 + math.cos(a) * 26, 20 + math.sin(a) * 26 * 0.8 - 8 + 0, 0, rng.uniform(1.2, 2.4), rng.uniform(1.2, 2.4), rng.uniform(0.8, 1.6)) if False else None
        for (x, y) in ((6.0, -2.4), (33.0, -3.0), (36.5, 41.0), (4.0, 42.0)):
            m.bx("Wall", x, y, 0, 2.2, 1.8, 1.1)
            m.bx("Accent", x - 0.1, y - 0.1, 1.1, 1.8, 1.4, 0.3)


KIT["verte"] = dict(mur_natte=ve_natte, porte_natte=ve_natte_porte, fenetre_natte=ve_natte_fenetre, angle_bambou=ve_angle_bambou,
                    mur_pierre=ve_mur_pierre, pierre_porte=ve_pierre_porte, pierre_fenetre=ve_pierre_fenetre, angle_pierre=ve_angle_pierre,
                    toit_palmes=ve_toit_palmes, faitage_palmes=ve_faitage_palmes, pignon_natte=ve_pignon, degre=ve_degre,
                    escalier=ve_escalier, escalier_pierre=ve_escalier_pierre, plancher=ve_plancher, terrasse=ve_terrasse,
                    pilier_pierre=ve_pilier_pierre, enseigne=ve_enseigne, cloture=ve_cloture, pont_liane=ve_pont_liane)
KIT["verte"]["mur"] = ve_natte
KIT["verte"]["angle"] = ve_angle_bambou
reg_kit("verte", [
    ("mur_natte", "mur", (1, 1), "Paroi de nattes de bambou tressees (carres alternes), lisses de bambou, ligatures."),
    ("porte_natte", "porte", (1, 1), "Paroi avec entree a rideau de joncs, auvent de palmes, perron de bois."),
    ("fenetre_natte", "fenetre", (1, 1), "Paroi avec fenetre a volet de natte releve sur etais et jardiniere fleurie."),
    ("angle_bambou", "angle", (1, 1), "Poteau d'angle : trois bambous a noeuds ligatures."),
    ("mur_pierre", "mur", (1, 1), "Paroi de pierre taillee : assises decalees, joints creux, mousse, fissures, lianes, frise de bronze."),
    ("pierre_porte", "porte", (1, 1), "Portail de temple : montants en ressauts, linteau a masque et gemmes de jade, vantaux cloutes."),
    ("pierre_fenetre", "fenetre", (1, 1), "Fenetre a balustres de pierre, lueur de jade, jardiniere moussue."),
    ("angle_pierre", "angle", (1, 1), "Pilier d'angle de pierre a trois futs, bagues de bronze, gemme de jade, lianes."),
    ("toit_palmes", "toit", (1, 1), "Pan de toit en palmes : rangees de frondes effilees et tombantes, chevrons de bambou."),
    ("faitage_palmes", "toit", (1, 1), "Faitage de palmes : perche, capuchons, fleurs."),
    ("pignon_natte", "toit", (2, 1), "Pignon de nattes tressees (16 studs), arbaletriers de bambou, oculus fleuri."),
    ("degre", "toit", (1, 1), "Gradin de pyramide : quatre faces appareillees, dalle, acroteres de bronze, mousse, lianes."),
    ("escalier", "escalier", (1, 1), "Escalier de bambou (monte de 6,4) : limons, marches de demi-rondins, rampe."),
    ("escalier_pierre", "escalier", (1, 1), "Escalier de pierre (monte de 4,8) : marches irregulieres, joues, bronze, mousse."),
    ("plancher", "terrasse", (1, 1), "Plancher de lattes de bambou sur pilotis (hauteur 6,4) : solives, cinq piles, croix de Saint-Andre."),
    ("terrasse", "balcon", (1, 1), "Plancher sur pilotis avec garde-corps de bambou et croisillons."),
    ("pilier_pierre", "pilier", (1, 1), "Colonne de pierre a liane spiralee, bagues de bronze, chapiteau et gemme de jade."),
    ("enseigne", "enseigne", (1, 1), "Totem-masque : yeux de jade, couronne de plumes, breloques."),
    ("cloture", "cloture", (1, 1), "Palissade de bambou a pointes inegales, deux lisses et ligatures."),
    ("pont_liane", "pont", (1, 1), "Tablier de pont de lianes (8 de long) : planches suspendues, cables, mains courantes, fleche."),
])
reg("verte_maison_bambou", "verte", "batiment", "maison", ve_maison_bambou, (2, 3),
    "Maison de bambou sur pilotis : nattes tressees, toit de palmes, escalier, jardinieres.", PAL_VE_BAMBOU)
reg("verte_grande_maison_bambou", "verte", "batiment", "grande_maison", ve_grande_maison_bambou, (4, 4),
    "Maison longue de bambou sur pilotis : veranda a auvent de palmes, lanternes de jade, escalier.", PAL_VE_BAMBOU)
reg("verte_atelier", "verte", "batiment", "boutique", ve_atelier, (3, 3),
    "Atelier d'herboriste : plate-forme de pierre, pavillon de palmes, comptoir, jarres, herbes suspendues, mortier de jade.", PAL_VE_BAMBOU)
reg("verte_temple_degres", "verte", "batiment", "public", ve_temple, (5, 6),
    "Temple a quatre degres envahi de vegetation : grand escalier, sanctuaire de jade, braseros, racines et blocs tombes.")


# ----------------------------------------------------------------------------------------------
# STYLE 4 : BASSES-FANGES - pilotis de marais, planches grises, chaume sombre, pontons, lanternes Glow
# ----------------------------------------------------------------------------------------------

STYLES["fanges"] = dict(
    nom="Basses-Fanges", biomes=["marais_tempere", "mangrove", "vallee_fluviale", "foret_petrifiee", "jungle"],
    pal=dict(Wall=(120, 114, 100), Roof=(74, 62, 42), Wood=(70, 58, 46), Stone=(100, 104, 96), Trim=(96, 74, 62),
             Accent=(90, 118, 52), Glow=(198, 238, 112), Glass=(96, 130, 116)))
RISE_FA = 8.0
DECK_FA = 5.0


def fa_surf(m, x0, x1, z0, z1):
    """Planches verticales grises, gauchies, jointees a la va-vite, clouees, mousse au pied."""
    rng = m.rng
    bw = 0.8 / (0.55 + 0.45 * m.q)
    n = max(2, round((x1 - x0) / bw))
    w = (x1 - x0) / n
    m.bx("Wood", x0, 0.62, z0, x1 - x0, 0.4, z1 - z0)
    for i in range(n):
        x = x0 + i * w
        yf = -rng.uniform(0.0, 0.18)
        zb = z0 + rng.uniform(0, 0.12)
        if (z1 - z0) > 4.5 and rng.random() < 0.45 and not m.lod:
            zs = rng.uniform(z0 + 1.8, z1 - 1.8)
            m.bx("Wall", x + 0.03, yf, zb, w - 0.06, 0.78 - yf, zs - zb)
            m.bx("Wall", x + 0.03 + rng.uniform(-0.04, 0.04), yf + 0.05, zs + 0.02, w - 0.08, 0.72 - yf, z1 - zs - rng.uniform(0, 0.3))
        else:
            m.bx("Wall", x + 0.03, yf, zb, w - 0.06, 0.78 - yf, z1 - zb - rng.uniform(0, 0.25))
        if not m.lod and m.q > 0.6:
            m.stud("Trim", x + w / 2, yf, z0 + 0.7, 0.13)
            m.stud("Trim", x + w / 2, yf, z1 - 0.7, 0.13)
        if not m.lod and rng.random() < 0.22:
            m.bx("Accent", x + 0.05, yf - 0.05, z0, w - 0.1, 0.3, rng.uniform(0.4, 1.3))


def fa_sill(m, skip=None):
    segs = [(0, 8)] if not skip else [(0, skip[0]), (skip[1], 8)]
    for a, b in segs:
        m.bx("Wood", a, -0.22, 0, b - a, 1.35, 0.7)


def fa_top(m):
    m.bx("Wood", 0, -0.28, WALL_H - 0.8, 8, 1.5, 0.8)
    m.bx("Wood", 0, -0.2, 6.2, 8, 0.3, 0.3) if False else None


def fa_lantern(m, x, y, z, h=1.5):
    m.cylx("Trim", (x, y, z + 0.9), (x, y, z + 0.5), 0.04, 0.04, 4)
    m.lathe("Glow", x, y, [(z - h * 0.45, 0.28), (z - h * 0.1, 0.42), (z + h * 0.35, 0.3)], 6)
    m.cyl("Trim", x, y, z + h * 0.35, z + h * 0.5, 0.5, 0.2, n=6)
    m.cyl("Trim", x, y, z - h * 0.55, z - h * 0.45, 0.34, n=6)


def fa_mur(m):
    fa_sill(m)
    fa_top(m)
    fa_surf(m, 0, 8, 0.7, WALL_H - 0.8)
    m.bx("Wood", 0, -0.24, 5.8, 8, 0.28, 0.32)
    m.bx("Wood", 3.8, -0.24, 0.7, 0.4, 0.3, WALL_H - 1.5) if False else None
    if not m.lod:
        m.beam("Wood", (0.4, -0.26, 0.8), (3.6, -0.26, 5.7), 0.28, 0.3)


def fa_mur_porte(m):
    ox0, ox1, oz1 = 2.4, 5.4, 8.0
    fa_sill(m, (ox0 - 0.4, ox1 + 0.4))
    fa_top(m)
    with_opening(m, fa_surf, ox0, ox1, 0.7, oz1)
    for x in (ox0 - 0.45, ox1):
        m.bx("Wood", x, -0.3, 0.7, 0.45, 1.5, oz1 - 0.6)
    m.bx("Wood", ox0 - 0.9, -0.35, oz1, ox1 - ox0 + 1.8, 1.5, 0.7)
    n = 5
    for i in range(n):
        wj = (ox1 - ox0) / n
        zt = oz1 - 0.1 - (0.5 if i == 3 else 0.0)
        m.bx("Wall", ox0 + i * wj + 0.03, 0.15 + 0.05 * (i % 2), 0.75, wj - 0.06, 0.5, zt - 0.75)
    for z in (2.0, 6.0):
        m.bx("Trim", ox0, -0.05, z, ox1 - ox0, 0.2, 0.3)
        if not m.lod:
            m.stud("Trim", ox0 + 0.3, -0.05, z + 0.15, 0.2)
            m.stud("Trim", ox1 - 0.3, -0.05, z + 0.15, 0.2)
    m.cylx("Trim", (ox0 + 2.4, -0.05, 4.2), (ox0 + 2.4, -0.4, 4.2), 0.22, 0.22, 6)
    m.bx("Wood", 1.6, -1.6, 0, 4.4, 1.6, 0.35)
    m.bx("Accent", 1.6, -1.6, 0.35, 1.2, 0.8, 0.12)
    m.beam("Wood", (6.4, 0.0, 7.0), (6.4, -1.5, 7.0), 0.25, 0.25)
    fa_lantern(m, 6.4, -1.5, 5.8)


def fa_mur_fenetre(m):
    ox0, ox1, oz0, oz1 = 2.8, 5.2, 5.0, 8.2
    fa_sill(m)
    fa_top(m)
    with_opening(m, fa_surf, ox0, ox1, oz0, oz1)
    m.bx("Glass", ox0, 0.5, oz0, ox1 - ox0, 0.12, oz1 - oz0)
    m.bx("Wood", ox0 + (ox1 - ox0) / 2 - 0.08, 0.3, oz0, 0.16, 0.3, oz1 - oz0)
    m.bx("Wood", ox0, 0.3, (oz0 + oz1) / 2 - 0.08, ox1 - ox0, 0.3, 0.16)
    m.bx("Wood", ox0 - 0.35, -0.3, oz0 - 0.35, 0.35, 1.3, oz1 - oz0 + 0.7)
    m.bx("Wood", ox1, -0.3, oz0 - 0.35, 0.35, 1.3, oz1 - oz0 + 0.7)
    m.bx("Wood", ox0 - 0.35, -0.3, oz1, ox1 - ox0 + 0.7, 1.3, 0.38)
    m.bx("Wood", ox0 - 0.6, -0.7, oz0 - 0.65, ox1 - ox0 + 1.2, 1.0, 0.32)
    m.bx("Accent", ox0 - 0.2, -0.75, oz0 - 0.35, 1.8, 0.8, 0.22)
    for (hx, yaw, sx) in ((ox0 - 0.38, 1.05, -1), (ox1 + 0.38, -1.05, 1)):
        with m.at(hx, -0.3, 0, yaw):
            a = -1.2 if sx < 0 else 0.0
            m.bx("Wall", a, 0, oz0 - 0.2, 1.2, 0.22, oz1 - oz0 + 0.4)
            m.bx("Trim", a, -0.03, oz0 + 0.5, 1.2, 0.14, 0.25)
            m.bx("Trim", a, -0.03, oz1 - 0.6, 1.2, 0.14, 0.25)


def fa_angle(m):
    m.cyl("Wood", 0.5, 0.5, 0, WALL_H + 0.3, 0.85, 0.7, n=m.n(8, 5), rot=0.2)
    for z in (1.5, 5.5, 10.0):
        m.cyl("Trim", 0.5, 0.5, z, z + 0.3, 0.9, n=m.n(8, 5))
    m.beam("Wood", (0.5, 0.5, 4.0), (2.6, 2.6, 0.3), 0.3, 0.3) if False else None
    m.cyl("Accent", 0.5, 0.5, 0, 0.9, 1.0, 0.8, n=m.n(8, 5))
    if not m.lod:
        m.cylx("Trim", (0.5, 0.5, WALL_H - 0.5), (1.4, 0.1, WALL_H - 2.0), 0.05, 0.05, 4)


def fa_toit_chaume(m):
    """Pan de chaume sombre, tres incline : bottes superposees a bord irregulier, liens, plaques de mousse."""
    ya, za, yb, zb = -1.7, -1.6, 8.0, RISE_FA
    L = math.hypot(yb - ya, zb - za)
    m.slab("Roof", 0, 8, ya, za, yb, zb, 0.7, off=-0.35)
    rows = max(4, int(L / (1.25 / m.k)))
    h = L / rows
    bw = 0.9 / (0.55 + 0.45 * m.q)
    nb = max(4, int(round(8 / bw)))
    bw = 8.0 / nb
    for r in range(rows):
        for i in range(nb + (1 if r % 2 else 0)):
            xc = (i + (0.0 if r % 2 else 0.5)) * bw
            xc = max(0.2, min(7.8, xc + jit(m, 0.05)))
            s_hi = L - r * h
            s_lo = max(0.0, s_hi - h * 1.9 - (m.rng.uniform(0, 0.5) if r == rows - 1 else 0))
            p_hi = (ya + (yb - ya) * s_hi / L, za + (zb - za) * s_hi / L)
            p_lo = (ya + (yb - ya) * s_lo / L, za + (zb - za) * s_lo / L)
            ve_leaf(m, "Roof", xc, p_hi, p_lo, bw * 1.2, bw * 0.75, 0.32 + 0.02 * (r % 3), droop=0.0)
    if not m.lod:
        for r in range(2, rows, 3):
            s = L - r * h - 0.1
            y, z = ya + (yb - ya) * s / L, za + (zb - za) * s / L
            m.cylx("Wood", (0, y, z + 0.4), (8, y, z + 0.4), 0.1, 0.1, 4)
        for k in range(3):
            x = m.rng.uniform(0.5, 6.0)
            s = m.rng.uniform(2.5, L - 2)
            y, z = ya + (yb - ya) * s / L, za + (zb - za) * s / L
            m.slab("Accent", x, x + m.rng.uniform(1.0, 2.2), y, z + 0.1, y + 0.8, z + 0.1 + 0.8 * (zb - za) / (yb - ya), 0.14, off=0.4)
    m.bx("Wood", -0.1, -1.95, -1.65, 8.2, 0.4, 0.45)


def fa_toit_faitage(m):
    Rz = RISE_FA
    for i in range(4):
        e = (i % 2) * 0.12
        m.prism_x("Roof", i * 2.0, i * 2.0 + 2.05, [(-1.5 - e, Rz - 1.2), (1.5 + e, Rz - 1.2), (0.9, Rz + 0.5), (0, Rz + 1.0), (-0.9, Rz + 0.5)])
    m.cylx("Wood", (0, 0, Rz + 0.9), (8, 0, Rz + 0.9), 0.3, 0.3, 5)
    for x in (1.0, 3.0, 5.0, 7.0):
        m.cylx("Wood", (x, -1.4, Rz - 0.5), (x, 1.4, Rz - 0.5), 0.12, 0.12, 4)
    if not m.lod:
        for i in range(5):
            m.lathe("Accent", 0.8 + i * 1.6 + jit(m, 0.3), 0, [(Rz + 0.8, 0.2), (Rz + 1.2, 0.4), (Rz + 1.5, 0.0)], 5)


def fa_pignon(m):
    Rz = RISE_FA
    m.prism_y("Wood", 0.5, 1.0, [(0, 0), (16, 0), (8, Rz)])
    rng = m.rng
    n = max(6, int(16 / (0.85 / m.k)))
    w = 16.0 / n
    for i in range(n):
        x0 = i * w
        xm = x0 + w / 2
        top = Rz * (1 - abs(xm - 8) / 8) - 0.15
        if top < 0.4:
            continue
        yf = -rng.uniform(0, 0.15)
        m.bx("Wall", x0 + 0.03, yf, 0.0, w - 0.06, 0.8 - yf, top)
    m.beam("Wood", (-0.5, -0.35, -0.7), (8, -0.35, Rz + 0.5), 0.5, 0.9, up=(0, 1, 0))
    m.beam("Wood", (16.5, -0.35, -0.7), (8, -0.35, Rz + 0.5), 0.5, 0.9, up=(0, 1, 0))
    m.bx("Wood", 0, -0.3, -0.05, 16, 0.9, 0.5)
    m.cyl("Wood", 8, -0.1, 3.0, 3.0, 0.0) if False else None
    ring = m.n(10, 6)
    m.bx("Glass", 7.3, -0.05, 2.5, 1.4, 0.1, 1.4)
    for (a, b, c, d) in ((6.95, 2.15, 2.1, 0.35), (8.65, 2.15, 0.35, 2.1)):
        pass
    m.bx("Wood", 6.9, -0.3, 2.1, 2.2, 0.4, 0.3)
    m.bx("Wood", 6.9, -0.3, 3.9, 2.2, 0.4, 0.3)
    m.bx("Wood", 6.9, -0.3, 2.1, 0.3, 0.4, 2.1)
    m.bx("Wood", 8.8, -0.3, 2.1, 0.3, 0.4, 2.1)


def fa_escalier(m):
    n = m.n(8, 5)
    for x in (0.2, 7.2):
        m.beam("Wood", (x + 0.3, 0.0, 0.3), (x + 0.3, 8.0, DECK_FA - 0.1), 0.6, 0.5)
    for i in range(n):
        y = i * 8.0 / n
        z = (i + 1) * DECK_FA / n - 0.2
        m.bx("Wall", 0.0 + jit(m, 0.05), y, z - 0.1, 8.0, 8.0 / n - 0.1, 0.3)
        if not m.lod and i % 2 == 0:
            m.bx("Accent", 0.5 + jit(m, 0.3), y, z + 0.18, 2.0, 0.5, 0.06)
    for x in (0.0, 7.9):
        for y in (0.8, 7.2):
            zz = 0.3 + y / 8 * (DECK_FA - 0.4)
            m.cyl("Wood", x + 0.1, y, zz, zz + 3.3, 0.18, n=5)
        m.cylx("Trim", (x + 0.1, 0.8, 0.3 + 0.1 * (DECK_FA - 0.4) + 3.1), (x + 0.1, 7.2, 0.3 + 0.9 * (DECK_FA - 0.4) + 3.1), 0.07, 0.07, 4)
    m.bx("Wood", 0.3, -0.8, 0, 7.4, 1.0, 0.35)


def fa_deck(m, rail=False, z=None):
    D = DECK_FA if z is None else z
    for y in (0.4, 4.0, 7.6):
        m.bx("Wood", 0, y, D - 1.0, 8, 0.6, 0.6)
    nb = m.n(10, 6)
    w = 8.0 / nb
    for i in range(nb):
        if not m.lod and m.rng.random() < 0.05:
            continue
        m.bx("Wall", 0.0 + jit(m, 0.04), i * w + 0.03, D - 0.45, 8.0, w - 0.06, 0.45)
    m.bx("Wood", -0.1, -0.15, D - 1.15, 8.2, 0.5, 0.7)
    for (x, y) in ((0, 0), (8, 0), (0, 8), (8, 8), (4, 4)):
        if not m.first(x, y):
            continue
        m.cyl("Wood", x, y, 0, D - 1.0, 0.55, 0.45, n=m.n(7, 5), rot=0.3)
        m.cyl("Accent", x, y, 0, 1.0, 0.62, 0.52, n=m.n(7, 5), rot=0.3)
        m.cyl("Trim", x, y, D - 1.7, D - 1.35, 0.52, n=6)
    m.beam("Wood", (0.3, 0.3, 1.0), (7.7, 0.3, D - 1.3), 0.25, 0.25)
    m.beam("Wood", (7.7, 0.3, 1.0), (0.3, 0.3, D - 1.3), 0.25, 0.25)
    if rail:
        for x in (0.2, 2.1, 4.0, 5.9, 7.8):
            m.cyl("Wood", x, 0.25, D, D + 3.2, 0.2, 0.18, n=5)
        for zz in (D + 1.2, D + 2.8):
            m.cylx("Trim", (0, 0.25, zz), (8, 0.25, zz), 0.09, 0.09, 4)
        m.cylx("Wood", (0, 0.25, D + 3.2), (8, 0.25, D + 3.2), 0.16, 0.16, 5)


def fa_plancher(m):
    fa_deck(m, False)


def fa_terrasse(m):
    fa_deck(m, True)


def fa_ponton(m):
    """Ponton (8 x 4) : planches a espaces, piles croisees, taquets, cordage, poteau d'amarrage, lanterne."""
    z = 1.8
    n = m.n(10, 6)
    w = 8.0 / n
    for i in range(n):
        if not m.lod and i == 4:
            m.bx("Wall", i * w + 0.03, 0.0, z - 0.25, w * 0.4, 4.0, 0.25)
            continue
        m.bx("Wall", i * w + 0.04, 0.0, z - 0.25 + jit(m, 0.03), w - 0.08, 4.0, 0.25)
    for y in (0.4, 3.6):
        m.bx("Wood", 0, y - 0.25, z - 0.7, 8, 0.5, 0.45)
    for x in (0.4, 4.0, 7.6):
        for y in (0.4, 3.6):
            m.cyl("Wood", x, y, -1.5, z + 0.4, 0.38, 0.32, n=m.n(6, 5))
            m.cyl("Accent", x, y, -1.5, 0.3, 0.42, 0.34, n=m.n(6, 5))
    m.beam("Wood", (0.4, 0.4, -0.8), (4.0, 3.6, z - 0.7), 0.18, 0.18)
    m.beam("Wood", (4.0, 0.4, -0.8), (0.4, 3.6, z - 0.7), 0.18, 0.18)
    m.cyl("Wood", 7.6, 0.4, z, z + 3.0, 0.32, 0.28, n=6)
    m.cyl("Trim", 7.6, 0.4, z + 2.2, z + 2.5, 0.4, n=6)
    if not m.lod:
        m.bx("Trim", 2.4, 0.5, z, 0.7, 0.4, 0.3)
        m.lathe("Wood", 3.4, 3.1, [(z, 0.7), (z + 0.3, 0.7), (z + 0.35, 0.3)], 8)
        fa_lantern(m, 0.4, 3.6, z + 3.2) if False else None
    m.cylx("Trim", (7.6, 0.4, z + 2.2), (5.0, 0.4, z + 0.1), 0.08, 0.08, 4)


def fa_pilotis(m):
    """Faisceau de pieux de marais : trois piles liees, croix, anneau d'amarrage, algues."""
    for (x, y, r, h) in ((3.4, 3.6, 0.7, 9.0), (4.8, 4.2, 0.6, 7.6), (4.0, 5.0, 0.55, 8.4)):
        m.cyl("Wood", x, y, 0, h, r, r * 0.75, n=m.n(7, 5), rot=x)
        m.cyl("Accent", x, y, 0, 1.5, r * 1.08, r * 0.95, n=m.n(7, 5), rot=x)
    for z in (3.0, 6.0):
        m.cyl("Trim", 4.1, 4.3, z, z + 0.35, 1.5, n=7)
    m.beam("Wood", (1.0, 4.0, 0.5), (4.0, 4.0, 5.5), 0.3, 0.3)
    m.beam("Wood", (7.0, 4.0, 0.5), (4.0, 4.0, 5.5), 0.3, 0.3)
    m.cylx("Trim", (4.1, 3.0, 4.8), (4.1, 2.6, 4.8), 0.5, 0.5, 8)
    m.bx("Stone", 2.2, 2.4, 0, 3.8, 3.8, 0.3)


def fa_enseigne(m):
    m.cyl("Wood", 1.0, 1.0, 0, 11.0, 0.5, 0.4, n=m.n(7, 5))
    m.cyl("Accent", 1.0, 1.0, 0, 1.2, 0.58, 0.5, n=7)
    m.beam("Wood", (1.0, 1.0, 10.2), (7.2, 1.0, 10.2), 0.3, 0.3)
    m.beam("Wood", (1.0, 1.0, 8.2), (3.0, 1.0, 10.1), 0.2, 0.2)
    m.cylx("Trim", (3.6, 1.0, 10.1), (3.6, 1.0, 8.8), 0.05, 0.05, 4)
    m.cylx("Trim", (6.0, 1.0, 10.1), (6.0, 1.0, 8.8), 0.05, 0.05, 4)
    m.prism_y("Wall", 0.8, 1.2, [(3.1, 7.6), (6.5, 7.6), (6.9, 8.4), (6.5, 8.8), (3.1, 8.8)])
    m.prism_y("Accent", 0.6, 0.8, [(3.4, 7.8), (6.0, 7.8), (6.5, 8.2), (6.0, 8.6), (3.4, 8.6)])
    m.diamond("Trim", 4.2, 0.6, 8.2, 0.5, 0.2, 0.1)
    m.prism_y("Trim", 0.55, 0.65, [(4.7, 8.2), (5.4, 8.5), (5.9, 8.2), (5.4, 7.95)])
    fa_lantern(m, 7.2, 1.0, 9.0)


def fa_cloture(m):
    """Cloture a filets : poteaux, filet tendu, flotteurs, casiers."""
    for x in (0.3, 4.0, 7.7):
        m.cyl("Wood", x, 1.0, 0, 5.2, 0.34, 0.28, n=m.n(6, 5))
        m.cyl("Trim", x, 1.0, 4.2, 4.45, 0.38, n=6)
    for z in (4.5, 1.6):
        m.cylx("Trim", (0.3, 1.0, z), (7.7, 1.0, z - 0.2), 0.08, 0.08, 4)
    nn = m.n(10, 5)
    for i in range(nn):
        x = 0.3 + i * 7.4 / (nn - 1)
        m.cylx("Trim", (x, 1.0, 4.5), (x + 0.1, 1.0, 1.5), 0.035, 0.035, 3)
    for j in range(1, 4):
        z = 1.6 + j * 0.7
        m.cylx("Trim", (0.3, 1.0, z), (7.7, 1.0, z - 0.1), 0.035, 0.035, 3)
    if not m.lod:
        for x in (1.2, 2.8, 5.1, 6.5):
            m.lathe("Wood", x, 0.7, [(3.8, 0.0), (4.0, 0.32), (4.4, 0.0)], 5)
        m.lathe("Wood", 2.0, 2.2, [(0, 0.8), (0.9, 0.9), (1.5, 0.0)], 6)
        m.cyl("Accent", 6.4, 2.0, 0, 0.5, 0.6, 0.5, n=6)


def fa_lanterne(m):
    m.cyl("Wood", 4, 4, 0, 10.0, 0.45, 0.32, n=m.n(7, 5))
    m.cyl("Accent", 4, 4, 0, 1.3, 0.52, 0.45, n=7)
    m.beam("Wood", (4, 4, 9.6), (6.0, 4, 9.6), 0.22, 0.22)
    m.beam("Wood", (4, 4, 8.0), (5.4, 4, 9.5), 0.16, 0.16)
    fa_lantern(m, 5.9, 4.0, 8.4, 1.8)
    m.bx("Stone", 3.0, 3.0, 0, 2.0, 2.0, 0.3)
    m.cyl("Trim", 4, 4, 3.0, 3.3, 0.5, n=6)
    if not m.lod:
        m.cylx("Trim", (4.45, 4.0, 3.2), (6.0, 4.0, 1.0), 0.05, 0.05, 4)


def fa_skiff(m, x, y, z, yaw=0.0, L=7.0):
    with m.at(x, y, z, yaw):
        hw = 1.3
        m.hexa("Wood", [(-L / 2 + 0.8, -0.5, 0.0), (L / 2 - 0.8, -0.5, 0.0), (L / 2 - 0.8, 0.5, 0.0), (-L / 2 + 0.8, 0.5, 0.0)],
               [(-L / 2, -hw, 1.3), (L / 2, -hw, 1.3), (L / 2, hw, 1.3), (-L / 2, hw, 1.3)])
        m.bx("Wall", -L / 2 + 0.6, -hw + 0.3, 1.2, L - 1.2, 2 * hw - 0.6, 0.1)
        m.bx("Wall", -0.4, -hw, 1.3, 0.8, 2 * hw, 0.22)
        m.bx("Trim", -L / 2, -hw, 1.2, L, 0.12, 0.18)
        m.bx("Trim", -L / 2, hw - 0.12, 1.2, L, 0.12, 0.18)
        m.cylx("Wood", (-1.0, -hw, 2.0), (1.2, -hw - 2.4, 0.6), 0.1, 0.1, 4)


def fa_cabane(m):
    kit = KIT["fanges"]
    for i in range(2):
        for j in range(2):
            with m.at(CELL * i, CELL * j, 0):
                kit["plancher"](m)
    spec = {"S": ["mur_fenetre", "mur_porte"], "N": ["mur", "mur_fenetre"], "E": ["mur", "mur_fenetre"], "W": ["mur_fenetre", "mur"]}
    run_walls(m, kit, 2, 2, spec, z=DECK_FA)
    zr = DECK_FA + WALL_H
    gable_roof(m, kit, 2, 2, zr, pente="toit_chaume", faite="toit_faitage")
    with m.at(8, -8, 0):
        kit["escalier"](m)
    for x in (0.0, 16.0):
        m.cylx("Wood", (x - 1.3, 8, zr + RISE_FA + 3.0), (x + 1.3, 8, zr + RISE_FA + 0.4), 0.17, 0.17, 5)
        m.cylx("Wood", (x + 1.3, 8, zr + RISE_FA + 3.0), (x - 1.3, 8, zr + RISE_FA + 0.4), 0.17, 0.17, 5)
    barrel(m, 14.8, -1.2, DECK_FA, 1.0, 2.1, "Wood", "Trim")
    crate(m, 12.4, -1.5, DECK_FA, 1.6, "Wall", "Trim")
    with m.at(-8, 4, 0):
        kit["ponton"](m)
    fa_skiff(m, -5.0, 8.0, -0.2, 0.2)
    with m.at(0, 16.5, 0):
        pass
    m.cylx("Trim", (-2.0, 6.0, 1.9), (0.3, 4.0, DECK_FA - 1.4), 0.07, 0.07, 4)


def fa_grande_maison(m):
    kit = KIT["fanges"]
    W = 3
    for i in range(W):
        for j in range(2):
            with m.at(CELL * i, CELL * j, 0):
                kit["plancher"](m)
    spec = {"S": ["mur_fenetre", "mur_porte", "mur_fenetre"], "N": ["mur", "mur_fenetre", "mur"],
            "E": ["mur", "mur_fenetre"], "W": ["mur_fenetre", "mur"]}
    run_walls(m, kit, W, 2, spec, z=DECK_FA)
    zr = DECK_FA + WALL_H
    gable_roof(m, kit, W, 2, zr, pente="toit_chaume", faite="toit_faitage")
    for i in (0, 2):
        with m.at(CELL * i, -8, 0):
            kit["terrasse"](m)
    with m.at(8, -8, 0):
        kit["plancher"](m)
    with m.at(8, -16, 0):
        kit["escalier"](m)
    # porche couvert
    for px in (0.3, 7.7, 16.3, 23.7):
        m.cyl("Wood", px, -7.4, DECK_FA, DECK_FA + 8.6, 0.32, 0.28, n=6)
    m.bx("Wood", -0.2, -7.6, DECK_FA + 8.6, 24.4, 0.6, 0.6)
    ya, za, yb, zb = -9.6, DECK_FA + 7.2, 0.2, DECK_FA + 11.0
    m.slab("Roof", -0.5, 24.5, ya, za, yb, zb, 0.6, off=-0.3)
    nb = m.n(26, 10)
    for i in range(nb):
        xc = (i + 0.5) * 25.0 / nb - 0.5
        ve_leaf(m, "Roof", xc, (yb, zb), (ya, za - 0.4), 25.0 / nb * 1.2, 25.0 / nb * 0.75, 0.3)
    # cheminee de torchis
    m.frust("Wall", 26.2, 5.0, 0, 1.9, 1.9, DECK_FA + 18.0, 1.3, 1.3)
    m.frust("Wall", 26.2, 5.0, DECK_FA + 18.0, 1.6, 1.6, DECK_FA + 18.7, 1.6, 1.6)
    m.cyl("Trim", 26.2, 5.0, DECK_FA + 18.7, DECK_FA + 19.4, 1.0, 0.7, n=6)
    for x in (0.0, 24.0):
        m.cylx("Wood", (x - 1.3, 8, zr + RISE_FA + 3.0), (x + 1.3, 8, zr + RISE_FA + 0.4), 0.17, 0.17, 5)
        m.cylx("Wood", (x + 1.3, 8, zr + RISE_FA + 3.0), (x - 1.3, 8, zr + RISE_FA + 0.4), 0.17, 0.17, 5)
    for i in range(2):
        fa_lantern(m, 4.0 + i * 16.0, -8.8, DECK_FA + 6.8)
        m.cylx("Trim", (4.0 + i * 16.0, -8.8, DECK_FA + 8.5), (4.0 + i * 16.0, -8.8, DECK_FA + 7.6), 0.04, 0.04, 4)
    m.cylx("Wood", (9.0, -6.2, DECK_FA + 6.5), (15.0, -6.2, DECK_FA + 6.5), 0.14, 0.14, 5)
    for i in range(5):
        x = 9.6 + i * 1.2
        m.prism_y("Trim", -6.3, -6.1, [(x, DECK_FA + 6.4), (x + 0.45, DECK_FA + 6.4), (x + 0.5, DECK_FA + 4.6), (x + 0.2, DECK_FA + 4.2), (x - 0.05, DECK_FA + 4.6)])
    barrel(m, 25.6, -2.0, DECK_FA, 1.1, 2.3, "Wood", "Trim")
    with m.at(-8, 10, 0):
        kit["ponton"](m)
    fa_skiff(m, -5.5, 14.0, -0.2, -0.2)


def fa_boutique(m):
    kit = KIT["fanges"]
    W = 3
    for i in range(W):
        for j in range(2):
            with m.at(CELL * i, CELL * j, 0):
                kit["plancher"](m)
    spec = {"S": ["mur", "mur_porte", "mur"], "N": ["mur", "mur_fenetre", "mur"], "E": ["mur", "mur"], "W": ["mur_fenetre", "mur"]}
    run_walls(m, kit, W, 2, spec, z=DECK_FA)
    zr = DECK_FA + WALL_H
    gable_roof(m, kit, W, 2, zr, pente="toit_chaume", faite="toit_faitage")
    for i in (0, 1, 2):
        with m.at(CELL * i, -8, 0):
            kit["plancher"](m) if i == 1 else kit["terrasse"](m)
    # comptoir ouvert a l'avant, auvent de toile, poissons a secher
    m.bx("Wood", 1.0, -5.5, DECK_FA, 6.0, 1.4, 3.0)
    m.bx("Wall", 0.7, -5.7, DECK_FA + 3.0, 6.6, 1.8, 0.3)
    for i in range(3):
        m.lathe("Accent", 2.0 + i * 1.8, -5.0, [(DECK_FA + 3.3, 0.4), (DECK_FA + 3.9, 0.7), (DECK_FA + 4.5, 0.4)], 7)
    for px in (0.5, 7.5, 16.5, 23.5):
        m.cyl("Wood", px, -7.5, DECK_FA, DECK_FA + 9.0, 0.3, 0.26, n=6)
    ya, za, yb, zb = -9.6, DECK_FA + 6.8, 0.2, DECK_FA + 10.6
    m.slab("Roof", -0.5, 24.5, ya, za, yb, zb, 0.4, off=-0.2)
    for i in range(12):
        m.slab("Accent", -0.5 + i * 2.083, -0.5 + i * 2.083 + 1.04, ya, za, yb, zb, 0.12, off=0.2)
    m.cylx("Wood", (9.0, -6.6, DECK_FA + 7.6), (22.5, -6.6, DECK_FA + 7.6), 0.14, 0.14, 5)
    for i in range(7):
        x = 10.0 + i * 1.8
        m.prism_y("Trim", -6.7, -6.5, [(x, DECK_FA + 7.5), (x + 0.5, DECK_FA + 7.5), (x + 0.55, DECK_FA + 5.2), (x + 0.2, DECK_FA + 4.6), (x - 0.05, DECK_FA + 5.2)])
    crate(m, 18.5, -4.5, DECK_FA, 1.8, "Wall", "Trim")
    barrel(m, 21.5, -3.0, DECK_FA, 1.0, 2.2, "Wood", "Trim")
    fa_lantern(m, 7.3, -6.9, DECK_FA + 5.0)
    for x in (0.0, 24.0):
        m.cylx("Wood", (x - 1.3, 8, zr + RISE_FA + 3.0), (x + 1.3, 8, zr + RISE_FA + 0.4), 0.17, 0.17, 5)
        m.cylx("Wood", (x + 1.3, 8, zr + RISE_FA + 3.0), (x - 1.3, 8, zr + RISE_FA + 0.4), 0.17, 0.17, 5)
    with m.at(8, -16, 0):
        kit["escalier"](m)
    with m.at(-8, 4, 0):
        kit["ponton"](m)
    with m.at(-16, 4, 0):
        kit["ponton"](m)
    fa_skiff(m, -10.0, 9.2, -0.2, 0.0)
    with m.at(24, 2, 0):
        kit["lanterne"](m) if False else None


def fa_halle(m):
    kit = KIT["fanges"]
    W = 4
    for i in range(W):
        for j in range(2):
            with m.at(CELL * i, CELL * j, 0):
                kit["plancher"](m)
    spec = {"S": ["mur_fenetre", "mur", "mur_porte", "mur_fenetre"], "N": ["mur", "mur_fenetre", "mur_fenetre", "mur"],
            "E": ["mur", "mur_fenetre"], "W": ["mur_fenetre", "mur"]}
    run_walls(m, kit, W, 2, spec, z=DECK_FA)
    zr = DECK_FA + WALL_H
    gable_roof(m, kit, W, 2, zr, pente="toit_chaume", faite="toit_faitage")
    for i in range(W):
        with m.at(CELL * i, -8, 0):
            kit["terrasse"](m) if i != 2 else kit["plancher"](m)
    with m.at(16, -16, 0):
        kit["escalier"](m)
    # clocheton sur le faitage
    zc = zr + RISE_FA + 1.0
    for (x, y) in ((14.4, 6.4), (17.6, 6.4), (14.4, 9.6), (17.6, 9.6)):
        m.cyl("Wood", x, y, zc, zc + 5.0, 0.28, n=6)
    m.bx("Wood", 14.0, 6.0, zc + 4.8, 4.0, 4.0, 0.4)
    m.frust("Roof", 16, 8, zc + 5.2, 2.7, 2.7, zc + 8.4, 0.2, 0.2)
    m.lathe("Trim", 16, 8, [(zc + 1.8, 0.35), (zc + 2.4, 0.9), (zc + 3.4, 1.15), (zc + 3.6, 1.0)], 8)
    m.cylx("Trim", (16, 8, zc + 4.8), (16, 8, zc + 3.6), 0.08, 0.08, 4)
    m.lathe("Glow", 16, 8, [(zc + 0.2, 0.3), (zc + 0.5, 0.5), (zc + 1.3, 0.3)], 6)
    # porche
    for px in (0.4, 7.6, 15.6, 24.4, 31.6):
        m.cyl("Wood", px, -7.4, DECK_FA, DECK_FA + 9.0, 0.34, 0.3, n=6)
    m.bx("Wood", -0.2, -7.7, DECK_FA + 9.0, 32.4, 0.6, 0.6)
    ya, za, yb, zb = -9.8, DECK_FA + 7.4, 0.2, DECK_FA + 11.2
    m.slab("Roof", -0.5, 32.5, ya, za, yb, zb, 0.6, off=-0.3)
    nb = m.n(34, 12)
    for i in range(nb):
        xc = (i + 0.5) * 33.0 / nb - 0.5
        ve_leaf(m, "Roof", xc, (yb, zb), (ya, za - 0.4), 33.0 / nb * 1.2, 33.0 / nb * 0.75, 0.3)
    for i in range(5):
        fa_lantern(m, 4.0 + i * 6.0, -9.2, DECK_FA + 6.3)
        m.cylx("Trim", (4.0 + i * 6.0, -9.2, DECK_FA + 7.8), (4.0 + i * 6.0, -9.2, DECK_FA + 7.0), 0.04, 0.04, 4)
    for x in (0.0, 32.0):
        m.cylx("Wood", (x - 1.3, 8, zr + RISE_FA + 3.0), (x + 1.3, 8, zr + RISE_FA + 0.4), 0.17, 0.17, 5)
        m.cylx("Wood", (x + 1.3, 8, zr + RISE_FA + 3.0), (x - 1.3, 8, zr + RISE_FA + 0.4), 0.17, 0.17, 5)
    for i, (x, y) in enumerate(((-8, 0), (-16, 0), (-8, 12), (-16, 12))):
        with m.at(x, y, 0):
            kit["ponton"](m)
    fa_skiff(m, -12.0, 6.0, -0.2, 0.0)
    fa_skiff(m, -12.0, 18.5, -0.2, 0.15, 6.0)
    for (x, y) in ((34.0, 4.0), (34.0, 14.0)):
        m.cyl("Wood", x, y, 0, 8.0, 0.42, 0.32, n=6)
        fa_lantern(m, x, y, 8.8)
    barrel(m, 36.0, 6.0, 0, 1.0, 2.0, "Wood", "Trim")


KIT["fanges"] = dict(mur=fa_mur, mur_porte=fa_mur_porte, mur_fenetre=fa_mur_fenetre, angle=fa_angle, toit_chaume=fa_toit_chaume,
                     toit_faitage=fa_toit_faitage, pignon=fa_pignon, escalier=fa_escalier, plancher=fa_plancher,
                     terrasse=fa_terrasse, ponton=fa_ponton, pilotis=fa_pilotis, enseigne=fa_enseigne, cloture=fa_cloture,
                     lanterne=fa_lanterne)
reg_kit("fanges", [
    ("mur", "mur", (1, 1), "Paroi de planches verticales grises, gauchies, clouees ; mousse au pied, croix de renfort."),
    ("mur_porte", "porte", (1, 1), "Paroi avec porte de planches ferree, lanterne Glow sur potence, perron moussu."),
    ("mur_fenetre", "fenetre", (1, 1), "Paroi avec fenetre a vitre trouble, croisillons, volets ouverts, jardiniere de mousse."),
    ("angle", "angle", (1, 1), "Poteau d'angle noueux a ligatures, algues au pied."),
    ("toit_chaume", "toit", (1, 1), "Pan de chaume sombre tres incline : bottes a bord irregulier, liens, plaques de mousse."),
    ("toit_faitage", "toit", (1, 1), "Faitage de chaume en boudin, chevrons croises, touffes."),
    ("pignon", "toit", (2, 1), "Pignon de planches (16 studs), arbaletriers, oculus vitre."),
    ("escalier", "escalier", (1, 1), "Escalier de planches (monte de 5), limons, rampe de corde, mousse."),
    ("plancher", "terrasse", (1, 1), "Plancher de marais sur pilotis (hauteur 5) : solives, planches, cinq piles, croix de renfort."),
    ("terrasse", "balcon", (1, 1), "Plancher sur pilotis avec garde-corps de cordes."),
    ("ponton", "ponton", (1, 1), "Ponton (8 x 4) : planches a espaces, piles croisees, taquets, poteau d'amarrage."),
    ("pilotis", "pilier", (1, 1), "Faisceau de pieux de marais : trois piles liees, croix, anneau d'amarrage."),
    ("enseigne", "enseigne", (1, 1), "Enseigne en forme de poisson sur potence, lanterne Glow."),
    ("cloture", "cloture", (1, 1), "Cloture a filets tendus : poteaux, flotteurs, casier."),
    ("lanterne", "pilier", (1, 1), "Pieu a lanterne Glow sur potence, hauban."),
])
reg("fanges_cabane", "fanges", "batiment", "maison", fa_cabane, (2, 3),
    "Cabane sur pilotis : planches grises, chaume sombre, escalier, ponton et barque.")
reg("fanges_grande_maison", "fanges", "batiment", "grande_maison", fa_grande_maison, (3, 4),
    "Grande maison de marais : porche couvert, cheminee de torchis, lanternes Glow, poissons a secher, ponton.")
reg("fanges_boutique", "fanges", "batiment", "boutique", fa_boutique, (3, 4),
    "Poissonnerie : comptoir ouvert, auvent raye, poissons suspendus, caisses, deux pontons et barque.")
reg("fanges_halle", "fanges", "batiment", "public", fa_halle, (4, 4),
    "Halle du village : grande maison longue sur pilotis, clocheton a cloche et lanterne, porche, pontons.")


# ----------------------------------------------------------------------------------------------
# Production : budget, LOD, export, manifeste, planche d'apercu
# ----------------------------------------------------------------------------------------------


MERGE_CHAIN = [("Glass", "Trim"), ("Stone", "Wall"), ("Accent", "Trim"), ("Trim", "Wood")]


def build(m_def, q, lod=False):
    m = M(m_def["name"], m_def["pal"], q, lod, m_def.get("alias"))
    m_def["fn"](m)
    parts = m.finish()
    return parts, {k: p.tris() for k, p in parts.items()}


def build_budget(m_def, fast):
    q = 0.6 if fast else 1.0
    m_def["alias"] = {}
    for _ in range(8):
        parts, tris = build(m_def, q)
        while len(parts) > MAX_PARTS:
            present = set(parts)
            for p in parts.values():
                p.bm.free()
            src, dst = next(c for c in MERGE_CHAIN if c[0] in present and c[0] not in m_def["alias"])
            m_def["alias"][src] = dst
            parts, tris = build(m_def, q)
        if max(tris.values()) <= PART_TRI_LIMIT and sum(tris.values()) <= MODEL_TRI_LIMIT:
            return parts, tris, q
        for p in parts.values():
            p.bm.free()
        q *= 0.82
        print(f"   budget depasse ({sum(tris.values())} {tris}), q={q:.2f}", flush=True)
    raise RuntimeError(f"{m_def['name']}: budget impossible")


def snapshot(parts):
    return {k: (p.rgb, [[tuple(v.co) for v in f.verts] for f in p.bm.faces]) for k, p in parts.items()}


def bbox_of(snap):
    pts = [c for _, faces in snap.values() for f in faces for c in f]
    xs, ys, zs = zip(*pts)
    return (min(xs), max(xs), min(ys), max(ys), min(zs), max(zs))


def export_one(name, parts, fname):
    reset()
    instantiate(parts, name)
    export_glb(os.path.join(OUT, fname))


def decimate_to(parts_tris, full_total, name):
    """Si la version simplifiee par construction depasse 34 % du modele plein, decimation complementaire."""
    total = sum(parts_tris.values())
    ratio = min(1.0, 0.31 * full_total / max(total, 1))
    return ratio


def apply_decimate(root, ratio):
    tris = {}
    bpy.context.view_layer.update()
    for ob in list(root.children):
        mod = ob.modifiers.new("lod", "DECIMATE")
        mod.decimate_type = "COLLAPSE"
        mod.ratio = ratio
        bpy.context.view_layer.update()
        ev = ob.evaluated_get(bpy.context.evaluated_depsgraph_get())
        me = bpy.data.meshes.new_from_object(ev)
        ob.modifiers.remove(mod)
        old = ob.data
        ob.data = me
        bpy.data.meshes.remove(old)
        me.calc_loop_triangles()
        tris[ob.name] = len(me.loop_triangles)
    return tris


def build_lod(m_def, full_total, q0):
    best = None
    for q in (0.5, 0.38, 0.28, 0.2, 0.14):
        parts, tris = build(m_def, min(q, q0), lod=True)
        tot = sum(tris.values())
        if best is not None:
            for p in best[0].values():
                p.bm.free()
        best = (parts, tris)
        if tot <= 0.34 * full_total:
            break
    return best


def update_manifest(entries, partial):
    path = os.path.join(OUT, "manifeste.json")
    old = {}
    if partial and os.path.exists(path):
        with open(path, encoding="utf-8") as f:
            old = {e["nom"]: e for e in json.load(f).get("modeles", [])}
    for e in entries:
        old[e["nom"]] = e
    order = [mm["name"] for mm in MODELS]
    data = {
        "version": 1, "domaine": "archi_b",
        "unite": "1 unite = 1 stud, Z haut dans Blender (GLB : Y haut)",
        "grille": {"cellule_studs": CELL, "hauteur_etage_studs": WALL_H, "epaisseur_mur_studs": WT,
                   "origine": "coin bas : x min, y min du premier module, z = 0 ; face exterieure vers -Y ; debords de toit possibles",
                   "assemblage": "modules a poser sur la grille de 8 studs, rotation par quarts de tour (axe Z) autour du coin du module"},
        "pieces": {"Wall": "murs, remplissages", "Roof": "couvertures (toit, auvent, feutre)", "Wood": "bois, charpente, poteaux",
                   "Stone": "pierre (socles, marches, appareil)", "Trim": "ferrures, cordes, bordures", "Glass": "vitrages",
                   "Glow": "parties lumineuses (futur Neon)", "Accent": "peinture, tissus, vegetation, ornements"},
        "styles": {k: {"nom": v["nom"], "biomes": v["biomes"]} for k, v in STYLES.items()},
        "modeles": [old[n] for n in order if n in old],
    }
    with open(path, "w", encoding="utf-8") as f:
        json.dump(data, f, indent=1, ensure_ascii=False)


def label(text, loc, size):
    cu = bpy.data.curves.new("t_" + text, "FONT")
    cu.body, cu.size, cu.align_x = text, size, "CENTER"
    ob = bpy.data.objects.new("t_" + text, cu)
    ob.location = loc
    ob.rotation_euler = (math.radians(90), 0, 0)
    mat = bpy.data.materials.new("txt")
    mat.use_nodes = True
    mat.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.01, 0.01, 0.01, 1)
    cu.materials.append(mat)
    bpy.context.scene.collection.objects.link(ob)


def render_sheet(items, path, cols, fast, labels=True):
    from trees import Part as P2
    reset()
    scene = bpy.context.scene
    cellx, celly, target = 11.5, 13.5, 8.8
    rows = math.ceil(len(items) / cols)
    for i, (name, snap, box) in enumerate(items):
        r, c = divmod(i, cols)
        x0 = (c - (cols - 1) / 2) * cellx
        y0 = ((rows - 1) / 2 - r) * celly
        dx, dy, dz = box[1] - box[0], box[3] - box[2], box[5] - box[4]
        s = target / max(dx, dy, dz * 0.95, 1e-6)
        cx, cy = (box[0] + box[1]) / 2, (box[2] + box[3]) / 2
        parts = {}
        for k, (rgb, faces) in snap.items():
            pt = P2(k, rgb)
            for f in faces:
                pt.poly([Vector(((x - cx) * s, (y - cy) * s, z * s)) for x, y, z in f])
            bmesh.ops.recalc_face_normals(pt.bm, faces=pt.bm.faces[:])
            parts[k] = pt
        instantiate(parts, name, (x0, y0, 0))
        if labels:
            label(name, (x0, y0 - 5.2, 0.3), 0.5)
    for mat in bpy.data.materials:
        if mat.name == "Glow":
            b = mat.node_tree.nodes["Principled BSDF"]
            b.inputs["Emission Color"].default_value = b.inputs["Base Color"].default_value
            b.inputs["Emission Strength"].default_value = 4.0
    res = (1600, 900)
    scene.render.engine = "CYCLES"
    scene.view_settings.view_transform = "Standard"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 6 if fast else 22
    try:
        scene.cycles.use_denoising = True
    except Exception:  # noqa: BLE001
        pass
    scene.render.resolution_x, scene.render.resolution_y = res
    world = bpy.data.worlds.new("ciel")
    world.use_nodes = True
    bg = world.node_tree.nodes["Background"]
    bg.inputs["Color"].default_value = (0.4, 0.6, 0.95, 1)
    bg.inputs["Strength"].default_value = 0.9
    scene.world = world
    sun = bpy.data.objects.new("soleil", bpy.data.lights.new("soleil", "SUN"))
    sun.data.energy = 3.2
    sun.rotation_euler = (math.radians(50), 0, math.radians(30))
    scene.collection.objects.link(sun)
    gm = bpy.data.meshes.new("sol")
    S = 600
    gm.from_pydata([(-S, -S, 0), (S, -S, 0), (S, S, 0), (-S, S, 0)], [], [(0, 1, 2, 3)])
    mat = bpy.data.materials.new("sol")
    mat.use_nodes = True
    mat.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (*[srgb_to_linear(v / 255) for v in (170, 164, 146)], 1)
    gm.materials.append(mat)
    scene.collection.objects.link(bpy.data.objects.new("sol", gm))
    cam = bpy.data.objects.new("camera", bpy.data.cameras.new("camera"))
    cam.data.type = "ORTHO"
    el = math.radians(36)
    vert = (rows * celly * math.sin(el) + target * math.cos(el)) * 1.04
    cam.data.ortho_scale = max(cols * cellx * 1.03, vert * res[0] / res[1])
    tp = Vector((0, 0, target * 0.2))
    cam.location = tp + Vector((0, -math.cos(el), math.sin(el))) * 200
    cam.rotation_euler = (tp - cam.location).to_track_quat("-Z", "Y").to_euler()
    cam.data.clip_end = 1000
    scene.collection.objects.link(cam)
    scene.camera = cam
    os.makedirs(os.path.dirname(path), exist_ok=True)
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)


SHEET_PICK = ("mur_porte", "toit_pente", "escalier", "pilier")


def cli():
    a = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []

    def val(n, d=None):
        return a[a.index(n) + 1] if n in a and a.index(n) + 1 < len(a) else d
    return dict(only={s for s in (val("--only") or "").split(",") if s} or None,
                style={s for s in (val("--style") or "").split(",") if s} or None,
                no_render="--no-render" in a, fast="--fast" in a, prev=val("--prev-out", PREVIEW), cols=int(val("--cols", 8)))


def main():
    t0 = time.time()
    opt = cli()
    os.makedirs(OUT, exist_ok=True)
    names = [m["name"] for m in MODELS]
    assert len(set(names)) == len(names), "noms en double"
    for m in MODELS:
        for b in m["biomes"]:
            assert b in BIOME_SLUGS, f"{m['name']}: biome inconnu {b}"
    if opt["only"]:
        assert not (opt["only"] - set(names)), f"modeles inconnus : {sorted(opt['only'] - set(names))}"
    entries, sheet = [], {}
    for md in MODELS:
        if opt["only"] and md["name"] not in opt["only"]:
            continue
        if opt["style"] and md["style"] not in opt["style"]:
            continue
        t1 = time.time()
        parts, tris, q = build_budget(md, opt["fast"])
        snap = snapshot(parts)
        box = bbox_of(snap)
        colors = {k: list(p.rgb) for k, p in parts.items()}
        total = sum(tris.values())
        export_one(md["name"], parts, md["name"] + ".glb")
        lparts, ltris = build_lod(md, total, q)
        ratio = decimate_to(ltris, total, md["name"])
        reset()
        lroot = instantiate(lparts, md["name"])
        if ratio < 0.97:
            ltris = apply_decimate(lroot, ratio)
        export_glb(os.path.join(OUT, md["name"] + "_LOD1.glb"))
        entries.append({
            "nom": md["name"], "type": md["type"], "style": md["style"], "categorie": md["cat"],
            "fichier": md["name"] + ".glb", "lod_fichier": md["name"] + "_LOD1.glb",
            "triangles": {"total": total, **tris}, "triangles_lod1": {"total": sum(ltris.values()), **ltris},
            "taille": [round(box[1] - box[0], 1), round(box[3] - box[2], 1), round(box[5] - box[4], 1)],
            "grille": {"cellule_studs": CELL, "cases": list(md["cells"]), "hauteur_cases": round((box[5] - box[4]) / CELL, 2)},
            "emprise": {"x": [round(box[0], 1), round(box[1], 1)], "y": [round(box[2], 1), round(box[3], 1)]},
            "couleurs_defaut": colors, "biomes": md["biomes"], "notes": md["notes"] + (f" [pieces fusionnees : {md['alias']}]" if md.get("alias") else "") + (" [mode rapide]" if opt["fast"] else ""),
        })
        sheet[md["name"]] = (md["name"], snap, box)
        print(f"{md['name']:26s} {total:6d} tris  LOD {sum(ltris.values()):5d}  taille {entries[-1]['taille']}  {tris}  q={q:.2f} {time.time() - t1:4.1f}s", flush=True)
    update_manifest(entries, partial=bool(opt["only"] or opt["style"]))
    print(f"== {len(entries)} modeles, max {max(e['triangles']['total'] for e in entries)} triangles, {time.time() - t0:.0f}s", flush=True)
    if not opt["no_render"]:
        if opt["only"] or opt["style"]:
            items = list(sheet.values())
            cols = min(opt["cols"], 6)
        else:
            items = []
            for st in STYLES:
                items += [sheet[f"{st}_{k}"] for k in ("yourte", "grande_tente", "halle", "caravanserail")] if st == "steppes" else []
            order = {"steppes": ("yourte", "grande_tente", "halle", "caravanserail"), "sable": ("maison", "grande_maison", "souk", "cite_troglodyte"),
                     "verte": ("maison_bambou", "grande_maison_bambou", "atelier", "temple_degres"),
                     "fanges": ("cabane", "grande_maison", "boutique", "halle")}
            items = []
            for st in STYLES:
                items += [sheet[f"{st}_{k}"] for k in tuple(order[st]) + SHEET_PICK if f"{st}_{k}" in sheet]
            cols = 8
        render_sheet(items, opt["prev"], cols, opt["fast"], labels=len(items) <= 24)
        print("apercu", opt["prev"], f"{time.time() - t0:.0f}s", flush=True)


if __name__ == "__main__":
    main()
