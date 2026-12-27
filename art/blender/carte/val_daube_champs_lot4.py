"""Lot 4 : parcelles de 32 x 32 posables côte à côte (blé mûr, blé coupé, choux, vignes basses, sillons nus, lin en fleur).

4 000 triangles au plus chacune. La terre est un volume fermé qui descend à -3 ; aucune collision hormis le sol : on marche
dans les cultures (cartes sans collision).
"""
from val_daube_champs_kit import *  # noqa: F401,F403

C = 16.0  # demi-côté


def sol(M, rng, rangs_, amp, niveau=0.18, nx=4):
    """Terre labourée : sillons le long de X (rangs_ périodes selon Y), bords identiques d'une parcelle à l'autre."""
    ys = [-C]
    pas = 2 * C / rangs_
    for i in range(rangs_):
        y = -C + i * pas
        ys += [y + pas * 0.25, y + pas * 0.5, y + pas * 0.75, y + pas]
    zs = [niveau + amp * (0.0, 0.55, 1.0, 0.55)[j % 4] for j in range(len(ys))]
    xs = np.linspace(-C, C, nx + 1)
    P = np.array([[(x, y, z) for x in xs] for y, z in zip(ys, zs)])
    for j in range(1, len(ys) - 1):
        for i in range(1, nx):
            P[j, i, 2] += rng.uniform(-0.07, 0.07)
    m = grille_maille(P)
    n = len(ys)
    V = [tuple(v) for v in m.V]
    F = list(m.F)
    bord = [i for i in range(nx + 1)] + [j * (nx + 1) + nx for j in range(1, n)] + [(n - 1) * (nx + 1) + i for i in range(nx - 1, -1, -1)] + [j * (nx + 1) for j in range(n - 2, 0, -1)]
    base = len(V)
    V += [(V[i][0] * 0.99, V[i][1] * 0.99, -FOND) for i in bord]  # flancs à peine rentrants : pas de rayon rasant sous la dalle
    k = len(bord)
    for a in range(k):
        b = (a + 1) % k
        F.append((bord[b], bord[a], base + a, base + b))
    F.append(tuple(base + a for a in range(k))[::-1])
    M.met("Earth", Maille(V, F))
    M.boite_col(-C, C, -C, C, -FOND, niveau + amp * 0.4)
    for x, y, dx, dy in ((-C, 0, -1, 0), (C, 0, 1, 0), (0, -C, 0, -1), (0, C, 0, 1)):
        M.raccord(x, y, dx, dy)
    return pas


def mottes(M, rng, n, t=(0.2, 0.45), z=0.3):
    for _ in range(n):
        r = rng.uniform(*t)
        m = tour([(0.01, -r * 0.4), (r, -r * 0.1), (r * 0.7, r * 0.45), (0.01, r * 0.6)], 5)
        M.met("Earth", m.place((rng.uniform(-C + 1, C - 1), rng.uniform(-C + 1, C - 1), z), rng.uniform(0, 6)))


def carte_debout(M, rng, piece, case, x, y, z, l, h, a, penche=0.12, atlas=CULTURES):
    """Touffe debout : pied en (x, y, z), tournée d'un angle a autour de la verticale."""
    X = Vector((math.cos(a), math.sin(a), 0))
    n = Vector((-math.sin(a), math.cos(a), 0))
    Y = (Vector((0, 0, 1)) + n * rng.uniform(-penche, penche)).normalized()
    M.carte(piece, atlas, case, 2 if atlas == CULTURES else 4, (x, y, z), X, Y, l, h, (n.x * 0.25, n.y * 0.25, 1), rng.random() < 0.5)


def semis(M, rng, piece, case, rangs_, l, h, z, par_rang, zigzag=0.55, piece_b=None, biais=0.45):
    """Rangs serrés de cartes le long de X, tournées en alternance : dense de face comme de côté, sans dépasser la parcelle."""
    pas = 2 * C / rangs_
    for j in range(rangs_):
        y = -C + pas * (j + 0.5)
        lg = 2 * C / par_rang
        for i in range(par_rang):
            a = (biais if (i + j) % 2 else -biais) + rng.uniform(-0.2, 0.2)
            x = -C + lg * (i + 0.5) + rng.uniform(-0.25, 0.25)
            ll = l * rng.uniform(0.9, 1.1)
            demi = abs(math.cos(a)) * ll / 2
            x = min(max(x, -C + demi), C - demi)
            yy = y + (zigzag if i % 2 else -zigzag) * 0.5 + rng.uniform(-0.2, 0.2)
            yy = min(max(yy, -C + 0.45), C - 0.45)
            p = piece_b if piece_b and rng.random() < 0.3 else piece
            carte_debout(M, rng, p, case, x, yy, z, ll, h * rng.uniform(0.88, 1.12), a)


def ble_mur():
    def construire(lod):
        M = Modele("parcelle_ble_mur")
        rng = M.rng
        sol(M, rng, 8, 0.15, 0.12)
        semis(M, rng, "Herbe", 0, 22, 2.7, 3.2, 0.0, 15, 0.7, "Herbe_B", 0.6)
        M.mats["Earth"] = ((150, 122, 74), "Ground", "terre")
        return M
    return lambda: exporter("parcelle_ble_mur", construire, 4, "Blé mûr, hauteur 3 studs ; on le traverse.")


def ble_coupe():
    def construire(lod):
        M = Modele("parcelle_ble_coupe")
        rng = M.rng
        sol(M, rng, 8, 0.15, 0.12)
        semis(M, rng, "Herbe", 3, 13, 2.6, 0.75, 0.05, 14, 0.3, "Herbe_B", 0.2)
        # andains laissés au sol et quelques gerbes debout
        for y in (-8.0, 6.0):
            x = -C + 2
            while x < C - 2:
                for _ in range(2):
                    a = rng.uniform(-0.3, 0.3)
                    M.carte("Herbe_B", CULTURES, 0, 2, (x + rng.uniform(-.4, .4), y + rng.uniform(-.6, .6), 0.45), (-math.sin(a), math.cos(a), 0),
                            (math.cos(a), math.sin(a), 0.08), 1.8, 2.6, (0, 0, 1))
                x += 2.3
        for gx, gy in ((-9, 1), (5, -2), (10, 12), (-3, -13)):
            for k in range(3):
                a = TAU * k / 3
                p = (gx + 0.6 * math.cos(a), gy + 0.6 * math.sin(a))
                M.met("Straw", tube([(p[0], p[1], 0.0), (gx, gy, 1.5), (gx - 0.5 * math.cos(a), gy - 0.5 * math.sin(a), 2.6)], [0.55, 0.22, 0.45], 7))
                carte_debout(M, rng, "Herbe_B", 0, gx - 0.4 * math.cos(a), gy - 0.4 * math.sin(a), 2.2, 1.4, 1.1, a)
            M.met("Rope", tour([(0.45, -0.09), (0.55, 0), (0.45, 0.09), (0.35, 0), (0.45, -0.09)], 8).place((gx, gy, 1.5)))
        M.mats["Earth"] = ((158, 128, 78), "Ground", "terre")
        return M
    return lambda: exporter("parcelle_ble_coupe", construire, 4, "Chaume après la moisson, deux andains et quatre moyettes.")


def feuille_chou_q(M, piece, rangs_, up, centre=None):
    """Feuille en carte pliée : rangs_ = [[points] ...] du pied à la pointe, même nombre de points par rang."""
    nt, ns = len(rangs_), len(rangs_[0])
    for j in range(nt - 1):
        for i in range(ns - 1):
            P = [rangs_[j][i], rangs_[j][i + 1], rangs_[j + 1][i + 1], rangs_[j + 1][i]]
            st = [(i / (ns - 1), j / (nt - 1)), ((i + 1) / (ns - 1), j / (nt - 1)), ((i + 1) / (ns - 1), (j + 1) / (nt - 1)), (i / (ns - 1), (j + 1) / (nt - 1))]
            n = (Vector(P[1]) - Vector(P[0])).cross(Vector(P[3]) - Vector(P[0]))
            nm = [Vector(p) - centre for p in P] if centre else (n if n.dot(Vector(up)) > 0 else -n) + Vector((0, 0, 0.6))
            M.quad(piece, POTAGER, 0, 2, P, st, nm)


def modele_chou(rng):
    """Un chou type, rayon 1 : huit feuilles extérieures ondulées, deux feuilles qui enveloppent la pomme."""
    dehors = []
    for k in range(8):
        a = TAU * k / 8 + rng.uniform(-.2, .2)
        haut = k % 2  # une couronne basse étalée, une couronne relevée
        L = rng.uniform(0.92, 1.08) * (0.86 if haut else 1.08)
        w = rng.uniform(0.82, 1.0)
        u = Vector((math.cos(a), math.sin(a), 0))
        v = Vector((-math.sin(a), math.cos(a), 0))
        z0 = 0.08 + 0.1 * haut
        zm = z0 + rng.uniform(0.15, 0.3) + 0.22 * haut
        z1 = z0 + rng.uniform(0.2, 0.45) + 0.42 * haut
        vr = rng.uniform(-.14, .14)
        rangs_ = [[u * 0.12 - v * w * 0.3 + Vector((0, 0, z0)), u * 0.12 + v * w * 0.3 + Vector((0, 0, z0))],
                  [u * L * 0.62 - v * w * 0.52 + Vector((0, 0, zm - vr)), u * L * 0.62 + v * w * 0.52 + Vector((0, 0, zm + vr))],
                  [u * L * 1.08 - v * w * 0.46 + Vector((0, 0, z1 + vr)), u * L * 1.08 + v * w * 0.46 + Vector((0, 0, z1 - vr))]]
        dehors.append((rangs_, u))
    enveloppes = []
    a0 = rng.uniform(0, 6)
    for k in range(2):  # deux grandes feuilles rondes qui se recouvrent autour de la pomme
        am = a0 + k * math.pi + rng.uniform(-.2, .2)
        rangs_ = []
        for el, r, demi in ((-0.9, 0.66, 0.7), (-0.1, 0.74, 1.72), (0.65, 0.73, 1.6), (1.28 - 0.12 * k, 0.68, 0.95)):
            ligne = []
            for i in range(4):
                az = am + demi * (i / 1.5 - 1)
                rr = r + 0.035 * k + (0.035 * (i % 2))
                ligne.append(Vector((rr * math.cos(el) * math.cos(az), rr * math.cos(el) * math.sin(az), 0.64 + rr * math.sin(el))))
            rangs_.append(ligne)
        enveloppes.append((rangs_, Vector((math.cos(am), math.sin(am), 0.3))))
    return dehors, enveloppes


def choux():
    def construire(lod):
        M = Modele("parcelle_choux")
        rng = M.rng
        pas = sol(M, rng, 5, 0.5, 0.05)
        types = [modele_chou(rng) for _ in range(3)]
        for j in range(5):
            y = -C + pas * (j + 0.5)
            for i in range(10):
                x = -C + 2 * C / 10 * (i + 0.5) + rng.uniform(-.2, .2)
                yy = y + rng.uniform(-.3, .3)
                e = rng.uniform(0.86, 1.16)
                t = rng.randrange(3)
                R = Matrix.Translation((x, yy, 0.62)) @ Matrix.Rotation(rng.uniform(0, TAU), 4, "Z") @ Matrix.Diagonal((e, e, e, 1))
                R3 = R.to_3x3()
                dehors, enveloppes = types[t]
                for n, (rangs_, u) in enumerate(dehors):
                    feuille_chou_q(M, "Foliage_B" if (n + t) % 3 == 0 else "Foliage", [[R @ p for p in l] for l in rangs_], (0, 0, 1))
                for rangs_, u in enveloppes:
                    feuille_chou_q(M, "Foliage_B", [[R @ p for p in l] for l in rangs_], R3 @ u, R @ Vector((0, 0, 0.62)))
                pomme = tour([(0.005, 0.02), (0.46, 0.42), (0.43, 0.94), (0.005, 1.13)], 6)
                M.met("Legume", pomme.va(R))
        M.mats["Earth"] = ((108, 82, 56), "Ground", "terre")
        M.mats["Foliage"] = ((124, 176, 150), "Grass", None)
        M.mats["Foliage_B"] = ((178, 214, 158), "Grass", None)
        M.mats["Legume"] = ((162, 196, 136), "SmoothPlastic", None)
        return M
    return lambda: exporter("parcelle_choux", construire, 4, "Cinq rangs serrés de choux pommés (trois choux types répétés).")


def vignes():
    def construire(lod):
        M = Modele("parcelle_vignes")
        rng = M.rng
        sol(M, rng, 6, 0.2, 0.08)
        pas = 2 * C / 6
        for j in range(6):
            y = -C + pas * (j + 0.5)
            for x in np.linspace(-C + 0.3, C - 0.3, 5):  # piquets
                M.met("Wood", boite((0.28, 0.28, 3.9)).place((x, y, 1.6), rng.uniform(-.3, .3), rng.uniform(-.04, .04), rng.uniform(-.04, .04)))
            for z in (1.85, 3.0):  # deux fils
                M.met("Trim", tube([(-C + 0.2, y, z), (C - 0.2, y, z)], 0.035, 3, True))
            for i in range(8):  # ceps tordus
                x = -C + 4 * (i + 0.5) + rng.uniform(-.3, .3)
                pts = [(x, y, -0.2), (x + rng.uniform(-.35, .35), y + rng.uniform(-.2, .2), 1.0), (x + rng.uniform(-.35, .35), y, 1.9)]
                M.met("Wood", tube(pts, [0.21, 0.14, 0.1], 3, True))
            for i in range(24):  # rideau de feuillage léger, ajouré, le long des fils
                x = -C + 1.15 + (2 * C - 2.3) * i / 23 + rng.uniform(-.25, .25)
                a = rng.uniform(-.45, .45)
                nx_, ny_ = -math.sin(a), math.cos(a)
                M.carte("Foliage_B" if i % 2 else "Foliage", POTAGER, 2, 2, (x, y + rng.uniform(-.28, .28), 1.5 + rng.uniform(-.1, .3)),
                        (math.cos(a), math.sin(a), 0), (0, rng.uniform(-.2, .2), 1), 1.95, 1.8 + rng.uniform(-.2, .3),
                        (nx_ * 0.25, ny_ * 0.25, 1), rng.random() < 0.5)
            for i in range(17):  # grappes qui pendent sous le feuillage, des deux côtés
                x = -C + 1.2 + (2 * C - 2.4) * i / 16 + rng.uniform(-.4, .4)
                s = 1 if i % 2 else -1
                l, h = rng.uniform(0.72, 0.95), rng.uniform(0.95, 1.3)
                z = rng.uniform(0.7, 0.95)
                a = rng.uniform(-.4, .4)
                for da in (0.0, math.pi / 2):
                    M.carte("Fleur_grappe", POTAGER, 1, 2, (x, y + s * 0.42, z), (math.cos(a + da), math.sin(a + da), 0), (0, 0, 1), l, h, (0, s, 0.5))
        M.mats["Earth"] = ((132, 102, 70), "Ground", "terre")
        M.mats["Foliage"] = ((156, 204, 84), "Grass", None)
        M.mats["Foliage_B"] = ((200, 232, 104), "Grass", None)
        return M
    return lambda: exporter("parcelle_vignes", construire, 4, "Six rangs de vigne basse sur piquets et fils, grappes qui pendent.")


def sillons():
    def construire(lod):
        M = Modele("parcelle_sillons")
        rng = M.rng
        sol(M, rng, 12, 0.6, 0.02, 7)
        mottes(M, rng, 46, z=0.35)
        for _ in range(12):
            M.met("Stone", roche(rng, rng.uniform(0.2, 0.42), 0.6, 1, 0.3).place((rng.uniform(-14, 14), rng.uniform(-14, 14), 0.35), rng.uniform(0, 6)))
        M.mats["Earth"] = ((116, 86, 58), "Ground", "terre")
        return M
    return lambda: exporter("parcelle_sillons", construire, 4, "Sillons frais, mottes et cailloux.")


def lin():
    def construire(lod):
        M = Modele("parcelle_lin")
        rng = M.rng
        sol(M, rng, 8, 0.15, 0.12)
        semis(M, rng, "Herbe", 1, 20, 2.7, 2.2, 0.0, 14, 0.7, None, 0.6)
        # les fleurs sont sur les mêmes pieds que les tiges : mêmes cartes, case 2 de l'atlas
        q = M.cartes["Herbe"]["q"]
        dec = np.array((0.5, 0, 0))  # même découpe, case de droite (ligne du bas)
        for k, (P, uv, n) in enumerate(q):
            u0, u1 = uv[0][0], uv[1][0]
            col = 1 if max(u0, u1) > 0.5 else 0
            assert col == 1
            uvf = [(u - 0.5, v - 0.5) for u, v in uv]
            M.cartes.setdefault("Fleur", {"atlas": CULTURES, "q": []})["q"].append(([p + Vector(n) * 0.02 for p in P], uvf, n))
        M.mats["Herbe"] = ((118, 158, 92), "Grass", None)
        M.mats["Fleur"] = ((128, 158, 236), "Grass", None)
        M.mats["Earth"] = ((124, 100, 66), "Ground", "terre")
        return M
    return lambda: exporter("parcelle_lin", construire, 4, "Lin en fleur, bleu, hauteur 2 studs ; on le traverse.")


MODELES = {
    "parcelle_ble_mur": ble_mur(),
    "parcelle_ble_coupe": ble_coupe(),
    "parcelle_choux": choux(),
    "parcelle_vignes": vignes(),
    "parcelle_sillons": sillons(),
    "parcelle_lin": lin(),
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


DAMIER = [("parcelle_ble_mur", -32, 0), ("parcelle_choux", 0, 0), ("parcelle_vignes", 32, 0),
          ("parcelle_ble_coupe", -32, 32), ("parcelle_lin", 0, 32), ("parcelle_sillons", 32, 32)]
VUES = {
    "damier": vue(DAMIER, (10, -88, 62), (0, 14, 0), 38, [(-16, -3)]),
    "choux": vue(DAMIER, (12, -17, 9), (1, -7, 0.5), 34, [(9, -9)]),
    "vignes": vue(DAMIER, (50, -18, 8), (33, -8, 1.5), 36, [(45, -13.3)]),
    "choux_tres_pres": vue(DAMIER, (3.5, -18.6, 4.6), (0.3, -13.4, 0.8), 40),
    "vignes_tres_pres": vue(DAMIER, (35.5, -18.2, 3.2), (31.5, -13.33, 1.7), 36),
    "ble_tres_pres": vue(DAMIER, (-29, -22, 4.6), (-31, -12, 2), 36),
    "coupe_tres_pres": vue(DAMIER, (-35, 17, 5), (-40.5, 25, 0.8), 36),
    "lin_tres_pres": vue(DAMIER, (4, 13, 4.2), (0, 20, 1.3), 36),
    "sillons_tres_pres": vue(DAMIER, (36, 17, 4.5), (32, 24, 0.3), 36),
}
