"""Contremaître de Fer (docs/monstres/boss/contremaitre_de_fer.md) : une chaudière de mine qui commande encore. Son bras droit EST un
marteau-pilon à vapeur ; casque à lampe, moustache de tôle, manomètre dans le rouge, deux cheminées inégales dans le dos.

Pas de capture : la fiche du boss fait foi. Niveau des 38 modèles de référence (environ 3 000 triangles). Le pilon pend le long du corps :
le geste partagé `coup_poing` l'envoie droit devant."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "contremaitre_pilon", "Massif", 12.5, 3200, "boss"
MATIERES = {
    "acier": {"hex": "#6C7384", "matiere": "metal", "force": .65},
    "sombre": {"hex": "#383B45", "matiere": "metal", "force": .7},
    "rouille": {"hex": "#9A5F36", "matiere": "metal"},
    "laiton": {"hex": "#D8A24C", "matiere": "metal"},
    "pale": {"hex": "#C6CBD4", "matiere": "metal", "force": .7},
    "cadran": {"hex": "#F1E6C8", "matiere": "os", "force": .4},
    "rouge": {"hex": "#C23A2A", "matiere": "metal", "force": .4},
    "lueur": {"hex": "#FF9628", "matiere": "lueur"},
    "lueur_lampe": {"hex": "#FFE39A", "matiere": "lueur"},
}
VUE = (28, 7)
CENTRE = (0, 0)
R2 = math.sqrt(2)


def taille(m, role, c, bas, haut, h, axe=(0, 0, 1), avant=(0, -1, 0), e=.14):
    """Bloc à quatre pans chanfreiné, effilé : `bas` et `haut` = (largeur, profondeur), h = hauteur le long de `axe`. 28 triangles."""
    c, a = V(c), V(axe).normalized()
    x = a.cross(V(avant)).normalized()
    S = []
    for t, r in ((-.5, e), (-.5 + e / h, 0), (.5 - e / h, 0), (.5, e)):
        w, p = (bas[i] + (haut[i] - bas[i]) * (t + .5) for i in (0, 1))
        S.append((c + a * h * t, (w / 2 - r) * R2, (p / 2 - r) * R2))
    L(m, S, role, n=4, phase=.5, debut="plat", fin="plat", cote=x, haut=avant)


def rivet(m, role, p, r=.13):
    m.bloc(role, p, (r, r, r), n=4, k=1)


def fissure(m, pts, r=.11, vers=(0, 1, 0)):
    """Trait de braise posé sur la tôle, projeté le long de `vers`."""
    d, suite = V(vers).normalized(), []
    for p in pts:
        t = sur_peau(m, V(p) - d * 8, d)
        if t:
            suite.append(t[0] - d * r * .3)
    if len(suite) > 1:
        tube(m, "lueur", suite, [r * .5] + [r] * (len(suite) - 2) + [r * .3], n=4)


def cheminee(m, base, bout, r):
    b, t = V(base), V(bout)
    p = lambda k: b.lerp(t, k)
    a = (t - b).normalized()
    L(m, [(p(0), r * 1.15, r * 1.15), (p(.12), r * 1.15, r * 1.15)], "laiton", n=8, debut="plat", fin="plat")
    L(m, [(p(.1), r * .92, r * .92), (p(.84), r * .8, r * .8)], "sombre", n=8, debut="rien", fin="rien")
    L(m, [(p(.5), r * .98, r * .98), (p(.57), r * .97, r * .97)], "rouille", n=8, debut="plat", fin="plat")
    L(m, [(p(.8), r * .85, r * .85), (p(.92), r * 1.25, r * 1.25), (p(1), r * 1.15, r * 1.15)], "laiton", n=8, debut="plat", fin="plat")
    m.bloc("lueur", p(1) + a * .02, (r * .85, r * .85, .16), n=8, k=1, axe=a)


def modele(m):
    for n, p in (("Racine", (0, 0, 0)), ("Bassin", (0, 0, 3.7)), ("Poitrine", (0, 0, 4.6)), ("Tete", (0, -1.2, 8.5)),
                 ("EpauleG", (3.0, 0, 7.8)), ("CoudeG", (4.15, 0, 5.75)), ("PoingG", (4.45, -.55, 3.7)),
                 ("EpauleD", (-3.2, 0, 7.9)), ("CoudeD", (-4.7, 0, 6.3)), ("PoingD", (-5.25, -.45, 3.75))):
        m.pivot(n, p)
    for n, p in (("Hanche", (1.3, 0, 3.6)), ("Genou", (1.6, -.05, 2.1)), ("Pied", (1.65, .1, .8))):
        m.pivot2(n, p)

    # ------------------------------------------------------------------ torse : une chaudière cerclée
    with m.art("Poitrine"):
        L(m, [((0, 0, 4.4), 1.6, 1.3), ((0, -.1, 5.2), 2.35, 1.95), ((0, -.1, 6.7), 2.75, 2.2), ((0, .05, 8.1), 2.7, 1.95), ((0, .15, 8.95), 1.7, 1.25)],
          "acier", n=10, phase=.5, debut="plat", fin="plat")
        for z, a, b in ((5.35, 2.5, 2.1), (7.75, 2.86, 2.16)):                       # cerclages
            L(m, [((0, -.08, z - .17), a, b), ((0, -.08, z + .17), a, b)], "rouille", n=10, phase=.5, debut="plat", fin="plat")
        # col d'acier, où s'enfonce la tête
        L(m, [((0, -.25, 8.6), 2.1, 1.6), ((0, -.35, 9.15), 1.75, 1.4)], "sombre", n=8, phase=.5, debut="plat", fin="plat")
        # manomètre : cerclage de laiton, cadran clair, aiguille dans le rouge
        g, d = V((0, -2.2, 6.5)), V((0, -1, 0))
        rond = lambda r, y, n=12, a0=0.0, a1=math.tau, k0=0: [g + V((r * math.sin(a0 + (a1 - a0) * i / n), y, r * math.cos(a0 + (a1 - a0) * i / n))) for i in range(n + k0)]
        m.plaque("laiton", rond(1.22, -.1), .55, normale=d)
        m.plaque("cadran", rond(.95, -.42), .1, normale=d)
        m.plaque("rouge", [g + V((0, -.49, 0))] + rond(.86, -.49, 3, -1.9, -.75, 1), .07, normale=d)
        for a in (-.35, .35, 1.05, 1.75):
            o, t = V((-math.sin(a), 0, math.cos(a))), V((math.cos(a), 0, math.sin(a))) * .05
            m.plaque("sombre", [g + V((0, -.49, 0)) + q for q in (o * .6 - t, o * .6 + t, o * .84 + t, o * .84 - t)], .06, normale=d)
        n = V((-math.sin(1.15), 0, math.cos(1.15)))                                    # vers sa droite, donc dans la zone rouge
        c = n.cross(d) * .11
        m.plaque("sombre", [g + V((0, -.58, 0)) + q for q in (n * .82, c - n * .2, -c - n * .2)], .1, normale=d)
        rivet(m, "laiton", g + V((0, -.62, 0)), .2)
        with m.miroir():
            fissure(m, [(1.1, 0, 7.1), (1.65, 0, 7.35), (1.5, 0, 6.9), (2.3, 0, 7.1)], .12)
            fissure(m, [(1.05, 0, 5.95), (1.5, 0, 5.65), (1.75, 0, 5.95), (2.15, 0, 5.75)], .11)
            for x, y in ((.8, -2.1), (1.75, -1.75)):
                rivet(m, "laiton", (x, y - .1, 7.75), .15)
            tube(m, "laiton", [(1.55, 1.5, 5.3), (2.5, 1.7, 5.9), (2.2, 1.9, 7.6), (1.3, 1.9, 8.3)], .19, n=5)     # tuyau de vapeur
        # réservoir du dos et cheminées inégales
        taille(m, "sombre", (0, 1.95, 7.2), (2.7, 1.3), (3.0, 1.5), 2.9, e=.25)
        taille(m, "rouille", (0, 2.62, 7.1), (1.5, .3), (1.5, .3), 1.5, e=.1)
        for k in (-1, 0, 1):
            m.plaque("lueur", [(-.5, 2.8, 7.02 + k * .42), (.5, 2.8, 7.02 + k * .42), (.5, 2.8, 7.2 + k * .42), (-.5, 2.8, 7.2 + k * .42)], .08, normale=(0, 1, 0))
        cheminee(m, (1.0, 1.85, 8.5), (1.75, 2.35, 12.5), .72)
        cheminee(m, (-1.15, 1.85, 8.5), (-2.75, 2.3, 11.5), .62)

    # ------------------------------------------------------------------ tête : casque de mineur, moustache de tôle, mâchoire serrée
    with m.art("Tete"):
        taille(m, "sombre", (0, -1.75, 8.95), (2.0, 1.7), (2.3, 1.9), 1.9, e=.2)
        with m.miroir():
            m.plaque("lueur_lampe", [(.16, -2.78, 9.12), (.5, -2.78, 8.98), (.98, -2.72, 9.2), (1.02, -2.7, 9.5), (.24, -2.78, 9.24)], .14, normale=(0, -1, 0))
            taille(m, "acier", (.62, -2.75, 9.62), (.62, .62), (.62, .5), 1.35, axe=(1, .08, .42), e=.1)                 # sourcil froncé
            taille(m, "acier", (1.12, -2.1, 8.55), (.5, 1.2), (.6, 1.3), 1.1, axe=(.12, 0, 1), e=.12)                  # joue
            # moustache : large au milieu, bouts relevés en crocs
            L(m, [((.02, -2.98, 8.72), .34, .3), ((.62, -3.02, 8.6), .44, .3), ((1.35, -2.8, 8.5), .36, .24), ((1.95, -2.5, 8.78), .22, .16), ((2.2, -2.35, 9.35), 0, 0)],
              "pale", n=6, debut="plat", fin="pointe", cote=(0, 1, 0))
        taille(m, "rouille", (0, -2.95, 9.05), (.62, .7), (.4, .4), .8, axe=(0, .22, 1), e=.1)                          # nez
        # mâchoire en avant, dents serrées sur la braise
        taille(m, "acier", (0, -2.2, 7.78), (1.75, 1.35), (2.25, 1.6), .75, e=.16)
        m.plaque("lueur", [(-.85, -2.92, 8.08), (.85, -2.92, 8.08), (.85, -2.92, 8.42), (-.85, -2.92, 8.42)], .12, normale=(0, -1, 0))
        for k in range(4):
            taille(m, "pale", ((k - 1.5) * .44, -3.0, 8.2), (.34, .24), (.28, .2), .42, e=.05)
        # casque : calotte, bord large, arête, lampe
        revolution(m, ["sombre", "laiton", "laiton", "laiton", "rouille", "rouille", "rouille"],
                   [(0, 0), (1.72, -.06), (1.98, .02), (1.94, .18), (1.36, .3), (1.24, .85), (.72, 1.32), (0, 1.46)], n=10, axe=(0, .1, 1), centre=(0, -1.75, 9.88))
        taille(m, "laiton", (0, -1.55, 10.95), (.42, 2.4), (.3, 1.3), .75, axe=(0, .1, 1), e=.1)
        L(m, [((0, -2.7, 10.55), .5, .5), ((0, -3.35, 10.5), .62, .62)], "sombre", n=8, debut="plat", fin="plat", cote=(1, 0, 0))
        m.bloc("lueur_lampe", (0, -3.36, 10.5), (.48, .2, .48), n=8, k=2, axe=(0, 1, 0))

    # ------------------------------------------------------------------ bassin : ceinture d'outils et tablier de tôle
    with m.art("Bassin"):
        L(m, [((0, 0, 3.0), 1.3, 1.0), ((0, 0, 3.9), 1.75, 1.35), ((0, 0, 4.5), 1.6, 1.25)], "sombre", n=8, phase=.5, debut="plat", fin="plat")
        L(m, [((0, 0, 3.95), 1.95, 1.55), ((0, 0, 4.4), 1.95, 1.55)], "rouille", n=8, phase=.5, debut="plat", fin="plat")
        taille(m, "laiton", (0, -1.52, 4.18), (1.15, .4), (1.15, .4), .78, e=.1)
        taille(m, "acier", (0, -1.42, 3.05), (1.15, .3), (1.7, .4), 1.7, axe=(0, -.1, 1), e=.1)
        for x in (-.55, .55):
            rivet(m, "laiton", (x, -1.62, 3.5), .13)
        with m.miroir():
            taille(m, "acier", (1.55, -.55, 3.3), (1.0, 1.3), (.95, 1.3), 1.25, axe=(-.22, .1, 1), avant=(.6, -1, 0), e=.12)

    # ------------------------------------------------------------------ bras gauche : poing de contremaître
    with m.art("EpauleG"):
        L(m, [((3.0, 0, 7.8), .85, .85), ((4.1, 0, 5.85), .7, .7)], "sombre", n=6, debut="plat", fin="plat")
        L(m, [((2.75, 0, 8.55), .9, 1.15), ((3.45, 0, 8.45), 1.35, 1.5), ((4.3, 0, 7.5), 1.0, 1.35)], "acier", n=8, debut="plat", fin="plat", cote=(0, 1, 0))
        L(m, [((4.05, 0, 7.55), 1.2, 1.5), ((4.4, 0, 7.05), 1.08, 1.42)], "rouille", n=8, debut="plat", fin="plat", cote=(0, 1, 0))
        for y in (-.8, 0, .8):
            rivet(m, "laiton", (4.02 - abs(y) * .15, y, 8.5 - abs(y) * .1), .17)
    with m.art("CoudeG"):
        L(m, [((4.12, .05, 5.95), .75, .75), ((4.3, -.25, 4.9), 1.1, 1.1), ((4.45, -.5, 3.85), .95, .95)], "acier", n=8, debut="plat", fin="plat")
        L(m, [((4.4, -.42, 4.25), 1.18, 1.18), ((4.46, -.52, 3.8), 1.12, 1.12)], "rouille", n=8, debut="plat", fin="plat")
    with m.art("PoingG"):
        taille(m, "sombre", (4.5, -.55, 3.0), (1.6, 1.5), (1.7, 1.6), 1.5, e=.18)
        for k in range(3):
            taille(m, "acier", (4.5 + (k - 1) * .6, -1.3, 2.75), (.54, .62), (.54, .72), 1.15, e=.12)
        taille(m, "acier", (3.6, -.95, 2.95), (.5, .85), (.5, 1.0), .85, axe=(.2, 0, 1), e=.12)

    # ------------------------------------------------------------------ bras droit : le marteau-pilon
    A, B = V((-4.7, 0, 6.3)), V((-5.25, -.45, 3.75))
    a = (B - A).normalized()
    with m.art("EpauleD"):
        L(m, [((-3.0, 0, 8.0), .95, .95), (A, .8, .8)], "sombre", n=6, debut="plat", fin="plat")
        taille(m, "acier", (-3.85, 0, 8.35), (2.3, 2.9), (1.8, 2.3), 1.7, axe=(-.35, 0, 1), e=.25)
        # roue dentée, sur le devant de l'épaule
        c, u = V((-3.95, -1.62, 8.2)), V((-.15, -1, 0)).normalized()
        L(m, [(c - u * .25, .95, .95), (c + u * .22, .95, .95)], "laiton", n=10, debut="plat", fin="plat", cote=(1, 0, 0))
        for k in range(8):
            t = k * math.tau / 8
            o = V((math.sin(t), 0, math.cos(t)))
            taille(m, "laiton", c + o * 1.02, (.4, .4), (.28, .34), .46, axe=o, avant=u, e=.06)
        L(m, [(c + u * .2, .48, .48), (c + u * .42, .36, .36)], "sombre", n=6, debut="plat", fin="plat", cote=(1, 0, 0))
    with m.art("CoudeD"):
        L(m, [(A - a * .25, .95, .95), (A + a * .35, 1.32, 1.32), (A + a * 2.05, 1.32, 1.32), (A + a * 2.4, 1.0, 1.0)], "acier", n=10, debut="plat", fin="plat")
        for k in (.35, 1.75):
            L(m, [(A + a * k, 1.45, 1.45), (A + a * (k + .35), 1.45, 1.45)], "rouille" if k > 1 else "laiton", n=10, debut="plat", fin="plat")
        q = A + a * 1.25                                                                 # fenêtre de foyer du cylindre
        m.plaque("lueur", [q + V((x, -1.36, 0)) + a * z for x, z in ((-.5, -.3), (.5, -.3), (.5, .3), (-.5, .3))], .16, normale=(0, -1, 0))
        for x in (-.25, .25):
            tube(m, "sombre", [q + V((x, -1.46, 0)) - a * .4, q + V((x, -1.46, 0)) + a * .4], .08, n=4, debut="rien", fin="rien")
    with m.art("PoingD"):
        L(m, [(B - a * .6, .55, .55), (B + a * .7, .55, .55)], "pale", n=8, debut="plat", fin="plat")                # tige du piston
        T = B + a * 1.75
        taille(m, "sombre", T - a * .85, (2.4, 2.4), (1.6, 1.6), .8, axe=-a, e=.12)
        boite(m, "sombre", T, (3.4, 3.4, 1.3), haut=-a, biseau=.12)
        L(m, [(T + a * .55, 1.62 * R2, 1.62 * R2), (T + a * .82, 1.62 * R2, 1.62 * R2)], "lueur", n=4, phase=.5, debut="plat", fin="plat")
        boite(m, "acier", T + a * 1.2, (3.9, 3.9, .95), haut=-a, biseau=.14)
        for s in (-1, 1):
            taille(m, "laiton", T + V((s * 1.05, -1.72, 0)), (.5, .2), (.5, .2), 1.0, axe=-a, e=.06)

    # ------------------------------------------------------------------ jambes courtes, bottes à coque
    with m.miroir():
        with m.art("HancheG"):
            L(m, [((1.3, 0, 3.6), .85, .9), ((1.6, -.05, 2.05), .72, .78)], "sombre", n=6, debut="plat", fin="plat")
            taille(m, "rouille", (1.72, -.6, 2.95), (1.15, .5), (1.3, .6), 1.1, axe=(-.15, .12, 1), e=.12)
        with m.art("GenouG"):
            L(m, [((1.6, -.05, 2.3), .78, .85), ((1.65, .05, 1.5), 1.05, 1.1), ((1.65, .1, .65), .95, 1.0)], "acier", n=8, debut="plat", fin="plat")
            taille(m, "laiton", (1.63, -.95, 2.05), (.75, .4), (.95, .5), .9, axe=(0, -.12, 1), e=.12)
        with m.art("PiedG"):
            taille(m, "sombre", (1.75, -.1, .42), (2.1, 2.5), (1.75, 2.1), .84, e=.14)
            taille(m, "rouille", (1.75, -1.35, .4), (2.0, 1.0), (1.6, .75), .8, axe=(0, .15, 1), e=.16)


THEME = "feu"
COULEURS_EFFET = ((255, 150, 40), (176, 180, 188))
JEU = {"m1": "coup_poing", "allure": "lourd", "cone": {"variante": "onde", "effet": "repousse"}, "charge": {"variante": "ruee", "effet": "repousse"}}
