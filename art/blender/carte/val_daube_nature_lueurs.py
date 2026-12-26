"""Champ des Lueurs : huit modules posables séparément (pierres levées, autel, lanternes tombées, passerelles basses, fleurs)."""
from val_daube_nature_batir import *  # noqa: F401,F403
from val_daube_nature_colosse import mousse

PRE = ["prairie_vallonnee", "bocage_agricole"]
P_ = {
    "Stone": ((150, 148, 136), "Limestone", "pierre_lisse"), "RockB": ((112, 110, 102), "Limestone", "pierre_lisse"), "Moss": ((112, 122, 72), "Grass", "gazon"),
    "Wood": ((126, 108, 86), "Wood", "bois"), "Trim": ((84, 78, 74), "Metal", "metal_martele"), "Paper": ((206, 184, 140), "SmoothPlastic", None),
    "Glow": ((158, 102, 46), "Neon", None), "Accent": ((150, 78, 60), "Fabric", None), "Cloth": ((214, 202, 176), "Fabric", None),
    "Foliage_A": ((84, 108, 62), "Grass", None), "Fleur_A": ((122, 96, 50), "Neon", None), "Fleur_B": ((66, 82, 112), "Neon", None),
}
TERRE_ = 2.5     # profondeur enterrée, la même pour tous les modules


def dg(a):
    return math.radians(a)


def modele(nom, *pieces):
    M = Modele(nom, {p: P_[p] for p in pieces}, 32)
    M.strict = True
    return M


def finir(M, **info):
    """Enterre 2,5 studs, plafonne et note le niveau du sol."""
    plafonner(M)
    M.decaler(TERRE_)
    bas = float(M.bornes()[0][2])
    for l in M.g.values():
        for m in l:
            m.V[:, 2] = np.maximum(m.V[:, 2], 0.0) if bas < 0 else m.V[:, 2]
    if bas > 0.01:
        M.decaler(-bas)
    M.info["niveau_sol"] = round(TERRE_ - max(bas, 0), 2)
    M.info.update(info)
    return M


def trancher(m, z, n):
    """Coupe tout ce qui dépasse un plan incliné et referme la cassure."""
    bm = bmesh.new()
    vs = [bm.verts.new(p) for p in m.V]
    for f in m.F:
        try:
            bm.faces.new([vs[i] for i in f])
        except ValueError:
            pass
    c = bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(0, 0, z), plane_no=Vector(n).normalized(), clear_outer=True)
    bmesh.ops.holes_fill(bm, edges=[e for e in c["geom_cut"] if isinstance(e, bmesh.types.BMEdge)], sides=0)
    bm.verts.index_update()
    r = Maille([tuple(v.co) for v in bm.verts], [tuple(v.index for v in f.verts) for f in bm.faces])
    bm.free()
    return r


def menhir(M, p, h, rx, ry, rng, rz=0.0, penche=(0.0, 0.0), piece="Stone", gravure=True, coupe=None, nuance=0.0):
    """Pierre levée dressée à la main : pans, arêtes usées, éclats, cannelures d'eau, cercles gravés sur la face -Y."""
    sd = rng.randrange(999)
    tors = rng.uniform(-.25, .25)
    m = fourreau([(-3.2, rx * 1.02, ry * 1.05, 0, 0), (0.0, rx * 1.05, ry * 1.08, 0, 0), (h * 0.32, rx, ry, 0.03 * h * tors, 0), (h * 0.66, rx * 0.86, ry * 0.9, 0.05 * h * tors, 0.0),
                  (h * 0.88, rx * 0.68, ry * 0.76, 0.09 * h * tors, 0.05), (h * 0.97, rx * 0.42, ry * 0.52, 0.12 * h * tors, 0.05), (h, rx * 0.12, ry * 0.2, 0.13 * h * tors, 0.05)],
                 28, max(18, int(h * 1.7)), 3.4)
    for _ in range(9):            # pans taillés
        a = rng.uniform(0, TAU)
        d = np.array([math.cos(a) * 1.0, math.sin(a), rng.uniform(-.12, .35)])
        d /= np.linalg.norm(d)
        k = m.V @ d
        lim = np.quantile(k, rng.uniform(0.74, 0.92))
        m.V = m.V - d * (np.clip(k - lim, 0, None) * 0.85)[:, None]
    m.bruite(0.26, 4.5, sd, 3).eclats(0.38, 3.2, sd + 3, 0.3)
    haut = m.V[:, 2] > h * 0.6
    a = np.arctan2(m.V[:, 1], m.V[:, 0])
    m.V[:, :2] *= (1 - 0.07 * haut * np.clip(np.sin(a * 9 + sd), 0, 1) * lisse(h * 0.6, h, m.V[:, 2]))[:, None]
    if coupe:                     # sommet brisé
        for dz, k in ((0.0, 0.35), (0.35, -0.6), (0.2, 0.15)):
            m = trancher(m, h * coupe + dz, (k + rng.uniform(-.15, .15), rng.uniform(-.35, .35), 1.0))
    m.refaire(0.16, 90 * h if not coupe else 100 * h * coupe)
    pose = Matrix.Translation(p) @ Euler((dg(penche[0]), dg(penche[1]), rz)).to_matrix().to_4x4()
    bvh = m.bvh()
    if gravure:
        def projette(x, z):
            q = bvh.ray_cast(Vector((x, -ry * 3, z)), Vector((0, 1, 0)))
            return q[0]
        zc = h * 0.62
        for r, creux in ((0.5, 1.0), (1.0, 1.0), (1.5, 0.78)):      # trois cercles, le dernier ouvert
            r *= rx * 0.36
            A = np.linspace(dg(-90 + 180 * (1 - creux)), dg(-90 + 360 * creux + 180 * (1 - creux)), 22)
            Q = [projette(r * math.cos(t), zc + r * math.sin(t)) for t in A]
            if all(Q):
                M.met("Glow", tube([tuple(q - Vector((0, -0.015, 0))) for q in Q], 0.055, 5).va(pose))
        Q = [projette(0.05 * math.sin(z * 2), z) for z in np.linspace(zc - rx * 0.62, h * 0.14, 9)]      # trait qui descend
        if all(Q):
            M.met("Glow", tube([tuple(q) for q in Q], lambda t: 0.055 * (1 - 0.6 * t), 5).va(pose))
    M.met(piece, m.va(pose))
    zz = h * (coupe or 0.93)
    M.colm(pose @ Matrix.Translation((0.02 * h * tors, 0, zz * 0.32 - 1)), (rx * 1.95, ry * 1.95, zz * 0.64 + 2))
    if not coupe or coupe > 0.6:
        M.colm(pose @ Matrix.Translation((0.07 * h * tors, 0, zz * 0.82)), (rx * 1.5, ry * 1.55, zz * 0.36))
    return m


def calage(M, p, r, n, rng):
    """Petites pierres de calage au pied."""
    for i in range(n):
        a = TAU * (i + rng.random() * 0.6) / n
        q = rng.uniform(0.45, 1.0)
        M.met(rng.choice(("Stone", "RockB")), roche(rng, q, 0.7, 1, 0.3).place((p[0] + r * math.cos(a), p[1] + r * math.sin(a), p[2] + q * 0.12), rng.uniform(0, 6)))


def lampion(M, c, rng, s=1.0, allume=True, incline=(0.0, 0.0), rz=0.0, nom=True, creve=False):
    """Lanterne de la fête : six montants de bois cintrés, papier, chapeau, anse, étiquette de bois (vierge : le texte vient du jeu). c = dessous."""
    pose = Matrix.Translation(c) @ Euler((dg(incline[0]), dg(incline[1]), rz)).to_matrix().to_4x4() @ Matrix.Scale(s, 4)
    pr = [(0.40, 0.18), (0.60, 0.5), (0.66, 0.95), (0.58, 1.4), (0.38, 1.67)]
    n = 6
    if creve:                     # papier déchiré : trois pans sur six, à deux faces
        P = np.array([[(r * math.cos(TAU * i / n), r * math.sin(TAU * i / n), z) for i in range(n + 1)] for r, z in pr])
        ma = np.array([[i in (1, 4) or (i == 2 and j > 1) for i in range(n)] for j in range(len(pr) - 1)])
        M.met("Paper", coque(P, 0.03, ma).va(pose))
    else:
        M.met("Glow" if allume else "Paper", tour(pr, n).va(pose))
    for i in range(n):
        a = TAU * i / n
        M.met("Wood", tube([((r + 0.065) * math.cos(a), (r + 0.065) * math.sin(a), z) for r, z in pr], 0.045, 4).va(pose))
    M.met("Wood", tour([(0.46, 0), (0.5, 0.05), (0.48, 0.16), (0.01, 0.17)], n).va(pose), tour([(0.01, 1.68), (0.62, 1.68), (0.64, 1.75), (0.36, 1.98), (0.12, 2.06), (0.01, 2.07)], n).va(pose))
    M.met("Trim", tube([(0.26 * math.cos(t), 0, 2.02 + 0.34 * math.sin(t)) for t in np.linspace(0, math.pi, 7)], 0.035, 4).va(pose))
    if nom:
        M.met("Wood", boite((0.5, 0.05, 0.3), 0.0).va(pose @ Matrix.Translation((0.1, -0.74, 0.75)) @ Matrix.Rotation(0.12, 4, "Y")))
        M.met("Trim", tube([(0.1, -0.66, 1.5), (0.1, -0.73, 0.9)], 0.02, 3).va(pose))
        q = pose @ Vector((0.1, -0.78, 0.75))
        M.points[f"nom_{sum(k.startswith('nom_') for k in M.points) + 1}"] = list(q)


def ruban(M, a, d, l, rng, piece="Accent", w=0.34):
    """Ruban noué qui pend et vrille un peu (vraie épaisseur)."""
    a = Vector(a)
    n = 7
    P = np.array([[tuple(a + Vector(d) * (0.25 * t * l) + Vector((-d[1], d[0], 0)) * (u * w * math.cos(t * 2.2)) + Vector((d[0], d[1], 0)) * (u * w * math.sin(t * 2.2)) + Vector((0, 0, -l * t))) for u in (-0.5, 0.5)] for t in np.linspace(0, 1, n)])
    M.met(piece, coque(P, 0.05))


def pierre_levee():
    M = modele("lueurs_pierre_levee", "Stone", "RockB", "Moss", "Glow", "Accent", "Trim")
    rng = M.rng
    menhir(M, (0, 0, 0), 17.5, 3.0, 1.9, rng, 0.0, (-3.5, 4))
    calage(M, (0, 0, 0), 3.4, 9, rng)
    # corde tressée nouée à mi-hauteur et rubans
    b = M.piece("Stone").bvh()
    Q = []
    for t in np.linspace(0, TAU, 25):
        o = Vector((0.6 + 7 * math.cos(t), 7 * math.sin(t), 6.4 + 0.35 * math.sin(t * 2)))
        h = b.ray_cast(o, (Vector((0.4, 0.3, o.z)) - o).normalized())[0]
        Q.append(tuple(h + (o - h).normalized() * 0.1))
    M.met("Accent", tube(Q, 0.17, 6, False))
    for i, l in ((14, 2.8), (16, 1.9), (18, 3.3), (21, 2.2)):
        ruban(M, Q[i], (math.cos(TAU * i / 24), math.sin(TAU * i / 24), 0), l, rng)
    M.g.setdefault("Trim", []).append(tube(Q[17:19], 0.24, 6))
    mousse(M, ("Stone", "RockB"), 0.3, 0.05, 3.0, 0.05, 1100, zmin=0.2)
    M.points.update(gravure=[0, -2.2, 10.8])
    return finir(M)


def pierres_trio():
    M = modele("lueurs_pierres_trio", "Stone", "RockB", "Moss", "Glow")
    rng = M.rng
    menhir(M, (-6.5, 1.5, 0), 12.5, 2.3, 1.5, rng, dg(14), (4, -5))
    menhir(M, (0.4, 3.4, 0), 9.6, 2.7, 1.5, rng, dg(-6), (-2, 2), "RockB", True, 0.72)
    # troisième pierre tombée, brisée en deux
    menhir(M, (5.0, -2.2, 0.9), 10.5, 2.2, 1.35, rng, dg(28), (90, 8), "Stone", False)
    menhir(M, (8.2, 3.2, 0), 5.4, 1.7, 1.2, rng, dg(40), (6, 9), "RockB", False, 0.66)
    for p in ((-6.5, 1.5, 0), (0.4, 3.4, 0), (8.2, 3.2, 0)):
        calage(M, p, 2.8, 5, rng)
    mousse(M, ("Stone", "RockB"), 0.35, 0.05, 3.0, 0.05, 1500, zmin=0.2)
    return finir(M)


def porte_pierres():
    M = modele("lueurs_porte_pierres", "Stone", "RockB", "Moss", "Glow", "Wood", "Trim", "Paper", "Accent")
    rng = M.rng
    menhir(M, (-6.0, 0, 0), 15.0, 2.3, 1.8, rng, dg(4), (0, 2.5), "Stone", True, 0.86)
    menhir(M, (6.0, 0.2, 0), 15.2, 2.5, 1.7, rng, dg(-5), (1.5, -2), "Stone", True, 0.86)
    m = fourreau([(-9.4, 1.0, 1.0, 0, 0.1), (-8.8, 1.45, 1.5, 0, 0), (-4, 1.6, 1.75, 0.1, -0.1), (0, 1.5, 1.7, 0.16, 0), (4.5, 1.65, 1.8, 0, 0.1), (8.6, 1.4, 1.5, 0.1, 0), (9.3, 0.9, 1.0, 0.1, 0)], 22, 30, 3.6)
    m.bruite(0.3, 4.0, 21, 3).eclats(0.5, 2.6, 8, 0.3).refaire(0.16, 1400)
    M.met("RockB", m.va(Matrix.Translation((0, 0.1, 14.35)) @ Matrix.Rotation(dg(2.2), 4, "Y") @ Matrix.Rotation(math.pi / 2, 4, "Y")))
    M.col((0, 0.1, 14.35), (18.4, 3.2, 2.9), 0, 0, dg(2.2))
    for p in ((-6, 0, 0), (6, 0.2, 0)):
        calage(M, p, 3.0, 7, rng)
    M.solide("Stone", roche(rng, 2.3, 0.24, 2, 0.3).place((0, -0.4, 0.05)))
    for i, (x, l, on) in enumerate(((-2.9, 1.2, True), (-1.2, 2.2, False), (1.0, 1.6, True), (2.9, 2.35, True))):
        z = 12.6 - l
        M.met("Trim", tube([(x, -1.1, 13.6), (x, -1.15, z)], 0.045, 4))
        lampion(M, (x, -1.15, z - 2.3), rng, 1.0, on, rz=0.4 * i)
    M.points.update(passage=[0, 0, 0], lumiere=[0, -1.1, 9.5])
    for x, l in ((-7.2, 2.5), (-4.5, 3.4), (4.4, 2.8), (7.0, 2.2)):
        ruban(M, (x, -1.65, 13.4), (0.15, -1, 0), l, rng)
    mousse(M, ("Stone", "RockB"), 0.35, 0.08, 3.0, 0.05, 1300, zmin=0.2)
    M.info["portes"] = [dict(nom="passage", position=[0, 0, TERRE_], largeur=6.4, hauteur=8.0, vantail=None)]
    return finir(M)


def autel():
    M = modele("lueurs_autel", "Stone", "RockB", "Moss", "Glow", "Wood", "Trim", "Paper", "Accent")
    rng = M.rng
    # trois gradins de dalles posées sur blocs
    for j, (z, l, w, y) in enumerate(((1.5, 13, 3.4, -2.0), (3.2, 10, 3.0, 0.7), (4.9, 6.6, 2.8, 3.1))):
        n = (4, 3, 2)[j]
        x = -l / 2
        for i in range(n):
            q = l / n * rng.uniform(0.92, 1.08) if i < n - 1 else l / 2 - x
            d = bloc(rng, q - 0.12, w, 0.75, 0.2, 0.08)
            M.met("Stone" if (i + j) % 3 else "RockB", d.place((x + q / 2, y + rng.uniform(-.12, .12), z - 0.37 + rng.uniform(-.05, .05)), rng.uniform(-.02, .02), rng.uniform(-.015, .015)))
            x += q
        for i in range(n + 1):
            M.met("RockB", bloc(rng, 1.5, w * 0.8, z + 1.7, 0.2, 0.12).place((-l / 2 + 0.8 + (l - 1.6) * i / n, y + 0.1, (z - 0.7) / 2 - 0.85)))
        M.col((0, y, (z - 2) / 2), (l, w, z + 2))
    # pierre dressée derrière
    menhir(M, (0.3, 6.2, 0), 13.0, 3.4, 1.4, rng, dg(3), (3, 1.5), "Stone", True)
    calage(M, (0.3, 6.2, 0), 3.8, 6, rng)
    # lanternes, bougies, bols
    for x, y, z, s, on, nom in ((-4.9, -1.6, 1.5, 1.05, True, True), (-2.6, -2.3, 1.5, 0.85, False, True), (0.8, -2.0, 1.5, 0.95, True, True), (4.7, -1.7, 1.5, 1.1, True, True),
                                (-3.4, 0.8, 3.2, 0.95, True, True), (1.6, 0.6, 3.2, 1.0, False, True), (3.7, 0.9, 3.2, 0.8, True, False), (-1.7, 3.0, 4.9, 1.0, True, True), (1.6, 3.2, 4.9, 1.25, True, True)):
        lampion(M, (x, y, z + 0.02), rng, s, on, (0, 0), rng.uniform(-.6, .6), nom)
        M.col((x, y, z + 1.0 * s), (1.2 * s, 1.2 * s, 2.1 * s))
    lampion(M, (3.0, -4.5, 0.55), rng, 1.0, False, (78, 14), 0.7, True, True)
    M.col((3.4, -5.2, 0.6), (1.6, 2.2, 1.4), 0.7)
    for x, y, z in ((-3.9, -2.7, 1.5), (-1.0, -2.9, 1.5), (2.4, -2.9, 1.5), (3.2, -2.4, 1.5), (-0.7, 0.2, 3.2), (0.3, 1.3, 3.2), (0.1, 2.5, 4.9)):
        h = rng.uniform(0.35, 0.95)
        M.met("Paper", tour([(0.34, 0), (0.3, 0.05), (0.17, 0.1), (0.16, h * 0.6), (0.18, h), (0.1, h - 0.05), (0.01, h - 0.05)], 8, lambda t, zz: 1 + 0.09 * np.sin(3 * t + zz)).place((x, y, z)))
        M.met("Glow", tour([(0.01, 0), (0.06, 0.09), (0.04, 0.2), (0.01, 0.34)], 5).place((x, y, z + h)))
    for x, y, z, l in ((-6.2, -3.72, 1.35, 1.5), (-1.5, -3.75, 1.35, 1.9), (3.3, -3.75, 1.35, 1.4), (-4.2, -0.85, 3.0, 1.3), (2.6, -0.85, 3.0, 1.4)):
        ruban(M, (x, y, z), (0.1, -0.35, 0), l, rng, w=0.42)
    mousse(M, ("Stone", "RockB"), 0.6, 0.3, 2.4, 0.05, 1100, zmin=0.2)
    M.points.update(lumiere=[0, -1.5, 5.5], offrande=[0, -5.5, 0], gravure=[0.3, 4.6, 8.2])
    return finir(M)


def lanternes_tombees():
    M = modele("lueurs_lanternes_tombees", "Paper", "Glow", "Wood", "Trim", "Accent", "Earth" if "Earth" in P_ else "Stone")
    rng = M.rng
    for i, (x, y, z, s, on, inc, cr) in enumerate(((-3.6, -1.2, 0.15, 1.35, True, (16, 10), False), (-0.6, 1.9, 0.45, 1.2, False, (70, 0), True), (2.8, -0.9, 0.05, 1.45, True, (-20, 14), False),
                                                   (4.9, 2.4, 0.5, 1.1, False, (96, 30), True), (0.6, -3.2, 0.0, 1.0, True, (24, -18), False))):
        rz = rng.uniform(0, 6)
        lampion(M, (x, y, z), rng, s, on, inc, rz, True, cr)
        M.colm(Matrix.Translation((x, y, z)) @ Euler((dg(inc[0]), dg(inc[1]), rz)).to_matrix().to_4x4() @ Matrix.Translation((0, 0, 1.0 * s)), (1.25 * s, 1.25 * s, 1.95 * s))
        for _ in range(4):
            a, d = rng.uniform(0, 6), rng.uniform(0.8, 1.5) * s
            M.met("Stone", roche(rng, rng.uniform(0.18, 0.4), 0.6, 1, 0.3).place((x + d * math.cos(a), y + d * math.sin(a), 0.02), a))
    # guirlande arrachée qui relie trois lanternes, piquet penché
    M.solide("Wood", rondin(rng, (-6.0, 1.6, -1.5), (-4.9, 1.9, 5.4), 0.24, 0.17, 7, 4))
    M.met("Trim", tube([(-4.95, 1.9, 5.1), (-4.0, 1.7, 2.6), (-2.6, 1.6, 0.5), (-1.2, 2.3, 0.12), (0.8, 1.2, 0.1), (2.6, 0.7, 0.1), (3.9, 1.6, 0.14), (4.7, 2.2, 0.5)], 0.06, 4))
    for x, y, z in ((-4.45, 1.8, 3.8), (-3.3, 1.65, 1.6), (0.8, 1.2, 0.35), (2.6, 0.7, 0.35)):
        ruban(M, (x, y, z), (0.6, -0.6, 0), min(z - 0.05, 1.2), rng, w=0.3)
    M.points.update(lumiere=[0, -1, 1.6])
    return finir(M)


# Passerelles : dessus à 1,4 stud, 6 de large, bouts nets sur les raccords. Entrée en -X.
ZP, LP = 1.4, 6.0


def travee(M, rng, f, L, garde_corps=(), pas=1.08):
    """Platelage le long de f(s) -> (x, y, angle) ; garde_corps = côtés (+1 gauche, -1 droite)."""
    n = round(L / pas)
    for i in range(n):
        x, y, a = f((i + 0.5) * L / n)
        g, d = f(i * L / n), f((i + 1) * L / n)
        w = LP * rng.uniform(0.96, 1.03)
        m = planche(rng, w, 1.0, 0.32, 0.05)
        u = m.V[:, 0] / w                 # plus étroite du côté intérieur d'un virage
        k = 1 + 2 * u * ((math.dist((g[0] - LP / 2 * math.sin(g[2]), g[1] + LP / 2 * math.cos(g[2])), (d[0] - LP / 2 * math.sin(d[2]), d[1] + LP / 2 * math.cos(d[2]))) / (L / n)) - 1)
        m.V[:, 1] *= k * (L / n - 0.08)
        m.boite = None
        M.met("Wood", m.place((x, y, ZP - 0.16 + rng.uniform(-.03, .03)), a + math.pi / 2, 0, rng.uniform(-.012, .012)))
    k = max(1, round(L / 5))
    for s in (-1, 1):                     # longerons et pieux
        for i in range(k * 2):
            p, q = f(i * L / (2 * k)), f((i + 1) * L / (2 * k))
            e = 2.2 * s
            M.met("Wood", poutre((p[0] - e * math.sin(p[2]), p[1] + e * math.cos(p[2]), ZP - 0.62), (q[0] - e * math.sin(q[2]), q[1] + e * math.cos(q[2]), ZP - 0.62), 0.45, 0.6, 0.06))
        for i in range(k + 1):
            t = min(max(i * L / k, 0.7), L - 0.7)
            x, y, a = f(t)
            e = 2.75 * s
            haut = 3.6 + rng.uniform(-.1, .2) if s in garde_corps else ZP - 0.34
            q = (x - e * math.sin(a), y + e * math.cos(a))
            M.met("Wood", rondin(rng, (*q, -2.5), (q[0] + rng.uniform(-.06, .06), q[1], haut + (ZP if s in garde_corps else 0)), 0.3, 0.25, 7, 4))
            if s in garde_corps:
                M.met("Trim", tour([(0.33, -0.12), (0.36, 0), (0.33, 0.12)], 8).place((*q, ZP + 2.9)))
                if i < k:
                    x2, y2, a2 = f(min(max((i + 1) * L / k, 0.7), L - 0.7))
                    q2 = (x2 - e * math.sin(a2), y2 + e * math.cos(a2))
                    for z in (2.9, 1.6):
                        M.met("Accent", tube(pend((*q, ZP + z), (*q2, ZP + z), 0.35, 6), 0.1, 5))
                    M.col(((q[0] + q2[0]) / 2, (q[1] + q2[1]) / 2, ZP + 1.6), (math.dist(q, q2), 0.5, 3.4), math.atan2(q2[1] - q[1], q2[0] - q[0]))
    return k


def passerelle_droite():
    M = modele("lueurs_passerelle_droite", "Wood", "Trim", "Accent", "Glow", "Paper")
    rng = M.rng
    travee(M, rng, lambda s: (s - 8, 0, 0.0), 16.0, (1,))
    M.col((0, 0, ZP / 2 - 0.35), (16, LP, ZP + 0.7))
    # potence à lanterne
    M.solide("Wood", rondin(rng, (0.2, 3.35, -2.5), (0.1, 3.4, 8.2), 0.32, 0.24, 7, 5))
    M.met("Wood", poutre((0.1, 3.7, 7.6), (0.1, 1.5, 7.9), 0.28, 0.32, 0.05), poutre((0.1, 3.3, 6.4), (0.1, 2.2, 7.6), 0.2, 0.22, 0.04))
    M.met("Trim", tube([(0.1, 1.75, 7.8), (0.1, 1.75, 7.0)], 0.04, 4))
    lampion(M, (0.1, 1.75, 4.75), rng, 1.0, True, rz=0.3)
    M.points.update(lumiere=[0.1, 1.75, 5.7])
    return finir(M, raccords=[dict(position=[-8, 0, ZP + TERRE_], rot_z=180), dict(position=[8, 0, ZP + TERRE_], rot_z=0)])


def passerelle_coude():
    M = modele("lueurs_passerelle_coude", "Wood", "Trim", "Accent")
    rng = M.rng
    R = 8.0                                # quart de tour : entrée (-8, 0) vers +X, sortie (0, 8) vers +Y
    travee(M, rng, lambda s: (-8 + R * math.sin(s / R), 8 - R * math.cos(s / R), s / R), R * math.pi / 2, (-1,), 1.05)
    M.zone(lambda x, y: 5.0 < math.hypot(x + 8, y - 8) < 11.0, -8, -3, 3, 8, ZP, ZP + 0.7)
    return finir(M, raccords=[dict(position=[-8, 0, ZP + TERRE_], rot_z=180), dict(position=[0, 8, ZP + TERRE_], rot_z=90)])


def fleurs():
    M = modele("lueurs_fleurs", "Foliage_A", "Fleur_A", "Fleur_B")
    rng = M.rng
    centres = [(rng.uniform(-5, 5), rng.uniform(-4, 4)) for _ in range(6)]
    for i in range(34):
        c = rng.choice(centres)
        x, y = c[0] + rng.gauss(0, 1.1), c[1] + rng.gauss(0, 1.0)
        h, a = rng.uniform(0.9, 2.3), rng.uniform(0, TAU)
        b = 0.28 * h
        s = Vector((x, y, -0.1))
        q = s + Vector((b * math.cos(a), b * math.sin(a), h))
        t = s.lerp(q, 0.55) + Vector((-0.1 * b * math.cos(a), -0.1 * b * math.sin(a), 0.12 * h))
        M.met("Foliage_A", tube([tuple(s), tuple(t), tuple(q)], [0.05, 0.04, 0.03], 4))
        for k in range(3):                # feuilles en lame au pied
            M.met("Foliage_A", brin(rng.uniform(0.6, 1.2) * min(1.2, h), 0.26, 0.6, 3).place((x, y, -0.05), a + 1 + TAU * k / 3))
        p = "Fleur_A" if (i * 7) % 10 < 7 else "Fleur_B"
        cor = Matrix.Translation(q) @ Euler((0, dg(28), a)).to_matrix().to_4x4()
        r = rng.uniform(0.3, 0.46)
        if h < 1.2:                       # bouton fermé
            M.met(p, tour([(0.02, -0.02), (r * 0.36, r * 0.3), (r * 0.3, r * 0.8), (0.01, r * 1.35)], 6).va(cor))
            continue
        for k in range(6):                # six pétales en coupe, un calice vert dessous
            f_ = Matrix.Rotation(TAU * k / 6 + (0.5 if k % 2 else 0) * 0.12, 4, "Z") @ Matrix.Rotation(dg(-48 if k % 2 else -34), 4, "Y")
            M.met(p, feuille(r * 1.15, r * 0.62, 0.22, 0.22).va(cor @ f_))
        M.met("Foliage_A", tour([(0.03, -0.12), (r * 0.3, 0.0), (r * 0.36, 0.1), (0.01, 0.12)], 6).va(cor))
    M.points.update(lumiere=[0, 0, 1.4])
    return finir(M, solide=False)


MODULES = [
    ("lueurs_pierre_levee", pierre_levee, "Pierre levée, cercles gravés tournés vers -Y ; corde et rubans."),
    ("lueurs_pierres_trio", pierres_trio, "Trois pierres, l'une tombée, une petite brisée."),
    ("lueurs_porte_pierres", porte_pierres, "Deux pierres et un linteau : on passe dessous ; lanternes pendues."),
    ("lueurs_autel", autel, "Gradins de dalles couverts de lanternes, face à -Y."),
    ("lueurs_lanternes_tombees", lanternes_tombees, "Lanternes tombées dans l'herbe, étiquettes vierges."),
    ("lueurs_passerelle_droite", passerelle_droite, "Passerelle basse droite, 16 studs ; se raccorde par ses bouts."),
    ("lueurs_passerelle_coude", passerelle_coude, "Quart de tour de passerelle, rayon 8 ; mêmes bouts."),
    ("lueurs_fleurs", fleurs, "Touffe de fleurs faiblement lumineuses ; à semer, se traverse."),
]


def lot_lueurs(only):
    for nom, fn, note in MODULES:
        if not only or nom in only:
            vider()
            exporter(fn(), PRE, note + (" Points nom_* : étiquettes vierges, texte fourni par le jeu." if "lanterne" in note.lower() else "") + " Champ des Lueurs (-1580, 5450).", usage="module à répéter", lod=0.75 if "tombees" in nom else 0.45, lod2=0.5 if "tombees" in nom else 0.22)


LOTS = {"lueurs": lot_lueurs}
