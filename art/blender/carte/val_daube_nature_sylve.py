"""Marches Sylvestres : Relais des Cloches à brume, balises de sentier, Scierie noire, Souche de l'Apprentie."""
from val_daube_nature_batir import *  # noqa: F401,F403
from val_daube_nature_colosse import mousse

SYLVE = ["foret_feuillus", "bois_feerique"]
S_ = {
    "Wood": ((112, 88, 64), "Wood", "bois"), "Roof": ((86, 84, 70), "Wood", "bois"), "Stone": ((126, 128, 114), "Limestone", "pierre_lisse"),
    "Trim": ((126, 104, 74), "Metal", "metal_martele"), "Glow": (LUCIOLE, "Neon", None), "Moss": ((128, 142, 84), "Grass", "gazon"),
    "Foliage_A": ((84, 106, 62), "Grass", None), "Trunk": ((112, 94, 76), "Wood", "ecorce"), "Cloth": ((226, 220, 204), "Fabric", None),
    "Accent": ((196, 158, 108), "Wood", "bois"),
}
NOIR = ((74, 66, 60), "Wood", "bois")


def mats(*noms, **autres):
    return {**{n: S_[n] for n in noms}, **autres}


def dg(a):
    return math.radians(a)


def cloche_portique(M, p, rng, r=5.0, h=8.4, H=25.0):
    """Portique de bois à deux chevalets et petit toit, qui porte une grande cloche."""
    x0, y0, z0 = p
    T = Matrix.Translation(p)
    met = lambda k, *m: [M.met(k, q.va(T)) for q in m]  # noqa: E731
    E = 8.2
    for s in (-1, 1):
        met("Stone", bloc(rng, 3.4, 12.5, 1.6, 0.3, 0.12).place((s * E, 0, 0.7)))
        for t in (-1, 1):
            met("Wood", poutre((s * (E + 0.6), t * 5.2, 1.2), (s * (E - 0.3), t * 0.9, H), 1.35, 1.35, 0.2))
        for z in (5.5, 13.5):
            k = 5.2 - 4.3 * (z - 1.2) / (H - 1.2)
            met("Wood", poutre((s * (E + 0.25), -k - 1.2, z), (s * (E + 0.1), k + 1.2, z), 0.8, 1.0))
        met("Wood", poutre((s * (E - 0.2), 0, 13.6), (s * 3.2, 0, H - 0.5), 0.8, 0.9), poutre((s * (E + 0.4), -4, 5.8), (s * (E + 0.2), 2.6, 13.4), 0.5, 0.6))
        for t in (-1, 1):
            met("Trim", *(boite((0.3, 1.7, 0.5), 0.08).place((s * (E + 1.0 - 0.02 * z), t * (5.2 - 4.3 * (z - 1.2) / (H - 1.2)), z)) for z in (3.0, 20.5)))
    met("Wood", poutre((-E - 3.4, 0, H + 0.2), (E + 3.4, 0, H + 0.2), 1.9, 1.9, 0.25))
    met("Wood", *(poutre((s * (E + 3.2), 0, H + 0.4), (s * (E + 4.6), 0, H + 1.9), 1.3, 1.3, 0.3) for s in (-1, 1)))
    # joug de la cloche, corde, roue
    met("Wood", poutre((-3.6, 0, H - 2.2), (3.6, 0, H - 2.2), 1.5, 1.7, 0.25))
    for s in (-1, 1):
        met("Trim", tube([(s * 3.0, 0, H + 1.3), (s * 3.0, 1.1, H + 0.6), (s * 3.0, 1.0, H - 2.6), (s * 3.0, 0, H - 3.3), (s * 3.0, -1.0, H - 2.6), (s * 3.0, -1.1, H + 0.6), (s * 3.0, 0, H + 1.3)], 0.16, 5))
    n = Modele("c", M.mats)
    cloche(n, "Trim", (0, 0, 0), r, h, n=30)
    met("Trim", n.piece("Trim").va(Matrix.Translation((0, 0, H - 4.2))))
    met("Cloth", tube([(0, -0.3, H - 4.2 - h * 0.95), (0.2, -1.2, H - 15), (0, -1.6, 4.4), (0.2, -1.7, 3.6)], 0.16, 6), tour([(0.05, 0), (0.42, -0.2), (0.35, -1.2), (0.5, -1.9), (0.01, -1.7)], 8).place((0.2, -1.7, 3.8)))
    # toit courbe à deux pans
    for s in (-1, 1):
        L = 2 * E + 9.5
        a, b, c = (-L / 2, -4.6, H + 0.4), (L / 2, -4.6, H + 0.4), (-L / 2, 0, H + 5.6)
        if s > 0:
            a, b, c = (L / 2, 4.6, H + 0.4), (-L / 2, 4.6, H + 0.4), (L / 2, 0, H + 5.6)
        g = Modele("t", M.mats)
        bardeaux(g, ("Roof",), a, b, c, rng, 1.6, (1.0, 1.9), 0.24, lambda u, v: rng.random() > 0.03, courbe=0.9)
        met("Roof", g.piece("Roof"))
        for i in range(6):
            x = -L / 2 + 0.6 + (L - 1.2) * i / 5
            met("Wood", tube([(x, s * 5.0, H - 0.1), (x, s * 2.6, H + 1.6), (x, 0, H + 5.0)], 0.3, 5))
    met("Wood", tube([(-E - 6.4, 0, H + 6.9), (-E - 3, 0, H + 5.8), (0, 0, H + 5.5), (E + 3, 0, H + 5.8), (E + 6.4, 0, H + 6.9)], 0.55, 7))
    M.col((x0 - E, y0, z0 + 12), (2.4, 9, 24)), M.col((x0 + E, y0, z0 + 12), (2.4, 9, 24))
    return Vector((x0, y0, z0 + H - 4.2 - h * 0.6))


def balise(M, p, rng, H=9.0, rz=0.0, deux=False):
    """Poteau de sentier : lanterne à lucioles, clochette, ruban."""
    N = Modele("b", M.mats)
    x = 0.5
    N.met("Wood", tube([(0, 0, 0), (0.12, 0.1, H * 0.35), (-0.1, 0, H * 0.7), (x * 0.3, 0, H)], [0.55, 0.46, 0.42, 0.34], 7))
    N.met("Wood", tube([(-0.2, 0, H - 2.2), (1.4, 0, H - 0.9), (2.9, 0, H - 0.5), (3.6, 0, H - 0.9)], [0.24, 0.24, 0.2, 0.12], 6), tube([(0, 0, H - 3.8), (1.0, 0, H - 2.4), (1.7, 0, H - 0.9)], 0.16, 5))
    for i in range(3):
        N.met("Stone", roche(rng, rng.uniform(0.8, 1.2), 0.7, 1).place((0.9 * math.cos(2.1 * i + 0.4), 0.9 * math.sin(2.1 * i + 0.4), 0.3), i))
    c = (3.3, 0, H - 3.4)
    lanterne(N, c, 0.85, "Trim", "Glow", 0.5)
    for i in range(4 if deux else 3):       # petit toit de bardeaux
        for s in (-1, 1):
            N.met("Roof", planche(rng, 1.7, 0.62, 0.14).place((-0.55 + i * 0.6, s * 0.62, H + 0.35), 0, s * -0.75).va(Matrix.Translation((0, 0, 0))) if False else
                  boite((0.66, 1.75, 0.14)).place((-0.7 + i * 0.62, s * 0.62, H + 0.32 + rng.uniform(-.04, .04)), rng.uniform(-.05, .05), -s * 0.75))
    cl = Modele("c", M.mats)
    cloche(cl, "Trim", (0, 0, 0), 0.62, 1.0, n=12, bandes=False)
    N.met("Trim", cl.piece("Trim").place((1.55, 0, H - 1.25)))
    N.met("Cloth", *[brin(rng.uniform(2.2, 3.2), 0.34, 0.25, 4).va(Matrix.Translation((-0.35, 0.1 * k, H - 2.4)) @ Euler((math.pi, 0, 2.6 + k * 0.7)).to_matrix().to_4x4()) for k in range(2)])
    T = Matrix.Translation(p) @ Matrix.Rotation(rz, 4, "Z")
    for k in N.g:
        M.met(k, N.piece(k).va(T))
    return T @ Vector(c)


def relais_cloches():
    M = Modele("relais_cloches_brume", mats("Wood", "Roof", "Stone", "Trim", "Glow", "Cloth"), 32)
    rng = M.rng
    # aire de halte dallée, bord mangé par la mousse
    dallage(M, "Stone", lambda x, y: (x / 27) ** 2 + ((y + 1) / 20) ** 2 < 1 + 0.18 * math.sin(3 * math.atan2(y, x)) and rng.random() > 0.05, -30, -23, 30, 23, 0.25, rng, (2.6, 4.6), 0.6, 0.12)
    son = cloche_portique(M, (-14, 0, 0), rng)
    # abri : murs de rondins bas, trois côtés, façade ouverte vers -Y, grand toit qui descend
    ax, ay, AL, AW = 13.0, 5.0, 23.0, 13.0
    xa, xb, ya, yb = ax - AL / 2, ax + AL / 2, ay - AW / 2, ay + AW / 2
    for x in (xa, ax - 3.6, ax + 3.6, xb):
        for y, h in ((ya, 11.0), (yb, 11.0)):
            M.met("Wood", tube([(x, y, 0.2), (x + rng.uniform(-.15, .15), y, h * 0.5), (x, y, h)], [0.72, 0.62, 0.58], 8))
        M.met("Stone", bloc(rng, 2.0, 2.0, 0.8, 0.2, 0.1).place((x, ya, 0.4)))
        M.met("Wood", poutre((x, ya - 1.6, 11.2), (x, yb + 1.6, 11.2), 0.8, 0.95), poutre((x, ay, 11.4), (x, ay, 20.4), 0.7), poutre((x, ya, 11.4), (x, ay, 17.6), 0.45, 0.5), poutre((x, yb, 11.4), (x, ay, 17.6), 0.45, 0.5))
        for s in (-1, 1):
            M.met("Wood", tube([(x, ya, 8.0), (x + s * 1.2, ya, 9.8), (x + s * 2.6, ya, 10.8)], 0.26, 5) if xa <= x + s * 2.6 <= xb else boite((0.1, 0.1, 0.1)).place((x, ya, 10)))
    for y in (ya, yb):
        M.met("Wood", poutre((xa - 1.8, y, 11.9), (xb + 1.8, y, 11.9), 0.8, 0.9))
    for j in range(6):
        z = 0.8 + j * 1.05
        M.met("Wood", rondin(rng, (xa - 0.8, yb, z), (xb + 0.8, yb, z), 0.54, 0.5, 7, 5))
        if j < 4:
            for x in (xa, xb):
                M.met("Wood", rondin(rng, (x, ya + 1.2, z + 0.5), (x, yb + 0.9, z + 0.5), 0.52, 0.5, 7, 4))
    for i in range(12):      # claire-voie au-dessus
        x = xa + 1.4 + i * (AL - 2.8) / 11
        M.met("Wood", poutre((x, yb, 7.0), (x, yb, 11.4), 0.3, 0.3, 0))
    for s in (-1, 1):
        a, b, c = (xa - 3, ya - 3.4, 9.6), (xb + 3, ya - 3.4, 9.6), (xa - 3, ay, 21)
        if s > 0:
            a, b, c = (xb + 3, yb + 3.4, 9.6), (xa - 3, yb + 3.4, 9.6), (xb + 3, ay, 21)
        bardeaux(M, ("Roof",), a, b, c, rng, 2.1, (1.3, 2.5), 0.28, lambda u, v: rng.random() > 0.035, courbe=1.5)
        for i in range(8):
            x = xa - 2.4 + (AL + 4.8) * i / 7
            M.met("Wood", tube([(x, ay + s * (AW / 2 + 3.6), 9.1), (x, ay + s * AW * 0.27, 13.3), (x, ay, 20.4)], 0.28, 5))
    M.met("Wood", tube([(xa - 5.4, ay, 22.6), (xa - 2, ay, 21.1), (ax, ay, 20.8), (xb + 2, ay, 21.1), (xb + 5.4, ay, 22.6)], 0.55, 7))
    # dedans : banquette, table, couchettes roulées, étagère, clochettes de voyageurs à rubans
    for x0, x1 in ((xa + 1.2, xb - 1.2),):
        for i in range(2):
            M.met("Wood", planche(rng, x1 - x0, 1.15, 0.35, 0.05).place(((x0 + x1) / 2, yb - 1.4 - i * 1.2, 2.0)))
        for x in np.linspace(x0 + 1, x1 - 1, 5):
            M.met("Wood", poutre((x, yb - 2.2, 0.3), (x, yb - 2.2, 1.9), 0.5))
    for i in range(3):
        M.met("Wood", planche(rng, 7.0, 0.95, 0.32, 0.05).place((ax + 2, ay - 1.4 + i, 3.0)))
    for s in (-1, 1):
        M.met("Wood", poutre((ax + 2 + s * 2.6, ay - 1.6, 0.3), (ax + 2 + s * 2.2, ay + 0.8, 2.9), 0.4), poutre((ax + 2 + s * 2.6, ay + 0.8, 0.3), (ax + 2 + s * 2.2, ay - 1.6, 2.9), 0.4))
    banc(M, (ax - 1.4, ay - 3.4), (ax + 5.4, ay - 3.4), rng)
    for i in range(3):
        M.met("Cloth", tour([(0.01, -1.5), (0.55, -1.5), (0.62, -1.2), (0.55, 1.2), (0.62, 1.5), (0.3, 1.45), (0.01, 1.3)], 9).place((xa + 3.2 + i * 1.4, yb - 1.7, 2.75), 0, 1.4 + 0.1 * i))
    for i in range(9):
        x, l = xa + 2.4 + i * 2.25, rng.uniform(0.7, 2.0)
        c = Modele("c", M.mats)
        q = rng.uniform(0.32, 0.5)
        cloche(c, "Trim", (0, 0, 0), q, q * 1.6, n=9, bandes=False)
        M.met("Trim", c.piece("Trim").place((x, ya, 11.2 - l)), tube([(x, ya, 11.4), (x, ya, 11.2 - l)], 0.04, 4))
        if i % 2:
            M.met("Cloth", brin(1.5, 0.3, 0.2, 3).va(Matrix.Translation((x, ya, 11.0 - l - q * 1.5)) @ Euler((math.pi, 0, rng.uniform(0, 6))).to_matrix().to_4x4()))
    feu_de_camp(M, (0.5, -9, 0.2), rng, lueur="Glow", r=2.4)
    for a in (200, 270, 340):
        x, y = 0.5 + 6.6 * math.cos(dg(a)), -9 + 6.6 * math.sin(dg(a))
        t = dg(a + 90)
        M.met("Wood", rondin(rng, (x - 2.6 * math.cos(t), y - 2.6 * math.sin(t), 0.9), (x + 2.6 * math.cos(t), y + 2.6 * math.sin(t), 0.9), 0.85, 0.8, 10, 4))
    # poteau indicateur à trois flèches
    M.met("Wood", tube([(24, -12, 0), (24.1, -12, 5), (24, -11.9, 11)], [0.6, 0.5, 0.4], 8))
    for i, (r, l) in enumerate(((0.3, 5.4), (2.8, 4.8), (-0.8, 4.2))):
        m = planche(rng, l, 1.15, 0.28, 0.05)
        m.V[m.V[:, 0] > l * 0.45, 1] *= 0.15
        M.met("Wood", m.place((l * 0.36, -0.55, 0), 0, math.pi / 2).place((24, -12, 9.6 - i * 1.5), r))
    pts = {}
    for i, (x, y, r) in enumerate(((-29, -14, 0.5), (28, 14, 3.6), (4, -21, 1.8))):
        pts[f"lumiere_{i + 1}"] = list(balise(M, (x, y, 0), rng, 10, r))
    lanterne(M, (ax, ay - 1, 8.3), 1.1, chaine=2.0)
    caisse(M, (xb - 2.4, ya + 2.2, 0.2), rng, rz=0.2), tonneau(M, (xb - 5.4, ya + 1.6, 0.2), rng)
    for c, t in (((ax, yb, 3.4), (AL, 1.2, 6.8)), ((xa, ay + 0.6, 2.4), (1.2, AW - 1, 4.8)), ((xb, ay + 0.6, 2.4), (1.2, AW - 1, 4.8)), ((ax, yb - 2, 1.1), (AL - 2, 2.4, 2.2)), ((ax + 2, ay - 0.4, 1.6), (7, 3, 3.2))):
        M.col(c, t)
    for x in (ax - 3.6, ax + 3.6):
        M.col((x, ya, 5.5), (1.4, 1.4, 11))
    M.points.update(depart=[0, -34, 0], cloche=list(son), corde=[-13.8, -1.7, 3.6], feu=[0.5, -9, 1], acces_abri=[ax - 3, ay - 1, 0.2], acces_cloche=[-13.8, -4, 0.2], lumiere_abri=[ax, ay - 1, 8.3], pnj_gardien=[ax + 2, ay + 1.6, 0.2], **pts)
    M.info["son"] = "La grande cloche guide dans la brume (HazardService) : point `cloche`."
    plafonner(M)
    M.poser_au_sol()
    return M


def balise_seule(var):
    M = Modele(f"balise_brume_{var}", mats("Wood", "Roof", "Stone", "Trim", "Glow", "Cloth"), 32)
    rng = M.rng
    if var == "a":
        M.points["lumiere"] = list(balise(M, (0, 0, 0), rng))
    elif var == "b":       # cairn : dalles empilées, lanterne posée, clochette sur une branche
        z = 0.0
        for i, (l, h) in enumerate(((3.8, 1.0), (3.2, 0.9), (2.7, 1.1), (2.3, 0.7), (1.9, 0.8))):
            M.met("Stone", bloc(rng, l, l * 0.85, h, 0.28, 0.16).place((rng.uniform(-.2, .2), rng.uniform(-.2, .2), z + h / 2), rng.uniform(0, 3), rng.uniform(-.04, .04)))
            z += h - 0.06
        lanterne(M, (0, 0, z + 0.98), 0.95)
        M.met("Wood", tube([(1.3, 0.3, 0), (1.7, 0.4, 3.4), (1.3, 0.2, 6.4), (0.4, -0.4, 7.6), (-0.8, -0.8, 7.7)], [0.26, 0.22, 0.18, 0.13, 0.08], 6))
        c = Modele("c", M.mats)
        cloche(c, "Trim", (0, 0, 0), 0.55, 0.9, n=12, bandes=False)
        M.met("Trim", c.piece("Trim").place((-0.6, -0.75, 7.3)))
        M.met("Cloth", brin(2.2, 0.32, 0.3, 4).va(Matrix.Translation((1.3, 0.2, 6.3)) @ Euler((math.pi, 0, 1)).to_matrix().to_4x4()))
        M.points["lumiere"] = [0, 0, z + 1]
    else:                  # corde à clochettes entre deux poteaux, 16 studs : porte de sentier
        for s in (-1, 1):
            M.met("Wood", tube([(s * 8, 0, 0), (s * 8.1, 0.1, 4), (s * 7.8, 0, 11.5)], [0.6, 0.5, 0.36], 7))
            for i in range(3):
                M.met("Stone", roche(rng, rng.uniform(0.8, 1.2), 0.7, 1).place((s * 8 + 0.9 * math.cos(2.1 * i), 0.9 * math.sin(2.1 * i), 0.3), i))
                M.met("Roof", boite((0.66, 1.7, 0.14)).place((s * 7.8 - 0.62 + i * 0.62, 0.6, 11.7), 0, -0.75), boite((0.66, 1.7, 0.14)).place((s * 7.8 - 0.62 + i * 0.62, -0.6, 11.7), 0, 0.75))
            lanterne(M, (s * 6.4, 0, 7.6), 0.8, chaine=1.3)
            M.met("Wood", tube([(s * 7.8, 0, 9.0), (s * 7.0, 0, 9.9), (s * 6.2, 0, 10.2)], 0.17, 5))
            M.points[f"lumiere_{'g' if s < 0 else 'd'}"] = [s * 6.4, 0, 7.6]
        P = pend((-7.8, 0, 11), (7.8, 0, 11), 1.7, 14)
        M.met("Cloth", tube(P, 0.08, 4))
        for i in range(1, 14):
            if i % 2:
                c = Modele("c", M.mats)
                q = 0.36 + 0.14 * math.sin(i * 2)
                cloche(c, "Trim", (0, 0, 0), q, q * 1.6, n=9, bandes=False)
                M.met("Trim", c.piece("Trim").place((P[i][0], 0, P[i][2] - 0.25)))
            else:
                M.met("Cloth", brin(rng.uniform(1.2, 2.2), 0.3, 0.2, 3).va(Matrix.Translation(P[i]) @ Euler((math.pi, 0, rng.uniform(0, 6))).to_matrix().to_4x4()))
    M.poser_au_sol()
    return M


# ------------------------------------------------------------------ Scierie noire

def grume(M, rng, a, b, r, n=9):
    """Tronc coupé : écorce, deux sections claires avec cernes, un ou deux chicots."""
    a, b = Vector(a), Vector(b)
    M.met("Trunk", tube([a, a.lerp(b, 0.35) + Vector((0, 0, rng.uniform(-.1, .1))), a.lerp(b, 0.7), b], [r * 1.04, r, r * 0.97, r * 0.92], n, False))
    d = (b - a).normalized()
    for p, s, q in ((a, -1, r * 1.0), (b, 1, r * 0.88)):
        m = tour([(q, -0.02), (q * 0.86, 0.06), (q * 0.55, 0.0), (q * 0.5, 0.07), (0.01, 0.03)], n)
        M.met("Accent", m.va(Matrix.Translation(p + d * s * 0.03) @ (d * s).to_track_quat("Z", "Y").to_matrix().to_4x4()))
    if rng.random() < 0.6:
        t, u = rng.uniform(0.2, 0.8), d.orthogonal().normalized()
        u = Matrix.Rotation(rng.uniform(0, TAU), 3, d) @ u
        p = a.lerp(b, t)
        M.met("Trunk", tube([p + u * r * 0.7, p + u * (r + rng.uniform(0.4, 0.9))], [r * 0.22, r * 0.16], 5))


def pile_grumes(M, rng, c, L, r, rangs, rz=0.0):
    x, y, z = c
    R = Matrix.Translation(c) @ Matrix.Rotation(rz, 4, "Z")
    for j in range(rangs):
        for i in range(rangs - j):
            q = r * rng.uniform(0.86, 1.08)
            yy = (i - (rangs - j - 1) / 2) * r * 2.02
            zz = r + j * r * 1.74
            dx = rng.uniform(-1.2, 1.2)
            grume(M, rng, R @ Vector((-L / 2 + dx, yy, zz)), R @ Vector((L / 2 + dx, yy, zz)), q)
    for s in (-1, 1):
        for t in (-1, 1):
            p = R @ Vector((s * L * 0.33, t * (rangs * r + 0.5), 0))
            M.met("Wood", rondin(rng, p, p + Vector((0, 0, r * rangs * 1.3)), 0.4, 0.3, 6, 2))
    M.col((x, y, z + r * rangs * 0.55), (L, rangs * 2 * r, r * rangs * 1.1), rz)
    M.col((x, y, z + r * rangs * 0.95), (L, rangs * r, r * rangs * 1.7), rz)


def pile_planches(M, rng, c, L, n, rz=0.0, larg=5):
    R = Matrix.Translation(c) @ Matrix.Rotation(rz, 4, "Z")
    z = 0.4
    for j in range(n):
        for x in (-L * 0.38, 0, L * 0.38):
            M.met("Wood", boite((0.35, larg * 1.02, 0.3)).place((x, 0, z)).va(R))
        z += 0.32
        for i in range(larg):
            M.met("Accent", planche(rng, L * rng.uniform(0.94, 1.02), 0.92, 0.34, 0).place((rng.uniform(-.4, .4), i - (larg - 1) / 2, z)).va(R))
        z += 0.32
    M.col((c[0], c[1], c[2] + z / 2), (L, larg, z), rz)


def roue_a_eau(M, c, R, larg, rng, nb=16):
    """Roue à augets, axe selon X."""
    T = Matrix.Translation(c) @ Matrix.Rotation(math.pi / 2, 4, "Y")
    N = Modele("r", M.mats)
    for s in (-1, 1):
        for r0, r1 in ((R - 1.7, R - 0.4),):
            for i in range(nb):
                a0, a1 = TAU * i / nb, TAU * (i + 1.02) / nb
                p = [(r0 * math.cos(a0), r0 * math.sin(a0)), (r1 * math.cos(a0), r1 * math.sin(a0)), (r1 * math.cos((a0 + a1) / 2) * 1.01, r1 * math.sin((a0 + a1) / 2) * 1.01), (r1 * math.cos(a1), r1 * math.sin(a1)), (r0 * math.cos(a1), r0 * math.sin(a1))]
                z = s * larg / 2
                V = [(x, y, z - 0.22) for x, y in p] + [(x, y, z + 0.22) for x, y in p]
                N.met("Wood", orienter(Maille(V, [(0, 1, 2, 3, 4), (9, 8, 7, 6, 5)] + [(k, k + 5, (k + 1) % 5 + 5, (k + 1) % 5) for k in range(5)])))
        for i in range(8):
            a = TAU * i / 8 + 0.12
            N.met("Wood", poutre((1.0 * math.cos(a), 1.0 * math.sin(a), s * larg * 0.42), ((R - 1) * math.cos(a), (R - 1) * math.sin(a), s * larg * 0.46), 0.62, 0.5, 0))
        N.met("Trim", tour([(2.1, -0.2), (2.2, 0), (2.1, 0.2), (1.3, 0.3), (0.01, 0.35)], 12).place((0, 0, s * (larg / 2 + 0.3)), 0, 0 if s > 0 else math.pi))
    for i in range(nb * 2):
        a = TAU * i / (nb * 2)
        N.met("Wood", boite((2.5, 0.22, larg - 0.3)).place(((R - 1.0) * math.cos(a), (R - 1.0) * math.sin(a), 0), a + 0.5))
    N.met("Wood", tour([(1.1, -larg / 2 - 2.6), (1.15, 0), (1.1, larg / 2 + 5)], 10))
    for k in N.g:
        M.met(k, N.piece(k).va(T))


def scierie_noire():
    M = Modele("scierie_noire", mats("Roof", "Stone", "Trim", "Trunk", "Accent", Wood=NOIR), 32)
    M.mats["Roof"] = ((70, 68, 62), "Wood", "bois")
    rng = M.rng
    L, W, ZS, ZE, ZF = 48.0, 26.0, 2.0, 16.0, 31.0
    xs = np.linspace(-L / 2, L / 2, 6)
    # soubassement de pierre et plancher
    for a, b in (((-L / 2 - 1, W / 2 + 1), (-L / 2 - 1, -W / 2 - 1)), ((L / 2 + 1, -W / 2 - 1), (L / 2 + 1, W / 2 + 1)), ((-L / 2 - 1, -W / 2 - 1), (L / 2 + 1, -W / 2 - 1)), ((L / 2 + 1, W / 2 + 1), (-L / 2 - 1, W / 2 + 1))):
        mur(M, droit(a, b), 1.9, 1.4, coeur="Stone", pierres=("Stone",), rang=(0.9, 1.1), long_=(2.4, 4.8), faces=(1,), pas=2)
    k = int((L + 1.5) / 1.5)
    for i in range(k):
        M.met("Wood", planche(rng, W + 1.4, 1.42, 0.4).place((-L / 2 - 0.4 + (i + 0.5) * (L + 0.8) / k, 0, ZS - 0.2), math.pi / 2))
    M.col((0, 0, ZS / 2), (L + 2, W + 2, ZS))
    # fermes, poteaux, liens
    for i, x in enumerate(xs):
        for y in (-W / 2, W / 2):
            M.met("Wood", poutre((x, y, ZS), (x, y, ZE), 1.3, 1.3, 0.18))
            M.col((x, y, 9), (1.4, 1.4, 14))
            for s in (-1, 1):
                if -L / 2 <= x + s * 3 <= L / 2:
                    M.met("Wood", poutre((x, y, ZE - 4), (x + s * 3.2, y, ZE - 0.4), 0.55, 0.6, 0))
        M.met("Wood", poutre((x, -W / 2 - 1, ZE + 0.2), (x, W / 2 + 1, ZE + 0.2), 1.1, 1.3, 0.15), poutre((x, 0, ZE), (x, 0, ZF - 0.6), 0.9, 0.9, 0))
        for s in (-1, 1):
            M.met("Wood", poutre((x, s * (W / 2 + 2.6), ZE - 2.0), (x, 0, ZF - 0.2), 0.9, 1.0, 0.1), poutre((x, 0, ZE + 5), (x, s * W * 0.3, ZE + 7.4), 0.55, 0.6, 0))
    for y in (-W / 2, W / 2):
        M.met("Wood", poutre((-L / 2 - 2, y, ZE), (L / 2 + 2, y, ZE), 1.1, 1.1, 0.12))
    # murs : arrière et pignon ouest en planches verticales disjointes, façade à demi ouverte
    def bardage(a, b, z0, z1, p, manque=0.05):
        a, b = Vector((*a, 0)), Vector((*b, 0))
        d = b - a
        n = int(d.length / 1.35)
        for i in range(n):
            if rng.random() < manque:
                continue
            q = a + d * ((i + 0.5) / n)
            h = z1(i / n) if callable(z1) else z1
            zb = z0 + rng.uniform(0, 0.4)
            M.met(p, boite((1.25, 0.26, h - zb + rng.uniform(-.3, .3))).place((q.x, q.y, (zb + h) / 2), math.atan2(d.y, d.x), rng.uniform(-.01, .01), rng.uniform(-.012, .012)))
    pig = lambda u: ZE - 1 + (ZF - ZE + 1) * (1 - abs(2 * u - 1))  # noqa: E731
    bardage((L / 2, W / 2 + 0.5), (-L / 2, W / 2 + 0.5), ZS, ZE, "Wood")
    bardage((-L / 2 - 0.5, W / 2), (-L / 2 - 0.5, -W / 2), ZS, pig, "Wood", 0.04)
    bardage((L / 2 + 0.5, -W / 2), (L / 2 + 0.5, W / 2), ZE - 1.0, pig, "Wood", 0.06)
    bardage((-L / 2, -W / 2 - 0.5), (-L / 2 + 9.4, -W / 2 - 0.5), ZS, ZE, "Wood")
    M.col((0, W / 2 + 0.5, 9), (L, 0.8, 14)), M.col((-L / 2 - 0.5, 0, 9), (0.8, W, 14)), M.col((-L / 2 + 4.7, -W / 2 - 0.5, 9), (9.4, 0.8, 14))
    # toit : grand pan raide, un trou à l'arrière
    for s in (-1, 1):
        X = L / 2 + 3.4
        a, b, c = (-X, -W / 2 - 3.4, ZE - 2.4), (X, -W / 2 - 3.4, ZE - 2.4), (-X, 0, ZF + 0.6)
        if s > 0:
            a, b, c = (X, W / 2 + 3.4, ZE - 2.4), (-X, W / 2 + 3.4, ZE - 2.4), (X, 0, ZF + 0.6)
        trou = (lambda u, v: ((u - 0.7) / 0.1) ** 2 + ((v - 0.5) / 0.2) ** 2 > 1 + 0.4 * math.sin(u * 60)) if s > 0 else (lambda u, v: True)
        bardeaux(M, ("Roof",), a, b, c, rng, 2.3, (1.6, 3.0), 0.3, lambda u, v: trou(u, v) and rng.random() > 0.02)  # noqa: B023
        for t in (0.2, 0.5, 0.8):
            y, z = s * (W / 2 + 2.6) * (1 - t), ZE - 2.0 + (ZF - ZE + 1.8) * t - 0.2
            M.met("Wood", poutre((-X + 0.4, y, z), (X - 0.4, y, z), 0.5, 0.6, 0))
    M.met("Wood", poutre((-L / 2 - 4.4, 0, ZF + 0.6), (L / 2 + 4.4, 0, ZF + 0.6), 0.9, 0.9, 0.15))
    for s in (-1, 1):
        for t in (-1, 1):
            M.met("Wood", poutre((s * (L / 2 + 3.5), t * (W / 2 + 4), ZE - 3.2), (s * (L / 2 + 3.5), -t * 1.6, ZF + 2.6), 0.5, 0.9, 0.1))
    # scie à cadre : châssis coulissant, lame dentée, bielle
    sx, sy = 4.0, -2.0
    for y in (sy - 3.4, sy + 3.4):
        M.met("Wood", poutre((sx, y, ZS), (sx, y, ZE + 0.4), 1.2, 1.2, 0.15))
        M.met("Wood", poutre((sx, y - 0.0, ZS), (sx + 3.6, y, ZS), 0.9, 0.9, 0.1), poutre((sx + 3.4, y, ZS + 0.3), (sx + 0.4, y, ZS + 6), 0.6, 0.6, 0))
    for z in (5.0, 13.2):
        M.met("Wood", poutre((sx, sy - 2.7, z), (sx, sy + 2.7, z), 0.8, 1.0, 0.12))
    for y in (sy - 2.5, sy + 2.5):
        M.met("Wood", poutre((sx, y, 4.6), (sx, y, 13.6), 0.55, 0.6, 0))
    n = 22
    V, F = [], []
    for i in range(n + 1):
        z = 5.2 + 7.8 * i / n
        for dx, dy in ((0.65, -0.05), (0.65, 0.05), (-0.45 - (0.35 if i % 2 else 0), 0.0)):
            V.append((sx + dx, sy + dy, z))
    for i in range(n):
        for j in range(3):
            F.append((3 * i + j, 3 * i + (j + 1) % 3, 3 * i + 3 + (j + 1) % 3, 3 * i + 3 + j))
    M.met("Trim", Maille(V, F + [f[::-1] for f in F]))
    M.col((sx, sy, 9), (1.4, 8, 14))
    # chariot sur rails et grume entamée ; planches qui sortent
    for y in (sy - 1.5, sy + 1.5):
        M.met("Trim", poutre((-20, y, ZS + 0.25), (21, y, ZS + 0.25), 0.22, 0.3, 0))
    M.met("Wood", poutre((-17, sy - 1.5, ZS + 0.9), (3, sy - 1.5, ZS + 0.9), 0.6, 0.6, 0), poutre((-17, sy + 1.5, ZS + 0.9), (3, sy + 1.5, ZS + 0.9), 0.6, 0.6, 0))
    for x in (-15, -8, 0.5):
        M.met("Wood", poutre((x, sy - 2, ZS + 1.4), (x, sy + 2, ZS + 1.4), 0.8, 0.6, 0.08))
        for s in (-1, 1):
            M.met("Trim", tour([(0.01, -0.12), (0.5, -0.12), (0.5, 0.12), (0.01, 0.12)], 10).place((x, sy + s * 1.5, ZS + 0.75), 0, math.pi / 2), tube([(x, sy + s * 1.5, ZS + 1.6), (x, sy + s * 1.35, ZS + 3.2), (x, sy + s * 0.9, ZS + 3.6)], 0.12, 5))
    grume(M, rng, (-17, sy, ZS + 3.0), (sx - 0.6, sy, ZS + 3.0), 1.55, 14)
    for i in range(3):
        M.met("Accent", planche(rng, 13, 0.32, 2.4, 0).place((sx + 7.4, sy - 0.8 + i * 0.75, ZS + 3.0), rng.uniform(-.015, .015)))
    for x in (9, 15):
        M.met("Wood", poutre((x, sy - 2, ZS), (x, sy - 2, ZS + 1.8), 0.6), poutre((x, sy + 2, ZS), (x, sy + 2, ZS + 1.8), 0.6), poutre((x, sy - 2.4, ZS + 1.6), (x, sy + 2.4, ZS + 1.6), 0.6))
    M.col((-7, sy, ZS + 2.3), (20, 3.6, 4.6)), M.col((12, sy, ZS + 2), (14, 3.4, 4))
    # arbre de transmission, roue dentée, manivelle
    wx, wz = L / 2 + 7.0, 12.5
    roue_a_eau(M, (wx, 4.0, wz), 12.4, 5.4, rng)
    M.met("Wood", poutre((sx + 2, 4.0, wz), (L / 2 + 4, 4.0, wz), 1.5, 1.5, 0.35))
    M.met("Wood", tour([(0.01, -0.45), (4.2, -0.45), (4.2, 0.45), (0.01, 0.45)], 24, lambda t, z: 1 - 0.09 * (np.arange(len(t)) % 2)).place((sx + 6, 4.0, wz), 0, 0, math.pi / 2))
    M.met("Trim", tour([(0.9, -0.6), (1.2, -0.5), (1.2, 0.5), (0.9, 0.6)], 12).place((sx + 6, 4.0, wz), 0, 0, math.pi / 2))
    M.met("Trim", tube([(sx + 2, 4.0, wz), (sx + 0.6, 4.0, wz), (sx + 0.6, 2.2, wz + 0.9), (sx + 0.6, sy + 1.2, 13.4)], 0.24, 6))
    M.met("Wood", poutre((L / 2 + 12.6, 4.0, 0), (L / 2 + 12.6, 4.0, wz - 0.6), 1.6, 1.6, 0.2), poutre((L / 2 + 12.6, -1.5, 0.5), (L / 2 + 12.6, 3.6, wz - 2.4), 0.8, 0.8, 0.1), poutre((L / 2 + 12.6, 9.5, 0.5), (L / 2 + 12.6, 4.4, wz - 2.4), 0.8, 0.8, 0.1))
    M.col((wx, 4, wz), (6, 24, 24))
    # canal de bois sur chevalets, qui vient de l'amont (+Y)
    zc = wz + 13.4
    for i, y in enumerate((6, 16, 26, 36)):
        z = zc + i * 0.35
        for s in (-1, 1):
            M.met("Wood", poutre((wx + s * 3.6, y, 0), (wx + s * 1.9, y, z - 0.4), 0.8, 0.8, 0.1))
        M.met("Wood", poutre((wx - 3, y, z - 0.6), (wx + 3, y, z - 0.6), 0.7, 0.8, 0.1), poutre((wx - 3.4, y, 4), (wx + 2.6, y, z * 0.62), 0.4, 0.5, 0), poutre((wx + 3.4, y, 4), (wx - 2.6, y, z * 0.62), 0.4, 0.5, 0))
        if y < 36:
            c0, c1 = (y - 3 if i == 0 else y), y + 10
            z0, z1 = z, z + 0.35
            for dx, dz, w, h in ((0, 0, 3.6, 0.3), (-1.8, 1.0, 0.3, 2.2), (1.8, 1.0, 0.3, 2.2)):
                M.met("Wood", poutre((wx + dx, c0, z0 + dz), (wx + dx, c1, z1 + dz), w, h, 0))
    M.points["chute_eau"] = [wx, 2.6, zc]
    # dehors : grumes, planches, rampe, grue, sciure, hampe du lieu à tenir
    pile_grumes(M, rng, (-15, -W / 2 - 15, 0), 24, 1.7, 4, 0.05)
    pile_grumes(M, rng, (-L / 2 - 13, 4, 0), 20, 1.5, 3, math.pi / 2 - 0.08)
    pile_planches(M, rng, (15, -W / 2 - 9, 0), 14, 6, 0.04)
    pile_planches(M, rng, (17, -W / 2 - 17, 0), 14, 4, -0.1)
    pile_planches(M, rng, (-17, 8.6, ZS), 12, 4)
    for i in range(6):       # rampe d'accès
        M.met("Wood", planche(rng, 9.4, 1.5, 0.4).place((0.5, -W / 2 - 1.6 - i * 1.4, ZS - 0.25 - i * 0.3), 0, 0.21))
    M.rampe((0.5, -W / 2 - 10.2, 0), (0.5, -W / 2 - 0.6, ZS), 9.4, 1)
    P = np.empty((14, 18, 3))
    for j in range(14):
        for i in range(18):
            r, a = 5.6 * (1 - j / 13), TAU * i / 18
            P[j, i] = ((r + 0.4 * math.sin(3 * a)) * math.cos(a) * 1.3, (r + 0.3 * math.sin(2 * a)) * math.sin(a), 3.4 * (j / 13) ** 0.8)
    M.met("Accent", grille_maille(P, True).bruite(0.25, 1.6, 3).couper(0).place((6, -W / 2 - 5.4, 0)).alleger(260))
    M.met("Accent", grille_maille(P, True).bruite(0.2, 1.4, 5).couper(0).place((sx + 0.8, sy, ZS), e=(0.5, 0.55, 0.45)).alleger(140))
    gx, gy = -30, -W / 2 - 12
    M.met("Wood", poutre((gx, gy, 0), (gx, gy, 20), 1.5, 1.5, 0.2), poutre((gx - 4, gy, 18.6), (gx + 13, gy, 21.6), 1.0, 1.2, 0.15), poutre((gx, gy, 10), (gx + 8, gy, 20), 0.8, 0.8, 0.1), poutre((gx - 3.4, gy - 3.4, 0.2), (gx, gy, 6), 0.7, 0.7, 0), poutre((gx - 3.4, gy + 3.4, 0.2), (gx, gy, 6), 0.7, 0.7, 0))
    M.met("Trim", corde([(gx + 12.6, gy, 21), (gx + 12.6, gy, 10.8)], 0.13), corde([(gx + 12.6, gy, 21.3), (gx - 3.8, gy, 18.6), (gx - 1, gy, 3.2)], 0.12), tube([(gx + 11.2, gy, 8.2), (gx + 11.6, gy, 9.8), (gx + 12.6, gy, 10.8), (gx + 13.6, gy, 9.8), (gx + 14, gy, 8.2)], 0.16, 5))
    M.met("Trim", tour([(0.6, -1), (0.75, -0.9), (0.75, 0.9), (0.6, 1)], 10).place((gx - 1, gy, 3.2), 0, math.pi / 2))
    M.col((gx, gy, 10), (2, 2, 20))
    M.met("Wood", rondin(rng, (L / 2 - 2, -W / 2 - 4.4, 0), (L / 2 - 2, -W / 2 - 4.4, 34), 0.5, 0.3, 7, 5), poutre((L / 2 - 2.2, -W / 2 - 4.4, 31.5), (L / 2 + 4.6, -W / 2 - 4.4, 31.5), 0.3, 0.3, 0))
    # outils : passe-partout au mur, haches, crochets
    for x in (-19, -12):
        m = np.array([(i * 0.5 - 3, 0, (0.55 if i % 2 else 0.2) - 0.02 * (i - 6) ** 2) for i in range(13)])
        V = np.concatenate([m, m * (1, 1, 0) + (0, 0, 1.6)])
        F = [(i, i + 1, i + 14, i + 13) for i in range(12)]
        M.met("Trim", Maille(V, F + [f[::-1] for f in F]).place((x, W / 2 - 0.1, 7)))
    M.points.update(depart=[0.5, -W / 2 - 24, 0], acces_scie=[-1, -8, ZS], lame=[sx, sy, 9], drapeau=[L / 2 + 1.3, -W / 2 - 4.4, 31.4], acces_reserve=[-10, 5, ZS], pnj_scieur=[-3, -6, ZS], lumiere_1=[-6, 0, 14], lumiere_2=[12, 0, 14], roue=[wx, 4.0, wz])
    M.info["animation"] = dict(roue="axe X, centre `roue`, 4 tours par minute (pièces fondues : pour l'animer, utiliser scierie_roue)")
    plafonner(M)
    M.poser_au_sol()
    return M


# ------------------------------------------------------------------ Souche de l'Apprentie

def lame_apprentie(M, T, k=1.0):
    """Petite épée courte, bien faite, garde un peu de travers. Gravée « Y. » sur le talon."""
    n = 14
    V, F = [], []
    for i in range(n + 1):
        t = i / n
        w = 0.34 * (1 - 0.25 * t) if t < 0.8 else 0.34 * 0.8 * (1 - (t - 0.8) / 0.2) ** 0.7 + 0.001
        z = -3.6 * t
        for x, y in ((-w, 0), (-w * 0.45, 0.085), (0, 0.05), (w * 0.45, 0.085), (w, 0), (w * 0.45, -0.085), (0, -0.05), (-w * 0.45, -0.085)):
            V.append((x, y, z))
    for i in range(n):
        for j in range(8):
            F.append((8 * i + j, 8 * i + (j + 1) % 8, 8 * i + 8 + (j + 1) % 8, 8 * i + 8 + j))
    q = [Maille(V, F),
         tube([(-0.95, 0, 0.18), (-0.6, 0, 0.02), (0, 0, 0.06), (0.62, 0, 0.0), (0.92, 0, -0.12)], [0.1, 0.12, 0.17, 0.12, 0.09], 8),
         tour([(0.01, 1.42), (0.2, 1.46), (0.27, 1.62), (0.2, 1.8), (0.01, 1.84)], 10)]
    for a, b in (((-0.12, -0.62), (0, -0.8)), ((0.12, -0.62), (0, -0.8)), ((0, -0.8), (0, -1.0))):
        q.append(poutre((a[0], -0.09, a[1]), (b[0], -0.09, b[1]), 0.05, 0.045, 0))
    q.append(boite((0.06, 0.05, 0.06)).place((0.11, -0.09, -0.98)))
    M.met("Trim", *(m.va(T) for m in q))
    M.met("Cloth", tube([(0, 0, 0.1), (0, 0, 0.8), (0, 0, 1.45)], [0.14, 0.17, 0.13], 8).va(T), *(tour([(0.17, -0.05), (0.2, 0), (0.17, 0.05)], 8).place((0, 0, z), 0, 0.2).va(T) for z in np.linspace(0.25, 1.3, 7)))


def souche_apprentie():
    M = Modele("souche_apprentie", mats("Trunk", "Wood", "Trim", "Moss", "Glow", "Cloth"), 40)
    M.mats["Wood"] = ((172, 142, 104), "Wood", "bois")
    rng = M.rng
    R, H = 13.0, 12.0
    rac = [(0.35, 1.0), (1.35, 0.8), (2.2, 1.15), (3.2, 0.9), (4.15, 1.2), (4.95, 0.85), (5.8, 1.1)]
    n, nz = 150, 44

    def bord(a):          # haut brisé : plateau devant (-Y), longue esquille derrière
        a = np.asarray(a)
        return H + 10.5 * np.exp(-(np.angle(np.exp(1j * (a - 1.75))) / 0.55) ** 2) + 3.2 * np.exp(-(np.angle(np.exp(1j * (a - 0.55))) / 0.3) ** 2) + 0.55 * np.sin(a * 17) * np.exp(-(np.angle(np.exp(1j * (a - 1.6))) / 1.0) ** 2)

    def rayon(a, z):
        r = R * (0.9 + 0.12 * np.exp(-z / 6))
        for c, f in rac:
            d = np.angle(np.exp(1j * (a - c)))
            r = r + f * (9.5 * np.exp(-z / 2.6) * np.exp(-(d / 0.17) ** 2) + 1.4 * np.exp(-z / 9) * np.exp(-(d / 0.24) ** 2))
        return r + 0.28 * np.sin(a * 23 + 0.4 * np.sin(z * 0.5)) + 0.16 * np.sin(a * 41 + z * 0.3)
    A = np.arange(n) * TAU / n
    t = np.linspace(0, 1, nz) ** 1.4
    P = np.empty((nz, n, 3))
    for j in range(nz):
        z = bord(A) * t[j]
        r = rayon(A, z)
        P[j] = np.stack([r * np.cos(A), r * np.sin(A), z], 1)
    # creux (terrier) sur le côté
    ec = grille_maille(P, True).bruite(0.45, 3.0, 4)
    M.met("Trunk", ec.alleger(6200))
    # dessus : cernes, bord d'aubier, cœur creusé
    nr = 22
    P = np.empty((nr, n, 3))
    for j in range(nr):
        k = 1 - j / (nr - 1)
        zz = np.where(k > 0.75, H + (bord(A) - H) * ((k - 0.75) / 0.25) ** 1.7, H)
        r = rayon(A, np.minimum(zz, H + 0.0)) * k * np.where(k > 0.98, 0.985, 0.97)
        P[j] = np.stack([r * np.cos(A), r * np.sin(A), zz + 0.16 * math.sin(j * 2.6) * (k < 0.8) - 1.3 * np.exp(-((r * np.cos(A) - 4) / 3) ** 2 - ((r * np.sin(A) - 3) / 2.4) ** 2)], 1)
    M.met("Wood", grille_maille(P, True).bruite(0.12, 1.6, 8).alleger(2600))
    for i in range(9):        # fentes du cœur, esquilles dressées
        a = rng.uniform(1.0, 2.6)
        r = R * rng.uniform(0.62, 0.86)
        h = rng.uniform(2, 6)
        M.met("Wood", tube([(r * math.cos(a), r * math.sin(a), H - 0.4), (r * math.cos(a) * 1.02, r * math.sin(a) * 1.02, H + h * 0.6), (r * math.cos(a) * 1.05, r * math.sin(a) * 1.05, H + h)], [0.7, 0.45, 0.03], 5))
    # racines qui courent au loin ; l'une d'elles sert de rampe jusqu'au plateau
    for i, (a, f) in enumerate(rac):
        d = np.array([math.cos(a), math.sin(a)])
        s = np.array([-d[1], d[0]])
        w = rng.uniform(-3, 3)
        Q = [np.append(d * q + s * w * ((q - 14) / 16) ** 2, z) for q, z in ((14, 3.4), (19, 2.0), (25, 1.0), (31, 0.5), (36, -0.4))]
        M.met("Trunk", tube(Q, [2.4 * f, 1.7 * f, 1.15 * f, 0.7, 0.3], 9).bruite(0.25, 1.8, 20 + i))
    a = 4.15 + 0.42                 # rampe
    d, s = np.array([math.cos(a), math.sin(a)]), np.array([-math.sin(a), math.cos(a)])
    Q = [np.append(d * q + s * w, z) for q, w, z in ((10.0, 0.3, H - 1.9), (13.4, 0.1, H - 2.4), (18, 0.4, 7.0), (23, 1.4, 3.8), (28, 2.9, 1.0), (33, 5, -0.8))]
    M.met("Trunk", tube(Q, [1.5, 2.0, 2.2, 2.1, 1.9, 1.3], 12, plat=1.0).bruite(0.25, 2.2, 31))
    for p, q in zip(Q[1:-1], Q[2:]):
        M.rampe((p[0], p[1], p[2] + 1.9), (q[0], q[1], max(0.0, q[2] + 1.9 - 0.3 * (q[2] < 0))), 3.2, 1)
    M.rampe((Q[1][0], Q[1][1], Q[1][2] + 1.9), (d[0] * 9.5, d[1] * 9.5, H), 3.4, 1)
    M.col((0, 0, H / 2 - 0.05), (17, 17, H)), M.col((0, 0, H / 2 - 0.05), (17, 17, H), math.pi / 4)
    M.col((-2.2, 11, H + 4), (12, 2, 9), 0.15)
    # la lame, plantée près du bord, qu'on voit depuis la rampe
    lx, ly = -2.6, -5.2
    T = Matrix.Translation((lx, ly, H + 2.3)) @ Euler((0.16, -0.2, 0.5)).to_matrix().to_4x4() @ Matrix.Scale(1.15, 4)
    lame_apprentie(M, T)
    M.met("Wood", *(brin(0.8, 0.3, 0.2, 1).place((lx - 0.7 + 0.13 * i, ly - 0.2 + 0.05 * i, H - 0.1), i) for i in range(6)))
    # rejet : la souche n'est pas morte
    rj = [(5.4, 5.6, H - 0.4), (5.9, 6.0, H + 3), (5.6, 5.4, H + 6.2), (6.2, 5.8, H + 9.4)]
    M.met("Trunk", tube(rj, [0.34, 0.26, 0.17, 0.05], 6))
    for i in range(46):
        k = rng.uniform(0.35, 1.0)
        p = np.array(rj[1]) * (1 - k) + np.array(rj[3]) * k + np.array([rng.gauss(0, 0.8), rng.gauss(0, 0.8), rng.gauss(0, 0.5)])
        M.met("Moss", feuille(rng.uniform(0.7, 1.1), 0.55, 0.2, 0.3).place(p, rng.uniform(0, 6), rng.uniform(-.5, .5), rng.uniform(-.4, .4)))
    # champignons en console, rubans blancs, lucioles
    for i in range(15):
        a = rng.choice((3.7, 4.0, 5.2, 5.5, 0.1, 2.9)) + rng.uniform(-.14, .14)
        z = rng.uniform(2.5, 10)
        r = rayon(np.array(a), z) - 0.25
        q = rng.uniform(0.7, 1.7)
        M.met("Wood", tour([(0.01, -0.12), (0.8, -0.1), (1.0, 0.05), (0.85, 0.2), (0.4, 0.36), (0.01, 0.4)], 11).place((r * math.cos(a), r * math.sin(a), z), rng.uniform(0, 3), 0, 0, q))
    for i, (a, h) in enumerate(((1.45, 19), (2.1, 15.5))):
        r = R * 0.98
        for k in range(2):
            M.met("Cloth", brin(rng.uniform(3, 4.4), 0.5, 0.35, 5).va(Matrix.Translation((r * math.cos(a), r * math.sin(a), h - 2)) @ Euler((math.pi, 0, a + 0.5 * k)).to_matrix().to_4x4()))
    for i in range(22):
        a, r = rng.uniform(0, TAU), rng.uniform(8, 26)
        M.met("Glow", tour([(0.01, -0.13), (0.11, 0), (0.01, 0.13)], 4).place((r * math.cos(a), r * math.sin(a), rng.uniform(1.5, 17))))
    mousse(M, ("Trunk",), 0.42, 0.12, 5, 0.14, 4600)
    for _ in range(60):
        a, r = rng.uniform(0, TAU), rng.uniform(14, 28)
        touffe(M, "Moss", (r * math.cos(a), r * math.sin(a), 0), rng, 4, (1, 2.4))
    M.points.update(depart=[float(d[0] * 40 + s[0] * 7), float(d[1] * 40 + s[1] * 7), 0], lame=[lx, ly, H + 1.4], acces_lame=[lx + 1, ly - 0.5, H], lueur=[0, 0, H + 6])
    plafonner(M)
    M.g = {p: [m for m in (q.couper(-0.6) for q in l) if m.F] for p, l in M.g.items()}
    M.info["niveau_sol"] = round(float(M.poser_au_sol()), 2)
    return M


def scierie_roue():
    """La roue seule, à poser au point `roue` de la scierie quand on veut l'animer."""
    M = Modele("scierie_roue", mats("Trim", Wood=NOIR), 32)
    roue_a_eau(M, (0, 0, 0), 12.4, 5.4, M.rng)
    M.info["ancrage"] = "centre de l'axe (pas la base)"
    M.info["repere_de"] = "scierie_noire_roue"
    return M


def lot_sylve(only):
    L = [("relais_cloches_brume", relais_cloches, "Halte de la Route de la Sylve, à (-350, -6290). Façade vers -Y.", "unique"),
         ("balise_brume_a", lambda: balise_seule("a"), "Poteau de sentier : lanterne à lucioles et clochette. Une tous les 60 à 90 studs.", "répété"),
         ("balise_brume_b", lambda: balise_seule("b"), "Cairn à lanterne, aux tournants.", "répété"),
         ("balise_brume_c", lambda: balise_seule("c"), "Porte de sentier : corde à clochettes entre deux poteaux, passage de 14 studs.", "répété"),
         ("scierie_noire", scierie_noire, "Lieu à tenir, à (-100, -13190). Façade ouverte vers -Y, canal qui arrive de +Y ; hampe vide pour le drapeau de guilde.", "unique"),
         ("souche_apprentie", souche_apprentie, "Secret, à (-3260, -9320). Racine en rampe jusqu'au plateau, petite lame gravée « Y. ». Ne pas l'annoncer sur la carte.", "unique")]
    for nom, fn, note, usage in L:
        if not only or nom in only:
            vider()
            exporter(fn(), SYLVE, note, usage=usage)


LOTS = {"sylve": lot_sylve}
