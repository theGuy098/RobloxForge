"""Familles anatomiques de la faune. Une fonction par famille ; l'espece regle proportions, attributs et robe.

Toutes les mesures sont en metres (animal reel), mises a l'echelle du jeu par kit.Animal.finish.
Vocabulaire des roles de couleur : corps, ventre (dessous, museau, bout de queue), accent (3e ton, marques),
sombre (nez, yeux, sabots), corne (bois, cornes, defenses, bec).
"""
import math

from faune_kit import Animal, move, rot_x, rot_y, rot_z, two_tone
from faune_outils import ear, eyes, head, jaw, leg, neck, torso


def lerp(a, b, t):
    return a + (b - a) * t


def lagomorphe(spec, palette, p):
    """Lapin, lievre : arriere-train haut et massif, pattes arriere repliees, longues oreilles."""
    a = Animal(spec["id"], "Quadrupede", palette)
    torso(a, p["body"], p["cut"][0], p["cut"][1], two_tone(0.35), sides=10, rear=0.6, front=0.7)
    neck(a, p["neck"], two_tone(0.35), sides=7)
    bx, by, bz = p["head"]
    head(a, p["head"], p["pitch"], p["skull"], lambda th, i, n: "ventre" if (i >= n - 1 or math.sin(math.radians(th)) < -0.55) else "corps", sides=10)
    with a.local(move(*p["head"]) @ rot_x(p["pitch"])):
        d = p["skull"][-1][0]
        a.ell("Tete", "accent", (0, -d - 0.004, p["skull"][-1][1] - 0.002), (0.012, 0.012, 0.01), sub=1)  # nez
        eyes(a, "Tete", p["eye"], p["eye_r"], (1, -0.25, 0.3))
        jaw(a, (0, -0.04, -0.03), p["jaw"], "ventre")
    for s in (1, -1):
        e0, e1, e2 = p["ear"]
        ear(a, "Tete", s, [e0, e1, e2], "corps")
        ear(a, "Tete", s, [(e0[0], e0[1] - 0.006, e0[2] + 0.015, e0[3] * 0.55, e0[4] * 1.1),
                           (e1[0], e1[1] - 0.006, e1[2], e1[3] * 0.55, e1[4] * 1.1),
                           (e2[0], e2[1] - 0.006, e2[2] - 0.02, e2[3] * 0.4, e2[4] * 1.1)], "accent")
        if p.get("ear_tip"):
            ear(a, "Tete", s, p["ear_tip"], "sombre")
        leg(a, "av", s, p["fleg"], p["frad"], ("corps", "corps", "ventre"), ball=0.8)
        leg(a, "ar", s, p["hleg"], p["hrad"], ("corps", "corps", "ventre"), ball=0.8)
    q1, q2 = p["tail"]
    a.pivot("Queue1", q1[:3])
    a.pivot("Queue2", q2[:3])
    a.ell("Queue1", "ventre", (q1[0], q1[1] + 0.025, q1[2] + 0.012), q1[3:], sub=1)
    a.ell("Queue2", p.get("tail2_role", "ventre"), (q2[0], q2[1] + 0.02, q2[2] + 0.01), q2[3:], sub=1)
    return a


LAPIN = dict(
    body=[(0.21, 0.125, 0.04, 0.045), (0.16, 0.165, 0.10, 0.115), (0.07, 0.17, 0.115, 0.125),
          (-0.01, 0.155, 0.105, 0.115), (-0.08, 0.14, 0.085, 0.10), (-0.14, 0.125, 0.06, 0.075)],
    cut=(0.09, -0.04),
    neck=[(-0.11, 0.14, 0.06, 0.07), (-0.17, 0.19, 0.05, 0.055)],
    head=(0, -0.17, 0.19), pitch=18,
    skull=[(0, 0.0, 0.048, 0.055), (0.045, 0.004, 0.06, 0.062), (0.09, -0.006, 0.046, 0.046), (0.125, -0.014, 0.028, 0.03)],
    eye=(0.05, -0.045, 0.022), eye_r=0.014,
    jaw=[(0.0, 0.0, 0.026, 0.014), (0.07, 0.004, 0.015, 0.01)],
    ear=[(0.026, -0.15, 0.245, 0.028, 0.007), (0.036, -0.13, 0.32, 0.032, 0.008), (0.05, -0.105, 0.40, 0.011, 0.005)],
    fleg=[(0.065, -0.10, 0.10), (0.07, -0.105, 0.06), (0.07, -0.11, 0.026), (0.07, -0.13, 0.0)],
    frad=[(0.04, 0.045), (0.03, 0.032), (0.02, 0.02), (0.022, 0.03)],
    hleg=[(0.095, 0.11, 0.15), (0.10, 0.06, 0.075), (0.075, 0.17, 0.03), (0.075, 0.07, 0.0)],
    hrad=[(0.075, 0.095), (0.042, 0.047), (0.024, 0.024), (0.024, 0.02)],
    tail=[(0, 0.20, 0.15, 0.04, 0.045, 0.04), (0, 0.245, 0.165, 0.024, 0.026, 0.024)],
)

LIEVRE = dict(
    body=[(0.25, 0.265, 0.035, 0.045), (0.19, 0.30, 0.085, 0.105), (0.08, 0.30, 0.095, 0.12),
          (-0.03, 0.285, 0.085, 0.115), (-0.13, 0.275, 0.075, 0.10), (-0.21, 0.26, 0.055, 0.075)],
    cut=(0.11, -0.06),
    neck=[(-0.18, 0.28, 0.055, 0.075), (-0.27, 0.335, 0.043, 0.055)],
    head=(0, -0.27, 0.335), pitch=12,
    skull=[(0, 0.0, 0.04, 0.05), (0.05, 0.0, 0.05, 0.055), (0.105, -0.012, 0.038, 0.042), (0.165, -0.024, 0.022, 0.028)],
    eye=(0.044, -0.05, 0.022), eye_r=0.013,
    jaw=[(0.0, 0.0, 0.022, 0.013), (0.09, 0.004, 0.012, 0.009)],
    ear=[(0.024, -0.255, 0.385, 0.024, 0.006), (0.035, -0.235, 0.49, 0.03, 0.007), (0.048, -0.21, 0.61, 0.012, 0.005)],
    ear_tip=[(0.0405, -0.222, 0.55, 0.021, 0.0072), (0.047, -0.212, 0.595, 0.015, 0.0065), (0.048, -0.21, 0.612, 0.008, 0.005)],
    fleg=[(0.06, -0.15, 0.24), (0.065, -0.16, 0.14), (0.065, -0.17, 0.05), (0.065, -0.20, 0.0)],
    frad=[(0.034, 0.04), (0.025, 0.027), (0.017, 0.017), (0.02, 0.03)],
    hleg=[(0.085, 0.15, 0.27), (0.09, 0.05, 0.145), (0.065, 0.22, 0.065), (0.065, 0.08, 0.0)],
    hrad=[(0.065, 0.09), (0.04, 0.045), (0.022, 0.022), (0.022, 0.018)],
    tail=[(0, 0.27, 0.285, 0.03, 0.04, 0.035), (0, 0.31, 0.29, 0.02, 0.025, 0.02)],
    tail2_role="sombre",
)


# ====================================================================================== mammiferes generiques

def flanc(limite, dessus=None, dessus_role="accent"):
    """Role selon la hauteur sur l'anneau : dessous `ventre`, dessus facultatif `accent`, sinon `corps`."""
    def f(th, i, n):
        s = math.sin(math.radians(th))
        if dessus is not None and s > dessus:
            return dessus_role
        return "ventre" if s < -limite else "corps"
    return f


def crete(a, art, secs_corps, y0, y1, role, largeur, hauteur, n=4):
    """Ligne de poils dressee sur le dos entre y0 et y1 (y0 > y1), suivant la ligne du dos du tronc."""
    from faune_kit import interp
    sc = sorted(secs_corps, key=lambda s: -s[0])
    pts = []
    for k in range(n + 1):
        y = y0 + (y1 - y0) * k / n
        _, z, rx, rz = interp(sc, 0, y)
        pts.append((0, y, z + rz * 0.92 + hauteur * 0.3, largeur, hauteur))
    a.loft(art, role, pts, sides=4, c0=0.3, c1=0.3)


def mammifere(spec, pal, p):
    a = Animal(spec["id"], "Quadrupede", pal)
    torso(a, p["body"], p["cut"][0], p["cut"][1], p["roles"], sides=p.get("sides", 10), rear=p.get("rear", 0.6), front=0.6)
    neck(a, p["neck"], p.get("neck_roles", p["roles"]), sides=p.get("nsides", 8))
    head(a, p["head"], p["pitch"], p["skull"], p["head_roles"], sides=p.get("hsides", 9), c0=0.5, c1=p.get("muzzle_cap", 0.3))
    with a.local(move(*p["head"]) @ rot_x(p["pitch"])):
        d, z = p["skull"][-1][0], p["skull"][-1][1]
        nrole, nr = p["nose"]
        a.ell("Tete", nrole, (0, -d - nr[1] * 0.5, z), nr, sub=1)
        eyes(a, "Tete", p["eye"], p["eye_r"], p.get("eye_n", (1, -0.3, 0.3)))
        jaw(a, p["jaw_pivot"], p["jaw"], p.get("jaw_role", "ventre"))
        if p.get("head_extra"):
            p["head_extra"](a)
    for s in (1, -1):
        leg(a, "av", s, p["fleg"], p["frad"], p["fleg_roles"], hoof=p.get("hoof"), hoof_role=p.get("hoof_role", "sombre"), ball=p.get("ball", 0.85), paw=p.get("paw"))
        leg(a, "ar", s, p["hleg"], p["hrad"], p["hleg_roles"], hoof=p.get("hoof"), hoof_role=p.get("hoof_role", "sombre"), ball=p.get("ball", 0.85), paw=p.get("paw"))
    p["tail"](a, pal)
    if p.get("extras"):
        p["extras"](a, pal)
    return a


def ears_world(a, specs, role, inner=None):
    for s in (1, -1):
        ear(a, "Tete", s, specs, role)
        if inner:
            ear(a, "Tete", s, [(x, y - 0.004, z + 0.004, ra * 0.6, rb * 1.2) for (x, y, z, ra, rb) in specs], inner)


def antler(a, pts, rad, role="corne", sides=5):
    for s in (1, -1):
        a.loft("Tete", role, [(s * p[0], p[1], p[2], r, r) for p, r in zip(pts, rad)], sides=sides, c0=0.4, c1=0.7)


def tail_simple(p1, p2, secs1, secs2, role1, role2=None, tuft=None):
    """Queue en deux articulations : secs1 (Queue1) puis secs2 (Queue2), sections (y, z, ra, rb)."""
    def build(a, pal):
        a.pivot("Queue1", (0, secs1[0][0], secs1[0][1]))
        a.pivot("Queue2", (0, secs2[0][0], secs2[0][1]))
        d = (0, secs1[-1][0] - secs1[-2][0], secs1[-1][1] - secs1[-2][1])
        a.loft("Queue1", role1, [(0, y, z, ra, rb) for (y, z, ra, rb) in secs1], sides=6, c0=0.4, c1=None, t1=d)
        a.loft("Queue2", role2 or role1, [(0, y, z, ra, rb) for (y, z, ra, rb) in secs2], sides=6, c0=None, c1=0.7, t0=d)
        if tuft:
            a.ell("Queue2", tuft[0], tuft[1], tuft[2], sub=1)
    return build


# ---------------------------------------------------------------------------------------------- cervides

def _bois_cerf(a, pal):
    dz = -0.09
    ears_world(a, [(0.07, -0.92, 1.68 + dz, 0.032, 0.01), (0.16, -0.90, 1.74 + dz, 0.065, 0.012), (0.26, -0.88, 1.80 + dz, 0.015, 0.008)],
               "corps", "ventre")

    def hb(pts):
        return [(x, y, z + dz) for (x, y, z) in pts]

    poutre = hb([(0.055, -0.99, 1.70), (0.10, -1.05, 1.94), (0.16, -1.11, 2.20), (0.15, -1.03, 2.46), (0.10, -0.96, 2.64)])
    antler(a, poutre, [0.07, 0.06, 0.05, 0.04, 0.022], sides=6)
    antler(a, hb([(0.08, -1.02, 1.80), (0.09, -1.17, 1.93), (0.09, -1.28, 2.07)]), [0.04, 0.03, 0.012], sides=6)  # andouiller de front
    antler(a, hb([(0.16, -1.11, 2.22), (0.21, -1.20, 2.38), (0.22, -1.22, 2.56)]), [0.038, 0.028, 0.012], sides=6)  # trois
    antler(a, hb([(0.15, -1.03, 2.46), (0.23, -0.99, 2.64), (0.26, -0.97, 2.84)]), [0.036, 0.026, 0.011], sides=6)  # cime


def _oreilles_biche(a, pal):
    ears_world(a, [(0.06, -0.81, 1.43, 0.032, 0.009), (0.155, -0.79, 1.48, 0.062, 0.011), (0.26, -0.77, 1.53, 0.014, 0.007)],
               "corps", "ventre")


CERF = dict(
    body=[(0.80, 1.07, 0.15, 0.19), (0.66, 1.12, 0.24, 0.29), (0.38, 1.12, 0.23, 0.30), (0.05, 1.09, 0.2, 0.28),
          (-0.25, 1.10, 0.22, 0.33), (-0.55, 1.10, 0.19, 0.29), (-0.70, 1.12, 0.13, 0.22)],
    cut=(0.42, -0.2), roles=flanc(0.45),
    neck=[(-0.50, 1.18, 0.2, 0.27), (-0.68, 1.31, 0.165, 0.22), (-0.84, 1.45, 0.135, 0.17), (-0.94, 1.53, 0.108, 0.125)],
    neck_roles=flanc(0.6),
    head=(0, -0.94, 1.53), pitch=50,
    skull=[(0, 0, 0.078, 0.092), (0.12, -0.005, 0.088, 0.102), (0.24, -0.025, 0.062, 0.072), (0.34, -0.04, 0.05, 0.056),
           (0.41, -0.046, 0.046, 0.05)],
    head_roles=lambda th, i, n: "ventre" if (i >= n - 1 or math.sin(math.radians(th)) < -0.55) else "corps",
    nose=("sombre", (0.04, 0.03, 0.032)),
    eye=(0.07, -0.1, 0.035), eye_r=0.017, eye_n=(1, -0.3, 0.35),
    jaw_pivot=(0, -0.05, -0.06), jaw=[(0, 0, 0.05, 0.03), (0.22, 0.0, 0.032, 0.022), (0.32, 0.0, 0.027, 0.02)],
    fleg=[(0.13, -0.45, 0.95), (0.12, -0.47, 0.66), (0.105, -0.50, 0.37), (0.105, -0.50, 0.0)],
    frad=[(0.085, 0.11), (0.055, 0.065), (0.035, 0.04), (0.038, 0.045)],
    fleg_roles=("corps", "corps", "accent"), hoof=0.07,
    hleg=[(0.15, 0.58, 1.0), (0.145, 0.40, 0.67), (0.11, 0.64, 0.40), (0.11, 0.60, 0.0)],
    hrad=[(0.12, 0.17), (0.07, 0.085), (0.04, 0.05), (0.036, 0.042)],
    hleg_roles=("corps", "corps", "accent"),
    tail=tail_simple(None, None, [(0.78, 1.09, 0.05, 0.05), (0.84, 1.07, 0.045, 0.045)],
                     [(0.84, 1.07, 0.04, 0.04), (0.88, 1.02, 0.03, 0.03)], "ventre"),
    extras=_bois_cerf,
)


BICHE = dict(
    CERF,
    body=[(0.72, 0.98, 0.13, 0.17), (0.60, 1.02, 0.2, 0.25), (0.34, 1.02, 0.195, 0.26), (0.05, 0.99, 0.17, 0.24),
          (-0.22, 1.0, 0.185, 0.28), (-0.48, 1.0, 0.155, 0.24), (-0.60, 1.02, 0.11, 0.18)],
    cut=(0.38, -0.18),
    neck=[(-0.44, 1.07, 0.15, 0.22), (-0.60, 1.19, 0.12, 0.17), (-0.74, 1.31, 0.1, 0.13), (-0.83, 1.38, 0.08, 0.1)],
    head=(0, -0.83, 1.38),
    skull=[(0, 0, 0.065, 0.078), (0.10, -0.004, 0.072, 0.085), (0.21, -0.022, 0.05, 0.06), (0.30, -0.036, 0.04, 0.046),
           (0.36, -0.04, 0.038, 0.042)],
    nose=("sombre", (0.034, 0.026, 0.028)),
    eye=(0.06, -0.085, 0.03), eye_r=0.015,
    jaw=[(0, 0, 0.042, 0.026), (0.19, 0.0, 0.028, 0.019), (0.28, 0.0, 0.023, 0.017)],
    fleg=[(0.11, -0.40, 0.86), (0.10, -0.42, 0.60), (0.09, -0.44, 0.34), (0.09, -0.44, 0.0)],
    frad=[(0.07, 0.09), (0.045, 0.053), (0.03, 0.034), (0.032, 0.038)],
    hleg=[(0.13, 0.52, 0.9), (0.125, 0.36, 0.6), (0.095, 0.58, 0.36), (0.095, 0.54, 0.0)],
    hrad=[(0.1, 0.14), (0.06, 0.07), (0.034, 0.042), (0.03, 0.036)],
    tail=tail_simple(None, None, [(0.70, 1.0, 0.045, 0.045), (0.75, 0.98, 0.04, 0.04)],
                     [(0.75, 0.98, 0.035, 0.035), (0.79, 0.93, 0.027, 0.027)], "ventre"),
    extras=_oreilles_biche,
)


# ---------------------------------------------------------------------------------------------- suides

def _sanglier_extras(a, pal):
    ears_world(a, [(0.10, -0.72, 0.84, 0.05, 0.011), (0.13, -0.735, 0.94, 0.045, 0.011), (0.14, -0.745, 1.02, 0.008, 0.006)],
               "accent", "corps")
    crete(a, "Colonne", SANGLIER["body"], 0.30, -0.18, "accent", 0.022, 0.05, n=6)
    crete(a, "Poitrine", SANGLIER["body"], -0.18, -0.56, "accent", 0.026, 0.07, n=6)


def _sanglier_tete(a):
    # defenses : montent de la machoire du bas, de chaque cote du groin (repere local de la tete)
    for s in (1, -1):
        a.loft("Tete", "corne", [(s * 0.058, -0.30, -0.055, 0.016, 0.016), (s * 0.078, -0.36, -0.03, 0.013, 0.013),
                                 (s * 0.074, -0.385, 0.02, 0.009, 0.009), (s * 0.062, -0.385, 0.06, 0.004, 0.004)],
               sides=5, c0=0.3, c1=0.6)


SANGLIER = dict(
    body=[(0.66, 0.54, 0.12, 0.17), (0.54, 0.58, 0.19, 0.25), (0.26, 0.64, 0.215, 0.29), (-0.05, 0.72, 0.24, 0.34),
          (-0.30, 0.76, 0.235, 0.36), (-0.50, 0.72, 0.2, 0.31), (-0.60, 0.67, 0.15, 0.24)],
    cut=(0.30, -0.18), roles=flanc(0.5),
    neck=[(-0.46, 0.74, 0.19, 0.3), (-0.60, 0.73, 0.17, 0.25), (-0.70, 0.70, 0.15, 0.21)],
    head=(0, -0.70, 0.70), pitch=26,
    skull=[(0, 0, 0.13, 0.15), (0.14, -0.012, 0.14, 0.15), (0.29, -0.03, 0.1, 0.11), (0.40, -0.045, 0.08, 0.085),
           (0.48, -0.052, 0.078, 0.078)],
    head_roles=lambda th, i, n: "accent" if (i >= n - 1 and True) else ("ventre" if math.sin(math.radians(th)) < -0.6 else "corps"),
    muzzle_cap=0.0,
    nose=("accent", (0.08, 0.028, 0.07)),
    eye=(0.115, -0.1, 0.045), eye_r=0.017, eye_n=(1, -0.2, 0.4),
    jaw_pivot=(0, -0.06, -0.1), jaw=[(0, 0, 0.1, 0.055), (0.22, 0.0, 0.068, 0.04), (0.37, 0.0, 0.056, 0.033)],
    head_extra=_sanglier_tete,
    fleg=[(0.15, -0.36, 0.54), (0.12, -0.38, 0.30), (0.10, -0.40, 0.14), (0.10, -0.40, 0.0)],
    frad=[(0.075, 0.1), (0.05, 0.056), (0.034, 0.036), (0.04, 0.045)],
    fleg_roles=("corps", "accent", "accent"), hoof=0.055,
    hleg=[(0.15, 0.46, 0.5), (0.13, 0.33, 0.32), (0.10, 0.48, 0.16), (0.10, 0.46, 0.0)],
    hrad=[(0.1, 0.13), (0.06, 0.07), (0.038, 0.042), (0.04, 0.045)],
    hleg_roles=("corps", "accent", "accent"),
    tail=tail_simple(None, None, [(0.64, 0.56, 0.025, 0.025), (0.72, 0.5, 0.02, 0.02)],
                     [(0.72, 0.5, 0.018, 0.018), (0.75, 0.36, 0.014, 0.014)], "accent",
                     tuft=("accent", (0, 0.755, 0.34), (0.022, 0.03, 0.05))),
    extras=_sanglier_extras,
)


# ---------------------------------------------------------------------------------------------- canides

def _renard_extras(a, pal):
    for s in (1, -1):
        ear(a, "Tete", s, [(0.045, -0.33, 0.48, 0.04, 0.009), (0.06, -0.32, 0.55, 0.034, 0.008), (0.075, -0.305, 0.63, 0.005, 0.004)],
            "accent")
        ear(a, "Tete", s, [(0.045, -0.343, 0.484, 0.026, 0.007), (0.059, -0.333, 0.55, 0.022, 0.007), (0.073, -0.318, 0.615, 0.004, 0.004)],
            "ventre")


RENARD = dict(
    body=[(0.34, 0.36, 0.06, 0.075), (0.24, 0.385, 0.088, 0.115), (0.06, 0.385, 0.09, 0.115), (-0.12, 0.385, 0.093, 0.125),
          (-0.24, 0.37, 0.074, 0.105), (-0.31, 0.36, 0.05, 0.075)],
    cut=(0.13, -0.07), roles=flanc(0.3),
    neck=[(-0.23, 0.38, 0.068, 0.095), (-0.34, 0.42, 0.055, 0.07)],
    head=(0, -0.34, 0.43), pitch=12,
    skull=[(0, 0, 0.052, 0.062), (0.06, 0, 0.068, 0.07), (0.12, -0.01, 0.04, 0.044), (0.19, -0.02, 0.022, 0.026)],
    head_roles=lambda th, i, n: "ventre" if math.sin(math.radians(th)) < -0.05 or (i >= n - 1) else "corps",
    muzzle_cap=0.2,
    nose=("sombre", (0.015, 0.014, 0.012)),
    eye=(0.05, -0.065, 0.025), eye_r=0.012, eye_n=(1, -0.1, 0.35),
    jaw_pivot=(0, -0.04, -0.035), jaw=[(0, 0, 0.03, 0.017), (0.12, 0.003, 0.016, 0.011)],
    fleg=[(0.058, -0.17, 0.31), (0.06, -0.18, 0.18), (0.055, -0.19, 0.09), (0.055, -0.21, 0.0)],
    frad=[(0.04, 0.05), (0.027, 0.03), (0.018, 0.02), (0.021, 0.03)],
    fleg_roles=("corps", "accent", "accent"),
    hleg=[(0.07, 0.19, 0.33), (0.07, 0.12, 0.2), (0.055, 0.26, 0.1), (0.055, 0.23, 0.0)],
    hrad=[(0.05, 0.075), (0.032, 0.04), (0.02, 0.022), (0.022, 0.03)],
    hleg_roles=("corps", "accent", "accent"),
    tail=tail_simple(None, None, [(0.31, 0.37, 0.035, 0.04), (0.42, 0.355, 0.075, 0.08), (0.52, 0.33, 0.085, 0.09)],
                     [(0.52, 0.33, 0.085, 0.09), (0.64, 0.29, 0.07, 0.075), (0.74, 0.24, 0.04, 0.04)], "corps",
                     role2=lambda th, i, n: "ventre" if i / n >= 0.55 else "corps"),
    extras=_renard_extras,
)


# ---------------------------------------------------------------------------------------------- ovins, bovins

def _toison(a, body, ys, art_of, role="corps", r=0.1):
    """Laine : boules a facettes a demi enfoncees dans le tronc (dos, flancs, poitrail), qui cassent le contour."""
    from faune_kit import interp
    sc = sorted(body, key=lambda s: -s[0])
    for k, y in enumerate(ys):
        _, z, rx, rz = interp(sc, 0, y)
        art = art_of(y)
        rr = r * (1.0 + 0.12 * ((k % 3) - 1))
        a.ell(art, role, (0, y, z + rz * 0.72), (rx * 0.95, rr * 1.35, rr * 0.8), sub=1)
        for s in (1, -1):
            a.ell(art, role, (s * rx * 0.74, y + 0.03 * (-1) ** k, z + rz * 0.2), (rr * 0.8, rr * 1.3, rr * 1.05), sub=1)


def _mouton_extras(a, pal):
    ears_world(a, [(0.07, -0.485, 0.83, 0.033, 0.008), (0.14, -0.5, 0.82, 0.036, 0.009), (0.21, -0.515, 0.8, 0.008, 0.005)],
               "accent", "ventre")
    # cornes enroulees : spirale dans le plan avant-arriere, qui s'ecarte de la tete, une de chaque cote
    import math
    spir = []
    for k in range(10):
        t = k / 9
        ang = math.radians(25 + 340 * t)
        rad_ = 0.115 - 0.055 * t
        spir.append((0.05 + 0.115 * math.sin(math.pi * t * 0.9), -0.60 + rad_ * math.cos(ang), 0.835 + rad_ * math.sin(ang)))
    spir[0] = (0.055, -0.50, 0.89)
    antler(a, spir, [0.04 - 0.028 * (k / 9) ** 0.8 for k in range(10)], role="corne", sides=6)
    _toison(a, MOUTON["body"], (0.36, 0.14, -0.08, -0.26), lambda y: "Bassin" if y > 0.22 else ("Colonne" if y > -0.12 else "Poitrine"))
    a.ell("Cou", "corps", (0, -0.36, 0.74), (0.12, 0.13, 0.15), sub=1)


MOUTON = dict(
    body=[(0.44, 0.66, 0.12, 0.15), (0.34, 0.70, 0.19, 0.25), (0.10, 0.72, 0.215, 0.28), (-0.15, 0.72, 0.215, 0.28),
          (-0.33, 0.70, 0.19, 0.25), (-0.43, 0.66, 0.12, 0.16)],
    cut=(0.22, -0.12), roles=flanc(0.7), sides=8,
    neck=[(-0.30, 0.70, 0.13, 0.17), (-0.46, 0.78, 0.095, 0.12)],
    head=(0, -0.46, 0.80), pitch=32,
    skull=[(0, 0, 0.065, 0.08), (0.07, -0.005, 0.072, 0.088), (0.15, -0.03, 0.052, 0.062), (0.22, -0.05, 0.04, 0.044)],
    head_roles=lambda th, i, n: "accent",
    nose=("sombre", (0.026, 0.02, 0.022)),
    eye=(0.056, -0.075, 0.03), eye_r=0.014, eye_n=(1, -0.3, 0.3),
    jaw_pivot=(0, -0.04, -0.05), jaw=[(0, 0, 0.04, 0.025), (0.17, 0.0, 0.026, 0.018)], jaw_role="accent",
    fleg=[(0.10, -0.28, 0.52), (0.09, -0.29, 0.34), (0.07, -0.30, 0.18), (0.07, -0.30, 0.0)],
    frad=[(0.055, 0.065), (0.036, 0.04), (0.025, 0.028), (0.03, 0.035)],
    fleg_roles=("corps", "accent", "accent"), hoof=0.05,
    hleg=[(0.10, 0.30, 0.55), (0.10, 0.24, 0.36), (0.075, 0.34, 0.2), (0.075, 0.32, 0.0)],
    hrad=[(0.075, 0.1), (0.045, 0.05), (0.028, 0.03), (0.03, 0.034)],
    hleg_roles=("corps", "accent", "accent"),
    tail=tail_simple(None, None, [(0.42, 0.66, 0.035, 0.04), (0.48, 0.62, 0.03, 0.035)],
                     [(0.48, 0.62, 0.028, 0.03), (0.52, 0.56, 0.02, 0.02)], "corps"),
    extras=_mouton_extras,
)


def _aurochs_extras(a, pal):
    ears_world(a, [(0.2, -1.08, 1.45, 0.045, 0.011), (0.34, -1.09, 1.45, 0.055, 0.013), (0.46, -1.1, 1.44, 0.013, 0.007)],
               "corps", "ventre")
    lyre = [(0.14, -1.13, 1.47), (0.32, -1.11, 1.50), (0.50, -1.16, 1.58), (0.56, -1.30, 1.75), (0.48, -1.44, 1.93)]
    for s in (1, -1):
        a.loft("Tete", "corne", [(s * x, y, z, r, r) for (x, y, z), r in zip(lyre[:4], [0.075, 0.066, 0.052, 0.036])],
               sides=7, c0=0.4, c1=None)
        a.loft("Tete", "sombre", [(s * x, y, z, r, r) for (x, y, z), r in zip(lyre[3:], [0.036, 0.024, 0.006])],
               sides=7, c0=None, c1=0.5)
    crete(a, "Poitrine", AUROCHS["body"], -0.25, -0.75, "corps", 0.05, 0.08)


AUROCHS = dict(
    body=[(1.02, 1.26, 0.19, 0.25), (0.86, 1.34, 0.28, 0.38), (0.46, 1.36, 0.31, 0.43), (0.0, 1.40, 0.32, 0.47),
          (-0.40, 1.52, 0.35, 0.55), (-0.75, 1.50, 0.3, 0.5), (-0.95, 1.40, 0.22, 0.38)],
    cut=(0.5, -0.25), roles=flanc(0.5, dessus=0.9), sides=10,
    neck=[(-0.72, 1.50, 0.3, 0.46), (-0.95, 1.44, 0.25, 0.37), (-1.10, 1.38, 0.21, 0.3)],
    head=(0, -1.10, 1.38), pitch=52,
    skull=[(0, 0, 0.15, 0.17), (0.17, -0.01, 0.16, 0.18), (0.32, -0.04, 0.118, 0.13), (0.42, -0.07, 0.108, 0.108)],
    head_roles=lambda th, i, n: "ventre" if (i >= n - 1) else "corps",
    muzzle_cap=0.0,
    nose=("accent", (0.11, 0.035, 0.1)),
    eye=(0.14, -0.14, 0.06), eye_r=0.022, eye_n=(1, -0.3, 0.4),
    jaw_pivot=(0, -0.06, -0.12), jaw=[(0, 0, 0.11, 0.07), (0.22, 0.0, 0.09, 0.05), (0.36, 0.0, 0.08, 0.045)],
    fleg=[(0.20, -0.55, 1.12), (0.19, -0.58, 0.70), (0.16, -0.60, 0.34), (0.16, -0.60, 0.0)],
    frad=[(0.12, 0.15), (0.08, 0.09), (0.055, 0.06), (0.06, 0.07)],
    fleg_roles=("corps", "corps", "ventre"), hoof=0.09,
    hleg=[(0.22, 0.78, 1.18), (0.2, 0.62, 0.74), (0.15, 0.85, 0.45), (0.15, 0.82, 0.0)],
    hrad=[(0.15, 0.2), (0.09, 0.11), (0.06, 0.065), (0.06, 0.065)],
    hleg_roles=("corps", "corps", "ventre"),
    tail=tail_simple(None, None, [(1.0, 1.30, 0.04, 0.045), (1.07, 1.1, 0.035, 0.04)],
                     [(1.07, 1.1, 0.03, 0.035), (1.1, 0.72, 0.022, 0.025)], "corps",
                     tuft=("accent", (0, 1.11, 0.62), (0.05, 0.06, 0.13))),
    extras=_aurochs_extras,
)


# ---------------------------------------------------------------------------------------------- ecureuil

def _ecureuil_extras(a, pal):
    for s in (1, -1):
        ear(a, "Tete", s, [(0.03, -0.13, 0.195, 0.018, 0.007), (0.037, -0.123, 0.235, 0.015, 0.006), (0.04, -0.118, 0.255, 0.004, 0.003)],
            "corps")
        ear(a, "Tete", s, [(0.037, -0.123, 0.235, 0.008, 0.007), (0.04, -0.118, 0.265, 0.006, 0.006), (0.04, -0.116, 0.285, 0.002, 0.002)],
            "accent")


ECUREUIL = dict(
    body=[(0.10, 0.10, 0.04, 0.045), (0.07, 0.13, 0.06, 0.07), (0.0, 0.14, 0.062, 0.072), (-0.07, 0.14, 0.055, 0.065),
          (-0.12, 0.13, 0.04, 0.05)],
    cut=(0.045, -0.04), roles=flanc(0.3),
    neck=[(-0.10, 0.14, 0.045, 0.055), (-0.14, 0.17, 0.04, 0.045)],
    head=(0, -0.14, 0.17), pitch=22,
    skull=[(0, 0, 0.036, 0.04), (0.03, 0, 0.043, 0.045), (0.06, -0.006, 0.034, 0.034), (0.085, -0.016, 0.02, 0.02)],
    head_roles=lambda th, i, n: "ventre" if (i >= n - 1 or math.sin(math.radians(th)) < -0.5) else "corps",
    nose=("sombre", (0.009, 0.009, 0.008)),
    eye=(0.034, -0.045, 0.02), eye_r=0.012, eye_n=(1, -0.2, 0.4),
    jaw_pivot=(0, -0.025, -0.025), jaw=[(0, 0, 0.02, 0.012), (0.06, 0.003, 0.011, 0.008)],
    fleg=[(0.045, -0.08, 0.11), (0.05, -0.09, 0.065), (0.05, -0.10, 0.03), (0.05, -0.115, 0.0)],
    frad=[(0.026, 0.03), (0.018, 0.02), (0.012, 0.012), (0.014, 0.02)],
    fleg_roles=("corps", "corps", "ventre"),
    hleg=[(0.06, 0.06, 0.11), (0.07, 0.02, 0.07), (0.05, 0.09, 0.025), (0.05, 0.03, 0.0)],
    hrad=[(0.04, 0.055), (0.025, 0.03), (0.014, 0.014), (0.015, 0.014)],
    hleg_roles=("corps", "corps", "ventre"),
    tail=tail_simple(None, None, [(0.10, 0.11, 0.028, 0.03), (0.16, 0.17, 0.05, 0.055), (0.19, 0.26, 0.065, 0.07)],
                     [(0.19, 0.26, 0.065, 0.07), (0.17, 0.35, 0.075, 0.075), (0.11, 0.41, 0.07, 0.07), (0.04, 0.41, 0.04, 0.04)],
                     "corps", role2=lambda th, i, n: "accent" if i / n >= 0.7 else "corps"),
    extras=_ecureuil_extras,
)


# ====================================================================================== oiseaux (squelette Volant)

def oiseau(spec, pal, p):
    """Corps (tronc + queue), Tete (cou + tete + bec), ailes en deux pieces, serres.

    Le tronc suit `p["body"]` (y, z, rx, rz) de la queue vers la poitrine ; `p["queue"]` ajoute des plumes plates.
    """
    from faune_kit import interp  # noqa: F401
    a = Animal(spec["id"], "Volant", pal)
    cy, cz = p["corps"]
    a.pivot("Corps", (0, cy, cz))
    a.loft("Corps", p["roles"], [(0, y, z, rx, rz) for (y, z, rx, rz) in p["body"]], sides=10, c0=p.get("rear", 0.6), c1=0.6)
    for qsecs, qrole in p.get("queue", []):
        a.loft("Corps", qrole, [(0, y, z, ra, rb) for (y, z, ra, rb) in qsecs], sides=4, c0=0.3, c1=0.8)
    for qsecs, qrole in p.get("queue_x", []):
        a.loft("Corps", qrole, [(x, y, z, ra, rb) for (x, y, z, ra, rb) in qsecs], sides=4, c0=0.3, c1=0.8)
    # cou et tete
    n0, n1 = p["neck"][0], p["neck"][1]
    a.pivot("Tete", (0, n0[0], n0[1]))
    # le cou commence a l'interieur de la poitrine (section reculee) et une boule du Corps recouvre la jonction
    # quand le cou bouge : on ne voit jamais l'interieur
    ancre = (0, n0[0] + (n0[0] - n1[0]) * 0.7, n0[1] + (n0[1] - n1[1]) * 0.7, n0[2] * 1.05, n0[3] * 1.05)
    a.loft("Tete", p["neck_roles"], [ancre] + [(0, y, z, rx, rz) for (y, z, rx, rz) in p["neck"]], sides=9, c0=0.6, c1=None)
    a.ell("Corps", "corps", (0, n0[0] + (n0[0] - n1[0]) * 0.25, n0[1] - 0.01), (n0[2] * 1.08, (abs(n0[0] - n1[0]) + n0[2]) * 0.8, n0[3] * 1.08), sub=1)
    hb = p["head"]
    with a.local(move(*hb) @ rot_x(p["pitch"])):
        a.loft("Tete", p["head_roles"], [(0, -d, z, rx, rz) for (d, z, rx, rz) in p["skull"]], sides=10, c0=0.5, c1=0.3)
        a.loft("Tete", "corne", [(0, -d, z, rx, rz) for (d, z, rx, rz) in p["bec"]], sides=6, c0=0.2, c1=p.get("bec_cap", 0.5))
        eyes(a, "Tete", p["eye"], p["eye_r"], (1, -0.3, 0.3))
        for (role, c, r) in p.get("head_extra", []):
            for s in (1, -1):
                a.ell("Tete", role, (s * c[0], c[1], c[2]), r, sub=0)
        if p.get("head_fn"):
            p["head_fn"](a)
    for s in (1, -1):
        g = "G" if s > 0 else "D"
        a.pivot("Aile" + g, (s * p["aile"][0][0], p["aile"][0][1], p["aile"][0][2]))
        a.pivot("BoutAile" + g, (s * p["bout"][0][0], p["bout"][0][1], p["bout"][0][2]))
        d = (s * (p["aile"][-1][0] - p["aile"][-2][0]), p["aile"][-1][1] - p["aile"][-2][1], p["aile"][-1][2] - p["aile"][-2][2])
        a.loft("Aile" + g, p["aile_roles"], [(s * x, y, z, ra, rb) for (x, y, z, ra, rb) in p["aile"]], sides=4, c0=0.5, c1=None, t1=d)
        a.loft("BoutAile" + g, p["bout_roles"], [(s * x, y, z, ra, rb) for (x, y, z, ra, rb) in p["bout"]], sides=4, c0=None, c1=0.8, t0=d)
        for blade in p.get("plumes", []):
            a.loft("BoutAile" + g, blade[1], [(s * x, y, z, ra, rb) for (x, y, z, ra, rb) in blade[0]], sides=4, c0=0.3, c1=0.9)
        sec = p["serre"]
        a.pivot("Serre" + g, (s * sec[0][0], sec[0][1], sec[0][2]))
        a.loft("Serre" + g, "pied", [(s * x, y, z, ra, rb) for (x, y, z, ra, rb) in sec], sides=6, c0=None, c1=0.4)
        for (c, r) in p["pied"]:
            a.ell("Serre" + g, "pied", (s * c[0], c[1], c[2]), r, sub=1)
    return a


CANARD = dict(
    corps=(0.0, 0.16),
    body=[(0.27, 0.215, 0.02, 0.026), (0.19, 0.17, 0.07, 0.075), (0.05, 0.15, 0.098, 0.095), (-0.07, 0.155, 0.092, 0.095),
          (-0.15, 0.175, 0.068, 0.08)],
    roles=flanc(0.15),
    neck=[(-0.13, 0.19, 0.052, 0.06), (-0.17, 0.25, 0.038, 0.042), (-0.195, 0.31, 0.032, 0.036)],
    neck_roles=lambda th, i, n: "ventre" if i == 0 else "accent",
    head=(0, -0.195, 0.315), pitch=8,
    skull=[(0, 0, 0.032, 0.034), (0.035, 0.0, 0.037, 0.037), (0.065, -0.004, 0.027, 0.027)],
    head_roles=lambda th, i, n: "accent",
    bec=[(0.06, -0.008, 0.02, 0.0095), (0.095, -0.012, 0.022, 0.0075), (0.128, -0.016, 0.018, 0.0062)],
    eye=(0.03, -0.034, 0.014), eye_r=0.009,
    aile=[(0.09, -0.07, 0.19, 0.012, 0.045), (0.097, 0.04, 0.175, 0.012, 0.05)],
    aile_roles="corps",
    bout=[(0.097, 0.04, 0.175, 0.012, 0.05), (0.088, 0.17, 0.185, 0.01, 0.04), (0.06, 0.30, 0.22, 0.004, 0.01)],
    bout_roles=lambda th, i, n: "sombre" if i / n >= 0.65 else "corps",
    serre=[(0.045, 0.01, 0.10, 0.013, 0.013), (0.047, 0.0, 0.045, 0.009, 0.009), (0.047, -0.01, 0.01, 0.01, 0.01)],
    pied=[((0.047, -0.035, 0.006), (0.026, 0.05, 0.007))],
    plumes=[([(0.092, 0.10, 0.165, 0.011, 0.03), (0.082, 0.22, 0.17, 0.009, 0.026), (0.06, 0.33, 0.19, 0.004, 0.008)], "ventre"),
            ([(0.09, 0.09, 0.15, 0.011, 0.03), (0.075, 0.2, 0.155, 0.009, 0.024), (0.05, 0.30, 0.17, 0.004, 0.008)], "accent")],
)

FAISAN = dict(
    corps=(0.0, 0.27),
    body=[(0.20, 0.285, 0.05, 0.06), (0.12, 0.275, 0.1, 0.115), (0.0, 0.27, 0.115, 0.13), (-0.10, 0.29, 0.1, 0.115),
          (-0.17, 0.33, 0.07, 0.085)],
    roles=flanc(0.1),
    queue=[([(0.14, 0.285, 0.04, 0.014), (0.26, 0.27, 0.05, 0.013), (0.38, 0.245, 0.05, 0.012), (0.50, 0.215, 0.04, 0.011),
             (0.62, 0.18, 0.025, 0.01), (0.70, 0.15, 0.008, 0.006)], lambda th, i, n: "sombre" if i in (1, 3) else "queue")],
    neck=[(-0.14, 0.34, 0.055, 0.065), (-0.185, 0.42, 0.034, 0.038), (-0.205, 0.48, 0.027, 0.03)],
    neck_roles=lambda th, i, n: "ventre" if i == 1 else "accent",
    head=(0, -0.205, 0.48), pitch=10,
    skull=[(0, 0, 0.025, 0.028), (0.03, 0, 0.029, 0.029), (0.058, -0.004, 0.018, 0.018)],
    head_roles=lambda th, i, n: "accent",
    bec=[(0.052, -0.008, 0.012, 0.011), (0.072, -0.012, 0.009, 0.008), (0.09, -0.018, 0.003, 0.003)],
    eye=(0.025, -0.03, 0.012), eye_r=0.008,
    head_extra=[("rouge", (0.021, -0.034, 0.002), (0.013, 0.024, 0.018))],
    aile=[(0.098, -0.07, 0.30, 0.014, 0.055), (0.104, 0.05, 0.285, 0.014, 0.06)],
    aile_roles=lambda th, i, n: "corps",
    bout=[(0.104, 0.05, 0.285, 0.014, 0.06), (0.094, 0.17, 0.265, 0.011, 0.046), (0.07, 0.27, 0.245, 0.004, 0.012)],
    bout_roles=lambda th, i, n: "queue",
    plumes=[([(0.10, 0.08, 0.25, 0.012, 0.03), (0.09, 0.19, 0.235, 0.01, 0.026), (0.065, 0.29, 0.225, 0.004, 0.008)], "sombre")],
    serre=[(0.045, 0.01, 0.20, 0.016, 0.016), (0.046, 0.025, 0.1, 0.01, 0.01), (0.046, 0.0, 0.01, 0.01, 0.01)],
    pied=[((0.046, -0.045, 0.006), (0.013, 0.055, 0.007))],
)

MOUETTE = dict(
    corps=(0.0, 0.0),
    body=[(0.21, 0.0, 0.012, 0.014), (0.15, 0.0, 0.045, 0.05), (0.05, 0.006, 0.062, 0.066), (-0.05, 0.012, 0.056, 0.06),
          (-0.13, 0.022, 0.04, 0.045)],
    roles=lambda th, i, n: "ventre" if math.sin(math.radians(th)) < -0.2 else "corps",
    queue=[([(0.13, 0.0, 0.045, 0.006), (0.22, 0.0, 0.055, 0.005), (0.27, 0.0, 0.04, 0.004)], "corps")],
    neck=[(-0.10, 0.03, 0.045, 0.05), (-0.13, 0.04, 0.038, 0.04)],
    neck_roles=lambda th, i, n: "corps",
    head=(0, -0.13, 0.04), pitch=14,
    skull=[(0, 0, 0.033, 0.036), (0.035, 0, 0.037, 0.037), (0.07, -0.004, 0.024, 0.024)],
    head_roles=lambda th, i, n: "corps",
    bec=[(0.066, -0.008, 0.015, 0.014), (0.1, -0.012, 0.012, 0.011), (0.128, -0.014, 0.006, 0.007)],
    eye=(0.03, -0.038, 0.016), eye_r=0.009,
    aile=[(0.05, -0.02, 0.02, 0.075, 0.014), (0.22, 0.0, 0.05, 0.068, 0.011)],
    aile_roles=lambda th, i, n: "accent" if math.sin(math.radians(th)) > 0 else "corps",
    bout=[(0.22, 0.0, 0.05, 0.068, 0.011), (0.38, 0.06, 0.045, 0.048, 0.009), (0.53, 0.15, 0.015, 0.012, 0.004)],
    bout_roles=lambda th, i, n: "sombre" if (i / n >= 0.7) else ("accent" if math.sin(math.radians(th)) > 0 else "corps"),
    serre=[(0.025, 0.08, -0.02, 0.008, 0.008), (0.028, 0.14, -0.05, 0.006, 0.006), (0.03, 0.16, -0.07, 0.006, 0.006)],
    pied=[((0.03, 0.16, -0.072), (0.012, 0.014, 0.005))],
    plumes=[([(0.40, 0.05, 0.04, 0.022, 0.006), (0.50, 0.14, 0.02, 0.016, 0.005), (0.56, 0.2, 0.0, 0.004, 0.003)], "sombre"),
            ([(0.36, 0.02, 0.045, 0.03, 0.006), (0.47, 0.1, 0.03, 0.022, 0.005), (0.55, 0.17, 0.01, 0.006, 0.003)], "accent")],
)
