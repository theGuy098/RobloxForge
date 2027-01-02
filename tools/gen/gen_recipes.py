#!/usr/bin/env python3
"""Génère recettes de transformation, plats et potions à partir des matériaux (gen_materials.py).
Sorties : src/shared/data/CraftRecipeCatalog.lua et ConsumableCatalog.lua (ne pas modifier à la main)."""
import os, sys, io, contextlib, re
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
with contextlib.redirect_stdout(io.StringIO()):
    import gen_materials as gm
DATA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "src", "shared", "data")
rows = {r[0]: r for r in gm.rows}  # id -> (id, famille, niveau, nom, source, region, animal)

recipes = []  # (id, station, level, inputs[(mat,count)], out_kind, out_id, out_count)
foods = []    # (id, nom, amount, cooldown, price)
def lv(n): return max(1, (n - 1) * 8 + 1)  # niveau d'artisanat requis pour un matériau de niveau n

def rec(out_id, station, level, inputs, kind="material", count=1):
    recipes.append((f"g_{out_id}", station, level, inputs, kind, out_id, count))

# transformations mécaniques, reliées par le nom des matériaux
byname = {r[3]: k for k, r in rows.items()}
def link(out_prefix, in_prefix, station, count, extra=0, strip=("",)):
    for name, mid in list(byname.items()):
        if not name.startswith(out_prefix) or rows[mid][4] != "transfo":
            continue
        rest = name[len(out_prefix):]
        for suffix in strip:
            for cand in (in_prefix + (rest[:1].upper() + rest[1:] if in_prefix == "" else rest) + suffix,):
                src = byname.get(cand)
                if src:
                    rec(mid, station, lv(rows[src][2]) + extra, [(src, count)])
                    break
link("Planche de ", "Bois de ", "etabli", 2)
link("Lingot de ", "Minerai de ", "fonderie", 2)
link("Poudre de ", "Minerai de ", "fonderie", 1)
link("Cuir de ", "Peau de ", "tannerie", 2)
link("Cuir d'", "Peau d'", "tannerie", 2)
link("Fil de ", "", "tannerie", 2, 0, (" brut", " brute"))
link("Fil d'", "", "tannerie", 2, 0, (" brut", " brute"))
link("Tissu de ", "Fil de ", "tannerie", 2, 2)
link("Tissu d'", "Fil d'", "tannerie", 2, 2)
link("Farine de ", "", "cuisine", 2, 0, ("",))
for name, mid in list(byname.items()):
    if rows[mid][1] == "gemme" and rows[mid][4] == "transfo":
        gem = name.rsplit(" ", 1)[0]
        src = byname.get(gem + " brut") or byname.get(gem + " brute")
        if src:
            rec(mid, "fonderie", lv(rows[src][2]) + 4, [(src, 1)])

# plats : viande, poisson, légumes, fruits
SALT = byname["Sel gris"]
HERB = [k for k, r in rows.items() if r[1] == "herbe"]
def food(fid, name, amount, cd, price): foods.append((fid, name, amount, cd, price))
# poissons et fruits de mer au féminin, pour accorder « grillé »
FEMININS = {"carpe", "truite", "perche", "anguille", "sardine", "morue", "dorade", "sole", "raie", "tanche",
            "lamproie", "crevette", "moule", "huître", "méduse", "algue", "perle d'huître"}
for mid, r in rows.items():
    fam, level, name = r[1], r[2], r[3]
    if fam == "viande":
        base = name.replace("Viande d'", "").replace("Viande de ", "")
        fid = "plat_roti_" + mid[7:]
        food(fid, f"Rôti de {base}" if base[0] not in "aeiouéèh" else f"Rôti d'{base}", 0.28 + 0.05 * level, 12 + level, 40 + 25 * level)
        rec(fid, "cuisine", lv(level), [(mid, 2), (SALT, 1)], "consumable")
        fid2 = "plat_brochette_" + mid[7:]
        food(fid2, f"Brochette de {base}" if base[0] not in "aeiouéèh" else f"Brochette d'{base}", 0.2 + 0.04 * level, 8 + level, 25 + 15 * level)
        rec(fid2, "cuisine", lv(level), [(mid, 1)], "consumable")
    elif fam == "poisson":
        # mid[9:] ôte la première lettre du poisson : ne pas corriger, l'identifiant est dans les sauvegardes
        fid = "plat_grille_" + mid[9:]
        food(fid, f"{name} grillée" if name.lower() in FEMININS else f"{name} grillé", 0.22 + 0.04 * level, 10 + level, 30 + 18 * level)
        rec(fid, "cuisine", lv(level), [(mid, 2)], "consumable")
    elif fam == "legume":
        fid = "plat_soupe_" + mid[7:]
        food(fid, f"Soupe de {name.lower()}", 0.15 + 0.03 * level, 8, 15 + 8 * level)
        rec(fid, "cuisine", lv(level), [(mid, 3)], "consumable")
    elif fam == "fruit":
        fid = "plat_tarte_" + mid[6:]
        food(fid, f"Tarte : {name.lower()}", 0.18 + 0.04 * level, 9, 20 + 12 * level)
        rec(fid, "cuisine", lv(level), [(mid, 2), (byname["Farine de blé"], 1)], "consumable")
    elif fam == "herbe":
        fid = "potion_" + mid[6:]
        food(fid, f"Potion de {name.lower()}", 0.22 + 0.06 * level, 12 + level, 50 + 40 * level)
        rec(fid, "alchimie", lv(level), [(mid, 3)], "consumable")
    elif fam == "champignon":
        fid = "plat_poele_" + mid[7:]
        food(fid, f"Poêlée de {name.lower()}", 0.2 + 0.04 * level, 9, 20 + 14 * level)
        rec(fid, "cuisine", lv(level), [(mid, 3)], "consumable")
# vérifie les entrées
ok = []
for r in recipes:
    if all(i in rows or i in ("fer_brut",) for i, _ in r[3]):
        ok.append(r)
recipes = ok
seen = set()
recipes = [r for r in recipes if not (r[0] in seen or seen.add(r[0]))]
fids = {f[0] for f in foods}
recipes = [r for r in recipes if r[4] == "material" or r[5] in fids]

with open(os.path.join(DATA, "CraftRecipeCatalog.lua"), "w", encoding="utf-8", newline="\n") as f:
    f.write("--!nocheck\n-- GÉNÉRÉ par tools/gen/gen_recipes.py : ne pas modifier à la main.\n-- Colonnes : id, station, niveau, entrées { {matériau, nombre} }, genre de sortie, sortie, nombre.\n-- Lignes de types mêlés (texte, nombre, liste) : le vérificateur de types ne sait pas les lire, Crafting.validate les contrôle.\n\nexport type Row = { any }\n\nlocal rows: { Row } = {\n")
    for rid, st, level, inputs, kind, out, cnt in recipes:
        ins = ", ".join('{ "%s", %d }' % (m, c) for m, c in inputs)
        f.write(f'\t{{ "{rid}", "{st}", {level}, {{ {ins} }}, "{kind}", "{out}", {cnt} }},\n')
    f.write("}\n\nreturn rows\n")
with open(os.path.join(DATA, "ConsumableCatalog.lua"), "w", encoding="utf-8", newline="\n") as f:
    f.write("--!strict\n-- GÉNÉRÉ par tools/gen/gen_recipes.py : ne pas modifier à la main.\n-- Colonnes : id, nom, part de vie rendue, délai, prix.\n\nexport type Row = { any }\n\nlocal rows: { Row } = {\n")
    for fid, name, amount, cd, price in foods:
        n = gm.elision(name).replace('"', '\\"')
        f.write(f'\t{{ "{fid}", "{n}", {min(amount, 0.95):.2f}, {cd}, {price} }},\n')
    f.write("}\n\nreturn rows\n")
print(len(recipes), "recettes,", len(foods), "plats et potions")
