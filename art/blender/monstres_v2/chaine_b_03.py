"""Chaîne bestiaire_b, lot 3. Une fonction par monstre ; description dans descriptions/<id>.md.
Néons : Roblox les éclaircit et décale la teinte (vert vif -> cyan), les choisir plus sombres et plus saturés que voulu."""
import math

from mathutils import Matrix, Vector as V

from anatomie_b import bras, collerette, gueule, jambe, jambe_arriere, jambe_avant, main_ouverte, meche, pivots_quadrupede, plume, poing  # noqa: F401
from chaine_b_01 import teintes
from chaine_b_02 import cristal, dalle, jambe_sabot, patte_echassier  # noqa: F401
from sculpture_b import courbe  # noqa: F401


def araignee_de_bruine(m):
    teintes(m, neon=("goutte",), corps=(70, 84, 168), nuit=(40, 44, 92), nuage=(226, 234, 246), pluie=(138, 158, 196), goutte=(20, 170, 214), bouche=(178, 44, 96))
    m.pivot("Corps", (0, 0.1, 1.4))
    m.pivot("Tete", (0, -0.65, 1.45))
    m.pivot("Queue1", (0, 0.75, 1.55))
    m.pivot("Queue2", (0, 1.9, 2.0))
    m.pivot("Dard", (0, 2.7, 1.9))
    with m.art("Corps"):
        m.loft([((0, 0.95, 1.55), 0.3, 0.28), ((0, 0.55, 1.42), 0.72, 0.52), ((0, -0.1, 1.38), 0.86, 0.6), ((0, -0.7, 1.45), 0.66, 0.52)], lambda f: "corps" if f.h > -0.3 else "nuit", n=9, bruit=0.05)
        collerette(m, "nuage", (0, -0.42, 1.5), (0, 1, 0.12), 0.72, 0.52, 8, 0.72, 0.3, 0.14, debut=-0.4, fin=math.pi + 0.4, ouverture=0.65, leve=0.15, n=4)
    # abdomen : nuage de pluie, dessus blanc, dessous gris, gouttes pendues à leur fil
    with m.art("Queue1"):
        peau = lambda f: "pluie" if f.p.z < 1.95 else "nuage"  # noqa: E731
        for c, r in (((0, 1.75, 2.15), (1.05, 1.1, 0.88)), ((0.62, 1.35, 2.45), (0.62, 0.6, 0.55)), ((-0.6, 1.5, 2.5), (0.66, 0.62, 0.6)), ((0.12, 1.75, 2.9), (0.68, 0.66, 0.52)),
                     ((0.72, 2.2, 2.2), (0.6, 0.6, 0.52)), ((-0.72, 2.25, 2.15), (0.58, 0.58, 0.5)), ((0, 2.65, 2.3), (0.62, 0.52, 0.52))):
            m.bloc(peau, c, r, n=8, bruit=0.06)
        for x, y, L in ((0.55, 1.35, 0.5), (-0.62, 1.6, 0.62), (0.05, 2.1, 0.4), (0.78, 2.2, 0.72), (-0.6, 2.4, 0.45), (0.1, 2.85, 0.75)):
            z = 1.75 if abs(x) > 0.5 else 1.5
            if y > 2.6:
                z = 1.95
            m.loft([((x, y, z), 0.03, 0.03), ((x, y, z - L), 0.03, 0.03)], "pluie", n=3, debut="rien", fin="rien")
            m.loft([((x, y, z - L + 0.14), 0, 0), ((x, y, z - L - 0.12), 0.11, 0.11), ((x, y, z - L - 0.24), 0.12, 0.12), ((x, y, z - L - 0.36), 0.0, 0.0)], "goutte", n=6, debut="pointe", fin="pointe")
    # tête d'araignée sauteuse : large, plate de face, chélicères épaisses
    haut = [((0, -0.5, 1.6), 0.66, 0.55), ((0, -0.95, 1.72), 1.0, 0.72, 0.5), ((0, -1.4, 1.68), 0.94, 0.64, 0.42), ((0, -1.62, 1.6), 0.7, 0.44, 0.3)]
    with m.art("Tete"):
        m.loft(haut, lambda f: "nuit" if f.h > 0.62 else "bouche" if f.h < -0.62 and f.i == 2 else "corps", n=8, phase=0.5, exposant=0.85, bruit=0.03)
        with m.miroir():
            m.oeil((0.38, -1.72, 1.82), (0.18, -1, 0.05), 0.33, 0.38, incl=0.16, iris="goutte", reflet="nuage", fente=False)
            m.oeil((0.86, -1.4, 1.95), (0.72, -0.72, 0.15), 0.17, 0.19, incl=0.2, iris="goutte", reflet=None, fente=False)
            for x, y, z in ((0.3, -1.45, 2.36), (0.62, -1.15, 2.35)):
                p, nrm = m.surface((x, y - 0.1, 4), (0, 0, -1))
                m.dome("goutte", [p + V((math.cos(t) * 0.1, math.sin(t) * 0.1, 0)) for t in [k / 6 * math.tau for k in range(6)]], nrm, releve=0.07, fond=0.12)
            m.loft([((0.08, -1.82, 2.02), 0.1, 0.08), ((0.42, -1.75, 2.24), 0.2, 0.12), ((0.85, -1.4, 2.3), 0.15, 0.1), ((1.25, -0.95, 2.55), 0, 0)], "nuage", n=5, fin="pointe", cote=(0, 1, 0))
            for z, L in ((1.62, 0.55), (1.35, 0.48)):
                meche(m, "nuage", (0.85, -1.12, z), (0.85, 0.45, -0.35), L, 0.22, 0.12, cote=(0, 0.3, 1), n=4)
            # chélicères et crochets
            m.loft([((0.3, -1.45, 1.42), 0.27, 0.26), ((0.34, -1.75, 1.15), 0.29, 0.28), ((0.34, -1.86, 0.88), 0.22, 0.2)], "corps", n=7, debut="rien", bruit=0.05)
            m.loft([((0.34, -1.88, 0.9), 0.14, 0.14), ((0.4, -2.05, 0.62), 0.12, 0.12), ((0.22, -1.98, 0.28), 0, 0)], "ivoire", n=5, debut="rien", fin="pointe")
            m.crocs("ivoire", [(0.12, -1.5, 1.22), (0.13, -1.68, 1.2)], (-0.1, -0.2, -1), 0.24, 0.07)
    with m.miroir():
        for n, y, g, p in (("P1", -0.45, (1.35, -1.35, 2.35), (1.75, -2.55, 2.0)), ("P2", -0.15, (1.75, -0.75, 2.15), (2.65, -1.35, 0.0)),
                           ("P3", 0.18, (1.8, 0.45, 2.1), (2.75, 0.75, 0.0)), ("P4", 0.45, (1.55, 1.3, 2.2), (2.3, 2.4, 0.0))):
            h, g, p = V((0.55, y, 1.35)), V(g), V(p)
            m.pivot2(n + "Cuisse", h)
            m.pivot2(n + "Tarse", g)
            lat = (g - h).cross(V((0, 0, 1))).normalized()
            with m.art(n + "CuisseG"):
                m.loft([(h, 0.2, 0.2), (h.lerp(g, 0.45), 0.27, 0.27), (g, 0.2, 0.2)], "corps", n=6, cote=lat, bruit=0.05)
            with m.art(n + "TarseG"):
                role = "nuage" if n == "P1" else "nuit"
                m.loft([(g + (g - p) * 0.06, 0.18, 0.18), (g.lerp(p, 0.3), 0.22, 0.22), (g.lerp(p, 0.62), 0.13, 0.13), (p, 0, 0)], role, n=6, fin="pointe", cote=lat)
    return m


def cerf_spectre(m):
    teintes(m, neon=("ame",), pelage=(48, 88, 90), brume=(198, 222, 214), os=(240, 232, 206), ame=(14, 180, 160), mousse=(122, 168, 62))
    pivots_quadrupede(m, (0, 1.35, 3.3), (0, 0.6, 3.5), (0, -0.3, 3.55), (0, -0.75, 3.8), (0, -1.15, 5.25), (0, -1.3, 5.05), (0, 1.95, 3.6), (0, 2.2, 3.5))
    with m.art("Bassin"):
        m.loft([((0, 2.0, 3.35), 0.36, 0.38), ((0, 1.55, 3.4), 0.66, 0.66), ((0, 0.95, 3.4), 0.58, 0.52), ((0, 0.5, 3.52), 0.44, 0.34)], lambda f: "brume" if f.i == 0 or f.h < -0.6 else "pelage", n=9, bruit=0.05)
        for x in (-0.16, 0.16, 0):
            meche(m, "brume", (x, 1.95, 3.6), (x * 1.5, 0.9, -0.25 if x else 0.25), 0.75, 0.2, 0.12, cote=(1, 0, 0), n=4)
        for k, y in enumerate((1.7, 1.2)):                                              # pelage en lambeaux sous la hanche
            with m.miroir():
                meche(m, "pelage", (0.52, y, 3.15), (0.25, 0.35, -1), 0.85, 0.26, 0.1, cote=(0, 1, 0.3), n=4)
    with m.art("Poitrine"):
        m.loft([((0, 0.85, 3.6), 0.34, 0.24), ((0, 0.2, 3.72), 0.52, 0.3), ((0, -0.45, 3.82), 0.6, 0.42), ((0, -0.95, 3.85), 0.46, 0.5)], "pelage", n=8, bruit=0.05)
        m.loft([((0, -0.95, 3.5), 0.2, 0.16), ((0, -0.75, 2.75), 0.17, 0.12), ((0, 0.1, 2.4), 0.14, 0.1), ((0, 0.78, 2.52), 0.08, 0.07)], "os", n=5, bruit=0.05)     # sternum
        with m.miroir():
            for k, y in enumerate((-0.28, 0.1, 0.48, 0.86)):
                r = 1 - 0.1 * k
                m.loft([((0.2, y, 3.72), 0.08, 0.09), ((0.76 * r, y + 0.06, 3.35), 0.07, 0.09), ((0.74 * r, y, 2.8), 0.07, 0.085), ((0.1, y - 0.12, 2.42 + 0.03 * k), 0.06, 0.07)], "os", n=4, debut="rien", fin="rien")
        # l'âme : une flamme en trois langues
        m.bloc("ame", (0, 0.25, 2.95), (0.44, 0.55, 0.38), n=7, bruit=0.08)
        for x, y, h in ((0, 0.45, 0.7), (0.18, 0.1, 0.62), (-0.18, 0.25, 0.62)):
            m.loft([((x * 0.8, y, 3.0), 0.2, 0.2), ((x * 1.1, y + 0.05, 3.0 + h * 0.5), 0.14, 0.14), ((x * 0.7, y + 0.15, 3.0 + h), 0, 0)], "ame", n=5, debut="rien", fin="pointe")
    with m.art("Cou"):
        m.loft([((0, -0.65, 3.7), 0.5, 0.58), ((0, -0.95, 4.25), 0.38, 0.42), ((0, -1.05, 4.85), 0.31, 0.34), ((0, -1.1, 5.35), 0.3, 0.32)], "pelage", n=8, bruit=0.05)
        for z, y, w, L in ((4.95, -1.25, 0.28, 0.85), (4.5, -1.22, 0.36, 0.95), (4.05, -1.12, 0.46, 1.05)):                  # fanon de brume, trois rangs
            for x in (-1, 0, 1):
                meche(m, "brume", (x * w * 0.8, y + abs(x) * 0.14, z), (x * 0.25, -0.12, -1), L, 0.25, 0.12, cote=(1, x * 0.5, 0), n=4)
    ya, yp = -0.8, 1.6
    jambe_sabot(m, True, "G", (0.52, ya, 3.2), (0.58, ya + 0.2, 1.9), (0.58, ya, 0.42), (0.42, 0.23, 0.16), ("pelage", "pelage", "brume"), sabot="ame", taille=0.3)
    jambe_sabot(m, True, "D", (-0.52, ya, 3.2), (-0.58, ya - 0.75, 2.35), (-0.58, ya - 0.5, 1.35), (0.42, 0.23, 0.16), ("pelage", "pelage", "brume"), sabot="ame", taille=0.3, devant=(0, -0.65, -0.75))
    for c, s, y in (("G", 1, 0.15), ("D", -1, -0.15)):
        jambe_sabot(m, False, c, (s * 0.48, yp - 0.05, 3.1), [(s * 0.58, yp - 0.3 + y, 2.25), (s * 0.56, yp + 0.42 + y, 1.45)], (s * 0.56, yp + 0.22 + y, 0.42), (0.52, 0.27, 0.16),
                    ("pelage", "pelage", "brume"), sabot="ame", taille=0.3)
    # crâne nu
    haut = [((0, -0.95, 5.5), 0.34, 0.34), ((0, -1.35, 5.62), 0.56, 0.42, 0.32), ((0, -1.82, 5.45), 0.5, 0.34, 0.26), ((0, -2.3, 5.12), 0.3, 0.24, 0.16), ((0, -2.8, 4.82), 0.24, 0.18, 0.12)]
    bas = [((0, -1.35, 5.12), 0.34, 0.1, 0.16), ((0, -1.85, 4.92), 0.27, 0.08, 0.14), ((0, -2.5, 4.58), 0.17, 0.07, 0.11)]
    gueule(m, haut, bas, (0, -1.35, 5.18), 0.36, lambda f: "sombre" if f.h < -0.62 and f.i >= 1 else "os", lambda f: "sombre" if f.h > 0.62 else "os", role_dent="os",
           dents_haut=((0.95, 0.75, 0.17), (0.84, 0.85, 0.17), (0.73, 0.88, 0.17), (0.62, 0.9, 0.17)), dents_bas=((0.95, 0.7, 0.16), (0.75, 0.8, 0.15), (0.55, 0.85, 0.15)), r_dent=0.075, langue=None)
    with m.art("Tete"), m.miroir():
        m.oeil((0.46, -1.7, 5.62), (0.78, -0.6, 0.2), 0.27, 0.29, incl=0.3, iris="ame", reflet="os", cerne=1.45)
        m.loft([((0.12, -2.0, 5.66), 0.09, 0.07), ((0.45, -1.78, 5.9), 0.17, 0.11), ((0.66, -1.35, 5.98), 0.1, 0.08)], "os", n=5, cote=(0.3, 1, 0))
        m.dome("sombre", [(0.03, -2.86, 5.0), (0.15, -2.76, 5.02), (0.13, -2.9, 4.84), (0.03, -2.93, 4.82)], (0.25, -0.9, 0.45), fond=0.12)            # naseaux
        meche(m, "mousse", (0.42, -1.1, 5.6), (1, 0.45, -0.1), 0.85, 0.2, 0.08, cote=(0, -0.3, 1), n=4)                                               # oreille moussue
        # bois : perche, andouillers à pointe d'âme, mousse pendante
        t = [V(p) for p in ((0.22, -1.25, 5.9), (0.6, -0.95, 6.5), (1.3, -0.75, 7.0), (1.95, -0.95, 7.65), (1.95, -1.3, 8.4))]
        m.loft([(t[0], 0.17, 0.17), (t[1], 0.15, 0.15), (t[2], 0.14, 0.14), (t[3], 0.12, 0.12), (t[4], 0, 0)], lambda f: "ame" if f.i == 3 else "os", n=6, debut="rien", fin="pointe", bruit=0.08)
        for a, d, L in ((t[1], (0.1, -1, 0.45), 0.95), (t[1].lerp(t[2], 0.55), (-0.15, 0.1, 1), 1.15), (t[2], (0.2, -0.95, 0.6), 0.95), (t[2].lerp(t[3], 0.55), (0.95, 0.1, 0.35), 0.75), (t[3], (-0.45, 0.15, 1), 0.8)):
            d = V(d).normalized()
            m.loft([(a, 0.11, 0.11), (a + d * L * 0.6 + V((0, 0, 0.06)), 0.09, 0.09), (a + d * L + V((0, 0, 0.18)), 0, 0)], lambda f: "ame" if f.i else "os", n=5, debut="rien", fin="pointe")
        for f, L in ((0.3, 0.6), (0.75, 0.85), (1.25, 0.7), (1.7, 0.95), (2.4, 0.65)):
            i = int(f)
            p = t[i].lerp(t[i + 1], f - i)
            meche(m, "mousse", p + V((0, 0, 0.02)), (0.05, 0.1, -1), L, 0.17, 0.07, cote=(t[i + 1] - t[i]), n=4)
    return m
