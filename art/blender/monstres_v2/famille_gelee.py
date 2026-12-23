"""Sous-famille « gelée » (squelette Amorphe : une seule articulation, Corps). Quatre masses molles reconnaissables à leur silhouette :
gélatin (dôme translucide à la pousse verte), mucilage de l'écume (grand monticule d'écume et de cristaux), croûte vive (croûte de sel
fissurée, braises d'ambre), limon des salines (flaque verdâtre à tentacules et orbes). Un visage (yeux ronds, bouche) les rend lisibles."""
import math

from noyau import V, teinte
from palettes import IVOIRE, SOMBRE, palette


def visage(m, c, r, ecart=0.32, hauteur=0.15, k=1.0, bouche=True, iris="oeil"):
    """Visage sur le devant d'une masse de rayon ~r centrée en c : deux yeux ronds à reflet et une bouche."""
    for s in (1, -1):
        m.ell("ivoire", c + V((s * r * ecart, -r * 0.86, r * hauteur)), (r * 0.17 * k, r * 0.08, r * 0.2 * k), axe=(s * 0.25, -1, 0), u=8, v=6)
        m.ell(iris, c + V((s * r * ecart, -r * 0.93, r * hauteur - 0.01 * r)), (r * 0.1 * k, r * 0.05, r * 0.13 * k), axe=(s * 0.25, -1, 0), u=6, v=4)
    if bouche:
        m.tube("sombre", [c + V((-r * 0.22, -r * 0.9, -r * 0.12)), c + V((0, -r * 0.96, -r * 0.22)), c + V((r * 0.22, -r * 0.9, -r * 0.12))], [r * 0.035] * 3, cotes=4)


def masse(m, c, rx, ry, rz, role="gel", lobes=5, graine=1, hauteur_lobe=0.45, u=18, v=12):
    """Corps mou : un grand dôme, une jupe plate qui s'étale au sol et des lobes en bourrelet."""
    m.ell(role, c + V((0, 0, rz * 0.55)), (rx, ry, rz), u=u, v=v)
    m.ell(role, c + V((0, 0, 0.18 * rz)), (rx * 1.12, ry * 1.12, rz * 0.3), u=u, v=6)
    for k in range(lobes):
        a = k / lobes * math.tau + graine
        m.ell(role, c + V((math.cos(a) * rx * 0.95, math.sin(a) * ry * 0.95, rz * 0.22)), (rx * 0.34, ry * 0.34, rz * hauteur_lobe), u=8, v=5)


# --------------------------------------------------------------------------- gélatin
def gelatin(m, region):
    tons, accent = palette(region)
    m.couleur("gel", (96, 176, 168), "SmoothPlastic")                 # gelée teal
    m.couleur("gel2", (176, 224, 204), "SmoothPlastic")
    m.couleur("oeil", (44, 60, 70), "SmoothPlastic")
    m.couleur("ivoire", IVOIRE, "SmoothPlastic")
    m.couleur("sombre", SOMBRE, "SmoothPlastic")
    m.couleur("pousse", (110, 184, 90), "Fabric")                     # la pousse verte
    m.couleur("bulle", (226, 242, 236), "SmoothPlastic")
    m.pivot("Racine", (0, 0, 0))
    m.pivot("Corps", (0, 0, 0.8))
    c = V((0, 0, 0))
    with m.art("Corps"):
        masse(m, c, 1.5, 1.35, 1.35, lobes=6)
        m.ell("gel2", c + V((-0.45, -0.55, 1.45)), (0.5, 0.35, 0.3), u=8, v=5)                      # reflet de gelée
        visage(m, c + V((0, 0, 0.75)), 1.5, k=1.15)
        for (x, y, z, r) in ((0.7, 0.2, 1.7, 0.2), (-0.9, 0.4, 1.3, 0.14), (0.3, 0.8, 1.2, 0.12)):
            m.ell("bulle", c + V((x, y, z)), (r, r, r), u=6, v=4)                                    # bulles prises dans la gelée
        base = c + V((0, 0.1, 1.85))                                                                 # pousse : tige et deux feuilles
        m.tube("pousse", [base, base + V((0.05, 0.0, 0.45)), base + V((-0.05, 0.0, 0.85))], [0.08, 0.07, 0.05], cotes=5, debut="rond", fin="rond")
        for s in (1, -1):
            m.ell("pousse", base + V((s * 0.38, 0.0, 0.95)), (0.4, 0.14, 0.09), rot=(0, s * -0.5, 0), u=8, v=4)


# --------------------------------------------------------------------------- mucilage de l'écume
def mucilage_de_l_ecume(m, region):
    tons, accent = palette(region)
    m.couleur("gel", (120, 178, 176), "SmoothPlastic")
    m.couleur("ecume", (236, 244, 240), "SmoothPlastic")              # amas d'écume
    m.couleur("oeil", (40, 60, 70), "SmoothPlastic")
    m.couleur("ivoire", IVOIRE, "SmoothPlastic")
    m.couleur("sombre", SOMBRE, "SmoothPlastic")
    m.couleur("cristal", (200, 240, 232), "Sand")
    m.couleur("pousse", (210, 108, 92), "Fabric")                     # corail rouge qui pousse sur son dos
    m.couleur("lueur", accent, "Neon")
    m.pivot("Racine", (0, 0, 0))
    m.pivot("Corps", (0, 0, 1.2))
    c = V((0, 0, 0))
    with m.art("Corps"):
        masse(m, c, 2.5, 2.1, 2.0, lobes=8, graine=0.4, hauteur_lobe=0.5)
        m.ell("gel", c + V((0, 0.8, 2.6)), (1.4, 1.2, 1.0), u=10, v=7)                              # deuxième bosse
        visage(m, c + V((0, 0, 1.15)), 2.4, k=1.2, ecart=0.3)
        m.ell("lueur", c + V((0, -2.0, 0.55)), (0.3, 0.15, 0.2), u=6, v=4)                          # bulle lumineuse sous la bouche
        for k in range(14):                                                                          # écume : bulles blanches qui moussent sur le dos
            a = k * 2.399
            rr = 0.4 + (k % 5) * 0.28
            m.ell("ecume", c + V((math.cos(a) * rr, 0.4 + math.sin(a) * rr * 0.7, 2.7 + 0.5 * math.cos(k))), (0.28 - 0.02 * (k % 4), 0.28 - 0.02 * (k % 4), 0.24), u=6, v=4)
        for (x, y, h) in ((-1.4, 0.2, 1.3), (1.3, 0.5, 1.6), (0.2, 1.4, 1.1)):
            m.cristal("cristal", c + V((x, y, 2.2)), (x * 0.1, 0.1, 1), h, 0.22, cotes=5)
        for (x, y) in ((0.5, 0.3), (-0.6, 0.9)):                                                     # branches de corail
            b = c + V((x, y, 3.2))
            m.tube("pousse", [b, b + V((0.15, 0, 0.5)), b + V((0.0, 0.1, 0.95))], [0.14, 0.11, 0.05], cotes=5, debut="rond", fin="rond")


# --------------------------------------------------------------------------- croûte vive
def croute_vive(m, region):
    tons, accent = palette(region)
    sel, terre, vert = tons
    m.couleur("gel", (190, 168, 128), "Sand")                         # chair de sel brunie
    m.couleur("croute", (236, 230, 214), "Sand")                      # plaques de croûte blanche
    m.couleur("oeil", (60, 46, 36), "SmoothPlastic")
    m.couleur("ivoire", IVOIRE, "SmoothPlastic")
    m.couleur("sombre", SOMBRE, "SmoothPlastic")
    m.couleur("lueur", accent, "Neon")                                # braises d'ambre dans les fissures
    m.couleur("cristal", (246, 244, 236), "Sand")
    m.pivot("Racine", (0, 0, 0))
    m.pivot("Corps", (0, 0, 0.9))
    c = V((0, 0, 0))
    with m.art("Corps"):
        masse(m, c, 1.7, 1.5, 1.45, lobes=7, graine=0.8, hauteur_lobe=0.35, u=12, v=8)
        for k in range(10):                                                                          # plaques de croûte qui se chevauchent
            a = k * 2.399
            rr = 0.25 + (k % 5) * 0.3
            z = 1.5 * math.sqrt(max(0.05, 1 - (rr / 1.9) ** 2)) + 0.5
            m.ell("croute", c + V((math.cos(a) * rr * 1.05, math.sin(a) * rr * 0.95 + 0.1, z)), (0.5, 0.45, 0.15), rot=(math.sin(a) * 0.4, -math.cos(a) * 0.4, a), u=7, v=4)
        for pts in (((-0.3, -0.9, 1.9), (0.0, -0.2, 2.2), (0.5, 0.5, 2.0)), ((-1.2, 0.2, 1.3), (-0.5, 0.4, 2.0), (0.1, 0.6, 2.15)), ((0.9, -0.6, 1.5), (0.6, 0.0, 2.0))):
            m.tube("lueur", [c + V(p) for p in pts], [0.07] * len(pts), cotes=4, debut="rond", fin="rond")     # fissure incandescente
        visage(m, c + V((0, 0, 0.9)), 1.7, k=1.1, bouche=False)
        m.tube("lueur", [c + V((-0.4, -1.52, 0.45)), c + V((0, -1.58, 0.35)), c + V((0.4, -1.52, 0.45))], [0.06] * 3, cotes=4)    # bouche de braise
        for (x, y, h) in ((-1.0, 0.4, 1.0), (0.8, 0.8, 1.3), (0.1, 1.1, 0.9), (1.2, -0.3, 0.8)):
            m.cristal("cristal", c + V((x, y, 1.9)), (x * 0.1, 0.1, 1), h, 0.2, cotes=5)


# --------------------------------------------------------------------------- limon des salines
def limon_des_salines(m, region):
    tons, accent = palette(region)
    sel, terre, vert = tons
    m.couleur("gel", (96, 112, 70), "SmoothPlastic")                  # limon vert sombre
    m.couleur("gel2", (140, 150, 96), "SmoothPlastic")
    m.couleur("oeil", (50, 44, 30), "SmoothPlastic")
    m.couleur("ivoire", IVOIRE, "SmoothPlastic")
    m.couleur("sombre", SOMBRE, "SmoothPlastic")
    m.couleur("orbe", (238, 190, 84), "Neon")                         # orbes d'ambre (accent)
    m.couleur("cristal", (232, 236, 226), "Sand")
    m.pivot("Racine", (0, 0, 0))
    m.pivot("Corps", (0, 0, 0.7))
    c = V((0, 0, 0))
    with m.art("Corps"):
        masse(m, c, 1.5, 1.3, 1.05, lobes=6, graine=0.2, hauteur_lobe=0.5)
        visage(m, c + V((0, 0, 0.6)), 1.3, k=1.1)
        for k in range(5):                                                                           # tentacules qui s'étirent au sol et se dressent
            a = -0.3 + k * 0.62 - math.pi * 0.5 + (math.pi if k > 2 else 0) * 0
            a = k / 5 * math.tau + 0.4
            d = V((math.cos(a), math.sin(a), 0))
            p0 = c + d * 1.2 + V((0, 0, 0.3))
            p1 = p0 + d * 0.9 + V((0, 0, 0.1 + 0.2 * (k % 2)))
            p2 = p1 + d * 0.6 + V((0, 0, 0.5 + 0.35 * (k % 3)))
            p3 = p2 + d * 0.2 + V((0, 0, 0.5))
            m.tube("gel2", [p0, p1, p2, p3], [0.34, 0.26, 0.17, 0.07], cotes=6, debut="rien", fin="rond")
            m.ell("orbe", p3 + V((0, 0, 0.1)), (0.14, 0.14, 0.14), u=6, v=4)
        for (x, y, z, r) in ((0.7, 0.3, 1.4, 0.22), (-0.8, 0.5, 1.2, 0.18)):
            m.ell("orbe", c + V((x, y, z)), (r, r, r), u=6, v=4)
        for (x, y, h) in ((0.2, 0.6, 0.8), (-0.5, 0.2, 0.65)):
            m.cristal("cristal", c + V((x, y, 1.5)), (0, 0.1, 1), h, 0.16, cotes=5)
