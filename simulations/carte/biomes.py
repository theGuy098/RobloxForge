"""Étape 4 de la refonte de la carte : attribution des 42 biomes, transitions, données Lua, rapport.

Entrées : simulations/carte/sortie/{hauteur.npy, eau.npy, plan_champs.npz}, docs/carte/plan_regions.json.
Sorties : simulations/carte/sortie/{biomes.npy, biomes2.npy, melange.npy}, docs/carte/biomes.png,
          docs/carte/rapport_biomes.md, docs/carte/biomes_points.json (biomes ponctuels : îles, souterrains),
          src/shared/data/monde/biomes.lua (données découplées du code).
Déterministe (graine fixe). Unités : studs. Le chargement des biomes dans Studio est l'étape 5.
"""
import json
import math
import os

import numpy as np
from scipy import ndimage as ndi

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..", "..")
SORTIE = os.path.join(HERE, "sortie")
DOCS = os.path.join(ROOT, "docs", "carte")
SEED = 20261216

# slug, nom, groupe, couleur carte, sols (Enum.Material), brouillard (hex, densité), météo, faune, slime, végétation
B = [
    ("prairie_vallonnee", "Prairie vallonnée", "tempere", "#9bd16a", ["Grass", "Ground"], ("#cfe6f5", 0.0004), "ciel clair, vent doux", ["lièvre-lame", "sanglier des haies", "loup des prés"], "slime vert des prés", ["arbres:erable", "arbres:chene", "buissons:noisetier", "decors:rochers_isoles"]),
    ("bocage_agricole", "Bocage agricole", "tempere", "#c9dc7a", ["Grass", "Ground", "Mud"], ("#f3e7c8", 0.0005), "lumière chaude, oiseaux", ["corbeau pillard", "renard des haies", "épouvantail animé"], "slime doré des blés", ["arbres:pommier", "buissons:troene", "decors:moulin"]),
    ("foret_feuillus", "Forêt de feuillus", "tempere", "#4f9a5a", ["LeafyGrass", "Ground", "Grass"], ("#bcd6c0", 0.0012), "rayons de lumière, brume légère", ["cerf-épine", "ours brun", "loup gris"], "slime des sous-bois", ["arbres:chene", "arbres:hetre", "buissons:fougere", "decors:champignons"]),
    ("foret_coniferes", "Forêt de conifères", "tempere", "#2f6f4f", ["Ground", "Slate", "Rock"], ("#a9c0b8", 0.0014), "ombre fraîche, silence", ["lynx", "ours noir", "chouette géante"], "slime d'aiguilles", ["arbres:epicea", "arbres:sapin", "decors:troncs_couches"]),
    ("vallee_fluviale", "Vallée fluviale", "tempere", "#7fbf9a", ["Mud", "Sand", "Grass"], ("#d4e4e0", 0.0016), "brume matinale", ["héron cuirassé", "loutre", "brochet des gués"], "slime de limon", ["arbres:saule", "buissons:roseaux", "decors:gue"]),
    ("marais_tempere", "Marais tempéré", "tempere", "#6b8f5a", ["Mud", "Ground"], ("#9fb29a", 0.0028), "brouillard bas, grenouilles", ["grenouille géante", "sangsue", "feu follet"], "slime de vase", ["arbres:mort", "buissons:roseaux", "decors:pontons"]),
    ("lande_bruyere", "Lande de bruyère", "tempere", "#a28bb0", ["Grass", "Rock", "Ground"], ("#c9c4d4", 0.0009), "vent fort, ciel changeant", ["mouton sauvage", "loup de lande", "banshee"], "slime de bruyère", ["buissons:bruyere", "buissons:ajonc", "decors:menhirs"]),
    ("falaises_calcaires", "Falaises calcaires", "tempere", "#e3ddc8", ["Limestone", "Grass"], ("#dfeaf2", 0.0008), "embruns, mouettes", ["goéland-faucille", "crabe de roche", "harpie des falaises"], "slime de craie", ["decors:falaises", "decors:arches", "buissons:herbes_dunes"]),
    ("taiga", "Taïga", "froid", "#5d8a7a", ["Snow", "Ground", "Slate"], ("#c5d3dc", 0.0016), "ciel gris, flocons", ["loup blanc", "élan", "ours des neiges"], "slime de neige fondante", ["arbres:epicea", "arbres:meleze", "decors:cabanes"]),
    ("toundra", "Toundra", "froid", "#b8c4b0", ["Snow", "Rock", "Ground"], ("#d8e0e8", 0.0012), "lumière rasante, vent", ["renne", "renard polaire", "mammouth laineux"], "slime de lichen", ["buissons:givre", "decors:os_geants", "decors:lichens"]),
    ("glacier", "Glacier", "froid", "#d8f0f8", ["Glacier", "Ice", "Snow"], ("#e8f6ff", 0.0010), "éblouissant, craquements", ["ours polaire", "yéti", "ver des glaces"], "slime de glace", ["decors:seracs", "decors:arches_glace", "decors:crevasses"]),
    ("hauts_pics_enneiges", "Hauts pics enneigés", "froid", "#f2f2f8", ["Rock", "Snow", "Glacier"], ("#dde8f4", 0.0006), "altitude, nuages sous soi", ["bouquetin", "aigle des cimes", "golem de roche"], "slime de roc", ["decors:pics", "decors:cairns", "decors:ponts_suspendus"]),
    ("foret_givree", "Forêt givrée enchantée", "froid", "#9bd0f0", ["Snow", "Ice", "Glacier"], ("#bfe3ff", 0.0018), "lueurs bleues, silence magique", ["cerf de givre", "esprit des neiges", "loup cristallin"], "slime de givre lumineux", ["arbres:givre", "decors:cristaux_givre"]),
    ("fjords", "Fjords", "froid", "#6f8fa8", ["Rock", "Slate", "Snow"], ("#aebfcc", 0.0020), "brume, eau sombre", ["phoque-tempête", "kraken des fjords", "troll de pêche"], "slime d'eau froide", ["decors:cascades", "decors:pilotis", "decors:cotes"]),
    ("desert_dunes", "Désert de dunes", "aride", "#f0d890", ["Sand", "Sandstone"], ("#f3e2b8", 0.0006), "chaleur, mirages", ["scorpion géant", "ver des sables", "momie"], "slime de sable", ["decors:squelettes", "decors:ruines_ensablees", "decors:dunes"]),
    ("desert_rocheux", "Désert rocheux", "aride", "#cfa070", ["Rock", "Pebble", "Sandstone"], ("#ecd6b0", 0.0009), "tempêtes de poussière", ["lézard-cuirasse", "vautour", "golem de grès"], "slime de gravier", ["decors:cactus", "decors:roches_vent", "buissons:sauge"]),
    ("canyons_mesas", "Canyons et mesas", "aride", "#c4683c", ["Sandstone", "Rock"], ("#efc9a0", 0.0008), "ombres longues, écho", ["bouc des gorges", "serpent rubis", "esprit des gorges"], "slime d'ocre", ["decors:mesas", "decors:arches_gres", "decors:troglodytes"]),
    ("savane", "Savane", "aride", "#d4b860", ["Grass", "Ground", "Sand"], ("#f6dcae", 0.0006), "soleil couchant orange", ["lion-lame", "éléphant cuirassé", "hyène"], "slime de savane", ["arbres:acacia", "arbres:baobab", "decors:termitieres"]),
    ("steppe", "Steppe", "aride", "#cbb86a", ["Grass", "Ground"], ("#e9e2bd", 0.0005), "horizon immense, vent", ["cheval sauvage", "loup des steppes", "aigle des plaines"], "slime des herbes hautes", ["decors:yourtes", "decors:kourganes", "buissons:armoise"]),
    ("oasis", "Oasis", "aride", "#6fd0b0", ["Grass", "Sand", "Mud"], ("#d6f0e4", 0.0010), "fraîcheur, eau claire", ["gazelle", "crocodile du sable", "serpent d'eau"], "slime d'eau claire", ["arbres:palmier", "decors:puits", "decors:jardins"]),
    ("salines", "Salines", "aride", "#f4f4ec", ["Salt", "Sand"], ("#f4f6f6", 0.0007), "reflets, chaleur blanche", ["crabe de sel", "vautour blanc", "golem de sel"], "slime de cristaux de sel", ["decors:cristaux_sel", "decors:carcasses"]),
    ("jungle", "Jungle", "tropical", "#2f8f4a", ["LeafyGrass", "Mud", "Ground"], ("#b6d8b8", 0.0022), "humidité, cris d'animaux", ["panthère", "serpent-liane", "singe-lance"], "slime de mousse", ["arbres:jungle", "arbres:ceiba", "decors:lianes", "decors:temples"]),
    ("mangrove", "Mangrove", "tropical", "#5a9a7a", ["Mud", "Sand"], ("#a8c8b4", 0.0026), "chaleur moite", ["crocodile", "crabe-pince", "héron-lame"], "slime de vase saumâtre", ["arbres:palétuvier", "decors:racines_echasses", "decors:pontons"]),
    ("foret_bambous", "Forêt de bambous", "tropical", "#84c46a", ["LeafyGrass", "Ground"], ("#cfe8c0", 0.0016), "bruissement, lumière verte", ["panda guerrier", "tigre", "esprit du bambou"], "slime de bambou", ["arbres:bambou", "decors:sanctuaires", "decors:ponts_bambou"]),
    ("archipel_tropical", "Archipel tropical", "tropical", "#4fd0d8", ["Sand", "Grass"], ("#c8f0f0", 0.0008), "eau turquoise", ["crabe-roi", "requin-lame", "sirène"], "slime de corail", ["arbres:palmier", "decors:epaves", "decors:coraux"]),
    ("foret_nuages", "Forêt de nuages", "tropical", "#6fb09a", ["LeafyGrass", "Rock", "Mud"], ("#dfeee8", 0.0035), "brouillard permanent", ["paresseux géant", "quetzal", "esprit de brume"], "slime de brume", ["arbres:fougere_arborescente", "decors:cascades"]),
    ("volcan_actif", "Volcan actif", "volcanique", "#d24a1c", ["Basalt", "CrackedLava", "Rock"], ("#6a3a2a", 0.0030), "lueur rouge, cendres qui tombent", ["salamandre", "golem de basalte", "élémentaire de lave"], "slime de lave", ["decors:cone", "decors:coulees", "decors:fumerolles"]),
    ("plaine_cendres", "Plaine de cendres", "volcanique", "#8a7a74", ["Ground", "Rock", "Slate"], ("#8a7064", 0.0026), "ciel brun, silence", ["corbeau de cendre", "loup calciné", "spectre de braise"], "slime de cendre", ["arbres:calcine", "decors:souches_brulees"]),
    ("champs_geothermiques", "Champs géothermiques", "volcanique", "#e8c070", ["Rock", "Sandstone", "Limestone"], ("#e6dfc8", 0.0024), "vapeur, odeur de soufre", ["crabe de source", "geyser vivant", "salamandre dorée"], "slime de soufre", ["decors:geysers", "decors:bassins"]),
    ("plateau_foudroye", "Plateau foudroyé", "volcanique", "#5a5a6a", ["Slate", "Basalt", "Rock"], ("#7a7a90", 0.0018), "orages permanents", ["aigle-foudre", "bélier d'orage", "élémentaire de foudre"], "slime électrique", ["decors:fulgurites", "arbres:fendu", "decors:roches_aimantees"]),
    ("foret_petrifiee", "Forêt pétrifiée", "volcanique", "#a8a8a8", ["Rock", "Slate", "Ground"], ("#b8b8b8", 0.0016), "lumière grise, vent sifflant", ["statue vivante", "basilic", "chouette de pierre"], "slime de pierre", ["arbres:petrifie", "decors:troncs_petrifies"]),
    ("cote_rocheuse", "Côte rocheuse", "cote", "#7a8f98", ["Rock", "Slate", "Pebble"], ("#c4d8e4", 0.0012), "vagues fortes", ["crabe géant", "goéland-faucille", "naufragé spectral"], "slime de varech", ["decors:phares", "decors:epaves", "decors:recifs_rocheux"]),
    ("plages_dunes_cotieres", "Plages et dunes côtières", "cote", "#f0e0b0", ["Sand", "Grass"], ("#e4f0f4", 0.0008), "ressac, vent", ["crabe des sables", "tortue-bouclier", "pilleur d'épaves"], "slime de plage", ["buissons:herbes_dunes", "decors:villages_pecheurs"]),
    ("recifs", "Récifs peu profonds", "cote", "#58c0d0", ["Sand", "Sandstone"], ("#b8e8f0", 0.0006), "eau claire", ["poisson-épée", "méduse", "raie"], "slime de corail", ["decors:coraux"]),
    ("lacs_altitude", "Lacs d'altitude", "cote", "#4a90c8", ["Rock", "Snow", "Ground"], ("#cfe4f4", 0.0008), "reflets miroir", ["truite cristalline", "grenouille des cimes", "nymphe des lacs"], "slime d'eau pure", ["decors:cascades", "decors:ilots"]),
    ("grottes_cristallines", "Grottes cristallines", "souterrain", "#a070d0", ["Rock", "Slate", "Glacier"], ("#4a3a6a", 0.0040), "lueurs colorées", ["chauve-souris de cristal", "golem de cristal", "ver de gemme"], "slime de cristal", ["decors:cristaux", "decors:lacs_souterrains"]),
    ("gouffres_profonds", "Gouffres profonds", "souterrain", "#3a3a52", ["Slate", "Basalt", "Rock"], ("#1c1c2c", 0.0050), "obscurité, échos", ["araignée-abysse", "ombre rampante", "gardien du gouffre"], "slime d'ombre", ["decors:stalactites", "decors:champignons_lumineux", "decors:ponts_roche"]),
    ("foret_champignons", "Forêt de champignons géants", "fantastique", "#b070c0", ["Mud", "Ground", "LeafyGrass"], ("#8a5aa8", 0.0030), "lumière violette, particules", ["sporale", "escargot cuirassé", "esprit des spores"], "slime de spores", ["decors:champignons_geants", "decors:mycelium"]),
    ("bois_feerique", "Bois féerique lumineux", "fantastique", "#a0e8d0", ["Grass", "LeafyGrass", "Ground"], ("#c8b8f0", 0.0022), "crépuscule permanent", ["lucioles-lames", "cerf argenté", "fée farceuse"], "slime lumineux", ["arbres:lumiere", "decors:cercles_fees"]),
    ("iles_flottantes", "Îles flottantes", "fantastique", "#c8e8ff", ["Grass", "Rock"], ("#e8f4ff", 0.0010), "mer de nuages en dessous", ["griffon", "golem céleste", "harpie des nuées"], "slime de nuage", ["decors:iles", "decors:ruines_celestes"]),
    ("terres_corrompues", "Terres corrompues", "fantastique", "#6a2a6a", ["Basalt", "Slate", "Rock"], ("#4a2038", 0.0030), "ciel rouge sombre, brume", ["chien d'ombre", "arbre-corrompu", "chevalier déchu"], "slime d'ombre violette", ["arbres:corrompu", "decors:cristaux_sombres"]),
    ("champ_bataille_ancien", "Champ de bataille ancien", "fantastique", "#8a7a60", ["Ground", "Mud", "Rock"], ("#9a9484", 0.0020), "corbeaux, vent froid", ["corbeau des morts", "squelette de titan", "revenant en armure"], "slime de rouille", ["decors:armes_geantes", "decors:tranchees", "decors:squelettes_titans"]),
]
SLUGS = [b[0] for b in B]
IDX = {s: i for i, s in enumerate(SLUGS)}
assert len(B) == 42 and len(set(SLUGS)) == 42

h = np.load(os.path.join(SORTIE, "hauteur.npy")).astype(np.float64)
water = np.load(os.path.join(SORTIE, "eau.npy"))
ch = np.load(os.path.join(SORTIE, "plan_champs.npz"))
land, region_idx = ch["land"], ch["region_idx"]
dist_coast, dist_sea = ch["dist_coast"].astype(np.float64), ch["dist_sea"].astype(np.float64)
hum0 = ch["hum"].astype(np.float64)
EXT = float(ch["ext"][0])
N = h.shape[0]
CELL = 2 * EXT / (N - 1)
plan = json.load(open(os.path.join(DOCS, "plan_regions.json"), encoding="utf-8"))
REG = {r["id"]: i for i, r in enumerate(plan["regions"])}
xs = np.linspace(-EXT, EXT, N)
X, Z = np.meshgrid(xs, xs)
gy, gx = np.gradient(h, CELL)
slope = ndi.gaussian_filter(np.hypot(gx, gy), 4)  # pente lissée : zones de biome cohérentes
tpi = h - ndi.gaussian_filter(h, 14)


def fbm(beta, kmin, kmax, off):
    rng = np.random.default_rng(SEED + off)
    k = np.hypot(np.fft.fftfreq(N)[:, None], np.fft.fftfreq(N)[None, :]) * N
    k[0, 0] = 1
    amp = k ** (-beta / 2.0)
    amp[(k < kmin) | (k > kmax)] = 0
    f = np.fft.ifft2(amp * np.exp(2j * np.pi * rng.random((N, N)))).real
    return f / f.std()


nA, nB, nC = fbm(1.8, 3, 18, 1), fbm(1.8, 3, 18, 2), fbm(1.8, 3, 18, 3)
temp = np.clip(0.52 + 0.45 * (Z / 60000.0) - 0.00021 * np.maximum(h, 0), 0, 1)
hum = np.clip(hum0 + 0.18 * np.exp(-np.hypot(X + 9000, Z + 13000) / 5000) + 0.05 * nA, 0, 1)
r = {k: region_idx == v for k, v in REG.items()}
lab = np.full((N, N), IDX["prairie_vallonnee"], np.uint8)


def put(cond, slug):
    lab[cond & land] = IDX[slug]


# --- 1. climat général (du plus tempéré au plus extrême) ----------------------------------------------
cold, cool, mild, warm, hot = temp < 0.28, (temp >= 0.28) & (temp < 0.45), (temp >= 0.45) & (temp < 0.62), \
    (temp >= 0.62) & (temp < 0.78), temp >= 0.78
put(mild & (hum > 0.45), "prairie_vallonnee")
put(mild & (hum > 0.62), "foret_feuillus")
put(mild & (hum <= 0.45), "steppe")
put(cool & (hum > 0.5), "foret_coniferes")
put(cool & (hum <= 0.5), "lande_bruyere")
put(cool & (hum > 0.4) & (hum <= 0.6) & (nB > 0.2), "foret_feuillus")
put(cold & (hum > 0.5), "taiga")
put(cold & (hum <= 0.5), "toundra")
put(warm & (hum > 0.6), "jungle")
put(warm & (hum <= 0.6) & (hum > 0.35), "savane")
put(warm & (hum <= 0.35), "steppe")
put(hot & (hum > 0.55), "jungle")
put(hot & (hum <= 0.55) & (hum > 0.3), "savane")
put(hot & (hum <= 0.3), "desert_dunes")

# --- 2. dominantes régionales -------------------------------------------------------------------------
va = r["val_d_aube"]
put(va, "prairie_vallonnee")
put(va & (slope < 0.2) & (np.hypot(X, Z) < 17000), "bocage_agricole")
put(va & (nC > 0.7), "foret_feuillus")
put(va & (h > 1000), "lande_bruyere")
ms = r["marches_sylvestres"]
put(ms, "foret_feuillus")
put(ms & (h > 700), "foret_coniferes")
put(ms & (nA > 1.0) & (h < 700), "bois_feerique")
put(ms & (h < 150) & (slope < 0.1), "marais_tempere")
br = r["cote_des_brisants"]
put(br, "lande_bruyere")
put(br & (nB < -0.4), "prairie_vallonnee")
put(br & (dist_coast > 4000) & (dist_coast < 10000) & (slope > 0.3), "falaises_calcaires")
st = r["steppes_d_ocre"]
put(st, "steppe")
put(st & (hum > 0.33), "savane")
put(st & (slope > 0.2) & (h > 350), "canyons_mesas")
ds = r["mer_de_sable"]
put(ds, "desert_dunes")
put(ds & (slope > 0.12), "desert_rocheux")
put(ds & (slope > 0.22) & (h > 350), "canyons_mesas")
bf = r["basses_fanges"]
put(bf, "marais_tempere")
put(bf & (h > 220), "foret_feuillus")
put(bf & (nA > 1.0), "foret_champignons")
put(bf & (dist_coast < 9000), "mangrove")
tb = r["terres_de_braise"]
put(tb, "plaine_cendres")
put(tb & (nB > 0.5), "foret_petrifiee")
put(tb & (tpi < -10) & (nA > -0.2), "champs_geothermiques")
put(tb & (slope < 0.22) & (h > 600), "plateau_foudroye")
vx, vz = [lm for lm in plan["reperes"] if lm["nom"] == "Mont Ardent"][0]["x"], \
         [lm for lm in plan["reperes"] if lm["nom"] == "Mont Ardent"][0]["z"]
put(np.hypot(X - vx, Z - vz) < 4300, "volcan_actif")
cb = r["couronne_blanche"]
put(cb, "taiga")
put(cb & (h < 350) & (nB > -0.3), "toundra")
put(cb & (nA > 0.7) & (slope < 0.35), "foret_givree")
vd = r["verte_demesure"]
put(vd, "jungle")
put(vd & (slope > 0.1) & (slope < 0.38) & (nC > 0.15), "foret_bambous")
put(vd & (h > 750), "foret_nuages")
put(vd & (dist_coast < 6500) & (h < 120), "mangrove")
cf = r["confins_brises"]
put(cf, "terres_corrompues")
put(cf & (slope < 0.25) & (nB > -0.3), "champ_bataille_ancien")
put(cf & (nC > 1.1), "foret_petrifiee")

# --- 3. relief et eau : sommets, glaciers, lacs, rivières, côtes, salines, oasis -------------------------
# La neige tient dès 1 000 studs du jeu, 1 400 dans les pays chauds : plus bas, leurs cimes ont leur propre sol.
doux = r["verte_demesure"] | r["basses_fanges"] | r["steppes_d_ocre"] | r["mer_de_sable"]
put(h > np.where(doux, 2800, 2000), "hauts_pics_enneiges")
# Les hautes vallées des chaînes froides portent la glace ; les crêtes et les versants raides, la neige.
langue = np.load(os.path.join(SORTIE, "aire.npy")) > 9.0  # là où l'érosion rassemble les eaux d'une haute vallée
langue = ndi.binary_dilation(langue & (h > 900) & (r["couronne_blanche"]), iterations=2) & (h > 800) & (slope < 0.95)
put(np.hypot(X - vx, Z - vz) < 4300, "volcan_actif")
put((slope > 0.6) & (h > 1300) & ~doux, "hauts_pics_enneiges")
put((slope > 0.6) & (h > 1100) & (vd | bf) & (h < 2800), "foret_nuages")
put((slope > 0.6) & (h > 900) & (st | ds) & (h < 2800), "canyons_mesas")
put(langue & (np.hypot(X - 19000, Z + 33000) > 3300), "glacier")  # pas sur la terrasse de la cathédrale
cote = (dist_coast < 6000) & land
put(cote & cb & (slope > 0.25), "fjords")
put((dist_coast < 4200) & (slope > 0.2) & ~cb & ~vd, "cote_rocheuse")
put((dist_coast < 2200) & (slope <= 0.2), "plages_dunes_cotieres")
# Terres de Braise : aucun sommet enneigé, du basalte et de la cendre (REFONTE_CARTE §6.9). La neige s'arrête à la
# frontière de la région, et ne revient pas sur ses abords.
chaud = ndi.binary_dilation(tb, iterations=14) & ~cb
put(chaud & np.isin(lab, [IDX["hauts_pics_enneiges"], IDX["glacier"], IDX["taiga"], IDX["toundra"]]), "plateau_foudroye")
# Mer de Sable : l'erg dessiné par relief.py est fait de dunes, quelle que soit sa pente.
put(np.load(os.path.join(SORTIE, "erg.npy")), "desert_dunes")
riv_near = ndi.binary_dilation(water == 3, iterations=4)
put(riv_near & (h < 500) & ~r["mer_de_sable"], "vallee_fluviale")
lakes = {lk["id"]: lk for lk in plan["lacs"]}
for lid, lk in lakes.items():
    d = np.hypot(X - lk["c"][0], Z - lk["c"][1])
    if lid == "oasis_centrale":
        put(d < 4700, "oasis")
    if lid == "lac_des_salines":
        put((d < 9000) & (h < 260) & ~(slope > 0.15), "salines")
put((water == 2) & (h > 650), "lacs_altitude")
put((tpi < -18) & (h > 700) & (slope < 0.2) & (water == 0), "lacs_altitude")
put((water == 2) & (h <= 650), "vallee_fluviale")

# --- 4. mer : récifs ------------------------------------------------------------------------------------
sea = ~land
lab[sea] = 255
put_sea = sea & (dist_sea < 5200) & (Z + 9000 * nA > 14000)
lab[put_sea] = IDX["recifs"]
# --- 5. transitions (écotones ~ 25 s de marche) : mélange gaussien des probabilités ---------------------
K = len(B)
sig = 2.0
prob = np.zeros((K, N, N), np.float32)
for k in range(K):
    m = (lab == k).astype(np.float32)
    if m.any():
        prob[k] = ndi.gaussian_filter(m, sig)
order = np.argsort(-prob, axis=0)
p1 = order[0].astype(np.uint8)
p2 = order[1].astype(np.uint8)
v1 = np.take_along_axis(prob, order[0][None], axis=0)[0]
v2 = np.take_along_axis(prob, order[1][None], axis=0)[0]
melange = np.where(v1 + v2 > 0, v2 / np.maximum(v1 + v2, 1e-6), 0).astype(np.float32)
p1 = np.where(sea, np.where(lab == 255, 255, lab), p1).astype(np.uint8)
p2 = np.where(sea, 255, p2).astype(np.uint8)
# Muraille de Cendre : le sol de Braise commence derrière elle, hors de la vue du Val d'Aube (la frontière des
# régions, elle, descend jusqu'à 1 300 studs du village). Au nord de la Porte de Braise, les deux se confondent ;
# au sud, la muraille garde le cap. Points en studs du jeu ; devant elle, l'herbe jaunit sur 900 studs.
MURAILLE = np.array([(6500.0, -1000.0), (3967.0, 2250.0), (3060.0, 3650.0), (3150.0, 5200.0), (3350.0, 7000.0), (3500.0, 9000.0), (3400.0, 11000.0)]) * 2
mur_x = np.interp(Z, MURAILLE[:, 1], MURAILLE[:, 0])
braise = np.isin(p1, [SLUGS.index(v) for v in ("plaine_cendres", "champs_geothermiques", "foret_petrifiee", "plateau_foudroye")])
devant = braise & (region_idx == REG["terres_de_braise"]) & (Z > MURAILLE[0, 1]) & (Z < MURAILLE[-1, 1]) & (X < mur_x)
sol = np.where(X > mur_x - 1800, SLUGS.index("steppe"), np.where(h > 500, SLUGS.index("foret_feuillus"), SLUGS.index("prairie_vallonnee")))
p1 = np.where(devant, sol, p1).astype(np.uint8)
p2 = np.where(devant, sol, p2).astype(np.uint8)
# Val d'Aube : déjà sculpté dans la place, ses sols sont repris à l'identique.
fige = np.load(os.path.join(HERE, "val_daube_fige.npz"))
s = np.s_[int(fige["i0"]):int(fige["i0"]) + fige["biomes"].shape[0], int(fige["j0"]):int(fige["j0"]) + fige["biomes"].shape[1]]
print(f"Val d'Aube : {int((p1[s] != fige['biomes']).sum())} cases de biome remises à l'identique")
p1[s], p2[s], melange[s] = fige["biomes"], fige["biomes2"], fige["melange"]
np.save(os.path.join(SORTIE, "biomes.npy"), p1)
np.save(os.path.join(SORTIE, "biomes2.npy"), p2)
np.save(os.path.join(SORTIE, "melange.npy"), melange)

# --- 6. biomes ponctuels (îles, souterrains) : emplacements déclarés -----------------------------------
points = {
    "iles_flottantes": [{"x": -38000, "z": -52000, "y": 2600, "r": 1800}, {"x": -46000, "z": -43000, "y": 3000, "r": 1400},
                        {"x": 52000, "z": 52000, "y": 2800, "r": 1600}],
    "archipel_tropical": [{"x": 61000, "z": 8000, "r": 2800}, {"x": 63000, "z": 18000, "r": 2200}, {"x": 56000, "z": 54000, "r": 2600}],
    "grottes_cristallines": [{"x": 31000, "z": 15000, "entree": "Massif de Braise"}, {"x": -41000, "z": -5000, "entree": "Arête Occidentale"},
                              {"x": 2000, "z": -34000, "entree": "Dorsale Boréale"}],
    "gouffres_profonds": [{"x": -3000, "z": 23000, "entree": "Col du Midi"}, {"x": 33000, "z": -14000, "entree": "Épine Orientale"},
                           {"x": -9000, "z": -15000, "entree": "Lac Miroir (puits)"}],
}
json.dump(points, open(os.path.join(DOCS, "biomes_points.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)

# --- 7. rapport et vérifications -------------------------------------------------------------------------
cells = {}
for k, s in enumerate(SLUGS):
    cells[s] = int(((p1 == k) & land).sum())
present = [s for s in SLUGS if cells[s] > 0 or s in points]
walk = lambda c: c * CELL / 960.0  # noqa: E731
rep = ["# Rapport des biomes (étape 4)", "",
       f"Généré par `simulations/carte/biomes.py` (graine {SEED}). Chaque biome de surface vient de la carte ; les biomes ponctuels (îles flottantes, archipel, souterrains) sont déclarés dans `docs/carte/biomes_points.json` et seront posés à l'étape 5 à 7.", ""]
fails = []


def verdict(ok, msg):
    rep.append(("- OK : " if ok else "- **ÉCHEC** : ") + msg)
    if not ok:
        fails.append(msg)


verdict(len(present) >= 35, f"{len(present)} biomes présents sur 42 (minimum 35)")
rep += ["", "## Surface par biome (zone jouable : plus grand disque inscrit, minimum 4 minutes de marche)", "",
        "| Biome | Surface (km² studs) | Plus grand disque (min de marche) | Statut |", "|---|---|---|---|"]
small = []
for k, s in enumerate(SLUGS):
    if cells[s] == 0:
        statut = "ponctuel (carte de points)" if s in points else "ABSENT de la surface"
        rep.append(f"| {s} | 0 | - | {statut} |")
        continue
    m = (p1 == k) & land
    diam = float(ndi.distance_transform_edt(m).max() * 2 * walk(1))
    area = cells[s] * CELL * CELL / 1e6
    ok = diam >= 4.0
    if not ok:
        small.append((s, diam))
    rep.append(f"| {s} | {area:,.0f} | {diam:.1f} | {'OK' if ok else 'petit (< 4 min)'} |")
rep += ["", "## Biomes par région (minimum 3)", ""]
for rid, i in REG.items():
    m = (region_idx == i) & land
    cnt = {}
    for k, s in enumerate(SLUGS):
        c = int(((p1 == k) & m).sum())
        if c / max(int(m.sum()), 1) > 0.03:
            cnt[s] = c
    verdict(len(cnt) >= 3, f"{rid} : {len(cnt)} biomes à plus de 3 % ({', '.join(cnt)})")
rep += ["", "## Mélange des transitions", "", f"- Part de cellules de transition (second biome > 20 %) : {float(((melange > 0.2) & land).sum() / land.sum() * 100):.1f} %"]
if small:
    rep += ["", "## À surveiller", "", "Zones de moins de 4 minutes de diamètre : " + ", ".join(f"{s} ({d:.1f} min)" for s, d in small)
            + ". Elles restent des sous-zones de biome ou des biomes de décor ; le jeu les élargira par tampons à l'étape 5."]
absent = [s for s in SLUGS if cells[s] == 0 and s not in points]
if absent:
    verdict(False, "biomes absents de la carte : " + ", ".join(absent))
open(os.path.join(DOCS, "rapport_biomes.md"), "w", encoding="utf-8").write("\n".join(rep) + "\n")

# --- 8. image -------------------------------------------------------------------------------------------
import matplotlib  # noqa: E402

matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402
from matplotlib.colors import LightSource, to_rgb  # noqa: E402
from matplotlib.patches import Patch  # noqa: E402

img = np.zeros((N, N, 3))
img[:] = (0.20, 0.45, 0.65)
colors = np.array([to_rgb(b[3]) for b in B])
for k in range(K):
    img[(p1 == k) & (p1 != 255)] = colors[k]
second = np.array([colors[min(int(i), K - 1)] for i in range(K)] + [colors[0]])
mix = melange[..., None] * second[np.minimum(p2, K).astype(int)] + (1 - melange[..., None]) * img
img = np.where(land[..., None], mix, img)
shaded = LightSource(315, 40).shade_rgb(img, np.where(land, h, 0), vert_exag=0.01, blend_mode="soft")
fig, ax = plt.subplots(figsize=(17, 13), dpi=100)
ax.imshow(shaded, extent=[-EXT, EXT, EXT, -EXT], origin="upper")
for lm in plan["reperes"]:
    ax.plot(lm["x"], lm["z"], marker="*", color="#ffd34d", mec="#222", ms=11)
ax.set_title("Biomes (étape 4) : 42 biomes dont 4 ponctuels, transitions mélangées · nord en haut", fontsize=11)
used = [k for k in range(K) if cells[SLUGS[k]] > 0]
ax.legend(handles=[Patch(color=colors[k], label=B[k][1]) for k in used], loc="center left", bbox_to_anchor=(1.0, 0.5), fontsize=7, ncol=1)
fig.tight_layout()
fig.savefig(os.path.join(DOCS, "biomes.png"))
plt.close(fig)

# --- 9. données Lua (découplées du code) ------------------------------------------------------------------
VEG_NOTE = "Les identifiants de végétation et de décor pointent vers les manifestes art/export/carte/*/manifeste.json (clé `biomes`)."


def lua_str(s):
    return '"' + s.replace("\\", "\\\\").replace('"', '\\"') + '"'


out = ["--!strict",
       "-- GÉNÉRÉ par simulations/carte/biomes.py : ne pas éditer à la main (relancer le script).",
       "-- 42 biomes d'Orrevane : matériaux de terrain, ambiance, météo, faune, slime, végétation et décor.",
       "-- " + VEG_NOTE,
       "-- Le multiplicateur de puissance des slimes est défini dans le module d'équilibrage (question ouverte 49 :",
       "-- valeur proposée 0,35) ; ici seule l'apparence et l'écart de niveau (+3) sont fixés.",
       "",
       "export type Biome = {",
       "\tid: string,",
       "\tnom: string,",
       "\tgroupe: string,",
       "\tcouleurCarte: string,",
       "\tmateriaux: { string },",
       "\tambiance: { brouillardCouleur: string, brouillardDensite: number },",
       "\tmeteo: string,",
       "\tfaune: { string },",
       "\tslime: { apparence: string, ecartNiveau: number },",
       "\tvegetation: { string },",
       "\tponctuel: boolean,",
       "}",
       "",
       "local liste: { Biome } = {"]
for s, nom, grp, col, sols, (fog, dens), meteo, faune, slime, veg in B:
    out += ["\t{",
            f"\t\tid = {lua_str(s)},", f"\t\tnom = {lua_str(nom)},", f"\t\tgroupe = {lua_str(grp)},",
            f"\t\tcouleurCarte = {lua_str(col)},",
            "\t\tmateriaux = { " + ", ".join(lua_str(m) for m in sols) + " },",
            f"\t\tambiance = {{ brouillardCouleur = {lua_str(fog)}, brouillardDensite = {dens} }},",
            f"\t\tmeteo = {lua_str(meteo)},",
            "\t\tfaune = { " + ", ".join(lua_str(f) for f in faune) + " },",
            f"\t\tslime = {{ apparence = {lua_str(slime)}, ecartNiveau = 3 }},",
            "\t\tvegetation = { " + ", ".join(lua_str(v) for v in veg) + " },",
            f"\t\tponctuel = {'true' if s in points else 'false'},",
            "\t},"]
out += ["}", "", "local parId: { [string]: Biome } = {}", "for _, biome in liste do", "\tparId[biome.id] = biome", "end", "",
        "return {", "\tliste = liste,", "\tparId = parId,", "}", ""]
dest = os.path.join(ROOT, "src", "shared", "data", "monde")
os.makedirs(dest, exist_ok=True)
open(os.path.join(dest, "biomes.lua"), "w", encoding="utf-8", newline="\n").write("\n".join(out))
import subprocess  # noqa: E402
try:
    subprocess.run(["stylua", os.path.join(dest, "biomes.lua")], check=False)  # format du dépôt
except OSError:
    pass
print(f"{len(present)} biomes ; échecs {len(fails)}")
for m in fails:
    print("ECHEC:", m)
