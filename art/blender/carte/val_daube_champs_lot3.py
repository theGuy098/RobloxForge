"""Lot 3 : meules de foin, gerbes et bottes, épouvantails, ruches, brouette et outils plantés, abreuvoir, tas de bois."""
from val_daube_champs_kit import *  # noqa: F401,F403


def tb(pts, r, n=6, plat=1.0):
    return tube(pts, r, n, True, plat)


def paille_cartes(M, rng, p, dehors, l, h, pend=True):
    """Carte de brins (case chaume) plaquée sur la surface : les brins débordent et cassent le contour."""
    d = Vector(dehors).normalized()
    x = Vector((0, 0, 1)).cross(d)
    x = x.normalized() if x.length > 0.1 else Vector((1, 0, 0))
    y = (Vector((0, 0, -1 if pend else 1)) + d * 0.85).normalized()
    M.carte("Herbe", CULTURES, 3, 2, Vector(p) + d * 0.16, x, y, l, h, d, rng.random() < 0.5)


def brins_au_sol(M, rng, r, n=26):
    for _ in range(n):
        a, d = rng.uniform(0, TAU), r * rng.uniform(0.95, 1.35)
        m = boite((rng.uniform(0.6, 1.5), 0.09, 0.07))
        M.met("Straw", m.place((d * math.cos(a), d * math.sin(a), 0.03), rng.uniform(0, 6)))


def dome(M, rng, profil, piece="Straw", n=34, mods=0.06, c=(0, 0, 0), sillons=0.05):
    """Masse de paille : révolution du profil, côtelée et bosselée (volume fermé)."""
    ph = [rng.uniform(0, 6) for _ in range(3)]

    def mod(t, z):
        return 1 + sillons * np.sin(t * 17 + z * 1.3 + ph[0]) + 0.03 * np.sin(t * 7 - z * 3 + ph[1])
    m = tour(profil, n, mod)
    m.bruite(mods, 1.3, rng.randrange(999), 2)
    M.met(piece, m.place(c))


def chaume_dessus(M, rng, profil, c=(0, 0, 0), rangs_=None, l=1.3, h=1.3):
    """Rangs de brins tout autour du dôme, de l'égout vers le sommet."""
    zs = [z for _, z in profil]
    rs = [r for r, _ in profil]
    for z in rangs_:
        r = float(np.interp(z, zs, rs))
        n = max(5, int(TAU * r / (l * 0.62)))
        a0 = rng.uniform(0, 1)
        for i in range(n):
            a = a0 + TAU * i / n + rng.uniform(-.1, .1)
            d = (math.cos(a), math.sin(a), 0.25)
            paille_cartes(M, rng, (c[0] + (r + 0.08) * d[0], c[1] + (r + 0.08) * d[1], c[2] + z + rng.uniform(-.2, .2)), d,
                          l * rng.uniform(0.85, 1.2), h * rng.uniform(0.8, 1.2))


def meule_conique():
    def construire(lod):
        M = Modele("meule_conique")
        rng = M.rng
        pr = [(3.5, -FOND), (3.6, 0.0), (4.1, 1.6), (4.2, 3.2), (3.8, 4.8), (2.7, 6.8), (1.5, 8.4), (0.55, 9.4), (0.3, 9.6)]
        dome(M, rng, pr)
        chaume_dessus(M, rng, pr, rangs_=[1.5, 2.9, 4.3, 5.6, 6.9, 8.1, 9.2], l=1.5, h=1.5)
        M.met("Wood", rondin(rng, (0, 0, 8), (0.2, 0.1, 11.6), 0.26, 0.17, 7, 4))
        M.met("Rope", tour([(0.6, 9.0), (0.75, 9.15), (0.62, 9.35), (0.5, 9.2), (0.6, 9.0)], 14))
        brins_au_sol(M, rng, 4.0)
        M.boite_col(-3.3, 3.3, -3.3, 3.3, -FOND, 5.5)
        M.boite_col(-1.8, 1.8, -1.8, 1.8, 5.5, 8.5)
        return M
    return lambda: exporter("meule_conique", construire, 3, "Grande meule conique à perche.")


def meule_coiffee():
    def construire(lod):
        M = Modele("meule_coiffee")
        rng = M.rng
        # plateforme de bois sur pierres : le foin reste au sec
        for x in (-2.4, 2.4):
            for y in (-2.4, 2.4):
                M.met("Stone", tour([(0.75, -1.0), (0.7, 0.3), (0.45, 0.9), (0.85, 1.0), (0.85, 1.3), (0.1, 1.35)], 9).place((x, y, 0)))
        for i in range(9):
            y = -3.2 + 6.4 * i / 8
            w = 2 * math.sqrt(max(1.0, 3.7 ** 2 - y * y))
            M.met("Wood", planche(rng, w, 0.72, 0.32).place((0, y, 1.5)))
        pr = [(3.0, 1.6), (3.7, 2.6), (3.8, 4.4), (3.6, 5.6), (0.2, 5.7)]
        dome(M, rng, pr)
        chaume_dessus(M, rng, pr, rangs_=[2.7, 4.0, 5.3], l=1.5, h=1.3)
        toit = [(4.3, 5.1), (4.35, 5.5), (2.6, 7.3), (1.0, 8.8), (0.15, 9.5)]
        dome(M, rng, [(0.2, 5.3)] + toit, "Straw", 36, 0.05, sillons=0.07)
        chaume_dessus(M, rng, toit, rangs_=[5.6, 6.6, 7.6, 8.6], l=1.3, h=1.1)
        for k in range(8):  # liens du toit
            a = TAU * k / 8
            M.met("Rope", tb([(r * 1.05 * math.cos(a), r * 1.05 * math.sin(a), z + 0.08) for r, z in toit], 0.08, 4))
        M.met("Wood", rondin(rng, (0, 0, 8.6), (0, 0, 10.6), 0.2, 0.13, 6, 3))
        brins_au_sol(M, rng, 3.8, 20)
        M.boite_col(-3.4, 3.4, -3.4, 3.4, -FOND, 5.5)
        M.boite_col(-2.2, 2.2, -2.2, 2.2, 5.5, 8.0)
        return M
    return lambda: exporter("meule_coiffee", construire, 3, "Meule sur plateforme, coiffée d'un toit de chaume.")


def meule_entamee():
    def construire(lod):
        M = Modele("meule_entamee")
        rng = M.rng
        pr = [(4.0, -FOND), (4.2, 0.0), (4.4, 1.4), (3.9, 2.8), (2.6, 4.2), (1.0, 5.0), (0.2, 5.2)]
        m = tour(pr, 36, lambda t, z: 1 + 0.05 * np.sin(t * 15 + z))
        m.bruite(0.1, 1.2, 5, 2)
        # la face avant (-Y) est entamée : une coupe droite dans la meule
        m.V[:, 1] = np.maximum(m.V[:, 1], -1.5 + 0.22 * m.V[:, 2].clip(0, 5))
        M.met("Straw", m)
        for a in np.linspace(-0.1, math.pi + 0.1, 17):
            for z, r in ((1.3, 4.4), (2.7, 4.0), (4.1, 2.7)):
                d = (math.cos(a), math.sin(a), 0.3)
                paille_cartes(M, rng, (r * d[0], r * d[1], z + rng.uniform(-.2, .2)), d, 1.5, 1.4)
        for x in np.linspace(-2.8, 2.8, 7):  # tranches de foin de la coupe
            paille_cartes(M, rng, (x, -1.55, rng.uniform(1.0, 2.0)), (0, -1, 0.1), 1.3, 1.2)
        for _ in range(14):  # foin répandu devant
            x, y = rng.uniform(-3, 3), rng.uniform(-4.4, -2.0)
            a = rng.uniform(0, 3)
            M.carte("Herbe", CULTURES, 3, 2, (x, y, 0.05), (math.cos(a), math.sin(a), 0), (-math.sin(a), math.cos(a), 0.25), 1.6, 1.2, (0, 0, 1))
        brins_au_sol(M, rng, 4.0, 30)
        # fourche plantée dans le tas
        base, haut_ = Vector((2.2, -3.0, 0.9)), Vector((3.5, -4.0, 5.6))
        M.met("Wood", tb([tuple(base), tuple(haut_)], 0.14, 7))
        d = (base - haut_).normalized()
        cote = d.cross(Vector((0, 0, 1))).normalized()
        M.met("Trim", tb([tuple(base - cote * 0.5), tuple(base + cote * 0.5)], 0.09, 6))
        for s in (-0.5, 0, 0.5):
            M.met("Trim", tb([tuple(base + cote * s), tuple(base + cote * s * 1.15 + d * 0.8), tuple(base + cote * s * 1.1 + d * 1.6)], [0.085, 0.07, 0.02], 5))
        M.boite_col(-4.0, 4.0, -1.3, 3.6, -FOND, 2.6)
        M.boite_col(-2.4, 2.4, 0.0, 2.4, 2.6, 4.8)
        return M
    return lambda: exporter("meule_entamee", construire, 3, "Meule basse entamée par devant, fourche plantée.")


def gerbe(M, rng, p, h=3.4, lean=(0, 0)):
    """Gerbe de blé liée : pied évasé, taille serrée, tête d'épis (cartes)."""
    x, y, z = p
    tx, ty = lean
    n = 14
    for i in range(n):
        a = TAU * i / n + rng.uniform(-.2, .2)
        r0, r1 = rng.uniform(0.55, 0.85), rng.uniform(0.35, 0.7)
        pts = [(x + r0 * math.cos(a), y + r0 * math.sin(a), z - 0.2),
               (x + tx * 0.6 + 0.26 * math.cos(a), y + ty * 0.6 + 0.26 * math.sin(a), z + h * 0.6),
               (x + tx + r1 * math.cos(a), y + ty + r1 * math.sin(a), z + h * rng.uniform(0.86, 1.0))]
        M.met("Straw", tb(pts, [0.13, 0.11, 0.08], 4))
    M.met("Rope", tour([(0.34, -0.1), (0.46, 0.0), (0.34, 0.1), (0.24, 0.0), (0.34, -0.1)], 12).place((x + tx * 0.6, y + ty * 0.6, z + h * 0.6)))
    for i in range(5):
        a = TAU * i / 5 + rng.uniform(-.3, .3)
        M.carte("Herbe_B", CULTURES, 0, 2, (x + tx * 0.9 + 0.3 * math.cos(a), y + ty * 0.9 + 0.3 * math.sin(a), z + h * 0.84), (-math.sin(a), math.cos(a), 0),
                (math.cos(a) * 0.45, math.sin(a) * 0.45, 1), 1.5, h * 0.42, (math.cos(a), math.sin(a), 0.4))


def gerbes():
    def construire(lod):
        M = Modele("gerbes_blé".replace("é", "e"))
        rng = M.rng
        for k in range(5):  # un faisceau de gerbes appuyées les unes aux autres
            a = TAU * k / 5
            gerbe(M, rng, (1.5 * math.cos(a), 1.5 * math.sin(a), 0), 4.0, (-1.05 * math.cos(a), -1.05 * math.sin(a)))
        gerbe(M, rng, (3.6, -0.6, 0), 3.2, (0.2, 0.1))
        brins_au_sol(M, rng, 2.4, 22)
        M.boite_col(-1.8, 1.8, -1.8, 1.8, -FOND, 3.6)
        M.boite_col(2.9, 4.3, -1.3, 0.1, -FOND, 2.8)
        return M
    return lambda: exporter("gerbes_ble", construire, 3, "Faisceau de cinq gerbes de blé et une gerbe seule.")


def botte(M, rng, c, t=(3.2, 1.8, 1.6), rz=0.0):
    """Botte : sections rectangulaires arrondies le long de X, étranglées sous les ficelles, bouts fermés et bombés."""
    l, w, h = t
    R = Matrix.Translation(c) @ Matrix.Rotation(rz, 4, "Z")
    lien = l * 0.24

    def serre(x):
        return 1 - 0.11 * math.exp(-((abs(x) - lien) / 0.13) ** 2)
    n = 20
    xs = [-l / 2, -l / 2 + 0.16, -lien - 0.35, -lien - 0.13, -lien, -lien + 0.13, -lien + 0.35, 0.0,
          lien - 0.35, lien - 0.13, lien, lien + 0.13, lien + 0.35, l / 2 - 0.16, l / 2]
    ang = np.arange(n) * TAU / n

    def anneau_(x, k):
        sec, _ = section(w / 2 * k, h / 2 * k, 4.5, n)
        return [(x, y, h / 2 + z) for y, z in sec]
    P = np.array([anneau_(x, serre(x) * (0.9 if abs(x) >= l / 2 else 1.0)) for x in xs])
    P[1:-1, :, 1:] += np.array([[[rng.uniform(-.045, .045) for _ in range(2)] for _ in range(n)] for _ in xs[1:-1]])
    m = grille_maille(P, True)
    nx = len(xs)
    V, F = [tuple(v) for v in m.V], list(m.F)
    for bout, s_ in ((0, -1), (nx - 1, 1)):  # fond bombé vers le dehors, jamais creux
        k = len(V)
        V.append((s_ * (l / 2 + 0.14), 0.0, h / 2))
        for i in range(n):
            q = (bout * n + i, bout * n + (i + 1) % n, k)
            F.append(q if s_ > 0 else (q[1], q[0], q[2]))
    m = Maille(V, F)
    T = np.array([(f[0], f[i], f[i + 1]) for f in m.F for i in range(1, len(f) - 1)])
    if np.einsum("ij,ij->", m.V[T[:, 0]], np.cross(m.V[T[:, 1]], m.V[T[:, 2]])) < 0:
        m.F = [f[::-1] for f in m.F]
    M.met("Straw", m.va(R))
    for x in (-lien, lien):  # ficelle tendue tout autour, enfoncée dans la paille
        sec, _ = section(w / 2 * serre(x) + 0.03, h / 2 * serre(x) + 0.03, 4.5, n)
        pts = [tuple(R @ Vector((x, y, h / 2 + z))) for y, z in sec]
        M.met("Rope", tb(pts + pts[:2], 0.07, 4))
        M.met("Rope", tb([tuple(R @ Vector((x, -w * 0.12, h + 0.04))), tuple(R @ Vector((x + 0.07, 0, h + 0.14))), tuple(R @ Vector((x, w * 0.12, h + 0.02)))], 0.07, 4))
    for s_ in (-1, 1):  # brins courts coupés qui dépassent
        for _ in range(26):
            y, z = rng.uniform(-w * 0.4, w * 0.4), rng.uniform(h * 0.12, h * 0.88)
            a_ = R @ Vector((s_ * (l / 2 - 0.1), y, z))
            b_ = R @ Vector((s_ * (l / 2 + rng.uniform(0.16, 0.38)), y * 1.1 + rng.uniform(-.1, .1), h / 2 + (z - h / 2) * 1.1 + rng.uniform(-.1, .1)))
            M.met("Straw", tb([tuple(a_), tuple(b_)], [0.05, 0.02], 3))


def bottes():
    def construire(lod):
        M = Modele("bottes_foin")
        rng = M.rng
        for x, y, z, r in ((-1.7, 0, 0, 0.02), (1.7, 0.1, 0, -0.04), (0.0, 0.05, 1.58, 0.06), (0.4, -2.3, 0, 0.5), (-4.1, -0.4, 0, 1.45)):
            botte(M, rng, (x, y, z), rz=r)
        brins_au_sol(M, rng, 3.6, 34)
        M.boite_col(-3.3, 3.3, -0.9, 1.0, -FOND, 1.6)
        M.boite_col(-1.6, 1.6, -0.85, 0.95, 1.6, 3.15)
        M.boite_col(-5.0, -3.2, -2.0, 1.2, -FOND, 1.6)
        M.boite_col(-1.1, 1.9, -3.3, -1.3, -FOND, 1.6)
        return M
    return lambda: exporter("bottes_foin", construire, 3, "Tas de cinq bottes liées.")


def nappe(M, piece, P, ep=0.09):
    """Étoffe épaisse à partir d'une grille de points."""
    M.met(piece, coque(P, ep))


def manteau(M, rng, piece, z_haut, z_bas, r_haut, r_bas, c=(0, 0, 0), dechire=0.45):
    """Robe en lambeaux : tube épais à plis, ourlet dentelé, couture devant. Rend la fonction de surface f(angle, v)."""
    n, nv = 56, 9
    dent = [rng.uniform(-dechire, dechire) for _ in range(n // 2)]
    ph = rng.uniform(0, 6)

    def surf(a, v, d=0.0):
        r = r_haut + (r_bas - r_haut) * v
        pli = math.sin(a * 9 + ph + math.sin(v * 3) * 0.8) + 0.45 * math.sin(a * 17 - v * 5)
        r += (0.025 + 0.15 * v) * pli + 0.035 * math.sin(v * 19 + a * 3) * (1 - v) + (d + 0.095 if d else 0.0)  # l'étoffe s'épaissit vers le dehors
        return Vector((c[0] + r * math.cos(a) * 1.15, c[1] + r * math.sin(a) * 0.72, c[2] + z_haut + (z_bas - z_haut) * v))
    P = np.empty((nv, n + 1, 3))
    for j in range(nv):
        v = j / (nv - 1)
        for i in range(n + 1):
            P[j, i] = surf(TAU * (i % n) / n, v)
            if j == nv - 1:
                P[j, i, 2] += dent[(i % n) // 2] * (1 if i % 2 else 0.45)
    nappe(M, piece, P)
    devant = -math.pi / 2 + 0.12
    M.met("Rope", tb([tuple(surf(devant, v, 0.02)) for v in np.linspace(0.04, 0.82, 14)], 0.028, 4))
    for v in np.linspace(0.08, 0.8, 11):  # points de couture en travers
        M.met("Rope", tb([tuple(surf(devant - 0.1, v, 0.035)), tuple(surf(devant + 0.1, v + 0.018, 0.035))], 0.028, 4))
    for i in range(30):  # points d'ourlet
        a = TAU * i / 30
        M.met("Rope", tb([tuple(surf(a, 0.78, 0.03)), tuple(surf(a + 0.11, 0.78, 0.03))], 0.025, 4))
    return surf


def manche(M, piece, pts, rayons):
    """Manche froissée : bourrelets le long du bras."""
    P = [Vector(p) for p in pts]
    q, r = [], []
    n = 12
    for i in range(n + 1):
        t = i / n * (len(P) - 1)
        k = min(int(t), len(P) - 2)
        f = t - k
        q.append(tuple(P[k].lerp(P[k + 1], f)))
        r.append((rayons[k] * (1 - f) + rayons[k + 1] * f) * (1.0 + (0.09 * math.sin(i * 2.3) + 0.05 * math.sin(i * 5.1)) * (0 < i < n)))
    M.met(piece, tube(q, r, 12, True, 0.8))


def etoffe(M, piece, pts, larg, ep=0.07):
    """Pan de tissu : ruban épais le long de pts, largeur donnée point par point (effilé), pli en gouttière."""
    P = np.empty((len(pts), 3, 3))
    for i, (p, l) in enumerate(zip(pts, larg)):
        for j, (s, creux) in enumerate(((-0.5, 0.0), (0.0, 0.09), (0.5, 0.01))):
            P[i, j] = (p[0] + s * l, p[1] - creux * (l / 0.5), p[2] + s * 0.06)
    m = coque(P, ep)
    T = np.array([(f[0], f[i], f[i + 1]) for f in m.F for i in range(1, len(f) - 1)])
    if np.einsum("ij,ij->", m.V[T[:, 0]] - m.V[0], np.cross(m.V[T[:, 1]] - m.V[0], m.V[T[:, 2]] - m.V[0])) < 0:
        m.F = [f[::-1] for f in m.F]
    M.met(piece, m)


def echarpe(M, rng, piece, z):
    """Écharpe nouée au cou : deux tours, un nœud, deux pans courbes et effilés."""
    for dz, r, ph in ((0.0, 0.56, 0.0), (0.16, 0.5, 2.0)):
        pts = [((r + 0.04 * math.sin(a * 5 + ph)) * math.cos(a) * 1.05, -0.04 + r * 0.9 * math.sin(a), z + dz + 0.07 * math.sin(a * 2 + ph))
               for a in np.linspace(0, TAU, 19)]
        M.met(piece, tube(pts + pts[1:2], 0.14, 8, True, 0.75))
    n = tour([(0.01, -0.2), (0.17, -0.13), (0.22, 0.03), (0.15, 0.17), (0.01, 0.2)], 10)
    n.bruite(0.035, 0.25, 4, 2)
    M.met(piece, n.place((0.28, -0.6, z - 0.04), e=(1.15, 0.85, 1.0)))
    etoffe(M, piece, [(0.28, -0.62, z - 0.12), (0.4, -0.8, z - 0.5), (0.58, -0.9, z - 0.95), (0.66, -0.98, z - 1.4), (0.6, -1.08, z - 1.85), (0.66, -1.16, z - 2.2)],
           [0.2, 0.36, 0.46, 0.44, 0.28, 0.05])
    etoffe(M, piece, [(0.2, -0.64, z - 0.1), (-0.05, -0.8, z - 0.38), (-0.2, -0.86, z - 0.75), (-0.17, -0.92, z - 1.1), (-0.27, -0.98, z - 1.38)],
           [0.18, 0.3, 0.36, 0.24, 0.04])


def paille_poignet(M, rng, p, d, n=11, l=0.9):
    for _ in range(n):
        q = np.array(d, float) + np.array([rng.uniform(-.5, .5) for _ in range(3)])
        q /= np.linalg.norm(q)
        M.met("Straw", tb([tuple(p), tuple(np.array(p) + q * l * rng.uniform(0.6, 1.1))], [0.07, 0.035], 4))


def tete_sac(M, rng, p, r=0.75):
    m = tour([(0.01, -r), (r * 0.6, -r * 0.85), (r * 0.98, -r * 0.2), (r * 0.95, r * 0.4), (r * 0.55, r * 0.9), (0.01, r)], 14)
    m.bruite(0.09, 0.6, rng.randrange(99), 2)
    M.met("Canvas", m.place(p))
    M.met("Rope", tour([(r * 0.55, -0.08), (r * 0.7, 0), (r * 0.55, 0.08), (r * 0.45, 0), (r * 0.55, -0.08)], 12).place((p[0], p[1], p[2] - r * 0.82)))
    for s in (-1, 1):  # yeux en croix, bouche cousue
        c = Vector((p[0] + s * 0.27, p[1] - r * 0.97, p[2] + 0.1))
        for k in (-1, 1):
            M.met("Trim", tb([tuple(c + Vector((-0.13, 0, -0.13 * k))), tuple(c + Vector((0.13, 0, 0.13 * k)))], 0.04, 4))
    pts = [(p[0] - 0.38 + 0.152 * i, p[1] - r * 0.95, p[2] - 0.3 + (0.08 if i % 2 else -0.02)) for i in range(6)]
    M.met("Trim", tb(pts, 0.035, 4))


def chapeau(M, rng, p, piece="Straw", pointu=1.0):
    pr = [(0.02, -0.08), (1.55, -0.14), (1.62, -0.02), (1.5, 0.06), (0.82, 0.22), (0.68, 0.9 * pointu), (0.3, 1.25 * pointu), (0.01, 1.3 * pointu)]
    m = tour(pr, 18)
    m.bruite(0.03, 0.8, rng.randrange(99), 2)
    M.met(piece, m.place(p, 0, 0.13, -0.09))
    M.met("Rope", tour([(0.8, 0.2), (0.86, 0.34), (0.75, 0.46), (0.68, 0.34), (0.8, 0.2)], 16).place(p, 0, 0.13, -0.09))


def epouvantail(nom, variante):
    def construire(lod):
        M = Modele(nom)
        rng = M.rng
        M.met("Wood", rondin(rng, (0, 0.05, -FOND + 0.3), (0.05, 0.05, 5.6), 0.27, 0.2, 7, 5))
        if variante == 0:  # bras en croix, chemise et chapeau de paille
            M.met("Wood", rondin(rng, (-2.9, 0.05, 4.45), (2.9, 0.05, 4.7), 0.17, 0.15, 6, 5))
            surf = manteau(M, rng, "Cloth", 4.95, 2.3, 0.55, 1.05)
            for s in (-1, 1):
                z = 4.55 + 0.07 * s
                manche(M, "Cloth", [(s * 0.3, 0.05, z + 0.05), (s * 1.4, 0.05, z - 0.08), (s * 2.35, 0.05, z)], [0.52, 0.4, 0.34])
                paille_poignet(M, rng, (s * 2.3, 0.05, z), (s, 0, -0.25))
                M.met("Rope", tube([(s * 2.18, 0.05, z - 0.36), (s * 2.18, 0.4, z), (s * 2.18, 0.05, z + 0.36), (s * 2.18, -0.3, z), (s * 2.18, 0.05, z - 0.36)], 0.06, 4))
                a0, v0 = -math.pi / 2 + 0.55 * s, 0.6 + 0.1 * s  # pièce rapportée, plaquée sur les plis
                G = np.array([[surf(a0 + da, v0 + dv, 0.1) for da in np.linspace(-0.3, 0.3, 4)] for dv in np.linspace(0.11, -0.11, 3)])
                m = coque(G, 0.06)
                if (surf(a0, v0, 1.0) - surf(a0, v0)).dot(Vector(m.normales()[5])) < 0:
                    m = coque(G[:, ::-1], 0.06)
                M.met("ClothB", m)
                for da in (-0.24, -0.08, 0.08, 0.24):
                    for dv in (-0.11, 0.11):
                        M.met("Rope", tb([tuple(surf(a0 + da, v0 + dv * 0.7, 0.13)), tuple(surf(a0 + da, v0 + dv * 1.35, 0.1))], 0.026, 4))
            tete_sac(M, rng, (0.03, 0, 5.75))
            chapeau(M, rng, (0.03, 0, 6.33))
            paille_poignet(M, rng, (0, 0, 2.6), (0, 0, -1), 22, 1.1)
            M.met("Rope", tube([tuple(surf(a, 0.42, 0.08)) for a in np.linspace(0, TAU, 45)], 0.08, 5))
        else:  # un bras tombant, longue houppelande bleue, écharpe et corbeau
            M.met("Wood", rondin(rng, (-2.4, 0.05, 5.2), (0.2, 0.05, 4.6), 0.17, 0.15, 6, 4))
            M.met("Wood", rondin(rng, (0, 0.05, 4.6), (2.1, 0.05, 3.3), 0.16, 0.13, 6, 4))
            manteau(M, rng, "ClothB", 4.9, 1.1, 0.55, 1.35, dechire=0.6)
            manche(M, "ClothB", [(-0.3, 0.05, 4.6), (-1.2, 0.05, 4.9), (-2.0, 0.05, 5.05)], [0.5, 0.36, 0.3])
            manche(M, "ClothB", [(0.3, 0.05, 4.45), (1.1, 0.05, 3.95), (1.7, 0.05, 3.55)], [0.5, 0.36, 0.3])
            paille_poignet(M, rng, (-1.95, 0.05, 5.04), (-1, 0, 0.15))
            paille_poignet(M, rng, (1.65, 0.05, 3.58), (0.7, 0, -0.7))
            tete_sac(M, rng, (0.05, -0.08, 5.6), 0.7)
            chapeau(M, rng, (0.05, -0.08, 6.12), "Cloth", 1.15)
            echarpe(M, rng, "Cloth", 4.93)
            # corbeau perché sur le bras haut
            c = Vector((-2.15, 0.0, 5.57))
            corps = tour([(0.01, -0.55), (0.2, -0.3), (0.3, 0.05), (0.2, 0.3), (0.01, 0.42)], 10)
            M.met("Trim", corps.place(c, 0, 0, math.pi / 2 - 0.45))
            M.met("Trim", tour([(0.01, -0.2), (0.19, -0.05), (0.14, 0.14), (0.01, 0.19)], 9).place(c + Vector((0.45, 0, 0.28))))
            M.met("Trim", tb([tuple(c + Vector((0.55, 0, 0.3))), tuple(c + Vector((0.95, 0, 0.22)))], [0.09, 0.01], 5))
            M.met("Trim", boite((0.75, 0.12, 0.09), 0.03).place(c + Vector((-0.65, 0, -0.28)), 0, 0, -0.35))
        for k in range(6):
            a = TAU * k / 6
            M.met("Stone", roche(rng, rng.uniform(0.35, 0.55), 0.6, 1, 0.3).place((0.7 * math.cos(a), 0.65 * math.sin(a), 0.1), a))
        M.boite_col(-0.45, 0.45, -0.4, 0.45, -FOND, 6.0)
        return M
    return lambda: exporter(nom, construire, 3, "Épouvantail : " + ("bras en croix, chemise rouge, chapeau de paille." if variante == 0
                                                                  else "houppelande bleue, chapeau pointu, corbeau sur le bras."))


def ruches():
    def construire(lod):
        M = Modele("ruches")
        rng = M.rng
        for x in (-3.6, 0, 3.6):
            for y in (-0.8, 0.8):
                M.met("Wood", poutre((x, y, -1.2), (x, y, 1.8), 0.4, 0.4, 0.07))
        for y in (-0.5, 0.45):
            M.met("Wood", planche(rng, 8.4, 0.9, 0.28, 0.05, 0.02).place((0, y, 1.93)))
        for x, e in ((-2.7, 1.0), (0.1, 1.1), (2.8, 0.92)):
            pr = [(0.05, 0.0)]
            z, r = 0.0, 1.05
            for k in range(8):  # boudins de paille empilés
                t = k / 8
                r = 1.05 * math.sqrt(max(0.06, 1 - t ** 2.4))
                pr += [(r * 0.93, z), (r * 1.04, z + 0.13), (r * 0.93, z + 0.27)]
                z += 0.27
            pr += [(0.22, z + 0.04), (0.02, z + 0.1)]
            m = tour([(a * e, b * e) for a, b in pr], 18)
            M.met("Straw", m.place((x, rng.uniform(-.1, .1), 2.07), rng.uniform(0, 1)))
            M.met("Trim", boite((0.55 * e, 0.16, 0.34 * e), 0.07).place((x, -1.02 * e, 2.3)))
            M.met("WoodB", boite((0.8 * e, 0.5, 0.1), 0.03).place((x, -1.15 * e, 2.1)))
        for x in (-4.3, 4.3):  # petit auvent
            M.met("Wood", poutre((x, 1.25, -1.2), (x, 1.25, 5.6), 0.34, 0.34, 0.06))
            M.met("Wood", poutre((x, -1.35, -1.2), (x, -1.35, 4.7), 0.34, 0.34, 0.06))
            M.met("Wood", poutre((x, -1.75, 4.65), (x, 1.7, 5.85), 0.26, 0.3, 0.05))
        for k in range(3):
            y0, y1 = -1.95 + k * 1.22, -1.95 + (k + 1) * 1.22 + 0.22
            x = -4.75
            while x < 4.7:
                w = rng.uniform(0.65, 1.05)
                w = min(w, 4.75 - x)
                a, b = Vector((x + w / 2, y0, 4.77 + (y0 + 1.75) * 0.348 + 0.14)), Vector((x + w / 2, y1, 4.77 + (y1 + 1.75) * 0.348 + 0.05))
                M.met("WoodB" if rng.random() < 0.4 else "Wood", poutre(tuple(a), tuple(b), w - 0.04, 0.14, 0.03))
                x += w
        for x, y in ((-3.9, -1.8), (-1.3, 1.7), (1.6, -1.7), (4.6, 0.6), (0.3, 1.8)):
            M.met("Foliage", lame(0.9, 0.34, 0.3, 0.3).place((x, y, 0.0), rng.uniform(0, 6), 0, -0.9))
            for k in range(3):
                hx, hy, h = x + 0.35 + rng.uniform(-.4, .4), y + rng.uniform(-.3, .3), rng.uniform(0.7, 1.4)
                M.met("Foliage", tb([(hx, hy, -0.15), (hx, hy, h)], 0.06, 4))
                M.met("Foliage", lame(0.45, 0.28, 0.2, 0.2).place((hx, hy, h * 0.4), rng.uniform(0, 6), 0, -0.5))
                for i in range(5):
                    M.met("Fleur", lame(0.3, 0.24, 0.1, -0.2).place((hx, hy, h), TAU * i / 5, 0, -0.25))
        M.boite_col(-4.2, 4.2, -1.2, 1.1, -FOND, 4.0)
        M.boite_col(-4.6, -4.1, -1.55, 1.45, -FOND, 5.6)
        M.boite_col(4.1, 4.6, -1.55, 1.45, -FOND, 5.6)
        M.boite_col(-4.75, 4.75, -1.9, 1.9, 4.8, 5.7)
        M.points["abeilles"] = [0.0, -1.5, 3.2]
        return M
    return lambda: exporter("ruches", construire, 3, "Trois ruches de paille sur un banc, sous un auvent de bardeaux.")


def roue(M, rng, c, r, ep=0.28):
    """Roue pleine-rayons dans le plan XZ (axe Y)."""
    pr = [(r * 0.76, -ep / 2), (r, -ep / 2), (r, ep / 2), (r * 0.76, ep / 2), (r * 0.76, -ep / 2)]
    M.met("Wood", tour(pr, 18).va(Matrix.Translation(c) @ Matrix.Rotation(math.pi / 2, 4, "X")))
    fer = [(r, -ep / 2 - 0.02), (r + 0.09, -ep / 2 - 0.02), (r + 0.09, ep / 2 + 0.02), (r, ep / 2 + 0.02), (r, -ep / 2 - 0.02)]
    M.met("Trim", tour(fer, 18).va(Matrix.Translation(c) @ Matrix.Rotation(math.pi / 2, 4, "X")))
    for k in range(4):
        a = TAU * k / 8 + 0.3
        d = Vector((math.cos(a), 0, math.sin(a))) * r * 0.8
        M.met("WoodB", poutre(tuple(Vector(c) - d), tuple(Vector(c) + d), 0.16, 0.2, 0.03))
    M.met("Trim", tour([(0.26, -ep), (0.3, 0), (0.26, ep)], 10).va(Matrix.Translation(c) @ Matrix.Rotation(math.pi / 2, 4, "X")))


def outil(M, rng, sorte, p, penche=(0.0, 0.0)):
    """Outil planté : fer dans la terre, manche vers le haut."""
    x, y, z = p
    haut_ = Vector((x + penche[0], y + penche[1], z + 4.6))
    bas = Vector((x, y, z + (0.55 if sorte != "rateau" else 0.0)))
    d = (haut_ - bas).normalized()
    M.met("WoodB", tb([tuple(bas), tuple(bas.lerp(haut_, 0.5)), tuple(haut_)], [0.13, 0.12, 0.13], 7))
    if sorte == "beche":
        m = boite((0.95, 0.12, 1.3), 0.05)
        m.V[:, 0] *= np.where(m.V[:, 2] < -0.3, 0.75, 1.0)
        M.met("Trim", m.place((x, y, z + 0.15), 0, -math.atan2(penche[1], 4), math.atan2(penche[0], 4)))
        M.met("Wood", tb([tuple(haut_ + Vector((-0.42, 0, 0.05))), tuple(haut_ + Vector((0.42, 0, 0.05)))], 0.13, 7))
    elif sorte == "fourche":
        M.met("Trim", tb([tuple(bas + Vector((-0.45, 0, 0))), tuple(bas + Vector((0.45, 0, 0)))], 0.1, 6))
        for s in (-0.45, -0.15, 0.15, 0.45):
            M.met("Trim", tb([tuple(bas + Vector((s, 0, 0.05))), tuple(bas + Vector((s, 0, 0)) - d * 1.3)], [0.075, 0.03], 5))
    else:  # râteau debout, dents en l'air
        M.met("Wood", tb([tuple(haut_ + Vector((-0.9, 0, 0))), tuple(haut_ + Vector((0.9, 0, 0)))], 0.14, 6))
        for k in range(8):
            s = -0.8 + 1.6 * k / 7
            M.met("Trim", tb([tuple(haut_ + Vector((s, 0, 0))), tuple(haut_ + Vector((s, -0.45, 0.12)))], [0.06, 0.02], 4))


def brouette():
    def construire(lod):
        M = Modele("brouette_outils")
        rng = M.rng
        # caisse évasée en planches : roue vers -X
        for s in (-1, 1):
            for k, (z, y) in enumerate(((1.55, 0.95), (2.05, 1.13), (2.55, 1.31))):
                M.met("Wood" if k != 1 else "WoodB", poutre((-1.55 - 0.16 * k, s * y, z), (1.55 + 0.16 * k, s * y, z), 0.16, 0.48, 0.04, 0.3 * -s))
        for x, s in ((-1.6, -1), (1.6, 1)):
            for k, z in enumerate((1.55, 2.05, 2.55)):
                xx = x + s * 0.16 * k
                M.met("Wood", poutre((xx, -0.95 - 0.18 * k, z), (xx, 0.95 + 0.18 * k, z), 0.16, 0.46, 0.04))
        M.met("Wood", boite((3.1, 2.0, 0.18), 0.04).place((0, 0, 1.32)))
        for s in (-1, 1):
            M.met("Wood", poutre((-2.9, s * 0.42, 1.0), (3.7, s * 1.15, 1.75), 0.24, 0.28, 0.05))  # brancards
            M.met("Wood", poutre((1.1, s * 0.95, 1.4), (1.35, s * 1.0, -0.15), 0.26, 0.26, 0.05))  # pieds
            M.met("Trim", boite((0.14, 0.12, 1.45)).place((0, s * 1.2, 2.05), 0, -0.34 * s))
        roue(M, rng, (-2.6, 0, 0.95), 0.92)
        M.met("Trim", tb([(-2.6, -0.6, 0.95), (-2.6, 0.6, 0.95)], 0.09, 8))
        # chargement : terreau et légumes
        M.met("Earth", tour([(0.01, -0.2), (1.3, 0.0), (0.9, 0.55), (0.45, 0.85), (0.01, 0.95)], 16).place((0, 0, 2.0), e=(1.2, 0.78, 1)).bruite(0.12, 0.6, 3, 2))
        for _ in range(11):
            x, y = rng.uniform(-1.1, 1.1), rng.uniform(-0.6, 0.6)
            r = rng.uniform(0.28, 0.42)
            M.met("Legume", roche(rng, r, 0.85, 2, 0.15, 2).place((x, y, 2.75 - 0.18 * (x * x + y * y))))
            M.met("Foliage_B", lame(0.85, 0.45, 0.2, 0.2).place((x, y, 2.85 - 0.18 * (x * x + y * y)), rng.uniform(0, 6), 0, -0.45))
        outil(M, rng, "beche", (3.7, 1.9, 0), (0.25, 0.3))
        outil(M, rng, "fourche", (5.0, 1.4, 0.85), (-0.3, 0.2))
        outil(M, rng, "rateau", (6.2, 1.9, 0), (0.15, -0.2))
        for x, y in ((3.7, 1.9), (5.0, 1.4), (6.2, 1.9)):
            M.met("Earth", tour([(0.75, -0.3), (0.55, 0.12), (0.2, 0.24), (0.01, 0.2)], 10).place((x, y, 0)).bruite(0.08, 0.4, 7, 2))
        M.boite_col(-3.6, 2.0, -1.45, 1.45, -FOND, 2.8)
        M.boite_col(2.0, 3.8, -1.25, 1.25, 0.9, 1.9)
        M.boite_col(3.4, 6.5, 1.2, 2.3, -FOND, 4.6)
        return M
    return lambda: exporter("brouette_outils", construire, 3, "Brouette chargée de légumes et trois outils plantés.")


def abreuvoir():
    def construire(lod):
        M = Modele("abreuvoir_pre")
        rng = M.rng
        # auge taillée : fond, quatre parois épaisses, rebords usés
        L, W = 8.0, 3.2
        M.met("Stone", boite((L - 0.3, W - 0.3, 0.6), 0.18).place((0, 0, 0.75)))
        for s in (-1, 1):
            x = -L / 2
            for l in (2.6, 3.1, 2.3):
                m = boite((l - 0.05, 0.55, 1.5), 0.17)
                m.V += np.array([[rng.uniform(-.04, .04) for _ in range(3)]] * len(m.V))
                M.met("Stone", m.place((x + l / 2, s * (W / 2 - 0.27), 1.65)))
                x += l
            M.met("StoneB", boite((0.6, W - 1.0, 1.5), 0.17).place((s * (L / 2 - 0.3), 0, 1.65)))
            M.met("StoneB", boite((1.1, W - 0.2, 0.5 + 1.6), 0.22).place((s * 2.6, 0, -0.45)))
        M.met("Water", boite((L - 1.1, W - 1.0, 0.7)).place((0, 0, 1.6)))
        # borne et goulot
        M.met("StoneB", boite((1.3, 1.1, 4.4 + 1.0), 0.28).place((-L / 2 - 0.75, 0, 1.7)))
        M.met("Stone", boite((1.6, 1.4, 0.45), 0.2).place((-L / 2 - 0.75, 0, 4.6)))
        M.met("Trim", tb([(-L / 2 - 0.2, 0, 3.6), (-L / 2 + 0.55, 0, 3.55), (-L / 2 + 0.75, 0, 3.3)], 0.14, 8))
        M.met("Water", tb([(-L / 2 + 0.76, 0, 3.3), (-L / 2 + 1.0, 0, 2.7), (-L / 2 + 1.1, 0, 1.9)], [0.09, 0.075, 0.11], 6))
        for _ in range(12):
            x = rng.uniform(-L / 2, L / 2)
            y = rng.choice((-1, 1)) * (W / 2 - 0.15)
            q = roche(rng, rng.uniform(0.18, 0.38), 0.4, 1, 0.4)
            M.met("Moss", q.place((x, y * 1.02, rng.choice((2.38, 0.35)))))
        for k in range(10):
            a = TAU * k / 10
            M.carte("Herbe", CULTURES, 3, 2, ((L / 2 + 0.5) * math.cos(a), (W / 2 + 0.55) * math.sin(a), -0.1),
                    (-math.sin(a), math.cos(a), 0), (0, 0, 1), 1.3, rng.uniform(0.7, 1.1), (0, 0, 1))
        M.mats["Herbe"] = ((112, 140, 62), "Grass", None)
        M.boite_col(-L / 2, L / 2, -W / 2, W / 2, -FOND, 2.4)
        M.boite_col(-L / 2 - 1.55, -L / 2, -0.7, 0.7, -FOND, 4.8)
        M.points["eau"] = [0.0, 0.0, 1.95]
        return M
    return lambda: exporter("abreuvoir_pre", construire, 3, "Auge de pierre des prés, borne et goulot.")


def buche(M, rng, x, z, y0, y1, r):
    """Bûche couchée le long de Y : écorce sombre, bouts clairs en retrait."""
    a = rng.uniform(0, 1)
    n = 9
    ecorce = tube([(x, y0, z), (x + rng.uniform(-.05, .05), (y0 + y1) / 2, z + rng.uniform(-.04, .04)), (x, y1, z)], r, n, True)
    M.met("Wood", ecorce)
    for y, s in ((y0, -1), (y1, 1)):
        m = tour([(0.01, -0.12), (r * 1.0, -0.12), (r * 0.99, 0.0), (r * 0.82, 0.05), (0.01, 0.06)], n)
        M.met("WoodB", m.va(Matrix.Translation((x, y, z)) @ Matrix.Rotation(-s * math.pi / 2, 4, "X") @ Matrix.Rotation(a, 4, "Z")))


def tas_de_bois():
    def construire(lod):
        M = Modele("tas_de_bois")
        rng = M.rng
        r = 0.48
        for j in range(5):
            x = -3.6 + (r if j % 2 else 0)
            while x < 3.6 - (r if j % 2 else 0) + 0.1:
                rr = r * rng.uniform(0.82, 1.08)
                dy = rng.uniform(-.22, .22)
                buche(M, rng, x + rng.uniform(-.04, .04), 0.55 + j * r * 1.75, -1.7 + dy, 1.7 + dy, rr)
                x += r * 2.02
        for y in (-1.2, 1.2):
            M.met("Wood", rondin(rng, (-4.4, y, 0.12), (4.4, y, 0.12), 0.24, 0.24, 7, 4))
        for x in (-4.35, 4.35):
            for y, h in ((-1.55, 5.0), (1.55, 5.9)):
                M.met("Wood", poutre((x, y, -1.5), (x, y, h), 0.36, 0.36, 0.07))
        x = -4.8
        while x < 4.7:  # toit de planches en pente vers l'avant
            w = min(rng.uniform(0.8, 1.15), 4.8 - x)
            M.met("WoodB" if rng.random() < 0.35 else "Wood", poutre((x + w / 2, -2.25, 4.95 + rng.uniform(0, .06)), (x + w / 2, 2.15, 6.15), w - 0.03, 0.18, 0.03))
            x += w
        for y in (-1.55, 1.55):
            z = 4.95 + (y + 2.25) * 0.2727 - 0.24
            M.met("Wood", poutre((-4.6, y, z), (4.6, y, z), 0.26, 0.3, 0.05))
        # billot et hache
        M.met("Wood", tour([(1.0, -1.0), (0.92, 1.5), (0.8, 1.52), (0.01, 1.5)], 14).place((6.0, -0.6, 0)).bruite(0.06, 0.6, 9, 2))
        M.met("WoodB", tour([(0.8, 1.5), (0.8, 1.56), (0.01, 1.57)], 14).place((6.0, -0.6, 0)))
        M.met("Trim", boite((0.85, 0.16, 0.65), 0.05).place((6.05, -0.6, 1.72), 0, 0, -0.5))
        M.met("WoodB", tb([(6.3, -0.6, 1.85), (7.0, -0.6, 3.05)], 0.11, 7))
        for _ in range(5):
            a = rng.uniform(0, TAU)
            buche(M, rng, 6.0 + 1.7 * math.cos(a), 0.22, -0.6 + 1.5 * math.sin(a) - 0.45, -0.6 + 1.5 * math.sin(a) + 0.45, 0.24)
        M.boite_col(-4.5, 4.5, -1.95, 1.95, -FOND, 4.7)
        M.boite_col(-4.8, 4.8, -2.25, 2.2, 4.7, 6.2)
        M.boite_col(5.1, 6.9, -1.5, 0.3, -FOND, 1.55)
        return M
    return lambda: exporter("tas_de_bois", construire, 3, "Bûches rangées sous un appentis, billot et hache.")


MODELES = {
    "meule_conique": meule_conique(),
    "meule_coiffee": meule_coiffee(),
    "meule_entamee": meule_entamee(),
    "gerbes_ble": gerbes(),
    "bottes_foin": bottes(),
    "epouvantail_a": epouvantail("epouvantail_a", 0),
    "epouvantail_b": epouvantail("epouvantail_b", 1),
    "ruches": ruches(),
    "brouette_outils": brouette(),
    "abreuvoir_pre": abreuvoir(),
    "tas_de_bois": tas_de_bois(),
}


def vue(places, cam, cible, focale=40, joueurs=(), **k):
    def f(chemin):
        sc = Scene()
        for p in places:
            sc.poser(*p)
        for j in joueurs:
            sc.joueur(*j)
        sc.rendre(chemin, cam, cible, focale, **k)
    return f


VUES = {
    "meules": vue([("meule_conique", -12, 0), ("meule_coiffee", 0, 0), ("meule_entamee", 12, -1)], (4, -40, 13), (0, 0, 4), 36, [(6, -7)]),
    "foin": vue([("gerbes_ble", -5, 0), ("bottes_foin", 6, 1)], (0, -19, 9), (0, 0, 1.8), 38, [(0.5, -2)]),
    "epouvantails": vue([("epouvantail_a", -3.2, 0), ("epouvantail_b", 3.2, 0)], (1.5, -17, 6), (0, 0, 3.6), 45),
    "ruches": vue([("ruches", 0, 0)], (6, -13, 7), (0, 0, 2.6), 38, [(-7, -2)]),
    "brouette": vue([("brouette_outils", -1.5, 0)], (-3, -13, 8), (0.8, 0.5, 2), 38, [(-6.5, 0)]),
    "abreuvoir": vue([("abreuvoir_pre", 0, 0)], (6, -13, 8), (-0.5, 0, 1.8), 40, [(7, 0)]),
    "tas_de_bois": vue([("tas_de_bois", -1, 0)], (8, -17, 8), (0.8, 0, 2.6), 40, [(-8, -2)]),
}
