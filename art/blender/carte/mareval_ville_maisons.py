"""Lot A : douze maisons mitoyennes de port, à poser bord à bord avec celles de cote_port (profondeur 28, façade à y = -14)."""
import math

import cote_port_formes as F
import cote_port_mareval as M
import cote_port_meubles as B
import mareval_ville_outils as V
from cote_port_outils import PI, TAU, lerp, rot
from mathutils import Vector

W = M.V                                                             # fenêtre : (x, z relatif à l'étage, l, h)


def niveau(z, h, fini, *baies, y=-14.0):
    return (z, h, y, fini, list(baies))


def col_toit(a, w, prof, y0=-14.0, y1=14.0):
    """Rampes le long des pans d'un toit à pignon sur rue (profil gauche, de l'égout au faîte) et masse dessous."""
    for (x0, z0), (x1, z1) in zip(prof, prof[1:]):
        for s in (1, -1):
            a.rampe((s * x0, (y0 + y1) / 2, z0 + 0.2), (s * x1, (y0 + y1) / 2, z1 + 0.2), y1 - y0, 0.9)
    z0, zf = prof[0][1], prof[-1][1]
    a.col((0, (y0 + y1) / 2, z0 + (zf - z0) * 0.22), (w * 0.62, y1 - y0, (zf - z0) * 0.44))


def toit_front(a, w, z, prof, y0=-15.4, rives="Wood", faite="Accent", fini="Wall", baies=(), tranche=None, **k):
    """Toit à pignon sur rue + pignons de maçonnerie dessous, devant et derrière."""
    V.pignon(a, w, z, V.demi(prof), fini, baies, tranche=tranche)
    M.toit_pignon(a, w, y0, 14.3, prof, faite=faite, **k)
    if rives:
        for s in (-1, 1):
            F.rives(a, [(s * x, q - 0.35) for x, q in prof], y0 - 0.12, rives, 0.35, 0.9)


def toit_croupe(a, w, z, zf, yh=-5.0, y0=-15.4):
    """Toit à croupe sur rue : pan triangulaire devant, deux longs pans, pignon plein derrière."""
    h = w / 2
    a.pan("Roof", (-h, y0, z), (h, y0, z), (0, yh, zf), (0, yh, zf), 1.4, 1.6, sous=0.4)
    a.pan("Roof", (h, y0, z), (h, 14.3, z), (0, 14.3, zf), (0, yh, zf), 1.4, 1.6, sous=0.4)
    a.pan("Roof", (-h, 14.3, z), (-h, y0, z), (0, yh, zf), (0, 14.3, zf), 1.4, 1.6, sous=0.4)
    for s in (-1, 1):
        a.poutre("Accent", (s * h, y0, z + 0.2), (0, yh, zf + 0.2), 0.7, 0.45)
        a.boite("Accent", (s * (h - 0.45), 0, z + 0.25), (0.9, 28, 0.5), sans="z-")
    a.poutre("Accent", (0, yh, zf + 0.2), (0, 14.3, zf + 0.2), 1.1, 0.5)
    k = (-14 - y0) / (yh - y0)                                      # bande fermant le dessous de l'égout de rue
    a.mur("Wall", -h, h, [(-h, z - 0.1), (-h * (1 - k), lerp(z, zf, k) - 0.1), (h * (1 - k), lerp(z, zf, k) - 0.1), (h, z - 0.1)], 0.8, z0=z - 0.3, y=-14,
          dos=True, dessus=True)
    with a.at(rz=180):
        a.mur("Wall", -h, h, [(-h, z), (0, zf - 0.3), (h, z)], 0.9, z0=z, y=-14, dos=False, dessus=False, bouts=False)


def balcon(a, x0, x1, z, av=2.6, y=-14.0, fer="Trim", sol="Stone", corbeaux=True):
    a.boite(sol, ((x0 + x1) / 2, y - av / 2, z - 0.3), (x1 - x0, av + 0.2, 0.6), j=0.02)
    if corbeaux:
        n = max(2, round((x1 - x0) / 4.5))
        F.corbeaux(a, [lerp(x0 + 0.6, x1 - 0.6, i / (n - 1)) for i in range(n)], y, z - 0.6, av - 0.5, p=sol, l=0.7, h=2.0)
    a.col(((x0 + x1) / 2, y - av / 2, z - 0.3), (x1 - x0, av, 0.6))
    for p0, p1 in (((x0 + .2, y - av + .2), (x1 - .2, y - av + .2)), ((x0 + .2, y - av + .2), (x0 + .2, y)), ((x1 - .2, y - av + .2), (x1 - .2, y))):
        F.garde_corps(a, (*p0, z), (*p1, z), 3.4, fer, pas=0.9)


def fin(a, w, h):
    """Socle qui s'enfonce, sol et masse : maison fermée."""
    V.fondation(a, w)
    V.bati_plein(a, w, h)


def tonneaux(a, *pts, r=1.1, h=2.8):
    for x, y in pts:
        F.tonneau(a, x, y, 0, r, h)
        a.col((x, y, h / 2), (r * 1.9, r * 1.9, h))


def chaines_angle(a, w, z0, z1, y=-14.0):
    """Chaînes d'angle de granit."""
    if not a.d:
        return
    n = max(1, round((z1 - z0) / 1.4))
    d = (z1 - z0) / n
    for s in (-1, 1):
        for i in range(n):
            lg = 1.9 if i % 2 else 1.2
            a.boite("Stone", (s * (w / 2 - lg / 2), y - 0.14, z0 + d * (i + 0.5)), (lg, 0.3, d - 0.09), j=0.02, sans="y+")


# ------------------------------------------------------------------------------------------------


def m01_voilerie(a):
    """Large et basse : grande baie sous une banne rayée, long toit à trois lucarnes."""
    w = 24
    V.etages(a, w, [niveau(0, 14, "pierre", V.T(-7, 0.5), dict(t="fen", x=4, z=3.2, l=11, h=6.8, carreaux=(6, 3), tour="Stone")),
                    niveau(14, 11, "chaux", *[W(x, 3, 3.2, 5.2, volets="Accent") for x in (-8.4, -2.8, 2.8, 8.4)])])
    V.porte_libre(a, -7, pp="Accent")
    M.socle(a, w, sauf=((-10.2, -3.8),))
    V.store(a, -2.4, 10.4, 13.0)
    M.bandeau(a, w, 14, -14)
    V.toit_long(a, w, 25, 40, deb=1.3)
    for x in (-7, 0, 7):
        F.lucarne(a, x, -11.6, 27.0, 4.4, 5.0, 7.0, forme="cuivre" if x == 0 else "pignon")
    F.cheminee(a, -8.5, 4, 32, 12)
    F.cheminee(a, 8.5, 2, 33, 11, pots=3, l=3.2)
    F.enseigne(a, 11.0, -14, 22.0, V.motif_voile, lg=3.8, l=3.2)
    F.potence(a, -11.0, -14, 11.5, lg=2.0)
    for i, x in enumerate((1.0, 4.0, 7.0)):
        F.sac(a, x, -15.2, 0, 1.0, 2.0, penche=i * 3)
    a.col((4, -15.2, 1), (8.2, 2.2, 2))
    a.moellons("Stone", -10, 10, 16, 23, -14, 5)
    fin(a, w, 25)
    a.rampe((0, -15.3, 25), (0, 0, 40), w)
    a.rampe((0, 14.6, 25), (0, 0, 40), w)


def m02_lanternes(a):
    """Étroite et haute : quatre niveaux, deux balcons de fer, pignon en flèche."""
    w = 16
    V.etages(a, w, [niveau(0, 14, "pierre", V.T(-3.2, 0.5, 6, 8.6, 1.6), W(4.6, 3.4, 3.4, 5.6)),
                    niveau(14, 13, "chaux", W(-3.6, 0.8, 3.4, 7.8, arc=1.2), W(3.6, 0.8, 3.4, 7.8, arc=1.2)),
                    niveau(27, 13, "chaux", W(-3.6, 0.8, 3.4, 7.8, volets="Accent"), W(3.6, 0.8, 3.4, 7.8, volets="Accent")),
                    niveau(40, 11, "chaux", W(0, 2.6, 6.4, 5.4, carreaux=(4, 3)))])
    V.porte_libre(a, -3.2, arc=1.6, h=8.6 + 0.4)
    M.socle(a, w, sauf=((-6.4, 0.0),))
    chaines_angle(a, w, 14.4, 50.6)
    balcon(a, -7.2, 7.2, 14.6, 2.4, fer="Trim")
    balcon(a, -6.4, 6.4, 27.6, 2.0)
    M.bandeau(a, w, 40, -14)
    M.bandeau(a, w, 51, -14, h=0.9, s=0.8)
    toit_front(a, w, 51, [(-8, 51), (-4.6, 61), (0, 69)], baies=[dict(t="rond", x=0, z=56, l=3, h=3)])
    a.revol("Accent", (0, -15.4, 69), [(0.45, 0), (0.2, 0.6), (0.5, 1.1), (0.1, 1.8), (0.07, 4.4), (0, 4.6)], 7)
    F.cheminee(a, 4.4, 6, 57, 13, pots=1)
    for x in (-7.0, 7.0):
        F.potence(a, x * 0.97, -14, 25.0, lg=2.2)
    F.enseigne(a, 7.0, -14, 12.6, F.motif_chope, lg=3.0, l=2.6, h=2.2)
    for x in (-4.6, 4.8):
        V.pot(a, x, -15.6, 14.6, 0.9)
    F.gouttiere(a, -7.6, -14.1, 15, 50)
    fin(a, w, 51)
    col_toit(a, w, [(-8, 51), (-4.6, 61), (0, 69)])


def m03_saleur(a):
    """Pignon à pans brisés, poutre de levage et porte haute ; saloir devant."""
    w = 20
    V.etages(a, w, [niveau(0, 15, "pierre", V.T(3.8, 0.5, 6, 9, 2.0), W(-5.4, 4, 4.4, 5.2, arc=1.4)),
                    niveau(15, 13, "chaux", W(-5.6, 3.4, 3.2, 5.6, volets="Accent"), W(0, 3.4, 3.2, 5.6, volets="Accent"), W(5.6, 3.4, 3.2, 5.6, volets="Accent")),
                    niveau(28, 12, "chaux", W(-6, 3, 3, 4.8), W(6, 3, 3, 4.8))])
    V.porte_libre(a, 3.8, arc=2.0, pp="Accent")
    M.socle(a, w, sauf=((0.6, 7.0),))
    M.bandeau(a, w, 15, -14)
    M.bandeau(a, w, 40, -14, h=0.8, s=0.8)
    F.porte(a, 0, 29.0, 4.6, 8.4, y=-14, tour="Stone", marche=False, pp="Accent")
    prof = [(-10, 40), (-7.4, 50), (0, 56)]
    toit_front(a, w, 40, prof, baies=[dict(t="rond", x=0, z=46, l=2.8, h=2.8)])
    M.palan(a, 0, -14, 39.2, av=4.4, chute=12)
    F.cheminee(a, -6.0, 3, 47, 13, pots=2)
    F.enseigne(a, 9.2, -14, 13.6, F.motif_poisson)
    F.corde(a, (-9.6, -14.4, 14.0), (-1.6, -14.4, 14.0), 0.5)
    if a.d:
        for i in range(6):
            F.poisson(a, -8.8 + i * 1.3, -14.5, 13.6 - 0.45 * math.sin(PI * (i + 0.7) / 6.4), a.u(1.3, 1.7))
    tonneaux(a, (-8.2, -15.4), (-5.8, -15.2))
    tonneaux(a, (-7.0, -17.3), r=0.9, h=2.2)
    a.moellons("Stone", -9, 9, 17, 38, -14, 6)
    F.tirants(a, [(-3, 27.4), (3, 27.4)], -14.05)
    fin(a, w, 40)
    col_toit(a, w, prof)


def m04_escalier(a):
    """Escalier de pierre extérieur montant au logis ; toit long, façade à l'enduit bleu."""
    w = 22
    V.etages(a, w, [niveau(0, 13, "pierre", V.T(-7.2, 0.5, 6, 8.6), W(3.0, 3.4, 3.4, 3.6, tour=None)),
                    niveau(13, 14, "chaux", V.T(-7.2, 0.2), W(1.0, 3.6, volets="Accent"), W(7.0, 3.6, volets="Accent")),
                    niveau(27, 11, "chaux", W(-6.6, 2.8, 3, 4.6, volets="Accent"), W(0, 2.8, 3, 4.6, volets="Accent"), W(6.6, 2.8, 3, 4.6, volets="Accent"))])
    V.porte_libre(a, -7.2, h=8.6 + 0.4, y=-14)
    V.porte_libre(a, -7.2, z=13.2, pp="Accent", nom="porte_haute", marche=False, tour="Stone")
    M.socle(a, w, sauf=((-10.4, -4.0),))
    # volée le long de la façade, palier sur deux piliers
    with a.at(9.6, -16.0, 0, rz=90):
        F.escalier(a, -1.8, 1.8, 0, 0, 12.8, 13.2, p="Stone", sous=True, garde="g", pas=1.05)
    a.rampe((9.6, -17.8, 3.8), (-3.2, -17.8, 17.0), 0.4, 3.8)
    a.boite("Stone", (-7.0, -16.0, 12.75), (7.8, 3.9, 0.9), j=0.03)
    a.col((-7.0, -16.0, 12.75), (7.8, 3.9, 0.9))
    for x in (-10.5, -3.5):
        a.boite("Stone", (x, -17.3, 6.2), (1.0, 1.0, 12.4), j=0.03, sans="z-")
        a.col((x, -17.3, 6.2), (1.0, 1.0, 12.4))
    F.garde_corps(a, (-10.7, -17.8, 13.2), (-3.2, -17.8, 13.2))
    F.garde_corps(a, (-10.7, -17.8, 13.2), (-10.7, -14.2, 13.2))
    M.bandeau(a, w, 27, -14, h=0.6, s=0.35)
    V.toit_long(a, w, 38, 51, deb=1.5)
    F.lucarne(a, 4.0, -12.2, 39.6, 5.0, 5.4, 7.4)
    F.cheminee(a, -7.0, 2, 46, 11)
    F.potence(a, -1.4, -14, 24.0)
    F.gouttiere(a, 10.4, -14.05, 0, 37)
    V.pot(a, -9.6, -15.4, 13.2, 0.9)
    V.pot(a, -4.2, -15.4, 13.2, 0.7)
    tonneaux(a, (1.0, -15.4), r=1.0, h=2.4)
    a.moellons("Stone", -9, 9, 29, 36, -14, 4)
    fin(a, w, 38)
    V.col_toit_long(a, w, 38, 51, y0=-15.5)


def m05_herboriste(a):
    """Pans de bois, deux encorbellements et une bretèche ; bottes d'herbes qui sèchent."""
    w = 18
    V.etages(a, w, [niveau(0, 14, "pierre", V.T(-4.6, 0.5, 6, 9), W(4.6, 3.6, 5.4, 5.6, carreaux=(4, 3), tour="Wood", appui="Wood")),
                    niveau(14, 13, "chaux", W(-5.2, 3.6, 3, 5.4, tour=None, appui="Wood"), y=-15.0),
                    niveau(27, 12, "chaux", W(-4.6, 3, 3.2, 5, tour=None, appui="Wood", volets="Accent"), W(4.6, 3, 3.2, 5, tour=None, appui="Wood", volets="Accent"), y=-16.0)])
    V.porte_libre(a, -4.6)
    M.socle(a, w, sauf=((-7.8, -1.4),))
    for z, y in ((14, -14), (27, -15.0)):
        F.corbeaux(a, [-8.4 + 16.8 * i / 5 for i in range(6)], y, z, 1.0)
        a.poutre("Wood", (-9, y - 0.9, z + 0.3), (9, y - 0.9, z + 0.3), 0.5, 1.1, ch=0.12)
        a.face("Wood", [(-9, y, z), (9, y, z), (9, y - 1.0, z), (-9, y - 1.0, z)], (0, 0, -1))
    F.colombage(a, -9, 9, 15, 27, -15.0, (-8.6, -7.0, -3.4, 0.2, 8.6), decharge=((-3.0, -0.2),))
    F.colombage(a, -9, 9, 28, 39, -16.0, (-8.6, -2.2, 2.2, 8.6), croix=((-1.9, 1.9),))
    # bretèche : caisse de bois en saillie au premier
    for x0, y0, x1, y1 in ((1.2, -15.0, 1.6, -17.2), (1.6, -17.2, 7.6, -17.2), (7.6, -17.2, 8.0, -15.0)):
        L = math.hypot(x1 - x0, y1 - y0)
        with a.at(x0, y0, 0, rz=math.degrees(math.atan2(y1 - y0, x1 - x0))):
            a.boite("Wood", (L / 2, 0.15, 17.2), (L, 0.35, 2.4))
            a.boite("Wood", (L / 2, 0.15, 24.9), (L, 0.4, 1.0))
            F.fenetre(a, L / 2, 18.4, L - 0.4, 6.0, y=0, prof=0.3, tour=None, appui=None, carreaux=(3 if L > 4 else 1, 3))
        a.poutre("Wood", (x0, y0, 16), (x0, y0, 25.4), 0.4, 0.4)
    a.face("Wood", [(1.2, -15, 16), (8, -15, 16), (7.6, -17.2, 16), (1.6, -17.2, 16)], (0, 0, -1))
    a.pan("Accent", (1.0, -17.8, 25.3), (8.2, -17.8, 25.3), (8.0, -15.0, 26.8), (1.2, -15.0, 26.8), 1.6, 1.6, ep=0.12, sous=0.2, manque=0)
    F.corbeaux(a, (2.4, 6.8), -15.0, 16, 1.8, l=0.6, h=2.0)
    prof = [(-9, 39), (0, 56)]
    toit_front(a, w, 39, prof, y0=-17.4, baies=[dict(t="fen", x=0, z=43.5, l=3, h=4.4, tour=None, appui="Wood")])
    # le pignon avance sur l'encorbellement
    with a.at(y=0):
        a.mur("Wall", -9, 9, [(-9, 39), (0, 56), (9, 39)], 0.7, M.trous([dict(t="fen", x=0, z=43.5, l=3, h=4.4)]), z0=39, y=-16.0, dos=False, dessus=False, bouts=False)
        M.baie(a, dict(t="fen", x=0, z=43.5, l=3, h=4.4, tour=None, appui="Wood"), -16.0, "Glow")
    F.colombage(a, -5.4, 5.4, 39, 43.2, -16.0, (-5, -2, 2, 5))
    F.cheminee(a, -4.4, 5, 44, 14, pots=2)
    F.enseigne(a, -8.6, -14, 12.8, V.motif_bobine, lg=3.0, l=2.6, h=2.2)
    F.corde(a, (-8.6, -16.3, 26.0), (0.6, -16.3, 26.0), 0.4)
    if a.d:
        for i in range(8):
            x = -8.0 + i * 1.1
            a.revol("Accent", (x, -16.35, 23.9 - 0.3 * math.sin(PI * (i + 0.6) / 9)), [(0.0, 0), (0.45, 0.4), (0.3, 1.2), (0.08, 1.6)], 6)
    for x in (2.4, 4.6, 6.8):
        V.pot(a, x, -15.3, 0, 1.0)
    a.col((4.6, -15.3, 1.0), (6.4, 1.8, 2.0))
    a.col((4.6, -16.0, 20.8), (6.8, 2.2, 9.6))
    fin(a, w, 39)
    a.col((0, -14.9, 33), (w, 1.8, 12))
    col_toit(a, w, prof)


def m06_boulange(a):
    """La boulange (visitable) : large devanture, toit à croupe, grosse souche de four."""
    w = 22
    V.etages(a, w, [niveau(0, 15, "pierre", V.T(-6.4, 0.5, 6, 9, 1.4), W(4.4, 3.6, 9, 6.4, carreaux=(5, 3), arc=1.6)),
                    niveau(15, 14, "chaux", *[W(x, 3.4, 3.4, 6, arc=1.0, volets="Accent") for x in (-6.2, 0, 6.2)])], visite=(0,),
             dos={0: [W(6.0, 4.5, 3, 5, tour=None)]})
    V.porte_libre(a, -6.4, arc=1.4, visitable=True)
    M.socle(a, w, sauf=((-9.6, -3.2),))
    M.bandeau(a, w, 15, -14)
    M.bandeau(a, w, 29, -14, h=0.8, s=0.7)
    chaines_angle(a, w, 15.5, 28.4)
    toit_croupe(a, w, 29, 46, yh=-4.0)
    F.lucarne(a, 0, -12.6, 31.4, 4.6, 5.0, 5.6)
    F.cheminee(a, 6.0, 6, 34, 17, l=4.2, p=3.0, pots=3)
    V.store(a, -0.6, 9.4, 13.8, av=2.4, chute=1.4)
    F.enseigne(a, -10.4, -14, 14.2, V.motif_pain)
    F.potence(a, -1.8, -14, 11.0, lg=2.0)
    a.boite("Wood", (4.4, -15.3, 2.6), (8.6, 1.8, 0.35), j=0.03)
    for x in (0.8, 8.0):
        a.boite("Wood", (x, -15.3, 1.2), (0.4, 1.6, 2.4), sans="z-")
    if a.d:
        for i in range(7):
            a.revol("Accent", (1.2 + i * 1.1, -15.3, 2.8), [(0.45, 0), (0.55, 0.2), (0.35, 0.5), (0, 0.6)], 7)
    a.col((4.4, -15.3, 1.4), (8.6, 1.8, 2.8))
    F.sac(a, -10.0, -15.2, 0, 0.9, 1.9)
    a.col((-10.0, -15.2, 0.95), (1.8, 1.8, 1.9))
    V.fondation(a, w)
    V.col_coquille(a, w, 15, portes=[(-6.4, 6, 9.5)])
    a.col((0, 0, 22), (w, 28, 14))
    a.rampe((0, -15.4, 29), (0, -4, 46), w * 0.6)
    for s in (1, -1):
        a.rampe((s * w / 2, 5, 29), (0, 5, 46), 19)


def m07_tonnelier(a):
    """Atelier bas : grande porte charretière cintrée, comble de planches, douves et fûts."""
    w = 20
    V.etages(a, w, [niveau(0, 15, "pierre", V.T(-2.2, 0.3, 9, 9.6, 3.0), W(7.0, 4, 3.0, 4.6)),
                    niveau(15, 10, "planches", W(-6, 2.6, 3, 4.4, tour=None, appui="Wood"), W(6, 2.6, 3, 4.4, tour=None, appui="Wood"), y=-14.6)])
    V.porte_libre(a, -2.2, l=9, h=9.6, arc=3.0, z=0.3, marche=False)
    M.socle(a, w, sauf=((-7.9, 3.5),))
    F.corbeaux(a, (-9.2, -4.6, 0, 4.6, 9.2), -14, 15, 0.6)
    a.poutre("Wood", (-10, -14.5, 15.2), (10, -14.5, 15.2), 0.5, 0.9, ch=0.1)
    F.porte(a, 0, 16.0, 4.4, 8.0, y=-14.6, tour=None, marche=False, pp="Accent")
    prof = [(-10, 25), (0, 36)]
    toit_front(a, w, 25, prof, y0=-17.0, fini="Wood")
    with a.at():
        a.mur("Wood", -10, 10, [(-10, 25), (0, 36), (10, 25)], 0.6, [], z0=25, y=-14.6, dos=False, dessus=False, bouts=False)
    if a.d:
        for i in range(15):
            x = -9.3 + i * 18.6 / 14
            zh = 36 - abs(x) * 1.1 - 0.5
            a.boite("Wood", (x, -14.72, (25.4 + zh) / 2), (1.15, 0.24, zh - 25.4), j=0.03, sans="y+")
    M.palan(a, 0, -14.6, 29.0, av=3.6, chute=5.0, charge="")
    F.tonneau(a, 0, -17.7, 19.4, 0.9, 2.2)
    F.cheminee(a, 5.6, 4, 28, 12, pots=1)
    F.enseigne(a, -9.2, -14, 13.4, V.motif_tonneau, lg=3.2, l=2.8)
    tonneaux(a, (6.0, -15.6), (8.4, -15.4))
    F.tonneau(a, 7.2, -15.5, 2.8, 1.0, 2.4)
    a.col((7.2, -15.5, 4.0), (2.0, 2.0, 2.4))
    if a.d:
        for i in range(6):                                          # douves appuyées au mur
            x = -9.4 + i * 0.28
            a.poutre("Wood", (x, -15.4 - 0.05 * i, 0), (x + 0.1, -14.3, 6.4 + 0.15 * i), 0.24, 0.18)
    a.col((-8.7, -14.9, 3.0), (2.0, 1.2, 6.0))
    fin(a, w, 25)
    col_toit(a, w, prof)


def m08_ardoisiere(a):
    """Tout en ardoise, tourelle en encorbellement sur l'angle, comble à lucarne."""
    w = 16
    V.etages(a, w, [niveau(0, 15, "pierre", V.T(-3.4, 0.5, 6, 9), W(4.6, 4, 3.2, 5.4)),
                    niveau(15, 14, "ardoise", W(-3.8, 3.6, 3.4, 6, tour=None, appui="Wood", volets="Accent")),
                    niveau(29, 12, "ardoise", W(-3.8, 3, 3.4, 5, tour=None, appui="Wood"))])
    V.porte_libre(a, -3.4)
    M.socle(a, w, sauf=((-6.6, -0.2),))
    M.bandeau(a, w, 15, -14)
    M.bandeau(a, w, 41, -14, h=0.9, s=0.8)
    cx, cy, r = 4.2, -14.2, 3.5                                     # tourelle
    a.revol("Stone", (cx, cy, 13.0), [(0.3, 0), (1.2, 1.4), (2.6, 2.8), (r + 0.3, 4.2), (r + 0.3, 4.8), (r, 5.0)], 12)
    a.revol("Wall", (cx, cy, 18.0), [(r, 0), (r, 24.0)], 12)
    for z in (18.0, 29.0, 41.6):
        a.revol("Accent", (cx, cy, z), [(r - 0.05, 0), (r + 0.3, 0.1), (r + 0.3, 0.55), (r - 0.05, 0.65)], 12)
    for z in (21.0, 32.0):
        for az in (-60, 0, 60):
            with a.at(cx, cy, 0, rz=az):
                F.fenetre(a, 0, z, 1.7, 4.6, y=-r - 0.05, prof=0.05, tour=None, appui="Stone", carreaux=(2, 3))
    a.revol("Roof", (cx, cy, 42.0), [(r + 0.8, 0), (r * 0.75, 2.6), (r * 0.4, 6.0), (0.25, 10.0), (0, 10.4)], 12)
    a.revol("Accent", (cx, cy, 52.2), [(0.3, 0), (0.45, 0.5), (0.08, 1.0), (0.06, 2.6), (0, 2.8)], 6)
    V.toit_long(a, w, 41, 55, deb=1.2, rang=1.2, larg=1.3)
    F.lucarne(a, -3.6, -12.4, 42.6, 4.4, 5.6, 7.0, forme="cuivre")
    F.cheminee(a, -5.0, 3, 50, 10, pots=1)
    F.potence(a, -7.2, -14, 11.6, lg=2.0)
    F.enseigne(a, -7.4, -14, 26.0, F.motif_cle, lg=3.2, l=2.6, h=2.2)
    fin(a, w, 41)
    V.col_toit_long(a, w, 41, 55, y0=-15.2)
    a.col((cx, -15.9, 28.5), (6.4, 3.8, 27))


def m09_galerie(a):
    """Longue façade à galerie de bois couverte à l'étage."""
    w = 24
    V.etages(a, w, [niveau(0, 14, "pierre", V.T(0, 0.5, 6, 9, 2.0), W(-8, 3.8, 4, 5.2, arc=1.2), W(8, 3.8, 4, 5.2, arc=1.2)),
                    niveau(14, 13, "chaux", *[W(x, 0.6, 3.6, 7.8, volets="Accent", ouvert=0.95) for x in (-7.2, 0, 7.2)]),
                    niveau(27, 10, "chaux", *[W(x, 2.6, 2.8, 4.4) for x in (-8.4, -2.8, 2.8, 8.4)])])
    V.porte_libre(a, 0, arc=2.0, pp="Accent")
    M.socle(a, w, sauf=((-3.2, 3.2),))
    balcon(a, -11.2, 11.2, 14.4, 3.2, fer="Wood", sol="Wood")
    for x in (-10.9, -3.7, 3.7, 10.9):
        a.poutre("Wood", (x, -17.0, 14.4), (x, -17.0, 24.8), 0.5, 0.5, ch=0.08)
        for s in (-1, 1):
            if abs(x + s * 2) < 11:
                a.poutre("Wood", (x, -17.0, 22.6), (x + s * 1.8, -17.0, 24.6), 0.3, 0.3)
        a.col((x, -17.0, 19.6), (0.5, 0.5, 10.4))
    a.poutre("Wood", (-11.4, -17.0, 24.9), (11.4, -17.0, 24.9), 0.6, 0.6)
    a.pan("Roof", (-11.6, -18.0, 24.8), (11.6, -18.0, 24.8), (11.6, -14.0, 27.4), (-11.6, -14.0, 27.4), 1.1, 1.4, sous=0.3, manque=0)
    a.rampe((0, -18.0, 24.9), (0, -14.0, 27.5), 23.2)
    V.toit_long(a, w, 37, 49, deb=1.3)
    for x in (-5.0, 5.0):
        F.cheminee(a, x * 1.7, 1, 44, 10, pots=2)
    F.lucarne(a, 0, -12.0, 38.6, 6.0, 5.4, 7.0)
    F.enseigne(a, -11.0, -14, 13.0, F.motif_ancre, lg=3.0, l=2.6, h=2.2)
    for x in (-4.2, 4.2):
        F.lanterne(a, x, -16.4, 13.8, 0.9)
        a.poutre("Trim", (x, -16.4, 13.7), (x, -16.4, 14.0), 0.1)
    for x in (-8.6, 6.0):
        V.pot(a, x, -16.0, 14.4, 0.9)
    F.corde(a, (-10.9, -17.0, 22.0), (-3.7, -17.0, 22.0), 0.6)
    if a.d:
        for i, x in enumerate((-9.6, -7.6, -5.6)):
            a.boite("Accent" if i == 1 else "Wall", (x, -17.0, 20.2 - 0.3 * (i == 1)), (1.5, 0.14, 2.4), j=0.08)
    fin(a, w, 37)
    V.col_toit_long(a, w, 37, 49, y0=-15.3)


def m10_mareyeur(a):
    """Chez le mareyeur (visitable) : pignon à redents en brique passée, étal de poisson."""
    w = 18
    V.etages(a, w, [niveau(0, 15, "pierre", V.T(4.2, 0.5, 6, 9), W(-4.4, 3.6, 5.6, 5.8, carreaux=(4, 3))),
                    niveau(15, 13, "chaux", W(-4.2, 3.4, volets="Accent"), W(4.2, 3.4, volets="Accent")),
                    niveau(28, 11, "chaux", W(-3.6, 2.6, 2.8, 4.8), W(3.6, 2.6, 2.8, 4.8))], visite=(0,), dos={0: [W(-4.5, 4.5, 3, 5, tour=None)]})
    V.porte_libre(a, 4.2, visitable=True, pp="Accent")
    M.socle(a, w, sauf=((1.0, 7.4),))
    M.bandeau(a, w, 15, -14)
    M.bandeau(a, w, 28, -14, h=0.6, s=0.35)
    M.bandeau(a, w, 39, -14, h=0.9, s=0.7)
    marches = [(9, 42.4), (7, 45.6), (5, 48.8), (3, 52.0), (1.6, 55.2)]
    g = []
    for i, (x, z) in enumerate(marches):
        g += [(-x, z), (-marches[i + 1][0] if i + 1 < len(marches) else 0, z)]
    g[-1] = (0, marches[-1][1])
    prof = g + [(-x, z) for x, z in reversed(g[:-1])]
    t = [dict(t="rond", x=0, z=44.6, l=3.2, h=3.2)]
    a.mur("Wall", -9, 9, prof, 1.0, M.trous(t), z0=39, y=-14, bouts=True)
    a.redents("Wall", prof, 1.0, -14)
    M.baie(a, t[0], -14, "Glow")
    for i, (x, z) in enumerate(marches):
        x2 = marches[i + 1][0] if i + 1 < len(marches) else 0
        for s in ((-1, 1) if x2 else (0,)):
            a.boite("Stone", (s * (x + x2) / 2, -13.5, z + 0.2), (x - x2 + 0.3 if x2 else 2 * x + 0.3, 1.6, 0.42), j=0.02)
    # toit derrière le pignon à redents, caché sous ses marches
    M.toit_pignon(a, w, -13.0, 14.3, [(-9, 39), (0, 52)])
    with a.at(rz=180):
        a.mur("Wall", -9, 9, [(-9, 39), (0, 52), (9, 39)], 0.9, z0=39, y=-14, dos=False, dessus=False, bouts=False)
    F.cheminee(a, -4.6, 5, 43, 13)
    V.store(a, -8.6, -0.2, 12.6, av=3.0, chute=1.8)
    F.enseigne(a, 8.4, -14, 14.4, F.motif_poisson)
    F.potence(a, 8.2, -14, 11.0, lg=2.0)
    a.boite("Stone", (-4.6, -15.6, 2.8), (7.2, 2.6, 0.45), j=0.03)
    for x in (-7.6, -1.6):
        a.boite("Stone", (x, -15.6, 1.3), (0.8, 2.2, 2.6), sans="z-")
    if a.d:
        for i in range(10):
            F.poisson(a, -7.6 + (i % 5) * 1.3, -16.2 + 0.9 * (i // 5), 3.2, a.u(1.3, 1.8), rz=a.u(-20, 20), incl=0)
    F.caisse(a, -8.0, -17.8, 0, (1.8, 1.8, 1.5))
    a.col((-4.6, -15.6, 1.5), (7.2, 2.6, 3.0))
    a.col((-8.0, -17.8, 0.75), (1.8, 1.8, 1.5))
    V.fondation(a, w)
    V.col_coquille(a, w, 15, portes=[(4.2, 6, 9.5)])
    a.col((0, 0, 27), (w, 28, 24))
    col_toit(a, w, [(-9, 39), (0, 52)])


def m11_tisserande(a):
    """Chez la tisserande (visitable) : pignon en cintre, fenêtre haute à meneaux."""
    w = 20
    V.etages(a, w, [niveau(0, 15, "pierre", V.T(-5.4, 0.5, 6, 9, 1.8), W(4.4, 3.8, 6.0, 5.6, carreaux=(4, 3), arc=1.2)),
                    niveau(15, 15, "chaux", W(0, 2.6, 12.4, 9.0, carreaux=(8, 3))),
                    niveau(30, 9, "chaux", W(-5.6, 2.4, 3, 4.2, volets="Accent"), W(5.6, 2.4, 3, 4.2, volets="Accent"))], visite=(0,),
             dos={0: [W(5.0, 4.5, 3, 5, tour=None)]})
    V.porte_libre(a, -5.4, arc=1.8, visitable=True, pp="Accent")
    M.socle(a, w, sauf=((-8.6, -2.2),))
    M.bandeau(a, w, 15, -14)
    M.bandeau(a, w, 30, -14, h=0.6, s=0.4)
    M.bandeau(a, w, 39, -14, h=0.8, s=0.7)
    arc = [(-10 * math.cos(PI * i / 14), 39 + 15 * math.sin(PI * i / 14) ** 0.85) for i in range(8)]
    arc[-1] = (0, 54)
    prof = [(x, z) for x, z in arc]
    V.pignon(a, w, 39, V.demi(prof), baies=[dict(t="rond", x=0, z=43.5, l=4, h=4)], tranche="Stone")
    M.toit_pignon(a, w, -13.4, 14.3, prof)
    a.revol("Stone", (0, -13.6, 54.2), [(0.8, 0), (0.8, 0.5), (0.35, 0.9), (0.7, 1.7), (0.0, 2.4)], 8)
    F.cheminee(a, 6.0, 4, 45, 13)
    for s in (-1, 1):
        a.poutre("Trim", (s * 6.6, -14, 29.2), (s * 6.6, -15.8, 29.2), 0.2)
    a.poutre("Wood", (-6.8, -15.7, 29.2), (6.8, -15.7, 29.2), 0.3)
    if a.d:                                                         # écheveaux teints qui sèchent
        for i in range(9):
            x = -5.6 + i * 1.4
            p = ("Accent", "Wall", "Stone")[i % 3]
            for d in (-0.22, 0.22):
                a.tube(p, [(x + d * 0.3, -15.7, 29.4), (x + d, -15.75, 28.5), (x + d, -15.75, 27.5), (x, -15.75, 27.0 - 0.25 * (i % 2))], 0.22, 5)
    F.enseigne(a, 9.2, -14, 13.8, V.motif_bobine)
    F.potence(a, -1.0, -14, 11.6, lg=2.0)
    for x in (2.6, 6.2):
        V.pot(a, x, -15.2, 0, 1.0)
    a.col((4.4, -15.2, 1.0), (5.4, 1.6, 2.0))
    V.fondation(a, w)
    V.col_coquille(a, w, 15, portes=[(-5.4, 6, 9.5)])
    a.col((0, 0, 27), (w, 28, 24))
    col_toit(a, w, prof)


def m12_double(a):
    """Deux pignons jumeaux sur une large façade, quatre niveaux."""
    w = 24
    V.etages(a, w, [niveau(0, 14, "pierre", V.T(-6.2, 0.5, 6, 9), V.T(6.2, 0.5, 6, 9)),
                    niveau(14, 13, "chaux", *[W(x, 3.4, 3.2, 5.8, volets="Accent") for x in (-8.6, -3.4, 3.4, 8.6)]),
                    niveau(27, 12, "chaux", *[W(x, 3.0, 3.2, 5.2, arc=1.0) for x in (-6, 6)]),
                    niveau(39, 9, "planches", *[W(x, 2.2, 2.8, 4.2, tour=None, appui="Wood") for x in (-6, 0, 6)], y=-14.6)])
    V.porte_libre(a, -6.2)
    V.porte_libre(a, 6.2, pp="Accent", nom="porte_droite")
    M.socle(a, w, sauf=((-9.4, -3.0), (3.0, 9.4)))
    M.bandeau(a, w, 14, -14)
    M.bandeau(a, w, 27, -14, h=0.5, s=0.3)
    F.corbeaux(a, (-11.2, -6, 0, 6, 11.2), -14, 39, 0.6)
    a.poutre("Wood", (-12, -14.5, 39.2), (12, -14.5, 39.2), 0.5, 0.8, ch=0.1)
    for s in (-1, 1):
        with a.at(s * 6, 0, 0):
            prof = [(-6, 48), (0, 60 if s < 0 else 58)]
            with a.at():
                a.mur("Wood", -6, 6, V.demi(prof), 0.7, M.trous([dict(t="rond", x=0, z=51, l=2.4, h=2.4)]), z0=48, y=-14.6, dos=False, dessus=False, bouts=False)
                M.baie(a, dict(t="rond", x=0, z=51, l=2.4, h=2.4), -14.6, "Glow")
            with a.at(rz=180):
                a.mur("Wall", -6, 6, V.demi(prof), 0.9, z0=48, y=-14, dos=False, dessus=False, bouts=False)
            M.toit_pignon(a, 12, -16.0, 14.3, prof)
            for q in (-1, 1):
                F.rives(a, [(q * 6, 47.6), (0, prof[1][1] - 0.4)], -16.1)
            col_toit(a, 12, prof)
    F.cheminee(a, 0, 4, 48, 13, pots=2)
    F.gouttiere(a, 0, -14.6, 0, 47.4)
    F.potence(a, -11.2, -14, 11.6, lg=2.0)
    F.potence(a, 11.2, -14, 11.6, lg=2.0)
    F.enseigne(a, -11.2, -14, 25.0, F.motif_chope, lg=3.2, l=2.8, h=2.2)
    a.moellons("Stone", -11, 11, 29, 37, -14, 5)
    F.tirants(a, [(-9.6, 26.0), (0, 26.0), (9.6, 26.0)], -14.05)
    fin(a, w, 48)


# -- intérieurs -------------------------------------------------------------------------------------


def salle(a, w, sol="planches"):
    """Sol, plafond à solives d'un rez visitable ; rend la demi-largeur intérieure."""
    X = w / 2 - 0.9
    if sol == "planches":
        F.planches(a, "Wood", -X, X, -13.1, 13.1, 0.5, 1.6, 0.25, sens="y")
    else:
        B.dallage(a, -X, X, -13.1, 13.1, 0.5, 3.6)
    B.plafond(a, -X, X, -13.1, 13.1, 14.4)
    F.planches(a, "Wood", -X, X, -13.1, 13.1, 15.0, 1.8, 0.3, sens="x")
    B.solives(a, -X, X, -11.5, 11.5, 14.4, 5)
    a.point("entree", "marche", 0, -6, 0.5)
    return X


def boulange_int(a):
    X = salle(a, 22, "dalles")
    # four à pain au fond
    a.boite("Stone", (4.6, 10.6, 2.2), (9.6, 4.6, 3.4), j=0.05, sans="z-")
    a.boite("Stone", (4.6, 11.2, 7.0), (9.0, 3.6, 6.2), haut=(5.0, 3.0), j=0.04)
    a.boite("Stone", (4.6, 11.8, 12.2), (3.4, 2.4, 4.4), j=0.03)
    arc = [(4.6 - 2.6 * math.cos(PI * i / 8), 4.0 + 2.6 * math.sin(PI * i / 8)) for i in range(9)]
    for (x0, z0), (x1, z1) in zip(arc, arc[1:]):
        a.poutre("Stone", (x0, 9.2, z0), (x1, 9.2, z1), 0.8, 0.9, haut=(0, 1, 0))
    a.extrude("Trim", [(x, 9.35, z - 0.1) for x, z in arc], (0, 0.2, 0))
    a.extrude("Glow", [(4.6 + (x - 4.6) * 0.75, 9.25, 4.1 + (z - 4.0) * 0.55) for x, z in arc], (0, 0.1, 0))
    a.point("four", "feu", 4.6, 8.4, 5.0, portee=18, couleur=[255, 140, 60])
    a.col((4.6, 10.9, 7.2), (9.6, 4.4, 13.4))
    # comptoir et pains
    a.boite("Wood", (3.6, 1.0, 3.65), (10.0, 2.4, 0.35), j=0.03)
    for i in range(7):
        a.boite("Wood", (-0.8 + i * 1.45, 0.2, 2.0), (1.38, 0.3, 3.0), j=0.03, sans="z-")
    for x in (-1.2, 8.4):
        a.boite("Wood", (x, 1.0, 2.0), (0.35, 2.0, 3.0))
    a.col((3.6, 1.0, 2.1), (10.0, 2.4, 3.4))

    def pain(x, y, z, e=1.0):
        a.revol("Accent", (x, y, z), [(0.5 * e, 0), (0.66 * e, 0.22 * e), (0.45 * e, 0.55 * e), (0.0, 0.66 * e)], 8, mod=lambda t, q: 1 + 0.12 * math.cos(2 * t))
    for i in range(6):
        pain(0.0 + i * 1.5, 0.9 + 0.4 * (i % 2), 3.83)
    with a.at(X, -2, 0, rz=-90):
        B.rayon(a, 0, -0.9, 0.5, 8.0, 9.0, 1.6, 4, contenu="pots")
    B.table(a, -5.4, 5.0, 0.5, 5.6, 3.2, rz=90)
    a.boite("Sail", (-5.4, 4.2, 4.1), (2.2, 2.6, 0.1), sans="z-")
    for y in (4.0, 6.2):
        pain(-5.4, y, 4.05, 0.9)
    for x, y in ((-8.6, 10.8), (-6.6, 11.4), (-8.8, 8.6)):
        F.sac(a, x, y, 0.5, 1.0, 2.2)
    a.col((-7.8, 10.4, 1.6), (4.0, 4.6, 2.2))
    F.tonneau(a, 8.6, -10.8, 0.5, 1.1, 2.8)
    a.col((8.6, -10.8, 1.9), (2.2, 2.2, 2.8))
    for x, y in ((-3, -5), (4, -2)):
        B.suspension(a, x, y, 14.2, 3.2, 1.1)
    a.point("boulanger", "pnj", 3.6, 4.6, 0.5, regard="-Y")
    a.point("fond", "marche", -2.0, 8.0, 0.5)


def mareyeur_int(a):
    X = salle(a, 18, "dalles")
    for x, lg in ((-3.6, 6.4),):
        a.boite("Stone", (x, 1.5, 3.4), (lg, 3.0, 0.5), j=0.03)
        for s in (-1, 1):
            a.boite("Stone", (x + s * (lg / 2 - 0.5), 1.5, 1.8), (0.8, 2.6, 2.7), sans="z-")
        for i in range(12):
            F.poisson(a, x - 2.8 + (i % 6) * 1.05, 0.8 + 1.2 * (i // 6), 3.8, a.u(1.1, 1.6), rz=a.u(-30, 30), incl=0)
        a.col((x, 1.5, 2.1), (lg, 3.0, 3.2))
    with a.at(-X, 0, 0, rz=90):
        B.rayon(a, 4.0, -0.9, 0.5, 7.0, 8.0, 1.6, 3, contenu="pots")
        F.filet(a, [(-12, -0.3, 12.5), (-2, -0.3, 12.5), (-2.6, -0.5, 6), (-11.4, -0.5, 6)], 8, 7, 0.3, l=0.09, flotteurs=6)
    for x, y in ((-6.4, 10.8), (-4.0, 11.2), (6.2, 10.8)):
        F.tonneau(a, x, y, 0.5, 1.15, 3.0)
        a.col((x, y, 2.0), (2.3, 2.3, 3.0))
    F.casier(a, -5.6, -8.6, 0.5, rz=25)
    a.col((-5.6, -8.6, 1.4), (3.6, 2.6, 1.8))
    F.corde(a, (-X, 7.4, 12.2), (X, 7.4, 12.2), 0.5)
    for i in range(9):
        F.poisson(a, -6.4 + i * 1.6, 7.4, 12.0 - 0.45 * math.sin(PI * (i + 1) / 10), 1.7)
    B.table(a, 4.6, 5.2, 0.5, 3.6, 2.4)
    B.tabouret(a, 6.6, 5.2, 0.5)
    B.bougie(a, 4.0, 5.2, 4.0)
    for x, y in ((-2, -5), (3, 3)):
        B.suspension(a, x, y, 14.2, 3.4, 1.1)
    a.point("mareyeur", "pnj", -3.6, 5.0, 0.5, regard="-Y")
    a.point("fond", "marche", 1.0, 9.0, 0.5)


def tisserande_int(a):
    X = salle(a, 20)
    # métier à tisser
    with a.at(3.8, 6.4, 0.5):
        for x in (-3.4, 3.4):
            for y in (-2.6, 2.6):
                a.boite("Wood", (x, y, 3.6), (0.6, 0.6, 7.2), j=0.03, sans="z-")
            a.poutre("Wood", (x, -2.6, 6.9), (x, 2.6, 6.9), 0.5)
            a.poutre("Wood", (x, -2.6, 2.6), (x, 2.6, 2.6), 0.4)
        for y, z in ((-2.6, 3.4), (2.6, 4.6), (0, 7.2)):
            a.poutre("Wood", (-3.7, y, z), (3.7, y, z), 0.6, 0.6, ch=0.12)
        for i in range(15):
            x = -2.9 + i * 0.41
            a.poutre("Sail", (x, -2.6, 3.75), (x, 2.6, 4.95), 0.07)
        a.boite("Accent", (0, -1.8, 4.0), (6.0, 1.6, 0.12), rot(13))
        a.col((0, 0, 3.7), (7.4, 5.8, 7.4))
    B.banc(a, 3.8, 1.8, 0.5, 4.6)
    with a.at(-X, 0, 0, rz=90):
        B.cheminee_int(a, 5.0, 0, 0.5, 14.0, l=5.6, marmite=True)
    with a.at(X, 0, 0, rz=-90):
        for i, z in enumerate((3.4, 6.4, 9.4)):
            a.boite("Wood", (3.0, -0.9, z), (9.0, 1.8, 0.25))
            for k in range(7):
                p = ("Accent", "Sail", "Rope")[(i + k) % 3]
                a.revol(p, (-0.6 + k * 1.25, -1.6, z + 0.68), [(0.2, 0), (0.55, 0.05), (0.55, 1.3), (0.2, 1.35)], 8, rot(-90))
        for x in (-1.4, 7.4):
            a.boite("Wood", (x, -0.9, 5.0), (0.3, 1.8, 9.6), sans="z-")
        a.col((3.0, -0.9, 5.0), (9.0, 1.8, 9.6))
    B.tapis(a, -1.0, -5.0, 0.5, 6.0, 7.0)
    B.table(a, 5.0, -8.0, 0.5, 5.0, 3.0)
    B.chaise(a, 5.0, -5.6, 0.5)
    B.bougie(a, 6.2, -8.0, 4.0)
    for i in range(3):
        a.boite(("Accent", "Sail", "Accent")[i], (4.2, -8.2, 4.1 + i * 0.22), (2.6 - i * 0.2, 2.0, 0.2), rot(0, 0, i * 7))
    B.coffre(a, -7.6, -3.6, 0.5, rz=90)
    for x, y in ((-2, -5), (-1, 6)):
        B.suspension(a, x, y, 14.2, 3.4, 1.1)
    a.point("tisserande", "pnj", 3.8, -0.6, 0.5, regard="-Y")
    a.point("fond", "marche", -3.0, 10.0, 0.5)


def _m(nom, titre, fn, w, notes, stone=V.GRANIT, wall=V.CREME, accent=(96, 130, 128), **k):
    V.modele("mareval_maison_" + nom, titre, "A", "maison", fn, f"Largeur {w}. {notes}", coul={"Stone": stone, "Wall": wall, "Accent": accent},
             plus={"largeur": w}, **k)


_m("09_voilerie", "La voilerie", m01_voilerie, 24, "Basse, banne rayée, long toit à trois lucarnes.", wall=V.OCRE, accent=(78, 118, 132))
_m("10_lanternes", "La maison aux lanternes", m02_lanternes, 16, "Quatre niveaux, deux balcons de fer, pignon en flèche.", V.GRANIT_R, V.ROSE, (92, 120, 108))
_m("11_saleur", "Le saleur", m03_saleur, 20, "Pignon à pans brisés, palan, saloir.", wall=V.SAUGE, accent=(156, 96, 74))
_m("12_escalier", "La maison à l'escalier", m04_escalier, 22, "Escalier extérieur et palier praticables, deux portes.", V.GRANIT_B, V.BLEU, (174, 128, 82))
_m("13_herboriste", "L'herboriste", m05_herboriste, 18, "Pans de bois, bretèche, bottes d'herbes.", wall=V.CREME, accent=(112, 132, 90))
_m("14_boulange", "La boulange", m06_boulange, 22, "Visitable. Devanture, toit à croupe.", V.GRANIT_R, V.PAILLE, (160, 90, 72),
   alias=V.MAISON_V, visitable=True, interieur=boulange_int)
_m("15_tonnelier", "Le tonnelier", m07_tonnelier, 20, "Basse, porte charretière, comble de planches.", accent=(104, 126, 140))
_m("16_tourelle", "La maison à tourelle", m08_ardoisiere, 16, "Façade d'ardoise et tourelle d'angle.", V.GRANIT_B, (120, 134, 146), (150, 176, 166))
_m("17_galerie", "La maison à galerie", m09_galerie, 24, "Galerie de bois couverte à l'étage.", wall=V.PAILLE, accent=(86, 122, 118))
_m("18_mareyeur", "Le mareyeur", m10_mareyeur, 18, "Visitable. Pignon à redents, étal de pierre.", V.GRANIT, V.BRIQUE, (86, 128, 136),
   alias=V.MAISON_V, visitable=True, interieur=mareyeur_int)
_m("19_tisserande", "La tisserande", m11_tisserande, 20, "Visitable. Pignon cintré, grande verrière à meneaux.", V.GRANIT_R, V.VERDAU, (172, 110, 96),
   alias=V.MAISON_V, visitable=True, interieur=tisserande_int)
_m("20_pignons_jumeaux", "Les jumelles du quai", m12_double, 24, "Deux pignons jumeaux, deux portes.", wall=V.GRIS, accent=(146, 92, 80))
