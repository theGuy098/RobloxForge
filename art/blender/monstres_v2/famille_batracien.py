"""Sous-famille « batracien » (squelette Quadrupede, accroupi) refaite avec les outils communs : zones de couleur par faces (dos sombre,
flanc moyen, ventre clair), grande gueule ouverte (mâchoire séparée, langue, gencives, crocs plantés), plaques superposées sur le dos
et les cuisses, yeux saillants furieux, doigts d'une couleur vive. Deux espèces : crapaud cristallin (trapu) et rainette cristalline (élancée)."""
import math

from famille_rongeur import squelette
from noyau import V


def couleurs(m, dos, corps, ventre, pied, oeil, cristal):
    m.couleur("dos", dos, "SmoothPlastic")
    m.couleur("corps", corps, "SmoothPlastic")
    m.couleur("ventre", ventre, "SmoothPlastic")
    m.couleur("pied", pied, "SmoothPlastic")
    m.couleur("oeil", oeil, "Neon")
    m.couleur("cristal", cristal, "Neon")
    m.couleur("ivoire", (250, 242, 216), "SmoothPlastic")
    m.couleur("bouche", (214, 84, 104), "SmoothPlastic")


def main_pied(m, p, r, s, sens, n=4, longueur=0.5):
    """Main ou pied palmé : paume qui se fond dans la cheville, doigts qui en sortent."""
    m.ell("pied", p + V((0, sens * r * 0.8, 0.0)), (r * 1.5, r * 1.9, r * 0.5), u=7, v=4, plat=True)
    for k in range(n):
        f = k / (n - 1) - 0.5
        base = p + V((f * r * 2.6, sens * r * 1.9, 0.0))
        m.tube("pied", [base, base + V((f * r * 0.8, sens * longueur * 0.55, 0.0)), base + V((f * r * 1.4, sens * longueur, -0.03))],
               [(r * 0.5, r * 0.4), (r * 0.42, r * 0.34), (0, 0)], cotes=4, debut="rien", fin="pointe", plat=True)


def batracien(m, P, mouth):
    """Corps, membres, tête et gueule. `mouth` : dict(largeur, longueur, ouverture). Retourne la tête (pivot)."""
    squelette(m, P)
    pv = m.pivots
    cr, tl = P["crane"], P["tete_large"]
    t = pv["Tete"]
    L = P["L"]
    charniere = V((0, t.y + cr * 0.25, t.z - cr * 0.36))
    m.pivot("Machoire", charniere)
    with m.art("Bassin"):
        with m.tons(("dos", "corps", "corps")):
            m.ell("corps", pv["Bassin"] + V((0, 0.05, 0.0)), (P["bassin_r"] * P["large"], P["bassin_r"] * 1.05, P["bassin_r"] * P["haut"]), u=8, v=5, plat=True)
    with m.art("Colonne"):
        c = pv["Colonne"]
        with m.tons(("dos", "corps", "ventre")):
            m.ell("corps", c, (P["dos_r"] * P["large"], L * 0.46, P["dos_r"] * P["haut"]), u=8, v=5, plat=True)
        for row in range(3):                                          # carapace de plaques sombres qui se recouvrent, du cou vers la croupe
            n = 4 - row % 2
            for k in range(n):
                x = (k - (n - 1) / 2) * P["dos_r"] * 0.62
                y = c.y - L * 0.34 + row * L * 0.3
                z = c.z + P["dos_r"] * P["haut"] * (0.92 - 0.35 * (x / (P["dos_r"] * P["large"] * 1.4)) ** 2)
                m.plaque("dos", V((x, y, z - 0.08)), (x * 0.25, 1, -0.3), (x * 0.4, 0, 1), 0.62, 0.5, 0.15, 0.3)
    with m.art("Poitrine"):
        p = pv["Poitrine"]
        with m.tons(("corps", "corps", "ventre"), seuils=(0.45, -0.1)):
            m.ell("corps", p + V((0, 0, -0.05)), (P["poitrine_r"] * P["large"], P["poitrine_r"] * 1.15, P["poitrine_r"] * P["haut"]), u=8, v=5, plat=True)
            m.ell("corps", (pv["Cou"] + p) / 2, (P["poitrine_r"] * 0.85, P["cou"] * 0.9 + 0.2, P["poitrine_r"] * 0.8), u=7, v=4, plat=True)
        for k in range(4):                                            # gorge : plaques claires de ventre
            m.plaque("ventre", p + V(((k - 1.5) * 0.3, -P["poitrine_r"] * 1.0, -P["poitrine_r"] * 0.55)), (0, -0.4, -1), (0, -1, 0.1), 0.5, 0.34, 0.12)
    for cote, s in (("G", 1), ("D", -1)):
        e, co, pa = pv["EpauleAv" + cote], pv["CoudeAv" + cote], pv["PatteAv" + cote]
        r = P["patte_r"]
        with m.art("EpauleAv" + cote):
            m.tube("corps", [e, co], [(r * 1.9, r * 2.0), (r * 1.4, r * 1.4)], cotes=5, debut="rond", fin="rond", plat=True)
        with m.art("CoudeAv" + cote):
            m.tube("corps", [co, pa + V((0, 0, 0.1))], [(r * 1.4, r * 1.4), (r * 0.95, r * 0.95)], cotes=5, debut="rien", fin="rond", plat=True)
        with m.art("PatteAv" + cote):
            main_pied(m, pa + V((0, 0.05, 0.0)), r, s, -1, n=4, longueur=0.4)
        h, g, f = pv["HancheAr" + cote], pv["GenouAr" + cote], pv["PatteAr" + cote]
        r2 = r * 1.2
        with m.art("HancheAr" + cote):
            m.ell("corps", h + V((s * 0.15, -0.1, -0.28)), (r2 * 1.9, r2 * 3.1, r2 * 2.5), rot=(0.25, 0, s * -0.12), u=8, v=5, plat=True)    # cuisse de grenouille
            for k in range(2):
                m.plaque("corps", h + V((s * 0.5, 0.2 - k * 0.45, 0.28 - k * 0.1)), (s * 0.2, 0.8, -0.5), (s, 0, 0.5), 0.6, 0.42, 0.13)
        with m.art("GenouAr" + cote):
            m.tube("corps", [g, (g + f) / 2 + V((s * 0.12, 0.0, 0.08)), f + V((0, 0, 0.1))], [(r2 * 1.8, r2 * 1.8), (r2 * 1.3, r2 * 1.3), (r2 * 0.9, r2 * 0.9)], cotes=5, debut="rond", fin="rond", plat=True)
        with m.art("PatteAr" + cote):
            main_pied(m, f + V((0, 0.0, 0.0)), r2, s, -1, n=4, longueur=0.65)
    # ---- tête large et plate, yeux saillants, gueule ouverte
    with m.art("Tete"):
        with m.tons(("dos", "corps", "ventre"), seuils=(0.55, -0.5)):
            m.ell("corps", t + V((0, -cr * 0.5, 0.02)), (cr * 1.1 * tl, cr * 1.0, cr * 0.46), u=8, v=5, plat=True)
        for s in (1, -1):
            e = t + V((s * cr * 0.6 * tl, -cr * 0.12, cr * 0.5))
            m.ell("corps", e + V((0, 0.05, -0.1)), (cr * 0.42, cr * 0.42, cr * 0.34), u=6, v=4, plat=True)        # bosse oculaire : l'oeil sort du crâne
            m.oeil_expressif(e + V((s * 0.04, -cr * 0.1, cr * 0.1)), cr * P["oeil"] * 0.36, (s * 0.35, -0.8, 0.45), iris="oeil", contour="dos", arcade="dos", colere=0.85, cote=s, pupille=None)
        m.gueule(charniere, cr * 1.65, cr * 1.0 * tl, cr * 0.5, ouverture=mouth["ouverture"], fuseau=0.8, dents=6, dents_bas=4, dent=cr * 0.26, pente=0.0,
                 roles=dict(peau_bas="ventre", interieur="dos", gencive="bouche", langue="bouche", dent="ivoire"))
    return t


def crapaud_cristallin(m, region):
    """Crapaud-géode : trapu, terre cuite, carapace de plaques sombres d'où jaillit une crête de cristaux glacés, cornes de cristal, énorme gueule."""
    couleurs(m, (96, 50, 70), (208, 112, 64), (250, 228, 178), (246, 192, 72), (255, 206, 60), (140, 226, 255))
    P = dict(L=1.9, hh=1.1, hs=0.95, dos=0.12, cou=0.3, tete_haut=0.15, crane=1.0, bassin_r=1.0, poitrine_r=0.85, ecart_av=0.7, ecart_ar=1.05,
             av_haut=0.55, ar_haut=0.8, queue=0.3, patte_r=0.27, large=1.35, haut=0.95, dos_r=0.95, tete_large=1.1, oeil=1.0)
    t = batracien(m, P, dict(ouverture=0.5))
    cr = P["crane"]
    with m.art("Colonne"):
        c = m.pivots["Colonne"]
        for (x, y, h) in ((-0.55, -0.45, 1.0), (0.55, -0.2, 1.15), (0.0, -0.05, 1.7), (-0.5, 0.45, 1.05), (0.5, 0.55, 0.95), (0.0, 0.85, 0.8)):      # crête de cristaux glacés
            m.cristal("cristal", c + V((x, y, P["dos_r"] * 0.78)), (x * 0.4, 0.25, 1), h, 0.25, cotes=5)
    with m.art("Tete"):
        for s in (1, -1):
            m.tube("ivoire", [t + V((s * cr * 0.7, -cr * 0.35, cr * 0.4)), t + V((s * cr * 1.05, -cr * 0.2, cr * 0.95)), t + V((s * cr * 1.25, -cr * 0.1, cr * 1.65))],
                   [0.2, 0.15, 0.0], cotes=5, debut="rond", fin="pointe", plat=True)                       # cornes d'ivoire


def rainette_cristalline(m, region):
    """Rainette-lame : élancée, vert lime, crête de cristaux cyan, grandes oreilles-feuilles, gueule à crocs et langue."""
    couleurs(m, (36, 110, 96), (120, 206, 90), (246, 248, 216), (255, 176, 60), (255, 200, 60), (110, 232, 240))
    P = dict(L=2.7, hh=1.1, hs=0.82, dos=0.1, cou=0.3, tete_haut=0.12, crane=0.95, bassin_r=0.78, poitrine_r=0.66, ecart_av=0.55, ecart_ar=0.85,
             av_haut=0.4, ar_haut=0.75, queue=0.3, patte_r=0.2, large=0.95, haut=0.85, dos_r=0.7, tete_large=1.05, oeil=1.2)
    t = batracien(m, P, dict(ouverture=0.5))
    cr = P["crane"]
    with m.art("Colonne"):
        c = m.pivots["Colonne"]
        for k in range(7):                                                                              # crête de cristaux cyan plantés dans la carapace
            y = -1.0 + k * 0.33
            m.cristal("cristal", c + V((0, y, P["dos_r"] * 0.74)), (0, 0.18, 1), 0.65 + 0.12 * (k % 3), 0.15, cotes=5)
    with m.art("Tete"):
        for s in (1, -1):                                                                               # oreilles-feuilles : lame pointue, nervure claire, plantée dans l'arcade
            a = t + V((s * cr * 0.5, cr * 0.05, cr * 0.45))
            m.tube("corps", [a, a + V((s * cr * 0.25, 0.0, cr * 0.7)), a + V((s * cr * 0.45, 0.0, cr * 1.55))], [(0.4, 0.07), (0.34, 0.06), (0, 0)], cotes=4, debut="rond", fin="pointe", plat=True)
            m.tube("ventre", [a + V((s * 0.02, -0.06, 0.1)), a + V((s * cr * 0.3, -0.06, cr * 1.1))], [(0.16, 0.04), (0.08, 0.03)], cotes=4, debut="rien", fin="rond", plat=True)
