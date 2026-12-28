"""Cantelame, lot 3 : la maison à cour et le parc des dromadaires.

    sh tools/blender/file4.sh art/blender/carte/cantelame_lot3.py -- [--only a,b]
    sh tools/blender/file4.sh art/blender/carte/cantelame_lot3.py -- --planche [--cases 0,3]

Socle : cantelame_lot1.py. La planche montre aussi le souk (lot 2) et `selvent_enclos_clan` (selvent_lot3.py).
"""
import json
import math
import os
import sys

ICI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, ICI)
import cantelame_lot1 as C  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

B, lerp, TAU, ARGS = C.B, C.lerp, math.tau, C.ARGS
C.COULEURS.update(Volet=(72, 128, 92), Palme=(128, 140, 72), PalmeB=(168, 156, 92))
C._PIECE.update(Volet="Volet", Palme="Palme", PalmeB="Palme")
# six pièces : Wall, Stone, Wood, Faience, Cloth, Volet (le cuivre rejoint le bois)
COUR = C.teintes(dict(Glow="Cloth", Glass="Faience", Eau="Faience", Cuivre="Wood"), dict(Volet=("WoodPlanks", "bois")))
PARC = C.teintes(dict(Faience="Cloth", Glass="Cloth", Eau="Cloth", Glow="Cuivre"), dict(Palme=("LeafyGrass", None)))
MODELES = []


@C.modele("cantelame_maison_cour", "maison", "Quatre ailes autour d'un petit bassin, porte basse, galerie à l'étage. Habillages : recolorer la pièce Volet.", COUR, (1, 2), MODELES,
          visitable=False, habillages=[dict(nom="volets_verts", couleurs=dict(Volet=[72, 128, 92])), dict(nom="volets_violets", couleurs=dict(Volet=[124, 92, 150]))])
def cour(m):
    S_, N_, E_, O_ = (-17, 17, -17, -8.5), (-17, 17, 8.5, 17), (8.5, 17, -8.5, 8.5), (-17, -8.5, -8.5, 8.5)
    V = dict(volets="Volet")
    f = lambda xs, z, w=2.6, h=4.2: [("f", x, z, w, h, V) for x in xs]
    C.bloc(m, S_, 0, 16.0, dict(S=[("p", 0, 0, 6.6, 10.6, dict(fl=1.3, cle="Accent"))] + f((-11.5, 11.5), 4.2) + f((-10, 10), 11.0, 2.2, 3.4),
                                N=f((-4.5, 4.5), 11.0)), briques=.03)
    C.bloc(m, N_, 0, 20.5, dict(S=f((-5, 5), 4.0) + f((-5, 5), 11.0) + f((-12, 12), 15.0), N=f((0,), 12.0)), cle="Rose", briques=.03)
    C.bloc(m, E_, 0, 18.5, dict(E=f((0,), 4.5) + f((-4, 4), 11.5), O=f((-3, 3), 4.0) + f((0,), 11.0)), briques=.03, sauf="SN", angles=False)
    C.bloc(m, O_, 0, 18.5, dict(O=f((0,), 4.5) + f((-4, 4), 11.5), E=f((-3, 3), 4.0) + f((0,), 11.0)), briques=.03, sauf="SN", angles=False)
    for b, z, cotes in ((S_, 16.0, "SENO"), (N_, 20.5, "SENO"), (E_, 18.5, "SEO"), (O_, 18.5, "SEO")):
        C.corniche(m, b, z, True, cotes=cotes)
        C.parapet(m, b, z + .4, 1.5, merlons=False, trous=[(c, -99, 99) for c in "SN" if c not in cotes])
    for b in (E_, O_):                                       # pignons sud : les ailes dépassent le corps de façade
        with m.cote(b, "S") as d:
            C.mur_perce(m, d, 15.9, 18.5, .9, (), "Wall", "WallB", False, 0, False)
    # galerie de cèdre autour de la cour
    z = 10.2
    for rz, lg in ((0, 8.5), (180, 8.5), (90, 8.5), (-90, 8.5)):
        with m.a(0, 0, 0, rz):
            m.bx("WoodB", -lg, 6.1, z, 2 * lg - 2.4, 2.4, .35)
            for i in range(4):
                x = -lg + .2 + i * (2 * lg - 2.6) / 3
                m.poutre("Wood", (x, 6.3, -.2), (x, 6.3, z + 4.6), .36), m.poutre("Wood", (x, 8.5, z - 1.8), (x, 6.4, z - .1), .25)
            m.poutre("Wood", (-lg, 6.3, z + 3.0), (lg - 2.4, 6.3, z + 3.0), .3), m.poutre("WoodB", (-lg, 6.3, z + 4.7), (lg - 2.4, 6.3, z + 4.7), .45)
            for i in range(7 if not m.lod else 0):
                x = -lg + .9 + i * 2.2
                m.poutre("Wood", (x, 6.3, z + .3), (x, 6.3, z + 3.0), .15)
    m.bx("StoneD", -8.5, -8.5, -3, 17, 17, 3.15)
    for a, c, d, e in ((-3.2, 3.2, -3.2, -2.3), (-3.2, 3.2, 2.3, 3.2), (-3.2, -2.3, -2.3, 2.3), (2.3, 3.2, -2.3, 2.3)):
        m.bx("StoneB", a, d, 0, c - a, e - d, 1.4), m.bx("Turq", a + .05, d - .05, .6, c - a - .1, e - d + .1, .4)
    m.bx("Turq", -2.3, -2.3, 0, 4.6, 4.6, .9)
    m.tour("StoneB", [(.7, 0), (.4, 1.0), (.3, 2.2), (1.1, 2.5), (1.15, 2.8), (.1, 2.9)], 10, 0, 0, 0)
    for x, y, c in ((-5.4, -5.4, "Terre"), (5.4, -5.0, "Bleu"), (-5.2, 5.2, "Turq"), (5.6, 5.4, "Terre")):
        C.jarre(m, x, y, 0, 1.0, c)
    C.tapis(m, 0, -5.6, .2, 5.0, 3.0)
    C.linge(m, (-8.4, 2.0, 17.6), (8.4, 2.0, 17.6), 4, 1.0)
    C.coupole(m, 0, 12.7, 20.5, 3.0, 2.3, "Turq", "Bleu", tambour=1.0, n=12)
    for x, y, zz in ((-13, -12.5, 16.0), (12.5, -12.5, 16.0), (-12.5, 2, 18.5), (13, -3, 18.5)):
        C.jarre(m, x, y, zz, .9)
    C.claie(m, 8.0, -12.5, 16.0)
    C.rondins(m, S_, 14.6, "E", 4.4)
    with m.cote(S_, "S"):
        C.lanterne(m, -5.2, 0, 8.4), C.lanterne(m, 5.2, 0, 8.4, lum=False)
        C.auvent_raye(m, -3.8, 3.8, 14.0, 2.4, 1.0, "AccentB", "Cloth", 6)
        C.jarre(m, -15.4, -1.0, 0, .9, "Terre", True), C.sable(m, 13.0, .2, 2.6, 1.0)
    m.point("devant", 0, -22, 0)


def palme(m, p, a, lg=6.0, chute=1.6):
    """Palme sèche : nervure courbe et folioles fermées."""
    p = Vector(p)
    d = Vector((math.cos(a), math.sin(a), 0))
    s = Vector((-d.y, d.x, 0))
    pts = [p + d * lg * t + Vector((0, 0, .9 * math.sin(math.pi * t * .8) - chute * t * t)) for t in (0, .33, .66, 1)]
    for u, v in zip(pts, pts[1:]):
        m.poutre("PalmeB", tuple(u), tuple(v), .18, .14)
    n = 3 if m.lod else 7
    for i in range(1, n + 1):
        t = i / (n + 1)
        k = min(2, int(t * 3))
        o = pts[k].lerp(pts[k + 1], t * 3 - k)
        for c in (-1, 1):
            m.feuille("Palme" if (i + c) % 3 else "PalmeB", tuple(o), tuple(s * c + d * .55 + Vector((0, 0, -.35))), (0, 0, 1), lg * .34 * (1 - .4 * t), lg * (.2 if m.lod else .11))


def selle(m, x, y, z, cle="AccentB"):
    """Selle haute de dromadaire pendue au mur (repère du mur, dehors vers -Y)."""
    m.poutre("Wood", (x - 1.9, -.2, z + 2.6), (x + 1.9, -.2, z + 2.6), .3)
    for s in (-1, 1):
        q = x + s * 1.1
        m.poutre("WoodB", (q - .7, -.55, z), (q + .45, -.55, z + 3.2), .34), m.poutre("WoodB", (q + .7, -.6, z), (q - .45, -.6, z + 3.2), .34)
        m.tour("Cuivre", [(.3, 0), (.34, .25), (.05, .55)], 8, q + s * .45, -.55, z + 3.2)
    m.hexa(cle, [(x - 1.5, -1.0, z + .5), (x + 1.5, -1.0, z + .5), (x + 1.5, -.2, z + .5), (x - 1.5, -.2, z + .5)],
           [(x - 1.1, -.9, z + 1.7), (x + 1.1, -.9, z + 1.7), (x + 1.1, -.2, z + 1.7), (x - 1.1, -.2, z + 1.7)])
    m.bx("Safran", x - 1.3, -1.08, z - 1.4, 2.6, .14, 1.9)
    for i in range(0 if m.lod else 6):
        m.poutre("Indigo", (x - 1.1 + i * .44, -1.02, z - 1.3), (x - 1.1 + i * .44, -1.02, z - 2.2), .14)
    m.col((x, -.6, z + 1.0), (3.8, 1.0, 4.6))


@C.modele("parc_des_dromadaires", "batiment_unique", "Enclos du passeur : murs de grès, porche à arc, toit de nattes et de palmes, abreuvoir long, selles hautes au mur. On y marche.",
          PARC, (1,), MODELES, marchable=True)
def parc(m):
    # murs d'enceinte
    for a, c, d, e, h in ((-33, 33, 20.6, 22, 11.0), (-33, -31.6, -22, 20.6, 8.0), (31.6, 33, -22, 20.6, 8.0), (-31.6, -9.6, -22, -20.6, 6.0), (9.6, 31.6, -22, -20.6, 6.0)):
        m.bx("Wall", a, d, -3, c - a, e - d, h + 3, g=.03), m.col(((a + c) / 2, (d + e) / 2, (h - 3) / 2), (c - a, e - d, h + 3))
        m.biseau("StoneB", ((a + c) / 2, (d + e) / 2, h + .2), (c - a + .3, e - d + .4, .45), .12)
    for b, rz, lg in (((0, -22), 0, 31), ((33, 0), 90, 21), ((0, 22), 180, 32), ((-33, 0), -90, 21)):
        with m.a(b[0], b[1], 0, rz):
            sauf = [(-11, 11, 0, 9)] if rz == 0 else []
            m.appareil(-lg, lg, .6, 5.4, sauf, .28, h=.9)
    # porche d'entrée
    for s in (-1, 1):
        m.bx("Wall", s * 8.0 - 2.0, -22, -3, 4.0, 3.4, 20.0, g=.03), m.col((s * 8.0, -20.3, 7.0), (4.0, 3.4, 20))
        m.bx("StoneB", s * 8.0 - 2.3, -22.3, 16.6, 4.6, 4.0, .5)
        C.coupole(m, s * 8.0, -20.3, 17.0, 1.8, 1.7, "Turq", "Blanc", tambour=.4, n=10)
    with m.a(0, -22):
        m.arc(-6.0, 6.0, 10.6, 3.4, cle="StoneB", mur="Wall", fleche=4.4, ep=1.1, s=.3, n=11)
        m.bx("Wall", -6.0, 0, 15.0, 12.0, 3.4, 2.4), m.bx("StoneB", -6.1, -.35, 17.4, 12.2, 4.0, .45)
        m.col((0, 1.7, 16.2), (12, 3.4, 3.4))
        C.lanterne(m, -8.0, 0, 9.4, .7), C.lanterne(m, 8.0, 0, 9.4, .7)
    m.ouvertures = [dict(nom="entree", position=[0, -20.3, .2], rot_z=0, largeur=12.0, hauteur=10.0)]
    # toit : poteaux, poutres, nattes pleines (aucun ciel dessous), palmes dessus et en bordure
    ya, yb = -3.0, 20.6
    for x in (-31, -15.5, 0, 15.5, 31):
        for y, h in ((ya, 11.0), (9.0, 12.0)):
            m.tour("Wood", [(.75, -.5), (.6, 1.0), (.5, h)], 8, x, y, 0), m.col((x, y, h / 2), (1.3, 1.3, h))
            for s in (-1, 1):
                if abs(x + s * 2.6) < 31:
                    m.poutre("Wood", (x, y, h - 3.0), (x + s * 2.6, y, h - .2), .35)
        m.poutre("Wood", (x, ya - 1.0, 11.1), (x, 9.0, 12.2), .6, .7), m.poutre("Wood", (x, 9.0, 12.2), (x, yb + .4, 11.0), .6, .7)
    for y, z in ((ya, 11.5), (9.0, 12.6), (20.4, 11.3)):
        m.poutre("WoodB", (-32.6, y, z), (32.6, y, z), .5, .55)
    for y0, y1, z0, z1 in ((ya - 1.4, 9.0, 11.6, 12.95), (9.0, 21.4, 12.95, 11.55)):
        for i in range(8):
            a, c = -33 + i * 8.25, -33 + (i + 1) * 8.25
            dz = .06 * (i % 2)
            m.hexa("Paille", [(a, y0, z0 + dz), (c, y0, z0 + dz), (c, y1, z1 + dz), (a, y1, z1 + dz)], [(a, y0, z0 + .4 + dz), (c, y0, z0 + .4 + dz), (c, y1, z1 + .4 + dz), (a, y1, z1 + .4 + dz)])
        m.col_rampe((0, y0, z0 + .5), (0, y1, z1 + .5), 66, .6)
    for i in range(22 if not m.lod else 11):
        x = -29.6 + i * (2.82 if not m.lod else 5.9)
        palme(m, (x, ya + 1.6, 12.6), -math.pi / 2 + m.u(-.3, .3), m.u(5.0, 6.2), 2.2)
        for y, a in ((2.0, 1.4), (12.0, 1.7), (13.0, -1.5)):
            palme(m, (x + m.u(-1.2, 1.2), y, 13.1 + (.5 if 4 < y < 13 else 0)), a + m.u(-.5, .5), m.u(5.0, 6.5), 1.1)
    # abreuvoir long
    with m.a(-27.0, -6.0):
        for a, c, d, e in ((-2.2, 2.2, -11, -10.2), (-2.2, 2.2, 10.2, 11), (-2.2, -1.4, -10.2, 10.2), (1.4, 2.2, -10.2, 10.2)):
            m.bx("StoneB", a, d, -.4, c - a, e - d, 2.8, g=.03)
        m.bx("Turq", -1.4, -10.2, -.4, 2.8, 20.4, 2.3), m.col((0, 0, 1.0), (4.4, 22, 2.8))
    # selles hautes sur le mur du fond et le mur est
    with m.a(0, 20.6):
        for i, x in enumerate((-24, -17, -10, 10, 17, 24)):
            selle(m, x, 0, 4.6 + .4 * (i % 2), ("AccentB", "Indigo", "Violet")[i % 3])
    with m.a(31.6, 0, 0, -90):
        for i, x in enumerate((-9, -2, 5)):
            selle(m, x, 0, 3.4, ("Vert", "AccentB", "Indigo")[i])
    # litière, fourrage, jarres, piquets et cordes
    for x, y in ((-14, 11), (-4, 14), (8, 10), (19, 13), (25, 4)):
        C.sable(m, x, y, m.u(2.4, 3.6), .3, .8)
    for x, y, z in ((27, 17, 0), (24, 17.5, 0), (25.5, 17.2, 1.8), (-28, 16, 0)):
        m.bc("Paille", x, y, z + .9, 2.8, 2.0, 1.8, m.u(-8, 8), .06), m.col((x, y, z + .9), (2.8, 2.0, 1.8))
    for x, y in ((29, -18), (27, -19), (-29, -19), (13, 18.5)):
        C.jarre(m, x, y, 0, 1.1, "Terre", True)
    for x, y in ((-12, 3), (0, 3), (12, 3)):
        m.tour("Wood", [(.45, -.5), (.35, 2.6), (.55, 2.9), (.1, 3.0)], 8, x, y, 0), m.col((x, y, 1.5), (.8, .8, 3))
        m.anneau("Cuivre", (x, y, 2.0), .55, .1, 10, 4)
        m.tube("Paille", [(x + .5, y, 2.0), (x + 1.8, y - 1.0, .25), (x + 3.4, y - 1.6, .15)], .1, 4)
    m.table(15.0, -15.0, 5.0, 2.4, 0, 3.0, 0, False), m.col((15, -15, 1.6), (5.0, 2.4, 3.2))
    C.tapis(m, 15.0, -15.0, 3.15, 4.2, 1.8)
    for x in (-18, 18):
        m.cyl("Cuivre", (x, 6, 9.6), (x, 6, 12.0), .07, n=5), m.tour("Glow", [(.18, 0), (.7, .55), (.5, 1.2), (.12, 1.35)], 8, x, 6, 8.4)
        m.tour("Cuivre", [(.85, 1.05), (.1, 1.55)], 8, x, 6, 8.4), m.lumiere(x, 6, 8.4, 30, 1.2)
    m.point("passeur", 13.0, -11.0, 0), m.point("abreuvoir", -23.0, -6.0, 0), m.point("selles", -17.0, 17.0, 0), m.point("devant", 0, -26, 0)


B.FERMES.update(("parc_des_dromadaires", "cantelame_maison_cour"))


def enclos(cam, cible, foc, gens):
    def f(_):
        sel = os.path.join(C.RACINE, "art", "export", "carte", "selvent")
        d = {e["nom"]: e for e in json.load(open(os.path.join(sel, "manifeste.json"), encoding="utf-8"))["modeles"]}
        ancien, C.SORTIE = C.SORTIE, sel
        C.poser(d, "selvent_enclos_clan")
        C.SORTIE = ancien
        for p in gens:
            C.temoin(*p)
        return cam, cible, foc, 0.0
    return f


V = C.vue
CASES = [
    V(["cantelame_maison_cour"], (-44, -68, 64), (0, 0, 8), 45, ((0, -22, 0),)),                                           # 0
    V(["parc_des_dromadaires"], (-48, -78, 46), (0, -2, 6), 45, ((3, -25, 0),)),                                           # 1
    V(["parc_des_dromadaires"], (2, -17, 8.5), (-11, 14, 4.5), 18, ((-4, 0, 0), (-14, 14, 0)), .5),                         # 2
    V(["souk_des_lentilles", "souk_des_lentilles_etals"], (-32, -14.5, 9), (6, -16, 8), 18, ((-18, -9, .3),), .9),         # 3
    V(["souk_des_lentilles", "souk_des_lentilles_etals"], (-32, -14.5, 9), (6, 2, 5), 18, ((-18, -6, .3), (-6, -9, .3)), .9),
    enclos((-30, -52, 30), (0, 0, 2.5), 45, ((2, -18, 0), (-5, 2, 0))),                                                    # 5
]

if __name__ == "__main__":
    if "--planche" in ARGS:
        C.planche(CASES, os.path.join(C.RACINE, "art", "preview", "carte", "cantelame_lot3.png"))
    else:
        C.produire(MODELES, ARGS[ARGS.index("--only") + 1].split(",") if "--only" in ARGS else None)
