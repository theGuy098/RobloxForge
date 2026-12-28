"""Temple-Colosse : la peau du colosse percée de ses portes, la main praticable, le pont, les terrasses d'eau, le bassin,
les racines et la jungle qui le tiennent, la Volière et le Jardin sur les épaules, le jardin du giron, l'allée des veilleurs."""
from temple_colosse_interieur import *  # noqa: F401,F403
import val_daube_nature_colosse as VC

PEAU = _peau = None


def bvh_tout():
    global _peau
    if _peau is None:
        m = Maille(np.zeros((0, 3)), [])
        for l in LOTS.values():
            for q in l:
                m.plus(q)
        _peau = m.bvh()
    return _peau


# portes du corps : (os, centre, dimensions) des faces retirées ; le cadre de pierre cache le bord
PORTES_CORPS = [
    (("bassin", "buste"), (0, 372, 209), (30, 44, 36)),                 # giron -> puits
    (("buste", "tete"), (-178, 355, 940), (90, 30, 37)),                # gorge -> volière
    (("buste", "tete"), (62, 355, 994), (90, 30, 37)),                  # gorge -> jardin (par l'oreille)
    (("avant_d", "main_d"), (-96, -262, 107), (28, 70, 36)),            # paume -> salle du poignet
]
GROUPES = {"peau_tete": ("tete", "nimbe"), "peau_buste": ("buste",), "peau_bassin": ("bassin",), "peau_epaules": ("epaule_d", "epaule_g"),
           "peau_bras_d": ("bras_d", "avant_d"), "peau_bras_g": ("bras_g", "avant_g", "main_g"), "peau_main": ("main_d",),
           "peau_jambe_d": ("cuisse_d", "jambe_d", "pied_d"), "peau_jambe_g": ("cuisse_g", "jambe_g", "pied_g"), "peau_nimbe": ("nimbe_c",)}


def peau():
    pris = set()
    for nom, os_ in GROUPES.items():
        k = kit(nom, "colosse")
        for (o, mat), l in LOTS.items():
            if o not in os_:
                continue
            pris.add(o)
            for m in l:
                for cibles, c, d in PORTES_CORPS:
                    if o in cibles and mat in ("Peau", "PeauB", "Bronze", "Poli"):
                        q = np.array([m.V[list(f)].mean(0) for f in m.F])
                        garde = (np.abs(q - c) > np.array(d) / 2).any(1)
                        if not garde.all():
                            m = compacter(Maille(m.V, [f for f, g in zip(m.F, garde) if g])) if garde.any() else None
                            if m is None:
                                break
                if m is not None:
                    k.met(mat, m)
        P(nom, 0, 0)
    assert pris == {o for o, _ in LOTS}, {o for o, _ in LOTS} - pris


def boite_membre(m, e=.84, mini=16):
    """Collision d'un morceau : boîte alignée sur son grand axe."""
    V = m.V
    c = V.mean(0)
    w, U = np.linalg.eigh(np.cov((V - c).T))
    d = U[:, 2] if U[2, 2] >= 0 else -U[:, 2]
    rz, pente = math.atan2(-d[0], d[1]), math.atan2(d[2], math.hypot(d[0], d[1]))
    R = np.array(Matrix.Rotation(rz, 3, "Z") @ Matrix.Rotation(pente, 3, "X"))
    q = (V - c) @ R
    lo, hi = np.percentile(q, 3, 0), np.percentile(q, 97, 0)
    t = (hi - lo) * e
    if max(t) < mini:
        return
    bat.col(tuple(c + R @ ((lo + hi) / 2)), tuple(float(v) for v in t), rz, pente)


def collisions_peau():
    for (o, mat), l in LOTS.items():
        if mat in ("Peau", "PeauB") and o in ("pied_d", "pied_g", "jambe_d", "jambe_g", "cuisse_d", "cuisse_g", "epaule_d", "epaule_g"):
            for m in l:
                boite_membre(m)
        if o == "main_d" and mat in ("Peau", "PeauB"):
            for m in l:
                t = m.V.max(0) - m.V.min(0)
                if t.max() < 150:                       # doigts ; la paume a sa place dallée
                    boite_membre(m, .8)
    # hanches au niveau du giron
    co = Coque(TORSE, lambda z: (0, 486), 190, 262, 4, 48, 12)
    co.murs(192, 250, 32, [(-math.pi / 2, 14)], 10)


# ------------------------------------------------------------------ la main, le pont, les terrasses

def la_main():
    k = kit("main_escalier", "dehors")
    X, L = -40, 32
    n, y0, y1, h = 90, -790, -462, 90
    Y = np.linspace(y0, y1, n + 1)
    for i in range(n):
        k.met("Claire" if i % 10 == 9 else "Dalles", bloc(X - L / 2, X + L / 2, Y[i], min(y1 + 3, Y[i] + 7.4), i - 1.6, i + 1, .12))
    p = (y1 - y0) / n
    for s in (-1, 1):
        x0, x1 = sorted((X + s * L / 2, X + s * (L / 2 + 4)))
        k.met("Verte", yz(extrude([(y0 - 2, -2), (y0 + 40, -2), (y1, h - 16), (y1, h + 3.4), (y0 - 2, 3.4)], x0, x1, .5)))
        k.met("Claire", yz(extrude([(y0 - 4, 3), (y0 + 4, 3), (y1, h + 3), (y1, h + 5), (y0 + 2, 5.4), (y0 - 4, 5.4)], x0 - .7, x1 + .7, .5)))
        for i in range(5):                                       # attaches de bronze sur les phalanges
            y = y0 + 90 + i * 55
            z = (y - y0) / p
            k.met("Bronze", tube([(X + s * 18, y, z - 3), (X + s * 26, y, z - 4), (X + s * 33, y, z - 14)], 2.0, 8))
            k.met("Bronze", bloc(X + s * 18.2 - 1, X + s * 18.2 + 1, y - 4, y + 4, z - 6, z + 5.6, .4))
    for s in (-1, 1):                                            # deux bornes au pied
        k.met("Verte", extrude([(-6, 0), (6, 0), (4.4, 15), (6.4, 18), (6.4, 20), (-6.4, 20), (-6.4, 18), (-4.4, 15)], -5, 5, .7).place((X + s * 26, y0 - 6, 0)))
        for m in anneau_brise(3.6, 2.2, .8, pas=6):
            k.met("Bronze", m.place((X + s * 26, y0 - 10.8, 9)))
        k.met("Bronze", tour([(1.4, 20), (3.6, 21), (5, 24), (4.6, 24.6), (.01, 23)], 14).place((X + s * 26, y0 - 6, 0)))
        k.met("Flamme", flamme(5, 2.2, s).place((X + s * 26, y0 - 6, 23)))
        k.lumiere((X + s * 26, y0 - 6, 29), (255, 190, 110), 46, 1.4)
    k.met("Mousse", [pierre(alea(f"me{i}"), (9, 4, 1.3), 1).place((X + (-1) ** i * 15, y0 + 40 + i * 47, (40 + i * 47) / p + 3.2)) for i in range(6)])
    P("main_escalier", 0, 0)
    bat.col_rampe((X, y0, 0), (X, y1, h), L, 2)
    for s in (-1, 1):
        a = math.atan2(h, y1 - y0)
        bat.col((X + s * (L / 2 + 2), (y0 + y1) / 2, h / 2 + 3), (4, math.hypot(h, y1 - y0), 8), 0, a)
        C(X + s * 26 - 6, X + s * 26 + 6, y0 - 11, y0 - 1, 0, 20)
    # la place dans la paume
    cx, cy, z = -46, -375, 90
    c = [(cx + 98 * math.cos(a) * (1 + .03 * math.cos(3 * a)), cy + 92 * math.sin(a)) for a in np.arange(48) * TAU / 48]
    k = kit("main_place", "dehors")
    plancher(k, "Dalles", [c], z)
    k.met("Claire", profil([(-.5, -7), (1.6, -7), (2.6, -3), (2.6, .2), (-1.5, .3)], [(x, y, z) for x, y in c], True))
    k.met("Sombre", profil([(-6, -20), (-1.5, -7), (-6, -7)], [(x, y, z) for x, y in c], True))
    for r0, r1, mat in ((62, 58, "Claire"), (30, 27, "Claire")):
        k.met(mat, disque(r0, z + .14, 48, r1).place((cx, cy, 0)))
    for q in range(3):
        k.met("Bronze", extrude(secteur((0, 0), 43, 50, 120 * q + 8, 120 * q + 112, 16), -.1, .22, .05, "xy").place((cx, cy, z)))
    ouv = [(-90, 17), (90 + 30, 0), (8, 16), (100, 24)]
    seg = []
    for i in range(48):                                          # garde-corps bas, ouvert à l'escalier, au pont et au poignet
        a = (i + .5) * 7.5
        if any(abs((a - b + 180) % 360 - 180) < w for b, w in ((270, 11), (14, 12), (118, 22))):
            seg.append(None)
        else:
            seg.append((c[i], c[(i + 1) % 48]))
    lot = []
    for s in seg + [None]:
        if s:
            lot = lot + [s[1]] if lot else [s[0], s[1]]
        elif lot:
            garde_contour(k, [(x + (cx - x) * .03, y + (cy - y) * .03) for x, y in lot], z)
            lot = []
    rng = alea("paume")
    for i in range(9):
        a = rng.random() * TAU
        k.met("Mousse", pierre(rng, (rng.uniform(9, 20), rng.uniform(7, 13), rng.uniform(.8, 1.8)), 1).place((cx + 78 * math.cos(a), cy + 74 * math.sin(a), z), a))
        k.met("Feuille", fougere(rng, 7, rng.uniform(5, 9), (cx + 84 * math.cos(a), cy + 79 * math.sin(a), z)))
    for s in (-1, 1):                                            # deux vasques hautes devant la porte du poignet
        k.met("Verte", tour([(5, 0), (5.4, 1.4), (3, 3), (2.2, 9), (3, 12), (7, 15), (7.4, 17), (6.4, 17), (.01, 15)], 16).place((cx - 38 + s * 25, cy + 66, z)))
        k.met("Flamme", flamme(6, 3, s).place((cx - 38 + s * 25, cy + 66, z + 15)))
        k.lumiere((cx - 38 + s * 25, cy + 66, z + 23), (255, 190, 110), 50, 1.6)
        C(cx - 38 + s * 25 - 5, cx - 38 + s * 25 + 5, cy + 61, cy + 71, z, z + 16)
    P("main_place", 0, 0)
    sol_col([c], z, 12)
    C(X - 16, X + 16, y1 - 6, cy - 70, z - 8, z)
    bat.point("La Main ouverte", cx, cy, z)
    # salle du poignet : petite rotonde dans la manchette
    c0, R = (-104, -204), 42
    k = kit("poignet", "dehors")
    m = tour([(R, z - 1), (R, z + 44), (R - 10, z + 54), (.01, z + 58)], 32)
    q = np.array([m.V[list(f)].mean(0) for f in m.F])
    porte = (np.abs(q[:, 0] - 8) < 12) & (q[:, 1] < 0) & (q[:, 2] < z + 40)
    m.F = [f[::-1] for f, t in zip(m.F, porte) if not t]
    k.met("Sombre", compacter(m).place((*c0, 0)))
    plancher(k, "DallesB", [cercle(c0, R, 32)], z)
    plancher(k, "Dalles", [[(-111, -292), (-81, -292), (-81, -236), (-111, -236)]], z + .05)
    for s in (-1, 1):
        k.met("Verte", bloc(-96 + s * 15 - 2, -96 + s * 15 + 2, -286, -238, z - 1, z + 34, .5))
    k.met("Verte", bloc(-113, -79, -286, -238, z + 33, z + 38, .5))
    tmp = Piece(bat, "tmp", "dehors")
    baie(tmp, 13, 11, 32, w=6, y=-5, fond=3)
    for mat, l in tmp.lots.items():
        for q in l:
            k.met(mat, q.place((-96, -286, z)))
    for i in range(6):                                           # bielles : la nacelle monte entre elles
        a = TAU * i / 6 + .3
        if math.sin(a) < -.6:
            continue
        x, y = c0[0] + 33 * math.cos(a), c0[1] + 33 * math.sin(a)
        k.met("Bronze", tour([(4.6, z), (4.6, z + 3), (3, z + 4), (3, z + 26), (4.2, z + 27), (4.2, z + 30), (2.1, z + 31), (2.1, z + 58)], 14).place((x, y, 0)))
        k.met("Poli", tour([(2.2, z + 31), (2.2, z + 50)], 12).place((x, y, 0)))
    k.met("Bronze", tour([(17, z), (17, z + 1.2), (15.6, z + 1.6), (.01, z + 1.6)], 32).place((*c0, 0)))
    for i in range(8):
        a = TAU * i / 8 + .2
        if i in (5, 6):
            continue
        k.met("Bronze", tube([(c0[0] + 15.6 * math.cos(a), c0[1] + 15.6 * math.sin(a), z + 1.5), (c0[0] + 15.6 * math.cos(a), c0[1] + 15.6 * math.sin(a), z + 13), (c0[0] + 3 * math.cos(a), c0[1] + 3 * math.sin(a), z + 20)], .6, 6))
    k.met("Fer", tube([(c0[0], c0[1], z + 20), (c0[0], c0[1], z + 57)], .8, 6))
    k.met("Ambre", tour([(16.2, z + 1.3), (16.2, z + 1.72), (15.8, z + 1.75)], 32).place((*c0, 0)))
    k.lumiere((c0[0], c0[1], z + 30), (255, 196, 120), 52, 1.6)
    P("poignet", 0, 0)
    sol_col([cercle(c0, R, 24)], z, 6)
    C(-112, -80, -300, -232, z - 6, z)
    for q in range(16):
        a = TAU * (q + .5) / 16
        if abs(math.atan2(math.sin(a + math.pi / 2 - .19), math.cos(a + math.pi / 2 - .19))) > .42:
            bat.col((c0[0] + (R + 3) * math.cos(a), c0[1] + (R + 3) * math.sin(a), z + 24), (6, 18, 48), a)
    for s in (-1, 1):
        C(*sorted((-96 + s * 14, -96 + s * 20)), -290, -236, z, z + 40)
    bat.point("Salle du Poignet", c0[0], c0[1] + 22, z)


def ruban_plan(axe, larg):
    """Bords gauche et droit d'un chemin 3D."""
    Q = np.asarray(axe, float)
    d = np.gradient(Q[:, :2], axis=0)
    d /= np.linalg.norm(d, axis=1, keepdims=True)
    n = np.stack([-d[:, 1], d[:, 0]], 1) * larg / 2
    return np.column_stack([Q[:, :2] + n, Q[:, 2]]), np.column_stack([Q[:, :2] - n, Q[:, 2]])


def chemin_lisse(pts, n):
    return interp(np.column_stack([np.arange(len(pts)), np.asarray(pts, float)]), n)[:, 1:]


def pont_de_pierre(nom, pts, larg, arches, zpied, n=36, ep=6):
    """Pont de pierre courbe : tablier, voûtes jusqu'à zpied, garde-corps, collisions."""
    A = chemin_lisse(pts, n)
    G, D = ruban_plan(A, larg)
    k = kit(nom, "dehors")
    V = np.concatenate([G, D])
    dalle_ = Maille(V, [(i + n, i + 1 + n, i + 1, i) for i in range(n - 1)])
    k.met("Dalles", dalle_)
    s = np.linspace(0, arches, n)
    creux_ = np.sin(math.pi * (s % 1.0)) ** .55
    bas = np.array([a[2] - ep - (1 - c) * (a[2] - ep - zpied) for a, c in zip(A, creux_)])
    for B, sens in ((G, 1), (D, -1)):
        W = np.concatenate([B, np.column_stack([B[:, :2], bas])])
        F = [(i, i + 1, i + 1 + n, i + n) for i in range(n - 1)]
        k.met("Verte", Maille(W, [f if sens > 0 else f[::-1] for f in F]))
    W = np.concatenate([np.column_stack([G[:, :2], bas]), np.column_stack([D[:, :2], bas])])
    k.met("Sombre", Maille(W, [(i, i + 1, i + 1 + n, i + n) for i in range(n - 1)]))
    for B in (G, D):
        k.met("Claire", tube([(x, y, z - .3) for x, y, z in B], 1.3, 6))
    for B in (G, D):
        k.met("Claire", tube([(x, y, z + 4.6) for x, y, z in B], 1.0, 6))
        for i in range(0, n, 3):
            k.met("Verte", bloc(-1.6, 1.6, -1.6, 1.6, 0, 6.2, .4).place(tuple(B[i])))
            k.met("Bronze", tour([(1.7, 6), (1.7, 6.8), (.01, 8)], 8).place(tuple(B[i])))
    rng = alea(nom)
    for _ in range(7):
        i = rng.randrange(2, n - 2)
        B = G if rng.random() < .5 else D
        t_, fe = liane(B[i][0], B[i][1], B[i][2], max(zpied + 4, B[i][2] - rng.uniform(20, 46)), rng, .4, 12, 2, 3.4)
        k.met("Racine", t_)
        k.met("Feuille", fe)
    P(nom, 0, 0)
    for i in range(0, n - 1, 3):
        j = min(n - 1, i + 3)
        bat.col_rampe(tuple(A[i]), tuple(A[j]), larg + 1, 3)
        for B in (G, D):
            a, b = B[i], B[j]
            bat.col((*(a[:2] + b[:2]) / 2, (a[2] + b[2]) / 2 + 3), (2, float(np.linalg.norm(b[:2] - a[:2])) + 1, 6), math.atan2(-(b[0] - a[0]), b[1] - a[1]))
    return A


def eau(k, x0, x1, y0, y1, z):
    pan(k, "Eau", [(x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z)])


def nappe_d_eau(k, x0, x1, y, z0, z1, avance=5, n=14, s=0):
    """Cascade : rideau bombé, deux faces, haut arrondi."""
    X = np.linspace(x0, x1, n)
    prof = [(0, 0), (.35, -.02), (.7, -.12), (.9, -.35), (1.0, -.7), (1.06, -1)]
    G = np.array([[(x, y - avance * a - .5 * math.sin(x * 1.1 + s) * (b < -.05), z0 + (z0 - z1) * b) for x in X] for a, b in prof])
    k.met("Cascade", deux_faces(grille_maille(G)))
    r = alea(f"ec{x0}{y}{z0}")
    for _ in range(int((x1 - x0) / 5)):                         # écume
        k.met("Cascade", pierre(r, (r.uniform(2, 5), r.uniform(1.5, 3), r.uniform(.6, 1.4)), 1).place((r.uniform(x0, x1), y - avance - r.uniform(0, 4), z1)))


NIV = ((22, -80, -20), (44, -20, 40), (66, 40, 160))


def terrasses():
    k = kit("terrasses", "dehors")
    rng = alea("terrasses")
    XB = 240
    for q, (z, y0, y1) in enumerate(NIV):
        bas = z - 22
        k.met("Verte" if q % 2 == 0 else "Grise", Maille([(-XB, y0, bas - (4 if q == 0 else 0)), (XB, y0, bas - (4 if q == 0 else 0)), (XB, y0, z), (-XB, y0, z)], [(0, 1, 2, 3)]))
        k.met("Claire", profil(CORNICHE, [(-XB, y0, z - 5.2), (XB, y0, z - 5.2)]))
        k.met("Claire", profil(PLINTHE, [(-XB, y0, bas), (XB, y0, bas)]))
        for s in (-1, 1):
            m = Maille([(s * XB, y0, -4), (s * XB, 160, -4), (s * XB, 160, z), (s * XB, y0, z)], [(0, 1, 2, 3)])
            k.met("Verte", m if s > 0 else Maille(m.V, [(3, 2, 1, 0)]))
        for x in range(-220, 221, 40):                          # contreforts et agrafes
            if any(abs(x - e) < 24 for e in (-172, 190)):
                continue
            k.met("Claire", extrude([(-4, 0), (4, 0), (3, 17), (-3, 17)], -3, 0, .5).place((x, y0, bas)))
            k.met("Bronze", queue_aronde(6, 2.6, .5).place((x, y0 - 3, bas + 12)))
        # sol : dalles autour des bassins
        xs = [(-240, -200), (-144, 60), (120, 160), (222, 240)] if q < 2 else [(-240, 240)]
        pan(k, "Dalles", [(-XB, y0, z), (XB, y0, z), (XB, y1, z), (-XB, y1, z)])
        C(-XB, XB, y0, y1, -4, z)
    # gradins d'eau : trois bassins par niveau, trop-pleins qui tombent au niveau d'en dessous
    bass = {0: ((-120, 40), (100, 158)), 1: ((-120, 40), (100, 158)), 2: ((-226, -120), (150, 226))}
    for q, (z, y0, y1) in enumerate(NIV):
        for x0, x1 in bass[q]:
            a, b = (y0 + 4, y1 - 12) if q < 2 else (y0 + 6, y0 + 52)
            for t in (rect(x0, x1, a, b, z),):
                k.met("Claire", profil([(0, 0), (0, 2.8), (-.6, 3.4), (-3, 3.4), (-3.4, 3), (-3.4, 0)], t, True))
            eau(k, x0 + 3.2, x1 - 3.2, a + 3.2, b - 3.2, z + 2.5)
            nappe_d_eau(k, (x0 + x1) / 2 - 14, (x0 + x1) / 2 + 14, a, z + 3.0, z - 21.5 + (2.6 if q else 0), 6, s=x0)
            k.met("Claire", bloc((x0 + x1) / 2 - 15.5, (x0 + x1) / 2 + 15.5, a - 5.6, a + 1, z + 1.2, z + 2.6, .4))
            C(x0, x1, a, b, z, z + 3.4)
            for _ in range(3):
                x, y = rng.uniform(x0 + 8, x1 - 8), rng.uniform(a + 8, b - 8)
                k.met("Feuille", disque(rng.uniform(2, 4), z + 2.65, 10).place((x, y, 0)))
                k.met("Fleur", touffe(rng, 8, 2.0, .9, (x, y, z + 2.6), (.5, 1.2), 2))
    for i in range(16):
        x, q = rng.uniform(-230, 230), rng.randrange(3)
        z, y0, y1 = NIV[q]
        if any(abs(x - e) < 26 for e in (-172, 190, 110)):
            continue
        k.met("Feuille" if i % 2 else "FeuilleB", fougere(rng, 8, rng.uniform(8, 14), (x, y1 - 5 if q < 2 else y0 + 58, z)))
        k.met("Mousse", pierre(rng, (rng.uniform(12, 26), 6, 2), 1).place((x, y0 + 1, z - .2)))
        _, fe = liane(x, y0 - 4, z, z - rng.uniform(10, 21), rng, .3, 10, 2, 3.2)
        k.met("Feuille", fe)
    P("terrasses", 0, 0)
    L = escalier("escalier_terrasse", 22, 36, 1.0, 1.5, "Claire", "Verte", True, "dehors")
    for x in (-172, 190):
        for z, y0, _ in NIV:
            P("escalier_terrasse", x, y0 - L, z - 22)
    bat.point("Terrasses des Eaux", 0, 110, 66)


def porte_tablier():
    """La grande porte : deux gardiens de pierre portent un linteau en enclume ; 60 de large, 78 de haut. Remplace deux travées de façade."""
    k = kit("porte_tablier", "dehors")
    H, W = 78, 31
    for s in (-1, 1):
        k.met("Verte", extrude([(s * W, 0), (s * 80, 0), (s * 80, 110), (s * 25, 110), (s * 25, H)], -8, 6, .8))
        k.met("Claire", extrude([(s * W, 0), (s * (W + 9), 0), (s * (W + 3), H), (s * 25, H)], -14, 7, .7))
        k.met("Claire", bloc(*sorted((s * (W - 1), s * (W + 12))), -17, 8, 0, 7, .7))
        for z in (22, 44, 63):
            k.met("Bronze", queue_aronde(8, 4, .7).place((s * (W + 4.6 - z * .07), -13.8, z)))
        k.met("Relief", bloc(*sorted((s * 50, s * 74)), -9.4, -7, 10, 66, .5))
        tmp = Piece(bat, "tmp", "dehors")
        cadre(tmp, "Claire", *sorted((s * 48, s * 76)), 8, 68, 2.4, -8, 1.8)
        for m in tmp.lots["Claire"]:
            k.met("Claire", m)
        k.met("Claire", bloc(*sorted((s * 77, s * 86)), -14, 2, 0, 112, 1))
        for z in (30, 70, 100):
            k.met("Bronze", bloc(*sorted((s * 76.4, s * 86.6)), -14.6, -10, z, z + 3, .5))
    k.met("Claire", extrude([(-58, H + 14), (-44, H), (44, H), (58, H + 14), (58, H + 19), (-58, H + 19)], -17, 6, 1))
    k.met("Bronze", extrude([(-9, H - 3), (9, H - 3), (13, H + 17), (-13, H + 17)], -19, -16, .6))
    for m in anneau_brise(6.4, 4, 1.1, a0=.52):
        k.met("Poli", m.place((0, -18.8, H + 8)))
    k.met("Frise", bloc(-80, 80, -10, 4, H + 19, 110, .6))
    k.met("Claire", profil(ech(CORNICHE, 1.4), [(-82, -10, 110), (82, -10, 110)]))
    # vantaux de bronze repoussés contre l'intérieur, l'un à demi arraché par une racine
    for s, a in ((-1, 1.32), (1, 1.12)):
        v = Matrix.Translation((s * 30, 6, 0)) @ Matrix.Rotation(-s * a, 4, "Z")
        for mat, m in (("Bronze", bloc(*sorted((0, -s * 29)), -1.4, 1.4, 1, 74, .4)), ("Poli", bloc(*sorted((-s * 3, -s * 26)), -2.2, 2.2, 34, 37, .4))):
            k.met(mat, m.va(v))
        for z in (8, 42):
            for m in (bloc(*sorted((-s * 4, -s * 25)), -2, 2, z, z + 24, .6),):
                k.met("Bronze", m.va(v))
    rng = alea("porte")
    for i, (x, z) in enumerate(((-52, 112), (-20, 113), (34, 113), (62, 112))):
        k.met("Racine", racine([(x, -4, z + 6), (x + rng.uniform(-6, 6), -15, z - 10), (x + rng.uniform(-10, 10), -17, z - 40), (x * 1.25, -18, z - 74), (x * 1.4, -28, .5)], rng.uniform(2.4, 4), 1.2, 10, 6, i))
    for i in range(9):
        t_, fe = liane(rng.uniform(-24, 24), -14, H + 2, rng.uniform(44, 66), rng, .35, 12, 1.6, 3)
        k.met("Racine", t_)
        k.met("Feuille" if i % 2 else "FeuilleB", fe)
    for s in (-1, 1):
        k.lumiere((s * 40, -24, 30), (255, 190, 110), 58, 1.6)
    P("porte_tablier", 0, 160, 66)
    for s in (-1, 1):
        C(*sorted((s * W, s * 86)), 146, 168, 66, 176)


# ------------------------------------------------------------------ végétation (kits posés en nombre)

def arbre(nom, h, r, rng, couronnes=6, fleurs=False):
    """Grand arbre de jungle : contreforts, tronc torse, étages de feuillage en dômes de feuilles."""
    k = kit(nom, "jungle")
    px, py = rng.uniform(-.07, .07) * h, rng.uniform(-.07, .07) * h
    tronc = [(0, 0, -2), (px * .2, py * .2, h * .25), (px * .8, py * .5, h * .5), (px, py, h * .8)]
    k.met("Racine", racine(tronc, r, r * .45, 10, 5, rng.randrange(99)))
    for i in range(6):
        a = TAU * i / 6 + rng.uniform(-.3, .3)
        l = r * rng.uniform(3, 4.6)
        k.met("Racine", racine([(r * .5 * math.cos(a), r * .5 * math.sin(a), h * .13), (l * .5 * math.cos(a), l * .5 * math.sin(a), h * .045), (l * math.cos(a), l * math.sin(a), -1.5)], r * .42, r * .16, 6, 4, i))
    for i in range(couronnes):
        a, e = TAU * i / couronnes * 1.9 + rng.uniform(-.3, .3), rng.uniform(.5, 1)
        R = h * .30 * e * (0 if i == couronnes - 1 else 1)
        z = h * (.66 + .30 * i / max(1, couronnes - 1))
        cx, cy = px + R * math.cos(a), py + R * math.sin(a)
        if i < couronnes - 1:
            k.met("Racine", tube([(px * .8, py * .7, h * (.45 + .04 * i)), (px + R * .5 * math.cos(a), py + R * .5 * math.sin(a), z - h * .08), (cx, cy, z)], lambda t, r=r: r * .3 * (1 - .6 * t), 6))
        dome(k, rng, (cx, cy, z), h * rng.uniform(.17, .24), "Feuille" if i % 3 else "FeuilleB", 1)
        for _ in range(2):
            b = rng.random() * TAU
            t_, fe = liane(cx + h * .15 * math.cos(b), cy + h * .15 * math.sin(b), z, z - h * rng.uniform(.2, .45), rng, .3, 7, 2.5, 4)
            k.met("Racine", t_)
            k.met("FeuilleB", fe)
    if fleurs:
        for _ in range(24):
            a, q = rng.random() * TAU, rng.random()
            k.met("Fleur", touffe(rng, 5, 3.2, 2, (px + h * .33 * q * math.cos(a), py + h * .33 * q * math.sin(a), h * rng.uniform(.72, 1.0)), (.2, 1), 1))
    k.col((0, 0, h * .3), (r * 1.7, r * 1.7, h * .6))


def dome(k, rng, c, R, mat, dens=1.0):
    """Masse de feuillage : noyau bosselé + grandes feuilles qui en sortent."""
    n = pierre(rng, (R * 1.7, R * 1.7, R * .8), 2, .3)
    n.V += np.array(c) - (0, 0, R * .3)
    k.met(mat, n)
    nb = int(26 * dens)
    for i in range(nb):
        v = 1 - (i + .5) / nb * 1.25
        a = i * 2.39996 + rng.random() * .4
        h = math.sqrt(max(0, 1 - v * v))
        p = (c[0] + R * .8 * h * math.cos(a), c[1] + R * .8 * h * math.sin(a), c[2] + R * .36 * v + R * .08)
        k.met(mat, tige(feuille(R * rng.uniform(.38, .62), R * .24, .7, .2, 2), p, a + rng.uniform(-.4, .4), .1 + v * .7))


def vegetation():
    arbre("arbre_a", 92, 5.4, alea("a1"), 6)
    arbre("arbre_b", 128, 7.4, alea("a2"), 7, True)
    arbre("arbre_c", 66, 4.2, alea("a3"), 5)
    for n in range(3):
        k = kit(f"buisson_{n}", "jungle")
        r = alea(f"b{n}")
        dome(k, r, (0, 0, 3), 9 + n * 2, "FeuilleB" if n == 1 else "Feuille", .7)
        k.met("FeuilleB" if n != 1 else "Feuille", [touffe(r, 7, r.uniform(9, 14), 3.2, (r.uniform(-7, 7), r.uniform(-7, 7), 0), (.5, 1.3), 3) for _ in range(3)])
        if n == 2:
            k.met("Fleur", [touffe(r, 6, 2.6, 1.4, (r.uniform(-8, 8), r.uniform(-8, 8), r.uniform(5, 9)), (.3, 1.2), 2) for _ in range(8)])
    for n in range(2):
        k = kit(f"fougeres_{n}", "jungle")
        r = alea(f"f{n}")
        k.met("Feuille", [fougere(r, 8, r.uniform(9, 15), (r.uniform(-9, 9), r.uniform(-9, 9), 0)) for _ in range(3)])
        k.met("FeuilleB", [touffe(r, 7, r.uniform(5, 8), 1.4, (r.uniform(-12, 12), r.uniform(-12, 12), 0), (.7, 1.4), 3) for _ in range(4)])
    for n in range(3):                                          # rideaux de lianes, accrochés en haut (origine en haut, vers -Y)
        k = kit(f"rideau_{n}", "jungle")
        r = alea(f"r{n}")
        for i in range(6):
            t_, fe = liane(-9 + i * 3.6 + r.uniform(-1, 1), r.uniform(-1.5, 0), 0, -r.uniform(22, 54 + 14 * n), r, .4, 16, 2, 3.8)
            k.met("Racine", t_)
            k.met("Feuille" if (i + n) % 3 else "FeuilleB", fe)
    for n in range(2):                                          # coussins de mousse pour la peau
        k = kit(f"coussin_{n}", "jungle")
        r = alea(f"co{n}")
        k.met("Mousse", [pierre(r, (r.uniform(14, 24), r.uniform(10, 18), r.uniform(2, 4)), 2).place((r.uniform(-9, 9), r.uniform(-9, 9), -1.4), r.random() * 6) for _ in range(3)])
        k.met("Feuille", [fougere(r, 6, r.uniform(5, 8), (r.uniform(-9, 9), r.uniform(-9, 9), 1), 6) for _ in range(2)])
        k.met("FeuilleB", [touffe(r, 6, 5, 1.6, (r.uniform(-9, 9), r.uniform(-9, 9), 1), (.4, 1.3), 2) for _ in range(3)])
    for n in range(3):
        k = kit(f"rocher_{n}", "jungle")
        r = alea(f"ro{n}")
        k.met("Roche", [pierre(r, (r.uniform(12, 22), r.uniform(10, 18), r.uniform(8, 16)), 3, .25).place((r.uniform(-9, 9), r.uniform(-7, 7), -2), r.random() * 6) for _ in range(3)])
        k.met("Mousse", [pierre(r, (r.uniform(8, 14), r.uniform(7, 12), 2), 1).place((r.uniform(-6, 6), r.uniform(-6, 6), r.uniform(6, 10))) for _ in range(2)])
        k.met("Feuille", [fougere(r, 6, 8, (r.uniform(-13, 13), r.uniform(-11, 11), 0), 6) for _ in range(3)])
        k.col((0, 0, 5), (22, 18, 12))


def sur_la_peau(x, y, z=1500, vers=(0, 0, -1)):
    h = bvh_tout().ray_cast(Vector((x, y, z)), Vector(vers))
    return h[0], h[1]


def corps_vegetal():
    """Racines géantes de l'arbre de l'épaule, coussins de mousse sur ce qui regarde le ciel, rideaux de lianes sous les surplombs."""
    B = bvh_tout()
    rng = alea("corps")

    def colle(pts, r0, r1, nom, seg=9, n=9):
        """Racine plaquée sur la peau : points intermédiaires projetés."""
        Q = chemin_lisse(pts, (len(pts) - 1) * seg + 1)
        R = []
        for i, p in enumerate(Q):
            c, no, _, d = B.find_nearest(Vector(p))
            r = r0 + (r1 - r0) * i / len(Q)
            q = np.array(c) + np.array(no) * r * .45 if d < 140 else p
            R.append(q)
        R = np.array(R)
        R[1:-1] = (R[:-2] + 2 * R[1:-1] + R[2:]) / 4
        g = racine(R, r0, r1, n, 3, len(nom))
        return g
    k = kit("grandes_racines", "colosse")
    ep = (335, 385, 985)
    chemins = [
        ([ep, (240, 300, 920), (110, 235, 800), (-20, 235, 690), (-110, 260, 560), (-120, 330, 420), (-70, 360, 280), (-40, 330, 196)], 17, 7),
        ([ep, (210, 270, 860), (170, 230, 720), (200, 290, 560), (170, 330, 400), (100, 340, 260), (70, 330, 196)], 13, 6),
        ([ep, (420, 330, 900), (520, 300, 760), (640, 280, 620), (560, 240, 640), (430, 210, 700)], 13, 4),
        ([ep, (300, 520, 900), (180, 590, 760), (120, 610, 560), (150, 600, 380), (170, 640, 196)], 15, 7),
        ([ep, (200, 480, 930), (20, 510, 850), (-140, 560, 760), (-200, 600, 560), (-160, 590, 380), (-190, 640, 196)], 14, 6),
        ([ep, (180, 330, 940), (-20, 260, 880), (-220, 280, 840), (-400, 300, 820), (-440, 260, 640), (-410, 90, 470), (-330, 0, 330), (-250, -100, 210), (-190, -230, 130)], 14, 5),
        ([(430, 210, 700), (330, 110, 560), (260, 60, 400), (280, 0, 240), (330, -40, 90), (400, -120, 1)], 10, 5),
        ([(-190, 480, 330), (-360, 400, 350), (-540, 330, 340), (-640, 330, 230), (-660, 300, 110)], 11, 5),
    ]
    for i, (c, a, b) in enumerate(chemins):
        k.met("Racine", colle(c, a, b, f"r{i}"))
        for j in range(3):                                      # radicelles
            u = rng.uniform(.2, .85)
            Q = chemin_lisse(c, 40)
            p = Q[int(u * 39)]
            d = np.array([rng.uniform(-120, 120), rng.uniform(-60, 60), -rng.uniform(80, 190)])
            k.met("Racine", colle([tuple(p), tuple(p + d * .5 + (rng.uniform(-30, 30), 0, 0)), tuple(p + d)], a * .5, 1.4, f"s{i}{j}", 8, 6))
    P("grandes_racines", 0, 0)
    n = 0
    for _ in range(900):                                        # coussins : là où la normale monte
        x, y = rng.uniform(-690, 720), rng.uniform(-420, 640)
        c, no = sur_la_peau(x, y)
        if c is None or no.z < .74 or c.z < 150 or n >= 130:
            continue
        if math.hypot(c.x + 40, c.y + 375) < 140:
            continue
        P(rng.choice(("coussin_0", "coussin_1", "coussin_1", "buisson_0", "fougeres_1")), c.x, c.y, c.z, rng.uniform(0, 360), rng.uniform(.8, 1.7))
        n += 1
    m = 0
    for (x, y, z), (dx, dy) in ((((x_, 100, z_)), (0, 1)) for z_ in (880, 760, 690, 560) for x_ in range(-560, 700, 45)):
        c, no = bvh_tout().ray_cast(Vector((x, -700, z)), Vector((dx, dy, 0)))[:2]
        if c is None or c.z < 200 or rng.random() < .55:
            continue
        P(f"rideau_{rng.randrange(3)}", c.x, c.y - 3, c.z, math.degrees(math.atan2(no.x, -no.y)), rng.uniform(.9, 1.6))
        m += 1
    print("VÉGÉTATION du corps :", n, "coussins,", m, "rideaux")


# ------------------------------------------------------------------ les épaules

def passerelle(nom, x0, x1, y, z, larg=22):
    """Pont de bronze et de planches, le long de X."""
    k = kit(nom, "colosse")
    a, b = sorted((x0, x1))
    for x in np.arange(a, b, 4):
        k.met("Bois", bloc(x + .15, x + 3.85, y - larg / 2, y + larg / 2, z - 1.2, z, .15))
    for s in (-1, 1):
        k.met("Bronze", bloc(a, b, y + s * larg / 2 - 1, y + s * larg / 2 + 1, z - 5, z - .6, .4))
        k.met("Bronze", tube([(x, y + s * larg / 2, z + 4.6) for x in np.linspace(a, b, 5)], .7, 6))
        for x in np.linspace(a + 1, b - 1, max(2, int((b - a) / 11))):
            k.met("Bronze", bloc(x - .6, x + .6, y + s * larg / 2 - .6, y + s * larg / 2 + .6, z - 1, z + 4.8, .2))
        C(a, b, y + s * larg / 2 - 1, y + s * larg / 2 + 1, z, z + 6)
    P(nom, 0, 0)
    C(a, b, y - larg / 2, y + larg / 2, z - 5, z)


def platelage(k, contour, z, rng, mat="Bois", ouvert=()):
    """Terrasse de planches sur solives de bronze, garde-corps sauf devant `ouvert` ((x, y, rayon))."""
    c = np.array(contour)
    x0, y0 = c.min(0)
    x1, y1 = c.max(0)
    for y in np.arange(y0, y1, 5):
        xs = []
        for (ax, ay), (bx, by) in zip(contour, contour[1:] + contour[:1]):
            if (ay > y + 2.5) != (by > y + 2.5):
                xs.append((bx - ax) * (y + 2.5 - ay) / (by - ay) + ax)
        xs.sort()
        for a, b in zip(xs[::2], xs[1::2]):
            n = max(1, round((b - a) / 48))
            for i in range(n):
                k.met(mat, bloc(a + (b - a) * i / n + .1, a + (b - a) * (i + 1) / n - .1, y + .1, y + 4.9, z - 1.6, z + rng.uniform(-.12, .05), .12))
    plancher(k, "Sombre", [contour], z - 1.7, False)
    k.met("Bronze", profil([(-1, -7), (1.4, -7), (1.4, .4), (-1, .4)], [(x, y, z) for x, y in contour], True))
    lot = []
    for i in range(len(contour) + 1):
        a, b = contour[i % len(contour)], contour[(i + 1) % len(contour)]
        libre = i == len(contour) or any(math.hypot((a[0] + b[0]) / 2 - x, (a[1] + b[1]) / 2 - y) < r for x, y, r in ouvert)
        if not libre:
            lot = lot + [b] if lot else [a, b]
        elif lot:
            garde_contour(k, lot, z)
            lot = []
    sol_col([contour], z, 6, 12)


def voliere():
    z = plan.GORGE
    passerelle("passerelle_ouest", -144, -322, 355, z)
    k = kit("voliere_sol", "colosse")
    r = alea("voliere")
    c = [(-470 + (172 + 10 * math.sin(3 * a)) * math.cos(a), 390 + (132 + 8 * math.cos(4 * a)) * math.sin(a)) for a in np.arange(40) * TAU / 40]
    platelage(k, c, z, r, ouvert=[(-300, 355, 24)])
    for a in np.arange(10) * TAU / 10:                          # jambes de force jusqu'à l'épaule
        x, y = -470 + 150 * math.cos(a), 390 + 112 * math.sin(a)
        q = bvh_tout().find_nearest(Vector((x * .55 - 200, y * .6 + 155, z - 110)))[0]
        k.met("Bronze", tube([(x, y, z - 3), ((x + q.x) / 2, (y + q.y) / 2, z - 46), (q.x, q.y, q.z)], 3, 8))
    P("voliere_sol", 0, 0)
    k = kit("voliere_cage", "colosse")                           # la grande cage : arcs de bronze, faîte ouvert en anneau brisé
    for i in range(14):
        a = TAU * i / 14 + .1
        p = [(-470 + (166 * (1 - t ** 2.6) + 26 * t ** 2.6) * math.cos(a), 390 + (127 * (1 - t ** 2.6) + 26 * t ** 2.6) * math.sin(a), z + 150 * math.sin(t * math.pi / 2)) for t in np.linspace(0, 1, 9)]
        if i in (4, 9):
            p = p[:5]
        k.met("Bronze", tube(p, lambda t: 2.2 - .9 * t, 7))
        k.met("Claire", bloc(-4, 4, -4, 4, 0, 9, .7).place(p[0], a))
        bat.col((p[0][0], p[0][1], z + 10), (8, 8, 20), a)
    for h, t in ((52, .23), (104, .5)):
        for m in range(14):
            if m in (4, 9, 3):
                continue
            A = np.linspace(TAU * m / 14 + .1, TAU * (m + 1) / 14 + .1, 4)
            e = 1 - (math.asin(h / 150) / (math.pi / 2)) ** 2.6
            k.met("Bronze", tube([(-470 + (166 * e + 26 * (1 - e)) * math.cos(a), 390 + (127 * e + 26 * (1 - e)) * math.sin(a), z + h) for a in A], 1.1, 6))
    for m in anneau_brise(30, 24, 4, pas=14):
        k.met("Bronze", m.place(rx=math.pi / 2).place((-470, 390, z + 152)))
    P("voliere_cage", 0, 0)
    k = kit("perchoir", "colosse")
    k.met("Racine", racine([(0, 0, 0), (1, 1, 14), (-1, 0, 30), (2, -1, 44)], 3.4, 1.6, 9, 4, 3))
    for i, (a, h) in enumerate(((.4, 20), (2.6, 27), (4.4, 34), (1.2, 41))):
        k.met("Racine", tube([(0, 0, h), (9 * math.cos(a), 9 * math.sin(a), h + 4), (20 * math.cos(a), 20 * math.sin(a), h + 5)], lambda t: 1.5 - .7 * t, 7))
    n = Maille(np.zeros((0, 3)), [])
    g = alea("nid")
    for i in range(46):
        a = g.random() * TAU
        R = g.uniform(7, 10)
        n.plus(tube([(R * math.cos(a), R * math.sin(a), 43 + g.uniform(0, 5)), (R * 1.12 * math.cos(a + .5), R * 1.12 * math.sin(a + .5), 45 + g.uniform(0, 5)), (R * math.cos(a + 1), R * math.sin(a + 1), 43 + g.uniform(0, 5))], .5, 4))
    k.met("Racine", n)
    k.met("Os", [tour([(.01, 0), (1.7, .8), (2.2, 2.4), (1.5, 4.4), (.01, 5.2)], 12).place((g.uniform(-3, 3), g.uniform(-3, 3), 44)) for _ in range(3)])
    k.met("Feuille", [touffe(g, 6, 7, 2.4, (12 * math.cos(a), 12 * math.sin(a), h + 6), (.2, 1), 3) for a, h in ((.4, 20), (2.6, 27), (4.4, 34))])
    k.col((0, 0, 10), (7, 7, 20))
    for x, y, a in ((-600, 420, 0), (-520, 480, 70), (-420, 490, 150), (-560, 300, 220), (-400, 300, 300)):
        P("perchoir", x, y, z, a, r.uniform(.9, 1.25))
    bat.point("Volière des Augures", -470, 390, z)


def jardin_epaule():
    z = plan.JARDIN
    passerelle("passerelle_est", 32, 222, 355, z)
    k = kit("jardin_epaule", "colosse")
    r = alea("jardin")
    cx, cy = 338, 385
    c = [(cx + 122 * math.cos(a), cy + 108 * math.sin(a)) for a in np.arange(36) * TAU / 36]
    plancher(k, "Dalles", [c], z)
    plancher(k, "Sombre", [c], z - 12, False)
    k.met("Verte", profil([(0, -12), (1, -12), (3.4, -4), (3.4, 0), (4.4, 0), (4.4, 4.6), (0, 4.6), (0, 0)], [(x, y, z) for x, y in c[21:] + c[:16]], False))
    k.met("Mousse", Maille(*_tertre(cx + 14, cy + 6, 62, 24, z)))
    P("jardin_epaule", 0, 0)
    sol_col([c], z, 10, 14)
    A = np.arange(36) * TAU / 36
    for i in range(36):
        if 15 <= i <= 20:
            continue
        a = (i + .5) * TAU / 36
        bat.col((cx + 124 * math.cos(a), cy + 110 * math.sin(a), z + 4), (4, 24, 8), math.atan2(110 * math.sin(a), 124 * math.cos(a)))
    k = kit("arbre_epaule", "colosse")                          # l'arbre qui tient le corps, visible de toute la région
    T = (cx + 14, cy + 6, z + 14)
    k.met("Racine", racine([T, (T[0] + 8, T[1], z + 60), (T[0] - 10, T[1] + 10, z + 120), (T[0] + 4, T[1], z + 190)], 24, 10, 14, 6, 5))
    for i in range(9):
        a = TAU * i / 9 + .2
        k.met("Racine", racine([(T[0] + 12 * math.cos(a), T[1] + 12 * math.sin(a), z + 40), (T[0] + 38 * math.cos(a), T[1] + 36 * math.sin(a), z + 16), (T[0] + 78 * math.cos(a + .2), T[1] + 72 * math.sin(a + .2), z + 1), (T[0] + 128 * math.cos(a + .3), T[1] + 112 * math.sin(a + .3), z - 30)], 9, 3, 9, 5, i))
    for i in range(11):
        a = i * 2.399
        R = (40 + 62 * r.random()) if i else 0
        h = z + 170 + r.uniform(-20, 46) - R * .25
        p = (T[0] + R * math.cos(a), T[1] + R * math.sin(a), h)
        k.met("Racine", racine([(T[0], T[1], z + 100 + i * 5), (T[0] + R * .45 * math.cos(a), T[1] + R * .45 * math.sin(a), h - 34), p], 8, 3, 8, 5, i))
        dome(k, r, p, r.uniform(44, 62), "Feuille" if i % 3 else "FeuilleB", 1.8)
        for _ in range(3):
            b = r.random() * TAU
            t_, fe = liane(p[0] + 34 * math.cos(b), p[1] + 34 * math.sin(b), h, h - r.uniform(50, 110), r, .7, 14, 5, 7)
            k.met("Racine", t_)
            k.met("FeuilleB", fe)
    for _ in range(46):
        a, q = r.random() * TAU, r.random() ** .5
        k.met("Fleur", touffe(r, 6, 7, 4, (T[0] + 120 * q * math.cos(a), T[1] + 120 * q * math.sin(a), z + r.uniform(170, 232)), (.1, 1), 1))
    P("arbre_epaule", 0, 0)
    C(T[0] - 20, T[0] + 20, T[1] - 20, T[1] + 20, z, z + 90)
    bat.point("Jardin de l'Épaule", 262, 400, z)


def _tertre(cx, cy, R, h, z):
    n = 28
    V, F = [], []
    prof = [(1.0, -.02), (.9, .1), (.72, .42), (.45, .8), (.2, .97)]
    for q, (r, t) in enumerate(prof):
        for i in range(n):
            a = TAU * i / n
            k = 1 + .08 * math.sin(3 * a + q) + .05 * math.sin(7 * a)
            V.append((cx + R * r * k * math.cos(a), cy + R * r * k * math.sin(a), z + h * t))
    V.append((cx, cy, z + h))
    for q in range(len(prof) - 1):
        F += [(q * n + i, q * n + (i + 1) % n, (q + 1) * n + (i + 1) % n, (q + 1) * n + i) for i in range(n)]
    b = (len(prof) - 1) * n
    F += [(b + i, b + (i + 1) % n, len(V) - 1) for i in range(n)]
    return V, F


def tertre(nom, R, h, fichier="jungle"):
    k = kit(nom, fichier)
    k.met("Mousse", Maille(*_tertre(0, 0, R, h, 0)))
    return k


# ------------------------------------------------------------------ giron, bassin, allée, abords

def giron():
    z = plan.GIRON
    absent = {(i, 2) for i in range(-7, -3)} | {(i, j) for i in (-7, -6) for j in (3, 4, 5)}
    rng = alea("giron")
    k = kit("giron_puits", "structure")
    carre = [(-160, 320), (160, 320), (160, 640), (-160, 640)]
    plancher(k, "Dalles", [carre, cercle(PUITS, 100, 40)], z)
    k.met("Dalles", bloc(-13, 13, 360, 392, z - 2, z + .06, .05))
    P("giron_puits", 0, 0)
    sol_col([carre, cercle(PUITS, 104, 32)], z, 10, 16)
    C(-14, 14, 340, 394, z - 10, z)
    for i in range(-7, 7):
        for j in range(2, 11):
            if (i, j) in absent or (-2 <= i < 2 and 4 <= j < 8):
                continue
            x, y = i * 80 + 40, j * 80 + 40
            P("sol_ronge" if (i * 3 + j) % 4 else "sol_use", x, y, z, 90 * rng.randrange(4))
    for a, b, c, d in ((-240, 560, 160, 240), (-400, 560, 240, 320), (-400, -160, 320, 480), (160, 560, 320, 640), (-560, -160, 480, 640), (-560, 560, 640, 880)):
        C(a, b, c, d, z - 10, z)
    k = kit("cadre_corps", "structure")
    baie(k, 13, 11.4, 33, w=7, y=-7, fond=8)
    P("cadre_corps", 0, 370, z)
    P("cadre_corps", -190, 355, plan.GORGE, -90)
    P("cadre_corps", 80, 355, plan.JARDIN, 90)
    bat.point("Jardin du Giron", 40, 260, z)
    bat.point("Jardin du Giron, nord", -80, 760, z)
    tertre("tertre_a", 46, 13)
    # massifs : arbres jeunes et buissons, allées libres au milieu
    for x, y, g, e in ((-330, 420, "arbre_c", .8), (-470, 700, "arbre_a", .7), (-300, 820, "arbre_c", .9), (420, 780, "arbre_a", .75), (500, 560, "arbre_c", .8),
                       (470, 230, "arbre_c", .7), (120, 800, "arbre_c", .75), (-200, 210, "arbre_c", .5)):
        P("tertre_a", x, y, z, rng.uniform(0, 360), .8)
        P(g, x, y, z + 8, rng.uniform(0, 360), e)
        bat.col((x, y, z + 3), (44, 44, 8), .6)
        for _ in range(4):
            a = rng.random() * TAU
            P(rng.choice(("buisson_0", "buisson_1", "buisson_2", "fougeres_0", "fougeres_1")), x + 34 * math.cos(a), y + 34 * math.sin(a), z, rng.uniform(0, 360), rng.uniform(.8, 1.2))


def bassin_de_la_main():
    k = kit("bassin_eau", "dehors")
    x0, x1, y0, y1 = -474, 474, -712, -84
    trous = []
    eau(k, x0, x1, y0, y1, 2.0)
    bord = profil([(0, -3), (0, 1.6), (.4, 2.1), (7, 2.1), (7.4, 1.4), (7.4, -3)], rect(x0, x1, y0, y1, 0), True)
    k.met("Claire", bord)
    P("bassin_eau", 0, 0)
    rng = alea("bassin")
    for x, y, e in ((-330, -560, 1.0), (300, -600, 1.1), (360, -330, .9), (-380, -300, .8), (180, -460, .7), (-250, -640, .6)):   # îlots
        P("tertre_a", x, y, 0, rng.uniform(0, 360), e)
        P("arbre_c" if e < .85 else "arbre_a", x, y, 8 * e, rng.uniform(0, 360), e * .85)
        for q in range(6):
            a = TAU * q / 6 + rng.random()
            P(rng.choice(("fougeres_0", "buisson_1", "rocher_0", "rocher_2", "buisson_2")), x + 40 * e * math.cos(a), y + 40 * e * math.sin(a), .5, rng.uniform(0, 360), rng.uniform(.6, 1))
    k = kit("nenuphars", "jungle")
    for i in range(9):
        a, R = rng.random() * TAU, rng.uniform(2, 20)
        x, y, r = R * math.cos(a), R * math.sin(a), rng.uniform(2.4, 5.4)
        k.met("Feuille" if i % 3 else "FeuilleB", tour([(r, .5), (r, .1), (r * .9, 0), (.01, 0)], 12).place((x, y, 0)))
        if i % 3 == 0:
            k.met("Fleur", touffe(rng, 9, 2.6, 1.1, (x, y, .3), (.4, 1.3), 2))
    for _ in range(26):
        x, y = rng.uniform(-430, 430), rng.uniform(-680, -110)
        if not (-240 < x < 180 and -720 < y < -190):
            P("nenuphars", x, y, 2.05, rng.uniform(0, 360), rng.uniform(.8, 1.3))
    k = kit("pierres_gue", "dehors")
    for i in range(6):
        k.met("Dalles", tour([(6.4, -2), (6.8, 2.2), (6.2, 2.8), (.01, 2.9)], 9).place((-34 + i * 13.6, 3 * math.sin(i * 2), 0)))
    for x in (-440, -360, -280, 230, 310, 390, 455):
        P("pierres_gue", x, -520 + 10 * math.sin(x), 0)
    # doigts et poignet : racines d'eau
    bat.point("Bassin de la Main, ouest", -300, -440, 0)
    bat.point("Bassin de la Main, est", 260, -200, 0)


def abords():
    """Jungle entre les ailes, sur les marges, dans les cours envahies."""
    rng = alea("abords")
    zones = [(-470, -330, -1190, -730, 11), (330, 470, -1190, -730, 11), (-630, -490, -470, 150, 11), (490, 630, -470, 150, 11)]
    for x0, x1, y0, y1, n in zones:
        for i in range(n):
            y = y0 + (y1 - y0) * (i + .5) / n + rng.uniform(-14, 14)
            x = rng.uniform(x0 + 20, x1 - 20)
            if any(abs(y - q) < 34 for q in (-600, -200, 40)) and (x0 in (-630, 490)):     # passages vers les ailes
                continue
            if any(abs(y - q) < 40 for q in (-920, -600)) and x0 in (-470, 330):
                continue
            P(("arbre_a", "arbre_b", "arbre_c", "arbre_a")[i % 4], x, y, 0, rng.uniform(0, 360), rng.uniform(.85, 1.35))
            for _ in range(4):
                P(rng.choice(("buisson_0", "buisson_1", "buisson_2", "fougeres_0", "fougeres_1", "rocher_1", "rocher_0")), x + rng.uniform(-46, 46), y + rng.uniform(-26, 26), 0, rng.uniform(0, 360), rng.uniform(.8, 1.5))


def allee():
    rng = alea("allee")
    for j in range(-15, -9):
        for i in (-1, 0):
            P(("sol_use", "sol_ronge", "sol_c")[(i + j) % 3], i * 80 + 40, j * 80 + 40, .25, 90 * rng.randrange(4))
    k = kit("bordure_allee", "dehors")
    k.met("Claire", bloc(-40, 40, -2.2, 2.2, -2, 2.0, .5))
    for x in (-28, 0, 28):
        k.met("Verte", extrude([(x - 5, 1), (x + 5, 1), (x + 3.4, 6), (x - 3.4, 6)], -2.6, 2.6, .5))
    for j in range(-15, -9):
        for s in (-1, 1):
            P("bordure_allee", s * 82, j * 80 + 40, 0, 90)
            C(s * 82 - 3, s * 82 + 3, j * 80 + (0 if j % 2 else 24), j * 80 + (56 if j % 2 else 80), 0, 6)


def monter_dehors():
    peau()
    collisions_peau()
    la_main()
    pont_de_pierre("pont_du_pouce", [(48, -352, 90), (84, -300, 88), (112, -210, 82), (118, -110, 74), (110, -20, 67), (108, 46, 66)], 27, 3, 0)
    terrasses()
    porte_tablier()
    vegetation()
    corps_vegetal()
    voliere()
    jardin_epaule()
    giron()
    bassin_de_la_main()
    abords()
    allee()
