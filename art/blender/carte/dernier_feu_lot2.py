"""Dernier-Feu, lot 2 : les six modèles de priorité 2 et la palissade de récupération (travée de 24, angle, porte).

Usage (depuis la racine) :
    sh tools/blender/file4.sh art/blender/carte/dernier_feu_lot2.py -- [--only a,b] [--vite]   GLB, LOD1, LOD2, vantaux, manifeste
    sh tools/blender/file4.sh art/blender/carte/dernier_feu_lot2.py -- --planche [--cases 0,3 --assembler]
    sh tools/blender/file4.sh art/blender/carte/dernier_feu_lot1.py -- --marche                essai de marche des deux lots

S'appuie sur dernier_feu_lot1.py (teintes, toiles, récupération, planche). Façade -Y, sol à z = 0, pieux à -3.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import dernier_feu_lot1 as L  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

SV, m_ = L.SV, None
MODELES = L.MODELES
MODELES.clear()
modele, nappe, rapiece, auvent, pieu, lance, lien, bouclier, drapeau = L.modele, L.nappe, L.rapiece, L.auvent, L.pieu, L.lance, L.lien, L.bouclier, L.drapeau
paillasse, natte, jarre, tronc, tas_bois, brasero, sol_camp, rochers, flamme, frange = L.paillasse, L.natte, L.jarre, L.tronc, L.tas_bois, L.brasero, L.sol_camp, L.rochers, L.flamme, L.frange
corde, piquet, gland, grille, lerp, TAU, P = L.corde, L.piquet, L.gland, L.grille, L.lerp, L.TAU, L.P


# ================================================================================================ 1. abri de lances
@modele("dernier_feu_abri_lances", "abri", "Faisceau de lances brisées, toile enroulée autour comme un cornet ; on y entre.",
        ouvert=True, porte=[0, -12, 0], marche=[(0, -5), (0, -1)])
def abri_lances(m):
    sol_camp(m, 0, 0, 24, 23)
    H = 18.0

    def r(z):
        return 10.8 * (1 - z / H) + .25

    def demi(z):
        return math.degrees(math.asin(min(.9, 3.45 / r(z))))
    ZL = 9.6
    cles = ("FeutreV", "Feutre", "Brique", "FeutreG", "Peaux")
    n = 5
    for i in range(n):                                           # bas : de part et d'autre de l'entrée
        def f(u, v, i=i):
            z = lerp(-.3, ZL + .35, v)
            a = lerp(-90 + demi(z), 270 - demi(z), (i + u) / n)
            return P(r(z) + .12 * math.sin(math.pi * u), a, z)
        nappe(m, cles[i], f, 5, 4)
        if i % 2 == 0:
            rapiece(m, f, .2, .2, .5, .3, cles[(i + 2) % 5], sens=1)
    for i in range(n):                                           # haut : les lés tournent en cornet
        def g(u, v, i=i):
            z = lerp(ZL, H, v)
            a = -90 - demi(ZL) + 360 * (i + u * 1.1 - .1) / n + 95 * v
            return P(r(z) + .08 + .3 * (1 - u) * (1 - v * .7) * min(1, v * 8), a, z)
        nappe(m, cles[(i + 2) % 5], g, 6, 6)
        if not m.lod:
            m.tube("Corde", [Vector(g(0, k / 8)) * 1.0 + Vector((0, 0, .1)) for k in range(9)], .15, 4)
            if i % 2:
                rapiece(m, g, .25, .15, .5, .2, cles[i], sens=1)
    m.tour("FeutreVB", [(r(H - 3.0) + .5, H - 3.0), (r(H - 1.5) + .4, H - 1.5), (.45, H + .35), (.03, H + .5)], 12)
    m.anneau("Corde", (0, 0, ZL + .1), r(ZL) + .3, .2, 24 if not m.lod else 10, 4)
    for i in range(9):                                           # les hampes, plusieurs brisées
        a = -90 + 40 * i + 20
        casse = i in (2, 5, 7)
        pied = Vector(P(11.3, a, -3))
        axe = Vector(P(.0, a, H - 1.2))
        haut = pied.lerp(axe, 1.0)
        bout = haut + (haut - pied).normalized() * (1.2 if casse else 3.6 + (i % 2) * 1.2)
        lance(m, tuple(pied), tuple(bout), .34, not casse, 1.4)
        if casse and not m.lod:
            for k in (-1, 0, 1):
                m.poutre("WoodB", tuple(bout - (haut - pied).normalized() * .2), tuple(bout + Vector((k * .2, .1 * k, .7 + .25 * k))), .14, fin=.2)
        if 0 < i < 8:
            x, y, _ = P(11.8, a, 0)
            rochers(m, [(x, y, 1.3)])
    lien(m, (0, 0, H - 2.0), 1.0), lien(m, (0, 0, H - .8), .7)
    for s in (-1, 1):                                            # rabats de l'entrée retenus
        m.cyl("Feutre", P(r(.3) + .2, -90 + s * (demi(0) + 3), .3), P(r(ZL) + .3, -90 + s * (demi(ZL) + 2), ZL - .4), .55, .35, 7)
        for k in (.35, .7):
            m.anneau("Corde", tuple(Vector(P(r(.3) + .2, -90 + s * (demi(0) + 3), .3)).lerp(Vector(P(r(ZL) + .3, -90 + s * (demi(ZL) + 2), ZL - .4)), k)), .58, .1, 8, 3)
    frange(m, (-3.3, -r(ZL) * .84 - .5, ZL), (3.3, -r(ZL) * .84 - .5, ZL), 9, .9, ("Crin", "Ocre", "Brique"))
    SV.col_mur_rond(m, 9.6, 0, 4.0, 24.0)
    SV.col_mur_rond(m, 7.6, 4.0, ZL, 34.0)
    SV.col_toit_rond(m, [(r(ZL), ZL), (r(14.0), 14.0), (r(H), H)])
    natte(m, 0, 1.0, 9, 9, "Peaux", "PeauxB")
    paillasse(m, -4.8, 1.8, 0, cle="Ocre"), paillasse(m, 4.8, 1.8, 0, cle="Bleu")
    jarre(m, 0, 6.6, 0, .85), m.sac(-2.6, 6.6, 0, .9), m.caisse(2.8, 6.4, 0, (2.0, 1.8, 1.5), 20)
    SV.lanterne_pendue(m, 0, .5, 9.4, 14.5, .9)
    brasero(m, 8.0, -9.6, 0, .75, 18)
    bouclier(m, (-7.6, -8.4, 1.7), 1.9, -42, 76, "PeintB")
    m.point("habitant", -4, -13, 0)


# ================================================================================================ 2. yourte grise
def affaissement(p):
    """Le côté droit du toit a cédé, et on l'a laissé ainsi."""
    k = max(0.0, (p.x - 1.0) / 10.0)
    h = max(0.0, min(1.0, (p.z - 3.5) / 7.0))
    return Vector((p.x + .35 * k * math.sin(math.pi * max(0, min(1, p.z / 11.0))), p.y, p.z - 4.2 * k * h))


@modele("dernier_feu_yourte_grise", "abri", "Yourte de feutre gris cendre, affaissée d'un côté et laissée ainsi ; portière relevée, couches dedans.",
        ouvert=True, porte=[0, -11, 0], ronde=True, marche=[(0, -4), (0, -2)])
def yourte_grise(m):
    m.deforme = affaissement
    SV.yourte(m, 10.0, 10.0, 15.6, 1.8, porte=(6.0, 9.0), feutre="FeutreG", toit="FeutreB", frise="creneaux", frise_cle="Laine",
              frange=("Crin",), pieces=12, haubans=False, cordes=9)
    m.point("habitant", -4, -13, 0)
    for a in (-35, 30, 100, 160, 215):
        x, y, _ = P(11.3, a, 0)
        corde(m, P(10.8, a, 9.2), (x, y, .4), .1), piquet(m, x, y, a)
    for a in (8, 188, 132):
        x, y, _ = P(10.9, a, 0)
        rochers(m, [(x, y, 1.3)])
    lance(m, P(13.0 - 1.2, -8, 0), P(10.4, -4, 8.2), .24, False)            # étai de fortune
    natte(m, 0, 0, 10, 10, "Feutre", "Brique", z=.3)
    paillasse(m, -5.6, 1.6, 0, z=.3, cle="Brique"), paillasse(m, 5.6, 1.4, 0, z=.3, cle="Indigo")
    m.coffre(0, 7.4, .3, 0, (3.6, 2.0, 2.0)), jarre(m, -3.6, 6.8, .3, .8)
    SV.lanterne_pendue(m, 0, 1.0, 9.0, 14.6, .9)


# ================================================================================================ 3. hutte de dalles
def mur_dalles(m, a, b, h, ep=1.6, ouv=None):
    """Mur de pierres de ruine sans mortier entre a et b (x, y) ; ouv = (début, fin, haut) le long du mur. Âme pleine derrière les joints."""
    a, b = Vector((*a, 0)), Vector((*b, 0))
    lg = (b - a).length
    d = (b - a) / lg
    rz = math.degrees(math.atan2(d.y, d.x))
    bouts = [(0, lg)] if not ouv else [(0, ouv[0]), (ouv[1], lg)]
    with m.a(a.x, a.y, 0, rz):
        for p, q in bouts:
            m.bx("Charbon", p + .1, -.3, -1.0, q - p - .2, .6, h + .7)
        if ouv:
            m.bx("Charbon", ouv[0] - .2, -.3, ouv[2] + .5, ouv[1] - ouv[0] + .4, .6, h - ouv[2] - .8)
        z, k = -.2, 0
        while z < h - .2:
            hh = min(m.u(1.1, 1.8), h - z)
            for p, q in bouts if not ouv or z < ouv[2] - .1 else [(0, lg)]:
                x = p
                while x < q - .1:
                    w = min(m.u(2.2, 4.4) if not m.lod else 6.0, q - x)
                    if q - x - w < 1.2:
                        w = q - x
                    m.pierre(("Stone", "StoneB", "StoneC", "Stone", "Craie")[m.rng.randrange(5)] if not m.lod else "Stone",
                             (x + w / 2, m.u(-.1, .1), z + hh / 2), (w * .98, ep * m.u(.9, 1.1), hh * 1.04), 0, .04)
                    x += w
            z, k = z + hh, k + 1
        for p, q in bouts:
            m.col(((p + q) / 2, 0, h / 2), (q - p, ep, h))
        if ouv:
            m.col(((ouv[0] + ouv[1]) / 2, 0, (ouv[2] + h) / 2), (ouv[1] - ouv[0], ep, h - ouv[2]))
            m.biseau("StoneB", ((ouv[0] + ouv[1]) / 2, 0, ouv[2] + .55), (ouv[1] - ouv[0] + 2.0, ep + .3, 1.1), .25)
            m.bx("StoneC", ouv[0] - .2, -ep / 2 - .2, -.4, ouv[1] - ouv[0] + .4, ep + .4, .5)


@modele("dernier_feu_hutte_dalles", "abri", "Murs de pierres de ruine empilées sans mortier, toit d'une bannière de guerre ; on y entre.",
        ouvert=True, porte=[0, -11, 0], marche=[(0, -4), (0, 0)])
def hutte_dalles(m):
    sol_camp(m, 0, 0, 23, 21.6)
    x0, x1, y0, y1, hm, hr = -9.0, 9.0, -8.0, 8.4, 10.4, 15.2
    mur_dalles(m, (x0, y0), (x1, y0), hm, ouv=(5.8, 12.2, 9.2))
    mur_dalles(m, (x1, y1), (x0, y1), hm)
    mur_dalles(m, (x1, y0 + .7), (x1, y1 - .7), hm)
    mur_dalles(m, (x0, y1 - .7), (x0, y0 + .7), hm)
    # la bannière : deux pans, bandes et lambeaux
    for s in (-1, 1):
        for i, (a, b) in enumerate(((-9.9, -6.0), (-6.0, -2.0), (-2.0, 2.0), (2.0, 6.0), (6.0, 9.9))):
            def f(u, v, s=s, a=a, b=b):
                x = lerp(a, b, u)
                y = .2 + s * lerp(10.0, 0, v)
                z = lerp(hm - .35, hr, v) - .5 * math.sin(math.pi * v) * (.4 + .6 * abs(math.sin(x * .5)))
                return (x, y, z + .28)
            cle = ("Brique", "Brique", "Ecru", "Brique", "Indigo")[i] if s < 0 else ("Brique", "Feutre", "Ecru", "Brique", "Brique")[i]
            nappe(m, cle, f, 3, 5, .3)
            if i in (1, 3):
                rapiece(m, f, .2, m.u(.2, .5), .6, .24, "FeutreV" if i == 1 else "Feutre")
        if not m.lod:
            for i in range(16):
                x = -9.6 + i * 1.28
                gland(m, (x, .2 + s * 10.0, hm - .1), m.u(.6, 1.7), ("Brique", "Ecru", "Crin")[i % 3], .34)
        m.col_rampe((0, .2 + s * 9.8, hm), (0, .2, hr + .2), 19.8, .4)
    m.cyl("Wood", (-10.8, .2, hr + .25), (10.8, .2, hr + .25), .42, .38, 8)
    for x in (-8.6, 8.6):
        for s in (-1, 1):
            m.cyl("Wood", (x, .2 + s * 8.4, hm - .2), (x, .2, hr), .28, .26, 6)

    def z_toit(y):
        return lerp(hr, hm - .35, abs(y - .2) / 10.0)
    for x in (x0 + .1, x1 - .1):                                 # pignons de toile
        for i, (a, b) in enumerate(((y0 - .5, -2.6), (-2.6, .2), (.2, 3.0), (3.0, y1 + .5))):
            nappe(m, ("FeutreG", "FeutreV", "Feutre", "FeutreB")[i], lambda u, v: (x, lerp(a, b, u), lerp(hm - .6, z_toit(lerp(a, b, u)) + .15, v)), 2, 2)
        m.col((x, .2, hm + 1.4), (.5, 12, 2.8))
    for x in (-7.8, -2.6, 2.6, 7.8):                             # pierres qui retiennent la toile
        for s in (-1, 1):
            y = .2 + s * 9.6
            corde(m, (x, y, hm + .2), (x, y + s * .5, hm - 2.0), .08)
            m.pierre("StoneC", (x, y + s * .55, hm - 2.5), (1.1, .8, 1.0), m.u(0, 60))
    natte(m, 0, .6, 8, 10, "Paille", "Brun")
    paillasse(m, -5.6, 2.4, 0, cle="Ocre"), paillasse(m, 5.6, 2.4, 0, cle="Vert")
    m.table(0, 5.6, 4.6, 2.0, 0, 2.6), m.bol(-.8, 5.6, 2.62, .5), m.cruche(1.0, 5.7, 2.6, .9)
    brasero(m, -5.6, -4.6, 0, .7, 20)
    m.caisse(5.8, -5.2, 0, (2.2, 2.0, 1.7), 8)
    bouclier(m, (-6.0, -9.2, 5.4), 2.0, 0, 90, "PeintO")
    for i in range(2):
        lance(m, (6.2 + i * .9, -10.0, 0), (7.0 + i * .5, -9.0, 9.4 + i * .8), .18)
    tas_bois(m, -8.6, -10.4, 0, 4.6, 1.9)
    m.point("habitant", 4, -13, 0)


# ================================================================================================ 4. tente longue
@modele("dernier_feu_tente_longue", "abri", "Dortoir de voyageurs : six paillasses, un seul pan relevé sur deux perches.",
        ouvert=True, porte=[0, -10, 0], pieces=L.DEUX_TOILES, marche=[(0, -4), (0, 0), (-6, -3)])
def tente_longue(m):
    sol_camp(m, 0, 0, 35, 19.6)
    x0, x1, y0, y1, hm, hr = -16.4, 16.4, -7.2, 8.0, 9.6, 15.0
    ym = .4
    X = (x0, -11.6, -4.4, 4.4, 11.6, x1)
    cles = ("FeutreB", "Feutre", "FeutreV", "FeutreG", "Peaux")
    for i, (a, b) in enumerate(zip(X, X[1:])):
        for s in (-1, 1):
            yb = y0 if s < 0 else y1

            def toit(u, v, a=a, b=b, yb=yb, s=s):
                x = lerp(a, b, u)
                return (x, lerp(yb + s * .35, ym, v), lerp(hm - .15, hr, v) - .6 * math.sin(math.pi * u) * math.sin(math.pi * min(1, v * .9 + .05)))
            nappe(m, cles[(i + (s > 0) * 2) % 5], toit, 4, 3)
            if (i + s) % 2 == 0:
                rapiece(m, toit, m.u(.15, .35), m.u(.2, .5), .45, .26, cles[(i + 3) % 5])
            if not (s < 0 and i == 2):

                def paroi(u, v, a=a, b=b, yb=yb, s=s):
                    return (lerp(a, b, u), yb + s * (.3 * math.sin(math.pi * u) * math.sin(math.pi * v) - .1 * v), lerp(-.3, hm, v))
                nappe(m, cles[(i * 2 + (s > 0)) % 5], paroi, 3, 3)
                if i % 2 == (s > 0):
                    rapiece(m, paroi, .25, .3, .4, .28, cles[(i + 1) % 5], sens=-s)
        if i and not m.lod:
            m.tube("Corde", [(a, y0 - .35, hm), (a, ym, hr + .22), (a, y1 + .35, hm)], .14, 4)
    # le pan relevé
    auvent(m, ((-4.6, -9.6, 9.3), (4.6, -9.6, 9.3), (4.4, y0 - .1, hm + .2), (-4.4, y0 - .1, hm + .2)), ("FeutreV", "Brique"), 3, 3, .3)
    frange(m, (-4.6, -9.7, 9.2), (4.6, -9.7, 9.2), 12, .7, ("Ocre", "Ecru", "Crin"))
    for s in (-1, 1):
        pieu(m, s * 4.6, -9.5, 9.5, .26)
        m.cyl("Wood", (s * 4.5, y0 - .15, -1), (s * 4.5, y0 - .15, hm), .26, .24, 6)
    m.cyl("Wood", (-5.0, y0 - .2, hm), (5.0, y0 - .2, hm), .28, .28, 6)

    def z_pignon(y):
        return lerp(hr, hm - .15, (ym - y) / (ym - y0)) if y < ym else lerp(hr, hm - .15, (y - ym) / (y1 - ym))
    for x in (x0 + .05, x1 - .05):
        for i, (a, b) in enumerate(((y0, -3.4), (-3.4, ym), (ym, 4.2), (4.2, y1))):
            nappe(m, cles[(i + 2) % 5], lambda u, v: (x, lerp(a, b, u), lerp(-.3, z_pignon(lerp(a, b, u)) - .02, v)), 2, 3)
        m.col((x, ym, hm / 2), (.6, y1 - y0, hm))
        for y in (y0 - .1, y1 + .1):
            m.cyl("Wood", (x, y, -3), (x, y, hm), .3, .26, 6)
    m.cyl("Wood", (x0 - 1.0, ym, hr + .1), (x1 + 1.0, ym, hr + .1), .34, .3, 7)
    for x in (x0, -4.4, 4.4, x1):
        m.cyl("Wood", (x, ym, hr - .1), (x, ym, hr + .9), .26, .14, 6)
    for x in (-4.4, 4.4):
        m.cyl("Wood", (x, ym + 6.6, 0), (x, ym, hr), .26, .22, 6)
    for x in (-16.0, -10.0, 10.0, 16.0):
        for y, s in ((y0, -1), (y1, 1)):
            corde(m, (x, y + s * .3, hm), (x + .4, y + s * 1.8, .3), .1)
            piquet(m, x + .4, y + s * 1.8, 90 * s)
    m.col((0, y1, hm / 2), (x1 - x0, .6, hm))
    for s in (-1, 1):
        m.col((s * (x1 + 4.4) / 2, y0, hm / 2), (x1 - 4.4, .6, hm))
        m.col_rampe((0, y0 if s < 0 else y1, hm), (0, ym, hr), x1 - x0, .4)
    for i, (x, c) in enumerate(zip((-13.4, -9.2, -5.0, 5.0, 9.2, 13.4), ("Brique", "Bleu", "Ocre", "Indigo", "Vert", "Brique"))):
        paillasse(m, x, 3.2, 0, cle=c)
    natte(m, 0, 0, 6, 12, "Paille", "Brun")
    m.coffre(0, 6.4, 0, 0, (3.4, 1.8, 1.8)), jarre(m, -14.6, -4.8), m.sac(14.4, -4.6, 0, 1.1), m.sac(12.6, -5.2, 0, .9)
    m.tonneau(-12.0, -5.0, 0, .85, 2.3), m.banc(10.0, -4.6, 5.0, 0)
    SV.lanterne_pendue(m, -8.4, ym, 9.6, hr - .4, .8), SV.lanterne_pendue(m, 8.4, ym, 9.6, hr - .4, .8)
    brasero(m, 9.0, -9.0, 0, .6, 16)
    m.point("habitant", -8, -11, 0)


# ================================================================================================ 5. enclos des pierres sans poids
def roche(m, cle, c, r, graine):
    """Bloc cassé, à facettes : sphère bosselée et fermée."""
    def bosse(a, t, h):
        return 1 + .26 * math.sin(3 * a + graine + t * 9) + .17 * math.sin(5 * a - t * 14 + graine * 2) + m.u(-.08, .08)
    prof = [(.06, -r), (r * .68, -r * .74), (r * .98, -r * .24), (r * .9, r * .34), (r * .55, r * .78), (.06, r * .9)]
    m.tour(cle, prof, 9, *c, module=bosse, m=Matrix.Rotation(.3 * math.sin(graine * 2), 4, "X"))


@modele("dernier_feu_enclos_sans_poids", "curiosite", "Enclos de chaînes : des pierres flottent à hauteur d'homme, chacune tenue par une corde à un pieu.",
        ouvert=True, porte=[0, -18, 0], marche=[(0, -8), (0, 2)])
def enclos(m):
    sol_camp(m, 0, 0, 39, 35)
    X, Y = 18.0, 16.0
    pts = [(-4.6, -Y), (-X * .66, -Y), (-X, -Y + .8), (-X, -5.4), (-X - .3, 5.2), (-X, Y - .6), (-6.2, Y), (6.0, Y + .3), (X, Y - .4), (X, 5.6), (X + .3, -5.0),
           (X, -Y + .6), (X * .66, -Y), (4.6, -Y)]
    for i, (x, y) in enumerate(pts):
        porte = i in (0, len(pts) - 1)
        h = 8.2 if porte else (6.0 if i % 3 else 7.2)
        if porte:
            os_ = [(x, y, -3), (x * 1.04, y, 4.0), (x * .94, y - .1, 9.4)]
            L.os_long(m, os_, .75, .4)
            m.col((x, y, 4.5), (1.4, 1.4, 9))
        else:
            pieu(m, x, y, h, .45, m.u(-.35, .35), m.u(-.35, .35))
        rochers(m, [(x + m.u(-.4, .4), y + m.u(.5, .9), 1.5), (x - .9, y - .3, 1.1)])
    for a, b in zip(pts, pts[1:]):
        for z in (4.6, 2.2):
            L.chaine_(m, (a[0], a[1], z), (b[0], b[1], z), .5, max(4, int(math.dist(a, b) / .85)))
        m.col(((a[0] + b[0]) / 2, (a[1] + b[1]) / 2, 2.5), (math.dist(a, b), .5, 5.0), math.degrees(math.atan2(b[1] - a[1], b[0] - a[0])))
    # les pierres sans poids, à la corde
    for i, (x, y, z, t) in enumerate(((-11.0, -7.0, 6.0, 3.4), (-9.0, 8.0, 9.0, 4.2), (2.0, 10.0, 5.4, 2.8), (11.6, 7.0, 11.0, 3.6),
                                      (10.0, -6.6, 6.8, 2.6), (-1.6, 3.0, 11.6, 2.2), (-13.6, 1.0, 4.6, 2.0))):
        roche(m, "Stone" if i % 2 else "StoneC", (x, y, z), t * .68, i)
        for k in range(4):
            a = k * 1.7 + i
            m.pierre("StoneC", (x + .5 * math.cos(a), y + .5 * math.sin(a), z - t * .5 - .7 - .55 * k), (.45 - .08 * k,) * 3, a * 30)
        gx, gy = x + m.u(-1.4, 1.4), y + m.u(-1.4, 1.4)
        m.tube("Corde", [(gx, gy, .5), (lerp(gx, x, .5) + .3, lerp(gy, y, .5) - .2, (z - t * .3) * .55), (x, y, z - t * .35)], .14, 5)
        m.anneau("Corde", (x, y, z - t * .08), t * .6, .15, 16 if not m.lod else 8, 4)
        for k in range(4):
            a = k * math.pi / 2
            m.poutre("Corde", (x + t * .6 * math.cos(a), y + t * .6 * math.sin(a), z - t * .08), (x, y, z - t * .6), .14)
        m.cyl("Wood", (gx, gy, -2), (gx, gy, .9), .3, .24, 7)
        m.anneau("Trim", (gx, gy, .7), .4, .1, 8, 4)
        if z - t * .65 < 5.6:
            m.col((x, y, z), (t * 1.2, t, t))
    for x, y in ((-X, Y - .6), (X, Y - .4)):                     # deux hautes perches d'angle et leurs fanions
        lance(m, (x, y, 6.0), (x, y, 12.6), .24)
        drapeau(m, x - math.copysign(1.0, x), y, 11.8, 2.4, 3.4, "Brique", "Ecru", lambeaux=3)
    m.point("histoire", 0, -8, 0), m.point("veilleur", 7.0, -19.0, 0)
    SV.lanterne_pendue(m, -4.4, -Y - .2, 6.6, 8.2, .7)


def chaine_(m, a, b, fleche, n):
    """Chaîne de maillons ; au loin, une simple corde."""
    a, b = Vector(a), Vector(b)
    if m.lod:
        return corde(m, tuple(a), tuple(b), .16, fleche, "Trim")
    d = b - a
    lg = d.length / n
    for i in range(n):
        t = (i + .5) / n
        p = a.lerp(b, t) - Vector((0, 0, fleche * 4 * t * (1 - t)))
        with m.a(p.x, p.y, p.z, math.degrees(math.atan2(d.y, d.x))):
            h, w = lg * .66, .24
            if i % 2:
                m.tube("Trim", [(-h, 0, 0), (0, 0, w), (h, 0, 0), (0, 0, -w), (-h, 0, 0)], .09, 3)
            else:
                m.tube("Trim", [(-h, 0, 0), (0, w, 0), (h, 0, 0), (0, -w, 0), (-h, 0, 0)], .09, 3)


L.chaine_ = chaine_


# ================================================================================================ 6. tente des blessés
def lit_de_soin(m, x, y, rz=0.0):
    with m.a(x, y, 0, rz):
        for sx in (-1.7, 1.7):
            for sy in (-3.2, 3.2):
                m.bx("Wood", sx - .22, sy - .22, 0, .44, .44, 1.9)
            m.cyl("WoodB", (sx, -3.6, 1.6), (sx, 3.6, 1.6), .2, .2, 6)
        m.bx("Ecru", -1.55, -3.2, 1.5, 3.1, 6.4, .2)
        m.biseau("Blanc", (0, .1, 1.98), (3.0, 6.1, .6), .25)
        m.biseau("Vert", (0, -1.2, 2.34), (3.2, 3.4, .3), .12)
        m.biseau("Blanc", (0, 2.3, 2.45), (2.2, 1.1, .5), .2)
        m.col((0, 0, 1.2), (3.6, 7.2, 2.4))


@modele("dernier_feu_tente_des_blesses", "guerisseur", "Toile claire, trois lits, eau qui chauffe ; on y entre.",
        ouvert=True, porte=[0, -13, 0], pieces=L.DEUX_TOILES, marche=[(0, -6), (0, 0)])
def tente_des_blesses(m):
    sol_camp(m, 0, 0, 35, 25)
    L.tente(m, 29.0, -9.4, 11.2, 8.2, 16.6, ("Blanc", "Ecru", "Blanc", "Feutre", "Ecru", "Blanc"), (7.0, 9.6), 0, 3, .6)
    for s in (-1, 1):
        for y in (-7.0, 1.0, 9.0):
            corde(m, (s * 14.1, y, 8.0), (s * 17.3, y - .5, .3), .12)
            piquet(m, s * 17.3, y - .5, 0 if s > 0 else 180)
    natte(m, 0, .9, 6.0, 18.0, "Paille", "Brun")
    for x in (-9.0, 0.0, 9.0):
        lit_de_soin(m, x, 6.6 if x == 0 else 4.6)
    for x in (-4.6, 4.6):                                        # rideaux entre les lits
        m.cyl("Wood", (x, 2.0, 0), (x, 2.0, 7.6), .2, .18, 6), m.cyl("Wood", (x, 9.8, 0), (x, 9.8, 7.6), .2, .18, 6)
        m.cyl("Wood", (x, 1.8, 7.4), (x, 10.0, 7.4), .14, .14, 6)
        nappe(m, "Feutre", lambda u, v: (x + .22 * math.sin(u * 22), lerp(4.6, 9.6, u), lerp(1.6, 7.3, v)), 10, 3, .14)
        m.col((x, 7.1, 4.0), (.5, 5.6, 7.0))
    # l'eau qui chauffe
    brasero(m, -9.0, -4.4, 0, 1.0, 26)
    m.tour("Trim", [(.6, 2.45), (1.35, 2.9), (1.45, 3.9), (1.1, 4.4), (1.25, 4.6), (1.05, 4.6), (.05, 4.2)], 12, -9.0, -4.4, 0)
    m.tour("Bleu", [(.05, 4.3), (1.1, 4.38), (.05, 4.42)], 10, -9.0, -4.4, 0)
    m.point("vapeur", -9.0, -4.4, 5.2)
    m.table(9.6, -4.4, 6.0, 2.4, 0, 3.0)
    for i in range(5):
        x = 7.4 + i * 1.1
        if i % 2:
            m.bol(x, -4.4, 3.02, .5, "Etain")
        else:
            m.cyl("Blanc", (x, -4.9, 3.3), (x, -3.9, 3.3), .3, .3, 8)    # linges roulés
    jarre(m, -12.4, -1.6, 0, 1.0, cle="Cuivre"), m.seau(-6.4, -6.2, 0, 1.3), m.tonneau(12.4, -.6, 0, .9, 2.4)
    m.etagere(12.0, 11.0, 4.0, 3.6, 2, 1.8, 1.1)
    linge(m, (-13.0, 1.0, 6.6), (-13.0, 9.6, 6.6))
    SV.lanterne_pendue(m, 0, -2.0, 10.4, 16.0, 1.1), SV.lanterne_pendue(m, 0, 7.0, 11.0, 16.0, .7)
    bouclier(m, (10.0, -10.0, 4.0), 1.9, 0, 90, "PeintE")
    jarre(m, -10.6, -11.0), tas_bois(m, 10.6, -12.4, 0, 4.6, 1.8)
    m.point("guerisseur", 3.0, -1.0, 0)


linge = L.linge


# ================================================================================================ palissade
def pieux_rang(m, x0, x1, y=0.0, h=9.6):
    """Rang serré de récupération : rondins taillés, planches de chariot, hampes."""
    x = x0 + .65
    k = 0
    while x < x1 - .4:
        hh = h + m.u(-1.3, 1.2)
        g = k % 9
        if g in (3, 4):                                          # planches de chariot
            m.bx("WoodB", x - .6, y - .2 + m.u(-.1, .1), -3, 1.22, .42, hh - .6 + 3, .08)
        else:
            r = m.u(.56, .68)
            dx = m.u(-.18, .18)
            m.cyl("Wood", (x, y, -3), (x + dx, y, hh), r * 1.05, r * .92, 7)
            m.cyl("WoodB", (x + dx, y, hh), (x + dx * 1.1, y, hh + 1.2), r * .92, .05, 7)
        x += 1.16
        k += 1


def travee(m, x0, x1, deco=0):
    pieux_rang(m, x0, x1)
    for z in (2.6, 7.0):                                         # lisses derrière, cordes devant
        m.cyl("Wood", (x0, .85, z), (x1, .85, z + m.u(-.25, .25)), .32, .3, 7)
        if not m.lod:
            m.tube("Corde", [(lerp(x0 + .3, x1 - .3, i / 18), -.72 if i % 2 else -.55, z + .12 * (i % 3)) for i in range(19)], .14, 4)
    lg = x1 - x0
    for t in (.15, .85):
        x = x0 + lg * t
        m.cyl("Wood", (x, 4.6, -1.2), (x, .9, 6.6), .34, .3, 7)
    for k, (t, z, R, cle) in enumerate(((.24, 5.4, 2.2, "PeintB"), (.7, 3.8, 1.8, "Peint"), (.52, 7.0, 1.4, "PeintO"))):
        if (k + deco) % 3 != 2 or lg > 16:
            bouclier(m, (x0 + lg * t, -.85 - .06 * k, z), R, 0, 90, cle)
    for i, t in enumerate((.08, .42, .9)):                       # lances qui dépassent vers le dehors
        x = x0 + lg * t
        lance(m, (x, .5, 1.6), (x + m.u(-.6, .6), -2.6, 8.6 + i % 2), .2)
    rochers(m, [(x0 + lg * t, -1.0, m.u(1.2, 2.0)) for t in (.05, .33, .6, .8)])


@modele("dernier_feu_palissade_travee", "rempart", "Palissade de récupération : travée de 24, à répéter bout à bout (axe X, dehors vers -Y).", module=24)
def palissade_travee(m):
    travee(m, -12.0, 12.0)
    m.col((0, 0, 5.0), (24.0, 1.4, 10.0))


@modele("dernier_feu_palissade_angle", "rempart", "Angle de palissade : deux bras de 12 (vers -X et vers +Y), origine au coin.", module=12)
def palissade_angle(m):
    travee(m, -12.0, -.6, 1)
    with m.a(0, 0, 0, 90):
        travee(m, .6, 12.0, 2)
    L.os_long(m, [(0, 0, -3), (.2, -.2, 6.0), (-.2, -.1, 13.0)], 1.1, .6)
    lien(m, (.1, -.1, 7.0), 1.2)
    m.col((-6.0, 0, 5.0), (12.0, 1.4, 10.0))
    m.col((0, 6.0, 5.0), (1.4, 12.0, 10.0))


@modele("dernier_feu_palissade_porte", "rempart", "Porte de palissade (travée de 24) : ouverture de 10 x 10, deux vantaux livrés à part, linteau de lances.",
        portes=[("porte", 0, 0, 0, 10.0, 10.0, "palis2", "PeintB")], module=24, marche=[(0, 4)])
def palissade_porte(m):
    for s in (-1, 1):
        a, b = sorted((s * 6.2, s * 12.0))
        pieux_rang(m, a, b)
        for z in (2.6, 7.0):
            m.cyl("Wood", (a, .85, z), (b, .85, z), .32, .3, 7)
        m.col((s * 9.1, 0, 5.0), (5.8, 1.4, 10.0))
        L.os_long(m, [(s * 5.9, 0, -3), (s * 6.0, 0, 6.0), (s * 5.7, -.1, 13.4)], 1.0, .55)
        for z in (1.2, 5.0, 8.8):
            lien(m, (s * 5.98, 0, z), 1.05)
        m.col((s * 5.9, 0, 6.5), (1.7, 1.7, 13.0))
        bouclier(m, (s * 9.2, -.9, 5.2), 2.2, 0, 90, "Peint" if s < 0 else "PeintO")
        lance(m, (s * 11.2, .5, 2.0), (s * 10.0, -2.6, 9.6), .22)
        rochers(m, [(s * 7.4, -1.1, 1.8), (s * 10.8, -1.0, 1.4)])
        SV.lanterne_pendue(m, s * 4.3, -1.0, 9.4, 11.3, .7)
        m.cyl("Trim", (s * 5.9, -.6, 11.3), (s * 4.3, -1.0, 11.3), .14, .12, 6)
    lance(m, (-8.4, -.1, 11.6), (8.0, -.1, 11.9), .42, True, 2.0)
    lance(m, (8.4, .3, 12.5), (-8.0, .3, 12.4), .3, True, 1.6)
    bouclier(m, (0, -.6, 13.2), 1.9, 0, 90, "PeintB")
    frange(m, (-4.6, -.35, 11.3), (4.6, -.35, 11.5), 14, .8, ("Brique", "Ecru", "Crin"))
    m.point("garde", 7.5, -3.6, 0)


_vantail = SV.vantail


def vantail(m, w, h, style, cle):
    """Vantail de palissade : pieux liés, traverses, un bouclier cloué."""
    if style != "palis":
        return _vantail(m, w, h, style, cle)
    n = 5
    for i in range(n):
        x = (i + .5) * w / n
        top = h - 1.0 - m.u(0, .5)
        m.bx("WoodB" if i % 2 else "Wood", x - w / n / 2 + .02, -.22, .1, w / n - .04, .44, top, .03)
        m.cyl("WoodB", (x, 0, top + .08), (x, 0, top + .95), .35, .04, 6)
    for z in (1.4, h - 2.6):
        m.bx("Wood", .02, -.5, z, w - .04, .3, .6)
        m.bx("Trim", 0, -.58, z + .2, w * .6, .1, .22)
    bouclier(m, (w * .55, -.55, h * .48), 1.5, 0, 90, cle)
    m.col((w / 2, 0, h / 2), (w, .5, h))


SV.vantail = vantail


# ================================================================================================ planche
def cases_lot2():
    n, s = "dernier_feu_", L.seul
    return [s(n + "abri_lances", 24), s(n + "yourte_grise", -24, 16), s(n + "hutte_dalles", 28), s(n + "tente_longue", -20, 13, .9),
            s(n + "enclos_sans_poids", 18, 26, .9), s(n + "tente_des_blesses", 24), s(n + "palissade_travee", 28, 14, 1.0),
            s(n + "palissade_angle", 48, 28, 1.25), s(n + "palissade_porte", 20, 12, 1.0),
            SV.vue([(n + "tente_des_blesses", 0, 0, 0)], (2.0, -8.6, 9.4), (-1.0, 6, 3.4), 17, ((3.5, 0, 0),), True, 0.4),
            SV.vue([(n + "tente_longue", 0, 0, 0)], (-15.2, -5.4, 8.6), (2.0, 3.6, 1.8), 17, ((-1.0, -2.0, 0),), True, 1.1),
            SV.vue([(n + "palissade_angle", 24, 0, 0), (n + "palissade_travee", 0, 0, 0), (n + "palissade_porte", -24, 0, 0), (n + "abri_lances", -12, 26, 0),
                    (n + "yourte_grise", 14, 28, 0)], (-18, -76, 36), (-1, 10, 6), 40, ((-24, -8, 0), (6, -6, 0)))]


if __name__ == "__main__":
    L.lancer(2, cases_lot2, "dernier_feu_lot2.png")
