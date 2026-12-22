#!/usr/bin/env python3
"""Envoi des assets VFX/SFX vers Roblox (Open Cloud Assets API).

Usage :
  ROBLOX_API_KEY=... ROBLOX_CREATOR_ID=... python3 tools/assets/upload.py audio|voix|textures|armor|armormodels|monstres|monstresfiches|voixpacks|materiaux|materiauxmodeles [--group]

La clé n'est JAMAIS écrite dans un fichier : elle vient de l'environnement.
Résultat : art/audio/asset_ids.json ou art/vfx/texture_ids.json (nom -> "rbxassetid://ID"),
repris ensuite par tools/sfx/export_lua.py.
"""
import json, os, sys, time, pathlib, urllib.error, urllib.request, uuid

ROOT = pathlib.Path(__file__).resolve().parents[2]
API = "https://apis.roblox.com/assets/v1/assets"
KINDS = {
    "audio": (ROOT / "art/audio/sfx", "*.ogg", "Audio", "audio/ogg", ROOT / "art/audio/asset_ids.json"),
    "voix": (ROOT / "art/audio/voix", "**/*.mp3", "Audio", "audio/mpeg", ROOT / "art/audio/voix/assets.json"),
    "armormodels": (ROOT / "art/armor/glb", "*.glb", "Model", "model/gltf-binary", ROOT / "art/armor/model_ids.json"),
    "monstres": (ROOT / "art/export/monstres", "*.glb", "Model", "model/gltf-binary", ROOT / "art/export/monstres_model_ids.json"),
    "monstresfiches": (ROOT / "art/export/monstres_fiches", "*.glb", "Model", "model/gltf-binary", ROOT / "art/export/monstres_fiches_model_ids.json"),
    "voixpacks": (ROOT / "art/audio/voix_packs", "pack_*.mp3", "Audio", "audio/mpeg", ROOT / "art/audio/voix_packs/asset_ids.json"),
    "materiaux": (ROOT / "nouveautés à intégrer/materiaux/icones", "planche_*.png", "Decal", "image/png", ROOT / "nouveautés à intégrer/materiaux/icones/asset_ids.json"),
    "materiauxmodeles": (ROOT / "nouveautés à intégrer/materiaux/modeles", "*.glb", "Model", "model/gltf-binary", ROOT / "nouveautés à intégrer/materiaux/modeles/asset_ids.json"),
    "batiments": (ROOT / "nouveautés à intégrer/batiments/textures", "*.png", "Decal", "image/png", ROOT / "nouveautés à intégrer/batiments/textures/asset_ids.json"),
    "armor": (ROOT / "art/armor/textures", "*.png", "Decal", "image/png", ROOT / "art/armor/texture_ids.json"),
    "textures": (ROOT / "art/vfx/textures", "*.png", "Decal", "image/png", ROOT / "art/vfx/texture_ids.json"),
}


def req(url, key, data=None, headers=None, method="GET"):
    h = {"x-api-key": key, **(headers or {})}
    r = urllib.request.Request(url, data=data, headers=h, method=method)
    with urllib.request.urlopen(r, timeout=60) as resp:
        return json.loads(resp.read() or b"{}")


def upload(path, atype, mime, key, creator, group):
    b = uuid.uuid4().hex
    owner = {"groupId": creator} if group else {"userId": creator}
    meta = {"assetType": atype, "displayName": path.stem[:50], "description": "RobloxForge FX",
            "creationContext": {"creator": owner}}
    body = (f'--{b}\r\nContent-Disposition: form-data; name="request"\r\nContent-Type: application/json\r\n\r\n'
            f'{json.dumps(meta)}\r\n--{b}\r\nContent-Disposition: form-data; name="fileContent"; '
            f'filename="{path.name}"\r\nContent-Type: {mime}\r\n\r\n').encode() + path.read_bytes() + f"\r\n--{b}--\r\n".encode()
    op = None
    for essai in range(8):  # 429 : trop de requêtes, on attend de plus en plus longtemps puis on réessaie
        try:
            op = req(API, key, body, {"Content-Type": f"multipart/form-data; boundary={b}"}, "POST")
            break
        except urllib.error.HTTPError as e:
            if e.code != 429 or essai == 7:
                raise
            time.sleep(min(60, 5 * 2 ** essai))
    time.sleep(1.5)  # cadence modérée entre deux envois
    for _ in range(40):
        if op.get("done"):
            return op["response"]["assetId"]
        time.sleep(1.5)
        op = req(f"https://apis.roblox.com/assets/v1/{op['path']}", key)
    raise RuntimeError(f"délai dépassé : {path.name}")


def main():
    if len(sys.argv) < 2 or sys.argv[1] not in KINDS:
        sys.exit(__doc__)
    key, creator = os.environ.get("ROBLOX_API_KEY"), os.environ.get("ROBLOX_CREATOR_ID")
    if not key or not creator:
        sys.exit("Définir ROBLOX_API_KEY et ROBLOX_CREATOR_ID dans l'environnement.")
    folder, pat, atype, mime, out = KINDS[sys.argv[1]]
    ids = json.loads(out.read_text()) if out.exists() else {}
    voix = sys.argv[1] in ("voix", "voixpacks")  # voix : clé = chemin relatif, valeur = identifiant nu (voir gen_npc_voices.py)
    for f in sorted(folder.glob(pat)):
        name = str(f.relative_to(folder)) if voix else f.stem
        if name in ids:
            continue
        try:
            asset_id = upload(f, atype, mime, key, int(creator), "--group" in sys.argv)
            ids[name] = str(asset_id) if voix else f"rbxassetid://{asset_id}"
            print("ok", name, ids[name])
        except Exception as e:  # on continue : relancer reprend où ça s'est arrêté
            print("ÉCHEC", name, e)
        out.write_text(json.dumps(ids, indent=1, sort_keys=True))


if __name__ == "__main__":
    main()
