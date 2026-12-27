"""La courtine d'Auréval : un seul profil pour toute l'enceinte, les amorces des portes et les modules de muraille.

Profil (y, z) : dehors -10 au pied, -7 dès z = 24 ; dedans +7 ; chemin de ronde à z = 48, large de 11,3 studs ; fondations à z = -20.
"""
import aureval_portes_outils as B

lerp, ZC, ME, MI = B.lerp, B.ZC, B.ME, B.MI
PROFIL = [(-10.0, -20), (-10.0, 0), (-9.1, 8), (-7.7, 18), (-7.0, 26), (-7.0, 47.9), (7.0, 47.9), (7.0, 12), (7.6, 4), (7.6, -20)]


def nu(z):
    """y du parement extérieur à la hauteur z."""
    for (y0, z0), (y1, z1) in zip(PROFIL[:6], PROFIL[1:6]):
        if z0 <= z <= z1:
            return lerp(y0, y1, (z - z0) / (z1 - z0))
    return ME


def corps(m, x0, x1, pas=8.0):
    n = 1 if m.lod else max(1, round((x1 - x0) / pas))
    S = PROFIL if m.lod < 2 else [PROFIL[0], PROFIL[1], PROFIL[4], PROFIL[5], PROFIL[6], PROFIL[9]]
    k, P, F = len(S), [], []
    for i in range(n + 1):
        P += [(lerp(x0, x1, i / n), y, z) for y, z in S]
    for i in range(n):
        F += [(i * k + j, i * k + (j + 1) % k, (i + 1) * k + (j + 1) % k, (i + 1) * k + j) for j in range(k)]
    F += [tuple(range(k))[::-1], tuple(n * k + j for j in range(k))]
    m.ajoute("Stone", P, F)


def parapets(m, x0, x1, dehors=None, dedans=None, col=True):
    """Merlons côté campagne, garde-corps côté ville. dehors / dedans = (x0, x1) si plus courts."""
    a, b = dehors or (x0, x1)
    if b - a > 1:
        m.merlons(a, b, ZC, ME - .55, col=col)
    a, b = dedans or (x0, x1)
    if b - a > 1:
        m.garde(a, b, ZC, MI - .7, col=col)


def dallage(m, x0, x1):
    """Dalles usées du chemin de ronde."""
    if m.lod:
        return m.bx("StoneD", x0, ME + 1, ZC - .2, x1 - x0, MI - ME - 1.5, .2)
    n = max(1, round((x1 - x0) / 5.4))
    for i in range(n):
        a, b = lerp(x0, x1, i / n), lerp(x0, x1, (i + 1) / n)
        c = m.u(-1.6, 1.6)
        for y0, y1 in ((ME + 1.1, c), (c, MI - .6)):
            m.bx(m.rng.choice(("StoneD", "StoneC", "Stone")), a - .01, y0 - .01, ZC - .5, b - a + .02, y1 - y0 + .02, .5 + m.u(-.07, .05))


def arcature(m, x0, x1, baies, hz=43.0, naissance=29.0, or_=True, bout=0.0):
    """Grandes arcades aveugles côté campagne ; pilastres qui descendent jusqu'au pied, ligne d'or sous la corniche."""
    L = (x1 - x0) / baies
    for i in range(baies):
        c = x0 + (i + .5) * L
        with m.a(c, 0):
            w = L / 2 - 1.5
            m.portail("Stone", w, naissance, w * 1.18, L / 2, hz, ME - 1.0, ME + .3, 7, 24)
            m.claveaux("StoneB", w, naissance, w * 1.18, 1.3, ME - 1.35, ME - .8, 11)
    if m.lod < 2:
        for i in range(baies + 1):
            x = x0 + i * L
            a, b = max(x0, x - 1.5), min(x1, x + 1.5)
            if b - a > .4:
                if bout:                          # pilastre et imposte de bout en retrait de la tranche d'arcade
                    a, b = a + (bout if a <= x0 else 0), b - (bout if b >= x1 else 0)
                a, b = a - (.07 if a > x0 else 0), b + (.07 if b < x1 else 0)       # jamais dans le plan du montant d'arcade
                P = [(nu(z) - 1.05, z) for z in (-20, 0, 8, 18, 26)]
                Q = [(x_, y, z) for x_ in (a, b) for y, z in P + [(ME + .3, 26), (nu(-20) + .5, -20)]]
                n = 7
                m.ajoute("Stone", Q, [tuple(range(n)), tuple(range(n, 2 * n))[::-1]] + [(j, j + n, (j + 1) % n + n, (j + 1) % n) for j in range(n)])
                if bout:
                    a, b = a + (bout if a <= x0 + bout else 0), b - (bout if b >= x1 - bout else 0)
                m.bx("StoneB", a - (.25 if a > x0 + 2 * bout else 0), ME - 1.4, naissance - 1.4, b - a + (.25 if a > x0 + 2 * bout else 0) + (.25 if b < x1 - 2 * bout else 0), 1.6, 1.3)


def couronnement(m, x0, x1, casse=None):
    """Corniche, consoles et ligne d'or, brisée en `casse` (x)."""
    m.moulure("StoneB", [(x0, ME, 45.9), (x1, ME, 45.9)], 1.25)
    m.moulure("StoneB", [(x1, MI, 46.2), (x0, MI, 46.2)], .9)
    y = ME - 1.0
    P = [(x0, 44.2)]
    if casse is not None and m.lod < 2:
        P += [(casse - 3.2, 44.2), (casse - 1.6, 42.6), (casse - .5, 45.0)]
        m.ligne_or(P, .55, .2, y)
        P = [(casse + .5, 43.2), (casse + 1.5, 45.2), (casse + 3.0, 44.2)]
    if m.lod < 2:
        m.ligne_or(P + [(x1, 44.2)], .55, .2, y)
        m.bx("Stone", x0, y, 43, x1 - x0, 1.2, 3.2)
    if not m.lod:
        n = max(1, round((x1 - x0) / 3.55))
        for i in range(n):
            x = lerp(x0, x1, (i + .5) / n)
            m.hexa("StoneB", [(x - .5, ME - 1.1, 43.4), (x + .5, ME - 1.1, 43.4), (x + .5, ME, 43.4), (x - .5, ME, 43.4)], [(x - .5, ME - 1.9, 46), (x + .5, ME - 1.9, 46), (x + .5, ME, 46), (x - .5, ME, 46)])


def collision(m, x0, x1):
    """Deux boîtes : le mur, puis son fruit et la fondation."""
    c, L = (x0 + x1) / 2, x1 - x0
    m.col((c, -.5, 29), (L, 15.0, 38))                  # z 10 à 48
    m.col((c, -1.2, -4), (L, 17.6, 32))                # z -20 à 12


def courtine(m, x0, x1, baies=None, casse=None, dehors=None, dedans=None, decor=True, jeu=0.0):
    corps(m, x0, x1)
    arcature(m, x0 + jeu, x1 - jeu, baies or max(1, round((x1 - x0) / 16)), bout=jeu)    # jeu : bouts hors du plan du bout du mur (fentes noires)
    couronnement(m, x0 + 1.6 * jeu, x1 - 1.6 * jeu, casse)
    dallage(m, x0, x1)
    parapets(m, x0, x1, dehors, dedans)
    collision(m, x0, x1)
    if decor and not m.lod:
        n = baies or max(1, round((x1 - x0) / 16))
        for i in range(n):
            a, b = lerp(x0, x1, i / n), lerp(x0, x1, (i + 1) / n)
            with m.a(0, ME):
                m.pierres(a + 1.6, b - 1.6, 25.6, 35.2, (), .3)
        with m.a((x0 + x1) / 2, MI, 0, 180):
            d = (x1 - x0) / 2
            m.pierres(-d, d, 12.8, 44.8, (), .2)
