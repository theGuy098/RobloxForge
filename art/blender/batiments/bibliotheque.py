"""La Grande Bibliothèque d'Auréval : cité-bibliothèque gothique de 2 520 × 2 520 studs (706 m de côté).

Plan : une trame de 9 × 9 bandes (240, 360, 240 studs, trois fois). Aux croisements des bandes étroites, 36 pavillons
carrés ; entre eux, 16 galeries, 4 nefs en croix, 4 jardins de cloître, 8 cours, et au centre une rotonde à douze pans
avec le grand escalier, quatre anneaux de balcons et une coupole de vitrail. Un étage = 50 studs.
Conventions : une pièce « contre un mur » a son dos en y = 0 et regarde vers -Y (rot 0 = mur nord, 90 = mur ouest).
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import commun  # noqa: E402
import bmesh  # noqa: E402
import bpy  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

SOL = 4          # niveau du sol fini
GAL = 50         # hauteur d'un étage (plancher à plancher) ; 47 studs libres = 13 m
MUR = 114        # hauteur des murs courants
PROF = 44        # profondeur des galeries hautes depuis l'axe du mur
BORDS = [-1260, -1020, -660, -420, -180, 180, 420, 660, 1020, 1260]
CENTRES = [(a + b) / 2 for a, b in zip(BORDS, BORDS[1:])]
LARGES = (1, 4, 7)
AP = 241.5       # apothème de la rotonde (dodécagone de rayon 250)
COTE = 129.4     # côté du dodécagone
FOND = -44       # sol des archives, sous le sol fini

OPT = commun.options()
B = commun.Batiment("bibliotheque", "La Grande Bibliothèque d'Auréval", (2680, 2680), (3, 3))

for cle, rgb, mat, *r in [
    ("Pierre", (178, 152, 114), "Limestone"), ("Moulure", (218, 198, 160), "Limestone"),
    ("Socle", (122, 98, 76), "Sandstone"), ("ArdoiseB", (92, 106, 128), "Slate"),
    ("Sombre", (92, 88, 90), "Slate"), ("Enduit", (200, 180, 146), "Plaster"),
    ("DalleA", (208, 192, 160), "Marble"), ("DalleB", (120, 74, 62), "Marble"), ("DalleC", (70, 92, 88), "Marble"),
    ("DalleOr", (188, 142, 78), "Marble"), ("DalleRose", (196, 166, 142), "Marble"),
    ("Pave", (150, 142, 128), "Cobblestone"),
    ("Ardoise", (66, 78, 98), "Slate"), ("Cuivre", (92, 158, 138), "Metal"), ("Or", (214, 168, 74), "Metal"),
    ("Fer", (52, 52, 58), "Metal"), ("Acier", (150, 156, 166), "Metal"), ("Bronze", (142, 98, 56), "Metal"),
    ("Bois", (92, 58, 36), "Wood"), ("BoisClair", (156, 112, 70), "WoodPlanks"),
    ("LivreRouge", (134, 40, 38), "Leather"), ("LivreBleu", (44, 66, 110), "Leather"),
    ("LivreVert", (48, 88, 60), "Leather"), ("LivreOcre", (178, 126, 62), "Leather"),
    ("LivreBrun", (102, 66, 44), "Leather"), ("LivreViolet", (80, 60, 92), "Leather"),
    ("LivreCreme", (188, 158, 108), "Leather"), ("LivreNoir", (44, 40, 44), "Leather"),
    ("Papier", (232, 222, 196), "SmoothPlastic"),
    ("TissuRouge", (132, 34, 38), "Fabric"), ("TissuBleu", (40, 60, 112), "Fabric"),
    ("TissuVert", (42, 88, 62), "Fabric"), ("TissuViolet", (84, 64, 98), "Fabric"),
    ("TissuOcre", (184, 120, 48), "Fabric"),
    ("Nuit", (26, 36, 78), "SmoothPlastic"),
    ("Bougie", (255, 204, 120), "Neon"), ("Feu", (255, 122, 40), "Neon"), ("Rune", (164, 140, 196), "Neon"),
    ("Lueur", (110, 220, 235), "Neon"),
    ("Herbe", (92, 128, 62), "Grass"), ("Feuille", (74, 118, 56), "LeafyGrass"),
    ("FeuilleB", (150, 80, 92), "LeafyGrass"), ("Terre", (92, 68, 48), "Ground"), ("Os", (222, 212, 188), "Limestone"),
    ("Eau", (132, 178, 194), "Glass", 0.55), ("Verre", (200, 224, 228), "Glass", 0.65),
    ("Cristal", (142, 122, 172), "Glass", 0.25), ("Potion", (104, 156, 118), "Glass", 0.25),
    ("Vitrail_Rouge", (190, 36, 44), "Glass", 0.18), ("Vitrail_Bleu", (34, 74, 184), "Glass", 0.18),
    ("Vitrail_Or", (246, 184, 62), "Glass", 0.18), ("Vitrail_Vert", (40, 142, 86), "Glass", 0.18),
    ("Vitrail_Violet", (112, 80, 140), "Glass", 0.18), ("Vitrail_Clair", (206, 226, 232), "Glass", 0.25),
    ("Vitrail_Orange", (228, 108, 34), "Glass", 0.18),
    ("Ciel_Bleu", (70, 120, 214), "Glass", 0.45), ("Ciel_Or", (250, 204, 104), "Glass", 0.45),
    ("Ciel_Clair", (224, 238, 244), "Glass", 0.55), ("Ciel_Rouge", (210, 60, 62), "Glass", 0.45),
    ("Ciel_Vert", (84, 170, 122), "Glass", 0.45),
]:
    B.materiau(cle, rgb, mat, r[0] if r else 0.0)


# =====================================================================================================================
# Outils de géométrie. Toutes les faces sont orientées vers l'extérieur : Roblox n'affiche qu'un côté.
# =====================================================================================================================
class repere:
    """Tout ce qui est dessiné dans le bloc est déplacé, tourné (degrés) et mis à l'échelle."""

    def __init__(self, k, x=0, y=0, z=0, rot=0, e=1.0, m=None):
        self.k = k
        self.m = m or (Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.radians(rot), 4, "Z") @ Matrix.Scale(e, 4))

    def __enter__(self):
        self.n = {c: len(g[0].verts) for c, g in self.k.groups.items()}

    def __exit__(self, *_):
        for c, (bm, _) in self.k.groups.items():
            bm.verts.ensure_lookup_table()
            for v in bm.verts[self.n.get(c, 0):]:
                v.co = self.m @ v.co


def face(k, m, pts, vers=None, lisse=False):
    bm = k.bm(m)
    pts = [Vector(p) for p in pts]
    if vers is not None:
        n = Vector((0, 0, 0))
        for a, b in zip(pts, pts[1:] + pts[:1]):
            n += a.cross(b)
        if n.dot(Vector(vers)) < 0:
            pts.reverse()
    f = bm.faces.new([bm.verts.new(p) for p in pts])
    f.smooth = lisse
    return f


FACES = {"-x": (0, 4, 6, 2), "+x": (1, 3, 7, 5), "-y": (0, 1, 5, 4), "+y": (2, 6, 7, 3), "-z": (0, 2, 3, 1),
         "+z": (4, 5, 7, 6)}


def boite(k, m, c, t, rz=0.0, sans=()):
    """Boîte ; sans = faces cachées à omettre."""
    bm = k.bm(m)
    ca, sa = math.cos(rz), math.sin(rz)
    v = []
    for i in range(8):
        x = (0.5 if i & 1 else -0.5) * t[0]
        y = (0.5 if i & 2 else -0.5) * t[1]
        z = (0.5 if i & 4 else -0.5) * t[2]
        v.append(bm.verts.new((c[0] + x * ca - y * sa, c[1] + x * sa + y * ca, c[2] + z)))
    for nom, q in FACES.items():
        if nom not in sans:
            bm.faces.new([v[a] for a in q])


def prisme(k, m, pts, y0, y1):
    """Contour (x, z) extrudé de y0 à y1."""
    s = sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(pts, pts[1:] + pts[:1]))
    if s < 0:
        pts = pts[::-1]
    bm = k.bm(m)
    a = [bm.verts.new((x, y0, z)) for x, z in pts]
    b = [bm.verts.new((x, y1, z)) for x, z in pts]
    bm.faces.new(a)
    bm.faces.new(b[::-1])
    for i in range(len(pts)):
        j = (i + 1) % len(pts)
        bm.faces.new((a[j], a[i], b[i], b[j]))


def tour(k, m, prof, n=8, c=(0, 0, 0), sx=1.0, sy=1.0, lisse=True, phase=0.5):
    """Solide de révolution : prof = [(rayon, z)] de bas en haut."""
    bm = k.bm(m)
    rangs = []
    for r, z in prof:
        if r < 1e-4:
            rangs.append([bm.verts.new((c[0], c[1], c[2] + z))])
        else:
            rangs.append([bm.verts.new((c[0] + r * sx * math.cos((i + phase) * math.tau / n),
                                        c[1] + r * sy * math.sin((i + phase) * math.tau / n), c[2] + z)) for i in range(n)])
    for a, b in zip(rangs, rangs[1:]):
        for i in range(n):
            j = (i + 1) % n
            p = [a[0]] if len(a) == 1 else [a[i], a[j]]
            q = [b[0]] if len(b) == 1 else [b[j], b[i]]
            if len(p) + len(q) > 2:
                bm.faces.new(p + q).smooth = lisse
    if len(rangs[0]) > 1:
        bm.faces.new(rangs[0][::-1])
    if len(rangs[-1]) > 1:
        bm.faces.new(rangs[-1])


def tube(k, m, a, b, r1, r2=None, n=6, bouts=True):
    bm = k.bm(m)
    a, b = Vector(a), Vector(b)
    ax = (b - a).normalized()
    u = ax.orthogonal().normalized()
    v = ax.cross(u)
    r2 = r1 if r2 is None else r2
    R = [[bm.verts.new(p + (u * math.cos(i / n * math.tau) + v * math.sin(i / n * math.tau)) * r) for i in range(n)]
         for p, r in ((a, r1), (b, max(r2, 0.01)))]
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((R[0][i], R[0][j], R[1][j], R[1][i])).smooth = n > 5
    if bouts:
        bm.faces.new(R[1])
        bm.faces.new(R[0][::-1])


def chemin(k, m, pts, r, n=5, ferme=False):
    """Boudin continu, à onglets soudés, le long d'une ligne brisée ; r = rayon ou liste de rayons."""
    P = [Vector(p) for p in pts]
    P = [p for i, p in enumerate(P) if i == 0 or (p - P[i - 1]).length > 1e-3]
    if ferme and (P[0] - P[-1]).length < 1e-3:
        P.pop()
    N = len(P)
    if N < 2:
        return
    R = list(r) if isinstance(r, (list, tuple)) else [r] * N
    seg = [(P[(i + 1) % N] - P[i]).normalized() for i in range(N if ferme else N - 1)]
    bm, rangs, u = k.bm(m), [], None
    for i in range(N):
        a = seg[i - 1] if (i or ferme) else seg[0]
        b = seg[i] if i < len(seg) else seg[-1]
        t = a + b
        t = t.normalized() if t.length > 1e-3 else b
        u = b.orthogonal().normalized() if u is None else (u - b * u.dot(b)).normalized()
        v = b.cross(u)
        biais = b.dot(t)
        rang = []
        for q in range(n):
            d = (u * math.cos(q / n * math.tau) + v * math.sin(q / n * math.tau)) * R[i]
            if biais > .35:       # onglet : la section glisse le long du segment jusqu'au plan bissecteur
                d = d - b * (d.dot(t) / biais)
            rang.append(bm.verts.new(P[i] + d))
        rangs.append(rang)
    if ferme:
        # raccorde le dernier anneau au premier en choisissant le décalage le plus proche
        dec = min(range(n), key=lambda o: sum((rangs[-1][q].co - rangs[0][(q + o) % n].co).length for q in range(n)))
        rangs.append([rangs[0][(q + dec) % n] for q in range(n)])
    for A, C in zip(rangs, rangs[1:]):
        for q in range(n):
            w = (q + 1) % n
            bm.faces.new((A[q], A[w], C[w], C[q])).smooth = n > 3


def anneau(k, m, c, R, r, n=24, sec=5, axe="z"):
    f = {"z": lambda a: (c[0] + R * math.cos(a), c[1] + R * math.sin(a), c[2]),
         "y": lambda a: (c[0] + R * math.cos(a), c[1], c[2] + R * math.sin(a)),
         "x": lambda a: (c[0], c[1] + R * math.cos(a), c[2] + R * math.sin(a))}[axe]
    chemin(k, m, [f(i / n * math.tau) for i in range(n)], r, sec, True)


def disque(k, m, c, r, n=16, axe=(0, 0, 1)):
    ax = Vector(axe).normalized()
    u = ax.orthogonal().normalized()
    v = ax.cross(u)
    face(k, m, [Vector(c) + (u * math.cos(i / n * math.tau) + v * math.sin(i / n * math.tau)) * r for i in range(n)], ax)


def sphere(k, m, c, r, sx=1, sy=1, sz=1, n=12, rangs=7):
    tour(k, m, [(0, -r * sz)] + [(r * math.sin(i / rangs * math.pi), -r * sz * math.cos(i / rangs * math.pi))
                                 for i in range(1, rangs)] + [(0, r * sz)], n, c, sx, sy)


# --- arcs, murs, voûtes ----------------------------------------------------------------------------------------------
def h_arc(x, w, zs, za):
    """Hauteur d'un arc brisé (ou en anse si trop plat) de portée w centrée en 0."""
    h, r, x = w / 2, za - zs, min(abs(x), w / 2)
    if r <= 0:
        return zs
    if r < h:
        return zs + r * math.sqrt(max(0, 1 - (x / h) ** 2))
    c = (r * r - h * h) / (2 * h)
    return zs + math.sqrt(max(0, (c + h) ** 2 - (x + c) ** 2))


def arc(w, zs, za, n=12):
    return [(-w / 2 + w * i / n, h_arc(-w / 2 + w * i / n, w, zs, za)) for i in range(n + 1)]


def trou(x, w, z0, zs, za=None):
    """Baie : centre x, largeur w, appui z0, naissance zs, clé za (za omis = linteau droit)."""
    if z0 and z0 % GAL == 0:
        z0 -= .4          # le seuil passe sous le plancher : pas de faces confondues
    return dict(x=x, w=w, z0=z0, zs=zs, za=zs if za is None else za)


def rond(x, z, r):
    return dict(x=x, w=2 * r, z=z, r=r)


def _bornes(t, x):
    d = x - t["x"]
    if "r" in t:
        h = math.sqrt(max(0, t["r"] ** 2 - d * d))
        return t["z"] - h, t["z"] + h
    return t["z0"], h_arc(d, t["w"], t["zs"], t["za"])


def mur(k, m, L, H, ep, trous=(), z0=0.0, y=0.0, n=12, haut=None):
    """Mur le long de X, centré, percé de baies ; haut(x) remplace H pour un pignon."""
    haut = haut or (lambda x: H)
    xs = {-L / 2, L / 2, 0.0} if haut(0) != haut(L / 2) else {-L / 2, L / 2}
    for t in trous:
        p = 1 if "r" not in t and t["za"] == t["zs"] else n
        xs |= {round(t["x"] - t["w"] / 2 + t["w"] * i / p, 4) for i in range(p + 1)}
    xs = sorted(xs)
    e = ep / 2
    for a, b in zip(xs, xs[1:]):
        if b - a < 1e-3:
            continue
        mi = (a + b) / 2
        ici = sorted((t for t in trous if abs(mi - t["x"]) < t["w"] / 2), key=lambda t: _bornes(t, mi)[0])
        ba, bb = z0, z0
        for t in ici + [None]:
            if t is None:
                ta, tb = haut(a), haut(b)
            else:
                (ta, ua), (tb, ub) = _bornes(t, a), _bornes(t, b)
            if ta - ba > 1e-3 or tb - bb > 1e-3:
                for s in (-1, 1):
                    q = [(a, y + s * e, ba), (b, y + s * e, bb), (b, y + s * e, tb), (a, y + s * e, ta)]
                    q = [p for i, p in enumerate(q) if (Vector(p) - Vector(q[i - 1])).length > 1e-3]
                    if len(q) > 2:
                        face(k, m, q, (0, s, 0))
            if t is None:
                face(k, m, [(a, y - e, ta), (b, y - e, tb), (b, y + e, tb), (a, y + e, ta)], (0, 0, 1))
            else:
                if ta > z0 + 0.01:
                    face(k, m, [(a, y - e, ta), (b, y - e, tb), (b, y + e, tb), (a, y + e, ta)], (0, 0, 1))
                face(k, m, [(a, y - e, ua), (b, y - e, ub), (b, y + e, ub), (a, y + e, ua)], (0, 0, -1))
                ba, bb = ua, ub
    for t in trous:
        if "r" in t:
            continue
        for s in (-1, 1):
            x = t["x"] + s * t["w"] / 2
            if abs(x) < L / 2 - 0.01:
                face(k, m, [(x, y - e, t["z0"]), (x, y + e, t["z0"]), (x, y + e, t["zs"]), (x, y - e, t["zs"])], (-s, 0, 0))
    for s in (-1, 1):
        x = s * L / 2
        if not any(abs(abs(t["x"]) + t["w"] / 2 - L / 2) < 0.01 for t in trous):
            face(k, m, [(x, y - e, z0), (x, y + e, z0), (x, y + e, haut(x)), (x, y - e, haut(x))], (s, 0, 0))


def moulure_arc(k, m, x, w, zs, za, y, r=0.9, n=12, pied=None):
    """Boudin le long d'un arc brisé, avec ses piédroits si pied est donné."""
    pts = [(x + a, y, z) for a, z in arc(w, zs, za, n)]
    if pied is not None:
        pts = [(x - w / 2, y, pied)] + pts + [(x + w / 2, y, pied)]
    chemin(k, m, pts, r, 5)


def pilier(k, m, m2, x, y, z0, z1, r, n=8, colonnettes=4, riche=False):
    """Pile à colonnettes ; base attique : plinthe, dé à panneaux, tore, scotie, tore. riche = second ton et cabochons dorés."""
    s = "Socle" if riche else m2
    P = lambda *q: [(r * a, z0 + r * b) for a, b in q]
    tour(k, s, P((1.62, 0), (1.62, .26), (1.5, .32)), n, (x, y, 0), lisse=False)
    tour(k, m2, P((1.5, .32), (1.6, .4), (1.6, .46), (1.42, .54)), n, (x, y, 0), lisse=False)
    tour(k, s, P((1.38, .52), (1.38, 1.22)), n, (x, y, 0), lisse=False)
    tour(k, m2, P((1.38, 1.18), (1.52, 1.25), (1.56, 1.32), (1.5, 1.4), (1.28, 1.46), (1.22, 1.54), (1.3, 1.62), (1.32, 1.68), (1.24, 1.75), (1.0, 1.8)), n, (x, y, 0), lisse=False)
    ap = r * 1.38 * math.cos(math.pi / n)
    lf = 2 * r * 1.38 * math.sin(math.pi / n)
    for i in range(n if riche else 0):
        with repere(k, x, y, z0, 90 + 360 * i / n):
            for t in (-1, 1):
                boite(k, "Or", (0, -ap - .06, r * (.87 + t * .23)), (lf * .66, .2, .22))
                boite(k, "Or", (t * lf * .33, -ap - .06, r * .87), (.22, .2, r * .46 + .22))
            etoile(k, "Or", 0, -ap - .05, r * .87, r * .15)
    tour(k, m, [(r, z0 + r * 1.6), (r, z1 - r * 1.4)], n, (x, y, 0), lisse=False)
    for i in range(colonnettes):
        a = (i + .5) * math.tau / colonnettes
        tube(k, m, (x + math.cos(a) * r, y + math.sin(a) * r, z0 + r * 1.6),
             (x + math.cos(a) * r, y + math.sin(a) * r, z1 - r * 1.3), r * .28, None, 5, False)
    tour(k, m2, [(r * 1.05, z1 - r * 1.7), (r * 1.3, z1 - r * 1.5), (r * 1.15, z1 - r * 1.3), (r * 1.7, z1 - r * .5),
                 (r * 1.8, z1 - r * .4), (r * 1.8, z1)], n, (x, y, 0), lisse=False)


def colonne(k, m, x, y, z0, z1, r, bagues=()):
    """Fût cannelé (12 cannelures) sur tore doré, chapiteau doré à deux tores et bagues intermédiaires."""
    n = 24
    pts = lambda z: [(x + r * (1 if i % 2 else .84) * math.cos(i * math.tau / n), y + r * (1 if i % 2 else .84) * math.sin(i * math.tau / n), z) for i in range(n)]
    A, C = pts(z0 + r), pts(z1 - r * 1.2)
    for i in range(n):
        j, a = (i + 1) % n, (i + .5) * math.tau / n
        face(k, m, [A[i], A[j], C[j], C[i]], (math.cos(a), math.sin(a), 0))
    tour(k, "Or", [(r * 1.7, z0), (r * 1.7, z0 + r * .4), (r * 1.4, z0 + r * .5), (r * 1.45, z0 + r * .8), (r * 1.05, z0 + r * 1.1)], 12, (x, y, 0))
    tour(k, "Or", [(r * 1.02, z1 - r * 1.9), (r * 1.25, z1 - r * 1.7), (r * 1.05, z1 - r * 1.5), (r * 1.7, z1 - r * .5), (r * 1.8, z1)], 12, (x, y, 0))
    for z in bagues:
        tour(k, "Or", [(r, z - r * .5), (r * 1.35, z - r * .2), (r * 1.35, z + r * .2), (r, z + r * .5)], 10, (x, y, 0))


def voute(k, web, nerf, a, b, zs, za, c=(0, 0), n=12, ep=1.1, formerets=True):
    """Voûte d'ogives a (X) × b (Y), vue de dessous."""
    def z(x, y):
        return max(h_arc(x, a, zs, za), h_arc(y, b, zs, za))
    for i in range(n):
        for j in range(n):
            x0, x1 = -a / 2 + a * i / n, -a / 2 + a * (i + 1) / n
            y0, y1 = -b / 2 + b * j / n, -b / 2 + b * (j + 1) / n
            p = [(c[0] + x, c[1] + y, z(x, y)) for x, y in ((x0, y0), (x1, y0), (x1, y1), (x0, y1))]
            if (i < n / 2) == (j < n / 2):
                t = ((0, 1, 2), (0, 2, 3))
            else:
                t = ((0, 1, 3), (1, 2, 3))
            for q in t:
                face(k, web, [p[v] for v in q], (0, 0, -1), True)
    for s in (-1, 1):
        chemin(k, nerf, [(c[0] - a / 2 + a * i / n, c[1] + s * (-b / 2 + b * i / n),
                          z(-a / 2 + a * i / n, -b / 2 + b * i / n) - ep * .3) for i in range(n + 1)], ep, 5)
        if formerets:
            chemin(k, nerf, [(c[0] - a / 2 + a * i / n, c[1] + s * b / 2, h_arc(-a / 2 + a * i / n, a, zs, za)) for i in range(n + 1)], ep, 5)
            chemin(k, nerf, [(c[0] + s * a / 2, c[1] - b / 2 + b * i / n, h_arc(-b / 2 + b * i / n, b, zs, za)) for i in range(n + 1)], ep, 5)
    tour(k, nerf, [(0, -2.6), (2.2, -2), (2.8, -.6), (2.8, 0)], 8, (c[0], c[1], za))


def pan(k, m, a, b, c, d, rangs=16, leve=1.3):
    """Pan de toit en rangs d'ardoises : a, b en bas, c au-dessus de b, d au-dessus de a. Vu de dessus."""
    a, b, c, d = map(Vector, (a, b, c, d))
    nrm = (b - a).cross(d - a if (d - a).length > 1e-3 else c - a).normalized()
    if nrm.z < 0:
        nrm = -nrm
    for i in range(rangs):
        t, u = i / rangs, (i + 1) / rangs
        p, q, r, s = a.lerp(d, t), b.lerp(c, t), b.lerp(c, u), a.lerp(d, u)
        l = nrm * leve
        m_ = "ArdoiseB" if m == "Ardoise" and i % 6 in (3, 5) else m
        face(k, m_, [p + l, q + l, r, s] if (r - s).length > 1e-3 else [p + l, q + l, r], nrm)
        face(k, m_, [p, q, q + l, p + l], (p + q) / 2 - (r + s) / 2)


def etoile(k, m, x, y, z, r, rot=0, ep=None):
    """Étoile à huit branches en relief, dans le plan XZ tourné de rot."""
    ep = ep or r * .22
    pts = [(r * (1 if i % 4 == 0 else .72 if i % 2 == 0 else .34) * math.cos(i * math.tau / 16),
            r * (1 if i % 4 == 0 else .72 if i % 2 == 0 else .34) * math.sin(i * math.tau / 16)) for i in range(16)]
    with repere(k, x, y, z, rot):
        for s in (-1, 1):
            for a, b in zip(pts, pts[1:] + pts[:1]):
                face(k, m, [(0, s * ep, 0), (a[0], 0, a[1]), (b[0], 0, b[1])], (0, s, 0))


def fleuron(k, m, x, y, z, h):
    """Épi de faîtage : bouton fermé, ou étoile à huit branches (emblème d'Auréval) s'il est grand."""
    if h < 17:
        tour(k, m, [(h * .14, 0), (h * .18, h * .08), (h * .08, h * .16), (h * .07, h * .4), (h * .17, h * .56), (h * .15, h * .7), (0, h)], 6, (x, y, z))
        return
    tour(k, m, [(h * .16, 0), (h * .2, h * .06), (h * .08, h * .14), (h * .05, h * .5), (h * .02, h * .62)], 7, (x, y, z))
    for a in (0, 90):
        etoile(k, m, x, y, z + h * .76, h * .26, a)


def pinacle(k, m, x, y, z, w, h):
    boite(k, m, (x, y, z + h * .2), (w, w, h * .4))
    boite(k, m, (x, y, z + h * .42), (w * 1.3, w * 1.3, h * .05))
    tour(k, m, [(w * .62, h * .44), (w * .2, h * .82), (0, h)], 4, (x, y, z), lisse=False)


def vitrail(k, w, z0, zs, za, th, lancettes=4, zl=None, y=0.0, remplage="Moulure"):
    """Verrière : th = (fond1, fond2, bordure, médaillon, coeur). Verre des deux côtés, plombs et remplages."""
    f1, f2, bord, med, coeur = ("Vitrail_" + t for t in th)
    H = za - z0
    zl = zl or zs - H * .06
    wl = w / lancettes
    xs = []
    for i in range(lancettes):
        g = -w / 2 + i * wl
        xs += [g, g + wl * .16, g + wl * .5, g + wl * .84]
    xs.append(w / 2)
    rangs = max(8, int(H / 3.2))
    for i, (a, b) in enumerate(zip(xs, xs[1:])):
        ta, tb = h_arc(a, w, zs, za), h_arc(b, w, zs, za)
        for j in range(rangs):
            p, q = z0 + H * j / rangs, z0 + H * (j + 1) / rangs
            if p >= max(ta, tb):
                break
            m = bord if i % 4 in (0, 3) else (f1, f2)[(i % 4 + j) % 2]
            pts = [(a, min(p, ta)), (b, min(p, tb)), (b, min(q, tb)), (a, min(q, ta))]
            pts = [v for n_, v in enumerate(pts) if (Vector(v) - Vector(pts[n_ - 1])).length > 1e-3]
            if len(pts) > 2:
                for s in (-1, 1):
                    face(k, m, [(x, y + s * .15, z) for x, z in pts], (0, s, 0))
    # médaillons
    nb = max(2, int((zl - z0) / (wl * .95)))
    for i in range(lancettes):
        x = -w / 2 + (i + .5) * wl
        for j in range(nb):
            z = z0 + (zl - z0) * (j + .5) / nb
            r = wl * .33
            for s in (-1, 1):
                disque(k, med, (x, y + s * .3, z), r, 10, (0, s, 0))
                disque(k, coeur, (x, y + s * .42, z), r * .5, 4 if (i + j) % 2 else 6, (0, s, 0))
            anneau(k, "Fer", (x, y, z), r, .22, 10, 4, "y")
    # rose du tympan
    R = w * .19
    zr = zl + wl * .55 + (za - zl - wl * .55) * .42
    for i in range(8):
        a, b = i * math.tau / 8, (i + 1) * math.tau / 8
        for s in (-1, 1):
            face(k, (med, coeur)[i % 2], [(0, y + s * .5, zr)] + [(R * math.cos(a + (b - a) * u / 2), y + s * .5, zr + R * math.sin(a + (b - a) * u / 2)) for u in range(3)], (0, s, 0))
        tube(k, "Fer", (0, y, zr), (R * math.cos(a), y, zr + R * math.sin(a)), .3, None, 4, False)
    anneau(k, remplage, (0, y, zr), R, .9, 16, 5, "y")
    anneau(k, remplage, (0, y, zr), R * .3, .6, 8, 5, "y")
    for i in range(1, lancettes):
        x = -w / 2 + i * wl
        g = 1.1 if i == lancettes / 2 else .7
        boite(k, remplage, (x, y, (z0 + zl) / 2), (g * 2, 2.4, zl - z0))
    for i in range(lancettes):
        moulure_arc(k, remplage, -w / 2 + (i + .5) * wl, wl, zl, min(zl + wl * .95, h_arc(-w / 2 + (i + .5) * wl, w, zs, za)), y, .7, 6)
    moulure_arc(k, remplage, 0, w - .6, zs, za - .4, y, 1.1, 12, z0)
    boite(k, remplage, (0, y, z0 - .4), (w + 1, 9, 1.6))
    for j in range(1, 6):  # barlotières
        z = z0 + (zl - z0) * j / 6
        boite(k, "Fer", (0, y, z), (w, .9, .35))


# --- livres ----------------------------------------------------------------------------------------------------------
DORURE = "LivreOcre"


def livres(k, mats, x0, x1, y, z, h, prof, rng, sens=-1, ep=1.0, objets=True, dessus=True):
    """Une tablette vivante : séries à dos dorés, volumes penchés, piles couchées, vases et globes.
    y = plan des dos, sens = côté vers lequel ils regardent ; dessus=False au-dessus de 21 studs, où il ne se voit pas."""
    x = x0 + rng.random() * .3
    sans = ("-z", "+y" if sens < 0 else "-y")
    m = None
    while x < x1 - .5:
        t = rng.random()
        if t < .05:
            x += rng.uniform(.5, 1.4)
            continue
        if t < .11 and x < x1 - 3.4:             # pile couchée
            zz = z
            for _ in range(rng.randint(2, 4)):
                e = rng.uniform(.38, .55)
                boite(k, rng.choice(mats), (x + 1.4, y - sens * prof / 2, zz + e / 2), (rng.uniform(2.1, 2.8), prof * .9, e), 0, sans)
                zz += e
            x += 3.1
            continue
        if t < .14 and x < x1 - 2.6 and h > 2.2 and objets:    # vase ou globe
            c = (x + 1.15, y - sens * prof * .45, z)
            if rng.random() < .5:
                tour(k, DORURE, [(.5, 0), (.95, h * .3), (.4, h * .62), (.62, h * .78)], 6, c)
            else:
                tour(k, DORURE, [(.6, 0), (.15, .4), (.15, .7)], 5, c)
                sphere(k, rng.choice(mats), (c[0], c[1], z + .6 + h * .3), h * .3, n=7, rangs=5)
            x += 2.4
            continue
        m = rng.choice([q for q in mats if q != m] or mats)
        hh, ee = h * rng.uniform(.66, .97), ep * rng.uniform(.55, 1.35)
        serie = min(rng.randint(1, 5), int((x1 - x) / ee))
        if not serie:
            break
        debut = x
        for q in range(serie):
            hz = hh * rng.uniform(.965, 1.0)
            boite(k, m, (x + ee / 2, y - sens * prof / 2, z + hz / 2), (ee * .92, prof, hz), 0,
                  sans + (() if dessus else ("+z",)) + (("-x",) if q else ()) + (("+x",) if q < serie - 1 else ()))
            x += ee
        if m != DORURE and rng.random() < .7:    # filets dorés
            for v in ((.18, .74) if rng.random() < .6 else (.5,)):
                a, b, q = debut + ee * .06, x - ee * .06, y + sens * .03
                face(k, DORURE, [(a, q, z + hh * v), (b, q, z + hh * v), (b, q, z + hh * v + .26), (a, q, z + hh * v + .26)], (0, sens, 0))
        if rng.random() < .16 and x < x1 - 1.9:  # volume penché contre la série
            e, l_ = .75, hh * .92
            c, f = math.cos(.38), math.sin(.38)
            q = [(x + f * l_, z), (x + f * l_ + e * c, z + e * f), (x + e * c, z + e * f + c * l_), (x, z + c * l_)]
            prisme(k, rng.choice(mats), q, *sorted((y, y - sens * prof * .9)))
            x += f * l_ + e * c + .1


def personnage(k, m, z, e=1.0, attribut="livre", metal="Or", n=35):
    """Sage drapé debout, regardant -Y, hauteur 17 × e : robe à plis, manches, mains, visage barbu sous la capuche."""
    with repere(k, 0, 0, z, 0, e):
        bm = k.bm(m)

        def drape(prof, c=(0, 0), pli=.1, phase=0.0):
            rangs = []
            for r_, h, p in prof:
                rangs.append([bm.verts.new((c[0] + r_ * (1 + pli * p * math.cos(7 * t + phase + h * .12)) * math.cos(t),
                                            c[1] + r_ * .74 * (1 + pli * p * math.cos(7 * t + phase + h * .12)) * math.sin(t), h))
                              for t in (i * math.tau / n for i in range(n))])
            for a, b in zip(rangs, rangs[1:]):
                for i in range(n):
                    j_ = (i + 1) % n
                    bm.faces.new((a[i], a[j_], b[j_], b[i])).smooth = True
            return rangs
        drape([(3.7, 0, 1.4), (3.3, 1.2, 1.35), (2.75, 4, 1.1), (2.3, 7, .8), (1.9, 9.2, 0)], pli=.15)
        drape([(3.0, 6.4, 1), (2.7, 8.4, .8), (2.75, 10.6, .4), (2.85, 12, .15), (2.4, 13, 0), (1.3, 13.9, 0)], pli=.1, phase=1)
        anneau(k, m, (0, 0, 9), 2.05, .24, 16, 5)                                        # ceinture
        chemin(k, m, [(.7, -1.7, 9), (.9, -1.9, 7.2), (.7, -2, 5.6)], .16, 4)
        sphere(k, m, (0, -.4, 15.4), 1.12, .84, 1, 1.2, 16, 11)                          # crâne et visage
        tube(k, m, (0, -1.44, 15.95), (0, -1.86, 15.15), .15, .27, 7)                    # nez
        sphere(k, m, (0, -1.74, 15.12), .27, n=8, rangs=5)
        chemin(k, m, [(-.78, -1.12, 15.72), (-.45, -1.44, 15.95), (0, -1.5, 15.86), (.45, -1.44, 15.95), (.78, -1.12, 15.72)], .17, 7)   # arcades
        for s in (-1, 1):
            sphere(k, m, (s * .43, -1.26, 15.52), .2, n=8, rangs=5)                      # paupières
            sphere(k, m, (s * .55, -1.1, 15.1), .36, n=8, rangs=5)                       # pommettes
        barbu = attribut != "livre"
        if barbu:                                                                        # barbe pleine, à peine ondée
            drape([(.12, 12.1, 0), (.5, 12.6, .6), (.82, 13.3, .8), (.98, 14, .7), (.95, 14.6, .3), (.8, 15, 0)], (0, -1.02), .1)
            for s in (-1, 1):
                tube(k, m, (0, -1.72, 14.86), (s * .72, -1.42, 14.5), .24, .1, 7)        # moustache
        else:
            sphere(k, m, (0, -1.12, 14.55), .5, 1.1, .8, .8, 10, 6)                      # menton
            for z_, l_ in ((14.86, .36), (14.7, .3)):
                chemin(k, m, [(-l_, -1.4, z_), (0, -1.56, z_ + .03), (l_, -1.4, z_)], .11, 6)
        rangs = []          # capuche : une seule nappe, du bout pointu au revers intérieur
        for y_, rx, rz, zc in ((2.2, .06, .06, 16.7), (1.8, .75, .75, 16.2), (1.1, 1.25, 1.4, 15.6), (.2, 1.5, 1.78, 15.35), (-.55, 1.42, 1.8, 15.35),
                               (-.92, 1.24, 1.62, 15.35), (-.84, 1.02, 1.36, 15.35), (-.1, .9, 1.15, 15.35)):
            rangs.append([bm.verts.new((rx * math.cos(t), y_, zc + rz * math.sin(t))) for t in (q * math.tau / 18 for q in range(18))])
        for a, b in zip(rangs, rangs[1:]):
            for q in range(18):
                w = (q + 1) % 18
                bm.faces.new((a[q], a[w], b[w], b[q])).smooth = True
        tour(k, m, [(2.55, 12.8), (1.9, 13.6), (1.35, 14.6)], 18, (0, .3, 0), 1, .8)      # pèlerine
        mains = {"livre": ((-1.7, -2.9, 10), (1.7, -2.9, 10)), "globe": ((-1.2, -2.7, 9.6), (1.2, -2.7, 9.6)),
                 "baton": ((-1.3, -2.6, 9.6), (3, -2.5, 11)), "epee": ((-.3, -3, 10.2), (.3, -3, 9.7))}[attribut]
        for s, (hx, hy, hz) in zip((-1, 1), mains):
            coude = (s * 3.1, -.5, 9.9)
            p = Vector(coude).lerp(Vector((hx, hy, hz)), .8)
            o = Vector(coude)
            chemin(k, m, [(s * 1.6, 0, 13.1), (s * 2.3, 0, 12.4), (s * 2.95, -.2, 10.9), o + Vector((-s * .1, -.35, -.1)), o.lerp(p, .5), p, p.lerp(Vector((hx, hy, hz)), .3)],
                   [.7, 1, 1.02, 1.05, 1.05, 1.35, .45], 10)                             # manche d'une pièce, évasée au poignet
            chemin(k, m, [p + Vector((0, .3, -.7)), p + Vector((s * .25, .5, -1.9)), p + Vector((s * .35, .6, -2.9))], [.62, .5, .08], 8)
            sphere(k, m, (hx, hy, hz), .5, 1, .8, 1, 8, 5)
            for f in range(4):
                tube(k, m, (hx - .3 + .2 * f, hy - .1, hz + .1), (hx - .3 + .2 * f - s * .25, hy - .5, hz + .3), .13, .1, 4)
        if attribut == "livre":
            for s in (-1, 1):
                q = [(0, -3.3, 9.9), (s * 2.1, -2.95, 10.2), (s * 2.1, -2.25, 12.5), (0, -2.6, 12.2)]
                face(k, metal, q, (0, -1, .3))
                face(k, metal, [(x, y + .35, z_) for x, y, z_ in q], (0, 1, -.3))
                for a, b in zip(q, q[1:] + q[:1]):
                    tube(k, metal, a, b, .2, None, 5, False)
        elif attribut == "baton":
            tube(k, metal, (3, -2.7, 0), (3, -2.7, 17.6), .28, None, 8)
            anneau(k, metal, (3, -2.7, 19), 1.4, .2, 14, 5, "y")
            etoile(k, metal, 3, -2.7, 19, 1.1)
        elif attribut == "epee":
            tube(k, metal, (0, -3.4, .6), (0, -3.4, 9), .12, .5, 4)
            tube(k, metal, (-1.7, -3.4, 9.2), (1.7, -3.4, 9.2), .25, None, 6)
            tube(k, metal, (0, -3.4, 9.2), (0, -3.4, 11.2), .28, None, 6)
            sphere(k, metal, (0, -3.4, 11.5), .5, n=8, rangs=5)
            tour(k, metal, [(1.5, 16.6), (1.6, 17.3)], 10, (0, 0, 0))
            for i in range(8):
                a = i * math.tau / 8
                tube(k, metal, (1.5 * math.cos(a), 1.5 * math.sin(a), 17.2), (1.7 * math.cos(a), 1.7 * math.sin(a), 18.4), .25, .05, 4)
        else:
            sphere(k, metal, (0, -3.1, 11), 1.5, n=16, rangs=10)
            anneau(k, metal, (0, -3.1, 11), 1.9, .14, 18, 4, "y")
            anneau(k, metal, (0, -3.1, 11), 1.9, .14, 18, 4)


def parquet(k, x0, x1, y0, y1, z):
    """Lames et cadre de marqueterie posés sur un plancher clair : joints, bordure, losanges."""
    z += .04
    n = round((y1 - y0) / 4)
    for i in range(1, n):
        y = y0 + (y1 - y0) * i / n
        sol(k, "Bois", x0, x1, y - .12, y + .12, z)
        for q in range(round((x1 - x0) / 20)):
            x = x0 + 20 * q + (5, 15)[i % 2]
            sol(k, "Bois", x - .12, x + .12, y - 4, y, z)
    for y in (y0 + 3, y1 - 9):
        sol(k, "Bois", x0, x1, y, y + .8, z + .03)
        sol(k, "Bois", x0, x1, y + 5.2, y + 6, z + .03)
    m = (y0 + y1) / 2
    for q in range(round((x1 - x0) / 20)):
        x = x0 + (x1 - x0) * (q + .5) / round((x1 - x0) / 20)
        for l_, h_, c in ((5, 5, "Bois"), (3.4, 3.4, "BoisClair"), (1.7, 1.7, "Bois")):
            face(k, c, [(x - l_, m, z + .06 + .03 * (5 - l_)), (x, m - h_, z + .06 + .03 * (5 - l_)), (x + l_, m, z + .06 + .03 * (5 - l_)), (x, m + h_, z + .06 + .03 * (5 - l_))], (0, 0, 1))


def appareil(k, x0, x1, z0, z1, y, s=1, libre=lambda x, z: True, graine=0, dens=.42, L=8.0, H=4.6):
    """Pierres de taille en léger relief, à joints croisés, sur la face y ; libre(x, z) écarte les ouvertures."""
    rg = random.Random(graine)
    for j in range(int((z1 - z0) / H)):
        z = z0 + H * (j + .5)
        x = x0 + (L / 2 if j % 2 else 0)
        while x + L <= x1 + .01:
            l_ = L * rg.choice((.5, 1, 1))
            if rg.random() < dens and all(libre(x + a, z + b) for a in (0, l_ / 2, l_) for b in (-H / 2, H / 2)):
                boite(k, "Enduit" if rg.random() < .4 else "Pierre", (x + l_ / 2, y + s * .15, z), (l_ - .4, .5, H - .4), sans=("-y" if s > 0 else "+y",))
            x += l_


def petit_vitrail(k, x, y, w, z0, zs, za, th=("Bleu", "Clair", "Or", "Rouge", "Or"), n=2):
    with repere(k, x, y, 0):
        vitrail(k, w, z0, zs, za, th, n, remplage="Or" if n == 1 else "Moulure")


# =====================================================================================================================
# Pièces d'architecture
# =====================================================================================================================
THEMES = {  # palette des vitraux, des livres, des sols et des tissus de chaque quartier
    "histoire": dict(vitre=("Rouge", "Orange", "Or", "Bleu", "Or"), livres=("LivreRouge", "LivreOcre", "LivreVert", "Bois"), tissu="TissuRouge"),
    "magie": dict(vitre=("Violet", "Bleu", "Or", "Rouge", "Or"), livres=("LivreViolet", "LivreOcre", "LivreRouge", "Bois"), tissu="TissuViolet"),
    "cartes": dict(vitre=("Bleu", "Clair", "Or", "Rouge", "Or"), livres=("LivreBleu", "LivreCreme", "LivreOcre", "Bois"), tissu="TissuBleu"),
    "nature": dict(vitre=("Vert", "Clair", "Or", "Orange", "Or"), livres=("LivreVert", "LivreOcre", "LivreCreme", "Bois"), tissu="TissuVert"),
    "metiers": dict(vitre=("Orange", "Or", "Rouge", "Clair", "Bleu"), livres=("LivreNoir", "LivreRouge", "LivreOcre", "Bois"), tissu="TissuOcre"),
}


def sol(k, m, x0, x1, y0, y1, z=0.0, v=1):
    if x1 - x0 > 1e-3 and y1 - y0 > 1e-3:
        face(k, m, [(x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z)], (0, 0, v))


def motif(i, j, a, b):
    """Carreau (i, j) d'un tapis de marbre de période 8 : bandes, cabochons dorés, rosace en losange."""
    u, v = i % 8, j % 8
    if u == 0 and v == 0:
        return "DalleOr"
    if u == 0 or v == 0:
        return b
    d = abs(u - 4) + abs(v - 4)
    return {0: "DalleOr", 1: b, 2: a, 3: "DalleRose"}.get(d, a)


def dallage(k, x0, x1, y0, y1, a="DalleA", b="DalleB", pas=5, creux=None):
    nx, ny = round((x1 - x0) / pas), round((y1 - y0) / pas)
    for i in range(nx):
        for j in range(ny):
            p, r = x0 + i * pas, y0 + j * pas
            if creux and creux[0] <= p < creux[1] and creux[2] <= r < creux[3]:
                continue
            sol(k, b if i in (0, nx - 1) else motif(i, j, a, b), p, p + pas, r, r + pas)


def rosace_sol(k, x, y, R, b, n=16):
    """Médaillon de marbre incrusté : disque, filet doré, étoile à n branches à deux tons."""
    def d(m, r_, z, nb=48):
        face(k, m, [(x + r_ * math.cos(i * math.tau / nb), y + r_ * math.sin(i * math.tau / nb), z) for i in range(nb)], (0, 0, 1))
    d("DalleOr", R, .04)
    d(b, R * .97, .07)
    d("DalleOr", R * .86, .1)
    d("DalleA", R * .84, .13)
    for i in range(n):       # chaque branche : une moitié claire, une moitié sombre
        a = i * math.tau / n
        l_ = R * (.8 if i % 2 == 0 else .55)
        for s, m in ((1, b), (-1, "DalleOr")):
            q = a + s * math.pi / n
            face(k, m, [(x, y, .17), (x + l_ * math.cos(a), y + l_ * math.sin(a), .17), (x + R * .3 * math.cos(q), y + R * .3 * math.sin(q), .17)], (0, 0, 1))
    d("DalleOr", R * .17, .21, 24)
    d(b, R * .13, .24, 24)


for nom, b_ in (("sol_pavillon_rouge", "DalleB"), ("sol_pavillon_nuit", "Sombre")):
    k = B.kit(nom)
    dallage(k, -120, 120, -120, 120, "DalleA", b_)
    rosace_sol(k, 0, 0, 46, b_)
    for a in range(4):
        rosace_sol(k, 97 * math.cos(math.radians(45 + 90 * a)) * 1.03, 97 * math.sin(math.radians(45 + 90 * a)) * 1.03, 13, b_, 8)
k = B.kit("sol_pavillon_puits")
dallage(k, -120, 120, -120, 120, "DalleA", "Sombre", 6, (18, 42, -42, 42))
for x0, x1, y0, y1 in ((18, 18, -42, 42), (42, 42, -42, 42), (18, 42, -42, -42), (18, 42, 42, 42)):
    face(k, "Moulure", [(x0, y0, 0), (x1, y1, 0), (x1, y1, -8), (x0, y0, -8)], (30 - (x0 + x1) / 2, -(y0 + y1) / 2, 0))
PUITS = k      # le garde-corps de la trémie est ajouté plus bas
k = B.kit("sol_galerie")
dallage(k, -120, 120, -60, 60, "DalleA", "DalleC")
k = B.kit("sol_nef")
dallage(k, -180, 180, -60, 60, "DalleA", "DalleB")
k = B.kit("sol_rotonde")
rr = [0, 24, 34, 46, 50, 58, 66, 78, 90, 94, 104, 114, 124, 134, 138, 148, 158, 168, 178, 182, 196]
for i in range(96):
    a, b = (i + .5) * math.tau / 96, (i + 1.5) * math.tau / 96
    for j, (p, q) in enumerate(zip(rr, rr[1:])):
        c, f = math.cos, math.sin
        if j in (3, 8, 13, 18):
            m = "DalleOr"
        else:
            m = ("DalleA", "DalleRose", "DalleB", "DalleC")[((i + j) % 2) * 2 + ((i // 4 + j // 2) % 2)] if j % 3 else ("DalleA", "DalleC")[(i // 2 + j) % 2]
        pts = [(p * c(a), p * f(a), 0), (q * c(a), q * f(a), 0), (q * c(b), q * f(b), 0), (p * c(b), p * f(b), 0)]
        face(k, m, pts if p else pts[1:3] + [(0, 0, 0)], (0, 0, 1))
PETAL = lambda t0, r0, r1, w: [((r0 + (r1 - r0) * u) * math.cos(t0) - v * w * math.sin(math.pi * u ** .8) * math.sin(t0), (r0 + (r1 - r0) * u) * math.sin(t0) + v * w * math.sin(math.pi * u ** .8) * math.cos(t0))
                              for v, us in ((1, [i / 10 for i in range(11)]), (-1, [i / 10 for i in range(9, 0, -1)])) for u in us]
for i in range(12):          # grande rosace à douze pétales et étoile de vingt-quatre branches
    t0 = math.radians(30 * i)
    for z_, m, a_ in ((.05, "DalleOr", (92, 180, 20)), (.1, "DalleB", (95, 177, 17.6)), (.15, "DalleOr", (104, 166, 11)), (.2, "DalleC", (107, 163, 9)), (.25, "DalleOr", (118, 150, 4))):
        face(k, m, [(x, y, z_) for x, y in PETAL(t0, *a_)], (0, 0, 1))
    t1 = t0 + math.radians(15)
    for z_, m, a_ in ((.05, "DalleOr", (136, 181, 11)), (.1, "DalleC", (139, 178, 9)), (.15, "DalleOr", (148, 170, 4))):
        face(k, m, [(x, y, z_) for x, y in PETAL(t1, *a_)], (0, 0, 1))
    for z_, m, r_ in ((.3, "DalleOr", 6.4), (.35, "DalleB", 5)):
        face(k, m, [(100 * math.cos(t1) + r_ * math.cos(q * math.tau / 14), 100 * math.sin(t1) + r_ * math.sin(q * math.tau / 14), z_) for q in range(14)], (0, 0, 1))
for i in range(12):
    a0, a1 = math.radians(15 + 30 * i), math.radians(45 + 30 * i)
    for j in range(12):
        a, b = a0 + (a1 - a0) * j / 12, a0 + (a1 - a0) * (j + 1) / 12
        mi = (a0 + a1) / 2
        ra, rb = AP / math.cos(a - mi), AP / math.cos(b - mi)
        ca, sa, cb, sb = math.cos(a), math.sin(a), math.cos(b), math.sin(b)
        for q in range(5):
            f0, f1 = q / 5, (q + 1) / 5
            pa, qa, pb, qb = 196 + (ra - 196) * f0, 196 + (ra - 196) * f1, 196 + (rb - 196) * f0, 196 + (rb - 196) * f1
            m = "DalleOr" if q == 0 and j % 4 == 0 else "DalleB" if q in (0, 4) else ("DalleA", "DalleRose", "DalleC")[(j + 2 * q) % 3]
            face(k, m, [(pa * ca, pa * sa, 0), (qa * ca, qa * sa, 0), (qb * cb, qb * sb, 0), (pb * cb, pb * sb, 0)], (0, 0, 1))


# --- murs ------------------------------------------------------------------------------------------------------------
def corniche(k, L, z, y, s, m="Moulure"):
    """Corniche à deux ressauts sur la face y (s = sens de la saillie)."""
    boite(k, m, (0, y + s * .6, z), (L, 1.2, 2))
    boite(k, m, (0, y + s * 1.1, z + 1.6), (L, 2.2, 1.2))


def baie_porte(k, x, w, zs, za, y=4.0, z0=0):
    for s in (-1, 1):
        moulure_arc(k, "Moulure", x, w + 2, zs, za + 1, s * (y + .2), 1.4, 12, z0)
        moulure_arc(k, "Moulure", x, w + 6, zs, za + 3.4, s * (y + .1), .8, 12, z0)


def medaillon_peint(k, x, y, z, r, s, motif=0):
    """Médaillon peint à cadre doré : soleil, lune, étoile ou livre. s = sens de la face."""
    disque(k, "Nuit", (x, y + s * .15, z), r, 20, (0, s, 0))
    anneau(k, "Or", (x, y + s * .3, z), r, r * .09, 20, 5, "y")
    if motif % 3 == 0:
        disque(k, "Or", (x, y + s * .3, z), r * .36, 12, (0, s, 0))
        for i in range(12):
            a = i * math.tau / 12
            q = lambda t, d: (x + r * d * math.cos(t), y + s * .3, z + r * d * math.sin(t))
            face(k, "Or", [q(a - .12, .42), q(a + .12, .42), q(a, .82)], (0, s, 0))
    elif motif % 3 == 1:
        n = 8
        p = [(math.cos(t) * .6, math.sin(t) * .6) for t in [math.radians(-100 + 200 * i / n + 180) for i in range(n + 1)]]
        q = [(math.cos(t) * .5 + .22, math.sin(t) * .5) for t in [math.radians(-105 + 210 * i / n + 180) for i in range(n + 1)]]
        for i in range(n):
            face(k, "Or", [(x + r * a, y + s * .3, z + r * b) for a, b in (p[i], p[i + 1], q[i + 1], q[i])], (0, s, 0))
        for a, b in ((.4, .2), (.2, -.3), (.5, -.1)):
            disque(k, "Or", (x + r * a, y + s * .3, z + r * b), r * .07, 4, (0, s, 0))
    else:
        for t in (-1, 1):
            face(k, "Papier", [(x, y + s * .3, z - r * .3), (x + t * r * .6, y + s * .3, z - r * .15), (x + t * r * .6, y + s * .3, z + r * .4), (x, y + s * .3, z + r * .25)], (0, s, 0))
            for u in (0, .15, .3):
                face(k, "Or", [(x + t * r * .08, y + s * .4, z - r * (.17 - u)), (x + t * r * .52, y + s * .4, z - r * (.06 - u)), (x + t * r * .52, y + s * .4, z - r * (.02 - u)), (x + t * r * .08, y + s * .4, z - r * (.13 - u))], (0, s, 0))


k = B.kit("mur_porte")
hauts = [trou(x, 12, GAL, GAL + 13, GAL + 19) for x in (-100, 100)]
mur(k, "Pierre", 240, MUR, 8, [trou(0, 40, 0, 20, 40)] + hauts, 0)
baie_porte(k, 0, 40, 20, 40)
for t in hauts:
    for s in (-1, 1):
        moulure_arc(k, "Moulure", t["x"], 13, t["zs"], t["za"] + .6, s * 4.1, .8, 6, GAL)
        medaillon_peint(k, t["x"], s * 4, 86, 8, s, 1 if t["x"] > 0 else 2)
for s in (-1, 1):
    corniche(k, 240, 98, s * 4, s)
boite(k, "Ardoise", (0, 0, MUR + 1), (240, 9.6, 2))
for s in (-1, 1):
    k.col((s * 70, 0, 25), (100, 8, 50))
    k.col((s * 113, 0, 82), (14, 8, 64))
    k.col((s * 100, 0, 92), (12, 8, 44))
k.col((0, 0, 45), (40, 8, 10))
k.col((0, 0, 82), (188, 8, 64))


def mur_exterieur(nom, porte):
    """Travée de façade de 120 : verrière haute, arcature basse, dehors vers +Y."""
    k = B.kit(nom)
    t = [trou(0, 48, 54, 74, 95)]
    if porte:
        t.append(trou(0, 24, 0, 18, 32))
    mur(k, "Pierre", 120, MUR, 8, t)
    for c, w in ((-38, 44), (38, 44)) if porte else ((0, 120),):
        boite(k, "Socle", (c, 5, 3.6), (w, 2.4, 7.2), sans=("-z",))
        boite(k, "Moulure", (c, 5, 7.6), (w, 2.8, .9))
    for s in (-1, 1):   # chaînages d'angle
        for i in range(9):
            w = 5 if i % 2 else 8
            boite(k, "Socle", (s * (60 - w / 2), 4.4, 51.5 + 6 * i), (w, 1, 5), sans=("-y",))
    corniche(k, 120, 46, 4, 1)
    corniche(k, 120, 104, 4, 1)
    corniche(k, 120, 98, -4, -1)
    moulure_arc(k, "Moulure", 0, 52, 74, 98, 4.3, 1.2, 12, 54)
    moulure_arc(k, "Moulure", 0, 51, 74, 97, -4.2, 1.0, 12, 54)
    for s in (-1, 1):
        tour(k, "Moulure", [(1.6, 52), (1.6, 76), (2.2, 77), (0, 90)], 6, (s * 30, 5, 0), lisse=False)
        anneau(k, "Moulure", (s * 43, 4.2, 74), 8, 1, 14, 5, "y")       # quadrilobes entre les baies
        for i in range(4):
            a = math.pi / 4 + i * math.pi / 2
            anneau(k, "Moulure", (s * 43 + 3.4 * math.cos(a), 4.2, 74 + 3.4 * math.sin(a)), 3, .6, 8, 4, "y")
    for x in (-45, -27, 27, 45) if porte else (-45, -27, -9, 9, 27, 45):  # arcature aveugle
        moulure_arc(k, "Moulure", x, 16, 28, 40, 4.4, .9, 6, 6)
        face(k, "Vitrail_Or", [(x + a, 4.25, z) for a, z in [(-5, 11)] + arc(10, 27, 36, 6) + [(5, 11)]], (0, 1, 0))
        boite(k, "Moulure", (x, 4.5, 21), (.9, .7, 26))
        for z in (17, 24, 30):
            boite(k, "Moulure", (x, 4.5, z), (10, .6, .6))
    if porte:
        for s in (-1, 1):
            moulure_arc(k, "Moulure", 0, 25, 18, 32.8, s * 4.3, 1.3, 10, 0)
        moulure_arc(k, "Moulure", 0, 31, 18, 37, 4.5, .9, 10, 0)
    boite(k, "Moulure", (0, 3.4, MUR + .7), (120, 2.6, 1.6))
    boite(k, "Moulure", (0, 3.4, MUR + 7), (120, 2.2, 1))
    for i in range(12):
        boite(k, "Moulure", (-55 + 10 * i, 3.4, MUR + 4), (1.6, 1.6, 6), sans=("-z", "+z"))
    boite(k, "Ardoise", (0, -1, MUR + .4), (120, 7, .8))
    if porte:
        for s in (-1, 1):
            k.col((s * 36, 0, 58), (48, 8, 116))
        k.col((0, 0, 73), (24, 8, 82))
    else:
        k.col((0, 0, 58), (120, 8, 116))


mur_exterieur("mur_verriere", False)
mur_exterieur("mur_verriere_porte", True)
for th, d in THEMES.items():
    vitrail(B.kit("vitrail_" + th, "decor"), 48, 54, 74, 95, d["vitre"])

k = B.kit("contrefort")
boite(k, "Pierre", (0, 11, 24), (9, 14, 48))
boite(k, "Pierre", (0, 9, 66), (8, 10, 36))
boite(k, "Pierre", (0, 7.5, 100), (7, 7, 32))
for y0, y1, z in ((14, 18, 48), (11, 14, 84)):
    boite(k, "Moulure", (0, y1 / 2 + 2, z + .5), (9.4, y1 - 4, 1))
    face(k, "Moulure", [(-4.6, y1, z + 1), (4.6, y1, z + 1), (4.6, y0 - .5, z + 8), (-4.6, y0 - .5, z + 8)], (0, 1, .5))
    for s in (-1, 1):
        face(k, "Moulure", [(s * 4.6, y1, z + 1), (s * 4.6, y0 - .5, z + 8), (s * 4.6, y0 - .5, z + 1)], (s, 0, 0))
boite(k, "Socle", (0, 11, 3.6), (11.4, 16.6, 7.2))
prisme(k, "Moulure", [(-2.5, 54), (2.5, 54), (2.5, 72), (0, 77), (-2.5, 72)], 14, 14.6)
pinacle(k, "Moulure", 0, 7.5, 114, 7, 46)
k.col((0, 11, 58), (9, 14, 116))


# --- planchers, garde-corps, escaliers -------------------------------------------------------------------------------
def cadre_socle(k, L, H, z, y, m="Or"):
    """Panneau mouluré sur une face verticale : cadre doré en relief."""
    for s in (-1, 1):
        boite(k, m, (0, y - .1, z + s * H / 2), (L, .3, .3))
        boite(k, m, (s * L / 2, y - .1, z), (.3, .3, H + .3))


def garde_corps(k, x0, x1, y, z, m="Moulure", col=True):
    """Balustrade le long de X, avec sa collision ; m = "Fer" : fer forgé et main courante de bois."""
    L, c = x1 - x0, (x0 + x1) / 2
    if m == "Fer":
        boite(k, "Fer", (c, y, z + .5), (L, .6, .4))
        boite(k, "Fer", (c, y, z + 3.1), (L, .4, .3))
        boite(k, "Bois", (c, y, z + 4), (L, 1.4, .6))
        n = max(2, round(L / 6))
        for i in range(n):
            x = x0 + (i + .5) * L / n
            for d in (-2.2, 0, 2.2):
                tube(k, "Fer", (x + d, y, z), (x + d, y, z + 3.8), .22, None, 4, False)
            anneau(k, "Fer", (x, y, z + 1.8), .95, .16, 8, 3, "y")
        for x in (x0 + .6, x1 - .6):
            boite(k, "Bois", (x, y, z + 2.4), (1.2, 1.4, 4.8), sans=("-z",))
        if col:
            k.col((c, y, z + 2), (L, 1, 4))
        return
    boite(k, m, (c, y, z + .4), (L, 1.4, .8), sans=("-z",))
    boite(k, m, (c, y, z + 3.9), (L, 1.6, .7))
    n = max(1, round(L / 3.4))
    for i in range(n):
        x = x0 + (i + .5) * L / n
        tube(k, m, (x, y, z + .8), (x, y, z + 3.6), .5, .32, 5, False)
    for x in (x0 + .8, x1 - .8):
        boite(k, m, (x, y, z + 2.3), (1.6, 1.8, 4.6), sans=("-z",))
    if col:
        k.col((c, y, z + 2), (L, 1, 4))


def prisme_y(k, m, pts, x0, x1):
    """Contour (y, z) extrudé de x0 à x1."""
    s = sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(pts, pts[1:] + pts[:1]))
    if s < 0:
        pts = pts[::-1]
    face(k, m, [(x1, y, z) for y, z in pts])
    face(k, m, [(x0, y, z) for y, z in pts[::-1]])
    for a, b in zip(pts, pts[1:] + pts[:1]):
        face(k, m, [(x0, a[0], a[1]), (x0, b[0], b[1]), (x1, b[0], b[1]), (x1, a[0], a[1])])


def plancher(k, L, y0, y1, trous=(), consoles=()):
    """Tribune adossée : plateau bois sur poutres, rive moulurée, garde-corps en y0 sauf dans `trous`."""
    c, p = (y0 + y1) / 2, y1 - y0
    boite(k, "BoisClair", (0, c, GAL - .6), (L, p, 1.2))
    parquet(k, -L / 2, L / 2, y0 + 2, y1, GAL)
    boite(k, "Bois", (0, y0 + .6, GAL - 1.5), (L, 1.4, 3.2))
    for i in range(round(L / 12)):
        boite(k, "Bois", (-L / 2 + 6 + 12 * i, c, GAL - 2), (1.8, p - 1.5, 1.8), sans=("+z",))
    for x in consoles:
        prisme_y(k, "Moulure", [(y1, GAL - 3), (y1, GAL - 17), (y1 - 3, GAL - 15), (y1 - 12, GAL - 5), (y1 - 14, GAL - 3)], x - 1.4, x + 1.4)
    x = -L / 2
    for a, b in list(trous) + [(L / 2, L / 2)]:
        if a - x > .5:
            garde_corps(k, x, a, y0 + 1, GAL, "Fer")
        x = b
    k.col((0, c, GAL - .7), (L, p, 1.4))


for s in (-1, 1):
    with repere(PUITS, 30 + s * 13, 0, 0, 90):
        garde_corps(PUITS, -43, 43, 0, 0, col=False)
    PUITS.col((30 + s * 13, 0, 2), (1, 86, 4))
with repere(PUITS, 30, 0, 0):
    garde_corps(PUITS, -13, 13, 43, 0, col=False)
PUITS.col((30, 43, 2), (27, 1, 4))

PALIER = (34, 48)     # ouverture du garde-corps à l'arrivée de l'escalier (escalier décalé de -6)
for nom, t in (("tribune", ()), ("tribune_escalier", (PALIER,))):
    k = B.kit(nom)
    plancher(k, 120, -PROF, -4, t)

k = B.kit("escalier")  # volée d'un étage, arrivée du côté +X ; bord de tribune en y = 0, volée côté -Y
RUN = 80
for i in range(GAL):
    x = -40 + RUN * (i + .5) / GAL
    boite(k, "Moulure", (x, -6, i + .5), (RUN / GAL + .02, 11, 1), sans=("-z", "+x") if i < GAL - 1 else ("-z",))
prisme(k, "Bois", [(-40, -.9), (-37, -.9), (40, 47.5), (54, 47.5), (54, 49), (40, 49)], -11.2, -.8)
boite(k, "Moulure", (47, -6, 49.45), (14, 12, 1))
for y in (-11.5, -.5):
    prisme(k, "Bois", [(-41.5, -.05), (-39, -.05), (41, 47.6), (41, 50.6), (-41.5, 1.2)], y - .5, y + .5)
    chemin(k, "Bois", [(-40, y, 4.2), (40, y, 54.2)], .6, 6)
    for i in range(12):
        x = -39 + 78 * i / 11
        z = (x + 40) * GAL / RUN
        tube(k, "Fer", (x, y, z + .4), (x, y, z + 4), .28, None, 4, False)
    boite(k, "Bois", (-40.6, y, 2.6), (1.8, 1.8, 5.2))
    sphere(k, "Or", (-40.6, y, 5.9), 1, n=8, rangs=5)
    k.col_rampe((-40, y, 4), (40, y, 54), 1, 4.6)
garde_corps(k, 40, 54, -11.4, 49.95, "Bois")
with repere(k, 53.4, -6, 49.95, 90):
    boite(k, "Bois", (0, 0, 3.6), (10, 1, .7))
    for i in range(4):
        tube(k, "Fer", (-3.6 + 2.4 * i, 0, 0), (-3.6 + 2.4 * i, 0, 3.4), .28, None, 4, False)
tube(k, "Bois", (50, -10, 0), (50, -10, 47.6), 1.2, 1, 8)
for z in (1, 12, 24, 36, 46):
    tour(k, "Fer", [(1.2, z - .8), (1.7, z - .4), (1.7, z + .4), (1.1, z + .8)], 8, (50, -10, 0))
for i in range(1, 10):
    x = -37 + 77 * i / 10
    boite(k, "Bois", (x, -6, -.9 + (x + 37) * 48.4 / 77 - .5), (1.1, 10.2, 1.4))
k.col((53.5, -6, 52), (1, 11, 4))
k.col_rampe((-40, -6, 0), (40, -6, GAL), 11, 1.2)
k.col((47, -6, 49.3), (14, 12, 1.4))
k.col((50, -10, 23), (2, 2, 44))

DEPART = (-60, -46)   # ouverture du garde-corps au départ de la volée suivante
for nom, t in (("tribune_pavillon", False), ("tribune_pavillon_escalier", True), ("tribune_donjon", 2)):
    k = B.kit(nom)
    for r in range(4):
        long_ = 232 if r % 2 == 0 else 152
        seg = ([(-76, PALIER[0]), (PALIER[1], 76)] if t == 1 else [(-76, DEPART[0]), (DEPART[1], PALIER[0]), (PALIER[1], 76)]) if t and r % 2 == 0 else [(-76, 76)]
        with repere(k, rot=90 * r):
            boite(k, "BoisClair", (0, 96, GAL - .6), (long_, 40, 1.2))
            parquet(k, -long_ / 2, long_ / 2, 78, 116, GAL)
            boite(k, "Bois", (0, 76.6, GAL - 1.5), (154, 1.4, 3.2))
            for i in range(10):
                if abs(-108 + 24 * i) < long_ / 2:
                    boite(k, "Bois", (-108 + 24 * i, 96, GAL - 2), (1.8, 39, 1.8), sans=("+z",))
            for p, q in seg:
                garde_corps(k, p, q, 77, GAL, "Fer", False)
        a = math.radians(90 * r)
        ca, sa = round(math.cos(a)), round(math.sin(a))
        k.col((-sa * 96, ca * 96, GAL - .7), (long_, 40, 1.4), a)
        for p, q in seg:
            c = (p + q) / 2
            k.col((c * ca - 77 * sa, c * sa + 77 * ca, GAL + 2), (q - p, 1, 4), a)


# --- pavillons -------------------------------------------------------------------------------------------------------
def plafond_plat(k, x0, x1, y0, y1, z, pas=20):
    """Plafond à caissons de bois, étoiles dorées au centre des caissons."""
    sol(k, "Bois", x0, x1, y0, y1, z, -1)
    L, P = (x1 - x0, y1 - y0)
    n, q = max(1, round(L / pas)), max(1, round(P / pas))
    for i in range(n + 1):
        boite(k, "BoisClair", (x0 + L * i / n, (y0 + y1) / 2, z - 1), (1.8, P, 2), sans=("+z",))
    for j in range(q + 1):
        boite(k, "BoisClair", ((x0 + x1) / 2, y0 + P * j / q, z - .8), (L, 1.4, 1.6), sans=("+z",))
    for i in range(n):
        for j in range(q):
            disque(k, "Or", (x0 + L * (i + .5) / n, y0 + P * (j + .5) / q, z - .2), 2.6, 8, (0, 0, -1))


for nom in ("voute_pavillon", "voute_etoilee"):
    k = B.kit(nom)
    etoilee = nom == "voute_etoilee"
    for r in range(4):
        with repere(k, rot=90 * r):
            with repere(k, 0, 80, 0):
                mur(k, "Pierre", 153, 118 if etoilee else 143, 6, [trou(x, 45, 0, 72, 100) for x in (-51, 0, 51)], 0)
                for x in (-51, 0, 51):
                    moulure_arc(k, "Moulure", x, 46, 72, 100.6, -3, 1, 10)
                if not etoilee:
                    for x, m in ((-34, 0), (0, 2), (34, 1)):
                        medaillon_peint(k, x, -3, (116, 122, 116)[(x > 0) + (x >= 0)] , 8 if x else 11, -1, m + r)
            for x in (-25.5, 25.5):
                for s in (-1, 1):
                    tube(k, "Moulure", (x + s * 3, 77, 0), (x + s * 3, 77, 72), .9, None, 6, False)
                    tube(k, "Moulure", (x + s * 3, 83, 0), (x + s * 3, 83, 72), .9, None, 6, False)
                boite(k, "Moulure", (x, 80, 72.6), (9, 8.4, 1.8))
                boite(k, "Moulure", (x, 80, 1.5), (9, 8.4, 3))
            pilier(k, "Pierre", "Moulure", 80, 80, 0, 104, 6)
            w_ = 116 if r % 2 == 0 else 83
            plafond_plat(k, -w_, w_, 83, 116, 107)
    if etoilee:
        n = 24
        prof_ = [(74, 118), (71, 126), (62, 139), (47, 150), (26, 157), (0, 160)]
        for (r0, z0_), (r1, z1_) in zip(prof_, prof_[1:]):
            for i in range(n):
                a, b = i / n * math.tau, (i + 1) / n * math.tau
                q = [(r0 * math.cos(a), r0 * math.sin(a), z0_), (r0 * math.cos(b), r0 * math.sin(b), z0_)]
                q += [(r1 * math.cos(b), r1 * math.sin(b), z1_), (r1 * math.cos(a), r1 * math.sin(a), z1_)] if r1 else [(0, 0, z1_)]
                face(k, "Nuit", q, (0, 0, -1), True)
        f = lambda t: 77 / max(abs(math.cos(t)), abs(math.sin(t)))
        for i in range(n):  # raccord carré-cercle
            a, b = i / n * math.tau, (i + 1) / n * math.tau
            face(k, "Nuit", [(74 * math.cos(a), 74 * math.sin(a), 118), (74 * math.cos(b), 74 * math.sin(b), 118),
                             (f(b) * math.cos(b), f(b) * math.sin(b), 117.8), (f(a) * math.cos(a), f(a) * math.sin(a), 117.8)], (0, 0, -1))
        anneau(k, "Or", (0, 0, 118), 74, 1.2, 24, 5)
        anneau(k, "Or", (0, 0, 149), 48, .8, 24, 5)
        rg = random.Random("étoiles")
        for _ in range(70):
            a, t = rg.random() * math.tau, rg.uniform(.15, .95)
            sphere(k, "Bougie", (72 * t * math.cos(a), 72 * t * math.sin(a), 158 - 42 * t ** 2.4), rg.uniform(.35, .9), n=5, rangs=3)
    else:
        voute(k, "Enduit", "Moulure", 154, 154, 92, 142, n=14, ep=1.4)
    for sx in (-1, 1):
        for sy in (-1, 1):
            k.col((sx * 80, sy * 80, 53), (13, 13, 106))
            k.col((sx * 25.5, sy * 80, 36), (8, 8, 72))
            k.col((sx * 80, sy * 25.5, 36), (8, 8, 72))


k = B.kit("etage_donjon")      # un étage ouvert : piles et arcs portant la tribune du dessus
for q in range(4):
    with repere(k, rot=90 * q):
        mur(k, "Pierre", 153, GAL - 3, 6, [trou(x, 45, 0, 24, 42) for x in (-51, 0, 51)], 0, 80)
        for x in (-51, 0, 51):
            for y in (77, 83):
                moulure_arc(k, "Moulure", x, 46, 24, 42.6, y, .9, 10)
        for x in (-25.5, 25.5):
            boite(k, "Moulure", (x, 80, 24.6), (9, 8.4, 1.8))
            boite(k, "Socle", (x, 80, 2.5), (8.4, 8, 5), sans=("-z",))
            etoile(k, "Or", x, 76.6, 34, 3)
        pilier(k, "Pierre", "Moulure", 80, 80, 0, GAL - 3, 6)
        if q % 2 == 0:       # palier de départ de la volée suivante
            boite(k, "BoisClair", (-53, 70, GAL - .6), (14, 12.6, 1.2))
            boite(k, "Bois", (-53, 70, GAL - 2), (12, 11, 1.8))
            garde_corps(k, -60, -46, 64.4, GAL, "Fer", False)
            with repere(k, -59.6, 70, 0, 90):
                garde_corps(k, -6, 6, 0, GAL, "Fer", False)
            for x in (-59, -47):
                chemin(k, "Fer", [(x, 65, GAL - 2), (x, 70, GAL - 9), (x, 77, GAL - 14)], .6, 5)
for sg in (1, -1):
    k.col((-53 * sg, 70 * sg, GAL - .7), (14, 13, 1.4))
    k.col((-53 * sg, 64.4 * sg, GAL + 2), (14, 1, 4))
    k.col((-59.6 * sg, 70 * sg, GAL + 2), (1, 12, 4))
for sx in (-1, 1):
    for sy in (-1, 1):
        k.col((sx * 80, sy * 80, 23), (13, 13, 46))
        k.col((sx * 25.5, sy * 80, 21), (8, 8, 42))
        k.col((sx * 80, sy * 25.5, 21), (8, 8, 42))
HDJ = 2 * GAL      # surélévation des donjons
for nom, plein in (("mur_donjon", False), ("mur_donjon_plein", True)):   # 240 de large, de 114 à 214, dehors vers +Y
    k = B.kit(nom)
    fen = [] if plein else [trou(x, 26, 118, 130, 143) for x in (-60, 60)] + [trou(x, 48, HDJ + 54, HDJ + 74, HDJ + 95) for x in (-60, 60)]
    mur(k, "Pierre", 240, MUR + HDJ, 8, fen, MUR)
    corniche(k, 240, HDJ + 46, 4, 1)
    corniche(k, 240, HDJ + 104, 4, 1)
    corniche(k, 240, HDJ + 98, -4, -1)
    boite(k, "Moulure", (0, 3.4, HDJ + MUR + .7), (240, 2.6, 1.6))
    boite(k, "Moulure", (0, 3.4, HDJ + MUR + 7), (240, 2.2, 1))
    for i in range(20):
        boite(k, "Moulure", (-114 + 12 * i, 3.4, HDJ + MUR + 4), (1.8, 1.8, 6), sans=("-z", "+z"))
    for x in (-116, 0, 116):          # contreforts d'angle et du milieu
        boite(k, "Socle", (x, 6.5, 164), (8, 6, 104))
        pinacle(k, "Moulure", x, 6.5, 214, 7, 40)
    for x in (-60, 60):
        if plein:
            anneau(k, "Moulure", (x, 4.2, HDJ + 74), 20, 1.4, 24, 5, "y")
            etoile(k, "Moulure", x, 4.2, HDJ + 74, 17)
        else:
            petit_vitrail(k, x, 0, 26, 118, 130, 143, ("Bleu", "Or", "Or", "Bleu", "Or"))
            moulure_arc(k, "Moulure", x, 28, 130, 145, 4.3, 1.1, 10, 118)
            moulure_arc(k, "Moulure", x, 52, HDJ + 74, HDJ + 98, 4.3, 1.2, 12, HDJ + 54)
    appareil(k, -112, 112, 116, 212, 4, 1, lambda x, z: all(abs(z - c_) > 5 for c_ in (146, 204)) and
             all(not (abs(x - q) < 17 and z < 147) and not (abs(x - q) < 29 and 150 < z < 201) for q in (-60, 60)) and abs(x) > 6, nom, .3)
    k.col((0, 0, 164), (240, 8, 100))


def toit_pavillon(nom, style):
    k = B.kit(nom)
    R, z0 = 118, MUR + 2
    r1, z1, rangs = dict(pyramide=(13, z0 + 131, 18), fleche=(46, z0 + 90, 13), dome=(62, z0 + 62, 9))[style]
    for r in range(4):
        with repere(k, rot=90 * r):
            pan(k, "Ardoise", (R, -R, z0), (-R, -R, z0), (-r1, -r1, z1), (r1, -r1, z1), rangs)
            tube(k, "Cuivre", (R, -R, z0 + .5), (r1, -r1, z1 + .5), 1.3, None, 5, False)
            for x in ((-45, 45) if style != "dome" else (-60, 0, 60)):  # lucarnes
                y, z = -R + 26, z0 + 26 * (z1 - z0) / (R - r1)
                prisme(k, "Moulure", [(x - 10, z - 14), (x + 10, z - 14), (x + 10, z + 10), (x, z + 23), (x - 10, z + 10)], y - 9, y + 24)
                prisme(k, "Vitrail_Or", [(x - 6, z - 9), (x + 6, z - 9), (x + 6, z + 8), (x, z + 16), (x - 6, z + 8)], y - 9.4, y - 8.9)
                boite(k, "Moulure", (x, y - 9.4, z + 1), (1, .8, 20))
                boite(k, "Moulure", (x, y - 9.4, z), (12, .8, 1))
                for s in (-1, 1):
                    face(k, "Ardoise", [(x + s * 13, y - 12, z + 7), (x, y - 12, z + 25), (x, y + 30, z + 25), (x + s * 13, y + 20, z + 7)], (s, 0, 1))
                fleuron(k, "Cuivre", x, y - 10, z + 24.4, 12)
    for q, (x, y) in enumerate(((92, 30), (-30, 92), (-92, -30), (30, -92))):     # souches de cheminées
        zc = z0 + (R - 92) * (z1 - z0) / (R - r1)
        boite(k, "Socle", (x, y, zc + 13), (11, 11, 40))
        boite(k, "Moulure", (x, y, zc + 33.6), (13.6, 13.6, 2.4))
        for a in (-3, 3):
            for b in (-3, 3):
                tour(k, "Cuivre", [(1.7, zc + 34), (1.4, zc + 40), (2, zc + 40.6), (1.8, zc + 42)], 7, (x + a, y + b, 0))
    if style == "pyramide":
        boite(k, "Moulure", (0, 0, z1), (28, 28, 3))
        for sx in (-1, 1):
            for sy in (-1, 1):
                boite(k, "Moulure", (sx * 10.5, sy * 10.5, z1 + 12), (3, 3, 22))
        boite(k, "Sombre", (0, 0, z1 + 11), (17, 17, 20))
        boite(k, "Moulure", (0, 0, z1 + 24), (27, 27, 2.4))
        tour(k, "Ardoise", [(19, z1 + 25), (10, z1 + 38), (3, z1 + 66), (0, z1 + 74)], 4, lisse=False)
        fleuron(k, "Or", 0, 0, z1 + 70, 18)
    elif style == "fleche":
        boite(k, "Pierre", (0, 0, z1 + 14), (88, 88, 40))
        for r in range(4):
            with repere(k, rot=90 * r):
                for x in (-24, 0, 24):
                    prisme(k, "Vitrail_Or", [(x - 7, z1 + 2), (x + 7, z1 + 2), (x + 7, z1 + 20), (x, z1 + 28), (x - 7, z1 + 20)], -44.6, -44.2)
                    moulure_arc(k, "Moulure", x, 15, z1 + 20, z1 + 29, -44.6, 1, 6, z1 + 2)
                boite(k, "Moulure", (0, -44.6, z1 + 33), (92, 3, 3))
                pinacle(k, "Moulure", 44, -44, z1 + 20, 8, 50)
        tour(k, "Ardoise", [(56, z1 + 34), (34, z1 + 62), (14, z1 + 130), (3, z1 + 186), (0, z1 + 190)], 8, lisse=False)
        fleuron(k, "Or", 0, 0, z1 + 186, 28)
    else:
        tour(k, "Pierre", [(60, z1 - 4), (60, z1 + 34)], 8, lisse=False)
        tour(k, "Moulure", [(60, z1 + 33), (65, z1 + 36), (65, z1 + 39), (60, z1 + 40)], 8, lisse=False)
        boite(k, "Moulure", (0, 0, z1), (126, 126, 3))
        for i in range(8):
            with repere(k, rot=45 * i):
                prisme(k, "Vitrail_Bleu", [(-9, z1 + 6), (9, z1 + 6), (9, z1 + 20), (0, z1 + 30), (-9, z1 + 20)], -56, -55.6)
                moulure_arc(k, "Moulure", 0, 19, z1 + 20, z1 + 31, -56, 1.2, 8, z1 + 5)
        P_ = [(61, z1 + 39), (66, z1 + 52), (63, z1 + 68), (50, z1 + 86), (30, z1 + 100), (13, z1 + 108), (11, z1 + 110)]
        tour(k, "Cuivre", P_, 16)
        for i in range(8):
            a = i * math.tau / 8
            chemin(k, "Or", [((r_ + .4) * math.cos(a), (r_ + .4) * math.sin(a), z_) for r_, z_ in P_], 1, 5)
        tour(k, "Moulure", [(11, z1 + 109), (11, z1 + 126), (14, z1 + 127), (14, z1 + 129)], 8, lisse=False)
        tour(k, "Cuivre", [(13, z1 + 129), (12, z1 + 138), (4, z1 + 146), (2, z1 + 160), (0, z1 + 162)], 8)
        fleuron(k, "Or", 0, 0, z1 + 156, 20)


for s_ in ("pyramide", "fleche", "dome"):
    toit_pavillon("toit_" + s_, s_)

# --- galeries (travées de 240 × 120, axe le long de Y) ----------------------------------------------------------------
k = B.kit("travee_galerie")
for s in (-1, 1):
    with repere(k, s * 80, 0, 0, 90):
        mur(k, "Pierre", 120, 143, 6, [trou(0, 100, 0, 52, 101)], 0)
        for q in (-1, 1):
            moulure_arc(k, "Moulure", 0, 101, 52, 101.6, q * 3, 1.3, 14)
            moulure_arc(k, "Moulure", 0, 107, 52, 105, q * 3, .8, 14)
        for x, m in ((-42, 0), (0, 2), (42, 1)):
            medaillon_peint(k, x, s * 3, 112 if x else 118, 8, s, m)
    x0, x1 = (83, 116) if s > 0 else (-116, -83)
    plafond_plat(k, x0, x1, -60, 60, 107)
voute(k, "Enduit", "Moulure", 154, 120, 92, 142, n=12, ep=1.4)
k = B.kit("pilier_galerie")
pilier(k, "Pierre", "Moulure", 0, 0, 0, 92, 6)
k.col((0, 0, 46), (13, 13, 92))
k = B.kit("toit_galerie")
for s in (-1, 1):
    pan(k, "Ardoise", (s * 118, -60, MUR + 2), (s * 118, 60, MUR + 2), (0, 60, MUR + 98), (0, -60, MUR + 98), 18)
    x, z = s * 84, MUR + 2 + 34 * 96 / 118
    with repere(k, x, 0, z, 90 * s):
        for u in (-30, 30):
            prisme(k, "Moulure", [(u - 11, -14), (u + 11, -14), (u + 11, 11), (u, 25), (u - 11, 11)], -11, 24)
            for w in (-4.4, 4.4):
                prisme(k, "Vitrail_Or", [(u + w - 3, -8), (u + w + 3, -8), (u + w + 3, 7), (u + w, 12), (u + w - 3, 7)], -11.5, -10.9)
            anneau(k, "Moulure", (u, -11.4, 16), 2.6, .7, 10, 5, "y")
            for q in (-1, 1):
                face(k, "Ardoise", [(u + q * 14.4, -14, 8), (u, -14, 27.4), (u, 32, 27.4), (u + q * 14.4, 22, 8)], (q, 0, 1))
            fleuron(k, "Cuivre", u, -12, 27, 13)
    boite(k, "Socle", (s * 34, 0, MUR + 98), (12, 16, 50))
    boite(k, "Moulure", (s * 34, 0, MUR + 123), (15, 19, 3))
    for y in (-4.6, 0, 4.6):
        tour(k, "Cuivre", [(2, MUR + 124), (1.6, MUR + 131), (2.3, MUR + 132), (2, MUR + 134)], 7, (s * 34, y, 0))
tube(k, "Cuivre", (0, -60, MUR + 98.6), (0, 60, MUR + 98.6), 1.4, None, 6, False)
for i in range(10):
    tour(k, "Cuivre", [(1.8, 0), (.8, 4), (2.2, 6), (1.8, 8), (0, 13)], 5, (0, -54 + 12 * i, MUR + 99))
k = B.kit("pignon_galerie")
mur(k, "Pierre", 236, 0, 6, [rond(0, MUR + 50, 20)], MUR, 0, 12, lambda x: MUR + 102 - abs(x) * 96 / 118)
anneau(k, "Moulure", (0, 3, MUR + 50), 21, 1.6, 20, 5, "y")
anneau(k, "Moulure", (0, -3, MUR + 50), 21, 1.6, 20, 5, "y")
for i in range(8):
    a, b = i * math.tau / 8, (i + 1) * math.tau / 8
    P1 = lambda t, r_: (r_ * math.cos(t), MUR + 50 + r_ * math.sin(t))
    for s in (-1, 1):
        face(k, ("Vitrail_Bleu", "Vitrail_Or")[i % 2], [(x, s * .3, z) for x, z in ((0, MUR + 50), P1(a, 20.4), P1((a + b) / 2, 20.4), P1(b, 20.4))], (0, s, 0))
    tube(k, "Moulure", (0, 0, MUR + 50), (P1(a, 20)[0], 0, P1(a, 20)[1]), .8, None, 5, False)
for s in (-1, 1):
    chemin(k, "Moulure", [(s * 118, 0, MUR + 7), (0, 0, MUR + 103)], 2.2, 6)
pinacle(k, "Moulure", 0, 0, MUR + 98, 6, 30)

# --- nefs (travées de 360 × 120, axe le long de Y) : trois étages de balcons sur le vide central ----------------------
HN = 236
HB = 152     # haut des bas-côtés
k = B.kit("travee_nef")
for s in (-1, 1):
    with repere(k, s * 60, 0, 0, 90):
        mur(k, "Pierre", 120, HN, 8, [trou(x, 32, GAL * e, GAL * e + 24, GAL * e + 43) for e in range(3) for x in (-37, 0, 37)] + [trou(0, 48, 182, 202, 223)], n=10)
        for e in range(3):
            for x in (-37, 0, 37):
                moulure_arc(k, "Moulure", x, 33, GAL * e + 24, GAL * e + 43.6, s * 4, .9, 8)
            for x in (-18.5, 18.5):
                tube(k, "Moulure", (x, s * 4.2, GAL * e), (x, s * 4.2, GAL * e + 24), 1.7, None, 6, False)
                boite(k, "Moulure", (x, 0, GAL * e + 24.6), (6.4, 10.4, 2))
                boite(k, "Moulure", (x, 0, GAL * e + 1.4), (6.4, 10.4, 2.8))
        boite(k, "Moulure", (0, s * 4.6, 154), (120, 1.6, 2.4))
        boite(k, "Moulure", (0, s * 4.6, 176), (120, 1.6, 2.4))
        for x, m in ((-45, 0), (-15, 2), (15, 1), (45, 0)):
            medaillon_peint(k, x, s * 4, 165, 7.5, s, m)
        for q in (-1, 1):
            moulure_arc(k, "Moulure", 0, 51, 202, 225, q * 4.2, 1.2, 12, 182)
        boite(k, "Moulure", (0, -s * 5, HN - 1), (120, 3, 3))
        boite(k, "Moulure", (0, -s * 5.4, HN + 6), (120, 1.6, 1))
        for i in range(10):
            boite(k, "Moulure", (-54 + 12 * i, -s * 5.4, HN + 3), (1.6, 1.6, 6), sans=("-z", "+z"))
    for y in (-18.5, 18.5):
        for e in range(3):
            k.col((s * 60, y, GAL * e + 20), (9, 6, 40))
for s in (-1, 1):
    plafond_plat(k, *sorted((s * 62, s * 178)), -60, 60, 148)
k = B.kit("voute_nef")
voute(k, "Enduit", "Moulure", 112, 120, 176, 231, n=14, ep=1.6)
k = B.kit("pilier_nef")
pilier(k, "Pierre", "Moulure", 0, 0, 0, 152, 7, 10, 6, True)
for s in (-1, 1):
    tube(k, "Moulure", (s * 6.2, 0, 150), (s * 6.2, 0, 176), 1.6, None, 6, False)
    tour(k, "Moulure", [(1.6, 172), (3.2, 176), (3.2, 178), (0, 178.4)], 8, (s * 6.2, 0, 0), lisse=False)
k.col((0, 0, 75), (15, 15, 150))

for nom, creux_, rail_ in (("balcon_nef", False, (-60, 60)), ("balcon_nef_tremie", True, (-60, 60)), ("balcon_nef_bout_g", False, (-14, 60)), ("balcon_nef_bout_d", False, (-60, 14))):
    k = B.kit(nom)   # étage d'un bas-côté : X = le long de la nef, y = 0 axe du mur extérieur, balcon en y = -130
    zones = [(-60, 60, -137, -4)] if not creux_ else [(-60, 60, -137, -18), (-60, -46, -18, -4), (48, 60, -18, -4)]
    for x0, x1, y0, y1 in zones:
        boite(k, "BoisClair", ((x0 + x1) / 2, (y0 + y1) / 2, GAL - .6), (x1 - x0, y1 - y0, 1.2), sans=("-x", "+x"))
        if y1 - y0 > 30:
            parquet(k, x0, x1, y0, y1, GAL)
        k.col(((x0 + x1) / 2, (y0 + y1) / 2, GAL - .7), (x1 - x0, y1 - y0, 1.4))
    for i in range(6):
        x = -50 + 20 * i
        y1 = -18 if creux_ and -46 < x < 48 else -4
        boite(k, "Bois", (x, (y1 - 136) / 2, GAL - 2), (1.8, y1 + 136, 1.8), sans=("+z",))
    for y in (-108, -86, -64, -42, -20):
        boite(k, "Bois", (0, y, GAL - 1.8), (120, 1.4, 1.4), sans=("+z",))
    boite(k, "Bois", (0, -136.6, GAL - 1.6), (120, 1.6, 3.6))
    boite(k, "Or", (0, -137.5, GAL - 1), (120, .3, .5))
    boite(k, "Or", (0, -137.5, GAL - 2.7), (120, .3, .5))
    for i in range(10):
        etoile(k, "Or", -54 + 12 * i, -137.4, GAL - 1.8, .9)
    for x in (-55.5, -18.5, 18.5, 55.5):
        prisme_y(k, "Bois", [(-124, GAL - 3), (-124, GAL - 16), (-126, GAL - 14), (-134, GAL - 6), (-136, GAL - 3)], x - 1.2, x + 1.2)
    garde_corps(k, *rail_, -136, GAL, "Fer")
    if creux_:
        garde_corps(k, -33, 49, -18.4, GAL, "Bois")
        with repere(k, 48.5, -11, 0, 90):
            garde_corps(k, -7, 7, 0, GAL, "Bois", False)
        k.col((48.5, -11, GAL + 2), (1, 14, 4))
        for q in ((-46, 48, -18, -18), (-46, -46, -18, -4), (48, 48, -18, -4)):
            face(k, "Bois", [(q[0], q[2], GAL), (q[1], q[3], GAL), (q[1], q[3], GAL - 3), (q[0], q[2], GAL - 3)], (1 - (q[0] + q[1]), 1 if q[2] == q[3] else 0, 0))

k = B.kit("balcon_entree")   # tribune au-dessus de l'entrée : traverse la nef, dos à la façade (y = 0), axe X
sol(k, "BoisClair", -45, 45, -46, -5, GAL)
sol(k, "Bois", -45, 45, -46, -5, GAL - 1.4, -1)
for x in range(-40, 41, 16):
    boite(k, "BoisClair", (x, -25, GAL - 2.2), (1.8, 40, 1.8), sans=("+z",))
boite(k, "Bois", (0, -46, GAL - 1.6), (90, 1.6, 3.6))
garde_corps(k, -44, 44, -45, GAL, "Fer")
medaillon_peint(k, 0, -46.8, GAL + 1, 6, -1, 2)
for x in (-34, 34):
    medaillon_peint(k, x, -46.8, GAL - 1, 3, -1, 0)
k.col((0, -25, GAL - .7), (102, 42, 1.4))

k = B.kit("escalier_apparat")   # deux volées jumelles et une passerelle au-dessus de la nef ; la rotonde est vers +Y
for s in (-1, 1):
    for i in range(GAL):
        y = -80 + 80 * (i + .5) / GAL
        boite(k, "DalleA", (s * 33, y, i + .5), (20, 80 / GAL + .02, 1), sans=("-z", "+y"))
        boite(k, "TissuRouge", (s * 33, y - .03, i + .56), (15, 80 / GAL, 1), sans=("-z", "+y"))
        boite(k, "Or", (s * 33, y - .9, i + .2), (19.6, .3, .36))
    for q, w in ((22, 2.4), (44, 2.4)):
        prisme_y(k, "Bois", [(-82, 0), (0, 0), (0, GAL), (0, GAL + 2), (-82, 2.4)], s * q - w / 2, s * q + w / 2)
        prisme_y(k, "Or", [(-82.4, 2.4), (0, GAL + 2), (0, GAL + 2.7), (-82.4, 3.1)], s * q - w * .6, s * q + w * .6)
        chemin(k, "Bois", [(s * q, -82, 6.4), (s * q, -1, GAL + 5.8)], .9, 6)
        for i in range(27):
            y = -80 + 78 * i / 26
            z = 3 + (y + 82) * 49.6 / 82
            tube(k, "Fer", (s * q, y, z - .6), (s * q, y, z + 3), .28, None, 4, False)
        for y in (-58, -40, -22):      # panneaux peints du limon
            z = (y + 80) * GAL / 80
            r_ = min(8, z * .36)
            v = s * (1 if q == 44 else -1)
            disque(k, "Nuit", (s * q + v * 1.35, y, z * .5), r_, 18, (v, 0, 0))
            anneau(k, "Or", (s * q + v * 1.4, y, z * .5), r_, .6, 18, 5, "x")
            etoile(k, "Or", s * q + v * 1.5, y, z * .5, r_ * .7, 90, .5)
        k.col_rampe((s * q, -81, 4), (s * q, 0, GAL + 4), 2.4, 4.6)
        for j in range(5):
            k.col((s * q, -72 + 16 * j, 5 * j + 2), (2.4, 16, 10 * j + 4))
        boite(k, "Bois", (s * q, -84, 4), (5, 5, 8))
        for t_ in range(4):
            with repere(k, s * q, -84, 0, 90 * t_):
                cadre_socle(k, 3.6, 5.6, 4.1, -2.55)
                etoile(k, "Or", 0, -2.6, 4.1, 1.3)
        for v in (-1, 1):
            for y in (-66, -49, -31, -12):
                z = (y + 80) * GAL / 80
                boite(k, "Bois", (s * q + v * 1.4, y, z / 2), (.8, 1.8, z), sans=("-z",))
                boite(k, "Or", (s * q + v * 1.5, y, z - .6), (1, 2.3, .7))
            boite(k, "Or", (s * q + v * 1.4, -40, 1.6), (.7, 78, .5))
            boite(k, "Bois", (s * q + v * 1.4, -40, .7), (.9, 78, 1.4), sans=("-z",))
        tour(k, "Or", [(1.6, 8), (1.8, 9), (.7, 10), (.6, 16), (2, 18)], 9, (s * q, -84, 0))
        sphere(k, "Bougie", (s * q, -84, 19.6), 1.9, n=9, rangs=6)
        k.col((s * q, -84, 8), (5, 5, 16))
    k.lumiere((s * 22, -84, 21), portee=60, intensite=1.8)
    k.col_rampe((s * 33, -80, 0), (s * 33, 0, GAL), 20, 3)
sol(k, "DalleA", -44, 44, 0, 40, GAL)
sol(k, "TissuRouge", -40, 40, 8, 32, GAL + .08)
for w, m in ((4, "Or"), (2.6, "TissuRouge")):
    pass
sol(k, "Bois", -44, 44, 0, 40, GAL - 3, -1)
for x in range(-36, 37, 12):
    boite(k, "BoisClair", (x, 20, GAL - 3.6), (1.8, 40, 1.4), sans=("+z",))
for y in (0, 40):
    boite(k, "Bois", (0, y, GAL - 1.7), (88, 1.6, 3.8))
    for z in (GAL - .7, GAL - 2.8):
        boite(k, "Or", (0, y + (-.9 if y == 0 else .9), z), (88, .3, .5))
    for i in range(9):
        etoile(k, "Or", -40 + 10 * i, y + (-1 if y == 0 else 1), GAL - 1.7, 1)
garde_corps(k, -21, 21, .4, GAL, "Fer")
garde_corps(k, -44, 44, 39.6, GAL, "Fer")
# grand blason de l'étoile et du livre, tourné vers l'entrée
disque(k, "Nuit", (0, -1.6, GAL + 1), 7, 24, (0, -1, 0))
disque(k, "Nuit", (0, -1.3, GAL + 1), 7, 24, (0, 1, 0))
anneau(k, "Or", (0, -1.5, GAL + 1), 7, .7, 24, 6, "y")
etoile(k, "Or", 0, -1.8, GAL + 1, 5.6, 0, .8)
k.col((0, 20, GAL - 1.5), (90, 41, 3))

k = B.kit("mur_haut_nef")    # mur extérieur du deuxième étage des nefs, dehors vers +Y, de 114 à 152
mur(k, "Pierre", 120, HB, 8, [trou(0, 30, 118, 132, 145)], MUR)
petit_vitrail(k, 0, 0, 30, 118, 132, 145, ("Bleu", "Or", "Or", "Bleu", "Or"))
for s in (-1, 1):
    moulure_arc(k, "Moulure", 0, 32, 132, 147, s * 4.2, 1.1, 10, 118)
    for x in (-40, 40):
        anneau(k, "Moulure", (x, 4.2, 132), 8, 1, 14, 5, "y") if s > 0 else None
corniche(k, 120, HB - 3, 4, 1)
k.col((0, 0, 133), (120, 8, 38))

k = B.kit("toit_nef")
for s in (-1, 1):
    pan(k, "Ardoise", (s * 66, 60, HN), (s * 66, -60, HN), (0, -60, HN + 72), (0, 60, HN + 72), 14)
tube(k, "Cuivre", (0, -60, HN + 72.6), (0, 60, HN + 72.6), 1.6, None, 6, False)
for i in range(12):
    tour(k, "Or", [(1.8, 0), (.8, 5), (2.2, 7), (1.8, 9), (0, 15)], 5, (0, -55 + 10 * i, HN + 73))
for s in (-1, 1):      # lucarnes de la nef
    for u in (-30, 30):
        with repere(k, s * 46, u, HN + 24, 90 * s):
            prisme(k, "Moulure", [(-9, -12), (9, -12), (9, 7), (0, 18), (-9, 7)], -9, 18)
            prisme(k, "Vitrail_Or", [(-5.4, -7), (5.4, -7), (5.4, 6), (0, 13), (-5.4, 6)], -9.4, -8.9)
            for q in (-1, 1):
                face(k, "Ardoise", [(q * 12, -12, 4), (0, -12, 20), (0, 24, 20), (q * 12, 16, 4)], (q, 0, 1))
            fleuron(k, "Cuivre", 0, -10, 19.6, 10)
k = B.kit("toit_bas_cote")   # toit de cuivre des bas-côtés, des deux côtés
for s in (-1, 1):
    pan(k, "Cuivre", (s * 185, 60, HB), (s * 185, -60, HB), (s * 64, -60, 175), (s * 64, 60, 175), 6)
    for i in range(6):
        y = -50 + 20 * i
        chemin(k, "Cuivre", [(s * 185, y, HB + .8), (s * 64, y, 175.8)], .7, 4)
ARC = k

k = B.kit("verriere_nef")    # toit de verre d'une travée de nef : le soleil entre réellement
arcs = arc(112, 176, 236, 12)
for j in range(8):
    y0, y1 = -60 + 15 * j, -45 + 15 * j
    for i, (p, q) in enumerate(zip(arcs, arcs[1:])):
        m = "Ciel_" + ("Bleu" if (i in (0, 11)) else "Or" if (i + j) % 6 == 0 else "Rouge" if (i - j) % 6 == 0 else "Clair")
        for v in (1, -1):
            n_ = Vector((p[1] - q[1], 0, q[0] - p[0])) * v
            face(k, m, [(p[0], y0, p[1] + v * .1), (q[0], y0, q[1] + v * .1), (q[0], y1, q[1] + v * .1), (p[0], y1, p[1] + v * .1)], n_)
for y in range(-60, 61, 30):
    chemin(k, "Fer", [(x, y, z) for x, z in arcs], 1.5 if abs(y) == 60 else .9, 6)
for x, z in arcs[1:-1]:
    tube(k, "Fer", (x, -60, z), (x, 60, z), .45, None, 4, False)
for s in (-1, 1):
    boite(k, "Moulure", (s * 58, 0, 178), (6, 120, 6))
tube(k, "Or", (0, -60, 237), (0, 60, 237), 1.4, None, 6, False)
for i in range(6):
    fleuron(k, "Or", 0, -50 + 20 * i, 237, 10)

k = ARC      # arcs-boutants, dans la même pièce que le toit
for s in (-1, 1):
    with repere(k, 0, -60, 0, 0 if s > 0 else 180):
        boite(k, "Pierre", (181, 0, 160), (12, 9, 92))
        boite(k, "Moulure", (181, 0, 206), (14, 11, 3))
        pinacle(k, "Moulure", 181, 0, 206, 9, 50)
        boite(k, "Pierre", (67, 0, 204), (6, 8, 62))
        pinacle(k, "Moulure", 67, 0, HN, 7, 34)
        n = 10
        bas = lambda t: (175 - 106 * t, 168 + 46 * math.sin(t * math.pi / 2))
        for i in range(n):
            t0, t1 = i / n, (i + 1) / n
            (xa, za_), (xb, zb_) = bas(t0), bas(t1)
            prisme(k, "Moulure", [(xa, za_), (xb, zb_), (xb, max(190 + 34 * t1, zb_ + 4)), (xa, max(190 + 34 * t0, za_ + 4))], -2.6, 2.6)

k = B.kit("facade_nef")   # extrémité d'une nef, dehors vers +Y
mur(k, "Pierre", 128, HN, 10, [trou(0, 44, 0, 24, 45), rond(0, 156, 44)], n=20)
mur(k, "Pierre", 128, 0, 10, [rond(0, HN + 30, 11)], HN, 0, 10, lambda x: HN + 80 - abs(x) * 76 / 64)
for s in (-1, 1):
    with repere(k, s * 122, 0, 0):
        mur(k, "Pierre", 116, HB, 8, [trou(0, 48, 54, 74, 95), trou(0, 30, 118, 132, 145)])
        petit_vitrail(k, 0, 0, 30, 118, 132, 145)
        appareil(k, -56, 56, 8, 148, 4, 1, lambda x, z: not (abs(x) < 29 and 52 < z < 101) and not (abs(x) < 18 and 116 < z < 149) and not (6 < z < 48) and
                 all(abs(z - c_) > 5 for c_ in (46, 104, 110.5, 149)) and math.hypot(abs(x) - 40, z - 74) > 10 and math.hypot(abs(x) - 40, z - 130) > 10, s)
        moulure_arc(k, "Moulure", 0, 32, 132, 147, 4.3, 1.2, 10, 118)
        moulure_arc(k, "Moulure", 0, 52, 74, 98, 4.3, 1.2, 12, 54)
        moulure_arc(k, "Moulure", 0, 51, 74, 97, -4.2, 1, 12, 54)
        for z in (46, 104, 149):
            corniche(k, 116, z, 4, 1)
        for x in (-45, -27, -9, 9, 27, 45):
            moulure_arc(k, "Moulure", x, 16, 28, 40, 4.4, .9, 6, 6)
        for x in (-40, 40):
            anneau(k, "Moulure", (x, 4.2, 74), 8, 1, 14, 5, "y")
            anneau(k, "Moulure", (x, 4.2, 130), 8, 1, 14, 5, "y")
            etoile(k, "Or", x, 4.2, 74, 6.4)
            etoile(k, "Or", x, 4.2, 130, 6.4)
        for x in range(-50, 51, 10):       # frise d'étoiles
            etoile(k, "Or", x, 4.2, 110.5, 2.6)
        boite(k, "Socle", (0, 5, 3), (116, 3, 6), sans=("-z",))
    prisme(k, "Pierre", [(s * 64, HB), (s * 180, HB), (s * 180, HB + 5), (s * 64, 180)], -4, 4)
    chemin(k, "Moulure", [(s * 180, 0, HB + 6), (s * 64, 0, 181)], 2, 5)
    boite(k, "Pierre", (s * 64, 12, 110), (14, 22, 220))
    boite(k, "Socle", (s * 64, 12, 5), (17, 25, 10), sans=("-z",))
    for i in range(24):      # chaînages alternés
        if i % 2 and abs(8.5 * i + 14 - 112) > 5 and abs(8.5 * i + 14 - 50) > 5 and abs(8.5 * i + 14 - 160) > 5:
            boite(k, "Socle", (s * 64, 12, 8.5 * i + 14), (14.8, 22.8, 5))
    # niche et sage de marbre au bas du contrefort, colonnettes d'angle
    moulure_arc(k, "Moulure", s * 64, 11, 34, 42, 23.4, 1, 8, 14)
    disque(k, "Sombre", (s * 64, 23.1, 34), 4.8, 12, (0, 1, 0))
    boite(k, "Sombre", (s * 64, 23, 24), (9.6, .3, 20))
    boite(k, "Moulure", (s * 64, 25, 13), (11, 5, 2.4))
    with repere(k, s * 64, 25.4, 0, 180):
        personnage(k, "DalleA", 14.2, 1.15, "livre" if s > 0 else "globe", "Or", 21)
    for x in (-7.4, 7.4):
        for y in (1.6, 23.4):
            tube(k, "Moulure", (s * 64 + x, y, 10), (s * 64 + x, y, 216), 1.1, None, 7, False)
    for z in (81, 136, 190):
        prisme(k, "Moulure", [(s * 64 - 4, z - 14), (s * 64 + 4, z - 14), (s * 64 + 4, z + 8), (s * 64, z + 15), (s * 64 - 4, z + 8)], 22.8, 23.6)
        etoile(k, "Or", s * 64, 23.6, z, 3)
    for x, h in ((26, 34), (40, 20)):      # lancettes aveugles du pignon
        for q in (-1, 1):
            face(k, "Vitrail_Bleu", [(s * x - 4.5, 5.2, HN + 8), (s * x + 4.5, 5.2, HN + 8), (s * x + 4.5, 5.2, HN + h - 7), (s * x, 5.2, HN + h), (s * x - 4.5, 5.2, HN + h - 7)], (0, 1, 0))
        moulure_arc(k, "Moulure", s * x, 10.5, HN + h - 8, HN + h + 1, 5.4, 1.1, 6, HN + 7)
    for z, x in ((174, 50), (138, 50), (192, 38), (120, 38)):    # écoinçons de la rosace
        etoile(k, "Or", s * x, 5.3, z, 5)
    for z in (50, 112, 160):
        boite(k, "Moulure", (s * 64, 12, z), (16, 24, 3))
    pinacle(k, "Moulure", s * 64, 14, 220, 15, 90)
    chemin(k, "Moulure", [(s * 66, 0, HN + 3), (0, 0, HN + 82)], 2.6, 6)
    k.col((s * 101, 0, 76), (158, 8, 152))
    k.col((s * 64, 14, 58), (14, 18, 116))
for z in (104, 205, HN - 3):
    corniche(k, 128, z, 5, 1)
appareil(k, -56, 56, 6, 300, 5, 1, lambda x, z: abs(x) < (56 if z < HN else 56 - (z - HN) * 76 / 64) and not (abs(x) < 52 and z < 104) and math.hypot(x, z - 156) > 50 and
         all(abs(z - c_) > 6 for c_ in (104, 205, 211, HN - 3)) and math.hypot(x, z - HN - 30) > 15 and not (abs(abs(x) - 33) < 14 and HN < z < HN + 38), "c")
for i in range(12):
    etoile(k, "Or", -52.8 + 9.6 * i, 5.2, 211.5, 2.4)
for i in range(9):  # galerie des sages au-dessus du portail
    x = -48 + 12 * i
    moulure_arc(k, "Moulure", x, 10, 96, 102, 5.4, .8, 6, 81)
    tour(k, "Moulure", [(2, 81), (2.4, 83), (1.6, 92), (1, 94)], 6, (x, 6.4, 0))
    sphere(k, "Moulure", (x, 6.4, 95.2), 1.3, n=6, rangs=4)
for s in (-1, 1):
    moulure_arc(k, "Moulure", 0, 45, 24, 45.6, s * 5.3, 1.6, 14, 0)
    for x, m in ((-54, 0), (54, 1)):
        medaillon_peint(k, x, -5, 78 if s < 0 else 210, 8, -1, m)
anneau(k, "Moulure", (0, 5.2, 156), 46, 2.2, 32, 6, "y")
anneau(k, "Moulure", (0, -5.2, 156), 45, 1.6, 32, 6, "y")
fleuron(k, "Or", 0, 0, HN + 80, 34)
anneau(k, "Moulure", (0, 5.2, HN + 30), 12, 1.4, 16, 5, "y")
disque(k, "Sombre", (0, 0, HN + 30), 11.4, 16, (0, 1, 0))
k.col((0, 0, 98), (44, 10, 104))

k = B.kit("rosace", "decor")   # rayon 44, centrée sur l'origine
P0 = lambda r, t: (r * math.cos(t), r * math.sin(t))
for couronne, (r0, r1, n, mats) in enumerate(((0, 9, 12, ("Or", "Rouge")), (9, 24, 12, ("Bleu", "Violet")), (24, 44, 24, ("Rouge", "Bleu")))):
    for i in range(n):
        a, b = i / n * math.tau, (i + 1) / n * math.tau
        q = [P0(r1, a), P0(r1, (a + b) / 2), P0(r1, b)] + ([P0(r0, b), P0(r0, a)] if r0 else [(0, 0)])
        rr_ = (r1 - r0) * (.24 if couronne == 1 else .22)
        c0 = P0((r0 + r1) / 2 + (3 if couronne == 2 else 0), (a + b) / 2)
        for s in (-1, 1):
            face(k, "Vitrail_" + mats[i % 2], [(x, s * .15, z) for x, z in q], (0, s, 0))
            if couronne:
                disque(k, "Vitrail_" + ("Or", "Clair")[i % 2], (c0[0], s * .35, c0[1]), rr_, 10, (0, s, 0))
        if couronne:
            anneau(k, "Fer", (c0[0], 0, c0[1]), rr_, .5, 10, 4, "y")
        (x0, z0_), (x1, z1_) = P0(r0 or 2, a), P0(r1, a)
        tube(k, "Moulure", (x0, 0, z0_), (x1, 0, z1_), 1.1 if couronne else .6, None, 5, False)
        if couronne == 2:
            with repere(k, m=Matrix.Rotation(-(a + b) / 2, 4, "Y") @ Matrix.Translation((38, 0, 0)) @ Matrix.Rotation(math.pi / 2, 4, "Y")):
                moulure_arc(k, "Moulure", 0, 9.6, 0, 5.6, 0, .8, 6)
for r in (9, 24, 44):
    anneau(k, "Moulure", (0, 0, 0), r, 1.5, 32, 6, "y")

k = B.kit("porche")   # avant-corps du portail monumental, dehors vers +Y, dos à y = 5
for i, (w, d) in enumerate(((56, 8), (70, 14), (84, 20), (98, 26))):
    pr = 5 + d
    for s in (-1, 1):
        boite(k, "Pierre", (s * w / 2, pr - 3, 21), (7, 6.2, 42))
        tube(k, "Moulure", (s * (w / 2 - 4), pr - 1, 0), (s * (w / 2 - 4), pr - 1, 42), 1.8, None, 8, False)
        tour(k, "Moulure", [(1.8, 39), (3.2, 43), (3.2, 45), (0, 45)], 8, (s * (w / 2 - 4), pr - 1, 0), lisse=False)
    for a, b, c_, d_ in zip(*(lambda p, e: (p, p[1:], e[1:], e))(arc(w - 7, 42, 72 + i * 5, 14), arc(w + 7, 42, 80 + i * 6, 14))):
        prisme(k, "Pierre", [a, b, c_, d_], pr - 6, pr)
    moulure_arc(k, "Moulure", 0, w - 6, 42, 72.5 + i * 5, pr, 1.5, 14)
# tympan sculpté : le Livre rayonnant entre deux lecteurs
mur(k, "Pierre", 52, 0, 2, [trou(0, 43.9, 0, 24, 44.9)], 0, 7, 14, lambda x: h_arc(x, 52, 42, 73))
for s in (-1, 1):
    prisme(k, "Or", [(0, 50), (s * 9, 53), (s * 9, 63), (0, 60)], 8, 9.4)
    tour(k, "Moulure", [(2.6, 46), (3, 48), (1.8, 57), (.8, 59)], 7, (s * 15, 9, 0))
    sphere(k, "Moulure", (s * 14.4, 9, 60.4), 1.6, n=7, rangs=5)
for i in range(9):
    a = math.pi * (i + 1) / 10
    tube(k, "Or", (5 * math.cos(a), 8.6, 62 + 2 * math.sin(a)), (12 * math.cos(a), 8.6, 62 + 8 * math.sin(a)), .5, .1, 4, False)
mur(k, "Pierre", 116, 0, 5, [trou(0, 91, 0, 42, 88)], 0, 33.5, 14, lambda x: 142 - abs(x) * 1.25)
for s in (-1, 1):
    chemin(k, "Moulure", [(s * 58, 34, 69), (0, 34, 144)], 2, 6)
    boite(k, "Pierre", (s * 58, 22, 34), (14, 34, 68))
    pinacle(k, "Moulure", s * 58, 34, 68, 13, 62)
    k.col((s * 50, 20, 30), (28, 32, 60))
    face(k, "Ardoise", [(s * 58, 5, 70), (s * 58, 36, 70), (0, 36, 143), (0, 5, 143)], (s, 0, 1))
    with repere(k, s * 25, 11, 0, s * 66):   # vantaux ouverts
        boite(k, "Bois", (0, 0, 20), (18, 1.4, 40))
        for z in (6, 21, 36):
            boite(k, "Fer", (0, 0, z), (18, 1.9, 1.6))
        for x in (-6, 0, 6):
            boite(k, "Fer", (x, 0, 20), (.8, 1.8, 40))
    prisme(k, "Or", [(0, 104), (s * 15, 108), (s * 15, 126), (0, 121)], 36, 37.6)
    for z in (110, 114, 118):
        tube(k, "Moulure", (s * 2, 37.8, z), (s * 13, 37.8, z + 3), .45, None, 4, False)
fleuron(k, "Or", 0, 34, 142, 26)

k = B.kit("tour_angle")   # tour octogonale pleine, avec horloge et flèche
tour(k, "Pierre", [(46, 0), (46, 12), (42, 16), (42, 250)], 8, lisse=False)
for z in (50, 106, 160, 210, 250):
    tour(k, "Moulure", [(42, z - 2), (45, z), (45, z + 2), (42, z + 3)], 8, lisse=False)
for i in range(8):
    with repere(k, rot=45 * i):
        for z, h in ((60, 38), (116, 36)):
            if i % 2 == 0:
                petit_vitrail(k, 0, -39.1, 12, z, z + h - 10, z + h, ("Bleu", "Clair", "Or", "Rouge", "Or"), 1)
            else:            # baie aveugle : pierre taillée et étoile d'or
                appareil(k, -6, 6, z, z + h - 10, -38.9, -1, graine=i, dens=.9, L=4, H=4)
                etoile(k, "Or", 0, -39.2, z + h - 11, 4.4)
            moulure_arc(k, "Moulure", 0, 13, z + h - 10, z + h + 1, -39.2, 1.2, 6, z)
        for x in (-8, 8):
            moulure_arc(k, "Moulure", x, 13, 34, 42, -39.2, .9, 6, 18)
        prisme(k, "Sombre", [(-9, 214), (9, 214), (9, 234), (0, 246), (-9, 234)], -39.2, -38.8)
        moulure_arc(k, "Moulure", 0, 19, 234, 247, -39.4, 1.4, 8, 214)
        for z in (218, 223, 228, 233):
            boite(k, "Moulure", (0, -39.4, z), (18, 1, 1))
        if i % 2 == 0:
            disque(k, "Papier", (0, -39.6, 184), 13, 20, (0, -1, 0))
            anneau(k, "Or", (0, -39.6, 184), 13.4, 1.3, 20, 5, "y")
            boite(k, "Fer", (0, -40, 188), (1.2, .5, 9))
            boite(k, "Fer", (3, -40, 184), (7, .5, 1.2))
    a = math.radians(22.5 + 45 * i)
    with repere(k, 43 * math.cos(a), 43 * math.sin(a), 0, 22.5 + 45 * i):
        pinacle(k, "Moulure", 0, 0, 246, 7, 46)
tour(k, "Ardoise", [(50, 252), (34, 280), (16, 350), (4, 420), (0, 428)], 8, lisse=False)
for i in range(4):
    with repere(k, rot=45 + 90 * i):
        prisme(k, "Moulure", [(-5, 270), (5, 270), (5, 288), (0, 296), (-5, 288)], -42, -24)
        prisme(k, "Sombre", [(-2.6, 274), (2.6, 274), (2.6, 285), (0, 290), (-2.6, 285)], -42.4, -41.9)
fleuron(k, "Or", 0, 0, 422, 34)
k.col((0, 0, 60), (62, 84, 120))
k.col((0, 0, 60), (84, 35, 120))

k = B.kit("tour_lanterne")   # tours jumelles de l'entrée, à bulbe de cuivre
boite(k, "Pierre", (0, 0, 90), (72, 72, 180))
boite(k, "Moulure", (0, 0, 4), (78, 78, 8))
for z in (50, 112, 178):
    boite(k, "Moulure", (0, 0, z), (77, 77, 4))
for r in range(4):
    with repere(k, rot=90 * r):
        pinacle(k, "Moulure", 34, -34, 180, 10, 60)
        for z, h in ((58, 46), (120, 50)):
            for x in (-15, 15):
                petit_vitrail(k, x, -36.3, 18, z, z + h - 14, z + h, ("Bleu", "Clair", "Or", "Rouge", "Or"), 1)
                moulure_arc(k, "Moulure", x, 20, z + h - 14, z + h + 1, -36.6, 1.4, 8, z)
        appareil(k, -28, 28, 8, 176, -36, -1, lambda x, z: all(abs(z - c_) > 4.6 for c_ in (50, 112)) and not (z < 47 and abs(x) < 33) and
                 not (4 < abs(x) < 26 and (56 < z < 107 or 118 < z < 173)), r, .6)
        for x in (-10, 0, 10):
            etoile(k, "Or", x * 2.6, -36.2, 109, 2)
        for x in (-31.5, 31.5):
            tube(k, "Moulure", (x, -36.4, 52), (x, -36.4, 176), 1.5, None, 7, False)
        moulure_arc(k, "Moulure", 0, 22, 34, 46, -36.6, 1.6, 8, 10)   # niche et son sage
        prisme(k, "Sombre", [(-10, 10), (10, 10), (10, 34), (0, 45), (-10, 34)], -36.5, -36.2)
        tour(k, "Moulure", [(5, 8), (5, 12), (3.4, 13), (4.4, 15), (3.4, 26), (2, 30), (1.2, 31)], 8, (0, -39, 0))
        sphere(k, "Moulure", (0, -39, 33.4), 2.2, n=8, rangs=5)
        for x in (-24, 24):
            moulure_arc(k, "Moulure", x, 14, 34, 42, -36.5, 1, 6, 12)
tour(k, "Pierre", [(33, 178), (33, 262)], 8, lisse=False)
tour(k, "Moulure", [(33, 258), (38, 262), (38, 266), (33, 268)], 8, lisse=False)
for i in range(8):
    with repere(k, rot=45 * i):
        prisme(k, "Vitrail_Or", [(-7, 196), (7, 196), (7, 236), (0, 250), (-7, 236)], -31, -30.4)
        moulure_arc(k, "Moulure", 0, 15, 236, 251, -31, 1.3, 8, 194)
    a = math.radians(22.5 + 45 * i)
    pinacle(k, "Moulure", 34 * math.cos(a), 34 * math.sin(a), 262, 5, 26)
P_ = [(33, 266), (39, 278), (38, 292), (28, 310), (14, 322), (8, 328)]
tour(k, "Cuivre", P_, 16)
for i in range(8):
    a = i * math.tau / 8
    chemin(k, "Or", [((r_ + .3) * math.cos(a), (r_ + .3) * math.sin(a), z_) for r_, z_ in P_], .8, 5)
tour(k, "Moulure", [(8, 326), (8, 344), (10, 346)], 8, lisse=False)
tour(k, "Cuivre", [(10, 346), (8, 354), (2, 366), (1, 384), (0, 385)], 8)
fleuron(k, "Or", 0, 0, 380, 26)
k.col((0, 0, 90), (74, 74, 180))

# --- rotonde ---------------------------------------------------------------------------------------------------------
HR = 250      # départ du tambour
ZD = 330      # départ de la coupole
RB = AP - 50  # bord intérieur des anneaux de balcons (apothème)
k = B.kit("rotonde_nef")       # pan ouvert sur une nef ; repère : milieu du pan, dehors vers +Y
mur(k, "Pierre", COTE, HR, 8, [trou(0, 100, 0, 148, 214)], n=18)
for s in (-1, 1):
    moulure_arc(k, "Moulure", 0, 101, 148, 214.6, s * 4, 1.8, 18, 0)
    moulure_arc(k, "Moulure", 0, 109, 148, 220, s * 4, 1, 18, 0)
    k.col((s * 57.4, 0, 125), (14.6, 8, 250))
    medaillon_peint(k, s * 50, -4, 232, 9, -1, s + 1)
for e in range(1, 5):
    boite(k, "Bois", (0, -1, GAL * e - 1.4), (100, 5, 2.7))
    for y_ in (-3.7, 1.7):
        for z_ in (-.4, -2.4):
            boite(k, "Or", (0, y_, GAL * e + z_), (100, .3, .4))
    garde_corps(k, -50, 50, 0, GAL * e, "Fer")
    k.col((0, -1, GAL * e - .7), (100, 6, 1.4))
k = B.kit("rotonde_livres")    # pan plein : portes vers les bas-côtés aux trois premiers étages
mur(k, "Pierre", COTE, HR, 8, [trou(0, 30, 0, 22, 38), trou(0, 22, GAL, GAL + 20, GAL + 32), trou(0, 22, 2 * GAL, 2 * GAL + 20, 2 * GAL + 32)])
baie_porte(k, 0, 30, 22, 38)
baie_porte(k, 0, 22, GAL + 20, GAL + 32, 4, GAL)
baie_porte(k, 0, 22, 2 * GAL + 20, 2 * GAL + 32, 4, 2 * GAL)
for a, b, z0, z1 in ((15, 65, 0, 42), (11, 65, 50, 92), (11, 65, 100, 142)):
    for s in (-1, 1):
        k.col((s * (a + b) / 2, 0, (z0 + z1) / 2), (b - a, 8, z1 - z0))
for z0, z1 in ((38, 50), (82, 100), (132, 250)):
    k.col((0, 0, (z0 + z1) / 2), (COTE, 8, z1 - z0))
for nom, fen in (("rotonde_tambour", True), ("rotonde_tambour_fresque", False)):   # de 250 à 330
    k = B.kit(nom)
    mur(k, "Pierre", COTE, ZD, 8, [trou(0, 48, 268, 288, 309)] if fen else [], HR)
    for s in (-1, 1):
        corniche(k, COTE, HR + 3, s * 4, s)
        corniche(k, COTE + (4 if s > 0 else 0), ZD - 7, s * 4, s)
    if fen:
        for s in (-1, 1):
            moulure_arc(k, "Moulure", 0, 51, 288, 311, s * 4.2, 1.6, 12, 268)
    else:   # fresque : le Livre sous une couronne d'étoiles
        boite(k, "Nuit", (0, -4.3, 288), (76, .6, 50))
        for z in (262, 314):
            boite(k, "Or", (0, -4.9, z), (80, 1.6, 2))
        for s in (-1, 1):
            boite(k, "Or", (s * 39, -4.9, 288), (2, 1.6, 52))
            for y_, m_, g_ in ((-5, "Or", 1), (-5.3, "Papier", .9)):
                q = [(0, 268), (s * 24 * g_, 272 + (1 - g_) * 14), (s * 24 * g_, 294 - (1 - g_) * 10), (0, 289)]
                face(k, m_, [(x, y_, z) for x, z in q], (0, -1, 0))
            for u in range(5):
                z = 273 + 3.6 * u
                tube(k, "Or", (s * 3, -5.6, z), (s * 19, -5.6, z + 3), .35, None, 4)
            for x, z, r_ in ((12, 303, 3.4), (24, 301, 2.6), (32, 292, 2.2), (31, 278, 1.8)):
                etoile(k, "Or", s * x, -5, z, r_)
        etoile(k, "Or", 0, -5.2, 302, 6)
    for x in (-50, 50):
        moulure_arc(k, "Moulure", x, 18, 292, 308, -4.4, 1.2, 8, 262)
        tour(k, "Or", [(3, 260), (3.4, 264), (2.4, 280), (3.2, 284), (1.2, 288)], 7, (x, -6, 0))
        sphere(k, "Or", (x, -6, 290.4), 2, n=7, rangs=5)
        moulure_arc(k, "Moulure", x, 18, 292, 308, 4.4, 1.2, 8, 262)
k = B.kit("rotonde_pilier")    # nervure d'angle, repère : sommet du dodécagone, dedans vers -Y
pilier(k, "Pierre", "Moulure", 0, 0, 0, HR, 8, 10, 6, True)
tour(k, "Pierre", [(8, HR), (8, ZD - 4)], 8, lisse=False)
tour(k, "Moulure", [(8, ZD - 6), (11, ZD - 1), (11, ZD + 3), (8, ZD + 4)], 8, lisse=False)
boite(k, "Pierre", (0, 11, 250), (12, 16, 150))
boite(k, "Moulure", (0, 11, 316), (14, 19, 4))
pinacle(k, "Moulure", 0, 13, 318, 13, 80)
k.col((0, 0, 125), (16, 16, 250))

HD = 200    # hauteur de la coupole de verre
DOME = [(1.0, 0), (1.0, .1), (.975, .22), (.92, .36), (.83, .51), (.70, .66), (.53, .80), (.33, .91), (.16, .97)]
k = B.kit("coupole_vitrail")      # un douzième, repère : axe de la rotonde, pan vers -Y
t15 = math.tan(math.radians(15))
for i, ((f0, h0), (f1, h1)) in enumerate(zip(DOME, DOME[1:])):
    d0, d1, z0_, z1_ = AP * f0, AP * f1, ZD + 3 + HD * h0, ZD + 3 + HD * h1
    n = (8, 8, 8, 8, 6, 6, 4, 4)[i]
    for j in range(n):
        for u in (0, 1):
            a0, a1 = -1 + 2 * j / n, -1 + 2 * (j + 1) / n
            du, dv = d0 + (d1 - d0) * u / 2, d0 + (d1 - d0) * (u + 1) / 2
            zu, zv = z0_ + (z1_ - z0_) * u / 2, z0_ + (z1_ - z0_) * (u + 1) / 2
            c = abs(j - (n - 1) / 2)
            m = "Ciel_" + ("Bleu" if j in (0, n - 1) else ("Or", "Clair")[(i + u) % 2] if c < 1 else ("Clair", "Rouge", "Clair", "Vert")[(i * 2 + u + j) % 4])
            mi = (a0 + a1) / 2
            for s in (-1, 1):
                p = lambda x, d, z: (x * d * t15, -d - s * .12 * -1, z)
                q = [p(a0, du, zu), p(a1, du, zu), p(a1, dv, zv), p(a0, dv, zv)]
                face(k, m, q, (0, -s, .3 * s))
    for a in range(1, n):       # plombs
        x = -1 + 2 * a / n
        tube(k, "Fer", (x * d0 * t15, -d0, z0_), (x * d1 * t15, -d1, z1_), .55, None, 4, False)
    tube(k, "Fer", (-d0 * t15, -d0, z0_), (d0 * t15, -d0, z0_), 1.1, None, 5, False)
    for s in (-1, 1):
        tube(k, "Or", (s * d0 * t15, -d0, z0_), (s * d1 * t15, -d1, z1_), 2.6, None, 6, False)
for f, h, r_ in ((.975, .22, 15), (.83, .51, 13)):   # rosaces de plomb
    d, z_ = AP * f, ZD + 3 + HD * h
    anneau(k, "Or", (0, -d, z_), r_, .8, 18, 5, "y")
boite(k, "Moulure", (0, -AP + .5, ZD + 1), (COTE + 2, 13, 4))
for i in range(6):   # crête au pied de la coupole
    fleuron(k, "Moulure", -52 + 20.8 * i, -AP - 5, ZD + 2, 16)
k = B.kit("coupole_lanterne")
z = ZD + 3 + HD * .97
for r_, zz in ((40, z), (38, z + 46)):
    anneau(k, "Or", (0, 0, zz), r_ + 1, 2.6, 24, 6)
for i in range(12):
    a, b = math.radians(15 + 30 * i), math.radians(45 + 30 * i)
    ca, sa, cb, sb = math.cos(a), math.sin(a), math.cos(b), math.sin(b)
    tube(k, "Or", (39 * ca, 39 * sa, z), (37 * ca, 37 * sa, z + 46), 1.8, None, 6, False)
    tube(k, "Or", (37 * ca, 37 * sa, z + 46), (0, 0, z + 92), 1.4, .8, 6, False)
    for s in (-1, 1):
        face(k, "Ciel_Or" if i % 2 else "Ciel_Clair", [(39 * ca, 39 * sa, z), (39 * cb, 39 * sb, z), (37 * cb, 37 * sb, z + 46), (37 * ca, 37 * sa, z + 46)], (s * (ca + cb), s * (sa + sb), 0))
        face(k, "Ciel_Bleu" if i % 2 else "Ciel_Clair", [(37 * ca, 37 * sa, z + 46), (37 * cb, 37 * sb, z + 46), (0, 0, z + 92)], (s * (ca + cb), s * (sa + sb), s))
    fleuron(k, "Or", 40 * ca, 40 * sa, z + 46, 16)
fleuron(k, "Or", 0, 0, z + 88, 56)

for nom, pont in (("anneau_livres", False), ("anneau_pont", True)):
    k = B.kit(nom)      # balcon d'un pan de rotonde, repère : milieu du pan ; largeur 50
    a0, a1 = RB * t15, 64
    for z_, v, m in ((GAL, 1, "BoisClair"), (GAL - 1.4, -1, "Bois")):
        face(k, m, [(-a0, -50, z_), (a0, -50, z_), (a1, -3, z_), (-a1, -3, z_)], (0, 0, v))
    parquet(k, -60, 60, -49, -4, GAL)
    for i in range(9):
        boite(k, "BoisClair", (-48 + 12 * i, -26, GAL - 2.1), (1.8, 44, 1.6), sans=("+z",))
    for y in (-38, -26, -14):
        boite(k, "BoisClair", (0, y, GAL - 1.9), (108, 1.4, 1.2), sans=("+z",))
    boite(k, "Bois", (0, -50.3, GAL - 1.6), (a0 * 2, 1.6, 3.6))
    for z_ in (GAL - .5, GAL - 2.8):
        boite(k, "Or", (0, -51.2, z_), (a0 * 2, .3, .5))
    for i in range(7):
        x = -45 + 15 * i
        etoile(k, "Or", x, -51.1, GAL - 1.65, 1)
        prisme_y(k, "Bois", [(-48, GAL - 3), (-49.5, GAL - 3.2), (-46, GAL - 8), (-38, GAL - 10), (-38, GAL - 3)], x - 1, x + 1)
    for p, q in (((-a0, -9.5), (9.5, a0)) if pont else ((-a0, a0),)):
        garde_corps(k, p, q, -49, GAL, "Fer")
    k.col((0, -26, GAL - .7), (a0 * 2 + 4, 49, 1.4))
    for s in (-1, 1):
        k.col((s * 56.5, -20, GAL - .7), (9, 34, 1.4), s * math.radians(-15))

# Grand escalier central : deux volées droites jusqu'à la mezzanine, puis une double hélice jusqu'au dernier balcon.
RI, RE, RM = 34, 58, 80    # rayons : œil, bord de l'hélice, bord de la mezzanine


def garde_courbe(k, r, a0, a1, z0, z1, m="Fer", col=True):
    """Garde-corps en arc de a0 à a1 (degrés), montant de z0 à z1."""
    n = max(2, round(abs(a1 - a0) * r / 57.3 / 7))
    P_ = lambda t, h: (r * math.cos(math.radians(a0 + (a1 - a0) * t)), r * math.sin(math.radians(a0 + (a1 - a0) * t)), z0 + (z1 - z0) * t + h)
    chemin(k, "Bois", [P_(i / n, 4) for i in range(n + 1)], .75, 6)
    chemin(k, m, [P_(i / n, .4) for i in range(n + 1)], .35, 4)
    for i in range(2 * n):
        t = (i + .5) / (2 * n)
        tube(k, m, P_(t, .4), P_(t, 3.8), .26, None, 4, False)
        tube(k, "Or", P_(t, 1.9), P_(t, 2.5), .5, None, 5)
    if col:
        for i in range(n):
            a, b = Vector(P_(i / n, 0)), Vector(P_((i + 1) / n, 0))
            if abs(z1 - z0) > 1:
                k.col_rampe(a + Vector((0, 0, 4)), b + Vector((0, 0, 4)), 1, 4.4)
            else:
                c = (a + b) / 2
                k.col((c.x, c.y, c.z + 2), ((b - a).length + .4, 1, 4), math.atan2(b.y - a.y, b.x - a.x))


def secteur(k, m, r0, r1, a0, a1, z, v=1, pas=5):
    n = max(1, round((a1 - a0) / pas))
    for i in range(n):
        a, b = (math.radians(a0 + (a1 - a0) * (i + j) / n) for j in (0, 1))
        face(k, m, [(r0 * math.cos(a), r0 * math.sin(a), z), (r1 * math.cos(a), r1 * math.sin(a), z), (r1 * math.cos(b), r1 * math.sin(b), z), (r0 * math.cos(b), r0 * math.sin(b), z)], (0, 0, v))


def rive(k, m, r, a0, a1, z0, z1, s=1, pas=5):
    """Bandeau vertical courbe (s = 1 : vers l'extérieur)."""
    n = max(1, round((a1 - a0) / pas))
    for i in range(n):
        a, b = (math.radians(a0 + (a1 - a0) * (i + j) / n) for j in (0, 1))
        face(k, m, [(r * math.cos(a), r * math.sin(a), z0), (r * math.cos(b), r * math.sin(b), z0), (r * math.cos(b), r * math.sin(b), z1), (r * math.cos(a), r * math.sin(a), z1)], (s * math.cos((a + b) / 2), s * math.sin((a + b) / 2), 0))


k = B.kit("escalier_honneur")   # volée droite de 64 de large ; haut en y = -80, bas en y = -160
for i in range(GAL):
    y = -160 + 80 * (i + .5) / GAL
    boite(k, "DalleA", (0, y, i + .5), (64, 80 / GAL + .02, 1), sans=("-z", "+y"))
    boite(k, "TissuRouge", (0, y - .03, i + .56), (44, 80 / GAL, 1), sans=("-z", "+y"))
    for s in (-1, 1):
        boite(k, "Or", (s * 27, y - .84, i + .84), (10, .2, .34), sans=("-z", "+y"))
    boite(k, "Or", (0, y - .9, i + .2), (44.6, .3, .36))
for s in (-1, 1):
    prisme_y(k, "DalleC", [(-162, 0), (-78.5, 0), (-78.5, 53.5), (-81, 53.5), (-162, 3)], s * 32, s * 36)
    prisme_y(k, "Bois", [(-162.6, 3), (-81, 54), (-81, 55.4), (-162.6, 4.4)], s * 31.4, s * 36.6)
    for i in range(24):
        y = -159 + 76 * i / 23
        z_ = 4.4 + (y + 162) * 51 / 81.6
        tube(k, "Fer", (s * 34, y, z_ - .4), (s * 34, y, z_ + 3), .32, None, 5, False)
        tube(k, "Or", (s * 34, y, z_ + 1), (s * 34, y, z_ + 1.9), .6, None, 6)
    chemin(k, "Bois", [(s * 34, -162, 7.6), (s * 34, -80, 58.8)], 1, 6)
    for i, y in enumerate((-146, -130, -114, -98)):    # bas-reliefs du limon
        z_ = (y + 160) * GAL / 80
        if z_ > 10:
            for q in (32, 36):
                medaillon_peint_x = (s * q, y, z_ * .5)
                r_ = min(8, z_ * .36)
                v = s * (1 if q == 36 else -1)
                disque(k, "Nuit", (medaillon_peint_x[0] + v * .15, y, z_ * .5), r_, 16, (v, 0, 0))
                anneau(k, "Or", (medaillon_peint_x[0] + v * .3, y, z_ * .5), r_, .7, 16, 5, "x")
                for b in range(8):
                    a = b * math.tau / 8
                    tube(k, "Or", (medaillon_peint_x[0] + v * .3, y, z_ * .5), (medaillon_peint_x[0] + v * .3, y + r_ * .75 * math.cos(a), z_ * .5 + r_ * .75 * math.sin(a)), r_ * .1, .05, 4, False)
    for q in (32, 36):      # pilastres et plinthe moulurée du limon
        v = s * (1 if q == 36 else -1)
        for y in (-138, -122, -106, -90):
            z_ = (y + 160) * GAL / 80
            boite(k, "Bois", (s * q + v * .4, y, z_ / 2 + 1), (.9, 2.4, z_ + 1), sans=("-z",))
            boite(k, "Or", (s * q + v * .5, y, z_ + .6), (1.3, 3, .8))
        boite(k, "Bois", (s * q + v * .4, -120, 1), (1, 80, 2), sans=("-z",))
        prisme_y(k, "Or", [(-157, 2.2), (-82, 49), (-82, 50), (-157, 3.2)], *sorted((s * q, s * q + v * .7)))
    for q in range(4):
        with repere(k, s * 38, -167, 0, 90 * q):
            cadre_socle(k, 8.4, 6.6, 5, -6.05)
            etoile(k, "Or", 0, -6.1, 5, 2.4)
    # socles et torchères géantes du départ
    boite(k, "DalleC", (s * 38, -167, 5), (12, 12, 10))
    boite(k, "DalleC", (s * 38, -167, 11), (14, 14, 2))
    tour(k, "Or", [(3, 12), (3.4, 14), (1.4, 16), (1, 30), (2.4, 32), (4.4, 35), (4.8, 36)], 10, (s * 38, -167, 0))
    sphere(k, "Bougie", (s * 38, -167, 39), 3.6, n=10, rangs=6)
    k.lumiere((s * 38, -167, 40), portee=60, intensite=1.6)
    k.col((s * 38, -167, 12), (13, 13, 24))
    k.col_rampe((s * 34, -161, 5), (s * 34, -80, 55), 4, 5)
    for j in range(5):   # limons pleins : on ne passe pas à travers les flancs
        y0_ = -160 + 16 * j
        k.col((s * 34, y0_ + 8, 5 * j + 2), (4, 16, 10 * j + 4))
k.col_rampe((0, -160, 0), (0, -80, GAL), 64, 3)

def etoile_plafond(k, x, y, z, r_):
    """Étoile dorée peinte sous un plancher."""
    face(k, "Or", [(x + r_ * (1 if i % 2 == 0 else .4) * math.cos(i * math.tau / 16), y + r_ * (1 if i % 2 == 0 else .4) * math.sin(i * math.tau / 16), z) for i in range(16)], (0, 0, -1))


k = B.kit("mezzanine")   # anneau du premier étage autour de l'œil
for z_, v, m in ((GAL, 1, "DalleA"), (GAL - 2.4, -1, "Bois")):
    secteur(k, m, RE, RM, 0, 360, z_, v)
for i in range(24):
    secteur(k, "DalleB", 66, 72, 15 * i + 4, 15 * i + 11, GAL + .06, 1, 7)
rive(k, "Bois", RM, 0, 360, GAL - 3.6, GAL)
rive(k, "Bois", RE, 0, 360, GAL - 3, GAL, -1)
for a0, a1 in ((8, 66), (114, 172), (188, 246), (294, 352)):
    garde_courbe(k, RM - 1, a0, a1, GAL, GAL)
for a0, a1 in ((31, 149), (211, 329)):
    garde_courbe(k, RE + .5, a0, a1, GAL, GAL)
for i in range(12):
    a = math.radians(15 + 30 * i)
    colonne(k, "DalleC", 73 * math.cos(a), 73 * math.sin(a), 0, GAL - 3, 2.6, (23,))
    k.col((73 * math.cos(a), 73 * math.sin(a), 23), (6, 6, 46))
    b = math.radians(45 + 30 * i)
    for u in range(8):   # arcs entre colonnes
        t0, t1 = u / 8, (u + 1) / 8
        q = lambda t: (73 * math.cos(a + (b - a) * t), 73 * math.sin(a + (b - a) * t), 34 + 12 * math.sin(math.pi * t) ** .6)
        tube(k, "Bois", q(t0), q(t1), 1.2, None, 5, False)
for i in range(36):       # sous-face à caissons
    a = math.radians(10 * i)
    boite(k, "BoisClair", (69 * math.cos(a), 69 * math.sin(a), GAL - 3), (22, 1.3, 1.2), a, sans=("+z",))
    etoile_plafond(k, 69 * math.cos(a + .087), 69 * math.sin(a + .087), GAL - 2.6, 2.4)
for r_ in (62, 76):
    anneau(k, "BoisClair", (0, 0, GAL - 3), r_, .7, 48, 4)
for z_ in (GAL - .5, GAL - 3.1):
    anneau(k, "Or", (0, 0, z_), RM + .3, .35, 72, 4)
for i in range(24):
    a = math.radians(15 * (i + .5))
    k.col((69 * math.cos(a), 69 * math.sin(a), GAL - 1), (23, 21, 2), a)

k = B.kit("helice")   # volée de 120° : part de 30° au niveau 0, arrive à 150° un étage plus haut
N = GAL
for i in range(N):
    a, b = math.radians(30 + 120 * i / N), math.radians(30 + 120 * (i + 1) / N + .15)
    z_ = i + 1
    A, B_, C, D = ((r * math.cos(t), r * math.sin(t)) for r, t in ((RI, a), (RE, a), (RE, b), (RI, b)))
    face(k, "DalleA", [(*A, z_), (*B_, z_), (*C, z_), (*D, z_)], (0, 0, 1))
    face(k, "DalleA", [(*A, z_ - 1.05), (*B_, z_ - 1.05), (*B_, z_), (*A, z_)], (math.sin(a), -math.cos(a), 0))
    for r0, r1 in ((40, 52),):
        q = [(r0 * math.cos(a), r0 * math.sin(a)), (r1 * math.cos(a), r1 * math.sin(a)), (r1 * math.cos(b), r1 * math.sin(b)), (r0 * math.cos(b), r0 * math.sin(b))]
        face(k, "TissuRouge", [(*p, z_ + .06) for p in q], (0, 0, 1))
        face(k, "TissuRouge", [(q[0][0] + .06 * math.sin(a), q[0][1] - .06 * math.cos(a), z_ - 1), (q[1][0] + .06 * math.sin(a), q[1][1] - .06 * math.cos(a), z_ - 1), (q[1][0] + .06 * math.sin(a), q[1][1] - .06 * math.cos(a), z_ + .06), (q[0][0] + .06 * math.sin(a), q[0][1] - .06 * math.cos(a), z_ + .06)], (math.sin(a), -math.cos(a), 0))
n = 24
for i in range(n):   # sous-face et limons
    a, b = math.radians(30 + 120 * i / n), math.radians(30 + 120 * (i + 1) / n)
    za_, zb_ = GAL * i / n - 2.4, GAL * (i + 1) / n - 2.4
    p = lambda r, t, z: (r * math.cos(t), r * math.sin(t), z)
    face(k, "Bois", [p(RI, a, za_), p(RE, a, za_), p(RE, b, zb_)], (0, 0, -1), True)
    face(k, "Bois", [p(RI, a, za_), p(RE, b, zb_), p(RI, b, zb_)], (0, 0, -1), True)
    chemin(k, "BoisClair", [p(RI, a, za_ - .5), p(RE, a, za_ - .5)], .7, 4)
    if i % 2:
        m_ = (a + b) / 2
        c = Vector(p(46, m_, (za_ + zb_) / 2 - .35))
        u_, v_ = Vector((math.cos(m_), math.sin(m_), 0)), Vector((-math.sin(m_), math.cos(m_), GAL / (math.radians(120) * 46))).normalized()
        face(k, "Or", [c + (u_ * math.cos(t) + v_ * math.sin(t)) * 3.4 * (1 if q % 2 == 0 else .4) for q, t in ((q, q * math.tau / 16) for q in range(16))], (0, 0, -1))
    for r, s in ((RE, 1), (RI, -1)):
        for h_ in (.2, 3.8):
            tube(k, "Or", p(r + s * .6, a, za_ + h_), p(r + s * .6, b, zb_ + h_), .3, None, 4, False)
        for rr_, v in ((r + s * .5, 1), (r - s * .6, -1)):
            face(k, "Bois", [p(rr_, a, za_ - .6), p(rr_, b, zb_ - .6), p(rr_, b, zb_ + 4.4), p(rr_, a, za_ + 4.4)], (v * s * math.cos((a + b) / 2), v * s * math.sin((a + b) / 2), 0))
        face(k, "Bois", [p(r + s * .5, a, za_ + 4.4), p(r - s * .6, a, za_ + 4.4), p(r - s * .6, b, zb_ + 4.4), p(r + s * .5, b, zb_ + 4.4)], (0, 0, 1))
        face(k, "Bois", [p(r + s * .5, a, za_ - .6), p(r - s * .6, a, za_ - .6), p(r - s * .6, b, zb_ - .6), p(r + s * .5, b, zb_ - .6)], (0, 0, -1))
for r in (RI, RE):
    garde_courbe(k, r, 31, 149, 1.4, GAL + .4, col=False)
    m_ = 14
    for i in range(m_):
        p, q = (Vector((r * math.cos(math.radians(30 + 120 * t / m_)), r * math.sin(math.radians(30 + 120 * t / m_)), GAL * t / m_ + 4)) for t in (i, i + 1))
        k.col_rampe(p, q, 1, 5)
for i in range(12):
    a, b = math.radians(30 + 10 * i), math.radians(40 + 10 * i)
    p, q = (Vector((46 * math.cos(t), 46 * math.sin(t), h)) for t, h in ((a, GAL * i / 12), (b, GAL * (i + 1) / 12)))
    d = (q - p) * .13
    k.col_rampe(p - d, q + d, 24, 1.6)

for nom, rail in (("palier_helice", 0), ("palier_dernier", 1)):   # palier de 60° centré sur 0°, étage au-dessus
    k = B.kit(nom)
    secteur(k, "DalleA", RI, RE, -30, 30, GAL)
    secteur(k, "DalleC", 40, 52, -26, 26, GAL + .06)
    secteur(k, "Bois", RI, RE, -30, 30, GAL - 2.6, -1)
    for a in range(-24, 25, 12):
        etoile_plafond(k, 46 * math.cos(math.radians(a)), 46 * math.sin(math.radians(a)), GAL - 2.8, 3)
    for r_ in (RI - .7, RE + .7):
        for z_ in (GAL - .5, GAL - 3):
            chemin(k, "Or", [(r_ * math.cos(math.radians(t)), r_ * math.sin(math.radians(t)), z_) for t in range(-30, 31, 5)], .3, 4)
    rive(k, "Bois", RE + .5, -30, 30, GAL - 3.4, GAL)
    rive(k, "Bois", RI - .5, -30, 30, GAL - 3.4, GAL, -1)
    garde_courbe(k, RI + .4, -30, 30, GAL, GAL)
    for s in (-1, 1):
        garde_courbe(k, RE - .4, *sorted((s * 10, s * 30)), GAL, GAL)
    if rail:   # plus de volée au-dessus : le côté départ (+30°) est fermé
        with repere(k, 46 * math.cos(math.radians(29)), 46 * math.sin(math.radians(29)), 0, 29):
            garde_corps(k, -12, 12, 0, GAL, "Fer", False)
        k.col((46 * math.cos(math.radians(29)), 46 * math.sin(math.radians(29)), GAL + 2), (24, 1, 4), math.radians(29))
    for a in (-20, 0, 20):
        k.col((46 * math.cos(math.radians(a)), 46 * math.sin(math.radians(a)), GAL - 1), (24.4, 21, 2), math.radians(a))
for nom, r0, cote in (("pont_mezzanine", RM - .5, 1), ("pont_mezzanine", RM - .5, -1), ("pont_helice", RE - .3, 1)):   # passerelle radiale le long de +X
    k = B.kits["mezzanine"] if nom == "pont_mezzanine" else B.kit(nom)
    r1 = RB + .4
    c, L = (r0 + r1) / 2, r1 - r0
    with repere(k, rot=0 if cote > 0 else 180):
        boite(k, "DalleA", (c, 0, GAL - .75), (L, 18, 1.5))
        boite(k, "TissuRouge", (c, 0, GAL + .05), (L - 2, 9, .16))
        sol(k, "Bois", c - L / 2, c + L / 2, -8, 8, GAL - 1.6, -1)
        for i in range(8):
            etoile_plafond(k, r0 + L * (i + .5) / 8, 0, GAL - 1.75, 3.6)
            boite(k, "BoisClair", (r0 + L * i / 8, 0, GAL - 2.2), (1.2, 15, 1.2), sans=("+z",))
        for s in (-1, 1):
            n = 10
            for i in range(n):   # arc surbaissé ajouré
                x0, x1 = r0 + L * i / n, r0 + L * (i + 1) / n
                f = lambda x: GAL - 3 - 14 * abs((x - c) / (L / 2)) ** 2.6
                q = [(x0, f(x0)), (x1, f(x1)), (x1, GAL - 1.4), (x0, GAL - 1.4)]
                with repere(k, 0, s * 8, 0):
                    prisme(k, "Bois", q, -1, 1)
                    if i not in (4, 5):
                        tube(k, "Or", (x0, -s * 0 + s * 1.1, f(x0) + .5), (x1, s * 1.1, f(x1) + .5), .35, None, 4, False)
            with repere(k, c, s * 8.6, 0):
                garde_corps(k, -L / 2, L / 2, 0, GAL, "Fer", False)
            k.col((cote * c, s * 8.6, GAL + 2), (L, 1, 4))
        k.col((cote * c, 0, GAL - 1), (L + 4, 18, 2))

k = B.kit("cage_helice")   # douze colonnes élancées autour de l'œil, couronne d'or
for i in range(12):
    a = math.radians(15 + 30 * i)
    x, y = (RI - 2) * math.cos(a), (RI - 2) * math.sin(a)
    colonne(k, "DalleC", x, y, 0, 217, 1.7, [z_ - 1.5 for z_ in range(50, 201, 50)])
    k.col((x, y, 25), (4, 4, 50))
    b = math.radians(45 + 30 * i)
    for u in range(6):
        q = lambda t: ((RI - 2) * math.cos(a + (b - a) * t), (RI - 2) * math.sin(a + (b - a) * t), 216 + 12 * math.sin(math.pi * t) ** .7)
        tube(k, "Or", q(u / 6), q((u + 1) / 6), 1, None, 5, False)
    fleuron(k, "Or", x, y, 217, 20)
anneau(k, "Or", (0, 0, 230), RI - 2, 1.2, 36, 6)

k = B.kit("raccord_rotonde")   # bras sud : entre la nef (y = -300) et la rotonde ; coordonnées du bâtiment


def y_mur(x):
    x = abs(x)
    return -AP - 2 if x <= 64.7 else -AP - 2 + (x - 64.7) * (241.5 - 176.8) / (176.8 - 64.7)


for i in range(72):
    a, b = -180 + 5 * i, -175 + 5 * i
    for t in range(28):
        y0, y1 = -300 + 5 * t, -295 + 5 * t
        fa, fb = y_mur(a) + 4, y_mur(b) + 4
        if y0 >= max(fa, fb):
            break
        q = [(a, min(y0, fa), 0), (b, min(y0, fb), 0), (b, min(y1, fb), 0), (a, min(y1, fa), 0)]
        q = [v for n_, v in enumerate(q) if (Vector(v) - Vector(q[n_ - 1])).length > 1e-3]
        if len(q) > 2:
            face(k, motif(i, t, "DalleA", "DalleB"), q, (0, 0, 1))
for i in range(12):
    a, b = -56 + 112 * i / 12, -56 + 112 * (i + 1) / 12
    za_, zb_ = h_arc(a, 112, 176, 231), h_arc(b, 112, 176, 231)
    face(k, "Enduit", [(a, -300, za_), (b, -300, zb_), (b, -AP, zb_), (a, -AP, za_)], (0, 0, -1), True)
for y in (-300, -272):
    moulure_arc(k, "Moulure", 0, 112, 176, 231, y, 1.4, 12)
for s in (-1, 1):
    with repere(k, s * 60, -271, 0, 90):
        mur(k, "Pierre", 58, HN, 8, [trou(0, 32, GAL * e, GAL * e + 24, GAL * e + 43) for e in range(3)], 0)
        for q in (-1, 1):
            for e in range(3):
                moulure_arc(k, "Moulure", 0, 33, GAL * e + 24, GAL * e + 43.6, q * 4.2, 1, 10, GAL * e)
            boite(k, "Moulure", (0, q * 4.6, 154), (58, 1.6, 2.4))
            boite(k, "Moulure", (0, q * 4.6, 176), (58, 1.6, 2.4))
            medaillon_peint(k, 0, q * 4, 201, 14, q, 2 + s)
            for e in range(3):
                for u in (-22.6, 22.6):
                    z = GAL * e + 21
                    boite(k, "Nuit", (u, q * 4.2, z), (7, .5, 26))
                    for t in (-1, 1):
                        boite(k, "Or", (u, q * 4.5, z + t * 13), (8, .8, .8))
                        boite(k, "Or", (u + t * 3.6, q * 4.5, z), (.8, .8, 26))
                    for t in (-8.5, 0, 8.5):
                        etoile(k, "Or", u, q * 4.5, z + t, 2 if t else 3)
        for e in (1, 2):
            garde_corps(k, -16, 16, 0, GAL * e, "Fer", False)
    for e in (1, 2):
        garde_corps(k, *sorted((s * 43, s * 57)), -299.4, GAL * e, "Fer")
    for e in range(3):
        for y in (-293.5, -248.5):
            k.col((s * 60, y, GAL * e + 20), (8, 13, 40))
        if e:
            k.col((s * 60, -271, GAL * e + 2), (1, 32, 4))
        k.col((s * 60, -271, GAL * e + 46.5), (8, 58, 7))
    for a, b in ((64, 92), (92, 120), (120, 148), (148, 176)):
        for z_, v, m in ((GAL, 1, "BoisClair"), (GAL - 2, -1, "Bois"), (2 * GAL, 1, "BoisClair"), (2 * GAL - 2, -1, "Bois"), (148, -1, "Bois")):
            face(k, m, [(s * a, -300, z_), (s * b, -300, z_), (s * b, y_mur(b), z_), (s * a, y_mur(a), z_)], (0, 0, v))
        for z_ in (GAL - 3, 2 * GAL - 3, 147):
            boite(k, "BoisClair", (s * b, (-300 + y_mur(b)) / 2, z_), (1.8, 300 + y_mur(b), 2))
            boite(k, "BoisClair", (s * (a + b) / 2, -270, z_ + .2), (28, 1.6, 1.6))
        for e in (1, 2):
            k.col((s * (a + b) / 2, (-300 + y_mur((a + b) / 2)) / 2, GAL * e - .7), (28, 300 + y_mur((a + b) / 2) + 2, 1.4))
    pan(k, "Ardoise", (s * 66, -300, HN), (s * 66, -AP - 4, HN), (0, -AP - 4, HN + 72), (0, -300, HN + 72), 14)
    for a, b in ((64, 92), (92, 120), (120, 148), (148, 185)):
        zt = lambda x: 175 - (x - 64) * 23 / 121
        face(k, "Cuivre", [(s * a, -300, zt(a)), (s * b, -300, zt(b)), (s * b, y_mur(b) + 2, zt(b)), (s * a, y_mur(a) + 2, zt(a))], (0, 0, 1))
"""Le niveau 0 du bras reçoit le même garde-corps que les nefs aux étages 1 et 2."""

# --- archives souterraines -------------------------------------------------------------------------------------------
k = B.kit("voute_crypte")
voute(k, "Enduit", "Moulure", 60, 60, 16, 37, n=8, ep=1)
k = B.kit("pilier_crypte")
pilier(k, "Pierre", "Moulure", 0, 0, 0, 17.5, 3.2, 8, 0)
k.col((0, 0, 9), (6.4, 6.4, 18))
k = B.kit("sol_crypte")
for i in range(20):
    for j in range(20):
        sol(k, "Sombre" if i % 10 == 0 or j % 10 == 0 or abs(i % 10 - 5) + abs(j % 10 - 5) == 3 else "Pave", -60 + 6 * i, -54 + 6 * i, -60 + 6 * j, -54 + 6 * j)
k = B.kit("mur_crypte")   # 60 de long, dos en y = 0
face(k, "Pierre", [(-30, 0, 0), (30, 0, 0), (30, 0, 40), (-30, 0, 40)], (0, -1, 0))
moulure_arc(k, "Moulure", 0, 58, 16, 37, -.6, 1.2, 10, 0)
boite(k, "Moulure", (0, -.6, 1.5), (60, 1.2, 3))
medaillon_peint(k, 0, 0, 27, 6, -1, 1)
k = B.kit("puits_crypte")   # plafond percé 60 × 120 autour de la volée de descente
for x0, x1, y0, y1 in ((-30, -12, -60, 60), (12, 30, -60, 60), (-12, 12, -60, -42), (-12, 12, 42, 60)):
    sol(k, "Pierre", x0, x1, y0, y1, 36, -1)
for x0, x1, y0, y1 in ((-12, -12, -42, 42), (12, 12, -42, 42), (-12, 12, -42, -42), (-12, 12, 42, 42)):
    face(k, "Pierre", [(x0, y0, 36), (x1, y1, 36), (x1, y1, 44), (x0, y0, 44)], (-(x0 + x1), -(y0 + y1), 0))
for y in (-60, 60):
    boite(k, "Moulure", (0, y, 35), (60, 2, 3))
for s in (-1, 1):
    boite(k, "Moulure", (s * 21, 0, 35), (18, 2, 3))
# descend de y = -42 (haut) vers y = +32 (bas) ; z = 0 au sol des archives
n = -FOND
for i in range(n):
    y = 32 - 74 * (i + .5) / n
    boite(k, "Moulure", (0, y, (i + 1) / 2), (24, 74 / n + .02, i + 1), sans=("-z", "-y"))
for s in (-1, 1):
    chemin(k, "Fer", [(s * 11, 32, 4), (s * 11, -42, 48)], .5, 6)
    for i in range(10):
        y = 32 - 74 * i / 9
        tube(k, "Fer", (s * 11, y, (32 - y) * 44 / 74), (s * 11, y, (32 - y) * 44 / 74 + 4), .3, None, 4, False)
k.col_rampe((0, 32, 0), (0, -42, 44), 24, 2)
for s in (-1, 1):
    k.col((s * 12.5, -16, 18), (1, 78, 36))
# --- dehors ----------------------------------------------------------------------------------------------------------
k = B.kit("parvis")   # bande de 120 × 72, marches vers +Y, dos au mur en y = 0
for i in range(12):
    for j in range(6):
        sol(k, "Socle" if j == 0 or i % 6 == 0 else ("Pave", "Pierre")[(i + j) % 2], -60 + 10 * i, -50 + 10 * i, 4 + 10 * j, 14 + 10 * j)
for i in range(4):
    boite(k, "Moulure", (0, 65 + 2 * i, -.5 - i), (120, 2, 1), sans=("-z",))
k = B.kit("parvis_angle")
for i in range(5):
    for j in range(5):
        a = lambda u: 0 if u == 0 else 4 + 15 * (u - 1)
        sol(k, ("Pave", "Pierre")[(i + j) % 2], a(i), a(i + 1), a(j), a(j + 1))
for i in range(4):
    boite(k, "Moulure", (33 + i, 65 + 2 * i, -.5 - i), (66 + 2 * i, 2, 1), sans=("-z",))
    boite(k, "Moulure", (65 + 2 * i, 32 + i, -.5 - i), (2, 64 + 2 * i, 1), sans=("-z",))
k = B.kit("allee")   # allée d'honneur : 200 × 120, bassin axial de part et d'autre du passage, haies et bordures
for i in range(20):
    for j in range(12):
        x0, y0 = -100 + 10 * i, -60 + 10 * j
        if abs(x0 + 5) < 30:
            m = "DalleB" if i in (7, 12) or j % 6 == 0 else ("DalleA", "Pierre")[(i + j) % 2]
        else:
            m = ("Pave", "Pierre")[(i + j) % 2]
        if not (30 < abs(x0 + 5) < 70 and -40 <= y0 < 40):
            sol(k, m, x0, x0 + 10, y0, y0 + 10, .25)
for s in (-1, 1):
    boite(k, "Eau", (s * 50, 0, .9), (36, 76, .4))
    for t in (-1, 1):
        boite(k, "Moulure", (s * 50 + t * 19, 0, 1.2), (3, 80, 2.4), sans=("-z",))
        boite(k, "Moulure", (s * 50, t * 39, 1.2), (41, 3, 2.4), sans=("-z",))
        for u in (-1, 1):
            tour(k, "Moulure", [(3, 0), (3, 3), (2, 3.6), (3, 6), (3.4, 7.4), (0, 7.4)], 10, (s * 50 + t * 19, u * 39, 0))
            sphere(k, "Moulure", (s * 50 + t * 19, u * 39, 9.4), 2.4, n=10, rangs=7)
    for y in (-24, 0, 24):              # jets d'eau
        tour(k, "Moulure", [(3, .6), (3.4, 1.8), (2.4, 2)], 12, (s * 50, y, 0))
        tube(k, "Eau", (s * 50, y, 1.8), (s * 50, y, 10), .2, .12, 6)
        for i in range(8):
            a = i * math.tau / 8
            chemin(k, "Eau", [(s * 50 + 4.4 * t_ * math.cos(a), y + 4.4 * t_ * math.sin(a), 10 + 3 * t_ - 12 * t_ * t_) for t_ in (0, .2, .4, .6, .8, .96)], [.11, .1, .09, .08, .07, .05], 4)
    boite(k, "Moulure", (s * 101, 0, .8), (3, 120, 1.6), sans=("-z",))
    k.col((s * 50, 0, 1.2), (41, 81, 2.4))
k = B.kit("jardin")   # 352 × 352
g = [-146, -110, -14, 14, 110, 146]
for i, (a, b) in enumerate(zip(g, g[1:])):
    for j, (c_, d) in enumerate(zip(g, g[1:])):
        if i in (0, 2, 4) or j in (0, 2, 4):
            nx, ny = max(1, round((b - a) / 9)), max(1, round((d - c_) / 9))
            for u in range(nx):
                for v in range(ny):
                    m = "Pierre" if (u in (0, nx - 1)) ^ (v in (0, ny - 1)) or (u * 2 == nx - 1 and v * 2 == ny - 1) else ("Pave", "Moulure")[(u + v) % 7 == 0]
                    sol(k, m, a + (b - a) * u / nx, a + (b - a) * (u + 1) / nx, c_ + (d - c_) * v / ny, c_ + (d - c_) * (v + 1) / ny)
            continue
        boite(k, "Herbe", ((a + b) / 2, (c_ + d) / 2, .4), (b - a, d - c_, .8), sans=("-z",))
        for s in (-1, 1):
            boite(k, "Moulure", ((a + b) / 2, (c_ + d) / 2 + s * (d - c_) / 2, .6), (b - a + 1.4, 1.4, 1.2))
            boite(k, "Moulure", ((a + b) / 2 + s * (b - a) / 2, (c_ + d) / 2, .6), (1.4, d - c_ + 1.4, 1.2))
for r in range(4):
    with repere(k, rot=90 * r):
        w_ = 176 if r % 2 == 0 else 146
        sol(k, "Pierre", -w_, w_, 146, 176)
k = B.kit("cour")   # 232 (X) × 352 (Y)
for i in range(8):
    for j in range(12):
        x0, y0, p = -116 + 29 * i, -176 + 352 / 12 * j, 352 / 12
        vert = i in (2, 5) and j in (2, 3, 8, 9)
        if vert:
            sol(k, "Herbe", x0, x0 + 29, y0, y0 + p)
        else:
            for u in range(4):
                for v in range(4):
                    m = "Pierre" if u in (0, 3) and v in (0, 3) else "Moulure" if (i + j) % 2 and u in (1, 2) and v in (1, 2) else "Pave"
                    sol(k, m, x0 + 7.25 * u, x0 + 7.25 * (u + 1), y0 + p * v / 4, y0 + p * (v + 1) / 4)
        if vert and j in (2, 8):
            for s in (0, 1):
                boite(k, "Moulure", (x0 + 14.5, y0 + s * 2 * p, .7), (30, 1.4, 1.4))
                boite(k, "Moulure", (x0 + 29 * s, y0 + p, .7), (1.4, 2 * p, 1.4))
k = B.kit("cloitre")   # arcade de cloître de 60 de long, dos en y = 0, profondeur 26
mur(k, "Pierre", 60, 26, 2.4, [trou(-22.5 + 15 * i, 12, 0 if i in (1, 2) else 3, 13, 21) for i in range(4)], 0, -26, 8)
for i in range(4):
    for y in (-27.3, -24.7):
        moulure_arc(k, "Moulure", -22.5 + 15 * i, 12.4, 13, 21.3, y, .6, 8, 3)
    if i:
        anneau(k, "Moulure", (-30 + 15 * i, -27.4, 21.6), 1.5, .4, 8, 4, "y")
boite(k, "Moulure", (0, -26, 26.4), (60, 4, 1.4))
sol(k, "Bois", -30, 30, -25, 0, 25.6, -1)
for i in range(5):
    boite(k, "BoisClair", (-30 + 15 * i, -12.6, 24.8), (1.4, 25, 1.6), sans=("+z",))
    k.col((-30 + 15 * i, -26, 12), (3, 2.4, 24))
pan(k, "Ardoise", (30, -29, 26.5), (-30, -29, 26.5), (-30, 0, 45), (30, 0, 45), 6, .5)
for s in (-1, 1):
    k.col((s * 22.5, -26, 1.5), (15, 2.4, 3))
k = B.kit("cloitre_angle")   # repère : angle nord-est des murs
face(k, "Ardoise", [(-29, -29, 26.5), (0, 0, 45), (-29, 0, 45)], (0, 0, 1))
face(k, "Ardoise", [(-29, -29, 26.5), (0, -29, 45), (0, 0, 45)], (0, 0, 1))
sol(k, "Bois", -27, 0, -27, 0, 25.6, -1)
boite(k, "Pierre", (-26, -26, 13), (3.4, 3.4, 26))
fleuron(k, "Or", -28, -28, 27, 7)
k.col((-26, -26, 13), (3.4, 3.4, 26))


# =====================================================================================================================
# Rayonnages : pleins de livres, du sol au plafond
# =====================================================================================================================
def rayonnage(nom, mats, L, H, P, double, graine):
    k = B.kit(nom, "livres")
    rng = random.Random(graine)
    n = round((H - 5.6) / 3.1)
    pas = (H - 5.6) / n
    c = 0 if double else -P / 2
    boite(k, "Bois", (0, c, 1.1), (L, P + .8, 2.2), sans=("-z",))
    boite(k, "Bois", (0, c, H - 2.4), (L, P + .6, 2))
    boite(k, "Bois", (0, c, H - .7), (L + .3, P + 1.6, 1.4))
    trav = 4 if L > 60 else 2
    for x in [-L / 2 + .6 + (L - 1.2) * t / trav for t in range(trav + 1)]:
        boite(k, "Bois", (x, c, H / 2), (1.2, P + .4, H - 5), sans=("-z", "+z"))
    boite(k, "Bois", (0, 0 if double else -.3, H / 2), (L - 1, .6, H - 4), sans=("-z", "+z"))
    cotes = ((-1, -P / 2), (1, P / 2)) if double else ((-1, -P),)
    if L < 40:                                   # joues à panneaux des épis
        for sx in (-1, 1):
            for a, b in ((.1, .42), (.48, .86)):
                boite(k, "Bois", (sx * (L / 2 + .15), c, H * (a + b) / 2), (.5, P * .55, H * (b - a)), sans=("-x" if sx > 0 else "+x", "-z"))
    for i in range(n):
        z = 2.2 + i * pas
        if i:
            boite(k, "Bois", (0, c, z - .15), (L - 1.2, P, .4))
        for s, y in cotes:
            for t in range(trav):
                a, b = -L / 2 + 1.3 + (L - 1.2) * t / trav, -L / 2 - .1 + (L - 1.2) * (t + 1) / trav
                livres(k, mats, a, b, y - s * .35, z + .05, pas - .5, P * (.42 if double else .72), rng, s, 1.5 if i < 5 else 2.05, dessus=i < 5)
    if L > 60:       # échelle roulante sur son rail
        for x in (18.4, 21.6):
            tube(k, "Bois", (x, -12, 0), (x, -P - .8, H - 4), .4, None, 5)
        for i in range(18):
            t = (i + 1) / 19
            q = -12 + (11.2 - P) * t
            tube(k, "Bois", (18.4, q, (H - 4) * t), (21.6, q, (H - 4) * t), .28, None, 4, False)
        tube(k, "Bois", (-L / 2, -P - .9, H - 4.4), (L / 2, -P - .9, H - 4.4), .35, None, 6)
        k.col((20, -8, 12), (4, 6, 24))
    for s, y in cotes:   # fronton sculpté
        for x in (-L / 4, L / 4):
            disque(k, "Bois", (x, y + s * .95, H - 2.4), .8, 8, (0, s, 0))
    k.col((0, c, H / 2), (L, P + .6, H))


for th, d in THEMES.items():
    rayonnage("rayon_mural_" + th, d["livres"], 40, 45.6, 4.6, False, th + "m")
    rayonnage("rayon_large_" + th, d["livres"], 80, 45.6, 4.6, False, th + "l")
    rayonnage("rayon_haut_" + th, d["livres"], 36, 45.6, 7, True, th + "h")
for th in ("histoire", "cartes", "nature"):
    rayonnage("rayon_bas_" + th, [q for q in THEMES[th]["livres"] if q != "LivreCreme" or th == "cartes"][:3], 30, 18, 7, True, th + "b")


def rayon_arcade(nom, mats, graine, baies):
    k = B.kit(nom, "livres")
    rng = random.Random(graine)
    large = lambda z: next((abs(x) for x, h in arc(31.4, 24, 42.6, 60) if h >= z), .5) if z > 24 else 15.7
    for c in baies:
        with repere(k, c, 0, 0):
            boite(k, "Bois", (0, 0, 1.2), (31.4, 6.6, 2.4), sans=("-z",))
            for i in range(12):
                z = 2.7 + 3.2 * i
                w = large(z + 2.9)
                if w < 3:
                    break
                boite(k, "Bois", (0, 0, z - .15), (large(z) * 2, 6.2, .4))
                for s_ in (-1, 1):
                    for a, b in ((-w + .4, -.6), (.6, w - .4)):
                        livres(k, mats, a, b, s_ * 3, z + .05, 2.6, 2.3, rng, s_, 1.5 if i < 5 else 2.05, dessus=i < 6)
                for x in (-w, 0, w):
                    boite(k, "Bois", (x, 0, z + 1.5), (1, 6.4, 3.2), sans=("-z", "+z"))
            boite(k, "Bois", (0, 0, 14), (31, .5, 26))
            moulure_arc(k, "Bois", 0, 30.4, 24, 42, 0, 1.4, 10, 2)
            prisme(k, "Bois", [(0, 34)] + [(x * .98, z - .2) for x, z in arc(30, 24, 41.6, 12)], -.3, .3)
        k.col((c, 0, 17), (31.4, 6.4, 34))


rayon_arcade("rayon_arcade", ("LivreRouge", "LivreVert", "LivreBleu", "LivreOcre", "LivreCreme", "Bois"), "a", (0,))
rayon_arcade("rayon_arcades_a", ("LivreRouge", "LivreVert", "LivreBleu", "LivreOcre", "LivreCreme", "Bois"), "b", (-37, 37))
rayon_arcade("rayon_arcades_b", ("LivreRouge", "LivreViolet", "LivreVert", "LivreOcre", "LivreCreme", "Bois"), "c", (-37, 37))
k = B.kit("rayon_appui", "livres")   # bibliothèque basse sous les fenêtres, dessus garni
rng = random.Random("appui")
boite(k, "Bois", (0, -2.4, .6), (40, 5, 1.2))
boite(k, "Bois", (0, -2.4, 6.4), (40.6, 5.6, .8))
boite(k, "Bois", (0, -.3, 3.4), (40, .6, 6))
for x in (-19.6, -6.6, 6.6, 19.6):
    boite(k, "Bois", (x, -2.4, 3.6), (.8, 4.8, 5.6))
for a, b in ((-19, -7.1), (-6.1, 6.1), (7.1, 19)):
    livres(k, ("LivreRouge",), a, b, -4.4, 1.2, 2.3, 3.4, rng)
    livres(k, ("LivreRouge",), a, b, -4.4, 3.9, 2.3, 3.4, rng)
    boite(k, "Bois", ((a + b) / 2, -2.4, 3.7), (b - a, 4.6, .3))
tour(k, "LivreRouge", [(1, 6.8), (1.6, 8), (.8, 9.6), (1.1, 10.4)], 8, (-14, -2.4, 0))
k.col((0, -2.4, 3.5), (40, 5, 7))

# =====================================================================================================================
# Mobilier et œuvres
# =====================================================================================================================
def meuble(nom, fichier="mobilier"):
    return B.kit(nom, fichier)


def bougie(k, x, y, z, h=1.2):
    tube(k, "Papier", (x, y, z), (x, y, z + h), .22, None, 5)
    tour(k, "Bougie", [(.05, 0), (.2, .2), (0, .8)], 5, (x, y, z + h))


def lampe_table(k, x, y, z):
    tour(k, "Or", [(.8, 0), (.9, .3), (.25, .6), (.25, 1.9), (.5, 2)], 8, (x, y, z))
    tour(k, "Bougie", [(1.1, 1.9), (.6, 3.1)], 8, (x, y, z))


def livre_ouvert(k, x, y, z, e=1.0, rot=0, couv="LivreRouge"):
    with repere(k, x, y, z, rot, e):
        boite(k, couv, (0, 0, .08), (2.7, 1.9, .16), sans=("-z",))
        for s in (-1, 1):
            prisme(k, "Papier", [(0, .16), (s * 1.25, .16), (s * 1.25, .34), (s * .5, .46), (0, .3)], -.85, .85)


def pile(k, x, y, z, n, rng, mats=("LivreRouge", "LivreOcre")):
    for _ in range(n):
        e = rng.uniform(.3, .5)
        boite(k, rng.choice(mats), (x, y, z + e / 2), (1.6, 1.1, e), rng.uniform(-.4, .4))
        z += e


def table(k, L, P, h=3.5, bois="Bois", pied=None):
    boite(k, bois, (0, 0, h - .25), (L, P, .5))
    boite(k, bois, (0, 0, h - .8), (L - 1.4, P - 1.2, .7), sans=("+z",))
    n = max(2, round(L / 11) + 1)
    for i in range(n):
        x = -L / 2 + 1.2 + (L - 2.4) * i / (n - 1)
        for s in (-1, 1):
            tour(k, bois, [(.55, 0), (.3, .7), (.5, 1.8), (.45, h - .8)], 5, (x, s * (P / 2 - .9), 0))
        boite(k, bois, (x, 0, .7), (.5, P - 1.8, .4))


def chaise(k, x, y, rot, bois="Bois", tissu="TissuRouge"):
    with repere(k, x, y, 0, rot):
        for a in (-.9, .9):
            for b in (-.9, .9):
                boite(k, bois, (a, b, 1 if b < 0 else 2.6), (.3, .3, 2 if b < 0 else 5.2), sans=("-z",))
        boite(k, bois, (0, 0, 1.9), (2.2, 2.2, .3))
        boite(k, tissu, (0, -.05, 2.15), (1.9, 1.9, .25), sans=("-z",))
        boite(k, tissu, (0, .85, 3.9), (1.6, .25, 1.9))
        boite(k, bois, (0, .9, 5.2), (2.3, .4, .5))


rng = random.Random("mobilier")
for nom, tis in (("table_lecture", "TissuRouge"),):
    k = meuble(nom)
    table(k, 28, 7)
    for i in range(5):
        for s in (-1, 1):
            chaise(k, -11 + 5.5 * i, s * 4.9, 0 if s > 0 else 180, "Bois", tis)
    for x in (-8, 0, 8):
        lampe_table(k, x, 0, 3.5)
    for x, y, r in ((-11, -1.8, 10), (-5, 1.7, 170), (4, -1.8, -8), (11, 1.6, 185)):
        livre_ouvert(k, x, y, 3.5, .9, r, tis)
    for x, y in ((-3, -1.5), (6.4, 1.6), (12.6, -1)):
        pile(k, x, y, 3.5, 4, rng, (tis, "Papier"))
    k.col((0, 0, 1.9), (28, 11.5, 3.8))
k = meuble("table_ronde")
tour(k, "Bois", [(2.6, 0), (2.2, .5), (.8, .9), (.7, 2.6), (2, 3), (4.6, 3.1), (4.6, 3.5)], 16)
for i in range(5):
    a = i * math.tau / 5
    chaise(k, 6.2 * math.cos(a), 6.2 * math.sin(a), math.degrees(a) - 90)
lampe_table(k, 0, 0, 3.5)
livre_ouvert(k, 2.4, -1.4, 3.5, .9, 60)
livre_ouvert(k, -2.4, 1, 3.5, .9, 250)
k.col((0, 0, 1.8), (13, 13, 3.6))
k = meuble("salon_fauteuils")   # deux fauteuils à oreilles, guéridon, tapis rond
tour(k, "TissuBleu", [(9.6, .02), (9.6, .12)], 24)
tour(k, "TissuOcre", [(8.2, .1), (8.2, .17)], 24)
for s in (-1, 1):
    with repere(k, s * 5, 1, .15, -s * 35):
        boite(k, "TissuRouge", (0, 0, 1.3), (3.8, 3.6, 1.6))
        boite(k, "TissuRouge", (0, 1.7, 3.6), (3.8, .9, 5))
        for t in (-1, 1):
            boite(k, "TissuRouge", (t * 1.9, -.1, 2.1), (.8, 3.6, 2.2))
            boite(k, "TissuRouge", (t * 1.8, 1, 4.4), (.5, 1.6, 2.6))
            for b in (-1.4, 1.6):
                tour(k, "Bois", [(.2, 0), (.35, .5)], 6, (t * 1.6, b, 0))
tour(k, "Bois", [(1, .15), (.3, .5), (.3, 2.4), (1.7, 2.6), (1.7, 2.9)], 12)
lampe_table(k, 0, .4, 2.9)
livre_ouvert(k, 0, -.8, 2.9, .7, 15)
for s in (-1, 1):
    k.col((s * 5, 1, 1.6), (4, 4, 3.2))
k = meuble("banc")
boite(k, "Bois", (0, 0, 1.9), (14, 2.6, .4))
boite(k, "Bois", (0, 1.2, 3.8), (14, .4, 1.4))
for x in (-6, 0, 6):
    boite(k, "Bois", (x, 0, .9), (.6, 2.2, 1.7))
    boite(k, "Bois", (x, 1.2, 2.8), (.5, .4, 3))
boite(k, "TissuRouge", (0, -.1, 2.2), (13.4, 2, .3), sans=("-z",))
k.col((0, 0, 1.2), (14, 2.8, 2.4))
k = meuble("tapis_long")
for w, l, z, m in ((22, 92, .1, "TissuRouge"), (18, 88, .16, "Or"), (17, 87, .2, "TissuRouge")):
    sol(k, m, -w / 2, w / 2, -l / 2, l / 2, z)
for i in range(7):
    y = -36 + 12 * i
    face(k, "Or", [(-5, y, .26), (0, y - 5, .26), (5, y, .26), (0, y + 5, .26)], (0, 0, 1))
    face(k, "TissuBleu", [(-3.4, y, .32), (0, y - 3.4, .32), (3.4, y, .32), (0, y + 3.4, .32)], (0, 0, 1))
for i in range(2):
    m = ("TissuRouge", "TissuBleu")[i]
    k = meuble("tapis_" + ("rouge", "bleu")[i])
    for w, z, q in ((44, .1, m), (40, .15, "TissuOcre"), (38.4, .2, m)):
        sol(k, q, -w / 2, w / 2, -w / 2, w / 2, z)
    for r, q, z in ((13, "TissuOcre", .25), (11, m, .3), (6, "TissuOcre", .35)):
        face(k, q, [(r * math.cos(a * math.tau / 8), r * math.sin(a * math.tau / 8), z) for a in range(8)], (0, 0, 1))
    for x in (-15, 15):
        for y in (-15, 15):
            face(k, "TissuOcre", [(x - 3, y, .25), (x, y - 3, .25), (x + 3, y, .25), (x, y + 3, .25)], (0, 0, 1))

# --- lumières --------------------------------------------------------------------------------------------------------
def couronne(k, R, z, n, chaine):
    anneau(k, "Or", (0, 0, z), R, .5, 20, 4)
    anneau(k, "Or", (0, 0, z + .9), R, .3, 20, 3)
    for i in range(n):
        a = i * math.tau / n
        x, y = R * math.cos(a), R * math.sin(a)
        tour(k, "Or", [(.3, 0), (1.1, .8)], 6, (x, y, z + .4))
        bougie(k, x, y, z + 1.2, 1.6)
    for i in range(4):
        a = i * math.tau / 4
        tube(k, "Fer", (R * math.cos(a), R * math.sin(a), z), (0, 0, z + R * 1.5), .3, None, 4, False)
    tube(k, "Fer", (0, 0, z + R * 1.5), (0, 0, chaine), .35, None, 5, False)
    sphere(k, "Or", (0, 0, z + R * 1.5), 1.2, n=8, rangs=5)


k = meuble("lustre", "decor")   # z = 0 au sol de la salle
couronne(k, 9, 62, 10, 124)
couronne(k, 5, 70, 6, 80)
k.lumiere((0, 0, 58), portee=60, intensite=2.2)
k = meuble("lustre_nef", "decor")
couronne(k, 15, 120, 14, 232)
couronne(k, 9, 134, 8, 150)
anneau(k, "Or", (0, 0, 112), 7, .6, 16, 5)
for i in range(4):
    a = i * math.tau / 4
    tube(k, "Fer", (7 * math.cos(a), 7 * math.sin(a), 112), (15 * math.cos(a), 15 * math.sin(a), 120), .3, None, 4, False)
k.lumiere((0, 0, 112), portee=60, intensite=2.4)
k = meuble("lanterne", "decor")   # z = 0 : dessous du plancher haut (47), pend de 10
tube(k, "Fer", (0, 0, 0), (0, 0, -7), .25, None, 4, False)
tour(k, "Fer", [(2.6, -9), (1, -7.6), (.4, -6.8)], 6, lisse=False)
tour(k, "Bougie", [(1.2, -13.4), (1.8, -11), (1.8, -9.2)], 6, lisse=False)
tour(k, "Fer", [(.4, -14.6), (1.8, -13.8), (1.4, -13.4)], 6, lisse=False)
for i in range(6):
    a = (i + .5) * math.tau / 6
    tube(k, "Fer", (1.5 * math.cos(a), 1.5 * math.sin(a), -13.8), (2.2 * math.cos(a), 2.2 * math.sin(a), -9), .2, None, 4, False)
k.lumiere((0, 0, -14), portee=50, intensite=1.6)
k = meuble("lanterne_neon", "decor")   # même lanterne, sans source réelle
tube(k, "Fer", (0, 0, 0), (0, 0, -7), .25, None, 4, False)
tour(k, "Fer", [(2.6, -9), (1, -7.6), (.4, -6.8)], 6, lisse=False)
tour(k, "Bougie", [(1.4, -13.4), (2, -11), (2, -9.2)], 6, lisse=False)
tour(k, "Fer", [(.4, -14.6), (1.8, -13.8), (1.4, -13.4)], 6, lisse=False)
k = meuble("torchere", "decor")
tour(k, "Bronze", [(2.4, 0), (2.4, .6), (1, 1.2), (.5, 2), (.5, 9), (1, 9.4), (.5, 9.8), (.5, 13), (2, 14.6)], 8)
for i in range(6):
    a = i * math.tau / 6
    chemin(k, "Bronze", [(.5 * math.cos(a), .5 * math.sin(a), 11), (2.4 * math.cos(a), 2.4 * math.sin(a), 11.4), (3 * math.cos(a), 3 * math.sin(a), 13)], .22, 4)
    bougie(k, 3 * math.cos(a), 3 * math.sin(a), 13)
bougie(k, 0, 0, 14.6, 1.6)
k.col((0, 0, 7), (4, 4, 14))


# --- statues, œuvres murales -----------------------------------------------------------------------------------------
def socle(k, w, h, m="Moulure", m2="Pierre"):
    boite(k, m, (0, 0, .5), (w + 1.6, w + 1.6, 1))
    boite(k, m2, (0, 0, h / 2), (w, w, h - .6))
    boite(k, m, (0, 0, h - .4), (w + 1.2, w + 1.2, .8))


for nom, att, m in (("statue_lectrice", "livre", "DalleA"), ("statue_mage", "baton", "Bronze"), ("statue_roi", "epee", "Bronze"), ("statue_astronome", "globe", "DalleC")):
    k = meuble(nom, "decor")
    socle(k, 8, 6)
    personnage(k, m, 6, 1.25, att)
    for q in range(4):
        with repere(k, rot=90 * q):
            cadre_socle(k, 6.4, 3.4, 3, -4.02)
            etoile(k, "Or", 0, -4.05, 3, 1.2)
    k.col((0, 0, 10), (9, 9, 20))
k = meuble("colosse", "decor")     # sage géant de marbre, 60 studs
socle(k, 22, 10)
personnage(k, "DalleA", 10, 3.1, "livre")
for r in range(4):
    with repere(k, rot=90 * r):
        boite(k, "Or", (0, -11.1, 5), (14, .3, 4))
        for x in (-4.5, 0, 4.5):
            boite(k, "Moulure", (x, -11.3, 5), (3, .3, 2.6))
k.col((0, 0, 30), (24, 24, 60))


def cadre(k, L, H, z, m="Or"):
    """Cadre mouluré au mur (dos y = 0), centré en z."""
    for s in (-1, 1):
        boite(k, m, (0, -.7, z + s * H / 2), (L + 2.4, 1.4, 1.2))
        boite(k, m, (s * L / 2, -.7, z), (1.2, 1.4, H))
        boite(k, m, (0, -1.1, z + s * (H / 2 - .9)), (L - 1, .5, .4))
        for t in (-1, 1):
            sphere(k, m, (s * L / 2, -1.2, z + t * H / 2), 1.2, n=6, rangs=4)


def peint(k, m, pts, d):
    face(k, m, [(x, -.3 - .06 * d, z) for x, z in pts], (0, -1, 0))


Z = 0
k = meuble("tableau_montagnes", "decor")   # peintures de 24 × 16, centrées en z = 0
cadre(k, 24, 16, 0)
peint(k, "Papier", [(-12, -8), (12, -8), (12, 8), (-12, 8)], 0)
peint(k, "TissuOcre", [(6 + 2.4 * math.cos(i * math.tau / 12), 4 + 2.4 * math.sin(i * math.tau / 12)) for i in range(12)], 1)
peint(k, "TissuBleu", [(-12, -4), (12, -4), (12, 0), (8, 3), (4, 0), (0, 5), (-4, 1), (-8, 6), (-12, 2)][:9], 2)
for x, z in ((0, 5), (-8, 6), (8, 3)):
    peint(k, "Papier", [(x - 1.5, z - 1.9), (x + 1.5, z - 1.9), (x, z)], 3)
peint(k, "TissuVert", [(-12, -8), (12, -8), (12, -3), (5, -5), (-2, -3), (-8, -4.6), (-12, -2)], 4)
for x in (-10, -8.6, 7, 8.6, 10):
    peint(k, "Feuille", [(x - 1, -5.6), (x + 1, -5.6), (x, -1.6)], 5)
peint(k, "Bois", [(-2, -6.4), (3, -6.4), (3, -4.2), (.5, -2.8), (-2, -4.2)], 5)
k = meuble("tableau_navire", "decor")
cadre(k, 24, 16, 0)
peint(k, "TissuOcre", [(-12, -8), (12, -8), (12, 8), (-12, 8)], 0)
peint(k, "Papier", [(-5 + 3 * math.cos(i * math.tau / 14), 3 + 3 * math.sin(i * math.tau / 14)) for i in range(14)], 1)
peint(k, "TissuBleu", [(-12, -8), (12, -8), (12, -3), (8, -2.2), (4, -3.2), (0, -2.2), (-4, -3.2), (-8, -2.2), (-12, -3)], 2)
peint(k, "Bois", [(-4, -4.4), (5, -4.4), (7.6, -1.2), (-5.6, -1.6)], 3)
for x, h in ((-2, 5), (2.4, 6.6)):
    peint(k, "Bois", [(x - .2, -1.4), (x + .2, -1.4), (x + .2, h), (x - .2, h)], 3)
    peint(k, "Papier", [(x - 2, -.4), (x + 2.2, -.4), (x + 1.7, h - 1), (x - 1.5, h - 1)], 4)
peint(k, "Nuit", [(-12, -8), (12, -8), (12, -5.4), (6, -4.6), (0, -5.6), (-6, -4.6), (-12, -5.4)], 5)
for n_, (robe, fond) in enumerate((("TissuRouge", "Nuit"), ("TissuVert", "Bois"), ("TissuViolet", "TissuOcre"))):
    k = meuble(f"portrait_{n_ + 1}", "decor")   # portrait en pied de 14 × 20
    cadre(k, 14, 20, 0)
    peint(k, fond, [(-7, -10), (7, -10), (7, 10), (-7, 10)], 0)
    peint(k, robe, [(-5.6, -10), (5.6, -10), (4.4, -1), (2.4, 1.6), (-2.4, 1.6), (-4.4, -1)], 1)
    peint(k, "Or", [(-2.4, 1.6), (2.4, 1.6), (0, -5)], 2)
    peint(k, "LivreCreme", [(2.1 * math.cos(i * math.tau / 12), 4 + 2.7 * math.sin(i * math.tau / 12)) for i in range(12)], 3)
    if n_ != 1:
        peint(k, "Papier" if n_ == 0 else "LivreBrun", [(-1.8, 3), (1.8, 3), (.9, -.6), (0, -1.4), (-.9, -.6)], 4)
    peint(k, "Or" if n_ == 0 else "LivreNoir", [(-2.4, 5.2), (2.4, 5.2), (2.6, 8), (1.3, 6.6), (0, 8.4), (-1.3, 6.6), (-2.6, 8)] if n_ == 0 else [(-3, 5), (3, 5), (2.2, 7.4), (-2.2, 7.4)], 5)
    for s in (-1, 1):
        peint(k, "LivreNoir", [(s * .9 - .3, 4.2), (s * .9 + .3, 4.2), (s * .9 + .3, 4.6), (s * .9 - .3, 4.6)], 6)
    peint(k, "LivreRouge", [(-2.8, -5.4), (2.8, -5.4), (2.8, -2), (-2.8, -2)], 6)
    peint(k, "Papier", [(-2.4, -5), (2.4, -5), (2.4, -4.6), (-2.4, -4.6)], 7)
k = meuble("bas_relief_savoirs", "decor")    # frise de pierre 34 × 16 : trois sages et l'arbre
boite(k, "Pierre", (0, -.6, 0), (34, 1.2, 16))
for s in (-1, 1):
    boite(k, "Moulure", (0, -1, s * 8), (36, 2, 1.4))
    boite(k, "Moulure", (s * 17, -1, 0), (1.6, 2, 16))
for x, att in ((-11, "livre"), (11, "globe"), (0, "baton")):
    with repere(k, m=Matrix.Translation((x, -1.1, -7.2)) @ Matrix.Diagonal((1, .45, 1, 1))):
        personnage(k, "Moulure" if x else "Pierre", 0, .8, att, "Moulure", 14)
for x in (-5.5, 5.5):
    tube(k, "Moulure", (x, -1.3, -7), (x, -1.3, 2), .7, .4, 6)
    for dx, z in ((-2, 2), (2, 2.6), (0, 4.6), (-1.6, 5), (1.8, 5.2)):
        sphere(k, "Moulure", (x + dx, -1.3, z), 1.7, sy=.5, n=7, rangs=5)
for th, d in THEMES.items():
    k = meuble("tapisserie_" + th, "decor")    # tenture de 16 × 30 suspendue, haut en z = 0
    t = d["tissu"]
    tube(k, "Or", (-9.4, -1, 0), (9.4, -1, 0), .5, None, 8)
    for s in (-1, 1):
        sphere(k, "Or", (s * 9.6, -1, 0), 1, n=8, rangs=6)
    for x0, x1, z in ((-8, -3, -28), (-3, 3, -31), (3, 8, -28)):
        face(k, t, [(x0, -.8, 0), (x1, -.8, 0), (x1, -.8, z), ((x0 + x1) / 2, -.8, z - 3), (x0, -.8, z)], (0, -1, 0))
    for x in (-7, 7):
        boite(k, "TissuOcre" if t != "TissuOcre" else "TissuRouge", (x, -.9, -14), (.7, .15, 27))
    m2 = "Or"
    if th == "histoire":     # couronne
        face(k, m2, [(-5, -.95, -16), (5, -.95, -16), (5.6, -.95, -9), (2.6, -.95, -12), (0, -.95, -7), (-2.6, -.95, -12), (-5.6, -.95, -9)], (0, -1, 0))
        boite(k, m2, (0, -.95, -17.4), (10, .2, 1.4))
    elif th == "magie":      # étoile
        for r in (0, 45):
            face(k, m2, [(5.4 * (1 if i % 2 == 0 else .32) * math.cos(math.radians(45 * i + r)), -.95 - r / 900, -13 + 5.4 * (1 if i % 2 == 0 else .32) * math.sin(math.radians(45 * i + r))) for i in range(8)], (0, -1, 0))
    elif th == "cartes":     # rose des vents
        for i in range(8):
            a, l = i * math.tau / 8, 6 if i % 2 == 0 else 3.6
            face(k, m2, [(0, -.95, -13), (1 * math.cos(a - .8), -.95, -13 + math.sin(a - .8)), (l * math.cos(a), -.95, -13 + l * math.sin(a)), (1 * math.cos(a + .8), -.95, -13 + math.sin(a + .8))], (0, -1, 0))
        anneau(k, m2, (0, -.95, -13), 4.4, .25, 16, 4, "y")
    elif th == "nature":     # feuille
        face(k, m2, [(0, -.95, -21), (3.6, -.95, -16), (4, -.95, -11), (0, -.95, -5), (-4, -.95, -11), (-3.6, -.95, -16)], (0, -1, 0))
        for z in (-17, -14, -11):
            for s in (-1, 1):
                face(k, t, [(0, -1.05, z), (s * 3, -1.05, z + 2), (s * 3, -1.05, z + 2.5), (0, -1.05, z + .7)], (0, -1, 0))
    else:                    # marteau et roue
        anneau(k, m2, (0, -.95, -13), 5, .8, 16, 5, "y")
        for i in range(8):
            a = i * math.tau / 8
            boite(k, m2, (5.8 * math.cos(a), -.95, -13 + 5.8 * math.sin(a)), (1.4, .4, 1.4))
        boite(k, m2, (0, -1, -13.5), (.9, .4, 8))
        boite(k, m2, (0, -1.05, -9.6), (4.6, .5, 2))
k = meuble("niche_statue", "decor")     # édicule adossé avec statue, dos y = 0
moulure_arc(k, "Moulure", 0, 12, 22, 31, -1.2, 1.2, 8, 4)
boite(k, "Nuit", (0, -.3, 15), (11, .4, 22))
boite(k, "Moulure", (0, -3.4, 2.4), (13, 7, 4.8))
with repere(k, 0, -3.6, 0):
    personnage(k, "Moulure", 4.8, 1.0, "livre")
for s in (-1, 1):
    tube(k, "Moulure", (s * 6, -2.6, 4.8), (s * 6, -2.6, 24), .9, None, 7)
    pinacle(k, "Moulure", s * 6, -2.6, 24, 1.8, 12)
prisme(k, "Moulure", [(-7.4, 30), (7.4, 30), (0, 40)], -2.6, -.2)
fleuron(k, "Or", 0, -1.4, 39, 6)
k.col((0, -3.4, 12), (13, 7, 24))

# --- accueil, étude, écriture ----------------------------------------------------------------------------------------
rng = random.Random("ateliers")
k = meuble("comptoir")      # comptoir des prêts, 30 de long, lecteur côté -Y
boite(k, "Bois", (0, 0, 2.2), (30, 5, 4.4))
boite(k, "DalleC", (0, -.3, 4.7), (31.4, 6.6, .6))
for i in range(5):
    x = -12 + 6 * i
    boite(k, "BoisClair", (x, -2.6, 2.3), (4.6, .4, 3))
    disque(k, "Or", (x, -2.85, 2.3), .9, 8, (0, -1, 0))
for x in (-9, 9):
    lampe_table(k, x, .6, 5)
livre_ouvert(k, 0, -.6, 5, 1.5, 0)
for x in (-13, -5.6, 5, 13.4):
    pile(k, x, .8, 5, rng.randint(3, 7), rng, ("TissuRouge", "BoisClair"))
boite(k, "Bois", (4, 1, 6.4), (3.4, 1.2, 2.8))    # fichier à tiroirs
for i in range(3):
    disque(k, "Or", (3 + i, .35, 6.6), .22, 6, (0, -1, 0))
k.col((0, 0, 2.6), (31, 6, 5.2))
k = meuble("fichier")       # meuble à fiches 14 × 16
boite(k, "Bois", (0, -1.6, 8), (14, 3.2, 16))
boite(k, "BoisClair", (0, -1.7, 16.4), (15, 4, .8))
for u in (-7, -2.3, 2.3, 7):                     # dos et flancs lambrissés
    boite(k, "BoisClair", (u, .1, 8), (.7, .5, 15.6), sans=("-y",))
for z in (.6, 5.6, 10.6, 15.4):
    boite(k, "BoisClair", (0, .1, z), (14, .5, .7), sans=("-y",))
    for u in (-7.1, 7.1):
        boite(k, "BoisClair", (u, -1.6, z), (.5, 3.2, .7))
for i in range(6):
    for j in range(8):
        x, z = -5.75 + 2.3 * i, 1.6 + 1.85 * j
        boite(k, "BoisClair", (x, -3.3, z), (2, .3, 1.55), sans=("+y",))
        boite(k, "Or", (x, -3.55, z), (.6, .3, .3), sans=("+y",))
k.col((0, -1.6, 8), (14, 3.4, 16))
k = meuble("pupitre")       # deux pupitres de copistes, siège, parchemins
for x in (-5, 5):
    with repere(k, x, 0, 0):
        boite(k, "Bois", (0, 0, 1.8), (5.4, 3, 3.6))
        prisme_y(k, "Bois", [(-1.9, 3.5), (1.9, 3.5), (1.9, 5.8), (-1.9, 4)], -3, 3)
        with repere(k, m=Matrix.Translation((0, -.1, 4.95)) @ Matrix.Rotation(math.radians(25), 4, "X")):
            boite(k, "Papier", (-.2, 0, .1), (3.4, 2.6, .1))
            for i in range(5):
                boite(k, "LivreBrun", (-.2, .9 - .42 * i, .17), (2.6, .12, .04))
        bougie(k, 2.5, 1.5, 5.6)
        tour(k, "LivreBrun", [(.4, 5.6), (.5, 6), (.2, 6.3)], 6, (-2.4, 1.5, 0))
        tube(k, "Papier", (-2.4, 1.5, 6.2), (-1.8, 1.7, 8), .06, .2, 4)
        tour(k, "Bois", [(1.1, 0), (.4, .4), (.4, 1.8), (1.2, 2), (1.2, 2.3)], 8, (0, -3.6, 0))
k.col((0, 0, 2.6), (16, 3.6, 5.2))
k = meuble("box_etude")     # cabinet d'étude lambrissé 14 × 14, ouvert côté -Y
for x in (-7, 7):
    boite(k, "Bois", (x, 0, 5.5), (.6, 14, 11))
    boite(k, "BoisClair", (x, 0, 11.2), (1.2, 14.6, .6))
boite(k, "Bois", (0, 7, 5.5), (14.6, .6, 11))
boite(k, "BoisClair", (0, 7, 11.2), (15.2, 1.2, .6))
boite(k, "BoisClair", (0, 4.6, 3.3), (12.4, 4, .5))
for s in (-1, 1):
    boite(k, "Bois", (s * 5.6, 4.6, 1.6), (.6, 3.6, 3.2))
chaise(k, 0, 1, 180)
lampe_table(k, -4, 5, 3.5)
livre_ouvert(k, 0, 4, 3.5, 1, 4)
pile(k, 4, 5, 3.5, 5, rng, ("TissuRouge", "BoisClair"))
boite(k, "BoisClair", (0, 6, 7.6), (12, 1.6, .3))
livres(k, ("TissuRouge", "Papier"), -5.8, 5.8, 5.3, 7.8, 2.2, 1.3, rng)
sol(k, "TissuRouge", -4, 4, -5, 2, .1)
for x, y, rot in ((-7.3, 0, -90), (7.3, 0, 90), (0, 7.3, 180)):      # lambris extérieurs : cadres et panneaux de cuir rouge
    with repere(k, x, y, 0, rot):
        for u in (-4.5, 0, 4.5):
            boite(k, "TissuRouge", (u, -.1, 6.6), (3.2, .3, 6), sans=("+y",))
            boite(k, "TissuRouge", (u, -.1, 1.9), (3.2, .3, 2), sans=("+y",))
        for u in (-6.9, -2.25, 2.25, 6.9):
            boite(k, "Bois", (u, -.25, 5.5), (.7, .6, 11), sans=("+y",))
        for z in (.5, 3.3, 10.4):
            boite(k, "Bois", (0, -.25, z), (14, .6, .8), sans=("+y",))
for c_, t in (((-7, 0, 5.5), (.8, 14, 11)), ((7, 0, 5.5), (.8, 14, 11)), ((0, 7, 5.5), (14, .8, 11)), ((0, 4.6, 1.8), (12.4, 4, 3.6))):
    k.col(c_, t)
k = meuble("presse_relier")   # presse à vis et peaux tendues
for s in (-1, 1):
    boite(k, "Bois", (s * 4, 0, 6), (1.4, 2.4, 12))
boite(k, "Bois", (0, 0, 11.4), (11, 3, 1.8))
boite(k, "Bois", (0, 0, 2), (11, 5, 2.4))
tube(k, "Fer", (0, 0, 5.4), (0, 0, 13.4), .6, None, 8)
boite(k, "Bois", (0, 0, 5.4), (6.4, 3.6, .9))
tube(k, "Fer", (-4, -1, 8.8), (4, 1, 8.8), .3, None, 6)
for i in range(3):
    boite(k, "TissuRouge", (0, 0, 3.6 + .6 * i), (4, 3, .5))
boite(k, "Papier", (0, 0, 4.98), (3.8, 2.8, .12))
k.col((0, 0, 6), (11, 5, 12))
k = meuble("table_reliure")
table(k, 22, 7, 3.6, "BoisClair")
for x in (-8, -3, 3.6):
    boite(k, "TissuRouge", (x, .6, 3.8), (3.6, 4, .15), rng.uniform(-.2, .2))
for i in range(5):
    boite(k, "Papier", (8, -.6, 3.8 + .32 * i), (2.8, 3.8, .28), rng.uniform(-.1, .1))
pile(k, -5.6, -2, 3.6, 5, rng, ("TissuRouge", "Papier"))
tour(k, "Fer", [(.8, 0), (.8, 1.4), (.5, 1.6)], 8, (5.6, 2.2, 3.6))
for i in range(5):
    boite(k, "Fer", (0 + .5 * i, -2.6, 3.7), (.12, 1.6, .12))
tour(k, "BoisClair", [(1.1, 0), (.4, .4), (.4, 1.8), (1.3, 2), (1.3, 2.3)], 8, (0, -5.4, 0))
k.col((0, 0, 1.9), (22, 7, 3.8))
k = meuble("sechoir")        # parchemins suspendus, 24 × 14
for x in (-12, 12):
    tube(k, "Bois", (x, 0, 0), (x, 0, 14), .5, None, 6)
    boite(k, "Bois", (x, 0, .4), (1.2, 6, .8))
for z in (13.6, 8):
    tube(k, "Bois", (-12, 0, z), (12, 0, z), .22, None, 5)
    for i in range(6):
        x = -10 + 4 * i + rng.uniform(-.4, .4)
        h = rng.uniform(3.4, 4.8)
        boite(k, "Papier", (x, 0, z - h / 2), (3, .12, h), rng.uniform(-.1, .1))
        for j in range(4):
            boite(k, "LivreBrun", (x, 0, z - 1 - .7 * j), (2.2, .2, .14))
k.col((0, 0, 7), (25, 2, 14))
k = meuble("presse_imprimerie")
for s in (-1, 1):
    boite(k, "Bois", (s * 4.4, 0, 8), (1.6, 3, 16))
    boite(k, "Bois", (s * 4.4, 0, .6), (2.4, 9, 1.2))
for z in (15.4, 9.6):
    boite(k, "Bois", (0, 0, z), (10.6, 3.2, 1.8))
boite(k, "BoisClair", (0, -4, 4), (6.6, 18, 1))
for y in (-11, 3):
    boite(k, "Bois", (0, y, 1.8), (5, 1, 3.6))
tube(k, "Fer", (0, 0, 6.6), (0, 0, 14.6), .9, None, 8)
boite(k, "Bois", (0, 0, 6.2), (5.6, 4.4, 1))
tube(k, "Fer", (0, 0, 8.4), (7.6, -3, 8.4), .3, .4, 6)
boite(k, "Papier", (0, -7.6, 4.65), (5, 6, .2))
for i in range(9):
    boite(k, "Fer", (0, -5.4 - .55 * i, 4.8), (4, .25, .08))
k.col((0, -3.6, 5), (10, 18, 10))

# --- histoire, accueil, réserve --------------------------------------------------------------------------------------
for nom, contenu in (("vitrine_couronne", "couronne"), ("vitrine_codex", "codex")):
    k = meuble(nom)
    boite(k, "Bois", (0, 0, 1.7), (7, 4.6, 3.4))
    boite(k, "Or", (0, 0, 3.6), (7.4, 5, .4))
    boite(k, "TissuRouge", (0, 0, 3.95), (6.2, 3.8, .3))
    for f in ("x",):
        for s in (-1, 1):
            boite(k, "Verre", (s * 3.2, 0, 6), (.15, 4.2, 4.4))
            boite(k, "Verre", (0, s * 2.1, 6), (6.4, .15, 4.4))
    boite(k, "Or", (0, 0, 8.3), (6.8, 4.6, .3))
    if contenu == "couronne":
        tour(k, "Or", [(1.2, 4.6), (1.3, 5.2)], 12)
        for i in range(8):
            a = i * math.tau / 8
            tube(k, "Or", (1.2 * math.cos(a), 1.2 * math.sin(a), 5.1), (1.4 * math.cos(a), 1.4 * math.sin(a), 6.6), .28, .05, 4)
    elif contenu == "codex":
        livre_ouvert(k, 0, 0, 4.5, 1.7, 0, "Or")
    else:
        tube(k, "Or", (-2.6, 0, 5), (2.4, 0, 5), .1, .3, 4)
        boite(k, "Or", (1.3, 0, 5), (.3, 2, .4))
    k.col((0, 0, 4.2), (7.2, 4.8, 8.4))
k = meuble("armure", "decor")
socle(k, 4.6, 1.6, "Bois", "Bois")
for s in (-1, 1):
    tube(k, "Acier", (s * .9, 0, 1.6), (s * .8, 0, 5), .6, .75, 8)
    boite(k, "Acier", (s * .9, -.5, 1.9), (.9, 1.9, .6))
    sphere(k, "Acier", (s * 1.9, 0, 8.6), .95, n=9, rangs=6)
    tube(k, "Acier", (s * 2, 0, 8.4), (s * 2.1, -.5, 5.6), .5, .45, 7)
tour(k, "Acier", [(1.5, 4.6), (1.2, 5.6), (1.7, 7.4), (1.6, 8.8), (.7, 9.3)], 10, sy=.75)
tour(k, "Acier", [(.7, 9.2), (.95, 9.8), (.95, 10.8), (.5, 11.7), (0, 12)], 9)
tube(k, "TissuRouge", (0, 0, 11.8), (0, 1.4, 13), .5, .15, 6)
tube(k, "Bois", (2.3, -.9, 0), (2.3, -.9, 15), .18, None, 6)
tube(k, "Acier", (2.3, -.9, 14), (2.3, -.9, 17), .5, .02, 4)
k.col((0, 0, 6), (5, 5, 12))
k = meuble("maquette_cite")      # plan-relief de la cité sur table, 30 × 30
boite(k, "Bois", (0, 0, 1.7), (28, 28, 3.4))
boite(k, "Or", (0, 0, 3.6), (30, 30, .5))
boite(k, "Herbe", (0, 0, 3.95), (28.6, 28.6, .3))
r2 = random.Random("cité")
for i in range(-6, 7):
    for j in range(-6, 7):
        if max(abs(i), abs(j)) < 2 or r2.random() < .18:
            continue
        w, h, x, y = r2.uniform(1, 1.6), r2.uniform(.8, 2.2), i * 2.05, j * 2.05
        boite(k, "Moulure", (x, y, 4.1 + h / 2), (w, w, h), sans=("-z",))
        tour(k, "TissuRouge", [(w * .78, 4.1 + h), (0, 4.1 + h + w * .9)], 4, (x, y, 0), lisse=False)
tour(k, "Moulure", [(2.2, 4.1), (2.2, 7.4)], 12)
tour(k, "Or", [(2.3, 7.4), (2, 8.8), (1, 9.9), (.1, 10.6), (0, 12)], 12)
for s in (-1, 1):
    for t in (-1, 1):
        tour(k, "Moulure", [(.8, 4.1), (.8, 8), (0, 10.4)], 8, (s * 13.4, t * 13.4, 0))
k.col((0, 0, 2.6), (30, 30, 5.2))
k = meuble("grand_codex", "decor")      # le Codex d'Auréval, cœur de la rotonde (rayon 26)
tour(k, "Pierre", [(27, 0), (27, 1)], 24, lisse=False)
tour(k, "Moulure", [(24, 1), (24, 2)], 24, lisse=False)
tour(k, "Pierre", [(21, 2), (21, 3)], 24, lisse=False)
tour(k, "Moulure", [(10, 3), (9, 4), (6, 6), (6, 12), (9, 14.6), (11, 15)], 12)
with repere(k, m=Matrix.Translation((0, 0, 19)) @ Matrix.Rotation(math.radians(18), 4, "X")):
    boite(k, "TissuRouge", (0, 0, -.6), (30, 20, 1))
    for s in (-1, 1):
        n = 8
        prof_ = [(s * 14.2 * i / n, -.1 + 2.6 * math.sin(min(1, i / n * 1.6) * math.pi / 2) * (1 - .55 * (i / n) ** 2) + .2) for i in range(n + 1)]
        prisme(k, "Papier", [(0, -.1)] + prof_[1:] + [(s * 14.2, -.1)], -9.2, 9.2)
        for j in range(9):
            for a, b in ((.3, .55), (.55, .9)):
                x0, x1 = s * 14.2 * a, s * 14.2 * b
                z_ = lambda x: -.1 + 2.6 * math.sin(min(1, abs(x) / 14.2 * 1.6) * math.pi / 2) * (1 - .55 * (x / 14.2) ** 2) + .42
                y = 7 - 1.7 * j
                face(k, "Or" if j == 0 else "LivreBrun", [(x0, y, z_(x0)), (x1, y, z_(x1)), (x1, y - .5, z_(x1)), (x0, y - .5, z_(x0))], (0, 0, 1))
        for t in (-1, 1):
            boite(k, "Or", (s * 14.4, t * 9.4, 0), (2.4, 2.4, 1.6))
for i in range(8):
    a = (i + .5) * math.tau / 8
    tour(k, "Or", [(1, 3), (.4, 4), (.4, 8), (1.3, 9)], 7, (17.5 * math.cos(a), 17.5 * math.sin(a), 0))
    tour(k, "Bougie", [(.9, 9), (.7, 10.4), (0, 12)], 7, (17.5 * math.cos(a), 17.5 * math.sin(a), 0))
k.lumiere((0, -8, 30), portee=60, intensite=2)
k.col((0, 0, 1.5), (40, 40, 3))
k.col((0, 0, 1), (27, 48, 2))
k.col((0, 0, 1), (48, 27, 2))
k.col((0, 0, 12), (20, 18, 18))
k = meuble("rayon_enchaine", "livres")   # grimoires enchaînés de la réserve, 30 × 20
boite(k, "Bois", (0, -2.5, 1), (30, 5.4, 2))
boite(k, "Bois", (0, -2.5, 19.4), (31, 6, 1.4))
boite(k, "Bois", (0, -.3, 10), (30, .6, 18))
for x in (-14.6, 0, 14.6):
    boite(k, "Bois", (x, -2.5, 10), (1, 5, 18))
for i in range(4):
    z = 2 + 4.3 * i
    boite(k, "Bois", (0, -2.5, z), (29, 5, .5))
    for a, b in ((-13.8, -.8), (.8, 13.8)):
        livres(k, ("LivreNoir", "LivreRouge"), a, b, -4.4, z + .25, 3.4, 3.6, rng, -1, 1.5)
        tube(k, "Fer", (a, -5.1, z + 1.8), (b, -5.1, z + 1.8), .18, None, 5)
        for u in range(4):
            x = a + (b - a) * (u + .5) / 4
            for v in range(3):
                anneau(k, "Fer", (x, -5.2, z + 1.3 - .6 * v), .34, .1, 5, 3, "y" if v % 2 else "x")
k.col((0, -2.6, 10), (30, 5.4, 20))
k = meuble("grille")          # grille de fer forgé 40 × 24
for i in range(21):
    x = -20 + 2 * i
    tube(k, "Fer", (x, 0, 0), (x, 0, 24), .25, None, 5, False)
    tour(k, "Fer", [(.25, 24), (.6, 24.8), (0, 26.4)], 4, (x, 0, 0), lisse=False)
for z in (1, 12, 22):
    boite(k, "Fer", (0, 0, z), (40, .7, .7))
for i in range(5):
    anneau(k, "Or", (-16 + 8 * i, 0, 17), 2.4, .25, 14, 4, "y")
k.col((0, 0, 12), (40, 1, 24))
k = meuble("lutrin_flottant", "decor")   # grimoire en lévitation au-dessus d'un lutrin
tour(k, "Bronze", [(2, 0), (2, .5), (.6, 1.2), (.45, 3.4), (1.2, 4)], 8)
livre_ouvert(k, 0, 0, 6.6, 1.6, 10, "TissuViolet")
anneau(k, "Rune", (0, 0, 5.4), 2.4, .1, 20, 4)
for i in range(6):
    a = i * math.tau / 6
    boite(k, "Rune", (2.4 * math.cos(a), 2.4 * math.sin(a), 8.4 + .5 * (i % 3)), (.35, .1, .5), a)
k.col((0, 0, 3), (4, 4, 6))
k = meuble("cercle_runique", "decor")    # rayon 24, menhirs et cristaux
for r in (24, 22.6, 14):
    anneau(k, "Rune", (0, 0, .1), r, .22, 48, 4)
for i in range(3):
    for s in (0, 1):
        a, b = math.radians(120 * i + 60 * s), math.radians(120 * (i + 1) + 60 * s)
        tube(k, "Rune", (22.6 * math.cos(a), 22.6 * math.sin(a), .1), (22.6 * math.cos(b), 22.6 * math.sin(b), .1), .2, None, 4)
for i in range(6):
    a = math.radians(60 * i + 30)
    with repere(k, 24 * math.cos(a), 24 * math.sin(a), 0, 60 * i + 30):
        tour(k, "Sombre", [(2.6, 0), (2.8, 4), (2.2, 12), (1.2, 16), (.4, 17)], 5, sy=.7, lisse=False)
        for z in (5, 8, 11):
            boite(k, "Rune", (-2.35, 0, z), (.5, .9, .9))
tour(k, "Sombre", [(6, 0), (6, 1.4), (4.6, 1.8), (4, 3)], 8, lisse=False)
for i, (r, h, x, y) in enumerate(((2, 15, 0, 0), (1.2, 8, 2, 1), (1, 7, -2, .6), (1.1, 9, .2, -2.1))):
    tour(k, "Cristal", [(r * .5, 2.6), (r, 5), (r * .9, h - 2), (0, h)], 6, (x, y, 0), lisse=False)
k.lumiere((0, 0, 14), (190, 140, 255), 55, 2)
k.col((0, 0, 7), (9, 9, 14))
for i in range(6):
    a = math.radians(60 * i + 30)
    k.col((24 * math.cos(a), 24 * math.sin(a), 8), (4, 5, 16), a)
k = meuble("bassin_cristaux", "decor")
tour(k, "Sombre", [(9, 0), (9.4, 1.4), (8.4, 1.8)], 10, lisse=False)
rc = random.Random("cristaux")
for i in range(14):
    a, d, h = rc.random() * math.tau, rc.uniform(0, 6), rc.uniform(4, 13)
    r = h * .12
    t = Vector((math.cos(a) * d * .1, math.sin(a) * d * .1, 1)).normalized()
    p = Vector((d * math.cos(a), d * math.sin(a), 1.4))
    m = ("Cristal", "Lueur")[i % 4 == 0]
    tube(k, m, p, p + t * h * .75, r, r * .9, 6)
    tube(k, m, p + t * h * .75, p + t * h, r * .9, .02, 6)
k.lumiere((0, 0, 9), (140, 200, 255), 45, 1.6)
k.col((0, 0, 5), (15, 15, 10))
k = meuble("boule_divination")
tour(k, "TissuViolet", [(6.4, 0), (5.6, 1.6), (5.2, 3.4), (5.2, 3.6)], 16)
anneau(k, "Or", (0, 0, 3.5), 5.2, .18, 24, 4)
tour(k, "Or", [(1.6, 3.6), (.9, 4.2), (1.2, 4.8)], 8)
sphere(k, "Cristal", (0, 0, 6.2), 1.8, n=14, rangs=9)
for i in range(5):
    a = i * math.tau / 5 + .5
    boite(k, "Papier", (3.6 * math.cos(a), 3.6 * math.sin(a), 3.7), (1, 1.6, .06), a)
    chaise(k, 8 * math.cos(a), 8 * math.sin(a), math.degrees(a) - 90, "Bois", "TissuViolet")
k.col((0, 0, 2), (16, 16, 4))

# --- cartes et astronomie --------------------------------------------------------------------------------------------
k = meuble("armillaire_geante", "decor")    # 44 de haut
tour(k, "Pierre", [(12, 0), (12, 1.4), (10, 2), (10, 3)], 16, lisse=False)
tour(k, "Bronze", [(7, 3), (4, 4), (2, 6), (1.4, 9), (2.4, 11)], 12)
for s in range(4):
    a = s * math.pi / 2 + math.pi / 4
    chemin(k, "Bronze", [(9 * math.cos(a), 9 * math.sin(a), 3), (12 * math.cos(a), 12 * math.sin(a), 10), (16 * math.cos(a), 16 * math.sin(a), 17), (17.6 * math.cos(a), 17.6 * math.sin(a), 26)], .9, 6)
C = Vector((0, 0, 27))
for inc, az, R, r in ((0, 0, 17.6, .9), (90, 0, 16.4, .7), (90, 90, 16.4, .7), (66, 40, 15, .9), (24, 100, 13.4, .5), (48, 200, 11.6, .5)):
    with repere(k, m=Matrix.Translation(C) @ Matrix.Rotation(math.radians(az), 4, "Z") @ Matrix.Rotation(math.radians(inc), 4, "X")):
        anneau(k, "Or" if inc != 90 else "Bronze", (0, 0, 0), R, r, 40, 6)
tube(k, "Bronze", C - Vector((4, 0, 17)), C + Vector((4, 0, 17)), .4, None, 6)
sphere(k, "Vitrail_Bleu", C, 4.6, n=16, rangs=10)
for i, (R, r) in enumerate(((8, .9), (11.6, 1.3), (15, 1))):
    a = i * 2.2
    sphere(k, "Or", C + Vector((R * math.cos(a), R * math.sin(a), 0)), r, n=9, rangs=6)
k.lumiere((0, 0, 40), portee=55, intensite=1.8)
k.col((0, 0, 8), (22, 22, 16))
k = meuble("globe_geant", "decor")          # globe terrestre de 24
tour(k, "Bois", [(9, 0), (9, 1.4), (3, 2.6), (2, 4.4)], 12)
R = 11
G = Vector((0, 0, 17))
sphere(k, "Vitrail_Bleu", G, R, n=28, rangs=16)
rc = random.Random("continents")
for i in range(9):   # continents : calottes irrégulières légèrement au-dessus de la mer
    d = Vector((rc.gauss(0, 1), rc.gauss(0, 1), rc.gauss(0, .7))).normalized()
    u = d.orthogonal().normalized()
    v = d.cross(u)
    n = 14
    w = rc.uniform(.28, .55)
    bord_ = [w * rc.uniform(.6, 1.15) for _ in range(n)]
    P2 = lambda q, a: G + (d + (u * math.cos(a) + v * math.sin(a)) * math.tan(q)).normalized() * (R + .22)
    m = ("LivreOcre", "TissuVert", "LivreCreme")[i % 3]
    for j in range(n):
        a, b = j * math.tau / n, (j + 1) * math.tau / n
        A, B1 = bord_[j], bord_[(j + 1) % n]
        face(k, m, [G + d * (R + .3), P2(A * .5, a), P2(B1 * .5, b)], d, True)
        face(k, m, [P2(A * .5, a), P2(A, a), P2(B1, b), P2(B1 * .5, b)], d, True)
with repere(k, m=Matrix.Translation(G) @ Matrix.Rotation(math.radians(23), 4, "Y")):
    anneau(k, "Or", (0, 0, 0), R + 1.4, .6, 36, 6, "y")
    tube(k, "Or", (0, 0, -R - 1.6), (0, 0, R + 1.6), .4, None, 6)
anneau(k, "Bois", (0, 0, 17), R + 2, .9, 36, 6)
for i in range(4):
    a = i * math.pi / 2 + math.pi / 4
    chemin(k, "Bois", [(8 * math.cos(a), 8 * math.sin(a), 1), ((R + 2) * math.cos(a), (R + 2) * math.sin(a), 17)], .8, 6)
k.col((0, 0, 14), (22, 22, 28))
k = meuble("telescope_geant", "decor")
tour(k, "Pierre", [(11, 0), (11, 1.2), (9.4, 1.6), (9.4, 2.6)], 16, lisse=False)
for s in (-1, 1):
    prisme_y(k, "Bronze", [(-6, 2.6), (6, 2.6), (1.4, 18), (-1.4, 18)], s * 4.6 - .6, s * 4.6 + .6)
tube(k, "Or", (-6, 0, 16.6), (6, 0, 16.6), 1, None, 10)
D = Vector((0, -math.cos(math.radians(38)), math.sin(math.radians(38))))
O_ = Vector((0, 0, 16.6))
for a, b, r in ((-16, -8, 1.8), (-8, 6, 3), (6, 26, 3.9)):
    tube(k, "Bronze", O_ + D * a, O_ + D * b, r, None, 14)
    tube(k, "Or", O_ + D * (b - .8), O_ + D * (b + .3), r + .5, None, 14)
tube(k, "Vitrail_Clair", O_ + D * 25.8, O_ + D * 26.5, 3.4, None, 14)
anneau(k, "Or", (6.4, 0, 16.6), 4, .4, 20, 5, "x")
for i in range(6):
    a = i * math.tau / 6
    tube(k, "Or", (6.4, 0, 16.6), (6.4, 4 * math.cos(a), 16.6 + 4 * math.sin(a)), .2, None, 4)
k.col((0, 0, 8), (18, 18, 16))
k = meuble("planetaire", "decor")       # planétaire suspendu, z = 0 au sol, planètes entre 40 et 60
tube(k, "Fer", (0, 0, 56), (0, 0, 150), .4, None, 6, False)
sphere(k, "Bougie", (0, 0, 52), 5, n=16, rangs=10)
for i, (R, r, z, m) in enumerate(((11, 1.3, 50, "Bronze"), (17, 2, 53, "LivreOcre"), (24, 2.3, 48, "Vitrail_Bleu"), (32, 3.6, 54, "LivreOcre"), (42, 3, 50, "Bronze"))):
    a = i * 2.4 + .4
    anneau(k, "Or", (0, 0, z), R, .28, 48, 5)
    p = (R * math.cos(a), R * math.sin(a), z)
    sphere(k, m, p, r, n=14, rangs=9)
    if i == 3:
        anneau(k, "Or", p, r * 1.7, .5, 20, 4)
    for s in range(3):
        b = a + s * math.tau / 3
        tube(k, "Fer", (R * math.cos(b), R * math.sin(b), z), (0, 0, 70 + 4 * i), .12, None, 3, False)
k.lumiere((0, 0, 44), portee=60, intensite=2.4)
k = meuble("table_cartes")
table(k, 24, 12)
boite(k, "Papier", (0, 0, 3.6), (21, 10, .12), 0)
rc = random.Random("carte")
for m, x, y, r in (("LivreOcre", -5, 1, 3.4), ("LivreOcre", 3, -1.6, 2.6), ("LivreOcre", 7.4, 2, 2)):
    face(k, m, [(x + r * rc.uniform(.7, 1.3) * math.cos(i * math.tau / 11), y + r * rc.uniform(.7, 1.2) * math.sin(i * math.tau / 11), 3.7) for i in range(11)], (0, 0, 1))
for i in range(8):
    a = i * math.tau / 8
    tube(k, "Bronze", (-8.4, -3, 3.72), (-8.4 + 1.6 * math.cos(a), -3 + 1.6 * math.sin(a), 3.72), .12, .02, 3)
for x, y, r in ((9, -4.6, .3), (10, 4.4, 1.2), (-9.6, 4.8, 2.9)):
    tube(k, "Papier", (x - 2 * math.cos(r), y - 2 * math.sin(r), 4.1), (x + 2 * math.cos(r), y + 2 * math.sin(r), 4.1), .45, None, 8)
sphere(k, "Bronze", (0, 4.2, 5.2), 1.3, n=10, rangs=7)
for s in (-1, 1):
    lampe_table(k, s * 5, 4.8, 3.5)
k.col((0, 0, 1.9), (24, 12, 3.8))
k = meuble("casier_cartes", "livres")     # casier à rouleaux 20 × 16
boite(k, "Bois", (0, -.3, 8), (20, .6, 16))
for i in range(6):
    boite(k, "Bois", (-9.7 + 3.88 * i, -2.4, 8), (.5, 4.8, 16))
for j in range(6):
    boite(k, "Bois", (0, -2.4, .3 + 3.08 * j), (20, 4.8, .5))
for i in range(5):
    for j in range(5):
        for u in range(rng.randint(1, 4)):
            x, z = -7.76 + 3.88 * i + (-.8, .8, 0, 0)[u], 1.3 + 3.08 * j + (0, 0, .85, 0)[u]
            if u < 3:
                tube(k, ("Papier", "TissuBleu")[rng.random() < .25], (x, -.8, z), (x, -5 + rng.uniform(-.5, .4), z), .7, None, 7)
k.col((0, -2.4, 8), (20, 5, 16))

# --- nature et alchimie ----------------------------------------------------------------------------------------------
def buisson(k, m, c, r, graine, sub=2):
    k.blob(m, None, c, r, .85, .16, sub, graine)


k = meuble("arbre", "exterieur")
tour(k, "Bois", [(3, 0), (1.9, 2), (1.5, 9), (1.3, 14)], 9)
for i in range(5):
    a = i * math.tau / 5
    chemin(k, "Bois", [(0, 0, 11 + i), (4 * math.cos(a), 4 * math.sin(a), 16 + i), (7 * math.cos(a), 7 * math.sin(a), 20 + i)], .6, 5)
    buisson(k, "Feuille", (7.4 * math.cos(a), 7.4 * math.sin(a), 22 + i * 1.2), 5.4, i)
buisson(k, "Feuille", (0, 0, 29), 7.4, 9)
k.col((0, 0, 8), (4, 4, 16))
k = meuble("arbre_fleuri", "exterieur")
tour(k, "Bois", [(2.4, 0), (1.5, 1.6), (1.2, 7), (1, 11)], 8)
for i in range(4):
    a = i * math.tau / 4 + .4
    chemin(k, "Bois", [(0, 0, 9), (3 * math.cos(a), 3 * math.sin(a), 13), (5.4 * math.cos(a), 5.4 * math.sin(a), 16)], .5, 5)
    buisson(k, "FeuilleB", (5.6 * math.cos(a), 5.6 * math.sin(a), 17.6), 4.4, i + 20)
buisson(k, "FeuilleB", (0, 0, 21), 5.4, 29)
k.col((0, 0, 6), (3, 3, 12))
k = meuble("haie", "exterieur")      # 30 × 4 × 5
bm = k.bm("Feuille")
boite(k, "Feuille", (0, 0, 2.4), (29.4, 3.4, 4.6))
for i in range(12):
    buisson(k, "Feuille", (-13.8 + 2.5 * i, 0, 3.6), 2.2, i, 1)
for i in range(16):
    x = rng.uniform(-14, 14)
    sphere(k, "FeuilleB", (x, rng.choice((-2.1, 2.1)), rng.uniform(2, 5)), .45, n=5, rangs=3)
k.col((0, 0, 2.6), (30, 4, 5.2))
k = meuble("parterre", "exterieur")   # massif rond de fleurs, rayon 9
tour(k, "Moulure", [(9.4, 0), (9.4, 1.6), (8.6, 1.6), (8.6, 1.2)], 20, lisse=False)
tour(k, "Terre", [(8.6, 1), (4, 1.9), (0, 2.2)], 16)
for i in range(44):
    d, a = 8 * math.sqrt(rng.random()), rng.random() * math.tau
    x, y, h = d * math.cos(a), d * math.sin(a), rng.uniform(1.4, 2.8) + (9 - d) * .16
    tube(k, "Feuille", (x, y, 1.4), (x, y, 1.4 + h), .35, .1, 4, False)
    sphere(k, ("FeuilleB", "TissuOcre")[i % 2], (x, y, 1.6 + h), .62, sz=.7, n=5, rangs=3)
k.col((0, 0, .8), (17, 17, 1.6))
k = meuble("fontaine", "decor")        # rayon 14, trois vasques
tour(k, "Pierre", [(14, 0), (14.6, .6), (14.2, 3), (14.8, 3.4), (14.8, 4), (13, 4), (12.8, 2.4)], 16, lisse=False)
tour(k, "Eau", [(12.8, 3.1), (0, 3.2)], 16)
tour(k, "Pierre", [(3, 0), (2.4, 4), (1.6, 9), (6.4, 11), (6.8, 12), (6, 12), (1.2, 11)], 14)
tour(k, "Eau", [(6, 11.7), (0, 11.8)], 14)
tour(k, "Pierre", [(1.2, 11), (1, 17), (3.2, 18.4), (3.4, 19), (3, 19), (.6, 18.4)], 12)
sphere(k, "Or", (0, 0, 20.4), 1.7, n=10, rangs=7)
for n_, R, z0, z1, d in ((10, 6.6, 11.8, 3.2, 3.2), (6, 3.2, 18.8, 11.8, 1.6)):
    for i in range(n_):
        a = i * math.tau / n_
        chemin(k, "Eau", [((R + d * t) * math.cos(a), (R + d * t) * math.sin(a), z0 - (z0 - z1) * t * t) for t in (0, .25, .5, .75, 1)], [.13, .13, .11, .09, .06], 4)
for i in range(4):
    a = i * math.tau / 4 + .4
    with repere(k, 9.6 * math.cos(a), 9.6 * math.sin(a), 0, math.degrees(a) + 90):
        chemin(k, "Or", [(0, .6, 3), (0, .8, 5), (0, 0, 6.6), (0, -1.6, 6.4)], .7, 6)
k.col((0, 0, 2), (29, 22, 4))
k.col((0, 0, 2), (22, 29, 4))
k.col((0, 0, 9), (6, 6, 18))
k = meuble("vasque", "decor")        # grand vase fleuri, 13 de haut
tour(k, "DalleC", [(2.2, 0), (2.4, .6), (1.2, 1.4), (1.1, 2), (2.8, 4), (3.2, 6), (2.2, 7.6), (2.9, 8.4)], 12)
anneau(k, "FeuilleB", (0, 0, 5.6), 3.2, .22, 12, 4)
anneau(k, "DalleC", (0, 0, 8.4), 2.9, .32, 12, 4)
for i, (x, y, z, q) in enumerate(((0, 0, 11.4, 1.9), (1.7, .6, 9.9, 1.6), (-1.3, 1.3, 10.1, 1.5), (-.5, -1.8, 9.8, 1.6))):
    buisson(k, "Feuille", (x, y, z), q, 3 + i, 1)
for i in range(17):          # grandes feuilles arquées, recto et verso
    a, l_, h_ = i * 2.4, 3 + (i * 7 % 5) * .55, 2.6 + (i * 5 % 4) * .7
    c_, f_ = math.cos(a), math.sin(a)
    fil = [(.8, 8.2, .35), (.8 + l_ * .45, 8.2 + h_, .62), (.8 + l_ * .85, 8 + h_ * .85, .5), (.8 + l_ * 1.12, 7.6 + h_ * .3, .04)]
    for (d0, z0_, w0), (d1, z1_, w1) in zip(fil, fil[1:]):
        q = [(d0 * c_ - w0 * f_, d0 * f_ + w0 * c_, z0_), (d0 * c_ + w0 * f_, d0 * f_ - w0 * c_, z0_), (d1 * c_ + w1 * f_, d1 * f_ - w1 * c_, z1_), (d1 * c_ - w1 * f_, d1 * f_ + w1 * c_, z1_)]
        face(k, "Feuille", q, (-c_ * .5, -f_ * .5, 1))
        face(k, "Feuille", q, (c_ * .5, f_ * .5, -1))
for i in range(11):          # fleurs à six pétales, tournées vers l'extérieur
    a, z = i * 2.4 + .5, 10 + (i % 4) * 1.05
    d = 2.9 - .5 * (i % 4)
    n_ = Vector((math.cos(a), math.sin(a), .5)).normalized()
    u_, c = n_.orthogonal().normalized(), Vector((d * math.cos(a), d * math.sin(a), z))
    v_ = n_.cross(u_)
    face(k, "FeuilleB", [c + (u_ * math.cos(q * math.pi / 6) + v_ * math.sin(q * math.pi / 6)) * (.95 if q % 2 == 0 else .42) + n_ * (0 if q % 2 else .25) for q in range(12)], n_)
k.col((0, 0, 4.5), (5.6, 5.6, 9))
k = meuble("table_alchimie")
table(k, 24, 8)
for x, r, h, m in ((-9, 1.2, 2, "Potion"), (-5.4, .8, 3, "Cristal"), (-2.6, 1, 1.6, "Potion"), (8.6, 1.2, 2.2, "Potion"), (10.4, .7, 2.8, "Cristal")):
    tour(k, m, [(r * .8, 3.5), (r, 3.5 + h * .3), (r * .35, 3.5 + h * .7), (r * .35, 3.5 + h), (r * .5, 3.5 + h + .1)], 10, (x, 1.4, 0))
tour(k, "Bronze", [(1.6, 3.5), (2, 5), (1.4, 6.6), (.6, 7.4), (.5, 8.6)], 12, (2.6, 1, 0))     # alambic
chemin(k, "Bronze", [(2.6, 1, 8.4), (3.6, 1, 9.4), (5.2, 1, 8.4), (6.2, 1, 5.4)], .3, 6)
tour(k, "Potion", [(.9, 3.5), (1, 4.4), (.4, 5.2), (.4, 5.6)], 9, (6.2, 1, 0))
livre_ouvert(k, -5, -2, 3.5, 1.1, 0)
boite(k, "Bois", (0, 3, 6.6), (22, 1.4, .3))
for s in (-1, 1):
    boite(k, "Bois", (s * 10.6, 3, 5), (.4, 1.4, 3.4))
for i in range(12):
    x = -9.6 + 1.7 * i
    tour(k, ("Potion", "Cristal", "Bronze")[i % 3], [(.45, 6.8), (.5, 7.4), (.2, 7.9), (.25, 8.2)], 7, (x, 3, 0))
k.col((0, 0, 2.2), (24, 8, 4.4))
k = meuble("chaudron")
tour(k, "Fer", [(1.6, 1.8), (4, 3), (4.8, 5), (4.2, 7), (4.7, 7.6), (4.2, 7.8), (3.8, 7)], 14)
tour(k, "Potion", [(3.9, 6.9), (0, 7.1)], 14)
for i in range(6):
    sphere(k, "Potion", (2 * math.cos(i), 2 * math.sin(i * 1.7), 7.1), .5 + .1 * (i % 3), n=7, rangs=5)
for i in range(3):
    a = i * math.tau / 3
    tube(k, "Fer", (3 * math.cos(a), 3 * math.sin(a), 3), (4 * math.cos(a), 4 * math.sin(a), 0), .4, None, 5)
for i in range(6):
    a = i * math.tau / 6
    tube(k, "Bois", (0, 0, .7), (3.4 * math.cos(a), 3.4 * math.sin(a), .4), .5, None, 6)
tour(k, "Feu", [(1.8, .4), (1.2, 1.4), (0, 2)], 7)
k.col((0, 0, 4), (9, 9, 8))
k = meuble("bac_plantes")         # jardinière vitrée 24 × 6 × 14
boite(k, "Bois", (0, 0, 1.4), (24, 6, 2.8))
boite(k, "Terre", (0, 0, 2.9), (23, 5, .3))
for x in (-12, -4, 4, 12):
    for y in (-3, 3):
        boite(k, "Bois", (x, y, 7.6), (.4, .4, 9.6))
for y in (-3, 3):
    boite(k, "Bois", (0, y, 12.4), (24.4, .5, .5))
for i in range(9):
    x, y = -10 + 2.5 * i, rng.uniform(-1.2, 1.2)
    h = rng.uniform(2, 6)
    tube(k, "Feuille", (x, y, 3), (x, y, 3 + h), .16, None, 4)
    for j in range(5):
        a = j * 2.4 + i
        q = Vector((x, y, 3 + h * (.4 + .15 * j)))
        d = Vector((math.cos(a), math.sin(a), .5))
        w = Vector((-math.sin(a), math.cos(a), 0)) * .5
        for v in (1, -1):
            face(k, "Feuille", [q, q + d * 1 + w, q + d * 2.2, q + d * 1 - w], (0, 0, v))
    sphere(k, "FeuilleB", (x, y, 3.2 + h), .6, n=6, rangs=4)
k.col((0, 0, 4), (24, 6, 8))
k = meuble("squelette_leviathan", "decor")     # squelette suspendu, 120 de long, z = 0 au sol
NV = 34
epine = lambda t: Vector((-58 + 116 * t, 9 * math.sin(t * 5.4), 72 + 8 * math.sin(t * 6.3 + .6)))
for i in range(NV):
    p, q = epine(i / NV), epine((i + 1) / NV)
    e = math.sin(math.pi * min(1, i / NV * 1.25 + .12)) if i / NV < .7 else 1.2 * (1 - i / NV)
    tube(k, "Os", p, q, 1.5 * max(.25, e), 1.1 * max(.25, e), 6)
    tube(k, "Os", p, p + Vector((0, 0, 4.4 * max(.2, e))), .5, .15, 4)
    if 3 < i < 24:
        L_ = 13 * math.sin(math.pi * (i - 2) / 24)
        for s in (-1, 1):
            chemin(k, "Os", [p, p + Vector((0, s * L_ * .75, -L_ * .3)), p + Vector((0, s * L_ * .85, -L_ * .9)), p + Vector((0, s * L_ * .35, -L_ * 1.35))], .5, 4)
h = epine(0)
with repere(k, h.x, h.y, h.z):
    tour(k, "Os", [(3.4, -2), (4.4, 0), (3.6, 3), (1.6, 4.6)], 9, (-3, 0, 0), 1.3, 1)
    prisme_y(k, "Os", [(-3, 1), (3, 1), (2.4, 3.4), (-2.4, 3.4)], -18, -4)
    prisme_y(k, "Os", [(-2.6, -4.6), (2.6, -4.6), (2.2, -3), (-2.2, -3)], -16, -4)
    for i in range(7):
        for s in (-1, 1):
            tube(k, "Os", (-16.6 + 1.7 * i, s * 2.4, 1), (-16.6 + 1.7 * i, s * 2.4, -1.4), .4, .05, 4)
            tube(k, "Os", (-15.6 + 1.7 * i, s * 2, -3), (-15.6 + 1.7 * i, s * 2, -.8), .35, .05, 4)
        sphere(k, "Sombre", (-6, (-1, 1)[i % 2] * 3.1, 3), 1.2, n=7, rangs=5) if i < 2 else None
for s in (-1, 1):   # nageoires
    p = epine(.24)
    for j in range(5):
        chemin(k, "Os", [p + Vector((0, s * 7, -8)), p + Vector((6 + 2.4 * j, s * (16 - j), -12)), p + Vector((12 + 3 * j, s * (22 - 2 * j), -15))], .5, 4)
for t in (.12, .4, .7):
    p = epine(t)
    tube(k, "Fer", p, (p.x, p.y, 130), .25, None, 4, False)

# --- forge, horlogerie, métiers --------------------------------------------------------------------------------------
k = meuble("forge")         # foyer maçonné à hotte, 22 de large, dos en y = 0
boite(k, "Pierre", (0, -5, 2.6), (22, 10, 5.2))
boite(k, "Sombre", (0, -5, 5.4), (18, 7.6, .5))
for i in range(22):
    sphere(k, ("Feu", "Sombre")[i % 3 == 0], (rng.uniform(-6, 6), rng.uniform(-7.6, -2.6), 5.8), rng.uniform(.5, 1), n=5, rangs=3)
for s in (-1, 1):
    boite(k, "Pierre", (s * 10, -5, 10), (2, 10, 10))
tour(k, "Pierre", [(15.6, 15), (15.6, 17), (6, 34), (5, 46)], 4, (0, -5.4, 0), 1, .66, lisse=False)
boite(k, "Fer", (0, -10.2, 16), (23, .6, 1.4))
tour(k, "Bois", [(3, 0), (3.4, 1.4), (3, 3)], 10, (16, -5, 3), 1, 1.4)       # soufflet
tube(k, "Fer", (13, -5, 5), (9, -5, 6), .6, .4, 6)
k.lumiere((0, -9, 9), (255, 140, 60), 50, 2.4)
k.col((0, -5, 8), (22, 10, 16))
k.col((16, -5, 3), (7, 9, 6))
k = meuble("enclume")
tour(k, "Bois", [(2.2, 0), (2, 2.4)], 10)
boite(k, "Fer", (0, 0, 2.7), (2.6, 1.8, .6))
boite(k, "Fer", (0, 0, 3.3), (1.4, 1.1, .8))
boite(k, "Fer", (.3, 0, 4.1), (4, 1.6, 1))
tube(k, "Fer", (-1.7, 0, 4.2), (-4, 0, 4.5), .7, .08, 7)
boite(k, "Fer", (1, .2, 5.1), (1.8, .9, .9), .5)
tube(k, "Bois", (1, .2, 5.1), (.2, -3, 5), .18, None, 6)
tour(k, "Bois", [(1.6, 0), (1.9, 2.8), (1.7, 2.8), (1.5, 1.8)], 10, (6, 2, 0))
for i in range(4):
    tube(k, "Acier", (6 + .4 * i - .6, 2, .6), (6.6 + .7 * i - 1, 2.6, 6 + .5 * i), .15, .3, 4)
k.col((0, 0, 2.3), (5, 4, 4.6))
k = meuble("etabli")         # établi et panneau d'outils, dos y = 0
with repere(k, 0, -4, 0):
    table(k, 24, 7, 3.6, "BoisClair")
boite(k, "Bois", (0, -.4, 9), (24, .6, 9))
for u in (-12, -6, 0, 6, 12):                    # dos menuisé : montants, traverses, écharpes et étoiles de fer
    boite(k, "Bois", (u, .15, 7), (.9, .8, 13.4))
for z in (4.8, 9, 13.4):
    boite(k, "Bois", (0, .15, z), (24.6, .7, .9))
for u in (-9, -3, 3, 9):
    for z in (6.9, 11.2):
        etoile(k, "Acier", u, 0, z, 1.5, 0, .35)
for i in range(11):
    x = -10.6 + 2.1 * i
    if i % 3 == 0:
        boite(k, "Acier", (x, -.9, 10.6), (1.6, .5, .8))
        tube(k, "BoisClair", (x, -.9, 10.4), (x, -.9, 7), .17, None, 5)
    elif i % 3 == 1:
        prisme(k, "Acier", [(x - .7, 7), (x + .7, 7.6), (x + .5, 12), (x - .5, 12)], -.9, -.8)
    else:
        anneau(k, "Acier", (x, -.9, 10), .9, .18, 10, 4, "y")
boite(k, "Acier", (8.6, -6, 4.2), (2.4, 1.6, 1.2))
boite(k, "BoisClair", (-4, -4, 3.9), (8, 2, .5), .2)
for i in range(6):
    anneau(k, "Acier", (-9 + 1.4 * i, -3, 3.8), .6, .2, 8, 4)
k.col((0, -3.8, 2.3), (24, 7.4, 4.6))


def roue(k, m, c, R, ep, dents, axe="y", rayons=6):
    with repere(k, *c, m=Matrix.Translation(c) @ (Matrix.Identity(4) if axe == "y" else Matrix.Rotation(math.pi / 2, 4, "Z") if axe == "x" else Matrix.Rotation(math.pi / 2, 4, "X"))):
        n = dents
        for i in range(n):
            a, b = i * math.tau / n, (i + 1) * math.tau / n
            p = lambda r, t: (r * math.cos(t), r * math.sin(t))
            prisme(k, m, [p(R * .8, a), p(R * .94, a), p(R * .94, b), p(R * .8, b)], -ep / 2, ep / 2)
            g_ = (b - a)
            prisme(k, m, [p(R * .93, a + g_ * .15), p(R * 1.05, a + g_ * .28), p(R * 1.05, a + g_ * .52), p(R * .93, a + g_ * .65)], -ep / 2, ep / 2)
        for i in range(rayons):
            a = i * math.tau / rayons
            tube(k, m, (0, 0, 0), (R * .84 * math.cos(a), 0, R * .84 * math.sin(a)), R * .06, None, 6, False)
        tube(k, m, (0, -ep * .8, 0), (0, ep * .8, 0), R * .16, None, 10)


k = meuble("horloge_geante", "decor")     # horloge astronomique double face, 60 de haut
for s in (-1, 1):
    boite(k, "Bois", (s * 14, 0, 26), (4, 8, 52))
    boite(k, "Bois", (s * 14, 0, 2), (7, 12, 4))
    pinacle(k, "Bois", s * 14, 0, 52, 4, 14)
boite(k, "Bois", (0, 0, 52), (34, 9, 3))
prisme(k, "Bois", [(-16, 53.5), (16, 53.5), (0, 66)], -3.4, 3.4)
fleuron(k, "Or", 0, 0, 64, 10)
for s in (-1, 1):
    disque(k, "Nuit", (0, s * 3.2, 38), 12, 32, (0, s, 0))
    anneau(k, "Or", (0, s * 3.3, 38), 12, 1, 32, 6, "y")
    anneau(k, "Or", (0, s * 3.4, 38), 8, .3, 32, 4, "y")
    for i in range(12):
        a = i * math.tau / 12
        with repere(k, 10 * math.cos(a), s * 3.5, 38 + 10 * math.sin(a)):
            boite(k, "Or", (0, 0, 0), (1, .4, 1) if i % 3 else (1.8, .5, 1.8))
    tube(k, "Or", (0, s * 3.8, 38), (0, s * 3.8, 47), .5, .15, 4)
    tube(k, "Or", (0, s * 3.8, 38), (s * -5.4, s * 3.8, 35), .6, .2, 4)
roue(k, "Bronze", (-5, 0, 18), 7, 1.4, 20)
roue(k, "Or", (5.6, .2, 22), 4.6, 1.4, 14)
roue(k, "Bronze", (5, 0, 11), 5, 1.4, 16)
tube(k, "Or", (0, -2.4, 30), (4, -2.4, 9), .3, None, 5)
tour(k, "Or", [(0, -1), (2.4, -.4), (2.4, .4), (0, 1)], 16, (4, -2.4, 8))
k.col((0, 0, 26), (36, 9, 52))
k = meuble("engrenages_muraux", "decor")     # composition murale 30 × 24, dos y = 0, centrée
for x, z, R, m, d in ((-8, 0, 8, "Bronze", 22), (5.4, 5.4, 6.4, "Or", 18), (6, -7.4, 5.4, "Acier", 16), (-12, 10, 4, "Acier", 12), (13.6, -1, 3.4, "Bronze", 10)):
    roue(k, m, (x, -1.3, z), R, 1.1, d)
k = meuble("metier_tisser")
for x in (-6, 6):
    for y in (-5, 5):
        boite(k, "BoisClair", (x, y, 6), (1, 1, 12))
    boite(k, "BoisClair", (x, 0, 11.6), (1, 11, .9))
    boite(k, "BoisClair", (x, 0, 3.4), (1, 11, .9))
for y, z in ((-5, 3.6), (5, 3.6), (0, 11), (5, 9)):
    tube(k, "BoisClair", (-6, y, z), (6, y, z), .5, None, 8)
face(k, "TissuRouge", [(-5, -5, 4.2), (5, -5, 4.2), (5, 1, 4.6), (-5, 1, 4.6)], (0, 0, 1))
face(k, "TissuRouge", [(-5, -5.5, 3.6), (5, -5.5, 3.6), (5, -5.5, 1), (-5, -5.5, 1)], (0, -1, 0))
for i in range(22):
    x = -4.8 + 9.6 * i / 21
    tube(k, "Papier", (x, 1, 4.6), (x, 5, 9), .06, None, 3, False)
    if i % 3 == 0:
        boite(k, "TissuOcre", (x, -2, 4.5), (.4, 5.6, .1))
boite(k, "Bois", (0, 1.4, 6), (11, .5, 3))
boite(k, "Bois", (0, -8, 2), (8, 2.4, .5))
for s in (-1, 1):
    boite(k, "Bois", (s * 3.4, -8, .9), (.5, 2, 1.8))
k.col((0, 0, 6), (13, 11, 12))
k = meuble("tour_potier")
tour(k, "Bois", [(3.4, 0), (3.4, .7), (.5, .9), (.5, 3), (2.2, 3.1), (2.2, 3.5)], 14)
tour(k, "LivreOcre", [(1, 3.5), (1.7, 4.4), (1.8, 5.2), (1, 6.2), (1.3, 6.8), (1, 6.8), (.8, 6.2)], 14)
boite(k, "Bois", (0, 4, 1.9), (4.6, 2, .5))
for i in range(7):
    x, y = 7 + 2.6 * (i % 3), -3 + 2.8 * (i // 3)
    e = .8 + .2 * (i % 2)
    tour(k, "LivreOcre", [(.6 * e, 0), (1.2 * e, 1.2 * e), (.9 * e, 2.4 * e), (.5 * e, 3 * e), (.75 * e, 3.5 * e)], 10, (x, y, 0))
k.col((0, 0, 2), (7, 7, 4))
k.col((9.6, 0, 1.4), (8, 8, 2.8))

# --- vie quotidienne -------------------------------------------------------------------------------------------------
k = meuble("cheminee", "decor")       # cheminée monumentale, 40 × 44, dos y = 0
for s in (-1, 1):
    boite(k, "Pierre", (s * 15, -5, 9), (6, 10, 18))
    boite(k, "Moulure", (s * 15, -5.4, 1), (7.4, 11.6, 2))
    boite(k, "Moulure", (s * 15, -5.4, 18), (7.4, 11.6, 2))
    with repere(k, s * 15, -10.6, 0):
        tour(k, "Moulure", [(1.6, 2), (1.2, 3), (1.5, 9), (1.2, 15), (2, 17)], 10)
boite(k, "Moulure", (0, -5.6, 20.4), (40, 12.4, 2.8))
boite(k, "Sombre", (0, -.6, 9), (24, 1, 18))
prisme(k, "Pierre", [(-17, 21.8), (17, 21.8), (12, 40), (-12, 40)], -9, -.05)
boite(k, "Moulure", (0, -4.6, 41), (27, 10, 2))
medaillon_peint(k, 0, -9, 30, 6, -1, 2)
for s in (-1, 1):
    medaillon_peint(k, s * 9.6, -9, 27, 2.6, -1, 0)
boite(k, "Sombre", (0, -5, .4), (24, 9, .8))
for i, (x, z, r) in enumerate(((-4, 1.8, .1), (4, 1.8, -.12), (0, 3.4, .05))):
    with repere(k, x, -5, z, math.degrees(r)):
        tube(k, "Bois", (-6, 0, 0), (6, 0, 0), 1, None, 8)
for i in range(9):
    x = -7 + 1.8 * i
    tour(k, "Feu", [(1.1, 1), (1.4, 2.6), (.6, 5), (0, 6.6 + 2 * (i % 3))], 6, (x, -5 + (i % 2), 0))
for s in (-1, 1):
    tube(k, "Or", (s * 8.6, -10, 0), (s * 8.6, -10, 5), .4, None, 6)
    sphere(k, "Or", (s * 8.6, -10, 5.6), .9, n=8, rangs=5)
k.lumiere((0, -10, 9), (255, 150, 70), 60, 2.6)
k.col((0, -5, 21), (38, 10, 42))
k = meuble("buffet")        # dressoir garni 20 × 18
boite(k, "Bois", (0, -2.4, 3), (20, 4.8, 6))
boite(k, "Bois", (0, -.4, 11), (20, .8, 12))
for i in range(4):
    boite(k, "BoisClair", (-7.4 + 4.95 * i, -4.9, 3), (4.2, .4, 4.6))
    sphere(k, "Or", (-6 + 4.95 * i, -5.2, 3), .3, n=6, rangs=4)
for z in (9.6, 13):
    boite(k, "Bois", (0, -1.4, z), (19.4, 2.6, .4))
    for i in range(7):
        x = -8.4 + 2.8 * i
        if i % 2:
            disque(k, "Or", (x, -1, z + 1.5), 1.2, 12, (0, -1, .12))
        else:
            tour(k, "Bronze", [(.5, .2), (.7, 1), (.4, 1.8), (.5, 2.2)], 8, (x, -1.6, z))
for x in (-6, 0, 6):
    tour(k, "Bronze", [(.8, 6), (1.2, 7), (.5, 8), (.6, 8.6)], 9, (x, -2.6, 0))
boite(k, "Bois", (0, -1.2, 17.4), (21, 3.2, 1))
k.col((0, -2.4, 6), (20, 5, 12))
k = meuble("table_banquet")
table(k, 32, 7, 3.4)
boite(k, "TissuRouge", (0, 0, 3.45), (30, 2.6, .1))
for s in (-1, 1):
    boite(k, "Bois", (0, s * 5.6, 1.8), (30, 2, .4))
    for x in (-13, 0, 13):
        boite(k, "Bois", (x, s * 5.6, .8), (.8, 1.6, 1.6))
    for i in range(7):
        x = -13 + 4.3 * i
        tour(k, "Bronze", [(1, 3.4), (1.1, 3.6), (.9, 3.55)], 10, (x, s * 2.4, 0))
        tour(k, "Bronze", [(.3, 3.4), (.4, 4.2)], 7, (x + 1.5, s * 1.9, 0))
for x in (-9, 9):
    lampe_table(k, x, 0, 3.5)
tour(k, "Bronze", [(1, 3.5), (2, 4.2), (2.2, 4.8)], 12)
for i in range(7):
    sphere(k, ("TissuRouge", "TissuOcre")[i % 2], (1.1 * math.cos(i), 1.1 * math.sin(i), 5 + .1 * i), .6, n=7, rangs=5)
k.col((0, 0, 1.8), (32, 13, 3.6))
k = meuble("lit_copiste")       # lit clos de copiste et coffre
boite(k, "Bois", (0, 0, 1), (4.6, 8, 1.4))
boite(k, "Papier", (0, 0, 2), (4.2, 7.6, .7))
boite(k, "TissuBleu", (0, -1, 2.5), (4.5, 5.6, .4))
boite(k, "Papier", (0, 3, 2.7), (3, 1.4, .6))
for x in (-2.3, 2.3):
    for y in (-4, 4):
        boite(k, "Bois", (x, y, 4.4), (.4, .4, 8.8))
boite(k, "Bois", (0, 4, 4), (4.6, .4, 5))
boite(k, "TissuBleu", (0, 0, 8.7), (5, 8.6, .4))
boite(k, "Bois", (0, -6.2, 1.1), (4, 2.2, 2.2))
boite(k, "Or", (0, -7.35, 1.4), (.7, .2, .9))
k.col((0, 0, 1.3), (4.8, 8.2, 2.6))
k.col((0, -6.2, 1.1), (4, 2.2, 2.2))
k = meuble("chariot_livres")
for z in (1.6, 4.6):
    boite(k, "Bois", (0, 0, z), (7, 3, .3))
for x in (-3.4, 3.4):
    boite(k, "Bois", (x, 0, 3.6), (.3, 3, 5.4))
    for y in (-1.3, 1.3):
        tube(k, "Fer", (x, y - .15, .7), (x, y + .15, .7), .7, None, 10)
for z in (1.8, 4.8):
    for s in (-1, 1):
        livres(k, ("LivreRouge", "LivreCreme"), -3.1, 3.1, s * 1.4, z, 2.2, 1.2, rng, s)
k.col((0, 0, 3), (7, 3, 6))
k = meuble("coffre")
boite(k, "Bois", (0, 0, 1.4), (6, 3.6, 2.8))
prisme_y(k, "Bois", [(-1.8, 2.8), (1.8, 2.8), (1.5, 4), (0, 4.6), (-1.5, 4)], -3, 3)
for x in (-2.4, 0, 2.4):
    boite(k, "Or", (x, 0, 1.45), (.5, 3.8, 2.9))
    prisme_y(k, "Or", [(-1.9, 2.8), (1.9, 2.8), (1.6, 4.1), (0, 4.75), (-1.6, 4.1)], x - .25, x + .25)
boite(k, "Or", (0, -1.95, 2.6), (1.2, .3, 1.4))
k.col((0, 0, 2.2), (6, 3.8, 4.4))
k = meuble("caisses")
for x, y, z, w, r in ((-2.6, 0, 0, 5, .1), (3.4, .6, 0, 4.4, -.2), (-1.6, .2, 5, 4, .4), (3, -4.6, 0, 3.6, .3)):
    boite(k, "BoisClair", (x, y, z + w / 2), (w, w, w), r)
    for t in (.08, .92):
        boite(k, "Bois", (x, y, z + w * t), (w + .3, w + .3, .5), r)
for i in range(6):
    tube(k, "Papier", (2 + .5 * i, .4 + .2 * i, 4.4), (1.6 + .7 * i, .2 + .2 * i, 7 + .3 * i), .35, None, 6)
k.col((0, -.6, 3), (11, 7, 6))


# =====================================================================================================================
# Implantation
# =====================================================================================================================
DIRS = (0, 90, 180, 270)      # nord, ouest, sud, est


def d_(rot):
    a = math.radians(rot)
    return (round(-math.sin(a), 9), round(math.cos(a), 9)), (round(math.cos(a), 9), round(math.sin(a), 9))


VOISINS = dict(histoire=("cartes", "nature"), magie=("cartes", "metiers"), cartes=("histoire", "nature"), nature=("histoire", "magie"), metiers=("histoire", "cartes"))
_poser = B.poser


def _poser_varie(nom, x, y, z=0.0, rot=0.0, echelle=1.0):
    """Un rayonnage sur trois vient d'un quartier voisin : les teintes se mêlent le long des murs."""
    q = nom.split("_")
    if q[0] == "rayon" and q[1] in ("mural", "large", "haut"):
        n = int(abs(x) * 7 + abs(y) * 13 + z * 3 + (x > 0) * 5) // 11
        if n % 3 == 0:
            nom = "_".join(q[:2] + [VOISINS[q[2]][n // 3 % 2]])
    _poser(nom, x, y, z, rot, echelle)


B.poser = _poser_varie


def contre(nom, cx, cy, rot, d, u=0, z=0, e=1, tourne=0):
    """Pose à la distance d du centre dans la direction rot, décalé de u le long du mur."""
    n, t = d_(rot)
    B.poser(nom, cx + n[0] * d + t[0] * u, cy + n[1] * d + t[1] * u, SOL + z, rot + tourne, e)


def genre(i, j):
    if not (0 <= i <= 8 and 0 <= j <= 8):
        return "dehors"
    if i == 4 or j == 4:
        return "nef"
    if i in LARGES and j in LARGES:
        return "jardin"
    if i in LARGES or j in LARGES:
        return "cour" if (j if i in LARGES else i) in (3, 5) else "galerie"
    return "pavillon"


VOISIN = {0: (0, 1), 90: (-1, 0), 180: (0, -1), 270: (1, 0)}


def quartier(i, j):
    """Thème par quartier de la cité."""
    if i <= 2:
        return "histoire" if j <= 2 else "cartes" if j <= 5 else "magie"
    if i >= 6:
        return "nature" if j <= 2 else "metiers" if j <= 5 else "histoire"
    return "cartes" if j <= 2 else "histoire" if j <= 5 else "magie"


hasard = random.Random("implantation")
OEUVRES = ("tableau_montagnes", "tableau_navire", "bas_relief_savoirs")
PORTRAITS = ("portrait_1", "portrait_2", "portrait_3")
STATUES = ("statue_lectrice", "statue_mage", "statue_roi", "statue_astronome")
tirage = {}


def au_tour(liste):
    """Fait défiler une liste : évite deux œuvres identiques côte à côte."""
    n = tirage[liste] = tirage.get(liste, -1) + 1
    return liste[n % len(liste)]


CENTRE_MUR = {q: "cheminee" for q in ((3, 8), (5, 8), (3, 0), (5, 0), (0, 0), (8, 8), (8, 0))}
CENTRE_MUR[(8, 3)] = "forge"


def murs_piece(cx, cy, i, j, demi_x, demi_y, th, rayons=DIRS):
    """Murs, vitraux et rayonnages du rez-de-chaussée et de la galerie d'un pavillon ou d'une galerie."""
    ray, large = "rayon_mural_" + th, "rayon_large_" + th
    for r in DIRS:
        d, L = (demi_y, demi_x) if r in (0, 180) else (demi_x, demi_y)
        v = genre(i + VOISIN[r][0], j + VOISIN[r][1])
        f = d - 4
        if v in ("pavillon", "galerie", "nef"):
            if v == "nef" or r in (0, 270):
                contre("mur_porte", cx, cy, r, d)
            bas, haut = (-70, 70), (-46, 46)
        else:
            n = round(L * 2 / 120)
            for q in range(n):
                u = -L + 60 + 120 * q
                porte = v in ("jardin", "cour") and q == (1 if n == 3 else 0)
                contre("mur_verriere_porte" if porte else "mur_verriere", cx, cy, r, d, u)
                contre("vitrail_" + th, cx, cy, r, d, u)
                if v == "dehors" or v == "cour":
                    pass
                contre("rayon_appui", cx, cy, r, f, u, GAL)
            if n == 2:
                bas = (-2, 58) if v == "cour" else (-60, 60)
                haut = (0,)
                if v == "cour":
                    contre("niche_statue", cx, cy, r, f, -94)
                    contre("niche_statue", cx, cy, r, f, 94)
            else:
                bas = (-136, -56, 56, 136) if v == "jardin" or v == "cour" else (-120, -40, 40, 120)
                haut = (-60, 60)
            for s in (-1, 1):
                contre(au_tour(PORTRAITS), cx, cy, r, f, s * (L - 18), GAL + 24)
        if r in rayons:
            for u in bas:
                contre(ray if v == "cour" else large, cx, cy, r, f, u)
            if v == "dehors" and len(bas) == 2:
                contre(CENTRE_MUR.get((i, j), ray), cx, cy, r, f, 0)
        if d == 180:     # mur de bout d'une galerie : pas de tribune devant, on l'orne en hauteur
            for s in (-1, 1):
                contre("tapisserie_" + th, cx, cy, r, f, s * 52, 96)
            contre(au_tour(OEUVRES), cx, cy, r, f, 0, 70, 1.5)
        else:
            for u in haut:
                contre(ray if u in (0, -60, 60) else large, cx, cy, r, f, u, GAL, 1.15)


# --- pavillons : 36 salles --------------------------------------------------------------------------------------------
Q4 = [(sx, sy) for sx in (-1, 1) for sy in (-1, 1)]


def rayons(th, rangs=(28, 46), x=48):
    return [("rayon_haut_" + th, sx * x, sy * y, 0, 0) for sx, sy in Q4 for y in rangs]


BAS = dict(histoire="histoire", cartes="cartes", nature="nature", magie="cartes", metiers="histoire")


def rayons_bas(th, rangs=(26, 40, 54), x=46):
    return [("rayon_bas_" + th, sx * x, sy * y, 0, 0) for sx, sy in Q4 for y in rangs]


def quatre(nom, x, y, rot=0, tourne=False):
    return [(nom, sx * x, sy * y, (rot if sy > 0 else rot + 180) if tourne else rot, 0) for sx, sy in Q4]


def en_rond(nom, R, n, phase=0, regard=90):
    """n pièces en cercle ; regard = 90 : tournées vers l'extérieur, 270 : vers le centre."""
    return [(nom, R * math.cos(a), R * math.sin(a), math.degrees(a) + regard, 0) for a in (math.radians(phase + 360 * i / n) for i in range(n))]


SALLES = {
    # Sud-ouest : histoire
    (0, 0): ("Salle des Rois", "etoile" * 0, "rouge", "fleche", [("colosse", 0, 0, 0, 0)] + en_rond("statue_roi", 36, 6, 30) + quatre("table_lecture", 52, 54) + quatre("vitrine_couronne", 52, 30)),
    (2, 0): ("Salle des Chroniques", "", "rouge", "pyramide", [("tapis_rouge", 0, 0, 0, 0), ("table_ronde", 0, 0, 0, .3)] + rayons("histoire")),
    (0, 2): ("Armurerie des Héros", "", "rouge", "pyramide", [("vitrine_couronne", 0, 0, 0, 0), ("tapis_rouge", 0, 0, 0, 0)] + en_rond("armure", 26, 8, 22) + quatre("vitrine_couronne", 40, 48) + quatre("armure", 58, 40) + quatre("armure", 58, 56) + quatre("armure", 26, 54)),
    (2, 2): ("Salle du Plan-relief", "", "rouge", "dome", [("maquette_cite", 0, 0, 0, 0)] + quatre("banc", 30, 0.1, 90)[:0] + [("banc", 26, 0, 90, 0), ("banc", -26, 0, 270, 0)] + rayons_bas("histoire", (34, 50))),
    # Sud-est : nature et alchimie
    (6, 0): ("Laboratoire d'Alchimie", "", "rouge", "pyramide", [("chaudron", 0, 0, 0, 0), ("tapis_bleu", 0, 0, 0, 0)] + quatre("table_alchimie", 46, 28) + quatre("table_alchimie", 46, 50) + [("bassin_cristaux", 0, 34, 0, 0), ("bassin_cristaux", 0, -34, 0, 0)]),
    (8, 0): ("Herbarium", "", "rouge", "fleche", [("fontaine", 0, 0, 0, 0)] + quatre("bac_plantes", 46, 24) + quatre("bac_plantes", 46, 38) + quatre("bac_plantes", 46, 52) + quatre("vasque", 24, 30)),
    (6, 2): ("Apothicairerie", "", "rouge", "dome", [("comptoir", 0, -12, 0, 0), ("comptoir", 0, 12, 180, 0), ("fichier", 0, 5, 0, 0), ("fichier", 0, -5, 180, 0)] + quatre("table_alchimie", 48, 30) + quatre("bac_plantes", 48, 50)),
    (8, 2): ("Salle du Léviathan", "", "rouge", "pyramide", [("squelette_leviathan", 0, 0, 45, 0), ("parterre", 0, 0, 0, 0)] + rayons_bas("nature", (30, 46)) + [("banc", 0, 22, 0, 0), ("banc", 0, -22, 180, 0)]),
    # Nord-ouest : magie
    (0, 6): ("Grotte des Cristaux", "etoile", "nuit", "pyramide", [("bassin_cristaux", 0, 0, 0, 0)] + en_rond("bassin_cristaux", 36, 4, 45) + quatre("table_alchimie", 48, 54) + [("lutrin_flottant", x, y, 0, 0) for x, y in ((54, 8), (54, -8), (-54, 8), (-54, -8))]),
    (2, 6): ("Salle de Divination", "etoile", "nuit", "dome", [("tapis_bleu", 0, 0, 0, 0), ("boule_divination", 0, 0, 0, .3)] + quatre("boule_divination", 48, 30) + quatre("boule_divination", 48, 52)),
    (0, 8): ("Salle du Cercle", "etoile", "nuit", "fleche", [("cercle_runique", 0, 0, 0, 0)] + quatre("statue_mage", 42, 42) + quatre("rayon_bas_cartes", 56, 56)),
    (2, 8): ("Salle des Grimoires flottants", "etoile", "nuit", "pyramide", [("tapis_bleu", 0, 0, 0, 0), ("lutrin_flottant", 0, 0, 0, .3)] + en_rond("lutrin_flottant", 15, 8) + rayons("magie", (36, 52))),
    # Nord-est : écriture
    (6, 6): ("Papeterie et Séchoir", "", "rouge", "dome", [("statue_lectrice", 0, 0, 0, 0), ("tapis_rouge", 0, 0, 0, 0), ("table_reliure", 0, 14, 0, 0), ("table_reliure", 0, -14, 180, 0)] + quatre("sechoir", 46, 26) + quatre("sechoir", 46, 40) + quatre("sechoir", 46, 54)),
    (8, 6): ("Imprimerie", "", "rouge", "pyramide", [("presse_imprimerie", 0, 4, 0, 0)] + quatre("presse_imprimerie", 36, 40, 0, True) + quatre("table_reliure", 60, 28, 90) + quatre("caisses", 58, 56)),
    (6, 8): ("Atelier de Reliure", "", "rouge", "pyramide", [("presse_relier", 0, 0, 0, 0)] + quatre("presse_relier", 30, 28) + quatre("table_reliure", 52, 28) + quatre("table_reliure", 46, 50) + [("sechoir", 0, 30, 0, 0), ("sechoir", 0, -30, 0, 0)]),
    (8, 8): ("Grand Scriptorium", "", "rouge", "fleche", [("statue_lectrice", 0, 0, 0, 0)] + [("pupitre", x, y, 0, 0) for x in (-60, -38, 38, 60) for y in (-56, -42, -28, -14, 0, 14, 28, 42, 56)] + [("pupitre", x, y, 0, 0) for x in (-14, 14) for y in (-52, -38, 38, 52)][:0]),
    # Ouest : cartes et astronomie
    (0, 3): ("Salle des Cartes", "", "rouge", "pyramide", [("table_cartes", 0, 0, 0, 0), ("tapis_bleu", 0, 0, 0, 0)] + quatre("table_cartes", 46, 28) + quatre("table_cartes", 46, 50) + [("casier_cartes", 0, 30, 0, 0), ("casier_cartes", 0, -30, 180, 0)]),
    (2, 3): ("Salle du Globe", "", "rouge", "dome", [("globe_geant", 0, 0, 0, 0)] + en_rond("banc", 24, 4, 45, 270) + rayons_bas("cartes", (38, 52))),
    (0, 5): ("Observatoire", "etoile", "nuit", "dome", [("telescope_geant", 0, 0, 0, 0)] + quatre("table_cartes", 46, 40) + quatre("statue_astronome", 26, 40)),
    (2, 5): ("Planétaire", "etoile", "nuit", "dome", [("planetaire", 0, 0, 0, 0), ("tapis_bleu", 0, 0, 0, 0)] + en_rond("banc", 16, 4, 0, 90) + en_rond("banc", 34, 8, 22.5, 90) + quatre("rayon_bas_cartes", 52, 56)),
    # Est : métiers
    (6, 3): ("Horlogerie", "", "nuit", "dome", [("horloge_geante", 0, 0, 0, 0)] + quatre("etabli", 46, 36, 0, True) + quatre("vitrine_codex", 26, 34) + quatre("chariot_livres", 60, 54)),
    (8, 3): ("Grande Forge", "", "nuit", "pyramide", [("forge", 0, 0, 0, 0), ("forge", 0, 0, 180, 0)] + quatre("enclume", 22, 28) + quatre("etabli", 48, 30, 0, True) + quatre("caisses", 48, 52)),
    (6, 5): ("Atelier de Poterie et de Charpente", "", "nuit", "pyramide", [("vasque", 0, 0, 0, 0)] + quatre("tour_potier", 26, 26) + quatre("etabli", 50, 52, 0, True) + quatre("caisses", 56, 28)),
    (8, 5): ("Salle des Tisserands", "", "nuit", "dome", [("tapis_bleu", 0, 0, 0, 0), ("metier_tisser", 0, 0, 0, .3)] + quatre("metier_tisser", 34, 30) + quatre("metier_tisser", 54, 30) + quatre("metier_tisser", 44, 52)),
    # Sud : accueil
    (3, 0): ("Vestiaire et Salle des Gardes", "", "rouge", "pyramide", [("tapis_rouge", 0, 0, 0, 0), ("statue_roi", 0, 0, 0, 0)] + quatre("coffre", 40, 26) + quatre("coffre", 50, 26) + quatre("banc", 46, 36) + quatre("armure", 30, 54) + quatre("fichier", 52, 54)),
    (5, 0): ("Salon d'Attente", "", "rouge", "pyramide", [("fontaine", 0, 0, 0, 0)] + quatre("salon_fauteuils", 34, 32) + quatre("salon_fauteuils", 58, 32) + quatre("salon_fauteuils", 46, 52)),
    (3, 2): ("Salle des Registres", "", "rouge", "dome", [("table_ronde", 0, 0, 0, .3), ("tapis_bleu", 0, 0, 0, 0)] + quatre("fichier", 34, 24) + quatre("fichier", 54, 24) + quatre("table_lecture", 46, 40) + quatre("fichier", 44, 56)),
    (5, 2): ("Réfectoire", "", "rouge", "dome", [("buffet", 0, .2, 180, 0), ("buffet", 0, -.2, 0, 0), ("buffet", 0, 34, 0, 0), ("buffet", 0, -34, 180, 0)] + quatre("table_banquet", 44, 22) + quatre("table_banquet", 44, 38) + quatre("table_banquet", 44, 54)),
    # Nord : trésors et réserve
    (3, 6): ("Réserve interdite", "etoile", "nuit", "dome", [("lutrin_flottant", 0, 0, 0, 0), ("tapis_bleu", 0, 0, 0, 0)] + [("grille", sx * 48, sy * 20, 0, 0) for sx, sy in Q4] + [("rayon_enchaine", sx * 48, sy * 40, 0 if sy > 0 else 180, 0) for sx, sy in Q4] + [("rayon_enchaine", sx * 48, sy * 41, 180 if sy > 0 else 0, 0) for sx, sy in Q4] + quatre("coffre", 60, 28) + quatre("statue_mage", 26, 52)),
    (5, 6): ("Salle des Reliques", "", "nuit", "dome", [("vitrine_couronne", 0, 0, 0, 0), ("tapis_rouge", 0, 0, 0, 0)] + quatre("vitrine_codex", 34, 26) + quatre("vitrine_couronne", 50, 26) + quatre("vitrine_couronne", 34, 44) + quatre("coffre", 52, 44) + quatre("statue_astronome", 64, 30)),
    (3, 8): ("Salon des Lecteurs", "", "rouge", "pyramide", [("tapis_rouge", 0, 0, 0, 0), ("salon_fauteuils", 0, 8, 0, .4), ("salon_fauteuils", 0, -8, 180, .4)] + quatre("salon_fauteuils", 44, 28, 0, True) + quatre("salon_fauteuils", 44, 52, 0, True) + [("vasque", 28, 0, 0, 0), ("vasque", -28, 0, 0, 0)]),
    (5, 8): ("Salle du Conseil", "", "rouge", "pyramide", [("tapis_rouge", 0, 0, 0, 0), ("table_banquet", 0, 0, 0, .3)] + quatre("statue_roi", 40, 34) + quatre("vitrine_codex", 56, 30) + quatre("table_lecture", 50, 54)),
    # Cœur : salles d'étude aux quatre angles de la rotonde
    (3, 3): ("Étude du Couchant", "", "rouge", "fleche", [("statue_lectrice", 0, 0, 0, 0)] + quatre("box_etude", 30, 34, 0, True) + quatre("box_etude", 48, 34, 0, True) + quatre("table_ronde", 52, 56)),
    (5, 3): ("Étude du Levant", "", "rouge", "fleche", [("statue_astronome", 0, 0, 0, 0)] + quatre("box_etude", 30, 34, 0, True) + quatre("box_etude", 48, 34, 0, True) + quatre("table_ronde", 52, 56)),
    (3, 5): ("Étude des Brumes", "", "rouge", "fleche", [("statue_mage", 0, 0, 0, 0)] + quatre("table_lecture", 46, 28) + quatre("table_lecture", 46, 46)),
    (5, 5): ("Vestibule des Archives", "", "puits", "fleche", [("colosse", -34, 0, 270, 0), ("vitrine_codex", -34, 40, 0, 0), ("vitrine_codex", -34, -40, 0, 0), ("statue_mage", 6, 56, 0, 0), ("statue_mage", 54, 56, 0, 0), ("fichier", 62, 20, 270, 0), ("fichier", 62, 0, 270, 0), ("fichier", 62, -20, 270, 0)]),
}
ESCALIERS = {(0, 0), (2, 0), (6, 0), (8, 0), (2, 2), (6, 2), (0, 3), (8, 3), (0, 5), (8, 5), (2, 6), (6, 6), (0, 8), (8, 8), (3, 0), (5, 0), (3, 8), (5, 8), (3, 3), (5, 3), (3, 5), (0, 2), (8, 2)}
B.point("Bout de l'allée d'honneur", 0, -1900, 0)
B.point("Parvis sud, devant le portail", 0, -1312, SOL)
for q in range(5):
    y = -1392 - 120 * q
    B.poser("allee", 0, y, 0)
    for s in (-1, 1):
        B.poser(STATUES[q % 4], s * 86, y, 0, -90 * s, 1.5)
        B.poser("arbre", s * 122, y - 30, 0, 60 * q, 1.3)
        B.poser("arbre_fleuri", s * 122, y + 30, 0, 50 * q, 1.4)
        B.poser("torchere", s * 86, y + 48, .25, 0, 1.6)
        B.poser("banc", s * 86, y - 30, .25, -90 * s)
DONJONS = {(0, 0), (8, 0), (0, 8), (8, 8), (3, 0), (5, 0), (3, 8), (5, 8)}
for (i, j), (titre, voute_, sol_, toit_, garni) in sorted(SALLES.items()):
    cx, cy, th = CENTRES[i], CENTRES[j], quartier(i, j)
    haut_ = HDJ if (i, j) in DONJONS else 0
    B.poser("sol_pavillon_" + sol_, cx, cy, SOL)
    B.poser("voute_etoilee" if voute_ else "voute_pavillon", cx, cy, SOL + haut_)
    B.poser("toit_" + ("fleche" if haut_ else "pyramide" if toit_ == "fleche" and i != j and i + j != 8 else toit_), cx, cy, SOL + haut_)
    if haut_:       # donjon : trois tribunes superposées
        for e in (0, 1):
            B.poser("etage_donjon", cx, cy, SOL + GAL * e)
            B.poser("tribune_donjon", cx, cy, SOL + GAL * e)
            for r in (0, 180):
                contre("escalier", cx, cy, r, 76, -6, GAL * (e + 1))
        B.poser("tribune_pavillon_escalier", cx, cy, SOL + 2 * GAL)
        for r in DIRS:
            v = genre(i + VOISIN[r][0], j + VOISIN[r][1])
            plein = v == "galerie"
            contre("mur_donjon_plein" if plein else "mur_donjon", cx, cy, r, 120)
            for u in ((-70, 70) if plein else (0,)):
                contre("rayon_large_" + th, cx, cy, r, 116, u, 2 * GAL)
            if plein:
                contre("niche_statue", cx, cy, r, 116, 0, 2 * GAL)
            for u in ((-54, 54) if plein else (0,)):
                contre(("rayon_large_" if plein else "rayon_mural_") + th, cx, cy, r, 116, u, 3 * GAL, 1.15)
            if not plein:
                for u in (-60, 60):
                    contre("vitrail_" + th, cx, cy, r, 120, u, HDJ)
                    contre("rayon_appui", cx, cy, r, 116, u, 3 * GAL)
                for s in (-1, 1):
                    contre(au_tour(PORTRAITS), cx, cy, r, 116, s * 101, 3 * GAL + 24)
                    contre(au_tour(PORTRAITS), cx, cy, r, 116, s * 94, 2 * GAL + 24)
            for e in (2, 3):
                if r in (0, 180):
                    contre("lanterne", cx, cy, r, 97, 0, GAL * e - 3)
                contre(("table_ronde", "salon_fauteuils", "vitrine_codex", "chariot_livres")[(r // 90 + e) % 4], cx, cy, r, 94, 40, GAL * e)
        for sx, sy in Q4:
            for e in (2, 3):
                B.poser(("vasque", "statue_lectrice")[(sx * sy > 0) ^ (e == 3)], cx + sx * 98, cy + sy * 98, SOL + GAL * e, 0 if sy > 0 else 180)
        B.point(titre + " (deuxième tribune)", cx + 92, cy + 20, SOL + 2 * GAL)
        B.point(titre + " (troisième tribune)", cx + 92, cy + 20, SOL + 3 * GAL)
    esc = (i, j) in ESCALIERS
    if not haut_:
        B.poser("tribune_pavillon_escalier" if esc else "tribune_pavillon", cx, cy, SOL)
    if esc:
        for r in (0, 180):
            contre("escalier", cx, cy, r, 76, -6)
    murs_piece(cx, cy, i, j, 120, 120, th)
    for nom, x, y, r, z in garni:
        B.poser(nom, cx + x, cy + y, SOL + z, r)
    for n, (sx, sy) in enumerate(Q4):
        B.poser("lustre", cx + sx * 44, cy + sy * 44, SOL + haut_)
        if haut_ and n in (1, 2):
            B.poser("torchere", cx + sx * 88, cy + sy * 88, SOL + 2 * GAL)
        if n in (0, 3):
            B.poser(au_tour(STATUES), cx + sx * 97, cy + sy * 97, SOL, 0 if sy > 0 else 180)
        else:
            B.poser("vasque", cx + sx * 97, cy + sy * 97, SOL)
        B.poser("torchere", cx + sx * 70, cy + sy * 70, SOL) if not esc else B.poser("torchere", cx + sx * 88, cy + sy * 66, SOL)
        B.poser("salon_fauteuils" if n % 2 else "table_ronde", cx + sx * 94, cy + sy * 94, SOL + GAL)
        if sx == sy:
            B.poser("lanterne_neon", cx + sx * 97, cy + sy * 97, SOL + 47)
    for r in DIRS:     # vie de la galerie haute
        contre(("banc", "vitrine_codex", "chariot_livres", "banc")[(r // 90 + i + j) % 4], cx, cy, r, 92, 26 if r % 180 else 0, GAL, 1, 180 if (r // 90 + i + j) % 4 in (0, 3) else 90)
        contre("banc", cx, cy, r, 98, 56)
        if r in (0, 180):
            contre("lanterne_neon", cx, cy, r, 97, 0, 47)
    if titre == "Horlogerie":
        for r in DIRS:
            contre("engrenages_muraux", cx, cy, r, 76.6, 0, 122, .8)
    B.point(titre, cx + 18 if titre != "Vestibule des Archives" else cx - 60, cy + 18 if titre != "Vestibule des Archives" else cy, SOL)
    B.point(titre + " (galerie haute)", cx + 84, cy + 40, SOL + GAL)

# --- galeries : 16 longues salles -------------------------------------------------------------------------------------
GALERIES = {
    (1, 0): ("Galerie des Dynasties", "histoire", "statue_roi"), (0, 1): ("Galerie des Batailles", "histoire", "armure"),
    (1, 2): ("Galerie des Traités", "histoire", "vitrine_codex"), (2, 1): ("Galerie des Légendes", "histoire", "vitrine_couronne"),
    (7, 0): ("Galerie des Plantes", "nature", "vasque"), (8, 1): ("Galerie des Bêtes", "nature", "parterre"),
    (7, 2): ("Galerie des Remèdes", "nature", "table_alchimie"), (6, 1): ("Galerie des Saisons", "nature", "vasque"),
    (1, 6): ("Galerie des Sortilèges", "magie", "lutrin_flottant"), (0, 7): ("Galerie des Oracles", "magie", "boule_divination"),
    (1, 8): ("Galerie des Runes", "magie", "statue_mage"), (2, 7): ("Galerie des Songes", "magie", "bassin_cristaux"),
    (7, 6): ("Galerie des Poètes", "histoire", "statue_lectrice"), (6, 7): ("Cabinets d'Étude", "histoire", "box_etude"),
    (7, 8): ("Galerie des Copistes", "histoire", "pupitre"), (8, 7): ("Dortoir des Copistes", "histoire", "lit_copiste"),
}
for (i, j), (titre, th, theme_) in sorted(GALERIES.items()):
    cx, cy = CENTRES[i], CENTRES[j]
    ax = 90 if i in LARGES else 0      # rot de l'axe long : 0 = le long de Y
    n, t = d_(ax)
    P_ = lambda a, l: (cx + n[0] * a + t[0] * l, cy + n[1] * a + t[1] * l)
    murs_piece(cx, cy, i, j, 180 if ax else 120, 120 if ax else 180, th)
    for a in (-120, 0, 120):
        x, y = P_(a, 0)
        for nom in ("sol_galerie", "travee_galerie", "toit_galerie"):
            B.poser(nom, x, y, SOL, ax)
        for s in (-1, 1):
            r = ax - 90 * s
            u = a
            esc = a == 120 * s
            ux, uy = P_(a, s * 120)
            B.poser("tribune_escalier" if esc else "tribune", ux, uy, SOL, r)
            if esc:
                nn, tt = d_(r)
                B.poser("escalier", ux - nn[0] * 44 - tt[0] * 6, uy - nn[1] * 44 - tt[1] * 6, SOL, r)
            B.poser("lustre", *P_(a, s * 40), SOL)
            B.poser("lanterne_neon", *P_(a, s * 97), SOL + 47)
            B.poser(("table_ronde", "salon_fauteuils", "banc")[(a // 120 + 1 + (s > 0)) % 3], *P_(a + 6, s * 92), SOL + GAL, r + 180)
            if theme_ in ("lit_copiste", "box_etude"):
                for q in (-44, -26, -8, 10, 28, 46) if theme_ == "lit_copiste" else (-40, -20, 0, 20, 40):
                    for l_ in (34, 54):
                        if abs(a + q) < 166:
                            B.poser(theme_, *P_(a + q, s * l_), SOL, ax if l_ == 34 else ax + (0 if theme_ == "lit_copiste" else 0))
            elif a == 0:
                for q in (-34, -14, 14, 34):
                    B.poser("table_lecture", *P_(q, s * 46), SOL, ax + 0)
            else:
                for q in (-40, -20, 0, 20, 40):
                    if abs(a + q) < 166:
                        B.poser("rayon_haut_" + th, *P_(a + q, s * 44), SOL, ax)
        B.poser("tapis_long", x, y, SOL, ax)
    for a in (-60, 60):
        for s in (-1, 1):
            B.poser("pilier_galerie", *P_(a, s * 80), SOL, ax)
    for s in (-1, 1):
        for q in (-1, 1):
            B.poser("pilier_galerie", *P_(s * 173, q * 80), SOL, ax)
            B.poser("torchere", *P_(s * 166, q * 24), SOL)
        B.poser("pignon_galerie", *P_(s * 177, 0), SOL, ax)
    for a in (-90, -30, 30, 90):       # les pièces maîtresses jalonnent l'axe
        nom = theme_ if theme_ not in ("lit_copiste", "box_etude", "pupitre", "table_alchimie") else "statue_lectrice"
        B.poser(nom, *P_(a, 0), SOL + (.4 if nom not in STATUES else 0), ax if a > 0 else ax + 180, .85 if nom in ("boule_divination", "parterre", "bassin_cristaux") else 1)
    x, y = P_(60, 14)
    B.point(titre, x, y, SOL)
    B.point(titre + " (galerie haute, côté gauche)", *P_(30, -88), SOL + GAL)
    B.point(titre + " (galerie haute, côté droit)", *P_(30, 88), SOL + GAL)

# --- nefs -------------------------------------------------------------------------------------------------------------
NEFS = {180: ("Nef d'Entrée", "cartes"), 0: ("Nef des Grimoires", "magie"), 90: ("Nef des Cartes", "cartes"), 270: ("Nef des Métiers", "metiers")}
for r, (titre, th) in NEFS.items():
    n, t = d_(r)
    P_ = lambda d, u: (n[0] * d + t[0] * u, n[1] * d + t[1] * u)
    sud = r == 180
    for b in range(8):
        d = 1200 - 120 * b
        x, y = P_(d, 0)
        for nom in ("sol_nef", "travee_nef", "toit_bas_cote") + (("verriere_nef",) if sud else ("voute_nef", "toit_nef")):
            B.poser(nom, x, y, SOL, r)
        B.poser("tapis_long", x, y, SOL, r)
        if b % 2:
            B.poser("lustre_nef", x, y, SOL)
        for s in (-1, 1):
            cote = r - 90 * s          # le mur extérieur du bas-côté droit (u > 0) est à l'est quand r = 0
            B.poser("pilier_nef", *P_(d - 60, s * 60), SOL, r)
            B.poser("vitrail_" + ("cartes" if sud else th), *P_(d, s * 60), SOL + 128, cote)
            B.poser("mur_haut_nef", *P_(d, s * 180), SOL, cote)
            # deux étages de balcons, escaliers aux travées 2 et 4
            for e in (1, 2):
                trem = b == (2 if e == 1 else 4)
                bout = b == 0
                nom = "balcon_nef_tremie" if trem else ("balcon_nef_bout_" + ("g" if s > 0 else "d")) if bout else "balcon_nef"
                B.poser(nom, *P_(d, s * 180), SOL + GAL * (e - 1), cote)
                if trem:
                    nn, tt = d_(cote)
                    ex, ey = P_(d, s * 180)
                    B.poser("escalier", ex - nn[0] * 17 + tt[0] * 6, ey - nn[1] * 17 + tt[1] * 6, SOL + GAL * (e - 1), cote + 180)
            for e in range(3):
                for q in (-30, 30):
                    if q > 0:
                        B.poser("lanterne" if q > 0 and e < 2 else "lanterne_neon", *P_(d + q, s * 112), SOL + GAL * e + (47 if e < 2 else 46))
            for e in range(3):       # baies d'arcade garnies de livres, celle du milieu reste ouverte
                B.poser("rayon_arcades_" + ("a" if sud or (b + e) % 2 else "b"), *P_(d, s * 60), SOL + GAL * e, cote)
            # rayonnages en épi ou lieux de lecture
            motif = [("R", "R", "R"), ("R", "R", "R"), ("T", "S", "R"), ("V", "T", "S"), ("R", "R", "T"), ("R", "S", "R"), ("T", "R", "R"), ("S", "R", "S")][b]
            if sud and b < 2:
                motif = ("A", "T", "R")
            for e, m in enumerate(motif):
                z = SOL + GAL * e
                stair = (b == 2 and e == 0) or (b == 4 and e == 1) or (b == 2 and e == 1) or (b == 4 and e == 2)
                if m == "R":
                    for q in (-30, 30):
                        for u in ((98, 134) if not stair else (98,)):
                            B.poser("rayon_haut_" + th, *P_(d + q, s * u), z, r)
                elif m == "T":
                    for q in (-42, -14, 14, 42):
                        B.poser("table_lecture", *P_(d + q, s * 96), z, r)
                        if not stair:
                            B.poser("rayon_bas_" + BAS[th], *P_(d + q, s * 134), z, r)
                    B.poser("torchere", *P_(d + 56, s * 76), z)
                elif m == "S":
                    for q in (-32, 4, 40):
                        B.poser("salon_fauteuils", *P_(d + q, s * 94), z, cote)
                        B.poser(("statue_lectrice", "vasque", "statue_astronome")[(q + 32) // 36], *P_(d + q, s * 126), z, cote)
                elif m == "V":
                    B.poser("fontaine", *P_(d, s * 112), z)
                    for q in (-42, 42):
                        B.poser("vitrine_codex", *P_(d + q, s * 92), z, cote)
                        B.poser("vitrine_couronne", *P_(d + q, s * 112), z, cote)
                        B.poser("vitrine_couronne", *P_(d + q, s * 132), z, cote)
                elif m == "A":         # accueil : comptoirs des prêts
                    for q in (-32, 32):
                        B.poser("comptoir", *P_(d + q, s * 84), z, cote + 0)
                        B.poser("fichier", *P_(d + q - 9, s * 112), z, cote)
                        B.poser("fichier", *P_(d + q + 9, s * 112), z, cote)
                    for q in (-34, 0, 34):
                        B.poser("rayon_bas_" + BAS[th], *P_(d + q, s * 138), z, r)
        # l'allée centrale
        if not sud:
            piece = [("statue_lectrice",), ("table_lecture",), ("armillaire_geante",) if r == 90 else ("horloge_geante",) if r == 270 else ("cercle_runique",), ("table_lecture",), ("fontaine",), ("table_lecture",), ("globe_geant",) if r == 90 else ("maquette_cite",) if r == 270 else ("bassin_cristaux",), ("table_lecture",)][b][0]
            B.poser(piece, x, y, SOL + .3, r)
            if piece == "table_lecture":
                for s in (-1, 1):
                    for q in (-34, 34):
                        B.poser(piece, *P_(d + q, s * 24), SOL + .3, r + 90)
        elif b != 1:
            for s in (-1, 1):
                B.poser(("statue_lectrice", "statue_roi", "statue_mage", "statue_astronome")[b % 4], *P_(d + (0 if b else 14), s * 38), SOL, r - 90 * s)
                B.poser("vasque", *P_(d + 32, s * 40), SOL)
                B.poser("banc", *P_(d - 32, s * 40), SOL, r - 90 * s)
        B.point(f"{titre}, travée {b + 1}", *P_(d + 22, 30), SOL)
    for s in (-1, 1):      # neuvième travée, contre la rotonde
        B.poser("mur_haut_nef", *P_(240, s * 180), SOL, r - 90 * s)
        for e in range(3):
            B.poser("statue_mage" if e % 2 else "vasque", *P_(282, s * 100), SOL + GAL * e, r)
            B.poser("rayon_arcade", *P_(271, s * 60), SOL + GAL * e, r - 90 * s)
            if s > 0:
                B.poser("lanterne_neon", *P_(262, s * 120), SOL + GAL * e + (47 if e < 2 else 46))
            B.poser("salon_fauteuils", *P_(272, s * 140), SOL + GAL * e, r)
        B.poser("pilier_nef", *P_(1251, s * 60), SOL, r)
        for d, nom in ((292, "statue_lectrice"), (250, "statue_astronome")):
            B.poser(nom, *P_(d, s * 40), SOL, r - 90 * s)
        B.poser("torchere", *P_(271, s * 42), SOL)
    B.poser("raccord_rotonde", 0, 0, SOL, r + 180)
    if sud:
        B.poser("escalier_apparat", *P_(1070, 0), SOL, r + 180)
        B.point("Escalier d'apparat, passerelle", *P_(1050, 0), SOL + GAL)
    B.poser("facade_nef", *P_(1260, 0), SOL, r)
    B.poser("rosace", *P_(1260, 0), SOL + 156, r)
    B.poser("porche", *P_(1260, 0), SOL, r)
    B.poser("tapis_long", *P_(268, 0), SOL, r)
    for e in (0, 1):
        B.poser("balcon_entree", *P_(1260, 0), SOL + GAL * e, r)
        B.point(f"{titre}, tribune d'entrée, étage {e + 1}", *P_(1236, 0), SOL + GAL * (e + 1))
    for s in (-1, 1):
        B.poser("vitrail_" + ("cartes" if sud else th), *P_(1260, s * 122), SOL, r)
        contre("tapisserie_" + th, 0, 0, r, 1255, s * 40, 100, .9)
        for e in range(3):
            contre(au_tour(STATUES), 0, 0, r, 1240, s * 158, GAL * e, 1, 0)
            contre("rayon_mural_" + th, 0, 0, r, 1256, s * 122, 0) if e == 0 else None
        # murs latéraux : rayonnages des trois étages
        cote = r - 90 * s
        nn, tt = d_(cote)
        sens = tt[0] * n[0] + tt[1] * n[1]       # u local -> d
        M = lambda nom, d, z=0, e=1: B.poser(nom, *(P_(d, s * 176)), SOL + z, cote, e)
        ray = "rayon_mural_" + th
        for c in (1140, 540, 300):
            for q in (-70, 70):
                M(ray.replace("mural", "large"), c + q)
            for q in (-40, 40):
                M(ray.replace("mural", "large"), c + q, GAL)
        for q in (-35, 35):
            M(ray, 840 + q)
        for q in (-40, 0, 40):
            M(ray, 720 + q)
        for d in (900, 780):
            M(ray, d, GAL)
        M("rayon_appui", 840, GAL)
        for d in (1005, 675):
            M(au_tour(PORTRAITS), d, GAL + 24)
        for b in range(9):
            d = 1200 - 120 * b
            for q in (-36, 36):
                if b != 4 and (b < 8 or q > 0):
                    M(ray, d + q, 2 * GAL)
        # murs vers les cours
        for b, d in ((2, 960), (3, 840), (4, 720)):
            B.poser("mur_verriere_porte" if b == 3 else "mur_verriere", *P_(d, s * 180), SOL, cote)
            B.poser("vitrail_" + th, *P_(d, s * 180), SOL, cote)
        B.point(f"{titre}, premier balcon {'droit' if s > 0 else 'gauche'}", *P_(824, s * 70), SOL + GAL)
        B.point(f"{titre}, second balcon {'droit' if s > 0 else 'gauche'}", *P_(824, s * 70), SOL + 2 * GAL)

# --- rotonde ----------------------------------------------------------------------------------------------------------
B.poser("sol_rotonde", 0, 0, SOL)
RAYONS_ROTONDE = ("histoire", "nature", "metiers", "cartes", "magie")
for n in range(12):
    r = 30 * n - 90
    axe = n % 3 == 0
    th = RAYONS_ROTONDE[(n * 2) % 5]
    contre("rotonde_nef" if axe else "rotonde_livres", 0, 0, r, AP)
    contre("rotonde_tambour_fresque" if axe else "rotonde_tambour", 0, 0, r, AP)
    if not axe:
        contre("vitrail_" + ("histoire", "cartes", "nature", "magie")[n % 4], 0, 0, r, AP, 0, 214)
    B.poser("rotonde_pilier", 250 * math.cos(math.radians(30 * n + 15)), 250 * math.sin(math.radians(30 * n + 15)), SOL, r + 15)
    B.poser("coupole_vitrail", 0, 0, SOL, 30 * n + 90)
    q_ = math.radians(30 * n + 15)      # entre les tables : vitrines et vases, en rayon
    B.poser("vitrine_couronne" if n % 2 else "vasque", 184 * math.cos(q_), 184 * math.sin(q_), SOL, r + 15)
    for e in range(1, 5):
        contre("anneau_pont" if n in (0, 6) else "anneau_livres", 0, 0, r, AP, 0, GAL * (e - 1))
        contre("lanterne", 0, 0, r, 216, 0, GAL * e - 3)
        if not axe:
            for u in ((-34, 34) if e < 3 else (-38, 0, 38)):
                contre("rayon_mural_" + RAYONS_ROTONDE[(n * 2 + e) % 5], 0, 0, r, AP - 4, u, GAL * e, 1 if e < 3 else .95)
            contre("salon_fauteuils" if (n + e) % 2 else "table_ronde", 0, 0, r, 210, 22 if e < 3 else 0, GAL * e)
        else:
            for u in (-40, 40):
                contre(("statue_lectrice", "vasque", "statue_astronome", "vasque")[e - 1], 0, 0, r, 226, u, GAL * e)
    if not axe:
        for u in (-36.5, 36.5):
            contre("rayon_mural_" + th, 0, 0, r, AP - 4, u)
        contre("rayon_bas_" + BAS[th], 0, 0, r, 196, 34, 0, 1, 90)
        contre("rayon_bas_" + BAS[th], 0, 0, r, 196, -34, 0, 1, 90)
        contre("tapis_rouge" if n % 2 else "tapis_bleu", 0, 0, r, 148, 0, 0, 1.3)
        contre("table_lecture", 0, 0, r, 158, 0)
        contre("table_lecture", 0, 0, r, 138, 0)
        contre(STATUES[n % 4], 0, 0, r, 112, 0, 0, 1, 0)
        contre("torchere", 0, 0, r, 148, 26)
    else:
        for u in (-38, 38):
            contre("vasque", 0, 0, r, 214, u)
B.poser("fontaine", 118, 0, SOL)
B.poser("fontaine", -118, 0, SOL)
for r in (0, 180):
    B.poser("escalier_honneur", 0, 0, SOL, r)
    for e in (1, 2, 3):
        B.poser("helice", 0, 0, SOL + GAL * e, r)
        B.poser("palier_helice", 0, 0, SOL + GAL * (e - 1), r)
        B.poser("pont_helice", 0, 0, SOL + GAL * e, r)
    B.poser("palier_dernier", 0, 0, SOL + 3 * GAL, r)
B.poser("mezzanine", 0, 0, SOL)
B.poser("cage_helice", 0, 0, SOL)
B.poser("coupole_lanterne", 0, 0, SOL)
B.poser("grand_codex", 0, 0, SOL)
B.point("Rotonde, rez-de-chaussée", 100, 60, SOL)
B.point("Rotonde, sous la mezzanine", 48, 20, SOL)
B.point("Mezzanine du grand escalier", 0, -70, SOL + GAL)
for e in range(1, 5):
    for a in (30, 90, 210, 300):
        B.point(f"Rotonde, balcon {e}, {a}°", 204 * math.cos(math.radians(a)), 204 * math.sin(math.radians(a)), SOL + GAL * e)
    if e > 1:
        B.point(f"Palier de l'hélice, étage {e}", 46, 0, SOL + GAL * e)

# --- archives souterraines : sous le Vestibule des Archives et la Salle des Reliques ----------------------------------
ZA = SOL + FOND
for y in (240, 360, 480, 600):
    for x in (240, 360):
        B.poser("sol_crypte", x, y, ZA)
for i in range(4):
    for j in range(8):
        x, y = 210 + 60 * i, 210 + 60 * j
        if not (i == 2 and j in (1, 2)):
            B.poser("voute_crypte", x, y, ZA)
            if (i + j) % 2 == 0:
                B.poser("lanterne" if (i + j) % 2 == 0 else "lanterne_neon", x, y, ZA + 36, 0, 1)
for i in range(1, 4):
    for j in range(1, 8):
        B.poser("pilier_crypte", 180 + 60 * i, 180 + 60 * j, ZA)
B.poser("puits_crypte", 330, 300, ZA)
for r in DIRS:
    demi, L = (240, 120) if r in (0, 180) else (120, 240)
    for q in range(L * 2 // 60):
        u = -L + 30 + 60 * q
        contre("mur_crypte", 300, 420, r, demi - 3, u, FOND)
        contre("rayon_enchaine" if r == 0 or (r != 180 and q > 3) else "casier_cartes", 300, 420, r, demi - 4, u, FOND)
B.col((300, 420, ZA - 2), (244, 484, 4))
for r in DIRS:
    demi, L = (240, 244) if r in (0, 180) else (120, 484)
    n, t = d_(r)
    B.col((300 + n[0] * (demi - 1), 420 + n[1] * (demi - 1), ZA + 19), (L, 4, 38), math.radians(r))
for x in (200, 240, 360, 400):       # la grille de la réserve profonde, passage au milieu
    B.poser("grille", x, 450, ZA)
for y in (390, 420):
    for x in (210, 246, 354, 390):
        B.poser("rayon_bas_histoire", x, y, ZA, 90)
for y in (490, 530, 570, 620):
    for x in (210, 246, 354, 390):
        B.poser("rayon_enchaine", x, y, ZA)
        B.poser("rayon_enchaine", x, y + .6, ZA, 180)
for x, y, nom in ((300, 420, "table_cartes"), (270, 330, "caisses"), (210, 330, "table_lecture"), (210, 270, "table_lecture"), (270, 270, "coffre"), (390, 330, "caisses"), (390, 260, "fichier"),
                  (300, 510, "lutrin_flottant"), (300, 570, "bassin_cristaux"), (300, 630, "statue_mage"), (270, 540, "coffre"), (330, 540, "coffre"), (270, 600, "lutrin_flottant"), (330, 600, "lutrin_flottant"), (270, 210, "pupitre"), (210, 210, "chariot_livres")):
    B.poser(nom, x + (15 if x % 60 == 0 and nom != "table_cartes" else 0) * 0, y + (-14 if (x % 60 == 0 and y % 60 == 0) else 0), ZA)
B.point("Archives profondes", 285, 350, ZA)
B.point("Réserve profonde enchaînée", 300, 480, ZA)
B.creuser((300, 420, (ZA - 4 + 0) / 2), (244, 484, 4 - ZA))

# --- enveloppe extérieure ---------------------------------------------------------------------------------------------
for r in DIRS:
    for q in range(21):
        contre("parvis", 0, 0, r, 1260, -1200 + 120 * q)
    for q in range(1, 21):
        u = -1260 + 120 * q
        if abs(u) > 180 or (abs(u) == 180 and r != 180):
            contre("contrefort", 0, 0, r, 1260, u)
    contre("parvis_angle", 1260 * (1 if r in (0, 270) else -1), 1260 * (1 if r in (0, 90) else -1), r, 0)
    contre("tour_angle", 0, 0, r + 45, 1280 * math.sqrt(2), 0, 0, 1, -45)
    for s in (-1, 1):      # rampes invisibles des emmarchements
        n, t = d_(r)
        f = lambda d, u, z: (n[0] * d + t[0] * u, n[1] * d + t[1] * u, z)
        B.col_rampe(f(1332, s * 666, 0), f(1324, s * 666, SOL), 1332, 1)
        for u in (260, 500, 740, 980, 1140):
            contre("arbre" if u % 200 else "statue_lectrice", 0, 0, r, 1306, s * u) if u != 740 else contre("fontaine", 0, 0, r, 1304, s * u, 0, .9)
            contre("banc", 0, 0, r, 1298, s * (u + 26), 0, 1, 180)
            contre("parterre", 0, 0, r, 1306, s * (u + 60))
        contre("torchere", 0, 0, r, 1314, s * 40, 0, 1.6)
        contre("vasque", 0, 0, r, 1316, s * 90, 0, 1.5)
for s in (-1, 1):
    B.poser("tour_lanterne", s * 186, -1292, SOL)
    B.poser("colosse", s * 108, -1308, SOL)
for x0, x1, y0, y1 in ((-1324, 318, -1324, 0), (-1324, 318, 0, 1324), (342, 1324, -1324, 0), (342, 1324, 0, 1324), (318, 342, -1324, 258), (318, 342, 342, 1324)):
    B.col(((x0 + x1) / 2, (y0 + y1) / 2, SOL - 2.5), (x1 - x0, y1 - y0, 5))
for i, s in ((1, "Jardin des Rois"), (7, "Jardin des Simples")):
    pass
NOMS_JARDINS = {(1, 1): "Cloître des Rois", (7, 1): "Cloître des Simples", (1, 7): "Cloître des Songes", (7, 7): "Cloître des Poètes"}
for (i, j), titre in NOMS_JARDINS.items():
    cx, cy = CENTRES[i], CENTRES[j]
    B.poser("jardin", cx, cy, SOL)
    B.poser("fontaine" if (i, j) != (1, 1) else "colosse", cx, cy, SOL)
    for r in DIRS:
        for q in range(5):
            contre("cloitre", cx, cy, r, 176, -120 + 60 * q)
        n, t = d_(r)
        sx, sy = (1 if r in (0, 270) else -1), (1 if r in (0, 90) else -1)
        B.poser("cloitre_angle", cx + 176 * sx, cy + 176 * sy, SOL, r)
        for s in (-1, 1):
            contre("haie", cx, cy, r, 106, s * 46)
            contre("haie", cx, cy, r, 106, s * 80)
            contre("banc", cx, cy, r, 128, s * 40)
            contre("lanterne_neon", cx, cy, r, 162, s * 60, 24.6, .7)
        contre(STATUES[(r // 90 + i) % 4], cx, cy, r, 128, 62)
    for sx, sy in Q4:
        B.poser("arbre" if (sx * sy + i) % 4 else "arbre_fleuri", cx + sx * 66, cy + sy * 66, SOL)
        B.poser("arbre_fleuri", cx + sx * 34, cy + sy * 88, SOL, 40, .8)
        B.poser("parterre", cx + sx * 34, cy + sy * 34, SOL)
        B.poser("parterre", cx + sx * 90, cy + sy * 34, SOL)
    B.point(titre, cx + 24, cy + 5, SOL)
    B.point(titre + " (galerie couverte)", cx + 60, cy + 163, SOL)
NOMS_COURS = {(3, 1): "Cour de l'Horloger", (5, 1): "Cour du Puits", (3, 7): "Cour des Ormes", (5, 7): "Cour des Vents", (1, 3): "Cour des Pilotes", (1, 5): "Cour des Étoiles", (7, 3): "Cour des Forgerons", (7, 5): "Cour des Tisserands"}
for (i, j), titre in NOMS_COURS.items():
    cx, cy = CENTRES[i], CENTRES[j]
    ax = 90 if i in LARGES else 0
    n, t = d_(ax)
    P_ = lambda a, l: (cx + n[0] * a + t[0] * l, cy + n[1] * a + t[1] * l)
    B.poser("cour", cx, cy, SOL, ax)
    B.poser("fontaine" if (i + j) % 4 else "colosse", cx, cy, SOL, ax)
    for sx, sy in Q4:
        B.poser("arbre" if (i + j) % 3 else "arbre_fleuri", *P_(sx * 88, sy * 43.5), SOL, 37 * sx)
        B.poser("parterre", *P_(sx * 40, sy * 60), SOL)
        B.poser("banc", *P_(sx * 40, sy * 30), SOL, ax + (90 if sy > 0 else 270))
        B.poser(au_tour(STATUES), *P_(sx * 140, sy * 60), SOL, ax + (0 if sx > 0 else 180))
        B.poser("haie", *P_(sx * 60, sy * 90), SOL, ax + 90)
    for r in DIRS:
        demi, bords = ((180, (0,)) if (r - ax) % 180 == 0 else (120, (-60, 60)))
        for u in bords:
            contre("contrefort", cx, cy, r, demi, u, 0, 1, 180)
    B.point(titre, *P_(24, 5), SOL)


# =====================================================================================================================
# Vues, export
# =====================================================================================================================
def meubler_rendu():
    """Pelouse visible seulement dans les rendus."""
    me = bpy.data.meshes.new("pelouse_rendu")
    s = 9000
    me.from_pydata([(-s, -s, -.2), (s, -s, -.2), (s, s, -.2), (-s, s, -.2)], [], [(0, 1, 2, 3)])
    trou_ = B._materiau_blender("Herbe")
    me.materials.append(trou_)
    o = bpy.data.objects.new("pelouse_rendu", me)
    bpy.context.scene.collection.objects.link(o)
    return o


H = SOL + 6
VUES = {
    "exterieur_face": dict(camera=(0, -3000, 90), cible=(0, 0, 250), focale=32),
    "exterieur_aerien": dict(camera=(-2300, -2700, 1750), cible=(60, 40, 60), focale=33),
    "portail": dict(camera=(-46, -1640, 9), cible=(10, -1260, 120), focale=24),
    "allee": dict(camera=(-330, -2250, 130), cible=(60, -1200, 150), focale=30),
    "exterieur_marche": dict(camera=(-900, -1480, 9), cible=(-300, -1200, 130), focale=22),
    "coeur": dict(camera=(-6, -262, SOL + 2 * GAL + 8), cible=(0, 0, 118), focale=17),
    "apparat": dict(camera=(-20, -990, SOL + GAL + 9), cible=(10, 0, 100), focale=24),
    "rosace_sol": dict(camera=(-104, -164, SOL + GAL + 8), cible=(-10, 60, 6), focale=15),
    "trou": dict(camera=(-50, -1095, SOL + 2 * GAL + 9), cible=(-62, -1072, SOL + 2 * GAL), focale=22),
    "statues": dict(camera=(-6, -262, H + 6), cible=(-40, -291, 18), focale=24),
    "statues2": dict(camera=(-14, -272, H + 9), cible=(-40, -250, 20), focale=32),
    "livres": dict(camera=(-34, -905, H), cible=(-60, -877, 14), focale=20),
    "arcades": dict(camera=(6, -930, 11), cible=(60, -700, 62), focale=20),
    "entree": dict(camera=(0, -1235, H), cible=(0, 0, 75), focale=22),
    "rotonde_entree": dict(camera=(20, -330, H + 2), cible=(0, 0, 90), focale=17),
    "rotonde_haut": dict(camera=(-4, -176, H), cible=(2, 20, 300), focale=14),
    "rotonde_dernier_balcon": dict(camera=(-150, -128, SOL + 208), cible=(60, 70, 110), focale=16),
    "nef_balcon": dict(camera=(-52, -1080, SOL + 2 * GAL + 7), cible=(60, -500, 96), focale=20),
    "plan_rdc": dict(camera=(0, 0, 3000), cible=(0, 0.01, 0), ortho=4750, coupe=3000 - SOL - 44),
    "plan_galeries": dict(camera=(0, 0, 3000), cible=(0, 0.01, 0), ortho=4750, coupe=3000 - SOL - 92),
    "coupe_rotonde": dict(camera=(0, -3000, 340), cible=(0, 0, 340), ortho=1500, coupe=3000),
    "archives": dict(ambiance=1.1, camera=(300, 364, ZA + 7), cible=(300, 640, ZA + 12), focale=20),
    "cloitre": dict(camera=(CENTRES[1] - 130, CENTRES[1] - 130, H), cible=(CENTRES[1] + 60, CENTRES[1] + 60, 40), focale=20),
    "cour": dict(camera=(CENTRES[3] - 100, CENTRES[1] - 100, H), cible=(CENTRES[3] + 30, CENTRES[1] + 40, 70), focale=20),
}
for (i, j), s_ in SALLES.items():
    VUES[f"p{i}{j}"] = dict(camera=(CENTRES[i] - 66, CENTRES[j] - 82, H), cible=(CENTRES[i] + 14, CENTRES[j] + 20, 32), focale=18)
    VUES[f"g{i}{j}"] = dict(camera=(CENTRES[i] - 84, CENTRES[j] - 4, SOL + GAL + 6), cible=(CENTRES[i] + 60, CENTRES[j] + 70, SOL + GAL - 4), focale=18)
for (i, j) in DONJONS:
    for e in (2, 3):
        VUES[f"d{i}{j}{e}"] = dict(camera=(CENTRES[i] - 96, CENTRES[j] - 60, SOL + GAL * e + 6), cible=(CENTRES[i] + 70, CENTRES[j] + 80, SOL + GAL * e + 10), focale=18)
for (i, j) in GALERIES:
    dx, dy = (150, 14) if i in LARGES else (14, 150)
    VUES[f"p{i}{j}"] = dict(camera=(CENTRES[i] - dx, CENTRES[j] - dy, H), cible=(CENTRES[i] + dx, CENTRES[j] + dy, 34), focale=18)


DEHORS = ("exterieur_face", "exterieur_aerien", "portail", "cloitre", "cour", "exterieur_marche", "plan_rdc", "plan_galeries", "coupe_rotonde", "allee")


FINALES = ["exterieur_aerien", "exterieur_face", "portail", "cloitre", "entree", "apparat", "rotonde_haut", "coeur", "rotonde_dernier_balcon",
           "rosace_sol", "scriptorium", "reserve", "archives", "plan_rdc", "plan_galeries", "coupe_rotonde"]
VUES["scriptorium"], VUES["reserve"] = VUES["p88"], VUES["p36"]


def verifier_faces():
    """Peint en magenta émissif toute face vue de dos (mise au point : Roblox ne les afficherait pas)."""
    for m in bpy.data.materials:
        nt = m.node_tree
        out = next(x for x in nt.nodes if x.type == "OUTPUT_MATERIAL")
        src = out.inputs["Surface"].links[0].from_socket
        g_, mix, em = nt.nodes.new("ShaderNodeNewGeometry"), nt.nodes.new("ShaderNodeMixShader"), nt.nodes.new("ShaderNodeEmission")
        em.inputs["Color"].default_value = (1, 0, 1, 1)
        em.inputs["Strength"].default_value = 3
        nt.links.new(g_.outputs["Backfacing"], mix.inputs[0])
        nt.links.new(src, mix.inputs[1])
        nt.links.new(em.outputs[0], mix.inputs[2])
        nt.links.new(mix.outputs[0], out.inputs["Surface"])


FUSION_PAR_PIECE = {
    "salon_fauteuils": {"Bougie": "Or", "TissuBleu": "TissuRouge", "TissuOcre": "Or", "Papier": "Or", "LivreRouge": "TissuRouge"},
    "table_lecture": {"Or": "Bougie"}, "rayon_bas_histoire": {"LivreOcre": "Bois"}, "rayon_bas_cartes": {"LivreOcre": "Bois"}, "rayon_bas_nature": {"LivreOcre": "Bois"}, "rayon_enchaine": {"LivreOcre": "Bois"},
    "toit_galerie": {"Socle": "Moulure"}, "sol_galerie": {"DalleOr": "DalleC"}, "contrefort": {"Socle": "Pierre"}, "banc": {"TissuRouge": "Bois"}, "rayon_appui": {"LivreOcre": "Bois"},
    "vitrail_histoire": {"Moulure": "Fer"}, "vitrail_magie": {"Moulure": "Fer"}, "vitrail_cartes": {"Moulure": "Fer"}, "vitrail_nature": {"Moulure": "Fer"}, "vitrail_metiers": {"Moulure": "Fer"},
    "mur_verriere": {"Ardoise": "Moulure"}, "mur_verriere_porte": {"Ardoise": "Moulure", "Socle": "Pierre"}, "mur_porte": {"Ardoise": "Moulure", "Papier": "Or"},
    "mur_haut_nef": {"Vitrail_Clair": "Vitrail_Or", "Fer": "Moulure"}, "mur_donjon": {"Fer": "Moulure"}, "parvis": {"Moulure": "Pierre"},
    "table_ronde": {"Or": "Bougie", "LivreRouge": "TissuRouge"},
    "portrait_1": {"LivreNoir": "TissuRouge", "Nuit": "TissuRouge", "LivreRouge": "TissuRouge", "LivreCreme": "Papier"},
    "portrait_2": {"LivreNoir": "Or", "Bois": "Or", "LivreRouge": "Or", "LivreCreme": "Papier"},
    "portrait_3": {"LivreNoir": "TissuViolet", "LivreRouge": "Or", "TissuOcre": "Or", "LivreBrun": "TissuViolet", "LivreCreme": "Papier"},
    "tableau_montagnes": {"Bois": "TissuVert", "Feuille": "TissuVert", "TissuOcre": "Or"}, "tableau_navire": {"Nuit": "TissuBleu", "TissuOcre": "Or"},
    "statue_lectrice": {"Pierre": "DalleA", "Moulure": "DalleA"}, "statue_mage": {"Pierre": "Moulure"}, "statue_roi": {"Pierre": "Moulure"}, "statue_astronome": {"Pierre": "Moulure"},
    "vitrine_codex": {"TissuRouge": "Bois", "Or": "Bois"}, "vitrine_couronne": {"TissuRouge": "Bois"},
    "lustre": {"Papier": "Or", "Fer": "Or"}, "lustre_nef": {"Papier": "Or"}, "torchere": {"Papier": "Bronze"},
    "box_etude": {"LivreOcre": "Bois", "Or": "Bougie", "BoisClair": "Bois", "LivreRouge": "TissuRouge"},
    "vasque": {}, "travee_galerie": {"Bois": "BoisClair", "Papier": "Or"}, "parterre": {"TissuOcre": "FeuilleB", "Terre": "Feuille"},
    "pupitre": {"LivreBrun": "Bois"}, "comptoir": {"Or": "Bougie", "BoisClair": "Bois", "LivreRouge": "TissuRouge"},
    "table_banquet": {"TissuOcre": "TissuRouge", "Or": "Bronze"}, "table_alchimie": {"LivreRouge": "Bois", "Papier": "Bronze"},
    "table_reliure": {"LivreRouge": "TissuRouge", "Bois": "BoisClair"}, "sechoir": {"LivreBrun": "Bois"},
    "chariot_livres": {"LivreCreme": "LivreRouge", "Fer": "Bois", "LivreOcre": "Bois"}, "etabli": {"BoisClair": "Bois"}, "cloitre": {"BoisClair": "Bois", "ArdoiseB": "Ardoise"},
    "escalier": {"Or": "Fer"},
    "table_cartes": {"Or": "Bronze", "LivreOcre": "Bronze"}, "fichier": {"BoisClair": "Bois"},
    "voute_pavillon": {"Papier": "Or"}, "travee_nef": {"Papier": "Or"},
    "lit_copiste": {"Papier": "TissuBleu", "Or": "Bois"}, "metier_tisser": {"TissuOcre": "TissuRouge", "Bois": "BoisClair"},
    "boule_divination": {"TissuViolet": "Bois"}, "raccord_rotonde": {"Papier": "Or"}, "rotonde_nef": {"Papier": "Or"},
}


def fusionner():
    for nom, plan in FUSION_PAR_PIECE.items():
        k = B.kits[nom]
        for de, vers in plan.items():
            if de in k.groups:
                me = bpy.data.meshes.new("fusion")
                k.groups[de][0].to_mesh(me)
                k.groups[de][0].free()
                del k.groups[de]
                k.bm(vers).from_mesh(me)
                bpy.data.meshes.remove(me)


def souder():
    """Voûtes et drapés : soude les sommets pour un ombrage lisse."""
    for k in B.kits.values():
        for cle in ("Enduit", "Nuit"):
            if cle in k.groups:
                bmesh.ops.remove_doubles(k.groups[cle][0], verts=k.groups[cle][0].verts, dist=.002)


if __name__ == "__main__":
    fusionner()
    souder()
    B.construire()
    total = sum(B.triangles[p[0]] for p in B.placements)
    mp = sum(len(B._meshes[p[0]]) for p in B.placements)
    print(f"BILAN kits {len(B.kits)} meshparts {mp} triangles {total} collisions {len(B.toutes_collisions())} lumieres {sum(len(B.kits[p[0]].lumieres) for p in B.placements)}")
    if OPT["rapide"]:
        lourds = {}
        for p in B.placements:
            a = lourds.setdefault(p[0], [0, 0, 0])
            a[0] += 1
            a[1] += len(B._meshes[p[0]])
            a[2] += B.triangles[p[0]]
        for nom, a in sorted(lourds.items(), key=lambda q: -q[1][1])[:70]:
            print("  ", nom, a)
        print("   TRI", [(n, a[0], a[2] // 1000) for n, a in sorted(lourds.items(), key=lambda q: -q[1][2])[:34]])
        for nom in lourds:
            print("   MAT", nom, lourds[nom][0], sorted((len(q.polygons) if hasattr(q, "polygons") else 0, c) for c, q in (B._meshes[nom].items() if isinstance(B._meshes[nom], dict) else [(str(e), 0) for e in B._meshes[nom]])))
        print("   jamais posés :", [n for n in B.kits if n not in lourds])
        B.tester_marche(marge=700)
    if OPT["final"]:
        B.exporter()
        B.tester_marche(marge=700)
        if "--sansvues" not in sys.argv:
            OPT["rendu"] = FINALES
    if OPT["rendu"]:
        o = meubler_rendu()
        if "--faces" in sys.argv:
            verifier_faces()
        for v in OPT["rendu"]:
            nom = v.replace("wip_", "")
            wip = v.startswith("wip_") or OPT["final"]
            if nom not in DEHORS:
                VUES[nom] = dict(dict(ambiance=.5, soleil=4.5), **VUES[nom])
            B.rendre(f"{v}.png", res=(640, 360) if "--petit" in sys.argv else (1280, 720) if wip else (960, 540), samples=8 if "--petit" in sys.argv else 24 if wip else 12, **VUES[nom])
        bpy.data.objects.remove(o)
