"""pont_festival : pont de pierre à une arche basse sur la Route du Festival (Val d'Aube).

Route le long de X, façade vers -Y. Portée libre 42 studs, chaussée de 20 studs entre les parapets, culées de 15 studs.
Base z = 0 (fondations) ; le sol de la route doit tomber à z = 12 (`niveau_sol`) aux deux bouts ; l'eau passe vers z = 3 sous l'arche.
"""
from val_daube_route_socle import *  # noqa: F401,F403

DEMI = 36.0          # demi-longueur totale
PORTEE = 21.0        # demi-portée libre (42 studs)
R_ARC, ZC_ARC = 29.0, -12.0   # arc segmentaire : rayon 29, centre sous le tablier (flèche 9)
EP_ARC = 2.4         # épaisseur des claveaux
Y_PAROI = 11.5       # ligne de parement extérieur
Y_INT = 10.35        # ligne de parement intérieur : la chaussée garde 20 studs entre les saillies
Z_COURONNE, Z_BOUT = 20.0, 12.0
H_PARAPET = 3.0
PHI = math.asin(PORTEE / R_ARC)
A0, A1 = math.pi / 2 - PHI, math.pi / 2 + PHI

MATS = {
    "Stone": ((178, 168, 146), "Limestone", "pierre_taille"),
    "RockB": ((134, 128, 112), "Limestone", "pierre_lisse"),
    "Road": ((152, 142, 126), "Cobblestone", "pave"),
    "MossFeuille": ((82, 108, 52), "Grass", None),
    "Trim": ((62, 56, 54), "Metal", "metal_martele"),
    "Glow": ((232, 172, 92), "Neon", None),
}


def tablier(x):
    """Hauteur de la chaussée : plateau de 12 studs au sommet, puis rampes de 15 degrés (praticables à cheval)."""
    ax = abs(x)
    return Z_COURONNE if ax <= 6.0 else Z_COURONNE - (ax - 6.0) * (Z_COURONNE - Z_BOUT) / (DEMI - 6.0)


def dans_arc(x, z):
    r = math.hypot(x, z - ZC_ARC)
    if r >= R_ARC + EP_ARC + 0.1:
        return False
    return abs(x) < PORTEE or A0 - 0.02 <= math.atan2(z - ZC_ARC, x) <= A1 + 0.02


def tranches(M, piece, x0, x1, bas, haut, y0, y1, pas, coupes=()):
    n = max(1, round((x1 - x0) / pas))
    xs = sorted({x0 + (x1 - x0) * i / n for i in range(n + 1)} | {c for c in coupes if x0 < c < x1})
    for a, b in zip(xs, xs[1:]):
        M.met(piece, bande(a, b, bas(a), bas(b), haut(a), haut(b), y0, y1))


def noyau(M, lod, niche):
    pas = (1.5, 3.4, 9.0)[lod]
    haut = lambda x: tablier(x) - 0.28  # noqa: E731
    arc_bas = lambda x: ZC_ARC + math.sqrt((R_ARC + 1.2) ** 2 - x * x)  # noqa: E731
    tranches(M, "RockB", -DEMI, -PORTEE, lambda x: 0.0, haut, -Y_PAROI, Y_PAROI, 20)
    tranches(M, "RockB", PORTEE, DEMI, lambda x: 0.0, haut, -Y_PAROI, Y_PAROI, 20)
    tranches(M, "RockB", -PORTEE, PORTEE, arc_bas, haut, -Y_PAROI, Y_PAROI, pas, coupes=(-6, 6))
    for s, (ya, yb) in ((-1, (-Y_PAROI, -Y_INT + 0.05)), (1, (Y_INT - 0.05, Y_PAROI))):
        segs = [(-DEMI, -6), (-6, 6), (6, DEMI)]
        if s > 0:
            segs = [(-DEMI, -6), (-6, -niche), (niche, 6), (6, DEMI)]
        for a, b in segs:
            tranches(M, "RockB", a, b, lambda x: tablier(x) - 0.6, lambda x: tablier(x) + H_PARAPET, ya, yb, 40)


def arche(M, lod, rng):
    n = (24, 12, 8)[lod]
    tr = [(-Y_PAROI, -4.6), (-4.6, 4.2), (4.2, Y_PAROI)]
    for i, (ya, yb) in enumerate(tr):
        if lod == 2 and i == 1:
            continue
        voussoirs(M, ("Stone", "Stone", "RockB"), R_ARC, ZC_ARC, EP_ARC, A0, A1, ya, yb, n + (i % 2) - (i == 0) * 0, rng,
                  sail0=0.3 if i == 0 else 0.0, sail1=0.3 if i == 2 else 0.0, cle_sail=0.2)


def parements(M, lod, rng, niche):
    k = (1.0, 2.0, 4.0)[lod]
    sh = lambda x: tablier(x) - Z_COURONNE  # noqa: E731
    for sg in (-1, 1):
        a, b = ((-DEMI, sg * Y_PAROI), (DEMI, sg * Y_PAROI)) if sg < 0 else ((DEMI, sg * Y_PAROI), (-DEMI, sg * Y_PAROI))
        f = droit(a, b)
        xs = (lambda s: -DEMI + s) if sg < 0 else (lambda s: DEMI - s)
        shift = lambda s: sh(xs(s))  # noqa: E731
        garde = lambda s, z: not dans_arc(xs(s), z)  # noqa: E731
        top = Z_COURONNE + H_PARAPET
        assises = rangs(top, 0.0, rng, (1.5, 2.2), fixes=(1.5, 1.3))
        # assises de la partie haute (parapet), bandeau, puis tympan et culées
        haut_parapet = assises[:2]
        bas_assises = rangs(Z_COURONNE - 0.6, 0.0, rng, (1.5 * (1 if lod == 0 else 1.3), 2.2 * (1 if lod == 0 else 1.3)))
        appareil(M, f, 2 * DEMI, haut_parapet, lambda s, z: True, ("Stone", "Stone", "RockB"), rng, shift=shift, k=k)
        # bandeau saillant à hauteur du tablier
        appareil(M, f, 2 * DEMI, [(Z_COURONNE - 0.6, Z_COURONNE + 0.2)], lambda s, z: True, ("Stone",), rng, long_=(3.2, 5.4),
                 saillie=(0.5, 0.62), shift=shift, k=k, bi=0.16)
        appareil(M, f, 2 * DEMI, bas_assises, garde, ("Stone", "Stone", "RockB"), rng, shift=shift, zmin=1.6, k=k)
    # parement intérieur des parapets : au-dessus de la chaussée seulement
    for sg in (-1, 1):
        a, b = ((DEMI, sg * Y_INT), (-DEMI, sg * Y_INT)) if sg < 0 else ((-DEMI, sg * Y_INT), (DEMI, sg * Y_INT))
        f = droit(a, b)
        xs = (lambda s: DEMI - s) if sg < 0 else (lambda s: -DEMI + s)
        shift = lambda s: sh(xs(s))  # noqa: E731
        gar = (lambda s, z: abs(xs(s)) > niche + 0.1) if sg > 0 else (lambda s, z: True)
        ass = rangs(Z_COURONNE + H_PARAPET, Z_COURONNE - 0.3, rng, (1.5, 1.6), fixes=(1.5, 1.3))
        appareil(M, f, 2 * DEMI, ass, gar, ("Stone", "Stone", "RockB"), rng, shift=shift, k=k, saillie=(0.05, 0.3))
    # piles sous l'arche : face tournée vers le centre
    for sx in (-1, 1):
        a, b = ((sx * PORTEE, sx * 0 + Y_PAROI), (sx * PORTEE, -Y_PAROI))
        if sx < 0:
            a, b = (-PORTEE, -Y_PAROI), (-PORTEE, Y_PAROI)
        f = droit(a, b)
        appareil(M, f, 2 * Y_PAROI, rangs(8.0, 1.9, rng, (1.7, 2.3)), lambda s, z: True, ("Stone", "RockB", "RockB"), rng, k=k)


def couronnement(M, lod, rng, niche):
    k = (1.0, 2.0, 4.0)[lod]
    seg_m = [(-DEMI, -6.0), (-6.0, 6.0), (6.0, DEMI)]
    seg_p = [(-DEMI, -6.0), (-6.0, -niche), (niche, 6.0), (6.0, DEMI)]
    pos = []
    for sg, segs in ((-1, seg_m), (1, seg_p)):
        pos += [(sg * (Y_INT + Y_PAROI) / 2, p) for p in chaperon(M, "Stone", segs, sg * (Y_INT + Y_PAROI) / 2, tablier, H_PARAPET, rng,
                                                                    lg=(3.0 * k, 4.6 * k), larg=2.5, ch=0.26 if lod == 0 else 0.0)]
    return pos


def pilastres_bout(M, lod):
    for sx in (-1, 1):
        for sg in (-1, 1):
            x, y = sx * (DEMI - 1.5), sg * (Y_INT + Y_PAROI) / 2
            z = tablier(x) + H_PARAPET + 1.0 - 0.15
            M.met("Stone", boite((2.9, 2.9, 1.9), 0.2 if lod == 0 else 0).place((x, y, z + 0.95)))
            M.met("RockB", tour([(2.15, 0), (0.01, 1.5)], 4).place((x, y, z + 1.9), math.pi / 4))
            if lod == 0:
                M.met("Stone", tour([(0.02, 0), (0.33, 0.08), (0.4, 0.3), (0.3, 0.52), (0.01, 0.6)], 10).place((x, y, z + 3.35)))


def niche_lanterne(M, lod, rng, larg=2.6):
    """Pilastre sur la face intérieure du parapet nord : niche voûtée, petite lanterne allumée sur la tablette."""
    zb = Z_COURONNE
    y0, y1, yb = Y_INT - 1.05, Y_PAROI, 10.6
    h = zb + 4.5
    M.met("Stone", caisson(0.95, larg, y0, y1, zb - 0.6, h))
    M.met("Stone", caisson(-larg, -0.95, y0, y1, zb - 0.6, h))
    M.met("RockB", caisson(-0.95, 0.95, yb, y1, zb - 0.6, h))                                       # fond de la niche
    M.met("Stone", boite((2.3, 1.7, 1.45), 0.12).place((0, y0 + 0.47, zb + 0.28)))                    # tablette saillante
    M.met("Stone", caisson(-1.7, 1.7, y0 + 0.12, y1, zb + 3.7, h))                                    # tête au-dessus de l'arc
    voussoirs(M, ("RockB",), 0.95, zb + 2.45, 0.75, 0.0, math.pi, y0 - 0.3, yb, 9, rng, jit=0.02)
    ym = (y0 + y1) / 2
    M.met("RockB", hexa([(-larg - 0.35, y0 - 0.3, h), (larg + 0.35, y0 - 0.3, h), (larg + 0.35, y1 + 0.35, h), (-larg - 0.35, y1 + 0.35, h),
                        (-larg - 0.05, ym - 0.05, h + 1.5), (larg + 0.05, ym - 0.05, h + 1.5),
                        (larg + 0.05, ym + 0.05, h + 1.5), (-larg - 0.05, ym + 0.05, h + 1.5)]))      # toit à deux pans
    if lod == 0:
        lanterne(M, (0, y0 + 0.85, zb + 1.0 + 0.62), 0.58, "Trim", "Glow")
    M.points["niche_lanterne"] = [0.0, y0 + 0.85, zb + 1.0 + 0.62]


def ferrures(M, rng):
    """Ancres en croix de fer, sur les deux faces."""
    for sg in (-1, 1):
        for x, z in ((-29.5, 10.0), (29.5, 10.0), (-18.0, 14.9), (18.0, 14.9)):
            c = (x, sg * (Y_PAROI + 0.43), z)
            for a in (math.pi / 4, -math.pi / 4):
                M.met("Trim", boite((2.4, 0.26, 0.34), 0.05).place(c, 0.0, 0.0, a))
            M.met("Trim", tour([(0.5, 0), (0.45, 0.14), (0.01, 0.2)], 8).place(c, 0.0, -sg * math.pi / 2))


def rosaces(M):
    mod = lambda t, z: 1 + 0.1 * np.cos(8 * t)  # noqa: E731
    prof = [(0.01, 0), (1.0, 0), (1.05, 0.08), (0.95, 0.16), (0.6, 0.2), (0.5, 0.3), (0.2, 0.34), (0.01, 0.4)]
    zc = ZC_ARC + R_ARC + EP_ARC * 0.5
    for sg in (-1, 1):
        M.met("RockB", tour(prof, 24, mod).place((0, sg * (Y_PAROI + 0.65), zc), 0.0, -sg * math.pi / 2))


def vegetation(M, lod, rng, pos_chap):
    if lod == 2:
        return
    # mousse sur les dalles, plus dense du côté de l'eau
    for y, (x, z) in pos_chap:
        if rng.random() < (0.5 if lod == 0 else 0.15):
            r = rng.uniform(0.5, 1.0)
            for _ in range(rng.choice((1, 2))):
                M.met("MossFeuille", roche(rng, r, 0.34, 1, 0.55, 3).place((x + rng.uniform(-1.3, 1.3), y + rng.uniform(-0.7, 0.7), z + 0.5), rng.uniform(0, 6)))
    if lod:
        return
    pierres = Maille(np.zeros((0, 3)), []).plus(*M.g["Stone"], *M.g["RockB"])
    bvh = pierres.bvh()
    for sg, xs in ((-1, (-29, -23.5, -6.5, 15, 31)), (1, (-27, 9, 28))):
        for x in xs:
            lierre(M, "MossFeuille", bvh, (x, sg * (Y_PAROI + 0.3), tablier(x) - 9.0 if abs(x) > 20 else tablier(x) - 1.4), 9.0 if abs(x) > 20 else 3.8,
                   rng, n=16, larg=3.6, t=(0.7, 1.3))
    # touffes d'herbe au pied des parapets, côté chaussée
    for sg in (-1, 1):
        for _ in range(16):
            x = rng.uniform(-DEMI + 1.5, DEMI - 1.5)
            if sg > 0 and abs(x) < 3.2:
                continue
            touffe(M, "MossFeuille", (x, sg * (Y_INT - 0.05), tablier(x) - 0.25), rng, n=5, h=(0.5, 1.4), w=0.14, r=0.35)
    # coussins de mousse sur le bandeau
    for sg in (-1, 1):
        for _ in range(14):
            x = rng.choice((-1, 1)) * rng.uniform(4, 34)
            M.met("MossFeuille", roche(rng, rng.uniform(0.4, 0.7), 0.5, 0, 0.3, 2).place((x, sg * (Y_PAROI + 0.3), tablier(x) + 0.35)))


def collisions_points(M, niche):
    larg = 2 * Y_PAROI
    M.col((0, 0, Z_COURONNE - 1.5), (12.0, larg, 3.0))
    M.rampe((-DEMI, 0, Z_BOUT), (-6, 0, Z_COURONNE), larg, 3.0)
    M.rampe((DEMI, 0, Z_BOUT), (6, 0, Z_COURONNE), larg, 3.0)
    M.collisions[-2]["rampe_cheval"] = M.collisions[-1]["rampe_cheval"] = True
    for s in (-1, 1):
        M.col((s * 28.5, 0, 4.5), (DEMI - PORTEE, larg, 9.0))       # culée pleine sous la rampe
    th = math.atan2(Z_COURONNE - Z_BOUT, DEMI - 6.0)
    ly = (Y_INT + Y_PAROI) / 2
    for sg in (-1, 1):
        yy = sg * ly
        M.col((0, yy, Z_COURONNE + 1.95), (12.0, 1.9, 3.9)) if sg < 0 else None
        if sg > 0:
            for a, b in ((-6.0, -niche), (niche, 6.0)):
                M.col(((a + b) / 2, yy, Z_COURONNE + 1.95), (b - a, 1.9, 3.9))
            M.col((0, yy - 0.3, Z_COURONNE + 2.1), (2 * niche, 2.3, 4.7))
        for sx in (-1, 1):
            xm = sx * (6 + DEMI) / 2
            M.col((xm, yy, (Z_COURONNE + Z_BOUT) / 2 + 1.95), ((DEMI - 6) / math.cos(th), 1.9, 3.9), 0.0, 0.0, sx * th)
    M.points.update({
        "depart_ouest": [-DEMI, 0.0, Z_BOUT], "depart_est": [DEMI, 0.0, Z_BOUT], "sommet": [0.0, 0.0, Z_COURONNE],
        "eau_milieu": [0.0, 0.0, 3.0], "bord_ouest": [-PORTEE, -Y_PAROI, 8.0], "bord_est": [PORTEE, -Y_PAROI, 8.0]})
    M.info["niveau_sol"] = Z_BOUT
    M.info["rampe_cheval"] = "deux rampes de 15 degrés (-X -> sommet, +X -> sommet), chaussée de 20 studs entre parapets, sommet plat de 12 studs"
    M.info["chaussee"] = dict(largeur=20.0, portee_libre=42.0, culee=DEMI - PORTEE, longueur_totale=2 * DEMI)
    M.info["eau"] = "lit de la rivière à z = 0 à 3 sous l'arche : creuser le terrain entre x = -21 et 21 ; surface de l'eau vers z = 3"
    M.info["lumieres"] = [dict(point="niche_lanterne", couleur=[255, 196, 120], portee=42, intensite=1.2, note="une seule, ombres coupées")]
    M.info["orientation"] = "route le long de X ; tourner autour de Z pour suivre la Route du Festival"


def construire(lod):
    M = Modele("pont_festival", MATS)
    rng = M.rng
    niche = 2.6
    noyau(M, lod, niche)
    arche(M, lod, rng)
    if lod < 2:
        parements(M, lod, rng, niche)
    pos = couronnement(M, lod, rng, niche)
    pilastres_bout(M, lod)
    if lod < 2:
        niche_lanterne(M, lod, rng, niche)
    # chaussée
    if lod == 0 or lod == 1:
        pave(M, "Road", [(-DEMI, -6.0), (-6.0, 6.0), (6.0, DEMI)], -(Y_INT - 0.05) - 0.0, (Y_INT - 0.05), tablier, rng,
             k=1.0 if lod == 0 else 2.2, ornieres=[(-5.8, -3.7, 0.12), (3.7, 5.8, 0.12)] if lod == 0 else None)
    else:
        for a, b in ((-DEMI, -6.0), (-6.0, 6.0), (6.0, DEMI)):
            M.met("Road", bande(a, b, tablier(a) - 0.6, tablier(b) - 0.6, tablier(a), tablier(b), -Y_INT, Y_INT))
    if lod == 0:
        ferrures(M, rng)
        rosaces(M)
    vegetation(M, lod, rng, [(y, p) for y, p in pos])
    if lod == 0:
        collisions_points(M, niche)
    return M
