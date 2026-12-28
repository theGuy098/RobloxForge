"""Selvent, lot 1 : les sept habitations répétées (yourtes, tente noire, chariots), deux yourtes visitables.

Usage (depuis la racine) :
    sh tools/blender/file4.sh art/blender/carte/selvent_lot1.py -- [--only a,b] [--vite]   GLB, LOD1, LOD2, vantaux, manifeste
    sh tools/blender/file4.sh art/blender/carte/selvent_lot1.py -- --planche [--cases 0,3]
    sh tools/blender/file4.sh tools/blender/controle_studio.py -- selvent

Contient aussi le socle commun à selvent_lot2.py (teintes, feutre, cordes, portes, export, planche).
S'appuie sur brechemoulin_outils.py (lu, jamais modifié). Façade -Y, sol à z = 0, plancher des yourtes à z = 0,3.
"""
import json
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy  # noqa: E402
import brechemoulin_outils as B  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

O = B.O
DOMAINE = B.DOMAINE = O.DOMAINE = "selvent"
SORTIE = B.SORTIE = O.SORTIE = os.path.join(O.ART, "export", "carte", DOMAINE)
BROUILLON = B.BROUILLON = O.BROUILLON = "/tmp/claude-0/s/466780341681/scratchpad/selvent"
O.MOUSSE, O.HUMIDE = (176, 138, 92), (170, 134, 92)          # poussière d'ocre au pied
ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
lerp, TAU = B.lerp, math.tau
SOL = .3

TEINTES = dict(
    # feutre et laine
    Feutre=((218, 202, 168), "Feutre"), FeutreB=((194, 174, 138), "Feutre"), FeutreV=((150, 118, 88), "Feutre"), FeutreVB=((124, 94, 70), "Feutre"),
    FeutreG=((172, 154, 126), "Feutre"), Laine=((64, 52, 46), "Feutre"), LaineB=((86, 70, 58), "Feutre"), Blanc=((236, 230, 214), "Feutre"),
    Peaux=((160, 122, 84), "Feutre"), PeauxB=((132, 96, 66), "Feutre"),
    # bande de clan : recolorable
    Bande=((198, 134, 62), "Bande"),
    # tissus et cordes
    Bleu=((58, 98, 134), "Tissu"), Indigo=((48, 62, 98), "Tissu"), Ocre=((204, 150, 62), "Tissu"), Brique=((150, 74, 52), "Tissu"),
    Vert=((78, 120, 100), "Tissu"), Ecru=((224, 212, 180), "Tissu"), Brun=((112, 80, 58), "Tissu"), Prune=((112, 70, 94), "Tissu"),
    Corde=((188, 156, 106), "Tissu"), Crin=((52, 42, 36), "Tissu"), Cuir=((126, 80, 50), "Tissu"), Paille=((198, 166, 100), "Tissu"),
    Ruban=((196, 48, 40), "Tissu"), Cloth=((224, 212, 180), "Tissu"), AccentB=((58, 98, 134), "Tissu"), Papier=((236, 222, 184), "Tissu"),
    Pain=((204, 148, 82), "Tissu"), Fleur=((168, 96, 80), "Tissu"), Foliage=((120, 130, 84), "Tissu"), FoliageB=((150, 150, 100), "Tissu"),
    # bois nu et peint
    Wood=((112, 78, 52), "Bois"), WoodB=((164, 118, 76), "Bois"), Sol=((150, 108, 72), "Bois"), Peint=((160, 66, 46), "Bois"),
    PeintB=((52, 108, 118), "Bois"), PeintO=((212, 154, 58), "Bois"), PeintE=((228, 212, 170), "Bois"), Os=((222, 208, 176), "Bois"),
    # métal, pierre, lumière
    Trim=((76, 70, 68), "Fer"), Etain=((156, 156, 156), "Fer"), Cuivre=((184, 116, 70), "Cuivre"), Or=((214, 168, 76), "Cuivre"),
    Cire=((232, 218, 184), "Tissu"), Glow=((255, 176, 84), "Glow"), Glass=((236, 184, 104), "Glow"), Charbon=((52, 44, 42), "Pierre"),
    Stone=((182, 148, 108), "Pierre"), StoneB=((204, 174, 132), "Pierre"), StoneC=((160, 126, 92), "Pierre"), Craie=((226, 216, 192), "Pierre"),
    Terre=((136, 98, 64), "Pierre"),
    _matieres=dict(Feutre=("Fabric", "torchis"), Bande=("Fabric", "tapis"), Tissu=("Fabric", "tapis"), Bois=("Wood", "bois"), Fer=("Metal", "metal_martele"),
                   Cuivre=("Metal", "metal_martele"), Glow=("Neon", None), Roues=("Wood", "bois"), Corde=("Fabric", None), Pierre=("Limestone", "pierre_champs")),
    _mousse=0.0, _usure=.75, _ao=.5)
# les maisons se limitent à six pièces : le cuivre rejoint le fer, la pierre le bois
MAISON = dict(Cuivre="Fer", Or="Fer", Stone="Bois", StoneB="Bois", StoneC="Bois", Craie="Bois", Terre="Bois", Charbon="Bois")


def teintes(maison=False):
    d = dict(TEINTES)
    if maison:
        for k, p in MAISON.items():
            d[k] = (d[k][0], p)
    return d


MODELES = []


def modele(nom, type_, notes, dedans=None, portes=(), maison=True, maxi=18000, **plus):
    """portes = [(nom, x, y, z, largeur, hauteur, style, teinte)] ; x = centre de l'embrasure."""
    def deco(fn):
        B.FERMES.update((nom, nom + "_interieur"))
        MODELES.append(dict(nom=nom, fn=fn, type=type_, notes=notes, dedans=dedans, portes=list(portes), maison=maison, maxi=maxi, plus=plus))
        return fn
    return deco


# ================================================================================================ formes communes
def P(R, a, z, cx=0.0, cy=0.0):
    """Point sur un cercle, angle en degrés (-90 = façade)."""
    return (cx + R * math.cos(math.radians(a)), cy + R * math.sin(math.radians(a)), z)


def grille(m, cle, f, nu, nv, ep=.3, boucle=False):
    """Nappe épaisse : f(u, v) -> point, u et v dans [0, 1] ; parement visible quand u va à droite et v monte."""
    w = nu if boucle else nu + 1
    pts = [f(i / nu, j / nv) for j in range(nv + 1) for i in range(w)]
    faces = [(j * w + i, j * w + (i + 1) % w, (j + 1) * w + (i + 1) % w, (j + 1) * w + i) for j in range(nv) for i in range(nu)]
    m.toile(cle, pts, faces, ep)


def plaque_courbe(m, cle, R, a0, a1, z0, z1, ep=.14, cx=0.0, cy=0.0, n=None):
    n = n or max(1, int(abs(a1 - a0) / 9))
    grille(m, cle, lambda u, v: P(R, lerp(a0, a1, u), lerp(z0, z1, v), cx, cy), n, 1, ep)


def losange(m, cle, R, a, z, w, h, cx=0.0, cy=0.0, ep=.12):
    d = math.degrees(w / 2 / R)
    m.toile(cle, [P(R, a, z - h / 2, cx, cy), P(R, a + d, z, cx, cy), P(R, a, z + h / 2, cx, cy), P(R, a - d, z, cx, cy)], [(0, 1, 2, 3)], ep)


def motif(m, R, a0, a1, z, h, genre, cle, cx=0.0, cy=0.0):
    """Frise inventée posée sur la courbe : losanges, chevrons, créneaux, peignes."""
    if m.lod > 1:
        return
    pas = math.degrees(h * 1.25 / R)
    n = max(1, int((a1 - a0) / pas))
    pas = (a1 - a0) / n
    for i in range(n):
        a = a0 + (i + .5) * pas
        d = pas * .42
        if genre == "losanges":
            losange(m, cle, R, a, z, h * .75, h * .8, cx, cy)
        elif genre == "chevrons":
            m.toile(cle, [P(R, a - d, z - h * .36, cx, cy), P(R, a + d, z - h * .36, cx, cy), P(R, a, z + h * .4, cx, cy)], [(0, 1, 2)], .12)
        elif genre == "creneaux":
            plaque_courbe(m, cle, R, a - d * .7, a + d * .7, z - h * .38, z + h * .05, .12, cx, cy, 1)
            plaque_courbe(m, cle, R, a - d * .25, a + d * .25, z, z + h * .4, .14, cx, cy, 1)
        else:  # peignes
            plaque_courbe(m, cle, R, a - d, a + d, z + h * .15, z + h * .38, .12, cx, cy, 1)
            for k in (-.7, 0, .7):
                plaque_courbe(m, cle, R, a + d * k - d * .14, a + d * k + d * .14, z - h * .4, z + h * .2, .13, cx, cy, 1)


def corde(m, a, b, r=.09, fleche=0.0, cle="Corde", n=1, k=4):
    a, b = Vector(a), Vector(b)
    n = max(n, 4 if fleche else 1)
    m.tube(cle, [tuple(a.lerp(b, i / n) - Vector((0, 0, fleche * 4 * (i / n) * (1 - i / n)))) for i in range(n + 1)], r, k)


def piquet(m, x, y, a):
    d = Vector((math.cos(math.radians(a)), math.sin(math.radians(a)), 0)) * .35
    m.poutre("Wood", (x - d.x, y - d.y, -1.2), (x + d.x, y + d.y, .9), .3)


def gland(m, p, lg, cle, r=.16):
    """Pompon effilé pendu : fermé."""
    x, y, z = p
    m.hexa(cle, [(x - r * .5, y - r * .5, z - lg), (x + r * .5, y - r * .5, z - lg), (x + r * .5, y + r * .5, z - lg), (x - r * .5, y + r * .5, z - lg)],
           [(x - r, y - r, z), (x + r, y - r, z), (x + r, y + r, z), (x - r, y + r, z)])


def franges(m, R, z, pas, lg, cles, cx=0.0, cy=0.0, a0=0.0, a1=360.0):
    if m.lod:
        return
    n = int(math.radians(a1 - a0) * R / pas)
    for i in range(n):
        a = a0 + (i + .5) * (a1 - a0) / n
        gland(m, P(R, a, z, cx, cy), lg * (1 + .25 * (i % 2)), cles[i % len(cles)])


def col_mur_rond(m, R, z0, z1, a_porte=0.0, cx=0.0, cy=0.0, n=18, ep=.8):
    """Boîtes de la paroi ronde ; a_porte = demi-ouverture en degrés de la porte en façade."""
    a0, a1 = -90 + a_porte, 270 - a_porte
    for i in range(n):
        a, b = lerp(a0, a1, i / n), lerp(a0, a1, (i + 1) / n)
        m.col(P(R, (a + b) / 2, (z0 + z1) / 2, cx, cy), (2 * R * math.sin(math.radians(b - a) / 2) + .25, ep, z1 - z0), (a + b) / 2 + 90)


def col_toit_rond(m, profil, cx=0.0, cy=0.0, n=10):
    for (r0, z0), (r1, z1) in zip(profil, profil[1:]):
        for i in range(n):
            a = (i + .5) * 360 / n
            m.col_rampe(P(r0, a, z0, cx, cy), P(r1, a, z1, cx, cy), 2 * r0 * math.tan(math.pi / n) * .92, .7)


def toit_rond(m, profil, cle, cx=0.0, cy=0.0, n=48, ep=.34, creux=.16, nervures=24):
    """Toit de feutre : profil [(rayon, z)] du bord au sommet, fléchi entre les perches."""
    n = {0: n, 1: 24, 2: 12}[m.lod]

    def f(u, v):
        k = v * (len(profil) - 1)
        i = min(int(k), len(profil) - 2)
        (r0, z0), (r1, z1) = profil[i], profil[i + 1]
        t = k - i
        c = creux * abs(math.sin(math.pi * u * nervures)) * math.sin(math.pi * min(1, v * .96 + .02)) if not m.lod else 0
        return P(lerp(r0, r1, t), -90 + 360 * u, lerp(z0, z1, t) - c, cx, cy)
    grille(m, cle, f, n, (len(profil) - 1), ep, True)


def rayon_toit(profil, z):
    for (r0, z0), (r1, z1) in zip(profil, profil[1:]):
        if z <= z1:
            return lerp(r0, r1, (z - z0) / (z1 - z0))
    return profil[-1][0]


def cordes_toit(m, profil, k, cx=0.0, cy=0.0, a0=-90.0, cle="Corde", r=.11):
    if m.lod > 1:
        return
    for i in range(k):
        a = a0 + 360 * (i + .5) / k
        m.tube(cle, [P(q + .12, a, z + .2, cx, cy) for q, z in profil], r, 4)


def paroi(m, R, z0, zw, cle, demi, cx=0.0, cy=0.0, zd=None, bombe=.22, n=44, ep=.45):
    """Paroi de feutre, ouverte en façade sur ± demi degrés jusqu'à zd (linteau de feutre au-dessus)."""
    n = {0: n, 1: 22, 2: 12}[m.lod]
    a0, a1 = -90 + demi, 270 - demi

    def f(u, v):
        b = 0 if m.lod else bombe * math.sin(u * n * math.pi / 2) ** 2
        return P(R + b * math.sin(math.pi * v) - (0 if 0 < v < 1 else .05), lerp(a0, a1, u), lerp(z0, zw, v), cx, cy)
    grille(m, cle, f, n, 3 if not m.lod else 1, ep, demi == 0)
    if demi and zd and zw - zd > .1:
        grille(m, cle, lambda u, v: P(R, lerp(-90 - demi - 1, -90 + demi + 1, u), lerp(zd, zw, v), cx, cy), 3, 1, ep)


def huisserie(m, y, w, z0, h, cle="Peint", cle2="PeintO", prof=.9, cx=0.0):
    """Cadre de porte peint : montants, linteau mouluré, seuil, motif."""
    zt = z0 + h
    for s in (-1, 1):
        x = cx + s * (w / 2 + .4)
        m.biseau(cle, (x, y, (z0 + zt) / 2), (.8, prof, h), .1)
        if not m.lod:
            for i in range(int(h / 1.5)):
                m.biseau(cle2, (x, y - prof / 2 - .04, z0 + 1.0 + i * 1.5), (.42, .12, .42), .04, 0) if i % 2 else m.bc("PeintB", x, y - prof / 2 - .04, z0 + 1.0 + i * 1.5, .42, .12, .7)
    m.biseau(cle, (cx, y, zt + .4), (w + 2.2, prof + .2, .8), .12)
    m.biseau(cle2, (cx, y, zt + .95), (w + 2.6, prof + .4, .3), .08)
    m.bc("Wood", cx, y, z0 - .12, w + 1.6, prof + .3, .24)
    if not m.lod:
        for i in range(5):
            x = cx - w / 2 + w * (i + .5) / 5
            m.toile("PeintE", [(x, y - prof / 2 - .16, zt + .12), (x + .42, y - prof / 2 - .16, zt + .42), (x, y - prof / 2 - .16, zt + .72), (x - .42, y - prof / 2 - .16, zt + .42)], [(0, 1, 2, 3)], .1)


def vantail(m, w, h, style, cle):
    """Vantail : origine sur l'axe des gonds (à gauche), au sol, ouvre vers l'extérieur (-Y)."""
    if style == "feutre":                                   # portière de feutre matelassé
        grille(m, cle, lambda u, v: (.05 + u * (w - .1), -.18 * math.sin(math.pi * u * 3) ** 2 * (1 - v * .4), .05 + v * (h - .1)), 12, 4, .26)
        for z, c in ((h * .12, "Bande"), (h * .86, "Bande")):
            m.bc(c, w / 2, -.34, z, w - .2, .16, .7)
        for i in range(4):
            x = w * (i + .5) / 4
            m.toile("Ecru", [(x, -.4, h * .42), (x + .55, -.4, h * .52), (x, -.4, h * .62), (x - .55, -.4, h * .52)], [(0, 1, 2, 3)], .1)
        m.bx("Wood", 0, -.25, h - .5, w, .5, .5, .03), m.bx("Wood", .1, -.3, .05, w - .2, .3, .4, .03)
        for i in range(8):
            gland(m, (w * (i + .5) / 8, -.45, h * .12 - .3), .7, "Ocre")
    else:
        n = 6
        for i in range(n):
            m.bx("WoodB", i * w / n + .015, -.14, .02, w / n - .03, .28, h - .02 - .03 * (i % 2))
        m.bx(cle, .25, -.24, .35, w - .5, .12, h - .7)
        for z0, z1 in ((.8, h * .42), (h * .52, h - .8)):
            m.bx("PeintO", .7, -.33, z0, w - 1.4, .12, z1 - z0)
            m.bx(cle, .95, -.4, z0 + .25, w - 1.9, .12, z1 - z0 - .5)
            c = (z0 + z1) / 2
            for k, cc in ((1.0, "PeintE"), (.55, "PeintB")):
                dx, dz = (w - 2.4) / 2 * k, (z1 - z0 - .8) / 2 * k
                y = -.48 - (1 - k) * .1
                m.toile(cc, [(w / 2, y, c - dz), (w / 2 + dx, y, c), (w / 2, y, c + dz), (w / 2 - dx, y, c)], [(0, 1, 2, 3)], .1)
        for q in (.2, .8):
            m.bx("Trim", 0, -.56, h * q, w * .55, .1, .22)
        m.anneau("Cuivre", (w - .7, -.55, h * .5), .34, .07, 10, 4, "Y")
    m.col((w / 2, 0, h / 2), (w, .4, h))


# ================================================================================================ la yourte, extérieur
def yourte(m, R, zw, zt, rc, cx=0.0, cy=0.0, z0=SOL, porte=(6.6, 9.4), feutre="Feutre", toit=None, frise="losanges", frise_cle="Indigo",
           frange=("Bleu",), pieces=8, coiffe=True, haubans=True, cordes=12, plancher=True, penche=0.0):
    """Yourte complète. Rend (demi-angle de porte, y du cadre, profil du toit)."""
    toit = toit or feutre
    w, h = porte or (0, 0)
    demi = math.degrees(math.asin((w / 2 + .75) / R)) if porte else 0.0
    zd = z0 + h + .6
    profil = [(R + 1.0, zw - .45), (R * .80, zw + (zt - zw) * .34), (R * .52, zw + (zt - zw) * .68), (rc, zt)]
    paroi(m, R, z0 - .1, zw, feutre, demi, cx, cy, zd if porte else None)
    toit_rond(m, profil, toit, cx, cy, creux=.2)
    # bord du toit : bourrelet, bande de clan, franges
    n = 36 if not m.lod else 14
    grille(m, "Bande", lambda u, v: P(R + 1.08 - .3 * v, -90 + 360 * u, zw - .95 + v * .75, cx, cy), n, 1, .18, True)
    franges(m, R + 1.1, zw - 1.0, 1.15, .55, frange, cx, cy, -90 + demi + 4, 270 - demi - 4)
    # bande de clan en bas de paroi et sa frise
    a0, a1 = -90 + demi + 1, 270 - demi - 1
    grille(m, "Bande", lambda u, v: P(R + .42, lerp(a0, a1, u), lerp(zw * .5, zw * .5 + 1.7, v), cx, cy), n, 1, .16)
    motif(m, R + .56, a0 + 2, a1 - 2, zw * .5 + .85, 1.35, frise, frise_cle, cx, cy)
    for z in (zw * .2, zw * .8):
        if m.lod < 2:
            m.tube("Corde", [P(R + .45, lerp(a0, a1, i / n), z + .06 * math.sin(i * 2.3), cx, cy) for i in range(n + 1)], .13, 4)
    # pièces cousues
    if not m.lod:
        for i in range(pieces):
            a = -90 + demi + 14 + (360 - 2 * demi - 28) * (i + m.u(.1, .9)) / pieces
            d, z, hh = m.u(5, 10) * 12 / R, m.u(z0 + .5, zw * .5 - 2.4), m.u(1.2, 2.2)
            c = ("FeutreB", "FeutreG", "FeutreV", "Peaux")[i % 4]
            plaque_courbe(m, c, R + .5, a, a + d, z, z + hh, .1, cx, cy, 2)
            for k in range(4):
                for b in (z, z + hh):
                    plaque_courbe(m, "Crin", R + .57, a + d * (k + .3) / 4, a + d * (k + .6) / 4, b - .14, b + .14, .08, cx, cy, 1)
    cordes_toit(m, profil, cordes, cx, cy)
    # anneau de fumée : couronne de bois, rayons, calotte de feutre close
    zc = zt
    m.anneau("Wood", (cx, cy, zc + .05), rc + .12, .34, 18 if not m.lod else 8, 5)
    if m.lod < 2:
        for i in range(8):
            a = i * 45 + 22.5
            m.poutre("PeintO", P(rc + .1, a, zc - .05, cx, cy), P(0, a, zc + .5, cx, cy), .22)
    if coiffe:
        k = 16 if not m.lod else 8
        m.tour("FeutreB" if toit in ("Feutre", "Blanc") else "FeutreG", [(rc + .55, zc + .05), (rc * .7, zc + .75), (.45, zc + 1.25), (.02, zc + 1.3)], k, cx, cy)
        franges(m, rc + .5, zc + .1, .8, .45, ("Crin",), cx, cy)
    if haubans:
        for i in range(8):
            a = -90 + 45 * i + 22.5
            x, y, _ = P(R + 1.35, a, 0, cx, cy)
            corde(m, P(R + .95, a, zw - .6, cx, cy), (x, y, .5), .09)
            piquet(m, x, y, a)
    if plancher:                                             # plancher de voyage sur pieux, rattrape la pente
        k = 28 if not m.lod else 12
        m.tour("Sol", [(R + .25, z0 - .45), (R + .35, z0 - .05), (R + .1, z0)], k, cx, cy)
        for i in range(k):
            a = i * 360 / k
            m.poutre("Wood", P(R + .05, a, -3.0, cx, cy), P(R + .1, a, z0 - .35, cx, cy), min(1.5, TAU * R / k * .86), .35, haut=(math.cos(math.radians(a)), math.sin(math.radians(a)), 0))
        m.tour("Wood", [(R - .6, -3), (R - .6, z0 - .4)], k, cx, cy)
        m.col_disque(R + .2, -3, z0, cx, cy)
    y = cy - R * math.cos(math.radians(demi)) - .1
    if porte:
        huisserie(m, y, w, z0, h, cx=cx)
    col_mur_rond(m, R, z0, zw, demi, cx, cy)
    col_toit_rond(m, profil, cx, cy)
    return demi, y, profil


def auvent_seuil(m, y, w, z, prof=1.6, cle="Bande"):
    """Petit auvent de feutre au-dessus de la porte."""
    grille(m, cle, lambda u, v: (-w / 2 - 1 + u * (w + 2), y - prof * (1 - v) - .3, z - .7 + v * 1.0 - .2 * math.sin(math.pi * u)), 6, 1, .2)
    for s in (-1, 1):
        m.poutre("Wood", (s * (w / 2 + .8), y - prof - .2, z - .7), (s * (w / 2 + .5), y - .2, z - 2.0), .2)
    if not m.lod:
        for i in range(9):
            gland(m, (-w / 2 - .6 + i * (w + 1.2) / 8, y - prof - .35, z - .8), .55, "Ecru" if i % 2 else "Bleu")


# ================================================================================================ intérieur de yourte
def coffre_peint(m, x, y, z, rz, w=4.2, h=2.4, d=2.0, cle="Peint", genre=0):
    with m.a(x, y, z, rz):
        for sx in (-1, 1):
            for sy in (-1, 1):
                m.bx("Wood", sx * (w / 2 - .25) - .2, sy * (d / 2 - .25) - .2, 0, .4, .4, .5)
        m.biseau(cle, (0, 0, .4 + h / 2), (w, d, h), .12)
        m.biseau("PeintO", (0, 0, h + .55), (w + .25, d + .25, .3), .1)
        yf = -d / 2 - .05
        for s in (-1, 1):
            cx = s * w * .25
            m.bc("PeintO", cx, yf, .4 + h / 2, w * .4, .08, h * .76)
            m.bc("PeintB" if cle != "PeintB" else "Peint", cx, yf - .04, .4 + h / 2, w * .32, .08, h * .6)
            a, b = w * .12, h * .24
            c = .4 + h / 2
            if genre % 3 == 0:
                m.toile("PeintE", [(cx, yf - .12, c - b), (cx + a, yf - .12, c), (cx, yf - .12, c + b), (cx - a, yf - .12, c)], [(0, 1, 2, 3)], .06)
            elif genre % 3 == 1:
                for k in (-1, 0, 1):
                    m.toile("PeintE", [(cx - a, yf - .12, c + k * b * .7 - .15), (cx, yf - .12, c + k * b * .7 + .2), (cx + a, yf - .12, c + k * b * .7 - .15)], [(0, 1, 2)], .06)
            else:
                for dx, dz in ((0, b * .7), (0, -b * .7), (a * .8, 0), (-a * .8, 0), (0, 0)):
                    m.bc("PeintE", cx + dx, yf - .12, c + dz, .24, .08, .24)
        m.bc("Cuivre", 0, yf - .1, h + .1, .4, .14, .55)
        m.col((0, 0, h / 2 + .35), (w, d, h + .7))


def coussin(m, x, y, z, cle, r=1.0, cle2="Ecru"):
    m.tour(cle, [(.05, 0), (r * .8, .05), (r, .3), (r * .85, .55), (.05, .7)], 10, x, y, z)
    m.anneau(cle2, (x, y, z + .32), r * .99, .06, 12, 3)


def lit_bas(m, x, y, z, rz, lg=8.0, la=3.8, cle="Brique", cle2="Ocre"):
    """Banquette-lit : sommier peint, matelas, couverture rayée, traversin ; le chevet est vers +X local."""
    with m.a(x, y, z, rz):
        m.biseau("Wood", (0, 0, .5), (lg, la, .6), .1)
        for i in range(int(lg / 1.6)):
            m.bc("PeintO" if i % 2 else "Peint", -lg / 2 + .9 + i * 1.6, -la / 2 - .04, .5, 1.1, .1, .4)
        for sx in (-1, 1):
            for sy in (-1, 1):
                m.bx("Wood", sx * (lg / 2 - .3) - .2, sy * (la / 2 - .3) - .2, 0, .4, .4, .3)
        m.biseau("Ecru", (0, 0, 1.15), (lg - .2, la - .2, .7), .28)
        m.biseau(cle, (-lg * .12, 0, 1.45), (lg * .7, la, .3), .12)
        for i in range(4):
            m.bc(cle2 if i % 2 else "Indigo", -lg * .4 + i * lg * .17, 0, 1.63, lg * .07, la + .06, .08)
        for i in range(int(lg * .7 / .6)):
            gland(m, (-lg * .45 + i * .6, -la / 2 - .08, 1.32), .5, cle2, .12)
        m.cyl("Vert", (lg / 2 - .7, -la / 2 + .3, 2.0), (lg / 2 - .7, la / 2 - .3, 2.0), .6, n=10)
        for s in (-1, 1):
            m.cyl("Ocre", (lg / 2 - .7, s * (la / 2 - .3), 2.0), (lg / 2 - .7, s * (la / 2 - .15), 2.0), .42, n=10)
        m.biseau("Prune", (lg / 2 - 1.9, 0, 1.75), (1.0, la * .6, .5), .22)
        m.col((0, 0, .8), (lg, la, 1.6))


def table_basse(m, x, y, z, r=2.2, h=1.5, service=True):
    m.tour("Peint", [(r * .9, h - .3), (r, h - .15), (r * .94, h)], 16, x, y, z)
    m.anneau("PeintO", (x, y, z + h + .02), r * .72, .07, 16, 3)
    for i in range(4):
        a = i * 90 + 45
        m.poutre("Wood", (x + r * .65 * math.cos(math.radians(a)), y + r * .65 * math.sin(math.radians(a)), z), (x + r * .55 * math.cos(math.radians(a)), y + r * .55 * math.sin(math.radians(a)), z + h - .25), .3, fin=1.5)
    m.col((x, y, z + h / 2), (r * 1.6, r * 1.6, h))
    if service:
        m.tour("Cuivre", [(.35, 0), (.75, .35), (.7, .9), (.3, 1.3), (.25, 1.6), (.4, 1.75), (.05, 1.8)], 10, x, y + .3, z + h)
        m.tube("Cuivre", [(x + .6, y + .3, z + h + .6), (x + 1.2, y + .3, z + h + 1.2), (x + 1.35, y + .3, z + h + 1.55)], .09, 5)
        for i in range(4):
            a = i * 1.7 + .6
            m.bol(x + r * .65 * math.cos(a), y + r * .65 * math.sin(a), z + h, .32, "Cuivre" if i % 2 else "PeintE")
        m.miche(x - .9, y - .8, z + h + .02, .42)


def poele(m, x, y, z, zh, portee=30):
    """Poêle de fer sur trois pieds, porte rougeoyante, tuyau jusqu'à la couronne."""
    for i in range(3):
        a = i * 120 + 30
        m.poutre("Trim", P(1.25, a, z, x, y), P(1.0, a, z + .8, x, y), .25)
    m.tour("Trim", [(1.3, .7), (1.5, 1.0), (1.45, 2.4), (1.65, 2.55), (1.3, 2.75), (.05, 2.8)], 14, x, y, z)
    m.bc("Charbon", x, y - 1.45, z + 1.6, 1.3, .25, 1.0)
    m.bc("Glow", x, y - 1.6, z + 1.55, .9, .12, .55)
    for i in (-1, 0, 1):
        m.bc("Trim", x + i * .3, y - 1.7, z + 1.55, .09, .09, .75)
    m.cyl("Trim", (x, y + .7, z + 2.6), (x, y + .7, zh), .34, n=8)
    for q in (.35, .7):
        m.anneau("Etain", (x, y + .7, lerp(z + 2.6, zh, q)), .38, .09, 8, 3)
    m.tour("Cuivre", [(.3, 0), (.8, .3), (.85, .8), (.45, 1.15), (.5, 1.25), (.05, 1.35)], 10, x - .3, y - .5, z + 2.75)
    m.tube("Cuivre", [(x - .9, y - .5, z + 3.7), (x - .3, y - .5, z + 4.3), (x + .3, y - .5, z + 3.7)], .07, 4)
    m.col((x, y, z + 1.4), (3.0, 3.0, 2.8))
    m.lumiere(x, y - 2.2, z + 2.4, portee, 1.6, (255, 150, 70))


def lanterne_pendue(m, x, y, z, zh, k=1.2):
    corde(m, (x, y, z + .7), (x, y, zh), .05, cle="Trim")
    m.tour("Cuivre", [(.05, .7), (.55, .45), (.45, .4)], 8, x, y, z)
    m.tour("Glow", [(.3, -.35), (.45, 0), (.34, .4)], 8, x, y, z)
    m.tour("Cuivre", [(.4, -.36), (.25, -.55), (.05, -.75)], 8, x, y, z)
    for i in range(4):
        a = i * 90 + 45
        m.poutre("Trim", P(.36, a, z - .35, x, y), P(.4, a, z + .42, x, y), .07)
    m.lumiere(x, y, z, 26, k, (255, 186, 110))


def tenture(m, R, a, z, w, h, fond, cles, genre=0, cx=0.0, cy=0.0):
    d = math.degrees(w / 2 / R)
    plaque_courbe(m, fond, R, a - d, a + d, z, z + h, .14, cx, cy, 4)
    plaque_courbe(m, cles[0], R - .12, a - d * .82, a + d * .82, z + h * .12, z + h * .88, .1, cx, cy, 4)
    plaque_courbe(m, fond, R - .2, a - d * .66, a + d * .66, z + h * .24, z + h * .76, .1, cx, cy, 3)
    R2 = R - .32
    if genre == 0:
        losange(m, cles[1], R2, a, z + h / 2, w * .34, h * .46, cx, cy, .08)
        losange(m, cles[0], R2 - .08, a, z + h / 2, w * .14, h * .2, cx, cy, .08)
    elif genre == 1:
        for s in (-.36, 0, .36):
            losange(m, cles[1], R2, a + d * s, z + h / 2, w * .16, h * .4, cx, cy, .08)
    else:
        for k in (-1, 0, 1):
            m.toile(cles[1], [P(R2, a - d * .5, z + h * (.42 + k * .14), cx, cy), P(R2, a, z + h * (.52 + k * .14), cx, cy), P(R2, a + d * .5, z + h * (.42 + k * .14), cx, cy)], [(0, 1, 2)], .08)
    m.poutre("Wood", P(R - .15, a - d - 2, z + h + .15, cx, cy), P(R - .15, a + d + 2, z + h + .15, cx, cy), .22)
    for i in range(int(w / .6)):
        gland(m, P(R - .2, a - d + 2 * d * (i + .5) / int(w / .6), z, cx, cy), .6, cles[1], .12)


def carpettes(m, R, z=SOL, cles=("Brique", "Ocre", "Indigo", "Ecru")):
    """Tapis : disque de fond, grand médaillon, bordures et carpettes croisées."""
    k = 36
    m.tour("Brun", [(.02, z), (R, z + .02), (R - .1, z + .08), (.02, z + .08)], k)
    for i, (r0, r1) in enumerate(((R * .82, R * .9), (R * .72, R * .76))):
        m.anneau_plat(cles[i], r0, r1, z + .05, z + .13 + .02 * i, n=k)
    for i in range(28):
        losange_sol(m, cles[3] if i % 2 else cles[1], *P(R * .86, i * 360 / 28, 0)[:2], z + .15, .45, .7, i * 360 / 28)
    for i, (c, r) in enumerate(((cles[0], .46), (cles[2], .34), (cles[3], .24), (cles[1], .17), (cles[0], .08))):
        losange_sol(m, c, 0, 0, z + .12 + .025 * i, R * r * 1.4, R * r * 1.4, 0)
    for i in range(8):
        losange_sol(m, cles[1], *P(R * .56, i * 45 + 22.5, 0)[:2], z + .13, 1.4, 2.0, i * 45 + 22.5)


def losange_sol(m, cle, x, y, z, lx, ly, a):
    with m.a(x, y, z, a):
        m.hexa(cle, [(-lx, 0, -.04), (0, -ly, -.04), (lx, 0, -.04), (0, ly, -.04)], [(-lx, 0, .02), (0, -ly, .02), (lx, 0, .02), (0, ly, .02)])


def treillis(m, R, zw, demi, z0=SOL, n=36, cx=0.0, cy=0.0):
    """Treillis de paroi (bois croisé) sous le feutre."""
    a0, a1 = -90 + demi + 1, 270 - demi - 1
    pas = (a1 - a0) / n
    for s in (1, -1):
        for i in range(-3, n + 3):
            u0, u1 = a0 + i * pas, a0 + (i + s * 3.4) * pas
            t0, t1 = 0.0, 1.0
            for bord in (a0, a1):                            # coupe aux montants de la porte
                k = (bord - u0) / (u1 - u0)
                if (u1 - u0 > 0) == (bord == a0):
                    t0 = max(t0, k)
                else:
                    t1 = min(t1, k)
            if t1 - t0 < .15:
                continue
            q = [P(R - (.0 if s > 0 else .12), lerp(u0, u1, t), lerp(z0, zw, t), cx, cy) for t in (t0, lerp(t0, t1, .5), t1)]
            m.tube("WoodB", q, .1, 3)
    for z in (z0 + .2, zw - .15):
        m.tube("Peint", [P(R - .1, lerp(a0, a1, i / 40), z, cx, cy) for i in range(41)], .17, 4)


def perches(m, profil, R, zw, rc, k=40, cx=0.0, cy=0.0):
    """Perches peintes du toit, posées sous le feutre."""
    for i in range(k):
        a = -90 + 360 * (i + .5) / k
        pts = [P(R - .25, a, zw - .2, cx, cy)] + [P(q - .15, a, z - .5, cx, cy) for q, z in profil[1:-1]] + [P(rc, a, profil[-1][1] - .25, cx, cy)]
        m.tube("Peint" if i % 2 else "PeintO", pts, .14, 4)
    m.anneau("PeintO", (cx, cy, profil[-1][1] - .3), rc, .26, 20, 4)


def pilier_peint(m, x, y, z0, z1):
    m.biseau("Wood", (x, y, z0 + .3), (1.3, 1.3, .6), .12)
    m.cyl("Peint", (x, y, z0 + .5), (x, y, z1), .42, .36, 10)
    for q, c in ((.18, "PeintO"), (.24, "PeintB"), (.55, "PeintE"), (.82, "PeintB"), (.88, "PeintO")):
        m.cyl(c, (x, y, lerp(z0, z1, q)), (x, y, lerp(z0, z1, q) + .4), .47, .47, 10)
    m.biseau("PeintO", (x, y, z1 - .25), (1.5, 1.0, .5), .12)
    m.col((x, y, (z0 + z1) / 2), (1.0, 1.0, z1 - z0))


def outre(m, x, y, z, zh):
    corde(m, (x, y, z + 1.6), (x, y, zh), .05)
    m.tour("Cuir", [(.05, 0), (.6, .25), (.7, .8), (.4, 1.35), (.16, 1.6), (.2, 1.75), (.05, 1.8)], 8, x, y, z)


def bouquet(m, x, y, z, zh, cle="Foliage"):
    corde(m, (x, y, z), (x, y, zh), .04)
    for i in range(7):
        gland(m, (x + .25 * math.cos(i * 2.4), y + .25 * math.sin(i * 2.4), z + .2 - (i % 3) * .15), 1.0 + .2 * (i % 2), cle if i % 3 else "Paille", .18)


def selle_sur_treteau(m, x, y, z, rz):
    with m.a(x, y, z, rz):
        for s in (-1, 1):
            m.poutre("Wood", (s * 1.2, -1, 0), (s * 1.2, 0, 2.4), .3), m.poutre("Wood", (s * 1.2, 1, 0), (s * 1.2, 0, 2.4), .3)
        m.cyl("Wood", (-1.5, 0, 2.4), (1.5, 0, 2.4), .28)
        grille(m, "Ocre", lambda u, v: (-1.3 + 2.6 * u, -1.5 * math.cos(math.pi * v), 1.9 + .95 * math.sin(math.pi * v)), 1, 6, .18)
        grille(m, "Cuir", lambda u, v: (-1.0 + 2.0 * u, -1.0 * math.cos(math.pi * v), 2.3 + .8 * math.sin(math.pi * v) + .5 * (2 * u - 1) ** 2), 4, 4, .28)
        for s in (-1, 1):
            corde(m, (0, s * .9, 2.6), (0, s * 1.2, 1.0), .07, cle="Cuir")
            m.anneau("Etain", (0, s * 1.2, .75), .28, .07, 8, 3, "X")
        m.col((0, 0, 1.7), (3.0, 2.4, 3.4))


def violon(m, x, y, z, rz):
    """Instrument inventé à deux cordes, posé contre la paroi."""
    with m.a(x, y, z, rz):
        m.hexa("Peint", [(-.55, -.2, 0), (.55, -.2, 0), (.55, .2, 0), (-.55, .2, 0)], [(-.9, -.2, 1.3), (.9, -.2, 1.3), (.9, .2, 1.3), (-.9, .2, 1.3)])
        m.bx("Ecru", -.5, -.27, .25, 1.0, .08, .9)
        m.poutre("Wood", (0, 0, 1.3), (0, 0, 4.0), .26)
        m.hexa("PeintO", [(-.14, -.14, 4.0), (.14, -.14, 4.0), (.14, .14, 4.0), (-.14, .14, 4.0)], [(-.45, -.14, 4.6), (.45, -.14, 4.6), (.3, .14, 4.6), (-.3, .14, 4.6)])
        for s in (-.08, .08):
            corde(m, (s, -.3, .3), (s, -.2, 3.9), .025, cle="Crin", k=3)


def etageres(m, x, y, z, rz, w=4.4):
    """Dressoir : trois rayons garnis de bols, pots et boîtes peintes."""
    with m.a(x, y, z, rz):
        for s in (-1, 1):
            m.bx("Peint", s * w / 2 - .15, -.7, 0, .3, 1.4, 5.2)
        for i, h in enumerate((1.2, 2.8, 4.4)):
            m.bx("WoodB", -w / 2, -.7, h, w, 1.4, .22)
            for k in range(4):
                xx = -w / 2 + .7 + k * (w - 1.4) / 3
                if (i + k) % 3 == 0:
                    m.tour("Cuivre", [(.2, 0), (.45, .35), (.25, .75), (.3, .9), (.05, .92)], 8, xx, 0, h + .22)
                elif (i + k) % 3 == 1:
                    m.bol(xx, 0, h + .22, .4, "PeintE"), m.bol(xx, 0, h + .42, .4, "PeintB")
                else:
                    m.biseau("PeintO", (xx, 0, h + .55), (.8, .8, .62), .1), m.bc("PeintB", xx, -.43, h + .55, .45, .08, .3)
        m.bx("PeintO", -w / 2 - .2, -.8, 5.2, w + .4, 1.6, .25)
        m.col((0, 0, 2.6), (w + .3, 1.5, 5.3))


def baratte(m, x, y, z):
    m.tour("WoodB", [(.7, 0), (.85, .3), (.65, 2.8), (.75, 3.0), (.5, 3.0)], 10, x, y, z)
    for h in (.4, 1.5, 2.6):
        m.anneau("Trim", (x, y, z + h), .84 - h * .07, .06, 10, 3)
    m.cyl("Wood", (x, y, z + 2.9), (x + .3, y, z + 4.4), .12, n=6)
    m.col((x, y, z + 1.5), (1.6, 1.6, 3.0))


# ================================================================================================ 1. yourte de famille
FAM = dict(R=12.4, zw=10.8, zt=16.6, rc=2.3, porte=(6.6, 9.4))
FAM_Y = -12.4 * math.cos(math.asin(4.05 / 12.4)) - .1


def famille_dedans(m):
    R, zw = FAM["R"], FAM["zw"]
    demi = math.degrees(math.asin(4.05 / R))
    profil = [(R + 1.0, zw - .45), (R * .80, zw + 5.8 * .34), (R * .52, zw + 5.8 * .68), (2.3, 16.6)]
    carpettes(m, R - .3)
    treillis(m, R - .5, zw, demi)
    perches(m, profil, R, zw, 2.3, 40)
    pilier_peint(m, -3.3, 1.6, SOL, 16.0), pilier_peint(m, 3.3, 1.6, SOL, 16.0)
    m.poutre("Peint", (-3.6, 1.6, 15.8), (3.6, 1.6, 15.8), .5, .5)
    poele(m, 0, .9, SOL, 17.4)
    # fond : coffres peints sous les tentures
    for i, a in enumerate((66, 90, 114)):
        x, y, _ = P(R - 2.1, a, 0)
        coffre_peint(m, x, y, SOL, a - 90, 4.4 if i == 1 else 3.6, 2.8 if i == 1 else 2.2, 2.0, ("Peint", "PeintB", "Peint")[i], i)
    x, y, _ = P(R - 2.1, 90, 0)
    m.coffre(x, y, SOL + 3.55, 0, (2.4, 1.3, 1.2))
    for i, a in enumerate((60, 120)):
        tenture(m, R - .75, a, 4.6, 4.2, 5.0, ("Indigo", "Brique")[i], ("Ocre", "Ecru"), i)
    tenture(m, R - .75, 90, 5.6, 5.0, 4.6, "Brique", ("Ocre", "Ecru"), 0)
    tenture(m, R - .75, 160, 3.6, 5.4, 5.6, "Vert", ("Ecru", "Brique"), 2)
    tenture(m, R - .75, 20, 3.6, 5.4, 5.6, "Indigo", ("Ecru", "Ocre"), 1)
    # couches à gauche et à droite
    x, y, _ = P(R - 3.0, 178, 0)
    lit_bas(m, x, y, SOL, 90, 7.4, 3.8, "Brique", "Ocre")
    x, y, _ = P(R - 3.0, 2, 0)
    lit_bas(m, x, y, SOL, 90, 7.4, 3.8, "Indigo", "Ecru")
    table_basse(m, -4.6, -3.8, SOL, 2.0)
    for i, (x, y) in enumerate(((-7.4, -3.6), (-4.4, -6.6), (-2.0, -3.0))):
        coussin(m, x, y, SOL + .1, ("Ocre", "Vert", "Prune")[i])
    x, y, _ = P(R - 1.8, 318, 0)
    etageres(m, x, y, SOL, 48)
    baratte(m, 6.0, -5.0, SOL)
    x, y, _ = P(R - 2.0, 222, 0)
    selle_sur_treteau(m, x, y, SOL, -48)
    x, y, _ = P(R - 1.2, 138, 0)
    violon(m, x, y, SOL, 48)
    for i, a in enumerate((35, 145, 210)):
        x, y, _ = P(R - 2.6, a, 0)
        (outre if i == 2 else bouquet)(m, x, y, 7.4, 12.8)
    lanterne_pendue(m, -6.0, -.5, 9.4, 14.9), lanterne_pendue(m, 6.0, -.5, 9.4, 14.9)
    m.point("habitant", -4.4, -6.6, SOL), m.point("poele", 0, -2.2, SOL), m.point("lit", -6.5, 4.0, SOL)


@modele("selvent_yourte_famille", "maison", "Yourte écrue de famille : frise, franges, pièces cousues, porte peinte. Visitable : poêle, coffres peints, tapis, deux couches.",
        dedans=famille_dedans, portes=[("porte", 0, FAM_Y, SOL, 6.6, 9.4, "bois", "PeintB")],
        habillages=[dict(nom="bandes_ocre", couleurs=dict(Bande=[198, 134, 62])), dict(nom="bandes_bleues", couleurs=dict(Bande=[62, 100, 136])),
                    dict(nom="bandes_vertes", couleurs=dict(Bande=[82, 122, 96]))])
def famille(m):
    _, y, _ = yourte(m, frise="losanges", frise_cle="Indigo", frange=("Bleu", "Bleu", "Ecru"), **FAM)
    auvent_seuil(m, y, 6.6, SOL + 9.4 + 1.5)
    m.bc("Brique", 0, y - 1.4, SOL + .06, 6.0, 2.2, .1)
    m.col_rampe((0, -14.2, 0), (0, y, SOL), 6.6, .5)
    # dehors : réserve de bois, jarres, perche à linge
    for i in range(7):
        x, yy, _ = P(13.3, 16 + i * 4.5, .35 + (i % 2) * .5)
        m.cyl("Wood", (x - .7, yy - .7, .35 + (i % 2) * .55), (x + .7, yy + .7, .35 + (i % 2) * .55), .3, n=6)
    for a, e in ((196, 1.0), (205, .7)):
        x, yy, _ = P(13.0, a, 0)
        m.tour("Cuivre", [(.4 * e, 0), (.9 * e, .7 * e), (.8 * e, 1.6 * e), (.4 * e, 2.1 * e), (.5 * e, 2.3 * e), (.05, 2.35 * e)], 10, x, yy)
    m.point("fumee", 0, 0, 18.2), m.point("habitant", 5.5, -13.5, 0)


# ================================================================================================ 2. yourte de l'aïeule
AIE = dict(R=10.4, zw=10.1, zt=14.2, rc=1.7, porte=(6.0, 9.0))
AIE_Y = -10.4 * math.cos(math.asin(3.75 / 10.4)) - .1


@modele("selvent_yourte_aieule", "maison", "Vieille yourte brune, basse et tassée, rapiécée, tapis pendus au dehors, porte la plus basse (6 x 9).",
        portes=[("porte", 0, AIE_Y, SOL, 6.0, 9.0, "feutre", "FeutreV")])
def aieule(m):
    R, zw = AIE["R"], AIE["zw"]
    demi, y, profil = yourte(m, feutre="FeutreV", toit="FeutreVB", frise="peignes", frise_cle="Ecru", frange=("Brun", "Brique"), pieces=18, cordes=16, **AIE)
    # rapiéçages du toit
    for i, a in enumerate((-55, 10, 60, 135, 200, 250)):
        z0 = zw + .2 + (i % 3) * .9
        z1 = z0 + 1.3 + .4 * (i % 2)
        d = 13 + 4 * (i % 3)
        grille(m, ("FeutreG", "Peaux", "FeutreB")[i % 3], lambda u, v: P(rayon_toit(profil, lerp(z0, z1, v)) + .3, a + d * u, lerp(z0, z1, v) + .22), 3, 2, .1)
    # tapis doublant les murs, visibles en façade sur des perches
    for i, (a, c, c2) in enumerate(((-135, "Brique", "Ocre"), (-45, "Indigo", "Brique"), (15, "Prune", "Ecru"), (165, "Vert", "Ocre"))):
        d = math.degrees(2.4 / R)
        plaque_courbe(m, c, R + .75, a - d, a + d, 1.2, 6.6, .2, n=4)
        plaque_courbe(m, c2, R + .9, a - d * .78, a + d * .78, 1.8, 6.0, .12, n=4)
        plaque_courbe(m, c, R + 1.0, a - d * .56, a + d * .56, 2.5, 5.3, .12, n=3)
        losange(m, "Ecru", R + 1.12, a, 3.9, 2.0, 2.2)
        m.tube("Wood", [P(R + .85, a - d - 3, 6.75), P(R + .95, a, 6.75), P(R + .85, a + d + 3, 6.75)], .18, 5)
        franges(m, R + .85, 1.2, .5, .6, ("Ecru",), a0=a - d, a1=a + d)
    huisserie(m, y - .15, 6.0, SOL, 9.0, "Wood", "Peaux", .7)
    m.col_rampe((0, -12.0, 0), (0, y, SOL), 6.0, .5)
    # banc, canne, pots d'herbes
    with m.a(-6.8, -10.4, 0, -32):
        m.biseau("WoodB", (0, 0, 1.6), (4.2, 1.4, .35), .1)
        for s in (-1.6, 1.6):
            m.bx("Wood", s - .25, -.5, -.2, .5, 1.0, 1.7, .05)
        m.biseau("Brique", (0, 0, 1.9), (3.6, 1.2, .25), .1), m.col((0, 0, .9), (4.2, 1.4, 1.8))
    for i, a in enumerate((-58, -52, -45)):
        x, yy, _ = P(R + 1.5, a, 0)
        m.tour("Cuivre", [(.3, 0), (.6, .8), (.5, 1.0), (.3, 1.0)], 8, x, yy)
        m.touffe("Foliage", (x, yy, 1.0), .7, 14, .6)
    m.poutre("Wood", (6.0, -10.4, 0), (5.2, -9.4, 5.2), .25)
    m.point("fumee", 0, 0, 15.6), m.point("habitant", -6.8, -11.6, 0)


# ================================================================================================ 3. yourte du chef
CHEF = dict(R=17.6, zw=12.6, porte=(7.4, 10.4))
CHEF_DEMI = math.degrees(math.asin(4.45 / 17.6))
CHEF_Y = -17.6 * math.cos(math.radians(CHEF_DEMI)) - .1
CHEF_BAS = [(18.7, 12.1), (14.4, 15.3), (10.6, 17.7), (8.4, 18.6)]
CHEF_HAUT = [(10.2, 19.9), (7.4, 21.4), (4.6, 22.7), (2.8, 23.4)]


def chef_dedans(m):
    R, zw = CHEF["R"], CHEF["zw"]
    carpettes(m, R - .3, cles=("Indigo", "Ocre", "Brique", "Ecru"))
    treillis(m, R - .5, zw, CHEF_DEMI, n=36)
    k = 44
    for i in range(k):
        a = -90 + 360 * (i + .5) / k
        m.tube("Peint" if i % 2 else "PeintO", [P(R - .25, a, zw - .2)] + [P(q - .1, a, z - .5) for q, z in CHEF_BAS[1:]], .16, 4)
        if i % 2:
            m.tube("PeintO", [P(8.0, a, 19.8)] + [P(q - .15, a, z - .45) for q, z in CHEF_HAUT[1:]], .14, 4)
    m.anneau("PeintB", (0, 0, 17.9), 8.3, .35, 36, 4)
    for i in range(24):
        losange(m, "PeintE" if i % 2 else "PeintO", 8.05, i * 15, 19.2, 1.3, 1.1, ep=.14)
    for sx in (-1, 1):
        for y in (-5.6, 5.6):
            pilier_peint(m, sx * 5.8, y, SOL, 17.8)
        m.poutre("Peint", (sx * 5.8, -5.9, 17.6), (sx * 5.8, 5.9, 17.6), .55, .6)
    poele(m, 0, -.4, SOL, 24.4, 36)
    # estrade du fond, siège, fourrures
    m.anneau_plat("Wood", 9.6, R - .8, SOL, SOL + 1.1, 50, 130, n=8, jeu=.3, col=True)
    m.anneau_plat("Brique", 10.2, R - 1.2, SOL + 1.0, SOL + 1.22, 56, 124, n=6)
    m.anneau_plat("Wood", 8.8, 9.8, SOL, SOL + .55, 62, 118, n=5, col=True)
    z = SOL + 1.22
    with m.a(0, 13.6, z):
        m.biseau("Peint", (0, 0, .8), (4.6, 2.6, 1.6), .15)
        m.biseau("Peint", (0, 1.25, 3.6), (4.6, .5, 4.6), .15)
        for k_, c in ((1.0, "PeintO"), (.68, "PeintB"), (.36, "PeintE")):
            m.toile(c, [(0, .85 - (1 - k_) * .2, 3.8 - 1.9 * k_), (1.9 * k_, .85 - (1 - k_) * .2, 3.8), (0, .85 - (1 - k_) * .2, 3.8 + 1.9 * k_), (-1.9 * k_, .85 - (1 - k_) * .2, 3.8)], [(0, 1, 2, 3)], .12)
        for s in (-1, 1):
            m.biseau("PeintO", (s * 2.55, 0, 2.0), (.5, 2.8, .4), .1), m.bx("Peint", s * 2.55 - .2, -1.3, 0, .4, .4, 2.0)
            m.tour("Or", [(.3, 0), (.42, .4), (.1, .85)], 8, s * 2.1, 1.25, 5.9)
        m.biseau("Ecru", (0, -.1, 1.8), (3.8, 2.2, .45), .2)
        m.col((0, 0, 1.2), (4.8, 2.6, 2.4)), m.col((0, 1.25, 3.6), (4.6, .5, 4.6))
    for s in (-1, 1):
        coffre_peint(m, s * 6.4, 13.4, z, -s * 27, 4.4, 2.6, 2.0, "PeintB" if s > 0 else "Peint", 1 + s)
        m.coffre(s * 6.4, 13.4, z + 3.35, -s * 27, (2.2, 1.2, 1.1))
        x, y, _ = P(R - 1.6, 90 + s * 40, 0)
        m.poutre("Wood", (x, y, SOL), (x, y, 11.0), .35)
        for i in range(3):
            plaque_courbe(m, ("Bande", "Ecru", "Bande")[i], R - 2.0 - .08 * i, 90 + s * 40 - 6 + 2 * i, 90 + s * 40 + 6 - 2 * i, 6.0 + .7 * i, 11.0 - .7 * i)
    for i, a in enumerate((72, 90, 108)):
        tenture(m, R - .75, a, 5.4, 4.8 if i == 1 else 4.0, 6.0 if i == 1 else 5.2, ("Indigo", "Brique", "Indigo")[i], ("Ocre", "Ecru"), 0 if i == 1 else 1)
    for i, a in enumerate((140, 168, 196, -16, 12, 40)):
        tenture(m, R - .75, a, 3.8, 5.2, 6.4, ("Brique", "Vert", "Indigo", "Prune")[i % 4], (("Ecru", "Ocre")[i % 2], "Brique"), i % 3)
    for s in (-1, 1):
        a = 90 + s * 92
        x, y, _ = P(R - 3.2, a, 0)
        lit_bas(m, x, y, SOL, a - 90 + (180 if s < 0 else 0), 8.6, 4.0, "Brique" if s > 0 else "Indigo", "Ocre")
        # tables du conseil
        table_basse(m, s * 9.0, -6.2, SOL, 2.3)
        for k_ in range(5):
            x, y, _ = P(3.8, k_ * 72 + 20, 0, s * 9.0, -6.2)
            coussin(m, x, y, SOL + .1, ("Ocre", "Vert", "Prune", "Brique", "Indigo")[(k_ + s) % 5])
    # râtelier de lances et boucliers à l'entrée
    for s in (-1, 1):
        x, y, _ = P(R - 1.9, -90 + s * 30, 0)
        with m.a(x, y, SOL, s * 30):
            m.bx("Wood", -1.6, -.4, 0, 3.2, .8, .5), m.bx("Wood", -1.6, -.25, 4.8, 3.2, .5, .35)
            for i in range(4):
                xx = -1.2 + i * .8
                m.poutre("WoodB", (xx, 0, .4), (xx, 0, 9.0), .2)
                m.hexa("Etain", [(xx - .08, -.08, 9.0), (xx + .08, -.08, 9.0), (xx + .08, .08, 9.0), (xx - .08, .08, 9.0)], [(xx - .28, -.05, 9.6), (xx + .28, -.05, 9.6), (xx + .28, .05, 9.6), (xx - .28, .05, 9.6)])
                m.hexa("Etain", [(xx - .28, -.05, 9.6), (xx + .28, -.05, 9.6), (xx + .28, .05, 9.6), (xx - .28, .05, 9.6)], [(xx - .02, -.02, 10.5), (xx + .02, -.02, 10.5), (xx + .02, .02, 10.5), (xx - .02, .02, 10.5)])
            m.col((0, 0, 2.6), (3.2, 1.0, 5.2))
        x, y, _ = P(R - 2.0, -90 + s * 52, 0)
        selle_sur_treteau(m, x, y, SOL, s * 52)
    x, y, _ = P(R - 2.0, 225, 0)
    etageres(m, x, y, SOL, -45)
    x, y, _ = P(R - 2.0, -45, 0)
    etageres(m, x, y, SOL, 45)
    baratte(m, 11.0, 5.6, SOL), violon(m, -13.6, 7.6, SOL, 62)
    for x, y in ((-10, 1), (10, 1), (-4, 8.5), (4, 8.5)):
        lanterne_pendue(m, x, y, 10.6, 17.5 if abs(x) > 8 else 18.0)
    m.point("chef", 0, 11.4, SOL + 1.22), m.point("invite", -9.0, -10.4, SOL), m.point("garde", 5.0, -13.0, SOL)


@modele("selvent_yourte_chef", "maison", "Yourte de chef : double toit, tambour peint, lanterneau de bois, crins et corne au sommet. Visitable : estrade, siège, tables du conseil, lances.",
        dedans=chef_dedans, portes=[("porte", 0, CHEF_Y, SOL, 7.4, 10.4, "bois", "Peint")],
        habillages=[dict(nom="ocre", couleurs=dict(Bande=[198, 134, 62])), dict(nom="bleu", couleurs=dict(Bande=[62, 100, 136])),
                    dict(nom="vert", couleurs=dict(Bande=[82, 122, 96])), dict(nom="prune", couleurs=dict(Bande=[124, 78, 104]))])
def chef(m):
    R, zw = CHEF["R"], CHEF["zw"]
    w, h = CHEF["porte"]
    demi, y = CHEF_DEMI, CHEF_Y
    paroi(m, R, SOL - .1, zw, "Feutre", demi, zd=SOL + h + .6, n=56)
    toit_rond(m, CHEF_BAS, "Feutre", n=56, nervures=28)
    toit_rond(m, CHEF_HAUT, "FeutreB", n=40, nervures=20)
    n = 48 if not m.lod else 18
    # tambour peint entre les deux toits
    grille(m, "Peint", lambda u, v: P(8.5, -90 + 360 * u, 18.2 + v * 1.9), n, 1, .5, True)
    for i in range(0 if m.lod > 1 else 24):
        a = i * 15
        m.poutre("PeintO", P(8.85, a, 18.4), P(8.85, a, 20.1), .34)
        losange(m, "PeintE" if i % 2 else "PeintB", 8.86, a + 7.5, 19.25, 1.2, 1.1, ep=.14)
    for r, z, hh in ((R + 1.1, zw - 1.2, 1.0), (10.3, 19.2, .7)):
        grille(m, "Bande", lambda u, v: P(r - .3 * v, -90 + 360 * u, z + v * hh, ), n, 1, .2, True)
    franges(m, R + 1.15, zw - 1.25, 1.2, .85, ("Ecru", "Bleu"), a0=-90 + demi + 4, a1=270 - demi - 4)
    franges(m, 10.35, 19.15, .95, .7, ("Ecru",))
    a0, a1 = -90 + demi + 1, 270 - demi - 1
    for z0, hh, genre, c in ((4.4, 2.3, "creneaux", "Ecru"), (9.3, 1.1, "chevrons", "Indigo")):
        grille(m, "Bande", lambda u, v: P(R + .42, lerp(a0, a1, u), z0 + v * hh), n, 1, .16)
        motif(m, R + .58, a0 + 1.5, a1 - 1.5, z0 + hh / 2, hh * .85, genre, c)
    for z in (1.6, 8.0):
        if m.lod < 2:
            m.tube("Corde", [P(R + .45, lerp(a0, a1, i / 56), z) for i in range(57)], .15, 4)
    cordes_toit(m, CHEF_BAS, 16)
    cordes_toit(m, CHEF_HAUT, 8)
    # lanterneau de bois clos, toit, crins et corne
    m.anneau("Wood", (0, 0, 23.45), 2.9, .34, 20, 5)
    m.tour("WoodB", [(2.7, 23.3), (2.5, 24.7)], 8)
    for i in range(8):
        a = i * 45 + 22.5
        losange(m, "Glow", 2.62, a, 24.0, 1.0, .9, ep=.1)
        m.poutre("Wood", P(2.75, a + 22.5, 23.3), P(2.55, a + 22.5, 24.8), .26)
    m.tour("Peint", [(3.3, 24.6), (1.6, 25.5), (.4, 25.9), (.02, 26.0)], 8)
    m.cyl("Wood", (0, 0, 25.6), (0, 0, 26.3), .2, n=6)
    m.tour("Or", [(.2, 25.9), (.5, 26.2), (.05, 26.5)], 8)
    for i in range(14):
        a = i * 360 / 14
        m.tube("Crin", [P(.15, a, 26.1), P(.9, a, 25.6), P(1.05, a, 24.7 - .3 * (i % 3))], .1, 3)
    for s in (-1, 1):
        m.tube("Os", [(s * .2, 0, 26.2), (s * 1.1, 0, 26.45), (s * 1.7, 0, 26.9), (s * 1.75, 0, 27.05)], .17, 6)
    # plancher de voyage
    k = 36 if not m.lod else 14
    m.tour("Sol", [(R + .25, SOL - .45), (R + .35, SOL - .05), (R + .1, SOL)], k)
    m.tour("Wood", [(R - .6, -3), (R - .6, SOL - .4)], k)
    for i in range(k):
        a = i * 360 / k
        m.poutre("Wood", P(R + .05, a, -3.0), P(R + .1, a, SOL - .35), TAU * R / k * .8, .35, haut=(math.cos(math.radians(a)), math.sin(math.radians(a)), 0))
    m.col_disque(R + .2, -3, SOL)
    col_mur_rond(m, R, SOL, zw, demi, n=24)
    col_toit_rond(m, CHEF_BAS, n=12), col_toit_rond(m, CHEF_HAUT, n=10)
    for i in range(10):
        m.col(P(8.5, i * 36, 19.2), (5.6, .7, 2.0), i * 36 + 90)
    # haubans, porche à deux mâts d'honneur
    for i in range(12):
        a = -90 + 30 * i + 15
        x, yy, _ = P(R + 2.0, a, 0)
        corde(m, P(R + 1.0, a, zw - .8), (x, yy, .5), .11), piquet(m, x, yy, a)
    huisserie(m, y, w, SOL, h, prof=1.1)
    auvent_seuil(m, y, w, SOL + h + 1.6, 2.2)
    for s in (-1, 1):
        x = s * (w / 2 + 2.2)
        m.cyl("Wood", (x, -18.9, -1), (x, -18.9, 15.6), .34, .24, 8)
        m.tour("Or", [(.2, 15.5), (.55, 15.9), (.05, 16.5)], 8, x, -18.9)
        for i in range(12):
            a = i * 30
            m.tube("Crin", [(x + .3 * math.cos(math.radians(a)), -18.9 + .3 * math.sin(math.radians(a)), 15.4), (x + .8 * math.cos(math.radians(a)), -18.9 + .8 * math.sin(math.radians(a)), 14.8), (x + .9 * math.cos(math.radians(a)), -18.9 + .9 * math.sin(math.radians(a)), 13.4)], .09, 3)
        grille(m, "Bande", lambda u, v: (x + s * (.3 + 2.0 * u), -18.9 + .25 * math.sin(u * 5), 7.0 + v * 5.6 + (1 - v) * u * .8), 4, 2, .14)
        m.col((x, -18.9, 7), (.7, .7, 16))
    m.bc("Brique", 0, y - 1.3, SOL + .06, 6.8, 2.0, .1)
    m.col_rampe((0, -20.0, 0), (0, y, SOL), 7.4, .5)
    m.point("enseigne", 0, -20, 14), m.point("fumee", 0, 0, 27.2), m.point("garde_porte", 5.5, -20, 0)


# ================================================================================================ 4. yourte double
@modele("selvent_yourte_double", "maison", "Deux yourtes reliées par un couloir voûté de tapis ; porte unique au bout du couloir.",
        portes=[("porte", 0, -11.2, SOL, 6.2, 9.2, "bois", "Peint")])
def double(m):
    for s, f, fr, c in ((-1, "Feutre", "chevrons", "Brique"), (1, "FeutreB", "creneaux", "Indigo")):
        yourte(m, 10.0 if s < 0 else 9.4, 10.6, 17.6 if s < 0 else 16.2, 1.8, cx=s * (13.6 if s < 0 else 14.0), porte=None, feutre=f,
               frise=fr, frise_cle=c, frange=("Ocre", "Brun"), pieces=6, haubans=False, cordes=10)
        for i in range(5):
            a = (180 if s < 0 else 0) + (i - 2) * 38
            cx = s * (13.6 if s < 0 else 14.0)
            R = 10.0 if s < 0 else 9.4
            x, y, _ = P(R + 1.6, a, 0, cx)
            x = max(-23.9, min(23.9, x))
            corde(m, P(R + .95, a, 10.0, cx), (x, y, .5), .09), piquet(m, x, y, a)
        # hublot de feutre relevé en façade
        cx, R = s * (13.6 if s < 0 else 14.0), 10.0 if s < 0 else 9.4
        plaque_courbe(m, "Laine", R + .6, -96, -84, 2.6, 4.6, .1, cx)
        m.tube("Peint", [P(R + .72, a, z, cx) for a, z in ((-96, 2.5), (-96, 4.7), (-84, 4.7), (-84, 2.5), (-96, 2.5))], .14, 4)
        grille(m, "Bande", lambda u, v: P(R + .8 + 1.0 * (1 - v), -97 + 14 * u, 4.6 + .9 * v, cx), 3, 1, .16)
    # couloir : parois, voûte, façade
    W, H, y0, y1 = 4.3, 10.6, -11.0, 3.0
    for s in (-1, 1):
        grille(m, "Feutre", lambda u, v: (s * W, lerp(y0, y1, u if s > 0 else 1 - u), lerp(SOL - .1, H, v)), 6, 1, .4)
        for k, c in enumerate(("Brique", "Indigo", "Ocre")):
            yy = y0 + .6 + k * 2.4
            m.bc(c, s * (W + .28), yy + 1.0, 4.4, .14, 2.0, 5.0), m.bc("Ecru", s * (W + .38), yy + 1.0, 4.4, .1, 1.2, 3.6), m.bc(c, s * (W + .46), yy + 1.0, 4.4, .08, .6, 2.2)
        m.col((s * W, (y0 + y1) / 2, (SOL + H) / 2), (.6, y1 - y0, H - SOL))
    m.poutre("Wood", (-W - .5, y0 + 7.6, 7.2), (-W - .5, y0 + .2, 7.2), .24), m.poutre("Wood", (W + .5, y0 + .2, 7.2), (W + .5, y0 + 7.6, 7.2), .24)

    def voute(u, y, e=0.0):
        a = math.pi * (1 - u)
        return ((W + .35 + e) * math.cos(a), y, H - .2 + (2.6 + e) * math.sin(a))
    for i, c in enumerate(("Brique", "Ocre", "Indigo", "Ecru", "Brique", "Vert")):
        ya, yb = y0 - .7 + i * (y1 - y0 + .7) / 6, y0 - .7 + (i + 1) * (y1 - y0 + .7) / 6
        grille(m, c, lambda u, v: voute(u, lerp(ya, yb, v), .06 * (i % 2)), 10, 1, .3)
        m.tube("Wood", [voute(u / 10, ya, .22) for u in range(11)], .2, 4)
    m.col((0, (y0 + y1) / 2, H + 1.0), (2 * W + .6, y1 - y0, 1.2))
    # pignon avant : feutre autour de la porte
    for s in (-1, 1):
        m.bx("Feutre", s * 3.9 - .35 if s > 0 else -4.25, y0 - .05, SOL, .7 if s > 0 else .7, .4, H - SOL)
    grille(m, "Feutre", lambda u, v: (lerp(-W - .2, W + .2, u), y0 + .15, lerp(SOL + 9.6, H - .2 + 2.6 * math.sin(math.pi * u), v)), 10, 1, .35)
    for k, c in ((1.0, "Bande"), (.55, "Ecru")):
        m.toile(c, [(0, y0 - .2 - (1 - k) * .2, 11.5 - .9 * k), (1.8 * k, y0 - .2 - (1 - k) * .2, 11.5), (0, y0 - .2 - (1 - k) * .2, 11.5 + .9 * k), (-1.8 * k, y0 - .2 - (1 - k) * .2, 11.5)], [(0, 1, 2, 3)], .14)
    huisserie(m, -11.2, 6.2, SOL, 9.2, prof=.8)
    m.bc("Sol", 0, -4.0, SOL - .2, 2 * W, 14.0, .4), m.bc("Wood", 0, -4.0, -1.6, 2 * W - .4, 13.6, 2.8)
    m.col((0, -4.2, -1.35), (2 * W, 13.6, 3.3))
    for i in range(3):
        m.bc(("Brique", "Indigo", "Ocre")[i], 0, -12.0 - i * .8, SOL - .08 - i * .08, 6.6 - i * .6, .75, .12)
    m.col_rampe((0, -14.0, 0), (0, -11.0, SOL), 6.6, .5)
    for s in (-1, 1):
        x = s * 5.6
        m.cyl("Wood", (x, -12.6, -1), (x, -12.6, 9.0), .26, .2, 7)
        m.tour("Cuivre", [(.15, 8.9), (.5, 9.2), (.3, 9.5), (.02, 9.55)], 8, x, -12.6)
        corde(m, (x, -12.6, 8.8), (s * 4.3, y0, 10.4), .07, .4)
        for i in range(5):
            gland(m, (x - s * i * .25, -12.6 + i * .3, 8.6 + i * .28), 1.4, ("Ecru", "Bleu", "Ocre")[i % 3], .14)
        m.col((x, -12.6, 4.5), (.6, .6, 9.0))
    m.point("fumee", -13.6, 0, 19.2), m.point("fumee2", 14, 0, 17.8), m.point("habitant", -7, -13, 0)


# ================================================================================================ 5. tente noire
@modele("selvent_tente_noire", "maison", "Tente basse de laine noire sur sept perches, bandes tissées, claie de roseaux sous un pan relevé ; porte de feutre.",
        portes=[("porte", 0, -8.4, SOL, 6.4, 9.2, "feutre", "LaineB")])
def noire(m):
    xs = [-15, -10, -5, 0, 5, 10, 15]
    hf, hb = 10.6, 7.2

    def pic(x):
        return .5 + .5 * math.cos(TAU * (x + 15) / 10) if abs(x) <= 15 else 0

    def faite(x):
        return 12.2 + 2.3 * pic(x) - max(0, abs(x) - 15) * 1.5

    def avant(x):
        return hf + .35 * pic(x) if abs(x) < 8 else hf - (abs(x) - 8) * .22

    def toit(x, t):                                          # t : 0 bord avant, .5 faîte, 1 bord arrière
        if t <= .5:
            k = t * 2
            y, z = lerp(-9.4, .4, k), lerp(avant(x), faite(x), k) - .7 * math.sin(math.pi * k) * (1 - .5 * pic(x))
        else:
            k = (t - .5) * 2
            y, z = lerp(.4, 9.6, k), lerp(faite(x), hb + .3 * pic(x), k) - .8 * math.sin(math.pi * k) * (1 - .5 * pic(x))
        return (x * (1 + .03 * math.sin(math.pi * t)), y, z)
    nx = {0: 36, 1: 18, 2: 8}[m.lod]
    grille(m, "Laine", lambda u, v: toit(-17.8 + 35.6 * u, v), nx, 8, .34)
    for t, c, lg in ((.2, "Bande", .055), (.5, "LaineB", .07), (.8, "Bande", .055)):
        grille(m, c, lambda u, v: tuple(Vector(toit(-17.85 + 35.7 * u, t - lg / 2 + lg * v)) + Vector((0, 0, .26))), nx, 1, .12)
    for x in (-12.5, -2.5, 7.5):
        grille(m, "LaineB", lambda u, v: tuple(Vector(toit(x + u * 1.2, v)) + Vector((0, 0, .24))), 1, 10, .1)
    # perches, pommeaux
    for i, x in enumerate(xs):
        z = faite(x)
        m.cyl("WoodB", (x, .4, -1), (x, .4, z + .5), .28, .2, 7)
        m.tour("Wood", [(.16, z + .2), (.42, z + .45), (.05, z + .5)], 8, x, .4)
    # parois : fond, pignons, façade avec porte
    grille(m, "Laine", lambda u, v: (lerp(17.4, -17.4, u), 9.1 + .3 * math.sin(u * 23) * math.sin(math.pi * v), lerp(-.3, hb + .3 * pic(lerp(17.4, -17.4, u)) - .1, v)), nx, 2, .4)
    for s in (-1, 1):
        x = s * 17.2

        def pignon(u, v, s=s):
            t = lerp(.03, .97, u if s > 0 else 1 - u)
            p = toit(x, t)
            return (x, p[1], lerp(-.3, p[2] - .1, v))
        grille(m, "LaineB", pignon, 8, 2, .4)
        # façade : pan de droite et de gauche
        xa, xb = (3.9, 17.2) if s > 0 else (-17.2, -3.9)
        grille(m, "Laine", lambda u, v: (lerp(xa, xb, u), -8.4 - .35 * math.sin(u * 3 * math.pi) ** 2 * math.sin(math.pi * v) if not m.lod else -8.4, lerp(-.3, avant(lerp(xa, xb, u)) + .15, v)), 6, 2, .4)
        m.bc("Bande", (xa + xb) / 2, -8.9, 3.0, abs(xb - xa) - .6, .18, 1.3)
        for k in range(8 if not m.lod else 0):
            xx = xa + .9 + k * (abs(xb - xa) - 1.8) / 7
            m.toile("Ecru", [(xx, -9.05, 2.5), (xx + .55, -9.05, 3.0), (xx, -9.05, 3.5), (xx - .55, -9.05, 3.0)], [(0, 1, 2, 3)], .1)
        m.col(((xa + xb) / 2, -8.4, 5), (abs(xb - xa), .7, 10)), m.col((x, .4, 4.6), (.7, 18, 9.2))
    grille(m, "Laine", lambda u, v: (lerp(-4.0, 4.0, u), -8.4, lerp(SOL + 9.3, avant(0) + .2, v)), 4, 1, .4)
    # pan relevé à droite : auvent sur deux perches, claie de roseaux dessous
    grille(m, "LaineB", lambda u, v: (lerp(5.6, 15.6, u), lerp(-11.8, -8.8, v), lerp(8.4, avant(lerp(5.6, 15.6, u)) - .7, v) - .4 * math.sin(math.pi * u) * (1 - v)), 8, 2, .24)
    for x in (5.8, 15.4):
        m.cyl("WoodB", (x, -11.7, -1), (x, -11.7, 8.8), .2, .16, 6)
        corde(m, (x, -11.7, 8.6), (x + 1.2, -12.0, .4), .08), piquet(m, x + 1.2, -12.0, 0)
    for k in range(30 if not m.lod else 8):
        x = 6.0 + k * 9.2 / (29 if not m.lod else 7)
        m.cyl("Paille", (x, -9.05, 3.9), (x, -9.1, 7.8 + .15 * (k % 2)), .13 if not m.lod else .5, n=5)
    for x in (5.95, 15.25):
        m.cyl("WoodB", (x, -9.15, -.5), (x, -9.15, 8.1), .2, n=6)
    for z in (4.6, 6.0, 7.3):
        m.tube("Corde", [(5.9, -9.2, z), (15.3, -9.2, z)], .1, 4)
    # sous l'auvent : sacs, baratte, métier à tisser couché
    for x, z, c in ((14.2, 0, "Brun"), (14.0, 1.2, "Ecru"), (12.4, 0, "Brique")):
        m.biseau(c, (x, -10.2, z + .65), (1.9, 1.3, 1.3), .45, m.u(-12, 12))
    baratte(m, 7.2, -10.6, 0)
    for y in (-11.2, -9.8):
        m.poutre("Wood", (-15, y, .5), (-7, y, .5), .24)
    for i in range(14):
        m.bc(("Brique", "Ecru", "Indigo", "Ecru")[i % 4], -12.8 + i * .28, -10.5, .72, .24, 1.3, .08)
    for x in (-15, -13, -9, -7):
        m.bx("Wood", x - .15, -11.3, -.5, .3, 1.6, 1.05)
    # haubans
    for x in (-15, -5, 5, 15):
        if x < 0:
            corde(m, toit(x, .02), (x * 1.05, -11.9, .4), .1), piquet(m, x * 1.05, -11.9, -90)
        corde(m, toit(x, .98), (x * 1.05, 11.8, .4), .1), piquet(m, x * 1.05, 11.8, 90)
    for s in (-1, 1):
        for t in (.02, .5, .98):
            corde(m, toit(s * 17.8, t), (s * 19.8, toit(s * 17.8, t)[1] * 1.15, .4), .1), piquet(m, s * 19.8, toit(s * 17.8, t)[1] * 1.15, 90 - s * 90)
    huisserie(m, -8.55, 6.4, SOL, 9.2, "WoodB", "Peaux", .7)
    for s in (-1, 1):
        for i in range(3):
            gland(m, (s * 4.35, -9.1, SOL + 8.6 - i * .12), 2.2 + i * .5, ("Brique", "Ecru", "Ocre")[i], .12)
    m.bc("Sol", 0, .4, SOL - .15, 34.0, 17.4, .3), m.bc("Wood", 0, .4, -1.6, 33.6, 17.0, 2.8)
    m.col((0, .4, -1.35), (34, 17.4, 3.3)), m.col((0, 9.1, 3.6), (35, .7, 7.2))
    m.col_rampe((-17, -9.4, 11.0), (-17, .4, 12.6), 1.0, .5)
    for x in (-10, 0, 10):
        m.col_rampe((x, -9.4, 10.6), (x, .4, 13.0), 10, .6), m.col_rampe((x, 9.6, 7.4), (x, .4, 13.0), 10, .6)
    m.col_rampe((0, -11.6, 0), (0, -8.6, SOL), 6.4, .5)
    m.bc("Brique", 0, -9.8, SOL - .18, 5.8, 2.2, .1)
    m.point("fumee", 8, 2, 14), m.point("habitant", -6, -11.6, 0)


# ================================================================================================ chariots
def roue(m, x, y, r, e=.7, n=12, k=20, jante="WoodB", rais="Peint"):
    """Roue pleine de rayons dans le plan XZ, jante ferrée."""
    k = {0: k, 1: 12, 2: 8}[m.lod]
    for r0, r1, c, ep in ((r - .7, r - .18, jante, e), (r - .2, r, "Trim", e * 1.06)):
        with m.a(x, y, r, 0):
            m.tour(c, [(r0, -ep / 2), (r1, -ep / 2), (r1, ep / 2), (r0, ep / 2), (r0, -ep / 2)], k, m=Matrix.Rotation(math.pi / 2, 4, "X"))
    if m.lod < 2:
        for i in range(n):
            a = TAU * i / n + .2
            m.poutre(rais, (x, y, r), (x + (r - .55) * math.cos(a), y, r + (r - .55) * math.sin(a)), .3, fin=1.25)
    m.cyl("Wood", (x, y - e * .9, r), (x, y + e * .9, r), r * .22, n=10)
    m.cyl("PeintO", (x, y - e * 1.05, r), (x, y + e * 1.05, r), r * .1, n=8)
    if m.lod == 2:
        m.cyl(jante, (x, y - .2, r), (x, y + .2, r), r - .5, n=8)


def volet_peint(m, x, y, z, w, h, cle, cle2="PeintE"):
    m.biseau(cle, (x, y, z + h / 2), (w, .25, h), .06)
    for k in (.14, .86):
        m.bc("Wood", x, y - .15, z + h * k, w * .94, .1, .26)
    m.toile(cle2, [(x, y - .2, z + h * .28), (x + w * .34, y - .2, z + h / 2), (x, y - .2, z + h * .72), (x - w * .34, y - .2, z + h / 2)], [(0, 1, 2, 3)], .08)


def escalier_bois(m, y0, y1, z, w=6.6, x=0.0):
    """Marchepied droit du sol (y0) au plancher (y1, hauteur z)."""
    n = max(3, round(z / .75))
    for i in range(n):
        yy, zz = lerp(y0, y1, (i + .5) / n), z * (i + 1) / n
        m.biseau("WoodB", (x, yy, zz - .15), (w, (y1 - y0) / n + .25, .3), .07)
    for s in (-1, 1):
        m.poutre("Wood", (x + s * (w / 2 + .15), y0, -.1), (x + s * (w / 2 + .15), y1, z - .2), .35, .8)
        m.poutre("Wood", (x + s * (w / 2 + .15), y0 + .3, -.5), (x + s * (w / 2 + .15), y0 + .3, 3.4), .3)
        m.poutre("Wood", (x + s * (w / 2 + .15), y1, z), (x + s * (w / 2 + .15), y1, z + 3.4), .3)
        corde(m, (x + s * (w / 2 + .15), y0 + .3, 3.2), (x + s * (w / 2 + .15), y1, z + 3.2), .12, .25)
    m.col_rampe((x, y0 - (y1 - y0) / n / 2, 0), (x, y1, z), w, .6)


@modele("selvent_chariot_maison", "maison", "Maison sur quatre roues : caisse peinte, voûte de feutre sur cerceaux, volets peints, marchepied, coffres de toit.",
        portes=[("porte", 0, -2.75, 4.4, 6.0, 9.2, "bois", "PeintB")],
        habillages=[dict(nom="ocre", couleurs=dict(Bande=[198, 134, 62])), dict(nom="bleu", couleurs=dict(Bande=[62, 100, 136])), dict(nom="vert", couleurs=dict(Bande=[82, 122, 96])),
                    dict(nom="prune", couleurs=dict(Bande=[124, 78, 104])), dict(nom="brique", couleurs=dict(Bande=[164, 84, 58]))])
def chariot_maison(m):
    X, ya, yb, zf, zh = 12.0, -2.5, 8.0, 4.4, 14.6
    yc = (ya + yb) / 2
    for s in (-1, 1):
        for y in (ya - 1.0, yb + .7):
            roue(m, s * 8.4, y, 4.2)
        m.cyl("Trim", (s * 8.4, ya - 1.6, 4.2), (s * 8.4, yb + 1.4, 4.2), .26, n=8)
        m.col((s * 8.4, ya - 1.0, 4.2), (7.4, .9, 8.2)), m.col((s * 8.4, yb + .7, 4.2), (7.4, .9, 8.2))
    for y in (ya + .7, yb - .7):
        m.biseau("Wood", (0, y, zf - .75), (2 * X + 1.0, .9, 1.0), .15)
    for i in range(18 if not m.lod else 3):
        n = 18 if not m.lod else 3
        m.bc("Sol", -X + (i + .5) * 2 * X / n, yc, zf - .22, 2 * X / n - .06, yb - ya + .3, .44)
    m.col((0, yc, zf - .35), (2 * X, yb - ya + .3, .7))
    # caisse de planches : arrière, pignons, façade percée de la porte
    n = 20 if not m.lod else 4
    for i in range(n):
        x = -X + (i + .5) * 2 * X / n
        m.bc("WoodB", x, yb - .15, (zf + zh) / 2, 2 * X / n - .07, .3 + .04 * (i % 2), zh - zf)
        if abs(x) > 3.6:
            m.bc("WoodB", x, ya + .15, (zf + zh) / 2, 2 * X / n - .07, .3 + .04 * (i % 2), zh - zf)
    for s in (-1, 1):
        m.bc("WoodB", s * (3.6 + (X - 3.6) / 2), ya + .28, (zf + zh) / 2, X - 3.7, .12, zh - zf)
        for j in range(9):
            y = ya + (j + .5) * (yb - ya) / 9
            m.bc("WoodB", s * (X - .15), y, (zf + zh) / 2, .3 + .04 * (j % 2), (yb - ya) / 9 - .07, zh - zf)
        for y in (ya, yb):
            m.biseau("Peint", (s * X, y, (zf + zh) / 2), (.8, .8, zh - zf + .4), .14)
    m.bc("WoodB", 0, ya + .25, zh - .4, 7.3, .3, .9)
    for y, s in ((ya - .02, -1), (yb + .02, 1)):
        for xa, xb in ((-X, -3.9), (3.9, X)):
            m.bc("Bande", (xa + xb) / 2, y + s * .1, zf + .9, xb - xa - .3, .16, 1.3)
            for k in range(6 if not m.lod else 0):
                x = xa + (k + .5) * (xb - xa) / 6
                m.toile("PeintE", [(x, y + s * .24, zf + .4), (x + .55, y + s * .24, zf + .9), (x, y + s * .24, zf + 1.4), (x - .55, y + s * .24, zf + .9)], [(0, 1, 2, 3)], .08)
        if s > 0:
            m.bc("Peint", 0, y + s * .12, zh - .1, 2 * X + .6, .3, .55)
        else:
            for q in (-1, 1):
                m.bc("Peint", q * 8.0, y + s * .12, zh - .1, 8.4, .3, .55)
    # fenêtres et volets peints
    for x in (-7.8, 7.8):
        m.bc("Glass", x, ya - .05, 10.0, 2.6, .16, 3.0)
        for k in (-1.4, 0, 1.4):
            m.bc("Wood", x + k, ya - .18, 10.0, .22, .2, 3.2)
        for z in (8.5, 10.0, 11.5):
            m.bc("Wood", x, ya - .2, z, 3.0, .24, .22)
        for s in (-1, 1):
            volet_peint(m, x + s * 2.25, ya - .25, 8.4, 1.4, 3.2, "PeintB")
        grille(m, "Bande", lambda u, v: (x - 2.0 + 4.0 * u, ya - .2 - 1.3 * (1 - v), 11.9 + .9 * v - .15 * math.sin(math.pi * u)), 4, 1, .16)
        m.bc("Wood", x, ya - .6, 8.1, 3.4, .9, .35), m.tour("Cuivre", [(.25, 0), (.45, .7), (.3, .7)], 8, x - .9, ya - .6, 8.25), m.touffe("Foliage", (x - .9, ya - .6, 8.9), .55, 8, .5)
    # voûte de feutre
    R, zv = (yb - ya) / 2 + .9, zh - .2

    def arc(u, x, e=0.0):
        a = math.pi * (1 - u)
        return (x, yc + (R + e) * math.cos(a), zv + (7.6 + e) * max(0, math.sin(a)) ** .85)
    nu = {0: 20, 1: 12, 2: 8}[m.lod]
    grille(m, "Feutre", lambda u, v: arc(u, lerp(-X - 1.4, X + 1.4, v), -.18 * math.sin(math.pi * v * 5) ** 2 if not m.lod else 0), nu, 1 if m.lod else 20, .4)
    for x in (-X - 1.4, -X * .6, -X * .2, X * .2, X * .6, X + 1.4):
        m.tube("Wood", [arc(i / 14, x, .24) for i in range(15)], .24, 5)
    for x in (-X * .4, X * .4):
        grille(m, "Bande", lambda u, v: arc(u, x - .9 + 1.8 * v, .14), nu, 1, .14)
        for i in range(7 if not m.lod else 0):
            p = arc((i + .5) / 7, x, .3)
            m.pierre("Ecru", p, (.7, .7, .35), 45, .02)
    for s in (-1, 1):                                        # pignons de feutre et lucarne
        x = s * (X - .1)
        grille(m, "FeutreB", lambda u, v: (x, arc(u if s > 0 else 1 - u, x)[1], lerp(zh - .5, arc(u, x)[2] - .05, v)), nu, 1, .35)
        for k, c in ((1.0, "Peint"), (.72, "Glass")):
            m.cyl(c, (x + s * (.2 + (1 - k) * .3), yc, 17.6), (x + s * (.45 + (1 - k) * .3), yc, 17.6), 1.6 * k, n=10)
        m.bc("Wood", x + s * .65, yc, 17.6, .15, .2, 2.4), m.bc("Wood", x + s * .65, yc, 17.6, .15, 2.4, .2)
    for i in range(0 if m.lod else 2):
        y = yc + (-1 if i else 1) * (R - .1)
        corde(m, (-X - 1.4, y, zv + 1.0), (X + 1.4, y, zv + 1.0), .1, .3)
    franges_y = ya - .95
    for i in range(0 if m.lod else 30):
        gland(m, (-X - 1.2 + i * (2 * X + 2.4) / 29, franges_y, zv + .05), .6 + .2 * (i % 2), ("Ocre", "Bleu")[i % 2], .14)
    # tuyau, coffre et rouleaux de toit
    m.cyl("Trim", (5.4, yc, 21.0), (5.4, yc, 23.6), .4, n=8), m.tour("Trim", [(.75, 23.4), (.05, 24.0)], 8, 5.4, yc)
    for k, c in enumerate(("Brique", "Indigo", "Ecru")):
        m.cyl(c, (-8.0 + k * .3, yc - 1.4 + k * 1.3, 21.9 + .9 * (k == 1)), (-2.5 + k * .3, yc - 1.4 + k * 1.3, 21.9 + .9 * (k == 1)), .65, n=9)
        for x in (-6.8, -3.6):
            m.anneau("Corde", (x + k * .3, yc - 1.4 + k * 1.3, 21.9 + .9 * (k == 1)), .7, .08, 9, 3, "X")
    # timon, joug, marchepied, coffres sous caisse, seau
    for s in (-1, 1):
        m.poutre("Wood", (X, yc + s * 2.2, zf - 1), (14.6, yc + s * .2, 2.2), .5)
    m.poutre("Wood", (14.6, yc - 2.4, 2.2), (14.6, yc + 2.4, 2.2), .45), m.poutre("Wood", (14.6, yc, 2.4), (14.6, yc, -.6), .35)
    huisserie(m, ya - .05, 6.0, zf, 9.2, prof=.6)
    escalier_bois(m, -9.0, ya - .2, zf, 6.0)
    m.coffre(0, yb - 2.0, 1.2, 180, (5.0, 2.2, 1.6))
    for x in (-1.9, 1.9):
        corde(m, (x, yb - 2.0, 3.0), (x, yb - 2.0, zf - .4), .08, cle="Trim")
    m.seau(-4.6, ya - 1.6, 2.0), corde(m, (-4.6, ya - 1.6, 3.6), (-4.6, ya - .2, zf - .2), .06)
    outre(m, -X - .7, yc + 2.2, 8.4, 14.8), outre(m, -X - .7, yc + .6, 7.8, 14.8)
    for s in (-1, 1):
        m.col((s * (3.6 + (X - 3.6) / 2), ya + .15, (zf + zh) / 2), (X - 3.6, .5, zh - zf))
        m.col((s * (X - .15), yc, (zf + zh) / 2), (.5, yb - ya, zh - zf))
    m.col((0, yb - .15, (zf + zh) / 2), (2 * X, .5, zh - zf))
    m.col((0, yc, 18.5), (2 * X + 2.8, R * 1.5, 4.0)), m.col((0, yc, 15.6), (2 * X + 2.8, 2 * R, 1.8))
    m.point("fumee", 5.4, yc, 24.4), m.point("habitant", -5, -8, 0)


@modele("selvent_chariot_yourte", "maison", "Yourte entière sur un plateau à six roues : elle voyage montée. Marchepied, ballots et jarres sur le plateau.",
        portes=[("porte", 0, 4 - 9.8 * math.cos(math.asin(3.75 / 9.8)) - .1, 6.2, 6.0, 9.0, "bois", "Peint")],
        habillages=[dict(nom="ocre", couleurs=dict(Bande=[198, 134, 62])), dict(nom="bleu", couleurs=dict(Bande=[62, 100, 136])), dict(nom="vert", couleurs=dict(Bande=[82, 122, 96]))])
def chariot_yourte(m):
    X, ya, yb, zf = 16.2, -6.6, 14.0, 6.2
    yc = (ya + yb) / 2
    for x in (-11.4, 0, 11.4):
        for y in (ya - .5, yb + .3):
            roue(m, x, y, 3.7, .8)
            m.col((x, y, 3.7), (6.6, .9, 7.2))
        m.cyl("Trim", (x, ya - 1.2, 3.7), (x, yb + 1.0, 3.7), .3, n=8)
        m.biseau("Wood", (x, yc, 4.2), (1.1, yb - ya - 1.6, .9), .14)
    for y in (ya + 1.0, yc, yb - 1.0):
        m.biseau("Wood", (0, y, zf - 1.1), (2 * X, 1.0, 1.1), .16)
    n = 26 if not m.lod else 4
    for i in range(n):
        m.bc("Sol", -X + (i + .5) * 2 * X / n, yc, zf - .3, 2 * X / n - .07, yb - ya + .2 * (i % 2), .55)
    m.col((0, yc, zf - .4), (2 * X, yb - ya, .8))
    for y in (ya, yb):
        m.biseau("Peint", (0, y, zf - .55), (2 * X + .4, .5, .8), .1)
        for i in range(16 if not m.lod else 0):
            x = -X + 1 + i * (2 * X - 2) / 15
            s = -1 if y == ya else 1
            m.toile("PeintE", [(x, y + s * .3, zf - .9), (x + .5, y + s * .3, zf - .55), (x, y + s * .3, zf - .2), (x - .5, y + s * .3, zf - .55)], [(0, 1, 2, 3)], .08)
    _, y, _ = yourte(m, 9.8, zf + 10.4, 25.4, 1.9, cy=4.0, z0=zf, porte=(6.0, 9.0), frise="creneaux", frise_cle="Brique", frange=("Ocre",), pieces=6,
                     haubans=False, plancher=False, cordes=10)
    for i in range(10):                                     # sangles qui brident la yourte au plateau
        a = -90 + 36 * i + 18
        x, yy, _ = P(12.0, a, 0, 0, 4.0)
        x, yy = max(-X + .3, min(X - .3, x)), max(ya + .2, min(yb - .2, yy))
        corde(m, P(10.7, a, zf + 9.8, 0, 4.0), (x, yy, zf), .12, cle="Cuir")
        m.bc("Trim", x, yy, zf + .2, .5, .5, .4)
    escalier_bois(m, -15.0, ya, zf, 6.0)
    for s in (-1, 1):                                        # garde-corps avant, ballots, jarres
        for x in (4.6, 10.2, 15.8):
            m.bx("Wood", s * x - .2, ya + .1, zf, .4, .4, 3.2)
        for z in (1.7, 3.0):
            m.poutre("WoodB", (s * 4.4, ya + .3, zf + z), (s * 16.0, ya + .3, zf + z), .28)
        m.col((s * 10.2, ya + .3, zf + 1.6), (11.6, .4, 3.2)), m.col((s * (X - .2), yc, zf + 1.6), (.4, yb - ya, 3.2))
        for k in range(4):
            m.bx("Wood", s * (X - .2) - .2, ya + .1 + k * (yb - ya - .6) / 3, zf, .4, .4, 3.0)
        m.poutre("WoodB", (s * (X - .2), ya, zf + 2.9), (s * (X - .2), yb, zf + 2.9), .28)
    for k, (x, y_, c) in enumerate(((13.2, 9, "Brun"), (13.4, 6.6, "Ecru"), (13.0, 11.6, "Brique"), (-13.4, -3.6, "Ecru"))):
        m.biseau(c, (x, y_, zf + .9), (3.0, 2.0, 1.8), .6, m.u(-14, 14))
        m.anneau("Corde", (x, y_, zf + .9), 1.3, .09, 10, 3, "X")
        m.col((x, y_, zf + .9), (3.0, 2.0, 1.8))
    for x, y_ in ((-13.6, 9.5), (-12.4, 11.6), (-13.8, 6.8)):
        m.tour("Cuivre", [(.4, 0), (1.0, .9), (.9, 2.0), (.45, 2.6), (.55, 2.9), (.05, 2.95)], 10, x, y_, zf)
        m.col((x, y_, zf + 1.4), (1.9, 1.9, 2.8))
    for i in range(5):
        m.cyl("Peaux" if i % 2 else "Feutre", (-15.2, -.6 + (i % 3) * 1.2, zf + .65 + 1.0 * (i // 3)), (-10.6, -.6 + (i % 3) * 1.2, zf + .65 + 1.0 * (i // 3)), .62, n=9)
    for s in (-1, 1):
        m.poutre("Wood", (X - .5, yc + s * 2.0, zf - 1.3), (16.9, yc + s * .3, 2.0), .55)
    m.poutre("Wood", (16.9, yc - 2.6, 2.0), (16.9, yc + 2.6, 2.0), .45), m.poutre("Wood", (16.9, yc, 2.2), (16.9, yc, -.6), .35)
    m.seau(8.0, ya - 1.7, 1.2), corde(m, (8.0, ya - 1.7, 2.8), (8.0, ya - .2, zf - .5), .07)
    m.point("fumee", 0, 4, 28.2), m.point("habitant", -5, -14, 0)


# ================================================================================================ export
def arr(v, n=2):
    return [round(float(x), n) for x in v]


def boites_json(m):
    return [dict(centre=arr(c), taille=arr(s), rot_z=round(math.degrees(rz), 2), pente=round(math.degrees(p), 2)) for c, s, rz, p in m.collisions]


def ecrire(nom, fn, teint, suffixe="", lod=0, plafond=None, couleurs=None, prof=3.0):
    return B.exporter(nom, fn, teint, os.path.join(SORTIE, nom + suffixe + ".glb"), lod, plafond, couleurs, prof=prof)


def fiche(nom, m, tri, bo):
    mn, mx = bo
    return dict(fichier=nom + ".glb", triangles=dict(total=sum(tri.values()), **tri), taille=arr([mx[i] - mn[i] for i in range(3)]),
                emprise=dict(min=arr(mn), max=arr(mx)), couleurs_defaut={k: list(m.mailles[k][3]) for k in tri}, couleurs_moyennes={k: list(m.mailles[k][4]) for k in tri},
                matieres={k: m.mat_piece[k][0] for k in tri}, textures={k: "RF_" + m.mat_piece[k][1] for k in tri if m.mat_piece[k][1]},
                collisions=boites_json(m), points=m.points, lumieres=m.lumieres)


def produire(seuls, lot, vite=False):
    os.makedirs(SORTIE, exist_ok=True)
    anciens = {x["nom"]: x for x in O.lire_manifeste().get("modeles", [])}
    for r in MODELES:
        nom = r["nom"]
        if seuls and nom not in seuls:
            continue
        t = teintes(r["maison"])
        for cle, piece in r["plus"].get("pieces", {}).items():
            t[cle] = (t[cle][0], piece)
        m, tri, bo = ecrire(nom, r["fn"], t)
        e = dict(nom=nom, type=r["type"], lot=lot, facade="-Y", visitable=bool(r["dedans"] or r["plus"].get("ouvert")), notes=r["notes"], **fiche(nom, m, tri, bo))
        e.update({k: v for k, v in r["plus"].items() if k != "pieces"})
        tot = sum(tri.values())
        e["portes"] = []
        for i, (pn, x, y, z, w, h, style, cle) in enumerate(r["portes"]):
            double_ = style.endswith("2")
            for s, suf in (((-1, "_gauche"), (1, "_droite")) if double_ else ((-1, ""),)):
                fv = f"{nom}_porte{suf}"
                lw = w / 2 if double_ else w

                def fv_(mm, lw=lw, h=h, style=style.rstrip("2"), cle=cle, s=s):
                    if s > 0:
                        with mm.a(m=Matrix.Scale(-1, 4, (1, 0, 0))):     # miroir : le décor reste dehors
                            vantail(mm, lw - .03, h - .05, style, cle)
                    else:
                        vantail(mm, lw - .03, h - .05, style, cle)
                mv, tv, bv = ecrire(fv, fv_, teintes(True), prof=1.0)
                piv = [x + s * w / 2, y, z]
                e["portes"].append(dict(nom=pn + suf, position=arr([x, y, z]), rot_z=0, largeur=w, hauteur=h, vantail=fv + ".glb", pivot=arr(piv),
                                        sens="ouvre vers l'extérieur ; rot_z du vantail %d degrés autour du pivot pour ouvrir" % (90 if s > 0 else -90),
                                        triangles=sum(tv.values()), couleurs_defaut={k: list(mv.mailles[k][3]) for k in tv},
                                        matieres={k: mv.mat_piece[k][0] for k in tv}))
        if r["dedans"]:
            ni = nom + "_interieur"
            mi, ti, bi = ecrire(ni, r["dedans"], teintes(False))
            e["interieur"] = ni + ".glb"
            anciens[ni] = dict(nom=ni, type="interieur", lot=lot, facade="-Y", notes="Intérieur, même origine que " + nom + ".", **fiche(ni, mi, ti, bi))
            print(f"INTERIEUR {ni:30s} {sum(ti.values()):6d} tri {os.path.getsize(os.path.join(SORTIE, ni + '.glb')) // 1024} Ko {len(ti)}p {ti}", flush=True)
        e["lod"] = []
        if not vite:
            couleurs = {p: m.mailles[p][3] for p in tri}
            for lod, part in ((1, int(tot * .33)), (2, max(300, int(tot * .06)))):
                _, tl, _ = ecrire(nom, r["fn"], t, f"_LOD{lod}", lod, part, couleurs)
                e["lod"].append(dict(fichier=f"{nom}_LOD{lod}.glb", triangles=sum(tl.values())))
            if r["dedans"]:
                ni = nom + "_interieur"
                _, tl, _ = ecrire(ni, r["dedans"], teintes(False), "_LOD1", 1, int(anciens[ni]["triangles"]["total"] * .35), {p: anciens[ni]["couleurs_defaut"][p] for p in anciens[ni]["couleurs_defaut"]})
                anciens[ni]["lod"] = [dict(fichier=ni + "_LOD1.glb", triangles=sum(tl.values()))]
        anciens[nom] = e
        print(f"MODELE {nom:30s} {tot:6d} tri LOD {[x['triangles'] for x in e['lod']]} {os.path.getsize(os.path.join(SORTIE, nom + '.glb')) // 1024} Ko {e['taille']} "
              f"z={bo[0][2]:.1f}..{bo[1][2]:.1f} {len(tri)}p {tri} ouverts={m.ouverts}", flush=True)
    d = dict(version=1, domaine=DOMAINE, unite="1 unité = 1 stud, Z haut, façade vers -Y (GLB : Y haut, -Y devient +Z). z = 0 au sol ; les planchers descendent de 3 sous le sol.",
             angles="degres", rotation="rot_z tourne autour de la verticale ; pente tourne ensuite autour de l'axe X local de la boîte.",
             couleurs="Couleur vue = couleurs_defaut de la pièce x couleur de sommet (COLOR_0, sRGB direct). La pièce Glow est un Neon. La pièce Bande porte la couleur du clan (habillages).",
             modeles=list(anciens.values()))
    with open(os.path.join(SORTIE, "manifeste.json"), "w", encoding="utf-8") as f:
        json.dump(d, f, indent=1, ensure_ascii=False)


# ================================================================================================ planche
def poser(d, nom, x=0.0, y=0.0, z=0.0, rz=0.0, interieur=False, portes=True, lampes=True):
    e = d[nom]
    M = Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.radians(rz), 4, "Z")

    def glb(f, meta, T):
        avant = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=os.path.join(SORTIE, f))
        for o in [o for o in bpy.data.objects if o not in avant]:
            if o.type == "MESH":
                p = o.name.split(".")[0]
                o.data.color_attributes[0].name = "Color"
                o.data.materials.clear()
                tex = meta.get("textures", {}).get(p) or {"Fabric": "RF_tapis", "Wood": "RF_bois"}.get(meta["matieres"].get(p))
                o.data.materials.append(O.matiere_blender(p, (tuple(meta["couleurs_defaut"][p]), meta["matieres"][p], tex[3:] if tex else None), False, True))
            if not o.parent:
                o.matrix_world = T @ o.matrix_world
    glb(e["fichier"], e, M)
    L = list(e.get("lumieres", []))
    if interieur and e.get("interieur"):
        i = d[e["interieur"][:-4]]
        glb(i["fichier"], i, M)
        L += i.get("lumieres", [])
    if portes:
        for q in e.get("portes", []):
            glb(q["vantail"], q, M @ Matrix.Translation(q["pivot"]))
    if lampes:
        O.lampes([(M @ Vector(l["position"]), l) for l in L], k=.55, maxi=14)


def temoin(x, y, z=0.0, rz=0.0):
    """Personnage de 5,5 studs."""
    m = B.Modele("temoin", dict(TEINTES, _ao=0))
    with m.a(x, y, z, rz):
        for s in (-1, 1):
            m.bc("AccentB", s * .5, 0, 1.0, .9, .9, 2.0)
            m.bc("Pain", s * 1.45, 0, 3.0, .8, .8, 2.0)
        m.bc("Bleu", 0, 0, 3.0, 2.0, 1.0, 2.0), m.bc("Pain", 0, 0, 4.75, 1.3, 1.3, 1.5)
    m.finir()
    O.poser("temoin", O.vers_meshes(m))


def vue(noms, cam, cible, foc=35, gens=(), dedans=False, expo=None):
    """Une case de planche : noms = [(nom, x, y, rz)]."""
    return dict(noms=noms, cam=cam, cible=cible, foc=foc, gens=gens, dedans=dedans, expo=expo)


def planche(cases, sortie, cols=3, taille=(560, 420), ech=12):
    import numpy as np
    os.makedirs(BROUILLON, exist_ok=True)
    lw, lh = taille
    stem = os.path.splitext(sortie)[0]
    f = [os.path.join(BROUILLON, f"{stem}_{i}.png") for i in range(len(cases))]
    choix = [int(k) for k in ARGS[ARGS.index("--cases") + 1].split(",")] if "--cases" in ARGS else range(len(cases))
    for i in choix:
        c = cases[i]
        bpy.ops.wm.read_factory_settings(use_empty=True)
        d = {e["nom"]: e for e in O.lire_manifeste()["modeles"]}
        for nom, x, y, rz in c["noms"]:
            poser(d, nom, x, y, 0, rz, interieur=c["dedans"])
        for p in c["gens"]:
            temoin(*p)
        if c["dedans"]:
            O.ciel(False, .35)
            for p in (c["cam"],):
                l = bpy.data.lights.new("appoint", "AREA")
                l.energy, l.size, l.color = 500, 8, (1, .86, .68)
                o = bpy.data.objects.new("appoint", l)
                o.location = (c["cible"][0] * .4, c["cible"][1] * .4 - 2, max(8.5, c["cible"][2] + 4))
                bpy.context.scene.collection.objects.link(o)
        else:
            O.ciel(False)
        O.sol("SolVue", (170, 138, 90), t=900, z=-.02, tex="terre")
        O.rendre(f[i], c["cam"], c["cible"], c["foc"], (lw, lh), ech, expo=c["expo"] if c["expo"] is not None else (1.0 if c["dedans"] else 0.0))
    if "--cases" in ARGS and "--assembler" not in ARGS:
        return
    if not all(os.path.exists(q) for q in f):
        return
    rows = math.ceil(len(f) / cols)
    out = np.ones((rows * lh, cols * lw, 4), np.float32)
    for i, q in enumerate(f):
        im = bpy.data.images.load(q)
        a = np.empty(lw * lh * 4, np.float32)
        im.pixels.foreach_get(a)
        r, c = i // cols, i % cols
        out[(rows - 1 - r) * lh:(rows - r) * lh, c * lw:(c + 1) * lw] = a.reshape(lh, lw, 4)
    img = bpy.data.images.new("planche", cols * lw, rows * lh, alpha=True)
    img.pixels.foreach_set(out.ravel())
    img.filepath_raw, img.file_format = os.path.join(O.APERCU, sortie), "PNG"
    img.save()
    print("PLANCHE", img.filepath_raw, flush=True)


def seul(nom, d, az, el, cible_z, foc=45, gens=()):
    a, e = math.radians(az), math.radians(el)
    cam = (d * math.sin(a) * math.cos(e), -d * math.cos(a) * math.cos(e), cible_z + d * math.sin(e))
    return vue([(nom, 0, 0, 0)], cam, (0, 0, cible_z), foc, gens)


CASES = [seul("selvent_yourte_famille", 62, 28, 14, 7, gens=((5, -15, 0),)),
         seul("selvent_yourte_aieule", 58, -30, 16, 6.5, gens=((3, -13, 0),)),
         seul("selvent_yourte_chef", 94, 24, 14, 12, gens=((6, -22, 0),)),
         seul("selvent_yourte_double", 82, -18, 17, 7, gens=((4, -15, 0),)),
         seul("selvent_tente_noire", 70, 26, 16, 6, gens=((-5, -13, 0),)),
         seul("selvent_chariot_maison", 66, 30, 12, 10, gens=((5, -10, 0),)),
         seul("selvent_chariot_yourte", 84, -28, 15, 12, gens=((5, -17, 0),)),
         vue([("selvent_yourte_famille", 0, 0, 0)], (1.5, -10.4, 9.6), (-1, 3, 3.6), 18, ((-6, -2, SOL),), True),
         vue([("selvent_yourte_famille", 0, 0, 0)], (-5.5, 4.5, 8.8), (4, -2, 3.0), 18, (), True),
         vue([("selvent_yourte_chef", 0, 0, 0)], (2.5, -15.5, 11.5), (-.5, 6, 6.0), 18, ((3.5, 3, SOL),), True),
         vue([("selvent_yourte_chef", 0, 0, 0)], (-11, 5, 10.5), (8, -5, 4.0), 18, (), True),
         vue([("selvent_chariot_maison", -44, 6, 14), ("selvent_yourte_famille", -12, 8, 0), ("selvent_tente_noire", 30, 4, -10), ("selvent_yourte_aieule", 6, -22, -8)],
             (6, -104, 34), (-6, 0, 6), 40, ((-4, -36, 0), (16, -28, 0)))]

if __name__ == "__main__":
    if "--planche" in ARGS:
        planche(CASES, "selvent_lot1.png")
    else:
        seuls = ARGS[ARGS.index("--only") + 1].split(",") if "--only" in ARGS else None
        produire(seuls, 1, "--vite" in ARGS)
