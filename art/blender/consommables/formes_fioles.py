"""Potions et élixirs : huit flacons, un par palier (le palier se lit à la silhouette, au bouchon et à la monture),
et un brin de l'herbe au col (forme et couleur propres à chaque herbe)."""
import math

from mathutils import Vector

from outils import (ARGENT, BOIS, CIRE, ETAIN, LAITON, LIEGE, OR, TAU, V, anneau, bille, boite, boule, feuille,
                    forme, gemme, perles, teinte, tour, tube)

# herbe : (liquide, brin, genre de brin)
HERBES = {
    "sauge": ((126, 168, 130), (168, 190, 150), "feuilles"), "menthe": ((60, 196, 170), (70, 160, 80), "menthe"),
    "thym": ((170, 150, 80), (130, 140, 90), "aiguilles"), "romarin": ((70, 130, 160), (60, 110, 80), "aiguilles"),
    "camomille": ((236, 196, 70), (250, 246, 226), "marguerite"), "valeriane": ((200, 130, 170), (240, 200, 214), "ombelle"),
    "achillee": ((214, 190, 150), (248, 240, 220), "ombelle"), "plantain": ((140, 164, 60), (176, 146, 96), "epi"),
    "ortie": ((70, 140, 60), (88, 156, 60), "ortie"), "millepertuis": ((224, 120, 40), (248, 204, 40), "etoile"),
    "consoude": ((130, 100, 180), (156, 120, 190), "cloches"), "bardane": ((150, 100, 90), (170, 70, 130), "chardon"),
    "gentiane": ((56, 90, 200), (70, 100, 214), "cloches"), "arnica": ((240, 150, 30), (250, 178, 30), "marguerite"),
    "lavande": ((150, 120, 220), (140, 106, 196), "epi"), "melisse": ((170, 210, 90), (150, 196, 80), "menthe"),
    "verveine": ((190, 170, 220), (200, 180, 230), "epi"), "reine_des_pres": ((226, 214, 170), (246, 234, 190), "ombelle"),
    "pissenlit": ((250, 210, 40), (252, 220, 50), "houppe"), "trefle": ((90, 170, 100), (80, 150, 74), "trefle"),
    "fougere": ((40, 110, 90), (72, 130, 70), "fronde"), "ail_des_ours": ((196, 220, 170), (248, 250, 236), "houppe"),
    "belladone": ((90, 40, 110), (44, 30, 60), "baies"), "digitale": ((214, 80, 150), (224, 110, 170), "cloches"),
    "aconit": ((74, 60, 150), (90, 76, 170), "epi"), "mandragore": ((150, 80, 50), (200, 156, 100), "racine"),
    "lotus": ((240, 140, 170), (250, 190, 210), "lotus"), "sang_de_dragon_herbe": ((170, 24, 30), (200, 50, 36), "fronde"),
    "mousse_luisante": ((110, 240, 190), (130, 250, 170), "mousse"), "lichen_des_cimes": ((160, 200, 214), (196, 214, 196), "lichen"),
}


def brin(bm, genre, pied, t=1.0):
    """Brin d'herbe accroché en `pied`, tombant devant l'épaule du flacon (environ 0,9 de long)."""
    p = V(pied)
    bas = p + V((0.34, -0.14, 0.42)) * t
    tube(bm, [p + V((-0.06, 0.02, -0.14)), p, bas], 0.028 * t, 4)

    def q(a, dz=0.0):
        return p.lerp(bas, a) + V((0, -0.02, dz))
    if genre == "feuilles":
        for a, s in ((0.45, -1), (0.6, 1), (1.0, -0.3)):
            feuille(bm, q(a), (s * 0.7, -0.2, 0.7), 0.42 * t, 0.17 * t)
    elif genre == "menthe":
        for a in (0.4, 0.95):
            for s in (-1, 1):
                feuille(bm, q(a), (s, -0.2, 0.45 * (a + 0.3)), 0.32 * t, 0.22 * t)
        feuille(bm, q(1.0), (0.1, -0.2, 1), 0.24 * t, 0.16 * t)
    elif genre == "ortie":
        for a in (0.35, 0.65, 0.95):
            for s in (-1, 1):
                feuille(bm, q(a), (s, -0.1, -0.15), 0.34 * t, 0.13 * t)
    elif genre == "aiguilles":
        for i in range(12):
            a = 0.25 + i / 11 * 0.75
            s = -1 if i % 2 else 1
            feuille(bm, q(a), (s * 0.8, -0.3, 0.7), 0.24 * t, 0.075 * t)
    elif genre in ("marguerite", "etoile"):
        centres = [q(1.0), q(0.55) + V((-0.2, 0, 0.1))] + ([q(0.8) + V((0.22, 0, -0.1))] if genre == "etoile" else [])
        for c in centres:
            n = 8 if genre == "marguerite" else 5
            for i in range(n):
                a = i / n * TAU
                feuille(bm, c, (math.cos(a), -0.12, math.sin(a)), (0.2 if genre == "marguerite" else 0.19) * t, 0.09 * t)
            bille(bm, c + V((0, -0.05, 0)), 0.065 * t, 5)
    elif genre == "ombelle":
        c = q(1.0)
        for i in range(7):
            a = i / 6 * TAU
            d = V((0, 0, 0)) if i == 6 else V((math.cos(a) * 0.2, 0, math.sin(a) * 0.09))
            e = c + d * t + V((0, -0.04, 0.12))
            tube(bm, [c, e], 0.015 * t, 3)
            bille(bm, e, 0.075 * t, 5)
    elif genre == "epi":
        for i in range(10):
            a = i / 9
            s = math.sin(i * 2.4)
            bille(bm, q(0.45 + a * 0.75) + V((s * 0.06, 0, 0)), (0.08 - a * 0.04) * t, 5)
        feuille(bm, q(0.25), (-0.8, -0.2, 0.3), 0.3 * t, 0.1 * t)
    elif genre == "cloches":
        for a, s in ((0.5, -1), (0.75, 1), (1.0, -1)):
            c = q(a) + V((s * 0.13, -0.02, -0.02))
            tour(bm, [(0.11 * t, -0.15 * t), (0.075 * t, -0.04 * t), (0.05 * t, 0.04 * t), (0, 0.06 * t)], 6, c)
        feuille(bm, q(0.3), (0.9, -0.2, 0.4), 0.32 * t, 0.12 * t)
    elif genre == "chardon":
        for a, s in ((1.0, 0), (0.6, -1)):
            c = q(a) + V((s * 0.18, 0, 0.06))
            bille(bm, c, 0.12 * t, 6)
            for i in range(5):
                b = i / 4 * math.pi
                feuille(bm, c, (math.cos(b) * 0.6, -0.1, 1), 0.23 * t, 0.06 * t)
        feuille(bm, q(0.3), (0.9, -0.2, 0.2), 0.36 * t, 0.18 * t)
    elif genre == "houppe":
        c = q(1.0) + V((0, 0, 0.06))
        for i in range(14):
            z = 1 - (i + 0.5) / 7
            r = math.sqrt(max(0, 1 - z * z))
            d = V((r * math.cos(i * 2.4), r * math.sin(i * 2.4), z))
            feuille(bm, c, d, 0.19 * t, 0.07 * t)
        feuille(bm, q(0.35), (-0.9, -0.2, 0.3), 0.38 * t, 0.13 * t)
    elif genre == "trefle":
        for c, s in ((q(1.0), 1.0), (q(0.55) + V((-0.22, 0, 0.06)), 0.75)):
            for i in range(3):
                a = i / 3 * TAU + 1.57
                for d in (-0.28, 0.28):
                    feuille(bm, c, (math.cos(a + d), -0.1, math.sin(a + d)), 0.21 * t * s, 0.12 * t * s)
    elif genre == "fronde":
        for i in range(6):
            a = 0.3 + i * 0.13
            for s in (-1, 1):
                feuille(bm, q(a), (s * 0.9, -0.2, 0.45), (0.34 - i * 0.035) * t, 0.09 * t)
        feuille(bm, q(1.0), (0.4, -0.2, 0.8), 0.18 * t, 0.07 * t)
    elif genre == "baies":
        for d in ((0, 0, 0), (-0.19, 0, 0.02), (0.02, 0, -0.18)):
            bille(bm, q(0.95) + V(d) * t, 0.095 * t, 6)
        for s in (-1, 1):
            feuille(bm, q(0.9), (s * 0.6, -0.1, 0.8), 0.34 * t, 0.16 * t)
    elif genre == "racine":
        c = q(0.85)
        boule(bm, c, (0.14 * t, 0.11 * t, 0.17 * t), 1, 0.2)
        for x, z in ((-0.17, -0.25), (0.1, -0.3), (-0.02, -0.36)):
            tube(bm, [c, c + V((x * 0.5, 0, z * 0.6)) * t, c + V((x, 0, z)) * t], lambda u: 0.055 * t * (1 - u), 4)
        for s in (-0.6, 0, 0.6):
            feuille(bm, c + V((0, 0, 0.13)), (s, -0.1, 1), 0.3 * t, 0.11 * t)
    elif genre == "lotus":
        c = q(0.95) + V((0, -0.04, 0))
        for n, z, lg in ((6, 0.25, 0.3), (4, 0.9, 0.24)):
            for i in range(n):
                a = i / n * TAU + z
                feuille(bm, c, (math.cos(a), math.sin(a), z), lg * t, 0.13 * t, face=(0, 0, 1))
        bille(bm, c + V((0, 0, 0.07)), 0.07 * t, 5)
    elif genre in ("mousse", "lichen"):
        for i in range(8):
            a = i * 2.4
            c = q(0.7) + V((math.cos(a) * 0.17, 0, math.sin(a) * 0.14)) * t * (0.4 + i / 10)
            if genre == "mousse":
                boule(bm, c, 0.085 * t, 1, 0.35, i) if i < 3 else bille(bm, c, 0.07 * t, 5)
            else:
                for j in range(3):
                    b = a + j * 2.1
                    feuille(bm, c, (math.cos(b), -0.2, math.sin(b)), 0.16 * t, 0.09 * t)


# ---------------------------------------------------------------- flacons
def col(k, a, z, r=0.2, h=0.28, cotes=10):
    """Col évasé. Rend la hauteur de l'ouverture."""
    tour(a, [(r, z - 0.05), (r * 0.9, z + h * 0.6), (r * 1.18, z + h * 0.82), (r * 1.18, z + h), (0, z + h)], cotes)
    return z + h


def liege(bm, z, r=0.19):
    tour(bm, [(r * 0.85, z - 0.03), (r, z + 0.2), (r * 0.6, z + 0.24), (0, z + 0.24)], 8)


def ficelle(bm, z, r, n=1):
    for i in range(n):
        anneau(bm, (0, 0, z + i * 0.07), r, 0.03, n=12, cotes=4)


def larme(bm, c, t):
    """Goutte en relief (marque des potions de soin)."""
    tour(bm, [(0, -t), (t * 0.75, -t * 0.65), (t, -t * 0.1), (t * 0.55, t * 0.6), (0, t * 1.5)], 8, c, (1, 0.4, 1))


@forme("fiole_ronde")          # palier 1 : ventre rond, liège, ficelle
def fiole_ronde(k):
    a = k.part("A", k.s["a"], "brillant")
    b = k.part("B", LIEGE, "mat")
    tour(a, [(0.35, 0), (0.64, 0.2), (0.74, 0.54), (0.62, 0.9), (0.3, 1.13), (0, 1.16)], 12)
    z = col(k, a, 1.12)
    liege(b, z)
    ficelle(b, 1.19, 0.205, 2)


@forme("fiole_haute")          # palier 2 : élancée, liège cacheté de cire
def fiole_haute(k):
    a = k.part("A", k.s["a"], "brillant")
    b = k.part("B", CIRE, "satin")
    tour(a, [(0.4, 0), (0.48, 0.1), (0.46, 1.05), (0.4, 1.25), (0.2, 1.45), (0, 1.47)], 12)
    z = col(k, a, 1.43, 0.19, 0.3)
    tour(b, [(0.245, z - 0.14), (0.26, z + 0.1), (0.17, z + 0.22), (0, z + 0.22)], 10)
    for i in range(5):
        an = i * 1.9 - 2.2
        feuille(b, (0.24 * math.cos(an), 0.24 * math.sin(an), z - 0.08), (0, 0, -1), 0.2 + 0.08 * (i % 3), 0.12,
                face=(math.cos(an), math.sin(an), 0))
    anneau(b, (0, 0, 0.13), 0.48, 0.035, n=12, cotes=4)


@forme("fiole_carree")         # palier 3 : carrée, bande et coins de métal
def fiole_carree(k):
    a = k.part("A", k.s["a"], "brillant")
    b = k.part("B", ETAIN, "metal", False)
    boite(a, (0, 0, 0.55), (1.0, 0.72, 1.1), biseau=0.12)
    z = col(k, a, 1.1, 0.21)
    liege(b, z, 0.2)
    boite(b, (0, 0, z + 0.25), (0.3, 0.3, 0.08), biseau=0.02)
    for sx in (-1, 1):
        for sz in (0.1, 1.0):
            boite(b, (sx * 0.42, -0.31, sz), (0.22, 0.14, 0.22), biseau=0.04)
    anneau(b, (0, 0, 1.2), 0.22, 0.05, n=12, cotes=4)


@forme("flacon_goutte")        # palier 4 : goutte à deux anses, bouchon de métal, pied
def flacon_goutte(k):
    a = k.part("A", k.s["a"], "brillant")
    b = k.part("B", ETAIN, "metal")
    tour(b, [(0.44, 0), (0.46, 0.07), (0.24, 0.13), (0.28, 0.2), (0, 0.2)], 12)
    tour(a, [(0.24, 0.17), (0.56, 0.36), (0.66, 0.62), (0.52, 0.94), (0.24, 1.3), (0, 1.34)], 12)
    z = col(k, a, 1.28, 0.17, 0.3)
    for s in (-1, 1):
        tube(b, [(s * 0.17, 0, z - 0.12), (s * 0.56, 0, z - 0.14), (s * 0.66, 0, z - 0.45), (s * 0.55, 0, 0.85)], 0.055, 5)
    anneau(b, (0, 0, z), 0.2, 0.045, n=12, cotes=4)
    tour(b, [(0.12, z), (0.17, z + 0.14), (0.08, z + 0.22), (0.12, z + 0.3), (0, z + 0.36)], 10)


@forme("flacon_hexagone")      # palier 5 : pans coupés, ceintures de laiton, bouchon facetté
def flacon_hexagone(k):
    a = k.part("A", k.s["a"], "brillant", False)
    b = k.part("B", LAITON, "metal", False)
    tour(a, [(0.45, 0), (0.6, 0.16), (0.6, 0.98), (0.32, 1.24), (0, 1.26)], 6)
    for z in (0.17, 0.97):
        tour(b, [(0.6, z - 0.075), (0.66, z - 0.04), (0.66, z + 0.04), (0.6, z + 0.075)], 6)
    z = col(k, a, 1.2, 0.2, 0.3, 6)
    tour(b, [(0.26, z - 0.04), (0.28, z + 0.08), (0.12, z + 0.13), (0, z + 0.13)], 6)
    gemme(b, (0, 0, z + 0.3), 0.22, 0.27, 6)
    gemme(b, (0, -0.55, 0.57), 0.13, 0.13, 4)


@forme("flacon_cage")          # palier 6 : sphère tenue par quatre griffes, bouchon de cristal
def flacon_cage(k):
    a = k.part("A", k.s["a"], "brillant")
    b = k.part("B", ARGENT, "metal")
    c = V((0, 0, 0.82))
    tour(a, [(0, -0.6), (0.34, -0.5), (0.55, -0.24), (0.6, 0.05), (0.5, 0.34), (0.22, 0.56), (0, 0.58)], 12, c)
    for i in range(4):
        an = i / 4 * TAU + math.pi / 4
        d = V((math.cos(an), math.sin(an), 0))
        tube(b, [d * 0.62, d * 0.42 + V((0, 0, 0.2)), d * 0.66 + V((0, 0, 0.68)), d * 0.6 + V((0, 0, 1.12)),
                 d * 0.3 + V((0, 0, 1.38))], lambda u: 0.07 - 0.035 * u, 5)
        bille(b, d * 0.63 + V((0, 0, 0.03)), 0.08, 5)
    anneau(b, (0, 0, 0.22), 0.42, 0.04, n=12, cotes=4)
    z = col(k, a, 1.36, 0.17, 0.26)
    anneau(b, (0, 0, z), 0.2, 0.05, n=12, cotes=4)
    gemme(k.part("B"), (0, 0, z + 0.26), 0.2, 0.34, 5)


@forme("flacon_ailes")         # palier 7 : amphore à ailerons de métal et flamme de cristal
def flacon_ailes(k):
    a = k.part("A", k.s["a"], "brillant")
    b = k.part("B", OR, "metal")
    tour(b, [(0.42, 0), (0.44, 0.08), (0.2, 0.16), (0.24, 0.26), (0, 0.26)], 10)
    tour(a, [(0.2, 0.22), (0.4, 0.42), (0.55, 0.85), (0.56, 1.08), (0.4, 1.3), (0.2, 1.4), (0, 1.42)], 12)
    z = col(k, a, 1.38, 0.16, 0.34)
    for s in (-1, 1):
        for i, (lg, dz) in enumerate(((0.62, 0.0), (0.52, -0.24), (0.4, -0.44))):
            feuille(b, (s * 0.42, 0, 1.15 + dz * 0.8), (s * 0.8, 0, 0.75 - i * 0.2), lg, 0.2, 0.05)
    anneau(b, (0, 0, 1.0), 0.57, 0.045, n=14, cotes=4)
    anneau(b, (0, 0, z), 0.2, 0.045, n=12, cotes=4)
    tour(b, [(0.11, z), (0.2, z + 0.16), (0.16, z + 0.3), (0.04, z + 0.52), (0, z + 0.55)], 6)
    gemme(b, (0, -0.56, 0.98), 0.14, 0.14, 4)


@forme("flacon_couronne")      # palier 8 : trois pieds boules, couronne d'or à pointes
def flacon_couronne(k):
    a = k.part("A", k.s["a"], "brillant")
    b = k.part("B", OR, "metal")
    for i in range(3):
        an = i / 3 * TAU - math.pi / 2
        d = V((math.cos(an), math.sin(an), 0))
        bille(b, d * 0.5 + V((0, 0, 0.1)), 0.12, 6)
        tube(b, [d * 0.5 + V((0, 0, 0.12)), d * 0.3 + V((0, 0, 0.3))], 0.07, 5)
    tour(b, [(0, 0.2), (0.34, 0.24), (0.3, 0.34), (0, 0.34)], 10)
    tour(a, [(0.26, 0.3), (0.6, 0.5), (0.68, 0.8), (0.56, 1.14), (0.24, 1.34), (0, 1.36)], 12)
    anneau(b, (0, 0, 0.8), 0.69, 0.045, n=16, cotes=4)
    z = col(k, a, 1.32, 0.18, 0.24)
    tour(b, [(0.24, z - 0.06), (0.36, z + 0.02), (0.4, z + 0.2), (0.32, z + 0.2), (0.28, z + 0.08), (0, z + 0.08)], 10)
    for i in range(5):
        an = i / 5 * TAU - math.pi / 2
        d = V((math.cos(an), math.sin(an), 0))
        feuille(b, d * 0.36 + V((0, 0, z + 0.14)), d * 0.3 + V((0, 0, 1)), 0.34, 0.17, 0.05, face=d)
        bille(b, d * 0.47 + V((0, 0, z + 0.5)), 0.05, 5)
    gemme(b, (0, 0, z + 0.3), 0.17, 0.34, 6)
    gemme(b, (0, -0.68, 0.8), 0.15, 0.15, 4)


POTIONS = ["fiole_ronde", "fiole_haute", "fiole_carree", "flacon_goutte", "flacon_hexagone", "flacon_cage",
           "flacon_ailes", "flacon_couronne"]
# où accrocher le brin : (x, y, z)
ATTACHE = [(0.15, -0.23, 1.2), (0.16, -0.24, 1.46), (0.18, -0.24, 1.2), (0.14, -0.22, 1.34), (0.16, -0.28, 1.28),
           (0.15, -0.3, 1.4), (0.15, -0.25, 1.46), (0.18, -0.34, 1.4)]


@forme("potion_herbe")
def potion_herbe(k):
    t = k.s["palier"]
    liquide, vert, genre = HERBES[k.s["herbe"]]
    k.s["a"] = liquide
    FIOLES[POTIONS[t]](k)
    lueur = "lueur" if k.s["herbe"] == "mousse_luisante" else "satin"
    c = k.part("C", vert, lueur, False)
    brin(c, genre, ATTACHE[t], 1.2)


# ---------------------------------------------------------------- les cinq remèdes de base
ROUGE = (206, 44, 52)


@forme("potion_soin")
def potion_soin(k):
    k.s["a"] = ROUGE
    fiole_ronde(k)
    larme(k.part("C", (250, 232, 208), "satin"), (0, -0.74, 0.56), 0.22)


@forme("potion_soin_sup")      # deux ventres superposés (calebasse), cire et ruban
def potion_soin_sup(k):
    a = k.part("A", (190, 30, 58), "brillant")
    b = k.part("B", CIRE, "satin")
    c = k.part("C", (232, 184, 72), "metal")
    tour(a, [(0.34, 0), (0.64, 0.2), (0.7, 0.46), (0.52, 0.76), (0.27, 0.9), (0.42, 1.08), (0.43, 1.22), (0.2, 1.42),
             (0, 1.44)], 12)
    z = col(k, a, 1.4)
    tour(b, [(0.25, z - 0.12), (0.27, z + 0.14), (0.14, z + 0.27), (0, z + 0.27)], 10)
    anneau(c, (0, 0, 0.9), 0.3, 0.06, n=12, cotes=4)
    for s in (-1, 1):
        feuille(c, (s * 0.08, -0.33, 0.9), (s * 0.5, -0.5, -1), 0.5, 0.16, 0.04)
    larme(c, (0, -0.7, 0.44), 0.21)


@forme("potion_soin_majeure")  # grande fiole en cage d'or
def potion_soin_majeure(k):
    k.s["a"] = (168, 22, 40)
    flacon_cage(k)
    b = k.o.parties["B"]
    k.o.parties["B"] = (b[0], (214, 170, 80), "metal", True)
    c = k.part("C", (250, 226, 190), "satin")
    larme(c, (0, -0.62, 0.82), 0.2)
    anneau(c, (0, -0.6, 0.85), 0.34, 0.03, (0, 1, 0), 14, 4)


@forme("elixir_vital")         # cœur de cristal porté par des rameaux d'or
def elixir_vital(k):
    a = k.part("A", (214, 30, 60), "brillant", False)
    b = k.part("B", OR, "metal")
    c = k.part("C", (86, 160, 96), "satin", False)
    tour(b, [(0.55, 0), (0.57, 0.1), (0.3, 0.2), (0.16, 0.42), (0.22, 0.5), (0, 0.52)], 12)
    tour(a, [(0, 0.46), (0.4, 0.66), (0.64, 1.0), (0.6, 1.3), (0.34, 1.46), (0.17, 1.5), (0, 1.52)], 8)
    z = col(k, k.part("B"), 1.48, 0.15, 0.22)
    gemme(k.part("A"), (0, 0, z + 0.25), 0.19, 0.36, 6)
    for s in (-1, 1):
        pts = [(s * 0.14, 0, 0.45), (s * 0.66, 0, 0.62), (s * 0.82, 0, 1.1), (s * 0.66, 0, 1.55), (s * 0.34, 0, 1.68)]
        tube(b, pts, lambda u: 0.075 - 0.055 * u, 5)
        for p, d in ((pts[1], (1, 0, -0.1)), (pts[2], (1, 0, 0.3)), (pts[3], (0.7, 0, 0.9))):
            feuille(c, p, (s * d[0], -0.2, d[2]), 0.38, 0.18)
    anneau(b, (0, 0, 1.02), 0.65, 0.04, n=8, cotes=4)


@forme("panacee")              # flacon nacré sur lotus, halo et astre
def panacee(k):
    a = k.part("A", (255, 214, 96), "brillant")
    b = k.part("B", OR, "metal")
    c = k.part("C", (244, 244, 250), "brillant", False)
    for i in range(8):
        an = i / 8 * TAU
        d = V((math.cos(an), math.sin(an), 0))
        feuille(c, d * 0.2 + V((0, 0, 0.1)), d + V((0, 0, 0.55)), 0.72, 0.4, 0.07, face=(0, 0, 1))
    tour(b, [(0.5, 0), (0.52, 0.09), (0.26, 0.18), (0.3, 0.26), (0, 0.26)], 12)
    tour(a, [(0.24, 0.24), (0.5, 0.48), (0.52, 0.8), (0.38, 1.12), (0.2, 1.34), (0, 1.36)], 12)
    z = col(k, k.part("B"), 1.32, 0.16, 0.28)
    anneau(b, (0, 0.05, z + 0.34), 0.34, 0.045, (0, 1, 0), 18, 4)
    gemme(b, (0, 0, z + 0.34), 0.19, 0.24, 6)
    anneau(b, (0, 0, 0.8), 0.53, 0.04, n=14, cotes=4)


FIOLES = dict(fiole_ronde=fiole_ronde, fiole_haute=fiole_haute, fiole_carree=fiole_carree, flacon_goutte=flacon_goutte,
              flacon_hexagone=flacon_hexagone, flacon_cage=flacon_cage, flacon_ailes=flacon_ailes,
              flacon_couronne=flacon_couronne)
