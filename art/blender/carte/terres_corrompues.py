import os, sys, math, random
import bpy
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.dirname(HERE))
import fantastique as F
from fantastique import V, dirv, cr, noise_off, rock, blob, sweep, crystal, cluster, cover, spores, tuft, block, hull, lathe, loft, stone_slab, rune, ribbon, leaf, octa, TAU
ART = os.path.dirname(os.path.dirname(HERE))
F.OUT = os.path.join(ART, "export", "carte", "terres_corrompues")
F.PREVIEW = os.path.join(ART, "preview", "carte", "terres_corrompues.png")
F.MODELS.clear()
F.COL.clear()
F.COL.update({ "Trunk": (52,38,52), "Foliage_A": (80,40,90), "Foliage_B": (112,60,132), "Accent": (176,40,76), "Glow": (205,85,255), "Rock": (68,60,74), "RockB": (40,34,48), "Moss": (92,52,112) })   # pièces autorisées : Trunk, Foliage_A, Foliage_B, Accent, Glow, Rock, RockB, Moss (maximum 6 pièces différentes utilisées par modèle)


# ----------------------------------------------------------------------------------------------
# Arbres morts tordus
# ----------------------------------------------------------------------------------------------
def _arbre_tordu(P, rng, H, nbr):
    n = 14
    pts = cr([V(0, 0, 0), V(1.2, 0.5, H * 0.35), V(-0.9, 0.9, H * 0.7), V(0.4, -0.3, H)], n)
    rad = [1.3 * (1 - 0.78 * i / (n - 1)) + 0.12 for i in range(n)]
    sweep(P["Trunk"], pts, rad, 6, lambda i, a, r: r * (1 + 0.12 * math.sin(3 * a + i * 0.6)), tip=True)
    for k in range(nbr):
        i = min(n - 3, 4 + int(k * 2.2))
        base = pts[i]
        a = k * 2.1 + rng.uniform(0, 0.6)
        d = dirv(a, 0.5)
        bp = cr([base, base + d * H * 0.12, base + d * H * 0.22 + V(0, 0, H * 0.04), base + d * H * 0.28 + V(0, 0, H * 0.1)], 6)
        brad = [0.45 * (1 - 0.7 * j / 5) + 0.06 for j in range(6)]
        sweep(P["Trunk"], bp, brad, 4, tip=True)
        blob(P["Accent"], rng, bp[-1], (0.32, 0.32, 0.45), 1, 0.1)
    blob(P["Accent"], rng, pts[-1], (0.3, 0.3, 0.5), 1, 0.1)
    rock(P["RockB"], rng, V(0, 0, 0), (1.6, 1.6, 0.8), 1, 0.3, 3, 0.7, -0.3)


def m_arbre_tordu_a(P, rng, q):
    _arbre_tordu(P, rng, 18, 3)


def m_arbre_tordu_b(P, rng, q):
    _arbre_tordu(P, rng, 24, 4)


def m_arbre_tordu_c(P, rng, q):
    _arbre_tordu(P, rng, 30, 5)


# ----------------------------------------------------------------------------------------------
# Piques corrompues
# ----------------------------------------------------------------------------------------------
def _pic(P, rng, H):
    o = noise_off(rng)
    rb = H * 0.13
    pts = []
    for k in range(7):
        a = k / 7 * TAU + rng.uniform(-0.2, 0.2)
        pts.append(V(math.cos(a) * rb, math.sin(a) * rb, rng.uniform(-0.5, 0.8)))
    for k in range(6):
        a = k / 6 * TAU + rng.uniform(-0.2, 0.2)
        r = rb * rng.uniform(0.35, 0.55)
        pts.append(V(math.cos(a) * r, math.sin(a) * r, H * rng.uniform(0.5, 0.6)))
    pts.append(V(rng.uniform(-0.4, 0.4), rng.uniform(-0.4, 0.4), H))
    hull(P["RockB"], pts)
    rock(P["Rock"], rng, V(0, 0, 0), (rb * 1.5, rb * 1.5, rb * 0.5), 2, 0.3, 4, 0.7, -0.3)
    for k in range(4):
        a = k * TAU / 4 + rng.uniform(0, 0.5)
        vein = cr([V(math.cos(a) * rb * 0.95, math.sin(a) * rb * 0.95, 1.0),
                   V(math.cos(a + 0.2) * rb * 0.6, math.sin(a + 0.2) * rb * 0.6, H * 0.45),
                   V(math.cos(a - 0.1) * rb * 0.4, math.sin(a - 0.1) * rb * 0.4, H * 0.8)], 8)
        sweep(P["Glow"], vein, [0.22] * 8, 3, tip=False)
    cover(P["RockB"], P["Moss"], rng, o, 0.5, 0.2)
    cover(P["Rock"], P["Moss"], rng, o, 0.5, 0.2)


def m_pic_corrompu_a(P, rng, q):
    _pic(P, rng, 25)


def m_pic_corrompu_b(P, rng, q):
    _pic(P, rng, 40)


# ----------------------------------------------------------------------------------------------
# Amas de cristaux corrompus
# ----------------------------------------------------------------------------------------------
def m_cristal_corrompu_amas(P, rng, q):
    o = noise_off(rng)
    rock(P["Rock"], rng, V(0, 0, -0.2), (4.5, 4.5, 1.2), 2, 0.25, 4, 0.7, -0.3)
    cluster(P["Glow"], rng, V(0, 0, 0.2), 6, (8, 18), (1.2, 2.2), 2.5, up=1.0, sides=6, tilt=0.5)
    for k in range(5):
        a = k / 5 * TAU + rng.uniform(-0.3, 0.3)
        tuft(P["Moss"], rng, V(math.cos(a) * 4.0, math.sin(a) * 4.0, 0.0), 4, 1.2)
    cover(P["Rock"], P["Moss"], rng, o, 0.55, 0.2)


# ----------------------------------------------------------------------------------------------
# Faille corrompue
# ----------------------------------------------------------------------------------------------
def m_faille_corrompue(P, rng, q):
    o = noise_off(rng)
    pts = [V(-15 + 5 * k, 0, 0.05) for k in range(7)]
    sweep(P["Glow"], pts, [0.6] * 7, 4, tip=False)
    for side in (-1, 1):
        for k in range(7):
            x = -14 + k * 4.7 + rng.uniform(-0.8, 0.8)
            y = side * (2.4 + rng.uniform(0, 1.0))
            stone_slab(P["Rock"], rng, V(x, y, 0), rng.uniform(2.5, 3.5), rng.uniform(2.0, 3.0), rng.uniform(1.2, 2.2),
                       (rng.uniform(-0.15, 0.15), rng.uniform(-0.15, 0.15)), rng.uniform(0, TAU), 0.15)
            rock(P["RockB"], rng, V(x + rng.uniform(-1, 1), y * 1.08, 0), (rng.uniform(0.8, 1.2), rng.uniform(0.8, 1.2), 0.6), 1, 0.3, 3, 0.7, -0.3)
            tuft(P["Moss"], rng, V(x, y + side * 0.2, 0), 3, 1.0)
    cover(P["Rock"], P["Moss"], rng, o, 0.55, 0.15)


# ----------------------------------------------------------------------------------------------
# Autel corrompu
# ----------------------------------------------------------------------------------------------
def m_autel_corrompu(P, rng, q):
    block(P["Rock"], rng, V(0, 0, 3.5), (7.0, 7.0, 3.5), bev=0.6)
    for k in range(4):
        x = -4.5 + 3.0 * k
        sweep(P["Accent"], [V(x, -5.0, 6.5), V(x * 0.95, -5.0, 9.5), V(x * 0.8, -5.0, 12.5)], [0.7, 0.45, 0.05], 5, tip=True)
    for k in range(3):
        x = -3.0 + 3.0 * k
        rune(P["Glow"], rng, V(x, -7.06, 3.5), V(1, 0, 0), V(0, 0, 1), 2.0, 4)
    for sx in (-1, 1):
        for sy in (-1, 1):
            rock(P["RockB"], rng, V(sx * 7.6, sy * 7.6, 0.0), (1.4, 1.4, 0.9), 1, 0.3, 3, 0.7, -0.3)


# ----------------------------------------------------------------------------------------------
# Epines geantes
# ----------------------------------------------------------------------------------------------
def m_epines_geantes(P, rng, q):
    for k in range(9):
        a = k / 9 * TAU + rng.uniform(-0.2, 0.2)
        r = rng.uniform(2.0, 8.0)
        L = rng.uniform(6.0, 16.0)
        base = V(math.cos(a) * r, math.sin(a) * r, 0.0)
        out = dirv(a, 0.0)
        mid = base + V(0, 0, L * 0.5) + out * (L * 0.12)
        top = base + V(0, 0, L) + out * (L * 0.42)
        pts = cr([base, mid, top], 8)
        rad = [1.0 * (1 - 0.85 * i / 7) + 0.08 for i in range(8)]
        sweep(P["Accent"], pts, rad, 5, tip=True)
        blob(P["Glow"], rng, top, (0.25, 0.25, 0.3), 1, 0.1)
        rock(P["Rock"], rng, base, (1.0, 1.0, 0.5), 1, 0.3, 3, 0.7, -0.3)
        tuft(P["Moss"], rng, base + out * 0.5, 3, 0.9)


# ----------------------------------------------------------------------------------------------
# Cotes geantes
# ----------------------------------------------------------------------------------------------
def m_cotes_geantes(P, rng, q):
    for k in range(5):
        y0 = -10.0 + 5.0 * k + rng.uniform(-0.5, 0.5)
        x0 = rng.uniform(-3, 3)
        pts = []
        for j in range(11):
            u = j / 10
            s = math.sin(math.pi * u)
            pts.append(V(x0 - 10 * math.cos(math.pi * u), y0, 12 * s - 0.8 * (1 - s)))
        rad = [0.2 + 0.8 * math.sin(math.pi * (j / 10)) for j in range(11)]
        sweep(P["Accent"], pts, rad, 6, tip=False)
        for sx in (-1, 1):
            p0 = V(x0 + sx * 10, y0, 0.0)
            rock(P["Rock"], rng, p0, (1.5, 1.5, 0.7), 1, 0.3, 3, 0.7, -0.3)
            tuft(P["Moss"], rng, p0, 3, 0.9)


# ----------------------------------------------------------------------------------------------
# Racines noires
# ----------------------------------------------------------------------------------------------
def m_racines_noires(P, rng, q):
    o = noise_off(rng)
    rock(P["Rock"], rng, V(0, 0, -0.2), (3.0, 3.0, 1.2), 2, 0.3, 4, 0.7, -0.3)
    for k in range(6):
        a = k / 6 * TAU + rng.uniform(-0.25, 0.25)
        pts = cr([V(0, 0, 0.4), dirv(a) * 7 + V(0, 0, 0.25), dirv(a + 0.35) * 13 + V(0, 0, 0.15), dirv(a + 0.2) * 20 + V(0, 0, 0.0)], 10)
        rad = [0.9 * (1 - 0.75 * i / 9) + 0.05 for i in range(10)]
        sweep(P["Trunk"], pts, rad, 5, tip=True)
        blob(P["Trunk"], rng, pts[4], (0.6, 0.6, 0.5), 1, 0.1)
        tuft(P["Moss"], rng, dirv(a) * 9, 3, 0.8)


# ----------------------------------------------------------------------------------------------
# Monolithe runique
# ----------------------------------------------------------------------------------------------
def _face_d(d, z, h):
    """Demi-profondeur approximative de stone_slab a la hauteur z."""
    t = z / h
    f = 1.04 if t <= 0.35 else 1.04 - (t - 0.35) / 0.43 * 0.26
    return d * f


def m_monolithe_runique(P, rng, q):
    o = noise_off(rng)
    w, d, h = 2.0, 1.25, 28.0
    stone_slab(P["Rock"], rng, V(0, 0, 0), w, d, h, (0.02, -0.015), 0.0, 0.2)
    for z in (5.0, 9.5, 14.0, 18.5, 23.0):
        rune(P["Glow"], rng, V(0, -(_face_d(d, z, h) + 0.06), z), V(1, 0, 0), V(0, 0, 1), 0.9, 4)
    for sx in (-1, 1):
        rock(P["RockB"], rng, V(sx * 2.6, 0, 0), (1.4, 1.4, 0.9), 1, 0.3, 3, 0.7, -0.3)
    cover(P["Rock"], P["Moss"], rng, o, 0.5, 0.15)


# ----------------------------------------------------------------------------------------------
# Brasier corrompu
# ----------------------------------------------------------------------------------------------
def m_brasier_corrompu(P, rng, q):
    o = noise_off(rng)
    blob(P["Glow"], rng, V(0, 0, 3.0), (1.5, 1.5, 1.5), 2, 0.2)
    for k in range(4):
        a = k / 4 * TAU + rng.uniform(-0.15, 0.15)
        c = dirv(a) * 4.6
        inx, iny = -math.cos(a), -math.sin(a)
        pts = [V(c.x + math.cos(t) * 1.5, c.y + math.sin(t) * 1.5, 0.0) for t in [j / 5 * TAU for j in range(5)]]
        pts += [V(c.x + inx * 0.4 + math.cos(t) * 0.9, c.y + iny * 0.4 + math.sin(t) * 0.9, 2.5) for t in [j / 4 * TAU for j in range(4)]]
        pts.append(V(c.x + inx * 0.8, c.y + iny * 0.8, 5.0))
        hull(P["Rock"], pts)
        rock(P["RockB"], rng, c, (1.8, 1.8, 0.5), 1, 0.3, 3, 0.7, -0.3)
    spores(P["Glow"], rng, V(0, 0, 2.5), 3.5, 6, 0.22, 0.5, 4)
    cover(P["Rock"], P["Moss"], rng, o, 0.5, 0.15)


F.reg("arbre_tordu_a", m_arbre_tordu_a, ["terres_corrompues"],
    "Arbre mort tordu de 18 studs, 3 branches, pointes Accent, base de roche.")
F.reg("arbre_tordu_b", m_arbre_tordu_b, ["terres_corrompues"],
    "Arbre mort tordu de 24 studs, 4 branches, pointes Accent, base de roche.")
F.reg("arbre_tordu_c", m_arbre_tordu_c, ["terres_corrompues"],
    "Arbre mort tordu de 30 studs, 5 branches, pointes Accent, base de roche.")
F.reg("pic_corrompu_a", m_pic_corrompu_a, ["terres_corrompues"],
    "Pique de roche de 25 studs, veines Glow et mousse corrompue.")
F.reg("pic_corrompu_b", m_pic_corrompu_b, ["terres_corrompues"],
    "Pique de roche de 40 studs, veines Glow et mousse corrompue.")
F.reg("cristal_corrompu_amas", m_cristal_corrompu_amas, ["terres_corrompues"],
    "Amas de 6 cristaux Glow de 8 a 18 studs sur un socle de roche.")
F.reg("faille_corrompue", m_faille_corrompue, ["terres_corrompues"],
    "Dalles de roche basses de part et d'autre d'une fissure Glow de 30 studs.")
F.reg("autel_corrompu", m_autel_corrompu, ["terres_corrompues"],
    "Socle de 14 studs, 4 piques Accent, 3 runes Glow sur la face avant.")
F.reg("epines_geantes", m_epines_geantes, ["terres_corrompues"],
    "9 epines Accent courbees de 6 a 16 studs sortant du sol, pointes Glow.")
F.reg("cotes_geantes", m_cotes_geantes, ["terres_corrompues"],
    "5 grandes cotes Accent en arc de 20 studs plantees dans le sol.")
F.reg("racines_noires", m_racines_noires, ["terres_corrompues"],
    "6 racines Trunk de 20 studs rampant au sol autour d'un monticule de roche.")
F.reg("monolithe_runique", m_monolithe_runique, ["terres_corrompues"],
    "Monolithe de 28 studs avec 5 runes Glow, blocs de base et mousse.")
F.reg("brasier_corrompu", m_brasier_corrompu, ["terres_corrompues"],
    "4 piques de roche en cercle autour d'un coeur Glow de 3 studs, etincelles.")

if __name__ == "__main__":
    F.main()
