"""Lot 2 : haies bocagères (talus de terre, troncs, cartes de rameaux de l'atlas de Studio vegetation/rameaux.png)."""
from val_daube_champs_kit import *  # noqa: F401,F403

# cases de rameaux.png (4 x 4) : noisetier, aubépine, aubépine en fleur, arbuste en masse
NOISETIER, AUBEPINE, AUB_FLEUR, MASSE = 12, 13, 14, 15
H_HAIE, DEMI = 6.4, 2.2


def profil(z):
    """Demi-épaisseur de la haie à la hauteur z (au-dessus du talus)."""
    return float(np.interp(z, [0.6, 2.0, 3.6, 5.2, 6.4, 7.2], [1.5, 2.1, 2.2, 1.9, 1.2, 0.4]))


def rameau(M, rng, piece, pied, dehors, haut, case, lod, t, bornes=None, R=None):
    """Une carte : rameau de 20 à 45 feuilles de 0,3 à 0,45 stud, pied caché dans la haie, face tournée au dehors."""
    d = Vector(dehors).normalized()
    y = Vector(haut).normalized()
    x = y.cross(d)
    if x.length < 0.1:
        x = y.orthogonal()
    x.normalize()
    a = rng.uniform(-0.5, 0.5)  # vrille : la carte ne se lit jamais de profil
    x = (x * math.cos(a) + d * math.sin(a)).normalized()
    nm = (d * 0.8 + Vector((0, 0, 0.55))).normalized()
    H = t * rng.uniform(1.0, 1.15)
    pied = Vector(pied)
    if bornes:  # la carte entière tient entre les deux bouts : le module voisin continue la haie
        xs = [pied.x + s * x.x * t / 2 + h * y.x * H for s in (-1, 1) for h in (0, 1)]
        pied.x += max(0.0, bornes[0] - min(xs)) - max(0.0, max(xs) - bornes[1])
    if R:
        R3 = R.to_3x3()
        pied, x, y, nm = R @ pied, R3 @ x, R3 @ y, R3 @ nm
    M.carte(piece, RAMEAUX, case, 4, pied, x, y, t, H, nm, rng.random() < 0.5)


def feuillage(M, rng, x0, x1, lod, p=(0, 0, 0), rz=0.0, haut=lambda x: H_HAIE, fin0=False, fin1=False):
    """Masse de rameaux entre x0 et x1 : dedans sombre, dehors clair. fin0 / fin1 : bout arrondi (sinon coupé net)."""
    R = Matrix.Translation(p) @ Matrix.Rotation(rz, 4, "Z")
    t = (2.0, 3.0, 4.2)[lod]
    pas = (0.95, 1.7, 3.0)[lod]

    def pose(piece, q, dh, up, case, taille):
        rameau(M, rng, piece, q, dh, up, case, lod, taille, (x0 - (0.0 if fin0 else 0.4), x1 + (0.0 if fin1 else 0.4)), R)

    nz = 6 if lod == 0 else (4 if lod == 1 else 2)
    nx = max(1, round((x1 - x0) / pas))
    for j in range(nz):
        for side in (-1, 1):
            for i in range(nx):
                x = x0 + (x1 - x0) * (i + rng.uniform(0.15, 0.85)) / nx
                z = 0.6 + (haut(x) - 1.6) * (j + rng.uniform(0.1, 0.9)) / nz
                w = profil(z * H_HAIE / haut(x)) * (1 + 0.2 * math.sin(x * 1.7 + j * 1.9 + side))
                dehors = side * w * rng.uniform(0.55, 1.0)
                up = (rng.uniform(-0.6, 0.6), side * rng.uniform(0.1, 0.55), rng.uniform(0.6, 1.0))
                clair = dehors * side > 1.25 and z > 2.2
                case = rng.choice((NOISETIER, NOISETIER, AUBEPINE, MASSE))
                piece = "Foliage_B" if clair and rng.random() < 0.75 else "Foliage"
                if lod == 0 and z > 2.5 and rng.random() < 0.07:
                    case, piece = AUB_FLEUR, "Fleur"
                pose(piece, (x, dehors, z - t * 0.3), (rng.uniform(-.4, .4), side, 0.2), up, case, t * rng.uniform(0.85, 1.2))
    # cœur sombre : rameaux dans le plan de la haie, on ne voit pas au travers
    for i in range(max(1, round((x1 - x0) / (pas * 1.15)))):
        x = x0 + (x1 - x0) * (i + 0.5) / max(1, round((x1 - x0) / (pas * 1.15)))
        for z in np.arange(0.5, haut(x) - 2.2, t * 0.72):
            pose("Foliage", (x + rng.uniform(-.3, .3), rng.uniform(-.45, .45), z), (rng.uniform(-.25, .25), rng.choice((-1, 1)), 0.1),
                 (rng.uniform(-.35, .35), 0, 1), MASSE, t * 1.25)
    # cime : jeunes pousses dressées, silhouette déchiquetée
    n = max(2, round((x1 - x0) / (pas * 0.62)))
    for i in range(n):
        x = x0 + (x1 - x0) * (i + rng.uniform(0.1, 0.9)) / n
        h = haut(x)
        a = rng.uniform(0, math.pi)
        pose("Foliage_B", (x, rng.uniform(-0.9, 0.9), h - t * rng.uniform(0.85, 1.25)), (math.cos(a), math.sin(a), 0.6),
             (rng.uniform(-.35, .35), rng.uniform(-.35, .35), 1), rng.choice((NOISETIER, AUBEPINE)), t * rng.uniform(0.8, 1.1))
        if lod < 2:  # dessus couché : vu d'en haut ou de la pente
            pose("Foliage_B", (x, -t * 0.45, h - 1.45 + rng.uniform(-.3, .2)), (0, 0, 1), (rng.uniform(-.4, .4), 1, 0.12), MASSE, t)
    x = x0 + rng.uniform(1.5, 3.5)
    while x < x1 - 1.5:  # pousses folles : la silhouette n'est jamais une règle
        for k in range(3 if lod == 0 else 1):
            pose("Foliage_B" if k else "Foliage", (x + rng.uniform(-.6, .6), rng.uniform(-0.8, 0.8), haut(x) - 1.3 + 0.55 * k),
                 (math.cos(k * 2.1), math.sin(k * 2.1), 0.3), (rng.uniform(-.55, .55), rng.uniform(-.4, .4), 1),
                 rng.choice((NOISETIER, AUBEPINE)), t * (1.05 - 0.18 * k))
        x += rng.uniform(3.5, 6.0)
    x = x0 + rng.uniform(2.0, 4.0)
    while lod == 0 and x < x1 - 2.0:  # houppes : des cépées dépassent en dômes, la haie se lit de loin comme une file d'arbustes
        hx, r, y0_ = x, rng.uniform(1.3, 1.9), rng.uniform(-0.4, 0.4)
        c = Vector((hx, y0_, haut(hx) - 0.9 + rng.uniform(0.0, 1.5)))
        for i in range(18):
            a, e = i * 2.4 + rng.uniform(-.3, .3), rng.uniform(-0.15, 1.35)
            d = Vector((math.cos(a) * math.cos(e), math.sin(a) * math.cos(e), math.sin(e)))
            pose("Foliage_B" if e > 0.5 else "Foliage", c + d * r * 0.55 - Vector((0, 0, 0.7)), (d.x, d.y, 0.3),
                 (d.x * 0.7, d.y * 0.7, 0.75), rng.choice((NOISETIER, AUBEPINE, MASSE)), t * rng.uniform(0.85, 1.05))
        x += rng.uniform(5.0, 8.0)
    for fin, xb, s in ((fin0, x0, -1), (fin1, x1, 1)):
        if not fin:
            continue
        for j in range(4 if lod == 0 else 2):
            for y in (-1.2, 0.0, 1.2):
                z = 0.5 + j * (haut(xb) - 2.2) / (4 if lod == 0 else 2) + rng.uniform(-.3, .3)
                q = (xb - s * rng.uniform(0.6, 1.0), y * profil(z) / 2.0, z)
                rameau(M, rng, "Foliage_B" if j > 1 else "Foliage", q, (s, y * 0.4, 0.1), (s * 0.35, rng.uniform(-.3, .3), 1),
                       rng.choice((NOISETIER, AUBEPINE)), lod, t, (x0, x1), R)


def talus(M, rng, x0, x1, lod, p=(0, 0, 0), rz=0.0, fin0=False, fin1=False):
    """Levée de terre fermée, bouts nets à x0 et x1 (arrondie et basse aux fins)."""
    nx = max(2, int((x1 - x0) / (1.0 if lod == 0 else 2.5 if lod == 1 else 8)))
    prof = [(-2.3, -FOND), (-2.25, -0.1), (-1.6, 0.65), (-0.6, 1.05), (0.6, 1.05), (1.6, 0.65), (2.25, -0.1), (2.3, -FOND)]
    if lod == 2:
        prof = [prof[0], prof[2], prof[5], prof[7]]
    P = np.zeros((nx + 1, len(prof), 3))
    for i in range(nx + 1):
        x = x0 + (x1 - x0) * i / nx
        k = 1.0
        if fin0:
            k = min(k, 0.45 + 0.55 * min(1, (x - x0) / 2.0))
        if fin1:
            k = min(k, 0.45 + 0.55 * min(1, (x1 - x) / 2.0))
        for j, (y, z) in enumerate(prof):
            bout = i in (0, nx)  # section identique aux deux bouts : les modules se raccordent
            d = 0 if bout or j in (0, len(prof) - 1) else 1
            P[i, j] = (x, y * k + d * rng.uniform(-.16, .16), (z * k if z > 0 else z) + d * rng.uniform(-.13, .13))
    n = len(prof)
    m = grille_maille(P, True)
    m.F += [tuple(range(n)), tuple(range(nx * n, (nx + 1) * n))[::-1]]
    orient = orienter_volume(m)
    M.met("Earth", orient.place(p, rz))


def orienter_volume(m):
    T = np.array([(f[0], f[i], f[i + 1]) for f in m.F for i in range(1, len(f) - 1)])
    if np.einsum("ij,ij->", m.V[T[:, 0]], np.cross(m.V[T[:, 1]], m.V[T[:, 2]])) < 0:
        m.F = [f[::-1] for f in m.F]
    return m


def bois_haie(M, rng, x0, x1, lod, p=(0, 0, 0), rz=0.0, haut=H_HAIE):
    """Cépées : deux à trois brins tordus par pied, visibles sous le feuillage."""
    if lod == 2:
        return
    x = x0 + 1.0
    while x < x1 - 0.6:
        y = rng.uniform(-.4, .4)
        for k in range(rng.randrange(2, 4) if lod == 0 else 1):
            dx, dy = rng.uniform(-0.9, 0.9), rng.uniform(-1.0, 1.0)
            bx = min(max(x + dx, x0 + 0.3), x1 - 0.3)
            m = rondin(rng, (x, y, -0.6), (bx, y + dy, rng.uniform(3.2, haut - 2.0)), 0.28 if k == 0 else 0.18, 0.07, 6 if lod == 0 else 4, 5 if lod == 0 else 3)
            M.met("Wood", m.place(p, rz))
        x += rng.uniform(2.0, 2.9)


def pied_herbe(M, rng, x0, x1, lod, p=(0, 0, 0), rz=0.0):
    if lod:
        return
    R = Matrix.Translation(p) @ Matrix.Rotation(rz, 4, "Z")
    for i in range(int((x1 - x0) * 1.3)):
        x, s = rng.uniform(x0 + 0.7, x1 - 0.7), rng.choice((-1, 1))
        a = rng.uniform(-0.6, 0.6)
        M.carte("Herbe", CULTURES, 3, 2, R @ Vector((x, s * rng.uniform(1.7, 2.5), -0.1)), Matrix.Rotation(rz + a, 3, "Z") @ Vector((1, 0, 0)),
                (0, 0, 1), rng.uniform(0.9, 1.4), rng.uniform(0.7, 1.3), (0, 0, 1))
    for i in range(int((x1 - x0) * 1.1)):  # l'herbe monte sur le talus
        x, s = rng.uniform(x0 + 0.7, x1 - 0.7), rng.choice((-1, 1))
        a = rng.uniform(-0.6, 0.6)
        y = rng.uniform(0.9, 1.7)
        M.carte("Herbe", CULTURES, 3, 2, R @ Vector((x, s * y, 1.2 - y * 0.6)), Matrix.Rotation(rz + a, 3, "Z") @ Vector((1, 0, 0)),
                (0, s * 0.35, 1), rng.uniform(1.0, 1.5), rng.uniform(0.7, 1.1), (0, 0, 1))
    M.mats["Herbe"] = ((112, 140, 62), "Grass", None)
    M.mats["Earth"] = ((96, 82, 52), "Ground", "terre")


def pan(M, x0, x1, lod, p=(0, 0, 0), rz=0.0, haut=lambda x: H_HAIE, fin0=False, fin1=False):
    rng = M.rng
    talus(M, rng, x0, x1, lod, p, rz, fin0, fin1)
    bois_haie(M, rng, x0 + (0.8 if fin0 else 0), x1 - (0.8 if fin1 else 0), lod, p, rz, haut((x0 + x1) / 2))
    feuillage(M, rng, x0, x1, lod, p, rz, haut, fin0, fin1)
    pied_herbe(M, rng, x0, x1, lod, p, rz)


def droite(nom, L, h):
    def construire(lod):
        M = Modele(nom)
        ph = M.rng.uniform(0, 6)
        haut = lambda x: H_HAIE + h * math.sin(x * 0.7 + ph) * max(0, math.cos(math.pi * x / L))
        pan(M, -L / 2, L / 2, lod, haut=haut)
        M.boite_col(-L / 2, L / 2, -1.6, 1.6, -FOND, 5.8)
        M.raccord(-L / 2, 0, -1, 0)
        M.raccord(L / 2, 0, 1, 0)
        return M
    return lambda: exporter(nom, construire, 2, f"Haie bocagère droite, {L} studs, environ 7 de haut, sur talus.")


def angle():
    def construire(lod):
        M = Modele("haie_angle")
        pan(M, -2.0, 8, lod)
        pan(M, 2.0, 8, lod, rz=math.pi / 2)
        M.boite_col(-1.6, 8, -1.6, 1.6, -FOND, 5.8)
        M.boite_col(-1.6, 1.6, 1.6, 8, -FOND, 5.8)
        M.raccord(8, 0, 1, 0)
        M.raccord(0, 8, 0, 1)
        return M
    return lambda: exporter("haie_angle", construire, 2, "Angle droit de haie : coin à l'origine, bras de 8 studs vers +X et +Y.")


def bout():
    def construire(lod):
        M = Modele("haie_bout")
        haut = lambda x: H_HAIE if x < 0 else H_HAIE - x * 0.55
        pan(M, -4, 4, lod, haut=haut, fin1=True)
        M.boite_col(-4, 3.2, -1.6, 1.6, -FOND, 4.8)
        M.raccord(-4, 0, -1, 0)
        return M
    return lambda: exporter("haie_bout", construire, 2, "Fin de haie de 8 studs ; raccord côté -X (tourner de 180° pour l'autre bout).")


def trouee():
    def construire(lod):
        M = Modele("haie_trouee")
        rng = M.rng
        pan(M, -8, -3.0, lod, haut=lambda x: H_HAIE + min(0, (-3.6 - x)) * 0.0 - max(0, x + 5) * 0.7, fin1=True)
        pan(M, 3.0, 8, lod, haut=lambda x: H_HAIE - max(0, 5 - x) * 0.7, fin0=True)
        if lod < 2:  # vieux pieux et terre foulée dans le passage
            for x, h in ((-2.9, 2.8), (2.95, 2.3)):
                M.met("Wood", rondin(rng, (x, 0.2, -1.0), (x * 1.03, 0.1, h), 0.3, 0.24, 7, 3))
        M.boite_col(-8, -3.0, -1.6, 1.6, -FOND, 5.8)
        M.boite_col(3.0, 8, -1.6, 1.6, -FOND, 5.8)
        M.raccord(-8, 0, -1, 0)
        M.raccord(8, 0, 1, 0)
        return M
    return lambda: exporter("haie_trouee", construire, 2, "Haie avec une trouée de 6 studs au milieu (passage libre), module de 16.")


MODELES = {
    "haie_droite_a": droite("haie_droite_a", 16, 0.5),
    "haie_droite_b": droite("haie_droite_b", 16, 1.1),
    "haie_droite_32": droite("haie_droite_32", 32, 0.9),
    "haie_angle": angle(),
    "haie_bout": bout(),
    "haie_trouee": trouee(),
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


ENS = [("haie_angle", -24, 0), ("haie_droite_a", -8, 0), ("haie_trouee", 8, 0), ("haie_droite_b", 24, 0), ("haie_bout", 36, 0),
       ("haie_droite_32", -24, 24, 90)]
VUES = {
    "haie_loin": vue(ENS, (60, -150, 45), (4, 8, 3), 45),
    "haie_tres_pres": vue(ENS, (-9, -8.5, 4.6), (-7, 0, 3.6), 34),
    "haies_assemblees": vue(ENS, (24, -58, 26), (0, 6, 2), 34, [(8, -5)]),
    "haie_joueur": vue(ENS, (-1, -17, 6), (8, 0, 3), 30, [(9, -5)]),
    "haie_raccord": vue(ENS, (-8, -20, 9), (-15, 0, 3), 36, [(-12, -5)]),
    "haie_bout_angle": vue(ENS, (50, -18, 10), (32, 0, 3), 36, [(41, -3)]),
}
