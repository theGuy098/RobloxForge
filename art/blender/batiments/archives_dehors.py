"""Archives Ensablées : l'extérieur, qui sert aussi de version lointaine pour le continent (60 000 triangles au plus).

Coupoles crevant le sable au droit des coupoles intérieures, anneau des heures sur trois piles, douze aiguilles,
façade de la Porte de Midi. Tout regarde dehors : vu d'une salle, cet envers n'est pas dessiné.
"""
import math

import archives_base as B
from archives_base import bat, plan, piece, Matrix, Vector, TAU, math  # noqa: F401,F811

_P = B.P            # tout ce qui est posé ici porte le lieu « dehors » : la livraison en fait la version lointaine


def _hors(p):
    return Vector((p.x, p.y, p.z + 30))


def _dome(k, R, h, n, nv, cotes, trou=()):
    def pt(u, v, plus=0.0):
        t = v * math.pi / 2 * .93
        q = (R + plus) * math.cos(t) ** .9
        return Vector((q * math.cos(TAU * u), q * math.sin(TAU * u), h * math.sin(t) ** 1.02 if t else 0.0))
    for j in range(nv):
        m = "Faience" if j == 0 else "Turquoise" if j == 1 else "GresLisse" if j < nv * .5 else "Bleu"
        for i in range(n):
            if i in trou and 1 < j < nv - 4:      # la brèche : un fond sombre en retrait ferme la silhouette vue de dehors
                B.nappe(k, "Noir", lambda u, v: pt((i + u) / n, (j + v) / nv, -R * .045), 1, 1, _hors)
                continue
            B.nappe(k, m, lambda u, v: pt((i + u) / n, (j + v) / nv), 1, 1, _hors)
    B.nappe(k, "Gres", lambda u, v: Vector(((R * 1.04) * math.cos(TAU * u), (R * 1.04) * math.sin(TAU * u), -14 + 17 * v)), n, 1,
            lambda p: Vector((p.x, p.y, 0)), ferme=True)
    for c in range(cotes):
        B.chemin(k, "Cuivre", [pt(c / cotes, j / nv, R * .008) for j in range(nv + 1)], max(.8, R * .012), 4)
    s = pt(0, 1)
    r, z = math.hypot(s.x, s.y), s.z
    B.tour(k, "GresLisse", [(r * 1.15, z - 2), (r * 1.1, z + h * .07)], 12, bouchons=False)
    B.tour(k, "Cuivre", [(r * 1.3, z + h * .07), (r * .55, z + h * .14), (R * .025, z + h * .2), (R * .01, z + h * .34)], 12)


@piece("dehors")
def dehors_coupole(k):
    _dome(k, 100.0, 70.0, 28, 9, 8)


@piece("dehors")
def dehors_grande_coupole(k):
    _dome(k, 290.0, 250.0, 48, 14, 24, trou=(40, 41, 42, 43))


@piece("dehors")
def dehors_aiguille(k):
    B.tour(k, "Strates", [(17, -8), (13, 12), (8, 120), (7.4, 128)], 6)
    B.tour(k, "GresLisse", [(11, 128), (12, 134), (8, 138)], 6)
    B.tour(k, "Cuivre", [(8, 138), (9, 150), (.3, 190)], 6)
    for z in (40, 84):
        B.tour(k, "Faience", [(13.6 - z * .05, z), (13.2 - z * .05, z + 7)], 6, bouchons=False)


ANNEAU = B.TR(0, 0, 235, 0, 7, 17)


def _anneau_pt(a, r=500.0, z=0.0):
    return ANNEAU @ Vector((r * math.cos(a), r * math.sin(a), z))


@piece("dehors")
def dehors_anneau(k):
    n = 72
    sec = ((478, -11), (522, -11), (522, 11), (478, 11))
    for i in range(n):
        if 8 <= i < 13:           # une brèche : un quartier tombé
            continue
        a, b = TAU * i / n, TAU * (i + 1) / n
        milieu = _anneau_pt((a + b) / 2)
        for j in range(4):
            (r0, z0), (r1, z1) = sec[j], sec[(j + 1) % 4]
            q = [_anneau_pt(a, r0, z0), _anneau_pt(b, r0, z0), _anneau_pt(b, r1, z1), _anneau_pt(a, r1, z1)]
            B.face(k, "Cuivre" if j % 2 == 0 else "Patine", q, sum(q, Vector()) / 4 - milieu)
        if i in (7, 13):
            c = a if i == 13 else b
            q = [_anneau_pt(c, r, z) for r, z in sec]
            B.face(k, "Patine", q, _anneau_pt(c + (.2 if i == 7 else -.2)) - _anneau_pt(c))
        if i % 6 == 0:            # les heures
            B.bb(k, "Laiton", (0, 0, 0), (58, 14, 30), 1.5, 0, ANNEAU @ Matrix.Rotation(a, 4, "Z") @ Matrix.Translation((500, 0, 0)))


@piece("dehors")
def dehors_pile(k):
    """Pile de l'anneau : hauteur 200, mise à l'échelle sous chaque point d'appui."""
    B.tour(k, "Strates", [(22, -8), (17, 20), (11, 180)], 8)
    B.tour(k, "GresLisse", [(14, 180), (20, 192), (20, 200)], 8)
    B.tour(k, "Faience", [(18.2, 24), (17.4, 40)], 8, bouchons=False)


@piece("dehors")
def dehors_dune(k):
    def pt(u, v):
        a, r = TAU * u, v
        bosse = 1 + .16 * math.sin(3 * a + 1) + .09 * math.sin(5 * a)
        return Vector((100 * r * bosse * math.cos(a), 62 * r * bosse * math.sin(a), 24 * (1 - r * r) ** 1.4 * (1 + .25 * math.sin(a + .6) * r) - 2 * r))
    B.nappe(k, "Sable", lambda u, v: pt(u, max(v, .02)), 24, 5, (0, 0, 1), ferme=True)


@piece("dehors")
def dehors_facade(k):
    """Façade de la Porte de Midi : deux pylônes, arc brisé de faïence, repère au nu du mur, la façade regarde -Y."""
    def arc(w, h, n=8):
        g = [(-w * math.cos(math.pi / 2 * i / n) ** 1.0, h - w * 1.1 + w * 1.1 * math.sin(math.pi / 2 * i / n)) for i in range(n + 1)]
        return [(-w, 0)] + g + [(-x, z) for x, z in g[::-1][1:]] + [(w, 0)]
    creux, haut = arc(27, 50), 92.0
    for (x0, z0), (x1, z1) in zip(creux, creux[1:]):
        if abs(x1 - x0) > .01:
            B.face(k, "Gres", [(x0, -8, z0), (x1, -8, z1), (x1, -8, haut), (x0, -8, haut)], (0, -1, 0))
        B.face(k, "GresLisse", [(x0, -8, z0), (x1, -8, z1), (x1, 0, z1), (x0, 0, z0)], (-(x0 + x1), 0, -1 - (z0 + z1) / 40))
    B.chemin(k, "Faience", [(x * 1.12, -9.5, z * 1.08) for x, z in creux], 3.2, 6)
    B.chemin(k, "Cuivre", [(x * 1.28, -9, z * 1.15) for x, z in creux], 1.2, 5)
    for s in (-1, 1):
        B.bloc(k, "Gres", *sorted((s * 27, s * 100)), -8, 0, 0, haut)
        for i, (x0, x1, z, m) in enumerate(((100, 156, 126, "Strates"), (156, 214, 78, "Gres"))):
            B.bloc(k, m, *sorted((s * x0, s * x1)), -16 + 4 * i, 4, -6, z, 1.2)
            B.bloc(k, "GresLisse", *sorted((s * (x0 - 3), s * (x1 + 3))), -19 + 4 * i, 7, z, z + 8, 1.2)
            B.bloc(k, "Faience", *sorted((s * x0, s * x1)), -17 + 4 * i, -16 + 4 * i, z - 16, z - 4)
        B.tour(k, "Cuivre", [(16, 0), (11, 16), (.3, 46)], 8, B.TR(s * 128, -6, 134))
        for x in (112, 144, 172, 196):
            B.bloc(k, "Noir", *sorted((s * (x - 4), s * (x + 4))), -17 + (4 if x > 156 else 0), -10, 30, 56)
    B.bloc(k, "GresLisse", -102, 102, -12, 2, haut, haut + 8, 1.2)
    B.bloc(k, "Faience", -100, 100, -9, -8, haut - 14, haut - 3)
    for x in range(-90, 91, 20):
        B.bloc(k, "GresLisse", x - 5, x + 5, -10, -2, haut + 8, haut + 20, .8)


def _mur(k, m, a, b, h, dehors):
    """Mur plein vu d'un seul côté, avec corniche."""
    d = Vector((*dehors, 0)) * 2.5
    q = [Vector((*a, -6)), Vector((*b, -6)), Vector((*b, h)), Vector((*a, h))]
    B.face(k, m, q, (*dehors, 0))
    B.face(k, "Faience", [Vector((*a, h - 12)) + d * .2, Vector((*b, h - 12)) + d * .2, Vector((*b, h - 5)) + d * .2, Vector((*a, h - 5)) + d * .2], (*dehors, 0))
    B.chemin(k, "GresLisse", [Vector((*a, h)) + d, Vector((*b, h)) + d], 3, 4)


def _voute(k, x, y0, y1, z, fleche, bouts):
    n = 8

    def pt(u, v):
        return Vector((-x * math.cos(math.pi * u), y0 + (y1 - y0) * v, z + fleche * math.sin(math.pi * u)))
    B.nappe(k, "GresLisse", pt, n, 1, lambda p: Vector((p.x / x, 0, 1.0)))
    for v, s in bouts:
        for i in range(n):
            p, q = pt(i / n, v), pt((i + 1) / n, v)
            B.face(k, "Gres", [(p.x, p.y, z), (q.x, q.y, z), q, p], (0, s, 0))
    for i in range(5):
        v = i / 4
        B.chemin(k, "Cuivre", [pt(j / n, v) + Vector((0, 0, .6)) for j in range(n + 1)], 2.0, 4)


@piece("dehors")
def dehors_entree(k):
    """Toit et murs de la Porte de Midi et de l'Escalier de l'Ombre (repère du monde)."""
    for s in (-1, 1):
        _mur(k, "Gres", (s * 208, -1240), (s * 208, -1074), 66, (s, 0))
        _mur(k, "Gres", (s * 128, -1074), (s * 208, -1074), 66, (0, 1))
        _mur(k, "Gres", (s * 128, -1074), (s * 128, -834), 66, (s, 0))
    _mur(k, "Gres", (-128, -834), (128, -834), 66, (0, 1))
    _voute(k, 208, -1240, -1074, 66, 46, ((0, -1), (1, 1)))
    _voute(k, 128, -1074, -834, 66, 34, ((1, 1),))


@piece("dehors")
def dehors_tour(k):
    """Cage d'escalier qui dépasse du sable (240 x 240), coiffée d'une petite coupole."""
    for a, b, n in (((-127, -127), (127, -127), (0, -1)), ((127, -127), (127, 127), (1, 0)), ((127, 127), (-127, 127), (0, 1)), ((-127, 127), (-127, -127), (-1, 0))):
        _mur(k, "Strates", a, b, 66, n)
    B.face(k, "GresLisse", [(-128, -128, 66), (128, -128, 66), (128, 128, 66), (-128, 128, 66)], (0, 0, 1))
    for x in (-112, 112):
        for y in (-112, 112):
            B.tour(k, "Cuivre", [(11, 66), (12, 82), (.3, 118)], 6, B.TR(x, y, 0))


def dehors():
    domes = {}
    for nom, x, y, z, rot, e in list(bat.placements):
        if nom.startswith("coupole_") and not nom.startswith("coupole_puits"):
            R, h = [float(v) for v in nom.split("_")[1:3]]
            if z + h * e > 8:
                domes[(round(x), round(y))] = (z, R * e, h * e)
    for (x, y), (z, R, h) in sorted(domes.items()):
        _P("dehors_coupole", x=x, y=y, z=z + 3, e=R * 1.05 / 100)
    _P("dehors_grande_coupole", x=0, y=0, z=2)
    _P("dehors_entree")
    _P("dehors_facade", x=0, y=-1244, z=0)
    for s in (-1, 1):
        _P("compteur", "leve", x=s * 66, y=-1268, z=0, e=3.4)
        bat.col((s * 66, -1268, 12), (22, 20, 24))
        bat.col((s * 122, -1249, 40), (188, 14, 80))
    _P("sablier", 28, 0, x=0, y=-1250, z=100, e=1.7)
    for s in (-1, 1):
        x, y = plan.centre("escalier_o" if s < 0 else "escalier_e")
        _P("dehors_tour", x=x, y=y)
        _P("dehors_coupole", x=x, y=y, z=66, e=.92)
    _P("dehors_anneau")
    for a in (2.35, 3.93, 5.6):
        p = _anneau_pt(a, 500, -11)
        _P("dehors_pile", x=p.x, y=p.y, z=0, e=p.z / 200)
    for i in range(12):
        a = math.radians(30 * i + 15)
        x, y = 1060 * math.cos(a), 1060 * math.sin(a)
        _P("dehors_aiguille", x=x, y=y, rot=30 * i, e=(1.0, 1.5, 1.2)[i % 3])
    _P("dehors_aiguille", x=0, y=560, e=3.1)
    # dunes : autour des coupoles, contre les tours et le long de l'entrée
    lieux = []
    for j, ((x, y), (z, R, h)) in enumerate(sorted(domes.items())):
        a = math.atan2(y, x) + (.5 if j % 2 else -.5)
        lieux.append((x + (R * 1.06 + 70) * math.cos(a), y + (R * 1.06 + 70) * math.sin(a), 1.0 + .25 * (j % 3), a + 1.57))
    for i in range(7):
        a = math.radians(51 * i + 20)
        lieux.append((400 * math.cos(a), 400 * math.sin(a), 1.2, a + 1.57))
    lieux += [(-330, -1190, 1.3, .3), (330, -1210, 1.1, -.4), (-270, -950, 1.2, 1.5), (270, -930, 1.0, 1.7), (-1190, 320, 1.4, 1.57), (1190, 320, 1.4, -1.57)]
    for i, (x, y, e, a) in enumerate(lieux):
        interdit = any(abs(x - cx) < w + 62 * e and abs(y - cy) < l + 62 * e for cx, cy, w, l in ((0, -1160, 208, 80), (0, -954, 128, 120)))
        if not interdit and math.hypot(x, y) > 290 + 80 * e:
            _P("dehors_dune", x=x, y=y, z=-1, rot=math.degrees(a), e=e)
