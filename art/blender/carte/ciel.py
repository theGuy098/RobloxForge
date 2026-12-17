import os, sys, math, random
import bpy
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.dirname(HERE))
import fantastique as F
from fantastique import V, dirv, cr, noise_off, rock, blob, sweep, crystal, cluster, cover, spores, tuft, block, hull, lathe, loft, stone_slab, rune, ribbon, leaf, octa, TAU
ART = os.path.dirname(os.path.dirname(HERE))
F.OUT = os.path.join(ART, "export", "carte", "ciel")
F.PREVIEW = os.path.join(ART, "preview", "carte", "ciel.png")
F.MODELS.clear()
F.COL.clear()
F.COL.update({ "Trunk": (130,100,80), "Foliage_A": (110,170,100), "Foliage_B": (150,215,130), "Accent": (210,235,250), "Glow": (150,225,255), "Rock": (172,162,150), "RockB": (122,116,128), "Moss": (104,172,88) })   # pièces autorisées : Trunk, Foliage_A, Foliage_B, Accent, Glow, Rock, RockB, Moss

BIOME = "iles_flottantes"


def _island_body(P, rng, R, depth, o):
    """Socle en cone inverse (lathe) ; dessus plat de rayon R a z = 0."""
    ts = [0.0, 0.12, 0.25, 0.4, 0.55, 0.7, 0.85, 1.0]
    prof = [(R * t ** 0.8, -depth * (1 - t)) for t in ts]

    def fn(th, r, z, i):
        k = 1 + 0.09 * F.fbm(dirv(th) * 1.8 + o, 3)
        return V(r * k * math.cos(th), r * k * math.sin(th), z)

    lathe(P["Rock"], prof, 28, fn=fn, cap1=True)


def _roots(P, rng, R, depth, n):
    """Racines pendantes (sweep Trunk) partant de l'interieur du socle."""
    for k in range(n):
        a = k / n * TAU + rng.uniform(-0.3, 0.3)
        d = dirv(a)
        rr = R * rng.uniform(0.35, 0.6)
        s = V(d.x * rr, d.y * rr, -1.0)
        e = V(d.x * rr * 1.15 + rng.uniform(-1, 1), d.y * rr * 1.15 + rng.uniform(-1, 1), -depth * rng.uniform(0.6, 0.85))
        mid = V(d.x * rr * 1.05, d.y * rr * 1.05, -depth * 0.35)
        pts = cr([s, s + V(0, 0, -depth * 0.12), mid, e], 8)
        radii = [0.55 * (1 - 0.75 * i / 7) + 0.08 for i in range(8)]
        sweep(P["Trunk"], pts, radii, 5)


def _floating_rock(P, rng, W):
    """Rocher flottant de W studs de large : plaque d'herbe dessus, cristal Glow."""
    o = noise_off(rng)
    rock(P["Rock"], rng, V(0, 0, -W * 0.3), (W * 0.5, W * 0.5, W * 0.35), 2, 0.25, 5, 0.72, zmin=None)
    rock(P["RockB"], rng, V(rng.uniform(-0.8, 0.8), rng.uniform(-0.8, 0.8), -W * 0.5), (W * 0.22, W * 0.22, W * 0.3), 1, 0.3, 3, 0.7, zmin=None)
    cover(P["Rock"], P["Moss"], rng, o, 0.5, 0.1, -0.1, 0.12)
    crystal(P["Glow"], rng, V(W * 0.15, -W * 0.1, W * 0.1), V(0, 0, 1), W * 0.3, W * 0.05)


def m_ile_flottante_petite(P, rng, q):
    o = noise_off(rng)
    R, depth = 20.0, 18.0
    _island_body(P, rng, R, depth, o)
    cover(P["Rock"], P["Moss"], rng, o, 0.55, 0.15, -0.1, 0.08)
    _roots(P, rng, R, depth, 3)
    for k in range(3):
        a = k / 3 * TAU + rng.uniform(0, 0.5)
        rr = rng.uniform(4, 10)
        crystal(P["Glow"], rng, V(math.cos(a) * rr, math.sin(a) * rr, 0), V(0, 0, 1), rng.uniform(3, 4.5), rng.uniform(0.5, 0.7))


F.reg("ile_flottante_petite", m_ile_flottante_petite, [BIOME],
      "Ile flottante petite : socle en cone inverse de 40 studs, dessus couvert de mousse, 3 racines pendantes, 3 cristaux Glow.")


def m_ile_flottante_moyenne(P, rng, q):
    o = noise_off(rng)
    R, depth = 40.0, 28.0
    _island_body(P, rng, R, depth, o)
    cover(P["Rock"], P["Moss"], rng, o, 0.55, 0.15, -0.1, 0.08)
    _roots(P, rng, R, depth, 5)
    for (x, y, sz, key) in ((-14.0, 9.0, (4.5, 4.0, 3.2), "Rock"), (15.0, -11.0, (3.6, 3.4, 2.8), "RockB")):
        rock(P[key], rng, V(x, y, 1.0), sz, 2, 0.3, 4, 0.7, zmin=None)
    tuft(P["Moss"], rng, V(0, 0, 0), 18, 4.0, w=0.35, spread=R * 0.85)
    for k in range(3):
        a = k / 3 * TAU + 0.7
        rr = rng.uniform(18, 26)
        crystal(P["Glow"], rng, V(math.cos(a) * rr, math.sin(a) * rr, 0), V(0, 0, 1), rng.uniform(4, 6), rng.uniform(0.7, 1.0))


F.reg("ile_flottante_moyenne", m_ile_flottante_moyenne, [BIOME],
      "Ile flottante moyenne : socle de 80 studs, 2 rochers, touffes de mousse, cascade de racines, 3 cristaux Glow.")


def m_ile_flottante_grande(P, rng, q):
    o = noise_off(rng)
    R, depth = 70.0, 40.0
    _island_body(P, rng, R, depth, o)
    cover(P["Rock"], P["Moss"], rng, o, 0.55, 0.15, -0.1, 0.07)
    _roots(P, rng, R, depth, 6)
    # arche en ruine : deux piliers et un linteau
    stone_slab(P["RockB"], rng, V(-6, 0, -0.5), 1.4, 1.4, 12.0, jag=0.1)
    stone_slab(P["RockB"], rng, V(6, 0, -0.5), 1.4, 1.4, 12.0, jag=0.1)
    stone_slab(P["Rock"], rng, V(0, 0, 11.0), 7.5, 1.3, 1.8, jag=0.05)
    for (x, y, sz, key) in ((-40.0, 24.0, (6.0, 5.0, 4.0), "Rock"), (44.0, -30.0, (5.0, 5.0, 3.6), "RockB")):
        rock(P[key], rng, V(x, y, 1.0), sz, 2, 0.3, 4, 0.7, zmin=None)
    for (x, y, L) in ((-24.0, 16.0, 7.0), (22.0, -20.0, 6.0), (-30.0, -26.0, 8.0), (28.0, 22.0, 5.5)):
        crystal(P["Glow"], rng, V(x, y, 0), V(0, 0, 1), L, 0.9)
    tuft(P["Moss"], rng, V(0, 0, 0), 30, 5.0, w=0.4, spread=R * 0.8)


F.reg("ile_flottante_grande", m_ile_flottante_grande, [BIOME],
      "Ile flottante grande : socle de 140 studs, arche en ruine de 3 dalles de pierre, 4 cristaux Glow, touffes de mousse.")


def m_pierre_flottante_a(P, rng, q):
    _floating_rock(P, rng, 6.0)


def m_pierre_flottante_b(P, rng, q):
    _floating_rock(P, rng, 9.0)


def m_pierre_flottante_c(P, rng, q):
    _floating_rock(P, rng, 12.0)


F.reg("pierre_flottante_a", m_pierre_flottante_a, [BIOME],
      "Pierre flottante de 6 studs : rocher, plaque d'herbe, petit cristal Glow.")
F.reg("pierre_flottante_b", m_pierre_flottante_b, [BIOME],
      "Pierre flottante de 9 studs : rocher, plaque d'herbe, cristal Glow.")
F.reg("pierre_flottante_c", m_pierre_flottante_c, [BIOME],
      "Pierre flottante de 12 studs : rocher, plaque d'herbe, cristal Glow.")


def m_arbre_ile(P, rng, q):
    o = noise_off(rng)
    rock(P["Rock"], rng, V(0, 0, -1.6), (4.0, 4.0, 1.8), 2, 0.3, 4, 0.7, zmin=None)
    cover(P["Rock"], P["Moss"], rng, o, 0.5, 0.12, -0.1, 0.1)
    pts = cr([V(0, 0, 0), V(0.4, 0.2, 4.0), V(-0.3, 0.3, 9.0), V(0.2, -0.2, 14.0)], 12)
    radii = [1.1 * (1 - 0.6 * i / 11) + 0.2 for i in range(12)]
    sweep(P["Trunk"], pts, radii, 7, mod=lambda i, a, r: r * (1 + 0.07 * math.sin(4 * a + i * 0.6)), tip=False)
    for (x, y, z, sx, sy, sz) in ((0.0, 0.0, 15.5, 3.6, 3.2, 3.0), (2.6, 1.0, 13.5, 3.0, 3.0, 2.6),
                                  (-2.4, -0.8, 13.0, 3.0, 2.8, 2.6), (0.6, -2.6, 12.5, 2.6, 2.6, 2.2),
                                  (-0.5, 2.4, 14.2, 2.6, 2.6, 2.4)):
        blob(P["Foliage_B"], rng, V(x, y, z), (sx, sy, sz), 2, 0.2)


F.reg("arbre_ile", m_arbre_ile, [BIOME],
      "Arbre d'ile : tronc de 14 studs sur un petit socle, cinq masses de feuillage Foliage_B.")


def m_cristal_ciel_geant(P, rng, q):
    o = noise_off(rng)
    rock(P["Rock"], rng, V(0, 0, -2.0), (9.0, 9.0, 3.5), 2, 0.25, 5, 0.72, zmin=None)
    rock(P["RockB"], rng, V(0, 0, -6.0), (5.0, 5.0, 3.0), 2, 0.3, 4, 0.7, zmin=None)
    cover(P["Rock"], P["Moss"], rng, o, 0.55, 0.15, -0.1, 0.1)
    cluster(P["Glow"], rng, V(0, 0, 1.0), 7, (20.0, 35.0), (2.5, 4.0), spread=5.0, up=1.0, sides=6, tilt=0.5)
    spores(P["Accent"], rng, V(0, 0, 4), 8, 10, 0.4, 0.5, 5)


F.reg("cristal_ciel_geant", m_cristal_ciel_geant, [BIOME],
      "Amas geant de 7 cristaux Glow de 20 a 35 studs sur un socle de roche, spores Accent.")


def m_pont_dalles_flottantes(P, rng, q):
    for x, z in zip((-20.0, -10.0, 0.0, 10.0, 20.0), (0.0, 0.8, -0.6, 0.5, -0.3)):
        stone_slab(P["Rock"], rng, V(x, 0, z), 4.2, 5.5, 1.6, yaw=rng.uniform(-0.05, 0.05), jag=0.1)
        rock(P["RockB"], rng, V(x, 0, z - 1.5), (2.2, 2.2, 2.0), 1, 0.3, 3, 0.7, zmin=None)
        tuft(P["Moss"], rng, V(x, 0, z + 1.7), 3, 0.9, w=0.25, spread=3.0)


F.reg("pont_dalles_flottantes", m_pont_dalles_flottantes, [BIOME],
      "Pont de 5 dalles de pierre alignees sur 40 studs, hauteurs legerement differentes, mousse sur les dalles.")


def m_obelisque_ciel(P, rng, q):
    rock(P["RockB"], rng, V(0, 0, -1.0), (3.5, 3.5, 1.5), 2, 0.3, 4, 0.7, zmin=None)
    stone_slab(P["Rock"], rng, V(0, 0, 0), 2.2, 2.2, 30.0, jag=0.08)
    for k in range(3):
        d = dirv(k / 3 * TAU + math.pi / 2)
        right = V(-d.y, d.x, 0)
        rune(P["Glow"], rng, d * 2.3 + V(0, 0, 15.0), right, V(0, 0, 1), 1.6, 4, 0.06)
    crystal(P["Glow"], rng, V(0, 0, 29.5), V(0, 0, 1), 3.5, 0.8)


F.reg("obelisque_ciel", m_obelisque_ciel, [BIOME],
      "Obelisque de pierre de 30 studs avec trois runes Glow sur ses faces et un cristal au sommet.")


def m_cascade_ciel(P, rng, q):
    o = noise_off(rng)
    rock(P["Rock"], rng, V(0, 0, -3.0), (10.0, 8.0, 3.0), 2, 0.25, 5, 0.72, zmin=None)
    rock(P["RockB"], rng, V(0, 0, -7.0), (6.0, 5.0, 2.5), 2, 0.3, 4, 0.7, zmin=None)
    cover(P["Rock"], P["Moss"], rng, o, 0.5, 0.12, -0.1, 0.1)
    pts = [V(8.2 + 0.4 * math.sin(i * 0.7), 0.0, -0.5 - 30.0 * i / 9) for i in range(10)]
    ribbon(P["Accent"], pts, [1.6] * 10, up=V(1, 0, 0), nu=3, two=True, thick=0.05)


F.reg("cascade_ciel", m_cascade_ciel, [BIOME],
      "Cascade d'eau (ruban Accent) tombant de 30 studs depuis le bord d'un rocher flottant.")


if __name__ == "__main__":
    F.main()
