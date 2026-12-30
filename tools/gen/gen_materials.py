#!/usr/bin/env python3
"""Génère src/shared/data/MaterialCatalog.lua : plus d'un millier de matériaux par familles.
Chaque ligne : id, famille, niveau (1 à 8), nom, source, région (ou nil), animal/silhouette (ou nil).
Sources : mine, coupe, cueillette, champ, chasse, peche, monstre, transfo (obtenu par transformation), commerce.
Relancer : python3 tools/gen/gen_materials.py"""
import os, re, unicodedata

ROOT = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(ROOT, "..", "..", "src", "shared", "data", "MaterialCatalog.lua")

REGIONS = ["rives", "champs_de_sel", "sylve_grise", "brume_noire", "col_noir", "sablerune", "couronne_blanche", "cendres_vives", "antique_couronne"]
# niveau de matériau (1 à 8) de chaque région
RLEVEL = {r: min(8, 1 + i * 8 // 9) for i, r in enumerate(REGIONS)}
# adjectif de provenance (accord selon le genre : m / f)
RNAME = {
    "rives": ("des rives", "des rives"),
    "champs_de_sel": ("des salines", "des salines"),
    "sylve_grise": ("de la sylve grise", "de la sylve grise"),
    "brume_noire": ("des brumes", "des brumes"),
    "col_noir": ("du col noir", "du col noir"),
    "sablerune": ("des sables runiques", "des sables runiques"),
    "couronne_blanche": ("de la couronne blanche", "de la couronne blanche"),
    "cendres_vives": ("des cendres vives", "des cendres vives"),
    "antique_couronne": ("de l'antique couronne", "de l'antique couronne"),
}
ENCHANT = {  # variante enchantée propre à la région (bois, herbes...)
    "rives": "marin", "champs_de_sel": "cristallisé", "sylve_grise": "murmurant", "brume_noire": "spectral",
    "col_noir": "givré", "sablerune": "runique", "couronne_blanche": "lumineux", "cendres_vives": "ardent", "antique_couronne": "ancestral",
}

rows = []
ids = set()


def slug(text):
    t = unicodedata.normalize("NFD", text.lower())
    t = "".join(c for c in t if unicodedata.category(c) != "Mn")
    t = re.sub(r"[^a-z0-9]+", "_", t).strip("_")
    return t


def add(family, name, level, source, region=None, animal=None, prefix=None):
    base = (prefix or family) + "_" + slug(name)
    i = base
    n = 2
    while i in ids:
        i = f"{base}_{n}"
        n += 1
    ids.add(i)
    rows.append((i, family, max(1, min(8, level)), name, source, region, animal))


def elision(name):
    """« de épicéa » -> « d'épicéa », « d'hérisson » -> « de hérisson ». Appliqué aux noms seulement, à l'écriture :
    les identifiants sont calculés avant et ne changent jamais."""
    name = re.sub(r"\b([Dd])e (?=[aàâeéèêiîoôuûœ]|huître)", r"\1'", name)
    return re.sub(r"\b([Dd])'(?=(?:hérisson|héron|hibou|hêtre|hareng|haricot|homard)\b)", r"\1e ", name)


def lvl_from_index(i, n):
    return 1 + (i * 8) // n


# ---------- Bois : arbres x régions (bois brut + planche) + bois enchantés ----------
TREES = ["chêne", "frêne", "bouleau", "épicéa", "saule", "orme", "hêtre", "if", "cèdre", "noyer", "érable", "pin", "peuplier", "tilleul", "mélèze", "charme"]
for r in REGIONS:
    for t in TREES:
        lv = RLEVEL[r]
        add("bois", f"Bois de {t} {RNAME[r][0]}", lv, "coupe", r, prefix="bois")
        add("planche", f"Planche de {t} {RNAME[r][0]}", lv + 1, "transfo", r, prefix="planche")
    for t in TREES[:6]:
        add("bois_enchante", f"Bois de {t} {ENCHANT[r]}", min(8, RLEVEL[r] + 1), "coupe", r, prefix="bois_ench")

# ---------- Minerais et métaux ----------
METALS = [("fer", 1), ("cuivre", 1), ("étain", 1), ("zinc", 2), ("plomb", 2), ("bronze", 2), ("argent", 3), ("nickel", 3), ("cobalt", 4), ("or", 4), ("titane", 5), ("platine", 5), ("mithril", 6), ("orichalque", 6), ("adamantite", 7), ("obsidienne", 7), ("astralium", 8), ("sang-de-dragon", 8)]
for name, lv in METALS:
    add("minerai", f"Minerai de {name}", lv, "mine", None, prefix="minerai")
    add("metal", f"Lingot de {name}", lv + 1, "transfo", None, prefix="lingot")
    add("poudre", f"Poudre de {name}", lv, "transfo", None, prefix="poudre")
ALLOYS = ["acier", "acier trempé", "laiton", "électrum", "acier noir", "acier runique", "alliage d'aube", "alliage de braise"]
for i, a in enumerate(ALLOYS):
    add("metal", f"Lingot d'{a}" if a[0] in "aeiou" else f"Lingot de {a}", lvl_from_index(i, len(ALLOYS)), "transfo", None, prefix="lingot")

# ---------- Pierres, gemmes ----------
STONES = ["granit", "marbre", "ardoise", "calcaire", "basalte", "grès", "schiste", "quartz", "silex", "obsidienne noire", "pierre-ponce", "tuf", "porphyre", "gneiss", "albâtre", "pierre de lune", "pierre de lave", "pierre de sel", "pierre de brume", "pierre runique"]
for i, s in enumerate(STONES):
    add("pierre", f"Bloc de {s}", lvl_from_index(i, len(STONES)), "mine", None, prefix="pierre")
GEMS = ["améthyste", "rubis", "saphir", "émeraude", "topaze", "opale", "jade", "grenat", "onyx", "turquoise", "lapis-lazuli", "citrine", "péridot", "diamant", "aigue-marine", "œil-de-tigre", "corail", "ambre", "perle", "cristal de roche", "cristal de givre", "cristal de braise", "cristal d'ombre", "cristal de foudre"]
for i, g in enumerate(GEMS):
    lv = lvl_from_index(i, len(GEMS))
    add("gemme", f"{g[0].upper()}{g[1:]} brut" if g[0] not in "aeiouéœ" else f"{g[0].upper()}{g[1:]} brute", lv, "mine", None, prefix="gemme")
    add("gemme", f"{g[0].upper()}{g[1:]} taillé" if g[0] not in "aeiouéœ" else f"{g[0].upper()}{g[1:]} taillée", lv + 1, "transfo", None, prefix="gemme_taillee")

# ---------- Herbes, fleurs, champignons (par région : variante locale) ----------
HERBS = ["sauge", "menthe", "thym", "romarin", "camomille", "valériane", "achillée", "plantain", "ortie", "millepertuis", "consoude", "bardane", "gentiane", "arnica", "lavande", "mélisse", "verveine", "reine-des-prés", "pissenlit", "trèfle", "fougère", "ail des ours", "belladone", "digitale", "aconit", "mandragore", "lotus", "sang-de-dragon (herbe)", "mousse luisante", "lichen des cimes"]
for i, h in enumerate(HERBS):
    r = REGIONS[i % len(REGIONS)]
    add("herbe", f"{h[0].upper()}{h[1:]} {RNAME[r][0]}", RLEVEL[r], "cueillette", r, prefix="herbe")
    r2 = REGIONS[(i * 4 + 3) % len(REGIONS)]
    if r2 != r:
        add("herbe", f"{h[0].upper()}{h[1:]} {RNAME[r2][0]}", RLEVEL[r2], "cueillette", r2, prefix="herbe")
FLOWERS = ["rose sauvage", "coquelicot", "bleuet", "lys", "orchidée", "iris", "tournesol", "pensée", "primevère", "violette", "jonquille", "pivoine", "chardon", "edelweiss", "fleur de sel", "fleur de givre", "fleur de cendre", "fleur de brume", "fleur lunaire", "fleur des sables"]
for i, f in enumerate(FLOWERS):
    r = REGIONS[(i * 2) % len(REGIONS)]
    add("fleur", f"{f[0].upper()}{f[1:]}", RLEVEL[r], "cueillette", r, prefix="fleur")
SHROOMS = ["cèpe", "girolle", "morille", "truffe", "chanterelle", "amanite tue-mouches", "pied-de-mouton", "trompette de la mort", "champignon luisant", "champignon des cavernes", "bolet pourpre", "oreille de brume", "champignon de cendre", "mycélium ancien", "lycoperdon", "coulemelle", "pleurote", "vesse-de-loup", "russule", "champignon cristallin"]
for i, s in enumerate(SHROOMS):
    r = REGIONS[(i * 5 + 2) % len(REGIONS)]
    add("champignon", f"{s[0].upper()}{s[1:]}", RLEVEL[r], "cueillette", r, prefix="champi")

# ---------- Agriculture ----------
CEREALS = ["blé", "orge", "avoine", "seigle", "maïs", "riz", "millet", "sarrasin", "épeautre", "sorgho"]
for i, c in enumerate(CEREALS):
    add("cereale", f"{c[0].upper()}{c[1:]}", lvl_from_index(i, len(CEREALS)), "champ", None, prefix="cereale")
    add("cereale", f"Farine de {c}", lvl_from_index(i, len(CEREALS)) + 1, "transfo", None, prefix="farine")
FIBRES = [("coton", 1), ("lin", 1), ("chanvre", 2), ("laine de mouton", 2), ("laine de chèvre", 3), ("soie sauvage", 4), ("soie d'araignée", 5), ("jute", 2), ("ramie", 3), ("laine d'yack", 4), ("fibre de brume", 6), ("fibre d'astral", 8)]
for n, lv in FIBRES:
    add("fibre", f"{n[0].upper()}{n[1:]} brut" if n[0] not in "aeiou" else f"{n[0].upper()}{n[1:]} brute", lv, "champ" if n in ("coton", "lin", "chanvre", "jute", "ramie") else "chasse", None, prefix="fibre")
    add("tissu", f"Fil de {n}" if n[0] not in "aeiou" else f"Fil d'{n}", lv + 1, "transfo", None, prefix="fil")
    add("tissu", f"Tissu de {n}" if n[0] not in "aeiou" else f"Tissu d'{n}", lv + 1, "transfo", None, prefix="tissu")
VEGS = ["carotte", "navet", "poireau", "oignon", "ail", "chou", "betterave", "radis", "courge", "potiron", "pomme de terre", "panais", "céleri", "haricot", "pois", "lentille", "fève", "aubergine", "poivron", "tomate", "concombre", "épinard", "laitue", "artichaut", "asperge", "fenouil", "topinambour", "patate douce", "salsifis", "rutabaga"]
for i, v in enumerate(VEGS):
    add("legume", f"{v[0].upper()}{v[1:]}", lvl_from_index(i, len(VEGS)) if i < 24 else 2, "champ", None, prefix="legume")
FRUITS = ["pomme", "poire", "prune", "cerise", "pêche", "abricot", "raisin", "figue", "datte", "orange", "citron", "grenade", "mûre", "framboise", "myrtille", "fraise", "groseille", "cassis", "noix", "noisette", "châtaigne", "amande", "baie de genièvre", "baie de sureau", "églantine", "mirabelle", "coing", "melon", "pastèque", "kaki"]
for i, f in enumerate(FRUITS):
    r = REGIONS[i % len(REGIONS)]
    add("fruit", f"{f[0].upper()}{f[1:]} {RNAME[r][0]}", RLEVEL[r], "cueillette" if i % 3 else "champ", r, prefix="fruit")
SPICES = ["sel gris", "poivre noir", "cannelle", "clou de girofle", "safran", "muscade", "gingembre", "piment", "paprika", "curcuma", "vanille", "cardamome", "anis étoilé", "coriandre", "cumin", "moutarde", "sel rose", "sel de roche", "sucre brun", "sucre de canne", "miel sauvage", "miel de montagne", "sirop d'érable", "vinaigre", "huile d'olive", "huile de noix", "beurre", "crème", "lait", "œufs", "fromage frais", "fromage affiné"]
for i, s in enumerate(SPICES):
    add("condiment", f"{s[0].upper()}{s[1:]}", lvl_from_index(i, len(SPICES)), "commerce" if i % 2 else "champ", None, prefix="cond")

# ---------- Faune : viande, peaux, os, griffes... ----------
# (nom, article, niveau, régions d'habitat ou None = partout, type : bete / oiseau / poisson / reptile)
ANIMALS = [
    ("sanglier", 10, "bete"), ("cerf", 12, "bete"), ("biche", 11, "bete"), ("lapin", 10, "bete"), ("lièvre", 10, "bete"), ("renard roux", 12, "bete"),
    ("loup gris", 14, "bete"), ("ours brun", 20, "bete"), ("blaireau", 12, "bete"), ("chèvre sauvage", 13, "bete"), ("mouflon", 15, "bete"), ("bouquetin", 17, "bete"),
    ("daim", 13, "bete"), ("élan", 18, "bete"), ("bison", 19, "bete"), ("aurochs", 21, "bete"), ("mouton sauvage", 11, "bete"), ("cheval sauvage", 16, "bete"),
    ("écureuil", 10, "bete"), ("belette", 10, "bete"), ("hérisson", 10, "bete"), ("putois", 11, "bete"), ("lynx", 18, "bete"), ("puma", 22, "bete"),
    ("faisan", 10, "oiseau"), ("perdrix", 10, "oiseau"), ("canard colvert", 10, "oiseau"), ("oie sauvage", 11, "oiseau"), ("corbeau", 11, "oiseau"), ("buse", 15, "oiseau"),
    ("faucon", 17, "oiseau"), ("aigle", 22, "oiseau"), ("hibou", 14, "oiseau"), ("pigeon ramier", 10, "oiseau"), ("héron cendré", 13, "oiseau"), ("mouette", 10, "oiseau"),
    ("dinde sauvage", 12, "oiseau"), ("grue", 16, "oiseau"), ("vautour", 20, "oiseau"), ("cigogne", 15, "oiseau"),
]
ANIMAL_LV = lambda lv: max(1, min(8, (lv - 8) // 3 + 1))
for name, lv, kind in ANIMALS:
    L = ANIMAL_LV(lv)
    cap = name[0].upper() + name[1:]
    add("viande", f"Viande de {name}" if name[0] not in "aeiouéèh" else f"Viande d'{name}", L, "chasse", None, name, prefix="viande")
    if kind == "bete":
        add("cuir", f"Peau de {name}" if name[0] not in "aeiouéèh" else f"Peau d'{name}", L, "chasse", None, name, prefix="peau")
        add("cuir", f"Cuir de {name}" if name[0] not in "aeiouéèh" else f"Cuir d'{name}", L + 1, "transfo", None, name, prefix="cuir")
        add("fourrure", f"Fourrure de {name}" if name[0] not in "aeiouéèh" else f"Fourrure d'{name}", L, "chasse", None, name, prefix="fourrure")
        add("os", f"Os de {name}" if name[0] not in "aeiouéèh" else f"Os d'{name}", L, "chasse", None, name, prefix="os")
        add("griffe", f"Croc de {name}" if name[0] not in "aeiouéèh" else f"Croc d'{name}", L, "chasse", None, name, prefix="croc")
    else:
        add("plume", f"Plume de {name}" if name[0] not in "aeiouéèh" else f"Plume d'{name}", L, "chasse", None, name, prefix="plume")
        add("griffe", f"Griffe de {name}" if name[0] not in "aeiouéèh" else f"Griffe d'{name}", L, "chasse", None, name, prefix="griffe")
        add("griffe", f"Bec de {name}" if name[0] not in "aeiouéèh" else f"Bec d'{name}", L, "chasse", None, name, prefix="bec")
        add("os", f"Os d'oiseau ({name})", L, "chasse", None, name, prefix="os_oiseau")
SPECIAL_ANIMAL = ["bois de cerf", "corne de bouquetin", "corne de bison", "défense de sanglier", "ramure d'élan", "crinière de cheval", "queue de renard", "œuf de faisan", "œuf d'aigle", "foie gras sauvage", "graisse animale", "moelle", "nerf de cerf", "tendon d'ours", "vessie de sanglier", "sang frais", "boyau", "suif", "plume de paon", "plume de faucon dorée"]
for i, s in enumerate(SPECIAL_ANIMAL):
    add("trophee", f"{s[0].upper()}{s[1:]}", lvl_from_index(i, len(SPECIAL_ANIMAL)), "chasse", None, None, prefix="trophee")
FISH = ["gardon", "carpe", "brochet", "truite", "saumon", "perche", "anguille", "sardine", "hareng", "maquereau", "thon", "morue", "bar", "dorade", "sole", "raie", "esturgeon", "silure", "tanche", "lamproie", "crabe", "homard", "crevette", "moule", "huître", "calmar", "poulpe", "méduse", "algue", "perle d'huître"]
for i, f in enumerate(FISH):
    add("poisson", f"{f[0].upper()}{f[1:]}", lvl_from_index(i, len(FISH)), "peche", None, None, prefix="poisson")

# ---------- Matériaux de monstres (selon la silhouette) ----------
MONSTER = {
    "slime": ["Gelée verte", "Gelée acide", "Noyau gélatineux", "Mucus", "Gelée de givre", "Gelée ardente", "Perle visqueuse"],
    "carapace": ["Carapace", "Pince de crabe", "Écaille chitineuse", "Mandibule", "Antenne", "Plaque de coquille", "Chitine polie"],
    "golem": ["Éclat de golem", "Cœur de pierre", "Noyau runique", "Poussière de roche", "Mousse minérale", "Cristal de golem", "Fragment d'ancien"],
    "humanoide": ["Haillon", "Lame ébréchée", "Insigne de bandit", "Bourse trouée", "Parchemin froissé", "Talisman usé", "Fiole vide", "Bague terne"],
    "serpent": ["Écaille de serpent", "Venin", "Croc venimeux", "Peau de serpent", "Œuf de serpent", "Mue de serpent", "Glande à venin"],
    "spectre": ["Ectoplasme", "Voile spectral", "Essence d'âme", "Larme de fantôme", "Brume figée", "Chaîne fantôme", "Poussière d'ombre"],
    "volant": ["Aile membraneuse", "Plume vive", "Duvet", "Griffe de rapace", "Œil de chauve-souris", "Poussière d'aile", "Bec acéré"],
    "bete": ["Griffe", "Croc", "Poil rêche", "Bave", "Peau tannable", "Os de bête", "Queue touffue", "Œil de bête"],
}
for sil, names in MONSTER.items():
    for j, n in enumerate(names):
        for lv in (1, 3, 5, 7):
            add("monstre", f"{n} ({['commun', 'robuste', 'rare', 'ancien'][(lv - 1) // 2]})", lv, "monstre", None, sil, prefix=f"mst_{sil}")

# ---------- Essences et réactifs ----------
ELEMENTS = ["feu", "givre", "foudre", "terre", "eau", "vent", "lumière", "ombre", "nature", "arcane", "sang", "poison"]
for i, e in enumerate(ELEMENTS):
    for k, (grade, lv) in enumerate([("mineure", 1), ("pure", 3), ("majeure", 5), ("ancienne", 7)]):
        add("essence", f"Essence {grade} de {e}", lv, "monstre", None, None, prefix="essence")
    add("essence", f"Cœur élémentaire de {e}", 6, "coffre", None, None, prefix="coeur")
REAGENTS = ["acide", "alcool pur", "sel de mercure", "soufre", "salpêtre", "charbon actif", "cire d'abeille", "résine de pin", "résine d'ambre", "sève d'érable", "sève rouge", "latex", "goudron", "huile de lin", "huile de poisson", "colle d'os", "gomme arabique", "sable fin", "verre brut", "argile", "kaolin", "cendre fine", "tourbe", "guano", "ocre", "indigo", "garance", "gaude", "pastel", "cochenille"]
for i, r in enumerate(REAGENTS):
    add("reactif", f"{r[0].upper()}{r[1:]}", lvl_from_index(i, len(REAGENTS)), "cueillette" if i % 2 else "commerce", None, None, prefix="reactif")

os.makedirs(os.path.dirname(OUT), exist_ok=True)
with open(OUT, "w", encoding="utf-8") as f:
    f.write("--!strict\n-- GÉNÉRÉ par tools/gen/gen_materials.py : ne pas modifier à la main.\n")
    f.write("-- Colonnes : id, famille, niveau (1 à 8), nom, source, région, animal ou silhouette.\n\n")
    f.write("export type Row = { any }\n\nlocal rows: { Row } = {\n")
    for i, fam, lv, name, src, reg, an in rows:
        extra = f', "{reg}"' if reg else ", false"
        extra += f', "{an}"' if an else ", false"
        n = elision(name).replace('"', '\\"')
        f.write(f'\t{{ "{i}", "{fam}", {lv}, "{n}", "{src}"{extra} }},\n')
    f.write("}\n\nreturn rows\n")
print(len(rows), "matériaux;", len({r[1] for r in rows}), "familles")
