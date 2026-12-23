"""Bestiaire_c, lot 1. Une fonction par monstre ; descriptions dans descriptions/<id>.md."""
import numpy as np

from corps_c import AR, AV, grossir, lerp, ouvrir, pencher, main_griffue, patte_bete, pied_bete, pivots_bipede, pivots_quadrupede, poing, rang
from sculpt_c import (A, Piece, Sculpt, anneau, d_bande, d_cap, d_ell, d_et, d_non, d_ou, d_plan, d_sym, d_zigzag, decalque, dents, deux, fusion, griffe,
                      gueule_bas, lame, meche, meches, monstre, oeil, oriente, paire, pic, poser, tuyau)

IVOIRE = (246, 236, 208)
NUIT = (44, 38, 56)


@monstre({"corps": (186, 78, 222), "fonce": (104, 48, 158), "rose": (255, 176, 222), "citron": (190, 244, 56), "griffe": IVOIRE, "sombre": NUIT, "bouche": (214, 40, 74)})
def tamanoir_des_marees(m):
    pivots_quadrupede(m, (0, 0.95, 1.55), (0, -0.55, 1.6), (0, -1.0, 1.75), (0, -1.35, 1.75), (0, -1.85, 1.45), (0, 1.45, 1.75), (0, 2.5, 2.5))
    # tronc : garrot haut, taille plus fine, croupe ronde
    s = Sculpt(k=0.5).ell((0, 0.9, 1.6), (0.8, 0.85, 0.78)).ell((0, 0.15, 1.72), (0.68, 0.9, 0.62)).ell((0, -0.6, 1.78), (0.9, 0.8, 0.88))
    s.cap((0, -0.9, 1.75), (0, -1.45, 1.8), 0.62, 0.5)
    p = s.mailler("corps", 290, res=60)
    p.peindre("fonce", d_zigzag(d_non(d_ell((0, 0.2, 0.4), (3, 2.6, 1.78))), (0, 1, 0), 0.55, 0.07))
    p.peindre("rose", d_ell((0, 0.2, 0.72), (0.95, 2.0, 0.52)))
    f, lim = d_plan((0, -0.05, 1.7), (0, 1, -0.75)), d_plan((0, 0, 0.95), (0, 0, -1))
    p.bandes("fonce", f, (0,), 0.3, lim).bandes("rose", f, (0,), 0.17, lim)
    poser(m, "Colonne", p)
    poser(m, "Colonne", meches("fonce", p, [((x, y, 2.6), (x * 0.5, 1, 0.1), 0.62, 0.24) for y, xs in
                                          ((-1.1, (0,)), (-0.75, (-0.3, 0.3)), (-0.4, (0,)), (0.0, (-0.28, 0.28)), (0.4, (0,)), (0.85, (-0.28, 0.28)))
                                          for x in xs], leve=0.28))
    # tête : crâne bas qui file en trompe, arcades lourdes
    s = Sculpt(k=0.3).ell((0, -1.62, 1.82), (0.6, 0.6, 0.55))
    s.chaine([(0, -1.9, 1.84), (0, -2.6, 1.56), (0, -3.3, 1.3), (0, -3.7, 1.28)], [0.46, 0.32, 0.25, 0.27], k=0.25)
    s.cap((0.16, -2.14, 2.12), (0.56, -1.7, 2.36), 0.12, 0.17, k=0.1)
    s.cap((0, -1.7, 1.32), (0, -3.8, 0.98), 0.2, 0.14, op="-", k=0.05)
    p = s.mailler("corps", 300, res=64)
    p.peindre("fonce", d_zigzag(d_plan((0, -2.62, 0), (0, 1, 0.3)), (1, 0, 0.6), 0.3, 0.07))
    p.peindre("fonce", d_et(d_ell((0, -1.6, 2.6), (0.32, 1.1, 0.6)), d_plan((0, 0, 1.6), (0, 0, -1))))
    p.peindre("sombre", d_cap((0, -1.7, 1.3), (0, -3.8, 0.97), 0.235, 0.175))
    p.peindre("sombre", d_cap((0, -4.0, 1.42), (0, -3.95, 1.38), 0.16))
    poser(m, "Tete", p)
    deux(m, "Tete", oeil(p, (0.43, -2.08, 1.9), (0.8, -0.6, 0.2), 0.33, forme="colere", angle=2, iris="citron", fente=True))
    # joues : trois plaques de fourrure qui se recouvrent, oreilles
    deux(m, "Tete", meches("rose", p, [((0.55, -1.75, 1.45), (0.35, 0.9, -0.35), 0.62, 0.2), ((0.6, -1.6, 1.7), (0.4, 1, 0.05), 0.62, 0.2),
                                         ((0.45, -1.95, 1.3), (0.25, 0.9, -0.5), 0.5, 0.17)], leve=0.3))
    deux(m, "Tete", fusion(lame("corps", [(0.42, -1.4, 2.1), (0.66, -1.3, 2.5), (0.72, -1.05, 2.85)], [0.2, 0.25], [0.08, 0.09], (0.5, 1, 0)),
                           lame("rose", [(0.48, -1.5, 2.16), (0.69, -1.42, 2.48), (0.73, -1.18, 2.72)], [0.1, 0.15], [0.05, 0.05], (0.5, 1, 0))))
    # défenses courbées vers l'avant, petits crocs du haut
    deux(m, "Tete", lame("griffe", [(0.28, -2.2, 1.55), (0.52, -2.45, 1.22), (0.66, -2.8, 1.06), (0.66, -3.15, 1.14), (0.5, -3.5, 1.5)], [0.15, 0.18, 0.16, 0.11], [0.15, 0.18, 0.16, 0.11],
                         (1, 0, 0), cotes=6))
    deux(m, "Tete", dents("griffe", [(0.17, -3.1, 1.2), (0.17, -3.42, 1.14), (0.12, -3.7, 1.1)], [(0.1, 0, -1)] * 3, [0.18, 0.2, 0.22], 0.055))
    # mâchoire ouverte, langue citron qui pend et rebique
    gueule_bas(m, "Machoire", "rose", "bouche", "citron", [(0, -1.8, 1.32), (0, -2.55, 0.95), (0, -3.15, 0.66)], [0.3, 0.24, 0.17], [0.14, 0.12, 0.09],
               pointe_langue=(0, -3.75, 0.78))
    poser(m, "Machoire", lame("citron", [(0, -3.0, 0.84), (0, -3.6, 0.72), (0, -3.95, 0.4), (0, -4.35, 0.35)], [0.1, 0.12, 0.1], [0.05] * 3, (1, 0, 0)))
    # pattes : avant énormes à longues griffes, arrière trapues et roses
    patte_bete(m, AV, (0.72, -0.7, 1.5), (1.0, -0.62, 0.95), (0.98, -0.85, 0.45), (1.02, -0.98, 0), (0.44, 0.36, 0.35, 0.32),
               roles=("corps", "corps", "fonce", "griffe"), larg=0.46, long_=0.52, haut=0.46, n=3, griffes=0.66, r_g=0.2, ouv=14, plonge=0.26)
    patte_bete(m, AR, (0.62, 1.0, 1.4), (0.88, 0.72, 0.85), (0.86, 1.12, 0.42), (0.88, 0.98, 0), (0.54, 0.38, 0.35, 0.28),
               roles=("corps", "corps", "rose", "rose"), larg=0.38, long_=0.46, haut=0.36, n=3, griffes=0.26, r_g=0.12, ouv=10)
    # queue-vague : monte, se renverse, crête citron en plaques d'écume
    s = Sculpt(k=0.3).chaine([(0, 1.35, 1.75), (0, 2.05, 1.85), (0, 2.65, 2.35), (0, 2.8, 3.0)], [0.42, 0.62, 0.74, 0.68], ecrase=((1, 0, 0), 0.62))
    p = s.mailler("corps", 130)
    p.peindre("fonce", d_zigzag(d_non(d_ell((0, 1.2, 3.1), (3, 1.35, 1.35))), (0, 1, 1), 0.5, 0.08))
    poser(m, "Queue1", p)
    poser(m, "Queue1", meches("fonce", p, [((x, y, z), (x * 0.3, d, 1), 0.7, 0.26) for x in (-0.3, 0.3) for y, z, d in ((2.4, 1.6, 0.8), (3.0, 2.1, 0.4), (3.4, 2.7, 0.1))],
                              leve=0.2))
    s = Sculpt(k=0.3).chaine([(0, 2.8, 2.95), (0, 2.55, 3.55), (0, 2.0, 3.75), (0, 1.55, 3.5), (0, 1.4, 3.15)], [0.68, 0.58, 0.44, 0.29, 0.1],
                             ecrase=((1, 0, 0), 0.62))
    p = s.mailler("corps", 130)
    p.peindre("citron", d_zigzag(d_non(d_ell((0, 2.05, 2.95), (3, 0.78, 0.68))), (0, 1, 0.3), 0.42, 0.07))
    poser(m, "Queue2", p)
    poser(m, "Queue2", meches("citron", p, [((x, y, z), (x * 0.4, dy, dz), L, 0.26) for x in (-0.2, 0.2) for y, z, dy, dz, L in
                                           ((3.4, 3.3, 0.2, 1, 0.6), (3.1, 3.9, -0.3, 1, 0.66), (2.5, 4.3, -1, 0.5, 0.66), (1.9, 4.2, -1, 0, 0.55))], leve=0.35))
    grossir(m, ("Tete", "Machoire"), (0, -1.2, 1.75), 1.12)
    pencher(m, ("Tete", "Machoire"), (0, -1.3, 1.8), -10)
    ouvrir(m, 11)


@monstre({"corps": (190, 36, 130), "fonce": (92, 22, 84), "rose": (246, 182, 190), "sel": (54, 240, 214), "griffe": IVOIRE, "sombre": NUIT, "bouche": (222, 40, 70)})
def mangouste_salee(m):
    pivots_quadrupede(m, (0, 1.2, 1.35), (0, -0.45, 1.45), (0, -0.85, 1.75), (0, -1.35, 2.5), (0, -1.6, 2.4), (0, 1.75, 1.45), (0, 3.0, 1.9))
    # corps long, taille fine, cou dressé
    s = Sculpt(k=0.4).ell((0, 1.15, 1.35), (0.56, 0.75, 0.56)).ell((0, 0.35, 1.38), (0.42, 0.9, 0.42)).ell((0, -0.5, 1.45), (0.56, 0.65, 0.6))
    s.chaine([(0, -0.7, 1.6), (0, -1.05, 2.1), (0, -1.35, 2.6)], [0.5, 0.4, 0.38])
    p = s.mailler("corps", 270, res=64)
    p.peindre("rose", d_ou(d_cap((0, -1.75, 2.5), (0, -1.12, 1.3), 0.3, 0.42), d_cap((0, -1.0, 1.05), (0, 1.3, 0.85), 0.36, 0.3)))
    p.bandes("fonce", d_plan((0, 0, 1.4), (0, 1, -0.3)), (-0.15, 0.25, 0.65, 1.1), 0.09, d_plan((0, 0, 1.12), (0, 0, -1)), ("corps",))
    p.peindre("fonce", d_et(d_ell((0, -0.6, 2.35), (0.24, 0.75, 1.0)), d_plan((0, -0.2, 0), (0, 1, 0))), ("corps",))
    poser(m, "Colonne", p)
    # poitrail en plaques de fourrure
    poser(m, "Colonne", meches("rose", p, [((x, y, z), (x * 0.9, -0.1, -1), L, 0.21) for x, y, z, L in (
        (0.3, -1.3, 2.15, 0.6), (-0.3, -1.3, 2.15, 0.6), (0, -1.5, 1.95, 0.6), (0.36, -1.15, 1.75, 0.55), (-0.36, -1.15, 1.75, 0.55), (0, -1.3, 1.6, 0.55))],
        leve=0.3))
    # tête courte et triangulaire, arcades, gueule ouverte
    s = Sculpt(k=0.25).ell((0, -1.45, 2.8), (0.56, 0.52, 0.46)).ell((0.34, -1.6, 2.6), (0.28, 0.36, 0.26))
    s.cap((0, -1.7, 2.72), (0, -2.42, 2.56), 0.36, 0.2)
    s.cap((0.12, -2.0, 2.98), (0.5, -1.62, 3.12), 0.1, 0.13, k=0.08)
    s.cap((0, -1.7, 2.34), (0, -2.8, 2.28), 0.18, 0.16, op="-", k=0.04)
    p = s.mailler("corps", 270, res=60)
    p.peindre("rose", d_et(d_sym(d_ell((0.12, -2.35, 2.45), (0.3, 0.62, 0.2))), d_plan((0, -1.7, 0), (0, 1, 0))))
    p.peindre("fonce", d_et(d_sym(d_cap((0.0, -2.1, 2.95), (0.0, -1.0, 3.4), 0.13, 0.3)), d_plan((0, 0, 2.7), (0, 0, -1))))
    p.peindre("sombre", d_cap((0, -1.7, 2.34), (0, -2.8, 2.28), 0.2, 0.18))
    p.peindre("sombre", d_ell((0, -2.66, 2.66), (0.13, 0.16, 0.1)))
    poser(m, "Tete", p)
    deux(m, "Tete", oeil(p, (0.36, -1.93, 2.82), (0.72, -0.72, 0.15), 0.28, forme="colere", angle=6, iris="sel", fente=True))
    deux(m, "Tete", meches("rose", p, [((0.52, -1.6, 2.72), (0.7, 0.8, 0.25), 0.5, 0.17), ((0.55, -1.65, 2.52), (0.7, 0.8, -0.15), 0.52, 0.17),
                                       ((0.45, -1.75, 2.42), (0.5, 0.7, -0.6), 0.44, 0.15)], leve=0.25))
    # oreilles immenses en éventail
    lat = (1, 0.15, -0.8)
    deux(m, "Tete", fusion(
        lame("corps", [(0.36, -1.35, 2.95), (0.74, -1.3, 3.4), (1.02, -1.2, 3.75), (1.3, -1.05, 4.3)], [0.2, 0.38, 0.32], [0.09, 0.11, 0.09], lat),
        lame("rose", [(0.46, -1.44, 3.08), (0.76, -1.42, 3.42), (1.02, -1.32, 3.74), (1.24, -1.16, 4.12)], [0.1, 0.25, 0.2], [0.05, 0.06, 0.05], lat)))
    # cornes de sel : cristaux courbés vers l'arrière
    deux(m, "Tete", fusion(
        lame("sel", [(0.2, -1.62, 3.05), (0.26, -1.55, 3.45), (0.3, -1.3, 3.85), (0.3, -0.85, 4.15)], [0.13, 0.15, 0.1], [0.13, 0.15, 0.1], (1, 0, 0), cotes=5),
        lame("sel", [(0.16, -1.86, 2.98), (0.18, -1.86, 3.2), (0.19, -1.78, 3.42)], [0.08, 0.09], [0.08, 0.09], (1, 0, 0), cotes=5)))
    deux(m, "Tete", dents("griffe", [(0.13, -2.4, 2.42), (0.17, -2.16, 2.42), (0.19, -1.95, 2.42)], [(0.05, 0, -1)] * 3, [0.32, 0.17, 0.15], 0.06))
    gueule_bas(m, "Machoire", "rose", "bouche", "bouche", [(0, -1.58, 2.36), (0, -1.95, 2.08), (0, -2.24, 1.94)], [0.28, 0.22, 0.14], [0.12, 0.1, 0.08], tris=90)
    deux(m, "Machoire", dents("sel", [(0.08, -2.2, 2.0), (0.17, -2.02, 2.08)], [(0, -0.1, 1)] * 2, [0.2, 0.15], 0.055))
    poser(m, "Machoire", fusion(*[lame("sel", [(x, -2.0, 1.98), (x * 1.5, -2.12, 1.72), (x * 1.2, -2.05, 1.72 - L)], [0.08, 0.1], [0.08, 0.1], (1, 0, 0), cotes=5)
                                  for x, L in ((0, 0.6), (0.13, 0.36), (-0.13, 0.36))]))
    patte_bete(m, AV, (0.42, -0.6, 1.3), (0.62, -0.42, 0.82), (0.58, -0.72, 0.38), (0.62, -0.86, 0), (0.34, 0.25, 0.23, 0.18),
               roles=("corps", "corps", "fonce", "griffe"), larg=0.27, long_=0.38, haut=0.28, n=3, griffes=0.3, r_g=0.095, ouv=8)
    patte_bete(m, AR, (0.42, 1.15, 1.3), (0.7, 0.62, 0.85), (0.66, 1.3, 0.42), (0.7, 1.08, 0), (0.5, 0.32, 0.24, 0.17),
               roles=("corps", "corps", "fonce", "fonce"), larg=0.27, long_=0.44, haut=0.26, n=3, griffes=0.22, r_g=0.09, ouv=10)
    # queue touffue en S, annelée, pointe de sel
    s = Sculpt(k=0.2).chaine([(0, 1.65, 1.45), (0, 2.35, 1.35), (0, 3.0, 1.85)], [0.24, 0.33, 0.4])
    p = s.mailler("corps", 90)
    p.bandes("fonce", d_plan((0, 2.0, 1.4), (0, 1, 0.3)), (0, 0.45), 0.1)
    poser(m, "Queue1", p)
    s = Sculpt(k=0.2).chaine([(0, 3.0, 1.85), (0, 3.2, 2.5), (0, 2.95, 3.1), (0, 3.05, 3.5)], [0.4, 0.44, 0.34, 0.12])
    p = s.mailler("fonce", 90)
    poser(m, "Queue2", p)
    poser(m, "Queue2", meches("fonce", p, [((x, y, z), (x * 0.5, dy, 1), 0.62, 0.22) for x, y, z, dy in (
        (0.3, 3.0, 1.9, 0.3), (-0.3, 3.0, 1.9, 0.3), (0, 3.6, 2.2, 0.3), (0.4, 3.2, 2.5, 0), (-0.4, 3.2, 2.5, 0))], leve=0.3))
    poser(m, "Queue2", fusion(*[lame("sel", [(x, y, 3.2), (x * 1.6, y + dy, 3.55), (x * 2.2, y + dy * 2, 3.55 + L)], [0.13, 0.17], [0.13, 0.17], (1, 0, 0), cotes=5)
                                for x, y, dy, L in ((0, 3.02, 0.02, 0.75), (0.13, 3.1, 0.08, 0.45), (-0.13, 3.1, 0.08, 0.45), (0, 2.88, -0.1, 0.35))]))
    grossir(m, ("Tete", "Machoire"), (0, -1.2, 2.45), 1.18)
    ouvrir(m, 9)


@monstre({"corps": (72, 108, 186), "fonce": (38, 52, 108), "clair": (190, 212, 224), "ambre": (255, 176, 32), "griffe": IVOIRE, "sombre": NUIT})
def scorpion_des_falaises(m):
    m.pivot("Racine", (0, 0, 0))
    m.pivot("Corps", (0, 0, 0.9))
    m.pivot("Tete", (0, -0.85, 1.0))
    # tronc sombre sous des plaques d'ardoise bordées de calcaire
    s = Sculpt(k=0.3).ell((0, 0.35, 0.85), (0.8, 1.35, 0.42)).ell((0, -0.6, 0.9), (0.85, 0.6, 0.46))
    p = s.mailler("fonce", 110)
    p.peindre("clair", d_plan((0, 0, 0.66), (0, 0, 1)))
    poser(m, "Corps", p)
    for y, z, w, h in ((1.45, 0.98, 0.62, 0.34), (0.95, 1.06, 0.8, 0.4), (0.4, 1.12, 0.92, 0.44), (-0.15, 1.14, 0.98, 0.46), (-0.68, 1.12, 0.94, 0.46)):
        s = Sculpt(k=0.05).ell((0, y, z), (w, 0.5, h), rot=(-14, 0, 0)).raser((0, y, z - 0.16), (0, 0, -1)).cap((0, y - 0.3, z + h * 0.72), (0, y + 0.45, z + h * 0.85), 0.1, 0.13, k=0.1)
        p = s.mailler("corps", 62, res=34)
        p.peindre("clair", d_plan((0, y + 0.2, z), (0, -1, 0.15)))
        poser(m, "Corps", p)
    # queue : perles fondues, cinq anneaux, arche au-dessus de la tête
    Q = [((0, 1.85, 1.0), 0.4), ((0, 2.5, 1.35), 0.42), ((0, 2.8, 2.05), 0.43), ((0, 2.55, 2.8), 0.42), ((0, 1.9, 3.3), 0.4)]
    s = Sculpt(k=0.14).chaine([(0, 1.45, 0.95)] + [q for q, _ in Q] + [(0, 1.2, 3.5)], [0.3] * 7)
    for (q, r), ax in zip(Q, ((0, 1, 0.3), (0, 0.8, 0.8), (0, 0, 1), (0, -0.7, 0.8), (0, -1, 0.3))):
        s.box(q, (0.24, r * 1.12, r * 0.98), 0.14, axe=ax, haut=(1, 0, 0), k=0.06)
    p = s.mailler("corps", 270, res=64)
    p.peindre("fonce", d_ell((0, 1.35, 1.95), (3, 1.18, 1.05)))
    poser(m, "Corps", p)
    # une plaque d'épine par anneau, bulbe et dard d'ambre
    dehors = [((0, 2.15, 1.55), (0, 0.55, 1)), ((0, 2.9, 1.5), (0, 1, 0.25)), ((0, 3.2, 2.2), (0, 1, 0.8)), ((0, 2.85, 3.05), (0, 0.5, 1)), ((0, 2.0, 3.65), (0, -0.4, 1))]
    poser(m, "Corps", fusion(*[pic("clair", A(a) - A(d) * 0.18, A(a) + A(d) * 0.42, 0.24, 0.13, (1, 0, 0)) for a, d in dehors]))
    s = Sculpt(k=0.2).ell((0, 1.05, 3.5), (0.52, 0.62, 0.5)).cap((0, 0.8, 3.45), (0, 0.4, 3.3), 0.4, 0.24)
    poser(m, "Corps", s.mailler("ambre", 90))
    poser(m, "Corps", lame("griffe", [(0, 0.6, 3.4), (0, 0.1, 3.3), (0, -0.25, 2.95), (0, -0.35, 2.4)], [0.26, 0.24, 0.15], [0.26, 0.24, 0.15], (1, 0, 0), cotes=6))
    # tête : casque bas, arcades, gueule ouverte entre deux crochets
    s = Sculpt(k=0.2).ell((0, -1.3, 1.08), (0.78, 0.62, 0.52)).cap((0.1, -1.72, 1.32), (0.7, -1.3, 1.52), 0.13, 0.17, k=0.08)
    s.ell((0, -1.95, 0.74), (0.42, 0.42, 0.2), op="-", k=0.05)
    p = s.mailler("corps", 210, res=52)
    p.peindre("fonce", d_plan((0, -1.3, 0.86), (0, -0.25, 1)))
    p.peindre("sombre", d_ell((0, -1.95, 0.74), (0.46, 0.46, 0.24)))
    poser(m, "Tete", p)
    deux(m, "Tete", oeil(p, (0.36, -1.75, 1.14), (0.42, -0.9, 0.12), 0.27, forme="colere", angle=6, iris="ambre"))
    s = Sculpt(k=0.1).ell((0, -1.5, 0.52), (0.5, 0.42, 0.16))
    poser(m, "Tete", s.mailler("clair", 40, res=30))
    poser(m, "Tete", dents("griffe", [(-0.24, -1.8, 0.6), (0, -1.88, 0.6), (0.24, -1.8, 0.6)], [(0, 0, 1)] * 3, [0.2, 0.16, 0.2], 0.07))
    deux(m, "Tete", lame("griffe", [(0.34, -1.6, 0.92), (0.42, -1.98, 0.86), (0.34, -2.25, 0.62), (0.12, -2.3, 0.34)], [0.13, 0.14, 0.1], [0.13, 0.14, 0.1], (1, 0, 0), cotes=5))
    # couronne d'ambre en éventail
    poser(m, "Tete", fusion(*[pic("ambre", (x * 0.8, -1.12 + abs(x) * 0.3, 1.45), (x * 1.75, -0.98 + abs(x) * 0.5, 1.62 + L), 0.15, 0.1, (1, 0, -x), ventre=0.45)
                              for x, L in ((0, 0.78), (0.3, 0.62), (-0.3, 0.62), (0.56, 0.36), (-0.56, 0.36))]))
    # pinces plus grosses que la tête
    m.pivot2("PinceBras", (0.7, -0.85, 0.9))
    m.pivot2("PinceMain", (1.65, -1.2, 1.05))
    s = Sculpt(k=0.15, sym=False).chaine([(0.7, -0.85, 0.9), (1.25, -0.8, 1.12), (1.65, -1.2, 1.05)], [0.24, 0.27, 0.24])
    paire(m, "PinceBras", s.mailler("fonce", 64, res=34))
    s = Sculpt(k=0.16, sym=False).ell((1.85, -1.85, 1.05), (0.6, 0.82, 0.5), rot=(0, 0, 6)).cap((1.65, -1.2, 1.05), (1.8, -1.6, 1.05), 0.26, 0.36)
    s.chaine([(2.18, -2.25, 1.05), (2.58, -2.9, 1.05), (2.3, -3.65, 1.0)], [0.34, 0.26, 0.07], k=0.08)
    s.chaine([(1.52, -2.25, 1.05), (1.22, -2.8, 1.08), (1.5, -3.35, 1.02)], [0.28, 0.2, 0.06], k=0.08)
    s.ell((1.9, -2.95, 1.05), (0.26, 0.55, 0.6), op="-", k=0.05)
    p = s.mailler("corps", 190, res=54)
    p.peindre("clair", d_zigzag(d_plan((1.9, -2.62, 1), (0.1, 1, 0)), (0, 0, 1), 0.5, 0.08))
    paire(m, "PinceMain", p)
    paire(m, "PinceMain", fusion(pic("clair", (2.2, -1.75, 1.35), (2.75, -1.5, 1.75), 0.2, 0.12, (0, 1, 0)), pic("clair", (1.85, -1.5, 1.45), (1.95, -1.1, 1.9), 0.18, 0.12, (1, 0, 0)),
                                 dents("clair", [(2.25, -2.85, 1.05), (2.26, -3.15, 1.04)], [(-1, -0.2, 0)] * 2, [0.22, 0.17], 0.09, lat=(0, 0, 1))))
    # six pattes en arc
    for n, y0, y1, y2 in (("P1", -0.45, -0.75, -1.1), ("P2", 0.2, 0.25, 0.2), ("P3", 0.85, 1.3, 1.75)):
        m.pivot2(n + "Cuisse", (0.72, y0, 0.85))
        m.pivot2(n + "Tarse", (1.65, y1, 1.35))
        s = Sculpt(k=0.12, sym=False).cap((0.72, y0, 0.85), (1.65, y1, 1.35), 0.24, 0.2)
        paire(m, n + "Cuisse", s.mailler("corps", 40, res=26))
        paire(m, n + "Tarse", lame("fonce", [(1.55, y1, 1.42), (1.95, (y1 + y2) / 2, 1.05), (2.15, y2 * 0.8 + y1 * 0.2, 0.5), (2.3, y2, 0)], [0.17, 0.22, 0.14], [0.17, 0.22, 0.14],
                                     (0, 1, 0), cotes=5))


@monstre({"corps": (236, 108, 88), "rose": (252, 192, 198), "fonce": (138, 40, 66), "bleu": (44, 116, 255), "lueur": (110, 214, 255),
          "ecume": (240, 248, 255), "sombre": (44, 36, 68)})
def fantome_de_l_ecume(m):
    from math import cos, pi, sin
    m.pivot("Racine", (0, 0, 0))
    m.pivot("Corps", (0, 0.1, 2.2))
    m.pivot("Tete", (0, 0, 3.4))
    m.pivot2("Bras", (0.75, 0, 3.15))
    # manteau : épaules larges, taille prise dans l'anneau, bas évasé qui file en traîne
    s = Sculpt(k=0.4).chaine([(0, 0, 3.15), (0, 0.05, 2.25), (0, 0.15, 1.35), (0, 0.55, 0.85)], [0.72, 0.6, 0.88, 0.72])
    s.cap((0.2, 0, 3.15), (0.72, 0, 3.1), 0.6, 0.42)
    s.chaine([(0, 0.7, 0.8), (0, 1.5, 0.55), (0, 2.15, 0.85), (0, 2.35, 1.45), (0, 2.0, 1.8)], [0.62, 0.42, 0.3, 0.2, 0.06])
    p = s.mailler("corps", 300, res=66)
    p.peindre("fonce", d_ell((0, 0.1, 2.25), (1.1, 1.1, 0.42)))
    p.peindre("rose", d_zigzag(d_non(d_ell((0, 0.75, 1.75), (3, 1.62, 1.0))), (1, 0.6, 0), 0.5, 0.1))
    poser(m, "Corps", p)

    def couronne(role, n, z, L, W, dec, ray=1.0, leve=0.25, dirz=-1.0, evase=0.35, sans_dos=False):
        li = []
        for i in range(n):
            a = (i + dec) / n * 2 * pi
            x, y = sin(a), -cos(a)
            if sans_dos and y > 0.6:
                continue
            li.append(((x * ray, y * ray + 0.05, z), (x * evase, y * evase, dirz), L * (1 + 0.18 * (-1) ** i), W))
        return meches(role, p, li, leve=leve, ep=0.09)
    poser(m, "Corps", couronne("ecume", 9, 1.0, 0.95, 0.27, 0.5, leve=0.1, sans_dos=True))
    poser(m, "Corps", couronne("rose", 9, 1.3, 0.95, 0.34, 0.0, leve=0.16, sans_dos=True))
    poser(m, "Corps", couronne("corps", 10, 1.75, 0.95, 0.36, 0.5, leve=0.16))
    # pèlerine : deux rangs de plaques
    poser(m, "Corps", couronne("fonce", 10, 2.95, 0.72, 0.36, 0.5, leve=0.3, evase=0.6))
    poser(m, "Corps", couronne("corps", 10, 3.3, 0.7, 0.38, 0.0, leve=0.25, evase=0.7))
    poser(m, "Corps", anneau("bleu", (0, 0.06, 2.18), (0.22, 0.1, 1), 0.76, 0.17, n=12, cotes=5))
    # traîne frangée d'écume
    poser(m, "Corps", meches("ecume", p, [((x, y, z), (x, dy, dz), 0.5, 0.17) for x, y, z, dy, dz in (
        (0.2, 1.4, 0.95, 0.6, 1), (-0.2, 1.4, 0.95, 0.6, 1), (0.2, 2.5, 0.8, 1, 0.8), (-0.2, 2.5, 0.8, 1, 0.8), (0, 2.6, 1.5, 0.2, 1))], leve=0.3))
    # capuche en crête de vague
    s = Sculpt(k=0.3).ell((0, 0.0, 3.98), (0.86, 0.84, 0.86)).chaine([(0, 0.2, 4.5), (0, 0.55, 4.95), (0, 1.1, 5.1), (0, 1.45, 4.8)], [0.52, 0.34, 0.2, 0.05])
    s.cap((0.3, -0.55, 4.62), (0, -0.72, 4.72), 0.16, 0.2, k=0.15)
    s.ell((0, -0.82, 3.86), (0.56, 0.62, 0.7), op="-", k=0.05)
    p2 = s.mailler("corps", 300, res=60)
    p2.peindre("fonce", d_et(d_ell((0, 0.9, 4.2), (0.5, 0.95, 1.4)), d_plan((0, 0.25, 0), (0, -1, 0))))
    p2.peindre("rose", d_ell((0, -0.86, 3.88), (0.75, 0.62, 0.88)))
    p2.peindre("sombre", d_ell((0, -0.82, 3.86), (0.6, 0.66, 0.74)))
    poser(m, "Tete", p2)
    crete = [((0, -0.45, 4.7), (0, -0.05, 5.35), 0.24), ((0, 0.05, 4.95), (0, 0.55, 5.55), 0.24), ((0, 0.6, 5.15), (0, 1.25, 5.5), 0.2), ((0, 1.05, 5.1), (0, 1.75, 5.15), 0.17)]
    poser(m, "Tete", fusion(*[pic("ecume", a, b, w, 0.13, (1, 0, 0), ventre=0.45) for a, b, w in crete],
                            *[pic("ecume", (x, 0.1, 4.75), (x * 2.6, 0.75, 5.2), 0.2, 0.1, (0.5, 0.2, -1), ventre=0.45) for x in (0.3, -0.3)]))
    # visage : crâne de nuit, yeux de feu, gueule ouverte et langue de lueur
    s = Sculpt(k=0.12).ell((0, -0.42, 3.95), (0.54, 0.4, 0.5)).ell((0, -0.5, 3.52), (0.4, 0.32, 0.3)).cap((0.08, -0.78, 4.16), (0.46, -0.64, 4.36), 0.08, 0.1, k=0.06)
    s.ell((0, -0.95, 3.52), (0.3, 0.36, 0.19), op="-", k=0.03)
    p3 = s.mailler("sombre", 150, res=46)
    p3.peindre("fonce", d_ell((0, -0.95, 3.52), (0.32, 0.38, 0.21)))
    poser(m, "Tete", p3)
    deux(m, "Tete", oeil(p3, (0.265, -0.8, 3.92), (0.25, -1, 0.0), 0.185, forme="colere", angle=8, cerne="bleu", iris="lueur", reflet="ecume", bord=1.25, bombe=0.3))
    poser(m, "Tete", dents("ecume", [(x, -0.78 + abs(x) * 0.3, 3.7) for x in (-0.22, -0.08, 0.08, 0.22)], [(0, 0, -1)] * 4, [0.2, 0.14, 0.14, 0.2], 0.06))
    poser(m, "Tete", dents("ecume", [(x, -0.76 + abs(x) * 0.3, 3.35) for x in (-0.2, 0.2)], [(0, 0, 1)] * 2, [0.18, 0.18], 0.06))
    poser(m, "Tete", lame("lueur", [(0, -0.62, 3.45), (0, -0.92, 3.4), (0.03, -1.08, 3.1), (-0.05, -1.05, 2.75), (0.06, -1.25, 2.5)], [0.1, 0.14, 0.15, 0.12], [0.05] * 4, (1, 0, 0), cotes=6))
    # manches ouvertes, anneaux de verre, mains d'écume griffues
    s = Sculpt(k=0.2, sym=False).chaine([(0.75, 0, 3.15), (1.35, -0.25, 2.65), (1.62, -0.95, 2.72)], [0.4, 0.42, 0.52])
    s.cap((1.62, -0.95, 2.72), (1.6, -0.75, 2.05), 0.4, 0.12)
    s.ell((1.68, -1.42, 2.76), (0.42, 0.5, 0.42), op="-", k=0.03)
    pm = s.mailler("corps", 150, res=48)
    pm.peindre("rose", d_ou(d_plan((1.62, -0.98, 2.72), (0.05, 1, 0.1)), d_ell((1.6, -0.75, 1.9), (0.5, 0.5, 0.45))))
    pm.peindre("fonce", d_ell((1.68, -1.42, 2.76), (0.45, 0.52, 0.45)))
    paire(m, "Bras", pm)
    paire(m, "Bras", anneau("bleu", (1.67, -1.24, 2.78), (0.08, -1, 0.05), 0.28, 0.1, n=9, cotes=5))
    s = Sculpt(k=0.12, sym=False).cap((1.66, -0.95, 2.76), (1.7, -1.4, 2.82), 0.2, 0.17).ell((1.7, -1.62, 2.86), (0.27, 0.3, 0.17))
    doigts = [((1.52, -1.82), (1.44, -2.15), (1.46, -2.3)), ((1.68, -1.9), (1.66, -2.3), (1.67, -2.48)), ((1.85, -1.85), (1.9, -2.2), (1.9, -2.36))]
    paire(m, "Bras", s.mailler("ecume", 60, res=34))
    paire(m, "Bras", fusion(*[lame("ecume", [(a[0], a[1] + 0.12, 2.88), (a[0], a[1], 2.98), (b[0], b[1], 2.9), (c[0], c[1], 2.42)], [0.1, 0.11, 0.1], [0.09, 0.1, 0.09], (1, 0, 0), cotes=5)
                              for a, b, c in doigts], lame("ecume", [(1.5, -1.55, 2.84), (1.33, -1.72, 2.78), (1.28, -1.95, 2.48)], [0.1, 0.1], [0.09, 0.09], (1, 0, 0), cotes=5)))


@monstre({"corps": (218, 38, 40), "fonce": (116, 20, 44), "sable": (244, 206, 150), "peau": (204, 142, 98), "verre": (40, 240, 232),
          "bois": (112, 72, 50), "dent": IVOIRE, "sombre": NUIT})
def sorciere_des_dunes(m):
    from math import cos, pi, sin
    pivots_bipede(m, (0, 0.05, 1.75), (0, 0.05, 2.1), (0, -0.05, 2.9), (0, -0.2, 3.1), (0.55, 0.05, 2.65), (1.0, -0.05, 2.15), (1.06, -0.75, 2.2),
                  (0.3, 0, 1.6), (0.32, -0.05, 0.85), (0.34, 0, 0.25))
    # robe en cloche : tablier de sable, deux rangs de pans
    s = Sculpt(k=0.3).chaine([(0, 0.05, 2.0), (0, 0.08, 1.3), (0, 0.12, 0.85)], [0.46, 0.62, 0.8]).raser((0, 0, 0.55), (0, 0, -1))
    p = s.mailler("corps", 140, res=50)
    p.peindre("fonce", d_plan((0, 0, 0.75), (0, 0, 1)))
    p.peindre("sable", d_et(d_sym(d_plan((0.1, 0, 1.9), (1, 0, 0.28))), d_plan((0, 0, 0), (0, 1, 0))))
    poser(m, "Bassin", p)
    poser(m, "Bassin", rang("fonce", p, 9, 1.0, 0.72, 0.3, 0.5, leve=0.12))
    poser(m, "Bassin", rang("corps", p, 9, 1.45, 0.85, 0.32, 0.0, leve=0.15, garde=lambda a: abs(a) > 0.3))
    poser(m, "Bassin", anneau("sable", (0, 0.05, 1.98), (0, 0.1, 1), 0.48, 0.11, n=10, cotes=4))
    # buste bossu, pèlerine, cape
    s = Sculpt(k=0.35).ell((0, 0.05, 2.4), (0.56, 0.45, 0.5)).ell((0, 0.35, 2.75), (0.6, 0.46, 0.46)).cap((0.1, 0.1, 2.7), (0.55, 0.05, 2.68), 0.4, 0.3)
    p = s.mailler("corps", 130, res=44)
    poser(m, "Poitrine", p)
    poser(m, "Poitrine", rang("fonce", p, 5, 2.4, 1.35, 0.36, 0.5, leve=0.12, evase=0.45, garde=lambda a: abs(a) > 1.7))
    poser(m, "Poitrine", rang("sable", p, 9, 2.72, 0.62, 0.32, 0.5, leve=0.2, evase=0.6, garde=lambda a: abs(a) < 0.8 or abs(a) > 2.2))
    poser(m, "Poitrine", rang("corps", p, 9, 2.98, 0.6, 0.36, 0.0, leve=0.32, evase=0.7))
    # visage : menton en galoche, nez crochu, sourire trop large
    s = Sculpt(k=0.18).ell((0, -0.38, 3.62), (0.56, 0.48, 0.5)).ell((0, -0.72, 3.0), (0.3, 0.24, 0.2)).ell((0.36, -0.6, 3.46), (0.2, 0.2, 0.16))
    s.cap((0.1, -0.84, 3.86), (0.48, -0.66, 4.02), 0.08, 0.1, k=0.06)
    s.cap((0, -1.02, 3.22), (0.34, -0.84, 3.38), 0.19, 0.09, op="-", k=0.03)
    p = s.mailler("peau", 230, res=54)
    p.peindre("sombre", d_sym(d_cap((0, -1.02, 3.22), (0.34, -0.84, 3.38), 0.21, 0.11)))
    poser(m, "Tete", p)
    poser(m, "Tete", lame("peau", [(0, -0.74, 3.84), (0, -1.02, 3.72), (0, -1.24, 3.6), (0, -1.3, 3.38)], [0.08, 0.13, 0.12], [0.1, 0.13, 0.1], (1, 0, 0), cotes=5))
    deux(m, "Tete", oeil(p, (0.27, -0.8, 3.72), (0.3, -1, 0.02), 0.2, forme="colere", angle=10, iris="verre", reflet="dent", taille_pupille=0.36))
    poser(m, "Tete", dents("dent", [(-0.26, -0.84, 3.45), (-0.09, -0.93, 3.41), (0.09, -0.93, 3.41), (0.26, -0.84, 3.45)], [(0, 0, -1)] * 4, [0.15, 0.17, 0.13, 0.17], 0.07))
    poser(m, "Tete", fusion(dents("dent", [(-0.16, -0.92, 3.06), (0.17, -0.92, 3.08)], [(0, 0, 1)] * 2, [0.15, 0.17], 0.07),
                           lame("corps", [(0, -0.7, 3.12), (0, -0.95, 3.1), (0, -1.05, 3.1)], [0.12, 0.14], [0.05, 0.05], (1, 0, 0), cotes=6)))
    # capuche-dune qui retombe, bandeau de casque, couronne d'éclats
    s = Sculpt(k=0.3).ell((0, 0.0, 3.72), (0.88, 0.8, 0.82)).chaine([(0, 0.1, 4.25), (0, 0.3, 4.9), (0, 0.8, 5.35), (0, 1.4, 5.15), (0, 1.6, 4.75)], [0.6, 0.42, 0.28, 0.17, 0.05])
    s.ell((0, -0.88, 3.6), (0.6, 0.66, 0.66), op="-", k=0.05)
    p = s.mailler("corps", 270, res=62)
    p.peindre("fonce", d_et(d_ell((0, 1.1, 4.4), (0.7, 0.95, 1.1)), d_plan((0, 0.3, 0), (0, -1, 0))))
    p.peindre("sable", d_ell((0, -0.9, 3.62), (0.8, 0.66, 0.84)))
    p.peindre("fonce", d_ell((0, -0.88, 3.6), (0.64, 0.7, 0.7)))
    poser(m, "Tete", p)
    poser(m, "Tete", anneau("sable", (0, 0.12, 4.34), (0, 0.18, 1), 0.63, 0.09, n=10, cotes=4))
    ecl = []
    for i in range(7):
        a = (i - 3) * 0.62
        x, y = sin(a), -cos(a)
        L = 0.75 - 0.09 * abs(i - 3)
        b = A((x * 0.64, y * 0.64 + 0.12, 4.34 - y * 0.115))
        ecl.append(lame("verre", [b, b + A((x * 0.12, y * 0.12, L * 0.45)), b + A((x * 0.3, y * 0.3, L))], [0.09, 0.13], [0.07, 0.1], (cos(a), sin(a), 0), cotes=4))
    poser(m, "Tete", fusion(*ecl))
    # manches évasées, main du sort, poing et bâton
    s = Sculpt(k=0.15, sym=False).cap((0.55, 0.05, 2.65), (1.0, -0.05, 2.15), 0.29, 0.25)
    paire(m, "Epaule", s.mailler("corps", 50, res=28))
    s = Sculpt(k=0.15, sym=False).cap((1.0, -0.05, 2.15), (1.06, -0.62, 2.2), 0.24, 0.36).cap((1.05, -0.55, 2.1), (1.05, -0.4, 1.75), 0.26, 0.08)
    s.ell((1.07, -0.95, 2.22), (0.28, 0.3, 0.28), op="-", k=0.03)
    p = s.mailler("corps", 90, res=36)
    p.peindre("sable", d_ou(d_plan((1.06, -0.55, 2.2), (0, 1, 0.1)), d_ell((1.07, -0.95, 2.22), (0.31, 0.34, 0.31))))
    paire(m, "Coude", p)
    poser(m, "MainG", main_griffue("peau", "verre", (1.08, -0.98, 2.26), (0.05, -1, 0.35), (0, 0.35, 1), 0.27, 0.48, r=0.075, pouce=-1))
    poser(m, "MainD", fusion(poing("peau", (-1.06, -0.98, 2.22), (0, 0, 1), 0.24), tuyau("peau", [(-1.06, -0.55, 2.2), (-1.06, -0.9, 2.22)], [0.13, 0.13], cotes=5)))
    poser(m, "MainD", lame("bois", [(-1.12, -1.0, 0.05), (-1.02, -1.0, 1.2), (-1.08, -1.0, 2.4), (-0.98, -1.0, 3.5), (-1.08, -1.0, 4.1), (-1.08, -1.0, 4.2)],
                             [0.07, 0.09, 0.09, 0.1, 0.17], [0.07, 0.09, 0.09, 0.1, 0.17], (1, 0, 0), cotes=5))
    poser(m, "MainD", fusion(*[lame("bois", [(-1.08 + x * 0.1, -1.0 + y * 0.1, 4.0), (-1.08 + x * 0.42, -1.0 + y * 0.42, 4.35), (-1.08 + x * 0.36, -1 + y * 0.36, 4.75), (-1.08 + x * 0.1, -1 + y * 0.1, 5.02)],
                                     [0.08, 0.1, 0.07], [0.07, 0.08, 0.06], (-y, x, 0)) for x, y in ((1, 0), (-0.5, 0.87), (-0.5, -0.87))]))
    poser(m, "MainD", lame("verre", [(-1.08, -1, 4.12), (-1.08, -1, 4.45), (-1.08, -1, 5.3)], [0.14, 0.28], [0.14, 0.28], (1, 0, 0), cotes=6))
    # jambes : bas clairs, bottes pointues à bout relevé
    s = Sculpt(k=0.1, sym=False).cap((0.32, 0.0, 0.85), (0.34, 0.0, 0.25), 0.2, 0.17)
    paire(m, "Genou", s.mailler("sable", 34, res=24))
    s = Sculpt(k=0.1, sym=False).cap((0.34, 0, 0.42), (0.34, 0, 0.2), 0.24, 0.2).ell((0.36, -0.25, 0.17), (0.23, 0.42, 0.18)).chaine([(0.38, -0.5, 0.17), (0.4, -0.8, 0.22), (0.4, -0.88, 0.42)], [0.17, 0.1, 0.04])
    s.raser((0, 0, 0.02), (0, 0, -1))
    paire(m, "Pied", s.mailler("fonce", 74, res=38))


@monstre({"corps": (250, 84, 140), "pale": (255, 206, 236), "fonce": (142, 30, 88), "menthe": (44, 244, 180), "dent": IVOIRE, "sombre": NUIT, "bouche": (206, 30, 66)})
def cerf_du_phare(m):
    pivots_quadrupede(m, (0, 1.05, 2.35), (0, -0.5, 2.35), (0, -0.85, 2.75), (0, -1.4, 3.6), (0, -1.75, 3.45), (0, 1.6, 2.6), (0, 1.9, 2.5))
    s = Sculpt(k=0.4).ell((0, -0.55, 2.3), (0.56, 0.72, 0.7)).ell((0, 0.35, 2.4), (0.4, 0.85, 0.44)).ell((0, 1.1, 2.4), (0.52, 0.6, 0.55))
    s.chaine([(0, -0.8, 2.6), (0, -1.2, 3.15), (0, -1.45, 3.65)], [0.52, 0.37, 0.33])
    p = s.mailler("corps", 250, res=64)
    p.peindre("pale", d_ou(d_cap((0, -0.9, 1.65), (0, 1.3, 1.95), 0.36, 0.26), d_ell((0, 1.78, 2.3), (0.34, 0.3, 0.42))))
    p.peindre("fonce", d_et(d_zigzag(d_non(d_ell((0, 0.4, 1.4), (3, 2.2, 1.36))), (0, 1, 0), 0.5, 0.06), d_plan((0, -0.8, 2.6), (0, -1, 0.2))), ("corps",))
    p.bandes("fonce", d_plan((0, -1.3, 3.35), (0, -0.45, 1)), (-0.42, -0.1, 0.22), 0.09, d_plan((0, -0.7, 0), (0, 1, 0)))
    poser(m, "Colonne", p)
    for x, y in ((0.2, 0.2), (0.24, 0.62), (0.18, 1.02)):
        deux(m, "Colonne", decalque("pale", p, (x, y, 2.85), (0.45, 0, 1), (0, 1, 0), [(0, 0.13), (0.09, 0), (0, -0.13), (-0.09, 0)], 0.02, 0.02))
    # collerette en trois rangs, garrot
    rangs = [((0.3, -1.45, 3.0), 0.66, 0.22), ((-0.3, -1.45, 3.0), 0.66, 0.22), ((0, -1.6, 2.95), 0.7, 0.24), ((0.42, -1.05, 2.95), 0.66, 0.22), ((-0.42, -1.05, 2.95), 0.66, 0.22),
             ((0.24, -1.4, 2.55), 0.7, 0.25), ((-0.24, -1.4, 2.55), 0.7, 0.25), ((0.5, -1.0, 2.55), 0.62, 0.24), ((-0.5, -1.0, 2.55), 0.62, 0.24), ((0, -1.4, 2.2), 0.62, 0.25)]
    poser(m, "Colonne", meches("pale", p, [(c, (c[0] * 0.8, -0.05, -1), L, W) for c, L, W in rangs], leve=0.28))
    poser(m, "Colonne", meches("fonce", p, [((0, y, z), (0, 0.8, 0.25), 0.55, 0.2) for y, z in ((-1.05, 3.75), (-0.75, 3.3), (-0.45, 3.1))], leve=0.45))
    # tête longue de cerf, chanfrein pâle, gueule ouverte
    s = Sculpt(k=0.22).ell((0, -1.6, 3.82), (0.42, 0.44, 0.38)).cap((0, -1.85, 3.72), (0, -2.55, 3.48), 0.3, 0.2)
    s.ell((0, -2.62, 3.5), (0.21, 0.18, 0.17)).cap((0.12, -1.98, 4.02), (0.42, -1.68, 4.1), 0.08, 0.11, k=0.07)
    s.cap((0, -1.8, 3.4), (0, -2.9, 3.18), 0.16, 0.13, op="-", k=0.03)
    p = s.mailler("corps", 230, res=56)
    p.peindre("pale", d_ou(d_plan((0, -2.36, 0), (0, 1, 0)), d_et(d_sym(d_cap((0, -1.4, 4.2), (0, -2.6, 3.7), 0.05, 0.13)), d_plan((0, 0, 3.6), (0, 0, -1)))))
    p.peindre("sombre", d_cap((0, -1.8, 3.4), (0, -2.9, 3.18), 0.18, 0.15))
    p.peindre("fonce", d_ell((0, -2.85, 3.58), (0.17, 0.15, 0.1)))
    poser(m, "Tete", p)
    deux(m, "Tete", oeil(p, (0.33, -1.95, 3.84), (0.8, -0.6, 0.12), 0.27, fente=True, forme="colere", angle=4, iris="menthe", reflet="dent"))
    deux(m, "Tete", meches("pale", p, [((0.42, -1.6, 3.7), (0.6, 0.9, 0.1), 0.42, 0.15), ((0.4, -1.65, 3.55), (0.5, 0.8, -0.5), 0.42, 0.15)], leve=0.3))
    lat = (0.1, 0.35, 1)
    deux(m, "Tete", fusion(lame("corps", [(0.3, -1.45, 4.0), (0.75, -1.35, 4.2), (1.1, -1.25, 4.2), (1.5, -1.05, 4.0)], [0.13, 0.27, 0.22], [0.08, 0.09, 0.07], lat),
                           lame("pale", [(0.42, -1.52, 4.03), (0.78, -1.45, 4.17), (1.08, -1.35, 4.17), (1.36, -1.2, 4.05)], [0.06, 0.17, 0.13], [0.05, 0.05, 0.04], lat)))
    # bois en lyre à pointes allumées, lampe sur le front
    def bois(pts, r):
        a, b = A(pts[-2]), A(pts[-1])
        n = len(pts) - 1
        rr = [r * (1 - 0.45 * i / n) for i in range(n)]
        t = a + (b - a) * 0.2
        return fusion(lame("dent", pts, rr, rr, (0, 1, 0), cotes=5), lame("menthe", [t, a + (b - a) * 0.45, b + (b - a) * 0.12], [rr[-1] * 1.12, rr[-1] * 0.95], [rr[-1] * 1.12, rr[-1] * 0.95], (0, 1, 0), cotes=5))
    deux(m, "Tete", fusion(bois([(0.2, -1.5, 4.08), (0.5, -1.25, 4.5), (0.86, -1.1, 4.95), (0.86, -1.25, 5.45), (0.5, -1.5, 5.85)], 0.16),
                           bois([(0.45, -1.3, 4.45), (0.6, -1.65, 4.62), (0.58, -1.8, 5.05)], 0.12),
                           bois([(0.84, -1.12, 4.9), (1.2, -1.05, 5.05), (1.35, -1.1, 5.5)], 0.12)))
    poser(m, "Tete", lame("menthe", [(0, -1.55, 4.1), (0, -1.5, 4.5), (0, -1.45, 5.15)], [0.15, 0.2], [0.15, 0.2], (1, 0, 0), cotes=6))
    poser(m, "Tete", anneau("dent", (0, -1.54, 4.2), (0, 0.1, 1), 0.17, 0.07, n=8, cotes=4))
    deux(m, "Tete", dents("dent", [(0.08, -2.6, 3.36), (0.15, -2.35, 3.4), (0.17, -2.1, 3.44)], [(0.05, 0, -1)] * 3, [0.15, 0.22, 0.12], 0.055))
    gueule_bas(m, "Machoire", "pale", "bouche", "corps", [(0, -1.72, 3.42), (0, -2.12, 3.14), (0, -2.42, 2.98)], [0.25, 0.2, 0.15], [0.11, 0.1, 0.08], tris=90)
    deux(m, "Machoire", dents("dent", [(0.07, -2.4, 3.04), (0.15, -2.24, 3.1)], [(0, -0.1, 1)] * 2, [0.17, 0.14], 0.05))
    # hautes pattes, genoux marqués, fanons et sabots fendus
    def patte(noms, h, g, c, pied, r, muscle):
        for nom, q in zip(noms, (h, g, c)):
            m.pivot2(nom, q)
        s = Sculpt(k=0.2, sym=False).cap(h, g, r[0], r[1]).ell(*muscle)
        paire(m, noms[0], s.mailler("corps", 76, res=34))
        s = Sculpt(k=0.12, sym=False).cap(g, c, r[1] * 0.92, r[2]).ell(g, (r[1] * 1.12, r[1] * 1.12, r[1] * 1.12))
        paire(m, noms[1], s.mailler("corps", 54, res=34))
        x, y, _ = pied
        paire(m, noms[2], fusion(*[lame("pale", [A((x, y + 0.08, c[2] + 0.12)), A((x + dx * 0.19, y + 0.08 + dy * 0.19, c[2] - 0.05)), A((x + dx * 0.33, y + 0.08 + dy * 0.33, c[2] - 0.36))],
                                        [0.12, 0.17], [0.07, 0.07], (-dy, dx, 0)) for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))]))
        sab = []
        for e in (-1, 1):
            s = Sculpt(k=0.06, sym=False).box((x + e * 0.13, y - 0.05, 0.14), (0.125, 0.22, 0.17), 0.05).cap((x + e * 0.12, y - 0.24, 0.08), (x + e * 0.1, y - 0.36, 0.07), 0.11, 0.05)
            s.cap((x + e * 0.03, y + 0.05, 0.45), (x + e * 0.1, y, 0.2), 0.12, 0.13).raser((0, 0, 0.005), (0, 0, -1))
            sab.append(s.mailler("fonce", 40, res=24))
        paire(m, noms[2], fusion(*sab))
    patte(AV, (0.36, -0.6, 2.2), (0.42, -0.62, 1.3), (0.42, -0.6, 0.55), (0.42, -0.66, 0), (0.33, 0.19, 0.14), ((0.4, -0.58, 2.1), (0.24, 0.36, 0.45)))
    patte(AR, (0.34, 1.05, 2.3), (0.46, 0.8, 1.5), (0.44, 1.3, 0.62), (0.44, 1.18, 0), (0.42, 0.21, 0.14), ((0.38, 1.05, 2.15), (0.26, 0.46, 0.5)))
    poser(m, "Queue1", fusion(*[lame("pale", [(x * 0.4, 1.5, 2.65), (x, 1.85, 2.75), (x * 1.6, 2.15, 2.4 + abs(x))], [0.13, 0.19], [0.07, 0.08], (1, 0, 0)) for x in (-0.13, 0, 0.13)]))
    grossir(m, ("Tete", "Machoire"), (0, -1.3, 3.5), 1.22)
    ouvrir(m, 10)


@monstre({"corps": (126, 82, 208), "fonce": (58, 36, 112), "ventre": (218, 192, 240), "citron": (188, 250, 48), "langue": (255, 92, 150),
          "dent": IVOIRE, "sombre": NUIT})
def serpent_des_marees(m):
    P = [(0, -0.6, 3.75), (0, -0.2, 3.25), (0, 0.15, 2.45), (0, 0.15, 1.6), (0.02, 0.25, 0.85), (0.55, 0.85, 0.46), (1.4, 0.55, 0.42), (1.45, -0.55, 0.38), (0.5, -1.25, 0.32),
         (-0.65, -1.2, 0.26), (-1.45, -0.75, 0.3)]
    R = [0.5, 0.52, 0.6, 0.62, 0.58, 0.5, 0.45, 0.4, 0.33, 0.25, 0.14]
    m.pivot("Racine", (0, 0, 0))
    m.pivot("Tete", P[0])
    for i, p in enumerate((P[1], P[2], P[3], P[4], P[5], P[7], P[9])):
        m.pivot("S%d" % (i + 1), p)

    def seg(art, i, j, ventre, dos=None, tris=95, anneaux=()):
        s = Sculpt(k=0.12, sym=False)
        s.chaine([A(P[n]) for n in range(i, j + 1)], [R[n] for n in range(i, j + 1)])
        p = s.mailler("corps", tris, res=40)
        def cote(d, dec, ray):  # noqa: E306
            return d_ou(*[d_cap(A(P[n]) + A(d) * R[n] * dec, A(P[n + 1]) + A(d) * R[n + 1] * dec, R[n] * ray, R[n + 1] * ray) for n in range(max(i - 1, 0), min(j + 1, 10))])
        if dos:
            p.peindre("fonce", cote(dos, 0.75, 0.72))
        p.peindre("ventre", cote(ventre, 0.8, 0.72))
        poser(m, art, p)
        return p
    av, bas = (0, -1, 0), (0, 0, -1)
    s1 = seg("S1", 1, 2, av)
    s2 = seg("S2", 2, 3, av, (0, 1, 0))
    s3 = seg("S3", 3, 4, av, (0, 1, 0))
    seg("S4", 4, 5, (0, -0.8, -0.6))
    s5 = seg("S5", 5, 7, bas, tris=130)
    s6 = seg("S6", 7, 9, bas, tris=110)
    # écailles ventrales en échelle : larges plaques qui se recouvrent
    for art, surf, zs in (("S1", s1, (3.2, 2.85)), ("S2", s2, (2.5, 2.1)), ("S3", s3, (1.7, 1.3))):
        poser(m, art, fusion(*[lame("ventre", [(0, float(np.interp(z, [0.85, 1.6, 2.45, 3.25], [0.25, 0.15, 0.15, -0.2])) - r + 0.08, z + 0.2),
                                                (0, float(np.interp(z, [0.85, 1.6, 2.45, 3.25], [0.25, 0.15, 0.15, -0.2])) - r - 0.02, z - 0.02),
                                                (0, float(np.interp(z, [0.85, 1.6, 2.45, 3.25], [0.25, 0.15, 0.15, -0.2])) - r - 0.06, z - 0.32)], [0.3, 0.42], [0.06, 0.08], (1, 0, 0))
                              for z in zs for r in (0.56,)]))
    # voile dorsale : épines membraneuses citron
    def voile(art, liste):
        poser(m, art, fusion(*[lame("citron", [A(b), A(b) + (A(t) - A(b)) * 0.4, A(t)], [w * 0.95, w], [0.07, 0.07], lat) for b, t, w, lat in liste]))
    z1 = (0, 0.2, 1)
    voile("S1", [((0, 0.1, 3.3), (0, 0.95, 3.75), 0.3, z1), ((0, 0.35, 2.85), (0, 1.3, 3.15), 0.34, z1)])
    voile("S2", [((0, 0.6, 2.35), (0, 1.55, 2.5), 0.36, z1), ((0, 0.62, 1.85), (0, 1.5, 1.85), 0.34, z1)])
    voile("S3", [((0, 0.62, 1.35), (0, 1.35, 1.25), 0.3, z1)])
    voile("S5", [((1.05, 0.75, 0.7), (1.35, 1.05, 1.3), 0.26, (1, -0.5, 0)), ((1.5, 0.15, 0.7), (1.85, 0.25, 1.25), 0.26, (0, 1, 0)), ((1.4, -0.4, 0.62), (1.75, -0.4, 1.1), 0.22, (0, 1, 0))])
    poser(m, "S6", meches("fonce", s6, [((x, y, 0.8), (-0.9, -0.1, 0.1), 0.55, 0.2) for x, y in ((1.15, -0.85), (0.75, -1.12), (0.3, -1.25), (-0.15, -1.25))], leve=0.3))
    # queue-nageoire relevée
    s = Sculpt(k=0.1, sym=False).chaine([P[9], P[10], (-1.75, -0.45, 0.6)], [0.25, 0.17, 0.08])
    poser(m, "S7", s.mailler("fonce", 40, res=30))
    poser(m, "S7", fusion(*[lame("citron", [(-1.55, -0.65, 0.38), A((-1.55, -0.65, 0.38)) + A(d) * 0.55, A((-1.55, -0.65, 0.38)) + A(d)], [0.13, 0.36], [0.06, 0.07], (0.5, 0.6, -0.6))
                            for d in ((-0.35, 0.3, 1.25), (-0.95, 0.5, 0.95), (-1.0, 0.55, 0.25))]))
    # tête large : museau de murène, arcades, gueule béante
    s = Sculpt(k=0.28).ell((0, -0.95, 4.2), (0.74, 0.66, 0.5)).cap((0, -1.3, 4.22), (0, -2.05, 4.2), 0.5, 0.33, ecrase=((0, 0, 1), 0.8))
    s.cap((0, -0.55, 3.75), (0, -0.9, 4.1), 0.5, 0.52).cap((0.2, -1.62, 4.5), (0.68, -1.0, 4.72), 0.12, 0.19, k=0.1)
    s.cap((0, -1.0, 3.72), (0, -2.6, 3.72), 0.38, 0.4, op="-", k=0.05)
    p = s.mailler("corps", 290, res=62)
    p.peindre("fonce", d_et(d_ell((0, -0.75, 4.9), (0.42, 1.35, 0.6)), d_plan((0, 0, 4.2), (0, 0, -1))))
    p.peindre("ventre", d_et(d_ell((0, -1.95, 4.0), (0.6, 0.85, 0.2)), d_plan((0, -1.35, 0), (0, 1, 0))))
    p.peindre("sombre", d_cap((0, -1.0, 3.72), (0, -2.6, 3.72), 0.41, 0.43))
    poser(m, "Tete", p)
    deux(m, "Tete", oeil(p, (0.5, -1.48, 4.36), (0.8, -0.6, 0.18), 0.27, forme="colere", angle=6, iris="citron", reflet="dent", fente=True))
    deux(m, "Tete", pic("sombre", (0.13, -2.28, 4.36), (0.16, -2.12, 4.48), 0.05, 0.05, (1, 0, 0)))
    gueule_bas(m, "Tete", "corps", "sombre", "langue", [(0, -0.75, 3.62), (0, -1.35, 3.12), (0, -1.85, 2.88)], [0.58, 0.5, 0.34], [0.2, 0.17, 0.13], tris=130,
               pointe_langue=(0, -2.25, 3.22))
    deux(m, "Tete", dents("dent", [(0.14, -2.22, 4.02), (0.33, -1.95, 4.0), (0.4, -1.6, 3.98), (0.42, -1.28, 3.98)], [(0.05, 0, -1)] * 4, [0.3, 0.62, 0.3, 0.26], 0.1))
    deux(m, "Tete", dents("dent", [(0.12, -1.92, 2.98), (0.32, -1.66, 3.06), (0.45, -1.32, 3.2)], [(0, -0.1, 1)] * 3, [0.24, 0.42, 0.24], 0.085))
    # éventails : membranes citron, rayons sombres
    o = A((0.55, -0.72, 4.18))
    ray = [A(v) for v in ((0.75, 0.35, 1.15), (1.25, 0.4, 0.5), (1.3, 0.4, -0.25), (0.85, 0.3, -0.85))]
    deux(m, "Tete", fusion(*[lame("citron", [o, o + d * 0.55, o + d], [0.16, 0.36], [0.05, 0.06], np.cross((0.2, -1, 0.1), d)) for d in ray]))
    deux(m, "Tete", fusion(*[lame("fonce", [o + (0, -0.05, 0), o + d * 0.5 + A((0, -0.07, 0)), o + d * 1.1], [0.09, 0.06], [0.07, 0.05], np.cross((0.2, -1, 0.1), d)) for d in ray]))
    poser(m, "Tete", fusion(*[lame("citron", [(0, y, z), (0, y + 0.35, z + 0.42), (0, y + 0.95, z + L)], [0.2, 0.26], [0.07, 0.07], (0, 1, -0.6)) for y, z, L in ((-1.25, 4.6, 0.75), (-0.8, 4.6, 0.85))]))


@monstre({"corps": (214, 152, 34), "fonce": (108, 66, 22), "ventre": (232, 228, 156), "bleu": (40, 116, 255), "pierre": (188, 186, 176), "sel": (244, 248, 246),
          "bouche": (214, 44, 70), "dent": IVOIRE, "sombre": NUIT})
def murene_des_bassins(m):
    from math import cos, pi, sin
    P = [A(q) for q in ((0, -1.4, 4.05), (0, -0.7, 4.38), (0, 0.15, 4.38), (0, 0.82, 3.8), (0, 1.02, 2.9), (0, 0.78, 2.0), (0, 0.3, 1.2), (0, 0.1, 0.6))]
    R = [0.62, 0.68, 0.72, 0.74, 0.74, 0.74, 0.72, 0.66]
    PLAT = ((1, 0, 0), 0.74)
    m.pivot("Racine", (0, 0, 0))
    m.pivot("Tete", P[0])
    for n, q in (("S1", P[1]), ("S2", P[2]), ("S3", P[3]), ("S4", P[4]), ("S5", P[5]), ("S6", (0, 0, 0.6)), ("S7", (0, 0.95, 0.85))):
        m.pivot(n, q)

    def tangente(i):
        t = P[min(i + 1, 7)] - P[max(i - 1, 0)]
        return t / np.linalg.norm(t)
    ext = [np.cross((-1, 0, 0), tangente(i)) for i in range(8)]       # vers l'extérieur de l'arche
    if ext[2][2] < 0:
        ext = [-e for e in ext]

    def seg(art, i, j, tris, taches):
        s = Sculpt(k=0.1).chaine(P[i:j + 1], R[i:j + 1], ecrase=PLAT)
        p = s.mailler("corps", tris, res=44)
        p.peindre("ventre", d_ou(*[d_cap(P[n] - ext[n] * R[n] * 0.85, P[n + 1] - ext[n + 1] * R[n + 1] * 0.85, R[n] * 0.62, R[n + 1] * 0.62) for n in range(max(i - 1, 0), min(j + 1, 7))]))
        poser(m, art, p)
        ds = []
        for t, h, e in taches:                                        # robe de léopard : taches irrégulières sur les flancs
            n = i + int(t)
            c = P[n] + (P[min(n + 1, 7)] - P[n]) * (t - int(t)) + ext[n] * h
            pts = [(cos(a) * e * (1.25 if k % 2 else 0.85), sin(a) * e * (0.8 if k % 3 else 1.15)) for k, a in enumerate(np.arange(6) / 6 * 2 * pi + t)]
            ds.append(decalque("fonce", p, c, (1, 0, 0), ext[n], pts, 0.025, 0.015, prof=2, simple=True))
        if ds:
            deux(m, art, fusion(*ds))

    def voile(art, ts, L):
        ps = []
        for t in ts:
            n = int(t)
            f = t - n
            c, e = P[n] + (P[min(n + 1, 7)] - P[n]) * f, ext[n] * (1 - f) + ext[min(n + 1, 7)] * f
            g = P[min(n + 1, 7)] - P[n]
            g = g / np.linalg.norm(g)
            b = c + e * 0.55
            ps.append(lame("bleu", [b, b + e * L * 0.5 + g * L * 0.1, b + e * L + g * L * 0.45], [0.34, 0.36], [0.09, 0.08], g))
        poser(m, art, fusion(*ps))
    seg("S1", 0, 2, 120, [(0.55, 0.3, 0.14), (1.0, -0.05, 0.16), (1.35, 0.36, 0.13), (1.75, 0.02, 0.15)])
    seg("S2", 2, 3, 90, [(0.35, 0.35, 0.14), (0.7, -0.05, 0.16)])
    seg("S3", 3, 4, 90, [(0.15, 0.32, 0.13), (0.5, 0.0, 0.17), (0.9, 0.36, 0.14)])
    seg("S4", 4, 5, 80, [])
    seg("S5", 5, 7, 100, [])
    voile("S1", (0.35, 0.9, 1.45), 0.78)
    voile("S2", (2.0, 2.5), 0.85)
    voile("S3", (3.05, 3.6), 0.85)
    voile("S4", (4.15, 4.7), 0.8)
    voile("S5", (5.25, 5.8), 0.7)
    # tête bombée, museau court, gueule béante
    s = Sculpt(k=0.28).ell((0, -1.75, 4.0), (0.6, 0.78, 0.66)).cap((0, -2.2, 3.92), (0, -2.95, 3.74), 0.44, 0.3)
    s.cap((0.18, -2.5, 4.24), (0.56, -1.85, 4.5), 0.12, 0.18, k=0.1)
    s.cap((0, -1.9, 3.42), (0, -3.6, 3.26), 0.4, 0.38, op="-", k=0.05)
    p = s.mailler("corps", 260, res=60)
    p.peindre("ventre", d_plan((0, -2.0, 3.72), (0, 0.12, 1)))
    p.peindre("bouche", d_cap((0, -1.9, 3.42), (0, -3.6, 3.26), 0.43, 0.41))
    poser(m, "Tete", p)
    deux(m, "Tete", fusion(*[decalque("fonce", p, c, n, (0, 0, 1), [(0.15, 0), (0.05, 0.12), (-0.11, 0.09), (-0.14, -0.06), (0.02, -0.12)], 0.025, 0.015, prof=1, simple=True)
                             for c, n in (((0.5, -1.5, 4.15), (1, 0, 0.3)), ((0.55, -1.75, 3.8), (1, 0, 0)), ((0.25, -1.75, 4.6), (0.3, 0, 1)), ((0.3, -2.75, 3.9), (1, -0.3, 0.3)))]))
    deux(m, "Tete", oeil(p, (0.46, -2.2, 4.08), (0.85, -0.55, 0.12), 0.31, forme="colere", angle=6, iris="bleu", reflet="dent", fente=True))
    deux(m, "Tete", lame("bleu", [(0.14, -2.98, 3.9), (0.2, -3.12, 4.08), (0.24, -3.14, 4.3)], [0.07, 0.08], [0.07, 0.08], (1, 0, 0)))
    gueule_bas(m, "Tete", "corps", "bouche", None, [(0, -1.7, 3.34), (0, -2.3, 2.86), (0, -2.85, 2.58)], [0.55, 0.46, 0.3], [0.2, 0.17, 0.13], tris=130, creux=0.66)
    deux(m, "Tete", dents("dent", [(0.12, -3.1, 3.56), (0.29, -2.9, 3.54), (0.36, -2.6, 3.56), (0.38, -2.28, 3.6)], [(0.05, 0.12, -1)] * 4, [0.3, 0.52, 0.3, 0.34], 0.09))
    deux(m, "Tete", dents("dent", [(0.1, -2.9, 2.68), (0.27, -2.7, 2.72), (0.38, -2.4, 2.86), (0.45, -2.08, 3.06)], [(0, -0.1, 1)] * 4, [0.24, 0.44, 0.26, 0.24], 0.08))
    # deuxième mâchoire au bout de la gorge
    s = Sculpt(k=0.1).chaine([(0, -1.75, 3.42), (0, -2.2, 3.28), (0, -2.55, 3.22)], [0.26, 0.17, 0.2]).cap((0, -2.6, 3.2), (0, -3.0, 3.16), 0.1, 0.13, op="-", k=0.02)
    q = s.mailler("bouche", 80, res=44)
    q.peindre("sombre", d_cap((0, -2.6, 3.2), (0, -3.0, 3.16), 0.12, 0.15))
    poser(m, "Tete", q)
    poser(m, "Tete", dents("dent", [(0.11, -2.68, 3.34), (-0.11, -2.68, 3.34), (0.1, -2.66, 3.08), (-0.1, -2.66, 3.08)], [(-0.2, -1, -0.5), (0.2, -1, -0.5), (-0.2, -1, 0.5), (0.2, -1, 0.5)],
                             [0.2] * 4, 0.05))
    # bassin de saunier : margelle en deux rangs de blocs, saumure, croûte de sel
    v, t = [], []
    for rg, (z, h, nb, dec) in enumerate(((0.27, 0.27, 9, 0.0), (0.8, 0.25, 9, 0.5))):
        for k in range(nb):
            if rg == 1 and k in (6,):                                  # un bloc arraché
                continue
            a = (k + dec) / nb * 2 * pi
            ru, tg = A((sin(a), -cos(a), 0)), A((cos(a), sin(a), 0))
            c, n0 = ru * (1.22 + 0.05 * ((k * 7 + rg) % 3 - 1)) + A((0, 0, z)), len(v)
            for x in (-1, 1):
                for y in (-1, 1):
                    for w in (-1, 1):
                        v.append(c + tg * x * (0.42 + 0.05 * y) + ru * y * 0.2 + A((0, 0, w * (h - 0.02 * ((k + x) % 2)))) - ru * (0.04 if w > 0 and y > 0 else 0))
            for f in ((0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)):
                t += [(n0 + f[0], n0 + f[1], n0 + f[2]), (n0 + f[0], n0 + f[2], n0 + f[3])]
    poser(m, "S6", oriente(Piece(v, t, "pierre")))
    bord = [A((sin(k / 9 * 2 * pi) * 1.12, -cos(k / 9 * 2 * pi) * 1.12, 0.86)) for k in range(9)]
    poser(m, "S6", oriente(Piece(bord + [A((0, 0, 0.93)), A((0, 0, 0.5))], [(k, (k + 1) % 9, 9) for k in range(9)] + [((k + 1) % 9, k, 10) for k in range(9)], "bleu")))
    poser(m, "S6", fusion(*[lame("sel", [(sin(a) * r, -cos(a) * r, z), (sin(a) * (r + 0.05), -cos(a) * (r + 0.05), z + L * 0.45), (sin(a) * (r + 0.16), -cos(a) * (r + 0.16), z + L)], [0.12, 0.16], [0.12, 0.16], (cos(a), sin(a), 0), cotes=5)
                            for a, r, z, L in ((0.5, 1.22, 0.95, 0.5), (0.72, 1.3, 0.92, 0.32), (-0.9, 1.22, 0.95, 0.42), (-1.15, 1.3, 0.92, 0.6), (-1.4, 1.25, 0.95, 0.3), (1.9, 1.25, 0.95, 0.45),
                                               (0.1, 1.45, 0.0, 0.42), (-0.12, 1.42, 0.0, 0.28), (-0.6, 1.45, 0.0, 0.36), (1.2, 1.45, 0.0, 0.4))]))
    # queue qui déborde de la margelle
    s = Sculpt(k=0.1, sym=False).chaine([(0, 0.7, 0.85), (0.1, 1.3, 1.3), (0.3, 2.0, 0.95), (0.2, 2.7, 0.35), (-0.25, 3.2, 0.28)], [0.42, 0.44, 0.38, 0.28, 0.14])
    p = s.mailler("corps", 110, res=50)
    poser(m, "S7", p)
    poser(m, "S7", fusion(*[lame("bleu", [A(b), A(b) + (A(q) - A(b)) * 0.5, A(q)], [0.26, 0.28], [0.07, 0.07], l) for b, q, l in (
        ((0.1, 1.2, 1.6), (0.1, 1.35, 2.2), (0, 1, 0)), ((0.2, 1.7, 1.45), (0.25, 2.05, 1.95), (0, 1, -0.6)), ((0.3, 2.25, 1.0), (0.35, 2.65, 1.45), (0, 1, -0.8)),
        ((-0.2, 3.1, 0.3), (-0.75, 3.6, 0.95), (0.6, 0.3, 0.7)), ((-0.2, 3.1, 0.28), (-0.9, 3.75, 0.3), (0, 0, 1)))]))
