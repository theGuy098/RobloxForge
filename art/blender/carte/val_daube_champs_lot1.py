"""Lot 1 : murets de pierre sèche, clôtures de bois, portail, clôture tressée."""
from val_daube_champs_kit import *  # noqa: F401,F403

H_MUR, EP = 3.5, 1.9


def gigue(rng, m, jit):
    """Déplace les huit coins d'un bloc ; les trois sommets d'un coin chanfreiné bougent ensemble (aucune face ne se retourne)."""
    d = np.array([[rng.uniform(-jit, jit) for _ in range(3)] for _ in range(8)])
    m.V += np.repeat(d, len(m.V) // 8, axis=0) if len(m.V) == 24 else d


def pierre(rng, a, b, z0, z1, y0, y1, lod, jit=0.09):
    """Moellon entre x = a..b, sur l'épaisseur y0..y1 : coins chanfreinés au premier plan, simple bloc au loin."""
    g = 0.045
    m = boite((b - a - 2 * g, y1 - y0, z1 - z0 - g), min(0.2, 0.28 * (b - a), 0.28 * (z1 - z0)) if lod == 0 else 0.0)
    gigue(rng, m, min(jit, 0.13 * (b - a), 0.13 * (z1 - z0), 0.13 * (y1 - y0)))
    m.place(((a + b) / 2, (y0 + y1) / 2, (z0 + z1) / 2))
    return m


def borner(m, x0, x1):
    m.V[:, 0] = np.clip(m.V[:, 0], x0, x1)
    return m


def pan_de_mur(M, rng, x0, x1, haut, lod, rz=0.0, p=(0, 0, 0), couvert=True, mousse=True):
    """Mur sec de x0 à x1 (repère local, tourné de rz puis posé en p) ; haut = fonction x -> hauteur."""
    def pose(piece, m):
        M.met(piece, m.place(p, rz))
    if lod == 2:
        h = min(haut(x0), haut(x1), haut((x0 + x1) / 2))
        m = boite((x1 - x0, EP, h + FOND))
        pose("Stone", m.place(((x0 + x1) / 2, 0, (h - FOND) / 2)))
        return
    k = 1.0 if lod == 0 else 2.0
    # cœur et partie enterrée
    pose("StoneB", boite((x1 - x0, EP - 0.9, FOND + 0.6)).place(((x0 + x1) / 2, 0, (0.6 - FOND) / 2)))
    for y0, y1 in ((-EP / 2, -EP / 2 + 0.6), (EP / 2 - 0.6, EP / 2)):
        x = x0
        while x < x1 - 0.1:  # assises enterrées, grossières
            l = rng.uniform(3.0, 4.5)
            b = x1 if x1 - x - l < 1.5 else x + l
            pose("StoneB", borner(pierre(rng, x, b, -FOND, 0.05, y0 + 0.1, y1 - 0.1, 1, 0.03), x0, x1))
            x = b
    z, i = 0.0, 0
    while True:
        h = (0.78 - 0.04 * i + rng.uniform(-0.08, 0.1)) * k
        if z > H_MUR + 0.6:
            break
        fruit = 0.16 * z / H_MUR  # le mur s'amincit vers le haut
        for cote in (-1, 1):
            x = x0 - rng.uniform(0, 0.8)
            while x < x1 - 0.05:
                l = rng.uniform(0.8, 2.2) * k
                a, b = max(x, x0), min(x + l, x1)
                if x1 - b < 0.6:
                    b = x1
                x += l if b < x1 else 99
                if b - a < 0.5:
                    continue
                top = haut((a + b) / 2) - (0.45 if couvert else 0)
                if z > top - 0.3:
                    continue
                zz = min(z + h * rng.uniform(0.9, 1.08), top)
                if top - zz < 0.3:
                    zz = top
                s = rng.uniform(-0.07, 0.14)
                ya, yb = cote * (EP / 2 - fruit + s), cote * 0.12
                pose("Stone" if rng.random() < 0.66 else "StoneB", borner(pierre(rng, a, b, z, zz, min(ya, yb), max(ya, yb), lod), x0, x1))
        z += h
        i += 1
    if couvert:  # couronnement : pierres sur chant, inégales
        x = x0
        while x < x1 - 0.05:
            l = rng.uniform(0.5, 0.95) * k
            b = x1 if x1 - x - l < 0.45 else x + l
            top = haut((x + b) / 2)
            hh = rng.uniform(0.55, 0.85)
            m = pierre(rng, x, b, top - 0.55, top - 0.55 + hh, -EP / 2 + 0.05, EP / 2 - 0.05, lod, 0.11)
            pose("StoneB" if rng.random() < 0.6 else "Stone", borner(m, x0, x1))
            if mousse and lod == 0 and rng.random() < 0.22:
                q = roche(rng, rng.uniform(0.35, 0.6), 0.4, 1, 0.4)
                q.place(((x + b) / 2, rng.uniform(-0.5, 0.5), top - 0.55 + hh - 0.06))
                pose("Moss", borner(q, x0, x1))
            x = b


def herbes_pied(M, rng, pts, lod):
    """Quelques touffes au pied (cartes) : le mur ne sort pas d'un sol nu."""
    if lod:
        return
    for x, y in pts:
        for k in range(2):
            a = rng.uniform(0, math.pi)
            M.carte("Herbe", CULTURES, 3, 2, (x, y, -0.15), (math.cos(a), math.sin(a), 0), (0, 0, 1),
                    rng.uniform(0.8, 1.3), rng.uniform(0.6, 1.1), (0, 0, 1))
    M.mats["Herbe"] = ((112, 140, 62), "Grass", None)


def pied(rng, L, y=EP / 2 + 0.15, n=14):
    return [(rng.uniform(-L / 2 + 0.8, L / 2 - 0.8), rng.choice((-1, 1)) * (y + rng.uniform(0, 0.3))) for _ in range(n)]


def droit_m(nom, L):
    def construire(lod):
        M = Modele(nom)
        rng = M.rng
        ondul = lambda x: H_MUR + 0.12 * math.sin(math.pi * (x / L + 0.5) * 3) * math.sin(math.pi * (x / L + 0.5)) * (L / 16)
        pan_de_mur(M, rng, -L / 2, L / 2, ondul, lod)
        herbes_pied(M, rng, pied(rng, L, n=int(L * 0.8)), lod)
        M.boite_col(-L / 2, L / 2, -EP / 2, EP / 2, -FOND, H_MUR)
        M.raccord(-L / 2, 0, -1, 0)
        M.raccord(L / 2, 0, 1, 0)
        return M
    return lambda: exporter(nom, construire, 1, f"Muret de pierre sèche droit, {L} studs, {H_MUR} de haut.")


def angle_m():
    def construire(lod):
        M = Modele("muret_angle")
        rng = M.rng
        h = lambda x: H_MUR
        pan_de_mur(M, rng, -EP / 2, 8.0, h, lod)                          # bras +X, porte le coin
        pan_de_mur(M, rng, EP / 2, 8.0, h, lod, rz=math.pi / 2)           # bras +Y
        if lod == 0:  # chaînage du coin : grosses pierres croisées
            z, i = 0.0, 0
            while z < H_MUR - 0.7:
                hh = rng.uniform(0.7, 0.9)
                t = (2.5, 1.95) if i % 2 else (1.95, 2.5)
                m = boite((t[0] * rng.uniform(0.9, 1.05), t[1] * rng.uniform(0.9, 1.05), min(hh, H_MUR - 0.45 - z) - 0.05), 0.14)
                gigue(rng, m, 0.09)
                M.met("Stone" if i % 3 else "StoneB", m.place(((t[0] - EP) / 2 - 0.06, (t[1] - EP) / 2 - 0.06, z + hh / 2)))
                z += hh
                i += 1
            M.met("StoneB", boite((2.0, 2.0, 0.85), 0.3).place((0.0, 0.0, H_MUR + 0.05), 0.1))
        herbes_pied(M, rng, [(rng.uniform(1.5, 7), -EP / 2 - 0.3) for _ in range(5)] + [(-EP / 2 - 0.3, rng.uniform(0, 7)) for _ in range(5)], lod)
        M.boite_col(-EP / 2, 8, -EP / 2, EP / 2, -FOND, H_MUR)
        M.boite_col(-EP / 2, EP / 2, EP / 2, 8, -FOND, H_MUR)
        M.raccord(8, 0, 1, 0)
        M.raccord(0, 8, 0, 1)
        return M
    return lambda: exporter("muret_angle", construire, 1, "Angle droit de muret : coin à l'origine, bras de 8 studs vers +X et +Y.")


def bout_m():
    def construire(lod):
        M = Modele("muret_bout")
        rng = M.rng
        h = lambda x: H_MUR if x < -1 else max(1.5, H_MUR - (x + 1) * 0.42)
        pan_de_mur(M, rng, -4.0, 3.6, h, lod)
        for q, (x, y) in enumerate(((3.9, -0.4), (4.5, 0.5), (3.4, 1.15), (4.7, -0.7))):  # pierres éboulées
            m = roche(rng, rng.uniform(0.45, 0.75), 0.65, 1, 0.3)
            M.met("Stone" if q % 2 else "StoneB", m.place((x, y, 0.22), q * 1.3))
        herbes_pied(M, rng, [(rng.uniform(-3, 5), rng.choice((-1, 1)) * 1.2) for _ in range(9)], lod)
        M.boite_col(-4, 0.5, -EP / 2, EP / 2, -FOND, H_MUR)
        M.boite_col(0.5, 3.6, -EP / 2, EP / 2, -FOND, 2.0)
        M.raccord(-4, 0, -1, 0)
        return M
    return lambda: exporter("muret_bout", construire, 1, "Fin de muret qui s'éboule, 8 studs ; raccord côté -X (tourner de 180° pour l'autre bout).")


def echalier_m():
    def construire(lod):
        M = Modele("muret_echalier")
        rng = M.rng
        pan_de_mur(M, rng, -8, -2.2, lambda x: H_MUR, lod)
        pan_de_mur(M, rng, 2.2, 8, lambda x: H_MUR, lod)
        pan_de_mur(M, rng, -2.2, 2.2, lambda x: 2.3, lod, couvert=False)
        M.met("StoneB", boite((4.3, EP + 0.3, 0.4), 0.12).place((0, 0, 2.3)))  # dalle de passage
        for s in (-1, 1):  # marches de pierre de part et d'autre
            M.met("Stone", boite((3.4, 1.35, 1.25 + FOND), 0.18).place((s * 0.15, s * (EP / 2 + 0.66), (1.25 - FOND) / 2), 0.03 * s))
        for x in (-2.45, 2.45):  # montants de bois pour se tenir
            M.met("Wood", rondin(rng, (x, 0, -1), (x * 1.02, rng.uniform(-.1, .1), 5.3), 0.3, 0.24, 7, 4))
        herbes_pied(M, rng, pied(rng, 16, n=10), lod)
        M.boite_col(-8, -2.2, -EP / 2, EP / 2, -FOND, H_MUR)
        M.boite_col(2.2, 8, -EP / 2, EP / 2, -FOND, H_MUR)
        M.boite_col(-2.2, 2.2, -EP / 2, EP / 2, -FOND, 2.5)
        M.boite_col(-1.6, 1.6, -EP / 2 - 1.3, EP / 2 + 1.3, -FOND, 1.25)
        M.raccord(-8, 0, -1, 0)
        M.raccord(8, 0, 1, 0)
        return M
    return lambda: exporter("muret_echalier", construire, 1, "Passage à échalier : marche de 1,25, dalle à 2,5, ouverture de 4,4 studs.")


# ------------------------------------------------------------------ clôtures de bois

LISSES = (1.15, 2.2, 3.15)


def poteau(M, rng, x, y, lod, h=3.8, r=0.34, piece="Wood", rz=None):
    lean = 0.07 if lod == 0 else 0
    tx, ty = rng.uniform(-lean, lean), rng.uniform(-lean, lean)
    n = 7 if lod == 0 else 4
    a = (x, y, -FOND if lod < 2 else -1.0)
    b = (x + tx, y + ty, h + rng.uniform(-0.12, 0.12))
    M.met(piece, rondin(rng, a, b, r * 1.1, r * 0.92, n, 4 if lod == 0 else 2))
    if lod == 0:  # tête taillée en pointe
        M.met("WoodB", tour([(r * 0.93, 0), (r * 0.82, 0.14), (0.02, 0.34)], 7).place((b[0], b[1], b[2] - 0.02)))


def lisse_bois(M, rng, a, b, lod, r=0.2):
    """Lisse refendue entre deux points (vecteurs) ; les extrémités sont nettes."""
    a, b = np.array(a, float), np.array(b, float)
    if lod == 2:
        M.met("Wood", poutre(a, b, r * 1.6, r * 1.6, 0.0))
        return
    n = 6 if lod == 0 else 2
    P = [a + (b - a) * t for t in np.linspace(0, 1, n)]
    for i in range(1, n - 1):
        P[i] = P[i] + np.array([rng.uniform(-.06, .06), rng.uniform(-.07, .07), rng.uniform(-.1, .1)])
    ray = [r] + [r * rng.uniform(0.85, 1.2) for _ in range(n - 2)] + [r]
    M.met("Wood" if rng.random() < 0.7 else "WoodB", tube(P, ray, 6 if lod == 0 else 4, True, 0.75))


def cloture(M, rng, xs, x0, x1, lod, p=(0, 0, 0), rz=0.0, herbe=True):
    """Poteaux en xs, lisses de x0 à x1 : les bouts tombent à mi-travée, à hauteur fixe, donc deux modules se raccordent."""
    R = Matrix.Translation(p) @ Matrix.Rotation(rz, 4, "Z")

    def w(x, y, z):
        return tuple(R @ Vector((x, y, z)))
    for x in xs:
        q = w(x, 0, 0)
        poteau(M, rng, q[0], q[1], lod)
        if herbe and lod == 0:
            herbes(M, rng, q[0], q[1])
    coupes = [x0] + [x for x in xs if x0 + 0.2 < x < x1 - 0.2] + [x1]
    for u, v in zip(coupes, coupes[1:]):
        for i, z in enumerate(LISSES):
            za = z + (0 if u in (x0, x1) else rng.uniform(-.09, .09))
            zb = z + (0 if v in (x0, x1) else rng.uniform(-.09, .09))
            ya = -0.3 + (0 if u in (x0, x1) else rng.uniform(-.04, .04))
            yb = -0.3 + (0 if v in (x0, x1) else rng.uniform(-.04, .04))
            lisse_bois(M, rng, w(u, ya, za), w(v, yb, zb), lod)


def herbes(M, rng, x, y, n=2):
    for _ in range(n):
        a = rng.uniform(0, math.pi)
        M.carte("Herbe", CULTURES, 3, 2, (x + rng.uniform(-.4, .4), y + rng.uniform(-.4, .4), -0.15), (math.cos(a), math.sin(a), 0),
                (0, 0, 1), rng.uniform(0.9, 1.3), rng.uniform(0.6, 1.0), (0, 0, 1))
    M.mats["Herbe"] = ((112, 140, 62), "Grass", None)


def cloture_droite(nom, L):
    def construire(lod):
        M = Modele(nom)
        cloture(M, M.rng, [-L / 2 + 2 + 4 * i for i in range(L // 4)], -L / 2, L / 2, lod)
        M.boite_col(-L / 2, L / 2, -0.45, 0.35, -FOND, 3.6)
        M.raccord(-L / 2, 0, -1, 0)
        M.raccord(L / 2, 0, 1, 0)
        return M
    return lambda: exporter(nom, construire, 1, f"Clôture de bois à trois lisses, {L} studs ; bouts à mi-travée.")


def cloture_angle():
    def construire(lod):
        M = Modele("cloture_bois_angle")
        rng = M.rng
        q = (0.0, 0.0)
        poteau(M, rng, *q, lod, h=4.1, r=0.45)
        if lod == 0:
            herbes(M, rng, 0, 0, 3)
        for rz in (0.0, math.pi / 2):
            R = Matrix.Rotation(rz, 4, "Z")
            for x in (4.0,):
                c = R @ Vector((x, 0, 0))
                poteau(M, rng, c.x, c.y, lod)
                if lod == 0:
                    herbes(M, rng, c.x, c.y)
            y = -0.3 if rz == 0 else 0.3  # la face des lisses suit les modules droits posés au bout
            for z in LISSES:
                a, m, b = R @ Vector((0, y if rz == 0 else 0.0, z)), R @ Vector((4, -0.3, z)), R @ Vector((8, -0.3, z))
                a = Vector((-0.0, 0.0, z))
                lisse_bois(M, rng, a, m, lod)
                lisse_bois(M, rng, m, b, lod)
        M.boite_col(-0.45, 8, -0.45, 0.45, -FOND, 3.6)
        M.boite_col(-0.45, 0.45, 0.45, 8, -FOND, 3.6)
        M.raccord(8, 0, 1, 0)
        M.raccord(0, 8, 0, 1)
        return M
    return lambda: exporter("cloture_bois_angle", construire, 1, "Angle droit : poteau de coin à l'origine, bras de 8 studs vers +X et +Y.")


G_X = 4.4  # poteaux du portail


def portail():
    def construire(lod):
        M = Modele("cloture_portail")
        rng = M.rng
        for s in (-1, 1):
            poteau(M, rng, s * (G_X + 0.1), 0, lod, h=5.0, r=0.55)
            cloture(M, rng, [s * 6.4], min(s * G_X, s * 8), max(s * G_X, s * 8), lod)
            if lod == 0:
                herbes(M, rng, s * G_X, 0.5, 3)
                M.met("Stone", roche(rng, 0.7, 0.6, 1, 0.3).place((s * (G_X + 0.6), -0.7, 0.15), s))
        for s in (-1, 1):
            M.boite_col(min(s * (G_X - 0.4), s * 8), max(s * (G_X - 0.4), s * 8), -0.45, 0.4, -FOND, 3.8)
        M.raccord(-8, 0, -1, 0)
        M.raccord(8, 0, 1, 0)
        return M

    def vantail(lod):
        """Vantail de 7,8 studs, origine sur l'axe des gonds au sol, s'étend vers +X."""
        M = Modele("cloture_portail_porte")
        rng = M.rng
        L = 7.75
        for x, h in ((0.25, 4.0), (L - 0.2, 3.7)):
            M.met("Wood", poutre((x, 0, 0.45), (x + 0.0, 0, h), 0.42, 0.42, 0.08 if lod == 0 else 0))
        for z in (0.9, 2.15, 3.3):
            M.met("Wood", poutre((0.25, 0, z), (L - 0.2, 0, z), 0.26, 0.42, 0.06 if lod == 0 else 0))
        M.met("WoodB", poutre((0.4, -0.24, 0.95), (L - 0.4, -0.24, 3.25), 0.2, 0.36, 0.04 if lod == 0 else 0))
        if lod < 2:
            for i in range(1, 8):
                x = L * i / 8
                M.met("WoodB", planche(rng, 3.2, 0.34, 0.16).place((x, 0.22, 2.1), ry=-math.pi / 2))
        for z in (0.9, 3.3):
            M.met("Trim", boite((2.0, 0.1, 0.24)).place((1.1, -0.26, z)), tour([(0.2, -0.3), (0.2, 0.3)], 8).place((0.0, 0, z)))
        M.met("Trim", boite((0.9, 0.14, 0.3), 0.04).place((L - 0.6, -0.3, 2.15)))
        return M

    def faire():
        exporter("cloture_portail_porte", vantail, 1, "Vantail du portail de clôture ; origine sur les gonds, au sol ; porte vers +X fermée.", sens="ouvre vers +Y")
        exporter("cloture_portail", construire, 1, "Module de 16 studs, ouverture de 8 ; le vantail est à part.",
                 porte=dict(nom="portail", position=[0, 0, 0], largeur=8.0, hauteur=4.0, vantail="cloture_portail_porte.glb",
                            pivot=[-3.95, 0, 0], sens="vers +Y (90 degrés)"))
    return faire


def tressee(L=16):
    def construire(lod):
        M = Modele("cloture_tressee")
        rng = M.rng
        pas = 1.6
        xs = [-L / 2 + pas / 2 + pas * i for i in range(int(L / pas))]
        if lod == 2:
            M.met("Wood", boite((L, 0.4, 3.0)).place((0, 0, 1.5)))
        else:
            for x in xs:
                h = 3.6 + rng.uniform(-0.15, 0.35)
                M.met("Wood", rondin(rng, (x, 0, -FOND), (x + rng.uniform(-.08, .08), rng.uniform(-.08, .08), h), 0.22, 0.17, 6 if lod == 0 else 4, 3))
            nb = 12 if lod == 0 else 5
            dz = 2.95 / nb
            sub = 4 if lod == 0 else 2
            for k in range(nb):
                z = 0.25 + dz * k
                ss = -1 if k % 2 else 1
                n = int(L / pas) * sub
                P = []
                for i in range(n + 1):
                    x = -L / 2 + L * i / n
                    y = ss * 0.27 * math.sin(math.pi * (x + L / 2) / pas)
                    bout = i in (0, n)
                    P.append((x, y if not bout else 0.0, z + (0 if bout else rng.uniform(-.035, .035))))
                r = dz * 0.47
                M.met("WoodB" if k % 3 == 1 else "Wood", tube(P, [r if i in (0, n) else r * rng.uniform(0.8, 1.15) for i in range(n + 1)], 5 if lod == 0 else 4, True, 0.7))
        if lod == 0:
            for x in xs[::2]:
                herbes(M, rng, x, rng.choice((-0.5, 0.5)))
        M.boite_col(-L / 2, L / 2, -0.4, 0.4, -FOND, 3.4)
        M.raccord(-L / 2, 0, -1, 0)
        M.raccord(L / 2, 0, 1, 0)
        return M
    return lambda: exporter("cloture_tressee", construire, 1, "Clôture de branches tressées (plessis), 16 studs.")


MODELES = {
    "muret_droit_16": droit_m("muret_droit_16", 16),
    "muret_droit_32": droit_m("muret_droit_32", 32),
    "muret_angle": angle_m(),
    "muret_bout": bout_m(),
    "muret_echalier": echalier_m(),
    "cloture_bois_16": cloture_droite("cloture_bois_16", 16),
    "cloture_bois_32": cloture_droite("cloture_bois_32", 32),
    "cloture_bois_angle": cloture_angle(),
    "cloture_portail": portail(),
    "cloture_tressee": tressee(),
}


# ------------------------------------------------------------------ vues

def vue(places, cam, cible, focale=40, joueurs=(), **k):
    def f(chemin):
        sc = Scene()
        for p in places:
            sc.poser(*p)
        for j in joueurs:
            sc.joueur(*j)
        sc.rendre(chemin, cam, cible, focale, **k)
    return f


ENCLOS = [("muret_echalier", 0, 0), ("muret_droit_16", -16, 0), ("muret_bout", 12, 0), ("muret_angle", -32, 0),
          ("muret_droit_16", -32, 16, 90)]
BOIS_ = [("cloture_portail", 0, 0), ("cloture_portail_porte", -3.95, 0, 55), ("cloture_bois_16", 16, 0), ("cloture_bois_angle", -16, 0),
         ("cloture_tressee", 32, 0), ("cloture_bois_16", -16, 16, 90)]

VUES = {
    "murets_assembles": vue(ENCLOS, (16, -38, 17), (-10, 3, 1.5), 34, [(2, -6)]),
    "muret_pres": vue(ENCLOS, (9, -13, 7), (-2, 0, 1.6), 36, [(3.5, -3.5)]),
    "muret_angle": vue(ENCLOS, (-46, -13, 9), (-30, 3, 1.5), 36),
    "muret_bout_pente": vue([("muret_droit_16", -8, 0, 0, -1.1), ("muret_droit_16", 8, 0, 0, 0.0), ("muret_bout", 20, 0, 0, 0.5)],
                            (27, -20, 8), (12, 0, 1), 40, [(16, -3)]),
    "clotures_assemblees": vue(BOIS_, (26, -36, 16), (4, 3, 1), 34, [(1, -5)]),
    "portail_pres": vue(BOIS_, (8, -16, 7), (0, 0, 2), 34, [(3, -4)]),
    "cloture_angle": vue(BOIS_, (-29, -12, 8), (-14, 4, 1.5), 36),
    "tressee_pres": vue(BOIS_, (40, -13, 6), (30, 0, 1.8), 36, [(29, -3)]),
}
