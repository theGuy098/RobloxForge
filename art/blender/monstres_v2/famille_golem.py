"""Sous-famille « golem » (squelette Massif : Bassin, Poitrine, Tete ; Epaule/Coude/Poing ; Hanche/Genou/Pied).
Blocs de pierre aux arêtes adoucies, bandes de tissu et de fer, fissures lumineuses (l'accent de la région). Variante « moulin » :
meunier fendu, ailes de moulin dans le dos, meules aux épaules, bonnet de toile."""
import math

from noyau import V, Modele, miroir, teinte
from palettes import BOIS, CORDE, FER, IVOIRE, SOMBRE, palette


def meule(m, role, c, rayon, epaisseur, axe):
    """Disque de pierre (meule) : tube court bouché à plat, orienté selon `axe`."""
    axe = V(axe).normalized()
    m.tube(role, [V(c) - axe * epaisseur / 2, V(c) + axe * epaisseur / 2], [rayon, rayon], cotes=12, debut="plat", fin="plat", plat=True)


def aile_moulin(m, hub, angle, longueur, role_bois, role_toile, largeur=1.35):
    """Une pale de moulin dans le plan XZ autour de l'axe Y du moyeu : deux montants, cinq traverses, une toile."""
    hub = V(hub)
    d = V((math.cos(angle), 0, math.sin(angle)))
    lat = V((-math.sin(angle), 0, math.cos(angle)))
    a0, a1 = 0.9, longueur
    for off in (0.0, largeur):
        m.tube(role_bois, [hub + d * a0 + lat * off, hub + d * a1 + lat * off], [0.085, 0.085], cotes=4, debut="plat", fin="plat")
    for k in range(6):
        t = a0 + (a1 - a0) * k / 5
        m.tube(role_bois, [hub + d * t, hub + d * t + lat * largeur], [0.06, 0.06], cotes=4, debut="plat", fin="plat")
    # panneau de toile : plaque mince dans le plan de rotation, entre les montants
    centre = hub + d * (a0 + (a1 - a0) * 0.62) + lat * largeur * 0.5 + V((0, 0.06, 0))
    m.boite(role_toile, centre, ((a1 - a0) * 0.7, largeur * 0.82, 0.05), axe=d, haut=(0, 1, 0), plat=True)


def meunier_fendu(m, region):
    tons, accent = palette(region)
    sel, terre, vert = tons
    pierre = (176, 160, 132)             # pierre claire de la fiche du bestiaire
    m.couleur("pierre", pierre, "Slate")
    m.couleur("pierre2", (128, 138, 104), "Slate")            # pierre moussue vert-gris : le ton végétal des champs
    m.couleur("toile", (226, 190, 118), "Fabric")                # toile des ailes ocre doré, la touche chaude des champs
    m.couleur("bois", (96, 70, 50), "Wood")
    m.couleur("corde", CORDE, "Fabric")
    m.couleur("fer", (110, 112, 118), "Metal")
    m.couleur("oeil", accent, "Neon")              # accent : fissure ardente et regard
    m.couleur("sombre", SOMBRE, "SmoothPlastic")
    hh = 3.2
    z_sh = 6.4
    m.pivot("Racine", (0, 0, 0))
    m.pivot("Bassin", (0, 0, hh))
    m.pivot("Poitrine", (0, -0.2, hh + 0.5))
    m.pivot("Tete", (0, -0.5, z_sh + 0.5))
    m.pivot2("Epaule", (2.6, -0.2, z_sh - 0.3))
    m.pivot2("Coude", (3.0, -0.4, z_sh - 2.2))
    m.pivot2("Poing", (3.0, -0.8, z_sh - 4.0))
    m.pivot2("Hanche", (1.1, 0, hh - 0.2))
    m.pivot2("Genou", (1.2, -0.2, hh - 1.7))
    m.pivot2("Pied", (1.25, 0.0, 0.5))
    with m.art("Bassin"):
        m.ell("pierre2", (0, 0, hh), (1.95, 1.4, 0.95), u=10, v=6)
        m.tube("fer", [(-2.0, 0, hh + 0.5), (0, -1.45, hh + 0.55), (2.0, 0, hh + 0.5), (0, 1.4, hh + 0.55), (-2.0, 0, hh + 0.5)], [0.14] * 5, cotes=5)
        # tablier de toile à farine : bande qui pend devant, déchirée en bas
        m.ell("toile", (0, -1.42, hh - 0.75), (1.0, 0.12, 1.35), u=8, v=5)
        for k in range(5):
            m.cone("toile", (-0.8 + 0.4 * k, -1.45, hh - 1.8), (-0.8 + 0.4 * k, -1.5, hh - 2.35 - 0.1 * (k % 2)), 0.2, cotes=3, debut="rien")
    with m.art("Poitrine"):
        c = V((0, -0.2, hh + 0.5))
        m.ell("pierre", c + V((0, 0, 1.9)), (2.55, 1.85, 2.2), u=12, v=8)                   # grand fût de pierre
        m.ell("pierre2", c + V((0, 0.3, 3.3)), (2.1, 1.6, 0.9), u=10, v=6)
        # la fente : une vraie entaille creusée dans le fût. Un fond sombre suit la courbure de la pierre, la lumière coule au centre,
        # des éclats de pierre ébréchent les lèvres. Aucune corde ne la croise : elle se lit d'un coup d'oeil.
        def surf(x, dz):
            return -1.85 * math.sqrt(max(0.05, 1 - (x / 2.55) ** 2 - ((dz - 1.9) / 2.2) ** 2)) + 0.02
        zig = (0.0, 0.16, -0.12, 0.14, -0.1, 0.12, -0.06)
        zs = (3.85, 3.4, 2.95, 2.5, 2.05, 1.6, 1.1)
        chem = [c + V((x, surf(x, z + 0.0) - 0.05, z)) for x, z in zip(zig, zs)]
        m.tube("sombre", chem, [(0.36, 0.1), (0.42, 0.12), (0.46, 0.12), (0.44, 0.12), (0.4, 0.11), (0.3, 0.1), (0.14, 0.08)], cotes=5, debut="pointe", fin="pointe",
               ref=(1, 0, 0), plat=True)
        coeur = [c + V((x * 0.7, surf(x, z) - 0.12, z)) for x, z in zip(zig, zs)]
        m.tube("oeil", coeur[1:6], [(0.15, 0.06), (0.2, 0.07), (0.22, 0.07), (0.19, 0.07), (0.14, 0.06)], cotes=5, debut="rond", fin="rond", ref=(1, 0, 0), plat=True)
        for k, (x, z) in enumerate(zip(zig, zs)):          # éclats de pierre aux lèvres de la fente
            if 0 < k < 6:
                for s_ in (1, -1):
                    bx = x + s_ * 0.5
                    m.cone("pierre2", c + V((bx + s_ * 0.18, surf(bx, z) - 0.02, z + 0.12)), c + V((bx - s_ * 0.2, surf(bx, z) - 0.14, z - 0.1 + 0.12 * s_)), 0.17, cotes=3, debut="plat")
        # fissures secondaires, plus fines, qui rayonnent depuis la fente
        for (x0, z0, x1, z1) in ((0.2, 3.1, 1.4, 3.6), (-0.1, 2.2, -1.5, 2.6), (0.1, 1.5, 1.2, 1.1)):
            m.tube("sombre", [c + V((x0, surf(x0, z0) - 0.03, z0)), c + V(((x0 + x1) / 2, surf((x0 + x1) / 2, (z0 + z1) / 2) - 0.03, (z0 + z1) / 2 + 0.08)), c + V((x1, surf(x1, z1) - 0.03, z1))],
                   [0.07, 0.06, 0.03], cotes=3, debut="rond", fin="rond")
        # moyeu et quatre ailes de moulin sur le dos : le roi du meunier tourne
        hub = c + V((0, 1.85, 3.0))
        m.tube("bois", [hub + V((0, -0.9, 0)), hub + V((0, 0.7, 0))], [0.45, 0.45], cotes=8, debut="plat", fin="plat")
        m.tube("bois", [hub + V((0, 0.7, 0)), hub + V((0, 0.85, 0))], [0.62, 0.62], cotes=8, debut="plat", fin="plat")
        for k in range(4):
            aile_moulin(m, hub + V((0, 0.35, 0)), math.radians(45 + 90 * k), 4.9, "bois", "toile")
    with m.art("Tete"):
        t = V((0, -0.5, z_sh + 0.5))
        h0 = t + V((0, -0.1, 0.55))
        m.ell("pierre", h0, (1.25, 1.1, 1.2), u=10, v=7)
        m.ell("pierre2", h0 + V((0, -0.55, -0.78)), (0.95, 0.65, 0.5), u=8, v=5)         # mâchoire
        m.ell("pierre2", h0 + V((0, -0.85, 0.5)), (1.1, 0.35, 0.32), u=8, v=4)           # arcade sourcilière lourde
        for s in (1, -1):
            m.ell("sombre", h0 + V((s * 0.52, -0.9, 0.2)), (0.3, 0.18, 0.2), axe=(s * 0.4, -1, 0), u=7, v=5)
            m.ell("oeil", h0 + V((s * 0.52, -0.99, 0.18)), (0.2, 0.09, 0.12), axe=(s * 0.3, -1, 0), u=6, v=4)
        m.cone("pierre2", h0 + V((0, -0.95, -0.1)), h0 + V((0, -1.4, -0.45)), 0.25, cotes=4)    # nez de pierre
        m.ell("sombre", h0 + V((0, -0.95, -0.75)), (0.6, 0.15, 0.17), u=8, v=4)                  # bouche
        m.tube("sombre", [h0 + V((0.4, -0.7, 1.1)), h0 + V((0.1, -1.0, 0.5)), h0 + V((0.3, -1.1, -0.6))], [0.07] * 3, cotes=3, debut="rond", fin="rond")   # fente du crâne
        # bonnet de meunier : sac de toile affaissé sur le côté, bord roulé
        m.ell("toile", h0 + V((0, 0.1, 0.95)), (1.05, 0.95, 0.35), u=10, v=5)
        m.tube("toile", [h0 + V((0, 0.1, 1.0)), h0 + V((-0.5, 0.1, 1.6)), h0 + V((-1.2, 0.1, 1.5)), h0 + V((-1.7, 0.1, 0.8))], [(0.85, 0.85), (0.7, 0.7), (0.5, 0.5), (0.3, 0.3)], cotes=8, debut="rien", fin="rond")
        m.tube("toile", [h0 + V((-0.95, -0.2, 0.85)), h0 + V((0.0, -0.95, 0.88)), h0 + V((0.95, -0.2, 0.85))], [0.09] * 3, cotes=4)
    pv = m.pivots
    for cote, s in (("G", 1), ("D", -1)):
        e, co, po = pv["Epaule" + cote], pv["Coude" + cote], pv["Poing" + cote]
        with m.art("Epaule" + cote):
            meule(m, "pierre2", e + V((s * 0.5, 0.0, 0.5)), 1.35, 0.7, (s * 1, 0, 0.45))        # épaulière : une meule
            m.tube("fer", [e + V((s * 0.55, 0.0, 0.55)), e + V((s * 0.95, 0.0, 0.7))], [0.35, 0.3], cotes=6, debut="plat", fin="rond")
            m.boule("pierre", e, 0.95, u=8, v=5)
            m.tube("pierre", [e, co], [(0.95, 0.9), (0.8, 0.75)], cotes=8, debut="rien", fin="rond")
        with m.art("Coude" + cote):
            m.boule("pierre", co, 0.82, u=8, v=5)
            m.tube("pierre", [co, po + V((0, 0, 0.3))], [(0.82, 0.78), (0.7, 0.66)], cotes=8, debut="rien", fin="rond")
            m.tube("corde", [co + V((-0.8, -0.1, -0.6)), co + V((0, -0.8, -0.7)), co + V((0.8, -0.1, -0.8))], [0.07] * 3, cotes=4)
        with m.art("Poing" + cote):
            m.ell("pierre2", po + V((0, -0.1, -0.35)), (0.95, 0.85, 0.85), u=9, v=6)
            for k in range(4):
                m.ell("pierre2", po + V(((k - 1.5) * 0.4, -0.78, -0.45)), (0.2, 0.16, 0.22), u=6, v=4)    # phalanges
            m.tube("fer", [po + V((-0.8, 0.0, 0.1)), po + V((0, -0.7, 0.12)), po + V((0.8, 0.0, 0.1))], [0.09] * 3, cotes=4)
        h, g, p = pv["Hanche" + cote], pv["Genou" + cote], pv["Pied" + cote]
        with m.art("Hanche" + cote):
            m.boule("pierre2", h, 1.0, u=8, v=5)
            m.tube("pierre2", [h, g], [(1.05, 1.0), (0.9, 0.85)], cotes=8, debut="rien", fin="rond")
            m.ell("toile", (h + g) / 2 + V((0, -0.9, 0.0)), (0.7, 0.1, 0.5), u=6, v=4)
        with m.art("Genou" + cote):
            m.boule("pierre", g, 0.88, u=8, v=5)
            m.tube("pierre", [g, p + V((0, 0, 0.3))], [(0.9, 0.85), (0.82, 0.78)], cotes=8, debut="rien", fin="rond")
            m.tube("corde", [g + V((-0.85, 0, -0.5)), g + V((0, -0.85, -0.55)), g + V((0.85, 0, -0.5))], [0.07] * 3, cotes=4)
        with m.art("Pied" + cote):
            m.ell("pierre2", p + V((0, -0.45, -0.18)), (0.98, 1.5, 0.55), u=9, v=5)
            m.ell("pierre2", p + V((0, 0.0, 0.1)), (0.85, 0.8, 0.55), u=8, v=5)
    return None


# --------------------------------------------------------------------------- moteur commun des golems de pierre (squelette Massif)
def squelette_massif(m, P):
    hh, zs = P["hh"], P["zs"]
    m.pivot("Racine", (0, 0, 0))
    m.pivot("Bassin", (0, 0, hh))
    m.pivot("Poitrine", (0, -0.1, hh + P["tor"][2] * 0.2))
    m.pivot("Tete", (0, -0.2, zs + 0.2))
    m.pivot2("Epaule", (P["larg_ep"], -0.1, zs - 0.3))
    m.pivot2("Coude", (P["larg_ep"] + 0.3, -0.3, zs - P["bras"] * 0.5))
    m.pivot2("Poing", (P["larg_ep"] + 0.3, -0.6, zs - P["bras"]))
    m.pivot2("Hanche", (P["larg_h"], 0, hh - 0.2))
    m.pivot2("Genou", (P["larg_h"] + 0.05, -0.1, hh * 0.5))
    m.pivot2("Pied", (P["larg_h"] + 0.1, 0.0, 0.45))


def membres_massifs(m, P, R, poing=0.8):
    """Épaule/coude/poing et hanche/genou/pied : trois pièces de pierre par membre. R : rôles {bras, avant, poing, cuisse, mollet, pied}."""
    pv = m.pivots
    ra, rj = P["r_bras"], P["r_jambe"]
    for cote, s in (("G", 1), ("D", -1)):
        e, c, p = pv["Epaule" + cote], pv["Coude" + cote], pv["Poing" + cote]
        with m.art("Epaule" + cote):
            m.boule(R["bras"], e, ra * 1.15, u=8, v=5)
            m.tube(R["bras"], [e, c], [(ra * 1.15, ra), (ra * 0.95, ra * 0.9)], cotes=7, debut="rien", fin="rond")
        with m.art("Coude" + cote):
            m.boule(R["avant"], c, ra * 0.95, u=8, v=5)
            m.tube(R["avant"], [c, p + V((0, 0, 0.3))], [(ra * 0.95, ra * 0.9), (ra * 0.8, ra * 0.78)], cotes=7, debut="rien", fin="rond")
        with m.art("Poing" + cote):
            m.ell(R["poing"], p + V((0, -0.1, -0.3 * poing)), (ra * 1.1 * poing, ra * 1.0 * poing, ra * 1.0 * poing), u=8, v=5)
            for k in range(3):
                m.ell(R["poing"], p + V(((k - 1) * ra * 0.6 * poing, -ra * 0.95 * poing, -0.4 * poing)), (ra * 0.28, ra * 0.22, ra * 0.28), u=5, v=4)
        h, g, f = pv["Hanche" + cote], pv["Genou" + cote], pv["Pied" + cote]
        with m.art("Hanche" + cote):
            m.boule(R["cuisse"], h, rj * 1.1, u=8, v=5)
            m.tube(R["cuisse"], [h, g], [(rj * 1.1, rj), (rj * 0.95, rj * 0.9)], cotes=7, debut="rien", fin="rond")
        with m.art("Genou" + cote):
            m.boule(R["mollet"], g, rj * 0.95, u=8, v=5)
            m.tube(R["mollet"], [g, f + V((0, 0, 0.3))], [(rj * 0.95, rj * 0.9), (rj * 0.9, rj * 0.85)], cotes=7, debut="rien", fin="rond")
        with m.art("Pied" + cote):
            m.ell(R["pied"], f + V((0, -0.35, -0.15)), (rj * 1.0, rj * 1.5, 0.5), u=8, v=5)
            m.ell(R["pied"], f + V((0, 0.0, 0.1)), (rj * 0.85, rj * 0.85, 0.5), u=8, v=5)


def yeux_pierre(m, h0, r, ecart=0.45, sombre="sombre", lumiere="oeil", k=1.0):
    for s in (1, -1):
        m.ell(sombre, h0 + V((s * r * ecart, -r * 0.82, r * 0.12)), (r * 0.26 * k, r * 0.16, r * 0.2 * k), axe=(s * 0.4, -1, 0), u=7, v=5)
        m.ell(lumiere, h0 + V((s * r * ecart, -r * 0.92, r * 0.12)), (r * 0.17 * k, r * 0.08, r * 0.11 * k), axe=(s * 0.3, -1, 0), u=6, v=4)


# --------------------------------------------------------------------------- menhir des récifs : dalle dressée, balanes et algues
def menhir_des_recifs(m, region):
    tons, accent = palette(region)
    ardoise, sable, brique = tons
    m.couleur("pierre", (122, 132, 138), "Slate")
    m.couleur("pierre2", teinte(ardoise, dl=-0.08), "Slate")
    m.couleur("ivoire", IVOIRE, "Sand")
    m.couleur("algue", (64, 120, 100), "Fabric")                # algue teal : la touche de couleur des rives
    m.couleur("oeil", accent, "Neon")
    m.couleur("sombre", SOMBRE, "SmoothPlastic")
    m.couleur("corail", (222, 112, 92), "Slate")                # touffes de corail sur la dalle
    P = dict(hh=1.6, zs=4.3, larg_ep=1.45, larg_h=0.7, bras=2.0, tor=(1.35, 0.95, 2.6), r_bras=0.5, r_jambe=0.55)
    squelette_massif(m, P)
    membres_massifs(m, P, dict(bras="pierre2", avant="pierre", poing="pierre2", cuisse="pierre2", mollet="pierre", pied="pierre2"), poing=0.9)
    hh = P["hh"]
    with m.art("Bassin"):
        m.ell("pierre2", (0, 0, hh), (1.3, 0.95, 0.7), u=9, v=5)
        for k in range(6):                                      # balanes en couronne autour du socle
            a = k / 6 * math.tau
            m.ell("ivoire", (math.cos(a) * 1.15, math.sin(a) * 0.85, hh - 0.15), (0.24, 0.24, 0.2), u=5, v=4)
    with m.art("Poitrine"):
        c = m.pivots["Poitrine"]
        m.ell("pierre", c + V((0, 0, 2.3)), (1.5, 1.0, 2.7), u=10, v=7)                     # la dalle
        m.ell("pierre2", c + V((0, 0.1, 4.7)), (1.1, 0.8, 0.5), rot=(0.2, 0, 0.1), u=8, v=4)    # sommet ébréché
        for (x, y, z, r) in ((-0.9, -0.7, 1.2, 0.3), (-0.6, -0.85, 1.55, 0.2), (0.9, -0.6, 2.4, 0.28), (0.7, -0.8, 2.0, 0.2), (-1.1, -0.4, 3.0, 0.24), (0.3, -0.95, 0.8, 0.22)):
            m.ell("ivoire", c + V((x, y, z)), (r, r, r * 0.8), u=6, v=4)                    # balanes
        for (x, y, z) in ((-0.5, -0.9, 3.2), (0.6, -0.9, 3.5)):
            m.tube("corail", [c + V((x, y, z)), c + V((x + 0.1, y - 0.15, z + 0.4)), c + V((x - 0.1, y - 0.2, z + 0.8))], [0.14, 0.12, 0.05], cotes=5, debut="rond")
        # rune d'écume sur la poitrine : anneau et trait, luisants
        m.tube("oeil", [c + V((math.cos(k / 10 * math.tau) * 0.4, -0.97, 2.4 + math.sin(k / 10 * math.tau) * 0.4)) for k in range(11)], [0.06] * 11, cotes=4)
        m.tube("oeil", [c + V((0, -0.99, 1.2)), c + V((0, -0.99, 2.0))], [0.07, 0.07], cotes=4)
        for (x, z) in ((-1.35, 3.4), (1.35, 3.6)):          # algues pendantes aux épaules
            m.tube("algue", [c + V((x, 0.0, z)), c + V((x * 1.05, -0.2, z - 0.8)), c + V((x * 1.1, -0.2, z - 1.8)), c + V((x * 1.1, -0.1, z - 2.6))], [0.2, 0.17, 0.13, 0.05], cotes=4, debut="rond")
    with m.art("Tete"):
        t = m.pivots["Tete"]
        h0 = t + V((0, 0, 0.35))
        m.ell("pierre", h0, (1.0, 0.85, 0.9), u=9, v=6)
        yeux_pierre(m, h0, 0.9, ecart=0.45)
        m.ell("sombre", h0 + V((0, -0.8, -0.35)), (0.4, 0.12, 0.1), u=7, v=4)


# --------------------------------------------------------------------------- gardien des falaises : strates de roche, épaulières, cimier
def gardien_des_falaises(m, region):
    tons, accent = palette(region)
    ardoise, sable, brique = tons
    m.couleur("pierre", teinte(sable, dl=-0.08, ds=0.8), "Slate")
    m.couleur("strate", brique, "Slate")                          # bandes de strates rouille
    m.couleur("pierre2", teinte(ardoise, dl=-0.04), "Slate")
    m.couleur("oeil", accent, "Neon")
    m.couleur("sombre", SOMBRE, "SmoothPlastic")
    m.couleur("ivoire", IVOIRE, "Sand")
    m.couleur("corail", (222, 112, 92), "Slate")
    P = dict(hh=1.9, zs=3.9, larg_ep=1.9, larg_h=0.85, bras=1.9, tor=(1.9, 1.3, 1.9), r_bras=0.62, r_jambe=0.65)
    squelette_massif(m, P)
    membres_massifs(m, P, dict(bras="pierre2", avant="strate", poing="pierre", cuisse="pierre", mollet="strate", pied="pierre2"), poing=1.0)
    hh = P["hh"]
    with m.art("Bassin"):
        m.ell("pierre2", (0, 0, hh), (1.6, 1.1, 0.7), u=9, v=5)
    with m.art("Poitrine"):
        c = m.pivots["Poitrine"]
        for k in range(5):                                      # torse en strates : disques empilés, un sur deux rouille
            z = 0.2 + k * 0.55
            r = 1.0 - abs(k - 2) * 0.05
            m.ell("strate" if k % 2 else "pierre", c + V((0, 0, z)), (1.9 * r, 1.3 * r, 0.42), u=10, v=5)
        m.ell("pierre", c + V((0, 0.25, 3.0)), (1.85, 1.15, 0.5), u=9, v=5)
        for s in (1, -1):                                       # épaulières : dalles inclinées
            m.ell("pierre2", c + V((s * 2.0, 0.0, 2.85)), (0.95, 1.0, 0.4), rot=(0, s * -0.4, 0), u=8, v=5)
        for k in range(4):                                      # corail rouge incrusté dans la strate du milieu
            m.cone("corail", c + V((-0.7 + k * 0.45, -1.2, 1.3)), c + V((-0.75 + k * 0.45, -1.5, 1.8)), 0.12, cotes=4, debut="plat")
        m.ell("oeil", c + V((0, -1.28, 1.6)), (0.12, 0.07, 0.4), u=5, v=4)                        # fissure d'écume
    with m.art("Tete"):
        t = m.pivots["Tete"]
        h0 = t + V((0, -0.05, 0.4))
        m.ell("pierre", h0, (1.05, 0.95, 0.9), u=9, v=6)
        m.ell("pierre2", h0 + V((0, -0.2, 0.7)), (1.1, 0.9, 0.3), u=8, v=4)                        # front en casque
        yeux_pierre(m, h0, 0.95, ecart=0.45)
        m.ell("sombre", h0 + V((0, -0.88, -0.4)), (0.5, 0.12, 0.12), u=7, v=4)
        for s in (1, -1):                                       # cornes de roche
            m.cone("pierre2", h0 + V((s * 0.7, 0.0, 0.8)), h0 + V((s * 1.3, 0.1, 1.9)), 0.3, cotes=5)
    with m.art("PoingG"):                                       # bouclier : dalle de falaise tenue au poing gauche
        p = m.pivots["PoingG"]
        m.boite("pierre2", p + V((0.6, -0.9, 0.3)), (0.45, 0.35, 2.0), rot=(0, 0, 0.1), plat=True)
        m.boite("strate", p + V((0.6, -1.1, 0.3)), (0.35, 0.12, 1.5), rot=(0, 0, 0.1), plat=True)


# --------------------------------------------------------------------------- gardien des bassins : colosse de terre et de sel cristallisé
def gardien_des_bassins(m, region):
    tons, accent = palette(region)
    sel, terre, vert = tons
    m.couleur("terre", terre, "Slate")
    m.couleur("terre2", teinte(terre, dl=-0.07), "Slate")
    m.couleur("sel", (240, 238, 228), "Sand")
    m.couleur("sel2", (200, 214, 206), "Sand")
    m.couleur("oeil", accent, "Neon")                            # cuvette de saumure ambre dans la poitrine
    m.couleur("sombre", SOMBRE, "SmoothPlastic")
    m.couleur("mousse", (116, 140, 92), "Fabric")
    P = dict(hh=3.2, zs=6.1, larg_ep=2.9, larg_h=1.2, bras=3.0, tor=(2.5, 1.9, 2.4), r_bras=0.85, r_jambe=0.95)
    squelette_massif(m, P)
    membres_massifs(m, P, dict(bras="terre", avant="sel", poing="terre2", cuisse="terre2", mollet="terre", pied="terre2"), poing=1.0)
    hh = P["hh"]
    with m.art("Bassin"):
        m.ell("terre2", (0, 0, hh), (2.2, 1.6, 0.95), u=9, v=5)
        m.ell("mousse", (0.6, -1.3, hh - 0.2), (0.9, 0.35, 0.5), u=6, v=4)
    with m.art("Poitrine"):
        c = m.pivots["Poitrine"]
        m.ell("terre", c + V((0, 0, 2.0)), (2.6, 1.95, 2.4), u=11, v=7)
        m.ell("terre2", c + V((0, 0.4, 3.5)), (2.3, 1.6, 0.9), u=9, v=5)
        # cuvette de saumure : anneau de sel autour d'une lueur ambre encastrée dans le torse
        m.ell("oeil", c + V((0, -1.75, 2.1)), (0.9, 0.2, 0.8), u=8, v=6)
        m.tube("sel", [c + V((math.cos(k / 12 * math.tau) * 1.2, -1.7, 2.1 + math.sin(k / 12 * math.tau) * 1.05)) for k in range(13)], [0.2] * 13, cotes=5)
        for (x, y, z, h) in ((-2.0, 0.2, 3.6, 1.6), (-1.2, 0.6, 3.9, 1.9), (0.0, 0.8, 4.0, 1.5), (1.3, 0.6, 3.9, 1.8), (2.1, 0.2, 3.6, 1.5), (0.6, 1.2, 2.8, 1.2), (-0.8, 1.3, 2.6, 1.0)):
            m.cristal("sel", c + V((x, y, z)), (x * 0.1, 0.4, 1), h, 0.34, cotes=5)               # cristaux de sel sur le dos et les épaules
    with m.art("Tete"):
        t = m.pivots["Tete"]
        h0 = t + V((0, -0.05, 0.5))
        m.ell("terre", h0, (1.3, 1.15, 1.1), u=9, v=6)
        m.ell("terre2", h0 + V((0, -0.9, -0.75)), (0.9, 0.55, 0.45), u=8, v=5)
        yeux_pierre(m, h0, 1.15, ecart=0.45, k=1.15)
        m.ell("sombre", h0 + V((0, -1.1, -0.45)), (0.55, 0.15, 0.14), u=7, v=4)
        for k in range(4):
            m.cristal("sel2", h0 + V(((k - 1.5) * 0.45, 0.0, 0.95)), ((k - 1.5) * 0.15, 0.1, 1), 0.9 + 0.3 * (k % 2), 0.2, cotes=5)
    for cote, s in (("G", 1), ("D", -1)):
        with m.art("Epaule" + cote):
            e = m.pivots["Epaule" + cote]
            for k in range(3):
                m.cristal("sel2", e + V((s * 0.4 * k, 0.0, 0.8)), (s * 0.3, 0.0, 1), 0.9 + 0.3 * k, 0.25, cotes=5)


# --------------------------------------------------------------------------- statue des digues : orante de pierre usée, lanterne à la main
def statue_des_digues(m, region):
    tons, accent = palette(region)
    sel, terre, vert = tons
    m.couleur("pierre", teinte(sel, dl=-0.06, ds=0.8), "Slate")
    m.couleur("robe", teinte(sel, dl=-0.16, ds=0.7), "Slate")
    m.couleur("socle", teinte(terre, dl=0.02, ds=0.7), "Slate")
    m.couleur("mousse", (116, 140, 92), "Fabric")                # mousse vert-gris : la touche de couleur des champs
    m.couleur("oeil", accent, "Neon")
    m.couleur("sombre", SOMBRE, "SmoothPlastic")
    m.couleur("fer", FER, "Metal")
    P = dict(hh=1.7, zs=3.7, larg_ep=1.15, larg_h=0.55, bras=1.7, tor=(1.2, 0.8, 1.9), r_bras=0.32, r_jambe=0.42)
    squelette_massif(m, P)
    membres_massifs(m, P, dict(bras="robe", avant="pierre", poing="pierre", cuisse="robe", mollet="robe", pied="socle"), poing=0.8)
    hh = P["hh"]
    with m.art("Bassin"):
        m.ell("robe", (0, 0, hh), (1.05, 0.8, 0.6), u=9, v=5)
        for k in range(10):                                     # robe qui tombe jusqu'au sol en plis de pierre
            a = k / 10 * math.tau
            m.cone("robe", (math.cos(a) * 0.9, math.sin(a) * 0.65, hh + 0.2), (math.cos(a) * 1.25, math.sin(a) * 0.95, 0.15), 0.3, cotes=4, debut="plat")
    with m.art("Poitrine"):
        c = m.pivots["Poitrine"]
        m.ell("robe", c + V((0, 0, 1.4)), (1.2, 0.8, 1.55), u=10, v=6)
        m.ell("pierre", c + V((0, -0.35, 2.5)), (0.9, 0.5, 0.45), u=8, v=4)                        # pectoral
        m.ell("mousse", c + V((-0.7, -0.45, 0.8)), (0.45, 0.2, 0.55), u=6, v=4)                    # plaque de mousse
        m.ell("mousse", c + V((0.6, 0.45, 2.0)), (0.5, 0.25, 0.4), u=6, v=4)
        m.tube("sombre", [c + V((0.5, -0.78, 2.3)), c + V((0.3, -0.85, 1.6)), c + V((0.5, -0.8, 0.9)), c + V((0.3, -0.7, 0.3))], [0.04] * 4, cotes=3, debut="rond", fin="rond")   # fissure
    with m.art("Tete"):
        t = m.pivots["Tete"]
        h0 = t + V((0, 0, 0.4))
        m.ell("pierre", h0, (0.8, 0.75, 0.9), u=9, v=6)
        m.ell("robe", h0 + V((0, 0.3, 0.1)), (0.95, 0.8, 1.0), u=9, v=5)                           # capuche sculptée
        m.ell("pierre", h0 + V((0, -0.55, -0.05)), (0.55, 0.3, 0.6), u=7, v=4)                    # visage lisse
        for s in (1, -1):
            m.ell("sombre", h0 + V((s * 0.26, -0.78, 0.12)), (0.17, 0.05, 0.05), u=6, v=4)         # paupières closes
        m.ell("oeil", h0 + V((0, -0.82, 0.55)), (0.07, 0.04, 0.07), u=5, v=4)                      # troisième oeil : seule trace de magie
        m.ell("mousse", h0 + V((0.4, 0.3, 0.75)), (0.35, 0.3, 0.2), u=6, v=4)
    with m.art("PoingG"):                                       # lanterne tenue à bout de bras : l'orbe luit (accent)
        p = m.pivots["PoingG"]
        m.tube("fer", [p + V((0, -0.1, 0.0)), p + V((0, -0.1, -0.7))], [0.05, 0.05], cotes=4)
        m.ell("oeil", p + V((0, -0.1, -1.05)), (0.3, 0.3, 0.4), u=7, v=5)
        m.cone("fer", p + V((0, -0.1, -0.7)), p + V((0, -0.1, -0.5)), 0.38, cotes=6, debut="plat")
    for cote, s in (("G", 1), ("D", -1)):
        with m.art("Pied" + cote):                              # socle : le pied est pris dans un bloc
            f = m.pivots["Pied" + cote]
            m.boite("socle", f + V((0, -0.1, -0.15)), (1.3, 2.2, 0.5), plat=False)
