import os, sys, math, random
import bpy
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.dirname(HERE))
import fantastique as F
from fantastique import V, dirv, cr, noise_off, rock, blob, sweep, crystal, cluster, cover, spores, tuft, block, hull, lathe, loft, stone_slab, rune, ribbon, leaf, octa, TAU
ART = os.path.dirname(os.path.dirname(HERE))
F.OUT = os.path.join(ART, "export", "carte", "souterrain")
F.PREVIEW = os.path.join(ART, "preview", "carte", "souterrain.png")
F.MODELS.clear()
F.COL.clear()
F.COL.update({ "Trunk": (126,104,84), "Foliage_A": (80,120,130), "Foliage_B": (96,156,176), "Accent": (112,150,225), "Glow": (120,225,255), "Rock": (98,94,108), "RockB": (66,62,80), "Moss": (72,112,102) })   # pièces autorisées : Trunk, Foliage_A, Foliage_B, Accent, Glow, Rock, RockB, Moss (maximum 6 pièces différentes utilisées par modèle)


# ----------------------------------------------------------------------------------------------
# Outils locaux (concis, mêmes signatures que fantastique.py)
# ----------------------------------------------------------------------------------------------
def _rr(t, R, p=1.4):
    """Rayon d'un cone : R en haut de la base (t=0), 0 a la pointe (t=1)."""
    return R * (1.0 - t) ** p


def _wob(ph, amp):
    """Fonction de lathe : ondulation angulaire et verticale (roche irreguliere)."""
    def fn(th, r, z, i):
        k = 1.0 + amp * math.sin(3 * th + ph + 0.35 * z) + 0.5 * amp * math.sin(7 * th + 2.1 * ph)
        return V(r * k * math.cos(th), r * k * math.sin(th), z)
    return fn


def _spike(P, rng, H, R, sides):
    """Pointe conique dressee vers +Z, base a z = 0 (cap de base ferme)."""
    ph = rng.uniform(0, TAU)
    ts = (0.0, 0.2, 0.4, 0.6, 0.8, 0.95)
    prof = [(_rr(t, R, 1.25), H * t) for t in ts] + [(0.0, H)]
    lathe(P["Rock"], prof, sides, fn=_wob(ph, 0.12), cap0=True)


# ----------------------------------------------------------------------------------------------
# Stalagmites (dressees vers +Z, base a z = 0)
# ----------------------------------------------------------------------------------------------
def _stalagmite(P, rng, H, R, sides):
    o = noise_off(rng)
    _spike(P, rng, H, R, sides)
    cover(P["Rock"], P["Moss"], rng, o, 0.4, 0.15, -0.1, 0.12)
    for k in range(3):
        a = rng.uniform(0, TAU)
        rock(P["RockB"], rng, V(math.cos(a) * R * 1.25, math.sin(a) * R * 1.25, 0.0), (R * 0.35 + 0.4, R * 0.35 + 0.4, 0.45), 1, 0.3, 3, 0.7, None)


def m_stalagmite_a(P, rng, q):
    _stalagmite(P, rng, 6.0, 2.0, 8)


def m_stalagmite_b(P, rng, q):
    _stalagmite(P, rng, 11.0, 3.2, 10)


def m_stalagmite_c(P, rng, q):
    _stalagmite(P, rng, 18.0, 4.6, 12)


F.reg("stalagmite_a", m_stalagmite_a, ["grottes_cristallines", "gouffres_profonds"],
    "Stalagmite basse de 6 studs, base au sol, mousse sur les faces hautes et cailloux RockB.")
F.reg("stalagmite_b", m_stalagmite_b, ["grottes_cristallines", "gouffres_profonds"],
    "Stalagmite moyenne de 11 studs, base au sol, mousse sur les faces hautes et cailloux RockB.")
F.reg("stalagmite_c", m_stalagmite_c, ["grottes_cristallines", "gouffres_profonds"],
    "Grande stalagmite de 18 studs, base au sol, mousse sur les faces hautes et cailloux RockB.")


# ----------------------------------------------------------------------------------------------
# Stalactites (pendent vers -Z, ancrage au plafond a z = 0) : meme profil que les iles flottantes
# (pointe en bas d'abord, cap sur l'anneau du haut).
# ----------------------------------------------------------------------------------------------
def _stalactite(P, rng, H, R, sides):
    o = noise_off(rng)
    ph = rng.uniform(0, TAU)
    ts = (0.0, 0.05, 0.2, 0.4, 0.6, 0.8, 1.0)
    prof = [(_rr(1 - t, R, 1.25) if t > 0 else 0.0, -H * (1 - t)) for t in ts]
    prof[0] = (0.0, -H)
    lathe(P["Rock"], prof, sides, fn=_wob(ph, 0.12), cap1=True)
    cover(P["Rock"], P["Moss"], rng, o, 0.9, 0.1, -0.1, 0.12)


def m_stalactite_a(P, rng, q):
    _stalactite(P, rng, 8.0, 2.2, 8)


def m_stalactite_b(P, rng, q):
    _stalactite(P, rng, 14.0, 3.2, 10)


def m_stalactite_c(P, rng, q):
    _stalactite(P, rng, 22.0, 4.4, 12)


for _n, _f, _h in (("a", m_stalactite_a, 8), ("b", m_stalactite_b, 14), ("c", m_stalactite_c, 22)):
    F.reg("stalactite_" + _n, _f, ["grottes_cristallines", "gouffres_profonds"],
          f"Stalactite de {_h} studs, ancrage au plafond a z=0, pend vers -Z.")


# ----------------------------------------------------------------------------------------------
# Colonne calcaire : stalagmite (0 a 13) et stalactite (26 a 13) jointes, 26 studs de haut
# ----------------------------------------------------------------------------------------------
def m_colonne_calcaire(P, rng, q):
    o = noise_off(rng)
    ph = rng.uniform(0, TAU)
    prof = [(3.6, 0.0), (2.7, 4.0), (1.9, 8.0), (1.4, 11.0), (1.15, 13.0), (1.5, 15.0),
            (2.0, 18.0), (2.6, 22.0), (3.2, 25.0), (3.5, 26.0)]
    lathe(P["Rock"], prof, 10, fn=_wob(ph, 0.10), cap0=True, cap1=True)
    cover(P["Rock"], P["Moss"], rng, o, 0.4, 0.15, -0.1, 0.12)
    for k in range(4):
        a = k / 4 * TAU + rng.uniform(-0.3, 0.3)
        rock(P["RockB"], rng, V(math.cos(a) * 5.0, math.sin(a) * 5.0, 0.0), (1.2, 1.2, 0.8), 1, 0.3, 3, 0.7, None)


F.reg("colonne_calcaire", m_colonne_calcaire, ["grottes_cristallines", "gouffres_profonds"],
    "Colonne calcaire de 26 studs : stalagmite et stalactite jointes au milieu, mousse et cailloux RockB.")


# ----------------------------------------------------------------------------------------------
# Amas de cristaux (8 cristaux Glow + cristaux sombres Accent sur roche)
# ----------------------------------------------------------------------------------------------
def m_amas_cristaux(P, rng, q):
    o = noise_off(rng)
    rock(P["Rock"], rng, V(0, 0, -0.6), (4.5, 4.5, 2.6), 2, 0.25, 5, 0.72, None, o)
    cluster(P["Glow"], rng, V(0, 0, 1.0), 8, (5.0, 16.0), (0.9, 1.6), 2.6, 1.0, 6, 0.55)
    cluster(P["Accent"], rng, V(0, 0, 1.0), 4, (3.0, 7.0), (0.6, 1.0), 3.0, 1.0, 6, 0.6)
    for k in range(5):
        a = rng.uniform(0, TAU)
        rr = rng.uniform(3.5, 5.0)
        tuft(P["Moss"], rng, V(math.cos(a) * rr, math.sin(a) * rr, 0.0), 3, 1.2)
    cover(P["Rock"], P["Moss"], rng, o, 0.45, 0.2)


F.reg("amas_cristaux_bleus", m_amas_cristaux, ["grottes_cristallines"],
    "Amas de 8 cristaux bleus Glow de 5 a 16 studs sur roche, cristaux sombres Accent, mousse.")
F.reg("amas_cristaux_violets", m_amas_cristaux, ["gouffres_profonds"],
    "Amas de 8 cristaux violets Glow de 5 a 16 studs sur roche, cristaux sombres Accent, mousse.",
    colors={"Glow": (200, 120, 255), "Accent": (110, 60, 160)})


# ----------------------------------------------------------------------------------------------
# Geode geante : coque de roche ouverte sur le dessus (16 studs), 12 cristaux Glow a l'interieur
# ----------------------------------------------------------------------------------------------
def m_geode_geante(P, rng, q):
    ph = rng.uniform(0, TAU)
    outer = [(8.0, 8.0), (7.8, 5.0), (6.8, 1.5), (5.2, -1.5), (3.2, -3.2), (1.2, -3.9), (0.0, -4.0)]
    inner = [(6.8, 8.0), (6.4, 5.0), (5.6, 1.5), (4.3, -1.5), (2.6, -2.6), (0.9, -3.0), (0.0, -3.1)]
    lathe(P["Rock"], list(reversed(outer)), 16, fn=_wob(ph, 0.06))
    lathe(P["RockB"], inner, 16, fn=_wob(ph + 1.0, 0.05))
    cluster(P["Glow"], rng, V(0, 0, -2.8), 12, (2.5, 5.0), (0.4, 0.7), 2.2, 1.0, 6, 0.5)
    for k in range(6):
        a = k / 6 * TAU + rng.uniform(-0.2, 0.2)
        tuft(P["Moss"], rng, V(math.cos(a) * 7.4, math.sin(a) * 7.4, 8.0), 3, 1.2)


F.reg("geode_geante", m_geode_geante, ["grottes_cristallines"],
    "Geode geante de 16 studs : coque de roche ouverte sur le dessus, 12 cristaux Glow au fond, mousse au bord.")


# ----------------------------------------------------------------------------------------------
# Bord de gouffre : arc de roche de 30 studs, rebord irregulier
# ----------------------------------------------------------------------------------------------
def m_bord_gouffre(P, rng, q):
    o = noise_off(rng)
    for a, rad in ((-0.62, 6.5), (0.0, 7.2), (0.62, 6.0)):
        rock(P["Rock"], rng, dirv(a) * 15.0 + V(0, 0, 3.0), (rad, rad, 3.5), 2, 0.3, 5, 0.7, None)
    for k in range(4):
        a = rng.uniform(-0.75, 0.75)
        rock(P["RockB"], rng, dirv(a) * rng.uniform(13.0, 17.0) + V(0, 0, 1.0), (1.8, 1.8, 1.4), 1, 0.3, 3, 0.7, None)
    cover(P["Rock"], P["Moss"], rng, o, 0.45, 0.25)


F.reg("bord_gouffre", m_bord_gouffre, ["gouffres_profonds"],
    "Bord de gouffre : arc de trois blocs de roche de 30 studs, eboulis RockB et mousse sur le dessus.")


# ----------------------------------------------------------------------------------------------
# Pont de corde : deux cordes de 24 studs, 12 planches, entre deux piliers de roche
# ----------------------------------------------------------------------------------------------
def m_pont_corde(P, rng, q):
    o = noise_off(rng)
    for sx in (-1.0, 1.0):
        rock(P["Rock"], rng, V(sx * 13.5, 0, 3.0), (3.2, 3.2, 7.0), 2, 0.25, 4, 0.7, None, o)
    for y in (-1.6, 1.6):
        pts = cr([V(-12, y, 9.0), V(-6, y, 6.5), V(0, y, 5.6), V(6, y, 6.5), V(12, y, 9.0)], 14)
        sweep(P["Trunk"], pts, [0.22] * 14, 5, tip=False)
    for k in range(12):
        x = -11.0 + k * 2.0
        zc = 9.0 - 3.4 * (1.0 - (x / 12.0) ** 2)
        block(P["Trunk"], rng, V(x, 0, zc - 0.35), (0.8, 2.2, 0.2))
    for sx in (-1.0, 1.0):
        rock(P["RockB"], rng, V(sx * 13.5, 0, 10.0), (1.4, 1.4, 0.9), 1, 0.3, 3, 0.7, None)


F.reg("pont_corde", m_pont_corde, ["gouffres_profonds"],
    "Pont de corde de 24 studs : deux cordes, 12 planches, deux piliers de roche et blocs RockB.")


# ----------------------------------------------------------------------------------------------
# Arche de grotte : 30 studs de haut, ouverture de 14 studs
# ----------------------------------------------------------------------------------------------
def m_arche_grotte(P, rng, q):
    o = noise_off(rng)
    for sx in (-1.0, 1.0):
        rock(P["Rock"], rng, V(sx * 11.5, 0, 14.0), (4.5, 4.5, 16.0), 2, 0.25, 5, 0.72, None, o)
    for k in range(9):
        th = k / 8 * math.pi
        c = V(11.5 * math.cos(th), 0, 16.0 + 11.5 * math.sin(th))
        rock(P["Rock"], rng, c, (3.0, 3.0, 3.0), 2, 0.25, 4, 0.7, None)
    block(P["RockB"], rng, V(0, 0, 28.2), (2.0, 3.5, 2.0), None, 0.4)
    cover(P["Rock"], P["Moss"], rng, o, 0.45, 0.25)
    for sx in (-1.0, 1.0):
        for k in range(3):
            a = rng.uniform(0, TAU)
            tuft(P["Moss"], rng, V(sx * 11.5 + math.cos(a) * 3.0, math.sin(a) * 3.0, 0.0), 4, 1.2)


F.reg("arche_grotte", m_arche_grotte, ["grottes_cristallines"],
    "Grande arche de roche de 30 studs, ouverture de 14 studs, clef en bloc chanfreine et mousse.")


# ----------------------------------------------------------------------------------------------
# Champignons de grotte : 5 petits champignons Glow de 2 a 6 studs
# ----------------------------------------------------------------------------------------------
def m_champignons_grotte(P, rng, q):
    for k in range(5):
        a = k / 5 * TAU + rng.uniform(-0.3, 0.3)
        rr = rng.uniform(3.0, 9.0)
        c = V(math.cos(a) * rr, math.sin(a) * rr, 0.0)
        s = rng.uniform(1.0, 3.0)
        h = s * rng.uniform(1.2, 1.8)
        sweep(P["Trunk"], [c, c + V(0, 0, h * 0.5), c + V(0, 0, h * 0.92)],
              [0.18 * s + 0.08, 0.14 * s + 0.06, 0.12 * s + 0.05], 5, tip=False)
        blob(P["Glow"], rng, c + V(0, 0, h), (s, s, s * 0.55), 2, 0.12)
        spores(P["Glow"], rng, c + V(0, 0, h), s * 1.2, 3, 0.16, -0.2, 0.6)
        tuft(P["Moss"], rng, c, 4, 0.8, 0.22)


F.reg("champignons_grotte", m_champignons_grotte, ["grottes_cristallines"],
    "Cinq petits champignons Glow de 2 a 6 studs (cape blob, pied balaye, spores et touffes).")


if __name__ == "__main__":
    F.main()
