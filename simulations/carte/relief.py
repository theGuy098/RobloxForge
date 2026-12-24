"""Étape 3 de la refonte de la carte : relief, érosion, hydrographie, rapport anti-plaine.

Entrées  : simulations/carte/sortie/plan_champs.npz (produit par plan.py) et docs/carte/plan_regions.json.
Sorties  : simulations/carte/sortie/hauteur.npy (float32, studs), eau.npy (uint8 : 0 terre, 1 mer, 2 lac,
           3 rivière), docs/carte/relief_ombre.png, docs/carte/hauteur16.png, docs/carte/rapport_antiplaine.md,
           docs/carte/rivieres.json.
Déterministe : même graine, même carte. Unités : studs, x = est, z = sud (nord = -z). Grille N x N sur
[-EXT, EXT]. Marche : 16 studs/s.
"""
import heapq
import json
import math
import os

import numpy as np
from scipy import ndimage as ndi
from scipy.spatial import cKDTree

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..", "..")
SORTIE = os.path.join(HERE, "sortie")
DOCS = os.path.join(ROOT, "docs", "carte")
SEED = 20261215
RNG = np.random.default_rng(SEED)

champs = np.load(os.path.join(SORTIE, "plan_champs.npz"))
land = champs["land"]
region_idx = champs["region_idx"]
dist_coast = champs["dist_coast"].astype(np.float64)
dist_sea = champs["dist_sea"].astype(np.float64)
chain = champs["chain"].astype(np.float64)
EXT = float(champs["ext"][0])
N = land.shape[0]
CELL = 2 * EXT / (N - 1)
plan = json.load(open(os.path.join(DOCS, "plan_regions.json"), encoding="utf-8"))
REG_IDS = [r["id"] for r in plan["regions"]]
WALK_MIN = 960.0  # studs par minute
xs = np.linspace(-EXT, EXT, N)
X, Z = np.meshgrid(xs, xs)


def fbm(beta=2.2, kmin=2, kmax=None, seed_off=0):
    """Bruit spectral (loi de puissance), normalisé à écart-type 1."""
    rng = np.random.default_rng(SEED + seed_off)
    kx = np.fft.fftfreq(N)[:, None]
    ky = np.fft.fftfreq(N)[None, :]
    k = np.hypot(kx, ky) * N
    k[0, 0] = 1
    amp = k ** (-beta / 2.0)
    amp[k < kmin] = 0
    if kmax:
        amp[k > kmax] = 0
    f = np.fft.ifft2(amp * np.exp(2j * np.pi * rng.random((N, N)))).real
    return f / f.std()


def warp(field, amount_studs, seed_off):
    dx = fbm(2.6, 2, 24, seed_off) * amount_studs / CELL
    dz = fbm(2.6, 2, 24, seed_off + 1) * amount_studs / CELL
    yy, xx = np.mgrid[0:N, 0:N].astype(np.float64)
    return ndi.map_coordinates(field, [yy + dz, xx + dx], order=1, mode="reflect")


# --- Amplitude du relief de fond par région (studs), lissée pour des transitions douces ---------------
AMP = {"val_d_aube": 330, "marches_sylvestres": 520, "cote_des_brisants": 420, "steppes_d_ocre": 420,
       "mer_de_sable": 400, "basses_fanges": 300, "terres_de_braise": 650, "couronne_blanche": 780,
       "verte_demesure": 620, "confins_brises": 700}
amp_map = np.zeros((N, N))
for i, rid in enumerate(REG_IDS):
    amp_map[region_idx == i] = AMP[rid]
amp_map = np.where(land, amp_map, 150.0)
amp_map = ndi.gaussian_filter(amp_map, 45)

# --- Relief de base ------------------------------------------------------------------------------------
base = fbm(1.15, 5, 56, 10)
ridged = 1.0 - np.abs(fbm(2.0, 3, 60, 20)) * 0.9
ridged = warp(ridged, 5000, 30)
hills = warp(base, 3500, 40)
detail = fbm(1.0, 24, 150, 50)

h = 160.0 + amp_map * (1.0 * hills + 0.55 * (ridged - 0.5)) + amp_map * 0.22 * detail
h += 1750.0 * chain * (0.55 + 0.9 * np.clip(ridged, 0, 1.4)) * (1 + 0.12 * detail)

# Plateaux en terrasses (Steppes d'Ocre, Terres de Braise) : quantification douce de l'altitude.
terr = np.isin(region_idx, [REG_IDS.index("steppes_d_ocre"), REG_IDS.index("terres_de_braise")])
step = 140.0
hq = np.round(h / step) * step
h = np.where(terr, 0.55 * h + 0.45 * hq, h)

# Volcan : Mont Ardent (repère de Terres de Braise).
vx, vz = [lm for lm in plan["reperes"] if lm["nom"] == "Mont Ardent"][0]["x"], \
         [lm for lm in plan["reperes"] if lm["nom"] == "Mont Ardent"][0]["z"]
rv = np.hypot(X - vx, Z - vz)
cone = 1700.0 * np.exp(-(rv / 3800.0) ** 1.6) * (1 + 0.12 * detail)
crater = 520.0 * np.exp(-(rv / 750.0) ** 2)
h += cone - crater

# Côtes : relief qui descend vers la mer. Largeur de la pente côtière modulée (falaises ou plages).
cliff = np.clip(fbm(2.0, 2, 14, 60), -1.5, 1.5)
width = np.where(np.isin(region_idx, [REG_IDS.index("cote_des_brisants"), REG_IDS.index("confins_brises")]), 1600.0, 5200.0)
width = width * np.exp(0.5 * cliff)
taper = np.clip(dist_coast / width, 0, 1) ** 0.85
h = np.where(land, 6.0 + (h - 6.0) * taper, h)
h = np.where(land, np.maximum(h, 4.0 + dist_coast * 0.004), h)
sea = -40.0 - np.clip(dist_sea / 9000.0, 0, 1) * 420.0
h = np.where(land, h, sea)

# --- Érosion thermique (vectorisée) : adoucit les pentes au-delà de l'angle d'éboulis ---------------
TALUS = math.tan(math.radians(38)) * CELL


def thermal(hh, iters, k=0.35):
    for _ in range(iters):
        delta = np.zeros_like(hh)
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            nb = np.roll(hh, (dy, dx), axis=(0, 1))
            diff = hh - nb
            move = np.where(diff > TALUS, (diff - TALUS) * k * 0.25, 0)
            delta -= move
            delta += np.roll(move, (-dy, -dx), axis=(0, 1))
        hh = hh + delta
    return hh


h = thermal(h, 14)

# --- Érosion hydraulique (écoulement + creusement) sur une grille grossière ----------------------------
C = 4  # facteur de réduction : cellules de 4 x 129 = 516 studs
n2 = N // C


def fill_depressions(z):
    """Remplissage des cuvettes (priority-flood) : garantit un écoulement vers la mer."""
    n = z.shape[0]
    out = z.copy()
    seen = np.zeros(z.shape, bool)
    heap = []
    for i in range(n):
        for j in (0, n - 1):
            heapq.heappush(heap, (out[i, j], i, j))
            seen[i, j] = True
    for j in range(n):
        for i in (0, n - 1):
            if not seen[i, j]:
                heapq.heappush(heap, (out[i, j], i, j))
                seen[i, j] = True
    while heap:
        zc, i, j = heapq.heappop(heap)
        for di, dj in ((1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (1, -1), (-1, 1), (-1, -1)):
            a, b = i + di, j + dj
            if 0 <= a < n and 0 <= b < n and not seen[a, b]:
                seen[a, b] = True
                out[a, b] = max(out[a, b], zc + 1e-3)
                heapq.heappush(heap, (out[a, b], a, b))
    return out


def flow_accumulation(z):
    n = z.shape[0]
    order = np.argsort(-z, axis=None)
    acc = np.ones(z.shape)
    for idx in order:
        i, j = divmod(int(idx), n)
        best, bi, bj = 0.0, -1, -1
        for di, dj in ((1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (1, -1), (-1, 1), (-1, -1)):
            a, b = i + di, j + dj
            if 0 <= a < n and 0 <= b < n:
                d = (z[i, j] - z[a, b]) / (1.41 if di and dj else 1.0)
                if d > best:
                    best, bi, bj = d, a, b
        if bi >= 0:
            acc[bi, bj] += acc[i, j]
    return acc


for _ in range(3):
    coarse = h.reshape(n2, C, n2, C).mean(axis=(1, 3))
    filled = fill_depressions(coarse)
    acc = flow_accumulation(filled)
    carve = np.clip(np.log1p(acc) - 3.0, 0, None) ** 1.5 * 14.0
    carve = np.where(coarse > 5, carve, 0)
    carve = ndi.zoom(carve, C, order=1)
    carve = ndi.gaussian_filter(carve, 2.0)
    h = np.where(land, np.maximum(h - carve, 3.0 + dist_coast * 0.003), h)
    h = thermal(h, 4)

# Micro-relief (ondulations de 500 à 1 500 studs) : casse les dernières plaines, sans toucher aux côtes.
micro = fbm(0.7, 70, 260, 70) * 34.0 * np.clip(dist_coast / 2500.0, 0, 1)
h = np.where(land, np.maximum(h + micro, 2.0 + dist_coast * 0.002), h)

# --- Fleuves du plan : lit descendant, vallée, lacs ---------------------------------------------------
water = np.zeros((N, N), np.uint8)
water[~land] = 1


def to_cell(px, pz):
    return (pz + EXT) / (2 * EXT) * (N - 1), (px + EXT) / (2 * EXT) * (N - 1)


def sample(arr, px, pz):
    i, j = to_cell(px, pz)
    return float(ndi.map_coordinates(arr, [[i], [j]], order=1, mode="nearest")[0])


lake_level = {}
for lk in plan["lacs"]:
    cx, cz = lk["c"]
    r = lk["r"]
    ring = (np.hypot(X - cx, Z - cz) > r) & (np.hypot(X - cx, Z - cz) < r * 1.7)
    level = float(np.percentile(h[ring], 18))
    level = max(level, 12.0)
    d = np.hypot(X - cx, Z - cz)
    inside = d < r
    bowl = level - 45.0 * (1 - (d / r) ** 2)
    h = np.where(inside, np.minimum(h, bowl), h)
    # rive adoucie autour du lac
    rim = (d >= r) & (d < r * 1.6)
    h = np.where(rim, np.minimum(h, level + 25.0 + (d - r) * 0.12), h)
    water[inside & land] = 2
    lake_level[lk["id"]] = level

river_bed = {}
river_paths = {}
river_width = {}  # largeur de l'eau en chaque point du tracé (studs du dessin)
order = ["fleuve_d_aube", "riviere_de_braise", "riviere_de_la_sylve", "fleuve_des_brisants", "riviere_d_ocre",
         "riviere_verte", "fleuve_des_fanges", "riviere_blanche", "oued_des_dunes", "ruisseau_des_titans"]
rivers = {r["id"]: r for r in plan["fleuves"]}
for rid in order:
    rv_ = rivers[rid]
    pts = [tuple(p) for p in rv_["pts"]]
    dense = []
    for (ax, az), (bx, bz) in zip(pts[:-1], pts[1:]):
        m = max(2, int(math.hypot(bx - ax, bz - az) / (CELL * 0.8)))
        for t in np.linspace(0, 1, m, endpoint=False):
            dense.append((ax + (bx - ax) * t, az + (bz - az) * t))
    dense.append(pts[-1])
    # méandres doux (déplacement latéral par bruit), qui ne touchent pas les extrémités
    arr = np.array(dense)
    L = len(arr)
    tang = np.gradient(arr, axis=0)
    tang /= np.maximum(np.linalg.norm(tang, axis=1, keepdims=True), 1e-6)
    normal = np.stack([-tang[:, 1], tang[:, 0]], axis=1)
    phase = RNG.uniform(0, 6.28)
    wob = np.sin(np.linspace(0, 6.28 * max(1.0, L / 60.0), L) + phase) * 520.0
    wob *= np.sin(np.linspace(0, math.pi, L)) ** 0.5
    arr = arr + normal * wob[:, None]
    # altitude du lit : descend de la source vers l'embouchure
    fin = rv_["fin"]
    if fin == "mer":
        end_h = 2.0
    elif fin.startswith("lac:"):
        end_h = lake_level[fin[4:]]
    else:
        tgt = river_paths[fin[7:]]
        dmin = np.argmin(np.hypot(tgt[:, 0] - arr[-1, 0], tgt[:, 1] - arr[-1, 1]))
        end_h = float(river_bed[fin[7:]][dmin]) + 3.0
        arr[-1] = tgt[dmin]
    terrain = np.array([sample(h, px, pz) for px, pz in arr])
    smooth = ndi.uniform_filter1d(terrain, 15, mode="nearest")
    src_h = max(float(smooth[0]) - 15.0, end_h + 20.0)
    t = np.linspace(0, 1, L)
    bed = end_h + (src_h - end_h) * (1 - t) ** 1.25
    bed = np.minimum(bed, np.maximum(smooth - 6.0, end_h))
    bed = np.minimum.accumulate(np.maximum(bed, end_h))
    river_bed[rid] = bed
    river_paths[rid] = arr
    # carte du lit : raster du tracé, indice du point le plus proche, distance
    mask = np.ones((N, N), bool)
    ci = np.clip(np.round(np.array([to_cell(px, pz)[0] for px, pz in arr])).astype(int), 0, N - 1)
    cj = np.clip(np.round(np.array([to_cell(px, pz)[1] for px, pz in arr])).astype(int), 0, N - 1)
    mask[ci, cj] = False
    dist, (ni, nj) = ndi.distance_transform_edt(mask, return_indices=True)
    pid = np.full((N, N), -1)
    pid[ci, cj] = np.arange(L)
    nearest_bed = bed[np.clip(pid[ni, nj], 0, L - 1)]
    dstuds = dist * CELL
    wide = 70.0 + 190.0 * t  # largeur de l'eau (studs) croissante vers l'aval
    river_width[rid] = wide
    near_w = wide[np.clip(pid[ni, nj], 0, L - 1)]
    valley = nearest_bed + np.maximum(0, dstuds - near_w * 0.5) * 0.28
    zone = dstuds < 3200
    h = np.where(zone & land, np.minimum(h, valley), h)
    wet = (dstuds < np.maximum(near_w * 0.5, CELL * 0.75)) & land & (water != 2)
    water[wet] = 3

h = ndi.gaussian_filter(h, 0.8)
h = np.where(land, np.maximum(h, 1.0), h)

# --- Carte officielle : docs/refonte/donnees/carte_orrevane.json fait autorité (studs du jeu) ----------
OFFICIEL = json.load(open(os.path.join(ROOT, "docs", "refonte", "donnees", "carte_orrevane.json"), encoding="utf-8"))
JEU = 0.5  # échelle du jeu par rapport au dessin


def lisse01(a, b, v):
    t = np.clip((v - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


# Lacs : position et rayon officiels (le Lac Miroir est agrandi). Un lac prend le niveau de la rivière qui le
# traverse, car trois lacs dominaient la leur (Miroir : 94 studs du dessin). Cuvette recreusée, rives sans mur.
LACS = []
for lk in OFFICIEL["lacs"]:
    cx, cz, rr = lk["x"] / JEU, lk["z"] / JEU, lk["rayon"] / JEU
    d = np.hypot(X - cx, Z - cz)
    lits = np.concatenate([river_bed[k][np.hypot(p[:, 0] - cx, p[:, 1] - cz) < rr] for k, p in river_paths.items()])
    ancien = lake_level[lk["id"]]
    niveau = max(min(ancien, float(lits.min()) - 2.0 if lits.size else np.inf), 2.0)
    h = np.where(land & (d < rr), np.minimum(h, niveau - 45.0 * (1 - (d / rr) ** 2)), h)
    h = np.where(land & (d >= rr) & (d < rr * 2.2), np.minimum(h, niveau + 6.0 + (d - rr) * 0.30), h)
    # Rive pleine tout autour : le pays voisin, parfois plus bas que l'eau, ne laisse pas le lac suspendu.
    rive = niveau + 6.0 - np.maximum(0, d - rr - 300.0) * 0.08
    h = np.where(land & (d >= rr) & (d < rr + 1500.0), np.maximum(h, rive), h)
    water[(d < rr) & land] = 2
    lake_level[lk["id"]] = niveau
    LACS.append({"id": lk["id"], "c": [cx, cz], "r": rr, "niveau": round(niveau, 1)})
    print(f"{lk['id']} : niveau {ancien * JEU:.0f} -> {niveau * JEU:.0f}, rayon {lk['rayon']} (studs du jeu)")

# Île de la Tour de la Guilde, dans le Lac Miroir : un socle à la forme de l'emprise, façade vers Auréval.
tour = next(b for b in OFFICIEL["batiments_geants"] if b["id"] == "tour_guilde")
ax, az = -1000.0 - tour["x"], -1000.0 - tour["z"]
ax, az = ax / math.hypot(ax, az), az / math.hypot(ax, az)
px, pz = X * JEU - tour["x"], Z * JEU - tour["z"]
qx = np.abs(px * az - pz * ax) - tour["emprise"][0] / 2
qz = np.abs(px * ax + pz * az) - tour["emprise"][1] / 2
bord = np.hypot(np.maximum(qx, 0), np.maximum(qz, 0)) + np.minimum(np.maximum(qx, qz), 0)
socle = lake_level["lac_miroir"] + (10.0 - np.maximum(0, bord - 40.0) * 0.25) / JEU
h = np.where(bord < 160.0, np.maximum(h, socle), h)
water[(bord < 80.0) & (water == 2)] = 0

# --- Retouches dirigées : le Val d'Aube, village de départ (REFONTE_CARTE §6.1, §7.8) ------------------
# Constat du 23/12/2026 : dans le rayon du village, le relief allait de 47 à 549 studs (pente médiane 0,56),
# sans rivière à moins de 3 km. On garde la forme du pays (arête au nord, collines au sud), mais on l'adoucit
# vers le village, puis on creuse un ruisseau qui rejoint le Fleuve d'Aube. Tout est calculé après les tirages
# aléatoires : le reste du continent ne change pas. Coordonnées ci-dessous en studs du jeu (dessin x 0,5).
VAL = {
    "centre": (-250.0, 7150.0),
    "doux": ((0.0, 0.10), (900.0, 0.15), (1500.0, 0.34), (2300.0, 0.42), (4300.0, 1.0)),  # distance, part du relief gardée
    "lissage": 170.0,        # écart-type (studs) du lissage qui retire les bosses serrées
    "socle": 78.0,           # altitude moyenne du fond de vallée d'origine
    "ruisseau": [(1580.0, 8120.0), (1230.0, 7560.0), (830.0, 7080.0), (330.0, 6850.0), (-180.0, 6800.0), (-690.0, 6660.0),
                 (-1240.0, 6690.0), (-1850.0, 6520.0), (-2600.0, 6470.0), (-3440.0, 6347.0)],
    "lit": (90.0, 56.5),     # altitude du lit à la source, puis au droit de la place
    "largeur": (18.0, 48.0), # largeur de l'eau, de la source à la confluence
    "colline": {"centre": (-100.0, 7450.0), "sommet": 80.0, "rayon": 330.0, "hauteur": 48.0},  # colosse tombé
    "gardes": ("ferme_des_sorel", "champ_des_lueurs"),  # lieux qui gardent leur altitude officielle
}


def courbe(pts, pas):
    """Catmull-Rom centripète simplifiée (uniforme) : points tous les `pas` studs environ."""
    p = np.array([pts[0], *pts, pts[-1]], float)
    out = []
    for a, b, c, d in zip(p[:-3], p[1:-2], p[2:-1], p[3:]):
        for t in np.linspace(0, 1, max(2, int(np.hypot(*(c - b)) / pas)), endpoint=False):
            out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t**2 + (3 * b - a - 3 * c + d) * t**3))
    return np.array([*out, p[-1]])


def retoucher_val(h):
    xw, zw = X * JEU, Z * JEU
    cx, cz = VAL["centre"]
    r = np.hypot(xw - cx, zw - cz)
    fleuve = river_paths["fleuve_d_aube"] * JEU
    trace = courbe(VAL["ruisseau"], 50.0)
    fin = int(np.argmin(np.hypot(*(fleuve - trace[-1]).T)))
    trace[-1] = fleuve[fin]
    # Lit : descend régulièrement de la source à la place, puis de la place au fleuve.
    long_ = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(trace, axis=0).T))])
    place = long_[int(np.argmin(np.hypot(trace[:, 0] - cx, trace[:, 1] - cz)))]
    lit = np.interp(long_, [0, place, long_[-1]], [*VAL["lit"], float(river_bed["fleuve_d_aube"][fin]) * JEU + 1.0])
    # Distance au ruisseau et altitude du lit au point le plus proche.
    dist, bed = np.full((N, N), np.inf), np.zeros((N, N))
    proche = r < 6000
    for (ax, az), (bx, bz), la, lb in zip(trace[:-1], trace[1:], lit[:-1], lit[1:]):
        ux, uz = bx - ax, bz - az
        t = np.clip(((xw[proche] - ax) * ux + (zw[proche] - az) * uz) / (ux * ux + uz * uz), 0, 1)
        d = np.hypot(xw[proche] - ax - ux * t, zw[proche] - az - uz * t)
        mieux = d < dist[proche]
        dist[proche] = np.where(mieux, d, dist[proche])
        bed[proche] = np.where(mieux, la + (lb - la) * t, bed[proche])
    # Fond de vallée : il remonte lentement depuis l'eau. Relief d'origine, lissé puis abaissé vers le village.
    dd = np.minimum(dist, 1600.0)
    fond = bed + 2.0 + 0.020 * dd
    lissee = ndi.gaussian_filter(h * JEU, VAL["lissage"] / (CELL * JEU))
    ds, parts = zip(*VAL["doux"])
    part = np.interp(r, ds, parts)
    part = ndi.gaussian_filter(part, 3)
    # Le Fleuve d'Aube et Brèchemoulin gardent leur relief : la retouche s'efface à leur approche.
    d_fleuve = ndi.distance_transform_edt(~((water == 3) & (dist > 400))) * CELL * JEU
    force = (1 - lisse01(2600.0, 4300.0, r)) * lisse01(150.0, 1100.0, d_fleuve)
    for nom in VAL["gardes"]:
        lieu = next(v for v in OFFICIEL["lieux"] if v["id"] == nom)
        force *= lisse01(200.0, 900.0, np.hypot(xw - lieu["x"], zw - lieu["z"]))
    cible = fond + part * (lissee - VAL["socle"])
    # Berges : jamais plus bas que l'eau, et pas plus raides que 0,25 près du ruisseau.
    cible = np.maximum(cible, bed + 2.0)
    col = VAL["colline"]
    dc = np.hypot(xw - col["centre"][0], zw - col["centre"][1])
    cible += col["hauteur"] * (1 - lisse01(col["sommet"], col["rayon"], dc))
    out = np.where(proche, h * JEU + (cible - h * JEU) * force, h * JEU)
    vallon = bed + 1.0 + np.maximum(0, dist - 20.0) * 0.25
    out = np.where(proche & (dist < 700), np.minimum(out, vallon), out)
    out = np.where(proche & (dist < CELL * JEU * 1.5), np.maximum(out, bed + 0.5), out)
    larg = VAL["largeur"]
    mouille = proche & (dist < CELL * JEU * 0.75) & (water == 0)
    water[mouille] = 3
    river_paths["ruisseau_du_val"] = trace / JEU
    river_bed["ruisseau_du_val"] = lit / JEU
    river_width["ruisseau_du_val"] = np.interp(long_, [0, long_[-1]], larg) / JEU
    return np.where(land, np.maximum(out / JEU, 1.0), h)


h = retoucher_val(h)
order.append("ruisseau_du_val")

# --- Cols à créer ou à abaisser : une gorge le long de la route officielle -------------------------------
# Le profil du chemin ne dépasse jamais la pente donnée ; on creuse, on ne remblaie pas.
COLS = {  # col : (route, portée autour du col en studs, pente du chemin, demi-largeur du fond, pente des parois)
    "pas_des_roseaux": ("route_des_roseaux", 3300.0, 0.16, 45.0, 1.15),
    "col_gele": ("route_du_gel", 3200.0, 0.20, 55.0, 0.95),
}


def tailler_col(h, col, route, portee, pente, fond, paroi):
    pts = courbe(route["points"], 40.0)
    pts = pts[np.hypot(pts[:, 0] - col["x"], pts[:, 1] - col["z"]) < portee]
    long_ = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(pts, axis=0).T))])
    sol = np.array([sample(h, x / JEU, z / JEU) for x, z in pts]) * JEU
    profil = (sol[None, :] + pente * np.abs(long_[:, None] - long_[None, :])).min(axis=1)
    profil = ndi.gaussian_filter1d(profil, 4, mode="nearest")
    plafond = np.full((N, N), np.inf)
    for (x, z), y in zip(pts, profil):
        i, j = to_cell(x / JEU, z / JEU)
        k = int(900 / (CELL * JEU))
        i0, j0 = max(int(i) - k, 0), max(int(j) - k, 0)
        f = np.s_[i0:i0 + 2 * k + 2, j0:j0 + 2 * k + 2]
        d = np.hypot(X[f] * JEU - x, Z[f] * JEU - z)
        plafond[f] = np.minimum(plafond[f], y + np.maximum(0, d - fond) * paroi)
    print(f"{col['id']} : point haut du chemin {sol.max():.0f} -> {profil.max():.0f}, bouts {sol[0]:.0f} et {sol[-1]:.0f}")
    return np.where(land, np.minimum(h, plafond / JEU), h)


for col in OFFICIEL["cols"]:
    if col["id"] in COLS:
        nom, *reglage = COLS[col["id"]]
        h = tailler_col(h, col, next(v for v in OFFICIEL["routes"] if v["id"] == nom), *reglage)

# --- Retouches dirigées 2 : chaînes, volcan, cathédrale, dunes, terrasses (REFONTE_CARTE §2, §6, §7.8) ---
# Tout est en studs du jeu. Le Val d'Aube, déjà sculpté dans la place, est figé : la retouche s'éteint à son
# approche, puis ses cases sont reprises à l'identique de val_daube_fige.npz (relief et biomes).
FIGE = np.load(os.path.join(HERE, "val_daube_fige.npz"))
MONTAGNE = {"couronne_blanche": 1.0, "verte_demesure": 1.0, "confins_brises": 1.0, "terres_de_braise": 0.9, "marches_sylvestres": 0.9,
            "val_d_aube": 0.6, "mer_de_sable": 0.6, "basses_fanges": 0.6, "steppes_d_ocre": 0.6, "cote_des_brisants": 0.6}
PIED, GAIN, CRETES = 450.0, 0.95, 120.0   # altitude où l'accentuation commence, gain au-dessus, arêtes ajoutées (studs)
SOMMET = 2800.0                           # plus haut point du continent
VOLCAN = {"x": 11000.0, "z": 5250.0, "haut": 2230.0, "large": 1500.0, "levre": 330.0, "fond": 1580.0}
PELERINS = {"bas": (11000.0, -19390.0, 30.0), "haut": (11060.0, -17110.0, 2000.0), "demi": 470.0}  # x, z, y du versant
BIBLIOTHEQUE_Y = 103.0                    # altitude officielle du quartier des Savoirs
CATHEDRALE_Y = 2000.0                     # au-dessus de la mer de nuages (1 400 à 1 600)
DUNES = {"part": 0.29, "longueur": 430.0, "hauteur": 40.0, "vent": math.radians(28)}  # part de la Mer de Sable
# ville : (hauteur d'une terrasse, part du relief gardée sous la ville)
TERRASSES = {"aureval": (16.0, 0.5), "hautepine": (10.0, 0.7), "port_de_mareval": (12.0, 0.5), "anse_aux_mouettes": (6.0, 0.8),
             "croquevase": (9.0, 0.7), "selvent": (9.0, 0.7), "cantelame": (10.0, 0.7), "vigile_sur_neige": (12.0, 0.45),
             "feuillancre": (8.0, 0.9), "cruxmont": (18.0, 0.32), "brasillon": (18.0, 0.32), "dernier_feu": (8.0, 1.0)}


def plus_proche(p):
    """Distance (studs du jeu) de chaque case au point le plus proche, et l'indice de ce point."""
    d, k = cKDTree(p).query(np.column_stack([(X * JEU).ravel(), (Z * JEU).ravel()]))
    return d.reshape(N, N), k.reshape(N, N)


def distance_traces(traces):
    return plus_proche(np.vstack([courbe(t, 40.0) for t in traces]))[0]


def rectangle(cx, cz, large, long_):
    """Distance signée au bord d'un rectangle d'axes x et z."""
    qx, qz = np.abs(X * JEU - cx) - large / 2, np.abs(Z * JEU - cz) - long_ / 2
    return np.hypot(np.maximum(qx, 0), np.maximum(qz, 0)) + np.minimum(np.maximum(qx, qz), 0)


def retoucher_monde(h):
    g, xw, zw = h * JEU, X * JEU, Z * JEU
    avant = g.copy()
    case = CELL * JEU
    zx0, zx1, zz0, zz1 = FIGE["zone"]
    libre = lisse01(650.0, 2200.0, rectangle((zx0 + zx1) / 2, (zz0 + zz1) / 2, zx1 - zx0, zz1 - zz0))
    # Routes déjà tracées (docs/carte/routes.json) : leur altitude est écrite, le pays autour ne monte pas.
    traces = json.load(open(os.path.join(DOCS, "routes.json"), encoding="utf-8"))
    d_trace = distance_traces([np.array(r["points"])[::4, :2] for k, r in traces.items() if k != "montee_des_pelerins"])
    d_route = distance_traces([np.array(r["points"], float) for r in OFFICIEL["routes"] if r["id"] != "montee_des_pelerins"])
    fleuves = [np.column_stack([river_paths[k] * JEU, river_bed[k] * JEU]) for k in river_paths]
    d_eau, k_eau = plus_proche(np.vstack(fleuves)[:, :2])  # un point de fleuve tous les 50 studs
    lit = np.vstack(fleuves)[k_eau, 2]
    lieux = np.ones((N, N))
    for v in OFFICIEL["lieux"]:
        lieux = np.minimum(lieux, lisse01(180.0, 800.0, np.hypot(xw - v["x"], zw - v["z"])))
    villes = np.ones((N, N))
    for v in OFFICIEL["villes"]:
        villes = np.minimum(villes, lisse01(v["rayon"] * 1.05, v["rayon"] * 1.7, np.hypot(xw - v["x"], zw - v["z"])))

    # 1. Chaînes : plus on est haut, plus on monte ; des arêtes vives s'ajoutent. Les cols et les routes restent bas.
    part = np.zeros((N, N))
    for i, rid in enumerate(REG_IDS):
        part[region_idx == i] = MONTAGNE[rid]
    part = ndi.gaussian_filter(part, 14)
    calme = libre * lieux * villes * lisse01(150.0, 1100.0, np.minimum(d_route, d_trace)) * lisse01(60.0, 700.0, d_eau)
    haut = lisse01(PIED, 1050.0, g)
    arete = 1.0 - np.abs(fbm(1.9, 34, 110, 80)) * 1.25  # longueurs d'onde de 600 à 1 900 studs du jeu
    masse = ndi.gaussian_filter(g, 3.0)  # la montagne monte d'un bloc : ses versants ne deviennent pas des murs
    hausse = part * (GAIN * np.maximum(masse - PIED * 0.75, 0) * lisse01(PIED * 0.75, 800.0, masse) + CRETES * haut * np.clip(arete, -0.8, 1.0))
    g = g + ndi.gaussian_filter(hausse * calme, 1.4) * (calme > 0)

    # 2. Mont Ardent : un vrai cône, une lèvre et un cratère.
    rv = np.hypot(xw - VOLCAN["x"], zw - VOLCAN["z"])
    angle = np.arctan2(zw - VOLCAN["z"], xw - VOLCAN["x"])
    ravines = 1 + 0.035 * np.sin(11 * angle + 2.0 * np.sin(3 * angle)) * lisse01(300.0, 900.0, rv)
    cone = VOLCAN["haut"] * np.exp(-(rv / VOLCAN["large"]) ** 1.35) * ravines
    g = np.where(rv < 4200, np.maximum(g, cone), g)
    fond = VOLCAN["fond"] + 330.0 * np.clip(rv / VOLCAN["levre"], 0, 1.6) ** 2.2
    g = np.where(rv < VOLCAN["levre"] * 1.6, np.minimum(g, fond), g)

    # Plafond doux : le plus haut sommet touche SOMMET, aucun ne le dépasse.
    g = np.where(g > 2300, 2300 + (SOMMET - 2300) * np.tanh((g - 2300) / (SOMMET - 2300)), g)

    # 3. Terrasse de la cathédrale, taillée dans le massif : plate, bordée de parois.
    cath = next(b for b in OFFICIEL["batiments_geants"] if b["id"] == "cathedrale")
    bord = np.maximum(rectangle(cath["x"], cath["z"], cath["emprise"][0] + 160, cath["emprise"][1] + 160), 0)
    # Flancs en éperons et en couloirs : la terrasse sort d'une montagne, pas d'un moule.
    relief_ = 1.05 + 0.40 * fbm(1.8, 20, 70, 90)
    eperon = 150.0 * (1.0 - 1.3 * np.abs(fbm(1.8, 30, 100, 92))) * lisse01(60.0, 700.0, bord)
    bas = CATHEDRALE_Y - bord * np.clip(relief_, 0.65, 1.7) + eperon
    g = np.where(bord < 2600, np.minimum(np.maximum(g, bas), CATHEDRALE_Y + bord * 1.1), g)

    # Versant de la Montée des Pèlerins : un plan incliné entre deux murs de roche, que les lacets de
    # tracer_routes.py gravissent à pente constante sans tranchée ni remblai.
    (ax_, az_, ay_), (bx_, bz_, by_) = PELERINS["bas"], PELERINS["haut"]
    longue = math.hypot(bx_ - ax_, bz_ - az_)
    ux_, uz_ = (bx_ - ax_) / longue, (bz_ - az_) / longue
    avance = ((xw - ax_) * ux_ + (zw - az_) * uz_) / longue
    cote = np.abs((xw - ax_) * uz_ - (zw - az_) * ux_)
    plan_ = ay_ + (by_ - ay_) * np.clip(avance, 0, 1)
    prise = (1 - lisse01(PELERINS["demi"] + 60.0, PELERINS["demi"] + 520.0, cote)) * lisse01(-0.14, -0.02, avance) * (1 - lisse01(1.10, 1.28, avance))
    g = g + (plan_ - g) * prise
    json.dump(PELERINS, open(os.path.join(DOCS, "versant_pelerins.json"), "w", encoding="utf-8"))

    # La Grande Bibliothèque : une assise de plain-pied avec le quartier des Savoirs, talus doux.
    bib = next(b for b in OFFICIEL["batiments_geants"] if b["id"] == "bibliotheque")
    bord = np.maximum(rectangle(bib["x"], bib["z"], bib["emprise"][0] + 80, bib["emprise"][1] + 80), 0)
    g = np.where(bord < 900, np.clip(g, BIBLIOTHEQUE_Y - bord * 0.45, BIBLIOTHEQUE_Y + bord * 0.45), g)

    assise = bord

    # 4. Dunes : une nappe de sable adoucie, puis de grandes dunes couchées par le vent (versant long, face raide).
    ds = (region_idx == REG_IDS.index("mer_de_sable")) & land
    coeur = np.minimum(np.hypot(xw + 1500, zw - 20300), np.hypot(xw - 2500, zw - 24500))
    note = -coeur / 9000.0 + 0.45 * fbm(2.2, 4, 26, 84) - 1.2 * np.maximum(0, g - 260) / 260
    note = np.where(ds & (dist_coast * JEU > 700) & (libre > 0.99) & (d_eau > 260), note, -99.0)
    for lk in LACS:
        note = np.where(np.hypot(X - lk["c"][0], Z - lk["c"][1]) < lk["r"] + 700, -99.0, note)
    seuil = np.sort(note[ds])[int((1 - DUNES["part"]) * ds.sum())]
    erg = ndi.gaussian_filter((note > seuil).astype(float), 1.6)
    nappe = ndi.gaussian_filter(g, 420.0 / case)
    corridor = lisse01(70.0, 420.0, np.minimum(d_route, d_trace)) * villes * lieux
    g = np.where(ds, g + (nappe * 0.55 + g * 0.45 - g) * erg * corridor, g)
    onde = fbm(2.4, 6, 40, 86)
    phase = (xw * math.cos(DUNES["vent"]) + zw * math.sin(DUNES["vent"]) + 260.0 * onde) / DUNES["longueur"]
    f = phase - np.floor(phase)
    profil = np.where(f < 0.7, lisse01(0, 0.7, f), 1 - lisse01(0.7, 1.0, f))
    ampleur = DUNES["hauteur"] * np.clip(0.75 + 0.4 * fbm(2.0, 14, 60, 88), 0.15, 1.4)
    g = g + ampleur * (profil - 0.35) * erg * corridor

    # 5. Terrasses douces sous les villes : le relief est adouci, puis rangé en paliers centrés sur l'altitude
    # annoncée de la ville. L'eau, les rives et le trait de côte ne bougent pas.
    for v in OFFICIEL["villes"]:
        if v["id"] not in TERRASSES:
            continue  # Val d'Aube et Brèchemoulin : déjà sculptés dans la place
        marche, garde = TERRASSES[v["id"]]
        r = np.hypot(xw - v["x"], zw - v["z"])
        y0 = sample(g, v["x"] / JEU, v["z"] / JEU)
        doux = ndi.gaussian_filter(g, 150.0 / case)
        z_ = (doux - sample(doux, v["x"] / JEU, v["z"] / JEU)) * garde / marche
        n = np.round(z_)
        e = z_ - n
        palier = y0 + marche * (n + 0.5 * np.sign(e) * lisse01(0.15, 0.5, np.abs(e)))
        palier = np.where(d_eau < 700, np.minimum(palier, lit + 3.0 + np.maximum(0, d_eau - 30.0) * 0.18 + 900.0 * (d_eau / 700.0) ** 4), palier)
        palier = np.where(d_eau < 700, np.maximum(palier, lit + 2.0 - 900.0 * (d_eau / 700.0) ** 4), palier)
        force = (1 - lisse01(v["rayon"] * 0.85, v["rayon"] * 1.4, r)) * libre * lisse01(1.5, 9.0, g) * lisse01(25.0, 110.0, d_eau)
        force = force * lisse01(0.0, 250.0, assise)
        for lk in LACS:
            force = force * lisse01(60.0, 400.0, (np.hypot(X - lk["c"][0], Z - lk["c"][1]) - lk["r"]) * JEU)
        g = g + (np.maximum(palier, 3.0) - g) * force
        dans = r < v["rayon"]
        q = [np.hypot(*np.gradient(a, case))[dans] for a in (avant, g)]
        print(f"{v['id']} : pente médiane {np.median(q[0]):.2f} -> {np.median(q[1]):.2f}, 95 % {np.percentile(q[0], 95):.2f} -> {np.percentile(q[1], 95):.2f}")
    out = np.where(land, np.maximum(g / JEU, 1.0), h)
    s = np.s_[int(FIGE["i0"]):int(FIGE["i0"]) + FIGE["hauteur"].shape[0], int(FIGE["j0"]):int(FIGE["j0"]) + FIGE["hauteur"].shape[1]]
    ecart = float(np.abs(out[s] - FIGE["hauteur"]).max())
    assert ecart < 0.01, f"la retouche déborde sur le Val d'Aube ({ecart:.2f})"
    out[s] = FIGE["hauteur"]
    np.save(os.path.join(SORTIE, "erg.npy"), (erg * corridor > 0.4))
    pic = np.unravel_index(np.argmax(out), out.shape)
    print(f"sommet {out.max() * JEU:.0f} en ({xw[pic]:.0f}, {zw[pic]:.0f}) ; dunes {(erg * corridor > 0.4)[ds].mean() * 100:.0f} % de la Mer de Sable ; "
          f"terre au-dessus de 1 600 : {(out * JEU > 1600).sum() * case * case / 1e6:.1f} km2, de 1 400 : {(out * JEU > 1400).sum() * case * case / 1e6:.1f} km2")
    return out


h = retoucher_monde(h)
np.save(os.path.join(SORTIE, "hauteur.npy"), h.astype(np.float32))
np.save(os.path.join(SORTIE, "eau.npy"), water)
json.dump({k: {"points": [[round(float(a), 1), round(float(b), 1), round(float(c), 1)] for (a, b), c in
                           zip(river_paths[k], river_bed[k])],
               "largeurs": [round(float(w), 1) for w in river_width[k]]} for k in river_paths},
          open(os.path.join(DOCS, "rivieres.json"), "w"), ensure_ascii=False)

json.dump({lk["id"]: {k: lk[k] for k in ("c", "r", "niveau")} for lk in LACS},
          open(os.path.join(DOCS, "lacs.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)

# --- Analyse : pente, formes de relief, vérifications du doc 05 (section 3 et 11) ----------------------
gy, gx = np.gradient(h, CELL)
slope = np.hypot(gx, gy)  # pente = dz/dx
hv = np.where(land, h, np.nan)
land_cells = int(land.sum())
walk_studs = lambda cells: cells * CELL  # noqa: E731
flat = (slope < 0.045) & land & (water == 0)
for b_ in OFFICIEL["batiments_geants"]:  # l'assise d'un bâtiment géant n'est pas une plaine : elle sera bâtie
    flat &= rectangle(b_["x"], b_["z"], b_["emprise"][0] + 400, b_["emprise"][1] + 400) > 0
flat_share = float(flat.sum() / land_cells * 100)
# Zone plate continue : diamètre du plus grand disque entièrement inscrit dans le terrain quasi plat
# (transformée de distance), en minutes de marche.
max_flat_min = float(ndi.distance_transform_edt(flat).max() * 2 * CELL / WALK_MIN)
alt = h[land]
lo, hi = float(alt.min()), float(np.percentile(alt, 99.9))
bins = np.histogram(alt, bins=20, range=(0, max(hi, 1)))[0] / alt.size
usage = float((bins > 0.001).mean() * 100)
# formes de relief : crête, vallée, plateau, versant, bassin, falaise, dôme, plaine
smooth_h = ndi.gaussian_filter(h, 6)
tpi = h - smooth_h
formes = {
    "crête": (tpi > 25) & (slope > 0.12),
    "vallée": (tpi < -25) & (slope > 0.05),
    "plateau": (slope < 0.06) & (h > 700),
    "versant": (slope > 0.2) & (slope < 0.6),
    "falaise": slope > 0.6,
    "colline": (slope >= 0.06) & (slope <= 0.2),
    "plaine": slope < 0.045,
    "cuvette": (tpi < -12) & (slope < 0.1),
}
rapport = ["# Rapport anti-plaine (étape 3)", "", f"Généré par `simulations/carte/relief.py` (graine {SEED}). Grille {N} x {N}, cellule {CELL:.0f} studs. Pente = dz/dx, quasi plat si pente < 4,5 % (environ 2,6 degrés).", ""]
fails = []


def verdict(ok, msg):
    rapport.append(("- OK : " if ok else "- **ÉCHEC** : ") + msg)
    if not ok:
        fails.append(msg)


verdict(flat_share <= 30, f"terrain quasi plat : {flat_share:.1f} % de la terre (limite 30 %)")
verdict(max_flat_min <= 3.0, f"plus grande zone plate continue : environ {max_flat_min:.1f} min de marche (limite 3 min)")
verdict(usage >= 70, f"plage d'altitude utilisée : {usage:.0f} % de 20 tranches de 0 à {hi:,.0f} studs (limite 70 %)")
border = ~ndi.binary_erosion(land, iterations=int(9000 / CELL)) & land
mountain_border = float(np.mean(h[border] > 1100) * 100)
verdict(mountain_border < 25, f"bordure côtière en montagne : {mountain_border:.0f} % (le continent est bordé de côtes)")
rapport += ["", "## Régions (≥ 4 formes de relief à plus de 2 % de leur surface)", ""]
for i, rid in enumerate(REG_IDS):
    m = region_idx == i
    n = int(m.sum())
    present = [k for k, v in formes.items() if (v & m).sum() / max(n, 1) > 0.02]
    verdict(len(present) >= 4, f"{rid} : {len(present)} formes ({', '.join(present)}) ; altitude {h[m].min():,.0f} à {np.percentile(h[m], 99):,.0f}")
rapport += ["", "## Rivières", ""]
for rid in order:
    cells = river_paths[rid]
    end_h = river_bed[rid][-1]
    rise = float(np.max(np.diff(river_bed[rid]))) if len(cells) > 1 else 0
    verdict(rise <= 0.01, f"{rid} : lit strictement descendant (source {river_bed[rid][0]:,.0f} -> {end_h:,.0f} studs)")
total_len = sum(len(river_paths[r]) for r in order) * CELL * 0.8 / 1000
rapport.append(f"- Longueur cumulée des rivières : environ {total_len:,.0f} km-studs")
rapport += ["", "## Part des formes (terre)", ""]
for k, v in formes.items():
    rapport.append(f"- {k} : {float((v & land).sum() / land_cells * 100):.1f} %")
rapport += ["", "Remarque : la hauteur de la carte est schématique-réelle (max "
            f"{float(h.max()):,.0f} studs). L'import terrain Roblox est limité à ±32 000 studs de côté : chaque lieu (option A) "
            "est découpé à l'étape 5."]
open(os.path.join(DOCS, "rapport_antiplaine.md"), "w", encoding="utf-8").write("\n".join(rapport) + "\n")

# --- Images --------------------------------------------------------------------------------------------
import matplotlib  # noqa: E402

matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402
from matplotlib.colors import LightSource, LinearSegmentedColormap  # noqa: E402

cmap = LinearSegmentedColormap.from_list("alt", ["#3d7a3a", "#8fb04a", "#d8c476", "#b08a5a", "#8a7a70", "#f2f2f2"])
ls = LightSource(azdeg=315, altdeg=38)
rgb = cmap(np.clip(h / 3200.0, 0, 1))[..., :3]
rgb[~land] = (0.20, 0.45, 0.65)
rgb[water == 2] = (0.25, 0.55, 0.85)
rgb[water == 3] = (0.2, 0.5, 0.9)
shaded = ls.shade_rgb(rgb, np.where(land, h, 0), vert_exag=0.012, blend_mode="soft")
fig, ax = plt.subplots(figsize=(13, 13), dpi=110)
ax.imshow(shaded, extent=[-EXT, EXT, EXT, -EXT], origin="upper")
ax.set_title(f"Relief ombré (étape 3) · altitude max {h.max():,.0f} studs · rivières et lacs en bleu · nord en haut", fontsize=11)
fig.tight_layout()
fig.savefig(os.path.join(DOCS, "relief_ombre.png"))
plt.close(fig)
try:
    from PIL import Image
    h16 = np.clip(h / max(h.max(), 1) * 65535, 0, 65535).astype(np.uint16)
    Image.fromarray(h16).save(os.path.join(DOCS, "hauteur16.png"))
except Exception as exc:  # noqa: BLE001
    print("hauteur16.png non écrit :", exc)
print(f"quasi-plat {flat_share:.1f} % ; zone plate max {max_flat_min:.1f} min ; altitude {usage:.0f} % ; échecs {len(fails)}")
for m in fails:
    print("ECHEC:", m)
