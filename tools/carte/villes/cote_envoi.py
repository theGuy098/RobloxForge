"""Réunit le plan d'un lieu (relief, poses) et le poseur dans un seul .rbxm, envoyé comme un modèle.

    python tools/carte/villes/cote_envoi.py mareval Mareval     -> art/export/envoi/cote/mareval.rbxm
"""
import base64
import json
import pathlib
import subprocess
import sys

import numpy as np

RACINE = pathlib.Path(__file__).resolve().parents[3]
ENVOI = RACINE / "art/export/envoi/cote"
MORCEAU = 150_000  # caractères par StringValue (200 000 au plus)


def couper(texte):
    return [texte[i:i + MORCEAU] for i in range(0, len(texte), MORCEAU)]


def main():
    lieu, dossier = sys.argv[1:3]
    t = np.load(ENVOI / f"{lieu}.npz")
    H, sol, niveau = t["H"], t["sol"], t["niveau"]
    noms = sorted(set(sol.ravel().tolist()))
    octets = np.zeros((*H.shape, 4), np.uint8)
    h = np.clip(np.round((H + 200) * 50), 0, 65535).astype(np.uint16)
    octets[..., 0], octets[..., 1] = h & 255, h >> 8
    octets[..., 2] = np.searchsorted(noms, sol)
    octets[..., 3] = np.where(np.isnan(niveau), 0, np.clip(np.round(np.nan_to_num(niveau) * 10), 0, 254) + 1)
    relief = couper(base64.b64encode(octets.tobytes()).decode())
    poses, vus = [], {}
    for p in json.loads((ENVOI / f"{lieu}_plan.json").read_text(encoding="utf-8"))["poses"]:
        nom = p["cle"].split("/")[1]
        cle = f"{nom}_{round(p['x'])}_{round(p['z'])}"
        vus[cle] = vus.get(cle, 0) + 1
        if vus[cle] > 1:
            cle += f"_{vus[cle]}"
        genre = ("Quais" if nom.startswith("quai") else "Maisons" if "maison" in nom else "Navires" if p["cle"].startswith("navires/")
                 else "Escaliers" if nom == "escalier" or p["cle"].startswith("ouvrages/")
                 else "Decor" if p["cle"].startswith(("cote_derives", "mobilier_ville", "val_daube_champs", "brechemoulin")) or "sechoir" in nom or "dune" in nom
                 else "Lieux")
        q = {k: p[k] for k in ("x", "y", "z", "lacet", "roulis", "couleurs", "flotte") if k in p}
        if "interieur" in p:
            q["interieurs"] = [p["interieur"].split("/")[1]]
        poses.append({"nom": nom, "cle": cle, "rang": genre, **q})
    poses.sort(key=lambda p: ["Quais", "Escaliers", "Lieux", "Maisons", "Navires", "Decor"].index(p["rang"]))
    texte = couper(json.dumps(poses, ensure_ascii=False, separators=(",", ":")))
    paquet = {
        "source": (RACINE / "tools/studio/villes/cote_poseur.luau").read_text(encoding="utf-8"),
        "terrain": {"info": json.dumps({"w": H.shape[1], "d": H.shape[0], "x0": float(t["x0"]), "z0": float(t["z0"]), "noms": noms,
                                        "morceaux": len(relief)}), "textes": relief},
        "poses": {"info": json.dumps({"lieu": dossier, "morceaux": len(texte)}), "textes": texte}}
    j = ENVOI / f"{lieu}_paquet.json"
    j.write_text(json.dumps(paquet), encoding="utf-8")
    subprocess.run(["lune", "run", str(RACINE / "tools/carte/villes/cote_envoi.luau"), str(j), str(ENVOI / f"{lieu}.rbxm")], check=True)
    j.unlink()
    print(len(poses), "poses,", len(relief), "morceaux de relief,", (ENVOI / f"{lieu}.rbxm").stat().st_size // 1024, "Ko")


if __name__ == "__main__":
    main()
