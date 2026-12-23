"""Famille « félin » (squelette Quadrupede) de l'agent bestiaire_e : fauve accroupi, tête et crocs énormes, mâchoire ouverte,
pattes pâles à griffes, flammes plates sur l'échine. Pelage fait de plaques en écu qui se recouvrent."""
import math

from famille_rongeur import squelette
from noyau import V
from outils_e import lanceolee, panneau, plaque


def flamme(m, role, base, haut, arriere, h, w, ep=0.09):
    """Langue de flamme plate : base large, pointe recourbée vers l'arrière (vecteurs `haut` et `arriere` unitaires)."""
    b, u, a = V(base), V(haut), V(arriere)
    lat = u.cross(a).normalized()
    pts = [b - a * w * 0.5, b + a * w * 0.5, b + a * w * 0.35 + u * h * 0.5 + a * h * 0.1, b + u * h * 0.85 + a * h * 0.45,
           b + u * h + a * h * 0.62, b + u * h * 0.55 + a * h * 0.05 - a * w * 0.1]
    panneau(m, role, pts, epaisseur=ep)
    return lat


def chat_des_marees(m, region):
    VERT, SAUGE, ROUGE = (51, 158, 104), (124, 171, 128), (250, 37, 38)          # couleurs de l'ancien modèle (identité)
    m.couleur("corps", VERT, "SmoothPlastic")
    m.couleur("ventre", (150, 196, 150), "SmoothPlastic")                          # sauge claire : poitrail, museau, joues
    m.couleur("sombre", (20, 82, 84), "SmoothPlastic")                             # bleu-vert nuit : dos, stries, arcades, intérieur de gueule
    m.couleur("flamme", ROUGE, "SmoothPlastic")                                    # accent : flammes, langue
    m.couleur("ivoire", (208, 240, 220), "SmoothPlastic")                          # verre marin : pattes, griffes, crocs, cristaux
    m.couleur("oeil", (255, 80, 52), "Neon")
    P = dict(L=2.6, hh=2.75, hs=2.35, dos=0.1, cou=0.6, tete_haut=-0.2, crane=1.2, bassin_r=0.85, poitrine_r=1.05,
             ecart_av=0.7, ecart_ar=0.68, av_haut=1.55, ar_haut=1.7, queue=2.4, patte_r=0.34)
    squelette(m, P)
    pv = m.pivots
    t = pv["Tete"]
    m.pivot("Machoire", (0, t.y - 0.2, t.z - 0.7))                                 # charnière sous l'oreille, comme un vrai fauve
    # ---------------------------------------------------------------- tronc
    with m.art("Bassin"):
        b = pv["Bassin"]
        m.ell("corps", b + V((0, 0.1, 0.05)), (0.8, 1.0, 0.85), u=8, v=5, plat=True)
        for k in range(3):                                                                    # cuisses en plaques qui se recouvrent
            for s in (1, -1):
                plaque(m, "corps", b + V((s * 0.86, 0.5 - 0.5 * k, 0.55 - 0.1 * k)), (0, 1, 0), (s * 0.15, 0.1, -1), 0.3, 0.8, evase=0.22, sortie=(s, 0, 0))
    with m.art("Colonne"):
        c = pv["Colonne"]
        m.ell("corps", c + V((0, 0, 0.0)), (0.85, 1.4, 0.9), u=8, v=5, plat=True)
        m.ell("sombre", c + V((0, 0.0, 0.46)), (0.68, 1.35, 0.55), u=8, v=5, plat=True)         # dos nuit
        for k in range(3):                                                                    # stries sombres sur les flancs
            for s in (1, -1):
                plaque(m, "sombre", c + V((s * 0.68, 1.15 - 0.8 * k, 0.5)), (0.15, 1, 0), (s * 0.2, 0.2, -1), 0.26, 1.0, evase=0.12, sortie=(s, 0, 0))
        for k in range(6):                                                                    # flammes rouges le long de l'échine
            y = c.y + 1.2 - k * 0.55
            h = 1.15 - 0.09 * abs(k - 2)
            flamme(m, "flamme", V((0.04 * (-1) ** k, y, c.z + 0.98 + 0.02 * k)), (0, -0.2, 1), (0, 1, 0.15), h, 0.95)
    with m.art("Poitrine"):
        p = pv["Poitrine"]
        m.ell("corps", p + V((0, 0.05, 0.0)), (1.15, 1.35, 1.2), u=8, v=5, plat=True)
        m.ell("ventre", p + V((0, -0.55, -0.4)), (0.8, 0.7, 0.75), u=7, v=5, plat=True)         # poitrail sauge
        for k, z in enumerate((0.05, -0.35, -0.75)):                                          # plastron de plaques
            for x in (-0.38, 0.38) if k % 2 == 0 else (-0.62, 0.0, 0.62):
                plaque(m, "ventre", p + V((x, -0.98 + 0.12 * k, z + 0.35)), (1, 0, 0), (0, -0.1, -1), 0.34, 0.6, evase=0.25, sortie=(0, -1, 0))
        a = pv["Cou"]
        m.tube("corps", [p + V((0, -0.3, 0.1)), a + V((0, -0.2, 0.05)), t + V((0, 0.35, 0.0))], [(1.0, 0.95), (0.9, 0.85), (0.85, 0.8)],
               cotes=6, debut="rien", fin="rien", plat=True)
        for s in (1, -1):                                                                     # grappes de cristaux sur les épaules
            for (dx, dy, h, tilt) in ((0.55, 0.2, 0.8, 0.25), (0.8, -0.35, 0.6, 0.5), (0.3, -0.35, 0.55, 0.1)):
                m.cristal("ivoire", p + V((s * dx, dy, 0.85)), (s * tilt, 0.15, 1), h, 0.2, cotes=4)
    # ---------------------------------------------------------------- tête (K : tête surdimensionnée)
    K = 1.25

    def T(x, y, z):
        return t + V((x * K, y * K, z * K))

    def R(a, b, c):
        return (a * K, b * K, c * K)
    with m.art("Tete"):
        m.ell("corps", T(0, -0.35, 0.1), R(1.2, 1.0, 0.8), u=8, v=6, plat=True)                       # crâne massif
        for x in (-0.4, 0.0, 0.4):                                                            # stries du front
            plaque(m, "sombre", T(x, -0.95, 0.8), (1, 0, 0), (0, 0.95, -0.25), 0.12 * K, 0.75 * K, ep=0.05)
        m.ell("ventre", T(0, -1.45, -0.3), R(0.66, 0.8, 0.46), u=7, v=5, plat=True)                    # museau court et large
        m.ell("sombre", T(0, -1.98, -0.05), R(0.34, 0.24, 0.22), u=6, v=4, plat=True)                  # truffe
        m.ell("sombre", T(0, -1.35, -0.7), R(0.58, 0.62, 0.13), u=6, v=3, plat=True)                   # palais sombre
        for s in (1, -1):
            for k, z in enumerate((0.15, -0.2)):                                                   # favoris : plaques claires
                plaque(m, "ventre", T(s * 1.02, -0.75 + 0.15 * k, z), (0, 0.3, 1), (s * 0.35, 1, -0.3), 0.32 * K, 0.9 * K, evase=0.3, sortie=(s, 0, 0))
            # crocs de sabre plantés dans la mâchoire du haut
            m.cone("ivoire", T(s * 0.5, -1.75, -0.4), T(s * 0.58, -1.85, -1.35), 0.2 * K, cotes=4, plat=True)
            for (y, dz) in ((-1.4, 0.0), (-1.1, 0.05)):
                m.cone("ivoire", T(s * 0.62, y, -0.6), T(s * 0.62, y - 0.02, -0.98 - dz), 0.09 * K, cotes=3, plat=True)
            e = T(s * 0.6, -0.9, 0.3)
            dd = V((s * 0.6, -0.8, 0)).normalized()
            m.ell("sombre", e - dd * 0.02, (0.16 * K, 0.44 * K, 0.43 * K), axe=dd, u=7, v=5)                # cerne sombre
            m.ell("oeil", e + dd * 0.04 * K, (0.2 * K, 0.36 * K, 0.36 * K), axe=dd, u=7, v=5)                 # iris rouge vif
            m.ell("sombre", e + dd * 0.22 * K, (0.05 * K, 0.07 * K, 0.34 * K), axe=dd, u=5, v=4)              # pupille fendue de chat
            m.ell("ivoire", e + dd * 0.2 * K + V((0, 0, 0.2 * K)) + dd.cross(V((0, 0, 1))) * 0.12 * K, (0.04 * K, 0.07 * K, 0.07 * K), axe=dd, u=4, v=3)   # reflet
            m.ell("sombre", e + V((s * 0.15, -0.02, 0.47 * K)), (0.6 * K, 0.22 * K, 0.18 * K), axe=(-s * 0.9, -0.3, -0.4), u=6, v=4, plat=True)     # arcade furieuse
            m.ell("sombre", T(s * 0.14, -1.85, 0.18), (0.06, 0.1, 0.05), u=4, v=3, plat=True)
            # oreille : pavillon vert, creux sauge
            panneau(m, "corps", [T(s * 0.45, 0.1, 0.7), T(s * 1.12, 0.15, 0.5), T(s * 0.98, 0.25, 1.65)], epaisseur=0.1)
            panneau(m, "ventre", [T(s * 0.6, 0.05, 0.78), T(s * 0.98, 0.1, 0.66), T(s * 0.9, 0.2, 1.3)], epaisseur=0.14)
    with m.art("Machoire"):
        mj = pv["Machoire"]
        ang = 0.72
        d = V((0, -math.cos(ang), -math.sin(ang)))                                            # gueule déjà ouverte au repos
        n = V((0, math.sin(ang), -math.cos(ang)))
        m.ell("sombre", mj + d * 1.05 * K + n * -0.05, (1.15 * K, 0.52 * K, 0.26 * K), axe=d, u=7, v=4, plat=True)
        m.ell("ventre", mj + d * 1.15 * K + n * -0.22 * K, (0.7 * K, 0.4 * K, 0.14 * K), axe=d, u=6, v=3, plat=True)        # menton clair
        m.ell("flamme", mj + d * 1.05 * K + n * 0.24 * K, (0.62 * K, 0.22 * K, 0.07), axe=d, u=6, v=3, plat=True)    # langue
        for s in (1, -1):
            for f in (0.5, 1.0, 1.5):
                m.cone("ventre", mj + d * f * K + V((s * 0.38 * K, 0, 0)) + n * 0.12, mj + d * f * K + V((s * 0.38 * K, 0, 0)) + n * 0.5, 0.09 * K, cotes=3, plat=True)
    # ---------------------------------------------------------------- pattes
    for cote, s in (("G", 1), ("D", -1)):
        e, co, pa = pv["EpauleAv" + cote], pv["CoudeAv" + cote], pv["PatteAv" + cote]
        r = P["patte_r"]
        with m.art("EpauleAv" + cote):
            m.tube("corps", [e + V((0, 0.1, 0.2)), co + V((0, 0, 0.1))], [r * 2.1, r * 1.5], cotes=5, debut="rond", fin="rond", plat=True)
        with m.art("CoudeAv" + cote):
            m.tube("corps", [co + V((0, 0, 0.1)), (co + pa) / 2 + V((0, -0.05, 0)), pa + V((0, 0, 0.3))], [r * 1.5, r * 1.0, r * 1.1], cotes=5, debut="rien", fin="rond", plat=True)
        with m.art("PatteAv" + cote):
            m.tube("ivoire", [pa + V((0, 0.05, 0.95)), pa + V((0, -0.1, 0.35))], [r * 1.35, r * 1.6], cotes=5, debut="rond", fin="rien", plat=True)    # chaussette claire
            m.ell("ivoire", pa + V((0, -0.3, 0.05)), (r * 2.0, r * 2.9, r * 0.95), u=7, v=4, plat=True)
            for k in range(3):
                x = (k - 1) * r * 1.5
                m.cone("ivoire", pa + V((x, -r * 2.8, 0.0)), pa + V((x * 1.1, -r * 4.5, -0.1)), r * 0.5, cotes=4, plat=True)
        h, g, f = pv["HancheAr" + cote], pv["GenouAr" + cote], pv["PatteAr" + cote]
        r2 = r * 1.05
        with m.art("HancheAr" + cote):
            m.ell("corps", h + V((s * 0.1, 0.0, -0.35)), (r2 * 1.7, r2 * 2.8, r2 * 2.9), rot=(-0.3, 0, 0), u=7, v=5, plat=True)
        with m.art("GenouAr" + cote):
            m.tube("corps", [g + V((0, 0, 0.1)), V((g.x, f.y + 0.5, 0.8)), f + V((0, 0, 0.35))], [r2 * 1.5, r2 * 1.05, r2 * 1.1], cotes=5, debut="rond", fin="rond", plat=True)
        with m.art("PatteAr" + cote):
            m.tube("ivoire", [f + V((0, 0.1, 1.0)), f + V((0, -0.1, 0.35))], [r2 * 1.3, r2 * 1.6], cotes=5, debut="rond", fin="rien", plat=True)    # chaussette claire
            m.ell("ivoire", f + V((0, -0.3, 0.02)), (r2 * 2.0, r2 * 2.9, r2 * 0.95), u=7, v=4, plat=True)
            for k in range(3):
                x = (k - 1) * r2 * 1.5
                m.cone("ivoire", f + V((x, -r2 * 2.8, 0.0)), f + V((x * 1.1, -r2 * 4.4, -0.1)), r2 * 0.5, cotes=4, plat=True)
    # ---------------------------------------------------------------- queue fine, flamme au bout
    a, b = pv["Queue1"], pv["Queue2"]
    with m.art("Queue1"):
        m.tube("corps", [a + V((0, -0.1, 0)), (a + b) / 2 + V((0, 0, 0.2)), b], [0.4, 0.3, 0.24], cotes=5, debut="rond", fin="rond", plat=True)
    with m.art("Queue2"):
        fin = b + V((0, 1.0, 0.9))
        m.tube("corps", [b, (b + fin) / 2 + V((0, 0.4, 0.1)), fin], [0.24, 0.2, 0.17], cotes=5, debut="rien", fin="rond", plat=True)
        flamme(m, "flamme", fin + V((0, -0.05, 0.05)), (0, 0.25, 1), (0, 1, -0.2), 1.1, 0.5)
    return P
