"""Grands rôles, lot 2 : mêmes outils et même contrat que roles_01.py (pièces de npc_modules, noms neutres).

Chaque rôle a une silhouette à lui. L'aperçu applique les vraies proportions du jeu (NpcComposer.limbScale, membre par membre).

Usage : bash tools/verrou_blender.sh blender -b -P art/blender/personnages/roles_02.py
        [-- --no-render | --vite] [--role c,d,e,f] [--groupe]
"""
import json
import math
import os
import sys

ICI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, ICI)
import roles_01 as R  # noqa: E402
import bmesh  # noqa: E402
import bpy  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

from roles_01 import M, TAU, V, Profile, npcs, tube, toison, natte, ceinture, jupe, lumignon  # noqa: E402

LOT = "roles_02"
BUDGETS = dict(M.BUDGET)
COU = V(0, .02, 4.50)


def grossir_tete(m, k):
    """Tête d'enfant : agrandie depuis le cou, pour le visage, les cheveux et la coiffe ensemble."""
    bm = m.p("Head").bm
    # yeux plus bas, grand front, joues pleines : les proportions d'un enfant, pas un adulte réduit
    for v in bm.verts:
        z = v.co.z
        v.co.z = 4.55 + (z - 4.55) * .84 if 4.55 < z < 5.06 else (z - .0816 if z >= 5.06 else z)
        v.co.x *= 1 + .10 * math.exp(-((z - 4.84) / .20) ** 2)
    bmesh.ops.transform(bm, verts=bm.verts, matrix=Matrix.Translation(COU) @ Matrix.Scale(k, 4) @ Matrix.Translation(-COU))
    return m


def boucher(m, nom="Head"):
    """Referme les bords libres : une coque ouverte peut finir retournée, et Roblox ne dessine pas l'envers."""
    bm = m.p(nom).bm
    faces = bmesh.ops.holes_fill(bm, edges=[e for e in bm.edges if e.is_boundary], sides=0)["faces"]
    bmesh.ops.poke(bm, faces=faces)


def ruban(part, key, pts, large, mince=.3, axe=(0, 1, 0), cotes=6):
    tube(part, key, pts, large, cotes, mince, axe)


def tete(ident, femme):
    m = M.Module(ident, femme)
    m.head = m.head_profile()
    return m


def anneau_rond(c, rx, ry, n, tilt=0.0):
    return [V(c[0] + math.sin(a) * rx, c[1] - math.cos(a) * ry, c[2] + tilt * math.cos(a)) for a in
            (i / n * TAU for i in range(n))]


# ---------------------------------------------------------------- rôle C : l'enfant au seau

TETE_C = 1.32


def tenue_c():
    m = M.Module("tenue_petit_manteau", False, holds="RL", top="manteau", sleeves="long", boot="mid", hem=1.62, arms=1.12)
    # épaules étroites et ventre rond
    m.torso = Profile([(z, w * (.86 if z > 3.6 else .97), f * 1.08 + .05 * max(0, 1 - abs(z - 3.25) / .5), b)
                       for z, w, f, b in m.torso.table], 2.2)
    u, lt, t = m.p("UpperTorso"), m.p("LowerTorso"), m.torso
    m.garment("UpperTorso", "cloth", t, [2.97, 3.2, 3.45, 3.72, 3.95, 4.14, 4.28, 4.40], .010, 6, n=20)
    jp, _ = jupe(m, 1.62, .24, 6, .03)
    galon = [V(.12, -.18, 4.38), t.front(.02, 4.18, .035), t.front(-.20, 3.95, .04), t.pt(-.95, 3.72, .04),
             t.pt(-1.0, 3.35, .045), t.pt(-.95, 3.0, .055)]
    ruban(u, "accent", galon, [.06, .08, .085, .08, .075, .07], .42)
    for p in galon[1:4]:
        u.ball("wood", p + V(0, -.045, 0), (.05, .035, .05), 1)
    ruban(lt, "accent", [jp.pt(-.88, z, .05) for z in (3.0, 2.5, 2.0, 1.72)], [.07, .075, .08, .08], .42, (-.8, -.6, 0))
    toison(lt, "leather", Profile([(1.54, *jp.dims(1.62)), (1.86, *jp.dims(1.86))], 2.2), (1.52, 1.62, 1.76, 1.88),
           lambda k: .02 + .07 * math.sin(math.pi * k), 9, .035, 26)
    # ceinture d'étoffe trop longue, nouée devant
    ceinture(lt, "accent", jp, 2.92, .24, .07, 18)
    lt.ball("accent", jp.pt(.28, 2.90, .11), (.10, .075, .10), 2)
    for dx, bas in ((0, 2.02), (.16, 2.22)):
        ruban(lt, "accent", [jp.pt(.28, 2.86, .11), jp.pt(.28 + dx, 2.5, .13), jp.pt(.24 + dx * 1.4, bas, .14)], [.05, .08, .07], .25)
    # pièce cousue au coude et sur la hanche
    c = jp.pt(.95, 2.25, .035)
    lt.box("linen", c, (.28, .035, .26), Matrix.Rotation(.95, 4, "Z") @ Matrix.Rotation(.15, 4, "Y"))
    col = Profile([(4.20, .42, .32, .34), (4.48, .27, .27, .28)], 2.0)
    toison(u, "leather", col, (4.18, 4.26, 4.38, 4.48), lambda k: .03 + .07 * math.sin(math.pi * k), 7, .03, 20)
    m.build_arms()
    for prefix in ("Right", "Left"):
        _, el, wr, _ = m.arm[prefix]
        d = (wr - el).normalized()
        c = el.lerp(wr, .88)
        # manches trop longues, revers épais
        tube(m.p(prefix + "LowerArm"), "leather", [c - d * .16, c - d * .10, c + d * .06, c + d * .13], [.13, .195, .20, .14], 9)
    m.build_legs()
    return m


def visage_c():
    m = M.Module("visage_enfant_rieur", False, age=9, jaw=1.17, chin=.97, nose=.56, nose_w=1.20, nose_hook=-.02, nose_len=.72,
                 eye_size=1.32, eye_open=1.12, eye_gap=.150, eye_slant=.0, brow_w=.60, arch=1.5, brow=-.3, lips=.80, mouth_w=.086,
                 smile=1.3)
    m.build_head()
    boucher(m)
    return grossir_tete(m, TETE_C)


def cheveux_c():
    m = tete("cheveux_epis", False)
    m.scalp("short", .045, 9, .36)
    M.fit_under_hats(m.p("Head"), m)
    boucher(m)
    for x, r, bout in ((-.24, .82, .60), (-.13, .86, .665), (-.01, .86, .625), (.11, .85, .68), (.23, .82, .61)):
        m.lock([m.on_face(x * .8, r + .06, .03), m.on_face(x, r, .07), m.on_face(x * 1.12, bout, .03)], .062, flat=.5)
    return grossir_tete(m, TETE_C)


def coiffe_c():
    """Bonnet de mouton trop grand : une oreille pendante, l'autre dressée."""
    m = tete("coiffe_oreilles_folles", False)
    h = m.p("Head")
    z = m.hz(.80)
    rings = [anneau_rond((0, .04 + .05 * k, z + dz), .47 * k0, .49 * k0, 18) for dz, k0, k in
             ((-.02, .98, 0), (.16, 1.03, .1), (.30, .90, .3), (.41, .60, .6), (.46, .22, 1))]
    h.loft("cloth", rings, True, True)
    for i in range(0, 18, 3):
        tube(h, "accent", [r[i] + V(0, 0, .01) for r in rings[1:]], [.026, .026, .024, .018], 4)
    h.ball("leather", V(0, .09, z + .53), (.13, .13, .12), 2)
    toison(h, "leather", Profile([(z - .10, .43, .45, .46), (z + .30, .43, .45, .46)], 2.0, cy=.04),
           (z - .10, z - .03, z + .10, z + .20, z + .25), lambda k: .03 + .11 * math.sin(math.pi * k), 8, .04, 22)
    # oreille gauche pendante, oreille droite relevée de travers
    tube(h, "leather", [V(.46, .02, z + .04), V(.55, .0, z - .16), V(.57, -.03, z - .40), V(.52, -.06, z - .62)],
         [.15, .21, .20, .09], 8, .34, (.45, -1, 0))
    tube(h, "leather", [V(-.44, .04, z + .12), V(-.62, .02, z + .32), V(-.74, .0, z + .56), V(-.72, -.02, z + .76)],
         [.15, .21, .19, .08], 8, .34, (-.3, -1, 0))
    for base, bout in ((V(.52, -.06, z - .60), V(.49, -.07, z - .86)), (V(-.72, -.02, z + .74), V(-.88, -.04, z + .62))):
        tube(h, "accent", [base, base.lerp(bout, .5), bout], [.022, .022, .035], 4)
    return grossir_tete(m, TETE_C)


def objet_c():
    """Seau de bois cerclé, presque aussi gros que lui. Compensé : la main d'un enfant est mise à l'échelle dans le jeu."""
    m = M.envelope("acc_seau_bois")
    p, g = m.p("RightHand"), m.grip("Right")
    c = g + V(-.10, -.04, -.98)
    n = 14

    def rond(r, dz):
        return [c + V(math.cos(i / n * TAU) * r, math.sin(i / n * TAU) * r, dz) for i in range(n)]

    p.loft("wood", [rond(.27, 0), rond(.35, .56), rond(.31, .56), rond(.25, .08)], True, True)
    for dz, r in ((.08, .288), (.42, .338)):
        p.loft("steel", [rond(r - .02, dz), rond(r + .014, dz), rond(r + .024, dz + .08), rond(r - .01, dz + .08)], True, True)
    p.loft("blue", [rond(.285, .36), rond(.285, .37)], True, True)
    arc = [c + V(0, math.cos(a) * .33, .52 + math.sin(a) * .47) for a in (math.pi * i / 8 for i in range(9))]
    tube(p, "steel", arc, .022, 5)
    for s in (-1, 1):
        p.ball("steel", c + V(0, s * .345, .50), (.03, .035, .05), 1)
    tube(p, "wood", [c + V(0, -.10, .985), c + V(0, .10, .985)], .042, 6)
    # inverse de limbScale sur la main, pour un seau rond de taille réelle
    l, pr, ht = ROLES["c"]["build"]
    fx, fy, fz = echelle("RightHand", l, pr, ht)
    j = JOINTS["RightHand"]
    k = .84
    for v in p.bm.verts:
        v.co = V(g.x + (v.co.x - g.x) * k / fx, g.y + (v.co.y - g.y) * k / fy, g.z + (v.co.z - g.z) * k / fz)
    return m


# ---------------------------------------------------------------- rôle D : la vièle et les ailes de cheveux

def tenue_d():
    m = M.Module("tenue_longue_nuit", True, holds="RL", top="manteau", sleeves="long", boot="low", hem=.34)
    u, lt, t = m.p("UpperTorso"), m.p("LowerTorso"), m.torso
    m.garment("UpperTorso", "cloth", t, [2.97, 3.15, 3.42, 3.68, 3.86, 4.05, 4.20, 4.32, 4.40], .006, 7, n=22)
    jp, bas = jupe(m, .34, .15, 8, .028)
    # trois bandes brodées au bas
    for z, h, key in ((.50, .15, "accent"), (.80, .07, "linen"), (1.02, .05, "accent")):
        ceinture(lt, key, jp, z, h, .055, 24)
    # gilet long ouvert, plus clair
    for s in (-1, 1):
        ruban(u, "accent", [V(s * .16, -.17, 4.40), t.front(s * .17, 4.15, .04), t.front(s * .13, 3.75, .045), t.front(s * .10, 3.35, .05),
                            t.front(s * .09, 2.98, .06)], [.05, .065, .065, .06, .06], .35)
        ruban(lt, "accent", [jp.front(s * .10, z, .05) for z in (3.0, 2.4, 1.7, 1.12)], [.06, .055, .055, .055], .35)
    for z in (3.42, 3.66, 3.90):
        ruban(u, "linen", [t.front(-.13, z, .07), t.front(.13, z, .07)], .022, 1, (0, 0, 1), 4)
    ceinture(lt, "linen", jp, 2.94, .17, .075, 20)
    u.path("accent", [V(math.sin(a) * .20, .02 - math.cos(a) * .18, 4.42) for a in (i / 16 * TAU for i in range(17))], .05, 7)
    m.build_arms()
    for prefix in ("Right", "Left"):
        _, el, wr, _ = m.arm[prefix]
        la = m.p(prefix + "LowerArm")
        d = (wr - el).normalized()
        c = el.lerp(wr, .80)
        tube(la, "accent", [c - d * .14, c - d * .12, c + d * .09, c + d * .12], [.11, .145, .175, .12], 9)
        tube(la, "linen", [c + d * .06, c + d * .07, c + d * .12, c + d * .13], [.12, .182, .185, .12], 9)
    m.build_legs()
    return m


def visage_d():
    m = M.Module("visage_conte", True, age=48, jaw=.97, chin=1.05, nose=.94, nose_len=1.08, nose_hook=.010, eye_size=1.10,
                 eye_open=.92, eye_slant=.012, brow_w=.8, arch=1.35, brow=-.35, lips=1.2, mouth_w=.104, smile=.75)
    m.build_head()
    return m


def cheveux_d():
    """Cheveux tirés en deux grandes ailes tenues par des barrettes, terminées en nattes."""
    m = tete("cheveux_ailes", True)
    m.scalp("long", .035, 17, .18)
    M.fit_under_hats(m.p("Head"), m)
    boucher(m)
    h = m.p("Head")
    for s in (-1, 1):
        aile = [V(s * .20, .03, m.hz(.90)), V(s * .46, .05, m.hz(.96)), V(s * .76, .05, m.hz(.84)), V(s * .93, .03, m.hz(.50)),
                V(s * .88, -.02, m.hz(.13)), V(s * .70, -.14, 4.36), V(s * .56, -.30, 4.05)]
        tube(h, "hair", aile, [.16, .21, .23, .21, .15, .085, .07], 8, .34, (0, 1, 0))
        for i, r in ((2, .245), (3, .225), (4, .165)):
            d = (aile[i + 1] - aile[i - 1]).normalized()
            tube(h, "accent" if i != 3 else "steel", [aile[i] - d * .035, aile[i] + d * .035], r, 8, .40, (0, 1, 0))
        bout = natte(h, [aile[-1], (s * .50, -.42, 3.90), (s * .46, -.46, 3.60), (s * .42, -.44, 3.30)], .075, .055, 2.5, cote=s)
        tube(h, "steel", [bout + V(0, 0, .05), bout + V(0, 0, -.05), bout + V(0, 0, -.18)], [.06, .07, .02], 7)
    return m


def coiffe_d():
    """Petite calotte perlée, pointe d'argent et pendeloques sur le front."""
    m = tete("coiffe_calotte_perles", True)
    h = m.p("Head")
    z = m.hz(.84)
    h.loft("cloth", [anneau_rond((0, .04, z + dz), .45 * k, .47 * k, 20) for dz, k in
                     ((-.03, .98), (.08, 1.0), (.20, .84), (.29, .52), (.34, .16))], True, True)
    h.loft("accent", [anneau_rond((0, .04, z + dz), .45 * k, .47 * k, 20) for dz, k in
                      ((-.07, .96), (-.06, 1.05), (.03, 1.05), (.05, .96))], True, True)
    tube(h, "steel", [V(0, .04, z + .31), V(0, .04, z + .40), V(0, .04, z + .50), V(0, .04, z + .72)], [.09, .10, .05, .008], 7)
    for i in range(-3, 4):
        a = i * .22
        long = 2 if i % 2 == 0 else 1
        for j in range(long):
            h.ball("red" if (i + j) % 2 else "steel", V(math.sin(a) * .47, .04 - math.cos(a) * .505, z - .10 - .065 * j), .030, 1)
    return m


def objet_d():
    """Vièle à tête de cheval, tenue par le manche dans la main gauche."""
    m = M.envelope("acc_viele", True)
    p, g = m.p("LeftHand"), m.grip("Left")
    pente = -.04

    def axe(z, y=0.0):
        return V(g.x - pente * (z - g.z), g.y + y - .10, z)

    # caisse en trapèze
    def cadre(k, y):
        bas, haut = axe(.72, y), axe(1.72, y)
        return [bas + V(-.30 * k, 0, 0), bas + V(.34 * k, 0, 0), haut + V(.24 * k, 0, 0), haut + V(-.24 * k, 0, 0)]

    def cadre_z(k, y, marge):
        pts = cadre(k, y)
        for q, s in zip(pts, (1, 1, -1, -1)):
            q.z += s * marge
        return pts

    p.loft("wood", [cadre_z(.90, .13, .04), cadre_z(1, .09, 0), cadre_z(1, -.09, 0), cadre_z(.90, -.13, .04)], True, True)
    p.loft("linen", [cadre_z(.78, -.12, .10), cadre_z(.78, -.142, .10)], True, True)
    for s in (-1, 1):
        c = axe(1.34, -.145) + V(s * .11, 0, 0)
        tube(p, "leather", [c + V(0, 0, -.10), c + V(s * .03, 0, 0), c + V(0, 0, .10)], [.012, .03, .012], 4, .5, (0, 1, 0))
    tube(p, "wood", [axe(1.70), axe(g.z), axe(3.92)], [.060, .056, .050], 6)
    tube(p, "leather", [axe(.98, -.15), axe(1.06, -.20), axe(1.08, -.16)], [.10, .09, .05], 4, .4, (0, 1, 0))
    for s in (-1, 1):
        tube(p, "linen", [axe(1.02, -.20) + V(s * .03, 0, 0), axe(3.84, -.06) + V(s * .022, 0, 0)], .008, 3)
    # chevilles
    for z, s in ((3.64, -1), (3.76, 1)):
        tube(p, "leather", [axe(z), axe(z) + V(s * .20, 0, .02)], [.022, .034], 5)
    # tête de cheval, tournée vers l'extérieur
    o = axe(3.92)
    tube(p, "wood", [o + V(0, 0, -.04), o + V(-.02, 0, .16), o + V(.05, 0, .33), o + V(.18, 0, .32), o + V(.31, 0, .19), o + V(.37, 0, .12)],
         [.06, .085, .10, .09, .062, .050], 7, .72, (0, 1, 0))
    for s in (-1, 1):
        tube(p, "wood", [o + V(.03, s * .045, .40), o + V(.0, s * .05, .53)], [.035, .006], 4)
        p.ball("linen", o + V(.17, s * .062, .345), .020, 1)
    tube(p, "leather", [o + V(.06, 0, .45), o + V(-.05, 0, .40), o + V(-.11, 0, .24), o + V(-.09, 0, .04)], [.03, .055, .055, .015], 5)
    c = axe(3.44)
    ruban(p, "blue", [c, c + V(.10, -.06, -.12), c + V(.13, -.07, -.40), c + V(.20, -.06, -.62)], [.04, .055, .055, .045], .25)
    return m


# ---------------------------------------------------------------- rôle E : la selle sur l'épaule

def tenue_e():
    m = M.Module("tenue_gilet_laine", False, holds="RL", top="manteau", sleeves="rolled", boot="high", arms=1.06)
    m.hips = Profile([(z, w * .96, f, b) for z, w, f, b in m.hips.table], 2.3)
    u, lt, t = m.p("UpperTorso"), m.p("LowerTorso"), m.torso
    m.garment("UpperTorso", "linen", t, [2.97, 3.2, 3.45, 3.72, 3.95, 4.14, 4.28, 4.40], .012, 7, n=20)
    # col droit noué sur le côté
    tube(u, "linen", [t.pt(i / 14 * TAU, 4.40, .035) for i in range(14)], .062, 6, ferme=True)
    tube(u, "accent", [t.front(-.05, 4.42, .05), t.front(-.13, 4.22, .03), t.front(-.16, 3.9, .03), t.front(-.16, 3.3, .03)], .024, 4)
    # gilet de mouton, court, ouvert, laine qui dépasse aux bords
    gilet = Profile([(2.98, .52, .35, .36), (3.45, .56, .38, .37), (3.95, .68, .42, .41), (4.16, .63, .36, .38), (4.34, .40, .27, .32)], 2.35)
    for s in (-1, 1):
        def fn(a, v, s=s):
            z = 2.92 + 1.42 * v
            dedans = .36 + .12 * math.sin(v * math.pi)
            ang = dedans + (math.pi - dedans) * a
            return gilet.pt(s * ang, max(z, 2.98), .012 * math.sin(a * 23)) + V(0, 0, min(0, z - 2.98))

        u.sheet("cloth", fn, 15, 8, .05 * s)
        bord = [fn(0, j / 7) + V(0, -.03, 0) for j in range(8)]
        tube(u, "leather", bord, [.05, .085, .07, .09, .07, .09, .075, .05], 6)
        tube(u, "leather", [fn(i / 7, 0) for i in range(8)], [.05, .075, .06, .08, .06, .08, .065, .07], 5)
    # pantalon large, ceinture nouée
    m.garment("LowerTorso", "cloth2", m.hips, [2.36, 2.50, 2.68, 2.86, 3.03], .014, 6, n=18)
    m.skirt = None
    ceinture(lt, "accent", m.hips, 2.93, .24, .085, 18)
    lt.ball("accent", m.hips.pt(-.45, 2.92, .13), (.08, .06, .085), 2)
    for dx, bas in ((0, 2.25), (.16, 2.38)):
        ruban(lt, "accent", [m.hips.pt(-.45, 2.88, .12), m.hips.pt(-.50 - dx, 2.6, .15), m.hips.pt(-.48 - dx * 1.3, bas, .14)],
              [.04, .07, .05], .28)
    # brosse de crin et sac d'avoine à la hanche
    c = m.hips.pt(-1.5, 2.50, .20)
    lt.ball("linen", c, (.15, .17, .22), 2)
    tube(lt, "leather", [c + V(0, 0, .17), c + V(0, 0, .23)], [.10, .10], 7)
    m.build_arms()
    for prefix in ("Right", "Left"):
        _, el, wr, _ = m.arm[prefix]
        d = (wr - el).normalized()
        c = el.lerp(wr, .74)
        tube(m.p(prefix + "LowerArm"), "leather", [c - d * .17, c - d * .16, c + d * .14, c + d * .15], [.08, .125, .102, .07], 8)
    m.build_legs()
    # le pantalon bouffe au-dessus des bottes
    for s, prefix in ((-1, "Right"), (1, "Left")):
        tube(m.p(prefix + "UpperLeg"), "legs", [V(s * .245, .0, z) for z in (2.52, 2.25, 1.90, 1.58, 1.42)], [.20, .262, .275, .255, .20], 10)
        tube(m.p(prefix + "LowerLeg"), "legs", [V(s * .275, .0, z) for z in (1.58, 1.42, 1.24, 1.14)], [.20, .262, .255, .17], 10)
    return m


def visage_e():
    m = M.Module("visage_grand_vent", False, age=52, jaw=1.03, chin=1.06, nose=1.16, nose_hook=.022, nose_w=1.05, eye_open=.62,
                 eye_size=1.0, eye_slant=.006, brow_w=1.25, brow=-.35, arch=.8, lips=.85, mouth_w=.112, smile=.55)
    m.build_head()
    return m


def coiffe_e():
    """Haute coiffe de feutre clair de la steppe : calotte ronde à coutures, revers sombre fendu devant et relevé en pointes."""
    m = tete("coiffe_bord_roule", False)
    h = m.p("Head")
    z = m.hz(.78)
    n = 20

    def rond(r, dz):
        return [V(math.sin(a) * r, .04 - math.cos(a) * r * 1.04, z + dz) for a in (i / n * TAU for i in range(n))]

    calotte = [(.44, -.03), (.50, -.02), (.50, .20), (.455, .45), (.37, .66), (.24, .80), (.10, .87), (.02, .885)]
    h.loft("linen", [rond(r, dz) for r, dz in calotte], True, True)
    for k in range(4):
        a = (k + .5) / 4 * TAU
        tube(h, "accent", [V(math.sin(a) * (r + .008), .04 - math.cos(a) * (r + .008) * 1.04, z + dz) for r, dz in calotte[2:7]], .020, 4)

    def revers(a, v):
        # a : de la fente de devant à l'autre bord, en faisant le tour par derrière
        ang = .10 + (TAU - .20) * a
        haut = .30 + .13 * math.cos(ang * 2) ** 2
        r = .525 + .13 * v
        return V(math.sin(ang) * r, .04 - math.cos(ang) * r * 1.04, z - .05 + haut * v)

    h.sheet("leather", revers, 26, 2, .05)
    tube(h, "accent", [revers(i / 20, 1) for i in range(21)], .028, 4)
    h.ball("red", V(0, .04, z + .92), (.065, .065, .07), 1)
    # plume de milan
    q = [V(-.56, .06, z + .16), V(-.64, .16, z + .50), V(-.70, .30, z + .80), V(-.72, .46, z + .98)]
    tube(h, "wood", q, [.02, .07, .065, .006], 6, .22, (1, 0, 0))
    tube(h, "leather", [q[2], q[2].lerp(q[3], .5), q[3] + V(0, .01, 0)], [.068, .055, .008], 6, .24, (1, 0, 0))
    return m


def objet_e():
    """Selle de bois et de cuir portée sur l'épaule gauche, tapis dessous, étrier qui pend."""
    m = M.envelope("acc_selle_epaule")
    u = m.p("UpperTorso")
    cx, cz = .70, 4.04

    def arche(x, v, r, bas):
        """v de 0 (pan avant) à 1 (pan arrière), par-dessus l'épaule."""
        s = (v - .5) * 2
        if abs(s) < .5:
            a = s / .5 * math.pi / 2
            return V(x, math.sin(a) * r, cz + math.cos(a) * r * 1.02)
        k = (abs(s) - .5) / .5
        return V(x, math.copysign(r + .05 * math.sin(k * 2), s), cz - bas * k)

    def tapis(a, v):
        return arche(cx - .36 + .78 * a, v, .335, .86)

    u.sheet("accent", tapis, 9, 17, .03)
    for v in (0, 1):
        tube(u, "linen", [tapis(i / 6, v) + V(0, 0, -.02) for i in range(7)], [.045, .03, .045, .03, .045, .03, .045], 5)
    # lisière du bord extérieur
    tube(u, "linen", [tapis(1, i / 12) for i in range(13)], .034, 4)

    def siege(a, v):
        # creux au milieu, pommeau dehors, troussequin vers le cou
        creux = .15 * (2 * a - 1) ** 2
        r = .40 + creux * max(0, 1 - abs(v - .5) * 3.4)
        x = cx - .27 + .60 * a
        return arche(x, v, r, .58 - .22 * (2 * a - 1) ** 2)

    u.sheet("leather", siege, 12, 18, .05)
    for a, haut in ((0, .10), (1, .16)):
        arc = [siege(a, v) + V(0, 0, haut * max(0, 1 - abs(v - .5) * 4)) for v in (.30, .38, .44, .50, .56, .62, .70)]
        tube(u, "wood", arc, [.03, .05, .062, .07, .062, .05, .03], 6)
        u.ball("steel", arc[3] + V(0, 0, .05), .05, 1)
    # étrivière et étrier, devant
    haut = siege(.5, .10) + V(0, -.05, 0)
    bas = haut + V(.02, -.03, -.62)
    tube(u, "leather", [haut, haut.lerp(bas, .5) + V(0, -.02, 0), bas], .035, 4)
    c = bas + V(0, 0, -.15)
    tube(u, "steel", [c + V(math.sin(a) * .13, 0, math.cos(a) * .15) for a in (-2.2, -1.5, -.8, 0, .8, 1.5, 2.2)], .026, 5)
    tube(u, "steel", [c + V(-.13, 0, -.10), c + V(.13, 0, -.10)], .034, 5)
    return m


# ---------------------------------------------------------------- rôle F : le grand châle et la lanterne fêlée

def tenue_f():
    m = M.Module("tenue_chale_cendre", True, holds="RL", top="manteau", sleeves="rolled", boot="mid", hem=.66, arms=1.08)
    m.torso = Profile([(z, w * 1.05, f * 1.04, b * 1.10) for z, w, f, b in m.torso.table], 2.35)
    u, lt, t = m.p("UpperTorso"), m.p("LowerTorso"), m.torso
    m.garment("UpperTorso", "cloth", t, [2.97, 3.2, 3.5, 3.8, 4.05, 4.2, 4.32, 4.42], .008, 7, n=18)
    jp, bas = jupe(m, .66, .24, 6, .045)
    # ourlet effiloché : languettes inégales
    n = 20
    for i in range(n):
        a = i / n * TAU
        long = .10 + .16 * abs(math.sin(i * 2.7))
        q = jp.pt(a, .70, .01)
        b = V(q.x * 1.02, q.y * 1.02, .68 - long)
        tg = V(math.cos(a), math.sin(a), 0)
        tube(lt, "cloth", [q, b], [.10, .035], 4, .22, (math.sin(a), -math.cos(a), 0))
    # tablier d'atelier : les passants sont là, vides
    def tablier(a, v):
        x = (a - .5) * 2
        z = 1.25 + 1.70 * v
        return jp.pt(x * (.72 - .10 * v), z, .07)

    lt.sheet("leather", tablier, 11, 7, .03)
    for i in range(4):
        c = tablier(.17 + .22 * i, .62) + V(0, -.05, 0)
        tube(lt, "cloth", [c + V(0, 0, .11), c + V(0, -.035, .0), c + V(0, 0, -.11)], [.034, .04, .034], 4, .6, (1, 0, 0))
    ceinture(lt, "leather", jp, 2.94, .13, .10, 18)
    # une seule pièce, restée à moitié décousue
    c = jp.pt(-.98, 1.45, .05)
    lt.box("accent", c, (.34, .035, .32), Matrix.Rotation(-.98, 4, "Z") @ Matrix.Rotation(.3, 4, "Y"))

    # grand châle en triangle, noué de travers, longue pointe sur la gauche
    sw = m.shoulder
    chale = Profile([(3.05, sw + .36, .56, .56), (3.55, sw + .31, .50, .50), (3.90, sw + .25, .43, .45), (4.14, sw + .18, .35, .40),
                     (4.30, .43, .28, .34), (4.44, .27, .24, .30), (4.60, .30, .25, .33)], 2.1)
    n = 30
    rings = []
    for k in (0, .10, .28, .48, .66, .80, .91, 1):
        ring = []
        for i in range(n):
            a = i / n * TAU
            # bord bas : pointe avant gauche et pointe arrière, échancré sur les bras
            bord = 3.62 - .78 * max(0, math.cos(a - .42)) ** 3 - .95 * max(0, math.cos(a - math.pi)) ** 3 \
                + .05 * math.sin(i * 2.1)
            z = bord + (4.52 - bord) * k
            q = chale.pt(a, max(z, 3.05), .028 * math.sin(a * 7 + k) * (1 - k))
            q.z = z
            ring.append(q)
        rings.append(ring)
    dedans = [V(v.x * .91, v.y * .91, v.z + .04) for v in rings[0]]
    u.loft("accent", [dedans] + rings, True, True)
    for i in range(0, n, 1):
        q = rings[0][i]
        if i % 2 == 0:
            tube(u, "accent", [q + V(0, 0, .05), q + V(0, 0, -.20 - .05 * math.sin(i * 1.7))], [.040, .030], 4)
    # deux rayures
    for k, key in ((2, "cloth"), (3, "cloth")):
        tube(u, key, [v + (V(v.x, v.y, 0)).normalized() * .004 for v in rings[k]], .036, 4, ferme=True)
    # grosse épingle
    c = rings[4][2] + V(0, -.05, 0)
    tube(u, "steel", [c + V(-.20, 0, -.07), c + V(.22, -.01, .08)], [.008, .022], 5)
    tube(u, "steel", [c + V(math.cos(a) * .10, -.02, math.sin(a) * .10) for a in (-2.4, -1.6, -.8, 0, .8, 1.6, 2.2)], .024, 5)
    m.build_arms()
    m.build_legs()
    return m


def visage_f():
    m = M.Module("visage_paix_fatiguee", True, age=70, jaw=1.09, chin=.95, nose=1.06, nose_w=1.20, nose_len=1.02, eye_open=.66,
                 eye_slant=-.010, eye_size=.98, brow_w=.95, brow=-.5, arch=.8, lips=.75, mouth_w=.106, smile=.22)
    m.build_head()
    return m


def cheveux_f():
    """Gros chignon défait, haut derrière, traversé de deux longues aiguilles."""
    m = tete("cheveux_chignon_aiguilles", True)
    m.scalp("swept", .05, 13, .34, top_extra=.03)
    boucher(m)
    h = m.p("Head")
    c = V(0, .26, m.hz(1.10))
    h.ball("hair", c, (.31, .28, .25), 2)
    for k in range(3):
        rot = Matrix.Rotation(k * 1.05, 4, "Y")
        tube(h, "hair", [c + rot @ V(math.cos(a) * .30, .02 * math.sin(a * 3), math.sin(a) * .245) for a in (i / 12 * TAU for i in range(12))],
             .045, 4, ferme=True)
    for s, lg in ((-1, .62), (1, .52)):
        d = V(s * .80, -.10, .56).normalized()
        tube(h, "wood", [c - d * .50, c + d * lg], [.014, .026], 5)
        h.ball("steel", c + d * (lg + .02), .050, 1)
    # mèches échappées
    for s, lg in ((-1, .22), (1, .10)):
        m.lock([m.on_face(s * .22, .78, .03), m.on_face(s * .31, .62, .03), V(s * .38, -.16, m.hz(.36)), V(s * .36, -.19, m.hz(lg))], .045)
    tube(h, "hair", [V(.12, .36, m.hz(.34)), V(.16, .44, m.hz(.10)), V(.13, .46, m.hz(-.12))], [.04, .045, .006], 5)
    return m


def objet_f():
    """Vieille lanterne cabossée : un carreau fêlé, un montant tordu, et la flamme tient quand même."""
    m = M.envelope("acc_lanterne_felee")
    p, g = m.p("RightHand"), m.grip("Right")
    c = g + V(-.12, -.05, -.66)
    k = 1.5

    def carre(r, dz, dx=0.0, n=6):
        return [c + V(math.cos((i + .5) / n * TAU) * r + dx, math.sin((i + .5) / n * TAU) * r, dz) for i in range(n)]

    p.loft("steel", [carre(.20, -.36), carre(.25, -.34), carre(.25, -.27), carre(.19, -.25)], True, True)
    p.loft("steel", [carre(.19, .20, .02), carre(.27, .22, .03), carre(.20, .33, .035), carre(.07, .41, .04)], True, True)
    for i, (bas, haut) in enumerate(zip(carre(.20, -.26), carre(.20, .22, .025))):
        mil = bas.lerp(haut, .5)
        if i == 4:
            mil += V(-.045, -.075, 0)
        tube(p, "steel", [bas, mil, haut], .020, 4)
    lumignon(p, c + V(.01, 0, -.06), 1.25)
    # éclats de verre restés dans le cadre
    for i, h0, h1 in ((3, -.25, -.10), (5, -.25, -.15)):
        a, b = carre(.185, h0)[i], carre(.185, h0)[(i + 1) % 6]
        d = a.lerp(b, .7)
        d = V(d.x, d.y, c.z + h1)
        ep = (a - c)
        ep = V(ep.x, ep.y, 0).normalized() * .012
        p.loft("steel", [[a, b, d], [a + ep, b + ep, d + ep]], True, True)
    tube(p, "steel", [c + V(-.13, 0, .30), c + V(-.16, 0, .48), g + V(0, 0, -.02), c + V(.20, 0, .48), c + V(.17, 0, .30)], .018, 5)
    tube(p, "wood", [g + V(-.11, 0, 0), g + V(.11, 0, 0)], .038, 6)
    return m


# ---------------------------------------------------------------- catalogue

# (pièces neuves, pièces déjà en ligne, budget de la tenue), couleurs, corpulence : recopiés dans ApparencesRoles.lua
ROLES = {
    "c": dict(nom="role_petit_manteau", legs="tissu2", femme=False, skin=(206, 160, 120), hair=(44, 32, 26), eyes=(84, 58, 40),
              build=(.84, .86, .62), fabric=("petit_manteau", (52, 128, 138), (226, 138, 62), (92, 64, 46)),
              neuf=dict(faces=visage_c, hairs=cheveux_c, outfits=tenue_c, hats=coiffe_c, accessories=objet_c), repris={}),
    "d": dict(nom="role_longue_nuit", legs="cuir", femme=True, skin=(170, 122, 86), hair=(24, 20, 20), eyes=(124, 92, 48),
              build=(.95, .95, 1.06), fabric=("longue_nuit", (62, 52, 112), (222, 148, 92), (70, 42, 40)),
              neuf=dict(faces=visage_d, hairs=cheveux_d, outfits=tenue_d, hats=coiffe_d, accessories=objet_d), repris={}),
    "e": dict(nom="role_gilet_laine", legs="tissu2", femme=False, skin=(146, 101, 70), hair=(70, 46, 30), eyes=(92, 66, 42),
              build=(1.02, 1.0, 1.03), fabric=("gilet_laine", (186, 142, 84), (74, 104, 112), (88, 58, 40)),
              neuf=dict(faces=visage_e, outfits=tenue_e, hats=coiffe_e, accessories=objet_e),
              repris=dict(hairs="queue_basse", beards="tombante")),
    "f": dict(nom="role_chale_cendre", legs="cuir", femme=True, skin=(220, 176, 138), hair=(150, 148, 146), eyes=(92, 96, 84),
              build=(1.14, 1.12, .93), fabric=("chale_cendre", (74, 72, 84), (172, 84, 58), (84, 62, 50)),
              neuf=dict(faces=visage_f, hairs=cheveux_f, outfits=tenue_f, accessories=objet_f), repris={}),
}

JOINTS = {"LowerTorso": V(0, 0, 2.7), "UpperTorso": V(0, 0, 3.0), "Head": V(0, .02, 4.45)}
PARENTS = {"UpperTorso": "LowerTorso", "Head": "UpperTorso"}
for _s, _p in ((-1, "Right"), (1, "Left")):
    JOINTS[_p + "UpperArm"] = V(_s * .655, .02, 4.08)
    JOINTS[_p + "LowerArm"] = V(_s * .805, .04, 3.27)
    JOINTS[_p + "Hand"] = V(_s * .895, -.08, 2.54)
    JOINTS[_p + "UpperLeg"] = V(_s * .235, .01, 2.62)
    JOINTS[_p + "LowerLeg"] = V(_s * .27, -.01, 1.47)
    JOINTS[_p + "Foot"] = V(_s * .295, .04, .30)
    PARENTS.update({_p + "UpperArm": "UpperTorso", _p + "LowerArm": _p + "UpperArm", _p + "Hand": _p + "LowerArm",
                    _p + "UpperLeg": "LowerTorso", _p + "LowerLeg": _p + "UpperLeg", _p + "Foot": _p + "LowerLeg"})


def echelle(membre, larg, prof, haut):
    """NpcComposer.limbScale, axes de Blender (x, y = profondeur, z = hauteur)."""
    w, d = larg - 1, prof - 1
    if membre == "Head":
        k = 1 + (haut - 1) * .35 + w * .15
        return k, k, k
    if "Torso" in membre:
        return 1 + w, 1 + d, haut
    if "Leg" in membre or "Foot" in membre:
        return 1 + w * .85, 1 + d * .6, haut
    return 1 + w * .7, 1 + d * .6, haut


def placement(build):
    """Articulations déplacées comme NpcAssembler.fitRig, pieds ramenés au sol."""
    pos = {"LowerTorso": JOINTS["LowerTorso"].copy()}
    for membre in ("UpperTorso", "Head", "RightUpperArm", "RightLowerArm", "RightHand", "LeftUpperArm", "LeftLowerArm", "LeftHand",
                   "RightUpperLeg", "RightLowerLeg", "RightFoot", "LeftUpperLeg", "LeftLowerLeg", "LeftFoot"):
        parent = PARENTS[membre]
        f = echelle(parent, *build)
        d = JOINTS[membre] - JOINTS[parent]
        pos[membre] = pos[parent] + V(d.x * f[0], d.y * f[1], d.z * f[2])
    bas = pos["RightFoot"].z - JOINTS["RightFoot"].z * build[2]
    return {k: v - V(0, 0, bas) for k, v in pos.items()}


def poser(cat, cles, couleurs, build, x, turn, gros=False, zone=None):
    root = bpy.data.objects.new("role", None)
    bpy.context.scene.collection.objects.link(root)
    root.location, root.rotation_euler = (x, 0, 0), (0, 0, math.radians(turn))
    pos = placement(build)
    total = 0
    for cle in cles:
        total += cat[cle]["tris"]
        for part, slot, obj in cat[cle]["objects"]:
            if gros and part not in ("Head", "UpperTorso", "LeftUpperArm", "RightUpperArm"):
                continue
            f = echelle(part, *build)
            dup = obj.copy()
            dup.data = obj.data.copy()
            dup.data.transform(Matrix.Translation(pos[part]) @ Matrix.Diagonal((*f, 1)) @ Matrix.Translation(-JOINTS[part]))
            dup.data.materials[0] = M.slot_material(slot, couleurs[slot])
            dup.parent = root
            dup.hide_render = False
            bpy.context.scene.collection.objects.link(dup)
    return total, pos["Head"].z


def repris_id(categorie, nom):
    return M.hair_id(nom) if categorie == "hairs" else "barbe_" + nom


def construire(lettres):
    neuf, tout = {}, {}
    ids = {}
    for r in lettres:
        d = ROLES[r]
        ids[r] = []
        for categorie, fn in d["neuf"].items():
            m = fn()
            ident = m.s["id"]
            if categorie == "outfits":
                M.OUTFITS.append(dict(id=ident, legs_slot=d["legs"]))
            objets, tris = M.realise(categorie, ident, m)
            neuf[(categorie, ident)] = dict(objects=objets, tris=tris)
            ids[r].append((categorie, ident))
            print("PIECE", r, categorie, ident, tris, "objets", len(objets))
        for categorie, nom in d["repris"].items():
            ids[r].append((categorie, repris_id(categorie, nom)))
    return neuf, ids


def reprises(lettres, cat):
    for r in lettres:
        for categorie, nom in ROLES[r]["repris"].items():
            cle = (categorie, repris_id(categorie, nom))
            if cle not in cat:
                m = R.coiffure_existante(nom) if categorie == "hairs" else R.barbe_existante(nom)
                objets, tris = M.realise(categorie, cle[1], m)
                cat[cle] = dict(objects=objets, tris=tris)


def exporter(cat, lot):
    bpy.ops.object.select_all(action="DESELECT")
    for piece in cat.values():
        for _, _, obj in piece["objects"]:
            obj.select_set(True)
    bpy.context.view_layer.update()
    bpy.ops.export_scene.gltf(filepath=os.path.join(R.SORTIE, lot + ".glb"), export_format="GLB", use_selection=True)
    with open(os.path.join(R.SORTIE, lot + ".json"), "w", encoding="utf-8") as f:
        json.dump({"pieces": {i: {"categorie": c, "tris": p["tris"], "objets": [o.name for _, _, o in p["objects"]]}
                              for (c, i), p in cat.items()}}, f, indent=1, ensure_ascii=False)


def principal(lot, tous):
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    lettres = args[args.index("--role") + 1].split(",") if "--role" in args else list(tous)
    vite = "--vite" in args
    R.reset()
    cat, ids = construire(lettres)
    if lettres == list(tous):
        exporter(cat, lot)
    reprises(lettres, cat)
    for r in lettres:
        total = sum(cat[c]["tris"] for c in ids[r])
        print("PERSONNAGE", ROLES[r]["nom"], "triangles", total)
        assert total <= M.CHARACTER_MAX, total
    if "--no-render" in args:
        return
    ex = R.existantes()
    for cle, piece in ex.items():
        cat.setdefault(cle, piece)
    for piece in cat.values():
        for _, _, obj in piece["objects"]:
            obj.hide_render = True
    npcs.stage()
    scene = bpy.context.scene
    scene.render.threads_mode, scene.render.threads = "FIXED", 2
    scene.cycles.samples = 8 if vite else 20
    garde = {o.name for o in scene.collection.objects}
    v = R.VOISIN
    voisin = [("faces", v["face"]), ("hairs", M.hair_id(v["hair"])), ("outfits", v["outfit"])]
    teintes_v = M.slot_colors(M.SKINS[v["skin"]], M.HAIR_COLORS[v["hairc"]], M.EYE_COLORS[v["eyes"]], M.FABRICS[v["fabric"]])

    def teintes(r):
        d = ROLES[r]
        return M.slot_colors(d["skin"], d["hair"], d["eyes"], d["fabric"])

    if "--groupe" in args:
        for i, r in enumerate(lettres):
            poser(cat, ids[r], teintes(r), ROLES[r]["build"], i * 2.7, 12)
            npcs.pedestal(i * 2.7, 0, .95)
        larg = len(lettres) * 2.7 + .5
        npcs.shoot(os.path.join(R.IMAGES, lot + "_groupe.png"), ((len(lettres) - 1) * 1.35, 0, 3.1), larg, 7.0, int(larg * 90), 3.0)
        return
    for r in lettres:
        d = ROLES[r]
        M.clear_scene(garde)
        for i, turn in enumerate((0, 38, 90, 180)):
            _, cou = poser(cat, ids[r], teintes(r), d["build"], i * 3.1, turn)
            npcs.pedestal(i * 3.1, 0, .95)
        poser(cat, voisin, teintes_v, (1, 1, 1), 4 * 3.1, 10)
        npcs.pedestal(4 * 3.1, 0, .95)
        npcs.shoot(os.path.join(R.IMAGES, d["nom"] + ".png"), (6.0, 0, 3.1), 16.4, 7.0, 1000 if vite else 1700, 3.0)
        M.clear_scene(garde)
        for i, turn in enumerate((0, 40)):
            poser(cat, ids[r], teintes(r), d["build"], i * 2.6, turn, True)
        npcs.shoot(os.path.join(R.IMAGES, d["nom"] + "_gros_plan.png"), (1.3, 0, cou + .6), 5.2, 3.1, 800 if vite else 1300, 2.0)


if __name__ == "__main__":
    principal(LOT, "cdef")
