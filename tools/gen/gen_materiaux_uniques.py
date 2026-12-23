#!/usr/bin/env python3
"""Branche dans le jeu le contenu des matériaux (tools/gen/contenu).

Lit     contenu/monstres/*.json (drops uniques), contenu/existants.json (fiches des matériaux déjà là,
        avec la façon réaliste de les trouver ; la description générale vient de la famille).
Écrit   src/shared/data/MaterialDrops.lua   nouveaux matériaux et table espèce -> drops
        src/shared/data/MaterialStats.lua   fiche de TOUS les matériaux (et noms corrigés)
        src/shared/data/MaterialLore.lua    descriptions
        src/shared/data/MaterialRecipes.lua une recette par nouveau matériau
        src/shared/data/MaterialIcons.lua   seulement s'il n'existe pas (rempli après l'envoi des images)
Un module de plus de 190 000 caractères est découpé (Nom1.lua, Nom2.lua...). Aucun id existant ne change.
Usage : python3 tools/gen/gen_materiaux_uniques.py [--existants chemin.json]
Relancer après toute modification du contenu, de MaterialCatalog ou des recettes (gen_materials, gen_recipes).

VALEUR en Écus d'un matériau = 6 x niveau (1 à 8) x RARITY_VALUE[rareté] x FAMILY_VALUE[famille],
6 étant CraftingData.materialBaseValue ; le produit d'une recette est ensuite plafonné à la valeur de ses
ingrédients (aucune fabrication ne crée de valeur).

RARETÉ des drops (boss exceptés), mise en cohérence avec la chance EN JEU (BANDS) : commun >= 0,08 ;
rare 0,04 à 0,30 ; épique 0,01 à 0,15 ; légendaire <= 0,05. Hors de sa bande, le matériau glisse d'un cran.
La chance des monstres ordinaires est celle du contenu x MONSTER_SCALE (quantité moyenne par monstre
proche de l'ancienne, voir shared/logic/CreatureLoot).
"""
import collections, json, math, pathlib, re, sys, zlib

R = pathlib.Path(__file__).resolve().parents[2]
C = R / "tools/gen/contenu"
DATA = R / "src/shared/data"
LIMIT = 190_000
BASE_VALUE = 6
MONSTER_SCALE = 0.70
RARITIES = ["commun", "rare", "epique", "legendaire"]
BANDS = {"commun": (0.08, 1.0), "rare": (0.04, 0.30), "epique": (0.01, 0.15), "legendaire": (0.0, 0.05)}
RARITY_VALUE = {"commun": 1, "rare": 1.8, "epique": 3.5, "legendaire": 10}
FAMILY_VALUE = {
    "planche": 1.1, "tissu": 1.1, "cuir": 1.1, "poudre": 1.1, "reactif": 1.1, "monstre": 1.1,
    "metal": 1.3, "bois_enchante": 1.3, "gemme": 1.4, "essence": 1.5, "trophee": 1.6,
}  # les autres familles valent 1
STATS = ["durete", "tranchant", "souplesse", "conduction", "vitalite"]
ELEMENTS = {"feu", "givre", "foudre", "terre", "eau", "vent", "lumiere", "ombre", "nature", "arcane", "sang", "poison"}
USAGES = {"forge", "couture", "tannerie", "alchimie", "cuisine", "enchantement", "decoration", "commerce"}
# famille -> (description, usage)
FAMILY = {
    "bois": ("Un bois brut, encore couvert d'écorce.", "Se scie en planches et sert aux manches, arcs et bâtons."),
    "planche": ("Une planche rabotée, prête à l'emploi.", "Entre dans la forge des arcs, bâtons, manches et charpentes."),
    "bois_enchante": ("Un bois imprégné de magie, qui murmure au toucher.", "Donne des bâtons et arcs plus riches en puissance ; apprécié des alchimistes."),
    "minerai": ("Une roche chargée de métal.", "Se fond en lingot à la forge."),
    "metal": ("Un lingot de métal fondu et coulé.", "Base des lames, masses, fléaux et plaques d'armure."),
    "poudre": ("Une poudre fine, aux reflets étranges.", "Sert aux potions, aux teintures et aux alliages."),
    "pierre": ("Une pierre taillée dans la roche vive.", "Utile aux fondations, aux meules et à certains alliages."),
    "gemme": ("Une gemme brillante, au cœur limpide.", "Se taille pour sertir les armes et relever la rareté d'un objet forgé."),
    "herbe": ("Une herbe aux vertus connues des herboristes.", "Se broie pour les potions et les soins."),
    "fleur": ("Une fleur délicate au parfum entêtant.", "Sert aux potions, aux teintures et aux parfums."),
    "champignon": ("Un champignon des sous-bois humides.", "Entre dans les ragoûts et les potions."),
    "cereale": ("Un grain doré, base de la table de Valdrenne.", "Se moud en farine pour le pain et les pâtisseries."),
    "fibre": ("Une fibre souple, à filer.", "Se file en fil, puis se tisse en tissu."),
    "tissu": ("Un tissu solide, tissé à la main.", "Sert aux robes, capuches et sandales d'armure légère."),
    "legume": ("Un légume frais du potager.", "Se cuisine en plats qui rendent de la vie."),
    "fruit": ("Un fruit mûr, sucré et juteux.", "Se mange cru, en tarte ou se presse en élixir."),
    "condiment": ("Un assaisonnement qui relève tous les plats.", "Améliore les plats et certaines potions."),
    "viande": ("Une pièce de viande, à cuire avant de la manger.", "Se cuisine en plats consistants qui rendent de la vie."),
    "cuir": ("Un cuir tanné, souple et résistant.", "Sert aux coiffes, vestes et bottes d'armure intermédiaire."),
    "fourrure": ("Une fourrure épaisse, chaude au toucher.", "Sert aux vêtements et aux doublures d'armure."),
    "os": ("Un os solide, nettoyé et poli.", "Se travaille en armes, ornements et poudres alchimiques."),
    "griffe": ("Une griffe acérée, arrachée à une bête.", "Sert aux ornements, aux dagues et aux potions de force."),
    "plume": ("Une plume légère aux belles couleurs.", "Garnit les flèches et décore les coiffes."),
    "trophee": ("Un trophée rare, preuve d'une chasse héroïque.", "Se vend cher ou se transforme en objet d'exception."),
    "poisson": ("Un poisson frais, aux écailles luisantes.", "Se cuisine en plats qui rendent de la vie."),
    "monstre": ("Une dépouille de monstre, étrange et encore chaude.", "Sert à l'alchimie et à la forge des objets d'exception."),
    "essence": ("Une essence concentrée, pleine de pouvoir.", "Relève la rareté d'un objet forgé et nourrit les potions."),
    "reactif": ("Un réactif volatil, à manier avec précaution.", "Base des potions et des élixirs."),
}
TIER = ["commun et facile à trouver", "courant dans sa région", "assez recherché", "de bonne qualité",
        "de qualité supérieure", "rare dans ces contrées", "très recherché", "d'une qualité exceptionnelle"]
# Niveau de matériau d'une zone (GatherData.regionLevel).
REGION_LEVEL = {"rives": 1, "champs_de_sel": 2, "sylve_grise": 3, "brume_noire": 4, "col_noir": 5,
                "sablerune": 6, "couronne_blanche": 7, "cendres_vives": 8, "antique_couronne": 8}
GATHER = {"mine": {"minerai", "pierre", "gemme"}, "coupe": {"bois", "bois_enchante"},
          "cueillette": {"herbe", "fleur", "fruit", "reactif", "champignon"},
          "champ": {"cereale", "fibre", "legume", "condiment", "fruit"}}
ANIMAL_FAMILIES = {"viande", "cuir", "fourrure", "os", "griffe", "plume", "trophee"}  # LootService.ANIMAL_CHANCE


def die(message):
    sys.exit("gen_materiaux_uniques : " + message)


def load_json(path):
    if not path.exists():
        die(f"fichier manquant : {path}. Rien n'a été écrit.")
    try:
        data = json.loads(path.read_text(encoding="utf-8"))
    except (json.JSONDecodeError, UnicodeDecodeError) as error:
        die(f"JSON fautif dans {path} : {error}. Rien n'a été écrit.")
    if not isinstance(data, list):
        die(f"{path} : une liste de matériaux est attendue")
    return data


def read(name):
    return (DATA / name).read_text(encoding="utf-8")


def check(entry, where, keys, text="description"):
    missing = [k for k in keys if k not in entry]
    if missing:
        die(f"{where} {entry.get('id', '?')} : champs absents {missing}")
    who = f"{where} {entry['id']}"
    if entry["rarete"] not in RARITIES:
        die(f"{who} : rareté inconnue {entry['rarete']!r}")
    if entry.get("element") not in ELEMENTS | {None}:
        die(f"{who} : élément inconnu {entry.get('element')!r}")
    if set(entry["stats"]) != set(STATS) or not all(0 <= v <= 100 for v in entry["stats"].values()):
        die(f"{who} : stats invalides (les 5, de 0 à 100)")
    if not entry["usages"] or not set(entry["usages"]) <= USAGES:
        die(f"{who} : usages invalides {entry['usages']}")
    if not 25 <= len(entry[text]) <= 220:
        die(f"{who} : {text} de {len(entry[text])} caractères (25 à 220)")
    if not 0 < len(entry["nom"]) <= 60:
        die(f"{who} : nom vide ou trop long")
    if not 0 <= entry["poids"] <= 1000:
        die(f"{who} : poids invalide")


def coherent(rarity, chance):
    for _ in range(len(RARITIES)):
        low, high = BANDS[rarity]
        step = 1 if chance < low else -1 if chance > high else 0
        if step == 0:
            break
        rarity = RARITIES[min(3, max(0, RARITIES.index(rarity) + step))]
    return rarity


def lua(value):
    if isinstance(value, str):
        return '"' + value.replace("\\", "\\\\").replace('"', '\\"').replace("\n", " ") + '"'
    if isinstance(value, float) and value == int(value):
        value = int(value)
    return str(value)


def chunks(lines, budget):
    out, size = [[]], 0
    for line in lines:
        if size + len(line.encode()) + 1 > budget and out[-1]:
            out.append([])
            size = 0
        out[-1].append(line)
        size += len(line.encode()) + 1
    return out


def write_module(name, comment, lines, keyed):
    """Table Luau (liste, ou dictionnaire si `keyed`), découpée sous LIMIT caractères."""
    head = f"--!nocheck\n-- GÉNÉRÉ par tools/gen/gen_materiaux_uniques.py : ne pas modifier à la main.\n-- {comment}\n"
    parts = chunks(lines, LIMIT - 2000)
    for old in DATA.glob(name + "[0-9].lua"):
        old.unlink()
    body = lambda p: head + "\n-- stylua: ignore\nreturn {\n" + "\n".join(p) + "\n}\n"
    if len(parts) == 1:
        (DATA / f"{name}.lua").write_text(body(parts[0]), encoding="utf-8")
        return
    for i, part in enumerate(parts, 1):
        (DATA / f"{name}{i}.lua").write_text(body(part), encoding="utf-8")
    names = ", ".join(f'require("./{name}{i}")' for i in range(1, len(parts) + 1))
    merge = "out[key] = value" if keyed else "table.insert(out, value)"
    (DATA / f"{name}.lua").write_text(
        head + f"\n-- stylua: ignore\nlocal parts = {{ {names} }}\nlocal out = {{}}\nfor _, part in parts do\n\tfor {'key, value' if keyed else '_, value'} in part do\n"
        f"\t\t{merge}\n\tend\nend\n\nreturn out\n", encoding="utf-8")


# ---------- Données du jeu ----------
def game_data():
    q = r'"((?:[^"\\]|\\.)*)"'
    materials = {}
    base = read("MaterialData.lua")
    for i, family, level in re.findall(r'\{ id = "(\w+)", family = "(\w+)", level = (\d+) \}', base):
        materials[i] = dict(id=i, family=family, level=int(level), source=None, region=None, animal=None)
    strings = read("Strings.lua")
    for i, m in materials.items():
        found = re.search(rf'material_{i} = {q}', strings)
        m["name"] = found.group(1) if found else i
    row = rf'\{{\s*"(\w+)",\s*"(\w+)",\s*(\d+),\s*{q},\s*"(\w+)",\s*(false|{q}),\s*(false|{q}),?\s*\}}'
    for i, family, level, name, source, region, _, animal, _ in re.findall(row, read("MaterialCatalog.lua")):
        materials[i] = dict(id=i, family=family, level=int(level), name=name, source=source,
                            region=None if region == "false" else region.strip('"'),
                            animal=None if animal == "false" else animal.strip('"'))
    recipes = []  # (station, [(matériau, nombre)], genre, sortie, nombre)
    catalog = read("CraftRecipeCatalog.lua")
    for station, inputs, kind, out, count in re.findall(
            r'\{\s*"\w+",\s*"(\w+)",\s*\d+,\s*\{((?:\s*\{[^{}]*\},?)+)\s*\},\s*"(\w+)",\s*"(\w+)",\s*(\d+)', catalog):
        recipes.append((station, [(a, int(b)) for a, b in re.findall(r'"(\w+)",\s*(\d+)', inputs)], kind, out, int(count)))
    for block in re.split(r'id = "c_', read("CraftRecipeData.lua"))[1:]:
        station = re.search(r'station = "(\w+)"', block).group(1)
        inputs = [(a, int(b)) for a, b in re.findall(r'material = "(\w+)", count = (\d+)', block)]
        kind, out, count = re.search(r'output = \{ kind = "(\w+)", id = "(\w+)", count = (\d+)', block).groups()
        recipes.append((station, inputs, kind, out, int(count)))
    prices = {i: int(p) for i, p in re.findall(r'id = "(\w+)", effect = "\w+".*?price = (\d+)', read("ConsumableData.lua"))}
    for i, p in re.findall(rf'\{{\s*"(\w+)",\s*"(?:[^"\\]|\\.)*",\s*[\d.]+,\s*\d+,\s*(\d+)', read("ConsumableCatalog.lua")):
        prices[i] = int(p)
    animals = set(re.findall(r'animal = "([^"]+)"', read("WildlifeData.lua")))
    bosses, last = collections.defaultdict(list), None
    for line in read("Bestiary.lua").splitlines():
        found = re.search(r'\bid = "(\w+)"', line)
        if found:
            last = found.group(1)
        found = re.search(r'material = "(\w+)"', line)
        if found:
            bosses[found.group(1)].append(last)
    return materials, recipes, prices, animals, bosses


def make_recipe(drop, value, by_id, recipes, prices):
    """Une recette à un ingrédient : (station, nombre, genre, sortie). Sortie existante du même métier,
    de valeur comprise si possible entre 1,5 et 3,5 fois l'ingrédient, jamais plus que ce qui est consommé."""
    def made(station, family=None):
        return {(station, "material", out) for s, _, kind, out, _ in recipes
                if kind == "material" and s == station and by_id[out]["family"] == family}

    def brews(station):
        return {(station, "consumable", out) for s, _, kind, out, _ in recipes if kind == "consumable" and s == station}

    def existing(station, ids):
        return {(station, "material", i) for i in ids if i in by_id}

    element = {"lumiere": "lumiere"}.get(drop.get("element"), drop.get("element"))
    essences = existing("alchimie", [f"essence_essence_{g}_de_{element}" for g in ("mineure", "pure", "majeure", "ancienne")])
    glue = existing("etabli", ["reactif_colle_d_os"])
    family = drop["famille"]
    options = {
        "cuir": lambda: made("tannerie", "cuir"),
        "fourrure": lambda: made("tannerie", "tissu"),
        "tissu": lambda: made("tannerie", "tissu"),
        "plume": lambda: made("tannerie", "tissu"),
        "os": lambda: glue | brews("alchimie"),
        "griffe": lambda: glue | brews("alchimie"),
        "viande": lambda: brews("cuisine"),
        "poisson": lambda: brews("cuisine"),
        "herbe": lambda: brews("alchimie"),
        "reactif": lambda: brews("alchimie"),
        "gemme": lambda: made("etabli", "gemme"),
        "metal": lambda: made("fonderie", "metal"),
        "minerai": lambda: made("fonderie", "metal"),
        "pierre": lambda: made("fonderie", "poudre") or existing("fonderie", [i for i in by_id if i.startswith("poudre_")]),
        "bois": lambda: made("etabli", "planche"),
    }.get(family, lambda: essences | brews("alchimie"))()
    if not options:
        options = brews("alchimie")
    worth = lambda o: by_id[o[2]]["value"] if o[1] == "material" else prices[o[2]]
    ordered = sorted(options)
    good = [o for o in ordered if 1.5 * value <= worth(o) <= 3.5 * value]
    if not good:
        cheap = [o for o in ordered if worth(o) <= 5 * value] or [min(ordered, key=worth)]
        best = max(worth(o) for o in cheap)
        good = [o for o in cheap if worth(o) == best]
    station, kind, out = good[zlib.crc32(drop["id"].encode()) % len(good)]
    return station, max(1, math.ceil(worth((station, kind, out)) / value)), kind, out


def main():
    args = sys.argv[1:]
    existing_path = pathlib.Path(args[args.index("--existants") + 1]) if "--existants" in args else C / "existants.json"
    species = {e["id"]: e for e in load_json(C / "especes.json")}
    wanted = sorted({e["fichier"] for e in species.values() if e["genre"] != "faune"})
    absent = [str(p) for p in [C / "monstres" / f"{f}.json" for f in wanted] + [existing_path] if not p.exists()]
    if absent:
        die("fichier(s) manquant(s), rien n'a été écrit : " + ", ".join(absent))
    materials, recipes, prices, animals, boss_loot = game_data()

    # ---------- Nouveaux matériaux ----------
    drops, seen = [], set()
    for zone in wanted:
        path = C / "monstres" / f"{zone}.json"
        for m in load_json(path):
            check(m, path.name, "id espece nom famille rarete chance min max stats poids description usages".split())
            sp = species.get(m["espece"])
            if sp is None or sp["genre"] == "faune":
                die(f"{path.name} {m['id']} : espèce inconnue {m['espece']!r}")
            if not re.fullmatch(rf"drop_{m['espece']}_[a-z0-9_]+", m["id"]) or m["id"] in seen or m["id"] in materials:
                die(f"{path.name} {m['id']} : identifiant mal formé ou déjà pris")
            if not (0 < m["chance"] <= 1 and 1 <= m["min"] <= m["max"] <= 5):
                die(f"{path.name} {m['id']} : chance ou quantité invalide")
            seen.add(m["id"])
            boss = sp["genre"] == "boss"
            m["boss"], m["region"], m["level"] = boss, sp["fichier"], REGION_LEVEL[sp["fichier"]]
            m["chance"] = m["chance"] if boss else round(m["chance"] * MONSTER_SCALE, 4)
            m["rarete"] = m["rarete"] if boss else coherent(m["rarete"], m["chance"])
            drops.append(m)
    for i, sp in species.items():
        need = {"monstre": 3, "boss": 7}.get(sp["genre"])
        if need and sum(m["espece"] == i for m in drops) < need:
            die(f"{i} : moins de {need} drops")

    # ---------- Fiches des matériaux existants ----------
    sheets = {}
    for m in load_json(existing_path):
        check(m, existing_path.name, "id nom rarete stats poids provenance usages".split(), "provenance")
        if m["id"] in sheets or m["id"] not in materials:
            die(f"{existing_path.name} {m['id']} : identifiant en double ou inconnu (les id ne changent pas)")
        sheets[m["id"]] = m
    lacking = sorted(set(materials) - set(sheets))
    if lacking:
        die(f"{existing_path.name} : {len(lacking)} matériaux sans fiche, par exemple {lacking[:5]}")

    by_id = {}
    for i, m in materials.items():
        # La fiche d'un matériau existant donne la façon de le trouver ; la description l'enveloppe.
        kind, use = FAMILY.get(m["family"], ("Un matériau de Valdrenne.", "Sert à l'artisanat."))
        parts = [f"{sheets[i]['nom']}. {kind}", sheets[i]["provenance"], f"Niveau {m['level']} : {TIER[m['level'] - 1]}.", use]
        by_id[i] = dict(m, sheet=dict(sheets[i], description=" ".join(parts)), boss=False)
    for m in drops:
        by_id[m["id"]] = dict(id=m["id"], family=m["famille"], level=m["level"], sheet=m, boss=m["boss"], source="creature")
    names = collections.Counter(m["sheet"]["nom"].lower() for m in by_id.values())
    twice = [n for n, c in names.items() if c > 1]
    if twice:
        die(f"noms en double : {twice[:10]}")

    # ---------- Valeurs ----------
    for m in by_id.values():
        m["value"] = max(1, round(BASE_VALUE * m["level"] * RARITY_VALUE[m["sheet"]["rarete"]]
                                  * FAMILY_VALUE.get(m["family"], 1)))
    changed = True
    while changed:
        changed = False
        for _, inputs, kind, out, count in recipes:
            if kind == "material":
                cap = sum(by_id[a]["value"] * n for a, n in inputs) // count
                if by_id[out]["value"] > cap:
                    by_id[out]["value"], changed = max(1, cap), True

    new_recipes = []
    for m in drops:
        station, count, kind, out = make_recipe(m, by_id[m["id"]]["value"], by_id, recipes, prices)
        new_recipes.append((f"r_{m['id']}", station, 1 + 6 * (m["level"] - 1), m["id"], count, kind, out))

    # ---------- Provenance : uniquement des sources qui existent en jeu ----------
    made = {out for _, _, kind, out, _ in recipes if kind == "material"} | {r[6] for r in new_recipes if r[5] == "material"}
    orphans = collections.Counter()
    for i, m in by_id.items():
        codes, source = [], m.get("source")
        if source == "creature":
            codes.append(("boss:" if m["boss"] else "creature:") + m["sheet"]["espece"])
        elif source in GATHER and m["family"] in GATHER[source]:
            codes.append(source)
        elif source == "chasse" and m["animal"] in animals and m["family"] in ANIMAL_FAMILIES:
            codes.append("chasse:" + m["animal"])
        elif source == "monstre":
            codes.append("silhouette:" + m["animal"] if m["animal"] else "essence")
        codes += ["boss:" + b for b in boss_loot.get(i, [])]
        if i in made:
            codes.append("atelier")
        if source not in ("creature", "coffre"):
            # Pêche, commerce, trophées, fibres et gibier absent du jeu : vendus au comptoir des marchands.
            if not codes:
                codes.append("boutique")
                orphans[f"{source or 'origine'}/{m['family']}"] += 1
            elif source == "commerce":
                codes.append("boutique")
        if not m["boss"]:
            codes.append("coffre")
        m["provenance"] = codes

    # ---------- Écriture ----------
    order = sorted(drops, key=lambda m: m["id"])
    rows = [f"\t\t{{{lua(m['id'])},{lua(m['famille'])},{m['level']},{lua(m['nom'])},{lua(m['region'])},"
            f"{lua(m['espece'])},{'true' if m['boss'] else 'false'}}}," for m in order]
    per = collections.defaultdict(list)
    for m in order:
        per[m["espece"]].append(f"{{{lua(m['id'])},{lua(m['chance'])},{m['min']},{m['max']}}}")
    write_module("MaterialDropRows", "Nouveaux matériaux : id, famille, niveau, nom, région, espèce, boss.", rows, False)
    write_module("MaterialDropTable", "espèce -> { {matériau, chance, min, max}, ... } (chances en jeu).",
                 [f"\t{k} = {{{','.join(v)}}}," for k, v in sorted(per.items())], True)
    (DATA / "MaterialDrops.lua").write_text(
        "--!strict\n-- GÉNÉRÉ par tools/gen/gen_materiaux_uniques.py : ne pas modifier à la main.\n"
        "-- Drops uniques des créatures : lignes des matériaux (source « creature ») et table par espèce.\n\n"
        'return {\n\trows = require("./MaterialDropRows"),\n\tbySpecies = require("./MaterialDropTable"),\n}\n',
        encoding="utf-8")

    stats = []
    for i, m in sorted(by_id.items()):
        s = m["sheet"]
        cells = [str(RARITIES.index(s["rarete"]) + 1), lua(s.get("element") or "")]
        cells += [lua(s["stats"][k]) for k in STATS]
        cells += [lua(s["poids"]), str(m["value"]), lua(",".join(s["usages"])), lua(";".join(m["provenance"]))]
        if m.get("source") != "creature" and s["nom"] != m["name"]:
            cells.append(lua(s["nom"]))
        stats.append(f'\t["{i}"]={{{",".join(cells)}}},')
    write_module("MaterialStats", "id = { rareté 1-4, élément, dureté, tranchant, souplesse, conduction, vitalité, "
                 "poids, valeur en Écus, usages, provenance, nom corrigé }.", stats, True)
    write_module("MaterialLore", "Description de chaque matériau.",
                 [f'\t["{i}"]={lua(m["sheet"]["description"])},' for i, m in sorted(by_id.items())], True)
    write_module("MaterialRecipes", "Recettes des drops : id, station, niveau, {{matériau, nombre}}, genre, sortie, nombre.",
                 [f'\t{{"{a}","{b}",{c},{{{{"{d}",{e}}}}},"{f}","{g}",1}},' for a, b, c, d, e, f, g in
                  sorted(new_recipes)], False)
    icons = DATA / "MaterialIcons.lua"
    if not icons.exists():
        icons.write_text(
            "--!strict\n-- Images d'inventaire des matériaux (planches envoyées sur Roblox). À remplir après l'envoi :\n"
            "-- planches = { \"rbxassetid://...\" } ; index[id] = { planche = n, x = pixels, y = pixels }\n"
            "-- (la forme { n, x, y } est aussi acceptée). Vide : l'interface garde le pictogramme.\n\n"
            "local MaterialIcons: { taille: number, planches: { string }, index: { [string]: any } } = {\n"
            "\ttaille = 256,\n\tplanches = {},\n\tindex = {},\n}\n\nreturn MaterialIcons\n", encoding="utf-8")

    kills = [sum(m["chance"] * (m["min"] + m["max"]) / 2 for m in drops if m["espece"] == i)
             for i, sp in species.items() if sp["genre"] == "monstre"]
    print(f"{len(drops)} nouveaux, {len(by_id)} matériaux, {len(new_recipes)} recettes")
    print("raretés des drops :", dict(collections.Counter(m["rarete"] for m in drops)))
    print(f"unités de drops uniques par monstre ordinaire : {sum(kills) / len(kills):.3f}")
    print("sans autre source que le coffre, vendus au comptoir :", dict(orphans), sum(orphans.values()))


if __name__ == "__main__":
    main()
