"""Génère src/shared/data/SfxCustom.lua depuis art/audio/manifest.json et art/audio/asset_ids.json.
asset_ids.json = {"nom.du.son": 123456789, ...} : rempli après l'envoi sur Roblox (tools/assets/upload.py).
Un son sans identifiant est absent de `sounds` : le jeu garde alors le bruitage historique."""
import json, os
ROOT = os.path.join(os.path.dirname(__file__), "..", "..")
manifest = json.load(open(f"{ROOT}/art/audio/manifest.json"))
ids_path = f"{ROOT}/art/audio/asset_ids.json"
ids = json.load(open(ids_path)) if os.path.exists(ids_path) else {}
lines = ["--!strict",
         "-- GÉNÉRÉ par tools/sfx/export_lua.py : ne pas modifier à la main.",
         "-- Sons synthétisés propres à chaque coup (art/audio). `sounds` ne contient que ceux déjà envoyés",
         "-- sur Roblox (art/audio/asset_ids.json) ; `catalog` liste tous les noms existants.",
         "",
         "export type Sound = { asset: string, name: string, creator: string }",
         "",
         "local SfxCustom = {}", "",
         "SfxCustom.sounds = {} :: { [string]: Sound }", ""]
for name in sorted(ids):
    if name in manifest:
        lines.append(f'SfxCustom.sounds["{name}"] = {{ asset = "rbxassetid://{int(str(ids[name]).removeprefix("rbxassetid://"))}", name = "{name}", creator = "RobloxForge" }}')
lines += ["", "SfxCustom.catalog = {"]
for name in sorted(manifest):
    lines.append(f'\t["{name}"] = {manifest[name]["duration"]},')
lines += ["} :: { [string]: number }", "", "return SfxCustom", ""]
open(f"{ROOT}/src/shared/data/SfxCustom.lua", "w").write("\n".join(lines))
print(len(manifest), "sons au catalogue,", len([n for n in ids if n in manifest]), "avec identifiant")
