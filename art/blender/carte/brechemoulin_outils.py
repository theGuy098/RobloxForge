"""Outils de Brèchemoulin, le bourg meunier : pierre blonde, crépi clair, tuiles canal poudrées de farine, volets bleu passé, girouettes.

S'appuie sur brechemoulin_socle.py et y ajoute : fondations qui s'enfoncent, appareil de pierre, arcs, génoises,
toits de tuiles canal, vantaux de porte en GLB séparés, collisions complètes, girouettes, sacs et charrettes.
Repère : 1 unité = 1 stud, Z vers le haut, façade vers -Y, sol à z = 0 (les fondations descendent dessous).
"""
import math
import os
import sys

import bpy
from mathutils import Matrix, Vector
from mathutils.geometry import tessellate_polygon

ICI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, ICI)
import brechemoulin_socle as O  # noqa: E402

D, lerp, TAU = O.D, O.lerp, math.tau
DOMAINE = "brechemoulin"
O.DOMAINE = DOMAINE
SORTIE = O.SORTIE = os.path.join(O.ART, "export", "carte", DOMAINE)
APERCU = O.APERCU
BROUILLON = O.BROUILLON = os.environ.get("BM_BROUILLON", "/tmp/claude-0/s/466780341681/scratchpad/brechemoulin")
FARINE = (240, 233, 216)
O.MOUSSE, O.HUMIDE = FARINE, (236, 226, 202)          # ici, ni mousse ni humidité : la farine se pose sur les toits et au pied des murs
BIOMES = ["bocage_agricole", "prairie_vallonnee"]

TEINTES = dict(
    Wall=(238, 223, 190), WallB=(244, 236, 216), Stone=(222, 192, 138), StoneB=(236, 212, 164), StoneC=((206, 168, 112), "Stone"), StoneD=((214, 196, 160), "Stone"),
    Charbon=((58, 52, 50), "Stone"), Roof=(212, 158, 116), RoofB=(192, 128, 92), RoofC=((226, 186, 146), "Roof"),
    Wood=(112, 84, 60), WoodB=((168, 134, 94), "Wood"), Sol=((160, 126, 88), "Wood"), Trim=((70, 72, 78), "Wood"), Etain=((160, 166, 172), "Wood"),
    Cuivre=((186, 116, 72), "Roof"), Accent=((128, 160, 186), "Wood"), AccentC=((104, 138, 168), "Wood"), Or=((214, 170, 82), "Wood"),
    AccentB=((112, 146, 178), "Cloth"), Cloth=((232, 220, 192), "Cloth"), ClothB=((206, 186, 148), "Cloth"), Farine=((248, 244, 232), "Cloth"), Paille=((214, 182, 112), "Cloth"),
    Ble=((226, 184, 92), "Cloth"), Pain=((198, 138, 72), "Cloth"), Papier=((240, 216, 168), "Cloth"), Cuir=((124, 82, 54), "Cloth"), Rouge=((176, 84, 66), "Cloth"),
    Foliage=((112, 132, 78), "Cloth"), FoliageB=((150, 164, 104), "Cloth"), Fleur=((138, 120, 186), "Cloth"), Terre=((150, 122, 88), "Stone"),
    Glass=(255, 214, 142), Glow=((255, 190, 104), "Glass"),
    _matieres=dict(Wall=("Plaster", "platre"), Stone=("Limestone", "pierre_taille"), Roof=("Slate", "torchis"), Wood=("Wood", "bois"), Cloth=("Fabric", None),
                   Trim=("Metal", "metal_martele"), Glass=("Glass", None), Glow=("Neon", None), WoodB=("WoodPlanks", "parquet"), Papier=("SmoothPlastic", None),
                   Rock=("Limestone", "pierre_lisse"), Brume=("SmoothPlastic", None)),
    _mousse=.12, _usure=1.0, _ao=.55)


def teintes(**kw):
    """Teintes communes, avec des changements ; `pieces=dict(Trim="Trim")` sort une teinte dans sa propre pièce."""
    r = dict(TEINTES)
    for k, p in kw.pop("pieces", {}).items():
        v = r[k]
        r[k] = ((v[0] if isinstance(v[0], tuple) else v), p)
    r.update(kw)
    return r


# bâtiments uniques et intérieurs : huit pièces (métal et planches à part)
UNIQUE = dict(Trim="Trim", Etain="Trim", Or="Trim", WoodB="WoodB", Sol="WoodB", Accent="WoodB", AccentC="WoodB")
INTERIEUR = dict(UNIQUE, Glow="Glow", Glass="Glow", Cuivre="Trim", Wall="Stone", WallB="Stone", Accent="WoodB")
# intérieurs de maison, six pièces : Stone, Wood, WoodB, Trim, Cloth, Glow
INTERIEUR_MAISON = INTERIEUR


def decoupe(poly):
    """Triangles d'un contour, même creux, tous tournés dans le sens direct."""
    T = []
    for t in tessellate_polygon([[Vector((x, z, 0)) for x, z in poly]]):
        a, b, c = (poly[i] for i in t)
        k = (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
        if abs(k) > 1e-9:
            T.append(tuple(t) if k > 0 else tuple(t)[::-1])
    return T


# modèles dont les feuilles, les fleurs et les armoires sont fermées (les autres passent verifier_faces tels quels)
FERMES = {"maison_meuniere_interieur", "maison_des_veilleurs_interieur", "maison_longue"}


class Modele(O.Modele):
    prof = 3.0

    def __init__(self, *a, **k):
        super().__init__(*a, **k)
        self.vantaux = {}            # nom -> (largeur, hauteur, teinte, style)
        self.posees = set()
        self.post = {}               # pièce -> fonction(sommets) = facteurs de couleur ajoutés après peinture

    def poutre(self, cle, a, b, w, h=None, **k):
        """Comme le socle, mais une pièce déjà posée au même endroit n'est pas doublée (deux poteaux confondus se noircissent)."""
        q = tuple(round(c, 1) for p in (a, b) for c in self.T @ Vector(p))
        c = (cle, *sorted((q[:3], q[3:])), round(w, 1))
        if c in self.posees:
            return None
        self.posees.add(c)
        return super().poutre(cle, a, b, w, h, **k)

    # ------------------------------------------------------------ volumes fermés (tools/verifier_faces.py)
    def feuille(self, cle, p, d, nor, lg, la):
        """Feuille pleine : quatre faces fermées autour du pli, autant de triangles que les deux faces du socle."""
        if self.nom not in FERMES:
            return super().feuille(cle, p, d, nor, lg, la)
        p, d, nor = Vector(p), Vector(d).normalized(), Vector(nor).normalized()
        s = d.cross(nor).normalized() * la / 2
        mil = p + d * lg * .5 + nor * lg * .08
        self.ajoute(cle, [tuple(p), tuple(mil + s), tuple(p + d * lg), tuple(mil - s)], ((0, 2, 1), (0, 3, 2), (0, 1, 3), (1, 2, 3)))

    def fleur(self, p, r, cle="Fleur"):
        """Corolle pleine : un dos derrière les cinq pétales."""
        if self.nom not in FERMES:
            return super().fleur(p, r, cle)
        p, d = Vector(p), Vector((self.u(-.4, .4), -.8, .7)).normalized()
        s = d.orthogonal().normalized()
        q = d.cross(s)
        P = [tuple(p + d * r * .5), tuple(p - d * r * .3)] + [tuple(p + (s * math.cos(TAU * i / 5) + q * math.sin(TAU * i / 5)) * r) for i in range(5)]
        self.ajoute(cle, P, [f for i in range(5) for f in ((0, i + 2, (i + 1) % 5 + 2), (1, (i + 1) % 5 + 2, i + 2))])

    def armoire(self, x, y, z=0.0, rz=0.0, w=4.6, h=7.4, d=1.9, cle="WoodB"):
        """L'armoire du socle, avec un dessus : sa corniche était ouverte vers le haut."""
        super().armoire(x, y, z, rz, w, h, d, cle)
        if self.nom in FERMES:
            with self.a(x, y, z, rz):
                self.bc("Wood", 0, 0, h + .57, w + 1.04, d + 1.04, .14)

    # ------------------------------------------------------------ finition : le sol est à z = 0, les fondations dessous
    def finir(self, plafond=None, couleurs=None):
        for bm in self.groupes.values():
            for v in bm.verts:
                if self.deforme:
                    v.co = self.deforme(v.co)
                v.co.z = max(-self.prof, v.co.z) + self.prof
        self.deforme = None
        return super().finir(plafond, couleurs)

    def _peindre(self, ilots, couleurs):
        hors_sol = self.prof > 5                # pièce suspendue : ni sol ni ombre du sol, on remet l'origine après la peinture
        for i in ilots if not hors_sol else ():
            for v in i[1]:
                v.z -= self.prof
        r = super()._peindre(ilots, couleurs)
        if hors_sol:
            self.mailles = {p: ([(x, y, z - self.prof) for x, y, z in q[0]], *q[1:]) for p, q in self.mailles.items()}
        for p, f in self.post.items():
            if p in self.mailles:
                P, F, C, a, b = self.mailles[p]
                self.mailles[p] = (P, F, O.np.clip(C * f(P), 0, 1), a, b)
        return r

    # ------------------------------------------------------------ formes
    def tour(self, cle, profil, n=16, x=0.0, y=0.0, z=0.0, module=None, bouchons=True, m=None):
        """Révolution toujours fermée : profil bouclé = tore, bouts fins = bouchés."""
        if profil[0] == profil[-1] and len(profil) > 3:
            n = max(6, n // 2) if self.lod else n
            Q = profil[:-1]
            k = len(Q)
            M = Matrix.Translation((x, y, z)) @ (m or Matrix.Identity(4))
            P = [tuple(M @ Vector((r * math.cos(TAU * i / n), r * math.sin(TAU * i / n), h))) for i in range(n) for r, h in Q]
            return self.ajoute(cle, P, [(i * k + j, (i + 1) % n * k + j, (i + 1) % n * k + (j + 1) % k, i * k + (j + 1) % k) for i in range(n) for j in range(k)])
        super().tour(cle, profil, n, x, y, z, module, True, m)

    def toile(self, cle, pts, faces, ep=.09):
        """Nappe mince fermée : deux peaux et un ourlet."""
        P = [Vector(p) for p in pts]
        N = [Vector() for _ in P]
        bord = {}
        for f in faces:
            for a, b in zip(f, f[1:] + f[:1]):
                bord[(a, b)] = 1
            o = sum((P[a] for a in f), Vector()) / len(f)
            n = sum(((P[a] - o).cross(P[b] - o) for a, b in zip(f, f[1:] + f[:1])), Vector())
            for a in f:
                N[a] += n
        N = [n.normalized() if n.length > 1e-9 else Vector((0, 0, 1)) for n in N]
        k = len(P)
        Q = [tuple(p + n * ep / 2) for p, n in zip(P, N)] + [tuple(p - n * ep / 2) for p, n in zip(P, N)]
        F = [tuple(f) for f in faces] + [tuple(i + k for i in f)[::-1] for f in faces]
        F += [(a + k, b + k, b, a) for a, b in bord if (b, a) not in bord]
        self.ajoute(cle, Q, F)

    def plaque(self, cle, poly, ep=.14, m=None):
        """Silhouette découpée [(x, z)], épaisse le long de Y."""
        n = len(poly)
        P = [(x, y, z) for y in (-ep / 2, ep / 2) for x, z in poly]
        T = decoupe(poly)
        s = 1 if sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(poly, poly[1:] + poly[:1])) > 0 else -1
        F = T + [tuple(i + n for i in t[::-1]) for t in T] + [(i, i + n, (i + 1) % n + n, (i + 1) % n)[::s] for i in range(n)]
        with self.a(m=m or Matrix.Identity(4)):
            self.ajoute(cle, P, F)

    def anneau_plat(self, cle, r0, r1, z0, z1, a0=0.0, a1=360.0, n=None, jeu=0.0, col=False, x=0.0, y=0.0):
        """Secteur d'anneau plein (degrés), en planches rayonnantes si jeu > 0."""
        n = n or max(1, round((a1 - a0) / 15))
        for i in range(n):
            a, b = math.radians(lerp(a0, a1, i / n) + jeu), math.radians(lerp(a0, a1, (i + 1) / n) - jeu)
            q = [(x + r * math.cos(t), y + r * math.sin(t)) for r, t in ((r0, a), (r1, a), (r1, b), (r0, b))]
            dz = self.u(-.04, .04) if jeu else 0
            self.hexa(cle, [(*p, z0) for p in q], [(*p, z1 + dz) for p in q])
        if col:
            self.col_anneau(r0, r1, z0, z1, a0, a1, x, y)

    def col_anneau(self, r0, r1, z0, z1, a0=0.0, a1=360.0, x=0.0, y=0.0, pas=15):
        n = max(1, round((a1 - a0) / pas))
        for i in range(n):
            t = math.radians(lerp(a0, a1, (i + .5) / n))
            d = math.radians((a1 - a0) / n) / 2
            rm = (r0 + r1) / 2
            self.col((x + rm * math.cos(t), y + rm * math.sin(t), (z0 + z1) / 2), (2 * rm * math.tan(d) * 1.01, r1 - r0, z1 - z0), math.degrees(t) + 90)

    def col_disque(self, r, z0, z1, x=0.0, y=0.0):
        """Octogone inscrit dans un cercle : quatre boîtes tournées."""
        for k in range(4):
            self.col((x, y, (z0 + z1) / 2), (2 * r * .924, 2 * r * .383, z1 - z0), 45 * k)

    # ------------------------------------------------------------ maçonnerie
    def appareil(self, x0, x1, z0, z1, ouv=(), dens=.3, h=1.35, saillie=.13, tons=("Stone", "StoneB", "StoneC", "StoneD"), plaques=True):
        """Pierres de taille en léger relief sur un parement (repère du mur), par plaques : le reste est la texture ou le crépi."""
        if self.lod:
            return
        gr = Vector((self.u(0, 90), self.u(0, 90), 0))
        nb = max(1, round((z1 - z0) / h))
        h = (z1 - z0) / nb
        for j in range(nb):
            x, z = x0 - self.u(0, 1.4), z0 + j * h
            while x < x1 - .3:
                w = self.u(1.5, 3.3)
                a, b = max(x, x0), min(x + w, x1)
                x += w
                if b - a < .7 or any(a < o[1] + .55 and b > o[0] - .55 and z < o[3] + .6 and z + h > o[2] - .3 for o in ouv):
                    continue
                k = O.noise.noise(Vector(((a + b) * .09, z * .13, 0)) + gr) if plaques else self.u(-.5, .5)
                if k < .5 - dens * 1.25 + self.u(-.12, .12):
                    continue
                s = saillie * self.u(.6, 1.5)
                g, e = .04, .09
                P = [(a + g, .05, z + g), (b - g, .05, z + g), (b - g, .05, z + h - g), (a + g, .05, z + h - g)]
                Q = [(a + e, -s, z + e), (b - e, -s, z + e), (b - e, -s, z + h - e), (a + e, -s, z + h - e)]
                self.ajoute(self.rng.choice(tons), P + Q, ((0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)))

    def encadrement(self, x0, x1, z0, z1, cle="StoneB", l=.8, s=.22, appui=True, cintre=.45):
        """Jambages harpés, linteau en arc surbaissé et appui de pierre autour d'une ouverture (repère du mur)."""
        if self.lod:
            return self.bc(cle, (x0 + x1) / 2, .05, z1 + .5, x1 - x0 + 2 * l, .5, 1)
        for q, d in ((x0, -1), (x1, 1)):
            z, i = z0, self.rng.randrange(2)
            while z < z1 - .15:
                h = min(self.u(1.0, 1.5), z1 - z)
                w = l * (1.35 if i % 2 else .85)
                self.bx(cle, q - (w if d < 0 else 0), -s, z + .02, w, s + .3, h - .04, g=.025)
                z, i = z + h, i + 1
        n = max(3, 2 * round((x1 - x0) / 2.4) + 1)
        a, b = x0 - l * .8, x1 + l * .8
        for i in range(n):
            t0, t1 = i / n, (i + 1) / n
            bas = [cintre * (1 - (2 * t - 1) ** 2) if cintre else 0 for t in (t0, t1)]
            X0, X1 = lerp(x0 - .1, x1 + .1, t0), lerp(x0 - .1, x1 + .1, t1)
            Y0, Y1 = lerp(a, b, t0), lerp(a, b, t1)
            k = 1.18 if i == n // 2 else 1.0
            zz = [z1 + 1.0 * k + b_ for b_ in bas]
            sa = s * (1.35 if i == n // 2 else 1)
            p = [(X0 + .03, z1 - .02), (X1 - .03, z1 - .02), (Y1 - .03, zz[1]), (Y0 + .03, zz[0])]
            self.ajoute(cle, [(x, y, z) for y in (-sa, .3) for x, z in p], ((0, 1, 2, 3), (7, 6, 5, 4), (4, 5, 1, 0), (5, 6, 2, 1), (6, 7, 3, 2), (7, 4, 0, 3)))
        if appui:
            self.bc(cle, (x0 + x1) / 2, -.2, z0 - .18, x1 - x0 + 1.5, 1.0, .36, g=.03)

    def chaine(self, x, y, z0, z1, l=1.7, cle="StoneB"):
        """Chaîne d'angle : grands blocs harpés."""
        if self.lod:
            return self.bc(cle, x, y, (z0 + z1) / 2, l, l, z1 - z0)
        z, i = z0, 0
        while z < z1 - .2:
            h = min(self.u(1.4, 2.3), z1 - z)
            a, b = (l * 1.4, l * .95) if i % 2 else (l * .95, l * 1.4)
            self.bc(cle if self.rng.random() < .7 else "StoneD", x, y, z + h / 2, a * self.u(.92, 1.06), b * self.u(.92, 1.06), h * .97, g=.05)
            z, i = z + h, i + 1

    def arc(self, x0, x1, zs, t=1.2, cle="StoneB", mur="Stone", n=9, ep=1.0, s=.2, fleche=None):
        """Arc sur une ouverture rectangulaire [x0, x1] x [.., zs + flèche] : écoinçons pleins et claveaux des deux côtés du mur. Rend le haut."""
        r = (x1 - x0) / 2
        f = fleche or r
        c = (x0 + x1) / 2
        n = 5 if self.lod else n
        P = [(c - r * math.cos(math.pi * i / n), zs + f * math.sin(math.pi * i / n)) for i in range(n + 1)]
        for cote in (0, 1):                                  # écoinçons : un éventail par demi-arc
            Q = [p for p in P if (p[0] <= c + 1e-6 if cote == 0 else p[0] >= c - 1e-6)]
            if n % 2:
                Q = Q + [(c, zs + f)] if cote == 0 else [(c, zs + f)] + Q
            coin = (x0, zs + f) if cote == 0 else (x1, zs + f)
            poly = [coin] + (Q if cote == 0 else Q)
            m_ = len(poly)
            self.ajoute(mur, [(x, y, z) for y in (.02, t - .02) for x, z in poly], [f for i in range(1, m_ - 1) for f in ((0, i, i + 1), (m_, m_ + i + 1, m_ + i))] + [(i, i + m_, (i + 1) % m_ + m_, (i + 1) % m_) for i in range(m_)])
        if self.lod:
            return zs + f
        for i in range(n):
            k = 1.25 if i == n // 2 else 1
            q = []
            for a, e in ((i, 0), (i + 1, 0), (i + 1, ep * k), (i, ep * k)):
                an = math.pi * (a + (.02 if a == i else -.02)) / n
                q.append((c - (r + e - .06) * math.cos(an), zs + (f + e - .06) * math.sin(an)))
            self.ajoute(cle if i % 2 else "Stone", [(x, y, z) for y in (-s * k, t + s * .5) for x, z in q],
                        ((0, 1, 2, 3), (7, 6, 5, 4), (4, 5, 1, 0), (5, 6, 2, 1), (6, 7, 3, 2), (7, 4, 0, 3)))
        return zs + f

    def genoise(self, x0, x1, z, rangs=2, y=0.0, pas=1.5):
        """Corniche de tuiles rondes sous l'égout (repère du mur) : la marque des toits du bourg."""
        if self.lod:
            return self.bx("RoofB", x0, y - .35 * rangs, z - .7 * rangs, x1 - x0, .35 * rangs + .2, .7 * rangs)
        for k in range(rangs):
            zz, s = z - .72 * (rangs - k), .5 * (k + 1)
            self.bx("StoneB", x0, y - s + .12, zz + .5, x1 - x0, s + .1, .2)
            n = max(1, round((x1 - x0) / pas))
            w = (x1 - x0) / n
            for i in range(n):
                c, r = x0 + (i + .5) * w, w * .47
                A = [(c - r * math.cos(math.pi * q / 4), zz + r * .72 * math.sin(math.pi * q / 4)) for q in range(5)]
                P = [(a, yy, b) for yy in (y - s, y + .1) for a, b in A]
                self.ajoute(self.rng.choice(("Roof", "RoofB", "RoofC")), P, [(0, 1, 2, 3, 4), (9, 8, 7, 6, 5)] + [(q + 5, q + 6, q + 1, q) for q in range(4)] + [(4, 9, 5, 0)])

    # ------------------------------------------------------------ toits de tuiles canal
    def pan(self, e0, e1, r1, r0, larg=1.9, rang=2.5, epais=.35, col=True, sous="Wood", trou=None, autre=.3):
        self.versant(e0, e1, r1, r0, rang, larg, ep=.3, sous=sous, epais=epais, forme="tuile", trou=trou, autre=autre)
        if col:
            e0, e1, r1, r0 = (Vector(p) for p in (e0, e1, r1, r0))
            n = (e1 - e0).cross(r0 - e0).normalized() * (epais + .45)
            w = max((e1 - e0).length, (r1 - r0).length)
            self.col_rampe(tuple((e0 + e1) / 2 + n), tuple((r0 + r1) / 2 + n), w, epais + .5)

    def faite(self, a, b, r=.75, cle="RoofB"):
        """Faîtage ou arêtier : tuiles rondes à recouvrement, scellées au mortier."""
        a, b = Vector(a), Vector(b)
        d = (b - a)
        L = d.length
        d.normalize()
        s = d.cross(Vector((0, 0, 1))).normalized()
        u = s.cross(d)
        n = 1 if self.lod else max(1, round(L / 1.9))
        if not self.lod:
            self.poutre("StoneB", tuple(a - u * .1), tuple(b - u * .1), r * 1.9, .5, g=.05)
        for i in range(n):
            p, q = a + d * (L * i / n - .1), a + d * (L * (i + 1) / n + .18)
            k0, k1 = r * self.u(.97, 1.08), r * .86
            A = [(math.cos(math.pi * j / 4), .85 * math.sin(math.pi * j / 4) - .1) for j in range(5)]
            P = [tuple(o + s * x * k + u * (y * k + .12)) for o, k in ((p, k0), (q, k1)) for x, y in A]
            self.ajoute(cle if self.rng.random() < .6 else "Roof", P, [(0, 1, 2, 3, 4), (9, 8, 7, 6, 5)] + [(j + 5, j + 6, j + 1, j) for j in range(4)] + [(4, 9, 5, 0)])

    def cales(self, a, b, n=4):
        """Grosses pierres posées sur les tuiles contre le vent, le long de a -> b."""
        for i in range(0 if self.lod else n):
            p = Vector(a).lerp(Vector(b), (i + self.u(.25, .75)) / n)
            self.pierre(self.rng.choice(("Stone", "StoneD", "StoneB")), tuple(p + Vector((0, 0, .5))), (self.u(1.0, 1.7), self.u(.8, 1.2), self.u(.7, 1.0)), self.u(0, 90))

    def toit2(self, x0, x1, y0, y1, ze, zf, deb=1.1, debp=.5, yf=None, bord="genoise", t=1.2, col=True, trou=None, cales=True, larg=1.9, rang=2.5):
        """Toit bas à deux pans de tuiles canal, faîtage le long de X ; bord : genoise (long pan) ; debp < 0 : le toit bute contre des pignons levés."""
        yf = (y0 + y1) / 2 if yf is None else yf
        pa, pb = (zf - ze) / (yf - y0), (zf - ze) / (y1 - yf)
        X0, X1 = x0 - debp, x1 + debp
        A, B = (y0 - deb, ze - deb * pa), (y1 + deb, ze - deb * pb)
        self.pan((X0, A[0], A[1]), (X1, A[0], A[1]), (X1, yf, zf), (X0, yf, zf), larg, rang, col=col, trou=trou)
        self.pan((X1, B[0], B[1]), (X0, B[0], B[1]), (X0, yf, zf), (X1, yf, zf), larg, rang, col=col)
        self.faite((X0 - .1, yf, zf + .75), (X1 + .1, yf, zf + .75))
        if bord == "genoise":
            with self.a((x0 + x1) / 2, y0):
                self.genoise(-(x1 - x0) / 2, (x1 - x0) / 2, ze - deb * pa * .8)
            with self.a((x0 + x1) / 2, y1, 0, 180):
                self.genoise(-(x1 - x0) / 2, (x1 - x0) / 2, ze - deb * pb * .8)
        else:
            n = 0 if self.lod else max(2, round((x1 - x0) / 2.6))
            for i in range(n + 1 if n else 0):
                x = lerp(x0 + .3, x1 - .3, i / n)
                for (y, z), p, s in ((A, pa, 1), (B, pb, -1)):
                    self.poutre("Wood", (x, y + s * .2, z - .22 + .2 * p), (x, y + s * (deb + .8), z - .22 + (deb + .8) * p), .42, .5)
        if cales:
            for (y, z), p, s in ((A, pa, 1), (B, pb, -1)):
                self.cales((X0 + 1, y + s * 1.4, z + 1.4 * p + .3), (X1 - 1, y + s * 1.4, z + 1.4 * p + .3), max(2, int((x1 - x0) / 7)))
        return A, B

    def croupe_tuiles(self, x0, x1, y0, y1, ze, zf, deb=1.2, retrait=None, col=True):
        """Quatre pans de tuiles canal ; retrait = moitié de la longueur pour une pointe."""
        ym = (y0 + y1) / 2
        X0, X1, Y0, Y1 = x0 - deb, x1 + deb, y0 - deb, y1 + deb
        r = retrait if retrait is not None else (Y1 - Y0) / 2
        a, b = (X0 + r, ym, zf), (X1 - r, ym, zf)
        zb = ze - deb * (zf - ze) / (ym - y0)
        c = [(X0, Y0, zb), (X1, Y0, zb), (X1, Y1, zb), (X0, Y1, zb)]
        for p in ((c[0], c[1], b, a), (c[2], c[3], a, b), (c[1], c[2], b, b), (c[3], c[0], a, a)):
            self.pan(*p, col=False)
        up = Vector((0, 0, .62))
        for p, q in ((c[0], a), (c[1], b), (c[2], b), (c[3], a)):
            self.faite(tuple(Vector(p) + up * 1.2), tuple(Vector(q) + up * 1.2), .7)
        if b[0] - a[0] > .5:
            self.faite((a[0], ym, zf + .75), (b[0], ym, zf + .75))
        if col:                                              # gradins inscrits dans le toit
            k = max(3, round((zf - zb) / 1.6))
            for i in range(k):
                u, h = (i + .5) / k, (zf - zb) / k
                dx0, dx1 = lerp(X0, a[0], u), lerp(X1, b[0], u)
                self.col(((dx0 + dx1) / 2, ym, zb + h * (i + .5) + .6), (max(.6, dx1 - dx0), max(.6, lerp(Y1 - Y0, 0, u)), h))
        for y, rz in ((y0, 0), (y1, 180)):
            with self.a((x0 + x1) / 2, y, 0, rz):
                self.genoise(-(x1 - x0) / 2, (x1 - x0) / 2, zb + .25)
        for x, rz in ((x1, 90), (x0, -90)):
            with self.a(x, ym, 0, rz):
                self.genoise(-(y1 - y0) / 2, (y1 - y0) / 2, zb + .25)
        return zb

    def cone_tuiles(self, r, z0, z1, x=0.0, y=0.0, cle="Roof", cle2="RoofB", forme="ecaille", bombe=0.0, col=True, rang=1.9, larg=1.7, n=16):
        """Toit conique d'une tour ; bombe > 0 : un peu ventru."""
        def f(s, v):
            a = TAU * s
            k = (1 - v) + bombe * math.sin(math.pi * v)
            return x + max(.05, r * k) * math.cos(a), y + max(.05, r * k) * math.sin(a), lerp(z0, z1, v)
        self.couverture(f, n, 5, rang, larg, forme, .26, "Wood", cle, cle2, .3, .3, ferme=True)
        if col:
            k = 6
            for i in range(k):
                v = i / k
                h = (z1 - z0) / k
                self.col_disque(r * ((1 - v) + bombe * math.sin(math.pi * v)) * .97, z0 + h * i + .3, z0 + h * (i + 1) + .3, x, y)

    def pignon_leve(self, x0, x1, ze, zf, t=1.2, redents=0, cle="Stone", col=True, plus=1.5, ouv=()):
        """Pignon coupe-vent (repère du mur, toit dans le plan du mur) : il dépasse des tuiles ; redents > 0 : en marches."""
        c = (x0 + x1) / 2
        if redents:
            n = redents
            for i in range(n):
                z0, z1 = lerp(ze, zf, i / n), lerp(ze, zf, (i + 1) / n)
                w = (x1 - x0) / 2 * (1 - i / n) + .2
                self.bx(cle, c - w, 0, z0 - (.02 if i else 0), 2 * w, t, z1 - z0 + (0 if i < n - 1 else plus), g=0)
                w2 = (x1 - x0) / 2 * (1 - (i + 1) / n) + .2
                if i < n - 1:
                    for s in (-1, 1):
                        self.biseau("StoneB", (c + s * (w + w2) / 2, t / 2, z1 + .22), (w - w2 + .5, t + .7, .5), .08)
                else:
                    self.biseau("StoneB", (c, t / 2, z1 + plus + .2), (2 * w + .5, t + .7, .5), .08)
                if col:
                    self.col((c, t / 2, (z0 + z1 + (plus if i == n - 1 else 0)) / 2), (2 * w, t, z1 - z0 + (plus if i == n - 1 else 0)))
        else:
            self.pignon(cle, x0, x1, ze, zf + plus, t)
            for s, q in ((-1, x0), (1, x1)):
                a, b = Vector((q + s * .3, t / 2, ze + .1)), Vector((c, t / 2, zf + plus + .25))
                n = 1 if self.lod else max(2, round((b - a).length / 2.6))
                for i in range(n):
                    self.poutre("StoneB", tuple(a.lerp(b, i / n + .004)), tuple(a.lerp(b, (i + 1) / n - .004)), t + .6, .5, g=.03)
            if col:
                k = 5
                for i in range(k):
                    w = (x1 - x0) * (1 - (i + .5) / k)
                    h = (zf + plus - ze) / k
                    self.col((c, t / 2, ze + h * (i + .5)), (w, t, h))

    # ------------------------------------------------------------ corps de logis
    COTES = dict(S=(0, -1), E=(1, 0), N=(0, 1), O=(-1, 0))

    @O.contextmanager
    def cote(self, boite, c):
        """Repère d'un mur du corps boite = (x0, x1, y0, y1) : x le long du mur (0 au milieu), dehors vers -Y."""
        x0, x1, y0, y1 = boite
        xm, ym = (x0 + x1) / 2, (y0 + y1) / 2
        with self.a(*dict(S=(xm, y0, 0, 0), E=(x1, ym, 0, 90), N=(xm, y1, 0, 180), O=(x0, ym, 0, -90))[c]):
            yield (x1 - x0) / 2 if c in "SN" else (y1 - y0) / 2

    def corps(self, boite, h, ouv=None, mur="Stone", t=1.2, dens=.34, creux=False, chaines=True, z0=0.0, soubassement=True, sauf="", dedans=None):
        """Quatre murs percés. ouv = {côté: [(genre, x, z, larg, haut, options)]}, genre f (fenêtre), p (porte), a (arcade ouverte), v (vide).
        creux : vrai si on y entre ; sinon le volume est bouché et une seule boîte de collision le remplit."""
        x0, x1, y0, y1 = boite
        ouv = ouv or {}
        if not creux:
            self.col(((x0 + x1) / 2, (y0 + y1) / 2, (z0 + h) / 2 - (1.5 if z0 == 0 else 0)), (x1 - x0, y1 - y0, h - z0 + (3 if z0 == 0 else 0)))
        for c in "SENO":
            if c in sauf:
                continue
            with self.cote(boite, c) as d:
                lo = [(o[1] - o[3] / 2, o[1] + o[3] / 2, o[2], o[2] + o[4]) for o in ouv.get(c, ())]
                a, b = (-d, d) if c in "SN" else (-d + t, d - t)
                self.masse = not creux
                self.mur(mur, a, b, z0, h, t, lo, dedans or "WallB", g=.03)
                self.masse = False
                self.appareil(-d, d, z0 + (1.4 if soubassement else 0), h, lo, dens if mur != "Wall" else dens * .55)
                if soubassement and z0 == 0:
                    self.assise(-d, d, [(o[0], o[1]) for o in lo if o[2] < 1.4])
                for o, l in zip(ouv.get(c, ()), lo):
                    self.ouverture(o, l, t, creux)
                if not creux:                                 # volume bouché : un fond clair derrière chaque ouverture
                    for o, l in zip(ouv.get(c, ()), lo):
                        if o[0] in "pf":
                            self.bx("Charbon", l[0] - .3, t + .02, l[2] - .3, l[1] - l[0] + .6, .2, l[3] - l[2] + .6)
        if chaines and mur == "Wall" or chaines and self.lod == 0:
            for x, y in ((x0, y0), (x1, y0), (x1, y1), (x0, y1)):
                i = .35
                self.chaine(x + (i if x == x0 else -i), y + (i if y == y0 else -i), z0, h, 1.25)

    def assise(self, a, b, sauf=(), h=1.35, s=.3):
        """Socle de pierres, qui s'enfonce de 3 studs dans le sol."""
        P = sorted(sauf)
        x = a - s
        for o in P + [(b + s, b + s)]:
            if o[0] - x > .3:
                if self.lod:
                    self.bx("Stone", x, -s, -self.prof, o[0] - x, s + .1, self.prof + h)
                else:
                    self.bx("Stone", x, -s + .05, -self.prof, o[0] - x, s + .1, self.prof + .15)
                    q = x
                    while q < o[0] - .2:
                        w = min(self.u(2.2, 4.2), o[0] - q)
                        if o[0] - q - w < .8:
                            w = o[0] - q
                        self.bx(self.rng.choice(("Stone", "StoneC", "StoneD")), q + .03, -s * self.u(.9, 1.25), -.4, w - .06, s + .4, h * self.u(.88, 1.08) + .4, g=.04)
                        q += w
            x = max(x, o[1])
        for o in P:
            self.bx("Stone", o[0], -s + .05, -self.prof, o[1] - o[0], s + .1, self.prof + .05)

    def ouverture(self, o, l, t, creux):
        genre, x, z, w, h = o[:5]
        op = dict(o[5]) if len(o) > 5 else {}
        if genre == "f":
            self.encadrement(*l, appui=False)
            self.fenetre(*l, t, volets=op.get("volets", "Accent"), carreaux=op.get("carreaux", (2, 3)), fleurs=op.get("fleurs", False), angle=op.get("angle"))
        elif genre == "p":
            self.encadrement(*l, appui=False)
            self.porte(*l, t, **{k: v for k, v in op.items()})
        elif genre == "a":
            if z < 1:                                          # seuil de pierre, un doigt au-dessus du sol
                self.bx("StoneB", l[0] - .1, -.42, -self.prof, w + .2, t + .84, z + self.prof + .08)
            fl = op.get("fleche", w * .4)
            self.arc(l[0], l[1], l[3] - fl, t, fleche=fl, n=op.get("n", 9), mur=op.get("mur", "Stone"))
            for q in (l[0], l[1]):
                self.chaine(q + (-.45 if q == l[0] else .45), t / 2, l[2], l[3] - fl, 1.0) if not self.lod else None

    def fenetre(self, x0, x1, z0, z1, t=1.0, volets="Accent", carreaux=(2, 3), fleurs=False, applique=False, angle=None, lumiere=False):
        """Fenêtre à petits bois, appui de pierre, volets de planches bleu passé, plus ou moins rabattus sur le mur."""
        y = -.12 if applique else min(.5, t * .45)
        f, w, h = .28, x1 - x0, z1 - z0
        if self.lod == 2:
            return self.bx("Glass", x0, -.1, z0, w, .3, h)
        self.bx("Glass", x0 - .05, y, z0 - .05, w + .1, .14, h + .1)
        if self.lod:
            for s in (-1, 1) if volets else ():
                self.bc(volets, x0 - w * .28 if s < 0 else x1 + w * .28, -.3, (z0 + z1) / 2, w * .5, .2, h)
            return
        yf = y - .14
        for a, b in (((x0, z0 + f / 2), (x1, z0 + f / 2)), ((x0, z1 - f / 2), (x1, z1 - f / 2))):
            self.poutre("WoodB", (a[0], yf, a[1]), (b[0], yf, b[1]), .3, f)
        for x in (x0 + f / 2, x1 - f / 2):
            self.poutre("WoodB", (x, yf, z0), (x, yf, z1), .28, f, haut=(1, 0, 0))
        for i in range(1, carreaux[0]):
            self.bc("WoodB", lerp(x0, x1, i / carreaux[0]), y + .07, (z0 + z1) / 2, .16, .42, h - .1)
        for i in range(1, carreaux[1]):
            self.bc("WoodB", (x0 + x1) / 2, y + .07, lerp(z0, z1, i / carreaux[1]), w - .1, .38, .14)
        self.bc("StoneB", (x0 + x1) / 2, -.25, z0 - .2, w + 1.5, 1.1, .4, g=.03)
        if fleurs:
            self.jardiniere((x0 + x1) / 2, -.75, z0 + .02, w + .4)
        if volets:
            for s in (-1, 1):
                an = (angle if angle is not None else self.u(4, 20)) * s
                with self.a(x0 - .12 if s < 0 else x1 + .12, -.32, z0 - .05, -an if s > 0 else 180 - an):
                    self.volet(volets, w * .5 + .1, h + .1, 1 if s > 0 else -1)
        if lumiere:
            self.lumiere((x0 + x1) / 2, -1.5, (z0 + z1) / 2, 14, .7)

    def porte(self, x0, x1, z0, z1, t=1.0, cle="Accent", nom="porte", double=False, lanterne=True, gond=-1, style="planches", seuil=True):
        """Embrasure libre, cadre et seuil ; le ou les vantaux partent dans leur propre GLB (`vantaux`)."""
        w, h = x1 - x0, z1 - z0
        for x, s in ((x0, 1), (x1, -1)):
            self.poutre("Wood", (x + s * .08, t * .5, z0), (x + s * .08, t * .5, z1), .5, .22, haut=(1, 0, 0))
        self.poutre("Wood", (x0, t * .5, z1 - .1), (x1, t * .5, z1 - .1), .5, .26)
        if seuil:
            self.biseau("StoneB", ((x0 + x1) / 2, -.3, z0 - .15), (w + .9, 2.2, .4), .08)
            self.col(((x0 + x1) / 2, .1, z0 - .2), (w + .6, 2.4, .4))
        fichier = f"{self.nom}_{nom}"
        lw = (w - .4) / (2 if double else 1)
        for k in ((-1, 1) if double else (gond,)):
            gx = x0 + .2 if k < 0 else x1 - .2
            p = self.T @ Vector((gx, t * .42, z0 + .05))
            rz = math.degrees(self.T.to_euler("XYZ").z)
            f = fichier + ("" if k < 0 else "_droite" if double else "")
            self.portes.append(dict(nom=nom + ("" if not double else "_gauche" if k < 0 else "_droite"), position=[round(v, 2) for v in self.T @ Vector(((x0 + x1) / 2, 0, z0))], largeur=round(w - .4, 2),
                                    hauteur=round(h - .25, 2), vantail=f + ".glb", pivot=[round(v, 2) for v in p], rot_z=round(rz, 2), sens=1 if k < 0 else -1))
            self.vantaux[f] = (lw - .04, h - .32, cle, k, style)
        if lanterne and not self.lod:
            with self.a(x1 + 1.7, 0, z0 + h * .8):
                self.potence(1.3)

    # ------------------------------------------------------------ meubles et décor avec leur collision
    def sac(self, x, y, z=0.0, e=1.0, ouvert=None, col=True, couche=None, cle=None):
        """Sac de farine ventru, col noué ; couche = angle en degrés : posé à plat, le col vers cet angle."""
        cle = cle or self.rng.choice(("Cloth", "Cloth", "ClothB"))
        j = [self.u(.93, 1.08) for _ in range(9)]

        def bosse(a, t, h):
            return j[int(a / TAU * 9 + .5) % 9]
        if couche is not None:
            m = Matrix.Diagonal((1, 1, .62, 1)) @ Matrix.Translation((-1.25, 0, .86)) @ Matrix.Rotation(math.pi / 2, 4, "Y")
            with self.a(x, y, z, couche, m, e):
                P = [(.5, 0), (.84, .12), (.98, .7), (.96, 1.45), (.74, 2.05), (.27, 2.32), (.46, 2.72)]
                self.tour(cle, P if not self.lod else P[1::2], 9, module=bosse)
            if col:
                self.col((x, y, z + .53 * e), (2.6 * e, 1.8 * e, 1.05 * e), couche)
            return
        with self.a(x, y, z, self.u(0, 360), e=e):
            if self.lod:
                self.tour(cle, [(.6, 0), (.92, .7), (.4, 1.9)], 10)
            else:
                self.tour(cle, [(.55, 0), (.88, .22), (.97, .8), (.8, 1.5), (.36 if not ouvert else .66, 1.8), (.56 if not ouvert else .74, 2.15)], 9, module=bosse)
                if ouvert:
                    self.tour(ouvert, [(.68, 2.1), (.45, 2.36), (.05, 2.46)], 8)
                else:
                    self.tour("Paille", [(.34, 1.72), (.46, 1.72), (.46, 1.86), (.34, 1.86), (.34, 1.72)], 8, bouchons=False)
        if col:
            self.col((x, y, z + e), (1.7 * e, 1.7 * e, 2 * e))

    def pile_sacs(self, x, y, z=0.0, nx=3, nz=3, rz=0.0, rangs=1, e=1.0):
        """Mur de sacs couchés en quinconce ; une boîte de collision par lit."""
        with self.a(x, y, z, rz):
            for j in range(nz):
                n = max(1, nx - j) if rangs == 1 else max(1, nx - (j + 1) // 2)
                for k in range(rangs):
                    for i in range(n):
                        self.sac(((i - (n - 1) / 2) * 2.5 + self.u(-.1, .1)) * e, (k * 1.85 + self.u(-.12, .12)) * e, j * 1.0 * e, e * self.u(.96, 1.05), col=False, couche=self.rng.choice((0, 180)) + self.u(-6, 6))
                self.col((0, (rangs - 1) * .92 * e, (j + .5) * e), (n * 2.5 * e, 1.8 * rangs * e, e))

    def tonneau(self, x, y, z=0.0, r=1.05, h=2.7, couche=0.0, plein=None):
        super().tonneau(x, y, z, r, h, couche, plein)
        if not couche:
            self.col((x, y, z + h / 2), (1.8 * r, 1.8 * r, h))

    def caisse(self, x, y, z=0.0, t=(2, 1.6, 1.5), rz=0.0, plein=None):
        super().caisse(x, y, z, t, rz, plein)
        self.col((x, y, z + t[2] / 2), t, rz)

    def banc(self, x, y, lg=6, rz=0.0, dossier=False, z=0.0):
        super().banc(x, y, lg, rz, dossier, z)
        self.col((x, y, z + 1.05), (lg, 1.1, 2.1), rz)

    def tas_farine(self, x, y, z=0.0, r=2.0, h=.35, cle="Farine"):
        """Coulée de farine au sol, basse et irrégulière."""
        n = 6 if self.lod else 13
        j = [self.u(.65, 1.2) for _ in range(n)]
        self.tour(cle, [(r, -.12), (r * .92, h * .22), (r * .55, h * .75), (.05, h)], n, x, y, z, module=lambda a, t, q: lerp(j[int(a / TAU * n + .5) % n], 1, t * .6))

    def meule(self, x, y, z, r=3.0, ep=1.1, m=None, sillons=True, cle="StoneD"):
        """Meule de pierre cerclée de fer, œil au milieu, sillons rayonnants."""
        with self.a(x, y, z, 0, m or Matrix.Identity(4)):
            self.tour(cle, [(r * .97, 0), (r, .1), (r, ep - .1), (r * .96, ep), (r * .24, ep + .02), (r * .24, ep * .55), (.02, ep * .55)], 28, bouchons=True)
            if self.lod:
                return
            for q in (.24, .72):
                self.tour("Trim", [(r - .05, ep * q - .12), (r + .07, ep * q - .12), (r + .07, ep * q + .12), (r - .05, ep * q + .12)], 28, bouchons=False)
            for i in range(16 if sillons else 0):
                a = TAU * i / 16
                self.poutre("StoneC", (r * .3 * math.cos(a), r * .3 * math.sin(a), ep + .02), (r * .93 * math.cos(a + .32), r * .93 * math.sin(a + .32), ep + .01), .16, .07)

    def roue(self, x, y, z, r=2.4, n=10, axe="X", cle="WoodB"):
        """Roue de charrette cerclée."""
        m = Matrix.Rotation(math.pi / 2, 4, "Y") if axe == "X" else Matrix.Rotation(math.pi / 2, 4, "X")
        with self.a(x, y, z, 0, m):
            k = 12 if self.lod else 20
            self.tour(cle, [(r - .45, -.2), (r, -.2), (r, .2), (r - .45, .2), (r - .45, -.2)], k, bouchons=False)
            self.tour("Trim", [(r - .02, -.22), (r + .1, -.22), (r + .1, .22), (r - .02, .22), (r - .02, -.22)], k, bouchons=False)
            self.tour("Wood", [(.3, -.5), (.42, -.3), (.42, .3), (.3, .5)], 10)
            for i in range(n if not self.lod else 4):
                a = TAU * i / n if not self.lod else TAU * i / 4
                self.poutre(cle, (.3 * math.cos(a), .3 * math.sin(a), 0), ((r - .3) * math.cos(a), (r - .3) * math.sin(a), 0), .2, .26)

    def charrette(self, x, y, z=0.0, rz=0.0, plein="sacs", e=1.0, timon=True):
        """Charrette à deux roues, ridelles, sacs de farine ou gerbes ; avant vers -Y."""
        with self.a(x, y, z, rz, e=e):
            for s in (-1, 1):
                self.roue(s * 2.9, .3, 2.4, 2.4)
                self.poutre("Wood", (s * 1.7, 4.2, 2.8), (s * 1.7, -4.2, 2.8), .4, .5)
                if timon:
                    self.poutre("Wood", (s * 1.7, -4.0, 2.8), (s * 1.3, -9.0, 2.2), .34, .4, fin=.7)
                for k in range(3):
                    self.poutre("WoodB", (s * 2.1, -3.8, 3.5 + k * .75), (s * 2.25, 4.0, 3.5 + k * .75), .16, .55, g=.03)
                for q in (-3.5, 0, 3.6):
                    self.poutre("Wood", (s * 2.2, q, 2.7), (s * 2.45, q, 5.5), .26)
            for i in range(6 if not self.lod else 1):
                n = 6 if not self.lod else 1
                self.bx("WoodB", -2.1, -4.0 + i * 8 / n, 3.02, 4.2, 8 / n - .06, .2, g=.02)
            self.bc("WoodB", 0, 4.05, 4.1, 4.3, .2, 1.7, g=.03)
            self.cyl("Wood", (-3.3, .3, 2.4), (3.3, .3, 2.4), .24, n=8)
            if plein == "sacs":
                for i in range(3):
                    for s in (-1, 1):
                        self.sac(s * 1.0, -2.6 + i * 2.6, 3.2, 1.0, col=False, couche=90 + self.u(-7, 7))
                for i in range(3):
                    self.sac(self.u(-.3, .3), -2.6 + i * 2.2, 4.25, 1.0, col=False, couche=self.u(-12, 12))
            elif plein:
                self.gerbes(0, 0, 3.2, 3.6, 7.0)
            if timon:
                self.poutre("Wood", (0, -7.4, 0), (0, -7.0, 2.4), .3)
                self.poutre("Wood", (-1.6, -7.0, 2.4), (1.6, -7.0, 2.4), .3)
            self.col((0, 0, 2.6), (6.4, 8.6, 5.2))
            if timon:
                self.col((0, -6.7, 2.4), (3.4, 4.8, .8))

    def gerbe(self, x, y, z, h=3.0, r=.7, m=None):
        """Gerbe de blé liée."""
        with self.a(x, y, z, self.u(0, 360), m):
            j = [self.u(.8, 1.2) for _ in range(10)]
            self.tour("Paille", [(r * .9, 0), (r * .45, h * .42), (r * .5, h * .5), (r * 1.0, h * .8), (r * .75, h)], 10, module=lambda a, t, q: 1 + (j[int(a / TAU * 10 + .5) % 10] - 1) * abs(t - .45) * 2)
            if self.lod:
                return
            self.anneau("Cuir", (0, 0, h * .45), r * .5, .09, 8, 4)
            for i in range(12):
                a, q = TAU * i / 12, r * self.u(.3, 1)
                p = Vector((q * math.cos(a), q * math.sin(a), h * self.u(.82, .98)))
                d = Vector((math.cos(a) * .45, math.sin(a) * .45, 1)).normalized()
                self.poutre("Ble", tuple(p), tuple(p + d * self.u(.6, .9)), .2, .2, fin=.35)

    def gerbes(self, x, y, z, w, d):
        for i in range(3):
            for j in range(max(1, int(d / 2))):
                m = Matrix.Rotation(math.radians(82), 4, "X" if i % 2 else "Y")
                self.gerbe(x + (i - 1) * w * .28, y - d / 2 + 1 + j * 2, z + .6 + (.7 if i == 1 else 0), 3.0, .75, m)

    def livre_compte(self, x, y, z):
        self.bc("Cuir", x, y, z + .08, 2.0, 1.5, .16, 8), self.bc("Farine", x - .48, y, z + .22, .92, 1.36, .14, 8), self.bc("Farine", x + .48, y + .06, z + .22, .92, 1.36, .14, 8)

    def balance(self, x, y, z, e=1.0):
        """Balance à fléau de comptoir."""
        with self.a(x, y, z, 0, e=e):
            self.tour("Trim", [(.7, 0), (.7, .12), (.12, .25), (.1, 1.9)], 10), self.poutre("Trim", (-1.4, 0, 1.95), (1.4, 0, 1.8), .12, .16)
            for s, h in ((-1, 1.95), (1, 1.8)):
                for k in range(3):
                    a = TAU * k / 3
                    self.poutre("Trim", (s * 1.4, 0, h), (s * 1.4 + .45 * math.cos(a), .45 * math.sin(a), h - 1.2), .04)
                self.tour("Trim", [(.2, h - 1.32), (.55, h - 1.2), (.5, h - 1.16), (.05, h - 1.24)], 10, s * 1.4, 0, 0)
            self.tour("Trim", [(.25, .56), (.25, .9), (.1, 1.0)], 8, 1.4, 0, .1)

    def coffre_grain(self, w, d, h):
        """Grand coffre à grain de planches, ouvert, plein de blé (repère : centre, au sol)."""
        n = max(3, round(h / 1.1))
        for i in range(n):
            z = h * (i + .5) / n
            for s in (-1, 1):
                self.bc("WoodB", 0, s * d / 2, z, w, .28, h / n - .05, g=.02), self.bc("WoodB", s * w / 2, 0, z, .28, d, h / n - .05, g=.02)
        for s in (-1, 1):
            for q in (-1, 1):
                self.poutre("Wood", (s * w / 2, q * d / 2, 0), (s * w / 2, q * d / 2, h + .3), .55)
        p = [(-w / 2, -d / 2), (w / 2, -d / 2), (w / 2, d / 2), (-w / 2, d / 2)]
        self.hexa("Ble", [(*q, h * .4) for q in p], [(*q, h * .8) for q in p])
        self.hexa("Ble", [(x * .9, y * .9, h * .79) for x, y in p], [(x * .35, y * .35, h * 1.05) for x, y in p])
        self.col((0, 0, h / 2), (w + .3, d + .3, h))

    # ------------------------------------------------------------ girouettes et vent
    MOTIFS = dict(
        coq=[(-1.5, .1), (-.9, .5), (-1.7, 1.0), (-1.3, 1.7), (-.7, 1.9), (-.5, 1.2), (.3, 1.1), (.55, 1.9), (.45, 2.2), (.6, 2.5), (.75, 2.25), (.95, 2.45), (1.0, 2.1), (1.35, 1.9), (1.0, 1.75), (1.05, 1.0), (.6, .3), (.1, 0), (-.5, 0)],
        epi=[(-1.9, .7), (-1.2, 1.0), (-1.3, 1.45), (-.7, 1.1), (-.5, 1.6), (0, 1.15), (.3, 1.6), (.7, 1.1), (1.0, 1.4), (1.2, 1.0), (2.0, .75), (1.2, .5), (1.0, .1), (.7, .4), (.3, -.1), (0, .35), (-.5, -.1), (-.7, .4), (-1.3, .05), (-1.2, .5)],
        poisson=[(-2.0, .1), (-1.4, .75), (-2.0, 1.5), (-1.0, 1.05), (0, 1.5), (.9, 1.35), (1.7, .8), (.9, .3), (0, .15), (-1.0, .55)],
        chat=[(-1.4, 0), (-1.5, 1.0), (-2.0, 1.6), (-2.2, 2.4), (-1.9, 2.5), (-1.7, 1.8), (-1.2, 1.4), (.4, 1.4), (.6, 2.0), (.6, 2.7), (.9, 2.35), (1.2, 2.35), (1.5, 2.7), (1.6, 1.9), (1.3, 1.45), (1.1, 1.0), (1.1, 0), (.8, 0), (.7, .7), (-.8, .7), (-1.0, 0)],
        lune=[(-.4, .1), (.5, .2), (1.1, .8), (1.2, 1.5), (.8, 2.2), (.1, 2.5), (.5, 2.0), (.5, 1.3), (.2, .7)],
        fleche=[(-2.0, .4), (-1.4, .9), (-2.0, 1.4), (-1.1, 1.4), (-.7, 1.05), (.9, 1.05), (.9, 1.5), (2.0, .9), (.9, .3), (.9, .75), (-.7, .75), (-1.1, .4)])

    def girouette(self, x, y, z, e=1.0, motif="coq", rz=None, cle="Trim", mat=3.2):
        """Mât de fer, boule, croix des vents et silhouette découpée."""
        rz = self.u(15, 40) if rz is None else rz          # le vent vient toujours du même côté
        with self.a(x, y, z, 0, e=e):
            self.cyl("Trim", (0, 0, -.6), (0, 0, mat + 2.0), .12, .06, 6)
            self.tour("Trim", [(.05, mat * .3 - .3), (.3, mat * .3), (.05, mat * .3 + .3)], 8, bouchons=False)
            if not self.lod:
                for a in range(4):
                    c, s = math.cos(a * TAU / 4), math.sin(a * TAU / 4)
                    self.poutre("Trim", (0, 0, mat * .62), (1.2 * c, 1.2 * s, mat * .62), .09)
                    self.bc("Trim", 1.3 * c, 1.3 * s, mat * .62, .3, .3, .3, a * 90 + 45)
            with self.a(0, 0, mat, rz):
                self.plaque(cle, self.MOTIFS[motif], .16)

    def moulinet(self, x, y, z, r=1.8, n=6, rz=0.0, cle="Accent", h=2.6):
        """Petite éolienne de toit, qui tourne au vent : mât, moyeu, pales vrillées."""
        with self.a(x, y, z, rz):
            self.cyl("Wood", (0, 0, -.5), (0, 0, h), .2, .15, 6)
            self.poutre("Wood", (0, .9, h), (0, -.7, h), .3)
            self.plaque(cle, [(0, -.7), (1.3, -1.0), (1.3, 1.0), (0, .7)], .12, Matrix.Translation((0, .9, h)) @ Matrix.Rotation(math.pi / 2, 4, "Z"))
            for i in range(n):
                with self.a(0, -.75, h, 0, Matrix.Rotation(TAU * i / n + .2, 4, "Y")):
                    self.hexa(cle if i % 2 else "WoodB", [(-.1, .05, .2), (.35, -.12, .2), (.35, -.03, .2), (-.1, .14, .2)], [(-.15, .05, r), (.6, -.25, r), (.6, -.16, r), (-.15, .14, r)])

    def anneau(self, cle, c, R, r, n=12, k=5, axe="Z", debut=0.0, fin=TAU):
        if abs(fin - debut - TAU) > 1e-6:
            return super().anneau(cle, c, R, r, n, k, axe, debut, fin)
        P = [(R + r * math.cos(TAU * i / k), r * math.sin(TAU * i / k)) for i in range(k)]
        m = {"Z": Matrix.Identity(4), "Y": Matrix.Rotation(math.pi / 2, 4, "X"), "X": Matrix.Rotation(math.pi / 2, 4, "Y")}[axe]
        self.tour(cle, P + P[:1], n, *c, m=m)

    def ruban(self, p, d, lg=4.0, larg=.7, cle="Cloth", n=7, vague=.5, chute=.35):
        """Bande de tissu qui claque au vent, de p dans la direction d."""
        d = Vector(d).normalized()
        c = d.cross(Vector((0, 0, 1))).normalized()
        ph = self.u(0, 6)
        P, F = [], []
        n = 3 if self.lod else n
        for i in range(n + 1):
            t = i / n
            o = Vector(p) + d * lg * t + c * math.sin(ph + t * 7) * vague * t + Vector((0, 0, -chute * lg * t * t * .5 + .18 * math.sin(ph * 2 + t * 9) * t))
            w = larg * (1 - .25 * t)
            P += [tuple(o + Vector((0, 0, w / 2))), tuple(o + Vector((0, 0, -w / 2)) + c * .15 * math.sin(ph + 5 * t))]
        for i in range(n):
            F.append((2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2))
        self.toile(cle, P, F, .1)

    def poulie(self, x, y, z, bas, lg=3.2, sac=True, col=False):
        """Potence de levage : poutre qui sort du mur (vers -Y), poulie, corde et sac suspendu."""
        with self.a(x, y, z):
            self.poutre("Wood", (0, 1.2, 0), (0, -lg, 0), .6, .7)
            self.poutre("Wood", (0, .1, -2.0), (0, -lg * .7, -.3), .4)
            self.tour("WoodB", [(.6, -.16), (.45, 0), (.6, .16)], 12, 0, -lg + .4, -.75, m=Matrix.Rotation(math.pi / 2, 4, "Y"))
            self.poutre("Trim", (.25, -lg + .4, -.9), (.25, -lg + .4, .1), .1, .2)
            self.poutre("Trim", (-.25, -lg + .4, -.9), (-.25, -lg + .4, .1), .1, .2)
            self.cyl("Paille", (0, -lg - .15, -.75), (0, -lg - .15, -bas), .08, n=5)
            if sac:
                self.sac(0, -lg - .15, -bas - 1.9, 1.0, col=False)


# ================================================================================================ vantaux
def vantail(m, w, h, cle, gond, style):
    """Vantail de planches ferrées. Origine sur l'axe des gonds, au sol ; s'étend vers +X (gond gauche) ou -X, dehors vers -Y."""
    s = 1 if gond < 0 else -1
    n = max(3, round(w / 1.05))
    for i in range(n):
        a, b = i * w / n + .015, (i + 1) * w / n - .015
        x0 = a if s > 0 else -b
        m.bx(cle, x0, -.13, .02, b - a, .26, h - m.u(.02, .07))
    for q in (.15, .52, .86):
        m.bx("Wood", (.05 if s > 0 else -w + .05), .13, h * q - .28, w - .1, .13, .56)
        m.bx("Trim", 0 if s > 0 else -w * .84, -.22, h * q - .12, w * .84, .1, .24)
        m.bc("Trim", s * w * .84, -.18, h * q, .34, .1, .34, 0)
        for k in (.12, .4, .68):
            m.bc("Trim", s * w * k, -.26, h * q, .14, .08, .14)
        m.cyl("Trim", (0, -.1, h * q - .3), (0, -.1, h * q + .3), .12, n=6)
    if style == "croix":
        m.poutre("Wood", (s * .3, .2, h * .2), (s * (w - .3), .2, h * .82), .13, .45)
    m.anneau("Trim", (s * w * .86, -.32, h * .43), .28, .055, 10, 5, "Y")
    m.bc("Trim", s * w * .86, -.17, h * .47, .3, .1, .7)
    m.col((s * w / 2, 0, h / 2), (w, .3, h))


# ================================================================================================ export
def exporter(nom, fn, teint, chemin, lod=0, plafond=None, couleurs=None, prof=3.0):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    m = Modele(nom, teint, lod)
    m.prof = prof
    fn(m)
    tri = m.finir(plafond, couleurs)
    _, objs = O.poser(nom, O.vers_meshes(m))
    for o in objs:
        o.data.materials.clear()
        mm = bpy.data.materials.new(o.name)
        mm.use_nodes = True
        mm.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (*[O._lin(v) for v in m.mailles[o.name][3]], 1)
        o.data.materials.append(mm)
    b = O.bornes(objs)
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=chemin, export_format="GLB", use_selection=True, export_yup=True, export_texcoords=False,
                              export_animations=False, export_image_format="NONE", export_vertex_color="ACTIVE", export_all_vertex_colors=False)
    return m, tri, b


def bmesh_vers(m, cle, verts, faces):
    """Verse un maillage tout fait (listes) dans une teinte."""
    bm = m.bm(cle)
    vs = [bm.verts.new(m.T @ Vector(p)) for p in verts]
    for f in faces:
        try:
            bm.faces.new([vs[i] for i in f])
        except ValueError:
            pass
    return vs

