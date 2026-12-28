#!/usr/bin/env python3
"""Inventaire des modèles 3D hors décor (créatures, personnages, équipement, objets, effets).

Usage : python -I tools/inventaire_creatures_objets.py
Lit le dépôt seulement (ni réseau, ni Studio) et écrit docs/chantiers/inventaire_creatures_objets.json.
« En ligne » veut dire : un numéro d'asset est écrit dans le dépôt. La modération et la présence dans la
place ouverte ne sont pas vérifiables d'ici.
"""

from __future__ import annotations

import collections
import hashlib
import json
import re
import struct
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ART = ROOT / "art" / "export"
DATA = ROOT / "src" / "shared" / "data"
NEW = ROOT / "nouveautés à intégrer"
OUT = ROOT / "docs" / "chantiers" / "inventaire_creatures_objets.json"


def rel(p: Path) -> str:
    return p.relative_to(ROOT).as_posix()


def text(p: Path) -> str:
    return p.read_text(encoding="utf-8", errors="replace") if p.exists() else ""


def jload(p: Path, default=None):
    if not p.exists():
        return {} if default is None else default
    return json.loads(p.read_text(encoding="utf-8"))


def asset(value):
    """Numéro d'asset en chaîne, ou None (0 et vide = pas envoyé)."""
    m = re.search(r"\d+", str(value or ""))
    return m.group(0) if m and int(m.group(0)) > 0 else None


def glb(path: Path, key):
    """Regroupe les nœuds d'un GLB par modèle : key(nom de nœud) -> identifiant."""
    with path.open("rb") as f:
        head = f.read(20)
        g = json.loads(f.read(struct.unpack("<I", head[12:16])[0]))
    nodes, acc = g.get("nodes", []), g.get("accessors", [])
    out: dict[str, dict] = {}
    for n in nodes:
        if "mesh" not in n:
            continue
        mid = key(n.get("name", ""))
        e = out.setdefault(mid, {"triangles": 0, "pieces": 0, "materiaux": set(), "textures": False})
        for prim in g["meshes"][n["mesh"]]["primitives"]:
            idx = prim.get("indices", prim["attributes"]["POSITION"])
            e["triangles"] += acc[idx]["count"] // 3
            if "material" in prim:
                mat = g["materials"][prim["material"]]
                e["materiaux"].add(prim["material"])
                if "baseColorTexture" in mat.get("pbrMetallicRoughness", {}):
                    e["textures"] = True
        e["pieces"] += 1
    for e in out.values():
        e["materiaux"] = len(e["materiaux"])
        e["animations_glb"] = bool(g.get("animations"))
        e["skin_glb"] = bool(g.get("skins"))
    return out


def creature_key(name: str) -> str:
    """Monstre_<id>__<Articulation>__<rôle> ou Monstre_<id>_<rôle> (lots de zone, rôle en un mot)."""
    base = name.removeprefix("Monstre_")
    if "__" in base:
        return base.split("__")[0]
    return base.rsplit("_", 1)[0]


entries: list[dict] = []


def add(nom, genre, famille, fichier, stats, etat, *, rig=False, anim=False, icone=None, asset_id=None,
        donnee=None, remplace_par=None, apercu=None, note=None):
    stats = stats or {}
    e = {
        "nom": nom, "genre": genre, "famille": famille, "fichier": rel(fichier) if fichier else None,
        "triangles": stats.get("triangles"), "pieces": stats.get("pieces"),
        "squelette": bool(rig or stats.get("skin_glb")),
        "animations_fichier": bool(anim or stats.get("animations_glb")),
        "materiaux": stats.get("materiaux"), "textures": bool(stats.get("textures")),
        "icone": icone, "asset": asset_id, "donnee": donnee, "etat": etat,
    }
    for k, v in (("remplace_par", remplace_par), ("apercu", apercu), ("note", note)):
        if v:
            e[k] = v
    entries.append(e)


# ---------------------------------------------------------------- données du jeu
bestiary = text(DATA / "Bestiary.lua")
species = {m.group(1): None for m in re.finditer(r'id = "(\w+)",\s*name = "[^"]*",\s*model = "Monstre_', bestiary)}
for m in re.finditer(r'id = "(\w+)",\s*name = "[^"]*",\s*model = "Monstre_\w+",\s*variantOf = "(\w+)"', bestiary):
    species[m.group(1)] = m.group(2)  # boss -> espèce de base
faune_ids = sorted(set(re.findall(r'id = "(faune_\w+)"', text(DATA / "WildlifeData.lua"))))
rares = re.findall(r'creature\(\s*"(\w+)"', text(DATA / "monstres" / "creatures_rares.lua"))
rempl_src = text(DATA / "monstres" / "remplacements.lua")
modeles_block = rempl_src.split("modeles = {", 1)[-1].split("ajouts = {", 1)[0]
rempl = dict(re.findall(r'^\s*(\w+) = "(\w+)",', modeles_block, re.M))
ajouts = re.findall(r'"(\w+)"', rempl_src.split("ajouts = {", 1)[-1].split("prets", 1)[0])
prets = set(re.findall(r"(\w+)\s*=\s*true", rempl_src.split("prets = {", 1)[-1]))
attribution = dict(re.findall(r'^\s*(\w+) = "(\w+)",', text(DATA / "monstres" / "rigs_fiches_attribution.lua"), re.M))

# ---------------------------------------------------------------- monstres : ce qui est en ligne
v2_ids = jload(ART / "monstres_v2" / "model_ids.json")
v2: dict[str, tuple] = {}
for lj in sorted((ART / "monstres_v2").glob("lot_*.json")):
    lot = jload(lj)
    for sp in lot.get("especes", []):
        v2[sp["id"]] = (lj.with_suffix(".glb"), asset(v2_ids.get(lj.stem)))

fiche_assets = jload(ART / "rigs_fiches" / "assets_ids.json")
fiches = {p.stem: p for p in (ART / "rigs_fiches").glob("*.glb")}

quad_assets = jload(ART / "quadrupedes_model_ids.json")
quad: dict[str, tuple] = {}
for f in sorted((ART / "rigs" / "quadrupedes_split").glob("*.glb")):
    for mid, st in glb(f, creature_key).items():
        quad[mid] = (f, asset(quad_assets.get(f.name)), st)

zone_assets = jload(ART / "monstres_model_ids.json")
zones: dict[str, tuple] = {}
for f in sorted((ART / "monstres").glob("*.glb")):
    for mid, st in glb(f, creature_key).items():
        zones[mid] = (f, asset(zone_assets.get(f.stem)), st)

manif_faune = jload(ART / "faune" / "manifeste.json")
faune_lua = text(DATA / "FauneModelIds.lua")
faune_lots = dict(re.findall(r'(lot_\d+) = "([^"]*)"', faune_lua))
faune_species = dict(re.findall(r'(faune_\w+) = "(lot_\d+)"', faune_lua))


def best(sp: str):
    """Modèle en ligne le plus récent qu'une espèce peut porter."""
    if sp in v2 and v2[sp][1]:
        return "monstres_v2"
    if sp in attribution and attribution[sp] in fiches:
        return "rigs_fiches:" + attribution[sp]
    if sp in rares and sp in fiches:
        return "rigs_fiches:" + sp
    if sp in faune_species and asset(faune_lots.get(faune_species[sp])):
        return "faune"
    if sp in quad and quad[sp][1]:
        return "quadrupedes"
    if sp in zones and zones[sp][1]:
        return "zone"
    return None


# bestiaire (nouveaux modèles d'Atelier)
best_assets = jload(ART / "bestiaire" / "assets_ids.json")
cible_de: dict[str, list] = collections.defaultdict(list)
for old, new in rempl.items():
    cible_de[new].append(old)
for d in sorted((ART / "bestiaire").iterdir()):
    f = d / f"{d.name}.glb"
    if not f.exists():
        continue
    st = glb(f, creature_key)
    total = {"triangles": sum(s["triangles"] for s in st.values()), "pieces": sum(s["pieces"] for s in st.values()),
             "materiaux": max(s["materiaux"] for s in st.values()), "textures": any(s["textures"] for s in st.values())}
    i = d.name
    named = i in cible_de or i in ajouts
    aid = asset(best_assets.get(i))
    add(i, "boss" if jload(d / "jeu.json").get("rang") == "boss" else "monstre", "bestiaire", f, total,
        ("RELIÉ" if i in prets else "EN LIGNE") if aid else "SUR LE DISQUE",
        rig=(d / "rig.json").exists(), anim=(d / "animations.json").exists(), asset_id=aid,
        donnee=("monstres/remplacements.lua : remplace " + ", ".join(cible_de[i]) if i in cible_de
                else "monstres/remplacements.lua : ajouts" if i in ajouts else None),
        apercu=rel(ROOT / "art" / "preview" / "bestiaire" / f"{i}.png"),
        note=None if named else "nommé par aucune donnée")

# monstres v2
for sp, (f, aid) in sorted(v2.items()):
    st = glb(f, creature_key).get(sp)
    used = sp in species
    add(sp, "boss" if species.get(sp) else "monstre", "monstres_v2", f, st,
        "SUR LE DISQUE" if not aid else ("RELIÉ" if used else "EN LIGNE"),
        rig=True, asset_id=aid, donnee="Bestiary.lua + MonsterModelIdsV2.lua" if used else None,
        note=f"remplacement prévu : {rempl[sp]}" if sp in rempl else None)

# rigs des fiches et leurs sources non articulées
users = collections.defaultdict(list)
for sp, mid in attribution.items():
    users[mid].append(sp)
for i, f in sorted(fiches.items()):
    aid = asset(fiche_assets.get(i))
    named = i in rares or i in users
    add(i, "monstre", "rigs_fiches", f, glb(f, creature_key).get(i),
        "SUR LE DISQUE" if not aid else ("RELIÉ" if named else "EN LIGNE"), rig=True, asset_id=aid,
        donnee=" ; ".join(x for x in (("creatures_rares.lua" if i in rares else ""),
                                      ("habille " + ", ".join(users[i]) if users[i] else "")) if x) or None)
old_fiche = jload(ART / "monstres_fiches_model_ids.json")
for f in sorted((ART / "monstres_fiches").glob("*.glb")):
    add(f.stem, "monstre", "monstres_fiches (non articulé)", f, glb(f, creature_key).get(f.stem), "REMPLACÉ",
        asset_id=asset(old_fiche.get(f.stem)), remplace_par="rigs_fiches/" + f.name)

# quadrupèdes et lots de zone (premières versions)
for famille, table, rigged in (("quadrupedes", quad, True), ("monstres de zone", zones, False)):
    for i, (f, aid, st) in sorted(table.items()):
        current = best(i)
        mine = "quadrupedes" if rigged else "zone"
        if current != mine:
            etat, par = "REMPLACÉ" if current else "SUR LE DISQUE", current
        else:
            etat, par = ("RELIÉ" if i in species else "EN LIGNE"), None
        add(i, "boss" if species.get(i) else "monstre", famille, f, st, etat, rig=rigged, asset_id=aid,
            donnee="Bestiary.lua + MonsterModelIds.lua" if i in species else None, remplace_par=par,
            note=f"remplacement prévu : {rempl[i]}" if etat == "RELIÉ" and i in rempl else None)

# anciens fichiers intermédiaires (mêmes modèles, non découpés ou sources)
for f, par in [(ART / "rigs" / "quadrupedes.glb", "rigs/quadrupedes_split/")] + [
        (p, "rigs/quadrupedes_split/") for p in sorted((ART / "monstres_quadrupedes").glob("*.glb"))]:
    if f.exists():
        add(f.stem, "monstre", "fichier intermédiaire", f, None, "REMPLACÉ", remplace_par=par)

# faune
for f in sorted((ART / "faune").glob("lot_*.glb")):
    aid = asset(faune_lots.get(f.stem))
    for i, st in sorted(glb(f, creature_key).items()):
        add(i, "animal", "faune", f, st, "SUR LE DISQUE" if not aid else ("RELIÉ" if i in faune_ids else "EN LIGNE"),
            rig=i in manif_faune, asset_id=aid,
            donnee="WildlifeData.lua + FauneModelIds.lua" if i in faune_ids else None)
for f in sorted((ART / "faune_preview").glob("*.glb")):
    add(f.stem, "animal", "faune_preview (essai)", f, None, "REMPLACÉ", remplace_par="art/export/faune/")

# personnages
pnj_ids = dict(re.findall(r"(\w+) = (\d+)", text(DATA / "PnjModelIds.lua")))
for f in sorted((ART / "pnj_modules").glob("*.glb")):
    aid = asset(pnj_ids.get(f.stem))
    for i, st in sorted(glb(f, lambda n: n.split("__")[0]).items()):
        genre = "outil/objet porté" if f.stem == "accessories" else "personnage"
        add(i, genre, "pnj_modules/" + f.stem, f, st, "RELIÉ" if aid else "SUR LE DISQUE", asset_id=aid,
            donnee="NpcModules.lua + PnjModelIds.lua")
for f in sorted((ART / "pnj").glob("*.glb")):
    st = glb(f, lambda n, s=f.stem: s).get(f.stem)
    add(f.stem, "personnage", "pnj (entier, première version)", f, st, "REMPLACÉ", remplace_par="art/export/pnj_modules/")

# armes
weapon_json = jload(ART / "armes.json")
weapon_assets = jload(ART / "armes_model_ids.json")
weapon_nodes = set()
for f in sorted((ART / "armes").glob("*.glb")):
    aid = asset(weapon_assets.get(f.stem))
    known = sorted(weapon_json, key=len, reverse=True)
    for i, st in sorted(glb(f, lambda n: next((k for k in known if n == k or n.startswith(k + "_")), n)).items()):
        weapon_nodes.add(i)
        add(i, "arme", f.stem, f, st, "RELIÉ" if aid and i in weapon_json else ("EN LIGNE" if aid else "SUR LE DISQUE"),
            asset_id=aid, donnee="WeaponCatalog.lua (depuis armes.json)" if i in weapon_json else None)

# armures
armor_ids = jload(ROOT / "art" / "armor" / "model_ids.json")
for f in sorted((ROOT / "art" / "armor" / "glb").glob("*.glb")):
    aid = asset(armor_ids.get(f.stem))
    add(f.stem, "armure", f.stem.split("_")[1], f, glb(f, lambda n, s=f.stem: s).get(f.stem),
        "RELIÉ" if aid else "SUR LE DISQUE", asset_id=aid, donnee="ArmorData.lua + ArmorModelIds.lua")

# consommables et matériaux (un GLB groupé, un nœud par objet)
conso_data = set(re.findall(r'\{\s*"(\w+)",', text(DATA / "ConsumableCatalog.lua")))
conso_data |= set(re.findall(r'id = "(\w+)"', text(DATA / "ConsumableData.lua")))
cuisine = {f"{b}_{g}" for b in ("viande", "poisson", "legumes", "farine") for g in ("herbe", "champignon", "fruit", "racine")}
conso_data |= cuisine  # les 16 plats de CuisineData (base_garniture)
mat_data = set(re.findall(r'\{\s*"(\w+)",\s*"\w+",\s*\d', text(DATA / "MaterialCatalog.lua")))
for genre, folder, data_ids, donnee, icons_lua in (
        ("consommable", NEW / "consommables", conso_data, "ConsumableCatalog/ConsumableData.lua", "ConsumableIcons.lua"),
        ("matériau (objet)", NEW / "materiaux", mat_data, "MaterialCatalog.lua", "MaterialIcons.lua")):
    mesh_ids = jload(folder / "modeles" / "asset_ids.json")
    icon_ids = jload(folder / "icones" / "asset_ids.json")
    icons_on = "rbxassetid" in text(DATA / icons_lua)
    index = jload(folder / "icones" / "index.json")
    for f in sorted((folder / "modeles").glob("*.glb")):
        aid = asset(mesh_ids.get(f.stem) or mesh_ids.get(f.name))
        for i, st in sorted(glb(f, lambda n: n.split("__")[0]).items()):
            icon = "envoyée" if icons_on or icon_ids else ("sur le disque" if i in index else None)
            add(i, genre, f.stem.rsplit("_", 1)[0], f, st,
                ("RELIÉ" if i in data_ids else "EN LIGNE") if aid else "SUR LE DISQUE",
                icone=icon, asset_id=aid, donnee=donnee if i in data_ids else None)

# effets
for f in sorted((ROOT / "art" / "vfx" / "meshes").glob("*.glb")):
    add(f.stem, "effet", "vfx/meshes", f, glb(f, lambda n, s=f.stem: s).get(f.stem), "SUR LE DISQUE")

# ---------------------------------------------------------------- l'inverse : données sans modèle
visual = {}
for sp, base in species.items():
    own = best(sp)
    visual[sp] = own or (("emprunte " + base) if base and best(base) else None)
mounts = re.findall(r'id = "(\w+)"', text(DATA / "MountData.lua"))
relics = re.findall(r'id = "(\w+)"', text(DATA / "RelicData.lua"))
model_names = {(e["genre"], e["nom"]) for e in entries}
conso_models = {n for g, n in model_names if g == "consommable"}
mat_models = {n for g, n in model_names if g == "matériau (objet)"}
new_models = {e["nom"] for e in entries if e["famille"] == "bestiaire"}
sans = {
    "especes_sans_aucun_modele": sorted(s for s, v in visual.items() if v is None),
    "boss_sans_modele_propre": sorted(f"{s} -> {v.split()[1]}" for s, v in visual.items() if v and v.startswith("emprunte")),
    "especes_encore_sur_le_modele_de_zone": sorted(s for s, v in visual.items() if v == "zone"),
    "especes_en_attente_du_nouveau_modele": len([s for s, n in rempl.items() if n in new_models and n not in prets]),
    "remplacements_sans_modele_livre": sorted(set(rempl.values()) | set(ajouts) - new_models - set(rempl.values())),
    "faune_sans_modele": sorted(set(faune_ids) - {n for g, n in model_names if g == "animal"}),
    "montures_sans_modele": mounts,
    "reliques_sans_modele": relics,
    "outils_de_recolte_en_pieces_simples": "logic/GatherBuilder.lua (buildTool)",
    "armes_sans_modele": sorted(set(weapon_json) - weapon_nodes),
    "consommables_sans_modele": sorted(conso_data - conso_models),
    "materiaux_sans_modele": sorted(mat_data - mat_models),
}
sans["remplacements_sans_modele_livre"] = sorted((set(rempl.values()) | set(ajouts)) - new_models)

# ---------------------------------------------------------------- copies à part (lot, reçus)


def md5(p: Path) -> str:
    return hashlib.md5(p.read_bytes()).hexdigest()


known_files = collections.defaultdict(list)
for base in (ART, ROOT / "art" / "armor", ROOT / "art" / "vfx", NEW):
    for p in base.rglob("*.glb"):
        known_files[p.name].append(p)
copies = {}
for label, base in (("assets_src/lot_assets3d_2026-12-21", ROOT / "assets_src" / "lot_assets3d_2026-12-21"),
                    (".claude/recus", ROOT / ".claude" / "recus")):
    c = {"identiques": 0, "version_differente": [], "sans_equivalent": []}
    for p in sorted(base.rglob("*.glb")):
        twins = known_files.get(p.name, [])
        if not twins:
            c["sans_equivalent"].append(rel(p))
        elif any(t.stat().st_size == p.stat().st_size and md5(t) == md5(p) for t in twins):
            c["identiques"] += 1
        else:
            c["version_differente"].append(rel(p))
    copies[label] = c

# Avis sur image, pour ce qui n'est pas relié (images regardées le 28 décembre 2026).
AVIS = {"bestiaire": "à intégrer", "monstres_v2": "à intégrer", "consommable": "à intégrer",
        "matériau (objet)": "à intégrer (2 planches d'icônes sur 144 vues)", "effet": "non vu"}
for e in entries:
    if e["etat"] == "REMPLACÉ":
        e["avis"] = "à laisser"
    elif e["etat"] != "RELIÉ":
        e["avis"] = AVIS.get(e["famille"], AVIS.get(e["genre"], "non vu"))

chiffres = collections.defaultdict(collections.Counter)
familles = collections.defaultdict(collections.Counter)
for e in entries:
    chiffres[e["genre"]][e["etat"]] += 1
    familles[e["famille"] if e["genre"] not in ("arme", "armure", "matériau (objet)", "consommable") else e["genre"]][e["etat"]] += 1
OUT.write_text(json.dumps({"chiffres_par_genre": chiffres, "chiffres_par_famille": familles, "donnees_sans_modele": sans,
                           "copies": copies, "modeles": entries}, ensure_ascii=False, indent=1) + "\n",
               encoding="utf-8", newline="\n")
print(f"{len(entries)} modèles -> {rel(OUT)}")
for k, v in sorted(familles.items()):
    print(f"  {k}: {dict(v)}")
for k, v in sans.items():
    print(f"  {k}: {len(v) if isinstance(v, list) else v}", v[:12] if isinstance(v, list) else "")
for k, v in copies.items():
    print(f"  {k}: identiques {v['identiques']}, différents {len(v['version_differente'])}, sans équivalent {len(v['sans_equivalent'])}",
          v["version_differente"][:4], v["sans_equivalent"][:6])
