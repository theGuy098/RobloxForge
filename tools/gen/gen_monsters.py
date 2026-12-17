#!/usr/bin/env python3
"""Ajoute ~25 espèces par zone au bestiaire (entre les marqueurs GEN), puis, après l'export Blender,
génère leurs apparences et effets (phase 2). Idempotent : relancer remplace les blocs générés.

  python3 tools/gen/gen_monsters.py            # phase 1 : Bestiary.lua
  (lancer art/blender/monsters.py, puis lune run tools/lune/generer_catalogue)
  python3 tools/gen/gen_monsters.py --phase2   # apparences + MonsterVfx
"""
import colorsys, json, math, os, random, re, sys, unicodedata

ROOT = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(ROOT, "..", "..", "src", "shared", "data")
BEST = os.path.join(SRC, "Bestiary.lua")
PER_ZONE = int(os.environ.get("PER_ZONE", 25))
DIST = {"bete": 8, "humanoide": 4, "volant": 4, "golem": 2, "carapace": 2, "serpent": 2, "spectre": 2, "slime": 1}  # 25

FEATURES = {
    "slime": ["cristaux", "epines", "orbes", "pousse", "verrues", "tentacules"],
    "carapace": ["antennes", "coquillages", "cristaux", "dome", "epines", "mandibules", "pinces", "segments", "couronne"],
    "volant": ["aigrettes", "ailes_membrane", "bec", "crete", "long_cou", "plumes", "oreilles_pointues", "collerette"],
    "bete": ["bois_de_cerf", "cornes", "cornes_courbes", "criniere", "cristaux", "crocs", "defenses", "oreilles", "oreilles_pointues", "queue_touffue", "queue_fine", "queue_epaisse", "grandes_oreilles", "barbiche", "lueur", "flammes_dos"],
    "serpent": ["cornes", "epines", "gueule", "nageoires", "verrues"],
    "humanoide": ["capuche", "casque", "chapeau", "couronne", "cristaux", "epee", "lance", "livres", "marteau", "orbes", "oreilles_pointues", "sceptre", "haillons", "tablier"],
    "golem": ["cristaux", "fissures", "mousse", "plaques", "runes", "couronne", "lance"],
    "spectre": ["anneaux", "capuche", "chaines", "couronne", "flammes", "orbes", "spores"],
}
BASES = {  # (nom, genre)
    "bete": [("Loup", "m"), ("Lynx", "m"), ("Blaireau", "m"), ("Cerf", "m"), ("Renard", "m"), ("Ours", "m"), ("Sanglier", "m"), ("Chacal", "m"), ("Tigre", "m"), ("Panthère", "f"), ("Hyène", "f"), ("Mangouste", "f"), ("Loutre", "f"), ("Marmotte", "f"), ("Taureau", "m"), ("Bélier", "m"), ("Buffle", "m"), ("Singe", "m"), ("Tapir", "m"), ("Pangolin", "m"), ("Fennec", "m"), ("Tamanoir", "m"), ("Chat", "m"), ("Chien", "m"), ("Lémur", "m"), ("Gazelle", "f"), ("Antilope", "f"), ("Chèvre", "f"), ("Belette", "f"), ("Rainette", "f"), ("Grenouille", "f"), ("Crapaud", "m"), ("Tortue", "f"), ("Lézard", "m"), ("Yack", "m"), ("Lion", "m"), ("Lionne", "f"), ("Mouflon", "m"), ("Rat", "m"), ("Hérisson", "m")],
    "humanoide": [("Mage", "m"), ("Chevalier", "m"), ("Archer", "m"), ("Brigand", "m"), ("Prêtre", "m"), ("Sorcière", "f"), ("Garde", "m"), ("Pillard", "m"), ("Ermite", "m"), ("Alchimiste", "m"), ("Bûcheron", "m"), ("Faucheur", "m"), ("Moine", "m"), ("Gladiateur", "m"), ("Chasseur", "m"), ("Barde", "m"), ("Nécromant", "m"), ("Pèlerin", "m"), ("Forgeron", "m"), ("Spadassin", "m"), ("Lancier", "m"), ("Prophète", "m"), ("Gobelin", "m"), ("Ogre", "m"), ("Troll", "m")],
    "volant": [("Paon", "m"), ("Héron", "m"), ("Faucon", "m"), ("Corbeau", "m"), ("Hibou", "m"), ("Aigle", "m"), ("Vautour", "m"), ("Chauve-souris", "f"), ("Libellule", "f"), ("Guêpe", "f"), ("Phénix", "m"), ("Perroquet", "m"), ("Cigogne", "f"), ("Mouette", "f"), ("Grue", "f"), ("Moineau", "m"), ("Colibri", "m"), ("Papillon", "m"), ("Wyverne", "f"), ("Harpie", "f"), ("Kiwi-chat", "m"), ("Pie", "f"), ("Cygne", "m"), ("Flamant", "m")],
    "golem": [("Golem", "m"), ("Colosse", "m"), ("Gardien", "m"), ("Titan", "m"), ("Sentinelle", "f"), ("Statue", "f"), ("Totem", "m"), ("Gargouille", "f"), ("Éboulis", "m"), ("Menhir", "m")],
    "carapace": [("Crabe", "m"), ("Scarabée", "m"), ("Scorpion", "m"), ("Araignée", "f"), ("Tortue-tank", "f"), ("Cloporte", "m"), ("Mante", "f"), ("Écrevisse", "f"), ("Coléoptère", "m"), ("Homard", "m"), ("Mille-pattes", "m"), ("Nautile", "m")],
    "serpent": [("Serpent", "m"), ("Anguille", "f"), ("Vipère", "f"), ("Couleuvre", "f"), ("Python", "m"), ("Murène", "f"), ("Lamproie", "f"), ("Naga", "m"), ("Basilic", "m"), ("Ver", "m")],
    "spectre": [("Fantôme", "m"), ("Spectre", "m"), ("Esprit", "m"), ("Ombre", "f"), ("Revenant", "m"), ("Banshee", "f"), ("Feu follet", "m"), ("Âme", "f"), ("Spectre-lanterne", "m"), ("Vision", "f")],
    "slime": [("Gelée", "f"), ("Limon", "m"), ("Gélatin", "m"), ("Blob", "m"), ("Mucilage", "m"), ("Slime", "m")],
}
THEME = {  # adjectifs (m, f) par zone
    "zone_rives": [("des marées", "des marées"), ("de sable", "de sable"), ("des falaises", "des falaises"), ("salé", "salée"), ("des galets", "des galets"), ("brumeux", "brumeuse"), ("de l'écume", "de l'écume"), ("des dunes", "des dunes"), ("côtier", "côtière"), ("des récifs", "des récifs"), ("du phare", "du phare"), ("des pêcheurs", "des pêcheurs")],
    "zone_champs_de_sel": [("des salines", "des salines"), ("blanc", "blanche"), ("cristallin", "cristalline"), ("des marais", "des marais"), ("de sel", "de sel"), ("des roseaux", "des roseaux"), ("des digues", "des digues"), ("des bassins", "des bassins"), ("lumineux", "lumineuse"), ("des mares", "des mares"), ("des moulins", "des moulins"), ("rose", "rose")],
    "zone_sylve_grise": [("des sous-bois", "des sous-bois"), ("moussu", "moussue"), ("de la sylve", "de la sylve"), ("des clairières", "des clairières"), ("gris", "grise"), ("murmurant", "murmurante"), ("des ronces", "des ronces"), ("des fougères", "des fougères"), ("sylvestre", "sylvestre"), ("des chênes", "des chênes"), ("enchanté", "enchantée"), ("des racines", "des racines")],
    "zone_brume_noire": [("des brumes", "des brumes"), ("des tourbières", "des tourbières"), ("pâle", "pâle"), ("des marécages", "des marécages"), ("luisant", "luisante"), ("des nénuphars", "des nénuphars"), ("fantomatique", "fantomatique"), ("des lanternes", "des lanternes"), ("du bourbier", "du bourbier"), ("nocturne", "nocturne"), ("des joncs", "des joncs"), ("égaré", "égarée")],
    "zone_col_noir": [("des cimes", "des cimes"), ("du col", "du col"), ("de givre", "de givre"), ("des éboulis", "des éboulis"), ("alpin", "alpine"), ("des crêtes", "des crêtes"), ("des glaciers", "des glaciers"), ("de granit", "de granit"), ("des neiges", "des neiges"), ("des gorges", "des gorges"), ("des pics", "des pics"), ("du vent", "du vent")],
    "zone_sablerune": [("des sables", "des sables"), ("runique", "runique"), ("des dunes", "des dunes"), ("doré", "dorée"), ("des oasis", "des oasis"), ("des mirages", "des mirages"), ("de l'ergs", "de l'ergs"), ("des tombes", "des tombes"), ("solaire", "solaire"), ("des canyons", "des canyons"), ("des caravanes", "des caravanes"), ("d'ocre", "d'ocre")],
    "zone_couronne_blanche": [("des neiges", "des neiges"), ("de glace", "de glace"), ("blanc", "blanche"), ("polaire", "polaire"), ("des aurores", "des aurores"), ("cristallin", "cristalline"), ("des banquises", "des banquises"), ("de la couronne", "de la couronne"), ("givré", "givrée"), ("des congères", "des congères"), ("scintillant", "scintillante"), ("des igloos", "des igloos")],
    "zone_cendres_vives": [("des cendres", "des cendres"), ("de braise", "de braise"), ("volcanique", "volcanique"), ("des geysers", "des geysers"), ("ardent", "ardente"), ("de lave", "de lave"), ("des fumerolles", "des fumerolles"), ("incandescent", "incandescente"), ("des forges", "des forges"), ("des cratères", "des cratères"), ("rougeoyant", "rougeoyante"), ("du magma", "du magma")],
    "zone_antique_couronne": [("des ruines", "des ruines"), ("antique", "antique"), ("de marbre", "de marbre"), ("des colonnes", "des colonnes"), ("royal", "royale"), ("des arènes", "des arènes"), ("ancestral", "ancestrale"), ("des mosaïques", "des mosaïques"), ("doré", "dorée"), ("des temples", "des temples"), ("sacré", "sacrée"), ("des catacombes", "des catacombes")],
}
SOL = {  # couleur du sol par région (miroir d'Apparence.sols)
    "rives": (134, 190, 96), "champs_de_sel": (134, 190, 96), "antique_couronne": (134, 190, 96), "sylve_grise": (112, 172, 90),
    "brume_noire": (128, 114, 92), "col_noir": (152, 150, 164), "sablerune": (236, 218, 170), "cendres_vives": (75, 72, 74), "couronne_blanche": (238, 246, 255),
}

def slug(t):
    t = unicodedata.normalize("NFD", t.lower())
    t = "".join(c for c in t if unicodedata.category(c) != "Mn")
    return re.sub(r"[^a-z0-9]+", "_", t).strip("_")

def hsv(rgb):
    r, g, b = [x / 255 for x in rgb]
    h, s, v = colorsys.rgb_to_hsv(r, g, b)
    return h * 360, s, v

def lum(rgb):
    r, g, b = [x / 255 for x in rgb]
    return 0.2126 * r + 0.7152 * g + 0.0722 * b

def gaps(a, b):
    ha, hb = hsv(a)[0], hsv(b)[0]
    e = abs(ha - hb) % 360
    e = min(e, 360 - e)
    la, lb = lum(a), lum(b)
    m = max(la, lb)
    return e, (abs(la - lb) / m if m > 0 else 0)

def distinct(a, b):
    h, l = gaps(a, b)
    return h >= 42 or l >= 0.36

def torgb(h, s, v):
    r, g, b = colorsys.hsv_to_rgb((h % 360) / 360, s, v)
    return (round(r * 255), round(g * 255), round(b * 255))

def read():
    return open(BEST, encoding="utf-8").read()

def zone_blocks(s):
    out = {}
    for m in re.finditer(r'id = "(zone_\w+)",\n\s*region = "(\w+)"', s):
        out[m.group(1)] = (m.group(2), m.start())
    return out

def existing_dominants(s, zid):
    """RGB dominants des espèces déjà présentes (hors blocs générés) pour une zone."""
    zs = s.index(f'id = "{zid}"')
    nxt = s.find('id = "zone_', zs + 10)
    seg = s[zs: nxt if nxt > 0 else len(s)]
    out = []
    region = re.search(r'id = "%s",\n\s*region = "(\w+)"' % zid, s).group(1)
    apath = os.path.join(SRC, "monstres", "apparences", f"{region}.lua")
    app = open(apath, encoding="utf-8").read()
    app = re.sub(r"\t-- GEN:BEGIN\n.*?\t-- GEN:END\n", "", app, flags=re.S)
    for m in re.finditer(r'id = "(\w+)",.*?silhouette = "(\w+)",.*?colors = \{ \{ (\d+), (\d+), (\d+) \}', seg, re.S):
        rgb = tuple(int(m.group(i)) for i in (3, 4, 5))
        blk = re.search(r'\t%s = \{\n\t\tdominante = "(\w+)".*?\n\t\},' % m.group(1), app, re.S)
        if blk:
            r = re.search(r'\t\t\t%s = \{ rgb = \{ (\d+), (\d+), (\d+) \}' % blk.group(1), blk.group(0))
            if r:
                rgb = tuple(int(r.group(i)) for i in (1, 2, 3))
        out.append((m.group(2), rgb))
    return out

def phase1():
    s = read()
    s = re.sub(r"\t\t\t\t-- GEN:BEGIN\n.*?\t\t\t\t-- GEN:END\n", "", s, flags=re.S)
    zones = zone_blocks(s)
    for zid, (region, _) in zones.items():
        rng = random.Random(zid)
        zs = s.index(f'id = "{zid}"')
        bs = s.index("bosses = {", zs)
        seg = s[zs:bs]
        names = set(re.findall(r'name = "([^"]+)"', seg))
        used = existing_dominants(s, zid)
        # tailles des boss de la zone : les nouvelles espèces restent plus petites
        bseg = s[bs: (s.find('id = "zone_', bs) if s.find('id = "zone_', bs) > 0 else len(s))]
        bsizes = [float(x) for x in re.findall(r"size = ([\d.]+)", bseg)]
        cap = min(bsizes) - 0.3
        sol = SOL[region]
        # candidats de couleur
        cands = []
        for h in range(0, 360, 10):
            for sat in (0.5, 0.68, 0.85):
                for val in (0.62, 0.8, 0.98):
                    c = torgb(h, sat, val)
                    e, l = gaps(c, sol)
                    if (e >= 50 or l >= 0.5) and c not in cands:
                        cands.append(c)
        rng.shuffle(cands)
        blocks = []
        kinds = []
        for sil, n in DIST.items():
            kinds += [sil] * round(n * PER_ZONE / 25)
        kinds = kinds[:PER_ZONE]
        rng.shuffle(kinds)
        adjs = THEME[zid][:]
        count = 0
        for sil in kinds:
            # nom unique
            for _try in range(60):
                base, g = rng.choice(BASES[sil])
                adj = rng.choice(adjs)[0 if g == "m" else 1]
                name = f"{base} {adj}"
                if name not in names:
                    break
            else:
                continue
            # couleur distincte des autres de la zone
            pick = None
            for c in cands:
                if all(distinct(c, u) for (us, u) in used if us == sil):
                    pick = c
                    break
            if pick is None:
                continue
            used.append((sil, pick))
            cands.remove(pick)
            names.add(name)
            h, sa, va = hsv(pick)
            second = torgb(h + rng.choice([-25, 25]), max(0.15, sa * 0.4), min(1.0, va + 0.05))
            detail = torgb(h + rng.choice([150, 180, 210]), 0.85, 0.98)
            feats = rng.sample(FEATURES[sil], k=min(len(FEATURES[sil]), rng.choice([2, 3, 3])))
            lo = min(float(re.search(rf'silhouette = "{sil}",.*?size = ([\d.]+)', s[zs:bs], re.S).group(1)) if re.search(rf'silhouette = "{sil}",', s[zs:bs]) else 2.0, 99)
            base_size = {"bete": 2.6, "humanoide": 4.6, "volant": 3.2, "golem": 6.0, "carapace": 3.0, "serpent": 4.0, "spectre": 4.0, "slime": 3.0}[sil]
            size = round(min(cap, base_size * rng.uniform(0.7, 1.4)), 1)
            ident = slug(name)
            blocks.append(
                f'\t\t\t\t{{\n\t\t\t\t\tid = "{ident}",\n\t\t\t\t\tname = "{name}",\n\t\t\t\t\tmodel = "Monstre_{ident}",\n\t\t\t\t\tsilhouette = "{sil}",\n'
                f'\t\t\t\t\tfeatures = {{ {", ".join(chr(34) + f + chr(34) for f in feats)} }},\n'
                f'\t\t\t\t\tcolors = {{ {{ {pick[0]}, {pick[1]}, {pick[2]} }}, {{ {second[0]}, {second[1]}, {second[2]} }}, {{ {detail[0]}, {detail[1]}, {detail[2]} }} }},\n'
                f'\t\t\t\t\tsize = {size},\n\t\t\t\t\thealthFactor = {round(rng.uniform(0.7, 1.3), 2)},\n\t\t\t\t\tdamageFactor = {round(rng.uniform(0.8, 1.2), 2)},\n\t\t\t\t\txpFactor = {round(rng.uniform(0.8, 1.2), 2)},\n\t\t\t\t\tweight = {rng.randint(5, 12)},\n\t\t\t\t\tloot = {{}},\n\t\t\t\t}},\n'
            )
            count += 1
        # insérer avant la fermeture de la liste des espèces (juste avant "bosses")
        close = s.rindex("\t\t\t},\n", zs, bs)
        s = s[:close] + "\t\t\t\t-- GEN:BEGIN\n" + "".join(blocks) + "\t\t\t\t-- GEN:END\n" + s[close:]
        print(zid, count, "espèces")
    open(BEST, "w", encoding="utf-8").write(s)

MAT = {"corps": "Plaster", "second": "Leather", "detail": "Sandstone", "ivoire": "Limestone", "sombre": "Basalt", "or": "Slate", "metal": "Slate", "bois": "Wood"}  # non brillant : Metal dépasserait 20 % de surface
FAM = {"bete": "ANIMAL", "volant": "ANIMAL", "humanoide": "SPECTRE", "golem": "PIERRE", "carapace": "PIERRE", "serpent": "MARAIS", "spectre": "SPECTRE", "slime": "MARAIS"}

def phase2():
    s = read()
    j = json.load(open(os.path.join(ROOT, "..", "..", "art", "export", "monstres.json"), encoding="utf-8"))
    byid = {v["id"]: v for v in j.values()}
    vfx = "\t-- GEN:BEGIN\n"
    for zid, (region, _) in zone_blocks(s).items():
        zs = s.index(f'id = "{zid}"')
        bs = s.index("bosses = {", zs)
        seg = s[zs:bs]
        g0 = seg.find("-- GEN:BEGIN")
        if g0 < 0:
            continue
        gen = seg[g0:]
        ents = ""
        for m in re.finditer(r'id = "(\w+)",.*?silhouette = "(\w+)",.*?colors = \{ \{ (\d+), (\d+), (\d+) \}', gen, re.S):
            sid, sil = m.group(1), m.group(2)
            parts = byid[sid]["parts"]
            roles = "".join(
                f'\t\t\t{("[\"or\"]" if r == "or" else r)} = {{ rgb = {{ {p["rgb"][0]}, {p["rgb"][1]}, {p["rgb"][2]} }}, materiau = "{MAT[r]}" }},\n'
                for r, p in parts.items()
            )
            acc = "detail" if "detail" in parts else "ivoire"
            ents += f'\t{sid} = {{\n\t\tdominante = "corps",\n\t\tsecondaire = "second",\n\t\taccent = "{acc}",\n\t\troles = {{\n{roles}\t\t}},\n\t}},\n'
            c = f"{{ {m.group(3)}, {m.group(4)}, {m.group(5)} }}"
            vfx += f'\t["attack_{sid}"] = attaque({FAM[sil]}, {c}),\n\t["death_{sid}"] = mort({FAM[sil]}, {c}),\n'
        path = os.path.join(SRC, "monstres", "apparences", f"{region}.lua")
        a = open(path, encoding="utf-8").read()
        a = re.sub(r"\t-- GEN:BEGIN\n.*?\t-- GEN:END\n", "", a, flags=re.S)
        i = a.rindex("}")
        a = a[:i] + "\t-- GEN:BEGIN\n" + ents + "\t-- GEN:END\n" + a[i:]
        open(path, "w", encoding="utf-8").write(a)
    vfx += "\t-- GEN:END\n"
    vp = os.path.join(SRC, "MonsterVfx.lua")
    v = open(vp, encoding="utf-8").read()
    v = re.sub(r"\t-- GEN:BEGIN\n.*?\t-- GEN:END\n", "", v, flags=re.S)
    i = v.rindex("\n}")
    v = v[:i + 1] + vfx + v[i + 1:]
    open(vp, "w", encoding="utf-8").write(v)
    print("phase 2 ok")

if __name__ == "__main__":
    phase2() if "--phase2" in sys.argv else phase1()
