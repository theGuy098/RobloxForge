"""Sous-famille « canide » (squelette Quadrupede) : loup-cristal. Museau long et fin, gueule entrouverte (langue, gencives, crocs plantés),
poitrail et collerette en plaques de fourrure superposées, taille étroite, hautes pattes qui virent à l'ambre, queue touffue.
Zones de couleur par faces : dos sombre, flanc moyen, ventre clair ; motif net : masque sombre sur le museau et l'arcade."""
import math

from famille_rongeur import squelette
from noyau import V

R_DOS, R_CORPS, R_VENTRE = "dos", "corps", "ventre"


def loup_gris(m, region):
    m.couleur("dos", (46, 54, 108), "SmoothPlastic")           # cobalt nuit : dos, masque, intérieur de gueule
    m.couleur("corps", (92, 114, 182), "SmoothPlastic")        # cobalt moyen : flancs
    m.couleur("ventre", (228, 232, 246), "SmoothPlastic")      # sel clair : ventre, poitrail, gorge
    m.couleur("pied", (242, 178, 62), "SmoothPlastic")         # ambre : pattes (griffes comprises), couleur 2
    m.couleur("oeil", (255, 218, 70), "Neon")
    m.couleur("ivoire", (250, 242, 216), "SmoothPlastic")      # crocs
    m.couleur("bouche", (214, 84, 104), "SmoothPlastic")       # gencives et langue
    P = dict(L=3.3, hh=2.9, hs=3.0, dos=0.05, cou=1.0, tete_haut=0.2, crane=0.92, bassin_r=0.7, poitrine_r=0.9,
             ecart_av=0.5, ecart_ar=0.55, av_haut=1.3, ar_haut=1.3, queue=2.0, patte_r=0.26)
    squelette(m, P)
    pv = m.pivots
    for cote in ("G", "D"):                                     # coude reculé : l'épaule descend en arrière, l'avant-bras repart vers l'avant
        pv["CoudeAv" + cote] = pv["CoudeAv" + cote] + V((0, 0.3, 0.0))
        pv["PatteAv" + cote] = pv["PatteAv" + cote] + V((0, -0.05, 0.0))
    t = pv["Tete"]
    cr = P["crane"]
    haut_l = V((0, 0, 1))
    charniere = V((0, t.y - 0.1, t.z - 0.46))
    m.pivot("Machoire", charniere)

    # ---- tronc : taille étroite, poitrail profond
    with m.art("Bassin"):
        m.ell(R_CORPS, pv["Bassin"] + V((0, 0.1, -0.2)), (0.62, 0.95, 0.72), u=8, v=5, plat=True)
        for k, (dx, dy) in enumerate(((0.5, 0.2), (-0.5, 0.2), (0.45, 0.75), (-0.45, 0.75))):                 # croupe : plaques de fourrure
            m.plaque(R_CORPS, pv["Bassin"] + V((dx, dy, 0.18)), (dx * 0.5, 1.0, -0.5), (dx, 0.1, 1), 0.7, 0.5, 0.14)
    with m.art("Colonne"):
        c = pv["Colonne"]
        with m.tons((R_DOS, R_CORPS, R_VENTRE)):
            m.ell(R_CORPS, c + V((0, 0.05, -0.3)), (0.58, 1.8, 0.62), u=8, v=5, plat=True)                       # taille fine
        m.ell(R_DOS, c + V((0, 0.9, -0.05)), (0.42, 1.1, 0.5), u=7, v=4, plat=True)                              # selle sombre jusque sur la croupe
        for k in range(5):                                                                                       # crinière dorsale : plaques sombres
            m.plaque(R_DOS, c + V((0, -0.7 + k * 0.5, 0.12)), (0, 1, -0.15), (0, 0, 1), 0.62, 0.42, 0.14)
    with m.art("Poitrine"):
        p = pv["Poitrine"]
        with m.tons((R_CORPS, R_CORPS, R_VENTRE), seuils=(0.45, -0.1)):
            m.ell(R_CORPS, p + V((0, -0.05, -0.5)), (0.84, 1.25, 1.05), u=8, v=5, plat=True)                    # poitrail profond
            m.tube(R_CORPS, [p + V((0, -0.5, 0.1)), p + V((0, -1.2, 0.3)), t + V((0, 0.5, -0.15))], [(0.68, 0.7), (0.58, 0.6), (0.5, 0.5)], cotes=6, debut="rien", fin="rond", plat=True)   # cou
        for row in range(3):                                                                                     # plastron : trois rangs de plaques claires qui se recouvrent
            for k in range(5 - row % 2):
                x = (k - (4 - row % 2) / 2) * 0.3
                m.plaque(R_VENTRE, p + V((x, -1.12 + row * 0.12, -0.2 - row * 0.4)), (x * 0.3, 0.3, -1), (x * 0.5, -1, 0.15), 0.72, 0.36, 0.14, 0.3)
        for k in range(8):                                                                                       # collerette : anneau de plaques autour du cou
            a = k / 8 * math.tau
            base = (p + t) / 2 + V((math.cos(a) * 0.62, 0.15, 0.0 + math.sin(a) * 0.62 - 0.05))
            m.plaque(R_CORPS, base, (math.cos(a) * 0.35, 0.75, math.sin(a) * 0.35 - 0.15), (math.cos(a), 0, math.sin(a)), 0.66, 0.4, 0.13)
    # ---- membres : hautes pattes minces, griffes dans les doigts
    for cote, s in (("G", 1), ("D", -1)):
        e, co, pa = pv["EpauleAv" + cote], pv["CoudeAv" + cote], pv["PatteAv" + cote]
        r = P["patte_r"]
        with m.art("EpauleAv" + cote):
            m.tube(R_CORPS, [e + V((0, 0.15, 0.05)), e + (co - e) * 0.5, co], [(r * 2.1, r * 2.4), (r * 1.7, r * 1.8), (r * 1.3, r * 1.3)], cotes=5, debut="rond", fin="rond", plat=True)
            for k in range(3):
                m.plaque(R_CORPS, e + V((s * r * 1.3, 0.35 - k * 0.0, -0.1 - k * 0.32)), (0.1 * s, 0.9, -0.35), (s, 0, 0.2), 0.6, 0.38, 0.12)
        with m.art("CoudeAv" + cote):
            m.tube(R_CORPS, [co, co + (pa - co) * 0.55 + V((0, 0.05, 0)), pa + V((0, 0, 0.22))], [(r * 1.3, r * 1.3), (r * 1.0, r * 1.0), (r * 0.8, r * 0.85)], cotes=5, debut="rien", fin="rond", plat=True)
        with m.art("PatteAv" + cote):
            griffes_patte(m, pa, r, s)
        h, g, f = pv["HancheAr" + cote], pv["GenouAr" + cote], pv["PatteAr" + cote]
        hock = V((g.x, f.y + 0.4, 0.82))
        with m.art("HancheAr" + cote):
            m.ell(R_CORPS, h + V((s * 0.05, 0.12, -0.5)), (0.42, 0.8, 1.05), rot=(-0.28, 0, 0), u=7, v=5, plat=True)                # cuisse
            for k in range(2):
                m.plaque(R_CORPS, h + V((s * 0.3, 0.1 + k * 0.3, 0.25 - k * 0.55)), (0.1 * s, 0.8, -0.6), (s, 0, 0.3), 0.7, 0.45, 0.13)
        with m.art("GenouAr" + cote):
            m.tube(R_CORPS, [g + V((0, -0.05, 0.1)), hock, f + V((0, 0, 0.25))], [(r * 1.5, r * 1.5), (r * 1.1, r * 1.1), (r * 0.8, r * 0.8)], cotes=5, debut="rond", fin="rond", plat=True)
        with m.art("PatteAr" + cote):
            griffes_patte(m, f, r * 1.05, s)
    # ---- queue touffue : tube + trois anneaux de plaques qui se recouvrent
    a, b = pv["Queue1"], pv["Queue2"]
    with m.art("Queue1"):
        m.tube(R_CORPS, [a + V((0, -0.1, 0.0)), (a + b) / 2 + V((0, 0, -0.05)), b], [(0.2, 0.22), (0.3, 0.32), (0.4, 0.42)], cotes=5, debut="rond", fin="rond", plat=True)
    with m.art("Queue2"):
        fin = b + V((0, 1.3, -0.95))
        m.tube(R_VENTRE, [b, (b + fin) / 2 + V((0, 0.1, 0.1)), fin], [(0.42, 0.44), (0.5, 0.52), (0.14, 0.16)], cotes=6, debut="rond", fin="pointe", plat=True)
        d = (fin - b).normalized()
        for ring in range(3):
            q = b + (fin - b) * (0.12 + ring * 0.27)
            for k in range(5):
                ang = k / 5 * math.tau + ring * 0.6
                lat = V((math.cos(ang), 0, math.sin(ang)))
                m.plaque(R_VENTRE, q + lat * 0.38, d + lat * 0.12, lat, 0.82 - ring * 0.1, 0.5, 0.16)
    # ---- tête : crâne, museau long et fin, masque sombre, grandes oreilles, yeux furieux
    with m.art("Tete"):
        with m.tons((R_DOS, R_CORPS, R_VENTRE), seuils=(0.62, -0.45)):
            m.ell(R_CORPS, t + V((0, -0.15, 0.1)), (cr * 0.8, cr, cr * 0.75), u=8, v=5, plat=True)                          # crâne
            base, nez = t + V((0, -0.55, -0.12)), t + V((0, -2.0, -0.34))
            m.tube(R_CORPS, [base, (base + nez) / 2 + V((0, 0, 0.0)), nez], [(0.44, 0.36), (0.3, 0.25), (0.2, 0.17)], cotes=6, debut="rien", fin="rond", plat=True)   # museau long et fin
        m.ell(R_DOS, nez + V((0, -0.04, 0.07)), (0.2, 0.17, 0.14), u=6, v=4, plat=True)                              # truffe
        for s in (1, -1):
            e = t + V((s * 0.5, -0.52, 0.22))
            m.oeil_expressif(e, 0.27, (s * 0.6, -0.78, 0.08), iris="oeil", contour=R_DOS, arcade=R_DOS, colere=0.8, cote=s)
            o = t + V((s * 0.4, 0.2, 0.5))                                                                          # oreille : grande lame, creux clair
            m.tube(R_CORPS, [o, o + V((s * 0.18, 0.04, 0.55)), o + V((s * 0.32, 0.08, 1.2))], [(0.42, 0.14), (0.32, 0.11), (0, 0)], cotes=4, debut="rond", fin="pointe", plat=True)
            m.tube(R_VENTRE, [o + V((-s * 0.02, -0.09, 0.08)), o + V((s * 0.14, -0.1, 0.6))], [(0.24, 0.05), (0.14, 0.04)], cotes=4, debut="rien", fin="rond", plat=True)
            for k in range(3):                                                                                      # favoris : trois plaques de joue qui se recouvrent
                m.plaque(R_VENTRE, t + V((s * 0.5, -0.1 + k * 0.1, -0.12 - k * 0.14)), (s * 0.4, 0.8, -0.5), (s, 0, 0.1), 0.62, 0.38, 0.12)
        m.gueule(charniere, 1.9, 0.4, 0.5, ouverture=0.42, dents=5, dents_bas=3, dent=0.3, precision=6, roles=dict(peau_bas=R_VENTRE, interieur=R_DOS, gencive="bouche", langue="bouche", dent="ivoire"))
    return P


def griffes_patte(m, pa, r, s):
    """Patte : coussinet d'ambre, trois doigts qui prolongent le volume, griffes plantées dans les doigts."""
    m.ell("pied", pa + V((0, -0.12, 0.0)), (r * 1.5, r * 2.2, r * 0.75), u=7, v=4, plat=True)
    for k in range(3):
        x = (k - 1) * r * 1.0
        doigt = pa + V((x, -r * 2.2, -0.01))
        m.ell("pied", doigt, (r * 0.5, r * 1.0, r * 0.45), u=6, v=4, plat=True)
        m.cone("pied", doigt + V((0, -r * 0.5, 0.0)), doigt + V((x * 0.15, -r * 1.9, -0.05)), r * 0.38, cotes=4, plat=True)
