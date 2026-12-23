#!/usr/bin/env python3
"""Vérifie le contenu des matériaux (tools/gen/contenu). Usage : python3 tools/gen/verifier_contenu.py [fichier.json ...]"""
import collections, json, pathlib, re, sys

R = pathlib.Path(__file__).resolve().parents[2]
C = R / "tools/gen/contenu"
brief = (R / "docs/materiaux/BRIEF.md").read_text(encoding="utf-8")
FORMES = {f.strip() for l in re.findall(r"^\*\*(?:organique|mineral|vegetal)\*\* : (.+)$", brief, re.M) for f in l.split(",")}
FAMILLES = set("cuir fourrure os griffe plume viande trophee essence gemme metal tissu reactif pierre bois herbe minerai poisson monstre".split())
USAGES = set("forge couture tannerie alchimie cuisine enchantement decoration commerce".split())
ELEMENTS = {None, *"feu givre foudre terre eau vent lumiere ombre nature arcane sang poison".split()}
especes = json.loads((C / "especes.json").read_text(encoding="utf-8"))
par_id = {e["id"]: e for e in especes}
err, ids = [], {}
noms = {e["nom"].lower(): "catalogue" for e in json.loads((C / "inventaire.json").read_text(encoding="utf-8"))}
cibles = [pathlib.Path(a).resolve() for a in sys.argv[1:]]
for f in sorted((C / "monstres").glob("*.json")) + [C / "faune.json"]:
    if not f.exists():
        continue
    d, n0, formes, vus = json.loads(f.read_text(encoding="utf-8")), len(err), collections.Counter(), collections.defaultdict(list)
    for m in d:
        i = m.get("id", "?")
        e = lambda t: err.append(f"{f.name} {i} : {t}")
        manque = [k for k in "id espece nom famille forme couleurs rarete chance min max stats poids description usages".split() if k not in m]
        if manque:
            e(f"champs absents {manque}"); continue
        if m["espece"] not in par_id: e("espèce inconnue"); continue
        if not re.fullmatch(r"[a-z0-9_]+", i) or not i.startswith(f"drop_{m['espece']}_"): e("identifiant mal formé")
        if i in ids: e(f"identifiant déjà pris ({ids[i]})")
        ids[i] = f.name
        if m["nom"].lower() in noms: e(f"nom déjà pris : {m['nom']} ({noms[m['nom'].lower()]})")
        noms[m["nom"].lower()] = i
        if len(m["nom"]) > 40: e("nom trop long")
        if m["forme"] not in FORMES: e(f"forme inconnue {m['forme']}")
        if m["famille"] not in FAMILLES: e(f"famille inconnue {m['famille']}")
        if m["rarete"] not in ("commun", "rare", "epique", "legendaire"): e("rareté inconnue")
        if m.get("element") not in ELEMENTS: e("élément inconnu")
        if not m["usages"] or not set(m["usages"]) <= USAGES: e("usages invalides")
        if len(m["couleurs"]) != 3 or any(len(c) != 3 or not all(0 <= v <= 255 for v in c) for c in m["couleurs"]): e("couleurs invalides")
        if set(m["stats"]) != {"durete", "tranchant", "souplesse", "conduction", "vitalite"} or not all(0 <= v <= 100 for v in m["stats"].values()): e("stats invalides")
        if not 0 < m["chance"] <= 1 or not 1 <= m["min"] <= m["max"] <= 5: e("chance ou quantité invalide")
        if not 25 <= len(m["description"]) <= 220: e(f"description de {len(m['description'])} caractères (25 à 220)")
        if set(m.get("params", {})) - {"variante", "long", "epais", "detail", "lueur"}: e("paramètre inconnu")
        formes[m["forme"]] += 1
        vus[m["espece"]].append(m)
    attendues = [e for e in especes if e["fichier"] == f.stem]
    for e in attendues:
        mini = {"monstre": 3, "boss": 7, "faune": 5}[e["genre"]] - len(e.get("deja", []))
        if len(vus[e["id"]]) < mini: err.append(f"{f.name} : {e['id']} n'a que {len(vus[e['id']])} drops neufs, il en faut {mini}")
        s = [m["forme"] for m in vus[e["id"]]]
        if len(set(s)) < min(len(s), 3): err.append(f"{f.name} : {e['id']} répète la même forme {s}")
    for k, v in formes.items():
        if v > max(4, .12 * len(d)): err.append(f"{f.name} : forme {k} utilisée {v} fois sur {len(d)}")
    print(f"{f.name:28} {len(d):4} matériaux, {len(vus)}/{len(attendues)} espèces, {len(err) - n0} erreur(s)")
noms_cibles = {c.name for c in cibles}
liste = [e for e in err if not cibles or e.split()[0] in noms_cibles]
print("\n".join(liste[:40]))
print(f"{len(ids)} matériaux neufs, {len(liste)} erreur(s)")
sys.exit(bool(liste))
