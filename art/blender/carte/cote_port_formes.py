"""Composants de bord de mer partagés par les modèles cote_port : fenêtres, portes, lanternes, lucarnes, palans, filets, tonneaux...

Tout se pose dans le repère d'une façade (x le long du mur, dehors vers -Y, z vers le haut).
"""
import functools
import math

from mathutils import Matrix, Vector

from cote_port_outils import PI, TAU, lerp, rot

LARG_PORTE, HAUT_PORTE = 4.6, 8.6


def proche(fn):
    """Menu détail : absent de la version lointaine."""
    @functools.wraps(fn)
    def f(a, *k, **o):
        return None if a.loin else fn(a, *k, **o)
    return f


def arc_pts(x0, x1, z, fl, n):
    """Points d'un arc surbaissé de (x0, z) à (x1, z), flèche fl."""
    c, r = (x0 + x1) / 2, (x1 - x0) / 2
    return [(c - r * math.cos(PI * i / n), z + fl * math.sin(PI * i / n)) for i in range(n + 1)]


# -- ouvertures ------------------------------------------------------------------------------------


def fenetre(a, x, z, l, h, arc=0.0, y=0.0, prof=0.7, vitre="Glow", cadre="Wood", volets=None, ouvert=1.0, appui="Stone",
            tour="Stone", carreaux=(2, 3), fleurs=False):
    """Fenêtre centrée en x, bas en z. Le trou du mur est à prévoir dans `mur`. volets = pièce ; ouvert 0..1 (0 = fermés)."""
    x0, x1, n = x - l / 2, x + l / 2, (6 if a.d else 3)
    yv = y + prof * 0.72 if not a.loin else y - 0.06
    haut = arc_pts(x0, x1, z + h, arc, n) if arc else [(x0, z + h), (x1, z + h)]
    a.face(vitre, [(x0, yv, z), (x1, yv, z)] + [(p, yv, q) for p, q in reversed(haut)], (0, -1, 0))
    if a.loin:
        return
    if a.d:
        b = 0.24
        for s in (-1, 1):                                           # dormant et petits bois
            a.boite(cadre, (x + s * (l / 2 - b / 2), yv - 0.14, z + h / 2), (b, 0.28, h), sans="y+ z- z+")
        a.boite(cadre, (x, yv - 0.14, z + b / 2), (l - 2 * b, 0.28, b), sans="y+ x- x+")
        a.boite(cadre, (x, yv - 0.14, z + h - b / 2), (l - 2 * b, 0.28, b), sans="y+ x- x+")
        nx, nz = carreaux
        for i in range(1, nx):
            xi = x0 + l * i / nx
            zt = z + h + (arc * math.sqrt(max(0, 1 - ((xi - x) / (l / 2)) ** 2)) if arc else 0)
            a.boite(cadre, (xi, yv - 0.1, (z + zt) / 2), (0.17, 0.2, zt - z - 0.1), sans="y+ z- z+")
        for i in range(1, nz + (1 if arc else 0)):
            a.boite(cadre, (x, yv - 0.08, z + h * i / nz), (l - 2 * b, 0.16, 0.14), sans="y+ x- x+")
    else:
        a.face(cadre, [(x - 0.15, yv - 0.05, z), (x + 0.15, yv - 0.05, z), (x + 0.15, yv - 0.05, z + h), (x - 0.15, yv - 0.05, z + h)], (0, -1, 0))
        a.face(cadre, [(x0, yv - 0.05, z + h * .5), (x1, yv - 0.05, z + h * .5), (x1, yv - 0.05, z + h * .5 + .3), (x0, yv - 0.05, z + h * .5 + .3)], (0, -1, 0))
    if tour and a.d:                                                # encadrement harpé
        nb = max(2, round(h / 1.35))
        for s in (-1, 1):
            for i in range(nb):
                lg = 0.95 if i % 2 else 0.6
                a.boite(tour, (x + s * (l / 2 + lg / 2), y - 0.12, z + h * (i + 0.5) / nb), (lg, 0.26, h / nb - 0.07), j=0.02, sans="y+")
        if arc:
            m = 5
            pin, pex = arc_pts(x0, x1, z + h, arc, m), arc_pts(x0 - 0.8, x1 + 0.8, z + h, arc + 0.85, m)
            for i in range(m):
                e = 0.22 + (0.12 if i == m // 2 else 0)
                q = [pin[i], pin[i + 1], pex[i + 1], pex[i]]
                g = (sum(p for p, _ in q) / 4, sum(k for _, k in q) / 4)
                q = [(lerp(p, g[0], 0.03), lerp(k, g[1], 0.03)) for p, k in q]
                a.extrude(tour, [(p, y, k) for p, k in q], (0, -e, 0), (False, True))
        else:
            a.boite(tour, (x, y - 0.14, z + h + 0.42), (l + 1.7, 0.3, 0.84), sans="y+", haut=(l + 2.0, 0.3))
    if appui:
        a.boite(appui, (x, y - 0.32, z - 0.2), (l + 1.2, 0.75, 0.4), j=0.02, sans="y+" if a.d else "y+ x- x+ z-")
    if volets:
        lv = l / 2 + 0.05
        for s in (-1, 1):
            with a.at(x + s * (l / 2 + 0.04), y - 0.16, z, rz=-s * (8 + 172 * (1 - ouvert))):
                # repère du volet : gond en x = 0, le vantail part vers l'extérieur de la fenêtre
                hh = h + (arc * 0.35 if arc else 0)
                if a.d:
                    for i in range(3):
                        a.boite(volets, (s * lv * (i + 0.5) / 3, -0.05, hh / 2), (lv / 3 - 0.06, 0.16, hh - 0.1 * (i % 2)), j=0.015)
                    for k in (0.2, 0.8):
                        a.boite(volets, (s * lv / 2, -0.17, hh * k), (lv * 0.92, 0.1, 0.34), sans="y+")
                else:
                    a.boite(volets, (s * lv / 2, -0.05, hh / 2), (lv, 0.16, hh), sans="y+ z- z+")
    if fleurs and a.d:
        a.boite("Wood", (x, y - 0.75, z + 0.15), (l * 0.9, 0.7, 0.6), j=0.03)
        for i in range(9):
            q = Vector((x + a.u(-l * .42, l * .42), y - 0.75 + a.u(-.3, .3), z + 0.4))
            t = q + Vector((a.u(-.4, .4), a.u(-.5, .1), a.u(0.4, 0.9)))
            a.deux("Moss" if "Moss" in a.bms else "Accent", [q, q + Vector((0.25, 0, 0.3)), t, q + Vector((-0.2, 0.05, 0.35))])


def vantail(a, l, h, pp="WoodB", fer="Trim", arc=0.0, planches=5):
    """Vantail de porte dans son repère : gond en x = 0, s'étend vers x > 0, face vers -Y."""
    if not a.d:
        a.boite(pp, (l / 2, 0, h / 2), (l, 0.3, h), sans="z-")
        return
    for i in range(planches):
        xm = l * (i + 0.5) / planches
        hh = h + (arc * math.sqrt(max(0, 1 - ((xm - l / 2) / (l / 2)) ** 2)) if arc else 0)
        a.boite(pp, (xm, 0, hh / 2 + 0.05), (l / planches - 0.06, 0.32, hh - 0.1), j=0.02)
    for k in (0.16, 0.8):                                           # pentures à enroulement
        a.boite(fer, (l * 0.42, -0.2, h * k), (l * 0.84, 0.1, 0.3), sans="y+", haut=(l * 0.84, 0.1))
        a.revol(fer, (l * 0.86, -0.15, h * k), [(0.34, 0), (0.34, 0.1), (0.0, 0.16)], 8, rot(90))
        a.clous(fer, [(l * q, -0.25, h * k) for q in (0.1, 0.35, 0.6)], (0, -1, 0))
    a.tube(fer, [(l * 0.84 + 0.3 * math.cos(t * TAU / 8), -0.28, h * 0.46 + 0.3 * math.sin(t * TAU / 8)) for t in range(8)], 0.06, 4, ferme=True)
    a.boite(fer, (l * 0.84, -0.2, h * 0.5), (0.5, 0.1, 0.9), sans="y+")


def porte(a, x, z=0.0, l=LARG_PORTE, h=HAUT_PORTE, arc=0.0, y=0.0, prof=0.8, ouvert=0.0, pp="WoodB", fer="Trim", tour="Stone", marche=True,
          enreg=False):
    """Porte dans un trou de mur prévu. ouvert = angle en degrés vers l'intérieur. enreg : l'écrit dans le manifeste."""
    if a.loin:
        a.face(pp, [(x - l / 2, y - 0.06, z), (x + l / 2, y - 0.06, z), (x + l / 2, y - 0.06, z + h + arc / 2), (x - l / 2, y - 0.06, z + h + arc / 2)], (0, -1, 0))
        return
    with a.at(x - l / 2, y + prof * 0.75, z, rz=ouvert):
        vantail(a, l, h, pp, fer, arc)
    if tour and a.d:
        nb = 6
        for s in (-1, 1):
            for i in range(nb):
                lg = 1.25 if i % 2 else 0.8
                a.boite(tour, (x + s * (l / 2 + lg / 2), y - 0.16, z + h * (i + 0.5) / nb), (lg, 0.34, h / nb - 0.08), j=0.03, sans="y+")
        if arc:
            m = 7
            pin, pex = arc_pts(x - l / 2, x + l / 2, z + h, arc, m), arc_pts(x - l / 2 - 1.1, x + l / 2 + 1.1, z + h, arc + 1.15, m)
            for i in range(m):
                q = [pin[i], pin[i + 1], pex[i + 1], pex[i]]
                g = (sum(p for p, _ in q) / 4, sum(k for _, k in q) / 4)
                a.extrude(tour, [(lerp(p, g[0], 0.03), y, lerp(k, g[1], 0.03)) for p, k in q], (0, -0.32 - (0.2 if i == 3 else 0), 0), (False, True))
        else:
            a.boite(tour, (x, y - 0.2, z + h + 0.55), (l + 2.6, 0.42, 1.1), sans="y+", haut=(l + 3.0, 0.42))
    if marche:
        a.boite(tour or "Stone", (x, y - 1.0, z + 0.25), (l + 2.2, 2.4, 0.5), j=0.05, sans="z-")
    if enreg:
        w = a.T @ Vector((x, y - 2.5, z))
        a.porte = {"pos": [round(v, 2) for v in w], "largeur": l, "hauteur": h, "regard": "-Y"}


# -- lumières, enseignes ----------------------------------------------------------------------------


@proche
def lanterne(a, x, y, z, e=1.0, fer="Trim", toit="Accent", feu=True, n=6):
    """Fanal de cuivre à six vitres, suspendu par le haut en (x, y, z). Environ 2 studs de haut à l'échelle 1."""
    with a.at(x, y, z, e=e):
        a.revol(toit, (0, 0, -0.95), [(0.72, 0), (0.70, 0.14), (0.42, 0.42), (0.20, 0.60), (0.20, 0.72), (0.0, 0.86)], n)
        a.revol("Glow", (0, 0, -1.95), [(0.34, 0), (0.50, 0.18), (0.50, 0.95), (0.40, 1.02)], n)
        a.revol(toit, (0, 0, -2.2), [(0.0, 0), (0.30, 0.05), (0.60, 0.2), (0.62, 0.32)], n)
        if a.d:
            for i in range(n):
                t = TAU * i / n
                c, s = 0.57 * math.cos(t), 0.57 * math.sin(t)
                a.poutre(fer, (c, s, -1.95), (c, s, -0.92), 0.09)
            a.tube(fer, [(0.18 * math.cos(k * TAU / 6), 0, 0.05 + 0.18 * math.sin(k * TAU / 6)) for k in range(6)], 0.04, 4, ferme=True)
        if feu:
            a.point("fanal", "feu", 0, 0, -1.5, portee=round(24 * e), couleur=[255, 176, 84])


@proche
def potence(a, x, y, z, lg=2.6, e=1.0, fer="Trim", toit="Accent"):
    """Lanterne de mur sur potence à volute ; (x, y, z) = attache au mur."""
    a.boite(fer, (x, y - 0.08, z - 0.3), (0.4, 0.16, 2.0), sans="y+")
    a.tube(fer, [(x, y, z), (x, y - lg, z + 0.1), (x, y - lg - 0.25, z + 0.35)], 0.09, 5)
    if a.d:
        a.tube(fer, [(x, y - 0.05, z - 1.1), (x, y - lg * 0.35, z - 0.95), (x, y - lg * 0.62, z - 0.5), (x, y - lg * 0.7, z)], 0.07, 4)
        pts = [(x, y - lg * 0.36 + 0.34 * (1 - k / 14) * math.cos(k * 0.62), z - 0.38 + 0.34 * (1 - k / 14) * math.sin(k * 0.62)) for k in range(11)]
        a.tube(fer, pts, 0.05, 4)
    lanterne(a, x, y - lg, z - 0.05, e, fer, toit)


@proche
def enseigne(a, x, y, z, dessin, lg=3.6, l=3.0, h=2.4, fer="Trim", fond="WoodB", motif="Accent"):
    """Enseigne pendue à une potence, perpendiculaire au mur. dessin(a) trace le motif dans un repère (u, 0, v) centré, épaisseur 1."""
    a.tube(fer, [(x, y, z), (x, y - lg, z)], 0.1, 5)
    a.tube(fer, [(x, y, z + 1.5), (x, y - lg * 0.55, z + 0.75), (x, y - lg * 0.92, z)], 0.07, 4)
    cy = y - lg * 0.52
    for s in (-1, 1):
        a.tube(fer, [(x, cy + s * l * 0.36, z), (x, cy + s * l * 0.36, z - 0.55)], 0.045, 4)
    with a.at(x, cy, z - 0.5 - h / 2, rz=90):
        pl = [(-l / 2, h * 0.36), (-l * 0.36, h / 2), (l * 0.36, h / 2), (l / 2, h * 0.36), (l * 0.44, -h * 0.34), (0, -h / 2), (-l * 0.44, -h * 0.34)]
        a.extrude(fond, [(u, 0.13, v) for u, v in pl], (0, -0.26, 0))
        for s in (-1, 1):
            with a.at(0, 0, 0, rz=0 if s > 0 else 180):
                if a.d:
                    for i in range(7):
                        (u0, v0), (u1, v1) = pl[i], pl[(i + 1) % 7]
                        a.poutre(motif, (u0 * .97, -0.17, v0 * .97), (u1 * .97, -0.17, v1 * .97), 0.12, 0.14, haut=(0, 1, 0))
                with a.at(0, -0.15, 0):
                    dessin(a)


def motif_poisson(a, p="Accent"):
    c = [(-1.05, 0.0), (-0.6, 0.42), (0.05, 0.48), (0.62, 0.14), (1.05, 0.5), (0.92, 0.0), (1.05, -0.46), (0.62, -0.1), (0.05, -0.38), (-0.6, -0.32)]
    a.extrude(p, [(u, 0, v) for u, v in c], (0, -0.14, 0), (False, True))


def motif_ancre(a, p="Accent"):
    a.boite(p, (0, -0.07, 0.05), (0.2, 0.14, 1.3), sans="y+")
    a.boite(p, (0, -0.07, 0.42), (0.9, 0.14, 0.18), sans="y+")
    a.tube(p, [(0.78 * math.cos(t), -0.07, -0.05 + 0.62 * math.sin(t)) for t in [PI + PI * i / 6 for i in range(7)]], 0.1, 4)
    a.tube(p, [(0.17 * math.cos(k * TAU / 6), -0.07, 0.82 + 0.17 * math.sin(k * TAU / 6)) for k in range(6)], 0.06, 4, ferme=True)


def motif_chope(a, p="Accent"):
    a.extrude(p, [(-0.55, 0, -0.6), (0.4, 0, -0.6), (0.48, 0, 0.45), (-0.62, 0, 0.45)], (0, -0.14, 0), (False, True))
    a.tube(p, [(0.42, -0.07, 0.25), (0.85, -0.07, 0.2), (0.85, -0.07, -0.3), (0.42, -0.07, -0.4)], 0.08, 4)
    for u in (-0.42, -0.1, 0.22):
        a.revol("Sail", (u, -0.08, 0.5), [(0.24, -0.1), (0.24, 0.1), (0.1, 0.24)], 6)


def motif_cle(a, p="Accent"):
    a.tube(p, [(-0.55 + 0.3 * math.cos(k * TAU / 8), -0.07, 0.3 * math.sin(k * TAU / 8)) for k in range(8)], 0.09, 4, ferme=True)
    a.boite(p, (0.35, -0.07, 0), (1.2, 0.14, 0.18), sans="y+")
    for u in (0.55, 0.85):
        a.boite(p, (u, -0.07, -0.28), (0.16, 0.14, 0.42), sans="y+")


# -- toits ------------------------------------------------------------------------------------------


def lucarne(a, x, y, z, l=4.0, h=4.6, prof=5.0, pente=0.9, toit="Roof", bois="Wood", forme="pignon", vitre="Glow"):
    """Lucarne : devant en y, s'enfonce de prof dans le toit ; z = bas."""
    ha = z + h
    a.mur(bois if forme != "cuivre" else "Accent", x - l / 2, x + l / 2, [(x - l / 2, ha), (x, ha + (l / 2 * pente if forme == "pignon" else 0)), (x + l / 2, ha)], 0.4,
          [(x - l * 0.3, x + l * 0.3, z + 0.7, ha - 0.5)], z0=z, y=y, dos=False, dessus=False, bouts=False)
    fenetre(a, x, z + 0.7, l * 0.6, h - 1.2, y=y, prof=0.4, tour=None, appui=bois, vitre=vitre, carreaux=(2, 2))
    for s in (-1, 1):                                               # jouées en essentes
        q = [(x + s * l / 2, y, z), (x + s * l / 2, y + prof, z), (x + s * l / 2, y + prof, ha), (x + s * l / 2, y, ha)]
        a.face(toit, q, (s, 0, 0))
        if a.d:
            a.boite(bois, (x + s * l / 2, y - 0.08, z + h / 2), (0.36, 0.4, h), sans="z-")
    d = 0.7
    if forme == "pignon":
        zf = ha + l / 2 * pente
        for s in (-1, 1):
            e, f = (x + s * (l / 2 + d), y - d, ha - d * pente), (x + s * (l / 2 + d), y + prof, ha - d * pente)
            g, k = (x, y + prof, zf), (x, y - d, zf)
            a.pan(toit, *((e, f, g, k) if s > 0 else (f, e, k, g)), rang=1.0, larg=1.2, ep=0.16, sous=0.2)
        a.boite("Accent", (x, y + prof / 2 - d / 2, zf + 0.12), (0.5, prof + d, 0.3), haut=(0.2, prof + d))
    else:                                                           # capote bombée en cuivre
        n = 8 if a.d else 4
        sec = [(x + (l / 2 + 0.4) * math.cos(PI * i / n), ha + (l * 0.42) * math.sin(PI * i / n)) for i in range(n + 1)]
        for yy, ep in ((y - 0.6, 0),):
            a.extrude("Accent", [(p, yy, q) for p, q in sec], (0, prof + 0.6, 0), (True, False))
        a.extrude("Accent", [(x + (l / 2 + 0.6) * math.cos(PI * i / n), y - 0.75, ha - 0.05 + (l * 0.42 + 0.22) * math.sin(PI * i / n)) for i in range(n + 1)], (0, 0.35, 0))


def cheminee(a, x, y, z, h, l=2.6, p=2.0, pots=2, pierre="Stone", fume=False):
    a.boite(pierre, (x, y, z + h / 2), (l, p, h), haut=(l * 0.92, p * 0.92), sans="z- z+")
    a.boite(pierre, (x, y, z + h + 0.18), (l + 0.5, p + 0.5, 0.36))
    a.boite(pierre, (x, y, z + h + 0.5), (l + 0.1, p + 0.1, 0.3), sans="z-")
    if a.d:
        a.boite(pierre, (x, y, z + h * 0.68), (l + 0.22, p + 0.22, 0.24))
    for i in range(pots):
        xx = x + (i - (pots - 1) / 2) * l * 0.44
        a.revol("Accent", (xx, y, z + h + 0.6), [(0.42, 0), (0.34, 0.9), (0.44, 1.0), (0.44, 1.15), (0.30, 1.15), (0.28, 0.7)], 7)
    if fume:
        a.point("fumee", "fumee", x, y, z + h + 1.8)


def rives(a, prof, y, p="Wood", l=0.35, h=0.95, decoupe=0.0):
    """Planches de rive le long d'un profil de pignon [(x, z)], en façade à y."""
    for (x0, z0), (x1, z1) in zip(prof, prof[1:]):
        a.poutre(p, (x0, y, z0), (x1, y, z1), l, h, haut=(0, 0, 1))


@proche
def gouttiere(a, x, y0, z0, z1, p="Accent"):
    """Descente de cuivre avec cuvette et colliers."""
    a.tube(p, [(x, y0 - 0.32, z1), (x, y0 - 0.32, z0 + 0.8), (x, y0 - 0.9, z0 + 0.3)], 0.2, 6)
    a.boite(p, (x, y0 - 0.36, z1 + 0.25), (0.9, 0.7, 0.8), haut=(1.2, 0.9))
    if a.d:
        for k in (0.2, 0.5, 0.8):
            a.boite(p, (x, y0 - 0.2, lerp(z0, z1, k)), (0.62, 0.4, 0.2), sans="y+")


def colombage(a, x0, x1, z0, z1, y, poteaux, croix=(), decharge=(), p="Wood", s=0.75, ep=0.3, traverses=()):
    """Pans de bois en relief : sablières, poteaux, croix de Saint-André (paires de x), décharges (x bas, x haut)."""
    def b(q0, q1, l=s):
        v = Vector((q1[0] - q0[0], 0, q1[1] - q0[1])).normalized()
        w = Vector((-v.z, 0, v.x)) * l / 2
        A_, B_ = Vector((q0[0], y, q0[1])), Vector((q1[0], y, q1[1]))
        u = a.u(-0.04, 0.04)
        a.extrude(p, [A_ + w, B_ + w * (1 + u), B_ - w, A_ - w * (1 - u)], (0, -ep, 0), (False, True))
    b((x0, z0 + s / 2), (x1, z0 + s / 2))
    b((x0, z1 - s / 2), (x1, z1 - s / 2))
    for x in poteaux:
        b((x, z0 + s), (x, z1 - s))
    for u, v in croix:
        if a.d:
            b((u, z0 + s), (v, z1 - s), s * 0.75)
            b((v, z0 + s), (u, z1 - s), s * 0.75)
    for u, v in decharge:
        b((u, z0 + s), (v, z1 - s), s * 0.8)
    for u, v, z in traverses:
        b((u, z), (v, z), s * 0.8)


@proche
def corbeaux(a, xs, y, z, av, p="Wood", l=0.8, h=1.5):
    """Consoles sculptées sous un encorbellement : y = mur du dessous, av = avancée."""
    for x in xs:
        c = [(y, z), (y - av - 0.35, z), (y - av - 0.35, z - 0.35), (y - av * 0.55, z - h * 0.5), (y - 0.25, z - h)] if a.d else [(y, z), (y - av - 0.3, z), (y - 0.2, z - h)]
        c.append((y, z - h))
        a.extrude(p, [(x - l / 2, u, v) for u, v in c], (l, 0, 0))


@proche
def tirants(a, pts, y, p="Trim", s=1.1):
    """Ancres de fer en X qui tiennent les planchers."""
    if not a.d:
        return
    for x, z in pts:
        for k in (-1, 1):
            a.poutre(p, (x - k * s / 2, y - 0.1, z - s), (x + k * s / 2, y - 0.1, z + s), 0.2, 0.2, haut=(0, 1, 0))


# -- cordages, palans, filets -----------------------------------------------------------------------


@proche
def corde(a, p0, p1, mou=0.0, r=0.09, n=8, p="Rope"):
    p0, p1 = Vector(p0), Vector(p1)
    n = n if mou else 1
    a.tube(p, [p0.lerp(p1, i / n) - Vector((0, 0, mou * 4 * (i / n) * (1 - i / n))) for i in range(n + 1)], r, 4, bouts=False)


@proche
def glene(a, x, y, z, r=1.0, tours=4, ep=0.12, p="Rope"):
    """Cordage lové à plat."""
    if not a.d:
        a.revol(p, (x, y, z), [(r, 0), (r, ep * 3), (r * 0.6, ep * 3.4)], 8)
        return
    n = 12
    pts = []
    for i in range(tours * n + 1):
        t = i / n
        q = r * (1 - 0.10 * (t % 2)) * (1 - 0.05 * t)
        pts.append((x + q * math.cos(t * TAU), y + q * math.sin(t * TAU), z + ep * (0.9 + 1.5 * t * 0.75)))
    a.tube(p, pts, ep, 4)


@proche
def poulie(a, x, y, z, r=0.5, bois="Wood", fer="Trim", ax="y"):
    """Poulie à caisse de bois, réa visible, estrope de fer ; (x, y, z) = centre."""
    m = rot(90) if ax == "y" else rot(0, 90)
    for s in (-1, 1):
        a.revol(bois, Vector((x, y, z)) + m @ Vector((0, 0, s * r * 0.42 - 0.08)), [(r * 0.85, 0), (r, 0.05), (r, 0.12), (r * 0.8, 0.18)], 10, m)
    a.revol(fer, Vector((x, y, z)) + m @ Vector((0, 0, -r * 0.3)), [(r * 0.72, 0), (r * 0.55, r * 0.3), (r * 0.72, r * 0.6)], 10, m)
    a.tube(fer, [(x, y, z + r * 0.9), (x, y, z + r * 1.6)], 0.07, 4)


@proche
def croc(a, x, y, z, e=1.0, p="Trim"):
    pts = [(0, 0), (0, -0.5), (0.35, -0.9), (0.3, -1.4), (-0.1, -1.6), (-0.5, -1.35), (-0.5, -1.0)]
    a.tube(p, [(x + u * e, y, z + v * e) for u, v in pts], lambda t: 0.13 * e * (1 - 0.6 * t * t), 5)


@proche
def filet(a, coins, nu, nv, creux=0.8, l=0.09, p="Rope", bord=0.1, flotteurs=0, bruit=0.0):
    """Filet entre quatre coins (haut gauche, haut droit, bas droit, bas gauche) : mailles en rubans, ralingue, flotteurs de liège."""
    a0, b0, c0, d0 = map(Vector, coins)
    nrm = (b0 - a0).cross(d0 - a0).normalized()
    if not a.d:
        nu, nv = max(2, nu // 2), max(2, nv // 2)
    ph = a.u(0, 6)

    def P(u, v):
        q = a0.lerp(b0, u).lerp(d0.lerp(c0, u), v)
        return q - Vector((0, 0, creux * math.sin(PI * u) * (1 - 0.5 * v))) + nrm * bruit * math.sin(u * 7 + ph + v * 4) * (0.3 + v)
    for i in range(nu + 1):
        for sens in (0, 1):                                         # diagonales croisées : mailles en losange
            pts = []
            for j in range(nv + 1):
                k = i + (j if sens else -j)
                k = abs(k) if k < 0 else k
                k = 2 * nu - k if k > nu else k
                pts.append(P(k / nu, j / nv))
            for q0, q1 in zip(pts, pts[1:]):
                t = (q1 - q0).cross(nrm)
                if t.length > 1e-6:
                    t = t.normalized() * l / 2
                    a.brin(p, q0, q1, t)
    a.tube(p, [P(i / nu, 0) for i in range(nu + 1)], bord, 4)
    for k in range(flotteurs):
        q = P((k + 0.5) / flotteurs, 0)
        a.revol("Accent" if k % 3 == 0 else "Wood", (q.x, q.y, q.z - 0.28), [(0.16, 0), (0.3, 0.14), (0.3, 0.42), (0.16, 0.56)], 6)


# -- marchandises -----------------------------------------------------------------------------------


@proche
def tonneau(a, x, y, z, r=1.25, h=3.2, bois="Wood", fer="Trim", couche=None, n=12):
    """Tonneau à douelles, quatre cercles ; couche = angle rz si couché."""
    m = rot(0, 0, 0) if couche is None else rot(0, 0, couche) @ rot(90)
    c = Vector((x, y, z)) if couche is None else Vector((x, y, z + r)) - m @ Vector((0, 0, h / 2))

    def ry(t):
        return r * (0.80 + 0.20 * math.sin(PI * (0.08 + 0.84 * t)))
    a.revol(bois, c, [(r * 0.70, 0.18), (r * 0.74, 0.0), (ry(0), 0)] + [(ry(t), h * t) for t in (0.25, 0.5, 0.75)] + [(ry(1), h), (r * 0.74, h), (r * 0.70, h - 0.18)],
            n, m, mod=(lambda t, z: 1 - 0.03 * (round(t / TAU * n) % 2)) if a.d else None)
    for t in ((0.06, 0.26, 0.74, 0.94) if a.d else (0.2, 0.8)):
        w = 0.13
        a.revol(fer, c + m @ Vector((0, 0, h * t - w)), [(ry(t) - 0.02, 0), (ry(t) + 0.055, 0.02), (ry(t) + 0.055, 2 * w - 0.02), (ry(t) - 0.02, 2 * w)], n, m, bouts=False)


@proche
def caisse(a, x, y, z, s=(2.6, 2.6, 2.4), rz=0.0, bois="Wood", fer="Trim"):
    """Caisse à claire-voie : planches, montants, cornières."""
    with a.at(x, y, z, rz=rz):
        lx, ly, h = s
        if not a.d:
            a.boite(bois, (0, 0, h / 2), s, sans="z-")
            return
        n = 3
        for f, (lg, pr) in enumerate(((lx, ly), (ly, lx), (lx, ly), (ly, lx))):
            with a.at(rz=90 * f):
                for i in range(n):
                    a.boite(bois, (0, -pr / 2 + 0.12, h * (i + 0.5) / n), (lg - 0.24, 0.2, h / n - 0.07), j=0.02, sans="y+ x- x+")
                a.boite(bois, (-lg / 2 + 0.2, -pr / 2 - 0.02, h / 2), (0.42, 0.18, h), sans="y+")
                a.boite(bois, (lg / 2 - 0.2, -pr / 2 - 0.02, h / 2), (0.42, 0.18, h), sans="y+")
        for i in range(4):
            a.boite(bois, (0, -ly / 2 + ly * (i + 0.5) / 4, h - 0.05), (lx, ly / 4 - 0.06, 0.18), j=0.015)
        a.clous(fer, [(sx * (lx / 2 - 0.2), -ly / 2 - 0.12, h * k) for sx in (-1, 1) for k in (0.17, 0.5, 0.83)], (0, -1, 0), 0.08)


@proche
def sac(a, x, y, z, r=0.95, h=1.8, p="Sail", lien="Rope", penche=0.0, rz=0.0):
    with a.at(x, y, z, rz=rz, rx=penche):
        ph = a.u(0, 6)
        a.revol(p, (0, 0, 0), [(r * 0.8, 0), (r * 1.02, h * 0.14), (r, h * 0.42), (r * 0.74, h * 0.68), (r * 0.26, h * 0.8), (r * 0.22, h * 0.84), (r * 0.42, h)], 9,
                mod=lambda t, zz: 1 + 0.07 * math.sin(3 * t + ph) + 0.05 * math.sin(5 * t + zz * 3))
        if a.d:
            a.revol(lien, (0, 0, h * 0.79), [(r * 0.27, 0), (r * 0.33, 0.06), (r * 0.27, 0.13)], 7, bouts=False)


@proche
def casier(a, x, y, z, l=3.4, d=2.2, h=1.7, rz=0.0, rx=0.0, bois="Wood", fil="Rope"):
    """Casier à homard : fond de lattes, arceaux, lattes longues, filet aux bouts, goulet, poignée de corde."""
    with a.at(x, y, z, rz=rz, rx=rx):
        n = 6 if a.d else 4
        for i in range(3 if a.d else 1):
            a.boite(bois, (0, (i - 1) * d * 0.36 if a.d else 0, 0.1), (l, 0.3 if a.d else d, 0.2), j=0.02)
        arc = [(-d / 2 * math.cos(PI * i / n), 0.18 + (h - 0.18) * math.sin(PI * i / n) ** 0.8) for i in range(n + 1)]
        for k in (-0.48, 0, 0.48) if a.d else (-0.48, 0.48):
            a.tube(bois, [(k * l, u, v) for u, v in arc], 0.11, 4)
        for i in range(1, n) if a.d else (2,):
            u, v = arc[i]
            a.boite(bois, (0, u * 1.04, v + 0.04), (l, 0.24, 0.12), rot(math.degrees(math.atan2(math.cos(PI * i / n), 1)) * 1.2), j=0.02)
        for s in (-1, 1):                                           # filets des bouts
            c = Vector((s * l * 0.48, 0, h * 0.42))
            for i in range(1, n):
                q = Vector((s * l * 0.48, arc[i][0], arc[i][1]))
                t = Vector((0, 0.045, 0)) if abs(q.y) < 0.3 * d else Vector((0, 0, 0.045))
                a.brin(fil, c, q, t)
            if a.d:
                a.revol(fil, c, [(0.42, -0.05), (0.48, 0), (0.42, 0.05), (0.36, 0)], 8, rot(0, 90))
        if a.d:
            a.tube(fil, [(-0.5, 0, h), (-0.3, 0.1, h + 0.45), (0.3, -0.1, h + 0.45), (0.5, 0, h)], 0.07, 4)


@proche
def bouee(a, x, y, z, r=0.6, p="Accent", rz=0.0, incl=0.0):
    """Flotteur de casier : fuseau à bande et bâton."""
    with a.at(x, y, z, rz=rz, ry=incl):
        a.revol(p, (0, 0, 0), [(0.1, 0), (r * 0.8, r * 0.5), (r, r * 1.3), (r * 0.8, r * 2.0), (0.14, r * 2.5)], 8)
        a.revol("Sail", (0, 0, r * 1.05), [(r * 0.98, 0), (r * 1.05, 0.05), (r * 1.05, r * 0.45), (r * 0.98, r * 0.5)], 8)
        a.tube("Wood", [(0, 0, r * 2.4), (0, 0, r * 4)], 0.07, 4)


@proche
def poisson(a, x, y, z, lg=1.8, p="Sail", rz=0.0, incl=90.0):
    """Poisson séché, pendu par la queue (incl = 90)."""
    with a.at(x, y, z, rz=rz, ry=incl):
        c = [(0, 0.05), (0.10, 0.20), (0.16, 0.05), (0.42, 0.17), (0.75, 0.15), (1.0, 0.0), (0.75, -0.13), (0.42, -0.15), (0.16, -0.05), (0.10, -0.20), (0, -0.05)]
        ep = 0.12
        q = [Vector((u * lg, 0, v * lg)) for u, v in c]
        # queue et corps fermés à part : d'un seul centre, les triangles de la queue se repliaient
        for contour, cu, e in ((q[2:9], 0.55, ep), (q[8:] + q[:3], 0.08, ep * 0.6)):
            m = Vector((cu * lg, 0, 0))
            for s in (-1, 1):
                for i in range(len(contour)):
                    a.face(p, [contour[i], contour[(i + 1) % len(contour)], m + Vector((0, s * e, 0))], (0, s, 0))


@proche
def algues(a, pts, h=(1.0, 2.6), l=0.35, p="Moss", vers=(0, -1, 0), pend=True):
    """Lanières d'algues : pendent (pend) ou se dressent depuis des points."""
    v = Vector(vers)
    for q in (pts if a.d else pts[::3]):
        q = Vector(q)
        H, n = a.u(*h), 3 if a.d else 2
        s = Vector((v.y, -v.x, 0)) if v.length > 0.1 else Vector((1, 0, 0))
        dx, ph = a.u(-0.5, 0.5), a.u(0, 6)
        pr = None
        for i in range(n + 1):
            t = i / n
            c = q + Vector((0, 0, -H * t if pend else H * t)) + s * (dx * t * t + 0.18 * math.sin(ph + 4 * t)) + v * (0.12 + 0.35 * t * (1 if pend else 0.6))
            w = l * (0.5 + 0.9 * math.sin(PI * min(1, 0.15 + 0.8 * t))) * (0.35 if i == n else 1) / 2
            cur = (c - s * w, c + s * w)
            if pr:
                a.deux(p, [pr[0], pr[1], cur[1], cur[0]])
            pr = cur


@proche
def coquillages(a, pts, n, p="Stone", r=(0.14, 0.3)):
    """Balanes : petits cônes tronqués, groupés."""
    n = Vector(n).normalized()
    s = n.orthogonal().normalized()
    t = n.cross(s)
    for q in (pts if a.d else []):
        q, k = Vector(q), a.u(*r)
        b = [q + (s * math.cos(TAU * i / 5) + t * math.sin(TAU * i / 5)) * k for i in range(5)]
        h = [q + n * k * 1.1 + (s * math.cos(TAU * i / 5) + t * math.sin(TAU * i / 5)) * k * 0.45 for i in range(5)]
        for i in range(5):
            a.face(p, [b[i], b[(i + 1) % 5], h[(i + 1) % 5], h[i]], (b[i] + b[(i + 1) % 5]) / 2 - q + n * 0.3 * k)
        a.face("Roof" if "Roof" in a.bms else p, h, n)


def planches(a, p, x0, x1, y0, y1, z, larg=1.0, ep=0.3, sens="x", j=0.03, gap=0.06, lg=(5, 9), sans="z-"):
    """Plancher de vraies planches à joints décalés (dessus à z)."""
    if not a.d:
        a.boite(p, ((x0 + x1) / 2, (y0 + y1) / 2, z - ep / 2), (x1 - x0, y1 - y0, ep), sans=sans)
        return
    (u0, u1), (v0, v1) = ((x0, x1), (y0, y1)) if sens == "x" else ((y0, y1), (x0, x1))
    n = max(1, round((v1 - v0) / larg))
    w = (v1 - v0) / n
    for i in range(n):
        u = u0
        prem = True
        while u < u1 - 0.01:
            L = a.u(*lg) * (0.6 if prem else 1)
            prem = False
            e = u1 if u1 - (u + L) < 2 else u + L
            c, s = ((u + e) / 2, v0 + (i + 0.5) * w), (e - u - gap, w - gap)
            dz = a.u(-0.03, 0.03)
            if sens == "x":
                a.boite(p, (c[0], c[1], z - ep / 2 + dz), (s[0], s[1], ep), j=j, sans=sans)
            else:
                a.boite(p, (c[1], c[0], z - ep / 2 + dz), (s[1], s[0], ep), j=j, sans=sans)
            u = e


def escalier(a, x0, x1, y0, z0, y1, z1, p="Wood", limon=True, sous=False, garde=None, pas=1.0):
    """Escalier droit montant de y0 à y1 ; collision en rampe. garde = "g", "d" ou "gd" (garde-corps)."""
    if a.loin:                                                      # une simple dalle en pente
        e = Vector((0, 0, -0.9))
        q = [Vector(k) for k in ((x0, y0, z0 + .5), (x1, y0, z0 + .5), (x1, y1, z1), (x0, y1, z1))]
        a.solide(p, q + [k + e for k in q], [(0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)])
        return
    n = max(3, round((z1 - z0) / pas))
    sg = 1 if y1 > y0 else -1
    dy, dz = abs(y1 - y0) / n, (z1 - z0) / n
    for i in range(n):
        y = y0 + sg * dy * (i + 0.5)
        a.boite(p, ((x0 + x1) / 2, y - sg * 0.12, z0 + dz * (i + 1) - 0.16), (x1 - x0 - 0.1, dy + 0.3, 0.32), j=0.02 if a.d else 0)
        if sous:
            a.boite(p, ((x0 + x1) / 2, y - sg * dy * 0.45, z0 + dz * (i + 0.5) - 0.1), (x1 - x0 - 0.3, 0.12, dz), sans="z- z+")
    if limon:
        for x in (x0 + 0.05, x1 - 0.05):
            a.poutre(p, (x, y0, z0 + 0.1), (x, y1, z1 - 0.35), 0.35, 1.3)
    a.rampe(((x0 + x1) / 2, y0, z0), ((x0 + x1) / 2, y1, z1), x1 - x0)
    for c in garde or "":
        x = x0 if c == "g" else x1
        for k in range(5):
            t = (k + 0.15) / 4.3
            a.boite(p, (x, lerp(y0, y1, t), lerp(z0, z1, t) + 1.9), (0.3, 0.3, 3.8))
        a.poutre(p, (x, y0, z0 + 3.8), (x, y1, z1 + 3.8), 0.4, 0.3)


@proche
def garde_corps(a, p0, p1, h=3.6, p="Wood", pas=1.1, plein=False, col=True):
    p0, p1 = Vector(p0), Vector(p1)
    L = (p1 - p0).length
    n = max(1, round(L / (pas if a.d else pas * 4)))
    for i in range(n + 1):
        q = p0.lerp(p1, i / n)
        g = i % 4 == 0 or i == n
        a.boite(p, (q.x, q.y, q.z + h / 2), (0.42, 0.42, h) if g else (0.2, 0.2, h - 0.3), sans="z-")
    a.poutre(p, p0 + Vector((0, 0, h)), p1 + Vector((0, 0, h)), 0.55, 0.3)
    if a.d:
        a.poutre(p, p0 + Vector((0, 0, 0.5)), p1 + Vector((0, 0, 0.5)), 0.24, 0.24)
    if col:
        m, d = (p0 + p1) / 2, p1 - p0
        a.col((m.x, m.y, m.z + h / 2), (L, 0.5, h), rz=math.degrees(math.atan2(d.y, d.x)))
