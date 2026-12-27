"""Arachne prisme (fiche 13) : araignée violette haute sur pattes en lames, huit yeux cyan, abdomen-géode plein de cristaux cyan-rose."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "arachne_prisme", "Octopode", 6, 7000, "elite"
ARTICULATIONS_EN_PLUS = {}
MATIERES = {
    "coque": {"hex": "#3A2B66", "matiere": "pierre"},
    "violet": {"hex": "#5B3FA8", "matiere": "cristal"},
    "clair": {"hex": "#7C62C4", "matiere": "cristal"},
    "sombre": {"hex": "#1A1426", "matiere": "cuir"},
    "fond": {"hex": "#5A2E78", "matiere": "cristal"},
    "cyan": {"hex": "#9EF0FF", "matiere": "cristal"},
    "pale": {"hex": "#D6C4FF", "matiere": "cristal"},
    "rose": {"hex": "#FF8AD8", "matiere": "cristal"},
    "oeil": {"hex": "#7FE4FF", "matiere": "cristal"},
    "reflet": {"hex": "#FFFFFF", "matiere": "lueur"},
}


def cristal(m, base, d, long, r, n=6):
    b, d = V(base), V(d).normalized()
    p = [b, b + d * long * .52, b + d * long * .75, b + d * long]
    m.loft([(p[0], r * .75, r * .75), (p[1], r, r)], "cyan", n=n, debut="rien", fin="rien")
    m.loft([(p[1], r, r), (p[2], r * .98, r * .98)], "pale", n=n, debut="rien", fin="rien")
    m.loft([(p[2], r * .98, r * .98), (p[3], 0, 0)], "rose", n=n, debut="rien", fin="pointe")


def modele(m):
    m.pivot("Racine", (0, 0, 0))
    m.pivot("Corps", (0, -.6, 2.5))
    m.pivot("Tete", (0, -1.3, 2.6))
    m.pivot("Queue1", (0, .35, 2.7))
    m.pivot("Queue2", (0, 1.8, 3.0))
    m.pivot("Dard", (0, 3.0, 3.0))
    with m.art("Corps"):
        L(m, [((0, -1.3, 2.55), .85, .7), ((0, -.6, 2.7), 1.15, .82), ((0, .1, 2.6), .9, .65), ((0, .65, 2.65), .45, .4)],
          lambda f: "sombre" if f.h < -.45 else "violet", n=8)
        L(m, [((0, -1.1, 3.35), .3, .12), ((0, -.5, 3.52), .55, .18), ((0, .15, 3.22), .25, .1)], "clair", n=6)
    with m.art("Tete"):
        L(m, [((0, -1.0, 2.55), .9, .75), ((0, -1.6, 2.62), 1.02, .85), ((0, -2.05, 2.55), .8, .68), ((0, -2.25, 2.45), .42, .38)], "violet", n=10)
        with m.miroir():
            # deux gros yeux, puis trois petits en arc de chaque côté
            for (x, y, z, r) in ((.36, -2.22, 2.6, .31), (.2, -2.17, 3.05, .15), (.58, -2.05, 3.0, .17), (.84, -1.86, 2.72, .16)):
                m.bloc("sombre", (x, y + .05, z), (r * 1.36, r * .7, r * 1.36), n=10)
                m.bloc("oeil", (x, y - r * .35, z), (r, r * .62, r), n=10)
                m.bloc("sombre", (x - r * .12, y - r * .9, z - r * .12), (r * .42, r * .14, r * .46), n=6)
                m.bloc("reflet", (x + r * .3, y - r * .98, z + r * .35), (r * .26, r * .12, r * .26), n=5)
            # crocs : souche violette, lame translucide
            tube(m, "clair", [(.34, -2.05, 2.15), (.46, -2.35, 1.85), (.46, -2.45, 1.6)], [.28, .25, .19], n=6)
            m.corne("cyan", [(.46, -2.45, 1.68), (.44, -2.6, 1.15), (.3, -2.5, .65)], .2, n=5, plat=.6)
            # pédipalpes à petites pinces
            tube(m, "violet", [(.72, -1.7, 2.2), (1.28, -2.15, 2.25), (1.32, -2.55, 1.65)], [.2, .19, .14], n=6)
            m.bloc("clair", (1.28, -2.15, 2.25), (.22, .22, .22), n=6)
            m.corne("pale", [(1.32, -2.55, 1.7), (1.25, -2.72, 1.3), (1.12, -2.65, 1.05)], .13, n=5)
        # diadème
        for x, y, z, dx, h, r in ((0, -1.6, 3.35, 0, 1.05, .2), (.32, -1.5, 3.32, .35, .72, .15), (-.32, -1.5, 3.32, -.35, .72, .15),
                                  (.62, -1.35, 3.15, .7, .5, .12), (-.62, -1.35, 3.15, -.7, .5, .12), (0, -1.15, 3.3, 0, .65, .16)):
            cristal(m, (x, y, z), (dx, .15, 1), h, r, n=5)
    # abdomen-géode : coque épaisse ouverte vers le haut et l'avant
    with m.art("Queue1"):
        axe = V((0, -.22, 1)).normalized()
        c = V((0, 1.95, 3.65))
        revolution(m, ["coque", "coque", "violet", "coque", "clair", "fond", "fond", "sombre"],
                   [(0, -1.95), (1.25, -1.65), (2.05, -.8), (2.18, .15), (1.85, 1.0), (1.52, 1.08), (1.3, .5), (.85, .12), (0, -.05)],
                   n=16, axe=axe, centre=c)
        L(m, [((0, .35, 2.7), .45, .42), ((0, .85, 2.75), .7, .6)], "violet", n=7)
        u = V((1, 0, 0))
        w = axe.cross(u)
        for k in range(12):          # bords brisés
            a = k / 12 * math.tau + .25
            d = u * math.cos(a) + w * math.sin(a)
            m.corne("clair" if k % 2 else "coque", [c + axe * .98 + d * 1.68, c + axe * (1.35 + .25 * (k % 3)) + d * 1.74], .34, n=4, plat=.55)
        for k in range(10):          # facettes saillantes de la coque
            a = k / 10 * math.tau
            d = u * math.cos(a) + w * math.sin(a)
            m.bloc("coque" if k % 2 else "violet", c + d * 1.88 + axe * (-.4 + .55 * (k % 2)), (.48, .48, .42), n=5)
        # bouquet : douze prismes qui jaillissent de la fente
        for x, y, dx, dy, h, r in ((0, 0, 0, .05, 2.75, .46), (.55, -.1, .34, 0, 2.15, .36), (-.55, .1, -.36, .05, 2.2, .37),
                                   (.15, -.65, .08, -.4, 1.8, .33), (-.3, .7, -.1, .38, 1.95, .34), (.45, .6, .3, .42, 1.6, .3),
                                   (1.0, .15, .72, .05, 1.35, .26), (-1.0, -.2, -.72, -.08, 1.4, .26), (-.6, -.65, -.4, -.45, 1.2, .24),
                                   (.7, -.65, .48, -.45, 1.15, .23), (0, 1.05, 0, .7, 1.25, .25), (-.85, .65, -.55, .45, 1.1, .22)):
            cristal(m, c + u * x + w * y + axe * .1, axe + u * dx + V((0, dy, 0)), h * 1.5, r * 1.12, n=7)
    with m.art("Queue2"):
        for k in range(14):
            a = k / 14 * math.tau
            d = u * math.cos(a) + w * math.sin(a)
            cristal(m, c + d * 1.05 + axe * .2, axe + d * .5, 1.15 + .35 * (k % 2), .22, n=7)
    with m.art("Dard"):
        m.bloc("coque", (0, 3.85, 2.75), (.4, .45, .4), n=8)
        for x in (-.18, .18):
            m.corne("pale", [(x, 4.1, 2.7), (x * 1.6, 4.45, 2.5), (x * 1.8, 4.65, 2.25)], .14, n=5)
    # huit pattes en lames : hanche, genou haut, cheville, pointe de cristal
    PATTES = (((.75, -1.15, 2.45), (2.0, -2.0, 3.65), (2.75, -2.65, 1.75), (2.95, -3.0, 0)),
              ((.95, -.65, 2.45), (2.55, -1.0, 3.95), (3.5, -1.25, 1.85), (3.85, -1.45, 0)),
              ((.95, -.15, 2.45), (2.65, .35, 3.95), (3.6, .75, 1.85), (3.95, 1.0, 0)),
              ((.75, .3, 2.4), (2.2, 1.6, 3.75), (3.0, 2.55, 1.75), (3.3, 3.05, 0)))
    for i, pts in enumerate(PATTES):
        h, g, c, p = [V(q) for q in pts]
        m.pivot2(f"P{i + 1}Cuisse", h)
        m.pivot2(f"P{i + 1}Tarse", g)
        with m.miroir():
            with m.art(f"P{i + 1}CuisseG"):
                m.loft([(h, .22, .22), (h.lerp(g, .5), .28, .28), (g, .2, .2)], "violet", n=7)
                m.bloc("sombre", h, (.26, .26, .26), n=6)
            with m.art(f"P{i + 1}TarseG"):
                m.bloc("clair", g, (.29, .29, .29), n=6)
                m.loft([(g, .18, .18), (g.lerp(c, .45), .27, .27), (c, .17, .17)], "violet", n=7)
                m.bloc("cyan", c, (.21, .21, .21), n=6)
                m.loft([(c, .16, .16), (c.lerp(p, .45), .21, .21), (c.lerp(p, .6), .17, .17)], "clair", n=7)
                m.loft([(c.lerp(p, .57), .19, .19), (p, 0, 0)], "cyan", n=6, debut="rien", fin="pointe")
                tube(m, "sombre", [h.lerp(g, .86), h.lerp(g, .93)], .27, n=7)
                tube(m, "sombre", [c.lerp(g, .1), c.lerp(g, .03)], .23, n=7)
                m.corne("cyan", [g + V((0, 0, .15)), g + (g - h).normalized() * .25 + V((0, 0, .6))], .12, n=4)


THEME = "cristal"
JEU = {"m1": "morsure", "allure": "standard", "cone": {"variante": "jet", "effet": "etourdit"}, "charge": {"variante": "bond"}}
