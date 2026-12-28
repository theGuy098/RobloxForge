"""Archives Ensablées : assemblage des salles (murs, portes, plafonds, piliers, escaliers) et du Grand Puits."""
import archives_structure  # noqa: F401
from archives_base import *  # noqa: F401,F403
from archives_base import P, TAU, bat, math, plan, random, zlib, actif
from archives_puits import RP, HA

M = 80
NOEUDS = {1: [None], 2: [0, 2], 3: [0, None, 3], 4: [1, 1, 3, 3], 5: [1, 1, None, 4, 4], 6: [1, 1, 3, 3, 5, 5], 7: [0, 2, 2, None, 5, 5, 7], 9: [1, 1, 3, 3, None, 6, 6, 8, 8]}
DV = {60: 26, 92: 36, 118: 44}

# salle : réglages de la coque. murs = styles du bas ; haut ; sol ; plafond ("eventail", "caissons", ("coupole", R, h)) ; piliers ; jour = cases percées
R = {
    "porte_midi": dict(murs=["dunes", "faience"], haut="arcs", sol="faience", plafond="eventail", jour=[]),
    "vestibule": dict(murs=["noms", "noms", "noms:1"], haut="arcs", sol="dalle", plafond=("coupole", 160, 110)),
    "loge": dict(murs=["tablettes", "peint", "brut"], haut="arcs", sol="planche", plafond="caissons"),
    "gourdes": dict(murs=["faience:1", "peint", "faience"], haut="arcs", sol="faience", plafond="caissons", jour=[(3, -8)]),
    "premier_grain": dict(murs=["faience", "dunes"], haut="arcs", sol="faience", plafond="eventail", jour=[(0, -5)]),
    "copistes": dict(murs=["rouleaux", "tablettes", "claustra", "rouleaux:1"], haut="rouleaux", sol="planche", plafond="eventail", jour=[(0, -5), (0, -6)]),
    "eau_comptee": dict(murs=["faience:1", "peint", "faience", "claustra"], haut="arcs", sol="dalle", plafond="eventail", jour=[(0, -10)]),
    "promesses": dict(murs=["noeuds"], haut="arcs", sol="dalle", plafond="eventail", jour=[(0, -10)]),
    "nef_penchee": dict(murs=["rouleaux", "brut", "tablettes", "brut:1"], haut="rouleaux", sol="brique", plafond=("coupole", 160, 50, 60), jour=[]),
    "serment": dict(murs=["noms:1", "noms"], haut="arcs", sol="faience", plafond="eventail", jour=[(0, 5)]),
    "grand_livre": dict(murs=["rouleaux", "faience", "rouleaux:1"], haut="arcs", sol="faience", plafond=("coupole", 100, 58, 60)),
    "vannes": dict(murs=["citerne", "faience:1"], haut="citerne", sol="brique", plafond="eventail", jour=[(3, 14)]),
    "monte_charge": dict(murs=["brut", "claustra"], haut="arcs", sol="brique", plafond="caissons", jour=[(-3, 14)]),
    "porche_a": dict(murs=["dunes", "claustra"], haut="arcs", sol="brique", plafond="eventail"),
    "caravanserail": dict(murs=["faience", "claustra", "dunes", "brut", "peint"], haut="arcs", sol="brique", plafond="eventail", jour=[(-8, 0), (-8, -1), (-8, 1)]),
    "magasins": dict(murs=["brut", "tablettes", "brut:1"], haut="arcs", sol="brique", plafond="eventail"),
    "nid": dict(murs=["brut", "brut:1", "dunes"], haut="arcs", sol="sable", plafond=("coupole", 160, 110)),
    "porche_b": dict(murs=["tablettes", "faience:1"], haut="arcs", sol="brique", plafond="eventail"),
    "tablettes": dict(murs=["tablettes", "tablettes:1", "claustra", "dunes:1"], haut="arcs", sol="brique", plafond="eventail", jour=[(8, -2), (8, 0), (8, 2)]),
    "fours": dict(murs=["brut", "tablettes", "brut:1"], haut="roche", sol="brique", plafond="eventail"),
    "fosse": dict(murs=["niche", "brut", "faience:1"], haut="arcs", sol="sable", plafond=("coupole", 160, 110)),
    "porche_c": dict(murs=["rouleaux", "rouleaux:1"], haut="rouleaux", sol="planche", plafond="eventail"),
    "rouleaux": dict(murs=["rouleaux", "rouleaux:1", "rouleaux:2", "claustra"], haut="rouleaux", sol="planche", plafond="eventail", jour=[(-8, 0), (-10, 0), (-6, 0)], piliers=False),
    "echelles": dict(murs=["rouleaux", "tablettes", "rouleaux:1"], haut="rouleaux", sol="planche", plafond="caissons", jour=[(-9, -4)]),
    "scribes": dict(murs=["noms", "niche", "noms:1"], haut="arcs", sol="dalle", plafond="eventail", jour=[(-14, 0), (-13, 0)]),
    "porche_d": dict(murs=["claustra", "faience"], haut="claustra", sol="dalle", plafond="eventail"),
    "verrerie": dict(murs=["claustra", "brut", "faience:1", "brut:1"], haut="roche", sol="brique", plafond="eventail"),
    "geants": dict(murs=["faience", "claustra", "faience:1"], haut="claustra", sol="dalle", plafond="caissons"),
    "silence": dict(murs=["peint", "peint:1", "claustra"], haut="arcs", sol="sable", plafond="eventail", jour=[(13, 0), (14, 0)], piliers=False),
    "porche_e": dict(murs=["citerne", "citerne:1"], haut="citerne", sol="brique", plafond="eventail", style="c"),
    "citerne": dict(murs=["citerne", "citerne:1"], haut="citerne", sol="boue", plafond="eventail", style="c", jour=[]),
    "quai": dict(murs=["citerne:1", "citerne", "dunes"], haut="citerne", sol="boue", plafond="caissons", style="c", jour=[(-8, -5)]),
    "siphon": dict(murs=["citerne", "carriere"], haut="roche", sol="sable", plafond="eventail", style="c", piliers=False, jour=[(-14, 0)]),
    "porche_f": dict(murs=["peint", "faience"], haut="claustra", sol="faience", plafond="eventail"),
    "jardin_verre": dict(murs=["claustra", "peint", "faience:1", "claustra", "dunes"], haut="claustra", sol="dalle", plafond="eventail", jour=[(8, 0), (9, 0)], piliers=[(1, 1), (1, 6), (5, 1), (5, 6)]),
    "serre": dict(murs=["tablettes", "claustra", "tablettes:1"], haut="claustra", sol="brique", plafond="caissons", jour=[(8, -5), (9, -5)]),
    "oracle": dict(murs=["faience", "peint:1", "faience:1", "claustra"], haut="arcs", sol="faience", plafond="eventail", jour=[(13, 0), (14, 0)], piliers=[]),
    "porche_g": dict(murs=["carriere", "carriere:1"], haut="roche", sol="roche", plafond="eventail", style="c"),
    "carriere": dict(murs=["carriere", "carriere:1"], haut="roche", sol="roche", plafond="eventail", style="c", jour=[(-8, 1), (-9, -2)], piliers=[(1, 2), (5, 5)]),
    "visages": dict(murs=["carriere", "brut", "carriere:1"], haut="roche", sol="roche", plafond="caissons", style="c", jour=[(-9, 5)]),
    "couche": dict(murs=["carriere", "carriere:1"], haut="roche", sol="sable", plafond="eventail", style="c", piliers=False, jour=[(-14, 1), (-13, -1)]),
    "porche_h": dict(murs=["miroirs", "noms"], haut="arcs", sol="faience", plafond="eventail"),
    "enigmes": dict(murs=["miroirs", "peint", "miroirs", "noms", "faience"], haut="arcs", sol="dalle", plafond="eventail", piliers=[(1, 0), (5, 0), (1, 7), (5, 7)]),
    "voix": dict(murs=["miroirs", "claustra"], haut="arcs", sol="dalle", plafond="caissons", jour=[(8, -5)]),
    "sphinge": dict(murs=["faience", "miroirs", "niche"], haut="arcs", sol="faience", plafond="eventail", jour=[(13, 0), (14, 0)], piliers=False),
    "seuil": dict(murs=["noms:1", "niche"], haut="arcs", sol="dalle", plafond="eventail", jour=[(0, 5)]),
    "pupitres": dict(murs=["rouleaux", "brut", "tablettes", "brut:1"], haut="rouleaux", sol="planche", plafond="eventail", jour=[(0, 8)]),
    "neuf_sabliers": dict(murs=["faience", "noms", "faience:1"], haut="arcs", sol="dalle", plafond=("coupole", 160, 50, 46)),
    "contrepoids": dict(murs=["brut", "claustra", "dunes:1", "tablettes"], haut="arcs", sol="brique", plafond="eventail", jour=[(5, 12)], piliers=[]),
    "mure": dict(murs=["brut", "brut:1"], haut="roche", sol="brique", plafond="caissons"),
    "dettes": dict(murs=["noms", "tablettes", "noms:1"], haut="rouleaux", sol="planche", plafond="caissons"),
    "effondree": dict(murs=["brut", "rouleaux", "brut:1"], haut="rouleaux", sol="sable", plafond="eventail", jour=[(6, 11)]),
    "clos": dict(murs=["dunes", "claustra", "dunes:1"], haut="claustra", sol="sable", plafond="caissons", jour=[(12, 10)]),
    "lampes": dict(murs=["niche", "faience"], haut="arcs", sol="dalle", plafond=("coupole", 100, 58, 60)),
    "verrous": dict(murs=["noms", "brut", "faience:1"], haut="arcs", sol="brique", plafond="eventail"),
    "cuivre": dict(murs=["miroirs", "rouleaux:1", "tablettes"], haut="arcs", sol="faience", plafond="caissons", jour=[(5, 11)]),
    "tribune": dict(murs=["noms", "claustra"], haut="arcs", sol="dalle", plafond="eventail"),
    "ombres": dict(murs=["peint", "dunes", "peint:1"], haut="arcs", sol="dalle", plafond="caissons", jour=[(0, 5)]),
    "lune": dict(murs=["peint:1", "peint"], haut="arcs", sol="faience", plafond="caissons", jour=[(3, 5)]),
    "contrebandier": dict(murs=["brut", "brut:1"], haut="roche", sol="brique", plafond="caissons"),
    "cellule": dict(murs=["noms", "brut"], haut="arcs", sol="brique", plafond="caissons"),
    "page": dict(murs=["dunes", "faience"], haut="arcs", sol="dalle", plafond="caissons", jour=[(-4, -7)]),
    "compteurs": dict(murs=["niche", "noms:1"], haut="arcs", sol="dalle", plafond="eventail"),
}


def portes_de(s):
    """{(cote, case): (z, genre)} ; cote N, S, E, O."""
    r = {}
    for p in plan.PORTES:
        if s in p[:2]:
            x, y, rot = plan.porte_xy(p)
            if s == p[1]:
                rot = (rot + 180) % 360
            r[({0: "E", 90: "N", 180: "O", 270: "S"}[rot], p[2])] = (plan.Z[p[3]], p[4])
    if s == "porte_midi":
        r[("S", 0)] = (0, "p40")
    return r


def cotes(s):
    """Pour chaque côté : (nom, rotation de la pièce, [(case, x, y)])."""
    c0, r0, c1, r1 = plan.SALLES[s][2]
    x0, y0, x1, y1 = plan.rect(s)
    return [("N", 0, [(c, c * M, y1) for c in range(c0, c1 + 1)]), ("S", 180, [(c, c * M, y0) for c in range(c0, c1 + 1)]),
            ("E", -90, [(q, x1, q * M) for q in range(r0, r1 + 1)]), ("O", 90, [(q, x0, q * M) for q in range(r0, r1 + 1)])]


def boite_mur(x, y, cote, larg, z0, z1):
    if cote in "NS":
        s = -1 if cote == "N" else 1
        bat.col((x, y + s * 3, (z0 + z1) / 2), (larg, 6, z1 - z0))
    else:
        s = -1 if cote == "E" else 1
        bat.col((x + s * 3, y, (z0 + z1) / 2), (6, larg, z1 - z0))


LARG = {"p24": (24, 30), "p40": (40, 38), "voie": (20, 28), "secret": (12, 17), "baie": (0, 0)}


def murs(s, z, H, styles, style_haut, sty="g", sans=()):
    """Parements, portes, pilastres et collisions d'une salle."""
    rng = random.Random(zlib.crc32(s.encode()))
    pp = portes_de(s)
    n = rng.randrange(len(styles))
    for cote, rot, cases in cotes(s):
        if cote in sans:
            continue
        vides, deb = [], None
        for c, x, y in cases:
            pz = pp.get((cote, c))
            if pz and pz[1] == "baie":
                continue
            if pz and abs(pz[0] - z) < 1:
                P("porte", pz[1], "GresSombre" if sty == "c" else "Gres", x=x, y=y, z=z, rot=rot)
                w, h = LARG[pz[1]]
                boite_mur(x, y, cote, w + 4, z + h - 1, z + H)
                vides.append(((x if cote in "NS" else y), w))
            else:
                st, _, v = styles[n % len(styles)].partition(":")
                P("mur_" + st, int(v or 0), x=x, y=y, z=z, rot=rot)
                n += 1
                if st == "niche":
                    a = math.radians(rot)
                    P("compteur", ("tablette", "bas")[n % 2], x=x + 7 * math.sin(a), y=y - 7 * math.cos(a), z=z + 4.3, rot=rot, e=1.3)
            P("haut", style_haut, H - 46, x=x, y=y, z=z + 46, rot=rot)
        a, b = plan.rect(s)[0 if cote in "NS" else 1], plan.rect(s)[2 if cote in "NS" else 3]
        fixe = cases[0][2] if cote in "NS" else cases[0][1]
        g = a
        for m, w in sorted(vides) + [(b, 0)]:
            if m - w / 2 > g + 1:
                mil, l = (g + m - w / 2) / 2, m - w / 2 - g
                boite_mur(*((mil, fixe) if cote in "NS" else (fixe, mil)), cote, l, z - 4, z + H)
            g = m + w / 2
        for (c, x, y), (c2, x2, y2) in zip(cases, cases[1:]):
            if "baie" in [pp.get((cote, q), (0, ""))[1] for q in (c, c2)]:
                continue
            P("pilastre", H, "g", x=(x + x2) / 2, y=(y + y2) / 2, z=z, rot=rot)


def plafond(s, z, H, genre, piliers=True, jour=(), sty="g"):
    c0, r0, c1, r1 = plan.SALLES[s][2]
    nc, nr = c1 - c0 + 1, r1 - r0 + 1
    if isinstance(genre, tuple):
        R_, h = genre[1:3]
        zb = genre[3] if len(genre) > 3 else H
        cx, cy = plan.centre(s)
        P("plafond_rond", nc * M, nr * M, R_, x=cx, y=cy, z=z + zb)
        for i in range(16):
            P("coupole", R_, h, x=cx, y=cy, z=z + zb, rot=22.5 * i)
        if len(genre) > 3:
            pass
        P("lanterneau_oculus", R_, h, x=cx, y=cy, z=z + zb)
        haut = min(z + zb + h, 2)          # la coupole monte au-dessus de la salle : vider le terrain jusqu'au sol
        if haut > z + zb:
            bat.creuser((cx, cy, (z + zb + haut) / 2), (2 * R_, 2 * R_, haut - z - zb))
        return
    nx, ny = NOEUDS[nc], NOEUDS[nr]
    for i in range(nc):
        for j in range(nr):
            x, y = (c0 + i) * M, (r0 + j) * M
            if (c0 + i, r0 + j) in jour:
                P("lanterneau", 17 if plan.SALLES[s][1] == 1 else 3.4, x=x, y=y, z=z + H)
                continue
            a, b = nx[i], ny[j]
            if genre == "caissons" or a is None or b is None:
                P("caissons", sty, x=x, y=y, z=z + H)
                continue
            gx, gy = a == i, b == j           # le pilier est au coin bas-gauche de la case
            rot = {(True, True): 0, (False, True): 90, (False, False): 180, (True, False): 270}[(gx, gy)]
            P("eventail", DV.get(H, 26), sty, x=x, y=y, z=z + H, rot=rot)
    if genre == "eventail" and piliers is not False:
        vus = set()
        for i in range(nc):
            for j in range(nr):
                a, b = nx[i], ny[j]
                if a in (None, 0, nc) or b in (None, 0, nr) or (a, b) in vus:
                    continue
                vus.add((a, b))
                if piliers is not True and (a, b) not in piliers:
                    P("cul_de_lampe", DV.get(H, 26), sty, x=(c0 + a) * M - 40, y=(r0 + b) * M - 40, z=z + H)
                    continue
                P("colonne", H, sty, x=(c0 + a) * M - 40, y=(r0 + b) * M - 40, z=z)
    elif genre == "eventail":
        for a in {q for q in nx if q not in (None, 0, nc)}:
            for b in {q for q in ny if q not in (None, 0, nr)}:
                P("cul_de_lampe", DV.get(H, 26), sty, x=(c0 + a) * M - 40, y=(r0 + b) * M - 40, z=z + H)


@piece("structure")
def cul_de_lampe(k, Dv=26, sty="g"):
    """Trompe suspendue : le pilier s'arrête en l'air sur une lanterne de cuivre."""
    m = "GresLisse" if sty == "g" else "GresSombre"
    tour(k, m, [(.4, -Dv - 9), (2.4, -Dv - 7), (3.4, -Dv - 3), (6.5, -Dv + 2), (9.5, -Dv + 6)], 28, None, D.cannelures(14, .05))
    tour(k, "Cuivre", [(.2, -Dv - 21), (1.4, -Dv - 20), (3.4, -Dv - 18.6), (3.8, -Dv - 17.8), (1.2, -Dv - 17.4)], 16)
    tour(k, "Ambre", [(2.6, -Dv - 17.6), (3, -Dv - 15.6), (.8, -Dv - 13.4), (.8, -Dv - 13), (3, -Dv - 10.8), (2.6, -Dv - 9.4)], 14)
    tour(k, "Cuivre", [(1.2, -Dv - 9.6), (3.8, -Dv - 9.2), (3.4, -Dv - 8.2), (1.2, -Dv - 7)], 16)
    for i in range(6):
        a = TAU * i / 6
        tube(k, "Cuivre", (3.5 * math.cos(a), 3.5 * math.sin(a), -Dv - 18), (3.5 * math.cos(a), 3.5 * math.sin(a), -Dv - 9), .2, None, 5)
    lampe(k, 0, 0, -Dv - 22, 56, 1.3)


@piece("structure")
def lanterneau_oculus(k, R_=160, h=110):
    """Lucarne au sommet d'une coupole : disque de jour, couronne de cuivre."""
    t = math.pi / 2 * (1 - .16 * .64)
    r, z = R_ * math.cos(t) ** .92, h * math.sin(t) ** 1.02
    disque(k, "Jour", (0, 0, z + 5), r + .6, 28, (0, 0, -1))
    nappe(k, "GresLisse", lambda u, v: ((r + .5) * math.cos(TAU * u), (r + .5) * math.sin(TAU * u), z - .5 + 5.6 * v), 28, 1, lambda p: Vector((-p.x, -p.y, 0)), None, True)
    for a in range(3):
        q = math.pi * a / 3
        tube(k, "Cuivre", (r * math.cos(q), r * math.sin(q), z + 2), (-r * math.cos(q), -r * math.sin(q), z + 2), R_ * .006, None, 6)
    lampe(k, 0, 0, z - 14, 60, 3.0, (255, 236, 200))
    lampe(k, 0, 0, z * .4, 60, 2.2, (255, 226, 180))


def creux(s, z, H):
    x0, y0, x1, y1 = plan.rect(s)
    bat.creuser(((x0 + x1) / 2, (y0 + y1) / 2, z + H / 2 - 2), (x1 - x0 + 2, y1 - y0 + 2, H + 4))     # déborde de 1 : pas de lame de terrain entre deux salles


def coque(s):
    d = R[s]
    z, H = plan.sol(s), plan.haut(s)
    sty = d.get("style", "g")
    genre = d["plafond"]
    x0, y0, x1, y1 = plan.rect(s)
    c0, r0, c1, r1 = plan.SALLES[s][2]
    Hm = genre[3] if isinstance(genre, tuple) and len(genre) > 3 else H
    if Hm == 46:        # coupole posée sur le mur bas
        murs_bas_seuls(s, z, d)
    else:
        murs(s, z, Hm, d["murs"], d["haut"], sty)
    plafond(s, z, H, genre, d.get("piliers", True), d.get("jour", ()), sty)
    for c in range(c0, c1 + 1):
        for q in range(r0, r1 + 1):
            P("sol", d["sol"], 0, x=c * M, y=q * M, z=z, rot=90 * ((c * 3 + q * 5) % 4) if d["sol"] in ("sable", "boue", "roche") else 0)
    if plan.SALLES[s][3] == "histoire" and c0 <= 0 <= c1 and s != "dernier_rayon":
        for q in range(r0, r1 + 1):
            P("voie", 80, x=0, y=q * M, z=z)
    bat.col(((x0 + x1) / 2, (y0 + y1) / 2, z - 2), (x1 - x0, y1 - y0, 4))
    if plan.SALLES[s][1] > 0:
        creux(s, z, H)


def murs_bas_seuls(s, z, d):
    rng = random.Random(zlib.crc32(s.encode()))
    memo = {}
    murs(s, z, 60, d["murs"], d["haut"], d.get("style", "g"))   # le mur haut de 14 passe derrière la voussure


def escalier(s):
    """Salle-escalier : murs sur toute la hauteur, volées au centre, talus de sable et lampes sur les côtés."""
    sens, nh, nb = plan.ESCALIERS[s]
    zh, zb = plan.Z[nh], plan.Z[nb]
    H = zh - zb + (plan.H_NIV[nh] if nh else 60)
    x0, y0, x1, y1 = plan.rect(s)
    cx = (x0 + x1) / 2
    c0, r0, c1, r1 = plan.SALLES[s][2]
    pp = portes_de(s)
    creux(s, zb, H if nh else H - 60)
    nseg = round((zh - zb) / 26)
    L = y1 - y0
    run = nseg * 48.1
    pal = (L - run) / 2
    dy = 1 if sens == "N" else -1
    yh = y0 if sens == "N" else y1             # côté haut
    # murs : le bas suit la hauteur totale, portes à leur étage
    rng = random.Random(zlib.crc32(s.encode()))
    etages = []
    z = zb
    while z < zh + (plan.H_NIV[nh] if nh else 60) - 1:
        reste = zh + (plan.H_NIV[nh] if nh else 60) - z
        h = 46 if reste >= 60 and (z == zb or abs(z - zh) < 1) else None
        if h:
            etages.append(("bas", z, 46))
            z += 46
            continue
        cible = zh - z if z < zh else reste
        etages.append(("haut", z, cible) if cible <= 72 else ("haut", z, 46))
        z += min(cible, 72) if cible <= 72 else 46
    for cote, rot, cases in cotes(s):
        for c, x, y in cases:
            pz = pp.get((cote, c))
            for genre, z, h in etages:
                if genre == "bas":
                    if pz and abs(pz[0] - z) < 1:
                        P("porte", pz[1], "Gres", x=x, y=y, z=z, rot=rot)
                    else:
                        P("mur_" + rng.choice(("brut", "dunes", "faience", "citerne" if s == "reflux" else "noms")), rng.randrange(2) if s != "x" else 0, x=x, y=y, z=z, rot=rot)
                else:
                    P("haut", "citerne" if s == "reflux" else "arcs", h, x=x, y=y, z=z, rot=rot)
        fixe = cases[0][2] if cote in "NS" else cases[0][1]
        a, b = (x0, x1) if cote in "NS" else (y0, y1)
        trous = [((x if cote in "NS" else y), pp[(cote, c)]) for c, x, y in cases if (cote, c) in pp]
        g = a
        for m, (zp, gen) in sorted(trous):
            w, h = LARG[gen]
            mil = (g + m - w / 2) / 2
            boite_mur(*((mil, fixe) if cote in "NS" else (fixe, mil)), cote, m - w / 2 - g, zb - 4, zb + H)
            boite_mur(*((m, fixe) if cote in "NS" else (fixe, m)), cote, w, zp + h - 1, zb + H)
            if zp > zb + 1:
                boite_mur(*((m, fixe) if cote in "NS" else (fixe, m)), cote, w, zb - 4, zp)
            g = m + w / 2
        mil = (g + b) / 2
        boite_mur(*((mil, fixe) if cote in "NS" else (fixe, mil)), cote, b - g, zb - 4, zb + H)
        for (c, x, y), (c2, x2, y2) in zip(cases, cases[1:]):
            P("pilastre", 78 if H < 200 else 108, "g", x=(x + x2) / 2, y=(y + y2) / 2, z=zb, rot=rot)
            if H < 200:
                P("pilastre", 60, "g", x=(x + x2) / 2, y=(y + y2) / 2, z=zb + 78, rot=rot)
            if H >= 200:
                P("pilastre", 108, "g", x=(x + x2) / 2, y=(y + y2) / 2, z=zb + 108, rot=rot)
    # paliers, volées
    W = x1 - x0
    yb = y1 if sens == "N" else y0
    for (ya, yb_, z) in ((yh, yh + dy * pal, zh), (yb - dy * pal, yb, zb)):
        P("palier", W, round(abs(yb_ - ya)), x=cx, y=(ya + yb_) / 2, z=z)
        bat.col((cx, (ya + yb_) / 2, z - 2), (W, abs(yb_ - ya), 4))
    for q in range(nseg):
        for t in (-40.0, 40.0):
            pass
        P("volee", 116, 26, 1.85, 1, x=cx, y=yh + dy * (pal + q * 48.1), z=zh - 26 * q, rot=0 if sens == "N" else 180)
        for sx in (-1, 1):
            P("talus", round((W - 122) / 2), x=cx + sx * (61 + (W - 122) / 4), y=yh + dy * (pal + (q + .5) * 48.1), z=zh - 26 * q - 13, rot=0 if sens == "N" else 180)
    if pal > 10:
        for sx in (-1, 1):          # garde-corps du palier haut, de part et d'autre de la volée
            l = (W - 122) / 2
            P("garde_corps", round(l), x=cx + sx * (61 + l / 2), y=yh + dy * (pal - 1), z=zh)
    for c in range(c0, c1 + 1):
        for q in range(r0, r1 + 1):
            jr = c == (c0 + c1) // 2 and q in ((r0 + r1) // 2, r0 + 1)
            P("lanterneau" if jr else "caissons", *((17 if nh < 2 else 3.4,) if jr else ("g",)), x=c * M, y=q * M, z=zb + H)
    nom = plan.SALLES[s][0]
    bat.point(nom + " (haut)", cx, yh + dy * pal / 2, zh)
    bat.point(nom + " (bas)", cx, yb - dy * pal / 2, zb)


@piece("structure")
def palier(k, W=240, L=48):
    face(k, "Dalle", [(-W / 2, -L / 2, 0), (W / 2, -L / 2, 0), (W / 2, L / 2, 0), (-W / 2, L / 2, 0)], (0, 0, 1))
    for s in (-1, 1):
        face(k, "Faience", [(-W / 2 + 6, s * (L / 2 - 4) - 1.5, .06), (W / 2 - 6, s * (L / 2 - 4) - 1.5, .06), (W / 2 - 6, s * (L / 2 - 4) + 1.5, .06), (-W / 2 + 6, s * (L / 2 - 4) + 1.5, .06)], (0, 0, 1))
        face(k, "GresLisse", [(-W / 2, s * L / 2, 0), (W / 2, s * L / 2, 0), (W / 2, s * L / 2, -30), (-W / 2, s * L / 2, -30)], (0, s, 0))


@piece("sable")
def talus(k, W=60):
    """Pente de sable le long d'une volée (centre, monte vers -Y de 26 studs sur 48)."""
    nappe(k, "Sable", lambda u, v: (-W / 2 + W * u, -24.1 + 48.2 * v, 13 - 26 * v + 5 * math.sin(math.pi * u) * (.7 + .3 * math.cos(TAU * v)) + 1.2), 10, 8, (0, 0, 1))
    k.col_rampe((0, 24.1, -13), (0, -24.1, 13), W, 3)


# --- Grand Puits ------------------------------------------------------------
SENS = {"E": 0, "N": 6, "O": 12, "S": 18}


def puits():
    niv = [1, 2, 3, 4]
    rng = random.Random(77)
    ouvertures = {n: {} for n in niv}
    for p in plan.PORTES:
        if "puits" in p[:2]:
            rot = plan.porte_xy(p)[2] if p[0] == "puits" else (plan.porte_xy(p)[2] + 180) % 360
            ouvertures[p[3]][rot // 15] = p[4]
    styles = ["rouleaux", "tablettes", "rouleaux:1", "claustra", "rouleaux:2", "niche", "tablettes:1"]
    e = .89
    top = {1: 0, 2: plan.Z[1], 3: plan.Z[2], 4: plan.Z[3]}
    paliers = {n: set() for n in niv}
    for hz, bz, k0, nb, sens in plan.RAMPES:
        paliers[hz].add(k0 % 24)
        paliers[bz].add((k0 + sens * (nb + 1)) % 24)
        P("puits_palier", z=plan.Z[hz], rot=15 * k0)
        if bz < 4:
            P("puits_palier", z=plan.Z[bz], rot=15 * (k0 + sens * (nb + 1)))
        for q in range(1, nb + 1):
            P("puits_rampe", sens, 26, z=plan.Z[hz] - 26 * (q - 1), rot=15 * (k0 + sens * q))
    for n in niv:
        z = plan.Z[n]
        gap = top[n] - z
        for q in range(24):
            a = math.radians(15 * q)
            rr = RP + 5.34 - .3
            x, y = rr * math.cos(a), rr * math.sin(a)
            g = ouvertures[n].get(q)
            if g:
                P("porte", g, "Gres", x=x, y=y, z=z, rot=15 * q - 90, e=e)
                w, h = LARG[g]
                w, h = w * e, h * e
                for s in (-1, 1):
                    l = (72 - w) / 2
                    bat.col((rr * math.cos(a) - s * (w / 2 + l / 2) * math.sin(a), rr * math.sin(a) + s * (w / 2 + l / 2) * math.cos(a), z + gap / 2), (6, l, gap), a)
                bat.col((x, y, z + (h + gap) / 2), (6, w, gap - h), a)
                # passage entre le cercle et le bord du carré
                bat.col((276 * math.cos(a), 276 * math.sin(a), z - 2), (24 if q % 12 == 0 else 60, 60 if q % 12 == 0 else 24, 4))
                P("seuil_puits", x=0, y=0, z=z, rot=15 * q)
            else:
                st, _, v = styles[(q * 3 + n * 2) % len(styles)].partition(":")
                P("mur_" + st, int(v or 0), x=x, y=y, z=z, rot=15 * q - 90, e=e)
                if st == "niche":
                    P("compteur", ("tablette", "bas", "leve")[q % 3], x=(RP - 2) * math.cos(a), y=(RP - 2) * math.sin(a), z=z + 3.8, rot=15 * q - 90, e=1.3)
                bat.col(((RP + 2) * math.cos(a), (RP + 2) * math.sin(a), z + gap / 2), (6, 74, gap), a)
            h = gap - 41 if n > 1 else gap - 41
            P("puits_haut", round(h), (q + n) % 2, z=z + 41, rot=15 * q)
            P("puits_nervure", gap, z=z, rot=15 * q + 7.5)
            if n < 4:
                P("puits_galerie", 0 if q in paliers[n] or (n == 2 and q in (0, 12)) or (n == 3 and q in (6, 18)) else 1, z=z, rot=15 * q)
    for q in range(8):
        P("fond_puits", z=plan.Z[4], rot=45 * q)
    bat.col((0, 0, plan.Z[4] - 2), (566, 566, 4))
    # sablier géant et couronnes
    zs = -258.0
    P("sablier_verre", 1, z=zs)
    P("sablier_verre", -1, z=zs)
    P("sablier_cage", z=zs)
    for q in range(3):
        a = math.radians(120 * q + 30)
        for j in range(3):
            P("chaine", 120, x=52 * math.cos(a), y=52 * math.sin(a), z=zs + HA + 10 + 100 * j if j < 2 else zs + HA + 210)
    for n in (2, 3):
        for q in range(12):
            P("plateforme", z=plan.Z[n], rot=30 * q)
            ouv = (0, 6) if n == 2 else (3, 9)
            if q not in ouv:
                P("plateforme_garde", z=plan.Z[n], rot=30 * q)
    for n, angles in ((2, (0, 180)), (3, (90, 270))):
        for a in angles:
            c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
            for r in (131.5, 200.5):
                P("pont", 70, x=r * c, y=r * s, z=plan.Z[n], rot=a)
            for sg in (-1, 1):        # raccords au bord de la couronne et de la galerie
                bat.col(((97) * c - sg * 17 * s, 97 * s + sg * 17 * c, plan.Z[n] + 2.5), (1.6, 18, 5), math.radians(a))
    P("tas", 62, 34, 1, z=plan.Z[4])
    P("chute", 230, 5, z=-86 + 86)
    P("rayon", 236 + 78, 34, z=-78)
    for q in range(24):
        P("coupole_puits", 1 if q in (20, 21) else 0, z=0, rot=15 * q)
    P("couronne_oculus", z=0)
    bat.creuser((0, 0, -222), (566, 566, 444))
    for n in niv:
        bat.point(f"Grand Puits, anneau {n}", 0 if n < 4 else 120, 254 if n < 4 else 0, plan.Z[n])
    bat.point("Pont de l'ouest", -165, 0, plan.Z[2])
    bat.point("Couronne du sablier", 0, -84, plan.Z[2])
    bat.point("Couronne basse", 84, 0, plan.Z[3])


@piece("puits")
def seuil_puits(k):
    """Dalles du passage entre la galerie et le bord carré."""
    face(k, "Dalle", [(RP - 8, -26, .02), (RP + 9, -26, .02), (RP + 9, 26, .02), (RP - 8, 26, .02)], (0, 0, 1))


@piece("puits")
def couronne_oculus(k):
    t = math.pi / 2 * (1 - .135 * .64)
    r, z = 276 * math.cos(t) ** .86, 236 * math.sin(t) ** 1.05
    tore(k, "Cuivre", r, 3, z, 48, 8)
    disque(k, "Jour", (0, 0, z + 16), r + 1, 36, (0, 0, -1), r0=9)
    nappe(k, "GresLisse", lambda u, v: ((r + 1) * math.cos(TAU * u), (r + 1) * math.sin(TAU * u), z + 16 * v), 36, 1, lambda p: Vector((-p.x, -p.y, 0)), None, True)
    for a in range(6):
        q = TAU * a / 6
        tube(k, "Cuivre", (r * math.cos(q), r * math.sin(q), z), (9 * math.cos(q), 9 * math.sin(q), z + 2), 1.3, None, 6)
    tour(k, "Cuivre", [(9, z - 4), (11, z - 2), (11, z + 4), (9, z + 6)], 24, bouchons=False)
    for a in range(4):
        q = TAU * a / 4
        k.lumiere((120 * math.cos(q), 120 * math.sin(q), 90), (255, 232, 196), 60, 6)
    k.lumiere((0, 0, z - 30), (255, 236, 204), 60, 8)
