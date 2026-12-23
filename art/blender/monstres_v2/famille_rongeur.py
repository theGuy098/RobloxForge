"""Sous-famille « rongeur » (rat, mulot, marmotte...) : squelette Quadrupede, dos voûté, museau court, grandes oreilles rondes,
incisives, queue nue. Deux espèces se distinguent par la silhouette : proportions (P), forme d'oreille, queue, modules."""
import math

from noyau import V, Modele, miroir, teinte
from palettes import CORDE, CUIR, IVOIRE, ROSE_CHAIR, SOMBRE, palette


def squelette(m, P):
    """Pivots du Quadrupede d'après les proportions P (studs avant normalisation)."""
    L, hh, hs = P["L"], P["hh"], P["hs"]
    m.pivot("Racine", (0, 0, 0))
    m.pivot("Bassin", (0, L / 2, hh))
    m.pivot("Colonne", (0, 0.05 * L, (hh + hs) / 2 + P["dos"]))
    m.pivot("Poitrine", (0, -L / 2, hs))
    m.pivot("Cou", (0, -L / 2 - P["cou"] * 0.55, hs + P["tete_haut"] * 0.45))
    m.pivot("Tete", (0, -L / 2 - P["cou"], hs + P["tete_haut"]))
    m.pivot("Machoire", (0, -L / 2 - P["cou"] - P["crane"] * 0.55, hs + P["tete_haut"] - P["crane"] * 0.35))
    m.pivot("Queue1", (0, L / 2 + P["bassin_r"] * 0.75, hh - 0.05))
    m.pivot("Queue2", (0, L / 2 + P["bassin_r"] * 0.75 + P["queue"] * 0.45, hh - 0.35))
    ex, ey = P["ecart_av"], -L / 2 - 0.05
    m.pivot2("EpauleAv", (ex, ey, hs - 0.05))
    m.pivot2("CoudeAv", (ex + 0.03, ey - 0.08, hs - 0.05 - P["av_haut"]))
    m.pivot2("PatteAv", (ex + 0.02, ey - 0.16, 0.16))
    hx, hy = P["ecart_ar"], L / 2 + 0.1
    m.pivot2("HancheAr", (hx, hy, hh))
    m.pivot2("GenouAr", (hx + 0.05, hy - 0.42, hh - P["ar_haut"]))
    m.pivot2("PatteAr", (hx, hy + 0.28, 0.22))


def corps(m, P, c):
    """Tronc, cou et membres. c : couleurs {corps, ventre, chair, sombre, ivoire}."""
    pv = m.pivots
    L, hh, hs = P["L"], P["hh"], P["hs"]
    br, pr = P["bassin_r"], P["poitrine_r"]
    with m.art("Bassin"):
        m.ell("corps", pv["Bassin"] + V((0, 0.05, 0.02)), (br * P["large"], br * 1.05, br * P["haut"]), u=10, v=6)
    with m.art("Colonne"):
        m.ell("corps", pv["Colonne"], (P["dos_r"] * P["large"], L * 0.42, P["dos_r"] * P["haut"]), u=10, v=6)
        m.ell("ventre", pv["Colonne"] + V((0, 0, -P["dos_r"] * 0.55)), (P["dos_r"] * P["large"] * 0.8, L * 0.38, P["dos_r"] * 0.55), u=8, v=5)
        for i in range(P["epines"]):   # mèches hérissées sur l'échine (poil sale)
            y = pv["Bassin"].y - (i + 0.5) * (L / P["epines"])
            z = pv["Colonne"].z + P["dos_r"] * P["haut"] * 0.85
            m.cone("poil", (0, y, z - 0.05), (0, y + 0.12, z + 0.2), 0.07, cotes=4)
    with m.art("Poitrine"):
        m.ell("corps", pv["Poitrine"], (pr * P["large"], pr * 1.1, pr * P["haut"]), u=10, v=6)
        m.ell("ventre", pv["Poitrine"] + V((0, -0.05, -pr * 0.45)), (pr * P["large"] * 0.75, pr * 0.9, pr * 0.5), u=8, v=5)
    with m.art("Cou"):
        m.ell("corps", (pv["Cou"] + pv["Poitrine"]) / 2 + V((0, -0.05, 0.05)), (pr * 0.78, P["cou"] * 0.6, pr * 0.78), u=8, v=5)
    # membres
    for cote, s in (("G", 1), ("D", -1)):
        e, co, pa = pv["EpauleAv" + cote], pv["CoudeAv" + cote], pv["PatteAv" + cote]
        r = P["patte_r"]
        with m.art("EpauleAv" + cote):
            m.boule("corps", e, r * 1.35, u=8, v=5)
            m.tube("corps", [e, co], [r * 1.25, r], cotes=6, debut="rien", fin="rond")
        with m.art("CoudeAv" + cote):
            m.boule("corps", co, r * 1.05, u=8, v=5)
            m.tube("corps", [co, pa + V((0, 0, 0.05))], [r, r * 0.8], cotes=6, debut="rien", fin="rond")
        with m.art("PatteAv" + cote):
            m.ell("chair", pa + V((0, -0.1, 0.0)), (r * 1.3, r * 1.9, r * 0.75), u=8, v=5)
            m.doigts("chair", pa + V((0, -0.22, -0.03)), (s * 0.08, -1, -0.15), (0, 0, 1), 3, 0.26, 0.045, r * 2.0)
        h, g, f = pv["HancheAr" + cote], pv["GenouAr" + cote], pv["PatteAr" + cote]
        r2 = P["patte_r"] * 1.15
        with m.art("HancheAr" + cote):
            m.ell("corps", h + V((s * 0.04, 0.05, -0.1)), (r2 * 1.9, r2 * 2.3, r2 * 2.1), u=10, v=6)
            m.tube("corps", [h + V((0, 0, -0.1)), g], [r2 * 1.4, r2], cotes=6, debut="rien", fin="rond")
        with m.art("GenouAr" + cote):
            m.boule("corps", g, r2 * 1.0, u=8, v=5)
            m.tube("corps", [g, f], [r2, r2 * 0.7], cotes=6, debut="rien", fin="rond")
        with m.art("PatteAr" + cote):
            talon = f + V((0, 0.05, -0.08))
            m.ell("chair", talon + V((0, -0.3, -0.02)), (r2 * 1.1, r2 * 3.2, r2 * 0.7), u=8, v=5)
            m.doigts("chair", talon + V((0, -0.6, -0.04)), (s * 0.05, -1, -0.1), (0, 0, 1), 4, 0.2, 0.04, r2 * 2.2)


def queue(m, P, c):
    pv = m.pivots
    a = pv["Queue1"]
    b = pv["Queue2"]
    fin = b + V((0, P["queue"] * 0.55, -(b.z - 0.12) * 0.9))
    with m.art("Queue1"):
        m.tube("chair", [a + V((0, -0.1, 0.0)), (a + b) / 2 + V((0, 0, 0.04)), b], [P["queue_r"], P["queue_r"] * 0.85, P["queue_r"] * 0.7], cotes=6, debut="rien", fin="rond")
    with m.art("Queue2"):
        mid = (b + fin) / 2 + V((0, 0, 0.1))
        m.tube("chair", [b, mid, fin], [P["queue_r"] * 0.7, P["queue_r"] * 0.5, P["queue_r"] * 0.25], cotes=5, debut="rien", fin="rond")


def tete(m, P, c):
    """Tête de rongeur : crâne, museau, nez, oeil intégré à paupière lourde, grandes oreilles, moustaches, incisives, mâchoire."""
    pv = m.pivots
    t = pv["Tete"]
    cr, mu = P["crane"], P["museau"]
    with m.art("Tete"):
        m.ell("corps", t + V((0, -cr * 0.35, 0.0)), (cr * 0.72 * P["tete_large"], cr, cr * 0.7), u=10, v=6)
        # museau conique, un peu relevé
        nez = t + V((0, -cr * 0.35 - cr * 0.7 - mu, -cr * 0.18))
        base = t + V((0, -cr * 0.7, -cr * 0.05))
        m.tube("corps", [base, (base + nez) / 2, nez], [(cr * 0.5 * P["tete_large"], cr * 0.5), (cr * 0.34, cr * 0.34), (cr * 0.16, cr * 0.14)], cotes=7, debut="rien", fin="rond")
        m.ell("chair", nez + V((0, -0.02, 0.0)), (cr * 0.17, cr * 0.15, cr * 0.13), u=6, v=4)
        for s in (1, -1):
            # oeil : sous une paupière de fourrure, plus petit et plus bas qu'une bille
            ep = t + V((s * cr * 0.62 * P["tete_large"], -cr * 0.55, cr * 0.22))
            m.oeil(ep, cr * 0.2, (s * 0.8, -0.55, 0.12), iris="oeil", paupiere="corps")
            # oreille : disque rond, face interne rosée
            o = t + V((s * cr * 0.72, cr * 0.15, cr * (0.55 + P["oreille"] * 0.5)))
            m.ell("corps", o, (0.05, cr * 0.5 * P["oreille"], cr * 0.58 * P["oreille"]), rot=(0, s * 0.35, 0), u=10, v=6)
            m.ell("chair", o + V((-s * 0.04, -0.03, 0.0)), (0.05, cr * 0.36 * P["oreille"], cr * 0.44 * P["oreille"]), rot=(0, s * 0.35, 0), u=8, v=5)
            # moustaches
            for k in range(3):
                dz = (k - 1) * 0.1
                m.fil("poil", [nez + V((s * 0.09, 0.18, 0.02 + dz * 0.3)), nez + V((s * (0.35 + 0.05 * k), 0.12, 0.04 + dz)),
                               nez + V((s * (0.65 + 0.05 * k), 0.14, 0.02 + dz * 1.6))], 0.012, cotes=3)
            # incisives supérieures
            m.cone("ivoire", nez + V((s * 0.04, 0.1, -0.06)), nez + V((s * 0.05, 0.08, -0.06 - P["dents"])), 0.045 * P["dents"] / 0.28 + 0.02, cotes=4, plat=True)
    with m.art("Machoire"):
        mj = pv["Machoire"]
        m.ell("corps", mj + V((0, -cr * 0.7 - mu * 0.5, -0.02)), (cr * 0.32, cr * 0.7 + mu * 0.5, cr * 0.2), u=8, v=5)
        for s in (1, -1):
            m.cone("ivoire", mj + V((s * 0.04, -cr * 1.1 - mu * 0.9, 0.0)), mj + V((s * 0.04, -cr * 1.1 - mu * 0.95, 0.12)), 0.03, cotes=4, plat=True)


def rat_des_cales(m, region):
    tons, accent = palette(region)
    ardoise, sable, brique = tons
    pelage = teinte(ardoise, dl=-0.05, ds=0.35)          # gris-brun sale, délavé par le sel
    pelage = (92, 84, 80)
    c = {"oeil": (56, 40, 38)}
    m.couleur("corps", pelage, "Fabric")
    m.couleur("ventre", teinte(pelage, dl=0.12), "Fabric")
    m.couleur("poil", teinte(pelage, dl=-0.1), "Fabric")
    m.couleur("chair", ROSE_CHAIR, "SmoothPlastic")
    m.couleur("oeil", c["oeil"], "SmoothPlastic")
    m.couleur("sombre", SOMBRE, "SmoothPlastic")
    m.couleur("ivoire", IVOIRE, "SmoothPlastic")
    m.couleur("toile", teinte(sable, dl=-0.06, ds=0.75), "Fabric")
    m.couleur("corde", (206, 86, 76), "Fabric")                   # cordage corail : la touche de couleur des rives (foulard et sangles)
    P = dict(L=2.3, hh=0.98, hs=0.84, dos=0.22, cou=0.55, tete_haut=0.22, crane=0.46, museau=0.55, bassin_r=0.66, poitrine_r=0.44,
             dos_r=0.46, large=0.82, haut=1.0, epines=6, patte_r=0.12, ecart_av=0.34, ecart_ar=0.5, av_haut=0.3, ar_haut=0.44,
             queue=1.3, queue_r=0.1, tete_large=0.95, oreille=1.15, dents=0.3)
    squelette(m, P)
    corps(m, P, c)
    tete(m, P, c)
    queue(m, P, c)
    # modules « cales » : lambeau de toile de voile jeté sur le dos (pan qui épouse le flanc, noeud), cordage au cou
    pv = m.pivots
    with m.art("Colonne"):
        base = pv["Colonne"]
        rw, rh = P["dos_r"] * P["large"], P["dos_r"] * P["haut"]
        arc = [base + V((math.sin(a) * (rw + 0.06), 0.08, math.cos(a) * (rh + 0.04))) for a in (-1.95, -1.3, -0.65, 0.0, 0.65, 1.3, 1.95)]
        m.tube("toile", arc, [(0.62, 0.05)] * 7, cotes=4, debut="plat", fin="plat", ref=(0, 1, 0))
        m.tube("toile", [arc[0], arc[0] + V((0.0, 0.2, -0.45))], [(0.3, 0.05), (0.04, 0.03)], cotes=4, debut="plat", fin="pointe", ref=(0, 1, 0))
        m.boule("corde", base + V((0, -0.5, rh + 0.02)), 0.09, u=6, v=4)
        m.tube("corde", [arc[1] + V((0, -0.45, 0)), arc[3] + V((0, -0.5, 0.03)), arc[5] + V((0, -0.45, 0))], [0.04] * 3, cotes=4)
    with m.art("Cou"):
        cou = pv["Cou"]
        m.tube("corde", [cou + V((0.4, -0.05, -0.1)), cou + V((0.38, -0.2, 0.18)), cou + V((-0.38, -0.2, 0.18)), cou + V((-0.4, -0.05, -0.1))], [0.05] * 4, cotes=5)
    return P


# --------------------------------------------------------------------------- mulot meunier
def mulot_meunier(m, region):
    tons, accent = palette(region)
    sel, terre, vert = tons
    pelage = (150, 120, 88)                   # brun-roux de campagne
    farine = teinte(sel, dl=0.04)
    c = {"oeil": (50, 36, 34)}
    m.couleur("corps", pelage, "Fabric")
    m.couleur("ventre", teinte(sel, dl=-0.02, ds=0.6), "Fabric")
    m.couleur("poil", teinte(pelage, dl=-0.08), "Fabric")
    m.couleur("farine", farine, "Sand")
    m.couleur("chair", ROSE_CHAIR, "SmoothPlastic")
    m.couleur("oeil", c["oeil"], "SmoothPlastic")
    m.couleur("sombre", SOMBRE, "SmoothPlastic")
    m.couleur("ivoire", IVOIRE, "SmoothPlastic")
    m.couleur("toile", (206, 168, 100), "Fabric")                 # toile de sac ocre doré
    m.couleur("corde", (116, 146, 92), "Fabric")                  # sangles vert prairie : la touche des champs de sel
    m.couleur("bois", (98, 72, 50), "Wood")
    P = dict(L=1.5, hh=0.9, hs=0.8, dos=0.22, cou=0.35, tete_haut=0.12, crane=0.5, museau=0.14, bassin_r=0.78, poitrine_r=0.66,
             dos_r=0.78, large=1.0, haut=0.95, epines=0, patte_r=0.14, ecart_av=0.45, ecart_ar=0.62, av_haut=0.28, ar_haut=0.3,
             queue=1.2, queue_r=0.07, tete_large=1.15, oreille=1.55, dents=0.34)
    squelette(m, P)
    corps(m, P, c)
    tete(m, P, c)
    queue(m, P, c)
    pv = m.pivots
    # farine : plaques poudreuses sur le dos, le front et les pattes
    with m.art("Colonne"):
        base = pv["Colonne"]
        for dx, dy, r in ((0.2, 0.2, 0.3), (-0.25, -0.1, 0.26), (0.1, -0.35, 0.2)):
            m.ell("farine", base + V((dx, dy, 0.58)), (r, r * 1.2, 0.1), u=8, v=4)
        # sac de grain couché en travers du dos : corps rebondi, goulot noué vers l'arrière, deux sangles de corde
        sac = base + V((0, 0.2, 0.74))
        m.ell("toile", sac, (0.66, 0.98, 0.5), u=10, v=7)
        m.tube("toile", [sac + V((0, 0.85, 0.02)), sac + V((0.0, 1.18, 0.08)), sac + V((0.1, 1.45, 0.2))], [(0.32, 0.3), (0.2, 0.2), (0.3, 0.26)], cotes=6, debut="rien", fin="rond")
        m.tube("corde", [sac + V((0.22, 1.15, 0.05)), sac + V((0.0, 1.2, 0.3)), sac + V((-0.22, 1.15, 0.05)), sac + V((0.0, 1.2, -0.2)), sac + V((0.22, 1.15, 0.05))], [0.05] * 5, cotes=4)
        m.ell("farine", sac + V((0.15, -0.15, 0.42)), (0.34, 0.5, 0.1), u=7, v=4)
        for s in (1, -1):
            m.tube("corde", [sac + V((s * 0.5, -0.45, 0.12)), base + V((s * 0.78, -0.35, 0.0)), base + V((s * 0.68, -0.4, -0.5))], [0.05] * 3, cotes=4)
    with m.art("Tete"):
        t = pv["Tete"]
        m.ell("farine", t + V((0, -0.35, 0.34)), (0.2, 0.28, 0.1), u=8, v=4)
    return P
