"""Grands rôles, lot 1 : deux tenues, deux visages, une coiffure, deux coiffes, deux objets tenus.

Ce n'est pas un second système : mêmes squelette, slots de couleur, noms d'objets et budget que art/blender/npc_modules.py
(<id>__<PartieR15>__<slot>, origine (0, 0, 0) entre les pieds). Les coiffures et barbes déjà en ligne sont réutilisées.
Rien d'existant n'est réécrit : sorties dans art/export/pnj_roles et art/preview/personnages.

Usage : bash tools/verrou_blender.sh blender -b -P art/blender/personnages/roles_01.py [-- --no-render | --vite] [--role a|b]
"""
import json
import math
import os
import sys

ICI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(ICI))
import bmesh  # noqa: E402
import bpy  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

import npc_modules as M  # noqa: E402
import npcs  # noqa: E402
from common import EXPORT, PREVIEW, reset  # noqa: E402
from npcs import V, Profile  # noqa: E402

SORTIE = os.path.join(EXPORT, "pnj_roles")
IMAGES = os.path.join(PREVIEW, "personnages")
TAU = math.tau
# un peu plus que les habitants pour la tenue et la coiffe, moins ailleurs : le total reste sous CHARACTER_MAX (8000)
M.BUDGET.update(outfits=3750, hats=780, accessories=560, hairs=980)


# ---------------------------------------------------------------- outils

def tube(part, key, pts, radii, sides=6, flat=1.0, axis=None, ferme=False):
    """Comme Part.path, sans retirer de points ; `ferme` : boucle."""
    pts = [Vector(p) for p in pts]
    n = len(pts)
    if isinstance(radii, (int, float)):
        radii = [radii] * n
    rings, cote = [], None
    for i, p in enumerate(pts):
        a = pts[(i - 1) % n] if ferme else pts[max(i - 1, 0)]
        b = pts[(i + 1) % n] if ferme else pts[min(i + 1, n - 1)]
        d = (b - a).normalized()
        if cote is None:
            cote = Vector(axis).cross(d) if axis else d.orthogonal()
        cote = (cote - d * cote.dot(d)).normalized()
        autre = d.cross(cote)
        rings.append([p + cote * math.cos(k / sides * TAU) * radii[i] + autre * math.sin(k / sides * TAU) * radii[i] * flat
                      for k in range(sides)])
    if ferme:
        rings.append(rings[0])
    part.loft(key, rings, not ferme, not ferme)


def toison(part, key, prof, zs, gonfle, dents=13, amp=0.03, n=26, creux=0.0, phase=0.0):
    """Anneau de fourrure : bourrelet à mèches, fermé dessus et dessous. gonfle(k) -> épaisseur."""
    rings = []
    m = len(zs) - 1
    for j, z in enumerate(zs):
        ring = []
        for i in range(n):
            t = i / n * TAU
            k = j / m
            meche = amp * math.sin(t * dents + phase + j * 1.9) * (0.4 + 0.6 * math.sin(math.pi * k))
            q = prof.pt(t, z, gonfle(k) + meche)
            q.z += amp * 0.9 * math.sin(t * dents + 1.2 + j) - creux * max(0.0, math.cos(t)) ** 3 * (1 - k)
            ring.append(q)
        rings.append(ring)
    part.loft(key, rings, True, True)


def natte(part, pts, r0, r1, tours, key="hair", cote=1):
    """Natte : deux brins qui s'enroulent l'un autour de l'autre."""
    a, b, c, d = [Vector(p) for p in pts]
    pas = 15
    for brin in (0, 1):
        ligne, rayons = [], []
        for i in range(pas + 1):
            u = i / pas
            q = a * (1 - u) ** 3 + b * 3 * u * (1 - u) ** 2 + c * 3 * u * u * (1 - u) + d * u ** 3
            r = r0 + (r1 - r0) * u
            ang = cote * (u * tours * TAU) + brin * math.pi
            q += V(math.cos(ang) * r * .55, math.sin(ang) * r * .45, 0)
            ligne.append(q)
            rayons.append(r * .78)
        tube(part, key, ligne, rayons, 5)
    return d


def fer_a_cheval(part, c, taille, rot, key="steel"):
    """Fer à cheval à plat dans le plan local XZ, branches vers le haut."""
    pts = []
    for i in range(9):
        a = math.radians(-215 + 250 * i / 8)
        pts.append(Vector(c) + rot @ V(math.cos(a) * taille * 0.82, 0, math.sin(a) * taille))
    tube(part, key, pts, [taille * k for k in (.17, .2, .22, .24, .25, .24, .22, .2, .17)], 4, 0.5, rot @ V(0, 1, 0))


def ceinture(part, key, prof, z, haut, infl, n=22):
    """Comme Part.band, chants compris."""
    part.loft(key, [[prof.pt(i / n * TAU, z + dz, k) for i in range(n)] for dz, k in
                    ((-haut / 2, -.03), (-haut / 2, infl - .012), (-haut * .36, infl), (haut * .36, infl),
                     (haut / 2, infl - .012), (haut / 2, -.03))], False, False)


def jupe(m, hem, ampleur, plis, creux, key="cloth", avant=0.0):
    """Bas de robe fermé dessous, dans LowerTorso. Renvoie son profil."""
    lt, h = m.p("LowerTorso"), m.hips
    w, f, b = h.dims(2.65)
    table = [(hem, w + ampleur, f + ampleur * .95, b + ampleur),
             ((hem + 2.65) / 2, w + ampleur * .55, f + ampleur * .5, b + ampleur * .55),
             (2.65, w + .04, f + .04, b + .04)]
    for z in (2.85, 3.03):
        ww, ff, bb = h.dims(z)
        table.append((z, ww + .03, ff + .03, bb + .03))
    prof = Profile(table, 2.2)
    n = 32
    rings = []
    for k in (0, .10, .28, .48, .68, .85, 1):
        z = hem + (3.03 - hem) * k
        prof_plis = max(0.0, min(1.0, (2.85 - z) / (2.85 - hem)))
        rings.append([prof.pt(i / n * TAU, z, creux * prof_plis ** .7 * math.sin(i / n * TAU * plis + 0.9 * math.sin(i / n * TAU * 2))
                              * (1 if abs(math.sin(i / n * TAU / 2)) > avant else 0.15)) for i in range(n)])
    dessous = [V(v.x * .84, v.y * .84, v.z + .10) for v in rings[0]]
    lt.loft(key, [dessous] + rings, True, True)
    m.garment("LowerTorso", "legs", h, [2.38, 2.60, 2.90], 0.0, 7, n=10)
    m.skirt = prof
    return prof, rings[0]


# ---------------------------------------------------------------- rôle A : tenue de la steppe

def tenue_a():
    m = M.Module("tenue_feutre_rouge", True, holds="RL", top="manteau", sleeves="long", boot="high", hem=0.62)
    u, lt, t = m.p("UpperTorso"), m.p("LowerTorso"), m.torso
    m.garment("UpperTorso", "cloth", t, [2.97, 3.15, 3.42, 3.68, 3.86, 4.05, 4.20, 4.32, 4.39], 0.008, 7, n=22)
    jp, bas = jupe(m, 0.62, 0.27, 7, 0.035)

    # le manteau se croise : large galon du cou au flanc droit, puis jusqu'en bas
    galon = [V(.13, -.15, 4.38), t.front(.06, 4.22, .03), t.front(-.13, 4.03, .035), t.front(-.33, 3.84, .035),
             t.pt(-1.02, 3.66, .035), t.pt(-1.08, 3.35, .04), t.pt(-1.02, 3.0, .05)]
    tube(u, "accent", galon, [.05, .065, .07, .07, .065, .06, .055], 6, .42, (0, 1, 0))
    for p in (galon[2], galon[3], galon[4]):
        u.ball("steel", p + V(-.01, -.035, .0), (.042, .03, .042), 1)
    tube(lt, "accent", [jp.pt(-.92, z, .045) for z in (3.0, 2.5, 1.9, 1.3, .72)], [.05, .055, .058, .062, .065], 6, .42,
         (-.8, -.6, 0))
    # ourlet de laine
    toison(lt, "leather", Profile([(.56, *jp.dims(.62)), (.86, *jp.dims(.86))], 2.2), (.54, .62, .74, .84),
           lambda k: .015 + .065 * math.sin(math.pi * k), 10, .032, 30)

    # large ceinture d'étoffe, sangle de cuir et plaques forgées
    ceinture(lt, "accent", jp, 2.90, .36, .065)
    ceinture(lt, "leather", jp, 2.93, .13, .095)
    for a in (-.62, -.22, .22, .62):
        c = jp.pt(a, 2.93, .115)
        lt.box("steel", c, (.15, .035, .17), Matrix.Rotation(a, 4, "Z"))

    # tablier de forge, court devant, coins coupés
    def tablier(a, v):
        x = (a - .5) * 2
        z = 1.18 + .30 * abs(x) ** 3 + (2.80 - 1.18 - .30 * abs(x) ** 3) * v
        return jp.pt(x * (.74 - .10 * v), z, .085 + .012 * math.sin(a * 13) * (1 - v))

    lt.sheet("wood", tablier, 13, 8, .03)
    tube(lt, "accent", [tablier(i / 8, 0) + V(0, -.012, 0) for i in range(9)], .022, 4)

    # trois fers à cheval sur la hanche gauche
    for i, (a, z) in enumerate(((.98, 2.36), (1.30, 2.20), (1.62, 2.38))):
        c = jp.pt(a, z, .13)
        rot = Matrix.Rotation(a, 4, "Z") @ Matrix.Rotation(.12 * (i - 1), 4, "Y")
        fer_a_cheval(lt, c, .20, rot)
        tube(lt, "leather", [jp.pt(a, 2.90, .11), c + V(0, 0, -.14)], .03, 4)
    # ruban noué à la hanche droite
    for dx, bas_z in ((-.02, 2.02), (.13, 2.16)):
        tube(lt, "blue", [jp.pt(-1.30 + dx, 2.86, .11), jp.pt(-1.33 + dx, 2.50, .14), jp.pt(-1.27 + dx, bas_z, .12)],
             [.035, .06, .05], 5, .25, (-1, 0, 0))
    lt.ball("blue", jp.pt(-1.25, 2.88, .12), (.065, .065, .06), 1)

    # col de mouton posé sur les épaules
    sw = m.shoulder
    epaules = Profile([(3.90, sw + .19, .36, .40), (4.10, sw + .17, .33, .38), (4.28, .46, .29, .32),
                       (4.42, .25, .22, .24)], 2.1)
    toison(u, "leather", epaules, (3.90, 3.98, 4.12, 4.27, 4.40, 4.47), lambda k: .02 + .07 * math.sin(math.pi * min(1, k + .1)),
           9, .05, 28, -.20)

    m.build_arms()
    for prefix in ("Right", "Left"):
        _, el, wr, _ = m.arm[prefix]
        d = (wr - el).normalized()
        la = m.p(prefix + "LowerArm")
        c = el.lerp(wr, .80)
        # manchettes de laine, comme l'ourlet
        tube(la, "leather", [c - d * .13, c - d * .08, c + d * .02, c + d * .10], [.11, .165, .17, .11], 9)
    sh, el, _, _ = m.arm["Left"]
    c = sh.lerp(el, .62)
    d = (el - sh).normalized()
    ua = m.p("LeftUpperArm")
    tube(ua, "blue", [c - d * .05, c - d * .03, c + d * .03, c + d * .05], [.13, .155, .155, .13], 9)
    for dx in (-.03, .06):
        tube(ua, "blue", [c + V(.13, -.07, 0), c + V(.20 + dx, -.10, -.16), c + V(.19 + dx, -.08, -.32)], [.03, .05, .012], 5, .3)
    m.build_legs()
    return m


def visage_a():
    return M.build_face("visage_pommettes", True, "age",
                        dict(jaw=1.06, chin=1.02, nose=1.0, nose_w=1.12, nose_hook=.008, eye_slant=.010, eye_open=.80,
                             eye_size=1.02, brow=.55, arch=.9, brow_w=1.05, lips=.95, mouth_w=.102, smile=.28))


def cheveux_a():
    m = M.Module("cheveux_nattes_cerclees", True)
    m.head = m.head_profile()
    m.scalp("braid", .045, 15, .24)
    # dessous refermé : une calotte ouverte peut finir retournée, et Roblox ne dessine pas l'envers
    bm = m.p("Head").bm
    bmesh.ops.holes_fill(bm, edges=[e for e in bm.edges if e.is_boundary], sides=0)
    M.fit_under_hats(m.p("Head"), m)
    h = m.p("Head")
    for s in (-1, 1):
        m.lock([m.on_face(s * .02, .90, .035), m.on_face(s * .17, .82, .06), m.on_face(s * .29, .64, .05),
                V(s * .36, -.08, m.hz(.36))], .062)
        bout = natte(h, [(s * .33, .02, 4.90), (s * .50, -.10, 4.52), (s * .46, -.56, 4.25), (s * .30, -.52, 3.32)],
                     .100, .066, 3.5, cote=s)
        for z, y, x, r in ((4.06, -.475, .405, .088), (3.48, -.512, .318, .080)):
            tube(h, "steel", [V(s * x, y, z - .045), V(s * x, y, z + .045)], r, 8)
        h.path("hair", [bout, bout + V(0, 0, -.16)], [.06, .012], 6)
    return m


def coiffe_a():
    """Haut bonnet de feutre, rebord de laine relevé, pendants aux tempes, pan sur la nuque."""
    m = M.Module("coiffe_feutre_haute", True)
    m.head = m.head_profile()
    h = m.p("Head")
    z = m.hz(.80)
    base = Profile([(z - .10, .44, .455, .46), (z + .30, .44, .455, .46)], 2.0, cy=.04)
    # calotte à six pans, pointe légèrement penchée en arrière
    rings = []
    for dz, r in ((-.02, .46), (.18, .47), (.38, .41), (.60, .27), (.80, .14), (.92, .055)):
        k = max(0.0, dz) / .92
        rings.append([V(math.sin(a) * rr, .04 + .10 * k * k - math.cos(a) * rr * 1.04, z + dz)
                      for a, rr in ((i / 18 * TAU, r * (1 + .03 * math.cos(i / 18 * TAU * 6))) for i in range(18))])
    h.loft("cloth", rings, True, True)
    for i in range(6):
        ligne = [ring[i * 3] for ring in rings[1:]]
        centre = V(0, .07, 0)
        tube(h, "accent", [p + (V(p.x, p.y, 0) - centre).normalized() * .008 for p in ligne], [.030, .030, .028, .022, .016], 4)
    h.ball("steel", V(0, .14, z + .96), (.085, .085, .10), 2)
    tube(h, "red", [V(0, .15, z + 1.02), V(.03, .25, z + 1.12), V(.05, .42, z + .98), V(.05, .50, z + .74)],
         [.02, .05, .06, .01], 6)
    toison(h, "leather", base, (z - .09, z - .03, z + .10, z + .22, z + .27), lambda k: .03 + .10 * math.sin(math.pi * k), 8,
           .038, 24)
    # plaque au front
    c = V(0, -.60, z + .10)
    h.ball("steel", c, (.095, .04, .095), 2)
    h.ball("blue", c + V(0, -.035, 0), (.045, .025, .045), 1)
    # pendants
    for s in (-1, 1):
        x = s * .475
        for i, (dz, r, key) in enumerate(((-.16, .04, "steel"), (-.25, .05, "blue"), (-.34, .04, "steel"), (-.43, .05, "red"))):
            h.ball(key, V(x, -.13, z + dz), r, 1)
        tube(h, "steel", [V(x, -.13, z - .46), V(x, -.13, z - .62)], [.022, .045], 5)
    # pan de feutre sur la nuque
    def pan(a, v):
        ang = math.pi + (a - .5) * 1.9
        zz = z + .0 - .62 * v
        r = .47 + .05 * v
        return V(math.sin(ang) * r, .04 - math.cos(ang) * r * 1.05, zz)

    h.sheet("cloth", pan, 13, 6, .035)
    tube(h, "accent", [pan(i / 8, 1) for i in range(9)], .026, 4)
    return m


def objet_a():
    """Marteau de forge à long manche, rubans noués sous la tête."""
    m = M.envelope("acc_masse_rubans", True)
    p, g = m.p("RightHand"), m.grip("Right")
    haut = V(g.x - .30, g.y - .04, 4.86)
    tube(p, "wood", [V(g.x - .02, g.y - .05, .06), V(g.x, g.y, g.z), V(g.x - .18, g.y - .02, 3.9), haut + V(0, 0, .26)],
         [.050, .058, .055, .060], 7)
    tube(p, "steel", [V(g.x - .02, g.y - .05, .0), V(g.x - .02, g.y - .048, .16)], [.05, .066], 7)
    tube(p, "leather", [V(g.x - .002, g.y - .005, g.z - .22), V(g.x - .028, g.y, g.z + .24)], .070, 7)
    # tête : carré d'un côté, panne fuyante de l'autre
    def section(x, hy, hz, dz=0.0):
        k = .72
        return [haut + V(x, yy * hy, zz * hz + dz) for yy, zz in
                ((1, k), (k, 1), (-k, 1), (-1, k), (-1, -k), (-k, -1), (k, -1), (1, -k))]

    p.loft("steel", [section(-.44, .12, .15), section(-.40, .165, .19), section(-.28, .165, .19), section(-.22, .125, .145),
                     section(.14, .125, .145), section(.24, .125, .12, .02), section(.40, .115, .035, .05)])
    tube(p, "accent", [haut + V(0, 0, .14), haut + V(0, 0, .24)], [.10, .085], 7)
    tube(p, "leather", [haut + V(0, 0, -.30), haut + V(0, 0, -.14)], [.075, .09], 7)
    c = haut + V(0, 0, -.27)
    for i, (key, ang, lg) in enumerate((("blue", -2.5, 1.15), ("red", -1.9, .90), ("linen", 2.75, 1.0), ("blue", -1.1, .72))):
        d = V(math.cos(ang), math.sin(ang) * .6, 0)
        tube(p, key, [c, c + d * .13 + V(0, 0, -.12 * lg), c + d * .22 + V(0, 0, -.45 * lg),
                      c + d * .15 + V(.03, 0, -.75 * lg), c + d * .27 + V(0, 0, -lg)], [.035, .06, .065, .062, .05], 4, .22,
             (d.y, -d.x, 0))
    return m


# ---------------------------------------------------------------- rôle B : tenue de la cathédrale

def tenue_b():
    m = M.Module("tenue_laine_blanche", False, holds="RL", top="aube", sleeves="long", boot="low", hem=.30)
    u, lt, t = m.p("UpperTorso"), m.p("LowerTorso"), m.torso
    m.garment("UpperTorso", "cloth", t, [2.97, 3.2, 3.45, 3.72, 3.95, 4.14, 4.28, 4.40], .008, 7, n=22)
    jp, bas = jupe(m, .30, .26, 10, .045, avant=.28)
    tube(lt, "accent", bas, .03, 5, ferme=True)

    # large panneau doré au milieu, brodé de lumignons clairs
    def panneau(a, v):
        x = (a - .5) * 2
        z = .78 + .26 * abs(x) + (3.02 - .78 - .26 * abs(x)) * v
        return jp.front(x * (.25 - .06 * v), z, .06)

    lt.sheet("accent", panneau, 9, 9, .03)
    u.sheet("accent", lambda a, v: t.front((a - .5) * 2 * (.19 + .02 * v), 2.98 + .8 * v, .05), 7, 5, .03)
    for z, k in ((1.22, 1.0), (1.72, .85), (2.18, .72), (2.58, .6)):
        c = jp.front(0, z, .10)
        tube(lt, "linen", [c + V(0, 0, -.11 * k), c + V(0, 0, -.03 * k), c + V(0, 0, .06 * k), c + V(0, 0, .19 * k)],
             [.03 * k, .085 * k, .06 * k, .008], 6, .35, (0, 1, 0))
    # cordon de ceinture, simple
    tube(lt, "leather", [jp.pt(i / 20 * TAU, 2.96 - .03 * math.cos(i / 20 * TAU), .07) for i in range(20)], .042, 6, ferme=True)
    for dx, zz in ((0, 1.75), (.10, 1.92)):
        tube(lt, "leather", [jp.pt(.72, 2.94, .09), jp.pt(.74 + dx, 2.4, .10), jp.pt(.72 + dx, zz, .09)], [.032, .028, .028], 5)
        lt.ball("leather", jp.pt(.72 + dx, zz, .09), (.05, .05, .07), 1)

    # chape : pèlerine blanc cassé à large bord doré, col haut, long pan derrière
    sw = m.shoulder
    prof = Profile([(3.52, sw + .30, .50, .50), (3.85, sw + .25, .46, .47), (4.12, sw + .20, .39, .42), (4.27, sw + .03, .33, .36),
                    (4.40, .29, .24, .27), (4.62, .33, .27, .31)], 2.1)
    n = 28
    rings = []
    for z in (3.52, 3.66, 3.88, 4.10, 4.26, 4.38, 4.48):
        k = max(0.0, (4.28 - z) / .76)
        ring = []
        for i in range(n):
            a = i / n * TAU
            q = prof.pt(a, z, .022 * math.sin(a * 9) * k)
            q.z -= .30 * k * max(0.0, math.cos(a)) ** 4 - .02 * k * abs(math.sin(a))
            ring.append(q)
        rings.append(ring)
    dedans = [V(v.x * .90, v.y * .90, v.z + .05) for v in rings[0]]
    u.loft("linen", [dedans] + rings, True, True)
    tube(u, "accent", [p + V(0, 0, .02) for p in rings[0]], .052, 5, ferme=True)
    tube(u, "accent", [V(math.sin(a) * .315, .02 - math.cos(a) * .265, 4.46 - .05 * math.cos(a)) for a in
                       (i / 18 * TAU for i in range(18))], .05, 6, ferme=True)

    def pan(a, v):
        x = (a - .5) * 2
        z = 3.62 - 3.02 * v
        y = .40 + .34 * v ** .9 + .045 * math.sin(a * 19) * (.2 + v) - .22 * abs(x) ** 3
        return V(x * (sw * 1.02 + .20 * v), y, z)

    u.sheet("linen", pan, 19, 9, .035)
    for bord in ([pan(0, j / 6) for j in range(7)], [pan(1, j / 6) for j in range(7)], [pan(i / 10, 1) for i in range(11)]):
        tube(u, "accent", bord, .045, 4)

    # fermail : un disque clair dans un anneau
    c = rings[3][0] + V(0, -.035, -.02)
    tube(u, "steel", [c + V(math.cos(a) * .125, 0, math.sin(a) * .125) for a in (i / 12 * TAU for i in range(12))], .030, 5,
         ferme=True)
    u.ball("flame", c, (.085, .04, .085), 2)

    m.build_arms()
    for prefix in ("Right", "Left"):
        _, el, wr, _ = m.arm[prefix]
        la = m.p(prefix + "LowerArm")
        d = (wr - el).normalized()
        cote = V(1, 0, 0)
        cote = (cote - d * cote.dot(d)).normalized()
        autre = d.cross(cote)

        def anneau(k, r, tombe):
            c = el.lerp(wr, k) + V(0, max(0.0, r - .12) * .75, 0)
            return [c + cote * math.cos(a) * r + autre * math.sin(a) * (r + tombe) for a in (i / 14 * TAU for i in range(14))]

        manche = [anneau(-.02, .125, 0), anneau(.25, .16, .01), anneau(.60, .175, .02), anneau(.97, .20, .05)]
        la.loft("cloth", manche + [anneau(.96, .165, .045), anneau(.80, .13, .02)], True, True)
        tube(la, "accent", anneau(.95, .203, .05), .034, 5, ferme=True)
    m.build_legs()
    return m


def visage_b():
    return M.build_face("visage_veilles", False, "age",
                        dict(jaw=.99, chin=1.03, nose=1.08, nose_len=1.08, nose_w=.95, eye_slant=-.011, eye_open=.84,
                             eye_size=1.03, brow=-1.1, arch=1.15, brow_w=1.05, lips=.85, mouth_w=.104, smile=.45))


def nimbe(part, c, rayon, epais, ouverture, n=18, key="accent"):
    """Anneau ouvert en haut, plus fort en bas, pointes effilées."""
    pts, rr = [], []
    for i in range(n + 1):
        u = i / n
        a = math.radians(90 + ouverture + (360 - 2 * ouverture) * u)
        pts.append(c + V(math.cos(a) * rayon, 0, math.sin(a) * rayon))
        rr.append(epais * (.28 + .72 * math.sin(math.pi * u) ** .7))
    tube(part, key, pts, rr, 6, .7, (0, 1, 0))
    return pts


def lumignon(part, c, k):
    tube(part, "flame", [c + V(0, 0, -.13 * k), c + V(0, 0, -.05 * k), c + V(0, 0, .05 * k), c + V(0, 0, .20 * k)],
         [.05 * k, .10 * k, .08 * k, .01], 8)


def coiffe_b():
    """Calotte blanche à bandeau doré ; derrière la tête, un grand anneau ouvert en haut et ses perles."""
    m = M.Module("coiffe_blanche_nimbe")
    m.head = m.head_profile()
    h = m.p("Head")
    z = m.hz(.80)
    n = 20
    rings = []
    for dz, k in ((-.04, .97), (.12, 1.0), (.26, .88), (.38, .62), (.45, .30), (.47, .06)):
        rings.append([V(math.sin(a) * .47 * k, .04 - math.cos(a) * .49 * k, z + dz) for a in (i / n * TAU for i in range(n))])
    h.loft("cloth", rings, True, True)
    h.loft("accent", [[V(math.sin(a) * .47 * k, .04 - math.cos(a) * .49 * k, z + dz + .07 * max(0, math.cos(a)) ** 6 * (dz > 0))
                       for a in (i / n * TAU for i in range(n))]
                      for dz, k in ((-.07, .96), (-.06, 1.04), (.07, 1.04), (.09, .96))], True, True)
    lumignon(h, V(0, -.50, z + .05), .62)
    c = V(0, .56, m.hz(.66))
    R = .70
    nimbe(h, c, R, .075, 24, 20)
    for deg in (-32, 10, 48, 132, 170, 212):
        a = math.radians(deg)
        d = V(math.cos(a), 0, math.sin(a))
        h.ball("accent", c + d * (R + .03), (.085, .06, .085), 1)
    # attaches au bandeau
    for s in (-1, 1):
        tube(h, "accent", [V(s * .30, .40, z + .01), V(s * .48, .52, z + .02), V(s * .68, .56, z + .03)], [.03, .03, .03], 4)
    # voile court sur la nuque
    def voile(a, v):
        ang = math.pi + (a - .5) * 2.0
        k = .47 + .05 * v
        return V(math.sin(ang) * k, .04 - math.cos(ang) * k * 1.04, z - .02 - .72 * v)

    h.sheet("linen", voile, 13, 6, .03)
    tube(h, "accent", [voile(i / 8, 1) for i in range(9)], .026, 4)
    return m


def objet_b():
    """Longue hampe claire : le même anneau ouvert, une flamme au milieu."""
    m = M.envelope("acc_hampe_anneau", True)
    p, g = m.p("RightHand"), m.grip("Right")
    haut, dehors = 5.10, .42

    def axe(z):
        # droite sous la main, penchée vers l'extérieur au-dessus : elle ne touche ni la robe ni la manche
        return V(g.x - dehors * max(0.0, z - g.z) / (haut - g.z), g.y - .05, z)

    tube(p, "wood", [axe(.05), axe(g.z), axe(3.6), axe(haut)], [.040, .050, .050, .046], 7)
    tube(p, "steel", [axe(0), axe(.14)], [.045, .058], 7)
    for z, r in ((4.66, .075), (haut, .088)):
        tube(p, "accent", [axe(z - .06), axe(z - .02), axe(z + .02), axe(z + .06)], [r * .7, r, r, r * .7], 7)
    c = axe(haut) + V(0, 0, .39)
    nimbe(p, c, .32, .060, 26, 16)
    tube(p, "steel", [c + V(0, 0, -.33), c + V(0, 0, -.20), c + V(0, 0, -.13), c + V(0, 0, -.10)], [.035, .03, .11, .115], 7)
    lumignon(p, c, 1.05)
    return m


# ---------------------------------------------------------------- catalogue

PIECES = {
    "a": {"faces": ("visage_pommettes", visage_a), "hairs": ("cheveux_nattes_cerclees", cheveux_a),
          "outfits": ("tenue_feutre_rouge", tenue_a), "hats": ("coiffe_feutre_haute", coiffe_a),
          "accessories": ("acc_masse_rubans", objet_a)},
    "b": {"faces": ("visage_veilles", visage_b), "outfits": ("tenue_laine_blanche", tenue_b),
          "hats": ("coiffe_blanche_nimbe", coiffe_b), "accessories": ("acc_hampe_anneau", objet_b)},
}
# pièces déjà en ligne que les rôles reprennent
REPRISES = {"b": {"hairs": "arriere", "beards": "courte"}}
# Couleurs et corpulence : recopiées telles quelles dans src/server/histoire/ApparencesRoles.lua
ROLES = {
    "a": dict(skin=(190, 142, 104), hair=(150, 148, 146), eyes=(84, 58, 40), build=(1.05, 1.04, 1.0),
              fabric=("feutre_rouge", (164, 48, 40), (222, 168, 76), (72, 48, 36))),
    "b": dict(skin=(232, 190, 156), hair=(196, 192, 186), eyes=(112, 130, 140), build=(.98, .98, 1.05),
              fabric=("laine_blanche", (240, 240, 238), (204, 160, 76), (122, 92, 64))),
}
VOISIN = dict(face="h_calme", hair="court", outfit="quotidien_h", skin=4, hairc=3, eyes=0, fabric=11)


def catalogue(roles):
    cat = {}
    for r in roles:
        for categorie, (ident, fn) in PIECES[r].items():
            if categorie == "outfits":
                M.OUTFITS.append(dict(id=ident, legs_slot="cuir"))
            objets, tris = M.realise(categorie, ident, fn())
            cat[(categorie, ident)] = dict(objects=objets, tris=tris)
            print("PIECE", categorie, ident, tris, "objets", len(objets))
    return cat


def coiffure_existante(nom):
    m = M.Module(M.hair_id(nom))
    m.head = m.head_profile()
    M.HAIR_BUILDERS[nom](m)
    M.fit_under_hats(m.p("Head"), m)
    return m


def barbe_existante(nom):
    m = M.Module("barbe_" + nom)
    m.head = m.head_profile()
    M.BEARDS[nom](m)
    return m


def existantes():
    """Pièces du dépôt reconstruites pour l'image seulement (jamais exportées ici)."""
    cat = {}

    def ajoute(categorie, ident, module):
        objets, tris = M.realise(categorie, ident, module)
        cat[(categorie, ident)] = dict(objects=objets, tris=tris)

    ajoute("hairs", "cheveux_arriere", coiffure_existante("arriere"))
    ajoute("hairs", "cheveux_court", coiffure_existante("court"))
    ajoute("beards", "barbe_courte", barbe_existante("courte"))
    visage = next(f for f in M.FACE_IDS if f[0] == VOISIN["face"])
    ajoute("faces", visage[0], M.build_face(*visage))
    ajoute("outfits", VOISIN["outfit"], M.build_outfit(next(o for o in M.OUTFITS if o["id"] == VOISIN["outfit"])))
    return cat


def poser(cat, pieces, couleurs, build, x, turn, z=0.0, scale=1.0, tete=False):
    root = bpy.data.objects.new("role", None)
    bpy.context.scene.collection.objects.link(root)
    root.location, root.rotation_euler = (x, 0, z), (0, 0, math.radians(turn))
    root.scale = tuple(v * scale for v in build)
    total = 0
    for cle in pieces:
        total += cat[cle]["tris"]
        for part, slot, obj in cat[cle]["objects"]:
            if tete and part not in ("Head", "UpperTorso", "LeftUpperArm", "RightUpperArm"):
                continue
            dup = obj.copy()
            dup.data = obj.data.copy()
            dup.data.materials[0] = M.slot_material(slot, couleurs[slot])
            dup.parent = root
            dup.hide_render = False
            bpy.context.scene.collection.objects.link(dup)
    return total


def pieces_de(r, sans=()):
    liste = [(c, i) for c, (i, _) in PIECES[r].items() if c not in sans]
    for c, nom in REPRISES.get(r, {}).items():
        liste.append((c, M.hair_id(nom) if c == "hairs" else "barbe_" + nom))
    return liste


def exporter(cat):
    os.makedirs(SORTIE, exist_ok=True)
    bpy.ops.object.select_all(action="DESELECT")
    for piece in cat.values():
        for _, _, obj in piece["objects"]:
            obj.select_set(True)
    bpy.context.view_layer.update()
    bpy.ops.export_scene.gltf(filepath=os.path.join(SORTIE, "roles_01.glb"), export_format="GLB", use_selection=True)
    with open(os.path.join(SORTIE, "roles_01.json"), "w", encoding="utf-8") as f:
        json.dump({"pieces": {i: {"categorie": c, "tris": p["tris"], "objets": [o.name for _, _, o in p["objects"]]}
                              for (c, i), p in cat.items()}}, f, indent=1, ensure_ascii=False)


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    roles = [args[args.index("--role") + 1]] if "--role" in args else ["a", "b"]
    vite = "--vite" in args
    reset()
    cat = catalogue(roles)
    if len(roles) == 2:
        exporter(cat)
    if "--no-render" in args:
        return
    cat.update(existantes())
    for piece in cat.values():
        for _, _, obj in piece["objects"]:
            obj.hide_render = True
    garde = {o.name for o in bpy.context.scene.collection.objects}
    npcs.stage()
    scene = bpy.context.scene
    scene.render.threads_mode, scene.render.threads = "FIXED", 2
    scene.cycles.samples = 10 if vite else 24
    garde |= {o.name for o in scene.collection.objects}
    os.makedirs(IMAGES, exist_ok=True)
    v = VOISIN
    voisin = [("faces", v["face"]), ("hairs", M.hair_id(v["hair"])), ("outfits", v["outfit"])]
    teintes_v = M.slot_colors(M.SKINS[v["skin"]], M.HAIR_COLORS[v["hairc"]], M.EYE_COLORS[v["eyes"]], M.FABRICS[v["fabric"]])
    for r in roles:
        d = ROLES[r]
        teintes = M.slot_colors(d["skin"], d["hair"], d["eyes"], d["fabric"])
        nom = {"a": "role_feutre_rouge", "b": "role_laine_blanche"}[r]
        # planche : face, trois quarts, profil, dos, habitant existant
        M.clear_scene(garde)
        for i, turn in enumerate((0, 38, 90, 180)):
            total = poser(cat, pieces_de(r), teintes, d["build"], i * 3.1, turn)
            npcs.pedestal(i * 3.1, 0, .95)
        poser(cat, voisin, teintes_v, (1, 1, 1), 4 * 3.1, 10)
        npcs.pedestal(4 * 3.1, 0, .95)
        print("PERSONNAGE", nom, "triangles", total)
        assert total <= M.CHARACTER_MAX, total
        npcs.shoot(os.path.join(IMAGES, nom + ".png"), (5.95, 0, 3.2), 16.6, 7.2, 1000 if vite else 1900, 3.0)
        M.clear_scene(garde)
        for i, turn in enumerate((0, 40)):
            poser(cat, pieces_de(r), teintes, d["build"], i * 2.6, turn, tete=True)
        npcs.shoot(os.path.join(IMAGES, nom + "_gros_plan.png"), (1.3, 0, 5.1), 5.2, 3.3, 800 if vite else 1500, 2.0)


if __name__ == "__main__":
    main()
