"""Dragon de givre-cime (fiche 83, légendaire) : dragon élancé blanc bleuté, long cou en S, quatre cornes, barbe et crêtes de cristaux, ailes à doigts."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "dragon_de_givre", "Volant", 9, 8000, "legendaire"
ARTICULATIONS_EN_PLUS = {"Machoire": "Tete", "Queue": "Corps"}
MATIERES = {
    "blanc": {"hex": "#DCEAF5", "matiere": "ecaille"},
    "givre": {"hex": "#8FB3D9", "matiere": "ecaille"},
    "bleu": {"hex": "#4A6A96", "matiere": "ecaille"},
    "nuit": {"hex": "#2A3550", "matiere": "ecaille"},
    "membrane": {"hex": "#8FB3D9", "matiere": "cristal"},
    "membrane_claire": {"hex": "#B9D8EE", "matiere": "cristal"},
    "glace": {"hex": "#CBEAFA", "matiere": "cristal"},
    "lueur": {"hex": "#B7F1FF", "matiere": "lueur"},
    "or": {"hex": "#E6B85C", "matiere": "metal"},
    "bouche": {"hex": "#3A3F6A", "matiere": "peau"},
    "ivoire": {"hex": "#F4F8FF", "matiere": "os"},
}
Z = V((0, 0, 1))


def cristal(m, role, base, direction, L, r, n=4):
    b, d = V(base), V(direction).normalized()
    m.loft([(b - d * L * .12, r * .7, r * .7), (b + d * L * .35, r, r), (b + d * L, 0, 0)], role, n=n, debut="rien", fin="pointe", cote=d.orthogonal().normalized())


def ventre(f):
    return "blanc" if f.h < .55 else "givre"


def corps(m):
    with m.art("Corps"):
        L(m, courbe([((0, 2.0, 3.3), .5, .5), ((0, 1.1, 3.45), 1.05, 1.0), ((0, 0, 3.7), 1.1, 1.05), ((0, -1.0, 3.95), 1.25, 1.3), ((0, -1.55, 4.3), .85, .95)], 2),
          lambda f: "blanc" if f.h < .35 else "givre", n=12)
        # plastron en plaques imbriquées
        for i, (y, z, w) in enumerate(((-2.35, 4.6, .55), (-2.38, 4.05, .78), (-2.12, 3.5, .82), (-1.55, 2.98, .72), (-.75, 2.7, .66), (.1, 2.65, .62), (.95, 2.66, .52))):
            devant = i < 3
            m.plaque("blanc" if i % 2 else "givre", [(-w, y + .38, z + (.25 if devant else .12)), (0, y - .05, z + .34 if devant else z + .02), (w, y + .38, z + (.25 if devant else .12)), (w * .55, y + (.12 if devant else .75), z - .2 if devant else z), (0, y - .02 if devant else y + .9, z - .36 if devant else z - .08), (-w * .55, y + (.12 if devant else .75), z - .2 if devant else z)], .14)
        # cou en S, quatre segments
        pts = [((0, -1.25, 4.35), .72, .75), ((0, -2.1, 5.25), .52, .54), ((0, -1.85, 6.3), .42, .43), ((0, -1.6, 7.1), .38, .4), ((0, -2.0, 7.75), .42, .45)]
        cou = courbe(pts, 3)
        L(m, cou, ventre, n=10)
        for i in range(1, len(cou) - 1):
            p, w = cou[i][0], cou[i][1]
            t = (cou[i + 1][0] - cou[i - 1][0]).normalized()
            av = V((0, -1, 0)) - t * -t.y
            av.normalize()
            # écailles de gorge et épines de nuque
            m.plaque("givre" if i % 2 else "blanc", [p + av * w * .93 + V((w * .72, 0, .1)), p + av * w * 1.12 + t * .17, p + av * w * .93 + V((-w * .72, 0, .1)), p + av * w * 1.16 - t * .2], .08)
            cristal(m, "lueur" if i % 2 else "glace", p - av * w * .85, -av * .85 + t * .6, .85 - .03 * i, .17)
            if i % 2:
                with m.miroir():
                    meche(m, "givre", p + V((w * .85, 0, 0)) - av * w * .2, -av * 1.0 + V((.35, 0, 0)) - t * .3, .65, .2, .07, n=4)
        # torques d'or gravés (signes inventés : points et chevrons)
        for i in (5, 8):
            p, w = cou[i][0], cou[i][1]
            t = (cou[i + 1][0] - cou[i - 1][0]).normalized()
            m.loft([(p - t * .17, w * 1.22, w * 1.22), (p + t * .17, w * 1.22, w * 1.22)], "or", n=12, debut="plat", fin="plat")
            av = V((0, -t.z, t.y)).normalized()
            if av.y > 0:
                av = -av
            m.bloc("lueur", p + av * w * 1.22, (.11, .09, .11), n=5)
            for s in (-1, 1):
                q = p + av * w * .98 + V((s * w * .74, 0, 0))
                tube(m, "nuit", [q - t * .12, q + V((s * .07, -.04, 0)), q + t * .12], .035, n=3)
        # crêtes de givre : double rangée sur l'échine
        for y, z, h in ((-1.0, 5.1, 1.0), (-.25, 4.72, 1.15), (.55, 4.5, 1.0), (1.3, 4.25, .85)):
            with m.miroir():
                cristal(m, "lueur", (.27, y, z - .12), (.3, .55, .8), h, .2)
                cristal(m, "glace", (.62, y + .25, z - .4), (.7, .7, .45), h * .7, .15)
        with m.miroir():
            # épaules, pattes avant aux serres posées
            m.bloc("givre", (.95, -1.15, 3.9), (.45, .62, .75), n=8)
            tube(m, "givre", [(.95, -1.2, 3.8), (1.3, -1.05, 2.55)], [.55, .4], n=10)
            tube(m, "blanc", [(1.3, -1.05, 2.55), (1.35, -1.75, .9), (1.38, -2.0, .35)], [.4, .28, .32], n=10)
            serre(m, (1.38, -2.05, .35), .9)
            for k, z in enumerate((2.55, 1.85)):
                cristal(m, "glace", (1.42, -1.05 - k * .25, z), (.35, 1, .25), .7 - k * .2, .14)
        with m.miroir():
            for k in range(3):
                for j in range(3):
                    meche(m, ("givre", "blanc", "bleu")[(k + j) % 3], (1.2 + k * .06, -1.55 + j * .34, 4.35 - k * .42), (.25, .8, -.55), .6, .24, .09, n=5)
        # écailles de flanc
        with m.miroir():
            for i, (y, z) in enumerate(((-.5, 4.05), (.15, 3.95), (.75, 3.85), (-.15, 3.5), (.5, 3.4), (1.2, 3.55))):
                meche(m, "givre" if i % 2 else "bleu", (1.02 - abs(y) * .1, y - .2, z), (.12, 1, -.15), .75, .27, .09, n=4)


def serre(m, c, k):
    c = V(c)
    for dx in (-.34, 0, .34):
        a = c + V((dx * k, -.3 * k, -.1))
        tube(m, "bleu", [c, a, a + V((dx * .4, -.3, -.12))], [.2 * k, .15 * k, .12 * k], n=6)
        m.griffe("nuit", a + V((dx * .4, -.3, -.1)), (dx * .3, -1, -.45), .42 * k, .11 * k)
    m.griffe("nuit", c + V((0, .25, -.1)), (0, 1, -.5), .35 * k, .11 * k)


def pattes_arriere(m):
    for c, s in (("G", 1), ("D", -1)):
        h, g, j, p = V((.8 * s, 1.25, 3.4)), V((1.55 * s, .45, 2.35)), V((1.5 * s, 1.65, 1.2)), V((1.55 * s, .9, .35))
        m.pivot("Serre" + c, h)
        with m.art("Serre" + c):
            m.loft([(h, .42, .42), (h.lerp(g, .45), .55, .66), (g, .28, .28)], "givre", n=9)
            tube(m, "blanc", [g, j], [.38, .27], n=10)
            tube(m, "blanc", [j, p], [.27, .3], n=10)
            serre(m, p, 1.0)
            cristal(m, "glace", j, (s * .3, 1, .6), .8, .16)
            for k in range(3):
                meche(m, "bleu", h.lerp(g, .25 + k * .25) + V((s * .5, 0, .1)), (s * .1, .8, -.5), .65, .2, .07, n=4)


def queue(m):
    m.pivot("Queue", (0, 1.9, 3.3))
    with m.art("Queue"):
        q = courbe([((0, 1.7, 3.35), .7, .7), ((0, 3.1, 2.75), .46, .46), ((.45, 4.5, 2.3), .32, .32), ((1.3, 5.6, 2.45), .22, .22), ((2.1, 6.2, 3.2), .13, .13)], 3)
        L(m, q, ventre, n=9, debut="rien")
        for i in range(1, len(q) - 1):
            p, w = q[i][0], q[i][1]
            cristal(m, "lueur" if i % 2 else "glace", p + V((0, 0, w * .8)), (0, .7, .75), .25 + w * .9, .07 + w * .2)
        for i in range(1, len(q) - 1):
            p, w = q[i][0], q[i][1]
            for sg in (-1, 1):
                meche(m, "givre" if i % 2 else "bleu", p + V((sg * w * .85, 0, -w * .1)), (sg * .3, 1, .1), .3 + w * .8, .1 + w * .25, .06, n=4)
        # lame de glace au bout
        b = q[-1][0]
        d = V((.6, .35, .72)).normalized()
        m.loft([(b - d * .2, .16, .12), (b + d * .5, .72, .14), (b + d * 1.2, .42, .1), (b + d * 2.0, 0, 0)], "glace", n=4, debut="plat", fin="pointe", cote=V((.7, 0, -.6)))
        tube(m, "lueur", [b, b + d * 1.45], [.08, .03], n=4)
        for s in (-1, 1):
            cristal(m, "lueur", b + d * .4, V((s * .7, 0, -s * .6)) + d * .5, .85, .15)


def tete(m):
    m.pivot("Tete", (0, -1.95, 7.7))
    gueule(m, [((0, -1.75, 8.0), .45, .45), ((0, -2.35, 8.15), .68, .55), ((0, -2.95, 8.0), .47, .36), ((0, -3.7, 7.86), .32, .25), ((0, -4.3, 7.84), .23, .19)],
           [((0, -2.1, 7.62), .42, .22), ((0, -2.9, 7.55), .35, .16), ((0, -3.6, 7.56), .25, .12), ((0, -4.1, 7.6), .15, .09)], (0, -2.25, 7.68), .34,
           lambda f: "givre" if f.h > .45 else "blanc", lambda f: "blanc" if f.h < .1 else "givre",
           dents_haut=[(.55, .85, .22), (.68, .85, .16), (.8, .85, .18), (.93, .8, .34)], dents_bas=[(.6, .85, .17), (.76, .85, .14), (.92, .8, .24)], r_dent=.075)
    with m.art("Tete"):
        # arête du museau et narines
        tube(m, "bleu", [(0, -2.6, 8.66), (0, -3.3, 8.2), (0, -4.0, 8.06), (0, -4.42, 8.02)], [.16, .13, .09, .05], n=5)
        cristal(m, "glace", (0, -4.25, 8.0), (0, -.25, 1), .42, .11)
        cristal(m, "glace", (0, -3.75, 8.08), (0, .2, 1), .3, .09)
        with m.miroir():
            m.bloc("nuit", (.14, -4.36, 7.95), (.07, .09, .05), n=5)
            # grand œil en amande, arcade plongeante
            m.plaque("nuit", [(.3, -3.3, 8.02), (.66, -2.85, 7.96), (.86, -2.3, 8.38), (.74, -2.4, 8.62), (.46, -2.95, 8.44)], .14)
            m.plaque("lueur", [(.44, -3.22, 8.11), (.74, -2.84, 8.09), (.89, -2.42, 8.4), (.62, -2.82, 8.4)], .14)
            m.plaque("nuit", [(.7, -2.92, 8.14), (.78, -2.78, 8.2), (.75, -2.8, 8.38), (.68, -2.93, 8.3)], .1)
            tube(m, "bleu", [(.2, -3.4, 8.28), (.6, -2.95, 8.56), (.92, -2.35, 8.76), (1.02, -1.9, 8.86)], [.08, .15, .12, .03], n=5)
            # quatre cornes : deux longues en lyre, deux basses
            m.corne("nuit", [(.38, -2.2, 8.5), (.68, -1.5, 9.1), (.9, -.7, 9.45), (.95, .25, 9.6), (.88, .95, 10.05)], .25, n=7)
            tube(m, "or", [(.57, -1.76, 8.88), (.69, -1.5, 9.09)], .25, n=8, debut="plat", fin="plat")
            m.corne("bleu", [(.6, -2.0, 8.1), (1.15, -1.45, 8.18), (1.6, -.8, 8.45), (1.9, -.2, 8.95)], .18, n=6)
            # collerette de joue
            for k, (z, d, l) in enumerate(((8.05, (.8, .9, .25), 1.0), (7.75, (.65, .9, -.15), .85), (7.55, (.4, .85, -.5), .65))):
                meche(m, "givre" if k % 2 == 0 else "bleu", (.56, -2.15, z), d, l, .2, .07, n=4)
        cristal(m, "lueur", (0, -2.45, 8.6), (0, .15, 1), .7, .15)
        cristal(m, "glace", (0, -2.0, 8.5), (0, .5, .8), .6, .14)
    with m.art("Machoire"):
        # barbe de cristaux
        for x, y, z, h, r in ((0, -3.55, 7.15, .95, .15), (0, -2.95, 7.2, 1.35, .2), (.24, -3.2, 7.2, .8, .13), (-.24, -3.2, 7.2, .8, .13), (.3, -2.55, 7.3, 1.0, .15), (-.3, -2.55, 7.3, 1.0, .15), (0, -2.45, 7.3, .85, .16)):
            cristal(m, "lueur" if h > .9 else "glace", (x, y, z), (x * .4, .3, -1), h, r, n=5)


def ailes(m):
    with m.miroir():
        m.pivot2("Aile", (.85, -.6, 4.6))
        m.pivot2("BoutAile", (3.3, .1, 7.3))
        e, k, w = V((.85, -.6, 4.6)), V((3.3, .1, 7.3)), V((4.5, -.1, 8.5))
        T = [V((8.3, .5, 9.2)), V((8.0, 1.0, 6.7)), V((6.2, 1.35, 4.9)), V((4.1, 1.4, 3.9))]
        y = V((0, .05, 0))
        creux = lambda a, b, c: (a + b) / 2 * .72 + c * .28
        with m.art("AileG"):
            tube(m, "bleu", [e, e.lerp(k, .5) + V((0, -.1, .2)), k], [.32, .25, .2], n=8)
            m.plaque("membrane_claire", [e + y, k + y, T[3] + y, creux(T[3], V((1.5, 1.0, 3.6)), k) + y, V((1.0, .9, 3.8))], .07)
            cristal(m, "glace", k, (.1, .4, 1), .65, .15)
        with m.art("BoutAileG"):
            tube(m, "bleu", [k, w], [.21, .19], n=8)
            m.bloc("bleu", w, (.27, .24, .27), n=7)
            m.griffe("ivoire", w + V((0, -.1, .15)), (-.1, -.6, .8), .65, .14)
            for i, t in enumerate(T):
                mil = w.lerp(t, .5) + V((0, -.05, .28 if i < 2 else .1))
                tube(m, "bleu", [w, mil, t], [.16, .1, .035], n=6)
                m.griffe("ivoire", t, (t - mil), .35, .06)
            prec = [w] + T
            for i in range(3):
                a, b = T[i], T[i + 1]
                m.plaque("membrane" if i % 2 == 0 else "membrane_claire", [w + y, w.lerp(a, .55) + y, a + y, creux(a, b, w) + y, b + y], .06)
                tube(m, "glace", [a, creux(a, b, w), b], .045, n=3)
            m.plaque("membrane", [w + y * 1.3, T[3] + y * 1.3, k + y * 1.3], .06)


def grossir(m, arts, c, k):
    for (a, _), bm in m.groupes.items():
        if a in arts:
            for v in bm.verts:
                v.co = c + (v.co - c) * k
    for a in arts:
        if a in m.pivots:
            m.pivots[a] = c + (m.pivots[a] - c) * k
    m._ouverts = [((a, q, [c + (p - c) * k for p in pts] if a in arts else pts), mir) for (a, q, pts), mir in m.__dict__.get("_ouverts", [])]


def modele(m):
    m.pivot("Racine", (0, 0, 0))
    m.pivot("Corps", (0, 0, 3.6))
    corps(m)
    pattes_arriere(m)
    queue(m)
    tete(m)
    ailes(m)
    m.fermer()
    grossir(m, ("Tete", "Machoire"), V((0, -1.95, 7.7)), 1.22)


THEME = "glace"
JEU = {"m1": "morsure", "allure": "glissant", "cone": {"variante": "souffle", "effet": "gel"}, "charge": {"variante": "plongeon", "effet": "gel"}}
