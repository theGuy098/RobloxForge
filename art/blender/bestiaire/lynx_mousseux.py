"""Lynx mousseux (fiche 72) : lynx court et haut sur pattes, croupe plus haute que l'épaule, grosses pattes, queue courte,
favoris et oreilles à crosse de fougère ; manteau de mousse étagé, petits champignons, spirales de pollen sur les flancs."""
import math
import os
import sys

from mathutils import Vector as V

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "monstres_v2"))
from anatomie_b import meche  # noqa: E402
from sculpture_b import courbe, hasard  # noqa: E402

ID = "lynx_mousseux"
MORPHOTYPE = "Quadrupede"
HAUTEUR = 5.0
TRIANGLES = 4200
RANG = "commun"
ARTICULATIONS_EN_PLUS = {"OreilleG": "Tete", "OreilleD": "Tete"}
MATIERES = {
    "pelage": {"hex": "#8A6A45", "matiere": "poil"},
    "clair": {"hex": "#C9A87A", "matiere": "poil"},
    "creme": {"hex": "#F2EBD8", "matiere": "poil"},
    "tache": {"hex": "#6A4F33", "matiere": "poil"},
    "mousse": {"hex": "#4F7A34", "matiere": "mousse"},
    "pousse": {"hex": "#9CC25A", "matiere": "mousse"},
    "ivoire": {"hex": "#F2EBD8", "matiere": "os"},
    "sombre": {"hex": "#2E2318", "matiere": "cuir"},
    "brindille": {"hex": "#6A4F33", "matiere": "ecorce"},
    "bouche": {"hex": "#7A3F35", "matiere": "peau"},
    "oeil": {"hex": "#FFC93C", "matiere": "lueur"},
    "pollen": {"hex": "#FFC93C", "matiere": "lueur"},
}


def L(m, pts, peintre, **k):
    k.setdefault("n", 8)
    k.setdefault("bruit", 0.035)
    m.loft(pts, peintre, **k)


def robe(f):
    """Dos brun, flancs fauves, ventre crème, quelques taches."""
    if f.h < -0.72:
        return "creme"
    if f.h > 0.6:
        return "pelage"
    if hasard(round(abs(f.p.x), 1), round(f.p.y, 1), round(f.p.z, 1)) > 0.72:
        return "tache"
    return "clair"


def patte_de_lynx(m, c, l, haut):
    """Large patte ronde à quatre doigts, griffes en épines."""
    x, y = c
    L(m, [((x, y + 0.34, 0.24), l * 0.62, 0.2, 0.22), ((x, y + 0.08, 0.3), l * 0.95, 0.3, 0.28), ((x, y - 0.2, 0.25), l, 0.23, 0.23)], "clair", n=6, exposant=0.85, fin="plat")
    for i in range(4):
        t = (i - 1.5) / 1.5
        px, py = x + t * l * 0.7, y - 0.34 + 0.11 * t * t
        L(m, [((px - t * l * 0.12, py + 0.16, 0.2), l * 0.24, 0.17, 0.18), ((px, py - 0.1, 0.18), l * 0.25, 0.16, 0.16)], "creme" if haut else "clair", n=4, debut="rien", fin="plat", bruit=0)
        m.griffe("ivoire", (px, py - 0.14, 0.17), (t * 0.25, -1, 0.05), 0.25, 0.064, n=3, chute=0.6)


def modele(m):
    for n, p in (("Racine", (0, 0, 0)), ("Bassin", (0, 1.05, 2.35)), ("Colonne", (0, 0.45, 2.3)), ("Poitrine", (0, -0.15, 2.3)),
                 ("Cou", (0, -0.85, 2.6)), ("Tete", (0, -1.3, 3.05)), ("Machoire", (0, -1.55, 2.85)), ("Queue1", (0, 1.8, 2.65)), ("Queue2", (0, 2.2, 2.9))):
        m.pivot(n, p)

    # ---------------- tronc : poitrail profond, taille remontée, croupe haute
    with m.art("Poitrine"):
        L(m, courbe([((0, -1.2, 2.35), .45, .55), ((0, -0.8, 2.22), .86, .82, .9), ((0, -0.2, 2.18), .9, .76, .86), ((0, 0.12, 2.22), .8, .68, .72)], k=1), robe, n=8, decale=True)
    with m.art("Colonne"):
        L(m, [((0, -0.15, 2.24), .76, .66, .72), ((0, 0.4, 2.3), .7, .62, .6), ((0, 0.95, 2.4), .74, .66, .66)], robe, n=8, decale=True)
    with m.art("Bassin"):
        L(m, courbe([((0, 0.7, 2.4), .72, .66), ((0, 1.2, 2.48), .84, .74, .78), ((0, 1.7, 2.5), .68, .6), ((0, 2.0, 2.52), .3, .3)], k=1), robe, n=8, decale=True)
    # jabot crème du poitrail
    with m.art("Poitrine"):
        for r, (z, n_, lg) in enumerate(((2.5, 4, .7), (1.98, 3, .62))):
            for i in range(n_):
                x = (i - (n_ - 1) / 2) * 0.33
                meche(m, "creme" if (i + r) % 2 == 0 or r else "clair", (x, -1.1 - 0.07 * r + abs(x) * .25, z - abs(x) * .1), (x * .45, -.25, -1), lg - abs(x) * .2, .21, .1, leve=.05, cote=(1, 0, 0), n=3)

    # ---------------- cou
    with m.art("Cou"):
        L(m, [((0, -0.65, 2.35), .66, .68), ((0, -1.05, 2.75), .56, .56), ((0, -1.4, 3.1), .52, .5)], robe, n=8)

    # ---------------- tête ronde et large, museau très court
    with m.art("Tete"):
        L(m, courbe([((0, -0.9, 3.27), .4, .42), ((0, -1.3, 3.34), .8, .7, .56), ((0, -1.72, 3.34), .84, .66, .5),
                     ((0, -2.0, 3.28), .66, .48, .38), ((0, -2.14, 3.2), .42, .3, .26)], k=1),
          lambda f: "pelage" if f.h > 0.72 else ("creme" if f.h < -0.5 else "clair"), n=8, bruit=0.02, fin="plat")
        # chanfrein, puis les deux coussinets blancs des moustaches
        L(m, [((0, -1.95, 3.5), .2, .16), ((0, -2.28, 3.24), .15, .12), ((0, -2.4, 3.13), .13, .09)], "clair", n=6, bruit=0)
        L(m, [((0, -2.32, 3.13), .17, .1, .07), ((0, -2.46, 3.12), .1, .06, .05)], "sombre", n=6, bruit=0)
        with m.miroir():
            L(m, [((.2, -1.95, 3.02), .26, .24), ((.21, -2.22, 2.97), .25, .2), ((.18, -2.38, 2.97), .15, .12)], "creme", n=6, bruit=0)
            # moustaches en brindilles : rameaux bruns, fourchus, à petite pousse
            for i, (a, b) in enumerate((((.34, -2.3, 3.03), (1.22, -2.3, 3.2)), ((.36, -2.28, 2.95), (1.28, -2.18, 2.86)), ((.3, -2.3, 2.9), (1.0, -2.28, 2.56)))):
                a, b = V(a), V(b)
                c = a.lerp(b, .55) + V((0, -.06, .08 if i != 2 else -.02))
                m.corne("brindille", [a, c, b], .042, n=3, debut="rien")
                if i < 2:
                    m.corne("brindille", [c, c.lerp(b, .45) + V((0, -.02, .16 if i == 0 else -.17))], .028, n=3, debut="rien")
            m.crocs("ivoire", [(.17, -2.25, 2.86)], (.05, -.1, -1), .22, .045)
        # favoris : trois rangs de touffes en pointe, la marque du lynx
        with m.miroir():
            for base, d, lg, role in (((.62, -1.55, 3.28), (.9, .15, -.15), .62, "clair"), ((.64, -1.6, 3.08), (.8, -.05, -.5), .78, "creme"),
                                      ((.55, -1.65, 2.94), (.55, -.15, -.85), .7, "creme"), ((.6, -1.4, 3.1), (.75, .35, -.55), .66, "pelage"),
                                      ((.36, -1.75, 2.9), (.3, -.15, -1), .42, "creme")):
                meche(m, role, base, d, lg, .19, .09, leve=.06, cote=V(d).cross(V((0, -1, 0))).normalized(), n=4)
        meche(m, "mousse", (0, -1.65, 3.93), (0, .8, .3), .75, .14, .09, leve=.1, cote=(1, 0, 0), n=5)

    # ---------------- yeux en amande, pupille fendue
    with m.art("Tete"), m.miroir():
        m.oeil((.37, -2.04, 3.42), (.34, -1, .14), .23, .21, incl=.34, cerne=1.35)
        L(m, [((.1, -2.13, 3.5), .05, .05), ((.38, -2.11, 3.68), .11, .09), ((.72, -1.88, 3.66), .05, .04)], "pelage", n=6, bruit=0)
        L(m, [((.12, -2.16, 3.32), .045, .04), ((.1, -2.3, 3.16), .02, .02)], "sombre", n=4, bruit=0)

    # ---------------- mâchoire entrouverte
    with m.art("Machoire"):
        L(m, [((0, -1.55, 2.86), .4, .14, .16), ((0, -1.98, 2.76), .34, .11, .15), ((0, -2.24, 2.74), .2, .09, .11)], "creme", n=6, bruit=0)
        L(m, [((0, -1.7, 2.93), .3, .07), ((0, -2.18, 2.84), .16, .05)], "bouche", n=6, bruit=0)
        with m.miroir():
            m.crocs("ivoire", [(.13, -2.17, 2.82)], (.05, -.05, 1), .13, .035)
    with m.art("Tete"):
        L(m, [((0, -1.55, 2.98), .34, .09), ((0, -2.12, 2.93), .2, .07)], "bouche", n=6, bruit=0)

    # ---------------- oreilles : grand triangle creux puis crosse de fougère
    for c, s in (("G", 1), ("D", -1)):
        m.pivot("Oreille" + c, (s * .5, -1.4, 3.85))
        with m.art("Oreille" + c):
            def p(x, y, z, s=s):
                return V((s * x, y, z))
            L(m, [(p(.48, -1.4, 3.72), .34, .16), (p(.66, -1.42, 4.12), .28, .11), (p(.84, -1.42, 4.55), .08, .05)], "pelage", n=7, debut="rien", bruit=0)
            L(m, [(p(.5, -1.55, 3.86), .2, .05), (p(.66, -1.53, 4.14), .17, .04), (p(.8, -1.49, 4.42), .03, .02)], "creme", n=6, debut="rien", bruit=0)
            tige = courbe([(p(.8, -1.42, 4.42), .075, .075), (p(.98, -1.4, 4.82), .065, .065), (p(1.0, -1.42, 5.14), .055, .055), (p(.8, -1.46, 5.24), .045, .045),
                           (p(.66, -1.48, 5.08), .04, .04), (p(.78, -1.49, 4.96), .03, .03)], k=1)
            L(m, tige, "mousse", n=4, fin="pointe", bruit=0)
            for i in (1, 2, 3, 4):
                a, b = V(tige[i - 1][0]).lerp(V(tige[i][0]), .5 if i == 1 else 1), V(tige[i + 1][0])
                t = (b - a).normalized()
                dehors = V((t.z * s, 0, -t.x * s)).normalized()
                lg = .44 - .06 * i
                for q, role in ((dehors, "pousse"), (-dehors, "mousse")):
                    if i > 2 and q != dehors:
                        continue
                    meche(m, role, a, q + t * .55, lg, .1, .035, leve=0, cote=t, n=4)

    # ---------------- pattes
    for n, q in (("EpauleAv", (.6, -.75, 2.2)), ("CoudeAv", (.72, -.55, 1.25)), ("PatteAv", (.76, -.85, .48)),
                 ("HancheAr", (.6, 1.25, 2.4)), ("GenouAr", (.8, .72, 1.55)), ("PatteAr", (.8, 1.72, .9))):
        m.pivot2(n, q)
    with m.miroir():
        with m.art("EpauleAvG"):
            L(m, [((.45, -.75, 2.72), .24, .34), ((.66, -.76, 2.25), .42, .55), ((.73, -.6, 1.7), .32, .38), ((.72, -.54, 1.2), .24, .27)], robe, n=6)
            meche(m, "pelage", (.9, -.65, 2.35), (.25, .45, -1), .75, .26, .1, leve=.08, n=3)
        with m.art("CoudeAvG"):
            L(m, [((.72, -.5, 1.42), .24, .26), ((.74, -.7, .92), .27, .28), ((.76, -.88, .42), .24, .24)], lambda f: "pelage" if f.i == 0 and f.h > 0 else "clair", n=7)
            meche(m, "creme", (.74, -.45, 1.3), (.1, 1, -.45), .42, .13, .07, n=4)
            for z in (.92,):
                L(m, [((.75, -.74 - (1.0 - z) * .28, z + .04), .285, .29), ((.755, -.77 - (1.0 - z) * .28, z - .08), .28, .285)], "tache", debut="rien", fin="rien", bruit=0)
        with m.art("PatteAvG"):
            patte_de_lynx(m, (.77, -1.02), .43, True)
        with m.art("HancheArG"):
            L(m, [((.45, 1.35, 2.9), .2, .3), ((.66, 1.29, 2.55), .42, .62), ((.74, 1.14, 2.2), .44, .62), ((.8, .9, 1.85), .34, .46), ((.8, .7, 1.52), .26, .3)], robe)
            meche(m, "pelage", (.98, 1.45, 2.5), (.15, .6, -1), .7, .28, .1, leve=.1, n=3)
        with m.art("GenouArG"):
            L(m, [((.8, .62, 1.66), .26, .3), ((.8, 1.2, 1.27), .25, .29), ((.8, 1.76, .92), .18, .2)], robe, n=6)
        with m.art("PatteArG"):
            L(m, [((.8, 1.74, 1.0), .19, .2), ((.8, 1.66, .62), .18, .19), ((.8, 1.46, .26), .24, .22)], lambda f: "tache" if f.i == 0 else "clair", n=6)
            patte_de_lynx(m, (.8, 1.34), .43, False)

    # ---------------- queue courte : moignon puis touffe de feuilles
    with m.art("Queue1"):
        L(m, [((0, 1.8, 2.6), .27, .27), ((0, 2.2, 2.68), .23, .23), ((0, 2.48, 2.84), .19, .19)], robe, n=7)
    with m.art("Queue2"):
        L(m, [((0, 2.4, 2.78), .2, .2), ((0, 2.66, 3.0), .27, .27), ((0, 2.85, 3.18), .08, .08)], "mousse", n=7, bruit=.1)
        for i in range(7):
            a = i / 7 * math.tau
            d = V((math.cos(a) * .65, .55 + math.sin(a) * .1, .75 + math.sin(a) * .65)).normalized()
            meche(m, "pousse" if i % 2 else "mousse", (math.cos(a) * .12, 2.6 + .05 * (i % 3), 2.95 + math.sin(a) * .1), d, .62, .22, .06, leve=.0,
                  cote=d.cross(V((0, 1, 0))).normalized(), n=4)

    # ---------------- manteau de mousse : plaques étagées posées sur la peau, d'avant en arrière
    def dos(x, y):
        t = m.surface((x, y, 8), (0, 0, -1), strict=False)
        return t if t else (V((x, y, 2.9)), V((0, 0, 1)))

    # trois étages de coussins bombés, chacun frangé de petites pousses qui retombent sur l'étage du dessous
    coussins = []                                        # (x, y, demi-largeur, demi-longueur, épaisseur, rôle, articulation)
    for y, art, demi in ((-.62, "Poitrine", .58), (-.02, "Poitrine", .66), (.58, "Colonne", .56), (1.12, "Bassin", .62), (1.55, "Bassin", .44)):
        for x in (-demi, demi):                          # étage du bas : bord sur les flancs
            coussins.append((x, y + .04 * hasard(x, y), .34, .4, .15, "mousse", art))
    for y, art in ((-.75, "Cou"), (-.3, "Poitrine"), (.3, "Colonne"), (.86, "Colonne"), (1.38, "Bassin")):
        x = .16 * (1 if len(coussins) % 2 else -1)
        coussins.append((x, y, .5, .42, .24, "mousse", art))
    for x, y, art, r_ in ((-.22, -.45, "Poitrine", .3), (.26, .12, "Poitrine", .34), (-.2, .72, "Colonne", .3), (.14, 1.2, "Bassin", .32)):
        coussins.append((x, y, r_, r_, r_ * .75, "pousse", art))
    mesures = []                                         # tout est mesuré avant d'ajouter la mousse, sinon elle s'empile
    for c in coussins:
        p, nrm = dos(c[0], c[1])
        mesures.append((p, nrm, c))
    for k, (p, nrm, (x, y, rx, ry, ep, role, art)) in enumerate(mesures):
        with m.art(art):
            haut = .09 if role == "mousse" and ep < .2 else (.1 if role == "mousse" else .28)
            centre = p + nrm * (haut - .06)
            axe = V((0, 1, 0))
            axe = (axe - nrm * nrm.dot(axe)).normalized()
            lat = axe.cross(nrm).normalized()
            L(m, [(centre - nrm * ep * .5, rx * .82, ry * .82), (centre + nrm * ep * .1, rx, ry), (centre + nrm * ep * .6, rx * .64, ry * .64), (centre + nrm * ep * .8, 0, 0)],
              role, n=7, debut="rien", fin="pointe", bruit=.16, cote=lat, haut=axe, plans={i: nrm for i in range(4)})
            if ep < .2:                                  # franges du bord bas
                s_ = 1 if x > 0 else -1
                for j in ((-1,) if k % 2 else (1,)):
                    d = V((s_ * .55, .3 * j + .25, -.8)).normalized()
                    meche(m, "pousse" if (k + j) % 3 == 0 else "mousse", centre + lat * 0 + V((s_ * rx * .7, j * ry * .45, -.02)), d, .42 + .08 * hasard(k, j), .2, .08, leve=.06,
                          cote=V((0, 1, 0)), n=3)
            elif role == "pousse":
                for j in (0, 1):
                    d = (axe + lat * (j - .5) * 1.1 + nrm * .55).normalized()
                    meche(m, "pousse", centre + nrm * ep * .5, d, .36, .11, .05, leve=.1, cote=d.cross(nrm).normalized(), n=3)
    champignons = [(.42, 1.5, "Bassin", .3, .15), (.62, 1.3, "Bassin", .2, .1), (-.3, 1.75, "Bassin", .24, .12), (-.55, .3, "Poitrine", .26, .12), (-.4, .52, "Colonne", .18, .09)]
    pieds = [(dos(x, y)[0], art, h, r_) for x, y, art, h, r_ in champignons]
    for p, art, h, r_ in pieds:
        with m.art(art):
            haut = p + V((0, 0, h + .08))
            L(m, [(p - V((0, 0, .1)), r_ * .38, r_ * .38), (haut, r_ * .3, r_ * .3)], "creme", n=3, debut="rien", fin="rien", bruit=0)
            L(m, [(haut - V((0, 0, .02)), r_ * 1.25, r_ * 1.25), (haut + V((0, 0, r_ * .55)), r_ * .85, r_ * .85), (haut + V((0, 0, r_ * .9)), r_ * .15, r_ * .15)], "clair", n=5, debut="plat", fin="pointe", bruit=0)

    # ---------------- pollen lumineux : spirales continues sur le flanc et la cuisse, grains qui s'échappent
    pts = []
    for s in (1, -1):
        for cy, cz, grand, art in ((.3, 2.17, .39, "Colonne"), (1.22, 2.3, .34, "HancheArG" if s > 0 else "HancheArD")):
            trace = []
            for i in range(14):
                t = i / 13
                a, ray = t * 3.5 * math.pi + .6, .05 + grand * t
                y, z = cy + s * 0 + math.cos(a) * ray, cz + math.sin(a) * ray * .92
                t_ = m.surface((s * 5, y, z), (-s, 0, 0), strict=False)
                if t_ and t_[0].x * s > .5:
                    trace.append((t_[0] + V((s * .05, 0, 0)), .022 + .034 * t))
            pts.append((art, trace, [(cy + grand * 1.25, cz + .2), (cy + grand * 1.45, cz - .12), (cy - .1, cz - grand - .2)], s))
    grains = []
    for art, trace, semis, s in pts:
        for y, z in semis:
            t_ = m.surface((s * 5, y, z), (-s, 0, 0), strict=False)
            if t_:
                grains.append((art, t_[0], V((s, 0, 0))))
    for art, trace, semis, s in pts:
        with m.art(art):
            m.loft([(p, r, r) for p, r in trace], "pollen", n=3, debut="pointe", fin="pointe")
    for art, p, nrm in grains:
        with m.art(art):
            a, b = V((0, .055, 0)), V((0, 0, .055))
            m.dome("pollen", [p + a, p + b, p - a, p - b], nrm, releve=.05, fond=.08)
    for (art, _), bm in m.groupes.items():               # semelles bien à plat : le sol se lit d'un coup, le pas ne glisse pas
        if art.startswith("Patte"):
            for v in bm.verts:
                if v.co.z < .13:
                    v.co.z = 0.0
    m.fermer()


# ------------------------------------------------------------ animations (repère du jeu : avant = -Z, rx > 0 lève le museau)
PATTES = ("PatteAvG", "PatteAvD", "PatteArG", "PatteArD")


def plantees(d, **ecarts):
    """Ajoute les cibles des quatre pattes (écart à leur place de repos) à une pose."""
    r = dict(d)
    for n in PATTES:
        r["@" + n] = ecarts.get(n, (0, 0, 0))
    return r


def paire(d, nom, v):
    """Même pose à gauche et à droite (ry et rz en miroir)."""
    d[nom + "G"] = v
    d[nom + "D"] = (v[0], -v[1], -v[2])
    return d


def _repos():
    cles = [
        (0.0, {}),
        (0.8, {"Poitrine": (2.0, 0, 0), "Bassin": (0, 0, 0, 0, -.05, 0), "Cou": (-1, 3, 0), "Tete": (0, 8, 2), "Queue1": (-8, 12, 0), "Queue2": (-4, 16, 0)}),
        (1.5, {"Poitrine": (0, 0, 0), "Bassin": (0, 0, 0, 0, -.02, 0), "Cou": (-2, 8, 0), "Tete": (2, 14, 3), "Machoire": (-9, 0, 0), "Queue1": (-2, -10, 0), "Queue2": (0, -14, 0),
               "OreilleG": (0, 0, 0), "OreilleD": (0, 0, 0)}),
        (1.62, {"OreilleG": (16, 0, -10)}),
        (1.76, {"OreilleG": (0, 0, 0)}),
        (2.4, {"Poitrine": (2.0, 0, 0), "Bassin": (0, 0, 0, 0, -.05, 0), "Cou": (0, -6, 0), "Tete": (-2, -10, -2), "Machoire": (0, 0, 0), "Queue1": (-10, 8, 0), "Queue2": (-6, 10, 0),
               "OreilleD": (0, 0, 0)}),
        (2.55, {"OreilleD": (14, 0, 9)}),
        (2.7, {"OreilleD": (0, 0, 0)}),
        (3.2, {}),
    ]
    return {"duree": 3.2, "boucle": True, "cles": [(t, plantees(d), "doux") for t, d in cles]}


def _marche():
    """Trot feutré : diagonales ensemble, dos qui roule à peine, tête stable."""
    cles = []
    for i in range(9):
        t = i / 8
        b, c = math.cos(t * 4 * math.pi), math.sin(t * 2 * math.pi)
        cles.append((t * .84, {
            "Bassin": (0, 3 * c, 1.6 * c, 0, -.2 + .05 * b, 0), "Colonne": (-1.0 * b, -3 * c, -1 * c), "Poitrine": (1.4 * b, -4 * c, -1.6 * c),
            "Cou": (-2.4 * b, 3 * c, .8 * c), "Tete": (2.2 * b, 2 * c, 0), "Queue1": (-6 + 5 * b, -10 * c, 0), "Queue2": (-4 + 6 * b, -14 * math.sin(t * 2 * math.pi - .8), 0),
            "OreilleG": (5 + 4 * b, 0, 0), "OreilleD": (5 + 4 * b, 0, 0)}, "lineaire"))
    return {"duree": .84, "boucle": True, "cles": cles,
            "pas": {"foulee": 1.15, "appui": .55, "leve": .42, "cheville": 30, "pieds": {"PatteAvG": 0.0, "PatteArD": 0.02, "PatteAvD": 0.5, "PatteArG": 0.52}}}


def _attaque():
    """Bond toutes griffes : ramassé, détente, griffes en avant, réception, petit saut de retour."""
    ramasse = {"Bassin": (-9, 0, 0, 0, -.55, .35), "Colonne": (-3, 0, 0), "Poitrine": (-4, 0, 0), "Cou": (6, 0, 0), "Tete": (8, 0, 0), "Machoire": (-8, 0, 0),
               "Queue1": (-35, 0, 0), "Queue2": (-25, 0, 0)}
    paire(ramasse, "Oreille", (38, 0, -12))
    vol = {"Bassin": (17, 0, 0, 0, 1.45, -1.2), "Colonne": (5, 0, 0), "Poitrine": (8, 0, 0), "Cou": (-8, 0, 0), "Tete": (-8, 0, 0), "Machoire": (-34, 0, 0),
           "Queue1": (18, 0, 0), "Queue2": (22, 0, 0)}
    paire(vol, "Oreille", (30, 0, -8))
    choc = {"Bassin": (-12, 0, 0, 0, -.3, -2.0), "Colonne": (-5, 0, 0), "Poitrine": (-6, 0, 0), "Cou": (4, 0, 0), "Tete": (-4, 0, 0), "Machoire": (-26, 0, 0),
            "Queue1": (-30, 8, 0), "Queue2": (-18, 12, 0)}
    paire(choc, "Oreille", (16, 0, 0))
    av, ar = (0, 0, -2.0), (0, 0, -1.6)
    loin = {"PatteAvG": av, "PatteAvD": av, "PatteArG": ar, "PatteArD": ar}
    def quatre(y, zav, zar, rx=0):
        return dict(PatteAvG=(0, y, zav, rx), PatteAvD=(0, y, zav, rx), PatteArG=(0, y, zar, rx), PatteArD=(0, y, zar, rx))
    envol = {k: tuple((a + b) / 2 for a, b in zip(ramasse.get(k, (0,) * 6) + (0,) * 3, vol.get(k, (0,) * 6) + (0,) * 3))[:6 if k == "Bassin" else 3] for k in vol}
    cles = [
        (0.0, plantees({}), "doux"),
        (0.45, plantees(ramasse), "doux"),
        (0.55, plantees(ramasse), "lineaire"),
        (0.61, plantees(envol, PatteAvG=(.14, 1.1, -.4, 25), PatteAvD=(-.14, 1.15, -.45, 25), PatteArG=(0, .45, 0, -22), PatteArD=(0, .45, 0, -22)), "lineaire"),
        (0.72, plantees(vol, PatteAvG=(.34, 2.35, -2.1, 55), PatteAvD=(-.34, 2.55, -2.3, 55), PatteArG=(0, 1.25, -.5, -40), PatteArD=(0, 1.15, -.4, -40)), "lineaire"),
        (0.84, plantees(choc, **quatre(.6, -2.0, -1.6, 10)), "lineaire"),
        (0.9, plantees(choc, **loin), "doux"),
        (1.15, plantees(choc, **loin), "doux"),
        (1.2, plantees(choc, **quatre(.35, -2.0, -1.6)), "lineaire"),
        (1.34, plantees({"Bassin": (3, 0, 0, 0, .15, -1.0), "Queue1": (-12, 0, 0)}, **quatre(.7, -1.0, -.8, -12)), "lineaire"),
        (1.49, plantees({"Bassin": (-2, 0, 0, 0, -.1, -.15)}, **quatre(.35, 0, 0)), "lineaire"),
        (1.56, plantees({"Bassin": (-4, 0, 0, 0, -.25, 0)}), "sortie"),
        (1.8, plantees({}), "doux"),
    ]
    return {"duree": 1.8, "boucle": False, "cles": cles, "vol": [(.56, .9), (1.16, 1.55)], "reperes": {"prepare": 0.45, "impact": 0.9, "fin": 1.8}}


def _speciale():
    """Camouflage dans la mousse : il s'aplatit, rentre la tête, seul le manteau dépasse et frémit, puis il surgit."""
    tapi = {"Bassin": (0, 0, 0, 0, -.74, 0), "Colonne": (2, 0, 0), "Poitrine": (-3, 0, 0), "Cou": (-32, 0, 0), "Tete": (12, 0, 0),
            "Queue1": (26, 24, 0), "Queue2": (10, 36, 0)}
    paire(tapi, "Oreille", (58, 0, -22))
    coude = {}

    def fremir(a):
        d = dict(tapi)
        d["Colonne"], d["Poitrine"], d["Bassin"] = (2, 0, a), (-3, 0, -a), (0, 0, a * .6, 0, -.74, 0)
        return plantees(d, **coude)
    cles = [(0.0, plantees({}), "doux"), (0.3, plantees({"Bassin": (-6, 0, 0, 0, -.3, .1), "Tete": (-6, 14, 0)}), "doux"), (0.9, plantees(tapi, **coude), "sortie")]
    cles += [(1.15, fremir(3.5), "doux"), (1.35, fremir(-3), "doux"), (1.55, fremir(2), "doux"), (1.9, plantees(tapi, **coude), "doux")]
    cles += [(2.2, plantees({"Bassin": (4, 0, 0, 0, -.1, -.05), "Tete": (10, 0, 0), "Machoire": (-30, 0, 0), "Queue1": (-28, 0, 0)}), "vif"), (2.8, plantees({}), "doux")]
    return {"duree": 2.8, "boucle": False, "cles": cles, "reperes": {"prepare": 0.3, "impact": 0.9, "fin": 2.8}}


def _touche():
    d = {"Bassin": (5, 0, -5, 0, -.2, .3), "Poitrine": (7, 6, -5), "Cou": (8, 8, 0), "Tete": (10, 12, 14), "Machoire": (-24, 0, 0), "Queue1": (22, -16, 0), "Queue2": (14, -20, 0)}
    paire(d, "Oreille", (42, 0, -14))
    return {"duree": .6, "boucle": False, "cles": [(0.0, plantees({}), "vif"), (0.12, plantees(d), "doux"), (0.6, plantees({}), "doux")]}


def _mort():
    """Il chancelle, les pattes cèdent, puis il roule sur le flanc gauche, le manteau de mousse tourné vers le joueur."""
    a = {"Bassin": (6, 0, -8), "Cou": (14, -10, 0), "Tete": (10, -8, 0), "Machoire": (-28, 0, 0)}
    paire(a, "HancheAr", (22, 0, 0))
    paire(a, "GenouAr", (-30, 0, 0))
    paire(a, "PatteAr", (10, 0, 0))
    b = {"Bassin": (-4, 0, -90, 0, -1.0, 0), "Colonne": (0, 0, -3), "Cou": (0, 0, 10), "Tete": (-4, 22, -10), "Machoire": (-20, 0, 0), "Queue1": (6, 20, 0), "Queue2": (0, 26, 0),
         "EpauleAvG": (30, 0, -8), "CoudeAvG": (-28, 0, 0), "PatteAvG": (-18, 0, 0), "EpauleAvD": (42, 0, -34), "CoudeAvD": (-22, 0, -8), "PatteAvD": (-18, 0, 0),
         "HancheArG": (26, 0, -8), "GenouArG": (-34, 0, 0), "PatteArG": (20, 0, 0), "HancheArD": (-12, 0, -28), "GenouArD": (-16, 0, -6), "PatteArD": (8, 0, 0),
         "OreilleG": (30, 0, 14), "OreilleD": (32, -10, 10)}
    rebond = dict(b)
    rebond["Tete"], rebond["Queue1"] = (8, 18, -4), (14, 20, 0)
    def miroir(d):                                            # la chute est réglée à droite, on la joue à gauche
        r = {}
        for n, v in d.items():
            m_ = n[:-1] + {"G": "D", "D": "G"}[n[-1]] if n[-1] in "GD" else n
            r[m_] = (v[0], -v[1], -v[2]) + ((-v[3],) + tuple(v[4:]) if len(v) > 3 else ())
        return r
    a, b, rebond = miroir(a), miroir(b), miroir(rebond)
    return {"duree": 2.0, "boucle": False, "cles": [(0.0, {}, "doux"), (0.35, a, "entree"), (0.95, b, "sortie"), (1.15, rebond, "doux"), (1.4, b, "doux"), (2.0, b, "doux")]}


def _au_repos(anim):
    """Toute articulation bougée part de sa place et y revient (sauf à la mort)."""
    noms = {j for c in anim["cles"] for j in c[1] if not j.startswith("@")}
    for i in (0, -1):
        t, d, e = anim["cles"][i]
        anim["cles"][i] = (t, dict({j: (0, 0, 0) for j in noms}, **d), e)
    return anim


ANIMATIONS = {"repos": _repos(), "marche": _marche(), "attaque": _au_repos(_attaque()), "speciale": _au_repos(_speciale()), "touche": _au_repos(_touche()), "mort": _mort()}


def _c(kind, joint, offset, color, size, duration, repere=None, anchor="caster", **k):
    d = {"kind": kind, "anchor": anchor, "joint": joint, "offset": offset, "color": color, "size": size, "duration": duration}
    if repere:
        d["repere"] = repere
    d.update(k)
    return d


AMBRE, VERT, TENDRE, CREME = (255, 201, 60), (79, 122, 52), (156, 194, 90), (242, 235, 216)
EFFETS = {
    "attack_lynx_mousseux": {"layers": [
        _c("sweep", "Poitrine", (0, -.3, -1.8), CREME, 2.4, .2, "impact"),
        _c("burst", "Poitrine", (0, -1.4, -1.4), TENDRE, .45, .5, "impact", texture="leaf", count=14, speed=7, color2=VERT),
        _c("shockwave", "Poitrine", (0, -2.0, -1.2), CREME, 4.5, .35, "impact", anchor="ground", texture="smoke"),
    ]},
    "special_lynx_mousseux": {"layers": [
        _c("burst", "Colonne", (0, .5, 0), TENDRE, .6, .9, "impact", texture="leaf", count=28, speed=5, color2=VERT),
        _c("burst", "Colonne", (0, .2, 0), VERT, 1.1, .9, "impact", texture="smoke", count=12, speed=2.5),
        _c("ring", "Colonne", (0, 0, 0), TENDRE, 5.5, 1.0, "impact", anchor="ground", texture="spark"),
        _c("burst", "Colonne", (0, .4, 0), AMBRE, .2, 1.2, "impact", texture="spark", count=16, speed=3),
    ]},
    "death_lynx_mousseux": {"layers": [
        _c("burst", "Colonne", (0, .3, 0), AMBRE, .25, 1.4, texture="spark", count=30, speed=4, delay=.9),
        _c("burst", "Colonne", (0, 0, 0), VERT, .5, 1.1, texture="leaf", count=18, speed=4, color2=TENDRE, delay=.9),
        _c("burst", "Bassin", (0, -1.6, 0), CREME, 1.0, .7, texture="smoke", count=10, speed=3, delay=.95),
    ]},
    "aura_lynx_mousseux": {"layers": [
        _c("aura", "Colonne", (0, .2, 0), AMBRE, .2, 2.0, texture="spark", count=4, speed=.5, loop=True),
    ]},
}

THEME = "nature"
JEU = {"m1": "griffes", "allure": "furtif", "cone": {"variante": "balayage", "effet": "saignement"}, "charge": {"variante": "bond"}}
