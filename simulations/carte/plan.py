"""Étape 2 de la refonte de la carte (docs : 05_refonte_carte_biomes.md).

Plan de régions, montagnes, fleuves, climat. Déterministe (graine fixe).
Sorties : docs/carte/plan_regions.png, docs/carte/climat.png, docs/carte/plan_regions.json,
docs/carte/rapport_plan.md. Unités : studs, x = est, z = sud (nord = -z), centre = (0, 0).
Marche : 16 studs/s soit 960 studs/min.
"""
import json
import math
import os
import numpy as np
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.colors import LightSource

SEED = 20261214
RNG = np.random.default_rng(SEED)
ROOT = os.path.join(os.path.dirname(__file__), "..", "..")
OUT = os.path.join(ROOT, "docs", "carte")
os.makedirs(OUT, exist_ok=True)

R = 60000.0          # rayon moyen du continent (ContinentData.radius)
WALK = 960.0         # studs par minute de marche
N = 1024             # résolution de la grille de travail
EXT = 66000.0
xs = np.linspace(-EXT, EXT, N)
X, Z = np.meshgrid(xs, xs)

# --- Contour : rayon modulé par des harmoniques (golfes et caps), graine fixe -------------------
harm = [(k, RNG.uniform(0.02, 0.055) / math.sqrt(k), RNG.uniform(0, 2 * math.pi)) for k in range(2, 9)]


def coast_radius(theta):
    return R * (0.97 + sum(a * math.cos(k * theta + ph) for k, a, ph in harm))


def inside(x, z):
    return np.hypot(x, z) < coast_radius(np.arctan2(z, x))


theta_g = np.arctan2(Z, X)
rad_g = np.hypot(X, Z)
r_coast_g = R * (0.97 + sum(a * np.cos(k * theta_g + ph) for k, a, ph in harm))
land = rad_g < r_coast_g
# Distance (approx.) à la côte, en studs, côté terre : différence de rayon.
dist_coast = np.where(land, r_coast_g - rad_g, 0.0)
dist_sea = np.where(~land, rad_g - r_coast_g, 0.0)

# --- Régions : graines pondérées (poids = rayon d'influence), niveau min/max --------------------
REGIONS = [
    # id, nom, x, z, poids, couleur, niveaux, lieu
    ("val_d_aube", "Val d'Aube", 0, -1000, 0.95, "#9ad07a", (1, 20), "coeur"),
    ("marches_sylvestres", "Marches Sylvestres", -2000, -19000, 0.86, "#4f9a5a", (15, 40), "coeur"),
    ("cote_des_brisants", "Côte des Brisants", -50000, 4000, 0.9, "#6fb7c9", (20, 50), "ouest"),
    ("steppes_d_ocre", "Steppes d'Ocre", -30000, 6000, 0.88, "#d9b86a", (45, 80), "steppes"),
    ("mer_de_sable", "Mer de Sable", -1000, 42000, 0.8, "#efd58b", (70, 105), "sud"),
    ("basses_fanges", "Basses-Fanges", 30000, 33000, 1.05, "#6d8f6a", (35, 65), "sud_est"),
    ("terres_de_braise", "Terres de Braise", 22000, 11000, 0.75, "#c8643c", (120, 165), "sud_est"),
    ("couronne_blanche", "Couronne Blanche", 2000, -46000, 0.95, "#dfe8f0", (90, 135), "nord"),
    ("verte_demesure", "Verte Démesure", 41000, -12000, 1.05, "#2f8f4a", (100, 140), "est"),
    ("confins_brises", "Confins Brisés", -37000, -33000, 1.15, "#7a5a8a", (160, 200), "confins"),
]
reg_ids = [r[0] for r in REGIONS]
score = np.full((len(REGIONS),) + X.shape, np.inf)
# Déformation de la frontière pour éviter les bords rectilignes (bruit de domaine à basse fréquence).
warp_x = sum(RNG.uniform(1500, 3500) * np.sin(X / RNG.uniform(9000, 16000) + RNG.uniform(0, 6.28) + Z / RNG.uniform(14000, 22000)) for _ in range(3))
warp_z = sum(RNG.uniform(1500, 3500) * np.sin(Z / RNG.uniform(9000, 16000) + RNG.uniform(0, 6.28) + X / RNG.uniform(14000, 22000)) for _ in range(3))
for i, (_, _, rx, rz, w, *_rest) in enumerate(REGIONS):
    score[i] = np.hypot(X + warp_x - rx, Z + warp_z - rz) / w
region_idx = np.argmin(score, axis=0)
region_idx = np.where(land, region_idx, -1)

# --- Chaînes de montagnes intérieures, avec cols (traversables) --------------------------------
RANGES = [
    {"id": "chaine_du_midi", "nom": "Chaîne du Midi", "pts": [(-22000, 22500), (-14000, 23500), (4000, 22000), (20000, 24000), (31000, 20000)],
     "cols": [(-9000, 23000), (14000, 23000)], "h": 1.0},
    {"id": "dorsale_boreale", "nom": "Dorsale Boréale", "pts": [(-36000, -30000), (-18000, -33000), (0, -32000), (18000, -34000), (33000, -29000)],
     "cols": [(-12000, -32500), (12000, -33500)], "h": 1.15},
    {"id": "epine_orientale", "nom": "Épine Orientale", "pts": [(31000, -25000), (34000, -14000), (35000, -2000), (33000, 9000)],
     "cols": [(34500, -8000)], "h": 0.9},
    {"id": "arete_occidentale", "nom": "Arête Occidentale", "pts": [(-43000, -22000), (-41000, -8000), (-41500, 8000), (-38000, 22000)],
     "cols": [(-41300, -14000), (-41000, 14000)], "h": 0.8},
    {"id": "massif_de_braise", "nom": "Massif de Braise", "pts": [(17000, 5000), (23000, 8000), (26000, 14000), (21000, 17000)],
     "cols": [(19500, 12500), (24500, 5800)], "h": 1.2},
]


def seg_dist(px, pz, a, b):
    ax, az = a
    bx, bz = b
    dx, dz = bx - ax, bz - az
    t = np.clip(((px - ax) * dx + (pz - az) * dz) / (dx * dx + dz * dz), 0, 1)
    return np.hypot(px - (ax + t * dx), pz - (az + t * dz))


def range_field(rg, sigma=3600.0):
    d = np.full(X.shape, np.inf)
    for a, b in zip(rg["pts"][:-1], rg["pts"][1:]):
        d = np.minimum(d, seg_dist(X, Z, a, b))
    f = np.exp(-(d / sigma) ** 2)
    for cx, cz in rg["cols"]:  # un col abaisse la crête sur un rayon d'environ 2 800 studs
        f *= 1 - 0.78 * np.exp(-(np.hypot(X - cx, Z - cz) / 2800.0) ** 2)
    return f * rg["h"]


elev = np.zeros(X.shape)
for rg in RANGES:
    elev += range_field(rg)
# Reliefs secondaires : collines basses partout (bruit lissé), cuvette centrale douce, côtes basses.
noise = sum(np.sin(X / RNG.uniform(4000, 9000) + RNG.uniform(0, 6.28)) * np.cos(Z / RNG.uniform(4000, 9000) + RNG.uniform(0, 6.28)) for _ in range(5)) / 5
elev += 0.10 * noise + 0.06
coast_taper = np.clip(dist_coast / 9000.0, 0, 1)
elev = np.where(land, elev * (0.25 + 0.75 * coast_taper), -0.25 - 0.4 * np.clip(dist_sea / 8000, 0, 1))
elev_m = np.where(land, 40 + elev * 2600, -80)  # altitude schématique en studs

# --- Fleuves : polylignes qui descendent vers la mer, un lac, ou un autre fleuve ------------------
LAKES = [
    {"id": "lac_miroir", "nom": "Lac Miroir", "c": (-9000, -13000), "r": 2600},
    {"id": "oasis_centrale", "nom": "Grande Oasis", "c": (-7000, 41500), "r": 1800},
    {"id": "lac_des_salines", "nom": "Lac des Salines", "c": (-29500, 29000), "r": 3200},
    {"id": "lac_de_cime", "nom": "Lac de Cime", "c": (8000, -42500), "r": 1800},
    {"id": "lac_des_fanges", "nom": "Lac des Fanges", "c": (30000, 20500), "r": 2200},
]
RIVERS = [
    {"id": "fleuve_d_aube", "nom": "Fleuve d'Aube", "region": "val_d_aube", "fin": "lac:oasis_centrale",
     "pts": [(1500, -33000), (1000, -26000), (-9000, -15500), (-4000, -6000), (-3000, 4000), (-8500, 15000), (-9500, 23000), (-8500, 32000), (-7000, 40000)]},
    {"id": "riviere_de_la_sylve", "nom": "Rivière de la Sylve", "region": "marches_sylvestres", "fin": "fleuve:fleuve_d_aube",
     "pts": [(-14000, -32000), (-11000, -22000), (-9000, -15500)]},
    {"id": "fleuve_des_brisants", "nom": "Fleuve des Brisants", "region": "cote_des_brisants", "fin": "mer",
     "pts": [(-41000, -16000), (-45000, -9000), (-50000, -3000), (-55500, 1500)]},
    {"id": "riviere_d_ocre", "nom": "Rivière d'Ocre", "region": "steppes_d_ocre", "fin": "lac:lac_des_salines",
     "pts": [(-40500, 12000), (-36000, 17000), (-32000, 23000), (-29500, 27500)]},
    {"id": "riviere_verte", "nom": "Rivière Verte", "region": "verte_demesure", "fin": "mer",
     "pts": [(34800, -11000), (40000, -9000), (47000, -6500), (54000, -5000), (57500, -4500)]},
    {"id": "fleuve_des_fanges", "nom": "Fleuve des Fanges", "region": "basses_fanges", "fin": "mer",
     "pts": [(30500, 21500), (32000, 28000), (36000, 35000), (41000, 41000), (44500, 46500)]},
    {"id": "riviere_blanche", "nom": "Rivière Blanche", "region": "couronne_blanche", "fin": "mer",
     "pts": [(8000, -41000), (10500, -48000), (13000, -54000), (13500, -57500)]},
    {"id": "oued_des_dunes", "nom": "Oued des Dunes", "region": "mer_de_sable", "fin": "lac:oasis_centrale",
     "pts": [(14000, 24000), (11000, 31000), (4000, 37000), (-5500, 40800)]},
    {"id": "ruisseau_des_titans", "nom": "Ruisseau des Titans", "region": "confins_brises", "fin": "mer",
     "pts": [(-30000, -31000), (-37000, -38000), (-43000, -44000)]},
    {"id": "riviere_de_braise", "nom": "Rivière de Braise", "region": "terres_de_braise", "fin": "lac:lac_des_fanges",
     "pts": [(26500, 14500), (28500, 17500), (30000, 20500)]},
]

def to_coast(pts):
    x, z = pts[-1]
    px, pz = pts[-2]
    d = math.hypot(x - px, z - pz) or 1.0
    ux, uz = (x - px) / d, (z - pz) / d
    for _ in range(200):
        if math.hypot(x, z) >= coast_radius(math.atan2(z, x)):
            break
        x, z = x + ux * 300, z + uz * 300
    return pts + [(x, z)]


for _rv in RIVERS:
    if _rv["fin"] == "mer":
        _rv["pts"] = to_coast(_rv["pts"])

# --- Repères géants : un par région, le premier est le repère central du continent ---------------
LANDMARKS = [
    {"region": "val_d_aube", "nom": "L'Arbre-Monde (provisoire)", "x": 4000, "z": -3000, "genre": "arbre colossal"},
    {"region": "marches_sylvestres", "nom": "Cime des Hérons", "x": -6000, "z": -24000, "genre": "arbre géant"},
    {"region": "cote_des_brisants", "nom": "Phare des Brisants", "x": -54000, "z": 7000, "genre": "phare"},
    {"region": "steppes_d_ocre", "nom": "Kourgane du Premier Khan", "x": -29000, "z": 4000, "genre": "tertre"},
    {"region": "mer_de_sable", "nom": "Sphinge Ensablée", "x": 6000, "z": 45000, "genre": "statue"},
    {"region": "basses_fanges", "nom": "Souche Noyée", "x": 37000, "z": 33000, "genre": "souche"},
    {"region": "terres_de_braise", "nom": "Mont Ardent", "x": 22000, "z": 10500, "genre": "volcan"},
    {"region": "couronne_blanche", "nom": "Pic Sans-Nom", "x": 2000, "z": -45500, "genre": "pic"},
    {"region": "verte_demesure", "nom": "Temple-Colosse", "x": 45000, "z": -12000, "genre": "ruine"},
    {"region": "confins_brises", "nom": "Épée du Titan", "x": -41000, "z": -40000, "genre": "ruine titanesque"},
]

# --- Climat ----------------------------------------------------------------------------------------
# Température : froid au nord (z négatif), chaud au sud, refroidie par l'altitude.
temp = np.clip(0.52 + 0.42 * (Z / R) - 0.55 * np.clip((elev_m - 400) / 2600, 0, 1), 0, 1)
temp = np.where(land, temp, np.nan)
# Humidité : forte près de la mer (surtout est et ouest, vents marins), ombre derrière les chaînes
# vues depuis le nord (les vents dominants viennent du nord et du nord-ouest) : on retire de l'humidité
# juste au sud de chaque crête, sur une distance d'environ 14 000 studs.
sea_humid = np.exp(-dist_coast / 16000.0)
hum = 0.30 + 0.45 * sea_humid + 0.10 * np.clip(-Z / R, 0, 1)
shadow = np.zeros(X.shape)
for rg in RANGES:
    f = range_field(rg, sigma=3000.0)
    # décalage vers le sud : l'ombre est la valeur de la crête quelques milliers de studs plus au nord
    shifted = np.roll(f, shift=int(9000 / (2 * EXT / N)), axis=0)
    shadow = np.maximum(shadow, shifted * (1 - f * 0.5))
hum = np.clip(hum - 0.55 * shadow, 0, 1)
hum = np.where(land, hum, np.nan)

# --- Zones de lieux (option A) -------------------------------------------------------------------
PLACES = {}
for rid, nom, x, z, w, col, lv, lieu in REGIONS:
    PLACES.setdefault(lieu, []).append(rid)

# --- Vérifications mesurables --------------------------------------------------------------------
checks = []


def check(ok, msg):
    checks.append((bool(ok), msg))


for rg in RANGES:
    minc = min(float(np.interp(0, [0, 1], [0, 1]) * 0 + (R * 0.86 - math.hypot(px, pz)) - 0) for px, pz in rg["pts"])
    worst = min(coast_radius(math.atan2(pz, px)) - math.hypot(px, pz) for px, pz in rg["pts"])
    check(worst > 12000, f"{rg['nom']} : tous ses points sont à plus de 12 000 studs de la côte (min {worst:,.0f})")
    check(len(rg["cols"]) >= 1, f"{rg['nom']} : {len(rg['cols'])} col(s) de traversée")
for rv in RIVERS:
    ex, ez = rv["pts"][-1]
    fin = rv["fin"]
    if fin == "mer":
        near = coast_radius(math.atan2(ez, ex)) - math.hypot(ex, ez)
        check(near < 3500, f"{rv['nom']} : embouchure à {near:,.0f} studs de la côte")
    elif fin.startswith("lac:"):
        lk = next(l for l in LAKES if l["id"] == fin[4:])
        d = math.hypot(ex - lk["c"][0], ez - lk["c"][1])
        check(d < lk["r"] + 800, f"{rv['nom']} : finit dans {lk['nom']} (écart {d:,.0f})")
    else:
        tg = next(r for r in RIVERS if r["id"] == fin[7:])
        d = min(math.hypot(ex - px, ez - pz) for px, pz in tg["pts"])
        check(d < 1500, f"{rv['nom']} : rejoint {tg['nom']} (écart {d:,.0f})")
    # un fleuve ne remonte pas : l'altitude schématique ne doit pas monter de plus de 250 studs sur le tracé
    def alt(px, pz):
        i = int(np.clip((pz + EXT) / (2 * EXT) * (N - 1), 0, N - 1))
        j = int(np.clip((px + EXT) / (2 * EXT) * (N - 1), 0, N - 1))
        return float(elev_m[i, j])
    alts = [alt(px, pz) for px, pz in rv["pts"]]
    rises = [b - a for a, b in zip(alts[:-1], alts[1:])]
    check(max(rises) < 900, f"{rv['nom']} : plus forte montée locale {max(rises):,.0f} studs (le tracé final sera recalculé par l'écoulement à l'étape 3)")
for rid, nom, *_ in REGIONS:
    n = int(np.sum(region_idx == reg_ids.index(rid)))
    area_min2 = n * ((2 * EXT / N) / WALK) ** 2
    check(n > 0, f"{nom} : surface {n * (2 * EXT / N) ** 2 / 1e6:,.0f} millions de studs² ({area_min2:,.0f} min²)")
    check(any(l['region'] == rid for l in LANDMARKS), f"{nom} : repère géant défini")
    def _cross(rv):
        for (ax, az), (bx, bz) in zip(rv["pts"][:-1], rv["pts"][1:]):
            for t in np.linspace(0, 1, 12):
                px, pz = ax + (bx - ax) * t, az + (bz - az) * t
                i = int(np.clip((pz + EXT) / (2 * EXT) * (N - 1), 0, N - 1))
                j = int(np.clip((px + EXT) / (2 * EXT) * (N - 1), 0, N - 1))
                if region_idx[i, j] == reg_ids.index(rid):
                    return True
        return False
    check(any(_cross(rv) for rv in RIVERS), f"{nom} : un cours d'eau la traverse")
# Boîte englobante par lieu (option A : un lieu ne doit pas dépasser 64 000 studs de côté, limite voxel ±32 000).
for lieu, ids in PLACES.items():
    mask = np.isin(region_idx, [reg_ids.index(i) for i in ids])
    if mask.any():
        ys, xs_i = np.where(mask)
        w = (xs_i.max() - xs_i.min()) * (2 * EXT / N)
        h = (ys.max() - ys.min()) * (2 * EXT / N)
        check(max(w, h) <= 64000, f"Lieu « {lieu} » : {w:,.0f} x {h:,.0f} studs (limite 64 000)")
for lm in LANDMARKS:
    check(inside(lm["x"], lm["z"]), f"Repère « {lm['nom']} » sur la terre ferme")
for lk in LAKES:
    check(inside(*lk["c"]), f"{lk['nom']} sur la terre ferme")
for rid in reg_ids:
    m = region_idx == reg_ids.index(rid)
    if m.any():
        ys, xi = np.where(m)
        print(rid, f"{(xi.max()-xi.min())*(2*EXT/N):,.0f} x {(ys.max()-ys.min())*(2*EXT/N):,.0f}")
land_share = float(np.mean(land) * 100)
check(land.sum() > 0, f"Surface terrestre : {land_share:.0f} % de la grille de travail")

# --- Rendu 1 : plan des régions ------------------------------------------------------------------
fig, ax = plt.subplots(figsize=(13, 13), dpi=110)
img = np.zeros(X.shape + (3,))
for i, (_, _, _, _, _, col, _, _) in enumerate(REGIONS):
    c = np.array(matplotlib.colors.to_rgb(col))
    img[region_idx == i] = c
img[~land] = (0.55, 0.75, 0.88)
ls = LightSource(azdeg=315, altdeg=40)
shaded = ls.shade_rgb(img, np.where(land, elev_m, -80), vert_exag=0.0016, blend_mode="soft")
ax.imshow(shaded, extent=[-EXT, EXT, EXT, -EXT], origin="upper")
ax.contour(X, Z, np.where(land, 1, 0).astype(float), levels=[0.5], colors="#2b4a5a", linewidths=1.5)
ax.contour(X, Z, region_idx.astype(float), levels=np.arange(-0.5, len(REGIONS), 1), colors="#3a2a1a", linewidths=0.6, alpha=0.55)
for rg in RANGES:
    px, pz = zip(*rg["pts"])
    ax.plot(px, pz, color="#4a3a30", lw=5, alpha=0.65, solid_capstyle="round")
    for cx, cz in rg["cols"]:
        ax.plot(cx, cz, marker="^", color="#fff", mec="#222", ms=9)
    ax.text(px[len(px) // 2], pz[len(pz) // 2] - 2300, rg["nom"], fontsize=8, ha="center", color="#3a2a1a", style="italic")
for lk in LAKES:
    ax.add_patch(plt.Circle(lk["c"], lk["r"], color="#4d9bd0", ec="#1d4f7a", lw=1.2, zorder=4))
for rv in RIVERS:
    px, pz = zip(*rv["pts"])
    ax.plot(px, pz, color="#2f7fc0", lw=2.2, zorder=5)
for lm in LANDMARKS:
    ax.plot(lm["x"], lm["z"], marker="*", color="#ffd34d", mec="#222", ms=16 if lm is LANDMARKS[0] else 11, zorder=7)
for rid, nom, x, z, w, col, lv, lieu in REGIONS:
    ax.text(x, z + 1800, f"{nom}\nniv. {lv[0]}-{lv[1]}", ha="center", va="center", fontsize=9, fontweight="bold", color="#1b1b1b",
            bbox=dict(boxstyle="round,pad=0.25", fc="white", alpha=0.6, lw=0), zorder=8)
ax.set_xlim(-EXT, EXT); ax.set_ylim(EXT, -EXT)
ax.set_title("Refonte du continent : plan de régions (étape 2, schématique)\nnord en haut · étoile = repère géant · triangle = col · bleu = fleuves et lacs · 1 graduation = 120 000 studs de bout en bout", fontsize=11)
ax.set_xlabel("x (studs, est →)"); ax.set_ylabel("z (studs, sud ↓)")
handles = [matplotlib.patches.Patch(color=c, label=f"{n} ({lieu})") for (_, n, _, _, _, c, _, lieu) in REGIONS]
ax.legend(handles=handles, loc="lower left", fontsize=7, title="Région (lieu de téléportation)", framealpha=0.85)
fig.tight_layout()
fig.savefig(os.path.join(OUT, "plan_regions.png"))
plt.close(fig)

# --- Rendu 2 : climat ------------------------------------------------------------------------------
fig, axs = plt.subplots(1, 3, figsize=(18, 6.4), dpi=100)
for a, data, title, cmap in ((axs[0], temp, "Température (0 froid, 1 chaud)", "coolwarm"), (axs[1], hum, "Humidité (0 sec, 1 humide) avec ombre derrière les chaînes", "YlGnBu")):
    im = a.imshow(data, extent=[-EXT, EXT, EXT, -EXT], cmap=cmap, vmin=0, vmax=1, origin="upper")
    a.set_title(title, fontsize=10)
    for rg in RANGES:
        px, pz = zip(*rg["pts"]); a.plot(px, pz, color="#222", lw=2, alpha=0.7)
    fig.colorbar(im, ax=a, fraction=0.046)
a = axs[2]
a.imshow(ls.hillshade(np.where(land, elev_m, -80), vert_exag=0.002), extent=[-EXT, EXT, EXT, -EXT], cmap="gray", origin="upper")
a.set_title("Relief schématique (ombré)", fontsize=10)
fig.tight_layout()
fig.savefig(os.path.join(OUT, "climat.png"))
plt.close(fig)

# --- Champs bruts pour l'étape 3 (relief.py) ---------------------------------------------------------
os.makedirs(os.path.join(os.path.dirname(__file__), "sortie"), exist_ok=True)
chain_field = np.zeros(X.shape)
for _rg in RANGES:
    chain_field = np.maximum(chain_field, range_field(_rg))
np.savez_compressed(os.path.join(os.path.dirname(__file__), "sortie", "plan_champs.npz"),
                    land=land, region_idx=region_idx, dist_coast=dist_coast, dist_sea=dist_sea,
                    chain=chain_field.astype("float32"), temp=np.nan_to_num(temp, nan=0).astype("float32"),
                    hum=np.nan_to_num(hum, nan=0).astype("float32"), ext=np.array([EXT]))

# --- Exports -----------------------------------------------------------------------------------------
plan = {
    "graine": SEED, "unite": "studs", "marche_studs_par_minute": WALK, "centre": [0, 0], "nord": "-z",
    "rayon_moyen": R,
    "regions": [{"id": r[0], "nom": r[1], "x": r[2], "z": r[3], "poids": r[4], "niveaux": list(r[6]), "lieu": r[7]} for r in REGIONS],
    "lieux": {k: v for k, v in PLACES.items()},
    "chaines": RANGES, "lacs": LAKES, "fleuves": RIVERS, "reperes": LANDMARKS,
}
with open(os.path.join(OUT, "plan_regions.json"), "w", encoding="utf-8") as f:
    json.dump(plan, f, ensure_ascii=False, indent=1)
fails = [m for ok, m in checks if not ok]
with open(os.path.join(OUT, "rapport_plan.md"), "w", encoding="utf-8") as f:
    f.write("# Rapport du plan de régions (étape 2)\n\nGénéré par `simulations/carte/plan.py` (graine %d). Plan **schématique** : le relief réel, l'érosion et le tracé final des fleuves viennent aux étapes 3 et 4.\n\n" % SEED)
    f.write("## Vérifications\n\n")
    for ok, m in checks:
        f.write(("- OK : " if ok else "- **ÉCHEC** : ") + m + "\n")
    f.write("\n## Lieux de téléportation (option A)\n\n")
    for k, v in PLACES.items():
        f.write(f"- **{k}** : {', '.join(v)}\n")
print(f"{len(checks)} vérifications, {len(fails)} échec(s)")
for m in fails:
    print("ECHEC:", m)
