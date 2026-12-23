"""Mobilier et finitions intérieures du port. Assise à 2, table à 3,5 ; tout est posé à z = sol de l'étage."""
import math

from mathutils import Vector

import cote_port_formes as F
from cote_port_outils import PI, TAU, lerp, rot


def solives(a, x0, x1, y0, y1, z, nb, sens="x", s=0.9, h=1.2, p="Wood"):
    """Poutres sous plafond (dessus à z)."""
    for i in range(nb):
        t = (i + 0.5) / nb
        if sens == "x":
            y = lerp(y0, y1, t)
            a.poutre(p, (x0, y, z - h / 2), (x1, y, z - h / 2), s, h, ch=0.12, j=0.02)
        else:
            x = lerp(x0, x1, t)
            a.poutre(p, (x, y0, z - h / 2), (x, y1, z - h / 2), s, h, ch=0.12, j=0.02)


def plafond(a, x0, x1, y0, y1, z, p="Wood"):
    a.face(p, [(x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z)], (0, 0, -1))


def dallage(a, x0, x1, y0, y1, z, pas=3.2, p="Stone"):
    a.face(p, [(x0, y0, z - 0.06), (x1, y0, z - 0.06), (x1, y1, z - 0.06), (x0, y1, z - 0.06)], (0, 0, 1))
    nx, ny = max(1, round((x1 - x0) / pas)), max(1, round((y1 - y0) / pas))
    for i in range(nx):
        for j in range(ny):
            u0, u1, v0, v1 = lerp(x0, x1, i / nx) + .05, lerp(x0, x1, (i + 1) / nx) - .05, lerp(y0, y1, j / ny) + .05, lerp(y0, y1, (j + 1) / ny) - .05
            d = a.u(-0.02, 0.03)
            a.boite(p, ((u0 + u1) / 2, (v0 + v1) / 2, z - 0.05 + d), (u1 - u0, v1 - v0, 0.1), sans="z-", haut=(u1 - u0 - .1, v1 - v0 - .1))


def lambris(a, x0, x1, y, z, h, p="Wood", l=1.3):
    """Boiserie basse sur un mur (face -Y, dans un repère tourné au besoin)."""
    n = max(1, round((x1 - x0) / l))
    for i in range(n):
        x = lerp(x0, x1, (i + .5) / n)
        a.boite(p, (x, y - 0.08, z + h / 2), ((x1 - x0) / n - 0.07, 0.16, h), j=0.015, sans="y+ z-")
    a.poutre(p, (x0, y - 0.2, z + h), (x1, y - 0.2, z + h), 0.42, 0.24)
    a.poutre(p, (x0, y - 0.18, z + 0.2), (x1, y - 0.18, z + 0.2), 0.3, 0.4)


def pied_tourne(a, x, y, z, h, r=0.24, p="Wood"):
    a.revol(p, (x, y, z), [(r * .8, 0), (r, h * .08), (r * .7, h * .16), (r * 1.25, h * .4), (r * .7, h * .62), (r * 1.2, h * .74), (r * 1.2, h)], 7)


def table(a, x, y, z, l=6.0, p_=3.4, h=3.5, rz=0.0, p="Wood", col=True, tourne=True):
    with a.at(x, y, z, rz=rz):
        n = 4
        for i in range(n):
            a.boite(p, (0, -p_ / 2 + p_ * (i + .5) / n, h - 0.16), (l, p_ / n - 0.05, 0.32), j=0.02)
        for sx in (-1, 1):
            for sy in (-1, 1):
                if tourne:
                    pied_tourne(a, sx * (l / 2 - 0.55), sy * (p_ / 2 - 0.5), 0, h - 0.7)
                else:
                    a.poutre(p, (sx * (l / 2 - 0.5), sy * (p_ / 2 - 0.35), 0), (sx * (l / 2 - 0.6), sy * (p_ / 2 - 0.6), h - 0.3), 0.36)
            a.boite(p, (sx * (l / 2 - 0.55), 0, h - 0.52), (0.3, p_ - 0.7, 0.42))
        for sy in (-1, 1):
            a.boite(p, (0, sy * (p_ / 2 - 0.5), h - 0.52), (l - 1.0, 0.24, 0.42))
        if col:
            a.col((0, 0, h / 2), (l, p_, h))


def tabouret(a, x, y, z, h=2.0, p="Wood", r=0.72):
    a.revol(p, (x, y, z + h - 0.26), [(r * .85, 0), (r, 0.06), (r, 0.2), (r * .9, 0.26)], 9)
    for k in range(3):
        t = TAU * k / 3 + x
        a.poutre(p, (x + r * 1.0 * math.cos(t), y + r * 1.0 * math.sin(t), z), (x + r * .5 * math.cos(t), y + r * .5 * math.sin(t), z + h - 0.2), 0.2)


def banc(a, x, y, z, l=5.0, rz=0.0, p="Wood", h=2.0):
    with a.at(x, y, z, rz=rz):
        for i in (-1, 1):
            a.boite(p, (0, i * 0.34, h - 0.13), (l, 0.62, 0.26), j=0.02)
            a.boite(p, (i * (l / 2 - 0.7), 0, (h - 0.2) / 2), (0.28, 1.1, h - 0.2), haut=(0.28, 0.8), sans="z-")
        a.boite(p, (0, 0, h * 0.4), (l - 1.4, 0.2, 0.3))


def chaise(a, x, y, z, rz=0.0, p="Wood", s="Accent"):
    """Dossier vers +Y local."""
    with a.at(x, y, z, rz=rz):
        for sx in (-1, 1):
            a.poutre(p, (sx * 0.7, -0.65, 0), (sx * 0.66, -0.62, 1.9), 0.2)
            a.poutre(p, (sx * 0.7, 0.72, 0), (sx * 0.66, 0.95, 4.6), 0.22)
            a.boite(p, (sx * 0.68, 0, 0.7), (0.14, 1.3, 0.16))
        a.boite(p, (0, 0, 1.94), (1.65, 1.65, 0.2), j=0.01)
        a.boite(s, (0, -0.02, 2.1), (1.4, 1.35, 0.18), haut=(1.2, 1.15), sans="z-")
        for k, zz in enumerate((2.9, 3.6, 4.3)):
            a.boite(p, (0, 0.80 + 0.06 * k, zz), (1.3, 0.12, 0.34), j=0.01)


def bol(a, x, y, z, r=0.42, p="Accent", retourne=False):
    if retourne:
        a.revol(p, (x, y, z), [(r, 0), (r * .92, r * .4), (r * .5, r * .75), (r * .42, r * .85), (0, r * .85)], 9)
    else:
        a.revol(p, (x, y, z), [(r * .45, 0), (r * .5, r * .12), (r * .9, r * .45), (r, r * .85), (r * .9, r * .85), (r * .5, r * .35), (0, r * .3)], 9)


def bougie(a, x, y, z, h=0.9, p="Trim", feu=True):
    a.revol(p, (x, y, z), [(0.42, 0), (0.44, 0.08), (0.15, 0.14), (0.12, 0.3), (0.2, 0.36)], 8)
    a.revol("Sail", (x, y, z + 0.34), [(0.13, 0), (0.13, h), (0.03, h + 0.03)], 6)
    a.revol("Glow", (x, y, z + 0.36 + h), [(0.02, 0), (0.09, 0.14), (0.0, 0.42)], 5)
    if feu:
        a.point("bougie", "feu", x, y, z + h + 1, portee=16, couleur=[255, 176, 84])


def bouteille(a, x, y, z, e=1.0, p="Accent"):
    a.revol(p, (x, y, z), [(0.2 * e, 0), (0.24 * e, 0.06 * e), (0.24 * e, 0.62 * e), (0.09 * e, 0.86 * e), (0.09 * e, 1.15 * e), (0, 1.16 * e)], 7)


def livres(a, x0, x1, y, z, p=("WoodB", "Accent", "Wood"), h=(0.95, 1.35), prof=0.8):
    """Rang de livres : épaisseurs, hauteurs et teintes variées, quelques-uns penchés ; dos vers -Y."""
    x = x0
    while x < x1 - 0.12:
        e, hh = a.u(0.16, 0.34), a.u(*h)
        if x + e > x1:
            break
        inc = a.u(6, 14) if a.rng.random() < 0.1 else 0
        a.boite(a.rng.choice(p), (x + e / 2, y + a.u(-.05, .05), z + hh / 2), (e - 0.02, prof, hh), rot(0, inc), sans="z-")
        x += e + (0.15 if inc else 0)


def rayon(a, x, y, z, l=5.0, h=9.0, prof=1.5, niv=4, rz=0.0, contenu="port", p="Wood", col=True, dos=True):
    """Étagère garnie, face vers -Y local. contenu : port, livres, bouteilles, pots."""
    with a.at(x, y, z, rz=rz):
        for s in (-1, 1):
            a.boite(p, (s * (l / 2 - 0.12), 0, h / 2), (0.26, prof, h), j=0.015, sans="z-")
        if dos:
            n = max(1, round(l / 1.2))
            for i in range(n):
                a.boite(p, (-l / 2 + l * (i + .5) / n, prof / 2 - 0.06, h / 2), (l / n - .05, 0.12, h - .1), sans="y+ z-" if col else "z-")
        a.boite(p, (0, -0.05, h), (l + 0.4, prof + 0.3, 0.3), j=0.01)
        for k in range(niv):
            zz = 0.5 + k * (h - 0.8) / niv
            a.boite(p, (0, 0, zz), (l - 0.3, prof - 0.1, 0.2), j=0.01)
            u0, u1, zp = -l / 2 + 0.4, l / 2 - 0.4, zz + 0.1
            if contenu == "livres":
                livres(a, u0, u1 - a.u(0, l * .25), -0.05, zp, h=(0.9, min(1.4, (h - .8) / niv - .5)))
            elif contenu == "bouteilles":
                x_ = u0 + .1
                while x_ < u1:
                    bouteille(a, x_, a.u(-.3, .2), zp, a.u(0.85, 1.15), a.rng.choice(("Accent", "Trim", "Accent")))
                    x_ += a.u(0.45, 0.8)
            elif contenu == "pots":
                x_ = u0 + .4
                while x_ < u1:
                    r = a.u(0.3, 0.5)
                    a.revol(a.rng.choice(("Accent", "Stone", "Wood")), (x_, 0, zp), [(r * .7, 0), (r, r * .7), (r * .9, r * 1.5), (r * .6, r * 1.9), (r * .7, r * 2.1), (0, r * 2.15)], 8)
                    x_ += r * 2.3
            else:
                x_ = u0 + .5
                while x_ < u1 - .3:
                    q = a.rng.randint(0, 4)
                    if q == 0:
                        F.glene(a, x_ + .1, 0, zp - .02, 0.55, 3, 0.09)
                    elif q == 1:
                        F.poulie(a, x_, 0, zp + 0.5, 0.42)
                    elif q == 2:
                        F.lanterne(a, x_, 0, zp + 1.55, 0.7, feu=False, n=6)
                    elif q == 3:
                        a.boite(p, (x_, 0, zp + .35), (0.9, 0.9, 0.7), j=0.03, sans="z-")
                    else:
                        F.bouee(a, x_, 0, zp, 0.36)
                    x_ += a.u(1.1, 1.5)
        if col:
            a.col((0, 0, h / 2), (l, prof, h))


def lit(a, x, y, z, rz=0.0, l=3.8, L=7.2, p="Wood", drap="Sail", couv="Accent", col=True):
    """Lit clos de marin : tête vers +Y local."""
    with a.at(x, y, z, rz=rz):
        for sy, h in ((1, 4.6), (-1, 3.0)):
            for sx in (-1, 1):
                pied_tourne(a, sx * (l / 2), sy * L / 2, 0, h, 0.26)
            for i in range(4):
                a.boite(p, (-l / 2 + l * (i + .5) / 4, sy * L / 2, h * 0.55), (l / 4 - .05, 0.2, h * 0.62), j=0.01)
            a.boite(p, (0, sy * L / 2, h * 0.88), (l, 0.34, 0.4))
        for sx in (-1, 1):
            a.boite(p, (sx * l / 2, 0, 1.3), (0.25, L, 0.8), j=0.01)
        a.boite(drap, (0, 0, 1.9), (l - .3, L - .3, 0.9), haut=(l - .6, L - .6), sans="z-")
        a.boite(drap, (0, L / 2 - 1.1, 2.5), (l - 1.0, 1.5, 0.55), haut=(l - 1.6, 1.0), sans="z-", j=0.05)
        n = 7                                                       # couverture à plis
        g = [[(lerp(-l / 2 - 0.06, l / 2 + 0.06, i / n), yy, (2.45 + 0.05 * math.sin(i * 2.1 + yy)) if 0 < i < n else 1.5) for i in range(n + 1)] for yy in (L / 2 - 2.4, 0.6, -1.4, -L / 2 + 0.3)]
        a.nappe(couv, [r[::-1] for r in g], deux=False)
        if col:
            a.col((0, 0, 1.3), (l + .3, L + .3, 2.6))


def coffre(a, x, y, z, rz=0.0, l=3.4, p_=1.9, h=1.7, p="Wood", fer="Trim"):
    """Coffre de marin à couvercle bombé."""
    with a.at(x, y, z, rz=rz):
        for i in range(3):
            a.boite(p, (0, 0, h * .7 * (i + .5) / 3), (l, p_, h * .7 / 3 - .05), sans="z-")
        n = 6
        c = [(-p_ / 2 * math.cos(PI * i / n), h * .72 + h * .34 * math.sin(PI * i / n)) for i in range(n + 1)]
        a.extrude(p, [(-l / 2, u, v) for u, v in c], (l, 0, 0))
        for s in (-1, 0, 1):
            for (u0, v0), (u1, v1) in zip([(-p_ / 2, 0)] + c, c + [(p_ / 2, 0)]):
                q = Vector((0, (u0 + u1) / 2, (v0 + v1) / 2 - h * .4)).normalized() * 0.06
                a.poutre(fer, (s * l * .4 + q.x, u0 + q.y, v0 + q.z), (s * l * .4 + q.x, u1 + q.y, v1 + q.z), 0.26, 0.08, haut=(0, -(v1 - v0), (u1 - u0)))
        a.boite(fer, (0, -p_ / 2 - .08, h * .62), (0.5, 0.14, 0.6))
        a.col((0, 0, h / 2), (l, p_, h))


def tapis(a, x, y, z, l, p_, rz=0.0, p="Accent", bord="Sail"):
    with a.at(x, y, z, rz=rz):
        a.boite(p, (0, 0, 0.05), (l, p_, 0.1), sans="z-")
        for s in (-1, 1):
            a.boite(bord, (s * (l / 2 - .35), 0, 0.075), (0.18, p_ - .4, 0.1), sans="z-")
            a.boite(bord, (0, s * (p_ / 2 - .35), 0.075), (l - .4, 0.18, 0.1), sans="z-")
            for i in range(int(p_ / .4)):
                yy = -p_ / 2 + .2 + i * .4
                a.face(bord, [(s * l / 2, yy - .08, .04), (s * l / 2, yy + .08, .04), (s * (l / 2 + .4), yy + a.u(-.06, .06), .02)], (0, 0, 1))


def cheminee_int(a, x, y, z, h, rz=0.0, l=6.0, prof=2.2, pierre="Stone", feu=True, marmite=True):
    """Foyer de pierre adossé (dos vers +Y local), manteau de bois, braises, hotte jusqu'au plafond h."""
    with a.at(x, y, z, rz=rz):
        for s in (-1, 1):
            for i in range(4):
                a.boite(pierre, (s * (l / 2 - 0.55 - 0.05 * (i % 2)), -prof / 2, 0.65 + i * 1.25), (1.15 + 0.1 * (i % 2), prof, 1.18), j=0.03)
        a.boite("Wood", (0, -prof / 2 - 0.2, 5.4), (l + 0.8, prof + 0.7, 0.75), j=0.04)
        a.solide(pierre, [(-l / 2, -prof, 5.7), (l / 2, -prof, 5.7), (l / 2, 0, 5.7), (-l / 2, 0, 5.7), (-l * .3, -prof * .6, h), (l * .3, -prof * .6, h), (l * .3, 0, h), (-l * .3, 0, h)],
                 [(0, 1, 5, 4), (1, 2, 6, 5), (3, 0, 4, 7)])
        a.face("Trim", [(-l / 2 + 1, -0.1, 0), (l / 2 - 1, -0.1, 0), (l / 2 - 1, -0.1, 5), (-l / 2 + 1, -0.1, 5)], (0, -1, 0))
        a.boite(pierre, (0, -prof / 2 - 0.5, 0.18), (l + .4, prof + 1.4, 0.36), j=0.03, sans="z-")
        for i in range(4):
            a.poutre("Wood", (-1.3 + a.u(-.2, .2), -0.6 - i * .28, 0.5 + (i % 2) * .3), (1.3 + a.u(-.2, .2), -0.8 - (3 - i) * .25, 0.55 + (i % 2) * .35), 0.36, 0.36, ch=0.08)
        for i in range(7 if feu else 0):
            t = -1.0 + i * .33
            hh = a.u(0.7, 1.7) * (1.2 - abs(t) * .6)
            a.revol("Glow", (t, -1.0 + a.u(-.25, .25), 0.75), [(0.12, 0), (0.24, hh * .3), (0.12, hh * .7), (0, hh)], 5)
        if feu:
            a.point("foyer", "feu", 0, -1.6, 1.8, portee=30, couleur=[255, 150, 70])
        if marmite:
            a.tube("Trim", [(0, -0.9, 5.0), (0, -0.9, 3.7)], 0.06, 4)
            a.revol("Trim", (0, -0.9, 2.3), [(0.5, 0), (0.95, 0.35), (1.0, 0.9), (0.8, 1.25), (0.95, 1.4), (0.8, 1.4), (0.7, 1.1), (0, 1.05)], 10)
            a.tube("Trim", [(0.85 * math.cos(PI * i / 6), -0.9, 3.6 + 0.8 * math.sin(PI * i / 6)) for i in range(7)], 0.05, 4)
        a.col((0, -prof / 2, h / 2), (l, prof, h))


def carte_murale(a, x, y, z, l=5.0, h=3.4, p="Sail"):
    """Carte marine clouée : côtes en relief, rose des vents (face -Y)."""
    a.boite(p, (x, y - 0.05, z), (l, 0.08, h), j=0.02, sans="y+")
    a.poutre("Wood", (x - l / 2 - .2, y - .1, z + h / 2), (x + l / 2 + .2, y - .1, z + h / 2), 0.22, 0.26)
    a.poutre("Wood", (x - l / 2 - .2, y - .1, z - h / 2), (x + l / 2 + .2, y - .1, z - h / 2), 0.22, 0.26)
    pts, z_ = [], z - h * .4
    for i in range(12):
        pts.append((x - l * .12 + l * .16 * math.sin(i * 1.3) + l * .05 * math.sin(i * 3.1), y - 0.12, z_ + h * .8 * i / 11))
    a.tube("Wood", pts, 0.05, 3)
    a.extrude("Accent", pts + [(x - l * .46, y - .12, z + h * .4), (x - l * .46, y - .12, z - h * .4)], (0, -0.02, 0), (False, True))
    for i in range(8):
        t = TAU * i / 8
        k = 0.62 if i % 2 == 0 else 0.34
        c = Vector((x + l * .3, y - .12, z - h * .2))
        d, s = Vector((math.sin(t), 0, math.cos(t))), Vector((math.cos(t), 0, -math.sin(t)))
        a.face("WoodB", [c + s * .1, c + d * k, c - s * .1], (0, -1, 0))


def suspension(a, x, y, z, chute, e=1.2):
    a.tube("Trim", [(x, y, z), (x, y, z - chute)], 0.07, 4)
    F.lanterne(a, x, y, z - chute, e)


def tableau_contrats(a, x, y, z, l=6.0, h=4.2):
    """Tableau de contrats : planches, avis punaisés de travers (face -Y)."""
    n = 6
    for i in range(n):
        a.boite("Wood", (x - l / 2 + l * (i + .5) / n, y - .12, z + h / 2), (l / n - .05, .24, h), j=0.02, sans="y+")
    for zz in (z, z + h):
        a.poutre("WoodB", (x - l / 2 - .2, y - .22, zz), (x + l / 2 + .2, y - .22, zz), .3, .4)
    for i in range(11):
        w, hh = a.u(.6, 1.0), a.u(.8, 1.3)
        c = Vector((x + (-1.02 + .41 * (i % 6)) * l * .42, y - .27 - .01 * i, z + h * (.72 if i < 6 else .3) + a.u(-.15, .15)))
        a.boite("Sail", c, (w, .02, hh), rot(0, a.u(-9, 9)), sans="y+")
        a.clous("Accent", [c + Vector((0, -.03, hh * .4))], (0, -1, 0), .1)
