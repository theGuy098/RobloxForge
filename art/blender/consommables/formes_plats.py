"""Plats : poêlées, soupes, tartes, rôtis, brochettes, grillades et les repas de base."""
import math

from mathutils import Matrix, Vector

from outils import (ARGENT, BOIS, BOIS_SOMBRE, CERAMIQUE, CREME, CROUTE, CROUTE_D, CUIVRE, EMAIL_BLEU, ETAIN, FER, LAITON, OR,
                    PATE, TAU, TERRE, V, VERT, anneau, bille, boite, bouger, boule, depuis, etoile, feuille, forme, gemme,
                    groupe, perles, teinte, tour, tube)


# ================================================================ légumes, fruits, champignons
def pose(k, f, pos, ech=1.0, rz=0.0, ry=0.0):
    """Construit f() à l'origine puis le place."""
    av = groupe(k)
    f()
    bouger(depuis(k, av), pos, (0, ry, rz), ech)


def champignon(k, nom, a="A", b="B"):
    """Champignon debout (hauteur environ 0,6), pied en `b`, chapeau en `a`."""
    ch, pied = k.part(a), k.part(b)
    if nom == "cepe":
        tour(pied, [(0.13, 0), (0.19, 0.14), (0.13, 0.34), (0, 0.36)], 8)
        tour(ch, [(0.12, 0.28), (0.34, 0.33), (0.3, 0.48), (0.16, 0.56), (0, 0.58)], 9)
    elif nom == "girolle":
        tour(pied, [(0.07, 0), (0.1, 0.22), (0, 0.24)], 7)
        tour(ch, [(0.08, 0.18), (0.3, 0.45), (0.33, 0.52), (0.18, 0.48), (0, 0.42)], 9)
    elif nom == "morille":
        tour(pied, [(0.11, 0), (0.09, 0.22), (0, 0.23)], 7)
        boule(ch, (0, 0, 0.42), (0.2, 0.2, 0.28), 2, 0.22, 3)
    elif nom == "truffe":
        boule(ch, (0, 0, 0.24), (0.3, 0.28, 0.24), 2, 0.2, 7)
        tour(pied, [(0.24, 0.2), (0.27, 0.29), (0, 0.3)], 8, (0.16, -0.1, 0.06), (0.55, 0.55, 0.7))
    elif nom == "chanterelle":
        for x, y, s in ((-0.1, 0, 1.0), (0.17, 0.06, 0.75)):
            tour(ch, [(0.05, 0), (0.07, 0.2), (0.24, 0.5), (0.27, 0.56), (0.1, 0.46), (0, 0.44)], 8, (x, y, 0), (s, s, s))
        boule(pied, (0, -0.1, 0.04), 0.07)
    elif nom == "amanite_tue_mouches":
        tour(pied, [(0.14, 0), (0.09, 0.12), (0.08, 0.36), (0, 0.37)], 8)
        anneau(pied, (0, 0, 0.27), 0.11, 0.03, n=8, cotes=4)
        tour(ch, [(0.14, 0.32), (0.36, 0.36), (0.28, 0.52), (0.14, 0.6), (0, 0.61)], 10)
        for i in range(7):
            an = i * 2.4
            r = 0.1 + 0.19 * (i % 2)
            bille(pied, (math.cos(an) * r, math.sin(an) * r, 0.57 - r * 0.5), 0.05, 5)
    elif nom == "pied_de_mouton":
        tour(pied, [(0.13, 0), (0.12, 0.26), (0, 0.27)], 7)
        tour(ch, [(0.12, 0.22), (0.35, 0.3), (0.31, 0.4), (0, 0.36)], 9, echelle=(1.15, 0.85, 1))
        for i in range(7):
            an = i / 7 * TAU
            tube(pied, [(math.cos(an) * 0.26, math.sin(an) * 0.2, 0.3), (math.cos(an) * 0.27, math.sin(an) * 0.21, 0.19)],
                 lambda u: 0.035 * (1 - u), 4)
    elif nom == "trompette_de_la_mort":
        for x, y, s in ((-0.13, 0, 1.05), (0.15, 0.05, 0.8), (0.02, -0.13, 0.65)):
            tour(ch, [(0.04, 0), (0.08, 0.3), (0.19, 0.52), (0.25, 0.54), (0.12, 0.5), (0, 0.28)], 8, (x, y, 0), (s, s, s))
        boule(pied, (0, 0, 0.03), 0.06)
    elif nom == "champignon_luisant":
        for x, y, h, r in ((-0.14, 0, 0.42, 0.2), (0.14, 0.04, 0.56, 0.17), (0.04, -0.14, 0.26, 0.13)):
            tube(pied, [(x * 0.4, y * 0.4, 0), (x, y, h)], 0.045, 5)
            tour(ch, [(r, 0), (r * 0.85, r * 0.6), (r * 0.4, r * 0.95), (0, r)], 8, (x, y, h - 0.03))
    elif nom == "champignon_des_cavernes":
        tour(pied, [(0.1, 0), (0.07, 0.42), (0, 0.43)], 7)
        tour(ch, [(0.2, 0.3), (0.19, 0.46), (0.11, 0.62), (0, 0.66)], 8)
        bille(ch, (0.2, -0.05, 0.12), (0.09, 0.09, 0.11))
    elif nom == "bolet_pourpre":
        tour(pied, [(0.15, 0), (0.22, 0.13), (0.14, 0.3), (0, 0.31)], 8)
        tour(ch, [(0.1, 0.24), (0.36, 0.27), (0.34, 0.38), (0.2, 0.46), (0, 0.46)], 10, echelle=(1, 1, 1.05))
        anneau(pied, (0, 0, 0.27), 0.27, 0.04, n=10, cotes=4)
    elif nom == "oreille_de_brume":
        for x, z, s, ry in ((-0.1, 0.16, 1.0, -0.4), (0.14, 0.3, 0.8, 0.5), (0.02, 0.46, 0.6, 0.0)):
            vs = tour(ch, [(0.02, 0), (0.3, 0.1), (0.33, 0.17), (0.22, 0.13), (0, 0.06)], 9, echelle=(s, s * 0.7, s))
            bouger(vs, (x, -0.05, z), (0.5, ry, 0))
        tube(pied, [(0, 0.1, 0), (0, 0.06, 0.45)], 0.07, 5)
    elif nom == "champignon_de_cendre":
        tour(pied, [(0.12, 0), (0.09, 0.3), (0, 0.31)], 6)
        tour(ch, [(0.3, 0.25), (0.33, 0.34), (0.18, 0.4), (0.14, 0.52), (0, 0.56)], 7)
        for i in range(4):
            bille(pied, (math.cos(i * 1.7) * 0.19, math.sin(i * 1.7) * 0.19, 0.43), 0.045, 4)
    elif nom == "mycelium_ancien":
        boule(ch, (0, 0, 0.16), (0.22, 0.22, 0.16), 1, 0.3, 5)
        for i in range(6):
            an = i / 6 * TAU
            d = V((math.cos(an), math.sin(an), 0))
            tube(pied, [(0, 0, 0.12), d * 0.2 + V((0, 0, 0.28 + 0.06 * (i % 3))), d * 0.36 + V((0, 0, 0.45 + 0.08 * (i % 2)))],
                 lambda u: 0.045 * (1 - u * 0.6), 4)
            bille(ch, d * 0.36 + V((0, 0, 0.47 + 0.08 * (i % 2))), 0.055, 5)
    elif nom == "lycoperdon":
        for x, y, r in ((-0.12, 0, 0.22), (0.17, 0.02, 0.17), (0.02, -0.18, 0.12)):
            tour(ch, [(r * 0.45, 0), (r * 0.6, r * 0.5), (r, r * 1.3), (r * 0.75, r * 1.95), (0, r * 2.15)], 9, (x, y, 0))
            for i in range(3):
                bille(pied, (x + math.cos(i * 2.4) * r * 0.55, y + math.sin(i * 2.4) * r * 0.55, r * 1.9), 0.035, 4)
    elif nom == "coulemelle":
        tour(pied, [(0.11, 0), (0.05, 0.14), (0.045, 0.55), (0, 0.56)], 7)
        anneau(pied, (0, 0, 0.4), 0.08, 0.03, n=8, cotes=4)
        tour(ch, [(0.36, 0.5), (0.28, 0.58), (0.08, 0.64), (0.06, 0.71), (0, 0.72)], 11)
    elif nom == "pleurote":
        for x, z, s, rz in ((-0.14, 0.2, 1.0, -0.6), (0.17, 0.32, 0.85, 0.7), (0.0, 0.48, 0.65, 0.1)):
            vs = tour(ch, [(0, 0), (0.26, 0.04), (0.28, 0.09), (0, 0.13)], 9, (0, -0.16, 0), (1.05, 1, 1))
            bouger(vs, (x * s, 0, z), (0.45, 0, rz), s)
            tube(pied, [(0, 0.04, 0), (x * s * 0.5, -0.02, z)], 0.055, 5)
    elif nom == "vesse_de_loup":
        boule(ch, (0, 0, 0.3), (0.3, 0.3, 0.31), 2, 0.06, 2)
        tour(pied, [(0.17, 0), (0.12, 0.1), (0, 0.11)], 8)
        etoile(pied, (0, 0, 0.62), 0.12, 0.05, 0.04, 5, (0, 0, 1))
    elif nom == "russule":
        tour(pied, [(0.1, 0), (0.11, 0.3), (0, 0.31)], 8)
        tour(ch, [(0.11, 0.26), (0.36, 0.36), (0.3, 0.45), (0.12, 0.42), (0, 0.4)], 10)
    elif nom == "champignon_cristallin":
        tour(pied, [(0.14, 0), (0.09, 0.25), (0, 0.26)], 6)
        tour(ch, [(0.34, 0.22), (0.2, 0.4), (0, 0.46)], 6)
        for x, y, z, r in ((0, 0, 0.55, 0.13), (-0.18, -0.05, 0.4, 0.09), (0.19, 0.02, 0.38, 0.1)):
            gemme(ch, (x, y, z), r, r * 2, 5)
    else:
        raise ValueError(nom)


# légume : (bouillon, chair, vert, genre)
LEGUMES = {
    "carotte": ((236, 130, 40), (242, 122, 30), (90, 150, 60), "racine"), "navet": ((232, 220, 180), (240, 236, 226), (150, 90, 150), "bulbe"),
    "poireau": ((170, 196, 110), (240, 240, 214), (80, 140, 70), "tige"), "oignon": ((214, 160, 80), (204, 140, 66), (232, 210, 150), "oignon"),
    "ail": ((226, 208, 150), (242, 234, 214), (180, 130, 160), "ail"), "chou": ((176, 196, 120), (150, 190, 110), (206, 222, 160), "pomme_feuilles"),
    "betterave": ((168, 30, 80), (130, 26, 62), (180, 50, 70), "bulbe"), "radis": ((230, 150, 150), (220, 46, 74), (100, 160, 70), "radis"),
    "courge": ((224, 176, 60), (232, 196, 90), (110, 120, 60), "courge"), "potiron": ((232, 112, 30), (232, 100, 26), (100, 110, 50), "potiron"),
    "pomme_de_terre": ((222, 196, 130), (190, 148, 96), (150, 112, 70), "patate"), "panais": ((226, 208, 160), (236, 216, 170), (100, 150, 70), "racine"),
    "celeri": ((190, 204, 130), (186, 210, 120), (100, 160, 60), "celeri"), "haricot": ((150, 170, 84), (90, 140, 56), (222, 200, 140), "haricot"),
    "pois": ((130, 180, 70), (110, 170, 60), (160, 204, 90), "pois"), "lentille": ((168, 112, 66), (156, 104, 56), (204, 140, 76), "lentille"),
    "feve": ((160, 172, 90), (112, 140, 70), (190, 200, 120), "feve"), "aubergine": ((150, 108, 112), (84, 40, 100), (96, 130, 70), "aubergine"),
    "poivron": ((214, 80, 40), (214, 44, 36), (96, 140, 60), "poivron"), "tomate": ((214, 54, 36), (226, 56, 40), (80, 130, 50), "tomate"),
    "concombre": ((190, 220, 156), (70, 130, 60), (214, 232, 180), "concombre"), "epinard": ((76, 128, 60), (54, 116, 52), (100, 150, 70), "epinard"),
    "laitue": ((180, 208, 130), (150, 204, 90), (200, 226, 140), "laitue"), "artichaut": ((164, 168, 104), (124, 148, 100), (150, 100, 130), "artichaut"),
    "asperge": ((176, 200, 110), (128, 168, 76), (140, 110, 150), "asperge"), "fenouil": ((210, 220, 164), (232, 238, 210), (120, 170, 80), "fenouil"),
    "topinambour": ((206, 178, 130), (178, 130, 100), (240, 200, 70), "topinambour"), "patate_douce": ((222, 124, 60), (176, 82, 76), (232, 140, 60), "patate"),
    "salsifis": ((204, 190, 150), (92, 68, 54), (130, 160, 90), "salsifis"), "rutabaga": ((230, 184, 90), (228, 180, 90), (140, 70, 120), "bulbe"),
}


def legume(k, nom, a="B", b="C"):
    """Légume entier couché ou dressé (environ 0,8), chair en `a`, vert ou second ton en `b`."""
    x, y = k.part(a), k.part(b)
    genre = LEGUMES[nom][3]

    def fanes(z, n=3, lg=0.36, large=0.13, m=y):
        for i in range(n):
            s = (i / max(1, n - 1) - 0.5) * 1.4
            feuille(m, (s * 0.08, 0, z), (s, 0, 1), lg, large)

    if genre in ("racine", "salsifis"):
        r = 0.16 if genre == "racine" else 0.085
        tube(x, [(0, 0, 0), (0.02, 0, 0.42), (0, 0, 0.72)], lambda u: max(0.012, r * u ** 0.6), 7)
        if nom == "carotte":
            for z in (0.3, 0.52):
                anneau(x, (0.014, 0, z), 0.16 * (z / 0.72) ** 0.6, 0.012, n=7, cotes=3)
        if genre == "salsifis":
            tube(x, [(0.2, 0.02, 0.02), (0.14, 0, 0.7)], lambda u: max(0.01, 0.07 * u ** 0.6), 6)
        fanes(0.7, 4 if nom == "carotte" else 3)
    elif genre in ("bulbe", "radis", "fenouil"):
        if genre == "radis":
            for dx, s, ry in ((-0.12, 1.0, -0.3), (0.15, 0.85, 0.35)):
                vs = tour(x, [(0, 0), (0.05, 0.08), (0.17, 0.2), (0.15, 0.36), (0, 0.42)], 8)
                bouger(vs, (dx, 0, 0), (0, ry, 0), s)
                feuille(y, (dx + ry * 0.4, 0, 0.36 * s), (ry, 0, 1), 0.36, 0.17)
        elif genre == "fenouil":
            tour(x, [(0.06, 0), (0.24, 0.12), (0.22, 0.28), (0.09, 0.4), (0, 0.41)], 9, echelle=(1.1, 0.7, 1))
            for s in (-1, 0, 1):
                tube(y, [(s * 0.07, 0, 0.3), (s * 0.19, 0, 0.66)], 0.045, 5)
                for j in range(4):
                    feuille(y, (s * 0.19, 0, 0.58 + j * 0.05), (s + (j - 1.5) * 0.4, 0, 1), 0.24, 0.045)
        else:
            tour(x, [(0, 0), (0.07, 0.07), (0.29, 0.24), (0.28, 0.42), (0.13, 0.55), (0, 0.57)], 10)
            anneau(y, (0, 0, 0.45), 0.255, 0.03, n=10, cotes=4)
            tube(x, [(0, 0, 0.05), (0.05, 0, -0.14)], lambda u: 0.035 * (1 - u), 4)
            for s in (-0.4, 0.2, 0.7):
                tube(y, [(s * 0.05, 0, 0.52), (s * 0.18, 0, 0.72)], 0.022, 4)
                feuille(y, (s * 0.18, 0, 0.7), (s, 0, 1), 0.22, 0.16)
    elif genre == "tige":
        tube(x, [(0, 0, 0), (0, 0, 0.4)], 0.11, 8)
        bille(x, (0, 0, 0.02), 0.13, 7)
        for s in (-1, -0.3, 0.45, 1):
            feuille(y, (s * 0.04, 0, 0.32), (s * 0.5, 0, 1), 0.6, 0.16, 0.035)
    elif genre == "asperge":
        for dx, h in ((-0.15, 0.68), (0, 0.8), (0.15, 0.62)):
            tube(x, [(dx * 0.6, 0, 0), (dx, 0, h)], 0.052, 6)
            tour(y, [(0.05, 0), (0.075, 0.07), (0, 0.22)], 6, (dx, 0, h - 0.03))
            feuille(y, (dx, -0.04, h * 0.55), (0.3, -0.3, 1), 0.16, 0.08)
        anneau(y, (0, 0, 0.25), 0.15, 0.03, n=10, cotes=4, ry=0.5)
    elif genre == "oignon":
        tour(x, [(0.07, 0), (0.28, 0.14), (0.3, 0.3), (0.17, 0.47), (0.04, 0.56), (0, 0.57)], 10)
        for s in (-1, 0.2, 1):
            feuille(y, (0, 0, 0.53), (s * 0.45, 0, 1), 0.28, 0.07)
            feuille(x, (0, 0, 0.0), (s, 0, -0.6), 0.14, 0.04)
    elif genre == "ail":
        tour(x, [(0.1, 0), (0.24, 0.12), (0.2, 0.28), (0.06, 0.42), (0, 0.5)], 7)
        for dx, ry in ((0.3, 0.9), (-0.3, -0.9)):
            vs = tour(x, [(0, 0), (0.1, 0.08), (0.06, 0.22), (0, 0.3)], 6)
            bouger(vs, (dx, -0.08, 0.02), (0, ry, 0))
        anneau(y, (0, 0, 0.05), 0.15, 0.025, n=8, cotes=4)
        tube(y, [(0, 0, 0.45), (0.06, 0, 0.62)], 0.03, 5)
    elif genre == "pomme_feuilles":
        boule(x, (0, 0, 0.3), 0.25, 1, 0.1, 1)
        for i in range(6):
            an = i / 6 * TAU
            d = V((math.cos(an), math.sin(an), 0))
            feuille(y, d * 0.1 + V((0, 0, 0.04)), d * 0.6 + V((0, 0, 0.8)), 0.48, 0.34, 0.06, face=d)
    elif genre == "laitue":
        for n, r, h, z, m in ((7, 1.0, 0.55, 0.0, x), (5, 0.55, 1.0, 0.05, y)):
            for i in range(n):
                an = i / n * TAU + h
                d = V((math.cos(an), math.sin(an), 0))
                feuille(m, (0, 0, z), d * r + V((0, 0, h)), 0.52, 0.34, 0.035, face=d)
        boule(x, (0, 0, 0.16), 0.13)
    elif genre == "epinard":
        for i in range(8):
            s = (i / 7 - 0.5) * 2
            tube(y, [(s * 0.05, (i % 2) * 0.1 - 0.05, 0), (s * 0.18, (i % 2) * 0.12 - 0.06, 0.28)], 0.022, 4)
            feuille(x, (s * 0.18, (i % 2) * 0.12 - 0.06, 0.25), (s * 0.7, 0, 1), 0.46 - abs(s) * 0.08, 0.28, 0.04)
    elif genre == "artichaut":
        tube(x, [(0, 0, 0), (0, 0, 0.2)], 0.07, 6)
        boule(x, (0, 0, 0.36), 0.19, 1)
        for n, z, r in ((7, 0.2, 1.0), (6, 0.3, 0.7), (4, 0.42, 0.35)):
            for i in range(n):
                an = i / n * TAU + z * 4
                d = V((math.cos(an), math.sin(an), 0))
                feuille(x, d * 0.1 + V((0, 0, z)), d * r * 0.7 + V((0, 0, 0.75)), 0.34, 0.2, 0.05, face=d)
        for i in range(3):
            feuille(y, (0, 0, 0.55), (math.cos(i * 2.1) * 0.3, math.sin(i * 2.1) * 0.3, 1), 0.2, 0.08)
    elif genre in ("courge", "potiron"):
        if genre == "potiron":
            for i in range(6):
                an = i / 6 * TAU
                boule(x, (math.cos(an) * 0.13, math.sin(an) * 0.13, 0.24), (0.21, 0.21, 0.24), 1)
            tube(y, [(0, 0, 0.42), (0.03, 0, 0.55), (0.12, 0, 0.6)], 0.055, 6)
        else:
            tour(x, [(0.08, 0), (0.26, 0.1), (0.27, 0.28), (0.13, 0.46), (0.12, 0.64), (0.14, 0.75), (0, 0.8)], 10)
            tube(y, [(0, 0, 0.77), (0.08, 0, 0.92)], 0.045, 5)
        feuille(y, (0.05, -0.1, 0.47 if genre == "potiron" else 0.78), (1, -0.3, 0.1), 0.3, 0.22, 0.04, face=(0, 0, 1))
    elif genre == "tomate":
        for dx, dy, r in ((-0.14, 0.04, 0.25), (0.22, -0.04, 0.18)):
            tour(x, [(0, 0.02), (0.75, 0), (1, 0.6), (0.85, 1.35), (0.25, 1.6), (0, 1.52)], 10, (dx, dy, 0), (r, r, r))
            etoile(y, (dx, dy, r * 1.58), r * 0.7, r * 0.2, 0.03, 5, (0, 0, 1))
            tube(y, [(dx, dy, r * 1.55), (dx + 0.04, dy, r * 1.55 + 0.12)], 0.025, 4)
    elif genre == "patate":
        long = nom == "patate_douce"
        for dx, dz, s, ry in ((-0.1, 0.2, 1.0, 1.2), (0.2, 0.14, 0.7, -0.9)):
            r = (0.19, 0.18, 0.34) if long else (0.23, 0.2, 0.28)
            vs = boule(x, (0, 0, 0), tuple(v * s for v in r), 1, 0.12, dx * 9)
            if long:
                for v in vs:
                    v.co.x *= max(0.3, 1 - abs(v.co.z / (r[2] * s)) ** 2 * 0.6)
            bouger(vs, (dx, 0, dz), (0, ry, 0))
        for i in range(5):
            bille(y, (-0.26 + i * 0.09, -0.19 + abs(i - 2) * 0.015, 0.17 + 0.07 * (i % 2)), 0.028, 4)
    elif genre == "topinambour":
        for c, r in (((0, 0, 0.24), (0.16, 0.15, 0.25)), ((-0.17, 0, 0.18), 0.13), ((0.15, -0.03, 0.34), 0.11),
                     ((0.14, 0.02, 0.13), 0.12)):
            boule(x, c, r, 1, 0.2, c[0] * 11)
        for i in range(8):
            an = i / 8 * TAU
            feuille(y, (-0.08, -0.1, 0.62), (math.cos(an), -0.1, math.sin(an)), 0.17, 0.08)
    elif genre in ("haricot", "pois", "feve"):
        n = {"haricot": 3, "pois": 2, "feve": 2}[genre]
        r = {"haricot": 0.055, "pois": 0.1, "feve": 0.125}[genre]
        for i in range(n):
            s = i - (n - 1) / 2
            pts = [(s * 0.2 - 0.06, 0, 0.0), (s * 0.2 + 0.1, 0, 0.36), (s * 0.2 - 0.02, 0, 0.74)]
            tube(x, pts, lambda u: r * max(0.2, math.sin(u * math.pi) ** 0.4), 6, 0.6)
            if genre != "haricot":
                for j in range(3):
                    z = 0.19 + j * 0.17
                    bille(y, (s * 0.2 + 0.045 - abs(j - 1) * 0.05, -r * 0.6, z), r * (0.75 if genre == "pois" else 0.6), 6)
            tube(x, [pts[-1], (pts[-1][0] - 0.06, 0, 0.84)], 0.015, 4)
    elif genre == "lentille":
        tour(x, [(0.2, 0), (0.33, 0.16), (0.24, 0.32), (0.13, 0.4), (0.2, 0.5), (0.12, 0.48), (0, 0.44)], 9)
        anneau(y, (0, 0, 0.4), 0.14, 0.03, n=9, cotes=4)
        for i in range(12):
            an = i * 2.4
            bille(y, (math.cos(an) * (0.34 + i * 0.012), -0.2 + math.sin(an) * 0.14, 0.03), (0.07, 0.07, 0.03), 6)
    elif genre in ("aubergine", "concombre", "poivron"):
        if genre == "poivron":
            for i in range(4):
                an = i / 4 * TAU
                tour(x, [(0, 0), (0.15, 0.08), (0.17, 0.4), (0.11, 0.52), (0, 0.54)], 8,
                     (math.cos(an) * 0.09, math.sin(an) * 0.09, 0))
            tube(y, [(0, 0, 0.5), (0.02, 0, 0.66), (0.1, 0, 0.7)], 0.045, 6)
        elif genre == "aubergine":
            av = groupe(k)
            tour(x, [(0, 0), (0.19, 0.07), (0.24, 0.24), (0.17, 0.48), (0.12, 0.68), (0, 0.72)], 10)
            for i in range(5):
                an = i / 5 * TAU
                d = V((math.cos(an), math.sin(an), 0))
                feuille(y, (0, 0, 0.73), d * 0.7 - V((0, 0, 0.7)), 0.24, 0.13, 0.035, face=d)
            tube(y, [(0, 0, 0.7), (0.06, 0, 0.86)], 0.035, 5)
            bouger(depuis(k, av), (-0.14, 0, 0.1), (0, 0.55, 0))
        else:
            av = groupe(k)
            tour(x, [(0, 0), (0.12, 0.05), (0.14, 0.45), (0.12, 0.82), (0, 0.88)], 9)
            for i in range(6):
                bille(x, (0.13 * math.cos(i * 2), 0.13 * math.sin(i * 2), 0.15 + i * 0.12), 0.03, 4)
            bouger(depuis(k, av), (-0.22, 0, 0.08), (0, 0.6, 0))
            for dx, z in ((0.2, 0.1), (0.3, 0.06)):
                tour(y, [(0.135, 0), (0.135, 0.05), (0, 0.05)], 10, (dx, -0.16, z - 0.06))
                anneau(x, (dx, -0.16, z - 0.035), 0.135, 0.022, n=10, cotes=4)
    elif genre == "celeri":
        for i, s in enumerate((-1, 0, 1)):
            h = 0.56 + 0.08 * (i == 1)
            tube(x, [(s * 0.05, 0, 0), (s * 0.12, 0, 0.3), (s * 0.2, 0, h)], 0.058, 6, 0.6)
            for j in (-1, 0, 1):
                feuille(y, (s * 0.2, 0, h - 0.02), (s * 0.5 + j * 0.7, 0, 1), 0.27, 0.17)
        bille(x, (0, 0, 0.03), (0.13, 0.1, 0.08), 7)


FRUITS = {
    "pomme": ((204, 48, 42), "rond"), "poire": ((204, 196, 70), "poire"), "prune": ((110, 52, 130), "prune"),
    "cerise": ((176, 16, 40), "cerise"), "peche": ((246, 148, 100), "peche"), "abricot": ((242, 160, 40), "abricot"),
    "raisin": ((120, 60, 130), "grappe"), "figue": ((100, 46, 90), "figue"), "datte": ((136, 74, 38), "datte"),
    "orange": ((244, 140, 26), "agrume"), "citron": ((248, 220, 50), "agrume"), "grenade": ((186, 30, 50), "grenade"),
    "mure": ((50, 26, 58), "grains"), "framboise": ((218, 48, 92), "grains"), "myrtille": ((66, 80, 158), "baies"),
    "fraise": ((220, 36, 40), "fraise"), "groseille": ((230, 44, 44), "grappes_fines"), "cassis": ((46, 28, 52), "grappes_fines"),
    "noix": ((164, 112, 62), "noix"), "noisette": ((176, 104, 50), "noisette"), "chataigne": ((124, 62, 36), "chataigne"),
    "amande": ((206, 158, 100), "amande"), "baie_de_genievre": ((80, 92, 130), "genievre"),
    "baie_de_sureau": ((60, 36, 80), "sureau"), "eglantine": ((226, 84, 60), "eglantine"), "mirabelle": ((250, 196, 46), "mirabelle"),
    "coing": ((236, 208, 66), "coing"), "melon": ((244, 164, 84), "melon"), "pasteque": ((224, 56, 68), "pasteque"),
    "kaki": ((240, 110, 30), "kaki"),
}


def fruit(k, nom, a="B", b="C"):
    """Un fruit ou un petit groupe (environ 0,4), chair en `a`, feuille ou détail en `b`."""
    x, y = k.part(a), k.part(b)
    g = FRUITS[nom][1]

    def queue(z, f=True):
        tube(y, [(0, 0, z), (0.03, 0, z + 0.11)], 0.022, 4)
        if f:
            feuille(y, (0.02, 0, z + 0.04), (1, -0.2, 0.5), 0.2, 0.11)

    if g == "rond":
        tour(x, [(0, 0.04), (0.12, 0), (0.2, 0.14), (0.17, 0.3), (0.05, 0.34), (0, 0.31)], 9)
        queue(0.29)
    elif g == "poire":
        tour(x, [(0, 0), (0.17, 0.05), (0.19, 0.16), (0.1, 0.3), (0.07, 0.4), (0, 0.43)], 9)
        queue(0.42)
    elif g in ("prune", "mirabelle", "datte", "amande"):
        r = {"prune": (0.14, 0.17), "mirabelle": (0.12, 0.13), "datte": (0.09, 0.2), "amande": (0.11, 0.2)}[g]
        for dx, ry in ((-0.11, -0.5), (0.11, 0.6)):
            if g == "amande":
                vs = tour(x, [(0, -1), (0.9, -0.4), (0.8, 0.2), (0, 1)], 8, echelle=(r[0], r[0] * 0.55, r[1]))
            else:
                vs = tour(x, [(0, -1), (0.75, -0.7), (1, 0), (0.75, 0.7), (0, 1)], 8, echelle=(r[0], r[0], r[1]))
            bouger(vs, (dx, 0, r[1] * 0.8), (0, ry, 0))
        feuille(y, (0, 0, r[1] * 1.6), (0.3, -0.2, 1), 0.24, 0.12)
    elif g == "cerise":
        for dx in (-0.13, 0.14):
            bille(x, (dx, 0, 0.12), 0.13, 8)
            tube(y, [(dx, 0, 0.23), (dx * 0.4, 0, 0.4), (0.02, 0, 0.47)], 0.017, 4)
        feuille(y, (0.02, 0, 0.46), (1, -0.2, 0.2), 0.22, 0.12)
    elif g in ("peche", "abricot"):
        s = 1.0 if g == "peche" else 0.82
        for dx in (-0.055, 0.055):
            tour(x, [(0, 0), (0.12, 0.04), (0.17, 0.17), (0.11, 0.31), (0, 0.33)], 8, (dx * s, 0, 0), (s, s, s))
        queue(0.3 * s)
    elif g == "grappe":
        for i, (dx, dz) in enumerate(((-0.13, 0.33), (0, 0.35), (0.13, 0.33), (-0.07, 0.21), (0.07, 0.21), (0, 0.08))):
            bille(x, (dx, -0.02 * (i % 2), dz), 0.09, 6)
        queue(0.4)
    elif g == "figue":
        tour(x, [(0, 0), (0.17, 0.06), (0.19, 0.16), (0.08, 0.3), (0.035, 0.39), (0, 0.4)], 9)
        for i in range(3):
            feuille(x, (math.cos(i * 2.1) * 0.12, -0.13 + abs(math.sin(i)) * 0.03, 0.14), (math.cos(i), -0.3, 0.8), 0.1, 0.05)
        queue(0.38, False)
    elif g == "agrume":
        av = groupe(k)
        tour(x, [(0.23, 0), (0.25, 0.05), (0, 0.05)], 12)
        anneau(x, (0, 0, 0.055), 0.23, 0.025, n=12, cotes=4)
        for i in range(6):
            an = i / 6 * TAU
            feuille(y, (0, 0, 0.062), (math.cos(an), math.sin(an), 0), 0.19, 0.12, 0.015, face=(0, 0, 1))
        bouger(depuis(k, av), (0, 0, 0.2), (1.15, 0, 0))
        if nom == "citron":
            vs = tour(x, [(0, -0.19), (0.05, -0.16), (0.13, -0.07), (0.13, 0.07), (0.05, 0.16), (0, 0.19)], 8)
            bouger(vs, (0.2, 0.1, 0.13), (0, 1.1, 0))
        else:
            bille(x, (0.21, 0.1, 0.15), 0.15, 8)
    elif g == "grenade":
        tour(x, [(0, 0), (0.17, 0.05), (0.22, 0.18), (0.16, 0.31), (0.06, 0.35), (0, 0.35)], 9)
        for i in range(5):
            an = i / 5 * TAU
            feuille(x, (math.cos(an) * 0.05, math.sin(an) * 0.05, 0.33), (math.cos(an) * 0.5, math.sin(an) * 0.5, 1), 0.14, 0.06)
        feuille(y, (0.14, -0.08, 0.27), (1, -0.3, 0.4), 0.22, 0.11)
    elif g == "grains":
        long = 1.3 if nom == "mure" else 0.95
        for z, n, r in ((0.08, 5, 0.09), (0.19, 6, 0.1), (0.29, 3, 0.06)):
            for i in range(n):
                an = i / n * TAU + z * 9
                bille(x, (math.cos(an) * r, math.sin(an) * r, z * long), 0.07, 5)
        for s in (-1, 0, 1):
            feuille(y, (0, 0, 0.34 * long), (s, -0.2, 0.5), 0.16, 0.08)
    elif g == "baies":
        for dx, dy, dz in ((-0.14, 0, 0.11), (0.14, 0.02, 0.11), (0, -0.1, 0.12), (0.01, 0.05, 0.27)):
            bille(x, (dx, dy, dz), 0.12, 8)
            etoile(y, (dx, dy - 0.11, dz + 0.04), 0.045, 0.02, 0.015)
        feuille(y, (0.05, 0.05, 0.32), (1, -0.2, 0.3), 0.22, 0.11)
    elif g == "fraise":
        tour(x, [(0, 0), (0.09, 0.07), (0.19, 0.23), (0.17, 0.33), (0.08, 0.37), (0, 0.37)], 9)
        for i in range(6):
            an = i / 6 * TAU
            d = V((math.cos(an), math.sin(an), 0))
            feuille(y, (0, 0, 0.38), d + V((0, 0, 0.1)), 0.18, 0.1, 0.025, face=(0, 0, 1))
        for i in range(5):
            bille(y, (-0.1 + 0.05 * i, -0.17 + 0.01 * abs(i - 2), 0.22 + 0.06 * (i % 2)), 0.018, 4)
    elif g == "grappes_fines":
        for s in (-1, 1):
            tube(y, [(0, 0, 0.46), (s * 0.12, 0, 0.3), (s * 0.16, 0, 0.08)], 0.015, 4)
            for j in range(3):
                bille(x, (s * (0.09 + 0.04 * j) + (j % 2 - 0.5) * 0.08, -0.03, 0.33 - j * 0.11), 0.065 if nom == "groseille" else 0.078, 5)
        feuille(y, (0, 0, 0.45), (0.5, -0.2, 0.6), 0.22, 0.15)
    elif g == "noix":
        for dx, ry in ((-0.13, -0.3), (0.14, 0.4)):
            for s in (-1, 1):
                vs = boule(x, (s * 0.055, 0, 0), (0.07, 0.1, 0.15), 1, 0.18, s + dx * 7)
                bouger(vs, (dx, 0, 0.16), (0, ry, 0))
        feuille(y, (0, 0.05, 0.28), (0.2, -0.1, 1), 0.22, 0.13)
    elif g == "noisette":
        for dx, dy, dz in ((-0.14, 0, 0.12), (0.13, 0.02, 0.12), (0, -0.09, 0.2)):
            tour(x, [(0, -0.12), (0.12, -0.05), (0.13, 0.04), (0, 0.15)], 8, (dx, dy, dz))
            for i in range(5):
                an = i / 5 * TAU
                d = V((math.cos(an), math.sin(an), 0))
                feuille(y, (dx, dy, dz - 0.12), d * 0.8 + V((0, 0, 0.7)), 0.15, 0.09, 0.02, face=d)
    elif g == "chataigne":
        for dx, ry in ((-0.12, -0.35), (0.14, 0.45)):
            vs = tour(x, [(0, -0.13), (0.14, -0.07), (0.16, 0.02), (0.07, 0.11), (0, 0.19)], 9, echelle=(1, 0.75, 1))
            bouger(vs, (dx, 0, 0.14), (0, ry, 0))
        for i in range(7):
            feuille(y, (0, 0.1, 0.1), (math.cos(i / 6 * math.pi), 0.1, math.sin(i / 6 * math.pi)), 0.36, 0.06)
    elif g == "genievre":
        for i in range(4):
            tube(y, [(0, 0, 0.05), ((i - 1.5) * 0.13, 0, 0.3 + 0.05 * (i % 2))], 0.016, 4)
            for j in range(3):
                feuille(y, ((i - 1.5) * 0.06, 0, 0.13 + j * 0.06), ((i - 1.5), -0.2, 0.9), 0.15, 0.04)
        for dx, dz in ((-0.16, 0.14), (0.02, 0.1), (0.17, 0.17), (-0.04, 0.27)):
            bille(x, (dx, -0.06, dz), 0.085, 7)
    elif g == "sureau":
        for i in range(10):
            an = i * 2.4
            r = 0.05 + 0.02 * i
            c = (math.cos(an) * r, math.sin(an) * r * 0.6, 0.3 - r * 0.3)
            tube(y, [(0, 0, 0.08), c], 0.012, 3)
            bille(x, c, 0.062, 5)
        feuille(y, (0, 0.05, 0.1), (1, -0.2, 0.2), 0.3, 0.12)
    elif g == "eglantine":
        for i in range(5):
            an = i / 5 * TAU + 0.3
            feuille(x, (0, -0.05, 0.28), (math.cos(an), -0.15, math.sin(an)), 0.2, 0.2, 0.03)
        bille(y, (0, -0.09, 0.28), 0.06, 6)
        for dx in (-0.2, 0.2):
            tour(x, [(0, 0), (0.08, 0.05), (0.075, 0.14), (0.02, 0.19), (0, 0.19)], 7, (dx, -0.03, 0))
            for s in (-1, 1):
                feuille(y, (dx, -0.03, 0.18), (s * 0.5, 0, 1), 0.09, 0.03)
    elif g == "coing":
        vs = tour(x, [(0, 0.03), (0.15, 0), (0.22, 0.14), (0.16, 0.27), (0.13, 0.35), (0.05, 0.4), (0, 0.37)], 10)
        for v in vs:
            k_ = 1 + 0.09 * math.cos(math.atan2(v.co.y, v.co.x) * 5)
            v.co.x *= k_
            v.co.y *= k_
        queue(0.36)
    elif g in ("melon", "pasteque"):
        for dx, ry in ((-0.12, -0.45), (0.15, 0.4)):
            av = groupe(k)
            if g == "melon":
                pts = [(math.cos(math.pi + i / 8 * math.pi) * 0.26, math.sin(math.pi + i / 8 * math.pi) * 0.26, 0) for i in range(9)]
                tube(y, [(p[0], 0, p[1] + 0.02) for p in pts], lambda u: 0.035 + 0.02 * math.sin(u * math.pi), 6)
                tube(x, [(p[0] * 0.86, 0, p[1] * 0.7 + 0.06) for p in pts], lambda u: 0.02 + 0.065 * math.sin(u * math.pi), 6, 0.7)
            else:
                tour(x, [(0, -0.05), (0.1, -0.05), (0.1, 0.05), (0, 0.05)], 3, echelle=(0.1, 1, 1))
                vs = boite(x, (0, 0, 0), (0.001, 0.001, 0.001))
                for v in vs:
                    v.co = V((0, 0, 0))
                pts = [(0, 0.24)] + [(math.sin(t) * 0.33, 0.24 - math.cos(t) * 0.33) for t in (-0.6, -0.2, 0.2, 0.6)]
                from base import Objet
                pl = Objet.plaque(x, [pts[0]] + pts[1:], 0.11)
                for v in pl:
                    v.co = V((v.co.x, 0.055 - v.co.z, v.co.y))
                tube(y, [(p[0], 0, p[1] - 0.02) for p in pts[1:]], 0.06, 6)
                for sx, sz in ((-0.07, 0.04), (0.07, 0.05), (0.0, 0.12)):
                    feuille(y, (sx, -0.062, sz), (0, 0, 1), 0.07, 0.04, 0.015)
            bouger(depuis(k, av), (dx, 0, 0.22 if g == "melon" else 0.08), (0, ry, 0))
    elif g == "kaki":
        tour(x, [(0, 0.02), (0.18, 0), (0.24, 0.12), (0.2, 0.25), (0.08, 0.29), (0, 0.27)], 8)
        for i in range(4):
            an = i / 4 * TAU + 0.6
            d = V((math.cos(an), math.sin(an), 0))
            feuille(y, (0, 0, 0.29), d + V((0, 0, 0.12)), 0.22, 0.18, 0.03, face=(0, 0, 1))
        queue(0.27, False)


# ================================================================ vaisselle
def plat(k, m, niveau, rx=1.15, ry=0.8, deco=None):
    """Support d'un mets. niveau 0 planche de bois, 1 planche cerclée, 2 étain, 3 argent à anses, 4 or festonné.
    Rend la hauteur du dessus."""
    d = k.part(deco) if deco else m
    if niveau <= 1:
        tour(m, [(0.97, 0), (1.0, 0.04), (1.0, 0.11), (0.95, 0.14), (0, 0.14)], 16, echelle=(rx, ry, 1))
        boite(m, (rx + 0.14, 0, 0.07), (0.42, 0.26, 0.1), biseau=0.03)
        if niveau == 1:
            anneau(d, (0, 0, 0.08), rx * 1.005, 0.04, n=20, cotes=4, ry=ry / rx)
            anneau(d, (rx + 0.3, 0, 0.14), 0.1, 0.03, n=10, cotes=4)
        return 0.14
    tour(m, [(0.62, 0), (0.66, 0.06), (1.0, 0.15), (1.05, 0.2), (0.96, 0.19), (0.82, 0.13), (0, 0.13)], 18, echelle=(rx, ry, 1))
    if niveau >= 3:
        for s in (-1, 1):
            tube(m, [(s * rx * 0.98, -0.22, 0.17), (s * (rx + 0.24), -0.14, 0.22), (s * (rx + 0.24), 0.14, 0.22),
                     (s * rx * 0.98, 0.22, 0.17)], 0.045, 5)
    if niveau >= 4:
        for i in range(14):
            an = (i + 0.5) / 14 * TAU
            bille(d, (math.cos(an) * rx * 1.06, math.sin(an) * ry * 1.06, 0.2), 0.065, 5)
    return 0.13


MATIERE_PLAT = [(BOIS, "satin"), (BOIS_SOMBRE, "satin"), (ETAIN, "metal"), (ARGENT, "metal"), (OR, "metal")]
DECO_PLAT = [None, (FER, "metal"), None, None, (OR, "metal")]


# ================================================================ poêlées
@forme("poelee")
def poelee(k):
    t = k.s["palier"]  # 0 à 7
    nom = k.s["champignon"]
    chap, pied, lueur = k.s["teintes"]
    metal = (FER, FER, FER, FER, CUIVRE, CUIVRE, CUIVRE, CUIVRE)[t]
    m = k.part("C", metal, "metal")
    k.part("A", chap, "lueur" if lueur else "satin")
    k.part("B", pied, "satin")
    h = 0.34 if t >= 2 else 0.3
    tour(m, [(0.72, 0), (0.82, 0.05), (0.99, h), (1.06, h + 0.02), (0.94, h + 0.02), (0.8, 0.16), (0, 0.16)], 18)
    tube(m, [(0.95, 0, h - 0.05), (1.5, 0, h + 0.1), (1.95, 0, h + 0.2)], lambda u: 0.1 + 0.02 * u, 6, 0.55)
    if t >= 1:
        anneau(m, (2.02, 0, h + 0.22), 0.11, 0.035, (-0.2, 0, 1), 10, 4)
    if t >= 2:
        for s in (-0.16, 0.16):
            bille(m, (0.97, s, h - 0.03), 0.055, 5)
    if t >= 3:
        anneau(m, (0, 0, h + 0.02), 1.06, 0.04, n=18, cotes=4)
    if t >= 4:
        tube(m, [(-0.95, -0.28, h - 0.02), (-1.3, -0.16, h + 0.08), (-1.3, 0.16, h + 0.08), (-0.95, 0.28, h - 0.02)], 0.055, 5)
    if t >= 6:
        perles(m, 12, 0.93, h - 0.07, 0.055, 0.2)
    if t >= 7:
        for s in (-0.2, 0.2):
            gemme(m, (1.35, s * 0.6, h + 0.12), 0.07, 0.1, 4)
    places = ((-0.43, -0.3, 1.35, -0.3, 0.45), (0.42, -0.22, 1.2, 1.5, -0.55), (0.05, 0.36, 1.45, 0.4, 0.15))
    for x, y, s, rz, ry in places:
        pose(k, lambda: champignon(k, nom), (x, y, 0.17), s, rz, ry)
    for i in range(4):
        an = i * 1.7 + 0.5
        feuille(k.part("B"), (math.cos(an) * 0.62, math.sin(an) * 0.55, 0.19), (math.cos(an + 2), math.sin(an + 2), 0), 0.2, 0.09,
                face=(0, 0, 1))


# ================================================================ soupes
def bol(k, niveau, m, deco):
    """Récipient à soupe. Rend (hauteur du bouillon, rayon du bouillon)."""
    if niveau <= 1:  # bol de bois
        tour(m, [(0.46, 0), (0.52, 0.08), (0.84, 0.36), (0.93, 0.66), (0.84, 0.68), (0.76, 0.52), (0, 0.5)], 14)
        if niveau == 1:
            anneau(deco, (0, 0, 0.52), 0.9, 0.045, n=18, cotes=4)
        return 0.55, 0.79
    if niveau <= 3:  # écuelle de terre à oreilles
        tour(m, [(0.56, 0), (0.64, 0.08), (0.96, 0.3), (1.02, 0.55), (0.92, 0.57), (0.84, 0.42), (0, 0.4)], 16)
        for s in (-1, 1):
            tube(m, [(s * 0.96, -0.22, 0.46), (s * 1.26, -0.13, 0.52), (s * 1.26, 0.13, 0.52), (s * 0.96, 0.22, 0.46)], 0.07, 5)
        anneau(deco, (0, 0, 0.36), 0.995, 0.035, n=20, cotes=4)
        if niveau == 3:
            perles(deco, 12, 1.02, 0.46, 0.05)
        return 0.45, 0.87
    if niveau <= 5:  # bol de céramique sur pied
        tour(deco, [(0.46, 0), (0.5, 0.07), (0.32, 0.12), (0.34, 0.18), (0, 0.18)], 14)
        tour(m, [(0.3, 0.16), (0.74, 0.3), (0.95, 0.58), (0.98, 0.8), (0.89, 0.82), (0.82, 0.66), (0, 0.64)], 16)
        anneau(deco, (0, 0, 0.81), 0.935, 0.045, n=20, cotes=4)
        if niveau == 5:
            for i in range(10):
                an = i / 10 * TAU
                gemme(deco, (math.cos(an) * 0.93, math.sin(an) * 0.93, 0.55), 0.075, 0.09, 4)
        return 0.68, 0.84
    # soupière dorée, anses en crosse
    tour(deco, [(0.56, 0), (0.6, 0.08), (0.3, 0.15), (0.36, 0.25), (0, 0.25)], 14)
    tour(m, [(0.3, 0.22), (0.82, 0.4), (1.02, 0.68), (0.9, 0.9), (0.96, 1.0), (0.86, 1.02), (0.8, 0.84), (0, 0.82)], 16)
    anneau(deco, (0, 0, 1.0), 0.93, 0.05, n=20, cotes=4)
    anneau(deco, (0, 0, 0.65), 1.02, 0.03, n=20, cotes=4)
    for s in (-1, 1):
        tube(deco, [(s * 0.93, 0, 0.62), (s * 1.3, 0, 0.66), (s * 1.34, 0, 0.98), (s * 1.12, 0, 1.06), (s * 1.08, 0, 0.9)], 0.065, 5)
    if niveau >= 6:
        perles(deco, 12, 0.93, 1.05, 0.05)
    return 0.87, 0.82


@forme("soupe")
def soupe(k):
    t = k.s["palier"]  # 0 à 6
    nom = k.s["legume"]
    bouillon, chair, vert, genre = LEGUMES[nom]
    rec, deco = ((BOIS, BOIS_SOMBRE), (BOIS, FER), (TERRE, CREME), (TERRE, CREME), (CERAMIQUE, EMAIL_BLEU),
                 (CERAMIQUE, OR), (CERAMIQUE, OR))[t]
    # A = récipient, B = bouillon et chair, C = vert et ornements
    k.part("A", rec, "satin")
    k.part("B", bouillon, "satin")
    k.part("C", vert, "satin")
    ornement = k.part("A")
    z, r = bol(k, t, k.part("A"), k.part("C") if t in (0, 1, 2, 3) else ornement)
    b, c = k.part("B"), k.part("C")
    tour(b, [(r, z - 0.06), (r * 0.97, z), (0, z + 0.015)], 16)
    for i in range(7):
        an = i * 2.4 + len(nom)
        x, y = math.cos(an) * r * (0.25 + 0.09 * i), math.sin(an) * r * (0.25 + 0.09 * i) - 0.05
        if genre in ("racine", "salsifis", "concombre", "tige"):
            anneau(c if genre in ("concombre", "tige") else b, (x, y, z + 0.035), 0.085, 0.035, n=8, cotes=4)
        elif genre in ("pomme_feuilles", "epinard", "laitue", "celeri", "fenouil"):
            feuille(c, (x, y, z + 0.035), (math.cos(an * 3), math.sin(an * 3), 0), 0.24, 0.14, face=(0, 0, 1))
        elif genre in ("oignon", "poivron"):
            anneau(c, (x, y, z + 0.03), 0.11, 0.022, n=8, cotes=3)
        elif genre in ("haricot", "pois", "feve", "lentille"):
            bille(c, (x, y, z + 0.02), (0.075, 0.06, 0.045), 6)
        else:
            boite(c, (x, y, z + 0.02), (0.11, 0.11, 0.09), (0.2, 0.2, an))
    # le légume entier, posé devant le récipient : c'est lui qui nomme la soupe
    av = groupe(k)
    legume(k, nom, "B", "C")
    bouger(depuis(k, av), (0.82, -0.92, 0), (0, 0.12, 0), 1.45)


@forme("tarte")
def tarte(k):
    t = k.s["palier"]  # 0 à 7
    nom = k.s["fruit"]
    k.part("A", PATE if t < 4 else (232, 170, 80), "satin")
    k.part("B", FRUITS[nom][0], "brillant")
    k.part("C", (242, 222, 170) if FRUITS[nom][1] in ("fraise", "baies", "sureau", "grappes_fines", "grains", "grappe") else (110, 140, 70), "satin")
    a, b, c = k.part("A"), k.part("B"), k.part("C")
    z0 = 0.0
    if t >= 6:  # grand service : tarte sur pied
        tour(c, [(0.66, 0), (0.6, 0.08), (0.2, 0.14), (0.16, 0.34), (1.18, 0.44), (1.2, 0.5), (0, 0.48)], 16)
        z0 = 0.48
    if t <= 1:  # galette rustique, bord replié à la main
        tour(a, [(0.82, 0), (1.0, 0.1), (0.98, 0.2), (0, 0.2)], 14, (0, 0, z0))
        for i in range(9 if t == 0 else 11):
            an = i / (9 if t == 0 else 11) * TAU
            vs = boule(a, (0, 0, 0), (0.17, 0.28, 0.12), 1, 0.12, i)
            bouger(vs, (math.cos(an) * 0.84, math.sin(an) * 0.84, z0 + 0.23), (0, 0, an))
    else:
        tour(a, [(0.86, 0), (0.94, 0.04), (1.05, 0.3), (0.96, 0.34), (0.9, 0.24), (0, 0.24)], 18, (0, 0, z0))
        n = 14 + 2 * (t % 2)
        for i in range(n):
            an = i / n * TAU
            bille(a, (math.cos(an) * 1.0, math.sin(an) * 1.0, z0 + 0.33), 0.105, 5)
    z = z0 + 0.22
    tour(b, [(0.86, z - 0.02), (0.82, z + 0.04), (0, z + 0.07)], 14)
    if t in (4, 5):  # croisillons sur le pourtour
        for d in (-0.52, 0.52):
            for axe in (0, 1):
                l = math.sqrt(0.93 ** 2 - d * d)
                p0 = (-l, d, z + 0.11) if axe == 0 else (d, -l, z + 0.13)
                p1 = (l, d, z + 0.11) if axe == 0 else (d, l, z + 0.13)
                tube(a, [p0, p1], 0.055, 4, 0.7)
    if t >= 5:
        for i in range(10):
            an = (i + 0.5) / 10 * TAU
            bille(c, (math.cos(an) * 0.78, math.sin(an) * 0.78, z + 0.07), 0.08, 5)
    if t == 7:
        for i in range(10):
            an = i / 10 * TAU
            gemme(c, (math.cos(an) * 1.19, math.sin(an) * 1.19, 0.47), 0.09, 0.11, 4)
    pose(k, lambda: fruit(k, nom), (-0.08, -0.14, z + 0.05), 1.75)
    for i in range(3):
        an = i * 2.1 + 0.9
        bille(b, (math.cos(an) * 0.66, math.sin(an) * 0.66, z + 0.09), (0.11, 0.11, 0.08), 6)


# ================================================================ rôtis et brochettes
# animal : (chair, repère, couleur du repère, pièce)
BETES = {
    "sanglier": ((138, 70, 48), "defenses", (240, 228, 196), "cotes"), "cerf": ((142, 60, 46), "bois", (178, 134, 86), "gigot"),
    "biche": ((158, 80, 56), "oreilles", (196, 144, 96), "gigot"), "lapin": ((204, 138, 84), "oreilles_longues", (222, 206, 184), "ficele"),
    "lievre": ((172, 104, 64), "oreilles_longues", (164, 122, 82), "ficele"), "renard_roux": ((164, 80, 50), "queue", (222, 106, 34), "ficele"),
    "loup_gris": ((120, 62, 48), "queue", (130, 134, 142), "gigot"), "ours_brun": ((106, 52, 36), "griffes", (232, 218, 180), "cotes"),
    "blaireau": ((148, 82, 60), "queue", (70, 70, 74), "ficele"), "chevre_sauvage": ((168, 92, 58), "cornes", (206, 190, 160), "gigot"),
    "mouflon": ((150, 76, 50), "cornes_enroulees", (172, 140, 100), "gigot"), "bouquetin": ((140, 70, 52), "cornes_longues", (120, 96, 70), "gigot"),
    "daim": ((160, 72, 56), "bois", (224, 196, 150), "cotes"), "elan": ((122, 54, 40), "bois_plats", (150, 108, 70), "cotes"),
    "bison": ((112, 48, 36), "cornes", (64, 52, 46), "cotes"), "aurochs": ((100, 40, 34), "cornes_longues", (236, 222, 190), "cotes"),
    "mouton_sauvage": ((176, 100, 66), "cornes_enroulees", (232, 224, 204), "gigot"), "cheval_sauvage": ((132, 52, 44), "queue", (96, 62, 40), "gigot"),
    "ecureuil": ((186, 112, 66), "queue", (184, 80, 40), "ficele"), "belette": ((194, 126, 82), "queue", (212, 160, 100), "ficele"),
    "herisson": ((160, 102, 70), "piquants", (130, 104, 80), "ficele"), "putois": ((150, 92, 66), "queue", (46, 38, 36), "ficele"),
    "lynx": ((170, 90, 58), "oreilles_pinceaux", (204, 164, 110), "gigot"), "puma": ((150, 66, 44), "griffes", (206, 164, 108), "gigot"),
    "faisan": ((212, 140, 62), "plumes", (178, 78, 40), "volaille"), "perdrix": ((222, 156, 78), "plumes", (156, 136, 120), "volaille"),
    "canard_colvert": ((190, 108, 48), "plumes", (44, 130, 96), "volaille"), "oie_sauvage": ((206, 130, 56), "plumes", (172, 176, 184), "volaille"),
    "corbeau": ((150, 82, 52), "plumes", (42, 42, 62), "volaille"), "buse": ((168, 96, 50), "plumes", (132, 88, 50), "volaille"),
    "faucon": ((178, 100, 54), "plumes", (100, 120, 150), "volaille"), "aigle": ((158, 86, 44), "plumes", (100, 66, 40), "volaille"),
    "hibou": ((170, 104, 60), "plumes", (198, 164, 112), "volaille"), "pigeon_ramier": ((216, 146, 82), "plumes", (130, 140, 186), "volaille"),
    "heron_cendre": ((196, 126, 70), "plumes", (120, 146, 166), "volaille"), "mouette": ((226, 168, 98), "plumes", (246, 246, 240), "volaille"),
    "dinde_sauvage": ((196, 112, 46), "plumes", (130, 60, 46), "volaille"), "grue": ((188, 112, 60), "plumes", (214, 214, 220), "volaille"),
    "vautour": ((140, 78, 50), "plumes", (112, 100, 92), "volaille"), "cigogne": ((200, 124, 64), "plumes", (240, 100, 70), "volaille"),
}


def repere(k, genre, bm, base_=(0, 0, 0), t=1.0):
    """Pique décorative qui nomme la bête : plumes, cornes, oreilles, queue..."""
    o = V(base_)
    tube(bm, [o, o + V((0, 0, 0.42 * t))], 0.028 * t, 5)
    h = o + V((0, 0, 0.4 * t))

    def P(x, z, y=0.0):
        return h + V((x, y, z)) * t
    if genre == "plumes":
        for s, lg, lr in ((-0.55, 0.55, 0.17), (0.05, 0.72, 0.21), (0.6, 0.5, 0.16)):
            feuille(bm, P(0, -0.02), (s, 0, 1), lg * t, lr * t, 0.03)
    elif genre in ("cornes", "cornes_longues", "cornes_enroulees", "defenses"):
        bille(bm, P(0, 0), 0.1 * t, 6)
        for s in (-1, 1):
            if genre == "cornes":
                pts = [P(0, 0), P(s * 0.27, 0.04), P(s * 0.32, 0.3)]
            elif genre == "cornes_longues":
                pts = [P(0, 0), P(s * 0.34, 0.12), P(s * 0.46, 0.4), P(s * 0.36, 0.66)]
            elif genre == "defenses":
                pts = [P(0, -0.02), P(s * 0.26, -0.1), P(s * 0.36, 0.08), P(s * 0.3, 0.3)]
            else:
                pts = [P(s * (0.2 - 0.2 * math.cos(u / 8 * 4.6) * (1 - u / 14) + 0.02), 0.06 + 0.22 * math.sin(u / 8 * 4.6) * (1 - u / 14))
                       for u in range(9)]
            tube(bm, pts, lambda u: 0.08 * t * (1 - u * 0.85), 6)
    elif genre in ("bois", "bois_plats"):
        for s in (-1, 1):
            tube(bm, [P(0, 0), P(s * 0.22, 0.2), P(s * 0.28, 0.55)], lambda u: 0.05 * t * (1 - u * 0.7), 5)
            if genre == "bois":
                tube(bm, [P(s * 0.17, 0.14), P(s * 0.42, 0.28)], lambda u: 0.035 * t * (1 - u * 0.7), 4)
                tube(bm, [P(s * 0.24, 0.33), P(s * 0.1, 0.5)], lambda u: 0.03 * t * (1 - u * 0.7), 4)
            else:
                for a in (-0.1, 0.35, 0.8, 1.25):
                    feuille(bm, P(s * 0.23, 0.26), (s * math.sin(a), 0, math.cos(a)), 0.36 * t, 0.17 * t, 0.04)
    elif genre in ("oreilles", "oreilles_longues", "oreilles_pinceaux"):
        bille(bm, P(0, 0.04), (0.14 * t, 0.1 * t, 0.12 * t), 7)
        lg = 0.55 if genre == "oreilles_longues" else 0.32
        for s in (-1, 1):
            d = (s * (0.25 if genre == "oreilles_longues" else 0.6), 0, 1)
            feuille(bm, P(s * 0.06, 0.1), d, lg * t, 0.17 * t, 0.05 * t)
            if genre == "oreilles_pinceaux":
                feuille(bm, P(s * 0.22, 0.34), (s * 0.5, 0, 1), 0.24 * t, 0.05 * t)
    elif genre == "queue":
        tube(bm, [P(0, -0.04), P(0.14, 0.14), P(0.1, 0.36), P(-0.08, 0.48)],
             lambda u: (0.04 + 0.13 * math.sin(min(1, u * 1.15) * math.pi) ** 0.8) * t * (1 if u < 0.99 else 0.3), 8)
    elif genre == "griffes":
        boule(bm, P(0, 0.08), 0.15 * t, 1, 0.08)
        for x in (-0.19, -0.065, 0.065, 0.19):
            bille(bm, P(x * 0.9, 0.24), 0.07 * t, 5)
            tube(bm, [P(x, 0.27), P(x * 1.2, 0.38), P(x * 1.45, 0.43)], lambda u: 0.04 * t * (1 - u), 4)
    elif genre == "piquants":
        boule(bm, P(0, 0.12), 0.15 * t, 1)
        for i in range(16):
            z = 1 - (i + 0.5) / 9
            r = math.sqrt(max(0, 1 - z * z))
            d = V((r * math.cos(i * 2.4), r * math.sin(i * 2.4), z))
            tube(bm, [P(0, 0.12) + d * 0.1 * t, P(0, 0.12) + d * 0.3 * t], lambda u: 0.035 * t * (1 - u), 3)


def pain(bm, c, r, rz=0.0):
    vs = boule(bm, (0, 0, 0), r, 1, 0.08, c[0])
    for v in vs:
        v.co.z = max(v.co.z, -r[2] * 0.4)
    bouger(vs, (c[0], c[1], c[2] + r[2] * 0.4), (0, 0, rz))


@forme("roti")
def roti(k):
    t = k.s["palier"]  # 0 à 4
    chair, genre, coul, piece = BETES[k.s["bete"]]
    m = k.part("A", *MATIERE_PLAT[t])
    v = k.part("B", chair, "brillant")
    c = k.part("C", coul, "satin")
    z = plat(k, m, t, 1.15, 0.85, "A")
    os_ = k.part("A")
    if piece == "gigot":
        av = groupe(k)
        tour(v, [(0, -0.72), (0.34, -0.6), (0.5, -0.25), (0.44, 0.12), (0.2, 0.5), (0.13, 0.68), (0, 0.7)], 11)
        tube(c, [(0, 0, 0.6), (0, 0, 1.05)], 0.085, 7)
        for s in (-1, 1):
            bille(c, (s * 0.075, 0, 1.09), 0.1, 6)
        anneau(c, (0, 0, 0.6), 0.15, 0.055, n=10, cotes=5)
        for h in (-0.3, 0.05):
            anneau(v, (0, 0, h), 0.48 if h < 0 else 0.45, 0.04, n=12, cotes=4)
        bouger(depuis(k, av), (-0.14, 0.02, z + 0.45), (0, 1.3, 0.15))
    elif piece == "cotes":
        av = groupe(k)
        for i in range(5):
            x = -0.56 + i * 0.28
            boule(v, (x, 0.04, 0.3), (0.19, 0.38 - abs(i - 2) * 0.025, 0.31), 1, 0.05, i)
            tube(c, [(x, -0.1, 0.45), (x + 0.02, -0.34, 0.77), (x + 0.03, -0.3, 0.98)], 0.06, 6)
            bille(c, (x + 0.03, -0.3, 1.0), 0.08, 5)
        bouger(depuis(k, av), (-0.05, 0.08, z - 0.04), (0, 0, 0.15))
    elif piece == "volaille":
        boule(v, (-0.08, 0, z + 0.34), (0.66, 0.46, 0.4), 2, 0.04, 1)
        for s in (-1, 1):
            vs = boule(v, (0, 0, 0), (0.36, 0.17, 0.18), 1)
            bouger(vs, (0.42, s * 0.42, z + 0.36), (0, -0.5, -s * 0.2))
            tube(c, [(0.66, s * 0.39, z + 0.52), (0.94, s * 0.34, z + 0.72)], 0.055, 6)
            bille(c, (0.95, s * 0.34, z + 0.73), 0.09, 5)
            vs = boule(v, (0, 0, 0), (0.34, 0.11, 0.13), 1)
            bouger(vs, (-0.2, s * 0.45, z + 0.28), (0, 0.25, s * 0.25))
    else:  # rôti roulé ficelé
        av = groupe(k)
        tour(v, [(0, -0.82), (0.3, -0.8), (0.42, -0.62), (0.45, 0), (0.42, 0.62), (0.3, 0.8), (0, 0.82)], 12)
        for h in (-0.55, -0.18, 0.18, 0.55):
            anneau(c, (0, 0, h), 0.455, 0.032, n=12, cotes=4)
        for r in (0.13, 0.27):
            anneau(c, (0, 0, -0.815 + r * 0.06), r, 0.025, n=10, cotes=4)
        bouger(depuis(k, av), (-0.08, 0, z + 0.4), (0, math.pi / 2, 0.2))
    # garniture et repère de la bête
    for i in range(3 + t):
        an = -2.6 + i * 0.5
        x, y = math.cos(an) * 0.92, math.sin(an) * 0.66
        feuille(c if i % 2 else v, (x, y, z + 0.04), (math.cos(an + 1.8), math.sin(an + 1.8), 0.25), 0.3, 0.14, face=(0, 0, 1))
    pose(k, lambda: repere(k, genre, k.part("C"), t=1.15), (0.72 if piece != "volaille" else 0.05, 0.42, z + (0.0 if piece != "volaille" else 0.5)))


def morceau(k, genre, bm, c, i, t):
    """Un morceau de viande sur la pique."""
    if genre == "volaille":
        boule(bm, c, (0.25, 0.3, 0.29), 1, 0.1, i * 3)
    elif genre == "cotes":
        boite(bm, c, (0.42, 0.48, 0.48), (0.3 * (i % 2) - 0.15, 0.15, 0.1 * i), 0.1)
    elif genre == "gigot":
        boite(bm, c, (0.42, 0.4, 0.44), (0.7 + 0.2 * i, 0.1 * (i % 2), 0.1), 0.09)
    else:
        for dx in (-0.1, 0.1):
            tour_y = tour(bm, [(0, -0.09), (0.23, -0.08), (0.27, 0), (0.23, 0.08), (0, 0.09)], 9)
            bouger(tour_y, (c[0] + dx, c[1], c[2]), (0, math.pi / 2 + 0.2 * dx, 0))


@forme("brochette")
def brochette(k):
    t = k.s["palier"]  # 0 à 4
    chair, genre, coul, piece = BETES[k.s["bete"]]
    matiere = [(BOIS, "satin"), (FER, "metal"), (LAITON, "metal"), (ARGENT, "metal"), (OR, "metal")][t]
    m = k.part("A", *matiere)
    v = k.part("B", chair, "brillant")
    c = k.part("C", coul, "satin")
    av = groupe(k)
    nb = 2 if t >= 3 else 1
    for r in range(nb):
        dy, dz = (0.0, 0.0) if nb == 1 else ((-0.3, -0.36) if r == 0 else (0.3, 0.38))
        a2 = groupe(k)
        tube(m, [(-1.3, 0, 0), (1.05, 0, 0), (1.3, 0, 0)], lambda u: 0.085 if u < 0.6 else 0.015, 6)
        for i in range(3):
            x = -0.66 + i * 0.66
            a3 = groupe(k)
            morceau(k, piece, v, (x, 0, 0), i + r, t)
            bouger(depuis(k, a3), ech=(1.1, 1.3, 1.3), pivot=(x, 0, 0), pos=(x, 0, 0))
            if i < 2:
                tour_x = tour(c, [(0, -0.055), (0.2, -0.05), (0.2, 0.05), (0, 0.055)], 8)
                bouger(tour_x, (x + 0.33, 0, 0), (0, math.pi / 2, 0.15))
        # pommeau : simple nœud, anneau, boule, anneau double, joyau
        if t == 0:
            bille(m, (-1.3, 0, 0), 0.09, 6)
        else:
            anneau(m, (-1.47, 0, 0), 0.17, 0.045, (0, 1, 0), 12, 5)
        if t >= 2:
            bille(m, (-1.15, 0, 0), 0.14, 7)
            anneau(m, (-0.99, 0, 0), 0.11, 0.04, (1, 0, 0), 10, 4)
        if t >= 4:
            gemme(m, (-1.47, 0, 0), 0.13, 0.13, 6)
        bouger(depuis(k, a2), (0, dy, dz))
    bouger(depuis(k, av), (0, 0, 0.9), (0, -0.55, -0.12))
    pose(k, lambda: repere(k, genre, k.part("C"), t=1.5), (0.75, -0.4, -0.3))


# ================================================================ repas de base
@forme("pain_cuit")
def pain_cuit(k):
    m = k.part("A", (204, 138, 66), "satin")
    b = k.part("B", (246, 222, 164), "mat")
    c = k.part("C", (222, 180, 90), "satin")
    vs = boule(m, (0, 0, 0), (1.0, 0.72, 0.62), 2, 0.04, 2)
    for v in vs:
        v.co.z = max(v.co.z, -0.25)
    bouger(vs, (0, 0, 0.25))
    for x in (-0.45, 0.02, 0.48):
        pts = [(x - 0.1 + 0.24 * u, -0.46 + 0.92 * u) for u in (0, 0.25, 0.5, 0.75, 1)]
        tube(b, [(px, py, 0.25 + 0.63 * math.sqrt(max(0.02, 1 - (px / 1.0) ** 2 - (py / 0.72) ** 2))) for px, py in pts],
             lambda u: 0.085 * math.sin(u * math.pi) + 0.012, 6)
    for s, x in ((-1, 0.9), (1, 1.05)):
        tube(c, [(x, -0.65, 0.04), (x + s * 0.12, -0.2, 0.05), (x + s * 0.2, 0.55, 0.05)], 0.022, 4)
        for i in range(4):
            for q in (-1, 1):
                feuille(c, (x + s * (0.12 + 0.02 * i), -0.2 + i * 0.2, 0.06), (q * 0.6, 1, 0), 0.24, 0.1, face=(0, 0, 1))


@forme("ragout")
def ragout(k):
    m = k.part("A", FER, "metal")
    s = k.part("B", (170, 84, 40), "brillant")
    c = k.part("C", (232, 140, 50), "satin")
    for i in range(3):
        an = i / 3 * TAU - 1.57
        tube(m, [(math.cos(an) * 0.5, math.sin(an) * 0.5, 0.3), (math.cos(an) * 0.7, math.sin(an) * 0.7, 0)], 0.09, 6)
    tour(m, [(0.4, 0.15), (0.82, 0.32), (0.98, 0.68), (0.88, 1.02), (0.96, 1.14), (0.84, 1.16), (0.8, 1.02), (0, 1.0)], 16)
    for sx in (-1, 1):
        anneau(m, (sx * 1.0, 0, 0.86), 0.19, 0.045, (0, 1, 0), 10, 5)
    tour(s, [(0.83, 0.98), (0.8, 1.06), (0, 1.09)], 16)
    for i in range(7):
        an = i * 2.4
        r = 0.15 + i * 0.08
        x, y = math.cos(an) * r, math.sin(an) * r
        if i % 3 == 0:
            boite(c, (x, y, 1.1), (0.2, 0.2, 0.16), (0.3, 0.2, an), 0.04)
        elif i % 3 == 1:
            boule(s, (x, y, 1.1), (0.17, 0.15, 0.12), 1, 0.2, i)
        else:
            bille(c, (x, y, 1.11), (0.13, 0.13, 0.06), 7)
    tube(c, [(0.3, 0, 1.05), (0.78, -0.1, 1.45), (1.12, -0.16, 1.72)], 0.07, 6)
    bille(c, (1.13, -0.16, 1.74), 0.1, 6)


@forme("festin")               # plateau : volaille, pain, pommes et gobelet
def festin(k):
    m = k.part("A", BOIS, "satin")
    v = k.part("B", (196, 100, 44), "brillant")
    c = k.part("C", (224, 176, 100), "satin")
    z = plat(k, m, 1, 1.45, 1.0, "A")
    boule(v, (-0.15, -0.1, z + 0.3), (0.56, 0.4, 0.34), 2, 0.04, 1)
    for s in (-1, 1):
        vs = boule(v, (0, 0, 0), (0.3, 0.15, 0.16), 1)
        bouger(vs, (0.26, -0.1 + s * 0.36, z + 0.34), (0, -0.5, -s * 0.2))
        tube(c, [(0.46, -0.1 + s * 0.33, z + 0.48), (0.7, -0.1 + s * 0.3, z + 0.66)], 0.05, 5)
    pain(c, (-0.78, 0.4, z), (0.44, 0.34, 0.34), 0.4)
    pain(c, (-0.2, 0.55, z), (0.3, 0.26, 0.24), -0.3)
    tour(m, [(0.24, z), (0.1, z + 0.08), (0.08, z + 0.34), (0.27, z + 0.45), (0.3, z + 0.85), (0.24, z + 0.85), (0.22, z + 0.72),
             (0, z + 0.72)], 12, (0.72, 0.38, 0))
    for x, y in ((0.82, -0.45), (1.05, -0.12), (-0.95, -0.4)):
        bille(v, (x, y, z + 0.17), 0.18, 8)
        feuille(m, (x, y, z + 0.32), (0.4, -0.2, 1), 0.2, 0.1)


@forme("banquet")              # grand service à deux étages, rôti sous les chandelles
def banquet(k):
    m = k.part("A", OR, "metal")
    v = k.part("B", (170, 66, 44), "brillant")
    c = k.part("C", (246, 214, 130), "satin")
    z = plat(k, m, 4, 1.4, 1.0, "A")
    av = groupe(k)
    tour(v, [(0, -0.62), (0.3, -0.52), (0.43, -0.2), (0.38, 0.12), (0.16, 0.45), (0.1, 0.6), (0, 0.62)], 10)
    tube(c, [(0, 0, 0.55), (0, 0, 0.9)], 0.07, 6)
    for s in (-1, 1):
        bille(c, (s * 0.06, 0, 0.93), 0.08, 5)
    bouger(depuis(k, av), (-0.5, -0.35, z + 0.36), (0, 1.3, 0.2))
    for x, y, s in ((0.5, -0.45, 1.0), (0.9, -0.1, 0.85)):
        pain(c, (x, y, z), (0.32 * s, 0.26 * s, 0.26 * s), x)
    tube(m, [(0.1, 0.3, z), (0.1, 0.3, z + 0.9)], 0.08, 7)
    tour(m, [(0.14, z + 0.8), (0.62, z + 0.9), (0.66, z + 0.97), (0, z + 0.96)], 14, (0.1, 0.3, 0))
    for i, (dx, dy) in enumerate(((-0.32, -0.1), (0.0, -0.3), (0.32, -0.08), (0.05, 0.2))):
        bille(v if i % 2 else c, (0.1 + dx, 0.3 + dy, z + 1.14), 0.19, 7)
    tube(m, [(0.1, 0.3, z + 0.95), (0.1, 0.3, z + 1.5)], 0.045, 6)
    gemme(m, (0.1, 0.3, z + 1.62), 0.13, 0.2, 6)
    for sx in (-1.1, -0.8):
        tube(c, [(sx, 0.42, z), (sx, 0.42, z + 0.55 + (sx + 1.1))], 0.07, 7)
        tour(v, [(0.04, 0), (0.07, 0.08), (0, 0.24)], 6, (sx, 0.42, z + 0.56 + (sx + 1.1)))
