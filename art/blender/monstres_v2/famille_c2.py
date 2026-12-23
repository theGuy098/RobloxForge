"""Bestiaire_c, lot 2. Une fonction par monstre ; descriptions dans descriptions/<id>.md."""
from math import cos, pi, sin

import numpy as np

from corps_c import AR, AV, Corde, grossir, lerp, main_griffue, ouvrir, patte_bete, patte_sabot, pencher, pied_bete, pivots_bipede, pivots_quadrupede, poing, rang
from sculpt_c import (A, Piece, Sculpt, anneau, d_bande, d_cap, d_ell, d_et, d_non, d_ou, d_plan, d_sym, d_zigzag, dard, decalque, dents, deux, dome,
                      fusion, griffe, gueule_bas, lame, meche, meches, monstre, oeil, oriente, paire, penne, pic, poser, tuyau)

IVOIRE = (246, 236, 208)
NUIT = (44, 38, 56)
BOUCHE = (214, 42, 66)


@monstre({"corps": (196, 82, 66), "fonce": (104, 30, 48), "creme": (246, 214, 180), "vert": (88, 224, 66), "dent": IVOIRE, "sombre": NUIT, "bouche": BOUCHE})
def herisson_des_digues(m):
    pivots_quadrupede(m, (0, 0.9, 1.3), (0, -0.4, 1.3), (0, -0.75, 1.3), (0, -0.95, 1.3), (0, -1.35, 1.1), (0, 1.5, 1.0), (0, 2.1, 1.0))
    s = Sculpt(k=0.3).ell((0, 0.35, 1.45), (1.12, 1.3, 1.05)).cap((0, -0.6, 1.3), (0, -0.95, 1.3), 0.72, 0.6)
    p = s.mailler("fonce", 200, res=50)
    p.peindre("corps", d_plan((0, 0, 1.05), (0, -0.25, 1)))
    p.peindre("creme", d_ell((0, 0.1, 0.45), (0.85, 1.5, 0.42)))
    poser(m, "Colonne", p)
    # pieux : spirale serrée sur le dôme, couchés vers l'arrière, collerette autour de la tête
    ps = []
    for i, d in enumerate(dome(54, -0.12)):
        if d[1] < -0.8 and d[2] < 0.55:
            continue
        b = A((0, 0.35, 1.45)) + d * (1.0, 1.16, 0.93)
        v = d + A((0, 0.42, 0.22))
        ps.append(dard("fonce", "creme", b, v, 0.92 + 0.16 * ((i * 5) % 3 - 1), 0.19, part=0.5))
    poser(m, "Colonne", fusion(*ps))
    # tête : front bas, museau retroussé
    s = Sculpt(k=0.22).ell((0, -1.2, 1.32), (0.68, 0.6, 0.56)).cap((0, -1.55, 1.24), (0, -2.2, 1.2), 0.38, 0.2)
    s.cap((0.14, -1.72, 1.56), (0.6, -1.4, 1.74), 0.11, 0.16, k=0.08).ell((0.42, -1.42, 1.12), (0.26, 0.3, 0.24))
    s.cap((0, -1.5, 0.9), (0, -2.6, 0.92), 0.22, 0.2, op="-", k=0.04)
    p = s.mailler("corps", 230, res=54)
    p.peindre("creme", d_et(d_sym(d_ell((0.22, -1.95, 1.02), (0.42, 0.75, 0.3))), d_plan((0, -1.35, 0), (0, 1, 0))))
    p.peindre("bouche", d_cap((0, -1.5, 0.9), (0, -2.6, 0.92), 0.245, 0.225))
    poser(m, "Tete", p)
    s = Sculpt(k=0.05).ell((0, -2.4, 1.3), (0.17, 0.15, 0.14))
    poser(m, "Tete", s.mailler("sombre", 24, res=16))
    deux(m, "Tete", oeil(p, (0.4, -1.66, 1.42), (0.72, -0.7, 0.12), 0.3, forme="colere", angle=6, iris="vert", reflet="dent", fente=True))
    deux(m, "Tete", fusion(lame("corps", [(0.42, -1.05, 1.65), (0.72, -1.0, 2.0), (0.92, -0.92, 2.5)], [0.2, 0.25], [0.09, 0.09], (1, 0, -0.6)),
                           lame("creme", [(0.46, -1.13, 1.72), (0.72, -1.09, 2.02), (0.88, -1.0, 2.36)], [0.1, 0.15], [0.05, 0.05], (1, 0, -0.6))))
    # bois de saule moussus
    def rameau(pts, r):
        n = len(pts) - 1
        rr = [r * (1 - 0.4 * i / n) for i in range(n)]
        return lame("vert", pts, rr, rr, (0, 1, 0), cotes=5)
    deux(m, "Tete", fusion(rameau([(0.24, -1.35, 1.75), (0.42, -1.45, 2.2), (0.8, -1.5, 2.65), (0.85, -1.65, 3.3)], 0.14), rameau([(0.4, -1.45, 2.15), (0.42, -1.85, 2.4), (0.36, -1.98, 2.85)], 0.11),
                           rameau([(0.76, -1.5, 2.6), (1.2, -1.45, 2.8), (1.38, -1.55, 3.2)], 0.1)))
    deux(m, "Tete", dents("dent", [(0.1, -2.15, 1.06), (0.19, -1.95, 1.06), (0.22, -1.72, 1.07)], [(0.05, 0, -1)] * 3, [0.32, 0.18, 0.16], 0.065))
    gueule_bas(m, "Machoire", "creme", "bouche", "bouche", [(0, -1.35, 0.94), (0, -1.75, 0.68), (0, -2.05, 0.54)], [0.34, 0.27, 0.17], [0.13, 0.11, 0.09], tris=90)
    deux(m, "Machoire", dents("dent", [(0.09, -2.04, 0.6), (0.2, -1.85, 0.66)], [(0, -0.1, 1)] * 2, [0.24, 0.17], 0.06))
    patte_bete(m, AV, (0.68, -0.5, 1.05), (0.98, -0.6, 0.72), (0.94, -0.82, 0.36), (0.98, -0.95, 0), (0.36, 0.31, 0.3, 0.27),
               roles=("corps", "corps", "fonce", "dent"), larg=0.4, long_=0.44, haut=0.36, n=3, griffes=0.46, r_g=0.14, ouv=16, plonge=0.25)
    patte_bete(m, AR, (0.6, 1.0, 1.0), (0.95, 0.85, 0.7), (0.92, 1.05, 0.35), (0.96, 0.95, 0), (0.44, 0.33, 0.3, 0.26),
               roles=("corps", "corps", "fonce", "fonce"), larg=0.38, long_=0.46, haut=0.34, n=3, griffes=0.26, r_g=0.12, ouv=14)
    # queue massue
    s = Sculpt(k=0.15).chaine([(0, 1.4, 0.95), (0, 2.0, 0.8), (0, 2.35, 0.9)], [0.36, 0.34, 0.42])
    poser(m, "Queue1", s.mailler("corps", 60, res=30))
    ps = [dard("fonce", "creme", A((0, 2.4, 0.95)) + A(d) * 0.28, d, 0.62, 0.15) for d in ((0, 1, 0.2), (0.7, 0.8, 0.2), (-0.7, 0.8, 0.2), (0.45, 0.4, 0.9), (-0.45, 0.4, 0.9), (0, 0.8, 0.9), (0, -0.2, 1))]
    poser(m, "Queue2", fusion(*ps))


@monstre({"corps": (84, 226, 184), "fonce": (16, 92, 92), "creme": (232, 250, 214), "rouge": (246, 46, 104), "bois": (150, 98, 58), "toile": (250, 232, 192),
          "corne": (250, 178, 60), "sombre": NUIT, "bouche": BOUCHE})
def hibou_des_moulins(m):
    m.pivot("Racine", (0, 0, 0))
    m.pivot("Corps", (0, 0.05, 2.0))
    m.pivot("Tete", (0, 0, 3.1))
    # corps en tonneau : dos sapin, plastron crème en trois rangs de plumes
    s = Sculpt(k=0.3).ell((0, 0.05, 2.15), (0.98, 0.86, 1.2)).ell((0, 0.35, 1.6), (0.7, 0.75, 0.7))
    p = s.mailler("corps", 170, res=44)
    p.peindre("fonce", d_zigzag(d_non(d_ell((0, -0.75, 2.0), (1.6, 1.15, 1.9))), (0, 0, 1), 0.6, 0.07))
    p.peindre("creme", d_ell((0, -0.95, 2.0), (0.66, 0.55, 1.05)))
    poser(m, "Corps", p)
    li = [((x, -1, z), (x * 0.35, 0, -1), 0.6, 0.24) for z, xs in ((2.75, (-0.45, 0, 0.45)), (2.35, (-0.62, -0.22, 0.22, 0.62)), (1.95, (-0.45, 0, 0.45)), (1.6, (-0.25, 0.25))) for x in xs]
    poser(m, "Corps", meches("creme", p, li, leve=0.22))
    deux(m, "Corps", meches("fonce", p, [((0.95, 0.1, z), (0.1, 0.3, -1), 0.75, 0.28) for z in (2.7, 2.2)] + [((0.75, 0.6, z), (0, 0.4, -1), 0.75, 0.28) for z in (2.75, 2.2, 1.7)], leve=0.2))

    # une aile de moulin : bras de bois, toiles en pennes, deux lattes
    def voile(a, b, n, L, bas, debord=0.0):
        a, b, bas = A(a), A(b), A(bas) / np.linalg.norm(bas)
        g = (b - a) / np.linalg.norm(b - a)
        t = fusion(*[penne("toile", "corps", a + (b - a) * ((i + 0.5) / n), bas, L[0] + (L[1] - L[0]) * i / max(n - 1, 1), np.linalg.norm(b - a) / n * 0.56, 0.045, g) for i in range(n)])
        av = A((0, -0.1, 0))
        w = [lame("bois", [a - g * 0.05, (a + b) / 2, b, b + g * debord + g * 0.01], [0.13, 0.11, 0.08], [0.13, 0.11, 0.08], (0, 1, 0), cotes=4)]
        for f in (0.3, 0.58):
            w.append(lame("bois", [a + bas * L[0] * f + av - g * 0.02, b + bas * L[1] * f + av - g * 0.05, b + bas * L[1] * f + av + g * 0.05], [0.055, 0.055], [0.04, 0.04], bas))
        return fusion(t, *w)
    e, c, b = (0.8, 0.12, 2.95), (2.0, 0.2, 3.65), (3.35, 0.15, 4.55)
    m.pivot2("Aile", e)
    m.pivot2("BoutAile", c)
    paire(m, "Aile", voile(e, c, 3, (1.25, 1.55), (0.35, 0.05, -1)))
    paire(m, "BoutAile", voile(c, b, 4, (1.6, 1.3), (0.52, 0.0, -1), 0.3))
    s = Sculpt(k=0.12, sym=False).cap((0.75, 0.08, 2.95), (1.5, 0.15, 3.38), 0.36, 0.2)
    paire(m, "Aile", s.mailler("corps", 40, res=26))
    q = Sculpt(k=0.1, sym=False).cap((1.95, 0.18, 3.62), (2.5, 0.18, 3.98), 0.2, 0.12)
    paire(m, "BoutAile", q.mailler("corps", 26, res=22))
    # paire basse : la queue fait les deux autres ailes du moulin
    deux(m, "Corps", voile((0.35, 0.75, 1.55), (1.65, 1.0, 0.85), 3, (0.62, 0.8), (-0.3, 0.1, -1), 0.2))
    # tête énorme : disques faciaux, arcades, bec ouvert
    s = Sculpt(k=0.25).ell((0, -0.1, 3.75), (1.08, 0.84, 0.82)).ell((0.42, -0.6, 3.78), (0.5, 0.32, 0.48))
    s.cap((0.08, -0.98, 3.98), (0.86, -0.7, 4.3), 0.12, 0.17, k=0.08)
    p = s.mailler("corps", 230, res=54)
    p.peindre("fonce", d_plan((0, 0.12, 3.8), (0, -1, 0.15)))
    p.peindre("creme", d_sym(d_ell((0.42, -0.95, 3.72), (0.52, 0.5, 0.5))))
    poser(m, "Tete", p)
    deux(m, "Tete", oeil(p, (0.42, -0.95, 3.82), (0.28, -1, 0.02), 0.39, forme="colere", angle=6, iris="rouge", reflet="creme", hauteur=1.25, taille_pupille=0.56))
    # collerette du visage
    li = []
    for i in range(7):
        a = -0.75 + i * 0.52
        d = (cos(a), 0, sin(a))
        li.append(((0.44 + d[0] * 0.5, -0.8, 3.72 + d[2] * 0.48), (d[0], 0.55, d[2]), 0.42, 0.16))
    deux(m, "Tete", meches("creme", p, [q for q in li if q[0][2] < 4.12 or q[0][0] > 0.75], leve=0.35))
    deux(m, "Tete", fusion(*[penne("fonce", "rouge", (x, y, 4.2), d, L, 0.19, 0.08, (0.6, 0.5, -0.4), part=0.62) for x, y, d, L in (
        (0.62, -0.35, (0.55, -0.05, 1), 1.25), (0.72, -0.1, (0.85, 0.15, 0.9), 0.95), (0.5, -0.1, (0.3, 0.25, 1), 0.9))]))
    s = Sculpt(k=0.08).chaine([(0, -0.8, 3.62), (0, -1.25, 3.55), (0, -1.45, 3.2)], [0.24, 0.18, 0.04])
    poser(m, "Tete", s.mailler("corne", 54, res=34))
    s = Sculpt(k=0.08).chaine([(0, -0.8, 3.2), (0, -1.1, 2.98), (0, -1.22, 3.02)], [0.19, 0.13, 0.04])
    poser(m, "Tete", s.mailler("corne", 40, res=30))
    s = Sculpt(k=0.05).ell((0, -0.86, 3.38), (0.2, 0.16, 0.24))
    poser(m, "Tete", fusion(s.mailler("bouche", 40, res=22), lame("bouche", [(0, -0.85, 3.25), (0, -1.1, 3.2), (0, -1.28, 3.28)], [0.09, 0.09], [0.04, 0.04], (1, 0, 0))))
    # cuisses plumeuses et serres
    m.pivot2("Serre", (0.45, 0.05, 1.15))
    s = Sculpt(k=0.1, sym=False).cap((0.45, 0.05, 1.2), (0.48, -0.02, 0.55), 0.36, 0.17)
    paire(m, "Serre", s.mailler("corps", 40, res=24))
    pat = [lame("corne", [(0.48, 0.0, 0.62), (0.48, 0.0, 0.3), (0.48, 0.0, 0.12)], [0.12, 0.12], [0.12, 0.12], (1, 0, 0), cotes=5)]
    ong = []
    for a, L in ((-0.5, 0.55), (0.0, 0.62), (0.5, 0.55), (pi, 0.4)):
        d = A((sin(a), -cos(a), 0))
        o = A((0.48, 0, 0.2))
        pat.append(lame("corne", [o, o + d * L * 0.5 + (0, 0, 0.05), o + d * L + (0, 0, -0.06), o + d * (L + 0.04) + (0, 0, -0.08)], [0.12, 0.12, 0.1], [0.12, 0.12, 0.1], (-d[1], d[0], 0), cotes=5))
        ong.append(griffe("sombre", o + d * L + (0, 0, -0.03), d, (0, 0, 1), 0.32, 0.09, 0.4))
    paire(m, "Serre", fusion(*pat))
    paire(m, "Serre", fusion(*ong))


@monstre({"corps": (240, 247, 255), "glace": (140, 206, 244), "magenta": (218, 52, 176), "prune": (110, 26, 108), "or": (255, 196, 58), "sombre": NUIT, "bouche": BOUCHE})
def paon_de_cristal(m):
    m.pivot("Racine", (0, 0, 0))
    m.pivot("Corps", (0, 0.1, 1.7))
    m.pivot("Tete", (0, -0.45, 2.05))
    s = Sculpt(k=0.3).ell((0, 0.1, 1.75), (0.62, 0.86, 0.6), rot=(-18, 0, 0)).ell((0, -0.4, 1.95), (0.5, 0.45, 0.5))
    p = s.mailler("corps", 130, res=42)
    p.peindre("glace", d_plan((0, 0, 1.55), (0, 0.3, 1)))
    p.peindre("prune", d_ell((0, 0.85, 2.0), (0.7, 0.5, 0.6)))
    poser(m, "Corps", p)
    poser(m, "Corps", meches("corps", p, [((x, -1, z), (x * 0.5, 0.1, -1), 0.46, 0.2) for z, xs in ((2.2, (-0.3, 0, 0.3)), (1.9, (-0.4, -0.13, 0.13, 0.4)), (1.6, (-0.25, 0, 0.25))) for x in xs], leve=0.22))
    # roue : grand rang de lames de glace, petit rang magenta, ocelles sertis d'or
    o = A((0, 0.78, 2.0))
    def lameroue(a, L, W, r1, r2, recul, part):
        d = A((sin(a), 0.2 + recul, cos(a)))
        return penne(r1, r2, o + d * 0.15 + (0, recul, 0), d, L, W, 0.07, (cos(a), 0, -sin(a)), part)
    n = 13
    ang = [(-1 + 2 * i / (n - 1)) * 1.78 for i in range(n)]
    poser(m, "Corps", fusion(*[lameroue(a, 3.0 - 0.25 * abs(a) ** 1.5 * 0.6, 0.37, "corps" if i % 2 else "glace", "or", 0.08, 0.86) for i, a in enumerate(ang)]))
    yeux = []
    for a in ang:
        L = 3.0 - 0.15 * abs(a) ** 1.5
        d, g = A((sin(a), 0.28, cos(a))), A((cos(a), 0, -sin(a)))
        c = o + d * L * 0.74 + (0, 0.02, 0)
        for r, e, y in (("or", 0.25, -0.03), ("magenta", 0.17, -0.09)):
            q = oriente(Piece([c + d * e * 1.35, c + g * e * 0.8, c - d * e * 1.0, c - g * e * 0.8, c + (0, y - 0.07, 0), c + (0, 0.1, 0)],
                              [(0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4), (1, 0, 5), (2, 1, 5), (3, 2, 5), (0, 3, 5)], r))
            yeux.append(q)
    poser(m, "Corps", fusion(*yeux))
    poser(m, "Corps", fusion(*[lameroue((-1 + 2 * i / 9) * 1.6, 1.65, 0.27, "magenta", "corps", -0.06, 0.7) for i in range(10)]))
    # cou en S et tête hautaine
    s = Sculpt(k=0.15).chaine([(0, -0.4, 2.0), (0, -0.82, 2.5), (0, -0.78, 3.05), (0, -0.88, 3.5)], [0.42, 0.29, 0.24, 0.28]).ell((0, -0.98, 3.7), (0.52, 0.52, 0.45))
    s.cap((0.06, -1.46, 3.98), (0.5, -1.05, 4.16), 0.06, 0.1, k=0.05)
    s.raser((0.352, -1.2, 3.7), (0.7, -0.71, 0), 0.01)          # orbite plate : l'oeil ne s'enfonce pas dans l'arrondi
    p = s.mailler("magenta", 240, res=60)
    p.peindre("prune", d_ou(d_et(d_plan((0, -0.85, 3.0), (0, -1, 0)), d_plan((0, 0, 3.45), (0, 0, 1))), d_ell((0, -0.75, 4.05), (0.26, 0.5, 0.3))))
    p.peindre("corps", d_sym(d_ell((0.5, -1.25, 3.6), (0.36, 0.4, 0.3))))
    poser(m, "Tete", p)
    poser(m, "Tete", rang("corps", p, 7, 2.42, 0.5, 0.2, 0.5, ray=0.4, leve=0.4, evase=0.7, cy=-0.72, ep=0.07))
    deux(m, "Tete", oeil(p, (0.4, -1.3, 3.72), (0.7, -0.71, 0.0), 0.24, forme="colere", angle=8, iris="or", reflet="corps", fente=True))
    s = Sculpt(k=0.06).chaine([(0, -1.25, 3.68), (0, -1.7, 3.6), (0, -1.95, 3.38)], [0.19, 0.13, 0.03])
    b = s.mailler("or", 50, res=34)
    s = Sculpt(k=0.06).chaine([(0, -1.2, 3.46), (0, -1.55, 3.24), (0, -1.72, 3.2)], [0.15, 0.09, 0.03])
    poser(m, "Tete", fusion(b, s.mailler("or", 36, res=30)))
    s = Sculpt(k=0.05).ell((0, -1.3, 3.52), (0.14, 0.16, 0.16))
    poser(m, "Tete", fusion(s.mailler("bouche", 30, res=20), lame("bouche", [(0, -1.3, 3.46), (0, -1.55, 3.42), (0, -1.78, 3.46)], [0.07, 0.07], [0.035, 0.035], (1, 0, 0))))
    aig, per = [], []
    for i in range(5):
        a = (i - 2) * 0.36
        b, d = A((sin(a) * 0.12, -0.85, 4.07)), A((sin(a), 0.25, cos(a)))
        aig.append(lame("or", [b, b + d * 0.45, b + d * 0.75], [0.045, 0.045], [0.045, 0.045], (0, 1, 0), cotes=3))
        c = b + d * 0.62
        per.append(lame("corps", [c, c + d * 0.17, c + d * 0.42], [0.05, 0.13], [0.04, 0.08], (cos(a), 0, -sin(a))))
    poser(m, "Tete", fusion(*aig))
    poser(m, "Tete", fusion(*per))
    # ailes repliées en cape
    m.pivot2("Aile", (0.5, -0.2, 2.15))
    m.pivot2("BoutAile", (0.72, 0.35, 1.75))
    s = Sculpt(k=0.12, sym=False).cap((0.48, -0.25, 2.12), (0.68, 0.35, 1.8), 0.27, 0.24, ecrase=((1, 0, 0), 0.6))
    q = s.mailler("corps", 44, res=26)
    paire(m, "Aile", q)
    paire(m, "Aile", fusion(*[penne("magenta", "prune", (0.62, y, z), (0.12, 0.45, -1), L, 0.17, 0.05, (0, 1, 0.45), 0.6) for y, z, L in ((-0.2, 1.95, 0.75), (0.05, 1.9, 0.9), (0.3, 1.85, 0.95))]))
    paire(m, "BoutAile", fusion(*[penne("glace", "or", (0.66 + 0.02 * i, 0.3 + 0.13 * i, 1.8 + 0.03 * i), (0.14, 0.85 + 0.12 * i, -0.75 + 0.12 * i), 1.15 + 0.06 * i, 0.15, 0.05, (0, 0.6, 0.8), 0.75) for i in range(4)]))
    # hautes pattes d'or
    m.pivot2("Serre", (0.3, 0.1, 1.3))
    s = Sculpt(k=0.1, sym=False).cap((0.3, 0.1, 1.4), (0.32, 0.15, 0.95), 0.27, 0.15)
    paire(m, "Serre", s.mailler("corps", 36, res=22))
    pat, ong = [lame("or", [(0.32, 0.15, 1.0), (0.32, 0.18, 0.6), (0.32, 0.05, 0.15), (0.32, 0.04, 0.1)], [0.1, 0.075, 0.09], [0.1, 0.075, 0.09], (1, 0, 0), cotes=5)], []
    for a, L in ((-0.55, 0.42), (0.0, 0.5), (0.55, 0.42), (pi, 0.32)):
        d, q = A((sin(a), -cos(a), 0)), A((0.32, 0.03, 0.14))
        pat.append(lame("or", [q, q + d * L * 0.5 + (0, 0, 0.03), q + d * L + (0, 0, -0.05), q + d * (L + 0.05) + (0, 0, -0.06)], [0.08, 0.08, 0.07], [0.08, 0.08, 0.07], (-d[1], d[0], 0)))
        ong.append(griffe("sombre", q + d * L + (0, 0, -0.03), d, (0, 0, 1), 0.22, 0.06, 0.35))
    paire(m, "Serre", fusion(*pat))
    paire(m, "Serre", fusion(*ong))


@monstre({"corps": (74, 136, 248), "fonce": (30, 50, 140), "ventre": (222, 230, 255), "jaune": (252, 214, 44), "dent": IVOIRE, "sombre": NUIT, "bouche": BOUCHE})
def serpent_des_bassins(m):
    P = [(0, -1.55, 3.75), (0, -1.15, 3.1), (0, -0.85, 2.3), (0, -0.7, 1.45), (0, -0.3, 0.72), (0.05, 0.3, 0.62), (0.12, 0.72, 1.35), (0.15, 1.2, 1.95), (0.1, 1.75, 1.75),
         (0, 2.05, 1.0), (-0.05, 2.5, 0.48), (-0.12, 2.95, 0.95), (-0.12, 3.4, 1.15), (-0.05, 3.8, 0.7), (0.05, 4.2, 0.32), (0.1, 4.7, 0.5)]
    R = [0.6, 0.6, 0.64, 0.68, 0.68, 0.62, 0.6, 0.6, 0.57, 0.52, 0.46, 0.42, 0.38, 0.33, 0.25, 0.12]
    c = Corde(P, R)
    m.pivot("Racine", (0, 0, 0))
    m.pivot("Tete", P[0])
    for n, i in (("S1", 1), ("S2", 3), ("S3", 4), ("S4", 6), ("S5", 9), ("S6", 11), ("S7", 13)):
        m.pivot(n, P[i])
    c.troncon(m, "S1", 0, 3, 130, dos="fonce")
    c.troncon(m, "S2", 3, 4, 80, dos="fonce")
    c.troncon(m, "S3", 4, 6, 100)
    c.troncon(m, "S4", 6, 9, 130, ventre=None, dos="fonce")
    c.troncon(m, "S5", 9, 11, 80, ventre=None)
    c.troncon(m, "S6", 11, 13, 80, ventre=None, dos="fonce")
    c.troncon(m, "S7", 13, 15, 60, ventre=None)

    def verrues(art, liste):
        ps = []
        for u, a, r in liste:
            r *= 1.35
            p, n, t = c.en(u, a, 0.94)
            g = np.cross(t, n)
            v = [p + (t * cos(k / 5 * 2 * pi) + g * sin(k / 5 * 2 * pi)) * r - n * 0.05 for k in range(5)]
            v += [p + (t * cos(k / 5 * 2 * pi) + g * sin(k / 5 * 2 * pi)) * r * 0.6 + n * r * 0.75 for k in range(5)] + [p + n * r * 0.95, p - n * 0.15]
            tr = [q for k in range(5) for q in ((k, (k + 1) % 5, 5 + (k + 1) % 5), (k, 5 + (k + 1) % 5, 5 + k), (5 + k, 5 + (k + 1) % 5, 10), ((k + 1) % 5, k, 11))]
            ps.append(oriente(Piece(v, tr, "jaune")))
        poser(m, art, fusion(*ps))
    verrues("S1", [(1.2, 0.95, 0.17), (1.6, 0.6, 0.12), (1.3, -0.9, 0.18), (2.1, 1.05, 0.13), (2.2, -0.95, 0.15), (1.75, -0.55, 0.11)])
    verrues("S4", [(6.6, 0.95, 0.17), (7.1, 0.7, 0.12), (7.5, 1.1, 0.18), (8.2, 0.85, 0.13), (6.7, -0.95, 0.16), (7.4, -0.8, 0.14), (8.0, -1.05, 0.17)])
    verrues("S6", [(11.4, 0.9, 0.13), (12.0, 1.05, 0.11), (11.6, -0.95, 0.13)])

    def crete(art, us, L, W):
        ps = []
        for u in us:
            p, n, t = c.en(u, 0, 0.85)
            ps.append(lame("jaune", [p, p + n * L * 0.5 + t * L * 0.12, p + n * L + t * L * 0.5], [W, W * 1.05], [0.08, 0.07], t))
        poser(m, art, fusion(*ps))
    crete("S1", (0.7, 1.5, 2.3), 0.7, 0.32)
    crete("S4", (6.7, 7.3, 7.9), 0.8, 0.32)
    crete("S6", (11.7, 12.4), 0.6, 0.26)
    # nageoires pectorales : pagaies à rayons
    o = A((0.55, -0.5, 1.15))
    for d, L in (((1, 0.1, 0.75), 1.35), ((1, 0.35, 0.2), 1.5), ((0.95, 0.5, -0.35), 1.3)):
        d = A(d) / np.linalg.norm(d)
        lat = np.cross(d, (0.1, -1, 0.3))
        deux(m, "S3", lame("jaune", [o, o + d * L * 0.6, o + d * L], [0.16, 0.34], [0.06, 0.06], lat))
        deux(m, "S3", lame("fonce", [o - (0, 0.03, 0), o + d * L * 0.55 + (0, -0.06, 0.02), o + d * L * 1.07], [0.1, 0.07], [0.09, 0.07], lat))
    # queue en éventail
    q = A(P[14]) + (0.03, 0.25, 0.1)
    poser(m, "S7", fusion(*[lame("jaune", [q, q + A(d) * 0.55, q + A(d)], [0.12, 0.26], [0.07, 0.06], (0, 0.7, -0.7)) for d in ((0.05, 0.5, 1.15), (0.1, 0.95, 0.85), (0.1, 1.15, 0.3))]))
    # tête de crapaud : large, plate, gueule fendue jusqu'aux joues, yeux en boule
    s = Sculpt(k=0.3).ell((0, -1.95, 4.05), (1.02, 0.82, 0.5)).ell((0, -2.55, 3.95), (0.72, 0.5, 0.34)).ell((0, -1.45, 3.75), (0.7, 0.55, 0.6))
    s.ell((0.6, -2.15, 4.5), (0.4, 0.42, 0.4), k=0.14)
    s.cap((0.32, -2.62, 4.62), (0.92, -2.2, 4.86), 0.09, 0.14, k=0.06)
    s.ell((0, -2.6, 3.42), (0.98, 1.05, 0.36), op="-", k=0.05)
    p = s.mailler("corps", 300, res=62)
    p.peindre("fonce", d_et(d_ell((0, -1.6, 4.75), (0.36, 1.3, 0.6)), d_plan((0, 0, 4.1), (0, 0, -1))))
    p.peindre("bouche", d_ell((0, -2.6, 3.42), (1.01, 1.08, 0.39)))
    poser(m, "Tete", p)
    deux(m, "Tete", oeil(p, (0.62, -2.5, 4.5), (0.3, -1, 0.05), 0.34, forme="colere", angle=4, taille_pupille=0.55, iris="jaune", reflet="dent", hauteur=1.2, fente=True))
    deux(m, "Tete", pic("sombre", (0.16, -2.95, 4.12), (0.2, -2.88, 4.26), 0.06, 0.05, (1, 0, 0)))
    gueule_bas(m, "Tete", "corps", "bouche", None, [(0, -1.5, 3.42), (0, -2.15, 2.98), (0, -2.75, 2.78)], [0.92, 0.84, 0.52], [0.22, 0.2, 0.15], tris=150, res=46, creux=0.76)
    poser(m, "Tete", lame("bouche", [(0, -1.8, 3.35), (0, -2.4, 3.12), (0, -2.95, 3.16), (0, -3.3, 3.42), (0, -3.5, 3.4)], [0.3, 0.34, 0.26, 0.16], [0.07] * 4, (1, 0, 0), cotes=6))
    s = Sculpt(k=0.2).ell((0, -2.0, 2.88), (0.66, 0.62, 0.3))
    poser(m, "Tete", s.mailler("ventre", 50, res=26))
    deux(m, "Tete", dents("dent", [(0.2, -2.92, 3.72), (0.5, -2.75, 3.72), (0.72, -2.45, 3.72), (0.84, -2.1, 3.72)], [(0.05, 0.05, -1)] * 4, [0.26, 0.48, 0.28, 0.24], 0.09))
    deux(m, "Tete", dents("dent", [(0.16, -2.82, 2.88), (0.42, -2.66, 2.92), (0.66, -2.34, 3.02), (0.78, -2.0, 3.14)], [(0, -0.05, 1)] * 4, [0.22, 0.36, 0.26, 0.22], 0.08))
    deux(m, "Tete", fusion(*[lame("jaune", [(0.85, -1.75, 3.95), A((0.85, -1.75, 3.95)) + A(d) * 0.5, A((0.85, -1.75, 3.95)) + A(d)], [0.1, 0.22], [0.06, 0.05], np.cross(d, (0.2, -1, 0)))
                             for d in ((0.75, 0.45, 0.55), (0.9, 0.5, 0.0), (0.65, 0.4, -0.5))]))


@monstre({"corps": (246, 247, 250), "ombre": (160, 184, 224), "rouille": (186, 82, 50), "rose": (232, 170, 170), "bleu": (36, 110, 255), "lueur": (124, 220, 255), "sombre": NUIT})
def fantome_blanc(m):
    m.pivot("Racine", (0, 0, 0))
    m.pivot("Corps", (0, 0.1, 1.3))
    m.pivot("Tete", (0, 0.05, 1.9))
    m.pivot2("Bras", (0.9, 0.0, 1.95))
    # bas du drap : plis alternés, ourlet déchiré, traîne
    s = Sculpt(k=0.35).chaine([(0, 0.42, 1.95), (0, 0.1, 1.35), (0, 0.25, 0.95)], [0.5, 0.8, 0.92]).chaine([(0, 0.6, 0.85), (0, 1.35, 0.5), (0, 1.95, 0.7), (0, 2.1, 1.15)], [0.62, 0.42, 0.24, 0.06])
    p = s.mailler("corps", 210, res=50)
    p.peindre("ombre", d_ou(d_plan((0, 0, 1.0), (0, -0.15, 1)), d_plan((0, 1.2, 0), (0, -1, 0))))
    p.peindre("rose", d_et(d_plan((0, 0, 0.42), (0, -0.4, 1)), d_plan((0, 0.75, 0), (0, 1, 0))))
    poser(m, "Corps", p)
    poser(m, "Corps", rang("ombre", p, 9, 1.15, 0.85, 0.34, 0.0, leve=0.14, garde=lambda a: abs(a) < 2.6))
    poser(m, "Corps", rang("corps", p, 9, 1.55, 0.98, 0.36, 0.5, leve=0.14))
    poser(m, "Corps", anneau("rouille", (0, 0.06, 1.52), (0.14, 0.12, 1), 0.86, 0.12, n=12, cotes=5))
    poser(m, "Corps", fusion(*[lame("rouille", [(x, -0.84, 1.5), (x * 1.3, -1.0, 1.24), (x * 1.8, -0.98, 0.98 - abs(x) * 0.3)], [0.07, 0.1], [0.06, 0.07], (1, 0, 0)) for x in (0.42, 0.56)]))
    # spores : cristaux au bout de tiges, dans le dos
    tig, cri = [], []
    for b, d, L in (((0.45, 0.72, 1.7), (0.75, 0.5, 0.8), 0.85), ((-0.5, 0.72, 1.75), (-0.6, 0.6, 1.0), 1.05), ((0.05, 0.85, 1.6), (0.1, 1, 0.75), 0.95), ((0.6, 0.6, 1.3), (1, 0.75, 0.2), 0.7), ((-0.6, 0.6, 1.25), (-1, 0.7, 0.3), 0.75)):
        b, d = A(b), A(d) / np.linalg.norm(d)
        e = b + d * L + (0, 0, 0.12)
        tig.append(lame("ombre", [b, b + d * L * 0.55, e], [0.075, 0.055], [0.075, 0.055], (0, 0.3, 1)))
        u = (e - b) / np.linalg.norm(e - b)
        cri.append(lame("lueur", [e - u * 0.22, e, e + u * 0.32], [0.05, 0.16], [0.05, 0.16], (0.3, 0.2, 1), cotes=5))
    poser(m, "Corps", fusion(*tig))
    poser(m, "Corps", fusion(*cri))
    # dôme : tête énorme, orbites creuses, gueule béante
    s = Sculpt(k=0.3).ell((0, -0.05, 2.55), (1.14, 1.0, 1.0)).cap((0, 0.35, 3.2), (0, 0.95, 3.35), 0.45, 0.1)
    s.raser((0.42, -0.8, 2.84), (0.3, -1, 0.02), 0.02)
    s.cap((0.1, -1.0, 3.06), (0.75, -0.72, 3.3), 0.1, 0.15, k=0.12)
    s.ell((0, -1.05, 2.14), (0.62, 0.62, 0.42), op="-", k=0.04)
    p = s.mailler("corps", 330, res=60)
    p.peindre("ombre", d_ou(d_et(d_ell((0, 1.0, 2.7), (1.1, 0.75, 1.1)), d_plan((0, 0.3, 0), (0, -1, 0))), d_plan((0, 0, 1.82), (0, 0.3, 1))))
    p.peindre("sombre", d_ell((0, -1.05, 2.14), (0.66, 0.66, 0.455)))
    poser(m, "Tete", p)
    deux(m, "Tete", oeil(p, (0.42, -0.95, 2.84), (0.3, -1, 0.02), 0.31, forme="colere", angle=6, iris="bleu", pupille="lueur", reflet="corps", bord=1.4, hauteur=1.2, taille_pupille=0.4))
    deux(m, "Tete", decalque("rose", p, (0.78, -0.72, 2.42), (0.75, -0.7, 0), (0, 0, 1), [(-0.16, 0), (-0.05, 0.1), (0.12, 0.07), (0.15, -0.04), (0, -0.1)], 0.02, 0.02, prof=1, simple=True))
    dh = [((x, -0.86 + abs(x) * 0.35, 2.52 - abs(x) * 0.18), L) for x, L in ((-0.48, 0.24), (-0.25, 0.34), (0, 0.22), (0.25, 0.34), (0.48, 0.24))]
    db = [((x, -0.9 + abs(x) * 0.35, 1.8 + abs(x) * 0.12), L) for x, L in ((-0.36, 0.3), (-0.12, 0.2), (0.12, 0.2), (0.36, 0.3))]
    poser(m, "Tete", fusion(dents("corps", [q for q, _ in dh], [(0, -0.05, -1)] * 5, [L for _, L in dh], 0.12), dents("corps", [q for q, _ in db], [(0, -0.05, 1)] * 4, [L for _, L in db], 0.11)))
    poser(m, "Tete", lame("bleu", [(0, -0.6, 1.92), (0, -1.0, 1.95), (0.05, -1.25, 1.8), (0.02, -1.32, 1.45), (0.1, -1.55, 1.25)], [0.2, 0.24, 0.24, 0.17], [0.07] * 4, (1, 0, 0), cotes=6))
    # couronne de fer rouillé, trop grande et de travers
    o, ax = A((0.05, 0.02, 3.42)), A((0.14, -0.1, 1.0))
    ax /= np.linalg.norm(ax)
    poser(m, "Tete", anneau("rouille", o, ax, 0.62, 0.13, n=10, cotes=4))
    ptes, gem = [], []
    for i in range(6):
        a = i / 6 * 2 * pi + pi
        d = A((sin(a), cos(a), 0))
        d -= ax * (d @ ax)
        g = np.cross(ax, d)
        b = o + d * 0.62
        ptes.append(lame("rouille", [b, b + ax * 0.25 + d * 0.04, b + ax * (0.62 if i % 2 else 0.8) + d * 0.18], [0.24, 0.2], [0.07, 0.07], g))
        if d[1] < 0.35:
            c = b + d * 0.1 + ax * 0.02
            gem.append(lame("lueur", [c - ax * 0.12, c + d * 0.03, c + ax * 0.17], [0.04, 0.1], [0.04, 0.09], g))
    poser(m, "Tete", fusion(*ptes))
    poser(m, "Tete", fusion(*gem))
    # bras de drap levés, pans qui pendent, doigts crochus
    s = Sculpt(k=0.15, sym=False).chaine([(0.8, 0.0, 1.95), (1.35, -0.3, 2.1), (1.55, -0.75, 2.55)], [0.42, 0.36, 0.28])
    p = s.mailler("corps", 80, res=36)
    paire(m, "Bras", p)
    paire(m, "Bras", fusion(*[lame("ombre", [q, A(q) + (0.02, 0.08, -0.35), A(q) + (0.04, 0.16, -L)], [0.2, 0.24], [0.07, 0.06], (0.6, -0.6, 0.3)) for q, L in (((1.15, -0.15, 1.92), 0.85), ((1.38, -0.38, 2.05), 0.95), ((1.5, -0.62, 2.32), 0.75))]))
    paire(m, "Bras", main_griffue("corps", "bleu", (1.56, -0.95, 2.72), (0.0, -1, 0.35), (0, 0.35, 1), 0.36, 0.52, r=0.1, pouce=-1))


@monstre({"corps": (58, 62, 98), "acier": (104, 116, 166), "rouge": (246, 46, 42), "rose": (255, 150, 184), "bleu": (40, 150, 255), "bois": (158, 104, 62),
          "ble": (250, 204, 84), "corne": (150, 146, 158), "sombre": NUIT, "bouche": BOUCHE})
def corbeau_des_moulins(m):
    m.pivot("Racine", (0, 0, 0))
    m.pivot("Corps", (0, 0.25, 2.0))
    m.pivot("Tete", (0, -0.5, 2.65))
    s = Sculpt(k=0.35).ell((0, 0.3, 2.05), (0.78, 1.05, 0.78), rot=(-32, 0, 0)).ell((0, -0.25, 2.45), (0.72, 0.62, 0.62))
    p = s.mailler("corps", 150, res=44)
    p.peindre("acier", d_ell((0, -0.7, 1.75), (0.62, 0.95, 0.8)))
    poser(m, "Corps", p)
    poser(m, "Corps", meches("acier", p, [((x, -0.9, z), (x * 0.3, 0.25, -1), 0.6, 0.23) for z, xs in ((2.2, (-0.25, 0.25)), (1.95, (-0.45, 0, 0.45)), (1.65, (-0.25, 0.25))) for x in xs], leve=0.2))
    poser(m, "Corps", fusion(*[penne("corps", "bleu", (x, 1.0, 1.55), (x * 0.8, 1, -0.42 - abs(x) * 0.3), 1.6 - abs(x) * 0.5, 0.24, 0.06, (1, 0, 0), 0.72) for x in (-0.32, -0.12, 0.12, 0.32)]))
    # collerette ébouriffée : deux rangs, puis l'engrenage volé
    o, ax = A((0, -0.55, 2.62)), A((0, -1, 0.42))
    ax /= np.linalg.norm(ax)
    ht = np.cross((1, 0, 0), ax)
    def rayon(a):
        return A((1, 0, 0)) * sin(a) + ht * cos(a) * (1 if ht[2] > 0 else -1)
    for role, n, dec, L, W, av in (("rose", 11, 0.5, 0.92, 0.25, -0.1), ("rouge", 11, 0.0, 0.8, 0.26, 0.12)):
        ps = []
        for i in range(n):
            a = (i + dec) / n * 2 * pi
            r = rayon(a)
            b = o + r * 0.42 + ax * av
            ps.append(lame(role, [b, b + r * L * 0.5 + ax * 0.1, b + r * L * (1.1 if i % 2 else 0.9) + ax * 0.02], [W * 0.75, W], [0.08, 0.08], np.cross(ax, r)))
        poser(m, "Corps", fusion(*ps))
    e = o + ax * 0.26
    v, t = [], []
    for i in range(9):
        r = rayon(i / 9 * 2 * pi)
        g, c, n0 = np.cross(ax, r), e + r * 0.72, len(v)
        for x in (-1, 1):
            for y in (-1, 1):
                for w in (-1, 1):
                    v.append(c + g * x * (0.13 - 0.02 * y) + r * y * 0.13 + ax * w * 0.09)
        for f in ((0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)):
            t += [(n0 + f[0], n0 + f[1], n0 + f[2]), (n0 + f[0], n0 + f[2], n0 + f[3])]
    poser(m, "Corps", fusion(oriente(Piece(v, t, "bois")), anneau("bois", e, ax, 0.56, 0.13, n=12, cotes=4)))
    ep = []
    for d in ((0.75, -0.35, 1.0), (1.0, -0.3, 0.62)):
        d = A(d) / np.linalg.norm(d)
        b = e + (0.42, 0.05, 0.2)
        ep.append(lame("ble", [b, b + d * 0.55, b + d * 0.95], [0.035, 0.035], [0.035, 0.035], (0, 1, 0), cotes=3))
        lat = np.cross(d, (0, 1, 0))
        for k in range(3):
            q = b + d * (0.5 + 0.17 * k)
            for sg in (-1, 1):
                ep.append(lame("ble", [q, q + d * 0.13 + lat * sg * 0.1, q + d * 0.34 + lat * sg * 0.12], [0.05, 0.075], [0.05, 0.06], lat))
    poser(m, "Corps", fusion(*ep))
    # cou tendu, crâne plat, bec immense ouvert
    s = Sculpt(k=0.25).cap((0, -0.45, 2.65), (0, -1.15, 2.95), 0.44, 0.4).ell((0, -1.45, 3.08), (0.6, 0.62, 0.52))
    s.raser((0.42, -1.75, 3.1), (0.75, -0.66, 0.0), 0.02).cap((0.06, -2.02, 3.34), (0.6, -1.4, 3.6), 0.1, 0.13, k=0.05)
    p = s.mailler("corps", 210, res=52)
    p.peindre("acier", d_plan((0, 0, 2.82), (0, 0.3, 1)))
    poser(m, "Tete", p)
    deux(m, "Tete", oeil(p, (0.42, -1.76, 3.14), (0.75, -0.66, 0.0), 0.3, forme="colere", angle=8, iris="bleu", reflet="corne", fente=True))
    s = Sculpt(k=0.1).chaine([(0, -1.75, 3.2), (0, -2.5, 3.2), (0, -3.05, 2.88)], [0.33, 0.22, 0.04], ecrase=((1, 0, 0), 0.85))
    a = s.mailler("corne", 64, res=40)
    s = Sculpt(k=0.1).chaine([(0, -1.7, 2.8), (0, -2.35, 2.42), (0, -2.75, 2.32)], [0.26, 0.15, 0.04])
    poser(m, "Tete", fusion(a, s.mailler("corne", 50, res=36)))
    s = Sculpt(k=0.05).ell((0, -1.86, 2.98), (0.24, 0.24, 0.24))
    poser(m, "Tete", fusion(s.mailler("bouche", 40, res=22), lame("bouche", [(0, -1.8, 2.86), (0, -2.25, 2.72), (0, -2.6, 2.86), (0, -2.75, 2.98)], [0.13, 0.13, 0.08], [0.05] * 3, (1, 0, 0))))
    poser(m, "Tete", fusion(*[penne("rouge", "bleu", (0, y, z), d, L, 0.2, 0.09, (0, 1, -0.4), 0.72) for y, z, d, L in (
        (-1.85, 3.5, (0, 0.25, 1), 0.75), (-1.62, 3.55, (0, 0.55, 1), 1.0), (-1.38, 3.52, (0, 0.85, 0.9), 1.1), (-1.15, 3.4, (0, 1.1, 0.7), 1.0))]))
    # ailes en cape : épaules hautes, longues rémiges qui pendent
    c0, c1, c2 = A((0.55, 0.1, 2.65)), A((1.55, 0.3, 3.5)), A((2.65, 0.2, 3.0))
    m.pivot2("Aile", c0)
    m.pivot2("BoutAile", c1)
    s = Sculpt(k=0.12, sym=False).cap(c0, c1, 0.42, 0.24, ecrase=((0, 1, 0), 0.7))
    paire(m, "Aile", s.mailler("corps", 44, res=28))
    paire(m, "Aile", fusion(*[penne("acier" if i % 2 else "corps", "corps" if i % 2 else "acier", lerp(c0, c1, 0.25 + 0.24 * i) + (0, 0.06 + 0.03 * (i % 2), 0), (0.12 + 0.05 * i, 0.12, -1), 1.5 + 0.22 * i, 0.27, 0.05, (1, 0, 0.3), 0.78) for i in range(4)]))
    s = Sculpt(k=0.12, sym=False).cap(c1, c2, 0.25, 0.12, ecrase=((0, 1, 0), 0.7))
    paire(m, "BoutAile", s.mailler("corps", 36, res=26))
    paire(m, "BoutAile", fusion(*[penne("corps" if i % 2 else "acier", "bleu", lerp(c1, c2, 0.12 + 0.21 * i) + (0, 0.05 + 0.03 * (i % 2), 0), (0.2 + 0.17 * i, 0.05, -1), 2.15 - 0.16 * i, 0.26, 0.05, (1, 0, 0.2 + 0.17 * i), 0.78) for i in range(5)]))
    paire(m, "BoutAile", griffe("acier", c1 + (0.0, -0.1, 0.1), (0.1, -0.35, 1), (0, 1, 0), 0.5, 0.11, 0.3))
    # cuisses et serres
    m.pivot2("Serre", (0.42, 0.25, 1.35))
    s = Sculpt(k=0.1, sym=False).cap((0.42, 0.25, 1.45), (0.46, 0.2, 0.8), 0.34, 0.18)
    paire(m, "Serre", s.mailler("corps", 36, res=22))
    pat, ong = [lame("corne", [(0.46, 0.2, 0.9), (0.46, 0.22, 0.5), (0.46, 0.1, 0.16), (0.46, 0.09, 0.12)], [0.12, 0.1, 0.12], [0.12, 0.1, 0.12], (1, 0, 0), cotes=5)], []
    for an, L in ((-0.5, 0.55), (0.0, 0.62), (0.5, 0.55), (pi, 0.4)):
        d, q = A((sin(an), -cos(an), 0)), A((0.46, 0.08, 0.17))
        pat.append(lame("corne", [q, q + d * L * 0.5 + (0, 0, 0.04), q + d * L + (0, 0, -0.06), q + d * (L + 0.04) + (0, 0, -0.07)], [0.11, 0.11, 0.09], [0.11, 0.11, 0.09], (-d[1], d[0], 0)))
        ong.append(griffe("sombre", q + d * L + (0, 0, -0.03), d, (0, 0, 1), 0.32, 0.08, 0.4))
    paire(m, "Serre", fusion(*pat))
    paire(m, "Serre", fusion(*ong))


@monstre({"corps": (52, 118, 240), "fonce": (26, 46, 136), "pale": (172, 224, 248), "orange": ((255, 156, 34), "Neon"), "sel": (246, 248, 250), "fer": (112, 108, 128), "sombre": NUIT})
def feu_follet_de_sel(m):
    m.pivot("Racine", (0, 0, 0))
    m.pivot("Corps", (0, 0, 1.0))
    m.pivot("Tete", (0, 0.05, 1.85))
    m.pivot2("Bras", (0.85, 0.0, 2.0))
    # bloc de sel : cristaux en gerbe
    cr = []
    for i in range(11):
        a = i / 11 * 2 * pi + 0.2
        d = A((sin(a), -cos(a), 0.55 + 0.75 * (i % 3 == 1) - 0.25 * (i % 3 == 2)))
        d /= np.linalg.norm(d)
        L = (1.45, 1.5, 1.05)[i % 3]
        b = A((0, 0, 0.42)) + d * 0.12
        cr.append(lame("sel", [b, b + d * L * 0.68, b + d * L], [0.24, 0.25], [0.24, 0.25], (cos(a), sin(a), 0), cotes=5))
    s = Sculpt(k=0.1).ell((0, 0, 0.34), (0.62, 0.62, 0.34))
    poser(m, "Corps", fusion(s.mailler("sel", 44, res=22), *cr))
    # bas de la flamme : langues sombres puis vives qui montent du bloc
    s = Sculpt(k=0.3).chaine([(0, 0, 0.75), (0, 0.05, 1.35), (0, 0.3, 1.75)], [0.5, 0.88, 0.7])
    p = s.mailler("corps", 110, res=36)
    p.peindre("fonce", d_zigzag(d_plan((0, 0, 1.05), (0, 0, 1)), (1, 0.7, 0), 0.7, 0.12))
    poser(m, "Corps", p)
    poser(m, "Corps", rang("pale", p, 9, 0.85, 0.8, 0.27, 0.5, dirz=1.0, leve=0.22, evase=0.5))
    poser(m, "Corps", rang("fonce", p, 9, 1.15, 1.05, 0.36, 0.0, dirz=1.0, leve=0.25, evase=0.4, garde=lambda a: abs(a) > 0.3))
    # cercles de tonneau de travers, étincelles
    for c, ax, R in (((0, 0, 1.62), (0.2, 0.12, 1), 1.09), ((0, 0, 1.2), (-0.24, 0.05, 1), 0.98)):
        ax = A(ax) / np.linalg.norm(ax)
        poser(m, "Corps", anneau("fer", c, ax, R, 0.1, n=14, cotes=4))
        et = []
        for k in range(5):
            a = k / 5 * 2 * pi + R * 3
            d = A((sin(a), cos(a), 0))
            d = d - ax * (d @ ax)
            d /= np.linalg.norm(d)
            et.append(lame("orange", [A(c) + d * R * 0.98, A(c) + d * (R + 0.13), A(c) + d * (R + 0.34)], [0.1, 0.1], [0.1, 0.1], ax))
        poser(m, "Corps", fusion(*et))
    # tête-flamme penchée, visage creusé
    s = Sculpt(k=0.3).chaine([(0, 0, 1.85), (0, -0.05, 2.5), (0, 0.05, 3.2), (0.05, 0.25, 4.0), (0.1, 0.75, 4.75), (0.0, 1.35, 5.2), (-0.1, 1.75, 5.7)], [0.92, 1.08, 0.88, 0.6, 0.4, 0.22, 0.04])
    s.sym = False
    for x in (1, -1):
        s.raser((x * 0.42, -0.82, 2.85), (x * 0.36, -1, 0.08), 0.03)
        s.cap((x * 0.08, -1.06, 3.02), (x * 0.82, -0.68, 3.42), 0.11, 0.17, k=0.08)
    for x in (1, -1):
        s.cap((0, -1.0, 2.12), (x * 0.58, -0.82, 2.4), 0.29, 0.13, k=0.02, op="-")
    p = s.mailler("corps", 330, res=62)
    p.peindre("pale", d_zigzag(d_plan((0, 0, 4.15), (0, 0.1, -1)), (1, 0.7, 0), 0.55, 0.14))
    p.peindre("orange", d_sym(d_cap((0, -1.0, 2.12), (0.58, -0.82, 2.4), 0.315, 0.155)))
    poser(m, "Tete", p)
    deux(m, "Tete", oeil(p, (0.42, -0.84, 2.84), (0.36, -1, 0.08), 0.32, forme="colere", angle=10, iris="orange", reflet="sel", bord=1.34, taille_pupille=0.36, fente=True))
    dh = [((x, -1.0 + x * x * 0.45, 2.42 + abs(x) * 0.12), L) for x, L in ((-0.46, 0.2), (-0.24, 0.3), (0, 0.2), (0.24, 0.3), (0.46, 0.2))]
    db = [((x, -1.02 + x * x * 0.45, 1.86 + abs(x) * 0.3), L) for x, L in ((-0.34, 0.24), (-0.12, 0.2), (0.12, 0.2), (0.34, 0.24))]
    poser(m, "Tete", fusion(dents("sel", [q for q, _ in dh], [(0, 0, -1)] * 5, [L for _, L in dh], 0.1), dents("sel", [q for q, _ in db], [(0, 0, 1)] * 4, [L for _, L in db], 0.1)))
    # crinière de flammes : dos sombre, flancs vifs, pointes pâles
    poser(m, "Tete", rang("fonce", p, 9, 2.6, 2.0, 0.42, 0.5, dirz=1.0, leve=0.3, evase=0.35, garde=lambda a: abs(a) > 1.15))
    ps = []
    for a, z, L in ((1.2, 2.9, 1.25), (-1.2, 2.9, 1.25), (1.9, 3.1, 1.35), (-1.9, 3.1, 1.35), (2.7, 3.3, 1.35), (-2.7, 3.3, 1.35), (0.5, 3.65, 0.95), (-0.5, 3.65, 0.95)):
        q, n, _, _ = p.bvh().find_nearest((sin(a) * 1.1, -cos(a) * 1.1, z))
        q, n = A(q), A(n)
        d = A((sin(a) * 0.45, -cos(a) * 0.3 + 0.25, 1))
        d /= np.linalg.norm(d)
        b, g = q - n * 0.14, np.cross(n, d)
        fl = lame("corps", [b, b + d * L * 0.4 + n * 0.12, b + d * L * 0.85 + n * 0.34, b + d * L * 1.35 + n * 0.12], [0.3, 0.36, 0.22], [0.15, 0.16, 0.12], g)
        fl.roles = ["pale" if 12 in x or sum(i >= 8 for i in x) >= 1 else "corps" for x in fl.t]
        ps.append(fl)
    poser(m, "Tete", fusion(*ps))
    # bras de feu, coude en flammèche, griffes orange
    s = Sculpt(k=0.15, sym=False).chaine([(0.8, 0.0, 2.0), (1.45, -0.2, 1.75), (1.85, -0.75, 2.0)], [0.36, 0.33, 0.22])
    p = s.mailler("corps", 76, res=36)
    p.peindre("fonce", d_plan((1.0, 0, 0), (1, 0.2, 0)))
    paire(m, "Bras", p)
    paire(m, "Bras", fusion(*[lame("pale", [b, A(b) + A(d) * 0.4, A(b) + A(d)], [0.15, 0.19], [0.11, 0.12], (0.3, 1, 0)) for b, d in (((1.4, -0.12, 1.8), (0.45, 0.4, 0.75)), ((1.15, -0.02, 1.9), (0.25, 0.35, 0.7)), ((1.65, -0.4, 1.88), (0.5, 0.25, 0.65)))]))
    paire(m, "Bras", main_griffue("corps", "orange", (1.88, -0.95, 2.12), (0.05, -1, 0.35), (0, 0.35, 1), 0.36, 0.58, r=0.1, pouce=-1))


@monstre({"corps": (164, 98, 58), "fonce": (76, 46, 38), "fer": (150, 160, 178), "creme": (238, 214, 172), "mousse": (142, 178, 58), "braise": (255, 128, 32),
          "dent": IVOIRE, "sombre": NUIT, "bouche": BOUCHE})
def sanglier_cuirasse(m):
    pivots_quadrupede(m, (0, 1.0, 1.6), (0, -0.4, 1.9), (0, -1.1, 1.9), (0, -1.4, 1.85), (0, -1.95, 1.2), (0, 1.75, 1.8), (0, 2.1, 1.7))
    # masse en coin : garrot énorme, croupe basse
    s = Sculpt(k=0.5).ell((0, -0.45, 2.05), (1.12, 1.05, 1.15)).ell((0, 0.95, 1.6), (0.84, 0.88, 0.82)).cap((0, -1.0, 1.9), (0, -1.5, 1.8), 0.85, 0.68)
    p = s.mailler("corps", 230, res=54)
    p.peindre("creme", d_ell((0, 0.1, 0.72), (0.95, 1.9, 0.5)))
    p.peindre("fonce", d_zigzag(d_non(d_ell((0, 0.5, 0.7), (3, 2.9, 2.0))), (0, 1, 0), 0.6, 0.08))
    poser(m, "Colonne", p)
    # plaques de fer en écailles : trois rangs par flanc, du garrot vers le bas
    li = []
    for x, z, L, ys in ((0.55, 2.95, 0.95, (-0.75, -0.2, 0.35)), (0.95, 2.45, 0.95, (-0.95, -0.42, 0.12)), (0.75, 2.1, 0.8, (0.85, 1.35))):
        for y in ys:
            li.append(((x, y, z), (1, 0.18, -0.75), L, 0.36))
    pl = meches("fer", p, li, leve=0.22, ep=0.18, ventre=0.55)
    deux(m, "Colonne", pl)
    deux(m, "Colonne", fusion(*[meche("mousse", p, c, (0.9, 0.3, -0.4), L, W, ep=0.17, leve=0.05) for c, L, W in (((0.4, 0.15, 3.0), 0.5, 0.24), ((0.55, -0.95, 2.9), 0.42, 0.2), ((0.6, 1.1, 2.3), 0.5, 0.22))]))
    # crinière de soies : crête serrée
    poser(m, "Colonne", fusion(*[lame("fonce", [b, A(b) + A((x * 0.2, 0.18, 0.32)) * k, A(b) + A((x * 0.5, 0.75, 0.62)) * k], [0.17, 0.2], [0.1, 0.11], (0, 1, -0.4)) for b, x, k in (
        ((0, -1.35, 2.35), 0, 1.0), ((0.1, -1.0, 2.75), 0.5, 1.2), ((-0.1, -0.8, 2.9), -0.5, 1.25), ((0.08, -0.45, 3.05), 0.5, 1.3), ((-0.08, -0.15, 3.05), -0.5, 1.25),
        ((0.06, 0.25, 2.9), 0.4, 1.1), ((-0.05, 0.65, 2.55), -0.4, 0.95), ((0, 1.05, 2.3), 0, 0.8))]))
    # flèches brisées
    for b, d, L in (((-0.55, 0.05, 2.75), (-0.5, 0.75, 1.0), 1.05), ((-0.8, 0.45, 2.3), (-0.9, 0.7, 0.75), 0.8)):
        b, d = A(b), A(d) / np.linalg.norm(d)
        poser(m, "Colonne", lame("creme", [b, b + d * L, b + d * (L + 0.1)], [0.05, 0.05], [0.05, 0.05], (1, 0, 0)))
        poser(m, "Colonne", fusion(*[lame("mousse", [b + d * (L - 0.38), b + d * (L - 0.16) + A(q) * 0.14, b + d * (L + 0.12) + A(q) * 0.16], [0.05, 0.1], [0.025, 0.025], q) for q in ((1, 0, 0), (-0.4, 0.8, -0.5))]))
    # tête en coin, groin plat
    s = Sculpt(k=0.3).ell((0, -1.75, 1.85), (0.76, 0.7, 0.66))
    s.raser((0.56, -2.05, 2.0), (0.8, -0.6, 0.1), 0.02)          # avant le museau, sinon le pan de l'orbite le tranche
    s.cap((0, -2.05, 1.7), (0, -3.1, 1.58), 0.5, 0.36, k=0.15).cap((0.16, -2.42, 2.2), (0.7, -1.85, 2.46), 0.13, 0.18, k=0.06)
    s.cap((0, -1.9, 1.12), (0, -3.6, 1.08), 0.3, 0.2, op="-", k=0.04)
    p = s.mailler("corps", 270, res=60)
    p.peindre("creme", d_et(d_sym(d_cap((0.3, -2.3, 1.35), (0.25, -3.2, 1.2), 0.22, 0.24)), d_plan((0, 0, 1.4), (0, 0, 1))))
    p.peindre("bouche", d_cap((0, -1.9, 1.12), (0, -3.6, 1.08), 0.325, 0.225))
    poser(m, "Tete", p)
    s = Sculpt(k=0.05).ell((0, -3.4, 1.64), (0.44, 0.17, 0.36)).raser((0, -3.5, 1.64), (0, -1, 0.15), 0.01)
    g = s.mailler("creme", 60, res=30)
    poser(m, "Tete", g)
    deux(m, "Tete", decalque("sombre", g, (0.17, -3.5, 1.66), (0, -1, 0.15), (0, 0, 1), [(-0.08, 0.02), (0.0, 0.15), (0.1, 0.05), (0.07, -0.11), (-0.04, -0.11)], 0.02, 0.01, prof=1, simple=True))
    deux(m, "Tete", oeil(p, (0.56, -2.08, 1.98), (0.8, -0.6, 0.1), 0.29, forme="colere", angle=6, iris="braise", reflet="dent"))
    # chanfrein de fer et rivets
    poser(m, "Tete", lame("fer", [(0, -1.35, 2.42), (0, -1.95, 2.48), (0, -2.5, 2.24), (0, -3.05, 1.98)], [0.34, 0.4, 0.27], [0.12, 0.13, 0.11], (1, 0, 0)))
    deux(m, "Tete", fusion(*[lame("dent", [(x, y, z - 0.08), (x, y - 0.02, z + 0.04), (x, y - 0.03, z + 0.08)], [0.055, 0.05], [0.055, 0.05], (1, 0, 0)) for x, y, z in ((0.2, -1.95, 2.52), (0.13, -2.45, 2.32))]))
    deux(m, "Tete", fusion(lame("fonce", [(0.5, -1.4, 2.3), (0.82, -1.35, 2.62), (1.05, -1.4, 3.05)], [0.22, 0.28], [0.1, 0.1], (0.6, 1, -0.3)), lame("creme", [(0.56, -1.5, 2.36), (0.82, -1.47, 2.62), (0.99, -1.5, 2.9)], [0.12, 0.16], [0.06, 0.06], (0.6, 1, -0.3))))
    deux(m, "Tete", meches("fonce", p, [((0.7, -1.7, 1.7), (0.5, 0.9, -0.3), 0.6, 0.22), ((0.62, -1.75, 1.4), (0.4, 0.8, -0.7), 0.6, 0.22), ((0.72, -1.55, 2.0), (0.5, 0.9, 0.1), 0.55, 0.2)], leve=0.25))
    deux(m, "Tete", lame("dent", [(0.26, -2.8, 1.4), (0.5, -2.95, 1.32), (0.66, -3.05, 1.55), (0.6, -3.08, 1.95)], [0.11, 0.12, 0.09], [0.11, 0.12, 0.09], (0, 1, 0), cotes=5))
    # mâchoire, grandes défenses
    gueule_bas(m, "Machoire", "corps", "bouche", "bouche", [(0, -1.95, 1.12), (0, -2.55, 0.82), (0, -3.0, 0.7)], [0.46, 0.38, 0.28], [0.17, 0.14, 0.11], tris=90)
    deux(m, "Machoire", lame("dent", [(0.26, -2.6, 0.82), (0.66, -2.8, 0.78), (0.98, -2.98, 1.05), (1.08, -3.0, 1.6), (0.86, -2.9, 2.2)], [0.17, 0.19, 0.17, 0.12], [0.17, 0.19, 0.17, 0.12], (0, 1, 0), cotes=5))
    deux(m, "Machoire", dents("dent", [(0.09, -2.98, 0.76), (0.22, -2.88, 0.78)], [(0, -0.2, 1)] * 2, [0.2, 0.16], 0.06))
    patte_sabot(m, AV, (0.72, -0.6, 1.5), (0.88, -0.55, 0.88), (0.86, -0.58, 0.42), (0.88, -0.62, 0), (0.52, 0.34, 0.27), ("corps", "fonce", "fonce"), ((0.78, -0.55, 1.65), (0.36, 0.55, 0.55)), (0.17, 0.3, 0.22))
    patte_sabot(m, AR, (0.58, 1.05, 1.4), (0.76, 0.85, 0.85), (0.74, 1.15, 0.42), (0.76, 1.08, 0), (0.55, 0.32, 0.24), ("corps", "fonce", "fonce"), None, (0.15, 0.27, 0.2))
    poser(m, "Queue1", fusion(lame("corps", [(0, 1.65, 1.85), (0, 2.0, 1.95), (0, 2.25, 1.65), (0, 2.3, 1.55)], [0.1, 0.08, 0.06], [0.1, 0.08, 0.06], (1, 0, 0)), lame("corps", [(0, 2.2, 1.7), (0, 2.35, 1.4), (0, 2.3, 1.05)], [0.07, 0.15], [0.07, 0.12], (1, 0, 0))))
