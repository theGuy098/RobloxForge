"""Briques communes aux familles : tronc en trois articulations, membres, tete, oreilles."""
import math

from faune_kit import (Animal, interp, rot_x, move, two_tone)  # noqa: F401

LEG_ARTS = {
    ("av", "G"): ("EpauleAvG", "CoudeAvG", "PatteAvG"),
    ("av", "D"): ("EpauleAvD", "CoudeAvD", "PatteAvD"),
    ("ar", "G"): ("HancheArG", "GenouArG", "PatteArG"),
    ("ar", "D"): ("HancheArD", "GenouArD", "PatteArD"),
}


def torso(a, secs, cut1, cut2, roles, sides=8, rear=0.5, front=0.6):
    """Tronc : secs = (y, zc, rx, rz) d'arriere (y grand) en avant. Trois lofts : Bassin, Colonne, Poitrine.

    Les anneaux de jonction sont identiques : pas de fente. cut1 > cut2 (y).
    """
    sc = sorted(secs, key=lambda s: -s[0])
    s1, s2 = interp(sc, 0, cut1), interp(sc, 0, cut2)
    part = {
        "Bassin": [s for s in sc if s[0] > cut1] + [s1],
        "Colonne": [s1] + [s for s in sc if cut2 < s[0] < cut1] + [s2],
        "Poitrine": [s2] + [s for s in sc if s[0] < cut2],
    }
    ends = {"Bassin": (rear, None), "Colonne": (None, None), "Poitrine": (None, front)}
    def tang(y):
        for s0, s1_ in zip(sc, sc[1:]):
            if s0[0] >= y - 1e-9 and y + 1e-9 >= s1_[0]:
                return (0, s1_[0] - s0[0], s1_[1] - s0[1])
        return (0, -1, 0)

    t_cut = {"Bassin": (None, tang(cut1)), "Colonne": (tang(cut1), tang(cut2)), "Poitrine": (tang(cut2), None)}
    for art, ss in part.items():
        a.loft(art, roles, [(0, y, z, rx, rz) for (y, z, rx, rz) in ss], sides=sides, c0=ends[art][0], c1=ends[art][1],
               t0=t_cut[art][0], t1=t_cut[art][1])
    a.pivot("Bassin", (0, cut1 + 0.0, interp(sc, 0, cut1)[1]))
    a.pivot("Colonne", (0, (cut1 + cut2) / 2, interp(sc, 0, (cut1 + cut2) / 2)[1]))
    a.pivot("Poitrine", (0, cut2, interp(sc, 0, cut2)[1]))


def leg(a, kind, side, pts, rad, roles, hoof=None, hoof_role="sombre", sides=6, ball=0.85, hoof_flare=1.15, mass=None, paw=None):
    """Membre a trois segments. pts : 4 points (x pour la gauche, miroir pour la droite) ; rad : 4 (ra, rb).

    kind 'av' ou 'ar', side +1 (gauche, +X) ou -1. roles : un role pour tout le membre ou un triplet.
    hoof : hauteur du sabot (m) pris sur le dernier segment, ou None.
    """
    arts = LEG_ARTS[(kind, "G" if side > 0 else "D")]
    if isinstance(roles, str):
        roles = (roles, roles, roles)
    P = [(side * p[0], p[1], p[2]) for p in pts]
    m = mass if mass is not None else (1.28 if kind == "ar" else 1.16)
    rad = [(rad[0][0] * m, rad[0][1] * m), (rad[1][0] * (1 + (m - 1) * 0.4), rad[1][1] * (1 + (m - 1) * 0.4))] + list(rad[2:])
    for i in range(3):
        art = arts[i]
        a.pivot(art, P[i])
        last = i == 2
        start, end = P[i], P[i + 1]
        r0, r1 = rad[i], rad[i + 1]
        secs = [(start[0], start[1], start[2], r0[0], r0[1])]
        if i == 0:
            # cuisse / epaule en goutte : le haut est enfonce dans le corps (decale vers l'interieur et vers le haut),
            # le renflement est au premier tiers, puis le membre s'affine vers l'articulation suivante
            r0m = max(r0)
            haut = (start[0] - side * 0.5 * r0[0], start[1], start[2] + 0.55 * r0[1])
            tiers = tuple(start[k] + (end[k] - start[k]) * 0.3 for k in range(3))
            secs = [(haut[0], haut[1], haut[2], r0[0] * 0.8, r0[1] * 0.8),
                    (start[0], start[1], start[2], r0[0] * 1.0, r0[1] * 1.0),
                    (tiers[0], tiers[1], tiers[2], r0m * 0.86 if kind == "ar" else r0[0] * 0.95, r0m * 0.9 if kind == "ar" else r0[1] * 0.95)]
            a.loft(art, roles[i], secs + [(end[0], end[1], end[2], r1[0], r1[1])], sides=max(sides, 8), c0=0.7, c1=None)
            if ball and kind == "ar":
                a.ell(art, roles[i], (haut[0], haut[1], haut[2] + 0.1 * r0[1]), (r0[0] * 0.8, r0[1] * 0.85, r0m * 0.8), sub=1)
            continue
        if last and hoof:
            # le dernier segment s'arrete au sabot, qui est un anneau plus large de couleur sombre
            t = 1 - hoof / max(1e-6, math.dist(start, end))
            m = tuple(start[k] + (end[k] - start[k]) * t for k in range(3))
            rm = (r0[0] + (r1[0] - r0[0]) * t, r0[1] + (r1[1] - r0[1]) * t)
            secs.append((m[0], m[1], m[2], rm[0], rm[1]))
            a.loft(art, roles[i], secs, sides=sides, c0=None, c1=None)
            a.loft(art, hoof_role, [(m[0], m[1], m[2], rm[0] * hoof_flare, rm[1] * hoof_flare),
                                    (end[0], end[1], end[2], r1[0] * hoof_flare, r1[1] * hoof_flare)],
                   sides=sides, c0=None, c1=0)
        else:
            secs.append((end[0], end[1], end[2], r1[0], r1[1]))
            a.loft(art, roles[i], secs, sides=sides, c0=None, c1=(0 if last else None))
        if last and paw:
            # gros pied : ellipsoide pose au sol, avance vers l'avant (-Y), pour les carnivores aux pattes courtes et epaisses
            prole, k = paw
            hw, hl_, hh = r1[0] * 1.55 * k, r1[1] * 2.1 * k, max(r1) * 0.95 * k
            a.ell(art, prole, (end[0], end[1] - hl_ * 0.4, hh), (hw, hl_, hh), sub=1)
        if i > 0 and ball:
            a.ell(art, roles[i - 1] if False else roles[i], start, (r0[0] * ball, r0[1] * ball, (r0[0] + r0[1]) / 2 * ball), sub=0)


def head(a, base, pitch, secs, roles, sides=7, c0=0.6, c1=0.4):
    """Crane : secs = (d, zc, rx, rz) le long de l'axe de la tete (d vers l'avant). Pivot Tete = base."""
    a.pivot("Tete", base)
    with a.local(move(*base) @ rot_x(pitch)):
        a.loft("Tete", roles, [(0, -d, z, rx, rz) for (d, z, rx, rz) in secs], sides=sides, c0=c0, c1=c1)


def neck(a, secs, roles, sides=7):
    """Cou : secs = (y, zc, rx, rz), de la base du cou vers la tete. Pivot Cou = premiere section."""
    y, z = secs[0][0], secs[0][1]
    a.pivot("Cou", (0, y, z))
    a.loft("Cou", roles, [(0, y, z, rx, rz) for (y, z, rx, rz) in secs], sides=sides, c0=None, c1=None)


def jaw(a, pivot_local, secs, role):
    """Machoire, dans le repere local de la tete. secs = (d, zc, rx, rz)."""
    a.pivot("Machoire", pivot_local)
    a.loft("Machoire", role, [(0, -d, z, rx, rz) for (d, z, rx, rz) in secs], sides=6, c0=0.5, c1=0.5)


def eyes(a, art, c, r, normal=(1, -0.35, 0.25), role="sombre"):
    """Deux yeux a fleur de crane. c : position de l'oeil gauche (x > 0) ; normale vers l'exterieur."""
    for s in (1, -1):
        a.gem(art, role, (s * c[0], c[1], c[2]), r, (s * normal[0], normal[1], normal[2]), 0.45)


def tail_balls(a, p1, p2, r1, r2, role):
    a.pivot("Queue1", p1)
    a.pivot("Queue2", p2)
    a.ell("Queue1", role, ((p1[0] + p2[0]) / 2, (p1[1] + p2[1]) / 2, (p1[2] + p2[2]) / 2), r1, sub=1)


def ear(a, art, side, secs, role, sides=4):
    a.loft(art, role, [(side * s[0], s[1], s[2], s[3], s[4]) for s in secs], sides=sides, c0=0.5, c1=0.6)
