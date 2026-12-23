"""Sous-famille « brigand » (squelette Bipede) : six silhouettes humanoïdes distinctes bâties sur le même moteur que le naufragé.
Chaque espèce fixe ses proportions (jambes, torse, tête), son couvre-chef, son vêtement et son arme ; le nom se lit dans la forme :
brigand du phare (gobelin à la lanterne), chasseur du phare (grand harponneur en ciré), lancier salé (casque, bouclier de coquilles),
saunier creux (capuche vide, râteau à sel), pillard des salines (petit voleur, sac et sceptre à orbe), garde des moulins (marteau-meule).
Budget : 26 à 30 pièces, ~3000 triangles."""
import math

from famille_humanoide import main_ouverte, membres, squelette_bipede, visage
from noyau import V, teinte
from palettes import BOIS, CORDE, CUIR, FER, IVOIRE, SOMBRE, palette


def couleurs_communes(m, accent, peau):
    m.couleur("peau", peau, "SmoothPlastic")
    m.couleur("sombre", SOMBRE, "SmoothPlastic")
    m.couleur("ivoire", IVOIRE, "SmoothPlastic")
    m.couleur("oeil", accent, "Neon")
    m.couleur("cuir", CUIR, "Fabric")
    m.couleur("bois", BOIS, "Wood")
    m.couleur("fer", FER, "Metal")
    m.couleur("corde", CORDE, "Fabric")


def tronc(m, P, R, bas="pantalon", gilet="gilet", ceinture="cuir", jupe=None, torse_r=(0.85, 0.62, 0.9)):
    """Bassin, poitrine et cou communs. Retourne les pivots."""
    pv = m.pivots
    hh = P["hh"]
    with m.art("Bassin"):
        m.ell(bas, (0, 0, hh), (0.8, 0.56, 0.52), u=9, v=5)
        m.tube(ceinture, [(-0.82, -0.05, hh + 0.4), (0, -0.58, hh + 0.45), (0.82, -0.05, hh + 0.4), (0, 0.55, hh + 0.45), (-0.82, -0.05, hh + 0.4)], [0.1] * 5, cotes=5)
        if jupe:
            for k in range(8):
                a = k / 8 * math.tau
                m.cone(jupe, (math.cos(a) * 0.72, math.sin(a) * 0.5, hh + 0.3), (math.cos(a) * 0.82, math.sin(a) * 0.6, hh - 0.75 - 0.1 * (k % 2)), 0.17, cotes=3, debut="plat")
    with m.art("Poitrine"):
        c = pv["Poitrine"]
        m.ell(gilet, c + V((0, -0.05, 0.9)), torse_r, u=10, v=6)
        m.ell(gilet, c + V((0, 0.2, 1.45)), (torse_r[0] * 0.95, torse_r[1] * 0.85, 0.5), u=8, v=5)        # épaules et dos
    with m.art("Cou"):
        m.tube("peau", [pv["Cou"] + V((0, 0.05, -0.1)), pv["Tete"] + V((0, -0.02, 0.05))], [0.25, 0.22], cotes=6, debut="rien", fin="rien")


def tete_base(m, P, r=0.66, crane="peau", ko=1.2, dents=True, ouverte=0.06, haut=0.55):
    """Crâne ellipsoïde + mâchoire + visage lisible. Retourne le centre de la tête."""
    t = m.pivots["Tete"]
    h0 = t + V((0, -0.1, haut))
    m.ell(crane, h0, (r * 0.95, r * 1.02, r * 1.05), u=10, v=7)
    m.ell(crane, h0 + V((0, -0.08, -r * 0.8)), (r * 0.7, r * 0.72, r * 0.46), u=8, v=5)
    visage(m, h0, P, dents=dents, bouche_ouverte=ouverte, r=r, ko=ko)
    return h0


def oreilles(m, h0, r, longueur=0.9, role="peau"):
    for s in (1, -1):
        m.cone(role, h0 + V((s * r * 0.85, r * 0.1, r * 0.15)), h0 + V((s * (r * 0.85 + longueur), r * 0.35, r * 0.65)), r * 0.24, cotes=4)


def lance(m, a, longueur_haut, role_pointe="fer", barbelee=False, bas=1.0):
    """Hampe tenue au poing `a` (pivot Main), pointe de fer vers le haut."""
    haut = a + V((0, -0.1, longueur_haut))
    m.tube("bois", [a + V((0, -0.06, -bas)), haut], [0.12, 0.1], cotes=5, debut="rond", fin="rond")
    m.cone(role_pointe, haut + V((0, 0, -0.1)), haut + V((0, 0, 1.0)), 0.3, cotes=4, debut="plat")
    if barbelee:
        for s in (1, -1):
            m.cone(role_pointe, haut + V((0, 0, 0.2)), haut + V((s * 0.5, 0, -0.25)), 0.11, cotes=3, debut="plat")
    return haut


# --------------------------------------------------------------------------- brigand du phare : gobelin à la lanterne
def brigand_du_phare(m, region):
    tons, accent = palette(region)
    ardoise, sable, brique = tons
    couleurs_communes(m, accent, (150, 170, 120))
    m.couleur("gilet", brique, "Fabric")                                 # gilet brique
    m.couleur("pantalon", ardoise, "Fabric")
    m.couleur("bandana", (222, 96, 84), "Fabric")                        # bandana corail : la touche de couleur des rives
    P = dict(hh=1.35, torse=1.55, pench=0.55, cou=0.22, larg_ep=1.05, larg_h=0.5, bras_h=1.15, bras_a=1.1, jambe_h=0.9, jambe_b=0.9,
             r_bras=0.24, r_jambe=0.29)
    squelette_bipede(m, P)
    R = dict(manche="gilet", avant="peau", main="peau", cuisse="pantalon", mollet="pantalon", pied="cuir")
    membres(m, P, R)
    tronc(m, P, R, bas="pantalon", gilet="gilet", torse_r=(0.95, 0.7, 0.9))
    hh = P["hh"]
    with m.art("Bassin"):       # lanterne de phare accrochée à la ceinture : verre luisant (accent d'écume)
        m.tube("fer", [(0.75, -0.45, hh + 0.35), (0.85, -0.55, hh - 0.35)], [0.05, 0.05], cotes=4)
        m.ell("oeil", (0.88, -0.58, hh - 0.62), (0.2, 0.2, 0.28), u=7, v=5)
        m.cone("fer", (0.88, -0.58, hh - 0.35), (0.88, -0.58, hh - 0.18), 0.22, cotes=6, debut="plat")
    with m.art("Tete"):
        r = 0.78
        h0 = tete_base(m, P, r=r, ko=1.3, ouverte=0.1)
        oreilles(m, h0, r, longueur=1.0)
        m.ell("bandana", h0 + V((0, 0.0, r * 0.62)), (r * 1.02, r * 1.05, r * 0.4), u=10, v=5)           # bandana noué
        for k in (1, -1):
            m.cone("bandana", h0 + V((k * 0.1, r * 0.9, r * 0.5)), h0 + V((k * 0.45, r * 1.45, r * 0.15)), 0.14, cotes=4)
    with m.art("MainD"):
        a = m.pivots["MainD"]
        main_ouverte(m, "peau", a, -1, 0.22, doigts=3, longueur=0.4)
        lance(m, a, 3.9, barbelee=True)
    with m.art("MainG"):
        main_ouverte(m, "peau", m.pivots["MainG"], 1, 0.22, doigts=3, longueur=0.4)


# --------------------------------------------------------------------------- chasseur du phare : harponneur en ciré
def chasseur_du_phare(m, region):
    tons, accent = palette(region)
    ardoise, sable, brique = tons
    couleurs_communes(m, accent, (196, 150, 126))
    m.couleur("cire", (226, 168, 52), "Fabric")                          # ciré jaune de pêcheur : la touche vive des rives
    m.couleur("pantalon", teinte(ardoise, dl=-0.12), "Fabric")
    m.couleur("gilet", teinte(ardoise, dl=-0.02), "Fabric")
    P = dict(hh=3.0, torse=2.0, pench=0.5, cou=0.3, larg_ep=1.05, larg_h=0.42, bras_h=1.5, bras_a=1.4, jambe_h=1.5, jambe_b=1.5,
             r_bras=0.2, r_jambe=0.25)
    squelette_bipede(m, P)
    R = dict(manche="cire", avant="cire", main="peau", cuisse="pantalon", mollet="cuir", pied="cuir")
    membres(m, P, R)
    tronc(m, P, R, bas="pantalon", gilet="cire", torse_r=(0.9, 0.62, 1.05))
    hh = P["hh"]
    with m.art("Bassin"):       # pans du ciré qui tombent jusqu'aux genoux
        for k in range(9):
            a = k / 9 * math.tau
            m.cone("cire", (math.cos(a) * 0.75, math.sin(a) * 0.55, hh + 0.2), (math.cos(a) * 0.95, math.sin(a) * 0.72, hh - 1.15 - 0.12 * (k % 3)), 0.2, cotes=3, debut="plat")
    with m.art("Poitrine"):     # rouleau de corde en bandoulière
        c = m.pivots["Poitrine"]
        m.tube("corde", [c + V((-0.7, -0.35, 2.05)), c + V((-0.1, -0.7, 1.4)), c + V((0.6, -0.55, 0.6)), c + V((0.3, 0.3, 0.3))], [0.13] * 4, cotes=5)
    with m.art("Tete"):
        r = 0.6
        h0 = tete_base(m, P, r=r, ko=1.0, dents=False, ouverte=0.0)
        m.ell("cire", h0 + V((0, 0.0, r * 0.7)), (r * 1.1, r * 1.1, r * 0.55), u=10, v=5)          # suroît : calotte
        m.ell("cire", h0 + V((0, 0.55, r * 0.35)), (r * 1.0, r * 0.7, r * 0.35), rot=(0.5, 0, 0), u=8, v=4)     # rabat de nuque
        m.ell("cire", h0 + V((0, -0.0, r * 0.45)), (r * 1.55, r * 1.55, 0.06), u=12, v=3)           # large bord
        m.ell("sombre", h0 + V((0, -r * 0.7, -r * 0.2)), (r * 0.6, r * 0.2, r * 0.45), u=6, v=4)    # barbe sombre
    with m.art("MainD"):        # harpon barbelé
        a = m.pivots["MainD"]
        main_ouverte(m, "peau", a, -1, 0.2, doigts=4, longueur=0.4)
        haut = lance(m, a, 5.4, barbelee=True, bas=1.2)
        m.tube("corde", [haut + V((0, 0, -0.3)), haut + V((0.4, 0.2, -1.0)), haut + V((0.1, 0.3, -1.8))], [0.04] * 3, cotes=4)
    with m.art("MainG"):
        main_ouverte(m, "peau", m.pivots["MainG"], 1, 0.2, doigts=4, longueur=0.4)


# --------------------------------------------------------------------------- lancier salé : casque et bouclier de coquilles
def lancier_sale(m, region):
    tons, accent = palette(region)
    ardoise, sable, brique = tons
    couleurs_communes(m, accent, (158, 178, 168))
    m.couleur("gilet", teinte(sable, dl=-0.12, ds=0.8), "Fabric")
    m.couleur("pantalon", ardoise, "Fabric")
    m.couleur("casque", (140, 150, 156), "Metal")
    m.couleur("coquille", (232, 214, 196), "Sand")                       # bouclier de coquillages
    m.couleur("crete", (66, 170, 160), "Fabric")                         # cimier teal
    P = dict(hh=2.0, torse=1.7, pench=0.5, cou=0.25, larg_ep=1.1, larg_h=0.5, bras_h=1.3, bras_a=1.3, jambe_h=1.0, jambe_b=1.0,
             r_bras=0.24, r_jambe=0.3)
    squelette_bipede(m, P)
    R = dict(manche="casque", avant="gilet", main="peau", cuisse="pantalon", mollet="cuir", pied="cuir")
    membres(m, P, R)
    tronc(m, P, R, bas="pantalon", gilet="gilet", jupe="cuir", torse_r=(1.0, 0.7, 0.95))
    with m.art("Tete"):
        r = 0.68
        h0 = tete_base(m, P, r=r, ko=1.1, dents=True, ouverte=0.05)
        oreilles(m, h0, r, longueur=0.8)
        m.ell("casque", h0 + V((0, 0.05, r * 0.5)), (r * 1.1, r * 1.12, r * 0.75), u=10, v=6)       # casque rond
        m.tube("casque", [h0 + V((0, -r * 0.95, r * 0.6)), h0 + V((0, -r * 0.98, -r * 0.1))], [0.1, 0.1], cotes=4)   # nasal
        m.tube("crete", [h0 + V((0, -r * 0.6, r * 1.15)), h0 + V((0, 0, r * 1.7)), h0 + V((0, r * 0.9, r * 1.3)), h0 + V((0, r * 1.2, r * 0.6))], [0.14, 0.22, 0.18, 0.08], cotes=5, debut="rond", fin="rond")
    with m.art("MainD"):
        a = m.pivots["MainD"]
        main_ouverte(m, "peau", a, -1, 0.24, doigts=3, longueur=0.45)
        lance(m, a, 4.4, bas=1.2)
    with m.art("MainG"):        # le bouclier est porté à la main gauche : disque de bois, coquilles clouées, umbo de fer
        a = m.pivots["MainG"]
        main_ouverte(m, "peau", a, 1, 0.24, doigts=3, longueur=0.45)
        c = a + V((0.35, -0.55, 0.5))
        m.tube("bois", [c + V((0.05, 0.0, 0)), c + V((0.05, -0.3, 0))], [1.2, 1.2], cotes=10, debut="plat", fin="plat", ref=(0, 0, 1), plat=True)
        for k in range(7):
            ang = k / 7 * math.tau
            m.ell("coquille", c + V((0.05 + math.cos(ang) * 0.8, -0.36, math.sin(ang) * 0.8)), (0.28, 0.07, 0.24), rot=(0, 0, ang), u=6, v=4)
        m.ell("coquille", c + V((0.05, -0.4, 0)), (0.3, 0.1, 0.3), u=6, v=4)


# --------------------------------------------------------------------------- saunier creux : capuche vide et râteau à sel
def saunier_creux(m, region):
    tons, accent = palette(region)
    sel, terre, vert = tons
    couleurs_communes(m, accent, (196, 190, 178))
    m.couleur("robe", (206, 198, 176), "Fabric")                         # robe blanchie par le sel
    m.couleur("robe2", teinte(terre, dl=0.02, ds=0.8), "Fabric")         # tablier de cuir de terre
    m.couleur("capuche", (150, 154, 126), "Fabric")                      # capuche vert-gris
    m.couleur("sel", (236, 234, 224), "Sand")
    m.couleur("vide", (44, 38, 40), "SmoothPlastic")
    P = dict(hh=2.7, torse=2.0, pench=0.9, cou=0.25, larg_ep=1.0, larg_h=0.42, bras_h=1.5, bras_a=1.5, jambe_h=1.3, jambe_b=1.3,
             r_bras=0.19, r_jambe=0.23, avance=0.25)
    squelette_bipede(m, P)
    R = dict(manche="robe", avant="robe", main="peau", cuisse="robe", mollet="robe2", pied="cuir")
    membres(m, P, R)
    tronc(m, P, R, bas="robe", gilet="robe", ceinture="corde", jupe="robe2", torse_r=(0.85, 0.6, 1.0))
    with m.art("Poitrine"):     # croûtes de sel cristallisé sur les épaules et le dos
        c = m.pivots["Poitrine"]
        for (x, y, z, h) in ((-0.7, 0.2, 2.0, 0.5), (0.65, 0.25, 2.05, 0.6), (0.0, 0.55, 1.8, 0.45), (-0.2, 0.5, 2.15, 0.4)):
            m.cristal("sel", c + V((x, y, z)), (x * 0.4, 0.2, 1), h, 0.15, cotes=5)
    with m.art("Tete"):         # capuche profonde : l'intérieur est vide, seuls deux points d'ambre y brillent
        t = m.pivots["Tete"]
        h0 = t + V((0, -0.1, 0.62))
        r = 0.7
        m.ell("capuche", h0 + V((0, 0.1, 0.05)), (r * 1.15, r * 1.2, r * 1.2), u=10, v=7)
        m.ell("capuche", h0 + V((0, 0.5, -0.45)), (r * 1.0, r * 0.7, r * 0.9), u=8, v=5)
        m.ell("vide", h0 + V((0, -r * 0.82, -0.02)), (r * 0.72, r * 0.35, r * 0.82), u=9, v=6)       # trou noir de la capuche
        for s in (1, -1):
            m.ell("oeil", h0 + V((s * r * 0.32, -r * 1.08, 0.08)), (r * 0.15, r * 0.06, r * 0.2), axe=(s * 0.3, -1, 0), u=6, v=4)
        m.cone("capuche", h0 + V((0, 0.0, r * 1.15)), h0 + V((0, 0.5, r * 1.95)), r * 0.45, cotes=6)    # pointe de capuche retombante
    with m.art("MainD"):        # râteau à sel : long manche, traverse et dents
        a = m.pivots["MainD"]
        main_ouverte(m, "peau", a, -1, 0.19, doigts=3, longueur=0.4)
        haut = a + V((0, -0.2, 4.6))
        m.tube("bois", [a + V((0, -0.05, -1.0)), haut], [0.12, 0.1], cotes=5, debut="rond", fin="rond")
        m.tube("bois", [haut + V((-1.1, -0.1, 0.0)), haut + V((1.1, -0.1, 0.0))], [0.12, 0.12], cotes=5, debut="plat", fin="plat")
        for k in range(6):
            x = -0.95 + k * 0.38
            m.cone("fer", haut + V((x, -0.1, 0.0)), haut + V((x, -0.1, -0.95)), 0.1, cotes=4, debut="plat")
    with m.art("MainG"):
        main_ouverte(m, "peau", m.pivots["MainG"], 1, 0.19, doigts=4, longueur=0.45)


# --------------------------------------------------------------------------- pillard des salines : petit voleur, sac et sceptre à orbe
def pillard_des_salines(m, region):
    tons, accent = palette(region)
    sel, terre, vert = tons
    couleurs_communes(m, accent, (190, 150, 120))
    m.couleur("haillons", (150, 120, 84), "Fabric")                       # haillons de terre
    m.couleur("haillons2", (124, 138, 98), "Fabric")                      # pièces vert-gris
    m.couleur("sac", (176, 142, 92), "Fabric")
    m.couleur("orbe", (236, 188, 80), "Neon")                             # orbes de butin ambrés (accent)
    P = dict(hh=1.1, torse=1.5, pench=1.2, cou=0.15, larg_ep=0.95, larg_h=0.45, bras_h=1.2, bras_a=1.2, jambe_h=0.75, jambe_b=0.75,
             r_bras=0.2, r_jambe=0.25, avance=0.4)
    squelette_bipede(m, P)
    R = dict(manche="haillons", avant="peau", main="peau", cuisse="haillons2", mollet="haillons", pied="cuir")
    membres(m, P, R)
    tronc(m, P, R, bas="haillons2", gilet="haillons", ceinture="corde", jupe="haillons2", torse_r=(0.85, 0.65, 0.85))
    with m.art("Poitrine"):     # gros sac de butin sur le dos, goulot noué, orbes qui dépassent
        c = m.pivots["Poitrine"]
        m.ell("sac", c + V((0, 0.95, 1.15)), (0.95, 0.75, 1.05), rot=(0.25, 0, 0), u=9, v=6)
        m.tube("sac", [c + V((0, 0.8, 2.0)), c + V((0, 0.6, 2.45))], [0.35, 0.18], cotes=6, debut="rien", fin="rond")
        for (x, z) in ((-0.15, 2.5), (0.18, 2.55)):
            m.ell("orbe", c + V((x, 0.58, z)), (0.2, 0.2, 0.2), u=6, v=4)
        m.tube("corde", [c + V((-0.7, -0.45, 1.7)), c + V((0.0, 0.7, 2.0)), c + V((0.7, -0.45, 1.7))], [0.06] * 3, cotes=4)
    with m.art("Tete"):
        r = 0.74
        h0 = tete_base(m, P, r=r, ko=1.25, ouverte=0.1)
        oreilles(m, h0, r, longueur=0.7)
        m.ell("haillons", h0 + V((0, 0.12, r * 0.55)), (r * 1.08, r * 1.1, r * 0.6), u=10, v=5)         # chapeau de chiffon
        m.cone("haillons", h0 + V((0.1, 0.3, r * 0.9)), h0 + V((0.85, 0.6, r * 0.5)), r * 0.35, cotes=5)
    with m.art("MainD"):        # sceptre volé : bâton tordu surmonté d'une orbe lumineuse
        a = m.pivots["MainD"]
        main_ouverte(m, "peau", a, -1, 0.2, doigts=3, longueur=0.4)
        haut = a + V((0, -0.15, 2.2))
        m.tube("bois", [a + V((0, -0.05, -0.8)), a + V((0.1, -0.1, 0.8)), haut], [0.1, 0.09, 0.09], cotes=5, debut="rond", fin="rond")
        m.ell("orbe", haut + V((0, 0, 0.32)), (0.3, 0.3, 0.3), u=8, v=6)
        for k in range(3):
            ang = k / 3 * math.tau
            m.cone("fer", haut + V((math.cos(ang) * 0.12, math.sin(ang) * 0.12, -0.08)), haut + V((math.cos(ang) * 0.34, math.sin(ang) * 0.34, 0.5)), 0.06, cotes=3, debut="plat")
    with m.art("MainG"):
        main_ouverte(m, "peau", m.pivots["MainG"], 1, 0.2, doigts=4, longueur=0.4)


# --------------------------------------------------------------------------- garde des moulins : capuche et marteau-meule
def garde_des_moulins(m, region):
    tons, accent = palette(region)
    sel, terre, vert = tons
    couleurs_communes(m, accent, (176, 160, 138))
    m.couleur("cape", (112, 128, 96), "Fabric")                           # cape vert-gris
    m.couleur("tabard", (214, 190, 120), "Fabric")                        # tabard ocre (touche chaude)
    m.couleur("pantalon", teinte(terre, dl=0.0), "Fabric")
    m.couleur("pierre", (170, 160, 140), "Slate")
    P = dict(hh=2.2, torse=1.9, pench=0.35, cou=0.28, larg_ep=1.2, larg_h=0.5, bras_h=1.4, bras_a=1.35, jambe_h=1.15, jambe_b=1.15,
             r_bras=0.27, r_jambe=0.3)
    squelette_bipede(m, P)
    R = dict(manche="cape", avant="tabard", main="peau", cuisse="pantalon", mollet="cuir", pied="cuir")
    membres(m, P, R)
    tronc(m, P, R, bas="pantalon", gilet="tabard", torse_r=(1.0, 0.72, 1.0))
    with m.art("Poitrine"):     # cape lourde sur les épaules, retombant dans le dos
        c = m.pivots["Poitrine"]
        m.ell("cape", c + V((0, 0.35, 1.3)), (1.25, 0.55, 1.2), u=10, v=6)
        for k in range(7):
            x = -0.95 + k * 0.32
            m.cone("cape", c + V((x, 0.55, 0.9)), c + V((x * 1.05, 0.7, -0.5 - 0.15 * (k % 2))), 0.2, cotes=3, debut="plat")
    with m.art("Tete"):
        r = 0.66
        h0 = tete_base(m, P, r=r, ko=1.1, ouverte=0.05)
        oreilles(m, h0, r, longueur=0.75)
        m.ell("cape", h0 + V((0, 0.4, 0.15)), (r * 1.2, r * 1.0, r * 1.15), rot=(0.15, 0, 0), u=10, v=6)           # capuche, visage dégagé
        m.cone("cape", h0 + V((0, 0.5, r * 0.9)), h0 + V((0, 1.1, r * 0.5)), r * 0.4, cotes=5)
    with m.art("MainD"):        # marteau-meule : manche court et gros disque de pierre
        a = m.pivots["MainD"]
        main_ouverte(m, "peau", a, -1, 0.27, doigts=4, longueur=0.5)
        haut = a + V((0, -0.1, 2.7))
        m.tube("bois", [a + V((0, -0.05, -0.9)), haut], [0.13, 0.11], cotes=5, debut="rond", fin="rond")
        m.tube("pierre", [haut + V((-0.75, 0, 0.0)), haut + V((0.75, 0, 0.0))], [0.8, 0.8], cotes=10, debut="plat", fin="plat", ref=(0, 0, 1), plat=True)
        m.tube("fer", [haut + V((-0.78, 0, 0.0)), haut + V((-0.9, 0, 0.0))], [0.3, 0.3], cotes=6, debut="plat", fin="plat")
    with m.art("MainG"):
        main_ouverte(m, "peau", m.pivots["MainG"], 1, 0.27, doigts=4, longueur=0.5)
