"""pont_midi : pont rustique de la route du Midi, piles de pierre, poutres et tablier de bois, bacs de fleurs.

Route le long de X, façade vers -Y. Portée libre 42 studs entre les deux piles, chaussée de 18 studs, rampes de pierre de 16 degrés.
Base z = 0 ; le sol de la route doit tomber à z = 11 (`niveau_sol`) aux deux bouts ; l'eau passe vers z = 3.
"""
from val_daube_route_socle import *  # noqa: F401,F403

DEMI = 35.0            # demi-longueur totale
PORTEE = 21.0          # demi-portée libre : 42 studs entre les piles
BOUT_BOIS = 21.4       # où le tablier de bois finit sur la pile
Z_TAB, Z_BOUT = 15.0, 11.0
Y_PILE = 10.5          # demi-largeur des piles
Y_CHAUSSEE = 9.0       # demi-chaussée : 18 studs
H_PAR = 2.3            # parapet de pierre au-dessus de la chaussée

MATS = {
    "Stone": ((164, 154, 134), "Limestone", "pierre_taille"),
    "Wood": ((150, 116, 80), "Wood", "bois"),
    "WoodNew": ((214, 184, 132), "Wood", "bois"),
    "Trim": ((60, 55, 53), "Metal", "metal_martele"),
    "MossFeuille": ((80, 108, 50), "Grass", None),
    "Accent": ((204, 82, 70), "Fabric", None),
}


def rampe_z(x):
    """Chaussée de pierre sur les piles : de 15 (bord du bois) à 11 (bout)."""
    ax = abs(x)
    return Z_TAB if ax <= BOUT_BOIS else Z_TAB - (ax - BOUT_BOIS) * (Z_TAB - Z_BOUT) / (DEMI - BOUT_BOIS)


def tr(M, piece, x0, x1, bas, haut, y0, y1, pas=40.0):
    n = max(1, round((x1 - x0) / pas))
    xs = [x0 + (x1 - x0) * i / n for i in range(n + 1)]
    for a, b in zip(xs, xs[1:]):
        M.met(piece, bande(a, b, bas(a), bas(b), haut(a), haut(b), y0, y1))


def piles(M, lod, rng):
    k = (1.0, 2.0, 4.0)[lod]
    for sx in (-1, 1):
        x0, x1 = sorted((sx * PORTEE, sx * DEMI))
        tr(M, "Stone", x0, x1, lambda x: 0.0, lambda x: rampe_z(x) - 0.3, -Y_PILE, Y_PILE)
        for sg in (-1, 1):
            tr(M, "Stone", x0, x1, lambda x: rampe_z(x) - 0.5, lambda x: rampe_z(x) + H_PAR, sg * (Y_CHAUSSEE - 0.2) if sg > 0 else -Y_PILE,
               sg * Y_PILE if sg > 0 else -(Y_CHAUSSEE - 0.2))
    if lod == 2:
        return
    sh = lambda x: rampe_z(x) - Z_TAB  # noqa: E731
    for sx in (-1, 1):
        x0, x1 = sorted((sx * PORTEE, sx * DEMI))
        for sg in (-1, 1):
            # parement extérieur de la pile (face nord ou sud) : assises parallèles à la rampe
            if sg < 0:
                a, b = ((x0, -Y_PILE), (x1, -Y_PILE))
                xs = lambda s, x0=x0: x0 + s  # noqa: E731
            else:
                a, b = ((x1, Y_PILE), (x0, Y_PILE))
                xs = lambda s, x1=x1: x1 - s  # noqa: E731
            f = droit(a, b)
            ass = rangs(Z_TAB + H_PAR, 0.0, rng, (1.3 * (1 if lod == 0 else 1.5), 1.9 * (1 if lod == 0 else 1.5)))
            appareil(M, f, DEMI - PORTEE, ass, lambda s, z: True, ("Stone",), rng, long_=(1.8, 3.8), saillie=(0.08, 0.42),
                     shift=lambda s, xs=xs: sh(xs(s)), zmin=1.6, k=k, bi=0.22)
            # parement intérieur du parapet
            a, b = ((x1, sg * Y_CHAUSSEE), (x0, sg * Y_CHAUSSEE)) if sg < 0 else ((x0, sg * Y_CHAUSSEE), (x1, sg * Y_CHAUSSEE))
            f = droit(a, b)
            xi = (lambda s, x1=x1: x1 - s) if sg < 0 else (lambda s, x0=x0: x0 + s)
            appareil(M, f, DEMI - PORTEE, rangs(Z_TAB + H_PAR, Z_TAB - 0.4, rng, (1.2, 1.2)), lambda s, z: True, ("Stone",), rng,
                     long_=(1.8, 3.4), shift=lambda s, xi=xi: sh(xi(s)), k=k)
        # face de la pile tournée vers l'eau, avec corbeau de pierre sous les poutres
        a, b = ((sx * PORTEE, Y_PILE), (sx * PORTEE, -Y_PILE)) if sx > 0 else ((-PORTEE, -Y_PILE), (-PORTEE, Y_PILE))
        appareil(M, droit(a, b), 2 * Y_PILE, rangs(Z_TAB, 1.8, rng, (1.3, 1.9)), lambda s, z: True, ("Stone",), rng,
                 long_=(1.8, 3.8), saillie=(0.08, 0.4), zmin=1.6, k=k, bi=0.22)
        M.met("Stone", boite((1.9, 2 * Y_PILE - 0.4, 1.35), 0.14 if lod == 0 else 0).place((sx * (PORTEE - 0.85), 0, 7.4)))


def dallage_pierre(M, lod, rng):
    k = (1.0, 2.0, 4.0)[lod]
    if lod == 2:
        return
    for sx in (-1, 1):
        x0, x1 = sorted((sx * BOUT_BOIS, sx * DEMI))
        pave(M, "Stone", [(x0, x1)], -Y_CHAUSSEE, Y_CHAUSSEE, rampe_z, rng, rang=(2.2, 3.0), larg=(2.2, 3.6), prof=0.4, bi=0.16, k=k)


def couronnement(M, lod, rng):
    pos = []
    for sx in (-1, 1):
        x0, x1 = sorted((sx * PORTEE, sx * DEMI))
        for sg in (-1, 1):
            y = sg * (Y_CHAUSSEE + Y_PILE) / 2
            pos += [(y, p) for p in chaperon(M, "Stone", [(x0, x1)], y, rampe_z, H_PAR, rng, lg=(2.8 * (1 if lod == 0 else 2), 4.0 * (1 if lod == 0 else 2)),
                                              larg=2.1, ep=0.85, ch=0.22 if lod == 0 else 0.0)]
        # borne ronde au bout
        x = sx * (DEMI - 1.0)
        for sg in (-1, 1):
            M.met("Stone", tour([(1.35, 0), (1.3, 2.4), (1.5, 2.5), (1.5, 2.9), (0.95, 3.1), (0.7, 3.5), (0.01, 3.6)], 12 if lod == 0 else 6).place((x, sg * (Y_CHAUSSEE + Y_PILE) / 2, rampe_z(x) + H_PAR + 0.75 - 0.3)))
    return pos


# ------------------------------------------------------------------ charpente

def charpente(M, lod, rng):
    xa, xb = -PORTEE - 1.4, PORTEE + 1.4
    ys = (-7.2, -2.4, 2.4, 7.2)
    for y in ys:
        M.met("Wood", boite((xb - xa, 1.7, 2.6), 0.12 if lod == 0 else 0).bruite(0.03, 3, 1, 2).place(((xa + xb) / 2, y, 11.9)))
        if lod == 2:
            continue
        for sx in (-1, 1):
            a = (sx * (PORTEE - 0.3), y, 8.0)
            b = (sx * 9.0, y, 10.7)
            M.met("Wood", poutre(a, b, 1.35, 1.5, 0.1))
            # sabot de fer à la jonction
            M.met("Trim", boite((0.32, 2.0, 3.0), 0.05).place((sx * 9.0, y, 11.9)))
            for dz in (-0.9, 0.9):
                M.met("Trim", tour([(0.26, 0), (0.22, 0.12), (0.01, 0.16)], 6).place((sx * 9.0 + 0.16 * sx, y, 11.9 + dz), 0.0, 0.0, sx * math.pi / 2))
    if lod == 2:
        return
    # croix de Saint-André entre les poutres
    for x in (-15.0, 0.0, 15.0):
        for y0, y1 in ((-7.2, -2.4), (-2.4, 2.4), (2.4, 7.2)):
            for a, b in (((x, y0 + 0.85, 10.9), (x, y1 - 0.85, 13.0)), ((x, y0 + 0.85, 13.0), (x, y1 - 0.85, 10.9))):
                M.met("Wood", poutre(a, b, 0.5, 0.65, 0.05))
    # solives et tablier
    x = -19.6
    while x < 19.7:
        M.met("Wood", boite((1.2, 21.4, 1.3), 0.08 if lod == 0 else 0).bruite(0.03, 2.5, int(x * 3) % 90, 2).place((x, 0, 14.0)))
        x += 3.9


def tablier(M, lod, rng):
    n = 36
    x0 = -BOUT_BOIS
    pas = 2 * BOUT_BOIS / n
    neuve = 19
    plan = []
    for i in range(n):
        xc = x0 + pas * (i + 0.5)
        w = pas - 0.09
        L = 20.8 + rng.uniform(-0.15, 0.1)
        piece = "WoodNew" if i == neuve else "Wood"
        ep = 0.62 + (0.05 if i == neuve else 0) + rng.uniform(-0.04, 0.04)
        m = planche(rng, L, w, ep, 0.05 if lod == 0 else 0.0, 0.015)
        M.met(piece, m.place((xc, 0, Z_TAB - ep / 2 - (0.0 if i != neuve else -0.02)), math.pi / 2 + rng.uniform(-0.008, 0.008)))
        plan.append(xc)
        if lod == 0:
            for sy in (-9.6, 9.6) if i != neuve else (-9.6, -6.0, 6.0, 9.6):
                nx, ny = xc + rng.uniform(-0.2, 0.2), sy
                M.met("Trim", caisson(nx - 0.12, nx + 0.12, ny - 0.12, ny + 0.12, Z_TAB - 0.02, Z_TAB + 0.07))
    xn = plan[neuve]
    # rapiéçage : deux plaques de fer clouées sur la planche voisine fendue, planche neuve cerclée
    if lod == 0:
        for dx in (-pas, pas):
            M.met("Trim", boite((pas * 0.9, 3.3, 0.14), 0.04).place((xn + dx, 4.5, Z_TAB + 0.07)))
            for ex in (-0.35, 0.35):
                for ey in (-1.3, 1.3):
                    M.met("Trim", caisson(xn + dx + ex - 0.11, xn + dx + ex + 0.11, 4.5 + ey - 0.11, 4.5 + ey + 0.11, Z_TAB + 0.12, Z_TAB + 0.22))
    M.points["planche_neuve"] = [round(xn, 2), 0.0, Z_TAB]
    # rives : planches de chant qui cachent les bouts des planches
    for sg in (-1, 1):
        M.met("Wood", boite((2 * BOUT_BOIS + 0.4, 0.5, 1.25), 0.06 if lod == 0 else 0).place((0, sg * 10.55, Z_TAB - 0.5)))


def garde_corps(M, lod, rng):
    pas = 5.3
    xs = [-PORTEE + 0.5 + pas * i for i in range(9)]
    xs = [x for x in xs if abs(x) < BOUT_BOIS]
    z0 = Z_TAB
    yc = 9.45
    for sg in (-1, 1):
        y = sg * yc
        for i, x in enumerate(xs):
            neuf = sg < 0 and i == 5
            h = 3.4 if i not in (0, len(xs) - 1) else 3.9
            M.met("WoodNew" if neuf else "Wood", boite((0.85, 0.85, h), 0.1 if lod == 0 else 0).bruite(0.025, 2, i + 7, 2).place((x, y, z0 + h / 2)))
            if lod == 0 and i in (0, len(xs) - 1):
                M.met("Wood", tour([(0.5, 0), (0.55, 0.35), (0.4, 0.6), (0.01, 0.8)], 10).place((x, y, z0 + h)))
            if lod == 0:
                # clé de fer en haut du poteau
                M.met("Trim", boite((1.0, 1.0, 0.22), 0.04).place((x, y, z0 + 3.0)))
        if lod == 2:
            M.met("Wood", caisson(xs[0], xs[-1], y - 0.4, y + 0.4, z0 + 2.9, z0 + 3.5))
            continue
        for zr, e in ((3.15, 0.8), (1.75, 0.55), (0.55, 0.55)):
            M.met("Wood", boite((xs[-1] - xs[0], e, e if zr > 3 else e), 0.1 if lod == 0 else 0).bruite(0.025, 2.5, int(zr * 10), 2).place((0, y, z0 + zr)))
    return xs


def bacs(M, lod, rng, xs):
    """Bacs de fleurs accrochés à l'extérieur des garde-corps, entre les poteaux."""
    if lod == 2:
        return
    for sg in (-1, 1):
        for i in (0, 2, 4, 6) if sg < 0 else (1, 3, 5, 7):
            if i + 1 >= len(xs):
                continue
            xc = (xs[i] + xs[i + 1]) / 2
            y = sg * 10.55
            z = Z_TAB + 1.35
            L = xs[i + 1] - xs[i] - 1.0
            M.met("Wood", caisson(xc - L / 2, xc + L / 2, y - 0.62, y + 0.62, z - 0.55, z - 0.4))              # fond
            for s2 in (-1, 1):
                ya, yb = sorted((y + s2 * 0.62, y + s2 * 0.5))
                M.met("Wood", caisson(xc - L / 2, xc + L / 2, ya, yb, z - 0.55, z + 0.62))                    # long côté
                xa, xb = sorted((xc + s2 * L / 2, xc + s2 * (L / 2 - 0.12)))
                M.met("Wood", caisson(xa, xb, y - 0.62, y + 0.62, z - 0.55, z + 0.62))                        # bout
            if lod == 0:
                for lx in (-L / 2 + 0.5, L / 2 - 0.5):
                    ya, yb = sorted((y, sg * 9.45))
                    M.met("Trim", caisson(xc + lx - 0.13, xc + lx + 0.13, ya, yb, z + 1.55, z + 1.75))       # crochet par-dessus la lisse haute
                    M.met("Trim", caisson(xc + lx - 0.13, xc + lx + 0.13, y - 0.13 + sg * 0.5, y + 0.13 + sg * 0.5, z - 0.1, z + 1.75))
            M.met("MossFeuille", roche(rng, 1.0, 0.5, 1, 0.5, 3).place((xc, y, z + 0.5), rng.uniform(0, 6), 0, 0, (L * 0.5, 0.85, 0.7)))
            nf = 8 if lod == 0 else 3
            for j in range(nf):
                fx = xc + (j / max(1, nf - 1) - 0.5) * (L - 0.9) + rng.uniform(-0.2, 0.2)
                fy = y + rng.uniform(-0.28, 0.28)
                if lod == 0:
                    fleur(M, "MossFeuille", "Accent" if j % 3 else "WoodNew", (fx, fy, z + 0.6), rng, h=rng.uniform(0.8, 1.7), r=0.34, n=5 if j % 2 else 6)
                else:
                    M.met("Accent", feuille(0.5, 0.5, 0.1, 0.1).place((fx, fy, z + 1.2)))
            if lod == 0:
                for j in range(3):
                    fx = xc + rng.uniform(-L / 2 + 0.4, L / 2 - 0.4)
                    pts = [(fx, y + sg * 0.66, z + 0.5), (fx + rng.uniform(-.2, .2), y + sg * 0.85, z + 0.1), (fx + rng.uniform(-.3, .3), y + sg * 0.88, z - 0.7),
                           (fx + rng.uniform(-.4, .4), y + sg * 0.8, z - 1.5)]
                    M.met("MossFeuille", tube(pts, [0.07, 0.06, 0.05, 0.03], 4))
                    for t in (0, 1, 2):
                        px = pts[t + 1]
                        M.met("MossFeuille", feuille(0.5, 0.42, 0.2, 0.3).place((px[0], px[1], px[2]), rng.uniform(0, 6), 0.4, 0.3))


def vegetation(M, lod, rng, pos):
    if lod:
        return
    for y, (x, z) in pos:
        if rng.random() < 0.55:
            M.met("MossFeuille", roche(rng, rng.uniform(0.45, 0.9), 0.34, 1, 0.55, 3).place((x + rng.uniform(-1.2, 1.2), y + rng.uniform(-0.5, 0.5), z + 0.45), rng.uniform(0, 6)))
    bvh = Maille(np.zeros((0, 3)), []).plus(*M.g["Stone"]).bvh()
    for sg in (-1, 1):
        for x in (-33, -27, 24, 31) if sg < 0 else (-30, 28):
            lierre(M, "MossFeuille", bvh, (x, sg * (Y_PILE + 0.3), 3.4), 9.5, rng, n=15, larg=3.8, t=(0.7, 1.3))
    for sx in (-1, 1):                 # lierre sur la face vers l'eau
        lierre(M, "MossFeuille", bvh, (sx * (PORTEE - 0.3), rng.uniform(-5, 5), 4.0), 7.0, rng, n=14, larg=4.2, t=(0.7, 1.3))
    for sg in (-1, 1):
        for _ in range(18):
            x = rng.uniform(-DEMI + 1, DEMI - 1)
            if abs(x) < BOUT_BOIS:
                continue
            touffe(M, "MossFeuille", (x, sg * (Y_CHAUSSEE - 0.05), rampe_z(x) - 0.2), rng, n=5, h=(0.5, 1.3), w=0.14, r=0.35)


def collisions_points(M):
    M.col((0, 0, Z_TAB - 1.0), (2 * BOUT_BOIS, 20.8, 2.0))
    M.rampe((-DEMI, 0, Z_BOUT), (-BOUT_BOIS, 0, Z_TAB), 2 * Y_PILE, 3.0)
    M.rampe((DEMI, 0, Z_BOUT), (BOUT_BOIS, 0, Z_TAB), 2 * Y_PILE, 3.0)
    M.collisions[-2]["rampe_cheval"] = M.collisions[-1]["rampe_cheval"] = True
    for s in (-1, 1):
        M.col((s * 28.0, 0, 4.0), (DEMI - PORTEE, 2 * Y_PILE, 8.0))
        M.col((s * 20.7, 0, 5.0), (1.6, 2 * Y_PILE, 10.0))
    th = math.atan2(Z_TAB - Z_BOUT, DEMI - BOUT_BOIS)
    for sg in (-1, 1):
        for sx in (-1, 1):
            xm = sx * (BOUT_BOIS + DEMI) / 2
            M.col((xm, sg * (Y_CHAUSSEE + Y_PILE) / 2, (Z_TAB + Z_BOUT) / 2 + H_PAR / 2 + 0.6), ((DEMI - BOUT_BOIS) / math.cos(th), 1.9, H_PAR + 1.3), 0.0, 0.0, sx * th)
        M.col((0, sg * 9.45, Z_TAB + 1.7), (2 * BOUT_BOIS, 0.9, 3.4))
    M.points.update({"depart_ouest": [-DEMI, 0.0, Z_BOUT], "depart_est": [DEMI, 0.0, Z_BOUT], "milieu": [0.0, 0.0, Z_TAB],
                     "eau_milieu": [0.0, 0.0, 3.0]})
    M.info["niveau_sol"] = Z_BOUT
    M.info["rampe_cheval"] = "deux rampes de pierre de 16 degrés (bouts -> bord du bois) ; tablier de bois plat de 42,8 studs, chaussée de 18 studs"
    M.info["chaussee"] = dict(largeur=18.0, portee_libre=42.0, tablier_bois=2 * BOUT_BOIS, longueur_totale=2 * DEMI)
    M.info["eau"] = "creuser le terrain entre x = -21 et 21 ; surface de l'eau vers z = 3 ; poutres à z = 10,6"
    M.info["orientation"] = "route le long de X ; tourner autour de Z pour suivre la route du Midi"
    M.info["bois"] = "poutres 1,7 x 2,6, croix de Saint-André, tablier de planches de 20,8 de long ; une planche neuve (WoodNew) et un poteau neuf"


def construire(lod):
    M = Modele("pont_midi", MATS)
    rng = M.rng
    piles(M, lod, rng)
    dallage_pierre(M, lod, rng)
    pos = couronnement(M, lod, rng)
    charpente(M, lod, rng)
    tablier(M, lod, rng)
    xs = garde_corps(M, lod, rng)
    bacs(M, lod, rng, xs)
    vegetation(M, lod, rng, pos)
    if lod == 0:
        collisions_points(M)
    return M
