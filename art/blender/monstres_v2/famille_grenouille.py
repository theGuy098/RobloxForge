"""Sous-famille « grenouille » (squelette Quadrupede, accroupie) : quatre silhouettes. Rainette perlée (perles et oreilles rondes),
rainette du phare (bois de cerf, flammes sur le dos), crapaud cristallin (trapu, cornes, cristaux, queue touffue), rainette cristalline
(élancée, grandes oreilles-feuilles, lueur). Tête large, yeux globuleux à paupière, gueule fendue, pattes arrière repliées et pieds palmés."""
import math

from famille_rongeur import squelette
from noyau import V, teinte
from palettes import IVOIRE, SOMBRE, palette


def E(m, *a, **k):
    """Ellipsoïde à facettes (moins de segments : les plans prennent la lumière)."""
    k.setdefault("plat", True)
    k["u"] = max(6, round(k.get("u", 10) * 0.75))
    k["v"] = max(4, round(k.get("v", 6) * 0.8))
    return m.ell(*a, **k)


def T(m, *a, **k):
    k.setdefault("plat", True)
    return m.tube(*a, **k)


def couleurs(m, corps, ventre, chair, oeil, accent):
    m.couleur("corps", corps, "SmoothPlastic")
    m.couleur("ventre", ventre, "SmoothPlastic")
    m.couleur("chair", chair, "SmoothPlastic")
    m.couleur("oeil", oeil, "SmoothPlastic")
    m.couleur("sombre", SOMBRE, "SmoothPlastic")
    m.couleur("ivoire", IVOIRE, "SmoothPlastic")
    m.couleur("lueur", accent, "Neon")


def base(m, P):
    """Tronc, cou, tête de base (gueule et yeux) et quatre pattes. Retourne le centre de la tête."""
    squelette(m, P)
    pv = m.pivots
    L, hh, hs = P["L"], P["hh"], P["hs"]
    br, pr = P["bassin_r"], P["poitrine_r"]
    with m.art("Bassin"):
        E(m, "corps", pv["Bassin"] + V((0, 0.05, 0.0)), (br * P["large"], br * 1.05, br * P["haut"]), u=10, v=6)
    with m.art("Colonne"):
        E(m, "corps", pv["Colonne"], (P["dos_r"] * P["large"], L * 0.45, P["dos_r"] * P["haut"]), u=10, v=6)
        E(m, "ventre", pv["Colonne"] + V((0, 0, -P["dos_r"] * 0.6)), (P["dos_r"] * P["large"] * 0.85, L * 0.4, P["dos_r"] * 0.5), u=8, v=5)
    with m.art("Poitrine"):
        E(m, "corps", pv["Poitrine"], (pr * P["large"], pr * 1.1, pr * P["haut"]), u=10, v=6)
        E(m, "ventre", pv["Poitrine"] + V((0, -0.05, -pr * 0.5)), (pr * P["large"] * 0.8, pr * 0.9, pr * 0.5), u=8, v=5)
    with m.art("Cou"):
        E(m, "corps", (pv["Cou"] + pv["Poitrine"]) / 2, (pr * 0.85, P["cou"] * 0.7, pr * 0.8), u=8, v=5)
    for cote, s in (("G", 1), ("D", -1)):
        e, co, pa = pv["EpauleAv" + cote], pv["CoudeAv" + cote], pv["PatteAv" + cote]
        r = P["patte_r"]
        with m.art("EpauleAv" + cote):
            m.boule("corps", e, r * 1.3, u=8, v=5)
            T(m, "corps", [e, co], [r * 1.2, r * 0.95], cotes=6, debut="rien", fin="rond")
        with m.art("CoudeAv" + cote):
            m.boule("corps", co, r, u=8, v=5)
            T(m, "corps", [co, pa + V((0, 0, 0.05))], [r * 0.95, r * 0.75], cotes=6, debut="rien", fin="rond")
        with m.art("PatteAv" + cote):
            E(m, "chair", pa + V((0, -0.12, 0.0)), (r * 1.3, r * 1.7, r * 0.6), u=8, v=5)
            m.doigts("chair", pa + V((0, -0.25, -0.03)), (s * 0.15, -1, -0.1), (0, 0, 1), 4, 0.25, 0.05, r * 2.3)
        h, g, f = pv["HancheAr" + cote], pv["GenouAr" + cote], pv["PatteAr" + cote]
        r2 = P["patte_r"] * 1.3
        with m.art("HancheAr" + cote):
            E(m, "corps", h + V((s * 0.1, 0.0, -0.05)), (r2 * 1.7, r2 * 2.6, r2 * 2.0), u=10, v=6)
            T(m, "corps", [h + V((0, 0, -0.1)), g], [r2 * 1.2, r2 * 0.9], cotes=6, debut="rien", fin="rond")
        with m.art("GenouAr" + cote):
            m.boule("corps", g, r2 * 0.95, u=8, v=5)
            T(m, "corps", [g, f + V((0, 0, 0.05))], [r2 * 0.9, r2 * 0.65], cotes=6, debut="rien", fin="rond")
        with m.art("PatteAr" + cote):
            E(m, "chair", f + V((0, -0.4, -0.05)), (r2 * 0.95, r2 * 2.8, r2 * 0.5), u=8, v=5)
            m.doigts("chair", f + V((0, -0.9, -0.05)), (s * 0.2, -1, -0.05), (0, 0, 1), 4, 0.32, 0.05, r2 * 2.6)
    with m.art("Queue1"):
        a, b = pv["Queue1"], pv["Queue2"]
        T(m, "corps", [a, (a + b) / 2, b], [P["queue_r"], P["queue_r"] * 0.8, P["queue_r"] * 0.6], cotes=5, debut="rien", fin="rond")
    with m.art("Queue2"):
        b = pv["Queue2"]
        E(m, "corps", b + V((0, 0.12, -0.03)), (P["queue_r"] * 0.55, 0.22, P["queue_r"] * 0.5), u=6, v=4)
    # tête
    t = pv["Tete"]
    cr = P["crane"]
    with m.art("Tete"):
        E(m, "corps", t + V((0, -cr * 0.3, 0.0)), (cr * 1.15 * P["tete_large"], cr * 0.78, cr * 0.6), u=10, v=7)           # crâne large et plat
        E(m, "corps", t + V((0, -cr * 0.72, -0.08)), (cr * 0.85 * P["tete_large"], cr * 0.42, cr * 0.4), u=8, v=5)              # museau arrondi
        for s in (1, -1):
            m.oeil(t + V((s * cr * 0.62 * P["tete_large"], -cr * 0.25, cr * 0.5)), cr * 0.34 * P["oeil"], (s * 0.45, -0.85, 0.5), iris="oeil", paupiere="corps")
            E(m, "sombre", t + V((s * cr * 0.18, -cr * 1.32, -0.02)), (0.03, 0.025, 0.025), u=4, v=3)                          # narine
    with m.art("Machoire"):
        mj = pv["Machoire"]
        E(m, "ventre", mj + V((0, -cr * 0.45, 0.02)), (cr * 0.8 * P["tete_large"], cr * 0.6, cr * 0.2), u=8, v=5)
    return t + V((0, -cr * 0.3, 0.0))


PROP = dict(L=2.2, hh=1.0, hs=0.95, dos=0.12, cou=0.35, tete_haut=0.2, crane=0.8, bassin_r=0.85, poitrine_r=0.7, dos_r=0.8, queue=0.4, queue_r=0.1,
            ecart_av=0.62, av_haut=0.6, ecart_ar=0.95, ar_haut=0.75, large=1.1, haut=0.85, tete_large=1.0, patte_r=0.2, oeil=1.0)


# --------------------------------------------------------------------------- rainette perlée
def rainette_perlee(m, region):
    tons, accent = palette(region)
    ardoise, sable, brique = tons
    couleurs(m, (96, 142, 150), (226, 218, 196), (222, 112, 92), (236, 214, 120), accent)     # peau teal-ardoise, doigts corail
    m.couleur("perle", (244, 232, 232), "SmoothPlastic")
    P = dict(PROP, L=1.9, crane=0.85, oeil=1.15, large=1.05)
    t0 = base(m, P)
    with m.art("Colonne"):                                  # collier de perles nacrées le long du dos
        c = m.pivots["Colonne"]
        for k in range(9):
            y = -0.8 + k * 0.2
            m.ell("perle", c + V((0.18 * math.sin(k * 1.7), y, P["dos_r"] * 0.82 - abs(y) * 0.12)), (0.11, 0.11, 0.1), u=6, v=4)
    with m.art("Tete"):
        t = m.pivots["Tete"]
        cr = P["crane"]
        for s in (1, -1):                                   # tympans ronds, grandes oreilles-disques nacrées
            m.ell("perle", t + V((s * cr * 1.18, cr * 0.1, 0.0)), (0.07, cr * 0.42, cr * 0.42), rot=(0, 0, s * 0.2), u=10, v=5)
        for k in range(5):
            m.ell("perle", t + V(((k - 2) * 0.17, -cr * 0.1 + (k % 2) * 0.12, cr * 0.5)), (0.08, 0.08, 0.07), u=5, v=4)       # verrues claires


# --------------------------------------------------------------------------- rainette du phare
def rainette_du_phare(m, region):
    tons, accent = palette(region)
    ardoise, sable, brique = tons
    couleurs(m, (150, 92, 74), (230, 210, 170), (226, 150, 100), accent, accent)             # peau brique, regard d'écume
    m.couleur("bois", (206, 190, 156), "Wood")
    P = dict(PROP, L=2.5, crane=0.95, large=1.0, hs=1.0, oeil=1.0, patte_r=0.24)
    base(m, P)
    with m.art("Colonne"):                                  # flammes d'écume sur le dos : lueur teal en pointes ondulées
        c = m.pivots["Colonne"]
        for k in range(6):
            y = -0.9 + k * 0.35
            h = 0.85 - abs(k - 2.5) * 0.12
            m.cone("lueur", c + V((0, y, P["dos_r"] * 0.7)), c + V((0.12 * (k % 2 * 2 - 1), y + 0.15, P["dos_r"] * 0.7 + h)), 0.17, cotes=4, debut="plat")
    with m.art("Tete"):                                     # bois de cerf : deux ramures à trois pointes
        t = m.pivots["Tete"]
        cr = P["crane"]
        for s in (1, -1):
            b = t + V((s * cr * 0.45, cr * 0.1, cr * 0.4))
            m.tube("bois", [b, b + V((s * 0.3, 0.1, 0.7)), b + V((s * 0.55, 0.0, 1.3))], [0.1, 0.09, 0.06], cotes=5, debut="rond", fin="rond")
            for (u, w) in ((0.4, 0.5), (0.75, 0.45)):
                p0 = b + V((s * (0.3 + 0.25 * u), 0.05, 0.7 * u + 0.5 * u))
                m.cone("bois", p0, p0 + V((s * 0.2, -0.3, w)), 0.06, cotes=4, debut="plat")
            m.cone("bois", b + V((s * 0.55, 0.0, 1.3)), b + V((s * 0.7, -0.05, 1.75)), 0.06, cotes=4, debut="plat")


def gueule(m, P, role_dent="ivoire", n=6):
    """Grande gueule : rangée de crocs en haut (Tete) et en bas (Machoire), sourcils obliques furieux."""
    pv = m.pivots
    t, cr = pv["Tete"], P["crane"]
    with m.art("Tete"):
        for k in range(n):
            x = (k - (n - 1) / 2) * cr * 0.26
            m.cone(role_dent, t + V((x, -cr * 1.05 + abs(x) * 0.5, -cr * 0.3)), t + V((x * 1.05, -cr * 1.1 + abs(x) * 0.5, -cr * 0.3 - 0.3)), 0.09, cotes=3, debut="plat", plat=True)
        for s in (1, -1):
            e = t + V((s * cr * 0.62 * P["tete_large"], -cr * 0.25, cr * 0.5))
            T(m, "sombre", [e + V((s * 0.45, 0.05, 0.32)), e + V((s * 0.1, -0.15, 0.24)), e + V((-s * 0.3, -0.3, 0.12))], [(0.16, 0.08), (0.16, 0.08), (0.09, 0.06)], cotes=4, debut="rond", fin="rond")
    with m.art("Machoire"):
        mj = pv["Machoire"]
        for k in range(n - 1):
            x = (k - (n - 2) / 2) * cr * 0.28
            m.cone(role_dent, mj + V((x, -cr * 0.95 + abs(x) * 0.5, 0.05)), mj + V((x, -cr * 0.98 + abs(x) * 0.5, 0.35)), 0.08, cotes=3, debut="plat", plat=True)


# --------------------------------------------------------------------------- crapaud cristallin
def crapaud_cristallin(m, region):
    """Crapaud-géode : trapu, terre cuite, sa crête de cristaux glacés jaillit du dos ; large gueule à crocs, sourcils furieux, ventre crème."""
    couleurs(m, (206, 108, 60), (246, 222, 170), (236, 172, 96), (255, 200, 60), (255, 200, 60))
    m.couleur("cristal", (150, 226, 255), "Neon")
    m.couleur("tache", (130, 64, 52), "SmoothPlastic")           # plaques sombres : la boue séchée, qui découpe le dos
    P = dict(PROP, L=1.9, large=1.35, haut=0.95, hs=0.85, crane=1.05, tete_large=1.15, dos_r=0.95, bassin_r=1.0, poitrine_r=0.85, patte_r=0.26, oeil=1.1, queue=0.6)
    base(m, P)
    gueule(m, P)
    with m.art("Colonne"):
        c = m.pivots["Colonne"]
        for (x, y, rx, ry) in ((-0.55, -0.2, 0.3, 0.35), (0.6, 0.3, 0.3, 0.4), (-0.45, 0.65, 0.25, 0.3), (0.2, -0.75, 0.25, 0.25)):
            E(m, "tache", c + V((x, y, P["dos_r"] * 0.86 - abs(x) * 0.2)), (rx, ry, 0.12), u=7, v=4)
        for (x, y, h) in ((-0.5, -0.5, 1.0), (0.45, -0.3, 1.2), (0.0, 0.0, 1.6), (-0.4, 0.5, 1.0), (0.5, 0.6, 0.9), (0.05, -0.8, 0.7)):        # grappe de cristaux glacés
            m.cristal("cristal", c + V((x, y, P["dos_r"] * 0.7)), (x * 0.5, 0.2, 1), h, 0.22, cotes=5)
    with m.art("Tete"):
        t = m.pivots["Tete"]
        cr = P["crane"]
        for s in (1, -1):
            m.tube("cristal", [t + V((s * cr * 0.6, cr * 0.2, cr * 0.45)), t + V((s * cr * 1.0, cr * 0.25, cr * 0.95)), t + V((s * cr * 1.3, cr * 0.15, cr * 1.6))], [0.17, 0.13, 0.0], cotes=5, debut="rond", fin="pointe", plat=True)   # cornes de cristal


# --------------------------------------------------------------------------- rainette cristalline
def rainette_cristalline(m, region):
    """Rainette-lame : vert lime, grandes oreilles-feuilles, crête de cristaux cyan, gueule à crocs, sourcils obliques."""
    couleurs(m, (118, 204, 92), (240, 244, 206), (255, 190, 70), (255, 196, 60), (255, 196, 60))
    m.couleur("cristal", (110, 232, 240), "Neon")
    m.couleur("feuille", (86, 170, 84), "SmoothPlastic")
    m.couleur("tache", (44, 132, 110), "SmoothPlastic")        # taches vert-bleu profond
    P = dict(PROP, L=2.7, large=0.95, haut=0.85, hs=0.72, hh=1.0, crane=0.95, tete_large=1.05, dos_r=0.7, bassin_r=0.76, poitrine_r=0.64, patte_r=0.2, oeil=1.2,
             ar_haut=0.72, av_haut=0.4)
    base(m, P)
    gueule(m, P)
    with m.art("Colonne"):
        c = m.pivots["Colonne"]
        for k in range(7):                                  # crête de cristaux cyan le long de l'échine
            y = -1.0 + k * 0.33
            m.cristal("cristal", c + V((0, y, P["dos_r"] * 0.68)), (0, 0.15, 1), 0.6 + 0.12 * (k % 3), 0.14, cotes=5)
        for (x, y, rx, ry) in ((-0.38, -0.5, 0.2, 0.32), (0.4, -0.1, 0.2, 0.34), (-0.34, 0.45, 0.18, 0.3), (0.3, 0.75, 0.16, 0.24)):
            E(m, "tache", c + V((x, y, P["dos_r"] * 0.62 - abs(x) * 0.15)), (rx, ry, 0.09), u=7, v=4)
    with m.art("Tete"):
        t = m.pivots["Tete"]
        cr = P["crane"]
        for s in (1, -1):                                   # grandes oreilles-feuilles pointues
            T(m, "feuille", [t + V((s * cr * 0.55, cr * 0.3, cr * 0.5)), t + V((s * cr * 0.8, cr * 0.3, cr * 1.1)), t + V((s * cr * 1.0, cr * 0.28, cr * 1.9))], [(0.34, 0.07), (0.3, 0.06), (0, 0)], cotes=4, debut="rond", fin="pointe")
