"""Lot 3 : modules de la muraille d'Auréval (travée droite, angle, tour), au profil unique de aureval_portes_mur."""
import math

import aureval_portes_mur as MUR
import aureval_portes_outils as B

ZC, ME, MI, TAU = B.ZC, B.ME, B.MI, math.tau
R, RI = 12.0, 8.6                                   # tour : rayon extérieur et intérieur au niveau du chemin de ronde


def entier(m):
    """Pas de retrait des faces enfouies : sur ces grands pans, il laissait des fentes noires le long des piédroits."""
    m._enfouis = lambda ilots, fermes: ilots


def travee(m):
    entier(m)
    MUR.courtine(m, -24, 24, 3, jeu=.03)


def angle(m):
    """Coin sortant : le profil balayé en L (dehors -Y puis +X), chemin de ronde continu, tourelle pleine sur l'arête."""
    entier(m)
    P = MUR.PROFIL if m.lod < 2 else [MUR.PROFIL[i] for i in (0, 1, 4, 5, 6, 9)]
    k = len(P)
    pts = [(-32, o, z) for o, z in P] + [(-o, o, z) for o, z in P] + [(-o, 32, z) for o, z in P]
    F = [(i * k + j, i * k + (j + 1) % k, (i + 1) * k + (j + 1) % k, (i + 1) * k + j) for i in range(2) for j in range(k)]
    m.ajoute("Stone", pts, F + [tuple(range(k))[::-1], tuple(2 * k + j for j in range(k))])
    for rz, x0, x1, dehors, dedans, bay in ((0, -32, 7.6, (-32, 5.8), (-32, -6.6), (-31.97, 6)), (90, -7.6, 32, (-5.8, 32), (6.6, 32), (-6, 31.97))):
        with m.a(0, 0, 0, rz):
            MUR.arcature(m, *bay, 2, bout=.03)
            MUR.couronnement(m, *((x0 + .05, 6.6) if rz == 0 else (-6.6, x1 - .05)))
            MUR.dallage(m, *((x0, -5.8) if rz == 0 else (6.6, x1)))
            MUR.parapets(m, x0, x1, dehors, dedans)
            MUR.collision(m, x0, x1)
            if not m.lod:
                with m.a(0, ME):
                    m.pierres(bay[0] + 1.6, bay[1] - 1.6, 25.6, 35.2, (), .3)
    if m.lod < 2:                                    # dalles du coin
        for i in range(2):
            for j in range(2):
                m.bx("StoneD" if (i + j) % 2 else "StoneB", -5.75 + i * 6.2, -5.9 + j * 6.0, ZC - .5, 6.1, 5.9, .5 - .02 * (i + j))
    # tourelle d'angle, hors du chemin de ronde
    m.tour("Stone", [(5.2, -20), (5.2, 0), (4.2, 8), (3.8, 18), (3.8, 54)], 8, 8.0, -8.0)
    m.ceinture("StoneB", 8.0, -8.0, 3.8, 45.4, 1.0, 8)
    m.tour("StoneB", [(.1, 53.6), (4.4, 54), (4.6, 55.4), (.1, 55.4)], 8, 8.0, -8.0)
    m.tour("Roof", [(4.6, 55.4), (2.4, 60), (.15, 68)], 8, 8.0, -8.0)
    m.tour("Or", [(.05, 67), (.5, 68), (.05, 70)], 5, 8.0, -8.0)
    m.col((8.0, -8.0, 18), (6.4, 6.4, 76), 45)


def tour(m):
    """Tour ronde à cheval sur la courtine ; le chemin de ronde la traverse par deux portes."""
    entier(m)
    for a, b in ((-24, -R + 4), (R - 4, 24)):                # bouts noyés dans la tour
        d = (a, -12.2) if a < 0 else (12.2, b)
        MUR.courtine(m, a, b, 1, None, d, d, jeu=.03)
    m.tour("Stone", [(15.6, -20), (15.6, 0), (13.6, 8), (12.4, 18), (R, 30), (R, 47.4)], 20)
    m.tour("StoneD", [(.1, 47.4), (R - .2, 47.4), (R - .2, 48), (.1, 48)], 20)
    portes = [(-24, 24, 48, 58), (156, 204, 48, 58)]
    m.mur_rond("Stone", 0, 0, R, RI, [48, 58, 62], 24, portes, -90, 270)
    for z, h in ((45.4, 1.0), (62.4, .9)):
        if z > 48:
            m.ceinture("StoneB", 0, 0, R, z, h, 20)
    m.tour("StoneB", [(.1, 62), (R + .6, 62), (R + 1.8, 64), (R + 1.8, 65), (.1, 65)], 20)
    m.tour("Roof", [(.1, 65), (14.2, 65), (14.4, 65.8), (10.4, 68.6), (6.6, 74), (3.6, 82), (1.4, 90), (.15, 96)], 20)
    m.tour("Or", [(.05, 95), (.9, 96), (.6, 96.8), (.3, 97), (.6, 97.6), (.05, 100)], 8)
    for k in range(8):
        a = 45 * k + 22.5
        if abs(math.sin(math.radians(a))) > .5:       # contreforts, hors de la courtine
            m.nervure("Stone", [(16.4, -20), (16.4, 0), (14.2, 8), (12.8, 18), (12.4, 30), (12.4, 62)], 2.2, 10.0, a)
            c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
            m.col((14.4 * c, 14.4 * s, -6), (3.6, 2.3, 28), a)
    for a in (-90, 90):
        with m.a(0, 0, 0, a + 90):
            m.lancette(0, 50, 2.2, 8.5, -R + .1, .75, .5)
    if m.lod < 2:
        m.banniere(0, 44, 5.6, 24, -R - .9, "Cloth", 0)
    else:
        m.bx("Cloth", -2.8, -R - 1.2, 20, 5.6, .5, 24)
    if not m.lod:
        m.pierres_rond(0, 0, lambda z: R, 30, 45, .28, sauf=[(-30, 30, 0, 62), (150, 210, 0, 62), (255, 285, 16, 46)])
        for q in (-1, 1):
            with m.a(q * (RI - .5), 0, 0):
                m.lumiere(-q * 1.5, 0, 56, 26, 1.2)
    m.col_disque(0, 0, 14.0, -20, 8), m.col_disque(0, 0, R + .5, 8, 48)
    m.col_anneau(0, 0, RI - .1, R + .2, 48, 63, 26, 154, 6), m.col_anneau(0, 0, RI - .1, R + .2, 48, 63, 206, 334, 6)
    m.col_disque(0, 0, R + 1.6, 62, 68)


def _r(nom, pos, rz):
    return dict(nom=nom, position=pos, rot_z=rz)


MODELES = [
    dict(nom="muraille_travee", fn=travee, type="muraille", visitable=True, lod=True, lod1=.8, lod2=.4, maxi=9000, pieces=8, notes="Travée droite de 48 studs, dehors -Y. Chemin de ronde à 48."),
    dict(nom="muraille_angle", fn=angle, type="muraille", visitable=True, lod=True, lod1=.8, lod2=.4, maxi=12000, pieces=8, notes="Angle sortant à 90 degrés (dehors -Y puis +X), tourelle sur l'arête."),
    dict(nom="muraille_tour", fn=tour, type="muraille", visitable=True, lod=True, lod1=.8, lod2=.4, maxi=14000, pieces=8, notes="Tour ronde de 48 studs de raccord à raccord ; le chemin de ronde la traverse."),
]
_E, _O = [24.0, 0.0, 0.0], [-24.0, 0.0, 0.0]
ENSEMBLES = {
    "muraille_travee": dict(lot=3, parties=["muraille_travee"], borne=(24, 20), points=dict(arrivee=[-22.0, 0.0, 48.0], bout=[22.0, 0.0, 48.0]), raccords=[_r("est", _E, 0.0), _r("ouest", _O, 180.0)]),
    "muraille_angle": dict(lot=3, parties=["muraille_angle"], borne=(34, 34), points=dict(arrivee=[-30.0, 0.0, 48.0], bout=[0.0, 30.0, 48.0]), raccords=[_r("ouest", [-32.0, 0.0, 0.0], 180.0), _r("nord", [0.0, 32.0, 0.0], 90.0)]),
    "muraille_tour": dict(lot=3, parties=["muraille_tour"], borne=(24, 20), points=dict(arrivee=[-22.0, 0.0, 48.0], centre=[0.0, 0.0, 48.0], bout=[22.0, 0.0, 48.0]), raccords=[_r("est", _E, 0.0), _r("ouest", _O, 180.0)]),
}
