"""Assemble les icônes en planches de 1024 px (16 icônes de 256 px) et écrit leur index.

Usage (Python avec Pillow, sans Blender) :
  python3 art/blender/materiaux/assembler_planches.py <sortie de produire.py>
      écrit <sortie>/planches/planche_001.png... et index.json : {id: [planche, x, y]} (planche à partir de 1, pixels)
  python3 art/blender/materiaux/assembler_planches.py --lua <dossier des planches> <asset_ids.json>
      après l'envoi sur Roblox, écrit src/shared/data/MaterialIcons.lua ; asset_ids.json = {"planche_001": "rbxassetid://..."}
"""
import glob
import json
import os
import sys

RACINE = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
CONTENU = os.path.join(RACINE, "tools/gen/contenu")
T, N = 256, 4


def ordre():
    r = [m["id"] for m in json.load(open(os.path.join(CONTENU, "existants.json"), encoding="utf-8"))]
    for f in sorted(glob.glob(os.path.join(CONTENU, "monstres/*.json"))):
        r += [m["id"] for m in json.load(open(f, encoding="utf-8"))]
    return r


def lua(planches, index):
    lignes = ["--!strict", "-- Images d'inventaire des matériaux. Généré par art/blender/materiaux/assembler_planches.py : ne pas modifier.",
              "-- index[id] = { planche, x, y } (pixels).", "",
              "local MaterialIcons: { taille: number, planches: { string }, index: { [string]: any } } = {",
              f"\ttaille = {T},", "\tplanches = {"]
    lignes += [f'\t\t"rbxassetid://{p}",' for p in planches]
    lignes += ["\t},", "\tindex = {"]
    lignes += [f"\t\t{i} = {{ {p}, {x}, {y} }}," for i, (p, x, y) in index.items()]
    return "\n".join(lignes + ["\t},", "}", "", "return MaterialIcons", ""])


def ecrire_lua(dossier, fichier_ids):
    index = json.load(open(os.path.join(dossier, "index.json"), encoding="utf-8"))
    envoyes = json.load(open(fichier_ids, encoding="utf-8"))
    total = max(p for p, _, _ in index.values())
    planches = [str(envoyes.get(f"planche_{p:03d}", "")).replace("rbxassetid://", "") for p in range(1, total + 1)]
    manque = [p + 1 for p, v in enumerate(planches) if not v.isdigit()]
    if manque:
        sys.exit(f"planches sans numéro Roblox : {manque[:10]} ({len(manque)} au total)")
    cible = os.path.join(RACINE, "src/shared/data/MaterialIcons.lua")
    open(cible, "w", encoding="utf-8").write(lua(planches, index))
    print("écrit", cible, ":", len(index), "icônes,", total, "planches")


def main():
    if sys.argv[1] == "--lua":
        return ecrire_lua(sys.argv[2], sys.argv[3])
    from PIL import Image
    sortie = sys.argv[1]
    dossier = os.path.join(sortie, "planches")
    os.makedirs(dossier, exist_ok=True)
    ids = ordre()
    manque = [i for i in ids if not os.path.exists(os.path.join(sortie, "icones", i + ".png"))]
    if manque:
        sys.exit(f"{len(manque)} icônes manquantes, par exemple {manque[:5]} : relancer produire.py")
    index, total = {}, -(-len(ids) // (N * N))
    for p in range(total):
        im = Image.new("RGBA", (T * N, T * N))
        for k, i in enumerate(ids[p * N * N:(p + 1) * N * N]):
            x, y = k % N * T, k // N * T
            im.paste(Image.open(os.path.join(sortie, "icones", i + ".png")).convert("RGBA"), (x, y))
            index[i] = [p + 1, x, y]
        im.save(os.path.join(dossier, f"planche_{p + 1:03d}.png"), optimize=True)
    json.dump(index, open(os.path.join(dossier, "index.json"), "w", encoding="utf-8"), separators=(",", ":"))
    print(total, "planches,", len(index), "icônes")


if __name__ == "__main__":
    main()
