"""Sous-famille « crabe » (squelette Crustace : Corps, Tete, PinceBras/PinceMain, P1..P3 Cuisse/Tarse). Carapace en dôme, deux pinces
inégales, yeux sur pédoncules, quatre paires de pattes (la 4e partage les joints de la 3e). Modules : balanes, coquillages, algues,
épines de carapace, fissures."""
import math

from noyau import V, Modele, miroir, teinte
from palettes import IVOIRE, SOMBRE, palette


def alea(seed):
    """Générateur déterministe (congruentiel) : mêmes modèles à chaque exécution."""
    etat = [seed * 2654435761 % 2 ** 32 or 1]

    def f():
        etat[0] = (etat[0] * 1664525 + 1013904223) % 2 ** 32
        return etat[0] / 2 ** 32
    return f


def pince(m, cote, s, epaule, coude, paume, taille, role, role_dents, role_bout, ouverture=0.35, abimee=False):
    """Pince : `PinceBras` (bras en deux segments) et `PinceMain` (paume, doigt fixe, doigt mobile denté)."""
    ep, co, pa = V((s * epaule[0], epaule[1], epaule[2])), V((s * coude[0], coude[1], coude[2])), V((s * paume[0], paume[1], paume[2]))
    r = taille
    with m.art("PinceBras" + cote):
        m.boule(role, ep, r * 0.62, u=8, v=5)
        m.tube(role, [ep, (ep + co) / 2 + V((0, 0, 0.3)), co], [r * 0.6, r * 0.55, r * 0.5], cotes=7, debut="rien", fin="rond")
        m.boule(role, co, r * 0.55, u=8, v=5)
    with m.art("PinceMain" + cote):
        axe = (pa - co).normalized()
        haut = V((0, 0, 1))
        m.boule(role, co, r * 0.5, u=8, v=5)
        centre = co + axe * r * 1.2
        m.ell(role, centre, (r * 1.55, r * 0.95, r * 0.85), axe=axe, haut=haut, u=10, v=7)
        for k in range(3):       # plaques claires sur le dos de la pince, balanes
            m.ell("plaque", co + axe * r * (0.9 + 0.7 * k) + V((0, 0, r * (0.8 - 0.07 * k))), (r * 0.5, r * 0.55, r * 0.2), axe=axe, haut=haut, u=6, v=4)
        # doigt fixe (bas) et doigt mobile (haut) : deux crochets qui se referment, dents d'ivoire
        base = co + axe * r * 2.2
        bas = base + V((0, 0, -r * 0.35))
        pointe_bas = base + axe * r * 1.9 + V((0, 0, -r * 0.05)) + haut.cross(axe) * 0.0
        m.tube(role, [bas, (bas + pointe_bas) / 2 + V((0, 0, -r * 0.1)), pointe_bas], [(r * 0.6, r * 0.34), (r * 0.5, r * 0.28), (0, 0)], cotes=6, debut="rien", fin="pointe")
        if abimee:
            m.tube(role, [base + V((0, 0, r * 0.4)), base + axe * r * 0.9 + V((0, 0, r * 0.6))], [(r * 0.55, r * 0.34), (r * 0.4, r * 0.25)], cotes=6, debut="rien", fin="plat")
        else:
            haut_base = base + V((0, 0, r * 0.4))
            pointe_haut = base + axe * r * 2.0 + V((0, 0, r * (0.4 - ouverture)))
            m.tube(role, [haut_base, (haut_base + pointe_haut) / 2 + V((0, 0, r * 0.25)), pointe_haut], [(r * 0.6, r * 0.34), (r * 0.5, r * 0.28), (0, 0)], cotes=6, debut="rien", fin="pointe")
        for k in range(4):
            f = (k + 0.7) / 4.6
            m.cone(role_dents, base + axe * r * 1.9 * f + V((0, 0, -r * 0.2)), base + axe * r * 1.9 * f + V((0, 0, r * 0.12)), r * 0.09, cotes=3, debut="rien")
        m.cone(role_bout, pointe_bas, pointe_bas + axe * r * 0.22, r * 0.12, cotes=4, debut="rien")


def vieux_crabe_roi(m, region):
    tons, accent = palette(region)
    ardoise, sable, brique = tons
    coque = (92, 56, 56)                # carapace sombre, prune patinée par les marées
    m.couleur("carapace", coque, "Slate")
    m.couleur("plaque", brique, "Slate")             # plaques claires : brique rouillée, elles découpent le dôme
    m.couleur("couronne", (232, 124, 104), "Slate")  # corail : la couronne du roi, la touche de couleur des rives
    m.couleur("pattes", (172, 100, 68), "Slate")     # pattes plus claires : le contraste lit les articulations
    m.couleur("ventre", teinte(sable, dl=0.0, ds=0.8), "Sand")
    m.couleur("ivoire", IVOIRE, "Sand")             # balanes, dents, coquillages
    m.couleur("algue", (64, 88, 64), "Fabric")
    m.couleur("oeil", accent, "Neon")               # accent d'écume : regard de prédateur
    m.couleur("sombre", SOMBRE, "SmoothPlastic")
    m.couleur("coquille", teinte(sable, dl=-0.1, ds=0.9), "Sand")
    az = alea(11)
    H0 = 3.4                                         # hauteur du corps
    m.pivot("Racine", (0, 0, 0))
    m.pivot("Corps", (0, 0.2, H0))
    m.pivot("Tete", (0, -3.6, H0 + 0.35))
    # pinces : bras levés (menace), pince gauche énorme, pince droite plus petite et ébréchée
    m.pivot2("PinceBras", (3.6, -2.3, H0 + 0.1))
    m.pivot2("PinceMain", (5.9, -4.2, H0 + 2.2))
    ys = (-1.6, -0.1, 1.4)
    for i, y in enumerate(ys, start=1):
        m.pivot2(f"P{i}Cuisse", (4.1, y, H0 - 0.3))
        m.pivot2(f"P{i}Tarse", (7.0, y - 0.1 * i + 0.3, H0 + 1.5))
    with m.art("Corps"):
        m.ell("carapace", (0, 0.3, H0 + 0.55), (5.2, 3.9, 1.95), u=14, v=8)           # dôme principal
        m.ell("carapace", (0, -2.7, H0 + 0.3), (3.6, 1.4, 1.3), u=12, v=6)            # front de carapace
        m.ell("ventre", (0, 0.3, H0 - 0.35), (4.6, 3.4, 0.9), u=12, v=6)              # plastron sous la carapace
        def surface(x, y):
            return H0 + 0.55 + 1.95 * math.sqrt(max(0.0, 1 - (x / 5.2) ** 2 - ((y - 0.3) / 3.9) ** 2))
        # plaques de carapace : écailles claires en rangées qui se chevauchent, brisent la grande surface lisse
        for (x, y, rx, ry) in ((-3.3, -0.8, 1.0, 0.8), (3.3, -0.8, 1.0, 0.8), (-3.7, 1.2, 1.0, 0.85), (3.7, 1.2, 1.0, 0.85),
                               (-2.0, -1.9, 1.0, 0.7), (2.0, -1.9, 1.0, 0.7), (-2.4, 2.4, 1.1, 0.7), (2.4, 2.4, 1.1, 0.7),
                               (0.0, 2.9, 1.3, 0.7), (-1.0, 1.3, 0.8, 0.6), (1.0, 1.3, 0.8, 0.6)):
            z = surface(x, y)
            inclin = (math.atan2(y - 0.3, 3.9) * 0.9, -math.atan2(x, 5.2) * 0.9, 0)
            m.ell("plaque", (x, y, z - 0.08), (rx, ry, 0.3), rot=(inclin[0] * -1, inclin[1] * -1, 0), u=8, v=4)
        # couronne : anneau de corail sur le sommet du dôme, huit longues pointes (la plus haute au front)
        cx, cy, ax, ay = 0.0, -0.3, 2.0, 1.55
        anneau = [(cx + math.cos(k / 12 * math.tau) * ax, cy + math.sin(k / 12 * math.tau) * ay, surface(cx + math.cos(k / 12 * math.tau) * ax, cy + math.sin(k / 12 * math.tau) * ay) + 0.05) for k in range(13)]
        m.tube("couronne", anneau, [0.3] * 13, cotes=6, debut="rond", fin="rond")
        for k in range(8):
            a = k / 8 * math.tau + math.pi / 8
            x, y = cx + math.cos(a) * ax, cy + math.sin(a) * ay
            base = V((x, y, surface(x, y) + 0.1))
            haut = 2.9 if math.sin(a) < -0.5 else 2.3        # pointes avant plus hautes : la couronne se lit de face
            bout = base + V((x * 0.12, y * 0.08, haut))
            m.tube("couronne", [base, base + (bout - base) * 0.5, bout], [(0.42, 0.42), (0.3, 0.3), (0, 0)], cotes=5, debut="rien", fin="pointe")
            m.cone("ivoire", base + (bout - base) * 0.8, bout + (bout - base).normalized() * 0.25, 0.16, cotes=4, debut="plat")
        # balanes et coquillages : le vieux roi porte son âge
        for (cx, cy) in ((-2.6, 0.4), (2.4, 1.3), (-0.8, 2.5), (3.4, -0.5), (-3.4, -1.2), (1.2, 3.0)):   # amas de balanes en dômes
            for k in range(6):
                x, y = cx + (az() - 0.5) * 1.3, cy + (az() - 0.5) * 1.3
                z = H0 + 0.55 + 1.95 * math.sqrt(max(0.0, 1 - (x / 5.2) ** 2 - ((y - 0.3) / 3.9) ** 2)) - 0.05
                m.ell("ivoire", (x, y, z), (0.3 + az() * 0.15, 0.3 + az() * 0.15, 0.28 + az() * 0.1), u=6, v=4)
        for (x, y, rot) in ((-1.8, 1.0, 0.4), (2.3, 0.2, -0.3)):
            z = H0 + 0.55 + 1.7
            m.ell("coquille", (x, y, z - 0.25), (0.8, 0.7, 0.22), rot=(0.2, 0.15, rot), u=8, v=4)    # pétoncle
            m.ell("ivoire", (x, y, z - 0.1), (0.5, 0.45, 0.1), rot=(0.2, 0.15, rot), u=7, v=4)
        m.cone("coquille", (-1.0, 2.0, H0 + 2.0), (-1.2, 2.4, H0 + 3.0), 0.55, cotes=7)        # coquille en spirale
        m.cone("ivoire", (-1.1, 2.25, H0 + 2.6), (-1.2, 2.4, H0 + 3.0), 0.3, cotes=7, debut="rien")
        # fissures sombres (cicatrices de combats)
        m.tube("sombre", [(-2.4, -0.8, H0 + 2.0), (-1.2, -0.2, H0 + 2.34), (0.2, 0.4, H0 + 2.4), (1.4, 0.2, H0 + 2.15), (2.5, -0.5, H0 + 1.7)], [0.05] * 5, cotes=3, debut="rond")
        for pts in (((-3.0, 1.8, H0 + 1.5), (-2.2, 2.2, H0 + 1.75), (-1.4, 2.4, H0 + 1.7)), ((2.8, 0.9, H0 + 1.7), (3.3, 0.3, H0 + 1.5), (3.8, -0.3, H0 + 1.2)),
                    ((-0.6, -1.6, H0 + 2.0), (0.2, -1.9, H0 + 1.95), (0.9, -2.3, H0 + 1.75))):
            m.tube("sombre", list(pts), [0.06] * 3, cotes=3, debut="rond", fin="rond")
        # algues pendantes
        for (x, y) in ((-3.6, 0.0), (3.8, 0.8), (-2.0, 2.8), (1.6, 3.3)):
            m.tube("algue", [(x, y, H0 + 0.9), (x * 1.08, y + 0.05, H0 + 0.2), (x * 1.1, y + 0.1, H0 - 0.7), (x * 1.12, y, H0 - 1.4)], [0.2, 0.17, 0.13, 0.05], cotes=4, debut="rond")
    with m.art("Tete"):
        # visage regroupé sur le front : deux gros yeux sous une arcade, la bouche juste dessous
        f = V((0, -4.0, H0 + 0.35))
        m.ell("carapace", f + V((0, 0.15, 0.62)), (1.9, 0.55, 0.42), u=9, v=5)                    # arcade sourcilière lourde
        for s in (1, -1):
            m.tube("carapace", [f + V((s * 0.65, 0.5, 0.25)), f + V((s * 0.95, -0.1, 0.5)), f + V((s * 1.0, -0.3, 0.62))], [0.34, 0.3, 0.3], cotes=6, debut="rond", fin="rond")
            m.ell("oeil", f + V((s * 1.0, -0.62, 0.62)), (0.3, 0.2, 0.32), axe=(s * 0.25, -1, 0), u=8, v=6)
            m.ell("sombre", f + V((s * 1.0, -0.8, 0.62)), (0.07, 0.07, 0.2), axe=(0, -1, 0), u=5, v=4)
            m.cone("carapace", f + V((s * 0.55, -0.1, 0.95)), f + V((s * 1.45, -0.55, 1.15)), 0.14, cotes=4)   # sourcil en épine, air furieux
            m.tube("sombre", [f + V((s * 0.3, 0.2, 0.0)), f + V((s * 1.1, -0.9, 1.7)), f + V((s * 1.5, -1.6, 0.9))], [0.05, 0.045, 0.03], cotes=3, debut="rond", fin="rond")   # antennes
        # bouche large, sous les yeux : fente sombre, crocs haut et bas, deux mandibules recourbées
        m.ell("sombre", f + V((0, -0.2, -0.45)), (1.0, 0.3, 0.3), u=9, v=5)
        for k in range(5):
            x = (k - 2) * 0.36
            m.cone("ivoire", f + V((x, -0.42, -0.3)), f + V((x * 0.95, -0.46, -0.72 + 0.0)), 0.1, cotes=3, debut="plat")
        for s in (1, -1):
            m.tube("ivoire", [f + V((s * 0.55, -0.3, -0.5)), f + V((s * 1.0, -0.7, -0.9)), f + V((s * 0.85, -1.2, -1.2)), f + V((s * 0.4, -1.45, -1.15))],
                   [(0.2, 0.2), (0.17, 0.17), (0.13, 0.13), (0, 0)], cotes=5, debut="rond", fin="pointe")
    pince(m, "G", 1, (3.6, -2.3, H0 + 0.1), (5.0, -3.4, H0 + 2.6), (5.9, -4.2, H0 + 3.6), 1.15, "carapace", "ivoire", "ivoire", ouverture=0.9)
    pince(m, "D", -1, (3.6, -2.3, H0 + 0.1), (5.2, -3.6, H0 + 2.4), (6.0, -4.5, H0 + 3.4), 1.0, "carapace", "ivoire", "ivoire", ouverture=0.5, abimee=True)
    # pattes : trois paires articulées + une quatrième portée par les joints de la troisième
    for cote, s in (("G", 1), ("D", -1)):
        for i, y in enumerate(ys, start=1):
            hanche = V((s * 4.1, y, H0 - 0.3))
            genou = V((s * (7.0 + 0.2 * i), y - 0.1 * i + 0.3, H0 + 1.5))
            sol = V((s * (9.0 + 0.3 * i), y - 0.4 * i + 1.0, 0.1))
            r = 0.55
            with m.art(f"P{i}Cuisse{cote}"):
                m.boule("pattes", hanche, r * 1.05, u=8, v=5)
                m.tube("pattes", [hanche, (hanche + genou) / 2 + V((0, 0, 0.35)), genou], [r, r * 0.95, r * 0.8], cotes=6, debut="rien", fin="rond")
                if i == 3:
                    h4, g4 = hanche + V((0, 1.7, 0)), genou + V((s * -0.2, 2.0, 0.0))
                    m.boule("pattes", h4, r, u=7, v=4)
                    m.tube("pattes", [h4, (h4 + g4) / 2 + V((0, 0, 0.3)), g4], [r * 0.95, r * 0.9, r * 0.75], cotes=6, debut="rien", fin="rond")
            with m.art(f"P{i}Tarse{cote}"):
                m.boule("pattes", genou, r * 0.85, u=8, v=5)
                m.tube("pattes", [genou, (genou + sol) / 2 + V((s * 0.5, 0, 0.1)), sol], [r * 0.8, r * 0.55, 0.0], cotes=6, debut="rien", fin="pointe")
                if i == 3:
                    g4 = genou + V((s * -0.2, 2.0, 0.0))
                    s4 = sol + V((s * 0.1, 2.0, 0.0))
                    m.boule("pattes", g4, r * 0.8, u=7, v=4)
                    m.tube("pattes", [g4, (g4 + s4) / 2 + V((s * 0.5, 0, 0.1)), s4], [r * 0.75, r * 0.5, 0.0], cotes=6, debut="rien", fin="pointe")
                if i == 2 and cote == "G":
                    m.cone("ivoire", genou + V((0.3, 0, 0.5)), genou + V((0.5, 0, 1.0)), 0.18, cotes=4)
    return None


# --------------------------------------------------------------------------- crabe de roche (camp de départ des rives)


def pince_geode(m, cote, s, ep, co, pa, r, ouverture):
    """Grosse pince à facettes : bras épais, paume en bloc, deux doigts d'ivoire en C bordés de grandes dents."""
    ep, co, pa = V((s * ep[0], ep[1], ep[2])), V((s * co[0], co[1], co[2])), V((s * pa[0], pa[1], pa[2]))
    with m.art("PinceBras" + cote):
        m.tube("carapace", [ep + V((-s * 0.5, 0.4, -0.2)), ep, (ep + co) / 2 + V((0, 0, 0.15)), co], [r * 0.6, r * 0.66, r * 0.62, r * 0.55], cotes=5, debut="rond", fin="rond", plat=True)
    axe = (pa - co).normalized()
    lat = V((0, 0, 1)).cross(axe).normalized()
    interieur = lat if lat.x * s < 0 else -lat
    with m.art("PinceMain" + cote):
        m.ell("carapace", co + axe * r * 1.0, (r * 1.5, r * 1.08, r * 1.0), axe=axe, haut=(0, 0, 1), u=8, v=5, plat=True)
        for k in range(2):                                         # bandes d'or sur le dos de la paume
            m.ell("plaque", co + axe * r * (0.55 + 0.8 * k) + V((0, 0, r * (0.8 - 0.1 * k))), (r * 0.5, r * 0.62, r * 0.2), axe=axe, u=6, v=4, plat=True)
        base = co + axe * r * 1.9
        f0 = base - interieur * r * 0.5
        f1 = f0 + axe * r * 1.0 + interieur * r * 0.05
        f2 = f0 + axe * r * 2.0 + interieur * r * 0.5
        m.tube("ivoire", [f0 - axe * r * 0.5, f0, f1, f2], [(r * 0.62, r * 0.55), (r * 0.58, r * 0.5), (r * 0.48, r * 0.4), (0, 0)], cotes=5, debut="rien", fin="pointe", plat=True)
        g0 = base + interieur * r * 0.5
        g1 = g0 + axe * r * 1.0 + interieur * r * (0.1 + ouverture * 0.4)
        g2 = g0 + axe * r * 1.9 + interieur * r * ouverture
        m.tube("ivoire", [g0 - axe * r * 0.5, g0, g1, g2], [(r * 0.62, r * 0.55), (r * 0.58, r * 0.5), (r * 0.48, r * 0.4), (0, 0)], cotes=5, debut="rien", fin="pointe", plat=True)
        for k in range(3):                                         # grandes dents sur le tranchant intérieur des deux doigts
            f = (k + 0.9) / 3.6
            q = f0 + (f2 - f0) * f + interieur * r * 0.3
            m.cone("ivoire", q, q + interieur * r * 0.55 + axe * r * 0.1, r * 0.17, cotes=3, debut="plat", plat=True)
            q = g0 + (g2 - g0) * f - interieur * r * 0.3
            m.cone("ivoire", q, q - interieur * r * 0.5 + axe * r * 0.1, r * 0.15, cotes=3, debut="plat", plat=True)


def crabe_de_roche(m, region):
    """Crabe-géode : carapace carmin à facettes, dos plaqué d'or d'où jaillit une grappe de cristaux teal lumineux, énormes pinces d'ivoire
    dentées, visage furieux (arcades obliques, grands yeux, large gueule à crocs), pattes qui s'éclaircissent de la hanche à la pointe."""
    m.couleur("carapace", (196, 58, 50), "SmoothPlastic")      # carmin franc (couleur 1)
    m.couleur("dos", (138, 34, 52), "SmoothPlastic")           # carmin sombre : le dessus du dôme
    m.couleur("plaque", (240, 186, 92), "SmoothPlastic")       # or sable (couleur 2)
    m.couleur("pattes", (214, 104, 56), "SmoothPlastic")       # orange : haut de la patte
    m.couleur("pied", (244, 222, 170), "SmoothPlastic")        # crème : bout de la patte (dégradé sombre vers clair)
    m.couleur("ventre", (244, 214, 160), "SmoothPlastic")
    m.couleur("ivoire", (250, 240, 214), "SmoothPlastic")
    m.couleur("oeil", (255, 236, 120), "Neon")
    m.couleur("sombre", (70, 40, 46), "SmoothPlastic")
    m.couleur("bouche", (150, 36, 56), "SmoothPlastic")
    m.couleur("cristal", (70, 226, 196), "Neon")               # accent teal : la grappe de cristaux
    H0 = 1.3
    cy = 0.3

    def bord(y):
        return 2.7 * math.sqrt(max(0.12, 1 - ((y - cy) / 2.25) ** 2))
    ys = (-1.1, 0.05, 1.15)
    m.pivot("Racine", (0, 0, 0))
    m.pivot("Corps", (0, cy, H0))
    m.pivot("Tete", (0, -2.2, H0 + 0.3))
    m.pivot2("PinceBras", (2.1, -1.4, H0 + 0.3))
    m.pivot2("PinceMain", (3.5, -2.3, H0 + 0.8))
    for i, y in enumerate(ys, start=1):
        hx = bord(y) * 0.75
        m.pivot2(f"P{i}Cuisse", (hx, y, H0 - 0.1))
        m.pivot2(f"P{i}Tarse", (hx + 1.3, y - 0.25 + 0.2 * i, H0 + 0.75))
    with m.art("Corps"):
        with m.tons(("dos", "carapace", "ventre"), seuils=(0.55, -0.1)):                            # dos sombre, flanc carmin, bas clair
            m.ell("carapace", (0, cy, H0 + 0.25), (2.7, 2.25, 1.25), u=9, v=5, plat=True)           # dôme à facettes
            m.ell("carapace", (0, cy - 1.5, H0 + 0.3), (1.8, 1.0, 1.0), u=8, v=5, plat=True)       # front massif
        m.ell("ventre", (0, cy, H0 - 0.5), (2.3, 1.9, 0.5), u=8, v=4, plat=True)
        for k in range(3):                                                                         # plaques d'or empilées sur le dos, comme une armure
            y = cy + 0.1 + k * 0.85
            w = 1.9 - k * 0.3
            m.ell("plaque", (0, y, H0 + 1.3 - k * 0.16), (w, 0.62, 0.34), rot=(0.18 * (k - 0.5), 0, 0), u=8, v=4, plat=True)
        for s in (1, -1):                                                                          # épines d'or sur les flancs
            for (y, h) in ((-1.2, 0.7), (-0.35, 0.85), (0.5, 0.75), (1.3, 0.55)):
                x = bord(y) * 0.92
                m.cone("plaque", (s * x, y, H0 + 0.15), (s * (x + 0.45), y - 0.12, H0 + 0.15 + h), 0.26, cotes=4, plat=True)
        # grappe de cristaux teal sortant du dos : un grand, quatre moyens
        for (x, y, h, tilt) in ((0.0, 1.5, 2.2, 0.0), (-0.6, 1.0, 1.5, -0.35), (0.65, 1.1, 1.6, 0.35), (-0.3, 2.0, 1.2, -0.2), (0.4, 2.0, 1.1, 0.25)):
            m.cristal("cristal", (x, y, H0 + 1.25), (tilt, -0.1, 1), h, 0.32, cotes=5)
    with m.art("Tete"):
        f = V((0, -2.3, H0 + 0.2))
        m.ell("bouche", f + V((0, -0.05, -0.35)), (1.25, 0.45, 0.5), u=8, v=4, plat=True)           # large gueule
        for k in range(7):                                                                         # crocs d'ivoire, haut et bas
            x = (k - 3) * 0.33
            m.cone("ivoire", f + V((x, -0.4, -0.1)), f + V((x * 0.95, -0.5, -0.62)), 0.12, cotes=3, debut="plat", plat=True)
            if k % 2 == 0:
                m.cone("ivoire", f + V((x, -0.4, -0.75)), f + V((x, -0.5, -0.3)), 0.1, cotes=3, debut="plat", plat=True)
        for s in (1, -1):
            m.tube("carapace", [f + V((s * 0.6, 0.6, 0.0)), f + V((s * 0.85, 0.1, 0.45)), f + V((s * 0.95, -0.1, 0.75))], [0.34, 0.3, 0.3], cotes=5, debut="rond", fin="rond", plat=True)   # pédoncule épais
            m.ell("oeil", f + V((s * 0.98, -0.3, 0.9)), (0.4, 0.34, 0.42), axe=(s * 0.2, -1, 0), u=7, v=5, plat=True)
            m.ell("sombre", f + V((s * 0.98, -0.62, 0.92)), (0.09, 0.08, 0.3), axe=(0, -1, 0), u=5, v=4)
            m.tube("carapace", [f + V((s * 0.35, -0.1, 1.0)), f + V((s * 1.0, -0.35, 1.35)), f + V((s * 1.55, -0.3, 1.2))], [(0.22, 0.14), (0.2, 0.12), (0.12, 0.08)], cotes=4, debut="rond", fin="pointe", plat=True)   # arcade oblique : furieux
    pince_geode(m, "G", 1, (2.1, -1.4, H0 + 0.3), (3.5, -2.3, H0 + 0.8), (3.9, -3.3, H0 + 1.55), 1.15, 0.6)
    pince_geode(m, "D", -1, (2.1, -1.4, H0 + 0.3), (3.4, -2.2, H0 + 0.65), (3.7, -3.1, H0 + 1.25), 0.92, 0.35)
    for cote, s in (("G", 1), ("D", -1)):
        for i, y in enumerate(ys, start=1):
            hx = bord(y) * 0.75
            hanche = V((s * (hx - 0.4), y, H0 - 0.1))
            genou = V((s * (hx + 1.3), y - 0.25 + 0.2 * i, H0 + 0.75))
            sol = V((s * (hx + 2.3 + 0.1 * i), y - 0.6 + 0.55 * i, 0.06))
            with m.art(f"P{i}Cuisse{cote}"):
                m.tube("pattes", [hanche, (hanche + genou) / 2 + V((0, 0, 0.3)), genou], [0.5, 0.42, 0.36], cotes=5, debut="rien", fin="rond", plat=True)
                m.cone("pattes", genou + V((0, 0, 0.1)), genou + V((s * 0.15, -0.05, 0.75)), 0.2, cotes=4, plat=True)       # pointe de genou
                if i == 3:
                    h4, g4 = hanche + V((0, 0.95, 0)), genou + V((s * -0.05, 1.05, -0.05))
                    m.tube("pattes", [h4, (h4 + g4) / 2 + V((0, 0, 0.25)), g4], [0.44, 0.38, 0.32], cotes=5, debut="rien", fin="rond", plat=True)
            with m.art(f"P{i}Tarse{cote}"):
                m.tube("pied", [genou, (genou + sol) / 2 + V((s * 0.3, 0, 0.0)), sol], [0.36, 0.3, 0.0], cotes=5, debut="rien", fin="pointe", plat=True)
                if i == 3:
                    g4 = genou + V((s * -0.05, 1.05, -0.05))
                    s4 = sol + V((s * -0.1, 1.05, 0))
                    m.tube("pied", [g4, (g4 + s4) / 2 + V((s * 0.3, 0, 0.0)), s4], [0.32, 0.26, 0.0], cotes=5, debut="rien", fin="pointe", plat=True)
    return None
