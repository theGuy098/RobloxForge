"""Sous-familles humanoïdes (squelette Bipede) : noyé (naufragé), épouvantail ; plus tard brigand, sorcier.
Moteur commun : proportions P -> pivots, membres en trois segments (haut, milieu, bas) avec mains à doigts et pieds lisibles ;
chaque espèce ajoute sa tête, ses vêtements et ses modules (algues, paille, coquillages, crochet, faux)."""
import math

from noyau import V, Modele, miroir, teinte
from palettes import BOIS, CORDE, CUIR, FER, IVOIRE, SOMBRE, palette


def squelette_bipede(m, P):
    hh, ls = P["hh"], P["torse"]
    pen = P["pench"]
    z_sh = hh + ls
    m.pivot("Racine", (0, 0, 0))
    m.pivot("Bassin", (0, 0, hh))
    m.pivot("Poitrine", (0, -pen * 0.15, hh + 0.35))
    m.pivot("Cou", (0, -pen * 0.62, z_sh + 0.05))
    m.pivot("Tete", (0, -pen * 0.8, z_sh + P["cou"]))
    ey = -pen * 0.55
    av = P.get("avance", 0.0)          # bras qui pendent vers l'avant (posture voûtée, mains qui cherchent)
    m.pivot2("Epaule", (P["larg_ep"], ey, z_sh - 0.12))
    m.pivot2("Coude", (P["larg_ep"] + 0.1, ey - 0.1 - av * 0.5, z_sh - 0.12 - P["bras_h"]))
    m.pivot2("Main", (P["larg_ep"] + 0.08, ey - 0.2 - av, z_sh - 0.12 - P["bras_h"] - P["bras_a"]))
    m.pivot2("Hanche", (P["larg_h"], 0, hh - 0.05))
    m.pivot2("Genou", (P["larg_h"], -0.08, hh - 0.05 - P["jambe_h"]))
    m.pivot2("Pied", (P["larg_h"], 0.0, 0.22))


def main_ouverte(m, role, poignet, s, r, doigts=4, longueur=0.5):
    """Main ouverte, doigts vers le bas et un peu en avant, pouce écarté."""
    p = V(poignet)
    m.ell(role, p + V((0, -0.04, -0.2)), (r * 1.3, r * 0.8, r * 1.6), u=8, v=5)
    m.doigts(role, p + V((0, -0.03, -0.32)), (0, -0.25, -1), (1, 0, 0), doigts, longueur, r * 0.32, r * 2.0, courbe=0.6)
    m.tube(role, [p + V((-s * r * 0.9, -0.08, -0.2)), p + V((-s * r * 1.6, -0.16, -0.45)), p + V((-s * r * 1.5, -0.3, -0.62))], [r * 0.34, r * 0.3, r * 0.24],
           cotes=5, debut="rien", fin="rond")


def membres(m, P, R):
    """Bras (3 pièces) et jambes (3 pièces) des deux côtés. R : rôles {manche, avant, main, cuisse, mollet, pied} ; P : rayons."""
    pv = m.pivots
    ra, rj = P["r_bras"], P["r_jambe"]
    for cote, s in (("G", 1), ("D", -1)):
        e, c, a = pv["Epaule" + cote], pv["Coude" + cote], pv["Main" + cote]
        with m.art("Epaule" + cote):
            m.boule(R["manche"], e + V((0, 0, 0.02)), ra * 1.5, u=8, v=5)
            m.tube(R["manche"], [e, c], [ra * 1.35, ra * 1.05], cotes=6, debut="rien", fin="rond")
        with m.art("Coude" + cote):
            m.boule(R["avant"], c, ra * 1.05, u=7, v=4)
            m.tube(R["avant"], [c, a + V((0, 0, 0.1))], [ra * 1.05, ra * 0.8], cotes=6, debut="rien", fin="rond")
        h, g, p = pv["Hanche" + cote], pv["Genou" + cote], pv["Pied" + cote]
        with m.art("Hanche" + cote):
            m.boule(R["cuisse"], h, rj * 1.45, u=8, v=5)
            m.tube(R["cuisse"], [h, g], [rj * 1.4, rj * 1.05], cotes=6, debut="rien", fin="rond")
        with m.art("Genou" + cote):
            m.boule(R["mollet"], g, rj * 1.05, u=7, v=4)
            m.tube(R["mollet"], [g, p + V((0, 0, 0.1))], [rj * 1.05, rj * 0.8], cotes=6, debut="rien", fin="rond")
        with m.art("Pied" + cote):
            m.ell(R["pied"], p + V((0, -0.3, -0.12)), (rj * 1.3, rj * 3.0, rj * 0.85), u=8, v=5)
            m.boule(R["pied"], p + V((0, 0, 0.02)), rj * 0.9, u=6, v=4)


def visage(m, c, P, regard_y=-1.0, peau="peau", brow="peau", oeil="oeil", sombre="sombre", dents=True, bouche_ouverte=0.0, r=0.5, ko=1.0):
    """Visage intégré sur une tête centrée en c (rayon ~r) : arcades, orbites enfoncées, nez, bouche."""
    c = V(c)
    for s in (1, -1):
        m.ell(sombre, c + V((s * r * 0.4, -r * 0.8, r * 0.12)), (r * 0.2 * ko, r * 0.12, r * 0.15 * ko), axe=(s * 0.4, -1, 0), u=7, v=4)   # orbite
        m.ell(oeil, c + V((s * r * 0.4, -r * 0.88, r * 0.12)), (r * 0.12 * ko, r * 0.07, r * 0.09 * ko), axe=(s * 0.3, -1, 0), u=6, v=4)
        m.ell(brow, c + V((s * r * 0.42, -r * 0.76, r * 0.34)), (r * 0.26, r * 0.14, r * 0.1), axe=(s * 1, -0.3, -0.25), u=7, v=4)   # arcade
    m.cone(peau, c + V((0, -r * 0.85, -r * 0.02)), c + V((0, -r * 1.18, -r * 0.2)), r * 0.15, cotes=4)
    m.ell(sombre, c + V((0, -r * 0.8, -r * 0.45)), (r * 0.32, r * 0.1, r * 0.1 + bouche_ouverte), u=8, v=4)
    if dents:
        for k in range(4):
            x = (k - 1.5) * r * 0.14
            m.cone("ivoire", c + V((x, -r * 0.86, -r * 0.4)), c + V((x, -r * 0.88, -r * 0.4 - r * 0.15 - bouche_ouverte)), r * 0.04, cotes=3, debut="rien")


# --------------------------------------------------------------------------- naufragé errant
def naufrage_errant(m, region):
    tons, accent = palette(region)
    ardoise, sable, brique = tons
    peau = (176, 190, 180)               # chair noyée, gris-vert pâle : le visage se lit sur la chemise sombre
    m.couleur("peau", peau, "SmoothPlastic")
    m.couleur("chemise", (96, 116, 132), "Fabric")                     # chemise de marin détrempée, bleu marine passé
    m.couleur("pantalon", (116, 88, 66), "Fabric")
    m.couleur("algue", (66, 90, 66), "Fabric")
    m.couleur("fer", (118, 108, 100), "Metal")
    m.couleur("ivoire", IVOIRE, "SmoothPlastic")
    m.couleur("sombre", SOMBRE, "SmoothPlastic")
    m.couleur("oeil", accent, "Neon")         # accent : lueur d'écume dans les orbites, magie des noyés
    m.couleur("bois", (128, 108, 82), "Wood")                          # planche de coque grisée par le sel
    m.couleur("corde", CORDE, "Fabric")
    m.couleur("bouee", (214, 92, 80), "SmoothPlastic")                 # bouée corail : la touche de couleur des rives
    P = dict(hh=2.15, torse=1.6, pench=1.55, cou=0.12, larg_ep=1.0, larg_h=0.45, bras_h=1.3, bras_a=1.3, jambe_h=1.1, jambe_b=1.1,
             r_bras=0.22, r_jambe=0.27, avance=0.8)
    squelette_bipede(m, P)
    R = dict(manche="chemise", avant="peau", main="peau", cuisse="pantalon", mollet="pantalon", pied="peau")
    membres(m, P, R)
    pv = m.pivots
    hh = P["hh"]
    with m.art("Bassin"):
        m.ell("pantalon", (0, 0.0, hh), (0.78, 0.55, 0.5), u=10, v=6)
        m.tube("sombre", [(-0.8, -0.1, hh + 0.42), (0, -0.55, hh + 0.45), (0.8, -0.1, hh + 0.42)], [0.07] * 3, cotes=4, debut="rond")   # ceinture
        # bouée de sauvetage corail passée à la taille, quatre bandes blanches : on lit tout de suite le marin perdu en mer
        anneau = [(math.cos(k / 14 * math.tau) * 0.98, math.sin(k / 14 * math.tau) * 0.8, hh + 0.5) for k in range(15)]
        m.tube("bouee", anneau, [0.2] * 15, cotes=6, debut="rond", fin="rond")
        for k in range(4):
            a0 = (k * 3.5 + 0.7) / 14 * math.tau
            m.tube("ivoire", [(math.cos(a0 - 0.12) * 0.98, math.sin(a0 - 0.12) * 0.8, hh + 0.5), (math.cos(a0 + 0.12) * 0.98, math.sin(a0 + 0.12) * 0.8, hh + 0.5)],
                   [0.215, 0.215], cotes=6, debut="plat", fin="plat")
        for k in range(9):                       # pantalon en lambeaux : lanières à la hauteur des cuisses
            a = k / 9 * math.tau
            x, y = math.cos(a) * 0.72, math.sin(a) * 0.5
            m.ell("pantalon", (x, y, hh - 0.5 - 0.08 * (k % 3)), (0.1, 0.05, 0.3 + 0.07 * (k % 3)), rot=(0, 0, a), u=5, v=4)
    with m.art("Poitrine"):
        c = pv["Poitrine"]
        m.ell("peau", c + V((0, -0.2, 0.6)), (0.8, 0.62, 0.78), u=10, v=6)                   # ventre gonflé
        m.ell("chemise", c + V((0, -0.22, 1.15)), (0.92, 0.7, 0.85), u=10, v=6)              # chemise en loques
        m.ell("peau", c + V((0, 0.6, 1.72)), (0.82, 0.62, 0.62), u=8, v=5)                    # dos voûté, omoplates saillantes
        m.ell("chemise", c + V((0, 0.75, 1.5)), (0.9, 0.35, 0.8), u=8, v=5)
        # planche de coque arrachée, sanglée sur le dos : le naufrage, c'est elle
        m.boite("bois", c + V((0.15, 1.1, 1.3)), (0.5, 0.12, 2.6), rot=(0.18, 0, 0.12), plat=True)
        for (z, dx) in ((2.2, 0.0), (0.5, 0.15)):
            m.tube("corde", [c + V((-0.45, 0.95, z + 0.25)), c + V((0.0, 1.2, z)), c + V((0.45, 0.95, z - 0.25))], [0.06] * 3, cotes=4)
        # cordage : tour de cou qui retombe en boucles, un noeud de marin sur la poitrine
        m.tube("corde", [c + V((-0.6, -0.2, 2.05)), c + V((-0.3, -0.7, 1.95)), c + V((0.3, -0.72, 1.9)), c + V((0.62, -0.25, 2.0)), c + V((0.7, 0.2, 1.95))], [0.08] * 5, cotes=5)
        m.tube("corde", [c + V((0.1, -0.7, 1.9)), c + V((0.25, -0.85, 1.4)), c + V((-0.1, -0.9, 1.0)), c + V((0.2, -0.85, 0.5)), c + V((0.15, -0.75, 0.2))], [0.08, 0.075, 0.07, 0.06, 0.04], cotes=5)
        for k in range(8):                       # bas de chemise déchiqueté
            a = k / 8 * math.tau
            x, y = math.cos(a) * 0.78, math.sin(a) * 0.58
            m.cone("chemise", c + V((x, y - 0.2, 0.55)), c + V((x * 1.05, y - 0.2, 0.0 - 0.2 * (k % 3))), 0.13, cotes=3, debut="plat")
        # algues : écharpe sur les épaules, pendant devant
        m.tube("algue", [c + V((-0.85, -0.1, 1.9)), c + V((-0.3, -0.62, 1.7)), c + V((0.3, -0.7, 1.2)), c + V((0.4, -0.7, 0.5))], [0.12, 0.11, 0.09, 0.05], cotes=5, debut="rond")
        m.tube("algue", [c + V((0.85, 0.1, 1.9)), c + V((0.8, 0.5, 1.4)), c + V((0.6, 0.7, 0.6))], [0.1, 0.09, 0.04], cotes=5, debut="rond")
        for (x, y, z) in ((0.55, -0.45, 1.95), (0.35, -0.5, 2.0), (-0.6, -0.1, 2.0)):          # patelles accrochées
            m.cone("ivoire", c + V((x, y, z)), c + V((x * 1.05, y - 0.05, z + 0.22)), 0.11, cotes=5)
    with m.art("Cou"):
        m.tube("peau", [pv["Cou"] + V((0, 0.1, -0.1)), pv["Tete"] + V((0, -0.05, 0.05))], [0.27, 0.23], cotes=7, debut="rien", fin="rien")
    with m.art("Tete"):
        t = pv["Tete"]
        h0 = t + V((0, -0.12, 0.55))
        m.ell("peau", h0, (0.62, 0.68, 0.7), u=10, v=7)
        m.ell("peau", h0 + V((0, -0.1, -0.55)), (0.48, 0.5, 0.32), u=8, v=5)           # mâchoire lourde
        visage(m, h0, P, dents=True, bouche_ouverte=0.13, r=0.66, ko=1.6)
        # cheveux d'algue collés, avec coquillages
        for k in range(8):
            a = k / 8 * math.tau
            x, y = math.cos(a) * 0.38, math.sin(a) * 0.4
            m.tube("algue", [h0 + V((x, y, 0.45)), h0 + V((x * 1.4, y * 1.4, 0.2)), h0 + V((x * 1.55, y * 1.55 + 0.1, -0.35 - 0.1 * (k % 3)))], [0.09, 0.08, 0.03],
                   cotes=4, debut="rond")
        m.ell("algue", h0 + V((0, 0.05, 0.5)), (0.42, 0.4, 0.14), u=8, v=4)
        for (x, y, z) in ((0.35, -0.2, 0.5), (-0.4, 0.0, 0.42)):
            m.cone("ivoire", h0 + V((x, y, z)), h0 + V((x * 1.2, y * 1.2, z + 0.28)), 0.1, cotes=5)
    for cote, s in (("G", 1), ("D", -1)):
        a = pv["Main" + cote]
        with m.art("Main" + cote):
            if cote == "G":
                main_ouverte(m, "peau", a, s, 0.2, doigts=4, longueur=0.5)
                m.tube("corde", [a + V((0, 0.0, 0.05)), a + V((0.15, -0.2, -0.25)), a + V((0.25, -0.1, -0.8)), a + V((0.1, 0.3, -1.15))], [0.06, 0.05, 0.05, 0.035], cotes=4)
            else:
                # moignon, manchette de fer et crochet rouillé : le « crochet » du bestiaire
                m.tube("peau", [a + V((0, 0, 0.1)), a + V((0, -0.03, -0.12))], [0.2, 0.17], cotes=6, debut="rien", fin="rond")
                m.tube("fer", [a + V((0, 0, -0.05)), a + V((0, 0, -0.3))], [0.25, 0.25], cotes=7, debut="plat", fin="plat")
                m.tube("fer", [a + V((0, -0.02, -0.3)), a + V((0, -0.06, -0.62)), a + V((0, -0.35, -0.98)), a + V((0, -0.8, -0.95)), a + V((0, -0.95, -0.6))],
                       [0.12, 0.1, 0.09, 0.08, 0.0], cotes=5, debut="plat", fin="pointe")
    return P


# --------------------------------------------------------------------------- épouvantail cendré
def epouvantail_cendre(m, region):
    tons, accent = palette(region)
    sel, terre, vert = tons
    m.couleur("toile", (176, 150, 108), "Fabric")                       # toile de jute de la tête et des mains
    m.couleur("manteau", teinte(terre, dl=-0.02, ds=0.55), "Fabric")      # vieux manteau cendré
    m.couleur("manteau2", (126, 140, 100), "Fabric")      # doublure vert-gris : le ton végétal des champs
    m.couleur("paille", (206, 176, 108), "Fabric")
    m.couleur("chapeau", (96, 80, 62), "Fabric")
    m.couleur("bois", BOIS, "Wood")
    m.couleur("fer", (92, 98, 108), "Metal")
    m.couleur("corde", CORDE, "Fabric")
    m.couleur("sombre", SOMBRE, "SmoothPlastic")
    m.couleur("oeil", accent, "Neon")              # braises : l'accent (danger) est dans les orbites et la poitrine fendue
    m.couleur("ivoire", IVOIRE, "SmoothPlastic")
    P = dict(hh=2.6, torse=1.95, pench=0.4, cou=0.3, larg_ep=1.05, larg_h=0.38, bras_h=1.45, bras_a=1.4, jambe_h=1.3, jambe_b=1.3,
             r_bras=0.17, r_jambe=0.19)
    squelette_bipede(m, P)
    R = dict(manche="manteau", avant="manteau2", main="toile", cuisse="manteau2", mollet="manteau2", pied="chapeau")
    membres(m, P, R)
    pv = m.pivots
    hh = P["hh"]
    with m.art("Bassin"):
        m.ell("manteau2", (0, 0, hh), (0.62, 0.45, 0.45), u=9, v=5)
        m.tube("corde", [(-0.62, -0.05, hh + 0.38), (0, -0.46, hh + 0.4), (0.62, -0.05, hh + 0.38)], [0.06] * 3, cotes=4)
        for k in range(10):         # pans de manteau déchirés
            a = k / 10 * math.tau
            x, y = math.cos(a) * 0.66, math.sin(a) * 0.5
            m.cone("manteau", (x, y, hh + 0.2), (x * 1.15, y * 1.15, hh - 1.2 - 0.18 * (k % 3)), 0.17, cotes=3, debut="plat")
    with m.art("Poitrine"):
        c = pv["Poitrine"]
        m.ell("manteau", c + V((0, 0, 1.05)), (0.78, 0.52, 1.05), u=10, v=6)
        m.ell("manteau2", c + V((0, -0.3, 1.0)), (0.35, 0.3, 0.8), u=8, v=5)
        # poitrine fendue : braise vive (accent)
        m.ell("oeil", c + V((0.0, -0.46, 1.15)), (0.1, 0.06, 0.6), u=6, v=5)
        m.ell("oeil", c + V((0.12, -0.45, 0.8)), (0.06, 0.05, 0.3), rot=(0, 0.4, 0), u=5, v=4)
        # barre transversale d'épouvantail : la perche tient les épaules
        m.tube("bois", [c + V((-1.5, 0.35, 1.78)), c + V((1.5, 0.35, 1.78))], [0.08, 0.08], cotes=5, debut="rond", fin="rond")
        m.tube("bois", [c + V((0, 0.36, 0.2)), c + V((0, 0.36, 2.4))], [0.1, 0.1], cotes=5, debut="rond", fin="rond")
        for sgn in (1, -1):         # revers de manteau
            m.ell("manteau2", c + V((sgn * 0.5, -0.42, 1.6)), (0.16, 0.08, 0.5), rot=(0, sgn * -0.35, 0), u=6, v=4)
        for (x, z) in ((0.7, 1.7), (-0.75, 1.3), (0.3, 0.3), (-0.3, 0.1)):   # paille qui sort des déchirures
            for k in range(4):
                m.fil("paille", [c + V((x, -0.35, z)), c + V((x + (k - 1.5) * 0.12, -0.55, z - 0.2 - 0.08 * k)), c + V((x + (k - 1.5) * 0.22, -0.6, z - 0.55 - 0.1 * k))], 0.03, cotes=3)
    with m.art("Cou"):
        m.tube("toile", [pv["Cou"], pv["Tete"] + V((0, 0, 0.05))], [0.24, 0.2], cotes=6, debut="rien", fin="rien")
        for k in range(8):          # paille au col
            a = k / 8 * math.tau
            m.fil("paille", [pv["Cou"] + V((math.cos(a) * 0.2, math.sin(a) * 0.2, 0.0)), pv["Cou"] + V((math.cos(a) * 0.42, math.sin(a) * 0.42, 0.18)),
                             pv["Cou"] + V((math.cos(a) * 0.6, math.sin(a) * 0.6, 0.1))], 0.028, cotes=3)
    with m.art("Tete"):
        t = pv["Tete"]
        h0 = t + V((0, -0.05, 0.68))
        m.ell("toile", h0, (0.72, 0.74, 0.84), u=10, v=7)
        m.ell("toile", h0 + V((0, 0.02, -0.62)), (0.38, 0.4, 0.2), u=8, v=4)    # ficelle de col
        for s in (1, -1):
            m.ell("sombre", h0 + V((s * 0.26, -0.55, 0.1)), (0.17, 0.12, 0.2), axe=(s * 0.4, -1, 0), u=7, v=5)   # orbite creuse
            m.ell("oeil", h0 + V((s * 0.26, -0.58, 0.08)), (0.09, 0.05, 0.12), axe=(s * 0.3, -1, 0), u=6, v=4)     # braise
        # bouche cousue : fil et points
        m.tube("sombre", [h0 + V((-0.3, -0.6, -0.28)), h0 + V((0, -0.66, -0.34)), h0 + V((0.3, -0.6, -0.28))], [0.035] * 3, cotes=3)
        for k in range(5):
            x = -0.26 + k * 0.13
            m.fil("sombre", [h0 + V((x, -0.64, -0.2)), h0 + V((x, -0.66, -0.46))], 0.025, cotes=3)
        m.cone("toile", h0 + V((0, -0.62, -0.02)), h0 + V((0, -0.9, -0.14)), 0.1, cotes=4)    # nez en pointe de sac
        # chapeau de paillasson : large bord affaissé d'un côté, calotte cabossée, bande de corde
        m.ell("chapeau", h0 + V((0, 0, 0.55)), (1.2, 1.2, 0.09), rot=(0.0, 0.18, 0), u=12, v=4)
        m.tube("chapeau", [h0 + V((0, 0, 0.55)), h0 + V((0.05, 0.02, 0.9)), h0 + V((0.14, 0.0, 1.2))], [(0.55, 0.55), (0.46, 0.46), (0.3, 0.3)], cotes=8, debut="rien", fin="rond")
        m.tube("corde", [h0 + V((0.5, -0.2, 0.7)), h0 + V((0, -0.55, 0.7)), h0 + V((-0.5, -0.2, 0.7)), h0 + V((-0.5, 0.2, 0.7)), h0 + V((0, 0.55, 0.7)), h0 + V((0.5, 0.2, 0.7))], [0.05] * 6, cotes=4)
        for k in range(9):          # paille sous le bord
            a = k / 9 * math.tau
            m.fil("paille", [h0 + V((math.cos(a) * 0.5, math.sin(a) * 0.5, 0.42)), h0 + V((math.cos(a) * 0.7, math.sin(a) * 0.7, 0.1)), h0 + V((math.cos(a) * 0.85, math.sin(a) * 0.85, -0.2))], 0.03, cotes=3)
    for cote, s in (("G", 1), ("D", -1)):
        a = pv["Main" + cote]
        with m.art("Main" + cote):
            # gant de toile, paille aux poignets
            main_ouverte(m, "toile", a, s, 0.2, doigts=4, longueur=0.42)
            for k in range(5):
                m.fil("paille", [a + V(((k - 2) * 0.06, 0.0, 0.1)), a + V(((k - 2) * 0.14, -0.1, -0.1)), a + V(((k - 2) * 0.2, -0.12, -0.35))], 0.028, cotes=3)
            if cote == "D":
                # la faux : long manche tenu dans le poing, lame courbe au sommet
                bas, haut = a + V((0.0, -0.08, -1.6)), a + V((0.0, -0.12, 2.5))
                m.tube("bois", [bas, haut], [0.07, 0.06], cotes=5, debut="rond", fin="rond")
                m.tube("fer", [haut + V((0, 0.0, -0.05)), haut + V((0, -0.8, 0.28)), haut + V((0, -1.55, 0.08)), haut + V((0, -2.0, -0.35))], [(0.04, 0.2), (0.04, 0.3), (0.04, 0.22), (0.0, 0.0)],
                       cotes=4, debut="plat", fin="pointe", plat=True, ref=(1, 0, 0))
        with m.art("Pied" + cote):
            p = pv["Pied" + cote]
            for k in range(5):       # paille qui déborde des bottes
                m.fil("paille", [p + V(((k - 2) * 0.08, -0.5, 0.0)), p + V(((k - 2) * 0.12, -0.78, -0.03)), p + V(((k - 2) * 0.2, -0.95, -0.12))], 0.028, cotes=3)
    return P
