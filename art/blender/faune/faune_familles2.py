"""Familles de la suite de la faune (25 especes) : un generateur de quadrupedes a partir de proportions, puis un
generateur d'oiseaux. Chaque famille garde son squelette propre (cervides, caprins, bovins, equides, canides,
felins, ursides, mustelides ; ground birds, rapaces, echassiers, corvides...) : seules les mesures changent, jamais
un corps recycle d'une famille a l'autre.

Mesures en metres (animal reel). Vocabulaire des roles : corps, ventre, accent, sombre, corne (+ pied, rouge, queue).
"""
import math

from faune_familles import (antler, crete, ears_world, flanc, mammifere, oiseau, tail_simple)  # noqa: F401
from faune_kit import interp, rot_x, move
from faune_outils import ear


def lerp(a, b, t):
    return a + (b - a) * t


# ------------------------------------------------------------------------------------------ quadrupedes

def hp(info, d, dz=0.0, dx=0.0):
    """Point du monde a la distance d le long de l'axe de la tete (vers l'avant) et dz au-dessus de cet axe."""
    p = math.radians(info["pitch"])
    by, bz = info["head"][1], info["head"][2]
    return (dx, by - d * math.cos(p) - dz * math.sin(p), bz - d * math.sin(p) + dz * math.cos(p))


def queue_gen(y0, z0, longueur, chute, courbe, rayons, role, role2=None, touffe=None):
    """Queue en deux segments. chute : angle sous l'horizontale (deg) du premier segment ; courbe : angle ajoute au second."""
    a1, a2 = math.radians(chute), math.radians(chute + courbe)
    p1 = (y0 + longueur / 2 * math.cos(a1), z0 - longueur / 2 * math.sin(a1))
    p2 = (p1[0] + longueur / 2 * math.cos(a2), p1[1] - longueur / 2 * math.sin(a2))
    r0, r1, r2 = rayons
    return tail_simple(None, None, [(y0, z0, r0, r0), (p1[0], p1[1], r1, r1)], [(p1[0], p1[1], r1, r1), (p2[0], p2[1], r2, r2)],
                       role, role2=role2, tuft=touffe)


def quad(L, zc, W, D, nl, nz, hl, hr, pitch, fat=1.0, mz=1.0, hump=0.0, hoof=0.07, roles=None, neck_roles=None,
         head_roles=None, fleg_roles=("corps", "corps", "accent"), hleg_roles=None, tail=None, extras=None, head_extra=None,
         eye_up=0.38, nose=("sombre", 0.4), jaw_role="ventre", sides=10, mass_neck=1.0, muzzle_cap=0.3, lrad=1.0, hock=1.0, paw=None):
    """Quadrupede a partir de proportions. L : longueur du tronc ; zc, W, D : hauteur, demi-largeur et demi-hauteur
    du tronc ; nl, nz : avance et montee du cou ; hl, hr : longueur et rayon du crane ; pitch : inclinaison de la tete."""
    hleg_roles = hleg_roles or fleg_roles
    ys = (0.53, 0.44, 0.25, 0.03, -0.17, -0.37, -0.47)
    kx = (0.65, 1.04, 1.0, 0.87, 0.96, 0.83, 0.57)
    kz = (0.63, 0.97, 1.0, 0.93, 1.1, 0.97, 0.73)
    oz = (-0.1, 0.07, 0.07, -0.03, 0.0, 0.0, 0.07)
    body = []
    for i, y in enumerate(ys):
        rz, z = D * kz[i], zc + D * oz[i]
        if i in (3, 4, 5) and hump:
            bump = hump * (1.0 if i == 4 else 0.55)
            rz, z = rz * (1 + bump), z + D * bump * 0.55
        body.append((y * L, z, W * kx[i], rz))
    yb, zb = -0.33 * L, zc + 0.25 * D
    neck = []
    for t, fx, fz in ((0.0, 0.87, 0.9), (0.35, 0.72, 0.75), (0.7, 0.6, 0.6), (1.0, 0.48, 0.5)):
        neck.append((yb - nl * t, zb + nz * t, W * fx * mass_neck, D * fz * mass_neck))
    head = (0, neck[-1][0], neck[-1][1])
    skull = [(0, 0, hr * 0.85, hr), (0.29 * hl, -0.005, hr * 0.96, hr * 1.1),
             (0.59 * hl, -0.025, hr * 0.67 * mz, hr * 0.78), (0.83 * hl, -0.04, hr * 0.54 * mz, hr * 0.61),
             (hl, -0.046, hr * 0.5 * mz, hr * 0.54)]
    z0f, z0h = zc - 0.5 * D, zc - 0.33 * D
    fh = lrad * fat
    p = dict(
        body=body, cut=(0.28 * L, -0.13 * L), roles=roles or flanc(0.45), sides=sides,
        neck=neck, neck_roles=neck_roles or roles or flanc(0.6), nsides=8,
        head=head, pitch=pitch, skull=skull,
        head_roles=head_roles or (lambda th, i, n: "ventre" if (i >= n - 1 or math.sin(math.radians(th)) < -0.55) else "corps"),
        muzzle_cap=muzzle_cap,
        nose=(nose[0], (0.43 * hr * mz, 0.33 * hr * mz * nose[1] / 0.4, 0.35 * hr * mz)),
        eye=(0.76 * hr, -0.24 * hl, eye_up * hr), eye_r=0.185 * hr, eye_n=(1, -0.3, 0.35),
        jaw_pivot=(0, -0.54 * hr, -0.65 * hr),
        jaw=[(0, 0, 0.54 * hr, 0.33 * hr), (0.54 * hl, 0.0, 0.35 * hr * mz, 0.24 * hr), (0.78 * hl, 0.0, 0.29 * hr * mz, 0.22 * hr)],
        jaw_role=jaw_role,
        fleg=[(0.56 * W, -0.30 * L, z0f), (0.52 * W, -0.313 * L, z0f * 0.695), (0.46 * W, -0.333 * L, z0f * 0.39),
              (0.46 * W, -0.333 * L, 0.0)],
        frad=[(0.28 * D * min(fh, 1.15), 0.37 * D * min(fh, 1.15)), (0.18 * D * fh, 0.22 * D * fh), (0.12 * D * fh, 0.13 * D * fh), (0.127 * D * fh, 0.15 * D * fh)],
        fleg_roles=fleg_roles, hoof=hoof,
        hleg=[(0.65 * W, 0.39 * L, z0h), (0.63 * W, 0.27 * L, z0h * 0.67), (0.48 * W, (0.39 + 0.04 * hock) * L, z0h * 0.40),
              (0.48 * W, (0.39 + 0.01 * hock) * L, 0.0)],
        hrad=[(0.40 * D * min(fh, 1.1), 0.57 * D * min(fh, 1.1)), (0.23 * D * fh, 0.28 * D * fh), (0.13 * D * fh, 0.17 * D * fh), (0.12 * D * fh, 0.14 * D * fh)],
        hleg_roles=hleg_roles, paw=paw,
        tail=tail or queue_gen(0.5 * L, zc, 0.3 * L, 50, 15, (0.03, 0.025, 0.015), "ventre"),
    )
    info = dict(head=head, pitch=pitch, hl=hl, hr=hr, L=L, zc=zc, W=W, D=D, body=body, neck=neck)
    if extras:
        p["extras"] = extras(info)
    if head_extra:
        p["head_extra"] = head_extra(info)
    p["info"] = info
    return p


def _oreille(a, info, d, dz, dx, long, large, rel=35, role="corps", inner="ventre", sortie=25):
    """Oreille : base sur le crane, tige vers le haut et vers l'exterieur."""
    base = hp(info, d, dz, dx)
    out = math.radians(sortie)
    tip = (base[0] + math.sin(out) * long * 0.6, base[1] + 0.1 * long * (1 if rel > 0 else -1), base[2] + long * math.cos(out) * 0.9)
    mid = tuple((b + t) / 2 for b, t in zip(base, tip))
    specs = [(base[0], base[1], base[2], large * 0.55, 0.01 + large * 0.12),
             (mid[0], mid[1], mid[2], large, 0.012 + large * 0.12),
             (tip[0], tip[1], tip[2], large * 0.25, 0.006)]
    ears_world(a, specs, role, inner)


def _tige(a, info, d, dz, dx, pts_rel, rayons, role="corne", sides=6):
    """Corne ou andouiller : points relatifs (x, y, z) a la base placee sur le crane."""
    bx, by, bz = hp(info, d, dz, dx)
    pts = [(bx + x, by + y, bz + z) for (x, y, z) in pts_rel]
    antler(a, pts, rayons, role=role, sides=sides)


def _palme(a, info, d, dz, dx, long, large, haut, tines=3, role="corne"):
    """Bois palmes : perche courte, large pale plate et quelques pointes sur le bord avant."""
    bx, by, bz = hp(info, d, dz, dx)
    t = 0.045 * large / 0.2 + 0.012
    t = t * 1.5
    pts = [(bx, by, bz, t, t), (bx + long * 0.22, by - 0.02, bz + haut * 0.3, t * 0.95, t * 0.95),
           (bx + long * 0.42, by - 0.03, bz + haut * 0.62, large * 0.85, t * 0.75),
           (bx + long * 0.72, by + 0.0, bz + haut * 0.85, large * 0.85, t * 0.7),
           (bx + long, by + large * 0.3, bz + haut, large * 0.3, t * 0.45)]
    for s in (1, -1):
        a.loft("Tete", role, [(s * x, y, z, ra, rb) for (x, y, z, ra, rb) in pts], sides=4, c0=0.4, c1=0.6)
        for k in range(tines):
            f = (k + 1) / (tines + 1)
            sx, sy, sz = bx + long * (0.35 + 0.55 * f), by - large * 1.5, bz + haut * (0.55 + 0.4 * f)
            a.loft("Tete", role, [(s * sx, sy + large * 1.4, sz, t * 0.8, t * 0.8), (s * (sx + 0.02), sy - 0.07 - 0.02 * k, sz + 0.05, t * 0.55, t * 0.55),
                                  (s * (sx + 0.03), sy - 0.15 - 0.02 * k, sz + 0.1, t * 0.12, t * 0.12)], sides=5, c0=0.4, c1=0.7)


def queue_lisse(pts, rayons, role, role2=None, par_seg=4):
    """Queue d'un seul tenant : courbe lisse (Catmull-Rom) passant par pts (y, z) ; rayons (r0, r_milieu, r_bout) interpoles.
    Queue1 prend la premiere moitie, Queue2 la seconde, avec la meme tangente au raccord."""
    def cr(p0, p1, p2, p3, t):
        return tuple(0.5 * (2 * b + (-a + c) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (-a + 3 * b - 3 * c + d) * t ** 3)
                     for a, b, c, d in zip(p0, p1, p2, p3))
    ctrl = [pts[0]] + list(pts) + [pts[-1]]
    courbe = []
    for i in range(len(pts) - 1):
        for k in range(par_seg):
            courbe.append(cr(ctrl[i], ctrl[i + 1], ctrl[i + 2], ctrl[i + 3], k / par_seg))
    courbe.append(pts[-1])
    n = len(courbe)
    r0, r1, r2 = rayons
    secs = []
    for i, (y, z) in enumerate(courbe):
        u = i / (n - 1)
        r = lerp(r0, r1, u * 2) if u < 0.5 else lerp(r1, r2, (u - 0.5) * 2)
        secs.append((y, z, r, r))
    m = n // 2
    return tail_simple(None, None, secs[:m + 1], secs[m:], role, role2=role2)


# ---- cervides : daim, elan

def _extras_daim(info):
    def f(a, pal):
        _oreille(a, info, 0.02, 0.05, 0.05, 0.12, 0.045, role="corps")
        _palme(a, info, 0.0, 0.07, 0.06, 0.45, 0.14, 0.4)
        sc = sorted(info["body"], key=lambda s: -s[0])
        for k, y in enumerate((0.33, 0.2, 0.08, -0.04, -0.16, -0.28, 0.26, 0.0)):  # taches blanches sur les flancs
            _, z, rx, rz = interp(sc, 0, y * info["L"] / 1.15)
            art = "Bassin" if y > 0.22 else ("Colonne" if y > -0.08 else "Poitrine")
            for s in (1, -1):
                a.ell(art, "ventre", (s * rx * 0.93, y * info["L"] / 1.15, z + rz * (0.25 if k < 6 else 0.5)), (0.012, 0.022, 0.022), sub=0)
    return f


DAIM = quad(L=1.15, zc=0.74, W=0.15, D=0.2, nl=0.34, nz=0.3, hl=0.28, hr=0.062, pitch=45, fat=0.9,
            roles=flanc(0.45, dessus=0.82, dessus_role="accent"), hoof=0.05, extras=_extras_daim,
            tail=queue_gen(0.6, 0.78, 0.22, 25, 20, (0.03, 0.026, 0.018), "accent"))


def _extras_elan(info):
    def f(a, pal):
        _oreille(a, info, 0.02, 0.1, 0.1, 0.2, 0.06, role="corps")
        _palme(a, info, 0.0, 0.13, 0.11, 0.8, 0.28, 0.3, tines=4)
        # fanon sous la gorge
        bx, by, bz = hp(info, 0.1, -0.16, 0.0)
        a.ell("Tete", "corps", (bx, by, bz), (0.035, 0.05, 0.09), sub=1)
    return f


ELAN = quad(L=1.8, zc=1.3, W=0.27, D=0.42, nl=0.4, nz=0.0, hl=0.62, hr=0.115, pitch=62, fat=1.0, mz=1.5, hump=0.2, mass_neck=1.15,
            roles=flanc(0.55), hoof=0.09, fleg_roles=("corps", "ventre", "ventre"), hleg_roles=("corps", "ventre", "ventre"),
            extras=_extras_elan, nose=("sombre", 0.55),
            tail=queue_gen(0.95, 1.35, 0.15, 60, 10, (0.04, 0.03, 0.02), "ventre"),
            head_roles=lambda th, i, n: "ventre" if (i >= n - 2 and math.sin(math.radians(th)) > -0.2) else "corps")


# ---- caprins : chevre, mouflon, bouquetin

def _barbiche(info, long=0.07):
    def f(a):
        # repere local de la tete : menton
        a.loft("Tete", "ventre", [(0, -info["hl"] * 0.9, -info["hr"] * 0.5, 0.012, 0.012), (0, -info["hl"] * 0.88, -info["hr"] * 0.5 - long * 0.5, 0.012, 0.012),
                                  (0, -info["hl"] * 0.86, -info["hr"] * 0.5 - long, 0.004, 0.004)], sides=4, c0=0.3, c1=0.7)
    return f


def _extras_chevre(info):
    def f(a, pal):
        _oreille(a, info, 0.0, 0.03, 0.045, 0.09, 0.035, role="corps", sortie=70)
        _tige(a, info, 0.0, 0.05, 0.028, [(0.0, 0, 0), (0.03, 0.12, 0.1), (0.05, 0.28, 0.13), (0.05, 0.4, 0.07), (0.05, 0.44, 0.0)],
              [0.024, 0.021, 0.016, 0.01, 0.004], sides=6)
    return f


CHEVRE = quad(L=0.85, zc=0.55, W=0.11, D=0.15, nl=0.2, nz=0.15, hl=0.2, hr=0.048, pitch=38, fat=0.85, hoof=0.04,
              roles=flanc(0.4, dessus=0.85, dessus_role="accent"), extras=_extras_chevre, head_extra=lambda info: _barbiche(info, 0.09),
              tail=queue_gen(0.45, 0.62, 0.11, -50, 10, (0.02, 0.016, 0.01), "accent"))


def _extras_mouflon(info):
    def f(a, pal):
        _oreille(a, info, 0.0, 0.03, 0.045, 0.06, 0.03, role="corps", sortie=80)
        spir = []
        for k in range(11):
            t = k / 10
            ang = math.radians(15 + 400 * t)
            r = 0.15 - 0.075 * t
            spir.append((0.03 + 0.15 * math.sin(math.pi * t * 0.85), 0.0 + r * math.cos(ang) - 0.05, 0.0 + r * math.sin(ang) + 0.01))
        _tige(a, info, 0.0, 0.06, 0.02, spir, [0.04 - 0.03 * (k / 10) ** 0.8 for k in range(11)], sides=6)
    return f


MOUFLON = quad(L=1.0, zc=0.62, W=0.125, D=0.18, nl=0.22, nz=0.14, hl=0.23, hr=0.055, pitch=36, fat=0.9, hoof=0.045,
               roles=flanc(0.35, dessus=0.78, dessus_role="accent"), fleg_roles=("corps", "ventre", "ventre"),
               hleg_roles=("corps", "ventre", "ventre"), extras=_extras_mouflon,
               tail=queue_gen(0.52, 0.66, 0.08, 40, 0, (0.025, 0.02, 0.012), "accent"))


def _extras_bouquetin(info):
    def f(a, pal):
        _oreille(a, info, 0.0, 0.03, 0.05, 0.08, 0.034, role="corps", sortie=70)
        _tige(a, info, 0.0, 0.06, 0.03, [(0, 0, 0), (0.02, 0.04, 0.18), (0.05, 0.16, 0.38), (0.07, 0.32, 0.5), (0.08, 0.5, 0.52), (0.08, 0.6, 0.47)],
              [0.034, 0.032, 0.028, 0.02, 0.012, 0.004], sides=6)
        # nodosites : anneaux plus larges sur la corne
        for s in (1, -1):
            bx, by, bz = hp(info, 0.0, 0.06, 0.03)
            for (x, y, z) in ((0.02, 0.05, 0.2), (0.04, 0.1, 0.3), (0.06, 0.2, 0.43), (0.075, 0.37, 0.51)):
                a.ell("Tete", "corne", (s * (bx + x), by + y, bz + z), (0.04, 0.04, 0.04), sub=0)
    return f


BOUQUETIN = quad(L=1.2, zc=0.74, W=0.14, D=0.22, nl=0.25, nz=0.2, hl=0.28, hr=0.06, pitch=38, fat=0.95, hoof=0.05,
                 roles=flanc(0.4), fleg_roles=("corps", "ventre", "accent"), hleg_roles=("corps", "ventre", "accent"),
                 extras=_extras_bouquetin, head_extra=lambda info: _barbiche(info, 0.08),
                 tail=queue_gen(0.62, 0.8, 0.12, -40, 10, (0.022, 0.018, 0.012), "accent"))


# ---- bovides : bison

def _extras_bison(info):
    def f(a, pal):
        _oreille(a, info, 0.02, 0.08, 0.14, 0.1, 0.045, role="corps", sortie=80)
        _tige(a, info, 0.02, 0.1, 0.14, [(0, 0, 0), (0.1, 0.03, 0.06), (0.17, 0.05, 0.17), (0.17, 0.03, 0.3), (0.14, 0.0, 0.36)],
              [0.05, 0.044, 0.034, 0.022, 0.006], sides=6)
        # criniere : grosses touffes sombres sur le garrot, le cou, le front et la barbe
        sc = sorted(info["body"], key=lambda s: -s[0])
        for y in (-0.35, -0.5, -0.65, -0.78):
            _, z, rx, rz = interp(sc, 0, y * info["L"] / 1.9)
            a.ell("Poitrine", "accent", (0, y * info["L"] / 1.9, z + rz * 0.55), (rx * 0.95, 0.15, rz * 0.65), sub=1)
        for s in (1, -1):
            a.ell("Cou", "accent", (s * 0.12, info["neck"][1][0] - 0.1, info["neck"][1][1] + 0.0), (0.17, 0.2, 0.25), sub=1)
        a.ell("Cou", "accent", (0, info["neck"][1][0] - 0.1, info["neck"][1][1] + 0.0), (0.2, 0.22, 0.28), sub=1)
        bx, by, bz = hp(info, 0.1, 0.1, 0.0)
        a.ell("Tete", "accent", (0, by, bz + 0.02), (0.19, 0.16, 0.14), sub=1)  # toupet
        bx, by, bz = hp(info, 0.35, -0.2, 0.0)
        a.ell("Tete", "accent", (0, by, bz), (0.06, 0.08, 0.19), sub=1)  # barbe
        # culotte pale a l'arriere
    return f


BISON = quad(L=1.9, zc=1.08, W=0.34, D=0.5, nl=0.3, nz=-0.1, hl=0.5, hr=0.16, pitch=72, fat=1.35, mz=1.25, hump=0.42, mass_neck=1.2,
             roles=lambda th, i, n: "ventre" if math.sin(math.radians(th)) < -0.5 else "corps", hoof=0.08,
             fleg_roles=("accent", "corps", "ventre"), hleg_roles=("corps", "corps", "ventre"), extras=_extras_bison,
             nose=("sombre", 0.55), tail=queue_gen(0.98, 1.2, 0.5, 80, 0, (0.04, 0.03, 0.025), "corps", touffe=("accent", (0, 1.0, 0.62), (0.05, 0.08, 0.1))))


# ---- equides : cheval

def _extras_cheval(info):
    def f(a, pal):
        _oreille(a, info, 0.0, 0.05, 0.05, 0.14, 0.04, role="corps", sortie=15)
        # crinière : plaque sombre le long du cou
        n = info["neck"]
        for k in range(4):
            y, z = n[k][0], n[k][1]
            a.ell("Cou", "accent", (0, y + 0.02, z + n[k][3] * 0.95), (0.025, 0.09, 0.07), sub=1)
        _, z, rx, rz = n[0]
        a.ell("Poitrine", "accent", (0, n[0][0] + 0.1, z + rz * 0.9), (0.03, 0.1, 0.07), sub=1)
        bx, by, bz = hp(info, 0.0, 0.07, 0.0)
        a.ell("Tete", "accent", (0, by + 0.02, bz), (0.05, 0.06, 0.07), sub=1)  # toupet
    return f


CHEVAL = quad(L=1.5, zc=1.0, W=0.2, D=0.3, nl=0.5, nz=0.5, hl=0.55, hr=0.1, pitch=32, fat=0.95, mz=0.95, hoof=0.08, hock=0.6,
              roles=lambda th, i, n: "ventre" if math.sin(math.radians(th)) < -0.65 else "corps",
              fleg_roles=("corps", "corps", "accent"), hleg_roles=("corps", "corps", "accent"), extras=_extras_cheval,
              head_roles=lambda th, i, n: "accent" if (i >= n - 1) else "corps",
              tail=queue_gen(0.72, 1.02, 0.85, 35, 35, (0.05, 0.075, 0.04), "accent", touffe=None))


# ---- canides : loup

def _epaules(a, info, k=1.0):
    """Omoplates saillantes au-dessus de la ligne du dos (tete portee bas) : les epaules se voient de profil."""
    L, W, D, zc = info["L"], info["W"], info["D"], info["zc"]
    for s in (1, -1):
        a.ell("Poitrine", "corps", (s * W * 0.62, -0.3 * L, zc + D * 0.55), (W * 0.5 * k, 0.15 * L * k, D * 0.55 * k), sub=1)


def _extras_loup(info):
    def f(a, pal):
        _oreille(a, info, 0.0, 0.07, 0.045, 0.12, 0.04, role="corps", sortie=10)
        _epaules(a, info, 1.0)
        bx, by, bz = hp(info, 0.04, -0.03, 0.0)
        for s in (1, -1):
            a.ell("Tete", "ventre", (s * 0.06, by + 0.03, bz), (0.04, 0.06, 0.055), sub=1)  # favoris clairs
        # collerette : grosse fourrure autour du cou, plus claire en bas
        nk = info["neck"]
        for (y, z, rx, rz) in nk[:3]:
            a.ell("Cou", "corps", (0, y - 0.04, z + 0.02), (rx * 1.28, 0.1, rz * 1.22), sub=1)
        y, z, rx, rz = nk[1]
        a.ell("Cou", "ventre", (0, y - 0.04, z - rz * 0.55), (rx * 0.95, 0.09, rz * 0.7), sub=1)
    return f


LOUP = quad(L=0.95, zc=0.5, W=0.115, D=0.19, nl=0.2, nz=-0.02, hl=0.17, hr=0.085, pitch=12, fat=1.0, lrad=1.55, mz=0.9, hoof=0.0, hock=0.3, mass_neck=1.1,
            roles=flanc(0.3, dessus=0.55, dessus_role="accent"), fleg_roles=("corps", "corps", "accent"),
            hleg_roles=("corps", "corps", "accent"), extras=_extras_loup, paw=("accent", 1.0), nose=("sombre", 0.7),
            head_roles=lambda th, i, n: "ventre" if (math.sin(math.radians(th)) < -0.15 or i >= n - 1) else "corps",
            tail=queue_lisse([(0.46, 0.5), (0.6, 0.42), (0.66, 0.26), (0.67, 0.07)], (0.045, 0.085, 0.06), "corps", role2="accent"))


# ---- ursides, mustelides : ours, blaireau

def _extras_ours(info):
    def f(a, pal):
        for s in (1, -1):
            bx, by, bz = hp(info, 0.0, 0.1, 0.1)
            a.ell("Tete", "corps", (s * bx, by + 0.02, bz), (0.05, 0.035, 0.05), sub=1)
            a.ell("Tete", "ventre", (s * bx, by - 0.005, bz), (0.03, 0.02, 0.03), sub=0)
    return f


OURS = quad(L=1.55, zc=0.82, W=0.35, D=0.4, nl=0.2, nz=0.05, hl=0.36, hr=0.14, pitch=35, fat=1.55, mz=1.0, hump=0.2, mass_neck=1.2, hoof=0.0,
            roles=lambda th, i, n: "corps", fleg_roles=("corps", "corps", "sombre"), hleg_roles=("corps", "corps", "sombre"),
            extras=_extras_ours, nose=("sombre", 0.5),
            head_roles=lambda th, i, n: "ventre" if (i >= n - 1 and math.sin(math.radians(th)) > -0.1) else "corps",
            tail=queue_gen(0.78, 0.78, 0.08, 20, 0, (0.04, 0.03, 0.02), "corps"))


def _extras_blaireau(info):
    def f(a, pal):
        _oreille(a, info, 0.0, 0.035, 0.045, 0.045, 0.025, role="sombre", inner="ventre", sortie=40)
    return f


BLAIREAU = quad(L=0.7, zc=0.3, W=0.17, D=0.15, nl=0.1, nz=-0.01, hl=0.2, hr=0.058, pitch=12, fat=0.9, mz=0.8, hoof=0.0,
                roles=lambda th, i, n: "ventre" if math.sin(math.radians(th)) < -0.2 else ("accent" if math.sin(math.radians(th)) > 0.35 else "corps"),
                fleg_roles=("sombre", "sombre", "sombre"), hleg_roles=("sombre", "sombre", "sombre"), extras=_extras_blaireau,
                head_roles=lambda th, i, n: "sombre" if (abs(math.cos(math.radians(th))) > 0.55 and i < n - 1) else "ventre",
                nose=("sombre", 0.5), tail=queue_gen(0.34, 0.31, 0.1, 30, 10, (0.04, 0.035, 0.02), "corps"))


# ---- felins : lynx, puma

def _extras_lynx(info):
    def f(a, pal):
        _oreille(a, info, 0.0, 0.07, 0.05, 0.1, 0.04, role="corps", sortie=15)
        _epaules(a, info, 0.75)
        for s in (1, -1):
            bx, by, bz = hp(info, 0.0, 0.07, 0.05)
            # pinceau d'oreille : touffe noire plus longue que l'oreille
            a.loft("Tete", "sombre", [(s * (bx + 0.02), by - 0.01, bz + 0.08, 0.012, 0.012), (s * (bx + 0.035), by - 0.01, bz + 0.19, 0.003, 0.003)],
                   sides=4, c0=0.3, c1=0.8)
            # collerette de poils sur les joues
            a.ell("Tete", "ventre", (s * 0.075, hp(info, 0.06, -0.04)[1], hp(info, 0.06, -0.04)[2]), (0.05, 0.065, 0.06), sub=1)
    return f


LYNX = quad(hock=0.5, L=0.7, zc=0.4, W=0.125, D=0.16, nl=0.1, nz=-0.04, hl=0.12, hr=0.085, pitch=12, fat=1.1, lrad=1.5, mz=1.0, hoof=0.0, mass_neck=1.25,
            roles=flanc(0.3), fleg_roles=("corps", "corps", "corps"), hleg_roles=("corps", "corps", "corps"), extras=_extras_lynx,
            paw=("ventre", 1.0), nose=("sombre", 0.7), eye_up=0.4,
            head_roles=lambda th, i, n: "ventre" if (math.sin(math.radians(th)) < -0.3 or i >= n - 1) else "corps",
            tail=queue_gen(0.36, 0.38, 0.12, 10, 0, (0.06, 0.058, 0.05), "corps", role2=lambda th, i, n: "sombre"))


def _extras_puma(info):
    def f(a, pal):
        _oreille(a, info, 0.0, 0.08, 0.055, 0.08, 0.04, role="corps", sortie=10)
        _epaules(a, info, 0.8)
        for s in (1, -1):
            a.ell("Tete", "ventre", (s * 0.05, hp(info, 0.06, -0.04)[1], hp(info, 0.06, -0.04)[2]), (0.035, 0.05, 0.05), sub=1)
    return f


PUMA = quad(hock=0.5, L=1.0, zc=0.54, W=0.15, D=0.235, nl=0.12, nz=-0.05, hl=0.16, hr=0.105, pitch=12, fat=1.15, lrad=1.5, mz=1.0, hoof=0.0, mass_neck=1.2,
            roles=flanc(0.3), fleg_roles=("corps", "corps", "corps"), hleg_roles=("corps", "corps", "corps"), extras=_extras_puma,
            paw=("ventre", 1.0), nose=("sombre", 0.7), eye_up=0.4,
            head_roles=lambda th, i, n: "ventre" if (math.sin(math.radians(th)) < -0.3 or i >= n - 1) else "corps",
            tail=queue_lisse([(0.5, 0.52), (0.76, 0.44), (1.04, 0.28), (1.3, 0.22), (1.52, 0.32)], (0.075, 0.065, 0.06), "corps", role2="accent"))


# ------------------------------------------------------------------------------------------ oiseaux

def ois(bl, br, zc, nl, nr, hl, hr, bill, bill_kind, S=None, chord=None, sweep=0.3, leg=None, tilt=0.0, neck_curve="droit",
        doigts=0, queue_long=None, queue_large=None, extras=None, bill_len_roles=None, roles=None, neck_roles=None,
        head_roles=None, wing_roles=None, tip_roles=None, queue_roles=None, head_up=0.0, pied_len=None, repli=False, trail=0.25, fan=0, fan_roles=None):
    """Oiseau. S : demi-envergure (ailes ouvertes, oiseaux du ciel) ; sans S, ailes repliees (oiseaux de terre).
    leg : hauteur des pattes (oiseaux de terre) ; sinon les pattes pendent derriere (trail : longueur, m)."""
    ys = (0.5, 0.38, 0.1, -0.15, -0.35)
    kx = (0.2, 0.75, 1.0, 0.92, 0.68)
    kz = (0.25, 0.8, 1.0, 0.95, 0.75)
    body = [(y * bl, zc - tilt * y * bl + (0.1 * br if i < 2 else 0.0), br * kx[i], br * kz[i]) for i, y in enumerate(ys)]
    neck_start = (body[-1][0] + 0.1 * bl * 0.4, body[-1][1] + br * 0.15)
    courbes = {
        "droit": [(0.0, 0.0), (-0.12, 0.5), (-0.2, 1.0)],
        "s": [(0.0, 0.0), (-0.22, 0.4), (0.0, 0.7), (-0.25, 1.0)],
        "court": [(0.0, 0.0), (-0.3, 0.45), (-0.4, 0.9)],
        "avant": [(0.0, 0.0), (-0.5, 0.35), (-0.9, 0.55)],
    }[neck_curve]
    neck = []
    nn = len(courbes)
    ctrl = [courbes[0]] + list(courbes) + [courbes[-1]]
    total = 3 * (nn - 1) + 1  # 3 sections par segment de la courbe de controle : cou lisse
    for k in range(total):
        u = k / (total - 1) * (nn - 1)
        i = min(int(u), nn - 2)
        t = u - i
        p0, p1, p2, p3 = ctrl[i], ctrl[i + 1], ctrl[i + 2], ctrl[min(i + 3, len(ctrl) - 1)]
        dy = 0.5 * ((2 * p1[0]) + (-p0[0] + p2[0]) * t + (2 * p0[0] - 5 * p1[0] + 4 * p2[0] - p3[0]) * t * t + (-p0[0] + 3 * p1[0] - 3 * p2[0] + p3[0]) * t ** 3)
        dz = 0.5 * ((2 * p1[1]) + (-p0[1] + p2[1]) * t + (2 * p0[1] - 5 * p1[1] + 4 * p2[1] - p3[1]) * t * t + (-p0[1] + 3 * p1[1] - 3 * p2[1] + p3[1]) * t ** 3)
        tt = k / (total - 1)
        neck.append((neck_start[0] + dy * nl, neck_start[1] + dz * nl, nr * lerp(1.0, 0.55, tt), nr * lerp(1.05, 0.6, tt)))
    hb = (0, neck[-1][0], neck[-1][1])
    pitch = 8 + head_up
    skull = [(0, 0, 0.82 * hr, 0.86 * hr), (0.5 * hl, 0.0, hr, hr), (hl, -0.004, 0.68 * hr, 0.7 * hr)]
    kinds = {
        "plat": [(0.9 * hl, -0.008, 0.55 * hr, 0.3 * hr), (0.9 * hl + 0.55 * bill, -0.012, 0.6 * hr, 0.25 * hr), (0.9 * hl + bill, -0.016, 0.5 * hr, 0.2 * hr)],
        "lance": [(0.9 * hl, -0.008, 0.32 * hr, 0.34 * hr), (0.9 * hl + 0.55 * bill, -0.01, 0.24 * hr, 0.26 * hr), (0.9 * hl + bill, -0.012, 0.04 * hr, 0.04 * hr)],
        "crochet": [(0.9 * hl, -0.008, 0.45 * hr, 0.55 * hr), (0.9 * hl + 0.55 * bill, -0.03 * bill / hr, 0.35 * hr, 0.45 * hr),
                    (0.9 * hl + bill, -0.28 * bill, 0.1 * hr, 0.14 * hr)],
        "cone": [(0.9 * hl, -0.008, 0.42 * hr, 0.44 * hr), (0.9 * hl + 0.55 * bill, -0.012, 0.34 * hr, 0.34 * hr), (0.9 * hl + bill, -0.016, 0.08 * hr, 0.1 * hr)],
        "court": [(0.9 * hl, -0.008, 0.38 * hr, 0.36 * hr), (0.9 * hl + 0.6 * bill, -0.01, 0.26 * hr, 0.24 * hr), (0.9 * hl + bill, -0.012, 0.07 * hr, 0.07 * hr)],
    }
    bec = kinds[bill_kind]
    p = dict(
        corps=(0.0, zc), body=body, roles=roles or (lambda th, i, n: "ventre" if math.sin(math.radians(th)) < -0.15 else "corps"),
        neck=neck, neck_roles=neck_roles or (lambda th, i, n: "ventre" if i == 0 else "corps"),
        head=hb, pitch=pitch, skull=skull, head_roles=head_roles or (lambda th, i, n: "corps"),
        bec=bec, eye=(0.8 * hr, -0.5 * hl, 0.3 * hr), eye_r=max(0.008, 0.2 * hr),
    )
    if bill_kind in ("crochet",):
        p["bec_cap"] = 0.8
    # ailes
    if S is not None and not leg:
        leg = 1
    if S is not None:
        c = chord or br * 1.6
        yc = body[2][0] + 0.02 * bl
        z0 = zc + 0.1 * br
        x0 = 0.55 * br
        xm = 0.5 * S
        sw = sweep
        p["aile"] = [(x0, yc - 0.02, z0, c * 0.5, c * 0.09), (xm, yc + sw * 0.3 * S, z0 + 0.02, c * 0.45, c * 0.08)]
        p["bout"] = [p["aile"][1], (0.78 * S, yc + sw * 0.65 * S, z0 + 0.05, c * 0.34, c * 0.06), (S, yc + sw * S, z0 + 0.1, c * 0.1, c * 0.03)]
        p["aile_roles"] = wing_roles or (lambda th, i, n: "corps")
        p["bout_roles"] = tip_roles or (lambda th, i, n: "sombre" if i / n >= 0.6 else "corps")
        if doigts:
            plum = []
            for k in range(doigts):
                f = k / max(1, doigts - 1)
                y1 = yc + sw * 0.6 * S + f * c * 0.5
                plum.append(([(0.7 * S, y1, z0 + 0.04, c * 0.1, c * 0.03), (0.86 * S, y1 + sw * 0.1 * S + f * c * 0.15, z0 + 0.07, c * 0.08, c * 0.025),
                              (0.98 * S + 0.02 * f, y1 + sw * 0.18 * S + f * c * 0.3, z0 + 0.1 - f * 0.02, c * 0.02, c * 0.01)], "sombre"))
            p["plumes"] = plum
        # pattes
        if leg:
            tr = trail
            p["serre"] = [(0.28 * br, body[1][0] - 0.05, zc - 0.5 * br, 0.011 + 0.012 * br, 0.011 + 0.012 * br),
                          (0.3 * br, body[1][0] + tr * 0.5, zc - 0.5 * br - 0.03, 0.008, 0.008),
                          (0.3 * br, body[1][0] + tr, zc - 0.5 * br - 0.06, 0.007, 0.007)]
            p["pied"] = [((0.3 * br, body[1][0] + tr + 0.01, zc - 0.5 * br - 0.065), (0.016, 0.02, 0.006))]
    else:
        hb_ = br * 1.25
        p["aile"] = [(0.88 * br, body[3][0] * 0.4, zc + 0.35 * br, 0.14 * br, 0.55 * br),
                     (0.98 * br, body[2][0] * 0.5, zc + 0.3 * br, 0.14 * br, 0.6 * br)]
        p["bout"] = [p["aile"][1], (0.9 * br, body[1][0] * 0.65, zc + 0.12 * br, 0.11 * br, 0.46 * br),
                     (0.65 * br, body[1][0] * 0.95, zc + 0.0, 0.04 * br, 0.12 * br)]
        p["aile_roles"] = wing_roles or (lambda th, i, n: "corps")
        p["bout_roles"] = tip_roles or (lambda th, i, n: "corps")
        L_ = leg or 0.2
        zt = zc - 0.55 * br
        p["serre"] = [(0.38 * br, 0.01, zt, 0.012 + 0.01 * br, 0.012 + 0.01 * br), (0.4 * br, 0.02, zt * 0.5, 0.008, 0.008), (0.4 * br, 0.0, 0.01, 0.009, 0.009)]
        pl = pied_len or 0.05
        p["pied"] = [((0.4 * br, -pl * 0.7, 0.006), (pl * 0.3, pl, 0.007))]
    # queue
    qy0 = body[0][0]
    if fan:
        qz = body[0][1]
        plates = []
        for k in range(fan):
            ang = math.radians((k / (fan - 1) - 0.5) * 100)
            ex, ey = math.sin(ang), math.cos(ang)
            L2 = queue_long
            secs = [(ex * 0.1 * L2, qy0 - 0.08 * bl, qz, queue_large * 0.15, 0.012),
                    (ex * 0.55 * L2, qy0 + ey * 0.5 * L2, qz + 0.5 * L2 * 0.55, queue_large * 0.24, 0.01),
                    (ex * L2, qy0 + ey * L2, qz + L2 * 0.95, queue_large * 0.18, 0.008)]
            plates.append((secs, (fan_roles or ["queue"])[k % len(fan_roles or ["queue"])]))
        p["queue_x"] = plates
    elif queue_long:
        qw = queue_large or br * 0.8
        q = [(qy0 - 0.12 * bl, body[0][1] + 0.0, qw * 0.35, 0.013), (qy0 + queue_long * 0.5, body[0][1] - 0.02 * queue_long, qw * 0.55, 0.011),
             (qy0 + queue_long, body[0][1] - 0.04 * queue_long, qw * 0.3, 0.007)]
        p["queue"] = [(q, queue_roles or "corps")]
    if extras:
        p["head_fn"] = extras
    return p


def _eyes_big(p, r):
    p["eye_r"] = r
    return p


def _ell_tete(items):
    def f(a):
        for (role, c, r) in items:
            for s in (1, -1):
                a.ell("Tete", role, (s * c[0], c[1], c[2]), r, sub=1)
    return f


# ---- gallinaces et palmipedes (oiseaux de terre, ailes repliees)

PERDRIX = ois(bl=0.24, br=0.066, zc=0.115, nl=0.085, nr=0.031, hl=0.046, hr=0.027, bill=0.016, bill_kind="court", leg=0.065, neck_curve="droit",
              queue_long=0.06, queue_large=0.045, queue_roles="accent", tilt=-0.08, pied_len=0.035, head_up=14,
              roles=lambda th, i, n: "ventre" if math.sin(math.radians(th)) < -0.1 else ("accent" if abs(math.cos(math.radians(th))) > 0.8 and i > 1 else "corps"),
              head_roles=lambda th, i, n: "ventre" if math.sin(math.radians(th)) < 0.1 else "corps",
              extras=_ell_tete([("rouge", (0.019, -0.03, 0.0), (0.008, 0.02, 0.014))]))

OIE = ois(bl=0.62, br=0.14, zc=0.30, nl=0.42, nr=0.04, hl=0.09, hr=0.034, bill=0.05, bill_kind="plat", leg=0.18, neck_curve="s",
          queue_long=0.1, queue_large=0.12, queue_roles="accent", tilt=-0.12, pied_len=0.1,
          head_roles=lambda th, i, n: "corps",
          neck_roles=lambda th, i, n: "ventre" if math.cos(math.radians(th)) < -0.5 else "corps")

DINDE = ois(bl=0.62, br=0.2, zc=0.44, nl=0.3, nr=0.045, hl=0.07, hr=0.03, bill=0.03, bill_kind="court", leg=0.27, neck_curve="court",
            queue_long=0.4, queue_large=0.34, fan=5, fan_roles=["queue", "accent"], tilt=0.2, pied_len=0.09,
            head_roles=lambda th, i, n: "accent", neck_roles=lambda th, i, n: "accent" if i >= 1 else "corps",
            extras=_ell_tete([("rouge", (0.0, -0.055, -0.03), (0.012, 0.02, 0.05)), ("rouge", (0.0, -0.01, 0.03), (0.008, 0.012, 0.03))]))

# ---- oiseaux du ciel (ailes ouvertes, pattes pendantes ou repliees)

CORBEAU = ois(bl=0.4, br=0.07, zc=0.0, nl=0.05, nr=0.048, hl=0.07, hr=0.034, bill=0.07, bill_kind="cone", S=0.5, chord=0.17, sweep=0.22, doigts=5,
              trail=0.12, queue_long=0.2, queue_large=0.1, queue_roles="corps",
              roles=lambda th, i, n: "accent" if math.sin(math.radians(th)) > 0.3 else "corps",
              wing_roles=lambda th, i, n: "accent" if math.sin(math.radians(th)) > 0 else "corps",
              tip_roles=lambda th, i, n: "sombre" if i / n >= 0.7 else ("accent" if math.sin(math.radians(th)) > 0 else "corps"))

PIGEON = ois(bl=0.3, br=0.072, zc=0.0, nl=0.05, nr=0.04, hl=0.05, hr=0.03, bill=0.02, bill_kind="court", S=0.34, chord=0.12, sweep=0.2, doigts=0,
             trail=0.1, queue_long=0.13, queue_large=0.07, queue_roles="sombre",
             neck_roles=lambda th, i, n: "accent" if i >= 1 else "corps",
             wing_roles=lambda th, i, n: "corps",
             tip_roles=lambda th, i, n: "sombre" if i / n >= 0.55 else "corps")


def _hibou_tete(a):
    for s in (1, -1):
        a.ell("Tete", "ventre", (s * 0.034, -0.045, 0.01), (0.032, 0.012, 0.036), sub=1)   # disque facial
        a.ell("Tete", "sombre", (s * 0.034, -0.052, 0.012), (0.014, 0.008, 0.016), sub=0)  # grand oeil
        a.loft("Tete", "accent", [(s * 0.04, -0.03, 0.05, 0.012, 0.01), (s * 0.05, -0.03, 0.085, 0.01, 0.008), (s * 0.052, -0.03, 0.1, 0.002, 0.002)],
               sides=4, c0=0.3, c1=0.8)  # aigrette


HIBOU = ois(bl=0.34, br=0.095, zc=0.0, nl=0.02, nr=0.07, hl=0.1, hr=0.07, bill=0.022, bill_kind="crochet", S=0.46, chord=0.22, sweep=0.14, doigts=3,
            trail=0.08, queue_long=0.12, queue_large=0.1, queue_roles="accent", extras=_hibou_tete,
            roles=lambda th, i, n: "ventre" if math.sin(math.radians(th)) < -0.1 else "corps",
            head_roles=lambda th, i, n: "ventre" if math.sin(math.radians(th)) < -0.2 else "corps",
            neck_roles=lambda th, i, n: "ventre",
            wing_roles=lambda th, i, n: "accent" if math.sin(math.radians(th)) > 0.3 else "corps",
            tip_roles=lambda th, i, n: "sombre" if i / n >= 0.65 else ("accent" if math.sin(math.radians(th)) > 0.3 else "corps"))

BUSE = ois(bl=0.5, br=0.095, zc=0.0, nl=0.04, nr=0.058, hl=0.08, hr=0.04, bill=0.035, bill_kind="crochet", S=0.62, chord=0.25, sweep=0.12, doigts=5,
           trail=0.14, queue_long=0.22, queue_large=0.15, queue_roles="accent",
           roles=lambda th, i, n: "ventre" if math.sin(math.radians(th)) < -0.05 else "corps",
           wing_roles=lambda th, i, n: "corps" if math.sin(math.radians(th)) > 0 else "ventre",
           tip_roles=lambda th, i, n: "sombre" if i / n >= 0.65 else ("corps" if math.sin(math.radians(th)) > 0 else "ventre"))

FAUCON = ois(bl=0.42, br=0.075, zc=0.0, nl=0.03, nr=0.05, hl=0.07, hr=0.036, bill=0.03, bill_kind="crochet", S=0.5, chord=0.14, sweep=0.5, doigts=3,
             trail=0.12, queue_long=0.2, queue_large=0.08, queue_roles="accent",
             head_roles=lambda th, i, n: "accent" if (math.sin(math.radians(th)) > -0.2) else "ventre",
             roles=lambda th, i, n: "ventre" if math.sin(math.radians(th)) < -0.05 else "corps",
             wing_roles=lambda th, i, n: "corps" if math.sin(math.radians(th)) > 0 else "ventre",
             tip_roles=lambda th, i, n: "sombre" if i / n >= 0.6 else ("corps" if math.sin(math.radians(th)) > 0 else "ventre"))

AIGLE = ois(bl=0.85, br=0.15, zc=0.0, nl=0.06, nr=0.085, hl=0.13, hr=0.062, bill=0.07, bill_kind="crochet", S=1.12, chord=0.42, sweep=0.1, doigts=7,
            trail=0.22, queue_long=0.38, queue_large=0.28, queue_roles="accent",
            head_roles=lambda th, i, n: "accent" if math.sin(math.radians(th)) > -0.1 else "corps",
            neck_roles=lambda th, i, n: "accent" if i >= 1 else "corps",
            roles=lambda th, i, n: "ventre" if math.sin(math.radians(th)) < -0.2 else "corps",
            wing_roles=lambda th, i, n: "corps" if math.sin(math.radians(th)) > 0 else "ventre",
            tip_roles=lambda th, i, n: "sombre" if i / n >= 0.65 else ("corps" if math.sin(math.radians(th)) > 0 else "ventre"))


def _vautour_tete(a):
    a.ell("Tete", "ventre", (0.0, 0.03, -0.05), (0.15, 0.11, 0.09), sub=1)   # collerette de duvet


VAUTOUR = ois(bl=0.95, br=0.18, zc=0.0, nl=0.3, nr=0.055, hl=0.13, hr=0.06, bill=0.065, bill_kind="crochet", S=1.3, chord=0.5, sweep=0.05, doigts=7,
              trail=0.2, queue_long=0.3, queue_large=0.22, queue_roles="corps", neck_curve="avant", extras=_vautour_tete,
              head_roles=lambda th, i, n: "accent", neck_roles=lambda th, i, n: "accent" if i >= 1 else "ventre",
              roles=lambda th, i, n: "ventre" if math.sin(math.radians(th)) < -0.3 else "corps",
              wing_roles=lambda th, i, n: "corps" if math.sin(math.radians(th)) > 0 else "ventre",
              tip_roles=lambda th, i, n: "sombre" if i / n >= 0.55 else ("corps" if math.sin(math.radians(th)) > 0 else "ventre"))


def _heron_tete(a):
    for s in (1, -1):
        a.loft("Tete", "accent", [(s * 0.01, -0.0, 0.018, 0.005, 0.005), (s * 0.012, 0.05, 0.03, 0.004, 0.004), (s * 0.012, 0.1, 0.02, 0.001, 0.001)],
               sides=4, c0=0.3, c1=0.8)  # aigrette noire


HERON = ois(bl=0.6, br=0.08, zc=0.0, nl=0.5, nr=0.028, hl=0.12, hr=0.026, bill=0.15, bill_kind="lance", S=0.8, chord=0.22, sweep=0.1, doigts=4,
            trail=0.5, queue_long=0.1, queue_large=0.05, queue_roles="corps", neck_curve="s", extras=_heron_tete,
            head_roles=lambda th, i, n: "ventre" if math.sin(math.radians(th)) < 0.4 else "accent",
            neck_roles=lambda th, i, n: "ventre" if math.cos(math.radians(th)) < -0.3 else "corps",
            wing_roles=lambda th, i, n: "corps", tip_roles=lambda th, i, n: "sombre" if i / n >= 0.5 else "corps")


def _grue_tete(a):
    a.ell("Tete", "rouge", (0.0, -0.02, 0.025), (0.018, 0.03, 0.01), sub=0)


GRUE = ois(bl=0.8, br=0.1, zc=0.0, nl=0.45, nr=0.03, hl=0.09, hr=0.028, bill=0.1, bill_kind="lance", S=1.0, chord=0.28, sweep=0.1, doigts=5,
           trail=0.5, queue_long=0.14, queue_large=0.08, queue_roles="corps", neck_curve="droit", extras=_grue_tete,
           head_roles=lambda th, i, n: "ventre" if math.sin(math.radians(th)) < 0.4 else "accent",
           neck_roles=lambda th, i, n: "accent" if abs(math.cos(math.radians(th))) > 0.6 else "ventre",
           wing_roles=lambda th, i, n: "corps", tip_roles=lambda th, i, n: "sombre" if i / n >= 0.5 else "corps")

CIGOGNE = ois(bl=0.8, br=0.11, zc=0.0, nl=0.4, nr=0.034, hl=0.1, hr=0.03, bill=0.2, bill_kind="lance", S=1.1, chord=0.3, sweep=0.1, doigts=6,
              trail=0.55, queue_long=0.16, queue_large=0.1, queue_roles="corps", neck_curve="droit",
              head_roles=lambda th, i, n: "corps", neck_roles=lambda th, i, n: "corps",
              wing_roles=lambda th, i, n: "corps", tip_roles=lambda th, i, n: "sombre" if i >= 1 else "corps")
