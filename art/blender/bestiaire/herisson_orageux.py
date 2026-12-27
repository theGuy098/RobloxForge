"""Hérisson orageux (fiche 60) : boule violette hérissée de piquants à pointes lumineuses, visage crème, grands yeux bleus, oreilles rondes."""
from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "herisson_orageux", "Quadrupede", 4, 4300, "commun"
ARTICULATIONS_EN_PLUS = {}
MATIERES = {
    "dos": {"hex": "#4C3A63", "matiere": "poil"},
    "epine": {"hex": "#5A4678", "matiere": "peau"},
    "epine_s": {"hex": "#3A2B50", "matiere": "peau"},
    "pointe": {"hex": "#FFE13B", "matiere": "lueur"},
    "creme": {"hex": "#F0D6B5", "matiere": "peau"},
    "creme_s": {"hex": "#D9BA95", "matiere": "peau"},
    "rose": {"hex": "#F27A93", "matiere": "peau"},
    "sombre": {"hex": "#2A2036", "matiere": "peau"},
    "iris": {"hex": "#62D9FF", "matiere": "lueur"},
    "blanc": {"hex": "#FFFFFF", "matiere": "lueur"},
}
C = V((0, .35, 1.6))
R = V((1.35, 1.55, 1.25))


def epine(m, a, b, long_, r, role):
    """a : angle autour de l'axe avant-arrière (0 = sommet), b : angle vers l'arrière (90 = plein arrière)."""
    a, b = math.radians(a), math.radians(b)
    d = V((math.sin(a) * math.cos(b), math.sin(b), math.cos(a) * math.cos(b)))
    p = C + V((d.x * R.x, d.y * R.y, d.z * R.z))
    n = V((d.x / R.x, d.y / R.y, d.z / R.z)).normalized()
    n = (n + V((0, 1.15, .05))).normalized()
    long_ *= 1.55
    r *= .76
    base, col, bout = p - n * .2, p + n * long_ * .66, p + n * long_
    cote = n.orthogonal()
    m.loft([(base, r * .8, r * .8), (p + n * long_ * .18, r, r), (col, r * .46, r * .46)], role, n=6, debut="rien", fin="rien", cote=cote)
    m.loft([(col, r * .47, r * .47), (bout, 0, 0)], "pointe", n=6, debut="rien", fin="pointe", cote=cote)


def eclair(m, a, b):
    a, b = math.radians(a), math.radians(b)
    d = V((math.sin(a) * math.cos(b), math.sin(b), math.cos(a) * math.cos(b)))
    p = C + V((d.x * R.x, d.y * R.y, d.z * R.z))
    n = (d + V((0, .5, .1))).normalized()
    t = n.orthogonal().normalized()
    tube(m, "pointe", [p, p + n * .55 + t * .2, p + n * .85 - t * .14, p + n * 1.25 + t * .14, p + n * 1.6], [.055, .05, .045, .035, .008], n=4)


def modele(m):
    pivots_quadrupede(m, (0, .9, 1.05), (0, .3, 1.2), (0, -.3, 1.2), (0, -.85, 1.35), (0, -1.15, 1.45), (0, -1.6, 1.0), (0, 1.75, .95), (0, 2.05, .85))
    m.pivot("Racine", (0, 0, 0))
    jambe_avant(m, (.72, -.7, 1.0), (.86, -.82, .58), (.88, -.95, .26), (.36, .3, .26), ("creme", "creme", "creme"), (.3, .44, .26, .07), griffes="creme_s")
    jambe_arriere(m, (.82, .95, 1.05), (.98, .72, .68), (.98, 1.12, .42), (.94, .95, .22), (.46, .34, .26, .25), ("creme", "creme", "creme"),
                  (.3, .44, .24, .07), griffes="creme_s")
    arts = ["Bassin", "Colonne", "Poitrine"]
    L(m, [(C + V((0, 1.55, -.3)), .45, .42), (C + V((0, .95, -.05)), 1.22, 1.1), (C + V((0, .2, .05)), 1.38, 1.24), (C + V((0, -.6, -.05)), 1.22, 1.1),
          (C + V((0, -1.25, -.2)), .8, .75)], lambda f: "creme" if f.h < -.55 else "dos", n=16, arts=["Bassin", "Bassin", "Colonne", "Poitrine"],
      cote=(1, 0, 0))
    with m.art("Queue1"):
        L(m, [((0, 1.7, 1.0), .28, .26), ((0, 2.05, .87), .18, .17)], "creme", n=8)
    with m.art("Queue2"):
        L(m, [((0, 2.05, .87), .18, .17), ((0, 2.45, .8), .02, .02)], "creme_s", n=8, debut="rien", fin="pointe")
    # piquants en rangs, de la frange du front jusqu'au bas du dos
    rangs = ((-30, (-78, -52, -26, 0, 26, 52, 78), .80), (-8, (-92, -66, -40, -13, 13, 40, 66, 92), .95),
             (14, (-105, -80, -53, -27, 0, 27, 53, 80, 105), 1.02), (36, (-112, -82, -50, -17, 17, 50, 82, 112), 1.02),
             (58, (-105, -68, -34, 0, 34, 68, 105), .95), (80, (-80, -35, 15, 60), .8))
    for i, (b, angles, lg) in enumerate(rangs):
        art = "Poitrine" if b < 10 else "Colonne" if b < 40 else "Bassin"
        with m.art(art):
            for k, a in enumerate(angles):
                epine(m, a, b, lg * (1 + .08 * hasard(i, k)), .29, ("epine", "epine_s")[(i + k) % 2])
    with m.art("Cou"):
        L(m, [((0, -.8, 1.4), .8, .7), ((0, -1.15, 1.45), .72, .66)], "creme", n=8, debut="rien", fin="rien")
    with m.art("Poitrine"):
        for a, b in ((-60, 25), (58, 12)):
            eclair(m, a, b)
    with m.art("Colonne"):
        for a, b in ((-25, 40), (82, 35), (20, 50)):
            eclair(m, a, b)
    with m.art("Bassin"):
        for a, b in ((-85, 55), (45, 70)):
            eclair(m, a, b)
    with m.art("Tete"):
        for x, y, z, lg, l in ((0, -1.88, 2.34, .78, .15), (-.27, -1.8, 2.36, .46, .13), (.27, -1.8, 2.36, .46, .13), (-.52, -1.66, 2.34, .34, .13),
                               (.52, -1.66, 2.34, .34, .13)):
            base, bout = V((x * 1.4, y + .65, z + .16)), V((x * .7, y - .28, z - lg * .68))
            mil = V((x, y - .05, z + .02))
            m.loft([(base, l * .9, l * .5), (mil, l, l * .42), (bout, 0, 0)], "epine", n=6, debut="rien", fin="pointe", cote=(1, 0, 0))
        T = V((0, -1.28, 1.5))
        L(m, [(T + V((0, .35, .05)), .75, .72), (T + V((0, -.05, .06)), .93, .84), (T + V((0, -.45, -.02)), .80, .66), (T + V((0, -.72, -.22)), .36, .29),
              (T + V((0, -.94, -.25)), .11, .1)], "creme", n=16, cote=(1, 0, 0))
        m.bloc("sombre", T + V((0, -.98, -.22)), (.16, .12, .11), n=10)
        m.bloc("blanc", T + V((.05, -1.09, -.16)), (.04, .025, .03), n=5, k=1)
        for s in (1, -1):
            p, n = sur_peau(m, (s * 1.2, -5, 1.9), (-s * .24, 1, -.05))
            n = (n + V((0, -1, 0))).normalized()
            u = V((0, 0, 1)) - n * n.z
            u.normalize()
            v = u.cross(n)
            if v.x * s < 0:
                v = -v                                                   # v : vers l'extérieur
            v = (v + u * .28).normalized()
            w = n.cross(v).normalized()
            if w.z < 0:
                w = -w
            for role, l, h, av in (("sombre", .21, .17, .03), ("iris", .165, .135, .07), ("sombre", .08, .1, .11)):
                pts = [p + n * av + v * math.cos(k / 14 * math.tau) * l + w * math.sin(k / 14 * math.tau) * h * abs(math.sin(k / 14 * math.tau)) ** -.15
                       if k % 7 else p + n * av + v * math.cos(k / 14 * math.tau) * l * 1.12 for k in range(14)]
                for k in range(14):
                    face(m, role, [pts[k], pts[(k + 1) % 14], p + n * (av + .05)], n)
            m.bloc("blanc", p + n * .17 + V((s * -.02 + .03, 0, .05)), (.042, .025, .042), n=7)
            # paupière haute, plus basse côté nez
            tube(m, "creme_s", [p + n * .1 - v * .27 + w * .11, p + n * .17 + w * .18, p + n * .1 + v * .28 + w * .17], [.04, .075, .045], n=5)
            # oreille ronde
            o = V((s * .88, -1.22, 2.22))
            av = V((s * .25, -1, .05)).normalized()
            revolution(m, ["creme_s", "creme", "creme", "rose", "rose"], [(0, -.07), (.18, -.04), (.22, .025), (.165, .07), (.1, .035), (0, .02)], n=14, axe=av, centre=o)
        pts = [sur_peau(m, (x, -6, z), (0, 1, 0)) for x, z in ((-.2, 1.07), (-.09, 1.01), (0, 1.05), (.09, 1.01), (.2, 1.07))]
        tube(m, "sombre", [p + n * .025 for p, n in pts if p is not None], .028, n=5)
    with m.art("Machoire"):
        L(m, [((0, -1.55, .99), .42, .18), ((0, -1.95, .99), .28, .12), ((0, -2.2, 1.09), .13, .07)], "creme_s", n=10, cote=(1, 0, 0))


THEME = "foudre"
JEU = {"m1": "morsure", "allure": "trot", "cone": {"variante": "onde", "effet": "etourdit"}, "charge": {"variante": "roulade"}}
