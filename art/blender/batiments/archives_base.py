"""Socle des Archives Ensablées : bâtiment, matières, pièces fabriquées à la demande, formes communes, rendus.

Une pièce est une fonction décorée par @piece(fichier) ; P("nom", args..., x=, y=, z=, rot=) la fabrique au premier usage.
Repère d'une pièce murale : bord de la salle à y = 0, la salle est du côté -Y, le parement est à y = -6.
"""
import math
import os
import random
import sys
import zlib

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy  # noqa: E402
import bmesh  # noqa: E402
from mathutils import Matrix, Vector, noise  # noqa: E402

import commun  # noqa: E402
import details as D  # noqa: E402
import archives_textures  # noqa: E402,F401
import archives_plan as plan  # noqa: E402

TAU = math.tau
bat = commun.Batiment("archives_ensablees", "Archives Ensablées", (2480, 2480), (5, 5))
bat.angle_lisse = 40
for cle, rgb, m, tex in (
        ("Gres", (214, 168, 120), "Sandstone", "gres_brique"), ("GresLisse", (238, 214, 172), "Limestone", "gres_poli"),
        ("GresSombre", (150, 108, 84), "Sandstone", "gres_brique"), ("Strates", (212, 158, 108), "Sandstone", "gres_strates"),
        ("Roche", (176, 138, 104), "Sandstone", "gres_strates"), ("Dalle", (216, 176, 136), "Sandstone", "pave_gres"),
        ("Sable", (232, 188, 124), "Sand", "sable_rides"), ("Boue", (168, 136, 106), "Mud", "boue_craquelee"),
        ("Faience", (255, 255, 255), "Marble", "faience_etoiles"), ("Ecailles", (62, 116, 140), "Marble", "faience_ecailles"),
        ("Bleu", (34, 78, 118), "Marble", "email"), ("Turquoise", (92, 158, 158), "Marble", "email"),
        ("Cuivre", (202, 116, 64), "Metal", "metal_martele"), ("Patine", (112, 156, 138), "CorrodedMetal", "cuivre"),
        ("Laiton", (214, 168, 92), "Metal", "metal_brosse"), ("Fer", (84, 74, 70), "Metal", "metal_martele"),
        ("Bois", (118, 80, 52), "Wood", "bois"), ("BoisClair", (170, 128, 84), "Wood", "bois"), ("BoisGris", (142, 124, 106), "Wood", "bois"),
        ("Planche", (146, 104, 68), "WoodPlanks", "parquet"),
        ("Ecrit", (224, 188, 140), "Sandstone", "ecriture"), ("EcritBleu", (70, 112, 142), "Marble", "ecriture"), ("Argile", (196, 136, 96), "Sandstone", "ecriture"),
        ("ArgileCrue", (170, 122, 92), "Sandstone", "pierre_lisse"),
        ("RayonR", (255, 255, 255), "Fabric", "rayon_rouleaux"), ("RayonT", (255, 255, 255), "Sandstone", "rayon_tablettes"),
        ("Papier", (226, 206, 160), "SmoothPlastic", "papier"), ("Corde", (184, 150, 102), "Fabric", "tapis"),
        ("Lin", (222, 208, 180), "Fabric", "tissu_damas"), ("TissuBleu", (58, 88, 124), "Fabric", "tissu_damas"),
        ("TissuRouge", (152, 66, 46), "Fabric", "tissu_damas"), ("TapisR", (255, 255, 255), "Fabric", "tapis_brode_rouge"),
        ("TapisB", (255, 255, 255), "Fabric", "tapis_brode_bleu"), ("Os", (226, 212, 180), "Limestone", "ivoire"),
        ("Cuir", (140, 92, 58), "Leather", "cuir"), ("Chair", (176, 160, 134), "Fabric", "papier"),
        ("Vert", (96, 128, 72), "LeafyGrass", "feuillage"), ("Noir", (30, 24, 24), "Slate", None),
        ("Ambre", (255, 176, 84), "Neon", None), ("Flamme", (255, 150, 60), "Neon", None), ("Jour", (255, 236, 196), "Neon", None)):
    bat.materiau(cle, rgb, m, texture=tex, emission=2.2 if m == "Neon" else 0)
for cle, rgb, m, tr, em, tex in (("Verre", (196, 226, 214), "Glass", 0.62, 0, None), ("VerreSable", (226, 166, 92), "Glass", 0.35, 0.12, "verre_souffle"),
                                 ("VerreMer", (127, 196, 192), "Glass", 0.30, 0.10, "verre_souffle"), ("VerreVif", (150, 214, 206), "Glass", 0.12, 0.35, "verre_souffle"),
                                 ("Eau", (74, 132, 140), "Glass", 0.3, 0, "verre_souffle"), ("Rayon", (255, 214, 150), "Neon", 0.965, 0.8, None),
                                 ("SableChute", (255, 208, 134), "Sand", 0.42, 0.16, None)):
    bat.materiau(cle, rgb, m, tr, emission=em, texture=tex)

FAB = {}
COURANTE = [None]


def piece(fichier="mobilier"):
    def deco(f):
        FAB[f.__name__] = (f, fichier)
        return f
    return deco


def nom_kit(nom, *a):
    return "_".join([nom] + [str(v).replace(".", "p").replace("-", "m") for v in a])


def fabrique(nom, *a):
    n = nom_kit(nom, *a)
    if n not in bat.kits:
        f, fichier = FAB[nom]
        k = bat.kit(n, fichier)
        k.rng = random.Random(zlib.crc32(n.encode()))
        f(k, *a)
    return n


ACTIVES = None   # salles à construire (None = toutes) ; sert aux rendus partiels


def actif(salle):
    return ACTIVES is None or salle in ACTIVES


LIEUX = []       # salle de chaque pose, dans l'ordre de bat.placements


def _proche(v, choix):
    return min(choix, key=lambda c: abs(c - v))


VAR0 = ("abri", "ballots", "barque", "bloc_taille", "tete", "ilot_penche")


def canon(nom, a, e):
    """Ramène les variantes proches à une seule pièce (240 kits au plus) : la taille passe dans l'échelle."""
    if nom.startswith("mur_") and nom != "muret" and len(a) == 1:
        return (0,), e
    if nom in ("tente", "jardiniere", "rosace") and nom != "rosace":
        return (0,), e
    if nom in ("abri", "ballots", "barque", "bloc_taille", "tete"):
        return (0,), e
    if nom == "arbre_verre":
        return (1,), e
    if nom == "jarres":
        return (0,), e
    if nom == "compteur" and a[0] == "leve":
        return ("tablette",) + a[1:], e
    if nom == "pupitre" and a[0] == 2:
        return (0,), e
    if nom == "cul_de_lampe":
        return (a[0], "g"), e
    if nom == "porte" and a[0] in ("p24", "p40"):
        return (a[0], "Gres"), e
    if nom == "pilastre":
        h = {60: 60, 78: 92, 92: 92, 108: 118, 118: 118, 130: 118}.get(a[0], a[0])
        return (h,) + a[1:], e * a[0] / h
    if nom == "colonne" and a[1] == "g":
        h = 92 if a[0] < 105 else a[0]
        return (h,) + a[1:], e * a[0] / h
    if nom == "pont":
        return (70,), e * a[0] / 70
    if nom == "tenture" and a[0] < 45:
        return (60, 16, a[2]), e * a[0] / 60
    if nom == "puits_haut" and a[0] < 80:
        return (a[0], 0), e
    if nom == "sablier":
        return (28, 0 if a[1] == 2 else a[1]), e * a[0] / 28
    if nom == "stele":
        return (26, 0), e * a[0] / 26
    if nom == "socle":
        return (12, 4), e * a[0] / 12
    if nom == "rosace":
        return (60, 0), e * a[0] / 60
    if nom == "aiguille":
        return (40, 0), e
    if nom == "regle_eau":
        return (60,), e * a[0] / 60
    if nom == "rayon":
        h, r = (314, 38) if a[0] >= 220 else (122, 26)
        return (h, r), e * a[0] / h
    if nom == "chute":
        h = 80 if a[0] < 115 else 170 if a[0] < 300 else 364
        return (h, 4), e * a[0] / h
    if nom == "tas":
        return ((30, 13, 1), e * a[0] / 30) if a[0] < 45 else ((62, 28, 1), e * a[0] / 62)
    if nom == "dune_coin":
        return (52, 24), e * a[0] / 52
    if nom == "dune_mur":
        return (14, 30, 0), e * (1.0 if a[0] < 16 else 1.3)
    if nom == "lustre":
        return (14, 30), e
    if nom == "tapis":
        return (30, 18, a[2]), e * (1.0 if a[0] < 40 else 1.45)
    if nom == "ilot":
        return (40 if a[0] < 50 else 72, 56, 0), e
    if nom == "coquille":
        return (1,), e * (9 + 3 * a[0]) / 12
    if nom == "bassin":
        return (30,) + a[1:], e * a[0] / 30
    if nom == "panier":
        return (88, 10), e
    if nom == "plateau_suspendu":
        return (70,), e
    if nom in ("casier_graines", "casier_verre", "cloche_serre", "coussins", "ossements", "oeufs", "scribe_assis", "table_verrier", "tresor", "lit"):
        return (0,), e
    return a, e


def P(nom, *a, x=0.0, y=0.0, z=0.0, rot=0.0, e=1.0):
    if nom == "lustre":
        z += a[1] - 30
    if nom == "panier":
        z -= 88 - a[0] + (10 - a[1] if a[1] < 6 else 0)
    a, e = canon(nom, a, e)
    bat.poser(fabrique(nom, *a), x, y, z, rot, e)
    LIEUX.append(COURANTE[0])


# --- formes ---------------------------------------------------------------
def TR(x=0, y=0, z=0, rz=0.0, rx=0.0, ry=0.0, e=1.0):
    """Matrice : position puis rotations en degrés."""
    return (Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.radians(rz), 4, "Z") @ Matrix.Rotation(math.radians(ry), 4, "Y")
            @ Matrix.Rotation(math.radians(rx), 4, "X") @ Matrix.Scale(e, 4))


def face(k, m, pts, vers=None):
    """Polygone dont la normale regarde `vers` (vecteur) si donné."""
    pts = [Vector(p) for p in pts]
    if vers is not None:
        n = Vector((0, 0, 0))
        for i, p in enumerate(pts):
            n += p.cross(pts[(i + 1) % len(pts)])
        if n.dot(Vector(vers)) < 0:
            pts.reverse()
    bm = k.bm(m)
    try:
        bm.faces.new([bm.verts.new(p) for p in pts])
    except ValueError:
        pass


def nappe(k, m, f, nu, nv, vers, mm=None, ferme=False):
    """Surface ouverte f(u, v), orientée vers `vers` : vecteur, ou fonction du point qui rend un vecteur."""
    bm = k.bm(m)
    n = nu if ferme else nu + 1
    g = [[Vector(f(i / nu, j / nv)) for i in range(n)] for j in range(nv + 1)]
    s = 0
    for j in range(nv):
        for i in range(nu):
            a, b, c = g[j][i], g[j][(i + 1) % n], g[j + 1][i]
            no = (b - a).cross(c - a)
            if no.length > 1e-6:
                w = Vector(vers(a) if callable(vers) else vers)
                s += no.dot(w)
    vs = [[bm.verts.new(mm @ p if mm else p) for p in r] for r in g]
    for j in range(nv):
        for i in range(nu):
            q = [vs[j][i], vs[j][(i + 1) % n], vs[j + 1][(i + 1) % n], vs[j + 1][i]]
            if s < 0:
                q.reverse()
            q = [v for t, v in enumerate(q) if (v.co - q[t - 1].co).length > 1e-5]
            if len(q) > 2:
                bm.faces.new(q)


def bb(k, m, c, t, b=0.15, rz=0.0, mm=None, seg=1):
    """Boîte biseautée, rz en degrés."""
    D.boite(k, m, c, t, b, math.radians(rz), mm, seg)


def bloc(k, m, x0, x1, y0, y1, z0, z1, b=0.0, mm=None):
    bb(k, m, ((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), (x1 - x0, y1 - y0, z1 - z0), b, 0, mm)


def tour(k, m, prof, n=16, mm=None, module=None, bouchons=True):
    D.tour(k, m, prof, n, mm, module, bouchons)


def tube(k, m, a, b, r1, r2=None, n=8, mm=None):
    a, b = Vector(a), Vector(b)
    D.tube(k, m, [a, b], (lambda t: r1 + ((r2 if r2 is not None else r1) - r1) * t), n, mm)


def chemin(k, m, pts, r, n=6, mm=None):
    D.tube(k, m, pts, r, n, mm)


def tore(k, m, R, r, z=0.0, n=32, s=8, mm=None, a0=0.0, a1=TAU):
    """Anneau horizontal (entier ou en arc)."""
    if a1 - a0 > TAU - 1e-4:
        bm = k.bm(m)
        g = [[bm.verts.new((mm @ Vector(p)) if mm else p) for p in (((R + r * math.cos(b)) * math.cos(a), (R + r * math.cos(b)) * math.sin(a), z + r * math.sin(b))
              for b in (TAU * j / s for j in range(s)))] for a in (TAU * i / n for i in range(n))]
        for i in range(n):
            for j in range(s):
                bm.faces.new((g[i][j], g[(i + 1) % n][j], g[(i + 1) % n][(j + 1) % s], g[i][(j + 1) % s]))
    else:
        D.tube(k, m, [(R * math.cos(a0 + (a1 - a0) * i / n), R * math.sin(a0 + (a1 - a0) * i / n), z) for i in range(n + 1)], r, s, mm)


def bille(k, m, c, r, n=12, mm=None):
    D.bille(k, m, c, r, n, mm)


def disque(k, m, c, r, n=24, vers=(0, 0, 1), mm=None, r0=0.0):
    """Disque ou couronne horizontale à une face."""
    def f(u, v):
        a, q = TAU * u, r0 + (r - r0) * v
        return (c[0] + q * math.cos(a), c[1] + q * math.sin(a), c[2])
    if r0 <= 0:
        face(k, m, [(mm @ Vector(p)) if mm else p for p in (f(i / n, 1) for i in range(n))], (mm.to_3x3() @ Vector(vers)) if mm else vers)
    else:
        nappe(k, m, f, n, 1, vers, mm, True)


def chainette(t, w, h):
    """Arc en chaînette : t de -1 à 1 donne (x, z), pied à z = 0, sommet à z = h, largeur w."""
    a = 1.9
    return w / 2 * t, h * (math.cosh(a) - math.cosh(a * t)) / (math.cosh(a) - 1)


def arc_pts(w, h, pied=0.0, n=16):
    """Contour d'une baie : pied droit puis chaînette, de gauche à droite."""
    p = [(-w / 2, 0.0)] if pied else []
    p += [(chainette(-1 + 2 * i / n, w, h - pied)[0], pied + chainette(-1 + 2 * i / n, w, h - pied)[1]) for i in range(n + 1)]
    return p + ([(w / 2, 0.0)] if pied else [])


def paroi(k, m, x0, x1, z0, z1, y, trous=(), mm=None):
    """Pan vertical face à -Y, percé de baies (cx, contour) dont le pied est à z0 ; contour = arc_pts."""
    trous = sorted(trous, key=lambda t: t[0])
    g = x0
    for cx, c in trous:
        a, b = cx + c[0][0], cx + c[-1][0]
        if a > g + 0.01:
            quad(k, m, (g, y, z0), (a, y, z0), (a, y, z1), (g, y, z1), mm)
        for (xa, za), (xb, zb) in zip(c, c[1:]):
            if abs(xb - xa) > 1e-4:
                quad(k, m, (cx + xa, y, z0 + za), (cx + xb, y, z0 + zb), (cx + xb, y, z1), (cx + xa, y, z1), mm)
        g = b
    if x1 > g + 0.01:
        quad(k, m, (g, y, z0), (x1, y, z0), (x1, y, z1), (g, y, z1), mm)


def quad(k, m, a, b, c, d, mm=None):
    bm = k.bm(m)
    vs = [bm.verts.new(mm @ Vector(p) if mm else p) for p in (a, b, c, d)]
    D._f(bm, [v for i, v in enumerate(vs) if (v.co - vs[i - 1].co).length > 1e-5])


def tableau_arc(k, m, cx, contour, z0, y0, y1, mm=None, vers_dedans=True):
    """Épaisseur d'une baie, de y0 (avant) à y1 (fond)."""
    for (xa, za), (xb, zb) in zip(contour, contour[1:]):
        a, b, c, d = (cx + xa, y0, z0 + za), (cx + xa, y1, z0 + za), (cx + xb, y1, z0 + zb), (cx + xb, y0, z0 + zb)
        quad(k, m, *((a, b, c, d) if vers_dedans else (d, c, b, a)), mm)


def fond_arc(k, m, cx, contour, z0, y, mm=None):
    """Panneau qui ferme une baie, face à -Y."""
    for (xa, za), (xb, zb) in zip(contour, contour[1:]):
        if abs(xb - xa) > 1e-4:
            quad(k, m, (cx + xa, y, z0), (cx + xb, y, z0), (cx + xb, y, z0 + zb), (cx + xa, y, z0 + za), mm)


def bandeau_arc(k, m, cx, contour, z0, y, large, saillie, mm=None, biseau=0.3):
    """Bandeau saillant qui suit l'extérieur d'une baie."""
    P_ = [Vector((x, z)) for x, z in contour]
    bm = k.bm(m)
    rangs = []
    for i, p in enumerate(P_):
        d1 = (p - P_[i - 1]).normalized() if i else None
        d2 = (P_[i + 1] - p).normalized() if i < len(P_) - 1 else None
        d1, d2 = d1 or d2, d2 or d1
        n = Vector((-(d1 + d2).y, (d1 + d2).x)).normalized()
        n /= max(0.45, n.dot(Vector((-d1.y, d1.x))))
        s = saillie
        prof = ((0, 0), (0, -s + biseau), (biseau, -s), (large - biseau, -s), (large, -s + biseau), (large, 0))
        r = []
        for l, dy in prof:
            q = p + n * l
            pt = Vector((cx + q.x, y + dy, z0 + max(q.y, 0 if i in (0, len(P_) - 1) else q.y)))
            r.append(bm.verts.new(mm @ pt if mm else pt))
        rangs.append(r)
    for a, b in zip(rangs, rangs[1:]):
        for j in range(5):
            D._f(bm, [b[j], b[j + 1], a[j + 1], a[j]])


def moulure_x(k, m, x0, x1, y, z, h, s, mm=None, n=4):
    """Corniche droite le long d'un mur (saillie vers -Y)."""
    D.moulure(k, m, D.corniche(h, s, n), [(x0, y, z), (x1, y, z)], m=mm)


def plinthe(k, m, x0, x1, y, h, s, mm=None):
    D.moulure(k, m, [(0, 0), (s, 0), (s, h * .62), (s * .75, h * .7), (s * .75, h * .82), (s * .3, h), (0, h)], [(x0, y, 0), (x1, y, 0)], m=mm)


def lampe(k, x, y, z, portee=42, intensite=1.3, rgb=(255, 196, 124)):
    k.lumiere((x, y, z), rgb, portee, intensite)


def flamme(k, x, y, z, h=1.6, r=0.42, mm=None):
    tour(k, "Flamme", [(0.05, 0), (r * .8, h * .16), (r, h * .32), (r * .62, h * .62), (r * .2, h * .88), (0.02, h)], 8, (mm or Matrix()) @ Matrix.Translation((x, y, z)))


def rouleau(k, a, b, r, m="Papier", bout="Cuivre", mm=None, n=8, embout=True):
    """Rouleau de papier avec ses deux embouts de cuivre."""
    a, b = Vector(a), Vector(b)
    tube(k, m, a, b, r, None, n, mm)
    if embout:
        d = (b - a).normalized()
        for p, s in ((a, -1), (b, 1)):
            D.tube(k, bout, [p, p + d * s * 0.35, p + d * s * 0.55], lambda t: r * (0.62 if t < .6 else .3), 6, mm)


def tablette(k, c, t, m="Argile", rz=0.0, ry=0.0, rx=0.0, b=0.12, mm=None):
    """Tablette d'argile coussinée, face gravée."""
    M_ = (mm or Matrix()) @ TR(*c, rz, rx, ry)
    bb(k, m, (0, 0, 0), t, b, 0, M_, 1)


# --- finition -------------------------------------------------------------
def decouper():
    """Un mesh trop lourd devient deux ou trois meshes de même matière."""
    for nom, k in bat.kits.items():
        for cle in list(k.groups):
            bm, _ = k.groups[cle]
            n = sum(len(f.verts) - 2 for f in bm.faces)
            parts = math.ceil(n / (commun.TRI_MAX * 0.97))
            if parts < 2:
                continue
            fs, cumul, coupes = list(bm.faces), 0, [[] for _ in range(parts)]
            for f in fs:
                coupes[min(parts - 1, int(cumul * parts / n))].append(f)
                cumul += len(f.verts) - 2
            for q in range(1, parts):
                neuf = f"{cle}_{'bcdefgh'[q - 1]}"
                bat.materiaux.setdefault(neuf, dict(bat.materiaux[cle]))
                b2, cor = k.bm(neuf), {}
                for f in coupes[q]:
                    vs = [cor.get(v) or cor.setdefault(v, b2.verts.new(v.co)) for v in f.verts]
                    if b2.faces.get(vs) is None:
                        b2.faces.new(vs)
            bmesh.ops.delete(bm, geom=[f for c in coupes[1:] for f in c], context="FACES")


def fermer_normales():
    """Volumes fermés : normales vers l'extérieur. Les surfaces ouvertes gardent l'orientation voulue."""
    for k in bat.kits.values():
        for bm, _ in k.groups.values():
            bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0004)
            vus = set()
            for f0 in bm.faces:
                if f0 in vus:
                    continue
                ilot, pile, ferme = [], [f0], True
                vus.add(f0)
                while pile:
                    f = pile.pop()
                    ilot.append(f)
                    for e in f.edges:
                        lf = e.link_faces
                        if len(lf) != 2:
                            ferme = False
                        for g in lf:
                            if g not in vus:
                                vus.add(g)
                                pile.append(g)
                if ferme and len(ilot) > 3:
                    vol = sum((f.verts[0].co.cross(f.verts[i].co)).dot(f.verts[i + 1].co) for f in ilot for i in range(1, len(f.verts) - 1))
                    if vol < 0:
                        bmesh.ops.reverse_faces(bm, faces=ilot)


def envers_invisible():
    """Aperçu fidèle à Roblox : la caméra ne voit pas l'envers des faces."""
    for mat in bpy.data.materials:
        nt = mat.node_tree
        if not nt or "Principled BSDF" not in nt.nodes or mat.get("envers"):
            continue
        mat["envers"] = 1
        p = nt.nodes["Principled BSDF"]
        g, l, x = nt.nodes.new("ShaderNodeNewGeometry"), nt.nodes.new("ShaderNodeLightPath"), nt.nodes.new("ShaderNodeMath")
        x.operation = "MULTIPLY"
        nt.links.new(g.outputs["Backfacing"], x.inputs[0])
        nt.links.new(l.outputs["Is Camera Ray"], x.inputs[1])
        t, mix = nt.nodes.new("ShaderNodeBsdfTransparent"), nt.nodes.new("ShaderNodeMixShader")
        out = next(n for n in nt.nodes if n.type == "OUTPUT_MATERIAL")
        nt.links.new(x.outputs[0], mix.inputs[0])
        nt.links.new(p.outputs[0], mix.inputs[1])
        nt.links.new(t.outputs[0], mix.inputs[2])
        nt.links.new(mix.outputs[0], out.inputs[0])


def ciel(rgb):
    monde = bpy.data.worlds.get("ciel") or bpy.data.worlds.new("ciel")
    monde.use_nodes = True
    nt = monde.node_tree
    n = nt.nodes.get("teinte") or nt.nodes.new("ShaderNodeRGB")
    if n.name != "teinte":
        n.name = "teinte"
        nt.links.new(n.outputs[0], nt.nodes["Background"].inputs["Color"])
    n.outputs[0].default_value = (*rgb, 1)


def perso(x, y, z, rot=0.0):
    """Personnage de 5 studs, pour l'échelle des aperçus seulement (jamais exporté)."""
    k = common_builder("perso_%d_%d" % (x, y))
    H = Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.radians(rot), 4, "Z")
    for m, c, t in (("a", (-.5, 0, 1), (.9, .9, 2)), ("a", (.5, 0, 1), (.9, .9, 2)), ("b", (0, 0, 2.95), (2, 1, 1.9)), ("c", (-1.42, 0, 2.95), (.8, .9, 1.9)),
                    ("c", (1.42, 0, 2.95), (.8, .9, 1.9)), ("c", (0, 0, 4.45), (1.15, 1.15, 1.1)), ("d", (0, .12, 4.75), (1.3, 1.3, .7)), ("d", (0, .75, 2.6), (2.1, .25, 3.2))):
        D.boite(k, m, c, t, .14, 0, H)
    for m, (bm, rgb) in k.groups.items():
        me = bpy.data.meshes.new("perso_" + m)
        bm.to_mesh(me)
        me.materials.append(commun.common.material("perso_" + m, rgb))
        bpy.context.scene.collection.objects.link(bpy.data.objects.new("perso_" + m, me))


def common_builder(nom):
    col = {"a": (58, 50, 62), "b": (176, 54, 44), "c": (224, 172, 132), "d": (44, 62, 96)}

    class _K(commun.common.Builder):
        def bm(self, key, rgb=None):
            return super().bm(key, col[key])
    return _K(nom)
