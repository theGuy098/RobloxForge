"""Feuillancre, village suspendu : matières et formes communes (bambou, feuilles géantes, coques tressées, soie) et lot 1, les huit
maisons répétées. Lanceur et manifeste : ceux de hautepine.py, sur le domaine feuillancre.

sh tools/blender/file4.sh art/blender/carte/feuillancre_lot1.py -- [--only a,b]
sh tools/blender/file4.sh art/blender/carte/feuillancre_lot1.py -- --vues a --angles face,arriere | --planche 1
sh tools/blender/file4.sh art/blender/carte/feuillancre_lot1.py -- --marche          (essai de marche, sur les collisions)
"""
import math
import os
import random
import runpy
import sys

ICI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, ICI)

if __name__ == "__main__":                       # lancé seul : passe la main au lanceur commun
    os.environ["HAUTEPINE_DOMAINE"] = "feuillancre"
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    if "--marche" in args:
        import hautepine_parcours as P
        P.MAN = os.path.join(ICI, "..", "..", "export", "carte", "feuillancre", "manifeste.json")
        sys.argv = ["marche"] + [a for a in args if a != "--marche"]
        sys.exit(P.main())
    lot = os.path.basename(__file__).split("_lot")[1][0]
    if "--vues" not in args and "--planche" not in args and "--lot" not in args:
        args += ["--lot", lot]
    sys.argv = sys.argv[:1] + ["--", "--modules", "feuillancre_lot1,feuillancre_lot2,feuillancre_lot3,feuillancre_lot4"] + args
    runpy.run_path(os.path.join(ICI, "hautepine.py"), run_name="__main__")
    sys.exit(0)

import bpy  # noqa: E402
import hautepine_outils as H  # noqa: E402
import hautepine_planches as PL  # noqa: E402
import hautepine_socle as S  # noqa: E402
from hautepine_socle import D, TAU, Matrix, Vector, cote, lerp, noise  # noqa: E402

MODELES, modele = H.catalogue()
H.PONT = 0.0
S.BIOMES = ["jungle"]

# ------------------------------------------------------------------------------------------------- matières
NOUVELLES = {
    # clé : (couleur, matière Roblox, texture, usage, pièce)
    "Bambou": ((214, 184, 92), "Wood", None, "bambou sec", "Wall"),
    "BambouV": ((134, 170, 66), "Wood", None, "bambou vert", "Wall"),
    "Vannerie": ((186, 142, 84), "Wood", "bois", "paroi tressée, planchettes", "Wall"),
    "Tuile": ((206, 176, 88), "Wood", None, "tuile de bambou sec", "Roof"),
    "TuileV": ((128, 158, 62), "Wood", None, "tuile de bambou vert", "Roof"),
    "Palme": ((44, 146, 70), "SmoothPlastic", None, "grande feuille", "Roof"),
    "PalmeC": ((126, 190, 52), "SmoothPlastic", None, "feuille jeune", "Roof"),
    "PalmeT": ((28, 138, 122), "SmoothPlastic", None, "feuille bleutée", "Roof"),
    "Nervure": ((108, 134, 44), "SmoothPlastic", None, "nervure, plus sombre que le limbe", "Roof"),
    "Mousse": ((100, 142, 50), "LeafyGrass", None, "mousse", "Roof"),
    "Vivant": ((112, 82, 54), "Wood", "ecorce", "bois vivant", "Wood"),
    "Osier": ((146, 100, 58), "Wood", None, "branches tressées", "Wood"),
    "Wood": ((108, 76, 48), "Wood", "poutre", "charpente", "Wood"),
    "WoodB": ((168, 128, 78), "Wood", "bois", "planches claires", "Wood"),
    "Sol": ((158, 120, 76), "WoodPlanks", "parquet", "plancher", "Wood"),
    "Stone": ((128, 138, 112), "Cobblestone", "pierre_champs", "pierre moussue", "Stone"),
    "Soie": ((238, 232, 218), "Fabric", None, "soie écrue", "Divers"),
    "SoieB": ((188, 216, 232), "Fabric", None, "soie bleutée", "Divers"),
    "Rouge": ((206, 44, 88), "Fabric", None, "teinture carmin", "Divers"),
    "Safran": ((242, 170, 30), "Fabric", None, "teinture safran", "Divers"),
    "Indigo": ((46, 82, 190), "Fabric", None, "teinture indigo", "Divers"),
    "Violet": ((142, 66, 172), "Fabric", None, "teinture violette", "Divers"),
    "Turquoise": ((24, 172, 160), "Fabric", None, "teinture turquoise", "Divers"),
    "Orchidee": ((232, 92, 170), "SmoothPlastic", None, "orchidée", "Divers"),
    "Terre": ((176, 98, 62), "SmoothPlastic", None, "terre cuite", "Divers"),
    "Eau": ((70, 150, 170), "SmoothPlastic", None, "eau des jarres", "Divers"),
    "Plume": ((40, 190, 200), "SmoothPlastic", None, "plumes", "Divers"),
    "Glow": ((255, 182, 70), "Neon", None, "résine éclairée", "Glass"),
    "Glass": ((236, 196, 110), "Glass", None, "vitre de résine", "Glass"),
}
S.PIECES.update(Rondin="Wood", Coupe="Wood", Ecorce="Wood")
for k_, v_ in NOUVELLES.items():
    S.MATIERES[k_] = v_[:4]
    S.PIECES[k_] = v_[4]
S.LIBRES.update(("Palme", "PalmeC", "PalmeT", "Nervure", "Mousse", "Soie", "SoieB", "Rouge", "Safran", "Indigo", "Violet", "Turquoise", "Orchidee", "Plume", "Eau", "Glow"))
S.MATIERE_PIECE.update(Wall=("Wood", None), Roof=("SmoothPlastic", None), Wood=("Wood", "bois"), Stone=("Cobblestone", "pierre_champs"),
                       Divers=("Fabric", None), Glass=("Glass", None), Tissu=("Fabric", None), Feuillage=("LeafyGrass", None))
BASE = dict(_mousse=0, _usure=.8, _ao=.42)
MAISON = dict(tri=30000, pieces=6, lods=(1, 2))
DEDANS = dict(_mousse=0, _usure=.6, _ao=.45)
LP, HP = 6.4, 9.4                                   # porte : largeur, hauteur
TEINTURES = ("Rouge", "Safran", "Indigo", "Violet", "Turquoise")


# les pièces de GLB portent le seul nom de la pièce : « feuill » dans le nom du maillage ferait ignorer tout le modèle au contrôle
_vm = S.vers_meshes


def _vers_meshes(m, soir=False):
    r = _vm(m, soir)
    for p, me in r:
        me.name = p
    return r


S.vers_meshes = _vers_meshes


def forme(fn):
    setattr(S.Modele, fn.__name__, fn)
    return fn


# ------------------------------------------------------------------------------------------------- teintes des feuilles
# Couleurs de sommet seules : dégradé pied-pointe, une nuance par feuille, bords brunis. Aucun tirage sur le hasard du modèle.
VERTES = ("Palme", "PalmeC", "PalmeT")
NUANCES = ((.44, None), (.62, (150, 184, 46)), (.76, (34, 114, 58)), (.87, (120, 134, 42)), (.94, (188, 164, 50)), (1.0, (146, 102, 48)))
BRUN = (150, 112, 46)


def melange(a, b, t):
    return tuple(lerp(x, y, max(0.0, min(1.0, t))) for x, y in zip(a, b))


def nuance(mat, cle, graine, brun=True):
    """Couleur d'une feuille : la sienne (le plus souvent), jaune-vert, vert profond, olive, ambre ou brune."""
    h = random.Random(graine)
    base = mat[cle]
    if cle in VERTES:
        q = h.random() * (1.0 if brun else NUANCES[-2][0])
        autre = next(c for seuil, c in NUANCES if q <= seuil)
        if autre:
            base = melange(base, autre, .45 if cle == "PalmeT" else .85)
    k = h.uniform(.9, 1.1)
    return tuple(c * k for c in base)


def degrade(rgb, t):
    """Pied sombre et froid, pointe claire et chaude."""
    k = lerp(.66, 1.2, t)
    return rgb[0] * k * (1 + .14 * t), rgb[1] * k, rgb[2] * k * (1.08 - .22 * t)


@forme
def teinter(self, sommets, cle, rgb):
    """Note la couleur voulue de chaque sommet ; rgb = couleur ou liste de couleurs."""
    if not hasattr(self, "_teintes"):
        self._teintes = []
    liste = rgb if isinstance(rgb, list) else [rgb] * len(sommets)
    self._teintes += [(v.co.copy(), cle, c) for v, c in zip(sommets, liste)]


_peindre = S.Modele._peindre


def _peindre_feuilles(self, ilots, couleurs):
    r = _peindre(self, ilots, couleurs)
    if not getattr(self, "_teintes", None):
        return r
    voulu = {}
    for co, cle, rgb in self._teintes:
        p = self.deforme(co) if self.deforme else co.copy()
        p.z = max(self.fond, p.z)
        voulu[(self.piece(cle),) + tuple(round(v * 100) for v in p)] = (cle, rgb)
    for piece, (P, F_, C, coul, moy) in self.mailles.items():
        absolu = C * S.np.array(coul, float)
        touche = False
        for i, q in enumerate(P):
            t = voulu.get((piece,) + tuple(round(v * 100) for v in q))
            if t:
                cle, rgb = t
                absolu[i] *= S.np.array(rgb, float) / S.np.maximum(S.np.array(self.mat[cle], float), 1)
                touche = True
        if not touche:
            continue
        absolu = S.np.clip(absolu, 4, 255)
        neuf = S.np.array(couleurs[piece], float) if couleurs and piece in couleurs else S.np.maximum(S.np.percentile(absolu, 99.5, axis=0), absolu.mean(0)).round()
        self.mailles[piece] = (P, F_, S.np.clip(absolu / neuf, 0, 1), tuple(int(x) for x in neuf), tuple(int(x) for x in absolu.mean(0)))
    return r


S.Modele._peindre = _peindre_feuilles
_feuille = S.Modele.feuille


@forme
def feuille(self, cle, p, d, nor, lg, la):
    if cle not in VERTES + ("Violet", "Turquoise"):
        return _feuille(self, cle, p, d, nor, lg, la)
    bm = self.bm(cle)
    avant = len(bm.verts)
    _feuille(self, cle, p, d, nor, lg, la)
    bm.verts.ensure_lookup_table()
    vs = [bm.verts[i] for i in range(avant, len(bm.verts))]
    rgb = nuance(self.mat, cle, f"{self.nom}:{p[0]:.2f}:{p[1]:.2f}:{p[2]:.2f}")
    self.teinter(vs, cle, [degrade(rgb, t) for t in (0.0, .5, 1.0, .62)])


# ------------------------------------------------------------------------------------------------- formes
@forme
def culm(self, a, b, r=.42, cle="Bambou", noeuds=2, n=6, r1=None):
    """Canne de bambou de a à b : fût droit, nœuds renflés, bouts fermés."""
    a, b = Vector(a), Vector(b)
    d = b - a
    if d.length < .05:
        return
    r1 = r if r1 is None else r1
    s = d.normalized().orthogonal().normalized()
    q = d.normalized().cross(s)
    if self.lod:
        n, noeuds = 4, 0
    T = [(0.0, 1.0)]
    e = min(.2, d.length * .04) / d.length
    for i in range(noeuds):
        t = (i + 1) / (noeuds + 1) + self.u(-.06, .06)
        T += [(t - e, 1.0), (t, 1.2), (t + e, 1.0)]
    T.append((1.0, 1.0))
    pts = [tuple(a + d * t + (s * math.cos(TAU * i / n) + q * math.sin(TAU * i / n)) * lerp(r, r1, t) * k) for t, k in T for i in range(n)]
    F = [(j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i) for j in range(len(T) - 1) for i in range(n)]
    F += [tuple(range(n))[::-1], tuple(range((len(T) - 1) * n, len(T) * n))]
    self.ajoute(cle, pts, F)


@forme
def liane(self, pts, r=.3, cle="Vivant", n=6, r1=None):
    """Branche ou corde qui suit une ligne de points ; lissée, amincie vers le bout."""
    P = [Vector(p) for p in pts]
    if len(P) > 2 and not self.lod:
        Q = [P[0]]
        for i in range(len(P) - 1):
            p0, p1, p2, p3 = P[max(0, i - 1)], P[i], P[i + 1], P[min(len(P) - 1, i + 2)]
            for t in (.5, 1.0):
                Q.append(.5 * (2 * p1 + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (3 * p1 - p0 - 3 * p2 + p3) * t ** 3))
        P = Q
    r1 = r if r1 is None else r1
    D.tube(self, cle, P, lambda t: lerp(r, r1, t), 4 if self.lod else n, self.T)


@forme
def revolution(self, cle, profil, n=24, x=0.0, y=0.0, module=None, sy=1.0):
    """Coque de révolution fermée : profil = boucle [(rayon, z)] (dehors en montant, puis dedans en descendant)."""
    n = max(10, n // 2) if self.lod else n
    k = len(profil)
    pts = []
    for i in range(n):
        a = TAU * i / n
        for r, z in profil:
            f = module(a, z) if module else 1.0
            pts.append((x + r * f * math.cos(a), y + r * f * sy * math.sin(a), z))
    F = [(i * k + j, ((i + 1) % n) * k + j, ((i + 1) % n) * k + (j + 1) % k, i * k + (j + 1) % k) for i in range(n) for j in range(k)]
    return self.ajoute(cle, pts, F)


@forme
def coque(self, R, z0, haut, ep=.9, ouv=(), cle="Vannerie", n=32, nz=6, x=0.0, y=0.0, sy=1.0, col=True, z_fixe=None):
    """Mur courbe : R(z) rayon du parement, haut(a) sommet à l'angle a (degrés), ouv = [(a0, a1, hauteur)] portes depuis le sol.
    Chaque pan d'angle est un volume fermé ; collisions en boîtes."""
    A = {round(360 * i / n, 2) for i in range(n)}
    for o in ouv:
        A |= {round(o[0] % 360, 2), round(o[1] % 360, 2)}
    A = sorted(A)
    A = [a for i, a in enumerate(A) if i == 0 or a - A[i - 1] > 1.0 or any(abs(a - q % 360) < .02 for o in ouv for q in o[:2])]
    hf = haut if callable(haut) else (lambda a: haut)
    for i, a in enumerate(A):
        b = A[i + 1] if i + 1 < len(A) else A[0] + 360
        c = (a + b) / 2
        bas = z0
        for o in ouv:
            if ((c - o[0]) % 360) < (o[1] - o[0]) % 360:
                bas = o[2]

        def P(ang, z, dr):
            r = R(z) - dr
            return x + r * math.cos(math.radians(ang)), y + r * sy * math.sin(math.radians(ang)), z
        ha, hb = hf(a % 360), hf(b % 360)
        if min(ha, hb) - bas < .1:
            continue
        k = 2 if self.lod else nz
        pts = []
        for j in range(k + 1):
            za, zb = lerp(bas, ha, j / k), lerp(bas, hb, j / k)
            pts += [P(a, za, 0), P(b, zb, 0), P(b, zb, ep), P(a, za, ep)]
        F = [(j * 4 + s, j * 4 + (s + 1) % 4, j * 4 + 4 + (s + 1) % 4, j * 4 + 4 + s) for j in range(k) for s in range(4)]
        F += [(3, 2, 1, 0), (k * 4, k * 4 + 1, k * 4 + 2, k * 4 + 3)]
        self.ajoute(cle, pts, F)
        if col:
            zt = min(ha, hb) if z_fixe is None else z_fixe
            zz = [bas, zt]
            if zt - bas > 7:
                zz = [bas, (bas + zt) / 2, zt]
            for p, q in zip(zz, zz[1:]):
                za = (p + q) / 2
                pa, pb = Vector(P(a, za, ep / 2)), Vector(P(b, za, ep / 2))
                m_, d = (pa + pb) / 2, pb - pa
                self.col((m_.x, m_.y, za), (d.length + .15, ep, q - p), math.degrees(math.atan2(d.y, d.x)))


@forme
def limbe(self, f, w, cle="Palme", cle2=None, nu=12, nv=4, ep=.3, nervures=6, col=False, dents=0.0, rn=.55):
    """Feuille géante : f(u, v) = point (u de la queue à la pointe, v de -1 à 1) ; w(u) inutile si f le porte déjà.
    Deux demi-limbes d'épaisseur réelle, nervure centrale et nervures de côté."""
    F = lambda u, v: Vector(f(u, v))
    if self.lod:
        nu, nv, nervures = max(5, nu // (1 + self.lod)), 2, 0
    for side, c in ((-1, cle), (1, cle2 or cle)):
        pts = []
        for j in range(nv + 1):
            for i in range(nu + 1):
                u, v = i / nu, side * j / nv
                k = 1.0 - (dents if (j == nv and i % 2 and 0 < i < nu) else 0.0)
                pts.append(tuple(F(u, v * k)))
        faces = []
        for j in range(nv):
            for i in range(nu):
                q = j * (nu + 1) + i
                t = (q, q + 1, q + nu + 2, q + nu + 1)
                faces.append(t if side < 0 else t[::-1])
        vs = self.toile(c, pts, faces, ep)
        rgb = nuance(self.mat, c, f"{self.nom}:{pts[0]}:{side}", False)
        teintes = []
        for j in range(nv + 1):
            for i in range(nu + 1):
                u, v = i / nu, j / nv
                q = Vector(pts[j * (nu + 1) + i])
                n1, n2 = noise.noise(q * .23 + Vector((5, 1, 9))), noise.noise(q * .55 + Vector((2, 8, 3)))
                col = melange(rgb, (158, 186, 46), n1 * 1.7)          # plaques plus jaunes
                col = melange(col, (30, 104, 56), -n1 * 1.6)          # plaques plus profondes
                if j == nv:
                    col = melange(col, BRUN, .25 + n2 * 1.6)          # bord roussi
                k = (1.0 if j else .72) * (1.0 + (.1 if i % 2 else -.06))  # pli central, côtes entre les nervures
                teintes.append(tuple(x * k for x in degrade(col, u)))
        self.teinter(vs, c, teintes * 2)
    haut = Vector((0, 0, ep * .7))
    self.liane([F(i / 10, 0) + haut for i in range(11)], rn, "Nervure", 6, rn * .2)
    for i in range(nervures):
        u = .1 + .72 * i / max(1, nervures - 1)
        for s in (-1, 1):
            self.liane([F(u, 0) + haut, F(u + .06, s * .45) + haut, F(u + .15, s * .9) + haut], rn * .4, "Nervure", 4, rn * .1)
    if col:
        self._col_surface(lambda s, v: F(v, 2 * s - 1), 3, 4, ep + .3)


@forme
def feuillettes(self, centre, n, r, taille, cles=("Palme", "PalmeC"), bas=False):
    """Bouquet de grandes feuilles fermées autour d'un point."""
    c = Vector(centre)
    if self.lod:
        n, taille = max(4, n // (3 * self.lod)), taille * (1.6 if self.lod == 1 else 2.4)
    for i in range(n):
        d = Vector((self.rng.gauss(0, 1), self.rng.gauss(0, 1), self.rng.gauss(0, .55))).normalized()
        p = c + Vector((d.x, d.y, d.z * .6)) * r * self.u(.3, .95)
        e = d + Vector((0, 0, -.5 if bas else -.15))
        self.feuille(cles[i % len(cles)], p, e, (d.x * .4, d.y * .4, 1), taille * self.u(.75, 1.3), taille * self.u(.42, .62))


@forme
def lampe_resine(self, x, y, z, lg=1.2, portee=18, k=1.0, e=1.0):
    """Globe de résine pendu à une cordelette (aucune flamme en haut) ; (x, y, z) = point d'accroche."""
    self.liane([(x, y, z), (x, y, z - lg)], .06, "Osier", 4)
    with self.a(x, y, z - lg, e=e):
        self.tour("Glow", [(.05, -1.2), (.45, -1.0), (.6, -.6), (.45, -.2), (.15, -.02)], 8)
        self.tour("Osier", [(.55, -.12), (.2, .1), (.06, .25)], 8)
        if not self.lod:
            for i in range(4):
                a = TAU * i / 4
                self.liane([(.5 * math.cos(a), .5 * math.sin(a), -.1), (.68 * math.cos(a), .68 * math.sin(a), -.65), (0, 0, -1.3)], .05, "Osier", 4)
    self.lumiere(x, y, z - lg - .7 * e, portee, k)


@forme
def jarre(self, x, y, z=0.0, r=1.2, h=2.6, cle="Terre", eau=True, col=True):
    with self.a(x, y, z):
        self.tour(cle, [(r * .55, 0), (r, h * .4), (r * .85, h * .75), (r * .55, h * .9), (r * .72, h)], 10)
        if eau:
            self.tour("Eau", [(r * .66, h * .93), (.02, h * .97)], 10, bouchons=False)
    if col:
        self.bloc(x, y, z, z + h, r * 1.7, r * 1.7)


@forme
def cuve(self, x, y, z, r=2.2, h=1.4, cle="Rouge"):
    """Cuve de teinture cerclée, pleine."""
    with self.a(x, y, z):
        self.revolution("Vivant", [(r, -.5), (r * 1.06, h), (r * .82, h), (r * .8, .2)], 14)
        self.tour(cle, [(r * .85, .1), (r * .85, h * .78), (r * .3, h * .82), (.02, h * .8)], 14)
        for q in (.3, .78):
            self.anneau("Osier", (0, 0, h * q), r * 1.08, .12, 16, 4)
    self.bloc(x, y, z, z + h, r * 1.8, r * 1.8)


@forme
def etoffe(self, x, y, z, w, h, cle, rz=0.0, plis=3, amp=.35, ep=.1, gouttes=0):
    """Étoffe pendue à une perche : plis qui s'ouvrent vers le bas, bord inégal."""
    with self.a(x, y, z, rz):
        nu, nv = (3, 2) if self.lod else (max(4, plis * 3), 4)
        ph = self.u(0, TAU)
        pts = []
        for j in range(nv + 1):
            t = j / nv
            for i in range(nu + 1):
                s = i / nu
                zz = -h * t + (self.u(-.6, .3) if j == nv else 0)
                pts.append(((s - .5) * w * (1 + .08 * t), amp * (.25 + t) * math.sin(ph + s * plis * TAU), zz))
        faces = [(j * (nu + 1) + i, (j + 1) * (nu + 1) + i, (j + 1) * (nu + 1) + i + 1, j * (nu + 1) + i + 1) for j in range(nv) for i in range(nu)]
        self.toile(cle, pts, faces, ep)
        for _ in range(0 if self.lod else gouttes):
            gx, gz = self.u(-w / 2, w / 2), -h - self.u(.3, 2.0)
            self.tour(cle, [(.02, -.22), (.13, -.08), (.02, .24)], 5, gx, self.u(-.2, .2), gz)


@forme
def cocon(self, x, y, z, e=1.0, cle="Soie"):
    with self.a(x, y, z, e=e):
        self.tour(cle, [(.05, -1.5), (.55, -1.15), (.8, -.45), (.68, .35), (.25, .85), (.05, 1.0)], 8)
        if not self.lod:
            for q in (-.8, -.2, .4):
                self.anneau("SoieB", (0, 0, q), .76 - abs(q + .3) * .15, .05, 10, 3)


@forme
def orchidee(self, x, y, z, e=1.0, cle="Orchidee"):
    for i in range(5):
        a = TAU * i / 5 + .3
        self.feuille(cle, (x, y, z), (math.cos(a), -.45, math.sin(a)), (0, -1, 0), .75 * e, .55 * e)
    self.tour("Safran", [(.02, -.12), (.16 * e, 0), (.02, .16)], 6, x, y - .16, z)


@forme
def plancher_bas(self, x0, x1, y0, y1, z, poteaux=True):
    """Terrasse de lattes sur solives et poteaux de bambou qui descendent sous le sol."""
    self.tablier(x0, x1, y0, y1, z, "X", 1.5, solives=True, col=False)
    self.bloc((x0 + x1) / 2, (y0 + y1) / 2, z - 1, z, x1 - x0, y1 - y0)
    if poteaux:
        for x in (x0 + .7, (x0 + x1) / 2, x1 - .7):
            for y in (y0 + .7, y1 - .7):
                self.culm((x, y, -3), (x, y, z - .4), .5, "Vivant" if y > y0 + 1 else "BambouV", 1)


@forme
def garde(self, pts, z, h=3.8, cle="BambouV"):
    """Garde-corps de bambou le long d'une ligne de points (x, y)."""
    for (ax, ay), (bx, by) in zip(pts, pts[1:]):
        L = math.hypot(bx - ax, by - ay)
        n = max(1, round(L / 4.5))
        for i in range(n + 1):
            x, y = lerp(ax, bx, i / n), lerp(ay, by, i / n)
            self.culm((x, y, z - .3), (x, y, z + h + .25), .24, "Bambou", 1, 6)
        for q, r in ((h, .24), (h * .52, .15)):
            self.culm((ax, ay, z + q), (bx, by, z + q), r, cle, 1, 5)
        if not self.lod:
            k = max(1, round(L / 1.1))
            for i in range(k):
                x, y = lerp(ax, bx, (i + .5) / k), lerp(ay, by, (i + .5) / k)
                self.culm((x, y, z), (x, y, z + h * .52), .09, cle, 0, 4)
        self.col(((ax + bx) / 2, (ay + by) / 2, z + h / 2), (L + .2, .45, h), math.degrees(math.atan2(by - ay, bx - ax)))


@forme
def mur_bambou(self, A, c, z0, haut, portes=(), fen=(), t=.8, pas=1.25, r=.52, dedans=False, cle="Bambou"):
    """Mur d'un côté de A : âme de planchettes percée, cannes debout devant, lisses. haut(x) ou nombre ; portes/fen en repère du mur."""
    with cote(self, c, *A) as L:
        hf = haut if callable(haut) else (lambda x: haut)
        ouv = [tuple(o) for o in list(portes) + list(fen)]
        h0 = min(hf(0), hf(L))
        self.mur("Vannerie", 0, L, z0, h0, t, ouv)
        if callable(haut):                          # pignon plein jusqu'au toit, au-dessus de l'âme
            k = 8
            for i in range(k):
                a, b = L * i / k, L * (i + 1) / k
                ha, hb = max(h0, hf(a)), max(h0, hf(b))
                if max(ha, hb) - h0 > .05:
                    self.hexa("Vannerie", [(a, 0, h0 - .02), (b, 0, h0 - .02), (b, t, h0 - .02), (a, t, h0 - .02)], [(a, 0, ha + .01), (b, 0, hb + .01), (b, t, hb + .01), (a, t, ha + .01)])
        n = int(L / pas)
        for i in range(n + 1):
            x = lerp(r, L - r, i / n)
            bas, top = z0 - .3, hf(x) - .1
            seg = [(bas, top)]
            for o in ouv:
                if o[0] - r - .1 < x < o[1] + r + .1:
                    seg = [q for p, h in seg for q in ((p, min(h, o[2] - .2)), (max(p, o[3] + .2), h)) if q[1] - q[0] > .5]
            for p, h in seg:
                self.culm((x, -r * .55, p), (x, -r * .55, h), r, "BambouV" if (i % 7) == 3 else cle, 1 if h - p > 3 else 0, 5)
        for q in (z0 + .35, h0 - .35):
            seg = [(0, L)]
            for o in ouv:
                if o[2] - .3 < q < o[3] + .3:
                    seg = [s for p, h in seg for s in ((p, min(h, o[0])), (max(p, o[1]), h)) if s[1] - s[0] > .4]
            for p, h in seg:
                self.culm((p, -r * 1.2, q), (h, -r * 1.2, q), .22, "Vivant", 0, 5)
        for o in portes:
            self.porte(*o, t, "Bambou", seuil=False, dedans=dedans, lanterne=False)
        for o in fen:
            self.volet_releve(*o, t, dedans)


@forme
def volet_releve(self, x0, x1, z0, z1, t=.8, dedans=False):
    """Fenêtre : cadre de bois, résine claire, volet de bambou levé sur une béquille."""
    cx, w = (x0 + x1) / 2, x1 - x0
    self.bx("Glass", x0 + .05, t * .4, z0 + .05, w - .1, .12, z1 - z0 - .1)
    for z in (z0, z1):
        self.poutre("Wood", (x0 - .4, -.55, z), (x1 + .4, -.55, z), .5, .42)
    for x in (x0, cx, x1):
        self.poutre("Wood", (x, -.3 if x != cx else t * .4, z0), (x, -.3 if x != cx else t * .4, z1), .3, .3, haut=(1, 0, 0))
    n = max(3, int(w / .7))
    for i in range(1 if self.lod > 1 else n):
        x = x0 + w * (i + .5) / n if self.lod < 2 else cx
        self.culm((x, -.8, z1 + .15), (x, -2.9, z1 - 1.0), w / n * .47 if self.lod < 2 else .2, "BambouV", 0, 5)
    self.culm((x0 - .1, -2.9, z1 - 1.0), (x1 + .1, -2.9, z1 - 1.0), .2, "Vivant", 0, 5)
    self.culm((x1 - .3, -.7, z0), (x1 - .1, -2.8, z1 - 1.1), .1, "Vivant", 0, 4)


def _vantail(self, v, lw, h, s, cle, style):
    """Vantail de cannes liées, deux traverses, anneau d'osier. Axe des gonds à l'origine."""
    n = 7
    for i in range(n):
        x = s * (lw * (i + .5) / n)
        v.culm((x, -.02, .02), (x, -.02, h - v.u(0, .12)), lw / n * .52, "BambouV" if i in (0, n - 1) else "Bambou", 2, 6)
    v.bx("Vannerie", .1 if s > 0 else -lw + .1, -.02, .1, lw - .2, .28, h - .3)
    for z in (h * .18, h * .5, h * .8):
        v.bc("Wood", s * lw / 2, -.36, z, lw - .1, .2, .42)
    v.poutre("Wood", (s * .3, -.4, h * .2), (s * (lw - .3), -.4, h * .48), .14, .3)
    v.anneau("Osier", (s * lw * .84, -.62, h * .43), .36, .1, 10, 4, "Y")
    v.bc("Wood", s * lw * .84, -.45, h * .43 + .36, .34, .3, .3)


S.Modele._vantail = _vantail


@forme
def jupe(self, w, d, z, deb, tombe, cles, plein=True, pas=1.8):
    """Bande de toit feuillu autour d'un logis : tronc de pyramide (plein, ou seulement le pourtour) et deux rangs de feuilles."""
    W, Dp = w / 2 + deb, d / 2 + deb
    bas = [(-W, -Dp), (W, -Dp), (W, Dp), (-W, Dp)]
    haut = [(-w / 2 + .1, -d / 2 + .1), (w / 2 - .1, -d / 2 + .1), (w / 2 - .1, d / 2 - .1), (-w / 2 + .1, d / 2 - .1)]
    if plein:
        self.hexa("Vannerie", [(*p, z - tombe) for p in bas], [(*p, z + .35) for p in haut])
    else:
        for i in range(4):
            k = (i + 1) % 4
            b0, b1, h1, h0 = bas[i], bas[k], haut[k], haut[i]
            self.hexa("Vannerie", [(*b0, z - tombe), (*b1, z - tombe), (*h1, z - .1), (*h0, z - .1)], [(*b0, z - tombe + .4), (*b1, z - tombe + .4), (*h1, z + .35), (*h0, z + .35)])
    for k, (dd, zz) in enumerate(((deb * .25, z + .25), (deb * .75, z - tombe * .55))):
        W, Dp = w / 2 + dd, d / 2 + dd
        for (ax, ay), (bx, by), n_ in (((-W, -Dp), (W, -Dp), (0, -1)), ((W, -Dp), (W, Dp), (1, 0)), ((W, Dp), (-W, Dp), (0, 1)), ((-W, Dp), (-W, -Dp), (-1, 0))):
            nb = max(3, int(math.hypot(bx - ax, by - ay) / (pas * (2 if self.lod else 1))))
            for i in range(nb):
                t = (i + .5) / nb
                p = Vector((lerp(ax, bx, t) - n_[0] * .6, lerp(ay, by, t) - n_[1] * .6, zz + .6))
                self.feuille(cles[(i + k) % len(cles)], p, (n_[0], n_[1], -.75), (n_[0], n_[1], 1.3), self.u(2.4, 3.1) * pas / 1.8, pas * (1.33 if not self.lod else 2.2))


def porte_fleur(m, y, z0, dedans, arc=True):
    """Porte d'une maison ronde : huisserie plate à y, grand arceau tressé ovale."""
    with m.a(0, y, 0):
        m.porte(-LP / 2, LP / 2, z0, z0 + HP, 1.4, "Bambou", seuil=False, dedans=dedans, lanterne=False)
        if arc:
            for dr, c, r in ((0, "Osier", .45), (.55, "Vivant", .3)):
                m.liane([((4.2 + dr) * math.cos(a), -.35 - dr * .2, z0 + 4.9 + (6.0 + dr) * math.sin(a)) for a in [math.radians(-50 + 280 * i / 14) for i in range(15)]], r, c, 6)


def angle_porte(R, l=LP):
    a = math.degrees(math.asin((l / 2 + .05) / R))
    return 270 - a, 270 + a


# ================================================================================================= 1. le nid
NID_R = [(9.0, .5), (10.6, 3.5), (11.0, 7.0), (10.4, 11.5), (10.0, 13.5)]


def interp(P, z):
    """Rayon à la hauteur z, profil [(rayon, z)] montant."""
    if z <= P[0][1]:
        return P[0][0]
    for (ra, za), (rb, zb) in zip(P, P[1:]):
        if z <= zb:
            return lerp(ra, rb, (z - za) / (zb - za))
    return P[-1][0]


def tressage(m, R, z0, z1, pas, ouv, hp, n=56, cles=("Osier", "Vivant"), x=0.0, y=0.0, amp=.28, r=.3, motif=14):
    """Rangs de branches qui passent devant puis derrière les montants : une vannerie."""
    k = int((z1 - z0) / pas)
    for j in range(1 if m.lod < 2 else k + 1, k + 1):
        if m.lod and j % (1 + m.lod):
            continue
        z = z0 + j * pas
        pts, segs = [], []
        nn = n // 2 if m.lod else n
        for i in range(nn + 1):
            a = 360 * i / nn - 90
            if ouv and z < hp and abs((a - 270 + 180) % 360 - 180) < ouv:
                if len(pts) > 1:
                    segs.append(pts)
                pts = []
                continue
            w = math.radians(a)
            q = interp(R, z) + amp * math.sin(w * motif + j * math.pi) + .12
            pts.append((x + q * math.cos(w), y + q * math.sin(w), z + m.u(-.12, .12)))
        if len(pts) > 1:
            segs.append(pts)
        for p in segs:
            m.tube(cles[j % len(cles)], p, r * m.u(.85, 1.15), 4)


@modele("feuillancre_maison_nid", "Maison ronde en panier de branches vivantes, porte ovale, dôme de feuilles imbriquées, mousse, orchidées et plumes. Intérieur à part.",
        dict(BASE), emprise=(26.2, 26.2), visitable=True, interieur="feuillancre_maison_nid_interieur", **MAISON)
def nid(m):
    R = lambda z: interp(NID_R, z)
    o = angle_porte(10.1)
    m.revolution("Stone", [(10.0, -3.0), (9.9, .5), (8.0, .5), (8.0, -3.0)], 20)
    m.tour("Sol", [(9.0, .1), (8.9, .5), (.02, .52)], 20)
    m.bloc(0, 0, -3, .5, 15, 15), m.bloc(0, 0, -3, .5, 19, 8), m.bloc(0, 0, -3, .5, 8, 19)
    m.coque(R, .5, 13.4, 1.0, [(*o, 10.2)], "Vannerie", 30, 6)
    porte_fleur(m, -10.55, .5, True)
    tressage(m, NID_R, .5, 13.0, .95, 23, 11.2)
    for i in range(18):                                        # montants vivants
        a = TAU * i / 18 + .17
        if abs((math.degrees(a) - 270 + 180) % 360 - 180) < 26:
            continue
        m.liane([((R(z) + .35) * math.cos(a), (R(z) + .35) * math.sin(a), z) for z in (-.8, 4, 8, 12)] + [(10.5 * math.cos(a + .1), 10.5 * math.sin(a + .1), 14.8)], .36, "Vivant", 5, .18)
    # dôme : coque pleine, puis rangs de feuilles
    dome = [(11.5, 12.4), (10.8, 15.0), (8.6, 18.2), (5.0, 20.6), (1.6, 21.8), (.05, 22.2)]
    v = m.revolution("Palme", dome + [(.05, 21.2), (1.5, 20.8), (4.8, 19.6), (8.0, 17.4), (9.9, 14.6), (10.4, 12.6)], 26)
    m.teinter(v, "Palme", [degrade(melange(m.mat["Palme"], (130, 160, 44), noise.noise(q.co * .3) * 1.8), max(0, min(1, (q.co.z - 12) / 10))) for q in v])
    for a_, b_ in zip(dome, dome[1:]):
        for i in range(2):
            r, z = lerp(a_[0], b_[0], (i + .5) / 2), lerp(a_[1], b_[1], (i + .5) / 2)
            if r > 2:
                for w in (0, 45):
                    m.col((0, 0, z - .5), (r * 1.6, r * 1.6, 1.2), w)
    rangs = 4 if m.lod else 9
    for j in range(rangs):
        t = j / rangs
        L = [(a, z) for a, z in dome]
        s = t * 4.0
        i = min(int(s), 3)
        r, z = lerp(L[i][0], L[i + 1][0], s - i), lerp(L[i][1], L[i + 1][1], s - i)
        k = max(5, int(TAU * r / (3.4 if m.lod else 1.9)))
        for q in range(k):
            a = TAU * (q + .5 * (j % 2)) / k + m.u(-.06, .06)
            d = Vector((math.cos(a), math.sin(a), 0))
            p = d * (r - 1.1) + Vector((0, 0, z + .75))
            m.feuille(("PalmeC", "Palme", "PalmeT")[(q + j * 2) % 3] if m.u(0, 1) < .85 else "PalmeC", p, d * 1.0 + Vector((0, 0, -.7 - .5 * t)), d + Vector((0, 0, 1.2)), m.u(2.8, 3.5) * (1.4 if m.lod else 1), m.u(2.0, 2.6) * (1.6 if m.lod else 1))
    m.tour("Vivant", [(1.6, 21.2), (.9, 22.6), (.4, 23.4), (.05, 23.6)], 8)
    for i in range(5):                                          # brindilles dressées
        a = TAU * i / 5
        m.liane([(.6 * math.cos(a), .6 * math.sin(a), 22.4), (2.4 * math.cos(a), 2.4 * math.sin(a), 23.2), (3.4 * math.cos(a + .4), 3.4 * math.sin(a + .4), 23.9)], .2, "Osier", 4, .05)
    # fenêtres rondes
    for a in (215, 325, 40, 140):
        w = math.radians(a)
        with m.a((R(7) + .1) * math.cos(w), (R(7) + .1) * math.sin(w), 7.2, a + 90):
            m.tour("Glass", [(.02, -.25), (1.5, -.25), (1.5, .25), (.02, .25)], 12, m=Matrix.Rotation(math.pi / 2, 4, "X"))
            m.anneau("Vivant", (0, -.35, 0), 1.75, .36, 12, 5, "Y")
            m.culm((-1.5, -.4, 0), (1.5, -.4, 0), .13, "Vivant", 0, 4), m.culm((0, -.4, -1.5), (0, -.4, 1.5), .13, "Vivant", 0, 4)
    # mousse, fleurs, plumes
    for _ in range(14):
        a = m.u(0, TAU)
        if math.sin(a) < -.8:
            continue
        m.coussin(10.0 * math.cos(a), 10.0 * math.sin(a), m.u(.2, 1.2), m.u(.8, 1.4))
    for a in (-160, -135, -52, -30, -10, 170):
        w = math.radians(a)
        for i in range(2):
            m.orchidee(11.3 * math.cos(w) + m.u(-.6, .6), 11.3 * math.sin(w), 12.2 + m.u(-.4, .8), 1.2, ("Orchidee", "Safran", "Violet")[i % 3])
    for s in (-1, 1):
        for i, c in enumerate(("Plume", "Rouge", "Safran")):
            x = s * (5.2 + i * .45)
            m.liane([(x, -10.4, 11.6), (x, -10.9, 9.2 - i * .7)], .05, "Osier", 4)
            m.feuille(c, (x, -10.9, 9.3 - i * .7), (s * .15, 0, -1), (0, -1, 0), 2.4, .75)
    m.lampe_resine(5.0, -10.9, 12.4, 1.4, 16)
    m.dalles([(0, -11.4, 1.6), (-.4, -12.4, .55)])
    m.point("seuil", 0, -12.2, .2)


@modele("feuillancre_maison_nid_interieur", "Pièce ronde du nid : couche-panier, table de souche, coussins teints, étagère.", dict(DEDANS), groupe="feuillancre_maison_nid",
        visitable=True, tri=14000, pieces=8, lods=(1,), emprise=(26, 26))
def nid_int(m):
    m.sol_rond(0, 0, 9.4, .56, 1.4)
    m.tour("Turquoise", [(3.4, .5), (3.2, .66), (.02, .68)], 20), m.tour("Safran", [(2.3, .66), (2.1, .72), (.02, .73)], 20)
    with m.a(3.6, 4.4, .56):                                    # couche en panier
        m.revolution("Osier", [(3.0, 0), (3.5, 1.3), (3.0, 1.45), (2.6, .5)], 16)
        for z in (.35, .8, 1.25):
            m.anneau("Vivant", (0, 0, z), 3.1 + z * .3, .2, 18, 4)
        m.tour("Soie", [(2.8, .4), (2.9, 1.0), (1.2, 1.25), (.02, 1.2)], 14)
        m.tour("Rouge", [(.9, 1.1), (1.0, 1.6), (.02, 1.75)], 10, -.4, 1.4)
        m.bloc(0, 0, 0, 1.4, 5.4, 5.4)
    m.table_souche(-4.6, 2.6, .56, 1.7, 2.6)
    m.jarre(-4.6, 2.6, 3.16, .55, 1.2, "Terre", False, False), m.tour("Safran", [(.3, 0), (.45, .3), (.02, .45)], 8, -3.8, 2.0, 3.16)
    for x, y, c in ((-4.4, -.8, "Indigo"), (-1.6, 3.4, "Violet"), (-6.8, 1.2, "Rouge")):
        m.tour(c, [(1.0, .56), (1.3, .95), (1.0, 1.4), (.02, 1.45)], 12, x, y), m.bloc(x, y, .56, 1.4, 1.9, 1.9)
    for z in (4.6, 6.8):                                        # étagère courbe au fond
        m.liane([(8.9 * math.cos(math.radians(a)), 8.9 * math.sin(math.radians(a)), z) for a in range(105, 160, 9)], .34, "WoodB", 6)
        for a in range(110, 156, 14):
            w = math.radians(a)
            m.jarre(8.7 * math.cos(w), 8.7 * math.sin(w), z + .25, m.u(.35, .55), m.u(.8, 1.3), ("Terre", "Turquoise", "Indigo")[a % 3], False, False)
    m.jarre(6.4, -4.6, .56, 1.1, 2.4), m.jarre(-6.4, -5.0, .56, .8, 1.8, "Terre", False)
    for i, c in enumerate(("Violet", "Turquoise", "Safran")):
        a = math.radians(20 + i * 32)
        m.etoffe(9.0 * math.cos(a), 9.0 * math.sin(a), 10.6, 3.2, 4.6, c, 20 + i * 32 - 90, 2, .2)
    m.lampe_resine(0, 0, 21.0, 8.6, 24, 1.3, 1.5), m.lampe_resine(-5.5, 4.0, 12.6, 3.2, 14, .9)
    for i in range(6):
        a = TAU * i / 6
        m.liane([(9.6 * math.cos(a), 9.6 * math.sin(a), 12.8), (5 * math.cos(a), 5 * math.sin(a), 18.6), (.3 * math.cos(a), .3 * math.sin(a), 20.8)], .3, "Vivant", 5)
    m.point("entree", 0, -6.5, .56), m.point("table", -2.0, .4, .56), m.point("couche", 1.0, 1.4, .56)


# ================================================================================================= 2. la goutte
GOUTTE = [(5.6, .9), (8.8, 3.6), (10.2, 8.4), (9.7, 13.0), (7.6, 17.4), (4.8, 21.4), (2.4, 24.8), (.9, 27.2)]


@modele("feuillancre_maison_goutte", "Goutte d'écailles de feuilles et de soie pendue à une grosse branche courbe, le bas touche à peine le plancher ; hublots ronds.",
        dict(BASE), emprise=(24.2, 24.2), **MAISON)
def goutte(m):
    R = lambda z: interp(GOUTTE, z)
    Y = -.6
    o = angle_porte(9.6)
    m.coque(R, .9, 11.4, .8, [(*o, 10.8)], "Vannerie", 26, 5, 0, Y)
    haut = [(R(z), z) for z in (11.3, 14, 17.4, 21.4, 24.8, 27.2)]
    v = m.revolution("PalmeT", haut + [(.05, 27.6), (.05, 26.6)] + [(max(.05, r - .7), z - .2) for r, z in haut[::-1]], 24, 0, Y)
    m.teinter(v, "PalmeT", [degrade(melange(m.mat["PalmeT"], (90, 160, 52), (q.co.z - 17) / 9), max(0, min(1, (q.co.z - 11) / 17))) for q in v])
    for z in (13, 17, 21):
        m.bloc(0, Y, z - 2, z + 2, 1.5 * R(z), 1.5 * R(z))
    m.tour("Vivant", [(.4, -.4), (5.8, .5), (5.6, 1.1), (.02, 1.1)], 16, 0, Y)
    porte_fleur(m, Y - 9.9, .9, False)
    # écailles : violet en bas, turquoise, vert tendre en haut
    pas = 3.2 if m.lod else 1.55
    z = 26.6
    j = 0
    while z > 2.0:
        r = R(z)
        k = max(6, int(TAU * r / (pas * 1.35)))
        for q in range(k):
            a = TAU * (q + .5 * (j % 2)) / k
            if z < 14.2 and abs((math.degrees(a) - 270 + 180) % 360 - 180) < 27:
                continue
            d = Vector((math.cos(a), math.sin(a), 0))
            p = Vector((0, Y, z)) + d * (r + .25)
            bas = Vector((0, Y, z - pas * 1.6)) + d * (R(z - pas * 1.6) + .45)
            c = ("Violet", "Violet", "PalmeT", "PalmeT", "Turquoise", "Palme", "PalmeC", "PalmeC")[min(7, int(z / 3.4 + m.u(-.5, .5)))]
            m.feuille(c, p, bas - p, d, (bas - p).length * 1.15, pas * 1.5)
        z -= pas
        j += 1
    for a, z in ((228, 15.5), (312, 7.0), (15, 8.0), (150, 8.0), (270, 19.0)):
        w = math.radians(a)
        with m.a((R(z) + .45) * math.cos(w), Y + (R(z) + .45) * math.sin(w), z, a + 90):
            m.tour("Glass", [(.02, -.3), (1.35, -.3), (1.35, .3), (.02, .3)], 12, m=Matrix.Rotation(math.pi / 2, 4, "X"))
            m.anneau("Vivant", (0, -.4, 0), 1.6, .34, 12, 5, "Y")
            m.culm((-1.3, -.45, 0), (1.3, -.45, 0), .12, "Vivant", 0, 4), m.culm((0, -.45, -1.3), (0, -.45, 1.3), .12, "Vivant", 0, 4)
    # nœud, lianes d'acier et branche porteuse ancrée derrière
    for z, r in ((27.4, 1.4), (28.2, 1.2), (29.0, 1.0)):
        m.anneau("Osier", (0, Y, z), r, .34, 12, 5)
    m.liane([(0, Y, 27.0), (0, Y, 32.4)], .55, "Osier", 8)
    br = [(1.0, 10.2, -3), (1.6, 10.2, 6), (.6, 10.4, 15), (.2, 9.6, 24), (0, 6.2, 31.4), (0, 1.0, 33.0), (0, -3.6, 31.6), (.6, -6.4, 28.4)]
    m.liane(br, 1.15, "Vivant", 9, .5)
    m.bloc(1.2, 10.4, -3, 17, 2.0, 2.0)
    for p in ((.2, 8.0, 27), (0, 2.0, 33.2), (.4, -5.6, 29.6)):
        m.feuillettes(p, 30, 2.4, 2.8)
    for x, y, l in ((0, -5.0, 3.0), (-1.4, 4.4, 4.5)):
        m.lampe_resine(x, y, 31.4, l, 14)
    for i in range(3):
        a = 1.0 + .5 * i
        m.liane([(.3, 7 - i, 30.6), (8.6 * math.cos(a), Y + 8.6 * math.sin(a), 17 - i * 1.6)], .12, "Osier", 5)
    # marche ronde et dalles
    m.tour("WoodB", [(2.0, -3), (2.0, .45), (.02, .5)], 14, 0, Y - 9.3), m.bloc(0, Y - 9.3, -3, .5, 3.4, 3.4)
    for _ in range(10):
        a = m.u(0, TAU)
        m.coussin(6.5 * math.cos(a), Y + 6.5 * math.sin(a), 0, m.u(1.0, 1.8))
    m.point("seuil", 0, -11.6, .2)


# ================================================================================================= 3. la maison de bambou
BBA = (-11.0, 11.0, -5.4, 9.4)
BZ, BHM, BHF = 1.6, 14.0, 25.0


def b_toit(y):
    ym = (BBA[2] + BBA[3]) / 2
    return lerp(BHF, BHM, min(1.0, abs(y - ym) / (BBA[3] - ym)))


def toit_bambou(m, x0, x1, ya, za, yf, zf, pas=1.25):
    """Pan de tuiles de bambou fendu : un voligeage plein, puis des cannes alternées dans la pente."""
    d = Vector((0, yf - ya, zf - za)).normalized()
    n = Vector((1, 0, 0)).cross(d)
    if n.z < 0:
        n = -n
    A, B = Vector((0, ya, za)), Vector((0, yf, zf))
    bas = [tuple(Vector((x0, 0, 0)) + A), tuple(Vector((x1, 0, 0)) + A), tuple(Vector((x1, 0, 0)) + B), tuple(Vector((x0, 0, 0)) + B)]
    if (Vector(bas[1]) - Vector(bas[0])).cross(Vector(bas[2]) - Vector(bas[0])).dot(n) < 0:
        bas = [bas[1], bas[0], bas[3], bas[2]]
    m.hexa("Vannerie", bas, [tuple(Vector(p) + n * .3) for p in bas])
    k = max(2, int((x1 - x0) / (pas * (2.4 if m.lod else 1))))
    for i in range(k + 1):
        x = lerp(x0 + .3, x1 - .3, i / k)
        haut = i % 2
        q = n * (.62 if haut else .42)
        a = A + Vector((x, 0, 0)) + q - d * m.u(.2, .8)
        m.culm(a, B + Vector((x, 0, 0)) + q, (x1 - x0) / k * (.52 if haut else .56), "TuileV" if haut else "Tuile", 1, 6)
    for t in (.18, .62):
        p = A.lerp(B, t) + n * 1.25
        m.culm(p + Vector((x0 - .3, 0, 0)), p + Vector((x1 + .3, 0, 0)), .22, "Vivant", 2, 5)
    m._pan_col((x0, ya, za), (x1, ya, za), (x1, yf, zf), (x0, yf, zf), .9) if ya < yf else m._pan_col((x1, ya, za), (x0, ya, za), (x0, yf, zf), (x1, yf, zf), .9)


@modele("feuillancre_maison_bambou", "Maison de bambou fendu sur poteaux : galerie devant, volets levés sur béquilles, grand toit de cannes alternées, nattes et lanternes. Intérieur à part.",
        dict(BASE), emprise=(28.2, 24.2), visitable=True, interieur="feuillancre_maison_bambou_interieur", **MAISON)
def bambou(m):
    x0, x1, y0, y1 = BBA
    Z = BZ
    ym = (y0 + y1) / 2
    m.plancher_bas(-13.2, 13.2, -9.9, 10.2, Z)
    porte = (11 - LP / 2, 11 + LP / 2, Z, Z + HP)
    m.mur_bambou(BBA, "S", Z, BHM, portes=[porte], fen=[(2.2, 6.0, Z + 3.4, Z + 7.6), (16.0, 19.8, Z + 3.4, Z + 7.6)], dedans=True)
    m.mur_bambou(BBA, "N", Z, BHM, fen=[(4, 8, Z + 3.4, Z + 7.6), (14, 18, Z + 3.4, Z + 7.6)])
    for c in "EO":
        L = y1 - y0
        h = lambda x, c=c: b_toit((y0 + x) if c == "E" else (y1 - x)) - .1
        m.mur_bambou(BBA, c, Z, h, fen=[(L / 2 - 2, L / 2 + 2, Z + 3.4, Z + 7.6)])
    for x in (x0, x1):
        for y in (y0, y1):
            m.culm((x, y, -1), (x, y, BHM + .3), .7, "BambouV", 3, 8)
    p = (BHF - BHM) / (y1 - ym)
    toit_bambou(m, -13.3, 13.3, y0 - 4.4, BHM - 4.4 * p * .62, ym, BHF, 1.2)
    toit_bambou(m, -13.3, 13.3, y1 + 1.8, BHM - 1.8 * p, ym, BHF, 1.2)
    m.culm((-13.9, ym, BHF + .9), (13.9, ym, BHF + .9), .75, "BambouV", 4, 8)
    for x in (-13.2, 13.2):                                      # croisillons de faîtage et rives
        for s in (-1, 1):
            m.liane([(x, ym + s * 9.4, BHF - 9.4 * p + 1.0), (x, ym + s * 3, BHF - 2.0), (x, ym, BHF + .9), (x, ym - s * 1.8, BHF + 2.4), (x, ym - s * 2.2, BHF + 3.4)], .4, "Vivant", 6, .22)
    for x in (-12.6, -5.0, 5.0, 12.6):                           # poteaux de galerie
        m.culm((x, -9.4, Z), (x, -9.4, BHM - 3.0), .42, "BambouV", 2, 8)
        m.bloc(x, -9.4, Z, BHM - 3.0, .8, .8)
    m.culm((-13.2, -9.4, BHM - 3.1), (13.2, -9.4, BHM - 3.1), .35, "Vivant", 3, 6)
    m.garde([(-4.6, -9.5), (-12.9, -9.5), (-12.9, 9.9), (12.9, 9.9), (12.9, -9.5), (4.6, -9.5)], Z)
    for k, (y, z) in enumerate(((-10.3, 1.07), (-11.1, .54))):   # perron
        m.bx("WoodB", -4.2, y - .45, -3 if k else -3, 8.4, .95, z + 3, .02), m.bloc(0, y, -1, z, 8.4, .95)
    for x, c in ((-8.8, "Turquoise"), (8.8, "Safran")):          # nattes roulées à demi
        m.etoffe(x, -9.2, BHM - 3.3, 6.4, 2.4, c, 0, 2, .12)
        m.culm((x - 3.3, -9.2, BHM - 5.8), (x + 3.3, -9.2, BHM - 5.8), .28, "Vannerie", 0, 8)
    for x in (-4.0, 4.0):
        m.lampe_resine(x, -9.4, BHM - 3.3, 1.0, 14)
    m.jarre(10.8, -7.4, Z, 1.0, 2.2), m.jarre(-11.0, -7.6, Z, .8, 1.7, "Turquoise", False)
    for x, y, e in ((-11.4, -3.6, 1.0), (-11.6, -1.4, .8)):
        m.jarre(x, y, Z, e, 1.6 * e, "Terre", False)
    for i in range(12):
        m.orchidee(-12.9 + m.u(-.2, .2), -8 + i * .7, Z + 3.9 + m.u(-.2, .3), .8, ("Orchidee", "Safran")[i % 2])
    m.point("seuil", 0, -8.0, Z), m.point("galerie", -8.0, -7.6, Z)


@modele("feuillancre_maison_bambou_interieur", "Salle de la maison de bambou : nattes, table basse, coussins, hamac, étagères de jarres.", dict(DEDANS), groupe="feuillancre_maison_bambou",
        visitable=True, tri=14000, pieces=8, lods=(1,), emprise=(28, 24))
def bambou_int(m):
    x0, x1, y0, y1 = BBA
    z = BZ + .06
    m.bx("Sol", x0 + .7, y0 + .7, z - .16, x1 - x0 - 1.4, y1 - y0 - 1.4, .18)
    for i in range(1, 9):
        m.bx("Wood", x0 + .7, y0 + .7 + i * 1.5, z - .02, x1 - x0 - 1.4, .06, .05)
    m.plafond(x0 + .5, x1 - .5, y0 + .5, y1 - .5, 13.9, 4.4, .8, cle="Vannerie")
    for x, y, w, d, c in ((-4.0, 3.4, 8.0, 6.0, "Indigo"), (5.2, .2, 5.0, 8.0, "Turquoise")):
        m.bx(c, x - w / 2, y - d / 2, z, w, d, .1), m.bx("Safran", x - w / 2 + .6, y - d / 2 + .6, z + .02, w - 1.2, d - 1.2, .1)
    m.bc("WoodB", -4.0, 3.4, z + 1.5, 4.6, 2.8, .35)
    for sx in (-1.8, 1.8):
        for sy in (-1.0, 1.0):
            m.culm((-4.0 + sx, 3.4 + sy, z), (-4.0 + sx, 3.4 + sy, z + 1.4), .28, "Bambou", 0, 6)
    m.bloc(-4.0, 3.4, z, z + 1.7, 4.6, 2.8)
    m.jarre(-4.6, 3.6, z + 1.68, .45, 1.0, "Turquoise", False, False)
    for x in (-3.2, -5.6):
        m.tour("Terre", [(.3, 0), (.55, .35), (.45, .38), (.02, .2)], 8, x, 2.8, z + 1.68)
    for x, y, c in ((-7.2, 3.4, "Rouge"), (-4.0, 6.0, "Violet"), (-.9, 3.4, "Safran")):
        m.tour(c, [(.9, z), (1.15, z + .35), (.9, z + .65), (.02, z + .7)], 10, x, y)
    # hamac entre deux mâts
    for y in (-3.4, 6.0):
        m.culm((8.0, y, z), (8.0, y, 9.0), .4, "BambouV", 2, 8), m.bloc(8.0, y, z, 9, .8, .8)
    pts, F = [], []
    for j in range(9):
        t = j / 8
        for i in range(5):
            s = i / 4 - .5
            pts.append((8.0 + s * 3.6 * (.25 + math.sin(math.pi * t) * .75), -3.0 + 8.6 * t, 6.4 - 2.8 * math.sin(math.pi * t) + abs(s) * 1.4 * math.sin(math.pi * t)))
    F = [(j * 5 + i, j * 5 + i + 1, (j + 1) * 5 + i + 1, (j + 1) * 5 + i) for j in range(8) for i in range(4)]
    m.toile("Rouge", pts, F, .16)
    for y in (-3.0, 5.6):
        m.liane([(8.0, y, 6.4), (8.0, -3.4 if y < 0 else 6.0, 7.6)], .1, "Osier", 4)
    m.bloc(8.0, 1.3, z, 4.4, 3.4, 6.6)
    for zz in (3.6, 6.2):                                        # étagères au fond
        m.bc("WoodB", 1.6, y1 - 1.6, zz, 6.4, 1.3, .25)
        for i in range(5):
            m.jarre(-1.0 + i * 1.35, y1 - 1.6, zz + .12, m.u(.35, .55), m.u(.7, 1.4), ("Terre", "Indigo", "Safran", "Turquoise")[i % 4], False, False)
    m.bloc(1.6, y1 - 1.6, z, 6.4, 6.4, 1.3)
    for x, c in ((-6.8, "Violet"), (-2.8, "Turquoise")):
        m.etoffe(x, y1 - 1.0, 11.6, 3.2, 5.6, c, 0, 2, .12)
    m.jarre(-8.8, -2.6, z, 1.0, 2.2), m.jarre(-8.9, -.2, z, .7, 1.5, "Terre", False)
    m.lampe_resine(-4.0, 3.4, 13.0, 3.4, 22, 1.2, 1.3), m.lampe_resine(4.6, -1.0, 13.0, 2.6, 18, 1.0)
    m.point("entree", 0, -3.0, z), m.point("table", -1.0, .4, z), m.point("hamac", 5.0, 1.0, z)


# ================================================================================================= 4. la maison entre les racines
RV = [(-12.0, -3.0), (-11.4, 6.0), (-9.0, 12.4), (-5.0, 16.8), (0, 18.6), (5.0, 16.8), (9.0, 12.4), (11.4, 6.0), (12.0, -3.0)]


def zv(x):
    for (a, za), (b, zb) in zip(RV, RV[1:]):
        if x <= b:
            return lerp(za, zb, (x - a) / (b - a))
    return RV[-1][1]


@modele("feuillancre_maison_racine", "Au sol : voûte de mousse glissée entre deux racines géantes, façade de pierres moussues, porte ronde, lucarne et jarres.",
        dict(BASE, Vivant=(120, 90, 62)), emprise=(30.2, 28.2), **MAISON)
def racine(m):
    m.deforme = S.penche(14, .3, 18, .2, 7, portes=[(0, -9.4)])
    n = len(RV)
    for Y0, Y1, k, c in ((-8.6, 11.0, 1.0, "Mousse"),):
        ep = 1.1
        dedans = [(x * (1 - ep / 12.0), max(-3.0, z - ep)) for x, z in RV]
        prof = [(x, z) for x, z in RV] + dedans[::-1]
        K = len(prof)
        pts = [(x, y, z) for y in (Y0, Y1) for x, z in prof]
        F = [(i, K + i, K + (i + 1) % K, (i + 1) % K) for i in range(K)]
        for i in range(n - 1):                                   # les deux tranches de la voûte
            q = (i, i + 1, K - 2 - i, K - 1 - i)
            F += [q, tuple(K + j for j in q[::-1])]
        m.ajoute(c, pts, F)
    for s in (-1, 1):
        m.bloc(s * 10.6, 1.2, -3, 8, 1.8, 19.6)
    for (a, za), (b, zb) in zip(RV[1:-1], RV[2:-1]):
        m._pan_col((a, -8.6, za), (a, 11.0, za), (b, 11.0, zb), (b, -8.6, zb), .9) if a < 0 else m._pan_col((b, 11.0, zb), (b, -8.6, zb), (a, -8.6, za), (a, 11.0, za), .9)
    # façades de pierre, devant et derrière
    for y, t in ((-9.0, 1.2), (10.4, 1.0)):
        X = [-11.4, -9.0, -5.0, -3.3, 0, 3.3, 5.0, 9.0, 11.4]
        for a, b in zip(X, X[1:]):
            z0 = 10.6 if (y < 0 and a >= -3.3 and b <= 3.3) else -3.0
            m.hexa("Stone", [(a, y, z0), (b, y, z0), (b, y + t, z0), (a, y + t, z0)], [(a, y, zv(a) - .4), (b, y, zv(b) - .4), (b, y + t, zv(b) - .4), (a, y + t, zv(a) - .4)])
        if not m.lod:
            z = .6
            while z < 17:
                x = -11.0 + m.u(0, .8)
                while x < 11:
                    w = m.u(1.4, 2.5)
                    if z + .8 < zv(x + w / 2) - .8 and not (y < 0 and abs(x + w / 2) < 5.4 and z < 12.4):
                        m.galet("Stone", (x + w / 2, y if y < 0 else y + t, z), w * .95, 1.35, .45, 0 if y < 0 else 180)
                    x += w
                z += 1.4
    for s in (-1, 1):
        m.bloc(s * 7.3, -8.4, -3, 12, 7.8, 1.2)
    m.bloc(0, -8.4, 10.6, 16, 7, 1.2), m.bloc(0, 10.9, -3, 16, 22, 1.0)
    porte_fleur(m, -9.5, .1, False, arc=False)
    for i in range(19):                                          # couronne de claveaux ronde
        a = math.radians(-35 + 250 * i / 18)
        m.pierre("Stone", (4.7 * math.cos(a), -9.2, 5.6 + 5.6 * math.sin(a)), (1.5, 1.2, 1.3), 0, .1)
    m.anneau("Osier", (0, -9.5, 5.6), 4.0, .42, 20, 5, "Y", math.radians(-20), math.radians(200))
    for x, z in ((-7.6, 7.0), (7.6, 7.0), (0, 14.6)):            # fenêtres rondes
        with m.a(x, -9.35, z):
            m.tour("Glass", [(.02, -.2), (1.3, -.2), (1.3, .2), (.02, .2)], 12, m=Matrix.Rotation(math.pi / 2, 4, "X"))
            m.anneau("Vivant", (0, -.3, 0), 1.55, .34, 12, 5, "Y")
            m.culm((-1.3, -.35, 0), (1.3, -.35, 0), .12, "Vivant", 0, 4), m.culm((0, -.35, -1.3), (0, -.35, 1.3), .12, "Vivant", 0, 4)
    # les deux racines géantes
    for s, r0 in ((-1, 2.3), (1, 2.0)):
        m.liane([(s * 2.0, 13.0, 23.0), (s * 5.0, 7.0, 21.2), (s * 10.0, 0, 18.4), (s * 12.4, -5.6, 12.0), (s * 11.4, -9.4, 5.6), (s * 12.4, -11.3, -1.6)], r0, "Vivant", 10, 1.1)
        m.liane([(s * 2.0, 13.0, 23.0), (s * 1.4, 13.0, 14.0), (s * 4.0, 12.6, 6.0), (s * 6.0, 13.0, -2.0)], r0 * .8, "Vivant", 8, 1.0)
        m.liane([(s * 10.0, .5, 17.8), (s * 13.6, 4.0, 8.0), (s * 13.8, 7.0, -2.0)], 1.1, "Vivant", 7, .5)
        m.bloc(s * 11.9, -9.6, -3, 9, 2.6, 4.0), m.bloc(s * 11.6, -5.8, 7, 13, 2.4, 3.0)
    for _ in range(46):
        x, y = m.u(-10.5, 10.5), m.u(-8.6, 10.6)
        m.coussin(x, y, zv(x) - .25, m.u(1.0, 2.4), "Mousse", m.u(.5, 1.0))
    for x in (-9.0, -6.0, -2.5, 2.0, 5.5, 8.6):                  # frange sur la façade
        m.feuillettes((x, -9.2, zv(x) - .6), 9, 1.3, 1.6, ("Palme", "PalmeC", "Mousse"), True)
    for s in (-1, 1):                                            # flancs de la voûte envahis
        for i in range(34):
            x, y = s * m.u(9.2, 11.6), m.u(-8.0, 10.4)
            m.coussin(x - s * .35, y, zv(x) - .3, m.u(.7, 1.4), "Mousse", m.u(.4, .8))
            if i % 3 == 0:
                m.feuillettes((x, y, zv(x) + .2), 6, 1.0, 1.7, ("Palme", "PalmeC", "Mousse"), True)
    m.champignons(-11.6, -6.0, 6.5, -70, 3, 1.3, "Safran"), m.champignons(11.0, -8.4, 3.4, 60, 3, 1.1, "Rouge")
    m.lampe_resine(5.8, -10.2, 11.6, 1.0, 14)
    m.jarre(7.6, -11.0, 0, 1.1, 2.4), m.jarre(-7.4, -10.8, 0, .9, 1.9, "Terre", False)
    m.liane([(3.0, 4.0, 18.4), (3.4, 4.6, 22.0), (2.4, 4.4, 23.4)], .55, "Vannerie", 8)
    m.dalles([(0, -11.0, 1.7), (.6, -12.9, .8)])
    m.point("seuil", 0, -12.0, .2)


# ================================================================================================= 5. la maison du teinturier
@modele("feuillancre_maison_teinturier", "Atelier de teinture : cabane au toit de feuilles en auvent, cuves de couleurs dans la terrasse, hauts séchoirs d'étoffes qui gouttent.",
        dict(BASE), emprise=(30.2, 26.2), **MAISON)
def teinturier(m):
    Z = .6
    m.plancher_bas(-14.8, 14.8, -12.4, 12.4, Z)
    A = (-8.0, 8.0, -1.0, 9.6)
    HA, HB = 13.0, 17.0                                          # sablière avant, arrière
    porte = (8 - LP / 2, 8 + LP / 2, Z, Z + HP)
    m.mur_bambou(A, "S", Z, HA, portes=[porte], fen=[(1.0, 3.8, Z + 3.4, Z + 7.2), (12.2, 15.0, Z + 3.4, Z + 7.2)])
    m.mur_bambou(A, "N", Z, HB, fen=[(6, 10, Z + 3.6, Z + 7.8)])
    L = A[3] - A[2]
    m.mur_bambou(A, "E", Z, lambda x: lerp(HA, HB, x / L), fen=[(3.4, 6.8, Z + 3.4, Z + 7.2)])
    m.mur_bambou(A, "O", Z, lambda x: lerp(HB, HA, x / L))
    for x in (A[0], A[1]):
        for y, h in ((A[2], HA), (A[3], HB)):
            m.culm((x, y, -1), (x, y, h + .3), .65, "BambouV", 3, 8)
    pente = (HB - HA) / L

    def zt(y):
        return HA + (y - A[2]) * pente + .35
    for i, (x, w, c) in enumerate(((-7.4, 5.6, "Palme"), (-2.4, 6.0, "PalmeC"), (3.0, 6.0, "PalmeT"), (7.8, 5.2, "Palme"))):
        def f(u, v, x=x, w=w, i=i):
            y = lerp(12.2, -6.4, u)
            q = w * .5 * max(.04, math.sin(math.pi * min(.97, .1 + .86 * u))) ** .55
            return x + v * q * 1.15, y, zt(min(y, A[3])) + .45 + .25 * i % 2 - .9 * v * v - .35 * max(0, u - .8) * 8 + (.3 if i % 2 else 0)
        m.limbe(f, None, c, None, 10, 3, .35, 4)
    m.hexa("Vannerie", [(-9.0, -2.6, zt(-2.6) - .3), (9.0, -2.6, zt(-2.6) - .3), (9.0, 10.8, zt(10.8) - .3), (-9.0, 10.8, zt(10.8) - .3)],
           [(-9.0, -2.6, zt(-2.6)), (9.0, -2.6, zt(-2.6)), (9.0, 10.8, zt(10.8)), (-9.0, 10.8, zt(10.8))])
    m._pan_col((-9, -5, zt(-5)), (9, -5, zt(-5)), (9, 11, zt(11)), (-9, 11, zt(11)), 1.0)
    # cuves dans la terrasse
    for x, y, r, c in ((-11.0, -8.6, 2.5, "Rouge"), (-6.0, -9.8, 1.9, "Safran"), (11.2, -8.4, 2.6, "Indigo"), (6.4, -10.2, 1.7, "Violet"), (11.6, -2.6, 2.0, "Turquoise")):
        m.cuve(x, y, Z, r, 1.5, c)
        m.liane([(x - r * .5, y + .3, Z + 1.0), (x - r * 1.1, y - .2, Z + 4.6)], .16, "Wood", 5)
    # séchoirs : deux portiques hauts, étoffes sur trois niveaux
    for s in (-1, 1):
        X = s * 12.6
        for y in (.2, 11.4):
            m.culm((X, y, Z), (X - s * .3, y, 22.0 if y > 5 else 19.0), .5, "BambouV", 4, 8)
            m.bloc(X, y, Z, 14, 1.0, 1.0)
        for k, z in enumerate((18.2, 13.2)):
            m.culm((X - s * .1, -.6, z - .6), (X - s * .2, 12.4, z + 1.4), .3, "Vivant", 2, 6)
            for i in range(3):
                c = TEINTURES[(i + k * 2 + (s > 0)) % 5]
                m.etoffe(X - s * (.2 + .12 * k), 1.6 + i * 3.8, z - .15 + i * .6, 3.4, m.u(5.0, 8.4) if k else m.u(3.6, 4.8), c, 90, 2, .4, .12, 4)
    m.culm((-12.3, 11.4, 21.4), (12.3, 11.4, 21.4), .32, "Vivant", 4, 6)
    for i, c in enumerate(("Safran", "Rouge", "Turquoise", "Violet", "Indigo")):
        m.etoffe(-8.0 + i * 4.0, 11.6, 21.0, 3.4, m.u(2.4, 3.6), c, 0, 2, .35, .12, 2)
    m.garde([(-14.7, -3.0), (-14.7, 12.3), (14.7, 12.3), (14.7, -3.0)], Z)
    for x, c in ((-4.8, "Rouge"), (4.8, "Indigo")):
        m.lampe_resine(x, -3.4, zt(-3.4) - .3, 1.4, 14)
    m.jarre(-6.4, -3.0, Z, .9, 2.0, "Terre", False), m.jarre(6.6, -3.2, Z, .7, 1.6, "Terre", False)
    m.bx("WoodB", -3.6, -13.1, -3, 7.2, .8, 3.3), m.bloc(0, -12.8, -1, .3, 7.2, .8)
    m.point("seuil", 0, -5.0, Z), m.point("cuves", -3.0, -7.0, Z)


# ================================================================================================= 6. la maison sous une feuille
@modele("feuillancre_maison_feuille", "Une seule feuille géante sert de toit ; l'eau suit la nervure jusqu'à une jarre. Murs ronds de vannerie peinte.",
        dict(BASE), emprise=(28.2, 26.2), **MAISON)
def feuille_maison(m):
    base, pointe = Vector((-6.6, 10.4, 0)), Vector((8.0, -11.0, 0))
    axe = pointe - base
    L = axe.length
    axe.normalize()
    lat = Vector((-axe.y, axe.x, 0))

    def demi(u):
        return 12.2 * max(.03, math.sin(math.pi * min(.985, .1 + .9 * u))) ** .62

    def zm(u):
        return 22.8 - 1.0 * u - 9.0 * u ** 2.4

    def z_de(u, v):
        return zm(u) - 5.6 * abs(v) ** 1.8 * min(1, demi(u) / 12.2) + .25 * math.sin(u * 17) * abs(v)

    def f(u, v):
        p = base + axe * (L * u) + lat * (v * demi(u))
        return p.x, p.y, z_de(u, v)

    def sous(x, y):
        d = Vector((x, y, 0)) - base
        u = min(.98, max(.01, d.dot(axe) / L))
        return z_de(u, max(-1, min(1, d.dot(lat) / demi(u))))
    R = lambda z: interp([(7.8, 0), (8.6, 5), (8.2, 12), (7.6, 22)], z)
    cy = .2
    m.revolution("Stone", [(9.2, -3), (8.9, .5), (7.2, .5), (7.2, -3)], 20, 0, cy)
    m.bloc(0, cy, -3, .5, 13, 13)
    o = angle_porte(8.4)
    haut = lambda a: sous(8.0 * math.cos(math.radians(a)), cy + 8.0 * math.sin(math.radians(a))) - .35
    m.coque(R, .5, haut, .9, [(*o, 10.6)], "Vannerie", 30, 5, 0, cy)
    porte_fleur(m, cy - 8.7, .5, False, arc=False)
    m.liane([(-4.4, cy - 7.6, .5), (-4.3, cy - 8.4, 7.0), (-3.0, cy - 8.8, 10.8), (0, cy - 8.9, 11.6), (3.0, cy - 8.8, 10.8), (4.3, cy - 8.4, 7.0), (4.4, cy - 7.6, .5)], .5, "Vivant", 7)
    for i in range(14):                                          # montants et frise peinte
        a = TAU * i / 14 + .2
        if abs((math.degrees(a) - 270 + 180) % 360 - 180) < 30:
            continue
        x, y = 8.75 * math.cos(a), cy + 8.75 * math.sin(a)
        m.culm((x, y, -1), (x * .97, y * .97, haut(math.degrees(a)) + .2), .42, "Bambou", 2, 6)
        for k, c in enumerate(("Turquoise", "Safran", "Rouge")):
            b = a + TAU / 28
            m.pierre(c, (8.6 * math.cos(b), cy + 8.6 * math.sin(b), 8.6 - k * 1.1), (.8, .8, .8), math.degrees(b), .02)
    for a in (205, 335, 45, 130):
        w = math.radians(a)
        with m.a(8.7 * math.cos(w), cy + 8.7 * math.sin(w), 5.8, a + 90):
            m.bx("Glass", -1.2, -.2, -1.4, 2.4, .4, 2.8)
            m.anneau("Vivant", (0, -.3, 0), 1.75, .3, 4, 4, "Y", math.pi / 4, math.pi / 4 + TAU)
            m.culm((-1.2, -.4, 0), (1.2, -.4, 0), .12, "Vivant", 0, 4)
    m.limbe(f, None, "Palme", "PalmeC", 20, 6, .45, 8, False, .06, .8)
    m._col_surface(lambda s, v: f(v, 2 * s - 1), 4, 6, .9)
    q = [base - axe * 1.6, base - axe * 2.6, base - axe * 2.0]
    m.liane([(base.x, base.y, zm(0)), (q[0].x, q[0].y, zm(0) - .6), (-8.8, 11.8, 17), (-9.8, 11.4, 8), (-9.4, 11.2, -3)], .9, "Vivant", 9, 1.3)
    m.bloc(-9.4, 11.3, -3, 16, 2.2, 2.2)
    m.liane([(-9.4, 11.2, 15), (base.x + axe.x * 6, base.y + axe.y * 6, zm(.22) - .8)], .45, "Vivant", 6)
    # filet d'eau et jarre sous la pointe
    t = base + axe * L
    jx, jy = t.x - .2, t.y + .4
    m.jarre(jx, jy, 0, 1.9, 4.2)
    m.liane([(t.x, t.y, zm(1) - .4), (jx, jy, 8.4), (jx, jy, 4.0)], .13, "Eau", 5)
    for k in range(3):
        m.tour("Eau", [(.02, -.3), (.22, -.1), (.02, .35)], 6, jx + m.u(-.5, .5), jy + m.u(-.4, .4), 5.0 + k * 1.3)
    for x, y in ((-9.6, -5.0), (-10.8, -2.4)):
        m.jarre(x, y, 0, .9, 1.9, "Terre", False)
    m.lampe_resine(-6.2, -10.0, sous(-6.2, -10.0) - .4, 1.6, 16)
    for _ in range(18):
        a = m.u(0, TAU)
        if math.sin(a) < -.7:
            continue
        m.feuillettes((9.4 * math.cos(a), cy + 9.4 * math.sin(a), .5), 5, .9, 1.8)
    m.dalles([(0, -11.2, 1.6)])
    m.point("seuil", 0, -11.4, .2)


# ================================================================================================= 7. la maison à étages
@modele("feuillancre_maison_etages", "Trois petits logis décalés autour d'une branche, une jupe de feuilles à chacun, échelle dehors, toit pointu.",
        dict(BASE), emprise=(24.4, 24.4), **MAISON)
def etages(m):
    def logis(x, y, z0, z1, w, d, rz, porte=False, teinte="Bambou"):
        with m.a(x, y, 0, rz):
            A = (-w / 2, w / 2, -d / 2, d / 2)
            for c in "SENO":
                L = w if c in "SN" else d
                p = [(L / 2 - LP / 2, L / 2 + LP / 2, z0, z0 + HP)] if porte and c == "S" else []
                fen = [] if porte and c == "S" else [(L / 2 - 1.6, L / 2 + 1.6, z0 + 3.0, z0 + 6.6)]
                m.mur_bambou(A, c, z0, z1, portes=p, fen=fen, cle=teinte, pas=1.2, r=.48)
            for sx in (-1, 1):
                for sy in (-1, 1):
                    m.culm((sx * w / 2, sy * d / 2, z0 - .4), (sx * w / 2, sy * d / 2, z1 + .2), .55, "BambouV", 1, 7)
            m.bx("Sol", -w / 2 - .4, -d / 2 - .4, z0 - .45, w + .8, d + .8, .5)
    m.revolution("Stone", [(9.6, -3), (9.4, .5), (6.0, .5), (6.0, -3)], 8)
    m.bloc(0, -.6, -3, .5, 16, 13)
    logis(0, -.8, .5, 12.0, 15.0, 13.0, 0, True)
    with m.a(0, -.8):
        m.jupe(15.0, 13.0, 12.0, 2.0, 2.0, ("Palme", "PalmeC"))
    logis(2.0, .6, 13.2, 22.2, 12.6, 11.4, 13, teinte="Vannerie")
    with m.a(2.0, .6, 0, 13):
        m.jupe(12.6, 11.4, 22.2, 2.2, 2.0, ("PalmeT", "Palme"))
    logis(-1.2, .2, 23.4, 31.4, 10.4, 9.6, -12)
    with m.a(-1.2, .2, 0, -12):
        # toit pointu à quatre feuilles
        for k, c in enumerate(("Palme", "PalmeC", "PalmeT", "PalmeC")):
            with m.a(0, 0, 0, 90 * k):
                W = 7.2 if k % 2 == 0 else 7.7
                Dp = 7.4 if k % 2 == 0 else 6.9

                def f(u, v, W=W, Dp=Dp):
                    q = (1 - u ** 1.25) ** .9 if u < 1 else 0
                    return v * W * max(.02, q), -Dp * max(.02, q), lerp(30.6, 40.4, u) - .8 * v * v * (1 - u) + .25 * (k % 2)
                m.limbe(f, None, c, None, 8, 3, .4, 3)
        m.liane([(0, 0, 39.4), (.3, -.2, 41.0), (1.4, -.4, 41.6)], .5, "Vivant", 7, .15)
        m.bloc(0, 0, 31.4, 35, 9, 9)
    # la branche qui traverse tout
    m.liane([(-8.6, 8.6, -3), (-8.4, 8.4, 9), (-7.6, 7.6, 20), (-7.4, 5.6, 29), (-8.6, 4.0, 36), (-8.8, 2.0, 39.4)], 1.5, "Vivant", 10, .5)
    m.liane([(-7.8, 7.6, 21), (-1.0, 8.0, 24.0), (7.4, 7.4, 26.0), (9.0, 6.0, 29)], .85, "Vivant", 8, .3)
    for p in ((-8.8, 2.0, 39.0), (8.6, 6.0, 29.4), (-7.6, 7.0, 30)):
        m.feuillettes(p, 34, 1.5, 2.1)
    m.bloc(-8.4, 8.5, -3, 13, 2.6, 2.6)
    # échelle de cordes et balcon
    m.bx("WoodB", 7.0, -8.4, 12.8, 3.4, 6.4, .4), m.bloc(8.7, -5.2, 12.6, 13.2, 3.4, 6.4)
    m.garde([(7.2, -8.2), (10.4, -8.2), (10.4, -2.2)], 13.2, 3.2)
    for x in (7.6, 10.2):
        m.culm((x, -9.4, -1), (x, -8.3, 14.0), .28, "Bambou", 4, 6)
    for i in range(1, 12):
        m.culm((7.6, -9.4 + 1.1 * i / 13, -1 + 15 * i / 13), (10.2, -9.4 + 1.1 * i / 13, -1 + 15 * i / 13), .16, "Vivant", 0, 5)
    m.col_rampe((8.9, -9.4, 0), (8.9, -8.3, 13), 3.0, .6)
    for x, y, z, c in ((-6.0, -8.2, 11.0, "Rouge"), (6.6, -6.2, 21.4, "Safran")):
        m.lampe_resine(x, y, z, 1.6, 14)
    m.etoffe(2.0, -6.6, 21.4, 4.0, 4.2, "Turquoise", 13, 2, .3)
    m.jarre(-5.6, -8.6, 0, .9, 2.0), m.jarre(5.0, -9.4, 0, .7, 1.5, "Indigo", False)
    m.dalles([(0, -9.6, 1.8), (0, -11.2, .6)])
    m.point("seuil", 0, -10.0, .3)


# ================================================================================================= 8. la maison de soie
@modele("feuillancre_maison_soie", "Haute tente de soie à longs plis tendue sur un mât, fils jusqu'au garde-corps, cocons en grappes, murs bas tressés.",
        dict(BASE, Vannerie=(214, 196, 158)), emprise=(30.2, 24.2), **MAISON)
def soie(m):
    Z = .8
    m.plancher_bas(-14.8, 14.8, -11.6, 11.6, Z)
    A = (-9.4, 9.4, -5.6, 7.8)
    cy, RX, RY, ZE, ZP = 1.0, 12.8, 9.8, 11.4, 24.6

    def bord(a):                                                 # ellipse carrée : parapluie
        c, s = math.cos(a), math.sin(a)
        q = (abs(c / RX) ** 3 + abs(s / RY) ** 3) ** (-1 / 3)
        return q * c, q * s

    def toit(a, t):                                              # t = 0 au bord, 1 à la pointe
        x, y = bord(a)
        k = (1 - t)
        feston = .9 * abs(math.sin(a * 5)) * k
        return x * k, cy + y * k, ZE + (ZP - ZE) * t ** 1.55 + feston - .9 * k

    def sous(x, y):
        a = math.atan2((y - cy), x)
        bx_, by_ = bord(a)
        k = min(1.0, math.hypot(x, y - cy) / max(.1, math.hypot(bx_, by_)))
        return toit(a, 1 - k)[2]
    porte = (9.4 - LP / 2, 9.4 + LP / 2, Z, Z + HP)
    for c in "SENO":
        with cote(m, c, *A) as L:
            X = {"S": lambda x: (A[0] + x, A[2]), "E": lambda x: (A[1], A[2] + x), "N": lambda x: (A[1] - x, A[3]), "O": lambda x: (A[0], A[3] - x)}[c]
        h = lambda x, X=X: sous(*X(x)) - .1
        m.mur_bambou(A, c, Z, h, portes=[porte] if c == "S" else [], fen=[(1.2, 4.2, Z + 3.2, Z + 6.8), (14.6, 17.6, Z + 3.2, Z + 6.8)] if c == "S" else [(4.6, 8.8, Z + 3.2, Z + 6.8)],
                     pas=1.3, r=.34, cle="Vannerie" if False else "Bambou")
    n = 20 if not m.lod else (14 if m.lod == 1 else 10)
    nv = 6 if not m.lod else 3
    for i in range(n):                                           # fuseaux alternés
        a0, a1 = TAU * i / n, TAU * (i + 1) / n
        pts = [toit(a, j / nv * .985) for j in range(nv + 1) for a in (a0, (a0 + a1) / 2, a1)]
        F = [(j * 3 + k, j * 3 + k + 1, j * 3 + k + 4, j * 3 + k + 3) for j in range(nv) for k in range(2)]
        m.toile(("Soie", "SoieB", "Soie", "Violet")[i % 4], pts, F, .22)
        m.liane([toit(a0, j / 6 * .99) for j in range(7)], .17, "Osier", 4)
    for i in range(12):
        a0, a1 = TAU * i / 12, TAU * (i + 1) / 12
        m._pan_col(toit(a0, 0), toit(a1, 0), toit(a1, .5), toit(a0, .5), .5, n=2)
        m._pan_col(toit(a0, .5), toit(a1, .5), toit(a1, .97), toit(a0, .97), .5, n=1)
    m.culm((0, cy, ZP - 3), (0, cy, 25.6), .5, "BambouV", 2, 8)
    m.tour("Glow", [(.05, 25.4), (.6, 25.9), (.05, 26.0)], 8, 0, cy)
    for i in range(6):
        a = TAU * i / 6
        m.feuillettes((1.2 * math.cos(a), cy + 1.2 * math.sin(a), ZP - .6), 2, .3, 2.0, ("Rouge", "Safran"), True)
    # poteaux d'ancrage, garde-corps, fils de soie
    m.garde([(-4.4, -11.3), (-14.6, -11.3), (-14.6, 11.3), (14.6, 11.3), (14.6, -11.3), (4.4, -11.3)], Z)
    for x, y in ((-14.7, -11.3), (-14.7, 0), (-14.7, 11.3), (14.7, -11.3), (14.7, 0), (14.7, 11.3), (-4.4, -11.3), (4.4, -11.3), (0, 11.3)):
        a = math.atan2(y - cy, x)
        if abs(x) > 6 or y > 0:
            m.culm((x, y, Z + 3.6), (x, y, Z + 6.0), .22, "Bambou", 1, 6)
            for t, dz in ((.12, 0), (.55, 0)):
                q = Vector(toit(a + (0 if t < .3 else .12), t))
                m.liane([(x, y, Z + 5.8 - dz), tuple(q)], .075, "Soie", 4)
    for x, y, z, k in ((-12.6, -8.0, 11.2, 4), (12.4, -7.4, 11.0, 3), (-13.4, 6.0, 12.0, 3), (13.4, 7.4, 11.6, 4), (5.4, -8.6, 10.6, 3)):
        for i in range(k):
            px, py, l = x + m.u(-.9, .9), y + m.u(-.7, .7), m.u(.8, 3.2)
            m.liane([(px, py, z + .4), (px, py, z - l)], .05, "Soie", 4)
            m.cocon(px, py, z - l - .8, m.u(.6, 1.0), ("Soie", "SoieB", "Safran")[i % 3] if i else "Soie")
    for x in (-5.0, 5.0):
        m.lampe_resine(x, -8.2, sous(x, -8.2) - .4, 1.4, 14)
    for x, y in ((-11.4, -8.4), (11.6, 3.0)):                    # paniers de cocons
        m.tour("Osier", [(.9, Z), (1.3, Z + 1.4), (1.1, Z + 1.45)], 10, x, y), m.bloc(x, y, Z, Z + 1.5, 2.4, 2.4)
        for i in range(5):
            m.cocon(x + m.u(-.7, .7), y + m.u(-.7, .7), Z + 1.5, .45)
    m.bx("WoodB", -3.6, -12.1, -3, 7.2, .8, 3.4), m.bloc(0, -11.8, -1, .4, 7.2, .8)
    m.point("seuil", 0, -8.4, Z)


# ------------------------------------------------------------------------------------------------- planches et rendus
def temoin55():
    """Le personnage témoin du lanceur fait 5,2 : porté à 5,5 studs."""
    poser = S.poser

    def p(nom, meshes, M=None):
        r = poser(nom, meshes, M)
        if nom == "temoin":
            z0 = min(v.co.z for o in r[1] for v in o.data.vertices)
            for o in r[1]:
                for v in o.data.vertices:
                    v.co.z = z0 + (v.co.z - z0) * 5.5 / 5.2
        return r
    S.poser = p


temoin55()
TEMOINS = {"feuillancre_maison_nid_interieur": (1.8, -2.0, .55), "feuillancre_maison_bambou_interieur": (1.4, 1.6, 1.66), "auberge_feuillancre_interieur": (5.0, -2.0, 1.1),
           "halle_aux_encres": (6.0, -4.0, 1.0)}
_rendre = S.rendre


def _rendre_eclaire(chemin, cam, cible, focale=35, res=(1280, 720), ech=24, coupe=.1, expo=0.0, ortho=None):
    """Intérieurs : personnage et lumière d'appoint pour qu'ils se lisent sur la planche."""
    nom = next((n for n in TEMOINS if ("interieur" in n and n in os.path.basename(chemin)) or bpy.data.objects.get(n + "_")), None)
    nom = nom or CADRE.get("nom")
    if nom in TEMOINS:
        m = S.Modele("temoin", {"_ao": 0})
        x, y, z = TEMOINS[nom]
        m.tour("Rouge", [(.5, 0), (.75, 1.7), (.95, 3.6), (.55, 4.1), (.35, 4.3), (.6, 4.6), (.62, 5.1), (.3, 5.5)], 12, x, y, z)
        m.finir()
        _vm_poser = S.vers_meshes(m)
        S.poser("temoin_dedans", _vm_poser)
    if nom and "interieur" in nom:
        L = bpy.data.lights.new("appoint", "POINT")
        L.energy, L.color, L.shadow_soft_size = 2600, (1, .9, .76), 3.0
        o = bpy.data.objects.new("appoint", L)
        o.location = Vector(cam).lerp(Vector(cible), .25) + Vector((0, 0, 2.0))
        bpy.context.scene.collection.objects.link(o)
        expo = .5
    return _rendre(chemin, cam, cible, focale, res, ech, coupe, expo, ortho)


S.rendre = _rendre_eclaire
CADRE = {}


def composer_cadre(composer):
    def f(lot, vue):
        def v(nom, ang, ouvertes, chemin, res):
            CADRE["nom"] = nom
            vue(nom, ang, ouvertes, chemin, res)
            CADRE.pop("nom")
        vue.__globals__["ANGLES"].update(pied=(-30, 8, 1.2), biais=(36, 13, 1.25), dos=(148, 18, 1.3), droit_=(-6, 9, 1.2))
        composer(lot, v)
    return f


PL.composer = composer_cadre(PL.composer)
PL.VUES["1"] = (3, [("feuillancre_maison_nid", "pied", False), ("feuillancre_maison_goutte", "pied", False), ("feuillancre_maison_bambou", "pied", False),
                    ("feuillancre_maison_racine", "pied", False), ("feuillancre_maison_teinturier", "pied", False), ("feuillancre_maison_feuille", "pied", False),
                    ("feuillancre_maison_etages", "pied", False), ("feuillancre_maison_soie", "pied", False), ("feuillancre_maison_bambou", "biais", True),
                    ("feuillancre_maison_nid_interieur", "cam:-4.5;-7.4;9.5;2;3;4;17", False), ("feuillancre_maison_bambou_interieur", "cam:-8.6;-3.4;8.6;3;3.5;4;16", False),
                    ("feuillancre_maison_feuille", "dos", False)])
