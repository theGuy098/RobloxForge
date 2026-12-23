"""Famille « harpie » (squelette Volant) de l'agent bestiaire_e : rapace-chauve-souris accroupi, ailes à membrane dressées en V,
tête et bec énormes (gueule ouverte), crête en flamme, aigrettes, gros talons. Plumage fait de plaques en écu qui se recouvrent."""
import math

from noyau import V
from outils_e import lame, lanceolee, panneau, plaque


def s_(s, p):
    return V((s * p[0], p[1], p[2]))


def anneau_plaques(m, role, centre, rx, ry, z, n, w, L, evase, depart=0.0, pente=-1.0):
    """Une rangée de n plaques autour d'un cou ou d'une cuisse, pointes vers le bas et l'extérieur."""
    for k in range(n):
        a = depart + k / n * math.tau
        dx, dy = math.cos(a), math.sin(a)
        c = V(centre) + V((dx * rx, dy * ry, z))
        plaque(m, role, c, (-dy, dx, 0), (dx * 0.35, dy * 0.35, pente), w, L, evase=evase, sortie=(dx, dy, 0))


def harpie_de_sable(m, region):
    BLEU, PALE, ORANGE = (37, 73, 250), (168, 219, 255), (250, 108, 37)      # couleurs de l'ancien modèle (identité)
    m.couleur("corps", BLEU, "SmoothPlastic")
    m.couleur("membrane", (84, 138, 255), "SmoothPlastic")                   # membrane : bleu plus clair que le corps
    m.couleur("ventre", PALE, "SmoothPlastic")                                # poitrail, collerette, aigrettes, membrane extérieure, griffes
    m.couleur("orange", ORANGE, "SmoothPlastic")                              # accent : bec, crête, os d'aile, pattes
    m.couleur("sombre", (22, 34, 120), "SmoothPlastic")                       # dos, bras, calotte, sourcil, pupille : bleu nuit
    m.couleur("oeil", (255, 232, 90), "Neon")
    m.couleur("langue", (232, 70, 108), "SmoothPlastic")
    pv = m.pivot
    pv("Racine", (0, 0, 0))
    pv("Corps", (0, 0.3, 3.4))
    pv("Tete", (0, -1.0, 4.7))
    m.pivot2("Aile", (1.0, 0.4, 4.3))
    m.pivot2("BoutAile", (3.1, 0.9, 5.7))
    m.pivot2("Serre", (0.75, 0.3, 2.6))
    axe_buste = V((0, -0.5, 1)).normalized()

    # ------------------------------------------------------------------ corps : dos nuit, flanc bleu, poitrail pâle en plaques
    with m.art("Corps"):
        m.ell("corps", (0, 0.25, 3.4), (1.6, 1.15, 1.2), axe=axe_buste, u=8, v=5, plat=True)
        m.ell("sombre", (0, 0.8, 3.95), (1.35, 1.0, 0.72), axe=axe_buste, u=8, v=5, plat=True)                  # dos bleu nuit
        m.ell("corps", (0, 0.7, 2.65), (1.05, 1.05, 0.9), u=8, v=5, plat=True)                                  # croupe
        m.ell("ventre", (0, -0.2, 2.5), (0.8, 0.8, 0.45), u=7, v=4, plat=True)                                  # ventre
        for i, (z, role, n, w) in enumerate(((4.0, "corps", 4, 0.8), (3.62, "ventre", 5, 0.95), (3.25, "ventre", 4, 0.82), (2.9, "ventre", 3, 0.62))):
            for k in range(n):
                x = (k - (n - 1) / 2) * (2 * w / max(1, n - 1)) * (0.9 if n > 1 else 0)
                y = -0.98 - 0.1 * (z - 3.4) + 0.32 * (x / 1.0) ** 2
                plaque(m, role, (x, y, z + 0.28), (1, 0, 0), (0, -0.12, -1), 0.4, 0.62, evase=0.3, sortie=(0, -1, 0.0))
        # queue : plumes lancéolées bleues à bout orange
        for k in range(5):
            a = (k - 2) * 0.26
            d = V((math.sin(a) * 1.1, math.cos(a), -0.32)).normalized()
            lanceolee(m, "corps", (0, 1.35, 2.85), d, 2.5, 0.78, t0=0.0, t1=0.62)
            lanceolee(m, "orange", (0, 1.35, 2.85), d, 2.5, 0.78, t0=0.58, t1=1.0)
        # aigrettes : éventail de longues plumes pâles dressées derrière la nuque, bouts bleu nuit
        for k in range(7):
            ang = (k - 3) * 0.3
            d = V((math.sin(ang) * 0.95, 0.5 + 0.12 * abs(k - 3), math.cos(ang) * 0.95))
            L = 3.3 - 0.25 * abs(k - 3)
            lanceolee(m, "ventre", (0, 0.9, 4.5), d, L, 0.55, haut=(0, 1, 0), t0=0.0, t1=0.72, ep=0.08)
            lanceolee(m, "sombre", (0, 0.9, 4.5), d, L, 0.55, haut=(0, 1, 0), t0=0.68, t1=1.0, ep=0.08)

    # ------------------------------------------------------------------ tête : gueule ouverte, fraise de plaques, crête
    with m.art("Tete"):
        m.tube("corps", [V((0, -0.35, 4.3)), V((0, -0.8, 4.85)), V((0, -1.2, 5.25))], [(0.72, 0.64), (0.64, 0.58), (0.72, 0.64)],
               cotes=6, debut="rien", fin="rien", plat=True)
        anneau_plaques(m, "ventre", (0, -0.9, 4.7), 0.75, 0.65, 0.35, 9, 0.34, 1.0, 0.45)
        anneau_plaques(m, "ventre", (0, -0.9, 4.7), 0.95, 0.85, -0.12, 11, 0.36, 1.05, 0.55, depart=0.3)
        m.ell("corps", (0, -1.4, 5.45), (1.0, 1.0, 0.9), u=8, v=6, plat=True)                                  # crâne énorme
        m.ell("sombre", (0, -1.2, 5.98), (0.85, 0.85, 0.4), u=7, v=4, plat=True)                               # calotte bleu nuit
        m.ell("ventre", (0, -2.05, 5.2), (0.7, 0.5, 0.52), u=7, v=5, plat=True)                                # masque pâle
        for s in (1, -1):                                                                                      # joues : plaques pâles qui se recouvrent
            for k, z in enumerate((5.0, 5.4)):
                plaque(m, "ventre", (s * 0.92, -1.75 + 0.2 * k, z), (0, 0.3, 1), (s * 0.15, 1, -0.25), 0.34, 0.95, evase=0.3, sortie=(s, 0, 0))
        # bec crochu, mâchoire inférieure séparée, intérieur sombre, langue, dents plantées
        m.tube("orange", [V((0, -2.0, 5.5)), V((0, -3.0, 5.35)), V((0, -3.95, 4.6))], [(0.66, 0.52), (0.48, 0.38), (0.0, 0.0)],
               cotes=5, debut="rien", fin="pointe", plat=True)
        m.tube("orange", [V((0, -1.8, 4.75)), V((0, -2.8, 4.15)), V((0, -3.7, 4.35))], [(0.58, 0.3), (0.4, 0.24), (0.0, 0.0)],
               cotes=5, debut="rien", fin="pointe", plat=True)
        m.ell("sombre", (0, -2.55, 4.75), (0.44, 0.75, 0.4), u=6, v=4, plat=True)
        m.ell("langue", (0, -2.7, 4.48), (0.24, 0.75, 0.1), u=6, v=3, plat=True)
        for s in (1, -1):
            for (y, zh, zb) in ((-2.45, 5.05, 4.62), (-2.9, 4.98, 4.42), (-3.3, 4.8, 4.42)):
                x = s * (0.36 - 0.0 * y)
                m.cone("ventre", V((x * (0.8 if y < -3 else 1.0), y, zh + 0.12)), V((x * (0.8 if y < -3 else 1.0), y + 0.03, zh - 0.3)), 0.09, cotes=3, plat=True)
                m.cone("ventre", V((x * (0.7 if y < -3 else 0.9), y, zb - 0.1)), V((x * (0.7 if y < -3 else 0.9), y - 0.03, zb + 0.3)), 0.08, cotes=3, plat=True)
        # yeux : iris jaune cerné de nuit, pupille, reflet, arcade sombre en biais
        for s in (1, -1):
            e = V((s * 0.52, -2.05, 5.55))
            m.ell("sombre", e + V((-s * 0.02, 0.06, 0.0)), (0.24, 0.52, 0.48), axe=(s * 0.55, -0.85, 0.0), u=7, v=5)
            m.oeil(e + V((s * 0.03, -0.04, 0.0)), 0.38, (s * 0.55, -0.85, 0.0), iris="oeil", pupille="sombre", paupiere=None, reflet="ventre")
            m.ell("sombre", e + V((s * 0.18, -0.02, 0.44)), (0.58, 0.22, 0.18), axe=(-s * 0.9, -0.3, -0.35), u=6, v=4, plat=True)      # arcade
            m.ell("sombre", (s * 0.14, -2.72, 5.35), (0.06, 0.12, 0.05), u=4, v=3, plat=True)                                         # narine
        # crête en flamme
        for k, (y, h, d) in enumerate(((-1.75, 1.2, (0, 0.2, 1)), (-1.35, 1.7, (0, 0.5, 1)), (-0.9, 2.1, (0, 0.8, 1)),
                                       (-0.45, 2.2, (0, 1.1, 1)), (0.0, 1.9, (0, 1.4, 1)), (0.4, 1.5, (0, 1.6, 0.8)))):
            lame(m, "orange", V((0, y, 6.1 - 0.05 * abs(k - 2))), d, h, 0.62, epaisseur=0.1, haut=(1, 0, 0))

    # ------------------------------------------------------------------ ailes à membrane : bras nuit, membrane bleue, bout pâle, os orange
    ep, po = V((1.0, 0.4, 4.3)), V((3.1, 0.9, 5.7))
    doigts = [V((5.7, 1.2, 5.25)), V((5.5, 1.9, 3.8)), V((4.5, 2.3, 2.6)), V((2.7, 2.2, 2.1))]
    corps_bas = V((0.8, 1.3, 3.0))
    for cote, s in (("G", 1), ("D", -1)):
        E, P = s_(s, ep), s_(s, po)
        D = [s_(s, d) for d in doigts]
        base = s_(s, corps_bas)

        def echancre(a, b, f=0.2):
            return (a + b) / 2 + (P - (a + b) / 2) * f
        with m.art("Aile" + cote):
            m.ell("sombre", E + V((0, 0.1, -0.1)), (0.85, 0.85, 0.8), u=7, v=5, plat=True)                       # épaule
            m.tube("sombre", [E, (E + P) / 2 + V((0, 0, 0.05)), P], [0.36, 0.3, 0.22], cotes=5, debut="rien", fin="rond", plat=True)
            panneau(m, "membrane", [E, P, D[3], echancre(D[3], base, 0.1), base], epaisseur=0.08)
            bras = (P - E).normalized()
            for k in range(4):                                                                              # couvertures en deux rangs
                f = (k + 0.6) / 4.2
                c = E + (P - E) * f + V((0, 0.3, 0.07))
                plaque(m, "corps", c, bras, (0, 1, -0.28), 0.42, 0.85, evase=0.0)
                plaque(m, "ventre", c + V((0, 0.7, -0.2)) + bras * 0.0, bras, (0, 1, -0.3), 0.4, 0.8, evase=0.0, ep=0.07)
        with m.art("BoutAile" + cote):
            m.boule("orange", P, 0.25, u=6, v=4)
            for d in D:                                                                                     # os des doigts
                mid = P + (d - P) * 0.5 + V((0, 0.0, 0.12))
                m.tube("orange", [P, mid, d], [0.15, 0.1, 0.0], cotes=4, debut="rond", fin="pointe", plat=True)
            for a, b in ((D[0], D[1]), (D[1], D[2]), (D[2], D[3])):
                panneau(m, "ventre", [P, a, echancre(a, b, 0.22), b], epaisseur=0.07)                       # bout d'aile pâle
                pa, pb = P + (a - P) * 0.55, P + (b - P) * 0.55
                panneau(m, "membrane", [P, pa, P + (echancre(a, b, 0.22) - P) * 0.55, pb], epaisseur=0.1)  # dégradé : bleu vers pâle
            m.cone("orange", P + V((s * 0.1, -0.1, 0.1)), P + V((s * 0.45, -0.95, 0.75)), 0.15, cotes=4, plat=True)     # pouce-griffe

    # ------------------------------------------------------------------ jambes : cuisses de plumes, tarses orange épais, énormes talons
    for cote, s in (("G", 1), ("D", -1)):
        with m.art("Serre" + cote):
            c = s_(s, (0.85, -0.1, 2.0))
            m.ell("corps", c, (0.8, 1.0, 1.2), u=7, v=5, plat=True)                                       # cuisse en pantalon de plumes
            for row, (z, role) in enumerate(((2.5, "corps"), (2.0, "corps"), (1.55, "ventre"))):
                for k in range(3 if row < 2 else 4):
                    dx = (k - (1 if row < 2 else 1.5)) * 0.4 + (0.2 if row == 1 else 0)
                    plaque(m, role, c + V((dx * s, -0.62 + 0.15 * row - 0.5 * abs(dx) * 0.4, z - 2.0 + 0.3)), (s, 0, 0), (0, 0.15, -1), 0.28,
                           0.75, evase=0.28, sortie=(0, -1, 0))
            tar = [s_(s, (0.9, -0.3, 1.3)), s_(s, (0.95, -0.5, 0.8)), s_(s, (0.97, -0.6, 0.3))]
            m.tube("orange", tar, [(0.4, 0.36), (0.36, 0.33), (0.4, 0.36)], cotes=5, debut="rien", fin="rond", plat=True)
            for k in range(6):                                                                               # manchette de plaques pâles à la cheville
                a = k / 6 * math.tau
                plaque(m, "ventre", tar[0] + V((math.cos(a) * 0.3, math.sin(a) * 0.3, 0.12)), (-math.sin(a), math.cos(a), 0), (0, 0, -1), 0.17, 0.5,
                       evase=0.16, sortie=(math.cos(a), math.sin(a), 0))
            pied = s_(s, (0.97, -0.7, 0.2))
            m.ell("orange", pied + V((0, -0.2, 0.0)), (0.55, 0.6, 0.22), u=6, v=4, plat=True)
            for dx in (-0.5, 0.0, 0.5):                                                                      # trois doigts puissants et leurs griffes
                b = pied + V((dx * s * 0.55, -0.6, 0.0))
                bout = b + V((dx * s * 0.85, -1.05, 0.0))
                m.tube("orange", [b, (b + bout) / 2, bout], [0.23, 0.2, 0.15], cotes=4, debut="rien", fin="rond", plat=True)
                m.cone("ventre", bout + V((0, 0.05, 0.02)), bout + V((dx * s * 0.2, -0.65, -0.3)), 0.17, cotes=4, plat=True)
            m.tube("orange", [pied + V((0, 0.2, 0.0)), pied + V((0, 0.75, 0.0))], [0.2, 0.15], cotes=4, debut="rien", fin="rond", plat=True)
            m.cone("ventre", pied + V((0, 0.75, 0.0)), pied + V((0, 1.3, -0.25)), 0.15, cotes=4, plat=True)
    return None
