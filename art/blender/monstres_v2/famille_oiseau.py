"""Sous-familles d'oiseaux (squelette Volant : Corps, Tete, Aile/BoutAile, Serre) : oiseau marin (mouette), échassier (héron),
et plus tard rapace, oiseau perché. Le cou est porté par `Tete` (le squelette n'a pas de `Cou`) : on hoche tout le cou.
Ailes ouvertes au repos, en V peu profond : les poses font tourner `Aile` en roulis (rz) pour battre."""
import math

from noyau import V, Modele, miroir, teinte
from palettes import BOIS, CORDE, CUIR, IVOIRE, SOMBRE, palette


def aile(m, cote, s, epaule, poignet, bout, haut, n_sec, long_sec, larg_sec, n_prim, long_prim, larg_prim, role_sec, role_prim, role_cov,
         ouverture_prim=0.55, balayage=0.35, epaisseur=0.07):
    """Une aile : `Aile<cote>` = bras + couvertures + secondaires ; `BoutAile<cote>` = primaires en éventail."""
    ep, po, bt = V((s * epaule[0], epaule[1], epaule[2])), V((s * poignet[0], poignet[1], poignet[2])), V((s * bout[0], bout[1], bout[2]))
    arrière = V((0.12 * s, 1.0, -0.08)).normalized()
    with m.art("Aile" + cote):
        m.tube(role_cov, [ep, (ep + po) / 2 + V((0, 0.0, 0.05)), po], [0.2, 0.17, 0.13], cotes=6, debut="rond", fin="rond")
        # couvertures : écailles ovales le long du bras
        for k in range(5):
            f = (k + 0.5) / 5
            p = ep + (po - ep) * f + V((0, 0.38 - 0.1 * f, 0.04))
            m.ell(role_cov, p, (0.5, 0.42, 0.1), axe=(po - ep), haut=(0, 0, 1), u=8, v=5)
        # secondaires : peigne de plumes vers l'arrière
        for k in range(n_sec):
            f = (k + 0.3) / n_sec
            p = ep + (po - ep) * f + V((0, 0.18, 0.0))
            L = long_sec * (1.0 - 0.18 * abs(f - 0.5))
            d = (arrière + V((s * 0.15 * (f - 0.5), 0, -0.05 * f))).normalized()
            m.ell(role_sec, p + d * L * 0.5, (L * 0.5, larg_sec * 0.5, epaisseur), axe=d, haut=(0, 0, 1), u=6, v=4)
    with m.art("BoutAile" + cote):
        m.boule(role_cov, po, 0.14, u=6, v=4)
        axe = (bt - po).normalized()
        m.plumes(role_prim, po + V((0, 0.05, 0)), axe, V((0, 0, 1)), n_prim, (long_prim * 0.78, long_prim), (larg_prim, larg_prim * 0.8), ouverture_prim,
                 epaisseur=epaisseur)
        # pointe du bras : couvertures primaires
        m.ell(role_cov, po + axe * 0.55 + V((0, 0.05, 0.03)), (0.55, 0.26, 0.09), axe=axe, haut=(0, 0, 1), u=8, v=5)


# --------------------------------------------------------------------------- mouette charognarde
def mouette_charognarde(m, region):
    tons, accent = palette(region)
    ardoise, sable, brique = tons
    manteau = (122, 128, 132)           # gris sali par la vase
    blanc = (222, 216, 200)
    m.couleur("corps", manteau, "Fabric")
    m.couleur("ventre", blanc, "Fabric")
    m.couleur("sombre", SOMBRE, "SmoothPlastic")
    m.couleur("bec", (240, 184, 56), "SmoothPlastic")          # bec jaune vif de goéland
    m.couleur("tache", (220, 72, 60), "SmoothPlastic")           # tache rouge du bec, touche de couleur des rives
    m.couleur("pattes", (226, 130, 100), "SmoothPlastic")
    m.couleur("oeil", (222, 196, 104), "SmoothPlastic")
    m.couleur("ivoire", IVOIRE, "SmoothPlastic")
    m.couleur("algue", (64, 120, 100), "Fabric")                 # algue teal : l'écume de la côte
    m.couleur("os", IVOIRE, "SmoothPlastic")
    pv = m.pivot
    m.pivot("Racine", (0, 0, 0))
    m.pivot("Corps", (0, 0.1, 1.5))
    m.pivot("Tete", (0, -0.75, 1.72))
    m.pivot2("Aile", (0.5, -0.1, 1.72))
    m.pivot2("BoutAile", (2.0, 0.1, 2.25))
    m.pivot2("Serre", (0.28, 0.12, 1.15))
    axe_corps = (0, -1, 0.3)
    with m.art("Corps"):
        m.ell("corps", (0, 0.1, 1.55), (1.05, 0.58, 0.52), axe=axe_corps, u=10, v=7)
        m.ell("ventre", (0, 0.0, 1.32), (0.92, 0.46, 0.32), axe=axe_corps, u=10, v=6)
        m.plumes("ventre", (0, 0.85, 1.38), (0, 1, -0.28), (0, 0, 1), 5, 1.05, 0.34, 0.75, epaisseur=0.06)
        m.plumes("sombre", (0, 0.95, 1.46), (0, 1, -0.22), (0, 0, 1), 3, 0.9, 0.26, 0.3, epaisseur=0.05)
        # dos mité : plumes hérissées, une algue séchée sur l'épaule (charognard)
        for k, (x, y) in enumerate(((0.2, 0.3), (-0.25, 0.1), (0.1, -0.2))):
            m.cone("corps", (x, y, 1.9), (x * 1.3, y + 0.35, 2.12), 0.09, cotes=4)
        m.tube("algue", [(0.35, -0.1, 1.95), (0.5, 0.2, 1.8), (0.42, 0.55, 1.5), (0.3, 0.7, 1.2)], [0.05, 0.06, 0.05, 0.03], cotes=4, debut="rond")
    with m.art("Tete"):
        # cou court, collerette de plumes ébouriffées, tête plate de rapace charognard
        m.ell("ventre", (0, -0.8, 1.8), (0.42, 0.34, 0.4), axe=(0, -0.4, 1), u=8, v=5)
        for k in range(7):
            a = k / 7 * math.tau
            m.cone("ventre", (math.cos(a) * 0.28, -0.82 + math.sin(a) * 0.2, 1.82), (math.cos(a) * 0.5, -0.65 + math.sin(a) * 0.3, 1.62), 0.09, cotes=4)
        m.ell("ventre", (0, -1.05, 2.0), (0.4, 0.36, 0.34), u=10, v=6)
        m.ell("corps", (0, -0.98, 2.2), (0.3, 0.3, 0.12), u=8, v=4)   # calotte grise
        bec = [(0, -1.3, 2.0), (0, -1.72, 1.98), (0, -2.05, 1.86)]
        m.tube("bec", bec, [(0.14, 0.14), (0.1, 0.11), (0.05, 0.06)], cotes=6, debut="rien", fin="rond")
        m.cone("bec", (0, -2.05, 1.88), (0, -2.14, 1.62), 0.055, cotes=5, debut="rien")        # crochet
        m.tube("bec", [(0, -1.3, 1.9), (0, -1.65, 1.86), (0, -1.95, 1.78)], [(0.1, 0.07), (0.07, 0.06), (0.04, 0.04)], cotes=6, debut="rien", fin="rond")
        m.ell("tache", (0, -1.83, 1.82), (0.1, 0.07, 0.03), u=6, v=4)
        # os de poisson pris dans le bec : le repas qui traîne
        m.tube("os", [(0.05, -1.45, 1.88), (0.1, -1.4, 1.6), (0.12, -1.35, 1.25)], [0.025] * 3, cotes=3, debut="rien")
        for k in range(3):
            m.fil("os", [(0.1, -1.4, 1.55 - k * 0.12), (0.3, -1.38, 1.5 - k * 0.12)], 0.015, cotes=3)
        for s in (1, -1):
            m.oeil((s * 0.27, -1.2, 2.08), 0.1, (s * 0.85, -0.5, 0.0), iris="oeil", paupiere="corps")
    for cote, s in (("G", 1), ("D", -1)):
        aile(m, cote, s, (0.5, -0.1, 1.72), (2.0, 0.1, 2.25), (4.3, 0.7, 1.95), None, 7, 1.7, 0.5, 7, 2.5, 0.46, "ventre", "sombre", "corps")
        with m.art("Serre" + cote):
            h = V((s * 0.28, 0.12, 1.15))
            m.ell("ventre", h + V((0, 0, 0.0)), (0.2, 0.26, 0.24), u=7, v=5)
            m.tube("pattes", [h + V((0, 0, -0.1)), V((s * 0.3, 0.05, 0.6)), V((s * 0.3, 0.0, 0.1))], [0.09, 0.075, 0.06], cotes=5, debut="rien", fin="rond")
            m.ell("pattes", V((s * 0.3, -0.18, 0.04)), (0.2, 0.34, 0.035), u=8, v=4)
            m.doigts("pattes", V((s * 0.3, -0.3, 0.05)), (s * 0.12, -1, 0), (0, 0, 1), 3, 0.2, 0.04, 0.3, courbe=0.0)
    return None


# --------------------------------------------------------------------------- héron de sel
def heron_de_sel(m, region):
    tons, accent = palette(region)
    sel, terre, vert = tons
    plume = (160, 168, 166)             # gris-bleu cendré
    m.couleur("corps", plume, "Fabric")
    m.couleur("ventre", (226, 222, 206), "Fabric")
    m.couleur("sombre", SOMBRE, "SmoothPlastic")
    m.couleur("bec", (214, 160, 52), "SmoothPlastic")           # bec ambre
    m.couleur("pattes", (190, 146, 62), "SmoothPlastic")          # pattes jaune ambre des échassiers de sel
    m.couleur("oeil", accent, "Neon")            # accent : regard de prédateur
    m.couleur("sel", (232, 232, 224), "Sand")    # croûtes de sel cristallisé : la marque du « de sel »
    m.couleur("ivoire", IVOIRE, "SmoothPlastic")
    m.pivot("Racine", (0, 0, 0))
    m.pivot("Corps", (0, 0.1, 3.15))
    m.pivot("Tete", (0, -0.85, 3.5))
    m.pivot2("Aile", (0.55, 0.0, 3.55))
    m.pivot2("BoutAile", (2.0, 0.15, 3.9))
    m.pivot2("Serre", (0.28, 0.1, 2.75))
    with m.art("Corps"):
        ax = (0, -1, 0.38)
        m.ell("corps", (0, 0.1, 3.2), (1.15, 0.55, 0.55), axe=ax, u=10, v=7)
        m.ell("ventre", (0, 0.0, 2.95), (1.0, 0.45, 0.33), axe=ax, u=10, v=6)
        m.plumes("corps", (0, 1.0, 2.95), (0, 1, -0.55), (0, 0, 1), 5, 1.2, 0.3, 0.6, epaisseur=0.05)
        # plumes lancéolées du dos qui pendent, croûtées de sel
        for k, (x, y) in enumerate(((0.3, 0.3), (-0.3, 0.55), (0.0, 0.8), (0.25, 0.0), (-0.2, 0.1))):
            m.ell("ventre", (x, y, 3.5 - 0.1 * (k % 2)), (0.55, 0.1, 0.05), axe=(0.1 * x, 1, -0.45), u=6, v=4)
        for (x, y, z, dx) in ((0.3, 0.35, 3.66, 0.3), (-0.35, 0.65, 3.6, -0.3), (0.05, 0.0, 3.72, 0.0)):
            m.cristal("sel", (x, y, z), (dx, 0.2, 1), 0.38, 0.12)
    with m.art("Tete"):
        cou = [(0, -0.85, 3.45), (0, -1.2, 3.9), (0, -0.85, 4.5), (0, -0.95, 5.05), (0, -1.3, 5.3)]
        m.tube("ventre", cou, [(0.36, 0.3), (0.22, 0.2), (0.17, 0.16), (0.18, 0.17), (0.2, 0.19)], cotes=7, debut="rond", fin="rond")
        m.ell("corps", (0, -1.38, 5.38), (0.48, 0.27, 0.27), axe=(0, -1, -0.1), u=9, v=6)
        m.ell("sombre", (0, -1.1, 5.55), (0.34, 0.1, 0.07), axe=(0, 1, 0.1), u=6, v=4)       # bandeau sombre
        m.tube("bec", [(0, -1.65, 5.34), (0, -2.4, 5.2), (0, -3.15, 4.92)], [(0.12, 0.13), (0.09, 0.1), (0.0, 0.0)], cotes=6, debut="rien", fin="pointe")
        m.tube("sombre", [(0, -1.85, 5.25), (0, -2.5, 5.1)], [(0.05, 0.03), (0.04, 0.03)], cotes=4, debut="rien", fin="rond")
        # crête : deux plumes en rubans, et un cristal de sel actif au sommet
        for s in (1, -1):
            m.tube("sombre", [(s * 0.1, -1.12, 5.55), (s * 0.12, -0.7, 5.7), (s * 0.1, -0.15, 5.55)], [(0.03, 0.02), (0.03, 0.02), (0.01, 0.01)], cotes=3, debut="rond", fin="rond")
            m.oeil((s * 0.2, -1.55, 5.45), 0.085, (s * 0.8, -0.6, 0.05), iris="oeil", paupiere="corps")
        m.cristal("sel", (0, -1.25, 5.55), (0, 0.5, 1), 0.45, 0.07)
        # collerette de plumes du cou
        for k in range(5):
            m.ell("ventre", (0, -1.0 - 0.05 * k, 3.95 + 0.08 * k), (0.04, 0.12, 0.34), rot=(0.3, 0, 0), u=6, v=4)
    for cote, s in (("G", 1), ("D", -1)):
        aile(m, cote, s, (0.55, 0.0, 3.55), (2.0, 0.15, 3.9), (4.3, 0.8, 3.2), None, 7, 2.0, 0.55, 7, 2.6, 0.5, "ventre", "sombre", "corps",
             ouverture_prim=0.5)
        with m.art("Aile" + cote):
            for (fx, dy) in ((0.35, 0.0), (0.75, 0.25)):
                bx = V((s * (0.55 + 1.45 * fx), 0.0, 3.62 + 0.3 * fx))
                m.cristal("sel", bx + V((0, 0.1 + dy * 0.3, 0.05)), (s * 0.3, 0.2, 1), 0.34, 0.1)
        with m.art("Serre" + cote):
            h = V((s * 0.28, 0.1, 2.75))
            m.ell("corps", h + V((0, 0.0, -0.1)), (0.22, 0.32, 0.42), u=7, v=5)
            m.tube("pattes", [h + V((0, 0, -0.35)), V((s * 0.3, 0.12, 1.55)), V((s * 0.3, 0.0, 0.1))], [(0.1, 0.1), (0.065, 0.07), (0.055, 0.06)], cotes=5, debut="rien", fin="rond")
            m.boule("pattes", V((s * 0.3, 0.12, 1.55)), 0.1, u=6, v=4)
            m.ell("pattes", V((s * 0.3, -0.25, 0.04)), (0.2, 0.45, 0.035), u=8, v=4)
            m.doigts("pattes", V((s * 0.3, -0.5, 0.05)), (s * 0.18, -1, 0), (0, 0, 1), 3, 0.35, 0.035, 0.4, courbe=0.0)
    return None
