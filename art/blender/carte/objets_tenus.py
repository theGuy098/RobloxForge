"""Objets tenus en main pendant les gestes : récolte, forge, pêche, cuisine, carte, sac, carnet.

Usage (depuis la racine) :
    sh tools/blender/file4.sh art/blender/carte/objets_tenus.py -- [--only pioche,sac]     exporte GLB et manifeste
    sh tools/blender/file4.sh art/blender/carte/objets_tenus.py -- --planche [--cases 0,3]
    sh tools/blender/file4.sh tools/blender/controle_studio.py -- objets_tenus

Chaque objet se dessine dans son repère d'outil (Z = vers le bout utile, X = côté du tranchant ou de la face), puis `repere` le tourne dans
le repère de l'objet du jeu (GestureData, AnimVieData, ForgeAnimData) : l'origine du GLB est le point de prise, les stations du jeu ne changent pas.
La planche rejoue les vrais gestes du jeu (calculés par lune) sur un corps R15.
"""
import json
import math
import os
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import petits_outils as P  # noqa: E402
from mathutils import Matrix, Vector, noise  # noqa: E402

O, TAU, lerp = P.O, math.tau, P.lerp
P.Modele.poutre = O.Modele.poutre                                  # le tri des doublons arrondit à 0,1 stud : trop gros ici

TEINTES = dict(
    Bois=((176, 122, 76), "Bois"), BoisF=((118, 78, 48), "Bois"), BoisC=((196, 150, 98), "Bois"),
    Fer=((150, 156, 166), "Fer"), FerF=((104, 106, 114), "Fer"), FerC=((214, 220, 230), "Fer"),
    Cuir=((142, 86, 50), "Cuir"), CuirF=((94, 58, 36), "Cuir"), CuirR=((140, 50, 42), "Cuir"), CuirB=((52, 72, 110), "Cuir"),
    Laiton=((214, 168, 86), "Laiton"), LaitonF=((164, 120, 56), "Laiton"),
    Toile=((206, 186, 146), "Toile"), ToileR=((168, 84, 58), "Toile"), Corde=((202, 174, 122), "Toile"), Ble=((226, 184, 92), "Toile"), BleC=((240, 210, 130), "Toile"),
    Papier=((240, 226, 192), "Papier"), PapierF=((210, 186, 142), "Papier"), Encre=((104, 76, 52), "Papier"), Cire=((176, 44, 38), "Papier"),
    Mer=((150, 178, 176), "Papier"), Pre=((196, 196, 128), "Papier"), Foret=((112, 134, 84), "Papier"), Roche=((176, 158, 132), "Papier"),
    Vert=((110, 148, 74), "Plat"), Rouge=((196, 62, 50), "Plat"), Viande=((168, 88, 54), "Plat"), Soupe=((222, 142, 66), "Plat"), Mousse=((252, 246, 232), "Plat"),
    Creme=((238, 220, 184), "Plat"), Verre=((120, 176, 190), "Plat"), Eau2=((84, 128, 160), "Plat"), Encre2=((46, 40, 44), "Plat"),
    Chaud=((132, 138, 150), "Chaud"), Eau=((104, 156, 178), "Eau"), Glow=((255, 206, 120), "Glow"), Grain=((166, 156, 140), "Pierre"), GrainF=((112, 106, 100), "Pierre"),
    _matieres=dict(Bois=("Wood", "bois"), Fer=("Metal", "metal_martele"), Cuir=("Leather", "cuir"), Laiton=("Metal", "metal_brosse"), Toile=("Fabric", None),
                   Papier=("SmoothPlastic", None), Plat=("SmoothPlastic", None), Chaud=("Metal", "metal_martele"), Eau=("SmoothPlastic", None), Glow=("Neon", None),
                   Pierre=("Slate", None)),
    _mousse=0.0, _usure=.45, _ao=.6)
ARETES = dict(Bois=.22, Fer=.30, Cuir=.34, Laiton=.26, Toile=.24, Pierre=.3, Plat=.12)
REGISTRE = []
RX = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))        # (x, y, z) de Roblox -> Blender
AXES = {"+X": (1, 0, 0), "-X": (-1, 0, 0), "+Y": (0, 1, 0), "-Y": (0, -1, 0), "+Z": (0, 0, 1), "-Z": (0, 0, -1)}


def repere(haut, lame):
    z, x = Vector(AXES[haut]), Vector(AXES[lame])
    y = z.cross(x)
    return Matrix(((x.x, y.x, z.x, 0), (x.y, y.y, z.y, 0), (x.z, y.z, z.z, 0), (0, 0, 0, 1)))


def modele(nom, haut, lame, notes, grain=7.0, **plus):
    def deco(fn):
        M = RX @ repere(haut, lame)

        def f(m):
            with m.a(m=M):
                fn(m)
            for cle, k in (("Bois", .10), ("Fer", .09), ("Cuir", .10), ("Papier", .05), ("Chaud", .05)):
                m.post[cle] = grain_fin(k)
        REGISTRE.append(dict(nom=nom, fn=f, notes=notes, prof=12.0, grain=grain, aretes=ARETES, plus=dict(axe_outil=haut, axe_face=lame, hors_sol=True, **plus)))
        return fn
    return deco


def grain_fin(k):
    def f(Q):
        return P.np.array([[1 + k * noise.noise(Vector(p) * 5) + k * .6 * noise.noise(Vector(p) * 17)] * 3 for p in Q])
    return f


# ================================================================================================ formes
def loft(m, cle, rangs, bouts=True):
    """Sections de même nombre de points, reliées ; volume fermé."""
    n = len(rangs[0])
    V = [tuple(p) for r in rangs for p in r]
    F = [(i * n + k, i * n + (k + 1) % n, (i + 1) * n + (k + 1) % n, (i + 1) * n + k) for i in range(len(rangs) - 1) for k in range(n)]
    if bouts:
        F += [tuple(range(n))[::-1], tuple((len(rangs) - 1) * n + k for k in range(n))]
    m.ajoute(cle, V, F)


def manche(m, cle, S, n=8):
    """S = [(x, z, rayon x, rayon y)] : bois taillé, ovale, qui peut se courber dans le plan du tranchant."""
    loft(m, cle, [[(x + rx * math.cos(TAU * (k + .5) / n), ry * math.sin(TAU * (k + .5) / n), z) for k in range(n)] for x, z, rx, ry in S])


def gaine(m, z0, z1, r, tours=6, cle="CuirF", x=0.0, aplat=1.2, pente=.35, n=8):
    """Lanière enroulée : bourrelets un peu de biais."""
    p = [(r * .9, z0)]
    for i in range(tours):
        a, b = lerp(z0, z1, i / tours), lerp(z0, z1, (i + 1) / tours)
        p += [(r * 1.12, lerp(a, b, .22)), (r * 1.12, lerp(a, b, .78)), (r * .97, b)]
    S = Matrix(((1, 0, 0, x), (0, aplat, 0, 0), (pente, 0, 1, 0), (0, 0, 0, 1)))
    m.tour(cle, p, n, m=S)


def virole(m, z, r, h=.07, cle="Laiton", x=0.0, aplat=1.2, n=10):
    m.tour(cle, [(r, z - h / 2), (r * 1.12, z - h * .3), (r * 1.12, z + h * .3), (r, z + h / 2)], n, m=Matrix(((1, 0, 0, x), (0, aplat, 0, 0), (0, 0, 1, 0), (0, 0, 0, 1))))


def rivet(m, x, z, y, r=.035, cle="Laiton", h=.02):
    """Tête de rivet des deux côtés (y = demi-épaisseur)."""
    for s in (-1, 1):
        m.tour(cle, [(r, -h), (r, 0), (r * .55, h)], 6, m=Matrix.Translation((x, s * y, z)) @ Matrix.Rotation(-s * math.pi / 2, 4, "X"))


def lame(m, S, ep, corps="Fer", fil="FerC", bout=.004):
    """S = [(dos, milieu, fil)] points (x, z) ; le fil affûté est une pièce claire à part. ep = épaisseur ou [ep par section]."""
    E = ep if isinstance(ep, (list, tuple)) else [ep] * len(S)
    loft(m, corps, [[(b[0], -e * .42, b[1]), (c[0], -e / 2, c[1]), (c[0], e / 2, c[1]), (b[0], e * .42, b[1])] for (b, c, _), e in zip(S, E)])
    loft(m, fil, [[(c[0], -e / 2, c[1]), (t[0], -bout, t[1]), (t[0], bout, t[1]), (c[0], e / 2, c[1])] for (_, c, t), e in zip(S, E)])


def bloc(m, cle, x, y, z, dx, dy, dz, b=.03, rz=0.0):
    if min(dx, dy, dz) < .056:                                      # menue pièce : une boîte simple suffit (12 triangles au lieu de 44)
        return m.bc(cle, x, y, z, dx, dy, dz, rz)
    m.biseau(cle, (x, y, z), (dx, dy, dz), b, rz)


def boule(m, cle, c, r, n=8, e=(1, 1, 1), bruit=0.0):
    k = max(3, n // 2)
    g = m.u(0, 40)
    f = (lambda a, t, z: 1 + bruit * noise.noise(Vector((math.cos(a) * 1.5 + g, math.sin(a) * 1.5, z / max(r, 1e-6) * 1.5)))) if bruit else None
    p = [(max(.012, r * math.sin(math.pi * i / k)), -r * math.cos(math.pi * i / k)) for i in range(k + 1)]
    m.tour(cle, p, n, module=f, m=Matrix.Translation(c) @ Matrix.Diagonal((*e, 1)))


def corde(m, pts, r=.03, n=5, cle="Corde"):
    m.tube(cle, pts, r, n)


# ================================================================================================ récolte
@modele("pioche", "+X", "+Z", "Pioche de mineur : une pointe, un pic plat. Deux mains.")
def pioche(m):
    manche(m, "Bois", [(-.02, -1.02, .10, .13), (-.02, -.94, .11, .14), (0, -.80, .078, .10), (.01, -.2, .072, .092), (0, .7, .076, .098), (0, 1.35, .085, .112), (0, 1.78, .098, .125)])
    gaine(m, -.80, -.30, .088, 6)
    virole(m, -.28, .094), virole(m, -.82, .10)
    # l'œil de fer, renforcé, coincé par un coin de bois
    bloc(m, "FerF", 0, 0, 1.58, .34, .34, .34, .05)
    bloc(m, "Fer", 0, 0, 1.40, .26, .29, .10, .03)
    bloc(m, "BoisF", 0, 0, 1.80, .10, .04, .06, .01)
    for s, larg in ((1, "pointe"), (-1, "pic")):
        R = []
        for i in range(8):
            t = i / 7
            x = s * lerp(.12, 1.12, t)
            z = 1.60 - .40 * t ** 1.9
            h = lerp(.18, .03, t ** 1.2)
            e = lerp(.145, .022, t ** 1.3) if larg == "pointe" else lerp(.115, .20, t ** 1.5)
            if larg == "pic":
                h = lerp(.18, .016, t)
            R.append([(x, -e, z - h * .8), (x, e, z - h * .8), (x, e * .72, z + h), (x, -e * .72, z + h)])
        loft(m, "Fer", R[:6])
        loft(m, "FerC", R[5:])
    rivet(m, 0, 1.58, .17, .045, "Laiton", .03)


@modele("hache", "+X", "+Y", "Cognée de bûcheron : manche courbe, fer barbu. Deux mains.")
def hache(m):
    manche(m, "Bois", [(.10, -1.02, .13, .10), (.07, -.93, .13, .105), (.0, -.78, .085, .076), (-.03, -.3, .085, .074), (0, .4, .09, .078), (.02, 1.0, .10, .082), (0, 1.62, .115, .085)])
    gaine(m, -.76, -.26, .092, 6, aplat=.86, x=-.02)
    virole(m, -.24, .096, aplat=.88, x=-.03)
    bloc(m, "FerF", -.02, 0, 1.38, .36, .27, .40, .05)
    bloc(m, "Fer", -.25, 0, 1.38, .16, .24, .32, .04)
    S = []
    for i in range(8):                                     # fer barbu : le fil descend plus bas que la joue
        t = i / 7
        z = lerp(.86, 1.80, t)
        c = math.sin(math.pi * t)
        S.append(((.10, lerp(1.24, 1.53, t)), (.60 + .10 * c, lerp(.96, 1.72, t)), (.74 + .16 * c, z)))
    lame(m, S, [.05, .13, .16, .17, .17, .16, .13, .05])
    bloc(m, "BoisF", 0, 0, 1.63, .12, .035, .05, .01)
    rivet(m, -.02, 1.38, .135, .05, "Laiton", .03)
    for z in (1.25, 1.51):
        bloc(m, "LaitonF", .20, 0, z, .04, .185, .03, .008)


@modele("faucille", "-Z", "-X", "Faucille : le croissant revient devant le poing, fil à l'intérieur. Main droite.")
def faucille(m):
    manche(m, "Bois", [(0, -.36, .085, .075), (0, -.31, .10, .09), (0, -.20, .072, .066), (0, .0, .088, .078), (0, .16, .078, .07), (0, .28, .066, .062)])
    virole(m, .27, .075, .10, aplat=.95), virole(m, -.27, .082, .04, aplat=.92)
    rivet(m, 0, .06, .078, .028), rivet(m, 0, -.10, .078, .028)
    loft(m, "FerF", [[(-.03, -.03, .28), (.03, -.03, .28), (.03, .03, .28), (-.03, .03, .28)], [(-.055, -.028, .46), (.04, -.028, .46), (.04, .028, .46), (-.055, .028, .46)], [(-.06, -.03, .60), (.05, -.03, .57), (.05, .03, .57), (-.06, .03, .60)]])
    S, E = [], []
    c, R = Vector((.44, .92)), .60
    for i in range(13):
        t = i / 12
        a = math.radians(lerp(222, -8, t))
        w = lerp(.11, .175, min(1, t * 4)) * (1 - max(0, t - .3) / .7) ** .75 + .012
        q = Vector((math.cos(a), math.sin(a)))
        r = R + .05 * math.sin(math.pi * t)
        S.append((tuple(c + q * r), tuple(c + q * (r - w * .55)), tuple(c + q * (r - w))))
        E.append(lerp(.055, .018, t))
    lame(m, S, E)


@modele("gerbe", "-Z", "-X", "Brassée de blé liée d'une corde, tenue par le lien. Main gauche.")
def gerbe(m):
    for i in range(20):
        a, r = i * 2.39996, math.sqrt((i + .5) / 20)
        d = Vector((math.cos(a), math.sin(a), 0))
        haut, bas = m.u(.72, 1.02), -m.u(.52, .70)
        p = [d * r * .24 + Vector((0, 0, bas)), d * r * .085 + Vector((0, 0, -.02)), d * r * .16 + Vector((0, 0, haut * .55)), d * r * .36 + Vector((0, 0, haut))]
        m.tube("Ble" if i % 3 else "BleC", [tuple(q) for q in p], .017, 3)
        e = p[3] - p[2]
        L = m.u(.26, .34)
        q = (e.normalized() + d * .25).to_track_quat("Z", "Y").to_matrix().to_4x4()
        m.tour("BleC" if i % 3 else "Ble", [(.012, -.02), (.052, L * .22), (.046, L * .6), (.012, L)], 4, m=Matrix.Translation(p[3]) @ q)
    for z in (-.05, .0, .05):
        m.anneau("Corde", (0, 0, z), .105, .030, 9, 4)
    corde(m, [(.10, .03, 0), (.18, .05, -.08), (.17, .10, -.22)], .022, 4), corde(m, [(.09, .05, .01), (.13, .13, -.06), (.10, .17, -.17)], .022, 4)


def vannerie(m, garni):
    """Panier rond tressé ; origine sous le fond."""
    n, rangs = 18, 6 if garni else 7
    pr = [(.36 + .15 * math.sin(math.pi / 2 * j / rangs), .03 + .50 * j / rangs) for j in range(rangs + 1)]
    V = lambda s: [[((r + s + (.022 if (i + j) % 2 else -.022) * (s >= 0)) * math.cos(TAU * i / n), (r + s + (.022 if (i + j) % 2 else -.022) * (s >= 0)) * math.sin(TAU * i / n), z) for i in range(n)] for j, (r, z) in enumerate(pr)]
    ext, inn = V(0), [[(.80 * r * math.cos(TAU * i / n), .80 * r * math.sin(TAU * i / n), z) for i in range(n)] for r, z in ((pr[-1][0] * 1.1, .50), (pr[1][0] * 1.05, .10))]
    loft(m, "Corde", ext + inn)
    for k in range(3):                                                             # bord tressé, trois brins
        m.tube("Bois" if k else "BoisC", [((.52 + .03 * math.cos(a * 7 + k * TAU / 3)) * math.cos(a), (.52 + .03 * math.cos(a * 7 + k * TAU / 3)) * math.sin(a), .54 + .03 * math.sin(a * 7 + k * TAU / 3)) for a in (TAU * i / 21 for i in range(22))], .024, 3)
    m.tour("Bois", [(.36, 0), (.40, .02), (.40, .06), (.36, .08)], 16)
    for k in range(2):                                                              # anse torsadée
        m.tube("BoisC" if k else "Bois", [(.50 * math.cos(a) + .022 * math.cos(a * 8 + k * math.pi), .022 * math.sin(a * 8 + k * math.pi), .48 + .70 * math.sin(a)) for a in (math.pi * i / 16 for i in range(17))], .032, 3)
    for s in (-1, 1):
        m.tour("Cuir", [(.062, -.05), (.07, -.02), (.07, .06), (.055, .09)], 6, s * .50, 0, .50)
    if garni:
        for x, y, z, r in ((-.17, -.16, .52, .17), (.15, -.20, .54, .16), (.0, .10, .60, .17)):
            boule(m, "Rouge", (x, y, z), r, 7, (1, 1, .9))
            corde(m, [(x, y, z + r * .75), (x + .02, y, z + r * 1.15)], .014, 3, "BoisF")
        for x, y, z, r in ((.26, .12, .52, .15), (-.24, .16, .54, .13)):
            m.tour("Creme", [(.05, 0), (.05, .16)], 5, x, y, z - .06)
            m.tour("Viande", [(r * .5, 0), (r, .02), (r * .75, .09), (.012, .13)], 8, x, y, z + .08)
        for i in range(3):
            a = i * 2.1 + .3
            m.tour("Vert", [(.012, 0), (.055, .12), (.012, .30)], 3, m=Matrix.Translation((.30 * math.cos(a), .30 * math.sin(a), .50)) @ Vector((math.cos(a) * .8, math.sin(a) * .8, .7)).to_track_quat("Z", "Y").to_matrix().to_4x4())


@modele("panier", "+Y", "+X", "Panier de vannier, vide. Posé, ou pendu au bras.")
def panier(m):
    vannerie(m, False)


@modele("panier_garni", "+Y", "+X", "Le même, plein : pommes, champignons, feuilles.")
def panier_garni(m):
    vannerie(m, True)


@modele("canne_a_peche", "+X", "-Y", "Canne de rivière : scion ligaturé, moulinet de laiton dessous. Deux mains. La ligne est un Beam depuis `bout`.")
def canne(m):
    m.point("bout", .06, 0, 4.58)
    courbe = lambda z: .06 * max(0, z / 4.6) ** 2
    manche(m, "BoisF", [(0, -.78, .06, .06), (0, -.74, .10, .10), (0, -.64, .10, .10), (0, -.56, .075, .075), (0, .42, .075, .075), (0, .55, .055, .055)])
    gaine(m, -.52, .30, .080, 7, aplat=1.0, n=6)
    virole(m, -.55, .086, .05, aplat=1), virole(m, .34, .086, .06, aplat=1), virole(m, .86, .062, .07, aplat=1)
    zz = (.5, 1.1, 1.75, 2.45, 3.1, 3.7, 4.2, 4.6)
    for a, b in zip(zz, zz[1:]):                                                   # bambou : nœuds marqués
        ra, rb = lerp(.050, .012, (a - .5) / 4.1), lerp(.050, .012, (b - .5) / 4.1)
        c = "BoisC" if zz.index(a) % 2 else "Bois"
        manche(m, c, [(courbe(a), a, ra * 1.25, ra * 1.25), (courbe(a), a + .05, ra, ra), (courbe(b), b - .02, rb * 1.05, rb * 1.05)], 6)
    for z in zz[1:-1]:
        r = lerp(.050, .012, (z - .5) / 4.1)
        m.tour("CuirR", [(r * 1.4, -.05), (r * 1.6, 0), (r * 1.4, .05)], 5, courbe(z), 0, z + .09)
        m.anneau("Laiton", (courbe(z) + r + .055, 0, z + .09), .045, .014, 6, 3, axe="Z")
    m.anneau("Laiton", (courbe(4.6) + .035, 0, 4.6), .035, .011, 7, 3, axe="Z")
    # moulinet : pied, deux flasques, fil, manivelle
    bloc(m, "LaitonF", .13, 0, .62, .16, .07, .22, .02)
    Y = Matrix.Translation((.27, 0, .62)) @ Matrix.Rotation(math.pi / 2, 4, "X")
    for s in (-1, 1):
        m.tour("Laiton", [(.18, -.014), (.18, .014)], 12, m=Y @ Matrix.Translation((0, 0, s * .10)))
    m.tour("Toile", [(.11, -.09), (.135, -.05), (.135, .05), (.11, .09)], 10, m=Y)
    m.poutre("LaitonF", (.27, -.14, .62), (.40, -.14, .70), .035, .05)
    m.cyl("LaitonF", (.27, -.10, .62), (.27, -.16, .62), .03, n=6)
    m.cyl("BoisF", (.40, -.13, .70), (.40, -.25, .70), .035, .045, n=6)


# ================================================================================================ cuisine
@modele("couteau_cuisine", "-Z", "-Y", "Couteau de cuisine large, manche riveté. Main droite.")
def couteau(m):
    manche(m, "BoisF", [(.03, -.30, .05, .05), (.05, -.27, .085, .062), (.02, -.16, .070, .058), (.0, .0, .078, .062), (.0, .14, .070, .058), (0, .22, .070, .058)])
    for z in (-.14, .0, .14):
        rivet(m, .01, z, .060, .024)
    bloc(m, "Laiton", .0, 0, .25, .17, .14, .07, .02)
    S = [((-.06, .28), (.12, .28), (.18, .28)), ((-.075, .50), (.16, .50), (.235, .50)), ((-.07, .80), (.15, .80), (.225, .80)), ((-.05, 1.0), (.13, .98), (.205, .97)), ((.045, 1.19), (.058, 1.19), (.07, 1.185))]
    lame(m, S, [.06, .055, .05, .04, .02])


@modele("louche", "+Z", "-Y", "Louche : cuilleron de fer, long manche de bois, crochet. Le cuilleron sort sous le petit doigt. Main droite.")
def louche(m):
    manche(m, "Bois", [(0, -.42, .055, .05), (0, -.36, .075, .065), (0, -.2, .062, .055), (0, .3, .060, .052), (0, .75, .050, .044)])
    gaine(m, -.16, .20, .068, 5, aplat=.9, cle="CuirF")
    m.anneau("Fer", (0, 0, -.49), .065, .017, 9, 4, axe="Y")
    virole(m, .74, .056, .12, aplat=.9)
    loft(m, "Fer", [[(x + a, b, z) for a, b in ((-w, -.018), (w, -.018), (w, .018), (-w, .018))] for x, z, w in ((0, .76, .035), (-.015, 1.0, .032), (-.05, 1.16, .045), (-.01, 1.27, .06), (.05, 1.34, .05))])
    R, e = .25, .03
    ext = [(max(.012, R * math.sin(a)), -R * .78 * math.cos(a)) for a in (math.pi / 2 * i / 5 for i in range(6))]
    inn = [(max(.012, (R - e) * math.sin(a)), -(R - e) * .78 * math.cos(a) + .004) for a in (math.pi / 2 * i / 4 for i in range(5))]
    T = Matrix.Translation((.10, 0, 1.49)) @ Matrix.Rotation(math.pi / 2, 4, "Y")
    m.tour("Fer", ext + [(R + .012, .015), (R - e, .015)] + inn[::-1], 14, m=T)


@modele("broche", "-Z", "-X", "Broche de fer garnie : viande, légumes. Main droite.")
def broche(m):
    m.cyl("Fer", (0, 0, .2), (0, 0, 1.95), .032, .028, 6), m.tour("FerC", [(.030, 0), (.036, .03), (.012, .2)], 6, z=1.93)
    manche(m, "Bois", [(0, -.40, .05, .05), (0, -.35, .08, .08), (0, -.22, .066, .066), (0, .0, .08, .08), (0, .2, .066, .066)])
    virole(m, .21, .07, .08, aplat=1), virole(m, -.27, .076, .04, aplat=1)
    m.anneau("Fer", (0, 0, -.46), .06, .016, 9, 4, axe="Y")
    bloc(m, "Fer", 0, 0, .30, .22, .06, .04, .012)
    for z, c, r, h in ((.52, "Viande", .235, .30), (.76, "Vert", .19, .13), (.98, "Viande", .25, .30), (1.21, "Creme", .18, .12), (1.42, "Viande", .225, .28), (1.65, "Rouge", .17, .15)):
        if c == "Viande":
            V, F = P.eclat(m.rng, (0, 0, z), (r * 2, r * 1.85, h * 1.1), m.u(0, 90), 5, .72, 2, k=(.8, .95))
            m.ajoute("Viande", [tuple(v) for v in V], F)
        else:
            m.tour(c, [(r * .6, -h / 2), (r, -h * .28), (r, h * .28), (r * .6, h / 2)], 7, z=z, m=Matrix.Rotation(m.u(-.15, .15), 4, "X"))


@modele("cuillere", "-Z", "+Y", "Cuillère de bois et sa bouchée. Main droite.")
def cuillere(m):
    manche(m, "Bois", [(0, -.30, .035, .05), (0, -.24, .05, .06), (0, .1, .034, .04), (0, .36, .032, .042)], 6)
    e = Matrix.Translation((.0, 0, .52)) @ Matrix.Rotation(-math.pi / 2, 4, "Y") @ Matrix.Diagonal((1.38, 1, 1, 1))
    m.tour("Bois", [(.02, -.075), (.075, -.055), (.115, 0), (.118, .02), (.10, .02), (.07, -.01), (.012, -.02)], 10, m=Matrix.Translation((0, 0, .50)) @ Matrix.Rotation(math.pi / 2, 4, "Y") @ Matrix.Diagonal((1.38, 1, 1, 1)))
    m.tour("Soupe", [(.02, -.03), (.092, 0), (.085, .035), (.04, .06), (.012, .065)], 8, m=Matrix.Translation((0, 0, .50)) @ Matrix.Rotation(math.pi / 2, 4, "Y") @ Matrix.Diagonal((1.38, 1, 1, 1)))


@modele("gobelet", "+Y", "-X", "Gobelet de bois tourné, cerclé de laiton. Tenu par le flanc.")
def gobelet(m):
    m.tour("Bois", [(.15, -.30), (.185, -.29), (.17, -.22), (.175, -.05), (.215, .27), (.205, .29), (.185, .27), (.15, .10), (.012, .09)], 14)
    for z, r in ((-.20, .172), (.14, .20)):
        m.tour("Laiton", [(r - .01, z - .035), (r + .018, z - .025), (r + .026, z + .025), (r, z + .035)], 14)
    m.tour("Soupe", [(.13, .15), (.186, .20), (.186, .215), (.012, .225)], 12)


@modele("chope", "+Y", "+X", "Chope de douves cerclée, mousse qui déborde. L'anse est côté +X : elle passe dans le poing.")
def chope(m):
    n = 12
    for i in range(n):                                                              # douves
        a0, a1 = TAU * (i + .04) / n, TAU * (i + .96) / n
        rg = lambda z, r: [(r * math.cos(a0), r * math.sin(a0), z), (r * math.cos(a1), r * math.sin(a1), z), ((r - .05) * math.cos(a1), (r - .05) * math.sin(a1), z), ((r - .05) * math.cos(a0), (r - .05) * math.sin(a0), z)]
        loft(m, ("Bois", "BoisC", "Bois", "BoisF")[i % 4], [rg(-.30, .25), rg(.0, .235), rg(.28, .215)])
    m.tour("BoisF", [(.20, -.29), (.205, -.25), (.012, -.24)], 12)
    for z, r in ((-.21, .247), (.18, .225)):
        m.tour("Laiton", [(r, z - .04), (r + .018, z - .03), (r + .018, z + .03), (r, z + .04)], 14)
    m.tour("Mousse", [(.17, .16), (.19, .27), (.17, .33), (.09, .37), (.012, .38)], 10, module=lambda a, t, z: 1 + .09 * math.sin(a * 4 + z * 9))
    for x, y, z, r in ((-.17, -.10, .29, .075), (-.05, .18, .30, .07), (-.225, -.06, .20, .05), (.10, -.13, .34, .07)):
        boule(m, "Mousse", (x, y, z), r, 6)
    loft(m, "BoisF", [[(x + ux * a, b, z + uz * a) for a, b in ((-.03, -.045), (.03, -.045), (.03, .045), (-.03, .045))] for x, z, ux, uz in ((.20, .17, 0, 1), (.32, .19, .3, .95), (.40, .10, 1, .2), (.40, -.10, 1, -.1), (.34, -.20, .5, -.9), (.21, -.19, 0, -1))])


@modele("bol", "+Y", "-X", "Bol de soupe fumante : bois tourné, légumes. Sur la paume gauche, ou posé.")
def bol(m):
    m.tour("Bois", [(.16, -.17), (.19, -.16), (.17, -.12), (.27, -.05), (.345, .10), (.35, .15), (.325, .16), (.29, .08), (.012, .03)], 16)
    m.tour("BoisF", [(.332, .06), (.352, .075), (.356, .10), (.345, .115)], 16)
    m.tour("Soupe", [(.27, .06), (.305, .10), (.30, .115), (.012, .12)], 14)
    for x, y, c, r in ((-.12, -.08, "Rouge", .06), (.10, -.12, "Creme", .055), (.04, .10, "Vert", .055), (-.10, .13, "Creme", .05), (.17, .06, "Rouge", .05), (-.02, -.02, "Viande", .065)):
        bloc(m, c, x, y, .125, r * 1.7, r * 1.4, .06, .015, m.u(0, 90))


# ================================================================================================ forge
def tete_chaude(m, z, h, w, d):
    """Fer du marteau de forge : pièce `Chaud`, celle qui rougit. x = face de frappe."""
    o = lambda x, a, b: [(x, a * math.cos(TAU * (k + .5) / 8) * 1.08, z + b * math.sin(TAU * (k + .5) / 8) * 1.08) for k in range(8)]
    loft(m, "Chaud", [o(h, w * .82, d * .82), o(h - .03, w, d), o(h - .13, w, d), o(h - .17, w * .78, d * .78), o(.13, w * .78, d * .78), o(.10, w * .95, d * .95), o(-.12, w * .95, d * .95), o(-.15, w * .74, d * .74)])


@modele("marteau_forge", "-Z", "-Y", "Marteau de forge : face ronde, panne en coin. La pièce `Chaud` suit la chaleur. Main droite.", piece_chaude="Chaud")
def marteau_forge(m):
    manche(m, "Bois", [(0, -.42, .08, .07), (0, -.36, .105, .09), (0, -.22, .078, .066), (0, .15, .074, .062), (0, .6, .066, .056), (0, 1.0, .078, .062), (0, 1.17, .085, .068)])
    gaine(m, -.20, .24, .082, 6, aplat=.86)
    virole(m, .26, .082, .06, aplat=.86), virole(m, -.22, .088, .05, aplat=.86)
    tete_chaude(m, .98, .43, .185, .185)
    o = lambda x, a, b: [(x, -a, .98 - b), (x, a, .98 - b), (x, a, .98 + b), (x, -a, .98 + b)]
    loft(m, "Chaud", [o(-.13, .13, .13), o(-.28, .10, .15), o(-.42, .022, .17), o(-.44, .012, .165)])
    for x in (.115, -.135):
        bloc(m, "Laiton", x, 0, .98, .035, .375, .375, .012)
    bloc(m, "BoisF", 0, 0, 1.19, .03, .11, .03, .006)


@modele("marteau_fin", "-Z", "-Y", "Petit marteau de réparation, face de laiton. Main droite.")
def marteau_fin(m):
    manche(m, "Bois", [(0, -.32, .05, .045), (0, -.27, .072, .062), (0, -.12, .056, .048), (0, .3, .046, .040), (0, .72, .052, .042), (0, .86, .056, .046)])
    gaine(m, -.20, .10, .058, 5, aplat=.88)
    bloc(m, "FerF", 0, 0, .74, .16, .15, .17, .03)
    X = Matrix.Translation((0, 0, .74)) @ Matrix.Rotation(math.pi / 2, 4, "Y")
    m.tour("Fer", [(.06, .05), (.055, .13), (.085, .17), (.085, .21)], 10, m=X)
    m.tour("Laiton", [(.088, .205), (.095, .22), (.095, .26), (.08, .285)], 10, m=X)
    loft(m, "Fer", [[(x, -a, .74 - b), (x, a, .74 - b), (x, a, .74 + b), (x, -a, .74 + b)] for x, a, b in ((-.05, .055, .055), (-.15, .04, .07), (-.26, .010, .085))])


@modele("pince_forge", "-Z", "+X", "Pince de forge : longues branches, mors plats refermés sur la pièce. Main gauche ; se pose avec `lame_ebauche`.")
def pince(m):
    for s in (-1, 1):
        r = lambda x, z, w, y=0.0: [(x - w, y - .035, z), (x + w, y - .035, z), (x + w, y + .035, z), (x - w, y + .035, z)]
        loft(m, "Fer", [r(s * .10, -.62, .028), r(s * .105, -.50, .032), r(s * .085, -.1, .034), r(s * .075, .2, .036), r(s * .02, .40, .05, s * .036), r(-s * .035, .50, .05, s * .036),
                        r(-s * .06, .62, .036, s * .02)])
        # mors : une plaque dessus, une dessous
        loft(m, "FerF", [[(-a, s * y0, z), (a, s * y0, z), (a, s * y1, z), (-a, s * y1, z)] for z, a, y0, y1 in ((.56, .06, .045, .085), (.66, .09, .055, .10), (.84, .10, .050, .088))])
        boule(m, "FerF", (s * .10, 0, -.63), .05, 6)
    rivet(m, 0, .42, .078, .055, "FerC", .03)
    m.anneau("Laiton", (0, 0, -.34), .12, .018, 10, 4)


@modele("lame_ebauche", "-Z", "+X", "Lame qu'on forge : épaisse, encore brute ; toute la pièce `Chaud` suit la chaleur. Même origine que la pince.", piece_chaude="Chaud")
def ebauche(m):
    R = []
    for z, w, e in ((.60, .10, .045), (.78, .105, .05), (.84, .155, .055), (1.1, .165, .055), (1.4, .150, .052), (1.7, .140, .046), (1.92, .10, .036), (2.08, .02, .014)):
        w, e, d = w * m.u(.96, 1.05), e * m.u(.94, 1.06), m.u(-.008, .008)
        R.append([(-w + d, 0, z), (-w * .45 + d, -e, z), (w * .45 + d, -e, z), (w + d, 0, z), (w * .45 + d, e, z), (-w * .45 + d, e, z)])
    loft(m, "Chaud", R)


@modele("pierre_a_polir", "+Y", "+Z", "Pierre à aiguiser gainée de cuir, sous la paume droite.")
def pierre(m):
    V, F = P.eclat(m.rng, (0, 0, 0), (.30, .13, .66), 0, 4, .42, 2, k=(.9, .97))
    m.ajoute("Grain", [tuple(v) for v in V], F)
    for z in (-.17, .15):
        bloc(m, "Cuir", 0, 0, z, .318, .152, .11, .02)
    bloc(m, "Laiton", 0, -.08, .15, .07, .02, .07, .008)


@modele("seau", "+Y", "+X", "Seau de douves cerclé de fer, plein. `Eau` : pièce à part, à teinter (trempe bleue, lait crème). Posé.", grain=4.0)
def seau(m):
    n = 14
    r = lambda z: .50 + .115 * z / 1.5
    for i in range(n):
        a0, a1 = TAU * (i + .03) / n, TAU * (i + .97) / n
        h = 1.50 + m.u(-.02, .03)
        rg = lambda z, e=.07: [(q * math.cos(a), q * math.sin(a), z) for q, a in ((r(z), a0), (r(z), a1), (r(z) - e, a1), (r(z) - e, a0))]
        loft(m, ("Bois", "BoisC", "Bois", "BoisF")[(i * 5) % 4], [rg(0), rg(h)])
    m.tour("BoisF", [(.45, .05), (.47, .12), (.012, .13)], 12)
    for z in (.30, 1.14):
        m.tour("FerF", [(r(z) - .01, z - .075), (r(z) + .025, z - .065), (r(z) + .03, z + .065), (r(z), z + .075)], 18)
    m.tour("Eau", [(.44, 1.22), (.535, 1.28), (.53, 1.30), (.012, 1.305)], 16)
    for s in (-1, 1):
        bloc(m, "Fer", s * .60, 0, 1.38, .06, .16, .30, .02)
        m.anneau("Fer", (s * .645, 0, 1.44), .05, .016, 7, 3, axe="Y")
    m.tube("Corde", [(s_ * .645, -.12 * math.sin(math.pi * t) - .55 * math.sin(math.pi * t), 1.42 + .16 * math.sin(math.pi * t)) for t, s_ in ((i / 10, 1 - 2 * i / 10) for i in range(11))], .032, 5)


@modele("lingot", "+Y", "+X", "Lingot brut, dépouille sur les flancs ; toute la pièce `Chaud` suit la chaleur. Main droite.", piece_chaude="Chaud")
def lingot(m):
    r = lambda z, x, y: [(-x, -y, z), (x, -y, z), (x, y, z), (-x, y, z)]
    loft(m, "Chaud", [r(-.15, .11, .35), r(-.12, .135, .39), r(.10, .10, .35), r(.13, .08, .33)])
    loft(m, "Chaud", [r(.125, .045, .20), r(.15, .035, .19)])


@modele("epee_neuve", "-Z", "-Y", "L'arme qui sort de la forge : poignée gainée, garde de laiton, lame `Chaud`. Main droite.", piece_chaude="Chaud")
def epee(m):
    manche(m, "Bois", [(0, -.38, .06, .055), (0, 0, .078, .066), (0, .36, .064, .058)])
    gaine(m, -.34, .32, .076, 8, aplat=.86)
    m.tour("Laiton", [(.05, -.58), (.115, -.53), (.125, -.46), (.09, -.39), (.05, -.37)], 8)
    loft(m, "Laiton", [[(x, -e, z - h), (x, e, z - h), (x, e, z + h), (x, -e, z + h)] for x, e, h, z in ((-.46, .05, .05, .50), (-.38, .06, .075, .47), (-.12, .085, .07, .42), (.12, .085, .07, .42), (.38, .06, .075, .47), (.46, .05, .05, .50))])
    loft(m, "Chaud", [[(-w, 0, z), (-w * .3, -e, z), (w * .3, -e, z), (w, 0, z), (w * .3, e, z), (-w * .3, e, z)] for z, w, e in ((.44, .165, .05), (.8, .16, .048), (2.2, .13, .038), (2.62, .10, .03), (2.95, .012, .008))])


@modele("champignon", "+Y", "+X", "Champignon à chapeau rouge, tout juste cueilli. Main droite.")
def champignon(m):
    m.tour("Creme", [(.05, -.19), (.085, -.15), (.065, -.02), (.06, .14)], 8)
    m.tour("Creme", [(.05, .07), (.19, .085), (.19, .11), (.05, .13)], 12)
    m.tour("Rouge", [(.17, .10), (.225, .10), (.215, .17), (.15, .26), (.07, .30), (.012, .31)], 12)
    for a, r, z in ((.3, .165, .235), (2.2, .145, .255), (4.1, .17, .23), (5.3, .06, .30)):
        boule(m, "Mousse", (r * math.cos(a), r * math.sin(a), z), .036, 6, (1, 1, .6))


@modele("pomme", "+Y", "+X", "Pomme rouge, sa queue et une feuille. Main droite.")
def pomme(m):
    m.tour("Rouge", [(.05, -.16), (.11, -.185), (.18, -.10), (.215, .03), (.185, .14), (.10, .185), (.03, .145)], 12)
    m.tube("BoisF", [(0, 0, .12), (.01, 0, .22), (.045, 0, .30)], .018, 5)
    loft(m, "Vert", [[(x, -w, z - .008), (x, w, z - .008), (x, w, z + .008), (x, -w, z + .008)] for x, w, z in ((.02, .012, .24), (.10, .065, .275), (.18, .055, .27), (.25, .008, .235))])


@modele("poisson", "+Z", "+Y", "Poisson de rivière pendu à la ligne, tête en haut. Main gauche.")
def poisson(m):
    m.tube("Creme", [(0, 0, .08), (0, 0, .30), (.01, 0, .52)], .012, 4)
    R = [(.46, .05, .035, 0), (.54, .11, .075, 0), (.72, .18, .11, .0), (.95, .215, .12, .0), (1.2, .17, .09, 0), (1.42, .085, .05, 0), (1.52, .06, .035, 0)]
    loft(m, "Verre", [[(x0 + w * math.cos(TAU * (k + .5) / 10), e * math.sin(TAU * (k + .5) / 10), z) for k in range(10)] for z, w, e, x0 in R])
    loft(m, "Creme", [[(-w * .42 + w * .64 * math.cos(TAU * (k + .5) / 8), (e + .012) * .92 * math.sin(TAU * (k + .5) / 8), z) for k in range(8)] for z, w, e, _ in R[1:6]])   # ventre clair
    n = lambda S: loft(m, "Eau2", [[(a, -.012, z), (b, -.012, z), (b, .012, z), (a, .012, z)] for z, a, b in S])
    n([(1.50, -.055, .055), (1.62, -.15, .15), (1.80, -.25, .25)])                                                                   # queue, dorsale, ventrale
    n([(.74, .16, .20), (.90, .19, .33), (1.12, .15, .28), (1.26, .12, .15)]), n([(1.0, -.24, -.18), (1.14, -.30, -.15), (1.24, -.20, -.12)])
    for s in (-1, 1):
        boule(m, "Mousse", (.045, s * .072, .60), .034, 6), boule(m, "Encre2", (.045, s * .098, .60), .018, 6)


@modele("plat_garni", "+Y", "+X", "Plat de fête : volaille rôtie, légumes, herbes. Tenu à deux mains.")
def plat_garni(m):
    m.tour("BoisF", [(.36, -.05), (.42, -.04), (.575, .03), (.58, .07), (.54, .075), (.42, .02), (.012, .015)], 18)
    m.tour("Laiton", [(.572, .035), (.592, .045), (.592, .062), (.575, .072)], 18)
    boule(m, "Viande", (0, -.02, .17), .27, 10, (1.12, .86, .74))                                                                   # corps, blancs, cuisses, ailes
    for s in (-1, 1):
        boule(m, "Viande", (-.13, s * .09, .25), .15, 8, (1.25, .8, .8))
        boule(m, "Viande", (.17, s * .20, .17), .12, 8, (1.3, .9, 1))
        m.cyl("Creme", (.28, s * .22, .19), (.42, s * .25, .25), .026, n=5), boule(m, "Creme", (.43, s * .25, .255), .042, 6)
        boule(m, "Viande", (-.08, s * .245, .16), .085, 6, (1.5, .7, .9))
    for a, r, c, q in ((2.3, .40, "Rouge", .085), (2.75, .42, "Soupe", .08), (3.5, .42, "Rouge", .08), (3.95, .40, "Soupe", .085), (1.6, .41, "Soupe", .07), (4.75, .41, "Rouge", .07)):
        boule(m, c, (r * math.cos(a), r * math.sin(a), .075 + q * .5), q, 7)
    for i in range(7):
        a = .5 + i * .9
        m.tour("Vert", [(.012, 0), (.045, .06), (.012, .17)], 3, m=Matrix.Translation((.36 * math.cos(a), .36 * math.sin(a), .04)) @ Vector((math.cos(a), math.sin(a), .5)).to_track_quat("Z", "Y").to_matrix().to_4x4())


@modele("epee_brisee", "-Z", "-Y", "La pièce à réparer : poignée, garde et moignon de lame. Main gauche.")
def epee_brisee(m):
    manche(m, "Bois", [(0, -.58, .055, .05), (0, -.36, .074, .062), (0, -.14, .062, .055)])
    gaine(m, -.55, -.18, .072, 5, aplat=.86)
    m.tour("Laiton", [(.04, -.73), (.10, -.69), (.11, -.63), (.075, -.57), (.045, -.56)], 8)
    loft(m, "Laiton", [[(x, -e, z - h), (x, e, z - h), (x, e, z + h), (x, -e, z + h)] for x, e, h, z in ((-.37, .05, .05, -.04), (-.30, .055, .065, -.06), (-.10, .075, .06, -.10), (.10, .075, .06, -.10), (.30, .055, .065, -.06), (.37, .05, .05, -.04))])
    loft(m, "Fer", [[(-w, 0, z), (-w * .3, -e, z), (w * .3, -e, z), (w, 0, z), (w * .3, e, z), (-w * .3, e, z)] for z, w, e in ((-.08, .15, .046), (.4, .145, .044), (.78, .14, .042))])
    B = [(-.14, 0), (-.042, -.042), (.042, -.042), (.14, 0), (.042, .042), (-.042, .042)]                                       # cassure en biais, métal clair
    loft(m, "FerC", [[(x, y, .78) for x, y in B], [(x, y, z) for (x, y), z in zip(B, (1.04, .90, .97, .84, .93, .95))]])


# ================================================================================================ carte, livres, papiers (face vers le lecteur = -Y local)
def feuille_papier(m, l, h, ep=.022, cle="Papier", bords="PapierF", dent=.018, n=9, k=11):
    """Parchemin plat au bord irrégulier : liseré sombre, page claire légèrement devant."""
    def tour_(l, h, d):
        p = [(lerp(-l, l, i / n), -h) for i in range(n)] + [(l, lerp(-h, h, i / k)) for i in range(k)] + [(lerp(l, -l, i / n), h) for i in range(n)] + [(-l, lerp(h, -h, i / k)) for i in range(k)]
        return [(x + m.u(-d, d), z + m.u(-d, d)) for x, z in p]
    m.plaque(bords, tour_(l / 2, h / 2, dent), ep)
    with m.a(0, -ep * .5, 0):
        m.plaque(cle, tour_(l / 2 - .055, h / 2 - .055, dent * .8), ep * .7)


def trait(m, pts, w=.018, y=-.026, cle="Encre"):
    for a, b in zip(pts, pts[1:]):
        a, b = Vector(a), Vector(b)
        d = (b - a).normalized() * w * .3
        m.poutre(cle, (a.x - d.x, y, a.y - d.y), (b.x + d.x, y, b.y + d.y), .012, w, haut=(0, 1, 0) if False else (-(b - a).y, 0, (b - a).x))


def tache(m, cle, pts, y=-.024, ep=.008):
    with m.a(0, y, 0):
        m.plaque(cle, pts, ep)


@modele("carte_feuille", "+Y", "+X", "Carte dépliée : largeur nominale 2,16 (à étirer sur l'écart des mains), encre en relief. Aucun nom de lieu.")
def carte_feuille(m):
    feuille_papier(m, 2.16, 1.54)
    tache(m, "Mer", [(-.98, -.68), (-.42, -.68), (-.50, -.52), (-.40, -.36), (-.56, -.20), (-.52, .02), (-.70, .14), (-.72, .32), (-.98, .40)])
    tache(m, "Pre", [(-.34, -.30), (-.02, -.46), (.34, -.40), (.44, -.14), (.24, .06), (-.10, .08), (-.36, -.06)])
    tache(m, "Foret", [(.40, -.60), (.86, -.62), (.94, -.34), (.72, -.18), (.50, -.28)])
    tache(m, "Roche", [(-.40, .34), (-.10, .24), (.34, .28), (.62, .42), (.56, .66), (-.24, .66), (-.46, .54)])
    for x, z, h in ((-.26, .36, .20), (-.08, .32, .27), (.12, .36, .22), (.30, .34, .28), (.46, .42, .18)):         # monts
        tache(m, "Encre", [(x - h * .55, z), (x + h * .55, z), (x, z + h)], -.031, .008)
        tache(m, "Papier", [(x - h * .36, z + h * .06), (x - h * .02, z + h * .06), (x - h * .01, z + h * .80)], -.036, .006)
    for x, z in ((.52, -.52), (.64, -.40), (.78, -.50), (.70, -.28), (.84, -.36)):                                 # sapins
        tache(m, "Encre", [(x - .045, z), (x + .045, z), (x, z + .13)], -.031, .008)
    trait(m, [(.02, .30), (.06, .14), (-.06, .02), (-.02, -.14), (-.18, -.26), (-.30, -.40), (-.46, -.44)], .030, -.030, "Mer")    # rivière
    for a, b in zip([(.78, .30), (.62, .16), (.44, .10), (.26, -.04), (.14, -.20)], [(.70, .22), (.52, .12), (.35, .04), (.19, -.12), (.12, -.29)]):
        trait(m, [a, b], .028, -.032, "Cire")                                                                     # route pointillée
    for r, c in ((.785, 1), (.665, -1)):
        trait(m, [(.785 + .055 * c, .30 - .055), (.785 - .055 * c, .30 + .055)], .032, -.034, "Cire")
    tache(m, "Encre", [(.09, -.36), (.17, -.36), (.17, -.30), (.13, -.25), (.09, -.30)], -.032, .010)               # maison
    for i in range(8):                                                                                              # rose des vents
        a, r = TAU * i / 8, .17 if i % 2 == 0 else .10
        c, s = math.cos(a), math.sin(a)
        tache(m, "Encre" if i % 2 == 0 else "Cire", [(-.78 - s * .03, -.42 + c * .03), (-.78 + s * .03, -.42 - c * .03), (-.78 + c * r, -.42 + s * r)][::1], -.034, .010)
    for i in range(8):                                                                                              # au dos, ce que voient les autres : une rose tamponnée
        a, r = TAU * i / 8, .40 if i % 2 == 0 else .24
        c, s = math.cos(a), math.sin(a)
        tache(m, "Cire" if i % 2 else "Encre", [(-s * .07, c * .07), (s * .07, -c * .07), (c * r, s * r)], .016, .012)
    for x in (-.985, .985):
        trait(m, [(x, -.68), (x, .68)], .014, -.028)
    for z in (-.68, .68):
        trait(m, [(-.985, z), (.985, z)], .014, -.028)


@modele("carte_baton", "+Y", "+X", "Un des deux bâtons de la carte. `Papier` : le rouleau, à amincir (x et z) quand la carte s'ouvre ; le bois ne change pas.")
def carte_baton(m):
    m.tour("Papier", [(.125, -.77), (.146, -.75), (.152, .1), (.147, .75), (.125, .77)], 12)
    m.tour("PapierF", [(.09, -.775), (.10, -.78), (.10, .78), (.09, .775)], 10)
    trait_ = [(.150 * math.cos(a), .150 * math.sin(a)) for a in (.3, .5)]
    loft(m, "PapierF", [[(trait_[0][0] * k, trait_[0][1] * k, z) for k in (.98, 1.05)] + [(trait_[1][0] * k, trait_[1][1] * k, z) for k in (1.05, .98)] for z in (-.745, .745)])
    for s in (-1, 1):
        p = [(.05, .70), (.055, .80), (.085, .83), (.085, .86), (.045, .89), (.06, .93), (.07, .97), (.045, 1.02), (.012, 1.04)]
        m.tour("BoisF", p if s > 0 else [(r, -z) for r, z in p][::-1], 10)
        m.tour("Laiton", [(.088, s * .845 - .018), (.097, s * .845 - .008), (.097, s * .845 + .008), (.088, s * .845 + .018)], 10)


def livre(nom, l, h, ep, cuir, gemme, notes):
    """Trois modèles dont l'origine est la charnière : moitié droite et dos, couverture gauche, une page."""
    def plat(m, s):
        """Couverture à plat, côté s (+1 droite) ; dehors = +Y local, dedans = -Y."""
        y = ep / 2
        bloc(m, cuir, s * (l / 2 + .02), y, 0, l, .057, h, .02)
        for z in (-1, 1):                                                          # coins et liseré
            bloc(m, "Laiton", s * (l - .035), y, z * (h / 2 - .055), .15, .08, .15, .02)
        for z in (-1, 1):
            bloc(m, "LaitonF", s * (l / 2), y + .03, z * (h / 2 - .15), l * .62, .014, .018, .004)
        for x in (.19 * l, .84 * l):
            bloc(m, "LaitonF", s * x, y + .03, 0, .018, .014, h - .34, .004)

    def lignes(m, s, y, n):
        for i in range(n):
            z = h * (.33 - .66 * i / (n - 1))
            f = m.u(.45, .72) if i % 4 == 3 else .72
            bloc(m, "Encre", s * (l * .14 + l * f / 2), y, z, l * f, .008, .016, .002)

    @modele(nom + "_droit", "+Y", "+X", notes + " Moitié droite : dos, plat arrière, pages.")
    def droit(m):
        plat(m, 1)
        loft(m, cuir, [[(ep * .55 * math.cos(a) * .55 - .004 * (z > 0), ep * .5 * math.sin(a) * 1.0, z) for a in (math.radians(q) for q in (90, 125, 160, 200, 235, 270))] + [(.02, -ep * .36, z), (.02, ep * .36, z)] for z in (-h / 2, h / 2)])
        for z in (-.30, 0, .30):
            loft(m, "CuirF", [[(ep * .60 * math.cos(a) * .55 - .006, ep * .54 * math.sin(a), zz) for a in (math.radians(q) for q in (90, 125, 160, 200, 235, 270))] for zz in (z * h - .025, z * h + .025)])
        for i in range(3):                                                         # tranches de pages, un peu décalées
            y = lerp(ep * .30, -ep * .27, i / 2)
            bloc(m, "Papier" if i != 1 else "PapierF", l * .485 + .008 * i, y, 0, l * .93, ep * .26, h * (.93 - .012 * i), .008)
        lignes(m, 1, -ep * .405, 9)
        bloc(m, "Cire", l * .30, -ep * .42, -h * .20, .05, .012, h * .66, .004)                                       # signet
        bloc(m, "Cuir" if cuir != "Cuir" else "CuirF", l + .01, ep * .30, 0, .05, ep * .5, .15, .012)

    @modele(nom + "_gauche", "+Y", "+X", notes + " Moitié gauche : elle tourne de 179° (fermé) à 0° (ouvert) autour de Y.", charniere=[0, 179, 0])
    def gauche(m):
        plat(m, -1)
        bloc(m, "PapierF", -l * .485, ep * .32, 0, l * .93, ep * .20, h * .92, .008), bloc(m, "Papier", -l * .485, ep * .19, 0, l * .92, ep * .10, h * .91, .006)
        lignes(m, -1, ep * .135, 9)
        Y = Matrix.Translation((-l * .52, ep / 2 + .03, 0)) @ Matrix.Rotation(-math.pi / 2, 4, "X")
        m.tour("Laiton", [(.13, -.01), (.15, .01), (.13, .035), (.10, .035)], 12, m=Y)
        if gemme:
            m.tour("Glow", [(.095, .02), (.085, .06), (.03, .085)], 8, m=Y)
        else:                                                                      # plume gravée
            m.plaque("LaitonF", [(-.012, -.10), (.02, -.09), (.055, .03), (.03, .12), (-.03, .05)], .02, m=Matrix.Translation((-l * .52, ep / 2 + .065, 0)))
        bloc(m, "CuirF", -l - .01, ep * .40, 0, .06, .10, .17, .015), bloc(m, "Laiton", -l - .015, ep * .56, 0, .05, .03, .11, .01)

    @modele(nom + "_page", "+Y", "+X", notes + " Une page qui tourne ; mêmes angles que la moitié gauche.", charniere=[0, 177, 0])
    def page(m):
        h2 = h * .45                                                              # bouts en quadrilatères : une tranche courbe d'un seul tenant se retourne
        V = [(-l * .90 * t - .010 * (1 + z / h2 * (1 if t > .5 else -1)), .030 * math.sin(math.pi * t) + s * .020, z) for z in (-h2, h2) for s in (-1, 1) for t in (0, .22, .47, .76, 1)]
        q = lambda z, s, i: z * 10 + s * 5 + i
        F = [f for i in range(4) for f in ((q(0, 0, i), q(1, 0, i), q(1, 0, i + 1), q(0, 0, i + 1)), (q(0, 1, i), q(0, 1, i + 1), q(1, 1, i + 1), q(1, 1, i)),
                                           (q(0, 0, i), q(0, 0, i + 1), q(0, 1, i + 1), q(0, 1, i)), (q(1, 0, i), q(1, 1, i), q(1, 1, i + 1), q(1, 0, i + 1)))]
        F += [(q(0, 0, 0), q(0, 1, 0), q(1, 1, 0), q(1, 0, 0)), (q(0, 0, 4), q(1, 0, 4), q(1, 1, 4), q(0, 1, 4))]
        m.ajoute("Papier", V, F)


livre("carnet", .62, .86, .16, "CuirB", False, "Carnet de quêtes en cuir bleu.")
livre("grimoire", .84, 1.16, .26, "CuirR", True, "Grimoire des classes, cuir rouge et pierre dorée.")


@modele("contrat", "+Y", "+X", "Contrat arraché du tableau : texte à l'encre, cachet de cire, trou du clou.")
def contrat(m):
    feuille_papier(m, 1.14, 1.5, dent=.022, n=7, k=9)
    bloc(m, "Encre", 0, -.028, .54, .70, .010, .075, .004)
    for i in range(7):
        w = m.u(.40, .60) if i in (3, 6) else m.u(.80, .86)
        bloc(m, "Encre", -.43 + w / 2, -.027, .36 - i * .12, w, .008, .028, .002)
    Y = Matrix.Translation((.34, -.035, -.52)) @ Matrix.Rotation(math.pi / 2, 4, "X")
    m.tour("Cire", [(.13, -.02), (.15, .0), (.13, .035), (.10, .035), (.09, .018), (.012, .018)], 12, m=Y, module=lambda a, t, z: 1 + .07 * math.sin(a * 5))
    tache(m, "Cire", [(.34 - .05, -.57), (.34 + .05, -.57), (.34 + .06, -.49), (.34, -.45), (.34 - .06, -.49)], -.060, .02)
    for x in (.27, .41):
        tache(m, "CuirR", [(x - .035, -.60), (x + .035, -.60), (x + .05, -.80), (x, -.76), (x - .05, -.80)], -.03, .012)
    m.tour("FerF", [(.05, 0), (.045, .025), (.012, .035)], 7, m=Matrix.Translation((0, -.012, .67)) @ Matrix.Rotation(math.pi / 2, 4, "X"))


# ================================================================================================ sac à dos, trousse, bourse, lanterne
def coussin(m, cle, c, t, carre=.55, nu=14, nv=7, gonfle=0.0, plis=.02):
    """Volume souple : boîte très arrondie, un peu froissée."""
    g, sg = m.u(0, 40), lambda a: math.copysign(abs(a) ** carre, a)
    R = []
    for j in range(nv + 1):
        b = lerp(-math.pi / 2 * .93, math.pi / 2 * .93, j / nv)
        R.append([])
        for i in range(nu):
            a = TAU * (i + .5) / nu
            p = Vector((sg(math.cos(b)) * sg(math.cos(a)), sg(math.cos(b)) * sg(math.sin(a)), sg(math.sin(b))))
            k = 1 + gonfle * (1 - p.z) * .5 + plis * 2 * noise.noise(p * 2.2 + Vector((g, 0, 0)))
            R[-1].append((c[0] + p.x * t[0] / 2 * k, c[1] + p.y * t[1] / 2 * k, c[2] + p.z * t[2] / 2))
    loft(m, cle, R)


def sangle(m, pts, w=.13, ep=.045, cle="CuirF", cote=(1, 0, 0)):
    """Courroie plate le long de points ; `cote` = sens de la largeur."""
    Q, s, R = [Vector(p) for p in pts], Vector(cote), []
    for i, p in enumerate(Q):
        d = (Q[min(i + 1, len(Q) - 1)] - Q[max(i - 1, 0)]).normalized()
        n = d.cross(s).normalized()
        R.append([tuple(p + s * a * w / 2 + n * b * ep / 2) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))])
    loft(m, cle, R)


def boucle(m, x, y, z, w=.19, h=.16):
    for dx, dz, a, b in ((0, h / 2, w, .035), (0, -h / 2, w, .035), (-w / 2, 0, .035, h), (w / 2, 0, .035, h)):
        bloc(m, "Laiton", x + dx, y, z + dz, a, .035, b, .008)
    bloc(m, "LaitonF", x, y - .012, z, .022, .03, h, .005)


@modele("sac_corps", "+Y", "+X", "Sac à dos de cuir : poche, sangles, gourde, natte roulée. Posé au sol, fond à y = -0,5 ; devant (poche) vers +Z.", grain=5.0)
def sac_corps(m):
    coussin(m, "Cuir", (0, 0, 0), (1.42, .74, 1.02), .42, 16, 7, .05, .03)
    coussin(m, "CuirF", (0, 0, -.42), (1.46, .78, .20), .35, 16, 2, 0, .01)
    # col de toile, froncé, avec le dedans sombre
    pr = lambda e, z, k=1.0: [((.60 * k + e * math.cos(i * math.pi)) * math.copysign(abs(math.cos(a)) ** .55, math.cos(a)), (.275 * k + e * math.cos(i * math.pi)) * math.copysign(abs(math.sin(a)) ** .55, math.sin(a)), z) for i, a in ((i, TAU * (i + .5) / 18) for i in range(18))]
    loft(m, "Toile", [pr(.01, .40), pr(.018, .52), pr(.03, .60), pr(.02, .615, .93), pr(.006, .50, .88)])
    tr = [(math.copysign(abs(math.cos(a)) ** .55, math.cos(a)) * .53, math.copysign(abs(math.sin(a)) ** .55, math.sin(a)) * .235) for a in (TAU * (i + .5) / 16 for i in range(16))]
    loft(m, "CuirF", [[(x, y, z) for x, y in tr] for z in (.46, .515)])
    corde(m, [(.62 * math.copysign(abs(math.cos(a)) ** .55, math.cos(a)), .30 * math.copysign(abs(math.sin(a)) ** .55, math.sin(a)), .505) for a in (TAU * (i + .5) / 14 for i in range(15))], .024, 3)
    # poche de devant et son rabat
    coussin(m, "Cuir", (0, -.40, -.17), (.72, .24, .46), .40, 12, 4, .06, .02)
    loft(m, "CuirF", [[(-.36, y0, z), (.36, y0, z), (.36, y1, z), (-.36, y1, z)] for z, y0, y1 in ((.10, -.40, -.32), (.06, -.555, -.36), (-.05, -.575, -.49), (-.14, -.565, -.50))])
    boucle(m, 0, -.59, -.15, .15, .12)
    # coutures claires : grosses piqûres sellier
    for i in range(5):
        bloc(m, "Corde", -.32 + i * .16, -.585, -.095, .045, .012, .012, .002)
    # courroies verticales, au-dessus desquelles passe le rabat
    for x in (-.47, .47):
        sangle(m, [(x, -.385, .30), (x, -.405, .05), (x, -.41, -.25), (x, -.36, -.47)], .12, .035)
        boucle(m, x, -.43, -.16)
        rivet(m, x, -.36, .40, .022)
    # bretelles contre le dos
    for s in (-1, 1):
        sangle(m, [(s * .22, .33, .50), (s * .30, .46, .47), (s * .40, .53, .22), (s * .42, .52, -.10), (s * .50, .42, -.36), (s * .56, .32, -.42)], .17, .055, "Cuir")
        bloc(m, "Laiton", s * .415, .535, -.02, .21, .05, .05, .012)
    m.tube("CuirF", [(-.14, .30, .56), (-.12, .33, .70), (0, .34, .74), (.12, .33, .70), (.14, .30, .56)], .038, 5)
    # natte roulée d'un côté, gourde de l'autre
    m.tour("ToileR", [(.11, -.44), (.165, -.41), (.165, .41), (.11, .44)], 10, -.80, .02, .02)
    m.tour("Toile", [(.05, .40), (.085, .425), (.085, .445), (.05, .45)], 8, -.80, .02, .02), m.tour("Toile", [(.05, -.45), (.085, -.445), (.085, -.425), (.05, -.40)], 8, -.80, .02, .02)
    for z in (-.22, .26):
        m.anneau("CuirF", (-.80, .02, z), .172, .026, 8, 3)
    m.tour("CuirB", [(.10, -.36), (.17, -.30), (.19, -.12), (.15, .06), (.07, .16), (.06, .22)], 10, .82, 0, 0)
    m.tour("Bois", [(.05, .20), (.055, .30), (.04, .32)], 7, .82, 0, 0), m.tour("Laiton", [(.066, .15), (.08, .17), (.08, .20), (.066, .22)], 9, .82, 0, 0)
    m.anneau("CuirF", (.82, 0, -.10), .195, .028, 8, 3)
    sangle(m, [(.66, -.02, .30), (.74, -.03, .20), (.80, -.10, .10), (.82, -.18, .02)], .06, .03, cote=(0, 1, 0))


@modele("sac_rabat", "+Y", "+X", "Rabat du sac : l'origine est la charnière (derrière, en haut). Tourne de 0° à -118° autour de X.", charniere=[-118, 0, 0], grain=5.0)
def sac_rabat(m):
    # local -Y = devant ; la charnière est au dos du sac
    S = [(.04, .02, .60), (-.08, .115, .66), (-.32, .145, .71), (-.58, .12, .715), (-.71, .03, .71), (-.755, -.13, .69), (-.775, -.29, .64), (-.775, -.37, .56)]
    R = []
    for i, (y, z, w) in enumerate(S):
        a, b = Vector(S[max(i - 1, 0)][:2]), Vector(S[min(i + 1, len(S) - 1)][:2])
        d = (b - a).normalized()
        n = Vector((d.y, -d.x)) * -.032
        haut = [(x * w, y - n.x - n.x * 0, z - n.y + (.02 * (1 - x * x) if i < 5 else 0)) for x in (-1, -.5, 0, .5, 1)]
        bas = [(x * w, y + n.x, z + n.y) for x in (1, .5, 0, -.5, -1)]
        R.append(haut + bas)
    loft(m, "CuirF", R)
    for s in (-1, 1):                                                               # liseré clair cousu sur le bord
        m.tube("Cuir", [(s * w * 1.0, y, z) for y, z, w in S], .034, 4)
    m.tube("Cuir", [(x, -.775, -.375) for x in (-.56, .56)], .034, 4)
    for x in (-.47, .47):
        sangle(m, [(x, -.05, .15), (x, -.32, .20), (x, -.60, .17), (x, -.765, .05), (x, -.82, -.15), (x, -.825, -.44)], .12, .035, "Cuir")
        bloc(m, "Laiton", x, -.828, -.43, .13, .05, .05, .01)
    # emblème : une étoile de laiton
    p = [(.13 * (1 if i % 2 == 0 else .45) * math.sin(TAU * i / 8), .13 * (1 if i % 2 == 0 else .45) * math.cos(TAU * i / 8)) for i in range(8)]
    m.plaque("Laiton", p, .035, m=Matrix.Translation((0, -.815, -.17)))
    m.tour("LaitonF", [(.05, 0), (.045, .03), (.012, .04)], 8, m=Matrix.Translation((0, -.83, -.17)) @ Matrix.Rotation(math.pi / 2, 4, "X"))


@modele("sac_contenu", "+Y", "+X", "Ce qui dépasse du sac ouvert : fiole, parchemin roulé, miche, couverture. Monte de 0,28 à l'ouverture.", grain=5.0)
def sac_contenu(m):
    with m.a(-.33, .02, .10, m=Matrix.Rotation(.18, 4, "Y")):
        m.tour("Rouge", [(.07, .0), (.14, .06), (.055, .24), (.05, .30)], 8)
        m.tour("Laiton", [(.055, .26), (.068, .27), (.068, .30), (.055, .31)], 8), m.tour("Bois", [(.042, .30), (.052, .36), (.045, .39)], 7)
    with m.a(.34, .04, .10, m=Matrix.Rotation(-.45, 4, "Y") @ Matrix.Rotation(-.1, 4, "X")):
        m.tour("Papier", [(.06, -.05), (.085, -.05), (.085, .50), (.06, .50)], 10)
        m.anneau("Cire", (0, 0, .30), .088, .018, 9, 3)
    V = [(.23 * math.cos(math.pi * i / 6), .02, .26 + .13 * math.sin(math.pi * i / 6)) for i in range(7)]
    boule(m, "Viande", (.02, .02, .24), .20, 8, (1.15, .8, .75))
    for x in (-.10, .02, .14):
        bloc(m, "Creme", x, .02, .385, .03, .16, .02, .006, 20)
    coussin(m, "ToileR", (0, 0, .07), (.95, .40, .18), .5, 10, 3, 0, .06)


@modele("trousse_outils", "+Y", "+Z", "Trousse à outils en cuir, ouverte : marteau, pince, ciseau, lime. L'origine est la poignée. Une main, bras pendant.", grain=6.0)
def trousse(m):
    # x = longueur (avant du personnage), z = haut ; poignée à z = 0
    coussin(m, "Cuir", (0, 0, -.80), (1.10, .50, .56), .36, 16, 6, .06, .02)
    coussin(m, "CuirF", (0, 0, -1.02), (1.13, .53, .16), .3, 14, 3, 0, .01)
    pr = lambda kx, ky, z: [(kx * math.copysign(abs(math.cos(a)) ** .5, math.cos(a)), ky * math.copysign(abs(math.sin(a)) ** .5, math.sin(a)), z) for a in (TAU * (i + .5) / 18 for i in range(18))]
    loft(m, "CuirF", [pr(.50, .20, -.60), pr(.52, .215, -.49), pr(.52, .215, -.465), pr(.47, .165, -.465), pr(.46, .16, -.55)])
    for s in (-1, 1):
        sangle(m, [(s * .30, -.255, -.98), (s * .30, -.262, -.75), (s * .30, -.225, -.50), (s * .27, -.10, -.18), (s * .22, -.01, -.03)], .09, .035)
        sangle(m, [(s * .30, .255, -.98), (s * .30, .262, -.75), (s * .30, .225, -.50), (s * .27, .10, -.18), (s * .22, .01, -.03)], .09, .035)
        boucle(m, s * .30, -.285, -.78, .14, .12)
    m.cyl("Bois", (-.26, 0, 0), (.26, 0, 0), .062, n=8)
    for x in (-.25, .25):
        m.cyl("Laiton", (x - .03, 0, 0), (x + .03, 0, 0), .082, n=8)
    with m.a(-.27, .04, -.55, m=Matrix.Rotation(-.12, 4, "Y")):                      # marteau
        m.cyl("Bois", (0, 0, -.1), (0, 0, .26), .032, n=6), bloc(m, "Fer", 0, 0, .27, .26, .10, .11, .02)
    with m.a(.02, -.05, -.55, m=Matrix.Rotation(.15, 4, "Y")):                       # pince
        for s in (-1, 1):
            m.tube("FerF", [(s * .02, 0, -.08), (s * .055, 0, .10), (s * .05, 0, .28)], .022, 4)
    with m.a(.22, .06, -.55, m=Matrix.Rotation(.10, 4, "Y")):                        # ciseau, tranchant en l'air
        loft(m, "FerC", [[(-w, -e, z), (w, -e, z), (w, e, z), (-w, e, z)] for z, w, e in ((-.1, .035, .02), (.14, .035, .02), (.20, .055, .018), (.30, .058, .005))])
    with m.a(.36, -.04, -.55, m=Matrix.Rotation(.22, 4, "Y")):
        m.tour("BoisF", [(.03, -.05), (.036, .08), (.055, .16), (.045, .24), (.02, .26)], 7)


@modele("bourse", "+Y", "+X", "Bourse pleine d'écus, tenue par le col ; elle pend sous le poing.")
def bourse(m):
    g = lambda a, t, z: 1 + (.10 * math.cos(a * 7) if z > -.30 else .03 * math.cos(a * 7))
    m.tour("Cuir", [(.10, -.86), (.24, -.82), (.31, -.66), (.29, -.48), (.17, -.30), (.085, -.18), (.09, -.12), (.17, .02), (.15, .03), (.06, -.10)], 14, module=g)
    for z in (-.18, -.15):
        m.anneau("Corde", (0, 0, z), .10, .022, 10, 4)
    for s in (-1, 1):
        corde(m, [(s * .06, -.10, -.17), (s * .13, -.19, -.28), (s * .11, -.27, -.44)], .016, 4)
        boule(m, "Laiton", (s * .11, -.275, -.47), .035, 6)
    m.tour("Laiton", [(.095, 0), (.10, .015), (.095, .03)], 12, m=Matrix.Translation((0, -.305, -.62)) @ Matrix.Rotation(math.pi / 2 + .05, 4, "X"))
    m.tour("LaitonF", [(.05, 0), (.05, .036), (.03, .04)], 8, m=Matrix.Translation((0, -.305, -.62)) @ Matrix.Rotation(math.pi / 2 + .05, 4, "X"))
    for x, y, a in ((.04, .02, .5), (-.06, -.02, -.7), (.0, -.07, 1.1)):
        m.tour("Laiton", [(.075, -.012), (.08, 0), (.075, .012)], 9, m=Matrix.Translation((x, y, .03)) @ Matrix.Rotation(a, 4, "Y") @ Matrix.Rotation(math.pi / 2, 4, "X"))


@modele("lanterne_main", "+Y", "+X", "Lanterne de voyage : cage de fer et laiton, flamme. L'anse passe dans le poing, elle pend.", grain=6.0, lueur="Glow")
def lanterne(m):
    m.lumiere(0, 0, -.86, 16, 1.2)
    m.tube("Fer", [(-.27, 0, -.52), (-.27, 0, -.26), (-.15, 0, -.06), (0, 0, -.01), (.15, 0, -.06), (.27, 0, -.26), (.27, 0, -.52)], .024, 5)
    m.cyl("Bois", (-.11, 0, -.01), (.11, 0, -.01), .046, n=7)
    m.tour("Laiton", [(.05, -.32), (.09, -.33), (.06, -.38), (.12, -.44), (.28, -.55), (.30, -.59), (.27, -.60), (.10, -.60)][::-1], 8, m=Matrix.Rotation(math.pi / 8, 4, "Z"))
    m.tour("Laiton", [(.24, -1.25), (.31, -1.24), (.31, -1.17), (.27, -1.13), (.10, -1.12)], 8, m=Matrix.Rotation(math.pi / 8, 4, "Z"))
    for i in range(4):
        a = TAU * (i + .5) / 4
        x, y = .27 * math.cos(a), .27 * math.sin(a)
        m.poutre("FerF", (x, y, -1.15), (x, y, -.57), .042)
        b = TAU * i / 4
        x, y = .235 * math.cos(b), .235 * math.sin(b)
        m.poutre("FerF", (x, y, -1.14), (x, y, -.58), .022)
    m.anneau("FerF", (0, 0, -.86), .25, .013, 8, 3)
    m.tour("Creme", [(.09, -1.13), (.085, -.96), (.06, -.94)], 8)
    m.tour("Glow", [(.03, -.95), (.085, -.87), (.06, -.78), (.012, -.66)], 7)
    for s in (-1, 1):
        rivet(m, s * .27, -.52, .02, .035, "Laiton")


# ================================================================================================ correspondance avec le jeu
# objet du jeu -> éléments. `ancre`, `at`, `rot` : stations existantes, inchangées (rappel). Éléments : place dans le repère de l'objet.
def el(modele, at=(0, 0, 0), rot=(0, 0, 0), **k):
    return dict(modele=modele, at=list(at), rot=list(rot), **k)


def reliure(nom):
    e = [el(nom + "_droit"), el(nom + "_gauche", rot=(0, 179, 0), rot_ouvert=[0, 0, 0])]
    return e + [el(nom + "_page", at=(0, 0, .02 + i * .012), rot=(0, 177, 0), rot_ouvert=[0, 4 + i * 5, 0], retard=.05 * i) for i in (1, 2)]


OBJETS = dict(
    GestureData=dict(
        scroll=[el("carte_feuille", etire_x=True), el("carte_baton", along=.5, amincit={"piece": "Papier", "x_z": .57}), el("carte_baton", along=-.5, amincit={"piece": "Papier", "x_z": .57})],
        satchel=[el("sac_corps"), el("sac_rabat", at=(0, .5, -.33), rot_ouvert=[-118, 0, 0]), el("sac_contenu", at_ouvert=[0, .28, 0])],
        journal=reliure("carnet"), grimoire=reliure("grimoire"), sheet=[el("contrat")],
        hammer=[el("marteau_forge", at=(.48, .20, 0), rot=(0, 90, 90), chauffe=True)],
        rouleauSac=[el("carte_feuille", etire_x=True), el("carte_baton", along=.5, amincit={"piece": "Papier", "x_z": .57}), el("carte_baton", along=-.5, amincit={"piece": "Papier", "x_z": .57}),
                    el("sac_corps", at=(0, -.12, .76), echelle=.6, sur="UT"), el("sac_rabat", at=(0, .18, .562), echelle=.6, sur="UT")]),
    ForgeAnimData=dict(
        marteau=[el("marteau_forge")], pince=[el("pince_forge"), el("lame_ebauche", metal=True)], lame_plongee=[el("pince_forge"), el("lame_ebauche", metal=True)],
        pierre=[el("pierre_a_polir")], seau=[el("seau")], lingot=[el("lingot", metal=True)], arme=[el("epee_neuve", metal=True)]),
    AnimVieData=dict(
        pioche=[el("pioche")], cognee=[el("hache")], faucille=[el("faucille")], gerbe=[el("gerbe")], panier_sol=[el("panier_garni")],
        panier_bras=[el("panier_garni", at=(0, -.28, 0))], canne=[el("canne_a_peche")], canne_finie=[el("canne_a_peche")],
        couteau=[el("couteau_cuisine")], cuillere=[el("louche")], broche=[el("broche")], couvert=[el("cuillere")], gobelet=[el("gobelet")],
        marteau_fin=[el("marteau_fin")], piece=[el("epee_brisee")], champignon=[el("champignon")], fruit=[el("pomme")], poisson=[el("poisson")], plat=[el("plat_garni")], seau_bas=[el("seau", echelle=.65)]),
    EmoteData=dict(mug=[el("chope")]))
LIBRES = dict(                                                      # pas encore d'objet dans le jeu : prise proposée
    bol=dict(ancre="L", at=[.30, 0, 0], rot=[0, 0, -90]), trousse_outils=dict(ancre="R", at=[0, -.22, 0], rot=[0, 0, 0]),
    bourse=dict(ancre="R", at=[0, -.22, 0], rot=[0, 0, 0]), lanterne_main=dict(ancre="L", at=[0, -.22, 0], rot=[0, 0, 0]), panier=dict(ancre="body", at=[-.55, 0, -1.5], rot=[0, 0, 0]))
PRISE_MID = dict(pioche="deux mains, vers -0,55 et +0,55 le long de +X", hache="deux mains, vers -0,55 et +0,55 le long de +X", canne_a_peche="deux mains, vers -0,4 et +0,4 le long de +X")


def lune(scenes):
    """Rejoue les gestes du jeu : os du corps et repère de l'objet, dans le repère du HumanoidRootPart."""
    dos = os.path.join(P.RACINE, ".claude", "brouillon")
    os.makedirs(dos, exist_ok=True)
    src = os.path.join(dos, "objets_tenus_poses.luau")
    with open(src, "w", encoding="utf-8") as f:
        f.write(LUNE)
    sortie = os.path.join(dos, "objets_tenus_poses.json")
    subprocess.run(["lune", "run", src, sortie, ";".join(scenes)], check=True, cwd=P.RACINE)
    with open(sortie, encoding="utf-8") as f:
        return json.load(f)


LUNE = '''local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")
local S = "../../src/shared/"
local AnimDef = require("../../src/shared/logic/combat/AnimDef")
local GT = require("../../src/shared/logic/GestureTimeline")
local Ik = require("../../src/shared/logic/combat/Ik")
local sources = {
	GestureData = require("../../src/shared/data/GestureData"),
	ForgeAnimData = require("../../src/shared/data/ForgeAnimData"),
	AnimVieData = require("../../src/shared/data/AnimVieData"),
	EmoteData = require("../../src/shared/data/EmoteData"),
}
local function v(p) return { p.x, p.y, p.z } end
local function fr(f) return { p = v(f.pos), x = v(f.rot[1]), y = v(f.rot[2]), z = v(f.rot[3]) } end
local out = {}
for scene in string.gmatch(process.args[2], "[^;]+") do
	local src, id, t, noms = string.match(scene, "(%w+):([%w_]+):([%d%.]+):(.*)")
	local data: any = sources[src]
	local g = (data.gestes or data.gestures or data.emotes)[id]
	local objs = data.objets or data.objects
	t = tonumber(t)
	local def = GT.compile({ id = id, duration = g.duree or g.duration, keys = g.keys } :: any)
	local bones: any = Ik.solve(AnimDef.sample(def, t) :: any)
	local shot: any = { bones = {}, objets = {} }
	for nom, f in bones do shot.bones[nom] = fr(f) end
	shot.ecart = vector.magnitude(bones.RightHand.pos - bones.LeftHand.pos)
	for nom in string.gmatch(noms, "[%w_]+") do
		local libre = string.match(noms, "=(.*)$")
		local o: any = objs[nom]
		if o ~= nil then
			local vide = { appear = 0, open = o.open, stations = o.stations, parts = { { size = { 1, 1, 1 }, color = "x" } } }
			local a, b = o.open[1], o.open[2]
			shot.objets[nom] = fr(GT.place(vide :: any, bones, t)[1])
			shot.objets[nom].k = math.clamp((t - a) / (b - a), 0, 1)
			shot.objets[nom].source = src
		end
	end
	table.insert(out, shot)
end
fs.writeFile(process.args[1], serde.encode("json", out))
'''


# ================================================================================================ planche
def m4(f):
    return Matrix(((f["x"][0], f["y"][0], f["z"][0], f["p"][0]), (f["x"][1], f["y"][1], f["z"][1], f["p"][1]), (f["x"][2], f["y"][2], f["z"][2], f["p"][2]), (0, 0, 0, 1)))


def euler(r):
    """CFrame.fromEulerAnglesYXZ, en degrés."""
    x, y, z = (math.radians(a) for a in r)
    return Matrix.Rotation(y, 4, "Y") @ Matrix.Rotation(x, 4, "X") @ Matrix.Rotation(z, 4, "Z")


TAILLES = dict(UpperTorso=(1.5, 1.55, .85), LowerTorso=(1.45, .72, .85), Head=(1.05, 1.15, 1.05), UpperArm=(.5, 1.15, .55), LowerArm=(.45, 1.05, .5), Hand=(.4, .55, .45),
               UpperLeg=(.72, 1.5, .75), LowerLeg=(.62, 1.05, .68), Foot=(.62, .5, 1.05))
TENUE = dict(UpperTorso=(92, 112, 140), LowerTorso=(84, 66, 52), Head=(222, 178, 142), UpperArm=(92, 112, 140), LowerArm=(222, 178, 142), Hand=(222, 178, 142), UpperLeg=(84, 66, 52),
             LowerLeg=(84, 66, 52), Foot=(62, 46, 36))


def corps(shot, base=Matrix.Identity(4)):
    """R15 en blocs arrondis, aux tailles des aperçus du jeu."""
    for nom, f in shot["bones"].items():
        c = nom.replace("Right", "").replace("Left", "")
        if c not in TAILLES:
            continue
        m = P.Modele("corps", {"Peau": (TENUE[c], "Peau"), "Noir": ((52, 38, 34), "Peau"), "_matieres": dict(Peau=("SmoothPlastic", None)), "_ao": 0, "_usure": 0})
        m.prof = 12
        with m.a(m=RX):
            x, y, z = TAILLES[c]
            m.biseau("Peau", (0, 0, 0), (x, y, z), .10)
            if c == "Head":
                m.biseau("Noir", (0, .42, .08), (1.15, .45, 1.12), .08)
                for s in (-.2, .2):
                    m.biseau("Noir", (s, .05, -.53), (.11, .2, .03), .01)
        m.finir()
        O.poser("corps", O.vers_meshes(m), base @ RX @ m4(f) @ RX.inverted())


def tenir(v, shot, base=Matrix.Identity(4), chaleur=None):
    for nom, f in shot["objets"].items():
        k = f["k"] * f["k"] * (3 - 2 * f["k"])
        for e in OBJETS[f["source"]][nom]:
            at = Vector(e["at"]).lerp(Vector(e.get("at_ouvert", e["at"])), k) + Vector((e.get("along", 0) * shot["ecart"], 0, 0))
            rot = [lerp(a, b, k) for a, b in zip(e["rot"], e.get("rot_ouvert", e["rot"]))]
            M = m4(f) @ Matrix.Translation(at) @ euler(rot) @ Matrix.Scale(e.get("echelle", 1), 4)
            if e.get("etire_x"):
                M = M @ Matrix.Diagonal((shot["ecart"] / 2.16, 1, 1, 1))
            if "amincit" in e:
                q = lerp(1, e["amincit"]["x_z"], k)
                M = M @ Matrix.Diagonal((q, 1, q, 1))
            rgb = {"Chaud": (255, 150, 72)} if (e.get("metal") or e.get("chauffe")) and chaleur else None
            v.poser(e["modele"], m=base @ RX @ M @ RX.inverted(), rgb=rgb)


SCENES = [("AnimVieData", "miner", 1.0, "pioche"), ("AnimVieData", "couper", .9, "cognee"), ("AnimVieData", "faucille", .9, "faucille,gerbe"), ("AnimVieData", "pecher_attendre", 1.0, "canne"),
          ("AnimVieData", "cuisine_remuer", .8, "cuillere"), ("AnimVieData", "cuisine_couper", .6, "couteau"), ("ForgeAnimData", "frapper", .5, "marteau,pince"), ("AnimVieData", "reparer", .8, "marteau_fin"),
          ("GestureData", "map", .9, "scroll"), ("GestureData", "inventory", .9, "satchel"), ("GestureData", "quests", .9, "journal"), ("GestureData", "classes", .9, "grimoire"),
          ("AnimVieData", "cueillir", 1.3, "panier_sol,champignon"), ("AnimVieData", "verger", 1.2, "panier_bras,fruit"), ("AnimVieData", "pecher_prise", 1.5, "canne_finie,poisson"),
          ("AnimVieData", "cuisine_poser_plat", .5, "plat")]


def cadre(liste, sol=(116, 120, 104), pas=4.6, cam=(1.6, -10.8, 2.4), cible=(0, 0, -.75), focale=40, angle=208):
    """Personnages côte à côte ; `angle` = lacet (208 : trois quarts devant)."""
    def f(v):
        O.ciel(False)
        O.sol("Terre", sol, tex=None, z=-3.733)
        for i, q in enumerate(liste):
            shot = POSES[q]
            B = Matrix.Translation(((i - (len(liste) - 1) / 2) * pas, 0, 0)) @ Matrix.Rotation(math.radians(angle), 4, "Z")
            corps(shot, B)
            tenir(v, shot, B, chaleur=True)
        return cam, cible, focale
    return f


def etal(noms, pas=1.6, h=3.0, focale=40, recul=11.0, cible=1.4, sol=(116, 108, 98), incl=16):
    """Objets dressés, bout utile en l'air, à côté d'une main R15 pour l'échelle."""
    def f(v):
        O.ciel(False)
        O.sol("Terre", sol, tex=None)
        n = len(noms)
        for i, q in enumerate(noms):
            nom, z, rz, e = (*q, 1) if isinstance(q, tuple) else (q, 0, 25, 1)
            d = v.lot("objets_tenus")[nom]
            M = Matrix.Identity(4) if d["axe_outil"] == "+Y" else (RX @ repere(d["axe_outil"], d["axe_face"])).inverted()
            c = [M @ Vector([d["emprise"][k][j] for j, k in enumerate(b)]) for b in ((a, b_, c_) for a in ("min", "max") for b_ in ("min", "max") for c_ in ("min", "max"))]
            bas = min(p.z for p in c)
            v.poser(nom, (i - (n - 1) / 2) * pas, 0, -bas * e + .02 + (z or 0), rz, e, m=M)
        m = P.Modele("main", {"Peau": ((222, 178, 142), "Peau"), "_matieres": dict(Peau=("SmoothPlastic", None)), "_ao": 0, "_usure": 0})
        m.biseau("Peau", (0, 0, .275), (.4, .45, .55), .1)
        m.finir()
        O.poser("main", O.vers_meshes(m), Matrix.Translation(((n / 2) * pas + .22, -.3, 0)))
        return (.6, -recul, h), (0, 0, cible), focale
    return f


POSES = []
CASES = [etal(["pioche", "hache", ("faucille", 0, 0), "gerbe"], 1.75, h=2.0, cible=1.45, recul=9),
         etal(["panier", "panier_garni", "seau", "chope", "bol", "gobelet"], 1.3, h=3.0, cible=.62, recul=10),
         etal(["broche", "louche", ("couteau_cuisine", 0, 0), "cuillere", ("carnet_droit", 0, 0), ("carnet_gauche", 0, 180), ("grimoire_droit", 0, 0), ("grimoire_gauche", 0, 180)], .93, h=2.0, cible=1.05, recul=10.6),
         etal(["marteau_forge", ("marteau_fin", 0, 20), "pince_forge", "lame_ebauche", ("pierre_a_polir", 0, -20)], .95, h=1.7, cible=.8, recul=6.4),
         etal([("carte_feuille", 0, -8), "carte_baton", ("contrat", 0, 10)], 1.75, h=1.8, cible=.95, recul=7.2),
         etal([("sac_corps", 0, 22), ("sac_rabat", 0, 22), ("sac_contenu", 0, 10), ("trousse_outils", 0, 60), "bourse", "lanterne_main"], 1.75, h=3.2, cible=.55, recul=13.5),
         etal(["lingot", "epee_neuve", "epee_brisee", "champignon", "pomme", ("poisson", 0, 0), "plat_garni"], 1.2, h=2.6, cible=1.1, recul=10),
         *(cadre(q) for q in ((0, 1), (2, 3), (4, 5), (6, 7), (8, 9))), cadre((10, 11), angle=285, cam=(0, -8.6, 4.6), cible=(.3, 0, -.2)),
         *(cadre(q) for q in ((12, 13), (14, 15)))]


def completer():
    """Ajoute au manifeste ce que HeldObjects doit savoir : prise, centre et taille de chaque pièce dans le repère de l'objet (axes Roblox)."""
    chemin = os.path.join(O.SORTIE, "manifeste.json")
    with open(chemin, encoding="utf-8") as f:
        d = json.load(f)
    d["repere"] = "Axes Roblox (X, Y, Z = colonnes de la main ou de la station, dans GestureTimeline). Origine = point de prise. Le GLB est exporté Y en haut : mêmes axes."
    d["pose"] = "CFrame de la pièce = repère de l'objet * CFrame.new(centre) * CFrame.Angles(0, math.pi, 0) si l'import a fait son demi-tour (RETOURS_STUDIO.md, règle 1) ; Size = taille."
    d["objets"] = {s: q for s, q in OBJETS.items()}
    for e in d["modeles"]:
        P.bpy.ops.wm.read_factory_settings(use_empty=True)
        P.bpy.ops.import_scene.gltf(filepath=os.path.join(O.SORTIE, e["fichier"]))
        e["pieces"] = {}
        for o in P.bpy.data.objects:
            if o.type == "MESH":
                Q = [o.matrix_world @ v.co for v in o.data.vertices]
                a, b = [min(q[i] for q in Q) for i in range(3)], [max(q[i] for q in Q) for i in range(3)]
                c, t = [(x + y) / 2 for x, y in zip(a, b)], [y - x for x, y in zip(a, b)]
                e["pieces"][o.name.split(".")[0]] = dict(centre=P.arr((c[0], c[2], -c[1]), 4), taille=P.arr((t[0], t[2], t[1]), 4))
        e["prise"] = dict(LIBRES.get(e["nom"], {}), axe_outil=e["axe_outil"], axe_face=e["axe_face"], origine=PRISE_MID.get(e["nom"], "creux de la main (ou charnière, voir notes)"))
        if e.get("points"):                                         # Blender -> Roblox
            e["points"] = {k: [p[0], p[2], -p[1]] for k, p in e["points"].items()} if not e.get("points_roblox") else e["points"]
            e["points_roblox"] = True
        for q in e.get("lumieres", []):
            if not q.get("roblox"):
                x, y, z = q["position"]
                q["position"], q["roblox"] = [x, z, -y], True
        e["collisions"] = []
    with open(chemin, "w", encoding="utf-8") as f:
        json.dump(d, f, indent=1, ensure_ascii=False)


if __name__ == "__main__":
    if "--planche" in P.ARGS:
        POSES[:] = lune([f"{a}:{b}:{t}:{n}" for a, b, t, n in SCENES])
        P.planche("objets_tenus", CASES, 3, (720, 480), 14)
    else:
        P.produire("objets_tenus", REGISTRE, TEINTES, dict(petit=True))
        completer()
