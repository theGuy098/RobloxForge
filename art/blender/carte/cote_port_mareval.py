"""Lot 1 : Port-de-Mareval. Huit maisons mitoyennes de rue de quai, entrepôt à palan, quai modulaire, grue, chaîne du port.

Parcelle d'une maison : largeur 16, 20 ou 24, profondeur 28 (y de -14 à +14), murs mitoyens exactement en x = ±largeur/2.
Seuls les reliefs de moins de 0,3 stud dépassent sur les côtés : les maisons se posent bord à bord, dans n'importe quel ordre.
"""
import math

from mathutils import Vector

import cote_port_formes as F
from cote_port_outils import PI, TAU, lerp, rot

D2 = 14.0                       # demi-profondeur
# matières fondues ensemble pour rester à 6 pièces par maison (7 si coque sombre ou vitres transparentes)
MAISON = {"Trim": "Roof", "Rope": "Wood", "Sail": "Wall", "WoodB": "Wood", "Moss": "Accent"}
MAISON_V = {**MAISON, "Wall": "Stone", "Sail": "Stone"}               # maison à vitres transparentes : tout en craie
MAISON_VP = {**MAISON, "Stone": "Wall"}                             # la même, toute en chaux
MAISON_N = {"Trim": "Roof", "Rope": "WoodB", "Sail": "Wall", "Wood": "WoodB", "Moss": "Accent"}           # tout en bois goudronné
MAISON_F = {"Trim": "Roof", "Rope": "Wood", "Sail": "Stone", "Wall": "Stone", "Moss": "Accent"}           # bois flotté et porte sombre


def trous(baies):
    r = []
    for b in baies:
        t, x, z, l, h = b["t"], b["x"], b["z"], b["l"], b["h"]
        r.append((x - l / 2, x + l / 2, z, z + h, b.get("arc", 0)))
        if t == "rond":
            r[-1] = (x - l / 2, x + l / 2, z, z + h, "rond")
    return r


def bardage(a, p, x0, x1, z0, z1, y, tr, larg=1.15, ep=0.2):
    """Planches verticales jointives, interrompues par les ouvertures."""
    n = max(1, round((x1 - x0) / larg))
    w = (x1 - x0) / n
    for i in range(n):
        u, v = x0 + i * w, x0 + (i + 1) * w
        seg = [(z0 + a.u(-0.15, 0.1), z1)]
        for t in tr:
            if t[1] > u + 0.15 and t[0] < v - 0.15:
                ht = t[3] + (t[4] if t[4] and t[4] != "rond" else 0)
                seg = [q for s in seg for q in ((s[0], min(s[1], t[2])), (max(s[0], ht), s[1])) if q[1] - q[0] > 0.2]
        for s0, s1 in seg:
            e = ep * a.u(0.7, 1.4)
            a.boite(p, ((u + v) / 2, y - e / 2, (s0 + s1) / 2), (w - 0.07, e, s1 - s0), j=0.025, sans="y+")


def essentes(a, p, x0, x1, z0, z1, y, tr, rang=1.05, larg=1.15, ep=0.17, pointe=0.0):
    """Façade habillée d'ardoises, avec réserves autour des ouvertures."""
    n = max(1, round((z1 - z0) / rang))
    r = (z1 - z0) / n
    for i in range(n):
        a0, a1 = z0 + i * r, z0 + (i + 1) * r
        seg = [(x0, x1)]
        for t in tr:
            ht = t[3] + (t[4] if t[4] and t[4] != "rond" else 0)
            if t[2] < a1 - 0.2 and ht > a0 + 0.2:
                seg = [q for s in seg for q in ((s[0], min(s[1], t[0])), (max(s[0], t[1]), s[1])) if q[1] - q[0] > 0.15]
        for s0, s1 in seg:
            m = max(1, round((s1 - s0) / larg))
            w, dec = (s1 - s0) / m, 0.5 * (i % 2)
            for k in range(m + (1 if dec else 0)):
                u, v = max(s0, s0 + (k - dec) * w), min(s1, s0 + (k + 1 - dec) * w)
                e, d0, d1 = ep * a.u(0.8, 1.25), a.u(-0.08, 0.05), a.u(-0.08, 0.05)
                q = [(u, y - e, a0 + d0), (v, y - e, a0 + d1), (v, y - 0.02, a1), (u, y - 0.02, a1)]
                a.face(p, q, (0, -1, 0))
                a.face(p, [q[0], q[1], (v, y, a0 + d1), (u, y, a0 + d0)], (0, 0, -1))


def baie(a, b, y, vitre):
    t = b["t"]
    k = {x: b[x] for x in ("arc", "volets", "ouvert", "carreaux", "fleurs", "tour", "appui", "cadre", "prof") if x in b}
    if t == "fen":
        F.fenetre(a, b["x"], b["z"], b["l"], b["h"], y=y, vitre=b.get("vitre", vitre), **k)
    elif t == "porte":
        F.porte(a, b["x"], b["z"], b["l"], b["h"], b.get("arc", 0), y=y, ouvert=b.get("angle", 0), pp=b.get("pp", "WoodB"), tour=b.get("tour", "Stone"),
                enreg=b.get("enreg", False), marche=b.get("marche", True), prof=b.get("prof", 0.8))
    elif t == "rond":
        oculus(a, b["x"], b["z"] + b["h"] / 2, b["l"] / 2, y, vitre)


def oculus(a, x, z, r, y, vitre="Glow", p="Accent"):
    """Hublot de cuivre : anneau mouluré, rivets, croisillon."""
    n = 12 if a.d else 6
    if a.loin:
        a.face(vitre, [(x + r * math.cos(TAU * i / n), y - 0.06, z + r * math.sin(TAU * i / n)) for i in range(n)], (0, -1, 0))
        return
    a.face(vitre, [(x + r * math.cos(TAU * i / n), y + 0.35, z + r * math.sin(TAU * i / n)) for i in range(n)], (0, -1, 0))
    a.revol(p, (x, y + 0.05, z), [(r - 0.05, -0.1), (r + 0.42, -0.1), (r + 0.42, 0.2), (r + 0.2, 0.36), (r - 0.05, 0.2)] + [(r - 0.05, -0.1)], 14, rot(90))
    if a.d:
        a.boite(p, (x, y + 0.2, z), (0.16, 0.2, 2 * r), sans="y+ z- z+")
        a.boite(p, (x, y + 0.2, z), (2 * r, 0.18, 0.16), sans="y+ x- x+")
        a.clous(p, [(x + (r + 0.31) * math.cos(TAU * i / 8 + .2), y - 0.14, z + (r + 0.31) * math.sin(TAU * i / 8 + .2)) for i in range(8)], (0, -1, 0), 0.1)


def facade(a, w, z, h, y, fini, baies, visite=False, haut=None, bois="Wood"):
    """Mur de façade d'un étage (z..z+h) avec ses baies. fini : pierre, chaux, ardoise, planches."""
    tr = trous([{**b, "z": b["z"] + z} for b in baies])
    a.ouv += tr
    p = {"pierre": "Stone", "chaux": "Wall", "ardoise": "Wall", "planches": bois}[fini]
    a.mur(p, -w / 2, w / 2, haut or z + h, 0.9, tr, z0=z, y=y, dos=visite, dessus=bool(haut), bouts=False, joue="Stone" if fini in ("pierre", "chaux") else p)
    if a.d and fini == "ardoise":
        essentes(a, "Roof", -w / 2, w / 2, z, z + h, y, [(t[0] - .3, t[1] + .3, t[2] - .3, t[3] + .3, t[4]) for t in tr])
    if a.d and fini == "planches":
        bardage(a, bois, -w / 2, w / 2, z, z + h, y, tr)
    for b in baies:
        baie(a, {**b, "z": b["z"] + z}, y, "Glass" if visite else "Glow")


def cotes(a, w, z, h, y0, p="Wall", visite=False, y1=D2):
    """Deux murs mitoyens."""
    for s in (-1, 1):
        x = s * w / 2
        a.face(p, [(x, y0, z), (x, y1, z), (x, y1, z + h), (x, y0, z + h)], (s, 0, 0))
        if visite:
            x -= s * 0.9
            a.face(p, [(x, y0 + 0.9, z), (x, y1 - 0.9, z), (x, y1 - 0.9, z + h), (x, y0 + 0.9, z + h)], (-s, 0, 0))


def arriere(a, w, z, h, baies, visite=False, p="Wall", haut=None):
    with a.at(rz=180):
        tr = trous([{**b, "z": b["z"] + z} for b in baies])
        a.mur(p, -w / 2, w / 2, haut or z + h, 0.9, tr, z0=z, y=-D2, dos=visite, dessus=False, bouts=False, joue="Stone")
        for b in baies:
            baie(a, {**b, "z": b["z"] + z}, -D2, "Glass" if visite else "Glow")


def socle(a, w, y=-D2, h=2.4, sauf=()):
    """Soubassement de gros blocs, avec glacis ; sauf = intervalles de x laissés libres (portes)."""
    xs = [(-w / 2, w / 2)]
    for u, v in sauf:
        xs = [q for s in xs for q in ((s[0], min(s[1], u)), (max(s[0], v), s[1])) if q[1] - q[0] > 0.3]
    for u, v in xs:
        for i, (z0, z1) in enumerate(((0, h * 0.5), (h * 0.5, h))):
            n = max(1, round((v - u) / 3.2)) if a.d else 1
            for k in range(n):
                q0, q1 = lerp(u, v, k / n), lerp(u, v, (k + 1) / n)
                a.boite("Stone", ((q0 + q1) / 2, y - 0.22 + 0.06 * i, (z0 + z1) / 2), (q1 - q0 - 0.06, 0.46 + a.u(-0.04, 0.04) * a.d, z1 - z0 - 0.05), j=0.03 * a.d, sans="y+ z-")


def bandeau(a, w, z, y, p="Stone", h=0.7, s=0.45):
    if a.d:
        a.poutre(p, (-w / 2, y - s / 2 + 0.1, z), (w / 2, y - s / 2 + 0.1, z), s + 0.2, h, ch=0.12)
        a.boite(p, (0, y - s * 0.2, z - h * 0.7), (w, s * 0.6, 0.35), sans="y+ x- x+")
    else:
        a.boite(p, (0, y - s / 2, z), (w, s, h), sans="y+ x- x+ z-")


def toit_pignon(a, w, y0, y1, demi, rang=1.4, larg=1.6, faite="Accent", sous=0.4, creux=0.0):
    """Toit au pignon sur rue. demi = profil gauche [(x, z)...] de l'égout au faîte ; symétrique. creux = affaissement du faîte."""
    for (xa, za), (xb, zb) in zip(demi, demi[1:]):
        ys = [y0, (y0 + y1) / 2, y1] if creux and a.d else [y0, y1]
        for i in range(len(ys) - 1):
            u, v = ys[i], ys[i + 1]
            cu, cv = (creux if u == ys[1] and creux and a.d else 0), (creux if v == ys[1] and creux and a.d else 0)
            t = 1 if (xb, zb) == demi[-1] else 0.5
            a.pan("Roof", (xa, v, za), (xa, u, za), (xb, u, zb - cu * t), (xb, v, zb - cv * t), rang, larg, sous=sous)
            a.pan("Roof", (-xa, u, za), (-xa, v, za), (-xb, v, zb - cv * t), (-xb, u, zb - cu * t), rang, larg, sous=sous)
    xf, zf = demi[-1]
    ny = max(2, int((y1 - y0) / 3)) if a.d else 1
    for i in range(ny):
        ya, yb = lerp(y0, y1, i / ny), lerp(y0, y1, (i + 1) / ny)
        f = creux * (1 - abs((ya + yb) / 2 - (y0 + y1) / 2) / ((y1 - y0) / 2)) if a.d else 0
        a.boite(faite, (0, (ya + yb) / 2, zf + 0.1 - f), (1.3, yb - ya + 0.1, 0.55), haut=(0.4, yb - ya + 0.1), sans="z-")
    for s in (-1, 1):                                               # chéneau de cuivre au ras du mitoyen
        a.boite("Accent", (s * (w / 2 - 0.45), (y0 + y1) / 2, demi[0][1] + 0.25), (0.9, y1 - y0 - 0.2, 0.5), sans="z-")


def toit_rue(a, w, y0, y1, z, zf, yf=0.0, rang=1.4, larg=1.6, mur_feu=True):
    """Toit à long pan sur rue, murs coupe-feu en pierre sur les mitoyens."""
    h = w / 2 - (0.8 if mur_feu else 0)
    a.pan("Roof", (-h, y0, z), (h, y0, z), (h, yf, zf), (-h, yf, zf), rang, larg, sous=0.4)
    a.pan("Roof", (h, y1, z), (-h, y1, z), (-h, yf, zf), (h, yf, zf), rang, larg, sous=0.4)
    a.poutre("Accent", (-h, yf, zf + 0.15), (h, yf, zf + 0.15), 1.1, 0.5, ch=0.2)
    if mur_feu:
        for s in (-1, 1):
            x = s * (w / 2 - 0.4)
            prof = [(y0 + 0.4, z - 1.2), (y0 + 0.4, z + 1.0), (yf, zf + 1.5), (y1 - 0.4, z + 1.0), (y1 - 0.4, z - 1.2)]
            a.extrude("Wall", [(x - 0.4, q, k) for q, k in prof], (0.8, 0, 0))
            for (q0, k0), (q1, k1) in zip(prof[1:4], prof[2:4]):
                a.poutre("Stone", (x, q0, k0 + 0.15), (x, q1, k1 + 0.15), 1.1 if a.d else 0.9, 0.4)
    a.tube("Accent", [(-h, y0 - 0.15, z + 0.05), (h, y0 - 0.15, z + 0.05)], 0.32, 6)


def flancs(a, w, y0, y1, z, zf, yf=0.0):
    """Triangles de mitoyens sous un toit à long pan."""
    for s in (-1, 1):
        a.face("Wall", [(s * w / 2, y0, z), (s * w / 2, y1, z), (s * w / 2, yf, zf)], (s, 0, 0))


def etages(a, w, niv, visite=(), arr=None):
    """niv = [(z, h, y, fini, baies)]. Monte façade, mitoyens et arrière."""
    for i, (z, h, y, fini, baies) in enumerate(niv):
        v = i in visite
        facade(a, w, z, h, y, fini, baies, v)
        cotes(a, w, z, h, y, visite=v)
        b = (arr or {}).get(i)
        if b is None:
            b = [dict(t="fen", x=s * w * 0.24, z=4.5, l=2.8, h=5, tour=None) for s in ((-1, 1) if i else (1,))]
            if not i:
                b.append(dict(t="porte", x=-w * 0.22, z=0.5, l=4, h=8, tour=None, marche=True))
        arriere(a, w, z, h, b, v)
        if a.d:                                                     # mitoyens : chaux tombée et ancres, moins de 0,2 stud de relief
            for s in (-1, 1):
                with a.at(rz=90 * s):
                    a.moellons("Stone", -11, 11, z + 2, z + h - 2, -w / 2, 1, 0.1)
                    F.tirants(a, [(-7, z + h - 0.5), (7, z + h - 0.5)], -w / 2 + 0.05)


def murs_col(a, w, h, y0=-D2):
    a.col((0, 0, h / 2), (w, 2 * D2, h))


def palan(a, x, y, z, av=4.6, chute=9.0, charge="ballot", p="Wood"):
    """Poutre de levage en saillie, poulie, cordes et charge."""
    a.poutre(p, (x, y + 2.0, z), (x, y - av, z), 0.95, 1.15, ch=0.14)
    a.poutre(p, (x, y - av * 0.62, z - 0.5), (x, y, z - 3.0), 0.6, 0.6)
    F.poulie(a, x, y - av + 0.5, z - 1.5, 0.62)
    if chute:
        for d in (-0.35, 0.35):
            a.tube("Rope", [(x + d, y - av + 0.5, z - 1.5), (x + d * 0.4, y - av + 0.5, z - chute)], 0.08, 4)
        F.croc(a, x, y - av + 0.5, z - chute + 0.2)
        if charge == "ballot":
            F.sac(a, x, y - av + 0.5, z - chute - 3.6, 1.35, 2.6)
        elif charge == "filet":
            for i in range(3):
                F.tonneau(a, x + (i - 1) * 0.9, y - av + 0.5 + (0.5 if i == 1 else 0), z - chute - 3.3, 0.7, 1.9, n=8)


# ==============================================================================================
# Les huit maisons
# ==============================================================================================


def V(x, z, l=2.9, h=5.2, **k):
    return dict(t="fen", x=x, z=z, l=l, h=h, **k)


def maison_1(a):
    """Pignon à redents : le négociant."""
    w = 20
    porte = dict(t="porte", x=-5.6, z=0.5, l=4.6, h=7.6, arc=1.5)
    niv = [(0, 15, -14, "pierre", [porte, dict(t="cave", x=3.6, z=0.5, l=8.4, h=6.4, arc=3.4)]),
           (15, 14, -14, "pierre", [V(-6, 4, arc=1.1, volets="Accent"), V(0, 4, arc=1.1, volets="Accent"), V(6, 4, arc=1.1, volets="Accent")]),
           (29, 13, -14, "pierre", [V(-6, 3.4, h=4.8), V(0, 3.4, h=4.8), V(6, 3.4, h=4.8)])]
    etages(a, w, niv)
    socle(a, w, sauf=((-7.9, -3.3), (-0.6, 7.8)))
    # grande baie de marchandises : deux vantaux de bois cintrés, imposte de fer
    for s in (-1, 1):
        with a.at(3.6 + s * 4.2, -13.3, 0.5, rz=-s * 4 if s < 0 else 4):
            for i in range(5 if a.d else 1):
                lg = 4.1
                m = 5 if a.d else 1
                xm = -s * lg * (i + 0.5) / m
                hh = 6.2 + 3.2 * math.sqrt(max(0, 1 - ((abs(xm) - 4.2) / 4.2) ** 2))
                a.boite("Accent", (xm, 0, hh / 2), (lg / m - 0.07, 0.35, hh), j=0.02 * a.d)
            if a.d:
                for k in (1.4, 5.4):
                    a.boite("Trim", (-s * 1.9, -0.25, k), (3.7, 0.14, 0.4), sans="y+")
                a.poutre("Wood", (-s * 0.4, -0.24, 1.7), (-s * 3.8, -0.24, 5.1), 0.4, 0.2, haut=(0, 1, 0))
    if a.d:
        pin, pex = F.arc_pts(-0.6, 7.8, 6.9, 3.4, 9), F.arc_pts(-1.9, 9.1, 6.9, 4.9, 9)
        for i in range(9):
            q = [pin[i], pin[i + 1], pex[i + 1], pex[i]]
            a.extrude("Stone", [(p, -14, k) for p, k in q], (0, -0.35 - (0.25 if i == 4 else 0.08 * (i % 2)), 0), (False, True))
    bandeau(a, w, 15, -14)
    bandeau(a, w, 29, -14)
    bandeau(a, w, 42, -14, h=0.9, s=0.7)
    # pignon à redents
    prof, dem = [], []
    for i in range(5):
        dem.append((10 - 2 * i, 45.4 + 3.3 * i))
    g = []
    for x, z in dem:
        g += [(-x, z), (-x + 2, z)]
    g[-1] = (0, dem[-1][1])
    prof = g + [(-x, z) for x, z in reversed(g[:-1])]
    a.mur("Stone", -10, 10, prof, 1.0, trous([dict(t="fen", x=0, z=44, l=4.2, h=6.6, arc=1.4), dict(t="rond", x=0, z=54, l=2.4, h=2.4)]), z0=42, y=-14, bouts=True)
    a.redents("Stone", prof, 1.0, -14)
    for i, (x, z) in enumerate(dem):
        for s in ((-1, 1) if i < 4 else (0,)):
            a.boite("Stone", (s * (x - 1) if s else 0, -13.5, z + 0.2), (2.3 if s else 4.4, 1.7, 0.42), j=0.03 * a.d)
            if i < 4 and a.d:
                a.boite("Stone", (s * (x - 0.6), -13.5, z + 0.7), (0.8, 0.8, 0.7), haut=(0.1, 0.1), sans="z-")
    a.revol("Accent", (0, -13.5, dem[-1][1] + 0.4), [(0.5, 0), (0.3, 0.4), (0.55, 0.9), (0.2, 1.4), (0.12, 3.0), (0, 3.4)], 8)
    F.porte(a, 0, 44, 4.2, 6.6, 1.4, y=-14, tour="Stone", marche=False)
    baie(a, dict(t="rond", x=0, z=54, l=2.4, h=2.4), -14, "Glow")
    palan(a, 0, -14, 53.0, chute=8.5)
    arriere(a, w, 42, 16, [], haut=[(-10, 42), (0, 57.4), (10, 42)])
    toit_pignon(a, w, -13, 14.3, [(-10, 42), (0, 57.6)])
    F.cheminee(a, 5.2, 4, 46, 15)
    F.tirants(a, [(-9, 29.0), (9, 29.0), (-9, 15.0), (9, 15.0)], -14.4)
    F.potence(a, -2.0, -14, 11.6)
    F.enseigne(a, 9.2, -14, 14.0, F.motif_cle)
    a.moellons("Stone", -9, 9, 31, 40, -14, 5, 0.12)
    murs_col(a, w, 57)


def maison_2(a):
    """Étroite, tout en ardoise, oriel de cuivre."""
    w = 16
    niv = [(0, 15, -14, "pierre", [dict(t="porte", x=-3.6, z=0.5, l=4.6, h=8.2), V(3.6, 4.2, 4.6, 6.2, carreaux=(3, 3), volets=None)]),
           (15, 14, -14.8, "ardoise", [dict(t="oriel", x=0, z=1.2, l=8.4, h=10.6), ]),
           (29, 14, -14.8, "ardoise", [V(-3.9, 3.6, tour=None, appui="Wood", volets="Accent"), V(3.9, 3.6, tour=None, appui="Wood", volets="Accent")]),
           (43, 12, -14.8, "ardoise", [V(-3.9, 3.0, h=4.6, tour=None, appui="Wood"), V(3.9, 3.0, h=4.6, tour=None, appui="Wood")])]
    etages(a, w, niv)
    socle(a, w, sauf=((-6, -1.2),))
    F.corbeaux(a, (-7.2, -3.6, 0, 3.6, 7.2), -14, 15, 0.8)
    a.poutre("Wood", (-8, -14.75, 15.3), (8, -14.75, 15.3), 0.5, 1.0, ch=0.1)
    for z in (29, 43):
        a.poutre("Wood", (-8, -14.95, z), (8, -14.95, z), 0.5, 0.7, ch=0.1)
        if a.d:
            F.corbeaux(a, [-6 + 3 * i for i in range(5)], -14.8, z - 0.3, 0.1, l=0.4, h=0.7)
    # oriel : cinq pans, cuivre verdi, grandes vitres
    y, z0, z1 = -14.8, 16.2, 26.8
    pl = [(-4.4, 0), (-4.0, -1.6), (-2.2, -3.0), (2.2, -3.0), (4.0, -1.6), (4.4, 0)]
    for (x0, y0), (x1, y1) in zip(pl, pl[1:]):
        L = math.hypot(x1 - x0, y1 - y0)
        with a.at(x0, y + y0, 0, rz=math.degrees(math.atan2(y1 - y0, x1 - x0))):
            a.boite("Accent", (L / 2, 0.15, z0 + 1.2), (L, 0.4, 2.4), sans="y+")
            if a.d:
                a.boite("Accent", (L / 2, -0.12, z0 + 1.2), (L * 0.7, 0.16, 1.4), sans="y+")
            a.boite("Accent", (L / 2, 0.15, z1 - 0.6), (L, 0.45, 1.2), sans="y+")
            if L > 1.7:
                F.fenetre(a, L / 2, z0 + 2.4, L - 0.5, z1 - z0 - 3.6, y=0, prof=0.4, tour=None, appui=None, cadre="Accent", carreaux=(3 if L > 4 else 1, 3))
        a.poutre("Accent", (x0, y + y0, z0), (x0, y + y0, z1), 0.42, 0.42)
    pl3 = [(x, y + v) for x, v in pl]
    ap = Vector((0, y, z1 + 3.6))
    for (x0, y0), (x1, y1) in zip(pl3, pl3[1:]):
        a.face("Accent", [(x0 * 1.12, y0 - 0.4, z1), (x1 * 1.12, y1 - 0.4, z1), (x1 * 0.55, y0 * 0 + (y1 + y) / 2, z1 + 2.2), (x0 * 0.55, (y0 + y) / 2, z1 + 2.2)], (0, -1, 1))
        a.face("Accent", [(x0 * 0.55, (y0 + y) / 2, z1 + 2.2), (x1 * 0.55, (y1 + y) / 2, z1 + 2.2), ap], (0, -1, 1))
        a.face("Accent", [(x0 * 1.12, y0 - 0.4, z1), (x1 * 1.12, y1 - 0.4, z1), (0, y, z1)], (0, 0, -1))
        a.face("Accent", [(x0, y0, z0), (x1, y1, z0), (0, y, z0 - 2.6)], (0, -1, -1))
    # pignon très pointu en ardoise
    g = [(-8, 55), (0, 72), (8, 55)]
    t = trous([dict(t="fen", x=0, z=57.5, l=2.8, h=4.6, arc=1.2), dict(t="rond", x=0, z=65.2, l=1.6, h=1.6)])
    a.mur("Wall", -8, 8, g, 0.8, t, z0=55, y=-14.8, dos=False, dessus=False, bouts=False)
    if a.d:
        for i in range(15):
            z = 55 + i * 1.05
            h = 8 * (72 - z - 0.6) / 17
            if h > 0.5:
                essentes(a, "Roof", -h, h, z, z + 1.05, -14.8, [(u - .3, v + .3, q - .3, r + .3, s) for u, v, q, r, s in t], rang=1.05)
    F.fenetre(a, 0, 57.5, 2.8, 4.6, 1.2, y=-14.8, tour=None, appui="Wood")
    baie(a, dict(t="rond", x=0, z=65.2, l=1.6, h=1.6), -14.8, "Glow")
    toit_pignon(a, w, -16.2, 14.3, [(-8, 55), (-3.5, 63.6), (0, 72.6)])
    for s in (-1, 1):
        F.rives(a, [(s * 8, 54.6), (s * 3.5, 63.3), (0, 72.2)], -16.3, "Wood", 0.35, 0.9)
    a.revol("Accent", (0, -16.2, 72.6), [(0.4, 0), (0.25, 0.5), (0.45, 0.9), (0.1, 1.4), (0.06, 3.2), (0, 3.4)], 7)
    arriere(a, w, 55, 17, [V(0, 3, tour=None)], haut=[(-8, 55), (-3.5, 63.6), (0, 72.4), (3.5, 63.6), (8, 55)])
    F.cheminee(a, -4.8, 7, 58, 13)
    F.potence(a, 0.2, -14, 11.4)
    F.gouttiere(a, 7.6, -14.1, 0, 15)
    murs_col(a, w, 70)


def maison_3(a):
    """Pans de bois à deux encorbellements : l'accastilleur (visitable)."""
    w = 20
    niv = [(0, 15, -14, "pierre", [dict(t="porte", x=-5.8, z=0.5, l=4.6, h=8.6, enreg=True, angle=100), V(3.4, 3.6, 9.0, 6.8, carreaux=(5, 3), tour="Wood", appui="Wood")]),
           (15, 15, -15.2, "chaux", [V(-6.2, 4.2, 3, 5.6, tour=None, appui="Wood"), V(-2.6, 4.2, 3, 5.6, tour=None, appui="Wood"), V(5.4, 4.2, 4.6, 5.6, tour=None, appui="Wood", carreaux=(3, 3), fleurs=True)]),
           (30, 13, -16.4, "chaux", [V(-5, 3.6, 3, 5, tour=None, appui="Wood", volets="Accent"), V(5, 3.6, 3, 5, tour=None, appui="Wood", volets="Accent")])]
    etages(a, w, niv, visite=(0, 1), arr={1: [V(4.8, 4.5, tour=None)], 0: [V(4.8, 5, tour=None)]})
    socle(a, w, sauf=((-8.1, -3.5),))
    for z, y in ((15, -14), (30, -15.2)):
        F.corbeaux(a, [-9.4 + 18.8 * i / 6 for i in range(7)], y, z, 1.2)
        a.poutre("Wood", (-10, y - 1.15, z + 0.35), (10, y - 1.15, z + 0.35), 0.5, 1.2, ch=0.14)
        a.face("Wood", [(-10, y, z), (10, y, z), (10, y - 1.2, z), (-10, y - 1.2, z)], (0, 0, -1))
    F.colombage(a, -10, 10, 16, 30, -15.2, (-9.6, -4.4, -0.7, 2.4, 8.4, 9.6), croix=(), decharge=((-0.4, 2.1),), traverses=((-10, 10, 18.6),))
    F.colombage(a, -10, 10, 31, 43, -16.4, (-9.6, -2.4, 2.4, 9.6), croix=((-2.2, 2.2),), decharge=((-9.4, -7.6), (9.4, 7.6)), traverses=((-10, 10, 33.0),))
    # vitrine : auvent de cuivre et étal
    a.pan("Accent", (-1.6, -16.6, 11.0), (8.6, -16.6, 11.0), (8.2, -14.1, 12.8), (-1.2, -14.1, 12.8), rang=1.4, larg=1.7, ep=0.12, sous=0.16, manque=0)
    for x in (-1.2, 8.2):
        a.poutre("Trim", (x, -16.3, 11.0), (x, -14.1, 9.0), 0.2, 0.2)
    a.boite("Wood", (3.4, -15.2, 3.3), (9.6, 2.2, 0.35), j=0.03)
    for x in (-0.8, 7.6):
        a.poutre("Wood", (x, -16.1, 3.1), (x, -14.2, 1.2), 0.35, 0.35)
    if a.d:
        F.glene(a, 0.4, -15.3, 3.5, 0.9, 4, 0.13)
        F.poulie(a, 2.6, -15.3, 4.1, 0.55)
        F.poulie(a, 3.9, -15.5, 4.0, 0.45)
        F.bouee(a, 6.2, -15.3, 3.5, 0.5)
    toit_rue(a, w, -17.2, 14.6, 43, 59, yf=-1.0)
    flancs(a, w, -16.4, 14, 43, 59, yf=-1.0)
    for x in (-4.6, 4.6):
        F.lucarne(a, x, -14.6, 44.5, 4.2, 5.0, 8.5)
    F.cheminee(a, 7.0, 3.5, 52, 11)
    F.enseigne(a, -1.9, -14, 13.6, F.motif_ancre)
    F.potence(a, -9.0, -14, 11.5, lg=2.0)
    col_visite(a, w, (0.5, 15.5, 30.5), porte_x=-5.8)
    a.col((0, 0, 45), (w, 30, 29))


def col_visite(a, w, sols, porte_x, lp=4.6, hp=8.6, esc=True):
    """Collisions d'une maison visitable : murs, baie de porte, planchers percés de l'escalier (le long du mur est, x > 0)."""
    z1 = sols[-1]
    for s in (-1, 1):
        a.col((s * (w / 2 - 0.45), 0, z1 / 2), (0.9, 28, z1))
    a.col((0, 13.55, z1 / 2), (w, 0.9, z1))
    g, d = porte_x - lp / 2, porte_x + lp / 2
    a.col(((-w / 2 + g) / 2, -13.55, z1 / 2), (g + w / 2, 0.9, z1))
    a.col(((w / 2 + d) / 2, -13.55, z1 / 2), (w / 2 - d, 0.9, z1))
    a.col((porte_x, -13.55, (z1 + 0.5 + hp) / 2), (lp, 0.9, z1 - 0.5 - hp))
    a.col((0, 0, sols[0] / 2), (w, 28, sols[0]))
    xe = w / 2 - 0.9 - 4.2                                          # la trémie : x de xe au mur, y de -10.9 à 10.5
    for z in sols[1:2]:
        a.col(((-w / 2 + xe) / 2, 0, z - 0.5), (xe + w / 2, 28, 1.0))
        a.col(((xe + w / 2) / 2, 12.25, z - 0.5), (w / 2 - xe, 3.5, 1.0))
        a.col(((xe + w / 2) / 2, -12.45, z - 0.5), (w / 2 - xe, 3.1, 1.0))
    a.col((0, 0, sols[-1] - 0.5), (w, 28, 1.0))


def maison_4(a):
    """Le château de poupe : la façade est l'arrière d'un vaisseau remonté pierre à pierre."""
    w = 24
    niv = [(0, 15, -14, "pierre", [dict(t="porte", x=0, z=0.5, l=6.0, h=7.4, arc=3.0), V(-8, 4.4, 3.2, 5.4, arc=1.2), V(8, 4.4, 3.2, 5.4, arc=1.2)]),
           (15, 30, -14, "chaux", [])]
    etages(a, w, niv, arr={1: [V(-6, 5, tour=None), V(6, 5, tour=None), V(-6, 19, tour=None), V(6, 19, tour=None)]})
    socle(a, w, sauf=((-3.1, 3.1),))
    # section de la poupe : (z, demi-largeur, avancée)
    S = [(13.2, 6.5, 0.4), (15.5, 9.6, 1.6), (18.0, 11.0, 2.6), (21.0, 11.6, 3.1), (30.5, 11.3, 3.7), (31.5, 11.4, 3.9), (40.5, 10.2, 4.5), (42.0, 10.2, 4.7), (47.0, 9.0, 5.1)]

    def sec(z):
        for (z0, l0, y0), (z1, l1, y1) in zip(S, S[1:]):
            if z <= z1:
                t = (z - z0) / (z1 - z0)
                return lerp(l0, l1, t), -14 - lerp(y0, y1, t)
        return S[-1][1], -14 - S[-1][2]

    def bordage(z0, z1, pas=1.05, p="WoodB"):
        n = max(1, round((z1 - z0) / pas)) if a.d else max(1, round((z1 - z0) / 5))
        for i in range(n):
            u, v = lerp(z0, z1, i / n), lerp(z0, z1, (i + 1) / n)
            (l0, y0), (l1, y1) = sec(u), sec(v)
            e = 0.16
            a.face(p, [(-l0, y0 - e, u), (l0, y0 - e, u), (l1, y1, v), (-l1, y1, v)], (0, -1, 0))
            a.face(p, [(-l0, y0 - e, u), (l0, y0 - e, u), (l0, y0, u), (-l0, y0, u)], (0, 0, -1))
            for s in (-1, 1):
                a.face(p, [(s * l0, y0 - e, u), (s * l0, -14, u), (s * l1, -14, v), (s * l1, y1, v)], (s, 0, 0))
    bordage(13.2, 21)
    bordage(28.5, 32)
    bordage(38.6, 47)
    l0, y0 = sec(13.2)
    a.face("WoodB", [(-l0, y0, 13.2), (l0, y0, 13.2), (l0, -14, 13.2), (-l0, -14, 13.2)], (0, 0, -1))
    # deux rangs de grandes fenêtres entre pilastres sculptés
    for z0, z1, nb in ((21.0, 28.5, 5), (32.0, 38.6, 5)):
        (lb, yb), (lh, yh) = sec(z0), sec(z1)
        for s in (-1, 1):
            a.face("WoodB", [(s * lb, yb, z0), (s * lb, -14, z0), (s * lh, -14, z1), (s * lh, yh, z1)], (s, 0, 0))
        for i in range(nb):
            u0, u1 = -1 + 2 * i / nb, -1 + 2 * (i + 1) / nb
            xb, xh = (u0 + u1) / 2 * lb, (u0 + u1) / 2 * lh
            lg = (u1 - u0) * min(lb, lh) - 1.1
            with a.at((xb + xh) / 2, yb + 0.45, 0):
                F.fenetre(a, 0, z0 + 0.3, lg, z1 - z0 - 1.6, 0.8, y=0, prof=0.5, tour=None, appui=None, cadre="Wood", carreaux=(3, 4))
                a.mur("WoodB", -lg / 2 - 0.6, lg / 2 + 0.6, z1, 0.4, [(-lg / 2, lg / 2, z0 + 0.3, z1 - 1.3, 0.8)], z0=z0, dos=False, dessus=False, bouts=False)
        for i in range(nb + 1):
            u = -1 + 2 * i / nb
            q0, q1 = Vector((u * (lb - 0.3), yb - 0.15, z0)), Vector((u * (lh - 0.3), yh - 0.15, z1))
            a.poutre("Accent", q0, q1, 0.8, 0.7, ch=0.12)
            if a.d:
                a.revol("Accent", q0 + Vector((0, -0.15, 0)), [(0.62, 0), (0.62, 0.4), (0.45, 0.7)], 8)
                a.revol("Accent", q1 + Vector((0, -0.15, -0.9)), [(0.42, 0), (0.7, 0.5), (0.7, 0.9)], 8)
    for z, s in ((20.8, 0.5), (28.9, 0.6), (31.8, 0.6), (39.0, 0.6)):       # lisses dorées par le cuivre
        l, y = sec(z)
        a.poutre("Accent", (-l - 0.2, y - 0.25, z), (l + 0.2, y - 0.25, z), 0.7, s, ch=0.1)
    if a.d:                                                         # balcon de poupe : balustres tournés
        l, y = sec(31.5)
        for i in range(19):
            x = lerp(-l, l, i / 18)
            a.revol("Accent", (x, y - 1.25, 29.3), [(0.14, 0), (0.24, 0.6), (0.12, 1.3), (0.16, 2.2)], 5)
        for z in (29.2, 31.6):
            a.poutre("Wood", (-l - 0.4, y - 1.25, z), (l + 0.4, y - 1.25, z), 0.8, 0.35)
        a.boite("Wood", (0, y - 0.4, 29.0), (2 * l + 0.8, 1.9, 0.35))
        F.corbeaux(a, [lerp(-l + 1, l - 1, i / 5) for i in range(6)], y + 0.3, 28.9, 1.2, p="WoodB", l=0.6, h=1.8)
    a.face("WoodB", [(-9.0, -19.1, 47), (9.0, -19.1, 47), (9.0, -14, 47), (-9.0, -14, 47)], (0, 0, 1))
    # couronnement cintré, cartouche et trois fanaux
    c = F.arc_pts(-9.0, 9.0, 47, 4.2, 12 if a.d else 6)
    a.extrude("WoodB", [(x, -19.1, z) for x, z in c], (0, 1.2, 0))
    a.tube("Accent", [(x, -19.2, z) for x, z in F.arc_pts(-9.2, 9.2, 47, 4.5, 12)], 0.42, 6)
    a.revol("Accent", (0, -19.2, 47.2), [(2.3, 0), (2.3, 0.25), (1.8, 0.45), (1.5, 0.2), (0, 0.35)], 16, rot(90))
    if a.d:
        for i in range(8):                                          # soleil sculpté du cartouche
            t = TAU * i / 8
            a.poutre("Accent", (1.9 * math.cos(t), -19.45, 47.2 + 1.9 * math.sin(t)), (3.3 * math.cos(t), -19.4, 47.2 + 3.3 * math.sin(t)), 0.5, 0.3, haut=(0, 1, 0), l2=0.12)
    for x, z, e in ((-8.6, 51.6, 1.5), (0, 56.4, 2.0), (8.6, 51.6, 1.5)):
        zb = 47 if x else 51
        a.tube("Accent", [(x, -19.0, zb), (x, -19.4, zb + 0.9), (x, -19.4, z - 2.1 * e)], 0.16, 5)
        F.lanterne(a, x, -19.4, z, e, n=6)
    # toit d'ardoise à croupe derrière la poupe
    a.mur("Wall", -12, 12, [(-12, 45), (0, 60), (12, 45)], 0.8, z0=45, y=-14, dos=False, dessus=False, bouts=False)
    toit_pignon(a, w, -14.6, 14.3, [(-12, 45), (0, 60.4)])
    arriere(a, w, 45, 15, [V(0, 4, tour=None)], haut=[(-12, 45), (0, 60), (12, 45)])
    F.cheminee(a, -6, 6, 50, 13)
    F.cheminee(a, 6, -2, 50, 14)
    for x in (-4.6, 4.6):
        F.potence(a, x, -14, 10.6, lg=2.0)
    murs_col(a, w, 60)


def maison_5(a):
    """Pignon en cloche, balcon : la maison de Tilda (visitable)."""
    w = 20
    niv = [(0, 15, -14, "pierre", [dict(t="porte", x=-4.6, z=0.5, l=4.6, h=8.6, arc=1.4, enreg=True, angle=95), V(5, 4, 4, 5.6, arc=1.3)]),
           (15, 15, -14, "chaux", [V(-5.4, 3.8, 3, 6, volets="Accent"), V(0.4, 3.8, 3, 6, volets="Accent"), V(6.2, 3.8, 3, 6, volets="Accent")]),
           (30, 12, -14, "chaux", [V(-5.4, 0.8, 3.4, 7.6, arc=1.2), V(5.4, 0.8, 3.4, 7.6, arc=1.2)])]
    etages(a, w, niv, visite=(0, 1), arr={0: [V(4.8, 5, tour=None)], 1: [V(-5, 4.5, tour=None), V(4.8, 4.5, tour=None)]})
    socle(a, w, sauf=((-6.9, -2.3),))
    bandeau(a, w, 15, -14)
    bandeau(a, w, 42, -14, h=0.9, s=0.8)
    # chaînes d'angle
    if a.d:
        for s in (-1, 1):
            for i in range(20):
                lg = 1.9 if i % 2 else 1.2
                a.boite("Stone", (s * (10 - lg / 2), -14.12, 16.2 + i * 1.32), (lg, 0.28, 1.22), j=0.02, sans="y+")
    # balcon filant à garde-corps de fer
    a.boite("Stone", (0, -15.2, 30.1), (17, 2.6, 0.6), j=0.02, sans="y+")
    F.corbeaux(a, (-7.6, -2.6, 2.6, 7.6), -14, 29.8, 2.2, p="Stone", l=0.9, h=2.4)
    for (x0, y0, x1, y1) in ((-8.3, -16.3, 8.3, -16.3), (-8.3, -16.3, -8.3, -14), (8.3, -16.3, 8.3, -14)):
        L = math.hypot(x1 - x0, y1 - y0)
        n = max(2, round(L / 1.15)) if a.d else 3
        for i in range(n + 1):
            x, y = lerp(x0, x1, i / n), lerp(y0, y1, i / n)
            a.poutre("Trim", (x, y, 30.4), (x, y, 33.8), 0.13)
            if i < n and a.d and L > 3:
                a.tube("Trim", [(x + 0.57 + 0.38 * math.cos(k * TAU / 7), y, 32.1 + 0.62 * math.sin(k * TAU / 7)) for k in range(7)], 0.05, 3, ferme=True)
        for z in (30.7, 33.8):
            a.poutre("Trim", (x0, y0, z), (x1, y1, z), 0.24, 0.2)
    # pignon en cloche
    g = [(-10, 42), (-10, 44.6), (-9.2, 45.2), (-8.2, 46.6), (-7.4, 48.8), (-6.8, 51.0), (-5.6, 53.4), (-3.9, 55.4), (-2.0, 56.5), (0, 56.9)]
    g = g + [(-x, z) for x, z in reversed(g[:-1])]
    a.mur("Wall", -10, 10, g, 1.0, trous([dict(t="rond", x=0, z=45.6, l=3.6, h=3.6)]), z0=42, y=-14, dos=True, bouts=False)
    baie(a, dict(t="rond", x=0, z=45.6, l=3.6, h=3.6), -14, "Glow")
    for (x0, z0), (x1, z1) in zip(g, g[1:]):
        if a.d or abs(x0) < 9.5:
            a.poutre("Stone", (x0, -13.5, z0 + 0.1), (x1, -13.5, z1 + 0.1), 1.6, 0.6)
    if a.d:
        for s in (-1, 1):                                           # volutes au pied de la cloche
            pts = [(s * (8.6 + 1.25 * (1 - k / 20) * math.cos(k * 0.55)), -14.25, 45.0 + 1.25 * (1 - k / 20) * math.sin(k * 0.55)) for k in range(17)]
            a.tube("Stone", pts, lambda t: 0.3 * (1 - 0.5 * t), 5)
    a.revol("Accent", (0, -13.5, 57.2), [(0.7, 0), (0.7, 0.4), (0.3, 0.8), (0.75, 1.6), (0.75, 1.9), (0.25, 2.6), (0.1, 4.6), (0, 4.8)], 8)
    toit_pignon(a, w, -13.2, 14.3, [(-10, 42), (-4.6, 50.4), (0, 54.2)])
    arriere(a, w, 42, 12, [V(0, 2.5, h=4, tour=None)], haut=[(-10, 42), (-4.6, 50.2), (0, 54), (4.6, 50.2), (10, 42)])
    F.cheminee(a, -6.0, 5, 47, 11)
    F.potence(a, -0.6, -14, 11.6)
    F.lanterne(a, 0, -15.6, 29.8, 0.9)
    a.moellons("Stone", -4, 9, 17, 27, -14, 6)
    F.tirants(a, [(-2.5, 28.4), (3.2, 28.4)], -14.05, s=0.9)
    if a.d:
        F.filet(a, [(0.6, -16.45, 33.9), (7.8, -16.45, 33.9), (7.4, -16.7, 27.0), (1.4, -16.7, 27.6)], 9, 8, 0.5, l=0.1, flotteurs=7, bruit=0.15)
    col_visite(a, w, (0.5, 15.5, 30.5), porte_x=-4.6)
    a.col((0, 0, 42.5), (w, 28, 24))


def maison_6(a):
    """La vigie : belvédère de cuivre au-dessus des toits, d'où l'on guette les voiles."""
    w = 16
    niv = [(0, 15, -14, "pierre", [dict(t="porte", x=3.4, z=0.5, l=4.6, h=8.0, arc=1.6), V(-3.8, 4.2, 3.6, 5.6)]),
           (15, 14, -14, "chaux", [V(-4, 3.8, volets="Accent"), V(4, 3.8, volets="Accent")]),
           (29, 13, -14, "chaux", [V(-4, 3.4, volets="Accent", ouvert=0.75), V(4, 3.4, volets="Accent")]),
           (42, 11, -14.7, "planches", [V(-4.6, 2.6, 2.6, 4.6, tour=None, appui="Wood"), V(0, 2.6, 2.6, 4.6, tour=None, appui="Wood"), V(4.6, 2.6, 2.6, 4.6, tour=None, appui="Wood")])]
    etages(a, w, niv)
    socle(a, w, sauf=((0.9, 5.9),))
    bandeau(a, w, 15, -14)
    bandeau(a, w, 29, -14, h=0.5, s=0.3)
    F.corbeaux(a, (-7.2, -2.4, 2.4, 7.2), -14, 42, 0.7)
    a.poutre("Wood", (-8, -14.8, 42.2), (8, -14.8, 42.2), 0.6, 0.9, ch=0.1)
    toit_rue(a, w, -15.6, 14.6, 53, 63, yf=0)
    flancs(a, w, -14.7, 14, 53, 63)
    # belvédère octogonal
    n, r, z0 = 8, 4.6, 59
    a.revol("Wood", (0, 0, z0), [(r + 0.5, 0), (r + 0.5, 4.4), (r + 1.9, 5.2), (r + 1.9, 5.6)], n, rot(0, 0, 22.5))
    P = [(math.cos(TAU * (i + 0.5) / n), math.sin(TAU * (i + 0.5) / n)) for i in range(n)]
    zt = z0 + 5.6
    for i in range(n):
        (c0, s0), (c1, s1) = P[i], P[(i + 1) % n]
        R = r + 1.7
        for k in range(4 if a.d else 1):                            # balustrade
            t = k / 4
            a.poutre("Accent", (lerp(c0, c1, t) * R, lerp(s0, s1, t) * R, zt), (lerp(c0, c1, t) * R, lerp(s0, s1, t) * R, zt + 2.8), 0.3 if k == 0 else 0.14)
        a.poutre("Accent", (c0 * R, s0 * R, zt + 2.8), (c1 * R, s1 * R, zt + 2.8), 0.36, 0.26)
        q = r * 0.78
        a.poutre("Wood", (c0 * q, s0 * q, zt), (c0 * q, s0 * q, zt + 7), 0.5, 0.5, ch=0.08)
        a.face("Glow", [(c0 * q * .94, s0 * q * .94, zt + 1.8), (c1 * q * .94, s1 * q * .94, zt + 1.8), (c1 * q * .94, s1 * q * .94, zt + 6.6), (c0 * q * .94, s0 * q * .94, zt + 6.6)], (c0 + c1, s0 + s1, 0))
        a.face("Wood", [(c0 * q, s0 * q, zt), (c1 * q, s1 * q, zt), (c1 * q, s1 * q, zt + 1.8), (c0 * q, s0 * q, zt + 1.8)], (c0 + c1, s0 + s1, 0))
        for zz in (zt + 1.9, zt + 4.2, zt + 6.7) if a.d else ():
            a.poutre("Wood", (c0 * q, s0 * q, zz), (c1 * q, s1 * q, zz), 0.3, 0.24)
        if a.d:
            m = ((c0 + c1) / 2 * q * 0.97, (s0 + s1) / 2 * q * 0.97)
            a.poutre("Wood", (*m, zt + 1.8), (*m, zt + 6.6), 0.16)
    a.revol("Accent", (0, 0, zt + 7), [(r + 0.5, -0.4), (r + 0.6, 0), (r * 0.86, 0.7), (r * 0.72, 1.9), (r * 0.62, 2.6), (r * 0.36, 3.5), (0.5, 4.2), (0.4, 5.0), (0.75, 5.4), (0.4, 5.9), (0.1, 6.2), (0.08, 10.5), (0, 10.6)], 16)
    if a.d:                                                         # girouette en forme de brick
        z = zt + 15.2
        a.poutre("Trim", (-1.9, 0, z), (1.9, 0, z), 0.16)
        a.extrude("Trim", [(-1.5, 0.06, z + .2), (1.2, 0.06, z + .2), (1.7, 0.06, z + .8), (-1.7, 0.06, z + .7)], (0, -0.12, 0))
        a.extrude("Trim", [(-0.9, 0.05, z + 1), (0.1, 0.05, z + 1), (0.0, 0.05, z + 2.8), (-0.7, 0.05, z + 2.5)], (0, -0.1, 0))
        a.extrude("Trim", [(0.3, 0.05, z + 1), (1.2, 0.05, z + 1), (0.35, 0.05, z + 2.6)], (0, -0.1, 0))
    a.point("vigie", "vue", 0, -5.4, zt)
    F.potence(a, -0.6, -14, 11.6)
    F.enseigne(a, -7.4, -14, 13.8, F.motif_poisson, lg=3.2)
    F.gouttiere(a, -7.6, -14.1, 15, 41)
    F.cheminee(a, 5.4, 7, 54, 11, pots=1)
    a.moellons("Stone", -7, 7, 17, 40, -14, 6)
    murs_col(a, w, 64)


def maison_7(a):
    """Toit brisé et passage voûté : on traverse la maison pour gagner la rue de derrière."""
    w = 24
    pas_ = (3.0, 11.0)
    niv = [(0, 15, -14, "pierre", [dict(t="porte", x=-7.8, z=0.5, l=4.6, h=8.2), V(-2.0, 4.4, 3.4, 5.4), dict(t="arche", x=7, z=0, l=8, h=7.6, arc=4.0)]),
           (15, 14, -14, "pierre", [V(-8.4, 3.6, arc=1), V(-2.8, 3.6, arc=1), V(2.8, 3.6, arc=1), V(8.4, 3.6, arc=1)]),
           (29, 13, -14, "chaux", [V(-8.4, 3.2, volets="Accent"), V(-2.8, 3.2, volets="Accent"), V(2.8, 3.2, volets="Accent"), V(8.4, 3.2, volets="Accent", ouvert=0.1)])]
    etages(a, w, niv, arr={0: [dict(t="arche", x=-7, z=0, l=8, h=7.6, arc=4.0), V(5, 4.5, tour=None)]})
    socle(a, w, sauf=((-10.1, -5.5), pas_))
    # tunnel : murs, voûte à arcs doubleaux, pavage
    c = F.arc_pts(3, 11, 7.6, 4.0, 8 if a.d else 4)
    for (x0, z0), (x1, z1) in zip([(3, 0)] + c, c + [(11, 0)]):
        a.face("Stone", [(x0, -13.2, z0), (x0, 13.2, z0), (x1, 13.2, z1), (x1, -13.2, z1)], (7 - (x0 + x1) / 2, 0, 5 - (z0 + z1) / 2))
    a.boite("Stone", (7, 0, 0.12), (8, 28, 0.24), sans="z-")
    if a.d:
        for y in (-7, 0, 7):
            q = [(3.0, 0.2), *c, (11.0, 0.2)]
            i_ = [(7 + (x - 7) * 0.9, z * 0.955 if z > 1 else z) for x, z in q]
            for k in range(len(q) - 1):
                a.extrude("Stone", [(q[k][0], y - .5, q[k][1]), (q[k + 1][0], y - .5, q[k + 1][1]), (i_[k + 1][0], y - .5, i_[k + 1][1]), (i_[k][0], y - .5, i_[k][1])], (0, 1.0, 0))
        for yy, s in ((-14, -1), (14, 1)):
            pex = F.arc_pts(1.8, 12.0, 7.6, 5.3, 8)
            for i in range(8):
                q = [c[i], c[i + 1], pex[i + 1], pex[i]]
                a.extrude("Stone", [(p, yy, k) for p, k in q], (0, s * (0.3 + 0.12 * (i % 2)), 0), (False, True))
    F.lanterne(a, 7, -3.5, 11.0, 1.0)
    F.lanterne(a, 7, 3.5, 11.0, 1.0)
    bandeau(a, w, 15, -14)
    bandeau(a, w, 29, -14)
    bandeau(a, w, 42, -14, h=1.0, s=1.0)
    # brisis d'ardoise, terrasson de cuivre, lucarnes à capote
    for s, y in ((1, -14.6), (-1, 14.6)):
        with a.at(rz=0 if s > 0 else 180):
            a.pan("Roof", (-11.2, -14.6, 42.4), (11.2, -14.6, 42.4), (11.2, -10.4, 54), (-11.2, -10.4, 54), 1.15, 1.3, sous=0.4, pointe=0.0)
            a.pan("Accent", (-11.2, -10.9, 54), (11.2, -10.9, 54), (11.2, 0, 59), (-11.2, 0, 59), 5.4, 2.4, ep=0.12, sous=0.35, manque=0, desordre=0.0)
            a.poutre("Accent", (-11.2, -10.7, 54), (11.2, -10.7, 54), 0.7, 0.7, ch=0.14)
    for s in (-1, 1):
        prof = [(-14.4, 41), (-14.4, 43.2), (-10.6, 55.6), (0, 60.8), (10.6, 55.6), (14.4, 43.2), (14.4, 41)]
        a.extrude("Wall", [(s * 11.6 - 0.4, u, v) for u, v in prof], (0.8, 0, 0))
        for (u0, v0), (u1, v1) in zip(prof[1:6], prof[2:6]):
            a.poutre("Stone", (s * 11.6, u0, v0 + 0.1), (s * 11.6, u1, v1 + 0.1), 1.1, 0.4)
    for x in (-7.4, 0, 7.4):
        F.lucarne(a, x, -14.7, 43.6, 4.4, 5.4, 4.4, forme="cuivre")
    F.cheminee(a, -9.6, -3, 54, 11, p=4, pots=2)
    F.cheminee(a, 9.6, 3, 54, 11, p=4, pots=2)
    F.potence(a, -4.9, -14, 11.4)
    F.potence(a, 1.4, -14, 11.8, lg=2.0)
    F.gouttiere(a, -11.4, -14.05, 0, 41)
    F.tirants(a, [(-5.6, 29.2), (0, 29.2), (5.6, 29.2)], -14.45)
    for x0, x1 in ((-12, 3), (11, 12)):
        a.col(((x0 + x1) / 2, 0, 21), (x1 - x0, 28, 42))
    a.col((7, 0, 27), (8, 28, 30))
    a.col((0, 0, 50), (w, 28, 16))
    a.col((7, 0, 0.12), (8, 28, 0.24))
    a.point("passage_sud", "passage", 7, -14, 0.24)
    a.point("passage_nord", "passage", 7, 14, 0.24)


def maison_8(a):
    """Bois flotté : planches de naufrage, faîte affaissé, filets et poissons aux fenêtres."""
    w = 16
    niv = [(0, 14, -14, "pierre", [dict(t="porte", x=-3.4, z=0.5, l=4.6, h=8.2, pp="Accent", tour="WoodB"), V(4, 4.4, 4, 4.8, tour="WoodB", appui="WoodB")]),
           (14, 14, -15.0, "planches", [V(-3.8, 4, 3, 5, tour=None, appui="WoodB", volets="Accent", ouvert=0.85), V(4.2, 4, 3, 5, tour=None, appui="WoodB", volets="Accent")]),
           (28, 13, -15.8, "planches", [V(0, 3.4, 5.4, 5.6, tour=None, appui="WoodB", carreaux=(4, 3))])]
    etages(a, w, niv)
    socle(a, w, h=3.2, sauf=((-5.7, -1.1),))
    F.corbeaux(a, (-7, -2.4, 2.4, 7), -14, 14, 1.0, p="WoodB")
    F.corbeaux(a, (-7, 0, 7), -15, 28, 0.8, p="WoodB")
    for z, y in ((14.2, -15.05), (28.2, -15.85), (41, -15.9)):
        a.poutre("WoodB", (-8, y, z + a.u(-.1, .1)), (8, y, z + a.u(-.1, .1)), 0.6, 0.9, ch=0.12)
    for x in (-7.7, 7.7):
        a.poutre("WoodB", (x, -15.05, 14), (x * 0.99, -15.05, 28), 0.7, 0.5)
        a.poutre("WoodB", (x, -15.85, 28), (x, -15.85, 41), 0.7, 0.5)
    # pignon coupé (demi-croupe) et porte haute
    t = [(-1.9, 1.9, 42.2, 48.6)]
    g = [(-8, 41), (-3.0, 52), (3.0, 52), (8, 41)]
    a.mur("Wood", -8, 8, g, 0.7, t, z0=41, y=-15.8, dos=False, dessus=False, bouts=False)
    if a.d:
        for i in range(14):
            x = -8 + (i + 0.5) * 16 / 14
            zh = min(52, 41 + (8 - abs(x)) * 2.2) - 0.3
            z0 = 48.8 if abs(x) < 2 else 41.5
            if zh - z0 > 0.4:
                a.boite("Wood", (x, -15.92, (z0 + zh) / 2), (1.06, 0.24, zh - z0), j=0.03, sans="y+")
    F.porte(a, 0, 42.2, 3.8, 6.4, y=-15.8, tour=None, marche=False, pp="Accent")
    palan(a, 0, -15.8, 50.6, av=4.2, chute=11, charge="filet")
    toit_pignon(a, w, -13.5, 14.4, [(-8, 41), (0, 58.4)], creux=1.3)
    for s in (1, -1):                                               # demi-croupe et avant-toits
        q = [(-3.2 - 0.3, -17.2, 51.2), (3.5, -17.2, 51.2), (0, -13.5, 58.6)]
        if s > 0:
            a.pan("Roof", q[0], q[1], q[2], q[2], 1.4, 1.6, sous=0.35)
        a.pan("Roof", *(((s * 8, -17.2, 41), (s * 8, -13.5, 41), (0, -13.5, 58.4), (s * 3.5, -17.2, 51.0)) if s > 0 else
                        ((-8, -13.5, 41), (-8, -17.2, 41), (-3.5, -17.2, 51.0), (0, -13.5, 58.4))), 1.4, 1.6, sous=0.35)
        a.poutre("WoodB", (s * 8, -17.3, 40.8), (s * 3.4, -17.3, 51.0), 0.4, 0.9)
    a.poutre("WoodB", (-3.6, -17.3, 51), (3.6, -17.3, 51), 0.4, 0.9)
    arriere(a, w, 41, 17, [], haut=[(-8, 41), (0, 57.8), (8, 41)])
    F.cheminee(a, 4.6, 6, 45, 13, pots=1)
    F.potence(a, 0.4, -14, 11.0, lg=2.2)
    # corde à poissons et filet qui sèche
    F.corde(a, (-7.6, -15.6, 25.4), (7.6, -15.6, 25.6), 0.9)
    if a.d:
        for i in range(8):
            t_ = (i + 0.7) / 8.4
            F.poisson(a, lerp(-7.6, 7.6, t_), -15.6, lerp(25.4, 25.6, t_) - 3.6 * t_ * (1 - t_), a.u(1.4, 1.9), rz=a.u(-40, 40))
        F.filet(a, [(-7.4, -16.2, 40.6), (-3.2, -16.2, 40.6), (-3.8, -16.9, 31.4), (-7.2, -16.7, 32.4)], 6, 9, 0.4, l=0.1, flotteurs=4, bruit=0.12)
    F.algues(a, [(a.u(-7.5, 7.5), -14.45, a.u(0.8, 1.6)) for _ in range(8)], h=(0.6, 1.2))
    murs_col(a, w, 58)
