"""Croquevase, lot 2 : les lieux uniques (auberge, embarcadère, forge, halle, maison sans pont, officine, poste, tour).
Mêmes formes et même lanceur que le lot 1.

sh tools/blender/file4.sh art/blender/carte/croquevase_lot2.py -- [--only a,b]
sh tools/blender/file4.sh art/blender/carte/croquevase_lot2.py -- --vues nom --angles face,dos,haut
sh tools/blender/file4.sh art/blender/carte/croquevase_lot2.py -- --planche
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import croquevase_outils as C  # noqa: E402
from croquevase_outils import D, H, S, TAU, Matrix, Vector, lerp  # noqa: E402

MODELES, modele = H.catalogue()


def lieu(nom, notes, l, p, pieces=None, matieres=None, couleurs=None, **kw):
    kw.pop("pieces_max", None)
    kw.setdefault("tri", 45000)
    kw.setdefault("pieces", 8)
    kw.setdefault("lods", (1,))
    return modele(nom, notes, C.teintes(pieces or {}, matieres, **(couleurs or {})), emprise=(l + .2, p + .2), **kw)


def interieur(nom, notes, couleurs=None):
    t = C.teintes(dict(C.MAISON, **C.INTERIEUR), **dict(dict(_mousse=0, Wood=(100, 80, 60), WoodB=(146, 120, 88)), **(couleurs or {})))
    return modele(nom + "_interieur", notes, t, groupe=nom, tri=32000, pieces=8, emprise=(60, 40))


def jarre(m, x, y, z, e=1.0, cle=None):
    """Bocal léger (six pans) : de quoi garnir des murs entiers."""
    cle = cle or m.rng.choice(("Fiole", "Cuivre", "StoneB", "Fiole", "Blanc"))
    m.tour(cle, [(.3 * e, 0), (.37 * e, .56 * e), (.15 * e, .86 * e)], 5, x, y, z)


def rayon(m, x0, x1, y, z, n=2, pas=1.5, prof=1.0, dense=1.0):
    """Étagères de bocaux contre un mur en +Y."""
    for i in range(n):
        zz = z + i * pas
        m.bx("WoodB", x0, y - prof, zz - .16, x1 - x0, prof, .16)
        x = x0 + .5
        while x < x1 - .4:
            jarre(m, x, y - prof / 2, zz, m.u(.8, 1.2))
            x += m.u(.8, 1.15) / dense
    for x in (x0 + .12, (x0 + x1) / 2, x1 - .12):
        m.poutre("Wood", (x, y - .1, z - 1.0), (x, y - .1, z + n * pas), .2)


def marques(m, x, y, z0, z1, pas=.8, larg=1.3):
    """Règle de crue : planche blanchie, traits réguliers, un grand bandeau tous les cinq ; aucun chiffre."""
    m.bx("Blanc", x - larg / 2, y - .1, z0, larg, .3, z1 - z0)
    i, z = 0, z0 + pas
    while z < z1 - .3:
        grand = i % 5 == 4
        m.bx("AccentB" if grand else "Charbon", x - larg / 2 + .06, y - .2, z, larg - .12 if grand else larg * .5, .12, .34 if grand else .16)
        i, z = i + 1, z + pas


# ================================================================================================= auberge
AZ = 4.0
AAV = [(-13.4, AZ + 12.4), (-7.0, AZ + 21.0), (2.0, AZ + 31.6)]
AAR = [(17.4, AZ + 12.4), (11.0, AZ + 21.0), (2.0, AZ + 31.6)]
TROU = (-6.0, 6.0, -2.0, 8.0)


@lieu("auberge_croquevase", "Auberge du Plancher : salle sur pieux au-dessus de l'eau, plancher de verre épais au milieu, fumée verte.", 54, 36,
      visitable=True, interieur="auberge_croquevase_interieur", tri=55000,
      pieces={"WoodB": "Bardage"}, matieres={"Bardage": ("WoodPlanks", "bois")}, pieces_max=8)
def auberge(m):
    C.debut(m)
    Z, t, HM = AZ, 1.0, AZ + 13.0
    X0, X1, Y0, Y1 = -21.0, 21.0, -10.0, 14.0
    m.ponton(-25.4, 25.4, -13.8, 16.6, Z, 8.6, .75, trous=[TROU])
    porte = (-3.5, 3.5, Z, Z + 10)
    fen = [(a, a + 4.2, Z + 3.4, Z + 8.6) for a in (-18.4, -11.2, 7.0, 14.2)]
    arr = [(a - 2.1, a + 2.1, Z + 3.4, Z + 8.6) for a in (-14, -6, 6, 14)]
    cote = [(-3.4, .8, Z + 3.4, Z + 8.6), (6.0, 10.2, Z + 3.4, Z + 8.6)]
    m.faces(X0, X1, Y0, Y1, lambda a, b, o: m.mur_planches(a, b, Z, HM, o, t, "WoodB", 1.7), f=[porte, *fen], b=arr, d=cote, g=cote, t=t)
    with m.a(0, Y0):
        for o in fen:
            m.vitre(*o, t, dedans=True, carreaux=(3, 2))
        m.porte(*porte, t, gond=-1, lanterne=False)
        m.potence_lotus(-5.4, 0, Z + 9.6, 1.7), m.potence_lotus(5.4, 0, Z + 9.6, 1.7)
    with m.a(0, Y1, 0, 180):
        for o in arr:
            m.vitre(-o[1], -o[0], *o[2:], t, volets=None, dedans=True)
    for x, rz in ((X1, 90), (X0, -90)):
        with m.a(x, 0, 0, rz):
            for o in cote:
                m.vitre(*((o[0], o[1]) if rz > 0 else (-o[1], -o[0])), *o[2:], t, dedans=True)
    m.faces(X0, X1, Y0, Y1, lambda a, b, o: m.pan_bois(a, b, Z, HM, o, 7.0, w=.7), f=[porte, *fen], b=arr, d=cote, g=cote, t=t)
    m.angles(X0, X1, Y0, Y1, Z - .4, HM, 1.3)
    m.ceinture(X0, X1, Y0, Y1, HM - .2, 1.0)
    # grand toit, pignons, lucarnes et pignon d'entrée
    m.bardeaux(X0 - 2.2, X1 + 2.2, AAV, rang=2.0, larg=2.1), m.bardeaux(X1 + 2.2, X0 - 2.2, AAR, rang=2.0, larg=2.1)
    m.faitage((X0 - 2.3, 2.0, AZ + 32.35), (X1 + 2.3, 2.0, AZ + 32.35), 1.4, 1.2)
    for x, rz in ((X0, -90), (X1, 90)):
        m.pignon_profil("Wall", AAV, HM, x, rz, t, AAR, (Y0, Y1))
        for k in (x - 2.1 if rz < 0 else x + 2.1,):
            for P in (AAV, AAR):
                for a, b in zip(P, P[1:]):
                    m.poutre("Wood", (k, a[0], a[1] + .3), (k, b[0], b[1] + .3), .45, 1.0)
        with m.a(x, 0, 0, rz):
            m.fenetre(-5.0, -1.2, AZ + 16.5, AZ + 20.5, t, "Accent", (2, 2), applique=True)
            m.fenetre(1.6, 5.4, AZ + 16.5, AZ + 20.5, t, "Accent", (2, 2), applique=True) if rz > 0 else m.fenetre(-.2, 3.6, AZ + 16.5, AZ + 20.5, t, "Accent", (2, 2), applique=True)

    def ytoit(z):
        for (a, za), (b, zb) in zip(AAV, AAV[1:]):
            if z <= zb:
                return lerp(a, b, (z - za) / (zb - za))
        return 2.0
    for xc, demi, zf, yf in ((0, 6.6, AZ + 24.0, -11.4), (-13.6, 3.4, AZ + 22.4, -9.4), (13.6, 3.4, AZ + 22.4, -9.4)):
        ze = zf - demi * 1.15
        ze = max(ze, AZ + 14.6)
        m.penetration(xc, yf, demi, ze, zf, ytoit, rang=1.6, larg=1.5)
        m.bardage("Wall", [(xc - demi, ze - .4), (xc + demi, ze - .4), (xc + demi, ze), (xc, zf), (xc - demi, ze)], yf, .7)
        with m.a(0, yf):
            m.fenetre(xc - 1.7, xc + 1.7, ze + .7, ze + 3.9, .7, None, (2, 2), applique=True, lumiere=abs(xc) < 1)
            m.poutre("Wood", (xc - demi, -.15, ze - .2), (xc + demi, -.15, ze - .2), .3, .6)
    for x in (-6.6, 6.6):                                              # jambes de force du pignon d'entrée
        m.poutre("Wood", (x, -10.2, Z + 10.4), (x, -11.4, AZ + 14.6), .5)
    m.cheminee(-12.0, 8.0, AZ + 18.0, AZ + 37.0, 3.8, 3.4, 2)
    m.fumee_pot(12.5, 5.0, AZ + 24.0, AZ + 40.5, .95, verte=True, cle="Cuivre")
    # galerie, escalier, garde-corps
    for x in (-24.6, -16.6, -9.4, -4.4, 4.4, 9.4, 16.6, 24.6):
        m.poteau(x, -13.2, Z, Z + 3.4, .5, socle=False)
    m.rambarde((-25.0, -13.4, Z), (-4.6, -13.4, Z), 3.4), m.rambarde((4.6, -13.4, Z), (25.0, -13.4, Z), 3.4)
    for x in (-25.0, 25.0):
        m.rambarde((x, -13.4, Z), (x, 16.2, Z), 3.4)
    m.rambarde((-25.0, 16.2, Z), (25.0, 16.2, Z), 3.4)
    m.montee((0, -17.2, 0), (0, -13.6, Z), 8.0)
    # auvent des fenêtres de la salle
    for a, b in ((-20.4, -5.6), (5.6, 20.4)):
        m.bardeaux(a, b, [(-13.0, Z + 9.6), (-10.0, Z + 11.2)], rang=1.5, larg=1.8, nv=2, col=False)
    # l'eau sous le plancher de verre
    x0, x1, y0, y1 = TROU
    m.bx("Eau", x0 - 1.5, y0 - 1.5, -3.0, x1 - x0 + 3, y1 - y0 + 3, .3)
    for i, (x, y) in enumerate(((-3.5, 0), (2.8, 5.2), (3.6, .4), (-2.0, 5.8), (0, 2.4))):
        m.tour("FoliageB", [(.05, -2.66), (1.1 + .2 * (i % 2), -2.62), (.05, -2.56)], 9, x, y, 0)
        if i % 2 == 0:
            for k in range(6):
                a = TAU * k / 6
                m.feuille("Fleur", (x, y, -2.55), (math.cos(a), math.sin(a), .7), (-math.cos(a), -math.sin(a), 1), .9, .5)
    m.lumiere(0, 2.5, -1.0, 16, 1.0, (255, 150, 180))
    # enseigne au bol, tonneaux, barque amarrée aux pieux (bittes)
    m.enseigne(23.2, -10.2, Z + 12.4, lambda k: (k.tour("Cuivre", [(.5, -.55), (1.0, .05), (.86, .1), (.3, -.3)], 8, 0, -.3, 0), k.flamme(0, -.3, .15, .8)), 0, 3.0, 2.6, 3.2)
    for x, y in ((-23.0, -9.0), (-22.6, -6.8), (-23.2, 12.0)):
        m.tonneau(x, y, Z)
    m.caisse(22.8, 12.4, Z, (2.4, 2.0, 1.6)), m.corde_tour(22.6, -8.0, Z, 1.0), m.panier(20.8, -12.0, Z, "FoliageB", 1.3)
    if not m.lod:
        for x in (-20, -12, 12, 20):
            m.nasse(x, -14.0, 1.6, 3.6, .9, m.u(-20, 20))
        for x in (-14.5, -10.0, 10.0, 14.5):
            m.bol_lampe(x, -13.4, Z + 3.65, .55)
    m.point("fumee_verte", 12.5, 5.0, AZ + 42.0)
    m.lumiere(0, -13, Z + 9, 24, 1.0)


@interieur("auberge_croquevase", "Salle de l'auberge : comptoir, tablées, âtre, tableau des contrats, plancher de verre sur l'eau.", couleurs=dict(Fiole=(150, 190, 180)))
def auberge_int(m):
    Z = AZ
    x0, x1, y0, y1 = TROU
    # verre épais et son cadre
    nx = 3
    for i in range(nx):
        a, b = lerp(x0, x1, i / nx), lerp(x0, x1, (i + 1) / nx)
        for j in range(2):
            c, d = lerp(y0, y1, j / 2), lerp(y0, y1, (j + 1) / 2)
            m.bx("Verre", a + .12, c + .12, Z - .3, b - a - .24, d - c - .24, .2)
    for i in range(nx + 1):
        x = lerp(x0, x1, i / nx)
        m.bc("Trim", x, (y0 + y1) / 2, Z - .2, .34, y1 - y0 + .34, .44)
    for j in range(3):
        y = lerp(y0, y1, j / 2)
        m.bc("Trim", (x0 + x1) / 2, y, Z - .2, x1 - x0 + .34, .34, .42)
    m.col((0, (y0 + y1) / 2, Z - .5), (x1 - x0 + .4, y1 - y0 + .4, 1.0))
    m.plafond(-20.2, 20.2, -9.2, 13.2, Z + 13.2, 5.0, .9, col=False)
    # comptoir et fûts
    for i in range(12):
        m.bx("WoodB", -14.2, -1.0 + i * .95, Z, .9, .9, 3.4)
    m.bx("Wood", -14.6, -1.3, Z + 3.4, 1.7, 11.9, .4)
    m.col((-13.75, 4.6, Z + 1.9), (1.7, 11.9, 3.8))
    for j, y in enumerate((0, 3.0, 6.0)):
        m.tonneau(-18.0, y, Z + 1.3, 1.2, 2.8, couche=90)
        m.bx("Wood", -19.4, y - 1.2, Z, 3.0, .4, 1.3), m.bx("Wood", -19.4, y + .8, Z, 3.0, .4, 1.3)
    with m.a(-20.0, 4.0, 0, 90):
        rayon(m, -5.0, 5.0, 0, Z + 6.0, 2, 1.6)
    for y in (.2, 2.6, 5.6, 8.0):
        m.chope(-13.6, y, Z + 3.8, 1.2)
    m.bougie(-13.8, 4.0, Z + 3.8), m.cruche(-13.7, 9.4, Z + 3.8, 1.1)
    # tablées
    for x, y, rz in ((-6.5, -5.8, 0), (9.0, -4.0, 90), (15.2, -3.0, 90), (12.0, 7.6, 0)):
        m.table(x, y, 7.0, 3.0, rz, 3.0, Z)
        with m.a(x, y, Z, rz):
            for s in (-1, 1):
                m.banc(0, s * 2.5, 6.6)
            m.bol(-1.6, .3, 3.05), m.chope(.8, -.5, 3.0), m.miche(2.0, .4, 3.05, .45), m.bougie(-.2, 0, 3.0, .5, allume=not (x % 2))
    # âtre au fond
    m.atre_bois(0, 11.2, Z, 0, 9.0, 7.0, 2.8) if hasattr(m, "atre_bois") else None
    m.fauteuil(-6.2, 10.6, Z, 25), m.tonneau(6.4, 11.6, Z, .9, 2.2)
    # tableau des contrats sur le mur droit
    with m.a(19.9, 4.0, Z, -90):
        m.bx("WoodB", -4.2, -.3, 3.0, 8.4, .3, 5.4)
        for x in (-4.4, 4.4):
            m.poutre("Wood", (x, -.3, 2.6), (x, -.3, 8.8), .5)
        m.poutre("Wood", (-4.8, -.3, 8.6), (4.8, -.3, 8.6), .5)
        for i in range(9):
            x, z = -2.9 + (i % 4) * 1.9 + m.u(-.3, .3), 3.8 + (i // 4) * 1.6 + m.u(-.2, .2)
            m.bc("Papier", x, -.38, z, m.u(1.0, 1.4), .08, m.u(1.0, 1.4))
            m.bc("AccentB" if i % 3 == 0 else "Trim", x, -.46, z + .45, .2, .1, .2)
    m.point("tableau_contrats", 17.0, 4.0, Z)
    m.point("aubergiste", -16.0, 8.6, Z)
    m.point("salle", 0, -4.0, Z)
    m.sac(18.0, 12.0, Z), m.sac(16.4, 12.4, Z, .8), m.coffre(-19.0, -7.4, Z, 90), m.panier(-17.0, -7.6, Z, "Fleur", 1.4)
    if not m.lod:
        for x in (-16, -12.5, 14, 17):
            m.pendus(x, 9.6, Z + 11.9, 2.4, m.rng.choice(("herbes", "oignons", "jambon")))
    for x, y in ((-10, 2.0), (9.0, 2.0), (0, -5.0)):
        m.poutre("Trim", (x, y, Z + 12.4), (x, y, Z + 9.6), .1)
        m.lotus(x, y, Z + 9.6, 26)


# ================================================================================================= embarcadère
@lieu("embarcadere_passeur", "Embarcadère du passeur : hangar à deux barques, trois stalles à mules, cloche de brume.", 48, 34, matieres={"Roof": ("Wood", "bois")}, visitable=True)
def embarcadere(m):
    C.debut(m)
    BASSIN = (-20.4, -7.0, -5.0, 16.4)
    m.ponton(-23.7, 23.7, -16.0, 16.4, 0, 8.6, .65, trous=[BASSIN])
    # ----- hangar aux barques : huit poteaux, grand toit à pignon vers l'eau
    XA, XB, YA, YB = -22.6, -4.4, -6.4, 15.4
    xm = (XA + XB) / 2
    for x in (XA, XB):
        for y in (YA, 4.4, YB):
            m.poteau(x, y, -.3, 12.0, .9, socle=False)
            for s in (-1, 1):
                if YA <= y + s * 2.6 <= YB:
                    m.poutre("Wood", (x, y, 9.4), (x, y + s * 2.6, 11.8), .35)
        m.poutre("Wood", (x, YA - .8, 12.0), (x, YB + .8, 12.0), .8)
    PB = [(-10.1, 11.6), (-5.4, 16.8), (0, 22.8)]
    with m.a(xm, 0, 0, 90):
        m.bardeaux(YA - 2.0, YB + .8, PB, rang=1.8, larg=1.8), m.bardeaux(YB + .8, YA - 2.0, [(-y, z) for y, z in PB], rang=1.8, larg=1.8)
        m.faitage((YA - 2.1, 0, 23.55), (YB + .9, 0, 23.55), 1.1, 1.1)
    for y, s in ((YA, 1), (YB, -1)):
        m.bardage("WoodB", [(XA, 12.0), (XB, 12.0), (XB, 13.0), (xm, 22.8), (XA, 13.0)], y if s > 0 else y - .6, .6)
        for i in range(3):
            a = 12.2 + 3.4 * i
            m.col((xm, y + s * .3, a + 1.7), (max(2, 2 * (22.8 - a) / 10.8 * 9.1), .6, 3.4))
        with m.a(0, y + (0 if s > 0 else .06)):
            x = XA + 1.2
            while x < XB - .6 and not m.lod:
                m.poutre("Wood", (x, -.14 * s, 12.2), (x, -.14 * s, 22.4 - abs(x - xm) * 1.06), .25)
                x += 1.6
    for x, k in ((XA, 1), (XB, -1)):                                  # bords de bassin
        m.poutre("Wood", (BASSIN[0 if k > 0 else 1], BASSIN[2], .2), (BASSIN[0 if k > 0 else 1], 16.6, .2), .5)
    for x in (XA + .3, XB - .3):                                       # rames et perches pendues
        for i in range(4):
            y = -2.0 + i * 1.3
            m.poutre("WoodB", (x, y, 2.6), (x, y + .2, 9.6), .2)
            m.poutre("WoodB", (x, y, 2.4), (x, y, 4.4), .12, .8, haut=(0, 1, 0))
        m.poutre("Wood", (x, -3.0, 8.8), (x, 3.4, 8.8), .3)
    for y in (-2.0, 6.0, 12.0):
        for x in (BASSIN[0] - .5, BASSIN[1] + .5):
            m.pieu(x, y, 2.0, .4, False)
            m.corde_tour(x, y, .9, .55)
    m.lotus(xm, YA - 1.0, 11.4, 22, 1.2, 1.0)
    m.point("eau_barque_1", -16.6, 6.0, -2.7), m.point("eau_barque_2", -10.6, 6.0, -2.7)
    # ----- écurie : trois stalles sous un toit de roseau, ouvertes vers l'avant
    WA, WB, WY0, WY1 = 3.4, 21.4, -2.0, 12.6
    for x in (WA, 9.4, 15.4, WB):
        m.poteau(x, WY0, -.3, 10.4, .75, socle=False)
    with m.a(0, WY1, 0, 180):
        m.mur_planches(-WB, -WA, 0, 10.4, [(-19.8, -17.0, 5.0, 7.8), (-13.8, -11.0, 5.0, 7.8), (-7.8, -5.0, 5.0, 7.8)], .8)
    for x in (WA, WB):
        with m.a(x, 0, 0, 90):
            m.mur_planches(WY0, WY1, 0, 10.4, (), .5)
    for x in (9.4, 15.4):
        m.bx("WoodB", x - .2, 1.6, 0, .4, WY1 - 2.4, 3.8)
        m.poutre("Wood", (x, 1.6, 3.9), (x, WY1 - .8, 3.9), .55)
        m.poteau(x, 1.6, 0, 4.6, .6, socle=False)
        m.col((x, (1.6 + WY1) / 2, 2.0), (.5, WY1 - 1.6, 4.0))
    for i, x in enumerate((6.4, 12.4, 18.4)):
        m.bx("WoodB", x - 2.2, WY1 - 2.6, 1.0, 4.4, 1.6, 1.3)          # mangeoire
        m.tas("Paille", 3.8, 1.0, 2.35, .42)
        m.bloc(x, WY1 - 1.8, 0, 2.3, 4.4, 1.6)
        with m.a(x, WY1 - 1.8):
            if not m.lod:
                for _ in range(26):
                    a, q = m.u(0, TAU), m.u(.2, 2.6)
                    p = (math.cos(a) * q * .8, -2.6 + math.sin(a) * q, .08)
                    m.poutre("Paille", p, (p[0] + m.u(-1, 1), p[1] + m.u(-1, 1), .14), .12)
        m.anneau("Trim", (x, WY1 - .95, 4.6), .5, .1, 8, 4, "Y")
        m.point(f"mule_{i + 1}", x, 4.0, 0)
    m.seau(4.8, 2.0), m.sac(20.0, 1.0), m.panier(10.8, 2.6, 0, "FoliageB", 1.2)
    TE = [(-5.2, 9.9), (.6, 14.6), (5.3, 19.0)]
    TF = [(15.4, 9.9), (10.0, 14.6), (5.3, 19.0)]
    m.toit_roseau(WA - 1.6, WB + 1.6, TE, TF, ep=1.0, cle="Roof", rang=2.0)
    m.pignon_profil("Wall", TE, 10.3, WA, -90, .6, TF, (WY0, WY1))
    m.pignon_profil("Wall", TE, 10.3, WB, 90, .6, TF, (WY0, WY1))
    m.poutre("Wood", (WA - .6, WY0, 10.4), (WB + .6, WY0, 10.4), .8)
    with m.a(0, WY0 - .2):
        m.potence_lotus(9.4, 0, 9.0, 1.2), m.potence_lotus(15.4, 0, 9.0, 1.2)
    # ----- cloche de brume sur son portique
    bx_, by_ = 7.0, -12.0
    for s in (-2.2, 2.2):
        m.poteau(bx_ + s, by_, -.2, 10.0, .6, socle=False)
        m.poutre("Wood", (bx_ + s, by_, 7.4), (bx_ + s * .45, by_, 9.6), .3)
    m.poutre("Wood", (bx_ - 3.2, by_, 10.0), (bx_ + 3.2, by_, 10.0), .65)
    m.bardeaux(bx_ - 3.4, bx_ + 3.4, [(by_ - 1.7, 9.9), (by_, 11.8)], rang=1.0, larg=1.0, nv=2, col=False)
    m.bardeaux(bx_ + 3.4, bx_ - 3.4, [(by_ + 1.7, 9.9), (by_, 11.8)], rang=1.0, larg=1.0, nv=2, col=False)
    m.tour("Bronze", [(1.35, 6.6), (1.12, 6.9), (.92, 7.7), (.78, 8.7), (.4, 9.2), (.12, 9.35)], 14, bx_, by_)
    m.poutre("Trim", (bx_, by_, 9.3), (bx_, by_, 9.8), .25)
    m.poutre("Trim", (bx_, by_, 8.6), (bx_, by_, 6.3), .14), m.tour("Trim", [(.05, 5.85), (.3, 6.1), (.05, 6.35)], 8, bx_, by_)
    m.poutre("Paille", (bx_, by_, 6.0), (bx_ + .2, by_ - .2, 3.0), .14)
    m.point("cloche", bx_, by_, 7.5)
    # ----- quai
    m.tonneau(-22.0, -13.6), m.tonneau(-19.8, -14.2, 0, .85, 2.2), m.caisse(-17.0, -14.0, 0, (2.6, 2.0, 1.7), 12)
    m.corde_tour(-6.4, -10.0, 0, 1.3), m.caisse(20.6, -13.6, 0, (2.4, 2.0, 1.5)), m.sac(18.0, -14.2)
    m.banc(14.0, -13.6, 6.0)
    for a, b in (((-23.4, -15.6), (-6.0, -15.6)), ((12.0, -15.6), (23.4, -15.6)), ((23.4, -15.6), (23.4, -3.0))):
        m.rambarde((*a, 0), (*b, 0), 3.2)
    if not m.lod:
        m.nasse(-21.4, -9.6, .9, 3.6, .95, 60), m.nasse(-19.4, -8.6, .9, 3.0, .8, -20)
        for x in (-15.0, 3.0, 22.0):
            m.bol_lampe(x, -15.4, .1, .6)
    m.point("passeur", -1.0, -6.0, 0)
    m.lumiere(-4, -10, 8, 22, .9)


# ================================================================================================= forge
@lieu("forge_croquevase", "Forge du Sec : murs de pierre, grande cheminée, roue à tourbe qui mène le soufflet, porte de fer rouillé.", 40, 32,
      visitable=True, interieur="forge_croquevase_interieur", couleurs=dict(Stone=(118, 112, 96), StoneB=(138, 130, 112)))
def forge(m):
    C.debut(m)
    t = 1.3
    X0, X1, Y0, Y1 = -15.0, 9.0, -9.0, 12.0
    porte = (-7.5, 1.5, 0, 11)
    fen = [(-13.0, -9.6, 4.0, 8.4), (3.8, 7.2, 4.0, 8.4)]
    cote = [(-.6, 3.4, 4.0, 8.4)]
    m.fondation(X0, X1, Y0, Y1, .05, .3)
    for x, y, lx, ly in ((-3.0, -12.2, 12, 5.4), (-9.5, -13.6, 4, 3.0)):   # dallage devant la porte
        i = 0
        while i < lx:
            for j in range(int(ly / 1.8)):
                m.pierre("StoneB", (x - lx / 2 + i + .9, y - ly / 2 + j * 1.8 + .9, -.15), (1.75, 1.75, .4), m.u(-8, 8), .05)
            i += 1.8
    m.faces(X0, X1, Y0, Y1, lambda a, b, o: m.mur_c("Stone", a, b, 0, 13.0, t, o), f=[porte, *fen], b=[(-6, -2.4, 4.0, 8.4)], g=cote, t=t)

    def parement(a, b, o):
        if m.lod:
            return
        z, k = 0.0, 0
        while z < 12.6:
            h = m.u(1.2, 1.7)
            x = a
            while x < b - .4:
                w = min(m.u(1.8, 3.4), b - x)
                if not any(q[0] - w * .5 < x + w / 2 < q[1] + w * .5 and q[2] - .9 < z + h / 2 < q[3] + .9 for q in o) and m.rng.random() < .55:
                    m.pierre("StoneB" if m.rng.random() < .3 else "Stone", (x + w / 2, -.05, z + h / 2), (w * .93, .55, h * .9), 0, .05)
                x += w
            z, k = z + h, k + 1
    m.faces(X0, X1, Y0, Y1, parement, f=[porte, *fen], b=[(-6, -2.4, 4.0, 8.4)], g=cote, d=[(-1, 7, 2, 10)], t=t)
    with m.a(0, Y0):
        for o in fen:
            m.vitre(*o, t, dedans=True, volets=None)
        m.porte(*porte, t, cle="Rouille", gond=-1, lanterne=False, style="clous")
        m.potence_lotus(2.9, 0, 10.4, 1.5)
    with m.a(0, Y1, 0, 180):
        m.vitre(2.4, 6.0, 4.0, 8.4, t, volets=None, dedans=True)
    with m.a(X0, 0, 0, -90):
        m.vitre(-3.4, .6, 4.0, 8.4, t, dedans=True)
    for x in (X0 + .2, X1 - .2):
        for y in (Y0 + .2, Y1 - .2):
            m.chaine(x, y, 0, 13.0, 1.6)
    m.ceinture(X0, X1, Y0, Y1, 13.1, .9)
    # toit à pignon sur rue
    xm = (X0 + X1) / 2
    PF = [(-14.2, 12.0), (-7.4, 18.4), (0, 26.4)]
    with m.a(xm, 0, 0, 90):
        m.bardeaux(Y0 - 2.2, Y1 + 1.4, PF, rang=1.9, larg=2.0), m.bardeaux(Y1 + 1.4, Y0 - 2.2, [(-y, z) for y, z in PF], rang=1.9, larg=2.0)
        m.faitage((Y0 - 2.3, 0, 27.15), (Y1 + 1.5, 0, 27.15), 1.2, 1.1)
    for y, s in ((Y0, 1), (Y1, -1)):
        m.bardage("WoodB", [(X0, 13.0), (X1, 13.0), (X1, 14.0), (xm, 26.4), (X0, 14.0)], y if s > 0 else y - t, t)
        for i in range(4):
            a = 13.2 + 3.2 * i
            m.col((xm, y + s * t / 2, a + 1.6), (max(2, 2 * (26.4 - a) / 13.4 * 12), t, 3.2))
        with m.a(0, y + (0 if s > 0 else .06)):
            x = X0 + 1.4
            while x < X1 - .8 and not m.lod:
                m.poutre("Wood", (x, -.14 * s, 13.2), (x, -.14 * s, 26.0 - abs(x - xm) * 1.04), .28)
                x += 1.8
    with m.a(0, Y0):
        m.fenetre(xm - 1.9, xm + 1.9, 16.4, 20.0, t, "Accent", (2, 2), applique=True)
        m.anneau("Rouille", (xm, -.45, 22.6), 1.3, .24, 12, 5, "Y")
    for y in (Y0 - 2.0, Y1 + 1.2):
        for k in (-1, 1):
            for a, b in zip(PF, PF[1:]):
                m.poutre("Wood", (xm + k * -a[0], y, a[1] + .3), (xm + k * -b[0], y, b[1] + .3), .45, 1.0)
    # cheminée de la forge
    m.cheminee(3.6, 8.8, 0, 32.0, 4.6, 4.2, 1, "Stone")
    # roue à tourbe et son axe qui entre dans le mur
    R, cx, cy, cz = 6.2, 13.6, 2.0, 6.4
    n = 8 if m.lod else 14
    for dx in (-1.1, 1.1):
        m.anneau("Wood", (cx + dx, cy, cz), R, .32, n * 2, 4, "X")
        m.anneau("Wood", (cx + dx, cy, cz), R * .45, .2, n, 4, "X")
        for i in range(n // 2):
            a = TAU * i / (n // 2)
            m.poutre("WoodB", (cx + dx, cy, cz), (cx + dx, cy + R * math.cos(a), cz + R * math.sin(a)), .35)
    for i in range(n):                                                 # godets chargés de tourbe
        a = TAU * i / n
        p = (cy + (R + .2) * math.cos(a), cz + (R + .2) * math.sin(a))
        m.poutre("WoodB", (cx - 1.4, p[0], p[1]), (cx + 1.4, p[0], p[1]), 1.0, .25, haut=(0, math.cos(a), math.sin(a)))
        if math.sin(a) > -.2 and math.cos(a) > 0:
            m.bc("Tourbe", cx, p[0] - .1, p[1] + .45, 1.8, .7, .55, g=.08)
    m.poutre("Trim", (X1 - .4, cy, cz), (cx + 2.2, cy, cz), .7)
    for y in (cy - 2.6, cy + 2.6):
        m.poutre("Wood", (cx + 2.0, y, 0), (cx + 2.0, cy, cz), .6)
    m.bloc(cx, cy, 0, cz + R, 3.2, 2 * R * .8)
    # soufflet de cuir sous la roue, tuyau vers le foyer
    for i in range(6):
        w = 2.6 - .25 * abs(i - 2.5) if i % 2 else 3.0
        m.bc("Cuir", 10.8, 8.4, .6 + i * .5, 2.4, w, .5, g=.05)
    m.bc("Wood", 10.8, 8.4, 3.7, 2.8, 3.4, .4), m.bc("Wood", 10.8, 8.4, .2, 2.8, 3.4, .4)
    m.poutre("WoodB", (10.8, 8.4, 3.8), (13.4, 4.0, 6.0), .3)
    m.tube("Rouille", [(10.0, 9.0, 1.4), (8.6, 10.0, 1.4), (6.0, 10.0, 1.8)], .45, 6)
    m.bloc(10.8, 8.4, 0, 4.0, 2.8, 3.4)
    # réserve de tourbe sous appentis, à gauche
    AP = [(-20.0, 7.6), (-15.0, 10.8)]
    with m.a(0, 0, 0, 90):
        pass
    with m.a(0, 0, 0, -90):
        m.bardeaux(-11.0, 7.0, [(-19.8, 7.6), (-15.0, 10.8)], rang=1.6, larg=1.8, nv=2)
    for y in (-6.4, 2.0, 10.4):
        m.poteau(-19.2, y, -.2, 7.9, .55, socle=False)
    for k in range(5):
        for j in range(9 - k):
            m.bc("Tourbe", -17.4 + m.u(-.1, .1), -4.0 + j * 1.45 + k * .7, .45 + k * .85, 2.6, 1.3, .8, m.u(-4, 4), .05)
    m.bloc(-17.4, 2.0, 0, 4.3, 2.8, 13.0)
    m.tonneau(5.4, -11.2), m.caisse(8.6, -11.0, 0, (2.2, 1.8, 1.4), 20)
    m.anneau("Trim", (-11.3, -9.6, 1.4), 1.3, .2, 14, 4, "Y"), m.anneau("Trim", (-11.3, -9.9, 1.4), .25, .12, 8, 4, "Y")
    for k in range(6):
        a = TAU * k / 6
        m.poutre("Trim", (-11.3, -9.75, 1.4), (-11.3 + 1.3 * math.cos(a), -9.75, 1.4 + 1.3 * math.sin(a)), .12)
    m.lumiere(-3, -12, 8, 20, .8)


@interieur("forge_croquevase", "Atelier du forgeron : foyer sous hotte, enclume, bac de trempe, outils au mur, tourbe en paniers.")
def forge_int(m):
    # foyer
    m.bx("Stone", .2, 6.4, 0, 6.6, 3.2, 3.0)
    m.col((3.5, 8.6, 1.5), (6.6, 4.6, 3.0))
    for i in range(10):
        m.pierre("Glow" if i % 3 else "Charbon", (2.0 + m.u(0, 3), 7.2 + m.u(0, 1.6), 3.15), (.8, .7, .45), m.u(0, 90))
    for i in range(5):
        m.flamme(2.2 + i * .65, 7.9 + m.u(-.4, .4), 3.2, m.u(.8, 1.7), .32)
    m.hexa("Trim", [(.2, 6.2, 7.6), (6.8, 6.2, 7.6), (6.8, 10.6, 7.6), (.2, 10.6, 7.6)], [(2.2, 7.8, 12.6), (5.2, 7.8, 12.6), (5.2, 10.4, 12.6), (2.2, 10.4, 12.6)])
    m.lumiere(3.4, 6.6, 4.4, 24, 2.2, (255, 140, 60))
    # enclume sur billot
    m.tour("WoodB", [(1.25, 0), (1.1, 1.0), (1.15, 2.0)], 10, -1.4, 2.0)
    m.bc("Trim", -1.4, 2.0, 2.3, 1.3, 1.1, .6), m.bc("Trim", -1.4, 2.0, 2.8, .8, .7, .5), m.bc("Trim", -1.4, 2.0, 3.35, 2.6, 1.2, .65)
    m.tour("Trim", [(.5, 0), (.05, 1.5)], 6, -2.7, 2.0, 3.35, m=Matrix.Rotation(-math.pi / 2, 4, "Y"))
    m.bloc(-1.4, 2.0, 0, 3.7, 2.8, 2.2)
    m.poutre("WoodB", (-1.9, 1.6, 3.85), (-.2, 2.8, 3.85), .2), m.bc("Trim", -1.9, 1.6, 3.95, .5, .9, .45, 35)
    # bac de trempe
    for s in (-1, 1):
        m.bx("WoodB", 4.6 + s * 1.4 - .15, -.4, 0, .3, 4.0, 1.9)
        m.bx("WoodB", 3.2, 1.6 + s * 2.0 - .15, 0, 2.8, .3, 1.9)
    m.bx("Eau", 3.3, -.3, 0, 2.6, 3.8, 1.5)
    m.bloc(4.6, 1.6, 0, 1.9, 3.1, 4.3)
    # mur d'outils à gauche
    with m.a(-13.7, 4.0, 0, 90):
        m.bx("WoodB", -5.0, -.3, 4.0, 10.0, .3, 4.6)
        for i in range(9):
            x = -4.3 + i * 1.08
            L = m.u(1.8, 3.0)
            m.poutre("Trim" if i % 2 else "Wood", (x, -.45, 8.0), (x, -.45, 8.0 - L), .2)
            if i % 3 == 0:
                m.bc("Trim", x, -.55, 8.0 - L, .9, .5, .55)
            elif i % 3 == 1:
                m.anneau("Trim", (x, -.5, 8.0 - L - .3), .32, .09, 8, 4, "Y")
            else:
                m.poutre("Trim", (x - .3, -.5, 8.1 - L), (x + .3, -.5, 7.2 - L), .18)
    m.table(-11.6, 3.0, 8.0, 2.6, 90, 3.2)
    for i, y in enumerate((.4, 2.6, 5.0)):
        m.bc("Trim", -11.6, y, 3.4 + .2 * i, 1.6, .5, .3 + .1 * i, m.u(-30, 30))
    # tourbe, lingots, lit de veille
    for x, y in ((-12.0, 9.4), (-9.4, 9.8)):
        m.panier(x, y, 0, None, 1.8)
        m.tas("Tourbe", 1.8, 1.8, 1.2, .5)
        m.bloc(x, y, 0, 1.9, 2.4, 2.4)
    for i in range(5):
        m.bc("Trim", -12.2 + i * .1, -5.6, .2 + i * .34, 2.6, 1.0, .3, i * 17)
    m.bloc(-12.0, -5.6, 0, 1.8, 2.8, 1.8)
    m.tonneau(6.4, -6.2), m.sac(4.4, -6.6), m.tabouret(-8.0, 3.0)
    for x, y in ((-4.0, -1.0), (-8.0, 6.0)):
        m.poutre("Trim", (x, y, 13.0), (x, y, 9.8), .1)
        m.lotus(x, y, 9.8, 26)
    m.poutre("Wood", (-13.8, -1.0, 13.0), (7.8, -1.0, 13.0), .6), m.poutre("Wood", (-13.8, 6.0, 13.0), (7.8, 6.0, 13.0), .6)
    m.plafond(-13.7, 7.7, -7.7, 10.7, 13.9, 5.0, .7, col=False)
    m.point("forgeron", -3.0, -.6, 0), m.point("enclume", -1.4, -.4, 0), m.point("foyer", 1.0, 5.0, 0)


# ================================================================================================= halle
def onde(x, v):
    return 2.3 * math.sin(x * TAU / 21 + .6) * (1 - .35 * v)


@lieu("halle_aux_remedes", "Halle aux Remèdes : toit de roseau en vagues, étals d'herbes et de fioles, coffre de ville dans sa cuve de cuivre.", 62, 36,
      pieces=dict(C.MAISON, Roseau="RoofArriere", Cuivre="Metal"),
      matieres={"Roof": S.CHAUME, "RoofArriere": S.CHAUME, "Metal": ("Metal", "metal_martele")}, tri=60000,
      couleurs=dict(Roseau=(92, 94, 76)), visitable=True)
def halle(m):
    C.debut(m)
    m.ponton(-30.4, 30.4, -17.4, 17.4, 0, 9.0, .75)
    XS = (-27.4, -16.4, -5.6, 5.6, 16.4, 27.4)
    for x in XS:
        for y in (-12.0, 12.0):
            m.poteau(x, y, -.3, 13.4, 1.0, socle=False)
            for s in (-1, 1):
                if abs(x + s * 3) < 28:
                    m.poutre("Wood", (x, y, 10.0), (x + s * 3.0, y, 13.0), .4)
        m.poutre("Wood", (x, -12.0, 13.6), (x, 12.0, 13.6), .7)
        m.poutre("Wood", (x, 0, 13.6), (x, 0, 24.0), .6)
    for y in (-12.0, 12.0):
        m.poutre("Wood", (-28.6, y, 13.8), (28.6, y, 13.8), .85)
    PH = [(-16.85, 12.0), (-9.6, 19.6), (0, 29.0)]
    PR = [(-y, z) for y, z in PH]
    m.roseaux(-30.6, 30.6, PH, 1.2, rang=2.3, pas=1.5, cle="Roof", onde=onde, col=False)
    m.roseaux(30.6, -30.6, PR, 1.2, rang=2.3, pas=1.5, cle="Roseau", onde=onde, col=False)
    for k in range(10):                                                # collisions qui suivent la vague
        a, b = -30.6 + 6.12 * k, -30.6 + 6.12 * (k + 1)
        h = onde((a + b) / 2, .5)
        for (y0, z0), (y1, z1) in zip(PH, PH[1:]):
            m._pan_col((a, y0, z0 + h), (b, y0, z0 + h), (b, y1, z1 + h), (a, y1, z1 + h), 1.2)
            m._pan_col((b, -y0, z0 + h), (a, -y0, z0 + h), (a, -y1, z1 + h), (b, -y1, z1 + h), 1.2)
    n = 8 if m.lod else 24
    faite = [(-30.6 + 61.2 * i / n, 0, 29.0 + onde(-30.6 + 61.2 * i / n, 1) + .8) for i in range(n + 1)]
    for a, b in zip(faite, faite[1:]):
        m.boudin(a, b, .85)
    for x, rz in ((-27.4, -90), (27.4, 90)):                           # pignons pleins sous la vague
        h = onde(x, .5)
        P = [(y, z + h) for y, z in PH]
        m.pignon_profil("Osier", P, 13.4, x, rz, .6, [(-y, z) for y, z in P], (-12.6, 12.6))
        if not m.lod:
            with m.a(x + (-.2 if rz < 0 else .2), 0, 0, rz):
                for z in (16.0, 18.6, 21.2):
                    L = 12.4 * (1 - max(0, z - 18) / 13)
                    m.poutre("Wood", (-L, 0, z), (L, 0, z), .3, .5)
    # mur de fond bas, ouvert pour les déchargements
    for a, b in ((-27.4, -16.4), (-5.6, 5.6), (16.4, 27.4)):
        with m.a(0, 12.4, 0, 180):
            m.mur_planches(-b, -a, 0, 7.4, (), .6)
        rayon(m, a + .8, b - .8, 11.8, 4.2, 2, 1.7, 1.1, .45 if not m.lod else .3)
    # étals
    for x, y, c in ((-22.0, -7.0, "AccentB"), (-11.0, -7.0, "Cloth"), (11.0, -7.0, "AccentB"), (22.0, -7.0, "Cloth"), (-21.0, 4.0, "Cloth"), (21.0, 4.0, "AccentB")):
        m.table(x, y, 7.4, 3.4, 0, 3.2)
        m.toile(c, [(x - 3.9, y - 2.3, 2.3), (x + 3.9, y - 2.3, 2.3), (x + 3.7, y - 1.6, 3.4), (x - 3.7, y - 1.6, 3.4)], [(0, 1, 2, 3)], .1)
        for i in range(4):
            px = x - 2.8 + i * 1.85
            k = m.rng.randrange(3)
            if k == 0:
                m.panier(px, y + .2, 3.2, m.rng.choice(("FoliageB", "Fleur", "Foliage")), .9)
            elif k == 1:
                for j in range(2):
                    jarre(m, px + (j - 1) * .5, y + .3 * (j % 2), 3.2, m.u(.9, 1.3), "Fiole")
            else:
                m.touffe("Foliage", (px, y, 3.4), .8, 6, .9, .5)
        m.poutre("Wood", (x - 3.6, y + 1.9, 0), (x - 3.6, y + 1.9, 8.0), .35), m.poutre("Wood", (x + 3.6, y + 1.9, 0), (x + 3.6, y + 1.9, 8.0), .35)
        m.poutre("Wood", (x - 4.0, y + 1.9, 7.8), (x + 4.0, y + 1.9, 7.8), .3)
        if not m.lod:
            m.pendus(x, y + 1.9, 7.6, 6.4, "herbes", 3)
        m.point("marchand_%d" % (len([k for k in m.points if k.startswith("marchand")]) + 1), x, y + 2.8, 0)
    # la cuve de cuivre et le coffre
    cx, cy = 0.0, 5.0
    m.tour("Cuivre", [(3.6, 0), (4.3, .5), (4.6, 2.4), (4.85, 2.7), (4.85, 3.05), (4.25, 3.05), (4.0, .9), (.02, .8)], 20, cx, cy)
    for z, r in ((.7, 4.44), (2.2, 4.66)):
        m.anneau("Trim", (cx, cy, z), r, .14, 24, 4)
    m.coffre(cx, cy, .85, 0, (4.4, 2.6, 2.6))
    for k in range(8):
        a = TAU * k / 8
        m.bc("Trim", cx + 4.6 * math.cos(a), cy + 4.6 * math.sin(a), 1.6, .25, .25, .25)
        m.col((cx + 4.4 * math.cos(a), cy + 4.4 * math.sin(a), 1.55), (.7, 3.6, 3.1), math.degrees(a))
    m.point("coffre_de_ville", 0, -1.4, 0)
    for x in (-16.4, -5.6, 5.6, 16.4):
        m.lotus(x, -12.6, 13.2, 22, 1.2, 1.2)
    m.lotus(0, 5.0, 13.4, 24, 1.4, 3.0)
    for x, y in ((-28.0, -14.6), (-26.2, -15.4), (27.4, -15.0), (27.8, 14.4)):
        m.tonneau(x, y)
    m.caisse(25.0, -15.4, 0, (2.4, 1.8, 1.5), 15), m.sac(-24.0, -15.6), m.sac(-28.0, 9.0, 0, 1.3, "FoliageB")
    m.panier(28.6, 3.0, 0, "Foliage", 1.6), m.caisse(-28.8, -3.0, 0, (2.0, 2.6, 1.6), 6)


# ================================================================================================= officine
OVERT = dict(Glass=(150, 214, 128), Stone=(104, 104, 92), Wall=(112, 104, 82), Roof=(70, 86, 76), RoofB=(58, 70, 62), Accent=(84, 70, 98))
FOSSE = (-4.0, 4.0, -1.0, 7.0)


@lieu("officine_ysme", "Officine de l'apothicaire : haute tour à trois étages d'étagères, grand alambic au milieu, feu de vase vert sous la grille.",
      46, 38, visitable=True, interieur="officine_ysme_interieur", couleurs=OVERT, tri=55000)
def officine(m):
    C.debut(m)
    t = 1.2
    X0, X1, Y0, Y1, HM = -13.0, 13.0, -11.0, 14.0, 31.0
    x0f, x1f, y0f, y1f = FOSSE
    # socle : quatre dalles autour de la fosse, qui descend
    for a, b, c, d in ((X0 - .6, x0f, Y0 - .6, Y1 + .6), (x1f, X1 + .6, Y0 - .6, Y1 + .6), (x0f, x1f, Y0 - .6, y0f), (x0f, x1f, y1f, Y1 + .6)):
        m.bx("Stone", a, c, -3.0, b - a, d - c, 3.05)
        m.col(((a + b) / 2, (c + d) / 2, -.5), (b - a, d - c, 1.1))
    m.bx("Charbon", x0f - .3, y0f - .3, -4.2, x1f - x0f + .6, y1f - y0f + .6, .4)
    porte = (-3.5, 3.5, 0, 10)
    fen = [(-10.6, -6.6, 3.6, 8.6), (6.6, 10.6, 3.6, 8.6), (-10.0, -6.2, 14, 19), (-1.9, 1.9, 14, 19.6), (6.2, 10.0, 14, 19), (-7.0, -3.4, 23.6, 27.8), (3.4, 7.0, 23.6, 27.8)]
    cote = [(-5.6, -1.8, 14, 19), (3.0, 6.8, 23.6, 27.8)]
    m.faces(X0, X1, Y0, Y1, lambda a, b, o: m.mur_c("Stone", a, b, 0, 11.0, t, o, "Wall"), f=[porte, *fen], b=[(-2, 2, 3.6, 8.6)], d=cote, g=cote, t=t)
    m.faces(X0, X1, Y0, Y1, lambda a, b, o: m.mur_c("Wall", a, b, 11.0, HM, t, o, "Wall"), f=fen, b=[(-2, 2, 23.6, 27.8)], d=cote, g=cote, t=t)
    m.faces(X0, X1, Y0, Y1, lambda a, b, o: (m.pan_bois(a, b, 11.0, 21.0, o, 4.4, w=.7), m.pan_bois(a, b, 21.0, HM, o, 3.4, w=.6)), f=fen,
            b=[(-2, 2, 23.6, 27.8)], d=cote, g=cote, t=t)
    with m.a(0, Y0):
        for o in fen:
            m.vitre(*o, t, volets=None, dedans=o[2] < 12, carreaux=(2, 3))
        m.porte(*porte, t, gond=-1, lanterne=False, style="losange")
        m.potence_lotus(-5.0, 0, 10.0, 1.6), m.potence_lotus(5.0, 0, 10.0, 1.6)
        if not m.lod:
            m.soubassement(X0, -3.6, 2.2, .5), m.soubassement(3.6, X1, 2.2, .5)
    with m.a(0, Y1, 0, 180):
        m.vitre(-2, 2, 23.6, 27.8, t, volets=None)
    for x, rz in ((X1, 90), (X0, -90)):
        with m.a(x, 0, 0, rz):
            for o in cote:
                m.vitre(*((o[0], o[1]) if rz > 0 else (-o[1], -o[0])), *o[2:], t, volets=None)
    m.angles(X0, X1, Y0, Y1, 0, HM, 1.3)
    for z in (11.0, 21.0, HM):
        m.ceinture(X0, X1, Y0, Y1, z, .9)
    # toit pointu à coyau, pignon sur rue
    PO = [(-16.4, 29.4), (-11.0, 33.6), (-5.6, 40.4), (0, 48.6)]
    with m.a(0, 0, 0, 90):
        m.bardeaux(Y0 - 2.6, Y1 + 2.0, PO, rang=1.9, larg=1.8), m.bardeaux(Y1 + 2.0, Y0 - 2.6, [(-y, z) for y, z in PO], rang=1.9, larg=1.8)
        m.faitage((Y0 - 2.7, 0, 49.35), (Y1 + 2.1, 0, 49.35), 1.1, 1.4)
    for y, s in ((Y0, 1), (Y1, -1)):
        P = [(X0, HM), (X1, HM), (X1, 32.0), (11.0, 33.6), (5.6, 40.4), (0, 48.6), (-5.6, 40.4), (-11.0, 33.6), (X0, 32.0)]
        m.bardage("Wall", P, y if s > 0 else y - t, t)
        for i in range(5):
            a = HM + 3.4 * i
            w = 13 if a < 33 else lerp(11, 0, (a - 33.6) / 15)
            m.col((0, y + s * t / 2, a + 1.7), (max(2, 2 * w), t, 3.4))
        with m.a(0, y + (0 if s > 0 else .06)):
            Y = -.14 * s
            for a, b in (((0, HM), (0, 47.6)), ((X0 + 2, HM), (0, 40.0)), ((X1 - 2, HM), (0, 40.0)), ((-7.0, 37.4), (7.0, 37.4))):
                m.poutre("Wood", (a[0], Y, a[1]), (b[0], Y, b[1]), .55, .28, haut=(0, 1, 0))
        for k in (-1, 1):
            for a, b in zip(PO, PO[1:]):
                m.poutre("Wood", (k * -a[0], y - s * 2.2, a[1] + .3), (k * -b[0], y - s * 2.2, b[1] + .3), .45, 1.0)
    with m.a(0, Y0):
        m.anneau("Cuivre", (0, -.6, 34.6), 2.4, .35, 16, 5, "Y")
        m.tour("Glass", [(.02, -.1), (2.2, -.1), (2.2, .2), (.02, .2)], 16, 0, -.5, 34.6, m=Matrix.Rotation(math.pi / 2, 4, "X"))
        for k in range(4):
            a = TAU * k / 8
            m.poutre("Trim", (-2.3 * math.cos(a), -.8, 34.6 - 2.3 * math.sin(a)), (2.3 * math.cos(a), -.8, 34.6 + 2.3 * math.sin(a)), .14)
    m.lumiere(0, Y0 - 2, 34.6, 18, 1.2, (150, 240, 130))
    # les deux ailes basses
    for s in (-1, 1):
        a, b = sorted((s * 13.0, s * 21.2))
        m.faces(a, b, -6.0, 11.0, lambda p, q, o: m.mur_planches(p, q, 0, 10.0, o, .8, "Wood"),
                f=[(a + 2.6, b - 2.6, 3.4, 7.4)], d=[(.6, 4.4, 3.4, 7.4)] if s > 0 else [], g=[(.6, 4.4, 3.4, 7.4)] if s < 0 else [], t=.8)
        with m.a(0, -6.0):
            m.vitre(a + 2.6, b - 2.6, 3.4, 7.4, .8, volets="Accent")
        with m.a(s * 21.2, 0, 0, 90 * s):
            m.vitre(*((.6, 4.4) if s > 0 else (-4.4, -.6)), 3.4, 7.4, .8, volets=None)
        m.angles(a, b, -6.0, 11.0, -.2, 10.0, .8)
        with m.a(0, 0, 0, 90 * s):                                     # appentis : de l'égout (dehors) au mur de la tour
            m.bardeaux(*((-7.6, 12.6) if s > 0 else (-12.6, 7.6)), [(-22.4, 9.4), (-12.8, 17.0)], rang=1.7, larg=1.7)
        for y, k in ((-6.0, 1), (11.0, -1)):
            P = [(a, 10.0), (b, 10.0), (b, 10.0 + (6.4 if s < 0 else .3)), (a, 10.0 + (6.4 if s > 0 else .3))]
            m.bardage("Wall", P, y if k > 0 else y - .6, .6)
            m.col(((a + b) / 2, y + k * .3, 12.0), (b - a, .6, 4.0))
    # cheminées de cuivre et tuyaux
    for x, y, z0, z1, r, v in ((-7.0, 6.0, 38.0, 54.0, 1.1, True), (7.6, 2.0, 37.0, 51.0, .85, False), (18.0, 6.0, 12.0, 24.0, .8, False)):
        m.fumee_pot(x, y, z0, z1, r, verte=v, cle="Cuivre")
    for x, pts in ((-1, [(-13.2, -9.0, 24.0), (-14.0, -9.6, 24.0), (-14.0, -9.6, 14.0), (-17.0, -8.0, 14.0), (-17.0, -6.2, 12.0)]),
                   (1, [(13.2, -8.0, 27.0), (14.0, -9.4, 27.0), (14.0, -11.4, 24.0), (14.0, -11.4, 9.0), (15.0, -6.4, 6.0)])):
        m.tube("Cuivre", pts, .42, 6)
        for p in pts[1:-1]:
            m.tour("Trim", [(.56, -.2), (.56, .2)], 8, *p)
    # dehors : jarres et herbes qui sèchent
    for x, y, e in ((-18.0, -9.0, 2.2), (-15.4, -10.4, 1.7), (17.0, -9.4, 2.4), (20.0, -8.0, 1.6)):
        jarre(m, x, y, 0, e, "Cuivre")
        m.bloc(x, y, 0, .9 * e, .72 * e, .72 * e)
    m.tonneau(11.0, -13.6), m.caisse(-10.4, -13.4, 0, (2.6, 2.0, 1.6), -12), m.panier(-8.0, -13.8, 0, "Foliage", 1.5)
    if not m.lod:
        for s in (-1, 1):
            m.poutre("Wood", (s * 13.6, -8.0, 8.6), (s * 21.0, -8.0, 8.6), .3)
            m.pendus(s * 17.3, -8.0, 8.4, 6.6, "herbes", 6)
            m.poutre("Wood", (s * 21.0, -8.0, 8.6), (s * 21.0, -6.0, 8.6), .25)
    m.lumiere(0, -13, 8, 22, .8)


@interieur("officine_ysme", "Intérieur de l'officine : grand alambic sur la fosse au feu vert, galeries de bocaux sur trois étages, établi.",
           couleurs=dict(Fiole=(112, 180, 140)))
def officine_int(m):
    x0f, x1f, y0f, y1f = FOSSE
    cx, cy = 0.0, 3.0
    # fosse, feu vert, grille
    for i in range(16):
        m.pierre("Charbon" if i % 3 else "VertVase", (cx + m.u(-2.6, 2.6), cy + m.u(-2.6, 2.6), -3.4), (1.2, 1.1, .7), m.u(0, 90))
    for i in range(9):
        a = TAU * i / 9
        m.langue("VertVase", cx + 2.2 * math.cos(a), cy + 2.2 * math.sin(a), -3.5, m.u(1.4, 3.0), .45)
    for k in range(9):
        m.bc("Trim", x0f + .5 + k * .9, cy, -.12, .26, y1f - y0f + .2, .24)
    for y in (y0f + .1, cy, y1f - .1):
        m.bc("Trim", cx, y, -.14, x1f - x0f + .2, .3, .22)
    m.col((cx, cy, -.5), (x1f - x0f + .2, y1f - y0f + .2, 1.0))
    m.lumiere(cx, cy, -1.4, 22, 2.6, (120, 255, 120))
    # le grand alambic
    for k in range(4):
        a = TAU * (k + .5) / 4
        m.poutre("Trim", (cx + 3.6 * math.cos(a), cy + 3.6 * math.sin(a), 0), (cx + 2.4 * math.cos(a), cy + 2.4 * math.sin(a), 4.0), .55)
    m.tour("Cuivre", [(.4, 2.4), (2.4, 2.9), (3.4, 4.4), (3.5, 6.2), (2.8, 8.0), (1.5, 9.2), (1.2, 10.4), (1.9, 11.4), (2.0, 12.4), (1.2, 13.4), (.3, 13.8)], 20, cx, cy)
    for z, r in ((4.4, 3.45), (6.2, 3.55), (10.4, 1.24)):
        m.anneau("Trim", (cx, cy, z), r, .16, 22, 4)
    m.tour("VertVase", [(.05, -.05), (.75, -.02), (.75, .2), (.05, .25)], 12, cx, cy - 3.45, 5.8, m=Matrix.Rotation(math.pi / 2, 4, "X"))
    m.anneau("Trim", (cx, cy - 3.6, 5.8), .85, .16, 12, 4, "Y")
    m.bloc(cx, cy, 0, 9.0, 5.6, 5.6)
    cou = [(cx, cy, 13.6), (cx + .4, cy, 15.4), (cx + 2.4, cy, 16.0), (cx + 5.0, cy, 14.6), (cx + 7.0, cy + .6, 12.0)]
    m.tube("Cuivre", cou, .45, 7)
    serp = [(cx + 7.0 + 1.3 * math.cos(i * .9), cy + .6 + 1.3 * math.sin(i * .9), 12.0 - i * .22) for i in range(29)]
    m.tube("Cuivre", serp, .24, 5)
    m.tour("WoodB", [(2.2, 0), (2.4, 2.6), (2.1, 2.6), (1.9, .4)], 12, cx + 7.0, cy + .6)
    m.tube("Cuivre", [serp[-1], (cx + 6.4, cy - 1.6, 4.6), (cx + 5.6, cy - 3.0, 3.0)], .2, 5)
    m.tour("Fiole", [(.5, 0), (1.0, .5), (.9, 1.3), (.3, 1.8), (.35, 2.4)], 10, cx + 5.6, cy - 3.0, 0)
    m.bloc(cx + 6.6, cy - .2, 0, 3.0, 4.6, 6.6)
    # galeries et leurs étagères : fond et côtés
    for z in (11.0, 21.0):
        for a, b, c, d in ((-11.8, -8.2, -9.8, 12.8), (8.2, 11.8, -9.8, 12.8), (-8.2, 8.2, 9.2, 12.8)):
            m.bx("WoodB", a, c, z - .5, b - a, d - c, .5)
            m.col(((a + b) / 2, (c + d) / 2, z - .25), (b - a, d - c, .5))
        m.garde_corps((-8.2, -9.6), (-8.2, 9.2), 3.4, z), m.garde_corps((8.2, -9.6), (8.2, 9.2), 3.4, z), m.garde_corps((-8.2, 9.2), (8.2, 9.2), 3.4, z)
        for x in (-8.4, 8.4):
            for y in (-9.4, 9.2):
                m.poutre("Wood", (x, y, z - 10.0 if z == 11 else z - 9.8), (x, y, z - .4), .6)
    for i, z in enumerate((2.6, 13.0, 23.0)):
        d = .8 if not m.lod else .4
        rayon(m, -10.8, 10.8, 12.8, z, 3, 1.9, 1.1, d * .8)
        with m.a(-11.8, 1.5, 0, 90):
            rayon(m, -9.6, 9.6, 0, z, 2 if i == 0 else 3, 1.9, 1.1, d * .6)
        with m.a(11.8, 1.5, 0, -90):
            rayon(m, -9.6, 9.6, 0, z, 2 if i == 0 else 3, 1.9, 1.1, d * .6)
        m.bloc(0, 12.3, z - .2, z + 5, 21.6, 1.1)
    for x in (-11.2, 11.2):
        m.bloc(x, 1.5, 0, 8.0, 1.2, 19.2)
    m.echelle((-6.4, 7.4, 0), (-8.0, 7.4, 11.2), 1.8, 10)
    m.echelle((6.4, 7.4, 11.0), (8.0, 7.4, 21.2), 1.8, 9)
    # établi, mortiers, livres, paniers
    m.table(-8.6, -6.0, 6.0, 2.8, 90, 3.2)
    for i, y in enumerate((-8.0, -6.4, -4.4)):
        (jarre(m, -8.6, y, 3.2, 1.3, "Fiole") if i != 1 else m.tour("StoneB", [(.4, 0), (.75, .8), (.6, .8), (.3, .3)], 10, -8.6, y, 3.2))
    m.bougie(-9.2, -5.2, 3.2)
    for i in range(4):
        m.bc(("AccentB", "Accent", "Cuir", "Accent")[i], -8.4, -3.4, 3.35 + i * .28, 1.4, 1.0, .25, i * 13)
    m.fauteuil(8.8, -6.6, 0, -50)
    m.panier(9.6, -2.6, 0, "Foliage", 1.6), m.sac(-9.8, 6.0, 0, 1.2, "FoliageB"), m.coffre(9.6, .6, 0, 90)
    m.poutre("Trim", (-4.0, -5.0, 28.0), (-4.0, -5.0, 10.6), .1), m.lotus(-4.0, -5.0, 10.6, 24)
    m.poutre("Trim", (4.0, -2.0, 30.0), (4.0, -2.0, 23.0), .1), m.lotus(4.0, -2.0, 23.0, 26)
    m.poutre("Wood", (-12.0, -5.0, 28.0), (12.0, -5.0, 28.0), .6), m.poutre("Wood", (-12.0, -2.0, 30.0), (12.0, -2.0, 30.0), .6)
    m.plafond(-11.8, 11.8, -9.8, 12.8, 31.2, 6.0, .7, col=False)
    m.point("apothicaire", -6.0, -5.0, 0), m.point("alambic", -.5, -3.0, 0)


# ================================================================================================= poste de la levée
def raquette(m, x, y, z, a=0.0):
    """Raquette à vase : cerceau allongé et tressage, contre un mur en +Y."""
    with m.a(x, y, z, 0, Matrix.Rotation(math.radians(a), 4, "Y")):
        P = [(.95 * math.cos(TAU * i / 10), 0, 1.7 * math.sin(TAU * i / 10)) for i in range(11)]
        m.tube("WoodB", P, .13, 4)
        for k in (-.45, 0, .45):
            m.poutre("Paille", (k, 0, -1.45 + abs(k)), (k, 0, 1.45 - abs(k)), .08)
        for k in (-.9, -.3, .3, .9):
            m.poutre("Paille", (-.8, 0, k), (.8, 0, k), .08)
        m.bc("Cuir", 0, -.08, -.1, .9, .14, .35)


@lieu("poste_de_la_levee", "Poste de la Levée : corps de garde sur pieux, guet à lanterne, raquettes à prêter.", 30, 26,
      visitable=True, interieur="poste_de_la_levee_interieur", matieres={"Roof": ("Wood", "bois")})
def poste(m):
    C.debut(m)
    Z, t = 3.0, .9
    X0, X1, Y0, Y1, HM = -12.6, 3.4, -6.0, 9.0, Z + 11.0
    m.ponton(-14.3, 5.0, -8.8, 11.0, Z, 6.6, .65)
    porte = (-8.0, -2.0, Z, Z + 9)
    fen = [(-11.6, -9.2, Z + 3.6, Z + 7.6), (-.6, 2.4, Z + 3.6, Z + 7.6)]
    cote = [(-.4, 3.4, Z + 3.6, Z + 7.6)]
    m.faces(X0, X1, Y0, Y1, lambda a, b, o: m.mur_planches(a, b, Z, HM, o, t, "Wood"), f=[porte, *fen], b=[(-6.4, -2.8, Z + 3.6, Z + 7.6)], g=cote, d=cote, t=t)
    with m.a(0, Y0):
        for o in fen:
            m.vitre(*o, t, dedans=True, volets=None)
        m.porte(*porte, t, gond=-1, lanterne=False)
        m.potence_lotus(-.9, 0, Z + 9.4, 1.0)
    with m.a(0, Y1, 0, 180):
        m.vitre(2.8, 6.4, Z + 3.6, Z + 7.6, t, dedans=True, volets=None)
    with m.a(X0, 0, 0, -90):
        m.vitre(-3.4, .4, Z + 3.6, Z + 7.6, t, dedans=True)
    with m.a(X1, 0, 0, 90):
        m.vitre(*cote[0], t, dedans=True, volets=None)
    m.angles(X0, X1, Y0, Y1, Z - .3, HM, 1.0)
    m.ceinture(X0, X1, Y0, Y1, HM - .1, .75)
    AV = [(-8.4, HM - .6), (-3.6, HM + 4.6), (1.5, HM + 10.0)]
    AR = [(11.4, HM - .6), (6.6, HM + 4.6), (1.5, HM + 10.0)]
    m.bardeaux(X0 - 1.6, X1 + 1.0, AV, rang=1.6, larg=1.6), m.bardeaux(X1 + 1.0, X0 - 1.6, AR, rang=1.6, larg=1.6)
    m.faitage((X0 - 1.7, 1.5, HM + 10.75), (X1 + 1.1, 1.5, HM + 10.75), 1.1, 1.0)
    for x, rz in ((X0, -90), (X1, 90)):
        m.pignon_profil("WoodB", AV, HM, x, rz, t, AR, (Y0, Y1))
    for P in (AV, AR):
        for a, b in zip(P, P[1:]):
            m.poutre("Wood", (X0 - 1.5, a[0], a[1] + .3), (X0 - 1.5, b[0], b[1] + .3), .4, .9)
    # escalier et garde-corps
    m.montee((-5.0, -12.6, 0), (-5.0, -8.6, Z), 5.0)
    m.rambarde((-14.0, -8.6, Z), (-7.8, -8.6, Z), 3.2), m.rambarde((-2.2, -8.6, Z), (4.7, -8.6, Z), 3.2)
    m.rambarde((-14.0, -8.6, Z), (-14.0, 10.7, Z), 3.2), m.rambarde((-14.0, 10.7, Z), (4.7, 10.7, Z), 3.2)
    # râtelier à raquettes, à gauche de la porte et sur le flanc
    m.poutre("Wood", (-14.0, -6.6, Z + 6.6), (-9.4, -6.6, Z + 6.6), .3)
    for i in range(3):
        raquette(m, -13.2 + i * 1.6 if i else -13.4, -6.7, Z + 4.4 - (.3 if i else 0), m.u(-9, 9))
    m.poutre("Wood", (-14.0, -6.6, Z), (-14.0, -6.6, Z + 6.8), .35)
    m.point("raquettes", -11.6, -7.8, Z)
    # le guet : quatre longs poteaux, plate-forme, lanterne
    cx, cy = 9.4, 1.0
    pied = [(cx + i * 4.6, cy + j * 4.6) for i in (-1, 1) for j in (-1, 1)]
    tete = [(cx + i * 3.0, cy + j * 3.0) for i in (-1, 1) for j in (-1, 1)]
    for (a, b), (c, d) in zip(pied, tete):
        m.rond("Rondin", (a, b, -3.0), (c, d, 32.0), .62, .45, 8, None)
        m.pierre("Stone", (a, b, -.4), (1.9, 1.9, 2.2), m.u(0, 60), .06)
        for k in range(3):
            q = k / 3
            m.bloc(lerp(a, c, q + 1 / 6), lerp(b, d, q + 1 / 6), 32 * q, 32 * (q + 1 / 3), 1.1, 1.1)
    for k, z in enumerate((1.0, 11.0, 21.0)):
        def pt(i, zz):
            q = (zz + 3) / 35
            return (lerp(pied[i][0], tete[i][0], q), lerp(pied[i][1], tete[i][1], q), zz)
        for i, j in ((0, 1), (1, 3), (3, 2), (2, 0)):
            m.rond("Wood", pt(i, z), pt(j, z + 9.4), .2, .17, 6, None), m.rond("Wood", pt(j, z), pt(i, z + 9.4), .2, .17, 6, None)
            m.rond("Rondin", pt(i, z + 10), pt(j, z + 10), .25, .23, 6, None)
    ZP = 32.0
    m.tablier(cx - 4.4, cx + 4.4, cy - 4.4, cy + 4.4, ZP, larg=1.3, solives=True)
    for a, b in (((-4.2, -4.2), (4.2, -4.2)), ((4.2, -4.2), (4.2, 4.2)), ((4.2, 4.2), (-4.2, 4.2)), ((-4.2, 4.2), (-4.2, -4.2))):
        m.garde_corps((cx + a[0], cy + a[1]), (cx + b[0], cy + b[1]), 3.6, ZP, croix=True)
    for i in (-1, 1):
        for j in (-1, 1):
            m.poutre("Wood", (cx + i * 3.6, cy + j * 3.6, ZP), (cx + i * 3.6, cy + j * 3.6, ZP + 8.4), .55)
    m.croupe(cx - 3.6, cx + 3.6, cy - 3.6, cy + 3.6, ZP + 8.4, ZP + 13.4, 1.6, rang=1.3, larg=1.3)
    m.poutre("Wood", (cx, cy, ZP + 12.8), (cx, cy, ZP + 15.6), .35, fin=.5)
    m.poutre("Trim", (cx, cy, ZP + 9.0), (cx, cy, ZP + 6.6), .12)
    m.tour("Trim", [(.2, 6.5), (1.5, 5.8), (1.55, 5.6)], 8, cx, cy, ZP)
    m.tour("Lotus", [(.7, 3.5), (1.25, 4.3), (1.2, 5.2), (.8, 5.6)], 10, cx, cy, ZP)
    m.tour("Trim", [(.3, 3.1), (.9, 3.4), (.9, 3.55)], 8, cx, cy, ZP)
    for k in range(6):
        a = TAU * k / 6
        m.poutre("Trim", (cx + 1.35 * math.cos(a), cy + 1.35 * math.sin(a), ZP + 3.4), (cx + 1.35 * math.cos(a), cy + 1.35 * math.sin(a), ZP + 5.7), .12)
    m.lumiere(cx, cy, ZP + 4.4, 60, 2.2, (255, 160, 190))
    m.echelle((cx, cy - 6.8, 0), (cx, cy - 4.3, ZP + .2), 1.8, 24 if not m.lod else 8)
    m.point("echelle_guet", cx, cy - 8.0, 0), m.point("lumiere_guet", cx, cy, ZP)
    # barrière et abords
    m.poteau(3.0, -11.6, -.2, 3.6, .7, socle=False), m.poteau(14.0, -11.6, -.2, 2.6, .5, socle=False)
    n = 8
    for i in range(n):
        m.poutre("Blanc" if i % 2 else "AccentB", (3.0 + 11.4 * i / n, -12.0, 3.0), (3.0 + 11.4 * (i + 1) / n, -12.0, 3.0), .45)
    m.col((8.6, -12.0, 3.0), (11.4, .5, .6))
    m.tonneau(12.8, 9.6), m.caisse(-12.4, -11.2, 0, (2.4, 1.8, 1.5), 8)


@interieur("poste_de_la_levee", "Corps de garde : table de quart, châlits, râtelier à perches, poêle, raquettes de rechange.")
def poste_int(m):
    Z = 3.0
    m.lit(-9.8, 4.6, Z, 0, 7.0, 3.6, "Accent")
    m.lit(-5.4, 4.6, Z, 0, 7.0, 3.6, "AccentB")
    m.table(-.4, -2.0, 5.0, 2.6, 90, 3.0, Z)
    m.banc(1.6, -2.0, 4.6, 90, z=Z) if "z" in S.Modele.banc.__code__.co_varnames else m.tabouret(1.6, -2.0, Z)
    m.tabouret(-2.8, -1.4, Z)
    m.bougie(-.4, -1.0, Z + 3.0), m.chope(-.6, -3.2, Z + 3.0), m.bol(-.2, -2.2, Z + 3.0)
    for i in range(5):                                                  # perches au râtelier
        y = 3.2 + i * .95
        m.poutre("WoodB", (1.7, y, Z), (2.3, y, Z + 8.0), .2)
        m.tour("Trim", [(.02, 0), (.2, .2), (.02, .9)], 6, 2.33, y, Z + 8.0)
    m.poutre("Wood", (1.9, 2.6, Z + 5.0), (1.9, 7.6, Z + 5.0), .3)
    m.bloc(1.9, 5.2, Z, Z + 8.0, 1.0, 5.0)
    m.tour("Charbon", [(.5, 0), (.6, .4), (1.1, .6), (1.2, 2.2), (.8, 2.7), (.4, 2.9)], 10, -10.6, -3.4, Z)
    m.tour("Trim", [(.34, 0), (.34, 8.2)], 8, -10.6, -3.4, Z + 2.8)
    m.bx("Glow", -9.45, -3.9, Z + .9, .12, 1.0, .6)
    m.bloc(-10.6, -3.4, Z, Z + 3.0, 2.3, 2.3)
    m.lumiere(-9.0, -3.4, Z + 1.6, 14, 1.0, (255, 150, 70))
    for x in (-3.6, -1.8):
        raquette(m, x, 7.9, Z + 6.0, m.u(-8, 8))
    m.coffre(-11.0, .6, Z, 90, (2.6, 1.5, 1.5))
    m.plafond(-11.8, 2.6, -5.2, 8.2, Z + 11.2, 4.0, .6, col=False)
    m.poutre("Trim", (-4.6, .6, Z + 10.6), (-4.6, .6, Z + 9.4), .1), m.lotus(-4.6, .6, Z + 9.4, 24)
    m.point("garde", -3.4, -3.0, Z), m.point("lit", -7.6, -.2, Z)


# ================================================================================================= maison sans pont
@lieu("maison_sans_pont", "Seule sur son îlot : volets cloués, porte close, un bol propre et plein sur la marche. Ni pont ni ponton.", 34, 30,
      couleurs=dict(Wall=(96, 92, 80), WoodB=(92, 84, 72), Wood=(58, 50, 42), Roof=(70, 72, 60), Accent=(52, 56, 52), _mousse=.4), matieres={"Roof": ("Wood", "bois")})
def sans_pont(m):
    C.debut(m)
    t = 1.0
    X0, X1, Y0, Y1, HM = -10.5, 10.5, -8.0, 10.5, 17.0
    m.fondation(X0, X1, Y0, Y1, .5, .5)
    porte = (-3.2, 3.2, .5, 10.0)
    fen = [(-8.4, -5.0, 4.4, 9.0), (5.0, 8.4, 4.4, 9.0), (-8.0, -4.6, 11.6, 15.4), (4.6, 8.0, 11.6, 15.4)]
    m.faces(X0, X1, Y0, Y1, lambda a, b, o: m.mur_c("Wall", a, b, .5, HM, t, o), f=[porte, *fen], b=[(-2, 2, 6, 11)], d=[(0, 4, 6, 11)], g=[(0, 4, 6, 11)], t=t)
    m.faces(X0, X1, Y0, Y1, lambda a, b, o: (m.pan_bois(a, b, .5, 10.6, o, 3.8), m.pan_bois(a, b, 10.6, HM, o, 3.0, w=.45)),
            f=[porte, *fen], b=[(-2, 2, 6, 11)], d=[(0, 4, 6, 11)], g=[(0, 4, 6, 11)], t=t)

    def clouee(o):
        x0, x1, z0, z1 = o
        m.bx("Charbon", x0, .3, z0, x1 - x0, .2, z1 - z0)
        for k in range(3):
            z = lerp(z0 + .5, z1 - .5, k / 2)
            d = m.u(-.5, .5)
            m.poutre("WoodB", (x0 - .5, -.25, z - d), (x1 + .5, -.25, z + d), .2, .95, haut=(0, 0, 1))
    with m.a(0, Y0):
        for o in fen[:3]:
            clouee(o)
        m.vitre(*fen[3], t, volets=None, auvent=True, lumiere=True)
        m.porte(*porte, t, dedans=False, lanterne=False, cle="Accent", style="clous", seuil=False)
    with m.a(0, Y1, 0, 180):
        clouee((-2, 2, 6, 11))
    with m.a(X1, 0, 0, 90):
        clouee((0, 4, 6, 11))
    with m.a(X0, 0, 0, -90):
        clouee((-4, 0, 6, 11))
    m.angles(X0, X1, Y0, Y1, 0, HM, 1.2)
    m.ceinture(X0, X1, Y0, Y1, HM - .1, .9)
    # grand toit de travers : la pointe n'est pas au milieu
    xp = 2.6
    with m.a(0, 0, 0, 90):
        G = [(14.6, 14.0), (9.0, 21.0), (-xp, 36.0)]                    # y local = -x
        D_ = [(-13.6, 15.4), (-9.0, 23.0), (-xp, 36.0)]
        m.bardeaux(Y0 - 2.4, Y1 + 1.8, D_, rang=1.8, larg=1.7), m.bardeaux(Y1 + 1.8, Y0 - 2.4, G, rang=1.8, larg=1.7)
        m.faitage((Y0 - 2.5, -xp, 36.7), (Y1 + 1.9, -xp, 36.7), 1.0, 1.3)
    DR = [(-y, z) for y, z in D_]                                      # profils en x du monde
    GA = [(-y, z) for y, z in G]
    for y, s in ((Y0, 1), (Y1, -1)):
        P = [(X0, HM), (X1, HM), (X1, 20.0), (9.0, 23.0), (xp, 36.0), (-9.0, 21.0), (X0, 19.0)]
        m.bardage("WoodB", P, y if s > 0 else y - t, t)
        for i in range(5):
            a = HM + 3.6 * i
            k = max(0, (a - 20) / 16)
            x0, x1 = lerp(-10.5, xp - .5, k), lerp(10.5, xp + .5, k)
            m.col(((x0 + x1) / 2, y + s * t / 2, a + 1.8), (x1 - x0, t, 3.6))
        with m.a(0, y + (0 if s > 0 else .06)):
            x = X0 + 1.2
            while x < X1 - .6 and not m.lod:
                h = lerp(20.0, 35.4, (x - X0) / (xp - X0)) if x < xp else lerp(35.4, 20.6, (x - xp) / (X1 - xp))
                m.poutre("Wood", (x, -.14 * s, HM), (x, -.14 * s, h - .6), .26)
                x += 1.5
        for prof in (DR, GA):
            for a, b in zip(prof, prof[1:]):
                m.poutre("Wood", (a[0], y - s * 2.0, a[1] + .3), (b[0], y - s * 2.0, b[1] + .3), .45, 1.0, g=.06)
        m.poutre("Wood", (xp - .2, y - s * 2.0, 35.6), (xp - 2.0, y - s * 2.1, 39.4), .4, .6, fin=.4)
        m.poutre("Wood", (xp + .2, y - s * 2.0, 35.6), (xp + 1.6, y - s * 2.1, 38.6), .4, .6, fin=.4)
    with m.a(0, Y0):
        clouee((xp - 1.8, xp + 1.4, 22.0, 25.6))
    # cheminée penchée, sans fumée
    z, i = 16.0, 0
    while z < 38.4:
        m.bc("Stone", -6.4 - i * .09, 5.0, z + .75, 3.0 - i * .04, 3.0 - i * .04, 1.55, m.u(-6, 6), .06)
        z, i = z + 1.5, i + 1
    m.bc("StoneB", -6.4 - i * .09, 5.0, z + .2, 3.2, 3.2, .45)
    m.bloc(-7.0, 5.0, 16, 39, 3.0, 3.0)
    # auvent de porte tordu
    m.bardeaux(-5.6, 5.6, [(-11.6, 11.2), (-8.0, 13.2)], rang=1.3, larg=1.4, nv=2)
    for s in (-1, 1):
        m.poutre("Wood", (s * 4.8, -8.1, 9.0), (s * 4.8, -11.0, 11.2), .35)
    # marches de pierre et le bol, à côté de la porte sans la boucher
    for i, (y, z) in enumerate(((-9.4, .5), (-11.2, .2), (-13.0, -.05))):
        m.bc("StoneB", m.u(-.2, .2), y, z - .5, 8.0 + i * .8, 1.9, 1.0, m.u(-2, 2), .06)
        m.bloc(0, y, -1.0, z, 8.0 + i * .8, 1.9)
    m.tour("Blanc", [(.45, 0), (.95, .35), (1.2, .95), (1.08, .95), (.85, .45), (.02, .35)], 18, 2.9, -9.6, .5)
    m.tour("Eau", [(.02, .8), (1.06, .82), (1.0, .76), (.02, .72)], 18, 2.9, -9.6, .5)
    m.point("bol", 2.9, -9.6, 1.5)
    m.lumiere(2.9, -10.4, 2.6, 8, .5, (200, 230, 255))
    # pierres, roseaux en botte oubliés, lierre
    for x, y, r in ((-14.0, -10.0, 1.4), (13.6, -11.0, 1.1), (14.4, 8.0, 1.6), (-13.6, 11.6, 1.2), (-15.0, 2.0, .9)):
        m.rocher(x, y, -.3, r, "Stone")
    if not m.lod:
        for x0, y0, h in ((-10.7, -8.3, 16), (10.7, 10.8, 13)):
            P = [(x0 + m.u(-.4, .4), y0 + m.u(-.3, .3), h * i / 7) for i in range(8)]
            m.tube("Ecorce", P, .14, 4)
            for p in P[1:]:
                m.touffe("Foliage", p, 1.0, 12, .5)
        for k in range(3):
            m.nasse(-12.6, -5.0 + k * 1.4, .8, 3.0, .75, 80 + k * 20)


# ================================================================================================= tour aux roseaux
NM, ZT = 76, 76.0               # marches d'un stud, 18 degrés chacune


def _ang(i):
    return -90 + 18 * i


@lieu("tour_aux_roseaux", "Tour de perches liées : escalier en colimaçon, règle de crue haute de 40, grande lampe rose au sommet.", 24, 24,
      couleurs=dict(Rondin=(96, 82, 62)))
def tour(m):
    C.debut(m)
    # huit perches liées, qui se resserrent
    A = [TAU * (k + .5) / 8 for k in range(8)]

    def rayon_(z):
        return lerp(10.2, 7.2, max(0, min(1, z / ZT)))

    def P(k, z):
        r = rayon_(z)
        return Vector((r * math.cos(A[k % 8]), r * math.sin(A[k % 8]), z))
    for k in range(8):
        m.rond("Rondin", tuple(P(k, -4.0)), tuple(P(k, ZT + 3.6)), .62, .42, 8, None, 0, 4)
        m.pierre("Stone", (P(k, 0).x, P(k, 0).y, -.6), (2.2, 2.2, 2.2), m.u(0, 60), .06)
        for j in range(6):
            a, b = ZT * j / 6, ZT * (j + 1) / 6
            c = (P(k, a) + P(k, b)) / 2
            m.bloc(c.x, c.y, a, b, 1.3, 1.3)
    niveaux = [12.4 * i for i in range(1, 7)]
    for i, z in enumerate(niveaux):
        for k in range(8):
            front = k in (5, 6) and i == 0
            m.rond("Rondin", tuple(P(k, z)), tuple(P(k + 1, z)), .28, .26, 6, None)
            if not m.lod:
                m.anneau("Paille", tuple(P(k, z)), .66, .2, 8, 3)
                m.anneau("Paille", tuple(P(k, z - .45)), .66, .17, 8, 3)
            if (k + i) % 2 == 0 and not front:
                m.rond("Wood", tuple(P(k, z - 12.0)), tuple(P(k + 1, z - .4)), .17, .15, 5, None)
                m.rond("Wood", tuple(P(k + 1, z - 12.0)), tuple(P(k, z - .4)), .17, .15, 5, None)
    # mât central et escalier en colimaçon
    m.rond("Rondin", (0, 0, -4), (0, 0, ZT + 12), .85, .55, 10, "Coupe", 0, 3)
    m.bloc(0, 0, 0, ZT + 8, 1.5, 1.5)
    r0, r1 = .7, 5.4
    for i in range(NM):
        a, b = math.radians(_ang(i) - 10.5), math.radians(_ang(i) + 10.5)
        z = i + 1.0
        pts = [(r0 * math.cos(a), r0 * math.sin(a)), (r1 * math.cos(a), r1 * math.sin(a)), (r1 * math.cos(b), r1 * math.sin(b)), (r0 * math.cos(b), r0 * math.sin(b))]
        m.hexa("WoodB", [(x, y, z - .35) for x, y in pts], [(x, y, z) for x, y in pts])
        c = math.radians(_ang(i))
        rc = (r0 + r1) / 2
        m.col((rc * math.cos(c), rc * math.sin(c), z - .25), (r1 - r0, 2 * rc * math.tan(math.radians(9.5)), .5), _ang(i))
        q = (r1 - .15) * math.cos(c), (r1 - .15) * math.sin(c)
        if not m.lod or i % 3 == 0:
            m.poutre("Wood", (q[0], q[1], z - .2), (q[0], q[1], z + 3.3), .2)
        if i < NM - 1:
            d = math.radians(_ang(i + 1))
            m.poutre("Paille", (q[0], q[1], z + 3.1), ((r1 - .15) * math.cos(d), (r1 - .15) * math.sin(d), z + 4.1), .22)
        if i > 1:                                                       # garde-fou du dehors
            m.col((5.65 * math.cos(c), 5.65 * math.sin(c), z + 1.7), (.3, 2.0, 3.4), _ang(i))
    # plate-forme : anneau de planches, percé au-dessus des dernières marches
    for k in range(20):
        i = NM + k
        ouvert = k >= 12
        a, b = math.radians(_ang(i) - 9.2), math.radians(_ang(i) + 9.2)
        for ri, re in (((5.9, 9.0),) if ouvert else ((.8, 9.0),)):
            pts = [(ri * math.cos(a), ri * math.sin(a)), (re * math.cos(a), re * math.sin(a)), (re * math.cos(b), re * math.sin(b)), (ri * math.cos(b), ri * math.sin(b))]
            m.hexa("WoodB", [(x, y, ZT - .45) for x, y in pts], [(x, y, ZT + m.u(-.02, 0)) for x, y in pts])
            c = math.radians(_ang(i))
            rc = (ri + re) / 2
            m.col((rc * math.cos(c), rc * math.sin(c), ZT - .5), (re - ri, 2 * rc * math.tan(math.radians(9)) + .1, 1), _ang(i))
    for k in range(20):
        a, b = math.radians(18 * k), math.radians(18 * (k + 1))
        p, q = (8.7 * math.cos(a), 8.7 * math.sin(a)), (8.7 * math.cos(b), 8.7 * math.sin(b))
        m.poutre("Wood", (*p, ZT), (*p, ZT + 3.7), .35)
        m.poutre("Wood", (*p, ZT + 3.5), (*q, ZT + 3.5), .3)
        m.poutre("WoodB", (*p, ZT + 1.8), (*q, ZT + 1.8), .2)
        m.col(((p[0] + q[0]) / 2, (p[1] + q[1]) / 2, ZT + 1.8), (.35, 2.8, 3.6), 18 * k + 9)
    # chapeau de roseau et grande lampe
    for k in (0, 2, 4, 6):
        m.rond("Rondin", tuple(P(k, ZT)), (7.0 * math.cos(A[k]), 7.0 * math.sin(A[k]), ZT + 9.4), .42, .34, 7, None)
    prof = [(9.6, ZT + 9.0), (6.6, ZT + 11.6), (3.2, ZT + 14.6), (.25, ZT + 18.2)]
    m.toit_conique(0, 0, prof, rang=1.6, larg=1.5, cle="Roseau", cle2="Roseau", col=False)
    for (a, za), (b, zb) in zip(prof, prof[1:]):
        m.bloc(0, 0, za, zb, 1.5 * (a + b) / 2, 1.5 * (a + b) / 2)
    m.poutre("Wood", (0, 0, ZT + 17.6), (0, 0, ZT + 19.8), .4, fin=.3)
    for k in (-1, 1):                                                   # la lampe, pendue devant et derrière le mât
        y = k * 6.6
        m.poutre("Wood", (0, 0, ZT + 9.4), (0, y, ZT + 9.4), .45)
        m.lotus(0, y, ZT + 9.2, 90 if k < 0 else 30, 2.6, .5)
    m.tour("Lotus", [(.6, 12.2 - 3.4), (1.8, 10.2), (1.7, 11.6), (.7, 12.2)], 12, 0, 0, ZT - 3.2)
    m.lumiere(0, 0, ZT + 7.5, 90, 2.4, (255, 150, 185))
    # règle de crue de 40 studs, sur son mât, à droite de l'entrée
    x, y = 6.0, -10.6
    m.rond("Rondin", (x, y + .7, -4.0), (x, y + .7, 41.5), .5, .4, 8, "Coupe", 0, 2)
    marques(m, x, y, 0, 40.0, 1.0, 1.8)
    m.bloc(x, y + .4, 0, 41.5, 1.8, 1.4)
    for z in (12.4, 24.8, 37.2):
        m.rond("Wood", (x, y + .7, z), tuple(P(6, z)), .2, .18, 5, None)
    m.point("regle_de_crue", x, y - 1.5, 0)
    # bottes de roseau au pied, sauf devant
    for k in range(8):
        a = TAU * k / 8
        if not (-2.2 < math.atan2(math.sin(a), math.cos(a)) < -.9):
            m.bottes(9.6 * math.cos(a), 9.6 * math.sin(a), 0, 2, m.u(4.4, 6.4), math.degrees(a) - 90, 8)
    m.lotus(-4.0, -9.6, 11.4, 20, 1.2, .6)
    m.point("pied_escalier", 0, -8.0, 0)
    m.point("sommet", 0, 7.2, ZT)
    m.point("veilleur", 7.0 * math.cos(math.radians(30)), 7.0 * math.sin(math.radians(30)), ZT)


VUES = [(n, a, o) for n, a, o in (
    ("auberge_croquevase", "face", False), ("auberge_croquevase", "dos", False),
    ("auberge_croquevase_interieur", "cam:17;-7.6;14;-6;5;6;17", False), ("auberge_croquevase_interieur", "cam:-10;-8;13;12;6;6;18", False),
    ("halle_aux_remedes", "face", False), ("halle_aux_remedes", "cam:-20;-30;8;2;2;7;24", False),
    ("officine_ysme", "face", False), ("officine_ysme_interieur", "cam:-3;-9.4;13;1;5;9;15", False),
    ("forge_croquevase", "autre", False), ("forge_croquevase_interieur", "cam:-7;-7.2;9;1;6;3.6;17", False),
    ("embarcadere_passeur", "face", False), ("embarcadere_passeur", "haut", False),
    ("poste_de_la_levee", "face", False), ("poste_de_la_levee_interieur", "cam:1.4;-4.6;12;-8;4;5.6;16", False),
    ("maison_sans_pont", "face", False), ("maison_sans_pont", "cam:9;-22;5.5;1;-8;5;30", False),
    ("tour_aux_roseaux", "cam:-58;-118;30;0;0;46;40", False), ("tour_aux_roseaux", "cam:-9;-26;12;0;0;12;24", False),
    ("tour_aux_roseaux", "cam:-24;-30;92;0;0;80;35", False), ("forge_croquevase", "dos", False))]

if __name__ == "__main__":
    C.lancer(2, VUES)
